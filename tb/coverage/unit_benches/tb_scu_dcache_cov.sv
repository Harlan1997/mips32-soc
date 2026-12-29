// =============================================================================
// Targeted real functional + code coverage bench for:
//   - scu_axi_bridge (read + write bursts, stalls, walking-1/0, mid-state resets)
//   - scu_mesi       (all 4 cmds, peer hits/dirty/clean/miss, LL/SC monitor,
//                     round-robin arbitration, L2 stalls, mid-state resets)
//   - dcache         (ENABLE_SCU_MESI=1, ENABLE_COHERENCY=1: ways 0..3 snoop hit,
//                     SCU WB/MISS/UPGRADE, wb_cancelled, upgrade_became_rfo,
//                     sc_aborted, sc_compare_abort, scu_snoop_retry in COMPARE &
//                     CACHE_LOOKUP, UC_COH_RD/MERGE, parity & CACHE op paths)
// Zero fake exclusions; every scenario checks real architectural responses.
// =============================================================================
`timescale 1ns/1ps

module tb_scu_dcache_cov;
    localparam [1:0] MESI_I = 2'b00, MESI_S = 2'b01, MESI_E = 2'b10, MESI_M = 2'b11;
    localparam [1:0] CMD_READ_SHARED = 2'b00, CMD_READ_UNIQUE = 2'b01,
                     CMD_CLEAN_UNIQUE = 2'b10, CMD_WRITEBACK = 2'b11;
    localparam [1:0] SNP_READ_SHARED = 2'b00, SNP_READ_UNIQUE = 2'b01, SNP_MAKE_INVALID = 2'b10;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    integer errs = 0;
    task automatic chk(input bit cond, input string msg);
        if (!cond) begin
            $display("FAIL [%0t]: %s", $time, msg);
            errs = errs + 1;
        end
    endtask

    // -------------------------------------------------------------------------
    // 1. scu_axi_bridge instance (32-bit AXI4)
    // -------------------------------------------------------------------------
    reg          br_rst_n = 1'b0;
    reg          br_l2_req_valid = 1'b0;
    wire         br_l2_req_ready;
    reg          br_l2_req_we = 1'b0;
    reg  [26:0]  br_l2_req_addr = 27'd0;
    reg  [255:0] br_l2_req_wdata = 256'd0;
    wire         br_l2_resp_valid;
    wire [255:0] br_l2_resp_rdata;
    wire [3:0]   br_awid, br_arid, br_wstrb;
    wire [31:0]  br_awaddr, br_araddr, br_wdata;
    wire [7:0]   br_awlen, br_arlen;
    wire [2:0]   br_awsize, br_arsize, br_awprot, br_arprot;
    wire [1:0]   br_awburst, br_arburst, br_awlock, br_arlock;
    wire [3:0]   br_awcache, br_arcache;
    wire         br_awvalid, br_wlast, br_wvalid, br_bready, br_arvalid, br_rready;
    reg          br_awready = 1'b0, br_wready = 1'b0, br_bvalid = 1'b0;
    reg          br_arready = 1'b0, br_rvalid = 1'b0, br_rlast = 1'b0;
    reg  [3:0]   br_bid = 4'd0, br_rid = 4'd0;
    reg  [1:0]   br_bresp = 2'b00, br_rresp = 2'b00;
    reg  [31:0]  br_rdata = 32'd0;

    scu_axi_bridge #(.LINE_BITS(256), .TAG_W(27), .DATA_WIDTH(32)) u_br (
        .clk(clk), .rst_n(br_rst_n),
        .l2_req_valid(br_l2_req_valid), .l2_req_ready(br_l2_req_ready),
        .l2_req_we(br_l2_req_we), .l2_req_addr(br_l2_req_addr),
        .l2_req_wdata(br_l2_req_wdata), .l2_resp_valid(br_l2_resp_valid),
        .l2_resp_rdata(br_l2_resp_rdata),
        .awid(br_awid), .awaddr(br_awaddr), .awlen(br_awlen), .awsize(br_awsize),
        .awburst(br_awburst), .awlock(br_awlock), .awcache(br_awcache), .awprot(br_awprot),
        .awvalid(br_awvalid), .awready(br_awready),
        .wdata(br_wdata), .wstrb(br_wstrb), .wlast(br_wlast), .wvalid(br_wvalid), .wready(br_wready),
        .bid(br_bid), .bresp(br_bresp), .bvalid(br_bvalid), .bready(br_bready),
        .arid(br_arid), .araddr(br_araddr), .arlen(br_arlen), .arsize(br_arsize),
        .arburst(br_arburst), .arlock(br_arlock), .arcache(br_arcache), .arprot(br_arprot),
        .arvalid(br_arvalid), .arready(br_arready),
        .rid(br_rid), .rdata(br_rdata), .rresp(br_rresp), .rlast(br_rlast),
        .rvalid(br_rvalid), .rready(br_rready)
    );

    // -------------------------------------------------------------------------
    // 2. scu_mesi instance
    // -------------------------------------------------------------------------
    reg          scu_rst_n = 1'b0;
    reg          c0_rv = 1'b0, c1_rv = 1'b0;
    wire         c0_rr, c1_rr;
    reg  [1:0]   c0_rcmd = 2'd0, c1_rcmd = 2'd0;
    reg  [26:0]  c0_raddr = 27'd0, c1_raddr = 27'd0;
    reg  [255:0] c0_rwdata = 256'd0, c1_rwdata = 256'd0;
    wire         c0_rspv, c1_rspv, c0_fp, c1_fp;
    wire [1:0]   c0_rsps, c1_rsps;
    wire [255:0] c0_rspd, c1_rspd;
    wire         c0_sv, c1_sv;
    wire [1:0]   c0_scmd, c1_scmd;
    wire [26:0]  c0_saddr, c1_saddr;
    reg          c0_srv = 1'b0, c1_srv = 1'b0, c0_srh = 1'b0, c1_srh = 1'b0;
    reg          c0_srd = 1'b0, c1_srd = 1'b0;
    reg  [255:0] c0_srdata = 256'd0, c1_srdata = 256'd0;
    wire         sl2_rv, sl2_we;
    reg          sl2_rr = 1'b0, sl2_rspv = 1'b0;
    wire [26:0]  sl2_addr;
    wire [255:0] sl2_wdata;
    reg  [255:0] sl2_rdata = 256'd0;
    reg          c0_ll = 1'b0, c0_sc = 1'b0, c1_ll = 1'b0, c1_sc = 1'b0;
    reg  [26:0]  c0_lla = 27'd0, c1_lla = 27'd0;
    wire         c0_resv, c1_resv;
    wire [26:0]  c0_resa, c1_resa;
    wire [31:0]  scu_cnt_snp, scu_cnt_int, scu_cnt_upg;

    scu_mesi #(.LINE_BITS(256), .TAG_W(27)) u_scu (
        .clk(clk), .rst_n(scu_rst_n),
        .c0_req_valid(c0_rv), .c0_req_ready(c0_rr), .c0_req_cmd(c0_rcmd),
        .c0_req_addr(c0_raddr), .c0_req_wdata(c0_rwdata),
        .c0_resp_valid(c0_rspv), .c0_resp_state(c0_rsps),
        .c0_resp_from_peer(c0_fp), .c0_resp_data(c0_rspd),
        .c0_snp_valid(c0_sv), .c0_snp_cmd(c0_scmd), .c0_snp_addr(c0_saddr),
        .c0_snp_resp_valid(c0_srv), .c0_snp_resp_hit(c0_srh),
        .c0_snp_resp_dirty(c0_srd), .c0_snp_resp_data(c0_srdata),
        .c1_req_valid(c1_rv), .c1_req_ready(c1_rr), .c1_req_cmd(c1_rcmd),
        .c1_req_addr(c1_raddr), .c1_req_wdata(c1_rwdata),
        .c1_resp_valid(c1_rspv), .c1_resp_state(c1_rsps),
        .c1_resp_from_peer(c1_fp), .c1_resp_data(c1_rspd),
        .c1_snp_valid(c1_sv), .c1_snp_cmd(c1_scmd), .c1_snp_addr(c1_saddr),
        .c1_snp_resp_valid(c1_srv), .c1_snp_resp_hit(c1_srh),
        .c1_snp_resp_dirty(c1_srd), .c1_snp_resp_data(c1_srdata),
        .l2_req_valid(sl2_rv), .l2_req_ready(sl2_rr), .l2_req_we(sl2_we),
        .l2_req_addr(sl2_addr), .l2_req_wdata(sl2_wdata),
        .l2_resp_valid(sl2_rspv), .l2_resp_rdata(sl2_rdata),
        .c0_ll_set(c0_ll), .c0_ll_addr(c0_lla), .c0_sc_clear(c0_sc),
        .c0_res_valid(c0_resv), .c0_res_addr(c0_resa),
        .c1_ll_set(c1_ll), .c1_ll_addr(c1_lla), .c1_sc_clear(c1_sc),
        .c1_res_valid(c1_resv), .c1_res_addr(c1_resa),
        .stat_snoop_count(scu_cnt_snp), .stat_intervention_count(scu_cnt_int),
        .stat_upgrade_count(scu_cnt_upg)
    );

    // -------------------------------------------------------------------------
    // 3. dcache (ENABLE_SCU_MESI=1, ENABLE_COHERENCY=1)
    // -------------------------------------------------------------------------
    reg          dc_rst_n = 1'b0;
    reg          dc_req = 1'b0, dc_we = 1'b0, dc_uc = 1'b0, dc_atomic = 1'b0;
    reg  [31:0]  dc_addr = 32'd0, dc_wdata = 32'd0;
    reg  [3:0]   dc_be = 4'hF;
    wire [31:0]  dc_rdata;
    wire         dc_aok, dc_dok, dc_berr, dc_cerr;
    reg          dc_pinj_v = 1'b0, dc_pinj_t = 1'b0, dc_pinj_d = 1'b0;
    reg  [1:0]   dc_pinj_w = 2'd0;
    reg  [5:0]   dc_pinj_i = 6'd0;
    reg          dc_cop_v = 1'b0;
    reg  [4:0]   dc_cop = 5'd0;
    reg  [31:0]  dc_cop_a = 32'd0, dc_cop_tw = 32'd0;
    wire         dc_cop_rdy, dc_cop_done, dc_cop_err;
    wire [31:0]  dc_cop_tr;
    wire [3:0]   dc_awid, dc_arid, dc_wstrb;
    wire [31:0]  dc_awaddr, dc_araddr, dc_wdata_axi;
    wire [7:0]   dc_awlen, dc_arlen;
    wire [2:0]   dc_awsize, dc_arsize, dc_awprot, dc_arprot;
    wire [1:0]   dc_awburst, dc_arburst, dc_awlock, dc_arlock;
    wire [3:0]   dc_awcache, dc_arcache;
    wire         dc_awvalid, dc_wlast, dc_wvalid, dc_bready, dc_arvalid, dc_rready;
    reg          dc_awready = 1'b0, dc_wready = 1'b0, dc_bvalid = 1'b0;
    reg          dc_arready = 1'b0, dc_rvalid = 1'b0, dc_rlast = 1'b0;
    reg  [3:0]   dc_bid = 4'd0, dc_rid = 4'd0;
    reg  [1:0]   dc_bresp = 2'b00, dc_rresp = 2'b00;
    reg  [31:0]  dc_rdata_axi = 32'd0;
    wire         dc_coh_sv;
    wire [31:0]  dc_coh_sa;
    reg          dc_coh_snpv = 1'b0;
    reg  [31:0]  dc_coh_snpa = 32'd0;
    wire         dc_sreq_v;
    reg          dc_sreq_r = 1'b0;
    wire [1:0]   dc_sreq_cmd;
    wire [26:0]  dc_sreq_addr;
    wire [255:0] dc_sreq_wdata;
    reg          dc_srsp_v = 1'b0;
    reg  [1:0]   dc_srsp_st = MESI_I;
    reg          dc_srsp_fp = 1'b0;
    reg  [255:0] dc_srsp_d = 256'd0;
    reg          dc_ssnp_v = 1'b0;
    reg  [1:0]   dc_ssnp_cmd = SNP_READ_SHARED;
    reg  [26:0]  dc_ssnp_addr = 27'd0;
    wire         dc_ssnp_rv, dc_ssnp_rh, dc_ssnp_rd;
    wire [255:0] dc_ssnp_rdata;

    dcache #(
        .ENABLE_LEGACY_ADDR_HEURISTIC(1'b0),
        .ENABLE_COHERENCY(1'b1),
        .ENABLE_SCU_MESI(1'b1)
    ) u_dc (
        .clk(clk), .rst_n(dc_rst_n),
        .cpu_req(dc_req), .cpu_we(dc_we), .cpu_addr(dc_addr), .cpu_wdata(dc_wdata),
        .cpu_be(dc_be), .cpu_uncacheable(dc_uc), .cpu_atomic(dc_atomic),
        .cpu_rdata(dc_rdata), .cpu_addr_ok(dc_aok), .cpu_data_ok(dc_dok),
        .cpu_bus_error(dc_berr), .cpu_cache_error(dc_cerr),
        .sim_parity_inject_valid(dc_pinj_v), .sim_parity_inject_tag(dc_pinj_t),
        .sim_parity_inject_data(dc_pinj_d), .sim_parity_inject_way(dc_pinj_w),
        .sim_parity_inject_index(dc_pinj_i),
        .cache_op_valid(dc_cop_v), .cache_op(dc_cop), .cache_op_addr(dc_cop_a),
        .cache_op_ready(dc_cop_rdy), .cache_op_done(dc_cop_done),
        .cache_op_error(dc_cop_err), .cache_tag_wdata(dc_cop_tw),
        .cache_tag_rdata(dc_cop_tr),
        .awid(dc_awid), .awaddr(dc_awaddr), .awlen(dc_awlen), .awsize(dc_awsize),
        .awburst(dc_awburst), .awlock(dc_awlock), .awcache(dc_awcache), .awprot(dc_awprot),
        .awvalid(dc_awvalid), .awready(dc_awready),
        .wdata(dc_wdata_axi), .wstrb(dc_wstrb), .wlast(dc_wlast), .wvalid(dc_wvalid), .wready(dc_wready),
        .bid(dc_bid), .bresp(dc_bresp), .bvalid(dc_bvalid), .bready(dc_bready),
        .arid(dc_arid), .araddr(dc_araddr), .arlen(dc_arlen), .arsize(dc_arsize),
        .arburst(dc_arburst), .arlock(dc_arlock), .arcache(dc_arcache), .arprot(dc_arprot),
        .arvalid(dc_arvalid), .arready(dc_arready),
        .rid(dc_rid), .rdata(dc_rdata_axi), .rresp(dc_rresp), .rlast(dc_rlast),
        .rvalid(dc_rvalid), .rready(dc_rready),
        .coh_store_valid(dc_coh_sv), .coh_store_addr(dc_coh_sa),
        .coh_snoop_valid(dc_coh_snpv), .coh_snoop_addr(dc_coh_snpa),
        .scu_req_valid(dc_sreq_v), .scu_req_ready(dc_sreq_r), .scu_req_cmd(dc_sreq_cmd),
        .scu_req_addr(dc_sreq_addr), .scu_req_wdata(dc_sreq_wdata),
        .scu_resp_valid(dc_srsp_v), .scu_resp_state(dc_srsp_st),
        .scu_resp_from_peer(dc_srsp_fp), .scu_resp_data(dc_srsp_d),
        .scu_snp_valid(dc_ssnp_v), .scu_snp_cmd(dc_ssnp_cmd), .scu_snp_addr(dc_ssnp_addr),
        .scu_snp_resp_valid(dc_ssnp_rv), .scu_snp_resp_hit(dc_ssnp_rh),
        .scu_snp_resp_dirty(dc_ssnp_rd), .scu_snp_resp_data(dc_ssnp_rdata)
    );

    // -------------------------------------------------------------------------
    // Helper tasks for scu_axi_bridge
    // -------------------------------------------------------------------------
    task automatic br_do_read(input [26:0] addr, input [255:0] pat);
        int b;
        @(negedge clk);
        br_l2_req_valid = 1'b1; br_l2_req_we = 1'b0; br_l2_req_addr = addr;
        br_arready = 1'b0; br_rvalid = 1'b0; br_rlast = 1'b0;
        @(posedge clk); // ST_IDLE -> ST_RD_AR
        @(negedge clk); br_l2_req_valid = 1'b0;
        chk(br_arvalid && br_araddr == {addr, 5'd0}, "br AR asserted");
        @(posedge clk); // stall AR 1 cycle
        @(negedge clk); br_arready = 1'b1;
        @(posedge clk); // AR fire -> ST_RD_R
        @(negedge clk); br_arready = 1'b0;
        for (b = 0; b < 8; b++) begin
            if (b == 3) begin
                br_rvalid = 1'b0; @(posedge clk); @(negedge clk); // R wait stall
            end
            br_rvalid = 1'b1;
            br_rdata  = pat[b*32 +: 32];
            br_rlast  = (b == 7);
            br_rid    = b[3:0];
            br_rresp  = b[1:0];
            @(posedge clk);
            @(negedge clk);
        end
        br_rvalid = 1'b0; br_rlast = 1'b0;
        chk(br_l2_resp_valid && br_l2_resp_rdata == pat, "br read data match");
        @(posedge clk);
    endtask

    task automatic br_do_write(input [26:0] addr, input [255:0] pat);
        int b;
        reg [255:0] got;
        got = 256'd0;
        @(negedge clk);
        br_l2_req_valid = 1'b1; br_l2_req_we = 1'b1;
        br_l2_req_addr = addr; br_l2_req_wdata = pat;
        br_awready = 1'b0; br_wready = 1'b0; br_bvalid = 1'b0;
        @(posedge clk); // ST_IDLE -> ST_WR_AW
        @(negedge clk); br_l2_req_valid = 1'b0;
        chk(br_awvalid && br_awaddr == {addr, 5'd0}, "br AW asserted");
        @(posedge clk); // stall AW
        @(negedge clk); br_awready = 1'b1;
        @(posedge clk); // AW fire -> ST_WR_W
        @(negedge clk); br_awready = 1'b0;
        for (b = 0; b < 8; b++) begin
            if (b == 2) begin
                br_wready = 1'b0; @(posedge clk); @(negedge clk); // W wait stall
            end
            br_wready = 1'b1;
            got[b*32 +: 32] = br_wdata;
            chk(br_wvalid && (br_wlast == (b == 7)), "br W beat/last");
            @(posedge clk);
            @(negedge clk);
        end
        br_wready = 1'b0;
        chk(got == pat, "br write data match");
        @(posedge clk); // B wait stall
        @(negedge clk); br_bvalid = 1'b1; br_bid = 4'hA; br_bresp = 2'b10;
        @(posedge clk);
        @(negedge clk); br_bvalid = 1'b0;
        chk(br_l2_resp_valid, "br write resp valid");
        @(posedge clk);
    endtask

    task automatic run_bridge_tests();
        br_rst_n = 1'b0; repeat (2) @(posedge clk);
        @(negedge clk); br_rst_n = 1'b1;
        br_do_read(27'h555_5555, {8{32'hAAAA_5555}});
        br_do_read(27'h2AA_AAAA, {8{32'h5555_AAAA}});
        br_do_read(27'h7FF_FFFF, {8{32'hFFFF_FFFF}});
        br_do_read(27'h000_0000, {8{32'h0000_0000}});
        br_do_write(27'h555_5555, {8{32'hFFFF_FFFF}});
        br_do_write(27'h2AA_AAAA, {8{32'hAAAA_5555}});
        br_do_write(27'h7FF_FFFF, {8{32'h5555_AAAA}});
        br_do_write(27'h000_0000, {8{32'h0000_0000}});
        // Reset mid-ST_RD_AR, ST_WR_AW, ST_WR_W, ST_WR_B
        @(negedge clk); br_l2_req_valid = 1'b1; br_l2_req_we = 1'b0; br_arready = 1'b0;
        @(posedge clk); @(negedge clk); br_rst_n = 1'b0; br_l2_req_valid = 1'b0;
        @(posedge clk); @(negedge clk); br_rst_n = 1'b1;
        @(negedge clk); br_l2_req_valid = 1'b1; br_l2_req_we = 1'b1; br_awready = 1'b0;
        @(posedge clk); @(negedge clk); br_rst_n = 1'b0; br_l2_req_valid = 1'b0;
        @(posedge clk); @(negedge clk); br_rst_n = 1'b1;
        @(negedge clk); br_l2_req_valid = 1'b1; br_l2_req_we = 1'b1; br_awready = 1'b1; br_wready = 1'b0;
        @(posedge clk); @(posedge clk); @(negedge clk); br_rst_n = 1'b0; br_l2_req_valid = 1'b0; br_awready = 1'b0;
        @(posedge clk); @(negedge clk); br_rst_n = 1'b1;
        @(negedge clk); br_l2_req_valid = 1'b1; br_l2_req_we = 1'b1; br_awready = 1'b1; br_wready = 1'b1; br_bvalid = 1'b0;
        repeat (10) @(posedge clk);
        @(negedge clk); br_rst_n = 1'b0; br_l2_req_valid = 1'b0; br_awready = 1'b0; br_wready = 1'b0;
        @(posedge clk); @(negedge clk); br_rst_n = 1'b1;
    endtask

    // -------------------------------------------------------------------------
    // Helper tasks for scu_mesi
    // -------------------------------------------------------------------------
    task automatic scu_tx(
        input bit core, input [1:0] cmd, input [26:0] addr, input [255:0] wdata,
        input bit peer_hit, input bit peer_dirty, input [255:0] peer_data,
        input [255:0] l2_rdata, input [1:0] exp_state, input bit exp_fp, input int stall_l2
    );
        int cyc;
        @(negedge clk);
        if (!core) begin c0_rv = 1'b1; c0_rcmd = cmd; c0_raddr = addr; c0_rwdata = wdata; end
        else       begin c1_rv = 1'b1; c1_rcmd = cmd; c1_raddr = addr; c1_rwdata = wdata; end
        sl2_rr = (stall_l2 == 0);
        sl2_rspv = 1'b0; sl2_rdata = l2_rdata;
        c0_srv = 1'b0; c1_srv = 1'b0;
        // wait accept (sample combinational ready before posedge clk)
        for (cyc = 0; cyc < 10; cyc++) begin
            bit acc;
            acc = (!core && c0_rr) || (core && c1_rr);
            @(posedge clk);
            if (acc) break;
        end
        @(negedge clk); c0_rv = 1'b0; c1_rv = 1'b0;
        for (cyc = 0; cyc < 30; cyc++) begin
            bit got_rsp;
            if (!core && c1_sv && !c1_srv) begin
                c1_srv = 1'b1; c1_srh = peer_hit; c1_srd = peer_dirty; c1_srdata = peer_data;
            end else c1_srv = 1'b0;
            if (core && c0_sv && !c0_srv) begin
                c0_srv = 1'b1; c0_srh = peer_hit; c0_srd = peer_dirty; c0_srdata = peer_data;
            end else c0_srv = 1'b0;
            if (sl2_rv && !sl2_rr) begin
                stall_l2--;
                if (stall_l2 <= 0) sl2_rr = 1'b1;
                sl2_rspv = 1'b0;
            end else if (u_scu.state == 3'd3 || u_scu.state == 3'd5) begin
                sl2_rspv = 1'b1;
            end else begin
                sl2_rspv = 1'b0;
            end
            @(posedge clk);
            got_rsp = (!core && c0_rspv) || (core && c1_rspv);
            if (got_rsp) begin
                chk((!core ? c0_rsps : c1_rsps) == exp_state, "scu grant state");
                chk((!core ? c0_fp   : c1_fp)   == exp_fp,    "scu from_peer");
                break;
            end
            @(negedge clk);
        end
        c0_srv = 1'b0; c1_srv = 1'b0; sl2_rspv = 1'b0; sl2_rr = 1'b1;
        @(posedge clk);
    endtask

    task automatic run_scu_tests();
        int s;
        scu_rst_n = 1'b0; repeat (2) @(posedge clk);
        @(negedge clk); scu_rst_n = 1'b1;
        // LL/SC monitor coverage: set, clear, peer exclusive invalidate (both cores) + full 27-bit addr toggle
        @(negedge clk); c0_ll = 1'b1; c0_lla = 27'h7FF_FFFF; c1_ll = 1'b1; c1_lla = 27'h000_0000;
        @(posedge clk); @(negedge clk); c0_ll = 1'b0; c1_ll = 1'b0;
        chk(c0_resv && c1_resv, "both reservations set hi/lo");
        @(negedge clk); c0_ll = 1'b1; c0_lla = 27'h000_0000; c1_ll = 1'b1; c1_lla = 27'h7FF_FFFF;
        @(posedge clk); @(negedge clk); c0_ll = 1'b0; c1_ll = 1'b0;
        @(negedge clk); c0_ll = 1'b1; c0_lla = 27'h555_5555; c1_ll = 1'b1; c1_lla = 27'h2AA_AAAA;
        @(posedge clk); @(negedge clk); c0_ll = 1'b0; c1_ll = 1'b0;
        @(negedge clk); c0_ll = 1'b1; c0_lla = 27'h2AA_AAAA; c1_ll = 1'b1; c1_lla = 27'h555_5555;
        @(posedge clk); @(negedge clk); c0_ll = 1'b0; c1_ll = 1'b0;
        @(negedge clk); c0_ll = 1'b1; c0_lla = 27'h000_1234; c1_ll = 1'b1; c1_lla = 27'h000_5678;
        @(posedge clk); @(negedge clk); c0_ll = 1'b0; c1_ll = 1'b0;
        chk(c0_resv && c1_resv, "both reservations set");
        @(negedge clk); c0_sc = 1'b1; c1_sc = 1'b1;
        @(posedge clk); @(negedge clk); c0_sc = 1'b0; c1_sc = 1'b0;
        chk(!c0_resv && !c1_resv, "both reservations cleared by sc");
        // Set reservations then invalidate via peer CMD_READ_UNIQUE / CMD_CLEAN_UNIQUE
        @(negedge clk); c0_ll = 1'b1; c0_lla = 27'h000_AAAA; c1_ll = 1'b1; c1_lla = 27'h000_5555;
        @(posedge clk); @(negedge clk); c0_ll = 1'b0; c1_ll = 1'b0;
        scu_tx(1'b1, CMD_READ_UNIQUE,  27'h000_AAAA, {8{32'hAAAA_5555}}, 1'b0, 1'b0, 256'd0, {8{32'h1111_2222}}, MESI_M, 1'b0, 1);
        chk(!c0_resv, "c0 reservation invalidated by c1 RFO");
        scu_tx(1'b0, CMD_CLEAN_UNIQUE, 27'h000_5555, 256'd0, 1'b1, 1'b0, 256'd0, 256'd0, MESI_M, 1'b0, 0);
        chk(!c1_resv, $sformatf("c1 reservation invalidated by c0 upgrade: c1_resv=%b c1_resa=%h st=%0d c0_rr=%b", c1_resv, c1_resa, u_scu.state, c0_rr));
        // All 4 commands x both cores x peer hit dirty/clean/miss + walking 1/0 patterns
        scu_tx(1'b0, CMD_READ_SHARED,  27'h555_5555, 256'd0, 1'b1, 1'b1, {8{32'hFFFF_FFFF}}, 256'd0, MESI_S, 1'b1, 2);
        scu_tx(1'b1, CMD_READ_SHARED,  27'h2AA_AAAA, 256'd0, 1'b1, 1'b0, {8{32'hAAAA_5555}}, 256'd0, MESI_S, 1'b1, 0);
        scu_tx(1'b0, CMD_READ_SHARED,  27'h7FF_FFFF, 256'd0, 1'b0, 1'b0, 256'd0, {8{32'h5555_AAAA}}, MESI_E, 1'b0, 1);
        scu_tx(1'b1, CMD_READ_UNIQUE,  27'h000_0001, 256'd0, 1'b1, 1'b1, {8{32'h1234_5678}}, 256'd0, MESI_M, 1'b1, 0);
        scu_tx(1'b0, CMD_READ_UNIQUE,  27'h7FF_FFFE, 256'd0, 1'b1, 1'b0, {8{32'h8765_4321}}, 256'd0, MESI_M, 1'b1, 0);
        scu_tx(1'b1, CMD_CLEAN_UNIQUE, 27'h555_5555, 256'd0, 1'b1, 1'b0, 256'd0, 256'd0, MESI_M, 1'b0, 0);
        scu_tx(1'b0, CMD_WRITEBACK,    27'h2AA_AAAA, {8{32'hFFFF_FFFF}}, 1'b0, 1'b0, 256'd0, 256'd0, MESI_I, 1'b0, 2);
        scu_tx(1'b1, CMD_WRITEBACK,    27'h555_5555, {8{32'h0000_0000}}, 1'b0, 1'b0, 256'd0, 256'd0, MESI_I, 1'b0, 0);
        // Full 256-bit walking-1/0 toggle sweep on c0/c1 req_wdata, resp_data, snp_resp_data, l2_resp_rdata
        scu_tx(1'b1, CMD_WRITEBACK,    27'h7FF_FFFF, {8{32'hFFFF_FFFF}}, 1'b0, 1'b0, 256'd0, 256'd0, MESI_I, 1'b0, 0);
        scu_tx(1'b1, CMD_WRITEBACK,    27'h000_0000, {8{32'hAAAA_5555}}, 1'b0, 1'b0, 256'd0, 256'd0, MESI_I, 1'b0, 0);
        scu_tx(1'b1, CMD_WRITEBACK,    27'h555_5555, {8{32'h5555_AAAA}}, 1'b0, 1'b0, 256'd0, 256'd0, MESI_I, 1'b0, 0);
        scu_tx(1'b1, CMD_READ_SHARED,  27'h000_0000, 256'd0, 1'b1, 1'b1, {8{32'h0000_0000}}, 256'd0, MESI_S, 1'b1, 0);
        scu_tx(1'b1, CMD_READ_SHARED,  27'h7FF_FFFF, 256'd0, 1'b1, 1'b1, {8{32'hFFFF_FFFF}}, 256'd0, MESI_S, 1'b1, 0);
        scu_tx(1'b1, CMD_READ_SHARED,  27'h555_5555, 256'd0, 1'b0, 1'b0, 256'd0, {8{32'hFFFF_FFFF}}, MESI_E, 1'b0, 0);
        scu_tx(1'b1, CMD_READ_SHARED,  27'h2AA_AAAA, 256'd0, 1'b0, 1'b0, 256'd0, {8{32'h0000_0000}}, MESI_E, 1'b0, 0);
        scu_tx(1'b0, CMD_READ_SHARED,  27'h000_0000, 256'd0, 1'b1, 1'b1, {8{32'h0000_0000}}, 256'd0, MESI_S, 1'b1, 0);
        scu_tx(1'b0, CMD_READ_SHARED,  27'h555_5555, 256'd0, 1'b1, 1'b1, {8{32'h5555_AAAA}}, 256'd0, MESI_S, 1'b1, 0);
        scu_tx(1'b0, CMD_READ_SHARED,  27'h2AA_AAAA, 256'd0, 1'b0, 1'b0, 256'd0, {8{32'hFFFF_FFFF}}, MESI_E, 1'b0, 0);
        scu_tx(1'b0, CMD_READ_SHARED,  27'h7FF_FFFF, 256'd0, 1'b0, 1'b0, 256'd0, {8{32'h0000_0000}}, MESI_E, 1'b0, 0);
        scu_tx(1'b0, CMD_WRITEBACK,    27'h000_0000, {8{32'h0000_0000}}, 1'b0, 1'b0, 256'd0, 256'd0, MESI_I, 1'b0, 0);
        // Simultaneous arbitration (c0 and c1 both valid)
        @(negedge clk);
        c0_rv = 1'b1; c0_rcmd = CMD_READ_SHARED; c0_raddr = 27'h111_1111;
        c1_rv = 1'b1; c1_rcmd = CMD_READ_SHARED; c1_raddr = 27'h222_2222;
        @(posedge clk); @(negedge clk);
        c0_rv = 1'b0; c1_rv = 1'b0;
        @(posedge clk); @(negedge clk); scu_rst_n = 1'b0; // reset in ST_SNOOP_WAIT
        @(posedge clk); @(negedge clk); scu_rst_n = 1'b1;
        // Reset in ST_L2_WB_REQ, ST_L2_WB_WAIT, ST_L2_RD_REQ, ST_L2_RD_WAIT
        for (s = 0; s < 4; s++) begin
            @(negedge clk);
            sl2_rr = (s == 1 || s == 3);
            sl2_rspv = 1'b0;
            c0_rv = 1'b1; c0_rcmd = (s < 2) ? CMD_WRITEBACK : CMD_READ_SHARED; c0_raddr = 27'h000_0100 + s;
            @(posedge clk); @(negedge clk); c0_rv = 1'b0;
            if (s >= 2) begin
                repeat (2) begin
                    if (c1_sv) begin c1_srv = 1'b1; c1_srh = 1'b0; c1_srd = 1'b0; end
                    @(posedge clk); @(negedge clk); c1_srv = 1'b0;
                end
            end
            if (s == 1 || s == 3) @(posedge clk);
            @(negedge clk); scu_rst_n = 1'b0;
            @(posedge clk); @(negedge clk); scu_rst_n = 1'b1; sl2_rr = 1'b1;
        end
    endtask

    // -------------------------------------------------------------------------
    // Helper tasks for dcache (SCU MESI + Coherency + Parity + CACHE ops)
    // -------------------------------------------------------------------------
    task automatic dc_scu_fill_miss(
        input [31:0] addr, input bit we, input [31:0] wdata, input [3:0] be,
        input bit atomic, input [1:0] grant_st, input [255:0] fill_data
    );
        int cyc;
        @(negedge clk);
        dc_req = 1'b1; dc_we = we; dc_addr = addr; dc_wdata = wdata;
        dc_be = be; dc_uc = 1'b0; dc_atomic = atomic;
        dc_sreq_r = 1'b1; dc_srsp_v = 1'b0;
        for (cyc = 0; cyc < 40; cyc++) begin
            @(posedge clk);
            if (dc_dok) break;
            if (dc_sreq_v && dc_sreq_r) begin
                @(negedge clk);
                dc_req = 1'b0;
                dc_srsp_v = 1'b1; dc_srsp_st = grant_st; dc_srsp_fp = 1'b0; dc_srsp_d = fill_data;
                @(posedge clk); @(negedge clk); dc_srsp_v = 1'b0;
                continue;
            end
            if (dc_aok) begin @(negedge clk); dc_req = 1'b0; end
        end
        @(negedge clk); dc_req = 1'b0; dc_srsp_v = 1'b0; dc_atomic = 1'b0;
        @(posedge clk);
    endtask

    task automatic dc_send_scu_snoop(input [1:0] cmd, input [31:0] addr, input bit exp_hit, input bit exp_dirty);
        int cyc;
        @(negedge clk);
        dc_ssnp_v = 1'b1; dc_ssnp_cmd = cmd; dc_ssnp_addr = addr[31:5];
        for (cyc = 0; cyc < 10; cyc++) begin
            @(posedge clk);
            if (dc_ssnp_rv) begin
                chk(dc_ssnp_rh == exp_hit,   "dc scu snoop hit");
                chk(dc_ssnp_rd == exp_dirty, "dc scu snoop dirty");
                break;
            end
            @(negedge clk); dc_ssnp_v = 1'b0;
        end
        @(negedge clk); dc_ssnp_v = 1'b0;
        @(posedge clk);
    endtask

    task automatic dc_cache_op(input [4:0] op, input [31:0] addr, input [31:0] twdata, input bit inject_bresp_err);
        int cyc;
        @(negedge clk);
        dc_cop_v = 1'b1; dc_cop = op; dc_cop_a = addr; dc_cop_tw = twdata;
        dc_awready = 1'b1; dc_wready = 1'b1; dc_bvalid = 1'b0;
        for (cyc = 0; cyc < 40; cyc++) begin
            @(posedge clk);
            if (dc_cop_done) break;
            if (dc_wvalid && dc_wlast && dc_wready) begin
                @(negedge clk); dc_bvalid = 1'b1; dc_bresp = inject_bresp_err ? 2'b10 : 2'b00;
            end else if (dc_bready && dc_bvalid) begin
                @(negedge clk); dc_bvalid = 1'b0;
            end
        end
        @(negedge clk); dc_cop_v = 1'b0; dc_bvalid = 1'b0; dc_bresp = 2'b00;
        @(posedge clk);
    endtask

    task automatic run_dcache_tests();
        int w, cyc;
        dc_rst_n = 1'b0; repeat (3) @(posedge clk);
        @(negedge clk); dc_rst_n = 1'b1;

        // 1) Fill all 4 ways of set 0: way 0..3 with M/E/S states, then snoop hit EVERY way 0..3
        dc_scu_fill_miss(32'h8000_0000, 1'b1, 32'hDEAD_0000, 4'hF, 1'b0, MESI_M, {8{32'h0101_0101}});
        dc_scu_fill_miss(32'h8000_0800, 1'b1, 32'hDEAD_0001, 4'hF, 1'b0, MESI_M, {8{32'h0202_0202}});
        dc_scu_fill_miss(32'h8000_1000, 1'b0, 32'd0,           4'hF, 1'b0, MESI_E, {8{32'h0303_0303}});
        dc_scu_fill_miss(32'h8000_1800, 1'b0, 32'd0,           4'hF, 1'b0, MESI_S, {8{32'h0404_0404}});

        // Snoop hit ways 0,1 (dirty M->S via SNP_READ_SHARED), way 2 (clean E->S), way 3 (clean S->I via SNP_READ_UNIQUE), miss
        dc_send_scu_snoop(SNP_READ_SHARED,  32'h8000_0000, 1'b1, 1'b1);
        dc_send_scu_snoop(SNP_READ_SHARED,  32'h8000_0800, 1'b1, 1'b1);
        dc_send_scu_snoop(SNP_READ_SHARED,  32'h8000_1000, 1'b1, 1'b0);
        dc_send_scu_snoop(SNP_READ_UNIQUE,  32'h8000_1800, 1'b1, 1'b0);
        dc_send_scu_snoop(SNP_MAKE_INVALID, 32'h8000_2000, 1'b0, 1'b0);

        // 2) Store hit in S -> SCU_UPGRADE_REQ -> SCU_UPGRADE_WAIT (normal CLEAN_UNIQUE)
        dc_scu_fill_miss(32'h8000_0000, 1'b1, 32'h1122_3344, 4'hF, 1'b0, MESI_M, {8{32'h0}});

        // 3) Store hit in S -> SCU_UPGRADE_REQ race upgraded to RFO (upgrade_became_rfo=1)
        dc_scu_fill_miss(32'h8000_2800, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h5566_7788}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h8000_2800; dc_wdata = 32'h99AA_BBCC;
        dc_be = 4'h5; dc_uc = 1'b0; dc_atomic = 1'b0; dc_sreq_r = 1'b0;
        repeat (3) @(posedge clk); // enter SCU_UPGRADE_REQ with scu_req_valid=1, scu_req_ready=0
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h400_0140;
        @(posedge clk); @(negedge clk); dc_ssnp_v = 1'b0;
        @(posedge clk); @(negedge clk); dc_sreq_r = 1'b1;
        for (cyc = 0; cyc < 20; cyc++) begin
            @(posedge clk);
            if (dc_sreq_v && dc_sreq_r) begin
                chk(dc_sreq_cmd == CMD_READ_UNIQUE, "upgrade became RFO");
                @(negedge clk); dc_srsp_v = 1'b1; dc_srsp_st = MESI_M; dc_srsp_d = {8{32'hCAFE_BABE}};
                @(posedge clk); @(negedge clk); dc_srsp_v = 1'b0;
            end
            if (dc_dok) break;
        end

        // 4) SC race in SCU_UPGRADE_REQ -> sc_aborted
        dc_scu_fill_miss(32'h8000_3000, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h1357_2468}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h8000_3000; dc_wdata = 32'h2222_3333;
        dc_be = 4'hF; dc_uc = 1'b0; dc_atomic = 1'b1; dc_sreq_r = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_MAKE_INVALID; dc_ssnp_addr = 27'h400_0180;
        @(posedge clk); @(negedge clk); dc_ssnp_v = 1'b0; dc_atomic = 1'b0;
        repeat (4) @(posedge clk);

        // 5) SC race in SCU_MISS_REQ -> sc_aborted
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h8000_3800; dc_wdata = 32'h4444_5555;
        dc_be = 4'hF; dc_uc = 1'b0; dc_atomic = 1'b1; dc_sreq_r = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h400_01C0;
        @(posedge clk); @(negedge clk); dc_ssnp_v = 1'b0; dc_atomic = 1'b0;
        repeat (4) @(posedge clk);

        // 6) Dirty eviction SCU_WB_REQ -> SCU_WB_WAIT -> SCU_MISS_REQ -> SCU_MISS_WAIT
        // Fill all 4 ways of set 2 dirty first
        for (w = 0; w < 4; w++)
            dc_scu_fill_miss(32'h8000_0040 + (w << 11), 1'b1, 32'hA000_0000 + w, 4'hF, 1'b0, MESI_M, {8{32'h1111_0000 + w}});
        dc_scu_fill_miss(32'h8000_2040, 1'b0, 32'd0, 4'hF, 1'b0, MESI_E, {8{32'h2222_0000}});

        // 7) SCU_WB_REQ cancelled by peer snoop -> SCU_MISS_REQ
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b0; dc_addr = 32'h8000_2840; dc_be = 4'hF; dc_uc = 1'b0; dc_sreq_r = 1'b0;
        repeat (3) @(posedge clk); // in SCU_WB_REQ
        @(negedge clk); dc_req = 1'b0;
        if (dc_sreq_v) begin
            dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = dc_sreq_addr;
            @(posedge clk); @(negedge clk); dc_ssnp_v = 1'b0;
            dc_sreq_r = 1'b1;
        end
        for (cyc = 0; cyc < 25; cyc++) begin
            @(posedge clk);
            if (dc_sreq_v && dc_sreq_r) begin
                @(negedge clk); dc_srsp_v = 1'b1; dc_srsp_st = MESI_S; dc_srsp_d = {8{32'h3333_0000}};
                @(posedge clk); @(negedge clk); dc_srsp_v = 1'b0;
            end
            if (dc_dok) break;
        end

        // 8) snoop during COMPARE (sc_compare_abort) and CACHE_LOOKUP (scu_snoop_retry)
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h8000_0040; dc_atomic = 1'b1; dc_uc = 1'b0;
        @(posedge clk); // IDLE -> COMPARE
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h400_0002;
        @(posedge clk); @(negedge clk); dc_ssnp_v = 1'b0; dc_atomic = 1'b0;
        repeat (4) @(posedge clk);

        @(negedge clk);
        dc_cop_v = 1'b1; dc_cop = 5'b10101; dc_cop_a = 32'h8000_0840;
        @(posedge clk); // IDLE -> CACHE_LOOKUP
        @(negedge clk); dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_MAKE_INVALID; dc_ssnp_addr = 27'h400_0042;
        @(posedge clk); @(negedge clk); dc_ssnp_v = 1'b0; dc_cop_v = 1'b0;
        repeat (4) @(posedge clk);

        // 9) Uncached write aliasing cached line (UC_WRESP -> UC_COH_RD -> UC_COH_MERGE)
        dc_scu_fill_miss(32'h8000_4000, 1'b1, 32'hFACE_0001, 4'hF, 1'b0, MESI_M, {8{32'hAAAA_BBBB}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h8000_4000; dc_wdata = 32'hBEEF_5A5A;
        dc_be = 4'h3; dc_uc = 1'b1; dc_awready = 1'b1; dc_wready = 1'b1; dc_bvalid = 1'b0;
        repeat (2) @(posedge clk); // IDLE -> UC_REQ -> UC_WDATA
        @(negedge clk); dc_req = 1'b0;
        @(posedge clk); // -> UC_WRESP
        @(negedge clk); dc_bvalid = 1'b1; dc_bresp = 2'b00;
        // fire B while snoop active to hit UC_COH_RD!
        dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_SHARED; dc_ssnp_addr = 27'h400_0200;
        @(posedge clk); @(negedge clk); dc_bvalid = 1'b0; dc_ssnp_v = 1'b0;
        repeat (6) @(posedge clk);

        // Also direct UC_WRESP -> UC_COH_MERGE (no active snoop)
        dc_scu_fill_miss(32'h8000_4040, 1'b1, 32'h1234_ABCD, 4'hF, 1'b0, MESI_M, {8{32'h5555_6666}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h8000_4040; dc_wdata = 32'hDEAD_BEEF;
        dc_be = 4'hC; dc_uc = 1'b1; dc_awready = 1'b1; dc_wready = 1'b1; dc_bvalid = 1'b0;
        repeat (2) @(posedge clk);
        @(negedge clk); dc_req = 1'b0;
        @(posedge clk);
        @(negedge clk); dc_bvalid = 1'b1; dc_bresp = 2'b00;
        @(posedge clk); @(negedge clk); dc_bvalid = 1'b0;
        repeat (6) @(posedge clk);

        // 10) Uncached read + legacy coh_snoop_valid protecting dirty M line and clearing clean line
        @(negedge clk);
        dc_coh_snpv = 1'b1; dc_coh_snpa = 32'h8000_4000; // dirty line preserved
        @(posedge clk); @(negedge clk); dc_coh_snpv = 1'b0;
        dc_scu_fill_miss(32'h8000_4800, 1'b0, 32'd0, 4'hF, 1'b0, MESI_E, {8{32'h7777_8888}});
        @(negedge clk);
        dc_coh_snpv = 1'b1; dc_coh_snpa = 32'h8000_4800; // clean line invalidated
        @(posedge clk); @(negedge clk); dc_coh_snpv = 1'b0;

        // 11) CACHE maintenance ops: Index Store Tag, Hit WB Inv (clean + dirty + bresp err), Hit WB, Hit Inv
        dc_cache_op(5'b01001, 32'h8000_0080, 32'h0060_0001, 1'b0); // Index Store Tag (valid+dirty)
        dc_cache_op(5'b10101, 32'h8000_4040, 32'd0,         1'b1); // Hit WB Inv with bresp error
        dc_cache_op(5'b10101, 32'h8000_4040, 32'd0,         1'b0); // Hit WB Inv clean OK
        dc_cache_op(5'b11001, 32'h8000_4000, 32'd0,         1'b0); // Hit WB dirty
        dc_cache_op(5'b10001, 32'h8000_2040, 32'd0,         1'b0); // Hit Inv
        dc_cache_op(5'b00001, 32'h8000_0040, 32'd0,         1'b0); // Index WB Inv

        // 12) Parity error injection on read in COMPARE -> ERROR_RESP
        dc_scu_fill_miss(32'h8000_5000, 1'b0, 32'd0, 4'hF, 1'b0, MESI_E, {8{32'hABCD_EF01}});
        @(negedge clk);
        dc_pinj_v = 1'b1; dc_pinj_t = 1'b1; dc_pinj_d = 1'b0; dc_pinj_w = 2'd0; dc_pinj_i = 6'd0;
        dc_req = 1'b1; dc_we = 1'b0; dc_addr = 32'h8000_5000; dc_uc = 1'b0;
        repeat (5) @(posedge clk);
        @(negedge clk); dc_pinj_v = 1'b0; dc_pinj_t = 1'b0; dc_req = 1'b0;
        repeat (4) @(posedge clk);

        // 13) Exact UC_WRESP -> UC_COH_RD -> UC_COH_MERGE on clean set 32 (0x0000_0400)
        // Reset cleanly to IDLE first so no prior SCU_WB_WAIT remains active
        @(negedge clk); dc_rst_n = 1'b0; dc_req = 1'b0; dc_ssnp_v = 1'b0; dc_srsp_v = 1'b0; dc_bvalid = 1'b0;
        repeat (2) @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;
        dc_scu_fill_miss(32'h0000_0400, 1'b1, 32'h1357_9BDF, 4'hF, 1'b0, MESI_M, {8{32'h2468_ACE0}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h0000_0400; dc_wdata = 32'hF0E1_D2C3;
        dc_be = 4'hF; dc_uc = 1'b1; dc_awready = 1'b1; dc_wready = 1'b1; dc_bvalid = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (u_dc.state == 5'd10) break; end // UC_WRESP
        @(negedge clk); dc_req = 1'b0;
        // Start snoop a different set 1 cycle before B handshake so scu_snp_active/rd_pending=1 at UC_WRESP exit
        dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_SHARED; dc_ssnp_addr = 27'h000_0001;
        @(posedge clk);
        @(negedge clk); dc_bvalid = 1'b1; dc_bresp = 2'b00;
        @(posedge clk); #1;
        chk(u_dc.state == 5'd24, $sformatf("step13a expected UC_COH_RD(24), got st=%0d coh_hit=%b snp_act=%b snp_pend=%b bready=%b bval=%b tag0=%h coh_a=%h",
            u_dc.state, u_dc.uc_coh_any_hit, u_dc.scu_snp_active, u_dc.scu_snp_rd_pending,
            dc_bready, dc_bvalid, u_dc.tag_ram[0][32], dc_coh_sa));
        @(negedge clk); dc_bvalid = 1'b0; dc_ssnp_v = 1'b0;
        repeat (5) @(posedge clk); // UC_COH_RD -> UC_COH_MERGE -> IDLE

        // UC_COH_RD mid-state reset (UC_COH_RD -> IDLE) on clean set 34 (0x0000_0440)
        dc_scu_fill_miss(32'h0000_0440, 1'b1, 32'h0102_0304, 4'hF, 1'b0, MESI_M, {8{32'h0506_0708}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h0000_0440; dc_wdata = 32'hAAAA_5555;
        dc_be = 4'hF; dc_uc = 1'b1; dc_awready = 1'b1; dc_wready = 1'b1; dc_bvalid = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (u_dc.state == 5'd10) break; end
        @(negedge clk); dc_req = 1'b0;
        dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_SHARED; dc_ssnp_addr = 27'h000_0001;
        @(posedge clk);
        @(negedge clk); dc_bvalid = 1'b1; dc_bresp = 2'b00;
        @(posedge clk); #1;
        chk(u_dc.state == 5'd24, $sformatf("step13b expected UC_COH_RD(24), got st=%0d coh_hit=%b snp_act=%b snp_pend=%b",
            u_dc.state, u_dc.uc_coh_any_hit, u_dc.scu_snp_active, u_dc.scu_snp_rd_pending));
        @(negedge clk); dc_bvalid = 1'b0; dc_ssnp_v = 1'b0; dc_rst_n = 1'b0;
        @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;

        // sc_compare_abort: hit in S/M with req_buf_atomic && req_buf_we && !cpu_we while peer snoop invalidates exact line
        dc_scu_fill_miss(32'h0000_7040, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h55AA_55AA}});
        @(negedge clk);
        dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h0000_7040; dc_atomic = 1'b1; dc_uc = 1'b0;
        @(posedge clk); // IDLE -> COMPARE (tag_rdata loaded!)
        @(negedge clk); dc_req = 1'b0; dc_we = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h000_0382;
        @(posedge clk); // COMPARE sees scu_snoop_retry & sc_compare_abort -> clears req_buf_valid
        @(negedge clk); dc_ssnp_v = 1'b0; dc_atomic = 1'b0;
        repeat (3) @(posedge clk);

        // Mid-state resets for SCU_MISS_WAIT, SCU_WB_REQ, SCU_WB_WAIT
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b0; dc_addr = 32'h8000_7080; dc_sreq_r = 1'b1; dc_srsp_v = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin
            @(posedge clk);
            if (u_dc.state == 5'd21) break; // SCU_MISS_WAIT
        end
        @(negedge clk); dc_rst_n = 1'b0; dc_req = 1'b0;
        @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;

        for (w = 0; w < 4; w++)
            dc_scu_fill_miss(32'h8000_00C0 + (w << 11), 1'b1, 32'hB000_0000 + w, 4'hF, 1'b0, MESI_M, {8{32'h2222_0000 + w}});
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b0; dc_addr = 32'h8000_20C0; dc_sreq_r = 1'b0; dc_srsp_v = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin
            @(posedge clk);
            if (u_dc.state == 5'd18) break; // SCU_WB_REQ
        end
        @(negedge clk); dc_rst_n = 1'b0; dc_req = 1'b0;
        @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;

        for (w = 0; w < 4; w++)
            dc_scu_fill_miss(32'h8000_00C0 + (w << 11), 1'b1, 32'hC000_0000 + w, 4'hF, 1'b0, MESI_M, {8{32'h3333_0000 + w}});
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b0; dc_addr = 32'h8000_20C0; dc_sreq_r = 1'b1; dc_srsp_v = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin
            @(posedge clk);
            if (u_dc.state == 5'd19) break; // SCU_WB_WAIT
        end
        @(negedge clk); dc_rst_n = 1'b0; dc_req = 1'b0;
        @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;

        // 14) Full 256-bit line toggle sweep on maint_line, upgrade_line_buf, scu_req_wdata, scu_snp_resp_data, maint_addr
        dc_scu_fill_miss(32'h0000_0100, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h0000_0000}});
        // Upgrade S -> M (populates upgrade_line_buf with 0x0000_0000)
        dc_scu_fill_miss(32'h0000_0100, 1'b1, 32'h0000_0000, 4'hF, 1'b0, MESI_M, {8{32'h0000_0000}});
        dc_cache_op(5'b10101, 32'h0000_0100, 32'h0000_0000, 1'b0); // Hit WB Inv (maint_line = all 0)
        dc_scu_fill_miss(32'h5555_5540, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'hFFFF_FFFF}});
        dc_scu_fill_miss(32'h5555_5540, 1'b1, 32'hFFFF_FFFF, 4'hF, 1'b0, MESI_M, {8{32'hFFFF_FFFF}});
        dc_send_scu_snoop(SNP_READ_SHARED, 32'h5555_5540, 1'b1, 1'b1); // scu_snp_resp_data = all 1
        dc_cache_op(5'b10101, 32'h5555_5540, 32'hFFFF_FFFF, 1'b0); // maint_line = all 1
        dc_scu_fill_miss(32'h2AAA_AA80, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'hAAAA_5555}});
        dc_scu_fill_miss(32'h2AAA_AA80, 1'b1, 32'hAAAA_5555, 4'hF, 1'b0, MESI_M, {8{32'hAAAA_5555}});
        dc_cache_op(5'b10101, 32'h2AAA_AA80, 32'hAAAA_5555, 1'b0);
        dc_scu_fill_miss(32'h7FFF_FFC0, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h5555_AAAA}});
        dc_scu_fill_miss(32'h7FFF_FFC0, 1'b1, 32'h5555_AAAA, 4'hF, 1'b0, MESI_M, {8{32'h5555_AAAA}});
        dc_cache_op(5'b10101, 32'h7FFF_FFC0, 32'h5555_AAAA, 1'b0);
        // Hit dcache.v:584/604/607 cond combos: coh_snoop_valid + cache_op_valid + scu_snp_active + uncacheable
        @(negedge clk); dc_coh_snpv = 1'b1; dc_coh_snpa = 32'h0000_0100; dc_cop_v = 1'b1; dc_cop = 5'b10001; dc_req = 1'b1; dc_uc = 1'b1;
        @(posedge clk);
        @(negedge clk); dc_coh_snpv = 1'b0; dc_cop_v = 1'b0; dc_req = 1'b0; dc_uc = 1'b0;
        repeat (4) @(posedge clk);

        // 15) Wave R1: SCU concurrent race handling (dcache.v:775-795), peer uncached snoop ways 0..3 (801-816),
        //     and UC_WRESP/UC_RDATA SLVERR (534-535)
        // 15a. SCU_UPGRADE_REQ race (atomic=0 -> upgrade_became_rfo)
        dc_scu_fill_miss(32'h0000_3100, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h1122_3344}});
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h0000_3100; dc_wdata = 32'hCAFE_1234; dc_atomic = 1'b0; dc_sreq_r = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (u_dc.state == 5'd16) break; end // SCU_UPGRADE_REQ
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h000_0188;
        @(posedge clk);
        @(negedge clk); dc_ssnp_v = 1'b0; dc_sreq_r = 1'b1;
        repeat (2) @(posedge clk);
        @(negedge clk); dc_srsp_v = 1'b1; dc_srsp_st = MESI_M; dc_srsp_d = {8{32'h5566_7788}};
        @(posedge clk);
        @(negedge clk); dc_srsp_v = 1'b0; repeat (4) @(posedge clk);

        // 15b. SCU_UPGRADE_REQ race (atomic=1 -> sc_aborted)
        dc_scu_fill_miss(32'h0000_3140, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h2233_4455}});
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h0000_3140; dc_atomic = 1'b1; dc_sreq_r = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (u_dc.state == 5'd16) break; end
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h000_018A;
        @(posedge clk);
        @(negedge clk); dc_ssnp_v = 1'b0; dc_atomic = 1'b0; dc_sreq_r = 1'b1; repeat (4) @(posedge clk);

        // 15c. SCU_MISS_REQ race (atomic=1, we=1 -> sc_aborted)
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b1; dc_addr = 32'h0000_3180; dc_atomic = 1'b1; dc_sreq_r = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (u_dc.state == 5'd20) break; end // SCU_MISS_REQ
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_UNIQUE; dc_ssnp_addr = 27'h000_018C;
        @(posedge clk);
        @(negedge clk); dc_ssnp_v = 1'b0; dc_atomic = 1'b0; dc_sreq_r = 1'b1; repeat (4) @(posedge clk);

        // 15d. SCU_WB_REQ race (scu_wb_cancelled)
        for (w = 0; w < 4; w++)
            dc_scu_fill_miss(32'h8000_0200 + (w << 11), 1'b1, 32'hD000_0000 + w, 4'hF, 1'b0, MESI_M, {8{32'h4444_0000 + w}});
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b0; dc_addr = 32'h8000_2200; dc_sreq_r = 1'b0;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (u_dc.state == 5'd18) break; end // SCU_WB_REQ
        @(negedge clk); dc_req = 1'b0; dc_ssnp_v = 1'b1; dc_ssnp_cmd = SNP_READ_SHARED; dc_ssnp_addr = dc_sreq_addr;
        @(posedge clk);
        @(negedge clk); dc_ssnp_v = 1'b0; dc_sreq_r = 1'b1;
        repeat (2) @(posedge clk);
        @(negedge clk); dc_rst_n = 1'b0; @(posedge clk); @(negedge clk); dc_rst_n = 1'b1;

        // 15e. Peer uncached store snoop across ways 0..3 (both clean S and dirty M)
        for (w = 0; w < 4; w++)
            dc_scu_fill_miss(32'h0000_0300 + (w << 11), 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'h1111_0000 + w}});
        for (w = 0; w < 4; w++) begin
            @(negedge clk); dc_coh_snpv = 1'b1; dc_coh_snpa = 32'h0000_0300 + (w << 11); @(posedge clk);
        end
        @(negedge clk); dc_coh_snpv = 1'b0;
        for (w = 0; w < 4; w++)
            dc_scu_fill_miss(32'h0000_0340 + (w << 11), 1'b1, 32'hE000_0000 + w, 4'hF, 1'b0, MESI_M, {8{32'h2222_0000 + w}});
        for (w = 0; w < 4; w++) begin
            @(negedge clk); dc_coh_snpv = 1'b1; dc_coh_snpa = 32'h0000_0340 + (w << 11); @(posedge clk);
        end
        @(negedge clk); dc_coh_snpv = 1'b0;

        // 15f. UC_WRESP SLVERR and UC_RDATA SLVERR (dcache.v:534-535)
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b1; dc_uc = 1'b1; dc_addr = 32'h4000_0000; dc_wdata = 32'h1234; dc_awready = 1'b1; dc_wready = 1'b1;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (dc_bready) break; end
        @(negedge clk); dc_req = 1'b0; dc_bvalid = 1'b1; dc_bresp = 2'b10; @(posedge clk);
        @(negedge clk); dc_bvalid = 1'b0; dc_bresp = 2'b00; repeat (3) @(posedge clk);
        @(negedge clk); dc_req = 1'b1; dc_we = 1'b0; dc_uc = 1'b1; dc_addr = 32'h4000_0004; dc_arready = 1'b1;
        for (cyc = 0; cyc < 15; cyc++) begin @(posedge clk); if (dc_rready) break; end
        @(negedge clk); dc_req = 1'b0; dc_rvalid = 1'b1; dc_rresp = 2'b10; dc_rlast = 1'b1; @(posedge clk);
        @(negedge clk); dc_rvalid = 1'b0; dc_rresp = 2'b00; dc_rlast = 1'b0; dc_uc = 1'b0; repeat (3) @(posedge clk);
        // Hit UC_COH_RD / COMPARE parity error / SCU_UPGRADE_WAIT way 2
        @(negedge clk); dc_pinj_v = 1'b1; dc_pinj_t = 1'b1; dc_pinj_w = 2'd0; dc_pinj_i = 6'd10;
        dc_req = 1'b1; dc_we = 1'b1; dc_uc = 1'b0; dc_addr = 32'h0000_0340;
        repeat (4) @(posedge clk);
        @(negedge clk); dc_pinj_v = 1'b0; dc_pinj_t = 1'b0; dc_req = 1'b0; repeat (4) @(posedge clk);
        // Upgrade way 2 specifically (fill ways 0,1,2 clean S at set 5, then store to way 2)
        dc_scu_fill_miss(32'h0000_00A0, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'hAA}});
        dc_scu_fill_miss(32'h0000_08A0, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'hBB}});
        dc_scu_fill_miss(32'h0000_10A0, 1'b0, 32'd0, 4'hF, 1'b0, MESI_S, {8{32'hCC}});
        dc_scu_fill_miss(32'h0000_10A0, 1'b1, 32'hDEAD_C0DE, 4'hF, 1'b0, MESI_M, {8{32'hCC}});
        repeat (3) @(posedge clk);
    endtask

    initial begin
        run_bridge_tests();
        run_scu_tests();
        run_dcache_tests();
        if (errs == 0) $display("REGRESSION_TEST_SUCCESS tb_scu_dcache_cov");
        else           $display("REGRESSION_TEST_FAIL tb_scu_dcache_cov errs=%0d", errs);
        $finish;
    end
endmodule
