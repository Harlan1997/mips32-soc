`timescale 1ns/1ps
`include "soc_config.vh"

// =============================================================================
// File Name: tb_ddr4_jedec_timing.sv
// Description:
//   WP6 JEDEC DDR4 timing & refresh non-starvation verification gate.
//   Stresses tight back-to-back ACT/PRE/RD/WR across same-bank and cross-BG
//   rows under non-trivial timing constraints (T_RCD=4, T_RP=4, T_RAS=8,
//   T_RC=12, T_RFC=8, T_WR=4, T_REFI=64) while checking all JEDEC minimums
//   and verifying auto-refresh executes regularly without starvation.
// =============================================================================

module tb_ddr4_jedec_timing;

    localparam integer T_RCD   = 4;
    localparam integer T_RP    = 4;
    localparam integer T_RAS   = 8;
    localparam integer T_RC    = 12;
    localparam integer T_RFC   = 8;
    localparam integer T_WR    = 4;
    localparam integer T_REFI  = 64;

    reg clk   = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    reg  [3:0]  awid = 0, arid = 0;
    reg  [31:0] awaddr = 0, araddr = 0, wdata = 0;
    reg  [7:0]  awlen = 0, arlen = 0;
    reg  [2:0]  awsize = 3'd2, arsize = 3'd2;
    reg  [1:0]  awburst = 2'b01, arburst = 2'b01;
    reg         awvalid = 0, wvalid = 0, wlast = 0, arvalid = 0;
    reg  [3:0]  wstrb = 4'hF;
    reg         bready = 1'b1, rready = 1'b1;
    wire        awready, wready, bvalid, arready, rlast, rvalid;
    wire [3:0]  bid, rid;
    wire [1:0]  bresp, rresp;
    wire [31:0] rdata;

    wire        controller_present, init_done, training_done, refresh_busy, fatal_error;
    wire [15:0] error_code;
    wire        last_row_hit, last_row_miss, ecc_corr, ecc_uncorr;

    wire        ddr_ck_t, ddr_ck_c, ddr_cke, ddr_cs_n, ddr_act_n;
    wire [16:0] ddr_addr;
    wire [1:0]  ddr_ba;
    wire        ddr_bg, ddr_odt, ddr_reset_n;
    wire [15:0] ddr_dq;
    wire [1:0]  ddr_dqs_t, ddr_dqs_c, ddr_dm_n;

    reg         cfg_psel = 1'b0, cfg_penable = 1'b0, cfg_pwrite = 1'b0;
    reg  [7:0]  cfg_paddr = 8'd0;
    reg  [31:0] cfg_pwdata = 32'd0;
    wire [31:0] cfg_prdata;
    wire        cfg_pready, cfg_pslverr;

    ddr_subsys_wrapper #(
        .T_RCD       (T_RCD),
        .T_RP        (T_RP),
        .T_RAS       (T_RAS),
        .T_RFC       (T_RFC),
        .T_REFI      (T_REFI),
        .T_WR        (T_WR),
        .INIT_CYCLES (6),
        .RD_LATENCY  (2),
        .FAST_MODE   (1'b0)
    ) dut (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .s_awid                  (awid),
        .s_awaddr                (awaddr),
        .s_awlen                 (awlen),
        .s_awsize                (awsize),
        .s_awburst               (awburst),
        .s_awvalid               (awvalid),
        .s_awready               (awready),
        .s_wdata                 (wdata),
        .s_wstrb                 (wstrb),
        .s_wlast                 (wlast),
        .s_wvalid                (wvalid),
        .s_wready                (wready),
        .s_bid                   (bid),
        .s_bresp                 (bresp),
        .s_bvalid                (bvalid),
        .s_bready                (bready),
        .s_arid                  (arid),
        .s_araddr                (araddr),
        .s_arlen                 (arlen),
        .s_arsize                (arsize),
        .s_arburst               (arburst),
        .s_arvalid               (arvalid),
        .s_arready               (arready),
        .s_rid                   (rid),
        .s_rdata                 (rdata),
        .s_rresp                 (rresp),
        .s_rlast                 (rlast),
        .s_rvalid                (rvalid),
        .s_rready                (rready),
        .refresh_req             (1'b0),
        .controller_present      (controller_present),
        .init_done               (init_done),
        .training_done           (training_done),
        .refresh_busy            (refresh_busy),
        .fatal_error             (fatal_error),
        .error_code              (error_code),
        .last_row_hit            (last_row_hit),
        .last_row_miss           (last_row_miss),
        .ecc_correctable_error   (ecc_corr),
        .ecc_uncorrectable_error (ecc_uncorr),
        .cfg_psel                (cfg_psel),
        .cfg_penable             (cfg_penable),
        .cfg_pwrite              (cfg_pwrite),
        .cfg_paddr               (cfg_paddr),
        .cfg_pwdata              (cfg_pwdata),
        .cfg_prdata              (cfg_prdata),
        .cfg_pready              (cfg_pready),
        .cfg_pslverr             (cfg_pslverr),
        .ddr_ck_t                (ddr_ck_t),
        .ddr_ck_c                (ddr_ck_c),
        .ddr_cke                 (ddr_cke),
        .ddr_cs_n                (ddr_cs_n),
        .ddr_act_n               (ddr_act_n),
        .ddr_addr                (ddr_addr),
        .ddr_ba                  (ddr_ba),
        .ddr_bg                  (ddr_bg),
        .ddr_odt                 (ddr_odt),
        .ddr_reset_n             (ddr_reset_n),
        .ddr_dq                  (ddr_dq),
        .ddr_dqs_t               (ddr_dqs_t),
        .ddr_dqs_c               (ddr_dqs_c),
        .ddr_dm_n                (ddr_dm_n)
    );

    ddr4_dram_behavioral #(
        .MEM_DEPTH_WORDS (65536),
        .RD_LATENCY      (2)
    ) u_ext_dram (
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
        .ddr_dq      (ddr_dq),
        .ddr_dqs_t   (ddr_dqs_t),
        .ddr_dqs_c   (ddr_dqs_c),
        .ddr_dm_n    (ddr_dm_n)
    );

    integer vio_cnt, act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt;
    ddr4_dfi_jedec_checker #(
        .T_RCD      (T_RCD),
        .T_RP       (T_RP),
        .T_RAS      (T_RAS),
        .T_RC       (T_RC),
        .T_RFC      (T_RFC),
        .T_WR       (T_WR),
        .T_RTP      (1),
        .T_RRD_S    (2),
        .T_RRD_L    (3),
        .T_WTR_S    (2),
        .T_WTR_L    (3),
        .T_FAW      (8),
        .T_REFI_MAX (1200)
    ) u_checker (
        .clk               (clk),
        .rst_n             (rst_n),
        .dfi_address       (dut.dfi_address),
        .dfi_bank          (dut.dfi_bank),
        .dfi_bg            (dut.dfi_bg),
        .dfi_act_n         (dut.dfi_act_n),
        .dfi_ras_n         (dut.dfi_ras_n),
        .dfi_cas_n         (dut.dfi_cas_n),
        .dfi_we_n          (dut.dfi_we_n),
        .dfi_cs_n          (dut.dfi_cs_n),
        .dfi_wrdata_en     (dut.dfi_wrdata_en),
        .dfi_rddata_en     (dut.dfi_rddata_en),
        .dfi_init_start    (dut.dfi_init_start),
        .dfi_init_complete (dut.dfi_init_complete),
        .dfi_ctrlupd_req   (dut.dfi_ctrlupd_req),
        .dfi_phyupd_req    (dut.dfi_phyupd_req),
        .dfi_phyupd_ack    (dut.dfi_phyupd_ack),
        .violation_count   (vio_cnt),
        .cmd_act_count     (act_cnt),
        .cmd_rd_count      (rd_cnt),
        .cmd_wr_count      (wr_cnt),
        .cmd_pre_count     (pre_cnt),
        .cmd_ref_count     (ref_cnt)
    );

    integer err_count = 0;

    initial begin
        #2000000;
        $fatal(1, "tb_ddr4_jedec_timing watchdog timeout");
    end

    task automatic axi_write_word(input [31:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            awid = 4'h1; awaddr = addr; awlen = 8'd0; awsize = 3'd2; awburst = 2'b01; awvalid = 1'b1;
            @(posedge clk); while (!awready) @(posedge clk);
            @(negedge clk); awvalid = 1'b0;
            wdata = data; wstrb = 4'hF; wlast = 1'b1; wvalid = 1'b1;
            @(posedge clk); while (!wready) @(posedge clk);
            @(negedge clk); wvalid = 1'b0; wlast = 1'b0;
            @(posedge clk); while (!bvalid) @(posedge clk);
            if (bresp !== 2'b00) err_count = err_count + 1;
        end
    endtask

    task automatic axi_read_word(input [31:0] addr, input [31:0] exp_data);
        begin
            @(negedge clk);
            arid = 4'h2; araddr = addr; arlen = 8'd0; arsize = 3'd2; arburst = 2'b01; arvalid = 1'b1;
            @(posedge clk); while (!arready) @(posedge clk);
            @(negedge clk); arvalid = 1'b0;
            @(posedge clk); while (!rvalid) @(posedge clk);
            if ((rresp !== 2'b00) || (rdata !== exp_data)) begin
                $display("ERROR: JEDEC timing read mismatch addr=0x%08x got=0x%08x exp=0x%08x", addr, rdata, exp_data);
                err_count = err_count + 1;
            end
        end
    endtask

    task automatic apb_cfg_write(input [7:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            cfg_psel = 1'b1; cfg_penable = 1'b0; cfg_pwrite = 1'b1;
            cfg_paddr = addr; cfg_pwdata = data;
            @(posedge clk);
            @(negedge clk);
            cfg_penable = 1'b1;
            @(posedge clk);
            @(negedge clk);
            cfg_psel = 1'b0; cfg_penable = 1'b0; cfg_pwrite = 1'b0;
        end
    endtask

    integer i;
    reg [31:0] a;
    initial begin
        rst_n = 1'b0;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        while (!init_done) @(posedge clk);

        // 1. Tight same-bank row thrashing (stresses tRAS, tWR, tRP, tRC, tRCD)
        for (i = 0; i < 16; i = i + 1) begin
            a = `SOC_DDR_BASE + (i * 32'h0000_1000); // row i, bank 0
            axi_write_word(a, 32'hA500_0000 ^ i);
        end
        for (i = 0; i < 16; i = i + 1) begin
            a = `SOC_DDR_BASE + (i * 32'h0000_1000);
            axi_read_word(a, 32'hA500_0000 ^ i);
        end

        // 2. Cross-bank-group alternating WR->RD->PRE (stresses tRRD_S/L, tWTR_S/L, tRTP, tFAW)
        for (i = 0; i < 16; i = i + 1) begin
            a = `SOC_DDR_BASE + 32'h0001_0000 + ((i & 7) * 32'h100) + ((i >> 3) * 32'h1000);
            axi_write_word(a, 32'h5A5A_0000 + i);
            axi_read_word (a, 32'h5A5A_0000 + i);
        end

        // 3. Idle intervals to verify periodic auto-refresh fires cleanly multiple times
        repeat (320) @(posedge clk);

        // 4. Runtime APB CSR speed-bin reconfiguration (slower JEDEC timings via ddr4_cmd_scheduler)
        //    CSR 0x00: {tRFC=20, tRAS=14, tRP=8, tRCD=8}; CSR 0x04: {tREFI=120, tFAW=16, tWR=6}
        apb_cfg_write(8'h00, {8'd20, 8'd14, 8'd8, 8'd8});
        apb_cfg_write(8'h04, {16'd120, 8'd16, 8'd6});
        @(posedge clk);
        if ((dut.u_ddr4_ctrl.eff_t_rcd !== 16'd8) || (dut.u_ddr4_ctrl.eff_t_ras !== 16'd14)) begin
            $display("ERROR: runtime CSR timing override did not propagate to DFI controller");
            err_count = err_count + 1;
        end
        for (i = 0; i < 8; i = i + 1) begin
            a = `SOC_DDR_BASE + 32'h0002_0000 + (i * 32'h0000_1000);
            axi_write_word(a, 32'hC0DE_0000 + i);
            axi_read_word (a, 32'hC0DE_0000 + i);
        end

        // 5. Real Self-Refresh entry/exit via ddr4_cmd_scheduler CSR 0x08 -> external ddr_cke=0
        apb_cfg_write(8'h08, 32'h0000_0003); // sr_req=1, fr_fcfs_en=1
        repeat (40) @(posedge clk);
        if (ddr_cke !== 1'b0) begin
            $display("ERROR: ddr_cke did not drop to 0 in Self-Refresh");
            err_count = err_count + 1;
        end
        apb_cfg_write(8'h08, 32'h0000_0002); // sr_req=0 (exit SR)
        repeat (20) @(posedge clk);
        if (ddr_cke !== 1'b1) begin
            $display("ERROR: ddr_cke did not return to 1 after Self-Refresh exit");
            err_count = err_count + 1;
        end
        // Verify DRAM data retained across self-refresh
        for (i = 0; i < 8; i = i + 1) begin
            a = `SOC_DDR_BASE + 32'h0002_0000 + (i * 32'h0000_1000);
            axi_read_word(a, 32'hC0DE_0000 + i);
        end

        if (vio_cnt != 0) begin
            $display("ERROR: JEDEC timing checker reported %0d violations", vio_cnt);
            err_count = err_count + vio_cnt;
        end
        if (ref_cnt < 4) begin
            $display("ERROR: insufficient auto-refresh count ref_cnt=%0d (expected >= 4)", ref_cnt);
            err_count = err_count + 1;
        end

        if (err_count == 0) begin
            $display("REGRESSION_TEST_SUCCESS ddr4_jedec_timing act=%0d rd=%0d wr=%0d pre=%0d ref=%0d vio=0",
                     act_cnt, rd_cnt, wr_cnt, pre_cnt, ref_cnt);
            $finish;
        end else begin
            $fatal(1, "ddr4_jedec_timing failed errors=%0d", err_count);
        end
    end

endmodule
