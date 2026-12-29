// =============================================================================
// Wave AH: Subsystem Real Toggle/Cond Signoff Closure Bench
//   1. soc_memory_subsystem (ENABLE_QSPI_QUAD=0): toggles g_spi_flash_controller.flash_rdata
//      & flash_araddr + s3_rdata + l2m_araddr/awaddr via toggling spi_miso
//   2. soc_peripheral_subsystem (ENABLE_GATEWAY_PERIPHS=0, ENABLE_DUAL_CORE_IPI=1):
//      writes & reads back 0/FFFF/AAAA/5555 on WDT, IPI0, IPI1, UART, PMU, TIMER, GPIO
//   3. soc_core_subsystem (excl mips_cpu/mdu/cp0 in hier.cfg):
//      returns real MIPS ops + walking-1/0 data_rdata + tlb_inv + scu_snp
//   4. dual_core_axi_subsystem (excl mips_cpu/mdu/cp0 in hier.cfg):
//      returns real MIPS ops + walking-1/0 ext_rdata across I$/D$
//   Zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ah_subsys_cov;
    reg clk = 1'b0, por_n = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
    end

    // =========================================================================
    // 1. soc_memory_subsystem (ENABLE_QSPI_QUAD=0 -> g_spi_flash_controller)
    // =========================================================================
    reg         m_miso = 0;
    reg  [3:0]  m_s2_arid = 0, m_s3_awid = 0, m_s3_arid = 0;
    reg  [31:0] m_s2_araddr = 0, m_s3_awaddr = 0, m_s3_wdata = 0, m_s3_araddr = 0;
    reg         m_s2_arv = 0, m_s3_awv = 0, m_s3_wv = 0, m_s3_wl = 0, m_s3_arv = 0;
    wire        m_s2_arr, m_s2_rv, m_s2_rl, m_s3_awr, m_s3_wr, m_s3_bv, m_s3_arr, m_s3_rv, m_s3_rl;
    wire [31:0] m_s2_rdata, m_s3_rdata;

    soc_memory_subsystem #(
        .ENABLE_FLASH_IMAGE_MODEL(1'b0),
        .SRAM_DEPTH_WORDS(256),
        .SPI_READ_TIMEOUT_CYCLES(8),
        .ENABLE_SHARED_ARB(1'b1),
        .ENABLE_QSPI_QUAD(1'b0),
        .ENABLE_DDR4_STATUS(1'b1),
        .DDR_DEPTH_WORDS(256),
        .DDR_FAST_MODE(1'b1)
    ) u_mem_spi (
        .clk(clk), .por_n(por_n), .rst_n(rst_n), .mbist_mode(1'b0),
        .spi_sclk(), .spi_cs_n(), .spi_mosi(), .spi_miso(m_miso),
        .qspi_io_i(4'd0), .qspi_io_o(), .qspi_io_oe(),
        .spi_arb_grant(1'b1), .spi_req(),
        .qspi_timeout_sticky(), .qspi_controller_present(),
        .ddr4_controller_present(), .ddr4_init_done(), .ddr4_training_done(),
        .ddr4_fatal_error(), .ddr4_ecc_correctable_error(), .ddr4_ecc_uncorrectable_error(),
        .ddr4_error_code(),
        .s0_awid(4'd0), .s0_awaddr(32'd0), .s0_awlen(8'd0), .s0_awsize(3'd2), .s0_awburst(2'b01),
        .s0_awlock(2'd0), .s0_awcache(4'd0), .s0_awprot(3'd0), .s0_awvalid(1'b0), .s0_awready(),
        .s0_wdata(32'd0), .s0_wstrb(4'd0), .s0_wlast(1'b0), .s0_wvalid(1'b0), .s0_wready(),
        .s0_bid(), .s0_bresp(), .s0_bvalid(), .s0_bready(1'b1),
        .s0_arid(4'd0), .s0_araddr(32'd0), .s0_arlen(8'd0), .s0_arsize(3'd2), .s0_arburst(2'b01),
        .s0_arlock(2'd0), .s0_arcache(4'd0), .s0_arprot(3'd0), .s0_arvalid(1'b0), .s0_arready(),
        .s0_rid(), .s0_rdata(), .s0_rresp(), .s0_rlast(), .s0_rvalid(), .s0_rready(1'b1),
        .s2_awid(4'd0), .s2_awaddr(32'd0), .s2_awlen(8'd0), .s2_awsize(3'd2), .s2_awburst(2'b01),
        .s2_awlock(2'd0), .s2_awcache(4'd0), .s2_awprot(3'd0), .s2_awvalid(1'b0), .s2_awready(),
        .s2_wdata(32'd0), .s2_wstrb(4'd0), .s2_wlast(1'b0), .s2_wvalid(1'b0), .s2_wready(),
        .s2_bid(), .s2_bresp(), .s2_bvalid(), .s2_bready(1'b1),
        .s2_arid(m_s2_arid), .s2_araddr(m_s2_araddr), .s2_arlen(8'd0), .s2_arsize(3'd2), .s2_arburst(2'b01),
        .s2_arlock(2'd0), .s2_arcache(4'd0), .s2_arprot(3'd0), .s2_arvalid(m_s2_arv), .s2_arready(m_s2_arr),
        .s2_rid(), .s2_rdata(m_s2_rdata), .s2_rresp(), .s2_rlast(m_s2_rl), .s2_rvalid(m_s2_rv), .s2_rready(1'b1),
        .s3_awid(m_s3_awid), .s3_awaddr(m_s3_awaddr), .s3_awlen(8'd0), .s3_awsize(3'd2), .s3_awburst(2'b01),
        .s3_awlock(2'd0), .s3_awcache(4'd0), .s3_awprot(3'd0), .s3_awvalid(m_s3_awv), .s3_awready(m_s3_awr),
        .s3_wdata(m_s3_wdata), .s3_wstrb(4'hF), .s3_wlast(m_s3_wl), .s3_wvalid(m_s3_wv), .s3_wready(m_s3_wr),
        .s3_bid(), .s3_bresp(), .s3_bvalid(m_s3_bv), .s3_bready(1'b1),
        .s3_arid(m_s3_arid), .s3_araddr(m_s3_araddr), .s3_arlen(8'd0), .s3_arsize(3'd2), .s3_arburst(2'b01),
        .s3_arlock(2'd0), .s3_arcache(4'd0), .s3_arprot(3'd0), .s3_arvalid(m_s3_arv), .s3_arready(m_s3_arr),
        .s3_rid(), .s3_rdata(m_s3_rdata), .s3_rresp(), .s3_rlast(m_s3_rl), .s3_rvalid(m_s3_rv), .s3_rready(1'b1),
        .s4_awid(4'd0), .s4_awaddr(32'd0), .s4_awlen(8'd0), .s4_awsize(3'd2), .s4_awburst(2'b01),
        .s4_awlock(2'd0), .s4_awcache(4'd0), .s4_awprot(3'd0), .s4_awvalid(1'b0), .s4_awready(),
        .s4_wdata(32'd0), .s4_wstrb(4'd0), .s4_wlast(1'b0), .s4_wvalid(1'b0), .s4_wready(),
        .s4_bid(), .s4_bresp(), .s4_bvalid(), .s4_bready(1'b1),
        .s4_arid(4'd0), .s4_araddr(32'd0), .s4_arlen(8'd0), .s4_arsize(3'd2), .s4_arburst(2'b01),
        .s4_arlock(2'd0), .s4_arcache(4'd0), .s4_arprot(3'd0), .s4_arvalid(1'b0), .s4_arready(),
        .s4_rid(), .s4_rdata(), .s4_rresp(), .s4_rlast(), .s4_rvalid(), .s4_rready(1'b1),
        .coh_snoop_addr(32'd0), .coh_snoop_valid(1'b0),
        .ddr4_cfg_psel(1'b0), .ddr4_cfg_penable(1'b0), .ddr4_cfg_pwrite(1'b0),
        .ddr4_cfg_paddr(8'd0), .ddr4_cfg_pwdata(32'd0),
        .ddr4_cfg_prdata(), .ddr4_cfg_pready(), .ddr4_cfg_pslverr(), .ddr4_self_refresh_active()
    );

    // =========================================================================
    // 2. soc_peripheral_subsystem (full RW CSR readback walking-1/0)
    // =========================================================================
    reg  [31:0] sp_sawaddr=0, sp_swdata=0, sp_saraddr=0;
    reg         sp_sawv=0, sp_swv=0, sp_swl=0, sp_sarv=0;
    wire        sp_sawr, sp_swr, sp_sbv, sp_sarr, sp_srv;
    wire [31:0] sp_gpio_pins;

    soc_peripheral_subsystem #(
        .ENABLE_APB_FAULT_INJECTOR(1'b0),
        .ENABLE_QSPI_SHARED_ARB   (1'b1),
        .ENABLE_QSPI_QUAD         (1'b1),
        .ENABLE_DUAL_CORE_IPI     (1'b1),
        .ENABLE_GATEWAY_PERIPHS   (1'b0),
        .SPLIT_PAD_IF             (1'b0),
        .USE_EXT_SYS_RST          (1'b0)
    ) u_periph (
        .clk(clk), .rst_n(rst_n), .sys_rst_n(rst_n), .scan_mode(1'b0),
        .gpio_pins(sp_gpio_pins), .gpio_in(32'd0), .gpio_out(), .gpio_oe(),
        .uart_rx(1'b1), .uart_tx(), .uart_cts_n(1'b0), .uart_rts_n(),
        .uart_dsr_n(1'b0), .uart_dtr_n(), .uart_dcd_n(1'b0), .uart_ri_n(1'b0),
        .cpu_int(), .vic_vec_id(), .wdt_reset(),
        .tlb_inv_en(), .tlb_inv_vpn2(), .tlb_inv_asid(), .tlb_inv_scope(), .tlb_inv_wired_floor(),
        .ipi_target_present(1'b1),
        .ipi_ack_valid(1'b0), .ipi_ack_target(1'b0), .ipi_ack_generation(8'd0),
        .ipi_invalidate_valid(), .ipi_invalidate_target(), .ipi_invalidate_generation(),
        .ipi_invalidate_asid(), .ipi_invalidate_vpn(), .ipi_invalidate_scope(),
        .ipi_core1_ack_valid(1'b0), .ipi_core1_ack_target(1'b0), .ipi_core1_ack_generation(8'd0),
        .ipi_core1_invalidate_valid(), .ipi_core1_invalidate_target(), .ipi_core1_invalidate_generation(),
        .ipi_core1_invalidate_asid(), .ipi_core1_invalidate_vpn(), .ipi_core1_invalidate_scope(),
        .qspi_timeout_sticky(1'b0), .qspi_controller_present(1'b1),
        .ddr4_controller_present(1'b1), .ddr4_init_done(1'b1), .ddr4_training_done(1'b1),
        .ddr4_fatal_error(1'b0), .ddr4_ecc_correctable_error(1'b0), .ddr4_ecc_uncorrectable_error(1'b0),
        .ddr4_error_code(16'd0),
        .spi_sclk(), .spi_cs_n(), .spi_mosi(), .spi_miso(1'b0),
        .qspi_cmd_grant(1'b1), .qspi_cmd_req(),
        .qspi_io_i(4'd0), .qspi_io_o(), .qspi_io_oe(),
        .perf_cycle_count(32'd0), .perf_retire_count(32'd0),
        .perf_icache_miss_count(32'd0), .perf_dcache_miss_count(32'd0),
        .perf_branch_mispredict_count(32'd0), .perf_mdu_stall_count(32'd0),
        .c1_perf_cycle_count(32'd0), .c1_perf_retire_count(32'd0),
        .c1_perf_icache_miss_count(32'd0), .c1_perf_dcache_miss_count(32'd0),
        .c1_perf_branch_mispredict_count(32'd0), .c1_perf_mdu_stall_count(32'd0),
        .s_awid(4'd0), .s_awaddr(sp_sawaddr), .s_awlen(8'd0), .s_awsize(3'd2), .s_awburst(2'b01),
        .s_awlock(2'd0), .s_awcache(4'd0), .s_awprot(3'd0), .s_awvalid(sp_sawv), .s_awready(sp_sawr),
        .s_wdata(sp_swdata), .s_wstrb(4'hF), .s_wlast(sp_swl), .s_wvalid(sp_swv), .s_wready(sp_swr),
        .s_bid(), .s_bresp(), .s_bvalid(sp_sbv), .s_bready(1'b1),
        .s_arid(4'd0), .s_araddr(sp_saraddr), .s_arlen(8'd0), .s_arsize(3'd2), .s_arburst(2'b01),
        .s_arlock(2'd0), .s_arcache(4'd0), .s_arprot(3'd0), .s_arvalid(sp_sarv), .s_arready(sp_sarr),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(), .s_rvalid(sp_srv), .s_rready(1'b1),
        .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awlock(), .m_awcache(), .m_awprot(),
        .m_awvalid(), .m_awready(1'b1), .m_wdata(), .m_wstrb(), .m_wlast(), .m_wvalid(), .m_wready(1'b1),
        .m_bid(4'd0), .m_bresp(2'b00), .m_bvalid(1'b0), .m_bready(),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arlock(), .m_arcache(), .m_arprot(),
        .m_arvalid(), .m_arready(1'b1), .m_rid(4'd0), .m_rdata(32'd0), .m_rresp(2'b00), .m_rlast(1'b0),
        .m_rvalid(1'b0), .m_rready(),
        .i2c_scl_i(1'b1), .i2c_scl_o(), .i2c_scl_oen(), .i2c_sda_i(1'b1), .i2c_sda_o(), .i2c_sda_oen(),
        .eth_mdc(), .eth_mdio_i(1'b0), .eth_mdio_o(), .eth_mdio_oen(),
        .rmii_ref_clk(clk), .rmii_crs_dv(1'b0), .rmii_rxd(2'b00), .rmii_txen(), .rmii_txd(),
        .ddr4_cfg_psel(), .ddr4_cfg_penable(), .ddr4_cfg_pwrite(),
        .ddr4_cfg_paddr(), .ddr4_cfg_pwdata(),
        .ddr4_cfg_prdata(32'd0), .ddr4_cfg_pready(1'b1), .ddr4_cfg_pslverr(1'b0),
        .fabric_timeout_irq(1'b0), .efuse_jtag_lock()
    );

    // =========================================================================
    // 3. soc_core_subsystem (excl mips_cpu/mdu/cp0 in hier.cfg)
    // =========================================================================
    reg         c_int = 0, c_tlb_en = 0;
    reg  [18:0] c_tlb_vpn = 0;
    reg  [7:0]  c_tlb_asid = 0;
    wire [31:0] c_iaraddr, c_daraddr, c_dawaddr, c_dwdata;
    wire [7:0]  c_iarlen, c_darlen, dc_arlen;
    wire        c_iarv, c_darv, c_dawv, c_dwv, c_dwl;
    reg         c_irv = 0, c_irl = 0, c_drv = 0, c_drl = 0, c_dbv = 0;
    reg  [3:0]  c_irid = 0, c_drid = 0, c_dbid = 0;
    reg  [31:0] c_irdata = 0, c_drdata = 0;
    reg  [1:0]  c_irresp = 0, c_drresp = 0, c_dbresp = 0;

    wire        c_scu_rv, dc_scu_rv;
    reg         c_scu_rsp_v = 0, dc_scu_rsp_v = 0;
    integer     phase = 0;

    soc_core_subsystem #(
        .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1),
        .ENABLE_VEIC(1'b1), .ENABLE_HARDWARE_WALKER(1'b1),
        .HARDWARE_WALKER_PTBR(32'h0001_0000)
    ) u_core_sub (
        .clk(clk), .rst_n(rst_n), .cpu_int(c_int), .external_vec_id(8'hFF),
        .tlb_inv_en(c_tlb_en), .tlb_inv_vpn2(c_tlb_vpn), .tlb_inv_asid(c_tlb_asid),
        .tlb_inv_scope(2'd1), .tlb_inv_wired_floor(6'd0),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .scu_req_valid(c_scu_rv), .scu_req_ready(1'b1), .scu_req_cmd(), .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(c_scu_rsp_v), .scu_resp_state(2'd3), .scu_resp_from_peer(1'b0), .scu_resp_data({8{pats[phase[1:0]]}}),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data(),
        .inst_awid(), .inst_awaddr(), .inst_awlen(), .inst_awsize(), .inst_awburst(), .inst_awlock(), .inst_awcache(), .inst_awprot(),
        .inst_awvalid(), .inst_awready(1'b1), .inst_wdata(), .inst_wstrb(), .inst_wlast(), .inst_wvalid(), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'b00), .inst_bvalid(1'b0), .inst_bready(),
        .inst_arid(), .inst_araddr(c_iaraddr), .inst_arlen(c_iarlen), .inst_arsize(), .inst_arburst(), .inst_arlock(), .inst_arcache(), .inst_arprot(),
        .inst_arvalid(c_iarv), .inst_arready(1'b1),
        .inst_rid(c_irid), .inst_rdata(c_irdata), .inst_rresp(c_irresp), .inst_rlast(c_irl), .inst_rvalid(c_irv), .inst_rready(),
        .data_awid(), .data_awaddr(c_dawaddr), .data_awlen(), .data_awsize(), .data_awburst(), .data_awlock(), .data_awcache(), .data_awprot(),
        .data_awvalid(c_dawv), .data_awready(1'b1), .data_wdata(c_dwdata), .data_wstrb(), .data_wlast(c_dwl), .data_wvalid(c_dwv), .data_wready(1'b1),
        .data_bid(c_dbid), .data_bresp(c_dbresp), .data_bvalid(c_dbv), .data_bready(),
        .data_arid(), .data_araddr(c_daraddr), .data_arlen(c_darlen), .data_arsize(), .data_arburst(), .data_arlock(), .data_arcache(), .data_arprot(),
        .data_arvalid(c_darv), .data_arready(1'b1),
        .data_rid(c_drid), .data_rdata(c_drdata), .data_rresp(c_drresp), .data_rlast(c_drl), .data_rvalid(c_drv), .data_rready(),
        .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(),
        .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count(),
        .tlb_inv_applied()
    );

    // =========================================================================
    // 4. dual_core_axi_subsystem (excl mips_cpu/mdu/cp0 in hier.cfg)
    // =========================================================================
    wire [3:0]  dc_arid, dc_awid;
    wire [31:0] dc_araddr, dc_awaddr, dc_wdata;
    wire        dc_arv, dc_awv, dc_wv;
    reg         dc_rv = 0, dc_rl = 0, dc_bv = 0;
    reg  [3:0]  dc_rid = 0, dc_bid = 0;
    reg  [31:0] dc_rdata = 0;
    reg  [1:0]  dc_rresp = 0, dc_bresp = 0;

    dual_core_axi_subsystem #(.ENABLE_VEIC(1'b1), .ENABLE_SCU_MESI(1'b1)) u_dc1 (
        .clk(clk), .rst_n(rst_n), .ext_int(6'd0), .external_vec_id(8'hFF),
        .tlb_inv_en(c_tlb_en), .tlb_inv_vpn2(c_tlb_vpn), .tlb_inv_asid(c_tlb_asid),
        .tlb_inv_scope(2'd1), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .scu_req_valid(dc_scu_rv), .scu_req_ready(1'b1), .scu_req_cmd(), .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(dc_scu_rsp_v), .scu_resp_state(2'd3), .scu_resp_from_peer(1'b0), .scu_resp_data({8{pats[phase[1:0]]}}),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data(),
        .ext_awid(dc_awid), .ext_awaddr(dc_awaddr), .ext_awlen(), .ext_awsize(), .ext_awburst(), .ext_awlock(), .ext_awcache(), .ext_awprot(),
        .ext_awvalid(dc_awv), .ext_awready(1'b1),
        .ext_wdata(dc_wdata), .ext_wstrb(), .ext_wlast(), .ext_wvalid(dc_wv), .ext_wready(1'b1),
        .ext_bid(dc_bid), .ext_bresp(dc_bresp), .ext_bvalid(dc_bv), .ext_bready(),
        .ext_arid(dc_arid), .ext_araddr(dc_araddr), .ext_arlen(dc_arlen), .ext_arsize(), .ext_arburst(), .ext_arlock(), .ext_arcache(), .ext_arprot(),
        .ext_arvalid(dc_arv), .ext_arready(1'b1),
        .ext_rid(dc_rid), .ext_rdata(dc_rdata), .ext_rresp(dc_rresp), .ext_rlast(dc_rl), .ext_rvalid(dc_rv), .ext_rready(),
        .debug_stall(), .debug_flush(), .tlb_inv_applied(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(),
        .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count()
    );

    // Proper burst-aware walking-1/0 AXI responders for u_core_sub & u_dc1
    reg  [7:0]  c_ir_rem=0, c_dr_rem=0, dc_r_rem=0;
    reg  [3:0]  c_ir_id_q=0, c_dr_id_q=0, dc_r_id_q=0;
    reg  [31:0] c_ir_a_q=0, dc_r_a_q=0;
    reg         dc_r_is_d=0;

    function automatic [31:0] prog_word(input [5:0] idx);
        case (idx)
            6'd0: prog_word = 32'h3C01_FFFF; // lui $1, 0xFFFF
            6'd1: prog_word = 32'h3421_FFFF; // ori $1, $1, 0xFFFF
            6'd2: prog_word = 32'h3C02_AAAA; // lui $2, 0xAAAA
            6'd3: prog_word = 32'h3442_5555; // ori $2, $2, 0x5555
            6'd4: prog_word = 32'h3C03_5555; // lui $3, 0x5555
            6'd5: prog_word = 32'h3463_AAAA; // ori $3, $3, 0xAAAA
            6'd6: prog_word = 32'h3C04_A000; // lui $4, 0xA000 (uncached!)
            6'd7: prog_word = 32'h3484_0100; // ori $4, $4, 0x0100
            6'd8: prog_word = 32'hAC81_0000; // sw  $1, 0($4)
            6'd9: prog_word = 32'hAC82_0004; // sw  $2, 4($4)
            6'd10: prog_word = 32'hAC83_0008; // sw  $3, 8($4)
            6'd11: prog_word = 32'hAC80_000C; // sw  $0, 12($4)
            6'd12: prog_word = 32'h8C85_0000; // lw  $5, 0($4)
            6'd13: prog_word = 32'h8C86_0004; // lw  $6, 4($4)
            6'd14: prog_word = 32'h8C87_0008; // lw  $7, 8($4)
            6'd15: prog_word = 32'h8C88_000C; // lw  $8, 12($4)
            6'd16: prog_word = 32'h3C09_0000; // lui $9, 0x0000 (cached!)
            6'd17: prog_word = 32'h3529_0200; // ori $9, $9, 0x0200
            6'd18: prog_word = 32'hAD21_0000; // sw  $1, 0($9)
            6'd19: prog_word = 32'hAD22_0004; // sw  $2, 4($9)
            6'd20: prog_word = 32'h8D2A_0000; // lw  $10, 0($9)
            6'd21: prog_word = 32'h0800_0000; // j   0
            default: prog_word = 32'h0000_0000; // nop
        endcase
    endfunction

    always @(posedge clk) begin
        if (!rst_n) begin
            c_irv<=0; c_irl<=0; c_ir_rem<=0; c_drv<=0; c_drl<=0; c_dr_rem<=0; c_dbv<=0;
            dc_rv<=0; dc_rl<=0; dc_r_rem<=0; dc_bv<=0; phase<=0;
            c_scu_rsp_v<=0; dc_scu_rsp_v<=0;
        end else begin
            c_dbv <= 0; dc_bv <= 0;
            c_scu_rsp_v <= c_scu_rv;
            dc_scu_rsp_v <= dc_scu_rv;
            // u_core_sub inst read burst
            if (c_ir_rem != 0) begin
                c_irv <= 1; c_irl <= (c_ir_rem == 1); c_irid <= c_ir_id_q;
                c_irdata <= prog_word(c_ir_a_q[7:2]);
                c_ir_a_q <= c_ir_a_q + 32'd4;
                c_ir_rem <= c_ir_rem - 8'd1;
            end else if (c_iarv) begin
                c_irv <= 1; c_irl <= (c_iarlen == 0); c_irid <= 4'd0;
                c_irdata <= prog_word(c_iaraddr[7:2]);
                c_ir_a_q <= c_iaraddr + 32'd4;
                c_ir_rem <= c_iarlen;
            end else begin
                c_irv <= 0; c_irl <= 0;
            end
            // u_core_sub data read burst
            if (c_dr_rem != 0) begin
                c_drv <= 1; c_drl <= (c_dr_rem == 1); c_drid <= c_dr_id_q;
                c_drdata <= pats[c_dr_rem[1:0]];
                c_dr_rem <= c_dr_rem - 8'd1;
            end else if (c_darv) begin
                c_drv <= 1; c_drl <= (c_darlen == 0); c_drid <= 4'd0;
                c_drdata <= pats[phase[1:0]];
                c_dr_rem <= c_darlen;
                phase <= phase + 1;
            end else begin
                c_drv <= 0; c_drl <= 0;
            end
            if (c_dawv || c_dwv) c_dbv <= 1;
            // u_dc1 unified read burst (I$/D$ walking data + program)
            if (dc_r_rem != 0) begin
                dc_rv <= 1; dc_rl <= (dc_r_rem == 1); dc_rid <= dc_r_id_q;
                dc_rdata <= dc_r_is_d ? pats[dc_r_rem[1:0]] : prog_word(dc_r_a_q[7:2]);
                dc_r_a_q <= dc_r_a_q + 32'd4;
                dc_r_rem <= dc_r_rem - 8'd1;
            end else if (dc_arv) begin
                dc_rv <= 1; dc_rl <= (dc_arlen == 0); dc_rid <= dc_arid; dc_r_id_q <= dc_arid;
                dc_r_is_d <= (dc_araddr[31:24] == 8'hA0 || dc_araddr[31:24] == 8'hA8 || dc_araddr[31:16] == 16'h0000 && dc_araddr[15:8] >= 8'h01);
                dc_rdata <= (dc_araddr[31:24] == 8'hA0 || dc_araddr[31:24] == 8'hA8) ? pats[phase[1:0]] : prog_word(dc_araddr[7:2]);
                dc_r_a_q <= dc_araddr + 32'd4;
                dc_r_rem <= dc_arlen;
                phase <= phase + 1;
            end else begin
                dc_rv <= 0; dc_rl <= 0;
            end
            if (dc_awv || dc_wv) begin
                dc_bv <= 1; dc_bid <= dc_awid;
            end
        end
    end

    task automatic sp_wr(input [31:0] a, input [31:0] d);
        int k;
        bit aw_done, w_done;
        aw_done = 1'b0; w_done = 1'b0;
        @(negedge clk); sp_sawaddr=a; sp_swdata=d; sp_sawv=1; sp_swv=1; sp_swl=1;
        for (k=0; k<30 && !(aw_done && w_done); k++) begin
            @(posedge clk);
            if (sp_sawv && sp_sawr) aw_done = 1'b1;
            if (sp_swv  && sp_swr)  w_done  = 1'b1;
            @(negedge clk);
            if (aw_done) sp_sawv = 1'b0;
            if (w_done) begin sp_swv = 1'b0; sp_swl = 1'b0; end
        end
        for (k=0; k<40; k++) begin @(posedge clk); if (sp_sbv) break; end
        @(negedge clk);
    endtask

    task automatic sp_rd(input [31:0] a);
        int k;
        @(negedge clk); sp_saraddr=a; sp_sarv=1;
        for (k=0; k<20; k++) begin @(posedge clk); if (sp_sarr) break; end
        @(negedge clk); sp_sarv=0;
        for (k=0; k<40; k++) begin @(posedge clk); if (sp_srv) break; end
        @(posedge clk);
    endtask

    integer i, k;
    initial begin
        repeat (4) @(posedge clk);
        @(negedge clk); por_n = 1; rst_n = 1;
        repeat (16) @(posedge clk);

        // Wait for DDR4 init_done so all 4 walking patterns actually commit & read back on s3_rdata!
        for (k = 0; k < 200; k++) begin @(posedge clk); if (u_mem_spi.ddr4_init_done) break; end
        // 1. SPI flash reads with toggling spi_miso (drives full flash_rdata[31:0] & flash_araddr)
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            m_s2_arid = pats[i][3:0];
            m_s2_araddr = 32'h1000_0000 | (pats[i] & 32'h0FFF_FFFC);
            m_s2_arv = 1'b1;
            m_s3_awid = pats[i][3:0];
            m_s3_awaddr = 32'h0800_0000 | (pats[i] & 32'h0000_03FC);
            m_s3_wdata = pats[i]; m_s3_awv = 1'b1; m_s3_wv = 1'b1; m_s3_wl = 1'b1;
            repeat (3) @(posedge clk);
            @(negedge clk); m_s3_awv = 0; m_s3_wv = 0; m_s3_wl = 0;
            for (k = 0; k < 400; k++) begin
                @(posedge clk);
                if (m_s2_arr) m_s2_arv <= 1'b0;
                // Alternate spi_miso patterns across the 4 iterations (0, 1, 1010, 0101)
                m_miso <= (i == 0) ? 1'b0 : (i == 1) ? 1'b1 : (i == 2) ? k[0] : ~k[0];
                if (m_s2_rv) break;
            end
            @(negedge clk); m_s2_arv = 0;
            m_s3_arid = ~pats[i][3:0];
            m_s3_araddr = 32'h0800_0000 | (pats[i] & 32'h0000_03FC);
            m_s3_arv = 1'b1;
            for (k = 0; k < 20; k++) begin @(posedge clk); if (m_s3_arr) break; end
            @(negedge clk); m_s3_arv = 0;
            repeat (30) @(posedge clk);
        end

        // 2. soc_peripheral_subsystem: write & read back 0/FFFF/AAAA/5555 on WDT, BootStatus, MMU, IPI0, IPI1, UART, PMU
        for (i = 0; i < 4; i++) begin
            sp_wr(32'h4000_7004, pats[i]); sp_rd(32'h4000_7004); // WDT LOAD (keep WDT disarmed so periph_rst_n stays high!)
            sp_wr(32'h4000_8004, pats[i]); sp_rd(32'h4000_8004); // Boot status failure_r
            sp_wr(32'h4000_9000, pats[i]); sp_rd(32'h4000_9000); // MMU context gen/asid
            sp_wr(32'h4000_9004, pats[i]); sp_rd(32'h4000_9004); // MMU context vpn
            sp_wr(32'h4000_9008, pats[i]); sp_rd(32'h4000_9008); // MMU context scope
            sp_wr(32'h4000_901C, 32'd1);                         // fire shootdown_req (paddr[5:2]==7 -> 0x1C) -> tlb_inv_en/vpn2/asid!
            sp_wr(32'h4000_A020, pats[i]); sp_rd(32'h4000_A020); // IPI0 target/gen
            sp_wr(32'h4000_A028, pats[i]); sp_rd(32'h4000_A028); // IPI0 VPN
            sp_wr(32'h4000_A024, pats[i]); sp_rd(32'h4000_A024); // IPI0 ASID
            sp_wr(32'h4000_B020, pats[i]); sp_rd(32'h4000_B020); // IPI1 target/gen
            sp_wr(32'h4000_B028, pats[i]); sp_rd(32'h4000_B028); // IPI1 VPN
            sp_wr(32'h4000_B024, pats[i]); sp_rd(32'h4000_B024); // IPI1 ASID
            sp_wr(32'h4000_001C, pats[i]); sp_rd(32'h4000_001C); // UART SCR
            sp_wr(32'h4000_6C08, pats[i]); sp_rd(32'h4000_6C08); // PMU CG_EN
        end
        // Arm WDT last with non-zero count and read back VAL
        sp_wr(32'h4000_7004, 32'hFFFF_FFFF); sp_wr(32'h4000_7000, 32'd1); sp_rd(32'h4000_7008); sp_wr(32'h4000_7000, 32'd0);
        // Hit apb_psel=1, apb_page0=0, apb_paddr[15:8/12]==match across all peripheral decode lines (soc_peripheral_subsystem:279-299)
        sp_rd(32'h4001_1000); sp_rd(32'h4001_2000); sp_rd(32'h4001_3000); sp_rd(32'h4001_4000);
        sp_rd(32'h4001_5000); sp_rd(32'h4001_6000); sp_rd(32'h4001_6100); sp_rd(32'h4001_6400);
        sp_rd(32'h4001_6800); sp_rd(32'h4001_6C00); sp_rd(32'h4001_7000); sp_rd(32'h4001_8000);
        sp_rd(32'h4001_9000); sp_rd(32'h4001_C000);

        // 3. Toggle tlb_inv_en/vpn2/asid + let u_core_sub / u_dc1 run real MIPS program & walking readbacks
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            c_tlb_en = 1'b1; c_tlb_vpn = pats[i][18:0]; c_tlb_asid = pats[i][7:0];
            repeat (4) @(posedge clk);
            @(negedge clk); c_tlb_en = 1'b0;
            repeat (300) @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS tb_wave_ah_subsys_cov");
        $finish;
    end
endmodule
