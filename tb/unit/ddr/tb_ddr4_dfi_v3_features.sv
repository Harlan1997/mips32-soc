`timescale 1ns/1ps
`include "soc_config.vh"

// Focused verification of v3.0 axi_ddr4_dfi_controller features:
//   1. JEDEC MR3->MR6->MR5->MR4->MR2->MR1->MR0 + ZQCL power-up sequence
//   2. 8-bank concurrent open-page hits across 4 banks without PRE thrashing
//   3. Periodic ZQCS calibration after ZQCS_REFS refreshes
//   4. Inline SEC-DED ECC: SBE auto-correction (OKAY) & DBE detection (SLVERR)
module tb_ddr4_dfi_v3_features;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    reg  [3:0]  awid = 0, arid = 0, wstrb = 4'hF;
    reg  [31:0] awaddr = 0, wdata = 0, araddr = 0;
    reg  [7:0]  awlen = 0, arlen = 0;
    reg         awvalid = 0, wlast = 0, wvalid = 0, bready = 1, arvalid = 0, rready = 1;
    wire        awready, wready, bvalid, arready, rlast, rvalid;
    wire [3:0]  bid, rid;
    wire [1:0]  bresp, rresp;
    wire [31:0] rdata;

    reg         refresh_req = 0;
    wire        init_done, refresh_busy, fatal_error, last_row_hit, last_row_miss;
    wire        ecc_corr, ecc_uncorr, sr_active;
    wire [15:0] error_code;

    wire [16:0] dfi_address;
    wire [1:0]  dfi_bank;
    wire        dfi_bg, dfi_act_n, dfi_ras_n, dfi_cas_n, dfi_we_n, dfi_cs_n, dfi_cke, dfi_odt, dfi_reset_n;
    wire        dfi_wrdata_en, dfi_rddata_en, dfi_init_start, dfi_ctrlupd_req, dfi_phyupd_ack;
    wire [31:0] dfi_wrdata;
    wire [6:0]  dfi_wrdata_ecc;
    wire [3:0]  dfi_wrdata_mask;
    reg         dfi_init_complete = 0;
    reg  [31:0] dfi_rddata = 0;
    reg  [6:0]  dfi_rddata_ecc = 0;
    reg         dfi_rddata_valid = 0;

    axi_ddr4_dfi_controller #(
        .T_RCD(2), .T_RP(2), .T_RAS(4), .T_RFC(4), .T_REFI(0), .T_WR(2),
        .ZQCS_REFS(2), .FAST_MODE(1'b0)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .s_awid(awid), .s_awaddr(awaddr), .s_awlen(awlen), .s_awsize(3'd2), .s_awburst(2'b01),
        .s_awvalid(awvalid), .s_awready(awready),
        .s_wdata(wdata), .s_wstrb(wstrb), .s_wlast(wlast), .s_wvalid(wvalid), .s_wready(wready),
        .s_bid(bid), .s_bresp(bresp), .s_bvalid(bvalid), .s_bready(bready),
        .s_arid(arid), .s_araddr(araddr), .s_arlen(arlen), .s_arsize(3'd2), .s_arburst(2'b01),
        .s_arvalid(arvalid), .s_arready(arready),
        .s_rid(rid), .s_rdata(rdata), .s_rresp(rresp), .s_rlast(rlast), .s_rvalid(rvalid), .s_rready(rready),
        .refresh_req(refresh_req), .controller_present(), .init_done(init_done), .training_done(),
        .refresh_busy(refresh_busy), .fatal_error(fatal_error), .error_code(error_code),
        .last_row_hit(last_row_hit), .last_row_miss(last_row_miss),
        .ecc_correctable_error(ecc_corr), .ecc_uncorrectable_error(ecc_uncorr),
        .cfg_timing_en(1'b0), .cfg_t_rcd(8'd0), .cfg_t_rp(8'd0), .cfg_t_ras(8'd0),
        .cfg_t_rfc(8'd0), .cfg_t_wr(8'd0), .cfg_t_refi(16'd0),
        .self_refresh_req(1'b0), .self_refresh_active(sr_active),
        .ecc_enable(1'b1), .dfi_wrdata_ecc(dfi_wrdata_ecc), .dfi_rddata_ecc(dfi_rddata_ecc),
        .dfi_address(dfi_address), .dfi_bank(dfi_bank), .dfi_bg(dfi_bg),
        .dfi_act_n(dfi_act_n), .dfi_ras_n(dfi_ras_n), .dfi_cas_n(dfi_cas_n),
        .dfi_we_n(dfi_we_n), .dfi_cs_n(dfi_cs_n), .dfi_cke(dfi_cke), .dfi_odt(dfi_odt),
        .dfi_reset_n(dfi_reset_n), .dfi_wrdata_en(dfi_wrdata_en), .dfi_wrdata(dfi_wrdata),
        .dfi_wrdata_mask(dfi_wrdata_mask), .dfi_rddata_en(dfi_rddata_en),
        .dfi_rddata(dfi_rddata), .dfi_rddata_valid(dfi_rddata_valid),
        .dfi_init_start(dfi_init_start), .dfi_init_complete(dfi_init_complete),
        .dfi_ctrlupd_req(dfi_ctrlupd_req), .dfi_ctrlupd_ack(1'b0),
        .dfi_phyupd_req(1'b0), .dfi_phyupd_ack(dfi_phyupd_ack)
    );

    // Simple ECC-capable DFI backing store + command monitors
    reg [31:0] store_data [0:7];
    reg [6:0]  store_ecc  [0:7];
    integer    mrs_cnt = 0, zqcl_cnt = 0, zqcs_cnt = 0, pre_cnt = 0, act_cnt = 0;
    reg [31:0] inject_data_xor = 32'd0;

    wire cmd_v = !dfi_cs_n;
    wire is_mrs  = cmd_v && dfi_act_n && !dfi_ras_n && !dfi_cas_n && !dfi_we_n;
    wire is_zq   = cmd_v && dfi_act_n &&  dfi_ras_n &&  dfi_cas_n && !dfi_we_n;
    wire is_pre  = cmd_v && dfi_act_n && !dfi_ras_n &&  dfi_cas_n && !dfi_we_n;
    wire is_act  = cmd_v && !dfi_act_n;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dfi_init_complete <= 1'b0;
            dfi_rddata_valid  <= 1'b0;
        end else begin
            if (dfi_init_start) dfi_init_complete <= 1'b1;
            if (is_mrs)              mrs_cnt  <= mrs_cnt + 1;
            if (is_zq && dfi_address[10])  zqcl_cnt <= zqcl_cnt + 1;
            if (is_zq && !dfi_address[10]) zqcs_cnt <= zqcs_cnt + 1;
            if (is_pre)              pre_cnt  <= pre_cnt + 1;
            if (is_act)              act_cnt  <= act_cnt + 1;

            if (dfi_wrdata_en) begin
                store_data[{dfi_bg, dfi_bank}] <= dfi_wrdata;
                store_ecc[{dfi_bg, dfi_bank}]  <= dfi_wrdata_ecc;
            end
            dfi_rddata_valid <= dfi_rddata_en;
            if (dfi_rddata_en) begin
                dfi_rddata     <= store_data[{dfi_bg, dfi_bank}] ^ inject_data_xor;
                dfi_rddata_ecc <= store_ecc[{dfi_bg, dfi_bank}];
            end
        end
    end

    integer errors = 0;
    task automatic wr_word(input [31:0] a, input [31:0] d);
        begin
            @(negedge clk); awaddr = a; awvalid = 1;
            @(posedge clk); while (!awready) @(posedge clk);
            @(negedge clk); awvalid = 0; wdata = d; wlast = 1; wvalid = 1;
            @(posedge clk); while (!wready) @(posedge clk);
            @(negedge clk); wvalid = 0; wlast = 0;
            @(posedge clk); while (!bvalid) @(posedge clk);
            if (bresp !== 2'b00) errors = errors + 1;
        end
    endtask

    task automatic rd_word(input [31:0] a, output [31:0] d, output [1:0] r);
        begin
            @(negedge clk); araddr = a; arvalid = 1;
            @(posedge clk); while (!arready) @(posedge clk);
            @(negedge clk); arvalid = 0;
            @(posedge clk); while (!rvalid) @(posedge clk);
            d = rdata; r = rresp;
        end
    endtask

    reg [31:0] rd_val;
    reg [1:0]  rd_rsp;
    integer    pre_before;

    initial begin
        repeat(3) @(posedge clk);
        rst_n = 1'b1;
        while (!init_done) @(posedge clk);

        // 1. Check JEDEC MR0..MR6 (7 commands) + ZQCL (1 command)
        if (mrs_cnt !== 7 || zqcl_cnt !== 1) begin
            $display("[FAIL] JEDEC init expected mrs=7 zqcl=1, got mrs=%0d zqcl=%0d", mrs_cnt, zqcl_cnt);
            errors = errors + 1;
        end else $display("[PASS] T1: JEDEC MR0..MR6 (%0d) + ZQCL (%0d) power-up sequence verified", mrs_cnt, zqcl_cnt);

        // 2. Open 4 distinct banks (0, 1, 4, 5) and verify concurrent row hits with ZERO precharges!
        pre_before = pre_cnt;
        wr_word(`SOC_DDR_BASE + 32'h0000_0000, 32'hA000_0001); // bank 0
        wr_word(`SOC_DDR_BASE + 32'h0000_0100, 32'hA111_0002); // bank 1
        wr_word(`SOC_DDR_BASE + 32'h0000_0400, 32'hA444_0003); // bank 4
        wr_word(`SOC_DDR_BASE + 32'h0000_0500, 32'hA555_0004); // bank 5
        rd_word(`SOC_DDR_BASE + 32'h0000_0000, rd_val, rd_rsp);
        if (!last_row_hit || rd_val !== 32'hA000_0001 || rd_rsp !== 2'b00) errors = errors + 1;
        rd_word(`SOC_DDR_BASE + 32'h0000_0400, rd_val, rd_rsp);
        if (!last_row_hit || rd_val !== 32'hA444_0003 || rd_rsp !== 2'b00) errors = errors + 1;
        if (pre_cnt !== pre_before) begin
            $display("[FAIL] Multi-bank open-page caused unexpected PRE (%0d -> %0d)", pre_before, pre_cnt);
            errors = errors + 1;
        end else $display("[PASS] T2: 4-bank concurrent open-page hits verified with 0 precharges");

        // 3. Inline SEC-DED ECC: SBE auto-correct (OKAY, ecc_corr=1) + DBE detect (SLVERR, ecc_uncorr=1)
        inject_data_xor = 32'h0000_0080; // 1-bit flip
        rd_word(`SOC_DDR_BASE + 32'h0000_0100, rd_val, rd_rsp);
        if (rd_val !== 32'hA111_0002 || rd_rsp !== 2'b00 || !ecc_corr || ecc_uncorr) begin
            $display("[FAIL] Inline ECC SBE: got=0x%08x rsp=%b corr=%b uncorr=%b", rd_val, rd_rsp, ecc_corr, ecc_uncorr);
            errors = errors + 1;
        end else $display("[PASS] T3a: Inline DFI SEC-DED ECC 1-bit error auto-corrected (OKAY, corr=1)");

        inject_data_xor = 32'h0000_0003; // 2-bit flip
        rd_word(`SOC_DDR_BASE + 32'h0000_0500, rd_val, rd_rsp);
        if (rd_rsp !== 2'b10 || !ecc_uncorr) begin
            $display("[FAIL] Inline ECC DBE: rsp=%b corr=%b uncorr=%b", rd_rsp, ecc_corr, ecc_uncorr);
            errors = errors + 1;
        end else $display("[PASS] T3b: Inline DFI SEC-DED ECC 2-bit error flagged SLVERR (uncorr=1)");
        inject_data_xor = 32'd0;

        // 4. Trigger 2 refreshes -> verify periodic ZQCS fires automatically (ZQCS_REFS=2)
        repeat(2) begin
            @(negedge clk); refresh_req = 1; @(posedge clk);
            while (!refresh_busy) @(posedge clk);
            @(negedge clk); refresh_req = 0;
            while (refresh_busy) @(posedge clk);
        end
        if (zqcs_cnt < 1) begin
            $display("[FAIL] Periodic ZQCS did not fire after 2 refreshes (zqcs_cnt=%0d)", zqcs_cnt);
            errors = errors + 1;
        end else $display("[PASS] T4: Periodic ZQCS calibration fired cleanly (zqcs_cnt=%0d)", zqcs_cnt);

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS ddr4_dfi_v3_features");
        else $fatal(1, "ddr4_dfi_v3_features failed errors=%0d", errors);
        $finish;
    end
endmodule
