`timescale 1ns/1ps
`include "soc_config.vh"

// Wave E: Targeted closure for axi_crossbar (5-master SoC & 2-master Coherency) + axi_boot_rom Cond & Toggle
module tb_wave_e_xbar_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // -------------------------------------------------------------------------
    // 1. 5-Master x 5-Slave SoC Crossbar (matches soc_fabric geometry!)
    // -------------------------------------------------------------------------
    localparam N_M5 = 5, N_S5 = 5, IDW = 4, AW = 32, DW = 32, QW = 4;
    reg  [N_M5-1:0]      m_en = 5'h1F;
    reg  [IDW-1:0]       m_awid[0:4], m_arid[0:4];
    reg  [AW-1:0]        m_awaddr[0:4], m_araddr[0:4];
    reg  [7:0]           m_awlen[0:4], m_arlen[0:4];
    reg  [2:0]           m_awsize[0:4], m_arsize[0:4], m_awprot[0:4], m_arprot[0:4];
    reg  [1:0]           m_awburst[0:4], m_arburst[0:4], m_awlock[0:4], m_arlock[0:4];
    reg  [3:0]           m_awcache[0:4], m_arcache[0:4], m_wstrb[0:4];
    reg  [QW-1:0]        m_awqos[0:4], m_arqos[0:4];
    reg  [DW-1:0]        m_wdata[0:4];
    reg  [N_M5-1:0]      m_awvalid = 0, m_wlast = 0, m_wvalid = 0, m_bready = 5'h1F, m_arvalid = 0, m_rready = 5'h1F;

    wire [N_M5*IDW-1:0]  pm_awid, pm_arid;
    wire [N_M5*AW-1:0]   pm_awaddr, pm_araddr;
    wire [N_M5*8-1:0]    pm_awlen, pm_arlen;
    wire [N_M5*3-1:0]    pm_awsize, pm_arsize, pm_awprot, pm_arprot;
    wire [N_M5*2-1:0]    pm_awburst, pm_arburst, pm_awlock, pm_arlock;
    wire [N_M5*4-1:0]    pm_awcache, pm_arcache, pm_wstrb;
    wire [N_M5*QW-1:0]   pm_awqos, pm_arqos;
    wire [N_M5*DW-1:0]   pm_wdata;

    genvar g5;
    generate for (g5 = 0; g5 < N_M5; g5 = g5 + 1) begin : g_p5
        assign pm_awid[g5*IDW+:IDW]     = m_awid[g5];
        assign pm_awaddr[g5*AW+:AW]     = m_awaddr[g5];
        assign pm_awlen[g5*8+:8]        = m_awlen[g5];
        assign pm_awsize[g5*3+:3]       = m_awsize[g5];
        assign pm_awburst[g5*2+:2]      = m_awburst[g5];
        assign pm_awlock[g5*2+:2]       = m_awlock[g5];
        assign pm_awcache[g5*4+:4]      = m_awcache[g5];
        assign pm_awprot[g5*3+:3]       = m_awprot[g5];
        assign pm_awqos[g5*QW+:QW]      = m_awqos[g5];
        assign pm_wdata[g5*DW+:DW]      = m_wdata[g5];
        assign pm_wstrb[g5*4+:4]        = m_wstrb[g5];
        assign pm_arid[g5*IDW+:IDW]     = m_arid[g5];
        assign pm_araddr[g5*AW+:AW]     = m_araddr[g5];
        assign pm_arlen[g5*8+:8]        = m_arlen[g5];
        assign pm_arsize[g5*3+:3]       = m_arsize[g5];
        assign pm_arburst[g5*2+:2]      = m_arburst[g5];
        assign pm_arlock[g5*2+:2]       = m_arlock[g5];
        assign pm_arcache[g5*4+:4]      = m_arcache[g5];
        assign pm_arprot[g5*3+:3]       = m_arprot[g5];
        assign pm_arqos[g5*QW+:QW]      = m_arqos[g5];
    end endgenerate

    wire [N_M5-1:0]      x5_awr, x5_wr, x5_bv, x5_arr, x5_rl, x5_rv;
    wire [N_M5*IDW-1:0]  x5_bid, x5_rid;
    wire [N_M5*2-1:0]    x5_brsp, x5_rrsp;
    wire [N_M5*DW-1:0]   x5_rd;
    wire [N_S5-1:0]      s5_awv, s5_wl, s5_wv, s5_br, s5_arv, s5_rr;
    wire [N_S5*IDW-1:0]  s5_awid, s5_arid;
    wire [N_S5*AW-1:0]   s5_awa, s5_ara;
    wire [N_S5*8-1:0]    s5_awl, s5_arl;
    wire [N_S5*3-1:0]    s5_aws, s5_ars, s5_awp, s5_arp;
    wire [N_S5*2-1:0]    s5_awb, s5_arb, s5_awlo, s5_arlo;
    wire [N_S5*4-1:0]    s5_awc, s5_arc, s5_ws;
    wire [N_S5*DW-1:0]   s5_wd;
    reg  [N_S5-1:0]      s5_awr = 5'h1F, s5_wr = 5'h1F, s5_bv = 0, s5_arr = 5'h1F, s5_rv = 0, s5_rl = 0;
    reg  [N_S5*IDW-1:0]  s5_bid = 0, s5_rid = 0;
    reg  [N_S5*2-1:0]    s5_brsp = 0, s5_rrsp = 0;
    reg  [N_S5*DW-1:0]   s5_rd = 0;

    axi_crossbar #(.N_M(N_M5), .N_S(N_S5), .N_OT(4), .SERIALIZE_W_PER_MASTER(0)) u_xbar5 (
        .clk(clk), .rst_n(rst_n), .m_enable(m_en),
        .m_awid(pm_awid), .m_awaddr(pm_awaddr), .m_awlen(pm_awlen), .m_awsize(pm_awsize),
        .m_awburst(pm_awburst), .m_awlock(pm_awlock), .m_awcache(pm_awcache), .m_awprot(pm_awprot),
        .m_awqos(pm_awqos), .m_awvalid(m_awvalid), .m_awready(x5_awr),
        .m_wdata(pm_wdata), .m_wstrb(pm_wstrb), .m_wlast(m_wlast), .m_wvalid(m_wvalid), .m_wready(x5_wr),
        .m_bid(x5_bid), .m_bresp(x5_brsp), .m_bvalid(x5_bv), .m_bready(m_bready),
        .m_arid(pm_arid), .m_araddr(pm_araddr), .m_arlen(pm_arlen), .m_arsize(pm_arsize),
        .m_arburst(pm_arburst), .m_arlock(pm_arlock), .m_arcache(pm_arcache), .m_arprot(pm_arprot),
        .m_arqos(pm_arqos), .m_arvalid(m_arvalid), .m_arready(x5_arr),
        .m_rid(x5_rid), .m_rdata(x5_rd), .m_rresp(x5_rrsp), .m_rlast(x5_rl), .m_rvalid(x5_rv), .m_rready(m_rready),
        .s_awid(s5_awid), .s_awaddr(s5_awa), .s_awlen(s5_awl), .s_awsize(s5_aws),
        .s_awburst(s5_awb), .s_awlock(s5_awlo), .s_awcache(s5_awc), .s_awprot(s5_awp),
        .s_awvalid(s5_awv), .s_awready(s5_awr),
        .s_wdata(s5_wd), .s_wstrb(s5_ws), .s_wlast(s5_wl), .s_wvalid(s5_wv), .s_wready(s5_wr),
        .s_bid(s5_bid), .s_bresp(s5_brsp), .s_bvalid(s5_bv), .s_bready(s5_br),
        .s_arid(s5_arid), .s_araddr(s5_ara), .s_arlen(s5_arl), .s_arsize(s5_ars),
        .s_arburst(s5_arb), .s_arlock(s5_arlo), .s_arcache(s5_arc), .s_arprot(s5_arp),
        .s_arvalid(s5_arv), .s_arready(s5_arr),
        .s_rid(s5_rid), .s_rdata(s5_rd), .s_rresp(s5_rrsp), .s_rlast(s5_rl), .s_rvalid(s5_rv), .s_rready(s5_rr)
    );

    // -------------------------------------------------------------------------
    // 2. axi_boot_rom (stalled RREADY/AWVALID/WVALID + walking-1 ARADDR)
    // -------------------------------------------------------------------------
    reg  [3:0]  br_awid = 0, br_arid = 0, br_wstrb = 4'hF, br_awc = 0, br_arc = 0;
    reg  [31:0] br_awa = 0, br_ara = 0, br_wd = 0;
    reg  [7:0]  br_awl = 0, br_arl = 0;
    reg         br_awv = 0, br_wv = 0, br_wl = 1, br_br = 1, br_arv = 0, br_rr = 1;
    wire        br_awr, br_wr, br_bv, br_arr, br_rv, br_rl;
    wire [3:0]  br_bid, br_rid; wire [1:0] br_brsp, br_rrsp; wire [31:0] br_rd;

    axi_boot_rom u_brom (
        .clk(clk), .rst_n(rst_n),
        .s_awid(br_awid), .s_awaddr(br_awa), .s_awlen(br_awl), .s_awsize(3'd2), .s_awburst(2'd1), .s_awlock(2'd0), .s_awcache(br_awc), .s_awprot(3'd0), .s_awvalid(br_awv), .s_awready(br_awr),
        .s_wdata(br_wd), .s_wstrb(br_wstrb), .s_wlast(br_wl), .s_wvalid(br_wv), .s_wready(br_wr),
        .s_bid(br_bid), .s_bresp(br_brsp), .s_bvalid(br_bv), .s_bready(br_br),
        .s_arid(br_arid), .s_araddr(br_ara), .s_arlen(br_arl), .s_arsize(3'd2), .s_arburst(2'd1), .s_arlock(2'd0), .s_arcache(br_arc), .s_arprot(3'd0), .s_arvalid(br_arv), .s_arready(br_arr),
        .s_rid(br_rid), .s_rdata(br_rd), .s_rresp(br_rrsp), .s_rlast(br_rl), .s_rvalid(br_rv), .s_rready(br_rr)
    );

    integer i, m, s, k;
    localparam logic [31:0] SLV_BASE [0:5] = '{
        32'h0000_0000, // S0 boot
        32'h0400_0000, // S1 apb
        32'h0800_0000, // S2 sram/ddr
        32'h1000_0000, // S3 flash
        32'h1FC0_0000, // S4 bootrom
        32'h0300_0000  // DECERR unmapped
    };

    initial begin
        for (m = 0; m < N_M5; m = m + 1) begin
            m_awid[m] = m[3:0]; m_arid[m] = m[3:0];
            m_awaddr[m] = SLV_BASE[m]; m_araddr[m] = SLV_BASE[m];
            m_awlen[m] = 0; m_arlen[m] = 0;
            m_awsize[m] = 3'd2; m_arsize[m] = 3'd2;
            m_awburst[m] = 2'd1; m_arburst[m] = 2'd1;
            m_awlock[m] = 0; m_arlock[m] = 0;
            m_awcache[m] = 0; m_arcache[m] = 0;
            m_awprot[m] = 0; m_arprot[m] = 0;
            m_awqos[m] = m[3:0]; m_arqos[m] = m[3:0];
            m_wdata[m] = 0; m_wstrb[m] = 4'hF;
        end
        rst_n = 0; repeat(5) @(posedge clk); rst_n = 1; repeat(2) @(posedge clk);

        // Phase 1: Walking-1/0 across all 5 masters (port & internal toggle closure)
        for (i = 0; i < 32; i = i + 1) begin
            @(negedge clk);
            for (m = 0; m < N_M5; m = m + 1) begin
                m_awid[m]    = (i[3:0] ^ m[3:0]);
                m_arid[m]    = (i[3:0] ^ m[3:0]);
                m_awaddr[m]  = SLV_BASE[2] | (32'h1 << (i % 16));
                m_araddr[m]  = SLV_BASE[2] | (32'h1 << (i % 16));
                m_wdata[m]   = (32'h1 << i);
                m_awqos[m]   = (15 - ((i + m) & 15));
                m_arqos[m]   = ((i + m) & 15);
                m_awlen[m]   = i[2:0];
                m_arlen[m]   = i[2:0];
                m_awcache[m] = i[3:0];
                m_arcache[m] = i[3:0];
                m_awprot[m]  = i[2:0];
                m_arprot[m]  = i[2:0];
                m_wstrb[m]   = (4'h1 << (i & 3)) | 4'h8;
            end
            m_arvalid = 5'h1F;
            s5_arr = 5'h1F;
            @(posedge clk);
            @(negedge clk); m_arvalid = 5'd0;
            // Reply from S2
            for (k = 0; k < 5; k = k + 1) begin
                s5_rv[2] = 1'b1; s5_rl[2] = 1'b1; s5_rid[2*IDW+:IDW] = s5_arid[2*IDW+:IDW];
                s5_rd[2*DW+:DW] = (32'h1 << i) ^ 32'hFFFF_FFFF;
                s5_rrsp[2*2+:2] = (i[0]) ? 2'b10 : 2'b00;
                @(posedge clk);
            end
            @(negedge clk); s5_rv = 0; s5_rl = 0;
        end

        // Phase 2: All 5 masters contend on EACH slave (0..4 + DECERR), forcing rg!=gm, wg!=gm, m_enable toggles, s_ready=0
        for (s = 0; s < 6; s = s + 1) begin
            @(negedge clk);
            for (m = 0; m < N_M5; m = m + 1) begin
                m_araddr[m] = SLV_BASE[s] | (m << 4);
                m_awaddr[m] = SLV_BASE[s] | (m << 4);
                m_arlen[m]  = 8'd0; m_awlen[m] = 8'd0;
                m_arqos[m]  = (m == (s % 5)) ? 4'hF : 4'h1;
                m_awqos[m]  = (m == (s % 5)) ? 4'hF : 4'h1;
                m_arid[m]   = m[3:0]; m_awid[m] = m[3:0];
            end
            // Disable master 1 transiently while valid, stall slave ready
            m_en = 5'b11101;
            m_arvalid = 5'h1F; m_awvalid = 5'h1F;
            s5_arr = 5'd0; s5_awr = 5'd0;
            repeat(2) @(posedge clk);
            @(negedge clk); m_en = 5'h1F; s5_arr = 5'h1F; s5_awr = 5'h1F;
            repeat(8) @(posedge clk);
            @(negedge clk); m_arvalid = 5'd0; m_awvalid = 5'd0;
            // Drive W beats
            m_wvalid = 5'h1F; m_wlast = 5'h1F;
            repeat(8) @(posedge clk);
            @(negedge clk); m_wvalid = 5'd0; m_wlast = 5'd0;
            // Drain all pending R/B responses with backpressure toggles
            for (k = 0; k < 12; k = k + 1) begin
                @(negedge clk);
                m_rready = k[0] ? 5'h00 : 5'h1F;
                m_bready = k[0] ? 5'h00 : 5'h1F;
                if (s < 5) begin
                    s5_rv[s] = 1'b1; s5_rl[s] = 1'b1; s5_rid[s*IDW+:IDW] = s5_arid[s*IDW+:IDW]; s5_rd[s*DW+:DW] = 32'hA5A5_5A5A;
                    s5_bv[s] = 1'b1; s5_bid[s*IDW+:IDW] = s5_awid[s*IDW+:IDW];
                end
                @(posedge clk);
            end
            @(negedge clk); s5_rv = 0; s5_rl = 0; s5_bv = 0; m_rready = 5'h1F; m_bready = 5'h1F;
            repeat(3) @(posedge clk);
        end

        // Phase 2b: Isolated DECERR Read (rd_decerr=2'b10) and Write (wr_decerr=2'b01) on master 0
        // Drain any leftover pending responses first
        m_arvalid = 5'd0; m_awvalid = 5'd0; m_wvalid = 5'd0; m_wlast = 5'd0;
        m_rready = 5'h1F; m_bready = 5'h1F;
        repeat(16) @(posedge clk);
        // Standalone Read DECERR: wait until accepted, then sample dec_rvalid while dec_bvalid==0
        @(negedge clk);
        m_araddr[0] = 32'h5000_0000; m_arid[0] = 4'd1; m_arlen[0] = 8'd0; m_arvalid[0] = 1'b1; m_rready[0] = 1'b0;
        k = 0; while (!x5_arr[0] && k < 20) begin @(posedge clk); k = k + 1; end
        @(posedge clk);
        @(negedge clk); m_arvalid[0] = 1'b0;
        repeat(3) @(posedge clk); // cov_fabric_xbar samples dec_rvalid=1, dec_bvalid=0
        @(negedge clk); m_rready[0] = 1'b1;
        repeat(4) @(posedge clk);
        // Standalone Write DECERR: wait until AW+W accepted, then sample dec_bvalid while dec_rvalid==0
        @(negedge clk);
        m_awaddr[0] = 32'h5000_0000; m_awid[0] = 4'd2; m_awlen[0] = 8'd0; m_awvalid[0] = 1'b1; m_bready[0] = 1'b0;
        k = 0; while (!x5_awr[0] && k < 20) begin @(posedge clk); k = k + 1; end
        @(posedge clk);
        @(negedge clk); m_awvalid[0] = 1'b0; m_wdata[0] = 32'hDEAD_BEEF; m_wstrb[0] = 4'hF; m_wlast[0] = 1'b1; m_wvalid[0] = 1'b1;
        k = 0; while (!x5_wr[0] && k < 20) begin @(posedge clk); k = k + 1; end
        @(posedge clk);
        @(negedge clk); m_wvalid[0] = 1'b0; m_wlast[0] = 1'b0;
        repeat(3) @(posedge clk); // cov_fabric_xbar samples dec_bvalid=1, dec_rvalid=0
        @(negedge clk); m_bready[0] = 1'b1;
        repeat(4) @(posedge clk);
        // Standalone AW backpressure only (aw_bp = 2'b01, ar=0, aw=1, awready=0)
        @(negedge clk);
        m_arvalid = 5'd0; m_awaddr[0] = SLV_BASE[2]; m_awvalid[0] = 1'b1; s5_awr = 5'd0;
        repeat(3) @(posedge clk);
        @(negedge clk); s5_awr = 5'h1F;
        k = 0; while (!x5_awr[0] && k < 20) begin @(posedge clk); k = k + 1; end
        @(posedge clk);
        @(negedge clk); m_awvalid[0] = 1'b0; m_wvalid[0] = 1'b1; m_wlast[0] = 1'b1;
        @(posedge clk); @(negedge clk); m_wvalid[0] = 1'b0; m_wlast[0] = 1'b0;
        @(negedge clk); s5_bv[2] = 1'b1; s5_bid[2*IDW+:IDW] = s5_awid[2*IDW+:IDW]; @(posedge clk);
        @(negedge clk); s5_bv[2] = 1'b0; repeat(4) @(posedge clk);

        // Phase 3: Simultaneous multi-slave R and B responses to master 0 (hits r_sel_s != gs & b_sel_s != gs + DECERR collision)
        for (m = 0; m < N_M5; m = m + 1) begin
            @(negedge clk);
            // Send 1 read + 1 write from master m to EACH of S0..S4 + DECERR
            for (s = 0; s < 6; s = s + 1) begin
                m_araddr[m] = SLV_BASE[s] | (s << 4);
                m_awaddr[m] = SLV_BASE[s] | (s << 4);
                m_arid[m] = s[3:0]; m_awid[m] = s[3:0];
                m_arvalid[m] = 1'b1; m_awvalid[m] = 1'b1;
                @(posedge clk);
                @(negedge clk);
                m_arvalid[m] = 1'b0; m_awvalid[m] = 1'b0;
                m_wvalid[m] = 1'b1; m_wlast[m] = 1'b1;
                @(posedge clk);
                @(negedge clk);
                m_wvalid[m] = 1'b0; m_wlast[m] = 1'b0;
            end
            // Assert all 5 slave RVALID and BVALID at once while DECERR is also waiting!
            for (k = 0; k < 12; k = k + 1) begin
                @(negedge clk);
                m_rready[m] = (k >= 2);
                m_bready[m] = (k >= 2);
                s5_rv = 5'h1F; s5_rl = 5'h1F;
                s5_bv = 5'h1F;
                for (s = 0; s < 5; s = s + 1) begin
                    s5_rid[s*IDW+:IDW] = s[3:0];
                    s5_bid[s*IDW+:IDW] = s[3:0];
                    s5_rd[s*DW+:DW]   = 32'h5A5A_A5A5 ^ (s << 16);
                end
                @(posedge clk);
            end
            @(negedge clk); s5_rv = 0; s5_rl = 0; s5_bv = 0; m_rready = 5'h1F; m_bready = 5'h1F;
        end

        // Phase 4: axi_boot_rom handshakes + walking-1 reads + write rejections
        @(negedge clk);
        br_awv = 1; br_wv = 0; br_br = 0; br_awa = 32'h1FC0_0000; @(posedge clk);
        @(negedge clk); br_awv = 0; br_wv = 1; br_wd = 32'h5555_AAAA; @(posedge clk);
        @(negedge clk); br_wv = 0; repeat(2) @(posedge clk);
        @(negedge clk); br_br = 1; @(posedge clk);
        for (i = 0; i < 16; i = i + 1) begin
            @(negedge clk); br_ara = 32'h1FC0_0000 | ((32'h1 << i) & 32'h0FFC);
            br_arl = 8'd0; br_arv = 1; br_rr = 0;
            @(posedge clk);
            @(negedge clk); br_arv = 0; @(posedge clk);
            @(negedge clk); br_rr = 1; repeat(3) @(posedge clk);
        end

        $display("REGRESSION_TEST_SUCCESS tb_wave_e_xbar_cov");
        $finish;
    end
endmodule
