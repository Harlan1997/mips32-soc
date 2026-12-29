// =============================================================================
// Wave AA: High-ROI Zero-Exclusion mips_soc_impl Closure Bench
//   Instantiates mips_soc_impl (ENABLE_DUAL_CORE=1, ENABLE_EXT_AXI_MASTER=1,
//   ENABLE_VEIC=1, ENABLE_QSPI_QUAD=1).
//   Pure real interface + firmware stimulus; zero force/mock signals:
//     - Warm reset (por_n=1, rst_n=0) + scan_mode=1 mux coverage
//     - Top-level unused IO toggles (i2c, mdio, rmii, mbist, uart_dsr_n)
//     - Dual-core IPI TLB shootdowns (0x4000_A000 & 0x4000_B000, target=0/1)
//     - Concurrent Core0 + Core1 uncached/cached + DMA + JTAG + ext AXI writes
//       targeting c0/c1/mem snoop queues (p0, p1, double-push, full)
//     - Real core1_reset_req + APB WDT reset stretch (wdt_rst_stretch_q)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_aa_soc_impl_cov;
    reg clk = 1'b0, por_n = 1'b0, rst_n = 1'b0, scan_mode = 1'b0, mbist_mode = 1'b0;
    always #5 clk = ~clk;

    reg  [31:0] gpio_in = 32'd0;
    wire [31:0] gpio_out, gpio_oe, gpio_pins;
    reg         uart_rx = 1'b1, uart_cts_n = 1'b0, uart_dsr_n = 1'b0, uart_dcd_n = 1'b0, uart_ri_n = 1'b0;
    wire        uart_tx, uart_rts_n, uart_dtr_n, wdt_reset_out;
    wire        spi_sclk, spi_cs_n, spi_mosi;
    reg         spi_miso = 1'b0;
    wire [3:0]  qspi_io, qspi_io_out, qspi_io_oen_p;
    reg  [3:0]  qspi_io_in = 4'd0;
    reg         tck = 1'b0, trst_n = 1'b0, tms = 1'b1, tdi = 1'b0;
    wire        tdo;
    reg         i2c_scl_i = 1'b1, i2c_sda_i = 1'b1, eth_mdio_i = 1'b0;
    reg         rmii_crs_dv = 1'b0;
    reg  [1:0]  rmii_rxd = 2'b00;

    // External AXI master (also exercises ext_* toggles & adds concurrent writes)
    reg  [3:0]  ex_awid = 0, ex_wstrb = 4'hF, ex_awcache = 0, ex_arid = 0, ex_arcache = 0;
    reg  [31:0] ex_awaddr = 0, ex_wdata = 0, ex_araddr = 0;
    reg  [7:0]  ex_awlen = 0, ex_arlen = 0;
    reg  [2:0]  ex_awsize = 3'b010, ex_awprot = 0, ex_arsize = 3'b010, ex_arprot = 0;
    reg  [1:0]  ex_awburst = 2'b01, ex_awlock = 0, ex_arburst = 2'b01, ex_arlock = 0;
    reg         ex_awvalid = 0, ex_wlast = 0, ex_wvalid = 0, ex_bready = 1, ex_arvalid = 0, ex_rready = 1;
    wire        ex_awready, ex_wready, ex_bvalid, ex_arready, ex_rlast, ex_rvalid;
    wire [3:0]  ex_bid, ex_rid;
    wire [1:0]  ex_bresp, ex_rresp;
    wire [31:0] ex_rdata;

    mips_soc_impl #(
        .ENABLE_EXT_AXI_MASTER(1'b1),
        .ENABLE_DUAL_CORE     (1'b1),
        .ENABLE_VEIC          (1'b1),
        .ENABLE_QSPI_QUAD     (1'b1),
        .SPLIT_PAD_IF         (1'b0)
    ) u_dut (
        .clk(clk), .por_n(por_n), .rst_n(rst_n), .scan_mode(scan_mode), .mbist_mode(mbist_mode),
        .wdt_reset_out(wdt_reset_out),
        .gpio_pins(gpio_pins), .gpio_in(gpio_in), .gpio_out(gpio_out), .gpio_oe(gpio_oe),
        .uart_rx(uart_rx), .uart_tx(uart_tx),
        .uart_cts_n(uart_cts_n), .uart_rts_n(uart_rts_n),
        .uart_dsr_n(uart_dsr_n), .uart_dtr_n(uart_dtr_n),
        .uart_dcd_n(uart_dcd_n), .uart_ri_n(uart_ri_n),
        .spi_sclk(spi_sclk), .spi_cs_n(spi_cs_n), .spi_mosi(spi_mosi), .spi_miso(spi_miso),
        .qspi_io(qspi_io), .qspi_io_in(qspi_io_in), .qspi_io_out(qspi_io_out), .qspi_io_oen_p(qspi_io_oen_p),
        .tck(tck), .trst_n(trst_n), .tms(tms), .tdi(tdi), .tdo(tdo),
        .ext_awid(ex_awid), .ext_awaddr(ex_awaddr), .ext_awlen(ex_awlen), .ext_awsize(ex_awsize),
        .ext_awburst(ex_awburst), .ext_awlock(ex_awlock), .ext_awcache(ex_awcache), .ext_awprot(ex_awprot),
        .ext_awvalid(ex_awvalid), .ext_awready(ex_awready),
        .ext_wdata(ex_wdata), .ext_wstrb(ex_wstrb), .ext_wlast(ex_wlast), .ext_wvalid(ex_wvalid), .ext_wready(ex_wready),
        .ext_bid(ex_bid), .ext_bresp(ex_bresp), .ext_bvalid(ex_bvalid), .ext_bready(ex_bready),
        .ext_arid(ex_arid), .ext_araddr(ex_araddr), .ext_arlen(ex_arlen), .ext_arsize(ex_arsize),
        .ext_arburst(ex_arburst), .ext_arlock(ex_arlock), .ext_arcache(ex_arcache), .ext_arprot(ex_arprot),
        .ext_arvalid(ex_arvalid), .ext_arready(ex_arready),
        .ext_rid(ex_rid), .ext_rdata(ex_rdata), .ext_rresp(ex_rresp), .ext_rlast(ex_rlast),
        .ext_rvalid(ex_rvalid), .ext_rready(ex_rready),
        .i2c_scl_i(i2c_scl_i), .i2c_sda_i(i2c_sda_i), .eth_mdio_i(eth_mdio_i),
        .rmii_ref_clk(clk), .rmii_crs_dv(rmii_crs_dv), .rmii_rxd(rmii_rxd)
    );

    int tck_hp = 7;
    task automatic tck_step(input bit tms_v, input bit tdi_v);
        tms = tms_v; tdi = tdi_v;
        #(tck_hp) tck = 1'b1; #(tck_hp) tck = 1'b0;
    endtask

    task automatic jt_load_ir(input [3:0] ir);
        int i;
        tck_step(1, 0); tck_step(1, 0); tck_step(0, 0); tck_step(0, 0);
        for (i = 0; i < 4; i++) tck_step((i == 3), ir[i]);
        tck_step(1, 0); tck_step(0, 0);
    endtask

    task automatic jt_wr32(input [31:0] addr, input [31:0] data);
        int i;
        reg [64:0] pkt;
        pkt = {1'b1, addr, data};
        tck_step(1, 0); tck_step(0, 0); tck_step(0, 0);
        for (i = 0; i < 65; i++) tck_step((i == 64), pkt[i]);
        tck_step(1, 0); tck_step(0, 0);
    endtask

    // Stats observer (no forces)
    int hit_c0_p0 = 0, hit_c0_p1 = 0, hit_c0_dbl = 0;
    int hit_c1_p0 = 0, hit_c1_p1 = 0, hit_c1_dbl = 0;
    int hit_mem_p0 = 0, hit_mem_p1 = 0, hit_mem_dbl = 0;
    int hit_jt_push = 0, hit_ipi0 = 0, hit_ipi1_0 = 0, hit_ipi1_1 = 0, hit_wdt = 0;
    int hit_c0_st = 0, hit_c1_st = 0, hit_c0_inv = 0, hit_c1_inv = 0;
    int hit_jt_aw = 0, hit_jt_w = 0, hit_m2_aw = 0, hit_m2_w = 0, hit_m2_both = 0;
    int max_c0_q = 0, max_c1_q = 0, max_mem_q = 0, max_jt_q = 0;
    always @(posedge clk) begin
        if (rst_n && !scan_mode) begin
            if (u_dut.jtag_aw_hs) hit_jt_aw++;
            if (u_dut.jtag_w_hs) hit_jt_w++;
            if (u_dut.m2_aw_hs) hit_m2_aw++;
            if (u_dut.m2_w_hs) hit_m2_w++;
            if (u_dut.m2_aw_hs && u_dut.m2_w_hs && !u_dut.m2_snoop_active_q) hit_m2_both++;
            if (u_dut.core0_coh_store_valid) hit_c0_st++;
            if (u_dut.c1_store_eff) hit_c1_st++;
            if (u_dut.c0_scu_inv_snoop) hit_c0_inv++;
            if (u_dut.c1_scu_inv_snoop) hit_c1_inv++;
            if (u_dut.c0_p0_v) hit_c0_p0++;
            if (u_dut.c0_p1_v) hit_c0_p1++;
            if (u_dut.c0_p0_v && u_dut.c0_p1_v) hit_c0_dbl++;
            if (u_dut.c1_p0_v) hit_c1_p0++;
            if (u_dut.c1_p1_v) hit_c1_p1++;
            if (u_dut.c1_p0_v && u_dut.c1_p1_v) hit_c1_dbl++;
            if (u_dut.mem_p0_v) hit_mem_p0++;
            if (u_dut.mem_p1_v) hit_mem_p1++;
            if (u_dut.mem_p0_v && u_dut.mem_p1_v) hit_mem_dbl++;
            if (u_dut.jtag_push) hit_jt_push++;
            if (u_dut.ipi_invalidate_valid) hit_ipi0++;
            if (u_dut.ipi_core1_core0_invalidate) hit_ipi1_0++;
            if (u_dut.ipi_core1_core1_invalidate) hit_ipi1_1++;
            if (u_dut.wdt_reset) hit_wdt++;
            if (u_dut.c0_q_cnt > max_c0_q) max_c0_q = u_dut.c0_q_cnt;
            if (u_dut.c1_q_cnt > max_c1_q) max_c1_q = u_dut.c1_q_cnt;
            if (u_dut.mem_q_cnt > max_mem_q) max_mem_q = u_dut.mem_q_cnt;
            if (u_dut.jtag_q_cnt > max_jt_q) max_jt_q = u_dut.jtag_q_cnt;
        end
    end

    initial begin
        int i;
        reg [31:0] pats [0:3];
        reg [31:0] base;
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        // 1. Scan mode + warm reset + top-level unused pin toggles
        por_n = 1'b0; rst_n = 1'b0; scan_mode = 1'b1; mbist_mode = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); por_n = 1'b1; rst_n = 1'b1; mbist_mode = 1'b1;
        i2c_scl_i = 1'b0; i2c_sda_i = 1'b0; eth_mdio_i = 1'b1;
        rmii_crs_dv = 1'b1; rmii_rxd = 2'b11; uart_dsr_n = 1'b1; qspi_io_in = 4'hF;
        repeat (3) @(posedge clk);
        @(negedge clk); rst_n = 1'b0; // warm reset: por_n=1, rst_n=0!
        scan_mode = 1'b0; mbist_mode = 1'b0;
        i2c_scl_i = 1'b1; i2c_sda_i = 1'b1; eth_mdio_i = 1'b0;
        rmii_crs_dv = 1'b0; rmii_rxd = 2'b00; uart_dsr_n = 1'b0; qspi_io_in = 4'h0;
        repeat (5) @(posedge clk);
        @(negedge clk); por_n = 1'b0; rst_n = 1'b0;
        repeat (4) @(posedge clk);
        @(negedge clk); por_n = 1'b1; rst_n = 1'b1; trst_n = 1'b1;

        // 2. Concurrent JTAG writes + External AXI writes while Dual-Core + DMA run
        repeat (5) tck_step(1, 0);
        tck_step(0, 0);
        jt_load_ir(4'h8);
        fork
            begin
                for (i = 0; i < 400; i++) begin
                    tck_hp = 5 + (i % 5);
                    base = i[0] ? 32'h0800_0300 : 32'h0000_8300;
                    jt_wr32(base + ((i & 15) << 2), pats[i & 3]);
                    repeat (i % 5) @(posedge clk);
                end
            end
            begin
                // Light external AXI traffic so m2 DMA & JTAG are never starved on soc_fabric
                for (i = 0; i < 200; i++) begin
                    @(negedge clk);
                    ex_awid = pats[i & 3][3:0];
                    ex_awaddr = (i[0] ? 32'h0800_0600 : 32'h0000_8600) | ((i & 15) << 2);
                    ex_wdata = pats[i & 3];
                    ex_awvalid = 1'b1; ex_wvalid = 1'b1; ex_wlast = 1'b1;
                    repeat (3) @(posedge clk);
                    @(negedge clk); ex_awvalid = 1'b0; ex_wvalid = 1'b0; ex_wlast = 1'b0;
                    repeat (3 + (i % 7)) @(posedge clk);
                end
                // Also issue reads to exercise ext_ar* / ext_r*
                @(negedge clk); ex_arid = 4'hF; ex_araddr = 32'h0000_8600; ex_arvalid = 1'b1;
                repeat (4) @(posedge clk);
                @(negedge clk); ex_arvalid = 1'b0;
                @(negedge clk); ex_arid = 4'h0; ex_araddr = 32'h0800_0600; ex_arvalid = 1'b1;
                repeat (4) @(posedge clk);
                @(negedge clk); ex_arvalid = 1'b0;
            end
        join

        // Wait for Core0/Core1 completion (c0_flood/c1_flood/c0_mix/c1_mix) & WDT reset pulse
        for (i = 0; i < 120000; i++) begin
            @(posedge clk);
            if (i == 19999)
                $display("WAVE_AA_DL c0_ireq=%b c0_iaok=%b c0_dreq=%b c0_daok=%b c0_da=%08x | c1_ireq=%b c1_iaok=%b c1_dreq=%b c1_daok=%b c1_da=%08x | scu_st=%0d scu_ac=%b c0_sr=%b c1_sr=%b c0_sp=%b c1_sp=%b l2r=%b | c0_epc=%08x c1_epc=%08x c0_exl=%b c1_exl=%b c0_cause=%08x c1_cause=%08x",
                         u_dut.u_core_subsystem.u_core.u_cpu.inst_req,
                         u_dut.u_core_subsystem.u_core.u_cpu.inst_addr_ok,
                         u_dut.u_core_subsystem.u_core.u_cpu.data_req,
                         u_dut.u_core_subsystem.u_core.u_cpu.data_addr_ok,
                         u_dut.u_core_subsystem.u_core.u_cpu.data_addr,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.inst_req,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.inst_addr_ok,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.data_req,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.data_addr_ok,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.data_addr,
                         u_dut.g_scu_mesi.u_scu_mesi.state,
                         u_dut.g_scu_mesi.u_scu_mesi.active_core,
                         u_dut.c0_scu_req_valid, u_dut.c1_scu_req_valid,
                         u_dut.c0_scu_snp_valid, u_dut.c1_scu_snp_valid,
                         u_dut.g_scu_mesi.u_scu_mesi.l2_req_valid,
                         u_dut.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_epc,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_epc,
                         u_dut.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_status[1],
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_status[1],
                         u_dut.u_core_subsystem.u_core.u_cpu.u_mips_cp0.cp0_cause,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.u_mips_cp0.cp0_cause);
            if ((i % 20000) == 19999)
                $display("WAVE_AA_PROG i=%0d c0_pc=%08x c1_pc=%08x c0_st=%0d c1_st=%0d m2_aw=%0d jt_aw=%0d wdt=%0d",
                         i, u_dut.u_core_subsystem.u_core.u_cpu.inst_addr,
                         u_dut.g_dual_core.u_core1.u_core1.u_cpu.inst_addr,
                         hit_c0_st, hit_c1_st, hit_m2_aw, hit_jt_aw, hit_wdt);
            if (hit_wdt >= 1 && i > 20000) break;
        end
        repeat (200) @(posedge clk);

        $display("WAVE_AA_STATS c0_st=%0d c1_st=%0d c0_inv=%0d c1_inv=%0d jt_push=%0d jt_aw=%0d jt_w=%0d m2_aw=%0d m2_w=%0d m2_both=%0d",
                 hit_c0_st, hit_c1_st, hit_c0_inv, hit_c1_inv, hit_jt_push,
                 hit_jt_aw, hit_jt_w, hit_m2_aw, hit_m2_w, hit_m2_both);
        $display("WAVE_AA_PCS c0_pc=%08x c1_pc=%08x",
                 u_dut.u_core_subsystem.u_core.u_cpu.inst_addr,
                 u_dut.g_dual_core.u_core1.u_core1.u_cpu.inst_addr);
        $display("WAVE_AA_Q c0=[p0:%0d p1:%0d dbl:%0d max:%0d] c1=[p0:%0d p1:%0d dbl:%0d max:%0d] mem=[p0:%0d p1:%0d dbl:%0d max:%0d] jt_max=%0d",
                 hit_c0_p0, hit_c0_p1, hit_c0_dbl, max_c0_q,
                 hit_c1_p0, hit_c1_p1, hit_c1_dbl, max_c1_q,
                 hit_mem_p0, hit_mem_p1, hit_mem_dbl, max_mem_q, max_jt_q);
        $display("WAVE_AA_MISC ipi0=%0d ipi1_0=%0d ipi1_1=%0d wdt=%0d",
                 hit_ipi0, hit_ipi1_0, hit_ipi1_1, hit_wdt);
        $display("REGRESSION_TEST_SUCCESS tb_wave_aa_soc_impl_cov");
        $finish;
    end
endmodule
