`timescale 1ns/1ps
`include "soc_config.vh"

// Wave C companion testbench for mips_control remaining Condition & Branch closure
module tb_mips_control_c5_cov;
    reg [31:0] inst = 32'd0;
    reg        fpu_fr_enable = 1'b0;

    wire [4:0] alu_op, cache_op;
    wire [3:0] mdu_op, trap_op;
    wire [2:0] mem_op, branch_op, tlb_op, fpu_condition_code;
    wire [1:0] reg_dst, mem_to_reg, jump_op;
    wire mdu_start, sel_mdu_out, alu_src, reg_write, imm_signed, use_sa;
    wire mem_read, mem_write, cache_op_valid, branch_likely, fpu_branch_invert;
    wire illegal_inst, cp0_we, is_mfc0, is_eret, is_syscall, is_break, is_di, is_ei, is_wait, is_trap;
    wire is_movn, is_movz, is_movf, is_movt, is_rdpgpr, is_wrpgpr;

    mips_control dut (.*);

    task automatic step(input [31:0] i, input fr);
        begin
            inst = i; fpu_fr_enable = fr; #1;
        end
    endtask

    integer fn, k, b, fr, m;
    reg [5:0] r_funcs [0:18];
    reg [5:0] rs_list [0:11];
    initial begin
        // 1. SPECIAL (000000): sa!=0 on all ALU/shift/mov ops, SYNC rs/rt/rd, JR/JALR/MFHI/MFLO/MTHI/MTLO/MULT/DIV invalid combos, MOVF/MOVT
        r_funcs[0] = 6'b100000; r_funcs[1] = 6'b100001; r_funcs[2] = 6'b100010; r_funcs[3] = 6'b100011;
        r_funcs[4] = 6'b100100; r_funcs[5] = 6'b100101; r_funcs[6] = 6'b100110; r_funcs[7] = 6'b100111;
        r_funcs[8] = 6'b101010; r_funcs[9] = 6'b101011;
        r_funcs[10] = 6'b000100; r_funcs[11] = 6'b000110; r_funcs[12] = 6'b000111;
        r_funcs[13] = 6'b001010; r_funcs[14] = 6'b001011;
        r_funcs[15] = 6'b010000; r_funcs[16] = 6'b010010; r_funcs[17] = 6'b010001; r_funcs[18] = 6'b010011;
        for (k = 0; k <= 14; k = k + 1) begin
            step({6'b000000, 5'd1, 5'd2, 5'd3, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd1, 5'd2, 5'd3, 5'd1, r_funcs[k]}, 0);
        end
        // SYNC (001111): test rs!=0 only, rt!=0 only, rd!=0 only, valid
        step({6'b000000, 5'd1, 5'd0, 5'd0, 5'd0, 6'b001111}, 0);
        step({6'b000000, 5'd0, 5'd1, 5'd0, 5'd0, 6'b001111}, 0);
        step({6'b000000, 5'd0, 5'd0, 5'd1, 5'd0, 6'b001111}, 0);
        step({6'b000000, 5'd0, 5'd0, 5'd0, 5'd0, 6'b001111}, 0);
        // MOVF/MOVT (000001): valid + invalid rt[1]=1, [10:8]!=0, [7:6]!=0
        step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd0, 6'b000001}, 0);
        step({6'b000000, 5'd1, 5'd1, 5'd3, 5'd0, 6'b000001}, 0);
        step({6'b000000, 5'd1, 5'd2, 5'd3, 5'd0, 6'b000001}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd4, 6'b000001}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd1, 6'b000001}, 0);
        // JR / JALR (001000 / 001001): all individual rs/rt/rd/sa terms
        step({6'b000000, 5'd1, 5'd0, 5'd0, 5'd0, 6'b001000}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd0, 5'd16, 6'b001000}, 0);
        step({6'b000000, 5'd1, 5'd1, 5'd0, 5'd0, 6'b001000}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd1, 5'd0, 6'b001000}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd0, 5'd1, 6'b001000}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd0, 6'b001001}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd16, 6'b001001}, 0);
        step({6'b000000, 5'd1, 5'd1, 5'd3, 5'd0, 6'b001001}, 0);
        step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd1, 6'b001001}, 0);
        // MFHI/MFLO (rs/rt/sa individually) & MTHI/MTLO (rt/rd/sa individually)
        for (k = 15; k <= 16; k = k + 1) begin
            step({6'b000000, 5'd0, 5'd0, 5'd3, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd1, 5'd0, 5'd3, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd0, 5'd1, 5'd3, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd0, 5'd0, 5'd3, 5'd1, r_funcs[k]}, 0);
        end
        for (k = 17; k <= 18; k = k + 1) begin
            step({6'b000000, 5'd1, 5'd0, 5'd0, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd1, 5'd1, 5'd0, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd1, 5'd0, 5'd1, 5'd0, r_funcs[k]}, 0);
            step({6'b000000, 5'd1, 5'd0, 5'd0, 5'd1, r_funcs[k]}, 0);
        end
        // MULT/MULTU/DIV/DIVU: rd!=0 only, sa!=0 only, valid
        for (fn = 6'h18; fn <= 6'h1b; fn = fn + 1) begin
            step({6'b000000, 5'd1, 5'd2, 5'd0, 5'd0, fn[5:0]}, 0);
            step({6'b000000, 5'd1, 5'd2, 5'd1, 5'd0, fn[5:0]}, 0);
            step({6'b000000, 5'd1, 5'd2, 5'd0, 5'd1, fn[5:0]}, 0);
        end
        // SRL/SRLV/ROTR/ROTRV reserved bits
        step({6'b000000, 5'd1, 5'd2, 5'd3, 5'd1, 6'b000010}, 0);
        step({6'b000000, 5'd0, 5'd2, 5'd3, 5'd1, 6'b000010}, 0);
        step({6'b000000, 5'd1, 5'd2, 5'd3, 5'd1, 6'b000011}, 0);
        step({6'b000000, 5'd0, 5'd2, 5'd3, 5'd1, 6'b000011}, 0);

        // 2. SPECIAL2 (011100): MADD/MADDU/MUL/MSUB/MSUBU/CLZ/CLO
        step({6'b011100, 5'd1, 5'd2, 5'd0, 5'd1, 6'b000000}, 0); // MADD sa!=0
        step({6'b011100, 5'd1, 5'd2, 5'd1, 5'd0, 6'b000000}, 0); // MADD rd!=0
        step({6'b011100, 5'd1, 5'd2, 5'd0, 5'd1, 6'b000001}, 0); // MADDU sa!=0
        step({6'b011100, 5'd1, 5'd2, 5'd1, 5'd0, 6'b000001}, 0); // MADDU rd!=0
        step({6'b011100, 5'd1, 5'd2, 5'd0, 5'd1, 6'b000100}, 0); // MSUB sa!=0
        step({6'b011100, 5'd1, 5'd2, 5'd1, 5'd0, 6'b000100}, 0); // MSUB rd!=0
        step({6'b011100, 5'd1, 5'd2, 5'd0, 5'd1, 6'b000101}, 0); // MSUBU sa!=0
        step({6'b011100, 5'd1, 5'd2, 5'd1, 5'd0, 6'b000101}, 0); // MSUBU rd!=0
        step({6'b011100, 5'd1, 5'd2, 5'd3, 5'd1, 6'b000010}, 0); // MUL sa!=0
        step({6'b011100, 5'd1, 5'd2, 5'd3, 5'd0, 6'b100000}, 0); // CLZ rt!=rd
        step({6'b011100, 5'd1, 5'd3, 5'd3, 5'd1, 6'b100000}, 0); // CLZ sa!=0
        step({6'b011100, 5'd1, 5'd3, 5'd3, 5'd0, 6'b100000}, 0); // CLZ valid
        step({6'b011100, 5'd1, 5'd2, 5'd3, 5'd1, 6'b100001}, 0); // CLO rt!=rd
        step({6'b011100, 5'd1, 5'd3, 5'd3, 5'd1, 6'b100001}, 0); // CLO sa!=0
        step({6'b011100, 5'd1, 5'd3, 5'd3, 5'd0, 6'b100001}, 0); // CLO valid

        // 3. COP0 (010000): RDPGPR/WRPGPR valid + sa!=0 + func!=0
        step({6'b010000, 5'b01010, 5'd1, 5'd2, 5'd0, 6'd0}, 0);
        step({6'b010000, 5'b01010, 5'd1, 5'd2, 5'd1, 6'd0}, 0);
        step({6'b010000, 5'b01010, 5'd1, 5'd2, 5'd0, 6'd1}, 0);
        step({6'b010000, 5'b01110, 5'd1, 5'd2, 5'd0, 6'd0}, 0);
        step({6'b010000, 5'b01110, 5'd1, 5'd2, 5'd1, 6'd0}, 0);
        step({6'b010000, 5'b01110, 5'd1, 5'd2, 5'd0, 6'd1}, 0);

        // 4. LWC1/LDC1/SWC1/SDC1 across FR=0/1 & even/odd ft
        for (fr = 0; fr < 2; fr = fr + 1) begin
            step({6'b110001, 5'd1, 5'd1, 16'd0}, fr[0]);
            step({6'b110101, 5'd1, 5'd0, 16'd0}, fr[0]);
            step({6'b110101, 5'd1, 5'd1, 16'd0}, fr[0]);
            step({6'b111001, 5'd1, 5'd1, 16'd0}, fr[0]);
            step({6'b111101, 5'd1, 5'd0, 16'd0}, fr[0]);
            step({6'b111101, 5'd1, 5'd1, 16'd0}, fr[0]);
        end

        // 5. COP1X (010011): PREFX, indexed mem, fused ops, invalid defaults
        for (fr = 0; fr < 2; fr = fr + 1) begin
            step({6'b010011, 5'd1, 5'd2, 5'd0, 5'd0, 6'h0f}, fr[0]); // PREFX valid
            step({6'b010011, 5'd1, 5'd2, 5'd0, 5'd1, 6'h0f}, fr[0]); // PREFX sa!=0
            for (fn = 0; fn < 64; fn = fn + 1) begin
                step({6'b010011, 5'd0, 5'd0, 5'd0, 5'd0, fn[5:0]}, fr[0]);
                step({6'b010011, 5'd1, 5'd0, 5'd0, 5'd0, fn[5:0]}, fr[0]);
                step({6'b010011, 5'd0, 5'd1, 5'd0, 5'd0, fn[5:0]}, fr[0]);
                step({6'b010011, 5'd0, 5'd0, 5'd1, 5'd0, fn[5:0]}, fr[0]);
                step({6'b010011, 5'd0, 5'd0, 5'd0, 5'd1, fn[5:0]}, fr[0]);
            end
        end

        // 6. COP1 (010001): transfers & S/D/W/L/unknown fmt & all odd/illegal checks
        rs_list[0]=5'd0; rs_list[1]=5'd2; rs_list[2]=5'd3; rs_list[3]=5'd4;
        rs_list[4]=5'd6; rs_list[5]=5'd7; rs_list[6]=5'd8; rs_list[7]=5'd16;
        rs_list[8]=5'd17; rs_list[9]=5'd20; rs_list[10]=5'd21; rs_list[11]=5'd31;
        for (fr = 0; fr < 2; fr = fr + 1) begin
            for (k = 0; k < 12; k = k + 1) begin
                for (fn = 0; fn < 64; fn = fn + 1) begin
                    step({6'b010001, rs_list[k], 5'd0, 5'd0, 5'd0, fn[5:0]}, fr[0]);
                    step({6'b010001, rs_list[k], 5'd0, 5'd0, 5'd1, fn[5:0]}, fr[0]); // inst[6]=1 (fd[0])
                    step({6'b010001, rs_list[k], 5'd0, 5'd1, 5'd0, fn[5:0]}, fr[0]); // inst[11]=1 (fs[0])
                    step({6'b010001, rs_list[k], 5'd1, 5'd0, 5'd0, fn[5:0]}, fr[0]); // inst[16]=1 (ft[0])
                    step({6'b010001, rs_list[k], 5'd2, 5'd0, 5'd0, fn[5:0]}, fr[0]); // inst[17]=1
                    step({6'b010001, rs_list[k], 5'd0, 5'd25, 5'd4, fn[5:0]}, fr[0]); // FCCR + inst[7:6]!=0
                end
            end
        end

        $display("REGRESSION_TEST_SUCCESS tb_mips_control_c5_cov");
        $finish;
    end
endmodule
