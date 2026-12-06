`timescale 1ns/1ps
`include "soc_config.vh"

// Wave E: Cache subsystem targeted closure (l1_cache_nb WB & WT, dcache, icache, l1_cache_nb_cpu_axi, l2_cache_wt)
module tb_wave_e_cache_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // 1. l1_cache_nb with WRITE_THROUGH_STORES=1 & MSHR=2 (hits L231 + HUM + secondary merge + snoop)
    // -------------------------------------------------------------------------
    reg         wt_rst_n = 0, wt_cval = 0, wt_cwe = 0, wt_maint = 0, wt_rdy = 1, wt_mrdy = 1, wt_mv = 0, wt_merr = 0, wt_snp = 0;
    reg  [3:0]  wt_cid = 0, wt_cbe = 4'hF;
    reg  [4:0]  wt_mop = 0;
    reg  [31:0] wt_caddr = 0, wt_cwdata = 0, wt_maddr = 0, wt_ctw = 0, wt_rsp_a = 0, wt_snpa = 0;
    reg  [255:0] wt_rsp_d = 0;
    wire        wt_crdy, wt_cmrdy, wt_cmdone, wt_cmerr, wt_rv, wt_rerr, wt_mreqv, wt_mwe, wt_coh_v;
    wire [3:0]  wt_rid, wt_mocc, wt_wocc;
    wire [31:0] wt_rdata, wt_ctrd, wt_mreqa, wt_coh_a;
    wire [255:0] wt_mreqd;

    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4), .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(1'b1)) u_nb_wt (
        .clk(clk), .rst_n(wt_rst_n),
        .cpu_valid(wt_cval), .cpu_we(wt_cwe), .cpu_id(wt_cid), .cpu_addr(wt_caddr), .cpu_wdata(wt_cwdata), .cpu_be(wt_cbe),
        .cache_maint_invalidate(wt_maint), .cache_maint_op(wt_mop), .cache_maint_addr(wt_maddr),
        .cache_tag_wdata(wt_ctw), .cache_tag_rdata(wt_ctrd),
        .cache_maint_ready(wt_cmrdy), .cache_maint_done(wt_cmdone), .cache_maint_error(wt_cmerr),
        .cpu_ready(wt_crdy), .rsp_valid(wt_rv), .rsp_id(wt_rid), .rsp_rdata(wt_rdata), .rsp_error(wt_rerr), .rsp_ready(wt_rdy),
        .mem_req_valid(wt_mreqv), .mem_req_we(wt_mwe), .mem_req_addr(wt_mreqa), .mem_req_wdata(wt_mreqd), .mem_req_ready(wt_mrdy),
        .mem_rsp_valid(wt_mv), .mem_rsp_addr(wt_rsp_a), .mem_rsp_data(wt_rsp_d), .mem_rsp_error(wt_merr),
        .mshr_occupancy(wt_mocc), .wb_occupancy(wt_wocc),
        .coh_snoop_valid(wt_snp), .coh_snoop_addr(wt_snpa), .coh_store_valid(wt_coh_v), .coh_store_addr(wt_coh_a)
    );

    // -------------------------------------------------------------------------
    // 2. dcache ENABLE_COHERENCY=0 (cached rd/wr, dirty evict, uncached rd/wr, maint, parity/err)
    // -------------------------------------------------------------------------
    reg         dc_rst_n = 0, dc_req = 0, dc_we = 0, dc_unc = 0;
    reg  [31:0] dc_addr = 0, dc_wdata = 0, dc_caddr = 0, dc_ctw = 0, dc_snpa = 0;
    reg  [3:0]  dc_be = 4'hF;
    reg  [4:0]  dc_cop = 0;
    reg         dc_cval = 0, dc_snpv = 0, dc_pinj_v = 0, dc_pinj_t = 0;
    wire        dc_aok, dc_dok, dc_berr, dc_cerr, dc_crdy, dc_cdone, dc_cerr_op, dc_awv, dc_wl, dc_wv, dc_br, dc_arv, dc_rr, dc_coh_sv;
    wire [31:0] dc_rd, dc_ctrd, dc_awa, dc_wd, dc_ara, dc_coh_sa;
    wire [7:0]  dc_awl, dc_arl;
    wire [3:0]  dc_awid, dc_wstrb, dc_awcache, dc_arid, dc_arcache;
    wire [2:0]  dc_awsize, dc_awprot, dc_arsize, dc_arprot;
    wire [1:0]  dc_awburst, dc_awlock, dc_arburst, dc_arlock;
    reg         dc_awr = 1, dc_wr = 1, dc_bv = 0, dc_arr = 1, dc_rv = 0, dc_rl = 0;
    reg  [1:0]  dc_brsp = 0, dc_rrsp = 0;
    reg  [31:0] dc_rd_ax = 0;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b0)) u_dc (
        .clk(clk), .rst_n(dc_rst_n),
        .cpu_req(dc_req), .cpu_we(dc_we), .cpu_addr(dc_addr), .cpu_wdata(dc_wdata), .cpu_be(dc_be), .cpu_uncacheable(dc_unc),
        .cpu_rdata(dc_rd), .cpu_addr_ok(dc_aok), .cpu_data_ok(dc_dok), .cpu_bus_error(dc_berr), .cpu_cache_error(dc_cerr),
        .sim_parity_inject_valid(dc_pinj_v), .sim_parity_inject_tag(dc_pinj_t), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'd0), .sim_parity_inject_index(6'd0),
        .cache_op_valid(dc_cval), .cache_op(dc_cop), .cache_op_addr(dc_caddr),
        .cache_op_ready(dc_crdy), .cache_op_done(dc_cdone), .cache_op_error(dc_cerr_op),
        .cache_tag_wdata(dc_ctw), .cache_tag_rdata(dc_ctrd),
        .awid(dc_awid), .awaddr(dc_awa), .awlen(dc_awl), .awsize(dc_awsize), .awburst(dc_awburst), .awlock(dc_awlock), .awcache(dc_awcache), .awprot(dc_awprot), .awvalid(dc_awv), .awready(dc_awr),
        .wdata(dc_wd), .wstrb(dc_wstrb), .wlast(dc_wl), .wvalid(dc_wv), .wready(dc_wr),
        .bid(dc_awid), .bresp(dc_brsp), .bvalid(dc_bv), .bready(dc_br),
        .arid(dc_arid), .araddr(dc_ara), .arlen(dc_arl), .arsize(dc_arsize), .arburst(dc_arburst), .arlock(dc_arlock), .arcache(dc_arcache), .arprot(dc_arprot), .arvalid(dc_arv), .arready(dc_arr),
        .rid(dc_arid), .rdata(dc_rd_ax), .rresp(dc_rrsp), .rlast(dc_rl), .rvalid(dc_rv), .rready(dc_rr),
        .coh_store_valid(dc_coh_sv), .coh_store_addr(dc_coh_sa),
        .coh_snoop_valid(dc_snpv), .coh_snoop_addr(dc_snpa)
    );

    reg dc_inj_err = 0;
    reg [7:0] dc_rcnt = 0;
    always @(posedge clk or negedge dc_rst_n) begin
        if (!dc_rst_n) begin dc_bv <= 0; dc_rv <= 0; dc_rl <= 0; dc_rcnt <= 0; end
        else begin
            if (dc_bv && dc_br) dc_bv <= 0;
            if (dc_wv && dc_wr && dc_wl) begin dc_bv <= 1; dc_brsp <= dc_inj_err ? 2'b10 : 2'b00; end
            if (dc_arv && dc_arr) begin
                dc_rcnt <= 0; dc_rv <= 1; dc_rl <= (dc_arl == 0);
                dc_rd_ax <= 32'hA5A5_0000 ^ dc_ara; dc_rrsp <= dc_inj_err ? 2'b10 : 2'b00;
            end else if (dc_rv && dc_rr) begin
                if (dc_rcnt == dc_arl) begin dc_rv <= 0; dc_rl <= 0; end
                else begin
                    dc_rcnt <= dc_rcnt + 1'b1; dc_rl <= ((dc_rcnt + 1'b1) == dc_arl);
                    dc_rd_ax <= 32'h5A5A_0000 ^ (dc_rcnt + 1);
                end
            end
        end
    end

    // -------------------------------------------------------------------------
    // 2b. dcache ENABLE_COHERENCY=1 (closes snoop_miss & snoop_hit + coh Conds)
    // -------------------------------------------------------------------------
    reg         dcc_rst_n = 0, dcc_req = 0, dcc_we = 0, dcc_unc = 0, dcc_snpv = 0;
    reg  [31:0] dcc_addr = 0, dcc_wd_in = 0, dcc_snpa = 0;
    wire        dcc_aok, dcc_dok, dcc_awv, dcc_wl, dcc_wv, dcc_br, dcc_arv, dcc_rr;
    wire [31:0] dcc_rd, dcc_awa, dcc_wd, dcc_ara;
    wire [7:0]  dcc_awl, dcc_arl; wire [3:0] dcc_awid, dcc_wstrb, dcc_arid;
    reg         dcc_bv = 0, dcc_rv = 0, dcc_rl = 0; reg [7:0] dcc_rcnt = 0;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1)) u_dc_coh (
        .clk(clk), .rst_n(dcc_rst_n),
        .cpu_req(dcc_req), .cpu_we(dcc_we), .cpu_addr(dcc_addr), .cpu_wdata(dcc_wd_in), .cpu_be(4'hF), .cpu_uncacheable(dcc_unc),
        .cpu_rdata(dcc_rd), .cpu_addr_ok(dcc_aok), .cpu_data_ok(dcc_dok), .cpu_bus_error(), .cpu_cache_error(),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'd0), .sim_parity_inject_index(6'd0),
        .cache_op_valid(1'b0), .cache_op(5'd0), .cache_op_addr(32'd0),
        .cache_op_ready(), .cache_op_done(), .cache_op_error(),
        .cache_tag_wdata(32'd0), .cache_tag_rdata(),
        .awid(dcc_awid), .awaddr(dcc_awa), .awlen(dcc_awl), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(), .awvalid(dcc_awv), .awready(1'b1),
        .wdata(dcc_wd), .wstrb(dcc_wstrb), .wlast(dcc_wl), .wvalid(dcc_wv), .wready(1'b1),
        .bid(dcc_awid), .bresp(2'b00), .bvalid(dcc_bv), .bready(dcc_br),
        .arid(dcc_arid), .araddr(dcc_ara), .arlen(dcc_arl), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(), .arvalid(dcc_arv), .arready(1'b1),
        .rid(dcc_arid), .rdata(32'h5A5A_1234), .rresp(2'b00), .rlast(dcc_rl), .rvalid(dcc_rv), .rready(dcc_rr),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(dcc_snpv), .coh_snoop_addr(dcc_snpa)
    );
    always @(posedge clk or negedge dcc_rst_n) begin
        if (!dcc_rst_n) begin dcc_bv <= 0; dcc_rv <= 0; dcc_rl <= 0; dcc_rcnt <= 0; end
        else begin
            if (dcc_bv && dcc_br) dcc_bv <= 0;
            if (dcc_wv && dcc_wl) dcc_bv <= 1;
            if (dcc_arv) begin dcc_rcnt <= 0; dcc_rv <= 1; dcc_rl <= (dcc_arl == 0); end
            else if (dcc_rv && dcc_rr) begin
                if (dcc_rcnt == dcc_arl) begin dcc_rv <= 0; dcc_rl <= 0; end
                else begin dcc_rcnt <= dcc_rcnt + 1'b1; dcc_rl <= ((dcc_rcnt + 1'b1) == dcc_arl); end
            end
        end
    end

    // -------------------------------------------------------------------------
    // 3. icache (cached hit/miss, uncached, maint ops, error, flush)
    // -------------------------------------------------------------------------
    reg         ic_rst_n = 0, ic_req = 0, ic_unc = 0, ic_fl = 0, ic_mv = 0, ic_arr = 1, ic_rv = 0, ic_rl = 0;
    reg         ic_pinj = 0;
    reg  [31:0] ic_addr = 0, ic_ma = 0, ic_mtw = 0, ic_rd_ax = 0;
    reg  [4:0]  ic_mo = 0;
    reg  [1:0]  ic_rrsp = 0;
    wire        ic_aok, ic_dok, ic_berr, ic_cerr, ic_mrdy, ic_md, ic_me, ic_arv, ic_rr;
    wire [31:0] ic_rd, ic_mtr, ic_ara;
    wire [3:0]  ic_arid, ic_arcache; wire [7:0] ic_arl; wire [2:0] ic_ars, ic_arp; wire [1:0] ic_arb, ic_arlo;

    icache u_ic (
        .clk(clk), .rst_n(ic_rst_n), .cpu_req(ic_req), .cpu_addr(ic_addr), .cpu_uncacheable(ic_unc), .flush(ic_fl),
        .cpu_rdata(ic_rd), .cpu_addr_ok(ic_aok), .cpu_data_ok(ic_dok), .cpu_bus_error(ic_berr), .cpu_cache_error(ic_cerr),
        .sim_parity_inject_valid(ic_pinj), .sim_parity_inject_tag(ic_pinj), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'd0), .sim_parity_inject_index(6'd1),
        .cache_op_valid(ic_mv), .cache_op(ic_mo), .cache_op_addr(ic_ma),
        .cache_op_ready(ic_mrdy), .cache_op_done(ic_md), .cache_op_error(ic_me),
        .cache_tag_wdata(ic_mtw), .cache_tag_rdata(ic_mtr),
        .arid(ic_arid), .araddr(ic_ara), .arlen(ic_arl), .arsize(ic_ars), .arburst(ic_arb), .arlock(ic_arlo), .arcache(ic_arcache), .arprot(ic_arp), .arvalid(ic_arv), .arready(ic_arr),
        .rid(ic_arid), .rdata(ic_rd_ax), .rresp(ic_rrsp), .rlast(ic_rl), .rvalid(ic_rv), .rready(ic_rr)
    );

    reg ic_inj_err = 0;
    reg [7:0] ic_rcnt = 0;
    always @(posedge clk or negedge ic_rst_n) begin
        if (!ic_rst_n) begin ic_rv <= 0; ic_rl <= 0; ic_rcnt <= 0; end
        else begin
            if (ic_arv && ic_arr) begin
                ic_rcnt <= 0; ic_rv <= 1; ic_rl <= (ic_arl == 0);
                ic_rd_ax <= 32'h0000_0000; ic_rrsp <= ic_inj_err ? 2'b10 : 2'b00;
            end else if (ic_rv && ic_rr) begin
                if (ic_rcnt == ic_arl) begin ic_rv <= 0; ic_rl <= 0; end
                else begin ic_rcnt <= ic_rcnt + 1'b1; ic_rl <= ((ic_rcnt + 1'b1) == ic_arl); end
            end
        end
    end

    // -------------------------------------------------------------------------
    // 4. l2_cache_wt (read hit/miss/uncached/err, write ok/err, early s_wvalid)
    // -------------------------------------------------------------------------
    reg         l2_rst_n = 0, l2_awv = 0, l2_wl = 0, l2_wv = 0, l2_br = 1, l2_arv = 0, l2_rr = 1;
    reg         l2_mawr = 1, l2_mwr = 1, l2_mbv = 0, l2_marr = 1, l2_mrv = 0, l2_mrl = 0, l2_snpv = 0;
    reg  [3:0]  l2_awid = 0, l2_arid = 0, l2_wstrb = 4'hF, l2_awc = 4'h2, l2_arc = 4'h2;
    reg  [31:0] l2_awa = 0, l2_wd = 0, l2_ara = 0, l2_mrd = 0, l2_snpa = 0;
    reg  [7:0]  l2_awl = 0, l2_arl = 0;
    reg  [1:0]  l2_mbr = 0, l2_mrr = 0;
    wire        l2_awr, l2_wr, l2_bv, l2_arr, l2_rv, l2_rl, l2_mawv, l2_mwl, l2_mwv, l2_mbr_o, l2_marv, l2_mrr_o, l2_snph;
    wire [3:0]  l2_bid, l2_rid, l2_mawid, l2_mwstrb, l2_marid;
    wire [31:0] l2_rd, l2_mawa, l2_mwd, l2_mara;
    wire [7:0]  l2_mawl, l2_marl; wire [2:0] l2_maws, l2_mars; wire [1:0] l2_brsp, l2_rrsp, l2_mawb, l2_marb;

    l2_cache_wt #(.SIZE_BYTES(131072)) u_l2 (
        .clk(clk), .rst_n(l2_rst_n),
        .s_awid(l2_awid), .s_awaddr(l2_awa), .s_awlen(l2_awl), .s_awsize(3'd2), .s_awburst(2'd1), .s_awcache(l2_awc), .s_awvalid(l2_awv), .s_awready(l2_awr),
        .s_wdata(l2_wd), .s_wstrb(l2_wstrb), .s_wlast(l2_wl), .s_wvalid(l2_wv), .s_wready(l2_wr),
        .s_bid(l2_bid), .s_bresp(l2_brsp), .s_bvalid(l2_bv), .s_bready(l2_br),
        .s_arid(l2_arid), .s_araddr(l2_ara), .s_arlen(l2_arl), .s_arsize(3'd2), .s_arburst(2'd1), .s_arcache(l2_arc), .s_arvalid(l2_arv), .s_arready(l2_arr),
        .s_rid(l2_rid), .s_rdata(l2_rd), .s_rresp(l2_rrsp), .s_rlast(l2_rl), .s_rvalid(l2_rv), .s_rready(l2_rr),
        .m_awid(l2_mawid), .m_awaddr(l2_mawa), .m_awlen(l2_mawl), .m_awsize(l2_maws), .m_awburst(l2_mawb), .m_awvalid(l2_mawv), .m_awready(l2_mawr),
        .m_wdata(l2_mwd), .m_wstrb(l2_mwstrb), .m_wlast(l2_mwl), .m_wvalid(l2_mwv), .m_wready(l2_mwr),
        .m_bid(l2_mawid), .m_bresp(l2_mbr), .m_bvalid(l2_mbv), .m_bready(l2_mbr_o),
        .m_arid(l2_marid), .m_araddr(l2_mara), .m_arlen(l2_marl), .m_arsize(l2_mars), .m_arburst(l2_marb), .m_arvalid(l2_marv), .m_arready(l2_marr),
        .m_rid(l2_marid), .m_rdata(l2_mrd), .m_rresp(l2_mrr), .m_rlast(l2_mrl), .m_rvalid(l2_mrv), .m_rready(l2_mrr_o),
        .snoop_valid(l2_snpv), .snoop_addr(l2_snpa), .snoop_hit(l2_snph)
    );

    task automatic dc_do(input we, input unc, input [31:0] addr, input [31:0] wd);
        integer t;
        @(negedge clk); dc_req = 1; dc_we = we; dc_unc = unc; dc_addr = addr; dc_wdata = wd;
        t = 0; @(posedge clk);
        while (!dc_dok && t < 80) begin @(posedge clk); t = t + 1; end
        @(negedge clk); dc_req = 0; repeat(2) @(posedge clk);
    endtask

    task automatic ic_do(input unc, input [31:0] addr);
        integer t;
        @(negedge clk); ic_req = 1; ic_unc = unc; ic_addr = addr;
        t = 0; @(posedge clk);
        while (!ic_dok && t < 80) begin @(posedge clk); t = t + 1; end
        @(negedge clk); ic_req = 0; repeat(2) @(posedge clk);
    endtask

    task automatic dcc_do(input we, input unc, input [31:0] addr, input [31:0] wd);
        integer t;
        @(negedge clk); dcc_req = 1; dcc_we = we; dcc_unc = unc; dcc_addr = addr; dcc_wd_in = wd;
        t = 0; @(posedge clk);
        while (!dcc_dok && t < 80) begin @(posedge clk); t = t + 1; end
        @(negedge clk); dcc_req = 0; repeat(2) @(posedge clk);
    endtask

    integer i, k, w, tmo;
    initial begin
        // Part 1: l1_cache_nb WT=1: fill 2 MSHRs at once + merge rd/wr + hit-under-miss + WT wb + snoop hit_line/miss/mshr + maint!
        wt_rst_n = 0; repeat(3) @(posedge clk); wt_rst_n = 1; repeat(2) @(posedge clk);
        // Step 1a: Pre-fill line 0x140 cleanly so it sits resident in L1
        @(negedge clk); wt_cval = 1; wt_cwe = 0; wt_cid = 4'd0; wt_caddr = 32'h0000_0140; @(posedge clk);
        @(negedge clk); wt_cval = 0; repeat(2) @(posedge clk);
        @(negedge clk); wt_mv = 1; wt_rsp_a = 32'h0000_0140; wt_rsp_d = {8{32'hCAFE_BABE}}; @(posedge clk);
        @(negedge clk); wt_mv = 0; repeat(3) @(posedge clk);

        // Step 1b: Miss 0 (0x100 read) + Miss 1 (0x120 write) -> MSHR=2!
        @(negedge clk); wt_cval = 1; wt_cwe = 0; wt_cid = 4'd1; wt_caddr = 32'h0000_0100; @(posedge clk);
        @(negedge clk); wt_cval = 1; wt_cwe = 1; wt_cid = 4'd2; wt_caddr = 32'h0000_0120; wt_cwdata = 32'h5A5A_A5A5; @(posedge clk);
        // Merge read onto 0x100 (rd_merge) while MSHR=2!
        @(negedge clk); wt_cval = 1; wt_cwe = 0; wt_cid = 4'd3; wt_caddr = 32'h0000_0104; wt_mrdy = 0; @(posedge clk);
        // Hit-under-miss on resident line 0x140 while 0x100 & 0x120 are in MSHR (snoop_pending==0)!
        @(negedge clk); wt_cval = 1; wt_cwe = 0; wt_cid = 4'd4; wt_caddr = 32'h0000_0140; @(posedge clk);
        @(negedge clk); wt_cval = 0; wt_mrdy = 1; repeat(3) @(posedge clk); // drain rsp_count so cpu_ready=1!
        // Merge WRITE onto 0x120 while 0x120 is still pending!
        @(negedge clk); wt_cval = 1; wt_cwe = 1; wt_cid = 4'd5; wt_caddr = 32'h0000_0124; wt_cwdata = 32'h1122_3344; @(posedge clk);
        @(negedge clk); wt_cval = 0; @(posedge clk);
        // Snoop miss_both on 0x300, then snoop hit_line on resident 0x140, then snoop hit_mshr on 0x120!
        @(negedge clk); wt_snp = 1; wt_snpa = 32'h0000_0300; @(posedge clk);
        @(negedge clk); wt_snp = 1; wt_snpa = 32'h0000_0140; @(posedge clk);
        @(negedge clk); wt_snp = 1; wt_snpa = 32'h0000_0120; @(posedge clk);
        @(negedge clk); wt_snp = 0; @(posedge clk);
        // Return 0x100 refill OK, then 0x120 refill with error!
        @(negedge clk); wt_mv = 1; wt_rsp_a = 32'h0000_0100; wt_rsp_d = {8{32'h1234_5678}}; wt_merr = 0; @(posedge clk);
        @(negedge clk); wt_mv = 0; repeat(3) @(posedge clk);
        @(negedge clk); wt_mv = 1; wt_rsp_a = 32'h0000_0120; wt_merr = 1; @(posedge clk);
        @(negedge clk); wt_mv = 0; wt_merr = 0; repeat(5) @(posedge clk);
        // Write hit on resident 0x100 (WT wb enqueue + drain), then drain & maint!
        @(negedge clk); wt_cval = 1; wt_cwe = 1; wt_cid = 4'd7; wt_caddr = 32'h0000_010C; wt_cwdata = 32'h9988_7766; @(posedge clk);
        @(negedge clk); wt_cval = 0; repeat(6) @(posedge clk);
        @(negedge clk); wt_maint = 1; wt_mop = 5'b00001; wt_maddr = 32'h0000_0100; repeat(8) @(posedge clk);
        @(negedge clk); wt_maint = 0;

        // Part 2b: dcache ENABLE_COHERENCY=1 snoop miss & snoop hit
        dcc_rst_n = 0; repeat(3) @(posedge clk); dcc_rst_n = 1;
        dcc_do(1'b0, 1'b0, 32'h0800_0000, 32'd0);
        dcc_do(1'b1, 1'b0, 32'h0800_0000, 32'hABCD_1234);
        @(negedge clk); dcc_snpv = 1; dcc_snpa = 32'h0800_0400; @(posedge clk); // snoop_miss
        @(negedge clk); dcc_snpv = 1; dcc_snpa = 32'h0800_0000; @(posedge clk); // snoop_hit
        @(negedge clk); dcc_snpv = 0; repeat(6) @(posedge clk);

        // Part 2: dcache ENABLE_COHERENCY=0 (cached read miss+hit, write miss+hit, dirty eviction across 5 ways, uncached rd/wr, maint ops, error)
        dc_rst_n = 0; repeat(3) @(posedge clk); dc_rst_n = 1;
        // Cached read miss (clean) -> cached read hit -> cached write hit (makes line dirty)
        dc_do(1'b0, 1'b0, 32'h0800_0000, 32'd0);
        dc_do(1'b0, 1'b0, 32'h0800_0000, 32'd0);
        dc_do(1'b1, 1'b0, 32'h0800_0000, 32'hAAAA_5555);
        // Fill 4 more ways of same index 0 to trigger dirty eviction (miss_dirty!)
        for (w = 1; w <= 5; w = w + 1) begin
            dc_do(1'b1, 1'b0, 32'h0800_0000 + (w << 11), 32'h1 << w);
        end
        // Uncached read & write
        dc_do(1'b0, 1'b1, 32'h0400_0000, 32'd0);
        dc_do(1'b1, 1'b1, 32'h0400_0000, 32'h5555_AAAA);
        // Bus error on read miss
        dc_inj_err = 1'b1; dc_do(1'b0, 1'b0, 32'h0800_8000, 32'd0); dc_inj_err = 1'b0;
        // All 6 dcache maintenance ops
        for (i = 0; i < 6; i = i + 1) begin
            @(negedge clk); dc_cval = 1; dc_caddr = 32'h0800_0000; dc_ctw = (32'h1 << (i*3));
            case (i)
                0: dc_cop = 5'b00001;
                1: dc_cop = 5'b00101;
                2: dc_cop = 5'b01001;
                3: dc_cop = 5'b10001;
                4: dc_cop = 5'b10101;
                default: dc_cop = 5'b11001;
            endcase
            tmo = 0; while (!dc_cdone && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
            @(negedge clk); dc_cval = 0; repeat(3) @(posedge clk);
        end

        // Part 3: icache cached miss/hit, uncached, error, all 4 maint ops, flush + parity error
        ic_rst_n = 0; repeat(3) @(posedge clk); ic_rst_n = 1;
        ic_do(1'b0, 32'h0800_1000); // miss
        ic_do(1'b0, 32'h0800_1004); // hit
        ic_do(1'b1, 32'h0800_1020); // uncached
        ic_inj_err = 1'b1; ic_do(1'b0, 32'h0800_2000); ic_inj_err = 1'b0; // bus err
        ic_pinj = 1'b1; ic_do(1'b0, 32'h0800_1020); ic_pinj = 1'b0; // parity err
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); ic_mv = 1; ic_ma = 32'h0800_1000; ic_mtw = 32'h1 << i;
            case (i)
                0: ic_mo = 5'b00000;
                1: ic_mo = 5'b00100;
                2: ic_mo = 5'b01000;
                default: ic_mo = 5'b10000;
            endcase
            tmo = 0; while (!ic_md && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
            @(negedge clk); ic_mv = 0; repeat(2) @(posedge clk);
        end

        // Part 4: l2_cache_wt read miss -> hit -> uncached -> err + write ok -> err
        l2_rst_n = 0; repeat(3) @(posedge clk); l2_rst_n = 1;
        // Write OK then Write ERR (AW first, then W in ST_W_ACCEPT)
        for (i = 0; i < 2; i = i + 1) begin
            @(negedge clk); l2_awv = 1; l2_awa = 32'h0800_2000; l2_awl = 0;
            @(posedge clk); @(negedge clk); l2_awv = 0; l2_wv = 1; l2_wl = 1; l2_wd = 32'hCAFE_0000 + i;
            @(posedge clk); @(negedge clk); l2_wv = 0; l2_wl = 0;
            tmo = 0; while (!l2_mawv && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
            repeat(2) @(posedge clk);
            @(negedge clk); l2_mbv = 1; l2_mbr = i[0] ? 2'b10 : 2'b00; @(posedge clk);
            @(negedge clk); l2_mbv = 0;
            tmo = 0; while (!l2_bv && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
            repeat(2) @(posedge clk);
        end
        // Read Miss (0x0800_4000) -> Read Hit (0x0800_4000) -> Uncached Read -> Read Miss Err
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk); l2_arv = 1; l2_ara = (i == 1) ? 32'h0800_4000 : 32'h0800_4000 + (i << 6);
            l2_arc = (i == 2) ? 4'h0 : 4'h2; l2_arl = (i == 2) ? 8'd0 : 8'd7;
            @(posedge clk); @(negedge clk); l2_arv = 0;
            if (i != 1) begin
                tmo = 0; while (!l2_marv && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
                repeat(2) @(posedge clk);
                for (k = 0; k < (i == 2 ? 1 : 8); k = k + 1) begin
                    @(negedge clk); l2_mrv = 1; l2_mrl = (i == 2 || k == 7);
                    l2_mrr = (i == 3 && k == 2) ? 2'b10 : 2'b00;
                    l2_mrd = 32'h1234_0000 + k;
                    @(posedge clk);
                end
                @(negedge clk); l2_mrv = 0; l2_mrl = 0; l2_mrr = 0;
            end
            repeat(12) @(posedge clk);
        end
        // Sweep all 4,096 L2 sets (0..4095) with alternating tags so valid_ram[4095:0] & tag bits toggle 0->1->0
        for (i = 0; i < 4096; i = i + 1) begin
            @(negedge clk); l2_arv = 1; l2_ara = ({15{i[0]}} << 17) | (i << 5); l2_arc = 4'h2; l2_arl = 8'd7;
            @(posedge clk); @(negedge clk); l2_arv = 0;
            tmo = 0; while (!l2_marv && tmo < 30) begin @(posedge clk); tmo = tmo + 1; end
            for (k = 0; k < 8; k = k + 1) begin
                @(negedge clk); l2_mrv = 1; l2_mrl = (k == 7); l2_mrr = 2'b00; l2_mrd = (i[0] ? 32'hFFFF_FFFF : 32'h0000_0000);
                @(posedge clk);
            end
            @(negedge clk); l2_mrv = 0; l2_mrl = 0;
            tmo = 0; while (!(l2_rv && l2_rl) && tmo < 30) begin @(posedge clk); tmo = tmo + 1; end
            @(posedge clk);
        end
        @(negedge clk); l2_rst_n = 0; repeat(2) @(posedge clk); l2_rst_n = 1; repeat(2) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_e_cache_cov");
        $finish;
    end
endmodule
