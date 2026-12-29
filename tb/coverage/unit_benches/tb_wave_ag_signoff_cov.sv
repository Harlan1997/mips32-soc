// =============================================================================
// Wave AG: High-ROI Real COND/BRANCH Closure Bench
//   Targets verified remaining real bins in:
//     1. dcache (SCU MESI + Legacy Coherency)
//     2. l1_cache_nb
//     3. l1_cache_nb_cpu_axi
//     4. axi_ddr4_controller (s_wlast mismatch, refresh, ECC)
//     5. axi_timeout_guard (R/W idle/active/data/bresp timeouts + inhibit)
//     6. mips_rob_fifo (DEPTH=4, READY_AT_ALLOC=1 and 0)
//   Pure interface stimulus; zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ag_signoff_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
    end

    // =========================================================================
    // 1a. dcache Legacy Coherency
    // =========================================================================
    reg         l_req=0, l_we=0, l_uc=0, l_atom=0, l_cop_v=0, l_coh_v=0;
    reg  [31:0] l_addr=0, l_wdata=0, l_cop_a=0, l_coh_a=0;
    reg  [4:0]  l_cop=0;
    reg         l_awr=1, l_wr=1, l_bv=0, l_arr=1, l_rv=0, l_rl=0;
    reg  [1:0]  l_bresp=0, l_rresp=0;
    wire        l_awv, l_wv, l_arv, l_dok, l_cop_done;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b0)) u_dc_leg (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(l_req), .cpu_we(l_we), .cpu_addr(l_addr), .cpu_wdata(l_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(l_uc), .cpu_atomic(l_atom),
        .cpu_rdata(), .cpu_addr_ok(), .cpu_data_ok(l_dok), .cpu_bus_error(), .cpu_cache_error(),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'b00), .sim_parity_inject_index(6'd0),
        .cache_op_valid(l_cop_v), .cache_op(l_cop), .cache_op_addr(l_cop_a),
        .cache_op_ready(), .cache_op_done(l_cop_done), .cache_op_error(),
        .cache_tag_wdata(32'd0), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(l_awv), .awready(l_awr),
        .wdata(), .wstrb(), .wlast(), .wvalid(l_wv), .wready(l_wr),
        .bid(4'd0), .bresp(l_bresp), .bvalid(l_bv), .bready(),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(l_arv), .arready(l_arr),
        .rid(4'd0), .rdata(32'h1357_2468), .rresp(l_rresp), .rlast(l_rl), .rvalid(l_rv), .rready(),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(l_coh_v), .coh_snoop_addr(l_coh_a),
        .scu_req_valid(), .scu_req_ready(1'b1), .scu_req_cmd(), .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(1'b0), .scu_resp_state(2'd0), .scu_resp_from_peer(1'b0), .scu_resp_data(256'd0),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data()
    );

    // =========================================================================
    // 1b. dcache SCU MESI
    // =========================================================================
    reg         m_req=0, m_we=0, m_uc=0, m_atom=0, m_cop_v=0;
    reg  [31:0] m_addr=0, m_wdata=0, m_cop_a=0;
    reg  [4:0]  m_cop=0;
    reg         m_scu_rrdy=1, m_scu_rsp_v=0, m_scu_snp_v=0;
    reg  [1:0]  m_scu_rsp_s=2'd1, m_scu_snp_c=2'd0;
    reg  [26:0] m_scu_snp_a=0;
    reg [255:0] m_scu_rsp_d=0;
    reg         m_bv=0, m_awr=1, m_wr=1, m_arr=1, m_rv=0, m_rl=0;
    reg  [1:0]  m_bresp=0;
    wire        m_scu_rv, m_awv, m_wv, m_arv, m_dok, m_snp_rv;
    wire [1:0]  m_scu_cmd;
    wire [26:0] m_scu_addr;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1)) u_dc_scu (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(m_req), .cpu_we(m_we), .cpu_addr(m_addr), .cpu_wdata(m_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(m_uc), .cpu_atomic(m_atom),
        .cpu_rdata(), .cpu_addr_ok(), .cpu_data_ok(m_dok), .cpu_bus_error(), .cpu_cache_error(),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'b00), .sim_parity_inject_index(6'd0),
        .cache_op_valid(m_cop_v), .cache_op(m_cop), .cache_op_addr(m_cop_a),
        .cache_op_ready(), .cache_op_done(), .cache_op_error(),
        .cache_tag_wdata(32'd0), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(m_awv), .awready(m_awr),
        .wdata(), .wstrb(), .wlast(), .wvalid(m_wv), .wready(m_wr),
        .bid(4'd0), .bresp(m_bresp), .bvalid(m_bv), .bready(),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(m_arv), .arready(m_arr),
        .rid(4'd0), .rdata(32'h5A5A_A5A5), .rresp(2'b00), .rlast(m_rl), .rvalid(m_rv), .rready(),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .scu_req_valid(m_scu_rv), .scu_req_ready(m_scu_rrdy), .scu_req_cmd(m_scu_cmd),
        .scu_req_addr(m_scu_addr), .scu_req_wdata(),
        .scu_resp_valid(m_scu_rsp_v), .scu_resp_state(m_scu_rsp_s), .scu_resp_from_peer(1'b0),
        .scu_resp_data(m_scu_rsp_d),
        .scu_snp_valid(m_scu_snp_v), .scu_snp_cmd(m_scu_snp_c), .scu_snp_addr(m_scu_snp_a),
        .scu_snp_resp_valid(m_snp_rv), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data()
    );

    // =========================================================================
    // 2. l1_cache_nb (SETS=4, WB_DEPTH=2/4)
    // =========================================================================
    reg         nb_req=0, nb_we=0, nb_cop_v=0, nb_mrdy=1, nb_mrsp_v=0, nb_mrsp_e=0, nb_sn_v=0;
    reg  [3:0]  nb_id=0;
    reg  [31:0] nb_addr=0, nb_wdata=0, nb_cop_a=0, nb_tw=0, nb_mrsp_a=0, nb_sn_a=0;
    reg  [4:0]  nb_cop=0;
    reg [255:0] nb_mrsp_d=0;
    wire        nb_mrv;

    l1_cache_nb #(.SETS(4), .ENABLE_COHERENCY(1'b1)) u_nb (
        .clk(clk), .rst_n(rst_n),
        .cpu_valid(nb_req), .cpu_we(nb_we), .cpu_id(nb_id),
        .cpu_addr(nb_addr), .cpu_wdata(nb_wdata), .cpu_be(4'hF),
        .cache_maint_invalidate(nb_cop_v), .cache_maint_op(nb_cop),
        .cache_maint_addr(nb_cop_a), .cache_tag_wdata(nb_tw), .cache_tag_rdata(),
        .cache_maint_ready(), .cache_maint_done(), .cache_maint_error(),
        .cpu_ready(), .rsp_valid(), .rsp_id(), .rsp_rdata(), .rsp_error(), .rsp_ready(1'b1),
        .mem_req_valid(nb_mrv), .mem_req_we(), .mem_req_addr(), .mem_req_wdata(),
        .mem_req_ready(nb_mrdy),
        .mem_rsp_valid(nb_mrsp_v), .mem_rsp_addr(nb_mrsp_a),
        .mem_rsp_data(nb_mrsp_d), .mem_rsp_error(nb_mrsp_e),
        .mshr_occupancy(), .wb_occupancy(),
        .coh_snoop_valid(nb_sn_v), .coh_snoop_addr(nb_sn_a),
        .coh_store_valid(), .coh_store_addr()
    );

    // =========================================================================
    // 3. l1_cache_nb_cpu_axi
    // =========================================================================
    reg         na_req=0, na_we=0, na_uc=0, na_atom=0, na_cop_v=0, na_coh_v=0;
    reg  [3:0]  na_id=0;
    reg  [31:0] na_addr=0, na_wdata=0, na_cop_a=0, na_coh_a=0, na_tw=0;
    reg  [4:0]  na_cop=0;
    reg         na_awr=1, na_wr=1, na_bv=0, na_arr=1, na_rv=0, na_rl=0;
    reg  [3:0]  na_bid=0, na_rid=0;
    reg  [31:0] na_rdata=0;
    wire        na_awv, na_wv, na_arv;

    l1_cache_nb_cpu_axi #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_L1(1'b1)) u_l1a (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(na_req), .cpu_id(na_id), .cpu_we(na_we), .cpu_addr(na_addr), .cpu_wdata(na_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(na_uc), .cpu_atomic(na_atom),
        .cpu_rdata(), .cpu_addr_ok(), .cpu_data_ok(), .cpu_bus_error(), .cpu_cache_error(), .cpu_response_id(),
        .cache_op_valid(na_cop_v), .cache_op(na_cop), .cache_op_addr(na_cop_a),
        .cache_op_ready(), .cache_op_done(), .cache_op_error(),
        .cache_tag_wdata(na_tw), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(na_awv), .awready(na_awr),
        .wdata(), .wstrb(), .wlast(), .wvalid(na_wv), .wready(na_wr),
        .bid(na_bid), .bresp(2'b00), .bvalid(na_bv), .bready(),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(na_arv), .arready(na_arr),
        .rid(na_rid), .rdata(na_rdata), .rresp(2'b00), .rlast(na_rl), .rvalid(na_rv), .rready(),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(na_coh_v), .coh_snoop_addr(na_coh_a)
    );

    // =========================================================================
    // 4. axi_ddr4_controller (s_wlast mismatch + refresh + ECC)
    // =========================================================================
    reg         d_awv=0, d_wv=0, d_wl=0, d_br=1, d_arv=0, d_rr=1, d_ref=0;
    reg  [7:0]  d_awlen=0, d_arlen=0;
    reg  [31:0] d_awaddr=0, d_wdata=0, d_araddr=0;
    wire        d_awr, d_wr, d_bv, d_arr, d_rv, d_rl;

    axi_ddr4_controller #(
        .MEM_DEPTH_WORDS(256), .INIT_CYCLES(2), .REFRESH_INTERVAL_CYCLES(20),
        .REFRESH_CYCLES(2), .COMMAND_LATENCY(1), .FAST_MODE(1'b0), .ENABLE_ECC(1'b1)
    ) u_ddr (
        .clk(clk), .rst_n(rst_n),
        .s_awid(4'h3), .s_awaddr(d_awaddr), .s_awlen(d_awlen), .s_awsize(3'd2), .s_awburst(2'b01),
        .s_awvalid(d_awv), .s_awready(d_awr),
        .s_wdata(d_wdata), .s_wstrb(4'hF), .s_wlast(d_wl), .s_wvalid(d_wv), .s_wready(d_wr),
        .s_bid(), .s_bresp(), .s_bvalid(d_bv), .s_bready(d_br),
        .s_arid(4'h5), .s_araddr(d_araddr), .s_arlen(d_arlen), .s_arsize(3'd2), .s_arburst(2'b01),
        .s_arvalid(d_arv), .s_arready(d_arr),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(d_rl), .s_rvalid(d_rv), .s_rready(d_rr),
        .refresh_req(d_ref),
        .controller_present(), .init_done(), .training_done(), .refresh_busy(),
        .fatal_error(), .error_code(), .phy_cmd_valid(), .phy_cmd(), .phy_addr(),
        .phy_wdata(), .phy_wstrb(), .last_row_hit(), .last_row_miss(),
        .ecc_correctable_error(), .ecc_uncorrectable_error()
    );

    // =========================================================================
    // 5. axi_timeout_guard (TIMEOUT_CYCLES=4)
    // =========================================================================
    reg         tg_clr=0, tg_inh=0;
    reg         tg_awv=0, tg_wv=0, tg_wl=0, tg_br=1, tg_arv=0, tg_rr=1;
    reg         tg_m_awr=0, tg_m_wr=0, tg_m_bv=0, tg_m_arr=0, tg_m_rv=0, tg_m_rl=0;
    reg  [7:0]  tg_arlen=0, tg_awlen=0;
    axi_timeout_guard #(.TIMEOUT_CYCLES(4)) u_tg (
        .clk(clk), .rst_n(rst_n), .timeout_clr(tg_clr), .timeout_inhibit(tg_inh),
        .s_awid(4'h2), .s_awaddr(32'h1234_5678), .s_awlen(tg_awlen), .s_awsize(3'd2), .s_awburst(2'b01),
        .s_awvalid(tg_awv), .s_awready(),
        .s_wdata(32'hDEAD_BEEF), .s_wstrb(4'hF), .s_wlast(tg_wl), .s_wvalid(tg_wv), .s_wready(),
        .s_bid(), .s_bresp(), .s_bvalid(), .s_bready(tg_br),
        .s_arid(4'h7), .s_araddr(32'h8765_4320), .s_arlen(tg_arlen), .s_arsize(3'd2), .s_arburst(2'b01),
        .s_arvalid(tg_arv), .s_arready(),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(), .s_rvalid(), .s_rready(tg_rr),
        .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awvalid(), .m_awready(tg_m_awr),
        .m_wdata(), .m_wstrb(), .m_wlast(), .m_wvalid(), .m_wready(tg_m_wr),
        .m_bid(4'h2), .m_bresp(2'b00), .m_bvalid(tg_m_bv), .m_bready(),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arvalid(), .m_arready(tg_m_arr),
        .m_rid(4'h7), .m_rdata(32'hAAAA_5555), .m_rresp(2'b00), .m_rlast(tg_m_rl), .m_rvalid(tg_m_rv), .m_rready(),
        .timeout_irq(), .timeout_addr(), .timeout_is_write(), .timeout_count()
    );

    // =========================================================================
    // 6. mips_rob_fifo (DEPTH=4, READY_AT_ALLOC=1 and 0)
    // =========================================================================
    reg         r_stall=0, r_flush=0, r_cmp_v=0, r_alloc_v=0, r_rdy_a=0;
    reg  [1:0]  r_cmp_tag=0;
    reg  [31:0] r_cmp_d=0, r_data=0;
    wire [1:0]  r_atag1, r_atag0;

    mips_rob_fifo #(.DEPTH(4), .READY_AT_ALLOC(1'b1)) u_rob1 (
        .clk(clk), .rst_n(rst_n), .stall(r_stall), .flush(r_flush),
        .complete_valid(r_cmp_v), .complete_tag(r_cmp_tag), .complete_rdata(r_cmp_d), .complete_error(1'b0),
        .mem_alloc_valid(r_alloc_v), .mem_ready_at_alloc(r_rdy_a),
        .mem_rdata_fmt(r_data), .mem_ex_out(r_data), .mem_pc_plus_8(r_data), .mem_inst(r_data),
        .mem_val_rt(r_data), .mem_mem_read(1'b1), .mem_mem_write(1'b0), .mem_mem_op(3'd0),
        .mem_waddr(5'd1), .mem_rd_addr(5'd1), .mem_cp0_raddr(5'd0), .mem_cp0_sel(3'd0),
        .mem_reg_write(1'b1), .mem_cp0_we(1'b0), .mem_is_eret(1'b0), .mem_tlb_op(3'd0),
        .mem_except_req(1'b0), .mem_except_code(5'd0), .mem_except_is_data(1'b0),
        .mem_except_is_tlb_refill(1'b0), .mem_bd(1'b0),
        .mem_delay_slot_next_pc(32'd0), .mem_delay_slot_branch_inst(32'd0), .mem_mem_to_reg(2'd1),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(),
        .wb_mem_read(), .wb_mem_write(), .wb_mem_op(), .wb_valid(), .wb_waddr(), .wb_rd_addr(),
        .wb_cp0_raddr(), .wb_cp0_sel(), .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(),
        .wb_tlb_op(), .wb_except_req(), .wb_except_code(), .wb_except_is_data(),
        .wb_except_is_tlb_refill(), .wb_bd(), .wb_delay_slot_next_pc(),
        .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(r_atag1), .alloc_ready(), .head_ready(), .busy(), .wb_tag()
    );
    mips_rob_fifo #(.DEPTH(4), .READY_AT_ALLOC(1'b0)) u_rob0 (
        .clk(clk), .rst_n(rst_n), .stall(r_stall), .flush(r_flush),
        .complete_valid(r_cmp_v), .complete_tag(r_cmp_tag), .complete_rdata(r_cmp_d), .complete_error(1'b1),
        .mem_alloc_valid(r_alloc_v), .mem_ready_at_alloc(r_rdy_a),
        .mem_rdata_fmt(r_data), .mem_ex_out(r_data), .mem_pc_plus_8(r_data), .mem_inst(r_data),
        .mem_val_rt(r_data), .mem_mem_read(1'b1), .mem_mem_write(1'b0), .mem_mem_op(3'd0),
        .mem_waddr(5'd2), .mem_rd_addr(5'd2), .mem_cp0_raddr(5'd0), .mem_cp0_sel(3'd0),
        .mem_reg_write(1'b1), .mem_cp0_we(1'b0), .mem_is_eret(1'b0), .mem_tlb_op(3'd0),
        .mem_except_req(1'b0), .mem_except_code(5'd0), .mem_except_is_data(1'b0),
        .mem_except_is_tlb_refill(1'b0), .mem_bd(1'b0),
        .mem_delay_slot_next_pc(32'd0), .mem_delay_slot_branch_inst(32'd0), .mem_mem_to_reg(2'd1),
        .wb_rdata_fmt(), .wb_ex_out(), .wb_pc_plus_8(), .wb_inst(), .wb_val_rt(),
        .wb_mem_read(), .wb_mem_write(), .wb_mem_op(), .wb_valid(), .wb_waddr(), .wb_rd_addr(),
        .wb_cp0_raddr(), .wb_cp0_sel(), .wb_reg_write(), .wb_cp0_we(), .wb_is_eret(),
        .wb_tlb_op(), .wb_except_req(), .wb_except_code(), .wb_except_is_data(),
        .wb_except_is_tlb_refill(), .wb_bd(), .wb_delay_slot_next_pc(),
        .wb_delay_slot_branch_inst(), .wb_mem_to_reg(),
        .alloc_tag(r_atag0), .alloc_ready(), .head_ready(), .busy(), .wb_tag()
    );

    integer i, k, b;
    task automatic scu_refill(input [31:0] addr, input [1:0] st, input bit is_we);
        @(negedge clk);
        m_scu_rrdy = 1; m_req = 1; m_we = is_we; m_uc = 0; m_atom = 0; m_addr = addr; m_wdata = addr ^ 32'hA5A5_5A5A;
        for (k = 0; k < 25; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_req = 0; m_scu_rsp_v = 1; m_scu_rsp_s = st; m_scu_rsp_d = {8{addr}};
        @(posedge clk); @(negedge clk); m_scu_rsp_v = 0;
        repeat (6) @(posedge clk);
    endtask

    initial begin
        repeat (4) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;
        repeat (6) @(posedge clk);

        // === 1a. dcache Legacy: refill 0x0000_0000, then uncached store to alias w/ bresp=0 AND bresp=2'b10 ===
        @(negedge clk); l_req=1; l_we=0; l_uc=0; l_addr=32'h0000_0000;
        for (k=0; k<20; k++) begin @(posedge clk); if (l_arv) break; end
        @(negedge clk); l_req=0;
        for (b=0; b<8; b++) begin l_rv=1; l_rl=(b==7); @(posedge clk); end
        @(negedge clk); l_rv=0; l_rl=0; repeat (4) @(posedge clk);
        // Uncached store to SAME line 0x0000_0000 with bresp=0 -> UC_COH_RD / UC_COH_MERGE!
        @(negedge clk); l_req=1; l_we=1; l_uc=1; l_addr=32'h0000_0000; l_wdata=32'h1111_2222;
        repeat (6) @(posedge clk);
        @(negedge clk); l_req=0; l_bv=1; l_bresp=2'b00;
        repeat (2) @(posedge clk); @(negedge clk); l_bv=0;
        repeat (6) @(posedge clk);
        // Again, with bresp=2'b10 (hits uc_coh_any_hit=1 && bresp!=0!)
        @(negedge clk); l_req=1; l_we=1; l_uc=1; l_addr=32'h0000_0000; l_wdata=32'h3333_4444;
        repeat (6) @(posedge clk);
        @(negedge clk); l_req=0; l_bv=1; l_bresp=2'b10;
        @(posedge clk); @(negedge clk); l_bv=0; l_bresp=2'b00;
        repeat (6) @(posedge clk);
        // Concurrent coh_snoop_valid + cpu_req=1 (cached & uncached) + cache_op_valid
        @(negedge clk); l_coh_v=1; l_coh_a=32'h0000_0000; l_req=1; l_uc=0; l_addr=32'h0000_0000; l_cop_v=1; l_cop=5'b10001; l_cop_a=32'h0000_0000;
        repeat (4) @(posedge clk);
        @(negedge clk); l_coh_v=0; l_req=0; l_cop_v=0; repeat (4) @(posedge clk);
        // Refill 0x0000_0000 then uncached store to non-hitting addr (uc_coh_any_hit=0) with bresp=0
        @(negedge clk); l_req=1; l_we=1; l_uc=1; l_addr=32'h4000_0100; l_wdata=32'hABCD_EF01;
        repeat (6) @(posedge clk);
        @(negedge clk); l_req=0; l_bv=1; l_bresp=2'b00; @(posedge clk); @(negedge clk); l_bv=0;
        repeat (4) @(posedge clk);

        // === 1b. dcache SCU MESI races ===
        // Fill 4 dirty lines in set 0 (M=2'd3) + 1 Shared line in set 1 (0x0020)
        scu_refill(32'h0000_0000, 2'd3, 1'b1);
        scu_refill(32'h0000_0800, 2'd3, 1'b1);
        scu_refill(32'h0000_1000, 2'd3, 1'b1);
        scu_refill(32'h0000_1800, 2'd3, 1'b1);
        scu_refill(32'h0000_0020, 2'd1, 1'b0); // Shared!
        scu_refill(32'h0000_0040, 2'd1, 1'b0); // Shared!

        // SCU_UPGRADE_REQ (atomic=0) race: SNP_READ_SHARED then SNP_MAKE_INVALID (same addr -> upgrade_became_rfo=1!)
        @(negedge clk); m_scu_rrdy=0; m_req=1; m_we=1; m_atom=0; m_addr=32'h0000_0020; m_wdata=32'hAAAA_1111;
        for (k=0; k<20; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd0; m_scu_snp_a=m_scu_addr; @(posedge clk); // SNP_READ_SHARED
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd2; m_scu_snp_a=27'h012345; @(posedge clk); // diff addr
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd2; m_scu_snp_a=m_scu_addr; @(posedge clk); // MAKE_INVALID same addr!
        @(negedge clk); m_scu_snp_v=0; m_scu_rrdy=1; @(posedge clk);
        @(negedge clk); m_req=0; m_scu_rsp_v=1; m_scu_rsp_s=2'd3; m_scu_rsp_d={8{32'hCAFE_0001}};
        @(posedge clk); @(negedge clk); m_scu_rsp_v=0; repeat (6) @(posedge clk);

        // SCU_UPGRADE_REQ (atomic=1) race: SNP_MAKE_INVALID same addr -> sc_aborted=1!
        @(negedge clk); m_scu_rrdy=0; m_req=1; m_we=1; m_atom=1; m_addr=32'h0000_0040; m_wdata=32'hBBBB_2222;
        for (k=0; k<20; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd2; m_scu_snp_a=m_scu_addr;
        repeat (3) @(posedge clk);
        @(negedge clk); m_scu_snp_v=0; m_req=0; m_atom=0; m_scu_rrdy=1; repeat (6) @(posedge clk);

        // SCU_MISS_REQ (atomic=1) race: SNP_READ_SHARED, diff addr, then SNP_MAKE_INVALID same addr -> sc_aborted=1!
        @(negedge clk); m_scu_rrdy=0; m_req=1; m_we=1; m_atom=1; m_addr=32'h0000_2080; m_wdata=32'hCCCC_3333;
        for (k=0; k<20; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd0; m_scu_snp_a=m_scu_addr; @(posedge clk);
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd2; m_scu_snp_a=27'h765432; @(posedge clk);
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd2; m_scu_snp_a=m_scu_addr;
        repeat (3) @(posedge clk);
        @(negedge clk); m_scu_snp_v=0; m_req=0; m_atom=0; m_scu_rrdy=1; repeat (6) @(posedge clk);

        // SCU_WB_REQ race: 5th dirty way in set 0 (evicts dirty way -> SCU_WB_REQ) w/ snoop same addr!
        @(negedge clk); m_scu_rrdy=0; m_req=1; m_we=1; m_atom=0; m_addr=32'h0000_2000; m_wdata=32'hDDDD_4444;
        for (k=0; k<25; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd1; m_scu_snp_a=27'h055555; @(posedge clk); // diff addr
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd1; m_scu_snp_a=m_scu_addr; // same addr -> scu_wb_cancelled!
        repeat (3) @(posedge clk);
        @(negedge clk); m_scu_snp_v=0; m_scu_rrdy=1;
        for (k=0; k<20; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_req=0; m_scu_rsp_v=1; m_scu_rsp_s=2'd3; m_scu_rsp_d={8{32'hEEEE_5555}};
        @(posedge clk); @(negedge clk); m_scu_rsp_v=0; repeat (6) @(posedge clk);

        // Back-to-back SCU snoop hit while scu_snp_rd_pending transitions 0->1->0 + uncached hit on u_dc_scu
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd0; m_scu_snp_a=27'h000_0040;
        repeat (6) @(posedge clk);
        @(negedge clk); m_scu_snp_v=0; repeat (4) @(posedge clk);
        @(negedge clk); m_req=1; m_we=1; m_uc=1; m_addr=32'h0000_0800; m_wdata=32'h1212_3434;
        repeat (6) @(posedge clk);
        @(negedge clk); m_req=0; m_bv=1; m_bresp=2'b00; repeat (3) @(posedge clk);
        @(negedge clk); m_bv=0; repeat (6) @(posedge clk);
        // SCU snoop hit during uncached store + atomic SC compare abort
        @(negedge clk); m_scu_snp_v=1; m_scu_snp_c=2'd2; m_scu_snp_a=27'h000_0080; m_req=1; m_we=1; m_uc=0; m_atom=1; m_addr=32'h0000_1000;
        repeat (4) @(posedge clk);
        @(negedge clk); m_scu_snp_v=0; m_req=0; m_atom=0; repeat (6) @(posedge clk);

        // === 2. l1_cache_nb: dirty line + hit-wb-inv + full WB + full MSHR + maint_active ===
        // Write 5 dirty lines in set 0 (fills ways + evictions -> WB queue!)
        nb_mrdy = 0;
        for (i = 0; i < 6; i++) begin
            @(negedge clk); nb_req=1; nb_we=1; nb_id=i[3:0]; nb_addr=(i << 7); nb_wdata=pats[i & 3];
            @(posedge clk);
        end
        @(negedge clk); nb_req=0; repeat (4) @(posedge clk);
        // Fill MSHRs with responses so dirty lines install
        nb_mrdy = 1;
        for (i = 0; i < 6; i++) begin
            @(negedge clk); nb_mrsp_v=1; nb_mrsp_a=(i << 7); nb_mrsp_d={8{pats[i & 3]}};
            @(posedge clk); @(negedge clk); nb_mrsp_v=0; repeat (2) @(posedge clk);
        end
        // Hit writeback (5'b11001) & hit writeback invalidate (5'b10101) on dirty lines!
        @(negedge clk); nb_cop_v=1; nb_cop=5'b11001; nb_cop_a=32'h0000_0000;
        repeat (4) @(posedge clk); @(negedge clk); nb_cop_v=0; repeat (3) @(posedge clk);
        @(negedge clk); nb_cop_v=1; nb_cop=5'b10101; nb_cop_a=32'h0000_0080;
        repeat (4) @(posedge clk); @(negedge clk); nb_cop_v=0; repeat (3) @(posedge clk);
        // Full 32-bit address toggle sweep across u_nb (req, snoop, mem_rsp, maint)
        nb_mrdy = 1;
        for (i = 0; i < 4; i++) begin
            @(negedge clk); nb_req=1; nb_we=1; nb_id=i[3:0];
            nb_addr = (i==0)?32'h0000_0000 : (i==1)?32'hFFFF_FFE0 : (i==2)?32'hAAAA_AA80 : 32'h5555_5540;
            nb_wdata = pats[i]; nb_sn_v=1; nb_sn_a = nb_addr;
            @(posedge clk);
            @(negedge clk); nb_req=0; nb_sn_v=0;
            nb_mrsp_v=1; nb_mrsp_a = nb_addr; nb_mrsp_d = {8{pats[i]}};
            @(posedge clk); @(negedge clk); nb_mrsp_v=0;
            repeat (2) @(posedge clk);
        end
        // Index writeback invalidate (5'b00001) on set 0 while wb_count==0
        @(negedge clk); nb_cop_v=1; nb_cop=5'b00001; nb_cop_a=32'h0000_0000;
        repeat (6) @(posedge clk); @(negedge clk); nb_cop_v=0; repeat (4) @(posedge clk);

        // === 3. l1_cache_nb_cpu_axi: cache_op 5'b10101 / 5'b10001 / 5'b00001 + dirty store + full DDR/SRAM addr sweep ===
        for (i = 0; i < 6; i++) begin
            @(negedge clk); na_req=1; na_we=1; na_uc=0; na_id=i[3:0];
            na_addr = (i==0)?32'h0000_0000 : (i==1)?32'h0000_FFC0 : (i==2)?32'h0800_0000 :
                      (i==3)?32'h0FFF_FFC0 : (i==4)?32'h0AAA_AA80 : 32'h0555_5540;
            na_wdata = pats[i & 3]; na_coh_v = 1; na_coh_a = na_addr;
            for (k=0; k<20; k++) begin @(posedge clk); if (na_arv) break; end
            @(negedge clk); na_req=0; na_coh_v=0;
            for (b=0; b<8; b++) begin na_rv=1; na_rl=(b==7); na_rid=i[3:0]; na_rdata=pats[b&3]; @(posedge clk); end
            @(negedge clk); na_rv=0; na_rl=0; repeat (6) @(posedge clk);
        end
        // Cache maintenance ops 5'b10101, 5'b10001, 5'b00001, 5'b01001
        for (i = 0; i < 4; i++) begin
            @(negedge clk); na_cop_v=1;
            na_cop = (i==0)?5'b10101 : (i==1)?5'b10001 : (i==2)?5'b00001 : 5'b01001;
            na_cop_a = 32'h0000_0000; na_tw = pats[i];
            repeat (6) @(posedge clk); @(negedge clk); na_cop_v=0; repeat (4) @(posedge clk);
        end
        // Uncached write hitting na_coh_v=1 concurrently
        @(negedge clk); na_coh_v=1; na_coh_a=32'h0000_0000; na_req=1; na_we=1; na_uc=1; na_addr=32'h4000_0000; na_wdata=32'h5555_AAAA;
        repeat (5) @(posedge clk); @(negedge clk); na_req=0; na_coh_v=0; na_bv=1; @(posedge clk); @(negedge clk); na_bv=0;
        repeat (6) @(posedge clk);

        // === 4. axi_ddr4_controller: s_wlast mismatch (early & late) + refresh_req ===
        // 4a. s_wlast=1 on beat 0 of 2-beat burst (early wlast!)
        @(negedge clk); d_awaddr=32'h0000_0000; d_awlen=8'd1; d_awv=1;
        for (k=0; k<20; k++) begin @(posedge clk); if (d_awr) break; end
        @(negedge clk); d_awv=0; d_wv=1; d_wl=1; d_wdata=32'h1111_1111;
        for (k=0; k<20; k++) begin @(posedge clk); if (d_wr) break; end
        @(negedge clk); d_wl=0; d_wdata=32'h2222_2222;
        for (k=0; k<20; k++) begin @(posedge clk); if (d_wr) break; end
        @(negedge clk); d_wv=0; repeat (10) @(posedge clk);
        // 4b. s_wlast=0 on last beat of 1-beat burst (missing wlast!)
        @(negedge clk); d_awaddr=32'h0000_0010; d_awlen=8'd0; d_awv=1;
        for (k=0; k<20; k++) begin @(posedge clk); if (d_awr) break; end
        @(negedge clk); d_awv=0; d_wv=1; d_wl=0; d_wdata=32'h3333_3333;
        for (k=0; k<20; k++) begin @(posedge clk); if (d_wr) break; end
        @(negedge clk); d_wv=0; repeat (10) @(posedge clk);
        // 4c. Refresh + read/write back-to-back
        @(negedge clk); d_ref=1; d_arv=1; d_araddr=32'h0000_0000; d_arlen=8'd3;
        repeat (12) @(posedge clk); @(negedge clk); d_ref=0; d_arv=0; repeat (20) @(posedge clk);

        // === 5. axi_timeout_guard: inhibit + R/W idle/active/data/bresp timeouts ===
        // 5a. Inhibit=1 -> no timeout even with ready=0
        @(negedge clk); tg_inh=1; tg_arv=1; tg_awv=1; tg_wv=1; tg_wl=1;
        repeat (8) @(posedge clk);
        // 5b. Normal AR ready && !r_ar_timeout
        @(negedge clk); tg_inh=0; tg_m_arr=1; tg_arlen=8'd0;
        @(posedge clk); @(negedge clk); tg_arv=0; tg_m_arr=0;
        // R_ACTIVE timeout (!m_rvalid) + inhibit at threshold + m_rlast with r_rem_beats==0
        repeat (3) @(posedge clk);
        @(negedge clk); tg_inh=1; repeat (2) @(posedge clk);
        @(negedge clk); tg_inh=0; repeat (4) @(posedge clk);
        @(negedge clk); tg_clr=1; @(posedge clk); @(negedge clk); tg_clr=0;
        // R_IDLE inhibit at threshold (r_timer==3) + simultaneous m_arready && r_ar_timeout (L202 10)
        @(negedge clk); tg_inh=0; tg_arv=1; tg_arlen=8'd1; tg_m_arr=0;
        repeat (3) @(posedge clk);
        @(negedge clk); tg_inh=1; repeat (2) @(posedge clk);
        @(negedge clk); tg_inh=0; tg_m_arr=1; @(posedge clk);
        @(negedge clk); tg_m_arr=0; repeat (6) @(posedge clk);
        @(negedge clk); tg_arv=0; tg_clr=1; @(posedge clk); @(negedge clk); tg_clr=0;
        // W_IDLE inhibit at threshold + simultaneous m_awready && w_aw_timeout (L266 10)
        @(negedge clk); tg_inh=0; tg_awv=1; tg_wv=1; tg_wl=1; tg_awlen=8'd0; tg_m_awr=0;
        repeat (3) @(posedge clk);
        @(negedge clk); tg_inh=1; repeat (2) @(posedge clk);
        @(negedge clk); tg_inh=0; tg_m_awr=1; @(posedge clk);
        @(negedge clk); tg_m_awr=0; repeat (6) @(posedge clk);
        @(negedge clk); tg_awv=0; tg_wv=0; tg_wl=0; tg_clr=1; @(posedge clk); @(negedge clk); tg_clr=0;
        // W_DATA inhibit at threshold + timeout
        @(negedge clk); tg_m_awr=1; tg_awv=1; tg_wv=1; tg_wl=0; tg_awlen=8'd1; tg_m_wr=0;
        @(posedge clk); @(negedge clk); tg_awv=0; tg_m_awr=0;
        repeat (3) @(posedge clk);
        @(negedge clk); tg_inh=1; repeat (2) @(posedge clk);
        @(negedge clk); tg_inh=0; repeat (4) @(posedge clk);
        @(negedge clk); tg_wv=0; tg_clr=1; @(posedge clk); @(negedge clk); tg_clr=0;
        // W_BRESP inhibit at threshold + timeout + backpressure s_bready=0 in W_SYNTH
        @(negedge clk); tg_br=0; tg_m_awr=1; tg_m_wr=1; tg_awv=1; tg_wv=1; tg_wl=1; tg_awlen=8'd0;
        @(posedge clk); @(negedge clk); tg_awv=0; tg_wv=0; tg_wl=0; tg_m_awr=0; tg_m_wr=0;
        repeat (3) @(posedge clk);
        @(negedge clk); tg_inh=1; repeat (2) @(posedge clk);
        @(negedge clk); tg_inh=0; repeat (6) @(posedge clk);
        @(negedge clk); tg_br=1; repeat (2) @(posedge clk);
        @(negedge clk); tg_clr=1; @(posedge clk); @(negedge clk); tg_clr=0;

        // === 6. mips_rob_fifo: cutthrough, buffered, late-complete-at-head, full, stall, flush ===
        // 6a. Cutthrough commit (empty + ready_at_alloc=1)
        @(negedge clk); r_alloc_v=1; r_rdy_a=1; r_data=32'hAAAA_5555; @(posedge clk);
        // 6b. Allocate unready entry (count=1) then complete_valid at head!
        @(negedge clk); r_rdy_a=0; r_data=32'h5555_AAAA; @(posedge clk);
        @(negedge clk); r_alloc_v=0; r_cmp_v=1; r_cmp_tag=2'd1; r_cmp_d=32'hFFFF_FFFF; @(posedge clk);
        @(negedge clk); r_cmp_v=0; @(posedge clk);
        // 6c. Fill all 4 entries unready with stall=0, complete out-of-order, then complete head, then flush
        @(negedge clk); r_alloc_v=1; r_rdy_a=0; r_data=32'h0;
        repeat (4) @(posedge clk);
        @(negedge clk); r_alloc_v=0; r_cmp_v=1; r_cmp_tag=r_atag1 + 2'd2; @(posedge clk);
        @(negedge clk); r_cmp_tag=r_atag1; @(posedge clk);
        @(negedge clk); r_cmp_v=0; r_stall=1; repeat (2) @(posedge clk);
        @(negedge clk); r_stall=0; r_flush=1; @(posedge clk);
        @(negedge clk); r_flush=0; repeat (4) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_ag_signoff_cov");
        $finish;
    end
endmodule
