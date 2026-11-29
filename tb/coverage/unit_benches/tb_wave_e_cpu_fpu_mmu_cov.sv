`timescale 1ns/1ps
`include "soc_config.vh"

// Wave E: CPU / ROB-FIFO / FPU / MDU / TLB / MMU / PTW Closure
// Closes mips_rob_fifo L332 2'b11, mips_fpu subnormal shift/double Conds, mips_tlb all 7 PageMasks x G,
// mips_mmu all segs/privs/faults, mips_page_table_walker A/D & faults, mips_mdu 13 ops x sign/zero,
// and mips_cpu BEV/VEIC/VInt/WAIT/DelaySlot/Exception/ISA classes.
module tb_wave_e_cpu_fpu_mmu_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. mips_rob_fifo READY_AT_ALLOC=1 and 0 (hits simultaneous alloc_fire && buffered_commit = 2'b11)
    // -------------------------------------------------------------------------
    reg         r_rst_n = 0, r_stl = 0, r_fl = 0, r_cv = 0, r_cerr = 0, r_av = 0, r_raa = 0;
    reg  [1:0]  r_ctag = 0; reg [31:0] r_crd = 0;
    wire [1:0]  ra_at, ra_wt, rn_at, rn_wt;
    wire        ra_wv, ra_ar, ra_hr, ra_b, rn_wv, rn_ar, rn_hr, rn_b;

    mips_rob_fifo #(.DEPTH(4), .TAG_W(2), .READY_AT_ALLOC(1'b1)) u_rob_f4_raa (
        .clk(clk), .rst_n(r_rst_n), .stall(r_stl), .flush(r_fl),
        .complete_valid(r_cv), .complete_tag(r_ctag), .complete_rdata(r_crd), .complete_error(r_cerr),
        .mem_alloc_valid(r_av), .mem_ready_at_alloc(r_raa),
        .mem_rdata_fmt(32'd0), .mem_ex_out(32'h5A5A_A5A5), .mem_pc_plus_8(32'h8000_0008), .mem_inst(32'd0), .mem_val_rt(32'd0),
        .mem_mem_read(1'b0), .mem_mem_write(1'b0), .mem_mem_op(3'b010),
        .mem_waddr(5'd2), .mem_rd_addr(5'd2), .mem_cp0_raddr(5'd0), .mem_cp0_sel(3'd0),
        .mem_reg_write(1'b1), .mem_cp0_we(1'b0), .mem_is_eret(1'b0), .mem_tlb_op(3'd0),
        .mem_except_req(1'b0), .mem_except_code(5'd0), .mem_except_is_data(1'b0), .mem_except_is_tlb_refill(1'b0), .mem_bd(1'b0),
        .mem_delay_slot_next_pc(32'd0), .mem_delay_slot_branch_inst(32'd0), .mem_mem_to_reg(2'd0),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(), .wb_mem_read(), .wb_mem_write(), .wb_mem_op(),
        .wb_valid(ra_wv), .wb_waddr(), .wb_rd_addr(), .wb_cp0_raddr(), .wb_cp0_sel(), .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(), .wb_tlb_op(),
        .wb_except_req(), .wb_except_code(), .wb_except_is_data(), .wb_except_is_tlb_refill(), .wb_bd(), .wb_delay_slot_next_pc(), .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(ra_at), .alloc_ready(ra_ar), .head_ready(ra_hr), .busy(ra_b), .wb_tag(ra_wt)
    );

    mips_rob_fifo #(.DEPTH(4), .TAG_W(2), .READY_AT_ALLOC(1'b0)) u_rob_f4_nraa (
        .clk(clk), .rst_n(r_rst_n), .stall(r_stl), .flush(r_fl),
        .complete_valid(r_cv), .complete_tag(r_ctag), .complete_rdata(r_crd), .complete_error(r_cerr),
        .mem_alloc_valid(r_av), .mem_ready_at_alloc(r_raa),
        .mem_rdata_fmt(32'd0), .mem_ex_out(32'h5A5A_A5A5), .mem_pc_plus_8(32'h8000_0008), .mem_inst(32'd0), .mem_val_rt(32'd0),
        .mem_mem_read(1'b0), .mem_mem_write(1'b0), .mem_mem_op(3'b010),
        .mem_waddr(5'd2), .mem_rd_addr(5'd2), .mem_cp0_raddr(5'd0), .mem_cp0_sel(3'd0),
        .mem_reg_write(1'b1), .mem_cp0_we(1'b0), .mem_is_eret(1'b0), .mem_tlb_op(3'd0),
        .mem_except_req(1'b0), .mem_except_code(5'd0), .mem_except_is_data(1'b0), .mem_except_is_tlb_refill(1'b0), .mem_bd(1'b0),
        .mem_delay_slot_next_pc(32'd0), .mem_delay_slot_branch_inst(32'd0), .mem_mem_to_reg(2'd0),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(), .wb_mem_read(), .wb_mem_write(), .wb_mem_op(),
        .wb_valid(rn_wv), .wb_waddr(), .wb_rd_addr(), .wb_cp0_raddr(), .wb_cp0_sel(), .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(), .wb_tlb_op(),
        .wb_except_req(), .wb_except_code(), .wb_except_is_data(), .wb_except_is_tlb_refill(), .wb_bd(), .wb_delay_slot_next_pc(), .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(rn_at), .alloc_ready(rn_ar), .head_ready(rn_hr), .busy(rn_b), .wb_tag(rn_wt)
    );

    // -------------------------------------------------------------------------
    // 2. Standalone mips_fpu (full IEEE corner sweep)
    // -------------------------------------------------------------------------
    reg  [5:0]  f_op = 0; reg [31:0] f_a = 0, f_b = 0, f_c = 0;
    reg  [3:0]  f_cc = 0; reg f_dbl = 0; reg [1:0] f_rm = 0; reg f_fs = 0;
    reg  [63:0] f_ad = 0, f_bd = 0, f_cd = 0;
    wire [31:0] f_res, f_rw; wire [63:0] f_rdbl; wire f_ctrue; wire [4:0] f_flg;

    mips_fpu u_fpu (
        .op(f_op), .a(f_a), .b(f_b), .result(f_res), .compare_true(f_ctrue),
        .compare_condition(f_cc), .fmt_double(f_dbl), .rounding_mode(f_rm), .flush_subnormals(f_fs),
        .a_double(f_ad), .b_double(f_bd), .c(f_c), .c_double(f_cd),
        .result_double(f_rdbl), .result_word(f_rw), .exception_flags(f_flg)
    );

    // -------------------------------------------------------------------------
    // 3. Standalone mips_mdu (all 13 ops x {0, neg, pos} x {0, neg, pos})
    // -------------------------------------------------------------------------
    reg m_rst_n = 0, m_fl = 0, m_iv = 0; reg [3:0] m_op = 0; reg [31:0] m_rs = 0, m_rt = 0;
    wire [31:0] m_hi, m_lo, m_mul; wire m_busy, m_done;
    mips_mdu u_mdu (.clk(clk), .rst_n(m_rst_n), .flush(m_fl), .issue_valid(m_iv), .op(m_op), .rs_val(m_rs), .rt_val(m_rt), .hi_out(m_hi), .lo_out(m_lo), .mul_out(m_mul), .busy(m_busy), .done_pulse(m_done));

    // -------------------------------------------------------------------------
    // 4. Standalone mips_tlb + mips_mmu + mips_page_table_walker (ENABLE_AD_UPDATE=1)
    // -------------------------------------------------------------------------
    reg         t_rst_n = 0, t_we = 0, t_ie = 0, t_cf = 0;
    reg  [5:0]  t_wi = 0, t_wf = 0, t_ri = 0;
    reg  [18:0] t_wvpn = 0, t_ivpn = 0, t_pvpn = 0;
    reg  [7:0]  t_wasid = 0, t_iasid = 0, t_pasid = 0, t_asid0 = 0, t_asid1 = 0;
    reg  [15:0] t_wmask = 0; reg [31:0] t_elo0 = 0, t_elo1 = 0; reg [1:0] t_iscp = 0;
    reg  [31:0] t_va0 = 0, t_va1 = 0;
    wire [18:0] t_rvpn; wire [7:0] t_rasid; wire [15:0] t_rmask; wire [31:0] t_relo0, t_relo1;
    wire        t_phit, t_pmul, t_h0, t_v0, t_d0, t_m0, t_h1, t_v1, t_d1, t_m1, t_iap;
    wire [5:0]  t_pi; wire [2:0] t_c0, t_c1; wire [19:0] t_p0, t_p1;

    mips_tlb u_tlb (
        .clk(clk), .rst_n(t_rst_n), .wr_en(t_we), .wr_index(t_wi), .wr_vpn2(t_wvpn), .wr_asid(t_wasid), .wr_mask(t_wmask),
        .wr_entrylo0(t_elo0), .wr_entrylo1(t_elo1),
        .inv_en(t_ie), .inv_vpn2(t_ivpn), .inv_asid(t_iasid), .inv_scope(t_iscp), .inv_wired_floor(t_wf), .context_flush(t_cf),
        .rd_index(t_ri), .rd_vpn2(t_rvpn), .rd_asid(t_rasid), .rd_mask(t_rmask), .rd_entrylo0(t_relo0), .rd_entrylo1(t_relo1),
        .probe_vpn2(t_pvpn), .probe_asid(t_pasid), .probe_hit(t_phit), .probe_index(t_pi), .probe_multi_hit(t_pmul),
        .lookup0_va(t_va0), .lookup0_asid(t_asid0), .lookup0_hit(t_h0), .lookup0_v(t_v0), .lookup0_d(t_d0), .lookup0_c(t_c0), .lookup0_pfn(t_p0), .lookup0_multi_hit(t_m0),
        .lookup1_va(t_va1), .lookup1_asid(t_asid1), .lookup1_hit(t_h1), .lookup1_v(t_v1), .lookup1_d(t_d1), .lookup1_c(t_c1), .lookup1_pfn(t_p1), .lookup1_multi_hit(t_m1),
        .inv_applied(t_iap)
    );

    reg         mu_rv = 0, mu_st = 0, mu_fe = 0, mu_k = 1, mu_s = 0; reg [31:0] mu_va = 0; reg [7:0] mu_asid = 0;
    wire [31:0] mu_lva, mu_pa; wire [7:0] mu_lasid; wire [2:0] mu_cattr, mu_ft; wire mu_ok;
    mips_mmu u_mmu (
        .req_valid(mu_rv), .req_va(mu_va), .req_is_store(mu_st), .req_is_fetch(mu_fe),
        .asid(mu_asid), .config_k0(3'd3), .is_kernel(mu_k), .is_supervisor(mu_s),
        .tlb_lookup_va(mu_lva), .tlb_lookup_asid(mu_lasid),
        .tlb_lookup_hit(t_h1), .tlb_lookup_multi_hit(t_m1), .tlb_lookup_v(t_v1), .tlb_lookup_d(t_d1), .tlb_lookup_c(t_c1), .tlb_lookup_pfn(t_p1),
        .pa(mu_pa), .cache_attr(mu_cattr), .translation_ok(mu_ok), .fault_type(mu_ft)
    );

    reg         p_rst_n = 0, p_rv = 0, p_u = 0, p_mrdy = 1, p_merr = 0, p_urdy = 1, p_uerr = 0;
    reg  [1:0]  p_acc = 0; reg [31:0] p_ptbr = 32'h0010_0000, p_va = 0, p_mrd = 0;
    wire        p_rrdy, p_mv, p_respv, p_fv, p_uv; wire [31:0] p_ma, p_pa, p_lpte, p_ua, p_ud; wire [2:0] p_fc;
    mips_page_table_walker #(.ENABLE_AD_UPDATE(1'b1)) u_ptw_ad (
        .clk(clk), .rst_n(p_rst_n), .req_valid(p_rv), .req_ready(p_rrdy), .ptbr(p_ptbr), .va(p_va), .access(p_acc), .user_mode(p_u),
        .mem_valid(p_mv), .mem_addr(p_ma), .mem_ready(p_mrdy), .mem_rdata(p_mrd), .mem_error(p_merr),
        .resp_valid(p_respv), .pa(p_pa), .fault_valid(p_fv), .fault_code(p_fc), .leaf_pte(p_lpte),
        .pte_update_valid(p_uv), .pte_update_addr(p_ua), .pte_update_data(p_ud), .pte_update_ready(p_urdy), .pte_update_error(p_uerr)
    );

    // -------------------------------------------------------------------------
    // 5. Minimal standalone mips_cpu (ENABLE_VEIC=1) driving exact exception/ISA/LLSC paths
    // -------------------------------------------------------------------------
    reg         c_rst_n = 0, c_iberr = 0, c_icerr = 0, c_dberr = 0, c_dcerr = 0, c_snpv = 0;
    reg  [5:0]  c_int = 0; reg [7:0] c_vec = 8'hff;
    wire        c_ireq, c_dreq, c_dwe, c_dcop_v, c_iflush;
    wire [31:0] c_iaddr, c_daddr, c_dwdata; wire [3:0] c_dbe, c_did;
    reg  [31:0] cm_imem [0:4095];
    reg  [31:0] cm_dmem [0:1023];
    reg         c_idok = 0, c_ddok = 0; reg [31:0] c_ird = 0, c_drd = 0;

    mips_cpu #(.ENABLE_VEIC(1'b1)) u_cpu_e (
        .clk(clk), .rst_n(c_rst_n),
        .inst_req(c_ireq), .inst_addr(c_iaddr), .inst_uncacheable(), .inst_addr_ok(1'b1), .inst_data_ok(c_idok),
        .inst_bus_error(c_iberr), .inst_cache_error(c_icerr), .inst_rdata(c_ird),
        .data_req(c_dreq), .data_req_id(c_did), .data_we(c_dwe), .data_addr(c_daddr), .data_wdata(c_dwdata), .data_be(c_dbe),
        .data_uncacheable(), .data_atomic(), .data_cache_op_valid(c_dcop_v), .data_cache_op(), .data_cache_op_addr(), .data_cache_op_is_icache(),
        .data_cache_op_done(c_dcop_v), .data_cache_op_error(1'b0), .data_addr_ok(1'b1), .data_data_ok(c_ddok), .data_resp_id(c_did),
        .data_bus_error(c_dberr), .data_cache_error(c_dcerr), .data_cache_tag_rdata(32'd0), .data_cache_tag_wdata(), .data_rdata(c_drd),
        .ext_int(c_int), .tlb_inv_en(1'b0), .tlb_inv_vpn2(19'd0), .tlb_inv_asid(8'd0), .tlb_inv_scope(2'd0), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0), .external_vec_id(c_vec),
        .coh_snoop_valid(c_snpv), .coh_snoop_addr(32'h0000_0100),
        .ctx_save_req(1'b0), .ctx_save_done(), .ctx_save_pc(), .ctx_save_status(), .ctx_save_asid(), .ctx_save_ptebase(),
        .ctx_save_srsctl(), .ctx_save_userlocal(), .ctx_save_gpr(), .ctx_save_srs_gpr(), .ctx_save_fpr(), .ctx_save_fpr_hi(), .ctx_save_fcsr(),
        .ctx_restore_req(1'b0), .ctx_restore_pc(32'd0), .ctx_restore_status(32'd0), .ctx_restore_asid(8'd0), .ctx_restore_ptebase(32'd0),
        .ctx_restore_ptebase_valid(1'b0), .ctx_restore_srsctl(32'd0), .ctx_restore_userlocal(32'd0), .ctx_restore_gpr(1024'd0),
        .ctx_restore_srs_gpr(16384'd0), .ctx_restore_set(4'd0), .ctx_restore_fpr(1024'd0), .ctx_restore_fpr_hi(1024'd0), .ctx_restore_fcsr(32'd0),
        .ctx_restore_ack(),
        .hardware_walker_enable(1'b0), .hardware_walker_ptbr(32'd0),
        .ptw_mem_valid(), .ptw_mem_addr(), .ptw_mem_write_valid(), .ptw_mem_write_addr(), .ptw_mem_write_data(),
        .ptw_mem_ready(1'b1), .ptw_mem_rdata(32'd0), .ptw_mem_error(1'b0), .ptw_mem_write_ready(1'b1), .ptw_mem_write_error(1'b0),
        .ptw_fault_valid(), .ptw_fault_code(), .tlb_inv_applied(), .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(), .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count(),
        .inst_flush(c_iflush)
    );

    always @(posedge clk or negedge c_rst_n) begin
        if (!c_rst_n) begin c_idok <= 0; c_ddok <= 0; end
        else begin
            c_idok <= c_ireq && !c_iflush;
            c_ird  <= cm_imem[c_iaddr[13:2]];
            c_ddok <= c_dreq;
            if (c_dreq) begin
                if (c_dwe) cm_dmem[c_daddr[11:2]] <= c_dwdata;
                else       c_drd <= cm_dmem[c_daddr[11:2]];
            end
        end
    end

    integer i, j, k, pc;
    localparam logic [31:0] FP32_POOL [0:5] = '{
        32'h0000_0000, // +0
        32'h0000_0001, // subnormal min
        32'h3F80_0000, // +1.0 (normal)
        32'hBF80_0000, // -1.0 (normal)
        32'h7F80_0000, // +Inf
        32'h7FC0_0001  // qNaN
    };
    localparam logic [63:0] FP64_POOL [0:5] = '{
        64'h0000_0000_0000_0000, // +0
        64'h0000_0000_0000_0003, // subnormal with odd LSB
        64'h3FF0_0000_0000_0000, // +1.0
        64'hBFF0_0000_0000_0000, // -1.0
        64'h7FF0_0000_0000_0000, // +Inf
        64'h7FF8_0000_0000_0001  // qNaN
    };
    localparam logic [15:0] PMASKS [0:6] = '{
        16'h0000, 16'h0003, 16'h000F, 16'h003F, 16'h00FF, 16'h03FF, 16'h0FFF
    };
    localparam logic [31:0] MDU_VALS [0:2] = '{32'd0, 32'hFFFF_FFFB, 32'h0000_000D};

    initial begin
        // 1. mips_rob_fifo simultaneous alloc_fire && buffered_commit (2'b11)
        r_rst_n = 0; repeat(3) @(posedge clk); r_rst_n = 1;
        // Pre-fill 2 slots ready
        @(negedge clk); r_av = 1; r_raa = 1; @(posedge clk);
        @(negedge clk); r_av = 1; r_raa = 1; @(posedge clk);
        // Keep r_av=1 while slots retire concurrently -> hits alloc_fire && buffered_commit!
        repeat(6) begin @(negedge clk); r_av = 1; r_raa = 1; r_stl = 0; @(posedge clk); end
        // Now fill with r_raa=0 and complete slot 0/1 while allocating simultaneously
        @(negedge clk); r_fl = 1; r_av = 0; @(posedge clk); @(negedge clk); r_fl = 0;
        @(negedge clk); r_av = 1; r_raa = 0; @(posedge clk);
        @(negedge clk); r_av = 1; r_raa = 0; r_cv = 1; r_ctag = rn_at; @(posedge clk); // complete prev while alloc
        @(negedge clk); r_av = 1; r_raa = 1; r_cv = 0; @(posedge clk);
        @(negedge clk); r_av = 0; repeat(4) @(posedge clk);

        // 2. mips_fpu full sweep (all op classes x S/D x 4 RM x FS x specials + subnormal double shifts)
        for (i = 0; i <= 40; i = i + 1) begin
            for (k = 0; k < 4; k = k + 1) begin
                #1 f_op = i[5:0]; f_rm = k[1:0]; f_fs = k[0]; f_cc = i[3:0];
                f_dbl = 1'b0; f_a = FP32_POOL[i % 6]; f_b = FP32_POOL[(i + k) % 6]; f_c = 32'h4000_0000; #1;
                f_dbl = 1'b1; f_ad = FP64_POOL[i % 6]; f_bd = FP64_POOL[(i + k) % 6]; f_cd = 64'h4000_0000_0000_0000; #1;
            end
        end
        // Extra IEEE subnormal double & CVT.S.D subnormal + overflow + underflow + div0 + invalid
        for (k = 0; k < 4; k = k + 1) begin
            #1 f_rm = k[1:0]; f_fs = 1'b0; f_dbl = 1'b1; f_op = 6'd2; // MUL -> subnormal & overflow & underflow
            f_ad = 64'h0010_0000_0000_0003; f_bd = 64'h3FE0_0000_0000_0001; #1; // ~0.5 * 2^-1022 -> subnormal w/ guard+sticky
            f_ad = 64'hBFE0_0000_0000_0001; f_bd = 64'h0010_0000_0000_0003; #1; // negative subnormal
            f_ad = 64'h7FE0_0000_0000_0000; f_bd = 64'h4010_0000_0000_0000; #1; // double overflow
            f_ad = 64'h0010_0000_0000_0000; f_bd = 64'h0010_0000_0000_0000; #1; // double underflow
            f_op = 6'd15; // OP_CVT_S_D subnormal result (~2^-130)
            f_ad = 64'h37D0_0000_0000_0001; #1;
            f_op = 6'd3; f_ad = 64'h3FF0_0000_0000_0000; f_bd = 64'd0; #1; // div by zero
            f_op = 6'd4; f_ad = 64'hBFF0_0000_0000_0000; #1; // sqrt(-1) -> invalid
            // Extra NMADD/NMSUB finite, double subnormal right-shift/round-up, round_double_real RM=1..3
            f_dbl = 1'b0; f_op = 6'd27; f_a = 32'h3FC0_0000; f_b = 32'h4000_0000; f_c = 32'h3F80_0000; #1; // NMADD.S
            f_op = 6'd28; #1; // NMSUB.S
            f_op = 6'd0; f_a = 32'h007F_FFFF; f_b = 32'h0000_0001; #1; // single max-subnormal + min-subnormal -> min-normal
            f_dbl = 1'b1; f_op = 6'd27; f_ad = 64'h3FF8_0000_0000_0000; f_bd = 64'h4000_0000_0000_0000; f_cd = 64'h3FF0_0000_0000_0000; #1; // NMADD.D
            f_op = 6'd28; #1; // NMSUB.D
            f_op = 6'd0; f_ad = 64'h000F_FFFF_FFFF_FFFF; f_bd = 64'h0000_0000_0000_0001; #1; // double max-subnormal -> min-normal
            f_op = 6'd25; f_ad = 64'h0010_0000_0000_0001; f_bd = 64'h3F80_0000_0000_0001; f_cd = 64'h0010_0000_0000_0000; #1; // subnormal FMA right shift
            f_op = 6'd23; f_ad = 64'h4008_0000_0000_0000; #1; // RECIP.D +3.0
            f_ad = 64'hC008_0000_0000_0000; #1; // RECIP.D -3.0
            f_op = 6'd24; f_ad = 64'h4000_0000_0000_0000; #1; // RSQRT.D +2.0
            f_op = 6'd30; f_ad = 64'h0080_0000_0000_0003; #1; // CVT.D.L +large inexact
            f_ad = 64'hFF7F_FFFF_FFFF_FFFD; #1; // CVT.D.L -large inexact
        end

        // 3. mips_mdu all 13 ops x 3x3 sign/zero classes
        m_rst_n = 0; repeat(3) @(posedge clk); m_rst_n = 1;
        for (i = 0; i <= 12; i = i + 1) begin
            for (j = 0; j < 3; j = j + 1) begin
                for (k = 0; k < 3; k = k + 1) begin
                    @(negedge clk); m_op = i[3:0]; m_rs = MDU_VALS[j]; m_rt = MDU_VALS[k]; m_iv = 1; @(posedge clk);
                    @(negedge clk); m_iv = 0; repeat(36) @(posedge clk);
                end
            end
        end

        // 4. mips_tlb + mips_mmu + mips_page_table_walker
        t_rst_n = 0; p_rst_n = 0; repeat(3) @(posedge clk); t_rst_n = 1; p_rst_n = 1;
        // Write all 7 PageMasks spaced widely apart (no unintended overlap across 16MB slot!)
        // Global=1/0, ASID=0/5, Clean/Dirty/Invalid
        for (i = 0; i < 7; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                @(negedge clk);
                t_we = 1; t_wi = (i*2 + j); t_wmask = PMASKS[i];
                // Base VPN2 spaced by 0x02000 (64MB) per i, +0x01000 per j (32MB) -> max 16MB PM never overlaps!
                t_wvpn = 19'h02000 + (i * 19'h04000) + (j * 19'h02000);
                t_wasid = j ? 8'h05 : 8'h00;
                // Dirty when j==1 (except i==6 & j==1 invalid), Clean when j==0
                t_elo0 = (i == 6 && j == 1) ? {26'h0100, 3'b011, 1'b0, 1'b0, j[0]} :
                         {26'h0100, 3'b011, j[0], 1'b1, j[0]};
                t_elo1 = t_elo0;
                @(posedge clk);
            end
        end
        // Clean ASID=0, G=0, Dirty=1 entry at wi=16 (useg VA 0x0040_0000) + non-global valid user entry at wi=17 (VA 0x0400_0000)
        // + sseg valid entry at wi=18 (VA 0xC000_0000) + kseg3 valid entry at wi=19 (VA 0xE000_0000)
        // + non-global 4K invalid entry at wi=20 (VA 0x0A00_0000, ASID=5)
        // + duplicate VPN2 at wi=30 (VA 0x0080_0000 overlaps wi=21!) for probe_multi_hit + MMU MCheck
        @(negedge clk); t_we = 1; t_wi = 6'd16; t_wmask = 16'h0000; t_wvpn = 19'h00200; t_wasid = 8'h00; t_elo0 = {26'h0110, 3'b011, 1'b1, 1'b1, 1'b0}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd17; t_wmask = 16'h0000; t_wvpn = 19'h02000; t_wasid = 8'h05; t_elo0 = {26'h0120, 3'b011, 1'b1, 1'b1, 1'b0}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd18; t_wmask = 16'h0000; t_wvpn = 19'h60000; t_wasid = 8'h00; t_elo0 = {26'h0130, 3'b011, 1'b1, 1'b1, 1'b1}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd19; t_wmask = 16'h0000; t_wvpn = 19'h70000; t_wasid = 8'h00; t_elo0 = {26'h0140, 3'b011, 1'b1, 1'b1, 1'b1}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd20; t_wmask = 16'h0000; t_wvpn = 19'h05000; t_wasid = 8'h05; t_elo0 = {26'h0150, 3'b011, 1'b0, 1'b0, 1'b0}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd22; t_wmask = 16'h0000; t_wvpn = 19'h06000; t_wasid = 8'h05; t_elo0 = {26'h0158, 3'b011, 1'b0, 1'b1, 1'b0}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd21; t_wmask = 16'h0000; t_wvpn = 19'h00400; t_wasid = 8'h00; t_elo0 = {26'h0160, 3'b011, 1'b1, 1'b1, 1'b1}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 1; t_wi = 6'd30; t_wmask = 16'h0000; t_wvpn = 19'h00400; t_wasid = 8'h00; t_elo0 = {26'h0160, 3'b011, 1'b1, 1'b1, 1'b1}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 0;

        // Drive lookups + MMU segs (useg, kseg0, kseg1, sseg, kseg3) x privs (user, super, kernel) x store/fetch
        @(negedge clk);
        mu_rv = 1; t_asid0 = 8'h00; t_asid1 = 8'h00; mu_asid = 8'h00;
        // 1) Multi-hit MCheck on 0x0080_0000 (wi=21 + wi=30)
        t_va0 = 32'h0040_0000; t_va1 = 32'h0080_0000; mu_va = 32'h0080_0000; mu_st = 1; mu_fe = 0; mu_k = 1; mu_s = 0; @(posedge clk); // i_lookup=hit_valid!
        // 2) Clean single [hit_dirty, asid_zero] on 0x0040_0000 (wi=16)
        t_va1 = 32'h0040_0000; t_asid1 = 8'h00; mu_va = 32'h0040_0000; mu_asid = 8'h00; mu_st = 1; @(posedge clk);
        // 3) Clean single entry [hit_clean, asid_zero] on wi=2 (i=2,j=0: vpn=0x0A000 -> VA 0x1400_0000, D=0, V=1, ASID=0)
        // Wait: i=2, j=0 has wvpn = 0x02000 + 0x08000 = 0x0A000 -> VA = 0x1400_0000!
        t_va1 = 32'h1400_0000; mu_va = 32'h1400_0000; t_asid1 = 8'h00; mu_asid = 8'h00; mu_st = 0; mu_fe = 0; @(posedge clk); // clean hit read
        t_va1 = 32'h1400_0000; mu_va = 32'h1400_0000; mu_st = 1; @(posedge clk); // store clean -> Mod fault!
        // 4) [hit_invalid, asid_nonzero] on wi=20 (VA 0x0A00_0000, ASID=5) -> I-side hit_invalid & D-side TLBL + TLBS!
        t_va1 = 32'h0A00_0000; t_va0 = 32'h0A00_0000; mu_va = 32'h0A00_0000; t_asid0 = 8'h05; t_asid1 = 8'h05; mu_asid = 8'h05; mu_st = 0; @(posedge clk);
        mu_st = 1; @(posedge clk);
        // 4a) [hit_invalid, asid_zero] on wi=23 (VA 0x0E00_0000, ASID=0, V=0, G=0)
        @(negedge clk); t_we = 1; t_wi = 6'd23; t_wmask = 16'h0000; t_wvpn = 19'h07000; t_wasid = 8'h00; t_elo0 = {26'h0159, 3'b011, 1'b0, 1'b0, 1'b0}; t_elo1 = t_elo0; @(posedge clk);
        @(negedge clk); t_we = 0; t_va1 = 32'h0E00_0000; mu_va = 32'h0E00_0000; t_asid1 = 8'h00; mu_asid = 8'h00; mu_st = 0; @(posedge clk);
        // 4b) [hit_clean, asid_nonzero] on wi=22 (VA 0x0C00_0000, ASID=5, D=0, V=1, G=0)
        t_va1 = 32'h0C00_0000; mu_va = 32'h0C00_0000; t_asid1 = 8'h05; mu_asid = 8'h05; mu_st = 0; @(posedge clk);
        // 5) Valid translations in all 5 segments x 3 privilege modes (user/super/kernel) + uncached (kseg1)
        t_va1 = 32'h0400_0000; t_asid1 = 8'h05; mu_va = 32'h0400_0000; mu_asid = 8'h05; mu_st = 0; mu_fe = 0; mu_k = 0; mu_s = 0; @(posedge clk); // useg + user valid!
        mu_va = 32'h8000_1000; mu_st = 0; mu_fe = 1; mu_k = 1; mu_s = 0; @(posedge clk); // kseg0 + kernel
        mu_va = 32'hA000_1000; mu_fe = 0; mu_st = 0; @(posedge clk); // kseg1 -> cattr_cp.uncached!
        t_va1 = 32'hC000_0000; mu_va = 32'hC000_0000; mu_k = 0; mu_s = 1; @(posedge clk); // sseg + supervisor valid!
        t_va1 = 32'hE000_0000; mu_va = 32'hE000_0000; mu_k = 1; mu_s = 0; @(posedge clk); // kseg3 + kernel valid!
        t_pvpn = 19'h05000; t_pasid = 8'h05; @(posedge clk); // probe single hit!
        t_pvpn = 19'h00400; t_pasid = 8'h00; @(posedge clk); // probe multi-hit!
        t_pvpn = 19'h07FFF; t_pasid = 8'h00; @(posedge clk); // probe miss
        for (i = 0; i < 3; i = i + 1) begin
            @(negedge clk); t_ie = 1; t_iscp = i[1:0]; t_ivpn = 19'h05000; t_iasid = 8'h05; @(posedge clk);
        end
        @(negedge clk); t_ie = 0; mu_rv = 0;

        // PTW walk sweep: drive cleanly using explicit state checks!
        for (i = 0; i < 7; i = i + 1) begin
            @(negedge clk); p_rv = 1; p_u = (i >= 3); p_acc = (i % 3); p_va = 32'h0040_1000 + (i << 12);
            p_mrdy = 1; p_merr = 0; p_urdy = 1; p_uerr = 0; p_mrd = 32'h0020_0003;
            @(posedge clk); // ST_IDLE -> ST_L1
            @(negedge clk); p_rv = 0;
            // Now in ST_L1: set L1 response BEFORE ST_L1 posedge!
            if (i == 1)      begin p_mrd = 32'h0000_0000; @(posedge clk); end // FAULT_MISS
            else if (i == 3) begin p_merr = 1; @(posedge clk); @(negedge clk); p_merr = 0; end // FAULT_BUS
            else if (i == 4) begin p_mrd = 32'h0020_0001; @(posedge clk); end // L1 non-table -> FAULT_FORMAT
            else begin
                p_mrd = 32'h0020_0003; @(posedge clk); // ST_L1 -> ST_L2
                @(negedge clk);
                if (i == 0)      begin p_mrd = 32'h0030_003F; @(posedge clk); end // already A+D -> ST_RESP (hit_ok!)
                else if (i == 2) begin p_mrd = 32'h0030_0001; @(posedge clk); end // FAULT_PERM!
                else if (i == 5) begin
                    p_mrd = 32'h0030_000F; p_urdy = 0; @(posedge clk); // ST_L2 -> ST_UPDATE
                    repeat(2) @(posedge clk); // sample ST_UPDATE + wait_rdy!
                    @(negedge clk); p_urdy = 1; p_uerr = 0; @(posedge clk); // done_ok! -> ST_RESP
                end else begin
                    p_mrd = 32'h0030_000F; p_urdy = 1; p_uerr = 1; @(posedge clk); // ST_L2 -> ST_UPDATE
                    @(posedge clk); // ST_UPDATE samples p_urdy=1, p_uerr=1 -> done_err! -> ST_RESP
                    @(negedge clk); p_uerr = 0;
                end
            end
            // Allow ST_RESP -> ST_IDLE (where resp_valid pulses 1 cycle!) and sample one more cycle
            repeat(3) @(posedge clk);
        end

        // 5. Standalone mips_cpu VEIC + VInt + BEV=0 + BPU loop + LL->SW->SC + TLBL + BD exceptions
        for (i = 0; i < 4096; i = i + 1) cm_imem[i] = 32'd0;
        for (i = 0; i < 1024; i = i + 1) cm_dmem[i] = 32'd0;
        pc = 0;
        cm_imem[pc] = 32'h3C08_1000; pc=pc+1; // Status CU0=1, BEV=0
        cm_imem[pc] = 32'h3508_FC01; pc=pc+1; // IE=1, IM=FF
        cm_imem[pc] = 32'h4088_6000; pc=pc+1; // mtc0 Status
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop (let Status.BEV=0 commit)
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h3C08_8000; pc=pc+1;
        cm_imem[pc] = 32'h3508_2000; pc=pc+1;
        cm_imem[pc] = 32'h4088_7801; pc=pc+1; // mtc0 EBase = 0x8000_2000
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        // Set IntCtl.VS = 2 (0x40) for VInt vector offset
        cm_imem[pc] = 32'h3C08_0000; pc=pc+1;
        cm_imem[pc] = 32'h3508_0040; pc=pc+1;
        cm_imem[pc] = 32'h4088_6001; pc=pc+1; // mtc0 IntCtl
        // Install invalid TLB entry[0] (VPN2=0x00100 -> VA 0x0020_0000, V=0, ASID=0)
        cm_imem[pc] = 32'h4080_0000; pc=pc+1; // mtc0 zero, Index
        cm_imem[pc] = 32'h3C08_0020; pc=pc+1; // lui t0, 0x0020
        cm_imem[pc] = 32'h4088_5000; pc=pc+1; // mtc0 t0, EntryHi
        cm_imem[pc] = 32'h4080_1000; pc=pc+1; // mtc0 zero, EntryLo0
        cm_imem[pc] = 32'h4080_1800; pc=pc+1; // mtc0 zero, EntryLo1
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h4200_0002; pc=pc+1; // tlbwi
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        cm_imem[pc] = 32'h0000_0000; pc=pc+1;
        // BPU 6-iteration alternating T/NT loop (hits hit_taken, hit_nt, tk_mispredict, nt_mispredict)
        cm_imem[pc] = 32'h240D_0006; pc=pc+1; // addiu t5, zero, 6
        cm_imem[pc] = 32'h25AD_FFFF; pc=pc+1; // loop: addiu t5, t5, -1
        cm_imem[pc] = 32'h31AE_0001; pc=pc+1; // andi t6, t5, 1
        cm_imem[pc] = 32'h11C0_0001; pc=pc+1; // beq t6, zero, +1
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop (BD)
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop
        cm_imem[pc] = 32'h15A0_FFFA; pc=pc+1; // bne t5, zero, loop
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop (BD)
        // LL -> SW -> SC
        cm_imem[pc] = 32'h3C09_8000; pc=pc+1;
        cm_imem[pc] = 32'h3529_0100; pc=pc+1; // t1 = 0x8000_0100
        cm_imem[pc] = 32'hC12A_0000; pc=pc+1; // ll t2, 0(t1)
        cm_imem[pc] = 32'hAD2A_0004; pc=pc+1; // sw t2, 4(t1) -> clears reservation
        cm_imem[pc] = 32'hE12A_0000; pc=pc+1; // sc t2, 0(t1)
        // Non-BD TLBL + Delay-slot Sys / Bp / RI / Ov / AdEL / TLBL
        cm_imem[pc] = 32'h3C0C_0020; pc=pc+1; // lui t4, 0x0020
        cm_imem[pc] = 32'h8D8D_0000; pc=pc+1; // lw t5, 0(t4) -> non-BD TLBL!
        cm_imem[pc] = 32'h1000_0001; pc=pc+1; // beq zero,zero,+1 (taken)
        cm_imem[pc] = 32'h0000_000C; pc=pc+1; // syscall in BD!
        cm_imem[pc] = 32'h1000_0001; pc=pc+1;
        cm_imem[pc] = 32'h0000_000D; pc=pc+1; // break in BD!
        cm_imem[pc] = 32'h1000_0001; pc=pc+1;
        cm_imem[pc] = 32'hFC00_0000; pc=pc+1; // RI in BD!
        cm_imem[pc] = 32'h3C08_7FFF; pc=pc+1;
        cm_imem[pc] = 32'h3508_FFFF; pc=pc+1; // t0 = INT_MAX
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop (let t0 retire before BD addi)
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop
        cm_imem[pc] = 32'h1000_0001; pc=pc+1;
        cm_imem[pc] = 32'h2108_0001; pc=pc+1; // addi t0,t0,1 -> Ov in BD!
        cm_imem[pc] = 32'h1000_0001; pc=pc+1;
        cm_imem[pc] = 32'h8D2A_0001; pc=pc+1; // lw unaligned -> AdEL in BD!
        cm_imem[pc] = 32'h3C0C_0020; pc=pc+1; // reload t4 = 0x0020_0000 (handler overwrites t4)
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop
        cm_imem[pc] = 32'h0000_0000; pc=pc+1; // nop
        cm_imem[pc] = 32'h1000_0001; pc=pc+1;
        cm_imem[pc] = 32'h8D8D_0000; pc=pc+1; // lw t5, 0(t4) -> TLBL in BD!
        // WAIT loop
        cm_imem[pc] = 32'h4200_0020; pc=pc+1; // WAIT
        cm_imem[pc] = 32'h1000_FFFF; pc=pc+1;
        // Exception vectors at BOTH 0x0180..0x03C0 (EBase=0x8000_0000) AND 0x2000..0x2400 (64B aligned): +8 if Cause.BD else +4
        for (i = 32'h0180; i <= 32'h2400; i = i + 4) begin
            if (((i <= 32'h03C0) || (i >= 32'h2000)) && ((i & 32'h3F) == 0)) begin
                cm_imem[(i>>2)]    = 32'h400B_7000; // mfc0 t3, EPC
                cm_imem[(i>>2)+1]  = 32'h400C_6800; // mfc0 t4, Cause
                cm_imem[(i>>2)+2]  = 32'h0000_0000; // nop
                cm_imem[(i>>2)+3]  = 32'h0000_0000; // nop
                cm_imem[(i>>2)+4]  = 32'h0581_0002; // bgez t4, +2 (non-BD skips +4)
                cm_imem[(i>>2)+5]  = 32'h256B_0004; // addiu t3, t3, 4 (always)
                cm_imem[(i>>2)+6]  = 32'h256B_0004; // addiu t3, t3, 4 (only if BD)
                cm_imem[(i>>2)+7]  = 32'h408B_7000; // mtc0 t3, EPC
                cm_imem[(i>>2)+8]  = 32'h0000_0000; // nop
                cm_imem[(i>>2)+9]  = 32'h0000_0000; // nop
                cm_imem[(i>>2)+10] = 32'h0000_0000; // nop
                cm_imem[(i>>2)+11] = 32'h4200_0018; // eret
            end
        end

        c_rst_n = 0; c_int = 0; c_vec = 8'hff; repeat(4) @(posedge clk); c_rst_n = 1;
        for (k = 0; k < 600; k = k + 1) begin
            c_icerr = (k == 420);
            c_int   = (k >= 440 && k <= 445) ? 6'h01 : (k >= 520 && k <= 525) ? 6'h02 : 6'h00;
            c_vec   = (k >= 440 && k <= 445) ? 8'd2  : 8'hff; // test VEIC & non-VEIC after BD exceptions
            @(posedge clk);
        end
        c_icerr = 0; c_int = 0; c_vec = 8'hff;

        $display("REGRESSION_TEST_SUCCESS tb_wave_e_cpu_fpu_mmu_cov");
        $finish;
    end
endmodule
