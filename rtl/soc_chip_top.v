// =============================================================================
// File Name: soc_chip_top.v
// Design:    Pure-Synthesizable Product Chip Top-Level Wrapper (WP5)
// Description:
//   Product chip top exporting all external pins (GPIO, UART, SPI/QSPI, JTAG,
//   and external DDR4 x16 pins). Requires `SOC_USE_DFI_DDR_SUBSYS` (enabled by
//   filelists/synth.f and chip-top gates) so that S3 connects to the pure-
//   synthesizable ddr_subsys_wrapper (axi_ddr4_dfi_controller +
//   ddr4_phy_wrapper blackbox) with zero internal behavioral memory models.
//   Legacy soc_top remains as a simulation-compatible wrapper during transition.
// =============================================================================

`include "soc_config.vh"

module soc_chip_top #(
`ifdef SOC_ENABLE_DUAL_CORE
    parameter ENABLE_DUAL_CORE       = 1'b1,
`else
    parameter ENABLE_DUAL_CORE       = 1'b0,
`endif
    parameter ENABLE_VEIC            = 1'b0,
    parameter ENABLE_HARDWARE_WALKER = 1'b0,
    parameter [31:0] HARDWARE_WALKER_PTBR = 32'd0,
    parameter ENABLE_QSPI_QUAD       = 1'b0
) (
    input  wire        clk,
    input  wire        rst_n,

    // External GPIO Pins
    inout  wire [31:0] gpio_pins,

    // External UART / Modem Pins
    input  wire        uart_rx,
    output wire        uart_tx,
    input  wire        uart_cts_n,
    output wire        uart_rts_n,
    input  wire        uart_dsr_n,
    output wire        uart_dtr_n,
    input  wire        uart_dcd_n,
    input  wire        uart_ri_n,

    // External SPI / QSPI Flash Pins
    output wire        spi_sclk,
    output wire        spi_cs_n,
    output wire        spi_mosi,
    input  wire        spi_miso,
    inout  wire [3:0]  qspi_io,

    // External JTAG & DFT Pins
    input  wire        tck,
    input  wire        tms,
    input  wire        tdi,
    output wire        tdo,
    input  wire        scan_mode,
    input  wire        dft_cg_en,

    // External DDR4 x16 Pins (connected to off-chip DRAM / vendor PHY pads)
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

    // External I2C Open-Drain Pad Pins (v2.0 Gateway)
    input  wire        i2c_scl_i,
    output wire        i2c_scl_o,
    output wire        i2c_scl_oen,
    input  wire        i2c_sda_i,
    output wire        i2c_sda_o,
    output wire        i2c_sda_oen,

    // External Ethernet MDIO & 50 MHz RMII Pins (v2.0 Gateway)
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

    wire        ext_awready;
    wire        ext_wready;
    wire [3:0]  ext_bid;
    wire [1:0]  ext_bresp;
    wire        ext_bvalid;
    wire        ext_arready;
    wire [3:0]  ext_rid;
    wire [31:0] ext_rdata;
    wire [1:0]  ext_rresp;
    wire        ext_rlast;
    wire        ext_rvalid;

    // DFT-ready clock & reset aggregation (scan_mode bypasses internal soft resets and forces ICG open)
    wire chip_pll_lock;
    wire chip_sys_clk_root;
    wire chip_periph_clk_root;
    wire chip_cpu_clk_g;
    wire chip_periph_clk_g;
    wire chip_dma_clk_g;
    wire chip_ddr_clk_g;
    wire chip_sys_rst_n;
    wire chip_periph_rst_n;
    wire chip_tck_rst_n;

    soc_clk_rst_ctrl #(
        .SIM_LOCK_CYCLES (4)
    ) u_clk_rst_ctrl (
        .ref_clk           (clk),
        .pclk_ext          (clk),
        .tck               (clk),
        .por_n             (rst_n),
        .soft_rst_n        (1'b1),
        .wdt_rst_n         (1'b1),
        .jtag_rst_n        (1'b1),
        .pll_bypass        (1'b1),
        .pll_fb_div        (8'd1),
        .pll_sys_div       (4'd1),
        .pll_periph_div    (4'd2),
        .cpu_clk_en_req    (1'b1),
        .periph_clk_en_req (1'b1),
        .dma_clk_en_req    (1'b1),
        .ddr_clk_en_req    (1'b1),
        .scan_en           (scan_mode | dft_cg_en),
        .pll_lock          (chip_pll_lock),
        .sys_clk_root      (chip_sys_clk_root),
        .periph_clk_root   (chip_periph_clk_root),
        .cpu_clk_g         (chip_cpu_clk_g),
        .periph_clk_g      (chip_periph_clk_g),
        .dma_clk_g         (chip_dma_clk_g),
        .ddr_clk_g         (chip_ddr_clk_g),
        .sys_rst_n         (chip_sys_rst_n),
        .periph_rst_n      (chip_periph_rst_n),
        .tck_rst_n         (chip_tck_rst_n)
    );

    wire soc_core_rst_n = scan_mode ? rst_n : chip_sys_rst_n;

    mips_soc_impl #(
        .ENABLE_EXT_AXI_MASTER     (1'b0),
        .ENABLE_DUAL_CORE          (ENABLE_DUAL_CORE),
        .ENABLE_APB_FAULT_INJECTOR (1'b0),
        .ENABLE_VEIC               (ENABLE_VEIC),
        .ENABLE_FLASH_IMAGE_MODEL  (1'b0),
        .ENABLE_DDR4_STATUS        (1'b1),
        .ENABLE_DDR4_STATUS_FATAL  (1'b0),
        .ENABLE_HARDWARE_WALKER    (ENABLE_HARDWARE_WALKER),
        .HARDWARE_WALKER_PTBR      (HARDWARE_WALKER_PTBR),
        .ENABLE_UART_PINS          (1'b1),
        .SPI_READ_TIMEOUT_CYCLES   (512),
        .ENABLE_QSPI_QUAD          (ENABLE_QSPI_QUAD),
        .ENABLE_GATEWAY_PERIPHS    (1'b1)
    ) u_soc (
        .clk          (chip_sys_clk_root),
        .rst_n        (soc_core_rst_n),

        .gpio_pins    (gpio_pins),

        .uart_rx      (uart_rx),
        .uart_tx      (uart_tx),
        .uart_cts_n   (uart_cts_n),
        .uart_rts_n   (uart_rts_n),
        .uart_dsr_n   (uart_dsr_n),
        .uart_dtr_n   (uart_dtr_n),
        .uart_dcd_n   (uart_dcd_n),
        .uart_ri_n    (uart_ri_n),

        .spi_sclk     (spi_sclk),
        .spi_cs_n     (spi_cs_n),
        .spi_mosi     (spi_mosi),
        .spi_miso     (spi_miso),
        .qspi_io      (qspi_io),

        .tck          (tck),
        .tms          (tms),
        .tdi          (tdi),
        .tdo          (tdo),

`ifdef SOC_USE_DFI_DDR_SUBSYS
        .ddr_ck_t     (ddr_ck_t),
        .ddr_ck_c     (ddr_ck_c),
        .ddr_cke      (ddr_cke),
        .ddr_cs_n     (ddr_cs_n),
        .ddr_act_n    (ddr_act_n),
        .ddr_addr     (ddr_addr),
        .ddr_ba       (ddr_ba),
        .ddr_bg       (ddr_bg),
        .ddr_odt      (ddr_odt),
        .ddr_reset_n  (ddr_reset_n),
        .ddr_dq       (ddr_dq),
        .ddr_dqs_t    (ddr_dqs_t),
        .ddr_dqs_c    (ddr_dqs_c),
        .ddr_dm_n     (ddr_dm_n),
`endif

        .ext_awid     (4'd0),
        .ext_awaddr   (32'd0),
        .ext_awlen    (8'd0),
        .ext_awsize   (3'd0),
        .ext_awburst  (2'd0),
        .ext_awlock   (2'd0),
        .ext_awcache  (4'd0),
        .ext_awprot   (3'd0),
        .ext_awvalid  (1'b0),
        .ext_awready  (ext_awready),
        .ext_wdata    (32'd0),
        .ext_wstrb    (4'd0),
        .ext_wlast    (1'b0),
        .ext_wvalid   (1'b0),
        .ext_wready   (ext_wready),
        .ext_bid      (ext_bid),
        .ext_bresp    (ext_bresp),
        .ext_bvalid   (ext_bvalid),
        .ext_bready   (1'b1),
        .ext_arid     (4'd0),
        .ext_araddr   (32'd0),
        .ext_arlen    (8'd0),
        .ext_arsize   (3'd0),
        .ext_arburst  (2'd0),
        .ext_arlock   (2'd0),
        .ext_arcache  (4'd0),
        .ext_arprot   (3'd0),
        .ext_arvalid  (1'b0),
        .ext_arready  (ext_arready),
        .ext_rid      (ext_rid),
        .ext_rdata    (ext_rdata),
        .ext_rresp    (ext_rresp),
        .ext_rlast    (ext_rlast),
        .ext_rvalid   (ext_rvalid),
        .ext_rready   (1'b1),

        .i2c_scl_i    (i2c_scl_i),
        .i2c_scl_o    (i2c_scl_o),
        .i2c_scl_oen  (i2c_scl_oen),
        .i2c_sda_i    (i2c_sda_i),
        .i2c_sda_o    (i2c_sda_o),
        .i2c_sda_oen  (i2c_sda_oen),
        .eth_mdc      (eth_mdc),
        .eth_mdio_o   (eth_mdio_o),
        .eth_mdio_oen (eth_mdio_oen),
        .eth_mdio_i   (eth_mdio_i),
        .rmii_ref_clk (rmii_ref_clk),
        .rmii_txen    (rmii_txen),
        .rmii_txd     (rmii_txd),
        .rmii_crs_dv  (rmii_crs_dv),
        .rmii_rxd     (rmii_rxd)
    );

endmodule
