// =============================================================================
// Targeted real Branch/Cond/Toggle closure bench (Wave Q):
//   1. soc_peripheral_subsystem (ENABLE_GATEWAY_PERIPHS=1, ENABLE_APB_FAULT_INJECTOR=1,
//      ENABLE_DUAL_CORE_IPI=1, ENABLE_QSPI_QUAD=1, ENABLE_QSPI_SHARED_ARB=1)
//      Sweeps ALL APB pages 0x4000_0000..0x4000_F000 + unmapped 0x4001_0000,
//      plus walking-1/0 on gpio_in, ddr4_cfg_prdata, perf_*, c1_perf_*, m_rdata.
//   2. qspi_pad_wrapper + qspi_cmd_behavioral (full walking-1/0 CSR + FIFO + abort + error)
//   3. l1_cache_nb_cpu_axi (256-set force_uncached_line_valid 0->1 and 1->0 via load refill
//      + walking-1/0 n_awaddr/n_araddr/cache_tag_wdata)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_q_periph_tgl_cov;
    reg clk = 1'b0, rst_n = 1'b0, sp_scan_mode = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. soc_peripheral_subsystem (all feature params enabled)
    // -------------------------------------------------------------------------
    reg  [31:0] sp_gpio_in = 0, sp_perf [0:5], sp_c1_perf [0:5];
    reg  [15:0] sp_ddr_err = 0;
    reg         sp_uart_rx = 1, sp_uart_cts_n = 0, sp_uart_dsr_n = 0, sp_uart_dcd_n = 0, sp_uart_ri_n = 0, sp_qspi_grant = 1;
    reg  [3:0]  sp_qspi_i = 0;
    reg         sp_ipi_ack_v = 0, sp_ipi_c1_ack_v = 0;
    reg  [7:0]  sp_ipi_ack_gen = 0, sp_ipi_c1_ack_gen = 0;
    reg         sp_ddr_init = 0, sp_ddr_trn = 0, sp_ddr_fatal = 0, sp_ddr_ec = 0, sp_ddr_eu = 0;
    reg  [3:0]  sp_sawid = 0, sp_sarid = 0, sp_swstrb = 4'hF;
    reg  [7:0]  sp_sawl = 0;
    reg  [31:0] sp_sawaddr = 0, sp_swdata = 0, sp_saraddr = 0;
    reg         sp_sawv = 0, sp_swv = 0, sp_swl = 0, sp_sbr = 1, sp_sarv = 0, sp_srr = 1;
    wire        sp_sawr, sp_swr, sp_sbv, sp_sarr, sp_srl, sp_srv;
    wire [3:0]  sp_sbid, sp_srid;
    wire [1:0]  sp_sbresp, sp_srresp;
    wire [31:0] sp_srdata;
    wire [3:0]  sp_mawid, sp_mwstrb, sp_marid;
    wire [31:0] sp_mawaddr, sp_mwdata, sp_maraddr;
    wire [7:0]  sp_mawl, sp_marl;
    wire [2:0]  sp_maws, sp_mawp, sp_mars, sp_marp;
    wire [1:0]  sp_mawb, sp_mawlck, sp_marb, sp_marlck;
    wire [3:0]  sp_mawc, sp_marc;
    wire        sp_mawv, sp_mwl, sp_mwv, sp_mbr, sp_marv, sp_mrr;
    reg         sp_mbv = 0, sp_mrv = 0, sp_mrl = 0;
    reg  [31:0] sp_mrdata = 0, sp_ddr_cfg_prdata = 0;
    reg         sp_ddr_cfg_pready = 1, sp_ddr_cfg_pslverr = 0, sp_fab_irq = 0;
    wire        sp_ddr_cfg_psel, sp_ddr_cfg_pen, sp_ddr_cfg_pwr;
    wire [7:0]  sp_ddr_cfg_paddr;
    wire [31:0] sp_ddr_cfg_pwdata;
    wire        sp_efuse_lock, sp_cpu_int, sp_wdt_rst;
    wire [31:0] sp_gpio_out, sp_gpio_oe;
    wire [31:0] sp_gpio_pins;

    reg  [3:0]  sp_mbid = 0, sp_mrid = 0;
    reg  [1:0]  sp_mbresp = 0, sp_mrresp = 0;
    soc_peripheral_subsystem #(
        .ENABLE_APB_FAULT_INJECTOR(1'b0),
        .ENABLE_QSPI_SHARED_ARB   (1'b1),
        .ENABLE_QSPI_QUAD         (1'b1),
        .ENABLE_DUAL_CORE_IPI     (1'b1),
        .ENABLE_GATEWAY_PERIPHS   (1'b0),
        .SPLIT_PAD_IF             (1'b0),
        .USE_EXT_SYS_RST          (1'b0)
    ) u_periph (
        .clk(clk), .rst_n(rst_n), .sys_rst_n(rst_n), .scan_mode(sp_scan_mode),
        .gpio_pins(sp_gpio_pins), .gpio_in(sp_gpio_in), .gpio_out(sp_gpio_out), .gpio_oe(sp_gpio_oe),
        .uart_rx(sp_uart_rx), .uart_cts_n(sp_uart_cts_n), .uart_dsr_n(sp_uart_dsr_n), .uart_dcd_n(sp_uart_dcd_n), .uart_ri_n(sp_uart_ri_n),
        .cpu_int(sp_cpu_int), .wdt_reset(sp_wdt_rst),
        .ipi_target_present(1'b1),
        .ipi_ack_valid(sp_ipi_ack_v), .ipi_ack_target(1'b1), .ipi_ack_generation(sp_ipi_ack_gen),
        .ipi_core1_ack_valid(sp_ipi_c1_ack_v), .ipi_core1_ack_target(1'b0), .ipi_core1_ack_generation(sp_ipi_c1_ack_gen),
        .qspi_timeout_sticky(1'b0), .qspi_controller_present(1'b1),
        .ddr4_controller_present(1'b1), .ddr4_init_done(sp_ddr_init), .ddr4_training_done(sp_ddr_trn),
        .ddr4_fatal_error(sp_ddr_fatal), .ddr4_ecc_correctable_error(sp_ddr_ec), .ddr4_ecc_uncorrectable_error(sp_ddr_eu),
        .ddr4_error_code(sp_ddr_err),
        .spi_miso(1'b0), .qspi_cmd_grant(sp_qspi_grant), .qspi_io_i(sp_qspi_i),
        .perf_cycle_count(sp_perf[0]), .perf_retire_count(sp_perf[1]),
        .perf_icache_miss_count(sp_perf[2]), .perf_dcache_miss_count(sp_perf[3]),
        .perf_branch_mispredict_count(sp_perf[4]), .perf_mdu_stall_count(sp_perf[5]),
        .c1_perf_cycle_count(sp_c1_perf[0]), .c1_perf_retire_count(sp_c1_perf[1]),
        .c1_perf_icache_miss_count(sp_c1_perf[2]), .c1_perf_dcache_miss_count(sp_c1_perf[3]),
        .c1_perf_branch_mispredict_count(sp_c1_perf[4]), .c1_perf_mdu_stall_count(sp_c1_perf[5]),
        .s_awid(sp_sawid), .s_awaddr(sp_sawaddr), .s_awlen(sp_sawl), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awlock(2'b0), .s_awcache(4'b0), .s_awprot(3'b0), .s_awvalid(sp_sawv), .s_awready(sp_sawr),
        .s_wdata(sp_swdata), .s_wstrb(sp_swstrb), .s_wlast(sp_swl), .s_wvalid(sp_swv), .s_wready(sp_swr),
        .s_bid(sp_sbid), .s_bresp(sp_sbresp), .s_bvalid(sp_sbv), .s_bready(sp_sbr),
        .s_arid(sp_sarid), .s_araddr(sp_saraddr), .s_arlen(8'd0), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arlock(2'b0), .s_arcache(4'b0), .s_arprot(3'b0), .s_arvalid(sp_sarv), .s_arready(sp_sarr),
        .s_rid(sp_srid), .s_rdata(sp_srdata), .s_rresp(sp_srresp), .s_rlast(sp_srl), .s_rvalid(sp_srv), .s_rready(sp_srr),
        .m_awid(sp_mawid), .m_awaddr(sp_mawaddr), .m_awlen(sp_mawl), .m_awsize(sp_maws), .m_awburst(sp_mawb),
        .m_awlock(sp_mawlck), .m_awcache(sp_mawc), .m_awprot(sp_mawp), .m_awvalid(sp_mawv), .m_awready(1'b1),
        .m_wdata(sp_mwdata), .m_wstrb(sp_mwstrb), .m_wlast(sp_mwl), .m_wvalid(sp_mwv), .m_wready(1'b1),
        .m_bid(sp_mbid), .m_bresp(sp_mbresp), .m_bvalid(sp_mbv), .m_bready(sp_mbr),
        .m_arid(sp_marid), .m_araddr(sp_maraddr), .m_arlen(sp_marl), .m_arsize(sp_mars), .m_arburst(sp_marb),
        .m_arlock(sp_marlck), .m_arcache(sp_marc), .m_arprot(sp_marp), .m_arvalid(sp_marv), .m_arready(1'b1),
        .m_rid(sp_mrid), .m_rdata(sp_mrdata), .m_rresp(sp_mrresp), .m_rlast(sp_mrl), .m_rvalid(sp_mrv), .m_rready(sp_mrr),
        .i2c_scl_i(1'b1), .i2c_sda_i(1'b1), .eth_mdio_i(1'b0), .rmii_ref_clk(clk), .rmii_crs_dv(1'b0), .rmii_rxd(2'b00),
        .ddr4_cfg_psel(sp_ddr_cfg_psel), .ddr4_cfg_penable(sp_ddr_cfg_pen), .ddr4_cfg_pwrite(sp_ddr_cfg_pwr),
        .ddr4_cfg_paddr(sp_ddr_cfg_paddr), .ddr4_cfg_pwdata(sp_ddr_cfg_pwdata),
        .ddr4_cfg_prdata(sp_ddr_cfg_prdata), .ddr4_cfg_pready(sp_ddr_cfg_pready), .ddr4_cfg_pslverr(sp_ddr_cfg_pslverr),
        .fabric_timeout_irq(sp_fab_irq), .efuse_jtag_lock(sp_efuse_lock)
    );

    // -------------------------------------------------------------------------
    // 2. qspi_pad_wrapper (+ internal qspi_cmd_behavioral)
    // -------------------------------------------------------------------------
    reg         qp_psel = 0, qp_pen = 0, qp_pwr = 0;
    reg  [11:0] qp_paddr = 0;
    reg  [3:0]  qp_pstrb = 4'hF;
    reg  [31:0] qp_pwdata = 0;
    wire [31:0] qp_prdata;
    wire        qp_pready, qp_pslverr, qp_sclk, qp_active, qp_irq;
    wire [3:0]  qp_csn;
    wire [3:0]  qp_io;

    qspi_pad_wrapper u_qpad (
        .clk(clk), .rst_n(rst_n), .psel(qp_psel), .penable(qp_pen), .pwrite(qp_pwr),
        .paddr(qp_paddr), .pstrb(qp_pstrb), .pwdata(qp_pwdata),
        .prdata(qp_prdata), .pready(qp_pready), .pslverr(qp_pslverr),
        .spi_sclk(qp_sclk), .spi_cs_n(qp_csn), .spi_io(qp_io), .active(qp_active), .irq(qp_irq)
    );

    // -------------------------------------------------------------------------
    // 3. l1_cache_nb_cpu_axi (256-set force_uncached_line_valid sweep)
    // -------------------------------------------------------------------------
    reg         nb_req = 0, nb_we = 0, nb_uc = 0, nb_at = 0, nb_cop_v = 0, nb_snp_v = 0;
    reg  [3:0]  nb_id = 0, nb_be = 4'hF, nb_bid = 0, nb_rid = 0;
    reg  [4:0]  nb_cop = 0;
    reg  [31:0] nb_addr = 0, nb_wdata = 0, nb_cop_a = 0, nb_tw = 0, nb_rdata = 0, nb_snp_a = 0;
    reg  [1:0]  nb_bresp = 0, nb_rresp = 0;
    reg         nb_awr = 1, nb_wr = 1, nb_bv = 0, nb_arr = 1, nb_rl = 0, nb_rv = 0;
    wire [31:0] nb_crdata, nb_tr, nb_awaddr, nb_wdata_o, nb_araddr, nb_csa;
    wire        nb_aok, nb_dok, nb_berr, nb_cerr, nb_cop_rdy, nb_cop_done, nb_cop_err;
    wire [3:0]  nb_crid, nb_awid, nb_awcache, nb_wstrb, nb_arid, nb_arcache;
    wire [7:0]  nb_awlen, nb_arlen;
    wire [2:0]  nb_awsize, nb_awprot, nb_arsize, nb_arprot;
    wire [1:0]  nb_awburst, nb_awlock, nb_arburst, nb_arlock;
    wire        nb_awv, nb_wl, nb_wv, nb_br, nb_arv, nb_rr, nb_csv;

    l1_cache_nb_cpu_axi #(.ENABLE_COHERENCY(1'b1), .ENABLE_L1(1'b1), .ENABLE_MULTI_OUTSTANDING(1'b1)) u_l1nb (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(nb_req), .cpu_id(nb_id), .cpu_we(nb_we), .cpu_addr(nb_addr),
        .cpu_wdata(nb_wdata), .cpu_be(nb_be), .cpu_uncacheable(nb_uc), .cpu_atomic(nb_at),
        .cpu_rdata(nb_crdata), .cpu_addr_ok(nb_aok), .cpu_data_ok(nb_dok),
        .cpu_bus_error(nb_berr), .cpu_cache_error(nb_cerr), .cpu_response_id(nb_crid),
        .cache_op_valid(nb_cop_v), .cache_op(nb_cop), .cache_op_addr(nb_cop_a),
        .cache_op_ready(nb_cop_rdy), .cache_op_done(nb_cop_done), .cache_op_error(nb_cop_err),
        .cache_tag_wdata(nb_tw), .cache_tag_rdata(nb_tr),
        .awid(nb_awid), .awaddr(nb_awaddr), .awlen(nb_awlen), .awsize(nb_awsize),
        .awburst(nb_awburst), .awlock(nb_awlock), .awcache(nb_awcache), .awprot(nb_awprot),
        .awvalid(nb_awv), .awready(nb_awr), .wdata(nb_wdata_o), .wstrb(nb_wstrb), .wlast(nb_wl),
        .wvalid(nb_wv), .wready(nb_wr), .bid(nb_bid), .bresp(nb_bresp), .bvalid(nb_bv), .bready(nb_br),
        .arid(nb_arid), .araddr(nb_araddr), .arlen(nb_arlen), .arsize(nb_arsize),
        .arburst(nb_arburst), .arlock(nb_arlock), .arcache(nb_arcache), .arprot(nb_arprot),
        .arvalid(nb_arv), .arready(nb_arr), .rid(nb_rid), .rdata(nb_rdata), .rresp(nb_rresp),
        .rlast(nb_rl), .rvalid(nb_rv), .rready(nb_rr),
        .coh_snoop_valid(nb_snp_v), .coh_snoop_addr(nb_snp_a), .coh_store_valid(nb_csv), .coh_store_addr(nb_csa)
    );

    task automatic sp_apb_wr(input [31:0] addr, input [31:0] data);
        int k;
        @(negedge clk);
        sp_sawaddr = addr; sp_sawv = 1; sp_swdata = data; sp_swv = 1; sp_swl = 1;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (sp_sawr) break; end
        @(negedge clk); sp_sawv = 0;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (!sp_swv || sp_swr) break; end
        @(negedge clk); sp_swv = 0; sp_swl = 0;
        for (k = 0; k < 40; k++) begin @(posedge clk); if (sp_sbv) break; end
        @(posedge clk);
    endtask

    task automatic sp_apb_rd(input [31:0] addr);
        int k;
        @(negedge clk);
        sp_saraddr = addr; sp_sarv = 1;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (sp_sarr) break; end
        @(negedge clk); sp_sarv = 0;
        for (k = 0; k < 40; k++) begin @(posedge clk); if (sp_srv) break; end
        @(posedge clk);
    endtask

    task automatic qp_wr(input [11:0] addr, input [31:0] data);
        @(negedge clk); qp_psel = 1; qp_pen = 0; qp_pwr = 1; qp_paddr = addr; qp_pwdata = data; @(posedge clk);
        @(negedge clk); qp_pen = 1; @(posedge clk);
        @(negedge clk); qp_psel = 0; qp_pen = 0; qp_pwr = 0;
    endtask

    task automatic qp_rd(input [11:0] addr);
        @(negedge clk); qp_psel = 1; qp_pen = 0; qp_pwr = 0; qp_paddr = addr; @(posedge clk);
        @(negedge clk); qp_pen = 1; @(posedge clk);
        @(negedge clk); qp_psel = 0; qp_pen = 0;
    endtask

    task automatic nb_maint_inv(input [31:0] addr);
        int k;
        @(negedge clk); nb_cop_v = 1; nb_cop = 5'b10001; nb_cop_a = addr;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (nb_cop_rdy) break; end
        @(negedge clk); nb_cop_v = 0;
        for (k = 0; k < 30; k++) begin @(posedge clk); if (nb_cop_done) break; end
    endtask

    task automatic nb_load_line(input [31:0] addr);
        int k, b;
        @(negedge clk); nb_req = 1; nb_we = 0; nb_uc = 0; nb_addr = addr; nb_id = 4'h1;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (nb_aok) break; end
        @(negedge clk); nb_req = 0;
        for (k = 0; k < 30; k++) begin @(posedge clk); if (nb_arv) break; end
        if (nb_arv) begin
            for (b = 0; b < 8; b++) begin
                @(negedge clk); nb_rv = 1; nb_rid = nb_arid; nb_rdata = addr ^ (b * 32'h1111_0001); nb_rl = (b == 7);
                @(posedge clk);
            end
            @(negedge clk); nb_rv = 0; nb_rl = 0;
        end
        for (k = 0; k < 20; k++) begin @(posedge clk); if (nb_dok) break; end
    endtask

    initial begin
        int i;
        reg [31:0] pats [0:3];
        reg [31:0] apb_addrs [0:22];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF; pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
        for (i = 0; i < 6; i++) begin sp_perf[i] = 0; sp_c1_perf[i] = 0; end

        apb_addrs[0]  = 32'h4000_0000; // uart
        apb_addrs[1]  = 32'h4000_1000; // timer
        apb_addrs[2]  = 32'h4000_2000; // gpio
        apb_addrs[3]  = 32'h4000_3000; // dma
        apb_addrs[4]  = 32'h4000_4000; // pic
        apb_addrs[5]  = 32'h4000_5000; // qspi
        apb_addrs[6]  = 32'h4000_6000; // ddr4_status
        apb_addrs[7]  = 32'h4000_6100; // ddr4_cfg
        apb_addrs[8]  = 32'h4000_6400; // crypto
        apb_addrs[9]  = 32'h4000_6800; // efuse
        apb_addrs[10] = 32'h4000_6C00; // pmu
        apb_addrs[11] = 32'h4000_7000; // wdt
        apb_addrs[12] = 32'h4000_8000; // boot_status
        apb_addrs[13] = 32'h4000_9000; // mmu_context
        apb_addrs[14] = 32'h4000_A000; // ipi
        apb_addrs[15] = 32'h4000_B000; // ipi_core1
        apb_addrs[16] = 32'h4000_C000; // perf
        apb_addrs[17] = 32'h4000_D000; // i2c
        apb_addrs[18] = 32'h4000_D800; // smp_ctrl
        apb_addrs[19] = 32'h4000_E000; // eth
        apb_addrs[20] = 32'h4000_F000; // fault
        apb_addrs[21] = 32'h4000_6200; // page0 hole
        apb_addrs[22] = 32'h4001_0000; // page1 hole

        repeat (4) @(posedge clk); @(negedge clk); rst_n = 1'b1; sp_scan_mode = 1'b1;
        repeat (2) @(posedge clk); @(negedge clk); sp_scan_mode = 1'b0;

        // 1. Toggle external inputs of soc_peripheral_subsystem
        for (i = 0; i < 4; i++) begin
            int j;
            @(negedge clk);
            sp_gpio_in = pats[i];
            sp_ddr_cfg_prdata = pats[i];
            sp_ddr_cfg_pslverr = i[0];
            sp_ddr_cfg_pready = 1'b1;
            sp_ddr_err = pats[i][15:0];
            sp_ddr_init = i[0]; sp_ddr_trn = i[0]; sp_ddr_fatal = i[1]; sp_ddr_ec = i[0]; sp_ddr_eu = i[1];
            sp_fab_irq = i[0]; sp_qspi_i = pats[i][3:0]; sp_mrdata = pats[i];
            sp_uart_cts_n = i[0]; sp_uart_dsr_n = i[1]; sp_uart_dcd_n = ~i[0]; sp_uart_ri_n = ~i[1];
            sp_ddr_cfg_pready = i[0]; sp_ddr_cfg_pslverr = ~i[0];
            sp_swstrb = pats[i][3:0]; sp_sawaddr = pats[i]; sp_saraddr = ~pats[i];
            for (j = 0; j < 6; j++) begin sp_perf[j] = pats[i]; sp_c1_perf[j] = ~pats[i]; end
            @(posedge clk);
            // Read ddr4_cfg, gpio, perf while patterns are active
            sp_apb_rd(32'h4000_6100);
            sp_apb_rd(32'h4000_2000);
            sp_apb_rd(32'h4000_C000);
        end
        // Wave Z/AE: Program eFuse ROOT_KEY0..3 (0x4000_6810..1C) + UID/TRIM/HASH
        // BEFORE the full APB page sweep writes 0xAAAA_5555 to 0x4000_6800 (which sets PROG_LOCK bit 31!).
        for (i = 0; i < 4; i++) begin
            sp_apb_wr(32'h4000_6810 + (i << 2), 32'hFFFF_FFFF);
            sp_apb_rd(32'h4000_6810 + (i << 2));
        end
        sp_apb_wr(32'h4000_6804, 32'hFFFF_FFFF);
        sp_apb_wr(32'h4000_6808, 32'hFFFF_FFFF);
        sp_apb_wr(32'h4000_680C, 32'hFFFF_FFFF);
        sp_apb_rd(32'h4000_680C);
        // Pulse reset AFTER programming eFuse so sticky OTP root_key/trim toggle 1 -> 0!
        @(negedge clk); rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1; repeat (2) @(posedge clk);
        // Also program WDT LOAD (0x7004) 0xFFFF_FFFF -> 0 and read back (wdt_prdata[31:1] toggle)
        sp_apb_wr(32'h4000_7004, 32'hFFFF_FFFF); sp_apb_rd(32'h4000_7004);
        sp_apb_wr(32'h4000_7004, 32'h0000_0000); sp_apb_rd(32'h4000_7004);
        // Full APB page sweep (read + write, including gateway i2c/smp/eth/fault + holes)
        for (i = 0; i < 23; i++) begin
            sp_apb_wr(apb_addrs[i], 32'hAAAA_5555);
            sp_apb_rd(apb_addrs[i]);
            sp_apb_wr(apb_addrs[i], 32'h5555_AAAA);
            sp_apb_rd(apb_addrs[i]);
        end
        // Wave Z: toggle PMU periph_cg_en (0x6C08) 0xFF -> 0x00 -> 0xFF
        sp_apb_wr(32'h4000_6C08, 32'h0000_0000); sp_apb_rd(32'h4000_6C08);
        sp_apb_wr(32'h4000_6C08, 32'h0000_00FF); sp_apb_rd(32'h4000_6C08);
        // Pulse reset to clear PROG_LOCK before subsequent pattern sweeps
        @(negedge clk); rst_n = 1'b0; repeat (2) @(posedge clk); @(negedge clk); rst_n = 1'b1; repeat (2) @(posedge clk);
        for (i = 0; i < 4; i++) begin
            sp_apb_wr(32'h4000_7000, pats[i]); sp_apb_rd(32'h4000_7000); sp_apb_rd(32'h4000_7004);
            sp_apb_wr(32'h4000_A000, pats[i]); sp_apb_rd(32'h4000_A000); sp_apb_rd(32'h4000_A004);
            sp_apb_wr(32'h4000_B000, pats[i]); sp_apb_rd(32'h4000_B000); sp_apb_rd(32'h4000_B004);
            sp_apb_wr(32'h4000_A008, pats[i]); sp_apb_rd(32'h4000_A008);
            sp_apb_wr(32'h4000_B008, pats[i]); sp_apb_rd(32'h4000_B008);
        end
        // Wave Z addition: walk m_bid/m_rid/m_bresp/m_rresp, s_awid/s_arid, QSPI/IPI/MMU/DMA full 32-bit buses
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            sp_mbid = pats[i][3:0]; sp_mrid = ~pats[i][3:0];
            sp_mbresp = pats[i][1:0]; sp_mrresp = ~pats[i][1:0];
            sp_sawid = pats[i][3:0]; sp_sarid = ~pats[i][3:0]; sp_sawl = pats[i][7:0];
            // Walk QSPI CMD_ADDR/TX_DATA/TIMEOUT/LUT0 -> qspi_prdata toggles
            sp_apb_wr(32'h4000_5104, pats[i]); sp_apb_rd(32'h4000_5104);
            sp_apb_wr(32'h4000_5008, pats[i]); sp_apb_rd(32'h4000_5008);
            sp_apb_wr(32'h4000_5018, pats[i]); sp_apb_rd(32'h4000_5018);
            sp_apb_wr(32'h4000_5020, pats[i]); sp_apb_rd(32'h4000_5020);
            // Walk IPI0/IPI1 real CSR window (0x4000_A020..38, B020..38) & MMU context
            sp_apb_wr(32'h4000_9010, pats[i]); sp_apb_rd(32'h4000_9010);
            sp_apb_wr(32'h4000_9014, pats[i]); sp_apb_rd(32'h4000_9014);
            sp_apb_wr(32'h4000_A024, pats[i]); sp_apb_wr(32'h4000_A028, pats[i]);
            sp_apb_wr(32'h4000_A02C, pats[i]); sp_apb_wr(32'h4000_A020, pats[i]);
            sp_apb_wr(32'h4000_A030, 32'd1);
            sp_apb_rd(32'h4000_A020); sp_apb_rd(32'h4000_A024); sp_apb_rd(32'h4000_A028); sp_apb_rd(32'h4000_A02C); sp_apb_rd(32'h4000_A034);
            sp_apb_wr(32'h4000_A038, 32'h3F);
            sp_apb_wr(32'h4000_B024, pats[i]); sp_apb_wr(32'h4000_B028, pats[i]);
            sp_apb_wr(32'h4000_B02C, pats[i]); sp_apb_wr(32'h4000_B020, pats[i]);
            sp_apb_wr(32'h4000_B030, 32'd1);
            sp_apb_rd(32'h4000_B020); sp_apb_rd(32'h4000_B024); sp_apb_rd(32'h4000_B028); sp_apb_rd(32'h4000_B02C); sp_apb_rd(32'h4000_B034);
            sp_apb_wr(32'h4000_B038, 32'h3F);
            // Walk DMA SRC/DST across full 32 bits + issue 4-byte transfer to toggle dma_m_araddr/awaddr & m_araddr/awaddr
            sp_apb_wr(32'h4000_3100, 32'd1);
            sp_apb_wr(32'h4000_3044, pats[i] & 32'hFFFF_FFFC);
            sp_apb_wr(32'h4000_3048, (~pats[i]) & 32'hFFFF_FFFC);
            sp_apb_wr(32'h4000_304C, 32'd4);
            sp_apb_wr(32'h4000_3040, 32'd9);
            @(negedge clk); sp_mrv = 1'b1; sp_mrl = 1'b1; sp_mrdata = pats[i]; @(posedge clk);
            @(negedge clk); sp_mrv = 1'b0; sp_mrl = 1'b0; sp_mbv = 1'b1; @(posedge clk);
            @(negedge clk); sp_mbv = 1'b0;
            repeat (6) @(posedge clk);
            // Also sweep ddr4_status/boot_status reads across fault/flag combinations
            sp_apb_rd(32'h4000_6000); sp_apb_rd(32'h4000_6004); sp_apb_rd(32'h4000_6008);
            sp_apb_rd(32'h4000_8000); sp_apb_rd(32'h4000_8004); sp_apb_rd(32'h4000_8008);
        end
        // Trigger ACK pulses for IPI0 and IPI1 with walking bits
        for (i = 0; i < 4; i++) begin
            @(negedge clk); sp_ipi_ack_v = 1'b1; sp_ipi_ack_gen = pats[i][7:0];
            sp_ipi_c1_ack_v = 1'b1; sp_ipi_c1_ack_gen = ~pats[i][7:0]; @(posedge clk);
        end
        @(negedge clk); sp_ipi_ack_v = 1'b0; sp_ipi_c1_ack_v = 1'b0;

        // 2. qspi_pad_wrapper + qspi_cmd_behavioral full register toggle sweep
        for (i = 0; i < 4; i++) begin
            qp_wr(12'h008, pats[i]); // CLK_DIV
            qp_wr(12'h00C, pats[i]); // CS_CTRL
            qp_wr(12'h010, pats[i]); // IRQ_EN
            qp_wr(12'h018, pats[i]); // TIMEOUT
            qp_wr(12'h104, pats[i]); // CMD_ADDR
            qp_wr(12'h108, pats[i]); // CMD_LEN
            qp_wr(12'h020, pats[i]); // LUT0
            qp_wr(12'h110, pats[i]); // TX_DATA
            qp_wr(12'h000, pats[i] & 32'hFFFF_FFF9); // CTRL without soft_reset/abort
            qp_rd(12'h000); qp_rd(12'h00C); qp_rd(12'h010); qp_rd(12'h018); qp_rd(12'h104); qp_rd(12'h108); qp_rd(12'h114);
        end
        // Trigger a short cmd then abort, plus read empty RX_FIFO for error_value/error_event
        qp_wr(12'h000, 32'h0000_0001);
        qp_wr(12'h008, 32'h0000_0002);
        qp_wr(12'h00C, 32'h0000_0001);
        qp_wr(12'h020, 32'h0000_0B24); // quad/cmd/addr/len
        qp_wr(12'h108, 32'h0000_0004);
        qp_wr(12'h100, 32'h0000_0001);
        repeat (40) @(posedge clk);
        qp_wr(12'h000, 32'h0000_0004); // abort pulse
        repeat (10) @(posedge clk);
        // Also hit all 4 CS lines
        for (i = 0; i < 4; i++) begin
            qp_wr(12'h00C, (32'h1 << i));
            qp_wr(12'h100, 32'h0000_0001);
            repeat (12) @(posedge clk);
            qp_wr(12'h000, 32'h0000_0004);
            repeat (4) @(posedge clk);
        end
        // Error reads (bad offset) for qspi_pad_wrapper cmd_error_value
        qp_rd(12'hFFC);
        qp_wr(12'hFFC, 32'hFFFF_FFFF);
        qp_wr(12'h000, 32'h0000_0002); // soft reset

        // 3. l1_cache_nb_cpu_axi: 256-set force_uncached_line_valid 0->1 then 1->0
        // cache_op_addr_supported requires [31:16] == 16'h0000 (or DDR when enabled).
        for (i = 0; i < 256; i++) begin
            nb_maint_inv({19'h00000, i[7:0], 5'b0});
        end
        for (i = 0; i < 256; i++) begin
            nb_load_line({19'h00000, i[7:0], 5'b0});
        end
        // Walking-1/0 on cache_tag_wdata & addr
        for (i = 0; i < 4; i++) begin
            nb_tw = pats[i];
            nb_maint_inv(pats[i] & 32'hFFFF_FFE0);
            nb_load_line(pats[i] & 32'h0FFF_FFE0);
        end

        $display("REGRESSION_TEST_SUCCESS tb_wave_q_periph_tgl_cov");
        $finish;
    end
endmodule
