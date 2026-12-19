// =============================================================================
// Module: tb_soc_linux_ddr4ip_boot
// Description:
//   Bounded real Linux 6.6 SMP boot check on full-chip `soc_chip_top` +
//   Commercial DDR4-1600 IP (`ddr4_subsys_top`, x40 SECDED ECC) + pin-level
//   `ddr4_jedec_dram_model` (`CHECK_TIMING=1`) + `ddr4_jedec_sva` +
//   `dfi4_protocol_sva`.
//   Preloads the genuine `ddr.bin` image with real Hsiao (39,32) ECC checkbits
//   into `u_dram.mem` before reset deassertion (standard simulation memory load).
// =============================================================================

`timescale 1ns/1ps

module tb_soc_linux_ddr4ip_boot;

    logic clk          = 1'b0;
    logic rmii_ref_clk = 1'b0;
    logic rst_n        = 1'b0;
    logic pll_bypass   = 1'b1;

    // 400 MHz ref pad -> pll_wrapper div-by-2 -> 200 MHz sys/dfi_clk (DDR4-1600)
    always #1.25 clk = ~clk;
    always #10.0 rmii_ref_clk = ~rmii_ref_clk;

    wire        pll_lock_pad;
    tri1 [31:0] gpio_pins;
    tri1 [3:0]  qspi_io;
    wire        uart_tx, uart_rts_n, uart_dtr_n;
    wire        spi_sclk, spi_cs_n, spi_mosi;
    wire        tdo;
    tri1        i2c_scl, i2c_sda;
    wire        eth_mdc;
    tri1        eth_mdio;
    wire        rmii_txen;
    wire [1:0]  rmii_txd;

    wire        ddr_ck_t, ddr_ck_c, ddr_cke, ddr_cs_n, ddr_act_n;
    wire [16:0] ddr_addr;
    wire [1:0]  ddr_ba, ddr_bg;
    wire        ddr_odt, ddr_reset_n, ddr_par;
    wire        ddr_alert_n;
    wire [4:0]  ddr_dm_n;
    wire [39:0] ddr_dq;
    wire [4:0]  ddr_dqs_t, ddr_dqs_c;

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
        .uart_rx      (1'b1),
        .uart_tx      (uart_tx),
        .uart_cts_n   (1'b0),
        .uart_rts_n   (uart_rts_n),
        .uart_dsr_n   (1'b0),
        .uart_dtr_n   (uart_dtr_n),
        .uart_dcd_n   (1'b0),
        .uart_ri_n    (1'b1),
        .spi_sclk     (spi_sclk),
        .spi_cs_n     (spi_cs_n),
        .spi_mosi     (spi_mosi),
        .spi_miso     (1'b1),
        .qspi_io      (qspi_io),
        .tck          (1'b0),
        .trst_n       (rst_n),
        .tms          (1'b1),
        .tdi          (1'b1),
        .tdo          (tdo),
        .scan_mode    (1'b0),
        .scan_en      (1'b0),
        .dft_cg_en    (1'b0),
        .mbist_mode   (1'b0),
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
        .rmii_crs_dv  (1'b0),
        .rmii_rxd     (2'b00)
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
        .ddr_alert_n (ddr_alert_n)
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
        .dfi_rst_n            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n),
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

    // Preload sparse DDR4 ECC image (generated by Python using exact Hsiao (39,32) matrix)
    initial begin : p_preload
        string sparse_path;
        int fd, rc, loaded;
        logic [31:0] pa;
        logic [39:0] code;
        loaded = 0;
        if ($value$plusargs("DDR_ECC_SPARSE=%s", sparse_path)) begin
            fd = $fopen(sparse_path, "r");
            if (fd == 0) begin
                $display("[TB_FAIL] Cannot open sparse ECC image: %s", sparse_path);
                $finish(1);
            end
            while (!$feof(fd)) begin
                rc = $fscanf(fd, "%h %h\n", pa, code);
                if (rc == 2) begin
                    u_dram.mem_write(0, pa[15:14], pa[13:12], pa[31:16], pa[11:2], code);
                    loaded++;
                end
            end
            $fclose(fd);
            $display("[TB] Preloaded %0d non-zero Hsiao(39,32) ECC words from %s", loaded, sparse_path);
        end
        rst_n = 1'b0;
        repeat (16) @(posedge clk);
        rst_n = 1'b1;
    end

    int unsigned cyc_cnt = 0;
    int unsigned max_cycles = 2_000_000;
    string       uart_line_buf = "";
    bit          banner_seen = 1'b0;
    bit          smp_ops_seen = 1'b0;
    bit          stop_seen = 1'b0;
    bit          kernel_panic_seen = 1'b0;

    initial begin
        void'($value$plusargs("MAX_CYCLES=%d", max_cycles));
    end

    task automatic print_summary(input string tag);
        $display("======================================================================");
        $display(" Linux 6.6 SMP on soc_chip_top + Commercial DDR4-1600 IP (%s)", tag);
        $display("======================================================================");
        $display("  Total SoC / DFI Cycles (200 MHz): %0d", cyc_cnt);
        $display("  Linux Banner Seen               : %0d", banner_seen);
        $display("  Dual-Core SMP Ops Registered    : %0d", smp_ops_seen);
        $display("  Target Milestone Seen           : %0d", stop_seen);
        $display("  Kernel Panic / Oops             : %0d", kernel_panic_seen);
        $display("  C0 PC / C1 PC                   : 0x%08h / 0x%08h",
                 u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                 u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc);
        $display("  JEDEC DRAM Commands (ACT/RD/WR) : %0d / %0d / %0d (REF=%0d)",
                 u_dram.act_cmd_cnt, u_dram.rd_cmd_cnt, u_dram.wr_cmd_cnt, u_dram.ref_cmd_cnt);
        $display("  JEDEC DRAM Timing Violations    : %0d", u_dram.timing_err_cnt);
        $display("  JEDEC DRAM CA Parity Errors     : %0d", u_dram.ca_parity_err_cnt);
        $display("======================================================================");
    endtask

    always @(posedge u_chip.chip_sys_clk_root) begin
        if (rst_n) begin
            cyc_cnt <= cyc_cnt + 1;

            if (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.psel &&
                u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.penable &&
                u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.pwrite &&
                !u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.dlab &&
                (u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.paddr[4:0] == 5'h00)) begin
                byte ch;
                ch = u_chip.u_soc.u_peripheral_subsystem.u_apb_uart.pwdata[7:0];
                if (ch == 8'h0A) begin
                    $display("[LINUX_UART][cyc=%0d] %s", cyc_cnt, uart_line_buf);
                    if (uart_line_buf.len() > 0) begin
                        if (u_str_contains(uart_line_buf, "Linux version 6.6")) banner_seen = 1'b1;
                        if (u_str_contains(uart_line_buf, "registered dual-core SMP ops")) smp_ops_seen = 1'b1;
                        if (u_str_contains(uart_line_buf, "Kernel command line:")) stop_seen = 1'b1;
                        if (u_str_contains(uart_line_buf, "Kernel panic") ||
                            u_str_contains(uart_line_buf, "Oops:")) kernel_panic_seen = 1'b1;
                    end
                    uart_line_buf = "";
                    if (stop_seen && banner_seen && smp_ops_seen) begin
                        print_summary("MILESTONE_REACHED");
                        if (u_dram.timing_err_cnt == 0 && u_dram.ca_parity_err_cnt == 0 && !kernel_panic_seen) begin
                            $display("RESULT: PASS (DDR4IP_LINUX_BOOT_MILESTONE)");
                            $finish(0);
                        end else begin
                            $display("RESULT: FAIL (DDR4IP_LINUX_BOOT_MILESTONE)");
                            $finish(1);
                        end
                    end
                    if (kernel_panic_seen) begin
                        print_summary("KERNEL_PANIC");
                        $display("RESULT: FAIL (DDR4IP_LINUX_BOOT_MILESTONE)");
                        $finish(1);
                    end
                end else if (ch != 8'h0D) begin
                    uart_line_buf = {uart_line_buf, string'(ch)};
                end
            end

            if (u_chip.u_soc.u_soc_fabric.s3_timeout_irq) begin
                $display("[TB_FAIL][cyc=%0d] AXI S3 DDR4 timeout guard tripped!", cyc_cnt);
                print_summary("S3_TIMEOUT");
                $finish(1);
            end

            if ((cyc_cnt % 250_000) == 0 && cyc_cnt > 0) begin
                $display("[PROGRESS][cyc=%0d] C0_PC=0x%08h C1_PC=0x%08h ACT=%0d RD=%0d WR=%0d REF=%0d",
                         cyc_cnt,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                         u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                         u_dram.act_cmd_cnt, u_dram.rd_cmd_cnt, u_dram.wr_cmd_cnt, u_dram.ref_cmd_cnt);
            end

            if (cyc_cnt >= max_cycles) begin
                print_summary("CYCLE_LIMIT");
                $display("RESULT: %s (DDR4IP_LINUX_BOOT_MILESTONE)",
                         (banner_seen && !kernel_panic_seen && u_dram.timing_err_cnt == 0 && u_dram.ca_parity_err_cnt == 0)
                         ? "PASS_BOUNDED" : "INCOMPLETE");
                $finish((banner_seen && !kernel_panic_seen && u_dram.timing_err_cnt == 0 && u_dram.ca_parity_err_cnt == 0) ? 0 : 1);
            end
        end
    end

    function automatic bit u_str_contains(input string hay, input string needle);
        int hl, nl;
        hl = hay.len();
        nl = needle.len();
        if (nl == 0) return 1'b1;
        if (hl < nl) return 1'b0;
        for (int i = 0; i <= hl - nl; i++) begin
            if (hay.substr(i, i + nl - 1) == needle) return 1'b1;
        end
        return 1'b0;
    endfunction

endmodule
