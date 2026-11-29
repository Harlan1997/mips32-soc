`timescale 1ns/1ps
`include "soc_config.vh"

module tb_cpu_blocks_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // -------------------------------------------------------------------------
    // 1. mips_bpu
    // -------------------------------------------------------------------------
    reg        bpu_if_v = 0, bpu_res_v = 0, bpu_res_tkn = 0, bpu_res_mis = 0, bpu_flush = 0;
    reg [31:0] bpu_if_pc = 0, bpu_res_pc = 0, bpu_res_tgt = 0;
    reg  [1:0] bpu_res_type = 0;
    wire       bpu_hit, bpu_tkn; wire [31:0] bpu_tgt; wire [1:0] bpu_type;
    mips_bpu #(.ENABLE_BPU(1'b1)) u_bpu (
        .clk(clk), .rst_n(rst_n),
        .if_valid(bpu_if_v), .if_pc(bpu_if_pc),
        .predict_hit(bpu_hit), .predict_taken(bpu_tkn), .predict_target(bpu_tgt), .predict_type(bpu_type),
        .resolve_valid(bpu_res_v), .resolve_pc(bpu_res_pc), .resolve_taken(bpu_res_tkn),
        .resolve_target(bpu_res_tgt), .resolve_type(bpu_res_type),
        .resolve_mispredict(bpu_res_mis), .flush_if(bpu_flush)
    );

    // -------------------------------------------------------------------------
    // 2. mips_control
    // -------------------------------------------------------------------------
    reg [31:0] c_inst = 0; reg c_fr = 0;
    wire [4:0] c_alu_op, c_mem_op_unused_c_cop;
    wire [3:0] c_mdu_op, c_trap_op;
    wire [2:0] c_mem_op, c_br_op, c_tlb_op, c_fpu_cc;
    wire [1:0] c_reg_dst, c_m2r, c_jmp_op;
    wire c_ms, c_smo, c_asrc, c_rw, c_isgn, c_usa, c_mr, c_mw, c_cov, c_bl, c_fbi, c_ill;
    wire c_cp0w, c_mfc0, c_eret, c_sys, c_brk, c_di, c_ei, c_wt, c_trp, c_mn, c_mz, c_mf, c_mt, c_rdp, c_wrp;
    mips_control u_ctrl (
        .inst(c_inst), .alu_op(c_alu_op), .mdu_op(c_mdu_op), .mdu_start(c_ms), .sel_mdu_out(c_smo),
        .alu_src(c_asrc), .reg_write(c_rw), .reg_dst(c_reg_dst), .imm_signed(c_isgn), .use_sa(c_usa),
        .mem_read(c_mr), .mem_write(c_mw), .mem_op(c_mem_op), .cache_op_valid(c_cov), .cache_op(c_mem_op_unused_c_cop),
        .mem_to_reg(c_m2r), .branch_op(c_br_op), .branch_likely(c_bl), .fpu_branch_invert(c_fbi), .jump_op(c_jmp_op),
        .illegal_inst(c_ill), .cp0_we(c_cp0w), .is_mfc0(c_mfc0), .is_eret(c_eret), .is_syscall(c_sys),
        .is_break(c_brk), .is_di(c_di), .is_ei(c_ei), .is_wait(c_wt), .is_trap(c_trp), .trap_op(c_trap_op),
        .tlb_op(c_tlb_op), .is_movn(c_mn), .is_movz(c_mz), .is_movf(c_mf), .is_movt(c_mt),
        .is_rdpgpr(c_rdp), .is_wrpgpr(c_wrp), .fpu_condition_code(c_fpu_cc), .fpu_fr_enable(c_fr)
    );

    // -------------------------------------------------------------------------
    // 3. mips_id_stage
    // -------------------------------------------------------------------------
    reg  [7:0] id_fcc = 0; reg id_fr = 0; wire id_fbi;
    reg [31:0] id_inst = 0, id_pc4 = 0, id_rfwd = 0, id_sh_wd = 0, id_fw_ex_v = 0, id_fw_m_v = 0, id_fw_w_v = 0;
    reg  [4:0] id_rfwa = 0, id_sh_wa = 0, id_fw_ex_a = 0, id_fw_m_a = 0, id_fw_w_a = 0, id_ex_wa = 0;
    reg        id_rfwe = 0, id_sh_we = 0, id_csave = 0, id_crest = 0, id_fw_ex_we = 0, id_fw_m_we = 0, id_fw_w_we = 0;
    reg        id_ex_mr = 0, id_m_mr = 0;
    reg  [3:0] id_srs_c = 0, id_srs_p = 0, id_sh_ws = 0, id_cr_set = 0;
    reg  [1:0] id_ex_m2r = 0, id_m_m2r = 0;
    reg [31:0] id_nb_pend = 0, id_fpu_pend = 0;
    reg [1023:0] id_crest_d = 0; reg [16383:0] id_crest_sd = 0;
    wire       id_csave_d, id_crest_done, id_stall, id_br_t, id_bl_ann, id_bl_t, id_jmp_t, id_ctrl_v, id_ctrl_t;
    wire [1023:0] id_csave_data; wire [16383:0] id_csave_sdata;
    wire [31:0] id_br_tgt, id_jmp_tgt, id_ctrl_tgt, id_vrs, id_vrt, id_imm;
    wire [1:0]  id_ctrl_ty, id_m2r_o;
    wire [4:0]  id_cp0_ra, id_waddr_o, id_sa_o, id_rs_a, id_rt_a, id_rd_a, id_alu_o, id_cop_o, id_mdu_unused_5;
    wire [2:0]  id_cp0_sel, id_mop_o, id_tlb_o; wire [3:0] id_mdu_o, id_trp_o;
    wire        id_ms, id_smo, id_asrc, id_rw, id_mr, id_mw, id_cov, id_cp0w, id_mfc0, id_eret, id_ill, id_sys, id_brk, id_di, id_ei, id_wt, id_trp;

    mips_id_stage u_id (
        .clk(clk), .rst_n(rst_n), .fpu_condition(id_fcc), .fpu_branch_invert(id_fbi), .fpu_fr_enable(id_fr),
        .inst(id_inst), .pc_plus_4(id_pc4),
        .rf_waddr(id_rfwa), .rf_wdata(id_rfwd), .rf_we(id_rfwe),
        .srs_current_set(id_srs_c), .srs_previous_set(id_srs_p),
        .srs_shadow_we(id_sh_we), .srs_shadow_wset(id_sh_ws), .srs_shadow_waddr(id_sh_wa), .srs_shadow_wdata(id_sh_wd),
        .ctx_save_req(id_csave), .ctx_save_done(id_csave_d), .ctx_save_data(id_csave_data), .ctx_save_srs_data(id_csave_sdata),
        .ctx_restore_req(id_crest), .ctx_restore_data(id_crest_d), .ctx_restore_srs_data(id_crest_sd), .ctx_restore_set(id_cr_set), .ctx_restore_done(id_crest_done),
        .fw_ex_we(id_fw_ex_we), .fw_ex_waddr(id_fw_ex_a), .fw_ex_val(id_fw_ex_v),
        .fw_mem_we(id_fw_m_we), .fw_mem_waddr(id_fw_m_a), .fw_mem_val(id_fw_m_v),
        .fw_wb_we(id_fw_w_we), .fw_wb_waddr(id_fw_w_a), .fw_wb_val(id_fw_w_v),
        .ex_mem_read(id_ex_mr), .ex_waddr(id_ex_wa), .mem_mem_read(id_m_mr), .ex_mem_to_reg(id_ex_m2r), .mem_mem_to_reg(id_m_m2r),
        .nb_pending_reg(id_nb_pend), .fpu_gpr_pending_reg(id_fpu_pend),
        .stall_req(id_stall), .branch_taken(id_br_t), .branch_likely_annul(id_bl_ann), .branch_likely_taken(id_bl_t),
        .branch_target(id_br_tgt), .jump_taken(id_jmp_t), .jump_target(id_jmp_tgt),
        .control_valid(id_ctrl_v), .control_taken(id_ctrl_t), .control_target(id_ctrl_tgt), .control_type(id_ctrl_ty),
        .id_cp0_raddr(id_cp0_ra), .id_cp0_sel(id_cp0_sel),
        .val_rs(id_vrs), .val_rt(id_vrt), .imm_ext(id_imm), .waddr_out(id_waddr_o), .sa_out(id_sa_o),
        .rs_addr(id_rs_a), .rt_addr(id_rt_a), .rd_addr(id_rd_a),
        .alu_op(id_alu_o), .mdu_op(id_mdu_o), .mdu_start(id_ms), .sel_mdu_out(id_smo), .alu_src(id_asrc),
        .reg_write(id_rw), .mem_read(id_mr), .mem_write(id_mw), .mem_op(id_mop_o), .mem_to_reg(id_m2r_o),
        .cache_op_valid(id_cov), .cache_op(id_cop_o), .cp0_we(id_cp0w), .is_mfc0(id_mfc0), .is_eret(id_eret),
        .illegal_inst(id_ill), .is_syscall(id_sys), .is_break(id_brk), .is_di(id_di), .is_ei(id_ei), .is_wait(id_wt),
        .is_trap(id_trp), .trap_op(id_trp_o), .tlb_op(id_tlb_o)
    );

    // -------------------------------------------------------------------------
    // 4. mips_if_stage
    // -------------------------------------------------------------------------
    reg        if_stl = 0, if_bt = 0, if_bla = 0, if_blt = 0, if_jt = 0, if_be = 0, if_bpv = 0, if_bpt = 0, if_br = 0;
    reg        if_exr = 0, if_cs = 0, if_cr = 0, if_iaok = 1, if_idok = 1;
    reg [31:0] if_btgt = 0, if_jtgt = 0, if_bptgt = 0, if_brtgt = 0, if_exvec = 0, if_crpc = 0;
    wire       if_csd, if_crd, if_ireq, if_stlr, if_adel; wire [31:0] if_iaddr, if_pc, if_pc4;
    mips_if_stage #(.RESET_ADDR(32'h8000_0000)) u_if (
        .clk(clk), .rst_n(rst_n), .stall(if_stl),
        .branch_taken(if_bt), .branch_likely_annul(if_bla), .branch_likely_taken(if_blt), .branch_target(if_btgt),
        .jump_taken(if_jt), .jump_target(if_jtgt),
        .bpu_enable(if_be), .bpu_predict_valid(if_bpv), .bpu_predict_taken(if_bpt), .bpu_predict_target(if_bptgt),
        .bpu_recover(if_br), .bpu_recover_target(if_brtgt),
        .exception_req(if_exr), .exception_vector(if_exvec),
        .ctx_save_req(if_cs), .ctx_save_done(if_csd), .ctx_restore_req(if_cr), .ctx_restore_pc(if_crpc), .ctx_restore_done(if_crd),
        .inst_req(if_ireq), .inst_addr(if_iaddr), .inst_addr_ok(if_iaok), .inst_data_ok(if_idok),
        .stall_req_if(if_stlr), .pc(if_pc), .pc_plus_4(if_pc4), .adel_exception(if_adel)
    );

    // -------------------------------------------------------------------------
    // 5. mips_rob (DEPTH=1 & DEPTH=4) + mips_rob_fifo (3 variants)
    // -------------------------------------------------------------------------
    reg         r_stall = 0, r_flush = 0, r_mr = 0, r_mw = 0, r_rw = 0, r_cw = 0, r_er = 0, r_ex = 0, r_exd = 0, r_ext = 0, r_bd = 0;
    reg  [31:0] r_rdf = 0, r_exo = 0, r_pc8 = 0, r_ins = 0, r_vrt = 0, r_dnpc = 0, r_dbin = 0;
    reg  [2:0]  r_mop = 0, r_csel = 0, r_tlbo = 0; reg [4:0] r_wa = 0, r_rda = 0, r_cra = 0, r_exc = 0; reg [1:0] r_m2r = 0;
    // ROB D1
    wire [31:0] r1_rdf, r1_exo, r1_pc8, r1_ins, r1_vrt, r1_dnpc, r1_dbin;
    wire [4:0] r1_wa, r1_rda, r1_cra, r1_exc; wire [2:0] r1_mop, r1_csel, r1_tlbo; wire [1:0] r1_m2r;
    wire r1_mr, r1_mw, r1_v, r1_rw, r1_cw, r1_er, r1_ex, r1_exd, r1_ext, r1_bd;
    mips_rob #(.DEPTH(1)) u_rob1 (
        .clk(clk), .rst_n(rst_n), .stall(r_stall), .flush(r_flush),
        .mem_rdata_fmt(r_rdf), .mem_ex_out(r_exo), .mem_pc_plus_8(r_pc8), .mem_inst(r_ins), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop), .mem_waddr(r_wa), .mem_rd_addr(r_rda),
        .mem_cp0_raddr(r_cra), .mem_cp0_sel(r_csel), .mem_reg_write(r_rw), .mem_cp0_we(r_cw), .mem_is_eret(r_er),
        .mem_tlb_op(r_tlbo), .mem_except_req(r_ex), .mem_except_code(r_exc), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_ext), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dnpc), .mem_delay_slot_branch_inst(r_dbin),
        .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(r1_rdf), .wb_ex_out(r1_exo), .wb_pc_plus_8(r1_pc8), .wb_inst(r1_ins), .wb_val_rt(r1_vrt),
        .wb_mem_read(r1_mr), .wb_mem_write(r1_mw), .wb_mem_op(r1_mop), .wb_valid(r1_v), .wb_waddr(r1_wa), .wb_rd_addr(r1_rda),
        .wb_cp0_raddr(r1_cra), .wb_cp0_sel(r1_csel), .wb_reg_write(r1_rw), .wb_cp0_we(r1_cw), .wb_is_eret(r1_er),
        .wb_tlb_op(r1_tlbo), .wb_except_req(r1_ex), .wb_except_code(r1_exc), .wb_except_is_data(r1_exd),
        .wb_except_is_tlb_refill(r1_ext), .wb_bd(r1_bd), .wb_delay_slot_next_pc(r1_dnpc), .wb_delay_slot_branch_inst(r1_dbin),
        .wb_mem_to_reg(r1_m2r)
    );
    wire [31:0] r4_rdf, r4_exo, r4_pc8, r4_ins, r4_vrt, r4_dnpc, r4_dbin;
    wire [4:0] r4_wa, r4_rda, r4_cra, r4_exc; wire [2:0] r4_mop, r4_csel, r4_tlbo; wire [1:0] r4_m2r;
    wire r4_mr, r4_mw, r4_v, r4_rw, r4_cw, r4_er, r4_ex, r4_exd, r4_ext, r4_bd;
    mips_rob #(.DEPTH(4)) u_rob4 (
        .clk(clk), .rst_n(rst_n), .stall(r_stall), .flush(r_flush),
        .mem_rdata_fmt(r_rdf), .mem_ex_out(r_exo), .mem_pc_plus_8(r_pc8), .mem_inst(r_ins), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop), .mem_waddr(r_wa), .mem_rd_addr(r_rda),
        .mem_cp0_raddr(r_cra), .mem_cp0_sel(r_csel), .mem_reg_write(r_rw), .mem_cp0_we(r_cw), .mem_is_eret(r_er),
        .mem_tlb_op(r_tlbo), .mem_except_req(r_ex), .mem_except_code(r_exc), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_ext), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dnpc), .mem_delay_slot_branch_inst(r_dbin),
        .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(r4_rdf), .wb_ex_out(r4_exo), .wb_pc_plus_8(r4_pc8), .wb_inst(r4_ins), .wb_val_rt(r4_vrt),
        .wb_mem_read(r4_mr), .wb_mem_write(r4_mw), .wb_mem_op(r4_mop), .wb_valid(r4_v), .wb_waddr(r4_wa), .wb_rd_addr(r4_rda),
        .wb_cp0_raddr(r4_cra), .wb_cp0_sel(r4_csel), .wb_reg_write(r4_rw), .wb_cp0_we(r4_cw), .wb_is_eret(r4_er),
        .wb_tlb_op(r4_tlbo), .wb_except_req(r4_ex), .wb_except_code(r4_exc), .wb_except_is_data(r4_exd),
        .wb_except_is_tlb_refill(r4_ext), .wb_bd(r4_bd), .wb_delay_slot_next_pc(r4_dnpc), .wb_delay_slot_branch_inst(r4_dbin),
        .wb_mem_to_reg(r4_m2r)
    );
    // ROB FIFO (DEPTH=4 READY_AT_ALLOC=1, and DEPTH=1 READY_AT_ALLOC=1)
    reg         rf_av = 0, rf_raa = 1, rf_cv = 0, rf_cerr = 0; reg [1:0] rf_ctag = 0; reg [31:0] rf_crdata = 0;
    wire [31:0] rf4_rdf, rf4_exo, rf4_pc8, rf4_ins, rf4_vrt, rf4_dnpc, rf4_dbin;
    wire [4:0]  rf4_wa, rf4_rda, rf4_cra, rf4_exc; wire [2:0] rf4_mop, rf4_csel, rf4_tlbo; wire [1:0] rf4_m2r, rf4_atag, rf4_wtag;
    wire        rf4_mr, rf4_mw, rf4_v, rf4_rw, rf4_cw, rf4_er, rf4_ex, rf4_exd, rf4_ext, rf4_bd, rf4_ardy, rf4_hrdy, rf4_busy;
    mips_rob_fifo #(.DEPTH(4), .READY_AT_ALLOC(1'b1)) u_rfifo4 (
        .clk(clk), .rst_n(rst_n), .stall(r_stall), .flush(r_flush),
        .complete_valid(rf_cv), .complete_tag(rf_ctag), .complete_rdata(rf_crdata), .complete_error(rf_cerr),
        .mem_alloc_valid(rf_av), .mem_ready_at_alloc(rf_raa),
        .mem_rdata_fmt(r_rdf), .mem_ex_out(r_exo), .mem_pc_plus_8(r_pc8), .mem_inst(r_ins), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop), .mem_waddr(r_wa), .mem_rd_addr(r_rda),
        .mem_cp0_raddr(r_cra), .mem_cp0_sel(r_csel), .mem_reg_write(r_rw), .mem_cp0_we(r_cw), .mem_is_eret(r_er),
        .mem_tlb_op(r_tlbo), .mem_except_req(r_ex), .mem_except_code(r_exc), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_ext), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dnpc), .mem_delay_slot_branch_inst(r_dbin),
        .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(rf4_rdf), .wb_ex_out(rf4_exo), .wb_pc_plus_8(rf4_pc8), .wb_inst(rf4_ins), .wb_val_rt(rf4_vrt),
        .wb_mem_read(rf4_mr), .wb_mem_write(rf4_mw), .wb_mem_op(rf4_mop), .wb_valid(rf4_v), .wb_waddr(rf4_wa), .wb_rd_addr(rf4_rda),
        .wb_cp0_raddr(rf4_cra), .wb_cp0_sel(rf4_csel), .wb_reg_write(rf4_rw), .wb_cp0_we(rf4_cw), .wb_is_eret(rf4_er),
        .wb_tlb_op(rf4_tlbo), .wb_except_req(rf4_ex), .wb_except_code(rf4_exc), .wb_except_is_data(rf4_exd),
        .wb_except_is_tlb_refill(rf4_ext), .wb_bd(rf4_bd), .wb_delay_slot_next_pc(rf4_dnpc), .wb_delay_slot_branch_inst(rf4_dbin),
        .wb_mem_to_reg(rf4_m2r), .alloc_tag(rf4_atag), .alloc_ready(rf4_ardy), .head_ready(rf4_hrdy), .busy(rf4_busy), .wb_tag(rf4_wtag)
    );
    wire [31:0] rf1_rdf, rf1_exo, rf1_pc8, rf1_ins, rf1_vrt, rf1_dnpc, rf1_dbin;
    wire [4:0]  rf1_wa, rf1_rda, rf1_cra, rf1_exc; wire [2:0] rf1_mop, rf1_csel, rf1_tlbo; wire [1:0] rf1_m2r;
    wire        rf1_mr, rf1_mw, rf1_v, rf1_rw, rf1_cw, rf1_er, rf1_ex, rf1_exd, rf1_ext, rf1_bd, rf1_atag, rf1_ardy, rf1_hrdy, rf1_busy, rf1_wtag;
    mips_rob_fifo #(.DEPTH(1), .READY_AT_ALLOC(1'b1)) u_rfifo1 (
        .clk(clk), .rst_n(rst_n), .stall(r_stall), .flush(r_flush),
        .complete_valid(rf_cv), .complete_tag(rf_ctag[0]), .complete_rdata(rf_crdata), .complete_error(rf_cerr),
        .mem_alloc_valid(rf_av), .mem_ready_at_alloc(rf_raa),
        .mem_rdata_fmt(r_rdf), .mem_ex_out(r_exo), .mem_pc_plus_8(r_pc8), .mem_inst(r_ins), .mem_val_rt(r_vrt),
        .mem_mem_read(r_mr), .mem_mem_write(r_mw), .mem_mem_op(r_mop), .mem_waddr(r_wa), .mem_rd_addr(r_rda),
        .mem_cp0_raddr(r_cra), .mem_cp0_sel(r_csel), .mem_reg_write(r_rw), .mem_cp0_we(r_cw), .mem_is_eret(r_er),
        .mem_tlb_op(r_tlbo), .mem_except_req(r_ex), .mem_except_code(r_exc), .mem_except_is_data(r_exd),
        .mem_except_is_tlb_refill(r_ext), .mem_bd(r_bd), .mem_delay_slot_next_pc(r_dnpc), .mem_delay_slot_branch_inst(r_dbin),
        .mem_mem_to_reg(r_m2r),
        .wb_rdata_fmt(rf1_rdf), .wb_ex_out(rf1_exo), .wb_pc_plus_8(rf1_pc8), .wb_inst(rf1_ins), .wb_val_rt(rf1_vrt),
        .wb_mem_read(rf1_mr), .wb_mem_write(rf1_mw), .wb_mem_op(rf1_mop), .wb_valid(rf1_v), .wb_waddr(rf1_wa), .wb_rd_addr(rf1_rda),
        .wb_cp0_raddr(rf1_cra), .wb_cp0_sel(rf1_csel), .wb_reg_write(rf1_rw), .wb_cp0_we(rf1_cw), .wb_is_eret(rf1_er),
        .wb_tlb_op(rf1_tlbo), .wb_except_req(rf1_ex), .wb_except_code(rf1_exc), .wb_except_is_data(rf1_exd),
        .wb_except_is_tlb_refill(rf1_ext), .wb_bd(rf1_bd), .wb_delay_slot_next_pc(rf1_dnpc), .wb_delay_slot_branch_inst(rf1_dbin),
        .wb_mem_to_reg(rf1_m2r), .alloc_tag(rf1_atag), .alloc_ready(rf1_ardy), .head_ready(rf1_hrdy), .busy(rf1_busy), .wb_tag(rf1_wtag)
    );

    // -------------------------------------------------------------------------
    // 6. mips_cp0 (contains mips_tlb & mips_micro_tlb) + mips_mmu + mips_page_table_walker
    // -------------------------------------------------------------------------
    reg  [5:0]  c0_hwi = 0; reg c0_we = 0, c0_cop_d = 0, c0_exr = 0, c0_exbd = 0, c0_eret = 0, c0_di = 0, c0_ei = 0, c0_ret = 0;
    reg  [4:0]  c0_wa = 0, c0_ra = 0, c0_cop = 0, c0_exc = 0; reg [2:0] c0_ws = 0, c0_rs = 0, c0_tlbo = 0; reg [1:0] c0_ce = 0;
    reg  [31:0] c0_wd = 0, c0_ctag_rd = 0, c0_expc = 0, c0_bva = 0, c0_lla = 0;
    wire [31:0] c0_rd, c0_epc, c0_ebase, c0_voff, c0_pteb, c0_hwr, c0_tlo, c0_thi, c0_cs_st, c0_cs_pt, c0_cs_sr, c0_cs_ul;
    wire        c0_bev, c0_ireq, c0_ven, c0_km, c0_sm, c0_cu0, c0_cu1, c0_fr, c0_re, c0_exl, c0_csd, c0_crd, c0_hw_rdy, c0_inv_app;
    wire [7:0]  c0_asid, c0_cs_as; wire [2:0] c0_k0; wire [3:0] c0_css, c0_pss, c0_vss;
    reg         c0_tlb_ie = 0, c0_csave = 0, c0_crest = 0, c0_cr_ptv = 0, c0_iacc = 0, c0_hw_we = 0;
    reg  [18:0] c0_inv_v2 = 0, c0_hw_v2 = 0; reg [7:0] c0_inv_as = 0, c0_cr_as = 0, c0_hw_as = 0;
    reg  [1:0]  c0_inv_sc = 0; reg [5:0] c0_inv_fl = 0, c0_hw_idx = 0;
    reg  [31:0] c0_cr_st = 0, c0_cr_pt = 0, c0_cr_sr = 0, c0_cr_ul = 0, c0_hw_lo0 = 0, c0_hw_lo1 = 0, c0_il_va = 0, c0_dl_va = 0;
    reg  [15:0] c0_hw_mk = 0; reg [3:0] c0_isrs = 0;
    wire        il_hit, il_mhit, il_v, il_d, dl_hit, dl_mhit, dl_v, dl_d;
    wire [2:0]  il_c, dl_c; wire [19:0] il_pfn, dl_pfn;

    mips_cp0 #(.ENABLE_VEIC(1'b1), .CPUNUM(10'd1)) u_cp0 (
        .clk(clk), .rst_n(rst_n), .hw_int(c0_hwi),
        .we(c0_we), .waddr(c0_wa), .wsel(c0_ws), .wdata(c0_wd),
        .raddr(c0_ra), .rsel(c0_rs), .rdata(c0_rd), .tlb_op(c0_tlbo),
        .cache_op_done(c0_cop_d), .cache_op(c0_cop), .cache_tag_rdata(c0_ctag_rd),
        .except_req(c0_exr), .except_code(c0_exc), .except_ce(c0_ce), .except_pc(c0_expc), .except_bd(c0_exbd),
        .eret(c0_eret), .di(c0_di), .ei(c0_ei), .retire_event(c0_ret), .bad_vaddr(c0_bva), .lladdr_in(c0_lla),
        .epc_out(c0_epc), .ebase_out(c0_ebase), .bev_out(c0_bev), .intr_req(c0_ireq),
        .vint_enabled_out(c0_ven), .vint_offset_out(c0_voff),
        .kernel_mode(c0_km), .supervisor_mode(c0_sm), .cu0_enable(c0_cu0), .cu1_enable(c0_cu1), .fpu_fr_enable(c0_fr),
        .reverse_endian_out(c0_re), .exl_out(c0_exl),
        .cp0_asid_out(c0_asid), .cp0_ptebase_out(c0_pteb), .cp0_config_k0_out(c0_k0),
        .hwrena_out(c0_hwr), .taglo_out(c0_tlo), .taghi_out(c0_thi),
        .srs_current_set_out(c0_css), .srs_previous_set_out(c0_pss), .vint_srs_set_out(c0_vss),
        .mmu_ilookup_va(c0_il_va), .mmu_ilookup_hit(il_hit), .mmu_ilookup_multi_hit(il_mhit),
        .mmu_ilookup_v(il_v), .mmu_ilookup_d(il_d), .mmu_ilookup_c(il_c), .mmu_ilookup_pfn(il_pfn),
        .mmu_dlookup_va(c0_dl_va), .mmu_dlookup_hit(dl_hit), .mmu_dlookup_multi_hit(dl_mhit),
        .mmu_dlookup_v(dl_v), .mmu_dlookup_d(dl_d), .mmu_dlookup_c(dl_c), .mmu_dlookup_pfn(dl_pfn),
        .tlb_inv_en(c0_tlb_ie), .tlb_inv_vpn2(c0_inv_v2), .tlb_inv_asid(c0_inv_as), .tlb_inv_scope(c0_inv_sc), .tlb_inv_wired_floor(c0_inv_fl),
        .ctx_save_req(c0_csave), .ctx_save_done(c0_csd), .ctx_save_status(c0_cs_st), .ctx_save_asid(c0_cs_as),
        .ctx_save_ptebase(c0_cs_pt), .ctx_save_srsctl(c0_cs_sr), .ctx_save_userlocal(c0_cs_ul),
        .ctx_restore_req(c0_crest), .ctx_restore_status(c0_cr_st), .ctx_restore_asid(c0_cr_as),
        .ctx_restore_ptebase(c0_cr_pt), .ctx_restore_ptebase_valid(c0_cr_ptv), .ctx_restore_srsctl(c0_cr_sr),
        .ctx_restore_userlocal(c0_cr_ul), .ctx_restore_done(c0_crd),
        .interrupt_srs_set(c0_isrs), .interrupt_accept_in(c0_iacc),
        .hw_tlb_wr_en(c0_hw_we), .hw_tlb_wr_index(c0_hw_idx), .hw_tlb_wr_vpn2(c0_hw_v2), .hw_tlb_wr_asid(c0_hw_as),
        .hw_tlb_wr_mask(c0_hw_mk), .hw_tlb_wr_entrylo0(c0_hw_lo0), .hw_tlb_wr_entrylo1(c0_hw_lo1),
        .hw_tlb_wr_ready(c0_hw_rdy), .tlb_inv_applied(c0_inv_app)
    );

    reg        mm_rv = 0, mm_is = 0, mm_if = 0, mm_ik = 0, mm_isu = 0, mm_th = 0, mm_tmh = 0, mm_tv = 0, mm_td = 0;
    reg [31:0] mm_va = 0; reg [7:0] mm_asid = 0; reg [2:0] mm_k0 = 0, mm_tc = 0; reg [19:0] mm_tpfn = 0;
    wire [31:0] mm_tva, mm_pa; wire [7:0] mm_tas; wire [2:0] mm_cat, mm_flt; wire mm_ok;
    mips_mmu u_mmu (
        .req_valid(mm_rv), .req_va(mm_va), .req_is_store(mm_is), .req_is_fetch(mm_if),
        .asid(mm_asid), .config_k0(mm_k0), .is_kernel(mm_ik), .is_supervisor(mm_isu),
        .tlb_lookup_va(mm_tva), .tlb_lookup_asid(mm_tas), .tlb_lookup_hit(mm_th), .tlb_lookup_multi_hit(mm_tmh),
        .tlb_lookup_v(mm_tv), .tlb_lookup_d(mm_td), .tlb_lookup_c(mm_tc), .tlb_lookup_pfn(mm_tpfn),
        .pa(mm_pa), .cache_attr(mm_cat), .translation_ok(mm_ok), .fault_type(mm_flt)
    );

    // Hardware Page Table Walker with AD update across 2 page sizes (4K and 256M)
    reg        pw_rv = 0, pw_um = 0, pw_mrdy = 1, pw_merr = 0, pw_urdy = 1, pw_uerr = 0;
    reg [31:0] pw_ptbr = 32'h0001_0000, pw_va = 0, pw_mrdata = 0; reg [1:0] pw_acc = 0;
    wire       pw_rr, pw_mv, pw_rvld, pw_fv, pw_uv; wire [31:0] pw_ma, pw_pa, pw_lpte, pw_ua, pw_ud; wire [2:0] pw_fc;
    mips_page_table_walker #(.PAGE_MASK(16'h0000), .ENABLE_AD_UPDATE(1'b1)) u_pw_4k (
        .clk(clk), .rst_n(rst_n), .req_valid(pw_rv), .req_ready(pw_rr), .ptbr(pw_ptbr), .va(pw_va),
        .access(pw_acc), .user_mode(pw_um), .mem_valid(pw_mv), .mem_addr(pw_ma), .mem_ready(pw_mrdy),
        .mem_rdata(pw_mrdata), .mem_error(pw_merr), .resp_valid(pw_rvld), .pa(pw_pa),
        .fault_valid(pw_fv), .fault_code(pw_fc), .leaf_pte(pw_lpte),
        .pte_update_valid(pw_uv), .pte_update_addr(pw_ua), .pte_update_data(pw_ud),
        .pte_update_ready(pw_urdy), .pte_update_error(pw_uerr)
    );
    wire pw2_rr, pw2_mv, pw2_rvld, pw2_fv, pw2_uv; wire [31:0] pw2_ma, pw2_pa, pw2_lpte, pw2_ua, pw2_ud; wire [2:0] pw2_fc;
    mips_page_table_walker #(.PAGE_MASK(16'hffff), .ENABLE_AD_UPDATE(1'b1)) u_pw_256m (
        .clk(clk), .rst_n(rst_n), .req_valid(pw_rv), .req_ready(pw2_rr), .ptbr(pw_ptbr), .va(pw_va),
        .access(pw_acc), .user_mode(pw_um), .mem_valid(pw2_mv), .mem_addr(pw2_ma), .mem_ready(pw_mrdy),
        .mem_rdata(pw_mrdata), .mem_error(pw_merr), .resp_valid(pw2_rvld), .pa(pw2_pa),
        .fault_valid(pw2_fv), .fault_code(pw2_fc), .leaf_pte(pw2_lpte),
        .pte_update_valid(pw2_uv), .pte_update_addr(pw2_ua), .pte_update_data(pw2_ud),
        .pte_update_ready(pw_urdy), .pte_update_error(pw_uerr)
    );

    integer k, i, j, s, b;
    reg [31:0] pats [0:3];
    reg [15:0] pmasks [0:8];

    task automatic cp0_wr(input [4:0] wa, input [2:0] ws, input [31:0] wd);
        begin
            @(negedge clk); c0_we = 1; c0_wa = wa; c0_ws = ws; c0_wd = wd; @(posedge clk);
            @(negedge clk); c0_we = 0;
        end
    endtask

    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF; pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
        pmasks[0]=16'h0000; pmasks[1]=16'h0003; pmasks[2]=16'h000f; pmasks[3]=16'h003f; pmasks[4]=16'h00ff;
        pmasks[5]=16'h03ff; pmasks[6]=16'h0fff; pmasks[7]=16'h3fff; pmasks[8]=16'hffff;

        repeat(3) @(posedge clk); rst_n = 1'b1;

        // ---- 1. mips_bpu ----
        // Push RAS > 8 entries, query type=3 (call), pop back down to ras_top==0 -> ras_valid<=0 (line 186)!
        for (k = 0; k < 10; k = k + 1) begin
            @(negedge clk); bpu_res_v = 1; bpu_res_pc = 32'h0000_1000 + k*4; bpu_res_tgt = 32'h0000_2000; bpu_res_tkn = 1; bpu_res_type = 2'b11;
            @(posedge clk);
        end
        bpu_res_v = 0; bpu_if_v = 1; bpu_if_pc = 32'h0000_1000; #1; // predict_hit on type=11 (lines 113-114)!
        bpu_if_pc = 32'h0000_1004; #1;
        bpu_res_pc = 32'h0000_3000; bpu_res_type = 2'b10; bpu_res_v = 1; // return pops RAS
        for (k = 0; k < 12; k = k + 1) @(posedge clk); // drains ras_valid -> 0 (line 186) + pops when !ras_valid!
        // Conditional type=00 taken to saturate at 2'b11, then not-taken to saturate at 2'b00, plus type=01 direct jump
        bpu_res_pc = 32'h0000_0040; bpu_res_type = 2'b00; bpu_res_tkn = 1;
        repeat(5) @(posedge clk);
        bpu_res_tkn = 0; repeat(5) @(posedge clk);
        bpu_res_type = 2'b01; bpu_res_tkn = 1; @(posedge clk);
        bpu_res_v = 0; bpu_if_pc = 32'h0000_0040; #1;
        bpu_if_pc = 32'h0000_3000; #1;
        bpu_if_v = 0; bpu_flush = 1; @(posedge clk); bpu_flush = 0;

        // ---- 2. mips_control comprehensive instruction sweep ----
        for (s = 0; s < 2; s = s + 1) begin
            c_fr = s[0];
            // Sweep all SPECIAL func(0..63) with sa=0 and sa=1, rs=0 and rs=1, rt=0 and rt=1, rd=0 and rd=1
            for (k = 0; k < 64; k = k + 1) begin
                c_inst = {6'b000000, 5'd0, 5'd0, 5'd0, 5'd0, k[5:0]}; #1;
                c_inst = {6'b000000, 5'd1, 5'd1, 5'd1, 5'd16, k[5:0]}; #1;
                c_inst = {6'b000000, 5'd2, 5'd3, 5'd4, 5'd1, k[5:0]}; #1;
            end
            // Sweep REGIMM (rt=0..31)
            for (k = 0; k < 32; k = k + 1) begin c_inst = {6'b000001, 5'd1, k[4:0], 16'h0004}; #1; end
            // Sweep all 64 top-level opcodes with rt=0/1 & rs=0/1
            for (k = 0; k < 64; k = k + 1) begin
                c_inst = {k[5:0], 5'd0, 5'd0, 5'd0, 5'd0, 6'h00}; #1;
                c_inst = {k[5:0], 5'd1, 5'd1, 5'd1, 5'd0, 6'h01}; #1;
            end
            // SPECIAL2 all funcs valid/invalid
            for (k = 0; k < 64; k = k + 1) begin
                c_inst = {6'b011100, 5'd1, 5'd1, 5'd1, 5'd0, k[5:0]}; #1;
                c_inst = {6'b011100, 5'd1, 5'd2, 5'd3, 5'd1, k[5:0]}; #1;
            end
            // SPECIAL3 EXT/INS valid & invalid + RDHWR 0,1,2,3,29,4 + BSHFL all sa=0..31 with rs=0/1
            c_inst = {6'b011111, 5'd1, 5'd2, 5'd3, 5'd4, 6'h00}; #1;
            c_inst = {6'b011111, 5'd1, 5'd2, 5'd31, 5'd10, 6'h00}; #1; // EXT illegal
            c_inst = {6'b011111, 5'd1, 5'd2, 5'd10, 5'd4, 6'h04}; #1;
            c_inst = {6'b011111, 5'd1, 5'd2, 5'd3, 5'd10, 6'h04}; #1; // INS illegal
            for (k = 0; k < 32; k = k + 1) begin
                c_inst = {6'b011111, 5'd0, 5'd2, k[4:0], 5'd0, 6'h3B}; #1;
                c_inst = {6'b011111, 5'd1, 5'd2, k[4:0], 5'd0, 6'h3B}; #1; // bad rs
                c_inst = {6'b011111, 5'd0, 5'd2, 5'd3, k[4:0], 6'b100000}; #1;
                c_inst = {6'b011111, 5'd1, 5'd2, 5'd3, k[4:0], 6'b100000}; #1;
            end
            // COP0 all rs=0..31 and func=0..63
            for (k = 0; k < 32; k = k + 1) begin
                c_inst = {6'b010000, k[4:0], 5'd0, 5'd12, 5'd0, 6'h00}; #1;
                c_inst = {6'b010000, k[4:0], 5'd1, 5'd12, 5'd1, 6'h20}; #1;
                c_inst = {6'b010000, 5'b10000, 5'd0, 5'd0, 5'd0, {k[4:0], 1'b0}}; #1;
                c_inst = {6'b010000, 5'b10000, 5'd1, 5'd0, 5'd0, 6'h18}; #1; // ERET bad bits
            end
            // COP1 (transfers, BC1, S/D/W/L x all funcs + odd/even FPR including fd[0]=1 -> inst[6]=1)
            for (k = 0; k < 64; k = k + 1) begin
                c_inst = {6'b010001, 5'b10000, 5'd2, 5'd4, 5'd6, k[5:0]}; #1;
                c_inst = {6'b010001, 5'b10000, 5'd2, 5'd4, 5'd7, k[5:0]}; #1; // odd fd S (hits CVT.D.S inst[6] check!)
                c_inst = {6'b010001, 5'b10001, 5'd2, 5'd4, 5'd6, k[5:0]}; #1;
                c_inst = {6'b010001, 5'b10001, 5'd3, 5'd5, 5'd7, k[5:0]}; #1; // odd pair D
                c_inst = {6'b010001, 5'b10100, 5'd2, 5'd4, 5'd7, k[5:0]}; #1; // W odd fd
                c_inst = {6'b010001, 5'b10101, 5'd2, 5'd4, 5'd6, k[5:0]}; #1; // L even
                c_inst = {6'b010001, 5'b10101, 5'd3, 5'd5, 5'd7, k[5:0]}; #1; // L odd
            end
            for (k = 0; k < 8; k = k + 1) begin
                c_inst = {6'b010001, k[4:0], 5'd1, 5'd25, 5'd0, 6'h00}; #1;
                c_inst = {6'b010001, k[4:0], 5'd1, 5'd31, 5'd1, 6'h01}; #1; // bad low 11
                c_inst = {6'b010001, k[4:0], 5'd1, 5'd2,  5'd0, 6'h00}; #1; // bad fcr
                c_inst = {6'b010001, 5'b01000, k[4:0], 16'h0004}; #1;       // BC1*
            end
            // COP1X (indexed load/store + PREFX + FMA even/odd + invalid)
            for (k = 0; k < 64; k = k + 1) begin
                c_inst = {6'b010011, 5'd2, 5'd4, 5'd6, 5'd8, k[5:0]}; #1;
                c_inst = {6'b010011, 5'd3, 5'd5, 5'd7, 5'd9, k[5:0]}; #1;
            end
        end

        // ---- 3. mips_id_stage ----
        // Write GPRs r1..r31 with diverse bits + SRS ctx save/restore
        for (k = 1; k < 32; k = k + 1) begin
            @(negedge clk); id_rfwe = 1; id_rfwa = k[4:0]; id_rfwd = 32'hAAAA_5555 ^ (k * 32'h0101_0101);
            id_sh_we = 1; id_sh_ws = k[3:0]; id_sh_wa = k[4:0]; id_sh_wd = ~id_rfwd;
            @(posedge clk);
        end
        id_rfwe = 0; id_sh_we = 0;
        @(negedge clk); id_csave = 1; @(posedge clk); @(negedge clk); id_csave = 0;
        id_crest = 1; id_crest_d = {1024{1'b1}}; id_crest_sd = {16384{1'b0}}; @(posedge clk); @(negedge clk); id_crest = 0;
        // Forwarding muxes + hazards + ALL branches (BLEZ, BGTZ, BLTZ, BGEZ, BC1T/F) + SPECIAL2/3/COP0/COP1/COP1X/loads/stores
        for (k = 0; k < 4; k = k + 1) begin
            id_fw_ex_we = (k==1); id_fw_ex_a = 5'd2; id_fw_ex_v = (k==1) ? 32'h8000_0000 : 32'd0;
            id_fw_m_we  = (k==2); id_fw_m_a  = 5'd2; id_fw_m_v  = 32'h0000_0001;
            id_fw_w_we  = (k==3); id_fw_w_a  = 5'd2; id_fw_w_v  = 32'h0000_0000;
            id_ex_mr = k[0]; id_ex_wa = 5'd2; id_m_mr = k[1]; id_ex_m2r = {1'b0, k[0]}; id_m_m2r = {k[1], 1'b1};
            id_nb_pend = 32'hFFFF_FFFE; id_fpu_pend = 32'hFFFF_FFFE; id_fcc = 8'hFF; id_fr = k[0];
            id_inst = {6'b000110, 5'd2, 5'd0, 16'h0004}; #1; // BLEZ
            id_inst = {6'b000111, 5'd2, 5'd0, 16'h0004}; #1; // BGTZ
            id_inst = {6'b000001, 5'd2, 5'd0, 16'h0004}; #1; // BLTZ
            id_inst = {6'b000001, 5'd2, 5'd1, 16'h0004}; #1; // BGEZ
            id_inst = {6'b010001, 5'b01000, 5'd3, 16'h0004}; #1; // BC1TL
            id_inst = {6'b010001, 5'b01000, 5'd0, 16'h0004}; #1; // BC1F
            id_inst = {6'b000000, 5'd2, 5'd3, 5'd4, 5'd0, 6'b010001}; #1; // MTHI
            id_inst = {6'b000000, 5'd2, 5'd0, 5'd4, 5'd0, 6'b000001}; #1; // MOVF
            id_inst = {6'b011100, 5'd2, 5'd3, 5'd0, 5'd0, 6'h00}; #1; // MADD
            id_inst = {6'b011111, 5'd2, 5'd3, 5'd4, 5'd0, 6'h00}; #1; // EXT
            id_inst = {6'b011111, 5'd2, 5'd3, 5'd4, 5'd0, 6'h04}; #1; // INS
            id_inst = {6'b011111, 5'd2, 5'd3, 5'd4, 5'd8, 6'h20}; #1; // ALIGN
            id_inst = {6'b011111, 5'd0, 5'd3, 5'd29, 5'd0, 6'h3B}; #1; // RDHWR 29
            id_inst = {6'b010000, 5'b01010, 5'd3, 5'd4, 5'd0, 6'h00}; #1; // RDPGPR
            id_inst = {6'b010000, 5'b01110, 5'd3, 5'd4, 5'd0, 6'h00}; #1; // WRPGPR
            id_inst = {6'b010001, 5'b00100, 5'd3, 5'd4, 5'd0, 6'h00}; #1; // MTC1
            id_inst = {6'b010011, 5'd2, 5'd3, 5'd4, 5'd0, 6'h00}; #1; // LWXC1
            id_inst = {6'b100010, 5'd2, 5'd3, 16'h0000}; #1; // LWL
            id_inst = {6'b101000, 5'd2, 5'd3, 16'h0000}; #1; // SB
        end
        id_nb_pend = 0; id_fpu_pend = 0; id_fw_ex_we = 0; id_fw_m_we = 0; id_fw_w_we = 0;

        // ---- 4. mips_if_stage ----
        // BPU recover, branch_likely annul & taken (sets delay_pending), BPU predict delay_pending, ctx_save/restore, unaligned PC
        @(negedge clk); if_br = 1; if_brtgt = 32'h8000_0100; @(posedge clk); @(negedge clk); if_br = 0;
        @(negedge clk); if_bla = 1; @(posedge clk); @(negedge clk); if_bla = 0;
        @(negedge clk); if_blt = 1; if_btgt = 32'h8000_0200; @(posedge clk); @(negedge clk); if_blt = 0;
        @(posedge clk); // drains branch_likely_delay_pending!
        @(negedge clk); if_be = 1; if_bpv = 1; if_bpt = 1; if_bptgt = 32'h8000_0300; @(posedge clk);
        @(negedge clk); if_bpv = 0; @(posedge clk); // drains bpu_delay_pending!
        @(negedge clk); if_cr = 1; if_crpc = 32'h8000_0401; @(posedge clk); // unaligned adel_exception!
        @(negedge clk); if_cr = 0; if_cs = 1; @(posedge clk); @(negedge clk); if_cs = 0;
        @(negedge clk); if_exr = 1; if_exvec = 32'h8000_0180; @(posedge clk); @(negedge clk); if_exr = 0;

        // ---- 5. mips_rob & mips_rob_fifo ----
        // Allocate entries with every mem_op=0..7 x align=0..3, test unready + late complete + error complete + same-cycle reuse
        for (i = 0; i < 8; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                @(negedge clk);
                rf_av = 1; rf_raa = 0; // allocate unready!
                r_pc8 = 32'h0000_0100 + ((i*4 + j) * 4);
                r_mr = 1; r_mop = i[2:0]; r_exo = 32'h0000_0000 | j[1:0]; r_vrt = 32'hAAAA_5555;
                r_rdf = 32'hDEAD_BEEF; r_rw = 1; r_wa = 5'd4;
                @(posedge clk);
                @(negedge clk); rf_av = 0; rf_cv = 1; rf_ctag = (i*4 + j) % 4; rf_crdata = 32'h1234_5678; rf_cerr = j[0];
                @(posedge clk); @(negedge clk); rf_cv = 0; rf_cerr = 0;
                @(posedge clk); // commit head!
            end
        end
        // Flush while busy
        @(negedge clk); rf_av = 1; rf_raa = 0; r_pc8 = 32'h0000_0200; @(posedge clk);
        @(negedge clk); rf_av = 0; r_flush = 1; @(posedge clk); @(negedge clk); r_flush = 0;
        // Same-cycle alloc + complete bypass on u_rfifo4 (lines 291-299 in mips_rob_fifo, both complete_error=0 and 1!)
        @(negedge clk); rf_av = 1; rf_raa = 0; rf_cv = 1; rf_ctag = rf4_atag; rf_crdata = 32'hA5A5_5A5A; rf_cerr = 0; r_pc8 = 32'h0000_0210; @(posedge clk);
        @(negedge clk); rf_av = 0; rf_cv = 0; @(posedge clk); // drain
        @(negedge clk); rf_av = 1; rf_raa = 0; rf_cv = 1; rf_ctag = rf4_atag; rf_crdata = 32'h5A5A_A5A5; rf_cerr = 1; r_pc8 = 32'h0000_0220; @(posedge clk);
        @(negedge clk); rf_av = 0; rf_cv = 0; rf_cerr = 0; @(posedge clk); // drain
        // Repeated PC in u_rob1 + flush + stall
        @(negedge clk); rf_av = 1; rf_raa = 1; r_pc8 = 32'h0000_0300; @(posedge clk);
        @(posedge clk); // same PC again -> tests (mem_pc_plus_8 != wb_pc_plus_8) false!
        @(negedge clk); r_stall = 1; @(posedge clk); @(negedge clk); r_stall = 0; rf_av = 0;

        // ---- 6. mips_cp0 + mips_tlb + mips_micro_tlb ----
        // Toggle & test ALL CP0 regs, Wired/Random wrap, Compare==Count -> TI, Status/Cause/IntCtl/SRS, EBase, DI/EI, exceptions (CacheErr/MCheck/TLBL/Mod + nested EXL=1), ERET, ALL 64 TLB slots
        cp0_wr(5'd12, 3'd0, 32'h3FFF_FF01); // Status CU1,CU0,RP,FR,RE,IM,IE, BEV=0
        cp0_wr(5'd15, 3'd1, 32'hAA55_A800); // EBase write when BEV=0 (non-Linux)
        cp0_wr(5'd12, 3'd0, 32'h3FFF_FF01 | 32'h0040_0000); // Set BEV=1 too!
        cp0_wr(5'd15, 3'd1, 32'h8000_1800); // EBase write when BEV=1 (Linux)
        cp0_wr(5'd12, 3'd1, 32'hE000_03E0); // IntCtl IPTI=7, VS=31
        cp0_wr(5'd12, 3'd2, 32'h0000_F3C0); // SRSCtl
        cp0_wr(5'd12, 3'd3, 32'hAAAA_5555); // SRSMap
        cp0_wr(5'd7,  3'd0, 32'hFFFF_FFFF); // HWREna
        cp0_wr(5'd4,  3'd0, 32'hAAAA_0000); // Context.PTEBase
        cp0_wr(5'd4,  3'd2, 32'h5555_AAAA); // UserLocal
        cp0_wr(5'd16, 3'd0, 32'd3);         // Config.K0
        cp0_wr(5'd28, 3'd0, 32'hAAAA_5555); // TagLo
        cp0_wr(5'd29, 3'd0, 32'h5555_AAAA); // TagHi
        cp0_wr(5'd30, 3'd0, 32'h8000_9999); // ErrorEPC
        cp0_wr(5'd6,  3'd0, 32'd60);        // Wired=60 -> Random wraps 63..60!
        repeat(8) @(posedge clk);
        cp0_wr(5'd9,  3'd0, 32'h0000_0010); // Count=16
        cp0_wr(5'd11, 3'd0, 32'h0000_0012); // Compare=18 -> wait for cnt_eq_cmp -> TI=1!
        repeat(8) @(posedge clk);
        cp0_wr(5'd11, 3'd0, 32'hFFFF_FFFF); // clear TI

        // Cover all vint_ip_number 0..7 in vint_srs_set (lines 475..482 of mips_cp0)
        cp0_wr(5'd12, 3'd3, 32'h7654_3210); // SRSMap
        cp0_wr(5'd12, 3'd0, 32'h0000_FF01); // IM=FF, IE=1
        @(negedge clk); c0_hwi = 6'b010000; @(posedge clk); // IP6 -> vint 6
        @(negedge clk); c0_hwi = 6'b001000; @(posedge clk); // IP5 -> vint 5
        @(negedge clk); c0_hwi = 6'b000100; @(posedge clk); // IP4 -> vint 4
        @(negedge clk); c0_hwi = 6'b000010; @(posedge clk); // IP3 -> vint 3
        @(negedge clk); c0_hwi = 6'b000001; @(posedge clk); // IP2 -> vint 2
        @(negedge clk); c0_hwi = 6'b000000; @(posedge clk);
        cp0_wr(5'd13, 3'd0, 32'h0000_0200); @(posedge clk); // IP1 (SW1) -> vint 1
        cp0_wr(5'd13, 3'd0, 32'h0000_0100); @(posedge clk); // IP0 (SW0) -> vint 0
        cp0_wr(5'd13, 3'd0, 32'h0000_0000); @(posedge clk);

        // Install ALL 64 TLB entries across all 9 PageMasks + global + non-global + lookup0/lookup1/micro-tlb hits & multi-hit!
        for (k = 0; k < `SOC_CP0_TLB_ENTRIES; k = k + 1) begin
            cp0_wr(5'd0,  3'd0, k[5:0]); // Index
            cp0_wr(5'd5,  3'd0, {3'b0, pmasks[k % 9], 13'b0});
            cp0_wr(5'd10, 3'd0, {13'h0010 + k[12:0], 6'd0, 5'd0, k[7:0]});
            cp0_wr(5'd2,  3'd0, {6'd0, k[19:0], 3'b011, 1'b1, 1'b1, k[0]});
            cp0_wr(5'd3,  3'd0, {6'd0, k[19:0]+20'd1, 3'b011, 1'b0, 1'b1, k[0]});
            @(negedge clk); c0_tlbo = 3'b010; @(posedge clk); @(negedge clk); c0_tlbo = 3'b000; // TLBWI
            @(negedge clk); c0_il_va = {13'h0010 + k[12:0], 19'h0}; c0_dl_va = c0_il_va | 32'h0000_1000; @(posedge clk); // populate micro-TLB
            @(posedge clk); // hit in micro-TLB!
        end
        // Full-width 64-slot bit-pattern toggle sweep across ALL mips_tlb entries, mips_micro_tlb, and mips_cp0
        cp0_wr(5'd6, 3'd0, 32'd0); // Wired=0 so all 64 slots can be invalidated cleanly
        for (s = 0; s < 4; s = s + 1) begin : tlb_all_slots_sw
            @(negedge clk); c0_tlb_ie = 1; c0_inv_sc = 2'd2; c0_inv_fl = 6'd0; @(posedge clk); @(negedge clk); c0_tlb_ie = 0;
            // Phase 1: push full 32-bit patterns through all 64 storage slots & TLBR readback
            for (k = 0; k < `SOC_CP0_TLB_ENTRIES; k = k + 1) begin
                cp0_wr(5'd0,  3'd0, k[5:0]);
                cp0_wr(5'd5,  3'd0, {3'b0, (pats[s][15:0] ^ {10'd0, k[5:0]}), 13'b0});
                cp0_wr(5'd10, 3'd0, {(pats[s][31:13] ^ {k[5:0], 13'd0}), 5'd0, pats[s][7:0]});
                cp0_wr(5'd2,  3'd0, pats[s]);
                cp0_wr(5'd3,  3'd0, ~pats[s]);
                @(negedge clk); c0_tlbo = 3'b010; @(posedge clk); @(negedge clk); c0_tlbo = 3'b000; // TLBWI
                @(negedge clk); c0_tlbo = 3'b001; @(posedge clk); @(negedge clk); c0_tlbo = 3'b000; // TLBR
                // Phase 2: unique 4KB slot mapping so lookup0/lookup1/TLBP hit slot k exclusively across V/D/C/PFN
                cp0_wr(5'd5,  3'd0, 32'h0000_0000);
                cp0_wr(5'd2,  3'd0, {2'b00, (pats[s][29:6] ^ {k[5:0], 18'd0}), {3{s[0]}}, s[1], s[0], 1'b0});
                cp0_wr(5'd3,  3'd0, {2'b00, (~pats[s][29:6] ^ {k[5:0], 18'd0}), {3{~s[0]}}, ~s[1], ~s[0], 1'b1});
                @(negedge clk); c0_tlbo = 3'b010; @(posedge clk); @(negedge clk); c0_tlbo = 3'b000; // TLBWI
            end
            for (k = 0; k < `SOC_CP0_TLB_ENTRIES; k = k + 1) begin
                cp0_wr(5'd10, 3'd0, {(pats[s][31:13] ^ {k[5:0], 13'd0}), 5'd0, pats[s][7:0]});
                @(negedge clk); c0_tlbo = 3'b100; @(posedge clk); @(negedge clk); c0_tlbo = 3'b000; // TLBP slot k
                @(negedge clk);
                c0_il_va = {(pats[s][31:13] ^ {k[5:0], 13'd0}), 1'b0, pats[s][11:0]};
                c0_dl_va = {(pats[s][31:13] ^ {k[5:0], 13'd0}), 1'b1, ~pats[s][11:0]};
                @(posedge clk);
                @(negedge clk);
                c0_il_va = {(pats[s][31:13] ^ {k[5:0], 13'd0}), 1'b1, ~pats[s][11:0]};
                c0_dl_va = {(pats[s][31:13] ^ {k[5:0], 13'd0}), 1'b0, pats[s][11:0]};
                @(posedge clk);
            end
            // Toggle cp0 inv sideband + HW TLB write & context save/restore ports
            @(negedge clk);
            c0_tlb_ie = 1; c0_inv_v2 = pats[s][31:13]; c0_inv_as = pats[s][7:0]; c0_inv_fl = pats[s][5:0]; c0_inv_sc = 2'd0;
            @(posedge clk); @(negedge clk); c0_tlb_ie = 0;
            c0_hw_we = 1'b1; c0_hw_idx = {2'b00, s[3:0]} + 6'd48; c0_hw_v2 = pats[s][31:13]; c0_hw_as = pats[s][7:0];
            c0_hw_mk = pmasks[(s*2) % 9]; c0_hw_lo0 = pats[s]; c0_hw_lo1 = ~pats[s];
            c0_ce = s[1:0]; c0_lla = pats[s]; c0_isrs = {4{s[0]}}; c0_iacc = s[0];
            @(posedge clk); @(negedge clk); c0_hw_we = 1'b0; c0_iacc = 1'b0;
            c0_csave = 1'b1; c0_crest = 1'b1; c0_cr_ptv = s[0];
            c0_cr_st = pats[s]; c0_cr_as = pats[s][7:0]; c0_cr_pt = pats[s]; c0_cr_sr = pats[s]; c0_cr_ul = pats[s];
            @(posedge clk); @(negedge clk); c0_csave = 1'b0; c0_crest = 1'b0; c0_cr_ptv = 1'b0;
        end
        // Duplicate entry -> TLBP multi-hit -> Status.TS <= 1 (line 769)
        cp0_wr(5'd0, 3'd0, 32'd1);
        cp0_wr(5'd5, 3'd0, 32'd0);
        cp0_wr(5'd10, 3'd0, 32'h0000_0000);
        cp0_wr(5'd2, 3'd0, 32'h0000_0047); cp0_wr(5'd3, 3'd0, 32'h0000_0087);
        @(negedge clk); c0_tlbo = 3'b010; @(posedge clk); // slot 1
        cp0_wr(5'd0, 3'd0, 32'd2); @(negedge clk); c0_tlbo = 3'b010; @(posedge clk); // slot 2 duplicate!
        @(negedge clk); c0_tlbo = 3'b100; @(posedge clk); @(negedge clk); c0_tlbo = 3'b000; // TLBP probe_multi_hit!
        // Invalidate scopes 0, 1, 2, 3 (default)
        for (k = 0; k < 4; k = k + 1) begin
            @(negedge clk); c0_tlb_ie = 1; c0_inv_sc = k[1:0]; c0_inv_v2 = 0; c0_inv_as = 0; c0_inv_fl = 6'd0;
            @(posedge clk); @(negedge clk); c0_tlb_ie = 0;
        end
        // CP0 Exceptions (CacheErr bd=1, MCheck, TLBL/Mod + nested EXL=1 + ERET ERL=1 & EXL=1) + DI/EI + cache_op taglo
        cp0_wr(5'd12, 3'd0, 32'h0000_FF01); // EXL=0, ERL=0, IE=1
        @(negedge clk); c0_exr = 1; c0_exc = 5'h1E; c0_expc = 32'h8000_4004; c0_exbd = 1'b1; @(posedge clk); // CacheErr bd=1!
        @(negedge clk); c0_exr = 0; c0_eret = 1; @(posedge clk); // ERET clears ERL
        @(negedge clk); c0_eret = 0; c0_exr = 1; c0_exc = 5'h18; c0_bva = 32'hC000_1234; @(posedge clk); // MCheck
        @(negedge clk); c0_exc = 5'h02; @(posedge clk); // nested exception while EXL=1
        @(negedge clk); c0_exr = 0; c0_eret = 1; @(posedge clk); @(negedge clk); c0_eret = 0;
        @(negedge clk); c0_di = 1; @(posedge clk); @(negedge clk); c0_di = 0; c0_ei = 1; @(posedge clk); @(negedge clk); c0_ei = 0;
        @(negedge clk); c0_cop_d = 1; c0_cop = 5'b00101; c0_ctag_rd = 32'hDEAD_BEEF; @(posedge clk);
        @(negedge clk); c0_cop = 5'b00100; @(posedge clk); @(negedge clk); c0_cop_d = 0;
        // Read EVERY CP0 register/sel pair (MFC0)
        for (i = 0; i < 32; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                c0_ra = i[4:0]; c0_rs = j[2:0]; #1;
            end
        end

        // ---- 7. mips_mmu sweep ----
        for (k = 0; k < 256; k = k + 1) begin
            mm_rv = k[0]; mm_is = k[1]; mm_if = ~k[1]; mm_ik = k[2]; mm_isu = k[3];
            mm_th = k[4]; mm_tmh = k[5]; mm_tv = k[6]; mm_td = k[7];
            mm_va = (k[2:0] == 0) ? 32'h1000_0000 : (k[2:0] == 1) ? 32'h8000_0000 :
                    (k[2:0] == 2) ? 32'hA000_0000 : (k[2:0] == 3) ? 32'hC000_0000 : 32'hE000_0000;
            mm_asid = {8{k[0]}}; mm_k0 = k[2:0]; mm_tpfn = {20{k[4]}}; #1;
        end

        // ---- 8. mips_page_table_walker (4K + 256M with ENABLE_AD_UPDATE=1) ----
        begin : ptw_blk
            integer g;
            integer errors;
            errors = 0;

            // i) Normal read with A=0 -> ST_L1 (with mem_ready=0 stall) -> ST_L2 -> ST_UPDATE -> ST_RESP!
            @(negedge clk); pw_rv = 1; pw_va = 32'h1234_5000; pw_acc = 2'd1; pw_um = 1;
            pw_mrdy = 0; pw_urdy = 1; pw_uerr = 0; pw_merr = 0; pw_mrdata = 32'h0020_0003;
            @(posedge clk); @(negedge clk); pw_rv = 0;
            repeat(2) @(posedge clk); // mem_ready=0 in ST_L1
            @(negedge clk); pw_mrdata = 32'h0020_0003; pw_mrdy = 1; @(posedge clk); // accept L1 valid table
            @(negedge clk); pw_mrdy = 0; pw_mrdata = 32'h1000_000F; // U=1,W=1,X=1,V=1, A=0,D=0 aligned 256M leaf
            repeat(2) @(posedge clk); // mem_ready=0 in ST_L2
            @(negedge clk); pw_mrdy = 1; @(posedge clk); // accept L2 leaf -> ST_UPDATE
            @(negedge clk); pw_mrdy = 0;
            repeat(6) @(posedge clk);

            // ii) Write walk -> sets A=1 & D=1, test pte_update_ready=0 stall & pte_update_error=1!
            @(negedge clk); pw_acc = 2'd2; pw_urdy = 0; pw_uerr = 1; pw_rv = 1; pw_mrdy = 0; pw_mrdata = 32'h0020_0003;
            @(posedge clk); @(negedge clk); pw_rv = 0; pw_mrdy = 1; @(posedge clk); // L1 accept
            @(negedge clk); pw_mrdata = 32'h1000_000F; pw_mrdy = 1; @(posedge clk); // L2 accept -> ST_UPDATE (stalled by pw_urdy=0)
            @(negedge clk); pw_mrdy = 0;
            repeat(4) @(posedge clk);
            @(negedge clk); pw_urdy = 1; repeat(6) @(posedge clk);

            // iii) Exec walk (access=0), permission fail (U=0), format fault in 256M (unaligned leaf PFN) + A=1,D=1 fast path in 4K
            @(negedge clk); pw_uerr = 0; pw_acc = 2'd0; pw_va = 32'h1001_2000;
            pw_rv = 1; pw_mrdy = 0; pw_mrdata = 32'h0020_0003;
            @(posedge clk); @(negedge clk); pw_rv = 0; pw_mrdy = 1; @(posedge clk); // L1 accept
            @(negedge clk); pw_mrdata = 32'h1001_003F; pw_mrdy = 1; @(posedge clk); // A=1,D=1 valid 4K, unaligned 256M
            @(negedge clk); pw_mrdy = 0; repeat(6) @(posedge clk);

            // iv) Permission fail (U=0 with user_mode=1) in L2
            @(negedge clk); pw_va = 32'h1234_5000; pw_acc = 2'd1; pw_um = 1; pw_rv = 1; pw_mrdata = 32'h0020_0003; pw_mrdy = 1;
            @(posedge clk); @(negedge clk); pw_rv = 0;
            @(posedge clk); // L1 accept
            @(negedge clk); pw_mrdata = 32'h1000_0037; // U=0,X=1,W=1,V=1,A=1,D=1
            @(posedge clk); // L2 accept -> FAULT_PERM
            @(negedge clk); pw_mrdy = 0; repeat(6) @(posedge clk);

            // v) L1 bus error, L1 miss, L1 non-table, L2 bus error, L2 miss
            @(negedge clk); pw_merr = 1; pw_mrdy = 1; pw_rv = 1; @(posedge clk); @(negedge clk); pw_rv = 0; @(posedge clk);
            @(negedge clk); pw_merr = 0; pw_mrdata = 32'h0; pw_rv = 1; @(posedge clk); @(negedge clk); pw_rv = 0; @(posedge clk); // L1 miss
            @(negedge clk); pw_mrdata = 32'h1; pw_rv = 1; @(posedge clk); @(negedge clk); pw_rv = 0; @(posedge clk); // L1 format fault
            @(negedge clk); pw_mrdy = 0; repeat(4) @(posedge clk);

            // L2 bus error
            @(negedge clk); pw_rv = 1; pw_mrdy = 1; pw_mrdata = 32'h0020_0003; @(posedge clk); @(negedge clk); pw_rv = 0;
            @(posedge clk); // L1 accept
            @(negedge clk); pw_merr = 1; @(posedge clk); // L2 bus err
            @(negedge clk); pw_merr = 0; pw_mrdy = 0; repeat(5) @(posedge clk);

            // L2 miss
            @(negedge clk); pw_rv = 1; pw_mrdy = 1; pw_mrdata = 32'h0020_0003; @(posedge clk); @(negedge clk); pw_rv = 0;
            @(posedge clk); // L1 accept
            @(negedge clk); pw_mrdata = 32'h0; @(posedge clk); // L2 miss
            @(negedge clk); pw_mrdy = 0; repeat(5) @(posedge clk);

            // Brief sanity check that walker is idle again
            g = 0;
            while ((!pw_rr || !pw2_rr) && g < 50) begin @(posedge clk); g = g + 1; end
            if (g >= 50) begin
                $display("TIMEOUT PTW idle!");
                errors = errors + 1;
            end

            // vi) State-polled synchronous rst_n inside ST_L2 (2) and ST_UPDATE (4) -> ST_IDLE
            @(negedge clk); pw_va = 32'h1234_5000; pw_acc = 2'd1; pw_um = 1; pw_rv = 1; pw_mrdy = 1; pw_merr = 0; pw_mrdata = 32'h0020_0003;
            @(posedge clk); @(negedge clk); pw_rv = 0;
            @(posedge clk); @(negedge clk); pw_mrdy = 0; // L1 accepted -> now waiting in ST_L2!
            g = 0; while (u_pw_4k.state !== 3'd2 && g < 40) begin @(negedge clk); g = g + 1; end
            rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1; pw_urdy = 1;

            // Cover remaining mips_control COP1 / COP1X invalid encodings and LWC1/SWC1 branches
            c_fr = 1'b0;
            c_inst = {6'b010011, 5'd0, 5'd0, 5'd0, 5'd0, 6'h3f}; #1; // COP1X invalid func
            c_inst = {6'b010001, 5'b01111, 5'd0, 5'd0, 5'd0, 6'h00}; #1; // COP1 invalid rs
            c_inst = {6'b010001, 5'b10000, 5'd0, 5'd0, 5'd0, 6'h2f}; #1; // COP1 S invalid func
            c_inst = {6'b010001, 5'b10100, 5'd0, 5'd0, 5'd0, 6'h00}; #1; // COP1 W invalid func
            c_inst = {6'b010001, 5'b10101, 5'd0, 5'd0, 5'd0, 6'h00}; #1; // COP1 L invalid func
            c_inst = {6'b010001, 5'b10100, 5'd0, 5'd0, 5'd2, 6'h20}; #1; // COP1 W CVT.S.W
            c_inst = {6'b010001, 5'b10101, 5'd0, 5'd0, 5'd2, 6'h21}; #1; // COP1 L CVT.D.L
            c_inst = {6'b110001, 5'd1, 5'd2, 16'h0004}; #1; // LWC1
            c_inst = {6'b111001, 5'd1, 5'd2, 16'h0004}; #1; // SWC1
            c_fr = 1'b1;
            c_inst = {6'b010001, 5'b10101, 5'd0, 5'd0, 5'd3, 6'h21}; #1; // COP1 L CVT.D.L odd reg FR=1
            c_fr = 1'b0;
            if (errors == 0)
                $display("REGRESSION_TEST_SUCCESS cpu_blocks_cov");
            else
                $display("REGRESSION_TEST_FAILED cpu_blocks_cov errors=%0d", errors);
        end
        $finish;
    end
endmodule
