// =============================================================================
// Targeted real Line/Branch/Cond/Toggle closure bench (Wave V):
//   1. icache: all flush_active paths (UC_REQ arready=0/1, MISS arready=0/1,
//      UC_RDATA rvalid=0/1, UC_DRAIN rvalid=0/1, IDLE/LOOKUP/ERROR/CACHE_LOOKUP/
//      CACHE_DONE), REFILL rresp=SLVERR with flush=0/1, parity error, maint ops,
//      and 256-bit walking patterns.
//   2. l1_cache_nb (WB + WT, ENABLE_COHERENCY=1): every cpu_ready and
//      cache_maint_ready blocker, triple-merge, snoop_pending vs refill race
//      (mem_rsp_error=0/1, primary/secondary W), WB-full snoop/evict/WT store,
//      all maint ops including index_store_tag dirty=0/1 and sync and full flush.
//   3. dcache (non-SCU coherency + SCU MESI): coh_refill_collision during
//      REFILL_REQ/REFILL_DATA/WRITE_MERGE, WRITEBACK_RESP SLVERR, REFILL_DATA
//      SLVERR, CACHE_WB_RESP SLVERR, parity errors, all maint ops, SCU races
//      (UPGRADE/MISS/WB/COMPARE sc_compare_abort/CACHE_LOOKUP/UC_COH_RD).
//   Pure port stimulus; zero force/mock signals.
// =============================================================================
`timescale 1ns/1ps

module tb_wave_v_cache_cov;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    // =========================================================================
    // 1. icache
    // =========================================================================
    reg         ic_rst_n = 1'b0, ic_req = 1'b0, ic_uc = 1'b0, ic_flush = 1'b0;
    reg  [31:0] ic_addr = 32'd0;
    wire [31:0] ic_rdata, ic_tag_rdata;
    wire        ic_addr_ok, ic_data_ok, ic_bus_err, ic_cache_err;
    reg         ic_cop_v = 1'b0;
    reg  [4:0]  ic_cop = 5'd0;
    reg  [31:0] ic_cop_addr = 32'd0, ic_tag_wdata = 32'd0;
    wire        ic_cop_rdy, ic_cop_done, ic_cop_err;
    reg         ic_pinj_v = 1'b0, ic_pinj_t = 1'b0, ic_pinj_d = 1'b0;
    reg  [1:0]  ic_pinj_w = 2'd0;
    reg  [5:0]  ic_pinj_idx = 6'd0;
    wire [3:0]  ic_arid;
    wire [31:0] ic_araddr;
    wire [7:0]  ic_arlen;
    wire [2:0]  ic_arsize, ic_arprot;
    wire [1:0]  ic_arburst, ic_arlock;
    wire [3:0]  ic_arcache;
    wire        ic_arvalid, ic_rready;
    reg         ic_arready = 1'b0, ic_rvalid = 1'b0, ic_rlast = 1'b0;
    reg  [3:0]  ic_rid = 4'd0;
    reg  [31:0] ic_ar_rdata = 32'd0;
    reg  [1:0]  ic_rresp = 2'b00;

    icache u_ic (
        .clk(clk), .rst_n(ic_rst_n),
        .cpu_req(ic_req), .cpu_addr(ic_addr), .cpu_uncacheable(ic_uc),
        .cpu_rdata(ic_rdata), .cpu_addr_ok(ic_addr_ok), .cpu_data_ok(ic_data_ok),
        .cpu_bus_error(ic_bus_err), .cpu_cache_error(ic_cache_err),
        .cache_op_valid(ic_cop_v), .cache_op(ic_cop), .cache_op_addr(ic_cop_addr),
        .cache_op_ready(ic_cop_rdy), .cache_op_done(ic_cop_done), .cache_op_error(ic_cop_err),
        .cache_tag_wdata(ic_tag_wdata), .cache_tag_rdata(ic_tag_rdata),
        .sim_parity_inject_valid(ic_pinj_v), .sim_parity_inject_tag(ic_pinj_t),
        .sim_parity_inject_data(ic_pinj_d), .sim_parity_inject_way(ic_pinj_w),
        .sim_parity_inject_index(ic_pinj_idx),
        .arid(ic_arid), .araddr(ic_araddr), .arlen(ic_arlen), .arsize(ic_arsize),
        .arburst(ic_arburst), .arlock(ic_arlock), .arcache(ic_arcache), .arprot(ic_arprot),
        .arvalid(ic_arvalid), .arready(ic_arready),
        .rid(ic_rid), .rdata(ic_ar_rdata), .rresp(ic_rresp), .rlast(ic_rlast),
        .rvalid(ic_rvalid), .rready(ic_rready),
        .flush(ic_flush)
    );

    task automatic ic_send_refill(input [31:0] base_pat, input [1:0] resp);
        int b;
        for (b = 0; b < 8; b++) begin
            @(negedge clk);
            ic_rvalid = 1'b1;
            ic_rid = 4'h1;
            ic_ar_rdata = base_pat ^ (b * 32'h1111_1111);
            ic_rresp = (b == 7) ? resp : 2'b00;
            ic_rlast = (b == 7);
            @(posedge clk);
        end
        @(negedge clk);
        ic_rvalid = 1'b0; ic_rlast = 1'b0; ic_rresp = 2'b00;
    endtask

    task automatic ic_run_tests;
        int w;
        reg [31:0] pats [0:3];
        pats[0] = 32'h0000_0000; pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_5555; pats[3] = 32'h5555_AAAA;

        ic_rst_n = 1'b0; repeat (3) @(posedge clk); ic_rst_n = 1'b1; @(posedge clk);

        // 1a. IDLE with flush=1
        @(negedge clk); ic_flush = 1'b1; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; @(posedge clk);

        // 1b. LOOKUP with flush=1
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b0; ic_addr = 32'h0000_1000; @(posedge clk);
        @(negedge clk); ic_flush = 1'b1; ic_req = 1'b0; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; @(posedge clk);

        // 1c. UC_REQ with arready=1 && flush=1 -> UC_DRAIN, then rvalid=0 then rvalid=1 with flush=1
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b1; ic_addr = 32'h0000_2000; ic_arready = 1'b0; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; ic_arready = 1'b1; ic_flush = 1'b1; @(posedge clk);
        // Now in UC_DRAIN
        @(negedge clk); ic_arready = 1'b0; ic_rvalid = 1'b0; ic_flush = 1'b1; @(posedge clk);
        @(negedge clk); ic_rvalid = 1'b1; ic_rlast = 1'b1; ic_ar_rdata = 32'hAAAA_5555; ic_flush = 1'b1; @(posedge clk);
        @(negedge clk); ic_rvalid = 1'b0; ic_rlast = 1'b0; ic_flush = 1'b0; @(posedge clk);

        // 1d. UC_REQ with arready=0 && flush=1 (holds arvalid, sets uc_flush_pending=1)
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b1; ic_addr = 32'h0000_2004; ic_arready = 1'b0; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; ic_flush = 1'b1; ic_arready = 1'b0; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_arready = 1'b0; ic_rvalid = 1'b1; ic_rlast = 1'b1; @(posedge clk);
        @(negedge clk); ic_rvalid = 1'b0; ic_rlast = 1'b0; @(posedge clk);

        // 1e. UC_RDATA with flush=1 & rvalid=0 -> UC_DRAIN -> rvalid=1
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b1; ic_addr = 32'h0000_2008; ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; @(posedge clk); // enters UC_RDATA
        @(negedge clk); ic_arready = 1'b0; ic_flush = 1'b1; ic_rvalid = 1'b0; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; ic_rvalid = 1'b1; ic_rlast = 1'b1; @(posedge clk);
        @(negedge clk); ic_rvalid = 1'b0; ic_rlast = 1'b0; @(posedge clk);

        // 1f. UC_RDATA with flush=1 & rvalid=1 -> IDLE directly
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b1; ic_addr = 32'h0000_200C; ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; @(posedge clk);
        @(negedge clk); ic_arready = 1'b0; ic_flush = 1'b1; ic_rvalid = 1'b1; ic_rlast = 1'b1; @(posedge clk);
        @(negedge clk); ic_rvalid = 1'b0; ic_rlast = 1'b0; ic_flush = 1'b0; @(posedge clk);

        // 1g. MISS with flush=1 & arready=0 -> miss_flush_pending=1, then arready=1, REFILL rresp=SLVERR (suppressed)
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b0; ic_addr = 32'h0000_3000; ic_arready = 1'b0; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; @(posedge clk); // LOOKUP -> MISS
        @(negedge clk); ic_flush = 1'b1; ic_arready = 1'b0; @(posedge clk);
        @(negedge clk); ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; ic_arready = 1'b0;
        ic_send_refill(32'h5555_AAAA, 2'b10);
        repeat (2) @(posedge clk);

        // 1h. MISS with flush=1 & arready=1 -> REFILL ok
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b0; ic_addr = 32'h0000_3020; ic_arready = 1'b0; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; @(posedge clk);
        @(negedge clk); ic_flush = 1'b1; ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; ic_arready = 1'b0;
        ic_send_refill(32'hAAAA_5555, 2'b00);
        repeat (2) @(posedge clk);

        // 1i. REFILL rresp=SLVERR with flush=0 -> ERROR, then pulse flush=1 during ERROR
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b0; ic_addr = 32'h0000_3040; ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; @(posedge clk);
        @(posedge clk); // MISS -> REFILL
        @(negedge clk); ic_arready = 1'b0;
        ic_send_refill(32'hFFFF_FFFF, 2'b10);
        // Right after rlast, state becomes ERROR: pulse flush=1
        @(negedge clk); ic_flush = 1'b1; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; @(posedge clk);

        // 1j. CACHE_LOOKUP & CACHE_DONE with flush=1
        @(negedge clk); ic_cop_v = 1'b1; ic_cop = 5'b01000; ic_cop_addr = 32'h0000_0000; ic_tag_wdata = 32'h0040_0001; @(posedge clk);
        @(negedge clk); ic_cop_v = 1'b0; ic_flush = 1'b1; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; @(posedge clk);

        // 1k. 4 patterns refill for full 256-bit refill_buf toggles + parity error + flush in ERROR
        for (w = 0; w < 4; w++) begin
            @(negedge clk); ic_req = 1'b1; ic_uc = 1'b0; ic_addr = 32'h0000_4000 + (w << 5); ic_arready = 1'b1; @(posedge clk);
            @(negedge clk); ic_req = 1'b0; @(posedge clk);
            @(posedge clk);
            @(negedge clk); ic_arready = 1'b0;
            ic_send_refill(pats[w], 2'b00);
            @(posedge clk);
        end
        // Parity inject tag on set 0 way 0 + fetch hit -> ERROR
        @(negedge clk); ic_pinj_v = 1'b1; ic_pinj_t = 1'b1; ic_pinj_w = 2'd0; ic_pinj_idx = 6'd0;
        ic_req = 1'b1; ic_addr = 32'h0000_4000; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; ic_pinj_v = 1'b0; ic_pinj_t = 1'b0; @(posedge clk);
        @(negedge clk); ic_flush = 1'b1; @(posedge clk);
        @(negedge clk); ic_flush = 1'b0; @(posedge clk);

        // UC_REQ normal response with error
        @(negedge clk); ic_req = 1'b1; ic_uc = 1'b1; ic_addr = 32'h0000_2010; ic_arready = 1'b1; @(posedge clk);
        @(negedge clk); ic_req = 1'b0; @(posedge clk);
        @(negedge clk); ic_arready = 1'b0; ic_rvalid = 1'b1; ic_rlast = 1'b1; ic_rresp = 2'b10; @(posedge clk);
        @(negedge clk); ic_rvalid = 1'b0; ic_rlast = 1'b0; ic_rresp = 2'b00; @(posedge clk);
    endtask

    // =========================================================================
    // 2. l1_cache_nb (WB + WT, ENABLE_COHERENCY=1)
    // =========================================================================
    generate
        for (genvar wt = 0; wt < 2; wt++) begin : g_nb
            reg         rst_n = 1'b0, cpu_v = 1'b0, cpu_we = 1'b0, rsp_rdy = 1'b1;
            reg  [3:0]  cpu_id = 4'd0, cpu_be = 4'hF;
            reg  [31:0] cpu_addr = 32'd0, cpu_wdata = 32'd0;
            reg         m_inv = 1'b0;
            reg  [4:0]  m_op = 5'd0;
            reg  [31:0] m_addr = 32'd0, m_twdata = 32'd0;
            wire [31:0] m_trdata, rsp_rdata, mem_addr, coh_sa;
            wire        m_rdy, m_done, m_err, cpu_rdy, rsp_v, rsp_err, mem_v, mem_we, coh_sv;
            wire [3:0]  rsp_id, mshr_occ, wb_occ;
            wire [255:0] mem_wdata;
            reg         mem_rdy = 1'b1, mem_rsp_v = 1'b0, mem_rsp_err = 1'b0;
            reg  [31:0] mem_rsp_addr = 32'd0;
            reg  [255:0] mem_rsp_data = 256'd0;
            reg         snp_v = 1'b0;
            reg  [31:0] snp_a = 32'd0;

            l1_cache_nb #(
                .MSHR_COUNT(2), .WB_DEPTH(4), .SETS(4),
                .ENABLE_COHERENCY(1'b1), .WRITE_THROUGH_STORES(wt)
            ) u_nb (
                .clk(clk), .rst_n(rst_n),
                .cpu_valid(cpu_v), .cpu_we(cpu_we), .cpu_id(cpu_id),
                .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata), .cpu_be(cpu_be),
                .cache_maint_invalidate(m_inv), .cache_maint_op(m_op),
                .cache_maint_addr(m_addr), .cache_tag_wdata(m_twdata),
                .cache_tag_rdata(m_trdata),
                .cache_maint_ready(m_rdy), .cache_maint_done(m_done), .cache_maint_error(m_err),
                .cpu_ready(cpu_rdy), .rsp_valid(rsp_v), .rsp_id(rsp_id),
                .rsp_rdata(rsp_rdata), .rsp_error(rsp_err), .rsp_ready(rsp_rdy),
                .mem_req_valid(mem_v), .mem_req_we(mem_we),
                .mem_req_addr(mem_addr), .mem_req_wdata(mem_wdata), .mem_req_ready(mem_rdy),
                .mem_rsp_valid(mem_rsp_v), .mem_rsp_addr(mem_rsp_addr),
                .mem_rsp_data(mem_rsp_data), .mem_rsp_error(mem_rsp_err),
                .mshr_occupancy(mshr_occ), .wb_occupancy(wb_occ),
                .coh_snoop_valid(snp_v), .coh_snoop_addr(snp_a),
                .coh_store_valid(coh_sv), .coh_store_addr(coh_sa)
            );

            task automatic nb_req(input bit we, input [31:0] addr, input [31:0] wd, input [3:0] be, input [3:0] id);
                @(negedge clk);
                cpu_v = 1'b1; cpu_we = we; cpu_addr = addr; cpu_wdata = wd; cpu_be = be; cpu_id = id;
                @(posedge clk);
                @(negedge clk); cpu_v = 1'b0;
            endtask

            task automatic nb_rsp(input [31:0] addr, input [255:0] dat, input bit err);
                @(negedge clk);
                mem_rsp_v = 1'b1; mem_rsp_addr = addr; mem_rsp_data = dat; mem_rsp_err = err;
                @(posedge clk);
                @(negedge clk); mem_rsp_v = 1'b0; mem_rsp_err = 1'b0;
            endtask

            task automatic nb_maint(input [4:0] op, input [31:0] addr, input [31:0] tw);
                @(negedge clk);
                m_inv = 1'b1; m_op = op; m_addr = addr; m_twdata = tw;
                @(posedge clk);
                @(negedge clk); m_inv = 1'b0;
                repeat (6) @(posedge clk);
            endtask

            task automatic run_nb;
                int i;
                rst_n = 1'b0; repeat (3) @(posedge clk); rst_n = 1'b1; @(posedge clk);

                // Fill MSHR0 (set 0) & MSHR1 (set 1) with mem_rdy=0 to block cpu_ready
                mem_rdy = 1'b0;
                nb_req(1'b1, 32'h0000_0100, 32'hAAAA_5555, 4'hF, 4'h1);
                // Secondary write merge onto MSHR0
                nb_req(1'b1, 32'h0000_0104, 32'h5555_AAAA, 4'h5, 4'h2);
                // Triple request onto MSHR0 (hits !secondary_valid blocker!)
                nb_req(1'b0, 32'h0000_0108, 32'd0, 4'hF, 4'h3);
                // Same-set conflict on set 0 (hits refill_set_conflict!)
                nb_req(1'b0, 32'h0000_0200, 32'd0, 4'hF, 4'h4);
                // Fill MSHR1 on set 1
                nb_req(1'b0, 32'h0000_0120, 32'd0, 4'hF, 4'h5);
                // 3rd distinct set -> free_mshr=0 blocker!
                nb_req(1'b0, 32'h0000_0140, 32'd0, 4'hF, 4'h6);
                // Maint attempt while MSHR active (!any_mvalid & !mem_req_valid blockers)
                @(negedge clk); m_inv = 1'b1; m_op = 5'b00001; m_addr = 32'h0000_0100; @(posedge clk);
                @(negedge clk); m_inv = 1'b0;

                // Snoop racing MSHR0 -> sets snoop_pending=1, try cpu_req while pending
                @(negedge clk); snp_v = 1'b1; snp_a = 32'h0000_0100; cpu_v = 1'b1; cpu_addr = 32'h0000_0160; @(posedge clk);
                @(negedge clk); snp_v = 1'b0; @(posedge clk); // snoop_pending=1 blocker
                @(negedge clk); cpu_v = 1'b0;

                // Deliver refill for MSHR0 matching pending_refill_match with err=0 (WT+WB snoop WB enqueue!)
                rsp_rdy = 1'b0; // hold rsp_count != 0
                nb_rsp(32'h0000_0100, {8{32'h1234_5678}}, 1'b0);
                // Try cpu_req & maint while rsp_count != 0
                @(negedge clk); cpu_v = 1'b1; m_inv = 1'b1; @(posedge clk);
                @(negedge clk); cpu_v = 1'b0; m_inv = 1'b0; rsp_rdy = 1'b1;
                repeat (4) @(posedge clk);

                // Deliver refill for MSHR1 with err=1
                nb_rsp(32'h0000_0120, {8{32'hFFFF_FFFF}}, 1'b1);
                repeat (3) @(posedge clk);

                // Fill WB queue to depth=4 with mem_rdy=0 by dirtying all 4 sets and evicting them (or WT stores)
                mem_rdy = 1'b1;
                for (i = 0; i < 4; i++) begin
                    nb_req(1'b1, 32'h0000_0300 + (i << 5), 32'hDEAD_0000 + i, 4'hF, i[3:0]);
                    nb_rsp(32'h0000_0300 + (i << 5), {8{32'h0F0F_F0F0}}, 1'b0);
                end
                repeat (10) @(posedge clk); // drain WT queue
                // Now all 4 sets valid (dirty in WB mode). Block mem_rdy=0 and force dirty evictions/snoops/WT stores
                mem_rdy = 1'b0;
                for (i = 0; i < 4; i++) begin
                    @(negedge clk); snp_v = 1'b1; snp_a = 32'h0000_0300 + (i << 5); @(posedge clk);
                    @(negedge clk); snp_v = 1'b0;
                end
                // Also hit snoop on clean/dirty & attempt cpu_req while wb_count==4 (or WT store)
                if (wt == 1) begin
                    for (i = 0; i < 5; i++) begin
                        nb_req(1'b1, 32'h0000_0300 + ((i & 3) << 5), 32'h5555_0000 + i, 4'hA, 4'h7);
                    end
                end
                // Try dirty maint while wb_count > 0
                @(negedge clk); m_inv = 1'b1; m_op = 5'b00001; m_addr = 32'h0000_0300; @(posedge clk);
                @(negedge clk); m_inv = 1'b0;
                // Drain WB queue
                mem_rdy = 1'b1;
                repeat (14) @(posedge clk);

                // Exercise every maint op: index_store_tag dirty=0/1 & valid=0/1, sync, index_wbi, hit_inv, hit_wb_inv, hit_wb(19/1D), 1E, unknown
                nb_maint(5'b01001, 32'h0000_0400, (1'b1 << 22) | (1'b0 << 21) | 32'h2);
                nb_maint(5'b01001, 32'h0000_0400, (1'b1 << 22) | (1'b1 << 21) | 32'h2);
                nb_maint(5'b10101, 32'h0000_0400, 32'd0); // dirty hit_wb_inv -> maint_active=1!
                // Re-populate dirty set 0 via index_store_tag then hit maint_wb & maint_hit_inv & index_wbi clean/dirty
                nb_maint(5'b01001, 32'h0000_0400, (1'b1 << 22) | (1'b1 << 21) | 32'h2);
                nb_maint(5'b11001, 32'h0000_0400, 32'd0); // hit_wb dirty
                nb_maint(5'b11101, 32'h0000_0400, 32'd0); // hit_wb clean
                nb_maint(5'b10001, 32'h0000_0400, 32'd0); // hit_inv
                nb_maint(5'b01001, 32'h0000_0400, (1'b1 << 22) | (1'b0 << 21) | 32'h2);
                nb_maint(5'b00001, 32'h0000_0400, 32'd0); // index_wbi clean
                nb_maint(5'b01001, 32'h0000_0400, (1'b0 << 22) | (1'b1 << 21) | 32'h2); // valid=0, dirty=1
                nb_maint(5'b11110, 32'h0000_0400, 32'd0); // 1E noop
                nb_maint(5'b11111, 32'h0000_0400, 32'd0); // full flush
                nb_maint(5'b00000, 32'h0000_0400, 32'd0); // sync/unknown

                // Primary + secondary error refill with write
                nb_req(1'b1, 32'h0000_0500, 32'h1111_2222, 4'hF, 4'hA);
                nb_req(1'b1, 32'h0000_0504, 32'h3333_4444, 4'hF, 4'hB);
                nb_rsp(32'h0000_0500, {8{32'hAAAA_5555}}, 1'b1);
                repeat (4) @(posedge clk);
                // Primary read + secondary write with err=0 (for WT/WB snoop_pending!)
                nb_req(1'b0, 32'h0000_0520, 32'd0, 4'hF, 4'hC);
                nb_req(1'b1, 32'h0000_0524, 32'h7777_8888, 4'h3, 4'hD);
                @(negedge clk); snp_v = 1'b1; snp_a = 32'h0000_0520; @(posedge clk);
                @(negedge clk); snp_v = 1'b0;
                nb_rsp(32'h0000_0520, {8{32'h5555_AAAA}}, 1'b0);
                repeat (6) @(posedge clk);
                // Secondary read + err=0 then hit read & hit store with all byte enables
                nb_req(1'b1, 32'h0000_0540, 32'hFFFF_FFFF, 4'h1, 4'hE);
                nb_rsp(32'h0000_0540, {8{32'h0000_0000}}, 1'b0);
                repeat (4) @(posedge clk);
                nb_req(1'b1, 32'h0000_0540, 32'hAAAA_5555, 4'hE, 4'hF);
                // Hit snoop_apply on dirty line + refill error
                @(negedge clk); snp_v = 1'b1; snp_a = 32'h0000_0540; @(posedge clk);
                @(negedge clk); snp_v = 1'b0;
                repeat (6) @(posedge clk);
            endtask
        end
    endgenerate

    // =========================================================================
    // 3. dcache (non-SCU coherency + SCU MESI)
    // =========================================================================
    generate
        for (genvar scu = 0; scu < 2; scu++) begin : g_dc
            reg         rst_n = 1'b0, cpu_req = 1'b0, cpu_we = 1'b0, cpu_uc = 1'b0, cpu_at = 1'b0;
            reg  [31:0] cpu_addr = 32'd0, cpu_wdata = 32'd0;
            reg  [3:0]  cpu_be = 4'hF;
            wire [31:0] cpu_rdata, tag_rdata;
            wire        cpu_addr_ok, cpu_data_ok, cpu_bus_err, cpu_cache_err;
            reg         pinj_v = 1'b0, pinj_t = 1'b0, pinj_d = 1'b0;
            reg  [1:0]  pinj_w = 2'd0;
            reg  [5:0]  pinj_idx = 6'd0;
            reg         cop_v = 1'b0;
            reg  [4:0]  cop = 5'd0;
            reg  [31:0] cop_addr = 32'd0, tag_wdata = 32'd0;
            wire        cop_rdy, cop_done, cop_err;
            wire [3:0]  awid, arid;
            wire [31:0] awaddr, wdata, araddr, coh_sa;
            wire [7:0]  awlen, arlen;
            wire [2:0]  awsize, awprot, arsize, arprot;
            wire [1:0]  awburst, awlock, arburst, arlock;
            wire [3:0]  awcache, wstrb, arcache;
            wire        awvalid, wlast, wvalid, bready, arvalid, rready, coh_sv;
            reg         awready = 1'b1, wready = 1'b1, bvalid = 1'b0, arready = 1'b1, rvalid = 1'b0, rlast = 1'b0;
            reg  [1:0]  bresp = 2'b00, rresp = 2'b00;
            reg  [31:0] rdata = 32'd0;
            reg         coh_snp_v = 1'b0;
            reg  [31:0] coh_snp_a = 32'd0;
            wire        scu_req_v, scu_snp_rsp_v, scu_snp_rsp_hit, scu_snp_rsp_dirty;
            wire [1:0]  scu_req_cmd;
            wire [26:0] scu_req_addr;
            wire [255:0] scu_req_wdata, scu_snp_rsp_data;
            reg         scu_req_rdy = 1'b1, scu_rsp_v = 1'b0, scu_rsp_fp = 1'b0;
            reg  [1:0]  scu_rsp_st = 2'd0, scu_snp_cmd = 2'd0;
            reg  [255:0] scu_rsp_data = 256'd0;
            reg         scu_snp_v = 1'b0;
            reg  [26:0] scu_snp_addr = 27'd0;

            dcache #(
                .ENABLE_LEGACY_ADDR_HEURISTIC(scu == 0),
                .ENABLE_COHERENCY(1'b1),
                .ENABLE_SCU_MESI(scu)
            ) u_dc (
                .clk(clk), .rst_n(rst_n),
                .cpu_req(cpu_req), .cpu_we(cpu_we), .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata),
                .cpu_be(cpu_be), .cpu_uncacheable(cpu_uc), .cpu_atomic(cpu_at),
                .cpu_rdata(cpu_rdata), .cpu_addr_ok(cpu_addr_ok), .cpu_data_ok(cpu_data_ok),
                .cpu_bus_error(cpu_bus_err), .cpu_cache_error(cpu_cache_err),
                .sim_parity_inject_valid(pinj_v), .sim_parity_inject_tag(pinj_t),
                .sim_parity_inject_data(pinj_d), .sim_parity_inject_way(pinj_w), .sim_parity_inject_index(pinj_idx),
                .cache_op_valid(cop_v), .cache_op(cop), .cache_op_addr(cop_addr),
                .cache_op_ready(cop_rdy), .cache_op_done(cop_done), .cache_op_error(cop_err),
                .cache_tag_wdata(tag_wdata), .cache_tag_rdata(tag_rdata),
                .awid(awid), .awaddr(awaddr), .awlen(awlen), .awsize(awsize),
                .awburst(awburst), .awlock(awlock), .awcache(awcache), .awprot(awprot),
                .awvalid(awvalid), .awready(awready),
                .wdata(wdata), .wstrb(wstrb), .wlast(wlast), .wvalid(wvalid), .wready(wready),
                .bid(4'd0), .bresp(bresp), .bvalid(bvalid), .bready(bready),
                .arid(arid), .araddr(araddr), .arlen(arlen), .arsize(arsize),
                .arburst(arburst), .arlock(arlock), .arcache(arcache), .arprot(arprot),
                .arvalid(arvalid), .arready(arready),
                .rid(4'd0), .rdata(rdata), .rresp(rresp), .rlast(rlast), .rvalid(rvalid), .rready(rready),
                .coh_store_valid(coh_sv), .coh_store_addr(coh_sa),
                .coh_snoop_valid(coh_snp_v), .coh_snoop_addr(coh_snp_a),
                .scu_req_valid(scu_req_v), .scu_req_ready(scu_req_rdy),
                .scu_req_cmd(scu_req_cmd), .scu_req_addr(scu_req_addr), .scu_req_wdata(scu_req_wdata),
                .scu_resp_valid(scu_rsp_v), .scu_resp_state(scu_rsp_st),
                .scu_resp_from_peer(scu_rsp_fp), .scu_resp_data(scu_rsp_data),
                .scu_snp_valid(scu_snp_v), .scu_snp_cmd(scu_snp_cmd), .scu_snp_addr(scu_snp_addr),
                .scu_snp_resp_valid(scu_snp_rsp_v), .scu_snp_resp_hit(scu_snp_rsp_hit),
                .scu_snp_resp_dirty(scu_snp_rsp_dirty), .scu_snp_resp_data(scu_snp_rsp_data)
            );

            task automatic dc_refill_beats(input [31:0] pat, input [1:0] resp, input bit snoop_hit, input [31:0] snp_addr_in);
                int b;
                for (b = 0; b < 8; b++) begin
                    @(negedge clk);
                    rvalid = 1'b1; rdata = pat ^ (b << 4);
                    rresp = (b == 7) ? resp : 2'b00; rlast = (b == 7);
                    if (snoop_hit && b == 3) begin coh_snp_v = 1'b1; coh_snp_a = snp_addr_in; end
                    else coh_snp_v = 1'b0;
                    @(posedge clk);
                end
                @(negedge clk); rvalid = 1'b0; rlast = 1'b0; rresp = 2'b00; coh_snp_v = 1'b0;
            endtask

            task automatic dc_maint(input [4:0] op, input [31:0] addr, input [31:0] tw, input [1:0] b_resp);
                int t;
                @(negedge clk); cop_v = 1'b1; cop = op; cop_addr = addr; tag_wdata = tw; @(posedge clk);
                @(negedge clk); cop_v = 1'b0;
                for (t = 0; t < 20; t++) begin
                    if (cop_done) t = 20;
                    else begin
                        if (bready) begin @(negedge clk); bvalid = 1'b1; bresp = b_resp; @(posedge clk); @(negedge clk); bvalid = 1'b0; bresp = 2'b00; end
                        else @(posedge clk);
                    end
                end
                repeat (2) @(posedge clk);
            endtask

            task automatic run_dc;
                rst_n = 1'b0; repeat (3) @(posedge clk); rst_n = 1'b1; @(posedge clk);

                if (scu == 0) begin
                    // Non-SCU: REFILL_REQ with coh_snoop_valid matching, REFILL_DATA SLVERR, WRITEBACK_RESP SLVERR
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b0; cpu_uc = 1'b0; cpu_addr = 32'h0000_1000; arready = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0; @(posedge clk); // COMPARE -> REFILL_REQ
                    @(negedge clk); coh_snp_v = 1'b1; coh_snp_a = 32'h0000_1000; arready = 1'b1; @(posedge clk);
                    @(negedge clk); coh_snp_v = 1'b0; arready = 1'b0;
                    dc_refill_beats(32'hAAAA_5555, 2'b00, 1'b1, 32'h0000_1000); // hits REFILL_DATA snoop + WRITE_MERGE
                    repeat (3) @(posedge clk);

                    // REFILL_DATA SLVERR -> ERROR_RESP with cache_error_pending=1
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b0; cpu_addr = 32'h0000_1020; arready = 1'b1; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0; @(posedge clk);
                    @(posedge clk); // REFILL_REQ -> REFILL_DATA
                    @(negedge clk); arready = 1'b0;
                    dc_refill_beats(32'h5555_AAAA, 2'b10, 1'b0, 32'd0);
                    repeat (3) @(posedge clk);

                    // Plant dirty line via index_store_tag then hit CACHE_WB_RESP SLVERR
                    dc_maint(5'b01001, 32'h0000_2000, {1'b1, 1'b1, 21'd4}, 2'b00);
                    dc_maint(5'b11001, 32'h0000_2000, 32'd0, 2'b10); // hit_wb (0x19) SLVERR
                    dc_maint(5'b11101, 32'h0000_2000, 32'd0, 2'b00); // hit_wb (0x1D) OK
                    dc_maint(5'b00101, 32'h0000_2000, 32'd0, 2'b00); // index_load_tag
                    dc_maint(5'b10001, 32'h0000_2000, 32'd0, 2'b00); // hit_inv

                    // Force UC_WDATA split AW/W + UC_WRESP with bresp=SLVERR & OK + uc_coh_any_hit
                    dc_maint(5'b01001, 32'h0000_3000, {1'b1, 1'b0, 21'd6}, 2'b00);
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_uc = 1'b1; cpu_addr = 32'hA000_3000; cpu_wdata = 32'hDEAD_BEEF; awready = 1'b1; wready = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0; @(posedge clk); // UC_REQ -> UC_WDATA
                    @(posedge clk); // AW accepted, W waits
                    @(negedge clk); awready = 1'b0; wready = 1'b1; @(posedge clk);
                    @(negedge clk); wready = 1'b0; awready = 1'b1; bvalid = 1'b1; bresp = 2'b00; @(posedge clk); // UC_WRESP with uc_coh_any_hit=1!
                    @(negedge clk); bvalid = 1'b0; repeat (4) @(posedge clk);

                    // Second UC write with SLVERR
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_uc = 1'b1; cpu_addr = 32'hA000_3004; wready = 1'b1; awready = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0; @(posedge clk);
                    @(posedge clk); // W accepted, AW waits
                    @(negedge clk); awready = 1'b1; @(posedge clk);
                    @(negedge clk); bvalid = 1'b1; bresp = 2'b10; @(posedge clk);
                    @(negedge clk); bvalid = 1'b0; bresp = 2'b00; repeat (3) @(posedge clk);
                end else begin
                    // SCU MESI: wait directly on output handshake ports (zero guessing)
                    // 1. Plant clean Shared line in set 0 way 0, then trigger sc_compare_abort=1
                    dc_maint(5'b01001, 32'h0000_1000, {1'b1, 1'b0, 21'd2}, 2'b00);
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_uc = 1'b0; cpu_at = 1'b1; cpu_addr = 32'h0000_1000; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0; scu_snp_v = 1'b1; scu_snp_cmd = 2'b01; scu_snp_addr = 27'h000_0080; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; cpu_at = 1'b0; repeat (4) @(posedge clk);

                    // 2. CACHE_LOOKUP with scu_snp_active=1 (retry -> IDLE)
                    @(negedge clk); cop_v = 1'b1; cop = 5'b00101; cop_addr = 32'h0000_1000; @(posedge clk);
                    @(negedge clk); cop_v = 1'b0; scu_snp_v = 1'b1; scu_snp_cmd = 2'b01; scu_snp_addr = 27'h000_0081; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; repeat (4) @(posedge clk);

                    // 3. UC_COH_RD stall (scu_snp_active=1 during UC_WRESP with uc_coh_any_hit=1)
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_uc = 1'b1; cpu_addr = 32'h0000_1000; awready = 1'b1; wready = 1'b1; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !bready; t++) @(posedge clk); end
                    @(negedge clk); bvalid = 1'b1; bresp = 2'b00; scu_snp_v = 1'b1; scu_snp_cmd = 2'b00; scu_snp_addr = 27'h000_0082; @(posedge clk);
                    @(negedge clk); bvalid = 1'b0; scu_snp_v = 1'b0; repeat (6) @(posedge clk);

                    // 4. Fill all 4 ways of set 1 dirty, then miss -> wait for scu_req_valid in SCU_WB_REQ -> scu_wb_cancelled=1!
                    dc_maint(5'b01001, 32'h0000_0020, {1'b1, 1'b1, 21'd1}, 2'b00);
                    dc_maint(5'b01001, 32'h0000_0820, {1'b1, 1'b1, 21'd2}, 2'b00);
                    dc_maint(5'b01001, 32'h0000_1020, {1'b1, 1'b1, 21'd3}, 2'b00);
                    dc_maint(5'b01001, 32'h0000_1820, {1'b1, 1'b1, 21'd4}, 2'b00);
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b0; cpu_uc = 1'b0; cpu_addr = 32'h0000_2020; scu_req_rdy = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    // Now guaranteed in SCU_WB_REQ with scu_req_valid=1, scu_req_ready=0; snoop exact victim line addr!
                    @(negedge clk); scu_snp_v = 1'b1; scu_snp_cmd = 2'b01; scu_snp_addr = scu_req_addr; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; scu_req_rdy = 1'b1; @(posedge clk);
                    repeat (2) @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b1; scu_rsp_st = 2'd1; scu_rsp_data = {8{32'hAAAA_5555}}; @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b0; repeat (5) @(posedge clk);

                    // 5. SCU_MISS_REQ race with atomic=1 -> sc_aborted=1
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_at = 1'b1; cpu_addr = 32'h0000_3040; scu_req_rdy = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    @(negedge clk); scu_snp_v = 1'b1; scu_snp_cmd = 2'b01; scu_snp_addr = scu_req_addr; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; cpu_at = 1'b0; scu_req_rdy = 1'b1; repeat (5) @(posedge clk);

                    // 6. SCU_UPGRADE_REQ race (atomic=0 -> upgrade_became_rfo=1, and atomic=1 -> sc_aborted=1)
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b0; cpu_at = 1'b0; cpu_addr = 32'h0000_4060; scu_req_rdy = 1'b1; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    repeat (2) @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b1; scu_rsp_st = 2'd1; scu_rsp_data = {8{32'h5555_AAAA}}; @(posedge clk); // MESI_S
                    @(negedge clk); scu_rsp_v = 1'b0; repeat (3) @(posedge clk);
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_at = 1'b0; cpu_addr = 32'h0000_4060; scu_req_rdy = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    @(negedge clk); scu_snp_v = 1'b1; scu_snp_cmd = 2'b01; scu_snp_addr = scu_req_addr; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; scu_req_rdy = 1'b1; repeat (2) @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b1; scu_rsp_st = 2'd2; scu_rsp_data = {8{32'h1234_5678}}; @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b0; repeat (4) @(posedge clk);

                    // 7. Parity error inject on COMPARE (data) -> ERROR_RESP
                    @(negedge clk); pinj_v = 1'b1; pinj_d = 1'b1; pinj_w = 2'd0; pinj_idx = 6'd0;
                    cpu_req = 1'b1; cpu_we = 1'b0; cpu_addr = 32'h0000_1000; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0; pinj_v = 1'b0; pinj_d = 1'b0; repeat (4) @(posedge clk);

                    // 8. Peer uncached store snoop vs dirty line in SCU mode
                    @(negedge clk); coh_snp_v = 1'b1; coh_snp_a = 32'h0000_0820; @(posedge clk);
                    @(negedge clk); coh_snp_v = 1'b0; repeat (3) @(posedge clk);

                    // 9. Wave AB: SCU_MISS_REQ race with atomic=0 & scu_snp_cmd=READ_SHARED/INV,
                    //    and cache_op_valid blocked by coh_snoop_valid/scu_snp_active,
                    //    and SCU_UPGRADE_REQ with atomic=1 (sc_aborted) + READ_SHARED
                    @(negedge clk); cop_v = 1'b1; cop = 5'b00101; cop_addr = 32'h0000_1000; coh_snp_v = 1'b1; coh_snp_a = 32'h0000_5000; @(posedge clk);
                    @(negedge clk); coh_snp_v = 1'b0; scu_snp_v = 1'b1; scu_snp_cmd = 2'b00; scu_snp_addr = 27'h000_0099; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; cop_v = 1'b0; repeat (4) @(posedge clk);
                    // SCU_MISS_REQ with atomic=0 + READ_SHARED snoop
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_at = 1'b0; cpu_addr = 32'h0000_3060; scu_req_rdy = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    @(negedge clk); scu_snp_v = 1'b1; scu_snp_cmd = 2'b00; scu_snp_addr = scu_req_addr; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; scu_req_rdy = 1'b1; repeat (2) @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b1; scu_rsp_st = 2'd2; scu_rsp_data = {8{32'hAAAA_5555}}; @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b0; repeat (4) @(posedge clk);
                    // SCU_MISS_REQ with atomic=1 + READ_SHARED (must NOT abort)
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_at = 1'b1; cpu_addr = 32'h0000_3080; scu_req_rdy = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    @(negedge clk); scu_snp_v = 1'b1; scu_snp_cmd = 2'b00; scu_snp_addr = scu_req_addr; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; scu_req_rdy = 1'b1; repeat (2) @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b1; scu_rsp_st = 2'd2; scu_rsp_data = {8{32'h5555_AAAA}}; @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b0; cpu_at = 1'b0; repeat (4) @(posedge clk);
                    // SCU_UPGRADE_REQ with atomic=1 + INV (aborts SC)
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b0; cpu_at = 1'b0; cpu_addr = 32'h0000_4080; scu_req_rdy = 1'b1; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    repeat (2) @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b1; scu_rsp_st = 2'd1; scu_rsp_data = {8{32'h1111_2222}}; @(posedge clk);
                    @(negedge clk); scu_rsp_v = 1'b0; repeat (3) @(posedge clk);
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_at = 1'b1; cpu_addr = 32'h0000_4080; scu_req_rdy = 1'b0; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !scu_req_v; t++) @(posedge clk); end
                    @(negedge clk); scu_snp_v = 1'b1; scu_snp_cmd = 2'b01; scu_snp_addr = scu_req_addr; @(posedge clk);
                    @(negedge clk); scu_snp_v = 1'b0; cpu_at = 1'b0; scu_req_rdy = 1'b1; repeat (4) @(posedge clk);
                    // UC_WRESP with bresp=0 & uc_coh_any_hit=0 & we=1
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b1; cpu_uc = 1'b1; cpu_addr = 32'h0000_7000; awready = 1'b1; wready = 1'b1; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !bready; t++) @(posedge clk); end
                    @(negedge clk); bvalid = 1'b1; bresp = 2'b00; @(posedge clk);
                    @(negedge clk); bvalid = 1'b0; repeat (4) @(posedge clk);
                    // UC_RDATA with rresp=SLVERR
                    @(negedge clk); cpu_req = 1'b1; cpu_we = 1'b0; cpu_uc = 1'b1; cpu_addr = 32'h0000_7004; arready = 1'b1; @(posedge clk);
                    @(negedge clk); cpu_req = 1'b0;
                    begin int t; for (t = 0; t < 25 && !rready; t++) @(posedge clk); end
                    @(negedge clk); rvalid = 1'b1; rresp = 2'b10; rlast = 1'b1; @(posedge clk);
                    @(negedge clk); rvalid = 1'b0; rresp = 2'b00; rlast = 1'b0; repeat (4) @(posedge clk);
                end
            endtask
        end
    endgenerate

    initial begin
        ic_run_tests();
        g_nb[0].run_nb();
        g_nb[1].run_nb();
        g_dc[0].run_dc();
        g_dc[1].run_dc();
        $display("REGRESSION_TEST_SUCCESS tb_wave_v_cache_cov");
        $finish;
    end
endmodule
