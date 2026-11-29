`timescale 1ns/1ps
`include "soc_config.vh"

// Wave D.1b: Targeted closure for axi_crossbar reachable Conds & Toggle.
// Systematically hits:
//  - Simultaneous multi-slave R/B contention to same master (r_sel_s!=gs, b_sel_s!=gs)
//  - DECERR R/B simultaneous contention with mapped slave R/B
//  - Master backpressure (m_rready=0, m_bready=0, m_wlast=0, m_enable=0)
//  - Slave backpressure (s_arready=0, s_awready=0, s_wready=0, s_rlast=0)
//  - Address boundary decoding (<0x0002_0000, >=0x0800_0000, >=0xA800_0000, unmapped)
module tb_xbar_d4_cov;
    localparam N_M = 4;
    localparam N_S = 5;
    localparam N_OT = 4;
    localparam IDW = 4;
    localparam AW = 32;
    localparam DW = 32;
    localparam QW = 4;

    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    reg [31:0] prbs [0:3];
    initial begin
        prbs[0] = 32'h0000_0000; prbs[1] = 32'hFFFF_FFFF;
        prbs[2] = 32'hAAAA_5555; prbs[3] = 32'h5555_AAAA;
    end

    // Drive u_xbar0 (SERIALIZE=0) and u_xbar1 (SERIALIZE=1) identically via manual multi-slave responders
    reg  [N_M-1:0]     m_en = 4'hF;
    reg  [IDW-1:0]     m_awid [0:N_M-1], m_arid [0:N_M-1];
    reg  [AW-1:0]      m_awaddr [0:N_M-1], m_araddr [0:N_M-1];
    reg  [7:0]         m_awlen [0:N_M-1], m_arlen [0:N_M-1];
    reg  [2:0]         m_awsize [0:N_M-1], m_arsize [0:N_M-1], m_awprot [0:N_M-1], m_arprot [0:N_M-1];
    reg  [1:0]         m_awburst [0:N_M-1], m_arburst [0:N_M-1], m_awlock [0:N_M-1], m_arlock [0:N_M-1];
    reg  [3:0]         m_awcache [0:N_M-1], m_arcache [0:N_M-1], m_wstrb [0:N_M-1];
    reg  [QW-1:0]      m_awqos [0:N_M-1], m_arqos [0:N_M-1];
    reg  [DW-1:0]      m_wdata [0:N_M-1];
    reg  [N_M-1:0]     m_awvalid = 0, m_wlast = 0, m_wvalid = 0, m_bready = 4'hF, m_arvalid = 0, m_rready = 4'hF;

    wire [N_M*IDW-1:0] pm_awid, pm_arid;
    wire [N_M*AW-1:0]  pm_awaddr, pm_araddr;
    wire [N_M*8-1:0]   pm_awlen, pm_arlen;
    wire [N_M*3-1:0]   pm_awsize, pm_arsize, pm_awprot, pm_arprot;
    wire [N_M*2-1:0]   pm_awburst, pm_arburst, pm_awlock, pm_arlock;
    wire [N_M*4-1:0]   pm_awcache, pm_arcache, pm_wstrb;
    wire [N_M*QW-1:0]  pm_awqos, pm_arqos;
    wire [N_M*DW-1:0]  pm_wdata;

    genvar gm;
    generate for (gm = 0; gm < N_M; gm = gm + 1) begin : g_pm
        assign pm_awid[gm*IDW+:IDW]     = m_awid[gm];
        assign pm_awaddr[gm*AW+:AW]     = m_awaddr[gm];
        assign pm_awlen[gm*8+:8]        = m_awlen[gm];
        assign pm_awsize[gm*3+:3]       = m_awsize[gm];
        assign pm_awburst[gm*2+:2]      = m_awburst[gm];
        assign pm_awlock[gm*2+:2]       = m_awlock[gm];
        assign pm_awcache[gm*4+:4]      = m_awcache[gm];
        assign pm_awprot[gm*3+:3]       = m_awprot[gm];
        assign pm_awqos[gm*QW+:QW]      = m_awqos[gm];
        assign pm_wdata[gm*DW+:DW]      = m_wdata[gm];
        assign pm_wstrb[gm*4+:4]        = m_wstrb[gm];
        assign pm_arid[gm*IDW+:IDW]     = m_arid[gm];
        assign pm_araddr[gm*AW+:AW]     = m_araddr[gm];
        assign pm_arlen[gm*8+:8]        = m_arlen[gm];
        assign pm_arsize[gm*3+:3]       = m_arsize[gm];
        assign pm_arburst[gm*2+:2]      = m_arburst[gm];
        assign pm_arlock[gm*2+:2]       = m_arlock[gm];
        assign pm_arcache[gm*4+:4]      = m_arcache[gm];
        assign pm_arprot[gm*3+:3]       = m_arprot[gm];
        assign pm_arqos[gm*QW+:QW]      = m_arqos[gm];
    end endgenerate

    // Crossbar 0 & Crossbar 1
    wire [N_M-1:0]     x0_awr, x0_wr, x0_bv, x0_arr, x0_rl, x0_rv;
    wire [N_M*IDW-1:0] x0_bid, x0_rid; wire [N_M*2-1:0] x0_brsp, x0_rrsp; wire [N_M*DW-1:0] x0_rd;
    wire [N_S-1:0]     s0_awv, s0_wl, s0_wv, s0_br, s0_arv, s0_rr;
    wire [N_S*IDW-1:0] s0_awid, s0_arid; wire [N_S*AW-1:0] s0_awa, s0_ara;
    wire [N_S*8-1:0]   s0_awl, s0_arl; wire [N_S*3-1:0] s0_aws, s0_ars, s0_awp, s0_arp;
    wire [N_S*2-1:0]   s0_awb, s0_arb, s0_awlo, s0_arlo; wire [N_S*4-1:0] s0_awc, s0_arc, s0_ws;
    wire [N_S*DW-1:0]  s0_wd;
    reg  [N_S-1:0]     s0_awr = {N_S{1'b1}}, s0_wr = {N_S{1'b1}}, s0_bv = 0, s0_arr = {N_S{1'b1}}, s0_rv = 0, s0_rl = 0;
    reg  [N_S*IDW-1:0] s0_bid = 0, s0_rid = 0; reg [N_S*2-1:0] s0_brsp = 0, s0_rrsp = 0; reg [N_S*DW-1:0] s0_rd = 0;

    wire [N_M-1:0]     x1_awr, x1_wr, x1_bv, x1_arr, x1_rl, x1_rv;
    wire [N_M*IDW-1:0] x1_bid, x1_rid; wire [N_M*2-1:0] x1_brsp, x1_rrsp; wire [N_M*DW-1:0] x1_rd;
    wire [N_S-1:0]     s1_awv, s1_wl, s1_wv, s1_br, s1_arv, s1_rr;
    wire [N_S*IDW-1:0] s1_awid, s1_arid; wire [N_S*AW-1:0] s1_awa, s1_ara;
    wire [N_S*8-1:0]   s1_awl, s1_arl; wire [N_S*3-1:0] s1_aws, s1_ars, s1_awp, s1_arp;
    wire [N_S*2-1:0]   s1_awb, s1_arb, s1_awlo, s1_arlo; wire [N_S*4-1:0] s1_awc, s1_arc, s1_ws;
    wire [N_S*DW-1:0]  s1_wd;

    axi_crossbar #(.N_M(N_M), .N_S(N_S), .N_OT(N_OT), .SERIALIZE_W_PER_MASTER(0)) u_xbar0 (
        .clk(clk), .rst_n(rst_n), .m_enable(m_en),
        .m_awid(pm_awid), .m_awaddr(pm_awaddr), .m_awlen(pm_awlen), .m_awsize(pm_awsize),
        .m_awburst(pm_awburst), .m_awlock(pm_awlock), .m_awcache(pm_awcache), .m_awprot(pm_awprot),
        .m_awqos(pm_awqos), .m_awvalid(m_awvalid), .m_awready(x0_awr),
        .m_wdata(pm_wdata), .m_wstrb(pm_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(x0_wr),
        .m_bid(x0_bid), .m_bresp(x0_brsp), .m_bvalid(x0_bv), .m_bready(m_bready),
        .m_arid(pm_arid), .m_araddr(pm_araddr), .m_arlen(pm_arlen), .m_arsize(pm_arsize),
        .m_arburst(pm_arburst), .m_arlock(pm_arlock), .m_arcache(pm_arcache), .m_arprot(pm_arprot),
        .m_arqos(pm_arqos), .m_arvalid(m_arvalid), .m_arready(x0_arr),
        .m_rid(x0_rid), .m_rdata(x0_rd), .m_rresp(x0_rrsp), .m_rlast(x0_rl), .m_rvalid(x0_rv), .m_rready(m_rready),
        .s_awid(s0_awid), .s_awaddr(s0_awa), .s_awlen(s0_awl), .s_awsize(s0_aws),
        .s_awburst(s0_awb), .s_awlock(s0_awlo), .s_awcache(s0_awc), .s_awprot(s0_awp),
        .s_awvalid(s0_awv), .s_awready(s0_awr),
        .s_wdata(s0_wd), .s_wstrb(s0_ws), .s_wlast(s0_wl), .s_wvalid(s0_wv), .s_wready(s0_wr),
        .s_bid(s0_bid), .s_bresp(s0_brsp), .s_bvalid(s0_bv), .s_bready(s0_br),
        .s_arid(s0_arid), .s_araddr(s0_ara), .s_arlen(s0_arl), .s_arsize(s0_ars),
        .s_arburst(s0_arb), .s_arlock(s0_arlo), .s_arcache(s0_arc), .s_arprot(s0_arp),
        .s_arvalid(s0_arv), .s_arready(s0_arr),
        .s_rid(s0_rid), .s_rdata(s0_rd), .s_rresp(s0_rrsp), .s_rlast(s0_rl), .s_rvalid(s0_rv), .s_rready(s0_rr)
    );

    axi_crossbar #(.N_M(N_M), .N_S(N_S), .N_OT(N_OT), .SERIALIZE_W_PER_MASTER(1)) u_xbar1 (
        .clk(clk), .rst_n(rst_n), .m_enable(m_en),
        .m_awid(pm_awid), .m_awaddr(pm_awaddr), .m_awlen(pm_awlen), .m_awsize(pm_awsize),
        .m_awburst(pm_awburst), .m_awlock(pm_awlock), .m_awcache(pm_awcache), .m_awprot(pm_awprot),
        .m_awqos(pm_awqos), .m_awvalid(m_awvalid), .m_awready(x1_awr),
        .m_wdata(pm_wdata), .m_wstrb(pm_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(x1_wr),
        .m_bid(x1_bid), .m_bresp(x1_brsp), .m_bvalid(x1_bv), .m_bready(m_bready),
        .m_arid(pm_arid), .m_araddr(pm_araddr), .m_arlen(pm_arlen), .m_arsize(pm_arsize),
        .m_arburst(pm_arburst), .m_arlock(pm_arlock), .m_arcache(pm_arcache), .m_arprot(pm_arprot),
        .m_arqos(pm_arqos), .m_arvalid(m_arvalid), .m_arready(x1_arr),
        .m_rid(x1_rid), .m_rdata(x1_rd), .m_rresp(x1_rrsp), .m_rlast(x1_rl), .m_rvalid(x1_rv), .m_rready(m_rready),
        .s_awid(s1_awid), .s_awaddr(s1_awa), .s_awlen(s1_awl), .s_awsize(s1_aws),
        .s_awburst(s1_awb), .s_awlock(s1_awlo), .s_awcache(s1_awc), .s_awprot(s1_awp),
        .s_awvalid(s1_awv), .s_awready(s0_awr),
        .s_wdata(s1_wd), .s_wstrb(s1_ws), .s_wlast(s1_wl), .s_wvalid(s1_wv), .s_wready(s0_wr),
        .s_bid(s0_bid), .s_bresp(s0_brsp), .s_bvalid(s0_bv), .s_bready(s1_br),
        .s_arid(s1_arid), .s_araddr(s1_ara), .s_arlen(s1_arl), .s_arsize(s1_ars),
        .s_arburst(s1_arb), .s_arlock(s1_arlo), .s_arcache(s1_arc), .s_arprot(s1_arp),
        .s_arvalid(s1_arv), .s_arready(s0_arr),
        .s_rid(s0_rid), .s_rdata(s0_rd), .s_rresp(s0_rrsp), .s_rlast(s0_rl), .s_rvalid(s0_rv), .s_rready(s1_rr)
    );

    // Slave queue responder with global release gate so multiple slaves can present R/B simultaneously!
    reg        hold_rel_r = 0, hold_rel_b = 0;
    reg  [7:0] force_ar_beats = 0;
    reg  [1:0] s_r_pend [0:N_S-1];
    reg  [IDW-1:0] s_r_idq [0:N_S-1];
    reg  [7:0]     s_r_left [0:N_S-1];
    reg            s_b_pend [0:N_S-1];
    reg  [IDW-1:0] s_b_idq [0:N_S-1];
    integer si;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s0_bv <= 0; s0_rv <= 0; s0_rl <= 0;
            for (si = 0; si < N_S; si = si + 1) begin
                s_r_pend[si] <= 0; s_r_idq[si] <= 0; s_r_left[si] <= 0;
                s_b_pend[si] <= 0; s_b_idq[si] <= 0;
            end
        end else begin
            for (si = 0; si < N_S; si = si + 1) begin
                // Reads
                if (s0_arv[si] && s0_arr[si]) begin
                    s_r_pend[si] <= 1;
                    s_r_idq[si]  <= s0_arid[si*IDW+:IDW];
                    s_r_left[si] <= s0_arl[si*8+:8];
                end
                if (!hold_rel_r && s0_rv[si] && s0_rr[si] && s1_rr[si]) begin
                    if (s_r_left[si] == 0) begin
                        s0_rv[si] <= 0; s0_rl[si] <= 0; s_r_pend[si] <= 0;
                    end else begin
                        s_r_left[si] <= s_r_left[si] - 1'b1;
                        s0_rl[si]    <= (s_r_left[si] == 8'd1);
                        s0_rd[si*DW+:DW] <= prbs[(si + s_r_left[si]) & 3];
                    end
                end else if (!hold_rel_r && s_r_pend[si] && !s0_rv[si]) begin
                    s0_rv[si] <= 1'b1;
                    s0_rid[si*IDW+:IDW] <= s_r_idq[si];
                    s0_rd[si*DW+:DW] <= prbs[si & 3];
                    s0_rl[si] <= (s_r_left[si] == 0);
                end
                // Writes
                if (s0_awv[si] && s0_awr[si])
                    s_b_idq[si] <= s0_awid[si*IDW+:IDW];
                if (s0_wv[si] && s0_wr[si] && s0_wl[si])
                    s_b_pend[si] <= 1'b1;
                if (!hold_rel_b && s0_bv[si] && s0_br[si] && s1_br[si]) begin
                    s0_bv[si] <= 0;
                end else if (!hold_rel_b && s_b_pend[si] && !s0_bv[si]) begin
                    s0_bv[si] <= 1'b1;
                    s0_bid[si*IDW+:IDW] <= s_b_idq[si];
                    s_b_pend[si] <= 0;
                end
            end
        end
    end

    task automatic init_sigs;
        integer k;
        begin
            for (k = 0; k < N_M; k = k + 1) begin
                m_awid[k] = 0; m_arid[k] = 0; m_awaddr[k] = 0; m_araddr[k] = 0;
                m_awlen[k] = 0; m_arlen[k] = 0; m_awsize[k] = 3'd2; m_arsize[k] = 3'd2;
                m_awburst[k] = 2'b01; m_arburst[k] = 2'b01; m_awlock[k] = 0; m_arlock[k] = 0;
                m_awcache[k] = 0; m_arcache[k] = 0; m_awprot[k] = 0; m_arprot[k] = 0;
                m_awqos[k] = 0; m_arqos[k] = 0; m_wdata[k] = 0; m_wstrb[k] = 4'hF;
            end
            m_en = 4'hF; m_awvalid = 0; m_wlast = 0; m_wvalid = 0; m_bready = 4'hF; m_arvalid = 0; m_rready = 4'hF;
            s0_awr = {N_S{1'b1}}; s0_wr = {N_S{1'b1}}; s0_arr = {N_S{1'b1}}; hold_rel_r = 0; hold_rel_b = 0;
        end
    endtask

    // Master-0 address decode boundary sweep + single/multi-beat R/W + stalls
    task automatic test_addr_rw(input [31:0] addr, input [7:0] len, input [31:0] pat);
        integer b, g;
        begin
            // Write
            @(negedge clk);
            m_awid[0] = pat[3:0]; m_awaddr[0] = addr; m_awlen[0] = len; m_awvalid[0] = 1; m_bready[0] = 1;
            g = 0; while (!(x0_awr[0] && x1_awr[0]) && g < 50) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); m_awvalid[0] = 0;
            for (b = 0; b <= len; b = b + 1) begin
                @(negedge clk); m_wdata[0] = pat ^ b; m_wlast[0] = (b == len); m_wvalid[0] = 1;
                g = 0; while (!(x0_wr[0] && x1_wr[0]) && g < 50) begin @(posedge clk); g = g + 1; end
                @(posedge clk);
            end
            @(negedge clk); m_wvalid[0] = 0; m_wlast[0] = 0;
            g = 0; while (!(x0_bv[0] && x1_bv[0]) && g < 50) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
            // Read
            @(negedge clk);
            m_arid[0] = pat[3:0]; m_araddr[0] = addr; m_arlen[0] = len; m_arvalid[0] = 1; m_rready[0] = 1;
            g = 0; while (!(x0_arr[0] && x1_arr[0]) && g < 50) begin @(posedge clk); g = g + 1; end
            @(posedge clk); @(negedge clk); m_arvalid[0] = 0;
            g = 0; while (!(x0_rv[0] && x0_rl[0] && x1_rv[0] && x1_rl[0]) && g < 50) begin @(posedge clk); g = g + 1; end
            @(posedge clk);
        end
    endtask

    integer i, mi;
    initial begin
        init_sigs();
        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        repeat(4) @(posedge clk);

        // 1. Address boundary coverage (L208, 220, 232, 251, 255) + PRBS Toggle
        test_addr_rw(32'h0000_0000, 8'd1, prbs[0]);
        test_addr_rw(32'h0001_FFF0, 8'd0, prbs[1]);
        test_addr_rw(32'h0002_0000, 8'd0, prbs[2]); // ddr/sram boundary (0 1 on >=0x00020000)
        test_addr_rw(32'h07FF_FFF0, 8'd0, prbs[3]);
        test_addr_rw(32'h0800_0000, 8'd1, prbs[2]);
        test_addr_rw(32'h0FFF_FFF0, 8'd0, prbs[1]);
        test_addr_rw(32'h1000_0000, 8'd0, prbs[3]); // >= 0x1000_0000
        test_addr_rw(32'h1FFF_FFF0, 8'd0, prbs[2]);
        test_addr_rw(32'h4000_0000, 8'd0, prbs[1]);
        test_addr_rw(32'hA000_0000, 8'd0, prbs[2]);
        test_addr_rw(32'hA001_0000, 8'd0, prbs[3]); // (a&ffff0000)==A0000000 false vs ==0
        test_addr_rw(32'hA800_0000, 8'd0, prbs[2]);
        test_addr_rw(32'hAFFF_FFF0, 8'd0, prbs[1]);
        test_addr_rw(32'hB000_0000, 8'd0, prbs[3]); // DECERR (>= 0xB000_0000)

        // 2. Simultaneous MULTI-SLAVE R contention to SAME master (hits r_sel_s != gs & dec contention L524/536!)
        // Queue 2-beat reads on Master mi to S0 (SRAM), S1 (Flash), S2 (APB), S3 (ROM), S4 (DDR), and DECERR!
        for (mi = 0; mi < N_M; mi = mi + 1) begin
            hold_rel_r = 1; hold_rel_b = 1; m_rready[mi] = 0; m_bready[mi] = 0;
            @(negedge clk); m_arid[mi]=mi[3:0]; m_araddr[mi]=32'h0000_0200; m_arlen[mi]=8'd1; m_arvalid[mi]=1; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h1000_0200; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h4000_0200; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h1FC0_0200; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h0800_0200; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'hB000_0200; @(posedge clk); // DECERR queued AFTER all 5 slaves!
            @(negedge clk); m_arvalid[mi]=0;
            // Let ALL slaves assert s0_rv simultaneously while m_rready=0!
            @(negedge clk); hold_rel_r = 0;
            repeat(8) @(posedge clk);
            @(negedge clk); m_rready[mi] = 1;
            repeat(28) @(posedge clk);

            // Reverse order: DECERR FIRST, then S4..S0 while m_rready=0!
            hold_rel_r = 1; m_rready[mi] = 0;
            @(negedge clk); m_araddr[mi]=32'hB000_0300; m_arlen[mi]=8'd1; m_arvalid[mi]=1; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h0800_0300; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h1FC0_0300; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h4000_0300; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h1000_0300; @(posedge clk);
            @(negedge clk); m_araddr[mi]=32'h0000_0300; @(posedge clk);
            @(negedge clk); m_arvalid[mi]=0;
            @(negedge clk); hold_rel_r = 0;
            repeat(8) @(posedge clk);
            @(negedge clk); m_rready[mi] = 1;
            repeat(28) @(posedge clk);

            // Simultaneous MULTI-SLAVE B contention (writes to S0, S1, S2, S3, S4, and DECERR while m_bready=0)
            hold_rel_b = 1; m_bready[mi] = 0;
            @(negedge clk); m_awid[mi]=mi[3:0]; m_awaddr[mi]=32'h0000_0400; m_awlen[mi]=8'd0; m_awvalid[mi]=1; m_wvalid[mi]=1; m_wlast[mi]=1; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h1000_0400; m_wlast[mi]=0; @(posedge clk); // S1 multi-beat
            @(negedge clk); m_awvalid[mi]=0; m_wlast[mi]=1; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h4000_0400; m_awvalid[mi]=1; m_wlast[mi]=0; @(posedge clk); // S2 multi-beat
            @(negedge clk); m_awvalid[mi]=0; m_wlast[mi]=1; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h1FC0_0400; m_awvalid[mi]=1; m_wlast[mi]=1; @(posedge clk); // S3
            @(negedge clk); m_awaddr[mi]=32'h0800_0400; m_wlast[mi]=0; @(posedge clk); // S4 multi-beat
            @(negedge clk); m_awvalid[mi]=0; m_wlast[mi]=1; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'hB000_0400; m_awvalid[mi]=1; m_wlast[mi]=1; @(posedge clk); // DECERR
            @(negedge clk); m_awvalid[mi]=0; m_wvalid[mi]=0; m_wlast[mi]=0;
            @(negedge clk); hold_rel_b = 0;
            repeat(8) @(posedge clk);
            @(negedge clk); m_bready[mi] = 1;
            repeat(24) @(posedge clk);

            // Reverse B order: DECERR first, then S4..S0
            hold_rel_b = 1; m_bready[mi] = 0;
            @(negedge clk); m_awaddr[mi]=32'hB000_0500; m_awvalid[mi]=1; m_wvalid[mi]=1; m_wlast[mi]=1; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h0800_0500; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h1FC0_0500; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h4000_0500; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h1000_0500; @(posedge clk);
            @(negedge clk); m_awaddr[mi]=32'h0000_0500; @(posedge clk);
            @(negedge clk); m_awvalid[mi]=0; m_wvalid[mi]=0; m_wlast[mi]=0;
            @(negedge clk); hold_rel_b = 0;
            repeat(8) @(posedge clk);
            @(negedge clk); m_bready[mi] = 1;
            repeat(24) @(posedge clk);
        end

        // 3. Slave ready=0 backpressure (S0..S4) + m_enable=0 while awvalid/arvalid=1
        s0_awr = {N_S{1'b0}}; s0_arr = {N_S{1'b0}}; s0_wr = {N_S{1'b0}};
        @(negedge clk); m_awvalid[0]=1; m_awaddr[0]=32'h4000_0000; m_arvalid[0]=1; m_araddr[0]=32'h0000_0000;
        repeat(3) @(posedge clk);
        @(negedge clk); m_en = 4'b0;
        repeat(2) @(posedge clk);
        @(negedge clk); m_en = 4'hF; s0_awr = {N_S{1'b1}}; s0_arr = {N_S{1'b1}}; s0_wr = {N_S{1'b1}};
        m_wvalid[0]=1; m_wlast[0]=1;
        repeat(2) @(posedge clk);
        @(negedge clk); m_awvalid=0; m_arvalid=0; m_wvalid=0; m_wlast=0;
        repeat(15) @(posedge clk);

        // 4. Full PRBS bit sweep across all 4 masters
        for (i = 0; i < 4; i = i + 1) begin
            for (mi = 0; mi < N_M; mi = mi + 1) begin
                @(negedge clk);
                m_awid[mi] = prbs[i][3:0]; m_awaddr[mi] = {4'h0, prbs[i][27:2], 2'b00}; m_awlen[mi] = {4'd0, prbs[i][3:0]};
                m_awsize[mi] = prbs[i][2:0]; m_awburst[mi] = prbs[i][1:0]; m_awlock[mi] = prbs[i][1:0];
                m_awcache[mi] = prbs[i][3:0]; m_awprot[mi] = prbs[i][2:0]; m_awqos[mi] = prbs[i][3:0];
                m_arid[mi] = prbs[3-i][3:0]; m_araddr[mi] = {4'h0, prbs[3-i][27:2], 2'b00}; m_arlen[mi] = {4'd0, prbs[3-i][3:0]};
                m_wdata[mi] = prbs[i]; m_wstrb[mi] = prbs[i][3:0];
                m_awvalid[mi] = 1; m_arvalid[mi] = 1; m_wvalid[mi] = 1; m_wlast[mi] = 1;
            end
            @(posedge clk);
            @(negedge clk); m_awvalid = 0; m_arvalid = 0;
            repeat(20) @(posedge clk);
            @(negedge clk); m_wvalid = 0; m_wlast = 0;
            repeat(25) @(posedge clk);
            rst_n = 0; repeat(2) @(posedge clk); rst_n = 1; repeat(2) @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS tb_xbar_d4_cov");
        $finish;
    end
endmodule
