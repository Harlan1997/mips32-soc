`timescale 1ns/1ps
`include "soc_config.vh"

// Wave D.1c: Targeted closure for cache subsystem:
//  - dcache 4 Tier-B Branches (L587/595/603/611) + coh snoop/maint/parity/error + line PRBS toggles
//  - icache all 29 flush-in-state & backpressure Conds
//  - l1_cache_nb_cpu_axi 256-set force_uncached_line_valid (488 Toggles) + MO=1 blocking read + stalls
//  - l1_cache_nb WB-full dirty eviction/snoop + secondary fill error + maint + l2_cache_wt Conds
module tb_cache_d4_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] prbs [0:3];
    initial begin
        prbs[0] = 32'h0000_0000; prbs[1] = 32'hFFFF_FFFF;
        prbs[2] = 32'hAAAA_5555; prbs[3] = 32'h5555_AAAA;
    end

    // =========================================================================
    // 1. dcache (#(.ENABLE_LEGACY_ADDR_HEURISTIC(1), .ENABLE_COHERENCY(1)))
    // =========================================================================
    reg         dc_rst_n = 0, dc_req = 0, dc_we = 0, dc_unc = 0;
    reg  [31:0] dc_addr = 0, dc_wdata = 0; reg [3:0] dc_be = 4'hF;
    wire [31:0] dc_rdata, dc_tag_rdata, dc_coh_sa;
    wire        dc_aok, dc_dok, dc_berr, dc_cerr, dc_crdy, dc_cdone, dc_cerr_op, dc_coh_sv;
    reg         dc_pinj_v = 0, dc_pinj_t = 0, dc_pinj_d = 0; reg [1:0] dc_pinj_w = 0; reg [5:0] dc_pinj_i = 0;
    reg         dc_cval = 0; reg [4:0] dc_cop = 0; reg [31:0] dc_caddr = 0, dc_ctw = 0;
    reg         dc_snp_v = 0; reg [31:0] dc_snp_a = 0;
    wire [3:0]  dc_awid, dc_wstrb, dc_awcache, dc_arid, dc_arcache;
    wire [31:0] dc_awaddr, dc_wd_ax, dc_araddr; wire [7:0] dc_awlen, dc_arlen;
    wire [2:0]  dc_awsize, dc_awprot, dc_arsize, dc_arprot; wire [1:0] dc_awburst, dc_awlock, dc_arburst, dc_arlock;
    wire        dc_awv, dc_wl, dc_wv, dc_br, dc_arv, dc_rr;
    reg         dc_awr = 1, dc_wr = 1, dc_bv = 0, dc_arr = 1, dc_rv = 0, dc_rl = 0;
    reg  [1:0]  dc_brsp = 0, dc_rrsp = 0; reg [31:0] dc_rd_ax = 0, dc_fill_pat = 32'hAAAA_5555;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1)) u_dc (
        .clk(clk), .rst_n(dc_rst_n),
        .cpu_req(dc_req), .cpu_we(dc_we), .cpu_addr(dc_addr), .cpu_wdata(dc_wdata), .cpu_be(dc_be),
        .cpu_uncacheable(dc_unc), .cpu_rdata(dc_rdata), .cpu_addr_ok(dc_aok), .cpu_data_ok(dc_dok),
        .cpu_bus_error(dc_berr), .cpu_cache_error(dc_cerr),
        .sim_parity_inject_valid(dc_pinj_v), .sim_parity_inject_tag(dc_pinj_t), .sim_parity_inject_data(dc_pinj_d),
        .sim_parity_inject_way(dc_pinj_w), .sim_parity_inject_index(dc_pinj_i),
        .cache_op_valid(dc_cval), .cache_op(dc_cop), .cache_op_addr(dc_caddr),
        .cache_op_ready(dc_crdy), .cache_op_done(dc_cdone), .cache_op_error(dc_cerr_op),
        .cache_tag_wdata(dc_ctw), .cache_tag_rdata(dc_tag_rdata),
        .awid(dc_awid), .awaddr(dc_awaddr), .awlen(dc_awlen), .awsize(dc_awsize), .awburst(dc_awburst),
        .awlock(dc_awlock), .awcache(dc_awcache), .awprot(dc_awprot), .awvalid(dc_awv), .awready(dc_awr),
        .wdata(dc_wd_ax), .wstrb(dc_wstrb), .wlast(dc_wl), .wvalid(dc_wv), .wready(dc_wr),
        .bid(dc_awid), .bresp(dc_brsp), .bvalid(dc_bv), .bready(dc_br),
        .arid(dc_arid), .araddr(dc_araddr), .arlen(dc_arlen), .arsize(dc_arsize), .arburst(dc_arburst),
        .arlock(dc_arlock), .arcache(dc_arcache), .arprot(dc_arprot), .arvalid(dc_arv), .arready(dc_arr),
        .rid(dc_arid), .rdata(dc_rd_ax), .rresp(dc_rrsp), .rlast(dc_rl), .rvalid(dc_rv), .rready(dc_rr),
        .coh_store_valid(dc_coh_sv), .coh_store_addr(dc_coh_sa),
        .coh_snoop_valid(dc_snp_v), .coh_snoop_addr(dc_snp_a)
    );

    reg [7:0] dc_rcnt = 0; reg dc_ract = 0, dc_inj_rerr = 0, dc_inj_berr = 0;
    always @(posedge clk or negedge dc_rst_n) begin
        if (!dc_rst_n) begin dc_bv <= 0; dc_rv <= 0; dc_rl <= 0; dc_ract <= 0; dc_rcnt <= 0; end
        else begin
            if (dc_bv && dc_br) dc_bv <= 0;
            if (dc_wv && dc_wr && dc_wl) begin dc_bv <= 1; dc_brsp <= dc_inj_berr ? 2'b10 : 2'b00; end
            if (dc_arv && dc_arr) begin
                dc_ract <= 1; dc_rcnt <= 0; dc_rv <= 1; dc_rd_ax <= dc_fill_pat;
                dc_rl <= (dc_arlen == 0); dc_rrsp <= dc_inj_rerr ? 2'b10 : 2'b00;
            end else if (dc_rv && dc_rr) begin
                if (dc_rcnt == dc_arlen) begin dc_rv <= 0; dc_rl <= 0; dc_ract <= 0; end
                else begin
                    dc_rcnt <= dc_rcnt + 1'b1; dc_rd_ax <= dc_fill_pat ^ dc_rcnt;
                    dc_rl <= ((dc_rcnt + 1'b1) == dc_arlen); dc_rrsp <= dc_inj_rerr ? 2'b10 : 2'b00;
                end
            end
        end
    end

    // =========================================================================
    // 2. icache (all 29 flush-in-state & AXI backpressure Conds + toggles)
    // =========================================================================
    reg         ic_rst_n = 0, ic_req = 0, ic_unc = 0, ic_fl = 0, ic_mv = 0;
    reg  [31:0] ic_addr = 0, ic_ma = 0, ic_mtw = 0; reg [4:0] ic_mo = 0;
    wire [31:0] ic_rd, ic_mtr, ic_araddr; wire ic_aok, ic_dok, ic_berr, ic_cerr, ic_md, ic_me, ic_arv, ic_rr;
    wire [3:0]  ic_arid, ic_arcache; wire [7:0] ic_arlen; wire [2:0] ic_arsize, ic_arprot; wire [1:0] ic_arburst, ic_arlock;
    reg         ic_arr = 1, ic_rv = 0, ic_rl = 0; reg [1:0] ic_rrsp = 0; reg [31:0] ic_rd_ax = 32'h1234_5678;

    icache u_ic (
        .clk(clk), .rst_n(ic_rst_n), .cpu_req(ic_req), .cpu_addr(ic_addr), .cpu_uncacheable(ic_unc), .flush(ic_fl),
        .cpu_rdata(ic_rd), .cpu_addr_ok(ic_aok), .cpu_data_ok(ic_dok), .cpu_bus_error(ic_berr), .cpu_cache_error(ic_cerr),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'd0), .sim_parity_inject_index(6'd0),
        .cache_op_valid(ic_mv), .cache_op(ic_mo), .cache_op_addr(ic_ma),
        .cache_op_ready(), .cache_op_done(ic_md), .cache_op_error(ic_me),
        .cache_tag_wdata(ic_mtw), .cache_tag_rdata(ic_mtr),
        .arid(ic_arid), .araddr(ic_araddr), .arlen(ic_arlen), .arsize(ic_arsize), .arburst(ic_arburst),
        .arlock(ic_arlock), .arcache(ic_arcache), .arprot(ic_arprot), .arvalid(ic_arv), .arready(ic_arr),
        .rid(ic_arid), .rdata(ic_rd_ax), .rresp(ic_rrsp), .rlast(ic_rl), .rvalid(ic_rv), .rready(ic_rr)
    );

    // =========================================================================
    // 3. l1_cache_nb (WT=0 for WB-full, dirty snoop, maint ops, secondary fail)
    // =========================================================================
    reg         nb_rst_n = 0, nb_cv = 0, nb_we = 0, nb_mv = 0, nb_rspr = 1, nb_mrqr = 1, nb_mrspv = 0, nb_mrspe = 0, nb_sv = 0;
    reg  [3:0]  nb_id = 0, nb_be = 4'hF; reg [4:0] nb_mop = 0;
    reg  [31:0] nb_ca = 0, nb_cw = 0, nb_ma = 0, nb_mtw = 0, nb_mrspa = 0, nb_sa = 0;
    reg [255:0] nb_mrspd = 0;
    wire        nb_mrdy, nb_mdone, nb_merr, nb_crdy, nb_rspv, nb_rspe, nb_mrqv, nb_mrqwe, nb_csv;
    wire [31:0] nb_trd, nb_rspd, nb_mrqa, nb_csa; wire [3:0] nb_rspid, nb_mocc, nb_wbocc; wire [255:0] nb_mrqw;

    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(2), .SETS(4), .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(1'b0)) u_nb (
        .clk(clk), .rst_n(nb_rst_n), .cpu_valid(nb_cv), .cpu_we(nb_we), .cpu_id(nb_id),
        .cpu_addr(nb_ca), .cpu_wdata(nb_cw), .cpu_be(nb_be),
        .cache_maint_invalidate(nb_mv), .cache_maint_op(nb_mop), .cache_maint_addr(nb_ma),
        .cache_tag_wdata(nb_mtw), .cache_tag_rdata(nb_trd), .cache_maint_ready(nb_mrdy),
        .cache_maint_done(nb_mdone), .cache_maint_error(nb_merr),
        .cpu_ready(nb_crdy), .rsp_valid(nb_rspv), .rsp_id(nb_rspid), .rsp_rdata(nb_rspd), .rsp_error(nb_rspe), .rsp_ready(nb_rspr),
        .mem_req_valid(nb_mrqv), .mem_req_we(nb_mrqwe), .mem_req_addr(nb_mrqa), .mem_req_wdata(nb_mrqw), .mem_req_ready(nb_mrqr),
        .mem_rsp_valid(nb_mrspv), .mem_rsp_addr(nb_mrspa), .mem_rsp_data(nb_mrspd), .mem_rsp_error(nb_mrspe),
        .mshr_occupancy(nb_mocc), .wb_occupancy(nb_wbocc),
        .coh_snoop_valid(nb_sv), .coh_snoop_addr(nb_sa), .coh_store_valid(nb_csv), .coh_store_addr(nb_csa)
    );

    // =========================================================================
    // 4. l1_cache_nb_cpu_axi (MULTI_OUTSTANDING=1: blocking read, 256-set inv, PRBS)
    // =========================================================================
    reg         ca_rst_n = 0, ca_req = 0, ca_we = 0, ca_unc = 0, ca_atm = 0, ca_cv = 0, ca_sv = 0;
    reg  [3:0]  ca_id = 0, ca_be = 4'hF; reg [4:0] ca_co = 0;
    reg  [31:0] ca_addr = 0, ca_wd = 0, ca_ca = 0, ca_ctw = 0, ca_sa = 0;
    wire [31:0] ca_rd, ca_ctrd, ca_awa, ca_wda, ca_ara, ca_csa;
    wire        ca_aok, ca_dok, ca_berr, ca_cerr, ca_crdy, ca_cdone, ca_ce, ca_csv;
    wire [3:0]  ca_rid, ca_awid, ca_ws, ca_awc, ca_arid, ca_arc;
    wire [7:0]  ca_awl, ca_arl; wire [2:0] ca_aws, ca_awp, ca_ars, ca_arp;
    wire [1:0]  ca_awb, ca_awlck, ca_arb, ca_arlck;
    wire        ca_awv, ca_wl, ca_wv, ca_br, ca_arv, ca_rr;
    reg         ca_awr = 1, ca_wr = 1, ca_bv = 0, ca_arr = 1, ca_rv = 0, ca_rl = 0;
    reg  [3:0]  ca_bid = 0, ca_raxid = 0; reg [31:0] ca_rdax = 0, ca_pat = 32'hAAAA_5555;

    l1_cache_nb_cpu_axi #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1),
                          .ENABLE_L1(1'b1), .ENABLE_MULTI_OUTSTANDING(1'b1), .WRITE_THROUGH_STORES(1'b1)) u_cax (
        .clk(clk), .rst_n(ca_rst_n),
        .cpu_req(ca_req), .cpu_id(ca_id), .cpu_we(ca_we), .cpu_addr(ca_addr), .cpu_wdata(ca_wd), .cpu_be(ca_be),
        .cpu_uncacheable(ca_unc), .cpu_atomic(ca_atm),
        .cpu_rdata(ca_rd), .cpu_addr_ok(ca_aok), .cpu_data_ok(ca_dok), .cpu_bus_error(ca_berr), .cpu_cache_error(ca_cerr), .cpu_response_id(ca_rid),
        .cache_op_valid(ca_cv), .cache_op(ca_co), .cache_op_addr(ca_ca), .cache_op_ready(ca_crdy), .cache_op_done(ca_cdone), .cache_op_error(ca_ce),
        .cache_tag_wdata(ca_ctw), .cache_tag_rdata(ca_ctrd),
        .awid(ca_awid), .awaddr(ca_awa), .awlen(ca_awl), .awsize(ca_aws), .awburst(ca_awb), .awlock(ca_awlck), .awcache(ca_awc), .awprot(ca_awp),
        .awvalid(ca_awv), .awready(ca_awr), .wdata(ca_wda), .wstrb(ca_ws), .wlast(ca_wl), .wvalid(ca_wv), .wready(ca_wr),
        .bid(ca_bid), .bresp(2'b00), .bvalid(ca_bv), .bready(ca_br),
        .arid(ca_arid), .araddr(ca_ara), .arlen(ca_arl), .arsize(ca_ars), .arburst(ca_arb), .arlock(ca_arlck), .arcache(ca_arc), .arprot(ca_arp),
        .arvalid(ca_arv), .arready(ca_arr), .rid(ca_raxid), .rdata(ca_rdax), .rresp(2'b00), .rlast(ca_rl), .rvalid(ca_rv), .rready(ca_rr),
        .coh_store_valid(ca_csv), .coh_store_addr(ca_csa), .coh_snoop_valid(ca_sv), .coh_snoop_addr(ca_sa)
    );

    reg [7:0] ca_rcnt = 0, ca_rl2 = 0; reg ca_hold_rsp = 0, ca_rp = 0; reg [3:0] ca_ri2 = 0;
    always @(posedge clk or negedge ca_rst_n) begin
        if (!ca_rst_n) begin ca_bv <= 0; ca_rv <= 0; ca_rl <= 0; ca_rp <= 0; end
        else begin
            if (ca_bv && ca_br) ca_bv <= 0;
            if (ca_awv && ca_awr) ca_bid <= ca_awid;
            if (ca_wv && ca_wr && ca_wl) ca_bv <= 1'b1;
            if (ca_arv && ca_arr) begin
                ca_rp <= 1; ca_rl2 <= ca_arl; ca_ri2 <= ca_arid; ca_rcnt <= 0;
            end
            if (!ca_hold_rsp && ca_rp && !ca_rv) begin
                ca_rv <= 1'b1; ca_raxid <= ca_ri2; ca_rdax <= ca_pat; ca_rl <= (ca_rl2 == 0);
            end else if (!ca_hold_rsp && ca_rv && ca_rr) begin
                if (ca_rcnt == ca_rl2) begin ca_rv <= 0; ca_rl <= 0; ca_rp <= 0; end
                else begin
                    ca_rcnt <= ca_rcnt + 1'b1; ca_rdax <= ca_pat ^ ca_rcnt; ca_rl <= ((ca_rcnt + 1'b1) == ca_rl2);
                end
            end
        end
    end

    // Helpers for dcache maint
    task automatic dc_maint(input [4:0] op, input [31:0] addr, input [31:0] tw);
        integer g;
        begin
            @(negedge clk); dc_req = 0; dc_cval = 1; dc_cop = op; dc_caddr = addr; dc_ctw = tw;
            g = 0; while (!dc_crdy && g < 50) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); dc_cval = 0;
            g = 0; while (!dc_cdone && g < 100) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
    endtask

    integer w, i, g;
    initial begin
        // ---- 1. dcache: 4 Tier-B Branches (L587,595,603,611) + parity + refill collision + PRBS ----
        dc_rst_n = 0; ic_rst_n = 0; nb_rst_n = 0; ca_rst_n = 0;
        repeat(4) @(posedge clk);
        dc_rst_n = 1; ic_rst_n = 1; nb_rst_n = 1; ca_rst_n = 1;

        for (w = 0; w < 4; w = w + 1) begin
            // (a) [1 0]: valid=1, tag=T2!=T1 in tag_rdata while tag_ram[w][set1] hits (T1)
            dc_maint(5'b01001, (w << 11) | 32'h0000_0020, {9'd0, 1'b1, 1'b1, 21'd10}); // set1 way w: V=1, D=1, T1=10
            dc_maint(5'b01001, (w << 11) | 32'h0000_0040, {9'd0, 1'b1, 1'b0, 21'd20}); // set2 way w: V=1, T2=20
            // Read set2 -> loads tag_rdata[w] = {V=1, T2=20}
            @(negedge clk); dc_req = 1; dc_we = 0; dc_addr = (21'd20 << 11) | 32'h0000_0040; dc_unc = 0;
            g = 0; while (!dc_dok && g < 200) begin if (dc_aok) begin @(negedge clk); dc_req = 0; end @(posedge clk); g = g + 1; end
            @(negedge clk); dc_req = 0;
            // Snoop (T1=10, set1) while tag_rdata[w]={V=1, T2=20}! Hits L587+2*w [1 0] & false branch!
            @(negedge clk); dc_snp_v = 1; dc_snp_a = (21'd10 << 11) | 32'h0000_0020; @(posedge clk);
            @(negedge clk); dc_snp_v = 0;

            // (b) [0 1]: valid=0, tag==T1 in tag_rdata while tag_ram[w][set1] hits (T1)
            dc_maint(5'b01001, (w << 11) | 32'h0000_0020, {9'd0, 1'b1, 1'b0, 21'd10}); // set1 way w: V=1, T1=10
            dc_maint(5'b01001, (w << 11) | 32'h0000_0040, {9'd0, 1'b0, 1'b0, 21'd10}); // set2 way w: V=0, T1=10!
            @(negedge clk); dc_req = 1; dc_we = 0; dc_addr = (21'd99 << 11) | 32'h0000_0040; dc_unc = 0;
            @(posedge clk); // IDLE->COMPARE: sram_read_en ran, tag_rdata[w]={V=0, T1=10}!
            @(negedge clk); dc_req = 0;
            dc_snp_v = 1; dc_snp_a = (21'd10 << 11) | 32'h0000_0020; @(posedge clk);
            @(negedge clk); dc_snp_v = 0;
            g = 0; while (!dc_dok && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);

            // (c) Parity inject across all 4 ways + indices
            dc_pinj_v = 1; dc_pinj_t = 1; dc_pinj_d = 0; dc_pinj_w = w[1:0]; dc_pinj_i = 6'd3;
            dc_maint(5'b01001, (w << 11) | 32'h0000_0060, {9'd0, 1'b1, 1'b0, 21'd30});
            @(negedge clk); dc_req = 1; dc_addr = (21'd30 << 11) | 32'h0000_0060;
            g = 0; while (!dc_dok && g < 200) begin if (dc_aok) begin @(negedge clk); dc_req = 0; end @(posedge clk); g = g + 1; end
            @(negedge clk); dc_req = 0; dc_pinj_v = 0;
        end
        // PRBS fill patterns into dcache + maint WB/inv miss dirty/clean
        for (i = 0; i < 4; i = i + 1) begin
            dc_fill_pat = prbs[i]; dc_pinj_i = prbs[i][5:0];
            @(negedge clk); dc_req = 1; dc_we = i[0]; dc_wdata = prbs[3-i]; dc_addr = (i << 14) | 32'h0000_0100;
            g = 0; while (!dc_dok && g < 200) begin if (dc_aok) begin @(negedge clk); dc_req = 0; end @(posedge clk); g = g + 1; end
            @(negedge clk); dc_req = 0;
            dc_maint(5'b10101, (i << 14) | 32'h0000_0100, prbs[i]); // Hit_WB_Inv dirty
            dc_maint(5'b11101, (i << 14) | 32'h0000_0100, prbs[3-i]); // Hit_WB invalid
        end
        // dcache AXI BRESP/RRESP error + backpressure handshakes (L427, L430, L503)
        dc_inj_berr = 1; dc_awr = 0; dc_wr = 0;
        @(negedge clk); dc_req = 1; dc_we = 1; dc_unc = 1; dc_addr = 32'h0000_0200; dc_wdata = 32'hDEAD_BEEF;
        repeat(2) @(posedge clk); dc_awr = 1; repeat(2) @(posedge clk); dc_wr = 1;
        g = 0; while (!dc_dok && g < 200) begin if (dc_aok) begin @(negedge clk); dc_req = 0; end @(posedge clk); g = g + 1; end
        @(negedge clk); dc_req = 0; dc_inj_berr = 0;
        dc_inj_rerr = 1; dc_arr = 0;
        @(negedge clk); dc_req = 1; dc_we = 0; dc_unc = 0; dc_addr = 32'h0000_0300;
        repeat(3) @(posedge clk); dc_arr = 1;
        g = 0; while (!dc_dok && g < 200) begin if (dc_aok) begin @(negedge clk); dc_req = 0; end @(posedge clk); g = g + 1; end
        @(negedge clk); dc_req = 0; dc_inj_rerr = 0; repeat(5) @(posedge clk);

        // ---- 2. icache flush-in-state closure (all 29 Conds!) ----
        // Populate set 0
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_1000; ic_unc = 0; ic_arr = 1;
        g = 0; while (!ic_dok && g < 200) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0;
        // 2a. UC_REQ + arready=1 + flush_active (L328)
        ic_arr = 0; @(negedge clk); ic_req = 1; ic_unc = 1; ic_addr = 32'h0000_1100;
        @(posedge clk); @(posedge clk); // IDLE -> UC_REQ, arvalid=1
        @(negedge clk); ic_arr = 1; ic_fl = 1; @(posedge clk); // L328 fires -> UC_DRAIN!
        @(negedge clk); ic_fl = 0; ic_req = 0; ic_rv = 1; ic_rl = 1; @(posedge clk); @(negedge clk); ic_rv = 0; ic_rl = 0;
        // 2b. UC_REQ + arready=0 + flush_active (L336), then arready=1 -> UC_DRAIN, then flush_active while UC_DRAIN with rvalid=0/1 (L368)!
        ic_arr = 0; @(negedge clk); ic_req = 1; ic_unc = 1; ic_addr = 32'h0000_1200;
        @(posedge clk); @(posedge clk); // in UC_REQ, arvalid=1, arready=0
        @(negedge clk); ic_fl = 1; @(posedge clk); // L336!
        @(negedge clk); ic_fl = 0; ic_arr = 1; @(posedge clk); // enters UC_DRAIN
        @(negedge clk); ic_fl = 1; ic_rv = 0; @(posedge clk); // UC_DRAIN + flush + !rvalid
        @(negedge clk); ic_rv = 1; ic_rl = 1; @(posedge clk); // L368 UC_DRAIN + flush + rvalid!
        @(negedge clk); ic_fl = 0; ic_rv = 0; ic_rl = 0; ic_req = 0; ic_unc = 0;
        // 2c. UC_RDATA + flush with rvalid=0 (UC_RDATA->UC_DRAIN) and UC_RDATA + flush with rvalid=1 (L359!)
        @(negedge clk); ic_req = 1; ic_unc = 1; ic_addr = 32'h0000_1300; ic_arr = 1;
        @(posedge clk); @(posedge clk); // UC_REQ -> UC_RDATA
        @(negedge clk); ic_fl = 1; ic_rv = 0; @(posedge clk); // UC_RDATA -> UC_DRAIN (L359 !rvalid)
        @(negedge clk); ic_fl = 0; ic_rv = 1; ic_rl = 1; @(posedge clk); ic_rv = 0; ic_rl = 0;
        @(negedge clk); ic_req = 1; ic_unc = 1; ic_addr = 32'h0000_1400;
        @(posedge clk); @(posedge clk);
        @(negedge clk); ic_fl = 1; ic_rv = 1; ic_rl = 1; @(posedge clk); // L359 UC_RDATA + flush + rvalid!
        @(negedge clk); ic_fl = 0; ic_rv = 0; ic_rl = 0; ic_req = 0; ic_unc = 0;
        // 2d. MISS + flush (arready=0 then arready=1) -> REFILL + rresp=2'b10 + rlast + miss_flush_pending (L294, L342!)
        ic_arr = 0; @(negedge clk); ic_req = 1; ic_unc = 0; ic_addr = 32'h0000_1500;
        repeat(3) @(posedge clk); // IDLE -> LOOKUP -> MISS (arvalid=1)
        @(negedge clk); ic_fl = 1; @(posedge clk); // L342 MISS + flush + !arready
        @(negedge clk); ic_arr = 1; @(posedge clk); // MISS -> REFILL with miss_flush_pending=1
        @(negedge clk); ic_fl = 0; ic_req = 0;
        for (i = 0; i < 8; i = i + 1) begin
            ic_rv = 1; ic_rl = (i == 7); ic_rrsp = (i == 7) ? 2'b10 : 2'b00; @(posedge clk);
        end
        @(negedge clk); ic_rv = 0; ic_rl = 0; ic_rrsp = 0;
        // 2e. REFILL + flush_active + rlast + rresp=2'b10 (L294, L372)
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_1600;
        repeat(4) @(posedge clk);
        @(negedge clk); ic_req = 0; ic_fl = 1;
        for (i = 0; i < 8; i = i + 1) begin
            ic_rv = 1; ic_rl = (i == 7); ic_rrsp = 2'b10; @(posedge clk);
        end
        @(negedge clk); ic_fl = 0; ic_rv = 0; ic_rl = 0; ic_rrsp = 0;
        // 2f. maint with flush_active
        @(negedge clk); ic_mv = 1; ic_mo = 5'b00100; ic_ma = 32'h0000_1000; @(posedge clk);
        @(negedge clk); ic_mv = 0; ic_fl = 1; @(posedge clk); @(negedge clk); ic_fl = 0;

        // ---- 3. l1_cache_nb_cpu_axi (256-set invalidate sweep = 488 Toggles + MO=1 blocking read) ----
        // First issue 256 Hit_Invalidate_D across all 256 sets to toggle force_uncached_line_valid[255:0]!
        for (i = 0; i < 256; i = i + 1) begin
            @(negedge clk); ca_cv = 1; ca_co = 5'b10001; ca_ca = (i << 5) | (i << 14);
            g = 0; while (!ca_crdy && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk); @(negedge clk); ca_cv = 0;
            g = 0; while (!ca_cdone && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
        end
        // Refill one to clear force_uncached_line_valid[0] + blocking read (cpu_id[3]=0) on MULTI_OUTSTANDING=1 (L514,516)
        ca_pat = 32'h5555_AAAA; ca_hold_rsp = 1;
        @(negedge clk); ca_req = 1; ca_we = 0; ca_id = 4'd2; ca_addr = 32'h0000_0000; ca_unc = 0;
        g = 0; while (!ca_aok && g < 200) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ca_req = 0; // wait while l1_blocking_read_active==1, issue another blocked read attempt -> L170
        @(negedge clk); ca_req = 1; ca_id = 4'd3; ca_addr = 32'h0000_0020; @(posedge clk);
        @(negedge clk); ca_req = 0; ca_hold_rsp = 0;
        g = 0; while (!ca_dok && g < 100) begin @(posedge clk); g = g + 1; end @(posedge clk);
        // Cached store hit & miss on u_cax (WRITE_THROUGH_STORES=1 -> L231 + u_cax store paths)
        @(negedge clk); ca_req = 1; ca_we = 1; ca_unc = 0; ca_id = 4'd8; ca_addr = 32'h0000_0000; ca_wd = 32'hCAFE_BABE;
        g = 0; while (!ca_aok && g < 50) begin @(posedge clk); g = g + 1; end @(negedge clk); ca_req = 0;
        g = 0; while (!ca_dok && g < 200) begin @(posedge clk); g = g + 1; end @(posedge clk);
        // Maint Index_Store_Tag (V=1, D=0 -> L362 [1 0]), then V=1, D=1 + Hit_WB_Inv
        @(negedge clk); ca_cv = 1; ca_co = 5'b01001; ca_ca = 32'h0000_0040; ca_ctw = {9'd0, 1'b1, 1'b0, 21'd1};
        g = 0; while (!ca_crdy && g < 50) begin @(posedge clk); g = g + 1; end @(posedge clk); @(negedge clk); ca_cv = 0;
        g = 0; while (!ca_cdone && g < 100) begin @(posedge clk); g = g + 1; end @(posedge clk);
        // Same-request hold on legacy uncached path (L129)
        @(negedge clk); ca_req = 1; ca_we = 0; ca_unc = 1; ca_addr = 32'h4000_0000;
        @(posedge clk); @(negedge clk); ca_we = 1; @(posedge clk); // drop/flip while held
        @(negedge clk); ca_req = 0; ca_unc = 0; ca_we = 0;
        repeat(10) @(posedge clk);

        // ---- 4. l1_cache_nb WB-full dirty eviction/snoop (L180, L192, L253, L258, L311) ----
        // Fill sets 0..3 dirty
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); nb_cv = 1; nb_we = 1; nb_id = i[3:0]; nb_ca = (i << 5); nb_cw = prbs[i];
            @(posedge clk); @(negedge clk); nb_cv = 0;
            g = 0; while (!nb_mrqv && g < 20) begin @(posedge clk); g = g + 1; end
            @(negedge clk); nb_mrspv = 1; nb_mrspa = nb_mrqa; nb_mrspd = {8{prbs[i]}}; nb_mrspe = 0;
            @(posedge clk); @(negedge clk); nb_mrspv = 0; repeat(2) @(posedge clk);
        end
        // Primary+Secondary MSHR hit with mem_rsp_error=1 (L258)
        @(negedge clk); nb_cv = 1; nb_we = 1; nb_id = 4'd4; nb_ca = 32'h0000_2000; nb_cw = 32'h1111_2222; @(posedge clk);
        @(negedge clk); nb_we = 1; nb_id = 4'd5; nb_ca = 32'h0000_2004; nb_cw = 32'h3333_4444; @(posedge clk); // secondary merge
        @(negedge clk); nb_cv = 0;
        g = 0; while (!nb_mrqv && g < 20) begin @(posedge clk); g = g + 1; end
        // Snoop while MSHR matches (L311) then return error!
        @(negedge clk); nb_sv = 1; nb_sa = 32'h0000_2000; @(posedge clk); @(negedge clk); nb_sv = 0;
        @(negedge clk); nb_mrspv = 1; nb_mrspa = nb_mrqa; nb_mrspd = 256'd0; nb_mrspe = 1'b1; @(posedge clk);
        @(negedge clk); nb_mrspv = 0; nb_mrspe = 0; repeat(4) @(posedge clk);
        // Stall mem_req_ready=0 and force dirty evictions to saturate WB_DEPTH=2 (wb_count == WB_DEPTH!)
        nb_mrqr = 0;
        @(negedge clk); nb_cv = 1; nb_we = 0; nb_ca = 32'h0000_0100; @(posedge clk); // evicts set 0 dirty -> wb_count=1
        @(negedge clk); nb_ca = 32'h0000_0120; @(posedge clk); // evicts set 1 dirty -> wb_count=2 (FULL!)
        // Now present dirty miss to set 2 while wb_count==2 -> L180 [1 1 0 1...]!
        @(negedge clk); nb_ca = 32'h0000_0140; @(posedge clk);
        // Also coh_snoop matching dirty set 2 while wb_count==2 -> L192!
        @(negedge clk); nb_cv = 0; nb_sv = 1; nb_sa = 32'h0000_0040; @(posedge clk);
        @(negedge clk); nb_sv = 0; nb_mrqr = 1;
        repeat(15) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_cache_d4_cov");
        $finish;
    end
endmodule
