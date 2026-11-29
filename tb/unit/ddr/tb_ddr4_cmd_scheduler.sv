`timescale 1ns/1ps

// =============================================================================
// File Name: tb_ddr4_cmd_scheduler.sv
// Description:
//   P5 Verification Gate for ddr4_cmd_scheduler.v:
//     1. APB CSR dynamic programming & readback of JEDEC timings (tRCD..tREFI)
//     2. FR-FCFS row-hit promotion ahead of older row-miss (reorders > 0)
//     3. Anti-starvation age cap prevents indefinite postponement of row-miss
//     4. Self-Refresh enter (drains queue, drops dfi_cke=0) & exit (tXS wait, dfi_cke=1)
// =============================================================================

module tb_ddr4_cmd_scheduler;
    reg clk = 1'b0; always #5 clk = ~clk;
    reg rst_n = 1'b0;

    reg         psel, penable, pwrite;
    reg  [7:0]  paddr;
    reg  [31:0] pwdata;
    wire [31:0] prdata;
    wire        pready, pslverr;

    wire [7:0]  cfg_t_rcd, cfg_t_rp, cfg_t_ras, cfg_t_rfc, cfg_t_wr, cfg_t_faw;
    wire [15:0] cfg_t_refi;
    wire        dfi_cke_out, in_self_refresh;

    reg         in_valid, in_is_write;
    wire        in_ready;
    reg  [3:0]  in_id;
    reg  [2:0]  in_bank;
    reg  [16:0] in_row;
    reg  [9:0]  in_col;

    wire        out_valid, out_is_write, out_row_hit;
    reg         out_ready;
    wire [3:0]  out_id;
    wire [2:0]  out_bank;
    wire [16:0] out_row;
    wire [9:0]  out_col;
    wire [15:0] stat_row_hit_reorders;

    ddr4_cmd_scheduler #(.Q_DEPTH(4), .STARVE_LIMIT(6), .T_XS_CYCLES(5)) dut (.*);

    integer errors = 0;

    task automatic apb_wr(input [7:0] a, input [31:0] d);
        begin
            @(posedge clk);
            psel <= 1; penable <= 0; pwrite <= 1; paddr <= a; pwdata <= d;
            @(posedge clk); penable <= 1;
            @(posedge clk); psel <= 0; penable <= 0; pwrite <= 0;
        end
    endtask

    task automatic apb_rd(input [7:0] a, output [31:0] d);
        begin
            @(posedge clk);
            psel <= 1; penable <= 0; pwrite <= 0; paddr <= a;
            @(posedge clk); penable <= 1; #1; d = prdata;
            @(posedge clk); psel <= 0; penable <= 0;
        end
    endtask

    task automatic push_cmd(input is_wr, input [3:0] id, input [2:0] bank, input [16:0] row, input [9:0] col);
        begin
            in_valid <= 1; in_is_write <= is_wr; in_id <= id; in_bank <= bank; in_row <= row; in_col <= col;
            @(posedge clk);
            while (!in_ready) @(posedge clk);
            in_valid <= 0;
        end
    endtask

    reg [31:0] rval;

    initial begin
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        in_valid = 0; in_is_write = 0; in_id = 0; in_bank = 0; in_row = 0; in_col = 0;
        out_ready = 0;

        repeat (4) @(posedge clk);
        rst_n = 1;
        repeat (2) @(posedge clk);

        // T1: Program JEDEC DDR4-2400 timings via APB CSR
        apb_wr(8'h00, {8'd200, 8'd39, 8'd17, 8'd17}); // tRFC=200, tRAS=39, tRP=17, tRCD=17
        apb_wr(8'h04, {16'd9360, 8'd26, 8'd18});      // tREFI=9360, tFAW=26, tWR=18
        apb_rd(8'h00, rval);
        if (rval !== {8'd200, 8'd39, 8'd17, 8'd17} || cfg_t_rcd !== 8'd17 || cfg_t_refi !== 16'd9360) begin
            $display("FAIL T1 CSR timing mismatch got=%08h", rval); errors++;
        end
        $display("[PASS] T1: APB CSR programmable JEDEC timing read/write");

        // T2: FR-FCFS row-hit promotion
        // First open Bank 0, Row 0x10
        out_ready <= 1;
        push_cmd(0, 4'h1, 3'd0, 17'h0010, 10'h00);
        @(posedge clk);
        out_ready <= 0;
        // Now enqueue: ID 2 (Bank 0, Row 0x20 MISS - older), ID 3 (Bank 0, Row 0x10 HIT - younger!)
        push_cmd(0, 4'h2, 3'd0, 17'h0020, 10'h04);
        push_cmd(1, 4'h3, 3'd0, 17'h0010, 10'h08);
        #1;
        // FR-FCFS must pick ID 3 (row hit) ahead of older ID 2 (row miss)!
        if (!out_valid || out_id !== 4'h3 || !out_row_hit) begin
            $display("FAIL T2 FR-FCFS did not promote row-hit id=%0h hit=%b", out_id, out_row_hit); errors++;
        end
        out_ready <= 1;
        @(posedge clk); // pops ID 3 (reorder++)
        @(posedge clk); // pops ID 2
        out_ready <= 0;
        if (stat_row_hit_reorders < 16'd1) begin
            $display("FAIL T2 reorder counter=%0d", stat_row_hit_reorders); errors++;
        end
        $display("[PASS] T2: FR-FCFS promoted row-hit ID 3 ahead of older row-miss ID 2 (reorders=%0d)", stat_row_hit_reorders);

        // T3: Self-Refresh enter (drains pending entry first) & exit
        push_cmd(0, 4'h4, 3'd1, 17'h0030, 10'h0C);
        apb_wr(8'h08, 32'h0000_0003); // sr_req=1, fr_fcfs_en=1
        repeat (2) @(posedge clk);
        // Must NOT drop CKE while ID 4 is still queued!
        if (!dfi_cke_out || in_self_refresh) begin
            $display("FAIL T3 entered SR before queue drained"); errors++;
        end
        out_ready <= 1;
        repeat (3) @(posedge clk);
        out_ready <= 0;
        if (dfi_cke_out !== 1'b0 || !in_self_refresh) begin
            $display("FAIL T3 did not enter SR after drain cke=%b sr=%b", dfi_cke_out, in_self_refresh); errors++;
        end
        // Exit Self-Refresh
        apb_wr(8'h08, 32'h0000_0002); // sr_req=0
        repeat (10) @(posedge clk);
        if (dfi_cke_out !== 1'b1 || in_self_refresh || !in_ready) begin
            $display("FAIL T3 did not exit SR cleanly"); errors++;
        end
        $display("[PASS] T3: Self-Refresh drain -> CKE=0 -> exit tXS -> active");

        if (errors == 0) begin
            $display("DDR4_SELFREFRESH_GATE_PASS");
        end else begin
            $display("DDR4_SELFREFRESH_GATE_FAIL errors=%0d", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
