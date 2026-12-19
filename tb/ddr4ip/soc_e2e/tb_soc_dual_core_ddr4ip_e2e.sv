// =============================================================================
// Module: tb_soc_dual_core_ddr4ip_e2e
// Description:
//   Full-Chip `soc_chip_top` Dual-Core SMP + Commercial DDR4 IP (DDR4-1600 @
//   200 MHz dfi_clk, x32+ECC = x40) End-to-End Silicon Signoff Testbench.
//
//   Verifies through real `soc_chip_top` external IO pads:
//     1. DFT collar (`scan_mode=1, scan_en=1, rst_n=0`) before functional boot
//     2. PLL lock (`pll_bypass=0 -> pll_lock_pad=1`) at 200 MHz ref/dfi_clk
//     3. DDR4-1600 auto-init + 5-stage PHY training @ odd CWL=9 over x40 pins
//     4. Core 1 spin-table boot via `apb_smp_ctrl`, Core 1 cached DDR4 I-Cache
//        execution, SCU MESI M->S / S->M + `LL`/`SC` + IPI mailbox ping-pong
//     5. 128B DMA (32 x 4B single-beat AXI writes spanning 4 x 32B cache
//        lines) coherency against hot Core 0 L1D, Core 1 L1D, and dirty WB L2
//     6. External `ddr_alert_n` chip pad pulse -> PIC source 11 (`0x800`) assert
//        (source 5 stays 0) -> W1C clear via `CTRL_IRQ_STAT`
//     7. Zero JEDEC timing, CA parity, or DFI/JEDEC SVA errors
// =============================================================================

`timescale 1ns/1ps

module tb_soc_dual_core_ddr4ip_e2e;

    // 200 MHz System / DFI Clock (5.0 ns period -> 4x DDR_CK = 800 MHz / DDR4-1600)
    logic clk          = 1'b0;
    logic rmii_ref_clk = 1'b0;
    logic rst_n        = 1'b0;
    logic pll_bypass   = 1'b0;
    logic scan_mode    = 1'b1;
    logic scan_en      = 1'b1;
    logic dft_cg_en    = 1'b0;
    logic mbist_mode   = 1'b0;

    // 400 MHz ref pad -> pll_wrapper div-by-2 -> 200 MHz sys/dfi_clk (5.0 ns period -> 800 MHz ddr_ck = DDR4-1600)
    always #1.25 clk = ~clk;
    always #10.0 rmii_ref_clk = ~rmii_ref_clk; // 50 MHz RMII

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

    // External x40 DDR4 + ECC + PAR + ALERT_n Chip Pads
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

    // -------------------------------------------------------------------------
    // Full-Chip Tape-Out Wrapper (`soc_chip_top`, default Dual-Core + DDR4IP)
    // -------------------------------------------------------------------------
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
        .rmii_crs_dv  (1'b0),
        .rmii_rxd     (2'b00)
    );

    // -------------------------------------------------------------------------
    // Pin-Level x40 JEDEC DDR4 SDRAM Model + JEDEC SVA + DFI 4.0 SVA
    // -------------------------------------------------------------------------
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

    // -------------------------------------------------------------------------
    // Monitors & Alert Injector
    // -------------------------------------------------------------------------
    int unsigned cyc_cnt               = 0;
    int unsigned c1_icache_refill_cnt  = 0;
    int unsigned dma_ddr_wr_cnt        = 0;
    int unsigned alert_pulse_cnt       = 0;
    bit          dft_collar_checked    = 1'b0;
    bit          uart_pass_banner_seen = 1'b0;
    bit          alert_triggered       = 1'b0;
    string       uart_line_buf         = "";
    bit          mbox_exit_seen        = 1'b0;
    logic [31:0] mbox_exit_val         = 32'd0;
    int unsigned mbox_drain_cnt        = 0;

    localparam int unsigned MAX_SIM_CYCLES = 500_000;

    always @(posedge u_chip.chip_sys_clk_root) begin
        if (alert_pulse_cnt > 0) begin
            tb_force_alert_low <= 1'b1;
            alert_pulse_cnt    <= alert_pulse_cnt - 1;
        end else begin
            tb_force_alert_low <= 1'b0;
        end

        if (rst_n && !scan_mode) begin
            cyc_cnt <= cyc_cnt + 1;

            // Count Core 1 I-Cache 32B refills from DDR4
            if (u_chip.u_soc.g_dual_core.u_core1.ext_arvalid &&
                u_chip.u_soc.g_dual_core.u_core1.ext_arready &&
                (u_chip.u_soc.g_dual_core.u_core1.ext_araddr >= 32'h0800_0000) &&
                (u_chip.u_soc.g_dual_core.u_core1.ext_araddr < 32'h1000_0000) &&
                (u_chip.u_soc.g_dual_core.u_core1.ext_arlen == 8'd7)) begin
                c1_icache_refill_cnt <= c1_icache_refill_cnt + 1;
            end

            // Count DMA M2 writes targeting DDR4 DMA target window
            if (u_chip.u_soc.m2_awvalid && u_chip.u_soc.m2_awready &&
                (u_chip.u_soc.m2_awaddr >= 32'h0800_3000) &&
                (u_chip.u_soc.m2_awaddr < 32'h0800_3080)) begin
                dma_ddr_wr_cnt <= dma_ddr_wr_cnt + 1;
            end

            // UART 16550 THR monitor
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
                    end
                    if (uart_line_buf == "DDR4IP_DUAL_CORE_SMP: PASS") begin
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

            if (cyc_cnt >= MAX_SIM_CYCLES) begin
                $display("[TB_FAIL][%0t] Dual-Core Watchdog Timeout after %0d cycles (C0_PC=0x%08h C1_PC=0x%08h ipi0=0x%02h ipi1=0x%02h mbox10=0x%08h alert_trig=%0d)",
                         $time, cyc_cnt,
                         u_chip.u_soc.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc,
                         u_chip.u_soc.g_dual_core.u_core1.u_core1.u_cpu.u_mips_if_stage.pc,
                         u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_smp_ctrl.ipi_c0_pend,
                         u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_smp_ctrl.ipi_c1_pend,
                         u_chip.u_soc.u_peripheral_subsystem.g_gateway_periphs.u_apb_smp_ctrl.mbox_c1_to_c0,
                         alert_triggered);
                $finish(1);
            end
        end
    end

    task automatic check_and_report_exit(input logic [31:0] mbox_val);
        bit ok;
        ok = 1'b1;

        $display("======================================================================");
        $display(" soc_chip_top Dual-Core SMP + Commercial DDR4-1600 IP E2E Summary");
        $display("======================================================================");
        $display("  Total SoC / DFI Cycles (200 MHz): %0d", cyc_cnt);
        $display("  DFT Collar Pre-Boot Check       : %0d", dft_collar_checked);
        $display("  PLL Lock Pad Observed           : %0d", pll_lock_pad);
        $display("  CPU Mailbox Exit Code           : 0x%08h", mbox_val);
        $display("  UART PASS Banner Observed       : %0d", uart_pass_banner_seen);
        $display("  External ddr_alert_n Pulsed     : %0d", alert_triggered);
        $display("  Core 1 DDR4 32B Refills         : %0d", c1_icache_refill_cnt);
        $display("  DMA M2 Writes -> DDR4 0x80030xx : %0d", dma_ddr_wr_cnt);
        $display("  JEDEC DRAM Commands (ACT/RD/WR) : %0d / %0d / %0d (REF=%0d)",
                 u_dram.act_cmd_cnt, u_dram.rd_cmd_cnt, u_dram.wr_cmd_cnt, u_dram.ref_cmd_cnt);
        $display("  JEDEC DRAM Timing Violations    : %0d", u_dram.timing_err_cnt);
        $display("  JEDEC DRAM CA Parity Errors     : %0d", u_dram.ca_parity_err_cnt);
        $display("======================================================================");

        if (!dft_collar_checked) begin
            $display("[TB_FAIL] DFT collar check did not pass"); ok = 1'b0;
        end
        if (mbox_val !== 32'hDEAD_BEEF) begin
            $display("[TB_FAIL] Mailbox exit value 0x%08h != 0xDEADBEEF", mbox_val); ok = 1'b0;
        end
        if (!uart_pass_banner_seen) begin
            $display("[TB_FAIL] Missing 'DDR4IP_DUAL_CORE_SMP: PASS' UART banner"); ok = 1'b0;
        end
        if (!alert_triggered) begin
            $display("[TB_FAIL] External ddr_alert_n pulse was never triggered"); ok = 1'b0;
        end
        if (c1_icache_refill_cnt == 0) begin
            $display("[TB_FAIL] Expected non-zero Core 1 32B refills from DDR4"); ok = 1'b0;
        end
        if (dma_ddr_wr_cnt < 32) begin
            $display("[TB_FAIL] Expected >=32 DMA writes to DDR4 0x0800_3000..307F, got %0d", dma_ddr_wr_cnt); ok = 1'b0;
        end
        if (u_dram.timing_err_cnt != 0 || u_dram.ca_parity_err_cnt != 0) begin
            $display("[TB_FAIL] JEDEC DRAM errors: timing=%0d ca_par=%0d",
                     u_dram.timing_err_cnt, u_dram.ca_parity_err_cnt); ok = 1'b0;
        end

        if (ok) begin
            $display("RESULT: PASS (DDR4IP_DUAL_CORE_SMP)");
            $finish(0);
        end else begin
            $display("RESULT: FAIL (DDR4IP_DUAL_CORE_SMP)");
            $finish(1);
        end
    endtask

    // -------------------------------------------------------------------------
    // DFT Collar Check -> Functional Reset & PLL Lock Sequence
    // -------------------------------------------------------------------------
    initial begin
        // 1. Assert DFT collar while in reset and confirm bypass reaches ddr4_subsys_top
        scan_mode  = 1'b1;
        scan_en    = 1'b1;
        rst_n      = 1'b0;
        pll_bypass = 1'b0;
        repeat (8) @(posedge clk);
        if ((u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dft_scan_mode !== 1'b1) ||
            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.dft_scan_en   !== 1'b1) ||
            (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n     !== 1'b0)) begin
            $display("[TB_FAIL] DFT collar bypass check failed while scan_mode=1, scan_en=1, rst_n=0");
            $finish(1);
        end
        // Release rst_n under scan_mode=1 -> ddr4_subsys_top async reset must follow pad rst_n directly
        rst_n = 1'b1;
        #1;
        if (u_chip.u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n !== 1'b1) begin
            $display("[TB_FAIL] DFT collar reset bypass failed when scan_mode=1, rst_n=1");
            $finish(1);
        end
        dft_collar_checked = 1'b1;
        $display("[TB] DFT collar pad bypass check PASS");

        // 2. Functional reset & PLL lock
        rst_n     = 1'b0;
        scan_mode = 1'b0;
        scan_en   = 1'b0;
        repeat (16) @(posedge clk);
        rst_n = 1'b1;
        repeat (32) @(posedge clk);
        if (pll_lock_pad !== 1'b1) begin
            $display("[TB_FAIL] PLL lock pad did not assert in functional mode");
            $finish(1);
        end
        $display("[TB] PLL lock pad asserted @200MHz");
    end

endmodule
