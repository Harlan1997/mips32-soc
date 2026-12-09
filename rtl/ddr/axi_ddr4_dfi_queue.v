// =============================================================================
// File Name: axi_ddr4_dfi_queue.v
// Design:    64-bit Multi-Outstanding FR-FCFS DDR4 Command Queue (v4.2)
// Description:
//   Pure synthesizable 4-entry 64-bit AXI4 command queue and FR-FCFS
//   (First-Ready First-Come-First-Served) bank/row scheduler feeding the
//   32-bit axi_ddr4_dfi_controller.
//   Features:
//     - 4-entry outstanding transaction buffer (reads & writes, up to 8x64b
//       burst beats per entry = 64B cache line)
//     - 8-bank shadow open-page table matching axi_ddr4_dfi_controller
//       ({bg,ba} = addr[10:8], row = addr[27:12])
//     - Hazard-safe FR-FCFS arbitration: prioritizes oldest open-row hit
//       across different AXI IDs while strictly preserving same-ID ordering
//       and 64B-granularity RAW/WAR/WAW address-hazard ordering
//     - Native 64-bit <-> 32-bit burst splitting (2x32b per 64b beat) and
//       narrow (<=32b) pass-through with lane steering
//     - Live telemetry counters: stat_row_hits, stat_row_misses, stat_reorders
// =============================================================================

module axi_ddr4_dfi_queue #(
    parameter integer ID_WIDTH  = 4,
    parameter integer Q_DEPTH   = 4,
    parameter integer MAX_BEATS = 8
) (
    input  wire                  clk,
    input  wire                  rst_n,

    // Upstream 64-bit AXI4 Slave Interface
    input  wire [ID_WIDTH-1:0]   s_awid,
    input  wire [31:0]           s_awaddr,
    input  wire [7:0]            s_awlen,
    input  wire [2:0]            s_awsize,
    input  wire [1:0]            s_awburst,
    input  wire                  s_awvalid,
    output wire                  s_awready,
    input  wire [63:0]           s_wdata,
    input  wire [7:0]            s_wstrb,
    input  wire                  s_wlast,
    input  wire                  s_wvalid,
    output wire                  s_wready,
    output reg  [ID_WIDTH-1:0]   s_bid,
    output reg  [1:0]            s_bresp,
    output reg                   s_bvalid,
    input  wire                  s_bready,

    input  wire [ID_WIDTH-1:0]   s_arid,
    input  wire [31:0]           s_araddr,
    input  wire [7:0]            s_arlen,
    input  wire [2:0]            s_arsize,
    input  wire [1:0]            s_arburst,
    input  wire                  s_arvalid,
    output wire                  s_arready,
    output reg  [ID_WIDTH-1:0]   s_rid,
    output reg  [63:0]           s_rdata,
    output reg  [1:0]            s_rresp,
    output reg                   s_rlast,
    output reg                   s_rvalid,
    input  wire                  s_rready,

    // Downstream 32-bit AXI4 Master Interface (to axi_ddr4_dfi_controller)
    output reg  [ID_WIDTH-1:0]   m_awid,
    output reg  [31:0]           m_awaddr,
    output reg  [7:0]            m_awlen,
    output reg  [2:0]            m_awsize,
    output reg  [1:0]            m_awburst,
    output reg                   m_awvalid,
    input  wire                  m_awready,
    output reg  [31:0]           m_wdata,
    output reg  [3:0]            m_wstrb,
    output reg                   m_wlast,
    output reg                   m_wvalid,
    input  wire                  m_wready,
    input  wire [ID_WIDTH-1:0]   m_bid,
    input  wire [1:0]            m_bresp,
    input  wire                  m_bvalid,
    output wire                  m_bready,

    output reg  [ID_WIDTH-1:0]   m_arid,
    output reg  [31:0]           m_araddr,
    output reg  [7:0]            m_arlen,
    output reg  [2:0]            m_arsize,
    output reg  [1:0]            m_arburst,
    output reg                   m_arvalid,
    input  wire                  m_arready,
    input  wire [ID_WIDTH-1:0]   m_rid,
    input  wire [31:0]           m_rdata,
    input  wire [1:0]            m_rresp,
    input  wire                  m_rlast,
    input  wire                  m_rvalid,
    output wire                  m_rready,

    // FR-FCFS Scheduler Telemetry
    output reg  [15:0]           stat_row_hits,
    output reg  [15:0]           stat_row_misses,
    output reg  [15:0]           stat_reorders
);

    // -------------------------------------------------------------------------
    // Command Queue Storage (4 entries, up to 8x64b write beats per entry)
    // -------------------------------------------------------------------------
    reg [Q_DEPTH-1:0]  q_valid;
    reg [Q_DEPTH-1:0]  q_is_wr;
    reg [Q_DEPTH-1:0]  q_wdata_done;
    reg [ID_WIDTH-1:0] q_id    [0:Q_DEPTH-1];
    reg [31:0]         q_addr  [0:Q_DEPTH-1];
    reg [7:0]          q_len   [0:Q_DEPTH-1];
    reg [2:0]          q_size  [0:Q_DEPTH-1];
    reg [1:0]          q_burst [0:Q_DEPTH-1];
    reg [7:0]          q_seq   [0:Q_DEPTH-1];

    // Write data payload buffer (flattened per entry & beat)
    reg [63:0]         q_wdata [0:Q_DEPTH-1][0:MAX_BEATS-1];
    reg [7:0]          q_wstrb [0:Q_DEPTH-1][0:MAX_BEATS-1];

    // Monotonic arrival sequence counter (8-bit wrap-safe comparison via MSB)
    reg [7:0]          seq_cnt;

    // Write-data intake FIFO (tracks which queue slot receives incoming s_w*)
    reg [1:0]          wfifo_slot [0:Q_DEPTH-1];
    reg [1:0]          wfifo_head;
    reg [1:0]          wfifo_tail;
    reg [2:0]          wfifo_cnt;
    reg [2:0]          wbeat_idx;

    // Shadow 8-bank open-page table (matches axi_ddr4_dfi_controller)
    reg [7:0]          shadow_open;
    reg [15:0]         shadow_row [0:7];

    // -------------------------------------------------------------------------
    // Free-slot allocation (AW prioritized over AR when both valid & 1 slot left)
    // -------------------------------------------------------------------------
    reg                has_free_slot;
    reg [1:0]          free_slot;
    reg                has_free_slot2;
    reg [1:0]          free_slot2;
    integer            fi;

    always @(*) begin
        has_free_slot  = 1'b0;
        free_slot      = 2'd0;
        has_free_slot2 = 1'b0;
        free_slot2     = 2'd0;
        for (fi = 0; fi < Q_DEPTH; fi = fi + 1) begin
            if (!q_valid[fi]) begin
                if (!has_free_slot) begin
                    has_free_slot = 1'b1;
                    free_slot     = fi[1:0];
                end else if (!has_free_slot2) begin
                    has_free_slot2 = 1'b1;
                    free_slot2     = fi[1:0];
                end
            end
        end
    end

    assign s_awready = has_free_slot && (wfifo_cnt < Q_DEPTH[2:0]);
    assign s_arready = s_awvalid && s_awready ? has_free_slot2 : has_free_slot;
    assign s_wready  = (wfifo_cnt != 3'd0);

    wire aw_fire = s_awvalid && s_awready;
    wire ar_fire = s_arvalid && s_arready;
    wire w_fire  = s_wvalid  && s_wready;

    wire [1:0] aw_alloc_slot = free_slot;
    wire [1:0] ar_alloc_slot = aw_fire ? free_slot2 : free_slot;

    // -------------------------------------------------------------------------
    // Hazard-Safe FR-FCFS Arbiter
    // -------------------------------------------------------------------------
    reg [Q_DEPTH-1:0] q_eligible;
    reg [Q_DEPTH-1:0] q_row_hit;

    integer ai, aj;
    reg        blocked;
    reg        j_older;
    reg        same_id_dep;
    reg        addr_dep;
    reg [2:0]  bank_i;
    reg [15:0] row_i;

    always @(*) begin
        for (ai = 0; ai < Q_DEPTH; ai = ai + 1) begin
            bank_i = q_addr[ai][10:8];
            row_i  = q_addr[ai][27:12];
            q_row_hit[ai] = shadow_open[bank_i] && (shadow_row[bank_i] == row_i);

            blocked = 1'b0;
            for (aj = 0; aj < Q_DEPTH; aj = aj + 1) begin
                if ((aj != ai) && q_valid[aj]) begin
                    // Wrap-safe age check: aj is older than ai if (q_seq[ai] - q_seq[aj]) is positive (<128)
                    j_older     = !((q_seq[ai] - q_seq[aj]) >= 8'd128);
                    same_id_dep = (q_is_wr[aj] == q_is_wr[ai]) && (q_id[aj] == q_id[ai]);
                    addr_dep    = (q_is_wr[aj] || q_is_wr[ai]) && (q_addr[aj][31:6] == q_addr[ai][31:6]);
                    if (j_older && (same_id_dep || addr_dep)) begin
                        blocked = 1'b1;
                    end
                end
            end

            q_eligible[ai] = q_valid[ai] && (!q_is_wr[ai] || q_wdata_done[ai]) && !blocked;
        end
    end

    // Pick oldest eligible row-hit (FR) and oldest eligible overall (FCFS)
    reg       found_hit, found_any;
    reg [1:0] best_hit_idx, best_any_idx;
    reg [7:0] best_hit_seq, best_any_seq;
    integer   pi;

    always @(*) begin
        found_hit    = 1'b0;
        found_any    = 1'b0;
        best_hit_idx = 2'd0;
        best_any_idx = 2'd0;
        best_hit_seq = 8'd0;
        best_any_seq = 8'd0;

        for (pi = 0; pi < Q_DEPTH; pi = pi + 1) begin
            if (q_eligible[pi]) begin
                if (!found_any || ((best_any_seq - q_seq[pi]) < 8'd128 && (best_any_seq != q_seq[pi]))) begin
                    found_any    = 1'b1;
                    best_any_idx = pi[1:0];
                    best_any_seq = q_seq[pi];
                end
                if (q_row_hit[pi]) begin
                    if (!found_hit || ((best_hit_seq - q_seq[pi]) < 8'd128 && (best_hit_seq != q_seq[pi]))) begin
                        found_hit    = 1'b1;
                        best_hit_idx = pi[1:0];
                        best_hit_seq = q_seq[pi];
                    end
                end
            end
        end
    end

    wire       pick_valid   = found_any;
    wire [1:0] pick_idx     = found_hit ? best_hit_idx : best_any_idx;
    wire       pick_is_hit  = found_hit;
    wire       pick_reordered = found_hit && (best_hit_idx != best_any_idx);

    // -------------------------------------------------------------------------
    // Downstream Issue / Burst-Split / Response Reassembly FSM
    // -------------------------------------------------------------------------
    localparam [2:0] ST_IDLE     = 3'd0;
    localparam [2:0] ST_WR_AW    = 3'd1;
    localparam [2:0] ST_WR_DATA  = 3'd2;
    localparam [2:0] ST_WR_B     = 3'd3;
    localparam [2:0] ST_RD_AR    = 3'd4;
    localparam [2:0] ST_RD_DATA  = 3'd5;

    reg [2:0]          state;
    reg [1:0]          act_slot;
    reg                act_is_64;
    reg [2:0]          act_beat;     // 0..7 (64b beat index)
    reg                act_half;     // 0=low 32b, 1=high 32b
    reg [31:0]         rd_lo_buf;
    reg [1:0]          rd_lo_resp;
    reg                rd_wait_s_rready;

    assign m_bready = (state == ST_WR_B) && (!s_bvalid || s_bready);
    assign m_rready = (state == ST_RD_DATA) && !rd_wait_s_rready && (!s_rvalid || s_rready);

    wire [7:0] pick_m_len  = (q_size[pick_idx] == 3'd3) ? {q_len[pick_idx][6:0], 1'b1} : q_len[pick_idx];
    wire [2:0] pick_m_size = (q_size[pick_idx] == 3'd3) ? 3'd2 : q_size[pick_idx];

    integer qi, bi;
    reg [1:0] cur_w_slot;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q_valid          <= {Q_DEPTH{1'b0}};
            q_is_wr          <= {Q_DEPTH{1'b0}};
            q_wdata_done     <= {Q_DEPTH{1'b0}};
            seq_cnt          <= 8'd0;
            wfifo_head       <= 2'd0;
            wfifo_tail       <= 2'd0;
            wfifo_cnt        <= 3'd0;
            wbeat_idx        <= 3'd0;
            shadow_open      <= 8'd0;
            for (qi = 0; qi < 8; qi = qi + 1) begin
                shadow_row[qi] <= 16'd0;
            end
            for (qi = 0; qi < Q_DEPTH; qi = qi + 1) begin
                q_id[qi]       <= {ID_WIDTH{1'b0}};
                q_addr[qi]     <= 32'd0;
                q_len[qi]      <= 8'd0;
                q_size[qi]     <= 3'd0;
                q_burst[qi]    <= 2'd0;
                q_seq[qi]      <= 8'd0;
                wfifo_slot[qi] <= 2'd0;
                for (bi = 0; bi < MAX_BEATS; bi = bi + 1) begin
                    q_wdata[qi][bi] <= 64'd0;
                    q_wstrb[qi][bi] <= 8'd0;
                end
            end

            state            <= ST_IDLE;
            act_slot         <= 2'd0;
            act_is_64        <= 1'b0;
            act_beat         <= 3'd0;
            act_half         <= 1'b0;
            rd_lo_buf        <= 32'd0;
            rd_lo_resp       <= 2'b00;
            rd_wait_s_rready <= 1'b0;

            m_awid           <= {ID_WIDTH{1'b0}};
            m_awaddr         <= 32'd0;
            m_awlen          <= 8'd0;
            m_awsize         <= 3'd0;
            m_awburst        <= 2'd0;
            m_awvalid        <= 1'b0;
            m_wdata          <= 32'd0;
            m_wstrb          <= 4'd0;
            m_wlast          <= 1'b0;
            m_wvalid         <= 1'b0;

            m_arid           <= {ID_WIDTH{1'b0}};
            m_araddr         <= 32'd0;
            m_arlen          <= 8'd0;
            m_arsize         <= 3'd0;
            m_arburst        <= 2'd0;
            m_arvalid        <= 1'b0;

            s_bid            <= {ID_WIDTH{1'b0}};
            s_bresp          <= 2'b00;
            s_bvalid         <= 1'b0;
            s_rid            <= {ID_WIDTH{1'b0}};
            s_rdata          <= 64'd0;
            s_rresp          <= 2'b00;
            s_rlast          <= 1'b0;
            s_rvalid         <= 1'b0;

            stat_row_hits    <= 16'd0;
            stat_row_misses  <= 16'd0;
            stat_reorders    <= 16'd0;
        end else begin
            // Clear upstream response handshakes
            if (s_bvalid && s_bready) s_bvalid <= 1'b0;
            if (s_rvalid && s_rready) begin
                s_rvalid <= 1'b0;
                if (rd_wait_s_rready) rd_wait_s_rready <= 1'b0;
            end

            // -----------------------------------------------------------------
            // Upstream AW/AR Intake
            // -----------------------------------------------------------------
            if (aw_fire) begin
                q_valid[aw_alloc_slot]      <= 1'b1;
                q_is_wr[aw_alloc_slot]      <= 1'b1;
                q_wdata_done[aw_alloc_slot] <= 1'b0;
                q_id[aw_alloc_slot]         <= s_awid;
                q_addr[aw_alloc_slot]       <= s_awaddr;
                q_len[aw_alloc_slot]        <= s_awlen;
                q_size[aw_alloc_slot]       <= s_awsize;
                q_burst[aw_alloc_slot]      <= s_awburst;
                q_seq[aw_alloc_slot]        <= seq_cnt;
                wfifo_slot[wfifo_tail]      <= aw_alloc_slot;
                wfifo_tail                  <= wfifo_tail + 2'd1;
            end

            if (ar_fire) begin
                q_valid[ar_alloc_slot]      <= 1'b1;
                q_is_wr[ar_alloc_slot]      <= 1'b0;
                q_wdata_done[ar_alloc_slot] <= 1'b1;
                q_id[ar_alloc_slot]         <= s_arid;
                q_addr[ar_alloc_slot]       <= s_araddr;
                q_len[ar_alloc_slot]        <= s_arlen;
                q_size[ar_alloc_slot]       <= s_arsize;
                q_burst[ar_alloc_slot]      <= s_arburst;
                q_seq[ar_alloc_slot]        <= aw_fire ? (seq_cnt + 8'd1) : seq_cnt;
            end

            if (aw_fire && ar_fire)      seq_cnt <= seq_cnt + 8'd2;
            else if (aw_fire || ar_fire) seq_cnt <= seq_cnt + 8'd1;

            // Upstream W Intake
            if (w_fire) begin
                cur_w_slot = wfifo_slot[wfifo_head];
                q_wdata[cur_w_slot][wbeat_idx] <= s_wdata;
                q_wstrb[cur_w_slot][wbeat_idx] <= s_wstrb;
                if (s_wlast) begin
                    q_wdata_done[cur_w_slot] <= 1'b1;
                    wfifo_head               <= wfifo_head + 2'd1;
                    wbeat_idx                <= 3'd0;
                end else begin
                    wbeat_idx <= wbeat_idx + 3'd1;
                end
            end

            // Update wfifo_cnt cleanly for simultaneous AW push and W-last pop
            case ({aw_fire, (w_fire && s_wlast)})
                2'b10:   wfifo_cnt <= wfifo_cnt + 3'd1;
                2'b01:   wfifo_cnt <= wfifo_cnt - 3'd1;
                default: ;
            endcase

            // -----------------------------------------------------------------
            // Downstream Issue & Completion FSM
            // -----------------------------------------------------------------
            case (state)
                ST_IDLE: begin
                    if (pick_valid) begin
                        act_slot  <= pick_idx;
                        act_is_64 <= (q_size[pick_idx] == 3'd3);
                        act_beat  <= 3'd0;
                        act_half  <= 1'b0;

                        // Update shadow open-page table & telemetry
                        shadow_open[q_addr[pick_idx][10:8]] <= 1'b1;
                        shadow_row[q_addr[pick_idx][10:8]]  <= q_addr[pick_idx][27:12];
                        if (pick_is_hit) stat_row_hits   <= stat_row_hits + 16'd1;
                        else             stat_row_misses <= stat_row_misses + 16'd1;
                        if (pick_reordered) stat_reorders <= stat_reorders + 16'd1;

                        if (q_is_wr[pick_idx]) begin
                            m_awid    <= q_id[pick_idx];
                            m_awaddr  <= q_addr[pick_idx];
                            m_awlen   <= pick_m_len;
                            m_awsize  <= pick_m_size;
                            m_awburst <= q_burst[pick_idx];
                            m_awvalid <= 1'b1;
                            state     <= ST_WR_AW;
                        end else begin
                            m_arid    <= q_id[pick_idx];
                            m_araddr  <= q_addr[pick_idx];
                            m_arlen   <= pick_m_len;
                            m_arsize  <= pick_m_size;
                            m_arburst <= q_burst[pick_idx];
                            m_arvalid <= 1'b1;
                            state     <= ST_RD_AR;
                        end
                    end
                end

                ST_WR_AW: begin
                    if (m_awvalid && m_awready) begin
                        m_awvalid <= 1'b0;
                        // Prime first 32-bit W beat
                        m_wdata   <= act_is_64 ? q_wdata[act_slot][0][31:0]
                                               : (q_addr[act_slot][2] ? q_wdata[act_slot][0][63:32] : q_wdata[act_slot][0][31:0]);
                        m_wstrb   <= act_is_64 ? q_wstrb[act_slot][0][3:0]
                                               : (q_addr[act_slot][2] ? q_wstrb[act_slot][0][7:4] : q_wstrb[act_slot][0][3:0]);
                        m_wlast   <= (!act_is_64) && (q_len[act_slot] == 8'd0);
                        m_wvalid  <= 1'b1;
                        state     <= ST_WR_DATA;
                    end
                end

                ST_WR_DATA: begin
                    if (m_wvalid && m_wready) begin
                        if (m_wlast) begin
                            m_wvalid <= 1'b0;
                            m_wlast  <= 1'b0;
                            state    <= ST_WR_B;
                        end else if (act_is_64) begin
                            if (!act_half) begin
                                // Move to high 32b half of same 64b beat
                                act_half <= 1'b1;
                                m_wdata  <= q_wdata[act_slot][act_beat][63:32];
                                m_wstrb  <= q_wstrb[act_slot][act_beat][7:4];
                                m_wlast  <= (act_beat == q_len[act_slot][2:0]);
                            end else begin
                                // Advance to low 32b half of next 64b beat
                                act_half <= 1'b0;
                                act_beat <= act_beat + 3'd1;
                                m_wdata  <= q_wdata[act_slot][act_beat + 3'd1][31:0];
                                m_wstrb  <= q_wstrb[act_slot][act_beat + 3'd1][3:0];
                                m_wlast  <= 1'b0;
                            end
                        end else begin
                            // Narrow <=32b burst advance
                            act_beat <= act_beat + 3'd1;
                            m_wdata  <= q_addr[act_slot][2]
                                        ? q_wdata[act_slot][act_beat + 3'd1][63:32]
                                        : q_wdata[act_slot][act_beat + 3'd1][31:0];
                            m_wstrb  <= q_addr[act_slot][2]
                                        ? q_wstrb[act_slot][act_beat + 3'd1][7:4]
                                        : q_wstrb[act_slot][act_beat + 3'd1][3:0];
                            m_wlast  <= ((act_beat + 3'd1) == q_len[act_slot][2:0]);
                        end
                    end
                end

                ST_WR_B: begin
                    if (m_bvalid && m_bready) begin
                        s_bid            <= q_id[act_slot];
                        s_bresp          <= m_bresp;
                        s_bvalid         <= 1'b1;
                        q_valid[act_slot]<= 1'b0;
                        state            <= ST_IDLE;
                    end
                end

                ST_RD_AR: begin
                    if (m_arvalid && m_arready) begin
                        m_arvalid <= 1'b0;
                        act_half  <= 1'b0;
                        state     <= ST_RD_DATA;
                    end
                end

                ST_RD_DATA: begin
                    if (m_rvalid && m_rready) begin
                        if (act_is_64) begin
                            if (!act_half) begin
                                rd_lo_buf  <= m_rdata;
                                rd_lo_resp <= m_rresp;
                                act_half   <= 1'b1;
                            end else begin
                                s_rid    <= q_id[act_slot];
                                s_rdata  <= {m_rdata, rd_lo_buf};
                                s_rresp  <= (m_rresp != 2'b00) ? m_rresp : rd_lo_resp;
                                s_rlast  <= m_rlast;
                                s_rvalid <= 1'b1;
                                act_half <= 1'b0;
                                if (m_rlast) begin
                                    q_valid[act_slot] <= 1'b0;
                                    state             <= ST_IDLE;
                                end
                            end
                        end else begin
                            s_rid    <= q_id[act_slot];
                            s_rdata  <= q_addr[act_slot][2] ? {m_rdata, 32'd0} : {32'd0, m_rdata};
                            s_rresp  <= m_rresp;
                            s_rlast  <= m_rlast;
                            s_rvalid <= 1'b1;
                            if (m_rlast) begin
                                q_valid[act_slot] <= 1'b0;
                                state             <= ST_IDLE;
                            end
                        end
                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
