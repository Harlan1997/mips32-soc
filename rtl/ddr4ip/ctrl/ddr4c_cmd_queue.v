`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_cmd_queue
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : CAM Command Queue with Strict Hazard Matrix, FR-FCFS, R/W Batching,
//           and Starvation Aging
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_cmd_queue #(
    parameter CMD_Q_DEPTH = 8,
    parameter AXI_ID_W    = 4,
    parameter AXI_ADDR_W  = 32,
    parameter DQ_WIDTH    = 32,
    parameter NUM_RANKS   = 1,
    parameter BG_WIDTH    = 2,
    parameter BA_WIDTH    = 2,
    parameter ROW_WIDTH   = 16,
    parameter COL_WIDTH   = 10,
    parameter TAG_W       = 4,
    parameter TOT_BANKS   = NUM_RANKS * (1 << BG_WIDTH) * (1 << BA_WIDTH)
) (
    input  wire                             clk,
    input  wire                             rst_n,

    // Enqueue Interface
    input  wire                             push_valid,
    output wire                             push_ready,
    input  wire                             push_is_write,
    input  wire                             push_is_bc4,
    input  wire                             push_is_scrub,
    input  wire                             push_is_rmw_rd,
    input  wire                             push_rank,
    input  wire [BG_WIDTH-1:0]              push_bg,
    input  wire [BA_WIDTH-1:0]              push_bank,
    input  wire [ROW_WIDTH-1:0]             push_row,
    input  wire [COL_WIDTH-1:0]             push_col,
    input  wire [AXI_ADDR_W-1:0]            push_addr,
    input  wire [1:0]                       push_port_id,
    input  wire [AXI_ID_W-1:0]              push_axi_id,
    input  wire [TAG_W-1:0]                 push_rd_tag,
    input  wire [8*DQ_WIDTH-1:0]            push_wdata,
    input  wire [DQ_WIDTH-1:0]              push_wstrb,

    // Scheduler Enable & Config
    input  wire                             sched_enable,
    input  wire                             cfg_auto_precharge,
    input  wire [1:0]                       cfg_page_policy,
    input  wire [7:0]                       cfg_age_limit,
    input  wire [7:0]                       cfg_rw_batch_limit,

    // Bank & Timing Status
    input  wire [TOT_BANKS-1:0]             bank_open,
    input  wire [TOT_BANKS*ROW_WIDTH-1:0]   open_row,
    input  wire [TOT_BANKS-1:0]             can_act,
    input  wire [TOT_BANKS-1:0]             can_pre,
    input  wire [TOT_BANKS-1:0]             can_rd,
    input  wire [TOT_BANKS-1:0]             can_wr,
    input  wire [TOT_BANKS-1:0]             can_auto_pre,

    // Scheduled Command Output
    output reg                              cmd_valid,
    output reg  [3:0]                       cmd_type,
    output reg                              cmd_rank,
    output reg  [BG_WIDTH-1:0]              cmd_bg,
    output reg  [BA_WIDTH-1:0]              cmd_bank,
    output reg  [ROW_WIDTH-1:0]             cmd_row,
    output reg  [COL_WIDTH-1:0]             cmd_col,
    output reg                              cmd_is_bc4,
    output reg                              cmd_is_scrub,
    output reg                              cmd_is_rmw_rd,
    output reg  [TAG_W-1:0]                 cmd_rd_tag,
    output reg  [AXI_ADDR_W-1:0]            cmd_addr,
    output reg  [8*DQ_WIDTH-1:0]            cmd_wdata,
    output reg  [DQ_WIDTH-1:0]              cmd_wstrb,

    // Status & Performance Pulses
    output wire                             q_empty,
    output wire                             perf_hit_pulse,
    output wire                             perf_miss_pulse,
    output wire                             perf_rd_pulse,
    output wire                             perf_wr_pulse
);

    localparam [3:0] CMD_NOP = 4'd0;
    localparam [3:0] CMD_ACT = 4'd1;
    localparam [3:0] CMD_PRE = 4'd2;
    localparam [3:0] CMD_RD  = 4'd4;
    localparam [3:0] CMD_RDA = 4'd5;
    localparam [3:0] CMD_WR  = 4'd6;
    localparam [3:0] CMD_WRA = 4'd7;

    localparam BANKS_PER_RANK = (1 << BG_WIDTH) * (1 << BA_WIDTH);
    localparam PTR_W = (CMD_Q_DEPTH <= 4) ? 2 : ((CMD_Q_DEPTH <= 8) ? 3 : 4);

    //--------------------------------------------------------------------------
    // CAM Storage Arrays
    //--------------------------------------------------------------------------
    reg [CMD_Q_DEPTH-1:0]  e_valid;
    reg [CMD_Q_DEPTH-1:0]  e_is_write;
    reg [CMD_Q_DEPTH-1:0]  e_is_bc4;
    reg [CMD_Q_DEPTH-1:0]  e_is_scrub;
    reg [CMD_Q_DEPTH-1:0]  e_is_rmw_rd;
    reg [CMD_Q_DEPTH-1:0]  e_rank;
    reg [CMD_Q_DEPTH-1:0]  e_had_miss;
    reg [BG_WIDTH-1:0]     e_bg      [0:CMD_Q_DEPTH-1];
    reg [BA_WIDTH-1:0]     e_bank    [0:CMD_Q_DEPTH-1];
    reg [ROW_WIDTH-1:0]    e_row     [0:CMD_Q_DEPTH-1];
    reg [COL_WIDTH-1:0]    e_col     [0:CMD_Q_DEPTH-1];
    reg [AXI_ADDR_W-1:0]   e_addr    [0:CMD_Q_DEPTH-1];
    reg [1:0]              e_port_id [0:CMD_Q_DEPTH-1];
    reg [AXI_ID_W-1:0]     e_axi_id  [0:CMD_Q_DEPTH-1];
    reg [TAG_W-1:0]        e_rd_tag  [0:CMD_Q_DEPTH-1];
    reg [7:0]              e_age     [0:CMD_Q_DEPTH-1];
    reg [8*DQ_WIDTH-1:0]   e_wdata   [0:CMD_Q_DEPTH-1];
    reg [DQ_WIDTH-1:0]     e_wstrb   [0:CMD_Q_DEPTH-1];

    // Age matrix: older[i][j] = 1 iff entry j was allocated before entry i and is valid
    reg [CMD_Q_DEPTH-1:0]  older     [0:CMD_Q_DEPTH-1];

    // R/W batching state
    reg                    wr_mode;
    reg [7:0]              batch_cnt;

    assign q_empty    = (e_valid == {CMD_Q_DEPTH{1'b0}});
    assign push_ready = !(&e_valid);

    function [PTR_W-1:0] int_to_ptr;
        /* verilator lint_off UNUSEDSIGNAL */
        input [31:0] val;
        /* verilator lint_on UNUSEDSIGNAL */
        begin
            int_to_ptr = val[PTR_W-1:0];
        end
    endfunction

    // Find lowest free slot for allocation
    reg [PTR_W-1:0] alloc_idx;
    integer a_i;
    always @(*) begin
        alloc_idx = {PTR_W{1'b0}};
        for (a_i = CMD_Q_DEPTH - 1; a_i >= 0; a_i = a_i - 1) begin
            if (!e_valid[a_i]) begin
                alloc_idx = int_to_ptr(a_i & 32'hFFFF_FFFF);
            end
        end
    end

    //--------------------------------------------------------------------------
    // Per-Entry Hazard, Bank State & Eligibility Evaluation
    //--------------------------------------------------------------------------
    reg [CMD_Q_DEPTH-1:0] e_hazard;
    reg [CMD_Q_DEPTH-1:0] e_row_hit;
    reg [CMD_Q_DEPTH-1:0] e_cas_rdy;
    reg [CMD_Q_DEPTH-1:0] e_act_rdy;
    reg [CMD_Q_DEPTH-1:0] e_pre_rdy;
    reg [CMD_Q_DEPTH-1:0] e_aged;
    reg [CMD_Q_DEPTH-1:0] e_can_ap;
    reg [CMD_Q_DEPTH-1:0] e_other_hit_same_row;
    reg [CMD_Q_DEPTH-1:0] e_other_hit_same_bank;

    integer i, j, fb_i, fb_j;

    always @(*) begin
        fb_i                  = 0;
        fb_j                  = 0;
        e_hazard              = {CMD_Q_DEPTH{1'b0}};
        e_row_hit             = {CMD_Q_DEPTH{1'b0}};
        e_cas_rdy             = {CMD_Q_DEPTH{1'b0}};
        e_act_rdy             = {CMD_Q_DEPTH{1'b0}};
        e_pre_rdy             = {CMD_Q_DEPTH{1'b0}};
        e_aged                = {CMD_Q_DEPTH{1'b0}};
        e_can_ap              = {CMD_Q_DEPTH{1'b0}};
        e_other_hit_same_row  = {CMD_Q_DEPTH{1'b0}};
        e_other_hit_same_bank = {CMD_Q_DEPTH{1'b0}};

        for (i = 0; i < CMD_Q_DEPTH; i = i + 1) begin
            fb_i = ((NUM_RANKS > 1) ? (e_rank[i] * BANKS_PER_RANK) : 0) +
                   {{(32-BG_WIDTH-BA_WIDTH){1'b0}}, e_bg[i], e_bank[i]};

            for (j = 0; j < CMD_Q_DEPTH; j = j + 1) begin
                if (i != j && e_valid[j]) begin
                    // Hazard against older entry: same BL8 line OR same port+ID
                    if (older[i][j]) begin
                        if ((e_rank[i] == e_rank[j]) &&
                            (e_bg[i]   == e_bg[j])   &&
                            (e_bank[i] == e_bank[j]) &&
                            (e_row[i]  == e_row[j])  &&
                            (e_col[i][COL_WIDTH-1:3] == e_col[j][COL_WIDTH-1:3])) begin
                            e_hazard[i] = 1'b1;
                        end
                        if (!e_is_scrub[i] && !e_is_scrub[j] &&
                            (e_port_id[i] == e_port_id[j]) &&
                            (e_axi_id[i]  == e_axi_id[j])) begin
                            e_hazard[i] = 1'b1;
                        end
                    end

                    // Check if another entry hits the same open row
                    fb_j = ((NUM_RANKS > 1) ? (e_rank[j] * BANKS_PER_RANK) : 0) +
                           {{(32-BG_WIDTH-BA_WIDTH){1'b0}}, e_bg[j], e_bank[j]};
                    if (fb_i == fb_j) begin
                        if (e_row[i] == e_row[j]) begin
                            e_other_hit_same_row[i] = 1'b1;
                        end
                        if (bank_open[fb_i] && (open_row[fb_i*ROW_WIDTH +: ROW_WIDTH] == e_row[j])) begin
                            e_other_hit_same_bank[i] = 1'b1;
                        end
                    end
                end
            end

            e_row_hit[i] = e_valid[i] && bank_open[fb_i] &&
                           (open_row[fb_i*ROW_WIDTH +: ROW_WIDTH] == e_row[i]);
            e_aged[i]    = e_valid[i] && (e_age[i] >= cfg_age_limit);
            e_can_ap[i]  = can_auto_pre[fb_i];

            e_cas_rdy[i] = e_valid[i] && !e_hazard[i] && e_row_hit[i] &&
                           (e_is_write[i] ? can_wr[fb_i] : can_rd[fb_i]);
            e_act_rdy[i] = e_valid[i] && !e_hazard[i] && !bank_open[fb_i] &&
                           can_act[fb_i];
            e_pre_rdy[i] = e_valid[i] && !e_hazard[i] && bank_open[fb_i] &&
                           (open_row[fb_i*ROW_WIDTH +: ROW_WIDTH] != e_row[i]) &&
                           can_pre[fb_i] &&
                           (!e_other_hit_same_bank[i] || e_aged[i]);
        end
    end

    //--------------------------------------------------------------------------
    // FR-FCFS Selection with R/W Batching & Aging
    //--------------------------------------------------------------------------
    reg [CMD_Q_DEPTH-1:0] grp_aged_cas;
    reg [CMD_Q_DEPTH-1:0] grp_dir_cas;
    reg [CMD_Q_DEPTH-1:0] grp_opp_cas;
    reg [CMD_Q_DEPTH-1:0] grp_aged_act;
    reg [CMD_Q_DEPTH-1:0] grp_aged_pre;
    reg [CMD_Q_DEPTH-1:0] grp_dir_act;
    reg [CMD_Q_DEPTH-1:0] grp_dir_pre;
    reg [CMD_Q_DEPTH-1:0] grp_any_act;
    reg [CMD_Q_DEPTH-1:0] grp_any_pre;

    reg [CMD_Q_DEPTH-1:0] sel_mask;
    reg                   sel_found;
    reg [PTR_W-1:0]       sel_idx;
    reg [3:0]             sel_cmd;
    reg                   sel_is_pop;
    reg                   sel_is_act;
    reg [7:0]             best_age;
    reg                   have_one;
    reg                   use_ap;
    integer               k;

    always @(*) begin
        for (i = 0; i < CMD_Q_DEPTH; i = i + 1) begin
            grp_aged_cas[i] = e_cas_rdy[i] && e_aged[i];
            grp_dir_cas[i]  = e_cas_rdy[i] && (e_is_write[i] == wr_mode);
            grp_opp_cas[i]  = e_cas_rdy[i] && (e_is_write[i] != wr_mode);
            grp_aged_act[i] = e_act_rdy[i] && e_aged[i];
            grp_aged_pre[i] = e_pre_rdy[i] && e_aged[i];
            grp_dir_act[i]  = e_act_rdy[i] && (e_is_write[i] == wr_mode);
            grp_dir_pre[i]  = e_pre_rdy[i] && (e_is_write[i] == wr_mode);
            grp_any_act[i]  = e_act_rdy[i];
            grp_any_pre[i]  = e_pre_rdy[i];
        end

        sel_mask   = {CMD_Q_DEPTH{1'b0}};
        sel_found  = 1'b0;
        sel_idx    = {PTR_W{1'b0}};
        sel_cmd    = CMD_NOP;
        sel_is_pop = 1'b0;
        sel_is_act = 1'b0;
        use_ap     = 1'b0;
        best_age   = 8'd0;
        have_one   = 1'b0;

        if (sched_enable) begin
            if (|grp_aged_cas) begin
                sel_found  = 1'b1;
                sel_mask   = grp_aged_cas;
                sel_is_pop = 1'b1;
            end else if (|grp_dir_cas) begin
                sel_found  = 1'b1;
                sel_mask   = grp_dir_cas;
                sel_is_pop = 1'b1;
            end else if (|grp_opp_cas) begin
                sel_found  = 1'b1;
                sel_mask   = grp_opp_cas;
                sel_is_pop = 1'b1;
            end else if (|grp_aged_act) begin
                sel_found  = 1'b1;
                sel_mask   = grp_aged_act;
                sel_cmd    = CMD_ACT;
                sel_is_act = 1'b1;
            end else if (|grp_aged_pre) begin
                sel_found  = 1'b1;
                sel_mask   = grp_aged_pre;
                sel_cmd    = CMD_PRE;
            end else if (|grp_dir_act) begin
                sel_found  = 1'b1;
                sel_mask   = grp_dir_act;
                sel_cmd    = CMD_ACT;
                sel_is_act = 1'b1;
            end else if (|grp_dir_pre) begin
                sel_found  = 1'b1;
                sel_mask   = grp_dir_pre;
                sel_cmd    = CMD_PRE;
            end else if (|grp_any_act) begin
                sel_found  = 1'b1;
                sel_mask   = grp_any_act;
                sel_cmd    = CMD_ACT;
                sel_is_act = 1'b1;
            end else if (|grp_any_pre) begin
                sel_found  = 1'b1;
                sel_mask   = grp_any_pre;
                sel_cmd    = CMD_PRE;
            end

            // Pick oldest entry among selected priority group (inline for @* sensitivity)
            for (k = 0; k < CMD_Q_DEPTH; k = k + 1) begin
                if (sel_mask[k]) begin
                    if (!have_one || (e_age[k] > best_age)) begin
                        sel_idx  = int_to_ptr(k & 32'hFFFF_FFFF);
                        best_age = e_age[k];
                        have_one = 1'b1;
                    end
                end
            end

            if (sel_is_pop) begin
                use_ap = e_can_ap[sel_idx] &&
                         (cfg_auto_precharge ||
                          (cfg_page_policy == 2'd1) ||
                          ((cfg_page_policy == 2'd2) && !e_other_hit_same_row[sel_idx]));
                if (e_is_write[sel_idx]) begin
                    sel_cmd = use_ap ? CMD_WRA : CMD_WR;
                end else begin
                    sel_cmd = use_ap ? CMD_RDA : CMD_RD;
                end
            end
        end

        cmd_valid     = sel_found;
        cmd_type      = sel_cmd;
        cmd_rank      = e_rank[sel_idx];
        cmd_bg        = e_bg[sel_idx];
        cmd_bank      = e_bank[sel_idx];
        cmd_row       = e_row[sel_idx];
        cmd_col       = e_col[sel_idx];
        cmd_is_bc4    = e_is_bc4[sel_idx];
        cmd_is_scrub  = e_is_scrub[sel_idx];
        cmd_is_rmw_rd = e_is_rmw_rd[sel_idx];
        cmd_rd_tag    = e_rd_tag[sel_idx];
        cmd_addr      = e_addr[sel_idx];
        cmd_wdata     = e_wdata[sel_idx];
        cmd_wstrb     = e_wstrb[sel_idx];
    end

    assign perf_rd_pulse   = sel_is_pop && !e_is_write[sel_idx] && !e_is_scrub[sel_idx] && !e_is_rmw_rd[sel_idx];
    assign perf_wr_pulse   = sel_is_pop &&  e_is_write[sel_idx] && !e_is_scrub[sel_idx];
    assign perf_hit_pulse  = sel_is_pop && !e_had_miss[sel_idx];
    assign perf_miss_pulse = sel_is_pop &&  e_had_miss[sel_idx];

    //--------------------------------------------------------------------------
    // Queue Update & R/W Direction Control
    //--------------------------------------------------------------------------
    wire has_rd_entries  = |(e_valid & ~e_is_write);
    wire has_wr_entries  = |(e_valid &  e_is_write);
    wire has_opp_entries = wr_mode ? has_rd_entries : has_wr_entries;
    wire has_cur_entries = wr_mode ? has_wr_entries : has_rd_entries;
    wire do_push         = push_valid && push_ready;

    always @(posedge clk) begin
        if (!rst_n) begin
            e_valid     <= {CMD_Q_DEPTH{1'b0}};
            e_is_write  <= {CMD_Q_DEPTH{1'b0}};
            e_is_bc4    <= {CMD_Q_DEPTH{1'b0}};
            e_is_scrub  <= {CMD_Q_DEPTH{1'b0}};
            e_is_rmw_rd <= {CMD_Q_DEPTH{1'b0}};
            e_rank      <= {CMD_Q_DEPTH{1'b0}};
            e_had_miss  <= {CMD_Q_DEPTH{1'b0}};
            wr_mode     <= 1'b0;
            batch_cnt   <= 8'd0;
            for (i = 0; i < CMD_Q_DEPTH; i = i + 1) begin
                e_bg[i]      <= {BG_WIDTH{1'b0}};
                e_bank[i]    <= {BA_WIDTH{1'b0}};
                e_row[i]     <= {ROW_WIDTH{1'b0}};
                e_col[i]     <= {COL_WIDTH{1'b0}};
                e_addr[i]    <= {AXI_ADDR_W{1'b0}};
                e_port_id[i] <= 2'd0;
                e_axi_id[i]  <= {AXI_ID_W{1'b0}};
                e_rd_tag[i]  <= {TAG_W{1'b0}};
                e_age[i]     <= 8'd0;
                e_wdata[i]   <= {(8*DQ_WIDTH){1'b0}};
                e_wstrb[i]   <= {DQ_WIDTH{1'b0}};
                older[i]     <= {CMD_Q_DEPTH{1'b0}};
            end
        end else begin
            // Age all valid entries
            for (i = 0; i < CMD_Q_DEPTH; i = i + 1) begin
                if (e_valid[i] && (e_age[i] != 8'hFF)) begin
                    e_age[i] <= e_age[i] + 8'd1;
                end
            end

            // Mark miss on ACT
            if (sel_is_act) begin
                e_had_miss[sel_idx] <= 1'b1;
            end

            // Pop on CAS (RD/RDA/WR/WRA)
            if (sel_is_pop) begin
                e_valid[sel_idx] <= 1'b0;
                for (i = 0; i < CMD_Q_DEPTH; i = i + 1) begin
                    older[i][sel_idx] <= 1'b0;
                end

                // Update R/W batch counter & direction
                if (e_is_write[sel_idx] == wr_mode) begin
                    if ((batch_cnt + 8'd1 >= cfg_rw_batch_limit) && has_opp_entries) begin
                        wr_mode   <= ~wr_mode;
                        batch_cnt <= 8'd0;
                    end else if (batch_cnt != 8'hFF) begin
                        batch_cnt <= batch_cnt + 8'd1;
                    end
                end else begin
                    wr_mode   <= e_is_write[sel_idx];
                    batch_cnt <= 8'd1;
                end
            end else if (!has_cur_entries && has_opp_entries) begin
                wr_mode   <= ~wr_mode;
                batch_cnt <= 8'd0;
            end

            // Push new entry
            if (do_push) begin
                e_valid[alloc_idx]     <= 1'b1;
                e_is_write[alloc_idx]  <= push_is_write;
                e_is_bc4[alloc_idx]    <= push_is_bc4;
                e_is_scrub[alloc_idx]  <= push_is_scrub;
                e_is_rmw_rd[alloc_idx] <= push_is_rmw_rd;
                e_rank[alloc_idx]      <= push_rank;
                e_had_miss[alloc_idx]  <= 1'b0;
                e_bg[alloc_idx]        <= push_bg;
                e_bank[alloc_idx]      <= push_bank;
                e_row[alloc_idx]       <= push_row;
                e_col[alloc_idx]       <= push_col;
                e_addr[alloc_idx]      <= push_addr;
                e_port_id[alloc_idx]   <= push_port_id;
                e_axi_id[alloc_idx]    <= push_axi_id;
                e_rd_tag[alloc_idx]    <= push_rd_tag;
                e_age[alloc_idx]       <= 8'd0;
                e_wdata[alloc_idx]     <= push_wdata;
                e_wstrb[alloc_idx]     <= push_wstrb;

                // All currently valid entries (except one popped this cycle) are older
                for (j = 0; j < CMD_Q_DEPTH; j = j + 1) begin
                    if ({{(32-PTR_W){1'b0}}, alloc_idx} == (j & 32'hFFFF_FFFF)) begin
                        older[alloc_idx][j] <= 1'b0;
                    end else if (sel_is_pop && ({{(32-PTR_W){1'b0}}, sel_idx} == (j & 32'hFFFF_FFFF))) begin
                        older[alloc_idx][j] <= 1'b0;
                    end else begin
                        older[alloc_idx][j] <= e_valid[j];
                    end
                    older[j][alloc_idx] <= 1'b0;
                end
            end
        end
    end

endmodule
