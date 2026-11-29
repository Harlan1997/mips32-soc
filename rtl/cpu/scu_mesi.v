// =============================================================================
// File Name: scu_mesi.v
// Design:    Dual-Core MESI Snoop Control Unit (SCU) with Global LL/SC Monitor
// Description:
//   Pure-synthesizable 2-core coherency controller (Cortex-A9 MPCore style)
//   managing write-back L1D caches over an inclusive L2 backing store.
//
//   Protocol States:
//     MESI_I = 2'b00 (Invalid)
//     MESI_S = 2'b01 (Shared, clean, consistent with L2)
//     MESI_E = 2'b10 (Exclusive, clean, sole owner)
//     MESI_M = 2'b11 (Modified, dirty, sole owner)
//
//   Core Request Commands:
//     CMD_READ_SHARED  = 2'b00 : Load miss (acquires S if peer has line, else E)
//     CMD_READ_UNIQUE  = 2'b01 : Store miss / RFO (invalidates peer, acquires M)
//     CMD_CLEAN_UNIQUE = 2'b10 : S->M upgrade (invalidates peer, grants M)
//     CMD_WRITEBACK    = 2'b11 : M->I dirty eviction to inclusive L2
//
//   Peer Snoop Commands:
//     SNP_READ_SHARED  = 2'b00 : Peer M->S (return dirty line), E/S->S, I->I
//     SNP_READ_UNIQUE  = 2'b01 : Peer M->I (return dirty line), E/S->I, I->I
//     SNP_MAKE_INVALID = 2'b10 : Peer S/E->I (no data transfer needed)
//
//   Global LL/SC Reservation Monitor:
//     Tracks per-core {valid, line_addr[31:5]}. Any peer CMD_READ_UNIQUE or
//     CMD_CLEAN_UNIQUE (or external coh_store) to the same 32B cache line
//     atomically clears the peer's reservation.
// =============================================================================

module scu_mesi #(
    parameter integer LINE_BITS = 256,
    parameter integer TAG_W     = 27   // addr[31:5] for 32-byte cache lines
) (
    input  wire                 clk,
    input  wire                 rst_n,

    // ---- Core 0 Coherency Request / Response ----
    input  wire                 c0_req_valid,
    output wire                 c0_req_ready,
    input  wire [1:0]           c0_req_cmd,
    input  wire [TAG_W-1:0]     c0_req_addr,
    input  wire [LINE_BITS-1:0] c0_req_wdata,
    output reg                  c0_resp_valid,
    output reg  [1:0]           c0_resp_state,
    output reg                  c0_resp_from_peer,
    output reg  [LINE_BITS-1:0] c0_resp_data,

    // ---- Core 0 Peer Snoop Port ----
    output reg                  c0_snp_valid,
    output reg  [1:0]           c0_snp_cmd,
    output reg  [TAG_W-1:0]     c0_snp_addr,
    input  wire                 c0_snp_resp_valid,
    input  wire                 c0_snp_resp_hit,
    input  wire                 c0_snp_resp_dirty,
    input  wire [LINE_BITS-1:0] c0_snp_resp_data,

    // ---- Core 1 Coherency Request / Response ----
    input  wire                 c1_req_valid,
    output wire                 c1_req_ready,
    input  wire [1:0]           c1_req_cmd,
    input  wire [TAG_W-1:0]     c1_req_addr,
    input  wire [LINE_BITS-1:0] c1_req_wdata,
    output reg                  c1_resp_valid,
    output reg  [1:0]           c1_resp_state,
    output reg                  c1_resp_from_peer,
    output reg  [LINE_BITS-1:0] c1_resp_data,

    // ---- Core 1 Peer Snoop Port ----
    output reg                  c1_snp_valid,
    output reg  [1:0]           c1_snp_cmd,
    output reg  [TAG_W-1:0]     c1_snp_addr,
    input  wire                 c1_snp_resp_valid,
    input  wire                 c1_snp_resp_hit,
    input  wire                 c1_snp_resp_dirty,
    input  wire [LINE_BITS-1:0] c1_snp_resp_data,

    // ---- Inclusive L2 Backing Store Line Interface ----
    output reg                  l2_req_valid,
    input  wire                 l2_req_ready,
    output reg                  l2_req_we,
    output reg  [TAG_W-1:0]     l2_req_addr,
    output reg  [LINE_BITS-1:0] l2_req_wdata,
    input  wire                 l2_resp_valid,
    input  wire [LINE_BITS-1:0] l2_resp_rdata,

    // ---- Global LL/SC Reservation Monitor ----
    input  wire                 c0_ll_set,
    input  wire [TAG_W-1:0]     c0_ll_addr,
    input  wire                 c0_sc_clear,
    output wire                 c0_res_valid,
    output wire [TAG_W-1:0]     c0_res_addr,

    input  wire                 c1_ll_set,
    input  wire [TAG_W-1:0]     c1_ll_addr,
    input  wire                 c1_sc_clear,
    output wire                 c1_res_valid,
    output wire [TAG_W-1:0]     c1_res_addr,

    // ---- Telemetry Counters ----
    output reg  [31:0]          stat_snoop_count,
    output reg  [31:0]          stat_intervention_count,
    output reg  [31:0]          stat_upgrade_count
);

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

    localparam [2:0] ST_IDLE        = 3'd0;
    localparam [2:0] ST_SNOOP_WAIT  = 3'd1;
    localparam [2:0] ST_L2_WB_REQ   = 3'd2;
    localparam [2:0] ST_L2_WB_WAIT  = 3'd3;
    localparam [2:0] ST_L2_RD_REQ   = 3'd4;
    localparam [2:0] ST_L2_RD_WAIT  = 3'd5;
    localparam [2:0] ST_RESPOND     = 3'd6;

    reg [2:0]           state;
    reg                 rr_prio;        // 0 = prefer core 0, 1 = prefer core 1
    reg                 active_core;    // 0 = core 0, 1 = core 1
    reg [1:0]           active_cmd;
    reg [TAG_W-1:0]     active_addr;
    reg [LINE_BITS-1:0] active_data;
    reg [1:0]           grant_state;
    reg                 from_peer;

    // Arbitration: strictly round-robin between Core 0 and Core 1 in ST_IDLE
    wire pick_c0 = (state == ST_IDLE) && c0_req_valid && (!c1_req_valid || !rr_prio);
    wire pick_c1 = (state == ST_IDLE) && c1_req_valid && (!c0_req_valid ||  rr_prio);

    assign c0_req_ready = pick_c0;
    assign c1_req_ready = pick_c1;

    // Selected peer snoop response
    wire                 peer_snp_valid = (active_core == 1'b0) ? c1_snp_resp_valid : c0_snp_resp_valid;
    wire                 peer_snp_hit   = (active_core == 1'b0) ? c1_snp_resp_hit   : c0_snp_resp_hit;
    wire                 peer_snp_dirty = (active_core == 1'b0) ? c1_snp_resp_dirty : c0_snp_resp_dirty;
    wire [LINE_BITS-1:0] peer_snp_data  = (active_core == 1'b0) ? c1_snp_resp_data  : c0_snp_resp_data;

    // -------------------------------------------------------------------------
    // Global LL/SC Reservation Monitor
    // -------------------------------------------------------------------------
    reg             res0_valid;
    reg [TAG_W-1:0] res0_addr;
    reg             res1_valid;
    reg [TAG_W-1:0] res1_addr;

    assign c0_res_valid = res0_valid;
    assign c0_res_addr  = res0_addr;
    assign c1_res_valid = res1_valid;
    assign c1_res_addr  = res1_addr;

    wire c0_exclusive_req = pick_c0 && ((c0_req_cmd == CMD_READ_UNIQUE) || (c0_req_cmd == CMD_CLEAN_UNIQUE));
    wire c1_exclusive_req = pick_c1 && ((c1_req_cmd == CMD_READ_UNIQUE) || (c1_req_cmd == CMD_CLEAN_UNIQUE));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            res0_valid <= 1'b0;
            res0_addr  <= {TAG_W{1'b0}};
            res1_valid <= 1'b0;
            res1_addr  <= {TAG_W{1'b0}};
        end else begin
            // Core 0 reservation
            if (c1_exclusive_req && res0_valid && (c1_req_addr == res0_addr)) begin
                res0_valid <= 1'b0;
            end else if (c0_sc_clear) begin
                res0_valid <= 1'b0;
            end else if (c0_ll_set) begin
                res0_valid <= 1'b1;
                res0_addr  <= c0_ll_addr;
            end

            // Core 1 reservation
            if (c0_exclusive_req && res1_valid && (c0_req_addr == res1_addr)) begin
                res1_valid <= 1'b0;
            end else if (c1_sc_clear) begin
                res1_valid <= 1'b0;
            end else if (c1_ll_set) begin
                res1_valid <= 1'b1;
                res1_addr  <= c1_ll_addr;
            end
        end
    end

    // -------------------------------------------------------------------------
    // Main SCU MESI State Machine
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state                   <= ST_IDLE;
            rr_prio                 <= 1'b0;
            active_core             <= 1'b0;
            active_cmd              <= CMD_READ_SHARED;
            active_addr             <= {TAG_W{1'b0}};
            active_data             <= {LINE_BITS{1'b0}};
            grant_state             <= MESI_I;
            from_peer               <= 1'b0;
            c0_resp_valid           <= 1'b0;
            c0_resp_state           <= MESI_I;
            c0_resp_from_peer       <= 1'b0;
            c0_resp_data            <= {LINE_BITS{1'b0}};
            c1_resp_valid           <= 1'b0;
            c1_resp_state           <= MESI_I;
            c1_resp_from_peer       <= 1'b0;
            c1_resp_data            <= {LINE_BITS{1'b0}};
            c0_snp_valid            <= 1'b0;
            c0_snp_cmd              <= SNP_READ_SHARED;
            c0_snp_addr             <= {TAG_W{1'b0}};
            c1_snp_valid            <= 1'b0;
            c1_snp_cmd              <= SNP_READ_SHARED;
            c1_snp_addr             <= {TAG_W{1'b0}};
            l2_req_valid            <= 1'b0;
            l2_req_we               <= 1'b0;
            l2_req_addr             <= {TAG_W{1'b0}};
            l2_req_wdata            <= {LINE_BITS{1'b0}};
            stat_snoop_count        <= 32'd0;
            stat_intervention_count <= 32'd0;
            stat_upgrade_count      <= 32'd0;
        end else begin
            // Default 1-cycle response pulses
            c0_resp_valid <= 1'b0;
            c1_resp_valid <= 1'b0;

            case (state)
                ST_IDLE: begin
                    c0_snp_valid <= 1'b0;
                    c1_snp_valid <= 1'b0;
                    l2_req_valid <= 1'b0;

                    if (pick_c0 || pick_c1) begin
                        active_core <= pick_c1;
                        active_cmd  <= pick_c1 ? c1_req_cmd   : c0_req_cmd;
                        active_addr <= pick_c1 ? c1_req_addr  : c0_req_addr;
                        active_data <= pick_c1 ? c1_req_wdata : c0_req_wdata;
                        from_peer   <= 1'b0;
                        grant_state <= MESI_I;

                        if ((pick_c1 ? c1_req_cmd : c0_req_cmd) == CMD_WRITEBACK) begin
                            // Dirty eviction M->I goes straight to inclusive L2
                            l2_req_valid <= 1'b1;
                            l2_req_we    <= 1'b1;
                            l2_req_addr  <= pick_c1 ? c1_req_addr  : c0_req_addr;
                            l2_req_wdata <= pick_c1 ? c1_req_wdata : c0_req_wdata;
                            grant_state  <= MESI_I;
                            state        <= ST_L2_WB_REQ;
                        end else begin
                            // Issue snoop to peer core
                            stat_snoop_count <= stat_snoop_count + 32'd1;
                            if ((pick_c1 ? c1_req_cmd : c0_req_cmd) == CMD_CLEAN_UNIQUE) begin
                                stat_upgrade_count <= stat_upgrade_count + 32'd1;
                            end
                            if (pick_c0) begin
                                c1_snp_valid <= 1'b1;
                                c1_snp_addr  <= c0_req_addr;
                                c1_snp_cmd   <= (c0_req_cmd == CMD_READ_SHARED)  ? SNP_READ_SHARED  :
                                                (c0_req_cmd == CMD_READ_UNIQUE)  ? SNP_READ_UNIQUE  :
                                                                                   SNP_MAKE_INVALID;
                            end else begin
                                c0_snp_valid <= 1'b1;
                                c0_snp_addr  <= c1_req_addr;
                                c0_snp_cmd   <= (c1_req_cmd == CMD_READ_SHARED)  ? SNP_READ_SHARED  :
                                                (c1_req_cmd == CMD_READ_UNIQUE)  ? SNP_READ_UNIQUE  :
                                                                                   SNP_MAKE_INVALID;
                            end
                            state <= ST_SNOOP_WAIT;
                        end
                    end
                end

                ST_SNOOP_WAIT: begin
                    if (peer_snp_valid) begin
                        c0_snp_valid <= 1'b0;
                        c1_snp_valid <= 1'b0;

                        if (active_cmd == CMD_CLEAN_UNIQUE) begin
                            // Peer invalidated (or missed). If peer somehow held M,
                            // write back or absorb; in strict MESI a clean-unique
                            // requester holds S so peer can only be S or I.
                            grant_state <= MESI_M;
                            from_peer   <= 1'b0;
                            state       <= ST_RESPOND;
                        end else if (active_cmd == CMD_READ_SHARED) begin
                            if (peer_snp_hit && peer_snp_dirty) begin
                                // Dirty intervention M->S: write dirty line to L2
                                // so L2 remains inclusive & consistent with S copies,
                                // then return line to requester in S state.
                                active_data             <= peer_snp_data;
                                grant_state             <= MESI_S;
                                from_peer               <= 1'b1;
                                stat_intervention_count <= stat_intervention_count + 32'd1;
                                l2_req_valid            <= 1'b1;
                                l2_req_we               <= 1'b1;
                                l2_req_addr             <= active_addr;
                                l2_req_wdata            <= peer_snp_data;
                                state                   <= ST_L2_WB_REQ;
                            end else if (peer_snp_hit) begin
                                // Peer held E or S (clean): peer downgraded to S,
                                // forward clean line from peer (intervention) in S state.
                                active_data             <= peer_snp_data;
                                grant_state             <= MESI_S;
                                from_peer               <= 1'b1;
                                stat_intervention_count <= stat_intervention_count + 32'd1;
                                state                   <= ST_RESPOND;
                            end else begin
                                // Peer missed (I): fetch from L2 and grant Exclusive (E)
                                grant_state  <= MESI_E;
                                from_peer    <= 1'b0;
                                l2_req_valid <= 1'b1;
                                l2_req_we    <= 1'b0;
                                l2_req_addr  <= active_addr;
                                state        <= ST_L2_RD_REQ;
                            end
                        end else begin
                            // CMD_READ_UNIQUE (RFO / Store Miss)
                            if (peer_snp_hit && peer_snp_dirty) begin
                                // Dirty cache-to-cache transfer M->I: requester takes M
                                // directly with peer's dirty line (no L2 write needed).
                                active_data             <= peer_snp_data;
                                grant_state             <= MESI_M;
                                from_peer               <= 1'b1;
                                stat_intervention_count <= stat_intervention_count + 32'd1;
                                state                   <= ST_RESPOND;
                            end else if (peer_snp_hit) begin
                                // Peer held E or S (clean) and invalidated to I:
                                // forward clean line directly and grant M.
                                active_data             <= peer_snp_data;
                                grant_state             <= MESI_M;
                                from_peer               <= 1'b1;
                                stat_intervention_count <= stat_intervention_count + 32'd1;
                                state                   <= ST_RESPOND;
                            end else begin
                                // Peer missed (I): fetch from L2 and grant M
                                grant_state  <= MESI_M;
                                from_peer    <= 1'b0;
                                l2_req_valid <= 1'b1;
                                l2_req_we    <= 1'b0;
                                l2_req_addr  <= active_addr;
                                state        <= ST_L2_RD_REQ;
                            end
                        end
                    end
                end

                ST_L2_WB_REQ: begin
                    if (l2_req_valid && l2_req_ready) begin
                        l2_req_valid <= 1'b0;
                        state        <= ST_L2_WB_WAIT;
                    end
                end

                ST_L2_WB_WAIT: begin
                    if (l2_resp_valid) begin
                        state <= ST_RESPOND;
                    end
                end

                ST_L2_RD_REQ: begin
                    if (l2_req_valid && l2_req_ready) begin
                        l2_req_valid <= 1'b0;
                        state        <= ST_L2_RD_WAIT;
                    end
                end

                ST_L2_RD_WAIT: begin
                    if (l2_resp_valid) begin
                        active_data <= l2_resp_rdata;
                        state       <= ST_RESPOND;
                    end
                end

                ST_RESPOND: begin
                    if (active_core == 1'b0) begin
                        c0_resp_valid     <= 1'b1;
                        c0_resp_state     <= grant_state;
                        c0_resp_from_peer <= from_peer;
                        c0_resp_data      <= active_data;
                    end else begin
                        c1_resp_valid     <= 1'b1;
                        c1_resp_state     <= grant_state;
                        c1_resp_from_peer <= from_peer;
                        c1_resp_data      <= active_data;
                    end
                    rr_prio <= ~active_core;
                    state   <= ST_IDLE;
                end

                default: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule
