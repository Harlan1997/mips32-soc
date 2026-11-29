`timescale 1ns/1ps

// Companion coverage closure for mips_rob_fifo (DEPTH=1 cutthrough/tag-out-of-range/empty-complete)
// and mips_page_table_walker (pte invalid with perm set, A/D matrix).
module tb_rob_ptw_c5_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // ---- 1. mips_rob_fifo DEPTH=1, TAG_W=1, READY_AT_ALLOC=1 ----
    reg rst_n = 1'b0, stall = 1'b0, flush = 1'b0, complete_valid = 1'b0, complete_tag = 1'b0;
    reg [31:0] complete_rdata = 32'd0; reg complete_error = 1'b0;
    reg mem_alloc_valid = 1'b0, mem_ready_at_alloc = 1'b0;
    reg [31:0] mem_pc_plus_8 = 32'd0, mem_inst = 32'd0, mem_val_rt = 32'd0, mem_rdata_fmt = 32'd0, mem_ex_out = 32'd0;
    wire wb_valid, alloc_tag, alloc_ready, head_ready, busy, wb_tag;

    mips_rob_fifo #(.DEPTH(1), .TAG_W(1), .READY_AT_ALLOC(1'b1)) u_rf1 (
        .clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .complete_valid(complete_valid), .complete_tag(complete_tag),
        .complete_rdata(complete_rdata), .complete_error(complete_error),
        .mem_alloc_valid(mem_alloc_valid), .mem_ready_at_alloc(mem_ready_at_alloc),
        .mem_rdata_fmt(mem_rdata_fmt), .mem_ex_out(mem_ex_out), .mem_pc_plus_8(mem_pc_plus_8), .mem_inst(mem_inst), .mem_val_rt(mem_val_rt),
        .mem_mem_read(1'b1), .mem_mem_write(1'b0), .mem_mem_op(3'b010),
        .mem_waddr(5'd4), .mem_rd_addr(5'd4), .mem_cp0_raddr(5'd0), .mem_cp0_sel(3'd0),
        .mem_reg_write(1'b1), .mem_cp0_we(1'b0), .mem_is_eret(1'b0), .mem_tlb_op(3'd0),
        .mem_except_req(1'b0), .mem_except_code(5'd0), .mem_except_is_data(1'b0), .mem_except_is_tlb_refill(1'b0), .mem_bd(1'b0),
        .mem_delay_slot_next_pc(32'd0), .mem_delay_slot_branch_inst(32'd0), .mem_mem_to_reg(2'd1),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(), .wb_mem_read(), .wb_mem_write(), .wb_mem_op(),
        .wb_valid(wb_valid), .wb_waddr(), .wb_rd_addr(), .wb_cp0_raddr(), .wb_cp0_sel(), .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(),
        .wb_tlb_op(), .wb_except_req(), .wb_except_code(), .wb_except_is_data(), .wb_except_is_tlb_refill(), .wb_bd(),
        .wb_delay_slot_next_pc(), .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(alloc_tag), .alloc_ready(alloc_ready), .head_ready(head_ready), .busy(busy), .wb_tag(wb_tag)
    );

    // ---- 2. mips_page_table_walker (ENABLE_AD_UPDATE=1) ----
    reg p_req_v = 0, p_user = 0, p_mem_rdy = 1, p_mem_err = 0, p_upd_rdy = 1, p_upd_err = 0;
    reg [31:0] p_ptbr = 32'h0000_1000, p_va = 0, p_mem_rdata = 0; reg [1:0] p_acc = 0;
    wire p_req_rdy, p_mem_v, p_resp_v, p_fault_v, p_upd_v;
    wire [31:0] p_mem_addr, p_pa, p_leaf, p_upd_addr, p_upd_data; wire [2:0] p_fcode;
    reg [31:0] pmem [0:4095];
    always @(*) p_mem_rdata = pmem[p_mem_addr[13:2]];

    mips_page_table_walker #(.PAGE_MASK(16'h0000), .ENABLE_AD_UPDATE(1'b1)) u_ptw (
        .clk(clk), .rst_n(rst_n), .ptbr(p_ptbr), .req_valid(p_req_v), .va(p_va), .access(p_acc), .user_mode(p_user),
        .req_ready(p_req_rdy), .mem_valid(p_mem_v), .mem_addr(p_mem_addr), .mem_ready(p_mem_rdy), .mem_rdata(p_mem_rdata), .mem_error(p_mem_err),
        .resp_valid(p_resp_v), .fault_valid(p_fault_v), .fault_code(p_fcode), .pa(p_pa), .leaf_pte(p_leaf),
        .pte_update_valid(p_upd_v), .pte_update_addr(p_upd_addr), .pte_update_data(p_upd_data),
        .pte_update_ready(p_upd_rdy), .pte_update_error(p_upd_err)
    );

    task automatic ptw_run(input [31:0] va_i, input [1:0] acc_i, input usr_i);
        integer g;
        begin
            @(negedge clk); p_va = va_i; p_acc = acc_i; p_user = usr_i; p_req_v = 1'b1;
            @(posedge clk); @(negedge clk); p_req_v = 1'b0;
            g = 0; while (!p_resp_v && g < 100) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
    endtask

    integer i;
    initial begin
        for (i = 0; i < 4096; i = i + 1) pmem[i] = 32'd0;
        repeat(3) @(posedge clk); rst_n = 1'b1;

        // mips_rob_fifo DEPTH=1 closure:
        // a) complete_valid=1 while count==0 & complete_tag==head==0 (L314 '1 0 1')
        @(negedge clk); complete_valid = 1'b1; complete_tag = 1'b0; @(posedge clk);
        // b) cutthrough_commit: count==0, alloc_valid=1, mem_ready_at_alloc=1, stall=0 (L84 '0 1', L107 '1')
        @(negedge clk); complete_valid = 1'b0; mem_alloc_valid = 1'b1; mem_ready_at_alloc = 1'b1; mem_pc_plus_8 = 32'h1008; stall = 1'b0;
        @(posedge clk);
        // c) alloc into slot 0 (count becomes 1) with mem_ready_at_alloc=0 (L85 '1 1 0 1')
        @(negedge clk); mem_ready_at_alloc = 1'b0; mem_pc_plus_8 = 32'h2008;
        @(posedge clk);
        // d) complete_valid=1 with complete_tag=1 (>= DEPTH=1) while count==1 (L300 '1 0 1 1')
        @(negedge clk); mem_alloc_valid = 1'b0; complete_valid = 1'b1; complete_tag = 1'b1;
        @(posedge clk);
        // e) now complete slot 0 cleanly
        @(negedge clk); complete_tag = 1'b0; complete_rdata = 32'hAAAA_5555; @(posedge clk);
        @(negedge clk); complete_valid = 1'b0; @(posedge clk);

        // mips_page_table_walker closure:
        pmem[1024] = 32'h0000_2003; // L1 valid dir -> L2 at 0x2000 (pmem[2048+...])
        // Case 1: L2 PTE with valid=0 (pte[0]=0), user=1 (pte[3]=1), read+write (pte[2:1]=2'b11) -> L49 '0 1 1'
        pmem[2048] = 32'h0000_300E;
        ptw_run(32'h0000_0000, 2'd0, 1'b0);
        // Case 2: L2 PTE with A=1 (bit4=1), D=0 (bit5=0), write access (acc=2) -> L150 '0 1'
        pmem[2049] = 32'h0000_401F;
        ptw_run(32'h0000_1000, 2'd2, 1'b1);
        // Case 3: L2 PTE with A=0 (bit4=0), D=1 (bit5=1), write access (acc=2) -> L150 '1 0'
        pmem[2050] = 32'h0000_502F;
        ptw_run(32'h0000_2000, 2'd2, 1'b1);

        $display("REGRESSION_TEST_SUCCESS tb_rob_ptw_c5_cov");
        $finish;
    end
endmodule
