// =============================================================================
// Module: tb_soc_ddr4ip_e2e
// Description:
//   Full-Chip MIPS32 SoC + Commercial DDR4 IP (`ddr4_subsys_top`, x32+ECC = x40)
//   End-to-End Pin-Level Verification Testbench.
//
//   Architecture under test:
//     MIPS32r2 CPU (Boot ROM @ 0xBFC0_0000, MMU/TLB)
//       -> L1 I-Cache & L1 D-Cache (32B lines)
//       -> AXI4 Multi-Outstanding Crossbar & RAS Timeout Firewalls (`soc_fabric`)
//       -> 4-Way Set-Associative Write-Back L2 Cache (`u_ddr_l2_cache`, 128 KB)
//       -> Commercial DDR4 Subsystem IP (`ddr4_subsys_top`: Controller + SECDED
//          ECC + FR-FCFS CAM + DFI 4.0 1:4 + Digital PHY + Analog/IO Macro)
//       -> 40-bit Bidirectional DDR4 Pin Bus (DQ[39:0], DQS_t/c[4:0], DM_n[4:0])
//       -> Independent JESD79-4 DDR4 SDRAM Model (`CHECK_TIMING=1`)
//          + `ddr4_jedec_sva` + `dfi4_protocol_sva`
// =============================================================================

`timescale 1ns/1ps

module tb_ddr4ip_dram_board (
    input  wire        ddr_ck_t,
    input  wire        ddr_ck_c,
    input  wire [0:0]  ddr_cke,
    input  wire [0:0]  ddr_cs_n,
    input  wire        ddr_act_n,
    input  wire [16:0] ddr_addr,
    input  wire [1:0]  ddr_ba,
    input  wire [1:0]  ddr_bg,
    input  wire [0:0]  ddr_odt,
    input  wire        ddr_reset_n,
    input  wire        ddr_par,
    output wire        ddr_alert_n,
    inout  wire [4:0]  ddr_dm_n,
    inout  wire [39:0] ddr_dq,
    inout  wire [4:0]  ddr_dqs_t,
    inout  wire [4:0]  ddr_dqs_c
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

endmodule

module tb_soc_ddr4ip_e2e;

    // -------------------------------------------------------------------------
    // System / DFI Clock: 312.5 MHz (3.2 ns period -> 4x DDR_CK = 800 ps / DDR4-2500)
    // -------------------------------------------------------------------------
    logic clk   = 1'b0;
    logic por_n = 1'b0;
    logic rst_n = 1'b0;

    always #1.6 clk = ~clk;

    wire [31:0] gpio_pins;
    wire [3:0]  qspi_io;
    wire        uart_tx, uart_rts_n, uart_dtr_n;
    wire        spi_sclk, spi_cs_n, spi_mosi;
    wire        tdo;

    // External x40 DDR4 + ECC + PAR + ALERT_n Pin Bus
    wire        ddr_ck_t, ddr_ck_c, ddr_cke, ddr_cs_n, ddr_act_n;
    wire [16:0] ddr_addr;
    wire [1:0]  ddr_ba, ddr_bg;
    wire        ddr_odt, ddr_reset_n, ddr_par;
    tri1        ddr_alert_n;
    wire [4:0]  ddr_dm_n;
    wire [39:0] ddr_dq;
    wire [4:0]  ddr_dqs_t, ddr_dqs_c;

    // -------------------------------------------------------------------------
    // Full Integrated MIPS32 SoC Instantiation
    // -------------------------------------------------------------------------
    mips_soc_impl #(
        .ENABLE_EXT_AXI_MASTER     (1'b0),
        .ENABLE_DUAL_CORE          (1'b0),
        .ENABLE_APB_FAULT_INJECTOR (1'b0),
        .ENABLE_FLASH_IMAGE_MODEL  (1'b0),
        .ENABLE_UART_PINS          (1'b1),
        .ENABLE_QSPI_QUAD          (1'b0),
        .ENABLE_DDR4_STATUS        (1'b1),
        .ENABLE_DDR4_STATUS_FATAL  (1'b0),
        .ENABLE_VEIC               (1'b0),
        .ENABLE_HARDWARE_WALKER    (1'b0),
        .ENABLE_GATEWAY_PERIPHS    (1'b0),
        .SPLIT_PAD_IF              (1'b0),
        .DDR_SPEED_BIN             (2400)
    ) u_soc (
        .clk           (clk),
        .por_n         (por_n),
        .rst_n         (rst_n),
        .scan_mode     (1'b0),
        .scan_en       (1'b0),
        .mbist_mode    (1'b0),
        .wdt_reset_out (),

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

        .gpio_pins     (gpio_pins),
        .gpio_in       (32'd0),
        .gpio_out      (),
        .gpio_oe       (),

        .uart_rx       (1'b1),
        .uart_tx       (uart_tx),
        .uart_cts_n    (1'b0),
        .uart_rts_n    (uart_rts_n),
        .uart_dsr_n    (1'b0),
        .uart_dtr_n    (uart_dtr_n),
        .uart_dcd_n    (1'b0),
        .uart_ri_n     (1'b1),

        .spi_sclk      (spi_sclk),
        .spi_cs_n      (spi_cs_n),
        .spi_mosi      (spi_mosi),
        .spi_miso      (1'b1),
        .qspi_io       (qspi_io),
        .qspi_io_in    (4'hF),
        .qspi_io_out   (),
        .qspi_io_oen_p (),

        .tck           (1'b0),
        .trst_n        (rst_n),
        .tms           (1'b1),
        .tdi           (1'b1),
        .tdo           (tdo),

        .ext_awid      (4'd0),
        .ext_awaddr    (32'd0),
        .ext_awlen     (8'd0),
        .ext_awsize    (3'd0),
        .ext_awburst   (2'd0),
        .ext_awlock    (2'd0),
        .ext_awcache   (4'd0),
        .ext_awprot    (3'd0),
        .ext_awvalid   (1'b0),
        .ext_awready   (),
        .ext_wdata     (32'd0),
        .ext_wstrb     (4'd0),
        .ext_wlast     (1'b0),
        .ext_wvalid    (1'b0),
        .ext_wready    (),
        .ext_bid       (),
        .ext_bresp     (),
        .ext_bvalid    (),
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
        .ext_arready   (),
        .ext_rid       (),
        .ext_rdata     (),
        .ext_rresp     (),
        .ext_rlast     (),
        .ext_rvalid    (),
        .ext_rready    (1'b1),

        .i2c_scl_i     (1'b1),
        .i2c_scl_o     (),
        .i2c_scl_oen   (),
        .i2c_sda_i     (1'b1),
        .i2c_sda_o     (),
        .i2c_sda_oen   (),
        .eth_mdc       (),
        .eth_mdio_o    (),
        .eth_mdio_oen  (),
        .eth_mdio_i    (1'b1),
        .rmii_ref_clk  (clk),
        .rmii_txen     (),
        .rmii_txd      (),
        .rmii_crs_dv   (1'b0),
        .rmii_rxd      (2'b00)
    );

    // -------------------------------------------------------------------------
    // Pin-Level x40 JEDEC DDR4 SDRAM Model + JEDEC SVA + DFI 4.0 SVA
    // -------------------------------------------------------------------------
    tb_ddr4ip_dram_board u_board (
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
        .ddr_alert_n (ddr_alert_n),
        .ddr_dm_n    (ddr_dm_n),
        .ddr_dq      (ddr_dq),
        .ddr_dqs_t   (ddr_dqs_t),
        .ddr_dqs_c   (ddr_dqs_c)
    );

    dfi4_protocol_sva #(
        .PHY_DQ_W  (40),
        .PHY_DM_W  (5),
        .NUM_RANKS (1),
        .BG_WIDTH  (2),
        .BA_WIDTH  (2)
    ) u_dfi_sva (
        .dfi_clk              (clk),
        .dfi_rst_n            (u_soc.u_memory_subsystem.u_ddr4_subsys.sys_rst_n),
        .dfi_address          (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_address),
        .dfi_bank             (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_bank),
        .dfi_bg               (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_bg),
        .dfi_act_n            (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_act_n),
        .dfi_ras_n            (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ras_n),
        .dfi_cas_n            (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cas_n),
        .dfi_we_n             (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_we_n),
        .dfi_cs_n             (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cs_n),
        .dfi_cke              (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_cke),
        .dfi_odt              (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_odt),
        .dfi_reset_n          (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_reset_n),
        .dfi_wrdata_en        (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_wrdata_en),
        .dfi_wrdata           (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_wrdata),
        .dfi_wrdata_mask      (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_wrdata_mask),
        .dfi_rddata_en        (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_rddata_en),
        .dfi_rddata           (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_rddata),
        .dfi_rddata_valid     (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_rddata_valid),
        .dfi_init_start       (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_init_start),
        .dfi_init_complete    (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_init_complete),
        .dfi_ctrlupd_req      (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ctrlupd_req),
        .dfi_ctrlupd_ack      (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_ctrlupd_ack),
        .dfi_phyupd_req       (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_phyupd_req),
        .dfi_phyupd_type      (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_phyupd_type),
        .dfi_phyupd_ack       (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_phyupd_ack),
        .dfi_lp_ctrl_req      (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_ctrl_req),
        .dfi_lp_data_req      (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_data_req),
        .dfi_lp_wakeup        (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_wakeup),
        .dfi_lp_ack           (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_lp_ack),
        .dfi_dram_clk_disable (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_dram_clk_disable),
        .dfi_parity_in        (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_parity_in),
        .dfi_alert_n          (u_soc.u_memory_subsystem.u_ddr4_subsys.dfi_alert_n)
    );

    // -------------------------------------------------------------------------
    // Live SoC Bus, Cache-Hierarchy, & UART Telemetry Monitors
    // -------------------------------------------------------------------------
    int unsigned cyc_cnt                  = 0;
    int unsigned l1_icache_ddr_refill_cnt = 0;
    int unsigned l1_dcache_ddr_refill_cnt = 0;
    int unsigned l1_dcache_ddr_wb_cnt     = 0;
    int unsigned l2_ddr_refill_cnt        = 0;
    int unsigned l2_ddr_wb_evict_cnt      = 0;
    int unsigned uc_ddr_rd_cnt            = 0;
    int unsigned uc_ddr_wr_cnt            = 0;
    bit          uart_pass_banner_seen    = 1'b0;
    string       uart_line_buf            = "";

    bit          mbox_exit_seen        = 1'b0;
    logic [31:0] mbox_exit_val         = 32'd0;
    int unsigned mbox_drain_cnt        = 0;

    localparam int unsigned MAX_SIM_CYCLES = 1_500_000;

    always @(posedge clk) begin
        if (rst_n) begin
            cyc_cnt <= cyc_cnt + 1;

            // L1 I-Cache -> DDR4 32B line refill monitor
            if (u_soc.m0_arvalid && u_soc.m0_arready &&
                (u_soc.m0_araddr >= 32'h0800_0000) && (u_soc.m0_araddr < 32'h1000_0000) &&
                (u_soc.m0_arlen == 8'd7)) begin
                l1_icache_ddr_refill_cnt <= l1_icache_ddr_refill_cnt + 1;
            end

            // L1 D-Cache -> DDR4 32B line refill & dirty writeback monitor
            if (u_soc.m1_arvalid && u_soc.m1_arready &&
                (u_soc.m1_araddr >= 32'h0800_0000) && (u_soc.m1_araddr < 32'h1000_0000) &&
                (u_soc.m1_arlen == 8'd7)) begin
                l1_dcache_ddr_refill_cnt <= l1_dcache_ddr_refill_cnt + 1;
            end
            if (u_soc.m1_awvalid && u_soc.m1_awready &&
                (u_soc.m1_awaddr >= 32'h0800_0000) && (u_soc.m1_awaddr < 32'h1000_0000) &&
                (u_soc.m1_awlen == 8'd7)) begin
                l1_dcache_ddr_wb_cnt <= l1_dcache_ddr_wb_cnt + 1;
            end

            // L2 Cache -> Commercial DDR4 IP 32B burst vs 4B uncached monitor
            if (u_soc.u_memory_subsystem.ddr_l2m_arvalid &&
                u_soc.u_memory_subsystem.ddr_l2m_arready) begin
                if (u_soc.u_memory_subsystem.ddr_l2m_arlen == 8'd7)
                    l2_ddr_refill_cnt <= l2_ddr_refill_cnt + 1;
                else if (u_soc.u_memory_subsystem.ddr_l2m_arlen == 8'd0)
                    uc_ddr_rd_cnt <= uc_ddr_rd_cnt + 1;
            end
            if (u_soc.u_memory_subsystem.ddr_l2m_awvalid &&
                u_soc.u_memory_subsystem.ddr_l2m_awready) begin
                if (u_soc.u_memory_subsystem.ddr_l2m_awlen == 8'd7)
                    l2_ddr_wb_evict_cnt <= l2_ddr_wb_evict_cnt + 1;
                else if (u_soc.u_memory_subsystem.ddr_l2m_awlen == 8'd0)
                    uc_ddr_wr_cnt <= uc_ddr_wr_cnt + 1;
            end

            // UART 16550 THR write monitor (only when DLAB == 0)
            if (u_soc.u_peripheral_subsystem.u_apb_uart.psel &&
                u_soc.u_peripheral_subsystem.u_apb_uart.penable &&
                u_soc.u_peripheral_subsystem.u_apb_uart.pwrite &&
                !u_soc.u_peripheral_subsystem.u_apb_uart.dlab &&
                (u_soc.u_peripheral_subsystem.u_apb_uart.paddr[4:0] == 5'h00)) begin
                byte ch;
                ch = u_soc.u_peripheral_subsystem.u_apb_uart.pwdata[7:0];
                if (ch == 8'h0A) begin
                    $display("[UART][%0t] %s", $time, uart_line_buf);
                    if (uart_line_buf == "DDR4IP_SOC_E2E: PASS") begin
                        uart_pass_banner_seen <= 1'b1;
                    end
                    uart_line_buf = "";
                end else if (ch != 8'h0D) begin
                    uart_line_buf = {uart_line_buf, string'(ch)};
                end
            end

            // Fail immediately if AXI S3 DDR timeout firewall ever trips
            if (u_soc.u_soc_fabric.s3_timeout_irq) begin
                $display("[TB_FAIL][%0t] AXI S3 DDR4 timeout guard tripped!", $time);
                $finish(1);
            end

            // Watch SoC exit mailbox write (kseg1 VA 0xA000_FFFC -> SRAM PA 0x0000_FFFC)
            if (!mbox_exit_seen &&
                u_soc.u_core_subsystem.u_core.u_cpu.data_req &&
                u_soc.u_core_subsystem.u_core.u_cpu.data_we &&
                u_soc.u_core_subsystem.u_core.u_cpu.data_addr_ok &&
                (u_soc.u_core_subsystem.u_core.u_cpu.mem_vaddr == 32'hA000_FFFC)) begin
                mbox_exit_seen <= 1'b1;
                mbox_exit_val  <= u_soc.u_core_subsystem.u_core.u_cpu.data_wdata;
                mbox_drain_cnt <= 0;
            end else if (mbox_exit_seen) begin
                if (mbox_drain_cnt >= 24) begin
                    check_and_report_exit(mbox_exit_val);
                end else begin
                    mbox_drain_cnt <= mbox_drain_cnt + 1;
                end
            end

            if (cyc_cnt >= MAX_SIM_CYCLES) begin
                $display("[TB_FAIL][%0t] SoC Simulation Watchdog Timeout after %0d cycles (PC=0x%08h)",
                         $time, cyc_cnt, u_soc.u_core_subsystem.u_core.u_cpu.u_mips_if_stage.pc);
                $finish(1);
            end
        end
    end

    task automatic check_and_report_exit(input logic [31:0] mbox_val);
        bit ok;
        ok = 1'b1;

        $display("======================================================================");
        $display(" MIPS32 SoC + Commercial DDR4 IP (x40 ECC) E2E Signoff Summary");
        $display("======================================================================");
        $display("  Total SoC / DFI Cycles          : %0d", cyc_cnt);
        $display("  CPU Mailbox Exit Code           : 0x%08h", mbox_val);
        $display("  UART PASS Banner Observed       : %0d", uart_pass_banner_seen);
        $display("  Uncached DDR4 4B Writes / Reads : %0d / %0d", uc_ddr_wr_cnt, uc_ddr_rd_cnt);
        $display("  L1 D-Cache 32B Refills / WBs    : %0d / %0d", l1_dcache_ddr_refill_cnt, l1_dcache_ddr_wb_cnt);
        $display("  L1 I-Cache 32B DDR4 Refills     : %0d", l1_icache_ddr_refill_cnt);
        $display("  L2 Cache   32B Refills / WBs    : %0d / %0d", l2_ddr_refill_cnt, l2_ddr_wb_evict_cnt);
        $display("  JEDEC DRAM Commands (ACT/RD/WR) : %0d / %0d / %0d (REF=%0d)",
                 u_board.u_dram.act_cmd_cnt,
                 u_board.u_dram.rd_cmd_cnt,
                 u_board.u_dram.wr_cmd_cnt,
                 u_board.u_dram.ref_cmd_cnt);
        $display("  JEDEC DRAM Timing Violations    : %0d",
                 u_board.u_dram.timing_err_cnt);
        $display("  JEDEC DRAM CA Parity Errors     : %0d",
                 u_board.u_dram.ca_parity_err_cnt);
        $display("======================================================================");

        if (mbox_val !== 32'hDEAD_BEEF) begin
            $display("[TB_FAIL] Mailbox exit value 0x%08h != 0xDEADBEEF", mbox_val);
            ok = 1'b0;
        end
        if (!uart_pass_banner_seen) begin
            $display("[TB_FAIL] Missing 'DDR4IP_SOC_E2E: PASS' UART banner");
            ok = 1'b0;
        end
        if (u_board.u_dram.timing_err_cnt != 0) begin
            $display("[TB_FAIL] JEDEC DRAM model reported %0d timing violations!",
                     u_board.u_dram.timing_err_cnt);
            ok = 1'b0;
        end
        if (u_board.u_dram.ca_parity_err_cnt != 0) begin
            $display("[TB_FAIL] JEDEC DRAM model reported %0d CA parity violations!",
                     u_board.u_dram.ca_parity_err_cnt);
            ok = 1'b0;
        end
        if (uc_ddr_wr_cnt == 0 || uc_ddr_rd_cnt == 0) begin
            $display("[TB_FAIL] Expected non-zero uncached kseg1 DDR4 reads and writes");
            ok = 1'b0;
        end
        if (l1_dcache_ddr_refill_cnt == 0 || l1_dcache_ddr_wb_cnt == 0) begin
            $display("[TB_FAIL] Expected non-zero L1 D-Cache 32B refills and dirty writebacks");
            ok = 1'b0;
        end
        if (l1_icache_ddr_refill_cnt == 0) begin
            $display("[TB_FAIL] Expected non-zero L1 I-Cache 32B instruction refills from DDR4");
            ok = 1'b0;
        end
        if (l2_ddr_refill_cnt == 0 || l2_ddr_wb_evict_cnt == 0) begin
            $display("[TB_FAIL] Expected non-zero 4-way WB L2 Cache 32B refills and dirty evictions");
            ok = 1'b0;
        end
        if (u_board.u_dram.act_cmd_cnt == 0 ||
            u_board.u_dram.rd_cmd_cnt == 0 ||
            u_board.u_dram.wr_cmd_cnt == 0) begin
            $display("[TB_FAIL] Expected non-zero JEDEC ACT/RD/WR pin commands on DRAM");
            ok = 1'b0;
        end

        if (ok) begin
            $display("RESULT: PASS (DDR4IP_SOC_E2E)");
            $finish(0);
        end else begin
            $display("RESULT: FAIL (DDR4IP_SOC_E2E)");
            $finish(1);
        end
    endtask

    // -------------------------------------------------------------------------
    // Power-On Reset Sequence
    // -------------------------------------------------------------------------
    initial begin
        por_n = 1'b0;
        rst_n = 1'b0;
        repeat (16) @(posedge clk);
        por_n = 1'b1;
        repeat (8)  @(posedge clk);
        rst_n = 1'b1;
    end

endmodule
