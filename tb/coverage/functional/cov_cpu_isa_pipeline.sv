`ifndef COV_CPU_ISA_PIPELINE_SV
`define COV_CPU_ISA_PIPELINE_SV

module cov_cpu_isa_pipeline (
    input logic        clk,
    input logic        rst_n,
    input logic [31:0] id_inst,
    input logic        id_control_valid,
    input logic        id_branch_taken,
    input logic        id_branch_likely_annul,
    input logic        stall_req_id,
    input logic        global_stall,
    input logic        exception_flush,
    input logic        fw_ex_we,
    input logic [4:0]  ex_waddr,
    input logic        fw_mem_we,
    input logic [4:0]  mem_waddr,
    input logic        wb_arch_valid,
    input logic        wb_commit_valid,
    input logic        wb_except_req,
    input logic [4:0]  wb_except_code,
    input logic        wb_bd,
    input logic        wb_is_eret,
    input logic        cp0_exl,
    input logic        interrupt_accept,
    input logic [31:0] wb_inst
);
    import soc_func_cov_pkg::*;

    logic [4:0] id_rs, id_rt;
    assign id_rs = id_inst[25:21];
    assign id_rt = id_inst[20:16];

    logic fwd_ex_hit, fwd_mem_hit;
    assign fwd_ex_hit  = fw_ex_we  && (ex_waddr  != 5'd0) && ((ex_waddr  == id_rs) || (ex_waddr  == id_rt));
    assign fwd_mem_hit = fw_mem_we && (mem_waddr != 5'd0) && ((mem_waddr == id_rs) || (mem_waddr == id_rt));

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_cpu_holders h;
            h = cov_hub::get_cpu();

            if (wb_commit_valid && !wb_except_req) begin
                h.c_cls = classify_insn(wb_inst);
                h.cpu_isa_class_cg.sample();
            end

            h.c_stall_id   = stall_req_id;
            h.c_g_stall    = global_stall;
            h.c_fwd_ex     = !global_stall ? fwd_ex_hit  : 1'b0;
            h.c_fwd_mem    = !global_stall ? fwd_mem_hit : 1'b0;
            h.c_flush      = exception_flush;
            h.c_br_outcome = (!global_stall && !stall_req_id) ?
                             {id_control_valid, id_branch_taken, id_branch_likely_annul} : 3'b000;
            h.cpu_pipeline_hazard_cg.sample();

            if (wb_arch_valid && wb_except_req) begin
                h.c_exc_code = wb_except_code;
                h.c_bd       = wb_bd;
                h.c_exl      = cp0_exl;
                h.cpu_exception_cross_cg.sample();
            end

            if (interrupt_accept || (wb_arch_valid && wb_is_eret)) begin
                h.c_irq_taken = interrupt_accept;
                h.c_bd        = wb_bd;
                h.c_eret      = (wb_arch_valid && wb_is_eret);
                h.cpu_irq_eret_cg.sample();
            end
        end
    end
endmodule

module cov_bpu (
    input logic clk,
    input logic rst_n,
    input logic if_valid,
    input logic predict_hit,
    input logic predict_taken,
    input logic resolve_valid,
    input logic resolve_taken,
    input logic resolve_mispredict
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1 && (if_valid || resolve_valid)) begin
            cov_cpu_holders h;
            h = cov_hub::get_cpu();
            if (if_valid)      h.c_bpu_if  = {predict_hit, predict_taken};
            if (resolve_valid) h.c_bpu_res = {resolve_taken, resolve_mispredict};
            h.cpu_bpu_cg.sample();
        end
    end
endmodule

module cov_mdu (
    input logic        clk,
    input logic        rst_n,
    input logic        issue_valid,
    input logic        flush,
    input logic [3:0]  op,
    input logic [31:0] rs_val,
    input logic [31:0] rt_val,
    input logic        done_pulse
);
    import soc_func_cov_pkg::*;

    function automatic int sign_cls(input logic [31:0] v);
        if (v == 32'd0) return 0;
        if (v[31])      return 1;
        return 2;
    endfunction

    always @(posedge clk) begin
        if (rst_n === 1'b1 && issue_valid && !flush) begin
            cov_cpu_holders h;
            h = cov_hub::get_cpu();
            h.c_mdu_op   = op;
            h.c_mdu_a    = sign_cls(rs_val);
            h.c_mdu_b    = sign_cls(rt_val);
            h.c_mdu_done = done_pulse;
            h.cpu_mdu_cg.sample();
        end
    end
endmodule

`endif
