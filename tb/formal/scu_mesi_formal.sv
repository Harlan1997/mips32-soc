// =============================================================================
// File Name: scu_mesi_formal.sv
// Description:
//   VC Formal FPV harness for scu_mesi.v (abstract 8-bit line, 1-bit address).
//   Formally proves:
//     1. SWMR (Single-Writer Multiple-Reader) across Core 0 & Core 1
//     2. Data Value Consistency (S/E copies match L2; readable copies match golden)
//     3. Mutual exclusion of grants & zero spurious responses
//     4. Global LL/SC reservation invalidation on peer exclusive request
// =============================================================================

module scu_mesi_formal (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       c0_try_load,
    input  wire       c0_try_store,
    input  wire       c0_try_evict,
    input  wire [1:0] c0_wdata,
    input  wire       c1_try_load,
    input  wire       c1_try_store,
    input  wire       c1_try_evict,
    input  wire [1:0] c1_wdata,
    input  wire       c0_ll_pulse,
    input  wire       c1_ll_pulse
);
    localparam integer LINE_BITS = 2;
    localparam integer TAG_W     = 2;

    localparam [1:0] MESI_I = 2'b00;
    localparam [1:0] MESI_S = 2'b01;
    localparam [1:0] MESI_E = 2'b10;
    localparam [1:0] MESI_M = 2'b11;

    localparam [1:0] CMD_READ_SHARED  = 2'b00;
    localparam [1:0] CMD_READ_UNIQUE  = 2'b01;
    localparam [1:0] CMD_CLEAN_UNIQUE = 2'b10;
    localparam [1:0] CMD_WRITEBACK    = 2'b11;

    localparam [1:0] SNP_READ_SHARED  = 2'b00;

    // Abstract 1-line state for Core 0, Core 1, L2, and architectural golden
    reg [1:0] c0_state, c1_state;
    reg [LINE_BITS-1:0] c0_data,  c1_data;
    reg [LINE_BITS-1:0] l2_data,  golden_data;

    reg       c0_pending, c1_pending;
    reg [1:0] c0_pend_cmd, c1_pend_cmd;
    reg [LINE_BITS-1:0] c0_pend_wdata, c1_pend_wdata;
    reg       c0_req_sent, c1_req_sent;

    wire       c0_req_valid = c0_pending && !c0_req_sent;
    wire       c1_req_valid = c1_pending && !c1_req_sent;
    wire       c0_req_ready, c1_req_ready;
    wire       c0_resp_valid, c1_resp_valid;
    wire [1:0] c0_resp_state, c1_resp_state;
    wire       c0_resp_from_peer, c1_resp_from_peer;
    wire [LINE_BITS-1:0] c0_resp_data, c1_resp_data;

    wire       c0_snp_valid, c1_snp_valid;
    wire [1:0] c0_snp_cmd,   c1_snp_cmd;
    wire [1:0] c0_snp_addr,  c1_snp_addr;
    reg        c0_snp_resp_valid, c1_snp_resp_valid;
    reg        c0_snp_resp_hit,   c1_snp_resp_hit;
    reg        c0_snp_resp_dirty, c1_snp_resp_dirty;
    reg  [LINE_BITS-1:0] c0_snp_resp_data,  c1_snp_resp_data;

    wire       l2_req_valid, l2_req_we;
    wire [1:0] l2_req_addr;
    wire [LINE_BITS-1:0] l2_req_wdata;
    reg        l2_resp_valid;
    reg  [LINE_BITS-1:0] l2_resp_rdata;

    wire       c0_res_valid, c1_res_valid;
    wire [1:0] c0_res_addr,  c1_res_addr;

    scu_mesi #(
        .LINE_BITS (LINE_BITS),
        .TAG_W     (TAG_W)
    ) u_dut (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .c0_req_valid            (c0_req_valid),
        .c0_req_ready            (c0_req_ready),
        .c0_req_cmd              (c0_pend_cmd),
        .c0_req_addr             (2'b01),
        .c0_req_wdata            (c0_data),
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
        .c1_req_cmd              (c1_pend_cmd),
        .c1_req_addr             (2'b01),
        .c1_req_wdata            (c1_data),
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
        .l2_req_ready            (1'b1),
        .l2_req_we               (l2_req_we),
        .l2_req_addr             (l2_req_addr),
        .l2_req_wdata            (l2_req_wdata),
        .l2_resp_valid           (l2_resp_valid),
        .l2_resp_rdata           (l2_resp_rdata),
        .c0_ll_set               (c0_ll_pulse),
        .c0_ll_addr              (2'b01),
        .c0_sc_clear             (1'b0),
        .c0_res_valid            (c0_res_valid),
        .c0_res_addr             (c0_res_addr),
        .c1_ll_set               (c1_ll_pulse),
        .c1_ll_addr              (2'b01),
        .c1_sc_clear             (1'b0),
        .c1_res_valid            (c1_res_valid),
        .c1_res_addr             (c1_res_addr),
        .stat_snoop_count        (),
        .stat_intervention_count (),
        .stat_upgrade_count      ()
    );

    // Abstract L1D & L2 environment
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            c0_state          <= MESI_I;
            c1_state          <= MESI_I;
            c0_data           <= 2'b00;
            c1_data           <= 2'b00;
            l2_data           <= 2'b10;
            golden_data       <= 2'b10;
            c0_pending        <= 1'b0;
            c1_pending        <= 1'b0;
            c0_pend_cmd       <= CMD_READ_SHARED;
            c1_pend_cmd       <= CMD_READ_SHARED;
            c0_pend_wdata     <= 2'b00;
            c1_pend_wdata     <= 2'b00;
            c0_req_sent       <= 1'b0;
            c1_req_sent       <= 1'b0;
            c0_snp_resp_valid <= 1'b0;
            c0_snp_resp_hit   <= 1'b0;
            c0_snp_resp_dirty <= 1'b0;
            c0_snp_resp_data  <= 2'b00;
            c1_snp_resp_valid <= 1'b0;
            c1_snp_resp_hit   <= 1'b0;
            c1_snp_resp_dirty <= 1'b0;
            c1_snp_resp_data  <= 2'b00;
            l2_resp_valid     <= 1'b0;
            l2_resp_rdata     <= 2'b10;
        end else begin
            c0_snp_resp_valid <= 1'b0;
            c1_snp_resp_valid <= 1'b0;
            l2_resp_valid     <= 1'b0;

            // L2 1-cycle response
            if (l2_req_valid) begin
                if (l2_req_we) begin
                    l2_data <= l2_req_wdata;
                end else begin
                    l2_resp_rdata <= l2_data;
                end
                l2_resp_valid <= 1'b1;
            end

            // Track request acceptance
            if (c0_req_valid && c0_req_ready) c0_req_sent <= 1'b1;
            if (c1_req_valid && c1_req_ready) c1_req_sent <= 1'b1;

            // Peer snoop handling (Core 0 snooped by Core 1)
            if (c0_snp_valid && !c0_snp_resp_valid) begin
                c0_snp_resp_valid <= 1'b1;
                c0_snp_resp_hit   <= (c0_state != MESI_I);
                c0_snp_resp_dirty <= (c0_state == MESI_M);
                c0_snp_resp_data  <= c0_data;
                if (c0_state != MESI_I) begin
                    c0_state <= (c0_snp_cmd == SNP_READ_SHARED) ? MESI_S : MESI_I;
                end
                // If Core 0 had an unsent CLEAN_UNIQUE or WRITEBACK and just got invalidated,
                // upgrade unsent CLEAN_UNIQUE -> READ_UNIQUE or cancel unsent WRITEBACK.
                if (c0_pending && !c0_req_sent && (c0_snp_cmd != SNP_READ_SHARED)) begin
                    if (c0_pend_cmd == CMD_CLEAN_UNIQUE)
                        c0_pend_cmd <= CMD_READ_UNIQUE;
                    else if (c0_pend_cmd == CMD_WRITEBACK)
                        c0_pending <= 1'b0;
                end
            end

            // Peer snoop handling (Core 1 snooped by Core 0)
            if (c1_snp_valid && !c1_snp_resp_valid) begin
                c1_snp_resp_valid <= 1'b1;
                c1_snp_resp_hit   <= (c1_state != MESI_I);
                c1_snp_resp_dirty <= (c1_state == MESI_M);
                c1_snp_resp_data  <= c1_data;
                if (c1_state != MESI_I) begin
                    c1_state <= (c1_snp_cmd == SNP_READ_SHARED) ? MESI_S : MESI_I;
                end
                if (c1_pending && !c1_req_sent && (c1_snp_cmd != SNP_READ_SHARED)) begin
                    if (c1_pend_cmd == CMD_CLEAN_UNIQUE)
                        c1_pend_cmd <= CMD_READ_UNIQUE;
                    else if (c1_pend_cmd == CMD_WRITEBACK)
                        c1_pending <= 1'b0;
                end
            end

            // Core 0 response completion
            if (c0_resp_valid) begin
                c0_pending  <= 1'b0;
                c0_req_sent <= 1'b0;
                c0_state    <= c0_resp_state;
                if (c0_pend_cmd == CMD_READ_SHARED) begin
                    c0_data <= c0_resp_data;
                end else if (c0_pend_cmd == CMD_READ_UNIQUE || c0_pend_cmd == CMD_CLEAN_UNIQUE) begin
                    c0_data     <= c0_pend_wdata;
                    golden_data <= c0_pend_wdata;
                end
            end else if (!c0_pending && !c0_snp_valid) begin
                if (c0_try_load && c0_state == MESI_I) begin
                    c0_pending  <= 1'b1;
                    c0_pend_cmd <= CMD_READ_SHARED;
                end else if (c0_try_store) begin
                    if (c0_state == MESI_M || c0_state == MESI_E) begin
                        c0_state    <= MESI_M;
                        c0_data     <= c0_wdata;
                        golden_data <= c0_wdata;
                    end else begin
                        c0_pending    <= 1'b1;
                        c0_pend_cmd   <= (c0_state == MESI_S) ? CMD_CLEAN_UNIQUE : CMD_READ_UNIQUE;
                        c0_pend_wdata <= c0_wdata;
                    end
                end else if (c0_try_evict && c0_state == MESI_M) begin
                    c0_pending  <= 1'b1;
                    c0_pend_cmd <= CMD_WRITEBACK;
                end
            end

            // Core 1 response completion
            if (c1_resp_valid) begin
                c1_pending  <= 1'b0;
                c1_req_sent <= 1'b0;
                c1_state    <= c1_resp_state;
                if (c1_pend_cmd == CMD_READ_SHARED) begin
                    c1_data <= c1_resp_data;
                end else if (c1_pend_cmd == CMD_READ_UNIQUE || c1_pend_cmd == CMD_CLEAN_UNIQUE) begin
                    c1_data     <= c1_pend_wdata;
                    golden_data <= c1_pend_wdata;
                end
            end else if (!c1_pending && !c1_snp_valid) begin
                if (c1_try_load && c1_state == MESI_I) begin
                    c1_pending  <= 1'b1;
                    c1_pend_cmd <= CMD_READ_SHARED;
                end else if (c1_try_store) begin
                    if (c1_state == MESI_M || c1_state == MESI_E) begin
                        c1_state    <= MESI_M;
                        c1_data     <= c1_wdata;
                        golden_data <= c1_wdata;
                    end else begin
                        c1_pending    <= 1'b1;
                        c1_pend_cmd   <= (c1_state == MESI_S) ? CMD_CLEAN_UNIQUE : CMD_READ_UNIQUE;
                        c1_pend_wdata <= c1_wdata;
                    end
                end else if (c1_try_evict && c1_state == MESI_M) begin
                    c1_pending  <= 1'b1;
                    c1_pend_cmd <= CMD_WRITEBACK;
                end
            end
        end
    end

`ifdef FORMAL
    // 0. Inductive helper invariants (proved as real assertions, NOT assumptions)
    assert_h_grant_excl_c0: assert property (@(posedge clk) disable iff (!rst_n)
        ((u_dut.state == 3'd4 || u_dut.state == 3'd5 || u_dut.state == 3'd6) &&
         (u_dut.active_core == 1'b0) &&
         (u_dut.grant_state == MESI_M || u_dut.grant_state == MESI_E))
        |-> (c1_state == MESI_I));

    assert_h_grant_excl_c1: assert property (@(posedge clk) disable iff (!rst_n)
        ((u_dut.state == 3'd4 || u_dut.state == 3'd5 || u_dut.state == 3'd6) &&
         (u_dut.active_core == 1'b1) &&
         (u_dut.grant_state == MESI_M || u_dut.grant_state == MESI_E))
        |-> (c0_state == MESI_I));

    assert_h_resp_excl_c0: assert property (@(posedge clk) disable iff (!rst_n)
        (c0_resp_valid && (c0_resp_state == MESI_M || c0_resp_state == MESI_E)) |-> (c1_state == MESI_I));

    assert_h_resp_excl_c1: assert property (@(posedge clk) disable iff (!rst_n)
        (c1_resp_valid && (c1_resp_state == MESI_M || c1_resp_state == MESI_E)) |-> (c0_state == MESI_I));

    assert_h_res0_addr: assert property (@(posedge clk) disable iff (!rst_n)
        c0_res_valid |-> (c0_res_addr == 2'b01));

    assert_h_res1_addr: assert property (@(posedge clk) disable iff (!rst_n)
        c1_res_valid |-> (c1_res_addr == 2'b01));

    // 1. SWMR (Single-Writer Multiple-Reader) invariant
    property p_swmr_c0;
        @(posedge clk) disable iff (!rst_n)
        (c0_state == MESI_M || c0_state == MESI_E) |-> (c1_state == MESI_I);
    endproperty
    assert_swmr_c0: assert property (p_swmr_c0);

    property p_swmr_c1;
        @(posedge clk) disable iff (!rst_n)
        (c1_state == MESI_M || c1_state == MESI_E) |-> (c0_state == MESI_I);
    endproperty
    assert_swmr_c1: assert property (p_swmr_c1);

    // 2. Data value consistency invariants
    property p_c0_data_consistent;
        @(posedge clk) disable iff (!rst_n)
        (c0_state != MESI_I) |-> (c0_data == golden_data);
    endproperty
    assert_c0_data_consistent: assert property (p_c0_data_consistent);

    property p_c1_data_consistent;
        @(posedge clk) disable iff (!rst_n)
        (c1_state != MESI_I) |-> (c1_data == golden_data);
    endproperty
    assert_c1_data_consistent: assert property (p_c1_data_consistent);

    property p_l2_clean_consistent;
        @(posedge clk) disable iff (!rst_n)
        (u_dut.state == 3'd0 && !c0_resp_valid && !c1_resp_valid && c0_state != MESI_M && c1_state != MESI_M) |-> (l2_data == golden_data);
    endproperty
    assert_l2_clean_consistent: assert property (p_l2_clean_consistent);

    // 3. No simultaneous grants or responses
    assert_no_dual_ready: assert property (@(posedge clk) disable iff (!rst_n) !(c0_req_ready && c1_req_ready));
    assert_no_dual_resp:  assert property (@(posedge clk) disable iff (!rst_n) !(c0_resp_valid && c1_resp_valid));

    // 4. Global LL/SC reservation invalidation on peer exclusive request
    property p_llsc_c0_inv_by_c1;
        @(posedge clk) disable iff (!rst_n)
        (c1_req_valid && c1_req_ready && (c1_pend_cmd == CMD_READ_UNIQUE || c1_pend_cmd == CMD_CLEAN_UNIQUE) && c0_res_valid)
        |=> !c0_res_valid;
    endproperty
    assert_llsc_c0_inv: assert property (p_llsc_c0_inv_by_c1);

    property p_llsc_c1_inv_by_c0;
        @(posedge clk) disable iff (!rst_n)
        (c0_req_valid && c0_req_ready && (c0_pend_cmd == CMD_READ_UNIQUE || c0_pend_cmd == CMD_CLEAN_UNIQUE) && c1_res_valid)
        |=> !c1_res_valid;
    endproperty
    assert_llsc_c1_inv: assert property (p_llsc_c1_inv_by_c0);

    // 5. Coverage: hit M->S intervention, M->I transfer, and S->M upgrade
    cover_m_to_s: cover property (@(posedge clk) disable iff (!rst_n) (c0_state == MESI_M) ##[1:8] (c0_state == MESI_S && c1_state == MESI_S));
    cover_m_to_i: cover property (@(posedge clk) disable iff (!rst_n) (c0_state == MESI_M) ##[1:8] (c0_state == MESI_I && c1_state == MESI_M));
    cover_upgrade: cover property (@(posedge clk) disable iff (!rst_n) (c0_state == MESI_S && c1_state == MESI_S) ##[1:8] (c0_state == MESI_M && c1_state == MESI_I));
`endif
endmodule
