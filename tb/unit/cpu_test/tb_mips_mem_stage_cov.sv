`timescale 1ns/1ps

module tb_mips_mem_stage_cov;
    reg [31:0] mem_ex_out = 32'd0, mem_val_rt = 32'd0;
    reg        mem_read = 1'b0, mem_write = 1'b0, mem_done = 1'b0;
    reg [2:0]  mem_op = 3'b100;
    reg        mem_unaligned_double = 1'b0;
    reg [1:0]  mem_double_phase = 2'd0;
    reg [31:0] mem_double_store_low = 32'd0, mem_double_store_high = 32'd0;
    reg        enable_nonblocking_load = 1'b0, reverse_endian = 1'b0, mem_cache_op_valid = 1'b0;
    reg [4:0]  mem_cache_op = 5'd0;
    reg [31:0] dmem_rdata = 32'd0;
    reg        dmem_addr_ok = 1'b0, dmem_data_ok = 1'b0, translation_fault = 1'b0;
    reg        cache_op_done = 1'b0, cache_op_error = 1'b0;

    wire [31:0] dmem_addr, dmem_wdata, cache_op_addr, mem_rdata_ext;
    wire        dmem_we, dmem_en, stall_req_mem, cache_op_valid, cache_op_fault, adel_exception, ades_exception;
    wire [3:0]  dmem_be;
    wire [4:0]  cache_op;

    mips_mem_stage dut (
        .mem_ex_out(mem_ex_out), .mem_val_rt(mem_val_rt),
        .mem_read(mem_read), .mem_write(mem_write), .mem_op(mem_op),
        .mem_done(mem_done), .mem_unaligned_double(mem_unaligned_double),
        .mem_double_phase(mem_double_phase),
        .mem_double_store_low(mem_double_store_low), .mem_double_store_high(mem_double_store_high),
        .enable_nonblocking_load(enable_nonblocking_load), .reverse_endian(reverse_endian),
        .mem_cache_op_valid(mem_cache_op_valid), .mem_cache_op(mem_cache_op),
        .dmem_rdata(dmem_rdata), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata),
        .dmem_we(dmem_we), .dmem_be(dmem_be), .dmem_en(dmem_en),
        .dmem_addr_ok(dmem_addr_ok), .dmem_data_ok(dmem_data_ok),
        .translation_fault(translation_fault),
        .cache_op_done(cache_op_done), .cache_op_error(cache_op_error),
        .stall_req_mem(stall_req_mem), .cache_op_valid(cache_op_valid),
        .cache_op(cache_op), .cache_op_addr(cache_op_addr), .cache_op_fault(cache_op_fault),
        .mem_rdata_ext(mem_rdata_ext), .adel_exception(adel_exception), .ades_exception(ades_exception)
    );

    integer o, al, re_i, ph, p;
    reg [31:0] pats [0:3];

    initial begin
        pats[0] = 32'h0000_0000;
        pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555;
        pats[3] = 32'h5555_AAAA;

        // 1. All reads & writes across mem_op=0..7 x addr_align=0..3 x reverse_endian=0..1 + toggle patterns
        for (p = 0; p < 4; p = p + 1) begin
            mem_val_rt = pats[p];
            dmem_rdata = pats[(p + 1) & 3];
            for (re_i = 0; re_i < 2; re_i = re_i + 1) begin
                reverse_endian = re_i[0];
                for (o = 0; o < 8; o = o + 1) begin
                    mem_op = o[2:0];
                    for (al = 0; al < 4; al = al + 1) begin
                        mem_ex_out = pats[p] & ~32'h3 | al[1:0];
                        mem_read = 1'b1; mem_write = 1'b0; #1;
                        mem_read = 1'b0; mem_write = 1'b1; #1;
                    end
                end
            end
        end

        // 2. mem_unaligned_double across phase=0..3 + patterns + mem_write=0
        mem_read = 1'b0; mem_write = 1'b1; mem_unaligned_double = 1'b1;
        for (p = 0; p < 4; p = p + 1) begin
            mem_double_store_low  = pats[p];
            mem_double_store_high = pats[(p + 1) & 3];
            for (ph = 0; ph < 4; ph = ph + 1) begin
                mem_double_phase = ph[1:0];
                #1;
            end
        end
        mem_write = 1'b0; #1;
        mem_unaligned_double = 1'b0;

        // 3. Control / stall / exception / cache_op / nonblocking load combinations
        for (p = 0; p < 128; p = p + 1) begin
            enable_nonblocking_load = p[0];
            mem_read                = p[1];
            mem_write               = p[2];
            dmem_addr_ok            = p[3];
            dmem_data_ok            = p[4];
            translation_fault       = p[5];
            mem_done                = p[6];
            mem_cache_op_valid      = ~p[1];
            cache_op_done           = p[4];
            cache_op_error          = p[3];
            mem_cache_op            = p[4:0];
            #1;
        end

        $display("REGRESSION_TEST_SUCCESS mips_mem_stage_cov");
        $finish;
    end
endmodule
