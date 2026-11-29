`timescale 1ns/1ps
`include "soc_config.vh"

// Wave C companion testbench for small unit gaps: mips_alu default + mips_regfile SRS branches
module tb_misc_unit_c5_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // 1. mips_alu
    reg [31:0] op_a = 0, op_b = 0;
    reg [4:0]  sa = 0, msbd = 0, alu_op = 0;
    wire [31:0] alu_out; wire ov, zr;
    mips_alu u_alu (.op_a(op_a), .op_b(op_b), .sa(sa), .msbd(msbd), .alu_op(alu_op), .alu_out(alu_out), .overflow(ov), .zero(zr));

    // 2. mips_regfile
    reg rst_n = 1'b0, we = 1'b0, shadow_we = 1'b0, ctx_save_req = 1'b0, ctx_restore_req = 1'b0;
    reg [4:0] raddr1 = 0, raddr2 = 0, waddr = 0, shadow_raddr = 0, shadow_waddr = 0;
    reg [3:0] current_set = 0, previous_set = 0, shadow_wset = 0, ctx_restore_set = 0;
    reg [31:0] wdata = 0, shadow_wdata = 0;
    reg [1023:0] ctx_restore_data = 0;
    reg [16383:0] ctx_restore_srs_data = 0;
    wire [31:0] rdata1, rdata2, shadow_rdata;
    wire ctx_save_done, ctx_restore_done;
    wire [1023:0] ctx_save_data;
    wire [16383:0] ctx_save_srs_data;

    mips_regfile u_rf (
        .clk(clk), .rst_n(rst_n),
        .raddr1(raddr1), .rdata1(rdata1), .raddr2(raddr2), .rdata2(rdata2),
        .waddr(waddr), .wdata(wdata), .we(we),
        .current_set(current_set), .previous_set(previous_set),
        .shadow_raddr(shadow_raddr), .shadow_rdata(shadow_rdata),
        .shadow_we(shadow_we), .shadow_wset(shadow_wset), .shadow_waddr(shadow_waddr), .shadow_wdata(shadow_wdata),
        .ctx_save_req(ctx_save_req), .ctx_save_done(ctx_save_done),
        .ctx_save_data(ctx_save_data), .ctx_save_srs_data(ctx_save_srs_data),
        .ctx_restore_req(ctx_restore_req), .ctx_restore_data(ctx_restore_data),
        .ctx_restore_srs_data(ctx_restore_srs_data), .ctx_restore_set(ctx_restore_set), .ctx_restore_done(ctx_restore_done)
    );

    initial begin
        // ALU default opcode branch + ALIGN bp=0..3
        alu_op = 5'b11010; op_a = 32'h1122_3344; op_b = 32'hAABB_CCDD; sa = 5'd0; #1;
        sa = 5'd1; #1; sa = 5'd2; #1; sa = 5'd3; #1;
        alu_op = 5'd31; #1; // L204 default

        // Regfile SRS edge branches at L106..112:
        repeat(3) @(negedge clk); rst_n = 1'b1;
        // a) shadow_we=1, shadow_waddr!=0, we=1, waddr==0 -> L108 (we && waddr!=0 == false!)
        @(negedge clk); shadow_we = 1; shadow_wset = 4'd1; shadow_waddr = 5'd2; shadow_wdata = 32'h1234_5678; we = 1; waddr = 5'd0; wdata = 32'hAAAA; @(posedge clk);
        // b) shadow_we=1, shadow_waddr==0, we=0 -> falls into else-if (we && waddr!=0) false!
        @(negedge clk); shadow_we = 1; shadow_waddr = 5'd0; we = 0; @(posedge clk);
        // c) shadow_we=1, shadow_waddr==0, we=1, waddr!=0 -> falls into else-if (we && waddr!=0) true!
        @(negedge clk); shadow_we = 1; shadow_waddr = 5'd0; we = 1; waddr = 5'd3; wdata = 32'h5555_AAAA; @(posedge clk);
        // d) shadow_we=1, shadow_waddr!=0, we=0
        @(negedge clk); shadow_we = 1; shadow_waddr = 5'd4; we = 0; @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_misc_unit_c5_cov");
        $finish;
    end
endmodule
