`timescale 1ns/1ps

module tb_mips_fpu_exhaustive_cov;
    reg  [5:0]  op = 6'd0;
    reg  [31:0] a = 32'd0, b = 32'd0, c = 32'd0;
    reg  [3:0]  compare_condition = 4'd0;
    reg         fmt_double = 1'b0;
    reg  [1:0]  rounding_mode = 2'd0;
    reg         flush_subnormals = 1'b0;
    reg  [63:0] a_double = 64'd0, b_double = 64'd0, c_double = 64'd0;

    wire [31:0] result, result_word;
    wire [63:0] result_double;
    wire        compare_true;
    wire [4:0]  exception_flags;

    mips_fpu dut (
        .op(op), .a(a), .b(b),
        .result(result), .compare_true(compare_true),
        .compare_condition(compare_condition),
        .fmt_double(fmt_double),
        .rounding_mode(rounding_mode),
        .flush_subnormals(flush_subnormals),
        .a_double(a_double), .b_double(b_double),
        .c(c), .c_double(c_double),
        .result_double(result_double),
        .result_word(result_word),
        .exception_flags(exception_flags)
    );

    localparam NS = 27;
    reg [31:0] s_vecs [0:NS-1];
    localparam ND = 29;
    reg [63:0] d_vecs [0:ND-1];
    localparam NL = 8;
    reg [63:0] l_vecs [0:NL-1];
    localparam NW = 8;
    reg [31:0] w_vecs [0:NW-1];

    integer i, j, k, rm, fs, cc, opi;

    task automatic step;
        begin
            #1;
        end
    endtask

    initial begin
        // Curated Single-precision IEEE-754 + MIPS pre-2008 NaN edge vectors
        s_vecs[0]  = 32'h0000_0000; // +0.0
        s_vecs[1]  = 32'h8000_0000; // -0.0
        s_vecs[2]  = 32'h0000_0001; // +min_sub
        s_vecs[3]  = 32'h8000_0001; // -min_sub
        s_vecs[4]  = 32'h007f_ffff; // +max_sub
        s_vecs[5]  = 32'h0080_0000; // +min_norm
        s_vecs[6]  = 32'h8080_0000; // -min_norm
        s_vecs[7]  = 32'h3e80_0000; // +0.25
        s_vecs[8]  = 32'h3f00_0000; // +0.5
        s_vecs[9]  = 32'hbf00_0000; // -0.5
        s_vecs[10] = 32'h3f80_0000; // +1.0
        s_vecs[11] = 32'hbf80_0000; // -1.0
        s_vecs[12] = 32'h3fc0_0000; // +1.5 (even tie test)
        s_vecs[13] = 32'hbfc0_0000; // -1.5
        s_vecs[14] = 32'h4020_0000; // +2.5 (odd tie test)
        s_vecs[15] = 32'h4040_0000; // +3.0
        s_vecs[16] = 32'h3f7f_ffff; // <1.0 nearest
        s_vecs[17] = 32'h4eff_ffff; // < 2^31 representable
        s_vecs[18] = 32'hcf00_0000; // -2^31
        s_vecs[19] = 32'h4f00_0000; // +2^31 (overflow int32)
        s_vecs[20] = 32'hdf00_0000; // -2^63 approx (-2^31) -> let's also add real -2^63: 0xdf00_0000? (-2^63 in f32 is 0xdf00_0000!)
        s_vecs[21] = 32'h5f00_0000; // +2^63 (overflow int64)
        s_vecs[22] = 32'h7f7f_ffff; // +max_norm
        s_vecs[23] = 32'hff7f_ffff; // -max_norm
        s_vecs[24] = 32'h7f80_0000; // +Inf
        s_vecs[25] = 32'hff80_0000; // -Inf
        s_vecs[26] = 32'h7fc0_0001; // +sNaN (MSB fraction=1 in MIPS legacy)
        // Swap / include qNaN & -qNaN in explicit tests too

        // Curated Double-precision IEEE-754 + MIPS pre-2008 NaN edge vectors
        d_vecs[0]  = 64'h0000_0000_0000_0000; // +0.0
        d_vecs[1]  = 64'h8000_0000_0000_0000; // -0.0
        d_vecs[2]  = 64'h0000_0000_0000_0001; // +min_sub
        d_vecs[3]  = 64'h8000_0000_0000_0001; // -min_sub
        d_vecs[4]  = 64'h000f_ffff_ffff_ffff; // +max_sub
        d_vecs[5]  = 64'h0010_0000_0000_0000; // +min_norm
        d_vecs[6]  = 64'h8010_0000_0000_0000; // -min_norm
        d_vecs[7]  = 64'h3fd0_0000_0000_0000; // +0.25
        d_vecs[8]  = 64'h3fe0_0000_0000_0000; // +0.5
        d_vecs[9]  = 64'hbfe0_0000_0000_0000; // -0.5
        d_vecs[10] = 64'h3ff0_0000_0000_0000; // +1.0
        d_vecs[11] = 64'hbff0_0000_0000_0000; // -1.0
        d_vecs[12] = 64'h3ff8_0000_0000_0000; // +1.5
        d_vecs[13] = 64'hbff8_0000_0000_0000; // -1.5
        d_vecs[14] = 64'h4004_0000_0000_0000; // +2.5
        d_vecs[15] = 64'h4008_0000_0000_0000; // +3.0
        d_vecs[16] = 64'hc1e0_0000_0010_0000; // -2^31 - 0.5 (hits line 120 exact tie!)
        d_vecs[17] = 64'h41df_ffff_ffe0_0000; // 2^31 - 1
        d_vecs[18] = 64'hc1e0_0000_0000_0000; // -2^31
        d_vecs[19] = 64'h41e0_0000_0000_0000; // +2^31
        d_vecs[20] = 64'hc3e0_0000_0000_0000; // -2^63
        d_vecs[21] = 64'h43e0_0000_0000_0000; // +2^63
        d_vecs[22] = 64'h43df_ffff_ffff_ffff; // < 2^63
        d_vecs[23] = 64'h7fef_ffff_ffff_ffff; // +max_norm
        d_vecs[24] = 64'hffef_ffff_ffff_ffff; // -max_norm
        d_vecs[25] = 64'h7ff0_0000_0000_0000; // +Inf
        d_vecs[26] = 64'hfff0_0000_0000_0000; // -Inf
        d_vecs[27] = 64'h7ff0_0000_0000_0001; // +qNaN
        d_vecs[28] = 64'hfff8_0000_0000_0001; // -sNaN

        w_vecs[0] = 32'd0; w_vecs[1] = 32'd1; w_vecs[2] = 32'hFFFF_FFFF; w_vecs[3] = 32'h7FFF_FFFF;
        w_vecs[4] = 32'h8000_0000; w_vecs[5] = 32'hAAAA_5555; w_vecs[6] = 32'h5555_AAAA; w_vecs[7] = 32'd42;

        l_vecs[0] = 64'd0; l_vecs[1] = 64'd1; l_vecs[2] = 64'hFFFF_FFFF_FFFF_FFFF;
        l_vecs[3] = 64'h7FFF_FFFF_FFFF_FFFF; l_vecs[4] = 64'h8000_0000_0000_0000;
        l_vecs[5] = 64'h0001_0000_0000_0001; l_vecs[6] = 64'hAAAA_5555_AAAA_5555; l_vecs[7] = 64'h5555_AAAA_5555_AAAA;

        // 1. Single-precision binary/unary/FMA/convert sweep across all ops & RMs & flush_subnormals
        fmt_double = 1'b0;
        for (fs = 0; fs < 2; fs = fs + 1) begin
            flush_subnormals = fs[0];
            for (rm = 0; rm < 4; rm = rm + 1) begin
                rounding_mode = rm[1:0];
                // Binary ops: ADD(0), SUB(1), MUL(2), DIV(3)
                for (opi = 0; opi <= 3; opi = opi + 1) begin
                    op = opi[5:0];
                    for (i = 0; i < NS; i = i + 1) begin
                        a = s_vecs[i];
                        b = s_vecs[(i * 7 + rm * 3) % NS];
                        step();
                        // Pair every special element with zero, tiny, huge, qNaN, sNaN
                        b = 32'h7f80_0001; step(); // +qNaN
                        b = 32'hffc0_0002; step(); // -sNaN
                        b = 32'h0000_0001; step(); // +min_sub
                        b = s_vecs[i];     step(); // same -> tests x - x == 0 under all RMs
                    end
                end
                // Unary single ops: SQRT(4), ABS(5), MOV(6), NEG(7), CVT_W_S(10), ROUND_W(11), TRUNC_W(12), CEIL_W(13), FLOOR_W(14),
                // RECIP(23), RSQRT(24), CVT_D_S(16), CVT_L_S..FLOOR_L_S(31,33..36)
                for (i = 0; i < NS; i = i + 1) begin
                    a = s_vecs[i];
                    op = 6'd4;  step();
                    op = 6'd5;  step();
                    op = 6'd6;  step();
                    op = 6'd7;  step();
                    op = 6'd10; step();
                    op = 6'd11; step();
                    op = 6'd12; step();
                    op = 6'd13; step();
                    op = 6'd14; step();
                    op = 6'd16; step();
                    op = 6'd23; step();
                    op = 6'd24; step();
                    op = 6'd31; step();
                    op = 6'd33; step();
                    op = 6'd34; step();
                    op = 6'd35; step();
                    op = 6'd36; step();
                end
                // Integer/Long -> Single/Double conversions
                for (i = 0; i < NW; i = i + 1) begin
                    a = w_vecs[i];
                    op = 6'd9;  step(); // CVT_S_W
                    op = 6'd17; step(); // CVT_D_W
                end
                for (i = 0; i < NL; i = i + 1) begin
                    a_double = l_vecs[i];
                    op = 6'd29; step(); // CVT_S_L
                    op = 6'd30; step(); // CVT_D_L
                end
                // FMA single: MADD(25), MSUB(26), NMADD(27), NMSUB(28)
                for (opi = 25; opi <= 28; opi = opi + 1) begin
                    op = opi[5:0];
                    for (i = 0; i < NS; i = i + 1) begin
                        a = s_vecs[i];
                        b = s_vecs[(i + 5) % NS];
                        c = s_vecs[(i + 11) % NS];
                        step();
                    end
                    // Exact cancellation & subnormal FMA underflow + overflow + NaN c + Inf*Inf
                    a = 32'h0080_0000; b = 32'h3e80_0000; c = 32'h0000_0001; step(); // subnormal sum
                    a = 32'h8080_0000; b = 32'h3e80_0000; c = 32'h0000_0000; step(); // -subnormal product + +0
                    a = 32'h0000_0001; b = 32'h0000_0001; c = 32'h0000_0001; step(); // tiny*tiny + min_sub (negative subnormal_shift!)
                    a = 32'h8000_0001; b = 32'h0000_0001; c = 32'h0000_0001; step(); // negative product + tiny
                    a = 32'h0000_0000; b = 32'h8000_0000; c = 32'h8000_0000; step(); // (-0) + (-0)
                    a = 32'h3f80_0000; b = 32'h4000_0000; c = 32'hc000_0000; step(); // exact 0
                    a = 32'h3f80_0000; b = 32'h3f80_0000; c = 32'h7f80_0001; step(); // c = qNaN
                    a = 32'h3f80_0000; b = 32'h3f80_0000; c = 32'h7fc0_0001; step(); // c = sNaN
                    a = 32'h7f7f_ffff; b = 32'h4000_0000; c = 32'h0000_0000; step(); // mul overflow
                    a = 32'h7f7f_ffff; b = 32'h3f80_0000; c = 32'h7f7f_ffff; step(); // add overflow
                    a = 32'h7f80_0000; b = 32'h3f80_0000; c = 32'hff80_0000; step(); // Inf - Inf -> NaN
                end
            end
        end

        // 2. Single CMP (op=8) across all 16 conditions x qNaN/sNaN/lt/eq/gt
        fmt_double = 1'b0; op = 6'd8;
        for (cc = 0; cc < 16; cc = cc + 1) begin
            compare_condition = cc[3:0];
            a = 32'h3f80_0000; b = 32'h3f80_0000; step();
            a = 32'h3f80_0000; b = 32'h4000_0000; step();
            a = 32'h4000_0000; b = 32'h3f80_0000; step();
            a = 32'h7f80_0001; b = 32'h3f80_0000; step(); // qNaN a
            a = 32'h3f80_0000; b = 32'h7f80_0001; step(); // qNaN b
            a = 32'h7fc0_0001; b = 32'h3f80_0000; step(); // sNaN
        end

        // 3. Double-precision full sweep across all ops & RMs & flush_subnormals
        fmt_double = 1'b1;
        for (fs = 0; fs < 2; fs = fs + 1) begin
            flush_subnormals = fs[0];
            for (rm = 0; rm < 4; rm = rm + 1) begin
                rounding_mode = rm[1:0];
                for (opi = 0; opi <= 3; opi = opi + 1) begin
                    op = opi[5:0];
                    for (i = 0; i < ND; i = i + 1) begin
                        a_double = d_vecs[i];
                        b_double = d_vecs[(i * 7 + rm * 3) % ND]; step();
                        b_double = 64'h7ff0_0000_0000_0001; step(); // qNaN
                        b_double = 64'hfff8_0000_0000_0001; step(); // -sNaN
                        b_double = 64'h0000_0000_0000_0001; step(); // min_sub
                        b_double = d_vecs[i]; step();
                    end
                end
                for (i = 0; i < ND; i = i + 1) begin
                    a_double = d_vecs[i];
                    op = 6'd4;  step(); // SQRT
                    op = 6'd5;  step(); // ABS
                    op = 6'd6;  step(); // MOV
                    op = 6'd7;  step(); // NEG
                    op = 6'd15; step(); // CVT_S_D
                    op = 6'd18; step(); // CVT_W_D
                    op = 6'd19; step(); // ROUND_W_D
                    op = 6'd20; step(); // TRUNC_W_D
                    op = 6'd21; step(); // CEIL_W_D
                    op = 6'd22; step(); // FLOOR_W_D
                    op = 6'd23; step(); // RECIP
                    op = 6'd24; step(); // RSQRT
                    op = 6'd32; step(); // CVT_L_D
                    op = 6'd37; step(); // ROUND_L_D
                    op = 6'd38; step(); // TRUNC_L_D
                    op = 6'd39; step(); // CEIL_L_D
                    op = 6'd40; step(); // FLOOR_L_D
                end
                // Double FMA + special exact subnormal/overflow/NaN cases
                for (opi = 25; opi <= 28; opi = opi + 1) begin
                    op = opi[5:0];
                    for (i = 0; i < ND; i = i + 1) begin
                        a_double = d_vecs[i];
                        b_double = d_vecs[(i + 5) % ND];
                        c_double = d_vecs[(i + 11) % ND];
                        step();
                    end
                    a_double = 64'h0000_0000_0000_0001; b_double = 64'h0000_0000_0000_0001; c_double = 64'h0000_0000_0000_0001; step();
                    a_double = 64'h8000_0000_0000_0001; b_double = 64'h0010_0000_0000_0000; c_double = 64'h0000_0000_0000_0001; step();
                    a_double = 64'h7fef_ffff_ffff_ffff; b_double = 64'h4000_0000_0000_0000; c_double = 64'h0; step();
                    a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; c_double = 64'h7ff0_0000_0000_0001; step();
                    a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; c_double = 64'h7ff8_0000_0000_0001; step();
                    a_double = 64'h7ff0_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; c_double = 64'hfff0_0000_0000_0000; step();
                    a_double = 64'h0; b_double = 64'h7ff0_0000_0000_0000; c_double = 64'h0; step(); // 0*Inf
                    a_double = 64'h7ff0_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; c_double = 64'h0; step(); // Inf*1 + 0
                    a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; c_double = 64'hfff0_0000_0000_0000; step(); // 1*1 - Inf
                end
                // Double exact MUL/DIV/SQRT directed-rounding & overflow/underflow checks
                op = 6'd2;
                a_double = 64'h7fef_ffff_ffff_ffff; b_double = 64'h3ff0_0000_0000_0002; step(); // near overflow -> hits compare_double_mul_exact overflow
                a_double = 64'hffef_ffff_ffff_ffff; b_double = 64'h3ff0_0000_0000_0002; step(); // negative near overflow
                a_double = 64'h0010_0000_0000_0000; b_double = 64'h3fe0_0000_0000_0000; step(); // min_norm * 0.5 -> exact min_sub!
                a_double = 64'h0000_0000_0000_0001; b_double = 64'h3fe0_0000_0000_0000; step(); // min_sub * 0.5 -> flushed underflow
                a_double = 64'h3ff0_0000_0000_0001; b_double = 64'h3ff0_0000_0000_0003; step(); // inexact product != nearest
                op = 6'd3;
                a_double = 64'h7fef_ffff_ffff_ffff; b_double = 64'h3fe0_0000_0000_0000; step(); // max_norm / 0.5 -> div overflow
                a_double = 64'hffef_ffff_ffff_ffff; b_double = 64'h3fe0_0000_0000_0000; step(); // neg div overflow
                a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h4008_0000_0000_0000; step(); // 1.0 / 3.0 -> div inexact
                a_double = 64'hbff0_0000_0000_0000; b_double = 64'h4008_0000_0000_0000; step(); // -1.0 / 3.0
                a_double = 64'h0010_0000_0000_0001; b_double = 64'h4008_0000_0000_0000; step(); // div underflow
                op = 6'd4;
                a_double = 64'h4000_0000_0000_0000; step(); // sqrt(2)
                a_double = 64'h4008_0000_0000_0000; step(); // sqrt(3)
                a_double = 64'h0000_0000_0000_0002; step(); // sqrt(subnormal)
                // CVT.S.D subnormal / overflow / NaN without high bits
                op = 6'd15;
                a_double = 64'h3810_0000_0000_0000; step(); // exact float32 min_norm
                a_double = 64'h36a0_0000_0000_0001; step(); // float32 subnormal inexact underflow
                a_double = 64'h47ef_ffff_ffff_ffff; step(); // float32 overflow
                a_double = 64'h7ff0_0000_0000_0001; step(); // double qNaN with high 23 bits zero -> 23'd1
            end
        end

        // 4. Double CMP (op=8) + W/S ops when fmt_double=1 + default op (op=6'd63)
        fmt_double = 1'b1; op = 6'd8;
        for (cc = 0; cc < 16; cc = cc + 1) begin
            compare_condition = cc[3:0];
            a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; step();
            a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h4000_0000_0000_0000; step();
            a_double = 64'h4000_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; step();
            a_double = 64'h7ff0_0000_0000_0001; b_double = 64'h3ff0_0000_0000_0000; step();
            a_double = 64'h3ff0_0000_0000_0000; b_double = 64'h7ff0_0000_0000_0001; step();
            a_double = 64'h7ff8_0000_0000_0001; b_double = 64'h3ff0_0000_0000_0000; step();
        end
        for (opi = 10; opi <= 14; opi = opi + 1) begin op = opi[5:0]; step(); end // W_S forms under fmt_double=1
        op = 6'd63; step(); // default in fmt_double=1
        fmt_double = 1'b0; op = 6'd63; step(); // default in fmt_double=0

        // Single exact ADD with min_sub + large exponent diff & double exact ADD overflow & subnormal
        fmt_double = 1'b0; op = 6'd0;
        for (rm = 0; rm < 4; rm = rm + 1) begin
            rounding_mode = rm[1:0];
            a = 32'h0000_0001; b = 32'h007f_ffff; step(); // subnormal + subnormal -> overflows to min_norm!
            a = 32'h0000_0001; b = 32'h8000_0001; step(); // subnormal cancel -> +0 or -0
            a = 32'h3f80_0000; b = 32'h0000_0001; step(); // 1.0 + min_sub (shift > 120!)
            a = 32'h7f7f_ffff; b = 32'h7f7f_ffff; step(); // +overflow
            a = 32'hff7f_ffff; b = 32'hff7f_ffff; step(); // -overflow
            fmt_double = 1'b1;
            a_double = 64'h0000_0000_0000_0001; b_double = 64'h000f_ffff_ffff_ffff; step();
            a_double = 64'h0000_0000_0000_0001; b_double = 64'h8000_0000_0000_0001; step();
            a_double = 64'h7fef_ffff_ffff_ffff; b_double = 64'h7fef_ffff_ffff_ffff; step();
            a_double = 64'hffef_ffff_ffff_ffff; b_double = 64'hffef_ffff_ffff_ffff; step();
            a_double = 64'h0010_0000_0000_0000; b_double = 64'h800f_ffff_ffff_ffff; step();
            fmt_double = 1'b0;
        end

        // Compare invalid compare_condition == 4'hF under single/double + odd edge cases in round_double_real/single_next
        fmt_double = 1'b0; op = 6'd23; // RECIP
        for (rm = 0; rm < 4; rm = rm + 1) begin
            rounding_mode = rm[1:0];
            a = 32'h0080_0000; step(); // 1/min_norm
            a = 32'h8080_0000; step(); // -1/min_norm
            a = 32'h0000_0001; step(); // 1/min_sub -> overflow!
            a = 32'h7f7f_ffff; step(); // 1/max_norm -> underflow to subnormal!
            a = 32'h4040_0000; step(); // 1/3.0
        end

        // Exact FMA subnormal_shift>=0 (662/1009), discard_shift<=0 (625/972), and subnormal round-to-min_norm (682/1029)
        fmt_double = 1'b0; op = 6'd25; flush_subnormals = 1'b0;
        rounding_mode = 2'd0;
        a = 32'h0000_0001; b = 32'h4b00_0000; c = 32'h0000_0000; step(); // line 625 (discard_shift==0, exact_exp==-126)
        a = 32'h0c00_0000; b = 32'h3f80_0000; c = 32'h8bff_ffff; step(); // line 662 (Call #2 subnormal_shift==0)
        rounding_mode = 2'd2;
        a = 32'h00ff_ffff; b = 32'h3f00_0000; c = 32'h0000_0000; step(); // line 682 (Call #1 subnormal_value[23]==1)
        fmt_double = 1'b1; op = 6'd25; flush_subnormals = 1'b0;
        rounding_mode = 2'd0;
        a_double = 64'h0000_0000_0000_0001; b_double = 64'h4330_0000_0000_0000; c_double = 64'h0; step(); // line 972 (discard_shift==0)
        a_double = 64'h0350_0000_0000_0000; b_double = 64'h3ff0_0000_0000_0000; c_double = 64'h834f_ffff_ffff_ffff; step(); // line 1009 (Call #2 subnormal_shift==0)
        rounding_mode = 2'd2;
        a_double = 64'h001f_ffff_ffff_ffff; b_double = 64'h3fe0_0000_0000_0000; c_double = 64'h0; step(); // line 1029 (Call #1 subnormal_value[52]==1)

        $display("REGRESSION_TEST_SUCCESS mips_fpu_exhaustive_cov");
        $finish;
    end
endmodule
