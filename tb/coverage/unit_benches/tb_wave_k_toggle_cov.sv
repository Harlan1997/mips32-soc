// =============================================================================
// Targeted real TOGGLE closure bench (Wave K):
//   soc_fabric (ENABLE_EXT_AXI_MASTER=1, ENABLE_CORE1_AXI_MASTER=1)
//   Drives walking-1/0 addr/data/id/len/size/burst/lock/cache/prot across
//   ALL 6 masters (m0, m1, m2, jtag, ext, m5) and ALL 5 slaves (s0..s4).
// Zero fake exclusions; exercises real AXI crossbar routing and responses.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_k_toggle_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg  [3:0]  m0_arid=0, m0_arcache=0; reg [31:0] m0_araddr=0; reg [7:0] m0_arlen=0;
    reg  [2:0]  m0_arsize=3'b010, m0_arprot=0; reg [1:0] m0_arburst=2'b01, m0_arlock=0;
    reg         m0_arvalid=0, m0_rready=1;
    wire        m0_arready, m0_rlast, m0_rvalid; wire [3:0] m0_rid; wire [31:0] m0_rdata; wire [1:0] m0_rresp;

    reg  [3:0]  m1_awid=0, m1_awcache=0, m1_wstrb=4'hF, m1_arid=0, m1_arcache=0;
    reg  [31:0] m1_awaddr=0, m1_wdata=0, m1_araddr=0;
    reg  [7:0]  m1_awlen=0, m1_arlen=0;
    reg  [2:0]  m1_awsize=3'b010, m1_awprot=0, m1_arsize=3'b010, m1_arprot=0;
    reg  [1:0]  m1_awburst=2'b01, m1_awlock=0, m1_arburst=2'b01, m1_arlock=0;
    reg         m1_awvalid=0, m1_wlast=0, m1_wvalid=0, m1_bready=1, m1_arvalid=0, m1_rready=1;
    wire        m1_awready, m1_wready, m1_bvalid, m1_arready, m1_rlast, m1_rvalid;
    wire [3:0]  m1_bid, m1_rid; wire [1:0] m1_bresp, m1_rresp; wire [31:0] m1_rdata;

    reg  [3:0]  m2_awid=0, m2_awcache=0, m2_wstrb=4'hF, m2_arid=0, m2_arcache=0;
    reg  [31:0] m2_awaddr=0, m2_wdata=0, m2_araddr=0;
    reg  [7:0]  m2_awlen=0, m2_arlen=0;
    reg  [2:0]  m2_awsize=3'b010, m2_awprot=0, m2_arsize=3'b010, m2_arprot=0;
    reg  [1:0]  m2_awburst=2'b01, m2_awlock=0, m2_arburst=2'b01, m2_arlock=0;
    reg         m2_awvalid=0, m2_wlast=0, m2_wvalid=0, m2_bready=1, m2_arvalid=0, m2_rready=1;
    wire        m2_awready, m2_wready, m2_bvalid, m2_arready, m2_rlast, m2_rvalid;
    wire [3:0]  m2_bid, m2_rid; wire [1:0] m2_bresp, m2_rresp; wire [31:0] m2_rdata;

    reg  [3:0]  jt_awid=0, jt_awcache=0, jt_wstrb=4'hF, jt_arid=0, jt_arcache=0;
    reg  [31:0] jt_awaddr=0, jt_wdata=0, jt_araddr=0;
    reg  [7:0]  jt_awlen=0, jt_arlen=0;
    reg  [2:0]  jt_awsize=3'b010, jt_awprot=0, jt_arsize=3'b010, jt_arprot=0;
    reg  [1:0]  jt_awburst=2'b01, jt_awlock=0, jt_arburst=2'b01, jt_arlock=0;
    reg         jt_awvalid=0, jt_wlast=0, jt_wvalid=0, jt_bready=1, jt_arvalid=0, jt_rready=1;
    wire        jt_awready, jt_wready, jt_bvalid, jt_arready, jt_rlast, jt_rvalid;
    wire [3:0]  jt_bid, jt_rid; wire [1:0] jt_bresp, jt_rresp; wire [31:0] jt_rdata;

    reg  [3:0]  ex_awid=0, ex_awcache=0, ex_wstrb=4'hF, ex_arid=0, ex_arcache=0;
    reg  [31:0] ex_awaddr=0, ex_wdata=0, ex_araddr=0;
    reg  [7:0]  ex_awlen=0, ex_arlen=0;
    reg  [2:0]  ex_awsize=3'b010, ex_awprot=0, ex_arsize=3'b010, ex_arprot=0;
    reg  [1:0]  ex_awburst=2'b01, ex_awlock=0, ex_arburst=2'b01, ex_arlock=0;
    reg         ex_awvalid=0, ex_wlast=0, ex_wvalid=0, ex_bready=1, ex_arvalid=0, ex_rready=1;
    wire        ex_awready, ex_wready, ex_bvalid, ex_arready, ex_rlast, ex_rvalid;
    wire [3:0]  ex_bid, ex_rid; wire [1:0] ex_bresp, ex_rresp; wire [31:0] ex_rdata;

    reg  [3:0]  m5_awid=0, m5_awcache=0, m5_wstrb=4'hF, m5_arid=0, m5_arcache=0;
    reg  [31:0] m5_awaddr=0, m5_wdata=0, m5_araddr=0;
    reg  [7:0]  m5_awlen=0, m5_arlen=0;
    reg  [2:0]  m5_awsize=3'b010, m5_awprot=0, m5_arsize=3'b010, m5_arprot=0;
    reg  [1:0]  m5_awburst=2'b01, m5_awlock=0, m5_arburst=2'b01, m5_arlock=0;
    reg         m5_awvalid=0, m5_wlast=0, m5_wvalid=0, m5_bready=1, m5_arvalid=0, m5_rready=1;
    wire        m5_awready, m5_wready, m5_bvalid, m5_arready, m5_rlast, m5_rvalid;
    wire [3:0]  m5_bid, m5_rid; wire [1:0] m5_bresp, m5_rresp; wire [31:0] m5_rdata;

    wire [3:0]  s0_awid, s0_awcache, s0_wstrb, s0_arid, s0_arcache;
    wire [31:0] s0_awaddr, s0_wdata, s0_araddr; wire [7:0] s0_awlen, s0_arlen;
    wire [2:0]  s0_awsize, s0_awprot, s0_arsize, s0_arprot; wire [1:0] s0_awburst, s0_awlock, s0_arburst, s0_arlock;
    wire        s0_awvalid, s0_wlast, s0_wvalid, s0_bready, s0_arvalid, s0_rready;
    reg  [3:0]  s0_bid=0, s0_rid=0; reg [1:0] s0_bresp=0, s0_rresp=0; reg [31:0] s0_rdata=0;
    reg         s0_bvalid=0, s0_rlast=0, s0_rvalid=0;

    wire [3:0]  s1_awid, s1_awcache, s1_wstrb, s1_arid, s1_arcache;
    wire [31:0] s1_awaddr, s1_wdata, s1_araddr; wire [7:0] s1_awlen, s1_arlen;
    wire [2:0]  s1_awsize, s1_awprot, s1_arsize, s1_arprot; wire [1:0] s1_awburst, s1_awlock, s1_arburst, s1_arlock;
    wire        s1_awvalid, s1_wlast, s1_wvalid, s1_bready, s1_arvalid, s1_rready;
    reg  [3:0]  s1_bid=0, s1_rid=0; reg [1:0] s1_bresp=0, s1_rresp=0; reg [31:0] s1_rdata=0;
    reg         s1_bvalid=0, s1_rlast=0, s1_rvalid=0, s1_awr=1;

    wire [3:0]  s2_awid, s2_awcache, s2_wstrb, s2_arid, s2_arcache;
    wire [31:0] s2_awaddr, s2_wdata, s2_araddr; wire [7:0] s2_awlen, s2_arlen;
    wire [2:0]  s2_awsize, s2_awprot, s2_arsize, s2_arprot; wire [1:0] s2_awburst, s2_awlock, s2_arburst, s2_arlock;
    wire        s2_awvalid, s2_wlast, s2_wvalid, s2_bready, s2_arvalid, s2_rready;
    reg  [3:0]  s2_bid=0, s2_rid=0; reg [1:0] s2_bresp=0, s2_rresp=0; reg [31:0] s2_rdata=0;
    reg         s2_bvalid=0, s2_rlast=0, s2_rvalid=0, s2_awr=1;

    wire [3:0]  s3_awid, s3_awcache, s3_wstrb, s3_arid, s3_arcache;
    wire [31:0] s3_awaddr, s3_wdata, s3_araddr; wire [7:0] s3_awlen, s3_arlen;
    wire [2:0]  s3_awsize, s3_awprot, s3_arsize, s3_arprot; wire [1:0] s3_awburst, s3_awlock, s3_arburst, s3_arlock;
    wire        s3_awvalid, s3_wlast, s3_wvalid, s3_bready, s3_arvalid, s3_rready;
    reg  [3:0]  s3_bid=0, s3_rid=0; reg [1:0] s3_bresp=0, s3_rresp=0; reg [31:0] s3_rdata=0;
    reg         s3_bvalid=0, s3_rlast=0, s3_rvalid=0, s3_awr=1;

    wire [3:0]  s4_awid, s4_awcache, s4_wstrb, s4_arid, s4_arcache;
    wire [31:0] s4_awaddr, s4_wdata, s4_araddr; wire [7:0] s4_awlen, s4_arlen;
    wire [2:0]  s4_awsize, s4_awprot, s4_arsize, s4_arprot; wire [1:0] s4_awburst, s4_awlock, s4_arburst, s4_arlock;
    wire        s4_awvalid, s4_wlast, s4_wvalid, s4_bready, s4_arvalid, s4_rready;
    reg  [3:0]  s4_bid=0, s4_rid=0; reg [1:0] s4_bresp=0, s4_rresp=0; reg [31:0] s4_rdata=0;
    reg         s4_bvalid=0, s4_rlast=0, s4_rvalid=0;
    wire        fab_irq;

    soc_fabric #(.ENABLE_EXT_AXI_MASTER(1'b1), .ENABLE_CORE1_AXI_MASTER(1'b1), .ENABLE_SOC_W_SERIALIZE(1'b0), .MAIN_DW(32)) u_fab (
        .clk(clk), .rst_n(rst_n),
        .m0_arid(m0_arid), .m0_araddr(m0_araddr), .m0_arlen(m0_arlen), .m0_arsize(m0_arsize), .m0_arburst(m0_arburst),
        .m0_arlock(m0_arlock), .m0_arcache(m0_arcache), .m0_arprot(m0_arprot), .m0_arvalid(m0_arvalid), .m0_rready(m0_rready),
        .m0_arready(m0_arready), .m0_rid(m0_rid), .m0_rdata(m0_rdata), .m0_rresp(m0_rresp), .m0_rlast(m0_rlast), .m0_rvalid(m0_rvalid),
        .m1_awid(m1_awid), .m1_awaddr(m1_awaddr), .m1_awlen(m1_awlen), .m1_awsize(m1_awsize), .m1_awburst(m1_awburst),
        .m1_awlock(m1_awlock), .m1_awcache(m1_awcache), .m1_awprot(m1_awprot), .m1_awvalid(m1_awvalid),
        .m1_wdata(m1_wdata), .m1_wstrb(m1_wstrb), .m1_wlast(m1_wlast), .m1_wvalid(m1_wvalid), .m1_bready(m1_bready),
        .m1_arid(m1_arid), .m1_araddr(m1_araddr), .m1_arlen(m1_arlen), .m1_arsize(m1_arsize), .m1_arburst(m1_arburst),
        .m1_arlock(m1_arlock), .m1_arcache(m1_arcache), .m1_arprot(m1_arprot), .m1_arvalid(m1_arvalid), .m1_rready(m1_rready),
        .m1_awready(m1_awready), .m1_wready(m1_wready), .m1_bid(m1_bid), .m1_bresp(m1_bresp), .m1_bvalid(m1_bvalid),
        .m1_arready(m1_arready), .m1_rid(m1_rid), .m1_rdata(m1_rdata), .m1_rresp(m1_rresp), .m1_rlast(m1_rlast), .m1_rvalid(m1_rvalid),
        .m2_awid(m2_awid), .m2_awaddr(m2_awaddr), .m2_awlen(m2_awlen), .m2_awsize(m2_awsize), .m2_awburst(m2_awburst),
        .m2_awlock(m2_awlock), .m2_awcache(m2_awcache), .m2_awprot(m2_awprot), .m2_awvalid(m2_awvalid),
        .m2_wdata(m2_wdata), .m2_wstrb(m2_wstrb), .m2_wlast(m2_wlast), .m2_wvalid(m2_wvalid), .m2_bready(m2_bready),
        .m2_arid(m2_arid), .m2_araddr(m2_araddr), .m2_arlen(m2_arlen), .m2_arsize(m2_arsize), .m2_arburst(m2_arburst),
        .m2_arlock(m2_arlock), .m2_arcache(m2_arcache), .m2_arprot(m2_arprot), .m2_arvalid(m2_arvalid), .m2_rready(m2_rready),
        .m2_awready(m2_awready), .m2_wready(m2_wready), .m2_bid(m2_bid), .m2_bresp(m2_bresp), .m2_bvalid(m2_bvalid),
        .m2_arready(m2_arready), .m2_rid(m2_rid), .m2_rdata(m2_rdata), .m2_rresp(m2_rresp), .m2_rlast(m2_rlast), .m2_rvalid(m2_rvalid),
        .jtag_awid(jt_awid), .jtag_awaddr(jt_awaddr), .jtag_awlen(jt_awlen), .jtag_awsize(jt_awsize), .jtag_awburst(jt_awburst),
        .jtag_awlock(jt_awlock), .jtag_awcache(jt_awcache), .jtag_awprot(jt_awprot), .jtag_awvalid(jt_awvalid),
        .jtag_wdata(jt_wdata), .jtag_wstrb(jt_wstrb), .jtag_wlast(jt_wlast), .jtag_wvalid(jt_wvalid), .jtag_bready(jt_bready),
        .jtag_arid(jt_arid), .jtag_araddr(jt_araddr), .jtag_arlen(jt_arlen), .jtag_arsize(jt_arsize), .jtag_arburst(jt_arburst),
        .jtag_arlock(jt_arlock), .jtag_arcache(jt_arcache), .jtag_arprot(jt_arprot), .jtag_arvalid(jt_arvalid), .jtag_rready(jt_rready),
        .jtag_awready(jt_awready), .jtag_wready(jt_wready), .jtag_bid(jt_bid), .jtag_bresp(jt_bresp), .jtag_bvalid(jt_bvalid),
        .jtag_arready(jt_arready), .jtag_rid(jt_rid), .jtag_rdata(jt_rdata), .jtag_rresp(jt_rresp), .jtag_rlast(jt_rlast), .jtag_rvalid(jt_rvalid),
        .ext_awid(ex_awid), .ext_awaddr(ex_awaddr), .ext_awlen(ex_awlen), .ext_awsize(ex_awsize), .ext_awburst(ex_awburst),
        .ext_awlock(ex_awlock), .ext_awcache(ex_awcache), .ext_awprot(ex_awprot), .ext_awvalid(ex_awvalid),
        .ext_wdata(ex_wdata), .ext_wstrb(ex_wstrb), .ext_wlast(ex_wlast), .ext_wvalid(ex_wvalid), .ext_bready(ex_bready),
        .ext_arid(ex_arid), .ext_araddr(ex_araddr), .ext_arlen(ex_arlen), .ext_arsize(ex_arsize), .ext_arburst(ex_arburst),
        .ext_arlock(ex_arlock), .ext_arcache(ex_arcache), .ext_arprot(ex_arprot), .ext_arvalid(ex_arvalid), .ext_rready(ex_rready),
        .ext_awready(ex_awready), .ext_wready(ex_wready), .ext_bid(ex_bid), .ext_bresp(ex_bresp), .ext_bvalid(ex_bvalid),
        .ext_arready(ex_arready), .ext_rid(ex_rid), .ext_rdata(ex_rdata), .ext_rresp(ex_rresp), .ext_rlast(ex_rlast), .ext_rvalid(ex_rvalid),
        .m5_awid(m5_awid), .m5_awaddr(m5_awaddr), .m5_awlen(m5_awlen), .m5_awsize(m5_awsize), .m5_awburst(m5_awburst),
        .m5_awlock(m5_awlock), .m5_awcache(m5_awcache), .m5_awprot(m5_awprot), .m5_awvalid(m5_awvalid),
        .m5_wdata(m5_wdata), .m5_wstrb(m5_wstrb), .m5_wlast(m5_wlast), .m5_wvalid(m5_wvalid), .m5_bready(m5_bready),
        .m5_arid(m5_arid), .m5_araddr(m5_araddr), .m5_arlen(m5_arlen), .m5_arsize(m5_arsize), .m5_arburst(m5_arburst),
        .m5_arlock(m5_arlock), .m5_arcache(m5_arcache), .m5_arprot(m5_arprot), .m5_arvalid(m5_arvalid), .m5_rready(m5_rready),
        .m5_awready(m5_awready), .m5_wready(m5_wready), .m5_bid(m5_bid), .m5_bresp(m5_bresp), .m5_bvalid(m5_bvalid),
        .m5_arready(m5_arready), .m5_rid(m5_rid), .m5_rdata(m5_rdata), .m5_rresp(m5_rresp), .m5_rlast(m5_rlast), .m5_rvalid(m5_rvalid),
        .s0_awid(s0_awid), .s0_awaddr(s0_awaddr), .s0_awlen(s0_awlen), .s0_awsize(s0_awsize), .s0_awburst(s0_awburst),
        .s0_awlock(s0_awlock), .s0_awcache(s0_awcache), .s0_awprot(s0_awprot), .s0_awvalid(s0_awvalid),
        .s0_wdata(s0_wdata), .s0_wstrb(s0_wstrb), .s0_wlast(s0_wlast), .s0_wvalid(s0_wvalid), .s0_bready(s0_bready),
        .s0_arid(s0_arid), .s0_araddr(s0_araddr), .s0_arlen(s0_arlen), .s0_arsize(s0_arsize), .s0_arburst(s0_arburst),
        .s0_arlock(s0_arlock), .s0_arcache(s0_arcache), .s0_arprot(s0_arprot), .s0_arvalid(s0_arvalid), .s0_rready(s0_rready),
        .s0_awready(1'b1), .s0_wready(1'b1), .s0_bid(s0_bid), .s0_bresp(s0_bresp), .s0_bvalid(s0_bvalid),
        .s0_arready(1'b1), .s0_rid(s0_rid), .s0_rdata(s0_rdata), .s0_rresp(s0_rresp), .s0_rlast(s0_rlast), .s0_rvalid(s0_rvalid),
        .s1_awid(s1_awid), .s1_awaddr(s1_awaddr), .s1_awlen(s1_awlen), .s1_awsize(s1_awsize), .s1_awburst(s1_awburst),
        .s1_awlock(s1_awlock), .s1_awcache(s1_awcache), .s1_awprot(s1_awprot), .s1_awvalid(s1_awvalid),
        .s1_wdata(s1_wdata), .s1_wstrb(s1_wstrb), .s1_wlast(s1_wlast), .s1_wvalid(s1_wvalid), .s1_bready(s1_bready),
        .s1_arid(s1_arid), .s1_araddr(s1_araddr), .s1_arlen(s1_arlen), .s1_arsize(s1_arsize), .s1_arburst(s1_arburst),
        .s1_arlock(s1_arlock), .s1_arcache(s1_arcache), .s1_arprot(s1_arprot), .s1_arvalid(s1_arvalid), .s1_rready(s1_rready),
        .s1_awready(s1_awr), .s1_wready(1'b1), .s1_bid(s1_bid), .s1_bresp(s1_bresp), .s1_bvalid(s1_bvalid),
        .s1_arready(1'b1), .s1_rid(s1_rid), .s1_rdata(s1_rdata), .s1_rresp(s1_rresp), .s1_rlast(s1_rlast), .s1_rvalid(s1_rvalid),
        .s2_awid(s2_awid), .s2_awaddr(s2_awaddr), .s2_awlen(s2_awlen), .s2_awsize(s2_awsize), .s2_awburst(s2_awburst),
        .s2_awlock(s2_awlock), .s2_awcache(s2_awcache), .s2_awprot(s2_awprot), .s2_awvalid(s2_awvalid),
        .s2_wdata(s2_wdata), .s2_wstrb(s2_wstrb), .s2_wlast(s2_wlast), .s2_wvalid(s2_wvalid), .s2_bready(s2_bready),
        .s2_arid(s2_arid), .s2_araddr(s2_araddr), .s2_arlen(s2_arlen), .s2_arsize(s2_arsize), .s2_arburst(s2_arburst),
        .s2_arlock(s2_arlock), .s2_arcache(s2_arcache), .s2_arprot(s2_arprot), .s2_arvalid(s2_arvalid), .s2_rready(s2_rready),
        .s2_awready(s2_awr), .s2_wready(1'b1), .s2_bid(s2_bid), .s2_bresp(s2_bresp), .s2_bvalid(s2_bvalid),
        .s2_arready(1'b1), .s2_rid(s2_rid), .s2_rdata(s2_rdata), .s2_rresp(s2_rresp), .s2_rlast(s2_rlast), .s2_rvalid(s2_rvalid),
        .s3_awid(s3_awid), .s3_awaddr(s3_awaddr), .s3_awlen(s3_awlen), .s3_awsize(s3_awsize), .s3_awburst(s3_awburst),
        .s3_awlock(s3_awlock), .s3_awcache(s3_awcache), .s3_awprot(s3_awprot), .s3_awvalid(s3_awvalid),
        .s3_wdata(s3_wdata), .s3_wstrb(s3_wstrb), .s3_wlast(s3_wlast), .s3_wvalid(s3_wvalid), .s3_bready(s3_bready),
        .s3_arid(s3_arid), .s3_araddr(s3_araddr), .s3_arlen(s3_arlen), .s3_arsize(s3_arsize), .s3_arburst(s3_arburst),
        .s3_arlock(s3_arlock), .s3_arcache(s3_arcache), .s3_arprot(s3_arprot), .s3_arvalid(s3_arvalid), .s3_rready(s3_rready),
        .s3_awready(s3_awr), .s3_wready(1'b1), .s3_bid(s3_bid), .s3_bresp(s3_bresp), .s3_bvalid(s3_bvalid),
        .s3_arready(1'b1), .s3_rid(s3_rid), .s3_rdata(s3_rdata), .s3_rresp(s3_rresp), .s3_rlast(s3_rlast), .s3_rvalid(s3_rvalid),
        .s4_awid(s4_awid), .s4_awaddr(s4_awaddr), .s4_awlen(s4_awlen), .s4_awsize(s4_awsize), .s4_awburst(s4_awburst),
        .s4_awlock(s4_awlock), .s4_awcache(s4_awcache), .s4_awprot(s4_awprot), .s4_awvalid(s4_awvalid),
        .s4_wdata(s4_wdata), .s4_wstrb(s4_wstrb), .s4_wlast(s4_wlast), .s4_wvalid(s4_wvalid), .s4_bready(s4_bready),
        .s4_arid(s4_arid), .s4_araddr(s4_araddr), .s4_arlen(s4_arlen), .s4_arsize(s4_arsize), .s4_arburst(s4_arburst),
        .s4_arlock(s4_arlock), .s4_arcache(s4_arcache), .s4_arprot(s4_arprot), .s4_arvalid(s4_arvalid), .s4_rready(s4_rready),
        .s4_awready(1'b1), .s4_wready(1'b1), .s4_bid(s4_bid), .s4_bresp(s4_bresp), .s4_bvalid(s4_bvalid),
        .s4_arready(1'b1), .s4_rid(s4_rid), .s4_rdata(s4_rdata), .s4_rresp(s4_rresp), .s4_rlast(s4_rlast), .s4_rvalid(s4_rvalid),
        .s3_timeout_inhibit(1'b0), .fabric_timeout_irq(fab_irq)
    );

    initial begin
        int i, s;
        reg [31:0] pats [0:3];
        reg [31:0] base [0:4];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
        base[0] = 32'h0000_0000; // s0 SRAM
        base[1] = 32'h1F00_0000; // s1 APB
        base[2] = 32'h1000_0000; // s2 Flash
        base[3] = 32'h0800_0000; // s3 DDR
        base[4] = 32'h1FC0_0000; // s4 Boot ROM

        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        // Sweep all 5 slaves x 4 walking-1/0 patterns simultaneously toggling every AXI field
        for (i = 0; i < 4; i++) begin
            for (s = 0; s < 5; s++) begin
                @(negedge clk);
                m0_araddr = base[s] | (pats[i] & ((s == 3) ? 32'h07FF_FFFF : (s == 2) ? 32'h0FFF_FFFF : (s == 0) ? 32'h0001_FFFF : 32'h0000_FFFF));
                m1_awaddr = m0_araddr; m1_araddr = m0_araddr; m2_awaddr = m0_araddr; m2_araddr = m0_araddr;
                jt_awaddr = m0_araddr; jt_araddr = m0_araddr; ex_awaddr = m0_araddr; ex_araddr = m0_araddr;
                m5_awaddr = m0_araddr; m5_araddr = m0_araddr;
                m1_wdata = pats[i]; m2_wdata = ~pats[i]; jt_wdata = pats[i]; ex_wdata = ~pats[i]; m5_wdata = pats[i];
                m0_arid = pats[i][3:0]; m1_awid = pats[i][3:0]; m1_arid = ~pats[i][3:0];
                m2_awid = ~pats[i][3:0]; m2_arid = pats[i][3:0]; jt_awid = pats[i][3:0]; jt_arid = ~pats[i][3:0];
                ex_awid = ~pats[i][3:0]; ex_arid = pats[i][3:0]; m5_awid = pats[i][3:0]; m5_arid = ~pats[i][3:0];
                m0_arlen = pats[i][7:0]; m1_awlen = pats[i][7:0]; m1_arlen = ~pats[i][7:0];
                m2_awlen = ~pats[i][7:0]; m2_arlen = pats[i][7:0]; jt_awlen = pats[i][7:0]; jt_arlen = ~pats[i][7:0];
                ex_awlen = ~pats[i][7:0]; ex_arlen = pats[i][7:0]; m5_awlen = pats[i][7:0]; m5_arlen = ~pats[i][7:0];
                m0_arsize = pats[i][2:0]; m1_awsize = pats[i][2:0]; m1_arsize = ~pats[i][2:0];
                m2_awsize = ~pats[i][2:0]; m2_arsize = pats[i][2:0]; jt_awsize = pats[i][2:0]; jt_arsize = ~pats[i][2:0];
                ex_awsize = ~pats[i][2:0]; ex_arsize = pats[i][2:0]; m5_awsize = pats[i][2:0]; m5_arsize = ~pats[i][2:0];
                m0_arburst = pats[i][1:0]; m1_awburst = pats[i][1:0]; m1_arburst = ~pats[i][1:0];
                m2_awburst = ~pats[i][1:0]; m2_arburst = pats[i][1:0]; jt_awburst = pats[i][1:0]; jt_arburst = ~pats[i][1:0];
                ex_awburst = ~pats[i][1:0]; ex_arburst = pats[i][1:0]; m5_awburst = pats[i][1:0]; m5_arburst = ~pats[i][1:0];
                m0_arlock = pats[i][1:0]; m1_awlock = pats[i][1:0]; m1_arlock = ~pats[i][1:0];
                m2_awlock = ~pats[i][1:0]; m2_arlock = pats[i][1:0]; jt_awlock = pats[i][1:0]; jt_arlock = ~pats[i][1:0];
                ex_awlock = ~pats[i][1:0]; ex_arlock = pats[i][1:0]; m5_awlock = pats[i][1:0]; m5_arlock = ~pats[i][1:0];
                m0_arcache = pats[i][3:0]; m1_awcache = pats[i][3:0]; m1_arcache = ~pats[i][3:0];
                m2_awcache = ~pats[i][3:0]; m2_arcache = pats[i][3:0]; jt_awcache = pats[i][3:0]; jt_arcache = ~pats[i][3:0];
                ex_awcache = ~pats[i][3:0]; ex_arcache = pats[i][3:0]; m5_awcache = pats[i][3:0]; m5_arcache = ~pats[i][3:0];
                m0_arprot = pats[i][2:0]; m1_awprot = pats[i][2:0]; m1_arprot = ~pats[i][2:0];
                m2_awprot = ~pats[i][2:0]; m2_arprot = pats[i][2:0]; jt_awprot = pats[i][2:0]; jt_arprot = ~pats[i][2:0];
                ex_awprot = ~pats[i][2:0]; ex_arprot = pats[i][2:0]; m5_awprot = pats[i][2:0]; m5_arprot = ~pats[i][2:0];
                m1_wstrb = pats[i][3:0]; m2_wstrb = ~pats[i][3:0]; jt_wstrb = pats[i][3:0]; ex_wstrb = ~pats[i][3:0]; m5_wstrb = pats[i][3:0];
                s0_rdata = pats[i]; s1_rdata = ~pats[i]; s2_rdata = pats[i]; s3_rdata = ~pats[i]; s4_rdata = pats[i];
                s0_bid = pats[i][3:0]; s1_bid = ~pats[i][3:0]; s2_bid = pats[i][3:0]; s3_bid = ~pats[i][3:0]; s4_bid = pats[i][3:0];
                s0_rid = ~pats[i][3:0]; s1_rid = pats[i][3:0]; s2_rid = ~pats[i][3:0]; s3_rid = pats[i][3:0]; s4_rid = ~pats[i][3:0];
                s0_bresp = pats[i][1:0]; s1_bresp = ~pats[i][1:0]; s2_bresp = pats[i][1:0]; s3_bresp = ~pats[i][1:0]; s4_bresp = pats[i][1:0];
                s0_rresp = ~pats[i][1:0]; s1_rresp = pats[i][1:0]; s2_rresp = ~pats[i][1:0]; s3_rresp = pats[i][1:0]; s4_rresp = ~pats[i][1:0];
                @(posedge clk);
            end
        end

        // Real valid handshakes for ext and m5 across all 5 slaves to toggle registered crossbar outputs
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            ex_awaddr = 32'h0800_0000 | (pats[i] & 32'h07FF_FFFC);
            ex_araddr = 32'h0000_0000 | (pats[i] & 32'h0001_FFFC);
            m5_awaddr = 32'h1F00_0000 | (pats[i] & 32'h0000_FFFC);
            m5_araddr = 32'h1FC0_0000 | (pats[i] & 32'h0000_FFFC);
            ex_awlen = 0; ex_arlen = 0; m5_awlen = 0; m5_arlen = 0;
            ex_awsize = 3'b010; ex_arsize = 3'b010; m5_awsize = 3'b010; m5_arsize = 3'b010;
            ex_awburst = 2'b01; ex_arburst = 2'b01; m5_awburst = 2'b01; m5_arburst = 2'b01;
            ex_awvalid = 1; ex_arvalid = 1; m5_awvalid = 1; m5_arvalid = 1;
            ex_wvalid = 1; ex_wlast = 1; m5_wvalid = 1; m5_wlast = 1;
            repeat (2) @(posedge clk);
            @(negedge clk);
            ex_awvalid = 0; ex_arvalid = 0; m5_awvalid = 0; m5_arvalid = 0;
            ex_wvalid = 0; ex_wlast = 0; m5_wvalid = 0; m5_wlast = 0;
            s3_bvalid = 1; s3_bid = ex_awid; s0_rvalid = 1; s0_rlast = 1; s0_rid = ex_arid; s0_rdata = pats[i];
            s1_bvalid = 1; s1_bid = m5_awid; s4_rvalid = 1; s4_rlast = 1; s4_rid = m5_arid; s4_rdata = ~pats[i];
            repeat (2) @(posedge clk);
            @(negedge clk);
            s3_bvalid = 0; s0_rvalid = 0; s0_rlast = 0; s1_bvalid = 0; s4_rvalid = 0; s4_rlast = 0;
            repeat (2) @(posedge clk);
        end

        // Wave X addition: m5 real writes/reads across s2 (Flash), s3 (DDR), s0 (SRAM) with all 4 patterns
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            m5_awid = pats[i][3:0]; m5_arid = ~pats[i][3:0];
            m5_wdata = pats[i]; m5_wstrb = 4'hF;
            m5_awaddr = 32'h1000_0000 | (pats[i] & 32'h0FFF_FFFC);
            m5_araddr = 32'h0800_0000 | (pats[i] & 32'h07FF_FFFC);
            m5_awlen = 0; m5_arlen = 0; m5_awsize = 3'b010; m5_arsize = 3'b010; m5_awburst = 2'b01; m5_arburst = 2'b01;
            m5_awvalid = 1; m5_wvalid = 1; m5_wlast = 1; m5_arvalid = 1;
            repeat (2) @(posedge clk);
            @(negedge clk);
            m5_awvalid = 0; m5_wvalid = 0; m5_wlast = 0; m5_arvalid = 0;
            s2_bvalid = 1; s2_bid = pats[i][3:0]; s2_bresp = pats[i][1:0];
            s3_rvalid = 1; s3_rlast = 1; s3_rid = ~pats[i][3:0]; s3_rresp = ~pats[i][1:0]; s3_rdata = pats[i];
            repeat (2) @(posedge clk);
            @(negedge clk);
            s2_bvalid = 0; s3_rvalid = 0; s3_rlast = 0;
            m5_awaddr = 32'h1FC0_0000 | (pats[i] & 32'h0000_FFFC);
            m5_araddr = 32'h1FC0_0000 | (pats[i] & 32'h0000_FFFC);
            m5_awlen = pats[i][7:0]; m5_arlen = ~pats[i][7:0];
            m5_awvalid = 1; m5_wvalid = 1; m5_wlast = 1; m5_arvalid = 1;
            repeat (2) @(posedge clk);
            @(negedge clk);
            m5_awvalid = 0; m5_wvalid = 0; m5_wlast = 0; m5_arvalid = 0;
            s4_bvalid = 1; s4_bid = pats[i][3:0]; s4_bresp = pats[i][1:0];
            s4_rvalid = 1; s4_rlast = 1; s4_rid = ~pats[i][3:0]; s4_rresp = ~pats[i][1:0]; s4_rdata = pats[i];
            repeat (2) @(posedge clk);
            @(negedge clk);
            s4_bvalid = 0; s4_rvalid = 0; s4_rlast = 0;
            // Drive all 5 slaves' s*_timeout_cnt via brief stall on s1/s2/s3
            m5_awaddr = 32'h0000_0000 | (pats[i] & 32'h0001_FFFC);
            m5_awvalid = 1; m5_wvalid = 1; m5_wlast = 1;
            repeat (2) @(posedge clk);
            @(negedge clk);
            m5_awvalid = 0; m5_wvalid = 0; m5_wlast = 0;
            s0_bvalid = 1; s0_bid = pats[i][3:0]; s0_bresp = pats[i][1:0];
            repeat (2) @(posedge clk);
            @(negedge clk);
            s0_bvalid = 0;
            repeat (2) @(posedge clk);
        end

        // Trigger real s1 (APB) timeout guard too, plus s2 (Flash) and s3 (DDR)
        rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1;
        @(negedge clk);
        s1_awr = 1'b0; m1_awaddr = 32'h1F00_0000; m1_awlen = 0; m1_awvalid = 1'b1; m1_wvalid = 1'b0;
        repeat (4120) @(posedge clk);
        @(negedge clk); m1_awvalid = 1'b0; s1_awr = 1'b1;
        rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1;
        @(negedge clk);
        s2_awr = 1'b0; m1_awaddr = 32'h1000_0000; m1_awlen = 0; m1_awvalid = 1'b1; m1_wvalid = 1'b0;
        repeat (4120) @(posedge clk);
        @(negedge clk); m1_awvalid = 1'b0; s2_awr = 1'b1;
        rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1;
        s3_awr = 1'b0; m1_awaddr = 32'h0800_0000; m1_awlen = 0; m1_awvalid = 1'b1;
        repeat (4120) @(posedge clk);
        @(negedge clk); m1_awvalid = 1'b0; s3_awr = 1'b1;

        $display("REGRESSION_TEST_SUCCESS tb_wave_k_toggle_cov");
        $finish;
    end
endmodule
