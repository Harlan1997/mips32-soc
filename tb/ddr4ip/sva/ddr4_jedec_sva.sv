// =============================================================================
// Module: ddr4_jedec_sva
// Description:
//   SystemVerilog Assertions (SVA) & functional coverage module for JESD79-4
//   DDR4 SDRAM pin-level protocol verification.
//   Checks:
//   - RESET_n / CKE initialization sequence & tXPR
//   - No active commands during Self-Refresh or Power-Down
//   - Valid bank open/close state transitions (ACT, PRE, PREA, RD, WR, REF, SRE)
//   - AC timing invariants: tRCD, tRP, tRAS, tRC, tRRD_S, tRRD_L, tFAW,
//     tCCD_S, tCCD_L, tRFC, tMRD, tMOD, tZQinit, tZQCS, tCKE, tXP, tXS
//   - ODT stability & self-refresh rules
//   - Functional coverage (cover property) for every JEDEC command
// =============================================================================

`timescale 1ps/1ps

module ddr4_jedec_sva #(
  parameter int NUM_RANKS = 1,
  parameter int BG_WIDTH  = 2,
  parameter int BA_WIDTH  = 2,
  parameter int ROW_WIDTH = 16,

  // AC timing minimums in CK cycles
  parameter int T_RCD     = 11,
  parameter int T_RP      = 11,
  parameter int T_RAS     = 28,
  parameter int T_RC      = 39,
  parameter int T_RRD_S   = 4,
  parameter int T_RRD_L   = 5,
  parameter int T_FAW     = 16,
  parameter int T_CCD_S   = 4,
  parameter int T_CCD_L   = 5,
  parameter int T_RTP     = 6,
  parameter int T_WR      = 12,
  parameter int T_RFC     = 128,
  parameter int T_MRD     = 8,
  parameter int T_MOD     = 24,
  parameter int T_ZQINIT  = 64,
  parameter int T_ZQCS    = 32,
  parameter int T_XPR     = 16,
  parameter int T_XS      = 16,
  parameter int T_XP      = 5,
  parameter int T_CKE     = 4
) (
  input logic                  ddr_ck_t,
  input logic                  ddr_ck_c,
  input logic [NUM_RANKS-1:0]  ddr_cke,
  input logic [NUM_RANKS-1:0]  ddr_cs_n,
  input logic                  ddr_act_n,
  input logic [16:0]           ddr_addr,
  input logic [BA_WIDTH-1:0]   ddr_ba,
  input logic [BG_WIDTH-1:0]   ddr_bg,
  input logic [NUM_RANKS-1:0]  ddr_odt,
  input logic                  ddr_reset_n
);

  localparam int NUM_BG    = (1 << BG_WIDTH);
  localparam int NUM_BA    = (1 << BA_WIDTH);
  localparam int NUM_BANKS = NUM_BG * NUM_BA;
  localparam longint NEVER = -64'sd1000000;

  // Global CK cycle counter
  longint ck_cnt;
  always_ff @(posedge ddr_ck_t or negedge ddr_reset_n) begin
    if (!ddr_reset_n) ck_cnt <= 64'sd0;
    else              ck_cnt <= ck_cnt + 64'sd1;
  end

  wire ras_n = ddr_addr[16];
  wire cas_n = ddr_addr[15];
  wire we_n  = ddr_addr[14];
  wire [BG_WIDTH+BA_WIDTH-1:0] cur_bk = {ddr_bg, ddr_ba};

  function automatic int sva_get_cl(input logic [13:0] mr0_v);
    case ({mr0_v[12], mr0_v[6:4], mr0_v[2]})
      5'b00000: return 9;
      5'b00001: return 10;
      5'b00010: return 11;
      5'b00011: return 12;
      5'b00100: return 13;
      5'b00101: return 14;
      5'b00110: return 15;
      5'b00111: return 16;
      5'b01000: return 18;
      5'b01001: return 20;
      5'b01010: return 22;
      5'b01011: return 24;
      5'b01100: return 23;
      5'b01101: return 17;
      5'b01110: return 19;
      5'b01111: return 21;
      default:  return 11;
    endcase
  endfunction

  function automatic int sva_get_al(input logic [13:0] mr0_v, input logic [13:0] mr1_v);
    int cl;
    cl = sva_get_cl(mr0_v);
    case (mr1_v[4:3])
      2'b01:   return (cl > 1) ? (cl - 1) : 0;
      2'b10:   return (cl > 2) ? (cl - 2) : 0;
      default: return 0;
    endcase
  endfunction

  function automatic int sva_get_cwl(input logic [13:0] mr2_v);
    case (mr2_v[5:3])
      3'b000:  return 9;
      3'b001:  return 10;
      3'b010:  return 11;
      3'b011:  return 12;
      3'b100:  return 14;
      3'b101:  return 16;
      3'b110:  return 18;
      3'b111:  return 20;
      default: return 9;
    endcase
  endfunction

  function automatic int sva_get_bl_half(input logic [13:0] mr0_v, input logic a12);
    case (mr0_v[1:0])
      2'b00:   return 4;
      2'b01:   return a12 ? 4 : 2;
      2'b10:   return 2;
      default: return 4;
    endcase
  endfunction

  // ---------------------------------------------------------------------------
  // RESET_n / CKE Initialization Assertion (active across reset deassertion)
  // ---------------------------------------------------------------------------
  property p_reset_cke_low;
    @(posedge ddr_ck_t)
    $rose(ddr_reset_n) |-> (ddr_cke === {NUM_RANKS{1'b0}});
  endproperty
  a_reset_cke_low: assert property (p_reset_cke_low)
    else $error("[DDR4_SVA][%0t] RESET_n rose while CKE != 0 (ddr_cke=%b)", $time, ddr_cke);

  // ---------------------------------------------------------------------------
  // Per-Rank State Tracking, Assertions, and Coverage
  // ---------------------------------------------------------------------------
  genvar rk;
  generate
    for (rk = 0; rk < NUM_RANKS; rk++) begin : gen_rank
      logic                 cke_prev;
      logic                 in_sr;
      logic                 in_pd;
      logic                 post_rst_wait;
      logic                 mpr_en;
      logic [13:0]          sva_mr0;
      logic [13:0]          sva_mr1;
      logic [13:0]          sva_mr2;
      logic [NUM_BANKS-1:0] bank_open;

      longint last_act_ck    [NUM_BANKS];
      longint last_pre_ck    [NUM_BANKS];
      longint ap_pre_ck      [NUM_BANKS];
      longint bg_last_act_ck [NUM_BG];
      longint bg_last_rd_ck  [NUM_BG];
      longint bg_last_wr_ck  [NUM_BG];

      longint rk_last_act_ck;
      longint faw_hist       [4];
      longint rk_last_rd_ck;
      longint rk_last_wr_ck;
      longint rk_last_ref_ck;
      longint rk_last_mrs_ck;
      longint rk_last_zqcl_ck;
      longint rk_last_zqcs_ck;
      longint rk_rst_exit_ck;
      longint rk_srx_ck;
      longint rk_pdx_ck;
      longint rk_cke_chg_ck;

      // Combinational command decode for current cycle
      wire cke_rise = (!cke_prev) && ddr_cke[rk];
      wire cke_fall = cke_prev && (!ddr_cke[rk]);
      wire cke_hi   = cke_prev && ddr_cke[rk];

      wire cmd_des  = cke_hi && (ddr_cs_n[rk] === 1'b1);
      wire cmd_nop  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b111);
      wire cmd_act  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b0);
      wire cmd_mrs  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b000);
      wire cmd_ref  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b001);
      wire cmd_pre  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b010) && (ddr_addr[10] === 1'b0);
      wire cmd_prea = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b010) && (ddr_addr[10] === 1'b1);
      wire cmd_wr   = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b100) && (ddr_addr[10] === 1'b0);
      wire cmd_wra  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b100) && (ddr_addr[10] === 1'b1);
      wire cmd_rd   = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b101) && (ddr_addr[10] === 1'b0);
      wire cmd_rda  = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b101) && (ddr_addr[10] === 1'b1);
      wire cmd_zqcl = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b110) && (ddr_addr[10] === 1'b1);
      wire cmd_zqcs = cke_hi && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b110) && (ddr_addr[10] === 1'b0);

      wire cmd_sre  = cke_fall && (ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b001);
      wire cmd_pde  = cke_fall && ((ddr_cs_n[rk] === 1'b1) ||
                                   ((ddr_cs_n[rk] === 1'b0) && (ddr_act_n === 1'b1) && ({ras_n, cas_n, we_n} === 3'b111)));
      wire cmd_srx  = cke_rise && in_sr;
      wire cmd_pdx  = cke_rise && in_pd;

      wire cmd_any_rd  = cmd_rd  || cmd_rda;
      wire cmd_any_wr  = cmd_wr  || cmd_wra;
      wire cmd_active  = cmd_act || cmd_mrs || cmd_ref || cmd_pre || cmd_prea ||
                         cmd_any_rd || cmd_any_wr || cmd_zqcl || cmd_zqcs;

      // Helper: check all open banks satisfy tRAS for PREA
      logic prea_tras_ok;
      always_comb begin
        prea_tras_ok = 1'b1;
        for (int b = 0; b < NUM_BANKS; b++) begin
          if (bank_open[b] && (ck_cnt - last_act_ck[b]) < T_RAS) begin
            prea_tras_ok = 1'b0;
          end
        end
      end

      // Helper: check all banks satisfy tRP for REF
      logic ref_trp_ok;
      always_comb begin
        ref_trp_ok = 1'b1;
        for (int b = 0; b < NUM_BANKS; b++) begin
          if (last_pre_ck[b] != NEVER && (ck_cnt - last_pre_ck[b]) < T_RP) begin
            ref_trp_ok = 1'b0;
          end
        end
      end

      // Auxiliary state update
      always_ff @(posedge ddr_ck_t or negedge ddr_reset_n) begin
        if (!ddr_reset_n) begin
          cke_prev        <= 1'b0;
          in_sr           <= 1'b0;
          in_pd           <= 1'b0;
          post_rst_wait   <= 1'b1;
          mpr_en          <= 1'b0;
          sva_mr0         <= 14'd0;
          sva_mr1         <= 14'd0;
          sva_mr2         <= 14'd0;
          bank_open       <= '0;
          rk_last_act_ck  <= NEVER;
          rk_last_rd_ck   <= NEVER;
          rk_last_wr_ck   <= NEVER;
          rk_last_ref_ck  <= NEVER;
          rk_last_mrs_ck  <= NEVER;
          rk_last_zqcl_ck <= NEVER;
          rk_last_zqcs_ck <= NEVER;
          rk_rst_exit_ck  <= NEVER;
          rk_srx_ck       <= NEVER;
          rk_pdx_ck       <= NEVER;
          rk_cke_chg_ck   <= NEVER;
          for (int i = 0; i < 4; i++) faw_hist[i] <= NEVER;
          for (int g = 0; g < NUM_BG; g++) begin
            bg_last_act_ck[g] <= NEVER;
            bg_last_rd_ck[g]  <= NEVER;
            bg_last_wr_ck[g]  <= NEVER;
          end
          for (int b = 0; b < NUM_BANKS; b++) begin
            last_act_ck[b] <= NEVER;
            last_pre_ck[b] <= NEVER;
            ap_pre_ck[b]   <= NEVER;
          end
        end else begin
          cke_prev <= ddr_cke[rk];

          // Commit scheduled auto-precharges due at the next CK cycle
          for (int b = 0; b < NUM_BANKS; b++) begin
            if ((ap_pre_ck[b] != NEVER) && ((ck_cnt + 64'sd1) >= ap_pre_ck[b])) begin
              bank_open[b]   <= 1'b0;
              last_pre_ck[b] <= ap_pre_ck[b];
              ap_pre_ck[b]   <= NEVER;
            end
          end

          if (ddr_cke[rk] !== cke_prev) begin
            rk_cke_chg_ck <= ck_cnt;
            if (cke_rise && post_rst_wait) begin
              rk_rst_exit_ck <= ck_cnt;
              post_rst_wait  <= 1'b0;
            end
          end

          if (cmd_sre) in_sr <= 1'b1;
          if (cmd_srx) begin
            in_sr     <= 1'b0;
            rk_srx_ck <= ck_cnt;
          end
          if (cmd_pde) in_pd <= 1'b1;
          if (cmd_pdx) begin
            in_pd     <= 1'b0;
            rk_pdx_ck <= ck_cnt;
          end

          if (cmd_mrs) begin
            rk_last_mrs_ck <= ck_cnt;
            case ({ddr_bg[0], ddr_ba[1:0]})
              3'd0: sva_mr0 <= ddr_addr[13:0];
              3'd1: sva_mr1 <= ddr_addr[13:0];
              3'd2: sva_mr2 <= ddr_addr[13:0];
              3'd3: mpr_en  <= ddr_addr[2];
              default: ;
            endcase
          end

          if (cmd_act) begin
            bank_open[cur_bk]      <= 1'b1;
            last_act_ck[cur_bk]    <= ck_cnt;
            ap_pre_ck[cur_bk]      <= NEVER;
            bg_last_act_ck[ddr_bg] <= ck_cnt;
            rk_last_act_ck         <= ck_cnt;
            faw_hist[3]            <= faw_hist[2];
            faw_hist[2]            <= faw_hist[1];
            faw_hist[1]            <= faw_hist[0];
            faw_hist[0]            <= ck_cnt;
          end

          if (cmd_pre) begin
            bank_open[cur_bk]   <= 1'b0;
            last_pre_ck[cur_bk] <= ck_cnt;
            ap_pre_ck[cur_bk]   <= NEVER;
          end

          if (cmd_prea) begin
            for (int b = 0; b < NUM_BANKS; b++) begin
              if (bank_open[b]) begin
                bank_open[b]   <= 1'b0;
                last_pre_ck[b] <= ck_cnt;
                ap_pre_ck[b]   <= NEVER;
              end
            end
          end

          if (cmd_any_rd) begin
            rk_last_rd_ck         <= ck_cnt;
            bg_last_rd_ck[ddr_bg] <= ck_cnt;
            if (cmd_rda && !mpr_en) begin
              longint rtp_due, ras_due;
              rtp_due = ck_cnt + longint'(sva_get_al(sva_mr0, sva_mr1) + T_RTP);
              ras_due = (last_act_ck[cur_bk] != NEVER) ? (last_act_ck[cur_bk] + longint'(T_RAS)) : rtp_due;
              ap_pre_ck[cur_bk] <= (rtp_due >= ras_due) ? rtp_due : ras_due;
            end
          end

          if (cmd_any_wr) begin
            rk_last_wr_ck         <= ck_cnt;
            bg_last_wr_ck[ddr_bg] <= ck_cnt;
            if (cmd_wra) begin
              int wl_cur, bl_half_cur;
              longint wr_due, ras_due;
              wl_cur      = sva_get_cwl(sva_mr2) + sva_get_al(sva_mr0, sva_mr1);
              bl_half_cur = sva_get_bl_half(sva_mr0, ddr_addr[12]);
              wr_due      = ck_cnt + longint'(wl_cur + bl_half_cur + T_WR);
              ras_due     = (last_act_ck[cur_bk] != NEVER) ? (last_act_ck[cur_bk] + longint'(T_RAS)) : wr_due;
              ap_pre_ck[cur_bk] <= (wr_due >= ras_due) ? wr_due : ras_due;
            end
          end

          if (cmd_ref)  rk_last_ref_ck  <= ck_cnt;
          if (cmd_zqcl) rk_last_zqcl_ck <= ck_cnt;
          if (cmd_zqcs) rk_last_zqcs_ck <= ck_cnt;
        end
      end

      // -----------------------------------------------------------------------
      // Protocol & State Assertions
      // -----------------------------------------------------------------------

      // No command during Self-Refresh or Power-Down
      a_no_cmd_in_sr_pd: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        ((in_sr || in_pd) && !ddr_cke[rk]) |-> (ddr_cs_n[rk] === 1'b1 || ({ddr_act_n, ras_n, cas_n, we_n} === 4'b1111))
      ) else $error("[DDR4_SVA][RK%0d][%0t] Active command issued during Self-Refresh or Power-Down", rk, $time);

      // Bank state transitions
      a_act_closed_bank: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        cmd_act |-> !bank_open[cur_bk]
      ) else $error("[DDR4_SVA][RK%0d][%0t] ACT issued to already open bank BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_rd_open_bank: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_any_rd && !mpr_en) |-> bank_open[cur_bk]
      ) else $error("[DDR4_SVA][RK%0d][%0t] RD/RDA issued to closed bank BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_wr_open_bank: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        cmd_any_wr |-> bank_open[cur_bk]
      ) else $error("[DDR4_SVA][RK%0d][%0t] WR/WRA issued to closed bank BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_ref_all_closed: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_ref || cmd_sre) |-> (bank_open == '0)
      ) else $error("[DDR4_SVA][RK%0d][%0t] REF/SRE issued with open banks (%b)", rk, $time, bank_open);

      // -----------------------------------------------------------------------
      // AC Timing Assertions
      // -----------------------------------------------------------------------
      a_txpr: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && (rk_rst_exit_ck != NEVER)) |-> ((ck_cnt - rk_rst_exit_ck) >= T_XPR)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tXPR violation", rk, $time);

      a_txs: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && (rk_srx_ck != NEVER)) |-> ((ck_cnt - rk_srx_ck) >= T_XS)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tXS violation", rk, $time);

      a_txp: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && (rk_pdx_ck != NEVER)) |-> ((ck_cnt - rk_pdx_ck) >= T_XP)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tXP violation", rk, $time);

      a_tcke: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        ((ddr_cke[rk] !== cke_prev) && (rk_cke_chg_ck != NEVER)) |-> ((ck_cnt - rk_cke_chg_ck) >= T_CKE)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tCKE violation", rk, $time);

      a_trcd: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (((cmd_any_rd && !mpr_en) || cmd_any_wr) && (last_act_ck[cur_bk] != NEVER))
          |-> ((ck_cnt - last_act_ck[cur_bk]) >= T_RCD)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRCD violation on BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_trp_act: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_act && (last_pre_ck[cur_bk] != NEVER)) |-> ((ck_cnt - last_pre_ck[cur_bk]) >= T_RP)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRP violation before ACT on BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_trp_ref: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        cmd_ref |-> ref_trp_ok
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRP violation before REF", rk, $time);

      a_tras_pre: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_pre && bank_open[cur_bk]) |-> ((ck_cnt - last_act_ck[cur_bk]) >= T_RAS)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRAS violation on PRE BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_tras_prea: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        cmd_prea |-> prea_tras_ok
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRAS violation on PREA", rk, $time);

      a_trc: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_act && (last_act_ck[cur_bk] != NEVER)) |-> ((ck_cnt - last_act_ck[cur_bk]) >= T_RC)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRC violation on BG=%0d BA=%0d", rk, $time, ddr_bg, ddr_ba);

      a_trrd_s: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_act && (rk_last_act_ck != NEVER)) |-> ((ck_cnt - rk_last_act_ck) >= T_RRD_S)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRRD_S violation", rk, $time);

      a_trrd_l: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_act && (bg_last_act_ck[ddr_bg] != NEVER)) |-> ((ck_cnt - bg_last_act_ck[ddr_bg]) >= T_RRD_L)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRRD_L violation on BG=%0d", rk, $time, ddr_bg);

      a_tfaw: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_act && (faw_hist[3] != NEVER)) |-> ((ck_cnt - faw_hist[3]) >= T_FAW)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tFAW violation", rk, $time);

      a_tccd_s_rd: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_any_rd && (rk_last_rd_ck != NEVER)) |-> ((ck_cnt - rk_last_rd_ck) >= T_CCD_S)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tCCD_S (RD->RD) violation", rk, $time);

      a_tccd_l_rd: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_any_rd && (bg_last_rd_ck[ddr_bg] != NEVER)) |-> ((ck_cnt - bg_last_rd_ck[ddr_bg]) >= T_CCD_L)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tCCD_L (RD->RD) violation on BG=%0d", rk, $time, ddr_bg);

      a_tccd_s_wr: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_any_wr && (rk_last_wr_ck != NEVER)) |-> ((ck_cnt - rk_last_wr_ck) >= T_CCD_S)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tCCD_S (WR->WR) violation", rk, $time);

      a_tccd_l_wr: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_any_wr && (bg_last_wr_ck[ddr_bg] != NEVER)) |-> ((ck_cnt - bg_last_wr_ck[ddr_bg]) >= T_CCD_L)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tCCD_L (WR->WR) violation on BG=%0d", rk, $time, ddr_bg);

      a_trfc: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && (rk_last_ref_ck != NEVER)) |-> ((ck_cnt - rk_last_ref_ck) >= T_RFC)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tRFC violation", rk, $time);

      a_tmrd: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_mrs && (rk_last_mrs_ck != NEVER)) |-> ((ck_cnt - rk_last_mrs_ck) >= T_MRD)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tMRD violation", rk, $time);

      a_tmod: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && !cmd_mrs && (rk_last_mrs_ck != NEVER)) |-> ((ck_cnt - rk_last_mrs_ck) >= T_MOD)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tMOD violation", rk, $time);

      a_tzqinit: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && (rk_last_zqcl_ck != NEVER)) |-> ((ck_cnt - rk_last_zqcl_ck) >= T_ZQINIT)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tZQinit violation", rk, $time);

      a_tzqcs: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        (cmd_active && (rk_last_zqcs_ck != NEVER)) |-> ((ck_cnt - rk_last_zqcs_ck) >= T_ZQCS)
      ) else $error("[DDR4_SVA][RK%0d][%0t] tZQCS violation", rk, $time);

      // -----------------------------------------------------------------------
      // ODT Stability & Self-Refresh Rules
      // -----------------------------------------------------------------------
      a_odt_known: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        !$isunknown(ddr_odt[rk])
      ) else $error("[DDR4_SVA][RK%0d][%0t] ODT is unknown (X/Z)", rk, $time);

      a_odt_low_in_sr: assert property (
        @(posedge ddr_ck_t) disable iff (!ddr_reset_n)
        in_sr |-> (ddr_odt[rk] === 1'b0)
      ) else $error("[DDR4_SVA][RK%0d][%0t] ODT asserted during Self-Refresh", rk, $time);

      // -----------------------------------------------------------------------
      // Functional Coverage for Every JEDEC Command
      // -----------------------------------------------------------------------
      c_cmd_act:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_act);
      c_cmd_pre:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_pre);
      c_cmd_prea: cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_prea);
      c_cmd_rd:   cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_rd);
      c_cmd_rda:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_rda);
      c_cmd_wr:   cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_wr);
      c_cmd_wra:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_wra);
      c_cmd_ref:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_ref);
      c_cmd_mrs:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_mrs);
      c_cmd_zqcl: cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_zqcl);
      c_cmd_zqcs: cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_zqcs);
      c_cmd_sre:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_sre);
      c_cmd_srx:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_srx);
      c_cmd_pde:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_pde);
      c_cmd_pdx:  cover property (@(posedge ddr_ck_t) disable iff (!ddr_reset_n) cmd_pdx);
    end
  endgenerate

endmodule
