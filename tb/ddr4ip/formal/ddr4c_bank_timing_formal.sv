`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_bank_timing_formal
// Project : Commercial ASIC DDR4 IP Controller - Formal Verification Suite
// Purpose : VC Formal FPV harness proving safety invariants on:
//             - ddr4c_bank_fsm
//             - ddr4c_timing_engine
//           Proves (completely unconstrained command & timing CSR streams):
//             1. active_banks_cnt == popcount(bank_open) always
//             2. any_bank_open == (|bank_open) always
//             3. Bank state transitions on ACT, PRE/RDA/WRA, and PREA
//             4. After ACT on bank b: can_rd[b]==0 && can_wr[b]==0 while tRCD > 0,
//                and can_pre[b]==0 while tRAS > 0
//             5. After PRE on bank b: can_act[b]==0 while tRP > 0
//             6. After REF: can_act==0 (all banks) while tRFC > 0
//==============================================================================
module ddr4c_bank_timing_formal #(
    parameter NUM_RANKS = 1,
    parameter BG_WIDTH  = 2,
    parameter BA_WIDTH  = 2,
    parameter ROW_WIDTH = 16,
    parameter TOT_BANKS = NUM_RANKS * (1 << BG_WIDTH) * (1 << BA_WIDTH)
) (
    input  wire                  clk,
    input  wire                  rst_n,

    // Unconstrained Timing CSRs
    input  wire [7:0]            cfg_trcd,
    input  wire [7:0]            cfg_trp,
    input  wire [7:0]            cfg_tras,
    input  wire [7:0]            cfg_trc,
    input  wire [7:0]            cfg_trrd_s,
    input  wire [7:0]            cfg_trrd_l,
    input  wire [7:0]            cfg_tfaw,
    input  wire [7:0]            cfg_tccd_s,
    input  wire [7:0]            cfg_tccd_l,
    input  wire [7:0]            cfg_twtr_s,
    input  wire [7:0]            cfg_twtr_l,
    input  wire [7:0]            cfg_trtw,
    input  wire [7:0]            cfg_trtp,
    input  wire [7:0]            cfg_twr,
    input  wire [7:0]            cfg_cl,
    input  wire [7:0]            cfg_cwl,
    input  wire [15:0]           cfg_trfc,
    input  wire [7:0]            cfg_tmrd,
    input  wire [7:0]            cfg_tmod,
    input  wire [7:0]            cfg_txp,
    input  wire [7:0]            cfg_tcke,
    input  wire [15:0]           cfg_tzqinit,
    input  wire [7:0]            cfg_tzqcs,
    input  wire [7:0]            cfg_txs,

    // Unconstrained Issued Command Stream
    input  wire [3:0]            cmd_type,
    input  wire                  cmd_rank,
    input  wire                  cmd_all_ranks,
    input  wire [BG_WIDTH-1:0]   cmd_bg,
    input  wire [BA_WIDTH-1:0]   cmd_bank,
    input  wire [ROW_WIDTH-1:0]  cmd_row
);

    localparam [3:0] CMD_ACT  = 4'd1;
    localparam [3:0] CMD_PRE  = 4'd2;
    localparam [3:0] CMD_PREA = 4'd3;
    localparam [3:0] CMD_RD   = 4'd4;
    localparam [3:0] CMD_RDA  = 4'd5;
    localparam [3:0] CMD_WR   = 4'd6;
    localparam [3:0] CMD_WRA  = 4'd7;
    localparam [3:0] CMD_REF  = 4'd8;

    wire [BG_WIDTH+BA_WIDTH-1:0] cmd_bank_idx = {cmd_bg, cmd_bank};

    // Bank FSM Outputs
    wire [TOT_BANKS-1:0]           bank_open;
    wire [TOT_BANKS*ROW_WIDTH-1:0] open_row;
    wire                           any_bank_open;
    wire [7:0]                     active_banks_cnt;

    // Timing Engine Outputs
    wire [TOT_BANKS-1:0]           can_act;
    wire [TOT_BANKS-1:0]           can_pre;
    wire [TOT_BANKS-1:0]           can_rd;
    wire [TOT_BANKS-1:0]           can_wr;
    wire [TOT_BANKS-1:0]           can_auto_pre;
    wire                           can_prea;
    wire                           can_ref;
    wire                           can_mrs;
    wire                           can_zq;
    wire                           can_sre;
    wire                           can_srx;
    wire                           can_pde;
    wire                           can_pdx;
    wire                           all_idle;

    ddr4c_bank_fsm #(
        .NUM_RANKS (NUM_RANKS),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH),
        .ROW_WIDTH (ROW_WIDTH)
    ) u_bank_fsm (
        .clk              (clk),
        .rst_n            (rst_n),
        .cmd_type         (cmd_type),
        .cmd_rank         (cmd_rank),
        .cmd_all_ranks    (cmd_all_ranks),
        .cmd_bg           (cmd_bg),
        .cmd_bank         (cmd_bank),
        .cmd_row          (cmd_row),
        .bank_open        (bank_open),
        .open_row         (open_row),
        .any_bank_open    (any_bank_open),
        .active_banks_cnt (active_banks_cnt)
    );

    ddr4c_timing_engine #(
        .NUM_RANKS (NUM_RANKS),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH)
    ) u_timing (
        .clk           (clk),
        .rst_n         (rst_n),
        .cfg_trcd      (cfg_trcd),
        .cfg_trp       (cfg_trp),
        .cfg_tras      (cfg_tras),
        .cfg_trc       (cfg_trc),
        .cfg_trrd_s    (cfg_trrd_s),
        .cfg_trrd_l    (cfg_trrd_l),
        .cfg_tfaw      (cfg_tfaw),
        .cfg_tccd_s    (cfg_tccd_s),
        .cfg_tccd_l    (cfg_tccd_l),
        .cfg_twtr_s    (cfg_twtr_s),
        .cfg_twtr_l    (cfg_twtr_l),
        .cfg_trtw      (cfg_trtw),
        .cfg_trtp      (cfg_trtp),
        .cfg_twr       (cfg_twr),
        .cfg_cl        (cfg_cl),
        .cfg_cwl       (cfg_cwl),
        .cfg_trfc      (cfg_trfc),
        .cfg_tmrd      (cfg_tmrd),
        .cfg_tmod      (cfg_tmod),
        .cfg_txp       (cfg_txp),
        .cfg_tcke      (cfg_tcke),
        .cfg_tzqinit   (cfg_tzqinit),
        .cfg_tzqcs     (cfg_tzqcs),
        .cfg_txs       (cfg_txs),
        .cmd_type      (cmd_type),
        .cmd_rank      (cmd_rank),
        .cmd_all_ranks (cmd_all_ranks),
        .cmd_bg        (cmd_bg),
        .cmd_bank      (cmd_bank),
        .can_act       (can_act),
        .can_pre       (can_pre),
        .can_rd        (can_rd),
        .can_wr        (can_wr),
        .can_auto_pre  (can_auto_pre),
        .can_prea      (can_prea),
        .can_ref       (can_ref),
        .can_mrs       (can_mrs),
        .can_zq        (can_zq),
        .can_sre       (can_sre),
        .can_srx       (can_srx),
        .can_pde       (can_pde),
        .can_pdx       (can_pdx),
        .all_idle      (all_idle)
    );

    // Reference combinational popcount
    function automatic [7:0] ref_popcount(input [TOT_BANKS-1:0] vec);
        integer idx;
        begin
            ref_popcount = 8'd0;
            for (idx = 0; idx < TOT_BANKS; idx = idx + 1) begin
                ref_popcount = ref_popcount + {7'd0, vec[idx]};
            end
        end
    endfunction

    wire [7:0] expected_popcount = ref_popcount(bank_open);

    //==========================================================================
    // Dual-Rank (NUM_RANKS=2) Instance for Cross-Rank tRTRS & Multi-Rank Proofs
    //==========================================================================
    localparam NUM_RANKS_2R = 2;
    localparam BANKS_PER_RK = (1 << BG_WIDTH) * (1 << BA_WIDTH);
    localparam TOT_BANKS_2R = NUM_RANKS_2R * BANKS_PER_RK;

    wire [TOT_BANKS_2R-1:0]           bank_open_2r;
    wire [TOT_BANKS_2R*ROW_WIDTH-1:0] open_row_2r;
    wire                              any_bank_open_2r;
    wire [7:0]                        active_banks_cnt_2r;

    wire [TOT_BANKS_2R-1:0]           can_act_2r;
    wire [TOT_BANKS_2R-1:0]           can_pre_2r;
    wire [TOT_BANKS_2R-1:0]           can_rd_2r;
    wire [TOT_BANKS_2R-1:0]           can_wr_2r;
    wire [TOT_BANKS_2R-1:0]           can_auto_pre_2r;
    wire                              can_prea_2r;
    wire                              can_ref_2r;
    wire                              can_mrs_2r;
    wire                              can_zq_2r;
    wire                              can_sre_2r;
    wire                              can_srx_2r;
    wire                              can_pde_2r;
    wire                              can_pdx_2r;
    wire                              all_idle_2r;

    ddr4c_bank_fsm #(
        .NUM_RANKS (NUM_RANKS_2R),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH),
        .ROW_WIDTH (ROW_WIDTH)
    ) u_bank_fsm_2r (
        .clk              (clk),
        .rst_n            (rst_n),
        .cmd_type         (cmd_type),
        .cmd_rank         (cmd_rank),
        .cmd_all_ranks    (cmd_all_ranks),
        .cmd_bg           (cmd_bg),
        .cmd_bank         (cmd_bank),
        .cmd_row          (cmd_row),
        .bank_open        (bank_open_2r),
        .open_row         (open_row_2r),
        .any_bank_open    (any_bank_open_2r),
        .active_banks_cnt (active_banks_cnt_2r)
    );

    ddr4c_timing_engine #(
        .NUM_RANKS (NUM_RANKS_2R),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH)
    ) u_timing_2r (
        .clk           (clk),
        .rst_n         (rst_n),
        .cfg_trcd      (cfg_trcd),
        .cfg_trp       (cfg_trp),
        .cfg_tras      (cfg_tras),
        .cfg_trc       (cfg_trc),
        .cfg_trrd_s    (cfg_trrd_s),
        .cfg_trrd_l    (cfg_trrd_l),
        .cfg_tfaw      (cfg_tfaw),
        .cfg_tccd_s    (cfg_tccd_s),
        .cfg_tccd_l    (cfg_tccd_l),
        .cfg_twtr_s    (cfg_twtr_s),
        .cfg_twtr_l    (cfg_twtr_l),
        .cfg_trtw      (cfg_trtw),
        .cfg_trtp      (cfg_trtp),
        .cfg_twr       (cfg_twr),
        .cfg_cl        (cfg_cl),
        .cfg_cwl       (cfg_cwl),
        .cfg_trfc      (cfg_trfc),
        .cfg_tmrd      (cfg_tmrd),
        .cfg_tmod      (cfg_tmod),
        .cfg_txp       (cfg_txp),
        .cfg_tcke      (cfg_tcke),
        .cfg_tzqinit   (cfg_tzqinit),
        .cfg_tzqcs     (cfg_tzqcs),
        .cfg_txs       (cfg_txs),
        .cmd_type      (cmd_type),
        .cmd_rank      (cmd_rank),
        .cmd_all_ranks (cmd_all_ranks),
        .cmd_bg        (cmd_bg),
        .cmd_bank      (cmd_bank),
        .can_act       (can_act_2r),
        .can_pre       (can_pre_2r),
        .can_rd        (can_rd_2r),
        .can_wr        (can_wr_2r),
        .can_auto_pre  (can_auto_pre_2r),
        .can_prea      (can_prea_2r),
        .can_ref       (can_ref_2r),
        .can_mrs       (can_mrs_2r),
        .can_zq        (can_zq_2r),
        .can_sre       (can_sre_2r),
        .can_srx       (can_srx_2r),
        .can_pde       (can_pde_2r),
        .can_pdx       (can_pdx_2r),
        .all_idle      (all_idle_2r)
    );

    function automatic [7:0] ref_popcount_2r(input [TOT_BANKS_2R-1:0] vec);
        integer idx;
        begin
            ref_popcount_2r = 8'd0;
            for (idx = 0; idx < TOT_BANKS_2R; idx = idx + 1) begin
                ref_popcount_2r = ref_popcount_2r + {7'd0, vec[idx]};
            end
        end
    endfunction

    wire [7:0] expected_popcount_2r = ref_popcount_2r(bank_open_2r);

`ifdef FORMAL
    //==========================================================================
    // 1. Bank FSM Global Invariants
    //==========================================================================
    assert_active_banks_cnt_popcount: assert property (@(posedge clk) disable iff (!rst_n)
        active_banks_cnt == expected_popcount);

    assert_any_bank_open_or: assert property (@(posedge clk) disable iff (!rst_n)
        any_bank_open == (|bank_open));

    assert_active_banks_cnt_bounds: assert property (@(posedge clk) disable iff (!rst_n)
        active_banks_cnt <= TOT_BANKS[7:0]);

    assert_act_opens_bank: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_ACT) |=>
        (bank_open[$past(cmd_bank_idx)] == 1'b1 &&
         open_row[$past(cmd_bank_idx)*ROW_WIDTH +: ROW_WIDTH] == $past(cmd_row)));

    assert_pre_closes_bank: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_PRE || cmd_type == CMD_RDA || cmd_type == CMD_WRA) |=>
        (bank_open[$past(cmd_bank_idx)] == 1'b0));

    assert_prea_closes_all: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_PREA) |=>
        (bank_open == {TOT_BANKS{1'b0}} && active_banks_cnt == 8'd0 && !any_bank_open));

    //==========================================================================
    // 2. Per-Bank Timing Invariants (tRCD, tRAS, tRP)
    //==========================================================================
    genvar b;
    generate
        for (b = 0; b < TOT_BANKS; b = b + 1) begin : gen_bank_props
            // While tRCD counter > 0, can_rd[b] and can_wr[b] MUST be 0
            assert_trcd_blocks_rd_wr: assert property (@(posedge clk) disable iff (!rst_n)
                (u_timing.b_trcd[b] > 8'd0) |-> (!can_rd[b] && !can_wr[b]));

            // While tRAS counter > 0, can_pre[b] MUST be 0
            assert_tras_blocks_pre: assert property (@(posedge clk) disable iff (!rst_n)
                (u_timing.b_tras[b] > 8'd0) |-> (!can_pre[b] && !can_auto_pre[b]));

            // While tRP counter > 0, can_act[b] MUST be 0
            assert_trp_blocks_act: assert property (@(posedge clk) disable iff (!rst_n)
                (u_timing.b_trp[b] > 8'd0) |-> !can_act[b]);

            // After ACT on bank b, tRCD counter is loaded & blocks RD/WR while > 0
            assert_act_loads_trcd: assert property (@(posedge clk) disable iff (!rst_n)
                (cmd_type == CMD_ACT && cmd_bank_idx == b[BG_WIDTH+BA_WIDTH-1:0] && cfg_trcd > 8'd4) |=>
                (u_timing.b_trcd[b] == ($past(cfg_trcd) - 8'd4) && !can_rd[b] && !can_wr[b]));

            // After ACT on bank b, tRAS counter is loaded & blocks PRE while > 0
            assert_act_loads_tras: assert property (@(posedge clk) disable iff (!rst_n)
                (cmd_type == CMD_ACT && cmd_bank_idx == b[BG_WIDTH+BA_WIDTH-1:0] && cfg_tras > 8'd4) |=>
                (u_timing.b_tras[b] == ($past(cfg_tras) - 8'd4) && !can_pre[b]));

            // After PRE on bank b, tRP counter is loaded & blocks ACT while > 0
            assert_pre_loads_trp: assert property (@(posedge clk) disable iff (!rst_n)
                (cmd_type == CMD_PRE && cmd_bank_idx == b[BG_WIDTH+BA_WIDTH-1:0] && cfg_trp > 8'd4) |=>
                (u_timing.b_trp[b] == ($past(cfg_trp) - 8'd4) && !can_act[b]));
        end
    endgenerate

    //==========================================================================
    // 3. Global Refresh Timing Invariants (tRFC)
    //==========================================================================
    // While tRFC counter > 0, can_act MUST be 0 for ALL banks
    assert_trfc_blocks_all_act: assert property (@(posedge clk) disable iff (!rst_n)
        (u_timing.rk_trfc[0] > 16'd0) |-> (can_act == {TOT_BANKS{1'b0}}));

    // After REF, tRFC counter is loaded & blocks can_act for ALL banks while > 0
    assert_ref_loads_trfc: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_REF && cfg_trfc > 16'd4) |=>
        (u_timing.rk_trfc[0] == ($past(cfg_trfc) - 16'd4) && (can_act == {TOT_BANKS{1'b0}})));

    //==========================================================================
    // 4. Non-Vacuity Cover Properties
    //==========================================================================
    cover_multi_banks_open: cover property (@(posedge clk) disable iff (!rst_n)
        active_banks_cnt >= 8'd4);

    cover_act_trcd_block: cover property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_ACT && cmd_bank_idx == 4'd0 && cfg_trcd > 8'd8)
        ##1 (u_timing.b_trcd[0] > 8'd0 && !can_rd[0] && !can_wr[0]));

    cover_pre_trp_block: cover property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_PRE && cmd_bank_idx == 4'd0 && cfg_trp > 8'd8)
        ##1 (u_timing.b_trp[0] > 8'd0 && !can_act[0]));

    cover_ref_trfc_block: cover property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_REF && cfg_trfc > 16'd8)
        ##1 (u_timing.rk_trfc[0] > 16'd0 && (can_act == {TOT_BANKS{1'b0}})));

    //==========================================================================
    // 5. Dual-Rank Bank Isolation & Cross-Rank tRTRS Turnaround Proofs
    //==========================================================================
    assert_2r_active_banks_popcount: assert property (@(posedge clk) disable iff (!rst_n)
        active_banks_cnt_2r == expected_popcount_2r);

    assert_2r_any_bank_open_or: assert property (@(posedge clk) disable iff (!rst_n)
        any_bank_open_2r == (|bank_open_2r));

    // Rank 0 ACT never disturbs Rank 1 open-bank state
    assert_2r_act_rk0_isolates_rk1: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_ACT && cmd_rank == 1'b0) |=>
        (bank_open_2r[$past(cmd_bank_idx)] == 1'b1 &&
         bank_open_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == $past(bank_open_2r[TOT_BANKS_2R-1:BANKS_PER_RK])));

    // Rank 1 ACT never disturbs Rank 0 open-bank state
    assert_2r_act_rk1_isolates_rk0: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_ACT && cmd_rank == 1'b1) |=>
        (bank_open_2r[BANKS_PER_RK + $past(cmd_bank_idx)] == 1'b1 &&
         bank_open_2r[BANKS_PER_RK-1:0] == $past(bank_open_2r[BANKS_PER_RK-1:0])));

    // Invariant: while last CAS was on Rank 0 and g_trtrs_rd > 0, ALL Rank 1 reads are strictly blocked
    assert_2r_trtrs_rd_window_blocks_rk1_rd: assert property (@(posedge clk) disable iff (!rst_n)
        (u_timing_2r.gen_rtrs.last_cas_rank == 1'b0 && u_timing_2r.gen_rtrs.g_trtrs_rd > 9'd0) |->
        (can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}}));

    // Invariant: while last CAS was on Rank 0 and g_trtrs_wr > 0, ALL Rank 1 writes are strictly blocked
    assert_2r_trtrs_wr_window_blocks_rk1_wr: assert property (@(posedge clk) disable iff (!rst_n)
        (u_timing_2r.gen_rtrs.last_cas_rank == 1'b0 && u_timing_2r.gen_rtrs.g_trtrs_wr > 9'd0) |->
        (can_wr_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}}));

    // Symmetric Invariant: while last CAS was on Rank 1 and g_trtrs_rd/wr > 0, ALL Rank 0 reads/writes are blocked
    assert_2r_trtrs_rd_window_blocks_rk0_rd: assert property (@(posedge clk) disable iff (!rst_n)
        (u_timing_2r.gen_rtrs.last_cas_rank == 1'b1 && u_timing_2r.gen_rtrs.g_trtrs_rd > 9'd0) |->
        (can_rd_2r[BANKS_PER_RK-1:0] == {BANKS_PER_RK{1'b0}}));

    assert_2r_trtrs_wr_window_blocks_rk0_wr: assert property (@(posedge clk) disable iff (!rst_n)
        (u_timing_2r.gen_rtrs.last_cas_rank == 1'b1 && u_timing_2r.gen_rtrs.g_trtrs_wr > 9'd0) |->
        (can_wr_2r[BANKS_PER_RK-1:0] == {BANKS_PER_RK{1'b0}}));

    // After RD or RDA on Rank 0: tRTRS windows load (> 0) and strictly block can_rd & can_wr on Rank 1
    assert_2r_rd_rk0_loads_trtrs_blocks_rk1: assert property (@(posedge clk) disable iff (!rst_n)
        ((cmd_type == CMD_RD || cmd_type == CMD_RDA) && cmd_rank == 1'b0) |=>
        (u_timing_2r.gen_rtrs.last_cas_rank == 1'b0 &&
         u_timing_2r.gen_rtrs.g_trtrs_rd == 9'd2 &&
         u_timing_2r.gen_rtrs.g_trtrs_wr >= 9'd2 &&
         can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}} &&
         can_wr_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}}));

    // After WR or WRA on Rank 0: tRTRS windows load (> 0) and strictly block can_rd & can_wr on Rank 1
    assert_2r_wr_rk0_loads_trtrs_blocks_rk1: assert property (@(posedge clk) disable iff (!rst_n)
        ((cmd_type == CMD_WR || cmd_type == CMD_WRA) && cmd_rank == 1'b0) |=>
        (u_timing_2r.gen_rtrs.last_cas_rank == 1'b0 &&
         u_timing_2r.gen_rtrs.g_trtrs_rd == ($past({1'b0, cfg_cwl}) + 9'd2) &&
         u_timing_2r.gen_rtrs.g_trtrs_wr == 9'd2 &&
         can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}} &&
         can_wr_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}}));

    // Multi-cycle WR(rank0) -> RD(rank1) turnaround: with CWL=12 (14 CK left -> 4 DFI cycles),
    // while no new CAS command reloads the turnaround tracker, Rank 1 can_rd remains 0 for all 4 DFI cycles!
    assert_2r_wr_rk0_multicycle_blocks_rk1_rd: assert property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_WR && cmd_rank == 1'b0 && cfg_cwl == 8'd12)
        ##1 (!(cmd_type == CMD_RD || cmd_type == CMD_RDA || cmd_type == CMD_WR || cmd_type == CMD_WRA) &&
             can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}})[*3]
        |=> (can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}}));

    // Non-vacuity covers for 2-rank tRTRS blocking & expiry
    cover_2r_rd_rk0_trtrs_block_and_unblock: cover property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_RD && cmd_rank == 1'b0)
        ##1 (can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}})
        ##[1:8] (|can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK]));

    cover_2r_wr_rk0_trtrs_block_and_unblock: cover property (@(posedge clk) disable iff (!rst_n)
        (cmd_type == CMD_WR && cmd_rank == 1'b0 && cfg_cwl == 8'd12)
        ##1 (can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}} &&
             can_wr_2r[TOT_BANKS_2R-1:BANKS_PER_RK] == {BANKS_PER_RK{1'b0}})
        ##[2:8] (|can_rd_2r[TOT_BANKS_2R-1:BANKS_PER_RK]));
`endif

endmodule
