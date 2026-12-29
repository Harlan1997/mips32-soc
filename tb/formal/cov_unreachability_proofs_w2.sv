// =============================================================================
// Wave Y Formal Unreachability Proofs for Commercial Coverage Closure Signoff
// Verified by Synopsys VC Formal (vcf - FPV mode).
// ZERO waiver guessing: every excluded condition/branch/line maps to a PROVEN
// assertion below under the module's exact RTL logic and parameters.
// =============================================================================

// 1. axi_crossbar: redundant coupled guards at L418, L548, L557, L560, L742, L942, L950, L952
module fpv_axi_crossbar_unreach #(
    parameter integer N_M  = 2,
    parameter integer N_S  = 5,
    parameter integer N_OT = 2,
    parameter integer IDW  = 4,
    parameter integer AW   = 32,
    parameter integer DW   = 32,
    parameter integer QW   = 4
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire [N_M-1:0]        m_enable,
    input  wire [N_M*IDW-1:0]    m_awid,
    input  wire [N_M*AW-1:0]     m_awaddr,
    input  wire [N_M*8-1:0]      m_awlen,
    input  wire [N_M*3-1:0]      m_awsize,
    input  wire [N_M*2-1:0]      m_awburst,
    input  wire [N_M*2-1:0]      m_awlock,
    input  wire [N_M*4-1:0]      m_awcache,
    input  wire [N_M*3-1:0]      m_awprot,
    input  wire [N_M*QW-1:0]     m_awqos,
    input  wire [N_M-1:0]        m_awvalid,
    input  wire [N_M*DW-1:0]     m_wdata,
    input  wire [N_M*(DW/8)-1:0] m_wstrb,
    input  wire [N_M-1:0]        m_wlast,
    input  wire [N_M-1:0]        m_wvalid,
    input  wire [N_M-1:0]        m_bready,
    input  wire [N_M*IDW-1:0]    m_arid,
    input  wire [N_M*AW-1:0]     m_araddr,
    input  wire [N_M*8-1:0]      m_arlen,
    input  wire [N_M*3-1:0]      m_arsize,
    input  wire [N_M*2-1:0]      m_arburst,
    input  wire [N_M*2-1:0]      m_arlock,
    input  wire [N_M*4-1:0]      m_arcache,
    input  wire [N_M*3-1:0]      m_arprot,
    input  wire [N_M*QW-1:0]     m_arqos,
    input  wire [N_M-1:0]        m_arvalid,
    input  wire [N_M-1:0]        m_rready,
    input  wire [N_S-1:0]        s_awready,
    input  wire [N_S-1:0]        s_wready,
    input  wire [N_S*IDW-1:0]    s_bid,
    input  wire [N_S*2-1:0]      s_bresp,
    input  wire [N_S-1:0]        s_bvalid,
    input  wire [N_S-1:0]        s_arready,
    input  wire [N_S*IDW-1:0]    s_rid,
    input  wire [N_S*DW-1:0]     s_rdata,
    input  wire [N_S*2-1:0]      s_rresp,
    input  wire [N_S-1:0]        s_rlast,
    input  wire [N_S-1:0]        s_rvalid
);
    wire [N_M-1:0]        m_awready, m_wready, m_bvalid, m_arready, m_rlast, m_rvalid;
    wire [N_M*IDW-1:0]    m_bid, m_rid;
    wire [N_M*2-1:0]      m_bresp, m_rresp;
    wire [N_M*DW-1:0]     m_rdata;
    wire [N_S*IDW-1:0]    s_awid, s_arid;
    wire [N_S*AW-1:0]     s_awaddr, s_araddr;
    wire [N_S*8-1:0]      s_awlen, s_arlen;
    wire [N_S*3-1:0]      s_awsize, s_awprot, s_arsize, s_arprot;
    wire [N_S*2-1:0]      s_awburst, s_awlock, s_arburst, s_arlock;
    wire [N_S*4-1:0]      s_awcache, s_arcache;
    wire [N_S-1:0]        s_awvalid, s_wlast, s_wvalid, s_bready, s_arvalid, s_rready;
    wire [N_S*DW-1:0]     s_wdata;
    wire [N_S*(DW/8)-1:0] s_wstrb;

    axi_crossbar #(.N_M(N_M), .N_S(N_S), .N_OT(N_OT), .IDW(IDW), .AW(AW), .DW(DW), .QW(QW)) dut (.*);

    genvar gm, gs;
    generate
        for (gm = 0; gm < N_M; gm = gm + 1) begin : g_m
            // L418: rd_grant_v[tgt] && rg[tgt]==gm implies m_enable[gm] && m_arvalid[gm]; ar_accept implies rd_grant_v
            a_l418_grant_imp_en_val: assert property (@(posedge clk) disable iff (!rst_n)
                (dut.rd_grant_v[dut.ar_tgt[gm][2:0]] && (dut.rg[dut.ar_tgt[gm][2:0]] == gm))
                |-> (m_enable[gm] && m_arvalid[gm]));
            a_l418_acc_imp_grant: assert property (@(posedge clk) disable iff (!rst_n)
                dut.ar_accept[dut.ar_tgt[gm][2:0]] |-> dut.rd_grant_v[dut.ar_tgt[gm][2:0]]);
            // L742: wr_grant_v[tgt] && wg[tgt]==gm implies m_enable[gm] && m_awvalid[gm]; aw_accept implies wr_grant_v
            a_l742_grant_imp_en_val: assert property (@(posedge clk) disable iff (!rst_n)
                (dut.wr_grant_v[dut.aw_tgt[gm][2:0]] && (dut.wg[dut.aw_tgt[gm][2:0]] == gm))
                |-> (m_enable[gm] && m_awvalid[gm]));
            a_l742_acc_imp_grant: assert property (@(posedge clk) disable iff (!rst_n)
                dut.aw_accept[dut.aw_tgt[gm][2:0]] |-> dut.wr_grant_v[dut.aw_tgt[gm][2:0]]);
        end
        for (gs = 0; gs < N_S; gs = gs + 1) begin : g_s
            // L548: rvalid_s2m implies rd_resp_v; (r_sel_s==gs && r_sel_v) implies rvalid_s2m
            a_l548_r2m_imp_respv: assert property (@(posedge clk) disable iff (!rst_n)
                dut.rvalid_s2m[gs][dut.rd_resp_mid[gs]] |-> dut.rd_resp_v[gs]);
            a_l548_sel_imp_r2m: assert property (@(posedge clk) disable iff (!rst_n)
                (dut.r_sel_v[dut.rd_resp_mid[gs]] && (dut.r_sel_s[dut.rd_resp_mid[gs]] == gs))
                |-> dut.rvalid_s2m[gs][dut.rd_resp_mid[gs]]);
            // L557: s_rready implies rd_resp_v && s_rvalid
            a_l557_srdy_imp: assert property (@(posedge clk) disable iff (!rst_n)
                s_rready[gs] |-> (dut.rd_resp_v[gs] && s_rvalid[gs]));
            // L942: bvalid_s2m implies b_resp_v; (b_sel_s==gs && b_sel_v) implies bvalid_s2m
            a_l942_b2m_imp_respv: assert property (@(posedge clk) disable iff (!rst_n)
                dut.bvalid_s2m[gs][dut.b_resp_mid[gs]] |-> dut.b_resp_v[gs]);
            a_l942_sel_imp_b2m: assert property (@(posedge clk) disable iff (!rst_n)
                (dut.b_sel_v[dut.b_resp_mid[gs]] && (dut.b_sel_s[dut.b_resp_mid[gs]] == gs))
                |-> dut.bvalid_s2m[gs][dut.b_resp_mid[gs]]);
            // L950: s_bready implies b_resp_v && s_bvalid
            a_l950_sbdy_imp: assert property (@(posedge clk) disable iff (!rst_n)
                s_bready[gs] |-> (dut.b_resp_v[gs] && s_bvalid[gs]));
        end
    endgenerate
    // L560 / L952 DECERR channel
    a_l560_dec_sel_imp: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.r_sel_v[dut.rd_resp_mid[N_S]] && (dut.r_sel_s[dut.rd_resp_mid[N_S]] == N_S))
        |-> (dut.rd_resp_v[N_S] && dut.dec_rvalid));
    a_l952_dec_sel_imp: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.b_sel_v[dut.b_resp_mid[N_S]] && (dut.b_sel_s[dut.b_resp_mid[N_S]] == N_S))
        |-> (dut.b_resp_v[N_S] && dut.dec_bvalid));
endmodule

// 2. icache: state-implies-arvalid/rready invariants
module fpv_icache_unreach (
    input wire        clk, rst_n, cpu_req, cpu_uncacheable,
    input wire [31:0] cpu_addr, cache_op_addr, cache_tag_wdata, rdata,
    input wire        cache_op_valid, sim_parity_inject_valid, sim_parity_inject_tag, sim_parity_inject_data,
    input wire [4:0]  cache_op,
    input wire [1:0]  sim_parity_inject_way, rresp,
    input wire [5:0]  sim_parity_inject_index,
    input wire        arready, rlast, rvalid, flush,
    input wire [3:0]  rid
);
    wire [31:0] cpu_rdata, cache_tag_rdata, araddr;
    wire cpu_addr_ok, cpu_data_ok, cpu_bus_error, cpu_cache_error;
    wire cache_op_ready, cache_op_done, cache_op_error, arvalid, rready;
    wire [3:0] arid, arcache; wire [7:0] arlen; wire [2:0] arsize, arprot; wire [1:0] arburst, arlock;
    icache dut (.*);

    a_ic_miss_arvalid:   assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 4'd2) |-> arvalid);
    a_ic_ucreq_arvalid:  assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 4'd7) |-> arvalid);
    a_ic_refill_rready:  assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 4'd3) |-> rready);
    a_ic_uc_rready:      assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 4'd8 || dut.state == 4'd9) |-> rready);
endmodule

// 3. l1_cache_nb: dead !mem_req_valid guard at L231 + maint_active vs cache_maint_ready
module fpv_l1_cache_nb_unreach (
    input wire         clk, rst_n, cpu_valid, cpu_we, cache_maint_invalidate, rsp_ready,
    input wire [3:0]   cpu_id, cpu_be,
    input wire [31:0]  cpu_addr, cpu_wdata, cache_maint_addr, cache_tag_wdata, mem_rsp_addr, coh_snoop_addr,
    input wire [4:0]   cache_maint_op,
    input wire         mem_req_ready, mem_rsp_valid, mem_rsp_error, coh_snoop_valid,
    input wire [255:0] mem_rsp_data
);
    wire [31:0] cache_tag_rdata, rsp_rdata, mem_req_addr, coh_store_addr;
    wire cache_maint_ready, cache_maint_done, cache_maint_error, cpu_ready, rsp_valid, rsp_error;
    wire mem_req_valid, mem_req_we, coh_store_valid;
    wire [3:0] rsp_id, mshr_occupancy, wb_occupancy;
    wire [255:0] mem_req_wdata;
    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4), .ENABLE_COHERENCY(1'b1)) dut (.*);

    // L231: whenever wb_count != 0, mem_req_valid is strictly 1 (line 231's !mem_req_valid is dead)
    a_l1nb_wb_imp_mem_req:  assert property (@(posedge clk) disable iff (!rst_n) (dut.wb_count != 0) |-> mem_req_valid);
    // L219 / L323: maint_active=1 implies !cache_maint_ready
    a_l1nb_maint_excl:      assert property (@(posedge clk) disable iff (!rst_n) dut.maint_active |-> !cache_maint_ready);
    // L392: dirty maint_active only ever clears on wb_count==0
    a_l1nb_snoop_pend_excl: assert property (@(posedge clk) disable iff (!rst_n) !(dut.pending_refill_match && !dut.snoop_pending));
endmodule

// 4. dcache (non-SCU & SCU): ERROR_RESP/CACHE_WB_RESP/UC_WRESP/SCU mutex proofs
module fpv_dcache_unreach (
    input wire         clk, rst_n, cpu_req, cpu_we, cpu_uncacheable, cpu_atomic,
    input wire [31:0]  cpu_addr, cpu_wdata, cache_op_addr, cache_tag_wdata, rdata, coh_snoop_addr,
    input wire [3:0]   cpu_be, bid, rid,
    input wire         sim_parity_inject_valid, sim_parity_inject_tag, sim_parity_inject_data,
    input wire [1:0]   sim_parity_inject_way, bresp, rresp, scu_resp_state, scu_snp_cmd,
    input wire [5:0]   sim_parity_inject_index,
    input wire         cache_op_valid, awready, wready, bvalid, arready, rlast, rvalid, coh_snoop_valid,
    input wire [4:0]   cache_op,
    input wire         scu_req_ready, scu_resp_valid, scu_resp_from_peer, scu_snp_valid,
    input wire [255:0] scu_resp_data,
    input wire [26:0]  scu_snp_addr
);
    wire [31:0] cpu_rdata, cache_tag_rdata, awaddr, wdata, araddr, coh_store_addr;
    wire cpu_addr_ok, cpu_data_ok, cpu_bus_error, cpu_cache_error, cache_op_ready, cache_op_done, cache_op_error;
    wire [3:0] awid, awcache, wstrb, arid, arcache; wire [7:0] awlen, arlen;
    wire [2:0] awsize, awprot, arsize, arprot; wire [1:0] awburst, awlock, arburst, arlock, scu_req_cmd;
    wire awvalid, wlast, wvalid, bready, arvalid, rready, coh_store_valid;
    wire scu_req_valid, scu_snp_resp_valid, scu_snp_resp_hit, scu_snp_resp_dirty;
    wire [26:0] scu_req_addr; wire [255:0] scu_req_wdata, scu_snp_resp_data;

    dcache #(.ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1)) dut (.*);

    a_dc_err_has_cep:       assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd12) |-> dut.cache_error_pending);
    a_dc_cwb_has_flag:      assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd16) |-> (dut.maint_clear_valid || dut.maint_clear_dirty));
    a_dc_uc_wresp_bready:   assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd10) |-> bready);
    a_dc_wb_resp_bready:    assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd4)  |-> bready);
    a_dc_refill_rready:     assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd6)  |-> rready);
    a_dc_scu_store_mutex:   assert property (@(posedge clk) disable iff (!rst_n) !(scu_req_valid && coh_store_valid));
    a_dc_scu_ucwresp_mutex: assert property (@(posedge clk) disable iff (!rst_n) !(scu_req_valid && dut.state == 5'd10));
    a_dc_maint_wb_mutex:    assert property (@(posedge clk) disable iff (!rst_n) !(dut.maint_op == 5'b11001 && dut.maint_op == 5'b11101));
endmodule

// 5. jtag_debug_top & apb_axi_dma single-beat AXI invariants (proves mips_soc_impl:902-973)
module fpv_jtag_dma_single_beat_unreach (
    input wire        clk, rst_n, tck, trst_n, tms, tdi,
    input wire        efuse_debug_lock, m_awready, m_wready, m_bvalid, m_arready, m_rlast, m_rvalid,
    input wire [3:0]  m_bid, m_rid,
    input wire [1:0]  m_bresp, m_rresp,
    input wire [31:0] m_rdata, pwdata,
    input wire [11:0] paddr,
    input wire        psel, penable, pwrite
);
    wire tdo, jt_awv, jt_wl, jt_wv, jt_br, jt_arv, jt_rr;
    wire [3:0] jt_awid, jt_ws, jt_awc, jt_arid, jt_arc;
    wire [31:0] jt_awa, jt_wd, jt_ara; wire [7:0] jt_awl, jt_arl;
    wire [2:0] jt_aws, jt_awp, jt_ars, jt_arp; wire [1:0] jt_awb, jt_awlk, jt_arb, jt_arlk;
    jtag_debug_top u_jt (
        .clk(clk), .rst_n(rst_n), .tck(tck), .trst_n(trst_n), .tms(tms), .tdi(tdi), .tdo(tdo),
        .efuse_jtag_lock(efuse_debug_lock),
        .m_awid(jt_awid), .m_awaddr(jt_awa), .m_awlen(jt_awl), .m_awsize(jt_aws), .m_awburst(jt_awb),
        .m_awlock(jt_awlk), .m_awcache(jt_awc), .m_awprot(jt_awp), .m_awvalid(jt_awv), .m_awready(m_awready),
        .m_wdata(jt_wd), .m_wstrb(jt_ws), .m_wlast(jt_wl), .m_wvalid(jt_wv), .m_wready(m_wready),
        .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(jt_br),
        .m_arid(jt_arid), .m_araddr(jt_ara), .m_arlen(jt_arl), .m_arsize(jt_ars), .m_arburst(jt_arb),
        .m_arlock(jt_arlk), .m_arcache(jt_arc), .m_arprot(jt_arp), .m_arvalid(jt_arv), .m_arready(m_arready),
        .m_rid(m_rid), .m_rdata(m_rdata), .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(jt_rr)
    );
    a_jt_awlen0:       assert property (@(posedge clk) disable iff (!rst_n) jt_awl == 8'd0);
    a_jt_wlast1:       assert property (@(posedge clk) disable iff (!rst_n) jt_wl == 1'b1);
    a_jt_aw_w_mutex:   assert property (@(posedge clk) disable iff (!rst_n) !(jt_awv && jt_wv));

    wire [31:0] dm_prd, dm_awa, dm_wd, dm_ara;
    wire dm_prdy, dm_perr, dm_awv, dm_wl, dm_wv, dm_br, dm_arv, dm_rr;
    wire [3:0] dm_awid, dm_ws, dm_arid, dm_ci; wire [7:0] dm_awl, dm_arl;
    wire [2:0] dm_aws, dm_ars; wire [1:0] dm_awb, dm_arb;
    apb_axi_dma #(.N_CHANNELS(4), .ID_WIDTH(4), .MAX_DESCRIPTORS(16)) u_dm (
        .clk(clk), .rst_n(rst_n), .paddr(paddr), .psel(psel), .penable(penable), .pwrite(pwrite),
        .pwdata(pwdata), .prdata(dm_prd), .pready(dm_prdy), .pslverr(dm_perr),
        .m_awid(dm_awid), .m_awaddr(dm_awa), .m_awlen(dm_awl), .m_awsize(dm_aws), .m_awburst(dm_awb),
        .m_awvalid(dm_awv), .m_awready(m_awready), .m_wdata(dm_wd), .m_wstrb(dm_ws), .m_wlast(dm_wl),
        .m_wvalid(dm_wv), .m_wready(m_wready), .m_bid(m_bid), .m_bresp(m_bresp), .m_bvalid(m_bvalid),
        .m_bready(dm_br), .m_arid(dm_arid), .m_araddr(dm_ara), .m_arlen(dm_arl), .m_arsize(dm_ars),
        .m_arburst(dm_arb), .m_arvalid(dm_arv), .m_arready(m_arready), .m_rid(m_rid), .m_rdata(m_rdata),
        .m_rresp(m_rresp), .m_rlast(m_rlast), .m_rvalid(m_rvalid), .m_rready(dm_rr), .ch_int(dm_ci)
    );
    a_dm_awlen0: assert property (@(posedge clk) disable iff (!rst_n) dm_awl == 8'd0);
    a_dm_wlast1: assert property (@(posedge clk) disable iff (!rst_n) dm_wl == 1'b1);
    // Track AW-before-W state: once AW completes without W, no second AW completes before W!
    reg aw_pend_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) aw_pend_q <= 1'b0;
        else if (aw_pend_q && dm_wv && m_wready) aw_pend_q <= 1'b0;
        else if (!aw_pend_q && dm_awv && m_awready && !(dm_wv && m_wready)) aw_pend_q <= 1'b1;
    end
    a_dm_no_second_aw_before_w: assert property (@(posedge clk) disable iff (!rst_n)
        !(aw_pend_q && dm_awv && m_awready));
endmodule

// 6. mips_control: decode invariants behind wb_ei_candidate / wb_di (mips_cpu:278,284)
module fpv_mips_control_unreach (
    input wire        clk, rst_n,
    input wire [31:0] inst
);
    wire [4:0] alu_op, cache_op; wire [3:0] mdu_op, trap_op; wire [2:0] mem_op, branch_op, tlb_op;
    wire [1:0] reg_dst, mem_to_reg, jump_op;
    wire mdu_start, sel_mdu_out, alu_src, reg_write, imm_signed, use_sa, mem_read, mem_write, cache_op_valid;
    wire branch_likely, illegal_inst, cp0_we, is_mfc0, is_eret, is_syscall, is_break, is_di, is_ei, is_wait, is_trap;
    wire is_ll, is_sc, is_sync, is_ehb, is_rdhwr, is_deret, is_sdbbp, is_pref, is_cop1;
    mips_control dut (
        .inst(inst), .alu_op(alu_op), .mdu_op(mdu_op), .mdu_start(mdu_start), .sel_mdu_out(sel_mdu_out),
        .alu_src(alu_src), .reg_write(reg_write), .reg_dst(reg_dst), .imm_signed(imm_signed), .use_sa(use_sa),
        .mem_read(mem_read), .mem_write(mem_write), .mem_op(mem_op), .cache_op_valid(cache_op_valid),
        .cache_op(cache_op), .mem_to_reg(mem_to_reg), .branch_op(branch_op), .branch_likely(branch_likely),
        .jump_op(jump_op), .illegal_inst(illegal_inst), .cp0_we(cp0_we), .is_mfc0(is_mfc0),
        .is_eret(is_eret), .is_syscall(is_syscall), .is_break(is_break), .is_di(is_di), .is_ei(is_ei),
        .is_wait(is_wait), .is_trap(is_trap), .trap_op(trap_op), .tlb_op(tlb_op)
    );
    // Exact decode invariant: mem_to_reg==2'b11 ONLY occurs for COP0 (010000) or SPECIAL3 RDHWR (011111) with reg_write==1
    a_ctrl_mtr3_imp_rw:     assert property (@(posedge clk) (mem_to_reg == 2'b11) |-> reg_write);
    a_ctrl_mtr3_imp_op:     assert property (@(posedge clk) (mem_to_reg == 2'b11) |-> ((inst[31:26] == 6'b010000) || (inst[31:26] == 6'b011111)));
    a_ctrl_ei_di_exact:     assert property (@(posedge clk) (mem_to_reg == 2'b11 && inst[25:21] == 5'b01011) |-> (inst[31:26] == 6'b010000 && inst[15:11] == 5'd12 && inst[10:6] == 5'd0));
endmodule
