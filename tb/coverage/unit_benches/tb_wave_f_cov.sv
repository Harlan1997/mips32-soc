`timescale 1ns/1ps

// Wave F Targeted Coverage Closure Bench:
//   1. mips_mdu: restoring-division early-exit (divisor > dividend, +/-) -> ST_DIV_ITR -> ST_DONE,
//      flush mid-operation, divide-by-zero, INT_MIN/-1, all 13 ops & operand toggles.
//   2. sram_sp_be_wrapper: simultaneous we && re && (waddr == raddr) bypass with partial wstrb
//      and full port toggle sweep.
module tb_wave_f_cov;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. mips_mdu (restoring divide path, default SOC_MDU_RADIX4_DIV_ENABLE=0)
    // -------------------------------------------------------------------------
    reg        mdu_flush = 1'b0;
    reg        mdu_issue = 1'b0;
    reg  [3:0] mdu_op    = 4'd0;
    reg [31:0] mdu_rs    = 32'd0;
    reg [31:0] mdu_rt    = 32'd0;
    wire [31:0] mdu_hi, mdu_lo, mdu_mul;
    wire        mdu_busy, mdu_done;

    mips_mdu u_mdu (
        .clk         (clk),
        .rst_n       (rst_n),
        .flush       (mdu_flush),
        .issue_valid (mdu_issue),
        .op          (mdu_op),
        .rs_val      (mdu_rs),
        .rt_val      (mdu_rt),
        .hi_out      (mdu_hi),
        .lo_out      (mdu_lo),
        .mul_out     (mdu_mul),
        .busy        (mdu_busy),
        .done_pulse  (mdu_done)
    );

    task automatic run_mdu(input [3:0] op, input [31:0] rs, input [31:0] rt, input bit do_flush);
        integer cyc;
        begin
            @(negedge clk);
            mdu_op    = op;
            mdu_rs    = rs;
            mdu_rt    = rt;
            mdu_issue = 1'b1;
            @(negedge clk);
            mdu_issue = 1'b0;
            if (do_flush) begin
                @(negedge clk);
                mdu_flush = 1'b1;
                @(negedge clk);
                mdu_flush = 1'b0;
            end else begin
                cyc = 0;
                while (mdu_busy && cyc < 80) begin
                    @(negedge clk);
                    cyc = cyc + 1;
                end
            end
            @(negedge clk);
        end
    endtask

    // -------------------------------------------------------------------------
    // 2. sram_sp_be_wrapper (simultaneous rw bypass + partial wstrb + toggle)
    // -------------------------------------------------------------------------
    reg         sram_re    = 1'b0;
    reg  [14:0] sram_raddr = 15'd0;
    wire [31:0] sram_rdata;
    reg         sram_we    = 1'b0;
    reg   [3:0] sram_wstrb = 4'h0;
    reg  [14:0] sram_waddr = 15'd0;
    reg  [31:0] sram_wdata = 32'd0;

    sram_sp_be_wrapper #(
        .DEPTH  (32768),
        .ADDR_W (15),
        .DATA_W (32)
    ) u_sram_be (
        .clk   (clk),
        .re    (sram_re),
        .raddr (sram_raddr),
        .rdata (sram_rdata),
        .we    (sram_we),
        .wstrb (sram_wstrb),
        .waddr (sram_waddr),
        .wdata (sram_wdata)
    );

    task automatic sram_op(
        input        re,
        input [14:0] raddr,
        input        we,
        input  [3:0] wstrb,
        input [14:0] waddr,
        input [31:0] wdata
    );
        begin
            @(negedge clk);
            sram_re    = re;
            sram_raddr = raddr;
            sram_we    = we;
            sram_wstrb = wstrb;
            sram_waddr = waddr;
            sram_wdata = wdata;
            @(posedge clk);
        end
    endtask

    initial begin
        rst_n = 1'b0;
        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // --- MDU: hit ST_DIV_ITR -> ST_DONE (divisor > dividend, + and -) ---
        run_mdu(4'd2, 32'd3,          32'd10,         1'b0); // DIV  +3 / +10 -> rem=+3
        run_mdu(4'd2, -32'sd3,        32'd10,         1'b0); // DIV  -3 / +10 -> rem=-3 (result_neg_rem=1)
        run_mdu(4'd2, 32'd3,          -32'sd10,       1'b0); // DIV  +3 / -10 -> rem=+3
        run_mdu(4'd2, -32'sd3,        -32'sd10,       1'b0); // DIV  -3 / -10 -> rem=-3
        run_mdu(4'd3, 32'h0000_0005,  32'hFFFF_FFF0,  1'b0); // DIVU small / large
        run_mdu(4'd3, 32'hAAAA_5555,  32'h0000_0003,  1'b0); // DIVU full 32-cycle restoring
        run_mdu(4'd2, 32'h8000_0000,  32'hFFFF_FFFF,  1'b0); // DIV  INT_MIN / -1
        run_mdu(4'd2, 32'h1234_5678,  32'd0,          1'b0); // DIV  by zero
        run_mdu(4'd3, 32'hFFFF_FFFF,  32'd0,          1'b0); // DIVU by zero
        run_mdu(4'd2, 32'h5555_AAAA,  32'h0000_0007,  1'b1); // DIV  flushed mid-flight
        run_mdu(4'd0, 32'hFFFF_FFFF,  32'hAAAA_5555,  1'b0); // MULT
        run_mdu(4'd1, 32'h5555_AAAA,  32'hFFFF_FFFF,  1'b0); // MULTU
        run_mdu(4'd8, 32'h1234_5678,  -32'sd9,        1'b0); // MADD
        run_mdu(4'd9, 32'h8765_4321,  32'd11,         1'b0); // MADDU
        run_mdu(4'd10, -32'sd12345,   32'd678,        1'b0); // MSUB
        run_mdu(4'd11, 32'h0000_FFFF, 32'h0000_0005,  1'b0); // MSUBU
        run_mdu(4'd12, 32'hAAAA_5555, 32'h5555_AAAA,  1'b0); // MUL
        run_mdu(4'd6, 32'hFFFF_FFFF,  32'd0,          1'b0); // MTHI
        run_mdu(4'd7, 32'hFFFF_FFFF,  32'd0,          1'b0); // MTLO
        run_mdu(4'd4, 32'd0,          32'd0,          1'b0); // MFHI
        run_mdu(4'd5, 32'd0,          32'd0,          1'b0); // MFLO

        // --- sram_sp_be_wrapper: full port toggle + rw same-addr partial bypass ---
        sram_op(1'b0, 15'h0000, 1'b1, 4'hF, 15'h0000, 32'h0000_0000);
        sram_op(1'b0, 15'h7FFF, 1'b1, 4'hF, 15'h7FFF, 32'hFFFF_FFFF);
        sram_op(1'b1, 15'h7FFF, 1'b0, 4'h0, 15'h0000, 32'h0000_0000);
        sram_op(1'b1, 15'h0000, 1'b0, 4'h0, 15'h7FFF, 32'hFFFF_FFFF);
        // Simultaneous we && re && (waddr == raddr) with partial wstrb
        sram_op(1'b1, 15'h2AAA, 1'b1, 4'b1111, 15'h2AAA, 32'hAAAA_AAAA);
        sram_op(1'b1, 15'h2AAA, 1'b1, 4'b0101, 15'h2AAA, 32'h5555_5555);
        sram_op(1'b1, 15'h2AAA, 1'b1, 4'b1010, 15'h2AAA, 32'h3333_CCCC);
        sram_op(1'b1, 15'h2AAA, 1'b1, 4'b0000, 15'h2AAA, 32'hDEAD_BEEF);
        // Simultaneous we && re && (waddr != raddr)
        sram_op(1'b1, 15'h5555, 1'b1, 4'b1100, 15'h2AAA, 32'h1234_5678);
        sram_op(1'b0, 15'h0000, 1'b0, 4'b0000, 15'h0000, 32'h0000_0000);

        repeat (2) @(posedge clk);
        $display("REGRESSION_TEST_SUCCESS tb_wave_f_cov");
        $finish;
    end
endmodule
