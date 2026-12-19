// =============================================================================
// File Name: soc_peripheral_subsystem.v
// Design:    SoC peripheral subsystem integration
// =============================================================================

`include "soc_config.vh"

module soc_peripheral_subsystem #(
    parameter ENABLE_APB_FAULT_INJECTOR = 1'b0,
    parameter ENABLE_QSPI_SHARED_ARB = 1'b0,
    parameter ENABLE_QSPI_QUAD = 1'b0,
    parameter ENABLE_DUAL_CORE_IPI = 1'b0,
    parameter ENABLE_GATEWAY_PERIPHS = 1'b0,
    parameter SPLIT_PAD_IF = 1'b0,
    parameter USE_EXT_SYS_RST = 1'b0
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        sys_rst_n,
    input  wire        scan_mode,

    inout  wire [31:0] gpio_pins,
    input  wire [31:0] gpio_in,
    output wire [31:0] gpio_out,
    output wire [31:0] gpio_oe,

    input  wire        uart_rx,
    output wire        uart_tx,
    input  wire        uart_cts_n,
    output wire        uart_rts_n,
    input  wire        uart_dsr_n,
    output wire        uart_dtr_n,
    input  wire        uart_dcd_n,
    input  wire        uart_ri_n,

    output wire        cpu_int,
    output wire [7:0]  vic_vec_id,
    output wire        wdt_reset,
    output wire        tlb_inv_en,
    output wire [18:0] tlb_inv_vpn2,
    output wire [7:0]  tlb_inv_asid,
    output wire [1:0]  tlb_inv_scope,
    output wire [5:0]  tlb_inv_wired_floor,
    input  wire        ipi_target_present,
    input  wire        ipi_ack_valid,
    input  wire        ipi_ack_target,
    input  wire [7:0]  ipi_ack_generation,
    output wire        ipi_invalidate_valid,
    output wire        ipi_invalidate_target,
    output wire [7:0]  ipi_invalidate_generation,
    output wire [7:0]  ipi_invalidate_asid,
    output wire [19:0] ipi_invalidate_vpn,
    output wire [1:0]  ipi_invalidate_scope,
    input  wire        ipi_core1_ack_valid,
    input  wire        ipi_core1_ack_target,
    input  wire [7:0]  ipi_core1_ack_generation,
    output wire        ipi_core1_invalidate_valid,
    output wire        ipi_core1_invalidate_target,
    output wire [7:0]  ipi_core1_invalidate_generation,
    output wire [7:0]  ipi_core1_invalidate_asid,
    output wire [19:0] ipi_core1_invalidate_vpn,
    output wire [1:0]  ipi_core1_invalidate_scope,
    output wire        core1_reset_req,

    input  wire        qspi_timeout_sticky,
    input  wire        qspi_controller_present,
    input  wire        ddr4_controller_present,
    input  wire        ddr4_init_done,
    input  wire        ddr4_training_done,
    input  wire        ddr4_fatal_error,
    input  wire        ddr4_ecc_correctable_error,
    input  wire        ddr4_ecc_uncorrectable_error,
    input  wire [15:0] ddr4_error_code,
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    input  wire        ddr4_ctrl_irq,
`endif
    input  wire        spi_miso,
    input  wire        qspi_cmd_grant,
    output wire        spi_sclk,
    output wire        spi_cs_n,
    output wire        spi_mosi,
    input  wire [3:0]  qspi_io_i,
    output wire [3:0]  qspi_io_o,
    output wire [3:0]  qspi_io_oe,
    output wire        qspi_active,
    output wire        qspi_cmd_req,

    input  wire [31:0] perf_cycle_count,
    input  wire [31:0] perf_retire_count,
    input  wire [31:0] perf_icache_miss_count,
    input  wire [31:0] perf_dcache_miss_count,
    input  wire [31:0] perf_branch_mispredict_count,
    input  wire [31:0] perf_mdu_stall_count,
    input  wire [31:0] c1_perf_cycle_count,
    input  wire [31:0] c1_perf_retire_count,
    input  wire [31:0] c1_perf_icache_miss_count,
    input  wire [31:0] c1_perf_dcache_miss_count,
    input  wire [31:0] c1_perf_branch_mispredict_count,
    input  wire [31:0] c1_perf_mdu_stall_count,

    input  wire [3:0]  s_awid,
    input  wire [31:0] s_awaddr,
    input  wire [7:0]  s_awlen,
    input  wire [2:0]  s_awsize,
    input  wire [1:0]  s_awburst,
    input  wire [1:0]  s_awlock,
    input  wire [3:0]  s_awcache,
    input  wire [2:0]  s_awprot,
    input  wire        s_awvalid,
    output wire        s_awready,
    input  wire [31:0] s_wdata,
    input  wire [3:0]  s_wstrb,
    input  wire        s_wlast,
    input  wire        s_wvalid,
    output wire        s_wready,
    output wire [3:0]  s_bid,
    output wire [1:0]  s_bresp,
    output wire        s_bvalid,
    input  wire        s_bready,
    input  wire [3:0]  s_arid,
    input  wire [31:0] s_araddr,
    input  wire [7:0]  s_arlen,
    input  wire [2:0]  s_arsize,
    input  wire [1:0]  s_arburst,
    input  wire [1:0]  s_arlock,
    input  wire [3:0]  s_arcache,
    input  wire [2:0]  s_arprot,
    input  wire        s_arvalid,
    output wire        s_arready,
    output wire [3:0]  s_rid,
    output wire [31:0] s_rdata,
    output wire [1:0]  s_rresp,
    output wire        s_rlast,
    output wire        s_rvalid,
    input  wire        s_rready,

    output wire [3:0]  m_awid,
    output wire [31:0] m_awaddr,
    output wire [7:0]  m_awlen,
    output wire [2:0]  m_awsize,
    output wire [1:0]  m_awburst,
    output wire [1:0]  m_awlock,
    output wire [3:0]  m_awcache,
    output wire [2:0]  m_awprot,
    output wire        m_awvalid,
    input  wire        m_awready,
    output wire [31:0] m_wdata,
    output wire [3:0]  m_wstrb,
    output wire        m_wlast,
    output wire        m_wvalid,
    input  wire        m_wready,
    input  wire [3:0]  m_bid,
    input  wire [1:0]  m_bresp,
    input  wire        m_bvalid,
    output wire        m_bready,
    output wire [3:0]  m_arid,
    output wire [31:0] m_araddr,
    output wire [7:0]  m_arlen,
    output wire [2:0]  m_arsize,
    output wire [1:0]  m_arburst,
    output wire [1:0]  m_arlock,
    output wire [3:0]  m_arcache,
    output wire [2:0]  m_arprot,
    output wire        m_arvalid,
    input  wire        m_arready,
    input  wire [3:0]  m_rid,
    input  wire [31:0] m_rdata,
    input  wire [1:0]  m_rresp,
    input  wire        m_rlast,
    input  wire        m_rvalid,
    output wire        m_rready,

    // v2.0 Gateway SMP control & external peripheral pins (active when ENABLE_GATEWAY_PERIPHS=1)
    output wire        smp_ipi_irq_c1,
    output wire        smp_ext_irq_c1,
    output wire        smp_core1_soft_reset,
    output wire        smp_core1_release,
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
    input  wire [1:0]  rmii_rxd,
    // F5: DDR4 runtime timing/self-refresh APB CSR bridge (0x4000_6100) + Fabric timeout IRQ
    output wire        ddr4_cfg_psel,
    output wire        ddr4_cfg_penable,
    output wire        ddr4_cfg_pwrite,
    output wire [7:0]  ddr4_cfg_paddr,
    output wire [31:0] ddr4_cfg_pwdata,
    input  wire [31:0] ddr4_cfg_prdata,
    input  wire        ddr4_cfg_pready,
    input  wire        ddr4_cfg_pslverr,
    input  wire        fabric_timeout_irq,
    output wire        efuse_jtag_lock
);

    // The watchdog remains in the always-on domain (rst_n = soc_por_n). All
    // bridge/peripheral state uses AASD-synchronized sys_rst_n (soc_rst_n) when
    // integrated in mips_soc_impl, or scan-bypassed (rst_n & ~wdt_reset) standalone.
    wire        periph_rst_n = USE_EXT_SYS_RST ? sys_rst_n
                                               : (scan_mode ? rst_n : (rst_n & ~wdt_reset));
    wire        _unused_periph_rst_cfg = &{1'b0, sys_rst_n, scan_mode};

    wire [31:0] apb_paddr;
    wire [31:0] mmu_context_prdata;
    wire mmu_context_pready, mmu_context_pslverr;
    wire        apb_psel;
    wire        apb_penable;
    wire        apb_pwrite;
    wire [31:0] apb_pwdata;
    wire [3:0]  apb_pstrb;
    wire        apb_pready;
    wire [31:0] apb_prdata;
    wire        apb_pslverr;

    axi2apb_bridge u_axi2apb (
        .clk             (clk),
        .rst_n           (periph_rst_n),

        .s_awid          (s_awid),
        .s_awaddr        (s_awaddr),
        .s_awlen         (s_awlen),
        .s_awsize        (s_awsize),
        .s_awburst       (s_awburst),
        .s_awlock        (s_awlock),
        .s_awcache       (s_awcache),
        .s_awprot        (s_awprot),
        .s_awvalid       (s_awvalid),
        .s_awready       (s_awready),
        .s_wdata         (s_wdata),
        .s_wstrb         (s_wstrb),
        .s_wlast         (s_wlast),
        .s_wvalid        (s_wvalid),
        .s_wready        (s_wready),
        .s_bid           (s_bid),
        .s_bresp         (s_bresp),
        .s_bvalid        (s_bvalid),
        .s_bready        (s_bready),
        .s_arid          (s_arid),
        .s_araddr        (s_araddr),
        .s_arlen         (s_arlen),
        .s_arsize        (s_arsize),
        .s_arburst       (s_arburst),
        .s_arlock        (s_arlock),
        .s_arcache       (s_arcache),
        .s_arprot        (s_arprot),
        .s_arvalid       (s_arvalid),
        .s_arready       (s_arready),
        .s_rid           (s_rid),
        .s_rdata         (s_rdata),
        .s_rresp         (s_rresp),
        .s_rlast         (s_rlast),
        .s_rvalid        (s_rvalid),
        .s_rready        (s_rready),

        .paddr           (apb_paddr),
        .psel            (apb_psel),
        .penable         (apb_penable),
        .pwrite          (apb_pwrite),
        .pwdata          (apb_pwdata),
        .pstrb           (apb_pstrb),
        .pready          (apb_pready),
        .prdata          (apb_prdata),
        .pslverr         (apb_pslverr)
    );

    wire apb_page0 = (apb_paddr[19:16] == 4'h0);
    wire apb_page1 = (apb_paddr[19:16] == 4'h1);
    wire uart_sel  = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h0); // 0x4000_0000
    wire timer_sel = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h1); // 0x4000_1000
    wire gpio_sel  = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h2); // 0x4000_2000
    wire dma_sel   = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h3); // 0x4000_3000
    wire pic_sel   = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h4); // 0x4000_4000
    wire qspi_sel  = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h5); // 0x4000_5000
    wire ddr4_status_sel = apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h60);  // 0x4000_6000
    wire ddr4_cfg_sel    = apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h61);  // 0x4000_6100
    wire crypto_sel      = apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h64);  // 0x4000_6400
    wire efuse_sel       = apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h68);  // 0x4000_6800
    wire pmu_sel         = apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h6C);  // 0x4000_6C00
    assign ddr4_cfg_psel    = ddr4_cfg_sel;
    assign ddr4_cfg_penable = apb_penable;
    assign ddr4_cfg_pwrite  = apb_pwrite;
    assign ddr4_cfg_paddr   = apb_paddr[7:0];
    assign ddr4_cfg_pwdata  = apb_pwdata;
    wire wdt_sel   = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h7); // 0x4000_7000
    wire boot_status_sel = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h8); // 0x4000_8000
    wire mmu_context_sel = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h9); // 0x4000_9000
    wire ipi_sel = ENABLE_DUAL_CORE_IPI & apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hA); // 0x4000_A000
    wire ipi_core1_sel = ENABLE_DUAL_CORE_IPI & apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hB); // 0x4000_B000
    wire perf_sel = apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hC); // 0x4000_C000
    wire i2c_sel  = ENABLE_GATEWAY_PERIPHS & apb_psel & apb_page0 & (apb_paddr[15:11] == 5'b1101_0); // 0x4000_D000..D7FF
    wire smp_ctrl_sel = ENABLE_GATEWAY_PERIPHS & apb_psel & apb_page0 & (apb_paddr[15:11] == 5'b1101_1); // 0x4000_D800..DFFF
    wire eth_sel  = ENABLE_GATEWAY_PERIPHS & apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hE); // 0x4000_E000..EFFF
    wire fault_sel = ENABLE_APB_FAULT_INJECTOR & apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hF); // 0x4000_F000

    wire [31:0] uart_prdata, timer_prdata, gpio_prdata, dma_prdata, pic_prdata, qspi_prdata, ddr4_status_prdata, wdt_prdata, boot_status_prdata, perf_prdata, fault_prdata, ipi_prdata, ipi_core1_prdata;
    wire [31:0] i2c_prdata, eth_prdata, smp_ctrl_prdata, crypto_prdata, efuse_prdata, pmu_prdata;
    wire uart_pready, timer_pready, gpio_pready, dma_pready, pic_pready, qspi_pready, ddr4_status_pready, wdt_pready, boot_status_pready, perf_pready, fault_pready, ipi_pready, ipi_core1_pready;
    wire i2c_pready, eth_pready, smp_ctrl_pready, crypto_pready, efuse_pready, pmu_pready;
    wire uart_pslverr, timer_pslverr, gpio_pslverr, dma_pslverr, pic_pslverr, qspi_pslverr, ddr4_status_pslverr, wdt_pslverr, boot_status_pslverr, perf_pslverr, fault_pslverr, ipi_pslverr, ipi_core1_pslverr;
    wire i2c_pslverr, eth_pslverr, smp_ctrl_pslverr, crypto_pslverr, efuse_pslverr, pmu_pslverr;

    assign apb_prdata  = uart_sel ? uart_prdata :
                         timer_sel ? timer_prdata :
                         gpio_sel ? gpio_prdata :
                         dma_sel ? dma_prdata :
                         pic_sel ? pic_prdata :
                         qspi_sel ? qspi_prdata :
                         ddr4_status_sel ? ddr4_status_prdata :
                         ddr4_cfg_sel    ? ddr4_cfg_prdata :
                         crypto_sel      ? crypto_prdata :
                         efuse_sel       ? efuse_prdata :
                         pmu_sel         ? pmu_prdata :
                         wdt_sel ? wdt_prdata :
                         boot_status_sel ? boot_status_prdata :
                         mmu_context_sel ? mmu_context_prdata :
                         ipi_sel ? ipi_prdata :
                         ipi_core1_sel ? ipi_core1_prdata :
                         perf_sel ? perf_prdata :
                         i2c_sel ? i2c_prdata :
                         eth_sel ? eth_prdata :
                         smp_ctrl_sel ? smp_ctrl_prdata :
                         fault_sel ? fault_prdata : 32'd0;
    assign apb_pready  = uart_sel ? uart_pready :
                         timer_sel ? timer_pready :
                         gpio_sel ? gpio_pready :
                         dma_sel ? dma_pready :
                         pic_sel ? pic_pready :
                         qspi_sel ? qspi_pready :
                         ddr4_status_sel ? ddr4_status_pready :
                         ddr4_cfg_sel    ? ddr4_cfg_pready :
                         crypto_sel      ? crypto_pready :
                         efuse_sel       ? efuse_pready :
                         pmu_sel         ? pmu_pready :
                         wdt_sel ? wdt_pready :
                         boot_status_sel ? boot_status_pready :
                         mmu_context_sel ? mmu_context_pready :
                         ipi_sel ? ipi_pready :
                         ipi_core1_sel ? ipi_core1_pready :
                         perf_sel ? perf_pready :
                         i2c_sel ? i2c_pready :
                         eth_sel ? eth_pready :
                         smp_ctrl_sel ? smp_ctrl_pready :
                         fault_sel ? fault_pready : 1'b1;
    assign apb_pslverr = uart_sel ? uart_pslverr :
                         timer_sel ? timer_pslverr :
                         gpio_sel ? gpio_pslverr :
                         dma_sel ? dma_pslverr :
                         pic_sel ? pic_pslverr :
                         qspi_sel ? qspi_pslverr :
                         ddr4_status_sel ? ddr4_status_pslverr :
                         ddr4_cfg_sel    ? ddr4_cfg_pslverr :
                         crypto_sel      ? crypto_pslverr :
                         efuse_sel       ? efuse_pslverr :
                         pmu_sel         ? pmu_pslverr :
                         wdt_sel ? wdt_pslverr :
                         boot_status_sel ? boot_status_pslverr :
                         mmu_context_sel ? mmu_context_pslverr :
                         i2c_sel ? i2c_pslverr :
                         eth_sel ? eth_pslverr :
                         smp_ctrl_sel ? smp_ctrl_pslverr :
                         ipi_sel ? ipi_pslverr :
                         ipi_core1_sel ? ipi_core1_pslverr :
                         perf_sel ? perf_pslverr :
                         fault_sel ? fault_pslverr : 1'b0;

    wire uart_tx_int;
    wire uart_rx_int;
    // UART: apb_uart_16550 (real PC16550D). v1 apb_uart deleted after
    // signoff #19 validated the cutover. Serial line tied off in DUT;
    // loopback available via MCR[4] for verification.
    wire uart_16550_irq;
    wire uart_16550_rx_irq;
    wire uart_16550_tx_irq;
    // Preserve the established PIC bit1 aggregate IRQ contract while exposing
    // the RX-specific source on bit0 for product firmware.
    assign uart_tx_int = uart_16550_irq;
    assign uart_rx_int = uart_16550_rx_irq;
    apb_uart_16550 #(.TX_FIFO_DEPTH(16), .RX_FIFO_DEPTH(16)) u_apb_uart (
        .clk        (clk),
        .rst_n      (periph_rst_n),
        .psel       (uart_sel),
        .penable    (apb_penable),
        .pwrite     (apb_pwrite),
        .paddr      (apb_paddr[4:0]),
        .pstrb      (apb_pstrb),
        .pwdata     (apb_pwdata),
        .prdata     (uart_prdata),
        .pready     (uart_pready),
        .pslverr    (uart_pslverr),
        .uart_tx    (uart_tx),
        .uart_rx    (uart_rx),
        .uart_rts_n (uart_rts_n),
        .uart_cts_n (uart_cts_n),
        .uart_dtr_n (uart_dtr_n),
        .uart_dsr_n (uart_dsr_n),
        .uart_dcd_n (uart_dcd_n),
        .uart_ri_n  (uart_ri_n),
        .irq        (uart_16550_irq),
        .rx_irq     (uart_16550_rx_irq),
        .tx_irq     (uart_16550_tx_irq)
    );

    wire ipi_core0_reset_req;
    wire ipi_core1_reset_req;

    generate
    if (ENABLE_APB_FAULT_INJECTOR) begin : g_apb_fault_injector
        reg fault_wait;

        always @(posedge clk or negedge periph_rst_n) begin
            if (!periph_rst_n) begin
                fault_wait <= 1'b0;
            end else if (fault_sel && apb_penable && !fault_wait) begin
                fault_wait <= 1'b1;
            end else begin
                fault_wait <= 1'b0;
            end
        end

        assign fault_prdata  = 32'hBAD0_0BAD;
        assign fault_pready  = fault_wait;
        assign fault_pslverr = fault_sel & apb_penable & fault_wait;
    end else begin : g_no_apb_fault_injector
        assign fault_prdata  = 32'd0;
        assign fault_pready  = 1'b1;
        assign fault_pslverr = 1'b0;
    end
    endgenerate

    wire timer_int;
    apb_timer u_apb_timer (
        .pclk            (clk),
        .presetn         (periph_rst_n),

        .paddr           (apb_paddr),
        .psel            (timer_sel),
        .penable         (apb_penable),
        .pwrite          (apb_pwrite),
        .pwdata          (apb_pwdata),
        .prdata          (timer_prdata),
        .pready          (timer_pready),
        .pslverr         (timer_pslverr),

        .timer_int       (timer_int)
    );

    // Watchdog is the always-on APB block. Its expiry pulse feeds the SoC
    // reset aggregation in mips_soc_impl; the sticky STATUS bit survives the
    // resulting one-cycle reset of the bridge and other peripherals.
    apb_wdt u_apb_wdt (
        .clk        (clk),
        .rst_n      (rst_n),
        .psel       (wdt_sel),
        .penable    (apb_penable),
        .pwrite     (apb_pwrite),
        .paddr      (apb_paddr[4:0]),
        .pwdata     (apb_pwdata),
        .prdata     (wdt_prdata),
        .pready     (wdt_pready),
        .pslverr    (wdt_pslverr),
        .wdt_reset  (wdt_reset)
    );

    // Boot status is also always-on: raw rst_n represents POR/external reset,
    // while wdt_reset is recorded as a sticky cause without clearing state.
    apb_boot_status u_apb_boot_status (
        .clk        (clk),
        .rst_n      (rst_n),
        .wdt_reset  (wdt_reset),
        .psel       (boot_status_sel),
        .penable    (apb_penable),
        .pwrite     (apb_pwrite),
        .paddr      (apb_paddr[4:0]),
        .pwdata     (apb_pwdata),
        .prdata     (boot_status_prdata),
        .pready     (boot_status_pready),
        .pslverr    (boot_status_pslverr)
    );

    apb_mmu_context_status #(.TIMEOUT_CYCLES(64)) u_apb_mmu_context_status (
        .clk(clk), .rst_n(periph_rst_n), .psel(mmu_context_sel), .penable(apb_penable),
        .pwrite(apb_pwrite), .paddr(apb_paddr[7:0]), .pwdata(apb_pwdata),
        .prdata(mmu_context_prdata), .pready(mmu_context_pready),
        .pslverr(mmu_context_pslverr), .invalidate_valid(tlb_inv_en),
        .invalidate_asid(tlb_inv_asid), .invalidate_vpn(tlb_inv_vpn2),
        .invalidate_scope(tlb_inv_scope));
    assign tlb_inv_wired_floor = 6'd2;

    apb_perf_counters u_apb_perf_counters (
        .psel(perf_sel), .penable(apb_penable), .pwrite(apb_pwrite),
        .paddr(apb_paddr[7:0]), .prdata(perf_prdata),
        .pready(perf_pready), .pslverr(perf_pslverr),
        .cycle_count(perf_cycle_count), .retire_count(perf_retire_count),
        .icache_miss_count(perf_icache_miss_count),
        .dcache_miss_count(perf_dcache_miss_count),
        .branch_mispredict_count(perf_branch_mispredict_count),
        .mdu_stall_count(perf_mdu_stall_count),
        .c1_cycle_count(c1_perf_cycle_count),
        .c1_retire_count(c1_perf_retire_count),
        .c1_icache_miss_count(c1_perf_icache_miss_count),
        .c1_dcache_miss_count(c1_perf_dcache_miss_count),
        .c1_branch_mispredict_count(c1_perf_branch_mispredict_count),
        .c1_mdu_stall_count(c1_perf_mdu_stall_count)
    );

    generate
        if (ENABLE_DUAL_CORE_IPI) begin : g_dual_core_ipi
            apb_mmu_ipi_status #(.TIMEOUT_CYCLES(64)) u_apb_mmu_ipi_status (
                .clk(clk), .rst_n(periph_rst_n), .psel(ipi_sel),
                .penable(apb_penable), .pwrite(apb_pwrite),
                .paddr(apb_paddr[5:0]), .pwdata(apb_pwdata),
                .prdata(ipi_prdata), .pready(ipi_pready), .pslverr(ipi_pslverr),
                .target_present(ipi_target_present), .ack_valid(ipi_ack_valid),
                .ack_target(ipi_ack_target), .ack_generation(ipi_ack_generation),
                .invalidate_valid(ipi_invalidate_valid),
                .invalidate_target(ipi_invalidate_target),
                .invalidate_generation(ipi_invalidate_generation),
                .invalidate_asid(ipi_invalidate_asid),
                .invalidate_vpn(ipi_invalidate_vpn),
                .invalidate_scope(ipi_invalidate_scope),
                .core1_reset_req(ipi_core0_reset_req));
            apb_mmu_ipi_status #(.TIMEOUT_CYCLES(64), .TARGET_XOR(1'b1)) u_apb_mmu_ipi_core1_status (
                .clk(clk), .rst_n(periph_rst_n), .psel(ipi_core1_sel),
                .penable(apb_penable), .pwrite(apb_pwrite),
                .paddr(apb_paddr[5:0]), .pwdata(apb_pwdata),
                .prdata(ipi_core1_prdata), .pready(ipi_core1_pready), .pslverr(ipi_core1_pslverr),
                .target_present(ipi_target_present), .ack_valid(ipi_core1_ack_valid),
                .ack_target(ipi_core1_ack_target), .ack_generation(ipi_core1_ack_generation),
                .invalidate_valid(ipi_core1_invalidate_valid),
                .invalidate_target(ipi_core1_invalidate_target),
                .invalidate_generation(ipi_core1_invalidate_generation),
                .invalidate_asid(ipi_core1_invalidate_asid),
                .invalidate_vpn(ipi_core1_invalidate_vpn),
                .invalidate_scope(ipi_core1_invalidate_scope),
                .core1_reset_req(ipi_core1_reset_req));
            assign core1_reset_req = ipi_core0_reset_req | ipi_core1_reset_req;
        end else begin : g_no_dual_core_ipi
            assign ipi_prdata = 32'd0;
            assign ipi_pready = 1'b1;
            assign ipi_pslverr = 1'b0;
            assign ipi_invalidate_valid = 1'b0;
            assign ipi_invalidate_target = 1'b0;
            assign ipi_invalidate_generation = 8'd0;
            assign ipi_invalidate_asid = 8'd0;
            assign ipi_invalidate_vpn = 20'd0;
            assign ipi_invalidate_scope = 2'd0;
            assign ipi_core1_prdata = 32'd0;
            assign ipi_core1_pready = 1'b1;
            assign ipi_core1_pslverr = 1'b0;
            assign ipi_core1_invalidate_valid = 1'b0;
            assign ipi_core1_invalidate_target = 1'b0;
            assign ipi_core1_invalidate_generation = 8'd0;
            assign ipi_core1_invalidate_asid = 8'd0;
            assign ipi_core1_invalidate_vpn = 20'd0;
            assign ipi_core1_invalidate_scope = 2'd0;
            assign core1_reset_req = 1'b0;
        end
    endgenerate

    apb_ddr4_status u_apb_ddr4_status (
        .clk(clk), .rst_n(rst_n), .controller_present(ddr4_controller_present),
        .init_done(ddr4_init_done), .training_done(ddr4_training_done),
        .fatal_error(ddr4_fatal_error), .error_code(ddr4_error_code),
        .ecc_correctable_error(ddr4_ecc_correctable_error),
        .ecc_uncorrectable_error(ddr4_ecc_uncorrectable_error),
        .psel(ddr4_status_sel), .penable(apb_penable), .pwrite(apb_pwrite),
        .paddr(apb_paddr[4:0]), .pwdata(apb_pwdata), .prdata(ddr4_status_prdata),
        .pready(ddr4_status_pready), .pslverr(ddr4_status_pslverr)
    );

    wire qspi_irq;
    qspi_apb_integration #(
        .ENABLE_SHARED_ARB (ENABLE_QSPI_SHARED_ARB),
        .ENABLE_QUAD_IO    (ENABLE_QSPI_QUAD)
    ) u_qspi_apb_integration (
        .clk                  (clk),
        .rst_n                (periph_rst_n),
        .controller_present   (qspi_controller_present),
        .xip_timeout_sticky   (qspi_timeout_sticky),
        .error_event          (1'b0),
        .error_value          (32'h0000_0000),
        .psel                 (qspi_sel),
        .penable              (apb_penable),
        .pwrite               (apb_pwrite),
        .paddr                (apb_paddr),
        .pstrb                (apb_pstrb),
        .pwdata               (apb_pwdata),
        .prdata               (qspi_prdata),
        .pready               (qspi_pready),
        .pslverr              (qspi_pslverr),
        .spi_sclk             (spi_sclk),
        .spi_cs_n             (spi_cs_n),
        .spi_mosi             (spi_mosi),
        .spi_miso             (spi_miso),
        .qspi_io_i            (qspi_io_i),
        .qspi_io_o            (qspi_io_o),
        .qspi_io_oe           (qspi_io_oe),
        .shared_grant         (qspi_cmd_grant),
        .active               (qspi_active),
        .request              (qspi_cmd_req),
        .irq                  (qspi_irq)
    );

    apb_gpio #(
        .SPLIT_PAD_IF    (SPLIT_PAD_IF)
    ) u_apb_gpio (
        .pclk            (clk),
        .presetn         (periph_rst_n),

        .paddr           (apb_paddr[11:0]),
        .psel            (gpio_sel),
        .penable         (apb_penable),
        .pwrite          (apb_pwrite),
        .pwdata          (apb_pwdata),
        .prdata          (gpio_prdata),
        .pready          (gpio_pready),
        .pslverr         (gpio_pslverr),

        .gpio_pins       (gpio_pins),
        .gpio_in         (gpio_in),
        .gpio_out        (gpio_out),
        .gpio_oe         (gpio_oe)
    );

    // DMA v2 + v2.0 Gateway Ethernet MAC SG-DMA shared AXI4 Master arbitration
    wire [3:0]  dma_ch_int;
    wire        dma_int = |dma_ch_int;
    assign m_awlock  = 2'h0;
    assign m_awcache = 4'h0;
    assign m_awprot  = 3'h0;
    assign m_arlock  = 2'h0;
    assign m_arcache = 4'h0;
    assign m_arprot  = 3'h0;

    wire [3:0]  dma_m_awid, eth_m_awid;
    wire [31:0] dma_m_awaddr, eth_m_awaddr;
    wire [7:0]  dma_m_awlen, eth_m_awlen;
    wire [2:0]  dma_m_awsize, eth_m_awsize;
    wire [1:0]  dma_m_awburst, eth_m_awburst;
    wire        dma_m_awvalid, eth_m_awvalid;
    wire        dma_m_awready, eth_m_awready;
    wire [31:0] dma_m_wdata, eth_m_wdata;
    wire [3:0]  dma_m_wstrb, eth_m_wstrb;
    wire        dma_m_wlast, eth_m_wlast;
    wire        dma_m_wvalid, eth_m_wvalid;
    wire        dma_m_wready, eth_m_wready;
    wire        dma_m_bvalid, eth_m_bvalid;
    wire        dma_m_bready, eth_m_bready;
    wire [3:0]  dma_m_arid, eth_m_arid;
    wire [31:0] dma_m_araddr, eth_m_araddr;
    wire [7:0]  dma_m_arlen, eth_m_arlen;
    wire [2:0]  dma_m_arsize, eth_m_arsize;
    wire [1:0]  dma_m_arburst, eth_m_arburst;
    wire        dma_m_arvalid, eth_m_arvalid;
    wire        dma_m_arready, eth_m_arready;
    wire        dma_m_rvalid, eth_m_rvalid;
    wire        dma_m_rready, eth_m_rready;

    apb_axi_dma #(.N_CHANNELS(4)) u_apb_dma (
        .clk             (clk),
        .rst_n           (periph_rst_n),

        .paddr           (apb_paddr[11:0]),
        .psel            (dma_sel),
        .penable         (apb_penable),
        .pwrite          (apb_pwrite),
        .pwdata          (apb_pwdata),
        .prdata          (dma_prdata),
        .pready          (dma_pready),
        .pslverr         (dma_pslverr),

        .m_awid          (dma_m_awid),
        .m_awaddr        (dma_m_awaddr),
        .m_awlen         (dma_m_awlen),
        .m_awsize        (dma_m_awsize),
        .m_awburst       (dma_m_awburst),
        .m_awvalid       (dma_m_awvalid),
        .m_awready       (dma_m_awready),
        .m_wdata         (dma_m_wdata),
        .m_wstrb         (dma_m_wstrb),
        .m_wlast         (dma_m_wlast),
        .m_wvalid        (dma_m_wvalid),
        .m_wready        (dma_m_wready),
        .m_bid           (m_bid),
        .m_bresp         (m_bresp),
        .m_bvalid        (dma_m_bvalid),
        .m_bready        (dma_m_bready),
        .m_arid          (dma_m_arid),
        .m_araddr        (dma_m_araddr),
        .m_arlen         (dma_m_arlen),
        .m_arsize        (dma_m_arsize),
        .m_arburst       (dma_m_arburst),
        .m_arvalid       (dma_m_arvalid),
        .m_arready       (dma_m_arready),
        .m_rid           (m_rid),
        .m_rdata         (m_rdata),
        .m_rresp         (m_rresp),
        .m_rlast         (m_rlast),
        .m_rvalid        (dma_m_rvalid),
        .m_rready        (dma_m_rready),

        .ch_int          (dma_ch_int)
    );

    wire i2c_irq;
    wire eth_irq;
    wire smp_ipi_irq_c0;
    wire crypto_irq;
    wire ddr4_ecc_irq = ddr4_fatal_error | ddr4_ecc_uncorrectable_error;
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
    wire [31:0] irq_sources = {20'd0, ddr4_ctrl_irq, crypto_irq, fabric_timeout_irq, smp_ipi_irq_c0, eth_irq, i2c_irq, ddr4_ecc_irq, qspi_irq, dma_int, timer_int, uart_tx_int, uart_rx_int};
`else
    wire [31:0] irq_sources = {21'd0, crypto_irq, fabric_timeout_irq, smp_ipi_irq_c0, eth_irq, i2c_irq, ddr4_ecc_irq, qspi_irq, dma_int, timer_int, uart_tx_int, uart_rx_int};
`endif

    // -----------------------------------------------------------------------
    // 0x4000_6400: Hardware Security Crypto Accelerator (AES-128 + SHA-256 + TRNG)
    // 0x4000_6800: OTP / eFuse Root-of-Trust Controller
    // 0x4000_6C00: UPF Power Management & Peripheral Clock-Gating Sequencer
    // -----------------------------------------------------------------------
    wire [127:0] efuse_hw_root_key;
    wire [1:0]   efuse_lcs_unused;
    wire         efuse_sec_boot_unused;
    wire [31:0]  efuse_trim_unused;
    wire         pmu_c0_qreqn, pmu_c0_clk_en, pmu_c0_iso_en, pmu_c0_ret1n, pmu_c0_pwr_sw_en;
    wire         pmu_c1_qreqn, pmu_c1_clk_en, pmu_c1_iso_en, pmu_c1_ret1n, pmu_c1_pwr_sw_en;
    wire [7:0]   pmu_periph_cg_en;
    wire         crypto_clk;

    clkgate_icg u_icg_crypto (
        .clk_in  (clk),
        .enable  (pmu_periph_cg_en[7]),
        .test_en (scan_mode),
        .clk_out (crypto_clk)
    );

    apb_crypto_engine u_crypto (
        .pclk        (crypto_clk),
        .presetn     (periph_rst_n),
        .psel        (crypto_sel),
        .penable     (apb_penable),
        .pwrite      (apb_pwrite),
        .paddr       (apb_paddr[7:0]),
        .pwdata      (apb_pwdata),
        .prdata      (crypto_prdata),
        .pready      (crypto_pready),
        .pslverr     (crypto_pslverr),
        .irq         (crypto_irq),
        .hw_root_key (efuse_hw_root_key)
    );

    apb_efuse_ctrl u_efuse (
        .pclk             (clk),
        .presetn          (periph_rst_n),
        .psel             (efuse_sel),
        .penable          (apb_penable),
        .pwrite           (apb_pwrite),
        .paddr            (apb_paddr[7:0]),
        .pwdata           (apb_pwdata),
        .prdata           (efuse_prdata),
        .pready           (efuse_pready),
        .pslverr          (efuse_pslverr),
        .lcs_state        (efuse_lcs_unused),
        .jtag_lock_active (efuse_jtag_lock),
        .sec_boot_en      (efuse_sec_boot_unused),
        .hw_root_key      (efuse_hw_root_key),
        .analog_trim      (efuse_trim_unused)
    );

    apb_pmu u_pmu (
        .pclk             (clk),
        .presetn          (periph_rst_n),
        .psel             (pmu_sel),
        .penable          (apb_penable),
        .pwrite           (apb_pwrite),
        .paddr            (apb_paddr[7:0]),
        .pwdata           (apb_pwdata),
        .prdata           (pmu_prdata),
        .pready           (pmu_pready),
        .pslverr          (pmu_pslverr),
        .core0_wake_irq   (cpu_int),
        .core1_wake_irq   (smp_ipi_irq_c1 | smp_ext_irq_c1),
        .core0_qreqn      (pmu_c0_qreqn),
        .core0_qacceptn   (pmu_c0_qreqn),
        .core0_qdeny      (1'b0),
        .core0_clk_en     (pmu_c0_clk_en),
        .core0_iso_en     (pmu_c0_iso_en),
        .core0_ret1n      (pmu_c0_ret1n),
        .core0_pwr_sw_en  (pmu_c0_pwr_sw_en),
        .core0_pwr_sw_ack (pmu_c0_pwr_sw_en),
        .core1_qreqn      (pmu_c1_qreqn),
        .core1_qacceptn   (pmu_c1_qreqn),
        .core1_qdeny      (1'b0),
        .core1_clk_en     (pmu_c1_clk_en),
        .core1_iso_en     (pmu_c1_iso_en),
        .core1_ret1n      (pmu_c1_ret1n),
        .core1_pwr_sw_en  (pmu_c1_pwr_sw_en),
        .core1_pwr_sw_ack (pmu_c1_pwr_sw_en),
        .periph_cg_en     (pmu_periph_cg_en)
    );
    wire _unused_p0_sideband = &{1'b0, efuse_lcs_unused, efuse_sec_boot_unused,
                                 efuse_trim_unused,
                                 pmu_c0_clk_en, pmu_c0_iso_en, pmu_c0_ret1n,
                                 pmu_c1_clk_en, pmu_c1_iso_en, pmu_c1_ret1n, pmu_periph_cg_en[6:0]};
    wire [31:0] smp_irq_out_c0;
    wire [31:0] smp_irq_out_c1;

    generate
        if (ENABLE_GATEWAY_PERIPHS) begin : g_gateway_periphs
            // 0x4000_D000: Clean-room I2C Master (Linux i2c-ocores compatible)
            apb_i2c_master u_apb_i2c (
                .clk     (clk),
                .rst_n   (periph_rst_n),
                .psel    (i2c_sel),
                .penable (apb_penable),
                .pwrite  (apb_pwrite),
                .paddr   (apb_paddr[7:0]),
                .pwdata  (apb_pwdata),
                .prdata  (i2c_prdata),
                .pready  (i2c_pready),
                .pslverr (i2c_pslverr),
                .irq     (i2c_irq),
                .scl_i   (i2c_scl_i),
                .scl_o   (i2c_scl_o),
                .scl_oen (i2c_scl_oen),
                .sda_i   (i2c_sda_i),
                .sda_o   (i2c_sda_o),
                .sda_oen (i2c_sda_oen)
            );

            // Synchronize system reset into independent 50 MHz RMII clock domain
            wire rmii_rst_sync_n;
            reset_sync #(.STAGES(2)) u_rmii_rst_sync (
                .clk       (rmii_ref_clk),
                .rst_pre_n (periph_rst_n),
                .rst_n     (rmii_rst_sync_n)
            );
            wire rmii_rst_n = scan_mode ? rst_n : rmii_rst_sync_n;

            // 0x4000_E000: Clean-room Ethernet MAC (Linux ethoc compatible, RMII + AXI SG-DMA)
            eth_mac_top u_eth_mac (
                .clk          (clk),
                .rst_n        (periph_rst_n),
                .psel         (eth_sel),
                .penable      (apb_penable),
                .pwrite       (apb_pwrite),
                .paddr        (apb_paddr[11:0]),
                .pwdata       (apb_pwdata),
                .prdata       (eth_prdata),
                .pready       (eth_pready),
                .pslverr      (eth_pslverr),
                .eth_irq      (eth_irq),
                .m_awid       (eth_m_awid),
                .m_awaddr     (eth_m_awaddr),
                .m_awlen      (eth_m_awlen),
                .m_awsize     (eth_m_awsize),
                .m_awburst    (eth_m_awburst),
                .m_awvalid    (eth_m_awvalid),
                .m_awready    (eth_m_awready),
                .m_wdata      (eth_m_wdata),
                .m_wstrb      (eth_m_wstrb),
                .m_wlast      (eth_m_wlast),
                .m_wvalid     (eth_m_wvalid),
                .m_wready     (eth_m_wready),
                .m_bid        (m_bid),
                .m_bresp      (m_bresp),
                .m_bvalid     (eth_m_bvalid),
                .m_bready     (eth_m_bready),
                .m_arid       (eth_m_arid),
                .m_araddr     (eth_m_araddr),
                .m_arlen      (eth_m_arlen),
                .m_arsize     (eth_m_arsize),
                .m_arburst    (eth_m_arburst),
                .m_arvalid    (eth_m_arvalid),
                .m_arready    (eth_m_arready),
                .m_rid        (m_rid),
                .m_rdata      (m_rdata),
                .m_rresp      (m_rresp),
                .m_rlast      (m_rlast),
                .m_rvalid     (eth_m_rvalid),
                .m_rready     (eth_m_rready),
                .mdc          (eth_mdc),
                .mdio_o       (eth_mdio_o),
                .mdio_oen     (eth_mdio_oen),
                .mdio_i       (eth_mdio_i),
                .rmii_ref_clk (rmii_ref_clk),
                .rmii_rst_n   (rmii_rst_n),
                .rmii_txen    (rmii_txen),
                .rmii_txd     (rmii_txd),
                .rmii_crs_dv  (rmii_crs_dv),
                .rmii_rxd     (rmii_rxd)
            );

            // 0x4000_D800: Dual-Core SMP Control, Spin-Table Boot, 8-ch IPI Mailbox & IRQ Affinity
            wire [31:0] smp_c1_boot_addr_unused, smp_c1_boot_arg_unused;
            apb_smp_ctrl u_apb_smp_ctrl (
                .clk              (clk),
                .rst_n            (periph_rst_n),
                .psel             (smp_ctrl_sel),
                .penable          (apb_penable),
                .pwrite           (apb_pwrite),
                .paddr            (apb_paddr[11:0]),
                .pwdata           (apb_pwdata),
                .prdata           (smp_ctrl_prdata),
                .pready           (smp_ctrl_pready),
                .pslverr          (smp_ctrl_pslverr),
                .ext_irq_src      (irq_sources),
                .irq_out_c0       (smp_irq_out_c0),
                .irq_out_c1       (smp_irq_out_c1),
                .ipi_irq_c0       (smp_ipi_irq_c0),
                .ipi_irq_c1       (smp_ipi_irq_c1),
                .core1_boot_addr  (smp_c1_boot_addr_unused),
                .core1_boot_arg   (smp_c1_boot_arg_unused),
                .core1_release    (smp_core1_release),
                .core1_soft_reset (smp_core1_soft_reset)
            );
            assign smp_ext_irq_c1 = |smp_irq_out_c1;

            // Shared AXI4 Master Arbiter: apb_axi_dma (owner=0) vs eth_mac_top (owner=1)
            reg wr_busy, wr_owner;
            reg rd_busy, rd_owner;

            always @(posedge clk or negedge periph_rst_n) begin
                if (!periph_rst_n) begin
                    wr_busy  <= 1'b0;
                    wr_owner <= 1'b0;
                    rd_busy  <= 1'b0;
                    rd_owner <= 1'b0;
                end else begin
                    if (!wr_busy) begin
                        if (eth_m_awvalid && m_awready) begin
                            wr_busy  <= 1'b1;
                            wr_owner <= 1'b1;
                        end else if (dma_m_awvalid && m_awready) begin
                            wr_busy  <= 1'b1;
                            wr_owner <= 1'b0;
                        end
                    end else if (m_bvalid && m_bready) begin
                        wr_busy <= 1'b0;
                    end

                    if (!rd_busy) begin
                        if (eth_m_arvalid && m_arready) begin
                            rd_busy  <= 1'b1;
                            rd_owner <= 1'b1;
                        end else if (dma_m_arvalid && m_arready) begin
                            rd_busy  <= 1'b1;
                            rd_owner <= 1'b0;
                        end
                    end else if (m_rvalid && m_rready && m_rlast) begin
                        rd_busy <= 1'b0;
                    end
                end
            end

            wire wr_sel_eth = wr_busy ? wr_owner : eth_m_awvalid;
            wire rd_sel_eth = rd_busy ? rd_owner : eth_m_arvalid;

            assign m_awid        = wr_sel_eth ? eth_m_awid    : dma_m_awid;
            assign m_awaddr      = wr_sel_eth ? eth_m_awaddr  : dma_m_awaddr;
            assign m_awlen       = wr_sel_eth ? eth_m_awlen   : dma_m_awlen;
            assign m_awsize      = wr_sel_eth ? eth_m_awsize  : dma_m_awsize;
            assign m_awburst     = wr_sel_eth ? eth_m_awburst : dma_m_awburst;
            assign m_awvalid     = wr_busy ? 1'b0 : (eth_m_awvalid | dma_m_awvalid);
            assign eth_m_awready = !wr_busy && eth_m_awvalid && m_awready;
            assign dma_m_awready = !wr_busy && !eth_m_awvalid && dma_m_awvalid && m_awready;

            assign m_wdata       = wr_owner ? eth_m_wdata  : dma_m_wdata;
            assign m_wstrb       = wr_owner ? eth_m_wstrb  : dma_m_wstrb;
            assign m_wlast       = wr_owner ? eth_m_wlast  : dma_m_wlast;
            assign m_wvalid      = wr_busy ? (wr_owner ? eth_m_wvalid : dma_m_wvalid) : 1'b0;
            assign eth_m_wready  = wr_busy &&  wr_owner && m_wready;
            assign dma_m_wready  = wr_busy && !wr_owner && m_wready;

            assign eth_m_bvalid  = wr_busy &&  wr_owner && m_bvalid;
            assign dma_m_bvalid  = wr_busy && !wr_owner && m_bvalid;
            assign m_bready      = wr_busy ? (wr_owner ? eth_m_bready : dma_m_bready) : 1'b0;

            assign m_arid        = rd_sel_eth ? eth_m_arid    : dma_m_arid;
            assign m_araddr      = rd_sel_eth ? eth_m_araddr  : dma_m_araddr;
            assign m_arlen       = rd_sel_eth ? eth_m_arlen   : dma_m_arlen;
            assign m_arsize      = rd_sel_eth ? eth_m_arsize  : dma_m_arsize;
            assign m_arburst     = rd_sel_eth ? eth_m_arburst : dma_m_arburst;
            assign m_arvalid     = rd_busy ? 1'b0 : (eth_m_arvalid | dma_m_arvalid);
            assign eth_m_arready = !rd_busy && eth_m_arvalid && m_arready;
            assign dma_m_arready = !rd_busy && !eth_m_arvalid && dma_m_arvalid && m_arready;

            assign eth_m_rvalid  = rd_busy &&  rd_owner && m_rvalid;
            assign dma_m_rvalid  = rd_busy && !rd_owner && m_rvalid;
            assign m_rready      = rd_busy ? (rd_owner ? eth_m_rready : dma_m_rready) : 1'b0;
        end else begin : g_no_gateway_periphs
            assign i2c_prdata      = 32'd0; assign i2c_pready      = 1'b1; assign i2c_pslverr      = 1'b0;
            assign eth_prdata      = 32'd0; assign eth_pready      = 1'b1; assign eth_pslverr      = 1'b0;
            assign smp_ctrl_prdata = 32'd0; assign smp_ctrl_pready = 1'b1; assign smp_ctrl_pslverr = 1'b0;
            assign i2c_irq              = 1'b0;
            assign eth_irq              = 1'b0;
            assign smp_ipi_irq_c0       = 1'b0;
            assign smp_ipi_irq_c1       = 1'b0;
            assign smp_ext_irq_c1       = 1'b0;
            assign smp_irq_out_c0       = irq_sources;
            assign smp_irq_out_c1       = 32'd0;
            assign smp_core1_soft_reset = 1'b0;
            assign smp_core1_release    = 1'b0;
            assign i2c_scl_o            = 1'b0;
            assign i2c_scl_oen          = 1'b1;
            assign i2c_sda_o            = 1'b0;
            assign i2c_sda_oen          = 1'b1;
            assign eth_mdc              = 1'b0;
            assign eth_mdio_o           = 1'b1;
            assign eth_mdio_oen         = 1'b1;
            assign rmii_txen            = 1'b0;
            assign rmii_txd             = 2'b00;

            assign eth_m_awid = 4'd0; assign eth_m_awaddr = 32'd0; assign eth_m_awlen = 8'd0;
            assign eth_m_awsize = 3'd0; assign eth_m_awburst = 2'd0; assign eth_m_awvalid = 1'b0;
            assign eth_m_wdata = 32'd0; assign eth_m_wstrb = 4'd0; assign eth_m_wlast = 1'b0; assign eth_m_wvalid = 1'b0;
            assign eth_m_bready = 1'b0;
            assign eth_m_arid = 4'd0; assign eth_m_araddr = 32'd0; assign eth_m_arlen = 8'd0;
            assign eth_m_arsize = 3'd0; assign eth_m_arburst = 2'd0; assign eth_m_arvalid = 1'b0;
            assign eth_m_rready = 1'b0;
            assign eth_m_awready = 1'b0; assign eth_m_wready = 1'b0; assign eth_m_bvalid = 1'b0;
            assign eth_m_arready = 1'b0; assign eth_m_rvalid = 1'b0;

            assign m_awid        = dma_m_awid;
            assign m_awaddr      = dma_m_awaddr;
            assign m_awlen       = dma_m_awlen;
            assign m_awsize      = dma_m_awsize;
            assign m_awburst     = dma_m_awburst;
            assign m_awvalid     = dma_m_awvalid;
            assign dma_m_awready = m_awready;
            assign m_wdata       = dma_m_wdata;
            assign m_wstrb       = dma_m_wstrb;
            assign m_wlast       = dma_m_wlast;
            assign m_wvalid      = dma_m_wvalid;
            assign dma_m_wready  = m_wready;
            assign dma_m_bvalid  = m_bvalid;
            assign m_bready      = dma_m_bready;
            assign m_arid        = dma_m_arid;
            assign m_araddr      = dma_m_araddr;
            assign m_arlen       = dma_m_arlen;
            assign m_arsize      = dma_m_arsize;
            assign m_arburst     = dma_m_arburst;
            assign m_arvalid     = dma_m_arvalid;
            assign dma_m_arready = m_arready;
            assign dma_m_rvalid  = m_rvalid;
            assign m_rready      = dma_m_rready;
        end
    endgenerate

    // -----------------------------------------------------------------------
    // Interrupt controller: apb_vic. Registers 0x0/0x4/0x8 v1-compatible
    // (STATUS/MASK/ACTIVE == RAW/ENABLE/MASKED). Extra features (edge
    // trigger, priority, nesting, VEC_ID) at higher offsets. v1 apb_pic
    // was deleted after signoff #12 validated this cutover.
    // -----------------------------------------------------------------------
    wire [3:0] vic_vec_prio_unused;
    apb_vic #(.NUM_SOURCES(32)) u_apb_pic (
        .clk             (clk),
        .rst_n           (periph_rst_n),
        .psel            (pic_sel),
        .penable         (apb_penable),
        .pwrite          (apb_pwrite),
        .paddr           (apb_paddr[11:0]),
        .pwdata          (apb_pwdata),
        .prdata          (pic_prdata),
        .pready          (pic_pready),
        .pslverr         (pic_pslverr),
        .src_in          (smp_irq_out_c0),
        .irq             (cpu_int),
        .vec_id          (vic_vec_id),
        .vec_prio        (vic_vec_prio_unused)
    );

endmodule
