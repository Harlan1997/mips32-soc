`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_timing_engine
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : CK-Accurate JEDEC DDR4 Timing Tracker (1:4 DFI Ratio, -4 CK/cycle)
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_timing_engine #(
    parameter NUM_RANKS = 1,
    parameter BG_WIDTH  = 2,
    parameter BA_WIDTH  = 2,
    parameter TOT_BANKS = NUM_RANKS * (1 << BG_WIDTH) * (1 << BA_WIDTH)
) (
    input  wire                  clk,
    input  wire                  rst_n,

    // Timing CSR Inputs (in CK, except tXS in DFI cycles -> *4 CK)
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

    // Issued Command Feedback
    input  wire [3:0]            cmd_type,
    input  wire                  cmd_rank,
    input  wire                  cmd_all_ranks,
    input  wire [BG_WIDTH-1:0]   cmd_bg,
    input  wire [BA_WIDTH-1:0]   cmd_bank,

    // Per-Bank Eligibility Outputs
    output reg  [TOT_BANKS-1:0]  can_act,
    output reg  [TOT_BANKS-1:0]  can_pre,
    output reg  [TOT_BANKS-1:0]  can_rd,
    output reg  [TOT_BANKS-1:0]  can_wr,
    output reg  [TOT_BANKS-1:0]  can_auto_pre,

    // Global / Maintenance Eligibility Outputs
    output wire                  can_prea,
    output wire                  can_ref,
    output wire                  can_mrs,
    output wire                  can_zq,
    output wire                  can_sre,
    output wire                  can_srx,
    output wire                  can_pde,
    output wire                  can_pdx,
    output wire                  all_idle
);

    localparam [3:0] CMD_ACT  = 4'd1;
    localparam [3:0] CMD_PRE  = 4'd2;
    localparam [3:0] CMD_PREA = 4'd3;
    localparam [3:0] CMD_RD   = 4'd4;
    localparam [3:0] CMD_RDA  = 4'd5;
    localparam [3:0] CMD_WR   = 4'd6;
    localparam [3:0] CMD_WRA  = 4'd7;
    localparam [3:0] CMD_REF  = 4'd8;
    localparam [3:0] CMD_MRS  = 4'd9;
    localparam [3:0] CMD_ZQCL = 4'd10;
    localparam [3:0] CMD_ZQCS = 4'd11;
    localparam [3:0] CMD_SRE  = 4'd12;
    localparam [3:0] CMD_SRX  = 4'd13;
    localparam [3:0] CMD_PDE  = 4'd14;
    localparam [3:0] CMD_PDX  = 4'd15;

    localparam NUM_BG         = (1 << BG_WIDTH);
    localparam NUM_BA         = (1 << BA_WIDTH);
    localparam BANKS_PER_RANK = NUM_BG * NUM_BA;
    localparam TOT_BGS        = NUM_RANKS * NUM_BG;

    // Helper: subtract 4 CK saturating at 0
    function [7:0] dec4_8;
        input [7:0] val;
        begin
            dec4_8 = (val > 8'd4) ? (val - 8'd4) : 8'd0;
        end
    endfunction

    function [8:0] dec4_9;
        input [8:0] val;
        begin
            dec4_9 = (val > 9'd4) ? (val - 9'd4) : 9'd0;
        end
    endfunction

    function [9:0] dec4_10;
        input [9:0] val;
        begin
            dec4_10 = (val > 10'd4) ? (val - 10'd4) : 10'd0;
        end
    endfunction

    function [15:0] dec4_16;
        input [15:0] val;
        begin
            dec4_16 = (val > 16'd4) ? (val - 16'd4) : 16'd0;
        end
    endfunction

    function [7:0] max_8;
        input [7:0] a;
        input [7:0] b;
        begin
            max_8 = (a >= b) ? a : b;
        end
    endfunction

    // Derived composite timings (in CK)
    wire [8:0] wr_to_pre_ck  = {1'b0, cfg_cwl} + 9'd4 + {1'b0, cfg_twr};
    wire [8:0] rda_to_act_ck = {1'b0, cfg_trtp} + {1'b0, cfg_trp};
    wire [8:0] wra_to_act_ck = wr_to_pre_ck + {1'b0, cfg_trp};
    wire [8:0] wr_to_rd_s_ck = {1'b0, cfg_cwl} + 9'd4 + {1'b0, cfg_twtr_s};
    wire [8:0] wr_to_rd_l_ck = {1'b0, cfg_cwl} + 9'd4 + {1'b0, cfg_twtr_l};
    wire [8:0] rd_to_wr_ck   = ({1'b0, cfg_cl} + 9'd6 > {1'b0, cfg_cwl}) ?
                               (({1'b0, cfg_cl} + 9'd6 - {1'b0, cfg_cwl}) > {1'b0, cfg_trtw} ?
                                ({1'b0, cfg_cl} + 9'd6 - {1'b0, cfg_cwl}) : {1'b0, cfg_trtw}) :
                               {1'b0, cfg_trtw};
    wire [9:0]  txs_ck       = {cfg_txs, 2'b00};

    //--------------------------------------------------------------------------
    // Per-Bank Counters
    //--------------------------------------------------------------------------
    reg [7:0] b_trcd [0:TOT_BANKS-1];
    reg [7:0] b_trp  [0:TOT_BANKS-1];
    reg [7:0] b_tras [0:TOT_BANKS-1];
    reg [7:0] b_trc  [0:TOT_BANKS-1];
    reg [7:0] b_trtp [0:TOT_BANKS-1];
    reg [8:0] b_twr  [0:TOT_BANKS-1];

    //--------------------------------------------------------------------------
    // Per-Bank-Group Counters (indexed by rk * NUM_BG + bg)
    //--------------------------------------------------------------------------
    reg [7:0] bg_trrd_l [0:TOT_BGS-1];
    reg [7:0] bg_tccd_l [0:TOT_BGS-1];
    reg [8:0] bg_twtr_l [0:TOT_BGS-1];

    //--------------------------------------------------------------------------
    // Per-Rank Counters
    //--------------------------------------------------------------------------
    reg [7:0]  rk_trrd_s [0:NUM_RANKS-1];
    reg [8:0]  rk_twtr_s [0:NUM_RANKS-1];
    reg [15:0] rk_trfc   [0:NUM_RANKS-1];
    reg [7:0]  rk_faw0   [0:NUM_RANKS-1];
    reg [7:0]  rk_faw1   [0:NUM_RANKS-1];
    reg [7:0]  rk_faw2   [0:NUM_RANKS-1];
    reg [7:0]  rk_faw3   [0:NUM_RANKS-1];

    //--------------------------------------------------------------------------
    // Global Bus & Maintenance Counters
    //--------------------------------------------------------------------------
    reg [7:0]  g_tccd_s;
    reg [8:0]  g_trtw;
    reg [7:0]  g_tmrd;
    reg [7:0]  g_tmod;
    reg [15:0] g_tzq;
    reg [9:0]  g_txs;
    reg [7:0]  g_txp;
    reg [7:0]  g_tcke;
    reg [8:0]  g_rd_data_busy;
    reg [8:0]  g_wr_data_busy;

    //--------------------------------------------------------------------------
    // Cross-Rank DQ/DQS Turnaround (tRTRS, active when NUM_RANKS > 1)
    //--------------------------------------------------------------------------
    wire [NUM_RANKS-1:0] rtrs_rd_ok;
    wire [NUM_RANKS-1:0] rtrs_wr_ok;

    generate
        if (NUM_RANKS > 1) begin : gen_rtrs
            reg       last_cas_rank;
            reg [8:0] g_trtrs_rd;
            reg [8:0] g_trtrs_wr;
            genvar r_g;

            always @(posedge clk) begin
                if (!rst_n) begin
                    last_cas_rank <= 1'b0;
                    g_trtrs_rd    <= 9'd0;
                    g_trtrs_wr    <= 9'd0;
                end else begin
                    case (cmd_type)
                        CMD_RD, CMD_RDA: begin
                            last_cas_rank <= cmd_rank;
                            g_trtrs_rd    <= dec4_9(9'd6); // BL/2 + 2 CK
                            g_trtrs_wr    <= dec4_9((rd_to_wr_ck > 9'd6) ? rd_to_wr_ck : 9'd6);
                        end
                        CMD_WR, CMD_WRA: begin
                            last_cas_rank <= cmd_rank;
                            g_trtrs_rd    <= dec4_9({1'b0, cfg_cwl} + 9'd6); // CWL + 4 + 2 CK
                            g_trtrs_wr    <= dec4_9(9'd6); // BL/2 + 2 CK
                        end
                        default: begin
                            g_trtrs_rd    <= dec4_9(g_trtrs_rd);
                            g_trtrs_wr    <= dec4_9(g_trtrs_wr);
                        end
                    endcase
                end
            end

            for (r_g = 0; r_g < NUM_RANKS; r_g = r_g + 1) begin : gen_rtrs_ok
                localparam RANK_BIT = (r_g != 0) ? 1'b1 : 1'b0;
                assign rtrs_rd_ok[r_g] = (last_cas_rank == RANK_BIT) || (g_trtrs_rd == 9'd0);
                assign rtrs_wr_ok[r_g] = (last_cas_rank == RANK_BIT) || (g_trtrs_wr == 9'd0);
            end
        end else begin : gen_no_rtrs
            assign rtrs_rd_ok[0] = 1'b1;
            assign rtrs_wr_ok[0] = 1'b1;
        end
    endgenerate

    wire [BG_WIDTH+BA_WIDTH-1:0] cmd_bank_in_rk = {cmd_bg, cmd_bank};

    integer i, rk, bg_i, ba_i;

    always @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < TOT_BANKS; i = i + 1) begin
                b_trcd[i] <= 8'd0;
                b_trp[i]  <= 8'd0;
                b_tras[i] <= 8'd0;
                b_trc[i]  <= 8'd0;
                b_trtp[i] <= 8'd0;
                b_twr[i]  <= 9'd0;
            end
            for (i = 0; i < TOT_BGS; i = i + 1) begin
                bg_trrd_l[i] <= 8'd0;
                bg_tccd_l[i] <= 8'd0;
                bg_twtr_l[i] <= 9'd0;
            end
            for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                rk_trrd_s[rk] <= 8'd0;
                rk_twtr_s[rk] <= 9'd0;
                rk_trfc[rk]   <= 16'd0;
                rk_faw0[rk]   <= 8'd0;
                rk_faw1[rk]   <= 8'd0;
                rk_faw2[rk]   <= 8'd0;
                rk_faw3[rk]   <= 8'd0;
            end
            g_tccd_s       <= 8'd0;
            g_trtw         <= 9'd0;
            g_tmrd         <= 8'd0;
            g_tmod         <= 8'd0;
            g_tzq          <= 16'd0;
            g_txs          <= 10'd0;
            g_txp          <= 8'd0;
            g_tcke         <= 8'd0;
            g_rd_data_busy <= 9'd0;
            g_wr_data_busy <= 9'd0;
        end else begin
            // Default: decrement all counters by 4 CK
            for (i = 0; i < TOT_BANKS; i = i + 1) begin
                b_trcd[i] <= dec4_8(b_trcd[i]);
                b_trp[i]  <= dec4_8(b_trp[i]);
                b_tras[i] <= dec4_8(b_tras[i]);
                b_trc[i]  <= dec4_8(b_trc[i]);
                b_trtp[i] <= dec4_8(b_trtp[i]);
                b_twr[i]  <= dec4_9(b_twr[i]);
            end
            for (i = 0; i < TOT_BGS; i = i + 1) begin
                bg_trrd_l[i] <= dec4_8(bg_trrd_l[i]);
                bg_tccd_l[i] <= dec4_8(bg_tccd_l[i]);
                bg_twtr_l[i] <= dec4_9(bg_twtr_l[i]);
            end
            for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                rk_trrd_s[rk] <= dec4_8(rk_trrd_s[rk]);
                rk_twtr_s[rk] <= dec4_9(rk_twtr_s[rk]);
                rk_trfc[rk]   <= dec4_16(rk_trfc[rk]);
                rk_faw0[rk]   <= dec4_8(rk_faw0[rk]);
                rk_faw1[rk]   <= dec4_8(rk_faw1[rk]);
                rk_faw2[rk]   <= dec4_8(rk_faw2[rk]);
                rk_faw3[rk]   <= dec4_8(rk_faw3[rk]);
            end
            g_tccd_s       <= dec4_8(g_tccd_s);
            g_trtw         <= dec4_9(g_trtw);
            g_tmrd         <= dec4_8(g_tmrd);
            g_tmod         <= dec4_8(g_tmod);
            g_tzq          <= dec4_16(g_tzq);
            g_txs          <= dec4_10(g_txs);
            g_txp          <= dec4_8(g_txp);
            g_tcke         <= dec4_8(g_tcke);
            g_rd_data_busy <= dec4_9(g_rd_data_busy);
            g_wr_data_busy <= dec4_9(g_wr_data_busy);

            // Load counters on issued command
            case (cmd_type)
                CMD_ACT: begin
                    for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                        if ((NUM_RANKS == 1) || (cmd_rank ? (rk == 1) : (rk == 0))) begin
                            rk_trrd_s[rk] <= dec4_8(cfg_trrd_s);
                            rk_faw0[rk]   <= dec4_8(cfg_tfaw);
                            rk_faw1[rk]   <= dec4_8(rk_faw0[rk]);
                            rk_faw2[rk]   <= dec4_8(rk_faw1[rk]);
                            rk_faw3[rk]   <= dec4_8(rk_faw2[rk]);
                            for (bg_i = 0; bg_i < NUM_BG; bg_i = bg_i + 1) begin
                                if ({{(32-BG_WIDTH){1'b0}}, cmd_bg} == (bg_i & 32'hFFFF_FFFF)) begin
                                    bg_trrd_l[rk * NUM_BG + bg_i] <= dec4_8(cfg_trrd_l);
                                end
                            end
                            for (i = 0; i < BANKS_PER_RANK; i = i + 1) begin
                                if ({{(32-BG_WIDTH-BA_WIDTH){1'b0}}, cmd_bank_in_rk} == (i & 32'hFFFF_FFFF)) begin
                                    b_trcd[rk * BANKS_PER_RANK + i] <= dec4_8(cfg_trcd);
                                    b_tras[rk * BANKS_PER_RANK + i] <= dec4_8(cfg_tras);
                                    b_trc[rk * BANKS_PER_RANK + i]  <= dec4_8(cfg_trc);
                                end
                            end
                        end
                    end
                end

                CMD_PRE: begin
                    for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                        if ((NUM_RANKS == 1) || (cmd_rank ? (rk == 1) : (rk == 0))) begin
                            for (i = 0; i < BANKS_PER_RANK; i = i + 1) begin
                                if ({{(32-BG_WIDTH-BA_WIDTH){1'b0}}, cmd_bank_in_rk} == (i & 32'hFFFF_FFFF)) begin
                                    b_trp[rk * BANKS_PER_RANK + i] <= dec4_8(cfg_trp);
                                end
                            end
                        end
                    end
                end

                CMD_PREA: begin
                    for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                        if ((NUM_RANKS == 1) || cmd_all_ranks || (cmd_rank ? (rk == 1) : (rk == 0))) begin
                            for (i = 0; i < BANKS_PER_RANK; i = i + 1) begin
                                b_trp[rk * BANKS_PER_RANK + i] <= max_8(dec4_8(b_trp[rk * BANKS_PER_RANK + i]), dec4_8(cfg_trp));
                            end
                        end
                    end
                end

                CMD_RD, CMD_RDA: begin
                    g_tccd_s       <= dec4_8(cfg_tccd_s);
                    g_trtw         <= dec4_9(rd_to_wr_ck);
                    g_rd_data_busy <= dec4_9({1'b0, cfg_cl} + 9'd8);
                    for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                        if ((NUM_RANKS == 1) || (cmd_rank ? (rk == 1) : (rk == 0))) begin
                            for (bg_i = 0; bg_i < NUM_BG; bg_i = bg_i + 1) begin
                                if ({{(32-BG_WIDTH){1'b0}}, cmd_bg} == (bg_i & 32'hFFFF_FFFF)) begin
                                    bg_tccd_l[rk * NUM_BG + bg_i] <= dec4_8(cfg_tccd_l);
                                end
                            end
                            for (i = 0; i < BANKS_PER_RANK; i = i + 1) begin
                                if ({{(32-BG_WIDTH-BA_WIDTH){1'b0}}, cmd_bank_in_rk} == (i & 32'hFFFF_FFFF)) begin
                                    b_trtp[rk * BANKS_PER_RANK + i] <= dec4_8(cfg_trtp);
                                    if (cmd_type == CMD_RDA) begin
                                        b_trp[rk * BANKS_PER_RANK + i] <= (rda_to_act_ck > 9'd255) ? 8'd255 : dec4_8(rda_to_act_ck[7:0]);
                                    end
                                end
                            end
                        end
                    end
                end

                CMD_WR, CMD_WRA: begin
                    g_tccd_s       <= dec4_8(cfg_tccd_s);
                    g_wr_data_busy <= dec4_9(wr_to_pre_ck);
                    for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                        if ((NUM_RANKS == 1) || (cmd_rank ? (rk == 1) : (rk == 0))) begin
                            rk_twtr_s[rk] <= dec4_9(wr_to_rd_s_ck);
                            for (bg_i = 0; bg_i < NUM_BG; bg_i = bg_i + 1) begin
                                if ({{(32-BG_WIDTH){1'b0}}, cmd_bg} == (bg_i & 32'hFFFF_FFFF)) begin
                                    bg_tccd_l[rk * NUM_BG + bg_i] <= dec4_8(cfg_tccd_l);
                                    bg_twtr_l[rk * NUM_BG + bg_i] <= dec4_9(wr_to_rd_l_ck);
                                end
                            end
                            for (i = 0; i < BANKS_PER_RANK; i = i + 1) begin
                                if ({{(32-BG_WIDTH-BA_WIDTH){1'b0}}, cmd_bank_in_rk} == (i & 32'hFFFF_FFFF)) begin
                                    b_twr[rk * BANKS_PER_RANK + i] <= dec4_9(wr_to_pre_ck);
                                    if (cmd_type == CMD_WRA) begin
                                        b_trp[rk * BANKS_PER_RANK + i] <= (wra_to_act_ck > 9'd255) ? 8'd255 : dec4_8(wra_to_act_ck[7:0]);
                                    end
                                end
                            end
                        end
                    end
                end

                CMD_REF: begin
                    for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
                        if ((NUM_RANKS == 1) || cmd_all_ranks || (cmd_rank ? (rk == 1) : (rk == 0))) begin
                            rk_trfc[rk] <= dec4_16(cfg_trfc);
                        end
                    end
                end

                CMD_MRS: begin
                    g_tmrd <= dec4_8(cfg_tmrd);
                    g_tmod <= dec4_8(cfg_tmod);
                end

                CMD_ZQCL: begin
                    g_tzq <= dec4_16(cfg_tzqinit);
                end

                CMD_ZQCS: begin
                    g_tzq <= dec4_16({8'd0, cfg_tzqcs});
                end

                CMD_SRE, CMD_PDE: begin
                    g_tcke <= dec4_8(cfg_tcke);
                end

                CMD_SRX: begin
                    g_txs <= dec4_10(txs_ck);
                end

                CMD_PDX: begin
                    g_txp <= dec4_8(cfg_txp);
                end

                default: begin
                    // NOP
                end
            endcase
        end
    end

    //--------------------------------------------------------------------------
    // Global Blockers & Eligibility Computation
    //--------------------------------------------------------------------------
    wire g_maint_blk = (g_tmod != 8'd0) || (g_tzq != 16'd0) ||
                       (g_txs != 10'd0) || (g_txp != 8'd0);

    reg any_trp_nz;
    reg any_tras_nz;
    reg any_trtp_nz;
    reg any_twr_nz;
    reg any_trfc_nz;

    always @(*) begin
        any_trp_nz  = 1'b0;
        any_tras_nz = 1'b0;
        any_trtp_nz = 1'b0;
        any_twr_nz  = 1'b0;
        any_trfc_nz = 1'b0;

        for (rk = 0; rk < NUM_RANKS; rk = rk + 1) begin
            if (rk_trfc[rk] != 16'd0) any_trfc_nz = 1'b1;
            for (bg_i = 0; bg_i < NUM_BG; bg_i = bg_i + 1) begin
                for (ba_i = 0; ba_i < NUM_BA; ba_i = ba_i + 1) begin
                    if (b_trp[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i]  != 8'd0) any_trp_nz  = 1'b1;
                    if (b_tras[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] != 8'd0) any_tras_nz = 1'b1;
                    if (b_trtp[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] != 8'd0) any_trtp_nz = 1'b1;
                    if (b_twr[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i]  != 9'd0) any_twr_nz  = 1'b1;

                    can_act[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] = !g_maint_blk &&
                                  (rk_trfc[rk] == 16'd0) &&
                                  (b_trp[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0) &&
                                  (b_trc[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0) &&
                                  (rk_trrd_s[rk] == 8'd0) &&
                                  (bg_trrd_l[rk * NUM_BG + bg_i] == 8'd0) &&
                                  (rk_faw3[rk] == 8'd0);

                    can_pre[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] = !g_maint_blk &&
                                  (rk_trfc[rk] == 16'd0) &&
                                  (b_tras[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0) &&
                                  (b_trtp[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0) &&
                                  (b_twr[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 9'd0);

                    can_rd[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i]  = !g_maint_blk &&
                                  (rk_trfc[rk] == 16'd0) &&
                                  (b_trcd[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0) &&
                                  (g_tccd_s == 8'd0) &&
                                  (bg_tccd_l[rk * NUM_BG + bg_i] == 8'd0) &&
                                  (rk_twtr_s[rk] == 9'd0) &&
                                  (bg_twtr_l[rk * NUM_BG + bg_i] == 9'd0) &&
                                  rtrs_rd_ok[rk];

                    can_wr[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i]  = !g_maint_blk &&
                                  (rk_trfc[rk] == 16'd0) &&
                                  (b_trcd[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0) &&
                                  (g_tccd_s == 8'd0) &&
                                  (bg_tccd_l[rk * NUM_BG + bg_i] == 8'd0) &&
                                  (g_trtw == 9'd0) &&
                                  rtrs_wr_ok[rk];

                    can_auto_pre[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] =
                                  (b_tras[rk * BANKS_PER_RANK + bg_i * NUM_BA + ba_i] == 8'd0);
                end
            end
        end
    end

    assign can_prea = !g_maint_blk && !any_trfc_nz && !any_tras_nz && !any_trtp_nz && !any_twr_nz;
    assign can_ref  = !g_maint_blk && !any_trfc_nz && !any_trp_nz  && (g_rd_data_busy == 9'd0) && (g_wr_data_busy == 9'd0);
    assign can_mrs  = (g_tmrd == 8'd0) && (g_tzq == 16'd0) && (g_txs == 10'd0) && (g_txp == 8'd0) &&
                      !any_trfc_nz && !any_trp_nz && (g_rd_data_busy == 9'd0) && (g_wr_data_busy == 9'd0);
    assign can_zq   = !g_maint_blk && !any_trfc_nz && !any_trp_nz && (g_rd_data_busy == 9'd0) && (g_wr_data_busy == 9'd0);
    assign can_sre  = !g_maint_blk && !any_trfc_nz && !any_trp_nz && (g_rd_data_busy == 9'd0) && (g_wr_data_busy == 9'd0);
    assign can_srx  = (g_tcke == 8'd0);
    assign can_pde  = !g_maint_blk && !any_trfc_nz && (g_rd_data_busy == 9'd0) && (g_wr_data_busy == 9'd0);
    assign can_pdx  = (g_tcke == 8'd0);
    assign all_idle = !g_maint_blk && !any_trfc_nz && !any_trp_nz && !any_tras_nz &&
                      (g_rd_data_busy == 9'd0) && (g_wr_data_busy == 9'd0);

endmodule
