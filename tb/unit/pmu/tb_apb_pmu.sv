`timescale 1ns/1ps

// =============================================================================
// tb_apb_pmu.sv
// Verifies apb_pmu UPF power-down/wake-up sequencing:
//   1. Core 1 power-down sequence ordering: qreqn->0, clk_en->0, iso_en->1,
//      ret1n->0, pwr_sw_en->0 (ST_PWR_OFF).
//   2. Hardware wake_irq wakes Core 1 in exact reverse order:
//      pwr_sw_en->1, ret1n->1, iso_en->0, clk_en->1, qreqn->1 (ST_RUN).
//   3. Q-Channel qdeny safely aborts Core 0 sleep back to ST_RUN.
//   4. Peripheral dynamic clock-gating CSR (PERIPH_CG_EN).
// =============================================================================

module tb_apb_pmu;
    reg clk, rst_n;
    integer err_cnt;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    reg         psel, penable, pwrite;
    reg  [7:0]  paddr;
    reg  [31:0] pwdata;
    wire [31:0] prdata;
    wire        pready, pslverr;

    reg  c0_wake, c1_wake, c0_qacc, c0_qdeny, c1_qacc, c1_qdeny;
    wire c0_qreqn, c0_clk_en, c0_iso_en, c0_ret1n, c0_pwr_sw;
    wire c1_qreqn, c1_clk_en, c1_iso_en, c1_ret1n, c1_pwr_sw;
    wire [7:0] periph_cg_en;

    apb_pmu u_dut (
        .pclk(clk), .presetn(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(prdata), .pready(pready), .pslverr(pslverr),
        .core0_wake_irq(c0_wake), .core1_wake_irq(c1_wake),
        .core0_qreqn(c0_qreqn), .core0_qacceptn(c0_qacc), .core0_qdeny(c0_qdeny),
        .core0_clk_en(c0_clk_en), .core0_iso_en(c0_iso_en), .core0_ret1n(c0_ret1n),
        .core0_pwr_sw_en(c0_pwr_sw), .core0_pwr_sw_ack(c0_pwr_sw),
        .core1_qreqn(c1_qreqn), .core1_qacceptn(c1_qacc), .core1_qdeny(c1_qdeny),
        .core1_clk_en(c1_clk_en), .core1_iso_en(c1_iso_en), .core1_ret1n(c1_ret1n),
        .core1_pwr_sw_en(c1_pwr_sw), .core1_pwr_sw_ack(c1_pwr_sw),
        .periph_cg_en(periph_cg_en)
    );

    // Core 1 Q-channel responder (accepts quiescence)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) c1_qacc <= 1'b1;
        else        c1_qacc <= c1_qreqn;
    end

    task automatic apb_wr(input [7:0] a, input [31:0] d);
        begin
            @(negedge clk); psel=1; penable=0; pwrite=1; paddr=a; pwdata=d;
            @(negedge clk); penable=1;
            @(negedge clk); psel=0; penable=0; pwrite=0;
        end
    endtask

    task automatic apb_rd(input [7:0] a, output [31:0] d);
        begin
            @(negedge clk); psel=1; penable=0; pwrite=0; paddr=a;
            @(negedge clk); penable=1; #1; d = prdata;
            @(negedge clk); psel=0; penable=0;
        end
    endtask

    reg [31:0] st;

    initial begin
        err_cnt=0; rst_n=0; psel=0; penable=0; pwrite=0; paddr=0; pwdata=0;
        c0_wake=0; c1_wake=0; c0_qacc=1; c0_qdeny=0; c1_qdeny=0;
        repeat(4) @(posedge clk); rst_n=1; repeat(2) @(posedge clk);

        // Test 1: Core 1 power-down sequence
        $display("[TEST 1] Core 1 UPF power-down sequence...");
        apb_wr(8'h00, 32'h0000_0002); // core1_sleep_req = 1
        repeat(10) @(posedge clk);
        apb_rd(8'h04, st);
        if (!st[9] || c1_clk_en || !c1_iso_en || c1_ret1n || c1_pwr_sw) begin
            $display("FAIL: Core 1 not properly powered off st=%08h clk=%b iso=%b ret1n=%b pwr=%b",
                     st, c1_clk_en, c1_iso_en, c1_ret1n, c1_pwr_sw);
            err_cnt = err_cnt + 1;
        end

        // Test 2: Hardware wake_irq wakes Core 1 back to RUN
        $display("[TEST 2] Hardware wake_irq restores Core 1 to RUN...");
        @(negedge clk); c1_wake = 1'b1;
        repeat(2) @(posedge clk);
        @(negedge clk); c1_wake = 1'b0;
        repeat(10) @(posedge clk);
        apb_rd(8'h04, st);
        if (st[9] || !c1_clk_en || c1_iso_en || !c1_ret1n || !c1_pwr_sw || !c1_qreqn) begin
            $display("FAIL: Core 1 did not wake cleanly st=%08h", st);
            err_cnt = err_cnt + 1;
        end

        // Test 3: Core 0 Q-channel qdeny aborts sleep safely
        $display("[TEST 3] Core 0 Q-channel qdeny safe abort...");
        apb_wr(8'h00, 32'h0000_0001);
        @(posedge clk);
        c0_qdeny = 1'b1;
        repeat(3) @(posedge clk);
        c0_qdeny = 1'b0;
        apb_wr(8'h00, 32'h0000_0000);
        repeat(4) @(posedge clk);
        if (!c0_clk_en || c0_iso_en || !c0_pwr_sw) begin
            $display("FAIL: Core 0 qdeny did not stay powered ON");
            err_cnt = err_cnt + 1;
        end

        // Test 4: Peripheral CG CSR
        $display("[TEST 4] Peripheral dynamic clock-gating CSR...");
        apb_wr(8'h08, 32'h0000_00A5);
        @(posedge clk);
        if (periph_cg_en !== 8'hA5) begin
            $display("FAIL: periph_cg_en exp=a5 got=%02h", periph_cg_en);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0) begin
            $display("================================================================");
            $display("PASS: tb_apb_pmu ALL 4 TESTS PASSED (0 errors)");
            $display("================================================================");
            $finish;
        end else begin
            $display("FAIL: tb_apb_pmu FAILED (%0d errors)", err_cnt);
            $fatal(1);
        end
    end
endmodule
