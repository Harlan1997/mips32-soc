`timescale 1ns/1ps

// =============================================================================
// tb_dft_occ_mbist.sv
// Verifies:
//   1. dft_occ_ctrl: functional clock pass, scan shift clock pass, and exact
//      2-pulse at-speed launch/capture window.
//   2. mbist_march_ctrl + sram_sp_be_wrapper:
//      - Clean March C- pass on healthy SRAM (mbist_done=1, mbist_fail=0)
//      - Stuck-at fault injection detection (mbist_fail=1, exact fail_addr)
// =============================================================================

module tb_dft_occ_mbist;
    reg func_clk, scan_clk, rst_n;
    integer err_cnt;

    initial func_clk = 1'b0;
    always #5 func_clk = ~func_clk;   // 100 MHz
    initial scan_clk = 1'b0;
    always #20 scan_clk = ~scan_clk;  // 25 MHz

    // ---- DUT 1: dft_occ_ctrl ----
    reg        scan_mode, scan_en;
    wire       occ_clk;
    integer    occ_edges;

    dft_occ_ctrl u_occ (
        .func_clk       (func_clk),
        .scan_clk       (scan_clk),
        .rst_n          (rst_n),
        .scan_mode      (scan_mode),
        .scan_en        (scan_en),
        .capture_pulses (2'd2),
        .clk_out        (occ_clk)
    );

    always @(posedge occ_clk) occ_edges = occ_edges + 1;

    // ---- DUT 2: mbist_march_ctrl + sram_sp_be_wrapper ----
    reg         mbist_start, inject_fault;
    wire        mbist_done, mbist_fail, mbist_en, mbist_cen, mbist_wen;
    wire [3:0]  mbist_wstrb;
    wire [5:0]  mbist_addr, fail_addr;
    wire [31:0] mbist_wdata, sram_mbist_rdata;
    wire [31:0] eff_mbist_rdata = (inject_fault && (mbist_addr == 6'd37)) ?
                                  (sram_mbist_rdata ^ 32'h0001_0000) : sram_mbist_rdata;

    mbist_march_ctrl #(.DEPTH(64), .ADDR_W(6), .DATA_W(32)) u_mbist (
        .clk(func_clk), .rst_n(rst_n), .mbist_start(mbist_start),
        .mbist_done(mbist_done), .mbist_fail(mbist_fail), .fail_addr(fail_addr),
        .mbist_en(mbist_en), .mbist_cen(mbist_cen), .mbist_wen(mbist_wen),
        .mbist_wstrb(mbist_wstrb), .mbist_addr(mbist_addr),
        .mbist_wdata(mbist_wdata), .mbist_rdata(eff_mbist_rdata)
    );

    sram_sp_be_wrapper #(.DEPTH(64), .ADDR_W(6), .DATA_W(32), .ALLOW_FW_LOAD(1'b0)) u_sram (
        .clk(func_clk), .cen(1'b1), .wen(1'b1), .wstrb(4'h0), .addr(6'd0), .wdata(32'd0), .rdata(),
        .mbist_en(mbist_en), .mbist_cen(mbist_cen), .mbist_wen(mbist_wen),
        .mbist_wstrb(mbist_wstrb), .mbist_addr(mbist_addr), .mbist_wdata(mbist_wdata),
        .mbist_rdata(sram_mbist_rdata), .ema(3'b010), .emaw(2'b01), .ret1n(1'b1)
    );

    initial begin
        err_cnt = 0; occ_edges = 0;
        rst_n = 1'b0; scan_mode = 1'b0; scan_en = 1'b0;
        mbist_start = 1'b0; inject_fault = 1'b0;
        repeat (4) @(posedge func_clk);
        rst_n = 1'b1;

        // Test 1: OCC Functional & At-Speed 2-Pulse Capture
        $display("[TEST 1] OCC functional clock & 2-pulse at-speed capture...");
        occ_edges = 0;
        repeat (5) @(posedge func_clk);
        if (occ_edges < 4) begin $display("FAIL: OCC func_clk inactive edges=%0d", occ_edges); err_cnt=err_cnt+1; end

        // Enter scan shift then drop scan_en for at-speed capture
        @(negedge scan_clk); scan_mode = 1'b1; scan_en = 1'b1;
        repeat (3) @(posedge scan_clk);
        @(negedge scan_clk); scan_en = 1'b0; occ_edges = 0;
        repeat (10) @(posedge func_clk);
        if (occ_edges !== 2) begin
            $display("FAIL: OCC at-speed capture expected 2 pulses, got %0d", occ_edges);
            err_cnt = err_cnt + 1;
        end
        scan_mode = 1'b0;

        // Test 2: MBIST March C- on healthy SRAM -> PASS
        $display("[TEST 2] MBIST March C- on healthy 64x32b 1RW SRAM...");
        @(negedge func_clk); mbist_start = 1'b1;
        while (!mbist_done) @(posedge func_clk);
        if (mbist_fail) begin
            $display("FAIL: MBIST reported false failure at addr=%0d", fail_addr);
            err_cnt = err_cnt + 1;
        end
        @(negedge func_clk); mbist_start = 1'b0;
        repeat (2) @(posedge func_clk);

        // Test 3: MBIST March C- with stuck-at fault at addr 37 -> FAIL detected
        $display("[TEST 3] MBIST March C- fault detection at addr=37...");
        inject_fault = 1'b1;
        @(negedge func_clk); mbist_start = 1'b1;
        while (!mbist_done) @(posedge func_clk);
        if (!mbist_fail || (fail_addr !== 6'd37)) begin
            $display("FAIL: MBIST missed fault fail=%b addr=%0d (exp 37)", mbist_fail, fail_addr);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("================================================================");
            $display("PASS: tb_dft_occ_mbist ALL 3 TESTS PASSED (0 errors)");
            $display("================================================================");
            $finish;
        end else begin
            $display("FAIL: tb_dft_occ_mbist FAILED (%0d errors)", err_cnt);
            $fatal(1);
        end
    end
endmodule
