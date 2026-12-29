// =============================================================================
// File Name: soc_fabric.v
// Design:    SoC AXI fabric integration
// =============================================================================

module soc_fabric #(
    parameter ENABLE_EXT_AXI_MASTER   = 1'b0,
    parameter ENABLE_CORE1_AXI_MASTER = 1'b0,
    parameter ENABLE_SOC_W_SERIALIZE  = 1'b1,
    parameter integer MAIN_DW         = 32
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [3:0]  m0_arid,
    input  wire [31:0] m0_araddr,
    input  wire [7:0]  m0_arlen,
    input  wire [2:0]  m0_arsize,
    input  wire [1:0]  m0_arburst,
    input  wire [1:0]  m0_arlock,
    input  wire [3:0]  m0_arcache,
    input  wire [2:0]  m0_arprot,
    input  wire        m0_arvalid,
    input  wire        m0_rready,
    output wire        m0_arready,
    output wire [3:0]  m0_rid,
    output wire [31:0] m0_rdata,
    output wire [1:0]  m0_rresp,
    output wire        m0_rlast,
    output wire        m0_rvalid,
    input  wire [3:0]  m1_awid,
    input  wire [31:0] m1_awaddr,
    input  wire [7:0]  m1_awlen,
    input  wire [2:0]  m1_awsize,
    input  wire [1:0]  m1_awburst,
    input  wire [1:0]  m1_awlock,
    input  wire [3:0]  m1_awcache,
    input  wire [2:0]  m1_awprot,
    input  wire        m1_awvalid,
    input  wire [MAIN_DW-1:0]     m1_wdata,
    input  wire [(MAIN_DW/8)-1:0] m1_wstrb,
    input  wire        m1_wlast,
    input  wire        m1_wvalid,
    input  wire        m1_bready,
    input  wire [3:0]  m1_arid,
    input  wire [31:0] m1_araddr,
    input  wire [7:0]  m1_arlen,
    input  wire [2:0]  m1_arsize,
    input  wire [1:0]  m1_arburst,
    input  wire [1:0]  m1_arlock,
    input  wire [3:0]  m1_arcache,
    input  wire [2:0]  m1_arprot,
    input  wire        m1_arvalid,
    input  wire        m1_rready,
    output wire        m1_awready,
    output wire        m1_wready,
    output wire [3:0]  m1_bid,
    output wire [1:0]  m1_bresp,
    output wire        m1_bvalid,
    output wire        m1_arready,
    output wire [3:0]         m1_rid,
    output wire [MAIN_DW-1:0] m1_rdata,
    output wire [1:0]  m1_rresp,
    output wire        m1_rlast,
    output wire        m1_rvalid,
    input  wire [3:0]  m2_awid,
    input  wire [31:0] m2_awaddr,
    input  wire [7:0]  m2_awlen,
    input  wire [2:0]  m2_awsize,
    input  wire [1:0]  m2_awburst,
    input  wire [1:0]  m2_awlock,
    input  wire [3:0]  m2_awcache,
    input  wire [2:0]  m2_awprot,
    input  wire        m2_awvalid,
    input  wire [31:0] m2_wdata,
    input  wire [3:0]  m2_wstrb,
    input  wire        m2_wlast,
    input  wire        m2_wvalid,
    input  wire        m2_bready,
    input  wire [3:0]  m2_arid,
    input  wire [31:0] m2_araddr,
    input  wire [7:0]  m2_arlen,
    input  wire [2:0]  m2_arsize,
    input  wire [1:0]  m2_arburst,
    input  wire [1:0]  m2_arlock,
    input  wire [3:0]  m2_arcache,
    input  wire [2:0]  m2_arprot,
    input  wire        m2_arvalid,
    input  wire        m2_rready,
    output wire        m2_awready,
    output wire        m2_wready,
    output wire [3:0]  m2_bid,
    output wire [1:0]  m2_bresp,
    output wire        m2_bvalid,
    output wire        m2_arready,
    output wire [3:0]  m2_rid,
    output wire [31:0] m2_rdata,
    output wire [1:0]  m2_rresp,
    output wire        m2_rlast,
    output wire        m2_rvalid,
    input  wire [3:0]  jtag_awid,
    input  wire [31:0] jtag_awaddr,
    input  wire [7:0]  jtag_awlen,
    input  wire [2:0]  jtag_awsize,
    input  wire [1:0]  jtag_awburst,
    input  wire [1:0]  jtag_awlock,
    input  wire [3:0]  jtag_awcache,
    input  wire [2:0]  jtag_awprot,
    input  wire        jtag_awvalid,
    input  wire [31:0] jtag_wdata,
    input  wire [3:0]  jtag_wstrb,
    input  wire        jtag_wlast,
    input  wire        jtag_wvalid,
    input  wire        jtag_bready,
    input  wire [3:0]  jtag_arid,
    input  wire [31:0] jtag_araddr,
    input  wire [7:0]  jtag_arlen,
    input  wire [2:0]  jtag_arsize,
    input  wire [1:0]  jtag_arburst,
    input  wire [1:0]  jtag_arlock,
    input  wire [3:0]  jtag_arcache,
    input  wire [2:0]  jtag_arprot,
    input  wire        jtag_arvalid,
    input  wire        jtag_rready,
    output wire        jtag_awready,
    output wire        jtag_wready,
    output wire [3:0]  jtag_bid,
    output wire [1:0]  jtag_bresp,
    output wire        jtag_bvalid,
    output wire        jtag_arready,
    output wire [3:0]  jtag_rid,
    output wire [31:0] jtag_rdata,
    output wire [1:0]  jtag_rresp,
    output wire        jtag_rlast,
    output wire        jtag_rvalid,
    input  wire [3:0]  ext_awid,
    input  wire [31:0] ext_awaddr,
    input  wire [7:0]  ext_awlen,
    input  wire [2:0]  ext_awsize,
    input  wire [1:0]  ext_awburst,
    input  wire [1:0]  ext_awlock,
    input  wire [3:0]  ext_awcache,
    input  wire [2:0]  ext_awprot,
    input  wire        ext_awvalid,
    input  wire [31:0] ext_wdata,
    input  wire [3:0]  ext_wstrb,
    input  wire        ext_wlast,
    input  wire        ext_wvalid,
    input  wire        ext_bready,
    input  wire [3:0]  ext_arid,
    input  wire [31:0] ext_araddr,
    input  wire [7:0]  ext_arlen,
    input  wire [2:0]  ext_arsize,
    input  wire [1:0]  ext_arburst,
    input  wire [1:0]  ext_arlock,
    input  wire [3:0]  ext_arcache,
    input  wire [2:0]  ext_arprot,
    input  wire        ext_arvalid,
    input  wire        ext_rready,
    output wire        ext_awready,
    output wire        ext_wready,
    output wire [3:0]  ext_bid,
    output wire [1:0]  ext_bresp,
    output wire        ext_bvalid,
    output wire        ext_arready,
    output wire [3:0]  ext_rid,
    output wire [31:0] ext_rdata,
    output wire [1:0]  ext_rresp,
    output wire        ext_rlast,
    output wire        ext_rvalid,
    // Master 5: Dedicated Core 1 AXI Master (v2.0 SMP; independent of ext slot 4)
    input  wire [3:0]  m5_awid,
    input  wire [31:0] m5_awaddr,
    input  wire [7:0]  m5_awlen,
    input  wire [2:0]  m5_awsize,
    input  wire [1:0]  m5_awburst,
    input  wire [1:0]  m5_awlock,
    input  wire [3:0]  m5_awcache,
    input  wire [2:0]  m5_awprot,
    input  wire        m5_awvalid,
    input  wire [31:0] m5_wdata,
    input  wire [3:0]  m5_wstrb,
    input  wire        m5_wlast,
    input  wire        m5_wvalid,
    input  wire        m5_bready,
    input  wire [3:0]  m5_arid,
    input  wire [31:0] m5_araddr,
    input  wire [7:0]  m5_arlen,
    input  wire [2:0]  m5_arsize,
    input  wire [1:0]  m5_arburst,
    input  wire [1:0]  m5_arlock,
    input  wire [3:0]  m5_arcache,
    input  wire [2:0]  m5_arprot,
    input  wire        m5_arvalid,
    input  wire        m5_rready,
    output wire        m5_awready,
    output wire        m5_wready,
    output wire [3:0]  m5_bid,
    output wire [1:0]  m5_bresp,
    output wire        m5_bvalid,
    output wire        m5_arready,
    output wire [3:0]  m5_rid,
    output wire [31:0] m5_rdata,
    output wire [1:0]  m5_rresp,
    output wire        m5_rlast,
    output wire        m5_rvalid,
    output wire [3:0]  s0_awid,
    output wire [31:0] s0_awaddr,
    output wire [7:0]  s0_awlen,
    output wire [2:0]  s0_awsize,
    output wire [1:0]  s0_awburst,
    output wire [1:0]  s0_awlock,
    output wire [3:0]  s0_awcache,
    output wire [2:0]  s0_awprot,
    output wire        s0_awvalid,
    output wire [MAIN_DW-1:0]     s0_wdata,
    output wire [(MAIN_DW/8)-1:0] s0_wstrb,
    output wire        s0_wlast,
    output wire        s0_wvalid,
    output wire        s0_bready,
    output wire [3:0]  s0_arid,
    output wire [31:0] s0_araddr,
    output wire [7:0]  s0_arlen,
    output wire [2:0]  s0_arsize,
    output wire [1:0]  s0_arburst,
    output wire [1:0]  s0_arlock,
    output wire [3:0]  s0_arcache,
    output wire [2:0]  s0_arprot,
    output wire        s0_arvalid,
    output wire        s0_rready,
    input  wire        s0_awready,
    input  wire        s0_wready,
    input  wire [3:0]  s0_bid,
    input  wire [1:0]  s0_bresp,
    input  wire        s0_bvalid,
    input  wire        s0_arready,
    input  wire [3:0]         s0_rid,
    input  wire [MAIN_DW-1:0] s0_rdata,
    input  wire [1:0]  s0_rresp,
    input  wire        s0_rlast,
    input  wire        s0_rvalid,
    output wire [3:0]  s1_awid,
    output wire [31:0] s1_awaddr,
    output wire [7:0]  s1_awlen,
    output wire [2:0]  s1_awsize,
    output wire [1:0]  s1_awburst,
    output wire [1:0]  s1_awlock,
    output wire [3:0]  s1_awcache,
    output wire [2:0]  s1_awprot,
    output wire        s1_awvalid,
    output wire [31:0] s1_wdata,
    output wire [3:0]  s1_wstrb,
    output wire        s1_wlast,
    output wire        s1_wvalid,
    output wire        s1_bready,
    output wire [3:0]  s1_arid,
    output wire [31:0] s1_araddr,
    output wire [7:0]  s1_arlen,
    output wire [2:0]  s1_arsize,
    output wire [1:0]  s1_arburst,
    output wire [1:0]  s1_arlock,
    output wire [3:0]  s1_arcache,
    output wire [2:0]  s1_arprot,
    output wire        s1_arvalid,
    output wire        s1_rready,
    input  wire        s1_awready,
    input  wire        s1_wready,
    input  wire [3:0]  s1_bid,
    input  wire [1:0]  s1_bresp,
    input  wire        s1_bvalid,
    input  wire        s1_arready,
    input  wire [3:0]  s1_rid,
    input  wire [31:0] s1_rdata,
    input  wire [1:0]  s1_rresp,
    input  wire        s1_rlast,
    input  wire        s1_rvalid,
    output wire [3:0]  s2_awid,
    output wire [31:0] s2_awaddr,
    output wire [7:0]  s2_awlen,
    output wire [2:0]  s2_awsize,
    output wire [1:0]  s2_awburst,
    output wire [1:0]  s2_awlock,
    output wire [3:0]  s2_awcache,
    output wire [2:0]  s2_awprot,
    output wire        s2_awvalid,
    output wire [31:0] s2_wdata,
    output wire [3:0]  s2_wstrb,
    output wire        s2_wlast,
    output wire        s2_wvalid,
    output wire        s2_bready,
    output wire [3:0]  s2_arid,
    output wire [31:0] s2_araddr,
    output wire [7:0]  s2_arlen,
    output wire [2:0]  s2_arsize,
    output wire [1:0]  s2_arburst,
    output wire [1:0]  s2_arlock,
    output wire [3:0]  s2_arcache,
    output wire [2:0]  s2_arprot,
    output wire        s2_arvalid,
    output wire        s2_rready,
    input  wire        s2_awready,
    input  wire        s2_wready,
    input  wire [3:0]  s2_bid,
    input  wire [1:0]  s2_bresp,
    input  wire        s2_bvalid,
    input  wire        s2_arready,
    input  wire [3:0]  s2_rid,
    input  wire [31:0] s2_rdata,
    input  wire [1:0]  s2_rresp,
    input  wire        s2_rlast,
    input  wire        s2_rvalid,
    output wire [3:0]  s3_awid,
    output wire [31:0] s3_awaddr,
    output wire [7:0]  s3_awlen,
    output wire [2:0]  s3_awsize,
    output wire [1:0]  s3_awburst,
    output wire [1:0]  s3_awlock,
    output wire [3:0]  s3_awcache,
    output wire [2:0]  s3_awprot,
    output wire        s3_awvalid,
    output wire [31:0] s3_wdata,
    output wire [3:0]  s3_wstrb,
    output wire        s3_wlast,
    output wire        s3_wvalid,
    output wire        s3_bready,
    output wire [3:0]  s3_arid,
    output wire [31:0] s3_araddr,
    output wire [7:0]  s3_arlen,
    output wire [2:0]  s3_arsize,
    output wire [1:0]  s3_arburst,
    output wire [1:0]  s3_arlock,
    output wire [3:0]  s3_arcache,
    output wire [2:0]  s3_arprot,
    output wire        s3_arvalid,
    output wire        s3_rready,
    input  wire        s3_awready,
    input  wire        s3_wready,
    input  wire [3:0]  s3_bid,
    input  wire [1:0]  s3_bresp,
    input  wire        s3_bvalid,
    input  wire        s3_arready,
    input  wire [3:0]  s3_rid,
    input  wire [31:0] s3_rdata,
    input  wire [1:0]  s3_rresp,
    input  wire        s3_rlast,
    input  wire        s3_rvalid,
    output wire [3:0]  s4_awid,
    output wire [31:0] s4_awaddr,
    output wire [7:0]  s4_awlen,
    output wire [2:0]  s4_awsize,
    output wire [1:0]  s4_awburst,
    output wire [1:0]  s4_awlock,
    output wire [3:0]  s4_awcache,
    output wire [2:0]  s4_awprot,
    output wire        s4_awvalid,
    output wire [31:0] s4_wdata,
    output wire [3:0]  s4_wstrb,
    output wire        s4_wlast,
    output wire        s4_wvalid,
    output wire        s4_bready,
    output wire [3:0]  s4_arid,
    output wire [31:0] s4_araddr,
    output wire [7:0]  s4_arlen,
    output wire [2:0]  s4_arsize,
    output wire [1:0]  s4_arburst,
    output wire [1:0]  s4_arlock,
    output wire [3:0]  s4_arcache,
    output wire [2:0]  s4_arprot,
    output wire        s4_arvalid,
    output wire        s4_rready,
    input  wire        s4_awready,
    input  wire        s4_wready,
    input  wire [3:0]  s4_bid,
    input  wire [1:0]  s4_bresp,
    input  wire        s4_bvalid,
    input  wire        s4_arready,
    input  wire [3:0]  s4_rid,
    input  wire [31:0] s4_rdata,
    input  wire [1:0]  s4_rresp,
    input  wire        s4_rlast,
    input  wire        s4_rvalid,
    input  wire        s3_timeout_inhibit,
    output wire        fabric_timeout_irq
);

    // =========================================================================
    // Phase C.3: true M x N crossbar replaces the legacy arbiter cascade.
    // Masters packed: idx0=I$ (m0, read-only), 1=D$ (m1), 2=DMA (m2),
    // 3=jtag, 4=ext. Slaves: 0=SRAM/L2, 1=APB, 2=FLASH, 3=DDR (behavioral
    // placeholder), 4=Boot ROM (+ internal DECERR). ext master is masked off
    // via m_enable when ENABLE_EXT_AXI_MASTER=0.
    // =========================================================================
    `include "soc_config.vh"
    localparam integer NM  = 6;
    localparam integer NS  = 5;
    localparam integer XDW = MAIN_DW;
    localparam integer XSW = MAIN_DW / 8;

    wire [NM-1:0] xm_enable = { ENABLE_CORE1_AXI_MASTER ? 1'b1 : 1'b0,
                                ENABLE_EXT_AXI_MASTER   ? 1'b1 : 1'b0,
                                1'b1, 1'b1, 1'b1, 1'b1 };

    // =========================================================================
    // Master-side width adaptation: 32b masters (m0,m2,jtag,ext,m5) upsize to
    // XDW when MAIN_DW==64; m1 (SCU/D$) connects natively at XDW.
    // =========================================================================
    wire [3:0]  um0_arid, um0_rid;
    wire [31:0] um0_araddr;
    wire [7:0]  um0_arlen;
    wire [2:0]  um0_arsize, um0_arprot;
    wire [1:0]  um0_arburst, um0_arlock, um0_rresp;
    wire [3:0]  um0_arcache;
    wire        um0_arvalid, um0_arready, um0_rlast, um0_rvalid, um0_rready;
    wire [XDW-1:0] um0_rdata;

    wire [3:0]  um2_awid, um2_bid, um2_arid, um2_rid;
    wire [31:0] um2_awaddr, um2_araddr;
    wire [7:0]  um2_awlen, um2_arlen;
    wire [2:0]  um2_awsize, um2_awprot, um2_arsize, um2_arprot;
    wire [1:0]  um2_awburst, um2_awlock, um2_bresp, um2_arburst, um2_arlock, um2_rresp;
    wire [3:0]  um2_awcache, um2_arcache;
    wire        um2_awvalid, um2_awready, um2_wlast, um2_wvalid, um2_wready;
    wire        um2_bvalid, um2_bready, um2_arvalid, um2_arready, um2_rlast, um2_rvalid, um2_rready;
    wire [XDW-1:0] um2_wdata, um2_rdata;
    wire [XSW-1:0] um2_wstrb;

    wire [3:0]  um3_awid, um3_bid, um3_arid, um3_rid;
    wire [31:0] um3_awaddr, um3_araddr;
    wire [7:0]  um3_awlen, um3_arlen;
    wire [2:0]  um3_awsize, um3_awprot, um3_arsize, um3_arprot;
    wire [1:0]  um3_awburst, um3_awlock, um3_bresp, um3_arburst, um3_arlock, um3_rresp;
    wire [3:0]  um3_awcache, um3_arcache;
    wire        um3_awvalid, um3_awready, um3_wlast, um3_wvalid, um3_wready;
    wire        um3_bvalid, um3_bready, um3_arvalid, um3_arready, um3_rlast, um3_rvalid, um3_rready;
    wire [XDW-1:0] um3_wdata, um3_rdata;
    wire [XSW-1:0] um3_wstrb;

    wire [3:0]  um4_awid, um4_bid, um4_arid, um4_rid;
    wire [31:0] um4_awaddr, um4_araddr;
    wire [7:0]  um4_awlen, um4_arlen;
    wire [2:0]  um4_awsize, um4_awprot, um4_arsize, um4_arprot;
    wire [1:0]  um4_awburst, um4_awlock, um4_bresp, um4_arburst, um4_arlock, um4_rresp;
    wire [3:0]  um4_awcache, um4_arcache;
    wire        um4_awvalid, um4_awready, um4_wlast, um4_wvalid, um4_wready;
    wire        um4_bvalid, um4_bready, um4_arvalid, um4_arready, um4_rlast, um4_rvalid, um4_rready;
    wire [XDW-1:0] um4_wdata, um4_rdata;
    wire [XSW-1:0] um4_wstrb;

    wire [3:0]  um5_awid, um5_bid, um5_arid, um5_rid;
    wire [31:0] um5_awaddr, um5_araddr;
    wire [7:0]  um5_awlen, um5_arlen;
    wire [2:0]  um5_awsize, um5_awprot, um5_arsize, um5_arprot;
    wire [1:0]  um5_awburst, um5_awlock, um5_bresp, um5_arburst, um5_arlock, um5_rresp;
    wire [3:0]  um5_awcache, um5_arcache;
    wire        um5_awvalid, um5_awready, um5_wlast, um5_wvalid, um5_wready;
    wire        um5_bvalid, um5_bready, um5_arvalid, um5_arready, um5_rlast, um5_rvalid, um5_rready;
    wire [XDW-1:0] um5_wdata, um5_rdata;
    wire [XSW-1:0] um5_wstrb;

    generate
        if (MAIN_DW == 64) begin : g_m_upsize
            axi_upsizer_32_to_64 #(.IDW(4), .AW(32), .READ_ONLY(1'b1)) u_up_m0 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(4'd0), .s_awaddr(32'd0), .s_awlen(8'd0), .s_awsize(3'd2), .s_awburst(2'b01),
                .s_awlock(2'b00), .s_awcache(4'd0), .s_awprot(3'd0), .s_awvalid(1'b0), .s_awready(),
                .s_wdata(32'd0), .s_wstrb(4'd0), .s_wlast(1'b0), .s_wvalid(1'b0), .s_wready(),
                .s_bid(), .s_bresp(), .s_bvalid(), .s_bready(1'b1),
                .s_arid(m0_arid), .s_araddr(m0_araddr), .s_arlen(m0_arlen), .s_arsize(m0_arsize),
                .s_arburst(m0_arburst), .s_arlock(m0_arlock), .s_arcache(m0_arcache), .s_arprot(m0_arprot),
                .s_arvalid(m0_arvalid), .s_arready(m0_arready),
                .s_rid(m0_rid), .s_rdata(m0_rdata), .s_rresp(m0_rresp), .s_rlast(m0_rlast), .s_rvalid(m0_rvalid), .s_rready(m0_rready),
                .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awlock(), .m_awcache(), .m_awprot(), .m_awvalid(), .m_awready(1'b1),
                .m_wdata(), .m_wstrb(), .m_wlast(), .m_wvalid(), .m_wready(1'b1),
                .m_bid(4'd0), .m_bresp(2'b00), .m_bvalid(1'b0), .m_bready(),
                .m_arid(um0_arid), .m_araddr(um0_araddr), .m_arlen(um0_arlen), .m_arsize(um0_arsize),
                .m_arburst(um0_arburst), .m_arlock(um0_arlock), .m_arcache(um0_arcache), .m_arprot(um0_arprot),
                .m_arvalid(um0_arvalid), .m_arready(um0_arready),
                .m_rid(um0_rid), .m_rdata(um0_rdata), .m_rresp(um0_rresp), .m_rlast(um0_rlast), .m_rvalid(um0_rvalid), .m_rready(um0_rready)
            );
            axi_upsizer_32_to_64 #(.IDW(4), .AW(32)) u_up_m2 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(m2_awid), .s_awaddr(m2_awaddr), .s_awlen(m2_awlen), .s_awsize(m2_awsize),
                .s_awburst(m2_awburst), .s_awlock(m2_awlock), .s_awcache(m2_awcache), .s_awprot(m2_awprot),
                .s_awvalid(m2_awvalid), .s_awready(m2_awready),
                .s_wdata(m2_wdata), .s_wstrb(m2_wstrb), .s_wlast(m2_wlast), .s_wvalid(m2_wvalid), .s_wready(m2_wready),
                .s_bid(m2_bid), .s_bresp(m2_bresp), .s_bvalid(m2_bvalid), .s_bready(m2_bready),
                .s_arid(m2_arid), .s_araddr(m2_araddr), .s_arlen(m2_arlen), .s_arsize(m2_arsize),
                .s_arburst(m2_arburst), .s_arlock(m2_arlock), .s_arcache(m2_arcache), .s_arprot(m2_arprot),
                .s_arvalid(m2_arvalid), .s_arready(m2_arready),
                .s_rid(m2_rid), .s_rdata(m2_rdata), .s_rresp(m2_rresp), .s_rlast(m2_rlast), .s_rvalid(m2_rvalid), .s_rready(m2_rready),
                .m_awid(um2_awid), .m_awaddr(um2_awaddr), .m_awlen(um2_awlen), .m_awsize(um2_awsize),
                .m_awburst(um2_awburst), .m_awlock(um2_awlock), .m_awcache(um2_awcache), .m_awprot(um2_awprot),
                .m_awvalid(um2_awvalid), .m_awready(um2_awready),
                .m_wdata(um2_wdata), .m_wstrb(um2_wstrb), .m_wlast(um2_wlast), .m_wvalid(um2_wvalid), .m_wready(um2_wready),
                .m_bid(um2_bid), .m_bresp(um2_bresp), .m_bvalid(um2_bvalid), .m_bready(um2_bready),
                .m_arid(um2_arid), .m_araddr(um2_araddr), .m_arlen(um2_arlen), .m_arsize(um2_arsize),
                .m_arburst(um2_arburst), .m_arlock(um2_arlock), .m_arcache(um2_arcache), .m_arprot(um2_arprot),
                .m_arvalid(um2_arvalid), .m_arready(um2_arready),
                .m_rid(um2_rid), .m_rdata(um2_rdata), .m_rresp(um2_rresp), .m_rlast(um2_rlast), .m_rvalid(um2_rvalid), .m_rready(um2_rready)
            );
            axi_upsizer_32_to_64 #(.IDW(4), .AW(32)) u_up_m3 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(jtag_awid), .s_awaddr(jtag_awaddr), .s_awlen(jtag_awlen), .s_awsize(jtag_awsize),
                .s_awburst(jtag_awburst), .s_awlock(jtag_awlock), .s_awcache(jtag_awcache), .s_awprot(jtag_awprot),
                .s_awvalid(jtag_awvalid), .s_awready(jtag_awready),
                .s_wdata(jtag_wdata), .s_wstrb(jtag_wstrb), .s_wlast(jtag_wlast), .s_wvalid(jtag_wvalid), .s_wready(jtag_wready),
                .s_bid(jtag_bid), .s_bresp(jtag_bresp), .s_bvalid(jtag_bvalid), .s_bready(jtag_bready),
                .s_arid(jtag_arid), .s_araddr(jtag_araddr), .s_arlen(jtag_arlen), .s_arsize(jtag_arsize),
                .s_arburst(jtag_arburst), .s_arlock(jtag_arlock), .s_arcache(jtag_arcache), .s_arprot(jtag_arprot),
                .s_arvalid(jtag_arvalid), .s_arready(jtag_arready),
                .s_rid(jtag_rid), .s_rdata(jtag_rdata), .s_rresp(jtag_rresp), .s_rlast(jtag_rlast), .s_rvalid(jtag_rvalid), .s_rready(jtag_rready),
                .m_awid(um3_awid), .m_awaddr(um3_awaddr), .m_awlen(um3_awlen), .m_awsize(um3_awsize),
                .m_awburst(um3_awburst), .m_awlock(um3_awlock), .m_awcache(um3_awcache), .m_awprot(um3_awprot),
                .m_awvalid(um3_awvalid), .m_awready(um3_awready),
                .m_wdata(um3_wdata), .m_wstrb(um3_wstrb), .m_wlast(um3_wlast), .m_wvalid(um3_wvalid), .m_wready(um3_wready),
                .m_bid(um3_bid), .m_bresp(um3_bresp), .m_bvalid(um3_bvalid), .m_bready(um3_bready),
                .m_arid(um3_arid), .m_araddr(um3_araddr), .m_arlen(um3_arlen), .m_arsize(um3_arsize),
                .m_arburst(um3_arburst), .m_arlock(um3_arlock), .m_arcache(um3_arcache), .m_arprot(um3_arprot),
                .m_arvalid(um3_arvalid), .m_arready(um3_arready),
                .m_rid(um3_rid), .m_rdata(um3_rdata), .m_rresp(um3_rresp), .m_rlast(um3_rlast), .m_rvalid(um3_rvalid), .m_rready(um3_rready)
            );
            if (ENABLE_EXT_AXI_MASTER) begin : g_up_m4
                axi_upsizer_32_to_64 #(.IDW(4), .AW(32)) u_up_m4 (
                    .clk(clk), .rst_n(rst_n),
                    .s_awid(ext_awid), .s_awaddr(ext_awaddr), .s_awlen(ext_awlen), .s_awsize(ext_awsize),
                    .s_awburst(ext_awburst), .s_awlock(ext_awlock), .s_awcache(ext_awcache), .s_awprot(ext_awprot),
                    .s_awvalid(ext_awvalid), .s_awready(ext_awready),
                    .s_wdata(ext_wdata), .s_wstrb(ext_wstrb), .s_wlast(ext_wlast), .s_wvalid(ext_wvalid), .s_wready(ext_wready),
                    .s_bid(ext_bid), .s_bresp(ext_bresp), .s_bvalid(ext_bvalid), .s_bready(ext_bready),
                    .s_arid(ext_arid), .s_araddr(ext_araddr), .s_arlen(ext_arlen), .s_arsize(ext_arsize),
                    .s_arburst(ext_arburst), .s_arlock(ext_arlock), .s_arcache(ext_arcache), .s_arprot(ext_arprot),
                    .s_arvalid(ext_arvalid), .s_arready(ext_arready),
                    .s_rid(ext_rid), .s_rdata(ext_rdata), .s_rresp(ext_rresp), .s_rlast(ext_rlast), .s_rvalid(ext_rvalid), .s_rready(ext_rready),
                    .m_awid(um4_awid), .m_awaddr(um4_awaddr), .m_awlen(um4_awlen), .m_awsize(um4_awsize),
                    .m_awburst(um4_awburst), .m_awlock(um4_awlock), .m_awcache(um4_awcache), .m_awprot(um4_awprot),
                    .m_awvalid(um4_awvalid), .m_awready(um4_awready),
                    .m_wdata(um4_wdata), .m_wstrb(um4_wstrb), .m_wlast(um4_wlast), .m_wvalid(um4_wvalid), .m_wready(um4_wready),
                    .m_bid(um4_bid), .m_bresp(um4_bresp), .m_bvalid(um4_bvalid), .m_bready(um4_bready),
                    .m_arid(um4_arid), .m_araddr(um4_araddr), .m_arlen(um4_arlen), .m_arsize(um4_arsize),
                    .m_arburst(um4_arburst), .m_arlock(um4_arlock), .m_arcache(um4_arcache), .m_arprot(um4_arprot),
                    .m_arvalid(um4_arvalid), .m_arready(um4_arready),
                    .m_rid(um4_rid), .m_rdata(um4_rdata), .m_rresp(um4_rresp), .m_rlast(um4_rlast), .m_rvalid(um4_rvalid), .m_rready(um4_rready)
                );
            end else begin : g_no_up_m4
                assign ext_awready = 1'b0; assign ext_wready = 1'b0;
                assign ext_bid = 4'd0; assign ext_bresp = 2'b00; assign ext_bvalid = 1'b0;
                assign ext_arready = 1'b0;
                assign ext_rid = 4'd0; assign ext_rdata = 32'd0; assign ext_rresp = 2'b00;
                assign ext_rlast = 1'b0; assign ext_rvalid = 1'b0;
                assign um4_awid = 4'd0; assign um4_awaddr = 32'd0; assign um4_awlen = 8'd0;
                assign um4_awsize = 3'd2; assign um4_awburst = 2'b01; assign um4_awlock = 2'b00;
                assign um4_awcache = 4'd0; assign um4_awprot = 3'd0; assign um4_awvalid = 1'b0;
                assign um4_wdata = {XDW{1'b0}}; assign um4_wstrb = {XSW{1'b0}};
                assign um4_wlast = 1'b0; assign um4_wvalid = 1'b0; assign um4_bready = 1'b0;
                assign um4_arid = 4'd0; assign um4_araddr = 32'd0; assign um4_arlen = 8'd0;
                assign um4_arsize = 3'd2; assign um4_arburst = 2'b01; assign um4_arlock = 2'b00;
                assign um4_arcache = 4'd0; assign um4_arprot = 3'd0; assign um4_arvalid = 1'b0;
                assign um4_rready = 1'b0;
            end
            axi_upsizer_32_to_64 #(.IDW(4), .AW(32)) u_up_m5 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(m5_awid), .s_awaddr(m5_awaddr), .s_awlen(m5_awlen), .s_awsize(m5_awsize),
                .s_awburst(m5_awburst), .s_awlock(m5_awlock), .s_awcache(m5_awcache), .s_awprot(m5_awprot),
                .s_awvalid(m5_awvalid), .s_awready(m5_awready),
                .s_wdata(m5_wdata), .s_wstrb(m5_wstrb), .s_wlast(m5_wlast), .s_wvalid(m5_wvalid), .s_wready(m5_wready),
                .s_bid(m5_bid), .s_bresp(m5_bresp), .s_bvalid(m5_bvalid), .s_bready(m5_bready),
                .s_arid(m5_arid), .s_araddr(m5_araddr), .s_arlen(m5_arlen), .s_arsize(m5_arsize),
                .s_arburst(m5_arburst), .s_arlock(m5_arlock), .s_arcache(m5_arcache), .s_arprot(m5_arprot),
                .s_arvalid(m5_arvalid), .s_arready(m5_arready),
                .s_rid(m5_rid), .s_rdata(m5_rdata), .s_rresp(m5_rresp), .s_rlast(m5_rlast), .s_rvalid(m5_rvalid), .s_rready(m5_rready),
                .m_awid(um5_awid), .m_awaddr(um5_awaddr), .m_awlen(um5_awlen), .m_awsize(um5_awsize),
                .m_awburst(um5_awburst), .m_awlock(um5_awlock), .m_awcache(um5_awcache), .m_awprot(um5_awprot),
                .m_awvalid(um5_awvalid), .m_awready(um5_awready),
                .m_wdata(um5_wdata), .m_wstrb(um5_wstrb), .m_wlast(um5_wlast), .m_wvalid(um5_wvalid), .m_wready(um5_wready),
                .m_bid(um5_bid), .m_bresp(um5_bresp), .m_bvalid(um5_bvalid), .m_bready(um5_bready),
                .m_arid(um5_arid), .m_araddr(um5_araddr), .m_arlen(um5_arlen), .m_arsize(um5_arsize),
                .m_arburst(um5_arburst), .m_arlock(um5_arlock), .m_arcache(um5_arcache), .m_arprot(um5_arprot),
                .m_arvalid(um5_arvalid), .m_arready(um5_arready),
                .m_rid(um5_rid), .m_rdata(um5_rdata), .m_rresp(um5_rresp), .m_rlast(um5_rlast), .m_rvalid(um5_rvalid), .m_rready(um5_rready)
            );
        end else begin : g_m_direct
            assign um0_arid = m0_arid; assign um0_araddr = m0_araddr; assign um0_arlen = m0_arlen;
            assign um0_arsize = m0_arsize; assign um0_arburst = m0_arburst; assign um0_arlock = m0_arlock;
            assign um0_arcache = m0_arcache; assign um0_arprot = m0_arprot; assign um0_arvalid = m0_arvalid;
            assign m0_arready = um0_arready; assign m0_rid = um0_rid; assign m0_rdata = um0_rdata;
            assign m0_rresp = um0_rresp; assign m0_rlast = um0_rlast; assign m0_rvalid = um0_rvalid; assign um0_rready = m0_rready;

            assign um2_awid = m2_awid; assign um2_awaddr = m2_awaddr; assign um2_awlen = m2_awlen;
            assign um2_awsize = m2_awsize; assign um2_awburst = m2_awburst; assign um2_awlock = m2_awlock;
            assign um2_awcache = m2_awcache; assign um2_awprot = m2_awprot; assign um2_awvalid = m2_awvalid; assign m2_awready = um2_awready;
            assign um2_wdata = m2_wdata; assign um2_wstrb = m2_wstrb; assign um2_wlast = m2_wlast; assign um2_wvalid = m2_wvalid; assign m2_wready = um2_wready;
            assign m2_bid = um2_bid; assign m2_bresp = um2_bresp; assign m2_bvalid = um2_bvalid; assign um2_bready = m2_bready;
            assign um2_arid = m2_arid; assign um2_araddr = m2_araddr; assign um2_arlen = m2_arlen;
            assign um2_arsize = m2_arsize; assign um2_arburst = m2_arburst; assign um2_arlock = m2_arlock;
            assign um2_arcache = m2_arcache; assign um2_arprot = m2_arprot; assign um2_arvalid = m2_arvalid; assign m2_arready = um2_arready;
            assign m2_rid = um2_rid; assign m2_rdata = um2_rdata; assign m2_rresp = um2_rresp; assign m2_rlast = um2_rlast; assign m2_rvalid = um2_rvalid; assign um2_rready = m2_rready;

            assign um3_awid = jtag_awid; assign um3_awaddr = jtag_awaddr; assign um3_awlen = jtag_awlen;
            assign um3_awsize = jtag_awsize; assign um3_awburst = jtag_awburst; assign um3_awlock = jtag_awlock;
            assign um3_awcache = jtag_awcache; assign um3_awprot = jtag_awprot; assign um3_awvalid = jtag_awvalid; assign jtag_awready = um3_awready;
            assign um3_wdata = jtag_wdata; assign um3_wstrb = jtag_wstrb; assign um3_wlast = jtag_wlast; assign um3_wvalid = jtag_wvalid; assign jtag_wready = um3_wready;
            assign jtag_bid = um3_bid; assign jtag_bresp = um3_bresp; assign jtag_bvalid = um3_bvalid; assign um3_bready = jtag_bready;
            assign um3_arid = jtag_arid; assign um3_araddr = jtag_araddr; assign um3_arlen = jtag_arlen;
            assign um3_arsize = jtag_arsize; assign um3_arburst = jtag_arburst; assign um3_arlock = jtag_arlock;
            assign um3_arcache = jtag_arcache; assign um3_arprot = jtag_arprot; assign um3_arvalid = jtag_arvalid; assign jtag_arready = um3_arready;
            assign jtag_rid = um3_rid; assign jtag_rdata = um3_rdata; assign jtag_rresp = um3_rresp; assign jtag_rlast = um3_rlast; assign jtag_rvalid = um3_rvalid; assign um3_rready = jtag_rready;

            assign um4_awid = ext_awid; assign um4_awaddr = ext_awaddr; assign um4_awlen = ext_awlen;
            assign um4_awsize = ext_awsize; assign um4_awburst = ext_awburst; assign um4_awlock = ext_awlock;
            assign um4_awcache = ext_awcache; assign um4_awprot = ext_awprot; assign um4_awvalid = ext_awvalid; assign ext_awready = um4_awready;
            assign um4_wdata = ext_wdata; assign um4_wstrb = ext_wstrb; assign um4_wlast = ext_wlast; assign um4_wvalid = ext_wvalid; assign ext_wready = um4_wready;
            assign ext_bid = um4_bid; assign ext_bresp = um4_bresp; assign ext_bvalid = um4_bvalid; assign um4_bready = ext_bready;
            assign um4_arid = ext_arid; assign um4_araddr = ext_araddr; assign um4_arlen = ext_arlen;
            assign um4_arsize = ext_arsize; assign um4_arburst = ext_arburst; assign um4_arlock = ext_arlock;
            assign um4_arcache = ext_arcache; assign um4_arprot = ext_arprot; assign um4_arvalid = ext_arvalid; assign ext_arready = um4_arready;
            assign ext_rid = um4_rid; assign ext_rdata = um4_rdata; assign ext_rresp = um4_rresp; assign ext_rlast = um4_rlast; assign ext_rvalid = um4_rvalid; assign um4_rready = ext_rready;

            assign um5_awid = m5_awid; assign um5_awaddr = m5_awaddr; assign um5_awlen = m5_awlen;
            assign um5_awsize = m5_awsize; assign um5_awburst = m5_awburst; assign um5_awlock = m5_awlock;
            assign um5_awcache = m5_awcache; assign um5_awprot = m5_awprot; assign um5_awvalid = m5_awvalid; assign m5_awready = um5_awready;
            assign um5_wdata = m5_wdata; assign um5_wstrb = m5_wstrb; assign um5_wlast = m5_wlast; assign um5_wvalid = m5_wvalid; assign m5_wready = um5_wready;
            assign m5_bid = um5_bid; assign m5_bresp = um5_bresp; assign m5_bvalid = um5_bvalid; assign um5_bready = m5_bready;
            assign um5_arid = m5_arid; assign um5_araddr = m5_araddr; assign um5_arlen = m5_arlen;
            assign um5_arsize = m5_arsize; assign um5_arburst = m5_arburst; assign um5_arlock = m5_arlock;
            assign um5_arcache = m5_arcache; assign um5_arprot = m5_arprot; assign um5_arvalid = m5_arvalid; assign m5_arready = um5_arready;
            assign m5_rid = um5_rid; assign m5_rdata = um5_rdata; assign m5_rresp = um5_rresp; assign m5_rlast = um5_rlast; assign m5_rvalid = um5_rvalid; assign um5_rready = m5_rready;
        end
    endgenerate

    // ---- Pack master request vectors (idx: {m5/core1,ext,jtag,dma,d$/scu,i$}) ----
    wire [NM*4-1:0]   xm_awid    = { um5_awid,    um4_awid,   um3_awid,   um2_awid,   m1_awid,   4'd0 };
    wire [NM*32-1:0]  xm_awaddr  = { um5_awaddr,  um4_awaddr, um3_awaddr, um2_awaddr, m1_awaddr, 32'd0 };
    wire [NM*8-1:0]   xm_awlen   = { um5_awlen,   um4_awlen,  um3_awlen,  um2_awlen,  m1_awlen,  8'd0 };
    wire [NM*3-1:0]   xm_awsize  = { um5_awsize,  um4_awsize, um3_awsize, um2_awsize, m1_awsize, 3'd0 };
    wire [NM*2-1:0]   xm_awburst = { um5_awburst, um4_awburst,um3_awburst,um2_awburst,m1_awburst,2'd0 };
    wire [NM*2-1:0]   xm_awlock  = { um5_awlock,  um4_awlock, um3_awlock, um2_awlock, m1_awlock, 2'd0 };
    wire [NM*4-1:0]   xm_awcache = { um5_awcache, um4_awcache,um3_awcache,um2_awcache,m1_awcache,4'd0 };
    wire [NM*3-1:0]   xm_awprot  = { um5_awprot,  um4_awprot, um3_awprot, um2_awprot, m1_awprot, 3'd0 };
    wire [NM*4-1:0]   xm_awqos   = { `SOC_XBAR_QOS_DCACHE, `SOC_XBAR_QOS_EXT, `SOC_XBAR_QOS_JTAG,
                                     `SOC_XBAR_QOS_DMA, `SOC_XBAR_QOS_DCACHE,
                                     `SOC_XBAR_QOS_ICACHE };
    wire [NM-1:0]     xm_awvalid = { um5_awvalid, um4_awvalid, um3_awvalid, um2_awvalid, m1_awvalid, 1'b0 };
    wire [NM-1:0]     xm_awready;

    wire [NM*XDW-1:0] xm_wdata   = { um5_wdata,  um4_wdata, um3_wdata, um2_wdata, m1_wdata, {XDW{1'b0}} };
    wire [NM*XSW-1:0] xm_wstrb   = { um5_wstrb,  um4_wstrb, um3_wstrb, um2_wstrb, m1_wstrb, {XSW{1'b0}} };
    wire [NM-1:0]     xm_wlast   = { um5_wlast,  um4_wlast, um3_wlast, um2_wlast, m1_wlast, 1'b0 };
    wire [NM-1:0]     xm_wvalid  = { um5_wvalid, um4_wvalid, um3_wvalid, um2_wvalid, m1_wvalid, 1'b0 };
    wire [NM-1:0]     xm_wready;

    wire [NM*4-1:0]   xm_bid;
    wire [NM*2-1:0]   xm_bresp;
    wire [NM-1:0]     xm_bvalid;
    wire [NM-1:0]     xm_bready  = { um5_bready, um4_bready, um3_bready, um2_bready, m1_bready, 1'b0 };

    wire [NM*4-1:0]   xm_arid    = { um5_arid,    um4_arid,   um3_arid,   um2_arid,   m1_arid,   um0_arid };
    wire [NM*32-1:0]  xm_araddr  = { um5_araddr,  um4_araddr, um3_araddr, um2_araddr, m1_araddr, um0_araddr };
    wire [NM*8-1:0]   xm_arlen   = { um5_arlen,   um4_arlen,  um3_arlen,  um2_arlen,  m1_arlen,  um0_arlen };
    wire [NM*3-1:0]   xm_arsize  = { um5_arsize,  um4_arsize, um3_arsize, um2_arsize, m1_arsize, um0_arsize };
    wire [NM*2-1:0]   xm_arburst = { um5_arburst, um4_arburst,um3_arburst,um2_arburst,m1_arburst,um0_arburst };
    wire [NM*2-1:0]   xm_arlock  = { um5_arlock,  um4_arlock, um3_arlock, um2_arlock, m1_arlock, um0_arlock };
    wire [NM*4-1:0]   xm_arcache = { um5_arcache, um4_arcache,um3_arcache,um2_arcache,m1_arcache,um0_arcache };
    wire [NM*3-1:0]   xm_arprot  = { um5_arprot,  um4_arprot, um3_arprot, um2_arprot, m1_arprot, um0_arprot };
    wire [NM*4-1:0]   xm_arqos   = { `SOC_XBAR_QOS_DCACHE, `SOC_XBAR_QOS_EXT, `SOC_XBAR_QOS_JTAG,
                                     `SOC_XBAR_QOS_DMA, `SOC_XBAR_QOS_DCACHE,
                                     `SOC_XBAR_QOS_ICACHE };
    wire [NM-1:0]     xm_arvalid = { um5_arvalid, um4_arvalid, um3_arvalid, um2_arvalid, m1_arvalid, um0_arvalid };
    wire [NM-1:0]     xm_arready;

    wire [NM*4-1:0]   xm_rid;
    wire [NM*XDW-1:0] xm_rdata;
    wire [NM*2-1:0]   xm_rresp;
    wire [NM-1:0]     xm_rlast;
    wire [NM-1:0]     xm_rvalid;
    wire [NM-1:0]     xm_rready  = { um5_rready, um4_rready, um3_rready, um2_rready, m1_rready, um0_rready };

    // ---- Unpack master response vectors ----
    assign um0_arready = xm_arready[0];
    assign um0_rid     = xm_rid  [0*4 +: 4];
    assign um0_rdata   = xm_rdata[0*XDW +: XDW];
    assign um0_rresp   = xm_rresp[0*2 +: 2];
    assign um0_rlast   = xm_rlast[0];
    assign um0_rvalid  = xm_rvalid[0];

    assign m1_awready  = xm_awready[1];
    assign m1_wready   = xm_wready[1];
    assign m1_bid      = xm_bid  [1*4 +: 4];
    assign m1_bresp    = xm_bresp[1*2 +: 2];
    assign m1_bvalid   = xm_bvalid[1];
    assign m1_arready  = xm_arready[1];
    assign m1_rid      = xm_rid  [1*4 +: 4];
    assign m1_rdata    = xm_rdata[1*XDW +: XDW];
    assign m1_rresp    = xm_rresp[1*2 +: 2];
    assign m1_rlast    = xm_rlast[1];
    assign m1_rvalid   = xm_rvalid[1];

    assign um2_awready = xm_awready[2];
    assign um2_wready  = xm_wready[2];
    assign um2_bid     = xm_bid  [2*4 +: 4];
    assign um2_bresp   = xm_bresp[2*2 +: 2];
    assign um2_bvalid  = xm_bvalid[2];
    assign um2_arready = xm_arready[2];
    assign um2_rid     = xm_rid  [2*4 +: 4];
    assign um2_rdata   = xm_rdata[2*XDW +: XDW];
    assign um2_rresp   = xm_rresp[2*2 +: 2];
    assign um2_rlast   = xm_rlast[2];
    assign um2_rvalid  = xm_rvalid[2];

    assign um3_awready = xm_awready[3];
    assign um3_wready  = xm_wready[3];
    assign um3_bid     = xm_bid  [3*4 +: 4];
    assign um3_bresp   = xm_bresp[3*2 +: 2];
    assign um3_bvalid  = xm_bvalid[3];
    assign um3_arready = xm_arready[3];
    assign um3_rid     = xm_rid  [3*4 +: 4];
    assign um3_rdata   = xm_rdata[3*XDW +: XDW];
    assign um3_rresp   = xm_rresp[3*2 +: 2];
    assign um3_rlast   = xm_rlast[3];
    assign um3_rvalid  = xm_rvalid[3];

    assign um4_awready = xm_awready[4];
    assign um4_wready  = xm_wready[4];
    assign um4_bid     = xm_bid  [4*4 +: 4];
    assign um4_bresp   = xm_bresp[4*2 +: 2];
    assign um4_bvalid  = xm_bvalid[4];
    assign um4_arready = xm_arready[4];
    assign um4_rid     = xm_rid  [4*4 +: 4];
    assign um4_rdata   = xm_rdata[4*XDW +: XDW];
    assign um4_rresp   = xm_rresp[4*2 +: 2];
    assign um4_rlast   = xm_rlast[4];
    assign um4_rvalid  = xm_rvalid[4];

    assign um5_awready = xm_awready[5];
    assign um5_wready  = xm_wready[5];
    assign um5_bid     = xm_bid  [5*4 +: 4];
    assign um5_bresp   = xm_bresp[5*2 +: 2];
    assign um5_bvalid  = xm_bvalid[5];
    assign um5_arready = xm_arready[5];
    assign um5_rid     = xm_rid  [5*4 +: 4];
    assign um5_rdata   = xm_rdata[5*XDW +: XDW];
    assign um5_rresp   = xm_rresp[5*2 +: 2];
    assign um5_rlast   = xm_rlast[5];
    assign um5_rvalid  = xm_rvalid[5];

    // ---- Pack slave vectors (idx: {bootrom,ddr,flash,apb,sram}) ----
    wire [NS*4-1:0]   xs_awid;    wire [NS*32-1:0] xs_awaddr;  wire [NS*8-1:0] xs_awlen;
    wire [NS*3-1:0]   xs_awsize;  wire [NS*2-1:0]  xs_awburst; wire [NS*2-1:0] xs_awlock;
    wire [NS*4-1:0]   xs_awcache; wire [NS*3-1:0]  xs_awprot;  wire [NS-1:0]   xs_awvalid;
    wire [NS-1:0]     xs_awready;
    wire [NS*XDW-1:0] xs_wdata;   wire [NS*XSW-1:0] xs_wstrb;  wire [NS-1:0]   xs_wlast;
    wire [NS-1:0]     xs_wvalid;  wire [NS-1:0]    xs_wready;
    wire [NS*4-1:0]   xs_bid;
    wire [NS*2-1:0]   xs_bresp;
    wire [NS-1:0]     xs_bvalid;
    wire [NS-1:0]     xs_bready;
    wire [NS*4-1:0]   xs_arid;    wire [NS*32-1:0] xs_araddr;  wire [NS*8-1:0] xs_arlen;
    wire [NS*3-1:0]   xs_arsize;  wire [NS*2-1:0]  xs_arburst; wire [NS*2-1:0] xs_arlock;
    wire [NS*4-1:0]   xs_arcache; wire [NS*3-1:0]  xs_arprot;  wire [NS-1:0]   xs_arvalid;
    wire [NS-1:0]     xs_arready;
    wire [NS*4-1:0]   xs_rid;
    wire [NS*XDW-1:0] xs_rdata;
    wire [NS*2-1:0]   xs_rresp;
    wire [NS-1:0]     xs_rlast;
    wire [NS-1:0]     xs_rvalid;
    wire [NS-1:0]     xs_rready;

    // Direct native XDW passthrough for on-chip SRAM/L2 (s0)
    assign s0_awid   = xs_awid  [0*4   +: 4];
    assign s0_awaddr = xs_awaddr[0*32  +: 32];
    assign s0_awlen  = xs_awlen [0*8   +: 8];
    assign s0_awsize = xs_awsize[0*3   +: 3];
    assign s0_awburst= xs_awburst[0*2  +: 2];
    assign s0_awlock = xs_awlock[0*2   +: 2];
    assign s0_awcache= xs_awcache[0*4  +: 4];
    assign s0_awprot = xs_awprot[0*3   +: 3];
    assign s0_awvalid= xs_awvalid[0];
    assign s0_wdata  = xs_wdata [0*XDW +: XDW];
    assign s0_wstrb  = xs_wstrb [0*XSW +: XSW];
    assign s0_wlast  = xs_wlast [0];
    assign s0_wvalid = xs_wvalid[0];
    assign s0_bready = xs_bready[0];
    assign s0_arid   = xs_arid  [0*4   +: 4];
    assign s0_araddr = xs_araddr[0*32  +: 32];
    assign s0_arlen  = xs_arlen [0*8   +: 8];
    assign s0_arsize = xs_arsize[0*3   +: 3];
    assign s0_arburst= xs_arburst[0*2  +: 2];
    assign s0_arlock = xs_arlock[0*2   +: 2];
    assign s0_arcache= xs_arcache[0*4  +: 4];
    assign s0_arprot = xs_arprot[0*3   +: 3];
    assign s0_arvalid= xs_arvalid[0];
    assign s0_rready = xs_rready[0];

    assign xs_awready[0]        = s0_awready;
    assign xs_wready[0]         = s0_wready;
    assign xs_bid[0*4   +: 4]   = s0_bid;
    assign xs_bresp[0*2 +: 2]   = s0_bresp;
    assign xs_bvalid[0]         = s0_bvalid;
    assign xs_arready[0]        = s0_arready;
    assign xs_rid[0*4   +: 4]   = s0_rid;
    assign xs_rdata[0*XDW +: XDW] = s0_rdata;
    assign xs_rresp[0*2 +: 2]   = s0_rresp;
    assign xs_rlast[0]          = s0_rlast;
    assign xs_rvalid[0]         = s0_rvalid;

    // Slave-side 32-bit adapted buses for s1 (APB), s2 (Flash), s3 (DDR), s4 (Boot ROM)
    wire [3:0]  ds1_awid, ds1_bid, ds1_arid, ds1_rid;
    wire [31:0] ds1_awaddr, ds1_wdata, ds1_araddr, ds1_rdata;
    wire [7:0]  ds1_awlen, ds1_arlen;
    wire [2:0]  ds1_awsize, ds1_arsize;
    wire [1:0]  ds1_awburst, ds1_bresp, ds1_arburst, ds1_rresp;
    wire [3:0]  ds1_wstrb;
    wire        ds1_awvalid, ds1_awready, ds1_wlast, ds1_wvalid, ds1_wready;
    wire        ds1_bvalid, ds1_bready, ds1_arvalid, ds1_arready, ds1_rlast, ds1_rvalid, ds1_rready;

    wire [3:0]  ds2_awid, ds2_bid, ds2_arid, ds2_rid;
    wire [31:0] ds2_awaddr, ds2_wdata, ds2_araddr, ds2_rdata;
    wire [7:0]  ds2_awlen, ds2_arlen;
    wire [2:0]  ds2_awsize, ds2_arsize;
    wire [1:0]  ds2_awburst, ds2_bresp, ds2_arburst, ds2_rresp;
    wire [3:0]  ds2_wstrb;
    wire        ds2_awvalid, ds2_awready, ds2_wlast, ds2_wvalid, ds2_wready;
    wire        ds2_bvalid, ds2_bready, ds2_arvalid, ds2_arready, ds2_rlast, ds2_rvalid, ds2_rready;

    wire [3:0]  ds3_awid, ds3_bid, ds3_arid, ds3_rid;
    wire [31:0] ds3_awaddr, ds3_wdata, ds3_araddr, ds3_rdata;
    wire [7:0]  ds3_awlen, ds3_arlen;
    wire [2:0]  ds3_awsize, ds3_arsize;
    wire [1:0]  ds3_awburst, ds3_bresp, ds3_arburst, ds3_rresp;
    wire [3:0]  ds3_wstrb;
    wire        ds3_awvalid, ds3_awready, ds3_wlast, ds3_wvalid, ds3_wready;
    wire        ds3_bvalid, ds3_bready, ds3_arvalid, ds3_arready, ds3_rlast, ds3_rvalid, ds3_rready;

    generate
        if (MAIN_DW == 64) begin : g_s_downsize
            axi_downsizer_64_to_32 #(.IDW(4), .AW(32)) u_dn_s1 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(xs_awid[1*4+:4]), .s_awaddr(xs_awaddr[1*32+:32]), .s_awlen(xs_awlen[1*8+:8]),
                .s_awsize(xs_awsize[1*3+:3]), .s_awburst(xs_awburst[1*2+:2]),
                .s_awlock(xs_awlock[1*2+:2]), .s_awcache(xs_awcache[1*4+:4]), .s_awprot(xs_awprot[1*3+:3]),
                .s_awvalid(xs_awvalid[1]), .s_awready(xs_awready[1]),
                .s_wdata(xs_wdata[1*XDW+:XDW]), .s_wstrb(xs_wstrb[1*XSW+:XSW]), .s_wlast(xs_wlast[1]),
                .s_wvalid(xs_wvalid[1]), .s_wready(xs_wready[1]),
                .s_bid(xs_bid[1*4+:4]), .s_bresp(xs_bresp[1*2+:2]), .s_bvalid(xs_bvalid[1]), .s_bready(xs_bready[1]),
                .s_arid(xs_arid[1*4+:4]), .s_araddr(xs_araddr[1*32+:32]), .s_arlen(xs_arlen[1*8+:8]),
                .s_arsize(xs_arsize[1*3+:3]), .s_arburst(xs_arburst[1*2+:2]),
                .s_arlock(xs_arlock[1*2+:2]), .s_arcache(xs_arcache[1*4+:4]), .s_arprot(xs_arprot[1*3+:3]),
                .s_arvalid(xs_arvalid[1]), .s_arready(xs_arready[1]),
                .s_rid(xs_rid[1*4+:4]), .s_rdata(xs_rdata[1*XDW+:XDW]), .s_rresp(xs_rresp[1*2+:2]),
                .s_rlast(xs_rlast[1]), .s_rvalid(xs_rvalid[1]), .s_rready(xs_rready[1]),
                .m_awid(ds1_awid), .m_awaddr(ds1_awaddr), .m_awlen(ds1_awlen), .m_awsize(ds1_awsize),
                .m_awburst(ds1_awburst), .m_awlock(s1_awlock), .m_awcache(s1_awcache), .m_awprot(s1_awprot),
                .m_awvalid(ds1_awvalid), .m_awready(ds1_awready),
                .m_wdata(ds1_wdata), .m_wstrb(ds1_wstrb), .m_wlast(ds1_wlast), .m_wvalid(ds1_wvalid), .m_wready(ds1_wready),
                .m_bid(ds1_bid), .m_bresp(ds1_bresp), .m_bvalid(ds1_bvalid), .m_bready(ds1_bready),
                .m_arid(ds1_arid), .m_araddr(ds1_araddr), .m_arlen(ds1_arlen), .m_arsize(ds1_arsize),
                .m_arburst(ds1_arburst), .m_arlock(s1_arlock), .m_arcache(s1_arcache), .m_arprot(s1_arprot),
                .m_arvalid(ds1_arvalid), .m_arready(ds1_arready),
                .m_rid(ds1_rid), .m_rdata(ds1_rdata), .m_rresp(ds1_rresp), .m_rlast(ds1_rlast), .m_rvalid(ds1_rvalid), .m_rready(ds1_rready)
            );
            axi_downsizer_64_to_32 #(.IDW(4), .AW(32)) u_dn_s2 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(xs_awid[2*4+:4]), .s_awaddr(xs_awaddr[2*32+:32]), .s_awlen(xs_awlen[2*8+:8]),
                .s_awsize(xs_awsize[2*3+:3]), .s_awburst(xs_awburst[2*2+:2]),
                .s_awlock(xs_awlock[2*2+:2]), .s_awcache(xs_awcache[2*4+:4]), .s_awprot(xs_awprot[2*3+:3]),
                .s_awvalid(xs_awvalid[2]), .s_awready(xs_awready[2]),
                .s_wdata(xs_wdata[2*XDW+:XDW]), .s_wstrb(xs_wstrb[2*XSW+:XSW]), .s_wlast(xs_wlast[2]),
                .s_wvalid(xs_wvalid[2]), .s_wready(xs_wready[2]),
                .s_bid(xs_bid[2*4+:4]), .s_bresp(xs_bresp[2*2+:2]), .s_bvalid(xs_bvalid[2]), .s_bready(xs_bready[2]),
                .s_arid(xs_arid[2*4+:4]), .s_araddr(xs_araddr[2*32+:32]), .s_arlen(xs_arlen[2*8+:8]),
                .s_arsize(xs_arsize[2*3+:3]), .s_arburst(xs_arburst[2*2+:2]),
                .s_arlock(xs_arlock[2*2+:2]), .s_arcache(xs_arcache[2*4+:4]), .s_arprot(xs_arprot[2*3+:3]),
                .s_arvalid(xs_arvalid[2]), .s_arready(xs_arready[2]),
                .s_rid(xs_rid[2*4+:4]), .s_rdata(xs_rdata[2*XDW+:XDW]), .s_rresp(xs_rresp[2*2+:2]),
                .s_rlast(xs_rlast[2]), .s_rvalid(xs_rvalid[2]), .s_rready(xs_rready[2]),
                .m_awid(ds2_awid), .m_awaddr(ds2_awaddr), .m_awlen(ds2_awlen), .m_awsize(ds2_awsize),
                .m_awburst(ds2_awburst), .m_awlock(s2_awlock), .m_awcache(s2_awcache), .m_awprot(s2_awprot),
                .m_awvalid(ds2_awvalid), .m_awready(ds2_awready),
                .m_wdata(ds2_wdata), .m_wstrb(ds2_wstrb), .m_wlast(ds2_wlast), .m_wvalid(ds2_wvalid), .m_wready(ds2_wready),
                .m_bid(ds2_bid), .m_bresp(ds2_bresp), .m_bvalid(ds2_bvalid), .m_bready(ds2_bready),
                .m_arid(ds2_arid), .m_araddr(ds2_araddr), .m_arlen(ds2_arlen), .m_arsize(ds2_arsize),
                .m_arburst(ds2_arburst), .m_arlock(s2_arlock), .m_arcache(s2_arcache), .m_arprot(s2_arprot),
                .m_arvalid(ds2_arvalid), .m_arready(ds2_arready),
                .m_rid(ds2_rid), .m_rdata(ds2_rdata), .m_rresp(ds2_rresp), .m_rlast(ds2_rlast), .m_rvalid(ds2_rvalid), .m_rready(ds2_rready)
            );
            axi_downsizer_64_to_32 #(.IDW(4), .AW(32)) u_dn_s3 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(xs_awid[3*4+:4]), .s_awaddr(xs_awaddr[3*32+:32]), .s_awlen(xs_awlen[3*8+:8]),
                .s_awsize(xs_awsize[3*3+:3]), .s_awburst(xs_awburst[3*2+:2]),
                .s_awlock(xs_awlock[3*2+:2]), .s_awcache(xs_awcache[3*4+:4]), .s_awprot(xs_awprot[3*3+:3]),
                .s_awvalid(xs_awvalid[3]), .s_awready(xs_awready[3]),
                .s_wdata(xs_wdata[3*XDW+:XDW]), .s_wstrb(xs_wstrb[3*XSW+:XSW]), .s_wlast(xs_wlast[3]),
                .s_wvalid(xs_wvalid[3]), .s_wready(xs_wready[3]),
                .s_bid(xs_bid[3*4+:4]), .s_bresp(xs_bresp[3*2+:2]), .s_bvalid(xs_bvalid[3]), .s_bready(xs_bready[3]),
                .s_arid(xs_arid[3*4+:4]), .s_araddr(xs_araddr[3*32+:32]), .s_arlen(xs_arlen[3*8+:8]),
                .s_arsize(xs_arsize[3*3+:3]), .s_arburst(xs_arburst[3*2+:2]),
                .s_arlock(xs_arlock[3*2+:2]), .s_arcache(xs_arcache[3*4+:4]), .s_arprot(xs_arprot[3*3+:3]),
                .s_arvalid(xs_arvalid[3]), .s_arready(xs_arready[3]),
                .s_rid(xs_rid[3*4+:4]), .s_rdata(xs_rdata[3*XDW+:XDW]), .s_rresp(xs_rresp[3*2+:2]),
                .s_rlast(xs_rlast[3]), .s_rvalid(xs_rvalid[3]), .s_rready(xs_rready[3]),
                .m_awid(ds3_awid), .m_awaddr(ds3_awaddr), .m_awlen(ds3_awlen), .m_awsize(ds3_awsize),
                .m_awburst(ds3_awburst), .m_awlock(s3_awlock), .m_awcache(s3_awcache), .m_awprot(s3_awprot),
                .m_awvalid(ds3_awvalid), .m_awready(ds3_awready),
                .m_wdata(ds3_wdata), .m_wstrb(ds3_wstrb), .m_wlast(ds3_wlast), .m_wvalid(ds3_wvalid), .m_wready(ds3_wready),
                .m_bid(ds3_bid), .m_bresp(ds3_bresp), .m_bvalid(ds3_bvalid), .m_bready(ds3_bready),
                .m_arid(ds3_arid), .m_araddr(ds3_araddr), .m_arlen(ds3_arlen), .m_arsize(ds3_arsize),
                .m_arburst(ds3_arburst), .m_arlock(s3_arlock), .m_arcache(s3_arcache), .m_arprot(s3_arprot),
                .m_arvalid(ds3_arvalid), .m_arready(ds3_arready),
                .m_rid(ds3_rid), .m_rdata(ds3_rdata), .m_rresp(ds3_rresp), .m_rlast(ds3_rlast), .m_rvalid(ds3_rvalid), .m_rready(ds3_rready)
            );
            axi_downsizer_64_to_32 #(.IDW(4), .AW(32)) u_dn_s4 (
                .clk(clk), .rst_n(rst_n),
                .s_awid(xs_awid[4*4+:4]), .s_awaddr(xs_awaddr[4*32+:32]), .s_awlen(xs_awlen[4*8+:8]),
                .s_awsize(xs_awsize[4*3+:3]), .s_awburst(xs_awburst[4*2+:2]),
                .s_awlock(xs_awlock[4*2+:2]), .s_awcache(xs_awcache[4*4+:4]), .s_awprot(xs_awprot[4*3+:3]),
                .s_awvalid(xs_awvalid[4]), .s_awready(xs_awready[4]),
                .s_wdata(xs_wdata[4*XDW+:XDW]), .s_wstrb(xs_wstrb[4*XSW+:XSW]), .s_wlast(xs_wlast[4]),
                .s_wvalid(xs_wvalid[4]), .s_wready(xs_wready[4]),
                .s_bid(xs_bid[4*4+:4]), .s_bresp(xs_bresp[4*2+:2]), .s_bvalid(xs_bvalid[4]), .s_bready(xs_bready[4]),
                .s_arid(xs_arid[4*4+:4]), .s_araddr(xs_araddr[4*32+:32]), .s_arlen(xs_arlen[4*8+:8]),
                .s_arsize(xs_arsize[4*3+:3]), .s_arburst(xs_arburst[4*2+:2]),
                .s_arlock(xs_arlock[4*2+:2]), .s_arcache(xs_arcache[4*4+:4]), .s_arprot(xs_arprot[4*3+:3]),
                .s_arvalid(xs_arvalid[4]), .s_arready(xs_arready[4]),
                .s_rid(xs_rid[4*4+:4]), .s_rdata(xs_rdata[4*XDW+:XDW]), .s_rresp(xs_rresp[4*2+:2]),
                .s_rlast(xs_rlast[4]), .s_rvalid(xs_rvalid[4]), .s_rready(xs_rready[4]),
                .m_awid(s4_awid), .m_awaddr(s4_awaddr), .m_awlen(s4_awlen), .m_awsize(s4_awsize),
                .m_awburst(s4_awburst), .m_awlock(s4_awlock), .m_awcache(s4_awcache), .m_awprot(s4_awprot),
                .m_awvalid(s4_awvalid), .m_awready(s4_awready),
                .m_wdata(s4_wdata), .m_wstrb(s4_wstrb), .m_wlast(s4_wlast), .m_wvalid(s4_wvalid), .m_wready(s4_wready),
                .m_bid(s4_bid), .m_bresp(s4_bresp), .m_bvalid(s4_bvalid), .m_bready(s4_bready),
                .m_arid(s4_arid), .m_araddr(s4_araddr), .m_arlen(s4_arlen), .m_arsize(s4_arsize),
                .m_arburst(s4_arburst), .m_arlock(s4_arlock), .m_arcache(s4_arcache), .m_arprot(s4_arprot),
                .m_arvalid(s4_arvalid), .m_arready(s4_arready),
                .m_rid(s4_rid), .m_rdata(s4_rdata), .m_rresp(s4_rresp), .m_rlast(s4_rlast), .m_rvalid(s4_rvalid), .m_rready(s4_rready)
            );
        end else begin : g_s_direct
            assign ds1_awid = xs_awid[1*4+:4]; assign ds1_awaddr = xs_awaddr[1*32+:32]; assign ds1_awlen = xs_awlen[1*8+:8];
            assign ds1_awsize = xs_awsize[1*3+:3]; assign ds1_awburst = xs_awburst[1*2+:2];
            assign s1_awlock = xs_awlock[1*2+:2]; assign s1_awcache = xs_awcache[1*4+:4]; assign s1_awprot = xs_awprot[1*3+:3];
            assign ds1_awvalid = xs_awvalid[1]; assign xs_awready[1] = ds1_awready;
            assign ds1_wdata = xs_wdata[1*XDW+:32]; assign ds1_wstrb = xs_wstrb[1*XSW+:4]; assign ds1_wlast = xs_wlast[1];
            assign ds1_wvalid = xs_wvalid[1]; assign xs_wready[1] = ds1_wready;
            assign xs_bid[1*4+:4] = ds1_bid; assign xs_bresp[1*2+:2] = ds1_bresp; assign xs_bvalid[1] = ds1_bvalid; assign ds1_bready = xs_bready[1];
            assign ds1_arid = xs_arid[1*4+:4]; assign ds1_araddr = xs_araddr[1*32+:32]; assign ds1_arlen = xs_arlen[1*8+:8];
            assign ds1_arsize = xs_arsize[1*3+:3]; assign ds1_arburst = xs_arburst[1*2+:2];
            assign s1_arlock = xs_arlock[1*2+:2]; assign s1_arcache = xs_arcache[1*4+:4]; assign s1_arprot = xs_arprot[1*3+:3];
            assign ds1_arvalid = xs_arvalid[1]; assign xs_arready[1] = ds1_arready;
            assign xs_rid[1*4+:4] = ds1_rid; assign xs_rdata[1*XDW+:32] = ds1_rdata; assign xs_rresp[1*2+:2] = ds1_rresp;
            assign xs_rlast[1] = ds1_rlast; assign xs_rvalid[1] = ds1_rvalid; assign ds1_rready = xs_rready[1];

            assign ds2_awid = xs_awid[2*4+:4]; assign ds2_awaddr = xs_awaddr[2*32+:32]; assign ds2_awlen = xs_awlen[2*8+:8];
            assign ds2_awsize = xs_awsize[2*3+:3]; assign ds2_awburst = xs_awburst[2*2+:2];
            assign s2_awlock = xs_awlock[2*2+:2]; assign s2_awcache = xs_awcache[2*4+:4]; assign s2_awprot = xs_awprot[2*3+:3];
            assign ds2_awvalid = xs_awvalid[2]; assign xs_awready[2] = ds2_awready;
            assign ds2_wdata = xs_wdata[2*XDW+:32]; assign ds2_wstrb = xs_wstrb[2*XSW+:4]; assign ds2_wlast = xs_wlast[2];
            assign ds2_wvalid = xs_wvalid[2]; assign xs_wready[2] = ds2_wready;
            assign xs_bid[2*4+:4] = ds2_bid; assign xs_bresp[2*2+:2] = ds2_bresp; assign xs_bvalid[2] = ds2_bvalid; assign ds2_bready = xs_bready[2];
            assign ds2_arid = xs_arid[2*4+:4]; assign ds2_araddr = xs_araddr[2*32+:32]; assign ds2_arlen = xs_arlen[2*8+:8];
            assign ds2_arsize = xs_arsize[2*3+:3]; assign ds2_arburst = xs_arburst[2*2+:2];
            assign s2_arlock = xs_arlock[2*2+:2]; assign s2_arcache = xs_arcache[2*4+:4]; assign s2_arprot = xs_arprot[2*3+:3];
            assign ds2_arvalid = xs_arvalid[2]; assign xs_arready[2] = ds2_arready;
            assign xs_rid[2*4+:4] = ds2_rid; assign xs_rdata[2*XDW+:32] = ds2_rdata; assign xs_rresp[2*2+:2] = ds2_rresp;
            assign xs_rlast[2] = ds2_rlast; assign xs_rvalid[2] = ds2_rvalid; assign ds2_rready = xs_rready[2];

            assign ds3_awid = xs_awid[3*4+:4]; assign ds3_awaddr = xs_awaddr[3*32+:32]; assign ds3_awlen = xs_awlen[3*8+:8];
            assign ds3_awsize = xs_awsize[3*3+:3]; assign ds3_awburst = xs_awburst[3*2+:2];
            assign s3_awlock = xs_awlock[3*2+:2]; assign s3_awcache = xs_awcache[3*4+:4]; assign s3_awprot = xs_awprot[3*3+:3];
            assign ds3_awvalid = xs_awvalid[3]; assign xs_awready[3] = ds3_awready;
            assign ds3_wdata = xs_wdata[3*XDW+:32]; assign ds3_wstrb = xs_wstrb[3*XSW+:4]; assign ds3_wlast = xs_wlast[3];
            assign ds3_wvalid = xs_wvalid[3]; assign xs_wready[3] = ds3_wready;
            assign xs_bid[3*4+:4] = ds3_bid; assign xs_bresp[3*2+:2] = ds3_bresp; assign xs_bvalid[3] = ds3_bvalid; assign ds3_bready = xs_bready[3];
            assign ds3_arid = xs_arid[3*4+:4]; assign ds3_araddr = xs_araddr[3*32+:32]; assign ds3_arlen = xs_arlen[3*8+:8];
            assign ds3_arsize = xs_arsize[3*3+:3]; assign ds3_arburst = xs_arburst[3*2+:2];
            assign s3_arlock = xs_arlock[3*2+:2]; assign s3_arcache = xs_arcache[3*4+:4]; assign s3_arprot = xs_arprot[3*3+:3];
            assign ds3_arvalid = xs_arvalid[3]; assign xs_arready[3] = ds3_arready;
            assign xs_rid[3*4+:4] = ds3_rid; assign xs_rdata[3*XDW+:32] = ds3_rdata; assign xs_rresp[3*2+:2] = ds3_rresp;
            assign xs_rlast[3] = ds3_rlast; assign xs_rvalid[3] = ds3_rvalid; assign ds3_rready = xs_rready[3];

            assign s4_awid = xs_awid[4*4+:4]; assign s4_awaddr = xs_awaddr[4*32+:32]; assign s4_awlen = xs_awlen[4*8+:8];
            assign s4_awsize = xs_awsize[4*3+:3]; assign s4_awburst = xs_awburst[4*2+:2];
            assign s4_awlock = xs_awlock[4*2+:2]; assign s4_awcache = xs_awcache[4*4+:4]; assign s4_awprot = xs_awprot[4*3+:3];
            assign s4_awvalid = xs_awvalid[4]; assign xs_awready[4] = s4_awready;
            assign s4_wdata = xs_wdata[4*XDW+:32]; assign s4_wstrb = xs_wstrb[4*XSW+:4]; assign s4_wlast = xs_wlast[4];
            assign s4_wvalid = xs_wvalid[4]; assign xs_wready[4] = s4_wready;
            assign xs_bid[4*4+:4] = s4_bid; assign xs_bresp[4*2+:2] = s4_bresp; assign xs_bvalid[4] = s4_bvalid; assign s4_bready = xs_bready[4];
            assign s4_arid = xs_arid[4*4+:4]; assign s4_araddr = xs_araddr[4*32+:32]; assign s4_arlen = xs_arlen[4*8+:8];
            assign s4_arsize = xs_arsize[4*3+:3]; assign s4_arburst = xs_arburst[4*2+:2];
            assign s4_arlock = xs_arlock[4*2+:2]; assign s4_arcache = xs_arcache[4*4+:4]; assign s4_arprot = xs_arprot[4*3+:3];
            assign s4_arvalid = xs_arvalid[4]; assign xs_arready[4] = s4_arready;
            assign xs_rid[4*4+:4] = s4_rid; assign xs_rdata[4*XDW+:32] = s4_rdata; assign xs_rresp[4*2+:2] = s4_rresp;
            assign xs_rlast[4] = s4_rlast; assign xs_rvalid[4] = s4_rvalid; assign s4_rready = xs_rready[4];
        end
    endgenerate

    // Industrial RAS Timeout Firewalls on APB (s1), Flash (s2), and DDR4 (s3)
    wire s1_timeout_irq, s2_timeout_irq, s3_timeout_irq;
    wire [15:0] s1_timeout_cnt, s2_timeout_cnt, s3_timeout_cnt;

    axi_timeout_guard #(.IDW(4), .AW(32), .DW(32), .TIMEOUT_CYCLES(4096)) u_s1_apb_guard (
        .clk(clk), .rst_n(rst_n), .timeout_clr(1'b0), .timeout_inhibit(1'b0),
        .s_awid(ds1_awid), .s_awaddr(ds1_awaddr), .s_awlen(ds1_awlen),
        .s_awsize(ds1_awsize), .s_awburst(ds1_awburst),
        .s_awvalid(ds1_awvalid), .s_awready(ds1_awready),
        .s_wdata(ds1_wdata), .s_wstrb(ds1_wstrb), .s_wlast(ds1_wlast),
        .s_wvalid(ds1_wvalid), .s_wready(ds1_wready),
        .s_bid(ds1_bid), .s_bresp(ds1_bresp),
        .s_bvalid(ds1_bvalid), .s_bready(ds1_bready),
        .s_arid(ds1_arid), .s_araddr(ds1_araddr), .s_arlen(ds1_arlen),
        .s_arsize(ds1_arsize), .s_arburst(ds1_arburst),
        .s_arvalid(ds1_arvalid), .s_arready(ds1_arready),
        .s_rid(ds1_rid), .s_rdata(ds1_rdata), .s_rresp(ds1_rresp),
        .s_rlast(ds1_rlast), .s_rvalid(ds1_rvalid), .s_rready(ds1_rready),
        .m_awid(s1_awid), .m_awaddr(s1_awaddr), .m_awlen(s1_awlen),
        .m_awsize(s1_awsize), .m_awburst(s1_awburst), .m_awvalid(s1_awvalid), .m_awready(s1_awready),
        .m_wdata(s1_wdata), .m_wstrb(s1_wstrb), .m_wlast(s1_wlast), .m_wvalid(s1_wvalid), .m_wready(s1_wready),
        .m_bid(s1_bid), .m_bresp(s1_bresp), .m_bvalid(s1_bvalid), .m_bready(s1_bready),
        .m_arid(s1_arid), .m_araddr(s1_araddr), .m_arlen(s1_arlen),
        .m_arsize(s1_arsize), .m_arburst(s1_arburst), .m_arvalid(s1_arvalid), .m_arready(s1_arready),
        .m_rid(s1_rid), .m_rdata(s1_rdata), .m_rresp(s1_rresp), .m_rlast(s1_rlast),
        .m_rvalid(s1_rvalid), .m_rready(s1_rready),
        .timeout_irq(s1_timeout_irq), .timeout_is_write(), .timeout_addr(), .timeout_count(s1_timeout_cnt)
    );

    axi_timeout_guard #(.IDW(4), .AW(32), .DW(32), .TIMEOUT_CYCLES(4096)) u_s2_flash_guard (
        .clk(clk), .rst_n(rst_n), .timeout_clr(1'b0), .timeout_inhibit(1'b0),
        .s_awid(ds2_awid), .s_awaddr(ds2_awaddr), .s_awlen(ds2_awlen),
        .s_awsize(ds2_awsize), .s_awburst(ds2_awburst),
        .s_awvalid(ds2_awvalid), .s_awready(ds2_awready),
        .s_wdata(ds2_wdata), .s_wstrb(ds2_wstrb), .s_wlast(ds2_wlast),
        .s_wvalid(ds2_wvalid), .s_wready(ds2_wready),
        .s_bid(ds2_bid), .s_bresp(ds2_bresp),
        .s_bvalid(ds2_bvalid), .s_bready(ds2_bready),
        .s_arid(ds2_arid), .s_araddr(ds2_araddr), .s_arlen(ds2_arlen),
        .s_arsize(ds2_arsize), .s_arburst(ds2_arburst),
        .s_arvalid(ds2_arvalid), .s_arready(ds2_arready),
        .s_rid(ds2_rid), .s_rdata(ds2_rdata), .s_rresp(ds2_rresp),
        .s_rlast(ds2_rlast), .s_rvalid(ds2_rvalid), .s_rready(ds2_rready),
        .m_awid(s2_awid), .m_awaddr(s2_awaddr), .m_awlen(s2_awlen),
        .m_awsize(s2_awsize), .m_awburst(s2_awburst), .m_awvalid(s2_awvalid), .m_awready(s2_awready),
        .m_wdata(s2_wdata), .m_wstrb(s2_wstrb), .m_wlast(s2_wlast), .m_wvalid(s2_wvalid), .m_wready(s2_wready),
        .m_bid(s2_bid), .m_bresp(s2_bresp), .m_bvalid(s2_bvalid), .m_bready(s2_bready),
        .m_arid(s2_arid), .m_araddr(s2_araddr), .m_arlen(s2_arlen),
        .m_arsize(s2_arsize), .m_arburst(s2_arburst), .m_arvalid(s2_arvalid), .m_arready(s2_arready),
        .m_rid(s2_rid), .m_rdata(s2_rdata), .m_rresp(s2_rresp), .m_rlast(s2_rlast),
        .m_rvalid(s2_rvalid), .m_rready(s2_rready),
        .timeout_irq(s2_timeout_irq), .timeout_is_write(), .timeout_addr(), .timeout_count(s2_timeout_cnt)
    );

    axi_timeout_guard #(.IDW(4), .AW(32), .DW(32), .TIMEOUT_CYCLES(4096)) u_s3_ddr_guard (
        .clk(clk), .rst_n(rst_n), .timeout_clr(1'b0), .timeout_inhibit(s3_timeout_inhibit),
        .s_awid(ds3_awid), .s_awaddr(ds3_awaddr), .s_awlen(ds3_awlen),
        .s_awsize(ds3_awsize), .s_awburst(ds3_awburst),
        .s_awvalid(ds3_awvalid), .s_awready(ds3_awready),
        .s_wdata(ds3_wdata), .s_wstrb(ds3_wstrb), .s_wlast(ds3_wlast),
        .s_wvalid(ds3_wvalid), .s_wready(ds3_wready),
        .s_bid(ds3_bid), .s_bresp(ds3_bresp),
        .s_bvalid(ds3_bvalid), .s_bready(ds3_bready),
        .s_arid(ds3_arid), .s_araddr(ds3_araddr), .s_arlen(ds3_arlen),
        .s_arsize(ds3_arsize), .s_arburst(ds3_arburst),
        .s_arvalid(ds3_arvalid), .s_arready(ds3_arready),
        .s_rid(ds3_rid), .s_rdata(ds3_rdata), .s_rresp(ds3_rresp),
        .s_rlast(ds3_rlast), .s_rvalid(ds3_rvalid), .s_rready(ds3_rready),
        .m_awid(s3_awid), .m_awaddr(s3_awaddr), .m_awlen(s3_awlen),
        .m_awsize(s3_awsize), .m_awburst(s3_awburst), .m_awvalid(s3_awvalid), .m_awready(s3_awready),
        .m_wdata(s3_wdata), .m_wstrb(s3_wstrb), .m_wlast(s3_wlast), .m_wvalid(s3_wvalid), .m_wready(s3_wready),
        .m_bid(s3_bid), .m_bresp(s3_bresp), .m_bvalid(s3_bvalid), .m_bready(s3_bready),
        .m_arid(s3_arid), .m_araddr(s3_araddr), .m_arlen(s3_arlen),
        .m_arsize(s3_arsize), .m_arburst(s3_arburst), .m_arvalid(s3_arvalid), .m_arready(s3_arready),
        .m_rid(s3_rid), .m_rdata(s3_rdata), .m_rresp(s3_rresp), .m_rlast(s3_rlast),
        .m_rvalid(s3_rvalid), .m_rready(s3_rready),
        .timeout_irq(s3_timeout_irq), .timeout_is_write(), .timeout_addr(), .timeout_count(s3_timeout_cnt)
    );

    assign fabric_timeout_irq = s1_timeout_irq | s2_timeout_irq | s3_timeout_irq;
    wire _unused_fabric_guards = &{1'b0, s1_timeout_cnt, s2_timeout_cnt, s3_timeout_cnt};

    axi_crossbar #(
        .N_M(NM), .N_S(NS), .N_OT(`SOC_XBAR_N_OT),
        .IDW(4), .AW(32), .DW(XDW), .QW(4),
        .SERIALIZE_W_PER_MASTER(ENABLE_SOC_W_SERIALIZE)
    ) u_xbar (
        .clk(clk), .rst_n(rst_n), .m_enable(xm_enable),
        .m_awid(xm_awid), .m_awaddr(xm_awaddr), .m_awlen(xm_awlen), .m_awsize(xm_awsize),
        .m_awburst(xm_awburst), .m_awlock(xm_awlock), .m_awcache(xm_awcache), .m_awprot(xm_awprot),
        .m_awqos(xm_awqos), .m_awvalid(xm_awvalid), .m_awready(xm_awready),
        .m_wdata(xm_wdata), .m_wstrb(xm_wstrb), .m_wlast(xm_wlast), .m_wvalid(xm_wvalid), .m_wready(xm_wready),
        .m_bid(xm_bid), .m_bresp(xm_bresp), .m_bvalid(xm_bvalid), .m_bready(xm_bready),
        .m_arid(xm_arid), .m_araddr(xm_araddr), .m_arlen(xm_arlen), .m_arsize(xm_arsize),
        .m_arburst(xm_arburst), .m_arlock(xm_arlock), .m_arcache(xm_arcache), .m_arprot(xm_arprot),
        .m_arqos(xm_arqos), .m_arvalid(xm_arvalid), .m_arready(xm_arready),
        .m_rid(xm_rid), .m_rdata(xm_rdata), .m_rresp(xm_rresp), .m_rlast(xm_rlast),
        .m_rvalid(xm_rvalid), .m_rready(xm_rready),
        .s_awid(xs_awid), .s_awaddr(xs_awaddr), .s_awlen(xs_awlen), .s_awsize(xs_awsize),
        .s_awburst(xs_awburst), .s_awlock(xs_awlock), .s_awcache(xs_awcache), .s_awprot(xs_awprot),
        .s_awvalid(xs_awvalid), .s_awready(xs_awready),
        .s_wdata(xs_wdata), .s_wstrb(xs_wstrb), .s_wlast(xs_wlast), .s_wvalid(xs_wvalid), .s_wready(xs_wready),
        .s_bid(xs_bid), .s_bresp(xs_bresp), .s_bvalid(xs_bvalid), .s_bready(xs_bready),
        .s_arid(xs_arid), .s_araddr(xs_araddr), .s_arlen(xs_arlen), .s_arsize(xs_arsize),
        .s_arburst(xs_arburst), .s_arlock(xs_arlock), .s_arcache(xs_arcache), .s_arprot(xs_arprot),
        .s_arvalid(xs_arvalid), .s_arready(xs_arready),
        .s_rid(xs_rid), .s_rdata(xs_rdata), .s_rresp(xs_rresp), .s_rlast(xs_rlast),
        .s_rvalid(xs_rvalid), .s_rready(xs_rready)
    );

endmodule
