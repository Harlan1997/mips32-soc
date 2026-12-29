// =============================================================================
// File Name: soc_memory_subsystem.v
// Design:    SoC memory subsystem integration
// =============================================================================

`include "soc_config.vh"

module soc_memory_subsystem #(
    parameter ENABLE_FLASH_IMAGE_MODEL = 1'b0,
    parameter SRAM_DEPTH_WORDS = 32768,
    parameter integer SPI_READ_TIMEOUT_CYCLES = 512,
    parameter ENABLE_SHARED_ARB = 1'b0,
    parameter ENABLE_QSPI_QUAD = 1'b0,
    parameter ENABLE_DDR4_STATUS = 1'b0,
    parameter ENABLE_DDR4_STATUS_FATAL = 1'b0,
    parameter DDR_ADDRESS_BASED_INDEX = 1'b0,
    parameter [31:0] DDR_BASE_ADDR = 32'h0800_0000,
    parameter DDR_FAST_MODE = 1'b0,
    parameter integer DDR_DEPTH_WORDS = 4194304,
    parameter integer S0_DATA_WIDTH = 32,
    parameter integer DDR_SPEED_BIN = 2400
) (
    input  wire        clk,
    input  wire        por_n,
    input  wire        rst_n,
    input  wire        mbist_mode,
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    input  wire        scan_mode,
    input  wire        scan_en,
`endif

    output wire        spi_sclk,
    output wire        spi_cs_n,
    output wire        spi_mosi,
    input  wire        spi_miso,
    input  wire [3:0]  qspi_io_i,
    output wire [3:0]  qspi_io_o,
    output wire [3:0]  qspi_io_oe,
    input  wire        spi_arb_grant,
    output wire        spi_req,

    output wire        qspi_timeout_sticky,
    output wire        qspi_controller_present,
    output wire        ddr4_controller_present,
    output wire        ddr4_init_done,
    output wire        ddr4_training_done,
    output wire        ddr4_fatal_error,
    output wire        ddr4_ecc_correctable_error,
    output wire        ddr4_ecc_uncorrectable_error,
    output wire [15:0] ddr4_error_code,
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    output wire        ddr4_ctrl_irq,
    output wire        ddr_ck_t,
    output wire        ddr_ck_c,
    output wire        ddr_cke,
    output wire        ddr_cs_n,
    output wire        ddr_act_n,
    output wire [16:0] ddr_addr,
    output wire [1:0]  ddr_ba,
    output wire [1:0]  ddr_bg,
    output wire        ddr_odt,
    output wire        ddr_reset_n,
    output wire        ddr_par,
    input  wire        ddr_alert_n,
    inout  wire [39:0] ddr_dq,
    inout  wire [4:0]  ddr_dqs_t,
    inout  wire [4:0]  ddr_dqs_c,
    inout  wire [4:0]  ddr_dm_n,
`elsif SOC_USE_DFI_DDR_SUBSYS
    output wire        ddr_ck_t,
    output wire        ddr_ck_c,
    output wire        ddr_cke,
    output wire        ddr_cs_n,
    output wire        ddr_act_n,
    output wire [16:0] ddr_addr,
    output wire [1:0]  ddr_ba,
    output wire        ddr_bg,
    output wire        ddr_odt,
    output wire        ddr_reset_n,
    inout  wire [15:0] ddr_dq,
    inout  wire [1:0]  ddr_dqs_t,
    inout  wire [1:0]  ddr_dqs_c,
    output wire [1:0]  ddr_dm_n,
`endif

    input  wire [3:0]  s0_awid,
    input  wire [31:0] s0_awaddr,
    input  wire [7:0]  s0_awlen,
    input  wire [2:0]  s0_awsize,
    input  wire [1:0]  s0_awburst,
    input  wire [1:0]  s0_awlock,
    input  wire [3:0]  s0_awcache,
    input  wire [2:0]  s0_awprot,
    input  wire        s0_awvalid,
    output wire        s0_awready,
    input  wire [S0_DATA_WIDTH-1:0]     s0_wdata,
    input  wire [(S0_DATA_WIDTH/8)-1:0] s0_wstrb,
    input  wire        s0_wlast,
    input  wire        s0_wvalid,
    output wire        s0_wready,
    output wire [3:0]  s0_bid,
    output wire [1:0]  s0_bresp,
    output wire        s0_bvalid,
    input  wire        s0_bready,
    input  wire [3:0]  s0_arid,
    input  wire [31:0] s0_araddr,
    input  wire [7:0]  s0_arlen,
    input  wire [2:0]  s0_arsize,
    input  wire [1:0]  s0_arburst,
    input  wire [1:0]  s0_arlock,
    input  wire [3:0]  s0_arcache,
    input  wire [2:0]  s0_arprot,
    input  wire        s0_arvalid,
    output wire        s0_arready,
    output wire [3:0]               s0_rid,
    output wire [S0_DATA_WIDTH-1:0] s0_rdata,
    output wire [1:0]  s0_rresp,
    output wire        s0_rlast,
    output wire        s0_rvalid,
    input  wire        s0_rready,

    input  wire [3:0]  s2_awid,
    input  wire [31:0] s2_awaddr,
    input  wire [7:0]  s2_awlen,
    input  wire [2:0]  s2_awsize,
    input  wire [1:0]  s2_awburst,
    input  wire [1:0]  s2_awlock,
    input  wire [3:0]  s2_awcache,
    input  wire [2:0]  s2_awprot,
    input  wire        s2_awvalid,
    output wire        s2_awready,
    input  wire [31:0] s2_wdata,
    input  wire [3:0]  s2_wstrb,
    input  wire        s2_wlast,
    input  wire        s2_wvalid,
    output wire        s2_wready,
    output wire [3:0]  s2_bid,
    output wire [1:0]  s2_bresp,
    output wire        s2_bvalid,
    input  wire        s2_bready,
    input  wire [3:0]  s2_arid,
    input  wire [31:0] s2_araddr,
    input  wire [7:0]  s2_arlen,
    input  wire [2:0]  s2_arsize,
    input  wire [1:0]  s2_arburst,
    input  wire [1:0]  s2_arlock,
    input  wire [3:0]  s2_arcache,
    input  wire [2:0]  s2_arprot,
    input  wire        s2_arvalid,
    output wire        s2_arready,
    output wire [3:0]  s2_rid,
    output wire [31:0] s2_rdata,
    output wire [1:0]  s2_rresp,
    output wire        s2_rlast,
    output wire        s2_rvalid,
    input  wire        s2_rready,

    input  wire [3:0]  s3_awid,
    input  wire [31:0] s3_awaddr,
    input  wire [7:0]  s3_awlen,
    input  wire [2:0]  s3_awsize,
    input  wire [1:0]  s3_awburst,
    input  wire [1:0]  s3_awlock,
    input  wire [3:0]  s3_awcache,
    input  wire [2:0]  s3_awprot,
    input  wire        s3_awvalid,
    output wire        s3_awready,
    input  wire [31:0] s3_wdata,
    input  wire [3:0]  s3_wstrb,
    input  wire        s3_wlast,
    input  wire        s3_wvalid,
    output wire        s3_wready,
    output wire [3:0]  s3_bid,
    output wire [1:0]  s3_bresp,
    output wire        s3_bvalid,
    input  wire        s3_bready,
    input  wire [3:0]  s3_arid,
    input  wire [31:0] s3_araddr,
    input  wire [7:0]  s3_arlen,
    input  wire [2:0]  s3_arsize,
    input  wire [1:0]  s3_arburst,
    input  wire [1:0]  s3_arlock,
    input  wire [3:0]  s3_arcache,
    input  wire [2:0]  s3_arprot,
    input  wire        s3_arvalid,
    output wire        s3_arready,
    output wire [3:0]  s3_rid,
    output wire [31:0] s3_rdata,
    output wire [1:0]  s3_rresp,
    output wire        s3_rlast,
    output wire        s3_rvalid,
    input  wire        s3_rready,

    input  wire [3:0]  s4_awid,
    input  wire [31:0] s4_awaddr,
    input  wire [7:0]  s4_awlen,
    input  wire [2:0]  s4_awsize,
    input  wire [1:0]  s4_awburst,
    input  wire [1:0]  s4_awlock,
    input  wire [3:0]  s4_awcache,
    input  wire [2:0]  s4_awprot,
    input  wire        s4_awvalid,
    output wire        s4_awready,
    input  wire [31:0] s4_wdata,
    input  wire [3:0]  s4_wstrb,
    input  wire        s4_wlast,
    input  wire        s4_wvalid,
    output wire        s4_wready,
    output wire [3:0]  s4_bid,
    output wire [1:0]  s4_bresp,
    output wire        s4_bvalid,
    input  wire        s4_bready,
    input  wire [3:0]  s4_arid,
    input  wire [31:0] s4_araddr,
    input  wire [7:0]  s4_arlen,
    input  wire [2:0]  s4_arsize,
    input  wire [1:0]  s4_arburst,
    input  wire [1:0]  s4_arlock,
    input  wire [3:0]  s4_arcache,
    input  wire [2:0]  s4_arprot,
    input  wire        s4_arvalid,
    output wire        s4_arready,
    output wire [3:0]  s4_rid,
    output wire [31:0] s4_rdata,
    output wire [1:0]  s4_rresp,
    output wire        s4_rlast,
    output wire        s4_rvalid,
    input  wire        s4_rready,
    input  wire [31:0] coh_snoop_addr,
    input  wire        coh_snoop_valid,
    input  wire        ddr4_cfg_psel,
    input  wire        ddr4_cfg_penable,
    input  wire        ddr4_cfg_pwrite,
    input  wire [7:0]  ddr4_cfg_paddr,
    input  wire [31:0] ddr4_cfg_pwdata,
    output wire [31:0] ddr4_cfg_prdata,
    output wire        ddr4_cfg_pready,
    output wire        ddr4_cfg_pslverr,
    output wire        ddr4_self_refresh_active
);

    // Keep legacy standalone subsystem instantiations functional when the
    // optional shared-pin contract is not enabled at the SoC top.
    wire effective_spi_grant = ENABLE_SHARED_ARB ? spi_arb_grant : 1'b1;

    localparam integer SRAM_EFF_WORDS = (S0_DATA_WIDTH == 64) ? (SRAM_DEPTH_WORDS / 2) : SRAM_DEPTH_WORDS;

`ifdef SOC_USE_L2_CACHE
    // ---- L2 cache in-line between fabric and axi_sram backing store ----
    wire [3:0]                  l2m_awid, l2m_arid, l2m_bid, l2m_rid;
    wire [31:0]                 l2m_awaddr, l2m_araddr;
    wire [S0_DATA_WIDTH-1:0]    l2m_wdata, l2m_rdata;
    wire [7:0]                  l2m_awlen, l2m_arlen;
    wire [2:0]                  l2m_awsize, l2m_arsize;
    wire [1:0]                  l2m_awburst, l2m_arburst, l2m_bresp, l2m_rresp;
    wire                        l2m_awvalid, l2m_awready, l2m_wvalid, l2m_wready, l2m_wlast;
    wire                        l2m_bvalid, l2m_bready, l2m_arvalid, l2m_arready;
    wire                        l2m_rvalid, l2m_rready, l2m_rlast;
    wire [(S0_DATA_WIDTH/8)-1:0] l2m_wstrb;

    l2_cache #(
        .SIZE_BYTES(131072), .LINE_BYTES(32), .WAYS(8),
        .ID_WIDTH(4), .ADDR_WIDTH(32), .DATA_WIDTH(S0_DATA_WIDTH)
    ) u_l2_cache (
        .clk(clk), .por_n(por_n), .rst_n(rst_n), .mbist_mode(mbist_mode),
        .s_awid(s0_awid), .s_awaddr(s0_awaddr), .s_awlen(s0_awlen),
        .s_awsize(s0_awsize), .s_awburst(s0_awburst), .s_awcache(s0_awcache),
        .s_awvalid(s0_awvalid), .s_awready(s0_awready),
        .s_wdata(s0_wdata), .s_wstrb(s0_wstrb), .s_wlast(s0_wlast),
        .s_wvalid(s0_wvalid), .s_wready(s0_wready),
        .s_bid(s0_bid), .s_bresp(s0_bresp), .s_bvalid(s0_bvalid), .s_bready(s0_bready),
        .s_arid(s0_arid), .s_araddr(s0_araddr), .s_arlen(s0_arlen),
        .s_arsize(s0_arsize), .s_arburst(s0_arburst), .s_arcache(s0_arcache),
        .s_arvalid(s0_arvalid), .s_arready(s0_arready),
        .s_rid(s0_rid), .s_rdata(s0_rdata), .s_rresp(s0_rresp),
        .s_rlast(s0_rlast), .s_rvalid(s0_rvalid), .s_rready(s0_rready),
        .m_awid(l2m_awid), .m_awaddr(l2m_awaddr), .m_awlen(l2m_awlen),
        .m_awsize(l2m_awsize), .m_awburst(l2m_awburst),
        .m_awvalid(l2m_awvalid), .m_awready(l2m_awready),
        .m_wdata(l2m_wdata), .m_wstrb(l2m_wstrb), .m_wlast(l2m_wlast),
        .m_wvalid(l2m_wvalid), .m_wready(l2m_wready),
        .m_bid(l2m_bid), .m_bresp(l2m_bresp), .m_bvalid(l2m_bvalid), .m_bready(l2m_bready),
        .m_arid(l2m_arid), .m_araddr(l2m_araddr), .m_arlen(l2m_arlen),
        .m_arsize(l2m_arsize), .m_arburst(l2m_arburst),
        .m_arvalid(l2m_arvalid), .m_arready(l2m_arready),
        .m_rid(l2m_rid), .m_rdata(l2m_rdata), .m_rresp(l2m_rresp),
        .m_rlast(l2m_rlast), .m_rvalid(l2m_rvalid), .m_rready(l2m_rready),
        .snoop_addr(coh_snoop_addr), .snoop_valid(coh_snoop_valid),
        .snoop_ack(), .snoop_hit()
    );

    axi_sram #(
        .MEM_DEPTH_WORDS (SRAM_EFF_WORDS),
        .INJECT_RESP_ERROR (`SOC_AXI_RESP_ERROR_INJECT_ENABLE != 0),
        .INJECT_RESP_ERROR_TWO (`SOC_AXI_RESP_ERROR_INJECT_TWO_ENABLE != 0),
        .INJECT_WRITE_RESP_ERROR (`SOC_HARDWARE_WALKER_AD_WRITE_ERROR_ENABLE != 0),
        .DATA_WIDTH (S0_DATA_WIDTH)
    ) u_axi_sram (
        .clk             (clk),
        .rst_n           (rst_n),
        .mbist_mode      (mbist_mode),
        .s_awid          (l2m_awid),
        .s_awaddr        (l2m_awaddr),
        .s_awlen         (l2m_awlen),
        .s_awsize        (l2m_awsize),
        .s_awburst       (l2m_awburst),
        .s_awvalid       (l2m_awvalid),
        .s_awready       (l2m_awready),
        .s_wdata         (l2m_wdata),
        .s_wstrb         (l2m_wstrb),
        .s_wlast         (l2m_wlast),
        .s_wvalid        (l2m_wvalid),
        .s_wready        (l2m_wready),
        .s_bid           (l2m_bid),
        .s_bresp         (l2m_bresp),
        .s_bvalid        (l2m_bvalid),
        .s_bready        (l2m_bready),
        .s_arid          (l2m_arid),
        .s_araddr        (l2m_araddr),
        .s_arlen         (l2m_arlen),
        .s_arsize        (l2m_arsize),
        .s_arburst       (l2m_arburst),
        .s_arvalid       (l2m_arvalid),
        .s_arready       (l2m_arready),
        .s_rid           (l2m_rid),
        .s_rdata         (l2m_rdata),
        .s_rresp         (l2m_rresp),
        .s_rlast         (l2m_rlast),
        .s_rvalid        (l2m_rvalid),
        .s_rready        (l2m_rready)
    );
`else
    axi_sram #(
        .MEM_DEPTH_WORDS (SRAM_EFF_WORDS),
        .INJECT_RESP_ERROR (`SOC_AXI_RESP_ERROR_INJECT_ENABLE != 0),
        .INJECT_RESP_ERROR_TWO (`SOC_AXI_RESP_ERROR_INJECT_TWO_ENABLE != 0),
        .INJECT_WRITE_RESP_ERROR (`SOC_HARDWARE_WALKER_AD_WRITE_ERROR_ENABLE != 0),
        .DATA_WIDTH (S0_DATA_WIDTH)
    ) u_axi_sram (
        .clk             (clk),
        .rst_n           (rst_n),
        .mbist_mode      (mbist_mode),

        .s_awid          (s0_awid),
        .s_awaddr        (s0_awaddr),
        .s_awlen         (s0_awlen),
        .s_awsize        (s0_awsize),
        .s_awburst       (s0_awburst),
        .s_awvalid       (s0_awvalid),
        .s_awready       (s0_awready),
        .s_wdata         (s0_wdata),
        .s_wstrb         (s0_wstrb),
        .s_wlast         (s0_wlast),
        .s_wvalid        (s0_wvalid),
        .s_wready        (s0_wready),
        .s_bid           (s0_bid),
        .s_bresp         (s0_bresp),
        .s_bvalid        (s0_bvalid),
        .s_bready        (s0_bready),
        .s_arid          (s0_arid),
        .s_araddr        (s0_araddr),
        .s_arlen         (s0_arlen),
        .s_arsize        (s0_arsize),
        .s_arburst       (s0_arburst),
        .s_arvalid       (s0_arvalid),
        .s_arready       (s0_arready),
        .s_rid           (s0_rid),
        .s_rdata         (s0_rdata),
        .s_rresp         (s0_rresp),
        .s_rlast         (s0_rlast),
        .s_rvalid        (s0_rvalid),
        .s_rready        (s0_rready)
    );
`endif

`ifndef SYNTHESIS
    // synopsys translate_off
    // VCS coverage off
    task preload_sram_hex;
        input [4095:0] hex_path;
        begin
            u_axi_sram.load_hex(hex_path);
        end
    endtask
    // VCS coverage on
    // synopsys translate_on
`endif

    // ---- DDR4 window:
    // Product/chip-top path (`SOC_USE_DFI_DDR_SUBSYS): pure synthesizable
    // ddr_subsys_wrapper (axi_ddr4_dfi_controller + ddr4_phy_wrapper blackbox)
    // exporting external DDR4 x16 pins.
    // Legacy simulation path (default): axi_ddr4_controller with backing store.
    wire ddr4_ctrl_present_i, ddr4_init_done_i, ddr4_training_done_i;
    wire ddr4_refresh_busy_i, ddr4_fatal_error_i;
    wire ddr4_ecc_correctable_error_i, ddr4_ecc_uncorrectable_error_i;
    wire [15:0] ddr4_error_code_i;
    wire ddr4_last_row_hit_i, ddr4_last_row_miss_i;
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    // ---- Commercial ASIC DDR4 IP Integration (`ddr4_subsys_top`, x32 + 8b ECC = x40) ----
`ifdef SOC_USE_L2_CACHE
    wire [3:0]  ddr_l2m_awid, ddr_l2m_arid, ddr_l2m_bid, ddr_l2m_rid;
    wire [31:0] ddr_l2m_awaddr, ddr_l2m_araddr, ddr_l2m_wdata, ddr_l2m_rdata;
    wire [7:0]  ddr_l2m_awlen, ddr_l2m_arlen;
    wire [2:0]  ddr_l2m_awsize, ddr_l2m_arsize;
    wire [1:0]  ddr_l2m_awburst, ddr_l2m_arburst, ddr_l2m_bresp, ddr_l2m_rresp;
    wire [3:0]  ddr_l2m_wstrb;
    wire        ddr_l2m_awvalid, ddr_l2m_awready, ddr_l2m_wvalid, ddr_l2m_wready, ddr_l2m_wlast;
    wire        ddr_l2m_bvalid, ddr_l2m_bready, ddr_l2m_arvalid, ddr_l2m_arready;
    wire        ddr_l2m_rvalid, ddr_l2m_rready, ddr_l2m_rlast;
    wire        ddr_coh_snoop_valid = coh_snoop_valid &&
                                      (coh_snoop_addr >= DDR_BASE_ADDR) &&
                                      (coh_snoop_addr < (DDR_BASE_ADDR + 32'h0800_0000));

    l2_cache #(
        .SIZE_BYTES (131072),
        .LINE_BYTES (32),
        .WAYS       (8),
        .ID_WIDTH   (4),
        .ADDR_WIDTH (32),
        .DATA_WIDTH (32)
    ) u_ddr_l2_cache (
        .clk         (clk),
        .por_n       (por_n),
        .rst_n       (rst_n),
        .mbist_mode  (mbist_mode),
        .s_awid      (s3_awid),
        .s_awaddr    (s3_awaddr),
        .s_awlen     (s3_awlen),
        .s_awsize    (s3_awsize),
        .s_awburst   (s3_awburst),
        .s_awcache   (s3_awcache),
        .s_awvalid   (s3_awvalid),
        .s_awready   (s3_awready),
        .s_wdata     (s3_wdata),
        .s_wstrb     (s3_wstrb),
        .s_wlast     (s3_wlast),
        .s_wvalid    (s3_wvalid),
        .s_wready    (s3_wready),
        .s_bid       (s3_bid),
        .s_bresp     (s3_bresp),
        .s_bvalid    (s3_bvalid),
        .s_bready    (s3_bready),
        .s_arid      (s3_arid),
        .s_araddr    (s3_araddr),
        .s_arlen     (s3_arlen),
        .s_arsize    (s3_arsize),
        .s_arburst   (s3_arburst),
        .s_arcache   (s3_arcache),
        .s_arvalid   (s3_arvalid),
        .s_arready   (s3_arready),
        .s_rid       (s3_rid),
        .s_rdata     (s3_rdata),
        .s_rresp     (s3_rresp),
        .s_rlast     (s3_rlast),
        .s_rvalid    (s3_rvalid),
        .s_rready    (s3_rready),
        .m_awid      (ddr_l2m_awid),
        .m_awaddr    (ddr_l2m_awaddr),
        .m_awlen     (ddr_l2m_awlen),
        .m_awsize    (ddr_l2m_awsize),
        .m_awburst   (ddr_l2m_awburst),
        .m_awvalid   (ddr_l2m_awvalid),
        .m_awready   (ddr_l2m_awready),
        .m_wdata     (ddr_l2m_wdata),
        .m_wstrb     (ddr_l2m_wstrb),
        .m_wlast     (ddr_l2m_wlast),
        .m_wvalid    (ddr_l2m_wvalid),
        .m_wready    (ddr_l2m_wready),
        .m_bid       (ddr_l2m_bid),
        .m_bresp     (ddr_l2m_bresp),
        .m_bvalid    (ddr_l2m_bvalid),
        .m_bready    (ddr_l2m_bready),
        .m_arid      (ddr_l2m_arid),
        .m_araddr    (ddr_l2m_araddr),
        .m_arlen     (ddr_l2m_arlen),
        .m_arsize    (ddr_l2m_arsize),
        .m_arburst   (ddr_l2m_arburst),
        .m_arvalid   (ddr_l2m_arvalid),
        .m_arready   (ddr_l2m_arready),
        .m_rid       (ddr_l2m_rid),
        .m_rdata     (ddr_l2m_rdata),
        .m_rresp     (ddr_l2m_rresp),
        .m_rlast     (ddr_l2m_rlast),
        .m_rvalid    (ddr_l2m_rvalid),
        .m_rready    (ddr_l2m_rready),
        .snoop_addr  (coh_snoop_addr),
        .snoop_valid (ddr_coh_snoop_valid),
        .snoop_ack   (),
        .snoop_hit   ()
    );
`else
    wire [3:0]  ddr_l2m_awid    = s3_awid;
    wire [31:0] ddr_l2m_awaddr  = s3_awaddr;
    wire [7:0]  ddr_l2m_awlen   = s3_awlen;
    wire [2:0]  ddr_l2m_awsize  = s3_awsize;
    wire [1:0]  ddr_l2m_awburst = s3_awburst;
    wire        ddr_l2m_awvalid = s3_awvalid;
    wire        ddr_l2m_awready;
    assign      s3_awready      = ddr_l2m_awready;
    wire [31:0] ddr_l2m_wdata   = s3_wdata;
    wire [3:0]  ddr_l2m_wstrb   = s3_wstrb;
    wire        ddr_l2m_wlast   = s3_wlast;
    wire        ddr_l2m_wvalid  = s3_wvalid;
    wire        ddr_l2m_wready;
    assign      s3_wready       = ddr_l2m_wready;
    wire [3:0]  ddr_l2m_bid;
    wire [1:0]  ddr_l2m_bresp;
    wire        ddr_l2m_bvalid;
    assign      s3_bid          = ddr_l2m_bid;
    assign      s3_bresp        = ddr_l2m_bresp;
    assign      s3_bvalid       = ddr_l2m_bvalid;
    wire        ddr_l2m_bready  = s3_bready;
    wire [3:0]  ddr_l2m_arid    = s3_arid;
    wire [31:0] ddr_l2m_araddr  = s3_araddr;
    wire [7:0]  ddr_l2m_arlen   = s3_arlen;
    wire [2:0]  ddr_l2m_arsize  = s3_arsize;
    wire [1:0]  ddr_l2m_arburst = s3_arburst;
    wire        ddr_l2m_arvalid = s3_arvalid;
    wire        ddr_l2m_arready;
    assign      s3_arready      = ddr_l2m_arready;
    wire [3:0]  ddr_l2m_rid;
    wire [31:0] ddr_l2m_rdata;
    wire [1:0]  ddr_l2m_rresp;
    wire        ddr_l2m_rlast;
    wire        ddr_l2m_rvalid;
    assign      s3_rid          = ddr_l2m_rid;
    assign      s3_rdata        = ddr_l2m_rdata;
    assign      s3_rresp        = ddr_l2m_rresp;
    assign      s3_rlast        = ddr_l2m_rlast;
    assign      s3_rvalid       = ddr_l2m_rvalid;
    wire        ddr_l2m_rready  = s3_rready;
`endif

    // Mask off SOC_DDR_BASE (0x0800_0000..0x0FFF_FFFF -> 128 MB 0-based byte offset 0x0000_0000..0x07FF_FFFF)
    wire [31:0] ddr4ip_axi_awaddr = {5'd0, ddr_l2m_awaddr[26:0]};
    wire [31:0] ddr4ip_axi_araddr = {5'd0, ddr_l2m_araddr[26:0]};

    // Map 8-bit SoC APB window (0x4000_6100..0x4000_61FF) to 12-bit IP CSR space:
    //   0x00..0x7F -> 0x000..0x07F (Controller CSRs: CTRL_ID..PERF_MISS)
    //   0x80..0xFF -> 0x200..0x27F (PHY CSRs: PHY_ID..PHY_VT_CFG)
    wire [11:0] cpu_ddr4ip_paddr = ddr4_cfg_paddr[7] ? {5'b00100, ddr4_cfg_paddr[6:0]}
                                                     : {5'b00000, ddr4_cfg_paddr[6:0]};

    // Synthesizable Boot Auto-Init & Non-Intrusive Status Poller APB3 Shim:
    // Programs speed-bin timings/MRs (DDR4-1600 for 200 MHz dfi_clk or MR6 fix
    // for DDR4-2400), enables critical CTRL_IRQ_EN (alert|fatal|dbe; SBE stays
    // status-only per spec), and writes CTRL_CFG (zqcs_en|fast_init|ecc_en|init_start)
    // after reset unless SOC_DDR4IP_MANUAL_INIT is defined. Then hands APB3 control
    // to ddr4_cfg_p* while polling CTRL_STATUS during idle bus intervals.
`ifdef SOC_DDR4IP_NO_FAST_INIT
    localparam DDR4IP_BOOT_FAST_INIT = 1'b0;
`elsif SYNTHESIS
    localparam DDR4IP_BOOT_FAST_INIT = (DDR_FAST_MODE != 1'b0);
`else
    localparam DDR4IP_BOOT_FAST_INIT = 1'b1;
`endif

    localparam [3:0] SHIM_INIT_LAST = (DDR_SPEED_BIN == 1600) ? 4'd13 : 4'd3;

    localparam [2:0] SHIM_INIT_SETUP  = 3'd0;
    localparam [2:0] SHIM_INIT_ACCESS = 3'd1;
    localparam [2:0] SHIM_IDLE        = 3'd2;
    localparam [2:0] SHIM_POLL_SETUP  = 3'd3;
    localparam [2:0] SHIM_POLL_ACCESS = 3'd4;

    reg [2:0]  shim_state;
    reg [3:0]  shim_step;
    reg [4:0]  shim_poll_timer;
    reg        cpu_need_setup;
    reg        ddr4ip_init_done_r;
    reg        ddr4ip_dfi_init_r;
    reg        ddr4ip_sr_active_r;
    reg        ddr4ip_ref_busy_r;
    reg        ddr4ip_fatal_err_r;

    wire [31:0] ddr4ip_prdata;
    wire        ddr4ip_pready;
    wire        ddr4ip_pslverr;
    wire        ddr4ip_irq;
    wire        ddr4ip_irq_ecc_corr;
    wire        ddr4ip_irq_ecc_uncorr;

    reg [11:0] shim_init_addr;
    reg [31:0] shim_init_wdata;
    always @(*) begin
        if (DDR_SPEED_BIN == 1600) begin
            // Verified DDR4-1600 (CL=12, CWL=9, 8Gb, 200 MHz dfi_clk / 800 MHz ddr_ck)
            case (shim_step)
                4'd0:    begin shim_init_addr = 12'h00C; shim_init_wdata = {8'd39,  8'd28,  8'd12, 8'd12}; end // TIMING0
                4'd1:    begin shim_init_addr = 12'h010; shim_init_wdata = {8'd4,   8'd20,  8'd5,  8'd4};  end // TIMING1
                4'd2:    begin shim_init_addr = 12'h014; shim_init_wdata = {8'd9,   8'd6,   8'd2,  8'd5};  end // TIMING2
                4'd3:    begin shim_init_addr = 12'h018; shim_init_wdata = {8'd9,   8'd12,  8'd12, 8'd6};  end // TIMING3
                4'd4:    begin shim_init_addr = 12'h01C; shim_init_wdata = {16'd1560, 16'd280};            end // TIMING4
                4'd5:    begin shim_init_addr = 12'h020; shim_init_wdata = {8'd4,   8'd5,   8'd24, 8'd8};  end // TIMING5
                4'd6:    begin shim_init_addr = 12'h024; shim_init_wdata = {8'd72,  8'd128, 16'd1024};     end // TIMING6
                4'd7:    begin shim_init_addr = 12'h028; shim_init_wdata = {4'd0, 4'd6, 4'd6, 4'd0, 8'd8, 8'd9}; end // DFI_TIM
                4'd8:    begin shim_init_addr = 12'h02C; shim_init_wdata = {16'h0101, 16'h0315};           end // MR01
                4'd9:    begin shim_init_addr = 12'h030; shim_init_wdata = {16'h0000, 16'h0200};           end // MR23
                4'd10:   begin shim_init_addr = 12'h034; shim_init_wdata = {16'h0401, 16'h0000};           end // MR45 (MR5: DM_ON + CA_PAR PL=4)
                4'd11:   begin shim_init_addr = 12'h038; shim_init_wdata = 32'h0000_0418;                  end // MR6 (tCCD_L=5)
                4'd12:   begin shim_init_addr = 12'h058; shim_init_wdata = 32'h0000_001C;                  end // IRQ_EN: alert|fatal|dbe
                default: begin shim_init_addr = 12'h004; shim_init_wdata = {19'd0, 1'b1, 4'd0, DDR4IP_BOOT_FAST_INIT, 5'd0, 1'b1, 1'b1}; end
            endcase
        end else begin
            // DDR4-2400 defaults + MR5 CA parity (PL=4) + corrected MR6 tCCD_L=6 (0x0818)
            case (shim_step)
                4'd0:    begin shim_init_addr = 12'h034; shim_init_wdata = {16'h0401, 16'h0000};           end // MR45 (MR5: DM_ON + CA_PAR PL=4)
                4'd1:    begin shim_init_addr = 12'h038; shim_init_wdata = 32'h0000_0818;                  end // MR6 (tCCD_L=6)
                4'd2:    begin shim_init_addr = 12'h058; shim_init_wdata = 32'h0000_001C;                  end // IRQ_EN: alert|fatal|dbe
                default: begin shim_init_addr = 12'h004; shim_init_wdata = {19'd0, 1'b1, 4'd0, DDR4IP_BOOT_FAST_INIT, 5'd0, 1'b1, 1'b1}; end
            endcase
        end
    end

    wire shim_owns_apb = (shim_state != SHIM_IDLE);
    wire shim_penable  = (shim_state == SHIM_INIT_ACCESS) ||
                         (shim_state == SHIM_POLL_ACCESS);
    wire shim_pwrite   = (shim_state == SHIM_INIT_SETUP)  ||
                         (shim_state == SHIM_INIT_ACCESS);
    wire [11:0] shim_paddr  = shim_pwrite ? shim_init_addr  : 12'h008;
    wire [31:0] shim_pwdata = shim_init_wdata;

    wire        ddr4ip_psel    = shim_owns_apb ? 1'b1         : ddr4_cfg_psel;
    wire        ddr4ip_penable = shim_owns_apb ? shim_penable : (ddr4_cfg_penable && !cpu_need_setup);
    wire        ddr4ip_pwrite  = shim_owns_apb ? shim_pwrite  : ddr4_cfg_pwrite;
    wire [11:0] ddr4ip_paddr   = shim_owns_apb ? shim_paddr   : cpu_ddr4ip_paddr;
    wire [31:0] ddr4ip_pwdata  = shim_owns_apb ? shim_pwdata  : ddr4_cfg_pwdata;

    assign ddr4_cfg_prdata  = ddr4ip_prdata;
    assign ddr4_cfg_pready  = (!shim_owns_apb) && (!cpu_need_setup) && ddr4ip_pready;
    assign ddr4_cfg_pslverr = (!shim_owns_apb) && (!cpu_need_setup) && ddr4ip_pslverr;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
`ifdef SOC_DDR4IP_MANUAL_INIT
            shim_state         <= SHIM_IDLE;
`else
            shim_state         <= SHIM_INIT_SETUP;
`endif
            shim_step          <= 4'd0;
            shim_poll_timer    <= 5'd0;
            cpu_need_setup     <= 1'b0;
            ddr4ip_init_done_r <= 1'b0;
            ddr4ip_dfi_init_r  <= 1'b0;
            ddr4ip_sr_active_r <= 1'b0;
            ddr4ip_ref_busy_r  <= 1'b0;
            ddr4ip_fatal_err_r <= 1'b0;
        end else begin
            if (shim_owns_apb && ddr4_cfg_psel) begin
                cpu_need_setup <= 1'b1;
            end else if (!shim_owns_apb && cpu_need_setup) begin
                cpu_need_setup <= 1'b0;
            end

            // Capture live CTRL_STATUS (0x008) on either background poll or CPU read
            if (ddr4ip_psel && ddr4ip_penable && !ddr4ip_pwrite &&
                ddr4ip_pready && (ddr4ip_paddr == 12'h008)) begin
                ddr4ip_init_done_r <= ddr4ip_prdata[0];
                ddr4ip_dfi_init_r  <= ddr4ip_prdata[1];
                ddr4ip_sr_active_r <= ddr4ip_prdata[2];
                ddr4ip_ref_busy_r  <= ddr4ip_prdata[4];
                ddr4ip_fatal_err_r <= ddr4ip_prdata[7];
            end

            case (shim_state)
                SHIM_INIT_SETUP: begin
                    shim_state <= SHIM_INIT_ACCESS;
                end
                SHIM_INIT_ACCESS: begin
                    if (ddr4ip_pready) begin
                        if (shim_step >= SHIM_INIT_LAST) begin
                            shim_step       <= 4'd0;
                            shim_poll_timer <= 5'd0;
                            shim_state      <= ddr4_cfg_psel ? SHIM_IDLE : SHIM_POLL_SETUP;
                        end else begin
                            shim_step  <= shim_step + 4'd1;
                            shim_state <= SHIM_INIT_SETUP;
                        end
                    end
                end
                SHIM_IDLE: begin
                    if (!ddr4_cfg_psel && !cpu_need_setup) begin
                        if (!ddr4ip_init_done_r || (shim_poll_timer == 5'h1F)) begin
                            shim_poll_timer <= 5'd0;
                            shim_state      <= SHIM_POLL_SETUP;
                        end else begin
                            shim_poll_timer <= shim_poll_timer + 5'd1;
                        end
                    end
                end
                SHIM_POLL_SETUP: begin
                    shim_state <= SHIM_POLL_ACCESS;
                end
                SHIM_POLL_ACCESS: begin
                    if (ddr4ip_pready) shim_state <= SHIM_IDLE;
                end
                default: begin
                    shim_state <= SHIM_IDLE;
                end
            endcase
        end
    end

    assign ddr4_ctrl_present_i            = 1'b1;
    assign ddr4_init_done_i               = ddr4ip_init_done_r;
    assign ddr4_training_done_i           = ddr4ip_init_done_r & ddr4ip_dfi_init_r;
    assign ddr4_refresh_busy_i            = ddr4ip_ref_busy_r;
    assign ddr4_fatal_error_i             = ENABLE_DDR4_STATUS_FATAL | ddr4ip_fatal_err_r;
    assign ddr4_ecc_correctable_error_i   = ddr4ip_irq_ecc_corr;
    assign ddr4_ecc_uncorrectable_error_i = ddr4ip_irq_ecc_uncorr;
    assign ddr4_error_code_i              = (ENABLE_DDR4_STATUS_FATAL | ddr4ip_fatal_err_r) ? 16'h0004 : 16'h0000;
    assign ddr4_last_row_hit_i            = 1'b0;
    assign ddr4_last_row_miss_i           = 1'b0;
    assign ddr4_self_refresh_active       = ddr4ip_sr_active_r | (~ddr4ip_init_done_r);
    assign ddr4_ctrl_irq                  = ddr4ip_irq;

    // External DDR4 x40 Pin Interface (32b DQ + 8b ECC = 40 DQ, 5 DQS pairs, 5 DM_n, BG[1:0], PAR, ALERT_n)
    ddr4_subsys_top #(
        .NUM_PORTS   (1),
        .AXI_ID_W    (4),
        .AXI_ADDR_W  (32),
        .AXI_DATA_W  (32),
        .DQ_WIDTH    (32),
        .ECC_ENABLE  (1),
        .NUM_RANKS   (1),
        .BG_WIDTH    (2),
        .BA_WIDTH    (2),
        .ROW_WIDTH   (16),
        .COL_WIDTH   (10),
        .CMD_Q_DEPTH (8)
    ) u_ddr4_subsys (
        .dfi_clk        (clk),
        .dfi_rst_n      (rst_n),
        .dft_scan_mode  (scan_mode),
        .dft_scan_en    (scan_en),
        .dft_rst_n      (rst_n),
        .psel           (ddr4ip_psel),
        .penable        (ddr4ip_penable),
        .pwrite         (ddr4ip_pwrite),
        .paddr          (ddr4ip_paddr),
        .pwdata         (ddr4ip_pwdata),
        .prdata         (ddr4ip_prdata),
        .pready         (ddr4ip_pready),
        .pslverr        (ddr4ip_pslverr),
        .irq            (ddr4ip_irq),
        .irq_ecc_corr   (ddr4ip_irq_ecc_corr),
        .irq_ecc_uncorr (ddr4ip_irq_ecc_uncorr),
        .s_axi_awid     (ddr_l2m_awid),
        .s_axi_awaddr   (ddr4ip_axi_awaddr),
        .s_axi_awlen    (ddr_l2m_awlen),
        .s_axi_awsize   (ddr_l2m_awsize),
        .s_axi_awburst  (ddr_l2m_awburst),
        .s_axi_awqos    (4'd4),
        .s_axi_awvalid  (ddr_l2m_awvalid),
        .s_axi_awready  (ddr_l2m_awready),
        .s_axi_wdata    (ddr_l2m_wdata),
        .s_axi_wstrb    (ddr_l2m_wstrb),
        .s_axi_wlast    (ddr_l2m_wlast),
        .s_axi_wvalid   (ddr_l2m_wvalid),
        .s_axi_wready   (ddr_l2m_wready),
        .s_axi_bid      (ddr_l2m_bid),
        .s_axi_bresp    (ddr_l2m_bresp),
        .s_axi_bvalid   (ddr_l2m_bvalid),
        .s_axi_bready   (ddr_l2m_bready),
        .s_axi_arid     (ddr_l2m_arid),
        .s_axi_araddr   (ddr4ip_axi_araddr),
        .s_axi_arlen    (ddr_l2m_arlen),
        .s_axi_arsize   (ddr_l2m_arsize),
        .s_axi_arburst  (ddr_l2m_arburst),
        .s_axi_arqos    (4'd4),
        .s_axi_arvalid  (ddr_l2m_arvalid),
        .s_axi_arready  (ddr_l2m_arready),
        .s_axi_rid      (ddr_l2m_rid),
        .s_axi_rdata    (ddr_l2m_rdata),
        .s_axi_rresp    (ddr_l2m_rresp),
        .s_axi_rlast    (ddr_l2m_rlast),
        .s_axi_rvalid   (ddr_l2m_rvalid),
        .s_axi_rready   (ddr_l2m_rready),
        .ddr_ck_t       (ddr_ck_t),
        .ddr_ck_c       (ddr_ck_c),
        .ddr_cke        (ddr_cke),
        .ddr_cs_n       (ddr_cs_n),
        .ddr_act_n      (ddr_act_n),
        .ddr_addr       (ddr_addr),
        .ddr_ba         (ddr_ba),
        .ddr_bg         (ddr_bg),
        .ddr_odt        (ddr_odt),
        .ddr_reset_n    (ddr_reset_n),
        .ddr_par        (ddr_par),
        .ddr_alert_n    (ddr_alert_n),
        .ddr_dm_n       (ddr_dm_n),
        .ddr_dq         (ddr_dq),
        .ddr_dqs_t      (ddr_dqs_t),
        .ddr_dqs_c      (ddr_dqs_c)
    );
`elsif SOC_USE_DFI_DDR_SUBSYS
    ddr_subsys_wrapper #(
        .INJECT_FATAL (ENABLE_DDR4_STATUS_FATAL),
        .FAST_MODE    (DDR_FAST_MODE)
    ) u_ddr_subsys (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .s_awid                  (s3_awid),
        .s_awaddr                (s3_awaddr),
        .s_awlen                 (s3_awlen),
        .s_awsize                (s3_awsize),
        .s_awburst               (s3_awburst),
        .s_awvalid               (s3_awvalid),
        .s_awready               (s3_awready),
        .s_wdata                 (s3_wdata),
        .s_wstrb                 (s3_wstrb),
        .s_wlast                 (s3_wlast),
        .s_wvalid                (s3_wvalid),
        .s_wready                (s3_wready),
        .s_bid                   (s3_bid),
        .s_bresp                 (s3_bresp),
        .s_bvalid                (s3_bvalid),
        .s_bready                (s3_bready),
        .s_arid                  (s3_arid),
        .s_araddr                (s3_araddr),
        .s_arlen                 (s3_arlen),
        .s_arsize                (s3_arsize),
        .s_arburst               (s3_arburst),
        .s_arvalid               (s3_arvalid),
        .s_arready               (s3_arready),
        .s_rid                   (s3_rid),
        .s_rdata                 (s3_rdata),
        .s_rresp                 (s3_rresp),
        .s_rlast                 (s3_rlast),
        .s_rvalid                (s3_rvalid),
        .s_rready                (s3_rready),
        .refresh_req             (1'b0),
        .controller_present      (ddr4_ctrl_present_i),
        .init_done               (ddr4_init_done_i),
        .training_done           (ddr4_training_done_i),
        .refresh_busy            (ddr4_refresh_busy_i),
        .fatal_error             (ddr4_fatal_error_i),
        .error_code              (ddr4_error_code_i),
        .last_row_hit            (ddr4_last_row_hit_i),
        .last_row_miss           (ddr4_last_row_miss_i),
        .ecc_correctable_error   (ddr4_ecc_correctable_error_i),
        .ecc_uncorrectable_error (ddr4_ecc_uncorrectable_error_i),
        .cfg_psel                (ddr4_cfg_psel),
        .cfg_penable             (ddr4_cfg_penable),
        .cfg_pwrite              (ddr4_cfg_pwrite),
        .cfg_paddr               (ddr4_cfg_paddr),
        .cfg_pwdata              (ddr4_cfg_pwdata),
        .cfg_prdata              (ddr4_cfg_prdata),
        .cfg_pready              (ddr4_cfg_pready),
        .cfg_pslverr             (ddr4_cfg_pslverr),
        .self_refresh_active     (ddr4_self_refresh_active),
        .ddr_ck_t                (ddr_ck_t),
        .ddr_ck_c                (ddr_ck_c),
        .ddr_cke                 (ddr_cke),
        .ddr_cs_n                (ddr_cs_n),
        .ddr_act_n               (ddr_act_n),
        .ddr_addr                (ddr_addr),
        .ddr_ba                  (ddr_ba),
        .ddr_bg                  (ddr_bg),
        .ddr_odt                 (ddr_odt),
        .ddr_reset_n             (ddr_reset_n),
        .ddr_dq                  (ddr_dq),
        .ddr_dqs_t               (ddr_dqs_t),
        .ddr_dqs_c               (ddr_dqs_c),
        .ddr_dm_n                (ddr_dm_n)
    );
`else
    assign ddr4_cfg_prdata          = 32'd0;
    assign ddr4_cfg_pready          = 1'b1;
    assign ddr4_cfg_pslverr         = 1'b0;
    assign ddr4_self_refresh_active = 1'b0;
    wire ddr4_phy_cmd_valid_i;
    wire [3:0] ddr4_phy_cmd_i;
    wire [31:0] ddr4_phy_addr_i, ddr4_phy_wdata_i;
    wire [3:0] ddr4_phy_wstrb_i;
    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(DDR_DEPTH_WORDS),
        .INJECT_FATAL(ENABLE_DDR4_STATUS_FATAL),
        .ENABLE_ECC(ENABLE_DDR4_STATUS),
        .FAST_MODE(DDR_FAST_MODE)
    ) u_axi_ddr4_controller (
        .clk             (clk),
        .rst_n           (rst_n),
        .s_awid          (s3_awid),
        .s_awaddr        (s3_awaddr),
        .s_awlen         (s3_awlen),
        .s_awsize        (s3_awsize),
        .s_awburst       (s3_awburst),
        .s_awvalid       (s3_awvalid),
        .s_awready       (s3_awready),
        .s_wdata         (s3_wdata),
        .s_wstrb         (s3_wstrb),
        .s_wlast         (s3_wlast),
        .s_wvalid        (s3_wvalid),
        .s_wready        (s3_wready),
        .s_bid           (s3_bid),
        .s_bresp         (s3_bresp),
        .s_bvalid        (s3_bvalid),
        .s_bready        (s3_bready),
        .s_arid          (s3_arid),
        .s_araddr        (s3_araddr),
        .s_arlen         (s3_arlen),
        .s_arsize        (s3_arsize),
        .s_arburst       (s3_arburst),
        .s_arvalid       (s3_arvalid),
        .s_arready       (s3_arready),
        .s_rid           (s3_rid),
        .s_rdata         (s3_rdata),
        .s_rresp         (s3_rresp),
        .s_rlast         (s3_rlast),
        .s_rvalid        (s3_rvalid),
        .s_rready        (s3_rready),
        .refresh_req     (1'b0),
        .controller_present(ddr4_ctrl_present_i),
        .init_done       (ddr4_init_done_i),
        .training_done   (ddr4_training_done_i),
        .refresh_busy    (ddr4_refresh_busy_i),
        .fatal_error     (ddr4_fatal_error_i),
        .ecc_correctable_error(ddr4_ecc_correctable_error_i),
        .ecc_uncorrectable_error(ddr4_ecc_uncorrectable_error_i),
        .error_code      (ddr4_error_code_i),
        .phy_cmd_valid   (ddr4_phy_cmd_valid_i),
        .phy_cmd         (ddr4_phy_cmd_i),
        .phy_addr        (ddr4_phy_addr_i),
        .phy_wdata       (ddr4_phy_wdata_i),
        .phy_wstrb       (ddr4_phy_wstrb_i),
        .last_row_hit    (ddr4_last_row_hit_i),
        .last_row_miss   (ddr4_last_row_miss_i)
    );
`endif

    generate
        if (ENABLE_DDR4_STATUS) begin : g_ddr4_status_phy
            assign ddr4_controller_present = ddr4_ctrl_present_i;
            assign ddr4_init_done = ddr4_init_done_i;
            assign ddr4_training_done = ddr4_training_done_i;
            assign ddr4_fatal_error = ddr4_fatal_error_i;
            assign ddr4_ecc_correctable_error = ddr4_ecc_correctable_error_i;
            assign ddr4_ecc_uncorrectable_error = ddr4_ecc_uncorrectable_error_i;
            assign ddr4_error_code = ddr4_error_code_i;
        end else begin : g_no_ddr4_status_phy
            assign ddr4_controller_present = 1'b0;
            assign ddr4_init_done = 1'b0;
            assign ddr4_training_done = 1'b0;
            assign ddr4_fatal_error = 1'b0;
            assign ddr4_ecc_correctable_error = 1'b0;
            assign ddr4_ecc_uncorrectable_error = 1'b0;
            assign ddr4_error_code = 16'd0;
        end
    endgenerate

`ifndef SOC_USE_DFI_DDR_SUBSYS
`ifndef SOC_USE_COMMERCIAL_DDR4_IP
    // synopsys translate_off
    task preload_ddr_hex;
        input [4095:0] hex_path;
        begin
            u_axi_ddr4_controller.load_hex(hex_path);
        end
    endtask
    // synopsys translate_on
`endif
`endif

    // Keep the shared-pin ownership request asserted from AXI acceptance
    // through completion. The controller's CS can remain inactive for one
    // cycle while the timeout guard hands the request downstream, so CS alone
    // is not sufficient to describe an in-flight memory transaction.
    wire spi_transaction_active;

    generate
`ifndef SYNTHESIS
    if (ENABLE_FLASH_IMAGE_MODEL) begin : g_flash_image_model
        wire flash_model_arready;
        assign qspi_timeout_sticky     = 1'b0;
        assign qspi_controller_present = 1'b0;
        assign qspi_io_o                = 4'h0;
        assign qspi_io_oe               = 4'h0;
        assign s2_arready              = effective_spi_grant && flash_model_arready;
        assign spi_transaction_active  = !flash_model_arready;
        axi_flash_image_model u_axi_flash_image_model (
            .clk             (clk),
            .rst_n           (rst_n),

            .s_awid          (s2_awid),
            .s_awaddr        (s2_awaddr),
            .s_awlen         (s2_awlen),
            .s_awsize        (s2_awsize),
            .s_awburst       (s2_awburst),
            .s_awlock        (s2_awlock),
            .s_awcache       (s2_awcache),
            .s_awprot        (s2_awprot),
            .s_awvalid       (s2_awvalid),
            .s_awready       (s2_awready),
            .s_wdata         (s2_wdata),
            .s_wstrb         (s2_wstrb),
            .s_wlast         (s2_wlast),
            .s_wvalid        (s2_wvalid),
            .s_wready        (s2_wready),
            .s_bid           (s2_bid),
            .s_bresp         (s2_bresp),
            .s_bvalid        (s2_bvalid),
            .s_bready        (s2_bready),

            .s_arid          (s2_arid),
            .s_araddr        (s2_araddr),
            .s_arlen         (s2_arlen),
            .s_arsize        (s2_arsize),
            .s_arburst       (s2_arburst),
            .s_arlock        (s2_arlock),
            .s_arcache       (s2_arcache),
            .s_arprot        (s2_arprot),
            .s_arvalid       (s2_arvalid && effective_spi_grant),
            .s_arready       (flash_model_arready),
            .s_rid           (s2_rid),
            .s_rdata         (s2_rdata),
            .s_rresp         (s2_rresp),
            .s_rlast         (s2_rlast),
            .s_rvalid        (s2_rvalid),
            .s_rready        (s2_rready),

            .spi_sclk        (spi_sclk),
            .spi_cs_n        (spi_cs_n),
            .spi_mosi        (spi_mosi),
            .spi_miso        (spi_miso)
        );
    end else
`endif
    if (ENABLE_QSPI_QUAD) begin : g_quad_xip_controller
        wire [3:0]  flash_arid;
        wire [31:0] flash_araddr;
        wire [7:0]  flash_arlen;
        wire [2:0]  flash_arsize;
        wire [1:0]  flash_arburst;
        wire [1:0]  flash_arlock;
        wire [3:0]  flash_arcache;
        wire [2:0]  flash_arprot;
        wire        flash_arvalid;
        wire        flash_arready;
        wire        flash_guard_arready;
        wire [3:0]  flash_rid;
        wire [31:0] flash_rdata;
        wire [1:0]  flash_rresp;
        wire        flash_rlast;
        wire        flash_rvalid;
        wire        flash_rready;
        wire        flash_timeout_sticky;
        wire [3:0]  quad_io_o;
        wire [3:0]  quad_io_oe;
        tri  [3:0]  quad_io;

        // Preserve the AXI-side timeout/error ABI while replacing only the
        // pin-level controller with the vendor-neutral quad bridge.
        assign qspi_timeout_sticky     = flash_timeout_sticky;
        assign qspi_controller_present = 1'b1;
        assign qspi_io_o                = quad_io_o;
        assign qspi_io_oe               = quad_io_oe;
        assign quad_io                  = qspi_io_i;

        axi_read_timeout_guard #(
            .TIMEOUT_CYCLES (SPI_READ_TIMEOUT_CYCLES)
        ) u_axi_read_timeout_guard_quad (
            .clk             (clk),
            .rst_n           (rst_n),
            .s_arid          (s2_arid),
            .s_araddr        (s2_araddr),
            .s_arlen         (s2_arlen),
            .s_arsize        (s2_arsize),
            .s_arburst       (s2_arburst),
            .s_arlock        (s2_arlock),
            .s_arcache       (s2_arcache),
            .s_arprot        (s2_arprot),
            .s_arvalid       (s2_arvalid && effective_spi_grant),
            .s_arready       (flash_guard_arready),
            .s_rid           (s2_rid),
            .s_rdata         (s2_rdata),
            .s_rresp         (s2_rresp),
            .s_rlast         (s2_rlast),
            .s_rvalid        (s2_rvalid),
            .s_rready        (s2_rready),
            .m_arid          (flash_arid),
            .m_araddr        (flash_araddr),
            .m_arlen         (flash_arlen),
            .m_arsize        (flash_arsize),
            .m_arburst       (flash_arburst),
            .m_arlock        (flash_arlock),
            .m_arcache       (flash_arcache),
            .m_arprot        (flash_arprot),
            .m_arvalid       (flash_arvalid),
            .m_arready       (flash_arready),
            .m_rid           (flash_rid),
            .m_rdata         (flash_rdata),
            .m_rresp         (flash_rresp),
            .m_rlast         (flash_rlast),
            .m_rvalid        (flash_rvalid),
            .m_rready        (flash_rready),
            .timeout_sticky  (flash_timeout_sticky)
        );

        assign s2_arready = effective_spi_grant && flash_guard_arready;
        assign spi_transaction_active = !flash_guard_arready;

        qspi_axi_xip #(
            .COMMAND_TIMEOUT_CYCLES (SPI_READ_TIMEOUT_CYCLES),
            .ENABLE_QUAD_IO         (1'b1),
            .ENDIAN_SWAP            (1'b1)
        ) u_qspi_axi_xip (
            .clk             (clk),
            .rst_n           (rst_n),
            .s_arid          (flash_arid),
            .s_araddr        (flash_araddr),
            .s_arlen         (flash_arlen),
            .s_arsize        (flash_arsize),
            .s_arburst       (flash_arburst),
            .s_arlock        (flash_arlock),
            .s_arcache       (flash_arcache),
            .s_arprot        (flash_arprot),
            .s_arvalid       (flash_arvalid),
            .s_arready       (flash_arready),
            .s_rid           (flash_rid),
            .s_rdata         (flash_rdata),
            .s_rresp         (flash_rresp),
            .s_rlast         (flash_rlast),
            .s_rvalid        (flash_rvalid),
            .s_rready        (flash_rready),
            .s_awid          (s2_awid),
            .s_awaddr        (s2_awaddr),
            .s_awlen         (s2_awlen),
            .s_awsize        (s2_awsize),
            .s_awburst       (s2_awburst),
            .s_awlock        (s2_awlock),
            .s_awcache       (s2_awcache),
            .s_awprot        (s2_awprot),
            .s_awvalid       (s2_awvalid),
            .s_awready       (s2_awready),
            .s_wdata         (s2_wdata),
            .s_wstrb         (s2_wstrb),
            .s_wlast         (s2_wlast),
            .s_wvalid        (s2_wvalid),
            .s_wready        (s2_wready),
            .s_bid           (s2_bid),
            .s_bresp         (s2_bresp),
            .s_bvalid        (s2_bvalid),
            .s_bready        (s2_bready),
            .spi_sclk        (spi_sclk),
            .spi_cs_n        (spi_cs_n),
            .spi_mosi        (spi_mosi),
            .spi_miso        (spi_miso),
            .qspi_io_o       (quad_io_o),
            .qspi_io_oe      (quad_io_oe),
            .qspi_io         (quad_io),
            .active          ()
        );
    end else begin : g_spi_flash_controller
        assign qspi_io_o  = 4'h0;
        assign qspi_io_oe = 4'h0;
        wire [3:0]  flash_arid;
        wire [31:0] flash_araddr;
        wire [7:0]  flash_arlen;
        wire [2:0]  flash_arsize;
        wire [1:0]  flash_arburst;
        wire [1:0]  flash_arlock;
        wire [3:0]  flash_arcache;
        wire [2:0]  flash_arprot;
        wire        flash_arvalid;
        wire        flash_arready;
        wire        flash_guard_arready;
        wire [3:0]  flash_rid;
        wire [31:0] flash_rdata;
        wire [1:0]  flash_rresp;
        wire        flash_rlast;
        wire        flash_rvalid;
        wire        flash_rready;
        wire        flash_timeout_sticky;

        assign qspi_timeout_sticky     = flash_timeout_sticky;
        assign qspi_controller_present = 1'b1;

        // The pin-level controller has no flash-ready signal. Bound AXI-side
        // acceptance and response latency here so a wedged controller cannot
        // hold the CPU indefinitely.
        axi_read_timeout_guard #(
            .TIMEOUT_CYCLES (SPI_READ_TIMEOUT_CYCLES)
        ) u_axi_read_timeout_guard (
            .clk             (clk),
            .rst_n           (rst_n),
            .s_arid          (s2_arid),
            .s_araddr        (s2_araddr),
            .s_arlen         (s2_arlen),
            .s_arsize        (s2_arsize),
            .s_arburst       (s2_arburst),
            .s_arlock        (s2_arlock),
            .s_arcache       (s2_arcache),
            .s_arprot        (s2_arprot),
            .s_arvalid       (s2_arvalid && effective_spi_grant),
            .s_arready       (flash_guard_arready),
            .s_rid           (s2_rid),
            .s_rdata         (s2_rdata),
            .s_rresp         (s2_rresp),
            .s_rlast         (s2_rlast),
            .s_rvalid        (s2_rvalid),
            .s_rready        (s2_rready),
            .m_arid          (flash_arid),
            .m_araddr        (flash_araddr),
            .m_arlen         (flash_arlen),
            .m_arsize        (flash_arsize),
            .m_arburst       (flash_arburst),
            .m_arlock        (flash_arlock),
            .m_arcache       (flash_arcache),
            .m_arprot        (flash_arprot),
            .m_arvalid       (flash_arvalid),
            .m_arready       (flash_arready),
            .m_rid           (flash_rid),
            .m_rdata         (flash_rdata),
            .m_rresp         (flash_rresp),
            .m_rlast         (flash_rlast),
            .m_rvalid        (flash_rvalid),
            .m_rready        (flash_rready),
            .timeout_sticky  (flash_timeout_sticky)
        );

        assign s2_arready = effective_spi_grant && flash_guard_arready;
        assign spi_transaction_active = !flash_guard_arready;

        axi_spi_flash u_axi_spi_flash (
            .clk             (clk),
            .rst_n           (rst_n),

            .s_awid          (s2_awid),
            .s_awaddr        (s2_awaddr),
            .s_awlen         (s2_awlen),
            .s_awsize        (s2_awsize),
            .s_awburst       (s2_awburst),
            .s_awlock        (s2_awlock),
            .s_awcache       (s2_awcache),
            .s_awprot        (s2_awprot),
            .s_awvalid       (s2_awvalid),
            .s_awready       (s2_awready),
            .s_wdata         (s2_wdata),
            .s_wstrb         (s2_wstrb),
            .s_wlast         (s2_wlast),
            .s_wvalid        (s2_wvalid),
            .s_wready        (s2_wready),
            .s_bid           (s2_bid),
            .s_bresp         (s2_bresp),
            .s_bvalid        (s2_bvalid),
            .s_bready        (s2_bready),

            .s_arid          (flash_arid),
            .s_araddr        (flash_araddr),
            .s_arlen         (flash_arlen),
            .s_arsize        (flash_arsize),
            .s_arburst       (flash_arburst),
            .s_arlock        (flash_arlock),
            .s_arcache       (flash_arcache),
            .s_arprot        (flash_arprot),
            .s_arvalid       (flash_arvalid),
            .s_arready       (flash_arready),
            .s_rid           (flash_rid),
            .s_rdata         (flash_rdata),
            .s_rresp         (flash_rresp),
            .s_rlast         (flash_rlast),
            .s_rvalid        (flash_rvalid),
            .s_rready        (flash_rready),

            .spi_sclk        (spi_sclk),
            .spi_cs_n        (spi_cs_n),
            .spi_mosi        (spi_mosi),
            .spi_miso        (spi_miso)
        );
    end
    endgenerate

    // The request remains asserted while an AXI flash read is waiting for a
    // grant, while the guard/controller owns an in-flight transaction, or
    // while the physical controller owns the pins. This lets the shared
    // arbiter prevent a command trigger from colliding with XIP.
    assign spi_req = ENABLE_SHARED_ARB &&
                     (s2_arvalid || spi_transaction_active || !spi_cs_n);

    // ---- Product Boot ROM (S4) ----
    // This is a distinct read-only slave so reset fetches cannot alias the
    // writable SRAM/L2 path. ROM_INIT_FILE and +BOOT_ROM_HEX are simulation
    // hooks; the production image is supplied by the mask-ROM flow.
    axi_boot_rom u_axi_boot_rom (
        .clk             (clk),
        .rst_n           (rst_n),
        .s_awid          (s4_awid),
        .s_awaddr        (s4_awaddr),
        .s_awlen         (s4_awlen),
        .s_awsize        (s4_awsize),
        .s_awburst       (s4_awburst),
        .s_awlock        (s4_awlock),
        .s_awcache       (s4_awcache),
        .s_awprot        (s4_awprot),
        .s_awvalid       (s4_awvalid),
        .s_awready       (s4_awready),
        .s_wdata         (s4_wdata),
        .s_wstrb         (s4_wstrb),
        .s_wlast         (s4_wlast),
        .s_wvalid        (s4_wvalid),
        .s_wready        (s4_wready),
        .s_bid           (s4_bid),
        .s_bresp         (s4_bresp),
        .s_bvalid        (s4_bvalid),
        .s_bready        (s4_bready),
        .s_arid          (s4_arid),
        .s_araddr        (s4_araddr),
        .s_arlen         (s4_arlen),
        .s_arsize        (s4_arsize),
        .s_arburst       (s4_arburst),
        .s_arlock        (s4_arlock),
        .s_arcache       (s4_arcache),
        .s_arprot        (s4_arprot),
        .s_arvalid       (s4_arvalid),
        .s_arready       (s4_arready),
        .s_rid           (s4_rid),
        .s_rdata         (s4_rdata),
        .s_rresp         (s4_rresp),
        .s_rlast         (s4_rlast),
        .s_rvalid        (s4_rvalid),
        .s_rready        (s4_rready)
    );

endmodule
