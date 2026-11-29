`ifndef COV_CACHE_SUBSYS_SV
`define COV_CACHE_SUBSYS_SV

module cov_icache (
    input logic        clk,
    input logic        rst_n,
    input logic        cpu_req,
    input logic        cpu_uncacheable,
    input logic        cpu_addr_ok,
    input logic        cpu_data_ok,
    input logic        cpu_bus_error,
    input logic        cpu_cache_error,
    input logic        cache_op_valid,
    input logic [4:0]  cache_op,
    input logic        cache_op_done,
    input logic        cache_hit
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_cache_holders h;
            h = cov_hub::get_cache();
            if (cpu_data_ok) begin
                h.ic_acc = {cpu_uncacheable, cache_hit, cpu_data_ok};
                h.cache_icache_cg.sample();
            end
            if (cpu_bus_error || cpu_cache_error || (cache_op_valid && cache_op_done)) begin
                if (cpu_bus_error || cpu_cache_error) h.ic_err   = {cpu_bus_error, cpu_cache_error};
                if (cache_op_valid && cache_op_done)  h.ic_maint = cache_op;
                h.cache_icache_err_maint_cg.sample();
            end
        end
    end
endmodule

module cov_dcache (
    input logic        clk,
    input logic        rst_n,
    input logic        cpu_req,
    input logic        cpu_we,
    input logic        uncacheable,
    input logic        cpu_data_ok,
    input logic        cpu_bus_error,
    input logic        cpu_cache_error,
    input logic        cache_hit_for_request,
    input logic        victim_dirty,
    input logic        cache_op_valid,
    input logic [4:0]  cache_op,
    input logic        cache_op_done,
    input logic        coh_snoop_valid,
    input logic        coh_snoop_index_hit,
    input logic [4:0]  state
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_cache_holders h;
            h = cov_hub::get_cache();
            if (cpu_req && cpu_data_ok) begin
                h.dc_rw = {cpu_we, uncacheable};
                h.cache_dcache_rw_cg.sample();
            end
            if (state == 5'd1) begin // COMPARE
                h.dc_miss = {cache_hit_for_request, victim_dirty};
                h.cache_dcache_miss_cg.sample();
            end
            if ((cache_op_valid && cache_op_done) || coh_snoop_valid || cpu_bus_error || cpu_cache_error) begin
                if (cache_op_valid && cache_op_done)  h.dc_maint = cache_op;
                if (coh_snoop_valid)                  h.dc_snp   = {coh_snoop_valid, coh_snoop_index_hit};
                if (cpu_bus_error || cpu_cache_error) h.dc_err   = {cpu_bus_error, cpu_cache_error};
                h.cache_dcache_maint_snoop_cg.sample();
            end
        end
    end
endmodule

module cov_l1_cache_nb (
    input logic       clk,
    input logic       rst_n,
    input logic       cpu_valid,
    input logic       cpu_ready,
    input logic       cpu_we,
    input logic       hit,
    input logic       merge_mshr,
    input logic       free_mshr,
    input logic [3:0] mshr_occupancy,
    input logic [3:0] wb_occupancy,
    input logic       rsp_valid,
    input logic       rsp_error,
    input logic       cache_maint_invalidate,
    input logic       cache_maint_done,
    input logic       coh_snoop_valid,
    input logic       snoop_line_hit,
    input logic       snoop_mshr_match
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_cache_holders h;
            h = cov_hub::get_cache();
            h.nb_mshr_occ = mshr_occupancy;
            h.nb_wb_occ   = wb_occupancy;
            if (cpu_valid && cpu_ready) begin
                h.nb_req = {cpu_we, hit, merge_mshr};
                if (mshr_occupancy != 4'd0 && hit) h.nb_hum = 1'b1;
            end
            if (rsp_valid) h.nb_err = rsp_error;
            if (cache_maint_invalidate && cache_maint_done) h.nb_maint_done = 1'b1;
            if (coh_snoop_valid) h.nb_snp = {snoop_line_hit, snoop_mshr_match};
            h.cache_l1_nb_cg.sample();
        end
    end
endmodule

module cov_l2_cache_wt (
    input logic       clk,
    input logic       rst_n,
    input logic [3:0] state,
    input logic       hit,
    input logic       snoop_hit,
    input logic       s_bvalid,
    input logic [1:0] s_bresp,
    input logic       s_rvalid,
    input logic [1:0] s_rresp
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1 && ((state inside {4'd2, 4'd4, 4'd11}) || s_bvalid || s_rvalid)) begin
            cov_cache_holders h;
            h = cov_hub::get_cache();
            if (state inside {4'd2, 4'd4, 4'd11})
                h.l2_rd = {(state == 4'd2), (state == 4'd4), (state == 4'd11)};
            if (s_bvalid) h.l2_wr    = {s_bvalid, s_bresp};
            if (s_rvalid) h.l2_rresp = s_rresp;
            h.cache_l2_cg.sample();
        end
    end
endmodule

`endif
