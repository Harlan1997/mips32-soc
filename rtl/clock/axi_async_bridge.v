// =============================================================================
// File Name: axi_async_bridge.v
// Design:    5-Channel Asynchronous AXI4 Clock-Domain Crossing Bridge
// Description:
//   Pure-synthesizable AXI4 CDC bridge built on 5 instances of the formally
//   verified rtl/clock/async_fifo.v (AW, W, B, AR, R channels).
//   Supports arbitrary asynchronous clock ratios, bursts, and backpressure.
// =============================================================================

module axi_async_bridge #(
    parameter integer IDW       = 4,
    parameter integer AW        = 32,
    parameter integer DW        = 32,
    parameter integer ADDR_BITS = 3   // FIFO depth = 2^ADDR_BITS = 8
) (
    // ---- Upstream Slave Port (s_clk domain) ----
    input  wire            s_clk,
    input  wire            s_rst_n,

    input  wire [IDW-1:0]  s_awid,
    input  wire [AW-1:0]   s_awaddr,
    input  wire [7:0]      s_awlen,
    input  wire [2:0]      s_awsize,
    input  wire [1:0]      s_awburst,
    input  wire            s_awvalid,
    output wire            s_awready,

    input  wire [DW-1:0]   s_wdata,
    input  wire [DW/8-1:0] s_wstrb,
    input  wire            s_wlast,
    input  wire            s_wvalid,
    output wire            s_wready,

    output wire [IDW-1:0]  s_bid,
    output wire [1:0]      s_bresp,
    output wire            s_bvalid,
    input  wire            s_bready,

    input  wire [IDW-1:0]  s_arid,
    input  wire [AW-1:0]   s_araddr,
    input  wire [7:0]      s_arlen,
    input  wire [2:0]      s_arsize,
    input  wire [1:0]      s_arburst,
    input  wire            s_arvalid,
    output wire            s_arready,

    output wire [IDW-1:0]  s_rid,
    output wire [DW-1:0]   s_rdata,
    output wire [1:0]      s_rresp,
    output wire            s_rlast,
    output wire            s_rvalid,
    input  wire            s_rready,

    // ---- Downstream Master Port (m_clk domain) ----
    input  wire            m_clk,
    input  wire            m_rst_n,

    output wire [IDW-1:0]  m_awid,
    output wire [AW-1:0]   m_awaddr,
    output wire [7:0]      m_awlen,
    output wire [2:0]      m_awsize,
    output wire [1:0]      m_awburst,
    output wire            m_awvalid,
    input  wire            m_awready,

    output wire [DW-1:0]   m_wdata,
    output wire [DW/8-1:0] m_wstrb,
    output wire            m_wlast,
    output wire            m_wvalid,
    input  wire            m_wready,

    input  wire [IDW-1:0]  m_bid,
    input  wire [1:0]      m_bresp,
    input  wire            m_bvalid,
    output wire            m_bready,

    output wire [IDW-1:0]  m_arid,
    output wire [AW-1:0]   m_araddr,
    output wire [7:0]      m_arlen,
    output wire [2:0]      m_arsize,
    output wire [1:0]      m_arburst,
    output wire            m_arvalid,
    input  wire            m_arready,

    input  wire [IDW-1:0]  m_rid,
    input  wire [DW-1:0]   m_rdata,
    input  wire [1:0]      m_rresp,
    input  wire            m_rlast,
    input  wire            m_rvalid,
    output wire            m_rready
);

    localparam integer AW_W = IDW + AW + 8 + 3 + 2;
    localparam integer W_W  = DW + (DW/8) + 1;
    localparam integer B_W  = IDW + 2;
    localparam integer AR_W = IDW + AW + 8 + 3 + 2;
    localparam integer R_W  = IDW + DW + 2 + 1;

    // 1. AW FIFO (s_clk -> m_clk)
    wire aw_full, aw_empty;
    assign s_awready = !aw_full;
    assign m_awvalid = !aw_empty;
    async_fifo #(.DATA_WIDTH(AW_W), .DEPTH_LOG2(ADDR_BITS)) u_aw_fifo (
        .wr_clk   (s_clk),
        .wr_rst_n (s_rst_n),
        .wr_en    (s_awvalid && s_awready),
        .wr_data  ({s_awid, s_awaddr, s_awlen, s_awsize, s_awburst}),
        .wr_full  (aw_full),
        .rd_clk   (m_clk),
        .rd_rst_n (m_rst_n),
        .rd_en    (m_awvalid && m_awready),
        .rd_data  ({m_awid, m_awaddr, m_awlen, m_awsize, m_awburst}),
        .rd_empty (aw_empty)
    );

    // 2. W FIFO (s_clk -> m_clk)
    wire w_full, w_empty;
    assign s_wready = !w_full;
    assign m_wvalid = !w_empty;
    async_fifo #(.DATA_WIDTH(W_W), .DEPTH_LOG2(ADDR_BITS)) u_w_fifo (
        .wr_clk   (s_clk),
        .wr_rst_n (s_rst_n),
        .wr_en    (s_wvalid && s_wready),
        .wr_data  ({s_wdata, s_wstrb, s_wlast}),
        .wr_full  (w_full),
        .rd_clk   (m_clk),
        .rd_rst_n (m_rst_n),
        .rd_en    (m_wvalid && m_wready),
        .rd_data  ({m_wdata, m_wstrb, m_wlast}),
        .rd_empty (w_empty)
    );

    // 3. B FIFO (m_clk -> s_clk)
    wire b_full, b_empty;
    assign m_bready = !b_full;
    assign s_bvalid = !b_empty;
    async_fifo #(.DATA_WIDTH(B_W), .DEPTH_LOG2(ADDR_BITS)) u_b_fifo (
        .wr_clk   (m_clk),
        .wr_rst_n (m_rst_n),
        .wr_en    (m_bvalid && m_bready),
        .wr_data  ({m_bid, m_bresp}),
        .wr_full  (b_full),
        .rd_clk   (s_clk),
        .rd_rst_n (s_rst_n),
        .rd_en    (s_bvalid && s_bready),
        .rd_data  ({s_bid, s_bresp}),
        .rd_empty (b_empty)
    );

    // 4. AR FIFO (s_clk -> m_clk)
    wire ar_full, ar_empty;
    assign s_arready = !ar_full;
    assign m_arvalid = !ar_empty;
    async_fifo #(.DATA_WIDTH(AR_W), .DEPTH_LOG2(ADDR_BITS)) u_ar_fifo (
        .wr_clk   (s_clk),
        .wr_rst_n (s_rst_n),
        .wr_en    (s_arvalid && s_arready),
        .wr_data  ({s_arid, s_araddr, s_arlen, s_arsize, s_arburst}),
        .wr_full  (ar_full),
        .rd_clk   (m_clk),
        .rd_rst_n (m_rst_n),
        .rd_en    (m_arvalid && m_arready),
        .rd_data  ({m_arid, m_araddr, m_arlen, m_arsize, m_arburst}),
        .rd_empty (ar_empty)
    );

    // 5. R FIFO (m_clk -> s_clk)
    wire r_full, r_empty;
    assign m_rready = !r_full;
    assign s_rvalid = !r_empty;
    async_fifo #(.DATA_WIDTH(R_W), .DEPTH_LOG2(ADDR_BITS)) u_r_fifo (
        .wr_clk   (m_clk),
        .wr_rst_n (m_rst_n),
        .wr_en    (m_rvalid && m_rready),
        .wr_data  ({m_rid, m_rdata, m_rresp, m_rlast}),
        .wr_full  (r_full),
        .rd_clk   (s_clk),
        .rd_rst_n (s_rst_n),
        .rd_en    (s_rvalid && s_rready),
        .rd_data  ({s_rid, s_rdata, s_rresp, s_rlast}),
        .rd_empty (r_empty)
    );

endmodule
