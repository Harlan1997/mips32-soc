// =============================================================================
// Targeted real Cond/Branch/Toggle closure bench (Wave P):
//   - mips_ejtag_unit (all 27 missed conds + 2 missed branches)
//   - l1_cache_nb (WB + WT instances: maint WB/inv, secondary_we, snoop racing
//     MSHR, pending_refill_match, maint_active drain)
//   - axi_timeout_guard (TIMEOUT_CYCLES=4: inhibit=0/1, ar/r/aw/w/b timeouts,
//     drain_w, backpressure s_rready/s_bready=0, multi-beat rlast)
//   - mips_rob_fifo (DEPTH=1 cutthrough_commit + DEPTH=4 late complete_valid)
//   - qspi_axi_xip (ENABLE_QUAD_IO=1, retry/timeout/abort/s_rready=0/wr_busy)
//   - axi_boot_rom (wr/rd backpressure, burst len>0, DECERR out-of-range)
//   - jtag_debug_top (efuse_jtag_lock=0->1, IR_AXI_CMD locked/unlocked,
//     m_*ready=0 stalls, tap_active=0/1)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_p_cond_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. mips_ejtag_unit
    // -------------------------------------------------------------------------
    reg        ej_rst_n = 1'b0, ej_iv = 1'b0, ej_ibd = 1'b0, ej_mv = 1'b0, ej_mw = 1'b0;
    reg [31:0] ej_iw = 0, ej_pc = 0, ej_ma = 0;
    reg        ej_nev = 1'b0, ej_dint = 1'b0, ej_pt = 1'b0;
    reg [4:0]  ej_nec = 0, ej_ca = 0;
    reg        ej_i0e = 0, ej_i1e = 0, ej_d0l = 0, ej_d0s = 0, ej_d1l = 0, ej_d1s = 0, ej_cwe = 0;
    reg [31:0] ej_i0a = 0, ej_i0m = 0, ej_i1a = 0, ej_i1m = 0;
    reg [31:0] ej_d0a = 0, ej_d0m = 0, ej_d1a = 0, ej_d1m = 0, ej_cw = 0;
    reg [2:0]  ej_cs = 0;
    wire [31:0] ej_cr, ej_tpc, ej_dreg, ej_depc, ej_desave;
    wire ej_chit, ej_dm, ej_dreq, ej_dv, ej_di;

    mips_ejtag_unit u_ejtag (
        .clk(clk), .rst_n(ej_rst_n),
        .inst_valid(ej_iv), .inst_word(ej_iw), .inst_pc(ej_pc), .inst_in_bd(ej_ibd),
        .mem_valid(ej_mv), .mem_is_write(ej_mw), .mem_addr(ej_ma),
        .norm_exc_valid(ej_nev), .norm_exc_code(ej_nec),
        .ejtag_dint(ej_dint), .ejtag_prob_trap(ej_pt),
        .ibp0_en(ej_i0e), .ibp0_addr(ej_i0a), .ibp0_mask(ej_i0m),
        .ibp1_en(ej_i1e), .ibp1_addr(ej_i1a), .ibp1_mask(ej_i1m),
        .dbp0_ld_en(ej_d0l), .dbp0_st_en(ej_d0s), .dbp0_addr(ej_d0a), .dbp0_mask(ej_d0m),
        .dbp1_ld_en(ej_d1l), .dbp1_st_en(ej_d1s), .dbp1_addr(ej_d1a), .dbp1_mask(ej_d1m),
        .cp0_we(ej_cwe), .cp0_addr(ej_ca), .cp0_sel(ej_cs), .cp0_wdata(ej_cw),
        .cp0_rdata(ej_cr), .cp0_reg_hit(ej_chit),
        .debug_mode(ej_dm), .debug_exc_req(ej_dreq), .deret_valid(ej_dv), .deret_illegal(ej_di),
        .debug_target_pc(ej_tpc), .debug_reg_out(ej_dreg), .depc_out(ej_depc), .desave_out(ej_desave)
    );

    // -------------------------------------------------------------------------
    // 2. l1_cache_nb (WB + WT)
    // -------------------------------------------------------------------------
    reg         c_rst_n = 1'b0;
    reg         wb_cv = 0, wb_cwe = 0, wb_cmi = 0, wb_rr = 1, wb_mrdy = 1, wb_mv = 0, wb_me = 0, wb_sv = 0;
    reg [3:0]   wb_cid = 0, wb_cbe = 4'hF;
    reg [4:0]   wb_cmop = 0;
    reg [31:0]  wb_ca = 0, wb_cw = 0, wb_cma = 0, wb_tw = 0, wb_ma = 0, wb_sa = 0;
    reg [255:0] wb_md = 0;
    wire [31:0] wb_tr, wb_rrdata, wb_mra, wb_csa;
    wire        wb_cmr, wb_cmd, wb_cme, wb_crdy, wb_rv, wb_re, wb_mrv, wb_mrwe, wb_csv;
    wire [3:0]  wb_rid, wb_mshr_o, wb_wb_o;
    wire [255:0] wb_mrw;

    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4), .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(1'b0)) u_l1_wb (
        .clk(clk), .rst_n(c_rst_n),
        .cpu_valid(wb_cv), .cpu_we(wb_cwe), .cpu_id(wb_cid), .cpu_addr(wb_ca), .cpu_wdata(wb_cw), .cpu_be(wb_cbe),
        .cache_maint_invalidate(wb_cmi), .cache_maint_op(wb_cmop), .cache_maint_addr(wb_cma),
        .cache_tag_wdata(wb_tw), .cache_tag_rdata(wb_tr),
        .cache_maint_ready(wb_cmr), .cache_maint_done(wb_cmd), .cache_maint_error(wb_cme),
        .cpu_ready(wb_crdy), .rsp_valid(wb_rv), .rsp_id(wb_rid), .rsp_rdata(wb_rrdata), .rsp_error(wb_re), .rsp_ready(wb_rr),
        .mem_req_valid(wb_mrv), .mem_req_we(wb_mrwe), .mem_req_addr(wb_mra), .mem_req_wdata(wb_mrw), .mem_req_ready(wb_mrdy),
        .mem_rsp_valid(wb_mv), .mem_rsp_addr(wb_ma), .mem_rsp_data(wb_md), .mem_rsp_error(wb_me),
        .mshr_occupancy(wb_mshr_o), .wb_occupancy(wb_wb_o),
        .coh_snoop_valid(wb_sv), .coh_snoop_addr(wb_sa), .coh_store_valid(wb_csv), .coh_store_addr(wb_csa)
    );

    reg         wt_cv = 0, wt_cwe = 0, wt_cmi = 0, wt_rr = 1, wt_mrdy = 1, wt_mv = 0, wt_me = 0, wt_sv = 0;
    reg [3:0]   wt_cid = 0, wt_cbe = 4'hF;
    reg [4:0]   wt_cmop = 0;
    reg [31:0]  wt_ca = 0, wt_cw = 0, wt_cma = 0, wt_tw = 0, wt_ma = 0, wt_sa = 0;
    reg [255:0] wt_md = 0;
    wire [31:0] wt_tr, wt_rrdata, wt_mra, wt_csa;
    wire        wt_cmr, wt_cmd, wt_cme, wt_crdy, wt_rv, wt_re, wt_mrv, wt_mrwe, wt_csv;
    wire [3:0]  wt_rid, wt_mshr_o, wt_wb_o;
    wire [255:0] wt_mrw;

    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4), .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(1'b1)) u_l1_wt (
        .clk(clk), .rst_n(c_rst_n),
        .cpu_valid(wt_cv), .cpu_we(wt_cwe), .cpu_id(wt_cid), .cpu_addr(wt_ca), .cpu_wdata(wt_cw), .cpu_be(wt_cbe),
        .cache_maint_invalidate(wt_cmi), .cache_maint_op(wt_cmop), .cache_maint_addr(wt_cma),
        .cache_tag_wdata(wt_tw), .cache_tag_rdata(wt_tr),
        .cache_maint_ready(wt_cmr), .cache_maint_done(wt_cmd), .cache_maint_error(wt_cme),
        .cpu_ready(wt_crdy), .rsp_valid(wt_rv), .rsp_id(wt_rid), .rsp_rdata(wt_rrdata), .rsp_error(wt_re), .rsp_ready(wt_rr),
        .mem_req_valid(wt_mrv), .mem_req_we(wt_mrwe), .mem_req_addr(wt_mra), .mem_req_wdata(wt_mrw), .mem_req_ready(wt_mrdy),
        .mem_rsp_valid(wt_mv), .mem_rsp_addr(wt_ma), .mem_rsp_data(wt_md), .mem_rsp_error(wt_me),
        .mshr_occupancy(wt_mshr_o), .wb_occupancy(wt_wb_o),
        .coh_snoop_valid(wt_sv), .coh_snoop_addr(wt_sa), .coh_store_valid(wt_csv), .coh_store_addr(wt_csa)
    );

    // -------------------------------------------------------------------------
    // 3. axi_timeout_guard (TIMEOUT_CYCLES=4)
    // -------------------------------------------------------------------------
    reg        tg_rst_n = 0, tg_clr = 0, tg_inh = 0;
    reg [3:0]  tg_sawid = 0, tg_sarid = 0, tg_mbid = 0, tg_mrid = 0;
    reg [31:0] tg_sawaddr = 0, tg_swdata = 0, tg_saraddr = 0, tg_mrdata = 0;
    reg [7:0]  tg_sawlen = 0, tg_sarlen = 0;
    reg [2:0]  tg_sawsize = 3'b010, tg_sarsize = 3'b010;
    reg [1:0]  tg_sawburst = 2'b01, tg_sarburst = 2'b01, tg_mbresp = 0, tg_mrresp = 0;
    reg [3:0]  tg_swstrb = 4'hF;
    reg        tg_sawv = 0, tg_swlast = 0, tg_swv = 0, tg_sbr = 1, tg_sarv = 0, tg_srr = 1;
    reg        tg_mawr = 1, tg_mwr = 1, tg_mbv = 0, tg_marr = 1, tg_mrlast = 0, tg_mrv = 0;
    wire       tg_sawr, tg_swr, tg_sbv, tg_sarr, tg_srlast, tg_srv;
    wire       tg_mawv, tg_mwlast, tg_mwv, tg_mbr, tg_marv, tg_mrr;
    wire       tg_to_irq, tg_to_is_wr;
    wire [31:0] tg_to_addr;
    wire [15:0] tg_to_cnt;
    wire [1:0] tg_sbresp, tg_srresp, tg_mawb, tg_marb;
    wire [2:0] tg_maws, tg_mars;
    wire [3:0] tg_sbid, tg_srid, tg_mawid, tg_mwstrb, tg_marid;
    wire [7:0] tg_mawl, tg_marl;
    wire [31:0] tg_srdata, tg_mawa, tg_mwdata, tg_mara;

    axi_timeout_guard #(.IDW(4), .AW(32), .DW(32), .TIMEOUT_CYCLES(4)) u_tg (
        .clk(clk), .rst_n(tg_rst_n), .timeout_clr(tg_clr), .timeout_inhibit(tg_inh),
        .s_awid(tg_sawid), .s_awaddr(tg_sawaddr), .s_awlen(tg_sawlen), .s_awsize(tg_sawsize), .s_awburst(tg_sawburst), .s_awvalid(tg_sawv), .s_awready(tg_sawr),
        .s_wdata(tg_swdata), .s_wstrb(tg_swstrb), .s_wlast(tg_swlast), .s_wvalid(tg_swv), .s_wready(tg_swr),
        .s_bid(tg_sbid), .s_bresp(tg_sbresp), .s_bvalid(tg_sbv), .s_bready(tg_sbr),
        .s_arid(tg_sarid), .s_araddr(tg_saraddr), .s_arlen(tg_sarlen), .s_arsize(tg_sarsize), .s_arburst(tg_sarburst), .s_arvalid(tg_sarv), .s_arready(tg_sarr),
        .s_rid(tg_srid), .s_rdata(tg_srdata), .s_rresp(tg_srresp), .s_rlast(tg_srlast), .s_rvalid(tg_srv), .s_rready(tg_srr),
        .m_awid(tg_mawid), .m_awaddr(tg_mawa), .m_awlen(tg_mawl), .m_awsize(tg_maws), .m_awburst(tg_mawb), .m_awvalid(tg_mawv), .m_awready(tg_mawr),
        .m_wdata(tg_mwdata), .m_wstrb(tg_mwstrb), .m_wlast(tg_mwlast), .m_wvalid(tg_mwv), .m_wready(tg_mwr),
        .m_bid(tg_mbid), .m_bresp(tg_mbresp), .m_bvalid(tg_mbv), .m_bready(tg_mbr),
        .m_arid(tg_marid), .m_araddr(tg_mara), .m_arlen(tg_marl), .m_arsize(tg_mars), .m_arburst(tg_marb), .m_arvalid(tg_marv), .m_arready(tg_marr),
        .m_rid(tg_mrid), .m_rdata(tg_mrdata), .m_rresp(tg_mrresp), .m_rlast(tg_mrlast), .m_rvalid(tg_mrv), .m_rready(tg_mrr),
        .timeout_irq(tg_to_irq), .timeout_is_write(tg_to_is_wr), .timeout_addr(tg_to_addr), .timeout_count(tg_to_cnt)
    );

    // -------------------------------------------------------------------------
    // 4. mips_rob_fifo (DEPTH=1 cutthrough + DEPTH=4)
    // -------------------------------------------------------------------------
    reg rb_rst_n = 0, rb_stall = 0, rb_flush = 0, rb_cv = 0, rb_ce = 0;
    reg rb_mav = 0, rb_mraa = 1, rb_mr = 0, rb_mw = 0, rb_rw = 1, rb_cpw = 0, rb_er = 0, rb_xr = 0, rb_xd = 0, rb_xt = 0, rb_bd = 0;
    reg [1:0] rb_ctag1 = 0, rb_m2r = 0;
    reg [1:0] rb_ctag4 = 0;
    reg [2:0] rb_mop = 0, rb_csel = 0, rb_top = 0;
    reg [4:0] rb_wa = 1, rb_rd = 1, rb_cra = 0, rb_xc = 0;
    reg [31:0] rb_cr = 0, rb_mdf = 0, rb_mex = 0, rb_mpc = 0, rb_mi = 0, rb_mrt = 0, rb_mdnpc = 0, rb_mdbi = 0;
    wire [0:0] rb1_atag, rb1_wtag;
    wire rb1_ar, rb1_hr, rb1_busy, rb1_wv;
    wire [1:0] rb4_atag, rb4_wtag;
    wire rb4_ar, rb4_hr, rb4_busy, rb4_wv;

    mips_rob_fifo #(.DEPTH(1), .READY_AT_ALLOC(1'b1)) u_rob1 (
        .clk(clk), .rst_n(rb_rst_n), .stall(rb_stall), .flush(rb_flush),
        .complete_valid(rb_cv), .complete_tag(rb_ctag1[0]), .complete_rdata(rb_cr), .complete_error(rb_ce),
        .mem_alloc_valid(rb_mav), .mem_ready_at_alloc(rb_mraa),
        .mem_rdata_fmt(rb_mdf), .mem_ex_out(rb_mex), .mem_pc_plus_8(rb_mpc), .mem_inst(rb_mi), .mem_val_rt(rb_mrt),
        .mem_mem_read(rb_mr), .mem_mem_write(rb_mw), .mem_mem_op(rb_mop), .mem_waddr(rb_wa), .mem_rd_addr(rb_rd),
        .mem_cp0_raddr(rb_cra), .mem_cp0_sel(rb_csel), .mem_reg_write(rb_rw), .mem_cp0_we(rb_cpw),
        .mem_is_eret(rb_er), .mem_tlb_op(rb_top), .mem_except_req(rb_xr), .mem_except_code(rb_xc),
        .mem_except_is_data(rb_xd), .mem_except_is_tlb_refill(rb_xt), .mem_bd(rb_bd),
        .mem_delay_slot_next_pc(rb_mdnpc), .mem_delay_slot_branch_inst(rb_mdbi), .mem_mem_to_reg(rb_m2r),
        .wb_valid(rb1_wv), .alloc_tag(rb1_atag), .alloc_ready(rb1_ar), .head_ready(rb1_hr), .busy(rb1_busy), .wb_tag(rb1_wtag)
    );

    mips_rob_fifo #(.DEPTH(4), .READY_AT_ALLOC(1'b1)) u_rob4 (
        .clk(clk), .rst_n(rb_rst_n), .stall(rb_stall), .flush(rb_flush),
        .complete_valid(rb_cv), .complete_tag(rb_ctag4), .complete_rdata(rb_cr), .complete_error(rb_ce),
        .mem_alloc_valid(rb_mav), .mem_ready_at_alloc(rb_mraa),
        .mem_rdata_fmt(rb_mdf), .mem_ex_out(rb_mex), .mem_pc_plus_8(rb_mpc), .mem_inst(rb_mi), .mem_val_rt(rb_mrt),
        .mem_mem_read(rb_mr), .mem_mem_write(rb_mw), .mem_mem_op(rb_mop), .mem_waddr(rb_wa), .mem_rd_addr(rb_rd),
        .mem_cp0_raddr(rb_cra), .mem_cp0_sel(rb_csel), .mem_reg_write(rb_rw), .mem_cp0_we(rb_cpw),
        .mem_is_eret(rb_er), .mem_tlb_op(rb_top), .mem_except_req(rb_xr), .mem_except_code(rb_xc),
        .mem_except_is_data(rb_xd), .mem_except_is_tlb_refill(rb_xt), .mem_bd(rb_bd),
        .mem_delay_slot_next_pc(rb_mdnpc), .mem_delay_slot_branch_inst(rb_mdbi), .mem_mem_to_reg(rb_m2r),
        .wb_valid(rb4_wv), .alloc_tag(rb4_atag), .alloc_ready(rb4_ar), .head_ready(rb4_hr), .busy(rb4_busy), .wb_tag(rb4_wtag)
    );

    // -------------------------------------------------------------------------
    // 5. qspi_axi_xip (ENABLE_QUAD_IO=1, COMMAND_TIMEOUT_CYCLES=16)
    // -------------------------------------------------------------------------
    reg        qx_rst_n = 0, qx_arv = 0, qx_rr = 1, qx_awv = 0, qx_wv = 0, qx_wl = 0, qx_br = 1, qx_miso = 0;
    reg [3:0]  qx_arid = 0, qx_awid = 0, qx_ws = 4'hF;
    reg [31:0] qx_ara = 0, qx_awa = 0, qx_wd = 0;
    reg [7:0]  qx_arl = 0, qx_awl = 0;
    wire       qx_arr, qx_rlast, qx_rv, qx_awr, qx_wr, qx_bv, qx_sclk, qx_csn, qx_mosi, qx_act;
    wire [3:0] qx_rid, qx_bid, qx_io_o, qx_io_oe;
    wire [31:0] qx_rd;
    wire [1:0] qx_rresp, qx_bresp;

    qspi_axi_xip #(.COMMAND_TIMEOUT_CYCLES(16), .ENABLE_QUAD_IO(1'b1), .ENDIAN_SWAP(1'b0)) u_xip (
        .clk(clk), .rst_n(qx_rst_n),
        .s_arid(qx_arid), .s_araddr(qx_ara), .s_arlen(qx_arl), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arlock(2'b00), .s_arcache(4'b0), .s_arprot(3'b0), .s_arvalid(qx_arv), .s_arready(qx_arr),
        .s_rid(qx_rid), .s_rdata(qx_rd), .s_rresp(qx_rresp), .s_rlast(qx_rlast), .s_rvalid(qx_rv), .s_rready(qx_rr),
        .s_awid(qx_awid), .s_awaddr(qx_awa), .s_awlen(qx_awl), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awlock(2'b00), .s_awcache(4'b0), .s_awprot(3'b0), .s_awvalid(qx_awv), .s_awready(qx_awr),
        .s_wdata(qx_wd), .s_wstrb(qx_ws), .s_wlast(qx_wl), .s_wvalid(qx_wv), .s_wready(qx_wr),
        .s_bid(qx_bid), .s_bresp(qx_bresp), .s_bvalid(qx_bv), .s_bready(qx_br),
        .spi_sclk(qx_sclk), .spi_cs_n(qx_csn), .spi_mosi(qx_mosi), .spi_miso(qx_miso),
        .qspi_io_o(qx_io_o), .qspi_io_oe(qx_io_oe), .active(qx_act)
    );

    // -------------------------------------------------------------------------
    // 6. axi_boot_rom
    // -------------------------------------------------------------------------
    reg        br_rst_n = 0, br_awv = 0, br_wv = 0, br_wl = 0, br_br = 1, br_arv = 0, br_rr = 1;
    reg [3:0]  br_awid = 0, br_arid = 0, br_ws = 4'hF;
    reg [7:0]  br_awl = 0, br_arl = 0;
    reg [31:0] br_awa = 32'h1FC0_0000, br_wd = 0, br_ara = 32'h1FC0_0000;
    wire       br_awr, br_wr, br_bv, br_arr, br_rlast, br_rv;
    wire [3:0] br_bid, br_rid;
    wire [1:0] br_bresp, br_rresp;
    wire [31:0] br_rd;

    axi_boot_rom u_brom (
        .clk(clk), .rst_n(br_rst_n),
        .s_awid(br_awid), .s_awaddr(br_awa), .s_awlen(br_awl), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awlock(2'b0), .s_awcache(4'b0), .s_awprot(3'b0), .s_awvalid(br_awv), .s_awready(br_awr),
        .s_wdata(br_wd), .s_wstrb(br_ws), .s_wlast(br_wl), .s_wvalid(br_wv), .s_wready(br_wr),
        .s_bid(br_bid), .s_bresp(br_bresp), .s_bvalid(br_bv), .s_bready(br_br),
        .s_arid(br_arid), .s_araddr(br_ara), .s_arlen(br_arl), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arlock(2'b0), .s_arcache(4'b0), .s_arprot(3'b0), .s_arvalid(br_arv), .s_arready(br_arr),
        .s_rid(br_rid), .s_rdata(br_rd), .s_rresp(br_rresp), .s_rlast(br_rlast), .s_rvalid(br_rv), .s_rready(br_rr)
    );

    // -------------------------------------------------------------------------
    // 7. jtag_debug_top (efuse_jtag_lock toggled + AXI ready stalls)
    // -------------------------------------------------------------------------
    reg        jt_rst_n = 0, jt_trst_n = 0, jt_lock = 0, jt_tck = 0, jt_tms = 1, jt_tdi = 0;
    reg        jt_awr = 0, jt_wr = 0, jt_bv = 0, jt_arr = 0, jt_rv = 0, jt_rlast = 0;
    reg [31:0] jt_rdata = 32'h1234_5678;
    wire       jt_tdo, jt_awv, jt_wl, jt_wv, jt_br, jt_arv, jt_rr;
    wire [3:0] jt_awid, jt_arid, jt_ws;
    wire [31:0] jt_awa, jt_wd, jt_ara;
    wire [7:0] jt_awl, jt_arl;
    wire [2:0] jt_aws, jt_ars, jt_awp, jt_arp;
    wire [1:0] jt_awb, jt_arb, jt_awlk, jt_arlk;
    wire [3:0] jt_awc, jt_arc;

    jtag_debug_top #(.DEBUG_LOCK_EN(1'b0)) u_jtag (
        .clk(clk), .rst_n(jt_rst_n), .efuse_jtag_lock(jt_lock),
        .tck(jt_tck), .trst_n(jt_trst_n), .tms(jt_tms), .tdi(jt_tdi), .tdo(jt_tdo),
        .m_awid(jt_awid), .m_awaddr(jt_awa), .m_awlen(jt_awl), .m_awsize(jt_aws), .m_awburst(jt_awb),
        .m_awlock(jt_awlk), .m_awcache(jt_awc), .m_awprot(jt_awp), .m_awvalid(jt_awv), .m_awready(jt_awr),
        .m_wdata(jt_wd), .m_wstrb(jt_ws), .m_wlast(jt_wl), .m_wvalid(jt_wv), .m_wready(jt_wr),
        .m_bid(4'h0), .m_bresp(2'b00), .m_bvalid(jt_bv), .m_bready(jt_br),
        .m_arid(jt_arid), .m_araddr(jt_ara), .m_arlen(jt_arl), .m_arsize(jt_ars), .m_arburst(jt_arb),
        .m_arlock(jt_arlk), .m_arcache(jt_arc), .m_arprot(jt_arp), .m_arvalid(jt_arv), .m_arready(jt_arr),
        .m_rid(4'h0), .m_rdata(jt_rdata), .m_rresp(2'b00), .m_rlast(jt_rlast), .m_rvalid(jt_rv), .m_rready(jt_rr)
    );

    task automatic tck_step(input bit tms_v, input bit tdi_v);
        jt_tms = tms_v; jt_tdi = tdi_v;
        #20 jt_tck = 1'b1; #20 jt_tck = 1'b0;
    endtask

    task automatic jt_load_ir(input [4:0] ir);
        int i;
        tck_step(1, 0); tck_step(1, 0); tck_step(0, 0); tck_step(0, 0); // SHIFT_IR
        for (i = 0; i < 5; i++) tck_step((i == 4), ir[i]);
        tck_step(1, 0); tck_step(0, 0); // UPDATE_IR -> RTI
    endtask

    task automatic jt_shift_dr65(input [64:0] d);
        int i;
        tck_step(1, 0); tck_step(0, 0); tck_step(0, 0); // SHIFT_DR
        for (i = 0; i < 65; i++) tck_step((i == 64), d[i]);
        tck_step(1, 0); tck_step(0, 0); // UPDATE_DR -> RTI
    endtask

    task automatic l1_wb_wait_done();
        int k;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (wb_cmd) break; end
    endtask

    initial begin
        // Reset all
        repeat (4) @(posedge clk);
        @(negedge clk);
        ej_rst_n = 1; c_rst_n = 1; tg_rst_n = 1; rb_rst_n = 1; qx_rst_n = 1; br_rst_n = 1; jt_rst_n = 1; jt_trst_n = 1;

        // ===== 1. mips_ejtag_unit full condition matrix =====
        // CP0 write while !DM with sel=0 and sel!=0, reg 23/24/31
        @(negedge clk); ej_cwe = 1; ej_ca = 5'd23; ej_cs = 3'd1; ej_cw = 32'h100; @(posedge clk);
        @(negedge clk); ej_cs = 3'd0; @(posedge clk); // !dbg_dm branch of 23
        @(negedge clk); ej_ca = 5'd24; @(posedge clk); // !dbg_dm branch of 24
        @(negedge clk); ej_ca = 5'd31; ej_cw = 32'hCAFE_BABE; @(posedge clk);
        @(negedge clk); ej_cwe = 0;

        // norm_exc_valid while !DM (line 212: 0 1)
        @(negedge clk); ej_nev = 1; ej_nec = 5'd8; @(posedge clk);
        @(negedge clk); ej_nev = 0;

        // SDBBP mismatch funct, DERET mismatch op/bit25/funct
        @(negedge clk); ej_iv = 1; ej_iw = 32'h7000_0000; ej_pc = 32'h1000; @(posedge clk); // SPECIAL2 non-SDBBP
        @(negedge clk); ej_iw = 32'h4200_0018; @(posedge clk); // COP0 CO=1 non-DERET (ERET)
        @(negedge clk); ej_iw = 32'h4000_001F; @(posedge clk); // COP0 CO=0
        @(negedge clk); ej_iw = 32'h0000_001F; @(posedge clk); // non-COP0
        @(negedge clk); ej_iv = 0; ej_iw = 32'h4200_001F; @(posedge clk); // iv=0 with DERET word

        // IBP0 / IBP1 miss variants (en=0, addr mismatch, mask)
        @(negedge clk); ej_iv = 1; ej_iw = 32'h0; ej_pc = 32'h2000; ej_i0e = 0; ej_i0a = 32'h2000; ej_i1e = 0; ej_i1a = 32'h3000; @(posedge clk);
        @(negedge clk); ej_i0e = 1; ej_i0a = 32'h2004; ej_i1e = 1; ej_i1a = 32'h2008; @(posedge clk);
        // Hit IBP1 alone (0 1 on ibp0||ibp1)
        @(negedge clk); ej_i1a = 32'h2000; ej_i1m = 32'h0; @(posedge clk);
        // Enter DM -> test norm_exc_valid while DM=1, cp0_we reg 23/24 while DM=1, DERET with SSt=1
        @(negedge clk); ej_iv = 0; ej_i0e = 0; ej_i1e = 0; ej_nev = 1; ej_nec = 5'hA; @(posedge clk);
        @(negedge clk); ej_nev = 0; ej_cwe = 1; ej_ca = 5'd23; ej_cs = 3'd0; ej_cw = 32'h100; @(posedge clk); // SSt=1
        @(negedge clk); ej_ca = 5'd24; ej_cw = 32'h8000_4000; @(posedge clk);
        // Check !DM terms on IBP/DBP/DSS while DM=1
        @(negedge clk); ej_cwe = 0; ej_iv = 1; ej_iw = 32'h0; ej_pc = 32'h4000; ej_i0e = 1; ej_i0a = 32'h4000;
        ej_mv = 1; ej_mw = 1; ej_d0s = 1; ej_d0a = 32'h5000; ej_ma = 32'h5000; @(posedge clk);
        // DERET exit with SSt=1 -> sst_armed=1
        @(negedge clk); ej_mv = 0; ej_d0s = 0; ej_i0e = 0; ej_iw = 32'h4200_001F; @(posedge clk);
        // SSt armed hit on SDBBP vs non-SDBBP
        @(negedge clk); ej_iw = 32'h7000_003F; ej_iv = 1; @(posedge clk); // SDBBP while sst_armed=1
        @(negedge clk); ej_iw = 32'h4200_001F; @(posedge clk); // DERET re-arms sst_armed=1
        @(negedge clk); ej_iv = 1; ej_iw = 32'h0; ej_pc = 32'h4004; @(posedge clk); // DSS triggers
        @(negedge clk); ej_iw = 32'h4200_001F; @(posedge clk); // exit again
        // DBP0/DBP1 ld & st miss/hit matrix
        @(negedge clk); ej_iv = 0; ej_cwe = 0; ej_mv = 1; ej_mw = 0; ej_ma = 32'h6000;
        ej_d0l = 0; ej_d0a = 32'h6000; ej_d1l = 0; ej_d1a = 32'h6000; @(posedge clk);
        @(negedge clk); ej_d0l = 1; ej_d0a = 32'h6004; ej_d1l = 1; ej_d1a = 32'h6004; @(posedge clk);
        @(negedge clk); ej_d0l = 0; ej_d1l = 0; ej_mw = 1; ej_d0s = 0; ej_d1s = 0; ej_d0a = 32'h6000; ej_d1a = 32'h6000; @(posedge clk);
        @(negedge clk); ej_d0s = 1; ej_d0a = 32'h6004; ej_d1s = 1; ej_d1a = 32'h6004; @(posedge clk);
        @(negedge clk); ej_d0s = 1; ej_d0a = 32'h6000; ej_d1s = 0; @(posedge clk); // hit dbp0_st (1 0 on ||)
        @(negedge clk); ej_mv = 0; ej_d0s = 0; ej_iv = 1; ej_iw = 32'h4200_001F; @(posedge clk);
        // Disable SSt and hit dbp1_ld & dbp1_st & dbp0_ld
        @(negedge clk); ej_iv = 0; ej_mv = 1; ej_mw = 0; ej_ma = 32'h7000; ej_d1l = 1; ej_d1a = 32'h7000; ej_d0l = 0; @(posedge clk);
        @(negedge clk); ej_mv = 0; ej_d1l = 0; ej_iv = 1; ej_iw = 32'h4200_001F; @(posedge clk);
        @(negedge clk); ej_iv = 0; ej_mv = 1; ej_mw = 1; ej_ma = 32'h7000; ej_d1s = 1; ej_d1a = 32'h7000; ej_d0s = 0; @(posedge clk);
        @(negedge clk); ej_mv = 0; ej_d1s = 0; ej_iv = 1; ej_iw = 32'h4200_001F; @(posedge clk);
        @(negedge clk); ej_iv = 0; ej_mv = 0; ej_dint = 1; @(posedge clk); // DINT
        @(negedge clk); ej_dint = 0; ej_iv = 1; ej_iw = 32'h4200_001F; @(posedge clk);
        // Clear sst_armed by entering DM via SDBBP, setting SSt=0, DERET
        @(negedge clk); ej_iv = 1; ej_iw = 32'h7000_003F; @(posedge clk);
        @(negedge clk); ej_iv = 0; ej_cwe = 1; ej_ca = 5'd23; ej_cs = 3'd0; ej_cw = 32'h0; @(posedge clk);
        @(negedge clk); ej_cwe = 0; ej_iv = 1; ej_iw = 32'h4200_001F; @(posedge clk);
        // Now !sst_armed with dbg_sst=0
        @(negedge clk); ej_iv = 1; ej_iw = 32'h0; ej_pc = 32'h8000; @(posedge clk);
        @(negedge clk); ej_iv = 0;
        // Also hit secondary miss with mw=0 when dbp0_st_en=1 and mw=1 when dbp0_ld_en=1
        @(negedge clk); ej_mv = 1; ej_mw = 1; ej_d0l = 1; ej_d0a = 32'h9000; ej_ma = 32'h9000; ej_d1l = 1; ej_d1a = 32'h9000; @(posedge clk);
        @(negedge clk); ej_mw = 0; ej_d0l = 0; ej_d1l = 0; ej_d0s = 1; ej_d1s = 1; @(posedge clk);
        @(negedge clk); ej_mv = 0; ej_d0s = 0; ej_d1s = 0;

        // ===== 2. l1_cache_nb (WB + WT) =====
        // Fill line 0x1000 (set 0) dirty via store miss + refill
        @(negedge clk); wb_cv = 1; wb_cwe = 1; wb_ca = 32'h1000; wb_cw = 32'hDEAD_BEEF; wb_cid = 4'h1; @(posedge clk);
        @(negedge clk); wb_cv = 0;
        // Merge secondary store on same line 0x1004 before refill completes
        @(negedge clk); wb_cv = 1; wb_cwe = 1; wb_ca = 32'h1004; wb_cw = 32'h1122_3344; wb_cid = 4'h2; @(posedge clk);
        @(negedge clk); wb_cv = 0;
        // Trigger snoop racing outstanding MSHR (coh_snoop_valid && snoop_mshr_match && !snoop_pending)
        @(negedge clk); wb_sv = 1; wb_sa = 32'h1000; @(posedge clk);
        // Send second snoop while snoop_pending==1 (1 1 0)
        @(negedge clk); wb_sv = 1; wb_sa = 32'h1000; @(posedge clk);
        @(negedge clk); wb_sv = 0;
        // Refill response -> hits pending_refill_match and secondary_we
        @(negedge clk); wb_mv = 1; wb_ma = 32'h1000; wb_md = {8{32'hAAAA_5555}}; @(posedge clk);
        @(negedge clk); wb_mv = 0;
        repeat (5) @(posedge clk);
        // Refill 0x1000 again dirty, then run CACHE Hit_Writeback_Invalidate (5'b10101)
        @(negedge clk); wb_cv = 1; wb_cwe = 1; wb_ca = 32'h1000; wb_cw = 32'hCAFE_0001; wb_cid = 4'h3; @(posedge clk);
        @(negedge clk); wb_cv = 0; wb_mv = 1; wb_ma = 32'h1000; wb_md = 256'd0; @(posedge clk);
        @(negedge clk); wb_mv = 0; repeat (4) @(posedge clk);
        // Cache maint while wb_count==0 & ready=1 with dirty matching line -> maint_active=1
        @(negedge clk); wb_mrdy = 0; wb_cmi = 1; wb_cmop = 5'b10101; wb_cma = 32'h1000; @(posedge clk);
        @(negedge clk); wb_cmi = 0; repeat (2) @(posedge clk);
        @(negedge clk); wb_mrdy = 1; l1_wb_wait_done();
        // Maint with cache_maint_ready==0 (while busy) and clean miss (maint_match=0)
        @(negedge clk); wb_cmi = 1; wb_cmop = 5'b10001; wb_cma = 32'h1000; @(posedge clk);
        @(negedge clk); wb_cmi = 0; repeat (2) @(posedge clk);
        // Fill 0x2000 dirty then hit snoop_apply on dirty line while snoop_pending=0 -> fill 0x2000 clean/evict
        @(negedge clk); wb_cv = 1; wb_cwe = 1; wb_ca = 32'h2000; wb_cw = 32'h5566_7788; @(posedge clk);
        @(negedge clk); wb_cv = 0; wb_mv = 1; wb_ma = 32'h2000; @(posedge clk);
        @(negedge clk); wb_mv = 0; repeat (3) @(posedge clk);
        // Evict clean line 0x3000 -> fill 0x3000 via load, then evict by 0x4000
        @(negedge clk); wb_cmi = 1; wb_cmop = 5'b10101; wb_cma = 32'h2000; @(posedge clk);
        @(negedge clk); wb_cmi = 0; repeat (4) @(posedge clk);
        @(negedge clk); wb_cv = 1; wb_cwe = 0; wb_ca = 32'h3000; @(posedge clk);
        @(negedge clk); wb_cv = 0; wb_mv = 1; wb_ma = 32'h3000; @(posedge clk);
        @(negedge clk); wb_mv = 0; repeat (3) @(posedge clk);
        @(negedge clk); wb_cv = 1; wb_cwe = 0; wb_ca = 32'h4000; @(posedge clk); // valid[set]=1, dirty[set]=0
        @(negedge clk); wb_cv = 0; wb_mv = 1; wb_ma = 32'h4000; @(posedge clk);
        @(negedge clk); wb_mv = 0; repeat (3) @(posedge clk);
        // Also WT store-hit (hit_push && cpu_we && WRITE_THROUGH_STORES) and secondary read on store miss
        @(negedge clk); wt_cv = 1; wt_cwe = 1; wt_ca = 32'h1000; wt_cw = 32'h1234_5678; @(posedge clk);
        @(negedge clk); wt_cv = 0;
        @(negedge clk); wt_cv = 1; wt_cwe = 0; wt_ca = 32'h1004; @(posedge clk); // secondary load on primary store
        @(negedge clk); wt_cv = 0; wt_mv = 1; wt_ma = 32'h1000; wt_md = 256'h99; @(posedge clk);
        @(negedge clk); wt_mv = 0; repeat (3) @(posedge clk);
        @(negedge clk); wt_cv = 1; wt_cwe = 1; wt_ca = 32'h1000; wt_cw = 32'h8765_4321; @(posedge clk); // WT store hit
        @(negedge clk); wt_cv = 0; repeat (3) @(posedge clk);
        // WT load hit (hit_push=1, cpu_we=0)
        @(negedge clk); wt_cv = 1; wt_cwe = 0; wt_ca = 32'h1000; @(posedge clk);
        @(negedge clk); wt_cv = 0; repeat (3) @(posedge clk);
        // Trigger wb_cmi while cache_maint_ready==0 (refill in flight)
        @(negedge clk); wb_cv = 1; wb_cwe = 0; wb_ca = 32'h5000; @(posedge clk);
        @(negedge clk); wb_cv = 0; wb_cmi = 1; wb_cmop = 5'b10101; wb_cma = 32'h5000; @(posedge clk);
        @(negedge clk); wb_cmi = 0; wb_mv = 1; wb_ma = 32'h5000; @(posedge clk);
        @(negedge clk); wb_mv = 0; repeat (4) @(posedge clk);
        // Trigger snoop_apply && snoop_pending (snoop arrives while pending on DIFFERENT line? No, same line after refill? Test both!)
        @(negedge clk); wb_cv = 1; wb_cwe = 1; wb_ca = 32'h6000; @(posedge clk);
        @(negedge clk); wb_cv = 0; wb_sv = 1; wb_sa = 32'h6000; @(posedge clk); // sets snoop_pending
        @(negedge clk); wb_sv = 0; wb_mv = 1; wb_ma = 32'h6000; @(posedge clk);
        @(negedge clk); wb_mv = 0; repeat (3) @(posedge clk);
        // Index-Store-Tag dirty line + hit maint_match with clean line (dirty=0)
        @(negedge clk); wb_cmi = 1; wb_cmop = 5'b01001; wb_cma = 32'h0000; wb_tw = 32'h0040_0001; @(posedge clk);
        @(negedge clk); wb_cmi = 0; @(posedge clk);
        @(negedge clk); wb_cmi = 1; wb_cmop = 5'b10101; wb_cma = 32'h0020; @(posedge clk); // clean match=1, wb=1, dirty=0
        @(negedge clk); wb_cmi = 0; repeat (2) @(posedge clk);

        // ===== 3. axi_timeout_guard =====
        // Normal read with s_rready=0 stall and multi-beat m_rlast=0 then m_rlast=1
        @(negedge clk); tg_sarv = 1; tg_sarlen = 8'd2; tg_marr = 1; tg_inh = 0; @(posedge clk);
        @(negedge clk); tg_sarv = 0; tg_mrv = 1; tg_mrlast = 0; tg_srr = 0; @(posedge clk);
        @(negedge clk); tg_srr = 1; @(posedge clk);
        @(negedge clk); tg_mrlast = 0; @(posedge clk); // beat 1
        @(negedge clk); tg_mrlast = 1; @(posedge clk); // beat 2
        @(negedge clk); tg_mrv = 0; tg_mrlast = 0; @(posedge clk);
        // AR timeout inhibited then enabled
        @(negedge clk); tg_inh = 1; tg_sarv = 1; tg_marr = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_inh = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_sarv = 0; repeat (3) @(posedge clk);
        // R timeout
        @(negedge clk); tg_clr = 1; @(posedge clk); @(negedge clk); tg_clr = 0;
        tg_sarv = 1; tg_marr = 1; tg_sarlen = 8'd1; @(posedge clk);
        @(negedge clk); tg_sarv = 0; tg_mrv = 0; repeat (8) @(posedge clk);
        // AW timeout inhibited then enabled
        @(negedge clk); tg_inh = 1; tg_sawv = 1; tg_mawr = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_inh = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_sawv = 0; tg_swv = 1; tg_swlast = 1; @(posedge clk);
        @(negedge clk); tg_swv = 0; tg_swlast = 0; repeat (3) @(posedge clk);
        // W timeout with inhibit then enabled, and drain_w
        @(negedge clk); tg_clr = 1; @(posedge clk); @(negedge clk); tg_clr = 0;
        tg_sawv = 1; tg_mawr = 1; @(posedge clk);
        @(negedge clk); tg_sawv = 0; tg_inh = 1; tg_swv = 1; tg_mwr = 0; tg_swlast = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_inh = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_swlast = 1; @(posedge clk);
        @(negedge clk); tg_swv = 0; tg_swlast = 0; repeat (3) @(posedge clk);
        // B timeout + s_bready=0
        @(negedge clk); tg_clr = 1; @(posedge clk); @(negedge clk); tg_clr = 0;
        tg_sawv = 1; tg_mawr = 1; @(posedge clk);
        @(negedge clk); tg_sawv = 0; tg_swv = 1; tg_mwr = 1; tg_swlast = 1; @(posedge clk);
        @(negedge clk); tg_swv = 0; tg_swlast = 0; tg_inh = 1; tg_mbv = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_inh = 0; repeat (6) @(posedge clk);
        @(negedge clk); tg_sawv = 1; tg_mawr = 1; @(posedge clk);
        @(negedge clk); tg_sawv = 0; tg_swv = 1; tg_mwr = 1; tg_swlast = 1; @(posedge clk);
        @(negedge clk); tg_swv = 0; tg_swlast = 0; tg_mbv = 1; tg_sbr = 0; repeat (2) @(posedge clk);
        @(negedge clk); tg_sbr = 1; @(posedge clk); @(negedge clk); tg_mbv = 0;

        // ===== 4. mips_rob_fifo (DEPTH=1 cutthrough + DEPTH=4) =====
        // Empty DEPTH=1 cutthrough_commit = 1
        @(negedge clk); rb_mav = 1; rb_mraa = 1; rb_stall = 0; @(posedge clk);
        // DEPTH=1 unready alloc -> buffered -> late complete
        @(negedge clk); rb_mraa = 0; @(posedge clk);
        @(negedge clk); rb_mav = 0; rb_cv = 1; rb_ctag1 = 0; rb_ctag4 = 0; rb_ce = 0; @(posedge clk);
        @(negedge clk); rb_cv = 0; @(posedge clk);
        // DEPTH=4 stall=1 alloc/complete with wrong tag (>DEPTH or invalid) + head_complete_now
        @(negedge clk); rb_mav = 1; rb_mraa = 0; rb_stall = 0; @(posedge clk); // alloc slot 0 (unready)
        @(negedge clk); rb_mav = 0; rb_cv = 1; rb_ctag4 = 2'd3; @(posedge clk); // invalid slot
        @(negedge clk); rb_ctag4 = 2'd0; rb_ce = 1; @(posedge clk); // complete head with error
        @(negedge clk); rb_cv = 0; rb_ce = 0; repeat (4) @(posedge clk);
        // Fill DEPTH=4 and complete non-head slot
        @(negedge clk); rb_mav = 1; rb_mraa = 0; @(posedge clk); @(posedge clk);
        @(negedge clk); rb_mav = 0; rb_cv = 1; rb_ctag4 = rb4_atag - 2'd1; @(posedge clk);
        @(negedge clk); rb_cv = 0; repeat (4) @(posedge clk);

        // ===== 5. qspi_axi_xip (QUAD=1, timeout/retry + write + rready=0) =====
        // Write path with awvalid/wvalid/bready=0
        @(negedge clk); qx_awv = 1; qx_awa = 32'h1000_0000; qx_br = 0; @(posedge clk);
        @(negedge clk); qx_awv = 0; qx_wv = 1; qx_wl = 0; @(posedge clk);
        @(negedge clk); qx_wl = 1; @(posedge clk);
        @(negedge clk); qx_wv = 0; qx_wl = 0; repeat (2) @(posedge clk);
        @(negedge clk); qx_br = 1; repeat (2) @(posedge clk);
        // Read burst len=1 with s_rready=0 stall -> lets cmd run and hit QUAD IO OE + poll + resp
        @(negedge clk); qx_arv = 1; qx_ara = 32'h1000_0004; qx_arl = 8'd1; qx_rr = 0; qx_miso = 1; @(posedge clk);
        @(negedge clk); qx_arv = 0;
        repeat (160) @(posedge clk);
        @(negedge clk); qx_rr = 1;
        repeat (180) @(posedge clk);

        // ===== 6. axi_boot_rom =====
        // Read burst len=2 with s_rready=0 stall, then out-of-range DECERR
        @(negedge clk); br_arv = 1; br_ara = 32'h1FC0_0000; br_arl = 8'd2; br_rr = 0; @(posedge clk);
        @(negedge clk); br_arv = 0; repeat (2) @(posedge clk);
        @(negedge clk); br_rr = 1; repeat (4) @(posedge clk);
        @(negedge clk); br_arv = 1; br_ara = 32'h1FD0_0000; br_arl = 8'd0; @(posedge clk);
        @(negedge clk); br_arv = 0; repeat (3) @(posedge clk);
        // Write burst len=1 with s_bready=0 stall and extra AW while busy/resp_valid
        @(negedge clk); br_awv = 1; br_awl = 8'd1; br_br = 0; @(posedge clk);
        @(negedge clk); br_wv = 1; br_wl = 0; @(posedge clk); // awv still 1 while wr_busy=1
        @(negedge clk); br_wl = 1; @(posedge clk);
        @(negedge clk); br_wv = 0; br_wl = 0; repeat (2) @(posedge clk); // awv still 1 while wr_resp_valid=1
        @(negedge clk); br_awv = 0; br_br = 1; repeat (2) @(posedge clk);

        // ===== 7. jtag_debug_top (efuse_jtag_lock=0->1, stalled AXI read/write) =====
        // First issue unlocked AXI write & read with m_*ready=0 stalls
        jt_load_ir(5'b00010); // IR_AXI_CMD
        jt_shift_dr65({1'b1, 32'h0000_1000, 32'hA5A5_5A5A});
        repeat (10) @(posedge clk);
        @(negedge clk); jt_awr = 1; @(posedge clk); @(negedge clk); jt_awr = 0;
        repeat (4) @(posedge clk);
        @(negedge clk); jt_wr = 1; @(posedge clk); @(negedge clk); jt_wr = 0;
        repeat (4) @(posedge clk);
        @(negedge clk); jt_bv = 1; @(posedge clk); @(negedge clk); jt_bv = 0;
        repeat (10) @(posedge clk);
        jt_shift_dr65({1'b0, 32'h0000_1004, 32'h0});
        repeat (10) @(posedge clk);
        @(negedge clk); jt_arr = 1; @(posedge clk); @(negedge clk); jt_arr = 0;
        repeat (4) @(posedge clk);
        @(negedge clk); jt_rv = 1; jt_rlast = 1; @(posedge clk); @(negedge clk); jt_rv = 0; jt_rlast = 0;
        repeat (10) @(posedge clk);
        // Assert efuse_jtag_lock=1, reset TAP via 5x TMS=1, attempt IR_AXI_CMD while locked!
        jt_lock = 1'b1;
        repeat (6) tck_step(1, 0); // TLR -> auth_unlocked = ~eff_lock_en = 0
        tck_step(0, 0); // RTI
        jt_load_ir(5'b00010);
        jt_shift_dr65({1'b1, 32'h0000_2000, 32'hDEAD_0001});
        repeat (10) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_p_cond_cov");
        $finish;
    end
endmodule
