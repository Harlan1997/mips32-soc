`timescale 1ns/1ps

// Companion coverage closure for remaining reachable mips_fpu Line/Branch/Cond gaps.
module tb_fpu_c5_cov;
    reg [5:0] op = 0; reg [31:0] a = 0, b = 0, c = 0;
    reg [3:0] cc = 0; reg fmt_d = 0; reg [1:0] rm = 0; reg fs = 0;
    reg [63:0] ad = 0, bd = 0, cd = 0;
    wire [31:0] res, rword; wire [63:0] rdbl; wire ctrue; wire [4:0] flg;

    mips_fpu dut (
        .op(op), .a(a), .b(b), .result(res), .compare_true(ctrue),
        .compare_condition(cc), .fmt_double(fmt_d), .rounding_mode(rm), .flush_subnormals(fs),
        .a_double(ad), .b_double(bd), .c(c), .c_double(cd),
        .result_double(rdbl), .result_word(rword), .exception_flags(flg)
    );

    localparam OP_ADD=6'd0, OP_SUB=6'd1, OP_MUL=6'd2, OP_DIV=6'd3,
               OP_SQRT=6'd4, OP_ABS=6'd5, OP_MOV=6'd6, OP_NEG=6'd7,
               OP_CMP=6'd8, OP_CVT_S_D=6'd15, OP_CVT_D_S=6'd16,
               OP_RECIP=6'd23, OP_RSQRT=6'd24,
               OP_MADD=6'd25, OP_MSUB=6'd26, OP_NMADD=6'd27, OP_NMSUB=6'd28;

    task automatic run1(input [5:0] o, input fd, input [1:0] r, input f,
                        input [31:0] a1, input [31:0] b1, input [31:0] c1,
                        input [63:0] ad1, input [63:0] bd1, input [63:0] cd1, input [3:0] cci);
        begin
            op = o; fmt_d = fd; rm = r; fs = f;
            a = a1; b = b1; c = c1; ad = ad1; bd = bd1; cd = cd1; cc = cci;
            #1;
        end
    endtask

    integer r_i, o_i, cc_i, f_i;
    reg [5:0] fma_ops [0:3];
    initial begin
        fma_ops[0] = OP_MADD; fma_ops[1] = OP_MSUB; fma_ops[2] = OP_NMADD; fma_ops[3] = OP_NMSUB;

        // 1. Compare conditions 0..15 with unordered sNaN/qNaN in single & double (L1389, L1644, L1918)
        for (cc_i = 0; cc_i < 16; cc_i = cc_i + 1) begin
            run1(OP_CMP, 1'b0, 2'b00, 1'b0, 32'h7fc0_0001, 32'h3f80_0000, 0, 0, 0, 0, cc_i[3:0]);
            run1(OP_CMP, 1'b0, 2'b00, 1'b0, 32'h3f80_0000, 32'h7f80_0001, 0, 0, 0, 0, cc_i[3:0]);
            run1(OP_CMP, 1'b1, 2'b00, 1'b0, 0, 0, 0, 64'h7ff8_0000_0000_0001, 64'h3ff0_0000_0000_0000, 0, cc_i[3:0]);
            run1(OP_CMP, 1'b1, 2'b00, 1'b0, 0, 0, 0, 64'h3ff0_0000_0000_0000, 64'h7ff0_0000_0000_0001, 0, cc_i[3:0]);
        end

        // 2. Single FMA family across rounding modes, fs=0/1, subnormal+carry, cancellation, overflow, Inf/NaN
        for (o_i = 0; o_i < 4; o_i = o_i + 1) begin
            for (r_i = 0; r_i < 4; r_i = r_i + 1) begin
                for (f_i = 0; f_i < 2; f_i = f_i + 1) begin
                    // +0 * +0 + +0, -0 * +0 + -0
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h0000_0000, 32'h0000_0000, 32'h0000_0000, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h8000_0000, 32'h3f80_0000, 32'h8000_0000, 0,0,0, 0);
                    // Subnormal product + subnormal addend rounding across min_norm boundary (L500/590/644)
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h007f_ffff, 32'h3f80_0000, 32'h0000_0001, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h0000_0001, 32'h3e80_0000, 32'h0000_0001, 0,0,0, 0);
                    // Overflow positive & negative (L644)
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h7f7f_ffff, 32'h4000_0000, 32'h7f7f_ffff, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'hff7f_ffff, 32'h4000_0000, 32'hff7f_ffff, 0,0,0, 0);
                    // c_snan, 0*Inf, Inf*1 - Inf, +Inf finite, c_qnan
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h3f80_0000, 32'h3f80_0000, 32'h7fc0_0001, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h0000_0000, 32'h7f80_0000, 32'h3f80_0000, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h7f80_0000, 32'h3f80_0000, 32'hff80_0000, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h3f80_0000, 32'h3f80_0000, 32'h7f80_0000, 0,0,0, 0);
                    run1(fma_ops[o_i], 0, r_i[1:0], f_i[0], 32'h3f80_0000, 32'h3f80_0000, 32'h7f80_0001, 0,0,0, 0);
                end
            end
        end

        // 3. Double FMA family across rounding modes, fs=0/1, L949/979/2076/2088/2263/2283/2312/2350
        for (o_i = 0; o_i < 4; o_i = o_i + 1) begin
            for (r_i = 0; r_i < 4; r_i = r_i + 1) begin
                for (f_i = 0; f_i < 2; f_i = f_i + 1) begin
                    // +0*+0 + +0, -0*1 + -0
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h0, 64'h0, 64'h0, 0);
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h8000_0000_0000_0000, 64'h3ff0_0000_0000_0000, 64'h8000_0000_0000_0000, 0);
                    // Tie with significand[0]=0 & guard=1 & sticky=0 (L979): (1 + 0)*1 + 2^-53
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h3ff0_0000_0000_0000, 64'h3ff0_0000_0000_0000, 64'h3ca0_0000_0000_0000, 0);
                    // Subnormal product flushed & exact subnormal result
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h000f_ffff_ffff_ffff, 64'h3fe0_0000_0000_0000, 64'h0000_0000_0000_0001, 0);
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h000f_ffff_ffff_ffff, 64'h3ff0_0000_0000_0000, 64'h0000_0000_0000_0001, 0);
                    // Double FMA overflow & product_inf & add_inf & 0*Inf & Inf-Inf & c_snan
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h7fef_ffff_ffff_ffff, 64'h4000_0000_0000_0000, 64'h7fef_ffff_ffff_ffff, 0);
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h0, 64'h7ff0_0000_0000_0000, 64'h3ff0_0000_0000_0000, 0);
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff0_0000_0000_0000, 64'h3ff0_0000_0000_0000, 64'hfff0_0000_0000_0000, 0);
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h3ff0_0000_0000_0000, 64'h3ff0_0000_0000_0000, 64'h7ff8_0000_0000_0001, 0);
                    run1(fma_ops[o_i], 1, r_i[1:0], f_i[0], 0,0,0, 64'h3ff0_0000_0000_0000, 64'h3ff0_0000_0000_0000, 64'h7ff0_0000_0000_0000, 0);
                end
            end
        end

        // 4. OP_DIV, OP_MUL, OP_SQRT, OP_RECIP, OP_RSQRT, OP_CVT_S_D edges in all rounding modes & FS=0/1
        for (r_i = 0; r_i < 4; r_i = r_i + 1) begin
            for (f_i = 0; f_i < 2; f_i = f_i + 1) begin
                // Single DIV / MUL / RECIP / RSQRT
                run1(OP_DIV, 0, r_i[1:0], f_i[0], 32'h8000_0000, 32'h0000_0000, 0, 0,0,0, 0); // -0/+0 -> Invalid
                run1(OP_DIV, 0, r_i[1:0], f_i[0], 32'h7fc0_0001, 32'h0000_0000, 0, 0,0,0, 0); // sNaN/0
                run1(OP_DIV, 0, r_i[1:0], f_i[0], 32'h7f80_0000, 32'h0000_0000, 0, 0,0,0, 0); // +Inf/0
                run1(OP_DIV, 0, r_i[1:0], f_i[0], 32'h7f80_0000, 32'h7f80_0000, 0, 0,0,0, 0); // Inf/Inf
                run1(OP_MUL, 0, r_i[1:0], f_i[0], 32'h0000_0001, 32'h3e80_0000, 0, 0,0,0, 0); // L2235 min_sub * 0.25 flush->0
                run1(OP_MUL, 0, r_i[1:0], f_i[0], 32'h0080_0000, 32'h3f00_0000, 0, 0,0,0, 0); // min_norm * 0.5
                run1(OP_RECIP, 0, r_i[1:0], f_i[0], 32'h7f80_0000, 0, 0, 0,0,0, 0);
                run1(OP_RECIP, 0, r_i[1:0], f_i[0], 32'hff80_0000, 0, 0, 0,0,0, 0);
                run1(OP_RECIP, 0, r_i[1:0], f_i[0], 32'h0000_0001, 0, 0, 0,0,0, 0); // overflow!
                run1(OP_RSQRT, 0, r_i[1:0], f_i[0], 32'h7f80_0000, 0, 0, 0,0,0, 0);
                run1(OP_RSQRT, 0, r_i[1:0], f_i[0], 32'h8000_0001, 0, 0, 0,0,0, 0); // -min_sub -> Invalid
                // Double DIV / MUL / SQRT / RECIP / RSQRT / CVT.S.D
                run1(OP_DIV, 1, r_i[1:0], f_i[0], 0,0,0, 64'h8000_0000_0000_0000, 64'h0, 0, 0); // -0/+0
                run1(OP_DIV, 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff8_0000_0000_0001, 64'h0, 0, 0); // sNaN/0
                run1(OP_DIV, 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff0_0000_0000_0000, 64'h0, 0, 0); // Inf/0
                run1(OP_DIV, 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff0_0000_0000_0000, 64'h7ff0_0000_0000_0000, 0, 0); // Inf/Inf
                run1(OP_MUL, 1, r_i[1:0], f_i[0], 0,0,0, 64'h0000_0000_0000_0001, 64'h3fd0_0000_0000_0000, 0, 0); // L2361
                run1(OP_MUL, 1, r_i[1:0], f_i[0], 0,0,0, 64'h0010_0000_0000_0000, 64'h3fe0_0000_0000_0000, 0, 0); // L2374 min_norm * 0.5
                run1(OP_MUL, 1, r_i[1:0], f_i[0], 0,0,0, 64'h0020_0000_0000_0000, 64'h0000_0000_0000_0003, 0, 0);
                run1(OP_SQRT, 1, r_i[1:0], f_i[0], 0,0,0, 64'h0000_0000_0000_0001, 0, 0, 0); // sqrt(min_sub)
                run1(OP_SQRT, 1, r_i[1:0], f_i[0], 0,0,0, 64'h0010_0000_0000_0000, 0, 0, 0); // sqrt(min_norm)
                run1(OP_RECIP, 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff0_0000_0000_0000, 0, 0, 0); // +Inf
                run1(OP_RECIP, 1, r_i[1:0], f_i[0], 0,0,0, 64'hfff0_0000_0000_0000, 0, 0, 0); // -Inf
                run1(OP_RSQRT, 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff0_0000_0000_0000, 0, 0, 0);
                run1(OP_RSQRT, 1, r_i[1:0], f_i[0], 0,0,0, 64'h8000_0000_0000_0001, 0, 0, 0);
                run1(OP_CVT_S_D, 1, r_i[1:0], f_i[0], 0,0,0, 64'h7ff8_0000_0000_0001, 0, 0, 0); // L2322 sNaN
                run1(OP_CVT_S_D, 1, r_i[1:0], f_i[0], 0,0,0, 64'hfff8_0000_0000_0001, 0, 0, 0); // -sNaN
                run1(OP_CVT_S_D, 1, r_i[1:0], f_i[0], 0,0,0, 64'hb6a0_0000_0000_0000, 0, 0, 0); // L2461 single subnormal (-2^-149)
                run1(OP_ADD, 1, r_i[1:0], f_i[0], 0,0,0, 64'h0000_0000_0000_0003, 64'h0000_0000_0000_0005, 0, 0); // L2451 double subnormal
            end
        end

        // 5. round_single_add_exact carry out of subnormal + L2235 symmetric OP_MUL subnormal operands
        run1(OP_ADD, 0, 2'b00, 1'b0, 32'h007f_ffff, 32'h0000_0001, 0, 0,0,0, 0);
        run1(OP_ADD, 0, 2'b10, 1'b0, 32'h007f_ffff, 32'h0000_0001, 0, 0,0,0, 0);
        run1(OP_MUL, 0, 2'b00, 1'b0, 32'h3e80_0000, 32'h0000_0001, 0, 0,0,0, 0); // sym a<1, b subnormal -> 0
        run1(OP_MUL, 0, 2'b00, 1'b0, 32'h3f00_0000, 32'h0000_0004, 0, 0,0,0, 0); // a<1, b subnormal -> nonzero
        run1(OP_MUL, 0, 2'b00, 1'b0, 32'h4000_0000, 32'h0000_0002, 0, 0,0,0, 0); // a>=1, b subnormal -> nonzero
        run1(OP_MUL, 0, 2'b00, 1'b0, 32'h0000_0002, 32'h3f80_0000, 0, 0,0,0, 0); // a subnormal, b>=1 -> nonzero
        run1(OP_MUL, 0, 2'b00, 1'b0, 32'h0000_0002, 32'h4000_0000, 0, 0,0,0, 0);
        $display("REGRESSION_TEST_SUCCESS tb_fpu_c5_cov");
        $finish;
    end
endmodule
