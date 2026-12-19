// =============================================================================
// File Name: soc_chip_top.v
// Design:    Commercial ASIC Tape-Out Chip Top-Level Wrapper (Dual-Core Gateway)
// Description:
//   Pure-synthesizable ASIC top-level wrapper for the Dual-Core MIPS32r2
//   Gateway SoC SKU:
//     - Defaults to Dual-Core SMP (`ENABLE_DUAL_CORE = 1'b1`) + Gateway I2C &
//       100M RMII Ethernet MAC (`ENABLE_GATEWAY_PERIPHS = 1'b1`) + Commercial
//       x40 SECDED DDR4 IP (`SOC_USE_COMMERCIAL_DDR4_IP`, DDR4-1600 @ 200 MHz
//       dfi_clk) + Product Boot ROM / MMU / BPU.
//     - Instantiates Foundry-replaceable IO Pad Ring cells (`pad_in`, `pad_out`,
//       `pad_bidir`, `pad_od`) at the chip boundary (`SPLIT_PAD_IF = 1'b1`),
//       eliminating all internal tristate buses inside SoC core logic.
//     - Wires Watchdog hardware reset (`wdt_reset_out`), dedicated JTAG `trst_n`
//       and `tck`, `pll_bypass`, `mbist_mode`, and full DFT `scan_mode` /
//       `scan_en` / `dft_cg_en` clock-gating & async-reset bypasses.
// =============================================================================

`include "soc_config.vh"

module soc_chip_top #(
    parameter ENABLE_DUAL_CORE            = 1'b1,
    parameter ENABLE_VEIC                 = 1'b0,
    parameter ENABLE_HARDWARE_WALKER      = 1'b0,
    parameter [31:0] HARDWARE_WALKER_PTBR = 32'd0,
    parameter ENABLE_QSPI_QUAD            = 1'b0
) (
    // Primary Reference Clock & Active-Low Power-On Reset
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pll_bypass,
    output wire        pll_lock_pad,

    // External 32-bit Bidirectional GPIO Pads
    inout  wire [31:0] gpio_pins,

    // External UART / Modem Pads
    input  wire        uart_rx,
    output wire        uart_tx,
    input  wire        uart_cts_n,
    output wire        uart_rts_n,
    input  wire        uart_dsr_n,
    output wire        uart_dtr_n,
    input  wire        uart_dcd_n,
    input  wire        uart_ri_n,

    // External SPI / QSPI Flash Pads
    output wire        spi_sclk,
    output wire        spi_cs_n,
    output wire        spi_mosi,
    input  wire        spi_miso,
    inout  wire [3:0]  qspi_io,

    // External IEEE 1149.1 / EJTAG & DFT / MBIST Collar Pads
    input  wire        tck,
    input  wire        trst_n,
    input  wire        tms,
    input  wire        tdi,
    output wire        tdo,
    input  wire        scan_mode,
    input  wire        scan_en,
    input  wire        dft_cg_en,
    input  wire        mbist_mode,

`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    // External DDR4 x40 + ECC + PAR + ALERT_n Pads (Commercial DDR4 IP + N28 PHY Macro)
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
`else
    // External DDR4 x16 Pads (legacy vendor DFI PHY wrapper)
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

    // External I2C True Open-Drain Bidirectional Pads
    inout  wire        i2c_scl,
    inout  wire        i2c_sda,

    // External Ethernet MDIO Bidirectional Pad & 50 MHz RMII Pads
    output wire        eth_mdc,
    inout  wire        eth_mdio,
    input  wire        rmii_ref_clk,
    output wire        rmii_txen,
    output wire [1:0]  rmii_txd,
    input  wire        rmii_crs_dv,
    input  wire [1:0]  rmii_rxd
);

    // =========================================================================
    // 1. Foundry IO Pad Ring Boundary (`rtl/io/pad_cells.v`)
    // =========================================================================
    wire clk_c, rst_n_c, pll_bypass_c;
    wire pll_lock_i;
    pad_in  u_pad_clk        (.pad(clk),        .c(clk_c));
    pad_in  u_pad_rst_n      (.pad(rst_n),      .c(rst_n_c));
    pad_in  u_pad_pll_bypass (.pad(pll_bypass), .c(pll_bypass_c));
    pad_out u_pad_pll_lock   (.i(pll_lock_i),   .pad(pll_lock_pad));

    wire [31:0] gpio_in_c, gpio_out_c, gpio_oe_c;
    genvar gp;
    generate
        for (gp = 0; gp < 32; gp = gp + 1) begin : g_pad_gpio
            pad_bidir u_pad_gpio (
                .pad (gpio_pins[gp]),
                .i   (gpio_out_c[gp]),
                .oe  (gpio_oe_c[gp]),
                .c   (gpio_in_c[gp])
            );
        end
    endgenerate

    wire uart_rx_c, uart_cts_n_c, uart_dsr_n_c, uart_dcd_n_c, uart_ri_n_c;
    wire uart_tx_c, uart_rts_n_c, uart_dtr_n_c;
    pad_in  u_pad_uart_rx    (.pad(uart_rx),    .c(uart_rx_c));
    pad_out u_pad_uart_tx    (.i(uart_tx_c),    .pad(uart_tx));
    pad_in  u_pad_uart_cts_n (.pad(uart_cts_n), .c(uart_cts_n_c));
    pad_out u_pad_uart_rts_n (.i(uart_rts_n_c), .pad(uart_rts_n));
    pad_in  u_pad_uart_dsr_n (.pad(uart_dsr_n), .c(uart_dsr_n_c));
    pad_out u_pad_uart_dtr_n (.i(uart_dtr_n_c), .pad(uart_dtr_n));
    pad_in  u_pad_uart_dcd_n (.pad(uart_dcd_n), .c(uart_dcd_n_c));
    pad_in  u_pad_uart_ri_n  (.pad(uart_ri_n),  .c(uart_ri_n_c));

    wire spi_sclk_c, spi_cs_n_c, spi_mosi_c, spi_miso_c;
    wire [3:0] qspi_in_c, qspi_out_c, qspi_oe_c;
    pad_out u_pad_spi_sclk (.i(spi_sclk_c),  .pad(spi_sclk));
    pad_out u_pad_spi_cs_n (.i(spi_cs_n_c),  .pad(spi_cs_n));
    pad_out u_pad_spi_mosi (.i(spi_mosi_c),  .pad(spi_mosi));
    pad_in  u_pad_spi_miso (.pad(spi_miso),  .c(spi_miso_c));
    generate
        for (gp = 0; gp < 4; gp = gp + 1) begin : g_pad_qspi
            pad_bidir u_pad_qspi_io (
                .pad (qspi_io[gp]),
                .i   (qspi_out_c[gp]),
                .oe  (qspi_oe_c[gp]),
                .c   (qspi_in_c[gp])
            );
        end
    endgenerate

    wire tck_c, trst_n_c, tms_c, tdi_c, tdo_c;
    wire scan_mode_c, scan_en_c, dft_cg_en_c, mbist_mode_c;
    pad_in  u_pad_tck        (.pad(tck),        .c(tck_c));
    pad_in  u_pad_trst_n     (.pad(trst_n),     .c(trst_n_c));
    pad_in  u_pad_tms        (.pad(tms),        .c(tms_c));
    pad_in  u_pad_tdi        (.pad(tdi),        .c(tdi_c));
    pad_out u_pad_tdo        (.i(tdo_c),        .pad(tdo));
    pad_in  u_pad_scan_mode  (.pad(scan_mode),  .c(scan_mode_c));
    pad_in  u_pad_scan_en    (.pad(scan_en),    .c(scan_en_c));
    pad_in  u_pad_dft_cg_en  (.pad(dft_cg_en),  .c(dft_cg_en_c));
    pad_in  u_pad_mbist_mode (.pad(mbist_mode), .c(mbist_mode_c));

    wire i2c_scl_i_c, i2c_scl_o_c, i2c_scl_oen_c;
    wire i2c_sda_i_c, i2c_sda_o_c, i2c_sda_oen_c;
    pad_od u_pad_i2c_scl (
        .pad (i2c_scl),
        .i   (i2c_scl_o_c),
        .oen (i2c_scl_oen_c),
        .c   (i2c_scl_i_c)
    );
    pad_od u_pad_i2c_sda (
        .pad (i2c_sda),
        .i   (i2c_sda_o_c),
        .oen (i2c_sda_oen_c),
        .c   (i2c_sda_i_c)
    );

    wire eth_mdc_c, eth_mdio_o_c, eth_mdio_oen_c, eth_mdio_i_c;
    wire rmii_ref_clk_c, rmii_txen_c, rmii_crs_dv_c;
    wire [1:0] rmii_txd_c, rmii_rxd_c;
    pad_out   u_pad_eth_mdc      (.i(eth_mdc_c), .pad(eth_mdc));
    pad_bidir u_pad_eth_mdio     (.pad(eth_mdio), .i(eth_mdio_o_c), .oe(~eth_mdio_oen_c), .c(eth_mdio_i_c));
    pad_in    u_pad_rmii_ref_clk (.pad(rmii_ref_clk), .c(rmii_ref_clk_c));
    pad_out   u_pad_rmii_txen    (.i(rmii_txen_c),    .pad(rmii_txen));
    pad_out   u_pad_rmii_txd0    (.i(rmii_txd_c[0]),  .pad(rmii_txd[0]));
    pad_out   u_pad_rmii_txd1    (.i(rmii_txd_c[1]),  .pad(rmii_txd[1]));
    pad_in    u_pad_rmii_crs_dv  (.pad(rmii_crs_dv),  .c(rmii_crs_dv_c));
    pad_in    u_pad_rmii_rxd0    (.pad(rmii_rxd[0]),  .c(rmii_rxd_c[0]));
    pad_in    u_pad_rmii_rxd1    (.pad(rmii_rxd[1]),  .c(rmii_rxd_c[1]));

    // =========================================================================
    // 2. DFT-Aware Clock, PLL, ICG, Watchdog & AASD Reset Controller
    // =========================================================================
    wire chip_wdt_reset;
    wire chip_sys_clk_root;
    wire chip_periph_clk_root;
    wire chip_cpu_clk_g;
    wire chip_periph_clk_g;
    wire chip_dma_clk_g;
    wire chip_ddr_clk_g;
    wire chip_sys_rst_n;
    wire chip_periph_rst_n;
    wire chip_tck_rst_n;
    wire _unused_clk_rst = ^{chip_periph_clk_root, chip_cpu_clk_g, chip_periph_clk_g,
                             chip_dma_clk_g, chip_ddr_clk_g, chip_periph_rst_n, chip_tck_rst_n};

    soc_clk_rst_ctrl #(
        .SIM_LOCK_CYCLES (4)
    ) u_clk_rst_ctrl (
        .ref_clk           (clk_c),
        .pclk_ext          (clk_c),
        .tck               (clk_c),
        .por_n             (rst_n_c),
        .soft_rst_n        (1'b1),
        .wdt_rst_n         (~chip_wdt_reset),
        .jtag_rst_n        (1'b1),
        .pll_bypass        (pll_bypass_c),
        .pll_fb_div        (8'd1),
        .pll_sys_div       (4'd1),
        .pll_periph_div    (4'd2),
        .cpu_clk_en_req    (1'b1),
        .periph_clk_en_req (1'b1),
        .dma_clk_en_req    (1'b1),
        .ddr_clk_en_req    (1'b1),
        .scan_en           (scan_mode_c | scan_en_c | dft_cg_en_c),
        .pll_lock          (pll_lock_i),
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

    // Single AASD POR root enters u_soc.u_soc_por_sync directly (gated by PLL lock
    // in functional mode, bypassed in scan mode) so WDT.STATUS & boot_status preserve
    // reboot cause with zero cascaded reset synchronizers and zero intra-domain RDCs.
    wire chip_por_pre_n = scan_mode_c ? rst_n_c : (rst_n_c & (pll_bypass_c | pll_lock_i));
    wire _unused_chip_sys_rst = chip_sys_rst_n;

    // =========================================================================
    // 3. Dual-Core Gateway SoC Core Instance
    // =========================================================================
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
    wire        _unused_ext = ^{ext_awready, ext_wready, ext_bid, ext_bresp, ext_bvalid,
                                ext_arready, ext_rid, ext_rdata, ext_rresp, ext_rlast, ext_rvalid};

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
        .ENABLE_GATEWAY_PERIPHS    (1'b1),
        .SPLIT_PAD_IF              (1'b1),
        .DDR_SPEED_BIN             (1600)
    ) u_soc (
        .clk           (chip_sys_clk_root),
        .por_n         (chip_por_pre_n),
        .rst_n         (rst_n_c),
        .scan_mode     (scan_mode_c),
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .scan_en       (scan_en_c),
`endif
        .mbist_mode    (mbist_mode_c),
        .wdt_reset_out (chip_wdt_reset),

        .gpio_pins     (),
        .gpio_in       (gpio_in_c),
        .gpio_out      (gpio_out_c),
        .gpio_oe       (gpio_oe_c),

        .uart_rx       (uart_rx_c),
        .uart_tx       (uart_tx_c),
        .uart_cts_n    (uart_cts_n_c),
        .uart_rts_n    (uart_rts_n_c),
        .uart_dsr_n    (uart_dsr_n_c),
        .uart_dtr_n    (uart_dtr_n_c),
        .uart_dcd_n    (uart_dcd_n_c),
        .uart_ri_n     (uart_ri_n_c),

        .spi_sclk      (spi_sclk_c),
        .spi_cs_n      (spi_cs_n_c),
        .spi_mosi      (spi_mosi_c),
        .spi_miso      (spi_miso_c),
        .qspi_io       (),
        .qspi_io_in    (qspi_in_c),
        .qspi_io_out   (qspi_out_c),
        .qspi_io_oen_p (qspi_oe_c),

        .tck           (tck_c),
        .trst_n        (trst_n_c),
        .tms           (tms_c),
        .tdi           (tdi_c),
        .tdo           (tdo_c),

`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .ddr_ck_t      (ddr_ck_t),
        .ddr_ck_c      (ddr_ck_c),
        .ddr_cke       (ddr_cke),
        .ddr_cs_n      (ddr_cs_n),
        .ddr_act_n     (ddr_act_n),
        .ddr_addr      (ddr_addr),
        .ddr_ba        (ddr_ba),
        .ddr_bg        (ddr_bg),
        .ddr_odt       (ddr_odt),
        .ddr_reset_n   (ddr_reset_n),
        .ddr_par       (ddr_par),
        .ddr_alert_n   (ddr_alert_n),
        .ddr_dq        (ddr_dq),
        .ddr_dqs_t     (ddr_dqs_t),
        .ddr_dqs_c     (ddr_dqs_c),
        .ddr_dm_n      (ddr_dm_n),
`elsif SOC_USE_DFI_DDR_SUBSYS
        .ddr_ck_t      (ddr_ck_t),
        .ddr_ck_c      (ddr_ck_c),
        .ddr_cke       (ddr_cke),
        .ddr_cs_n      (ddr_cs_n),
        .ddr_act_n     (ddr_act_n),
        .ddr_addr      (ddr_addr),
        .ddr_ba        (ddr_ba),
        .ddr_bg        (ddr_bg),
        .ddr_odt       (ddr_odt),
        .ddr_reset_n   (ddr_reset_n),
        .ddr_dq        (ddr_dq),
        .ddr_dqs_t     (ddr_dqs_t),
        .ddr_dqs_c     (ddr_dqs_c),
        .ddr_dm_n      (ddr_dm_n),
`endif

        .ext_awid      (4'd0),
        .ext_awaddr    (32'd0),
        .ext_awlen     (8'd0),
        .ext_awsize    (3'd0),
        .ext_awburst   (2'd0),
        .ext_awlock    (2'd0),
        .ext_awcache   (4'd0),
        .ext_awprot    (3'd0),
        .ext_awvalid   (1'b0),
        .ext_awready   (ext_awready),
        .ext_wdata     (32'd0),
        .ext_wstrb     (4'd0),
        .ext_wlast     (1'b0),
        .ext_wvalid    (1'b0),
        .ext_wready    (ext_wready),
        .ext_bid       (ext_bid),
        .ext_bresp     (ext_bresp),
        .ext_bvalid    (ext_bvalid),
        .ext_bready    (1'b1),
        .ext_arid      (4'd0),
        .ext_araddr    (32'd0),
        .ext_arlen     (8'd0),
        .ext_arsize    (3'd0),
        .ext_arburst   (2'd0),
        .ext_arlock    (2'd0),
        .ext_arcache   (4'd0),
        .ext_arprot    (3'd0),
        .ext_arvalid   (1'b0),
        .ext_arready   (ext_arready),
        .ext_rid       (ext_rid),
        .ext_rdata     (ext_rdata),
        .ext_rresp     (ext_rresp),
        .ext_rlast     (ext_rlast),
        .ext_rvalid    (ext_rvalid),
        .ext_rready    (1'b1),

        .i2c_scl_i     (i2c_scl_i_c),
        .i2c_scl_o     (i2c_scl_o_c),
        .i2c_scl_oen   (i2c_scl_oen_c),
        .i2c_sda_i     (i2c_sda_i_c),
        .i2c_sda_o     (i2c_sda_o_c),
        .i2c_sda_oen   (i2c_sda_oen_c),
        .eth_mdc       (eth_mdc_c),
        .eth_mdio_o    (eth_mdio_o_c),
        .eth_mdio_oen  (eth_mdio_oen_c),
        .eth_mdio_i    (eth_mdio_i_c),
        .rmii_ref_clk  (rmii_ref_clk_c),
        .rmii_txen     (rmii_txen_c),
        .rmii_txd      (rmii_txd_c),
        .rmii_crs_dv   (rmii_crs_dv_c),
        .rmii_rxd      (rmii_rxd_c)
    );

endmodule
