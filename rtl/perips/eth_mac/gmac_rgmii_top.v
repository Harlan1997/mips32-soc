// =============================================================================
// File Name: gmac_rgmii_top.v
// Design:    Commercial 1000Mbps RGMII GMAC with HW CSUM, MAC Filter & VLAN (v4.2)
// Description:
//   Pure-synthesizable Gigabit Ethernet MAC fusing:
//     1. gmac_rgmii_adapter     : 8-bit 125MHz GMII <-> 4-bit DDR RGMII pins
//     2. eth_ipv4_csum_offload  : TX IPv4 header checksum auto-insertion &
//                                 RX IPv4 header checksum verification
//     3. Hardware L2 MAC Filter : Unicast (MAC_ADDR0), Broadcast, Promiscuous
//     4. IEEE 802.1Q VLAN Parser: Detects EtherType 0x8100 & extracts 16-bit TCI
//     5. IEEE 802.3 CRC32 Engine: Hardware FCS generation (TX) & verification (RX)
//     6. APB3 CSR Interface     : Software control, status, counters & buffers
// =============================================================================

module gmac_rgmii_top #(
    parameter integer BUF_BYTES = 256
) (
    input  wire        clk,          // 125 MHz GMAC / APB clock
    input  wire        rst_n,

    // APB3 Slave Interface
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [7:0]  paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,
    output wire        irq,

    // RGMII PHY Pins
    output wire        rgmii_txc,
    output wire [3:0]  rgmii_txd,
    output wire        rgmii_tx_ctl,
    input  wire        rgmii_rxc,
    input  wire [3:0]  rgmii_rxd,
    input  wire        rgmii_rx_ctl
);

    localparam integer PTR_W = 9; // Supports up to 512 bytes

    // -------------------------------------------------------------------------
    // APB CSRs & Control Flags
    // -------------------------------------------------------------------------
    reg        ctrl_speed_1000m;
    reg        ctrl_tx_csum_en;
    reg        ctrl_promisc;
    reg        ctrl_bcast_en;
    reg        ctrl_rx_en;
    reg        ctrl_irq_en;

    reg [31:0] reg_mac_lo; // {mac[3], mac[2], mac[1], mac[0]}
    reg [15:0] reg_mac_hi; // {mac[5], mac[4]}

    reg [PTR_W-1:0] tx_len_r;
    reg [PTR_W-1:0] tx_wr_ptr;
    reg [PTR_W-1:0] rx_rd_ptr;

    reg        stat_tx_done;
    reg        stat_rx_valid;
    reg        stat_rx_csum_ok;
    reg        stat_rx_csum_err;
    reg        stat_rx_crc_err;
    reg        stat_rx_is_ipv4;
    reg        stat_rx_vlan_valid;
    reg [15:0] reg_rx_vlan_tci;
    reg [PTR_W-1:0] reg_rx_len;

    reg [15:0] cnt_tx_ok;
    reg [15:0] cnt_rx_ok;
    reg [15:0] cnt_rx_drop;

    // Packet byte buffers
    reg [7:0]  tx_buf [0:BUF_BYTES-1];
    reg [7:0]  rx_buf [0:BUF_BYTES-1];

    wire apb_wr = psel && penable && pwrite;
    wire apb_rd = psel && penable && !pwrite;

    assign pready  = 1'b1;
    assign pslverr = 1'b0;
    assign irq     = ctrl_irq_en && (stat_tx_done || stat_rx_valid);

    // -------------------------------------------------------------------------
    // IEEE 802.3 CRC-32 (LSB-first reflected polynomial 0xEDB88320)
    // -------------------------------------------------------------------------
    function [31:0] crc32_next_byte;
        input [31:0] crc_in;
        input [7:0]  d;
        reg   [31:0] c;
        integer      b;
        begin
            c = crc_in ^ {24'd0, d};
            for (b = 0; b < 8; b = b + 1) begin
                if (c[0]) c = (c >> 1) ^ 32'hEDB8_8320;
                else      c = (c >> 1);
            end
            crc32_next_byte = c;
        end
    endfunction

    // -------------------------------------------------------------------------
    // RGMII <-> GMII Adapter Instance
    // -------------------------------------------------------------------------
    reg  [7:0] gmii_txd;
    reg        gmii_tx_en;
    wire [7:0] gmii_rxd;
    wire       gmii_rx_dv;
    wire       gmii_rx_er;

    gmac_rgmii_adapter u_rgmii_adapter (
        .tx_clk       (clk),
        .tx_rst_n     (rst_n),
        .speed_1000m  (ctrl_speed_1000m),
        .gmii_txd     (gmii_txd),
        .gmii_tx_en   (gmii_tx_en),
        .gmii_tx_er   (1'b0),
        .rgmii_txc    (rgmii_txc),
        .rgmii_txd    (rgmii_txd),
        .rgmii_tx_ctl (rgmii_tx_ctl),
        .rgmii_rxc    (rgmii_rxc),
        .rx_rst_n     (rst_n),
        .rgmii_rxd    (rgmii_rxd),
        .rgmii_rx_ctl (rgmii_rx_ctl),
        .gmii_rxd     (gmii_rxd),
        .gmii_rx_dv   (gmii_rx_dv),
        .gmii_rx_er   (gmii_rx_er)
    );

    // -------------------------------------------------------------------------
    // TX IPv4 Checksum Offload Instance (Pre-Scan Pass)
    // -------------------------------------------------------------------------
    reg        tx_csum_sof;
    reg        tx_csum_valid;
    reg        tx_csum_eof;
    reg  [7:0] tx_csum_byte;
    wire       tx_csum_is_ipv4;
    wire       tx_csum_done;
    wire [15:0] tx_csum_val;

    eth_ipv4_csum_offload u_tx_csum (
        .clk         (clk),
        .rst_n       (rst_n),
        .sof         (tx_csum_sof),
        .valid       (tx_csum_valid),
        .eof         (tx_csum_eof),
        .tx_mode     (1'b1),
        .data_byte   (tx_csum_byte),
        .is_ipv4     (tx_csum_is_ipv4),
        .csum_valid  (tx_csum_done),
        .tx_csum     (tx_csum_val),
        .rx_csum_ok  (),
        .rx_csum_err ()
    );

    // -------------------------------------------------------------------------
    // RX IPv4 Checksum Offload Instance (Streaming on RX payload)
    // -------------------------------------------------------------------------
    reg        rx_csum_sof;
    reg        rx_csum_valid;
    reg        rx_csum_eof;
    reg  [7:0] rx_csum_byte;
    wire       rx_csum_is_ipv4;
    wire       rx_csum_done;
    wire       rx_csum_ok_w;
    wire       rx_csum_err_w;

    eth_ipv4_csum_offload u_rx_csum (
        .clk         (clk),
        .rst_n       (rst_n),
        .sof         (rx_csum_sof),
        .valid       (rx_csum_valid),
        .eof         (rx_csum_eof),
        .tx_mode     (1'b0),
        .data_byte   (rx_csum_byte),
        .is_ipv4     (rx_csum_is_ipv4),
        .csum_valid  (rx_csum_done),
        .tx_csum     (),
        .rx_csum_ok  (rx_csum_ok_w),
        .rx_csum_err (rx_csum_err_w)
    );

    // -------------------------------------------------------------------------
    // TX FSM: IDLE -> CSUM_SCAN -> CSUM_PATCH -> PREAMBLE -> DATA -> FCS -> IFG
    // -------------------------------------------------------------------------
    localparam [2:0] TX_IDLE       = 3'd0;
    localparam [2:0] TX_CSUM_SCAN  = 3'd1;
    localparam [2:0] TX_CSUM_PATCH = 3'd2;
    localparam [2:0] TX_PREAMBLE   = 3'd3;
    localparam [2:0] TX_DATA       = 3'd4;
    localparam [2:0] TX_FCS        = 3'd5;
    localparam [2:0] TX_IFG        = 3'd6;

    reg [2:0]       tx_state;
    reg [PTR_W-1:0] tx_idx;
    reg [3:0]       tx_sub;
    reg [31:0]      tx_crc;

    wire tx_busy = (tx_state != TX_IDLE);
    wire [31:0] tx_crc_final = ~tx_crc;

    // -------------------------------------------------------------------------
    // RX FSM: IDLE -> PREAMBLE -> PAYLOAD -> CHECK
    // -------------------------------------------------------------------------
    localparam [1:0] RX_IDLE     = 2'd0;
    localparam [1:0] RX_PREAMBLE = 2'd1;
    localparam [1:0] RX_PAYLOAD  = 2'd2;
    localparam [1:0] RX_CHECK    = 2'd3;

    reg [1:0]       rx_state;
    reg [PTR_W-1:0] rx_idx;
    reg [31:0]      rx_crc;
    reg             rx_err_seen;
    reg             rx_mac_uni_match;
    reg             rx_mac_bcast_match;
    reg [7:0]       rx_ethtype_hi;
    reg             rx_vlan_det;
    reg [15:0]      rx_vlan_tci_r;

    // Expected MAC byte lookup for bytes 0..5
    reg [7:0] exp_mac_byte;
    always @(*) begin
        case (rx_idx[2:0])
            3'd0: exp_mac_byte = reg_mac_lo[7:0];
            3'd1: exp_mac_byte = reg_mac_lo[15:8];
            3'd2: exp_mac_byte = reg_mac_lo[23:16];
            3'd3: exp_mac_byte = reg_mac_lo[31:24];
            3'd4: exp_mac_byte = reg_mac_hi[7:0];
            3'd5: exp_mac_byte = reg_mac_hi[15:8];
            default: exp_mac_byte = 8'h00;
        endcase
    end

    wire rx_filter_pass = ctrl_promisc || rx_mac_uni_match || (ctrl_bcast_en && rx_mac_bcast_match);
    // Standard IEEE 802.3 residue after processing frame + FCS is 0x2144DF1C (inverted: 0xDEBB20E3)
    wire rx_crc_ok      = (rx_crc == 32'hDEBB_20E3) && !rx_err_seen && (rx_idx >= 9'd18);

    // -------------------------------------------------------------------------
    // Main Sequential Logic (APB + TX FSM + RX FSM)
    // -------------------------------------------------------------------------
    wire tx_start_pulse = apb_wr && (paddr[7:2] == 6'h00) && pwdata[0] && !tx_busy && (tx_len_r >= 9'd14);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ctrl_speed_1000m   <= 1'b1;
            ctrl_tx_csum_en    <= 1'b0;
            ctrl_promisc       <= 1'b0;
            ctrl_bcast_en      <= 1'b1;
            ctrl_rx_en         <= 1'b1;
            ctrl_irq_en        <= 1'b0;
            reg_mac_lo         <= 32'h0403_0201;
            reg_mac_hi         <= 16'h0605;
            tx_len_r           <= 9'd0;
            tx_wr_ptr          <= 9'd0;
            rx_rd_ptr          <= 9'd0;
            stat_tx_done       <= 1'b0;
            stat_rx_valid      <= 1'b0;
            stat_rx_csum_ok    <= 1'b0;
            stat_rx_csum_err   <= 1'b0;
            stat_rx_crc_err    <= 1'b0;
            stat_rx_is_ipv4    <= 1'b0;
            stat_rx_vlan_valid <= 1'b0;
            reg_rx_vlan_tci    <= 16'd0;
            reg_rx_len         <= 9'd0;
            cnt_tx_ok          <= 16'd0;
            cnt_rx_ok          <= 16'd0;
            cnt_rx_drop        <= 16'd0;

            tx_state           <= TX_IDLE;
            tx_idx             <= 9'd0;
            tx_sub             <= 4'd0;
            tx_crc             <= 32'hFFFF_FFFF;
            gmii_txd           <= 8'd0;
            gmii_tx_en         <= 1'b0;
            tx_csum_sof        <= 1'b0;
            tx_csum_valid      <= 1'b0;
            tx_csum_eof        <= 1'b0;
            tx_csum_byte       <= 8'd0;

            rx_state           <= RX_IDLE;
            rx_idx             <= 9'd0;
            rx_crc             <= 32'hFFFF_FFFF;
            rx_err_seen        <= 1'b0;
            rx_mac_uni_match   <= 1'b0;
            rx_mac_bcast_match <= 1'b0;
            rx_ethtype_hi      <= 8'd0;
            rx_vlan_det        <= 1'b0;
            rx_vlan_tci_r      <= 16'd0;
            rx_csum_sof        <= 1'b0;
            rx_csum_valid      <= 1'b0;
            rx_csum_eof        <= 1'b0;
            rx_csum_byte       <= 8'd0;
        end else begin
            // Default 1-cycle strobes
            tx_csum_sof   <= 1'b0;
            tx_csum_valid <= 1'b0;
            tx_csum_eof   <= 1'b0;
            rx_csum_sof   <= 1'b0;
            rx_csum_valid <= 1'b0;
            rx_csum_eof   <= 1'b0;

            // -----------------------------------------------------------------
            // APB Register Writes & Auto-Increment Buffer Reads
            // -----------------------------------------------------------------
            if (apb_wr) begin
                case (paddr[7:2])
                    6'h00: begin
                        ctrl_speed_1000m <= pwdata[1];
                        ctrl_tx_csum_en  <= pwdata[2];
                        ctrl_promisc     <= pwdata[3];
                        ctrl_bcast_en    <= pwdata[4];
                        ctrl_rx_en       <= pwdata[5];
                        ctrl_irq_en      <= pwdata[6];
                    end
                    6'h01: begin // STATUS W1C
                        if (pwdata[1]) stat_tx_done  <= 1'b0;
                        if (pwdata[2]) stat_rx_valid <= 1'b0;
                    end
                    6'h02: reg_mac_lo <= pwdata;
                    6'h03: reg_mac_hi <= pwdata[15:0];
                    6'h04: begin // TX_DATA: write 4 bytes (little-endian) or byte stream
                        if (tx_wr_ptr < BUF_BYTES[PTR_W-1:0]) tx_buf[tx_wr_ptr[7:0]] <= pwdata[7:0];
                        if ((tx_wr_ptr + 9'd1) < BUF_BYTES[PTR_W-1:0]) tx_buf[tx_wr_ptr[7:0] + 8'd1] <= pwdata[15:8];
                        if ((tx_wr_ptr + 9'd2) < BUF_BYTES[PTR_W-1:0]) tx_buf[tx_wr_ptr[7:0] + 8'd2] <= pwdata[23:16];
                        if ((tx_wr_ptr + 9'd3) < BUF_BYTES[PTR_W-1:0]) tx_buf[tx_wr_ptr[7:0] + 8'd3] <= pwdata[31:24];
                        tx_wr_ptr <= tx_wr_ptr + 9'd4;
                    end
                    6'h05: tx_len_r  <= pwdata[PTR_W-1:0];
                    6'h06: tx_wr_ptr <= pwdata[PTR_W-1:0];
                    6'h09: rx_rd_ptr <= pwdata[PTR_W-1:0];
                    default: ;
                endcase
            end else if (apb_rd && (paddr[7:2] == 6'h07)) begin
                rx_rd_ptr <= rx_rd_ptr + 9'd4;
            end

            // -----------------------------------------------------------------
            // TX FSM
            // -----------------------------------------------------------------
            case (tx_state)
                TX_IDLE: begin
                    gmii_tx_en <= 1'b0;
                    gmii_txd   <= 8'd0;
                    if (tx_start_pulse) begin
                        tx_idx <= 9'd0;
                        tx_sub <= 4'd0;
                        tx_crc <= 32'hFFFF_FFFF;
                        if (pwdata[2]) begin
                            tx_state <= TX_CSUM_SCAN;
                        end else begin
                            tx_state <= TX_PREAMBLE;
                        end
                    end
                end

                TX_CSUM_SCAN: begin
                    tx_csum_sof   <= (tx_idx == 9'd0);
                    tx_csum_valid <= 1'b1;
                    tx_csum_eof   <= (tx_idx == (tx_len_r - 9'd1));
                    tx_csum_byte  <= tx_buf[tx_idx[7:0]];
                    if (tx_idx == (tx_len_r - 9'd1)) begin
                        tx_idx   <= 9'd0;
                        tx_state <= TX_CSUM_PATCH;
                    end else begin
                        tx_idx <= tx_idx + 9'd1;
                    end
                end

                TX_CSUM_PATCH: begin
                    // Wait 1 cycle for u_tx_csum to latch result, then patch bytes 24..25 if IPv4
                    if (tx_sub == 4'd0) begin
                        tx_sub <= 4'd1;
                    end else begin
                        if (tx_csum_done && tx_csum_is_ipv4 && (tx_len_r >= 9'd34)) begin
                            tx_buf[8'd24] <= tx_csum_val[15:8];
                            tx_buf[8'd25] <= tx_csum_val[7:0];
                        end
                        tx_sub   <= 4'd0;
                        tx_state <= TX_PREAMBLE;
                    end
                end

                TX_PREAMBLE: begin
                    gmii_tx_en <= 1'b1;
                    if (tx_sub < 4'd7) begin
                        gmii_txd <= 8'h55;
                        tx_sub   <= tx_sub + 4'd1;
                    end else begin
                        gmii_txd <= 8'hD5; // SFD
                        tx_sub   <= 4'd0;
                        tx_idx   <= 9'd0;
                        tx_crc   <= 32'hFFFF_FFFF;
                        tx_state <= TX_DATA;
                    end
                end

                TX_DATA: begin
                    gmii_tx_en <= 1'b1;
                    gmii_txd   <= tx_buf[tx_idx[7:0]];
                    tx_crc     <= crc32_next_byte(tx_crc, tx_buf[tx_idx[7:0]]);
                    if (tx_idx == (tx_len_r - 9'd1)) begin
                        tx_sub   <= 4'd0;
                        tx_state <= TX_FCS;
                    end else begin
                        tx_idx <= tx_idx + 9'd1;
                    end
                end

                TX_FCS: begin
                    gmii_tx_en <= 1'b1;
                    case (tx_sub[1:0])
                        2'd0: gmii_txd <= tx_crc_final[7:0];
                        2'd1: gmii_txd <= tx_crc_final[15:8];
                        2'd2: gmii_txd <= tx_crc_final[23:16];
                        2'd3: gmii_txd <= tx_crc_final[31:24];
                    endcase
                    if (tx_sub == 4'd3) begin
                        tx_sub       <= 4'd0;
                        stat_tx_done <= 1'b1;
                        cnt_tx_ok    <= cnt_tx_ok + 16'd1;
                        tx_state     <= TX_IFG;
                    end else begin
                        tx_sub <= tx_sub + 4'd1;
                    end
                end

                TX_IFG: begin
                    gmii_tx_en <= 1'b0;
                    gmii_txd   <= 8'd0;
                    if (tx_sub == 4'd11) begin
                        tx_state <= TX_IDLE;
                    end else begin
                        tx_sub <= tx_sub + 4'd1;
                    end
                end

                default: tx_state <= TX_IDLE;
            endcase

            // -----------------------------------------------------------------
            // RX FSM (GMII 8-bit capture -> MAC Filter + VLAN + IPv4 CSUM + CRC)
            // -----------------------------------------------------------------
            case (rx_state)
                RX_IDLE: begin
                    if (ctrl_rx_en && gmii_rx_dv) begin
                        if (gmii_rxd == 8'hD5) begin
                            rx_idx             <= 9'd0;
                            rx_crc             <= 32'hFFFF_FFFF;
                            rx_err_seen        <= gmii_rx_er;
                            rx_mac_uni_match   <= 1'b1;
                            rx_mac_bcast_match <= 1'b1;
                            rx_vlan_det        <= 1'b0;
                            rx_vlan_tci_r      <= 16'd0;
                            rx_state           <= RX_PAYLOAD;
                        end else if (gmii_rxd == 8'h55) begin
                            rx_state <= RX_PREAMBLE;
                        end
                    end
                end

                RX_PREAMBLE: begin
                    if (!gmii_rx_dv) begin
                        rx_state <= RX_IDLE;
                    end else if (gmii_rxd == 8'hD5) begin
                        rx_idx             <= 9'd0;
                        rx_crc             <= 32'hFFFF_FFFF;
                        rx_err_seen        <= gmii_rx_er;
                        rx_mac_uni_match   <= 1'b1;
                        rx_mac_bcast_match <= 1'b1;
                        rx_vlan_det        <= 1'b0;
                        rx_vlan_tci_r      <= 16'd0;
                        rx_state           <= RX_PAYLOAD;
                    end
                end

                RX_PAYLOAD: begin
                    if (!gmii_rx_dv) begin
                        rx_state <= RX_CHECK;
                    end else begin
                        if (gmii_rx_er) rx_err_seen <= 1'b1;
                        if (rx_idx < BUF_BYTES[PTR_W-1:0]) begin
                            rx_buf[rx_idx[7:0]] <= gmii_rxd;
                        end
                        rx_crc <= crc32_next_byte(rx_crc, gmii_rxd);

                        // L2 Destination MAC Filter (bytes 0..5)
                        if (rx_idx < 9'd6) begin
                            if (gmii_rxd != exp_mac_byte) rx_mac_uni_match   <= 1'b0;
                            if (gmii_rxd != 8'hFF)        rx_mac_bcast_match <= 1'b0;
                        end

                        // IEEE 802.1Q VLAN Tag Detection (EtherType 0x8100 at bytes 12..13, TCI at 14..15)
                        if (rx_idx == 9'd12) rx_ethtype_hi <= gmii_rxd;
                        if (rx_idx == 9'd13) rx_vlan_det   <= (rx_ethtype_hi == 8'h81) && (gmii_rxd == 8'h00);
                        if (rx_idx == 9'd14 && rx_vlan_det) rx_vlan_tci_r[15:8] <= gmii_rxd;
                        if (rx_idx == 9'd15 && rx_vlan_det) rx_vlan_tci_r[7:0]  <= gmii_rxd;

                        // Stream byte into RX IPv4 checksum verifier
                        rx_csum_sof   <= (rx_idx == 9'd0);
                        rx_csum_valid <= 1'b1;
                        rx_csum_byte  <= gmii_rxd;

                        rx_idx <= rx_idx + 9'd1;
                    end
                end

                RX_CHECK: begin
                    if (rx_filter_pass && rx_crc_ok) begin
                        stat_rx_valid      <= 1'b1;
                        stat_rx_crc_err    <= 1'b0;
                        stat_rx_is_ipv4    <= rx_csum_is_ipv4;
                        stat_rx_csum_ok    <= rx_csum_done && rx_csum_ok_w;
                        stat_rx_csum_err   <= rx_csum_done && rx_csum_err_w;
                        stat_rx_vlan_valid <= rx_vlan_det;
                        reg_rx_vlan_tci    <= rx_vlan_tci_r;
                        reg_rx_len         <= rx_idx - 9'd4; // Strip 4-byte FCS
                        cnt_rx_ok          <= cnt_rx_ok + 16'd1;
                    end else begin
                        stat_rx_crc_err <= !rx_crc_ok;
                        cnt_rx_drop     <= cnt_rx_drop + 16'd1;
                    end
                    rx_state <= RX_IDLE;
                end

                default: rx_state <= RX_IDLE;
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // APB Read Mux
    // -------------------------------------------------------------------------
    always @(*) begin
        case (paddr[7:2])
            6'h00: prdata = {25'd0, ctrl_irq_en, ctrl_rx_en, ctrl_bcast_en, ctrl_promisc,
                             ctrl_tx_csum_en, ctrl_speed_1000m, 1'b0};
            6'h01: prdata = {24'd0, stat_rx_vlan_valid, stat_rx_is_ipv4, stat_rx_crc_err,
                             stat_rx_csum_err, stat_rx_csum_ok, stat_rx_valid, stat_tx_done, tx_busy};
            6'h02: prdata = reg_mac_lo;
            6'h03: prdata = {16'd0, reg_mac_hi};
            6'h05: prdata = {{(32-PTR_W){1'b0}}, tx_len_r};
            6'h06: prdata = {{(32-PTR_W){1'b0}}, tx_wr_ptr};
            6'h07: prdata = {rx_buf[rx_rd_ptr[7:0] + 8'd3], rx_buf[rx_rd_ptr[7:0] + 8'd2],
                             rx_buf[rx_rd_ptr[7:0] + 8'd1], rx_buf[rx_rd_ptr[7:0]]};
            6'h08: prdata = {{(32-PTR_W){1'b0}}, reg_rx_len};
            6'h09: prdata = {{(32-PTR_W){1'b0}}, rx_rd_ptr};
            6'h0a: prdata = {15'd0, stat_rx_vlan_valid, reg_rx_vlan_tci};
            6'h0b: prdata = {16'd0, cnt_tx_ok};
            6'h0c: prdata = {16'd0, cnt_rx_ok};
            6'h0d: prdata = {16'd0, cnt_rx_drop};
            default: prdata = 32'd0;
        endcase
    end

endmodule
