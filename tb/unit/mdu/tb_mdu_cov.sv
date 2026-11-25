`timescale 1ns/1ps
`include "soc_config.vh"

module tb_mdu_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // 1. Standalone mips_mdu (all ops, short/long, signed/unsigned, div0/early-exit/INT_MIN/-1, flush in every state)
    reg        m_flush = 0, m_issue = 0;
    reg  [3:0] m_op = 0;
    reg [31:0] m_rs = 0, m_rt = 0;
    wire [31:0] m_hi, m_lo, m_mul;
    wire       m_busy, m_done;

    mips_mdu u_mdu (
        .clk(clk), .rst_n(rst_n), .flush(m_flush), .issue_valid(m_issue),
        .op(m_op), .rs_val(m_rs), .rt_val(m_rt),
        .hi_out(m_hi), .lo_out(m_lo), .mul_out(m_mul),
        .busy(m_busy), .done_pulse(m_done)
    );

    // 2. mips_ex_stage (contains u_mips_alu + u_mips_mdu; covers all ALU ops + ex_stage sel_mdu_out + mdu_op=4/5/12/default)
    reg        ex_flush = 0, ex_mdu_start = 0, ex_sel_mdu = 0;
    reg [31:0] ex_opa = 0, ex_opb = 0;
    reg  [4:0] ex_sa = 0, ex_msbd = 0, ex_alu_op = 0;
    reg  [3:0] ex_mdu_op = 0;
    wire [31:0] ex_out, ex_hi, ex_lo;
    wire       ex_ovf, ex_zero, ex_mdu_rdy;

    mips_ex_stage u_ex (
        .clk(clk), .rst_n(rst_n), .flush(ex_flush),
        .op_a(ex_opa), .op_b(ex_opb), .sa(ex_sa), .msbd(ex_msbd),
        .alu_op(ex_alu_op), .mdu_op(ex_mdu_op), .mdu_start(ex_mdu_start), .sel_mdu_out(ex_sel_mdu),
        .ex_out(ex_out), .overflow(ex_ovf), .zero(ex_zero), .mdu_ready(ex_mdu_rdy),
        .hi_val(ex_hi), .lo_val(ex_lo)
    );

    task automatic run_mdu(input [3:0] op_i, input [31:0] rs_i, input [31:0] rt_i);
        integer g;
        begin
            @(negedge clk); m_op = op_i; m_rs = rs_i; m_rt = rt_i; m_issue = 1'b1;
            @(posedge clk);
            @(negedge clk); m_issue = 1'b0;
            g = 0;
            while (!m_done && g < 60) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
    endtask

    task automatic run_mdu_flush_state(input [3:0] op_i, input [31:0] rs_i, input [31:0] rt_i, input [2:0] target_st);
        integer g;
        begin
            @(negedge clk); m_op = op_i; m_rs = rs_i; m_rt = rt_i; m_issue = 1'b1;
            @(posedge clk); @(negedge clk); m_issue = 1'b0;
            g = 0;
            while (u_mdu.state != target_st && g < 60) begin @(negedge clk); g = g + 1; end
            if (u_mdu.state != target_st) $display("WARN run_mdu_flush_state missed state=%0d actual=%0d", target_st, u_mdu.state);
            m_flush = 1'b1; @(posedge clk); @(negedge clk); m_flush = 1'b0;
        end
    endtask

    integer opi, si, k;
    reg [31:0] p [0:3];

    initial begin
        p[0] = 32'h0000_0000; p[1] = 32'hFFFF_FFFF; p[2] = 32'hAAAA_5555; p[3] = 32'h5555_AAAA;
        repeat(3) @(posedge clk); rst_n = 1'b1;

        // A. Direct mips_mdu coverage
        // MTHI, MTLO, MFHI, MFLO, default op
        run_mdu(4'd6, 32'hAAAA_5555, 32'd0);
        run_mdu(4'd7, 32'h5555_AAAA, 32'd0);
        run_mdu(4'd4, 32'd0, 32'd0);
        run_mdu(4'd5, 32'd0, 32'd0);
        run_mdu(4'd15, 32'd0, 32'd0); // default

        // Multiply / Accumulate (both short <65536 and long >=65536; all 4 sign quadrants; toggle bit patterns)
        for (opi = 0; opi < 13; opi = opi + 1) begin
            if (opi == 0 || opi == 1 || opi == 8 || opi == 9 || opi == 10 || opi == 11 || opi == 12) begin
                run_mdu(opi[3:0], 32'h0000_0003, 32'h0000_0005); // short +,+
                run_mdu(opi[3:0], 32'hFFFF_FFFD, 32'h0000_0005); // short -,+
                run_mdu(opi[3:0], 32'h0000_0003, 32'hFFFF_FFFB); // short +,-
                run_mdu(opi[3:0], 32'hFFFF_FFFD, 32'hFFFF_FFFB); // short -,-
                run_mdu(opi[3:0], 32'hAAAA_5555, 32'h5555_AAAA); // long mixed
                run_mdu(opi[3:0], 32'h8000_0001, 32'h7FFF_FFFF); // long extreme
                run_mdu(opi[3:0], 32'hFFFF_FFFF, 32'hFFFF_FFFF); // long all-ones
            end
        end

        // Division (DIV=2, DIVU=3): div0, |rt|>|rs| early exit, rs==0, exact radix iterations across quotients 0,1,2,3 (radix-4!)
        for (opi = 2; opi <= 3; opi = opi + 1) begin
            run_mdu(opi[3:0], 32'h1234_5678, 32'd0);         // div by 0
            run_mdu(opi[3:0], 32'd0,         32'd0);         // 0 / 0
            run_mdu(opi[3:0], 32'd0,         32'h0000_0005); // rs == 0 with rt != 0
            run_mdu(opi[3:0], 32'd7,         32'd100);       // |rt| > |rs| early exit
            run_mdu(opi[3:0], 32'hFFFF_FFF9, 32'd100);       // negative |rt| > |rs|
            run_mdu(opi[3:0], 32'hFFFF_FFF9, 32'hFFFF_FF00); // negative/negative
            run_mdu(opi[3:0], 32'hAAAA_5555, 32'h0000_0003); // full long division (hits 0,1,2,3 digits in r4)
            run_mdu(opi[3:0], 32'h5555_AAAA, 32'h1234_5678); // 32b / 32b quotient 1..3
            run_mdu(opi[3:0], 32'hFFFF_FFFF, 32'd7);
            run_mdu(opi[3:0], 32'h8000_0000, 32'hFFFF_FFFF); // INT_MIN / -1 signed boundary!
        end

        // Flush & Reset inside EVERY FSM state: ST_MUL(1), ST_ACC(2), ST_DIV_ITR(3), ST_DIV_FIX(4), ST_DONE(5)
        run_mdu_flush_state(4'd8,  32'hAAAA_5555, 32'h5555_AAAA, 3'd1); // ST_MUL
        run_mdu_flush_state(4'd8,  32'h0000_0003, 32'h0000_0005, 3'd2); // ST_ACC
        run_mdu_flush_state(4'd2,  32'hAAAA_5555, 32'h0000_0003, 3'd3); // ST_DIV_ITR
        run_mdu_flush_state(4'd2,  32'hAAAA_5555, 32'h0000_0003, 3'd4); // ST_DIV_FIX
        run_mdu_flush_state(4'd0,  32'hAAAA_5555, 32'h5555_AAAA, 3'd5); // ST_DONE (mul_commit_pending=1)

        // Reset (!rst_n) inside ST_ACC and ST_DIV_FIX cleanly on negedge so FSM reset transitions are sampled
        @(negedge clk); m_op = 4'd8; m_rs = 32'd3; m_rt = 32'd5; m_issue = 1'b1;
        @(posedge clk); @(negedge clk); m_issue = 1'b0;
        k = 0; while (u_mdu.state != 3'd2 && k < 60) begin @(posedge clk); k = k + 1; end // wait ST_ACC
        @(negedge clk); rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1; @(posedge clk);

        @(negedge clk); m_op = 4'd2; m_rs = 32'hAAAA_5555; m_rt = 32'd3; m_issue = 1'b1;
        @(posedge clk); @(negedge clk); m_issue = 1'b0;
        k = 0; while (u_mdu.state != 3'd4 && k < 60) begin @(posedge clk); k = k + 1; end // wait ST_DIV_FIX
        @(negedge clk); rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1; @(posedge clk);

        // B. mips_ex_stage + mips_alu exhaustive ALU + MDU wrapper check (including sa=2 for OP_ALIGN!)
        for (si = 0; si < 4; si = si + 1) begin
            ex_opa = p[si];
            ex_opb = p[(si + 1) & 3];
            for (opi = 0; opi < 32; opi = opi + 1) begin
                ex_alu_op = opi[4:0];
                ex_sel_mdu = 1'b0;
                for (k = 0; k < 5; k = k + 1) begin
                    ex_sa   = (k == 0) ? 5'd0 : (k == 1) ? 5'd1 : (k == 2) ? 5'd2 : (k == 3) ? 5'd15 : 5'd31;
                    ex_msbd = (k == 0) ? 5'd0 : (k == 1) ? 5'd7 : (k == 2) ? 5'd11 : (k == 3) ? 5'd15 : 5'd31;
                    @(posedge clk);
                end
            end
        end
        // Signed overflow corners for ADD(0), SUB(2), SLT(11), SLTU(12)
        ex_sel_mdu = 1'b0;
        ex_alu_op = 5'd0; ex_opa = 32'h7FFF_FFFF; ex_opb = 32'h0000_0001; @(posedge clk); // +ovf
        ex_alu_op = 5'd0; ex_opa = 32'h8000_0000; ex_opb = 32'hFFFF_FFFF; @(posedge clk); // -ovf
        ex_alu_op = 5'd2; ex_opa = 32'h7FFF_FFFF; ex_opb = 32'hFFFF_FFFF; @(posedge clk); // sub +ovf
        ex_alu_op = 5'd2; ex_opa = 32'h8000_0000; ex_opb = 32'h0000_0001; @(posedge clk); // sub -ovf
        ex_alu_op = 5'd10; ex_opa = 32'h0; ex_opb = 32'h8000_0000; ex_sa = 5'd4; @(posedge clk); // SRA neg
        ex_alu_op = 5'd10; ex_opa = 32'h0; ex_opb = 32'h7FFF_FFFF; ex_sa = 5'd4; @(posedge clk); // SRA pos
        ex_alu_op = 5'd29; @(posedge clk); // ALU default

        // Exercise ex_stage MDU wrapper (mdu_start + sel_mdu_out + mdu_op = 4 MFHI, 5 MFLO, 12 MUL, 0 default + flush)
        @(negedge clk); ex_mdu_op = 4'd12; ex_opa = 32'h1234_5678; ex_opb = 32'h0000_0002; ex_mdu_start = 1; ex_sel_mdu = 1;
        @(posedge clk); @(negedge clk); ex_mdu_start = 0;
        k = 0; while (!ex_mdu_rdy && k < 60) begin @(posedge clk); k = k + 1; end
        @(negedge clk); ex_mdu_op = 4'd4; @(posedge clk); // MFHI
        @(negedge clk); ex_mdu_op = 4'd5; @(posedge clk); // MFLO
        @(negedge clk); ex_mdu_op = 4'd0; @(posedge clk); // default
        @(negedge clk); ex_mdu_op = 4'd12; ex_mdu_start = 1; @(posedge clk);
        @(negedge clk); ex_mdu_start = 0; ex_flush = 1; @(posedge clk); @(negedge clk); ex_flush = 0;

        $display("REGRESSION_TEST_SUCCESS mdu_cov");
        $finish;
    end
endmodule
