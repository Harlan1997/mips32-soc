`ifndef COV_FPU_IEEE_SV
`define COV_FPU_IEEE_SV

module cov_fpu_ieee (
    input logic [5:0]  op,
    input logic [31:0] a,
    input logic [31:0] b,
    input logic        fmt_double,
    input logic [1:0]  rounding_mode,
    input logic        flush_subnormals,
    input logic [63:0] a_double,
    input logic [63:0] b_double,
    input logic [4:0]  exception_flags,
    input logic [3:0]  compare_condition,
    input logic        compare_true
);
    import soc_func_cov_pkg::*;
    logic rst_settled = 1'b0;
    initial #1 rst_settled = 1'b1;

    always @(op or a or b or fmt_double or rounding_mode or flush_subnormals or a_double or b_double or exception_flags or compare_condition or compare_true) begin
        if (rst_settled && !$isunknown({op, fmt_double, rounding_mode, flush_subnormals, exception_flags})) begin
            cov_fpu_holders h;
            h = cov_hub::get_fpu();
            h.f_op    = fpu_op_cls(op);
            h.f_dbl   = fmt_double;
            h.f_rm    = rounding_mode;
            h.f_fs    = flush_subnormals;
            h.fpu_op_prec_rm_cg.sample();

            if (h.f_op != 6) h.f_a = fpu_val_cls(fmt_double, a, a_double);
            if (h.f_op inside {0, 1, 2, 5, 8}) h.f_b = fpu_val_cls(fmt_double, b, b_double);
            h.f_flags = exception_flags;
            h.fpu_special_flags_cg.sample();
        end
    end
endmodule

`endif
