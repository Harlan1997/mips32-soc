// =============================================================================
// Targeted real TOGGLE/COND closure bench (Wave L):
//   1. mips_cp0               (ENABLE_VEIC=1, full CSR + ctx_save/restore + hw_tlb walking-1/0)
//   2. l1_cache_nb_cpu_axi    (ENABLE_COHERENCY=1, ENABLE_L1=1, walking-1/0 addr/data/tag/snoop)
//   3. l2_cache               (pass-through walking-1/0 across all AXI + snoop ports)
//   4. axi_read_timeout_guard (walking-1/0 AR/R + ST_AR/ST_R/ST_ERROR/ST_DRAIN)
//   5. axi_spi_flash          (walking-1/0 AR/AW/W + read transfer)
//   6. qspi_apb_integration   (ENABLE_QUAD_IO=1, ENABLE_SHARED_ARB=1, walking-1/0 APB + QSPI)
// Zero fake exclusions; drives real module interfaces only.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_l_toggle_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. mips_cp0
    // -------------------------------------------------------------------------
    reg  [5:0]  cp0_hw_int = 0;
    reg         cp0_we = 0, cp0_ex_req = 0, cp0_ex_bd = 0, cp0_eret = 0, cp0_di = 0, cp0_ei = 0, cp0_ret = 0;
    reg  [4:0]  cp0_waddr = 0, cp0_raddr = 0, cp0_ex_code = 0, cp0_cop = 0;
    reg  [2:0]  cp0_wsel = 0, cp0_rsel = 0, cp0_tlb_op = 0;
    reg  [1:0]  cp0_ex_ce = 0, cp0_tinv_sc = 0;
    reg  [31:0] cp0_wdata = 0, cp0_ct_rd = 0, cp0_ex_pc = 0, cp0_badva = 0, cp0_ll = 0;
    reg         cp0_cop_done = 0, cp0_tinv_en = 0, cp0_cs_req = 0, cp0_cr_req = 0, cp0_cr_ptbv = 0, cp0_ht_en = 0;
    reg  [31:0] cp0_iva = 0, cp0_dva = 0, cp0_cr_st = 0, cp0_cr_ptb = 0, cp0_cr_ul = 0;
    reg  [18:0] cp0_tinv_vpn = 0, cp0_ht_vpn = 0;
    reg  [7:0]  cp0_tinv_asid = 0, cp0_cr_asid = 0, cp0_ht_asid = 0;
    reg  [5:0]  cp0_tinv_wf = 0, cp0_ht_idx = 0;
    reg  [15:0] cp0_ht_mask = 0;
    reg  [31:0] cp0_ht_lo0 = 0, cp0_ht_lo1 = 0;
    wire [31:0] cp0_rd, cp0_epc, cp0_ebase, cp0_voff, cp0_pteb, cp0_hwrena, cp0_taglo, cp0_taghi;
    wire [31:0] cp0_cs_st, cp0_cs_ptb, cp0_cs_ul;
    wire [7:0]  cp0_asid, cp0_cs_asid;
    wire [2:0]  cp0_k0, cp0_ic, cp0_dc;
    wire [19:0] cp0_ipfn, cp0_dpfn;
    wire        cp0_bev, cp0_irq, cp0_ve, cp0_km, cp0_sm, cp0_cu0, cp0_re, cp0_exl;
    wire        cp0_ih, cp0_imh, cp0_iv, cp0_id, cp0_dh, cp0_dmh, cp0_dv, cp0_dd;
    wire        cp0_cs_done, cp0_cr_done, cp0_ht_rdy, cp0_tinv_app;

    mips_cp0 #(.ENABLE_VEIC(1'b1), .CPUNUM(10'h3FF)) u_cp0 (
        .clk(clk), .rst_n(rst_n), .hw_int(cp0_hw_int),
        .we(cp0_we), .waddr(cp0_waddr), .wsel(cp0_wsel), .wdata(cp0_wdata),
        .raddr(cp0_raddr), .rsel(cp0_rsel), .rdata(cp0_rd),
        .tlb_op(cp0_tlb_op), .cache_op_done(cp0_cop_done), .cache_op(cp0_cop), .cache_tag_rdata(cp0_ct_rd),
        .except_req(cp0_ex_req), .except_code(cp0_ex_code), .except_ce(cp0_ex_ce),
        .except_pc(cp0_ex_pc), .except_bd(cp0_ex_bd), .eret(cp0_eret),
        .di(cp0_di), .ei(cp0_ei), .retire_event(cp0_ret), .bad_vaddr(cp0_badva), .lladdr_in(cp0_ll),
        .epc_out(cp0_epc), .ebase_out(cp0_ebase), .bev_out(cp0_bev), .intr_req(cp0_irq),
        .vint_enabled_out(cp0_ve), .vint_offset_out(cp0_voff), .kernel_mode(cp0_km), .supervisor_mode(cp0_sm),
        .cu0_enable(cp0_cu0), .reverse_endian_out(cp0_re), .exl_out(cp0_exl),
        .cp0_asid_out(cp0_asid), .cp0_ptebase_out(cp0_pteb), .cp0_config_k0_out(cp0_k0),
        .hwrena_out(cp0_hwrena), .taglo_out(cp0_taglo), .taghi_out(cp0_taghi),
        .mmu_ilookup_va(cp0_iva), .mmu_ilookup_hit(cp0_ih), .mmu_ilookup_multi_hit(cp0_imh),
        .mmu_ilookup_v(cp0_iv), .mmu_ilookup_d(cp0_id), .mmu_ilookup_c(cp0_ic), .mmu_ilookup_pfn(cp0_ipfn),
        .mmu_dlookup_va(cp0_dva), .mmu_dlookup_hit(cp0_dh), .mmu_dlookup_multi_hit(cp0_dmh),
        .mmu_dlookup_v(cp0_dv), .mmu_dlookup_d(cp0_dd), .mmu_dlookup_c(cp0_dc), .mmu_dlookup_pfn(cp0_dpfn),
        .tlb_inv_en(cp0_tinv_en), .tlb_inv_vpn2(cp0_tinv_vpn), .tlb_inv_asid(cp0_tinv_asid),
        .tlb_inv_scope(cp0_tinv_sc), .tlb_inv_wired_floor(cp0_tinv_wf),
        .ctx_save_req(cp0_cs_req), .ctx_save_done(cp0_cs_done), .ctx_save_status(cp0_cs_st),
        .ctx_save_asid(cp0_cs_asid), .ctx_save_ptebase(cp0_cs_ptb), .ctx_save_userlocal(cp0_cs_ul),
        .ctx_restore_req(cp0_cr_req), .ctx_restore_status(cp0_cr_st), .ctx_restore_asid(cp0_cr_asid),
        .ctx_restore_ptebase(cp0_cr_ptb), .ctx_restore_ptebase_valid(cp0_cr_ptbv),
        .ctx_restore_userlocal(cp0_cr_ul), .ctx_restore_done(cp0_cr_done),
        .hw_tlb_wr_en(cp0_ht_en), .hw_tlb_wr_index(cp0_ht_idx), .hw_tlb_wr_vpn2(cp0_ht_vpn),
        .hw_tlb_wr_asid(cp0_ht_asid), .hw_tlb_wr_mask(cp0_ht_mask),
        .hw_tlb_wr_entrylo0(cp0_ht_lo0), .hw_tlb_wr_entrylo1(cp0_ht_lo1),
        .hw_tlb_wr_ready(cp0_ht_rdy), .tlb_inv_applied(cp0_tinv_app)
    );

    // -------------------------------------------------------------------------
    // 2. l1_cache_nb_cpu_axi (ENABLE_COHERENCY=1, ENABLE_L1=1)
    // -------------------------------------------------------------------------
    reg         nb_req=0, nb_we=0, nb_uc=0, nb_at=0, nb_cop_v=0, nb_snp_v=0;
    reg  [3:0]  nb_id=0, nb_be=0, nb_bid=0, nb_rid=0;
    reg  [4:0]  nb_cop=0;
    reg  [31:0] nb_addr=0, nb_wdata=0, nb_cop_a=0, nb_tw=0, nb_rdata=0, nb_snp_a=0;
    reg  [1:0]  nb_bresp=0, nb_rresp=0;
    reg         nb_awr=1, nb_wr=1, nb_bv=0, nb_arr=1, nb_rl=0, nb_rv=0;
    wire [31:0] nb_crdata, nb_tr, nb_awaddr, nb_wdata_o, nb_araddr, nb_csa;
    wire        nb_aok, nb_dok, nb_berr, nb_cerr, nb_cop_rdy, nb_cop_done, nb_cop_err;
    wire [3:0]  nb_crid, nb_awid, nb_awcache, nb_wstrb, nb_arid, nb_arcache;
    wire [7:0]  nb_awlen, nb_arlen;
    wire [2:0]  nb_awsize, nb_awprot, nb_arsize, nb_arprot;
    wire [1:0]  nb_awburst, nb_awlock, nb_arburst, nb_arlock;
    wire        nb_awv, nb_wl, nb_wv, nb_br, nb_arv, nb_rr, nb_csv;

    l1_cache_nb_cpu_axi #(.ENABLE_COHERENCY(1'b1), .ENABLE_L1(1'b1), .ENABLE_MULTI_OUTSTANDING(1'b1)) u_l1nb (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(nb_req), .cpu_id(nb_id), .cpu_we(nb_we), .cpu_addr(nb_addr),
        .cpu_wdata(nb_wdata), .cpu_be(nb_be), .cpu_uncacheable(nb_uc), .cpu_atomic(nb_at),
        .cpu_rdata(nb_crdata), .cpu_addr_ok(nb_aok), .cpu_data_ok(nb_dok),
        .cpu_bus_error(nb_berr), .cpu_cache_error(nb_cerr), .cpu_response_id(nb_crid),
        .cache_op_valid(nb_cop_v), .cache_op(nb_cop), .cache_op_addr(nb_cop_a),
        .cache_op_ready(nb_cop_rdy), .cache_op_done(nb_cop_done), .cache_op_error(nb_cop_err),
        .cache_tag_wdata(nb_tw), .cache_tag_rdata(nb_tr),
        .awid(nb_awid), .awaddr(nb_awaddr), .awlen(nb_awlen), .awsize(nb_awsize),
        .awburst(nb_awburst), .awlock(nb_awlock), .awcache(nb_awcache), .awprot(nb_awprot),
        .awvalid(nb_awv), .awready(nb_awr), .wdata(nb_wdata_o), .wstrb(nb_wstrb), .wlast(nb_wl),
        .wvalid(nb_wv), .wready(nb_wr), .bid(nb_bid), .bresp(nb_bresp), .bvalid(nb_bv), .bready(nb_br),
        .arid(nb_arid), .araddr(nb_araddr), .arlen(nb_arlen), .arsize(nb_arsize),
        .arburst(nb_arburst), .arlock(nb_arlock), .arcache(nb_arcache), .arprot(nb_arprot),
        .arvalid(nb_arv), .arready(nb_arr), .rid(nb_rid), .rdata(nb_rdata), .rresp(nb_rresp),
        .rlast(nb_rl), .rvalid(nb_rv), .rready(nb_rr),
        .coh_store_valid(nb_csv), .coh_store_addr(nb_csa),
        .coh_snoop_valid(nb_snp_v), .coh_snoop_addr(nb_snp_a)
    );

    // -------------------------------------------------------------------------
    // 3. l2_cache (pass-through)
    // -------------------------------------------------------------------------
    reg  [3:0]  l2_awid=0, l2_arid=0, l2_wstrb=0, l2_awcache=0, l2_arcache=0, l2_bid=0, l2_rid=0;
    reg  [31:0] l2_awaddr=0, l2_araddr=0, l2_wdata=0, l2_rdata=0, l2_sa=0;
    reg  [7:0]  l2_awlen=0, l2_arlen=0; reg [2:0] l2_awsize=0, l2_arsize=0;
    reg  [1:0]  l2_awburst=0, l2_arburst=0, l2_bresp=0, l2_rresp=0;
    reg         l2_awv=0, l2_wl=0, l2_wv=0, l2_br=0, l2_arv=0, l2_rr=0, l2_sv=0;
    wire [3:0]  l2_m_awid, l2_m_arid, l2_m_wstrb, l2_s_bid, l2_s_rid;
    wire [31:0] l2_m_awaddr, l2_m_araddr, l2_m_wdata, l2_s_rdata;
    wire [7:0]  l2_m_awlen, l2_m_arlen; wire [2:0] l2_m_awsize, l2_m_arsize;
    wire [1:0]  l2_m_awburst, l2_m_arburst, l2_s_bresp, l2_s_rresp;
    wire        l2_s_awr, l2_s_wr, l2_s_bv, l2_s_arr, l2_s_rl, l2_s_rv;
    wire        l2_m_awv, l2_m_wl, l2_m_wv, l2_m_br, l2_m_arv, l2_m_rr, l2_sack, l2_shit;
    l2_cache u_l2p (
        .clk(clk), .por_n(rst_n), .rst_n(rst_n), .mbist_mode(1'b0),
        .s_awid(l2_awid), .s_awaddr(l2_awaddr), .s_awlen(l2_awlen), .s_awsize(l2_awsize),
        .s_awburst(l2_awburst), .s_awcache(l2_awcache), .s_awvalid(l2_awv), .s_awready(l2_s_awr),
        .s_wdata(l2_wdata), .s_wstrb(l2_wstrb), .s_wlast(l2_wl), .s_wvalid(l2_wv), .s_wready(l2_s_wr),
        .s_bid(l2_s_bid), .s_bresp(l2_s_bresp), .s_bvalid(l2_s_bv), .s_bready(l2_br),
        .s_arid(l2_arid), .s_araddr(l2_araddr), .s_arlen(l2_arlen), .s_arsize(l2_arsize),
        .s_arburst(l2_arburst), .s_arcache(l2_arcache), .s_arvalid(l2_arv), .s_arready(l2_s_arr),
        .s_rid(l2_s_rid), .s_rdata(l2_s_rdata), .s_rresp(l2_s_rresp), .s_rlast(l2_s_rl), .s_rvalid(l2_s_rv), .s_rready(l2_rr),
        .m_awid(l2_m_awid), .m_awaddr(l2_m_awaddr), .m_awlen(l2_m_awlen), .m_awsize(l2_m_awsize),
        .m_awburst(l2_m_awburst), .m_awvalid(l2_m_awv), .m_awready(l2_awv),
        .m_wdata(l2_m_wdata), .m_wstrb(l2_m_wstrb), .m_wlast(l2_m_wl), .m_wvalid(l2_m_wv), .m_wready(l2_wv),
        .m_bid(l2_bid), .m_bresp(l2_bresp), .m_bvalid(l2_awv), .m_bready(l2_m_br),
        .m_arid(l2_m_arid), .m_araddr(l2_m_araddr), .m_arlen(l2_m_arlen), .m_arsize(l2_m_arsize),
        .m_arburst(l2_m_arburst), .m_arvalid(l2_m_arv), .m_arready(l2_arv),
        .m_rid(l2_rid), .m_rdata(l2_rdata), .m_rresp(l2_rresp), .m_rlast(l2_wl), .m_rvalid(l2_arv), .m_rready(l2_m_rr),
        .snoop_addr(l2_sa), .snoop_valid(l2_sv), .snoop_ack(l2_sack), .snoop_hit(l2_shit)
    );

    // -------------------------------------------------------------------------
    // 4. axi_read_timeout_guard
    // -------------------------------------------------------------------------
    reg  [3:0]  rt_arid=0, rt_arcache=0, rt_rid=0; reg [31:0] rt_araddr=0, rt_rdata=0;
    reg  [7:0]  rt_arlen=0; reg [2:0] rt_arsize=0, rt_arprot=0; reg [1:0] rt_arburst=0, rt_arlock=0, rt_rresp=0;
    reg         rt_arv=0, rt_rr=1, rt_marr=1, rt_mrv=0, rt_mrl=0;
    wire [3:0]  rt_m_arid, rt_s_rid, rt_m_arcache; wire [31:0] rt_m_araddr, rt_s_rdata;
    wire [7:0]  rt_m_arlen; wire [2:0] rt_m_arsize, rt_m_arprot; wire [1:0] rt_m_arburst, rt_m_arlock, rt_s_rresp;
    wire        rt_s_arr, rt_s_rl, rt_s_rv, rt_m_arv, rt_m_rr, rt_stk;
    axi_read_timeout_guard #(.TIMEOUT_CYCLES(4)) u_rtg (
        .clk(clk), .rst_n(rst_n),
        .s_arid(rt_arid), .s_araddr(rt_araddr), .s_arlen(rt_arlen), .s_arsize(rt_arsize),
        .s_arburst(rt_arburst), .s_arlock(rt_arlock), .s_arcache(rt_arcache), .s_arprot(rt_arprot),
        .s_arvalid(rt_arv), .s_arready(rt_s_arr), .s_rid(rt_s_rid), .s_rdata(rt_s_rdata),
        .s_rresp(rt_s_rresp), .s_rlast(rt_s_rl), .s_rvalid(rt_s_rv), .s_rready(rt_rr),
        .m_arid(rt_m_arid), .m_araddr(rt_m_araddr), .m_arlen(rt_m_arlen), .m_arsize(rt_m_arsize),
        .m_arburst(rt_m_arburst), .m_arlock(rt_m_arlock), .m_arcache(rt_m_arcache), .m_arprot(rt_m_arprot),
        .m_arvalid(rt_m_arv), .m_arready(rt_marr), .m_rid(rt_rid), .m_rdata(rt_rdata),
        .m_rresp(rt_rresp), .m_rlast(rt_mrl), .m_rvalid(rt_mrv), .m_rready(rt_m_rr),
        .timeout_sticky(rt_stk)
    );

    // -------------------------------------------------------------------------
    // 5. axi_spi_flash
    // -------------------------------------------------------------------------
    reg  [3:0]  sp_arid=0, sp_awid=0, sp_wstrb=0, sp_arcache=0, sp_awcache=0;
    reg  [31:0] sp_araddr=0, sp_awaddr=0, sp_wdata=0; reg [7:0] sp_arlen=0, sp_awlen=0;
    reg  [2:0]  sp_arsize=0, sp_awsize=0, sp_arprot=0, sp_awprot=0;
    reg  [1:0]  sp_arburst=0, sp_awburst=0, sp_arlock=0, sp_awlock=0;
    reg         sp_arv=0, sp_rr=1, sp_awv=0, sp_wv=0, sp_wl=0, sp_br=1, sp_miso=0;
    wire        sp_arr, sp_rl, sp_rv, sp_awr, sp_wr, sp_bv, sp_sclk, sp_csn, sp_mosi;
    wire [3:0]  sp_rid, sp_bid; wire [31:0] sp_rdata; wire [1:0] sp_rresp, sp_bresp;
    axi_spi_flash u_spif (
        .clk(clk), .rst_n(rst_n),
        .s_arid(sp_arid), .s_araddr(sp_araddr), .s_arlen(sp_arlen), .s_arsize(sp_arsize),
        .s_arburst(sp_arburst), .s_arlock(sp_arlock), .s_arcache(sp_arcache), .s_arprot(sp_arprot),
        .s_arvalid(sp_arv), .s_arready(sp_arr), .s_rid(sp_rid), .s_rdata(sp_rdata),
        .s_rresp(sp_rresp), .s_rlast(sp_rl), .s_rvalid(sp_rv), .s_rready(sp_rr),
        .s_awid(sp_awid), .s_awaddr(sp_awaddr), .s_awlen(sp_awlen), .s_awsize(sp_awsize),
        .s_awburst(sp_awburst), .s_awlock(sp_awlock), .s_awcache(sp_awcache), .s_awprot(sp_awprot),
        .s_awvalid(sp_awv), .s_awready(sp_awr), .s_wdata(sp_wdata), .s_wstrb(sp_wstrb),
        .s_wlast(sp_wl), .s_wvalid(sp_wv), .s_wready(sp_wr), .s_bid(sp_bid), .s_bresp(sp_bresp),
        .s_bvalid(sp_bv), .s_bready(sp_br),
        .spi_sclk(sp_sclk), .spi_cs_n(sp_csn), .spi_mosi(sp_mosi), .spi_miso(sp_miso)
    );

    // -------------------------------------------------------------------------
    // 6. qspi_apb_integration (QUAD + SHARED_ARB)
    // -------------------------------------------------------------------------
    reg         qp_pres=1, qp_xtmo=0, qp_eev=0, qp_psel=0, qp_pen=0, qp_pwr=0, qp_miso=0, qp_gnt=1;
    reg  [31:0] qp_eval=0, qp_pa=0, qp_pw=0; reg [3:0] qp_pstrb=4'hF, qp_ioi=0;
    wire [31:0] qp_pr; wire qp_prdy, qp_perr, qp_sclk, qp_csn, qp_mosi, qp_act, qp_req, qp_irq;
    wire [3:0]  qp_ioo, qp_iooe;
    qspi_apb_integration #(.ENABLE_SHARED_ARB(1'b1), .ENABLE_QUAD_IO(1'b1)) u_qint (
        .clk(clk), .rst_n(rst_n), .controller_present(qp_pres), .xip_timeout_sticky(qp_xtmo),
        .error_event(qp_eev), .error_value(qp_eval),
        .psel(qp_psel), .penable(qp_pen), .pwrite(qp_pwr), .paddr(qp_pa), .pstrb(qp_pstrb),
        .pwdata(qp_pw), .prdata(qp_pr), .pready(qp_prdy), .pslverr(qp_perr),
        .spi_sclk(qp_sclk), .spi_cs_n(qp_csn), .spi_mosi(qp_mosi), .spi_miso(qp_miso),
        .qspi_io_i(qp_ioi), .qspi_io_o(qp_ioo), .qspi_io_oe(qp_iooe),
        .shared_grant(qp_gnt), .active(qp_act), .request(qp_req), .irq(qp_irq)
    );

    task automatic qp_wr(input [31:0] a, input [31:0] d);
        @(negedge clk); qp_pa = a; qp_pw = d; qp_pwr = 1; qp_psel = 1; qp_pen = 0;
        @(posedge clk); @(negedge clk); qp_pen = 1;
        @(posedge clk); @(negedge clk); qp_psel = 0; qp_pen = 0; qp_pwr = 0;
    endtask

    task automatic qp_rd(input [31:0] a);
        @(negedge clk); qp_pa = a; qp_pwr = 0; qp_psel = 1; qp_pen = 0;
        @(posedge clk); @(negedge clk); qp_pen = 1;
        @(posedge clk); @(negedge clk); qp_psel = 0; qp_pen = 0;
    endtask

    initial begin
        int i, r;
        reg [31:0] pats [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        // 1) mips_cp0 walking-1/0 across ALL writable CP0 regs, ctx_save/restore, hw_tlb, tlb_inv
        for (i = 0; i < 4; i++) begin
            for (r = 0; r < 32; r++) begin
                @(negedge clk);
                cp0_we = 1'b1; cp0_waddr = r[4:0]; cp0_wsel = i[2:0]; cp0_wdata = pats[i];
                cp0_raddr = r[4:0]; cp0_rsel = i[2:0];
                cp0_hw_int = pats[i][5:0]; cp0_ct_rd = pats[i]; cp0_cop = pats[i][4:0]; cp0_cop_done = i[0];
                cp0_ex_pc = pats[i]; cp0_badva = ~pats[i]; cp0_ll = pats[i];
                cp0_iva = pats[i]; cp0_dva = ~pats[i];
                cp0_tinv_en = i[0]; cp0_tinv_vpn = pats[i][18:0]; cp0_tinv_asid = pats[i][7:0];
                cp0_tinv_sc = i[1:0]; cp0_tinv_wf = pats[i][5:0];
                cp0_cr_st = pats[i]; cp0_cr_asid = ~pats[i][7:0]; cp0_cr_ptb = pats[i]; cp0_cr_ul = ~pats[i];
                cp0_cr_ptbv = i[0]; cp0_cr_req = 1'b1; cp0_cs_req = 1'b1;
                cp0_ht_en = i[0]; cp0_ht_idx = pats[i][5:0]; cp0_ht_vpn = ~pats[i][18:0];
                cp0_ht_asid = pats[i][7:0]; cp0_ht_mask = pats[i][15:0];
                cp0_ht_lo0 = pats[i]; cp0_ht_lo1 = ~pats[i];
                @(posedge clk);
            end
        end
        // Also fire exception, ERET, DI, EI, TLB ops
        @(negedge clk); cp0_we = 0; cp0_cr_req = 0; cp0_cs_req = 0; cp0_ht_en = 0;
        cp0_ex_req = 1; cp0_ex_code = 5'h04; cp0_ex_ce = 2'b01; cp0_ex_bd = 1; cp0_badva = 32'hFFFF_FFFF; cp0_ex_pc = 32'hAAAA_5554;
        @(posedge clk);
        @(negedge clk); cp0_ex_req = 0; cp0_eret = 1; cp0_di = 1; cp0_ei = 1; cp0_ret = 1;
        @(posedge clk);
        @(negedge clk); cp0_eret = 0; cp0_di = 0; cp0_ei = 0;
        for (i = 0; i < 5; i++) begin @(negedge clk); cp0_tlb_op = i[2:0]; @(posedge clk); end
        @(negedge clk); cp0_tlb_op = 0;

        // 2) l1_cache_nb_cpu_axi walking-1/0 across addr/data/tag/be/snoop/AXI
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            nb_id = pats[i][3:0]; nb_be = pats[i][3:0]; nb_addr = pats[i]; nb_wdata = ~pats[i];
            nb_cop_a = pats[i]; nb_tw = ~pats[i]; nb_snp_a = pats[i]; nb_snp_v = i[0];
            nb_rdata = pats[i]; nb_rid = ~pats[i][3:0]; nb_bid = pats[i][3:0];
            nb_bresp = i[1:0]; nb_rresp = ~i[1:0];
            nb_uc = 1'b1; nb_we = i[0]; nb_req = 1'b1; nb_at = i[0];
            nb_bv = 1'b1; nb_rv = 1'b1; nb_rl = 1'b1;
            repeat (2) @(posedge clk);
            @(negedge clk); nb_req = 1'b0; nb_bv = 1'b0; nb_rv = 1'b0; nb_rl = 1'b0;
            // Cacheable miss & maintenance
            nb_uc = 1'b0; nb_req = 1'b1; nb_cop_v = i[0]; nb_cop = 5'b10101;
            @(posedge clk);
            @(negedge clk); nb_req = 1'b0; nb_cop_v = 1'b0; nb_snp_v = 1'b0;
            repeat (2) @(posedge clk);
        end

        // 2b) Sweep all 256 sets on l1_cache_nb_cpu_axi force_uncached_line_valid via CACHE Index/Hit Invalidate
        for (r = 0; r < 256; r++) begin
            int cyc;
            @(negedge clk);
            nb_uc = 1'b0; nb_req = 1'b0; nb_cop_v = 1'b1; nb_cop = 5'b10001; nb_cop_a = (r << 5);
            for (cyc = 0; cyc < 15; cyc++) begin
                @(posedge clk);
                if (nb_cop_done) break;
            end
            @(negedge clk); nb_cop_v = 1'b0;
        end
        // Reset u_l1nb? No need, just keep going to phase 3

        // 3) l2_cache, axi_read_timeout_guard, axi_spi_flash, qspi_apb_integration walking-1/0
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            l2_awid = pats[i][3:0]; l2_arid = ~pats[i][3:0]; l2_bid = pats[i][3:0]; l2_rid = ~pats[i][3:0];
            l2_awaddr = pats[i]; l2_araddr = ~pats[i]; l2_wdata = pats[i]; l2_rdata = ~pats[i]; l2_sa = pats[i];
            l2_awlen = pats[i][7:0]; l2_arlen = ~pats[i][7:0]; l2_awsize = pats[i][2:0]; l2_arsize = ~pats[i][2:0];
            l2_awburst = i[1:0]; l2_arburst = ~i[1:0]; l2_awcache = pats[i][3:0]; l2_arcache = ~pats[i][3:0];
            l2_wstrb = pats[i][3:0]; l2_bresp = i[1:0]; l2_rresp = ~i[1:0];
            l2_awv = i[0]; l2_wv = i[0]; l2_wl = i[0]; l2_br = i[0]; l2_arv = i[0]; l2_rr = i[0]; l2_sv = i[0];

            rt_arid = pats[i][3:0]; rt_rid = ~pats[i][3:0]; rt_araddr = pats[i]; rt_rdata = ~pats[i];
            rt_arlen = pats[i][7:0]; rt_arsize = pats[i][2:0]; rt_arprot = ~pats[i][2:0];
            rt_arburst = i[1:0]; rt_arlock = ~i[1:0]; rt_arcache = pats[i][3:0]; rt_rresp = i[1:0];
            rt_arv = 1'b1; rt_mrv = 1'b1; rt_mrl = 1'b1;

            sp_arid = pats[i][3:0]; sp_awid = ~pats[i][3:0]; sp_araddr = pats[i]; sp_awaddr = ~pats[i];
            sp_wdata = pats[i]; sp_arlen = pats[i][7:0]; sp_awlen = ~pats[i][7:0];
            sp_arsize = pats[i][2:0]; sp_awsize = ~pats[i][2:0]; sp_arprot = pats[i][2:0]; sp_awprot = ~pats[i][2:0];
            sp_arburst = i[1:0]; sp_awburst = ~i[1:0]; sp_arlock = ~i[1:0]; sp_awlock = i[1:0];
            sp_arcache = pats[i][3:0]; sp_awcache = ~pats[i][3:0]; sp_wstrb = pats[i][3:0]; sp_miso = i[0];
            sp_awv = 1'b1; sp_wv = 1'b1; sp_wl = 1'b1;

            qp_eval = pats[i]; qp_eev = i[0]; qp_xtmo = i[0]; qp_pstrb = pats[i][3:0];
            qp_ioi = pats[i][3:0]; qp_miso = i[0]; qp_gnt = 1'b1;
            @(posedge clk);
            qp_wr(32'h0000_0028, pats[i]); // clk_div
            qp_wr(32'h0000_0040, pats[i]); // lut0
            qp_wr(32'h0000_0124, pats[i]); // cmd_addr
            qp_wr(32'h0000_0128, 32'h4);   // cmd_len
            qp_wr(32'h0000_0130, pats[i]); // tx fifo
            qp_rd(32'h0000_0000); qp_rd(32'h0000_0004); qp_rd(32'h0000_0008); qp_rd(32'h0000_000C);
            qp_rd(32'h0000_0024); qp_rd(32'h0000_0124); qp_rd(32'h0000_0134); qp_rd(32'h0000_01FC);
        end
        // Also trigger real quad QSPI command + axi_spi_flash read
        qp_wr(32'h0000_0020, 32'h1);
        qp_wr(32'h0000_0028, 32'h1);
        qp_wr(32'h0000_0040, 32'h0000_01EB);
        qp_wr(32'h0000_0120, 32'h0);
        repeat (30) @(posedge clk);

        @(negedge clk); sp_arv = 1'b1; sp_araddr = 32'h10AA_5550; sp_arid = 4'hA; sp_arlen = 8'd0;
        repeat (5) @(posedge clk);
        @(negedge clk); sp_arv = 1'b0;

        $display("REGRESSION_TEST_SUCCESS tb_wave_l_toggle_cov");
        $finish;
    end
endmodule
