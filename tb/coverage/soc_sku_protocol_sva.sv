// =============================================================================
// Module: soc_sku_protocol_sva
// Description:
//   Passive concurrent SVA protocol & coherency monitor for the single frozen
//   Commercial Dual-Core Gateway ASIC SKU (`dual_core_gateway_asic_v1`).
//   Monitors:
//     1. AXI4 S0 (128KB SRAM) & S3 (L2/DDR4) handshake stability & 4KB boundary
//     2. Dual-Core SCU MESI grant/snoop/response exclusivity & LL/SC invalidation
//     3. 4-Way Write-Back L2 Cache onehot0 tag uniqueness & 8-beat dirty eviction
//     4. APB3 setup-to-access timing & payload stability
// =============================================================================
`timescale 1ns/1ps

module soc_sku_protocol_sva (
    input wire        clk,
    input wire        rst_n,

    // AXI4 S0 (On-Chip 128KB SRAM)
    input wire [3:0]  s0_awid,
    input wire [31:0] s0_awaddr,
    input wire [7:0]  s0_awlen,
    input wire [2:0]  s0_awsize,
    input wire [1:0]  s0_awburst,
    input wire        s0_awvalid,
    input wire        s0_awready,
    input wire [31:0] s0_wdata,
    input wire [3:0]  s0_wstrb,
    input wire        s0_wlast,
    input wire        s0_wvalid,
    input wire        s0_wready,
    input wire [3:0]  s0_bid,
    input wire [1:0]  s0_bresp,
    input wire        s0_bvalid,
    input wire        s0_bready,
    input wire [3:0]  s0_arid,
    input wire [31:0] s0_araddr,
    input wire [7:0]  s0_arlen,
    input wire [2:0]  s0_arsize,
    input wire [1:0]  s0_arburst,
    input wire        s0_arvalid,
    input wire        s0_arready,
    input wire [3:0]  s0_rid,
    input wire [31:0] s0_rdata,
    input wire [1:0]  s0_rresp,
    input wire        s0_rlast,
    input wire        s0_rvalid,
    input wire        s0_rready,

    // AXI4 S3 (128KB 4-Way WB L2 / DDR4 Subsystem)
    input wire [3:0]  s3_awid,
    input wire [31:0] s3_awaddr,
    input wire [7:0]  s3_awlen,
    input wire [2:0]  s3_awsize,
    input wire [1:0]  s3_awburst,
    input wire        s3_awvalid,
    input wire        s3_awready,
    input wire [31:0] s3_wdata,
    input wire [3:0]  s3_wstrb,
    input wire        s3_wlast,
    input wire        s3_wvalid,
    input wire        s3_wready,
    input wire [3:0]  s3_bid,
    input wire [1:0]  s3_bresp,
    input wire        s3_bvalid,
    input wire        s3_bready,
    input wire [3:0]  s3_arid,
    input wire [31:0] s3_araddr,
    input wire [7:0]  s3_arlen,
    input wire [2:0]  s3_arsize,
    input wire [1:0]  s3_arburst,
    input wire        s3_arvalid,
    input wire        s3_arready,
    input wire [3:0]  s3_rid,
    input wire [31:0] s3_rdata,
    input wire [1:0]  s3_rresp,
    input wire        s3_rlast,
    input wire        s3_rvalid,
    input wire        s3_rready,

    // Dual-Core SCU MESI & Architectural LL/SC Coherency Monitor
    input wire        scu_c0_req_valid,
    input wire        scu_c0_req_ready,
    input wire [1:0]  scu_c0_req_cmd,
    input wire [26:0] scu_c0_req_addr,
    input wire        scu_c0_resp_valid,
    input wire        scu_c0_resp_from_peer,
    input wire        scu_c1_req_valid,
    input wire        scu_c1_req_ready,
    input wire [1:0]  scu_c1_req_cmd,
    input wire [26:0] scu_c1_req_addr,
    input wire        scu_c1_resp_valid,
    input wire        scu_c1_resp_from_peer,
    input wire        scu_c0_snp_valid,
    input wire        scu_c1_snp_valid,
    input wire        c0_ll_valid,
    input wire [26:0] c0_ll_line,
    input wire        c0_snoop_valid,
    input wire [26:0] c0_snoop_line,
    input wire        c0_exc_flush,
    input wire        c1_in_reset,
    input wire        c1_ll_valid,
    input wire [26:0] c1_ll_line,
    input wire        c1_snoop_valid,
    input wire [26:0] c1_snoop_line,
    input wire        c1_exc_flush,

    // AXI4 M1 (Core 0 D$/SCU) & M5 (Core 1 I$/D$) Master A3.2.1 Stability
    input wire [3:0]  m1_awid,
    input wire [31:0] m1_awaddr,
    input wire [7:0]  m1_awlen,
    input wire [2:0]  m1_awsize,
    input wire [1:0]  m1_awburst,
    input wire        m1_awvalid,
    input wire        m1_awready,
    input wire [3:0]  m1_arid,
    input wire [31:0] m1_araddr,
    input wire [7:0]  m1_arlen,
    input wire [2:0]  m1_arsize,
    input wire [1:0]  m1_arburst,
    input wire        m1_arvalid,
    input wire        m1_arready,
    input wire [3:0]  m5_arid,
    input wire [31:0] m5_araddr,
    input wire [7:0]  m5_arlen,
    input wire [2:0]  m5_arsize,
    input wire [1:0]  m5_arburst,
    input wire        m5_arvalid,
    input wire        m5_arready,

    // 4-Way Write-Back L2 Cache Internals
    input wire [3:0]  l2_state,
    input wire        l2_req_uncached,
    input wire [3:0]  l2_way_hit_vec,
    input wire        l2_m_wvalid,
    input wire        l2_m_wlast,
    input wire [2:0]  l2_line_beat,

    // APB3 Peripheral Bridge
    input wire        apb_psel,
    input wire        apb_penable,
    input wire        apb_pwrite,
    input wire [31:0] apb_paddr,
    input wire [31:0] apb_pwdata
);

    // 1. AXI4 S0 SRAM Protocol Assertions
    a_axi_s0_aw_stable: assert property (@(posedge clk) disable iff (!rst_n)
        (s0_awvalid && !s0_awready) |=> (s0_awvalid && $stable({s0_awid, s0_awaddr, s0_awlen, s0_awsize, s0_awburst})));
    a_axi_s0_w_stable:  assert property (@(posedge clk) disable iff (!rst_n)
        (s0_wvalid && !s0_wready)   |=> (s0_wvalid  && $stable({s0_wdata, s0_wstrb, s0_wlast})));
    a_axi_s0_b_stable:  assert property (@(posedge clk) disable iff (!rst_n)
        s0_bvalid |-> (s0_bready or (##1 (s0_bvalid && $stable({s0_bid, s0_bresp})))));
    a_axi_s0_ar_stable: assert property (@(posedge clk) disable iff (!rst_n)
        (s0_arvalid && !s0_arready) |=> (s0_arvalid && $stable({s0_arid, s0_araddr, s0_arlen, s0_arsize, s0_arburst})));
    a_axi_s0_r_stable:  assert property (@(posedge clk) disable iff (!rst_n)
        s0_rvalid |-> (s0_rready or (##1 (s0_rvalid && $stable({s0_rid, s0_rdata, s0_rresp, s0_rlast})))));
    a_axi_s0_aw_4kb:    assert property (@(posedge clk) disable iff (!rst_n)
        (s0_awvalid && (s0_awburst == 2'b01)) |-> (({20'd0, s0_awaddr[11:0]} + (({23'd0, s0_awlen} + 32'd1) << s0_awsize)) <= 32'd4096));
    a_axi_s0_ar_4kb:    assert property (@(posedge clk) disable iff (!rst_n)
        (s0_arvalid && (s0_arburst == 2'b01)) |-> (({20'd0, s0_araddr[11:0]} + (({23'd0, s0_arlen} + 32'd1) << s0_arsize)) <= 32'd4096));

    // 2. AXI4 S3 L2/DDR4 Protocol Assertions
    a_axi_s3_aw_stable: assert property (@(posedge clk) disable iff (!rst_n)
        (s3_awvalid && !s3_awready) |=> (s3_awvalid && $stable({s3_awid, s3_awaddr, s3_awlen, s3_awsize, s3_awburst})));
    a_axi_s3_w_stable:  assert property (@(posedge clk) disable iff (!rst_n)
        (s3_wvalid && !s3_wready)   |=> (s3_wvalid  && $stable({s3_wdata, s3_wstrb, s3_wlast})));
    a_axi_s3_b_stable:  assert property (@(posedge clk) disable iff (!rst_n)
        s3_bvalid |-> (s3_bready or (##1 (s3_bvalid && $stable({s3_bid, s3_bresp})))));
    a_axi_s3_ar_stable: assert property (@(posedge clk) disable iff (!rst_n)
        (s3_arvalid && !s3_arready) |=> (s3_arvalid && $stable({s3_arid, s3_araddr, s3_arlen, s3_arsize, s3_arburst})));
    a_axi_s3_r_stable:  assert property (@(posedge clk) disable iff (!rst_n)
        s3_rvalid |-> (s3_rready or (##1 (s3_rvalid && $stable({s3_rid, s3_rdata, s3_rresp, s3_rlast})))));
    // Functional masters (ID != 4'd3) must never cross AXI4 4KB boundaries;
    // external EJTAG debug TAP (ID == 4'd3) intentionally injects 4KB-crossing
    // negative tests to verify ddr4c_axi_frontend SLVERR (RR_ERR / WR_ERR_DRAIN).
    a_axi_s3_aw_4kb:    assert property (@(posedge clk) disable iff (!rst_n)
        (s3_awvalid && (s3_awid != 4'd3) && (s3_awburst == 2'b01)) |-> (({20'd0, s3_awaddr[11:0]} + (({23'd0, s3_awlen} + 32'd1) << s3_awsize)) <= 32'd4096));
    a_axi_s3_ar_4kb:    assert property (@(posedge clk) disable iff (!rst_n)
        (s3_arvalid && (s3_arid != 4'd3) && (s3_arburst == 2'b01)) |-> (({20'd0, s3_araddr[11:0]} + (({23'd0, s3_arlen} + 32'd1) << s3_arsize)) <= 32'd4096));

    // 3. Dual-Core SCU MESI, Architectural LL/SC & M1/M5 AXI4 A3.2.1 Invariants
    a_scu_grant_mutex: assert property (@(posedge clk) disable iff (!rst_n)
        !(scu_c0_req_ready && scu_c1_req_ready));
    a_scu_snoop_mutex: assert property (@(posedge clk) disable iff (!rst_n)
        !(scu_c0_snp_valid && scu_c1_snp_valid));
    a_scu_resp_mutex:  assert property (@(posedge clk) disable iff (!rst_n)
        !(scu_c0_resp_valid && scu_c1_resp_valid));
    a_cpu_ll0_peer_clear: assert property (@(posedge clk) disable iff (!rst_n)
        (c0_ll_valid && !c0_exc_flush && c0_snoop_valid && (c0_ll_line == c0_snoop_line)) |=> !c0_ll_valid);
    a_cpu_ll1_peer_clear: assert property (@(posedge clk) disable iff (!rst_n || c1_in_reset)
        (c1_ll_valid && !c1_exc_flush && c1_snoop_valid && (c1_ll_line == c1_snoop_line)) |=> !c1_ll_valid);
    a_axi_m1_aw_stable: assert property (@(posedge clk) disable iff (!rst_n)
        (m1_awvalid && !m1_awready) |=> (m1_awvalid && $stable({m1_awid, m1_awaddr, m1_awlen, m1_awsize, m1_awburst})));
    a_axi_m1_ar_stable: assert property (@(posedge clk) disable iff (!rst_n)
        (m1_arvalid && !m1_arready) |=> (m1_arvalid && $stable({m1_arid, m1_araddr, m1_arlen, m1_arsize, m1_arburst})));
    a_axi_m5_ar_stable: assert property (@(posedge clk) disable iff (!rst_n || c1_in_reset)
        (m5_arvalid && !m5_arready) |=> (m5_arvalid && $stable({m5_arid, m5_araddr, m5_arlen, m5_arsize, m5_arburst})));

    // 4. 4-Way WB L2 Tag Uniqueness & Dirty Eviction Burst Invariants
    a_l2_tag_onehot0: assert property (@(posedge clk) disable iff (!rst_n)
        ((l2_state == 4'd1) && !l2_req_uncached) |-> $onehot0(l2_way_hit_vec));
    a_l2_evict_wlast_beat7: assert property (@(posedge clk) disable iff (!rst_n)
        ((l2_state == 4'd7) && l2_m_wvalid && l2_m_wlast) |-> (l2_line_beat == 3'd7));

    // 5. APB3 Setup-to-Access Timing Invariants
    a_apb_penable_needs_psel: assert property (@(posedge clk) disable iff (!rst_n)
        apb_penable |-> apb_psel);
    a_apb_setup_to_access: assert property (@(posedge clk) disable iff (!rst_n)
        (apb_psel && !apb_penable) |=> (apb_psel && apb_penable && $stable({apb_paddr, apb_pwrite, apb_pwdata})));

    // 6. Protocol Cover Properties
    c_scu_c0_peer_intervention: cover property (@(posedge clk) disable iff (!rst_n)
        scu_c0_resp_valid && scu_c0_resp_from_peer);
    c_scu_c1_peer_intervention: cover property (@(posedge clk) disable iff (!rst_n)
        scu_c1_resp_valid && scu_c1_resp_from_peer);
    c_scu_upgrade_clean_unique: cover property (@(posedge clk) disable iff (!rst_n)
        (scu_c0_req_valid && scu_c0_req_ready && (scu_c0_req_cmd == 2'b10)) ||
        (scu_c1_req_valid && scu_c1_req_ready && (scu_c1_req_cmd == 2'b10)));
    c_scu_dirty_writeback: cover property (@(posedge clk) disable iff (!rst_n)
        (scu_c0_req_valid && scu_c0_req_ready && (scu_c0_req_cmd == 2'b11)) ||
        (scu_c1_req_valid && scu_c1_req_ready && (scu_c1_req_cmd == 2'b11)));
    c_l2_dirty_evict_burst: cover property (@(posedge clk) disable iff (!rst_n)
        (l2_state == 4'd7) && l2_m_wvalid && l2_m_wlast);
    c_l2_uncached_bypass: cover property (@(posedge clk) disable iff (!rst_n)
        (l2_state == 4'd1) && l2_req_uncached);

endmodule
