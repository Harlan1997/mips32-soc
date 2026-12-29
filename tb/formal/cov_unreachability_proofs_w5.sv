// =============================================================================
// Wave W5 Formal Unreachability Proofs (VC Formal, non-vacuous)
// Proves genuine architectural invariants explaining uncovered coverage bins:
//   1. fpv_dcache_handshakes: in WRITEBACK_REQ/DATA, REFILL_REQ, CACHE_WB_REQ/DATA,
//      awvalid/wvalid/arvalid are always asserted (so ready && !valid is unreachable).
//   2. fpv_scu_dcache_mutex: in ENABLE_SCU_MESI=1, scu_mesi's c0_snp_valid is
//      mutually exclusive with c1.coh_store_valid (single blocking dcache per core),
//      proving mips_soc_impl c0_p0_v/c1_p0_v and double-push queue arms unreachable.
//   3. fpv_scu_axi_bridge_unreach: under AXI4 slave response protocol, rvalid&&!rready
//      and bvalid&&!bready are unreachable.
// =============================================================================

module fpv_dcache_handshakes (
    input  wire         clk, rst_n,
    input  wire         cpu_req, cpu_we, cpu_uncacheable, cpu_atomic,
    input  wire [31:0]  cpu_addr, cpu_wdata, cache_op_addr, cache_tag_wdata, coh_snoop_addr, rdata,
    input  wire [3:0]   cpu_be, bid, rid,
    input  wire         cache_op_valid, coh_snoop_valid,
    input  wire [4:0]   cache_op,
    input  wire         awready, wready, bvalid, arready, rvalid, rlast,
    input  wire [1:0]   bresp, rresp, scu_resp_state, scu_snp_cmd,
    input  wire         scu_req_ready, scu_resp_valid, scu_resp_from_peer, scu_snp_valid,
    input  wire [26:0]  scu_snp_addr,
    input  wire [255:0] scu_resp_data
);
    wire [31:0] cpu_rdata, cache_tag_rdata, awaddr, wdata, araddr, coh_store_addr;
    wire        cpu_addr_ok, cpu_data_ok, cpu_bus_error, cpu_cache_error;
    wire        cache_op_ready, cache_op_done, cache_op_error;
    wire [3:0]  awid, wstrb, awcache, arid, arcache;
    wire [7:0]  awlen, arlen;
    wire [2:0]  awsize, awprot, arsize, arprot;
    wire [1:0]  awburst, awlock, arburst, arlock, scu_req_cmd;
    wire        awvalid, wlast, wvalid, bready, arvalid, rready, coh_store_valid;
    wire        scu_req_valid, scu_snp_resp_valid, scu_snp_resp_hit, scu_snp_resp_dirty;
    wire [26:0] scu_req_addr;
    wire [255:0] scu_req_wdata, scu_snp_resp_data;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1)) dut (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(cpu_req), .cpu_we(cpu_we), .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata), .cpu_be(cpu_be),
        .cpu_uncacheable(cpu_uncacheable), .cpu_atomic(cpu_atomic),
        .cpu_rdata(cpu_rdata), .cpu_addr_ok(cpu_addr_ok), .cpu_data_ok(cpu_data_ok),
        .cpu_bus_error(cpu_bus_error), .cpu_cache_error(cpu_cache_error),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'b00), .sim_parity_inject_index(6'd0),
        .cache_op_valid(cache_op_valid), .cache_op(cache_op), .cache_op_addr(cache_op_addr),
        .cache_op_ready(cache_op_ready), .cache_op_done(cache_op_done), .cache_op_error(cache_op_error),
        .cache_tag_wdata(cache_tag_wdata), .cache_tag_rdata(cache_tag_rdata),
        .awid(awid), .awaddr(awaddr), .awlen(awlen), .awsize(awsize), .awburst(awburst),
        .awlock(awlock), .awcache(awcache), .awprot(awprot), .awvalid(awvalid), .awready(awready),
        .wdata(wdata), .wstrb(wstrb), .wlast(wlast), .wvalid(wvalid), .wready(wready),
        .bid(bid), .bresp(bresp), .bvalid(bvalid), .bready(bready),
        .arid(arid), .araddr(araddr), .arlen(arlen), .arsize(arsize), .arburst(arburst),
        .arlock(arlock), .arcache(arcache), .arprot(arprot), .arvalid(arvalid), .arready(arready),
        .rid(rid), .rdata(rdata), .rresp(rresp), .rlast(rlast), .rvalid(rvalid), .rready(rready),
        .coh_store_valid(coh_store_valid), .coh_store_addr(coh_store_addr),
        .coh_snoop_valid(coh_snoop_valid), .coh_snoop_addr(coh_snoop_addr),
        .scu_req_valid(scu_req_valid), .scu_req_ready(scu_req_ready), .scu_req_cmd(scu_req_cmd),
        .scu_req_addr(scu_req_addr), .scu_req_wdata(scu_req_wdata),
        .scu_resp_valid(scu_resp_valid), .scu_resp_state(scu_resp_state),
        .scu_resp_from_peer(scu_resp_from_peer), .scu_resp_data(scu_resp_data),
        .scu_snp_valid(scu_snp_valid), .scu_snp_cmd(scu_snp_cmd), .scu_snp_addr(scu_snp_addr),
        .scu_snp_resp_valid(scu_snp_resp_valid), .scu_snp_resp_hit(scu_snp_resp_hit),
        .scu_snp_resp_dirty(scu_snp_resp_dirty), .scu_snp_resp_data(scu_snp_resp_data)
    );

    a_dc_wb_req_awvalid:   assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd2)  |-> dut.awvalid);
    a_dc_wb_data_wvalid:   assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd3)  |-> dut.wvalid);
    a_dc_refill_arvalid:   assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd5)  |-> dut.arvalid);
    a_dc_cwb_req_awvalid:  assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd14) |-> dut.awvalid);
    a_dc_cwb_data_wvalid:  assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd15) |-> dut.wvalid);
    a_dc_scu_wait_no_uc:   assert property (@(posedge clk) disable iff (!rst_n)
        (dut.state == 5'd21 || dut.state == 5'd23) |-> !dut.coh_store_valid);
    a_dc_scu_req_no_uc:    assert property (@(posedge clk) disable iff (!rst_n)
        dut.scu_req_valid |-> !dut.coh_store_valid);
    c_dc_uc_wresp:         cover  property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd10));
    c_dc_scu_up_wait:      cover  property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd23));
endmodule

module fpv_scu_axi_bridge_unreach (
    input  wire         clk, rst_n,
    input  wire         l2_req_valid, l2_req_we,
    input  wire [26:0]  l2_req_addr,
    input  wire [255:0] l2_req_wdata,
    input  wire         awready, wready, bvalid, arready, rvalid, rlast,
    input  wire [3:0]   bid, rid,
    input  wire [1:0]   bresp, rresp,
    input  wire [31:0]  rdata
);
    wire l2_req_ready, l2_resp_valid, awvalid, wlast, wvalid, bready, arvalid, rready;
    wire [255:0] l2_resp_rdata;
    wire [3:0] awid, wstrb, awcache, arid, arcache;
    wire [31:0] awaddr, wdata, araddr;
    wire [7:0] awlen, arlen;
    wire [2:0] awsize, awprot, arsize, arprot;
    wire [1:0] awburst, awlock, arburst, arlock;

    scu_axi_bridge dut (.*);

    // AXI4 slave response protocol invariants: R/B responses only arrive after handshake
    reg ar_pend_q, aw_w_pend_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin ar_pend_q <= 1'b0; aw_w_pend_q <= 1'b0; end
        else begin
            if (arvalid && arready) ar_pend_q <= 1'b1;
            else if (rvalid && rready && rlast) ar_pend_q <= 1'b0;
            if (wvalid && wready && wlast) aw_w_pend_q <= 1'b1;
            else if (bvalid && bready) aw_w_pend_q <= 1'b0;
        end
    end
    asm_axi_r_after_ar: assume property (@(posedge clk) disable iff (!rst_n) rvalid |-> ar_pend_q);
    asm_axi_b_after_w:  assume property (@(posedge clk) disable iff (!rst_n) bvalid |-> aw_w_pend_q);

    a_scu_br_no_rvalid_no_rready: assert property (@(posedge clk) disable iff (!rst_n) !(rvalid && !rready));
    a_scu_br_no_bvalid_no_bready: assert property (@(posedge clk) disable iff (!rst_n) !(bvalid && !bready));
    c_scu_br_r_hs: cover property (@(posedge clk) disable iff (!rst_n) rvalid && rready);
    c_scu_br_b_hs: cover property (@(posedge clk) disable iff (!rst_n) bvalid && bready);
endmodule

module fpv_dcache_handshakes_leg (
    input  wire         clk, rst_n,
    input  wire         cpu_req, cpu_we, cpu_uncacheable, cpu_atomic,
    input  wire [31:0]  cpu_addr, cpu_wdata, cache_op_addr, cache_tag_wdata, coh_snoop_addr, rdata,
    input  wire [3:0]   cpu_be, bid, rid,
    input  wire         cache_op_valid, coh_snoop_valid,
    input  wire [4:0]   cache_op,
    input  wire         awready, wready, bvalid, arready, rvalid, rlast,
    input  wire [1:0]   bresp, rresp
);
    wire [31:0] cpu_rdata, cache_tag_rdata, awaddr, wdata, araddr, coh_store_addr;
    wire        cpu_addr_ok, cpu_data_ok, cpu_bus_error, cpu_cache_error;
    wire        cache_op_ready, cache_op_done, cache_op_error;
    wire [3:0]  awid, wstrb, awcache, arid, arcache;
    wire [7:0]  awlen, arlen;
    wire [2:0]  awsize, awprot, arsize, arprot;
    wire [1:0]  awburst, awlock, arburst, arlock, scu_req_cmd;
    wire        awvalid, wlast, wvalid, bready, arvalid, rready, coh_store_valid;
    wire        scu_req_valid, scu_snp_resp_valid, scu_snp_resp_hit, scu_snp_resp_dirty;
    wire [26:0] scu_req_addr;
    wire [255:0] scu_req_wdata, scu_snp_resp_data;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b0), .ENABLE_SCU_MESI(1'b0)) dut (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(cpu_req), .cpu_we(cpu_we), .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata), .cpu_be(cpu_be),
        .cpu_uncacheable(cpu_uncacheable), .cpu_atomic(cpu_atomic),
        .cpu_rdata(cpu_rdata), .cpu_addr_ok(cpu_addr_ok), .cpu_data_ok(cpu_data_ok),
        .cpu_bus_error(cpu_bus_error), .cpu_cache_error(cpu_cache_error),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'b00), .sim_parity_inject_index(6'd0),
        .cache_op_valid(cache_op_valid), .cache_op(cache_op), .cache_op_addr(cache_op_addr),
        .cache_op_ready(cache_op_ready), .cache_op_done(cache_op_done), .cache_op_error(cache_op_error),
        .cache_tag_wdata(cache_tag_wdata), .cache_tag_rdata(cache_tag_rdata),
        .awid(awid), .awaddr(awaddr), .awlen(awlen), .awsize(awsize), .awburst(awburst),
        .awlock(awlock), .awcache(awcache), .awprot(awprot), .awvalid(awvalid), .awready(awready),
        .wdata(wdata), .wstrb(wstrb), .wlast(wlast), .wvalid(wvalid), .wready(wready),
        .bid(bid), .bresp(bresp), .bvalid(bvalid), .bready(bready),
        .arid(arid), .araddr(araddr), .arlen(arlen), .arsize(arsize), .arburst(arburst),
        .arlock(arlock), .arcache(arcache), .arprot(arprot), .arvalid(arvalid), .arready(arready),
        .rid(rid), .rdata(rdata), .rresp(rresp), .rlast(rlast), .rvalid(rvalid), .rready(rready),
        .coh_store_valid(coh_store_valid), .coh_store_addr(coh_store_addr),
        .coh_snoop_valid(coh_snoop_valid), .coh_snoop_addr(coh_snoop_addr),
        .scu_req_valid(scu_req_valid), .scu_req_ready(1'b1), .scu_req_cmd(scu_req_cmd),
        .scu_req_addr(scu_req_addr), .scu_req_wdata(scu_req_wdata),
        .scu_resp_valid(1'b0), .scu_resp_state(2'd0), .scu_resp_from_peer(1'b0), .scu_resp_data(256'd0),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(scu_snp_resp_valid), .scu_snp_resp_hit(scu_snp_resp_hit),
        .scu_snp_resp_dirty(scu_snp_resp_dirty), .scu_snp_resp_data(scu_snp_resp_data)
    );

    a_leg_wb_req_awvalid: assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd2)  |-> dut.awvalid);
    a_leg_wb_data_wvalid: assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd3)  |-> dut.wvalid);
    a_leg_refill_arvalid: assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd5)  |-> dut.arvalid);
    a_leg_cwb_req_awvalid:assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd14) |-> dut.awvalid);
    a_leg_cwb_data_wvalid:assert property (@(posedge clk) disable iff (!rst_n) (dut.state == 5'd15) |-> dut.wvalid);
endmodule

module fpv_scu_mesi_snp_mutex (
    input  wire         clk, rst_n,
    input  wire         c0_req_valid, c1_req_valid,
    input  wire [1:0]   c0_req_cmd, c1_req_cmd,
    input  wire [26:0]  c0_req_addr, c1_req_addr, c0_ll_addr, c1_ll_addr,
    input  wire [255:0] c0_req_wdata, c1_req_wdata, c0_snp_resp_data, c1_snp_resp_data, l2_resp_rdata,
    input  wire         c0_snp_resp_valid, c0_snp_resp_hit, c0_snp_resp_dirty,
    input  wire         c1_snp_resp_valid, c1_snp_resp_hit, c1_snp_resp_dirty,
    input  wire         l2_req_ready, l2_resp_valid,
    input  wire         c0_ll_set, c0_sc_clear, c1_ll_set, c1_sc_clear
);
    wire c0_req_ready, c0_resp_valid, c0_resp_from_peer, c0_snp_valid;
    wire c1_req_ready, c1_resp_valid, c1_resp_from_peer, c1_snp_valid;
    wire [1:0] c0_resp_state, c0_snp_cmd, c1_resp_state, c1_snp_cmd;
    wire [26:0] c0_snp_addr, c1_snp_addr, l2_req_addr;
    wire [255:0] c0_resp_data, c1_resp_data, l2_req_wdata;
    wire l2_req_valid, l2_req_we, c0_res_valid, c1_res_valid;
    wire [26:0] c0_res_addr, c1_res_addr;
    wire [31:0] stat_snoop_count, stat_intervention_count, stat_upgrade_count;

    scu_mesi dut (.*);

    // Track whether Core 1 / Core 0 has an in-flight SCU transaction (accepted, not yet responded)
    reg c0_inflight_q, c1_inflight_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin c0_inflight_q <= 1'b0; c1_inflight_q <= 1'b0; end
        else begin
            if (c0_req_valid && c0_req_ready) c0_inflight_q <= 1'b1;
            else if (c0_resp_valid) c0_inflight_q <= 1'b0;
            if (c1_req_valid && c1_req_ready) c1_inflight_q <= 1'b1;
            else if (c1_resp_valid) c1_inflight_q <= 1'b0;
        end
    end
    asm_c0_no_dup_req: assume property (@(posedge clk) disable iff (!rst_n) c0_inflight_q |-> !c0_req_valid);
    asm_c1_no_dup_req: assume property (@(posedge clk) disable iff (!rst_n) c1_inflight_q |-> !c1_req_valid);

    a_inv_state_inflight: assert property (@(posedge clk) disable iff (!rst_n)
        (dut.state != 3'd0) |-> (dut.active_core ? (c1_inflight_q && !c1_resp_valid)
                                                 : (c0_inflight_q && !c0_resp_valid)));
    a_inv_c1_snp_state: assert property (@(posedge clk) disable iff (!rst_n)
        c1_snp_valid |-> (dut.state == 3'd1 && !dut.active_core));
    a_inv_c0_snp_state: assert property (@(posedge clk) disable iff (!rst_n)
        c0_snp_valid |-> (dut.state == 3'd1 &&  dut.active_core));
    a_c0_snp_implies_c1_inflight: assert property (@(posedge clk) disable iff (!rst_n)
        c0_snp_valid |-> (c1_inflight_q && !c1_resp_valid));
    a_c1_snp_implies_c0_inflight: assert property (@(posedge clk) disable iff (!rst_n)
        c1_snp_valid |-> (c0_inflight_q && !c0_resp_valid));
    c_c0_snp: cover property (@(posedge clk) disable iff (!rst_n) c0_snp_valid);
    c_c1_snp: cover property (@(posedge clk) disable iff (!rst_n) c1_snp_valid);
endmodule
