// =============================================================================
// Module: ddr4_jedec_dram_model
// Description:
//   Production-grade JESD79-4 DDR4 SDRAM behavioral model with:
//   - Full JESD79-4 command decoding (DES, NOP, ACT, MRS, REF, PRE, PREA,
//     WR, WRA, RD, RDA, ZQCL, ZQCS, SRE, SRX, PDE, PDX)
//   - Per-rank Mode Registers MR0..MR6 (BL8/BC4/OTF, CL, AL, CWL, WR/RTP,
//     DLL, Write Leveling, MPR, FGR, DM/DBI, tCCD_L, VrefDQ)
//   - Full DDR bidirectional DQ/DQS_t/DQS_c transfers, DM_n active-low masking,
//     MPR read mode, and Write Leveling feedback
//   - Sparse associative array storage + backdoor mem_write/mem_read/inject_bit_flip
//   - Strict per-rank & per-bank AC timing and protocol violation checker
// =============================================================================

`timescale 1ps/1ps

module ddr4_jedec_dram_model #(
  parameter int DQ_WIDTH       = 40,
  parameter int DM_WIDTH       = 5,
  parameter int NUM_RANKS      = 1,
  parameter int BG_WIDTH       = 2,
  parameter int BA_WIDTH       = 2,
  parameter int ROW_WIDTH      = 16,
  parameter int COL_WIDTH      = 10,
  parameter int MEM_SIZE_WORDS = 65536,

  // Configurable AC timing minimums (in CK cycles)
  parameter int T_RCD          = 11,
  parameter int T_RP           = 11,
  parameter int T_RAS          = 28,
  parameter int T_RC           = 39,
  parameter int T_RRD_S        = 4,
  parameter int T_RRD_L        = 5,
  parameter int T_FAW          = 16,
  parameter int T_CCD_S        = 4,
  parameter int T_CCD_L        = 5,
  parameter int T_WTR_S        = 2,
  parameter int T_WTR_L        = 6,
  parameter int T_RTP          = 6,
  parameter int T_WR           = 12,
  parameter int T_RFC          = 128,
  parameter int T_MRD          = 8,
  parameter int T_MOD          = 24,
  parameter int T_ZQINIT       = 64,
  parameter int T_ZQCS         = 32,
  parameter int T_XPR          = 16,
  parameter int T_XS           = 16,
  parameter int T_XP           = 5,
  parameter int T_CKE          = 4,
  parameter int T_REFI_MAX_CK  = 9360,

  parameter int CHECK_TIMING   = 1,
  parameter int CHECK_REFI     = 1,
  parameter int VERBOSE        = 0
) (
  input  logic                  ddr_ck_t,
  input  logic                  ddr_ck_c,
  input  logic [NUM_RANKS-1:0]  ddr_cke,
  input  logic [NUM_RANKS-1:0]  ddr_cs_n,
  input  logic                  ddr_act_n,
  input  logic [16:0]           ddr_addr,
  input  logic [BA_WIDTH-1:0]   ddr_ba,
  input  logic [BG_WIDTH-1:0]   ddr_bg,
  input  logic [NUM_RANKS-1:0]  ddr_odt,
  input  logic                  ddr_reset_n,
  input  logic                  ddr_par,
  inout  wire  [DQ_WIDTH-1:0]   ddr_dq,
  inout  wire  [DM_WIDTH-1:0]   ddr_dqs_t,
  inout  wire  [DM_WIDTH-1:0]   ddr_dqs_c,
  input  logic [DM_WIDTH-1:0]   ddr_dm_n,
  output logic                  ddr_alert_n
);

  // ---------------------------------------------------------------------------
  // Local Constants & Types
  // ---------------------------------------------------------------------------
  localparam int NUM_BG    = (1 << BG_WIDTH);
  localparam int NUM_BA    = (1 << BA_WIDTH);
  localparam int NUM_BANKS = NUM_BG * NUM_BA;
  localparam longint NEVER = -64'sd1000000;

  typedef enum logic [4:0] {
    CMD_DES   = 5'd0,
    CMD_NOP   = 5'd1,
    CMD_ACT   = 5'd2,
    CMD_MRS   = 5'd3,
    CMD_REF   = 5'd4,
    CMD_PRE   = 5'd5,
    CMD_PREA  = 5'd6,
    CMD_WR    = 5'd7,
    CMD_WRA   = 5'd8,
    CMD_RD    = 5'd9,
    CMD_RDA   = 5'd10,
    CMD_ZQCL  = 5'd11,
    CMD_ZQCS  = 5'd12,
    CMD_SRE   = 5'd13,
    CMD_SRX   = 5'd14,
    CMD_PDE   = 5'd15,
    CMD_PDX   = 5'd16,
    CMD_ILLEGAL = 5'd17
  } ddr4_cmd_e;

  typedef struct {
    int     rk;
    int     bg;
    int     ba;
    int     row;
    int     col;
    int     burst_len;   // 4 or 8
    int     burst_type;  // 0=sequential, 1=interleaved
    longint pream_ck;
    longint start_ck;
    bit     mpr_mode;
    int     mpr_loc;     // 0..3
    int     mpr_fmt;     // 0=serial, 1=parallel, 2=staggered
  } rd_tx_t;

  typedef struct {
    int     rk;
    int     bg;
    int     ba;
    int     row;
    int     col;
    int     burst_len;   // 4 or 8
    int     burst_type;  // 0=sequential, 1=interleaved
    longint start_ck;
    bit     dm_en;
  } wr_tx_t;

  typedef struct {
    int     rk;
    int     bk;
    longint exec_ck;
  } autopre_ev_t;

  // ---------------------------------------------------------------------------
  // Sparse Memory Array & Diagnostics
  // ---------------------------------------------------------------------------
  bit [DQ_WIDTH-1:0] mem [longint unsigned];

  int unsigned timing_err_cnt    = 0;
  int unsigned ca_parity_err_cnt = 0;
  int unsigned rd_cmd_cnt        = 0;
  int unsigned wr_cmd_cnt        = 0;
  int unsigned act_cmd_cnt       = 0;
  int unsigned ref_cmd_cnt       = 0;
  longint      ck_cnt            = 64'sd0;

  // CA Parity error-injection & alert pulse control
  bit          inject_par_err_once  = 1'b0;
  bit          expect_ca_parity_err = 1'b0;
  int          alert_pulse_cnt      = 0;
  int          alert_delay_cnt      = 0;

  // ---------------------------------------------------------------------------
  // Per-Rank & Per-Bank State
  // ---------------------------------------------------------------------------
  logic [13:0] mr0 [NUM_RANKS];
  logic [13:0] mr1 [NUM_RANKS];
  logic [13:0] mr2 [NUM_RANKS];
  logic [13:0] mr3 [NUM_RANKS];
  logic [13:0] mr4 [NUM_RANKS];
  logic [13:0] mr5 [NUM_RANKS];
  logic [13:0] mr6 [NUM_RANKS];

  // MPR Page 0 default patterns per JESD79-4
  logic [7:0] mpr_reg [NUM_RANKS][4];

  bit                  bank_open      [NUM_RANKS][NUM_BANKS];
  int                  bank_row       [NUM_RANKS][NUM_BANKS];
  longint              last_act_ck    [NUM_RANKS][NUM_BANKS];
  longint              last_pre_ck    [NUM_RANKS][NUM_BANKS];
  longint              last_rd_ck     [NUM_RANKS][NUM_BANKS];
  longint              last_wr_ck     [NUM_RANKS][NUM_BANKS];
  int                  last_wr_bl     [NUM_RANKS][NUM_BANKS];

  longint              bg_last_act_ck [NUM_RANKS][NUM_BG];
  longint              bg_last_rd_ck  [NUM_RANKS][NUM_BG];
  longint              bg_last_wr_ck  [NUM_RANKS][NUM_BG];

  longint              rk_last_act_ck [NUM_RANKS];
  longint              faw_hist       [NUM_RANKS][4];
  longint              rk_last_rd_ck  [NUM_RANKS];
  longint              rk_last_wr_ck  [NUM_RANKS];
  int                  rk_last_wr_bl  [NUM_RANKS];
  longint              rk_last_ref_ck [NUM_RANKS];
  longint              rk_last_mrs_ck [NUM_RANKS];
  longint              rk_last_zqcl_ck[NUM_RANKS];
  longint              rk_last_zqcs_ck[NUM_RANKS];
  longint              rk_rst_exit_ck [NUM_RANKS];
  longint              rk_srx_ck      [NUM_RANKS];
  longint              rk_pdx_ck      [NUM_RANKS];
  longint              rk_cke_chg_ck  [NUM_RANKS];

  bit                  in_self_refresh[NUM_RANKS];
  bit                  in_power_down  [NUM_RANKS];
  bit                  post_reset_wait[NUM_RANKS];
  bit                  rk_ref_watch_arm[NUM_RANKS];
  longint              rk_ref_idle_ck [NUM_RANKS];
  logic [NUM_RANKS-1:0] cke_prev;

  // Queues for active/pending transfers & auto-precharge events
  rd_tx_t      rd_q[$];
  wr_tx_t      wr_q[$];
  autopre_ev_t ap_q[$];

  // Active read/write state for negedge capture/drive
  bit                  rd_active_neg;
  rd_tx_t              rd_cur_neg;
  int                  rd_beat_neg;

  bit                  wr_active_neg;
  wr_tx_t              wr_cur_neg;
  int                  wr_beat_neg;

  // Bidirectional pin drivers
  logic                dq_oe;
  logic [DQ_WIDTH-1:0] dq_drv;
  logic                dqs_oe;
  logic [DM_WIDTH-1:0] dqs_t_drv;
  logic [DM_WIDTH-1:0] dqs_c_drv;

  // Write Leveling feedback per byte lane
  logic [DM_WIDTH-1:0] wlvl_fb;
  logic                wlvl_en_any;

  // ---------------------------------------------------------------------------
  // Helper Functions
  // ---------------------------------------------------------------------------
  function automatic longint unsigned make_addr(
    input int rk,
    input int bg,
    input int ba,
    input int row,
    input int col
  );
    logic [7:0]  rk_b;
    logic [7:0]  bg_b;
    logic [7:0]  ba_b;
    logic [23:0] row_b;
    logic [15:0] col_b;
    rk_b  = rk[7:0];
    bg_b  = bg[7:0];
    ba_b  = ba[7:0];
    row_b = row[23:0];
    col_b = col[15:0];
    return {rk_b, bg_b, ba_b, row_b, col_b};
  endfunction

  function automatic int bank_idx(input int bg, input int ba);
    return (bg * NUM_BA) + ba;
  endfunction

  function automatic int get_cl(input int rk);
    logic [4:0] code;
    code = {mr0[rk][12], mr0[rk][6:4], mr0[rk][2]};
    case (code)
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
      5'b10000: return 25;
      5'b10001: return 26;
      5'b10010: return 27;
      5'b10011: return 28;
      5'b10100: return 29;
      5'b10101: return 30;
      5'b10110: return 31;
      5'b10111: return 32;
      default:  return 11;
    endcase
  endfunction

  function automatic int get_al(input int rk);
    int cl;
    cl = get_cl(rk);
    case (mr1[rk][4:3])
      2'b00:   return 0;
      2'b01:   return (cl > 1) ? (cl - 1) : 0;
      2'b10:   return (cl > 2) ? (cl - 2) : 0;
      default: return 0;
    endcase
  endfunction

  function automatic int get_cwl(input int rk);
    case (mr2[rk][5:3])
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

  function automatic int get_ca_parity_lat(input int rk);
    case (mr5[rk][2:0])
      3'b001:  return 4;
      3'b010:  return 5;
      3'b011:  return 6;
      3'b100:  return 8;
      default: return 0;
    endcase
  endfunction

  task automatic arm_ca_parity_err_injection();
    inject_par_err_once  = 1'b1;
    expect_ca_parity_err = 1'b1;
  endtask

  function automatic int get_burst_len(input int rk, input logic a12);
    case (mr0[rk][1:0])
      2'b00:   return 8;
      2'b01:   return a12 ? 8 : 4;
      2'b10:   return 4;
      default: return 8;
    endcase
  endfunction

  function automatic int get_beat_col(
    input int base_col,
    input int beat_idx,
    input int burst_len,
    input int burst_type
  );
    int low3;
    int base_low3;
    base_low3 = base_col & 3'h7;
    if (burst_len == 4) begin
      if (burst_type == 0) begin
        // Sequential BC4 wraps within 4-beat boundary
        low3 = (base_low3 & 3'h4) | ((base_low3 + beat_idx) & 3'h3);
      end else begin
        low3 = base_low3 ^ (beat_idx & 3'h3);
      end
    end else begin
      if (burst_type == 0) begin
        low3 = (base_low3 + beat_idx) & 3'h7;
      end else begin
        low3 = base_low3 ^ (beat_idx & 3'h7);
      end
    end
    return (base_col & ~32'h7) | low3;
  endfunction

  function automatic logic [DQ_WIDTH-1:0] compute_rd_beat(
    input rd_tx_t tx,
    input int     beat_idx
  );
    logic [DQ_WIDTH-1:0] data_out;
    logic [7:0]          pat;
    int                  col_eff;
    longint unsigned     key;

    if (tx.mpr_mode) begin
      pat = mpr_reg[tx.rk][tx.mpr_loc & 2'h3];
      case (tx.mpr_fmt)
        2'b00: begin
          // Serial format: UI bit replicated across all DQ lanes
          data_out = {DQ_WIDTH{pat[beat_idx & 3'h7]}};
        end
        2'b01: begin
          // Parallel format: 8-bit MPR pattern repeated across every byte lane
          for (int l = 0; l < DM_WIDTH; l++) begin
            data_out[l*8 +: 8] = pat;
          end
        end
        default: begin
          // Staggered format: rotate pattern per lane
          for (int l = 0; l < DM_WIDTH; l++) begin
            data_out[l*8 +: 8] = {8{pat[(beat_idx + l) & 3'h7]}};
          end
        end
      endcase
    end else begin
      col_eff = get_beat_col(tx.col, beat_idx, tx.burst_len, tx.burst_type);
      key     = make_addr(tx.rk, tx.bg, tx.ba, tx.row, col_eff);
      if (mem.exists(key)) begin
        data_out = mem[key];
      end else begin
        data_out = '0;
      end
    end
    return data_out;
  endfunction

  task automatic write_beat_to_mem(
    input wr_tx_t              tx,
    input int                  beat_idx,
    input logic [DQ_WIDTH-1:0] dq_in,
    input logic [DM_WIDTH-1:0] dm_n_in
  );
    int                  col_eff;
    longint unsigned     key;
    bit [DQ_WIDTH-1:0]   cur_word;
    bit [DQ_WIDTH-1:0]   new_word;

    col_eff  = get_beat_col(tx.col, beat_idx, tx.burst_len, tx.burst_type);
    key      = make_addr(tx.rk, tx.bg, tx.ba, tx.row, col_eff);
    cur_word = mem.exists(key) ? mem[key] : '0;
    new_word = cur_word;

    for (int lane = 0; lane < DM_WIDTH; lane++) begin
      // DM_n is active-low: 0 = mask (keep existing), 1 = write
      if (!tx.dm_en || (dm_n_in[lane] === 1'b1)) begin
        new_word[lane*8 +: 8] = dq_in[lane*8 +: 8];
      end
    end
    mem[key] = new_word;
  endtask

  task automatic report_timing_err(input string msg);
    if (CHECK_TIMING != 0) begin
      timing_err_cnt++;
      $error("[DDR4_MODEL][%0t][CK=%0d] TIMING/PROTOCOL VIOLATION: %s", $time, ck_cnt, msg);
    end
  endtask

  // ---------------------------------------------------------------------------
  // Backdoor Memory Access Tasks (for Testbench Scoreboard & ECC Fault Injection)
  // ---------------------------------------------------------------------------
  task automatic mem_write(
    input int                  rk,
    input int                  bg,
    input int                  ba,
    input int                  row,
    input int                  col,
    input logic [DQ_WIDTH-1:0] data
  );
    longint unsigned key;
    key = make_addr(rk, bg, ba, row, col);
    mem[key] = data;
  endtask

  task automatic mem_read(
    input  int                  rk,
    input  int                  bg,
    input  int                  ba,
    input  int                  row,
    input  int                  col,
    output logic [DQ_WIDTH-1:0] data
  );
    longint unsigned key;
    key = make_addr(rk, bg, ba, row, col);
    data = mem.exists(key) ? mem[key] : '0;
  endtask

  task automatic inject_bit_flip(
    input int rk,
    input int bg,
    input int ba,
    input int row,
    input int col,
    input int bit_pos
  );
    longint unsigned   key;
    bit [DQ_WIDTH-1:0] word;
    if (bit_pos >= 0 && bit_pos < DQ_WIDTH) begin
      key       = make_addr(rk, bg, ba, row, col);
      word      = mem.exists(key) ? mem[key] : '0;
      word[bit_pos] = ~word[bit_pos];
      mem[key]  = word;
    end
  endtask

  task automatic mem_clear();
    mem.delete();
  endtask

  // ---------------------------------------------------------------------------
  // Reset State Task
  // ---------------------------------------------------------------------------
  task automatic reset_all_state();
    dq_oe         = 1'b0;
    dq_drv        = '0;
    dqs_oe        = 1'b0;
    dqs_t_drv     = '0;
    dqs_c_drv     = '1;
    rd_active_neg = 1'b0;
    wr_active_neg = 1'b0;
    alert_pulse_cnt = 0;
    alert_delay_cnt = 0;
    ddr_alert_n     = 1'b1;
    rd_q.delete();
    wr_q.delete();
    ap_q.delete();
    cke_prev      = '0;

    for (int rk = 0; rk < NUM_RANKS; rk++) begin
      mr0[rk] = 14'h0000;
      mr1[rk] = 14'h0000;
      mr2[rk] = 14'h0000;
      mr3[rk] = 14'h0000;
      mr4[rk] = 14'h0000;
      mr5[rk] = 14'h0400; // A10=1: DM enabled by default per JESD79-4
      mr6[rk] = 14'h0000;

      mpr_reg[rk][0] = 8'b0101_0101;
      mpr_reg[rk][1] = 8'b0011_0011;
      mpr_reg[rk][2] = 8'b0000_1111;
      mpr_reg[rk][3] = 8'b0000_0000;

      rk_last_act_ck[rk]  = NEVER;
      rk_last_rd_ck[rk]   = NEVER;
      rk_last_wr_ck[rk]   = NEVER;
      rk_last_wr_bl[rk]   = 8;
      rk_last_ref_ck[rk]  = NEVER;
      rk_last_mrs_ck[rk]  = NEVER;
      rk_last_zqcl_ck[rk] = NEVER;
      rk_last_zqcs_ck[rk] = NEVER;
      rk_rst_exit_ck[rk]  = NEVER;
      rk_srx_ck[rk]       = NEVER;
      rk_pdx_ck[rk]       = NEVER;
      rk_cke_chg_ck[rk]   = NEVER;

      in_self_refresh[rk]  = 1'b0;
      in_power_down[rk]    = 1'b0;
      post_reset_wait[rk]  = 1'b1;
      rk_ref_watch_arm[rk] = 1'b0;
      rk_ref_idle_ck[rk]   = 64'sd0;

      for (int i = 0; i < 4; i++) begin
        faw_hist[rk][i] = NEVER;
      end
      for (int bg = 0; bg < NUM_BG; bg++) begin
        bg_last_act_ck[rk][bg] = NEVER;
        bg_last_rd_ck[rk][bg]  = NEVER;
        bg_last_wr_ck[rk][bg]  = NEVER;
      end
      for (int bk = 0; bk < NUM_BANKS; bk++) begin
        bank_open[rk][bk]   = 1'b0;
        bank_row[rk][bk]    = 0;
        last_act_ck[rk][bk] = NEVER;
        last_pre_ck[rk][bk] = NEVER;
        last_rd_ck[rk][bk]  = NEVER;
        last_wr_ck[rk][bk]  = NEVER;
        last_wr_bl[rk][bk]  = 8;
      end
    end
  endtask

  initial begin
    ddr_alert_n = 1'b1;
    reset_all_state();
  end

  // ---------------------------------------------------------------------------
  // Write Leveling Mode Detection & Per-Lane DQS Sampling
  // ---------------------------------------------------------------------------
  always_comb begin
    wlvl_en_any = 1'b0;
    for (int rk = 0; rk < NUM_RANKS; rk++) begin
      if (mr1[rk][7]) wlvl_en_any = 1'b1;
    end
  end

  genvar g_lane;
  generate
    for (g_lane = 0; g_lane < DM_WIDTH; g_lane++) begin : gen_wlvl
      always @(posedge ddr_dqs_t[g_lane] or negedge ddr_reset_n) begin
        if (!ddr_reset_n) begin
          wlvl_fb[g_lane] <= 1'b0;
        end else if (wlvl_en_any) begin
          wlvl_fb[g_lane] <= ddr_ck_t;
        end
      end
    end
  endgenerate

  // Continuous pin assignments
  logic [DQ_WIDTH-1:0] wlvl_dq_vec;
  always_comb begin
    for (int l = 0; l < DM_WIDTH; l++) begin
      wlvl_dq_vec[l*8 +: 8] = {8{wlvl_fb[l]}};
    end
  end

  assign ddr_dq    = dq_oe ? dq_drv : (wlvl_en_any ? wlvl_dq_vec : {DQ_WIDTH{1'bz}});
  assign ddr_dqs_t = dqs_oe ? dqs_t_drv : {DM_WIDTH{1'bz}};
  assign ddr_dqs_c = dqs_oe ? dqs_c_drv : {DM_WIDTH{1'bz}};

  // ---------------------------------------------------------------------------
  // Command Decoder Function
  // ---------------------------------------------------------------------------
  function automatic ddr4_cmd_e decode_cmd(
    input int   rk,
    input logic cke_cur,
    input logic cke_old,
    input logic cs_n,
    input logic act_n,
    input logic [16:0] addr
  );
    logic ras_n, cas_n, we_n;
    ras_n = addr[16];
    cas_n = addr[15];
    we_n  = addr[14];

    // CKE falling edge: SRE or PDE
    if (cke_old === 1'b1 && cke_cur === 1'b0) begin
      if (cs_n === 1'b0 && act_n === 1'b1 && {ras_n, cas_n, we_n} === 3'b001) begin
        return CMD_SRE;
      end else if (cs_n === 1'b1 || (cs_n === 1'b0 && act_n === 1'b1 && {ras_n, cas_n, we_n} === 3'b111)) begin
        return CMD_PDE;
      end else begin
        return CMD_ILLEGAL;
      end
    end

    // CKE rising edge: SRX, PDX, or post-reset enable
    if (cke_old === 1'b0 && cke_cur === 1'b1) begin
      if (in_self_refresh[rk]) return CMD_SRX;
      if (in_power_down[rk])   return CMD_PDX;
      return CMD_DES;
    end

    // CKE low steady
    if (cke_cur === 1'b0) begin
      if (cs_n === 1'b1) return CMD_DES;
      if (act_n === 1'b1 && {ras_n, cas_n, we_n} === 3'b111) return CMD_NOP;
      return CMD_ILLEGAL;
    end

    // CKE high steady
    if (cs_n === 1'b1) return CMD_DES;

    if (act_n === 1'b0) return CMD_ACT;

    case ({ras_n, cas_n, we_n})
      3'b000:  return CMD_MRS;
      3'b001:  return CMD_REF;
      3'b010:  return addr[10] ? CMD_PREA : CMD_PRE;
      3'b100:  return addr[10] ? CMD_WRA  : CMD_WR;
      3'b101:  return addr[10] ? CMD_RDA  : CMD_RD;
      3'b110:  return addr[10] ? CMD_ZQCL : CMD_ZQCS;
      3'b111:  return CMD_NOP;
      default: return CMD_ILLEGAL;
    endcase
  endfunction

  // ---------------------------------------------------------------------------
  // Main Positive CK Edge Process: Command Decode, Timing Checks, Data Drive/Sample
  // ---------------------------------------------------------------------------
  always @(posedge ddr_ck_t or negedge ddr_reset_n) begin
    if (!ddr_reset_n) begin
      reset_all_state();
    end else begin
      ck_cnt = ck_cnt + 1;

      // 0. Update DRAM ALERT_n pulse generator (delayed by CA Parity Latency PL, held low 16 CK)
      if (alert_delay_cnt > 0) begin
        alert_delay_cnt--;
        if (alert_delay_cnt == 0) begin
          alert_pulse_cnt = 16;
          ddr_alert_n     <= 1'b0;
        end
      end else if (alert_pulse_cnt > 0) begin
        alert_pulse_cnt--;
        if (alert_pulse_cnt == 0) begin
          ddr_alert_n <= 1'b1;
        end else begin
          ddr_alert_n <= 1'b0;
        end
      end

      // 0b. Multi-rank Write Leveling DQ feedback contention check
      if (NUM_RANKS > 1) begin
        int wlvl_drv_rks;
        wlvl_drv_rks = 0;
        for (int r_w = 0; r_w < NUM_RANKS; r_w++) begin
          if (mr1[r_w][7] && !mr1[r_w][12]) wlvl_drv_rks++;
        end
        if (wlvl_drv_rks > 1) begin
          report_timing_err("Multi-rank Write Leveling DQ contention: multiple ranks have MR1[7]=1 with Qoff=0");
        end
      end

      // 1. Execute any scheduled Auto-Precharge events due at this CK
      for (int i = ap_q.size() - 1; i >= 0; i--) begin
        if (ck_cnt >= ap_q[i].exec_ck) begin
          bank_open[ap_q[i].rk][ap_q[i].bk]   = 1'b0;
          last_pre_ck[ap_q[i].rk][ap_q[i].bk] = ck_cnt;
          ap_q.delete(i);
        end
      end

      // 2. Capture even write beats on posedge CK
      wr_active_neg = 1'b0;
      for (int i = 0; i < wr_q.size(); i++) begin
        if (ck_cnt >= wr_q[i].start_ck &&
            ck_cnt <  wr_q[i].start_ck + (wr_q[i].burst_len / 2)) begin
          int beat_even;
          beat_even = int'(ck_cnt - wr_q[i].start_ck) * 2;
          write_beat_to_mem(wr_q[i], beat_even, ddr_dq, ddr_dm_n);
          wr_active_neg = 1'b1;
          wr_cur_neg    = wr_q[i];
          wr_beat_neg   = beat_even + 1;
        end
      end
      // Retire completed writes
      for (int i = wr_q.size() - 1; i >= 0; i--) begin
        if (ck_cnt >= wr_q[i].start_ck + (wr_q[i].burst_len / 2)) begin
          wr_q.delete(i);
        end
      end

      // 3. Process Commands per Rank
      for (int rk = 0; rk < NUM_RANKS; rk++) begin
        ddr4_cmd_e cmd;
        int bg_i, ba_i, bk_i, row_i, col_i, bl_i, wl_i, rl_i;

        // Track CKE transitions & tCKE
        if (ddr_cke[rk] !== cke_prev[rk]) begin
          if (rk_cke_chg_ck[rk] != NEVER && (ck_cnt - rk_cke_chg_ck[rk]) < T_CKE) begin
            report_timing_err($sformatf("Rank %0d tCKE violation: delta=%0d < %0d",
                                        rk, ck_cnt - rk_cke_chg_ck[rk], T_CKE));
          end
          rk_cke_chg_ck[rk] = ck_cnt;
          if (cke_prev[rk] === 1'b0 && ddr_cke[rk] === 1'b1 && post_reset_wait[rk]) begin
            rk_rst_exit_ck[rk] = ck_cnt;
            post_reset_wait[rk] = 1'b0;
          end
        end

        cmd   = decode_cmd(rk, ddr_cke[rk], cke_prev[rk], ddr_cs_n[rk], ddr_act_n, ddr_addr);
        bg_i  = int'(ddr_bg);
        ba_i  = int'(ddr_ba);
        bk_i  = bank_idx(bg_i, ba_i);
        row_i = int'(ddr_addr[ROW_WIDTH-1:0]);
        col_i = int'(ddr_addr[COL_WIDTH-1:0]);
        wl_i  = get_cwl(rk) + get_al(rk);
        rl_i  = get_cl(rk)  + get_al(rk);

        // JESD79-4 CA Parity Check (when MR5[2:0] != 0 and CS_n == 0 while CKE == 1)
        if ((get_ca_parity_lat(rk) > 0) && (cke_prev[rk] === 1'b1) &&
            (ddr_cke[rk] === 1'b1) && (ddr_cs_n[rk] === 1'b0)) begin
          logic exp_par;
          logic obs_par;
          exp_par = ^{ddr_act_n, ddr_bg, ddr_ba, ddr_addr};
          obs_par = ddr_par ^ inject_par_err_once;
          if (inject_par_err_once) begin
            inject_par_err_once = 1'b0;
          end
          if (obs_par !== exp_par) begin
            ca_parity_err_cnt++;
            mr5[rk][4] = 1'b1; // Set MR5 CA Parity Error Status
            if (alert_delay_cnt == 0 && alert_pulse_cnt == 0) begin
              alert_delay_cnt = get_ca_parity_lat(rk);
            end
            if (!expect_ca_parity_err) begin
              report_timing_err($sformatf("Rank %0d CA parity error: exp=%b got=%b (cmd=%s)",
                                          rk, exp_par, obs_par, cmd.name()));
            end else begin
              expect_ca_parity_err = 1'b0;
            end
            // Per JESD79-4, DRAM ignores the command with bad CA parity!
            cmd = CMD_DES;
          end
        end

        // tREFI Refresh Starvation Watchdog (allows up to 9 * T_REFI_MAX_CK per JESD79-4 max 8 postponed)
        if (!rk_ref_watch_arm[rk] && (rk_last_zqcl_ck[rk] != NEVER) &&
            ((ck_cnt - rk_last_zqcl_ck[rk]) >= T_ZQINIT)) begin
          rk_ref_watch_arm[rk] = 1'b1;
          rk_ref_idle_ck[rk]   = 64'sd0;
        end
        if ((cmd == CMD_REF) || in_self_refresh[rk] || mr1[rk][7] || mr3[rk][2] || mr6[rk][7]) begin
          rk_ref_idle_ck[rk] = 64'sd0;
        end else if (rk_ref_watch_arm[rk]) begin
          rk_ref_idle_ck[rk] = rk_ref_idle_ck[rk] + 64'sd1;
          if ((CHECK_REFI != 0) && (rk_ref_idle_ck[rk] > longint'(9 * T_REFI_MAX_CK))) begin
            report_timing_err($sformatf("Rank %0d tREFI refresh starvation: %0d CK elapsed without REF (limit %0d CK)",
                                        rk, rk_ref_idle_ck[rk], 9 * T_REFI_MAX_CK));
            rk_ref_idle_ck[rk] = 64'sd0;
          end
        end

        // Global timing guards for active commands (non-DES, non-NOP, non-SRX, non-PDX)
        if (!(cmd inside {CMD_DES, CMD_NOP, CMD_SRX, CMD_PDX, CMD_PDE})) begin
          if (in_self_refresh[rk] || in_power_down[rk]) begin
            report_timing_err($sformatf("Rank %0d command %s issued during SR/PD", rk, cmd.name()));
          end
          if (rk_rst_exit_ck[rk] != NEVER && (ck_cnt - rk_rst_exit_ck[rk]) < T_XPR) begin
            report_timing_err($sformatf("Rank %0d tXPR violation on %s: delta=%0d < %0d",
                                        rk, cmd.name(), ck_cnt - rk_rst_exit_ck[rk], T_XPR));
          end
          if (rk_srx_ck[rk] != NEVER && (ck_cnt - rk_srx_ck[rk]) < T_XS) begin
            report_timing_err($sformatf("Rank %0d tXS violation on %s: delta=%0d < %0d",
                                        rk, cmd.name(), ck_cnt - rk_srx_ck[rk], T_XS));
          end
          if (rk_pdx_ck[rk] != NEVER && (ck_cnt - rk_pdx_ck[rk]) < T_XP) begin
            report_timing_err($sformatf("Rank %0d tXP violation on %s: delta=%0d < %0d",
                                        rk, cmd.name(), ck_cnt - rk_pdx_ck[rk], T_XP));
          end
          if (rk_last_ref_ck[rk] != NEVER && (ck_cnt - rk_last_ref_ck[rk]) < T_RFC) begin
            report_timing_err($sformatf("Rank %0d tRFC violation on %s: delta=%0d < %0d",
                                        rk, cmd.name(), ck_cnt - rk_last_ref_ck[rk], T_RFC));
          end
          if (rk_last_zqcl_ck[rk] != NEVER && (ck_cnt - rk_last_zqcl_ck[rk]) < T_ZQINIT) begin
            report_timing_err($sformatf("Rank %0d tZQinit violation on %s: delta=%0d < %0d",
                                        rk, cmd.name(), ck_cnt - rk_last_zqcl_ck[rk], T_ZQINIT));
          end
          if (rk_last_zqcs_ck[rk] != NEVER && (ck_cnt - rk_last_zqcs_ck[rk]) < T_ZQCS) begin
            report_timing_err($sformatf("Rank %0d tZQCS violation on %s: delta=%0d < %0d",
                                        rk, cmd.name(), ck_cnt - rk_last_zqcs_ck[rk], T_ZQCS));
          end
          if (cmd == CMD_MRS) begin
            if (rk_last_mrs_ck[rk] != NEVER && (ck_cnt - rk_last_mrs_ck[rk]) < T_MRD) begin
              report_timing_err($sformatf("Rank %0d tMRD violation: delta=%0d < %0d",
                                          rk, ck_cnt - rk_last_mrs_ck[rk], T_MRD));
            end
          end else begin
            if (rk_last_mrs_ck[rk] != NEVER && (ck_cnt - rk_last_mrs_ck[rk]) < T_MOD) begin
              report_timing_err($sformatf("Rank %0d tMOD violation on %s: delta=%0d < %0d",
                                          rk, cmd.name(), ck_cnt - rk_last_mrs_ck[rk], T_MOD));
            end
          end
        end

        // Execute Command
        case (cmd)
          CMD_DES, CMD_NOP: begin
            // No operation
          end

          CMD_ILLEGAL: begin
            report_timing_err($sformatf("Rank %0d illegal command encoding (CKE=%b CS_n=%b ACT_n=%b A16:14=%b)",
                                        rk, ddr_cke[rk], ddr_cs_n[rk], ddr_act_n, ddr_addr[16:14]));
          end

          CMD_MRS: begin
            logic [2:0] mr_sel;
            mr_sel = {ddr_bg[0], ddr_ba[1:0]};
            case (mr_sel)
              3'd0: mr0[rk] = ddr_addr[13:0];
              3'd1: mr1[rk] = ddr_addr[13:0];
              3'd2: mr2[rk] = ddr_addr[13:0];
              3'd3: mr3[rk] = ddr_addr[13:0];
              3'd4: mr4[rk] = ddr_addr[13:0];
              3'd5: mr5[rk] = ddr_addr[13:0];
              3'd6: mr6[rk] = ddr_addr[13:0];
              default: ;
            endcase
            rk_last_mrs_ck[rk] = ck_cnt;
            if (VERBOSE) $display("[DDR4_MODEL][CK=%0d] Rank %0d MRS MR%0d = 14'h%04h",
                                  ck_cnt, rk, mr_sel, ddr_addr[13:0]);
          end

          CMD_ACT: begin
            act_cmd_cnt++;
            if (bank_open[rk][bk_i]) begin
              report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d ACT to already open bank", rk, bg_i, ba_i));
            end
            if (last_pre_ck[rk][bk_i] != NEVER && (ck_cnt - last_pre_ck[rk][bk_i]) < T_RP) begin
              report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d tRP violation: delta=%0d < %0d",
                                          rk, bg_i, ba_i, ck_cnt - last_pre_ck[rk][bk_i], T_RP));
            end
            if (last_act_ck[rk][bk_i] != NEVER && (ck_cnt - last_act_ck[rk][bk_i]) < T_RC) begin
              report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d tRC violation: delta=%0d < %0d",
                                          rk, bg_i, ba_i, ck_cnt - last_act_ck[rk][bk_i], T_RC));
            end
            if (rk_last_act_ck[rk] != NEVER && (ck_cnt - rk_last_act_ck[rk]) < T_RRD_S) begin
              report_timing_err($sformatf("Rank %0d tRRD_S violation: delta=%0d < %0d",
                                          rk, ck_cnt - rk_last_act_ck[rk], T_RRD_S));
            end
            if (bg_last_act_ck[rk][bg_i] != NEVER && (ck_cnt - bg_last_act_ck[rk][bg_i]) < T_RRD_L) begin
              report_timing_err($sformatf("Rank %0d BG=%0d tRRD_L violation: delta=%0d < %0d",
                                          rk, bg_i, ck_cnt - bg_last_act_ck[rk][bg_i], T_RRD_L));
            end
            if (faw_hist[rk][3] != NEVER && (ck_cnt - faw_hist[rk][3]) < T_FAW) begin
              report_timing_err($sformatf("Rank %0d tFAW violation: delta=%0d < %0d",
                                          rk, ck_cnt - faw_hist[rk][3], T_FAW));
            end

            bank_open[rk][bk_i]      = 1'b1;
            bank_row[rk][bk_i]       = row_i;
            last_act_ck[rk][bk_i]    = ck_cnt;
            bg_last_act_ck[rk][bg_i] = ck_cnt;
            rk_last_act_ck[rk]       = ck_cnt;
            faw_hist[rk][3]          = faw_hist[rk][2];
            faw_hist[rk][2]          = faw_hist[rk][1];
            faw_hist[rk][1]          = faw_hist[rk][0];
            faw_hist[rk][0]          = ck_cnt;
          end

          CMD_PRE: begin
            if (bank_open[rk][bk_i]) begin
              if ((ck_cnt - last_act_ck[rk][bk_i]) < T_RAS) begin
                report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d tRAS violation: delta=%0d < %0d",
                                            rk, bg_i, ba_i, ck_cnt - last_act_ck[rk][bk_i], T_RAS));
              end
              if (last_rd_ck[rk][bk_i] >= last_act_ck[rk][bk_i] &&
                  (ck_cnt - last_rd_ck[rk][bk_i]) < T_RTP) begin
                report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d tRTP violation: delta=%0d < %0d",
                                            rk, bg_i, ba_i, ck_cnt - last_rd_ck[rk][bk_i], T_RTP));
              end
              if (last_wr_ck[rk][bk_i] >= last_act_ck[rk][bk_i]) begin
                longint wr_end_ck;
                wr_end_ck = last_wr_ck[rk][bk_i] + wl_i + (last_wr_bl[rk][bk_i] / 2);
                if ((ck_cnt - wr_end_ck) < T_WR) begin
                  report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d tWR violation: delta=%0d < %0d",
                                              rk, bg_i, ba_i, ck_cnt - wr_end_ck, T_WR));
                end
              end
              bank_open[rk][bk_i]   = 1'b0;
              last_pre_ck[rk][bk_i] = ck_cnt;
            end
          end

          CMD_PREA: begin
            for (int b = 0; b < NUM_BANKS; b++) begin
              if (bank_open[rk][b]) begin
                if ((ck_cnt - last_act_ck[rk][b]) < T_RAS) begin
                  report_timing_err($sformatf("Rank %0d Bank %0d PREA tRAS violation: delta=%0d < %0d",
                                              rk, b, ck_cnt - last_act_ck[rk][b], T_RAS));
                end
                if (last_rd_ck[rk][b] >= last_act_ck[rk][b] &&
                    (ck_cnt - last_rd_ck[rk][b]) < T_RTP) begin
                  report_timing_err($sformatf("Rank %0d Bank %0d PREA tRTP violation: delta=%0d < %0d",
                                              rk, b, ck_cnt - last_rd_ck[rk][b], T_RTP));
                end
                if (last_wr_ck[rk][b] >= last_act_ck[rk][b]) begin
                  longint wr_end_ck;
                  wr_end_ck = last_wr_ck[rk][b] + wl_i + (last_wr_bl[rk][b] / 2);
                  if ((ck_cnt - wr_end_ck) < T_WR) begin
                    report_timing_err($sformatf("Rank %0d Bank %0d PREA tWR violation: delta=%0d < %0d",
                                                rk, b, ck_cnt - wr_end_ck, T_WR));
                  end
                end
                bank_open[rk][b]   = 1'b0;
                last_pre_ck[rk][b] = ck_cnt;
              end
            end
          end

          CMD_RD, CMD_RDA: begin
            rd_tx_t tx;
            bit     is_mpr;
            rd_cmd_cnt++;
            is_mpr = mr3[rk][2];
            bl_i   = get_burst_len(rk, ddr_addr[12]);

            if (!is_mpr) begin
              if (!bank_open[rk][bk_i]) begin
                report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d RD to closed bank", rk, bg_i, ba_i));
              end
              if (last_act_ck[rk][bk_i] != NEVER && (ck_cnt - last_act_ck[rk][bk_i]) < T_RCD) begin
                report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d RD tRCD violation: delta=%0d < %0d",
                                            rk, bg_i, ba_i, ck_cnt - last_act_ck[rk][bk_i], T_RCD));
              end
            end
            if (rk_last_rd_ck[rk] != NEVER && (ck_cnt - rk_last_rd_ck[rk]) < T_CCD_S) begin
              report_timing_err($sformatf("Rank %0d RD tCCD_S violation: delta=%0d < %0d",
                                          rk, ck_cnt - rk_last_rd_ck[rk], T_CCD_S));
            end
            if (bg_last_rd_ck[rk][bg_i] != NEVER && (ck_cnt - bg_last_rd_ck[rk][bg_i]) < T_CCD_L) begin
              report_timing_err($sformatf("Rank %0d BG=%0d RD tCCD_L violation: delta=%0d < %0d",
                                          rk, bg_i, ck_cnt - bg_last_rd_ck[rk][bg_i], T_CCD_L));
            end
            if (rk_last_wr_ck[rk] != NEVER) begin
              longint wr_end_ck;
              wr_end_ck = rk_last_wr_ck[rk] + wl_i + (rk_last_wr_bl[rk] / 2);
              if ((ck_cnt - wr_end_ck) < T_WTR_S) begin
                report_timing_err($sformatf("Rank %0d RD tWTR_S violation: delta=%0d < %0d",
                                            rk, ck_cnt - wr_end_ck, T_WTR_S));
              end
            end
            if (bg_last_wr_ck[rk][bg_i] != NEVER) begin
              longint bg_wr_end_ck;
              bg_wr_end_ck = bg_last_wr_ck[rk][bg_i] + wl_i + (rk_last_wr_bl[rk] / 2);
              if ((ck_cnt - bg_wr_end_ck) < T_WTR_L) begin
                report_timing_err($sformatf("Rank %0d BG=%0d RD tWTR_L violation: delta=%0d < %0d",
                                            rk, bg_i, ck_cnt - bg_wr_end_ck, T_WTR_L));
              end
            end

            last_rd_ck[rk][bk_i]    = ck_cnt;
            bg_last_rd_ck[rk][bg_i] = ck_cnt;
            rk_last_rd_ck[rk]       = ck_cnt;

            tx.rk         = rk;
            tx.bg         = bg_i;
            tx.ba         = ba_i;
            tx.row        = bank_row[rk][bk_i];
            tx.col        = col_i;
            tx.burst_len  = bl_i;
            tx.burst_type = int'(mr0[rk][3]);
            tx.start_ck   = ck_cnt + rl_i;
            tx.pream_ck   = ck_cnt + rl_i - 1;
            tx.mpr_mode   = is_mpr;
            tx.mpr_loc    = ba_i;
            tx.mpr_fmt    = int'(mr3[rk][12:11]);
            rd_q.push_back(tx);

            if (cmd == CMD_RDA && !is_mpr) begin
              autopre_ev_t ev;
              longint rtp_ck, ras_ck;
              rtp_ck     = ck_cnt + get_al(rk) + T_RTP;
              ras_ck     = last_act_ck[rk][bk_i] + T_RAS;
              ev.rk      = rk;
              ev.bk      = bk_i;
              ev.exec_ck = (rtp_ck > ras_ck) ? rtp_ck : ras_ck;
              ap_q.push_back(ev);
            end
          end

          CMD_WR, CMD_WRA: begin
            wr_tx_t tx;
            wr_cmd_cnt++;
            bl_i = get_burst_len(rk, ddr_addr[12]);

            if (!bank_open[rk][bk_i]) begin
              report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d WR to closed bank", rk, bg_i, ba_i));
            end
            if (last_act_ck[rk][bk_i] != NEVER && (ck_cnt - last_act_ck[rk][bk_i]) < T_RCD) begin
              report_timing_err($sformatf("Rank %0d BG=%0d BA=%0d WR tRCD violation: delta=%0d < %0d",
                                          rk, bg_i, ba_i, ck_cnt - last_act_ck[rk][bk_i], T_RCD));
            end
            if (rk_last_wr_ck[rk] != NEVER && (ck_cnt - rk_last_wr_ck[rk]) < T_CCD_S) begin
              report_timing_err($sformatf("Rank %0d WR tCCD_S violation: delta=%0d < %0d",
                                          rk, ck_cnt - rk_last_wr_ck[rk], T_CCD_S));
            end
            if (bg_last_wr_ck[rk][bg_i] != NEVER && (ck_cnt - bg_last_wr_ck[rk][bg_i]) < T_CCD_L) begin
              report_timing_err($sformatf("Rank %0d BG=%0d WR tCCD_L violation: delta=%0d < %0d",
                                          rk, bg_i, ck_cnt - bg_last_wr_ck[rk][bg_i], T_CCD_L));
            end

            last_wr_ck[rk][bk_i]    = ck_cnt;
            last_wr_bl[rk][bk_i]    = bl_i;
            bg_last_wr_ck[rk][bg_i] = ck_cnt;
            rk_last_wr_ck[rk]       = ck_cnt;
            rk_last_wr_bl[rk]       = bl_i;

            tx.rk         = rk;
            tx.bg         = bg_i;
            tx.ba         = ba_i;
            tx.row        = bank_row[rk][bk_i];
            tx.col        = col_i;
            tx.burst_len  = bl_i;
            tx.burst_type = int'(mr0[rk][3]);
            tx.start_ck   = ck_cnt + wl_i;
            tx.dm_en      = mr5[rk][10];
            wr_q.push_back(tx);

            if (cmd == CMD_WRA) begin
              autopre_ev_t ev;
              ev.rk      = rk;
              ev.bk      = bk_i;
              ev.exec_ck = ck_cnt + wl_i + (bl_i / 2) + T_WR;
              ap_q.push_back(ev);
            end
          end

          CMD_REF: begin
            ref_cmd_cnt++;
            for (int b = 0; b < NUM_BANKS; b++) begin
              if (bank_open[rk][b]) begin
                report_timing_err($sformatf("Rank %0d REF issued with bank %0d still open", rk, b));
              end
              if (last_pre_ck[rk][b] != NEVER && (ck_cnt - last_pre_ck[rk][b]) < T_RP) begin
                report_timing_err($sformatf("Rank %0d REF tRP violation on bank %0d: delta=%0d < %0d",
                                            rk, b, ck_cnt - last_pre_ck[rk][b], T_RP));
              end
            end
            rk_last_ref_ck[rk] = ck_cnt;
          end

          CMD_ZQCL: begin
            rk_last_zqcl_ck[rk] = ck_cnt;
          end

          CMD_ZQCS: begin
            rk_last_zqcs_ck[rk] = ck_cnt;
          end

          CMD_SRE: begin
            for (int b = 0; b < NUM_BANKS; b++) begin
              if (bank_open[rk][b]) begin
                report_timing_err($sformatf("Rank %0d SRE issued with bank %0d still open", rk, b));
              end
            end
            in_self_refresh[rk] = 1'b1;
          end

          CMD_SRX: begin
            in_self_refresh[rk] = 1'b0;
            rk_srx_ck[rk]       = ck_cnt;
          end

          CMD_PDE: begin
            in_power_down[rk] = 1'b1;
          end

          CMD_PDX: begin
            in_power_down[rk] = 1'b0;
            rk_pdx_ck[rk]     = ck_cnt;
          end

          default: ;
        endcase

        cke_prev[rk] = ddr_cke[rk];
      end

      // 4. Drive Read Data (even beats) & DQS Preamble on posedge CK + Multi-Rank Contention Check
      begin
        bit drove_data;
        bit drove_pream;
        int active_rd_rk;
        drove_data    = 1'b0;
        drove_pream   = 1'b0;
        rd_active_neg = 1'b0;
        active_rd_rk  = -1;

        for (int i = 0; i < rd_q.size(); i++) begin
          if (ck_cnt >= rd_q[i].start_ck &&
              ck_cnt <  rd_q[i].start_ck + (rd_q[i].burst_len / 2)) begin
            int beat_even;
            if ((active_rd_rk != -1) && (active_rd_rk != rd_q[i].rk)) begin
              report_timing_err($sformatf("Multi-rank DQ read bus contention between Rank %0d and Rank %0d",
                                          active_rd_rk, rd_q[i].rk));
            end
            active_rd_rk  = rd_q[i].rk;
            beat_even     = int'(ck_cnt - rd_q[i].start_ck) * 2;
            dq_oe         <= 1'b1;
            dqs_oe        <= 1'b1;
            dqs_t_drv     <= {DM_WIDTH{1'b1}};
            dqs_c_drv     <= {DM_WIDTH{1'b0}};
            dq_drv        <= compute_rd_beat(rd_q[i], beat_even);
            drove_data    = 1'b1;
            rd_active_neg = 1'b1;
            rd_cur_neg    = rd_q[i];
            rd_beat_neg   = beat_even + 1;
          end else if (ck_cnt == rd_q[i].pream_ck) begin
            if ((active_rd_rk != -1) && (active_rd_rk != rd_q[i].rk)) begin
              report_timing_err($sformatf("Multi-rank DQS preamble contention between Rank %0d and Rank %0d",
                                          active_rd_rk, rd_q[i].rk));
            end
            active_rd_rk = rd_q[i].rk;
            drove_pream  = 1'b1;
          end
        end

        if (drove_data || drove_pream) begin
          for (int w = 0; w < wr_q.size(); w++) begin
            if (ck_cnt >= wr_q[w].start_ck &&
                ck_cnt <  wr_q[w].start_ck + (wr_q[w].burst_len / 2)) begin
              report_timing_err($sformatf("DQ/DQS Read/Write bus contention (RD rk=%0d vs WR rk=%0d)",
                                          active_rd_rk, wr_q[w].rk));
            end
          end
        end

        if (!drove_data) begin
          if (drove_pream) begin
            dq_oe     <= 1'b0;
            dqs_oe    <= 1'b1;
            dqs_t_drv <= {DM_WIDTH{1'b0}};
            dqs_c_drv <= {DM_WIDTH{1'b1}};
          end else begin
            dq_oe     <= 1'b0;
            dqs_oe    <= 1'b0;
            dqs_t_drv <= {DM_WIDTH{1'b0}};
            dqs_c_drv <= {DM_WIDTH{1'b1}};
          end
        end

        // Retire completed reads
        for (int i = rd_q.size() - 1; i >= 0; i--) begin
          if (ck_cnt >= rd_q[i].start_ck + (rd_q[i].burst_len / 2)) begin
            rd_q.delete(i);
          end
        end
      end
    end
  end

  // ---------------------------------------------------------------------------
  // Negative CK Edge Process: Odd Beat Read Drive & Odd Beat Write Capture
  // ---------------------------------------------------------------------------
  always @(negedge ddr_ck_t) begin
    if (ddr_reset_n) begin
      if (wr_active_neg) begin
        write_beat_to_mem(wr_cur_neg, wr_beat_neg, ddr_dq, ddr_dm_n);
      end
      if (rd_active_neg) begin
        dq_oe     <= 1'b1;
        dqs_oe    <= 1'b1;
        dqs_t_drv <= {DM_WIDTH{1'b0}};
        dqs_c_drv <= {DM_WIDTH{1'b1}};
        dq_drv    <= compute_rd_beat(rd_cur_neg, rd_beat_neg);
      end
    end
  end

endmodule
