`ifndef COV_MMU_TLB_SV
`define COV_MMU_TLB_SV

module cov_mmu_tlb (
    input logic        clk,
    input logic        rst_n,
    input logic        wr_en,
    input logic [15:0] wr_mask,
    input logic [7:0]  wr_asid,
    input logic [31:0] wr_entrylo0,
    input logic [31:0] wr_entrylo1,
    input logic        inv_en,
    input logic [1:0]  inv_scope,
    input logic        lookup0_hit,
    input logic        lookup0_v,
    input logic        lookup0_d,
    input logic [7:0]  lookup0_asid,
    input logic        lookup1_hit,
    input logic        lookup1_v,
    input logic        lookup1_d,
    input logic [7:0]  lookup1_asid,
    input logic        probe_hit,
    input logic        probe_multi_hit
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_mmu_holders h;
            h = cov_hub::get_mmu();

            if (wr_en) begin
                h.m_pagemask = wr_mask;
                h.m_global   = (wr_entrylo0[0] & wr_entrylo1[0]);
                h.m_asid_nz  = (wr_asid != 8'd0);
                h.m_vd       = {wr_entrylo0[1], wr_entrylo0[2]};
                h.mmu_tlb_maint_cg.sample();
            end

            if (inv_en || probe_hit || probe_multi_hit) begin
                h.m_inv_scope = inv_en ? inv_scope : 2'd0;
                h.m_probe     = {probe_hit, probe_multi_hit};
                h.mmu_tlb_inv_probe_cg.sample();
            end

            h.m_dlk        = {lookup1_hit, lookup1_v, lookup1_d};
            h.m_ilk        = {lookup0_hit, lookup0_v};
            h.m_asid_lk_nz = (lookup1_asid != 8'd0);
            h.mmu_tlb_lookup_cg.sample();
        end
    end
endmodule

module cov_mmu_unit (
    input logic        req_valid,
    input logic [31:0] req_va,
    input logic        req_is_store,
    input logic        req_is_fetch,
    input logic        is_kernel,
    input logic        is_supervisor,
    input logic        translation_ok,
    input logic [2:0]  fault_type,
    input logic [2:0]  cache_attr
);
    import soc_func_cov_pkg::*;
    logic rst_settled = 1'b0;
    initial #1 rst_settled = 1'b1;

    always @(req_valid or req_va or req_is_store or req_is_fetch or is_kernel or is_supervisor or translation_ok or fault_type or cache_attr) begin
        if (rst_settled && req_valid === 1'b1 && !$isunknown({req_is_store, req_is_fetch, translation_ok, fault_type, cache_attr})) begin
            cov_mmu_holders h;
            h = cov_hub::get_mmu();
            h.m_seg   = (req_va[31] == 1'b0)      ? 3'd0 :
                        (req_va[31:29] == 3'b100) ? 3'd1 :
                        (req_va[31:29] == 3'b101) ? 3'd2 :
                        (req_va[31:29] == 3'b110) ? 3'd3 : 3'd4;
            h.m_acc   = {req_is_fetch, req_is_store};
            h.m_priv  = {is_kernel, is_supervisor};
            if (translation_ok) begin
                h.m_cattr = cache_attr;
                h.mmu_translate_cg.sample();
            end else begin
                h.m_fault = fault_type;
                h.mmu_fault_cg.sample();
            end
        end
    end
endmodule

module cov_mmu_ptw (
    input logic       clk,
    input logic       rst_n,
    input logic       req_valid,
    input logic       req_ready,
    input logic [1:0] access,
    input logic       user_mode,
    input logic       resp_valid,
    input logic       fault_valid,
    input logic [2:0] fault_code,
    input logic       pte_update_valid,
    input logic       pte_update_ready,
    input logic       pte_update_error,
    input logic [2:0] state
);
    import soc_func_cov_pkg::*;

    always @(posedge clk) begin
        if (rst_n === 1'b1) begin
            cov_mmu_holders h;
            h = cov_hub::get_mmu();
            h.m_ptw_st = state;
            if (req_valid && req_ready) h.m_ptw_acc = {user_mode, access};
            if (resp_valid || fault_valid) h.m_ptw_out = {resp_valid, fault_valid, fault_code};
            if (pte_update_valid) h.m_ptw_ad = {pte_update_valid, pte_update_ready, pte_update_error};
            h.mmu_ptw_cg.sample();
        end
    end
endmodule

`endif
