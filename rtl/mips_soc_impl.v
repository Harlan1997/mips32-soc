// =============================================================================
// File Name: mips_soc_impl.v
// Design:    MIPS32 SoC integrated implementation
// Author:    Antigravity
// =============================================================================

`include "soc_config.vh"

module mips_soc_impl #(
    parameter ENABLE_EXT_AXI_MASTER = 1'b0,
    parameter ENABLE_DUAL_CORE = 1'b0,
    parameter ENABLE_APB_FAULT_INJECTOR = 1'b0,
    parameter ENABLE_FLASH_IMAGE_MODEL = 1'b0,
    parameter ENABLE_UART_PINS = 1'b0,
    parameter integer SPI_READ_TIMEOUT_CYCLES = 512,
    parameter ENABLE_QSPI_QUAD = 1'b0,
    parameter ENABLE_DDR4_STATUS = 1'b0,
    parameter ENABLE_DDR4_STATUS_FATAL = 1'b0,
    parameter ENABLE_VEIC = 1'b0,
    parameter ENABLE_HARDWARE_WALKER = 1'b0,
    parameter [31:0] HARDWARE_WALKER_PTBR = 32'd0,
`ifdef SOC_GATEWAY_PERIPHS_ENABLE
    parameter ENABLE_GATEWAY_PERIPHS = 1'b1,
`else
    parameter ENABLE_GATEWAY_PERIPHS = 1'b0,
`endif
    parameter SPLIT_PAD_IF = 1'b0,
    parameter integer DDR_SPEED_BIN = 2400
) (
    input  wire clk,
    input  wire por_n,
    input  wire rst_n,
    input  wire scan_mode,
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    input  wire scan_en,
`endif
    input  wire mbist_mode,
    output wire wdt_reset_out,

    // External GPIO Pins (legacy inout when SPLIT_PAD_IF==0, split when SPLIT_PAD_IF==1)
    inout  wire [31:0] gpio_pins,
    input  wire [31:0] gpio_in,
    output wire [31:0] gpio_out,
    output wire [31:0] gpio_oe,

    // Product UART/modem pins. Legacy/UVM configurations leave these disabled.
    input  wire        uart_rx,
    output wire        uart_tx,
    input  wire        uart_cts_n,
    output wire        uart_rts_n,
    input  wire        uart_dsr_n,
    output wire        uart_dtr_n,
    input  wire        uart_dcd_n,
    input  wire        uart_ri_n,

    // SPI Flash Interface
    output wire        spi_sclk,
    output wire        spi_cs_n,
    output wire        spi_mosi,
    input  wire        spi_miso,
    inout  wire [3:0]  qspi_io,
    input  wire [3:0]  qspi_io_in,
    output wire [3:0]  qspi_io_out,
    output wire [3:0]  qspi_io_oen_p,

    // JTAG Interface
    input  wire        tck,
    input  wire        trst_n,
    input  wire        tms,
    input  wire        tdi,
    output wire        tdo,

`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    // External DDR4 x40 Chip Pins (Commercial ASIC DDR4 IP + ECC + PAR + ALERT_n)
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
    // External DDR4 x16 Chip Pins (product DFI subsystem path)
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

    // External UVM AXI Master for Stress Testing
    input  wire [3:0]  ext_awid,
    input  wire [31:0] ext_awaddr,
    input  wire [7:0]  ext_awlen,
    input  wire [2:0]  ext_awsize,
    input  wire [1:0]  ext_awburst,
    input  wire [1:0]  ext_awlock,
    input  wire [3:0]  ext_awcache,
    input  wire [2:0]  ext_awprot,
    input  wire        ext_awvalid,
    output wire        ext_awready,
    input  wire [31:0] ext_wdata,
    input  wire [3:0]  ext_wstrb,
    input  wire        ext_wlast,
    input  wire        ext_wvalid,
    output wire        ext_wready,
    output wire [3:0]  ext_bid,
    output wire [1:0]  ext_bresp,
    output wire        ext_bvalid,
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
    output wire        ext_arready,
    output wire [3:0]  ext_rid,
    output wire [31:0] ext_rdata,
    output wire [1:0]  ext_rresp,
    output wire        ext_rlast,
    output wire        ext_rvalid,
    input  wire        ext_rready,

    // v2.0 Gateway External Peripheral Pins (I2C open-drain, MDIO, 50 MHz RMII)
    input  wire        i2c_scl_i,
    output wire        i2c_scl_o,
    output wire        i2c_scl_oen,
    input  wire        i2c_sda_i,
    output wire        i2c_sda_o,
    output wire        i2c_sda_oen,
    output wire        eth_mdc,
    output wire        eth_mdio_o,
    output wire        eth_mdio_oen,
    input  wire        eth_mdio_i,
    input  wire        rmii_ref_clk,
    output wire        rmii_txen,
    output wire [1:0]  rmii_txd,
    input  wire        rmii_crs_dv,
    input  wire [1:0]  rmii_rxd
);

    // The fabric external-master slot is used by core 1 in dual-core mode.
    // In the default mode it remains the original externally supplied AXI slot.
    wire [3:0]  fx_awid, fx_awcache;
    wire [31:0] fx_awaddr, fx_wdata;
    wire [7:0]  fx_awlen;
    wire [2:0]  fx_awsize, fx_awprot;
    wire [1:0]  fx_awburst, fx_awlock;
    wire        fx_awvalid, fx_awready, fx_wlast, fx_wvalid, fx_wready;
    wire [3:0]  fx_wstrb, fx_bid, fx_arid, fx_rid, fx_arcache;
    wire [1:0]  fx_bresp, fx_arburst, fx_arlock, fx_rresp;
    wire [31:0] fx_araddr, fx_rdata;
    wire [7:0]  fx_arlen;
    wire [2:0]  fx_arsize, fx_arprot;
    wire        fx_bvalid, fx_bready, fx_arvalid, fx_arready;
    wire        fx_rlast, fx_rvalid, fx_rready;

    // =========================================================================
    // I-Cache AXI4 Master Interface (M0)
    // =========================================================================
    wire [3:0]  m0_awid;
    wire [31:0] m0_awaddr;
    wire [7:0]  m0_awlen;
    wire [2:0]  m0_awsize;
    wire [1:0]  m0_awburst;
    wire [1:0]  m0_awlock;
    wire [3:0]  m0_awcache;
    wire [2:0]  m0_awprot;
    wire        m0_awvalid;
    wire        m0_awready;
    wire [31:0] m0_wdata;
    wire [3:0]  m0_wstrb;
    wire        m0_wlast;
    wire        m0_wvalid;
    wire        m0_wready;
    wire [3:0]  m0_bid;
    wire [1:0]  m0_bresp;
    wire        m0_bvalid;
    wire        m0_bready;
    wire [3:0]  m0_arid;
    wire [31:0] m0_araddr;
    wire [7:0]  m0_arlen;
    wire [2:0]  m0_arsize;
    wire [1:0]  m0_arburst;
    wire [1:0]  m0_arlock;
    wire [3:0]  m0_arcache;
    wire [2:0]  m0_arprot;
    wire        m0_arvalid;
    wire        m0_arready;
    wire [3:0]  m0_rid;
    wire [31:0] m0_rdata;
    wire [1:0]  m0_rresp;
    wire        m0_rlast;
    wire        m0_rvalid;
    wire        m0_rready;

    wire [31:0] perf_cycle_count;
    wire [31:0] perf_retire_count;
    wire [31:0] perf_icache_miss_count;
    wire [31:0] perf_dcache_miss_count;
    wire [31:0] perf_branch_mispredict_count;
    wire [31:0] perf_mdu_stall_count;

    // =========================================================================
    // D-Cache AXI4 Master Interface (M1)
    // =========================================================================
    // =========================================================================
    // Main-Memory AXI4 Backbone Width (v3.2.0: 64-bit opt-in via SOC_AXI64_ENABLE)
    // =========================================================================
`ifdef SOC_AXI64_ENABLE
    localparam integer SOC_MAIN_DW = 64;
`else
    localparam integer SOC_MAIN_DW = 32;
`endif
    localparam integer SOC_MAIN_SW = SOC_MAIN_DW / 8;

    wire [3:0]  m1_awid;
    wire [31:0] m1_awaddr;
    wire [7:0]  m1_awlen;
    wire [2:0]  m1_awsize;
    wire [1:0]  m1_awburst;
    wire [1:0]  m1_awlock;
    wire [3:0]  m1_awcache;
    wire [2:0]  m1_awprot;
    wire        m1_awvalid;
    wire        m1_awready;
    wire [SOC_MAIN_DW-1:0] m1_wdata;
    wire [SOC_MAIN_SW-1:0] m1_wstrb;
    wire        m1_wlast;
    wire        m1_wvalid;
    wire        m1_wready;
    wire [3:0]  m1_bid;
    wire [1:0]  m1_bresp;
    wire        m1_bvalid;
    wire        m1_bready;
    wire [3:0]  m1_arid;
    wire [31:0] m1_araddr;
    wire [7:0]  m1_arlen;
    wire [2:0]  m1_arsize;
    wire [1:0]  m1_arburst;
    wire [1:0]  m1_arlock;
    wire [3:0]  m1_arcache;
    wire [2:0]  m1_arprot;
    wire        m1_arvalid;
    wire        m1_arready;
    wire [3:0]  m1_rid;
    wire [SOC_MAIN_DW-1:0] m1_rdata;
    wire [1:0]  m1_rresp;
    wire        m1_rlast;
    wire        m1_rvalid;
    wire        m1_rready;

    // =========================================================================
    // SRAM AXI4 Slave Interface (S0)
    // =========================================================================
    wire [3:0]  s0_awid;
    wire [31:0] s0_awaddr;
    wire [7:0]  s0_awlen;
    wire [2:0]  s0_awsize;
    wire [1:0]  s0_awburst;
    wire [1:0]  s0_awlock;
    wire [3:0]  s0_awcache;
    wire [2:0]  s0_awprot;
    wire        s0_awvalid;
    wire        s0_awready;
    wire [SOC_MAIN_DW-1:0] s0_wdata;
    wire [SOC_MAIN_SW-1:0] s0_wstrb;
    wire        s0_wlast;
    wire        s0_wvalid;
    wire        s0_wready;
    wire [3:0]  s0_bid;
    wire [1:0]  s0_bresp;
    wire        s0_bvalid;
    wire        s0_bready;
    wire [3:0]  s0_arid;
    wire [31:0] s0_araddr;
    wire [7:0]  s0_arlen;
    wire [2:0]  s0_arsize;
    wire [1:0]  s0_arburst;
    wire [1:0]  s0_arlock;
    wire [3:0]  s0_arcache;
    wire [2:0]  s0_arprot;
    wire        s0_arvalid;
    wire        s0_arready;
    wire [3:0]  s0_rid;
    wire [SOC_MAIN_DW-1:0] s0_rdata;
    wire [1:0]  s0_rresp;
    wire        s0_rlast;
    wire        s0_rvalid;
    wire        s0_rready;

    // =========================================================================
    // DMA AXI4 Master Interface (M2)
    // =========================================================================
    wire [3:0]  m2_awid;
    wire [31:0] m2_awaddr;
    wire [7:0]  m2_awlen;
    wire [2:0]  m2_awsize;
    wire [1:0]  m2_awburst;
    wire [1:0]  m2_awlock;
    wire [3:0]  m2_awcache;
    wire [2:0]  m2_awprot;
    wire        m2_awvalid;
    wire        m2_awready;
    wire [31:0] m2_wdata;
    wire [3:0]  m2_wstrb;
    wire        m2_wlast;
    wire        m2_wvalid;
    wire        m2_wready;
    wire [3:0]  m2_bid;
    wire [1:0]  m2_bresp;
    wire        m2_bvalid;
    wire        m2_bready;
    wire [3:0]  m2_arid;
    wire [31:0] m2_araddr;
    wire [7:0]  m2_arlen;
    wire [2:0]  m2_arsize;
    wire [1:0]  m2_arburst;
    wire [1:0]  m2_arlock;
    wire [3:0]  m2_arcache;
    wire [2:0]  m2_arprot;
    wire        m2_arvalid;
    wire        m2_arready;
    wire [3:0]  m2_rid;
    wire [31:0] m2_rdata;
    wire [1:0]  m2_rresp;
    wire        m2_rlast;
    wire        m2_rvalid;
    wire        m2_rready;

    // JTAG AXI Master
    wire [3:0]  jtag_awid;
    wire [31:0] jtag_awaddr;
    wire [7:0]  jtag_awlen;
    wire [2:0]  jtag_awsize;
    wire [1:0]  jtag_awburst;
    wire [1:0]  jtag_awlock;
    wire [3:0]  jtag_awcache;
    wire [2:0]  jtag_awprot;
    wire        jtag_awvalid;
    wire        jtag_awready;
    wire [31:0] jtag_wdata;
    wire [3:0]  jtag_wstrb;
    wire        jtag_wlast;
    wire        jtag_wvalid;
    wire        jtag_wready;
    wire [3:0]  jtag_bid;
    wire [1:0]  jtag_bresp;
    wire        jtag_bvalid;
    wire        jtag_bready;
    wire [3:0]  jtag_arid;
    wire [31:0] jtag_araddr;
    wire [7:0]  jtag_arlen;
    wire [2:0]  jtag_arsize;
    wire [1:0]  jtag_arburst;
    wire [1:0]  jtag_arlock;
    wire [3:0]  jtag_arcache;
    wire [2:0]  jtag_arprot;
    wire        jtag_arvalid;
    wire        jtag_arready;
    wire [3:0]  jtag_rid;
    wire [31:0] jtag_rdata;
    wire [1:0]  jtag_rresp;
    wire        jtag_rlast;
    wire        jtag_rvalid;
    wire        jtag_rready;

    // =========================================================================
    // APB AXI4 Slave Interface (S1)
    // =========================================================================
    wire [3:0]  s1_awid;
    wire [31:0] s1_awaddr;
    wire [7:0]  s1_awlen;
    wire [2:0]  s1_awsize;
    wire [1:0]  s1_awburst;
    wire [1:0]  s1_awlock;
    wire [3:0]  s1_awcache;
    wire [2:0]  s1_awprot;
    wire        s1_awvalid;
    wire        s1_awready;
    wire [31:0] s1_wdata;
    wire [3:0]  s1_wstrb;
    wire        s1_wlast;
    wire        s1_wvalid;
    wire        s1_wready;
    wire [3:0]  s1_bid;
    wire [1:0]  s1_bresp;
    wire        s1_bvalid;
    wire        s1_bready;
    wire [3:0]  s1_arid;
    wire [31:0] s1_araddr;
    wire [7:0]  s1_arlen;
    wire [2:0]  s1_arsize;
    wire [1:0]  s1_arburst;
    wire [1:0]  s1_arlock;
    wire [3:0]  s1_arcache;
    wire [2:0]  s1_arprot;
    wire        s1_arvalid;
    wire        s1_arready;
    wire [3:0]  s1_rid;
    wire [31:0] s1_rdata;
    wire [1:0]  s1_rresp;
    wire        s1_rlast;
    wire        s1_rvalid;
    wire        s1_rready;

    // =========================================================================
    // AXI Slave 2: SPI Flash Controller (0x1000_0000 - 0x1FFF_FFFF)
    // =========================================================================

    // SPI Flash AXI Interface
    wire [3:0]  s2_awid;
    wire [31:0] s2_awaddr;
    wire [7:0]  s2_awlen;
    wire [2:0]  s2_awsize;
    wire [1:0]  s2_awburst;
    wire [1:0]  s2_awlock;
    wire [3:0]  s2_awcache;
    wire [2:0]  s2_awprot;
    wire        s2_awvalid;
    wire        s2_awready;
    wire [31:0] s2_wdata;
    wire [3:0]  s2_wstrb;
    wire        s2_wlast;
    wire        s2_wvalid;
    wire        s2_wready;
    wire [3:0]  s2_bid;
    wire [1:0]  s2_bresp;
    wire        s2_bvalid;
    wire        s2_bready;
    wire [3:0]  s2_arid;
    wire [31:0] s2_araddr;
    wire [7:0]  s2_arlen;
    wire [2:0]  s2_arsize;
    wire [1:0]  s2_arburst;
    wire [1:0]  s2_arlock;
    wire [3:0]  s2_arcache;
    wire [2:0]  s2_arprot;
    wire        s2_arvalid;
    wire        s2_arready;
    wire [3:0]  s2_rid;
    wire [31:0] s2_rdata;
    wire [1:0]  s2_rresp;
    wire        s2_rlast;
    wire        s2_rvalid;
    wire        s2_rready;

    // =========================================================================
    // AXI Slave 3: DDR4 window (0x0800_0000 - 0x0FFF_FFFF).
    // Protocol-level controller; real PHY/DFI and DRAM remain external inputs.
    // =========================================================================
    wire [3:0]  s3_awid;
    wire [31:0] s3_awaddr;
    wire [7:0]  s3_awlen;
    wire [2:0]  s3_awsize;
    wire [1:0]  s3_awburst;
    wire [1:0]  s3_awlock;
    wire [3:0]  s3_awcache;
    wire [2:0]  s3_awprot;
    wire        s3_awvalid;
    wire        s3_awready;
    wire [31:0] s3_wdata;
    wire [3:0]  s3_wstrb;
    wire        s3_wlast;
    wire        s3_wvalid;
    wire        s3_wready;
    wire [3:0]  s3_bid;
    wire [1:0]  s3_bresp;
    wire        s3_bvalid;
    wire        s3_bready;
    wire [3:0]  s3_arid;
    wire [31:0] s3_araddr;
    wire [7:0]  s3_arlen;
    wire [2:0]  s3_arsize;
    wire [1:0]  s3_arburst;
    wire [1:0]  s3_arlock;
    wire [3:0]  s3_arcache;
    wire [2:0]  s3_arprot;
    wire        s3_arvalid;
    wire        s3_arready;
    wire [3:0]  s3_rid;
    wire [31:0] s3_rdata;
    wire [1:0]  s3_rresp;
    wire        s3_rlast;
    wire        s3_rvalid;
    wire        s3_rready;

    // =========================================================================
    // AXI Slave 4: Product Boot ROM (0x1FC0_0000 - 0x1FC0_FFFF)
    // =========================================================================
    wire [3:0]  s4_awid;
    wire [31:0] s4_awaddr;
    wire [7:0]  s4_awlen;
    wire [2:0]  s4_awsize;
    wire [1:0]  s4_awburst;
    wire [1:0]  s4_awlock;
    wire [3:0]  s4_awcache;
    wire [2:0]  s4_awprot;
    wire        s4_awvalid;
    wire        s4_awready;
    wire [31:0] s4_wdata;
    wire [3:0]  s4_wstrb;
    wire        s4_wlast;
    wire        s4_wvalid;
    wire        s4_wready;
    wire [3:0]  s4_bid;
    wire [1:0]  s4_bresp;
    wire        s4_bvalid;
    wire        s4_bready;
    wire [3:0]  s4_arid;
    wire [31:0] s4_araddr;
    wire [7:0]  s4_arlen;
    wire [2:0]  s4_arsize;
    wire [1:0]  s4_arburst;
    wire [1:0]  s4_arlock;
    wire [3:0]  s4_arcache;
    wire [2:0]  s4_arprot;
    wire        s4_arvalid;
    wire        s4_arready;
    wire [3:0]  s4_rid;
    wire [31:0] s4_rdata;
    wire [1:0]  s4_rresp;
    wire        s4_rlast;
    wire        s4_rvalid;
    wire        s4_rready;

    wire        cpu_int;
    wire [7:0]  vic_vec_id;
    wire        core1_ipi_int;
    wire        ipi_target_present = ENABLE_DUAL_CORE;
    wire        ipi_ack_valid;
    wire        ipi_ack_target;
    wire [7:0]  ipi_ack_generation;
    wire        ipi_invalidate_valid;
    wire        ipi_invalidate_target;
    wire [7:0]  ipi_invalidate_generation;
    wire [7:0]  ipi_invalidate_asid;
    wire [19:0] ipi_invalidate_vpn;
    wire [1:0]  ipi_invalidate_scope;
    wire        ipi_core0_invalidate = ipi_invalidate_valid && !ipi_invalidate_target;
    wire        ipi_core1_ack_valid;
    wire        ipi_core1_ack_target;
    wire [7:0]  ipi_core1_ack_generation;
    wire        ipi_core1_invalidate_valid;
    wire        ipi_core1_invalidate_target;
    wire [7:0]  ipi_core1_invalidate_generation;
    wire [7:0]  ipi_core1_invalidate_asid;
    wire [19:0] ipi_core1_invalidate_vpn;
    wire [1:0]  ipi_core1_invalidate_scope;
    wire        core1_reset_req;
    wire        core1_sim_exception_req = 1'b0;
    wire [4:0]  core1_sim_exception_code = 5'h0A;
    wire        core0_coh_store_valid;
    wire [31:0] core0_coh_store_addr;
    wire        core0_tlb_inv_applied;
    wire        core1_tlb_inv_applied;
    wire        core1_coh_store_valid;
    wire [31:0] core1_coh_store_addr;
    wire        ipi_core1_core0_invalidate = ipi_core1_invalidate_valid && !ipi_core1_invalidate_target;
    wire        ipi_core1_core1_invalidate = ipi_core1_invalidate_valid && ipi_core1_invalidate_target;
    // A shootdown ACK is emitted after the selected target has observed the
    // invalidate pulse.  Keeping this registered prevents the sender from
    // completing on its own issue event and makes the APB mailbox a real
    // target-acceptance handshake.
    reg         ipi_ack_valid_r;
    reg         ipi_ack_target_r;
    reg [7:0]   ipi_ack_generation_r;
    reg         ipi_core1_ack_valid_r;
    reg         ipi_core1_ack_target_r;
    reg [7:0]   ipi_core1_ack_generation_r;
    wire        tlb_inv_en;
    wire [18:0] tlb_inv_vpn2;
    wire [7:0]  tlb_inv_asid;
    wire [1:0]  tlb_inv_scope;
    wire [5:0]  tlb_inv_wired_floor;
    wire        wdt_reset;
    wire        qspi_timeout_sticky;
    wire        ddr4_controller_present, ddr4_init_done, ddr4_training_done, ddr4_fatal_error;
    wire        ddr4_ecc_correctable_error, ddr4_ecc_uncorrectable_error;
    wire [15:0] ddr4_error_code;
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    wire        ddr4_ctrl_irq;
`endif
    wire        qspi_controller_present;
    wire        qspi_cmd_sclk;
    wire        qspi_cmd_cs_n;
    wire        qspi_cmd_mosi;
    wire        qspi_cmd_active;
    wire        qspi_cmd_req;
    wire        qspi_cmd_grant;
    wire        mem_spi_sclk;
    wire        mem_spi_cs_n;
    wire        mem_spi_mosi;
    wire        mem_spi_req;
    wire        mem_spi_grant;
    wire        qspi_shared_pin_conflict;
    wire [3:0]  qspi_cmd_io_o;
    wire [3:0]  qspi_cmd_io_oe;
    wire [3:0]  mem_qspi_io_o;
    wire [3:0]  mem_qspi_io_oe;
    wire [3:0]  arb_qspi_io_o;
    wire [3:0]  arb_qspi_io_oe;
    wire        arb_spi_sclk;
    wire        arb_spi_cs_n;
    wire        arb_spi_mosi;
    wire        soc_por_sync_n;
    wire        soc_por_n;
    reg  [2:0]  wdt_rst_stretch_q;
    wire        soc_rst_n;
    assign wdt_reset_out = wdt_reset;
    reset_sync #(
        .STAGES (3)
    ) u_soc_por_sync (
        .clk       (clk),
        .rst_pre_n (por_n & rst_n),
        .rst_n     (soc_por_sync_n)
    );
    assign soc_por_n = scan_mode ? rst_n : soc_por_sync_n;

    // Glitch-free 3-cycle synchronous warm-reset stretcher for watchdog expiry.
    // Sharing u_soc_por_sync as the single AASD root eliminates metastability
    // skew and intra-domain RDC crossings between always-on and warm-reset logic.
    always @(posedge clk or negedge soc_por_n) begin
        if (!soc_por_n) begin
            wdt_rst_stretch_q <= 3'b000;
        end else if (wdt_reset) begin
            wdt_rst_stretch_q <= 3'b111;
        end else begin
            wdt_rst_stretch_q <= {1'b0, wdt_rst_stretch_q[2:1]};
        end
    end
    assign soc_rst_n = scan_mode ? rst_n : (soc_por_n & ~wdt_rst_stretch_q[0]);

    // Command and AXI XIP share one physical SPI pin boundary. The arbiter
    // holds an owner across the transaction and blocks a new AXI AR while a
    // command trigger is waiting for the bus.
    qspi_shared_pin_arbiter u_qspi_shared_pin_arbiter (
        .clk        (clk),
        .rst_n      (soc_rst_n),
        .cmd_req    (qspi_cmd_req),
        .cmd_active (qspi_cmd_active),
        .cmd_sclk   (qspi_cmd_sclk),
        .cmd_cs_n   (qspi_cmd_cs_n),
        .cmd_mosi   (qspi_cmd_mosi),
        .mem_req    (mem_spi_req),
        .mem_active (!mem_spi_cs_n),
        .mem_sclk   (mem_spi_sclk),
        .mem_cs_n   (mem_spi_cs_n),
        .mem_mosi   (mem_spi_mosi),
        .cmd_grant  (qspi_cmd_grant),
        .mem_grant  (mem_spi_grant),
        .spi_sclk   (arb_spi_sclk),
        .spi_cs_n   (arb_spi_cs_n),
        .spi_mosi   (arb_spi_mosi),
        .busy       (),
        .conflict   (qspi_shared_pin_conflict)
    );

    qspi_soc_pad_mux #(
        .ENABLE_QUAD_IO (ENABLE_QSPI_QUAD),
        .SPLIT_PAD_IF   (SPLIT_PAD_IF)
    ) u_qspi_soc_pad_mux (
        .cmd_grant  (qspi_cmd_grant),
        .cmd_sclk   (qspi_cmd_sclk),
        .cmd_cs_n   (qspi_cmd_cs_n),
        .cmd_io_o   (qspi_cmd_io_o),
        .cmd_io_oe  (qspi_cmd_io_oe),
        .mem_grant  (mem_spi_grant),
        .mem_sclk   (mem_spi_sclk),
        .mem_cs_n   (mem_spi_cs_n),
        .mem_mosi   (mem_spi_mosi),
        .mem_io_o   (mem_qspi_io_o),
        .mem_io_oe  (mem_qspi_io_oe),
        .spi_sclk   (spi_sclk),
        .spi_cs_n   (spi_cs_n),
        .spi_mosi   (spi_mosi),
        .qspi_io_o  (arb_qspi_io_o),
        .qspi_io_oe (arb_qspi_io_oe),
        .qspi_io    (qspi_io)
    );
    assign qspi_io_out   = arb_qspi_io_o;
    assign qspi_io_oen_p = arb_qspi_io_oe;
    wire [3:0] qspi_io_sample = SPLIT_PAD_IF ? qspi_io_in : qspi_io;
    wire _unused_qspi_in = SPLIT_PAD_IF ? 1'b0 : (|qspi_io_in);

    // =========================================================================
    // Instantiations
    // =========================================================================
    localparam ENABLE_SCU_MESI = ENABLE_DUAL_CORE && (`SOC_L1_NONBLOCKING_ENABLE == 0);

    // Core 0 D-Cache AXI wires (arbitrated with SCU L2 AXI bridge when ENABLE_SCU_MESI=1)
    wire [3:0]  c0d_awid;
    wire [31:0] c0d_awaddr;
    wire [7:0]  c0d_awlen;
    wire [2:0]  c0d_awsize;
    wire [1:0]  c0d_awburst;
    wire [1:0]  c0d_awlock;
    wire [3:0]  c0d_awcache;
    wire [2:0]  c0d_awprot;
    wire        c0d_awvalid, c0d_awready;
    wire [31:0] c0d_wdata;
    wire [3:0]  c0d_wstrb;
    wire        c0d_wlast, c0d_wvalid, c0d_wready;
    wire [3:0]  c0d_bid;
    wire [1:0]  c0d_bresp;
    wire        c0d_bvalid, c0d_bready;
    wire [3:0]  c0d_arid;
    wire [31:0] c0d_araddr;
    wire [7:0]  c0d_arlen;
    wire [2:0]  c0d_arsize;
    wire [1:0]  c0d_arburst;
    wire [1:0]  c0d_arlock;
    wire [3:0]  c0d_arcache;
    wire [2:0]  c0d_arprot;
    wire        c0d_arvalid, c0d_arready;
    wire [3:0]  c0d_rid;
    wire [31:0] c0d_rdata;
    wire [1:0]  c0d_rresp;
    wire        c0d_rlast, c0d_rvalid, c0d_rready;

    // SCU MESI Coherency Wires (Core 0 & Core 1)
    wire         c0_scu_req_valid, c0_scu_req_ready;
    wire [1:0]   c0_scu_req_cmd;
    wire [26:0]  c0_scu_req_addr;
    wire [255:0] c0_scu_req_wdata;
    wire         c0_scu_resp_valid, c0_scu_resp_from_peer;
    wire [1:0]   c0_scu_resp_state;
    wire [255:0] c0_scu_resp_data;
    wire         c0_scu_snp_valid;
    wire [1:0]   c0_scu_snp_cmd;
    wire [26:0]  c0_scu_snp_addr;
    wire         c0_scu_snp_resp_valid, c0_scu_snp_resp_hit, c0_scu_snp_resp_dirty;
    wire [255:0] c0_scu_snp_resp_data;

    wire         c1_scu_req_valid, c1_scu_req_ready;
    wire [1:0]   c1_scu_req_cmd;
    wire [26:0]  c1_scu_req_addr;
    wire [255:0] c1_scu_req_wdata;
    wire         c1_scu_resp_valid, c1_scu_resp_from_peer;
    wire [1:0]   c1_scu_resp_state;
    wire [255:0] c1_scu_resp_data;
    wire         c1_scu_snp_valid;
    wire [1:0]   c1_scu_snp_cmd;
    wire [26:0]  c1_scu_snp_addr;
    wire         c1_scu_snp_resp_valid, c1_scu_snp_resp_hit, c1_scu_snp_resp_dirty;
    wire [255:0] c1_scu_snp_resp_data;

    wire c0_scu_inv_snoop = ENABLE_SCU_MESI && c0_scu_snp_valid && (c0_scu_snp_cmd != 2'b00);
    wire c1_scu_inv_snoop = ENABLE_SCU_MESI && c1_scu_snp_valid && (c1_scu_snp_cmd != 2'b00);

    // Multi-beat DMA/ETH (m2) and JTAG write cache-line snoop trackers with
    // 4-deep non-dropping pending queues so concurrent Core0/Core1/SCU/DMA/JTAG
    // collisions never lose a 32B cache-line snoop on L1D0, L1D1, or L2 (S0/S3).
    reg        m2_snoop_active_q;
    reg [31:0] m2_snoop_addr_q;
    reg [2:0]  m2_snoop_size_q;
    reg [1:0]  m2_snoop_burst_q;
    reg        m2_next_aw_q;
    reg [31:0] m2_next_aw_addr_q;
    reg [2:0]  m2_next_aw_size_q;
    reg [1:0]  m2_next_aw_burst_q;
    wire       m2_aw_hs = m2_awvalid && m2_awready;
    wire       m2_w_hs  = m2_wvalid  && m2_wready;
    wire [31:0] m2_w_cur_addr  = m2_snoop_active_q ? m2_snoop_addr_q  : m2_awaddr;
    wire [2:0]  m2_w_cur_size  = m2_snoop_active_q ? m2_snoop_size_q  : m2_awsize;
    wire [1:0]  m2_w_cur_burst = m2_snoop_active_q ? m2_snoop_burst_q : m2_awburst;
    wire [31:0] m2_w_next_addr = m2_w_cur_addr + (32'd1 << m2_w_cur_size);
    wire        m2_line_cross  = m2_w_hs && (m2_snoop_active_q || m2_aw_hs) &&
                                 (m2_w_cur_burst != 2'b00) &&
                                 !m2_wlast && (m2_w_next_addr[31:5] != m2_w_cur_addr[31:5]);
    wire        m2_beat_snoop_valid = m2_aw_hs || m2_line_cross;
    wire [31:0] m2_beat_snoop_addr  = m2_aw_hs ? m2_awaddr : m2_w_next_addr;

    reg        jtag_snoop_active_q;
    reg [31:0] jtag_snoop_addr_q;
    reg [2:0]  jtag_snoop_size_q;
    reg [1:0]  jtag_snoop_burst_q;
    reg        jtag_next_aw_q;
    reg [31:0] jtag_next_aw_addr_q;
    reg [2:0]  jtag_next_aw_size_q;
    reg [1:0]  jtag_next_aw_burst_q;
    wire       jtag_aw_hs = jtag_awvalid && jtag_awready;
    wire       jtag_w_hs  = jtag_wvalid  && jtag_wready;
    wire [31:0] jtag_w_cur_addr  = jtag_snoop_active_q ? jtag_snoop_addr_q  : jtag_awaddr;
    wire [2:0]  jtag_w_cur_size  = jtag_snoop_active_q ? jtag_snoop_size_q  : jtag_awsize;
    wire [1:0]  jtag_w_cur_burst = jtag_snoop_active_q ? jtag_snoop_burst_q : jtag_awburst;
    wire [31:0] jtag_w_next_addr = jtag_w_cur_addr + (32'd1 << jtag_w_cur_size);
    wire        jtag_line_cross  = jtag_w_hs && (jtag_snoop_active_q || jtag_aw_hs) &&
                                   (jtag_w_cur_burst != 2'b00) &&
                                   !jtag_wlast && (jtag_w_next_addr[31:5] != jtag_w_cur_addr[31:5]);
    wire        jtag_beat_snoop_valid = jtag_aw_hs || jtag_line_cross;
    wire [31:0] jtag_beat_snoop_addr  = jtag_aw_hs ? jtag_awaddr : jtag_w_next_addr;

    reg [31:0] jtag_q_mem [0:3];
    reg [1:0]  jtag_q_wr, jtag_q_rd;
    reg [2:0]  jtag_q_cnt;
    wire       jtag_q_empty = (jtag_q_cnt == 3'd0);
    wire       jtag_push    = m2_beat_snoop_valid && jtag_beat_snoop_valid;
    wire       jtag_pop     = !m2_beat_snoop_valid && !jtag_beat_snoop_valid && !jtag_q_empty;
    wire       ext_dma_snoop_valid = m2_beat_snoop_valid || jtag_beat_snoop_valid || !jtag_q_empty;
    wire [31:0] ext_dma_snoop_addr = m2_beat_snoop_valid   ? m2_beat_snoop_addr :
                                     jtag_beat_snoop_valid ? jtag_beat_snoop_addr :
                                                             jtag_q_mem[jtag_q_rd];

    wire c1_store_eff = ENABLE_DUAL_CORE && core1_coh_store_valid;

    // 4-deep pending snoop FIFOs (up to 2 simultaneous losing sources pushed)
    reg [31:0] c0_q_mem [0:3];
    reg [1:0]  c0_q_wr, c0_q_rd;
    reg [2:0]  c0_q_cnt;
    wire       c0_q_empty = (c0_q_cnt == 3'd0);
    wire       c0_p0_v = c0_scu_inv_snoop && c1_store_eff;
    wire       c0_p1_v = (c0_scu_inv_snoop || c1_store_eff) && ext_dma_snoop_valid;
    wire       c0_pop  = !c0_scu_inv_snoop && !c1_store_eff && !ext_dma_snoop_valid && !c0_q_empty;
    wire       c0_coh_snoop_v = c0_scu_inv_snoop || c1_store_eff || ext_dma_snoop_valid || !c0_q_empty;
    wire [31:0] c0_coh_snoop_a = c0_scu_inv_snoop    ? {c0_scu_snp_addr, 5'd0} :
                                 c1_store_eff        ? core1_coh_store_addr :
                                 ext_dma_snoop_valid ? ext_dma_snoop_addr :
                                                       c0_q_mem[c0_q_rd];

    reg [31:0] c1_q_mem [0:3];
    reg [1:0]  c1_q_wr, c1_q_rd;
    reg [2:0]  c1_q_cnt;
    wire       c1_q_empty = (c1_q_cnt == 3'd0);
    wire       c1_p0_v = ENABLE_DUAL_CORE && c1_scu_inv_snoop && core0_coh_store_valid;
    wire       c1_p1_v = ENABLE_DUAL_CORE && (c1_scu_inv_snoop || core0_coh_store_valid) && ext_dma_snoop_valid;
    wire       c1_pop  = ENABLE_DUAL_CORE && !c1_scu_inv_snoop && !core0_coh_store_valid && !ext_dma_snoop_valid && !c1_q_empty;
    wire       c1_coh_snoop_v = c1_scu_inv_snoop || core0_coh_store_valid || ext_dma_snoop_valid || !c1_q_empty;
    wire [31:0] c1_coh_snoop_a = c1_scu_inv_snoop      ? {c1_scu_snp_addr, 5'd0} :
                                 core0_coh_store_valid ? core0_coh_store_addr :
                                 ext_dma_snoop_valid   ? ext_dma_snoop_addr :
                                                         c1_q_mem[c1_q_rd];

    reg [31:0] mem_q_mem [0:3];
    reg [1:0]  mem_q_wr, mem_q_rd;
    reg [2:0]  mem_q_cnt;
    wire       mem_q_empty = (mem_q_cnt == 3'd0);
    wire       mem_p0_v = core0_coh_store_valid && c1_store_eff;
    wire       mem_p1_v = (core0_coh_store_valid || c1_store_eff) && ext_dma_snoop_valid;
    wire       mem_pop  = !core0_coh_store_valid && !c1_store_eff && !ext_dma_snoop_valid && !mem_q_empty;
    wire       mem_coh_snoop_v = core0_coh_store_valid || c1_store_eff || ext_dma_snoop_valid || !mem_q_empty;
    wire [31:0] mem_coh_snoop_a = core0_coh_store_valid ? core0_coh_store_addr :
                                  c1_store_eff          ? core1_coh_store_addr :
                                  ext_dma_snoop_valid   ? ext_dma_snoop_addr :
                                                          mem_q_mem[mem_q_rd];

    integer sq_i;
    always @(posedge clk or negedge soc_rst_n) begin
        if (!soc_rst_n) begin
            m2_snoop_active_q    <= 1'b0;
            m2_snoop_addr_q      <= 32'd0;
            m2_snoop_size_q      <= 3'd2;
            m2_snoop_burst_q     <= 2'b01;
            m2_next_aw_q         <= 1'b0;
            m2_next_aw_addr_q    <= 32'd0;
            m2_next_aw_size_q    <= 3'd2;
            m2_next_aw_burst_q   <= 2'b01;
            jtag_snoop_active_q  <= 1'b0;
            jtag_snoop_addr_q    <= 32'd0;
            jtag_snoop_size_q    <= 3'd2;
            jtag_snoop_burst_q   <= 2'b01;
            jtag_next_aw_q       <= 1'b0;
            jtag_next_aw_addr_q  <= 32'd0;
            jtag_next_aw_size_q  <= 3'd2;
            jtag_next_aw_burst_q <= 2'b01;
            jtag_q_wr <= 2'd0; jtag_q_rd <= 2'd0; jtag_q_cnt <= 3'd0;
            c0_q_wr   <= 2'd0; c0_q_rd   <= 2'd0; c0_q_cnt   <= 3'd0;
            c1_q_wr   <= 2'd0; c1_q_rd   <= 2'd0; c1_q_cnt   <= 3'd0;
            mem_q_wr  <= 2'd0; mem_q_rd  <= 2'd0; mem_q_cnt  <= 3'd0;
            for (sq_i = 0; sq_i < 4; sq_i = sq_i + 1) begin
                jtag_q_mem[sq_i] <= 32'd0;
                c0_q_mem[sq_i]   <= 32'd0;
                c1_q_mem[sq_i]   <= 32'd0;
                mem_q_mem[sq_i]  <= 32'd0;
            end
        end else begin
            // m2 AW/W burst tracker (safe for pipelined AW overlapping prior W)
            if (m2_snoop_active_q) begin
                if (m2_aw_hs) begin
                    m2_next_aw_q       <= 1'b1;
                    m2_next_aw_addr_q  <= m2_awaddr;
                    m2_next_aw_size_q  <= m2_awsize;
                    m2_next_aw_burst_q <= m2_awburst;
                end
                if (m2_w_hs) begin
                    if (m2_wlast) begin
                        if (m2_aw_hs) begin
                            m2_snoop_active_q <= 1'b1;
                            m2_snoop_addr_q   <= m2_awaddr;
                            m2_snoop_size_q   <= m2_awsize;
                            m2_snoop_burst_q  <= m2_awburst;
                            m2_next_aw_q      <= 1'b0;
                        end else if (m2_next_aw_q) begin
                            m2_snoop_active_q <= 1'b1;
                            m2_snoop_addr_q   <= m2_next_aw_addr_q;
                            m2_snoop_size_q   <= m2_next_aw_size_q;
                            m2_snoop_burst_q  <= m2_next_aw_burst_q;
                            m2_next_aw_q      <= 1'b0;
                        end else begin
                            m2_snoop_active_q <= 1'b0;
                        end
                    end else begin
                        m2_snoop_addr_q <= m2_w_next_addr;
                    end
                end
            end else if (m2_aw_hs && m2_w_hs) begin
                m2_snoop_active_q <= !m2_wlast;
                m2_snoop_addr_q   <= m2_w_next_addr;
                m2_snoop_size_q   <= m2_awsize;
                m2_snoop_burst_q  <= m2_awburst;
            end else if (m2_aw_hs) begin
                m2_snoop_active_q <= 1'b1;
                m2_snoop_addr_q   <= m2_awaddr;
                m2_snoop_size_q   <= m2_awsize;
                m2_snoop_burst_q  <= m2_awburst;
            end

            // jtag AW/W burst tracker (safe for pipelined AW overlapping prior W)
            if (jtag_snoop_active_q) begin
                if (jtag_aw_hs) begin
                    jtag_next_aw_q       <= 1'b1;
                    jtag_next_aw_addr_q  <= jtag_awaddr;
                    jtag_next_aw_size_q  <= jtag_awsize;
                    jtag_next_aw_burst_q <= jtag_awburst;
                end
                if (jtag_w_hs) begin
                    if (jtag_wlast) begin
                        if (jtag_aw_hs) begin
                            jtag_snoop_active_q <= 1'b1;
                            jtag_snoop_addr_q   <= jtag_awaddr;
                            jtag_snoop_size_q   <= jtag_awsize;
                            jtag_snoop_burst_q  <= jtag_awburst;
                            jtag_next_aw_q      <= 1'b0;
                        end else if (jtag_next_aw_q) begin
                            jtag_snoop_active_q <= 1'b1;
                            jtag_snoop_addr_q   <= jtag_next_aw_addr_q;
                            jtag_snoop_size_q   <= jtag_next_aw_size_q;
                            jtag_snoop_burst_q  <= jtag_next_aw_burst_q;
                            jtag_next_aw_q      <= 1'b0;
                        end else begin
                            jtag_snoop_active_q <= 1'b0;
                        end
                    end else begin
                        jtag_snoop_addr_q <= jtag_w_next_addr;
                    end
                end
            end else if (jtag_aw_hs && jtag_w_hs) begin
                jtag_snoop_active_q <= !jtag_wlast;
                jtag_snoop_addr_q   <= jtag_w_next_addr;
                jtag_snoop_size_q   <= jtag_awsize;
                jtag_snoop_burst_q  <= jtag_awburst;
            end else if (jtag_aw_hs) begin
                jtag_snoop_active_q <= 1'b1;
                jtag_snoop_addr_q   <= jtag_awaddr;
                jtag_snoop_size_q   <= jtag_awsize;
                jtag_snoop_burst_q  <= jtag_awburst;
            end

            // JTAG-vs-m2 4-deep queue
            if (jtag_push && (jtag_q_cnt < 3'd4)) begin
                jtag_q_mem[jtag_q_wr] <= jtag_beat_snoop_addr;
                jtag_q_wr             <= jtag_q_wr + 2'd1;
                jtag_q_cnt            <= jtag_q_cnt + 3'd1;
            end else if (jtag_pop) begin
                jtag_q_rd  <= jtag_q_rd + 2'd1;
                jtag_q_cnt <= jtag_q_cnt - 3'd1;
            end

            // Core 0 4-deep pending snoop queue (up to 2 pushes/cycle)
            if (c0_p0_v && c0_p1_v && (c0_q_cnt <= 3'd2)) begin
                c0_q_mem[c0_q_wr]        <= core1_coh_store_addr;
                c0_q_mem[c0_q_wr + 2'd1] <= ext_dma_snoop_addr;
                c0_q_wr                  <= c0_q_wr + 2'd2;
                c0_q_cnt                 <= c0_q_cnt + 3'd2;
            end else if (c0_p0_v && (c0_q_cnt < 3'd4)) begin
                c0_q_mem[c0_q_wr] <= core1_coh_store_addr;
                c0_q_wr           <= c0_q_wr + 2'd1;
                c0_q_cnt          <= c0_q_cnt + 3'd1;
            end else if (c0_p1_v && (c0_q_cnt < 3'd4)) begin
                c0_q_mem[c0_q_wr] <= ext_dma_snoop_addr;
                c0_q_wr           <= c0_q_wr + 2'd1;
                c0_q_cnt          <= c0_q_cnt + 3'd1;
            end else if (c0_pop) begin
                c0_q_rd  <= c0_q_rd + 2'd1;
                c0_q_cnt <= c0_q_cnt - 3'd1;
            end

            // Core 1 4-deep pending snoop queue (up to 2 pushes/cycle)
            if (c1_p0_v && c1_p1_v && (c1_q_cnt <= 3'd2)) begin
                c1_q_mem[c1_q_wr]        <= core0_coh_store_addr;
                c1_q_mem[c1_q_wr + 2'd1] <= ext_dma_snoop_addr;
                c1_q_wr                  <= c1_q_wr + 2'd2;
                c1_q_cnt                 <= c1_q_cnt + 3'd2;
            end else if (c1_p0_v && (c1_q_cnt < 3'd4)) begin
                c1_q_mem[c1_q_wr] <= core0_coh_store_addr;
                c1_q_wr           <= c1_q_wr + 2'd1;
                c1_q_cnt          <= c1_q_cnt + 3'd1;
            end else if (c1_p1_v && (c1_q_cnt < 3'd4)) begin
                c1_q_mem[c1_q_wr] <= ext_dma_snoop_addr;
                c1_q_wr           <= c1_q_wr + 2'd1;
                c1_q_cnt          <= c1_q_cnt + 3'd1;
            end else if (c1_pop) begin
                c1_q_rd  <= c1_q_rd + 2'd1;
                c1_q_cnt <= c1_q_cnt - 3'd1;
            end

            // Memory/L2 4-deep pending snoop queue (up to 2 pushes/cycle)
            if (mem_p0_v && mem_p1_v && (mem_q_cnt <= 3'd2)) begin
                mem_q_mem[mem_q_wr]        <= core1_coh_store_addr;
                mem_q_mem[mem_q_wr + 2'd1] <= ext_dma_snoop_addr;
                mem_q_wr                   <= mem_q_wr + 2'd2;
                mem_q_cnt                  <= mem_q_cnt + 3'd2;
            end else if (mem_p0_v && (mem_q_cnt < 3'd4)) begin
                mem_q_mem[mem_q_wr] <= core1_coh_store_addr;
                mem_q_wr            <= mem_q_wr + 2'd1;
                mem_q_cnt           <= mem_q_cnt + 3'd1;
            end else if (mem_p1_v && (mem_q_cnt < 3'd4)) begin
                mem_q_mem[mem_q_wr] <= ext_dma_snoop_addr;
                mem_q_wr            <= mem_q_wr + 2'd1;
                mem_q_cnt           <= mem_q_cnt + 3'd1;
            end else if (mem_pop) begin
                mem_q_rd  <= mem_q_rd + 2'd1;
                mem_q_cnt <= mem_q_cnt - 3'd1;
            end
        end
    end

    assign m0_awready = 1'b0;
    assign m0_wready  = 1'b0;
    assign m0_bid     = 4'd0;
    assign m0_bresp   = 2'd0;
    assign m0_bvalid  = 1'b0;

    soc_core_subsystem #(.ENABLE_COHERENCY(ENABLE_DUAL_CORE), .ENABLE_SCU_MESI(ENABLE_SCU_MESI),
        .ENABLE_VEIC(ENABLE_VEIC),
        .ENABLE_HARDWARE_WALKER(ENABLE_HARDWARE_WALKER),
        .HARDWARE_WALKER_PTBR(HARDWARE_WALKER_PTBR)) u_core_subsystem (
        .clk             (clk),
        .rst_n           (soc_rst_n),
        .cpu_int         (cpu_int),
        .external_vec_id (vic_vec_id),
        .tlb_inv_en      (tlb_inv_en || ipi_core0_invalidate || ipi_core1_core0_invalidate),
        .tlb_inv_vpn2    (ipi_core1_core0_invalidate ? ipi_core1_invalidate_vpn[18:0] : (ipi_core0_invalidate ? ipi_invalidate_vpn[18:0] : tlb_inv_vpn2)),
        .tlb_inv_asid    (ipi_core1_core0_invalidate ? ipi_core1_invalidate_asid : (ipi_core0_invalidate ? ipi_invalidate_asid : tlb_inv_asid)),
        .tlb_inv_scope   (ipi_core1_core0_invalidate ? ipi_core1_invalidate_scope : (ipi_core0_invalidate ? ipi_invalidate_scope : tlb_inv_scope)),
        .tlb_inv_wired_floor(tlb_inv_wired_floor),
        .perf_cycle_count(perf_cycle_count),
        .perf_retire_count(perf_retire_count),
        .perf_icache_miss_count(perf_icache_miss_count),
        .perf_dcache_miss_count(perf_dcache_miss_count),
        .perf_branch_mispredict_count(perf_branch_mispredict_count),
        .perf_mdu_stall_count(perf_mdu_stall_count),
        .coh_store_valid(core0_coh_store_valid),
        .coh_store_addr(core0_coh_store_addr),
        .coh_snoop_valid(c0_coh_snoop_v),
        .coh_snoop_addr(c0_coh_snoop_a),
        .scu_req_valid(c0_scu_req_valid),
        .scu_req_ready(c0_scu_req_ready),
        .scu_req_cmd(c0_scu_req_cmd),
        .scu_req_addr(c0_scu_req_addr),
        .scu_req_wdata(c0_scu_req_wdata),
        .scu_resp_valid(c0_scu_resp_valid),
        .scu_resp_state(c0_scu_resp_state),
        .scu_resp_from_peer(c0_scu_resp_from_peer),
        .scu_resp_data(c0_scu_resp_data),
        .scu_snp_valid(c0_scu_snp_valid),
        .scu_snp_cmd(c0_scu_snp_cmd),
        .scu_snp_addr(c0_scu_snp_addr),
        .scu_snp_resp_valid(c0_scu_snp_resp_valid),
        .scu_snp_resp_hit(c0_scu_snp_resp_hit),
        .scu_snp_resp_dirty(c0_scu_snp_resp_dirty),
        .scu_snp_resp_data(c0_scu_snp_resp_data),
        .tlb_inv_applied(core0_tlb_inv_applied),

        .inst_awid       (m0_awid),
        .inst_awaddr     (m0_awaddr),
        .inst_awlen      (m0_awlen),
        .inst_awsize     (m0_awsize),
        .inst_awburst    (m0_awburst),
        .inst_awlock     (m0_awlock),
        .inst_awcache    (m0_awcache),
        .inst_awprot     (m0_awprot),
        .inst_awvalid    (m0_awvalid),
        .inst_awready    (m0_awready),
        .inst_wdata      (m0_wdata),
        .inst_wstrb      (m0_wstrb),
        .inst_wlast      (m0_wlast),
        .inst_wvalid     (m0_wvalid),
        .inst_wready     (m0_wready),
        .inst_bid        (m0_bid),
        .inst_bresp      (m0_bresp),
        .inst_bvalid     (m0_bvalid),
        .inst_bready     (m0_bready),
        .inst_arid       (m0_arid),
        .inst_araddr     (m0_araddr),
        .inst_arlen      (m0_arlen),
        .inst_arsize     (m0_arsize),
        .inst_arburst    (m0_arburst),
        .inst_arlock     (m0_arlock),
        .inst_arcache    (m0_arcache),
        .inst_arprot     (m0_arprot),
        .inst_arvalid    (m0_arvalid),
        .inst_arready    (m0_arready),
        .inst_rid        (m0_rid),
        .inst_rdata      (m0_rdata),
        .inst_rresp      (m0_rresp),
        .inst_rlast      (m0_rlast),
        .inst_rvalid     (m0_rvalid),
        .inst_rready     (m0_rready),

        .data_awid       (c0d_awid),
        .data_awaddr     (c0d_awaddr),
        .data_awlen      (c0d_awlen),
        .data_awsize     (c0d_awsize),
        .data_awburst    (c0d_awburst),
        .data_awlock     (c0d_awlock),
        .data_awcache    (c0d_awcache),
        .data_awprot     (c0d_awprot),
        .data_awvalid    (c0d_awvalid),
        .data_awready    (c0d_awready),
        .data_wdata      (c0d_wdata),
        .data_wstrb      (c0d_wstrb),
        .data_wlast      (c0d_wlast),
        .data_wvalid     (c0d_wvalid),
        .data_wready     (c0d_wready),
        .data_bid        (c0d_bid),
        .data_bresp      (c0d_bresp),
        .data_bvalid     (c0d_bvalid),
        .data_bready     (c0d_bready),
        .data_arid       (c0d_arid),
        .data_araddr     (c0d_araddr),
        .data_arlen      (c0d_arlen),
        .data_arsize     (c0d_arsize),
        .data_arburst    (c0d_arburst),
        .data_arlock     (c0d_arlock),
        .data_arcache    (c0d_arcache),
        .data_arprot     (c0d_arprot),
        .data_arvalid    (c0d_arvalid),
        .data_arready    (c0d_arready),
        .data_rid        (c0d_rid),
        .data_rdata      (c0d_rdata),
        .data_rresp      (c0d_rresp),
        .data_rlast      (c0d_rlast),
        .data_rvalid     (c0d_rvalid),
        .data_rready     (c0d_rready),

        .debug_stall     (),
        .debug_flush     ()
    );

    wire        smp_ipi_irq_c1;
    wire        smp_ext_irq_c1;
    wire        smp_core1_soft_reset;
    wire        smp_core1_release;
    wire [31:0] c1_perf_cycle_count;
    wire [31:0] c1_perf_retire_count;
    wire [31:0] c1_perf_icache_miss_count;
    wire [31:0] c1_perf_dcache_miss_count;
    wire [31:0] c1_perf_branch_mispredict_count;
    wire [31:0] c1_perf_mdu_stall_count;
    wire        core1_debug_stall;
    wire        core1_debug_flush;
    reg         core1_soft_rst_q;
    wire        core1_soft_rst_active = core1_soft_rst_q;

    always @(posedge clk or negedge soc_rst_n) begin
        if (!soc_rst_n) begin
            core1_soft_rst_q <= 1'b1;
        end else begin
            core1_soft_rst_q <= core1_reset_req | smp_core1_soft_reset;
        end
    end
    wire        _unused_core1_soft_rst = ENABLE_DUAL_CORE ? 1'b0 : (core1_soft_rst_active ^ smp_ext_irq_c1);

    generate
        if (ENABLE_DUAL_CORE) begin : g_dual_core
            wire core1_rst_n = scan_mode ? rst_n : (soc_rst_n & ~core1_soft_rst_active);
            dual_core_axi_subsystem #(.ENABLE_VEIC(ENABLE_VEIC), .ENABLE_SCU_MESI(ENABLE_SCU_MESI)) u_core1 (
                .clk(clk), .rst_n(core1_rst_n), .ext_int({3'd0, smp_ext_irq_c1, smp_ipi_irq_c1, core1_ipi_int}),
                .external_vec_id(vic_vec_id),
                .sim_exception_req(core1_sim_exception_req), .sim_exception_code(core1_sim_exception_code),
                .coh_store_valid(core1_coh_store_valid), .coh_store_addr(core1_coh_store_addr),
                .coh_snoop_valid(c1_coh_snoop_v),
                .coh_snoop_addr(c1_coh_snoop_a),
                .scu_req_valid(c1_scu_req_valid), .scu_req_ready(c1_scu_req_ready),
                .scu_req_cmd(c1_scu_req_cmd), .scu_req_addr(c1_scu_req_addr),
                .scu_req_wdata(c1_scu_req_wdata), .scu_resp_valid(c1_scu_resp_valid),
                .scu_resp_state(c1_scu_resp_state), .scu_resp_from_peer(c1_scu_resp_from_peer),
                .scu_resp_data(c1_scu_resp_data),
                .scu_snp_valid(c1_scu_snp_valid), .scu_snp_cmd(c1_scu_snp_cmd),
                .scu_snp_addr(c1_scu_snp_addr), .scu_snp_resp_valid(c1_scu_snp_resp_valid),
                .scu_snp_resp_hit(c1_scu_snp_resp_hit), .scu_snp_resp_dirty(c1_scu_snp_resp_dirty),
                .scu_snp_resp_data(c1_scu_snp_resp_data),
                .tlb_inv_en((ipi_invalidate_valid && ipi_invalidate_target) || ipi_core1_core1_invalidate),
                .tlb_inv_vpn2(ipi_core1_core1_invalidate ? ipi_core1_invalidate_vpn[18:0] : ipi_invalidate_vpn[18:0]),
                .tlb_inv_asid(ipi_core1_core1_invalidate ? ipi_core1_invalidate_asid : ipi_invalidate_asid),
                .tlb_inv_scope(ipi_core1_core1_invalidate ? ipi_core1_invalidate_scope : ipi_invalidate_scope), .tlb_inv_wired_floor(6'd2),
                .ext_awid(fx_awid), .ext_awaddr(fx_awaddr), .ext_awlen(fx_awlen),
                .ext_awsize(fx_awsize), .ext_awburst(fx_awburst), .ext_awlock(fx_awlock),
                .ext_awcache(fx_awcache), .ext_awprot(fx_awprot), .ext_awvalid(fx_awvalid),
                .ext_awready(fx_awready), .ext_wdata(fx_wdata), .ext_wstrb(fx_wstrb),
                .ext_wlast(fx_wlast), .ext_wvalid(fx_wvalid), .ext_wready(fx_wready),
                .ext_bid(fx_bid), .ext_bresp(fx_bresp), .ext_bvalid(fx_bvalid),
                .ext_bready(fx_bready), .ext_arid(fx_arid), .ext_araddr(fx_araddr),
                .ext_arlen(fx_arlen), .ext_arsize(fx_arsize), .ext_arburst(fx_arburst),
                .ext_arlock(fx_arlock), .ext_arcache(fx_arcache), .ext_arprot(fx_arprot),
                .ext_arvalid(fx_arvalid), .ext_arready(fx_arready), .ext_rid(fx_rid),
                .ext_rdata(fx_rdata), .ext_rresp(fx_rresp), .ext_rlast(fx_rlast),
                .ext_rvalid(fx_rvalid), .ext_rready(fx_rready),
                .debug_stall(core1_debug_stall), .debug_flush(core1_debug_flush),
                .tlb_inv_applied(core1_tlb_inv_applied),
                .perf_cycle_count(c1_perf_cycle_count),
                .perf_retire_count(c1_perf_retire_count),
                .perf_icache_miss_count(c1_perf_icache_miss_count),
                .perf_dcache_miss_count(c1_perf_dcache_miss_count),
                .perf_branch_mispredict_count(c1_perf_branch_mispredict_count),
                .perf_mdu_stall_count(c1_perf_mdu_stall_count)
            );
        end else begin : g_no_dual_core
            assign c1_perf_cycle_count             = 32'd0;
            assign c1_perf_retire_count            = 32'd0;
            assign c1_perf_icache_miss_count       = 32'd0;
            assign c1_perf_dcache_miss_count       = 32'd0;
            assign c1_perf_branch_mispredict_count = 32'd0;
            assign c1_perf_mdu_stall_count         = 32'd0;
            assign core1_debug_stall               = 1'b0;
            assign core1_debug_flush               = 1'b0;
            assign core1_coh_store_valid = 1'b0;
            assign core1_coh_store_addr = 32'd0;
            assign c1_scu_req_valid = 1'b0;
            assign c1_scu_req_cmd = 2'b00;
            assign c1_scu_req_addr = 27'd0;
            assign c1_scu_req_wdata = 256'd0;
            assign c1_scu_snp_resp_valid = 1'b0;
            assign c1_scu_snp_resp_hit = 1'b0;
            assign c1_scu_snp_resp_dirty = 1'b0;
            assign c1_scu_snp_resp_data = 256'd0;
            assign fx_awid = 4'd0; assign fx_awaddr = 32'd0; assign fx_awlen = 8'd0;
            assign fx_awsize = 3'd0; assign fx_awburst = 2'd0; assign fx_awlock = 2'd0;
            assign fx_awcache = 4'd0; assign fx_awprot = 3'd0; assign fx_awvalid = 1'b0;
            assign fx_wdata = 32'd0; assign fx_wstrb = 4'd0; assign fx_wlast = 1'b0;
            assign fx_wvalid = 1'b0; assign fx_bready = 1'b0;
            assign fx_arid = 4'd0; assign fx_araddr = 32'd0; assign fx_arlen = 8'd0;
            assign fx_arsize = 3'd0; assign fx_arburst = 2'd0; assign fx_arlock = 2'd0;
            assign fx_arcache = 4'd0; assign fx_arprot = 3'd0; assign fx_arvalid = 1'b0;
            assign fx_rready = 1'b0;
        end
    endgenerate

    // Adapt Core 0 D-Cache (32b) to SOC_MAIN_DW for m1 arbitration
    wire [3:0]             c0d_m1_awid, c0d_m1_bid, c0d_m1_arid, c0d_m1_rid;
    wire [31:0]            c0d_m1_awaddr, c0d_m1_araddr;
    wire [7:0]             c0d_m1_awlen, c0d_m1_arlen;
    wire [2:0]             c0d_m1_awsize, c0d_m1_awprot, c0d_m1_arsize, c0d_m1_arprot;
    wire [1:0]             c0d_m1_awburst, c0d_m1_awlock, c0d_m1_bresp, c0d_m1_arburst, c0d_m1_arlock, c0d_m1_rresp;
    wire [3:0]             c0d_m1_awcache, c0d_m1_arcache;
    wire                   c0d_m1_awvalid, c0d_m1_awready, c0d_m1_wlast, c0d_m1_wvalid, c0d_m1_wready;
    wire                   c0d_m1_bvalid, c0d_m1_bready, c0d_m1_arvalid, c0d_m1_arready, c0d_m1_rlast, c0d_m1_rvalid, c0d_m1_rready;
    wire [SOC_MAIN_DW-1:0] c0d_m1_wdata, c0d_m1_rdata;
    wire [SOC_MAIN_SW-1:0] c0d_m1_wstrb;

    generate
        if (SOC_MAIN_DW == 64) begin : g_c0d_upsize
            axi_upsizer_32_to_64 #(.IDW(4), .AW(32)) u_c0d_upsizer (
                .clk(clk), .rst_n(soc_rst_n),
                .s_awid(c0d_awid), .s_awaddr(c0d_awaddr), .s_awlen(c0d_awlen), .s_awsize(c0d_awsize),
                .s_awburst(c0d_awburst), .s_awlock(c0d_awlock), .s_awcache(c0d_awcache), .s_awprot(c0d_awprot),
                .s_awvalid(c0d_awvalid), .s_awready(c0d_awready),
                .s_wdata(c0d_wdata), .s_wstrb(c0d_wstrb), .s_wlast(c0d_wlast), .s_wvalid(c0d_wvalid), .s_wready(c0d_wready),
                .s_bid(c0d_bid), .s_bresp(c0d_bresp), .s_bvalid(c0d_bvalid), .s_bready(c0d_bready),
                .s_arid(c0d_arid), .s_araddr(c0d_araddr), .s_arlen(c0d_arlen), .s_arsize(c0d_arsize),
                .s_arburst(c0d_arburst), .s_arlock(c0d_arlock), .s_arcache(c0d_arcache), .s_arprot(c0d_arprot),
                .s_arvalid(c0d_arvalid), .s_arready(c0d_arready),
                .s_rid(c0d_rid), .s_rdata(c0d_rdata), .s_rresp(c0d_rresp), .s_rlast(c0d_rlast), .s_rvalid(c0d_rvalid), .s_rready(c0d_rready),
                .m_awid(c0d_m1_awid), .m_awaddr(c0d_m1_awaddr), .m_awlen(c0d_m1_awlen), .m_awsize(c0d_m1_awsize),
                .m_awburst(c0d_m1_awburst), .m_awlock(c0d_m1_awlock), .m_awcache(c0d_m1_awcache), .m_awprot(c0d_m1_awprot),
                .m_awvalid(c0d_m1_awvalid), .m_awready(c0d_m1_awready),
                .m_wdata(c0d_m1_wdata), .m_wstrb(c0d_m1_wstrb), .m_wlast(c0d_m1_wlast), .m_wvalid(c0d_m1_wvalid), .m_wready(c0d_m1_wready),
                .m_bid(c0d_m1_bid), .m_bresp(c0d_m1_bresp), .m_bvalid(c0d_m1_bvalid), .m_bready(c0d_m1_bready),
                .m_arid(c0d_m1_arid), .m_araddr(c0d_m1_araddr), .m_arlen(c0d_m1_arlen), .m_arsize(c0d_m1_arsize),
                .m_arburst(c0d_m1_arburst), .m_arlock(c0d_m1_arlock), .m_arcache(c0d_m1_arcache), .m_arprot(c0d_m1_arprot),
                .m_arvalid(c0d_m1_arvalid), .m_arready(c0d_m1_arready),
                .m_rid(c0d_m1_rid), .m_rdata(c0d_m1_rdata), .m_rresp(c0d_m1_rresp), .m_rlast(c0d_m1_rlast), .m_rvalid(c0d_m1_rvalid), .m_rready(c0d_m1_rready)
            );
        end else begin : g_c0d_direct
            assign c0d_m1_awid = c0d_awid; assign c0d_m1_awaddr = c0d_awaddr; assign c0d_m1_awlen = c0d_awlen;
            assign c0d_m1_awsize = c0d_awsize; assign c0d_m1_awburst = c0d_awburst; assign c0d_m1_awlock = c0d_awlock;
            assign c0d_m1_awcache = c0d_awcache; assign c0d_m1_awprot = c0d_awprot; assign c0d_m1_awvalid = c0d_awvalid; assign c0d_awready = c0d_m1_awready;
            assign c0d_m1_wdata = c0d_wdata; assign c0d_m1_wstrb = c0d_wstrb; assign c0d_m1_wlast = c0d_wlast; assign c0d_m1_wvalid = c0d_wvalid; assign c0d_wready = c0d_m1_wready;
            assign c0d_bid = c0d_m1_bid; assign c0d_bresp = c0d_m1_bresp; assign c0d_bvalid = c0d_m1_bvalid; assign c0d_m1_bready = c0d_bready;
            assign c0d_m1_arid = c0d_arid; assign c0d_m1_araddr = c0d_araddr; assign c0d_m1_arlen = c0d_arlen;
            assign c0d_m1_arsize = c0d_arsize; assign c0d_m1_arburst = c0d_arburst; assign c0d_m1_arlock = c0d_arlock;
            assign c0d_m1_arcache = c0d_arcache; assign c0d_m1_arprot = c0d_arprot; assign c0d_m1_arvalid = c0d_arvalid; assign c0d_arready = c0d_m1_arready;
            assign c0d_rid = c0d_m1_rid; assign c0d_rdata = c0d_m1_rdata; assign c0d_rresp = c0d_m1_rresp; assign c0d_rlast = c0d_m1_rlast; assign c0d_rvalid = c0d_m1_rvalid; assign c0d_m1_rready = c0d_rready;
        end
    endgenerate

    generate
        if (ENABLE_SCU_MESI) begin : g_scu_mesi
            wire         scu_l2_req_valid, scu_l2_req_ready, scu_l2_req_we;
            wire [26:0]  scu_l2_req_addr;
            wire [255:0] scu_l2_req_wdata;
            wire         scu_l2_resp_valid;
            wire [255:0] scu_l2_resp_rdata;
            wire [31:0]  scu_stat_snoop_count;
            wire [31:0]  scu_stat_intervention_count;
            wire [31:0]  scu_stat_upgrade_count;

            wire [3:0]  scu_awid;
            wire [31:0] scu_awaddr;
            wire [7:0]  scu_awlen;
            wire [2:0]  scu_awsize;
            wire [1:0]  scu_awburst;
            wire [1:0]  scu_awlock;
            wire [3:0]  scu_awcache;
            wire [2:0]  scu_awprot;
            wire                   scu_awvalid, scu_awready;
            wire [SOC_MAIN_DW-1:0] scu_wdata;
            wire [SOC_MAIN_SW-1:0] scu_wstrb;
            wire                   scu_wlast, scu_wvalid, scu_wready;
            wire [3:0]             scu_bid;
            wire [1:0]             scu_bresp;
            wire                   scu_bvalid, scu_bready;
            wire [3:0]             scu_arid;
            wire [31:0]            scu_araddr;
            wire [7:0]             scu_arlen;
            wire [2:0]             scu_arsize;
            wire [1:0]             scu_arburst;
            wire [1:0]             scu_arlock;
            wire [3:0]             scu_arcache;
            wire [2:0]             scu_arprot;
            wire                   scu_arvalid, scu_arready;
            wire [3:0]             scu_rid;
            wire [SOC_MAIN_DW-1:0] scu_rdata;
            wire [1:0]  scu_rresp;
            wire        scu_rlast, scu_rvalid, scu_rready;

            wire core1_in_reset = core1_reset_req || smp_core1_soft_reset;

            scu_mesi #(.LINE_BITS(256), .TAG_W(27)) u_scu_mesi (
                .clk                     (clk),
                .rst_n                   (soc_rst_n),
                .c0_req_valid            (c0_scu_req_valid),
                .c0_req_ready            (c0_scu_req_ready),
                .c0_req_cmd              (c0_scu_req_cmd),
                .c0_req_addr             (c0_scu_req_addr),
                .c0_req_wdata            (c0_scu_req_wdata),
                .c0_resp_valid           (c0_scu_resp_valid),
                .c0_resp_state           (c0_scu_resp_state),
                .c0_resp_from_peer       (c0_scu_resp_from_peer),
                .c0_resp_data            (c0_scu_resp_data),
                .c0_snp_valid            (c0_scu_snp_valid),
                .c0_snp_cmd              (c0_scu_snp_cmd),
                .c0_snp_addr             (c0_scu_snp_addr),
                .c0_snp_resp_valid       (c0_scu_snp_resp_valid),
                .c0_snp_resp_hit         (c0_scu_snp_resp_hit),
                .c0_snp_resp_dirty       (c0_scu_snp_resp_dirty),
                .c0_snp_resp_data        (c0_scu_snp_resp_data),
                .c1_req_valid            (core1_in_reset ? 1'b0 : c1_scu_req_valid),
                .c1_req_ready            (c1_scu_req_ready),
                .c1_req_cmd              (c1_scu_req_cmd),
                .c1_req_addr             (c1_scu_req_addr),
                .c1_req_wdata            (c1_scu_req_wdata),
                .c1_resp_valid           (c1_scu_resp_valid),
                .c1_resp_state           (c1_scu_resp_state),
                .c1_resp_from_peer       (c1_scu_resp_from_peer),
                .c1_resp_data            (c1_scu_resp_data),
                .c1_snp_valid            (c1_scu_snp_valid),
                .c1_snp_cmd              (c1_scu_snp_cmd),
                .c1_snp_addr             (c1_scu_snp_addr),
                .c1_snp_resp_valid       (core1_in_reset ? c1_scu_snp_valid : c1_scu_snp_resp_valid),
                .c1_snp_resp_hit         (core1_in_reset ? 1'b0 : c1_scu_snp_resp_hit),
                .c1_snp_resp_dirty       (core1_in_reset ? 1'b0 : c1_scu_snp_resp_dirty),
                .c1_snp_resp_data        (core1_in_reset ? 256'd0 : c1_scu_snp_resp_data),
                .l2_req_valid            (scu_l2_req_valid),
                .l2_req_ready            (scu_l2_req_ready),
                .l2_req_we               (scu_l2_req_we),
                .l2_req_addr             (scu_l2_req_addr),
                .l2_req_wdata            (scu_l2_req_wdata),
                .l2_resp_valid           (scu_l2_resp_valid),
                .l2_resp_rdata           (scu_l2_resp_rdata),
                .c0_ll_set               (1'b0),
                .c0_ll_addr              (27'd0),
                .c0_sc_clear             (1'b0),
                .c0_res_valid            (),
                .c0_res_addr             (),
                .c1_ll_set               (1'b0),
                .c1_ll_addr              (27'd0),
                .c1_sc_clear             (1'b0),
                .c1_res_valid            (),
                .c1_res_addr             (),
                .stat_snoop_count        (scu_stat_snoop_count),
                .stat_intervention_count (scu_stat_intervention_count),
                .stat_upgrade_count      (scu_stat_upgrade_count)
            );

            scu_axi_bridge #(.LINE_BITS(256), .TAG_W(27), .DATA_WIDTH(SOC_MAIN_DW)) u_scu_axi_bridge (
                .clk           (clk),
                .rst_n         (soc_rst_n),
                .l2_req_valid  (scu_l2_req_valid),
                .l2_req_ready  (scu_l2_req_ready),
                .l2_req_we     (scu_l2_req_we),
                .l2_req_addr   (scu_l2_req_addr),
                .l2_req_wdata  (scu_l2_req_wdata),
                .l2_resp_valid (scu_l2_resp_valid),
                .l2_resp_rdata (scu_l2_resp_rdata),
                .awid          (scu_awid),
                .awaddr        (scu_awaddr),
                .awlen         (scu_awlen),
                .awsize        (scu_awsize),
                .awburst       (scu_awburst),
                .awlock        (scu_awlock),
                .awcache       (scu_awcache),
                .awprot        (scu_awprot),
                .awvalid       (scu_awvalid),
                .awready       (scu_awready),
                .wdata         (scu_wdata),
                .wstrb         (scu_wstrb),
                .wlast         (scu_wlast),
                .wvalid        (scu_wvalid),
                .wready        (scu_wready),
                .bid           (scu_bid),
                .bresp         (scu_bresp),
                .bvalid        (scu_bvalid),
                .bready        (scu_bready),
                .arid          (scu_arid),
                .araddr        (scu_araddr),
                .arlen         (scu_arlen),
                .arsize        (scu_arsize),
                .arburst       (scu_arburst),
                .arlock        (scu_arlock),
                .arcache       (scu_arcache),
                .arprot        (scu_arprot),
                .arvalid       (scu_arvalid),
                .arready       (scu_arready),
                .rid           (scu_rid),
                .rdata         (scu_rdata),
                .rresp         (scu_rresp),
                .rlast         (scu_rlast),
                .rvalid        (scu_rvalid),
                .rready        (scu_rready)
            );

            // Transaction-level 2-to-1 AXI4 arbiter: Core 0 D-Cache (owner=0) vs SCU L2 Bridge (owner=1) -> m1
            // Strictly holds AR/AW grant once VALID is presented until READY (AXI4 A3.2.1).
            reg m1_wr_busy, m1_wr_owner;
            reg m1_aw_hold, m1_aw_hold_owner;
            reg m1_rd_busy, m1_rd_owner;
            reg m1_ar_hold, m1_ar_hold_owner;

            wire m1_wr_sel = m1_wr_busy ? m1_wr_owner :
                             m1_aw_hold ? m1_aw_hold_owner :
                             (scu_awvalid ? 1'b1 : 1'b0);
            assign m1_awid    = m1_wr_sel ? scu_awid    : c0d_m1_awid;
            assign m1_awaddr  = m1_wr_sel ? scu_awaddr  : c0d_m1_awaddr;
            assign m1_awlen   = m1_wr_sel ? scu_awlen   : c0d_m1_awlen;
            assign m1_awsize  = m1_wr_sel ? scu_awsize  : c0d_m1_awsize;
            assign m1_awburst = m1_wr_sel ? scu_awburst : c0d_m1_awburst;
            assign m1_awlock  = m1_wr_sel ? scu_awlock  : c0d_m1_awlock;
            assign m1_awcache = m1_wr_sel ? scu_awcache : c0d_m1_awcache;
            assign m1_awprot  = m1_wr_sel ? scu_awprot  : c0d_m1_awprot;
            assign m1_awvalid = m1_wr_busy ? (m1_wr_owner ? scu_awvalid : c0d_m1_awvalid) :
                                m1_aw_hold ? (m1_aw_hold_owner ? scu_awvalid : c0d_m1_awvalid) :
                                             (scu_awvalid | c0d_m1_awvalid);
            assign scu_awready    = m1_wr_busy ? (m1_wr_owner && m1_awready) : (m1_wr_sel && scu_awvalid && m1_awready);
            assign c0d_m1_awready = m1_wr_busy ? (!m1_wr_owner && m1_awready) : (!m1_wr_sel && c0d_m1_awvalid && m1_awready);

            assign m1_wdata   = m1_wr_sel ? scu_wdata  : c0d_m1_wdata;
            assign m1_wstrb   = m1_wr_sel ? scu_wstrb  : c0d_m1_wstrb;
            assign m1_wlast   = m1_wr_sel ? scu_wlast  : c0d_m1_wlast;
            assign m1_wvalid  = m1_wr_sel ? scu_wvalid : c0d_m1_wvalid;
            assign scu_wready    = m1_wr_sel && m1_wready;
            assign c0d_m1_wready = !m1_wr_sel && m1_wready;

            assign scu_bid       = m1_bid;
            assign scu_bresp     = m1_bresp;
            assign scu_bvalid    = m1_wr_busy && m1_wr_owner && m1_bvalid;
            assign c0d_m1_bid    = m1_bid;
            assign c0d_m1_bresp  = m1_bresp;
            assign c0d_m1_bvalid = m1_wr_busy && !m1_wr_owner && m1_bvalid;
            assign m1_bready     = m1_wr_owner ? scu_bready : c0d_m1_bready;

            wire m1_rd_sel = m1_rd_busy ? m1_rd_owner :
                             m1_ar_hold ? m1_ar_hold_owner :
                             (scu_arvalid ? 1'b1 : 1'b0);
            assign m1_arid    = m1_rd_sel ? scu_arid    : c0d_m1_arid;
            assign m1_araddr  = m1_rd_sel ? scu_araddr  : c0d_m1_araddr;
            assign m1_arlen   = m1_rd_sel ? scu_arlen   : c0d_m1_arlen;
            assign m1_arsize  = m1_rd_sel ? scu_arsize  : c0d_m1_arsize;
            assign m1_arburst = m1_rd_sel ? scu_arburst : c0d_m1_arburst;
            assign m1_arlock  = m1_rd_sel ? scu_arlock  : c0d_m1_arlock;
            assign m1_arcache = m1_rd_sel ? scu_arcache : c0d_m1_arcache;
            assign m1_arprot  = m1_rd_sel ? scu_arprot  : c0d_m1_arprot;
            assign m1_arvalid = m1_rd_busy ? 1'b0 :
                                m1_ar_hold ? (m1_ar_hold_owner ? scu_arvalid : c0d_m1_arvalid) :
                                             (scu_arvalid | c0d_m1_arvalid);
            assign scu_arready    = !m1_rd_busy &&  m1_rd_sel && scu_arvalid    && m1_arready;
            assign c0d_m1_arready = !m1_rd_busy && !m1_rd_sel && c0d_m1_arvalid && m1_arready;

            assign scu_rid       = m1_rid;
            assign scu_rdata     = m1_rdata;
            assign scu_rresp     = m1_rresp;
            assign scu_rlast     = m1_rlast;
            assign scu_rvalid    = m1_rd_busy && m1_rd_owner && m1_rvalid;
            assign c0d_m1_rid    = m1_rid;
            assign c0d_m1_rdata  = m1_rdata;
            assign c0d_m1_rresp  = m1_rresp;
            assign c0d_m1_rlast  = m1_rlast;
            assign c0d_m1_rvalid = m1_rd_busy && !m1_rd_owner && m1_rvalid;
            assign m1_rready     = m1_rd_owner ? scu_rready : c0d_m1_rready;

            always @(posedge clk or negedge soc_rst_n) begin
                if (!soc_rst_n) begin
                    m1_wr_busy       <= 1'b0;
                    m1_wr_owner      <= 1'b0;
                    m1_aw_hold       <= 1'b0;
                    m1_aw_hold_owner <= 1'b0;
                    m1_rd_busy       <= 1'b0;
                    m1_rd_owner      <= 1'b0;
                    m1_ar_hold       <= 1'b0;
                    m1_ar_hold_owner <= 1'b0;
                end else begin
                    if (!m1_wr_busy && ((m1_awvalid && m1_awready) || (m1_wvalid && m1_wready))) begin
                        m1_wr_busy  <= 1'b1;
                        m1_wr_owner <= m1_wr_sel;
                        m1_aw_hold  <= 1'b0;
                    end else if (!m1_wr_busy && (m1_awvalid || m1_wvalid)) begin
                        m1_aw_hold       <= 1'b1;
                        m1_aw_hold_owner <= m1_wr_sel;
                    end else if (m1_wr_busy && m1_bvalid && m1_bready) begin
                        m1_wr_busy <= 1'b0;
                    end

                    if (!m1_rd_busy && m1_arvalid && m1_arready) begin
                        m1_rd_busy  <= 1'b1;
                        m1_rd_owner <= m1_rd_sel;
                        m1_ar_hold  <= 1'b0;
                    end else if (!m1_rd_busy && m1_arvalid && !m1_arready) begin
                        m1_ar_hold       <= 1'b1;
                        m1_ar_hold_owner <= m1_rd_sel;
                    end else if (m1_rd_busy && m1_rvalid && m1_rready && m1_rlast) begin
                        m1_rd_busy <= 1'b0;
                    end
                end
            end
        end else begin : g_no_scu_mesi
            assign c0_scu_req_ready      = 1'b0;
            assign c0_scu_resp_valid     = 1'b0;
            assign c0_scu_resp_state     = 2'b00;
            assign c0_scu_resp_from_peer = 1'b0;
            assign c0_scu_resp_data      = 256'd0;
            assign c0_scu_snp_valid      = 1'b0;
            assign c0_scu_snp_cmd        = 2'b00;
            assign c0_scu_snp_addr       = 27'd0;
            assign c1_scu_req_ready      = 1'b0;
            assign c1_scu_resp_valid     = 1'b0;
            assign c1_scu_resp_state     = 2'b00;
            assign c1_scu_resp_from_peer = 1'b0;
            assign c1_scu_resp_data      = 256'd0;
            assign c1_scu_snp_valid      = 1'b0;
            assign c1_scu_snp_cmd        = 2'b00;
            assign c1_scu_snp_addr       = 27'd0;

            assign m1_awid = c0d_m1_awid; assign m1_awaddr = c0d_m1_awaddr; assign m1_awlen = c0d_m1_awlen;
            assign m1_awsize = c0d_m1_awsize; assign m1_awburst = c0d_m1_awburst; assign m1_awlock = c0d_m1_awlock;
            assign m1_awcache = c0d_m1_awcache; assign m1_awprot = c0d_m1_awprot; assign m1_awvalid = c0d_m1_awvalid;
            assign c0d_m1_awready = m1_awready;
            assign m1_wdata = c0d_m1_wdata; assign m1_wstrb = c0d_m1_wstrb; assign m1_wlast = c0d_m1_wlast;
            assign m1_wvalid = c0d_m1_wvalid; assign c0d_m1_wready = m1_wready;
            assign c0d_m1_bid = m1_bid; assign c0d_m1_bresp = m1_bresp; assign c0d_m1_bvalid = m1_bvalid;
            assign m1_bready = c0d_m1_bready;
            assign m1_arid = c0d_m1_arid; assign m1_araddr = c0d_m1_araddr; assign m1_arlen = c0d_m1_arlen;
            assign m1_arsize = c0d_m1_arsize; assign m1_arburst = c0d_m1_arburst; assign m1_arlock = c0d_m1_arlock;
            assign m1_arcache = c0d_m1_arcache; assign m1_arprot = c0d_m1_arprot; assign m1_arvalid = c0d_m1_arvalid;
            assign c0d_m1_arready = m1_arready;
            assign c0d_m1_rid = m1_rid; assign c0d_m1_rdata = m1_rdata; assign c0d_m1_rresp = m1_rresp;
            assign c0d_m1_rlast = m1_rlast; assign c0d_m1_rvalid = m1_rvalid; assign m1_rready = c0d_m1_rready;
        end
    endgenerate

    generate if (!ENABLE_DUAL_CORE) begin : g_single_core_tlb_inv_tieoff
        assign core1_tlb_inv_applied = 1'b0;
    end endgenerate

    always @(posedge clk or negedge soc_rst_n) begin
        if (!soc_rst_n) begin
            ipi_ack_valid_r <= 1'b0;
            ipi_ack_target_r <= 1'b0;
            ipi_ack_generation_r <= 8'd0;
            ipi_core1_ack_valid_r <= 1'b0;
            ipi_core1_ack_target_r <= 1'b0;
            ipi_core1_ack_generation_r <= 8'd0;
        end else begin
            ipi_ack_valid_r <= (ipi_core0_invalidate && core0_tlb_inv_applied) ||
                               ((ipi_invalidate_valid && ipi_invalidate_target) &&
                                core1_tlb_inv_applied);
            ipi_ack_target_r <= ipi_invalidate_target;
            ipi_ack_generation_r <= ipi_invalidate_generation;
            ipi_core1_ack_valid_r <= ((ipi_core1_core0_invalidate && core0_tlb_inv_applied) ||
                                      (ipi_core1_core1_invalidate && core1_tlb_inv_applied));
            ipi_core1_ack_target_r <= ipi_core1_invalidate_target;
            ipi_core1_ack_generation_r <= ipi_core1_invalidate_generation;
        end
    end

    assign ipi_ack_valid = ipi_ack_valid_r;
    assign ipi_ack_target = ipi_ack_target_r;
    assign ipi_ack_generation = ipi_ack_generation_r;
    assign ipi_core1_ack_valid = ipi_core1_ack_valid_r;
    assign ipi_core1_ack_target = ipi_core1_ack_target_r;
    assign ipi_core1_ack_generation = ipi_core1_ack_generation_r;
    assign core1_ipi_int = (ipi_invalidate_valid && ipi_invalidate_target) || ipi_core1_core1_invalidate;

    wire        ddr4_cfg_psel, ddr4_cfg_penable, ddr4_cfg_pwrite;
    wire [7:0]  ddr4_cfg_paddr;
    wire [31:0] ddr4_cfg_pwdata, ddr4_cfg_prdata;
    wire        ddr4_cfg_pready, ddr4_cfg_pslverr;
    wire        ddr4_self_refresh_active;
    wire        fabric_timeout_irq;
    wire        efuse_jtag_lock_w;

    soc_fabric #(
        .ENABLE_EXT_AXI_MASTER   (ENABLE_EXT_AXI_MASTER),
        .ENABLE_CORE1_AXI_MASTER (ENABLE_DUAL_CORE),
        .MAIN_DW                 (SOC_MAIN_DW)
    ) u_soc_fabric (
        .clk          (clk),
        .rst_n        (soc_rst_n),
        .m0_arid      (m0_arid),
        .m0_araddr    (m0_araddr),
        .m0_arlen     (m0_arlen),
        .m0_arsize    (m0_arsize),
        .m0_arburst   (m0_arburst),
        .m0_arlock    (m0_arlock),
        .m0_arcache   (m0_arcache),
        .m0_arprot    (m0_arprot),
        .m0_arvalid   (m0_arvalid),
        .m0_rready    (m0_rready),
        .m0_arready   (m0_arready),
        .m0_rid       (m0_rid),
        .m0_rdata     (m0_rdata),
        .m0_rresp     (m0_rresp),
        .m0_rlast     (m0_rlast),
        .m0_rvalid    (m0_rvalid),
        .m1_awid      (m1_awid),
        .m1_awaddr    (m1_awaddr),
        .m1_awlen     (m1_awlen),
        .m1_awsize    (m1_awsize),
        .m1_awburst   (m1_awburst),
        .m1_awlock    (m1_awlock),
        .m1_awcache   (m1_awcache),
        .m1_awprot    (m1_awprot),
        .m1_awvalid   (m1_awvalid),
        .m1_wdata     (m1_wdata),
        .m1_wstrb     (m1_wstrb),
        .m1_wlast     (m1_wlast),
        .m1_wvalid    (m1_wvalid),
        .m1_bready    (m1_bready),
        .m1_arid      (m1_arid),
        .m1_araddr    (m1_araddr),
        .m1_arlen     (m1_arlen),
        .m1_arsize    (m1_arsize),
        .m1_arburst   (m1_arburst),
        .m1_arlock    (m1_arlock),
        .m1_arcache   (m1_arcache),
        .m1_arprot    (m1_arprot),
        .m1_arvalid   (m1_arvalid),
        .m1_rready    (m1_rready),
        .m1_awready   (m1_awready),
        .m1_wready    (m1_wready),
        .m1_bid       (m1_bid),
        .m1_bresp     (m1_bresp),
        .m1_bvalid    (m1_bvalid),
        .m1_arready   (m1_arready),
        .m1_rid       (m1_rid),
        .m1_rdata     (m1_rdata),
        .m1_rresp     (m1_rresp),
        .m1_rlast     (m1_rlast),
        .m1_rvalid    (m1_rvalid),
        .m2_awid      (m2_awid),
        .m2_awaddr    (m2_awaddr),
        .m2_awlen     (m2_awlen),
        .m2_awsize    (m2_awsize),
        .m2_awburst   (m2_awburst),
        .m2_awlock    (m2_awlock),
        .m2_awcache   (m2_awcache),
        .m2_awprot    (m2_awprot),
        .m2_awvalid   (m2_awvalid),
        .m2_wdata     (m2_wdata),
        .m2_wstrb     (m2_wstrb),
        .m2_wlast     (m2_wlast),
        .m2_wvalid    (m2_wvalid),
        .m2_bready    (m2_bready),
        .m2_arid      (m2_arid),
        .m2_araddr    (m2_araddr),
        .m2_arlen     (m2_arlen),
        .m2_arsize    (m2_arsize),
        .m2_arburst   (m2_arburst),
        .m2_arlock    (m2_arlock),
        .m2_arcache   (m2_arcache),
        .m2_arprot    (m2_arprot),
        .m2_arvalid   (m2_arvalid),
        .m2_rready    (m2_rready),
        .m2_awready   (m2_awready),
        .m2_wready    (m2_wready),
        .m2_bid       (m2_bid),
        .m2_bresp     (m2_bresp),
        .m2_bvalid    (m2_bvalid),
        .m2_arready   (m2_arready),
        .m2_rid       (m2_rid),
        .m2_rdata     (m2_rdata),
        .m2_rresp     (m2_rresp),
        .m2_rlast     (m2_rlast),
        .m2_rvalid    (m2_rvalid),
        .jtag_awid    (jtag_awid),
        .jtag_awaddr  (jtag_awaddr),
        .jtag_awlen   (jtag_awlen),
        .jtag_awsize  (jtag_awsize),
        .jtag_awburst (jtag_awburst),
        .jtag_awlock  (jtag_awlock),
        .jtag_awcache (jtag_awcache),
        .jtag_awprot  (jtag_awprot),
        .jtag_awvalid (jtag_awvalid),
        .jtag_wdata   (jtag_wdata),
        .jtag_wstrb   (jtag_wstrb),
        .jtag_wlast   (jtag_wlast),
        .jtag_wvalid  (jtag_wvalid),
        .jtag_bready  (jtag_bready),
        .jtag_arid    (jtag_arid),
        .jtag_araddr  (jtag_araddr),
        .jtag_arlen   (jtag_arlen),
        .jtag_arsize  (jtag_arsize),
        .jtag_arburst (jtag_arburst),
        .jtag_arlock  (jtag_arlock),
        .jtag_arcache (jtag_arcache),
        .jtag_arprot  (jtag_arprot),
        .jtag_arvalid (jtag_arvalid),
        .jtag_rready  (jtag_rready),
        .jtag_awready (jtag_awready),
        .jtag_wready  (jtag_wready),
        .jtag_bid     (jtag_bid),
        .jtag_bresp   (jtag_bresp),
        .jtag_bvalid  (jtag_bvalid),
        .jtag_arready (jtag_arready),
        .jtag_rid     (jtag_rid),
        .jtag_rdata   (jtag_rdata),
        .jtag_rresp   (jtag_rresp),
        .jtag_rlast   (jtag_rlast),
        .jtag_rvalid  (jtag_rvalid),
        .ext_awid     (ext_awid),
        .ext_awaddr   (ext_awaddr),
        .ext_awlen    (ext_awlen),
        .ext_awsize   (ext_awsize),
        .ext_awburst  (ext_awburst),
        .ext_awlock   (ext_awlock),
        .ext_awcache  (ext_awcache),
        .ext_awprot   (ext_awprot),
        .ext_awvalid  (ext_awvalid),
        .ext_wdata    (ext_wdata),
        .ext_wstrb    (ext_wstrb),
        .ext_wlast    (ext_wlast),
        .ext_wvalid   (ext_wvalid),
        .ext_bready   (ext_bready),
        .ext_arid     (ext_arid),
        .ext_araddr   (ext_araddr),
        .ext_arlen    (ext_arlen),
        .ext_arsize   (ext_arsize),
        .ext_arburst  (ext_arburst),
        .ext_arlock   (ext_arlock),
        .ext_arcache  (ext_arcache),
        .ext_arprot   (ext_arprot),
        .ext_arvalid  (ext_arvalid),
        .ext_rready   (ext_rready),
        .ext_awready  (ext_awready),
        .ext_wready   (ext_wready),
        .ext_bid      (ext_bid),
        .ext_bresp    (ext_bresp),
        .ext_bvalid   (ext_bvalid),
        .ext_arready  (ext_arready),
        .ext_rid      (ext_rid),
        .ext_rdata    (ext_rdata),
        .ext_rresp    (ext_rresp),
        .ext_rlast    (ext_rlast),
        .ext_rvalid   (ext_rvalid),
        .m5_awid      (fx_awid),
        .m5_awaddr    (fx_awaddr),
        .m5_awlen     (fx_awlen),
        .m5_awsize    (fx_awsize),
        .m5_awburst   (fx_awburst),
        .m5_awlock    (fx_awlock),
        .m5_awcache   (fx_awcache),
        .m5_awprot    (fx_awprot),
        .m5_awvalid   (fx_awvalid),
        .m5_wdata     (fx_wdata),
        .m5_wstrb     (fx_wstrb),
        .m5_wlast     (fx_wlast),
        .m5_wvalid    (fx_wvalid),
        .m5_bready    (fx_bready),
        .m5_arid      (fx_arid),
        .m5_araddr    (fx_araddr),
        .m5_arlen     (fx_arlen),
        .m5_arsize    (fx_arsize),
        .m5_arburst   (fx_arburst),
        .m5_arlock    (fx_arlock),
        .m5_arcache   (fx_arcache),
        .m5_arprot    (fx_arprot),
        .m5_arvalid   (fx_arvalid),
        .m5_rready    (fx_rready),
        .m5_awready   (fx_awready),
        .m5_wready    (fx_wready),
        .m5_bid       (fx_bid),
        .m5_bresp     (fx_bresp),
        .m5_bvalid    (fx_bvalid),
        .m5_arready   (fx_arready),
        .m5_rid       (fx_rid),
        .m5_rdata     (fx_rdata),
        .m5_rresp     (fx_rresp),
        .m5_rlast     (fx_rlast),
        .m5_rvalid    (fx_rvalid),
        .s0_awid      (s0_awid),
        .s0_awaddr    (s0_awaddr),
        .s0_awlen     (s0_awlen),
        .s0_awsize    (s0_awsize),
        .s0_awburst   (s0_awburst),
        .s0_awlock    (s0_awlock),
        .s0_awcache   (s0_awcache),
        .s0_awprot    (s0_awprot),
        .s0_awvalid   (s0_awvalid),
        .s0_wdata     (s0_wdata),
        .s0_wstrb     (s0_wstrb),
        .s0_wlast     (s0_wlast),
        .s0_wvalid    (s0_wvalid),
        .s0_bready    (s0_bready),
        .s0_arid      (s0_arid),
        .s0_araddr    (s0_araddr),
        .s0_arlen     (s0_arlen),
        .s0_arsize    (s0_arsize),
        .s0_arburst   (s0_arburst),
        .s0_arlock    (s0_arlock),
        .s0_arcache   (s0_arcache),
        .s0_arprot    (s0_arprot),
        .s0_arvalid   (s0_arvalid),
        .s0_rready    (s0_rready),
        .s0_awready   (s0_awready),
        .s0_wready    (s0_wready),
        .s0_bid       (s0_bid),
        .s0_bresp     (s0_bresp),
        .s0_bvalid    (s0_bvalid),
        .s0_arready   (s0_arready),
        .s0_rid       (s0_rid),
        .s0_rdata     (s0_rdata),
        .s0_rresp     (s0_rresp),
        .s0_rlast     (s0_rlast),
        .s0_rvalid    (s0_rvalid),
        .s1_awid      (s1_awid),
        .s1_awaddr    (s1_awaddr),
        .s1_awlen     (s1_awlen),
        .s1_awsize    (s1_awsize),
        .s1_awburst   (s1_awburst),
        .s1_awlock    (s1_awlock),
        .s1_awcache   (s1_awcache),
        .s1_awprot    (s1_awprot),
        .s1_awvalid   (s1_awvalid),
        .s1_wdata     (s1_wdata),
        .s1_wstrb     (s1_wstrb),
        .s1_wlast     (s1_wlast),
        .s1_wvalid    (s1_wvalid),
        .s1_bready    (s1_bready),
        .s1_arid      (s1_arid),
        .s1_araddr    (s1_araddr),
        .s1_arlen     (s1_arlen),
        .s1_arsize    (s1_arsize),
        .s1_arburst   (s1_arburst),
        .s1_arlock    (s1_arlock),
        .s1_arcache   (s1_arcache),
        .s1_arprot    (s1_arprot),
        .s1_arvalid   (s1_arvalid),
        .s1_rready    (s1_rready),
        .s1_awready   (s1_awready),
        .s1_wready    (s1_wready),
        .s1_bid       (s1_bid),
        .s1_bresp     (s1_bresp),
        .s1_bvalid    (s1_bvalid),
        .s1_arready   (s1_arready),
        .s1_rid       (s1_rid),
        .s1_rdata     (s1_rdata),
        .s1_rresp     (s1_rresp),
        .s1_rlast     (s1_rlast),
        .s1_rvalid    (s1_rvalid),
        .s2_awid      (s2_awid),
        .s2_awaddr    (s2_awaddr),
        .s2_awlen     (s2_awlen),
        .s2_awsize    (s2_awsize),
        .s2_awburst   (s2_awburst),
        .s2_awlock    (s2_awlock),
        .s2_awcache   (s2_awcache),
        .s2_awprot    (s2_awprot),
        .s2_awvalid   (s2_awvalid),
        .s2_wdata     (s2_wdata),
        .s2_wstrb     (s2_wstrb),
        .s2_wlast     (s2_wlast),
        .s2_wvalid    (s2_wvalid),
        .s2_bready    (s2_bready),
        .s2_arid      (s2_arid),
        .s2_araddr    (s2_araddr),
        .s2_arlen     (s2_arlen),
        .s2_arsize    (s2_arsize),
        .s2_arburst   (s2_arburst),
        .s2_arlock    (s2_arlock),
        .s2_arcache   (s2_arcache),
        .s2_arprot    (s2_arprot),
        .s2_arvalid   (s2_arvalid),
        .s2_rready    (s2_rready),
        .s2_awready   (s2_awready),
        .s2_wready    (s2_wready),
        .s2_bid       (s2_bid),
        .s2_bresp     (s2_bresp),
        .s2_bvalid    (s2_bvalid),
        .s2_arready   (s2_arready),
        .s2_rid       (s2_rid),
        .s2_rdata     (s2_rdata),
        .s2_rresp     (s2_rresp),
        .s2_rlast     (s2_rlast),
        .s2_rvalid    (s2_rvalid),
        .s3_awid      (s3_awid),
        .s3_awaddr    (s3_awaddr),
        .s3_awlen     (s3_awlen),
        .s3_awsize    (s3_awsize),
        .s3_awburst   (s3_awburst),
        .s3_awlock    (s3_awlock),
        .s3_awcache   (s3_awcache),
        .s3_awprot    (s3_awprot),
        .s3_awvalid   (s3_awvalid),
        .s3_wdata     (s3_wdata),
        .s3_wstrb     (s3_wstrb),
        .s3_wlast     (s3_wlast),
        .s3_wvalid    (s3_wvalid),
        .s3_bready    (s3_bready),
        .s3_arid      (s3_arid),
        .s3_araddr    (s3_araddr),
        .s3_arlen     (s3_arlen),
        .s3_arsize    (s3_arsize),
        .s3_arburst   (s3_arburst),
        .s3_arlock    (s3_arlock),
        .s3_arcache   (s3_arcache),
        .s3_arprot    (s3_arprot),
        .s3_arvalid   (s3_arvalid),
        .s3_rready    (s3_rready),
        .s3_awready   (s3_awready),
        .s3_wready    (s3_wready),
        .s3_bid       (s3_bid),
        .s3_bresp     (s3_bresp),
        .s3_bvalid    (s3_bvalid),
        .s3_arready   (s3_arready),
        .s3_rid       (s3_rid),
        .s3_rdata     (s3_rdata),
        .s3_rresp     (s3_rresp),
        .s3_rlast     (s3_rlast),
        .s3_rvalid    (s3_rvalid),
        .s4_awid      (s4_awid),
        .s4_awaddr    (s4_awaddr),
        .s4_awlen     (s4_awlen),
        .s4_awsize    (s4_awsize),
        .s4_awburst   (s4_awburst),
        .s4_awlock    (s4_awlock),
        .s4_awcache   (s4_awcache),
        .s4_awprot    (s4_awprot),
        .s4_awvalid   (s4_awvalid),
        .s4_wdata     (s4_wdata),
        .s4_wstrb     (s4_wstrb),
        .s4_wlast     (s4_wlast),
        .s4_wvalid    (s4_wvalid),
        .s4_bready    (s4_bready),
        .s4_arid      (s4_arid),
        .s4_araddr    (s4_araddr),
        .s4_arlen     (s4_arlen),
        .s4_arsize    (s4_arsize),
        .s4_arburst   (s4_arburst),
        .s4_arlock    (s4_arlock),
        .s4_arcache   (s4_arcache),
        .s4_arprot    (s4_arprot),
        .s4_arvalid   (s4_arvalid),
        .s4_rready    (s4_rready),
        .s4_awready   (s4_awready),
        .s4_wready    (s4_wready),
        .s4_bid       (s4_bid),
        .s4_bresp     (s4_bresp),
        .s4_bvalid    (s4_bvalid),
        .s4_arready   (s4_arready),
        .s4_rid       (s4_rid),
        .s4_rdata     (s4_rdata),
        .s4_rresp     (s4_rresp),
        .s4_rlast     (s4_rlast),
        .s4_rvalid    (s4_rvalid),
        .s3_timeout_inhibit (ddr4_self_refresh_active),
        .fabric_timeout_irq (fabric_timeout_irq)
    );

    soc_memory_subsystem #(
        .ENABLE_FLASH_IMAGE_MODEL (ENABLE_FLASH_IMAGE_MODEL),
        .SRAM_DEPTH_WORDS         (32768),
`ifdef SOC_LINUX_BOOT_ENABLE
        .DDR_DEPTH_WORDS          (8388608),
        .DDR_ADDRESS_BASED_INDEX  (1'b1),
        .DDR_FAST_MODE            (1'b1),
`endif
        .SPI_READ_TIMEOUT_CYCLES  (SPI_READ_TIMEOUT_CYCLES),
        .ENABLE_SHARED_ARB        (1'b1),
        .ENABLE_QSPI_QUAD         (ENABLE_QSPI_QUAD)
        ,.ENABLE_DDR4_STATUS      (ENABLE_DDR4_STATUS)
        ,.ENABLE_DDR4_STATUS_FATAL(ENABLE_DDR4_STATUS_FATAL)
        ,.S0_DATA_WIDTH           (SOC_MAIN_DW)
        ,.DDR_SPEED_BIN           (DDR_SPEED_BIN)
    ) u_memory_subsystem (
        .clk          (clk),
        .por_n        (soc_por_n),
        .rst_n        (soc_rst_n),
        .mbist_mode   (mbist_mode),
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .scan_mode    (scan_mode),
        .scan_en      (scan_en),
`endif
        .spi_sclk     (mem_spi_sclk),
        .spi_cs_n     (mem_spi_cs_n),
        .spi_mosi     (mem_spi_mosi),
        .spi_miso     (spi_miso),
        .qspi_io_i    (qspi_io_sample),
        .qspi_io_o    (mem_qspi_io_o),
        .qspi_io_oe   (mem_qspi_io_oe),
        .spi_arb_grant          (mem_spi_grant),
        .spi_req                (mem_spi_req),
        .qspi_timeout_sticky     (qspi_timeout_sticky),
        .qspi_controller_present (qspi_controller_present),
        .ddr4_controller_present (ddr4_controller_present),
        .ddr4_init_done          (ddr4_init_done),
        .ddr4_training_done      (ddr4_training_done),
        .ddr4_fatal_error        (ddr4_fatal_error),
        .ddr4_ecc_correctable_error(ddr4_ecc_correctable_error),
        .ddr4_ecc_uncorrectable_error(ddr4_ecc_uncorrectable_error),
        .ddr4_error_code         (ddr4_error_code),
        .ddr4_cfg_psel           (ddr4_cfg_psel),
        .ddr4_cfg_penable        (ddr4_cfg_penable),
        .ddr4_cfg_pwrite         (ddr4_cfg_pwrite),
        .ddr4_cfg_paddr          (ddr4_cfg_paddr),
        .ddr4_cfg_pwdata         (ddr4_cfg_pwdata),
        .ddr4_cfg_prdata         (ddr4_cfg_prdata),
        .ddr4_cfg_pready         (ddr4_cfg_pready),
        .ddr4_cfg_pslverr        (ddr4_cfg_pslverr),
        .ddr4_self_refresh_active(ddr4_self_refresh_active),
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .ddr4_ctrl_irq           (ddr4_ctrl_irq),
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
        .ddr_par                 (ddr_par),
        .ddr_alert_n             (ddr_alert_n),
        .ddr_dq                  (ddr_dq),
        .ddr_dqs_t               (ddr_dqs_t),
        .ddr_dqs_c               (ddr_dqs_c),
        .ddr_dm_n                (ddr_dm_n),
`elsif SOC_USE_DFI_DDR_SUBSYS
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
        .ddr_dm_n                (ddr_dm_n),
`endif
        .coh_snoop_addr          (mem_coh_snoop_a),
        .coh_snoop_valid         (mem_coh_snoop_v),

        .s0_awid      (s0_awid),
        .s0_awaddr    (s0_awaddr),
        .s0_awlen     (s0_awlen),
        .s0_awsize    (s0_awsize),
        .s0_awburst   (s0_awburst),
        .s0_awlock    (s0_awlock),
        .s0_awcache   (s0_awcache),
        .s0_awprot    (s0_awprot),
        .s0_awvalid   (s0_awvalid),
        .s0_awready   (s0_awready),
        .s0_wdata     (s0_wdata),
        .s0_wstrb     (s0_wstrb),
        .s0_wlast     (s0_wlast),
        .s0_wvalid    (s0_wvalid),
        .s0_wready    (s0_wready),
        .s0_bid       (s0_bid),
        .s0_bresp     (s0_bresp),
        .s0_bvalid    (s0_bvalid),
        .s0_bready    (s0_bready),
        .s0_arid      (s0_arid),
        .s0_araddr    (s0_araddr),
        .s0_arlen     (s0_arlen),
        .s0_arsize    (s0_arsize),
        .s0_arburst   (s0_arburst),
        .s0_arlock    (s0_arlock),
        .s0_arcache   (s0_arcache),
        .s0_arprot    (s0_arprot),
        .s0_arvalid   (s0_arvalid),
        .s0_arready   (s0_arready),
        .s0_rid       (s0_rid),
        .s0_rdata     (s0_rdata),
        .s0_rresp     (s0_rresp),
        .s0_rlast     (s0_rlast),
        .s0_rvalid    (s0_rvalid),
        .s0_rready    (s0_rready),

        .s2_awid      (s2_awid),
        .s2_awaddr    (s2_awaddr),
        .s2_awlen     (s2_awlen),
        .s2_awsize    (s2_awsize),
        .s2_awburst   (s2_awburst),
        .s2_awlock    (s2_awlock),
        .s2_awcache   (s2_awcache),
        .s2_awprot    (s2_awprot),
        .s2_awvalid   (s2_awvalid),
        .s2_awready   (s2_awready),
        .s2_wdata     (s2_wdata),
        .s2_wstrb     (s2_wstrb),
        .s2_wlast     (s2_wlast),
        .s2_wvalid    (s2_wvalid),
        .s2_wready    (s2_wready),
        .s2_bid       (s2_bid),
        .s2_bresp     (s2_bresp),
        .s2_bvalid    (s2_bvalid),
        .s2_bready    (s2_bready),
        .s2_arid      (s2_arid),
        .s2_araddr    (s2_araddr),
        .s2_arlen     (s2_arlen),
        .s2_arsize    (s2_arsize),
        .s2_arburst   (s2_arburst),
        .s2_arlock    (s2_arlock),
        .s2_arcache   (s2_arcache),
        .s2_arprot    (s2_arprot),
        .s2_arvalid   (s2_arvalid),
        .s2_arready   (s2_arready),
        .s2_rid       (s2_rid),
        .s2_rdata     (s2_rdata),
        .s2_rresp     (s2_rresp),
        .s2_rlast     (s2_rlast),
        .s2_rvalid    (s2_rvalid),
        .s2_rready    (s2_rready),

        .s3_awid      (s3_awid),
        .s3_awaddr    (s3_awaddr),
        .s3_awlen     (s3_awlen),
        .s3_awsize    (s3_awsize),
        .s3_awburst   (s3_awburst),
        .s3_awlock    (s3_awlock),
        .s3_awcache   (s3_awcache),
        .s3_awprot    (s3_awprot),
        .s3_awvalid   (s3_awvalid),
        .s3_awready   (s3_awready),
        .s3_wdata     (s3_wdata),
        .s3_wstrb     (s3_wstrb),
        .s3_wlast     (s3_wlast),
        .s3_wvalid    (s3_wvalid),
        .s3_wready    (s3_wready),
        .s3_bid       (s3_bid),
        .s3_bresp     (s3_bresp),
        .s3_bvalid    (s3_bvalid),
        .s3_bready    (s3_bready),
        .s3_arid      (s3_arid),
        .s3_araddr    (s3_araddr),
        .s3_arlen     (s3_arlen),
        .s3_arsize    (s3_arsize),
        .s3_arburst   (s3_arburst),
        .s3_arlock    (s3_arlock),
        .s3_arcache   (s3_arcache),
        .s3_arprot    (s3_arprot),
        .s3_arvalid   (s3_arvalid),
        .s3_arready   (s3_arready),
        .s3_rid       (s3_rid),
        .s3_rdata     (s3_rdata),
        .s3_rresp     (s3_rresp),
        .s3_rlast     (s3_rlast),
        .s3_rvalid    (s3_rvalid),
        .s3_rready    (s3_rready),
        .s4_awid      (s4_awid),
        .s4_awaddr    (s4_awaddr),
        .s4_awlen     (s4_awlen),
        .s4_awsize    (s4_awsize),
        .s4_awburst   (s4_awburst),
        .s4_awlock    (s4_awlock),
        .s4_awcache   (s4_awcache),
        .s4_awprot    (s4_awprot),
        .s4_awvalid   (s4_awvalid),
        .s4_awready   (s4_awready),
        .s4_wdata     (s4_wdata),
        .s4_wstrb     (s4_wstrb),
        .s4_wlast     (s4_wlast),
        .s4_wvalid    (s4_wvalid),
        .s4_wready    (s4_wready),
        .s4_bid       (s4_bid),
        .s4_bresp     (s4_bresp),
        .s4_bvalid    (s4_bvalid),
        .s4_bready    (s4_bready),
        .s4_arid      (s4_arid),
        .s4_araddr    (s4_araddr),
        .s4_arlen     (s4_arlen),
        .s4_arsize    (s4_arsize),
        .s4_arburst   (s4_arburst),
        .s4_arlock    (s4_arlock),
        .s4_arcache   (s4_arcache),
        .s4_arprot    (s4_arprot),
        .s4_arvalid   (s4_arvalid),
        .s4_arready   (s4_arready),
        .s4_rid       (s4_rid),
        .s4_rdata     (s4_rdata),
        .s4_rresp     (s4_rresp),
        .s4_rlast     (s4_rlast),
        .s4_rvalid    (s4_rvalid),
        .s4_rready    (s4_rready)
    );

`ifndef SYNTHESIS
    // synopsys translate_off
    // VCS coverage off
    task preload_sram_hex;
        input [4095:0] hex_path;
        begin
            u_memory_subsystem.preload_sram_hex(hex_path);
        end
    endtask
    // VCS coverage on
    // synopsys translate_on
`endif

    wire uart_tx_int, uart_rts_n_int, uart_dtr_n_int;
    wire uart_rx_int, uart_cts_n_int, uart_dsr_n_int, uart_dcd_n_int, uart_ri_n_int;
    generate
        if (ENABLE_UART_PINS) begin : g_uart_pad_boundary
            uart_pad_wrapper u_uart_pad_wrapper (
                .enable(1'b1), .uart_tx_i(uart_tx_int), .uart_rts_n_i(uart_rts_n_int),
                .uart_dtr_n_i(uart_dtr_n_int), .uart_tx_pad(uart_tx),
                .uart_rts_n_pad(uart_rts_n), .uart_dtr_n_pad(uart_dtr_n),
                .uart_rx_pad(uart_rx), .uart_cts_n_pad(uart_cts_n),
                .uart_dsr_n_pad(uart_dsr_n), .uart_dcd_n_pad(uart_dcd_n),
                .uart_ri_n_pad(uart_ri_n), .uart_rx_o(uart_rx_int),
                .uart_cts_n_o(uart_cts_n_int), .uart_dsr_n_o(uart_dsr_n_int),
                .uart_dcd_n_o(uart_dcd_n_int), .uart_ri_n_o(uart_ri_n_int)
            );
        end else begin : g_uart_legacy_boundary
            assign uart_tx = uart_tx_int; assign uart_rts_n = uart_rts_n_int; assign uart_dtr_n = uart_dtr_n_int;
            assign uart_rx_int = 1'b1; assign uart_cts_n_int = 1'b0; assign uart_dsr_n_int = 1'b0;
            assign uart_dcd_n_int = 1'b0; assign uart_ri_n_int = 1'b1;
        end
    endgenerate

    soc_peripheral_subsystem #(
        .ENABLE_APB_FAULT_INJECTOR (ENABLE_APB_FAULT_INJECTOR),
        .ENABLE_QSPI_SHARED_ARB   (1'b1),
        .ENABLE_QSPI_QUAD         (ENABLE_QSPI_QUAD),
        .ENABLE_DUAL_CORE_IPI     (ENABLE_DUAL_CORE),
        .ENABLE_GATEWAY_PERIPHS   (ENABLE_GATEWAY_PERIPHS),
        .SPLIT_PAD_IF             (SPLIT_PAD_IF),
        .USE_EXT_SYS_RST          (1'b1)
    ) u_peripheral_subsystem (
        .clk          (clk),
        .rst_n        (soc_por_n),
        .sys_rst_n    (soc_rst_n),
        .scan_mode    (scan_mode),
        .gpio_pins    (gpio_pins),
        .gpio_in      (gpio_in),
        .gpio_out     (gpio_out),
        .gpio_oe      (gpio_oe),
        .uart_rx      (uart_rx_int), .uart_tx      (uart_tx_int),
        .uart_cts_n   (uart_cts_n_int), .uart_rts_n   (uart_rts_n_int),
        .uart_dsr_n   (uart_dsr_n_int), .uart_dtr_n   (uart_dtr_n_int),
        .uart_dcd_n   (uart_dcd_n_int), .uart_ri_n    (uart_ri_n_int),
        .cpu_int      (cpu_int),
        .vic_vec_id   (vic_vec_id),
        .tlb_inv_en   (tlb_inv_en),
        .tlb_inv_vpn2 (tlb_inv_vpn2),
        .tlb_inv_asid (tlb_inv_asid),
        .tlb_inv_scope(tlb_inv_scope),
        .tlb_inv_wired_floor(tlb_inv_wired_floor),
        .ipi_target_present(ipi_target_present),
        .ipi_ack_valid(ipi_ack_valid),
        .ipi_ack_target(ipi_ack_target),
        .ipi_ack_generation(ipi_ack_generation),
        .ipi_invalidate_valid(ipi_invalidate_valid),
        .ipi_invalidate_target(ipi_invalidate_target),
        .ipi_invalidate_generation(ipi_invalidate_generation),
        .ipi_invalidate_asid(ipi_invalidate_asid),
        .ipi_invalidate_vpn(ipi_invalidate_vpn),
        .ipi_invalidate_scope(ipi_invalidate_scope),
        .ipi_core1_ack_valid(ipi_core1_ack_valid),
        .ipi_core1_ack_target(ipi_core1_ack_target),
        .ipi_core1_ack_generation(ipi_core1_ack_generation),
        .ipi_core1_invalidate_valid(ipi_core1_invalidate_valid),
        .ipi_core1_invalidate_target(ipi_core1_invalidate_target),
        .ipi_core1_invalidate_generation(ipi_core1_invalidate_generation),
        .ipi_core1_invalidate_asid(ipi_core1_invalidate_asid),
        .ipi_core1_invalidate_vpn(ipi_core1_invalidate_vpn),
        .ipi_core1_invalidate_scope(ipi_core1_invalidate_scope),
        .core1_reset_req(core1_reset_req),
        .wdt_reset    (wdt_reset),
        .qspi_timeout_sticky     (qspi_timeout_sticky),
        .qspi_controller_present (qspi_controller_present),
        .ddr4_controller_present (ddr4_controller_present),
        .ddr4_init_done          (ddr4_init_done),
        .ddr4_training_done      (ddr4_training_done),
        .ddr4_fatal_error        (ddr4_fatal_error),
        .ddr4_ecc_correctable_error(ddr4_ecc_correctable_error),
        .ddr4_ecc_uncorrectable_error(ddr4_ecc_uncorrectable_error),
        .ddr4_error_code         (ddr4_error_code),
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .ddr4_ctrl_irq           (ddr4_ctrl_irq),
`endif
        .spi_miso     (spi_miso),
        .qspi_cmd_grant (qspi_cmd_grant),
        .spi_sclk     (qspi_cmd_sclk),
        .spi_cs_n     (qspi_cmd_cs_n),
        .spi_mosi     (qspi_cmd_mosi),
        .qspi_io_i    (qspi_io_sample),
        .qspi_io_o    (qspi_cmd_io_o),
        .qspi_io_oe   (qspi_cmd_io_oe),
        .qspi_active  (qspi_cmd_active),
        .qspi_cmd_req (qspi_cmd_req),
        .perf_cycle_count(perf_cycle_count),
        .perf_retire_count(perf_retire_count),
        .perf_icache_miss_count(perf_icache_miss_count),
        .perf_dcache_miss_count(perf_dcache_miss_count),
        .perf_branch_mispredict_count(perf_branch_mispredict_count),
        .perf_mdu_stall_count(perf_mdu_stall_count),
        .c1_perf_cycle_count(c1_perf_cycle_count),
        .c1_perf_retire_count(c1_perf_retire_count),
        .c1_perf_icache_miss_count(c1_perf_icache_miss_count),
        .c1_perf_dcache_miss_count(c1_perf_dcache_miss_count),
        .c1_perf_branch_mispredict_count(c1_perf_branch_mispredict_count),
        .c1_perf_mdu_stall_count(c1_perf_mdu_stall_count),

        .s_awid       (s1_awid),
        .s_awaddr     (s1_awaddr),
        .s_awlen      (s1_awlen),
        .s_awsize     (s1_awsize),
        .s_awburst    (s1_awburst),
        .s_awlock     (s1_awlock),
        .s_awcache    (s1_awcache),
        .s_awprot     (s1_awprot),
        .s_awvalid    (s1_awvalid),
        .s_awready    (s1_awready),
        .s_wdata      (s1_wdata),
        .s_wstrb      (s1_wstrb),
        .s_wlast      (s1_wlast),
        .s_wvalid     (s1_wvalid),
        .s_wready     (s1_wready),
        .s_bid        (s1_bid),
        .s_bresp      (s1_bresp),
        .s_bvalid     (s1_bvalid),
        .s_bready     (s1_bready),
        .s_arid       (s1_arid),
        .s_araddr     (s1_araddr),
        .s_arlen      (s1_arlen),
        .s_arsize     (s1_arsize),
        .s_arburst    (s1_arburst),
        .s_arlock     (s1_arlock),
        .s_arcache    (s1_arcache),
        .s_arprot     (s1_arprot),
        .s_arvalid    (s1_arvalid),
        .s_arready    (s1_arready),
        .s_rid        (s1_rid),
        .s_rdata      (s1_rdata),
        .s_rresp      (s1_rresp),
        .s_rlast      (s1_rlast),
        .s_rvalid     (s1_rvalid),
        .s_rready     (s1_rready),

        .m_awid       (m2_awid),
        .m_awaddr     (m2_awaddr),
        .m_awlen      (m2_awlen),
        .m_awsize     (m2_awsize),
        .m_awburst    (m2_awburst),
        .m_awlock     (m2_awlock),
        .m_awcache    (m2_awcache),
        .m_awprot     (m2_awprot),
        .m_awvalid    (m2_awvalid),
        .m_awready    (m2_awready),
        .m_wdata      (m2_wdata),
        .m_wstrb      (m2_wstrb),
        .m_wlast      (m2_wlast),
        .m_wvalid     (m2_wvalid),
        .m_wready     (m2_wready),
        .m_bid        (m2_bid),
        .m_bresp      (m2_bresp),
        .m_bvalid     (m2_bvalid),
        .m_bready     (m2_bready),
        .m_arid       (m2_arid),
        .m_araddr     (m2_araddr),
        .m_arlen      (m2_arlen),
        .m_arsize     (m2_arsize),
        .m_arburst    (m2_arburst),
        .m_arlock     (m2_arlock),
        .m_arcache    (m2_arcache),
        .m_arprot     (m2_arprot),
        .m_arvalid    (m2_arvalid),
        .m_arready    (m2_arready),
        .m_rid        (m2_rid),
        .m_rdata      (m2_rdata),
        .m_rresp      (m2_rresp),
        .m_rlast      (m2_rlast),
        .m_rvalid     (m2_rvalid),
        .m_rready     (m2_rready),

        .smp_ipi_irq_c1       (smp_ipi_irq_c1),
        .smp_ext_irq_c1       (smp_ext_irq_c1),
        .smp_core1_soft_reset (smp_core1_soft_reset),
        .smp_core1_release    (smp_core1_release),
        .i2c_scl_i            (i2c_scl_i),
        .i2c_scl_o            (i2c_scl_o),
        .i2c_scl_oen          (i2c_scl_oen),
        .i2c_sda_i            (i2c_sda_i),
        .i2c_sda_o            (i2c_sda_o),
        .i2c_sda_oen          (i2c_sda_oen),
        .eth_mdc              (eth_mdc),
        .eth_mdio_o           (eth_mdio_o),
        .eth_mdio_oen         (eth_mdio_oen),
        .eth_mdio_i           (eth_mdio_i),
        .rmii_ref_clk         (rmii_ref_clk),
        .rmii_txen            (rmii_txen),
        .rmii_txd             (rmii_txd),
        .rmii_crs_dv          (rmii_crs_dv),
        .rmii_rxd             (rmii_rxd),
        .ddr4_cfg_psel        (ddr4_cfg_psel),
        .ddr4_cfg_penable     (ddr4_cfg_penable),
        .ddr4_cfg_pwrite      (ddr4_cfg_pwrite),
        .ddr4_cfg_paddr       (ddr4_cfg_paddr),
        .ddr4_cfg_pwdata      (ddr4_cfg_pwdata),
        .ddr4_cfg_prdata      (ddr4_cfg_prdata),
        .ddr4_cfg_pready      (ddr4_cfg_pready),
        .ddr4_cfg_pslverr     (ddr4_cfg_pslverr),
        .fabric_timeout_irq   (fabric_timeout_irq),
        .efuse_jtag_lock      (efuse_jtag_lock_w)
    );

    soc_debug_subsystem u_debug_subsystem (
        .clk             (clk),
        .rst_n           (soc_rst_n),
        .scan_mode       (scan_mode),
        .efuse_jtag_lock (efuse_jtag_lock_w),
        .tck          (tck),
        .trst_n       (trst_n),
        .tms          (tms),
        .tdi          (tdi),
        .tdo          (tdo),

        .m_awid       (jtag_awid),
        .m_awaddr     (jtag_awaddr),
        .m_awlen      (jtag_awlen),
        .m_awsize     (jtag_awsize),
        .m_awburst    (jtag_awburst),
        .m_awlock     (jtag_awlock),
        .m_awcache    (jtag_awcache),
        .m_awprot     (jtag_awprot),
        .m_awvalid    (jtag_awvalid),
        .m_awready    (jtag_awready),
        .m_wdata      (jtag_wdata),
        .m_wstrb      (jtag_wstrb),
        .m_wlast      (jtag_wlast),
        .m_wvalid     (jtag_wvalid),
        .m_wready     (jtag_wready),
        .m_bid        (jtag_bid),
        .m_bresp      (jtag_bresp),
        .m_bvalid     (jtag_bvalid),
        .m_bready     (jtag_bready),

        .m_arid       (jtag_arid),
        .m_araddr     (jtag_araddr),
        .m_arlen      (jtag_arlen),
        .m_arsize     (jtag_arsize),
        .m_arburst    (jtag_arburst),
        .m_arlock     (jtag_arlock),
        .m_arcache    (jtag_arcache),
        .m_arprot     (jtag_arprot),
        .m_arvalid    (jtag_arvalid),
        .m_arready    (jtag_arready),
        .m_rid        (jtag_rid),
        .m_rdata      (jtag_rdata),
        .m_rresp      (jtag_rresp),
        .m_rlast      (jtag_rlast),
        .m_rvalid     (jtag_rvalid),
        .m_rready     (jtag_rready)
    );

endmodule
