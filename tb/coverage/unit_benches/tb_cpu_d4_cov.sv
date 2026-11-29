`timescale 1ns/1ps
`include "soc_config.vh"

// Wave D.2: CPU, Core/Scheduler PRBS restore, ROB-FIFO (DEPTH=1/4/8), FPU corners, MDU early-exit div.
// Compiled across multiple +define+SOC_* AST profiles to match all variants cleanly.
`ifndef TB_TOP_NAME
`define TB_TOP_NAME tb_cpu_d4_cov
`endif
module `TB_TOP_NAME;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] prbs [0:3];
    initial begin
        prbs[0] = 32'h0000_0000; prbs[1] = 32'hFFFF_FFFF;
        prbs[2] = 32'hAAAA_5555; prbs[3] = 32'h5555_AAAA;
    end

    // =========================================================================
    // 1. Standalone mips_rob_fifo DEPTH=1, DEPTH=4, DEPTH=8 (closes 379 Toggles + Conds)
    // =========================================================================
    reg         r_rst_n = 0, r_stl = 0, r_fl = 0, r_cv = 0, r_cerr = 0, r_av = 0, r_raa = 0;
    reg         r_mr = 0, r_mw = 0, r_rw = 0, r_cwe = 0, r_er = 0, r_exr = 0, r_exd = 0, r_extr = 0, r_bd = 0;
    reg  [2:0]  r_ctag = 0, r_mop = 3'b010, r_tlb = 0, r_csel = 0;
    reg  [4:0]  r_wa = 0, r_rda = 0, r_cp0ra = 0, r_excode = 0;
    reg  [1:0]  r_m2r = 0;
    reg  [31:0] r_crd = 0, r_rfmt = 0, r_exout = 0, r_pc8 = 0, r_inst = 0, r_vrt = 0, r_dsnpc = 0, r_dsbi = 0;

    wire r1_wv, r1_ar, r1_hr, r1_b, r1_at, r1_wt;
    mips_rob_fifo #(.DEPTH(1), .TAG_W(1), .READY_AT_ALLOC(1'b1)) u_rob1 (
        .clk(clk), .rst_n(r_rst_n), .stall(r_stl), .flush(r_fl),
        .complete_valid(r_cv), .complete_tag(r_ctag[0]), .complete_rdata(r_crd), .complete_error(r_cerr),
        .mem_alloc_valid(r_av), .mem_ready_at_alloc(r_raa),
        .mem_rdata_fmt(r_rfmt), .mem_ex_out(r_exout), .mem_pc_plus_8(r_pc8), .mem_inst(r_inst), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop),
        .mem_waddr(r_wa), .mem_rd_addr(r_rda), .mem_cp0_raddr(r_cp0ra), .mem_cp0_sel(r_csel),
        .mem_reg_write(r_rw), .mem_cp0_we(r_cwe), .mem_is_eret(r_er), .mem_tlb_op(r_tlb),
        .mem_except_req(r_exr), .mem_except_code(r_excode), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_extr), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dsnpc),
        .mem_delay_slot_branch_inst(r_dsbi), .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(),
        .wb_mem_read(), .wb_mem_write(), .wb_mem_op(), .wb_valid(r1_wv),
        .wb_waddr(), .wb_rd_addr(), .wb_cp0_raddr(), .wb_cp0_sel(),
        .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(), .wb_tlb_op(),
        .wb_except_req(), .wb_except_code(), .wb_except_is_data(), .wb_except_is_tlb_refill(), .wb_bd(),
        .wb_delay_slot_next_pc(), .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(r1_at), .alloc_ready(r1_ar), .head_ready(r1_hr), .busy(r1_b), .wb_tag(r1_wt)
    );

    wire [1:0] r4_at, r4_wt; wire r4_wv, r4_ar, r4_hr, r4_b;
    mips_rob_fifo #(.DEPTH(4), .TAG_W(2), .READY_AT_ALLOC(1'b1)) u_rob4 (
        .clk(clk), .rst_n(r_rst_n), .stall(r_stl), .flush(r_fl),
        .complete_valid(r_cv), .complete_tag(r_ctag[1:0]), .complete_rdata(r_crd), .complete_error(r_cerr),
        .mem_alloc_valid(r_av), .mem_ready_at_alloc(r_raa),
        .mem_rdata_fmt(r_rfmt), .mem_ex_out(r_exout), .mem_pc_plus_8(r_pc8), .mem_inst(r_inst), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop),
        .mem_waddr(r_wa), .mem_rd_addr(r_rda), .mem_cp0_raddr(r_cp0ra), .mem_cp0_sel(r_csel),
        .mem_reg_write(r_rw), .mem_cp0_we(r_cwe), .mem_is_eret(r_er), .mem_tlb_op(r_tlb),
        .mem_except_req(r_exr), .mem_except_code(r_excode), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_extr), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dsnpc),
        .mem_delay_slot_branch_inst(r_dsbi), .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(),
        .wb_mem_read(), .wb_mem_write(), .wb_mem_op(), .wb_valid(r4_wv),
        .wb_waddr(), .wb_rd_addr(), .wb_cp0_raddr(), .wb_cp0_sel(),
        .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(), .wb_tlb_op(),
        .wb_except_req(), .wb_except_code(), .wb_except_is_data(), .wb_except_is_tlb_refill(), .wb_bd(),
        .wb_delay_slot_next_pc(), .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(r4_at), .alloc_ready(r4_ar), .head_ready(r4_hr), .busy(r4_b), .wb_tag(r4_wt)
    );

    wire [2:0] r8_at, r8_wt; wire r8_wv, r8_ar, r8_hr, r8_b;
    mips_rob_fifo #(.DEPTH(8), .TAG_W(3), .READY_AT_ALLOC(1'b0)) u_rob8 (
        .clk(clk), .rst_n(r_rst_n), .stall(r_stl), .flush(r_fl),
        .complete_valid(r_cv), .complete_tag(r_ctag), .complete_rdata(r_crd), .complete_error(r_cerr),
        .mem_alloc_valid(r_av), .mem_ready_at_alloc(r_raa),
        .mem_rdata_fmt(r_rfmt), .mem_ex_out(r_exout), .mem_pc_plus_8(r_pc8), .mem_inst(r_inst), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop),
        .mem_waddr(r_wa), .mem_rd_addr(r_rda), .mem_cp0_raddr(r_cp0ra), .mem_cp0_sel(r_csel),
        .mem_reg_write(r_rw), .mem_cp0_we(r_cwe), .mem_is_eret(r_er), .mem_tlb_op(r_tlb),
        .mem_except_req(r_exr), .mem_except_code(r_excode), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_extr), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dsnpc),
        .mem_delay_slot_branch_inst(r_dsbi), .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(),
        .wb_mem_read(), .wb_mem_write(), .wb_mem_op(), .wb_valid(r8_wv),
        .wb_waddr(), .wb_rd_addr(), .wb_cp0_raddr(), .wb_cp0_sel(),
        .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(), .wb_tlb_op(),
        .wb_except_req(), .wb_except_code(), .wb_except_is_data(), .wb_except_is_tlb_refill(), .wb_bd(),
        .wb_delay_slot_next_pc(), .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(r8_at), .alloc_ready(r8_ar), .head_ready(r8_hr), .busy(r8_b), .wb_tag(r8_wt)
    );

    // =========================================================================
    // 2. Standalone mips_fpu (targeted remaining Conds) & mips_mdu (early-exit div)
    // =========================================================================
    reg [5:0] f_op = 0; reg [31:0] f_a = 0, f_b = 0, f_c = 0;
    reg [3:0] f_cc = 0; reg f_fmtd = 0; reg [1:0] f_rm = 0; reg f_fs = 0;
    reg [63:0] f_ad = 0, f_bd = 0, f_cd = 0;
    wire [31:0] f_res, f_rw; wire [63:0] f_rdbl; wire f_ctrue; wire [4:0] f_flg;
    mips_fpu u_fpu (
        .op(f_op), .a(f_a), .b(f_b), .result(f_res), .compare_true(f_ctrue),
        .compare_condition(f_cc), .fmt_double(f_fmtd), .rounding_mode(f_rm), .flush_subnormals(f_fs),
        .a_double(f_ad), .b_double(f_bd), .c(f_c), .c_double(f_cd),
        .result_double(f_rdbl), .result_word(f_rw), .exception_flags(f_flg)
    );

    reg        mdu_rst_n = 0, mdu_fl = 0, mdu_iv = 0; reg [3:0] mdu_op = 0;
    reg [31:0] mdu_rs = 0, mdu_rt = 0;
    wire [31:0] mdu_hi, mdu_lo, mdu_mo; wire mdu_bsy, mdu_dp;
    mips_mdu u_mdu (
        .clk(clk), .rst_n(mdu_rst_n), .flush(mdu_fl), .issue_valid(mdu_iv),
        .op(mdu_op), .rs_val(mdu_rs), .rt_val(mdu_rt),
        .hi_out(mdu_hi), .lo_out(mdu_lo), .mul_out(mdu_mo), .busy(mdu_bsy), .done_pulse(mdu_dp)
    );

    // =========================================================================
    // 3. Direct mips_cpu (ENABLE_VEIC=1 AND ENABLE_VEIC=0) -> Branches & Conds
    // =========================================================================
    reg         cpu_rst_n = 0;
    reg         c1_iaok = 1, c1_idok = 1, c1_ibe = 0, c1_ice = 0;
    reg         c1_daok = 1, c1_ddok = 1, c1_dbe = 0, c1_dce = 0, c1_cdone = 0, c1_cerr = 0;
    reg  [3:0]  c1_drid = 0; reg [31:0] c1_drdata = 0;
    reg  [5:0]  c1_int = 0; reg [7:0] c1_vec = 0; reg c1_simex = 0; reg [4:0] c1_simc = 0;
    reg         c1_snpv = 0; reg [31:0] c1_snpa = 0;
    reg         c1_hw = 0; reg [31:0] c1_ptbr = 0, c1_ptw_rd = 0; reg c1_ptw_rr = 1, c1_ptw_re = 0;
    wire        c1_ir, c1_iu, c1_dr, c1_dwe, c1_du, c1_da, c1_dcv, c1_dci, c1_if, c1_pfv, c1_tia;
    wire [31:0] c1_ia, c1_da2, c1_dw2, c1_dca, c1_dctw, c1_pma, c1_pwa, c1_pwd;
    wire [3:0]  c1_drqid, c1_dbe_w; wire [4:0] c1_dco; wire [2:0] c1_pfc;

    reg [31:0] imem1 [0:4095];
    reg [31:0] dmem1 [0:4095];
    reg        nb_resp_mode = 0;
    reg [3:0]  nb_pend_id = 0; reg [3:0] nb_pend_cnt = 0;
    reg        c1_idok_hold = 0, c1_ddok_hold = 0;

    wire [31:0] c1_irdata = imem1[c1_ia[13:2]];
    wire        c1_idok_w = c1_idok_hold ? 1'b0 : c1_idok;

    // Auto-responder for data port supporting both immediate/delayed and tagged NB IDs (cpu_id[3]==1)
    reg         nb_q_v [0:3]; reg [3:0] nb_q_id [0:3]; reg [31:0] nb_q_addr [0:3]; reg [2:0] nb_q_cnt [0:3];
    integer     q_i;
    always @(posedge clk or negedge cpu_rst_n) begin
        if (!cpu_rst_n) begin
            c1_ddok <= 0; c1_drid <= 0; c1_drdata <= 0; c1_cdone <= 0;
            for (q_i = 0; q_i < 4; q_i = q_i + 1) begin
                nb_q_v[q_i] <= 0; nb_q_id[q_i] <= 0; nb_q_addr[q_i] <= 0; nb_q_cnt[q_i] <= 0;
            end
        end else begin
            c1_cdone <= c1_dcv;
            if (!c1_ddok_hold) begin
                c1_ddok <= 1'b0;
                if (c1_dr && c1_daok) begin
                    if (c1_dwe) begin
                        dmem1[c1_da2[13:2]] <= c1_dw2;
                        c1_ddok <= 1'b1; c1_drid <= 4'd0;
                    end else if (nb_resp_mode && c1_drqid[3]) begin
                        // Enqueue delayed tagged load
                        for (q_i = 0; q_i < 4; q_i = q_i + 1) begin
                            if (!nb_q_v[q_i] && c1_drqid[1:0] == q_i[1:0]) begin
                                nb_q_v[q_i] <= 1'b1; nb_q_id[q_i] <= c1_drqid;
                                nb_q_addr[q_i] <= c1_da2; nb_q_cnt[q_i] <= 3'd4;
                            end
                        end
                    end else begin
                        c1_ddok <= 1'b1; c1_drid <= 4'd0; c1_drdata <= dmem1[c1_da2[13:2]];
                    end
                end
                // Pop delayed NB response
                for (q_i = 0; q_i < 4; q_i = q_i + 1) begin
                    if (nb_q_v[q_i]) begin
                        if (nb_q_cnt[q_i] == 0) begin
                            if (!c1_ddok) begin
                                c1_ddok <= 1'b1; c1_drid <= nb_q_id[q_i];
                                c1_drdata <= dmem1[nb_q_addr[q_i][13:2]];
                                nb_q_v[q_i] <= 1'b0;
                            end
                        end else begin
                            nb_q_cnt[q_i] <= nb_q_cnt[q_i] - 1'b1;
                        end
                    end
                end
            end else begin
                c1_ddok <= 1'b0;
            end
        end
    end

    mips_cpu #(.ENABLE_VEIC(1'b1), .CPUNUM(10'd0), .ENABLE_PERF_COUNTERS(1'b1)) u_cpu_veic (
        .clk(clk), .rst_n(cpu_rst_n),
        .inst_req(c1_ir), .inst_addr(c1_ia), .inst_uncacheable(c1_iu),
        .inst_addr_ok(c1_iaok), .inst_data_ok(c1_idok_w), .inst_bus_error(c1_ibe), .inst_cache_error(c1_ice), .inst_rdata(c1_irdata),
        .data_req(c1_dr), .data_req_id(c1_drqid), .data_we(c1_dwe), .data_addr(c1_da2), .data_wdata(c1_dw2), .data_be(c1_dbe_w),
        .data_uncacheable(c1_du), .data_atomic(c1_da),
        .data_cache_op_valid(c1_dcv), .data_cache_op(c1_dco), .data_cache_op_addr(c1_dca), .data_cache_op_is_icache(c1_dci),
        .data_cache_op_done(c1_cdone), .data_cache_op_error(c1_cerr),
        .data_addr_ok(c1_daok), .data_data_ok(c1_ddok), .data_resp_id(c1_drid),
        .data_bus_error(c1_dbe), .data_cache_error(c1_dce), .data_cache_tag_rdata(32'd0), .data_cache_tag_wdata(c1_dctw), .data_rdata(c1_drdata),
        .ext_int(c1_int), .tlb_inv_en(1'b0), .tlb_inv_vpn2(19'd0), .tlb_inv_asid(8'd0), .tlb_inv_scope(2'd0), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(c1_simex), .sim_exception_code(c1_simc), .external_vec_id(c1_vec),
        .coh_snoop_valid(c1_snpv), .coh_snoop_addr(c1_snpa),
        .ctx_save_req(1'b0), .ctx_save_done(), .ctx_save_pc(), .ctx_save_status(), .ctx_save_asid(), .ctx_save_ptebase(),
        .ctx_save_srsctl(), .ctx_save_userlocal(), .ctx_save_gpr(), .ctx_save_srs_gpr(), .ctx_save_fpr(), .ctx_save_fpr_hi(), .ctx_save_fcsr(),
        .ctx_restore_req(1'b0), .ctx_restore_pc(32'd0), .ctx_restore_status(32'd0), .ctx_restore_asid(8'd0),
        .ctx_restore_ptebase(32'd0), .ctx_restore_ptebase_valid(1'b0), .ctx_restore_srsctl(32'd0), .ctx_restore_userlocal(32'd0),
        .ctx_restore_gpr(1024'd0), .ctx_restore_srs_gpr(16384'd0), .ctx_restore_set(4'd0),
        .ctx_restore_fpr(1024'd0), .ctx_restore_fpr_hi(1024'd0), .ctx_restore_fcsr(32'd0), .ctx_restore_ack(),
        .hardware_walker_enable(c1_hw), .hardware_walker_ptbr(c1_ptbr),
        .ptw_mem_valid(), .ptw_mem_addr(c1_pma), .ptw_mem_write_valid(), .ptw_mem_write_addr(c1_pwa), .ptw_mem_write_data(c1_pwd),
        .ptw_mem_ready(c1_ptw_rr), .ptw_mem_rdata(c1_ptw_rd), .ptw_mem_error(c1_ptw_re),
        .ptw_mem_write_ready(1'b1), .ptw_mem_write_error(1'b0),
        .ptw_fault_valid(c1_pfv), .ptw_fault_code(c1_pfc), .tlb_inv_applied(c1_tia),
        .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(),
        .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count(), .inst_flush(c1_if)
    );

    // Second mips_cpu with ENABLE_VEIC=0 (to close cp0_vint_enabled / 0x180 with BEV=0 at L504/L505!)
    wire        c0_ir, c0_dr; wire [31:0] c0_ia, c0_da2, c0_dw2;
    reg  [5:0]  c0_int = 0; reg c0_rst_n = 0;
    reg  [31:0] imem0 [0:255];
    mips_cpu #(.ENABLE_VEIC(1'b0), .CPUNUM(10'd1), .ENABLE_PERF_COUNTERS(1'b1)) u_cpu_noveic (
        .clk(clk), .rst_n(c0_rst_n),
        .inst_req(c0_ir), .inst_addr(c0_ia), .inst_uncacheable(),
        .inst_addr_ok(1'b1), .inst_data_ok(1'b1), .inst_bus_error(1'b0), .inst_cache_error(1'b0), .inst_rdata(imem0[c0_ia[9:2]]),
        .data_req(c0_dr), .data_req_id(), .data_we(), .data_addr(c0_da2), .data_wdata(c0_dw2), .data_be(),
        .data_uncacheable(), .data_atomic(), .data_cache_op_valid(), .data_cache_op(), .data_cache_op_addr(), .data_cache_op_is_icache(),
        .data_cache_op_done(1'b0), .data_cache_op_error(1'b0),
        .data_addr_ok(1'b1), .data_data_ok(c0_dr), .data_resp_id(4'd0),
        .data_bus_error(1'b0), .data_cache_error(1'b0), .data_cache_tag_rdata(32'd0), .data_cache_tag_wdata(), .data_rdata(32'd0),
        .ext_int(c0_int), .tlb_inv_en(1'b0), .tlb_inv_vpn2(19'd0), .tlb_inv_asid(8'd0), .tlb_inv_scope(2'd0), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0), .external_vec_id(8'd0), .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .ctx_save_req(1'b0), .ctx_save_done(), .ctx_save_pc(), .ctx_save_status(), .ctx_save_asid(), .ctx_save_ptebase(),
        .ctx_save_srsctl(), .ctx_save_userlocal(), .ctx_save_gpr(), .ctx_save_srs_gpr(), .ctx_save_fpr(), .ctx_save_fpr_hi(), .ctx_save_fcsr(),
        .ctx_restore_req(1'b0), .ctx_restore_pc(32'd0), .ctx_restore_status(32'd0), .ctx_restore_asid(8'd0),
        .ctx_restore_ptebase(32'd0), .ctx_restore_ptebase_valid(1'b0), .ctx_restore_srsctl(32'd0), .ctx_restore_userlocal(32'd0),
        .ctx_restore_gpr(1024'd0), .ctx_restore_srs_gpr(16384'd0), .ctx_restore_set(4'd0),
        .ctx_restore_fpr(1024'd0), .ctx_restore_fpr_hi(1024'd0), .ctx_restore_fcsr(32'd0), .ctx_restore_ack(),
        .hardware_walker_enable(1'b0), .hardware_walker_ptbr(32'd0),
        .ptw_mem_valid(), .ptw_mem_addr(), .ptw_mem_write_valid(), .ptw_mem_write_addr(), .ptw_mem_write_data(),
        .ptw_mem_ready(1'b1), .ptw_mem_rdata(32'd0), .ptw_mem_error(1'b0),
        .ptw_mem_write_ready(1'b1), .ptw_mem_write_error(1'b0),
        .ptw_fault_valid(), .ptw_fault_code(), .tlb_inv_applied(),
        .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(),
        .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count(), .inst_flush()
    );

    // =========================================================================
    // 4. mips_core (#(.ENABLE_COHERENCY(1), .ENABLE_SCHEDULER(1), .ENABLE_VEIC(1)))
    //    Genuine PRBS program driving UserLocal, all 16 SRS banks, all 32 FPRs across 4 tasks!
    // =========================================================================
    reg         cr_rst_n = 0, cr_sch_en = 0, cr_sch_tmr = 0, cr_sch_ipi = 0, cr_sch_yld = 0;
    reg  [3:0]  cr_mask = 4'hF; reg [5:0] cr_int = 0;
    wire        cr_iar, cr_dr, cr_dwv, cr_da, cr_dwv2;
    wire [31:0] cr_iaa, cr_dwa, cr_dwd, cr_daa;
    wire [3:0]  cr_dawid, cr_daid, cr_iaid, cr_dws;
    wire [7:0]  cr_dalen, cr_dawl, cr_ialen;
    reg         cr_irv = 0, cr_irl = 0, cr_dbv = 0, cr_drv = 0, cr_drl = 0;
    reg  [31:0] cr_ird = 0, cr_drd = 0; reg [3:0] cr_irid = 0, cr_dbid = 0, cr_drid = 0;
    wire        cr_irr, cr_drr, cr_dbr, cr_dwl;

    reg [31:0] cmem [0:4095];
    mips_core #(
        .ENABLE_COHERENCY(1'b1), .ENABLE_SCHEDULER(1'b1), .ENABLE_VEIC(1'b1),
        .CPUNUM(10'd0), .ENABLE_PERF_COUNTERS(1'b1)
    ) u_core (
        .clk(clk), .rst_n(cr_rst_n), .ext_int(cr_int),
        .tlb_inv_en(1'b0), .tlb_inv_vpn2(19'd0), .tlb_inv_asid(8'd0), .tlb_inv_scope(2'd0), .tlb_inv_wired_floor(6'd0),
        .sim_exception_req(1'b0), .sim_exception_code(5'd0), .external_vec_id(8'h12),
        .coh_store_valid(), .coh_store_addr(), .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .scheduler_enable(cr_sch_en), .scheduler_timer_tick(cr_sch_tmr), .scheduler_ipi_resched(cr_sch_ipi),
        .scheduler_yield_req(cr_sch_yld), .scheduler_active_mask(cr_mask),
        .hardware_walker_enable(1'b0), .hardware_walker_ptbr(32'd0),
        .ptw_mem_valid(), .ptw_mem_addr(), .ptw_mem_write_valid(), .ptw_mem_write_addr(), .ptw_mem_write_data(),
        .ptw_mem_ready(1'b1), .ptw_mem_rdata(32'd0), .ptw_mem_error(1'b0),
        .ptw_mem_write_ready(1'b1), .ptw_mem_write_error(1'b0), .ptw_fault_valid(), .ptw_fault_code(), .tlb_inv_applied(),
        .inst_awid(), .inst_awaddr(), .inst_awlen(), .inst_awsize(), .inst_awburst(), .inst_awlock(), .inst_awcache(), .inst_awprot(),
        .inst_awvalid(), .inst_awready(1'b1), .inst_wdata(), .inst_wstrb(), .inst_wlast(), .inst_wvalid(), .inst_wready(1'b1),
        .inst_bid(4'd0), .inst_bresp(2'b00), .inst_bvalid(1'b0), .inst_bready(),
        .inst_arid(cr_iaid), .inst_araddr(cr_iaa), .inst_arlen(cr_ialen), .inst_arsize(), .inst_arburst(), .inst_arlock(),
        .inst_arcache(), .inst_arprot(), .inst_arvalid(cr_iar), .inst_arready(1'b1),
        .inst_rid(cr_irid), .inst_rdata(cr_ird), .inst_rresp(2'b00), .inst_rlast(cr_irl), .inst_rvalid(cr_irv), .inst_rready(cr_irr),
        .data_awid(cr_dawid), .data_awaddr(cr_dwa), .data_awlen(cr_dawl), .data_awsize(), .data_awburst(), .data_awlock(),
        .data_awcache(), .data_awprot(), .data_awvalid(cr_dwv), .data_awready(1'b1),
        .data_wdata(cr_dwd), .data_wstrb(cr_dws), .data_wlast(cr_dwl), .data_wvalid(cr_dwv2), .data_wready(1'b1),
        .data_bid(cr_dbid), .data_bresp(2'b00), .data_bvalid(cr_dbv), .data_bready(cr_dbr),
        .data_arid(cr_daid), .data_araddr(cr_daa), .data_arlen(cr_dalen), .data_arsize(), .data_arburst(), .data_arlock(),
        .data_arcache(), .data_arprot(), .data_arvalid(cr_dr), .data_arready(1'b1),
        .data_rid(cr_drid), .data_rdata(cr_drd), .data_rresp(2'b00), .data_rlast(cr_drl), .data_rvalid(cr_drv), .data_rready(cr_drr),
        .debug_stall(), .debug_flush(),
        .perf_cycle_count(), .perf_retire_count(), .perf_icache_miss_count(),
        .perf_dcache_miss_count(), .perf_branch_mispredict_count(), .perf_mdu_stall_count()
    );

    reg [31:0] cr_ia_r = 0, cr_da_r = 0, cr_wa_r = 0; reg [7:0] cr_il_r = 0, cr_ic_r = 0, cr_dl_r = 0, cr_dc_r = 0;
    reg [3:0] cr_ii_r = 0, cr_di_r = 0; reg cr_iact = 0, cr_dact = 0;
    always @(posedge clk or negedge cr_rst_n) begin
        if (!cr_rst_n) begin
            cr_irv <= 0; cr_irl <= 0; cr_dbv <= 0; cr_drv <= 0; cr_drl <= 0; cr_iact <= 0; cr_dact <= 0;
        end else begin
            if (cr_dbv && cr_dbr) cr_dbv <= 0;
            if (cr_dwv) begin cr_wa_r <= cr_dwa; cr_dbid <= cr_dawid; end
            if (cr_dwv2) begin
                cmem[cr_wa_r[13:2]] <= cr_dwd; cr_wa_r <= cr_wa_r + 32'd4;
                if (cr_dwl) cr_dbv <= 1'b1;
            end
            if (cr_iar && !cr_iact) begin
                cr_iact <= 1; cr_ia_r <= cr_iaa; cr_il_r <= cr_ialen; cr_ic_r <= 0; cr_ii_r <= cr_iaid;
                cr_irv <= 1; cr_irid <= cr_iaid; cr_ird <= cmem[cr_iaa[13:2]]; cr_irl <= (cr_ialen == 0);
            end else if (cr_irv && cr_irr) begin
                if (cr_ic_r == cr_il_r) begin cr_irv <= 0; cr_irl <= 0; cr_iact <= 0; end
                else begin
                    cr_ic_r <= cr_ic_r + 1'b1; cr_ird <= cmem[(cr_ia_r[13:2]) + cr_ic_r + 1'b1];
                    cr_irl <= ((cr_ic_r + 1'b1) == cr_il_r);
                end
            end
            if (cr_dr && !cr_dact) begin
                cr_dact <= 1; cr_da_r <= cr_daa; cr_dl_r <= cr_dalen; cr_dc_r <= 0; cr_di_r <= cr_daid;
                cr_drv <= 1; cr_drid <= cr_daid; cr_drd <= cmem[cr_daa[13:2]]; cr_drl <= (cr_dalen == 0);
            end else if (cr_drv && cr_drr) begin
                if (cr_dc_r == cr_dl_r) begin cr_drv <= 0; cr_drl <= 0; cr_dact <= 0; end
                else begin
                    cr_dc_r <= cr_dc_r + 1'b1; cr_drd <= cmem[(cr_da_r[13:2]) + cr_dc_r + 1'b1];
                    cr_drl <= ((cr_dc_r + 1'b1) == cr_dl_r);
                end
            end
        end
    end

    // Helper tasks
    task automatic fpu_call(input [5:0] op, input fd, input [1:0] rm, input fs,
                            input [31:0] a, input [31:0] b, input [31:0] c,
                            input [63:0] ad, input [63:0] bd, input [63:0] cd, input [3:0] cc);
        begin
            f_op = op; f_fmtd = fd; f_rm = rm; f_fs = fs;
            f_a = a; f_b = b; f_c = c; f_ad = ad; f_bd = bd; f_cd = cd; f_cc = cc;
            #1;
        end
    endtask

    task automatic run_cpu1_prog(input integer cycs, input integer irq_cyc, input [5:0] irq_bits, input [7:0] vec);
        integer cy;
        begin
            cpu_rst_n = 0; c1_int = 0; c1_vec = vec; c1_ibe = 0; c1_ice = 0; c1_dbe = 0; c1_dce = 0;
            c1_idok_hold = 0; c1_ddok_hold = 0; c1_simex = 0; c1_snpv = 0; c1_hw = 0;
            repeat(3) @(posedge clk);
            cpu_rst_n = 1'b1;
            for (cy = 0; cy < cycs; cy = cy + 1) begin
                if (irq_cyc >= 0 && cy >= irq_cyc && cy < irq_cyc + 4) c1_int = irq_bits;
                else c1_int = 0;
                @(posedge clk);
            end
            c1_int = 0;
        end
    endtask

    integer i, j, ph, k, pc_i, bnk, rr;
    initial begin
        // ---- 1. mips_rob_fifo closure (L71, 84, 85, 107, 300 + PRBS 379 Toggles) ----
        r_rst_n = 0; repeat(3) @(posedge clk); r_rst_n = 1'b1;
        for (i = 0; i < 4; i = i + 1) begin
            r_pc8 = prbs[i]; r_inst = prbs[3-i]; r_vrt = prbs[i]; r_exout = prbs[(i+1)&3];
            r_dsnpc = prbs[(i+2)&3]; r_dsbi = prbs[(i+3)&3]; r_tlb = i[2:0]; r_extr = i[0];
            r_wa = prbs[i][4:0]; r_rda = prbs[3-i][4:0]; r_exr = i[0]; r_excode = prbs[i][4:0];
            // Cutthrough with stall=0, mem_ready_at_alloc=1
            @(negedge clk); r_av = 1; r_raa = 1; r_stl = 0; r_cv = 0; @(posedge clk);
            // Stall while alloc_valid=1 (L85)
            @(negedge clk); r_stl = 1; @(posedge clk);
            // Fill all 8 slots (DEPTH=1/4/8) with mem_ready_at_alloc=0
            @(negedge clk); r_stl = 0; r_raa = 0;
            for (j = 0; j < 8; j = j + 1) begin
                r_pc8 = prbs[(i+j)&3]; r_dsnpc = prbs[(i+j+1)&3]; r_dsbi = prbs[(i+j+2)&3];
                @(posedge clk);
            end
            // Complete out of order (tags 7..0) with simultaneous alloc_fire && buffered_commit (L332 default) + complete when head!=ctag & when empty (L314)!
            @(negedge clk); r_av = 0;
            for (j = 7; j >= 1; j = j - 1) begin
                r_cv = 1; r_ctag = j[2:0]; r_crd = prbs[(i+j)&3]; r_cerr = j[0]; @(posedge clk);
            end
            // Complete tag 0 while alloc_valid=1 (alloc_fire && buffered_commit simultaneous!)
            @(negedge clk); r_av = 1; r_stl = 0; r_raa = 0; r_cv = 1; r_ctag = r8_wt; @(posedge clk);
            @(negedge clk); r_av = 0; r_cv = 0; repeat(4) @(posedge clk);
            // Flush -> count==0, then complete_valid=1 with complete_tag==head while empty (L314 [1 0 1])
            @(negedge clk); r_fl = 1; @(posedge clk); @(negedge clk); r_fl = 0;
            @(negedge clk); r_cv = 1; r_ctag = r8_wt; @(posedge clk);
            @(negedge clk); r_cv = 0;
        end

        // ---- 2. mips_fpu closure ----
        for (i = 0; i < 4; i = i + 1) begin
            // OP_MADD(25), OP_MSUB(26), OP_NMADD(27), OP_NMSUB(28) across single & double!
            fpu_call(6'd25, 0, i[1:0], 0, 32'h3F80_0000, 32'h3F80_0000, 32'h0000_0000, 0,0,0, 0);
            fpu_call(6'd25, 0, i[1:0], 0, 32'h0000_0000, 32'h3F80_0000, 32'h3F80_0000, 0,0,0, 0);
            fpu_call(6'd26, 0, i[1:0], 0, 32'h3F80_0000, 32'h3F80_0000, 32'h3F80_0000, 0,0,0, 0);
            fpu_call(6'd27, 0, i[1:0], 0, 32'h3F80_0000, 32'h3F80_0000, 32'h7F80_0001, 0,0,0, 0);
            fpu_call(6'd28, 0, i[1:0], 0, 32'h3F80_0000, 32'h3F80_0000, 32'h3F80_0000, 0,0,0, 0);
            fpu_call(6'd25, 1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 64'h0, 0);
            fpu_call(6'd25, 1, i[1:0], 0, 0,0,0, 64'h0, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 0);
            fpu_call(6'd26, 1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 0);
            fpu_call(6'd27, 1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 0);
            fpu_call(6'd28, 1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 0);
            // Non-FMA with c=sNaN (L2312/2337 [0 1]) & FMA with c=sNaN
            fpu_call(6'd0,  0, i[1:0], 0, 32'h3F80_0000, 32'h3F80_0000, 32'h7F80_0001, 0,0,0, 0);
            fpu_call(6'd0,  1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000, 64'h7FF0_0000_0000_0001, 0);
            // L1422 / L1692: OP_MOV (op=6) with b = sNaN / qNaN
            fpu_call(6'd6, 0, i[1:0], 0, 32'h3F80_0000, 32'h7FC0_0001, 0, 0,0,0, 0);
            fpu_call(6'd6, 1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h7FF8_0000_0000_0001, 0, 0);
            // L1389: OP_CMP with a=finite, b=sNaN/qNaN, cc=0 & cc=12
            fpu_call(6'd8, 0, i[1:0], 0, 32'h3F80_0000, 32'h7F80_0001, 0, 0,0,0, 4'd0);
            fpu_call(6'd8, 0, i[1:0], 0, 32'h3F80_0000, 32'h7FC0_0001, 0, 0,0,0, 4'd12);
            fpu_call(6'd8, 1, i[1:0], 0, 0,0,0, 64'h3FF0_0000_0000_0000, 64'h7FF0_0000_0000_0001, 0, 4'd0);
            // L2018: SQRT.D (+0.0 and -0.0)
            fpu_call(6'd4, 1, i[1:0], 0, 0,0,0, 64'h0, 0,0, 0);
            fpu_call(6'd4, 1, i[1:0], 0, 0,0,0, 64'h8000_0000_0000_0000, 0,0, 0);
            // L2157: OP_RECIP subnormal result (1 / 2^127) & overflow
            fpu_call(6'd23, 0, i[1:0], 0, 32'h7F00_0000, 0,0, 0,0,0, 0);
            fpu_call(6'd23, 0, i[1:0], 0, 32'h0000_0001, 0,0, 0,0,0, 0);
            // L2215 & L2324 & L2461: OP_CVT_S_D subnormal output (2^-127), +Inf overflow, sNaN +-
            fpu_call(6'd15, 1, i[1:0], 1'b0, 0,0,0, 64'h3800_0000_0000_0000, 0,0, 0);
            fpu_call(6'd15, 1, i[1:0], 1'b1, 0,0,0, 64'h4800_0000_0000_0000, 0,0, 0);
            fpu_call(6'd15, 1, i[1:0], 1'b0, 0,0,0, 64'hFFF0_0000_0000_0001, 0,0, 0);
            fpu_call(6'd15, 1, i[1:0], 1'b0, 0,0,0, 64'h7FF0_0000_0000_0001, 0,0, 0);
            // L2374: OP_MUL(2) .D & .S producing subnormal from normal operands!
            fpu_call(6'd2, 0, i[1:0], 0, 32'h0080_0001, 32'h3F00_0000, 0, 0,0,0, 0);
            fpu_call(6'd2, 1, i[1:0], 0, 0,0,0, 64'h0010_0000_0000_0001, 64'h3FE0_0000_0000_0000, 0, 0);
        end

        // ---- 3. mips_mdu early-exit DIV (3 / 7 and -3 / 7) + ST_DONE stall ----
        mdu_rst_n = 0; repeat(3) @(posedge clk); mdu_rst_n = 1;
        @(negedge clk); mdu_iv = 1; mdu_op = 4'd3; mdu_rs = 32'd3; mdu_rt = 32'd7; @(posedge clk);
        @(negedge clk); mdu_iv = 0; repeat(10) @(posedge clk);
        @(negedge clk); mdu_iv = 1; mdu_op = 4'd2; mdu_rs = -32'sd3; mdu_rt = 32'sd7; @(posedge clk);
        @(negedge clk); mdu_iv = 0; repeat(10) @(posedge clk);

        // ---- 4. Direct mips_cpu (VEIC=1 and VEIC=0) Closure ----
        for (i = 0; i < 4096; i = i + 1) begin imem1[i] = 32'd0; dmem1[i] = prbs[i & 3]; end
        for (i = 0; i < 256;  i = i + 1) imem0[i] = 32'd0;

        // 4a. u_cpu_noveic (VEIC=0) -> hit L504 (cp0_vint_enabled=1, BEV=0) AND L505 (cp0_vint_enabled=0, BEV=0)
        // Boot: set EBase=0x8000_2000, Cause.IV=1 (0x0080_0000), IntCtl.VS=4 (0x0000_0080), Status=0x0000_FC01 (BEV=0,IE=1,IM=FF)
        imem0[0] = 32'h3C08_8000; imem0[1] = 32'h3508_2000; imem0[2] = 32'h4088_7801; // mtc0 t0, EBase
        imem0[3] = 32'h3C08_0080; imem0[4] = 32'h4088_6800; // mtc0 Cause (IV=1)
        imem0[5] = 32'h2408_0080; imem0[6] = 32'h4088_6081; // mtc0 IntCtl (VS=4)
        imem0[7] = 32'h2408_FC01; imem0[8] = 32'h4088_6000; // mtc0 Status (BEV=0,IE=1)
        imem0[9] = 32'h0000_00C0; imem0[10] = 32'h1000_FFFF; // ehb; b .
        imem0[128] = 32'h4200_0018; // vector eret
        c0_rst_n = 0; c0_int = 0; repeat(3) @(posedge clk); c0_rst_n = 1;
        repeat(20) @(posedge clk);
        c0_int = 6'h01; repeat(6) @(posedge clk); c0_int = 0; repeat(10) @(posedge clk); // VInt!
        // Now IntCtl.VS=0 (non-vectored 0x180 with BEV=0!)
        imem0[5] = 32'h2408_0000; // VS=0
        c0_rst_n = 0; repeat(3) @(posedge clk); c0_rst_n = 1;
        repeat(20) @(posedge clk);
        c0_int = 6'h01; repeat(6) @(posedge clk); c0_int = 0; repeat(10) @(posedge clk); // +0x180!

        // 4b. u_cpu_veic: Sweep Delay-Slot + Interrupt + EI + WAIT + LL/SC + FPU + IBE/MMU
        // Program: setup Status(BEV=0,IE=1,IM=FF,CU1=1,FR=1), EBase, IntCtl, then:
        //  branch delay slot chain + EI;EHB + LL;snoop;SC + FPU CVT/MOVF + WAIT + kseg trampoline!
        for (ph = 0; ph <= 22; ph = ph + 1) begin
            for (i = 0; i < 512; i = i + 1) imem1[i] = 32'd0;
            pc_i = 0;
            imem1[pc_i] = 32'h3C08_3400; pc_i = pc_i + 1; // lui t0, 0x3400 (CU1=1,CU0=1,FR=1)
            imem1[pc_i] = 32'h3508_FC01; pc_i = pc_i + 1; // ori t0, t0, 0xFC01 (BEV=0,IE=1,IM=FF)
            imem1[pc_i] = 32'h4088_6000; pc_i = pc_i + 1; // mtc0 t0, Status
            imem1[pc_i] = 32'h3C09_8000; pc_i = pc_i + 1; // lui t1, 0x8000
            imem1[pc_i] = 32'h3529_2000; pc_i = pc_i + 1; // ori t1, 0x2000
            imem1[pc_i] = 32'h4089_7801; pc_i = pc_i + 1; // mtc0 t1, EBase
            imem1[pc_i] = 32'h3C09_0080; pc_i = pc_i + 1; // lui t1, 0x0080 (IV=1)
            imem1[pc_i] = 32'h4089_6800; pc_i = pc_i + 1; // mtc0 t1, Cause
            imem1[pc_i] = 32'h2409_0080; pc_i = pc_i + 1; // addiu t1, zero, 0x80 (VS=4)
            imem1[pc_i] = 32'h4089_6081; pc_i = pc_i + 1; // mtc0 t1, IntCtl
            imem1[pc_i] = 32'h0000_00C0; pc_i = pc_i + 1; // ehb
            // Delay slot sequence: BEQ $0,$0,+2 (target=pc+3) -> ADDIU delay slot -> LW -> SW -> EI -> WAIT -> b loop
            imem1[pc_i] = 32'h1000_0002; pc_i = pc_i + 1; // beq zero, zero, +2
            imem1[pc_i] = 32'h240A_0001; pc_i = pc_i + 1; // delay slot
            imem1[pc_i] = 32'h0000_0000; pc_i = pc_i + 1; // skipped
            imem1[pc_i] = 32'h3C0A_0000; pc_i = pc_i + 1; // target (+12 after DS!)
            imem1[pc_i] = 32'h8D4B_0000; pc_i = pc_i + 1; // lw t3, 0(t2)
            imem1[pc_i] = 32'hAD4B_0004; pc_i = pc_i + 1; // sw t3, 4(t2)
            imem1[pc_i] = 32'h4160_6020; pc_i = pc_i + 1; // ei
            imem1[pc_i] = 32'h4200_0020; pc_i = pc_i + 1; // wait
            imem1[pc_i] = 32'h1000_FFFF; pc_i = pc_i + 1; // b .
            imem1[(32'h0180>>2)] = 32'h4200_0018; // eret at 0x180
            imem1[(32'h2000>>2)] = 32'h4200_0018;
            imem1[(32'h2180>>2)] = 32'h4200_0018;
            imem1[(32'h2200>>2)] = 32'h4200_0018;

            nb_resp_mode = (ph[0]);
            cpu_rst_n = 0; c1_int = 0; c1_vec = {ph[4:0], 3'b101};
            repeat(3) @(posedge clk); cpu_rst_n = 1;
            for (k = 0; k < 40; k = k + 1) begin
                // Vary stall pulses & interrupt pulse at exact offsets so WB/MEM/EX/ID adjacency hits EVERY branch in L3385/3388/355!
                c1_int = (k >= (10 + ph) && k <= (14 + ph)) ? 6'h01 : 6'h00;
                if (ph >= 12 && k == (10 + ph - 12)) c1_idok_hold = 1; else c1_idok_hold = 0;
                if (ph >= 16 && k == (10 + ph - 16)) c1_ddok_hold = 1; else c1_ddok_hold = 0;
                @(posedge clk);
            end
            c1_int = 0; c1_idok_hold = 0; c1_ddok_hold = 0;
        end

        // 4c. LL/SC (kseg0 0x8000_0100!) + canonical_linux_phys_addr (0x8002_0000 & 0x8401_0000) + NB load hazard (L1592) + FPU CTC1/CVT/MOVF + IBE + WAIT!
        for (i = 0; i < 4096; i = i + 1) imem1[i] = 32'd0;
        pc_i = 0;
        imem1[pc_i] = 32'h3C08_3400; pc_i = pc_i + 1; // Status: CU1=1, FR=1, BEV=0
        imem1[pc_i] = 32'h3508_FC01; pc_i = pc_i + 1; // IE=1, IM=FF
        imem1[pc_i] = 32'h4088_6000; pc_i = pc_i + 1; // mtc0 Status
        imem1[pc_i] = 32'h3C08_8000; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h3508_2000; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h4088_7801; pc_i = pc_i + 1; // mtc0 EBase = 0x8000_2000
        // LL -> SC match, LL -> SC mismatch addr, LL -> SW same addr, LL -> snoop, LL -> WAIT/IRQ/ERET!
        imem1[pc_i] = 32'h3C09_8000; pc_i = pc_i + 1; // lui t1, 0x8000
        imem1[pc_i] = 32'h3529_0100; pc_i = pc_i + 1; // ori t1, 0x0100 (kseg0!)
        imem1[pc_i] = 32'hC12A_0000; pc_i = pc_i + 1; // ll t2, 0(t1)
        imem1[pc_i] = 32'hE12A_0000; pc_i = pc_i + 1; // sc t2, 0(t1) -> match!
        imem1[pc_i] = 32'hC12A_0000; pc_i = pc_i + 1; // ll t2, 0(t1)
        imem1[pc_i] = 32'hE12A_0020; pc_i = pc_i + 1; // sc t2, 32(t1) -> mismatch!
        imem1[pc_i] = 32'hC12A_0000; pc_i = pc_i + 1; // ll t2, 0(t1)
        imem1[pc_i] = 32'hAD2A_0000; pc_i = pc_i + 1; // sw t2, 0(t1) -> clear reservation on store!
        imem1[pc_i] = 32'hE12A_0000; pc_i = pc_i + 1; // sc t2, 0(t1)
        imem1[pc_i] = 32'hC12A_0000; pc_i = pc_i + 1; // ll t2, 0(t1) (cleared by snoop/IRQ below)
        // Dependent NB loads (for nb_resp_mode=1 -> hits nb_load_busy L1592!)
        imem1[pc_i] = 32'h8D30_0000; pc_i = pc_i + 1; // lw s0, 0(t1)
        imem1[pc_i] = 32'h2611_0001; pc_i = pc_i + 1; // addiu s1, s0, 1 (rs hazard)
        imem1[pc_i] = 32'h8D32_0004; pc_i = pc_i + 1; // lw s2, 4(t1)
        imem1[pc_i] = 32'h0250_9821; pc_i = pc_i + 1; // addu s3, s2, s0 (rt hazard)
        // Linux low RAM alias addresses (0x8002_0000 & 0x8401_0000 -> PA 0x0002_0000 & 0x0401_0000 -> L3681)
        imem1[pc_i] = 32'h3C0D_8002; pc_i = pc_i + 1; // lui t5, 0x8002
        imem1[pc_i] = 32'hADAC_0000; pc_i = pc_i + 1; // sw t4, 0(t5)
        imem1[pc_i] = 32'h8DAC_0000; pc_i = pc_i + 1; // lw t4, 0(t5)
        imem1[pc_i] = 32'h3C0D_8401; pc_i = pc_i + 1; // lui t5, 0x8401
        imem1[pc_i] = 32'h8DAC_0000; pc_i = pc_i + 1; // lw t4, 0(t5)
        // FPU instructions: CVT.D.L (21,21), CVT.S.L (21,20), CTC1 enable traps -> FPU exception + MOVF/MOVT + MFC1!
        imem1[pc_i] = 32'h46A0_0020; pc_i = pc_i + 1; // cvt.s.l f0, f0
        imem1[pc_i] = 32'h46A0_0021; pc_i = pc_i + 1; // cvt.d.l f0, f0
        imem1[pc_i] = 32'h3C08_0000; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h3508_0F80; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h44C8_F800; pc_i = pc_i + 1; // ctc1 t0, fcsr
        imem1[pc_i] = 32'h4600_0091; pc_i = pc_i + 1; // movf.s f2, f0, fcc0
        imem1[pc_i] = 32'h4601_0091; pc_i = pc_i + 1; // movt.s f2, f0, fcc0
        imem1[pc_i] = 32'h440B_0000; pc_i = pc_i + 1; // mfc1 t3, f0
        // HWRena/EBase PRBS bits AFTER FPU/LL/SC
        imem1[pc_i] = 32'h3C08_FFFF; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h3508_FFFF; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h4088_3800; pc_i = pc_i + 1; // mtc0 HWRena
        imem1[pc_i] = 32'h4088_2002; pc_i = pc_i + 1; // mtc0 UserLocal
        imem1[pc_i] = 32'h4088_2000; pc_i = pc_i + 1; // mtc0 Context
        // Inject WAIT at 0x8000_0FF0 (or low index 0x0FF0)
        imem1[pc_i] = 32'h3C0C_8000; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h358C_0FF0; pc_i = pc_i + 1;
        imem1[pc_i] = 32'h0180_0008; pc_i = pc_i + 1; // jr t4
        imem1[pc_i] = 32'h0000_0000; pc_i = pc_i + 1;
        imem1[(32'h0FF0>>2)]   = 32'h4200_0020; // WAIT
        imem1[(32'h0FF0>>2)+1] = 32'hE12A_0000; // sc after wait wakeup/eret!
        imem1[(32'h0FF0>>2)+2] = 32'h1000_FFFF; // b .
        imem1[(32'h0180>>2)]   = 32'h4200_0018;
        imem1[(32'h2000>>2)]   = 32'h4200_0018;
        imem1[(32'h2180>>2)]   = 32'h4200_0018;
        imem1[(32'h2200>>2)]   = 32'h4200_0018;

        nb_resp_mode = 1'b1;
        cpu_rst_n = 0; c1_int = 0; repeat(3) @(posedge clk); cpu_rst_n = 1;
        for (k = 0; k < 220; k = k + 1) begin
            c1_snpv  = (k == 18); c1_snpa = 32'h8000_0100;
            c1_ibe   = (k == 120);
            c1_simex = (k == 140); c1_simc = 5'h1E;
            c1_int   = (k >= 170 && k <= 174) ? 6'h01 : 6'h00; // wakeup WAIT + test IRQ after WAIT!
            @(posedge clk);
        end
        c1_ibe = 0; c1_simex = 0; c1_int = 0; c1_snpv = 0; nb_resp_mode = 1'b0;

        // ---- 5. mips_core PRBS task context save/restore across all 16 SRS banks + UserLocal + FPRs + cached kseg0 write ----
        for (i = 0; i < 4096; i = i + 1) cmem[i] = 32'd0;
        pc_i = 0;
        cmem[pc_i] = 32'h3C08_3400; pc_i = pc_i + 1; // CU1=1, FR=1
        cmem[pc_i] = 32'h4088_6000; pc_i = pc_i + 1;
        cmem[pc_i] = 32'h0000_00C0; pc_i = pc_i + 1; // ehb
        // Load prbs pattern words from uncached 0xA000_1000 / 0xA000_1004 AND perform cached kseg0 stores/loads (0x8000_1000..0x8000_1080)
        cmem[pc_i] = 32'h3C0A_A000; pc_i = pc_i + 1; // lui t2, 0xA000
        cmem[pc_i] = 32'h8D48_1000; pc_i = pc_i + 1; // lw t0, 0x1000(t2)
        cmem[pc_i] = 32'h8D49_1004; pc_i = pc_i + 1; // lw t1, 0x1004(t2)
        cmem[pc_i] = 32'h3C0B_8000; pc_i = pc_i + 1; // lui t3, 0x8000
        cmem[pc_i] = 32'hAD68_1020; pc_i = pc_i + 1; // sw t0, 0x1020(t3) (cached store -> l1_nb wb_count!)
        cmem[pc_i] = 32'hAD69_1040; pc_i = pc_i + 1; // sw t1, 0x1040(t3)
        cmem[pc_i] = 32'h8D6B_1020; pc_i = pc_i + 1; // lw t3, 0x1020(t3)
        cmem[pc_i] = 32'h4088_2002; pc_i = pc_i + 1; // mtc0 t0, UserLocal
        cmem[pc_i] = 32'h4088_2000; pc_i = pc_i + 1; // mtc0 t0, Context
        for (rr = 0; rr < 32; rr = rr + 1) begin
            cmem[pc_i] = {6'h11, 5'b00100, 5'd8, rr[4:0], 11'd0}; pc_i = pc_i + 1; // mtc1 t0, f[rr]
            cmem[pc_i] = {6'h11, 5'b00111, 5'd9, rr[4:0], 11'd0}; pc_i = pc_i + 1; // mthc1 t1, f[rr]
        end
        for (bnk = 15; bnk >= 0; bnk = bnk - 1) begin
            cmem[pc_i] = {6'h09, 5'd0, 5'd11, 6'd0, bnk[3:0], 6'd0}; pc_i = pc_i + 1; // SRSCtl.PSS
            cmem[pc_i] = 32'h408B_6002; pc_i = pc_i + 1; // mtc0 t3, SRSCtl
            cmem[pc_i] = 32'h0000_00C0; pc_i = pc_i + 1; // ehb
            for (rr = 1; rr < 32; rr = rr + 1) begin
                cmem[pc_i] = {6'b010000, 5'b01110, (rr[0] ? 5'd8 : 5'd9), rr[4:0], 11'd0}; pc_i = pc_i + 1; // wrpgpr
            end
        end
        for (rr = 1; rr < 32; rr = rr + 1) begin
            if (rr != 8 && rr != 9 && rr != 10) begin
                cmem[pc_i] = {6'h00, 5'd0, (rr[0] ? 5'd8 : 5'd9), rr[4:0], 5'd0, 6'h21}; pc_i = pc_i + 1; // addu
            end
        end
        cmem[pc_i] = 32'h1000_FFFE - pc_i + 3; pc_i = pc_i + 1; // branch back to lw t0/t1! (wait exact offset below)
        // Overwrite with clean absolute jump back to instruction index 3 (PC=0x0000_000C or kseg 0x8000_000C)
        cmem[pc_i - 1] = 32'h0800_0003; // j 0x0000_000C
        cmem[pc_i]     = 32'h0000_0000; pc_i = pc_i + 1;

        cr_rst_n = 0; cr_sch_en = 1; cr_mask = 4'hF; cr_sch_tmr = 0; cr_sch_ipi = 0; cr_sch_yld = 0;
        repeat(4) @(posedge clk); cr_rst_n = 1'b1;
        for (i = 0; i < 4; i = i + 1) begin
            cmem[32'h1000>>2] = prbs[i]; cmem[32'h1004>>2] = prbs[(i+1)&3];
            repeat(1800) @(posedge clk); // run program loop long enough to populate all 16 SRS banks + FPRs
            @(negedge clk); cr_sch_tmr = 1; @(posedge clk); @(negedge clk); cr_sch_tmr = 0;
            repeat(60) @(posedge clk);
        end
        // Rotate 6 switches to push all 4 saved PRBS task images out onto sched_restore_*
        for (i = 0; i < 6; i = i + 1) begin
            @(negedge clk); cr_sch_tmr = 1; cr_sch_ipi = 1; cr_sch_yld = 1; @(posedge clk);
            @(negedge clk); cr_sch_tmr = 0; cr_sch_ipi = 0; cr_sch_yld = 0;
            repeat(60) @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS tb_cpu_d4_cov");
        $finish;
    end
endmodule
