`timescale 1ns/1ps

// =============================================================================
// Wave Z: High-ROI Zero-Exclusion D-Cache Condition/Branch/Toggle Closure Bench
// Covers both SCU-MESI and legacy-coherency dcache modes:
//   - scu_snp_active && scu_snp_any_hit (hit/miss while CPU requests active)
//   - uncacheable request concurrent with scu_snp_active & coh_snoop_valid
//   - AXI backpressure: awvalid && !awready, arvalid && !arready, wvalid && !wready
//   - Atomic load (req_buf_atomic && !req_buf_we) vs atomic store
//   - SCU_UPGRADE_WAIT with scu_resp_valid=0 stall
//   - coh_snoop_valid arriving during REFILL_REQ
//   - Parity fault injection (way 2 -> sim_parity_inject_way[1]) -> ERROR_RESP
//   - Maintenance index writeback-invalidate & index store tag
// =============================================================================
module tb_wave_z_dcache_cond_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    // Instance 1: SCU MESI mode
    reg         m_req = 0, m_we = 0, m_uc = 0, m_atom = 0;
    reg  [31:0] m_addr = 0, m_wdata = 0, m_cop_a = 0, m_tw = 0, m_coh_a = 0;
    reg  [3:0]  m_be = 4'hF;
    reg         m_pi_v = 0, m_pi_t = 0, m_pi_d = 0;
    reg  [1:0]  m_pi_w = 0;
    reg  [5:0]  m_pi_i = 0;
    reg         m_cop_v = 0;
    reg  [4:0]  m_cop = 0;
    reg         m_awrdy = 1, m_wrdy = 1, m_bv = 0, m_arrdy = 1, m_rv = 0, m_rl = 0;
    reg  [3:0]  m_bid = 0, m_rid = 0;
    reg  [1:0]  m_bresp = 0, m_rresp = 0;
    reg  [31:0] m_rdata = 0;
    reg         m_coh_v = 0;
    reg         m_scu_rrdy = 1, m_scu_rsp_v = 0, m_scu_rsp_fp = 0, m_scu_snp_v = 0;
    reg  [1:0]  m_scu_rsp_s = 2'd2, m_scu_snp_c = 2'd0;
    reg  [26:0] m_scu_snp_a = 0;
    reg [255:0] m_scu_rsp_d = 0;
    wire        m_aok, m_dok, m_berr, m_cerr, m_awv, m_wv, m_wl, m_arv, m_brdy, m_rrdy;
    wire        m_scu_rv, m_cop_rdy, m_cop_done, m_cop_err, m_snp_rv, m_snp_rh, m_snp_rd;
    wire [1:0]  m_scu_rc;
    wire [26:0] m_scu_ra;
    wire [255:0] m_scu_rw, m_snp_rdata;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1)) u_dc_scu (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(m_req), .cpu_we(m_we), .cpu_addr(m_addr), .cpu_wdata(m_wdata), .cpu_be(m_be),
        .cpu_uncacheable(m_uc), .cpu_atomic(m_atom),
        .cpu_rdata(), .cpu_addr_ok(m_aok), .cpu_data_ok(m_dok), .cpu_bus_error(m_berr), .cpu_cache_error(m_cerr),
        .sim_parity_inject_valid(m_pi_v), .sim_parity_inject_tag(m_pi_t), .sim_parity_inject_data(m_pi_d),
        .sim_parity_inject_way(m_pi_w), .sim_parity_inject_index(m_pi_i),
        .cache_op_valid(m_cop_v), .cache_op(m_cop), .cache_op_addr(m_cop_a),
        .cache_op_ready(m_cop_rdy), .cache_op_done(m_cop_done), .cache_op_error(m_cop_err),
        .cache_tag_wdata(m_tw), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(m_awv), .awready(m_awrdy),
        .wdata(), .wstrb(), .wlast(m_wl), .wvalid(m_wv), .wready(m_wrdy),
        .bid(m_bid), .bresp(m_bresp), .bvalid(m_bv), .bready(m_brdy),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(m_arv), .arready(m_arrdy),
        .rid(m_rid), .rdata(m_rdata), .rresp(m_rresp), .rlast(m_rl), .rvalid(m_rv), .rready(m_rrdy),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(m_coh_v), .coh_snoop_addr(m_coh_a),
        .scu_req_valid(m_scu_rv), .scu_req_ready(m_scu_rrdy), .scu_req_cmd(m_scu_rc),
        .scu_req_addr(m_scu_ra), .scu_req_wdata(m_scu_rw),
        .scu_resp_valid(m_scu_rsp_v), .scu_resp_state(m_scu_rsp_s), .scu_resp_from_peer(m_scu_rsp_fp),
        .scu_resp_data(m_scu_rsp_d),
        .scu_snp_valid(m_scu_snp_v), .scu_snp_cmd(m_scu_snp_c), .scu_snp_addr(m_scu_snp_a),
        .scu_snp_resp_valid(m_snp_rv), .scu_snp_resp_hit(m_snp_rh), .scu_snp_resp_dirty(m_snp_rd),
        .scu_snp_resp_data(m_snp_rdata)
    );

    // Instance 2: Legacy coherency mode (no SCU) for coh_snoop_valid during REFILL_REQ & AXI backpressure
    reg         l_req = 0, l_we = 0, l_uc = 0, l_atom = 0;
    reg  [31:0] l_addr = 0, l_wdata = 0, l_coh_a = 0, l_cop_a = 0, l_tw = 0;
    reg         l_awrdy = 1, l_wrdy = 1, l_bv = 0, l_arrdy = 1, l_rv = 0, l_rl = 0, l_coh_v = 0;
    reg  [3:0]  l_bid = 0, l_rid = 0;
    reg  [1:0]  l_bresp = 0, l_rresp = 0;
    reg  [31:0] l_rdata = 0;
    reg         l_cop_v = 0;
    reg  [4:0]  l_cop = 0;
    wire        l_aok, l_dok, l_awv, l_wv, l_wl, l_arv, l_cop_rdy, l_cop_done;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b0)) u_dc_leg (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(l_req), .cpu_we(l_we), .cpu_addr(l_addr), .cpu_wdata(l_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(l_uc), .cpu_atomic(l_atom),
        .cpu_rdata(), .cpu_addr_ok(l_aok), .cpu_data_ok(l_dok), .cpu_bus_error(), .cpu_cache_error(),
        .sim_parity_inject_valid(1'b0), .sim_parity_inject_tag(1'b0), .sim_parity_inject_data(1'b0),
        .sim_parity_inject_way(2'b00), .sim_parity_inject_index(6'd0),
        .cache_op_valid(l_cop_v), .cache_op(l_cop), .cache_op_addr(l_cop_a),
        .cache_op_ready(l_cop_rdy), .cache_op_done(l_cop_done), .cache_op_error(),
        .cache_tag_wdata(l_tw), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(l_awv), .awready(l_awrdy),
        .wdata(), .wstrb(), .wlast(l_wl), .wvalid(l_wv), .wready(l_wrdy),
        .bid(l_bid), .bresp(l_bresp), .bvalid(l_bv), .bready(),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(l_arv), .arready(l_arrdy),
        .rid(l_rid), .rdata(l_rdata), .rresp(l_rresp), .rlast(l_rl), .rvalid(l_rv), .rready(),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(l_coh_v), .coh_snoop_addr(l_coh_a),
        .scu_req_valid(), .scu_req_ready(1'b1), .scu_req_cmd(), .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(1'b0), .scu_resp_state(2'd0), .scu_resp_from_peer(1'b0), .scu_resp_data(256'd0),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data()
    );

    integer k, b;
    initial begin
        repeat(4) @(posedge clk);
        rst_n = 1'b1;
        repeat(4) @(posedge clk);

        // ---- 1. SCU MESI instance ----
        // 1a. Refill line 0x0000_0100 as Shared (state=1)
        @(negedge clk);
        m_req = 1; m_we = 0; m_uc = 0; m_atom = 0; m_addr = 32'h0000_0100;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_req = 0; m_scu_rsp_v = 1; m_scu_rsp_s = 2'd1; m_scu_rsp_d = {8{32'hA5A5_5A5A}};
        @(posedge clk); @(negedge clk); m_scu_rsp_v = 0;
        repeat(6) @(posedge clk);

        // 1b. Store hit on Shared line -> SCU_UPGRADE_WAIT with scu_resp_valid=0 stall
        @(negedge clk);
        m_req = 1; m_we = 1; m_uc = 0; m_atom = 0; m_addr = 32'h0000_0100; m_wdata = 32'hDEAD_BEEF;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (m_scu_rv) break; end
        @(negedge clk); m_req = 0; m_scu_rsp_v = 0;
        repeat(4) @(posedge clk); // Hold SCU_UPGRADE_WAIT with scu_resp_valid=0!
        @(negedge clk); m_scu_rsp_v = 1; m_scu_rsp_s = 2'd2;
        @(posedge clk); @(negedge clk); m_scu_rsp_v = 0;
        repeat(6) @(posedge clk);

        // 1c. Concurrent scu_snp_valid (HIT & MISS) with cpu_req (cached & uncached)
        @(negedge clk); m_scu_snp_a = 27'h7FF_FFFF; m_scu_snp_v = 1; m_scu_snp_c = 2'd1;
        m_req = 1; m_we = 0; m_uc = 1; m_addr = 32'h4000_0000;
        repeat(3) @(posedge clk);
        @(negedge clk); m_scu_snp_v = 0; m_scu_snp_a = 27'h0; m_uc = 0; m_req = 0;
        repeat(6) @(posedge clk);

        // Snoop HIT while cached cpu_req=1
        @(negedge clk); m_scu_snp_a = 27'h000_0008; m_scu_snp_v = 1; m_scu_snp_c = 2'd0;
        m_req = 1; m_we = 0; m_uc = 0; m_addr = 32'h0000_0100;
        repeat(4) @(posedge clk);
        @(negedge clk); m_scu_snp_v = 0; m_req = 0;
        repeat(6) @(posedge clk);

        // 1d. Parity fault injection on way 2 (covers sim_parity_inject_way[1] & ERROR_RESP && cache_error_pending)
        @(negedge clk);
        m_pi_v = 1; m_pi_d = 1; m_pi_t = 0; m_pi_w = 2'b10; m_pi_i = 6'h08;
        @(posedge clk);
        @(negedge clk); m_pi_v = 0; m_pi_d = 0; m_pi_w = 2'b00;
        // Read injected line to trigger ERROR_RESP
        m_req = 1; m_we = 0; m_uc = 0; m_addr = 32'h0000_0100;
        repeat(8) @(posedge clk);
        @(negedge clk); m_req = 0;
        repeat(4) @(posedge clk);

        // 1e. Uncached write/read with AXI backpressure (awready=0, wready=0, arready=0) + bid/rid toggle
        @(negedge clk);
        m_awrdy = 0; m_wrdy = 0; m_arrdy = 0;
        m_req = 1; m_we = 1; m_uc = 1; m_atom = 1; m_addr = 32'h4000_1000; m_wdata = 32'h1234_5678;
        repeat(4) @(posedge clk);
        @(negedge clk); m_awrdy = 1; repeat(2) @(posedge clk);
        @(negedge clk); m_wrdy = 1; repeat(2) @(posedge clk);
        @(negedge clk); m_req = 0; m_bv = 1; m_bid = 4'hF; m_bresp = 2'b00;
        @(posedge clk); @(negedge clk); m_bv = 0; m_bid = 4'h0;
        repeat(4) @(posedge clk);
        m_req = 1; m_we = 0; m_uc = 1; m_atom = 1; m_addr = 32'h4000_1000; // atomic load
        repeat(4) @(posedge clk);
        @(negedge clk); m_arrdy = 1; repeat(2) @(posedge clk);
        @(negedge clk); m_req = 0; m_rv = 1; m_rl = 1; m_rid = 4'hF; m_rdata = 32'hAAAA_5555;
        @(posedge clk); @(negedge clk); m_rv = 0; m_rl = 0; m_rid = 4'h0;
        repeat(4) @(posedge clk);

        // 1f. CACHE maintenance ops with full maint_addr / maint_op toggle
        @(negedge clk); m_cop_v = 1; m_cop = 5'b00001; m_cop_a = 32'hFFFF_FFE0; m_tw = 32'hFFFF_FFFF;
        repeat(8) @(posedge clk);
        @(negedge clk); m_cop_v = 0; m_cop = 5'b01001; m_cop_a = 32'h0; m_tw = 32'h0;
        repeat(4) @(posedge clk);
        @(negedge clk); m_cop_v = 1; m_cop = 5'b01001; m_cop_a = 32'h0000_0100;
        repeat(8) @(posedge clk);
        @(negedge clk); m_cop_v = 0;
        repeat(4) @(posedge clk);

        // ---- 2. Legacy coherency instance ----
        // 2a. Cacheable read refill with arready=0 backpressure AND coh_snoop_valid during REFILL_REQ
        @(negedge clk);
        l_arrdy = 0; l_req = 1; l_we = 0; l_uc = 0; l_atom = 0; l_addr = 32'h0000_0200;
        l_coh_v = 1; l_coh_a = 32'h0000_0200;
        repeat(4) @(posedge clk);
        @(negedge clk); l_coh_v = 0; l_arrdy = 1;
        for (k = 0; k < 15; k++) begin @(posedge clk); if (l_arv) break; end
        @(negedge clk); l_req = 0;
        for (b = 0; b < 8; b++) begin
            l_rv = 1; l_rl = (b == 7); l_rid = 4'hF - b[3:0]; l_rdata = 32'h55AA_0000 | b;
            @(posedge clk);
        end
        @(negedge clk); l_rv = 0; l_rl = 0;
        repeat(4) @(posedge clk);

        // 2b. Atomic store (req_buf_atomic && req_buf_we) + AXI awready/wready backpressure
        @(negedge clk);
        l_awrdy = 0; l_wrdy = 0; l_req = 1; l_we = 1; l_uc = 0; l_atom = 1; l_addr = 32'h0000_0200; l_wdata = 32'hCAFE_BABE;
        repeat(4) @(posedge clk);
        @(negedge clk); l_awrdy = 1; repeat(2) @(posedge clk);
        @(negedge clk); l_wrdy = 1; repeat(2) @(posedge clk);
        @(negedge clk); l_req = 0; l_bv = 1; l_bid = 4'hF;
        @(posedge clk); @(negedge clk); l_bv = 0; l_bid = 4'h0;
        repeat(4) @(posedge clk);

        // 2c. Legacy maintenance index WBI
        @(negedge clk); l_cop_v = 1; l_cop = 5'b00001; l_cop_a = 32'h0000_0200;
        repeat(10) @(posedge clk);
        @(negedge clk); l_cop_v = 0;
        repeat(4) @(posedge clk);

        // 2d. Toggle uncacheable store/load with coh_snoop_valid
        @(negedge clk);
        l_coh_v = 1; l_coh_a = 32'hFFFF_FFFC; l_req = 1; l_we = 0; l_uc = 1; l_addr = 32'h4000_0000;
        repeat(3) @(posedge clk);
        @(negedge clk); l_coh_v = 0; l_req = 0; l_uc = 0; l_coh_a = 32'h0;
        repeat(4) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_z_dcache_cond_cov");
        $finish;
    end
endmodule
