`timescale 1ns/1ps

module tb_cache_subsystem_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    integer errors = 0;

    // Helper 32-bit word backing memory (indexed by addr[15:2])
    reg [31:0] mem_dc   [0:16383];
    reg [31:0] mem_ic   [0:16383];
    reg [31:0] mem_l2   [0:16383];
    reg [31:0] mem_cm0  [0:16383];
    reg [31:0] mem_cm1  [0:16383];
    integer mi;
    initial begin
        for (mi = 0; mi < 16384; mi = mi + 1) begin
            mem_dc[mi]  = 32'h1000_0000 ^ (mi * 32'h0101_0101);
            mem_ic[mi]  = 32'h2000_0000 ^ (mi * 32'h0101_0101);
            mem_l2[mi]  = 32'h3000_0000 ^ (mi * 32'h0101_0101);
            mem_cm0[mi] = 32'h4000_0000 ^ (mi * 32'h0101_0101);
            mem_cm1[mi] = 32'h5000_0000 ^ (mi * 32'h0101_0101);
        end
    end

    // =========================================================================
    // 1. dcache (ENABLE_COHERENCY=1, ENABLE_LEGACY_ADDR_HEURISTIC=1)
    // =========================================================================
    reg         dc_rst_n = 1'b0;
    reg         dc_req = 1'b0, dc_we = 1'b0, dc_unc = 1'b0;
    reg  [31:0] dc_addr = 32'd0, dc_wdata = 32'd0;
    reg  [3:0]  dc_be = 4'hF;
    wire [31:0] dc_rdata, dc_tag_rdata, dc_coh_st_addr;
    wire        dc_aok, dc_dok, dc_berr, dc_cerr, dc_c_rdy, dc_c_done, dc_c_err, dc_coh_st_v;
    reg         dc_c_val = 1'b0;
    reg  [4:0]  dc_c_op = 5'd0;
    reg  [31:0] dc_c_addr = 32'd0, dc_c_tw = 32'd0;
    reg         dc_snoop_v = 1'b0;
    reg  [31:0] dc_snoop_addr = 32'd0;

    wire [3:0]  dc_awid, dc_wstrb, dc_awcache, dc_arid, dc_arcache;
    wire [31:0] dc_awaddr, dc_wdata_ax, dc_araddr;
    wire [7:0]  dc_awlen, dc_arlen;
    wire [2:0]  dc_awsize, dc_awprot, dc_arsize, dc_arprot;
    wire [1:0]  dc_awburst, dc_awlock, dc_arburst, dc_arlock;
    wire        dc_awvalid, dc_wlast, dc_wvalid, dc_bready, dc_arvalid, dc_rready;

    reg         dc_awready = 1'b1, dc_wready = 1'b1, dc_bvalid = 1'b0;
    reg  [1:0]  dc_bresp = 2'b00;
    reg         dc_inject_bresp_err = 1'b0, dc_hold_ax = 1'b0, dc_hold_b = 1'b0, dc_inject_rresp_err = 1'b0;
    reg         dc_snoop_on_refill = 1'b0;
    reg         dc_arready = 1'b1, dc_rvalid = 1'b0, dc_rlast = 1'b0;
    reg  [31:0] dc_rdata_ax = 32'd0;
    reg  [1:0]  dc_rresp = 2'b00;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1)) u_dc (
        .clk(clk), .rst_n(dc_rst_n),
        .cpu_req(dc_req), .cpu_we(dc_we), .cpu_addr(dc_addr), .cpu_wdata(dc_wdata), .cpu_be(dc_be),
        .cpu_uncacheable(dc_unc), .cpu_rdata(dc_rdata), .cpu_addr_ok(dc_aok), .cpu_data_ok(dc_dok),
        .cpu_bus_error(dc_berr), .cpu_cache_error(dc_cerr),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'd0), .sim_parity_inject_index(6'd0),
        .cache_op_valid(dc_c_val), .cache_op(dc_c_op), .cache_op_addr(dc_c_addr),
        .cache_op_ready(dc_c_rdy), .cache_op_done(dc_c_done), .cache_op_error(dc_c_err),
        .cache_tag_wdata(dc_c_tw), .cache_tag_rdata(dc_tag_rdata),
        .awid(dc_awid), .awaddr(dc_awaddr), .awlen(dc_awlen), .awsize(dc_awsize), .awburst(dc_awburst),
        .awlock(dc_awlock), .awcache(dc_awcache), .awprot(dc_awprot), .awvalid(dc_awvalid), .awready(dc_awready && !dc_hold_ax),
        .wdata(dc_wdata_ax), .wstrb(dc_wstrb), .wlast(dc_wlast), .wvalid(dc_wvalid), .wready(dc_wready && !dc_hold_ax),
        .bid(dc_awid), .bresp(dc_bresp), .bvalid(dc_bvalid), .bready(dc_bready),
        .arid(dc_arid), .araddr(dc_araddr), .arlen(dc_arlen), .arsize(dc_arsize), .arburst(dc_arburst),
        .arlock(dc_arlock), .arcache(dc_arcache), .arprot(dc_arprot), .arvalid(dc_arvalid), .arready(dc_arready && !dc_hold_ax),
        .rid(dc_arid), .rdata(dc_rdata_ax), .rresp(dc_rresp), .rlast(dc_rlast), .rvalid(dc_rvalid), .rready(dc_rready),
        .coh_store_valid(dc_coh_st_v), .coh_store_addr(dc_coh_st_addr),
        .coh_snoop_valid(dc_snoop_v), .coh_snoop_addr(dc_snoop_addr)
    );

    // Responder for u_dc
    reg        dc_ax_w_act = 0, dc_ax_r_act = 0, dc_ax_b_pend = 0;
    reg [31:0] dc_ax_waddr = 0, dc_ax_raddr = 0;
    reg [7:0]  dc_ax_rlen = 0, dc_ax_rcnt = 0;
    always @(posedge clk or negedge dc_rst_n) begin
        if (!dc_rst_n) begin
            dc_ax_w_act <= 0; dc_ax_r_act <= 0; dc_ax_b_pend <= 0; dc_bvalid <= 0; dc_rvalid <= 0; dc_rlast <= 0; dc_snoop_v <= 0;
        end else begin
            dc_snoop_v <= 1'b0;
            if (dc_bvalid && dc_bready) dc_bvalid <= 0;
            if (dc_ax_b_pend && !dc_hold_b && !dc_bvalid) begin
                dc_ax_b_pend <= 0; dc_bvalid <= 1'b1;
                dc_bresp <= dc_inject_bresp_err ? 2'b10 : 2'b00;
            end
            if (!dc_hold_ax) begin
                if (dc_awvalid && dc_awready) begin
                    dc_ax_w_act <= 1'b1; dc_ax_waddr <= dc_awaddr;
                end
                if (dc_wvalid && dc_wready) begin
                    if (dc_wstrb[0]) mem_dc[dc_ax_waddr[15:2]][7:0]   <= dc_wdata_ax[7:0];
                    if (dc_wstrb[1]) mem_dc[dc_ax_waddr[15:2]][15:8]  <= dc_wdata_ax[15:8];
                    if (dc_wstrb[2]) mem_dc[dc_ax_waddr[15:2]][23:16] <= dc_wdata_ax[23:16];
                    if (dc_wstrb[3]) mem_dc[dc_ax_waddr[15:2]][31:24] <= dc_wdata_ax[31:24];
                    dc_ax_waddr <= dc_ax_waddr + 32'd4;
                    if (dc_wlast) begin
                        dc_ax_w_act <= 0;
                        if (!dc_hold_b) begin
                            dc_bvalid <= 1'b1;
                            dc_bresp <= dc_inject_bresp_err ? 2'b10 : 2'b00;
                        end else begin
                            dc_ax_b_pend <= 1'b1;
                        end
                    end
                end
                if (dc_arvalid && dc_arready) begin
                    dc_ax_r_act <= 1'b1; dc_ax_raddr <= dc_araddr; dc_ax_rlen <= dc_arlen; dc_ax_rcnt <= 0;
                    dc_rvalid <= 1'b1; dc_rdata_ax <= mem_dc[dc_araddr[15:2]];
                    dc_rlast <= (dc_arlen == 8'd0); dc_rresp <= dc_inject_rresp_err ? 2'b10 : 2'b00;
                    if (dc_snoop_on_refill) begin dc_snoop_v <= 1'b1; dc_snoop_addr <= dc_araddr; end
                end else if (dc_rvalid && dc_rready) begin
                    if (dc_ax_rcnt == dc_ax_rlen) begin
                        dc_rvalid <= 0; dc_rlast <= 0; dc_ax_r_act <= 0;
                    end else begin
                        dc_ax_rcnt <= dc_ax_rcnt + 1'b1;
                        dc_rdata_ax <= mem_dc[(dc_ax_raddr[15:2]) + dc_ax_rcnt + 1'b1];
                        dc_rlast <= ((dc_ax_rcnt + 1'b1) == dc_ax_rlen);
                        dc_rresp <= dc_inject_rresp_err ? 2'b10 : 2'b00;
                    end
                end
            end
        end
    end

    // =========================================================================
    // 2. icache
    // =========================================================================
    reg         ic_rst_n = 1'b0, ic_req = 1'b0, ic_unc = 1'b0, ic_flush = 1'b0;
    reg  [31:0] ic_addr = 32'd0;
    wire [31:0] ic_rdata, ic_tag_rdata;
    wire        ic_aok, ic_dok, ic_berr, ic_cerr, ic_c_rdy, ic_c_done, ic_c_err;
    reg         ic_c_val = 1'b0;
    reg  [4:0]  ic_c_op = 5'd0;
    reg  [31:0] ic_c_addr = 32'd0, ic_c_tw = 32'd0;
    wire [3:0]  ic_arid, ic_arcache;
    wire [31:0] ic_araddr;
    wire [7:0]  ic_arlen;
    wire [2:0]  ic_arsize, ic_arprot;
    wire [1:0]  ic_arburst, ic_arlock;
    wire        ic_arvalid, ic_rready;
    reg         ic_hold_ar = 1'b0, ic_hold_r = 1'b0, ic_inject_err = 1'b0;
    reg         ic_rvalid = 1'b0, ic_rlast = 1'b0;
    reg  [31:0] ic_rdata_ax = 32'd0;
    reg  [1:0]  ic_rresp = 2'b00;

    icache u_ic (
        .clk(clk), .rst_n(ic_rst_n),
        .cpu_req(ic_req), .cpu_addr(ic_addr), .cpu_uncacheable(ic_unc),
        .cpu_rdata(ic_rdata), .cpu_addr_ok(ic_aok), .cpu_data_ok(ic_dok),
        .cpu_bus_error(ic_berr), .cpu_cache_error(ic_cerr),
        .cache_op_valid(ic_c_val), .cache_op(ic_c_op), .cache_op_addr(ic_c_addr),
        .cache_op_ready(ic_c_rdy), .cache_op_done(ic_c_done), .cache_op_error(ic_c_err),
        .cache_tag_wdata(ic_c_tw), .cache_tag_rdata(ic_tag_rdata),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'd0), .sim_parity_inject_index(6'd0),
        .arid(ic_arid), .araddr(ic_araddr), .arlen(ic_arlen), .arsize(ic_arsize), .arburst(ic_arburst),
        .arlock(ic_arlock), .arcache(ic_arcache), .arprot(ic_arprot), .arvalid(ic_arvalid), .arready(!ic_hold_ar),
        .rid(ic_arid), .rdata(ic_rdata_ax), .rresp(ic_rresp), .rlast(ic_rlast), .rvalid(ic_rvalid), .rready(ic_rready),
        .flush(ic_flush)
    );

    reg [31:0] ic_ax_raddr = 0; reg [7:0] ic_ax_rlen = 0, ic_ax_rcnt = 0;
    reg        ic_ax_pending = 0;
    always @(posedge clk or negedge ic_rst_n) begin
        if (!ic_rst_n) begin
            ic_rvalid <= 0; ic_rlast <= 0; ic_ax_pending <= 0;
        end else begin
            if (ic_arvalid && !ic_hold_ar) begin
                ic_ax_raddr <= ic_araddr; ic_ax_rlen <= ic_arlen; ic_ax_rcnt <= 0; ic_ax_pending <= 1'b1;
                if (!ic_hold_r) begin
                    ic_rvalid <= 1'b1; ic_rdata_ax <= mem_ic[ic_araddr[15:2]];
                    ic_rlast <= (ic_arlen == 8'd0); ic_rresp <= ic_inject_err ? 2'b10 : 2'b00;
                    ic_ax_pending <= 0;
                end
            end else if (ic_ax_pending && !ic_hold_r && !ic_rvalid) begin
                ic_rvalid <= 1'b1; ic_rdata_ax <= mem_ic[ic_ax_raddr[15:2]];
                ic_rlast <= (ic_ax_rlen == 8'd0); ic_rresp <= ic_inject_err ? 2'b10 : 2'b00;
                ic_ax_pending <= 0;
            end else if (ic_rvalid && ic_rready) begin
                if (ic_ax_rcnt == ic_ax_rlen) begin
                    ic_rvalid <= 0; ic_rlast <= 0;
                end else if (!ic_hold_r) begin
                    ic_ax_rcnt <= ic_ax_rcnt + 1'b1;
                    ic_rdata_ax <= mem_ic[(ic_ax_raddr[15:2]) + ic_ax_rcnt + 1'b1];
                    ic_rlast <= ((ic_ax_rcnt + 1'b1) == ic_ax_rlen);
                    ic_rresp <= ic_inject_err ? 2'b10 : 2'b00;
                end
            end
        end
    end

    // =========================================================================
    // 3. l2_cache_wt (SIZE_BYTES=1024, LINE_BYTES=32)
    // =========================================================================
    reg         l2_rst_n = 1'b0;
    reg  [3:0]  l2_s_awid = 0, l2_s_arid = 0, l2_s_wstrb = 4'hF, l2_s_awcache = 4'hF, l2_s_arcache = 4'hF;
    reg  [31:0] l2_s_awaddr = 0, l2_s_araddr = 0, l2_s_wdata = 0;
    reg  [7:0]  l2_s_awlen = 0, l2_s_arlen = 0;
    reg         l2_s_awvalid = 0, l2_s_wlast = 1, l2_s_wvalid = 0, l2_s_bready = 1;
    reg         l2_s_arvalid = 0, l2_s_rready = 1;
    wire        l2_s_awready, l2_s_wready, l2_s_bvalid, l2_s_arready, l2_s_rlast, l2_s_rvalid;
    wire [3:0]  l2_s_bid, l2_s_rid, l2_m_awid, l2_m_wstrb, l2_m_arid;
    wire [1:0]  l2_s_bresp, l2_s_rresp, l2_m_awburst, l2_m_arburst;
    wire [31:0] l2_s_rdata, l2_m_awaddr, l2_m_wdata, l2_m_araddr;
    wire [7:0]  l2_m_awlen, l2_m_arlen;
    wire [2:0]  l2_m_awsize, l2_m_arsize;
    wire        l2_m_awvalid, l2_m_wlast, l2_m_wvalid, l2_m_bready, l2_m_arvalid, l2_m_rready;
    reg         l2_hold_aw = 0, l2_hold_w = 0, l2_hold_b = 0, l2_hold_ar = 0, l2_inj_rerr = 0, l2_inj_berr = 0;
    reg         l2_m_bvalid = 0, l2_m_rvalid = 0, l2_m_rlast = 0;
    reg  [3:0]  l2_m_bid = 0, l2_m_rid = 0;
    reg  [1:0]  l2_m_bresp = 0, l2_m_rresp = 0;
    reg  [31:0] l2_m_rdata = 0;
    reg         l2_snoop_v = 0; reg [31:0] l2_snoop_addr = 0;
    wire        l2_snoop_ack, l2_snoop_hit;

    l2_cache_wt #(.SIZE_BYTES(1024), .LINE_BYTES(32)) u_l2 (
        .clk(clk), .rst_n(l2_rst_n),
        .s_awid(l2_s_awid), .s_awaddr(l2_s_awaddr), .s_awlen(l2_s_awlen), .s_awsize(3'b010), .s_awburst(2'b01),
        .s_awcache(l2_s_awcache), .s_awvalid(l2_s_awvalid), .s_awready(l2_s_awready),
        .s_wdata(l2_s_wdata), .s_wstrb(l2_s_wstrb), .s_wlast(l2_s_wlast), .s_wvalid(l2_s_wvalid), .s_wready(l2_s_wready),
        .s_bid(l2_s_bid), .s_bresp(l2_s_bresp), .s_bvalid(l2_s_bvalid), .s_bready(l2_s_bready),
        .s_arid(l2_s_arid), .s_araddr(l2_s_araddr), .s_arlen(l2_s_arlen), .s_arsize(3'b010), .s_arburst(2'b01),
        .s_arcache(l2_s_arcache), .s_arvalid(l2_s_arvalid), .s_arready(l2_s_arready),
        .s_rid(l2_s_rid), .s_rdata(l2_s_rdata), .s_rresp(l2_s_rresp), .s_rlast(l2_s_rlast), .s_rvalid(l2_s_rvalid), .s_rready(l2_s_rready),
        .m_awid(l2_m_awid), .m_awaddr(l2_m_awaddr), .m_awlen(l2_m_awlen), .m_awsize(l2_m_awsize), .m_awburst(l2_m_awburst),
        .m_awvalid(l2_m_awvalid), .m_awready(!l2_hold_aw),
        .m_wdata(l2_m_wdata), .m_wstrb(l2_m_wstrb), .m_wlast(l2_m_wlast), .m_wvalid(l2_m_wvalid), .m_wready(!l2_hold_w),
        .m_bid(l2_m_bid), .m_bresp(l2_m_bresp), .m_bvalid(l2_m_bvalid), .m_bready(l2_m_bready),
        .m_arid(l2_m_arid), .m_araddr(l2_m_araddr), .m_arlen(l2_m_arlen), .m_arsize(l2_m_arsize), .m_arburst(l2_m_arburst),
        .m_arvalid(l2_m_arvalid), .m_arready(!l2_hold_ar),
        .m_rid(l2_m_rid), .m_rdata(l2_m_rdata), .m_rresp(l2_m_rresp), .m_rlast(l2_m_rlast), .m_rvalid(l2_m_rvalid), .m_rready(l2_m_rready),
        .snoop_addr(l2_snoop_addr), .snoop_valid(l2_snoop_v), .snoop_ack(l2_snoop_ack), .snoop_hit(l2_snoop_hit)
    );

    reg [31:0] l2_waddr = 0, l2_raddr = 0; reg [7:0] l2_rlen = 0, l2_rcnt = 0;
    always @(posedge clk or negedge l2_rst_n) begin
        if (!l2_rst_n) begin
            l2_m_bvalid <= 0; l2_m_rvalid <= 0; l2_m_rlast <= 0;
        end else begin
            if (l2_m_bvalid && l2_m_bready) l2_m_bvalid <= 0;
            if (l2_m_awvalid && !l2_hold_aw) begin l2_waddr <= l2_m_awaddr; l2_m_bid <= l2_m_awid; end
            if (l2_m_wvalid && !l2_hold_w) begin
                if (l2_m_wstrb[0]) mem_l2[l2_waddr[15:2]][7:0]   <= l2_m_wdata[7:0];
                if (l2_m_wstrb[1]) mem_l2[l2_waddr[15:2]][15:8]  <= l2_m_wdata[15:8];
                if (l2_m_wstrb[2]) mem_l2[l2_waddr[15:2]][23:16] <= l2_m_wdata[23:16];
                if (l2_m_wstrb[3]) mem_l2[l2_waddr[15:2]][31:24] <= l2_m_wdata[31:24];
                l2_waddr <= l2_waddr + 32'd4;
                if (l2_m_wlast && !l2_hold_b) begin l2_m_bvalid <= 1'b1; l2_m_bresp <= l2_inj_berr ? 2'b10 : 2'b00; end
            end
            if (l2_m_arvalid && !l2_hold_ar) begin
                l2_raddr <= l2_m_araddr; l2_rlen <= l2_m_arlen; l2_rcnt <= 0; l2_m_rid <= l2_m_arid;
                l2_m_rvalid <= 1'b1; l2_m_rdata <= mem_l2[l2_m_araddr[15:2]];
                l2_m_rlast <= (l2_m_arlen == 8'd0); l2_m_rresp <= l2_inj_rerr ? 2'b10 : 2'b00;
            end else if (l2_m_rvalid && l2_m_rready) begin
                if (l2_rcnt == l2_rlen) begin l2_m_rvalid <= 0; l2_m_rlast <= 0; end
                else begin
                    l2_rcnt <= l2_rcnt + 1'b1;
                    l2_m_rdata <= mem_l2[(l2_raddr[15:2]) + l2_rcnt + 1'b1];
                    l2_m_rlast <= ((l2_rcnt + 1'b1) == l2_rlen);
                    l2_m_rresp <= l2_inj_rerr ? 2'b10 : 2'b00;
                end
            end
        end
    end

    // =========================================================================
    // 4. l1_cache_nb (WT=1 & WT=0) + l1_cache_nb_axi_bridge
    // =========================================================================
    reg         nb_rst_n = 1'b0;
    // 4a. Direct l1_cache_nb WB+COH (hits lines 249, 319-321 dirty snoop + 385-387 fallback maint)
    reg         nbw_cpu_v = 0, nbw_cpu_we = 0, nbw_mv = 0, nbw_rsp_rdy = 1, nbw_mreq_rdy = 1, nbw_mrsp_v = 0, nbw_mrsp_err = 0, nbw_snp_v = 0;
    reg  [3:0]  nbw_id = 0, nbw_be = 4'hF;
    reg  [4:0]  nbw_mop = 0;
    reg  [31:0] nbw_addr = 0, nbw_wdata = 0, nbw_maddr = 0, nbw_mtw = 0, nbw_mrsp_addr = 0, nbw_snp_addr = 0;
    reg [255:0] nbw_mrsp_data = 0;
    wire [31:0] nbw_tag_rd, nbw_rsp_data, nbw_mreq_addr, nbw_coh_st_a;
    wire        nbw_mrdy, nbw_mdone, nbw_merr, nbw_crdy, nbw_rsp_v, nbw_rsp_err, nbw_mreq_v, nbw_mreq_we, nbw_coh_st_v;
    wire [3:0]  nbw_rsp_id, nbw_mocc, nbw_wbocc;
    wire [255:0] nbw_mreq_wdata;

    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4), .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(1'b0)) u_l1_wb (
        .clk(clk), .rst_n(nb_rst_n),
        .cpu_valid(nbw_cpu_v), .cpu_we(nbw_cpu_we), .cpu_id(nbw_id), .cpu_addr(nbw_addr), .cpu_wdata(nbw_wdata), .cpu_be(nbw_be),
        .cache_maint_invalidate(nbw_mv), .cache_maint_op(nbw_mop), .cache_maint_addr(nbw_maddr), .cache_tag_wdata(nbw_mtw),
        .cache_tag_rdata(nbw_tag_rd), .cache_maint_ready(nbw_mrdy), .cache_maint_done(nbw_mdone), .cache_maint_error(nbw_merr),
        .cpu_ready(nbw_crdy), .rsp_valid(nbw_rsp_v), .rsp_id(nbw_rsp_id), .rsp_rdata(nbw_rsp_data), .rsp_error(nbw_rsp_err), .rsp_ready(nbw_rsp_rdy),
        .mem_req_valid(nbw_mreq_v), .mem_req_we(nbw_mreq_we), .mem_req_addr(nbw_mreq_addr), .mem_req_wdata(nbw_mreq_wdata), .mem_req_ready(nbw_mreq_rdy),
        .mem_rsp_valid(nbw_mrsp_v), .mem_rsp_addr(nbw_mrsp_addr), .mem_rsp_data(nbw_mrsp_data), .mem_rsp_error(nbw_mrsp_err),
        .mshr_occupancy(nbw_mocc), .wb_occupancy(nbw_wbocc),
        .coh_snoop_valid(nbw_snp_v), .coh_snoop_addr(nbw_snp_addr), .coh_store_valid(nbw_coh_st_v), .coh_store_addr(nbw_coh_st_a)
    );

    // 4b. Direct l1_cache_nb WT+COH (hits lines 500, 507-509, 525-526 secondary store merge)
    reg         nbt_cpu_v = 0, nbt_cpu_we = 0, nbt_mv = 0, nbt_rsp_rdy = 1, nbt_mreq_rdy = 1, nbt_mrsp_v = 0, nbt_mrsp_err = 0, nbt_snp_v = 0;
    reg  [3:0]  nbt_id = 0, nbt_be = 4'hF;
    reg  [4:0]  nbt_mop = 0;
    reg  [31:0] nbt_addr = 0, nbt_wdata = 0, nbt_maddr = 0, nbt_mtw = 0, nbt_mrsp_addr = 0, nbt_snp_addr = 0;
    reg [255:0] nbt_mrsp_data = 0;
    wire [31:0] nbt_tag_rd, nbt_rsp_data, nbt_mreq_addr, nbt_coh_st_a;
    wire        nbt_mrdy, nbt_mdone, nbt_merr, nbt_crdy, nbt_rsp_v, nbt_rsp_err, nbt_mreq_v, nbt_mreq_we, nbt_coh_st_v;
    wire [3:0]  nbt_rsp_id, nbt_mocc, nbt_wbocc;
    wire [255:0] nbt_mreq_wdata;

    l1_cache_nb #(.MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4), .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(1'b1)) u_l1_wt (
        .clk(clk), .rst_n(nb_rst_n),
        .cpu_valid(nbt_cpu_v), .cpu_we(nbt_cpu_we), .cpu_id(nbt_id), .cpu_addr(nbt_addr), .cpu_wdata(nbt_wdata), .cpu_be(nbt_be),
        .cache_maint_invalidate(nbt_mv), .cache_maint_op(nbt_mop), .cache_maint_addr(nbt_maddr), .cache_tag_wdata(nbt_mtw),
        .cache_tag_rdata(nbt_tag_rd), .cache_maint_ready(nbt_mrdy), .cache_maint_done(nbt_mdone), .cache_maint_error(nbt_merr),
        .cpu_ready(nbt_crdy), .rsp_valid(nbt_rsp_v), .rsp_id(nbt_rsp_id), .rsp_rdata(nbt_rsp_data), .rsp_error(nbt_rsp_err), .rsp_ready(nbt_rsp_rdy),
        .mem_req_valid(nbt_mreq_v), .mem_req_we(nbt_mreq_we), .mem_req_addr(nbt_mreq_addr), .mem_req_wdata(nbt_mreq_wdata), .mem_req_ready(nbt_mreq_rdy),
        .mem_rsp_valid(nbt_mrsp_v), .mem_rsp_addr(nbt_mrsp_addr), .mem_rsp_data(nbt_mrsp_data), .mem_rsp_error(nbt_mrsp_err),
        .mshr_occupancy(nbt_mocc), .wb_occupancy(nbt_wbocc),
        .coh_snoop_valid(nbt_snp_v), .coh_snoop_addr(nbt_snp_addr), .coh_store_valid(nbt_coh_st_v), .coh_store_addr(nbt_coh_st_a)
    );

    // 4c. Standalone l1_cache_nb_axi_bridge (resets in ST_AW, ST_W, toggle sweep, uncached read)
    reg          br_rst_n = 1'b0, br_req_v = 0, br_req_we = 0, br_force_uc = 0;
    reg  [31:0]  br_req_addr = 0;
    reg  [255:0] br_req_wdata = 0;
    wire         br_req_rdy, br_rsp_v, br_rsp_err;
    wire [31:0]  br_rsp_addr; wire [255:0] br_rsp_data;
    wire [3:0]   br_awid, br_wstrb, br_awcache, br_arid, br_arcache;
    wire [31:0]  br_awaddr, br_wdata, br_araddr;
    wire [7:0]   br_awlen, br_arlen; wire [2:0] br_awsize, br_awprot, br_arsize, br_arprot;
    wire [1:0]   br_awburst, br_awlock, br_arburst, br_arlock;
    wire         br_awvalid, br_wlast, br_wvalid, br_bready, br_arvalid, br_rready;
    reg          br_awready = 1, br_wready = 1, br_bvalid = 0, br_arready = 1, br_rvalid = 0, br_rlast = 0;
    reg  [3:0]   br_bid = 0, br_rid = 0; reg [1:0] br_bresp = 0, br_rresp = 0; reg [31:0] br_rdata = 0;

    l1_cache_nb_axi_bridge #(.READ_SLOTS(2), .AXI_ID_BASE(0)) u_br (
        .clk(clk), .rst_n(br_rst_n),
        .line_req_valid(br_req_v), .line_req_we(br_req_we), .line_req_addr(br_req_addr),
        .line_req_wdata(br_req_wdata), .force_uncached_read(br_force_uc),
        .line_req_ready(br_req_rdy), .line_rsp_valid(br_rsp_v), .line_rsp_addr(br_rsp_addr),
        .line_rsp_data(br_rsp_data), .line_rsp_error(br_rsp_err),
        .awid(br_awid), .awaddr(br_awaddr), .awlen(br_awlen), .awsize(br_awsize), .awburst(br_awburst),
        .awlock(br_awlock), .awcache(br_awcache), .awprot(br_awprot), .awvalid(br_awvalid), .awready(br_awready),
        .wdata(br_wdata), .wstrb(br_wstrb), .wlast(br_wlast), .wvalid(br_wvalid), .wready(br_wready),
        .bid(br_bid), .bresp(br_bresp), .bvalid(br_bvalid), .bready(br_bready),
        .arid(br_arid), .araddr(br_araddr), .arlen(br_arlen), .arsize(br_arsize), .arburst(br_arburst),
        .arlock(br_arlock), .arcache(br_arcache), .arprot(br_arprot), .arvalid(br_arvalid), .arready(br_arready),
        .rid(br_rid), .rdata(br_rdata), .rresp(br_rresp), .rlast(br_rlast), .rvalid(br_rvalid), .rready(br_rready)
    );

    // =========================================================================
    // 5. l1_cache_nb_cpu_axi (Multi-outstanding=0 and Multi-outstanding=1)
    // =========================================================================
    reg         cm_rst_n = 1'b0;
    // M0 (MULTI_OUTSTANDING=0)
    reg         cm0_req = 0, cm0_we = 0, cm0_unc = 0, cm0_atom = 0, cm0_cval = 0, cm0_snp_v = 0;
    reg  [3:0]  cm0_id = 0, cm0_be = 4'hF; reg [4:0] cm0_cop = 0;
    reg  [31:0] cm0_addr = 0, cm0_wdata = 0, cm0_caddr = 0, cm0_ctw = 0, cm0_snp_a = 0;
    wire [31:0] cm0_rdata, cm0_ctag_rd, cm0_awaddr, cm0_wdata_ax, cm0_araddr, cm0_coh_sa;
    wire        cm0_aok, cm0_dok, cm0_berr, cm0_cerr, cm0_crdy, cm0_cdone, cm0_cerr_op, cm0_coh_sv;
    wire [3:0]  cm0_rsp_id, cm0_awid, cm0_wstrb, cm0_awcache, cm0_arid, cm0_arcache;
    wire [7:0]  cm0_awlen, cm0_arlen; wire [2:0] cm0_awsize, cm0_awprot, cm0_arsize, cm0_arprot;
    wire [1:0]  cm0_awburst, cm0_awlock, cm0_arburst, cm0_arlock;
    wire        cm0_awvalid, cm0_wlast, cm0_wvalid, cm0_bready, cm0_arvalid, cm0_rready;
    reg         cm0_bvalid = 0, cm0_rvalid = 0, cm0_rlast = 0;
    reg  [3:0]  cm0_bid = 0, cm0_rid = 0; reg [31:0] cm0_rdata_ax = 0;

    l1_cache_nb_cpu_axi #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1),
                          .ENABLE_L1(1'b1), .ENABLE_MULTI_OUTSTANDING(1'b0), .WRITE_THROUGH_STORES(1'b1)) u_cpu_ax_m0 (
        .clk(clk), .rst_n(cm_rst_n),
        .cpu_req(cm0_req), .cpu_id(cm0_id), .cpu_we(cm0_we), .cpu_addr(cm0_addr), .cpu_wdata(cm0_wdata), .cpu_be(cm0_be),
        .cpu_uncacheable(cm0_unc), .cpu_atomic(cm0_atom),
        .cpu_rdata(cm0_rdata), .cpu_addr_ok(cm0_aok), .cpu_data_ok(cm0_dok), .cpu_bus_error(cm0_berr), .cpu_cache_error(cm0_cerr), .cpu_response_id(cm0_rsp_id),
        .cache_op_valid(cm0_cval), .cache_op(cm0_cop), .cache_op_addr(cm0_caddr), .cache_op_ready(cm0_crdy), .cache_op_done(cm0_cdone), .cache_op_error(cm0_cerr_op),
        .cache_tag_wdata(cm0_ctw), .cache_tag_rdata(cm0_ctag_rd),
        .awid(cm0_awid), .awaddr(cm0_awaddr), .awlen(cm0_awlen), .awsize(cm0_awsize), .awburst(cm0_awburst), .awlock(cm0_awlock), .awcache(cm0_awcache), .awprot(cm0_awprot),
        .awvalid(cm0_awvalid), .awready(1'b1), .wdata(cm0_wdata_ax), .wstrb(cm0_wstrb), .wlast(cm0_wlast), .wvalid(cm0_wvalid), .wready(1'b1),
        .bid(cm0_bid), .bresp(2'b00), .bvalid(cm0_bvalid), .bready(cm0_bready),
        .arid(cm0_arid), .araddr(cm0_araddr), .arlen(cm0_arlen), .arsize(cm0_arsize), .arburst(cm0_arburst), .arlock(cm0_arlock), .arcache(cm0_arcache), .arprot(cm0_arprot),
        .arvalid(cm0_arvalid), .arready(1'b1), .rid(cm0_rid), .rdata(cm0_rdata_ax), .rresp(2'b00), .rlast(cm0_rlast), .rvalid(cm0_rvalid), .rready(cm0_rready),
        .coh_store_valid(cm0_coh_sv), .coh_store_addr(cm0_coh_sa), .coh_snoop_valid(cm0_snp_v), .coh_snoop_addr(cm0_snp_a)
    );

    reg [31:0] cm0_wa = 0, cm0_ra = 0; reg [7:0] cm0_rl = 0, cm0_rc = 0; reg [3:0] cm0_ri = 0;
    always @(posedge clk or negedge cm_rst_n) begin
        if (!cm_rst_n) begin cm0_bvalid <= 0; cm0_rvalid <= 0; cm0_rlast <= 0; end
        else begin
            if (cm0_bvalid && cm0_bready) cm0_bvalid <= 0;
            if (cm0_awvalid) begin cm0_wa <= cm0_awaddr; cm0_bid <= cm0_awid; end
            if (cm0_wvalid) begin mem_cm0[cm0_wa[15:2]] <= cm0_wdata_ax; cm0_wa <= cm0_wa + 32'd4; if (cm0_wlast) cm0_bvalid <= 1'b1; end
            if (cm0_arvalid) begin
                cm0_ra <= cm0_araddr; cm0_rl <= cm0_arlen; cm0_rc <= 0; cm0_ri <= cm0_arid;
                cm0_rvalid <= 1'b1; cm0_rid <= cm0_arid; cm0_rdata_ax <= mem_cm0[cm0_araddr[15:2]]; cm0_rlast <= (cm0_arlen == 8'd0);
            end else if (cm0_rvalid && cm0_rready) begin
                if (cm0_rc == cm0_rl) begin cm0_rvalid <= 0; cm0_rlast <= 0; end
                else begin cm0_rc <= cm0_rc + 1'b1; cm0_rid <= cm0_ri; cm0_rdata_ax <= mem_cm0[(cm0_ra[15:2]) + cm0_rc + 1'b1]; cm0_rlast <= ((cm0_rc + 1'b1) == cm0_rl); end
            end
        end
    end

    // M1 (MULTI_OUTSTANDING=1)
    reg         cm1_req = 0, cm1_we = 0, cm1_unc = 0, cm1_atom = 0, cm1_cval = 0, cm1_snp_v = 0;
    reg  [3:0]  cm1_id = 0, cm1_be = 4'hF; reg [4:0] cm1_cop = 0;
    reg  [31:0] cm1_addr = 0, cm1_wdata = 0, cm1_caddr = 0, cm1_ctw = 0, cm1_snp_a = 0;
    wire [31:0] cm1_rdata, cm1_ctag_rd, cm1_awaddr, cm1_wdata_ax, cm1_araddr, cm1_coh_sa;
    wire        cm1_aok, cm1_dok, cm1_berr, cm1_cerr, cm1_crdy, cm1_cdone, cm1_cerr_op, cm1_coh_sv;
    wire [3:0]  cm1_rsp_id, cm1_awid, cm1_wstrb, cm1_awcache, cm1_arid, cm1_arcache;
    wire [7:0]  cm1_awlen, cm1_arlen; wire [2:0] cm1_awsize, cm1_awprot, cm1_arsize, cm1_arprot;
    wire [1:0]  cm1_awburst, cm1_awlock, cm1_arburst, cm1_arlock;
    wire        cm1_awvalid, cm1_wlast, cm1_wvalid, cm1_bready, cm1_arvalid, cm1_rready;
    reg         cm1_bvalid = 0, cm1_rvalid = 0, cm1_rlast = 0;
    reg  [3:0]  cm1_bid = 0, cm1_rid = 0; reg [31:0] cm1_rdata_ax = 0;

    l1_cache_nb_cpu_axi #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1),
                          .ENABLE_L1(1'b1), .ENABLE_MULTI_OUTSTANDING(1'b1), .WRITE_THROUGH_STORES(1'b1)) u_cpu_ax_m1 (
        .clk(clk), .rst_n(cm_rst_n),
        .cpu_req(cm1_req), .cpu_id(cm1_id), .cpu_we(cm1_we), .cpu_addr(cm1_addr), .cpu_wdata(cm1_wdata), .cpu_be(cm1_be),
        .cpu_uncacheable(cm1_unc), .cpu_atomic(cm1_atom),
        .cpu_rdata(cm1_rdata), .cpu_addr_ok(cm1_aok), .cpu_data_ok(cm1_dok), .cpu_bus_error(cm1_berr), .cpu_cache_error(cm1_cerr), .cpu_response_id(cm1_rsp_id),
        .cache_op_valid(cm1_cval), .cache_op(cm1_cop), .cache_op_addr(cm1_caddr), .cache_op_ready(cm1_crdy), .cache_op_done(cm1_cdone), .cache_op_error(cm1_cerr_op),
        .cache_tag_wdata(cm1_ctw), .cache_tag_rdata(cm1_ctag_rd),
        .awid(cm1_awid), .awaddr(cm1_awaddr), .awlen(cm1_awlen), .awsize(cm1_awsize), .awburst(cm1_awburst), .awlock(cm1_awlock), .awcache(cm1_awcache), .awprot(cm1_awprot),
        .awvalid(cm1_awvalid), .awready(1'b1), .wdata(cm1_wdata_ax), .wstrb(cm1_wstrb), .wlast(cm1_wlast), .wvalid(cm1_wvalid), .wready(1'b1),
        .bid(cm1_bid), .bresp(2'b00), .bvalid(cm1_bvalid), .bready(cm1_bready),
        .arid(cm1_arid), .araddr(cm1_araddr), .arlen(cm1_arlen), .arsize(cm1_arsize), .arburst(cm1_arburst), .arlock(cm1_arlock), .arcache(cm1_arcache), .arprot(cm1_arprot),
        .arvalid(cm1_arvalid), .arready(1'b1), .rid(cm1_rid), .rdata(cm1_rdata_ax), .rresp(2'b00), .rlast(cm1_rlast), .rvalid(cm1_rvalid), .rready(cm1_rready),
        .coh_store_valid(cm1_coh_sv), .coh_store_addr(cm1_coh_sa), .coh_snoop_valid(cm1_snp_v), .coh_snoop_addr(cm1_snp_a)
    );

    reg [31:0] cm1_wa = 0, cm1_ra = 0; reg [7:0] cm1_rl = 0, cm1_rc = 0; reg [3:0] cm1_ri = 0;
    always @(posedge clk or negedge cm_rst_n) begin
        if (!cm_rst_n) begin cm1_bvalid <= 0; cm1_rvalid <= 0; cm1_rlast <= 0; end
        else begin
            if (cm1_bvalid && cm1_bready) cm1_bvalid <= 0;
            if (cm1_awvalid) begin cm1_wa <= cm1_awaddr; cm1_bid <= cm1_awid; end
            if (cm1_wvalid) begin mem_cm1[cm1_wa[15:2]] <= cm1_wdata_ax; cm1_wa <= cm1_wa + 32'd4; if (cm1_wlast) cm1_bvalid <= 1'b1; end
            if (cm1_arvalid) begin
                cm1_ra <= cm1_araddr; cm1_rl <= cm1_arlen; cm1_rc <= 0; cm1_ri <= cm1_arid;
                cm1_rvalid <= 1'b1; cm1_rid <= cm1_arid; cm1_rdata_ax <= mem_cm1[cm1_araddr[15:2]]; cm1_rlast <= (cm1_arlen == 8'd0);
            end else if (cm1_rvalid && cm1_rready) begin
                if (cm1_rc == cm1_rl) begin cm1_rvalid <= 0; cm1_rlast <= 0; end
                else begin cm1_rc <= cm1_rc + 1'b1; cm1_rid <= cm1_ri; cm1_rdata_ax <= mem_cm1[(cm1_ra[15:2]) + cm1_rc + 1'b1]; cm1_rlast <= ((cm1_rc + 1'b1) == cm1_rl); end
            end
        end
    end

    // =========================================================================
    // Helper tasks
    // =========================================================================
    task automatic dc_cpu_op(input we, input [31:0] addr, input [31:0] wd, input [3:0] be, input unc);
        integer g;
        begin
            @(negedge clk); dc_req = 1; dc_we = we; dc_addr = addr; dc_wdata = wd; dc_be = be; dc_unc = unc;
            g = 0; @(posedge clk);
            while (!dc_dok && !dc_berr && !dc_cerr && g < 300) begin
                if (dc_aok) begin @(negedge clk); dc_req = 0; end
                @(posedge clk); g = g + 1;
            end
            @(negedge clk); dc_req = 0; @(posedge clk);
        end
    endtask

    task automatic dc_maint(input [4:0] op, input [31:0] addr, input [31:0] tw);
        integer g;
        begin
            @(negedge clk); dc_c_val = 1; dc_c_op = op; dc_c_addr = addr; dc_c_tw = tw;
            g = 0; @(posedge clk);
            while (!dc_c_done && g < 300) begin @(posedge clk); g = g + 1; end
            @(negedge clk); dc_c_val = 0; @(posedge clk);
        end
    endtask

    task automatic ic_maint(input [4:0] op, input [31:0] addr, input [31:0] tw);
        integer g;
        begin
            @(negedge clk); ic_c_val = 1; ic_c_op = op; ic_c_addr = addr; ic_c_tw = tw;
            g = 0; @(posedge clk);
            while (!ic_c_done && g < 100) begin @(posedge clk); g = g + 1; end
            @(negedge clk); ic_c_val = 0; @(posedge clk);
        end
    endtask

    integer k, w, g;

    initial begin
        // ---- 1. dcache coverage closure ----
        repeat(3) @(posedge clk); dc_rst_n = 1'b1;

        // Fill ways 0..3 of set 0 (tags 0,1,2,3 -> addrs 0x0, 0x800, 0x1000, 0x1800)
        for (w = 0; w < 4; w = w + 1)
            dc_cpu_op(1'b0, w * 32'h0000_0800, 32'd0, 4'hF, 1'b0);

        // Hit way 0..3 in COMPARE right before coh_snoop_valid so BOTH tag_ram and tag_rdata invalidate (579..614)!
        // First pulse unmatching snoop tag (0x2000) while ALL 4 ways are valid -> hits '1 0' & '0' on all 4 ways!
        @(negedge clk); dc_req = 1; dc_we = 0; dc_addr = 32'h0000_0000; dc_unc = 0;
        @(posedge clk);
        @(negedge clk); dc_req = 0; dc_snoop_v = 1'b1; dc_snoop_addr = 32'h0000_2000;
        @(posedge clk);
        @(negedge clk); dc_snoop_v = 1'b0;
        g = 0; while ((u_dc.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end
        // Pulse snoop in IDLE too for branch coverage
        @(negedge clk); dc_snoop_v = 1'b1; dc_snoop_addr = 32'h0000_2000;
        @(posedge clk); @(negedge clk); dc_snoop_v = 1'b0;

        for (w = 0; w < 4; w = w + 1) begin
            @(negedge clk); dc_req = 1; dc_we = 0; dc_addr = w * 32'h0000_0800; dc_unc = 0;
            @(posedge clk); // in COMPARE with tag_rdata loaded!
            @(negedge clk); dc_req = 0; dc_snoop_v = 1'b1;
            dc_snoop_addr = (w == 0) ? 32'hA000_0000 : (w * 32'h0000_0800); // w=0 also exercises A000 alias!
            @(posedge clk);
            // Hold dc_snoop_v for a 2nd cycle with tag_rdata[w][V]==0 & tag match -> hits '0 1'!
            @(negedge clk); dc_snoop_v = 1'b1;
            @(posedge clk);
            @(negedge clk); dc_snoop_v = 1'b0;
            g = 0; while ((u_dc.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        end

        // dcache C[196] ('0 0 1' = cacheable write under ENABLE_COHERENCY, '0 1 0' = heuristic 0x4000 read with dc_unc=0)
        dc_cpu_op(1'b1, 32'h0001_0000, 32'hDEAD_C0DE, 4'hF, 1'b0);
        dc_cpu_op(1'b0, 32'h4000_0010, 32'd0, 4'hF, 1'b0);

        // dcache C[320] ('1 0' / '0 1') & C[427] ('1 0 1'): UC_WRESP with bresp=2'b10 while dc_hold_b stalls 1 cycle
        dc_inject_bresp_err = 1'b1; dc_hold_b = 1'b1;
        @(negedge clk); dc_req = 1; dc_we = 1; dc_addr = 32'h4000_0020; dc_wdata = 32'h1122_3344; dc_be = 4'hF; dc_unc = 1'b1;
        @(posedge clk); @(negedge clk); dc_req = 0;
        repeat(4) @(posedge clk);
        @(negedge clk); dc_hold_b = 1'b0;
        g = 0; while (!dc_dok && !dc_berr && !dc_cerr && g < 300) begin @(posedge clk); g = g + 1; end
        dc_inject_bresp_err = 1'b0; @(posedge clk);

        // dcache maint C[657] & CACHE_WB backpressure (with rst_n=1!)
        dc_cpu_op(1'b0, 32'h0000_2800, 32'd0, 4'hF, 1'b0); // clean valid line
        dc_maint(5'b10101, 32'h0000_2800, 32'd0); // clean Hit_Writeback_Inv_D ('1 1 0')
        dc_maint(5'b10101, 32'h0000_2800, 32'd0); // miss Hit_Writeback_Inv_D ('0 1 1')
        dc_maint(5'b01101, 32'h0000_2800, 32'd0); // unsupported op ('1 0 0 0')
        // Dirty line + stalled CACHE_WB_REQ -> CACHE_WB_DATA -> CACHE_WB_RESP (with rst_n=1 so B[35..38] & C[689..713] close!)
        dc_maint(5'b01001, 32'h0000_0080, {9'd0, 1'b1, 1'b1, 21'd15});
        dc_hold_ax = 1'b1; dc_wready = 1'b0; dc_hold_b = 1'b1;
        @(negedge clk); dc_c_val = 1'b1; dc_c_op = 5'b00001; dc_c_addr = 32'h0000_0080;
        repeat(4) @(posedge clk); // stay in CACHE_WB_REQ with awready=0
        @(negedge clk); dc_hold_ax = 1'b0;
        repeat(4) @(posedge clk); // transition to CACHE_WB_DATA with wready=0
        @(negedge clk); dc_wready = 1'b1;
        repeat(12) @(posedge clk); // transition to CACHE_WB_RESP with bvalid=0
        @(negedge clk); dc_hold_b = 1'b0;
        g = 0; while (!dc_c_done && g < 300) begin @(posedge clk); g = g + 1; end
        @(negedge clk); dc_c_val = 1'b0; @(posedge clk);

        // Stalled REFILL_REQ & UC_WDATA (awready=0, wready=0) with rst_n=1
        dc_hold_ax = 1'b1; dc_wready = 1'b0;
        @(negedge clk); dc_req = 1; dc_we = 1; dc_addr = 32'h4000_0040; dc_wdata = 32'hFFFF_FFFF; dc_be = 4'hF; dc_unc = 1'b1;
        @(posedge clk); @(negedge clk); dc_req = 0;
        repeat(3) @(posedge clk);
        @(negedge clk); dc_hold_ax = 1'b0;
        repeat(3) @(posedge clk);
        @(negedge clk); dc_wready = 1'b1;
        g = 0; while (!dc_dok && !dc_berr && g < 300) begin @(posedge clk); g = g + 1; end
        @(posedge clk);

        // Refill + snoop same line during REFILL_DATA (615..618)
        dc_snoop_on_refill = 1'b1;
        dc_cpu_op(1'b0, 32'h0000_2000, 32'd0, 4'hF, 1'b0);
        dc_snoop_on_refill = 1'b0;

        // Cached read of 0x2000, then uncached/coherency store to 0x2000 -> merge_coh_word (221..227, 755..782)
        dc_cpu_op(1'b0, 32'h0000_2000, 32'd0, 4'hF, 1'b0);
        dc_cpu_op(1'b1, 32'h0000_2000, 32'hAAAA_5555, 4'b0101, 1'b1);
        dc_cpu_op(1'b1, 32'h0000_2004, 32'h5555_AAAA, 4'b1010, 1'b1);

        // CACHE_OP 5'b11001 on clean valid line -> maint_clear_dirty (673..674)
        dc_maint(5'b11001, 32'h0000_2000, 32'd0);

        // Install dirty line via Index_Store_Tag (5'b01001), then evict with bresp=2'b10 -> WRITEBACK_RESP->ERROR_RESP (500)
        for (w = 0; w < 4; w = w + 1)
            dc_maint(5'b01001, (w << 11) | 32'h0000_0020, {9'd0, 1'b1, 1'b1, w[20:0] + 21'd8});
        dc_inject_bresp_err = 1'b1;
        dc_cpu_op(1'b0, 32'h0002_0020, 32'd0, 4'hF, 1'b0);
        dc_inject_bresp_err = 1'b0;

        // Also REFILL_DATA error -> line 853 cache_error_pending
        dc_inject_rresp_err = 1'b1;
        dc_cpu_op(1'b0, 32'h0002_4020, 32'd0, 4'hF, 1'b0);
        dc_inject_rresp_err = 1'b0;

        // Mid-state synchronous resets across every stalled/active dcache state!
        // Fill 4 dirty ways at set 2 (0x40) for eviction tests
        for (k = 1; k <= 11; k = k + 1) begin
            dc_hold_ax = 1'b1; dc_hold_b = 1'b0;
            for (w = 0; w < 4; w = w + 1)
                dc_maint(5'b01001, (w << 11) | 32'h0000_0040, {9'd0, 1'b1, 1'b1, w[20:0] + 21'd12});
            if (k == 1) begin // REFILL_REQ (miss cleanly into empty set 3)
                @(negedge clk); dc_req = 1; dc_we = 0; dc_unc = 0; dc_addr = 32'h0003_0060;
                g = 0; while (u_dc.state != 5'd5 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=1"); errors = errors + 1; end
            end else if (k == 2) begin // REFILL_DATA
                dc_hold_ax = 0;
                @(negedge clk); dc_req = 1; dc_we = 0; dc_unc = 0; dc_addr = 32'h0003_1060;
                g = 0; while (u_dc.state != 5'd6 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=2"); errors = errors + 1; end
            end else if (k == 3) begin // WRITEBACK_REQ (dirty eviction with ar/aw held)
                @(negedge clk); dc_req = 1; dc_we = 0; dc_unc = 0; dc_addr = 32'h0003_0040;
                g = 0; while (u_dc.state != 5'd2 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=3"); errors = errors + 1; end
            end else if (k == 4) begin // WRITEBACK_DATA (wready=0 after aw handshake)
                dc_hold_ax = 0; dc_wready = 0;
                @(negedge clk); dc_req = 1; dc_we = 0; dc_unc = 0; dc_addr = 32'h0003_0040;
                g = 0; while (u_dc.state != 5'd3 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=4"); errors = errors + 1; end
            end else if (k == 5) begin // WRITEBACK_RESP (hold before bvalid completes -> wait wlast, hold bvalid)
                dc_hold_ax = 0; dc_wready = 1; dc_hold_b = 1;
                @(negedge clk); dc_req = 1; dc_we = 0; dc_unc = 0; dc_addr = 32'h0003_0040;
                g = 0; while (u_dc.state != 5'd4 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=5"); errors = errors + 1; end
            end else if (k == 6) begin // UC_REQ (sample on negedge so NBA has settled)
                dc_hold_b = 0;
                @(negedge clk); dc_req = 1; dc_we = 1; dc_unc = 1; dc_addr = 32'h4000_0000;
                g = 0; while (u_dc.state != 5'd8 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=6 st=%0d", u_dc.state); errors = errors + 1; end
            end else if (k == 7) begin // UC_WDATA (awready=1, wready=0)
                dc_hold_ax = 0; dc_wready = 0; dc_hold_b = 0;
                @(negedge clk); dc_req = 1; dc_we = 1; dc_unc = 1; dc_addr = 32'h4000_0000;
                g = 0; while (u_dc.state != 5'd9 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=7 st=%0d", u_dc.state); errors = errors + 1; end
            end else if (k == 8) begin // CACHE_LOOKUP (1-cycle state -> sample on negedge & reset immediately!)
                dc_hold_b = 0;
                @(negedge clk); dc_c_val = 1; dc_c_op = 5'b00001; dc_c_addr = 32'h0000_0040;
                g = 0; while (u_dc.state != 5'd13 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=8 st=%0d", u_dc.state); errors = errors + 1; end
            end else if (k == 9) begin // CACHE_WB_REQ
                dc_hold_b = 0;
                @(negedge clk); dc_c_val = 1; dc_c_op = 5'b00001; dc_c_addr = 32'h0000_0040;
                g = 0; while (u_dc.state != 5'd14 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=9"); errors = errors + 1; end
            end else if (k == 10) begin // CACHE_WB_DATA
                dc_hold_ax = 0; dc_wready = 0; dc_hold_b = 0;
                @(negedge clk); dc_c_val = 1; dc_c_op = 5'b00001; dc_c_addr = 32'h0000_0040;
                g = 0; while (u_dc.state != 5'd15 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=10"); errors = errors + 1; end
            end else if (k == 11) begin // CACHE_WB_RESP
                dc_hold_ax = 0; dc_wready = 1; dc_hold_b = 1;
                @(negedge clk); dc_c_val = 1; dc_c_op = 5'b00001; dc_c_addr = 32'h0000_0040;
                g = 0; while (u_dc.state != 5'd16 && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT k=11"); errors = errors + 1; end
            end
            // Already at negedge in target state: hold target state 1 posedge or reset cleanly at negedge!
            dc_rst_n = 1'b0; @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;
            dc_req = 0; dc_c_val = 0; dc_hold_ax = 0; dc_hold_b = 0; dc_wready = 1;
            @(posedge clk);
        end

        // ---- 2. icache coverage closure ----
        repeat(3) @(posedge clk); ic_rst_n = 1'b1;

        // 2a. Cached refill + Hit_Invalidate (5'b10000) hit + unknown op (5'b11111)
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0100; ic_unc = 0;
        g = 0; while (!ic_dok && g < 100) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; @(posedge clk);
        ic_maint(5'b10000, 32'h0000_0100, 32'd0); // hit invalidate (464..466)
        ic_maint(5'b11111, 32'h0000_0100, 32'd0); // unsupported op -> maint_error (475)

        // 2b. flush=1 in MISS with arready=0 -> hold, then arready=1 -> REFILL, plus flush in REFILL
        dc_hold_b = 1'b0;
        ic_hold_ar = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0200; ic_unc = 0;
        g = 0; while (u_ic.state != 4'd2 && g < 300) begin @(posedge clk); g = g + 1; end // MISS == 2
        @(negedge clk); ic_req = 0; ic_flush = 1'b1;
        repeat(2) @(posedge clk); // lines 345-346 with arready=0
        @(negedge clk); ic_flush = 1'b0; ic_hold_ar = 1'b0;
        g = 0; while (u_ic.state != 4'd0 && g < 300) begin @(posedge clk); g = g + 1; end
        // Now test flush=1 in MISS with arready=1 directly -> lines 347-352
        @(negedge clk); ic_hold_ar = 1'b1; ic_req = 1; ic_addr = 32'h0000_0300; ic_unc = 0;
        g = 0; while (u_ic.state != 4'd2 && g < 300) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; ic_flush = 1'b1; ic_hold_ar = 1'b0; // arready=1 during flush in MISS!
        @(posedge clk); @(negedge clk); ic_flush = 1'b0;
        g = 0; while ((u_ic.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        // Test flush=1 directly during REFILL -> lines 442-443
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0400; ic_unc = 0;
        g = 0; while ((u_ic.state != 4'd3) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end // REFILL == 3
        @(negedge clk); ic_req = 0; ic_flush = 1'b1; @(posedge clk); @(negedge clk); ic_flush = 1'b0;
        g = 0; while ((u_ic.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end

        // 2c. flush=1 in UC_REQ (arready=0 & 1) and UC_RDATA (rvalid=0 -> UC_DRAIN, and rvalid=1 -> IDLE) & flush inside UC_DRAIN!
        // i) UC_REQ with arready=0 -> 340-341
        ic_hold_ar = 1'b1; ic_hold_r = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0500; ic_unc = 1'b1;
        g = 0; while (u_ic.state != 4'd7 && g < 300) begin @(posedge clk); g = g + 1; end // UC_REQ == 7
        @(negedge clk); ic_req = 0; ic_flush = 1'b1; repeat(2) @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; ic_hold_ar = 1'b0;
        @(posedge clk); ic_hold_r = 1'b0;
        g = 0; while ((u_ic.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        // ii) UC_RDATA with rvalid=0 -> UC_DRAIN (363) + flush while in UC_DRAIN (366-370)
        ic_hold_r = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0600; ic_unc = 1'b1;
        g = 0; while (u_ic.state != 4'd8 && g < 300) begin @(posedge clk); g = g + 1; end // UC_RDATA == 8
        @(negedge clk); ic_req = 0; ic_flush = 1'b1; @(posedge clk); // UC_RDATA->UC_DRAIN (363)
        @(posedge clk); // in UC_DRAIN with rvalid=0 and flush=1 (366-367)
        @(negedge clk); ic_hold_r = 1'b0; // rvalid=1 while flush=1 in UC_DRAIN (368-370)!
        g = 0; while ((u_ic.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); ic_flush = 1'b0;
        // iii) UC_RDATA with rvalid=1 ON the same posedge as flush=1 -> lines 359-361!
        @(negedge clk); ic_hold_r = 1'b1; ic_req = 1; ic_addr = 32'h0000_0700; ic_unc = 1'b1;
        g = 0; while (u_ic.state != 4'd8 && g < 300) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; ic_hold_r = 1'b0;
        @(posedge clk); // responder sets ic_rvalid <= 1 while ic_flush == 0, u_ic stays in UC_RDATA
        @(negedge clk); ic_flush = 1'b1; // now ic_rvalid == 1 && state == UC_RDATA -> posedge hits 359-361!
        g = 0; while ((u_ic.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); ic_flush = 1'b0;

        // 2d. Mid-state resets for CACHE_LOOKUP->IDLE, MISS->IDLE, UC_REQ->IDLE (sample negedge & reset at negedge)
        ic_hold_ar = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0800; ic_unc = 0;
        g = 0; while ((u_ic.state != 4'd2) && g < 300) begin @(negedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        ic_rst_n = 0; @(posedge clk); @(negedge clk); ic_rst_n = 1; ic_req = 0;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_0900; ic_unc = 1'b1;
        g = 0; while (u_ic.state != 4'd7 && g < 300) begin @(negedge clk); g = g + 1; end
        ic_rst_n = 0; @(posedge clk); @(negedge clk); ic_rst_n = 1; ic_req = 0; ic_hold_ar = 0;
        @(negedge clk); ic_c_val = 1; ic_c_op = 5'b00000; ic_c_addr = 32'h0;
        g = 0; while (u_ic.state != 4'd5 && g < 300) begin @(negedge clk); g = g + 1; end // CACHE_LOOKUP == 5
        ic_rst_n = 0; @(posedge clk); @(negedge clk); ic_rst_n = 1; ic_c_val = 0;

        // ---- 3. l2_cache_wt coverage closure ----
        repeat(3) @(posedge clk); l2_rst_n = 1'b1;

        // 3a. Multi-beat uncached read (s_arcache=0, arlen=3 -> line 368 beat_cnt++)
        @(negedge clk); l2_s_arid = 4'hA; l2_s_araddr = 32'h0000_0100; l2_s_arlen = 8'd3; l2_s_arcache = 4'h0; l2_s_arvalid = 1;
        @(posedge clk); g = 0; while ((!l2_s_arready) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); l2_s_arvalid = 0;
        g = 0; while ((u_l2.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end

        // 3b. Fill cached line 0x200 via cached read, then hit-read with snoop_valid=1 during ST_R_HIT_LOOP (327, 328, 390)!
        @(negedge clk); l2_s_arid = 4'h5; l2_s_araddr = 32'h0000_0200; l2_s_arlen = 8'd1; l2_s_arcache = 4'hF; l2_s_arvalid = 1;
        @(posedge clk); g = 0; while ((!l2_s_arready) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); l2_s_arvalid = 0;
        g = 0; while ((u_l2.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        // Hit read held in ST_R_HIT_LOOP via s_rready=0 while pulsing snoop_valid=1!
        @(negedge clk); l2_s_araddr = 32'h0000_0200; l2_s_arlen = 8'd1; l2_s_arcache = 4'hF; l2_s_arvalid = 1; l2_s_rready = 0;
        g = 0; while ((u_l2.state != 4'd2) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end // ST_R_HIT_LOOP == 2
        @(negedge clk); l2_s_arvalid = 0; l2_snoop_v = 1'b1; l2_snoop_addr = 32'h0000_0200;
        @(posedge clk); // 327-328 snoop_invalidate_pending <= 1
        @(negedge clk); l2_snoop_v = 1'b0; l2_s_rready = 1'b1;
        g = 0; while ((u_l2.state != 4'd0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end // reaches beat 1 & executes line 390!

        // 3c. snoop_valid=1 outside ST_R_HIT_LOOP (330) + during ST_R_LOOKUP!
        @(negedge clk); l2_s_araddr = 32'h0000_0220; l2_s_arlen = 8'd0; l2_s_arcache = 4'hF; l2_s_arvalid = 1;
        @(posedge clk); g = 0; while ((!l2_s_arready) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); l2_s_arvalid = 0; g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); l2_snoop_v = 1'b1; l2_snoop_addr = 32'h0000_0220; @(posedge clk); // 330 valid_ram<=0
        @(negedge clk); l2_snoop_v = 0;

        // 3d. Write miss & cached write hit + multi-beat uncached write + bresp error + toggle data
        @(negedge clk);
        l2_s_awid = 4'hF; l2_s_awaddr = 32'hAAAA_0000; l2_s_awlen = 8'd1; l2_s_awcache = 4'hF; l2_s_awvalid = 1;
        @(posedge clk); g = 0; while ((!l2_s_awready) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(negedge clk); l2_s_awvalid = 0;
        l2_s_wvalid = 1; l2_s_wdata = 32'hAAAA_5555; l2_s_wstrb = 4'b0101; l2_s_wlast = 0; @(posedge clk);
        l2_s_wdata = 32'h5555_AAAA; l2_s_wstrb = 4'b1010; l2_s_wlast = 1; @(posedge clk);
        @(negedge clk); l2_s_wvalid = 0; g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end

        // Campaign 5 additions across u_l2, u_ic, u_l1_wb, u_l1_wt, u_cpu_ax_m0, u_cpu_ax_m1:
        // 3d-c5. u_l2: cached write hit with s_wstrb=4'b0000 + l2_hold_b in ST_W_B_WAIT + l2_hold_w + uc ar hold + rerr
        @(negedge clk); l2_s_awid = 4'h1; l2_s_awaddr = 32'h0000_0200; l2_s_awlen = 8'd0; l2_s_awcache = 4'hF; l2_s_awvalid = 1;
        l2_s_wvalid = 1; l2_s_wdata = 32'hFFFF_FFFF; l2_s_wstrb = 4'b0000; l2_s_wlast = 1'b1;
        l2_hold_w = 1'b1; l2_hold_b = 1'b1; l2_s_bready = 1'b0;
        @(posedge clk); @(negedge clk); l2_s_awvalid = 1'b0;
        repeat(3) @(posedge clk); // w_buf_valid && !m_wready (C488)
        @(negedge clk); l2_s_wvalid = 1'b0; l2_hold_w = 1'b0;
        g = 0; while ((u_l2.state != 4'd8) && g < 300) begin @(posedge clk); g = g + 1; end // ST_W_B_WAIT
        repeat(3) @(posedge clk); // B[ST_W_B_WAIT] with l2_hold_b=1 and s_wvalid=0
        @(negedge clk); l2_m_bvalid = 1'b1; l2_m_bresp = 2'b00;
        @(posedge clk); @(negedge clk); l2_m_bvalid = 1'b0; l2_hold_b = 1'b0; l2_s_bready = 1'b1;
        g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end
        // u_l2 uncached read with l2_hold_ar=1 & s_rready=0
        @(negedge clk); l2_hold_ar = 1'b1; l2_s_arvalid = 1'b1; l2_s_araddr = 32'h0000_0800; l2_s_arlen = 8'd0; l2_s_arcache = 4'h0; l2_s_rready = 1'b0;
        @(posedge clk); @(negedge clk); l2_s_arvalid = 1'b0;
        repeat(3) @(posedge clk); // uc_ar_sent=0 && m_arready=0
        @(negedge clk); l2_hold_ar = 1'b0;
        repeat(3) @(posedge clk);
        @(negedge clk); l2_s_rready = 1'b1;
        g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end
        // u_l2 cached miss read error (C414)
        l2_inj_rerr = 1'b1;
        @(negedge clk); l2_s_arvalid = 1'b1; l2_s_araddr = 32'h0000_0A00; l2_s_arlen = 8'd0; l2_s_arcache = 4'hF;
        @(posedge clk); @(negedge clk); l2_s_arvalid = 1'b0;
        g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end
        l2_inj_rerr = 1'b0; l2_s_wstrb = 4'hF; l2_s_wlast = 1'b1;

        // icache flush in IDLE (L372) + simultaneous maint_req && cpu_req (L393) + toggle mem_ic patterns
        for (w = 0; w < 8; w = w + 1) begin mem_ic[(32'h0000_1200 >> 2) + w] = 32'hFFFF_FFFF; mem_ic[(32'h0000_1300 >> 2) + w] = 32'hAAAA_5555; end
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_1200; ic_unc = 0;
        g = 0; while (!ic_dok && g < 100) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; @(posedge clk);
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_1300; ic_unc = 0;
        g = 0; while (!ic_dok && g < 100) begin @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; @(posedge clk);
        @(negedge clk); ic_flush = 1'b1; @(posedge clk); @(negedge clk); ic_flush = 1'b0;
        @(negedge clk); ic_req = 1'b1; ic_c_val = 1'b1; ic_c_op = 5'b00000; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; ic_c_val = 1'b0;
        g = 0; while ((u_ic.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end

        // l1_cache_nb WB+COH (u_l1_wb): MSHR full, rsp_count != 0, maint 5'b11001, secondary write merge, wb full + snoop
        @(negedge clk); nb_rst_n = 1'b0; @(posedge clk); @(negedge clk); nb_rst_n = 1'b1; @(posedge clk);
        // Allocate dirty line set 0 (0x0000) & set 1 (0x0020)
        @(negedge clk); nbw_cpu_v = 1'b1; nbw_cpu_we = 1'b1; nbw_addr = 32'h0000_0000; nbw_wdata = 32'hFFFF_FFFF; nbw_be = 4'hF; nbw_id = 4'h1;
        @(posedge clk);
        // Secondary write miss to same line while MSHR 0 pending! (L258 secondary_we)
        @(negedge clk); nbw_cpu_v = 1'b1; nbw_cpu_we = 1'b1; nbw_addr = 32'h0000_0004; nbw_wdata = 32'hAAAA_5555; nbw_be = 4'h5; nbw_id = 4'h2;
        @(posedge clk);
        // 2nd MSHR miss (set 1) + hold 3rd request so free_mshr==0!
        @(negedge clk); nbw_cpu_v = 1'b1; nbw_cpu_we = 1'b1; nbw_addr = 32'h0000_0020; nbw_wdata = 32'h5555_AAAA; nbw_be = 4'hF; nbw_id = 4'h3;
        @(posedge clk);
        @(negedge clk); nbw_cpu_v = 1'b1; nbw_cpu_we = 1'b0; nbw_addr = 32'h0000_0040; nbw_id = 4'h4;
        @(posedge clk);
        @(negedge clk); nbw_cpu_v = 1'b0;
        // Return mem responses for 0x0000 and 0x0020 (hold nbw_rsp_rdy=0 briefly so rsp_count!=0!)
        nbw_rsp_rdy = 1'b0; nbw_mrsp_v = 1'b1; nbw_mrsp_addr = 32'h0000_0000; nbw_mrsp_data = {8{32'h1234_5678}}; nbw_mrsp_err = 1'b0;
        @(posedge clk);
        @(negedge clk); nbw_mrsp_addr = 32'h0000_0020; nbw_mrsp_data = {8{32'h8765_4321}};
        @(posedge clk);
        @(negedge clk); nbw_mrsp_v = 1'b0; nbw_rsp_rdy = 1'b1;
        repeat(6) @(posedge clk);
        // Cache maint Hit_Writeback_D (5'b11001) on dirty line 0x0000 and on miss 0x1000
        @(negedge clk); nbw_mv = 1'b1; nbw_mop = 5'b11001; nbw_maddr = 32'h0000_0000;
        @(posedge clk); @(negedge clk); nbw_mv = 1'b0; repeat(4) @(posedge clk);
        @(negedge clk); nbw_mv = 1'b1; nbw_mop = 5'b11001; nbw_maddr = 32'h0000_1000;
        @(posedge clk); @(negedge clk); nbw_mv = 1'b0; repeat(4) @(posedge clk);
        // Dirty victim eviction (L253 & L454): miss on set 1 (0x0020 is dirty) -> write 0x0120!
        @(negedge clk); nbw_cpu_v = 1'b1; nbw_cpu_we = 1'b0; nbw_addr = 32'h0000_0120; nbw_id = 4'h5; nbw_mreq_rdy = 1'b0;
        @(posedge clk);
        @(negedge clk); nbw_cpu_v = 1'b0; nbw_mrsp_v = 1'b1; nbw_mrsp_addr = 32'h0000_0120;
        @(posedge clk);
        @(negedge clk); nbw_mrsp_v = 1'b0; nbw_mreq_rdy = 1'b1;
        repeat(6) @(posedge clk);

        // u_cpu_ax_m0 / u_cpu_ax_m1: exercise Hit_Writeback_D (5'b11001), 5'b11101, 5'b10001, uncached 0x4000/0x2000 & atomic
        @(negedge clk); cm1_cval = 1'b1; cm1_cop = 5'b11001; cm1_caddr = 32'h0000_0000;
        repeat(5) @(posedge clk);
        @(negedge clk); cm1_cval = 1'b1; cm1_cop = 5'b11101; cm1_caddr = 32'h0000_0000;
        repeat(5) @(posedge clk);
        @(negedge clk); cm1_cval = 1'b1; cm1_cop = 5'b10001; cm1_caddr = 32'h4000_0000;
        repeat(5) @(posedge clk);
        @(negedge clk); cm1_cval = 1'b0;
        @(negedge clk); cm0_req = 1'b1; cm0_we = 1'b1; cm0_addr = 32'h2000_0100; cm0_wdata = 32'h5A5A_A5A5; cm0_be = 4'hF; cm0_unc = 1'b0; cm0_atom = 1'b0;
        repeat(8) @(posedge clk);
        @(negedge clk); cm0_req = 1'b0; cm1_req = 1'b0;

        // 3e. Mid-state resets for ST_R_LOOKUP, ST_W_ACCEPT, ST_W_AW_FWD, ST_W_W_FWD, ST_W_B_WAIT!
        // i) ST_R_LOOKUP (4'd1)
        @(negedge clk); l2_s_araddr = 32'h0000_0300; l2_s_arvalid = 1; l2_s_arcache = 4'hF;
        g = 0; while ((u_l2.state != 4'd1) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        l2_rst_n = 0; @(posedge clk); l2_rst_n = 1; l2_s_arvalid = 0;
        // ii) ST_W_ACCEPT (4'd5)
        @(negedge clk); l2_s_awaddr = 32'h0000_0300; l2_s_awvalid = 1;
        g = 0; while ((u_l2.state != 4'd5) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        l2_rst_n = 0; @(posedge clk); l2_rst_n = 1; l2_s_awvalid = 0;
        // iii) ST_W_AW_FWD (4'd6)
        l2_hold_aw = 1; @(negedge clk); l2_s_awvalid = 1;
        @(posedge clk); @(negedge clk); l2_s_awvalid = 0; l2_s_wvalid = 1; l2_s_wlast = 1;
        g = 0; while ((u_l2.state != 4'd6) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        l2_rst_n = 0; @(posedge clk); l2_rst_n = 1; l2_s_wvalid = 0; l2_hold_aw = 0;
        // iv) ST_W_W_FWD (4'd7)
        l2_hold_w = 1; @(negedge clk); l2_s_awvalid = 1;
        @(posedge clk); @(negedge clk); l2_s_awvalid = 0; l2_s_wvalid = 1; l2_s_wlast = 1;
        g = 0; while ((u_l2.state != 4'd7) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        l2_rst_n = 0; @(posedge clk); l2_rst_n = 1; l2_s_wvalid = 0; l2_hold_w = 0;
        // v) ST_W_B_WAIT (4'd8)
        l2_hold_b = 1; @(negedge clk); l2_s_awvalid = 1;
        @(posedge clk); @(negedge clk); l2_s_awvalid = 0; l2_s_wvalid = 1; l2_s_wlast = 1;
        g = 0; while ((u_l2.state != 4'd8) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        l2_rst_n = 0; @(posedge clk); l2_rst_n = 1; l2_s_wvalid = 0; l2_hold_b = 0;

        // ---- 4. l1_cache_nb (WB+COH, WT+COH) & l1_cache_nb_axi_bridge ----
        @(negedge clk); nb_rst_n = 1'b0; nbw_cpu_v = 0; nbw_mv = 0; nbw_rsp_rdy = 1; nbw_mreq_rdy = 1;
        repeat(3) @(posedge clk); @(negedge clk); nb_rst_n = 1'b1; br_rst_n = 1'b1;

        // 4a. u_l1_wb: miss allocate dirty line, then coh_snoop_valid -> 249, 319-321!
        @(negedge clk); nbw_cpu_v = 1; nbw_cpu_we = 1; nbw_addr = 32'h0000_0000; nbw_wdata = 32'hDEAD_BEEF; nbw_be = 4'hF;
        @(posedge clk); @(negedge clk); nbw_cpu_v = 0;
        g = 0; while ((!nbw_mreq_v) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        @(posedge clk);
        @(negedge clk); nbw_mrsp_v = 1; nbw_mrsp_addr = 32'h0000_0000; nbw_mrsp_data = 256'h0;
        @(posedge clk); @(negedge clk); nbw_mrsp_v = 0;
        g = 0; while ((nbw_mocc != 0) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        // Snoop dirty line -> evicts to WB queue (lines 249, 319-321)!
        @(negedge clk); nbw_snp_v = 1; nbw_snp_addr = 32'h0000_0000; @(posedge clk);
        @(negedge clk); nbw_snp_v = 0;
        repeat(5) @(posedge clk);
        // Fallback unknown maint op -> lines 385-387
        @(negedge clk); nbw_mv = 1; nbw_mop = 5'b01111; nbw_maddr = 32'h0000_1000; @(posedge clk);
        @(negedge clk); nbw_mv = 0;
        // Toggle secondary store on invalid/mshr match + index store tag + load tag
        @(negedge clk); nbw_mv = 1; nbw_mop = 5'b01001; nbw_mtw = 32'h0060_0001; nbw_maddr = 32'h0; @(posedge clk);
        @(negedge clk); nbw_mop = 5'b00101; @(posedge clk);
        @(negedge clk); nbw_mv = 0;

        // 4b. u_l1_wt: primary write miss + secondary write merge to same line -> 500, 507-509, 525-526!
        @(negedge clk); nbt_mreq_rdy = 0; nbt_cpu_v = 1; nbt_cpu_we = 1; nbt_id = 4'h1; nbt_addr = 32'h0000_0000; nbt_wdata = 32'hAAAA_5555; nbt_be = 4'b0101;
        @(posedge clk); // primary MSHR allocated
        @(negedge clk); nbt_cpu_v = 1; nbt_cpu_we = 1; nbt_id = 4'h2; nbt_addr = 32'h0000_0004; nbt_wdata = 32'h5555_AAAA; nbt_be = 4'b1010;
        @(posedge clk); // secondary merged into same MSHR!
        @(negedge clk); nbt_cpu_v = 0;
        g = 0; while ((!nbt_mreq_v) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        nbt_mreq_rdy = 1; @(posedge clk);
        @(negedge clk); nbt_mrsp_v = 1; nbt_mrsp_addr = 32'h0000_0000; nbt_mrsp_data = {8{32'h1234_5678}};
        @(posedge clk); @(negedge clk); nbt_mrsp_v = 0; // hits lines 500, 507-509, 525-526!
        repeat(6) @(posedge clk);

        // 4c. u_br: ST_AW->ST_IDLE & ST_W->ST_IDLE resets + 256b data toggle + uncached read
        br_awready = 0; @(negedge clk); br_req_v = 1; br_req_we = 1; br_req_addr = 32'hAAAA_5540; br_req_wdata = {8{32'hAAAA_5555}};
        g = 0; while ((u_br.wr_state != 3'd1) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; br_req_v = 0; br_awready = 1;
        br_wready = 0; @(negedge clk); br_req_v = 1; br_req_we = 1; br_req_addr = 32'h5555_AA40; br_req_wdata = {8{32'h5555_AAAA}};
        g = 0; while ((u_br.wr_state != 3'd2) && g < 300) begin @(posedge clk); g = g + 1; end if (g >= 300) begin $display("TIMEOUT line=%0d!", `__LINE__); errors = errors + 1; end
        br_rst_n = 0; @(posedge clk); br_rst_n = 1; br_req_v = 0; br_wready = 1;

        // ---- 5. l1_cache_nb_cpu_axi (M0 & M1) ----
        repeat(3) @(posedge clk); cm_rst_n = 1'b1;

        // M0 (MULTI_OUTSTANDING=0): cached read miss, read hit, write miss, write hit, force_uncached_line invalidate + refill
        @(negedge clk); cm0_cval = 1; cm0_cop = 5'b10001; cm0_caddr = 32'h0000_0040;
        g=0; while (!cm0_cdone && g < 100) begin @(posedge clk); g=g+1; end
        @(negedge clk); cm0_cval = 0; @(posedge clk);
        // Repeat Hit_Inv on same addr -> force_line_exists=1 (line 241)
        @(negedge clk); cm0_cval = 1; cm0_cop = 5'b10001; cm0_caddr = 32'h0000_0040;
        g=0; while (!cm0_cdone && g < 100) begin @(posedge clk); g=g+1; end
        @(negedge clk); cm0_cval = 0; @(posedge clk);
        // Read forced line -> force_request_match=1 (244) & clears force_uncached_line_valid (458)!
        @(negedge clk); cm0_req = 1; cm0_we = 0; cm0_id = 4'h8; cm0_addr = 32'h0000_0040; cm0_unc = 0;
        g=0; while (!cm0_dok && g < 100) begin if (cm0_aok) begin @(negedge clk); cm0_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm0_req = 0; @(posedge clk);
        // Write hit & uncached & atomic on M0 -> covers lines 502-507
        @(negedge clk); cm0_req = 1; cm0_we = 1; cm0_id = 4'h0; cm0_addr = 32'h0000_0040; cm0_wdata = 32'hCAFE_BABE; cm0_unc = 0;
        g=0; while (!cm0_dok && g < 100) begin if (cm0_aok) begin @(negedge clk); cm0_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm0_req = 0; @(posedge clk);
        @(negedge clk); cm0_req = 1; cm0_we = 0; cm0_id = 4'h1; cm0_addr = 32'h0000_0040; cm0_atom = 1;
        g=0; while (!cm0_dok && g < 100) begin if (cm0_aok) begin @(negedge clk); cm0_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm0_req = 0; cm0_atom = 0; @(posedge clk);

        // M1 (MULTI_OUTSTANDING=1): blocking cpu_id[3]==0 read (515, 517) + force_uncached + concurrent load (cpu_id=8) + write
        @(negedge clk); cm1_cval = 1; cm1_cop = 5'b00001; cm1_caddr = 32'h0000_0080;
        g=0; while (!cm1_cdone && g < 100) begin @(posedge clk); g=g+1; end
        @(negedge clk); cm1_cval = 0; @(posedge clk);
        // Blocking read cpu_id=0 (hits 244, 458, 515, 517)
        @(negedge clk); cm1_req = 1; cm1_we = 0; cm1_id = 4'h0; cm1_addr = 32'h0000_0080;
        g=0; while (!cm1_dok && g < 100) begin if (cm1_aok) begin @(negedge clk); cm1_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm1_req = 0; @(posedge clk);
        // Nonblocking read + write + snoop
        @(negedge clk); cm1_req = 1; cm1_we = 0; cm1_id = 4'h8; cm1_addr = 32'h0000_00A0;
        g=0; while (!cm1_dok && g < 100) begin if (cm1_aok) begin @(negedge clk); cm1_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm1_req = 0; @(posedge clk);
        @(negedge clk); cm1_req = 1; cm1_we = 1; cm1_id = 4'h0; cm1_addr = 32'h0000_00A0; cm1_wdata = 32'h55AA_33CC;
        g=0; while (!cm1_dok && g < 100) begin if (cm1_aok) begin @(negedge clk); cm1_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm1_req = 0; @(posedge clk);
        // Legacy-uncacheable + coh snoop
        @(negedge clk); cm1_snp_v = 1; cm1_snp_a = 32'h0000_00A0; @(posedge clk);
        @(negedge clk); cm1_snp_v = 0;
        @(negedge clk); cm1_req = 1; cm1_we = 1; cm1_addr = 32'h4000_0000; cm1_wdata = 32'h1234_5678; cm1_unc = 1;
        g=0; while (!cm1_dok && g < 100) begin if (cm1_aok) begin @(negedge clk); cm1_req = 0; end @(posedge clk); g=g+1; end
        @(negedge clk); cm1_req = 0; cm1_unc = 0; @(posedge clk);

        // ---- 6. Extra AXI handshake/backpressure/error coverage across u_l2, u_br, u_dc, u_ic ----
        // 6a. u_br complete write (ST_IDLE -> ST_AW -> ST_W -> ST_B -> ST_IDLE) + read error + uncached read + stalls
        br_awready = 0; br_wready = 0; br_bvalid = 0; br_arready = 0;
        @(negedge clk); br_req_v = 1; br_req_we = 1; br_req_addr = 32'h0000_0400; br_req_wdata = {8{32'hCAFE_BABE}};
        @(posedge clk); @(negedge clk); br_req_v = 0;
        repeat(2) @(posedge clk); @(negedge clk); br_awready = 1;
        @(posedge clk); @(negedge clk); br_awready = 1; br_wready = 0; repeat(2) @(posedge clk);
        @(negedge clk); br_wready = 1;
        while (u_br.wr_state !== 3'd3) @(posedge clk);
        repeat(2) @(posedge clk); @(negedge clk); br_bvalid = 1; br_bresp = 2'b00;
        @(posedge clk); @(negedge clk); br_bvalid = 0;
        // u_br read: slot 0 uncached + arready stall + rresp=2'b10 error; plus slot 1 concurrent!
        br_arready = 0; br_force_uc = 1;
        @(negedge clk); br_req_v = 1; br_req_we = 0; br_req_addr = 32'h0000_0440;
        @(posedge clk); @(negedge clk); br_force_uc = 0; br_req_addr = 32'h0000_0480; // second read slot
        @(posedge clk); @(negedge clk); br_req_v = 0;
        repeat(2) @(posedge clk); @(negedge clk); br_arready = 1;
        @(posedge clk); @(posedge clk); @(negedge clk);
        br_rvalid = 1; br_rid = 4'd0; br_rdata = 32'h1234_5678; br_rresp = 2'b10; br_rlast = 1'b1;
        @(posedge clk); @(negedge clk); br_rlast = 1'b0;
        for (k = 0; k < 8; k = k + 1) begin
            br_rid = 4'd1; br_rdata = 32'hAAAA_0000 + k; br_rresp = (k == 7) ? 2'b10 : 2'b00; br_rlast = (k == 7);
            @(posedge clk);
        end
        @(negedge clk); br_rvalid = 0; br_rlast = 0; br_rresp = 0;

        // 6b. u_l2 read error + uncached s_rready=0 + partial wstrb + m_aw/m_w/m_ar stalls + berr
        l2_inj_rerr = 1; l2_s_rready = 0;
        @(negedge clk); l2_s_arid = 4'h2; l2_s_araddr = 32'h0000_0600; l2_s_arlen = 8'd1; l2_s_arcache = 4'hF; l2_s_arvalid = 1;
        g = 0; while ((!l2_s_arready) && g < 300) begin @(posedge clk); g = g + 1; end
        @(negedge clk); l2_s_arvalid = 0; repeat(4) @(posedge clk);
        @(negedge clk); l2_s_rready = 1;
        g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end
        l2_inj_rerr = 0; l2_hold_aw = 1; l2_inj_berr = 1;
        @(negedge clk); l2_s_awid = 4'h3; l2_s_awaddr = 32'h0000_0220; l2_s_awlen = 8'd0; l2_s_awcache = 4'hF; l2_s_awvalid = 1;
        @(posedge clk); @(negedge clk); l2_s_awvalid = 0; l2_s_wvalid = 1; l2_s_wstrb = 4'b0000; l2_s_wdata = 32'hFFFF_FFFF; l2_s_wlast = 1;
        @(posedge clk); @(negedge clk); l2_s_wvalid = 0; repeat(2) @(posedge clk);
        @(negedge clk); l2_hold_aw = 0;
        g = 0; while ((u_l2.state != 0) && g < 300) begin @(posedge clk); g = g + 1; end
        l2_inj_berr = 0;

        // 6c. u_dc & u_ic backpressure stalls and complete AXI handshakes
        // u_dc: Hit_Invalidate_D (5'b10001), coh_snoop across 4 ways while idle, dirty eviction completion through ax/w/b stalls
        dc_maint(5'b10001, 32'h0000_2000, 32'd0); // L636 Hit_Invalidate_D
        for (w = 0; w < 4; w = w + 1)
            dc_maint(5'b01001, (w << 11) | 32'h0000_0080, {9'd0, 1'b1, 1'b1, w[20:0] + 21'd16});
        for (w = 0; w < 4; w = w + 1) begin
            @(negedge clk); dc_snoop_v = 1'b1; dc_snoop_addr = (w << 11) | 32'h0000_0080; @(posedge clk);
        end
        @(negedge clk); dc_snoop_v = 1'b0;
        // Reinstall dirty ways at set 4 and force natural dirty eviction + refill with AXI ready=0 stalls (no reset!)
        for (w = 0; w < 4; w = w + 1)
            dc_maint(5'b01001, (w << 11) | 32'h0000_0080, {9'd0, 1'b1, 1'b1, w[20:0] + 21'd20});
        dc_hold_ax = 1'b1; dc_wready = 1'b0; dc_hold_b = 1'b1;
        @(negedge clk); dc_req = 1; dc_we = 0; dc_addr = 32'h0004_0080; dc_unc = 0;
        repeat(3) @(posedge clk); @(negedge clk); dc_hold_ax = 1'b0;
        g = 0; while (u_dc.state != 5'd3 && g < 300) begin @(posedge clk); g = g + 1; end // WAIT WRITEBACK_DATA
        repeat(2) @(posedge clk); @(negedge clk); dc_wready = 1'b1;
        g = 0; while (u_dc.state != 5'd4 && g < 300) begin @(posedge clk); g = g + 1; end // WAIT WRITEBACK_RESP
        repeat(2) @(posedge clk); @(negedge clk); dc_hold_b = 1'b0; dc_hold_ax = 1'b1; // hold REFILL_REQ AR
        g = 0; while (u_dc.state != 5'd5 && g < 300) begin @(posedge clk); g = g + 1; end
        repeat(2) @(posedge clk); @(negedge clk); dc_hold_ax = 1'b0;
        g = 0; while (!dc_dok && g < 300) begin if (dc_aok) begin @(negedge clk); dc_req = 0; end @(posedge clk); g = g + 1; end
        @(negedge clk); dc_req = 0; @(posedge clk);

        // u_ic: normal stalled MISS/REFILL completion, uncached rresp error, and maint while !ic_req
        ic_hold_ar = 1'b1; ic_hold_r = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_8200; ic_unc = 0;
        repeat(3) @(posedge clk); @(negedge clk); ic_hold_ar = 1'b0;
        repeat(3) @(posedge clk); @(negedge clk); ic_hold_r = 1'b0;
        g = 0; while (!ic_dok && g < 300) begin if (ic_aok) begin @(negedge clk); ic_req = 0; end @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; @(posedge clk);
        // Uncached error
        ic_inject_err = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_8400; ic_unc = 1'b1;
        g = 0; while (!(ic_dok || ic_berr) && g < 300) begin if (ic_aok) begin @(negedge clk); ic_req = 0; end @(posedge clk); g = g + 1; end
        @(negedge clk); ic_req = 0; ic_inject_err = 1'b0; @(posedge clk);
        ic_maint(5'b00100, 32'h0000_8200, 32'd0); // maint_req while !cpu_req
        // Flush on delayed-arready miss
        ic_hold_ar = 1'b1; ic_hold_r = 1'b1;
        @(negedge clk); ic_req = 1; ic_addr = 32'h0000_8600; ic_unc = 0;
        repeat(3) @(posedge clk); @(negedge clk); ic_flush = 1; @(posedge clk); @(negedge clk); ic_flush = 0;
        ic_hold_ar = 0; ic_hold_r = 0; ic_req = 0; repeat(20) @(posedge clk);

        if (errors == 0) $display("REGRESSION_TEST_SUCCESS cache_subsystem_cov");
        else $display("REGRESSION_TEST_FAILED cache_subsystem_cov errors=%0d", errors);
        $finish;
    end
endmodule
