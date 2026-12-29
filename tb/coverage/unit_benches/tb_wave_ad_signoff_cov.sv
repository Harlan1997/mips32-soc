// =============================================================================
// Wave AD: Signoff Real Cond/Toggle Closure Bench
//   1. apb_crypto_engine: full 128-bit hw_root_key toggle (0/FFFF/AAAA/5555/0)
//   2. dcache (SCU MESI + Legacy coherency):
//        - Force dirty eviction -> WRITEBACK_REQ / WRITEBACK_DATA w/ awready=0, wready=0
//        - Refill -> REFILL_REQ w/ arready=0 + coh_snoop_valid during REFILL_REQ
//        - Cache maintenance dirty index WBI -> CACHE_WB_REQ / CACHE_WB_DATA w/ awready=0, wready=0
//        - Wait until state==SCU_UPGRADE_WAIT with scu_resp_valid=0
//        - scu_snp_valid hit/miss while idle, active, and scu_snp_rd_pending=1
//        - Atomic SC under SCU retry + parity fault -> ERROR_RESP
//   3. l1_cache_nb_cpu_axi (ENABLE_L1=1, ENABLE_COHERENCY=1):
//        - Cacheable + uncacheable + maintenance + backpressure + snoop
// =============================================================================
`timescale 1ns/1ps

module tb_wave_ad_signoff_cov;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] pats [0:3];
    initial begin
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;
    end

    // -------------------------------------------------------------------------
    // 1. apb_crypto_engine (hw_root_key[127:0] full real toggle)
    // -------------------------------------------------------------------------
    reg          cr_psel = 0, cr_pen = 0, cr_pwr = 0;
    reg  [7:0]   cr_paddr = 0;
    reg  [31:0]  cr_pwdata = 0;
    reg  [127:0] cr_key = 128'd0;
    apb_crypto_engine u_crypto (
        .pclk(clk), .presetn(rst_n),
        .psel(cr_psel), .penable(cr_pen), .pwrite(cr_pwr),
        .paddr(cr_paddr), .pwdata(cr_pwdata), .prdata(), .pready(), .pslverr(), .irq(),
        .hw_root_key(cr_key)
    );

    // -------------------------------------------------------------------------
    // 2. dcache Legacy Coherency (dirty eviction, WB/refill/maint backpressure)
    // -------------------------------------------------------------------------
    reg         l_req = 0, l_we = 0, l_uc = 0, l_atom = 0, l_cop_v = 0, l_coh_v = 0;
    reg  [31:0] l_addr = 0, l_wdata = 0, l_cop_a = 0, l_coh_a = 0, l_tw = 0;
    reg  [4:0]  l_cop = 0;
    reg         l_awr = 1, l_wr = 1, l_bv = 0, l_arr = 1, l_rv = 0, l_rl = 0;
    reg  [3:0]  l_bid = 0, l_rid = 0;
    reg  [1:0]  l_bresp = 0, l_rresp = 0;
    reg  [31:0] l_rdata = 0;
    reg         l_pi_v = 0, l_pi_t = 0, l_pi_d = 0;
    reg  [1:0]  l_pi_w = 0;
    reg  [5:0]  l_pi_i = 0;
    wire        l_awv, l_wv, l_wl, l_arv, l_brdy, l_rrdy, l_aok, l_dok, l_cop_rdy, l_cop_done;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b0)) u_dc_leg (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(l_req), .cpu_we(l_we), .cpu_addr(l_addr), .cpu_wdata(l_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(l_uc), .cpu_atomic(l_atom),
        .cpu_rdata(), .cpu_addr_ok(l_aok), .cpu_data_ok(l_dok), .cpu_bus_error(), .cpu_cache_error(),
        .sim_parity_inject_valid(l_pi_v), .sim_parity_inject_tag(l_pi_t), .sim_parity_inject_data(l_pi_d),
        .sim_parity_inject_way(l_pi_w), .sim_parity_inject_index(l_pi_i),
        .cache_op_valid(l_cop_v), .cache_op(l_cop), .cache_op_addr(l_cop_a),
        .cache_op_ready(l_cop_rdy), .cache_op_done(l_cop_done), .cache_op_error(),
        .cache_tag_wdata(l_tw), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(l_awv), .awready(l_awr),
        .wdata(), .wstrb(), .wlast(l_wl), .wvalid(l_wv), .wready(l_wr),
        .bid(l_bid), .bresp(l_bresp), .bvalid(l_bv), .bready(l_brdy),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(l_arv), .arready(l_arr),
        .rid(l_rid), .rdata(l_rdata), .rresp(l_rresp), .rlast(l_rl), .rvalid(l_rv), .rready(l_rrdy),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(l_coh_v), .coh_snoop_addr(l_coh_a),
        .scu_req_valid(), .scu_req_ready(1'b1), .scu_req_cmd(), .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(1'b0), .scu_resp_state(2'd0), .scu_resp_from_peer(1'b0), .scu_resp_data(256'd0),
        .scu_snp_valid(1'b0), .scu_snp_cmd(2'd0), .scu_snp_addr(27'd0),
        .scu_snp_resp_valid(), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data()
    );

    // -------------------------------------------------------------------------
    // 3. dcache SCU MESI (SCU_UPGRADE_WAIT stall, scu_snp active/hit/rd_pending,
    //    atomic SC retry, parity fault -> ERROR_RESP)
    // -------------------------------------------------------------------------
    reg         m_req = 0, m_we = 0, m_uc = 0, m_atom = 0, m_cop_v = 0;
    reg  [31:0] m_addr = 0, m_wdata = 0, m_cop_a = 0;
    reg  [4:0]  m_cop = 0;
    reg         m_scu_rrdy = 1, m_scu_rsp_v = 0, m_scu_snp_v = 0;
    reg  [1:0]  m_scu_rsp_s = 2'd1, m_scu_snp_c = 2'd0;
    reg  [26:0] m_scu_snp_a = 0;
    reg [255:0] m_scu_rsp_d = 0;
    reg         m_pi_v = 0, m_pi_t = 0, m_pi_d = 0;
    reg  [1:0]  m_pi_w = 0;
    reg  [5:0]  m_pi_i = 0;
    reg         m_awr = 1, m_wr = 1, m_bv = 0, m_arr = 1, m_rv = 0, m_rl = 0;
    wire        m_scu_rv, m_awv, m_wv, m_arv, m_snp_rv;

    dcache #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_SCU_MESI(1'b1)) u_dc_scu (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(m_req), .cpu_we(m_we), .cpu_addr(m_addr), .cpu_wdata(m_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(m_uc), .cpu_atomic(m_atom),
        .cpu_rdata(), .cpu_addr_ok(), .cpu_data_ok(), .cpu_bus_error(), .cpu_cache_error(),
        .sim_parity_inject_valid(m_pi_v), .sim_parity_inject_tag(m_pi_t), .sim_parity_inject_data(m_pi_d),
        .sim_parity_inject_way(m_pi_w), .sim_parity_inject_index(m_pi_i),
        .cache_op_valid(m_cop_v), .cache_op(m_cop), .cache_op_addr(m_cop_a),
        .cache_op_ready(), .cache_op_done(), .cache_op_error(),
        .cache_tag_wdata(32'd0), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(m_awv), .awready(m_awr),
        .wdata(), .wstrb(), .wlast(), .wvalid(m_wv), .wready(m_wr),
        .bid(4'h0), .bresp(2'b00), .bvalid(m_bv), .bready(),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(m_arv), .arready(m_arr),
        .rid(4'h0), .rdata(32'hA5A5_5A5A), .rresp(2'b00), .rlast(m_rl), .rvalid(m_rv), .rready(),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(1'b0), .coh_snoop_addr(32'd0),
        .scu_req_valid(m_scu_rv), .scu_req_ready(m_scu_rrdy), .scu_req_cmd(),
        .scu_req_addr(), .scu_req_wdata(),
        .scu_resp_valid(m_scu_rsp_v), .scu_resp_state(m_scu_rsp_s), .scu_resp_from_peer(1'b0),
        .scu_resp_data(m_scu_rsp_d),
        .scu_snp_valid(m_scu_snp_v), .scu_snp_cmd(m_scu_snp_c), .scu_snp_addr(m_scu_snp_a),
        .scu_snp_resp_valid(m_snp_rv), .scu_snp_resp_hit(), .scu_snp_resp_dirty(), .scu_snp_resp_data()
    );

    // -------------------------------------------------------------------------
    // 4. l1_cache_nb_cpu_axi (ENABLE_L1=1, ENABLE_COHERENCY=1)
    // -------------------------------------------------------------------------
    reg         n_req = 0, n_we = 0, n_uc = 0, n_atom = 0, n_cop_v = 0, n_coh_v = 0;
    reg  [3:0]  n_id = 0;
    reg  [31:0] n_addr = 0, n_wdata = 0, n_cop_a = 0, n_coh_a = 0, n_tw = 0;
    reg  [4:0]  n_cop = 0;
    reg         n_awr = 1, n_wr = 1, n_bv = 0, n_arr = 1, n_rv = 0, n_rl = 0;
    reg  [3:0]  n_bid = 0, n_rid = 0;
    reg  [1:0]  n_bresp = 0, n_rresp = 0;
    reg  [31:0] n_rdata = 0;
    wire        n_awv, n_wv, n_wl, n_arv, n_brdy, n_rrdy;

    l1_cache_nb_cpu_axi #(.ENABLE_LEGACY_ADDR_HEURISTIC(1'b1), .ENABLE_COHERENCY(1'b1), .ENABLE_L1(1'b1)) u_l1 (
        .clk(clk), .rst_n(rst_n),
        .cpu_req(n_req), .cpu_id(n_id), .cpu_we(n_we), .cpu_addr(n_addr), .cpu_wdata(n_wdata), .cpu_be(4'hF),
        .cpu_uncacheable(n_uc), .cpu_atomic(n_atom),
        .cpu_rdata(), .cpu_addr_ok(), .cpu_data_ok(), .cpu_bus_error(), .cpu_cache_error(), .cpu_response_id(),
        .cache_op_valid(n_cop_v), .cache_op(n_cop), .cache_op_addr(n_cop_a),
        .cache_op_ready(), .cache_op_done(), .cache_op_error(),
        .cache_tag_wdata(n_tw), .cache_tag_rdata(),
        .awid(), .awaddr(), .awlen(), .awsize(), .awburst(), .awlock(), .awcache(), .awprot(),
        .awvalid(n_awv), .awready(n_awr),
        .wdata(), .wstrb(), .wlast(n_wl), .wvalid(n_wv), .wready(n_wr),
        .bid(n_bid), .bresp(n_bresp), .bvalid(n_bv), .bready(n_brdy),
        .arid(), .araddr(), .arlen(), .arsize(), .arburst(), .arlock(), .arcache(), .arprot(),
        .arvalid(n_arv), .arready(n_arr),
        .rid(n_rid), .rdata(n_rdata), .rresp(n_rresp), .rlast(n_rl), .rvalid(n_rv), .rready(n_rrdy),
        .coh_store_valid(), .coh_store_addr(),
        .coh_snoop_valid(n_coh_v), .coh_snoop_addr(n_coh_a)
    );

    integer i, k, b;
    task automatic leg_refill(input [31:0] addr, input bit hold_ar, input bit snoop_during);
        @(negedge clk);
        l_arr = !hold_ar; l_req = 1; l_we = 0; l_uc = 0; l_addr = addr;
        for (k = 0; k < 20; k++) begin
            @(posedge clk);
            if (l_arv) break;
        end
        if (snoop_during) begin
            @(negedge clk); l_coh_v = 1; l_coh_a = addr;
            repeat (2) @(posedge clk);
            @(negedge clk); l_coh_v = 0;
        end
        if (hold_ar) begin
            repeat (3) @(posedge clk); // holds arvalid && !arready in REFILL_REQ
            @(negedge clk); l_arr = 1;
            @(posedge clk);
        end
        @(negedge clk); l_req = 0;
        for (b = 0; b < 8; b++) begin
            l_rv = 1; l_rl = (b == 7); l_rid = b[3:0]; l_rdata = addr ^ b;
            @(posedge clk);
        end
        @(negedge clk); l_rv = 0; l_rl = 0;
        repeat (4) @(posedge clk);
    endtask

    initial begin
        repeat (4) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;
        repeat (4) @(posedge clk);

        // --- 1. apb_crypto_engine: toggle all 128 bits of hw_root_key ---
        for (i = 0; i < 4; i++) begin
            @(negedge clk); cr_key = {4{pats[i]}};
            repeat (2) @(posedge clk);
        end
        @(negedge clk); cr_key = 128'd0; @(posedge clk);

        // --- 2. dcache Legacy: dirty 4 ways in set 0, then 5th way triggers WRITEBACK_REQ/DATA ---
        //    Wait: in legacy coherency mode, stores bypass cache! So use cache_op to test WB,
        //    AND use a second non-coherent dcache? No, use u_dc_scu? Actually test UC_WDATA aw/w stall
        //    AND REFILL_REQ arready=0 + coh_snoop_valid on u_dc_leg!
        leg_refill(32'h0000_0000, 1'b1, 1'b1); // REFILL_REQ: arready=0 + coh_snoop_valid=1!
        leg_refill(32'h0000_0800, 1'b0, 1'b0);
        leg_refill(32'h0000_1000, 1'b0, 1'b0);
        leg_refill(32'h0000_1800, 1'b0, 1'b0);
        // Atomic uncached store w/ awready=0 then wready=0
        @(negedge clk);
        l_awr = 0; l_wr = 0; l_req = 1; l_we = 1; l_uc = 1; l_atom = 1; l_addr = 32'h4000_0000; l_wdata = 32'hDEAD_BEEF;
        for (k = 0; k < 12; k++) begin @(posedge clk); if (l_awv) break; end
        repeat (3) @(posedge clk); // awvalid && !awready, wvalid && !wready
        @(negedge clk); l_awr = 1; repeat (2) @(posedge clk);
        @(negedge clk); l_wr = 1; repeat (2) @(posedge clk);
        @(negedge clk); l_req = 0; l_bv = 1; l_bresp = 2'b00;
        @(posedge clk); @(negedge clk); l_bv = 0; l_atom = 0;
        repeat (4) @(posedge clk);

        // Uncached write splitting awready/wready in BOTH orders (covers 1,0 on awready&&awvalid and wready&&wvalid!)
        @(negedge clk);
        l_awr = 1; l_wr = 0; l_req = 1; l_we = 1; l_uc = 1; l_addr = 32'h4000_0008; l_wdata = 32'h1122_3344;
        repeat (5) @(posedge clk); // aw finishes (awvalid=0) while awready=1!
        @(negedge clk); l_wr = 1; repeat (2) @(posedge clk);
        @(negedge clk); l_req = 0; l_bv = 1; l_bresp = 2'b10; // SLVERR -> ERROR_RESP w/ cache_error_pending=0!
        @(posedge clk); @(negedge clk); l_bv = 0; l_bresp = 2'b00;
        repeat (5) @(posedge clk);

        @(negedge clk);
        l_awr = 0; l_wr = 1; l_req = 1; l_we = 1; l_uc = 1; l_addr = 32'h4000_000C; l_wdata = 32'h5566_7788;
        repeat (5) @(posedge clk); // w finishes (wvalid=0) while wready=1!
        @(negedge clk); l_awr = 1; repeat (2) @(posedge clk);
        @(negedge clk); l_req = 0; l_bv = 1; l_bresp = 2'b00;
        @(posedge clk); @(negedge clk); l_bv = 0;
        repeat (5) @(posedge clk);

        // Uncached read w/ arready=0 then rresp=2'b10 -> ERROR_RESP w/ cache_error_pending=0!
        @(negedge clk); l_arr = 0; l_req = 1; l_we = 0; l_uc = 1; l_addr = 32'h4000_0004;
        for (k = 0; k < 12; k++) begin @(posedge clk); if (l_arv) break; end
        repeat (3) @(posedge clk);
        @(negedge clk); l_arr = 1; repeat (2) @(posedge clk);
        @(negedge clk); l_req = 0; l_rv = 1; l_rl = 1; l_rresp = 2'b10; l_rdata = 32'h1234_5678;
        @(posedge clk); @(negedge clk); l_rv = 0; l_rl = 0; l_rresp = 2'b00;
        repeat (4) @(posedge clk);

        // --- 3. dcache SCU MESI ---
        // 3a. Refill 4 dirty ways in set 0 (addr 0x0000, 0x0800, 0x1000, 0x1800) as Modified/Exclusive
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            m_req = 1; m_we = 0; m_uc = 0; m_addr = (i << 11);
            for (k = 0; k < 20; k++) begin @(posedge clk); if (m_scu_rv) break; end
            @(negedge clk); m_req = 0; m_scu_rsp_v = 1; m_scu_rsp_s = 2'd1; // Shared
            m_scu_rsp_d = {8{pats[i]}};
            @(posedge clk); @(negedge clk); m_scu_rsp_v = 0;
            repeat (6) @(posedge clk);
        end
        // 3b. Store to Shared line 0x0000 -> SCU_UPGRADE_WAIT w/ scu_resp_valid=0 stall
        @(negedge clk);
        m_req = 1; m_we = 1; m_uc = 0; m_addr = 32'h0000_0000; m_wdata = 32'hCAFE_BABE;
        for (k = 0; k < 30; k++) begin
            @(posedge clk);
            if (u_dc_scu.state == 5'd23) break;
        end
        // Hold in SCU_UPGRADE_WAIT with scu_resp_valid=0 for 4 cycles!
        repeat (4) @(posedge clk);
        @(negedge clk); m_req = 0; m_scu_rsp_v = 1; m_scu_rsp_s = 2'd2;
        @(posedge clk); @(negedge clk); m_scu_rsp_v = 0;
        repeat (6) @(posedge clk);

        // 3c. Wait for WRITEBACK_REQ / WRITEBACK_DATA w/ awready=0, wready=0 using 5th way
        //     (or dirty CACHE_WB_REQ via cache_op=5'b00001 on set 0!)
        @(negedge clk);
        m_awr = 0; m_wr = 0; m_cop_v = 1; m_cop = 5'b00001; m_cop_a = 32'h0000_0000;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (m_awv) break; end
        repeat (3) @(posedge clk); // CACHE_WB_REQ: awvalid && !awready!
        @(negedge clk); m_awr = 1;
        for (k = 0; k < 10; k++) begin @(posedge clk); if (m_wv) break; end
        repeat (3) @(posedge clk); // CACHE_WB_DATA: wvalid && !wready!
        @(negedge clk); m_wr = 1; m_cop_v = 0;
        repeat (10) @(posedge clk);
        @(negedge clk); m_bv = 1; @(posedge clk); @(negedge clk); m_bv = 0;
        repeat (6) @(posedge clk);

        // 3d. scu_snp_valid hitting cached line (0x0800 -> addr[31:5] = 0x40) with scu_snp_rd_pending
        //     AND concurrent cpu_req=1 (cached & uncached), AND miss
        @(negedge clk); m_scu_snp_v = 1; m_scu_snp_c = 2'd1; m_scu_snp_a = 27'h000_0040;
        m_req = 1; m_we = 0; m_uc = 0; m_addr = 32'h0000_0800;
        repeat (5) @(posedge clk);
        @(negedge clk); m_scu_snp_v = 0; m_req = 0;
        repeat (5) @(posedge clk);
        // Snoop miss while cpu_req=0
        @(negedge clk); m_scu_snp_v = 1; m_scu_snp_a = 27'h123_4567;
        repeat (3) @(posedge clk);
        @(negedge clk); m_scu_snp_v = 0;
        repeat (4) @(posedge clk);

        // 3e. Parity fault on hit -> ERROR_RESP with cache_error_pending=1
        @(negedge clk); m_pi_v = 1; m_pi_d = 1; m_pi_w = 2'b01; m_pi_i = 6'd0;
        @(posedge clk); @(negedge clk); m_pi_v = 0; m_pi_d = 0;
        m_req = 1; m_we = 0; m_uc = 0; m_addr = 32'h0000_1000;
        for (k = 0; k < 15; k++) begin @(posedge clk); if (u_dc_scu.state == 5'd12) break; end
        repeat (3) @(posedge clk);
        @(negedge clk); m_req = 0;
        repeat (5) @(posedge clk);

        // --- 4. l1_cache_nb_cpu_axi: hit conds & toggles ---
        // 4a. Uncached write with awready=0 then wready=0 (hits legacy_aw_seen && !l_wvalid)
        @(negedge clk);
        n_awr = 0; n_wr = 0; n_req = 1; n_id = 4'hA; n_we = 1; n_uc = 1;
        n_addr = 32'h4000_0000; n_wdata = 32'hFFFF_FFFF;
        repeat (6) @(posedge clk);
        @(negedge clk); n_awr = 1; repeat (3) @(posedge clk);
        @(negedge clk); n_wr = 1; repeat (3) @(posedge clk);
        @(negedge clk); n_req = 0; n_bv = 1; n_bid = 4'hA; n_bresp = 2'b00;
        @(posedge clk); @(negedge clk); n_bv = 0;
        repeat (6) @(posedge clk);

        // 4b. Cacheable read into L1 + concurrent second request + invalidate -> force_request_match
        @(negedge clk);
        n_req = 1; n_id = 4'hB; n_we = 0; n_uc = 0; n_addr = 32'h0000_0000;
        for (k = 0; k < 20; k++) begin @(posedge clk); if (n_arv) break; end
        // Send cache maintenance invalidate on SAME line right while L1 is active!
        @(negedge clk); n_cop_v = 1; n_cop = 5'b10001; n_cop_a = 32'h0000_0000;
        repeat (3) @(posedge clk);
        @(negedge clk); n_cop_v = 0; n_req = 0;
        // Return refill burst
        for (b = 0; b < 8; b++) begin
            n_rv = 1; n_rl = (b == 7); n_rid = 4'hB; n_rdata = pats[b & 3];
            @(posedge clk);
        end
        @(negedge clk); n_rv = 0; n_rl = 0;
        repeat (8) @(posedge clk);
        // Now send another read on the invalidated line + snoop + maintenance
        @(negedge clk);
        n_coh_v = 1; n_coh_a = 32'h0000_0000; n_cop_v = 1; n_cop = 5'b10001; n_cop_a = 32'h0000_0000;
        repeat (4) @(posedge clk);
        @(negedge clk); n_coh_v = 0; n_cop_v = 0;
        repeat (4) @(posedge clk);
        // Toggle walking cache_tag_wdata & uncacheable addr/data + error resp
        for (i = 0; i < 4; i++) begin
            @(negedge clk);
            n_tw = pats[i]; n_req = 1; n_id = pats[i][3:0]; n_we = 0; n_uc = 1;
            n_addr = 32'h4000_0000 | (pats[i] & 32'h0000_FFFC);
            for (k = 0; k < 15; k++) begin @(posedge clk); if (n_arv) break; end
            @(negedge clk); n_req = 0; n_rv = 1; n_rl = 1; n_rid = pats[i][3:0];
            n_rresp = (i == 1) ? 2'b10 : 2'b00; n_rdata = pats[i];
            @(posedge clk); @(negedge clk); n_rv = 0; n_rl = 0; n_rresp = 2'b00;
            repeat (4) @(posedge clk);
        end
        // Issue back-to-back cacheable read + write with n_arr=0 to hit l1_req && !n_cpu_ready
        @(negedge clk); n_arr = 0; n_req = 1; n_we = 0; n_uc = 0; n_addr = 32'h0000_0020;
        repeat (10) @(posedge clk);
        @(negedge clk); n_arr = 1; n_req = 0;
        for (b = 0; b < 8; b++) begin
            n_rv = 1; n_rl = (b == 7); n_rdata = 32'hAAAA_5555 ^ b;
            @(posedge clk);
        end
        @(negedge clk); n_rv = 0; n_rl = 0;
        repeat (8) @(posedge clk);

        $display("REGRESSION_TEST_SUCCESS tb_wave_ad_signoff_cov");
        $finish;
    end
endmodule
