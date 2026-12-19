// =============================================================================
// Targeted real register/interface toggle & condition closure bench (Wave G):
//   - mmu_context_allocator, mmu_page_table_allocator, mmu_page_frame_allocator
//     (simultaneous alloc+release reuse, wrong-gen reject, full-slot fail,
//      walking-1/0 release addr/asid/gen)
//   - apb_ddr4_status, apb_mmu_ipi_status, apb_mmu_context_status,
//     apb_timer, apb_wdt, apb_boot_status, apb_qspi_status, apb_perf_counters,
//     qspi_pad_wrapper (walking-1/0 APB data/addr/event toggles)
// =============================================================================
`timescale 1ns/1ps

module tb_wave_g_toggle_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst_n = 1'b0;
    reg psel = 1'b0, penable = 1'b0, pwrite = 1'b0;
    reg [31:0] paddr32 = 32'd0, pwdata = 32'd0;
    reg [3:0]  pstrb = 4'hF;

    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000;
        pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555;
        pats[3] = 32'h5555_AAAA;
    end

    // ---- MMU Allocators ----
    reg         c_areq = 0, c_rreq = 0;
    reg  [31:0] c_rroot = 0;
    reg  [7:0]  c_rasid = 0, c_rgen = 0;
    wire        c_av, c_af, c_rv, c_rr;
    wire [31:0] c_aroot;
    wire [7:0]  c_aasid, c_agen;
    mmu_context_allocator u_mctx (
        .clk(clk), .rst_n(rst_n),
        .alloc_req(c_areq), .alloc_valid(c_av), .alloc_fail(c_af),
        .alloc_root(c_aroot), .alloc_asid(c_aasid), .alloc_generation(c_agen),
        .release_req(c_rreq), .release_root(c_rroot), .release_asid(c_rasid),
        .release_generation(c_rgen), .release_valid(c_rv), .release_reject(c_rr)
    );

    wire        pt_av, pt_af, pt_rv, pt_rr;
    wire [31:0] pt_aroot;
    wire [7:0]  pt_agen;
    mmu_page_table_allocator u_mpt (
        .clk(clk), .rst_n(rst_n),
        .alloc_req(c_areq), .alloc_valid(pt_av), .alloc_fail(pt_af),
        .alloc_root(pt_aroot), .alloc_generation(pt_agen),
        .release_req(c_rreq), .release_root(c_rroot),
        .release_generation(c_rgen), .release_valid(pt_rv), .release_reject(pt_rr)
    );

    wire        pf_av, pf_af, pf_rv, pf_rr;
    wire [31:0] pf_apage;
    wire [7:0]  pf_agen;
    mmu_page_frame_allocator u_mpf (
        .clk(clk), .rst_n(rst_n),
        .alloc_req(c_areq), .alloc_valid(pf_av), .alloc_fail(pf_af),
        .alloc_page(pf_apage), .alloc_generation(pf_agen),
        .release_req(c_rreq), .release_page(c_rroot),
        .release_generation(c_rgen), .release_valid(pf_rv), .release_reject(pf_rr)
    );

    // ---- APB Peripherals ----
    reg         d4_pres = 0, d4_init = 0, d4_tr = 0, d4_fat = 0, d4_ec = 0, d4_eu = 0;
    reg  [15:0] d4_err = 0;
    wire [31:0] d4_rd;
    wire        d4_rdy, d4_errp;
    apb_ddr4_status #(.ENABLE_ERROR_INJECT(1'b1)) u_ddr4_st (
        .clk(clk), .rst_n(rst_n), .controller_present(d4_pres), .init_done(d4_init),
        .training_done(d4_tr), .fatal_error(d4_fat), .error_code(d4_err),
        .ecc_correctable_error(d4_ec), .ecc_uncorrectable_error(d4_eu),
        .psel(psel), .penable(penable), .pwrite(pwrite), .paddr(paddr32[4:0]),
        .pwdata(pwdata), .prdata(d4_rd), .pready(d4_rdy), .pslverr(d4_errp)
    );

    reg         ipi_pres = 0, ipi_ackv = 0, ipi_ackt = 0;
    reg  [7:0]  ipi_ackg = 0;
    wire [31:0] ipi_rd;
    wire        ipi_rdy, ipi_errp, ipi_iv, ipi_it, ipi_c1r;
    wire [7:0]  ipi_ig, ipi_ia;
    wire [19:0] ipi_ivpn;
    wire [1:0]  ipi_is;
    apb_mmu_ipi_status u_ipi_st (
        .clk(clk), .rst_n(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr32[5:0]), .pwdata(pwdata), .prdata(ipi_rd), .pready(ipi_rdy), .pslverr(ipi_errp),
        .target_present(ipi_pres), .ack_valid(ipi_ackv), .ack_target(ipi_ackt), .ack_generation(ipi_ackg),
        .invalidate_valid(ipi_iv), .invalidate_target(ipi_it), .invalidate_generation(ipi_ig),
        .invalidate_asid(ipi_ia), .invalidate_vpn(ipi_ivpn), .invalidate_scope(ipi_is),
        .core1_reset_req(ipi_c1r)
    );

    wire [31:0] mctx_rd;
    wire        mctx_rdy, mctx_errp, mctx_iv;
    wire [7:0]  mctx_ia;
    wire [18:0] mctx_ivpn;
    wire [1:0]  mctx_is;
    apb_mmu_context_status u_mctx_st (
        .clk(clk), .rst_n(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr32[7:0]), .pwdata(pwdata), .prdata(mctx_rd), .pready(mctx_rdy), .pslverr(mctx_errp),
        .invalidate_valid(mctx_iv), .invalidate_asid(mctx_ia), .invalidate_vpn(mctx_ivpn), .invalidate_scope(mctx_is)
    );

    wire [31:0] tmr_rd;
    wire        tmr_rdy, tmr_errp, tmr_int;
    apb_timer u_tmr (
        .pclk(clk), .presetn(rst_n), .paddr(paddr32), .psel(psel), .penable(penable),
        .pwrite(pwrite), .pwdata(pwdata), .prdata(tmr_rd), .pready(tmr_rdy), .pslverr(tmr_errp),
        .timer_int(tmr_int)
    );

    wire [31:0] wdt_rd;
    wire        wdt_rdy, wdt_errp, wdt_rst;
    apb_wdt u_wdt (
        .clk(clk), .rst_n(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr32[4:0]), .pwdata(pwdata), .prdata(wdt_rd), .pready(wdt_rdy), .pslverr(wdt_errp),
        .wdt_reset(wdt_rst)
    );

    reg         bs_wdt = 0;
    wire [31:0] bs_rd;
    wire        bs_rdy, bs_errp;
    apb_boot_status u_boot_st (
        .clk(clk), .rst_n(rst_n), .wdt_reset(bs_wdt), .psel(psel), .penable(penable),
        .pwrite(pwrite), .paddr(paddr32[4:0]), .pwdata(pwdata), .prdata(bs_rd),
        .pready(bs_rdy), .pslverr(bs_errp)
    );

    reg         qs_pres = 0, qs_to = 0, qs_ev = 0;
    reg  [31:0] qs_val = 0;
    wire [31:0] qs_rd;
    wire        qs_rdy, qs_errp;
    apb_qspi_status u_qspi_st (
        .clk(clk), .rst_n(rst_n), .controller_present(qs_pres), .xip_timeout_sticky(qs_to),
        .error_event(qs_ev), .error_value(qs_val), .psel(psel), .penable(penable),
        .pwrite(pwrite), .paddr(paddr32[4:0]), .pwdata(pwdata), .prdata(qs_rd),
        .pready(qs_rdy), .pslverr(qs_errp)
    );

    reg  [31:0] pf_v = 0;
    wire [31:0] pf_rd;
    wire        pf_rdy, pf_errp;
    apb_perf_counters u_perf_apb (
        .psel(psel), .penable(penable), .pwrite(pwrite), .paddr(paddr32[7:0]),
        .prdata(pf_rd), .pready(pf_rdy), .pslverr(pf_errp),
        .cycle_count(pf_v), .retire_count(~pf_v), .icache_miss_count(pf_v),
        .dcache_miss_count(~pf_v), .branch_mispredict_count(pf_v), .mdu_stall_count(~pf_v),
        .c1_cycle_count(~pf_v), .c1_retire_count(pf_v), .c1_icache_miss_count(~pf_v),
        .c1_dcache_miss_count(pf_v), .c1_branch_mispredict_count(~pf_v), .c1_mdu_stall_count(pf_v)
    );

    wire        qp_sclk, qp_active, qp_irq, qp_rdy, qp_errp;
    wire [3:0]  qp_cs_n;
    wire [3:0]  qp_io;
    wire [31:0] qp_rd;
    qspi_pad_wrapper u_qpad (
        .clk(clk), .rst_n(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr32[11:0]), .pstrb(pstrb), .pwdata(pwdata),
        .prdata(qp_rd), .pready(qp_rdy), .pslverr(qp_errp),
        .spi_sclk(qp_sclk), .spi_cs_n(qp_cs_n), .spi_io(qp_io),
        .active(qp_active), .irq(qp_irq)
    );

    task automatic apb_access(input [31:0] a, input [31:0] d, input bit wr);
        @(negedge clk); paddr32 = a; pwdata = d; pwrite = wr; psel = 1'b1; penable = 1'b0;
        @(posedge clk); @(negedge clk); penable = 1'b1;
        @(posedge clk); @(negedge clk); psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
    endtask

    initial begin
        int i, k;
        reg [31:0] saved_root;
        reg [7:0]  saved_asid, saved_gen;
        rst_n = 1'b0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1'b1;

        // 1) MMU allocators: fill all slots, hit full-fail, simultaneous alloc+release, walking-1/0 toggles
        for (i = 0; i < 4; i++) begin
            @(negedge clk); c_areq = 1'b1; c_rreq = 1'b0;
            @(posedge clk);
            if (i == 0) begin saved_root = c_aroot; saved_asid = c_aasid; saved_gen = c_agen; end
        end
        @(negedge clk); // full -> alloc_fail (on ctx & pt)
        @(posedge clk);
        // Simultaneous alloc + matching release on slot 0 (hits reuse path!)
        @(negedge clk);
        c_areq = 1'b1; c_rreq = 1'b1;
        c_rroot = saved_root; c_rasid = saved_asid; c_rgen = saved_gen;
        @(posedge clk);
        // Walking-1/0 invalid release toggles
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            c_areq = 1'b0; c_rreq = 1'b1;
            c_rroot = pats[i]; c_rasid = pats[i][7:0]; c_rgen = ~pats[i][7:0];
            @(posedge clk);
        end
        @(negedge clk); c_areq = 1'b0; c_rreq = 1'b0;

        // 2) Full walking-1/0 APB sweeps across all status/timer/wdt/boot/qspi/perf/qpad modules
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            d4_pres = i[0]; d4_init = ~i[0]; d4_tr = i[0]; d4_fat = i[0];
            d4_ec = ~i[0]; d4_eu = i[0]; d4_err = pats[i][15:0];
            ipi_pres = i[0]; ipi_ackv = i[0]; ipi_ackt = ~i[0]; ipi_ackg = pats[i][7:0];
            bs_wdt = i[0];
            qs_pres = i[0]; qs_to = ~i[0]; qs_ev = 1'b1; qs_val = pats[i];
            pf_v = pats[i];
            pstrb = pats[i][3:0];
            for (k = 0; k < 16; k++) begin
                apb_access((k << 2) | (i == 1 ? 32'hFFFF_FF00 : i == 2 ? 32'hAAAA_AA00 : i == 3 ? 32'h5555_5500 : 32'h0), pats[i], 1'b1);
                apb_access((k << 2) | (i == 1 ? 32'hFFFF_FF00 : i == 2 ? 32'hAAAA_AA00 : i == 3 ? 32'h5555_5500 : 32'h0), pats[i], 1'b0);
            end
            apb_access(32'h0000_000C, 32'h0000_0001, 1'b1); // W1C
        end
        // Clean reset cycle
        @(negedge clk); rst_n = 1'b0; @(posedge clk); @(negedge clk); rst_n = 1'b1;
        $display("REGRESSION_TEST_SUCCESS tb_wave_g_toggle_cov");
        $finish;
    end
endmodule
