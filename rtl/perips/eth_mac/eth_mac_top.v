// =============================================================================
// File Name: eth_mac_top.v
// Design:    Clean-Room 100M Ethernet MAC (Linux ethoc Compatible, RMII + AXI SG-DMA)
// Description:
//   Pure-synthesizable industrial gateway Ethernet MAC (P6) with:
//     - APB3/4 CSR compatible with Linux `drivers/net/ethernet/ethoc.c`:
//         0x00 MODER       RW   [0]=RXEN,[1]=TXEN,[5]=PRO,[7]=LOOPBCK,[10]=FULLD,[13]=CRCEN,[15]=PAD
//         0x04 INT_SOURCE  RW1C [0]=TXB,[1]=TXE,[2]=RXB,[3]=RXE,[4]=BUSY
//         0x08 INT_MASK    RW   Interrupt enable mask
//         0x20 TX_BD_NUM   RW   Number of TX buffer descriptors (default 8, max 16 total)
//         0x28 MIIMODER    RW   MDIO clock divider
//         0x2C MIICOMMAND  RW   [0]=SCAN,[1]=RSTAT,[2]=WCTRLDATA
//         0x30 MIIADDRESS  RW   [4:0]=FIAD (PHY addr), [12:8]=RGAD (reg addr)
//         0x34 MIITX_DATA  RW   [15:0] MDIO write data
//         0x38 MIIRX_DATA  RO   [15:0] MDIO read data
//         0x3C MIISTATUS   RO   [1]=BUSY
//         0x40 MAC_ADDR0   RW   MAC[31:0]
//         0x44 MAC_ADDR1   RW   MAC[47:32]
//         0x400..0x47C BD_RAM   16 Buffer Descriptors (2 words each: status/len + DMA ptr)
//     - AXI4 Master Scatter-Gather DMA reading TX packet buffers and writing RX buffers.
//     - IEEE 802.3 CRC32 (0xEDB88320 reflected polynomial) TX append & RX verification.
//     - RMII 50 MHz asynchronous TX/RX CDC via rtl/clock/async_fifo.v.
// =============================================================================

module eth_mac_top #(
    parameter integer NUM_BDS   = 16,
    parameter integer FIFO_LOG2 = 8   // 256-byte TX/RX async FIFOs
) (
    // ---- System / AXI / APB Clock Domain ----
    input  wire        clk,
    input  wire        rst_n,

    // APB3/4 CSR + BD RAM Slave
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [11:0] paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,

    output wire        eth_irq,

    // AXI4 Master Scatter-Gather DMA Interface
    output wire [3:0]  m_awid,
    output reg  [31:0] m_awaddr,
    output wire [7:0]  m_awlen,
    output wire [2:0]  m_awsize,
    output wire [1:0]  m_awburst,
    output reg         m_awvalid,
    input  wire        m_awready,

    output reg  [31:0] m_wdata,
    output reg  [3:0]  m_wstrb,
    output wire        m_wlast,
    output reg         m_wvalid,
    input  wire        m_wready,

    input  wire [3:0]  m_bid,
    input  wire [1:0]  m_bresp,
    input  wire        m_bvalid,
    output reg         m_bready,

    output wire [3:0]  m_arid,
    output reg  [31:0] m_araddr,
    output wire [7:0]  m_arlen,
    output wire [2:0]  m_arsize,
    output wire [1:0]  m_arburst,
    output reg         m_arvalid,
    input  wire        m_arready,

    input  wire [3:0]  m_rid,
    input  wire [31:0] m_rdata,
    input  wire [1:0]  m_rresp,
    input  wire        m_rlast,
    input  wire        m_rvalid,
    output reg         m_rready,

    // ---- MDIO PHY Management Interface ----
    output reg         mdc,
    output reg         mdio_o,
    output reg         mdio_oen,
    input  wire        mdio_i,

    // ---- RMII 50 MHz PHY Clock Domain ----
    input  wire        rmii_ref_clk,
    input  wire        rmii_rst_n,
    output reg         rmii_txen,
    output reg  [1:0]  rmii_txd,
    input  wire        rmii_crs_dv,
    input  wire [1:0]  rmii_rxd
);

    assign pready    = 1'b1;
    assign pslverr   = 1'b0;
    assign m_awid    = 4'd0;
    assign m_awlen   = 8'd0;
    assign m_awsize  = 3'b010;
    assign m_awburst = 2'b01;
    assign m_wlast   = 1'b1;
    assign m_arid    = 4'd0;
    assign m_arlen   = 8'd0;
    assign m_arsize  = 3'b010;
    assign m_arburst = 2'b01;

    wire apb_wr = psel && penable && pwrite;

    // -------------------------------------------------------------------------
    // IEEE 802.3 CRC32 (reflected polynomial 0xEDB88320) byte update function
    // -------------------------------------------------------------------------
    function [31:0] crc32_next_byte;
        input [31:0] crc_in;
        input [7:0]  data_byte;
        reg   [31:0] c;
        integer      b;
        begin
            c = crc_in ^ {24'd0, data_byte};
            for (b = 0; b < 8; b = b + 1) begin
                if (c[0])
                    c = (c >> 1) ^ 32'hEDB8_8320;
                else
                    c = (c >> 1);
            end
            crc32_next_byte = c;
        end
    endfunction

    // -------------------------------------------------------------------------
    // CSR & Buffer Descriptor RAM (16 BDs x 2 words)
    // -------------------------------------------------------------------------
    reg [31:0] moder;
    reg [7:0]  int_source;
    reg [7:0]  int_mask;
    reg [7:0]  tx_bd_num;
    reg [7:0]  miimoder;
    reg [12:0] miiaddress;
    reg [15:0] miitx_data;
    reg [15:0] miirx_data;
    reg [31:0] mac_addr0;
    reg [15:0] mac_addr1;

    reg [31:0] bd_ctrl [0:NUM_BDS-1];
    reg [31:0] bd_ptr  [0:NUM_BDS-1];

    wire rx_en    = moder[0];
    wire tx_en    = moder[1];
    wire loopback = moder[7];  // Linux ethoc.c: MODER_LOOPBCK = 1<<7 (bit 5 is PRO)
    wire crc_en   = moder[13];
    wire pad_en   = moder[15]; // Linux ethoc.c: MODER_PAD = 1<<15 (pad short frames to 60B)

    assign eth_irq = |(int_source & int_mask);

    // -------------------------------------------------------------------------
    // MDIO Clause-22 Management FSM
    // -------------------------------------------------------------------------
    reg        mii_busy;
    reg        mii_is_write;
    reg [6:0]  mii_bit_cnt;
    reg [7:0]  mii_div_cnt;
    reg [31:0] mii_shift;

    // -------------------------------------------------------------------------
    // TX/RX Async FIFOs (9-bit: {eof, byte[7:0]}) across clk <-> rmii_ref_clk
    // -------------------------------------------------------------------------
    reg        tx_fifo_wr_en;
    reg  [8:0] tx_fifo_wr_data;
    wire       tx_fifo_full;
    wire       tx_fifo_empty;
    wire [8:0] tx_fifo_rd_data;
    wire       tx_fifo_rd_en;

    async_fifo #(.DATA_WIDTH(9), .DEPTH_LOG2(FIFO_LOG2)) u_tx_fifo (
        .wr_clk   (clk),
        .wr_rst_n (rst_n),
        .wr_en    (tx_fifo_wr_en),
        .wr_data  (tx_fifo_wr_data),
        .wr_full  (tx_fifo_full),
        .rd_clk   (rmii_ref_clk),
        .rd_rst_n (rmii_rst_n),
        .rd_en    (tx_fifo_rd_en),
        .rd_data  (tx_fifo_rd_data),
        .rd_empty (tx_fifo_empty)
    );

    reg        rx_fifo_wr_en;
    reg  [8:0] rx_fifo_wr_data;
    wire       rx_fifo_full;
    wire       rx_fifo_empty;
    wire [8:0] rx_fifo_rd_data;
    wire       rx_fifo_rd_en;

    async_fifo #(.DATA_WIDTH(9), .DEPTH_LOG2(FIFO_LOG2)) u_rx_fifo (
        .wr_clk   (rmii_ref_clk),
        .wr_rst_n (rmii_rst_n),
        .wr_en    (rx_fifo_wr_en),
        .wr_data  (rx_fifo_wr_data),
        .wr_full  (rx_fifo_full),
        .rd_clk   (clk),
        .rd_rst_n (rst_n),
        .rd_en    (rx_fifo_rd_en),
        .rd_data  (rx_fifo_rd_data),
        .rd_empty (rx_fifo_empty)
    );

    // Synchronize loopback bit into rmii_ref_clk domain
    wire loopback_rmii;
    sync_2ff u_sync_lb (
        .dst_clk   (rmii_ref_clk),
        .dst_rst_n (rmii_rst_n),
        .src_data  (loopback),
        .dst_data  (loopback_rmii)
    );

    // -------------------------------------------------------------------------
    // RMII 50 MHz Domain: TX Serializer (2 bits/cycle) & RX Deserializer
    //   Frame format on wire: 4 preamble bytes (0x55) + 1 SFD (0xD5) + payload+CRC
    // -------------------------------------------------------------------------
    localparam [2:0] RT_IDLE = 3'd0;
    localparam [2:0] RT_PRE  = 3'd1;
    localparam [2:0] RT_SFD  = 3'd2;
    localparam [2:0] RT_DATA = 3'd3;
    localparam [2:0] RT_IFG  = 3'd4;

    reg [2:0] rt_state;
    reg [1:0] rt_dibit;
    reg [2:0] rt_pre_cnt;
    reg [7:0] rt_cur_byte;
    reg       rt_cur_eof;
    reg [3:0] rt_ifg_cnt;

    assign tx_fifo_rd_en = ((rt_state == RT_SFD)  && (rt_dibit == 2'd3) && !tx_fifo_empty) ||
                           ((rt_state == RT_DATA) && (rt_dibit == 2'd3) && !rt_cur_eof && !tx_fifo_empty);

    always @(posedge rmii_ref_clk or negedge rmii_rst_n) begin
        if (!rmii_rst_n) begin
            rt_state      <= RT_IDLE;
            rt_dibit      <= 2'd0;
            rt_pre_cnt    <= 3'd0;
            rt_cur_byte   <= 8'd0;
            rt_cur_eof    <= 1'b0;
            rt_ifg_cnt    <= 4'd0;
            rmii_txen     <= 1'b0;
            rmii_txd      <= 2'b00;
        end else begin
            case (rt_state)
                RT_IDLE: begin
                    rmii_txen <= 1'b0;
                    rmii_txd  <= 2'b00;
                    if (!tx_fifo_empty) begin
                        rt_pre_cnt <= 3'd6; // IEEE 802.3: 7 preamble bytes (0x55) + 1 SFD (0xD5)
                        rt_dibit   <= 2'd0;
                        rt_state   <= RT_PRE;
                    end
                end

                RT_PRE: begin
                    rmii_txen <= 1'b1;
                    rmii_txd  <= 2'b01; // 0x55 dibits are all 2'b01
                    if (rt_dibit == 2'd3) begin
                        rt_dibit <= 2'd0;
                        if (rt_pre_cnt == 3'd0)
                            rt_state <= RT_SFD;
                        else
                            rt_pre_cnt <= rt_pre_cnt - 3'd1;
                    end else begin
                        rt_dibit <= rt_dibit + 2'd1;
                    end
                end

                RT_SFD: begin
                    rmii_txen <= 1'b1;
                    rmii_txd  <= (rt_dibit == 2'd3) ? 2'b11 : 2'b01; // 0xD5 LSB-first
                    if (rt_dibit == 2'd3) begin
                        rt_dibit <= 2'd0;
                        if (!tx_fifo_empty) begin
                            rt_cur_byte <= tx_fifo_rd_data[7:0];
                            rt_cur_eof  <= tx_fifo_rd_data[8];
                            rt_state    <= RT_DATA;
                        end else begin
                            rt_state <= RT_IDLE;
                        end
                    end else begin
                        rt_dibit <= rt_dibit + 2'd1;
                    end
                end

                RT_DATA: begin
                    rmii_txen <= 1'b1;
                    rmii_txd  <= rt_cur_byte[rt_dibit*2 +: 2];
                    if (rt_dibit == 2'd3) begin
                        rt_dibit <= 2'd0;
                        if (rt_cur_eof || tx_fifo_empty) begin
                            rt_ifg_cnt <= 4'd8;
                            rt_state   <= RT_IFG;
                        end else begin
                            rt_cur_byte <= tx_fifo_rd_data[7:0];
                            rt_cur_eof  <= tx_fifo_rd_data[8];
                        end
                    end else begin
                        rt_dibit <= rt_dibit + 2'd1;
                    end
                end

                RT_IFG: begin
                    rmii_txen <= 1'b0;
                    rmii_txd  <= 2'b00;
                    if (rt_ifg_cnt == 4'd0)
                        rt_state <= RT_IDLE;
                    else
                        rt_ifg_cnt <= rt_ifg_cnt - 4'd1;
                end

                default: rt_state <= RT_IDLE;
            endcase
        end
    end

    // RMII RX (selects internal loopback when loopback_rmii=1, else external RMII pins)
    wire       rx_crs_in = loopback_rmii ? rmii_txen : rmii_crs_dv;
    wire [1:0] rx_d_in   = loopback_rmii ? rmii_txd  : rmii_rxd;

    localparam [1:0] RR_IDLE = 2'd0;
    localparam [1:0] RR_SFD  = 2'd1;
    localparam [1:0] RR_DATA = 2'd2;

    reg [1:0] rr_state;
    reg [1:0] rr_dibit;
    reg [7:0] rr_shift;
    reg       rr_have_byte;
    reg [7:0] rr_prev_byte;

    always @(posedge rmii_ref_clk or negedge rmii_rst_n) begin
        if (!rmii_rst_n) begin
            rr_state        <= RR_IDLE;
            rr_dibit        <= 2'd0;
            rr_shift        <= 8'd0;
            rr_have_byte    <= 1'b0;
            rr_prev_byte    <= 8'd0;
            rx_fifo_wr_en   <= 1'b0;
            rx_fifo_wr_data <= 9'd0;
        end else begin
            rx_fifo_wr_en <= 1'b0;

            case (rr_state)
                RR_IDLE: begin
                    rr_have_byte <= 1'b0;
                    if (rx_crs_in && rx_d_in == 2'b01) begin
                        rr_state <= RR_SFD;
                    end
                end

                RR_SFD: begin
                    if (!rx_crs_in) begin
                        rr_state <= RR_IDLE;
                    end else if (rx_d_in == 2'b11) begin
                        // End of SFD (0xD5 finishes with 2'b11)
                        rr_dibit     <= 2'd0;
                        rr_have_byte <= 1'b0;
                        rr_state     <= RR_DATA;
                    end
                end

                RR_DATA: begin
                    if (!rx_crs_in) begin
                        // End of frame: flush last buffered byte with EOF=1
                        if (rr_have_byte && !rx_fifo_full) begin
                            rx_fifo_wr_en   <= 1'b1;
                            rx_fifo_wr_data <= {1'b1, rr_prev_byte};
                        end
                        rr_have_byte <= 1'b0;
                        rr_state     <= RR_IDLE;
                    end else begin
                        if (rr_dibit == 2'd3) begin
                            rr_dibit <= 2'd0;
                            if (rr_have_byte && !rx_fifo_full) begin
                                rx_fifo_wr_en   <= 1'b1;
                                rx_fifo_wr_data <= {1'b0, rr_prev_byte};
                            end
                            rr_prev_byte <= {rx_d_in, rr_shift[7:2]};
                            rr_have_byte <= 1'b1;
                        end else begin
                            rr_shift <= {rx_d_in, rr_shift[7:2]};
                            rr_dibit <= rr_dibit + 2'd1;
                        end
                    end
                end

                default: rr_state <= RR_IDLE;
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // System Clock Domain: TX DMA Engine, RX DMA Engine, MDIO & APB CSRs
    // -------------------------------------------------------------------------
    localparam [2:0] TX_IDLE    = 3'd0;
    localparam [2:0] TX_AR      = 3'd1;
    localparam [2:0] TX_R       = 3'd2;
    localparam [2:0] TX_PUSH    = 3'd3;
    localparam [2:0] TX_PAD     = 3'd4;
    localparam [2:0] TX_CRC     = 3'd5;
    localparam [2:0] TX_DONE    = 3'd6;

    reg [2:0]  tx_state;
    reg [3:0]  tx_bd_idx;
    reg [15:0] tx_rem_bytes;
    reg [15:0] tx_pad_rem;
    reg [31:0] tx_cur_addr;
    reg [31:0] tx_word_buf;
    reg [1:0]  tx_byte_in_word;
    reg [31:0] tx_crc;
    reg [1:0]  tx_crc_idx;
    reg        tx_append_crc;

    localparam [2:0] RX_IDLE    = 3'd0;
    localparam [2:0] RX_COLLECT = 3'd1;
    localparam [2:0] RX_AW      = 3'd2;
    localparam [2:0] RX_W       = 3'd3;
    localparam [2:0] RX_B       = 3'd4;
    localparam [2:0] RX_FINISH  = 3'd5;

    reg [2:0]  rx_state;
    reg [3:0]  rx_bd_idx;
    reg [15:0] rx_byte_cnt;
    reg [31:0] rx_cur_addr;
    reg [31:0] rx_word_buf;
    reg [3:0]  rx_wstrb_buf;
    reg [1:0]  rx_byte_in_word;
    reg        rx_eof_seen;
    reg [31:0] rx_crc;

    assign rx_fifo_rd_en = ((rx_state == RX_IDLE) && rx_en && !rx_fifo_empty && !bd_ctrl[rx_bd_idx][15]) ||
                           ((rx_state == RX_COLLECT) && !rx_fifo_empty);

    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            moder           <= 32'h0000_A000; // CRCEN=1, PAD=1 default
            int_source      <= 8'd0;
            int_mask        <= 8'd0;
            tx_bd_num       <= 8'd8;
            miimoder        <= 8'd4;
            miiaddress      <= 13'd0;
            miitx_data      <= 16'd0;
            miirx_data      <= 16'd0;
            mac_addr0       <= 32'd0;
            mac_addr1       <= 16'd0;
            for (i = 0; i < NUM_BDS; i = i + 1) begin
                bd_ctrl[i] <= 32'd0;
                bd_ptr[i]  <= 32'd0;
            end
            mdc             <= 1'b0;
            mdio_o          <= 1'b1;
            mdio_oen        <= 1'b1;
            mii_busy        <= 1'b0;
            mii_is_write    <= 1'b0;
            mii_bit_cnt     <= 7'd0;
            mii_div_cnt     <= 8'd0;
            mii_shift       <= 32'd0;
            tx_state        <= TX_IDLE;
            tx_bd_idx       <= 4'd0;
            tx_rem_bytes    <= 16'd0;
            tx_pad_rem      <= 16'd0;
            tx_cur_addr     <= 32'd0;
            tx_word_buf     <= 32'd0;
            tx_byte_in_word <= 2'd0;
            tx_crc          <= 32'hFFFF_FFFF;
            tx_crc_idx      <= 2'd0;
            tx_append_crc   <= 1'b0;
            tx_fifo_wr_en   <= 1'b0;
            tx_fifo_wr_data <= 9'd0;
            m_arvalid       <= 1'b0;
            m_araddr        <= 32'd0;
            m_rready        <= 1'b0;
            rx_state        <= RX_IDLE;
            rx_bd_idx       <= 4'd8;
            rx_byte_cnt     <= 16'd0;
            rx_cur_addr     <= 32'd0;
            rx_word_buf     <= 32'd0;
            rx_wstrb_buf    <= 4'd0;
            rx_byte_in_word <= 2'd0;
            rx_eof_seen     <= 1'b0;
            rx_crc          <= 32'hFFFF_FFFF;
            m_awvalid       <= 1'b0;
            m_awaddr        <= 32'd0;
            m_wvalid        <= 1'b0;
            m_wdata         <= 32'd0;
            m_wstrb         <= 4'd0;
            m_bready        <= 1'b0;
        end else begin
            tx_fifo_wr_en <= 1'b0;

            // ---- APB CSR & BD RAM Writes ----
            if (apb_wr) begin
                if (paddr[11:10] == 2'b01) begin
                    // 0x400..0x47C Buffer Descriptor RAM
                    if (paddr[2] == 1'b0)
                        bd_ctrl[paddr[6:3]] <= pwdata;
                    else
                        bd_ptr[paddr[6:3]]  <= pwdata;
                end else begin
                    case (paddr[7:2])
                        6'h00: moder      <= pwdata;
                        6'h01: int_source <= int_source & ~pwdata[7:0]; // RW1C
                        6'h02: int_mask   <= pwdata[7:0];
                        6'h08: begin
                            tx_bd_num <= pwdata[7:0];
                            rx_bd_idx <= pwdata[3:0];
                        end
                        6'h0A: miimoder   <= pwdata[7:0];
                        6'h0B: begin
                            // MIICOMMAND: [2]=WCTRLDATA, [1]=RSTAT
                            if (!mii_busy && (pwdata[2] || pwdata[1])) begin
                                mii_busy     <= 1'b1;
                                mii_is_write <= pwdata[2];
                                mii_bit_cnt  <= 7'd31;
                                mii_div_cnt  <= miimoder;
                                mii_shift    <= {2'b01, (pwdata[2] ? 2'b01 : 2'b10),
                                                 miiaddress[4:0], miiaddress[12:8],
                                                 2'b10, miitx_data};
                                mdc          <= 1'b0;
                            end
                        end
                        6'h0C: miiaddress <= pwdata[12:0];
                        6'h0D: miitx_data <= pwdata[15:0];
                        6'h10: mac_addr0  <= pwdata;
                        6'h11: mac_addr1  <= pwdata[15:0];
                        default: ;
                    endcase
                end
            end

            // ---- MDIO Clause-22 Bit Shifter ----
            if (mii_busy) begin
                if (mii_div_cnt == 8'd0) begin
                    mii_div_cnt <= miimoder;
                    if (!mdc) begin
                        mdc <= 1'b1;
                        if (!mii_is_write && (mii_bit_cnt <= 7'd15)) begin
                            miirx_data <= {miirx_data[14:0], mdio_i};
                        end
                    end else begin
                        mdc <= 1'b0;
                        if (mii_bit_cnt == 7'd0) begin
                            mii_busy <= 1'b0;
                            mdio_oen <= 1'b1;
                        end else begin
                            mii_bit_cnt <= mii_bit_cnt - 7'd1;
                            mii_shift   <= {mii_shift[30:0], 1'b0};
                        end
                    end
                end else begin
                    mii_div_cnt <= mii_div_cnt - 8'd1;
                end

                // Drive MDIO during header (bits 31..16) and write data (15..0)
                if (mii_is_write || (mii_bit_cnt >= 7'd18)) begin
                    mdio_oen <= 1'b0;
                    mdio_o   <= mii_shift[31];
                end else begin
                    mdio_oen <= 1'b1;
                end
            end

            // ---- TX Scatter-Gather DMA Engine ----
            case (tx_state)
                TX_IDLE: begin
                    if (tx_en && bd_ctrl[tx_bd_idx][15]) begin
                        tx_rem_bytes  <= bd_ctrl[tx_bd_idx][31:16];
                        tx_pad_rem    <= ((pad_en || bd_ctrl[tx_bd_idx][12]) && (bd_ctrl[tx_bd_idx][31:16] < 16'd60)) ?
                                         (16'd60 - bd_ctrl[tx_bd_idx][31:16]) : 16'd0;
                        tx_cur_addr   <= bd_ptr[tx_bd_idx];
                        tx_append_crc <= crc_en || bd_ctrl[tx_bd_idx][11];
                        tx_crc        <= 32'hFFFF_FFFF;
                        tx_crc_idx    <= 2'd0;
                        if (bd_ctrl[tx_bd_idx][31:16] == 16'd0) begin
                            tx_state <= TX_DONE;
                        end else begin
                            m_araddr  <= bd_ptr[tx_bd_idx];
                            m_arvalid <= 1'b1;
                            tx_state  <= TX_AR;
                        end
                    end
                end

                TX_AR: begin
                    if (m_arvalid && m_arready) begin
                        m_arvalid <= 1'b0;
                        m_rready  <= 1'b1;
                        tx_state  <= TX_R;
                    end
                end

                TX_R: begin
                    if (m_rvalid && m_rready) begin
                        m_rready        <= 1'b0;
                        tx_word_buf     <= m_rdata;
                        tx_byte_in_word <= 2'd0;
                        tx_cur_addr     <= tx_cur_addr + 32'd4;
                        tx_state        <= TX_PUSH;
                    end
                end

                TX_PUSH: begin
                    if (!tx_fifo_full) begin
                        tx_fifo_wr_en   <= 1'b1;
                        tx_fifo_wr_data <= {(!tx_append_crc && (tx_pad_rem == 16'd0) && (tx_rem_bytes == 16'd1)),
                                            tx_word_buf[tx_byte_in_word*8 +: 8]};
                        tx_crc          <= crc32_next_byte(tx_crc, tx_word_buf[tx_byte_in_word*8 +: 8]);
                        tx_rem_bytes    <= tx_rem_bytes - 16'd1;

                        if (tx_rem_bytes == 16'd1) begin
                            tx_crc_idx <= 2'd0;
                            if (tx_pad_rem != 16'd0)
                                tx_state <= TX_PAD;
                            else
                                tx_state <= tx_append_crc ? TX_CRC : TX_DONE;
                        end else if (tx_byte_in_word == 2'd3) begin
                            m_araddr  <= tx_cur_addr;
                            m_arvalid <= 1'b1;
                            tx_state  <= TX_AR;
                        end else begin
                            tx_byte_in_word <= tx_byte_in_word + 2'd1;
                        end
                    end
                end

                TX_PAD: begin
                    if (!tx_fifo_full) begin
                        tx_fifo_wr_en   <= 1'b1;
                        tx_fifo_wr_data <= {(!tx_append_crc && (tx_pad_rem == 16'd1)), 8'h00};
                        tx_crc          <= crc32_next_byte(tx_crc, 8'h00);
                        tx_pad_rem      <= tx_pad_rem - 16'd1;
                        if (tx_pad_rem == 16'd1) begin
                            tx_crc_idx <= 2'd0;
                            tx_state   <= tx_append_crc ? TX_CRC : TX_DONE;
                        end
                    end
                end

                TX_CRC: begin
                    if (!tx_fifo_full) begin
                        tx_fifo_wr_en   <= 1'b1;
                        tx_fifo_wr_data <= {(tx_crc_idx == 2'd3),
                                            ~tx_crc[tx_crc_idx*8 +: 8]};
                        if (tx_crc_idx == 2'd3)
                            tx_state <= TX_DONE;
                        else
                            tx_crc_idx <= tx_crc_idx + 2'd1;
                    end
                end

                TX_DONE: begin
                    // Clear BD READY bit, raise TXB IRQ if BD IRQ bit set
                    bd_ctrl[tx_bd_idx][15] <= 1'b0;
                    if (bd_ctrl[tx_bd_idx][14]) begin
                        int_source[0] <= 1'b1;
                    end
                    // Wrap or advance TX BD index
                    if (bd_ctrl[tx_bd_idx][13] || ({4'd0, tx_bd_idx} + 8'd1 >= tx_bd_num))
                        tx_bd_idx <= 4'd0;
                    else
                        tx_bd_idx <= tx_bd_idx + 4'd1;
                    tx_state <= TX_IDLE;
                end

                default: tx_state <= TX_IDLE;
            endcase

            // ---- RX Scatter-Gather DMA Engine ----
            case (rx_state)
                RX_IDLE: begin
                    if (rx_en && !rx_fifo_empty) begin
                        if (bd_ctrl[rx_bd_idx][15]) begin
                            rx_cur_addr     <= bd_ptr[rx_bd_idx];
                            rx_byte_cnt     <= 16'd0;
                            rx_word_buf     <= 32'd0;
                            rx_wstrb_buf    <= 4'd0;
                            rx_byte_in_word <= 2'd0;
                            rx_eof_seen     <= 1'b0;
                            rx_crc          <= 32'hFFFF_FFFF;
                            rx_state        <= RX_COLLECT;
                        end else begin
                            // No empty RX BD available -> drop byte & signal BUSY
                            int_source[4] <= 1'b1;
                        end
                    end
                end

                RX_COLLECT: begin
                    if (!rx_fifo_empty) begin
                        rx_word_buf[rx_byte_in_word*8 +: 8]     <= rx_fifo_rd_data[7:0];
                        rx_wstrb_buf[rx_byte_in_word]           <= 1'b1;
                        rx_crc                                  <= crc32_next_byte(rx_crc, rx_fifo_rd_data[7:0]);
                        rx_byte_cnt                             <= rx_byte_cnt + 16'd1;
                        rx_eof_seen                             <= rx_fifo_rd_data[8];

                        if (rx_fifo_rd_data[8] || (rx_byte_in_word == 2'd3)) begin
                            m_awaddr  <= rx_cur_addr;
                            m_awvalid <= 1'b1;
                            rx_state  <= RX_AW;
                        end else begin
                            rx_byte_in_word <= rx_byte_in_word + 2'd1;
                        end
                    end
                end

                RX_AW: begin
                    if (m_awvalid && m_awready) begin
                        m_awvalid <= 1'b0;
                        m_wdata   <= rx_word_buf;
                        m_wstrb   <= rx_wstrb_buf;
                        m_wvalid  <= 1'b1;
                        rx_state  <= RX_W;
                    end
                end

                RX_W: begin
                    if (m_wvalid && m_wready) begin
                        m_wvalid <= 1'b0;
                        m_bready <= 1'b1;
                        rx_state <= RX_B;
                    end
                end

                RX_B: begin
                    if (m_bvalid && m_bready) begin
                        m_bready        <= 1'b0;
                        rx_cur_addr     <= rx_cur_addr + 32'd4;
                        rx_word_buf     <= 32'd0;
                        rx_wstrb_buf    <= 4'd0;
                        rx_byte_in_word <= 2'd0;
                        rx_state        <= rx_eof_seen ? RX_FINISH : RX_COLLECT;
                    end
                end

                RX_FINISH: begin
                    // Update RX BD: store received length, clear EMPTY bit, set CRC error bit [1] if bad
                    // Valid IEEE 802.3 CRC32 residue over payload+FCS is 32'h2144DF1C (inverted: 0xDEBB20E3)
                    bd_ctrl[rx_bd_idx][31:16] <= rx_byte_cnt;
                    bd_ctrl[rx_bd_idx][15]    <= 1'b0;
                    bd_ctrl[rx_bd_idx][1]     <= (rx_crc != 32'hDEBB_20E3);
                    if (bd_ctrl[rx_bd_idx][14]) begin
                        if (rx_crc == 32'hDEBB_20E3)
                            int_source[2] <= 1'b1; // RXB (good frame)
                        else
                            int_source[3] <= 1'b1; // RXE (CRC error)
                    end
                    if (bd_ctrl[rx_bd_idx][13] || (rx_bd_idx == NUM_BDS[3:0] - 4'd1))
                        rx_bd_idx <= tx_bd_num[3:0];
                    else
                        rx_bd_idx <= rx_bd_idx + 4'd1;
                    rx_state <= RX_IDLE;
                end

                default: rx_state <= RX_IDLE;
            endcase
        end
    end

    // ---- APB Read Mux ----
    always @(*) begin
        if (paddr[11:10] == 2'b01) begin
            prdata = (paddr[2] == 1'b0) ? bd_ctrl[paddr[6:3]] : bd_ptr[paddr[6:3]];
        end else begin
            case (paddr[7:2])
                6'h00:   prdata = moder;
                6'h01:   prdata = {24'd0, int_source};
                6'h02:   prdata = {24'd0, int_mask};
                6'h08:   prdata = {24'd0, tx_bd_num};
                6'h0A:   prdata = {24'd0, miimoder};
                6'h0C:   prdata = {19'd0, miiaddress};
                6'h0D:   prdata = {16'd0, miitx_data};
                6'h0E:   prdata = {16'd0, miirx_data};
                6'h0F:   prdata = {30'd0, mii_busy, 1'b0};
                6'h10:   prdata = mac_addr0;
                6'h11:   prdata = {16'd0, mac_addr1};
                default: prdata = 32'd0;
            endcase
        end
    end

endmodule
