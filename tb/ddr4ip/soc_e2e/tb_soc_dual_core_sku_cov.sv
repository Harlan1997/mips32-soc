// =============================================================================
// Module: tb_soc_dual_core_sku_cov
// Description:
//   Single uncoupled Commercial Dual-Core Gateway ASIC SKU (`soc_chip_top`)
//   compile-once verification & coverage harness.
//   Supports multiple Boot ROM workloads via `+BOOT_ROM_HEX=...` and safe
//   plusarg/banner-triggered external chip-pad stimulus:
//     - DFT collar pad bypass check (pre-boot)
//     - External `ddr_alert_n` pulse (`[CPU] TRIGGER_ALERT_N`)
//     - External I2C open-drain slave responder (`+ENABLE_I2C_SLAVE=1`)
//     - External MDIO Clause-22 PHY responder (reads return 0x782D)
//     - External RMII 50 MHz pad loopback (`[CPU] TRIGGER_RMII_EXT` / `OFF`)
//     - External UART RX byte + modem toggles (`[CPU] TRIGGER_UART_RX`)
//     - External GPIO pin drive (`[CPU] TRIGGER_GPIO`)
//     - External EJTAG TAP master (`[CPU] TRIGGER_EJTAG`, `TRIGGER_EJTAG_LOCKED`)
//     - Optional WDT reboot allowance (`+ALLOW_WDT_REBOOT=1`)
// =============================================================================

`timescale 1ns/1ps

module tb_soc_dual_core_sku_cov;

    logic clk          = 1'b0;
    logic rmii_ref_clk = 1'b0;
    logic rst_n        = 1'b0;
    logic pll_bypass   = 1'b0;
    logic scan_mode    = 1'b1;
    logic scan_en      = 1'b1;
    logic dft_cg_en    = 1'b0;
    logic mbist_mode   = 1'b0;

    always #1.25 clk = ~clk;           // 400 MHz ref -> PLL /2 -> 200 MHz sys/dfi_clk
    always #10.0 rmii_ref_clk = ~rmii_ref_clk; // 50 MHz RMII

    wire        pll_lock_pad;
    wire [31:0] gpio_pins;
    logic [31:0] tb_gpio_drv_val = 32'h0;
    logic        tb_gpio_drv_en  = 1'b0;
    genvar gi;
    generate
        for (gi = 0; gi < 32; gi = gi + 1) begin : g_gpio_drv
            assign (weak1, weak0) gpio_pins[gi] = tb_gpio_drv_en ? tb_gpio_drv_val[gi] : 1'b1;
        end
    endgenerate
    tri1 [3:0]  qspi_io;
    logic [3:0] tb_qspi_drv_val = 4'h0;
    logic       tb_qspi_drv_en  = 1'b0;
    generate
        for (gi = 0; gi < 4; gi = gi + 1) begin : g_qspi_drv
            assign (weak1, weak0) qspi_io[gi] = tb_qspi_drv_en ? tb_qspi_drv_val[gi] : 1'b1;
        end
    endgenerate

    logic       tb_uart_rx    = 1'b1;
    logic       tb_uart_cts_n = 1'b0;
    logic       tb_uart_dsr_n = 1'b0;
    logic       tb_uart_dcd_n = 1'b0;
    logic       tb_uart_ri_n  = 1'b1;
    wire        uart_tx, uart_rts_n, uart_dtr_n;

    wire        spi_sclk, spi_cs_n, spi_mosi;
    logic       tb_spi_miso = 1'b1;

    logic       tb_tck    = 1'b0;
    logic       tb_trst_n = 1'b0;
    logic       tb_tms    = 1'b1;
    logic       tb_tdi    = 1'b1;
    wire        tdo;

    tri1        i2c_scl, i2c_sda;
    logic       i2c_slv_scl_oe = 1'b0;
    logic       i2c_slv_sda_oe = 1'b0;
    assign i2c_scl = i2c_slv_scl_oe ? 1'b0 : 1'bz;
    assign i2c_sda = i2c_slv_sda_oe ? 1'b0 : 1'bz;

    wire        eth_mdc;
    tri1        eth_mdio;
    logic       mdio_phy_oe  = 1'b0;
    logic       mdio_phy_val = 1'b1;
    assign eth_mdio = mdio_phy_oe ? mdio_phy_val : 1'bz;

    wire        rmii_txen;
    wire [1:0]  rmii_txd;
    logic       tb_rmii_ext_loop  = 1'b0;
    logic       tb_rmii_false_sfd = 1'b0;
    wire        rmii_crs_dv_in = tb_rmii_false_sfd ? 1'b1  : (tb_rmii_ext_loop ? rmii_txen : 1'b0);
    wire [1:0]  rmii_rxd_in    = tb_rmii_false_sfd ? 2'b01 : (tb_rmii_ext_loop ? rmii_txd  : 2'b00);

    // External x40 DDR4 + ECC + PAR + ALERT_n
    wire        ddr_ck_t, ddr_ck_c, ddr_cke, ddr_cs_n, ddr_act_n;
    wire [16:0] ddr_addr;
    wire [1:0]  ddr_ba, ddr_bg;
    wire        ddr_odt, ddr_reset_n, ddr_par;
    wire        dram_alert_n;
    logic       tb_force_alert_low = 1'b0;
    wire        ddr_alert_n = dram_alert_n & (~tb_force_alert_low);
    wire [4:0]  ddr_dm_n;
    wire [39:0] ddr_dq;
    wire [4:0]  ddr_dqs_t, ddr_dqs_c;

    // Single frozen Dual-Core Gateway ASIC SKU (`soc_chip_top`)
    soc_chip_top #(
        .ENABLE_DUAL_CORE       (1'b1),
        .ENABLE_VEIC            (1'b0),
        .ENABLE_HARDWARE_WALKER (1'b0),
        .ENABLE_QSPI_QUAD       (1'b0)
    ) u_chip (
        .clk          (clk),
        .rst_n        (rst_n),
        .pll_bypass   (pll_bypass),
        .pll_lock_pad (pll_lock_pad),

        .gpio_pins    (gpio_pins),

        .uart_rx      (tb_uart_rx),
        .uart_tx      (uart_tx),
        .uart_cts_n   (tb_uart_cts_n),
        .uart_rts_n   (uart_rts_n),
        .uart_dsr_n   (tb_uart_dsr_n),
        .uart_dtr_n   (uart_dtr_n),
        .uart_dcd_n   (tb_uart_dcd_n),
        .uart_ri_n    (tb_uart_ri_n),

        .spi_sclk     (spi_sclk),
        .spi_cs_n     (spi_cs_n),
        .spi_mosi     (spi_mosi),
        .spi_miso     (tb_spi_miso),
        .qspi_io      (qspi_io),

        .tck          (tb_tck),
        .trst_n       (tb_trst_n),
        .tms          (tb_tms),
        .tdi          (tb_tdi),
        .tdo          (tdo),
        .scan_mode    (scan_mode),
        .scan_en      (scan_en),
        .dft_cg_en    (dft_cg_en),
        .mbist_mode   (mbist_mode),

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
        .ddr_par      (ddr_par),
        .ddr_alert_n  (ddr_alert_n),
        .ddr_dq       (ddr_dq),
        .ddr_dqs_t    (ddr_dqs_t),
        .ddr_dqs_c    (ddr_dqs_c),
        .ddr_dm_n     (ddr_dm_n),

        .i2c_scl      (i2c_scl),
        .i2c_sda      (i2c_sda),
        .eth_mdc      (eth_mdc),
        .eth_mdio     (eth_mdio),
        .rmii_ref_clk (rmii_ref_clk),
        .rmii_txen    (rmii_txen),
        .rmii_txd     (rmii_txd),
        .rmii_crs_dv  (rmii_crs_dv_in),
        .rmii_rxd     (rmii_rxd_in)
    );

    ddr4_jedec_dram_model #(
        .DQ_WIDTH     (40),
        .DM_WIDTH     (5),
        .NUM_RANKS    (1),
        .BG_WIDTH     (2),
        .BA_WIDTH     (2),
        .ROW_WIDTH    (16),
        .COL_WIDTH    (10),
        .CHECK_TIMING (1),
        .VERBOSE      (0)
    ) u_dram (
        .ddr_ck_t    (ddr_ck_t),
        .ddr_ck_c    (ddr_ck_c),
        .ddr_cke     (ddr_cke),
        .ddr_cs_n    (ddr_cs_n),
        .ddr_act_n   (ddr_act_n),
        .ddr_addr    (ddr_addr),
        .ddr_ba      (ddr_ba),
        .ddr_bg      (ddr_bg),
        .ddr_odt     (ddr_odt),
        .ddr_reset_n (ddr_reset_n),
        .ddr_par     (ddr_par),
        .ddr_dq      (ddr_dq),
        .ddr_dqs_t   (ddr_dqs_t),
        .ddr_dqs_c   (ddr_dqs_c),
        .ddr_dm_n    (ddr_dm_n),
        .ddr_alert_n (dram_alert_n)
    );

    ddr4_jedec_sva #(
        .NUM_RANKS (1),
        .BG_WIDTH  (2),
        .BA_WIDTH  (2),
        .ROW_WIDTH (16)
    ) u_jedec_sva (
        .ddr_ck_t    (ddr_ck_t),
        .ddr_ck_c    (ddr_ck_c),
        .ddr_cke     (ddr_cke),
        .ddr_cs_n    (ddr_cs_n),
        .ddr_act_n   (ddr_act_n),
        .ddr_addr    (ddr_addr),
        .ddr_ba      (ddr_ba),
        .ddr_bg      (ddr_bg),
        .ddr_odt     (ddr_odt),
        .ddr_reset_n (ddr_reset_n)
    );

    dfi4_protocol_sva #(
        .PHY_DQ_W  (40),
        .PHY_DM_W  (5),
        .NUM_RANKS (1),
        .BG_WIDTH  (2),
        .BA_WIDTH  (2)
    ) u_dfi_sva (
        .dfi_clk              (u_chip.chip_sys_clk_root),
        .dfi_rst_n            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n && !scan_mode),
        .dfi_address          (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_address),
        .dfi_bank             (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_bank),
        .dfi_bg               (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_bg),
        .dfi_act_n            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_act_n),
        .dfi_ras_n            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ras_n),
        .dfi_cas_n            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cas_n),
        .dfi_we_n             (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_we_n),
        .dfi_cs_n             (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cs_n),
        .dfi_cke              (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cke),
        .dfi_odt              (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_odt),
        .dfi_reset_n          (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_reset_n),
        .dfi_wrdata_en        (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_wrdata_en),
        .dfi_wrdata           (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_wrdata),
        .dfi_wrdata_mask      (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_wrdata_mask),
        .dfi_rddata_en        (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_rddata_en),
        .dfi_rddata           (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_rddata),
        .dfi_rddata_valid     (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_rddata_valid),
        .dfi_init_start       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_init_start),
        .dfi_init_complete    (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_init_complete),
        .dfi_ctrlupd_req      (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ctrlupd_req),
        .dfi_ctrlupd_ack      (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ctrlupd_ack),
        .dfi_phyupd_req       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_phyupd_req),
        .dfi_phyupd_type      (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_phyupd_type),
        .dfi_phyupd_ack       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_phyupd_ack),
        .dfi_lp_ctrl_req      (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_ctrl_req),
        .dfi_lp_data_req      (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_data_req),
        .dfi_lp_wakeup        (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_wakeup),
        .dfi_lp_ack           (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_ack),
        .dfi_dram_clk_disable (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_dram_clk_disable),
        .dfi_parity_in        (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_parity_in),
        .dfi_alert_n          (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_alert_n)
    );

    soc_sku_protocol_sva u_soc_proto_sva (
        .clk                   (u_chip.chip_sys_clk_root),
        .rst_n                 (u_chip.u_soc.soc_rst_n && !scan_mode),

        // AXI4 S0 SRAM
        .s0_awid               (u_chip.u_soc.u_soc_fabric.s0_awid),
        .s0_awaddr             (u_chip.u_soc.u_soc_fabric.s0_awaddr),
        .s0_awlen              (u_chip.u_soc.u_soc_fabric.s0_awlen),
        .s0_awsize             (u_chip.u_soc.u_soc_fabric.s0_awsize),
        .s0_awburst            (u_chip.u_soc.u_soc_fabric.s0_awburst),
        .s0_awvalid            (u_chip.u_soc.u_soc_fabric.s0_awvalid),
        .s0_awready            (u_chip.u_soc.u_soc_fabric.s0_awready),
        .s0_wdata              (u_chip.u_soc.u_soc_fabric.s0_wdata),
        .s0_wstrb              (u_chip.u_soc.u_soc_fabric.s0_wstrb),
        .s0_wlast              (u_chip.u_soc.u_soc_fabric.s0_wlast),
        .s0_wvalid             (u_chip.u_soc.u_soc_fabric.s0_wvalid),
        .s0_wready             (u_chip.u_soc.u_soc_fabric.s0_wready),
        .s0_bid                (u_chip.u_soc.u_soc_fabric.s0_bid),
        .s0_bresp              (u_chip.u_soc.u_soc_fabric.s0_bresp),
        .s0_bvalid             (u_chip.u_soc.u_soc_fabric.s0_bvalid),
        .s0_bready             (u_chip.u_soc.u_soc_fabric.s0_bready),
        .s0_arid               (u_chip.u_soc.u_soc_fabric.s0_arid),
        .s0_araddr             (u_chip.u_soc.u_soc_fabric.s0_araddr),
        .s0_arlen              (u_chip.u_soc.u_soc_fabric.s0_arlen),
        .s0_arsize             (u_chip.u_soc.u_soc_fabric.s0_arsize),
        .s0_arburst            (u_chip.u_soc.u_soc_fabric.s0_arburst),
        .s0_arvalid            (u_chip.u_soc.u_soc_fabric.s0_arvalid),
        .s0_arready            (u_chip.u_soc.u_soc_fabric.s0_arready),
        .s0_rid                (u_chip.u_soc.u_soc_fabric.s0_rid),
        .s0_rdata              (u_chip.u_soc.u_soc_fabric.s0_rdata),
        .s0_rresp              (u_chip.u_soc.u_soc_fabric.s0_rresp),
        .s0_rlast              (u_chip.u_soc.u_soc_fabric.s0_rlast),
        .s0_rvalid             (u_chip.u_soc.u_soc_fabric.s0_rvalid),
        .s0_rready             (u_chip.u_soc.u_soc_fabric.s0_rready),

        // AXI4 S3 L2 / DDR4
        .s3_awid               (u_chip.u_soc.u_soc_fabric.s3_awid),
        .s3_awaddr             (u_chip.u_soc.u_soc_fabric.s3_awaddr),
        .s3_awlen              (u_chip.u_soc.u_soc_fabric.s3_awlen),
        .s3_awsize             (u_chip.u_soc.u_soc_fabric.s3_awsize),
        .s3_awburst            (u_chip.u_soc.u_soc_fabric.s3_awburst),
        .s3_awvalid            (u_chip.u_soc.u_soc_fabric.s3_awvalid),
        .s3_awready            (u_chip.u_soc.u_soc_fabric.s3_awready),
        .s3_wdata              (u_chip.u_soc.u_soc_fabric.s3_wdata),
        .s3_wstrb              (u_chip.u_soc.u_soc_fabric.s3_wstrb),
        .s3_wlast              (u_chip.u_soc.u_soc_fabric.s3_wlast),
        .s3_wvalid             (u_chip.u_soc.u_soc_fabric.s3_wvalid),
        .s3_wready             (u_chip.u_soc.u_soc_fabric.s3_wready),
        .s3_bid                (u_chip.u_soc.u_soc_fabric.s3_bid),
        .s3_bresp              (u_chip.u_soc.u_soc_fabric.s3_bresp),
        .s3_bvalid             (u_chip.u_soc.u_soc_fabric.s3_bvalid),
        .s3_bready             (u_chip.u_soc.u_soc_fabric.s3_bready),
        .s3_arid               (u_chip.u_soc.u_soc_fabric.s3_arid),
        .s3_araddr             (u_chip.u_soc.u_soc_fabric.s3_araddr),
        .s3_arlen              (u_chip.u_soc.u_soc_fabric.s3_arlen),
        .s3_arsize             (u_chip.u_soc.u_soc_fabric.s3_arsize),
        .s3_arburst            (u_chip.u_soc.u_soc_fabric.s3_arburst),
        .s3_arvalid            (u_chip.u_soc.u_soc_fabric.s3_arvalid),
        .s3_arready            (u_chip.u_soc.u_soc_fabric.s3_arready),
        .s3_rid                (u_chip.u_soc.u_soc_fabric.s3_rid),
        .s3_rdata              (u_chip.u_soc.u_soc_fabric.s3_rdata),
        .s3_rresp              (u_chip.u_soc.u_soc_fabric.s3_rresp),
        .s3_rlast              (u_chip.u_soc.u_soc_fabric.s3_rlast),
        .s3_rvalid             (u_chip.u_soc.u_soc_fabric.s3_rvalid),
        .s3_rready             (u_chip.u_soc.u_soc_fabric.s3_rready),

        // Dual-Core SCU MESI
        .scu_c0_req_valid      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_valid),
        .scu_c0_req_ready      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_ready),
        .scu_c0_req_cmd        (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_cmd),
        .scu_c0_req_addr       (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_addr),
        .scu_c0_resp_valid     (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_resp_valid),
        .scu_c0_resp_from_peer (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_resp_from_peer),
        .scu_c1_req_valid      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_valid),
        .scu_c1_req_ready      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_ready),
        .scu_c1_req_cmd        (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_cmd),
        .scu_c1_req_addr       (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_addr),
        .scu_c1_resp_valid     (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_resp_valid),
        .scu_c1_resp_from_peer (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_resp_from_peer),
        .scu_c0_snp_valid      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_snp_valid),
        .scu_c1_snp_valid      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_snp_valid),
        .c0_ll_valid           (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.ll_reservation_valid),
        .c0_ll_line            (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.ll_reservation_addr[31:5]),
        .c0_snoop_valid        (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.coh_snoop_valid),
        .c0_snoop_line         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.coh_snoop_addr_phys[31:5]),
        .c0_exc_flush          (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.exception_flush),
        .c1_in_reset           (!u_chip.u_soc.g_dual_core.core1_rst_n),
        .c1_ll_valid           (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.ll_reservation_valid),
        .c1_ll_line            (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.ll_reservation_addr[31:5]),
        .c1_snoop_valid        (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.coh_snoop_valid),
        .c1_snoop_line         (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.coh_snoop_addr_phys[31:5]),
        .c1_exc_flush          (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.exception_flush),

        // AXI4 M1 & M5 Master A3.2.1 Payload Stability
        .m1_awid               (u_chip.u_soc.m1_awid),
        .m1_awaddr             (u_chip.u_soc.m1_awaddr),
        .m1_awlen              (u_chip.u_soc.m1_awlen),
        .m1_awsize             (u_chip.u_soc.m1_awsize),
        .m1_awburst            (u_chip.u_soc.m1_awburst),
        .m1_awvalid            (u_chip.u_soc.m1_awvalid),
        .m1_awready            (u_chip.u_soc.m1_awready),
        .m1_arid               (u_chip.u_soc.m1_arid),
        .m1_araddr             (u_chip.u_soc.m1_araddr),
        .m1_arlen              (u_chip.u_soc.m1_arlen),
        .m1_arsize             (u_chip.u_soc.m1_arsize),
        .m1_arburst            (u_chip.u_soc.m1_arburst),
        .m1_arvalid            (u_chip.u_soc.m1_arvalid),
        .m1_arready            (u_chip.u_soc.m1_arready),
        .m5_arid               (u_chip.u_soc.fx_arid),
        .m5_araddr             (u_chip.u_soc.fx_araddr),
        .m5_arlen              (u_chip.u_soc.fx_arlen),
        .m5_arsize             (u_chip.u_soc.fx_arsize),
        .m5_arburst            (u_chip.u_soc.fx_arburst),
        .m5_arvalid            (u_chip.u_soc.fx_arvalid),
        .m5_arready            (u_chip.u_soc.fx_arready),

        // 4-Way WB L2 Cache
        .l2_state              (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.state),
        .l2_req_uncached       (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.req_uncached),
        .l2_way_hit_vec        (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.way_hit_vec),
        .l2_m_wvalid           (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.m_wvalid),
        .l2_m_wlast            (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.m_wlast),
        .l2_line_beat          (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.line_beat),

        // APB3 Bridge
        .apb_psel              (u_chip.u_soc.u_peripheral_subsystem.apb_psel),
        .apb_penable           (u_chip.u_soc.u_peripheral_subsystem.apb_penable),
        .apb_pwrite            (u_chip.u_soc.u_peripheral_subsystem.apb_pwrite),
        .apb_paddr             (u_chip.u_soc.u_peripheral_subsystem.apb_paddr),
        .apb_pwdata            (u_chip.u_soc.u_peripheral_subsystem.apb_pwdata)
    );

    logic i2c_stretching = 1'b0;

    soc_sku_functional_cov u_func_cov (
        .ref_clk               (clk),
        .sys_clk               (u_chip.chip_sys_clk_root),
        .rst_n_pad             (rst_n),
        .sys_rst_n             (u_chip.u_soc.soc_rst_n),

        // 1. DFT / Clock / Reset Pins
        .pll_bypass            (pll_bypass),
        .pll_lock_pad          (pll_lock_pad),
        .scan_mode             (scan_mode),
        .scan_en               (scan_en),
        .dft_cg_en             (dft_cg_en),
        .mbist_mode            (mbist_mode),
        .trst_n                (tb_trst_n),
        .chip_wdt_reset        (u_chip.chip_wdt_reset),

        // 2. Dual-Core CPU Privilege, Exceptions, MDU & Interrupts
        .c0_cp0_status         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status),
        .c0_debug_mode         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.ejtag_debug_mode),
        .c0_wb_exc_req         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_req),
        .c0_wb_exc_code        (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_code),
        .c0_wb_bd              (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.except_bd),
        .c0_mdu_issue          (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.issue_valid),
        .c0_mdu_op             (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.op),
        .c0_mdu_busy           (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.busy),
        .c0_mdu_flush          (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_ex_stage.u_mips_mdu.flush),

        .c1_rst_n              (u_chip.u_soc.g_dual_core.core1_rst_n),
        .c1_cp0_status         (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_status),
        .c1_debug_mode         (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.ejtag_debug_mode),
        .c1_wb_exc_req         (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.except_req),
        .c1_wb_exc_code        (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.except_code),
        .c1_mdu_issue          (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_ex_stage.u_mips_mdu.issue_valid),
        .c1_mdu_op             (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_ex_stage.u_mips_mdu.op),
        .c1_ext_int            (u_chip.u_soc.g_dual_core.u_core1.ext_int[2:0]),

        // 3. Dual-Core SCU MESI & Dual 4-Way WB L2
        .scu_c0_req_valid      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_valid),
        .scu_c0_req_ready      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_ready),
        .scu_c0_req_cmd        (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_req_cmd),
        .scu_c0_resp_valid     (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_resp_valid),
        .scu_c0_resp_from_peer (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c0_resp_from_peer),
        .scu_c1_req_valid      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_valid),
        .scu_c1_req_ready      (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_ready),
        .scu_c1_req_cmd        (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_req_cmd),
        .scu_c1_resp_valid     (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_resp_valid),
        .scu_c1_resp_from_peer (u_chip.u_soc.g_scu_mesi.u_scu_mesi.c1_resp_from_peer),
        .c0_dcache_state       (u_chip.u_soc.u_core_subsystem.u_core.g_blocking.u_dcache.state),
        .c1_dcache_state       (u_chip.u_soc.g_dual_core.u_core1.u_core1.g_blocking.u_dcache.state),
        .c0_sc_aborted         (u_chip.u_soc.u_core_subsystem.u_core.g_blocking.u_dcache.sc_aborted ||
                                (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.ll_reservation_valid &&
                                 !u_chip.u_soc.u_core_subsystem.u_core.u_cpu.exception_flush &&
                                 u_chip.u_soc.u_core_subsystem.u_core.u_cpu.coh_snoop_valid &&
                                 (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.ll_reservation_addr[31:5] ==
                                  u_chip.u_soc.u_core_subsystem.u_core.u_cpu.coh_snoop_addr_phys[31:5]))),
        .c1_sc_aborted         (u_chip.u_soc.g_dual_core.u_core1.u_core1.g_blocking.u_dcache.sc_aborted ||
                                (u_chip.u_soc.g_dual_core.core1_rst_n &&
                                 u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.ll_reservation_valid &&
                                 !u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.exception_flush &&
                                 u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.coh_snoop_valid &&
                                 (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.ll_reservation_addr[31:5] ==
                                  u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.coh_snoop_addr_phys[31:5]))),
        .sram_l2_state         (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.state),
        .sram_l2_uncached      (u_chip.u_soc.u_memory_subsystem.u_l2_cache.u_impl.req_uncached),
        .ddr_l2_state          (u_chip.u_soc.u_memory_subsystem.u_ddr_l2_cache.u_impl.state),
        .ddr_l2_uncached       (u_chip.u_soc.u_memory_subsystem.u_ddr_l2_cache.u_impl.req_uncached),

        // 4. Dual-Core MMU, 64-Entry JTLB, uTLB, Context Allocators & IPI
        .c0_tlb_op             (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.tlb_op),
        .c0_tlb_probe_hit      (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.tlb_probe_hit),
        .c0_tlb_probe_multi    (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.tlb_probe_multi_hit),
        .c0_pagemask           (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_pagemask_mask),
        .c0_utlb_i_hit         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.u_micro_tlb.i_hit),
        .c0_utlb_d_hit         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.u_micro_tlb.d_hit),
        .c1_tlb_op             (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.tlb_op),
        .c1_tlb_probe_hit      (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.tlb_probe_hit),
        .c1_tlb_probe_multi    (u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.tlb_probe_multi_hit),
        .tlb_inv_en            (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.inv_en),
        .tlb_inv_scope         (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_cp0.u_mips_tlb.inv_scope),
        .mmu_ctx_asid_event    (u_chip.u_soc.u_peripheral_subsystem.u_apb_mmu_context_status.event_r),
        .mmu_ctx_root_event    (u_chip.u_soc.u_peripheral_subsystem.u_apb_mmu_context_status.root_event_r),
        .mmu_ctx_page_event    (u_chip.u_soc.u_peripheral_subsystem.u_apb_mmu_context_status.page_event_r),
        .mmu_ipi0_status       (u_chip.u_soc.u_peripheral_subsystem.g_dual_core_ipi.u_apb_mmu_ipi_status.status_r),
        .mmu_ipi1_status       (u_chip.u_soc.u_peripheral_subsystem.g_dual_core_ipi.u_apb_mmu_ipi_core1_status.status_r),
        .core1_reset_req       (u_chip.u_soc.u_peripheral_subsystem.g_dual_core_ipi.u_apb_mmu_ipi_status.core1_reset_req),

        // 5. 6x6 AXI4 Crossbar, Snoop Queues & Hardware RAS Guard
        .xbar_m_arvalid        (u_chip.u_soc.u_soc_fabric.u_xbar.m_arvalid),
        .xbar_m_awvalid        (u_chip.u_soc.u_soc_fabric.u_xbar.m_awvalid),
        .xbar_s_arvalid        (u_chip.u_soc.u_soc_fabric.u_xbar.s_arvalid),
        .xbar_s_awvalid        (u_chip.u_soc.u_soc_fabric.u_xbar.s_awvalid),
        .xbar_dec_rvalid       (u_chip.u_soc.u_soc_fabric.u_xbar.dec_rvalid),
        .xbar_dec_bvalid       (u_chip.u_soc.u_soc_fabric.u_xbar.dec_bvalid),
        .s2_timeout_irq        (u_chip.u_soc.u_soc_fabric.s2_timeout_irq),
        .mem_p0_v              (u_chip.u_soc.mem_p0_v),
        .mem_p1_v              (u_chip.u_soc.mem_p1_v),
        .jtag_snoop_push       (u_chip.u_soc.jtag_push),

        // 6. Commercial DDR4 Controller, SECDED ECC & Digital PHY
        .dfi_cs_n              (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cs_n),
        .dfi_act_n             (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_act_n),
        .dfi_ras_n             (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ras_n),
        .dfi_cas_n             (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cas_n),
        .dfi_we_n              (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_we_n),
        .dfi_bg                (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_bg),
        .dfi_bank              (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_bank),
        .ddr_sr_active         (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.st_sr_active),
        .ddr_pd_active         (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.st_pd_active),
        .ddr_alert_low         (!ddr_alert_n),
        .ddr_map_mode          (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.cfg_map_mode),
        .ddr_page_policy       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.cfg_page_policy),
        .ddr_fe_rr_state       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.u_axi_fe.rr_state),
        .ddr_fe_wr_state       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.u_axi_fe.wr_state),
        .ddr_ecc_sbe           (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.u_ecc.sbe_detected),
        .ddr_ecc_dbe           (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.u_ecc.dbe_detected),
        .ddr_scrub_en          (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_ctrl.cfg_scrub_en),
        .phy_train_stage       (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_phy.sts_train_stage),
        .phy_train_done        (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_phy.sts_train_done),
        .phy_bist_done         (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_phy.sts_bist_done),
        .phy_bist_pass         (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.u_phy.sts_bist_pass),

        // 7. Commercial Gateway Peripherals, Security, PMU & EJTAG TAP
        .rmii_txen             (rmii_txen),
        .rmii_crs_dv           (rmii_crs_dv_in),
        .eth_int_src           (u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_eth_mac.int_source[7:0]),
        .eth_mdc               (eth_mdc),
        .qspi_arb_owner        (u_chip.u_soc.u_qspi_shared_pin_arbiter.owner_r),
        .qspi_arb_wait         (u_chip.u_soc.u_peripheral_subsystem.u_qspi_apb_integration.arbiter_wait),
        .dma_ch_busy           ({u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.busy_r[3],
                                 u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.busy_r[2],
                                 u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.busy_r[1],
                                 u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.busy_r[0]}),
        .dma_sg_active         (u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.sg_mode_r[0] ||
                                u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.sg_mode_r[1] ||
                                u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.sg_mode_r[2] ||
                                u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.sg_mode_r[3]),
        .dma_any_err           (u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.err_r[0] ||
                                u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.err_r[1] ||
                                u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.err_r[2] ||
                                u_chip.u_soc.u_peripheral_subsystem.u_apb_dma.err_r[3]),
        .i2c_sr_rxack          (u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_i2c.sr_rxack),
        .i2c_sr_al             (u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_i2c.sr_al),
        .i2c_sr_tip            (u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_i2c.sr_tip),
        .i2c_SlaveStretch      (i2c_stretching),
        .uart_tx_busy          (!u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.lsr_temt),
        .uart_rx_valid         (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.lsr[0]),
        .uart_par_err          (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.lsr[2]),
        .uart_loop_en          (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.mcr_r[4]),
        .crypto_aes_done       (u_chip.u_soc.u_peripheral_subsystem.u_crypto.aes_done),
        .crypto_sha_done       (u_chip.u_soc.u_peripheral_subsystem.u_crypto.sha_done),
        .crypto_cg_en          (u_chip.u_soc.u_peripheral_subsystem.pmu_periph_cg_en[7]),
        .efuse_jtag_lock       (u_chip.u_soc.u_peripheral_subsystem.efuse_jtag_lock),
        .efuse_pslverr         (u_chip.u_soc.u_peripheral_subsystem.efuse_pslverr),
        .pmu_c0_clk_en         (u_chip.u_soc.u_peripheral_subsystem.pmu_c0_clk_en),
        .pmu_c1_clk_en         (u_chip.u_soc.u_peripheral_subsystem.pmu_c1_clk_en),
        .ejtag_auth_unlocked   (u_chip.u_soc.u_debug_subsystem.u_jtag_debug_top.auth_unlocked),
        .ejtag_m_req           (u_chip.u_soc.u_debug_subsystem.m_arvalid || u_chip.u_soc.u_debug_subsystem.m_awvalid)
    );

    // -------------------------------------------------------------------------
    // Plusarg Configuration
    // -------------------------------------------------------------------------
    string       expect_banner    = "DDR4IP_DUAL_CORE_SMP: PASS";
    int unsigned max_sim_cycles   = 500_000;
    int          check_smp_cnts   = 1;
    int          enable_i2c_slv   = 0;
    int          allow_wdt_reboot = 0;

    initial begin
        void'($value$plusargs("EXPECT_BANNER=%s", expect_banner));
        void'($value$plusargs("MAX_CYCLES=%d", max_sim_cycles));
        void'($value$plusargs("CHECK_SMP_COUNTERS=%d", check_smp_cnts));
        void'($value$plusargs("ENABLE_I2C_SLAVE=%d", enable_i2c_slv));
        void'($value$plusargs("ALLOW_WDT_REBOOT=%d", allow_wdt_reboot));
    end

    // -------------------------------------------------------------------------
    // External I2C Open-Drain Slave Responder (Addr 0x50 ACK, 0x51 NACK, Stretch)
    // -------------------------------------------------------------------------
    logic       i2c_active     = 1'b0;
    logic       i2c_is_addr    = 1'b1;
    logic       i2c_is_read    = 1'b0;
    logic       i2c_addr_ok    = 1'b0;
    logic       i2c_did_stretch= 1'b0;
    int         i2c_bit_cnt    = 0;
    int         i2c_rd_idx     = 0;
    logic [7:0] i2c_shreg      = 8'h00;
    logic [7:0] i2c_rd_bytes [0:1] = '{8'hA5, 8'h5A};
    logic       i2c_scl_prev   = 1'b1;
    logic       i2c_sda_prev   = 1'b1;

    always @(posedge u_chip.chip_sys_clk_root) begin
        if (enable_i2c_slv && rst_n && !scan_mode) begin
            // START condition: SDA falls while SCL high
            if (i2c_scl && i2c_scl_prev && i2c_sda_prev && !i2c_sda) begin
                i2c_active     <= 1'b1;
                i2c_is_addr    <= 1'b1;
                i2c_is_read    <= 1'b0;
                i2c_addr_ok    <= 1'b0;
                i2c_bit_cnt    <= 0;
                i2c_slv_sda_oe <= 1'b0;
            end
            // STOP condition: SDA rises while SCL high
            else if (i2c_scl && i2c_scl_prev && !i2c_sda_prev && i2c_sda) begin
                i2c_active     <= 1'b0;
                i2c_slv_sda_oe <= 1'b0;
            end else if (i2c_active) begin
                // Rising edge of SCL: sample incoming bit
                if (i2c_scl && !i2c_scl_prev) begin
                    if (i2c_bit_cnt < 8) begin
                        i2c_shreg   <= {i2c_shreg[6:0], i2c_sda};
                        i2c_bit_cnt <= i2c_bit_cnt + 1;
                    end else begin
                        // End of ACK bit
                        i2c_bit_cnt <= 0;
                        if (i2c_is_addr) begin
                            i2c_is_addr <= 1'b0;
                            if (i2c_shreg[7:1] == 7'h50) begin
                                i2c_addr_ok <= 1'b1;
                                i2c_is_read <= i2c_shreg[0];
                            end else begin
                                i2c_addr_ok <= 1'b0;
                                i2c_is_read <= 1'b0;
                            end
                        end else if (i2c_is_read && i2c_addr_ok) begin
                            i2c_rd_idx <= i2c_rd_idx + 1;
                        end
                    end
                end
                // Falling edge of SCL: drive ACK or read byte
                if (!i2c_scl && i2c_scl_prev) begin
                    if (i2c_bit_cnt == 8) begin
                        if (i2c_is_addr) begin
                            i2c_slv_sda_oe <= (i2c_shreg[7:1] == 7'h50);
                        end else if (!i2c_is_read) begin
                            i2c_slv_sda_oe <= i2c_addr_ok;
                        end else begin
                            i2c_slv_sda_oe <= 1'b0; // master drives ACK/NACK
                        end
                    end else if (i2c_is_read && i2c_addr_ok) begin
                        logic [7:0] cur_b;
                        cur_b = i2c_rd_bytes[i2c_rd_idx & 1];
                        i2c_slv_sda_oe <= ~cur_b[7 - i2c_bit_cnt];
                    end else begin
                        i2c_slv_sda_oe <= 1'b0;
                    end
                    // Inject one brief slave clock-stretch on first ACK
                    if (!i2c_did_stretch && i2c_bit_cnt == 8 && i2c_is_addr) begin
                        i2c_did_stretch <= 1'b1;
                        i2c_stretching  <= 1'b1;
                        i2c_slv_scl_oe  <= 1'b1;
                        fork
                            begin
                                repeat (8) @(posedge u_chip.chip_sys_clk_root);
                                i2c_slv_scl_oe <= 1'b0;
                                i2c_stretching <= 1'b0;
                            end
                        join_none
                    end
                end
            end
        end
        i2c_scl_prev <= i2c_scl;
        i2c_sda_prev <= i2c_sda;
    end

    // -------------------------------------------------------------------------
    // External MDIO Clause-22 PHY Responder (returns 0x782D on read)
    // -------------------------------------------------------------------------
    logic       mdio_prev_mdc = 1'b0;
    int         mdio_bit_pos  = 0;
    logic       mdio_is_rd    = 1'b0;
    logic [15:0] mdio_rd_val  = 16'h782D;
    always @(posedge u_chip.chip_sys_clk_root) begin
        if (rst_n && !scan_mode) begin
            if (eth_mdc && !mdio_prev_mdc) begin
                if (mdio_bit_pos == 2) mdio_is_rd <= (eth_mdio === 1'b1);
                if (mdio_bit_pos == 31) begin
                    mdio_bit_pos <= 0;
                    mdio_phy_oe  <= 1'b0;
                end else begin
                    mdio_bit_pos <= mdio_bit_pos + 1;
                end
            end else if (!eth_mdc && mdio_prev_mdc) begin
                if (mdio_is_rd && mdio_bit_pos >= 16 && mdio_bit_pos <= 31) begin
                    mdio_phy_oe  <= 1'b1;
                    mdio_phy_val <= mdio_rd_val[31 - mdio_bit_pos];
                end else begin
                    mdio_phy_oe  <= 1'b0;
                end
            end
        end
        mdio_prev_mdc <= eth_mdc;
    end

    // -------------------------------------------------------------------------
    // External EJTAG TAP Driver Tasks (IEEE 1149.1 over chip pads)
    // -------------------------------------------------------------------------
    task automatic jtag_tick(input logic tms_v, input logic tdi_v, output logic tdo_v);
        tb_tms = tms_v;
        tb_tdi = tdi_v;
        #20;
        tb_tck = 1'b1;
        #20;
        tdo_v = tdo;
        tb_tck = 1'b0;
    endtask

    task automatic jtag_reset();
        logic d;
        repeat (5) jtag_tick(1'b1, 1'b0, d);
        jtag_tick(1'b0, 1'b0, d); // -> RUN_TEST_IDLE
    endtask

    task automatic jtag_shift_ir(input logic [3:0] ir_val, input bit do_pause);
        logic d;
        jtag_tick(1'b1, 1'b0, d); // SELECT_DR
        jtag_tick(1'b1, 1'b0, d); // SELECT_IR
        jtag_tick(1'b0, 1'b0, d); // CAPTURE_IR
        jtag_tick(1'b0, 1'b0, d); // SHIFT_IR
        for (int b = 0; b < 4; b++) begin
            if (b == 1 && do_pause) begin
                jtag_tick(1'b1, ir_val[b], d); // EXIT1_IR
                jtag_tick(1'b0, 1'b0, d);      // PAUSE_IR
                jtag_tick(1'b1, 1'b0, d);      // EXIT2_IR
                jtag_tick(1'b0, 1'b0, d);      // SHIFT_IR
            end else begin
                jtag_tick((b == 3) ? 1'b1 : 1'b0, ir_val[b], d);
            end
        end
        jtag_tick(1'b1, 1'b0, d); // UPDATE_IR
        jtag_tick(1'b0, 1'b0, d); // RUN_TEST_IDLE
    endtask

    task automatic jtag_shift_dr(input int nbits, input logic [64:0] din, output logic [64:0] dout, input bit do_pause);
        logic d;
        dout = 65'd0;
        jtag_tick(1'b1, 1'b0, d); // SELECT_DR
        jtag_tick(1'b0, 1'b0, d); // CAPTURE_DR
        jtag_tick(1'b0, 1'b0, d); // SHIFT_DR
        for (int b = 0; b < nbits; b++) begin
            if (b == 2 && do_pause) begin
                jtag_tick(1'b1, din[b], d); // EXIT1_DR
                dout[b] = d;
                jtag_tick(1'b0, 1'b0, d);   // PAUSE_DR
                jtag_tick(1'b1, 1'b0, d);   // EXIT2_DR
                jtag_tick(1'b0, 1'b0, d);   // SHIFT_DR
            end else begin
                jtag_tick((b == nbits - 1) ? 1'b1 : 1'b0, din[b], d);
                dout[b] = d;
            end
        end
        jtag_tick(1'b1, 1'b0, d); // UPDATE_DR
        jtag_tick(1'b0, 1'b0, d); // RUN_TEST_IDLE
    endtask

    task automatic run_ejtag_stimulus(input bit locked_check);
        logic [64:0] rx;
        logic [64:0] cmd;
        logic        d;
        jtag_reset();
        // 0. Cover remaining IEEE 1149.1 TAP direct-exit & back-to-back scan transitions:
        //    SELECT_DR -> SELECT_IR -> CAPTURE_IR -> EXIT1_IR -> PAUSE_IR -> EXIT2_IR -> UPDATE_IR -> SELECT_DR -> CAPTURE_DR -> EXIT1_DR -> PAUSE_DR -> EXIT2_DR -> UPDATE_DR -> SELECT_DR -> SELECT_IR -> TEST_LOGIC_RESET
        jtag_tick(1'b1, 1'b0, d); // SELECT_DR
        jtag_tick(1'b1, 1'b0, d); // SELECT_IR
        jtag_tick(1'b0, 1'b0, d); // CAPTURE_IR
        jtag_tick(1'b1, 1'b0, d); // EXIT1_IR (direct from CAPTURE_IR)
        jtag_tick(1'b0, 1'b0, d); // PAUSE_IR
        jtag_tick(1'b1, 1'b0, d); // EXIT2_IR
        jtag_tick(1'b1, 1'b0, d); // UPDATE_IR (direct from EXIT2_IR)
        jtag_tick(1'b1, 1'b0, d); // SELECT_DR (direct from UPDATE_IR)
        jtag_tick(1'b0, 1'b0, d); // CAPTURE_DR
        jtag_tick(1'b1, 1'b0, d); // EXIT1_DR (direct from CAPTURE_DR)
        jtag_tick(1'b0, 1'b0, d); // PAUSE_DR
        jtag_tick(1'b1, 1'b0, d); // EXIT2_DR
        jtag_tick(1'b1, 1'b0, d); // UPDATE_DR (direct from EXIT2_DR)
        jtag_tick(1'b1, 1'b0, d); // SELECT_DR (direct from UPDATE_DR)
        jtag_tick(1'b1, 1'b0, d); // SELECT_IR
        jtag_tick(1'b1, 1'b0, d); // TEST_LOGIC_RESET
        jtag_tick(1'b0, 1'b0, d); // RUN_TEST_IDLE

        // 1. Read IDCODE (IR=0x1) with PAUSE_IR/PAUSE_DR coverage
        jtag_shift_ir(4'h1, 1'b1);
        jtag_shift_dr(32, 65'd0, rx, 1'b1);
        $display("[TB][EJTAG] IDCODE=0x%08h (locked_check=%0d)", rx[31:0], locked_check);
        if (rx[31:0] !== 32'h1000_A001) begin
            $display("[TB_FAIL] EJTAG IDCODE mismatch: 0x%08h", rx[31:0]);
            $finish(1);
        end
        // 2. BYPASS check (IR=0xF)
        jtag_shift_ir(4'hF, 1'b0);
        jtag_shift_dr(4, 65'hA, rx, 1'b0);
        // 3. AUTH register probe (wrong key; if !locked_check, also shift valid DEBUG_AUTH_KEY)
        jtag_shift_ir(4'hA, 1'b0);
        jtag_shift_dr(64, 65'h1234_5678_DEAD_BEEF, rx, 1'b0);
        if (!locked_check) begin
            jtag_shift_dr(64, 65'h0FFFF_FFFF_FFFF_FFFF, rx, 1'b0);
            jtag_shift_dr(64, 65'h00000_0000_0000_0000, rx, 1'b0);
            jtag_shift_dr(64, 65'h0A5C3_F00D_24C0_DE01, rx, 1'b0);
        end
        // 4. AXI Write & Read via IR_AXI_CMD (IR=0x8)
        jtag_shift_ir(4'h8, 1'b0);
        if (!locked_check) begin
            cmd = {1'b1, 32'h0001_FFF0, 32'hFFFF_FFFF};
            jtag_shift_dr(65, cmd, rx, 1'b0);
            repeat (40) @(posedge u_chip.chip_sys_clk_root);
            cmd = {1'b0, 32'h0001_FFF0, 32'd0};
            jtag_shift_dr(65, cmd, rx, 1'b0);
            repeat (40) @(posedge u_chip.chip_sys_clk_root);
            cmd = {1'b1, 32'h0000_9100, 32'h0000_0000};
            jtag_shift_dr(65, cmd, rx, 1'b0);
            repeat (40) @(posedge u_chip.chip_sys_clk_root);
        end
        cmd = {1'b1, 32'h0000_9100, locked_check ? 32'hBAD0_0000 : 32'h5A17_C0DE};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (40) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'h0000_9100, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (40) @(posedge u_chip.chip_sys_clk_root);
        jtag_shift_dr(65, cmd, rx, 1'b0);
        $display("[TB][EJTAG] AXI_CMD rd=0x%08h", rx[31:0]);
    endtask

    // -------------------------------------------------------------------------
    // External UART RX Byte & Modem Toggle Task
    // -------------------------------------------------------------------------
    task automatic send_uart_rx_and_modem();
        // Divisor = 1 -> 16 system clocks per bit (use 16*1 = 16 cycles)
        logic [7:0] ch = 8'h55;
        tb_uart_cts_n = 1'b1;
        tb_uart_dsr_n = 1'b1;
        tb_uart_dcd_n = 1'b1;
        tb_uart_ri_n  = 1'b0;
        repeat (20) @(posedge u_chip.chip_sys_clk_root);
        // Start bit
        tb_uart_rx = 1'b0;
        repeat (16) @(posedge u_chip.chip_sys_clk_root);
        for (int b = 0; b < 8; b++) begin
            tb_uart_rx = ch[b];
            repeat (16) @(posedge u_chip.chip_sys_clk_root);
        end
        // Stop bit
        tb_uart_rx = 1'b1;
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        tb_uart_cts_n = 1'b0;
        tb_uart_dsr_n = 1'b0;
        tb_uart_dcd_n = 1'b0;
        tb_uart_ri_n  = 1'b1;
        $display("[TB][UART_RX] Sent 0x55 + toggled modem pads");
    endtask

    task automatic send_uart_false_start();
        repeat (16) @(posedge u_chip.chip_sys_clk_root);
        tb_uart_rx = 1'b0;
        repeat (4) @(posedge u_chip.chip_sys_clk_root);
        tb_uart_rx = 1'b1;
        repeat (24) @(posedge u_chip.chip_sys_clk_root);
    endtask

    task automatic send_uart_parity_pair(input logic [7:0] ch, input logic bad_par, input logic good_par);
        // Wait 128 sys_clk cycles so firmware immediately sets UART_LCR after THR '\n' write
        repeat (128) @(posedge u_chip.chip_sys_clk_root);
        for (int p = 0; p < 2; p++) begin
            logic par_bit;
            par_bit = (p == 0) ? bad_par : good_par;
            tb_uart_rx = 1'b0;
            repeat (16) @(posedge u_chip.chip_sys_clk_root);
            for (int b = 0; b < 8; b++) begin
                tb_uart_rx = ch[b];
                repeat (16) @(posedge u_chip.chip_sys_clk_root);
            end
            tb_uart_rx = par_bit;
            repeat (16) @(posedge u_chip.chip_sys_clk_root);
            tb_uart_rx = 1'b1;
            repeat (32) @(posedge u_chip.chip_sys_clk_root);
        end
    endtask

    task automatic run_ejtag_p2_stimulus();
        logic [64:0] rx;
        logic [64:0] cmd;
        jtag_reset();
        // Authenticate debug master (IR_AUTH = 0xA)
        jtag_shift_ir(4'hA, 1'b0);
        jtag_shift_dr(64, 65'h0A5C3_F00D_24C0_DE01, rx, 1'b0);
        // Switch to IR_AXI_CMD (0x8)
        jtag_shift_ir(4'h8, 1'b0);

        // 1. Clean-hit uncached write into u_l2_cache (0x0001_6000)
        cmd = {1'b1, 32'h0001_6000, 32'h1234_5678};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (24) @(posedge u_chip.chip_sys_clk_root);

        // 2. Crossbar address decode aliases: S1 APB 0x0400_0000 (R & W), DDR 0x8800_0040 & 0xA800_0040 & 0x0FFF_FFFC
        cmd = {1'b0, 32'h0400_0014, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0400_2008, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'h8800_0040, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (48) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'hA800_0040, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (48) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0FFF_FFFC, 32'hFFFF_FFFF};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (48) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0800_0000, 32'h0000_0000};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (48) @(posedge u_chip.chip_sys_clk_root);

        // 3. S2 Flash & S4 Boot ROM write-channel address/data toggle sweeps (returns SLVERR cleanly)
        cmd = {1'b1, 32'h1FFF_FFFC, 32'hFFFF_FFFF};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (24) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h1000_0000, 32'h0000_0000};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (24) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h1FC0_FFFC, 32'hFFFF_FFFF};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (24) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h1FC0_0000, 32'h0000_0000};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (24) @(posedge u_chip.chip_sys_clk_root);

        // 4. Rapid SRAM writes overlapping DMA M2 writes to exercise jtag_q_mem snoop queue
        for (int k = 0; k < 12; k++) begin
            cmd = {1'b1, 32'h0001_6800 + (k * 4), (k[0] ? 32'hAAAA_5555 : 32'h5555_AAAA)};
            jtag_shift_dr(65, cmd, rx, 1'b0);
        end
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
    endtask

    task automatic run_ejtag_p3_4k_and_trst_stimulus();
        logic [64:0] rx;
        logic [64:0] cmd;
        jtag_reset();
        jtag_shift_ir(4'hA, 1'b0);
        jtag_shift_dr(64, 65'h0A5C3_F00D_24C0_DE01, rx, 1'b0);
        jtag_shift_ir(4'h8, 1'b0);

        // 1. Toggle all 32 bits of captured_rdata & axi_rdata_tck (0xFFFFFFFF -> 0x00000000)
        cmd = {1'b1, 32'h0000_9100, 32'hFFFF_FFFF};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'h0000_9100, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0000_9100, 32'h0000_0000};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'h0000_9100, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);

        // 2. Unaligned 4KB-crossing DDR4 read & write via uncached JTAG AXI master:
        //    0x0800_0FFF & 0x0800_0FFE -> addr_lo + 4 > 0x1000 -> bad_4k == 1
        //    Closes ddr4c_axi_frontend RR_ERR & WR_ERR_DRAIN + addr[1:0] toggles!
        cmd = {1'b0, 32'h0800_0FFF, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (64) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'h0800_0FFE, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (64) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0800_0FFF, 32'hDEAD_4096};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (64) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0800_0FFE, 32'hCAFE_4096};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (64) @(posedge u_chip.chip_sys_clk_root);

        // 3. Toggle m_araddr[30]/m_awaddr[30] (0x4000_xxxx) and DECERR m_rresp[0]/m_bresp[0] (0xE000_0003)
        cmd = {1'b0, 32'h4000_0014, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (40) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h4000_2008, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (40) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b0, 32'hE000_0003, 32'd0};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'hE000_0003, 32'h1234_5678};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);

        // 4. Mid-run external TRST_N reset pulse (covers tap_active_tck 1->0->1 & tck_rst_sync_n 1->0->1)
        tb_trst_n = 1'b0;
        repeat (16) @(posedge u_chip.chip_sys_clk_root);
        tb_trst_n = 1'b1;
        repeat (16) @(posedge u_chip.chip_sys_clk_root);
        jtag_reset();
        jtag_shift_ir(4'hA, 1'b0);
        jtag_shift_dr(64, 65'h0A5C3_F00D_24C0_DE01, rx, 1'b0);
        jtag_shift_ir(4'h8, 1'b0);

        // 5. Write completion magic to 0x0000_9104
        cmd = {1'b1, 32'h0000_9104, 32'h4B34_D04E};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
    endtask

    task automatic run_ejtag_p3_storm_stimulus();
        logic [64:0] rx;
        logic [64:0] cmd;
        jtag_reset();
        jtag_shift_ir(4'hA, 1'b0);
        jtag_shift_dr(64, 65'h0A5C3_F00D_24C0_DE01, rx, 1'b0);
        jtag_shift_ir(4'h8, 1'b0);
        // Target S1 APB (0x4000_2000 GPIO_DATA) so JTAG AWREADY fires on S1
        // simultaneously with DMA M2 AWREADY on S0 SRAM -> guaranteed jtag_push!
        for (int k = 0; k < 64; k++) begin
            cmd = {1'b1, 32'h4000_2000, (k[0] ? 32'hF0F0_0F0F : 32'h0F0F_F0F0)};
            jtag_shift_dr(65, cmd, rx, 1'b0);
        end
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
        cmd = {1'b1, 32'h0000_9108, 32'h5354_D04E};
        jtag_shift_dr(65, cmd, rx, 1'b0);
        repeat (32) @(posedge u_chip.chip_sys_clk_root);
    endtask

    // -------------------------------------------------------------------------
    // Monitors & Triggers
    // -------------------------------------------------------------------------
    int unsigned cyc_cnt               = 0;
    int unsigned c1_icache_refill_cnt  = 0;
    int unsigned dma_ddr_wr_cnt        = 0;
    int unsigned alert_pulse_cnt       = 0;
    int unsigned wdt_reset_seen_cnt    = 0;
    bit          dft_collar_checked    = 1'b0;
    bit          uart_pass_banner_seen = 1'b0;
    bit          alert_triggered       = 1'b0;
    string       uart_line_buf         = "";
    bit          mbox_exit_seen        = 1'b0;
    logic [31:0] mbox_exit_val         = 32'd0;
    int unsigned mbox_drain_cnt        = 0;

    always @(posedge u_chip.chip_sys_clk_root) begin
        if (u_chip.chip_wdt_reset) begin
            wdt_reset_seen_cnt <= wdt_reset_seen_cnt + 1;
            $display("[TB][%0t] Observed chip_wdt_reset pulse #%0d", $time, wdt_reset_seen_cnt + 1);
        end

        if (alert_pulse_cnt > 0) begin
            tb_force_alert_low <= 1'b1;
            alert_pulse_cnt    <= alert_pulse_cnt - 1;
        end else begin
            tb_force_alert_low <= 1'b0;
        end

        if (rst_n && !scan_mode) begin
            cyc_cnt <= cyc_cnt + 1;

            if (u_chip.u_soc.g_dual_core.u_core1.ext_arvalid &&
                u_chip.u_soc.g_dual_core.u_core1.ext_arready &&
                (u_chip.u_soc.g_dual_core.u_core1.ext_araddr >= 32'h0800_0000) &&
                (u_chip.u_soc.g_dual_core.u_core1.ext_araddr < 32'h1000_0000) &&
                (u_chip.u_soc.g_dual_core.u_core1.ext_arlen == 8'd7)) begin
                c1_icache_refill_cnt <= c1_icache_refill_cnt + 1;
            end

            if (u_chip.u_soc.m2_awvalid && u_chip.u_soc.m2_awready &&
                (u_chip.u_soc.m2_awaddr >= 32'h0800_3000) &&
                (u_chip.u_soc.m2_awaddr < 32'h0800_3080)) begin
                dma_ddr_wr_cnt <= dma_ddr_wr_cnt + 1;
            end

            // UART THR monitor & interactive pad triggers
            if (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.psel &&
                u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.penable &&
                u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.pwrite &&
                !u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.dlab &&
                (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.paddr[4:0] == 5'h00)) begin
                byte ch;
                ch = u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.pwdata[7:0];
                if (ch == 8'h0A) begin
                    $display("[UART][%0t] %s", $time, uart_line_buf);
                    if (uart_line_buf == "[CPU] TRIGGER_ALERT_N") begin
                        alert_triggered <= 1'b1;
                        alert_pulse_cnt <= 16;
                    end else if (uart_line_buf == "[CPU] TRIGGER_RMII_EXT") begin
                        tb_rmii_ext_loop <= 1'b1;
                    end else if (uart_line_buf == "[CPU] TRIGGER_RMII_OFF") begin
                        tb_rmii_ext_loop <= 1'b0;
                    end else if (uart_line_buf == "[CPU] TRIGGER_GPIO") begin
                        fork
                            begin
                                tb_gpio_drv_en  = 1'b1;
                                tb_gpio_drv_val = 32'hFFFF_FFFF;
                                tb_qspi_drv_en  = 1'b1;
                                tb_qspi_drv_val = 4'h0;
                                tb_spi_miso     = 1'b0;
                                repeat (8) @(posedge u_chip.chip_sys_clk_root);
                                tb_gpio_drv_val = 32'h0000_0000;
                                tb_qspi_drv_val = 4'hF;
                                tb_spi_miso     = 1'b1;
                                repeat (8) @(posedge u_chip.chip_sys_clk_root);
                                tb_gpio_drv_val = 32'hA5A5_5A5A;
                                tb_qspi_drv_val = 4'h5;
                                tb_spi_miso     = 1'b0;
                                repeat (8) @(posedge u_chip.chip_sys_clk_root);
                                tb_qspi_drv_val = 4'hA;
                                repeat (8) @(posedge u_chip.chip_sys_clk_root);
                                tb_qspi_drv_en  = 1'b0;
                            end
                        join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_UART_RX") begin
                        fork send_uart_rx_and_modem(); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_EJTAG") begin
                        fork run_ejtag_stimulus(1'b0); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_EJTAG_LOCKED") begin
                        fork run_ejtag_stimulus(1'b1); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_EJTAG_P2") begin
                        fork run_ejtag_p2_stimulus(); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_EJTAG_P3_4K") begin
                        fork run_ejtag_p3_4k_and_trst_stimulus(); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_EJTAG_P3_STORM") begin
                        fork run_ejtag_p3_storm_stimulus(); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_UART_FS") begin
                        fork send_uart_false_start(); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_UART_SPAR") begin
                        fork send_uart_parity_pair(8'h55, 1'b1, 1'b0); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_UART_EPAR") begin
                        fork send_uart_parity_pair(8'h55, 1'b1, 1'b0); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_UART_OPAR") begin
                        fork send_uart_parity_pair(8'h55, 1'b0, 1'b1); join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_I2C_AL") begin
                        fork
                            begin
                                i2c_slv_sda_oe = 1'b1;
                                repeat (160) @(posedge u_chip.chip_sys_clk_root);
                                i2c_slv_sda_oe = 1'b0;
                            end
                        join_none
                    end else if (uart_line_buf == "[CPU] TRIGGER_RMII_FALSE_SFD") begin
                        fork
                            begin
                                @(posedge rmii_ref_clk);
                                tb_rmii_false_sfd = 1'b1;
                                repeat (2) @(posedge rmii_ref_clk);
                                tb_rmii_false_sfd = 1'b0;
                            end
                        join_none
                    end
                    if (uart_line_buf == expect_banner) begin
                        uart_pass_banner_seen <= 1'b1;
                    end
                    uart_line_buf = "";
                end else if (ch != 8'h0D) begin
                    uart_line_buf = {uart_line_buf, string'(ch)};
                end
            end

            if (u_chip.u_soc.u_soc_fabric.s3_timeout_irq) begin
                $display("[TB_FAIL][%0t] AXI S3 DDR4 timeout guard tripped!", $time);
                $finish(1);
            end

            if (!mbox_exit_seen &&
                u_chip.u_soc.u_core_subsystem.u_core.u_cpu.data_req &&
                u_chip.u_soc.u_core_subsystem.u_core.u_cpu.data_we &&
                u_chip.u_soc.u_core_subsystem.u_core.u_cpu.data_addr_ok &&
                (u_chip.u_soc.u_core_subsystem.u_core.u_cpu.mem_vaddr == 32'hA000_FFFC)) begin
                mbox_exit_seen <= 1'b1;
                mbox_exit_val  <= u_chip.u_soc.u_core_subsystem.u_core.u_cpu.data_wdata;
                mbox_drain_cnt <= 0;
            end else if (mbox_exit_seen) begin
                if (mbox_drain_cnt >= 24) begin
                    check_and_report_exit(mbox_exit_val);
                end else begin
                    mbox_drain_cnt <= mbox_drain_cnt + 1;
                end
            end

            if (cyc_cnt >= max_sim_cycles) begin
                $display("[TB_FAIL][%0t] Dual-Core Watchdog Timeout after %0d cycles (C0_PC=0x%08h C0_MEM=0x%08h C0_EPC=0x%08h C0_EXL=%0d C0_STALL=%0d | C1_PC=0x%08h C1_MEM=0x%08h C1_EPC=0x%08h C1_EXL=%0d C1_RST=%0d | ipi0=0x%02h ipi1=0x%02h mbox10=0x%08h alert_trig=%0d wdt_rst=%0d)",
                         $time, cyc_cnt,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.mem_pc,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.epc_out,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.cp0_exl,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.global_stall,
                         u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                         u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.mem_pc,
                         u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.epc_out,
                         u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.cp0_exl,
                         u_chip.u_soc.core1_soft_rst_q,
                         u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_smp_ctrl.ipi_c0_pend,
                         u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_smp_ctrl.ipi_c1_pend,
                         u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_smp_ctrl.mbox_c1_to_c0,
                         alert_triggered, wdt_reset_seen_cnt);
                $finish(1);
            end
        end
    end

    task automatic check_and_report_exit(input logic [31:0] mbox_val);
        bit ok = 1'b1;
        $display("======================================================================");
        $display(" soc_chip_top Dual-Core SKU Coverage Summary (%s)", expect_banner);
        $display("======================================================================");
        $display("  Total SoC / DFI Cycles (200 MHz): %0d", cyc_cnt);
        $display("  DFT Collar Pre-Boot Check       : %0d", dft_collar_checked);
        $display("  PLL Lock Pad Observed           : %0d", pll_lock_pad);
        $display("  CPU Mailbox Exit Code           : 0x%08h", mbox_val);
        $display("  Expected Banner Observed        : %0d", uart_pass_banner_seen);
        $display("  WDT Hardware Reset Pulses       : %0d", wdt_reset_seen_cnt);
        $display("  JEDEC DRAM Commands (ACT/RD/WR) : %0d / %0d / %0d (REF=%0d)",
                 u_dram.act_cmd_cnt, u_dram.rd_cmd_cnt, u_dram.wr_cmd_cnt, u_dram.ref_cmd_cnt);
        $display("  JEDEC DRAM Timing Violations    : %0d", u_dram.timing_err_cnt);
        $display("  JEDEC DRAM CA Parity Errors     : %0d", u_dram.ca_parity_err_cnt);
        $display("======================================================================");

        if (!dft_collar_checked) begin
            $display("[TB_FAIL] DFT collar check failed"); ok = 1'b0;
        end
        if (mbox_val !== 32'hDEAD_BEEF) begin
            $display("[TB_FAIL] Mailbox exit 0x%08h != 0xDEADBEEF", mbox_val); ok = 1'b0;
        end
        if (!uart_pass_banner_seen) begin
            $display("[TB_FAIL] Missing expected banner '%s'", expect_banner); ok = 1'b0;
        end
        if (check_smp_cnts) begin
            if (!alert_triggered || c1_icache_refill_cnt == 0 || dma_ddr_wr_cnt < 32) begin
                $display("[TB_FAIL] SMP counters failed alert=%0d c1_refill=%0d dma_wr=%0d",
                         alert_triggered, c1_icache_refill_cnt, dma_ddr_wr_cnt);
                ok = 1'b0;
            end
        end
        if (u_dram.timing_err_cnt != 0 || u_dram.ca_parity_err_cnt != 0) begin
            $display("[TB_FAIL] JEDEC errors timing=%0d ca_par=%0d",
                     u_dram.timing_err_cnt, u_dram.ca_parity_err_cnt);
            ok = 1'b0;
        end

        if (ok) begin
            $display("RESULT: PASS (%s)", expect_banner);
            $finish(0);
        end else begin
            $display("RESULT: FAIL (%s)", expect_banner);
            $finish(1);
        end
    endtask

    initial begin
        // Pre-boot ATE DFT/PLL collar pin verification (0 -> 1 -> 0 across external DFT pads)
        scan_mode  = 1'b0;
        scan_en    = 1'b0;
        dft_cg_en  = 1'b0;
        mbist_mode = 1'b0;
        pll_bypass = 1'b0;
        rst_n      = 1'b0;
        tb_trst_n  = 1'b0;
        repeat (36) @(posedge clk); // allow initial PLL lock 0->1 before reset re-lock!

        // Exercise individual DFT collar pin orthogonal combinations (001, 010, 100)
        // for soc_chip_top (scan_mode_c | scan_en_c | dft_cg_en_c) 100% COND & cx_scan_dft!
        dft_cg_en  = 1'b1;
        repeat (4) @(posedge clk);
        dft_cg_en  = 1'b0;
        scan_en    = 1'b1;
        repeat (4) @(posedge clk);
        scan_en    = 1'b0;
        scan_mode  = 1'b1;
        repeat (4) @(posedge clk);

        scan_mode  = 1'b1;
        scan_en    = 1'b1;
        dft_cg_en  = 1'b1;
        mbist_mode = 1'b1;
        pll_bypass = 1'b1;
        repeat (8) @(posedge clk);
        if ((u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dft_scan_mode !== 1'b1) ||
            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dft_scan_en   !== 1'b1) ||
            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n     !== 1'b0)) begin
            $display("[TB_FAIL] DFT collar bypass check failed");
            $finish(1);
        end
        rst_n     = 1'b1;
        tb_trst_n = 1'b1;
        #1;
        if (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n !== 1'b1) begin
            $display("[TB_FAIL] DFT collar reset bypass failed");
            $finish(1);
        end
        repeat (4) @(posedge clk); // cover pll_wrapper bypass lock<=1 & pad_pll_lock/pad_trst_n 0->1->0
        dft_collar_checked = 1'b1;
        $display("[TB] DFT collar pad bypass check PASS");

        rst_n      = 1'b0;
        tb_trst_n  = 1'b0;
        scan_mode  = 1'b0;
        scan_en    = 1'b0;
        dft_cg_en  = 1'b0;
        mbist_mode = 1'b0;
        pll_bypass = 1'b1;
        repeat (16) @(posedge clk); // clock all sync-reset flops under active reset!
        pll_bypass = 1'b0;
        repeat (16) @(posedge clk);
        rst_n     = 1'b1;
        tb_trst_n = 1'b1;
        repeat (36) @(posedge clk);
        if (pll_lock_pad !== 1'b1) begin
            $display("[TB_FAIL] PLL lock pad did not assert");
            $finish(1);
        end
        $display("[TB] PLL lock pad asserted @200MHz");
    end

endmodule
