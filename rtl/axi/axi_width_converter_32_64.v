// =============================================================================
// File Name: axi_width_converter_32_64.v
// Design:    Synthesizable AXI4 32-bit <-> 64-bit Data Width Converters
// Description:
//   Provides two clean, single-outstanding AXI4 width-adaptation bridges so
//   32-bit masters/slaves (DMA, JTAG, APB bridge, QSPI XIP, Boot ROM) can
//   interoperate seamlessly with a 64-bit main-memory AXI4 backbone:
//
//   1. axi_upsizer_32_to_64:
//      32-bit AXI4 Slave -> 64-bit AXI4 Master.
//      Steers write data/strobes into [31:0] or [63:32] and extracts read data
//      from [31:0] or [63:32] based on beat address bit [2], supporting single
//      beats and INCR/FIXED bursts with full byte-strobe accuracy.
//
//   2. axi_downsizer_64_to_32:
//      64-bit AXI4 Slave -> 32-bit AXI4 Master.
//      Splits 64-bit beats (size == 3'b011) into 2 x 32-bit beats on the
//      downstream 32-bit bus (awlen/arlen = 2*(len+1)-1, size = 3'b010) and
//      passes narrow (<= 32-bit) transfers 1:1 with lane extraction.
// =============================================================================

module axi_upsizer_32_to_64 #(
    parameter integer IDW = 4,
    parameter integer AW  = 32,
    parameter         READ_ONLY = 1'b0
) (
    input  wire           clk,
    input  wire           rst_n,

    // 32-bit AXI4 Slave Interface
    input  wire [IDW-1:0] s_awid,
    input  wire [AW-1:0]  s_awaddr,
    input  wire [7:0]     s_awlen,
    input  wire [2:0]     s_awsize,
    input  wire [1:0]     s_awburst,
    input  wire [1:0]     s_awlock,
    input  wire [3:0]     s_awcache,
    input  wire [2:0]     s_awprot,
    input  wire           s_awvalid,
    output wire           s_awready,

    input  wire [31:0]    s_wdata,
    input  wire [3:0]     s_wstrb,
    input  wire           s_wlast,
    input  wire           s_wvalid,
    output wire           s_wready,

    output wire [IDW-1:0] s_bid,
    output wire [1:0]     s_bresp,
    output wire           s_bvalid,
    input  wire           s_bready,

    input  wire [IDW-1:0] s_arid,
    input  wire [AW-1:0]  s_araddr,
    input  wire [7:0]     s_arlen,
    input  wire [2:0]     s_arsize,
    input  wire [1:0]     s_arburst,
    input  wire [1:0]     s_arlock,
    input  wire [3:0]     s_arcache,
    input  wire [2:0]     s_arprot,
    input  wire           s_arvalid,
    output wire           s_arready,

    output wire [IDW-1:0] s_rid,
    output wire [31:0]    s_rdata,
    output wire [1:0]     s_rresp,
    output wire           s_rlast,
    output wire           s_rvalid,
    input  wire           s_rready,

    // 64-bit AXI4 Master Interface
    output wire [IDW-1:0] m_awid,
    output wire [AW-1:0]  m_awaddr,
    output wire [7:0]     m_awlen,
    output wire [2:0]     m_awsize,
    output wire [1:0]     m_awburst,
    output wire [1:0]     m_awlock,
    output wire [3:0]     m_awcache,
    output wire [2:0]     m_awprot,
    output wire           m_awvalid,
    input  wire           m_awready,

    output wire [63:0]    m_wdata,
    output wire [7:0]     m_wstrb,
    output wire           m_wlast,
    output wire           m_wvalid,
    input  wire           m_wready,

    input  wire [IDW-1:0] m_bid,
    input  wire [1:0]     m_bresp,
    input  wire           m_bvalid,
    output wire           m_bready,

    output reg  [IDW-1:0] m_arid,
    output reg  [AW-1:0]  m_araddr,
    output reg  [7:0]     m_arlen,
    output reg  [2:0]     m_arsize,
    output reg  [1:0]     m_arburst,
    output reg  [1:0]     m_arlock,
    output reg  [3:0]     m_arcache,
    output reg  [2:0]     m_arprot,
    output reg            m_arvalid,
    input  wire           m_arready,

    input  wire [IDW-1:0] m_rid,
    input  wire [63:0]    m_rdata,
    input  wire [1:0]     m_rresp,
    input  wire           m_rlast,
    input  wire           m_rvalid,
    output wire           m_rready
);

    // =========================================================================
    // Write Channel Upsizer (32b -> 64b lane-steered)
    // =========================================================================
    generate
        if (READ_ONLY == 1'b0) begin : g_wr_upsize
            localparam [1:0] W_IDLE = 2'd0;
            localparam [1:0] W_AW   = 2'd1;
            localparam [1:0] W_DATA = 2'd2;
            localparam [1:0] W_B    = 2'd3;

            reg [1:0]     w_state;
            reg [AW-1:0]  w_addr;
            reg [2:0]     w_size;
            reg [1:0]     w_burst;
            reg [IDW-1:0] m_awid_r;
            reg [AW-1:0]  m_awaddr_r;
            reg [7:0]     m_awlen_r;
            reg [2:0]     m_awsize_r;
            reg [1:0]     m_awburst_r;
            reg [1:0]     m_awlock_r;
            reg [3:0]     m_awcache_r;
            reg [2:0]     m_awprot_r;
            reg           m_awvalid_r;
            reg [IDW-1:0] s_bid_r;
            reg [1:0]     s_bresp_r;
            reg           s_bvalid_r;

            wire [AW-1:0] w_stride = ({{(AW-1){1'b0}}, 1'b1} << w_size);

            assign m_awid    = m_awid_r;
            assign m_awaddr  = m_awaddr_r;
            assign m_awlen   = m_awlen_r;
            assign m_awsize  = m_awsize_r;
            assign m_awburst = m_awburst_r;
            assign m_awlock  = m_awlock_r;
            assign m_awcache = m_awcache_r;
            assign m_awprot  = m_awprot_r;
            assign m_awvalid = m_awvalid_r;
            assign s_bid     = s_bid_r;
            assign s_bresp   = s_bresp_r;
            assign s_bvalid  = s_bvalid_r;

            assign s_awready = (w_state == W_IDLE);
            assign m_wvalid  = (w_state == W_DATA) && s_wvalid;
            assign s_wready  = (w_state == W_DATA) && m_wready;
            assign m_wdata   = w_addr[2] ? {s_wdata, 32'd0} : {32'd0, s_wdata};
            assign m_wstrb   = w_addr[2] ? {s_wstrb, 4'h0}  : {4'h0, s_wstrb};
            assign m_wlast   = s_wlast;
            assign m_bready  = (w_state == W_B) && !s_bvalid_r;

            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    w_state     <= W_IDLE;
                    w_addr      <= {AW{1'b0}};
                    w_size      <= 3'd2;
                    w_burst     <= 2'b01;
                    m_awid_r    <= {IDW{1'b0}};
                    m_awaddr_r  <= {AW{1'b0}};
                    m_awlen_r   <= 8'd0;
                    m_awsize_r  <= 3'd2;
                    m_awburst_r <= 2'b01;
                    m_awlock_r  <= 2'b00;
                    m_awcache_r <= 4'b0000;
                    m_awprot_r  <= 3'b000;
                    m_awvalid_r <= 1'b0;
                    s_bid_r     <= {IDW{1'b0}};
                    s_bresp_r   <= 2'b00;
                    s_bvalid_r  <= 1'b0;
                end else begin
                    case (w_state)
                        W_IDLE: begin
                            if (s_awvalid) begin
                                m_awid_r    <= s_awid;
                                m_awaddr_r  <= s_awaddr;
                                m_awlen_r   <= s_awlen;
                                m_awsize_r  <= s_awsize;
                                m_awburst_r <= s_awburst;
                                m_awlock_r  <= s_awlock;
                                m_awcache_r <= s_awcache;
                                m_awprot_r  <= s_awprot;
                                m_awvalid_r <= 1'b1;
                                w_addr      <= s_awaddr;
                                w_size      <= s_awsize;
                                w_burst     <= s_awburst;
                                w_state     <= W_AW;
                            end
                        end

                        W_AW: begin
                            if (m_awvalid_r && m_awready) begin
                                m_awvalid_r <= 1'b0;
                                w_state     <= W_DATA;
                            end
                        end

                        W_DATA: begin
                            if (s_wvalid && m_wready) begin
                                if (s_wlast) begin
                                    w_state <= W_B;
                                end else if (w_burst != 2'b00) begin
                                    w_addr <= w_addr + w_stride;
                                end
                            end
                        end

                        W_B: begin
                            if (!s_bvalid_r && m_bvalid) begin
                                s_bid_r    <= m_bid;
                                s_bresp_r  <= m_bresp;
                                s_bvalid_r <= 1'b1;
                            end else if (s_bvalid_r && s_bready) begin
                                s_bvalid_r <= 1'b0;
                                w_state    <= W_IDLE;
                            end
                        end

                        default: begin
                            w_state <= W_IDLE;
                        end
                    endcase
                end
            end
        end else begin : g_ro_tieoff
            wire _unused_ro = &{1'b0, s_awid, s_awaddr, s_awlen, s_awsize, s_awburst,
                                s_awlock, s_awcache, s_awprot, s_awvalid,
                                s_wdata, s_wstrb, s_wlast, s_wvalid, s_bready,
                                m_awready, m_wready, m_bid, m_bresp, m_bvalid};
            assign s_awready = 1'b0;
            assign s_wready  = 1'b0;
            assign s_bid     = {IDW{1'b0}};
            assign s_bresp   = 2'b00;
            assign s_bvalid  = 1'b0;
            assign m_awid    = {IDW{1'b0}};
            assign m_awaddr  = {AW{1'b0}};
            assign m_awlen   = 8'd0;
            assign m_awsize  = 3'd2;
            assign m_awburst = 2'b01;
            assign m_awlock  = 2'b00;
            assign m_awcache = 4'b0000;
            assign m_awprot  = 3'b000;
            assign m_awvalid = 1'b0;
            assign m_wdata   = 64'd0;
            assign m_wstrb   = 8'd0;
            assign m_wlast   = 1'b0;
            assign m_wvalid  = 1'b0;
            assign m_bready  = 1'b0;
        end
    endgenerate

    // =========================================================================
    // Read Channel Upsizer (64b -> 32b lane-extracted)
    // =========================================================================
    localparam [1:0] R_IDLE = 2'd0;
    localparam [1:0] R_AR   = 2'd1;
    localparam [1:0] R_DATA = 2'd2;

    reg [1:0]    r_state;
    reg [AW-1:0] r_addr;
    reg [2:0]    r_size;
    reg [1:0]    r_burst;

    wire [AW-1:0] r_stride = ({{(AW-1){1'b0}}, 1'b1} << r_size);

    assign s_arready = (r_state == R_IDLE);
    assign s_rvalid  = (r_state == R_DATA) && m_rvalid;
    assign m_rready  = (r_state == R_DATA) && s_rready;
    assign s_rid     = m_rid;
    assign s_rdata   = r_addr[2] ? m_rdata[63:32] : m_rdata[31:0];
    assign s_rresp   = m_rresp;
    assign s_rlast   = m_rlast;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_state   <= R_IDLE;
            r_addr    <= {AW{1'b0}};
            r_size    <= 3'd2;
            r_burst   <= 2'b01;
            m_arid    <= {IDW{1'b0}};
            m_araddr  <= {AW{1'b0}};
            m_arlen   <= 8'd0;
            m_arsize  <= 3'd2;
            m_arburst <= 2'b01;
            m_arlock  <= 2'b00;
            m_arcache <= 4'b0000;
            m_arprot  <= 3'b000;
            m_arvalid <= 1'b0;
        end else begin
            case (r_state)
                R_IDLE: begin
                    if (s_arvalid) begin
                        m_arid    <= s_arid;
                        m_araddr  <= s_araddr;
                        m_arlen   <= s_arlen;
                        m_arsize  <= s_arsize;
                        m_arburst <= s_arburst;
                        m_arlock  <= s_arlock;
                        m_arcache <= s_arcache;
                        m_arprot  <= s_arprot;
                        m_arvalid <= 1'b1;
                        r_addr    <= s_araddr;
                        r_size    <= s_arsize;
                        r_burst   <= s_arburst;
                        r_state   <= R_AR;
                    end
                end

                R_AR: begin
                    if (m_arvalid && m_arready) begin
                        m_arvalid <= 1'b0;
                        r_state   <= R_DATA;
                    end
                end

                R_DATA: begin
                    if (m_rvalid && s_rready) begin
                        if (m_rlast) begin
                            r_state <= R_IDLE;
                        end else if (r_burst != 2'b00) begin
                            r_addr <= r_addr + r_stride;
                        end
                    end
                end

                default: begin
                    r_state <= R_IDLE;
                end
            endcase
        end
    end

endmodule

module axi_downsizer_64_to_32 #(
    parameter integer IDW = 4,
    parameter integer AW  = 32
) (
    input  wire           clk,
    input  wire           rst_n,

    // 64-bit AXI4 Slave Interface
    input  wire [IDW-1:0] s_awid,
    input  wire [AW-1:0]  s_awaddr,
    input  wire [7:0]     s_awlen,
    input  wire [2:0]     s_awsize,
    input  wire [1:0]     s_awburst,
    input  wire [1:0]     s_awlock,
    input  wire [3:0]     s_awcache,
    input  wire [2:0]     s_awprot,
    input  wire           s_awvalid,
    output wire           s_awready,

    input  wire [63:0]    s_wdata,
    input  wire [7:0]     s_wstrb,
    input  wire           s_wlast,
    input  wire           s_wvalid,
    output wire           s_wready,

    output wire [IDW-1:0] s_bid,
    output wire [1:0]     s_bresp,
    output wire           s_bvalid,
    input  wire           s_bready,

    input  wire [IDW-1:0] s_arid,
    input  wire [AW-1:0]  s_araddr,
    input  wire [7:0]     s_arlen,
    input  wire [2:0]     s_arsize,
    input  wire [1:0]     s_arburst,
    input  wire [1:0]     s_arlock,
    input  wire [3:0]     s_arcache,
    input  wire [2:0]     s_arprot,
    input  wire           s_arvalid,
    output wire           s_arready,

    output reg  [IDW-1:0] s_rid,
    output reg  [63:0]    s_rdata,
    output reg  [1:0]     s_rresp,
    output reg            s_rlast,
    output reg            s_rvalid,
    input  wire           s_rready,

    // 32-bit AXI4 Master Interface
    output reg  [IDW-1:0] m_awid,
    output reg  [AW-1:0]  m_awaddr,
    output reg  [7:0]     m_awlen,
    output reg  [2:0]     m_awsize,
    output reg  [1:0]     m_awburst,
    output reg  [1:0]     m_awlock,
    output reg  [3:0]     m_awcache,
    output reg  [2:0]     m_awprot,
    output reg            m_awvalid,
    input  wire           m_awready,

    output reg  [31:0]    m_wdata,
    output reg  [3:0]     m_wstrb,
    output reg            m_wlast,
    output reg            m_wvalid,
    input  wire           m_wready,

    input  wire [IDW-1:0] m_bid,
    input  wire [1:0]     m_bresp,
    input  wire           m_bvalid,
    output wire           m_bready,

    output reg  [IDW-1:0] m_arid,
    output reg  [AW-1:0]  m_araddr,
    output reg  [7:0]     m_arlen,
    output reg  [2:0]     m_arsize,
    output reg  [1:0]     m_arburst,
    output reg  [1:0]     m_arlock,
    output reg  [3:0]     m_arcache,
    output reg  [2:0]     m_arprot,
    output reg            m_arvalid,
    input  wire           m_arready,

    input  wire [IDW-1:0] m_rid,
    input  wire [31:0]    m_rdata,
    input  wire [1:0]     m_rresp,
    input  wire           m_rlast,
    input  wire           m_rvalid,
    output wire           m_rready
);

    // =========================================================================
    // Write Channel Downsizer (64b -> 2 x 32b or narrow 1:1)
    // =========================================================================
    localparam [2:0] W_IDLE    = 3'd0;
    localparam [2:0] W_AW      = 3'd1;
    localparam [2:0] W_ACCEPT  = 3'd2;
    localparam [2:0] W_SEND_LO = 3'd3;
    localparam [2:0] W_SEND_HI = 3'd4;
    localparam [2:0] W_B       = 3'd5;

    reg [2:0]    w_state;
    reg          w_wide;
    reg [AW-1:0] w_addr;
    reg [2:0]    w_size;
    reg [1:0]    w_burst;
    reg [63:0]   w_data_buf;
    reg [7:0]    w_strb_buf;
    reg          w_last_buf;

    wire [AW-1:0] w_stride = ({{(AW-1){1'b0}}, 1'b1} << w_size);

    assign s_awready = (w_state == W_IDLE);
    assign s_wready  = (w_state == W_ACCEPT);
    assign m_bready  = (w_state == W_B) && !s_bvalid;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_state    <= W_IDLE;
            w_wide     <= 1'b0;
            w_addr     <= {AW{1'b0}};
            w_size     <= 3'd2;
            w_burst    <= 2'b01;
            w_data_buf <= 64'd0;
            w_strb_buf <= 8'h00;
            w_last_buf <= 1'b0;
            m_awid     <= {IDW{1'b0}};
            m_awaddr   <= {AW{1'b0}};
            m_awlen    <= 8'd0;
            m_awsize   <= 3'd2;
            m_awburst  <= 2'b01;
            m_awlock   <= 2'b00;
            m_awcache  <= 4'b0000;
            m_awprot   <= 3'b000;
            m_awvalid  <= 1'b0;
            m_wdata    <= 32'd0;
            m_wstrb    <= 4'h0;
            m_wlast    <= 1'b0;
            m_wvalid   <= 1'b0;
            s_bid      <= {IDW{1'b0}};
            s_bresp    <= 2'b00;
            s_bvalid   <= 1'b0;
        end else begin
            case (w_state)
                W_IDLE: begin
                    if (s_awvalid) begin
                        w_wide    <= (s_awsize == 3'b011);
                        w_addr    <= s_awaddr;
                        w_size    <= s_awsize;
                        w_burst   <= s_awburst;
                        m_awid    <= s_awid;
                        m_awaddr  <= (s_awsize == 3'b011) ? {s_awaddr[AW-1:3], 3'b000} : s_awaddr;
                        m_awlen   <= (s_awsize == 3'b011) ? {s_awlen[6:0], 1'b1} : s_awlen;
                        m_awsize  <= (s_awsize == 3'b011) ? 3'b010 : s_awsize;
                        m_awburst <= s_awburst;
                        m_awlock  <= s_awlock;
                        m_awcache <= s_awcache;
                        m_awprot  <= s_awprot;
                        m_awvalid <= 1'b1;
                        w_state   <= W_AW;
                    end
                end

                W_AW: begin
                    if (m_awvalid && m_awready) begin
                        m_awvalid <= 1'b0;
                        w_state   <= W_ACCEPT;
                    end
                end

                W_ACCEPT: begin
                    if (s_wvalid) begin
                        w_data_buf <= s_wdata;
                        w_strb_buf <= s_wstrb;
                        w_last_buf <= s_wlast;
                        m_wvalid   <= 1'b1;
                        if (w_wide) begin
                            m_wdata <= s_wdata[31:0];
                            m_wstrb <= s_wstrb[3:0];
                            m_wlast <= 1'b0;
                            w_state <= W_SEND_LO;
                        end else begin
                            m_wdata <= w_addr[2] ? s_wdata[63:32] : s_wdata[31:0];
                            m_wstrb <= w_addr[2] ? s_wstrb[7:4]   : s_wstrb[3:0];
                            m_wlast <= s_wlast;
                            w_state <= W_SEND_HI;
                        end
                    end
                end

                W_SEND_LO: begin
                    if (m_wvalid && m_wready) begin
                        m_wdata  <= w_data_buf[63:32];
                        m_wstrb  <= w_strb_buf[7:4];
                        m_wlast  <= w_last_buf;
                        m_wvalid <= 1'b1;
                        w_state  <= W_SEND_HI;
                    end
                end

                W_SEND_HI: begin
                    if (m_wvalid && m_wready) begin
                        m_wvalid <= 1'b0;
                        m_wlast  <= 1'b0;
                        if (w_last_buf) begin
                            w_state <= W_B;
                        end else begin
                            if (w_burst != 2'b00) begin
                                w_addr <= w_addr + w_stride;
                            end
                            w_state <= W_ACCEPT;
                        end
                    end
                end

                W_B: begin
                    if (!s_bvalid && m_bvalid) begin
                        s_bid    <= m_bid;
                        s_bresp  <= m_bresp;
                        s_bvalid <= 1'b1;
                    end else if (s_bvalid && s_bready) begin
                        s_bvalid <= 1'b0;
                        w_state  <= W_IDLE;
                    end
                end

                default: begin
                    w_state <= W_IDLE;
                end
            endcase
        end
    end

    // =========================================================================
    // Read Channel Downsizer (2 x 32b -> 64b or narrow 1:1)
    // =========================================================================
    localparam [2:0] R_IDLE    = 3'd0;
    localparam [2:0] R_AR      = 3'd1;
    localparam [2:0] R_RECV_LO = 3'd2;
    localparam [2:0] R_RECV_HI = 3'd3;
    localparam [2:0] R_SEND    = 3'd4;

    reg [2:0]    r_state;
    reg          r_wide;
    reg [AW-1:0] r_addr;
    reg [2:0]    r_size;
    reg [1:0]    r_burst;
    reg [31:0]   r_lo_buf;
    reg [1:0]    r_resp_lo;

    wire [AW-1:0] r_stride = ({{(AW-1){1'b0}}, 1'b1} << r_size);

    assign s_arready = (r_state == R_IDLE);
    assign m_rready  = (r_state == R_RECV_LO) || (r_state == R_RECV_HI);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_state   <= R_IDLE;
            r_wide    <= 1'b0;
            r_addr    <= {AW{1'b0}};
            r_size    <= 3'd2;
            r_burst   <= 2'b01;
            r_lo_buf  <= 32'd0;
            r_resp_lo <= 2'b00;
            m_arid    <= {IDW{1'b0}};
            m_araddr  <= {AW{1'b0}};
            m_arlen   <= 8'd0;
            m_arsize  <= 3'd2;
            m_arburst <= 2'b01;
            m_arlock  <= 2'b00;
            m_arcache <= 4'b0000;
            m_arprot  <= 3'b000;
            m_arvalid <= 1'b0;
            s_rid     <= {IDW{1'b0}};
            s_rdata   <= 64'd0;
            s_rresp   <= 2'b00;
            s_rlast   <= 1'b0;
            s_rvalid  <= 1'b0;
        end else begin
            case (r_state)
                R_IDLE: begin
                    if (s_arvalid) begin
                        r_wide    <= (s_arsize == 3'b011);
                        r_addr    <= s_araddr;
                        r_size    <= s_arsize;
                        r_burst   <= s_arburst;
                        m_arid    <= s_arid;
                        m_araddr  <= (s_arsize == 3'b011) ? {s_araddr[AW-1:3], 3'b000} : s_araddr;
                        m_arlen   <= (s_arsize == 3'b011) ? {s_arlen[6:0], 1'b1} : s_arlen;
                        m_arsize  <= (s_arsize == 3'b011) ? 3'b010 : s_arsize;
                        m_arburst <= s_arburst;
                        m_arlock  <= s_arlock;
                        m_arcache <= s_arcache;
                        m_arprot  <= s_arprot;
                        m_arvalid <= 1'b1;
                        r_state   <= R_AR;
                    end
                end

                R_AR: begin
                    if (m_arvalid && m_arready) begin
                        m_arvalid <= 1'b0;
                        r_state   <= r_wide ? R_RECV_LO : R_RECV_HI;
                    end
                end

                R_RECV_LO: begin
                    if (m_rvalid) begin
                        r_lo_buf  <= m_rdata;
                        r_resp_lo <= m_rresp;
                        r_state   <= R_RECV_HI;
                    end
                end

                R_RECV_HI: begin
                    if (m_rvalid) begin
                        s_rid    <= m_rid;
                        s_rlast  <= m_rlast;
                        s_rvalid <= 1'b1;
                        if (r_wide) begin
                            s_rdata <= {m_rdata, r_lo_buf};
                            s_rresp <= (r_resp_lo != 2'b00) ? r_resp_lo : m_rresp;
                        end else begin
                            s_rdata <= r_addr[2] ? {m_rdata, 32'd0} : {32'd0, m_rdata};
                            s_rresp <= m_rresp;
                        end
                        r_state <= R_SEND;
                    end
                end

                R_SEND: begin
                    if (s_rvalid && s_rready) begin
                        s_rvalid <= 1'b0;
                        if (s_rlast) begin
                            s_rlast <= 1'b0;
                            r_state <= R_IDLE;
                        end else begin
                            if (r_burst != 2'b00) begin
                                r_addr <= r_addr + r_stride;
                            end
                            r_state <= r_wide ? R_RECV_LO : R_RECV_HI;
                        end
                    end
                end

                default: begin
                    r_state <= R_IDLE;
                end
            endcase
        end
    end

endmodule
