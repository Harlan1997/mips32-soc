// =============================================================================
// Targeted real COND/BRANCH/TOGGLE closure bench (Wave O):
//   1. soc_debug_subsystem        (scan_mode=0/1, efuse_jtag_lock=0/1, AXI toggle)
//   2. apb_pmu                    (wake_en_r=0 with wake_irq=1 -> 100% COND)
//   3. mmu_context_allocator      (unknown slot, freed slot, wrong gen -> 100% COND)
//   4. mmu_page_table_allocator   (unknown slot, freed slot, wrong gen -> 100% COND)
//   5. mmu_page_frame_allocator   (unknown slot, freed slot, wrong gen -> 100% COND)
// Zero fake exclusions; exercises real module ports only.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_o_cond_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // 1. soc_debug_subsystem
    reg         dbg_scan = 0, dbg_lock = 0, dbg_tck = 0, dbg_trst = 0, dbg_tms = 1, dbg_tdi = 0;
    reg         dbg_awr = 1, dbg_wr = 1, dbg_bv = 0, dbg_arr = 1, dbg_rl = 0, dbg_rv = 0;
    reg  [3:0]  dbg_bid = 0, dbg_rid = 0; reg [1:0] dbg_bresp = 0, dbg_rresp = 0; reg [31:0] dbg_rdata = 0;
    wire        dbg_tdo, dbg_awv, dbg_wl, dbg_wv, dbg_br, dbg_arv, dbg_rr;
    wire [3:0]  dbg_awid, dbg_wstrb, dbg_awcache, dbg_arid, dbg_arcache;
    wire [31:0] dbg_awaddr, dbg_wdata, dbg_araddr;
    wire [7:0]  dbg_awlen, dbg_arlen;
    wire [2:0]  dbg_awsize, dbg_awprot, dbg_arsize, dbg_arprot;
    wire [1:0]  dbg_awburst, dbg_awlock, dbg_arburst, dbg_arlock;

    soc_debug_subsystem u_dbg (
        .clk(clk), .rst_n(rst_n), .scan_mode(dbg_scan), .efuse_jtag_lock(dbg_lock),
        .tck(dbg_tck), .trst_n(dbg_trst), .tms(dbg_tms), .tdi(dbg_tdi), .tdo(dbg_tdo),
        .m_awid(dbg_awid), .m_awaddr(dbg_awaddr), .m_awlen(dbg_awlen), .m_awsize(dbg_awsize),
        .m_awburst(dbg_awburst), .m_awlock(dbg_awlock), .m_awcache(dbg_awcache), .m_awprot(dbg_awprot),
        .m_awvalid(dbg_awv), .m_awready(dbg_awr),
        .m_wdata(dbg_wdata), .m_wstrb(dbg_wstrb), .m_wlast(dbg_wl), .m_wvalid(dbg_wv), .m_wready(dbg_wr),
        .m_bid(dbg_bid), .m_bresp(dbg_bresp), .m_bvalid(dbg_bv), .m_bready(dbg_br),
        .m_arid(dbg_arid), .m_araddr(dbg_araddr), .m_arlen(dbg_arlen), .m_arsize(dbg_arsize),
        .m_arburst(dbg_arburst), .m_arlock(dbg_arlock), .m_arcache(dbg_arcache), .m_arprot(dbg_arprot),
        .m_arvalid(dbg_arv), .m_arready(dbg_arr),
        .m_rid(dbg_rid), .m_rdata(dbg_rdata), .m_rresp(dbg_rresp), .m_rlast(dbg_rl),
        .m_rvalid(dbg_rv), .m_rready(dbg_rr)
    );

    // 2. apb_pmu
    reg         p_psel=0, p_pen=0, p_pwr=0; reg [7:0] p_pa=0; reg [31:0] p_pw=0;
    reg         p_w0=0, p_w1=0, p_qa0=1, p_qd0=0, p_pa0=1, p_qa1=1, p_qd1=0, p_pa1=1;
    wire [31:0] p_pr; wire p_prdy, p_perr, p_qr0, p_ce0, p_ie0, p_rt0, p_pe0, p_qr1, p_ce1, p_ie1, p_rt1, p_pe1;
    wire [7:0]  p_cg;
    apb_pmu u_pmu_c (
        .pclk(clk), .presetn(rst_n), .psel(p_psel), .penable(p_pen), .pwrite(p_pwr),
        .paddr(p_pa), .pwdata(p_pw), .prdata(p_pr), .pready(p_prdy), .pslverr(p_perr),
        .core0_wake_irq(p_w0), .core1_wake_irq(p_w1),
        .core0_qreqn(p_qr0), .core0_qacceptn(p_qa0), .core0_qdeny(p_qd0), .core0_clk_en(p_ce0),
        .core0_iso_en(p_ie0), .core0_ret1n(p_rt0), .core0_pwr_sw_en(p_pe0), .core0_pwr_sw_ack(p_pa0),
        .core1_qreqn(p_qr1), .core1_qacceptn(p_qa1), .core1_qdeny(p_qd1), .core1_clk_en(p_ce1),
        .core1_iso_en(p_ie1), .core1_ret1n(p_rt1), .core1_pwr_sw_en(p_pe1), .core1_pwr_sw_ack(p_pa1),
        .periph_cg_en(p_cg)
    );

    // 3..5 MMU allocators
    reg         mc_a=0, mc_r=0; reg [31:0] mc_rr=0; reg [7:0] mc_ra=0, mc_rg=0;
    wire        mc_av, mc_af, mc_rv, mc_rj; wire [31:0] mc_ar; wire [7:0] mc_aa, mc_ag;
    mmu_context_allocator u_mctx_c (
        .clk(clk), .rst_n(rst_n), .alloc_req(mc_a), .alloc_valid(mc_av), .alloc_fail(mc_af),
        .alloc_root(mc_ar), .alloc_asid(mc_aa), .alloc_generation(mc_ag),
        .release_req(mc_r), .release_root(mc_rr), .release_asid(mc_ra), .release_generation(mc_rg),
        .release_valid(mc_rv), .release_reject(mc_rj)
    );

    reg         pt_a=0, pt_r=0; reg [31:0] pt_rr=0; reg [7:0] pt_rg=0;
    wire        pt_av, pt_af, pt_rv, pt_rj; wire [31:0] pt_ar; wire [7:0] pt_ag;
    mmu_page_table_allocator u_mpt_c (
        .clk(clk), .rst_n(rst_n), .alloc_req(pt_a), .alloc_valid(pt_av), .alloc_fail(pt_af),
        .alloc_root(pt_ar), .alloc_generation(pt_ag),
        .release_req(pt_r), .release_root(pt_rr), .release_generation(pt_rg),
        .release_valid(pt_rv), .release_reject(pt_rj)
    );

    reg         pf_a=0, pf_r=0; reg [31:0] pf_rp=0; reg [7:0] pf_rg=0;
    wire        pf_av, pf_af, pf_rv, pf_rj; wire [31:0] pf_ap; wire [7:0] pf_ag;
    mmu_page_frame_allocator u_mpf_c (
        .clk(clk), .rst_n(rst_n), .alloc_req(pf_a), .alloc_valid(pf_av), .alloc_fail(pf_af),
        .alloc_page(pf_ap), .alloc_generation(pf_ag),
        .release_req(pf_r), .release_page(pf_rp), .release_generation(pf_rg),
        .release_valid(pf_rv), .release_reject(pf_rj)
    );

    task automatic p_wr(input [7:0] a, input [31:0] d);
        @(negedge clk); p_pa = a; p_pw = d; p_pwr = 1; p_psel = 1; p_pen = 0;
        @(posedge clk); @(negedge clk); p_pen = 1;
        @(posedge clk); @(negedge clk); p_psel = 0; p_pen = 0; p_pwr = 0;
    endtask

    initial begin
        int i;
        reg [31:0] pats [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        rst_n = 0; dbg_trst = 0; repeat (3) @(posedge clk);
        @(negedge clk); rst_n = 1; dbg_trst = 1;

        // 1) soc_debug_subsystem scan_mode=0/1 + efuse_jtag_lock=0/1 + AXI toggle
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            dbg_scan = i[0]; dbg_lock = i[1]; dbg_trst = i[0]; dbg_tck = ~dbg_tck;
            dbg_bid = pats[i][3:0]; dbg_rid = ~pats[i][3:0]; dbg_bresp = i[1:0]; dbg_rresp = ~i[1:0];
            dbg_rdata = pats[i]; dbg_bv = i[0]; dbg_rv = i[0]; dbg_rl = i[0]; dbg_awr = i[0]; dbg_wr = i[0]; dbg_arr = i[0];
            @(posedge clk);
        end

        // 2) apb_pmu: power down both cores with wake_en_r=0 and wake_irq=1 (covers 192/209/235/236!)
        p_wr(8'h0C, 32'h0); // wake_en_r = 0
        p_wr(8'h00, 32'h3); // sleep_req = 3
        p_w0 = 1'b1; p_w1 = 1'b1;
        repeat (4) @(posedge clk);
        p_qa0 = 1'b0; p_qa1 = 1'b0;
        repeat (8) @(posedge clk);
        p_pa0 = 1'b0; p_pa1 = 1'b0;
        repeat (4) @(posedge clk); // c0_off=1, c1_off=1, wake_en_r=0, wake_irq=1!
        p_w0 = 1'b0; p_w1 = 1'b0; p_pa0 = 1'b1; p_pa1 = 1'b1; p_qa0 = 1'b1; p_qa1 = 1'b1;

        // 3..5) MMU allocators: release unknown slot (-1), release freed slot (used==0), wrong gen, valid alloc+release same cycle
        @(negedge clk);
        mc_r = 1; mc_rr = 32'hDEAD_0000; mc_ra = 8'hFF; mc_rg = 8'h00; // release_slot < 0
        pt_r = 1; pt_rr = 32'hDEAD_0000; pt_rg = 8'h00;
        pf_r = 1; pf_rp = 32'hDEAD_0000; pf_rg = 8'h00;
        @(posedge clk);
        @(negedge clk);
        mc_rr = 32'h0010_0000; mc_ra = 8'd1; mc_rg = 8'h01; // valid slot 0 but used==0
        pt_rr = 32'h0010_0000; pt_rg = 8'h01;
        pf_rp = 32'h0000_6000; pf_rg = 8'h01;
        @(posedge clk);
        @(negedge clk); mc_r = 0; pt_r = 0; pf_r = 0; mc_a = 1; pt_a = 1; pf_a = 1;
        @(posedge clk); #1;
        @(negedge clk);
        mc_rr = mc_ar; mc_ra = mc_aa; mc_rg = mc_ag ^ 8'hFF; mc_r = 1; mc_a = 0; // wrong gen
        pt_rr = pt_ar; pt_rg = pt_ag ^ 8'hFF; pt_r = 1; pt_a = 0;
        pf_rp = pf_ap; pf_rg = pf_ag ^ 8'hFF; pf_r = 1; pf_a = 0;
        @(posedge clk);
        @(negedge clk);
        mc_rg = mc_ag; mc_a = 1; // valid release + alloc same slot
        pt_rg = pt_ag; pt_a = 1;
        pf_rg = pf_ag; pf_a = 1;
        @(posedge clk);
        @(negedge clk); mc_a = 0; mc_r = 0; pt_a = 0; pt_r = 0; pf_a = 0; pf_r = 0;

        $display("REGRESSION_TEST_SUCCESS tb_wave_o_cond_cov");
        $finish;
    end
endmodule
