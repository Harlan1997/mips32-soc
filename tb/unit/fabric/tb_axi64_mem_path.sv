`timescale 1ns/1ps
`include "soc_config.vh"

// =============================================================================
// tb_axi64_mem_path.sv
// End-to-end verification & cycle benchmark for the v3.1.0 64-bit AXI4 main
// memory path:
//   - scu_axi_bridge(64) -> axi_crossbar(DW=64) -> l2_cache_wt(64) -> axi_sram(64)
//   - axi_upsizer_32_to_64 (32b master -> 64b crossbar -> 64b L2/SRAM)
//   - axi_downsizer_64_to_32 (64b crossbar -> 32b slave)
//   - 32-bit reference path vs 64-bit path cycle-count speedup measurement
// =============================================================================

module tb_axi64_mem_path;
    reg clk;
    reg rst_n;
    integer err_cnt;
    integer cyc_cnt;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) cyc_cnt <= 0;
        else        cyc_cnt <= cyc_cnt + 1;
    end

    // =========================================================================
    // PATH A: 32-bit Reference Path (8 beats per 256-bit cacheline)
    //   scu_axi_bridge(32) -> l2_cache_wt(32) -> axi_sram(32)
    // =========================================================================
    reg          a_req_valid;
    wire         a_req_ready;
    reg          a_req_we;
    reg  [26:0]  a_req_addr;
    reg  [255:0] a_req_wdata;
    wire         a_resp_valid;
    wire [255:0] a_resp_rdata;

    wire [3:0]  a_awid, a_bid, a_arid, a_rid;
    wire [31:0] a_awaddr, a_wdata, a_araddr, a_rdata;
    wire [7:0]  a_awlen, a_arlen;
    wire [2:0]  a_awsize, a_arsize, a_awprot, a_arprot;
    wire [1:0]  a_awburst, a_arburst, a_awlock, a_arlock, a_bresp, a_rresp;
    wire [3:0]  a_awcache, a_arcache, a_wstrb;
    wire        a_awvalid, a_awready, a_wlast, a_wvalid, a_wready;
    wire        a_bvalid, a_bready, a_arvalid, a_arready, a_rlast, a_rvalid, a_rready;

    wire [3:0]  al2_awid, al2_bid, al2_arid, al2_rid;
    wire [31:0] al2_awaddr, al2_wdata, al2_araddr, al2_rdata;
    wire [7:0]  al2_awlen, al2_arlen;
    wire [2:0]  al2_awsize, al2_arsize;
    wire [1:0]  al2_awburst, al2_arburst, al2_bresp, al2_rresp;
    wire [3:0]  al2_wstrb;
    wire        al2_awvalid, al2_awready, al2_wlast, al2_wvalid, al2_wready;
    wire        al2_bvalid, al2_bready, al2_arvalid, al2_arready, al2_rlast, al2_rvalid, al2_rready;

    scu_axi_bridge #(
        .LINE_BITS  (256),
        .TAG_W      (27),
        .DATA_WIDTH (32)
    ) u_scu32 (
        .clk           (clk),
        .rst_n         (rst_n),
        .l2_req_valid  (a_req_valid),
        .l2_req_ready  (a_req_ready),
        .l2_req_we     (a_req_we),
        .l2_req_addr   (a_req_addr),
        .l2_req_wdata  (a_req_wdata),
        .l2_resp_valid (a_resp_valid),
        .l2_resp_rdata (a_resp_rdata),
        .awid(a_awid), .awaddr(a_awaddr), .awlen(a_awlen), .awsize(a_awsize),
        .awburst(a_awburst), .awlock(a_awlock), .awcache(a_awcache), .awprot(a_awprot),
        .awvalid(a_awvalid), .awready(a_awready),
        .wdata(a_wdata), .wstrb(a_wstrb), .wlast(a_wlast), .wvalid(a_wvalid), .wready(a_wready),
        .bid(a_bid), .bresp(a_bresp), .bvalid(a_bvalid), .bready(a_bready),
        .arid(a_arid), .araddr(a_araddr), .arlen(a_arlen), .arsize(a_arsize),
        .arburst(a_arburst), .arlock(a_arlock), .arcache(a_arcache), .arprot(a_arprot),
        .arvalid(a_arvalid), .arready(a_arready),
        .rid(a_rid), .rdata(a_rdata), .rresp(a_rresp), .rlast(a_rlast), .rvalid(a_rvalid), .rready(a_rready)
    );

    l2_cache_wt #(
        .SIZE_BYTES (4096),
        .LINE_BYTES (32),
        .ID_WIDTH   (4),
        .ADDR_WIDTH (32),
        .DATA_WIDTH (32)
    ) u_l2_32 (
        .clk(clk), .rst_n(rst_n),
        .s_awid(a_awid), .s_awaddr(a_awaddr), .s_awlen(a_awlen), .s_awsize(a_awsize),
        .s_awburst(a_awburst), .s_awcache(a_awcache), .s_awvalid(a_awvalid), .s_awready(a_awready),
        .s_wdata(a_wdata), .s_wstrb(a_wstrb), .s_wlast(a_wlast), .s_wvalid(a_wvalid), .s_wready(a_wready),
        .s_bid(a_bid), .s_bresp(a_bresp), .s_bvalid(a_bvalid), .s_bready(a_bready),
        .s_arid(a_arid), .s_araddr(a_araddr), .s_arlen(a_arlen), .s_arsize(a_arsize),
        .s_arburst(a_arburst), .s_arcache(a_arcache), .s_arvalid(a_arvalid), .s_arready(a_arready),
        .s_rid(a_rid), .s_rdata(a_rdata), .s_rresp(a_rresp), .s_rlast(a_rlast), .s_rvalid(a_rvalid), .s_rready(a_rready),
        .m_awid(al2_awid), .m_awaddr(al2_awaddr), .m_awlen(al2_awlen), .m_awsize(al2_awsize),
        .m_awburst(al2_awburst), .m_awvalid(al2_awvalid), .m_awready(al2_awready),
        .m_wdata(al2_wdata), .m_wstrb(al2_wstrb), .m_wlast(al2_wlast), .m_wvalid(al2_wvalid), .m_wready(al2_wready),
        .m_bid(al2_bid), .m_bresp(al2_bresp), .m_bvalid(al2_bvalid), .m_bready(al2_bready),
        .m_arid(al2_arid), .m_araddr(al2_araddr), .m_arlen(al2_arlen), .m_arsize(al2_arsize),
        .m_arburst(al2_arburst), .m_arvalid(al2_arvalid), .m_arready(al2_arready),
        .m_rid(al2_rid), .m_rdata(al2_rdata), .m_rresp(al2_rresp), .m_rlast(al2_rlast), .m_rvalid(al2_rvalid), .m_rready(al2_rready),
        .snoop_addr(32'd0), .snoop_valid(1'b0), .snoop_ack(), .snoop_hit()
    );

    axi_sram #(
        .MEM_DEPTH_WORDS (1024),
        .DATA_WIDTH      (32)
    ) u_sram_32 (
        .clk(clk), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(al2_awid), .s_awaddr(al2_awaddr), .s_awlen(al2_awlen), .s_awsize(al2_awsize),
        .s_awburst(al2_awburst), .s_awvalid(al2_awvalid), .s_awready(al2_awready),
        .s_wdata(al2_wdata), .s_wstrb(al2_wstrb), .s_wlast(al2_wlast), .s_wvalid(al2_wvalid), .s_wready(al2_wready),
        .s_bid(al2_bid), .s_bresp(al2_bresp), .s_bvalid(al2_bvalid), .s_bready(al2_bready),
        .s_arid(al2_arid), .s_araddr(al2_araddr), .s_arlen(al2_arlen), .s_arsize(al2_arsize),
        .s_arburst(al2_arburst), .s_arvalid(al2_arvalid), .s_arready(al2_arready),
        .s_rid(al2_rid), .s_rdata(al2_rdata), .s_rresp(al2_rresp), .s_rlast(al2_rlast), .s_rvalid(al2_rvalid), .s_rready(al2_rready)
    );

    // =========================================================================
    // PATH B: 64-bit Main-Memory Path (4 beats per 256-bit cacheline)
    //   M0: scu_axi_bridge(64)
    //   M1: 32b test master -> axi_upsizer_32_to_64
    //   Crossbar: axi_crossbar(N_M=2, N_S=2, DW=64)
    //   S0 (0x0000_0000): l2_cache_wt(64) -> axi_sram(64)
    //   S1 (0x1000_0000): axi_downsizer_64_to_32 -> axi_sram(32)
    // =========================================================================
    reg          b_req_valid;
    wire         b_req_ready;
    reg          b_req_we;
    reg  [26:0]  b_req_addr;
    reg  [255:0] b_req_wdata;
    wire         b_resp_valid;
    wire [255:0] b_resp_rdata;

    wire [3:0]  m0_awid, m0_bid, m0_arid, m0_rid;
    wire [31:0] m0_awaddr, m0_araddr;
    wire [63:0] m0_wdata, m0_rdata;
    wire [7:0]  m0_awlen, m0_arlen, m0_wstrb;
    wire [2:0]  m0_awsize, m0_arsize, m0_awprot, m0_arprot;
    wire [1:0]  m0_awburst, m0_arburst, m0_awlock, m0_arlock, m0_bresp, m0_rresp;
    wire [3:0]  m0_awcache, m0_arcache;
    wire        m0_awvalid, m0_awready, m0_wlast, m0_wvalid, m0_wready;
    wire        m0_bvalid, m0_bready, m0_arvalid, m0_arready, m0_rlast, m0_rvalid, m0_rready;

    scu_axi_bridge #(
        .LINE_BITS  (256),
        .TAG_W      (27),
        .DATA_WIDTH (64)
    ) u_scu64 (
        .clk           (clk),
        .rst_n         (rst_n),
        .l2_req_valid  (b_req_valid),
        .l2_req_ready  (b_req_ready),
        .l2_req_we     (b_req_we),
        .l2_req_addr   (b_req_addr),
        .l2_req_wdata  (b_req_wdata),
        .l2_resp_valid (b_resp_valid),
        .l2_resp_rdata (b_resp_rdata),
        .awid(m0_awid), .awaddr(m0_awaddr), .awlen(m0_awlen), .awsize(m0_awsize),
        .awburst(m0_awburst), .awlock(m0_awlock), .awcache(m0_awcache), .awprot(m0_awprot),
        .awvalid(m0_awvalid), .awready(m0_awready),
        .wdata(m0_wdata), .wstrb(m0_wstrb), .wlast(m0_wlast), .wvalid(m0_wvalid), .wready(m0_wready),
        .bid(m0_bid), .bresp(m0_bresp), .bvalid(m0_bvalid), .bready(m0_bready),
        .arid(m0_arid), .araddr(m0_araddr), .arlen(m0_arlen), .arsize(m0_arsize),
        .arburst(m0_arburst), .arlock(m0_arlock), .arcache(m0_arcache), .arprot(m0_arprot),
        .arvalid(m0_arvalid), .arready(m0_arready),
        .rid(m0_rid), .rdata(m0_rdata), .rresp(m0_rresp), .rlast(m0_rlast), .rvalid(m0_rvalid), .rready(m0_rready)
    );

    // 32-bit Master 1 -> axi_upsizer_32_to_64 -> Crossbar M1
    reg  [3:0]  u32_awid, u32_arid, u32_awcache, u32_arcache, u32_wstrb;
    reg  [31:0] u32_awaddr, u32_wdata, u32_araddr;
    reg  [7:0]  u32_awlen, u32_arlen;
    reg  [2:0]  u32_awsize, u32_arsize;
    reg  [1:0]  u32_awburst, u32_arburst;
    reg         u32_awvalid, u32_wlast, u32_wvalid, u32_bready, u32_arvalid, u32_rready;
    wire        u32_awready, u32_wready, u32_bvalid, u32_arready, u32_rlast, u32_rvalid;
    wire [3:0]  u32_bid, u32_rid;
    wire [31:0] u32_rdata;
    wire [1:0]  u32_bresp, u32_rresp;

    wire [3:0]  m1_awid, m1_bid, m1_arid, m1_rid;
    wire [31:0] m1_awaddr, m1_araddr;
    wire [63:0] m1_wdata, m1_rdata;
    wire [7:0]  m1_awlen, m1_arlen, m1_wstrb;
    wire [2:0]  m1_awsize, m1_arsize, m1_awprot, m1_arprot;
    wire [1:0]  m1_awburst, m1_arburst, m1_awlock, m1_arlock, m1_bresp, m1_rresp;
    wire [3:0]  m1_awcache, m1_arcache;
    wire        m1_awvalid, m1_awready, m1_wlast, m1_wvalid, m1_wready;
    wire        m1_bvalid, m1_bready, m1_arvalid, m1_arready, m1_rlast, m1_rvalid, m1_rready;

    axi_upsizer_32_to_64 #(.IDW(4), .AW(32)) u_upsizer (
        .clk(clk), .rst_n(rst_n),
        .s_awid(u32_awid), .s_awaddr(u32_awaddr), .s_awlen(u32_awlen), .s_awsize(u32_awsize),
        .s_awburst(u32_awburst), .s_awlock(2'b00), .s_awcache(u32_awcache), .s_awprot(3'b000),
        .s_awvalid(u32_awvalid), .s_awready(u32_awready),
        .s_wdata(u32_wdata), .s_wstrb(u32_wstrb), .s_wlast(u32_wlast), .s_wvalid(u32_wvalid), .s_wready(u32_wready),
        .s_bid(u32_bid), .s_bresp(u32_bresp), .s_bvalid(u32_bvalid), .s_bready(u32_bready),
        .s_arid(u32_arid), .s_araddr(u32_araddr), .s_arlen(u32_arlen), .s_arsize(u32_arsize),
        .s_arburst(u32_arburst), .s_arlock(2'b00), .s_arcache(u32_arcache), .s_arprot(3'b000),
        .s_arvalid(u32_arvalid), .s_arready(u32_arready),
        .s_rid(u32_rid), .s_rdata(u32_rdata), .s_rresp(u32_rresp), .s_rlast(u32_rlast), .s_rvalid(u32_rvalid), .s_rready(u32_rready),
        .m_awid(m1_awid), .m_awaddr(m1_awaddr), .m_awlen(m1_awlen), .m_awsize(m1_awsize),
        .m_awburst(m1_awburst), .m_awlock(m1_awlock), .m_awcache(m1_awcache), .m_awprot(m1_awprot),
        .m_awvalid(m1_awvalid), .m_awready(m1_awready),
        .m_wdata(m1_wdata), .m_wstrb(m1_wstrb), .m_wlast(m1_wlast), .m_wvalid(m1_wvalid), .m_wready(m1_wready),
        .m_bid(m1_bid), .m_bresp(m1_bresp), .m_bvalid(m1_bvalid), .m_bready(m1_bready),
        .m_arid(m1_arid), .m_araddr(m1_araddr), .m_arlen(m1_arlen), .m_arsize(m1_arsize),
        .m_arburst(m1_arburst), .m_arlock(m1_arlock), .m_arcache(m1_arcache), .m_arprot(m1_arprot),
        .m_arvalid(m1_arvalid), .m_arready(m1_arready),
        .m_rid(m1_rid), .m_rdata(m1_rdata), .m_rresp(m1_rresp), .m_rlast(m1_rlast), .m_rvalid(m1_rvalid), .m_rready(m1_rready)
    );

    // Crossbar Slave 0 (64-bit L2 + 64-bit SRAM) & Slave 1 (64->32 Downsizer + 32-bit SRAM)
    wire [3:0]  s0_awid, s0_bid, s0_arid, s0_rid;
    wire [31:0] s0_awaddr, s0_araddr;
    wire [63:0] s0_wdata, s0_rdata;
    wire [7:0]  s0_awlen, s0_arlen, s0_wstrb;
    wire [2:0]  s0_awsize, s0_arsize, s0_awprot, s0_arprot;
    wire [1:0]  s0_awburst, s0_arburst, s0_awlock, s0_arlock, s0_bresp, s0_rresp;
    wire [3:0]  s0_awcache, s0_arcache;
    wire        s0_awvalid, s0_awready, s0_wlast, s0_wvalid, s0_wready;
    wire        s0_bvalid, s0_bready, s0_arvalid, s0_arready, s0_rlast, s0_rvalid, s0_rready;

    wire [3:0]  s1_awid, s1_bid, s1_arid, s1_rid;
    wire [31:0] s1_awaddr, s1_araddr;
    wire [63:0] s1_wdata, s1_rdata;
    wire [7:0]  s1_awlen, s1_arlen, s1_wstrb;
    wire [2:0]  s1_awsize, s1_arsize, s1_awprot, s1_arprot;
    wire [1:0]  s1_awburst, s1_arburst, s1_awlock, s1_arlock, s1_bresp, s1_rresp;
    wire [3:0]  s1_awcache, s1_arcache;
    wire        s1_awvalid, s1_awready, s1_wlast, s1_wvalid, s1_wready;
    wire        s1_bvalid, s1_bready, s1_arvalid, s1_arready, s1_rlast, s1_rvalid, s1_rready;

    axi_crossbar #(
        .N_M  (2),
        .N_S  (2),
        .N_OT (4),
        .IDW  (4),
        .AW   (32),
        .DW   (64),
        .QW   (4)
    ) u_xbar64 (
        .clk      (clk),
        .rst_n    (rst_n),
        .m_enable (2'b11),

        .m_awid    ({m1_awid,    m0_awid}),
        .m_awaddr  ({m1_awaddr,  m0_awaddr}),
        .m_awlen   ({m1_awlen,   m0_awlen}),
        .m_awsize  ({m1_awsize,  m0_awsize}),
        .m_awburst ({m1_awburst, m0_awburst}),
        .m_awlock  ({m1_awlock,  m0_awlock}),
        .m_awcache ({m1_awcache, m0_awcache}),
        .m_awprot  ({m1_awprot,  m0_awprot}),
        .m_awqos   ({4'd0,       4'd0}),
        .m_awvalid ({m1_awvalid, m0_awvalid}),
        .m_awready ({m1_awready, m0_awready}),

        .m_wdata   ({m1_wdata,   m0_wdata}),
        .m_wstrb   ({m1_wstrb,   m0_wstrb}),
        .m_wlast   ({m1_wlast,   m0_wlast}),
        .m_wvalid  ({m1_wvalid,  m0_wvalid}),
        .m_wready  ({m1_wready,  m0_wready}),

        .m_bid     ({m1_bid,     m0_bid}),
        .m_bresp   ({m1_bresp,   m0_bresp}),
        .m_bvalid  ({m1_bvalid,  m0_bvalid}),
        .m_bready  ({m1_bready,  m0_bready}),

        .m_arid    ({m1_arid,    m0_arid}),
        .m_araddr  ({m1_araddr,  m0_araddr}),
        .m_arlen   ({m1_arlen,   m0_arlen}),
        .m_arsize  ({m1_arsize,  m0_arsize}),
        .m_arburst ({m1_arburst, m0_arburst}),
        .m_arlock  ({m1_arlock,  m0_arlock}),
        .m_arcache ({m1_arcache, m0_arcache}),
        .m_arprot  ({m1_arprot,  m0_arprot}),
        .m_arqos   ({4'd0,       4'd0}),
        .m_arvalid ({m1_arvalid, m0_arvalid}),
        .m_arready ({m1_arready, m0_arready}),

        .m_rid     ({m1_rid,     m0_rid}),
        .m_rdata   ({m1_rdata,   m0_rdata}),
        .m_rresp   ({m1_rresp,   m0_rresp}),
        .m_rlast   ({m1_rlast,   m0_rlast}),
        .m_rvalid  ({m1_rvalid,  m0_rvalid}),
        .m_rready  ({m1_rready,  m0_rready}),

        .s_awid    ({s1_awid,    s0_awid}),
        .s_awaddr  ({s1_awaddr,  s0_awaddr}),
        .s_awlen   ({s1_awlen,   s0_awlen}),
        .s_awsize  ({s1_awsize,  s0_awsize}),
        .s_awburst ({s1_awburst, s0_awburst}),
        .s_awlock  ({s1_awlock,  s0_awlock}),
        .s_awcache ({s1_awcache, s0_awcache}),
        .s_awprot  ({s1_awprot,  s0_awprot}),
        .s_awvalid ({s1_awvalid, s0_awvalid}),
        .s_awready ({s1_awready, s0_awready}),

        .s_wdata   ({s1_wdata,   s0_wdata}),
        .s_wstrb   ({s1_wstrb,   s0_wstrb}),
        .s_wlast   ({s1_wlast,   s0_wlast}),
        .s_wvalid  ({s1_wvalid,  s0_wvalid}),
        .s_wready  ({s1_wready,  s0_wready}),

        .s_bid     ({s1_bid,     s0_bid}),
        .s_bresp   ({s1_bresp,   s0_bresp}),
        .s_bvalid  ({s1_bvalid,  s0_bvalid}),
        .s_bready  ({s1_bready,  s0_bready}),

        .s_arid    ({s1_arid,    s0_arid}),
        .s_araddr  ({s1_araddr,  s0_araddr}),
        .s_arlen   ({s1_arlen,   s0_arlen}),
        .s_arsize  ({s1_arsize,  s0_arsize}),
        .s_arburst ({s1_arburst, s0_arburst}),
        .s_arlock  ({s1_arlock,  s0_arlock}),
        .s_arcache ({s1_arcache, s0_arcache}),
        .s_arprot  ({s1_arprot,  s0_arprot}),
        .s_arvalid ({s1_arvalid, s0_arvalid}),
        .s_arready ({s1_arready, s0_arready}),

        .s_rid     ({s1_rid,     s0_rid}),
        .s_rdata   ({s1_rdata,   s0_rdata}),
        .s_rresp   ({s1_rresp,   s0_rresp}),
        .s_rlast   ({s1_rlast,   s0_rlast}),
        .s_rvalid  ({s1_rvalid,  s0_rvalid}),
        .s_rready  ({s1_rready,  s0_rready})
    );

    // Slave 0: 64-bit L2 -> 64-bit SRAM
    wire [3:0]  bl2_awid, bl2_bid, bl2_arid, bl2_rid;
    wire [31:0] bl2_awaddr, bl2_araddr;
    wire [63:0] bl2_wdata, bl2_rdata;
    wire [7:0]  bl2_awlen, bl2_arlen, bl2_wstrb;
    wire [2:0]  bl2_awsize, bl2_arsize;
    wire [1:0]  bl2_awburst, bl2_arburst, bl2_bresp, bl2_rresp;
    wire        bl2_awvalid, bl2_awready, bl2_wlast, bl2_wvalid, bl2_wready;
    wire        bl2_bvalid, bl2_bready, bl2_arvalid, bl2_arready, bl2_rlast, bl2_rvalid, bl2_rready;

    l2_cache_wt #(
        .SIZE_BYTES (4096),
        .LINE_BYTES (32),
        .ID_WIDTH   (4),
        .ADDR_WIDTH (32),
        .DATA_WIDTH (64)
    ) u_l2_64 (
        .clk(clk), .rst_n(rst_n),
        .s_awid(s0_awid), .s_awaddr(s0_awaddr), .s_awlen(s0_awlen), .s_awsize(s0_awsize),
        .s_awburst(s0_awburst), .s_awcache(s0_awcache), .s_awvalid(s0_awvalid), .s_awready(s0_awready),
        .s_wdata(s0_wdata), .s_wstrb(s0_wstrb), .s_wlast(s0_wlast), .s_wvalid(s0_wvalid), .s_wready(s0_wready),
        .s_bid(s0_bid), .s_bresp(s0_bresp), .s_bvalid(s0_bvalid), .s_bready(s0_bready),
        .s_arid(s0_arid), .s_araddr(s0_araddr), .s_arlen(s0_arlen), .s_arsize(s0_arsize),
        .s_arburst(s0_arburst), .s_arcache(s0_arcache), .s_arvalid(s0_arvalid), .s_arready(s0_arready),
        .s_rid(s0_rid), .s_rdata(s0_rdata), .s_rresp(s0_rresp), .s_rlast(s0_rlast), .s_rvalid(s0_rvalid), .s_rready(s0_rready),
        .m_awid(bl2_awid), .m_awaddr(bl2_awaddr), .m_awlen(bl2_awlen), .m_awsize(bl2_awsize),
        .m_awburst(bl2_awburst), .m_awvalid(bl2_awvalid), .m_awready(bl2_awready),
        .m_wdata(bl2_wdata), .m_wstrb(bl2_wstrb), .m_wlast(bl2_wlast), .m_wvalid(bl2_wvalid), .m_wready(bl2_wready),
        .m_bid(bl2_bid), .m_bresp(bl2_bresp), .m_bvalid(bl2_bvalid), .m_bready(bl2_bready),
        .m_arid(bl2_arid), .m_araddr(bl2_araddr), .m_arlen(bl2_arlen), .m_arsize(bl2_arsize),
        .m_arburst(bl2_arburst), .m_arvalid(bl2_arvalid), .m_arready(bl2_arready),
        .m_rid(bl2_rid), .m_rdata(bl2_rdata), .m_rresp(bl2_rresp), .m_rlast(bl2_rlast), .m_rvalid(bl2_rvalid), .m_rready(bl2_rready),
        .snoop_addr(32'd0), .snoop_valid(1'b0), .snoop_ack(), .snoop_hit()
    );

    axi_sram #(
        .MEM_DEPTH_WORDS (512),
        .DATA_WIDTH      (64)
    ) u_sram_64 (
        .clk(clk), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(bl2_awid), .s_awaddr(bl2_awaddr), .s_awlen(bl2_awlen), .s_awsize(bl2_awsize),
        .s_awburst(bl2_awburst), .s_awvalid(bl2_awvalid), .s_awready(bl2_awready),
        .s_wdata(bl2_wdata), .s_wstrb(bl2_wstrb), .s_wlast(bl2_wlast), .s_wvalid(bl2_wvalid), .s_wready(bl2_wready),
        .s_bid(bl2_bid), .s_bresp(bl2_bresp), .s_bvalid(bl2_bvalid), .s_bready(bl2_bready),
        .s_arid(bl2_arid), .s_araddr(bl2_araddr), .s_arlen(bl2_arlen), .s_arsize(bl2_arsize),
        .s_arburst(bl2_arburst), .s_arvalid(bl2_arvalid), .s_arready(bl2_arready),
        .s_rid(bl2_rid), .s_rdata(bl2_rdata), .s_rresp(bl2_rresp), .s_rlast(bl2_rlast), .s_rvalid(bl2_rvalid), .s_rready(bl2_rready)
    );

    // Slave 1: axi_downsizer_64_to_32 -> 32-bit SRAM (at 0x1000_0000 APB window)
    wire [3:0]  d32_awid, d32_bid, d32_arid, d32_rid;
    wire [31:0] d32_awaddr, d32_wdata, d32_araddr, d32_rdata;
    wire [7:0]  d32_awlen, d32_arlen;
    wire [2:0]  d32_awsize, d32_arsize, d32_awprot, d32_arprot;
    wire [1:0]  d32_awburst, d32_arburst, d32_awlock, d32_arlock, d32_bresp, d32_rresp;
    wire [3:0]  d32_awcache, d32_arcache, d32_wstrb;
    wire        d32_awvalid, d32_awready, d32_wlast, d32_wvalid, d32_wready;
    wire        d32_bvalid, d32_bready, d32_arvalid, d32_arready, d32_rlast, d32_rvalid, d32_rready;

    axi_downsizer_64_to_32 #(.IDW(4), .AW(32)) u_downsizer (
        .clk(clk), .rst_n(rst_n),
        .s_awid(s1_awid), .s_awaddr(s1_awaddr), .s_awlen(s1_awlen), .s_awsize(s1_awsize),
        .s_awburst(s1_awburst), .s_awlock(s1_awlock), .s_awcache(s1_awcache), .s_awprot(s1_awprot),
        .s_awvalid(s1_awvalid), .s_awready(s1_awready),
        .s_wdata(s1_wdata), .s_wstrb(s1_wstrb), .s_wlast(s1_wlast), .s_wvalid(s1_wvalid), .s_wready(s1_wready),
        .s_bid(s1_bid), .s_bresp(s1_bresp), .s_bvalid(s1_bvalid), .s_bready(s1_bready),
        .s_arid(s1_arid), .s_araddr(s1_araddr), .s_arlen(s1_arlen), .s_arsize(s1_arsize),
        .s_arburst(s1_arburst), .s_arlock(s1_arlock), .s_arcache(s1_arcache), .s_arprot(s1_arprot),
        .s_arvalid(s1_arvalid), .s_arready(s1_arready),
        .s_rid(s1_rid), .s_rdata(s1_rdata), .s_rresp(s1_rresp), .s_rlast(s1_rlast), .s_rvalid(s1_rvalid), .s_rready(s1_rready),
        .m_awid(d32_awid), .m_awaddr(d32_awaddr), .m_awlen(d32_awlen), .m_awsize(d32_awsize),
        .m_awburst(d32_awburst), .m_awlock(d32_awlock), .m_awcache(d32_awcache), .m_awprot(d32_awprot),
        .m_awvalid(d32_awvalid), .m_awready(d32_awready),
        .m_wdata(d32_wdata), .m_wstrb(d32_wstrb), .m_wlast(d32_wlast), .m_wvalid(d32_wvalid), .m_wready(d32_wready),
        .m_bid(d32_bid), .m_bresp(d32_bresp), .m_bvalid(d32_bvalid), .m_bready(d32_bready),
        .m_arid(d32_arid), .m_araddr(d32_araddr), .m_arlen(d32_arlen), .m_arsize(d32_arsize),
        .m_arburst(d32_arburst), .m_arlock(d32_arlock), .m_arcache(d32_arcache), .m_arprot(d32_arprot),
        .m_arvalid(d32_arvalid), .m_arready(d32_arready),
        .m_rid(d32_rid), .m_rdata(d32_rdata), .m_rresp(d32_rresp), .m_rlast(d32_rlast), .m_rvalid(d32_rvalid), .m_rready(d32_rready)
    );

    axi_sram #(
        .MEM_DEPTH_WORDS (512),
        .DATA_WIDTH      (32)
    ) u_sram_s1_32 (
        .clk(clk), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(d32_awid), .s_awaddr(d32_awaddr), .s_awlen(d32_awlen), .s_awsize(d32_awsize),
        .s_awburst(d32_awburst), .s_awvalid(d32_awvalid), .s_awready(d32_awready),
        .s_wdata(d32_wdata), .s_wstrb(d32_wstrb), .s_wlast(d32_wlast), .s_wvalid(d32_wvalid), .s_wready(d32_wready),
        .s_bid(d32_bid), .s_bresp(d32_bresp), .s_bvalid(d32_bvalid), .s_bready(d32_bready),
        .s_arid(d32_arid), .s_araddr(d32_araddr), .s_arlen(d32_arlen), .s_arsize(d32_arsize),
        .s_arburst(d32_arburst), .s_arvalid(d32_arvalid), .s_arready(d32_arready),
        .s_rid(d32_rid), .s_rdata(d32_rdata), .s_rresp(d32_rresp), .s_rlast(d32_rlast), .s_rvalid(d32_rvalid), .s_rready(d32_rready)
    );

    // =========================================================================
    // Helper Tasks
    // =========================================================================
    task automatic scu32_line_op(
        input  bit         we,
        input  [26:0]      line_addr,
        input  [255:0]     wline,
        output [255:0]     rline,
        output integer     latency
    );
        integer t0;
        begin
            @(negedge clk);
            while (!a_req_ready) @(negedge clk);
            t0          = cyc_cnt;
            a_req_valid = 1'b1;
            a_req_we    = we;
            a_req_addr  = line_addr;
            a_req_wdata = wline;
            @(negedge clk);
            a_req_valid = 1'b0;
            while (!a_resp_valid) @(negedge clk);
            rline   = a_resp_rdata;
            latency = cyc_cnt - t0;
        end
    endtask

    task automatic scu64_line_op(
        input  bit         we,
        input  [26:0]      line_addr,
        input  [255:0]     wline,
        output [255:0]     rline,
        output integer     latency
    );
        integer t0;
        begin
            @(negedge clk);
            while (!b_req_ready) @(negedge clk);
            t0          = cyc_cnt;
            b_req_valid = 1'b1;
            b_req_we    = we;
            b_req_addr  = line_addr;
            b_req_wdata = wline;
            @(negedge clk);
            b_req_valid = 1'b0;
            while (!b_resp_valid) @(negedge clk);
            rline   = b_resp_rdata;
            latency = cyc_cnt - t0;
        end
    endtask

    task automatic m32_write_word(
        input [31:0] addr,
        input [31:0] data,
        input [3:0]  strb
    );
        begin
            @(negedge clk);
            u32_awid    = 4'd1;
            u32_awaddr  = addr;
            u32_awlen   = 8'd0;
            u32_awsize  = 3'b010;
            u32_awburst = 2'b01;
            u32_awcache = 4'b0010;
            u32_awvalid = 1'b1;
            while (!u32_awready) @(negedge clk);
            @(negedge clk);
            u32_awvalid = 1'b0;

            u32_wdata  = data;
            u32_wstrb  = strb;
            u32_wlast  = 1'b1;
            u32_wvalid = 1'b1;
            while (!u32_wready) @(negedge clk);
            @(negedge clk);
            u32_wvalid = 1'b0;
            u32_wlast  = 1'b0;

            u32_bready = 1'b1;
            while (!u32_bvalid) @(negedge clk);
            if (u32_bresp != 2'b00) begin
                $display("FAIL: m32_write_word bresp=%b at addr=%h", u32_bresp, addr);
                err_cnt = err_cnt + 1;
            end
            @(negedge clk);
            u32_bready = 1'b0;
        end
    endtask

    task automatic m32_read_word(
        input  [31:0] addr,
        output [31:0] data
    );
        begin
            @(negedge clk);
            u32_arid    = 4'd2;
            u32_araddr  = addr;
            u32_arlen   = 8'd0;
            u32_arsize  = 3'b010;
            u32_arburst = 2'b01;
            u32_arcache = 4'b0010;
            u32_arvalid = 1'b1;
            while (!u32_arready) @(negedge clk);
            @(negedge clk);
            u32_arvalid = 1'b0;

            u32_rready = 1'b1;
            while (!u32_rvalid) @(negedge clk);
            data = u32_rdata;
            if (u32_rresp != 2'b00) begin
                $display("FAIL: m32_read_word rresp=%b at addr=%h", u32_rresp, addr);
                err_cnt = err_cnt + 1;
            end
            @(negedge clk);
            u32_rready = 1'b0;
        end
    endtask

    // =========================================================================
    // Main Test Sequence
    // =========================================================================
    reg [255:0] pat0, pat1, pat2, pat3, rline32, rline64, exp_line;
    reg [31:0]  rd32;
    integer     lat32_wb, lat32_miss, lat32_hit;
    integer     lat64_wb, lat64_miss, lat64_hit;
    integer     dummy_lat;

    initial begin
        err_cnt     = 0;
        rst_n       = 1'b0;
        a_req_valid = 1'b0; a_req_we = 1'b0; a_req_addr = 27'd0; a_req_wdata = 256'd0;
        b_req_valid = 1'b0; b_req_we = 1'b0; b_req_addr = 27'd0; b_req_wdata = 256'd0;
        u32_awid = 4'd0; u32_awaddr = 32'd0; u32_awlen = 8'd0; u32_awsize = 3'b010;
        u32_awburst = 2'b01; u32_awcache = 4'b0010; u32_awvalid = 1'b0;
        u32_wdata = 32'd0; u32_wstrb = 4'hF; u32_wlast = 1'b0; u32_wvalid = 1'b0;
        u32_bready = 1'b0;
        u32_arid = 4'd0; u32_araddr = 32'd0; u32_arlen = 8'd0; u32_arsize = 3'b010;
        u32_arburst = 2'b01; u32_arcache = 4'b0010; u32_arvalid = 1'b0; u32_rready = 1'b0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        repeat (3) @(posedge clk);

        pat0 = {32'hA007_1111, 32'hA006_2222, 32'hA005_3333, 32'hA004_4444,
                32'hA003_5555, 32'hA002_6666, 32'hA001_7777, 32'hA000_8888};
        pat1 = {32'hB107_DEAD, 32'hB106_BEEF, 32'hB105_CAFE, 32'hB104_BABE,
                32'hB103_1234, 32'hB102_5678, 32'hB101_9ABC, 32'hB100_DEF0};
        pat2 = {32'hC207_F00D, 32'hC206_FACE, 32'hC205_0123, 32'hC204_4567,
                32'hC203_89AB, 32'hC202_CDEF, 32'hC201_AA55, 32'hC200_55AA};
        pat3 = {32'hD307_7777, 32'hD306_6666, 32'hD305_5555, 32'hD304_4444,
                32'hD303_3333, 32'hD302_2222, 32'hD301_1111, 32'hD300_0000};

        // ---------------------------------------------------------------------
        // Test 1 & 2: 256-bit Line Writeback, Cold Miss, Warm Hit + Benchmark
        // ---------------------------------------------------------------------
        $display("[TEST 1/2] 256-bit cacheline writeback / cold refill / warm hit (32b vs 64b)...");
        scu32_line_op(1'b1, 27'h0000_004, pat0, rline32, lat32_wb);
        scu32_line_op(1'b0, 27'h0000_004, 256'd0, rline32, lat32_miss);
        if (rline32 !== pat0) begin
            $display("FAIL: 32b cold refill mismatch exp=%h got=%h", pat0, rline32);
            err_cnt = err_cnt + 1;
        end
        scu32_line_op(1'b0, 27'h0000_004, 256'd0, rline32, lat32_hit);
        if (rline32 !== pat0) begin
            $display("FAIL: 32b warm hit mismatch exp=%h got=%h", pat0, rline32);
            err_cnt = err_cnt + 1;
        end

        scu64_line_op(1'b1, 27'h0000_004, pat0, rline64, lat64_wb);
        scu64_line_op(1'b0, 27'h0000_004, 256'd0, rline64, lat64_miss);
        if (rline64 !== pat0) begin
            $display("FAIL: 64b cold refill mismatch exp=%h got=%h", pat0, rline64);
            err_cnt = err_cnt + 1;
        end
        scu64_line_op(1'b0, 27'h0000_004, 256'd0, rline64, lat64_hit);
        if (rline64 !== pat0) begin
            $display("FAIL: 64b warm hit mismatch exp=%h got=%h", pat0, rline64);
            err_cnt = err_cnt + 1;
        end

        // Write & verify a second line on 64-bit path
        scu64_line_op(1'b1, 27'h0000_005, pat1, rline64, dummy_lat);
        scu64_line_op(1'b0, 27'h0000_005, 256'd0, rline64, dummy_lat);
        if (rline64 !== pat1) begin
            $display("FAIL: 64b line 5 mismatch exp=%h got=%h", pat1, rline64);
            err_cnt = err_cnt + 1;
        end

        $display("  [BENCH] Writeback  : 32-bit=%0d cyc | 64-bit=%0d cyc", lat32_wb, lat64_wb);
        $display("  [BENCH] Cold Refill: 32-bit=%0d cyc | 64-bit=%0d cyc", lat32_miss, lat64_miss);
        $display("  [BENCH] Warm L2 Hit: 32-bit=%0d cyc | 64-bit=%0d cyc", lat32_hit, lat64_hit);
        if (!(lat64_wb < lat32_wb && lat64_miss < lat32_miss && lat64_hit < lat32_hit)) begin
            $display("FAIL: 64-bit path did not beat 32-bit path on all line operations!");
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 3: 32-bit Master -> axi_upsizer_32_to_64 -> 64b Xbar -> 64b L2/SRAM
        // ---------------------------------------------------------------------
        $display("[TEST 3] axi_upsizer_32_to_64 lane steering & partial byte strobes...");
        // Line 0x0000_006 = byte address 0x0000_00C0
        scu64_line_op(1'b1, 27'h0000_006, pat2, rline64, dummy_lat);
        // Overwrite even word (addr[2]=0) at 0xC0 with byte strobes 4'b0101
        m32_write_word(32'h0000_00C0, 32'h1122_3344, 4'b0101);
        // Overwrite odd word (addr[2]=1) at 0xC4 with byte strobes 4'b1010
        m32_write_word(32'h0000_00C4, 32'h9988_7766, 4'b1010);
        // Read back via 32-bit upsizer
        m32_read_word(32'h0000_00C0, rd32);
        if (rd32 !== 32'hC222_5544) begin
            $display("FAIL: upsizer even-word strobe exp=c2225544 got=%08h", rd32);
            err_cnt = err_cnt + 1;
        end
        m32_read_word(32'h0000_00C4, rd32);
        if (rd32 !== 32'h9901_7755) begin
            $display("FAIL: upsizer odd-word strobe exp=99017755 got=%08h", rd32);
            err_cnt = err_cnt + 1;
        end
        // Read back entire 256-bit line via 64-bit SCU to verify coherence
        exp_line = pat2;
        exp_line[31:0]  = 32'hC222_5544;
        exp_line[63:32] = 32'h9901_7755;
        scu64_line_op(1'b0, 27'h0000_006, 256'd0, rline64, dummy_lat);
        if (rline64 !== exp_line) begin
            $display("FAIL: 64b SCU coherence readback mismatch exp=%h got=%h", exp_line, rline64);
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 4: 64-bit Master -> 64b Xbar -> axi_downsizer_64_to_32 -> 32b Slave
        // ---------------------------------------------------------------------
        $display("[TEST 4] axi_downsizer_64_to_32 256-bit 4x64b -> 8x32b burst split...");
        // Slave 1 is at `SOC_APB_BASE -> line_addr = (`SOC_APB_BASE + 32'h80) >> 5
        scu64_line_op(1'b1, (`SOC_APB_BASE + 32'h0000_0080) >> 5, pat3, rline64, dummy_lat);
        scu64_line_op(1'b0, (`SOC_APB_BASE + 32'h0000_0080) >> 5, 256'd0, rline64, dummy_lat);
        if (rline64 !== pat3) begin
            $display("FAIL: downsizer 256-bit roundtrip mismatch exp=%h got=%h", pat3, rline64);
            err_cnt = err_cnt + 1;
        end

        // ---------------------------------------------------------------------
        // Test 5: Full 32b -> upsizer -> 64b Xbar -> downsizer -> 32b Slave
        // ---------------------------------------------------------------------
        $display("[TEST 5] Full 32b -> 64b -> 32b narrow round-trip with byte strobes...");
        m32_write_word(`SOC_APB_BASE + 32'h0000_0080, 32'hAABB_CCDD, 4'b1111);
        m32_write_word(`SOC_APB_BASE + 32'h0000_0084, 32'h1234_5678, 4'b1111);
        m32_write_word(`SOC_APB_BASE + 32'h0000_0084, 32'h00FF_00EE, 4'b0101);
        m32_read_word(`SOC_APB_BASE + 32'h0000_0080, rd32);
        if (rd32 !== 32'hAABB_CCDD) begin
            $display("FAIL: 32->64->32 even word exp=aabbccdd got=%08h", rd32);
            err_cnt = err_cnt + 1;
        end
        m32_read_word(`SOC_APB_BASE + 32'h0000_0084, rd32);
        if (rd32 !== 32'h12FF_56EE) begin
            $display("FAIL: 32->64->32 odd word strobe exp=12ff56ee got=%08h", rd32);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("========================================================");
            $display("PASS: tb_axi64_mem_path ALL 5 TESTS PASSED (0 errors)");
            $display("========================================================");
            $finish;
        end else begin
            $display("FAIL: tb_axi64_mem_path FAILED with %0d errors", err_cnt);
            $fatal(1);
        end
    end

    // Watchdog
    initial begin
        #500000;
        $display("FAIL: tb_axi64_mem_path WATCHDOG TIMEOUT");
        $fatal(1);
    end
endmodule
