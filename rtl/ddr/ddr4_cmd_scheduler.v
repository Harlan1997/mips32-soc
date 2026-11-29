// =============================================================================
// File Name: ddr4_cmd_scheduler.v
// Design:    Programmable DDR4 APB CSR, Self-Refresh & 4-Entry FR-FCFS Scheduler
// Description:
//   Pure-synthesizable DDR4 frontend command scheduler & programmable timing
//   CSR block (P5):
//     - APB CSR for runtime JEDEC timing parameters (tRCD/tRP/tRAS/tRFC/tREFI/
//       tFAW/tWR) so software can configure any DDR4 speed bin without resynth.
//     - 4-entry FR-FCFS (First-Ready First-Come-First-Served) command queue:
//       promotes open-row hits ahead of older row-misses, with an age cap
//       guaranteeing zero starvation.
//     - Self-Refresh enter/exit FSM: drains queued commands before dropping
//       dfi_cke=0, holds self-refresh, and enforces exit wait on wakeup.
// =============================================================================

module ddr4_cmd_scheduler #(
    parameter integer Q_DEPTH       = 4,
    parameter integer STARVE_LIMIT  = 8,
    parameter integer T_XS_CYCLES   = 8
) (
    input  wire        clk,
    input  wire        rst_n,

    // ---- APB CSR Interface ----
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [7:0]  paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,

    // ---- Runtime Programmable JEDEC Timing Outputs (to DFI Controller) ----
    output reg  [7:0]  cfg_t_rcd,
    output reg  [7:0]  cfg_t_rp,
    output reg  [7:0]  cfg_t_ras,
    output reg  [7:0]  cfg_t_rfc,
    output reg  [7:0]  cfg_t_wr,
    output reg  [7:0]  cfg_t_faw,
    output reg  [15:0] cfg_t_refi,

    // ---- Self-Refresh DFI CKE Control ----
    output wire        dfi_cke_out,
    output wire        in_self_refresh,

    // ---- Incoming Command Queue Port ----
    input  wire        in_valid,
    output wire        in_ready,
    input  wire        in_is_write,
    input  wire [3:0]  in_id,
    input  wire [2:0]  in_bank,     // {bg[0], ba[1:0]} -> 8 banks
    input  wire [16:0] in_row,
    input  wire [9:0]  in_col,

    // ---- Scheduled Outgoing Command Port (to DFI Backend) ----
    output wire        out_valid,
    input  wire        out_ready,
    output wire        out_is_write,
    output wire [3:0]  out_id,
    output wire [2:0]  out_bank,
    output wire [16:0] out_row,
    output wire [9:0]  out_col,
    output wire        out_row_hit,

    // ---- Telemetry ----
    output reg  [15:0] stat_row_hit_reorders
);

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    wire apb_wr = psel && penable && pwrite;

    reg        cfg_sr_req;
    reg        cfg_fr_fcfs_en;

    // -------------------------------------------------------------------------
    // Self-Refresh FSM
    // -------------------------------------------------------------------------
    localparam [1:0] SR_ACTIVE    = 2'd0;
    localparam [1:0] SR_DRAINING  = 2'd1;
    localparam [1:0] SR_IN_SR     = 2'd2;
    localparam [1:0] SR_EXIT_WAIT = 2'd3;

    reg [1:0] sr_state;
    reg [7:0] sr_wait_cnt;

    assign dfi_cke_out     = (sr_state != SR_IN_SR);
    assign in_self_refresh = (sr_state == SR_IN_SR);

    // -------------------------------------------------------------------------
    // 4-Entry Command Queue & Open-Row Tracker (8 banks)
    // -------------------------------------------------------------------------
    reg [Q_DEPTH-1:0] q_valid;
    reg               q_is_write [0:Q_DEPTH-1];
    reg [3:0]         q_id       [0:Q_DEPTH-1];
    reg [2:0]         q_bank     [0:Q_DEPTH-1];
    reg [16:0]        q_row      [0:Q_DEPTH-1];
    reg [9:0]         q_col      [0:Q_DEPTH-1];
    reg [7:0]         q_age      [0:Q_DEPTH-1];

    reg [7:0]         bank_open;
    reg [16:0]        bank_row   [0:7];

    wire q_empty = (q_valid == {Q_DEPTH{1'b0}});
    wire q_full  = (q_valid == {Q_DEPTH{1'b1}});

    // First free slot
    reg [1:0] free_slot;
    always @(*) begin
        if (!q_valid[0])      free_slot = 2'd0;
        else if (!q_valid[1]) free_slot = 2'd1;
        else if (!q_valid[2]) free_slot = 2'd2;
        else                  free_slot = 2'd3;
    end

    assign in_ready = (sr_state == SR_ACTIVE) && !cfg_sr_req && !q_full;

    // Per-entry row-hit & starvation checks
    wire [Q_DEPTH-1:0] entry_hit;
    wire [Q_DEPTH-1:0] entry_starved;
    genvar g;
    generate
        for (g = 0; g < Q_DEPTH; g = g + 1) begin : g_entry
            assign entry_hit[g]     = q_valid[g] && bank_open[q_bank[g]] && (bank_row[q_bank[g]] == q_row[g]);
            assign entry_starved[g] = q_valid[g] && (q_age[g] >= STARVE_LIMIT[7:0]);
        end
    endgenerate

    // FR-FCFS selection:
    //   1. If any entry reached STARVE_LIMIT -> pick oldest starved entry
    //   2. Else if cfg_fr_fcfs_en && any row-hit -> pick oldest row-hit entry
    //   3. Else -> pick oldest valid entry
    reg        pick_valid;
    reg [1:0]  pick_idx;
    reg        pick_is_hit;
    reg        pick_was_reorder;
    reg [7:0]  best_age;
    reg [1:0]  oldest_idx;
    reg [7:0]  oldest_age;
    integer    k;

    always @(*) begin
        pick_valid       = 1'b0;
        pick_idx         = 2'd0;
        pick_is_hit      = 1'b0;
        pick_was_reorder = 1'b0;
        best_age         = 8'd0;
        oldest_idx       = 2'd0;
        oldest_age       = 8'd0;

        // Find overall oldest valid entry
        for (k = 0; k < Q_DEPTH; k = k + 1) begin
            if (q_valid[k]) begin
                if (!pick_valid || (q_age[k] > oldest_age)) begin
                    pick_valid = 1'b1;
                    oldest_idx = k[1:0];
                    oldest_age = q_age[k];
                end
            end
        end

        pick_idx    = oldest_idx;
        pick_is_hit = entry_hit[oldest_idx];

        if (|entry_starved) begin
            // Anti-starvation override: oldest starved entry wins
            best_age = 8'd0;
            for (k = 0; k < Q_DEPTH; k = k + 1) begin
                if (entry_starved[k] && (q_age[k] >= best_age)) begin
                    best_age    = q_age[k];
                    pick_idx    = k[1:0];
                    pick_is_hit = entry_hit[k];
                end
            end
        end else if (cfg_fr_fcfs_en && (|entry_hit)) begin
            // FR-FCFS: oldest row-hit wins
            best_age = 8'd0;
            for (k = 0; k < Q_DEPTH; k = k + 1) begin
                if (entry_hit[k] && (q_age[k] >= best_age)) begin
                    best_age    = q_age[k];
                    pick_idx    = k[1:0];
                    pick_is_hit = 1'b1;
                end
            end
            if (pick_idx != oldest_idx) begin
                pick_was_reorder = 1'b1;
            end
        end
    end

    assign out_valid    = pick_valid && (sr_state == SR_ACTIVE || sr_state == SR_DRAINING);
    assign out_is_write = q_is_write[pick_idx];
    assign out_id       = q_id[pick_idx];
    assign out_bank     = q_bank[pick_idx];
    assign out_row      = q_row[pick_idx];
    assign out_col      = q_col[pick_idx];
    assign out_row_hit  = pick_is_hit;

    wire [2:0] q_occ = {2'b0, q_valid[0]} + {2'b0, q_valid[1]} +
                       {2'b0, q_valid[2]} + {2'b0, q_valid[3]};

    integer j;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cfg_t_rcd             <= 8'd14;
            cfg_t_rp              <= 8'd14;
            cfg_t_ras             <= 8'd32;
            cfg_t_rfc             <= 8'd160;
            cfg_t_wr              <= 8'd16;
            cfg_t_faw             <= 8'd24;
            cfg_t_refi            <= 16'd7800;
            cfg_sr_req            <= 1'b0;
            cfg_fr_fcfs_en        <= 1'b1;
            sr_state              <= SR_ACTIVE;
            sr_wait_cnt           <= 8'd0;
            q_valid               <= {Q_DEPTH{1'b0}};
            bank_open             <= 8'd0;
            stat_row_hit_reorders <= 16'd0;
            for (j = 0; j < Q_DEPTH; j = j + 1) begin
                q_is_write[j] <= 1'b0;
                q_id[j]       <= 4'd0;
                q_bank[j]     <= 3'd0;
                q_row[j]      <= 17'd0;
                q_col[j]      <= 10'd0;
                q_age[j]      <= 8'd0;
            end
            for (j = 0; j < 8; j = j + 1) begin
                bank_row[j] <= 17'd0;
            end
        end else begin
            // APB CSR writes
            if (apb_wr) begin
                case (paddr[5:2])
                    4'h0: begin
                        cfg_t_rcd <= pwdata[7:0];
                        cfg_t_rp  <= pwdata[15:8];
                        cfg_t_ras <= pwdata[23:16];
                        cfg_t_rfc <= pwdata[31:24];
                    end
                    4'h1: begin
                        cfg_t_wr   <= pwdata[7:0];
                        cfg_t_faw  <= pwdata[15:8];
                        cfg_t_refi <= pwdata[31:16];
                    end
                    4'h2: begin
                        cfg_sr_req     <= pwdata[0];
                        cfg_fr_fcfs_en <= pwdata[1];
                    end
                    default: ;
                endcase
            end

            // Self-Refresh FSM
            case (sr_state)
                SR_ACTIVE: begin
                    if (cfg_sr_req) begin
                        if (q_empty && !(in_valid && in_ready)) begin
                            bank_open <= 8'd0; // All banks precharged for SR
                            sr_state  <= SR_IN_SR;
                        end else begin
                            sr_state  <= SR_DRAINING;
                        end
                    end
                end
                SR_DRAINING: begin
                    if (q_empty) begin
                        bank_open <= 8'd0;
                        sr_state  <= SR_IN_SR;
                    end
                end
                SR_IN_SR: begin
                    if (!cfg_sr_req) begin
                        sr_wait_cnt <= T_XS_CYCLES[7:0];
                        sr_state    <= SR_EXIT_WAIT;
                    end
                end
                SR_EXIT_WAIT: begin
                    if (sr_wait_cnt <= 8'd1) begin
                        sr_state <= SR_ACTIVE;
                    end else begin
                        sr_wait_cnt <= sr_wait_cnt - 8'd1;
                    end
                end
                default: sr_state <= SR_ACTIVE;
            endcase

            // Increment ages of remaining valid entries
            for (j = 0; j < Q_DEPTH; j = j + 1) begin
                if (q_valid[j] && (q_age[j] < 8'hFF)) begin
                    q_age[j] <= q_age[j] + 8'd1;
                end
            end

            // Pop scheduled command
            if (out_valid && out_ready) begin
                q_valid[pick_idx]           <= 1'b0;
                bank_open[q_bank[pick_idx]] <= 1'b1;
                bank_row[q_bank[pick_idx]]  <= q_row[pick_idx];
                if (pick_was_reorder) begin
                    stat_row_hit_reorders <= stat_row_hit_reorders + 16'd1;
                end
            end

            // Push incoming command
            if (in_valid && in_ready) begin
                q_valid[free_slot]    <= 1'b1;
                q_is_write[free_slot] <= in_is_write;
                q_id[free_slot]       <= in_id;
                q_bank[free_slot]     <= in_bank;
                q_row[free_slot]      <= in_row;
                q_col[free_slot]      <= in_col;
                q_age[free_slot]      <= 8'd0;
            end
        end
    end

    always @(*) begin
        case (paddr[5:2])
            4'h0:    prdata = {cfg_t_rfc, cfg_t_ras, cfg_t_rp, cfg_t_rcd};
            4'h1:    prdata = {cfg_t_refi, cfg_t_faw, cfg_t_wr};
            4'h2:    prdata = {30'd0, cfg_fr_fcfs_en, cfg_sr_req};
            4'h3:    prdata = {stat_row_hit_reorders, 5'd0, q_occ, 7'd0, in_self_refresh};
            default: prdata = 32'd0;
        endcase
    end

endmodule
