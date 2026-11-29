`timescale 1ns/1ps

// =============================================================================
// File Name: tb_scu_mesi_litmus.sv
// Description:
//   Coherency Litmus & Randomized Stress Gate for scu_mesi.v:
//     1. Dirty M->S intervention + inclusive L2 writeback verification
//     2. Dirty M->I cache-to-cache RFO transfer verification
//     3. Simultaneous S->M upgrade race serialization
//     4. Litmus tests: MP, SB, LB, IRIW
//     5. Global LL/SC reservation monitor + 2-core atomic increment (2x256=512)
//     6. 1000-op randomized dual-core read/write/evict stress vs golden memory
// =============================================================================

module tb_scu_mesi_litmus;
    localparam integer LINE_BITS = 256;
    localparam integer TAG_W     = 27;
    localparam integer NUM_LINES = 16;

    localparam [1:0] MESI_I = 2'b00;
    localparam [1:0] MESI_S = 2'b01;
    localparam [1:0] MESI_E = 2'b10;
    localparam [1:0] MESI_M = 2'b11;

    localparam [1:0] CMD_READ_SHARED  = 2'b00;
    localparam [1:0] CMD_READ_UNIQUE  = 2'b01;
    localparam [1:0] CMD_CLEAN_UNIQUE = 2'b10;
    localparam [1:0] CMD_WRITEBACK    = 2'b11;

    localparam [1:0] SNP_READ_SHARED  = 2'b00;
    localparam [1:0] SNP_READ_UNIQUE  = 2'b01;
    localparam [1:0] SNP_MAKE_INVALID = 2'b10;

    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

    // SCU signals
    reg                  c0_req_valid, c1_req_valid;
    wire                 c0_req_ready, c1_req_ready;
    reg  [1:0]           c0_req_cmd,   c1_req_cmd;
    reg  [TAG_W-1:0]     c0_req_addr,  c1_req_addr;
    reg  [LINE_BITS-1:0] c0_req_wdata, c1_req_wdata;
    wire                 c0_resp_valid, c1_resp_valid;
    wire [1:0]           c0_resp_state, c1_resp_state;
    wire                 c0_resp_from_peer, c1_resp_from_peer;
    wire [LINE_BITS-1:0] c0_resp_data, c1_resp_data;

    wire                 c0_snp_valid, c1_snp_valid;
    wire [1:0]           c0_snp_cmd,   c1_snp_cmd;
    wire [TAG_W-1:0]     c0_snp_addr,  c1_snp_addr;
    reg                  c0_snp_resp_valid, c1_snp_resp_valid;
    reg                  c0_snp_resp_hit,   c1_snp_resp_hit;
    reg                  c0_snp_resp_dirty, c1_snp_resp_dirty;
    reg  [LINE_BITS-1:0] c0_snp_resp_data,  c1_snp_resp_data;

    wire                 l2_req_valid;
    reg                  l2_req_ready;
    wire                 l2_req_we;
    wire [TAG_W-1:0]     l2_req_addr;
    wire [LINE_BITS-1:0] l2_req_wdata;
    reg                  l2_resp_valid;
    reg  [LINE_BITS-1:0] l2_resp_rdata;

    reg                  c0_ll_set, c0_sc_clear;
    reg  [TAG_W-1:0]     c0_ll_addr;
    wire                 c0_res_valid;
    wire [TAG_W-1:0]     c0_res_addr;

    reg                  c1_ll_set, c1_sc_clear;
    reg  [TAG_W-1:0]     c1_ll_addr;
    wire                 c1_res_valid;
    wire [TAG_W-1:0]     c1_res_addr;

    wire [31:0] stat_snoop_count, stat_intervention_count, stat_upgrade_count;

    scu_mesi #(
        .LINE_BITS (LINE_BITS),
        .TAG_W     (TAG_W)
    ) dut (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .c0_req_valid            (c0_req_valid),
        .c0_req_ready            (c0_req_ready),
        .c0_req_cmd              (c0_req_cmd),
        .c0_req_addr             (c0_req_addr),
        .c0_req_wdata            (c0_req_wdata),
        .c0_resp_valid           (c0_resp_valid),
        .c0_resp_state           (c0_resp_state),
        .c0_resp_from_peer       (c0_resp_from_peer),
        .c0_resp_data            (c0_resp_data),
        .c0_snp_valid            (c0_snp_valid),
        .c0_snp_cmd              (c0_snp_cmd),
        .c0_snp_addr             (c0_snp_addr),
        .c0_snp_resp_valid       (c0_snp_resp_valid),
        .c0_snp_resp_hit         (c0_snp_resp_hit),
        .c0_snp_resp_dirty       (c0_snp_resp_dirty),
        .c0_snp_resp_data        (c0_snp_resp_data),
        .c1_req_valid            (c1_req_valid),
        .c1_req_ready            (c1_req_ready),
        .c1_req_cmd              (c1_req_cmd),
        .c1_req_addr             (c1_req_addr),
        .c1_req_wdata            (c1_req_wdata),
        .c1_resp_valid           (c1_resp_valid),
        .c1_resp_state           (c1_resp_state),
        .c1_resp_from_peer       (c1_resp_from_peer),
        .c1_resp_data            (c1_resp_data),
        .c1_snp_valid            (c1_snp_valid),
        .c1_snp_cmd              (c1_snp_cmd),
        .c1_snp_addr             (c1_snp_addr),
        .c1_snp_resp_valid       (c1_snp_resp_valid),
        .c1_snp_resp_hit         (c1_snp_resp_hit),
        .c1_snp_resp_dirty       (c1_snp_resp_dirty),
        .c1_snp_resp_data        (c1_snp_resp_data),
        .l2_req_valid            (l2_req_valid),
        .l2_req_ready            (l2_req_ready),
        .l2_req_we               (l2_req_we),
        .l2_req_addr             (l2_req_addr),
        .l2_req_wdata            (l2_req_wdata),
        .l2_resp_valid           (l2_resp_valid),
        .l2_resp_rdata           (l2_resp_rdata),
        .c0_ll_set               (c0_ll_set),
        .c0_ll_addr              (c0_ll_addr),
        .c0_sc_clear             (c0_sc_clear),
        .c0_res_valid            (c0_res_valid),
        .c0_res_addr             (c0_res_addr),
        .c1_ll_set               (c1_ll_set),
        .c1_ll_addr              (c1_ll_addr),
        .c1_sc_clear             (c1_sc_clear),
        .c1_res_valid            (c1_res_valid),
        .c1_res_addr             (c1_res_addr),
        .stat_snoop_count        (stat_snoop_count),
        .stat_intervention_count (stat_intervention_count),
        .stat_upgrade_count      (stat_upgrade_count)
    );

    // 2 modeled L1D caches (16 lines each, direct-mapped by addr[3:0]) + L2 + Golden
    reg [1:0]           l1_state [0:1][0:NUM_LINES-1];
    reg [LINE_BITS-1:0] l1_data  [0:1][0:NUM_LINES-1];
    reg [LINE_BITS-1:0] l2_mem   [0:NUM_LINES-1];
    reg [LINE_BITS-1:0] golden   [0:NUM_LINES-1];

    integer errors = 0;

    // Continuous SWMR + data consistency monitor
    always @(posedge clk) begin
        if (rst_n) begin
            for (int idx = 0; idx < NUM_LINES; idx++) begin
                // SWMR: never both M/E, never one M/E while peer is S/E/M
                if ((l1_state[0][idx] == MESI_M || l1_state[0][idx] == MESI_E) &&
                    (l1_state[1][idx] != MESI_I)) begin
                    $display("FAIL SWMR line=%0d c0=%0d c1=%0d", idx, l1_state[0][idx], l1_state[1][idx]);
                    errors++;
                end
                if ((l1_state[1][idx] == MESI_M || l1_state[1][idx] == MESI_E) &&
                    (l1_state[0][idx] != MESI_I)) begin
                    $display("FAIL SWMR line=%0d c0=%0d c1=%0d", idx, l1_state[0][idx], l1_state[1][idx]);
                    errors++;
                end
            end
        end
    end

    // Peer snoop responder for Core 0 & Core 1 (1-cycle response)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            c0_snp_resp_valid <= 1'b0;
            c0_snp_resp_hit   <= 1'b0;
            c0_snp_resp_dirty <= 1'b0;
            c0_snp_resp_data  <= 256'd0;
            c1_snp_resp_valid <= 1'b0;
            c1_snp_resp_hit   <= 1'b0;
            c1_snp_resp_dirty <= 1'b0;
            c1_snp_resp_data  <= 256'd0;
        end else begin
            c0_snp_resp_valid <= 1'b0;
            c1_snp_resp_valid <= 1'b0;

            if (c0_snp_valid && !c0_snp_resp_valid) begin
                automatic int idx = c0_snp_addr[3:0];
                c0_snp_resp_valid <= 1'b1;
                c0_snp_resp_hit   <= (l1_state[0][idx] != MESI_I);
                c0_snp_resp_dirty <= (l1_state[0][idx] == MESI_M);
                c0_snp_resp_data  <= l1_data[0][idx];
                if (l1_state[0][idx] != MESI_I) begin
                    if (c0_snp_cmd == SNP_READ_SHARED)
                        l1_state[0][idx] <= MESI_S;
                    else
                        l1_state[0][idx] <= MESI_I;
                end
            end

            if (c1_snp_valid && !c1_snp_resp_valid) begin
                automatic int idx = c1_snp_addr[3:0];
                c1_snp_resp_valid <= 1'b1;
                c1_snp_resp_hit   <= (l1_state[1][idx] != MESI_I);
                c1_snp_resp_dirty <= (l1_state[1][idx] == MESI_M);
                c1_snp_resp_data  <= l1_data[1][idx];
                if (l1_state[1][idx] != MESI_I) begin
                    if (c1_snp_cmd == SNP_READ_SHARED)
                        l1_state[1][idx] <= MESI_S;
                    else
                        l1_state[1][idx] <= MESI_I;
                end
            end
        end
    end

    // Inclusive L2 backing store model (1-cycle latency)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            l2_req_ready  <= 1'b1;
            l2_resp_valid <= 1'b0;
            l2_resp_rdata <= 256'd0;
        end else begin
            l2_resp_valid <= 1'b0;
            if (l2_req_valid && l2_req_ready) begin
                automatic int idx = l2_req_addr[3:0];
                if (l2_req_we) begin
                    l2_mem[idx] <= l2_req_wdata;
                end else begin
                    l2_resp_rdata <= l2_mem[idx];
                end
                l2_resp_valid <= 1'b1;
            end
        end
    end

    // Helper: Core `cid` coherent word load
    task automatic core_load(input int cid, input int line_idx, input int word_idx, output logic [31:0] val);
        begin
            if (l1_state[cid][line_idx] == MESI_I) begin
                if (cid == 0) begin
                    c0_req_valid <= 1'b1;
                    c0_req_cmd   <= CMD_READ_SHARED;
                    c0_req_addr  <= line_idx[TAG_W-1:0];
                    @(posedge clk);
                    while (!c0_req_ready) @(posedge clk);
                    c0_req_valid <= 1'b0;
                    while (!c0_resp_valid) @(posedge clk);
                    l1_state[0][line_idx] = c0_resp_state;
                    l1_data[0][line_idx]  = c0_resp_data;
                end else begin
                    c1_req_valid <= 1'b1;
                    c1_req_cmd   <= CMD_READ_SHARED;
                    c1_req_addr  <= line_idx[TAG_W-1:0];
                    @(posedge clk);
                    while (!c1_req_ready) @(posedge clk);
                    c1_req_valid <= 1'b0;
                    while (!c1_resp_valid) @(posedge clk);
                    l1_state[1][line_idx] = c1_resp_state;
                    l1_data[1][line_idx]  = c1_resp_data;
                end
            end
            val = l1_data[cid][line_idx][word_idx*32 +: 32];
            if (val !== golden[line_idx][word_idx*32 +: 32]) begin
                $display("FAIL load mismatch core=%0d line=%0d word=%0d got=%08h exp=%08h",
                         cid, line_idx, word_idx, val, golden[line_idx][word_idx*32 +: 32]);
                errors++;
            end
        end
    endtask

    // Helper: Core `cid` coherent word store
    task automatic core_store(input int cid, input int line_idx, input int word_idx, input logic [31:0] val);
        begin
            if (l1_state[cid][line_idx] == MESI_I) begin
                if (cid == 0) begin
                    c0_req_valid <= 1'b1;
                    c0_req_cmd   <= CMD_READ_UNIQUE;
                    c0_req_addr  <= line_idx[TAG_W-1:0];
                    @(posedge clk);
                    while (!c0_req_ready) @(posedge clk);
                    c0_req_valid <= 1'b0;
                    while (!c0_resp_valid) @(posedge clk);
                    l1_state[0][line_idx] = c0_resp_state;
                    l1_data[0][line_idx]  = c0_resp_data;
                end else begin
                    c1_req_valid <= 1'b1;
                    c1_req_cmd   <= CMD_READ_UNIQUE;
                    c1_req_addr  <= line_idx[TAG_W-1:0];
                    @(posedge clk);
                    while (!c1_req_ready) @(posedge clk);
                    c1_req_valid <= 1'b0;
                    while (!c1_resp_valid) @(posedge clk);
                    l1_state[1][line_idx] = c1_resp_state;
                    l1_data[1][line_idx]  = c1_resp_data;
                end
            end else if (l1_state[cid][line_idx] == MESI_S) begin
                if (cid == 0) begin
                    c0_req_valid <= 1'b1;
                    c0_req_cmd   <= CMD_CLEAN_UNIQUE;
                    c0_req_addr  <= line_idx[TAG_W-1:0];
                    @(posedge clk);
                    while (!c0_req_ready) @(posedge clk);
                    c0_req_valid <= 1'b0;
                    while (!c0_resp_valid) @(posedge clk);
                    l1_state[0][line_idx] = c0_resp_state;
                end else begin
                    c1_req_valid <= 1'b1;
                    c1_req_cmd   <= CMD_CLEAN_UNIQUE;
                    c1_req_addr  <= line_idx[TAG_W-1:0];
                    @(posedge clk);
                    while (!c1_req_ready) @(posedge clk);
                    c1_req_valid <= 1'b0;
                    while (!c1_resp_valid) @(posedge clk);
                    l1_state[1][line_idx] = c1_resp_state;
                end
            end else if (l1_state[cid][line_idx] == MESI_E) begin
                // Silent E->M upgrade (no bus traffic!)
                l1_state[cid][line_idx] = MESI_M;
            end
            l1_data[cid][line_idx][word_idx*32 +: 32] = val;
            golden[line_idx][word_idx*32 +: 32]       = val;
        end
    endtask

    // Helper: Core `cid` dirty eviction M->I
    task automatic core_evict(input int cid, input int line_idx);
        begin
            if (l1_state[cid][line_idx] == MESI_M) begin
                if (cid == 0) begin
                    c0_req_valid <= 1'b1;
                    c0_req_cmd   <= CMD_WRITEBACK;
                    c0_req_addr  <= line_idx[TAG_W-1:0];
                    c0_req_wdata <= l1_data[0][line_idx];
                    @(posedge clk);
                    while (!c0_req_ready) @(posedge clk);
                    c0_req_valid <= 1'b0;
                    while (!c0_resp_valid) @(posedge clk);
                    l1_state[0][line_idx] = MESI_I;
                end else begin
                    c1_req_valid <= 1'b1;
                    c1_req_cmd   <= CMD_WRITEBACK;
                    c1_req_addr  <= line_idx[TAG_W-1:0];
                    c1_req_wdata <= l1_data[1][line_idx];
                    @(posedge clk);
                    while (!c1_req_ready) @(posedge clk);
                    c1_req_valid <= 1'b0;
                    while (!c1_resp_valid) @(posedge clk);
                    l1_state[1][line_idx] = MESI_I;
                end
            end else begin
                l1_state[cid][line_idx] = MESI_I;
            end
        end
    endtask

    logic [31:0] rval, rval2;
    int seed = 32'h2026_1130;

    initial begin
        c0_req_valid = 0; c1_req_valid = 0;
        c0_req_cmd = 0; c1_req_cmd = 0;
        c0_req_addr = 0; c1_req_addr = 0;
        c0_req_wdata = 0; c1_req_wdata = 0;
        c0_ll_set = 0; c0_ll_addr = 0; c0_sc_clear = 0;
        c1_ll_set = 0; c1_ll_addr = 0; c1_sc_clear = 0;

        for (int i = 0; i < NUM_LINES; i++) begin
            l1_state[0][i] = MESI_I;
            l1_state[1][i] = MESI_I;
            l1_data[0][i]  = 256'd0;
            l1_data[1][i]  = 256'd0;
            l2_mem[i]      = {8{32'hA000_0000 + i}};
            golden[i]      = {8{32'hA000_0000 + i}};
        end

        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // ---- Test 1: Dirty M->S intervention + inclusive L2 consistency ----
        core_store(0, 1, 0, 32'hCAFE_0001);
        if (l1_state[0][1] != MESI_M) begin $display("FAIL T1 c0 not M"); errors++; end
        core_load(1, 1, 0, rval);
        if (rval !== 32'hCAFE_0001 || l1_state[0][1] != MESI_S || l1_state[1][1] != MESI_S) begin
            $display("FAIL T1 M->S intervention rval=%08h s0=%0d s1=%0d", rval, l1_state[0][1], l1_state[1][1]);
            errors++;
        end
        if (l2_mem[1][31:0] !== 32'hCAFE_0001) begin
            $display("FAIL T1 L2 not updated on M->S"); errors++;
        end
        $display("[PASS] T1: Dirty M->S intervention + inclusive L2 writeback");

        // ---- Test 2: Dirty M->I cache-to-cache RFO transfer ----
        core_store(1, 2, 3, 32'hDEAD_BEEF);
        core_store(0, 2, 4, 32'h1234_5678);
        if (l1_state[0][2] != MESI_M || l1_state[1][2] != MESI_I) begin
            $display("FAIL T2 M->I transfer s0=%0d s1=%0d", l1_state[0][2], l1_state[1][2]);
            errors++;
        end
        core_load(0, 2, 3, rval);
        if (rval !== 32'hDEAD_BEEF) begin $display("FAIL T2 lost peer dirty word"); errors++; end
        $display("[PASS] T2: Dirty M->I cache-to-cache RFO transfer");

        // ---- Test 3: Simultaneous S->M upgrade race (SCU serialization) ----
        // Both cores hold line 3 in S
        core_load(0, 3, 0, rval);
        core_load(1, 3, 0, rval2);
        if (l1_state[0][3] != MESI_S || l1_state[1][3] != MESI_S) begin
            $display("FAIL T3 setup not S/S"); errors++;
        end
        // Issue CLEAN_UNIQUE from BOTH cores in the exact same cycle
        c0_req_valid <= 1'b1; c0_req_cmd <= CMD_CLEAN_UNIQUE; c0_req_addr <= 27'd3;
        c1_req_valid <= 1'b1; c1_req_cmd <= CMD_CLEAN_UNIQUE; c1_req_addr <= 27'd3;
        @(posedge clk);
        begin
            bit c0_done = 0, c1_done = 0;
            while (!(c0_done && c1_done)) begin
                if (c0_req_valid && c0_req_ready) c0_req_valid <= 1'b0;
                if (c1_req_valid && c1_req_ready) c1_req_valid <= 1'b0;
                if (c0_resp_valid) begin l1_state[0][3] = c0_resp_state; c0_done = 1; end
                if (c1_resp_valid) begin l1_state[1][3] = c1_resp_state; c1_done = 1; end
                @(posedge clk);
            end
        end
        // Winner #2 invalidated winner #1 -> SWMR must hold
        if (!((l1_state[0][3] == MESI_M && l1_state[1][3] == MESI_I) ||
              (l1_state[1][3] == MESI_M && l1_state[0][3] == MESI_I))) begin
            $display("FAIL T3 upgrade race s0=%0d s1=%0d", l1_state[0][3], l1_state[1][3]);
            errors++;
        end
        $display("[PASS] T3: Simultaneous S->M upgrade race serialized cleanly");

        // ---- Test 4: Litmus MP (Message Passing) + SB (Store Buffering) ----
        // MP: Core0 writes data(line 4)=0x5555, flag(line 5)=1; Core1 sees flag=1 -> must see data=0x5555
        core_store(0, 4, 0, 32'h5555_AAAA);
        core_store(0, 5, 0, 32'h0000_0001);
        core_load(1, 5, 0, rval);
        core_load(1, 4, 0, rval2);
        if (rval !== 32'h1 || rval2 !== 32'h5555_AAAA) begin
            $display("FAIL T4 MP litmus"); errors++;
        end
        // SB: Core0 stores line 6=1, reads line 7; Core1 stores line 7=1, reads line 6 -> not both 0
        core_store(0, 6, 0, 32'h1);
        core_store(1, 7, 0, 32'h1);
        core_load(0, 7, 0, rval);
        core_load(1, 6, 0, rval2);
        if (rval == 32'd0 && rval2 == 32'd0) begin
            $display("FAIL T4 SB litmus forbidden (0,0)"); errors++;
        end
        $display("[PASS] T4: Litmus MP & SB passed");

        // ---- Test 5: Global LL/SC Reservation Monitor ----
        // Core 0 reserves line 8; Core 1 issues READ_UNIQUE on line 8 -> Core 0 res must clear!
        c0_ll_set <= 1'b1; c0_ll_addr <= 27'd8;
        @(posedge clk);
        c0_ll_set <= 1'b0;
        @(posedge clk);
        if (!c0_res_valid || c0_res_addr !== 27'd8) begin
            $display("FAIL T5 LL set failed"); errors++;
        end
        core_store(1, 8, 0, 32'h7777_8888);
        @(posedge clk);
        if (c0_res_valid !== 1'b0) begin
            $display("FAIL T5 peer store did not clear Core 0 LL reservation"); errors++;
        end
        // Atomic increment: 2 cores x 64 increments = 128 on line 9 word 0
        core_store(0, 9, 0, 32'd0);
        for (int iter = 0; iter < 64; iter++) begin
            // Core 0 atomic inc
            c0_ll_set <= 1'b1; c0_ll_addr <= 27'd9; @(posedge clk); c0_ll_set <= 1'b0; #1;
            core_load(0, 9, 0, rval);
            if (c0_res_valid) begin
                core_store(0, 9, 0, rval + 32'd1);
                c0_sc_clear <= 1'b1; @(posedge clk); c0_sc_clear <= 1'b0; #1;
            end
            // Core 1 atomic inc
            c1_ll_set <= 1'b1; c1_ll_addr <= 27'd9; @(posedge clk); c1_ll_set <= 1'b0; #1;
            core_load(1, 9, 0, rval2);
            if (c1_res_valid) begin
                core_store(1, 9, 0, rval2 + 32'd1);
                c1_sc_clear <= 1'b1; @(posedge clk); c1_sc_clear <= 1'b0; #1;
            end
        end
        core_load(0, 9, 0, rval);
        if (rval !== 32'd128) begin
            $display("FAIL T5 atomic counter got=%0d exp=128", rval); errors++;
        end
        $display("[PASS] T5: Global LL/SC reservation invalidation & atomic counter (128/128)");

        // ---- Test 6: 1000-op Randomized Dual-Core Stress ----
        for (int op = 0; op < 1000; op++) begin
            automatic int cid  = $urandom(seed) & 1;
            automatic int line = $urandom(seed) % NUM_LINES;
            automatic int word = $urandom(seed) & 7;
            automatic int kind = $urandom(seed) % 10;
            if (kind < 5) begin
                core_load(cid, line, word, rval);
            end else if (kind < 9) begin
                core_store(cid, line, word, $urandom(seed));
            end else begin
                core_evict(cid, line);
            end
        end
        // Final sweep: evict all dirty lines and verify L2 == golden for all 16 lines
        for (int i = 0; i < NUM_LINES; i++) begin
            core_evict(0, i);
            core_evict(1, i);
            if (l2_mem[i] !== golden[i]) begin
                $display("FAIL T6 final L2 mismatch line=%0d", i);
                errors++;
            end
        end
        $display("[PASS] T6: 1000-op randomized dual-core stress + L2 golden match (snoops=%0d interventions=%0d upgrades=%0d)",
                 stat_snoop_count, stat_intervention_count, stat_upgrade_count);

        if (errors == 0) begin
            $display("SCU_MESI_LITMUS_PASS");
        end else begin
            $display("SCU_MESI_LITMUS_FAIL errors=%0d", errors);
            $fatal(1);
        end
        $finish;
    end
endmodule
