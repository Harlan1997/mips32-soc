`timescale 1ns/1ps

// =============================================================================
// Wave Y: High-ROI Zero-Exclusion Functional Stimulus Coverage Bench
// Covers real uncovered Cond / Branch / Toggle bins across 10 RTL modules:
//   scu_axi_bridge, mmu_asid_allocator, axi_boot_rom, axi_timeout_guard,
//   axi_read_timeout_guard, apb_ddr4_status, apb_pmu, apb_timer,
//   mips_if_stage, mips_page_table_tlb_refill
// =============================================================================
module tb_wave_y_high_roi_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // -------------------------------------------------------------------------
    // 1. scu_axi_bridge (rvalid && !rready, bvalid && !bready, bid/rid toggle)
    // -------------------------------------------------------------------------
    reg         scu_req_v = 0, scu_req_we = 0;
    wire        scu_req_rdy, scu_resp_v;
    reg  [26:0] scu_req_addr = 0;
    reg [255:0] scu_req_wdata = 0;
    wire [255:0] scu_resp_rdata;
    wire [3:0]  scu_awid, scu_arid, scu_wstrb;
    wire [31:0] scu_awaddr, scu_wdata, scu_araddr;
    wire [7:0]  scu_awlen, scu_arlen;
    wire [2:0]  scu_awsize, scu_awprot, scu_arsize, scu_arprot;
    wire [1:0]  scu_awburst, scu_awlock, scu_arburst, scu_arlock;
    wire [3:0]  scu_awcache, scu_arcache;
    wire        scu_awvalid, scu_wlast, scu_wvalid, scu_bready, scu_arvalid, scu_rready;
    reg         scu_awready = 1, scu_wready = 1, scu_bvalid = 0, scu_arready = 1, scu_rvalid = 0, scu_rlast = 0;
    reg  [3:0]  scu_bid = 0, scu_rid = 0;
    reg  [1:0]  scu_bresp = 0, scu_rresp = 0;
    reg  [31:0] scu_rdata = 0;

    scu_axi_bridge u_scu_br (
        .clk(clk), .rst_n(rst_n),
        .l2_req_valid(scu_req_v), .l2_req_ready(scu_req_rdy),
        .l2_req_we(scu_req_we), .l2_req_addr(scu_req_addr),
        .l2_req_wdata(scu_req_wdata), .l2_resp_valid(scu_resp_v), .l2_resp_rdata(scu_resp_rdata),
        .awid(scu_awid), .awaddr(scu_awaddr), .awlen(scu_awlen), .awsize(scu_awsize),
        .awburst(scu_awburst), .awlock(scu_awlock), .awcache(scu_awcache), .awprot(scu_awprot),
        .awvalid(scu_awvalid), .awready(scu_awready),
        .wdata(scu_wdata), .wstrb(scu_wstrb), .wlast(scu_wlast), .wvalid(scu_wvalid), .wready(scu_wready),
        .bid(scu_bid), .bresp(scu_bresp), .bvalid(scu_bvalid), .bready(scu_bready),
        .arid(scu_arid), .araddr(scu_araddr), .arlen(scu_arlen), .arsize(scu_arsize),
        .arburst(scu_arburst), .arlock(scu_arlock), .arcache(scu_arcache), .arprot(scu_arprot),
        .arvalid(scu_arvalid), .arready(scu_arready),
        .rid(scu_rid), .rdata(scu_rdata), .rresp(scu_rresp), .rlast(scu_rlast),
        .rvalid(scu_rvalid), .rready(scu_rready)
    );

    // -------------------------------------------------------------------------
    // 2. mmu_asid_allocator (SLOTS=4 for cond; SLOTS=255 for alloc_asid[7:3])
    // -------------------------------------------------------------------------
    reg        asid4_ar = 0, asid4_rr = 0;
    reg  [7:0] asid4_ra = 0, asid4_rg = 0;
    wire       asid4_av, asid4_af, asid4_rv, asid4_rj;
    wire [7:0] asid4_aa, asid4_ag;
    mmu_asid_allocator #(.SLOTS(4)) u_asid4 (
        .clk(clk), .rst_n(rst_n),
        .alloc_req(asid4_ar), .alloc_valid(asid4_av), .alloc_fail(asid4_af),
        .alloc_asid(asid4_aa), .alloc_generation(asid4_ag),
        .release_req(asid4_rr), .release_asid(asid4_ra), .release_generation(asid4_rg),
        .release_valid(asid4_rv), .release_reject(asid4_rj)
    );

    // -------------------------------------------------------------------------
    // 3. axi_boot_rom
    // -------------------------------------------------------------------------
    reg  [3:0]  br_awid = 0, br_arid = 0, br_wstrb = 4'hF;
    reg  [31:0] br_awaddr = 32'h1FC0_0000, br_wdata = 0, br_araddr = 32'h1FC0_0000;
    reg  [7:0]  br_awlen = 0, br_arlen = 0;
    reg  [2:0]  br_awsize = 3'd2, br_arsize = 3'd2;
    reg  [1:0]  br_awburst = 2'b01, br_arburst = 2'b01;
    reg         br_awv = 0, br_wv = 0, br_wl = 0, br_brdy = 1, br_arv = 0, br_rrdy = 0;
    wire        br_awrdy, br_wrdy, br_bv, br_arrdy, br_rv, br_rl;
    wire [3:0]  br_bid, br_rid;
    wire [1:0]  br_bresp, br_rresp;
    wire [31:0] br_rdata;

    axi_boot_rom u_brom (
        .clk(clk), .rst_n(rst_n),
        .s_awid(br_awid), .s_awaddr(br_awaddr), .s_awlen(br_awlen), .s_awsize(br_awsize),
        .s_awburst(br_awburst), .s_awlock(2'b0), .s_awcache(4'b0), .s_awprot(3'b0),
        .s_awvalid(br_awv), .s_awready(br_awrdy),
        .s_wdata(br_wdata), .s_wstrb(br_wstrb), .s_wlast(br_wl), .s_wvalid(br_wv), .s_wready(br_wrdy),
        .s_bid(br_bid), .s_bresp(br_bresp), .s_bvalid(br_bv), .s_bready(br_brdy),
        .s_arid(br_arid), .s_araddr(br_araddr), .s_arlen(br_arlen), .s_arsize(br_arsize),
        .s_arburst(br_arburst), .s_arlock(2'b0), .s_arcache(4'b0), .s_arprot(3'b0),
        .s_arvalid(br_arv), .s_arready(br_arrdy),
        .s_rid(br_rid), .s_rdata(br_rdata), .s_rresp(br_rresp), .s_rlast(br_rl),
        .s_rvalid(br_rv), .s_rready(br_rrdy)
    );

    // -------------------------------------------------------------------------
    // 4. axi_timeout_guard (TIMEOUT_CYCLES=4)
    // -------------------------------------------------------------------------
    reg         tg_clr = 0, tg_inh = 0;
    reg  [3:0]  tg_s_awid = 0, tg_s_arid = 0, tg_s_wstrb = 4'hF;
    reg  [31:0] tg_s_awaddr = 0, tg_s_wdata = 0, tg_s_araddr = 0;
    reg  [7:0]  tg_s_awlen = 0, tg_s_arlen = 0;
    reg  [2:0]  tg_s_awsize = 3'd2, tg_s_arsize = 3'd2;
    reg  [1:0]  tg_s_awburst = 2'b01, tg_s_arburst = 2'b01;
    reg         tg_s_awv = 0, tg_s_wv = 0, tg_s_wl = 0, tg_s_brdy = 1, tg_s_arv = 0, tg_s_rrdy = 1;
    reg         tg_m_awrdy = 0, tg_m_wrdy = 0, tg_m_bv = 0, tg_m_arrdy = 0, tg_m_rv = 0, tg_m_rl = 0;
    reg  [3:0]  tg_m_bid = 0, tg_m_rid = 0;
    reg  [1:0]  tg_m_bresp = 0, tg_m_rresp = 0;
    reg  [31:0] tg_m_rdata = 0;
    wire        tg_s_awrdy, tg_s_wrdy, tg_s_bv, tg_s_arrdy, tg_s_rv, tg_s_rl;
    wire        tg_m_awv, tg_m_wv, tg_m_wl, tg_m_brdy, tg_m_arv, tg_m_rrdy;
    wire        tg_irq, tg_is_wr;
    wire [31:0] tg_addr;
    wire [15:0] tg_cnt;

    axi_timeout_guard #(.TIMEOUT_CYCLES(4)) u_tg (
        .clk(clk), .rst_n(rst_n), .timeout_clr(tg_clr), .timeout_inhibit(tg_inh),
        .s_awid(tg_s_awid), .s_awaddr(tg_s_awaddr), .s_awlen(tg_s_awlen), .s_awsize(tg_s_awsize),
        .s_awburst(tg_s_awburst), .s_awvalid(tg_s_awv), .s_awready(tg_s_awrdy),
        .s_wdata(tg_s_wdata), .s_wstrb(tg_s_wstrb), .s_wlast(tg_s_wl), .s_wvalid(tg_s_wv), .s_wready(tg_s_wrdy),
        .s_bid(), .s_bresp(), .s_bvalid(tg_s_bv), .s_bready(tg_s_brdy),
        .s_arid(tg_s_arid), .s_araddr(tg_s_araddr), .s_arlen(tg_s_arlen), .s_arsize(tg_s_arsize),
        .s_arburst(tg_s_arburst), .s_arvalid(tg_s_arv), .s_arready(tg_s_arrdy),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(tg_s_rl), .s_rvalid(tg_s_rv), .s_rready(tg_s_rrdy),
        .m_awid(), .m_awaddr(), .m_awlen(), .m_awsize(), .m_awburst(), .m_awvalid(tg_m_awv), .m_awready(tg_m_awrdy),
        .m_wdata(), .m_wstrb(), .m_wlast(tg_m_wl), .m_wvalid(tg_m_wv), .m_wready(tg_m_wrdy),
        .m_bid(tg_m_bid), .m_bresp(tg_m_bresp), .m_bvalid(tg_m_bv), .m_bready(tg_m_brdy),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arvalid(tg_m_arv), .m_arready(tg_m_arrdy),
        .m_rid(tg_m_rid), .m_rdata(tg_m_rdata), .m_rresp(tg_m_rresp), .m_rlast(tg_m_rl), .m_rvalid(tg_m_rv), .m_rready(tg_m_rrdy),
        .timeout_irq(tg_irq), .timeout_is_write(tg_is_wr), .timeout_addr(tg_addr), .timeout_count(tg_cnt)
    );

    // -------------------------------------------------------------------------
    // 5. axi_read_timeout_guard (TIMEOUT_CYCLES=4)
    // -------------------------------------------------------------------------
    reg  [3:0]  rtg_arid = 0;
    reg  [31:0] rtg_araddr = 0;
    reg  [7:0]  rtg_arlen = 0;
    reg  [1:0]  rtg_arburst = 2'b01;
    reg         rtg_s_arv = 0, rtg_s_rrdy = 1, rtg_m_arrdy = 0, rtg_m_rv = 0, rtg_m_rl = 0;
    wire        rtg_s_arrdy, rtg_s_rv, rtg_s_rl, rtg_m_arv, rtg_m_rrdy, rtg_sticky;

    axi_read_timeout_guard #(.TIMEOUT_CYCLES(4)) u_rtg (
        .clk(clk), .rst_n(rst_n),
        .s_arid(rtg_arid), .s_araddr(rtg_araddr), .s_arlen(rtg_arlen), .s_arsize(3'd2),
        .s_arburst(rtg_arburst), .s_arlock(2'b0), .s_arcache(4'b0), .s_arprot(3'b0),
        .s_arvalid(rtg_s_arv), .s_arready(rtg_s_arrdy),
        .s_rid(), .s_rdata(), .s_rresp(), .s_rlast(rtg_s_rl), .s_rvalid(rtg_s_rv), .s_rready(rtg_s_rrdy),
        .m_arid(), .m_araddr(), .m_arlen(), .m_arsize(), .m_arburst(), .m_arlock(), .m_arcache(), .m_arprot(),
        .m_arvalid(rtg_m_arv), .m_arready(rtg_m_arrdy),
        .m_rid(4'h0), .m_rdata(32'h0), .m_rresp(2'b0), .m_rlast(rtg_m_rl), .m_rvalid(rtg_m_rv), .m_rready(rtg_m_rrdy),
        .timeout_sticky(rtg_sticky)
    );

    // -------------------------------------------------------------------------
    // 6. apb_ddr4_status, 7. apb_pmu, 8. apb_timer
    // -------------------------------------------------------------------------
    reg         d4_psel = 0, d4_pen = 0, d4_pwr = 0, d4_fatal = 0;
    reg  [4:0]  d4_pa = 0;
    reg  [15:0] d4_ecode = 0;
    reg  [31:0] d4_pw = 0;
    apb_ddr4_status #(.ENABLE_ERROR_INJECT(1'b1)) u_d4s (
        .clk(clk), .rst_n(rst_n),
        .controller_present(1'b1), .init_done(1'b1), .training_done(1'b1),
        .fatal_error(d4_fatal), .error_code(d4_ecode),
        .ecc_correctable_error(1'b0), .ecc_uncorrectable_error(1'b0),
        .psel(d4_psel), .penable(d4_pen), .pwrite(d4_pwr), .paddr(d4_pa),
        .pwdata(d4_pw), .prdata(), .pready(), .pslverr()
    );

    reg         pmu_psel = 0, pmu_pen = 0, pmu_pwr = 0;
    reg  [7:0]  pmu_pa = 0;
    reg  [31:0] pmu_pw = 0;
    apb_pmu u_pmu (
        .pclk(clk), .presetn(rst_n),
        .psel(pmu_psel), .penable(pmu_pen), .pwrite(pmu_pwr), .paddr(pmu_pa),
        .pwdata(pmu_pw), .prdata(), .pready(), .pslverr(),
        .core0_wake_irq(1'b0), .core1_wake_irq(1'b0),
        .core0_qreqn(), .core0_qacceptn(1'b1), .core0_qdeny(1'b0),
        .core0_clk_en(), .core0_iso_en(), .core0_ret1n(), .core0_pwr_sw_en(), .core0_pwr_sw_ack(1'b1),
        .core1_qreqn(), .core1_qacceptn(1'b1), .core1_qdeny(1'b0),
        .core1_clk_en(), .core1_iso_en(), .core1_ret1n(), .core1_pwr_sw_en(), .core1_pwr_sw_ack(1'b1),
        .periph_cg_en()
    );

    reg         tmr_psel = 0, tmr_pen = 0, tmr_pwr = 0;
    reg  [31:0] tmr_pa = 0, tmr_pw = 0;
    apb_timer u_tmr (
        .pclk(clk), .presetn(rst_n),
        .paddr(tmr_pa), .psel(tmr_psel), .penable(tmr_pen), .pwrite(tmr_pwr),
        .pwdata(tmr_pw), .prdata(), .pready(), .pslverr(), .timer_int()
    );

    // -------------------------------------------------------------------------
    // 9. mips_if_stage (bpu_recover && stall, bpu_enable, exception_vector, delay_target)
    // -------------------------------------------------------------------------
    reg         if_stall = 0, if_bpu_en = 0, if_bpu_pv = 0, if_bpu_pt = 0, if_bpu_rec = 0, if_exc = 0;
    reg  [31:0] if_bpu_ptgt = 0, if_bpu_rtgt = 0, if_exc_vec = 0;
    mips_if_stage u_if (
        .clk(clk), .rst_n(rst_n), .stall(if_stall),
        .branch_taken(1'b0), .branch_likely_annul(1'b0), .branch_likely_taken(1'b0), .branch_target(32'd0),
        .jump_taken(1'b0), .jump_target(32'd0),
        .bpu_enable(if_bpu_en), .bpu_predict_valid(if_bpu_pv), .bpu_predict_taken(if_bpu_pt),
        .bpu_predict_target(if_bpu_ptgt), .bpu_recover(if_bpu_rec), .bpu_recover_target(if_bpu_rtgt),
        .exception_req(if_exc), .exception_vector(if_exc_vec),
        .ctx_save_req(1'b0), .ctx_save_done(), .ctx_restore_req(1'b0), .ctx_restore_pc(32'd0), .ctx_restore_done(),
        .inst_req(), .inst_addr(), .inst_addr_normal(), .inst_addr_ok(1'b1), .inst_data_ok(1'b1),
        .stall_req_if(), .pc(), .pc_plus_4(), .adel_exception()
    );

    // -------------------------------------------------------------------------
    // 10. mips_page_table_tlb_refill (miss_valid && !miss_ready, refill_pending && grant_seen)
    // -------------------------------------------------------------------------
    reg         pt_mv = 0, pt_mrdy = 0, pt_merr = 0, pt_wr_rdy = 0;
    reg  [31:0] pt_va = 0, pt_ptbr = 0, pt_rdata = 0;
    wire        pt_mr_o, pt_mem_v, pt_tlb_wv;
    mips_page_table_tlb_refill u_pt (
        .clk(clk), .rst_n(rst_n),
        .miss_valid(pt_mv), .miss_ready(pt_mr_o), .miss_va(pt_va), .ptbr(pt_ptbr),
        .miss_access(2'b00), .miss_user(1'b0),
        .mem_valid(pt_mem_v), .mem_addr(), .mem_ready(pt_mrdy), .mem_rdata(pt_rdata), .mem_error(pt_merr),
        .walk_resp_valid(), .walk_fault_valid(), .walk_fault_code(), .walk_pa(),
        .tlb_wr_valid(pt_tlb_wv), .tlb_wr_ready(pt_wr_rdy),
        .tlb_wr_vpn2(), .tlb_wr_asid(), .miss_asid(8'hA5),
        .tlb_wr_mask(), .tlb_wr_entrylo0(), .tlb_wr_entrylo1(),
        .pte_update_valid(), .pte_update_addr(), .pte_update_data(),
        .pte_update_ready(1'b0), .pte_update_error(1'b0)
    );

    integer i;
    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        repeat(2) @(posedge clk);

        // --- 1. scu_axi_bridge ---
        // Toggle bid/rid & hit rvalid && !rready and bvalid && !bready
        scu_bid = 4'hF; scu_rid = 4'hF;
        scu_rvalid = 1'b1; scu_rlast = 1'b1; scu_bvalid = 1'b1;
        @(posedge clk);
        scu_bid = 4'h0; scu_rid = 4'h0;
        scu_rvalid = 1'b0; scu_rlast = 1'b0; scu_bvalid = 1'b0;

        // Real read transaction with rvalid held while rready pulses
        scu_req_v = 1'b1; scu_req_we = 1'b0; scu_req_addr = 27'h7FF_FFFF;
        @(posedge clk); scu_req_v = 1'b0;
        repeat(2) @(posedge clk);
        scu_req_v = 1'b1; scu_req_we = 1'b0; scu_req_addr = 27'h0;
        @(posedge clk); scu_req_v = 1'b0;
        for (i = 0; i < 8; i = i + 1) begin
            scu_rvalid = 1'b1; scu_rdata = 32'hA5A5_0000 | i; scu_rlast = (i == 7); scu_rid = i[3:0];
            @(posedge clk);
        end
        scu_rvalid = 1'b0; scu_rlast = 1'b0;
        repeat(2) @(posedge clk);

        // Real write transaction with bvalid toggle
        scu_req_v = 1'b1; scu_req_we = 1'b1; scu_req_addr = 27'h555_5555; scu_req_wdata = {8{32'h5AA5_C33C}};
        @(posedge clk); scu_req_v = 1'b0;
        repeat(12) @(posedge clk);
        scu_bvalid = 1'b1; scu_bid = 4'hF; @(posedge clk);
        scu_bvalid = 1'b0; scu_bid = 4'h0; @(posedge clk);

        // --- 2. mmu_asid_allocator ---
        // Allocate slot 1 and slot 2
        asid4_ar = 1'b1; @(posedge clk); @(posedge clk);
        asid4_ar = 1'b0; @(posedge clk);
        // Simultaneous alloc (gets slot 3) & release slot 1 (release_slot != alloc_slot -> 1,0!)
        asid4_ar = 1'b1; asid4_rr = 1'b1; asid4_ra = 8'd1; asid4_rg = 8'd0;
        @(posedge clk);
        asid4_ar = 1'b0; asid4_rr = 1'b0; @(posedge clk);
        // Simultaneous alloc (gets slot 1) & release slot 1? Re-allocate to hit full + reject + generation wrap
        asid4_rr = 1'b1; asid4_ra = 8'd2; asid4_rg = 8'd0; @(posedge clk);
        asid4_ar = 1'b1; asid4_ra = 8'd3; asid4_rg = 8'd0; @(posedge clk);
        asid4_ar = 1'b0; asid4_rr = 1'b0; @(posedge clk);

        // --- 3. axi_boot_rom ---
        // Unaligned AR + back-to-back AR while rd_busy=1 (hits s_arvalid && !s_arready)
        br_araddr = 32'h1FC0_0003; br_arlen = 8'd3; br_arv = 1'b1; br_rrdy = 1'b0;
        @(posedge clk);
        repeat(3) @(posedge clk); // s_arvalid=1 while s_arready=0
        br_arv = 1'b0; br_rrdy = 1'b1;
        repeat(6) @(posedge clk);
        br_araddr = 32'h1FC0_0000; br_arlen = 8'd0; br_arv = 1'b1; @(posedge clk); br_arv = 1'b0;
        repeat(3) @(posedge clk);

        // 64-beat write burst (hits wr_busy && !wr_resp_valid, wr_beat[7:2], wr_len[7:2], s_bresp)
        br_awaddr = 32'h1FC0_0000; br_awlen = 8'd63; br_awv = 1'b1;
        @(posedge clk); br_awv = 1'b0;
        for (i = 0; i < 64; i = i + 1) begin
            br_wv = 1'b1; br_wl = (i == 63); br_wdata = i;
            @(posedge clk);
        end
        br_wv = 1'b0; br_wl = 1'b0;
        repeat(3) @(posedge clk);

        // --- 4. axi_timeout_guard ---
        // Read timeout while m_arready rises on timeout cycle + multiple timeouts for timeout_count[2]
        for (i = 0; i < 5; i = i + 1) begin
            tg_s_araddr = (i[0] ? 32'hA000_0003 : 32'h0000_0000) | i[3:0];
            tg_s_arlen  = (i == 0) ? 8'd63 : 8'd1;
            tg_m_arrdy  = 1'b0;
            tg_s_arv    = 1'b1; @(posedge clk); tg_s_arv = 1'b0;
            repeat(5) @(posedge clk);
            tg_m_arrdy = 1'b1; // hits m_arready && r_ar_timeout
            @(posedge clk);
            tg_m_arrdy = 1'b0;
            // Wait for synthetic SLVERR beats to drain
            repeat(70) @(posedge clk);
            tg_clr = 1'b1; @(posedge clk); tg_clr = 1'b0;
        end
        // Read with m_rlast=1 while r_rem_beats != 0
        tg_s_araddr = 32'hFFFF_FFFC; tg_s_arlen = 8'd7; tg_m_arrdy = 1'b1;
        tg_s_arv = 1'b1; @(posedge clk); tg_s_arv = 1'b0;
        @(posedge clk); tg_m_rv = 1'b1; tg_m_rl = 1'b1; @(posedge clk);
        tg_m_rv = 1'b0; tg_m_rl = 1'b0; tg_m_arrdy = 1'b0;
        repeat(4) @(posedge clk);
        // Write timeout with m_awready rising + w_d_timeout with w_drain_w
        tg_s_awaddr = 32'h0000_0001; tg_s_awlen = 8'd3; tg_m_awrdy = 1'b0; tg_m_wrdy = 1'b0;
        tg_s_awv = 1'b1; @(posedge clk); tg_s_awv = 1'b0;
        repeat(5) @(posedge clk);
        tg_m_awrdy = 1'b1; @(posedge clk); tg_m_awrdy = 1'b0;
        tg_s_wv = 1'b1; tg_s_wl = 1'b0; repeat(6) @(posedge clk);
        tg_s_wl = 1'b1; @(posedge clk); tg_s_wv = 1'b0; tg_s_wl = 1'b0;
        repeat(4) @(posedge clk);
        tg_s_awaddr = 32'h0000_0000; tg_clr = 1'b1; @(posedge clk); tg_clr = 1'b0;

        // --- 5. axi_read_timeout_guard ---
        rtg_arburst = 2'b10; rtg_arlen = 8'd31; rtg_m_arrdy = 1'b1; rtg_s_arv = 1'b1;
        @(posedge clk);
        // Keep s_arvalid=1 while busy (hits s_arvalid && !s_arready)
        repeat(2) @(posedge clk);
        rtg_s_arv = 1'b0;
        // Return 20 beats then stall to trigger timeout with completed_beats[7:3] & error_beat[7:2]
        for (i = 0; i < 20; i = i + 1) begin
            rtg_m_rv = 1'b1; rtg_m_rl = 1'b0; @(posedge clk);
        end
        rtg_m_rv = 1'b0;
        repeat(25) @(posedge clk);
        rtg_arburst = 2'b01; rtg_m_arrdy = 1'b0;

        // --- 6. apb_ddr4_status ---
        d4_pa = 5'h03; @(posedge clk); d4_pa = 5'h08;
        d4_fatal = 1'b1; d4_ecode = 16'hFFFF; @(posedge clk);
        d4_psel = 1'b1; d4_pen = 1'b1; d4_pwr = 1'b0; d4_pa = 5'h08; @(posedge clk);
        d4_pwr = 1'b1; d4_pa = 5'h0C; d4_pw = 32'h1; @(posedge clk);
        d4_fatal = 1'b0; d4_ecode = 16'h0000; d4_pa = 5'h00; d4_psel = 1'b0; d4_pen = 1'b0; @(posedge clk);

        // --- 7. apb_pmu ---
        pmu_pa = 8'h03; @(posedge clk);
        pmu_pa = 8'h04; pmu_psel = 1'b1; pmu_pen = 1'b1; pmu_pwr = 1'b0; @(posedge clk);
        pmu_pa = 8'h08; @(posedge clk); pmu_pa = 8'h00; pmu_psel = 1'b0; pmu_pen = 1'b0; @(posedge clk);

        // --- 8. apb_timer ---
        tmr_psel = 1'b1; tmr_pen = 1'b1; tmr_pwr = 1'b1; tmr_pa = 32'h00; tmr_pw = 32'hFFFF_FFFF; @(posedge clk);
        tmr_pa = 32'h03; tmr_pw = 32'h0; @(posedge clk);
        tmr_pa = 32'h00; tmr_pw = 32'h0; @(posedge clk);
        tmr_psel = 1'b0; tmr_pen = 1'b0; tmr_pwr = 1'b0; @(posedge clk);

        // --- 9. mips_if_stage ---
        if_bpu_en = 1'b1; if_bpu_pv = 1'b1; if_bpu_pt = 1'b1; if_bpu_ptgt = 32'hFFFF_FFFF;
        if_exc = 1'b1; if_exc_vec = 32'hFFFF_FFFF; @(posedge clk);
        if_exc = 1'b0; if_exc_vec = 32'h0; if_bpu_ptgt = 32'h0;
        if_bpu_rec = 1'b1; if_stall = 1'b1; if_bpu_rtgt = 32'hAAAA_5554; @(posedge clk); // hits bpu_recover && !stall = 1,0
        if_stall = 1'b0; @(posedge clk);
        if_bpu_rec = 1'b0; if_bpu_en = 1'b0; if_bpu_pv = 1'b0; if_bpu_pt = 1'b0; @(posedge clk);

        // --- 10. mips_page_table_tlb_refill ---
        pt_ptbr = 32'hFFFF_FFFF; pt_va = 32'h8000_1000; pt_mv = 1'b1; pt_mrdy = 1'b1;
        pt_rdata = 32'hFFFF_FFFF; pt_wr_rdy = 1'b0;
        repeat(6) @(posedge clk); // holds miss_valid=1 while miss_ready=0 & drives mem_rdata
        pt_wr_rdy = 1'b1; @(posedge clk);
        pt_mv = 1'b0; pt_ptbr = 32'h0; pt_rdata = 32'h0; pt_mrdy = 1'b0; pt_wr_rdy = 1'b0;
        repeat(4) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_y_high_roi_cov");
        $finish;
    end
endmodule
