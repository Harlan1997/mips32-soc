//-----------------------------------------------------------------------------
// Module: ddr4phy_train_engine
// Description: Commercial DDR4 PHY Hardware Training & BIST Engine
//   - Dynamic Multi-Speed-Bin CL/CWL/AL & MR1/MR3/MR6 Preservation
//   - Sequential Per-Rank Training (NUM_RANKS=1..2) with Multi-Rank Window
//     Intersection and Zero Multi-Rank DQ Bus Contention
//   - 5-stage hardware training FSM:
//       Stage 1: Write Leveling (MR1[7]=1, DQS sweep 0..31, DQ 0->1 edge)
//       Stage 2: Read Gate Training (MR3[2]=1, gate sweep 0..31, window center)
//       Stage 3: Read Eye Deskew & PHY Vref Training (MPR 0x55 compare)
//       Stage 4: Write Eye Deskew & DRAM VrefDQ Training (ACT/WR/RD/MR6/PRE)
//       Stage 5: Periodic VT Tracking (dfi_phyupd_req/ack, bounded drift step)
//   - Deterministic LFSR/PRBS PHY BIST engine (internal & IO loopback)
//   - Pure synthesizable Verilog-2001, zero delays, synchronous active-low rst.
//-----------------------------------------------------------------------------
`timescale 1ns/1ps

module ddr4phy_train_engine #(
    parameter PHY_DM_W  = 5,
    parameter NUM_RANKS = 1,
    parameter BG_WIDTH  = 2,
    parameter BA_WIDTH  = 2
)(
    input  wire                   dfi_clk,
    input  wire                   dfi_rst_n,

    // DFI Init & PhyUpd Handshakes
    input  wire                   dfi_init_start,
    output reg                    dfi_init_complete,
    output wire                   dfi_phyupd_req,
    output wire [1:0]             dfi_phyupd_type,
    input  wire                   dfi_phyupd_ack,

    // Analog/IO Macro Status
    input  wire                   pll_lock,
    input  wire                   zq_cal_done,
    input  wire                   dll_lock,
    input  wire [1:0]             io_vt_drift_dir, // 2'b01=+1, 2'b10=-1, 2'b00=0

    // Speed-Bin & Mode Register Configuration from Controller
    input  wire [7:0]             ctrl_cfg_cl,
    input  wire [7:0]             ctrl_cfg_cwl,
    input  wire [13:0]            ctrl_cfg_mr1,
    input  wire [13:0]            ctrl_cfg_mr3,
    input  wire [13:0]            ctrl_cfg_mr6,
    output wire [1:0]             tx_ck_phase,

    // CSR Controls
    input  wire                   cfg_train_en,
    input  wire                   cfg_train_start_pulse,
    input  wire                   cfg_wlvl_en,
    input  wire                   cfg_gate_en,
    input  wire                   cfg_rdeye_en,
    input  wire                   cfg_wreye_en,
    input  wire                   cfg_vref_en,
    input  wire                   cfg_vt_track_en,
    input  wire                   cfg_bist_en,
    input  wire                   cfg_csr_delay_override,

    input  wire [15:0]            cfg_bist_len,
    input  wire [15:0]            cfg_bist_seed,
    input  wire [6:0]             cfg_rx_vref_val,
    input  wire [6:0]             cfg_dram_vref_val,
    input  wire [15:0]            cfg_vt_interval,
    input  wire [7:0]             cfg_vt_step_limit,

    // CSR Delay Overrides
    input  wire [3:0]             cfg_lane_sel,
    input  wire [PHY_DM_W*8-1:0]  csr_wlvl_dly,
    input  wire [PHY_DM_W*8-1:0]  csr_gate_dly,
    input  wire [PHY_DM_W*8-1:0]  csr_rd_eye_dly,
    input  wire [PHY_DM_W*8-1:0]  csr_wr_eye_dly,

    // Status back to CSR
    output reg                    sts_train_done,
    output reg                    sts_train_err,
    output reg  [2:0]             sts_train_stage,
    output reg                    sts_bist_done,
    output reg                    sts_bist_pass,
    output reg  [15:0]            sts_bist_err_cnt,
    output reg  [6:0]             train_rx_vref_val,
    output reg  [6:0]             train_dram_vref_val,
    output reg                    train_vref_upd,
    output reg  [7:0]             sts_vt_drift_status,

    // Active Delay & Eye Margin Outputs (flattened across PHY_DM_W lanes)
    output wire [PHY_DM_W*8-1:0]  act_wlvl_dly,
    output wire [PHY_DM_W*8-1:0]  act_gate_dly,
    output wire [PHY_DM_W*8-1:0]  act_rd_eye_dly,
    output wire [PHY_DM_W*8-1:0]  act_wr_eye_dly,
    output wire [6:0]             act_rx_vref_val,
    output wire [6:0]             act_dram_vref_val,

    output reg  [4:0]             sts_rd_eye_left,
    output reg  [4:0]             sts_rd_eye_right,
    output reg  [4:0]             sts_wr_eye_left,
    output reg  [4:0]             sts_wr_eye_right,

    // Training AC Command Override to AC Lane (1-phase; AC lane replicates CA & DES on p1..p3)
    output reg                    train_ac_sel,
    output reg  [16:0]            train_address,
    output reg  [BA_WIDTH-1:0]    train_bank,
    output reg  [BG_WIDTH-1:0]    train_bg,
    output reg                    train_act_n,
    output reg                    train_ras_n,
    output reg                    train_cas_n,
    output reg                    train_we_n,
    output reg  [NUM_RANKS-1:0]   train_cs_n,
    output reg  [NUM_RANKS-1:0]   train_cke,
    output reg  [NUM_RANKS-1:0]   train_odt,
    output reg                    train_reset_n,

    // Training & BIST Controls to DBYTE Lanes
    output reg                    train_active,
    output reg                    train_wlvl_mode,
    output reg                    train_wlvl_pulse,
    output reg  [3:0]             train_wr_en,
    output wire [63:0]            train_wr_data,
    output reg  [3:0]             train_rddata_en,

    output reg                    bist_active,
    output reg                    bist_tx_valid,
    output reg  [63:0]            bist_tx_data,

    // Feedback from DBYTE Lanes
    input  wire [PHY_DM_W-1:0]    lane_wlvl_dq_fb,
    input  wire [PHY_DM_W-1:0]    lane_rx_gate_ok,
    input  wire [PHY_DM_W*64-1:0] lane_rx_data,
    input  wire [PHY_DM_W*4-1:0]  lane_rx_valid
);

    //-------------------------------------------------------------------------
    // Constants & Patterns
    //-------------------------------------------------------------------------
    localparam [63:0] WR_EYE_PAT       = 64'hA55A_3CC3_F00F_6996;
    localparam [63:0] MPR0_SERIAL_MSB  = 64'hFF00_FF00_FF00_FF00;
    localparam [63:0] MPR0_SERIAL_LSB  = 64'h00FF_00FF_00FF_00FF;
    localparam [63:0] MPR0_PARALLEL    = 64'h5555_5555_5555_5555;

    // Note: Preserve exact numeric state encodings 0..50 for TB observability
    localparam [5:0] ST_IDLE           = 6'd0;
    localparam [5:0] ST_WAIT_LOCK      = 6'd1;
    localparam [5:0] ST_WLVL_MR1_ON    = 6'd2;
    localparam [5:0] ST_WLVL_WAIT_ON   = 6'd3;
    localparam [5:0] ST_WLVL_PULSE     = 6'd4;
    localparam [5:0] ST_WLVL_SAMPLE    = 6'd5;
    localparam [5:0] ST_WLVL_MR1_OFF   = 6'd6;
    localparam [5:0] ST_WLVL_WAIT_OFF  = 6'd7;

    localparam [5:0] ST_GATE_MR3_ON    = 6'd8;
    localparam [5:0] ST_GATE_WAIT_ON   = 6'd9;
    localparam [5:0] ST_GATE_RD_CMD    = 6'd10;
    localparam [5:0] ST_GATE_RD_EN     = 6'd11;
    localparam [5:0] ST_GATE_RD_WAIT   = 6'd12;
    localparam [5:0] ST_GATE_CALC      = 6'd13;

    localparam [5:0] ST_RDEYE_MR3_ON   = 6'd14;
    localparam [5:0] ST_RDEYE_WAIT_ON  = 6'd15;
    localparam [5:0] ST_RDEYE_RD_CMD   = 6'd16;
    localparam [5:0] ST_RDEYE_RD_EN    = 6'd17;
    localparam [5:0] ST_RDEYE_RD_WAIT  = 6'd18;
    localparam [5:0] ST_RDEYE_CALC     = 6'd19;

    localparam [5:0] ST_RXVREF_RD_CMD  = 6'd20;
    localparam [5:0] ST_RXVREF_RD_EN   = 6'd21;
    localparam [5:0] ST_RXVREF_RD_WAIT = 6'd22;
    localparam [5:0] ST_RXVREF_CALC    = 6'd23;

    localparam [5:0] ST_MPR_MR3_OFF    = 6'd24;
    localparam [5:0] ST_MPR_WAIT_OFF   = 6'd25;

    localparam [5:0] ST_WREYE_ACT      = 6'd26;
    localparam [5:0] ST_WREYE_WAIT_ACT = 6'd27;
    localparam [5:0] ST_WREYE_WR_CMD   = 6'd28;
    localparam [5:0] ST_WREYE_WR_DATA  = 6'd29;
    localparam [5:0] ST_WREYE_WTR      = 6'd30;
    localparam [5:0] ST_WREYE_RD_CMD   = 6'd31;
    localparam [5:0] ST_WREYE_RD_EN    = 6'd32;
    localparam [5:0] ST_WREYE_RD_WAIT  = 6'd33;
    localparam [5:0] ST_WREYE_CALC     = 6'd34;

    localparam [5:0] ST_TXVREF_MR6_SET = 6'd35;
    localparam [5:0] ST_TXVREF_MR6_WT  = 6'd36;
    localparam [5:0] ST_TXVREF_WR_CMD  = 6'd37;
    localparam [5:0] ST_TXVREF_WR_DATA = 6'd38;
    localparam [5:0] ST_TXVREF_WTR     = 6'd39;
    localparam [5:0] ST_TXVREF_RD_CMD  = 6'd40;
    localparam [5:0] ST_TXVREF_RD_EN   = 6'd41;
    localparam [5:0] ST_TXVREF_RD_WAIT = 6'd42;
    localparam [5:0] ST_TXVREF_CALC    = 6'd43;
    localparam [5:0] ST_TXVREF_MR6_END = 6'd44;
    localparam [5:0] ST_TXVREF_END_WT  = 6'd45;
    localparam [5:0] ST_TXVREF_MR6_OFF = 6'd46;
    localparam [5:0] ST_TXVREF_OFF_WT  = 6'd47;

    localparam [5:0] ST_WREYE_PRE      = 6'd48;
    localparam [5:0] ST_WREYE_WAIT_PRE = 6'd49;
    localparam [5:0] ST_DONE           = 6'd50;
    localparam [5:0] ST_GATE_MR3_OFF   = 6'd51;
    localparam [5:0] ST_GATE_WAIT_OFF  = 6'd52;
    localparam [5:0] ST_QUIESCE_BUS    = 6'd53;

    reg vt_phyupd_req;
    reg train_phyupd_req;

    assign dfi_phyupd_req  = vt_phyupd_req | train_phyupd_req;
    assign dfi_phyupd_type = train_phyupd_req ? 2'b01 : 2'b00;

    wire analog_ready = pll_lock & zq_cal_done & dll_lock;

    //-------------------------------------------------------------------------
    // Dynamic Multi-Speed-Bin CL / CWL / AL Timing Calculation
    //-------------------------------------------------------------------------
    function [5:0] sum_div4;
        /* verilator lint_off UNUSEDSIGNAL */
        input [7:0] a;
        input [7:0] b;
        reg   [7:0] s;
        /* verilator lint_on UNUSEDSIGNAL */
        begin
            s = a + b;
            sum_div4 = s[7:2];
        end
    endfunction

    wire [7:0] base_cl    = (ctrl_cfg_cl  == 8'd0) ? 8'd16 : ctrl_cfg_cl;
    wire [7:0] base_cwl   = (ctrl_cfg_cwl == 8'd0) ? 8'd12 : ctrl_cfg_cwl;
    wire [7:0] eff_al     = ((ctrl_cfg_mr1[4:3] == 2'b01) && (base_cl > 8'd1)) ? (base_cl - 8'd1) :
                            ((ctrl_cfg_mr1[4:3] == 2'b10) && (base_cl > 8'd2)) ? (base_cl - 8'd2) : 8'd0;
    wire [5:0] eff_rl_dfi = sum_div4(base_cl, eff_al);
    wire [7:0] eff_wl     = base_cwl + eff_al;
    assign tx_ck_phase    = eff_wl[1:0];

    // Command-to-enable wait counts in DFI cycles:
    //   CL=16 -> rd_cmd_to_en_wait = (16>>2)-2 = 2
    //   CL=12 -> rd_cmd_to_en_wait = (12>>2)-2 = 1
    //   CWL=12 -> wr_cmd_to_en_wait = (12>>2)-1 = 2 (phase=0 -> 12 CK)
    //   CWL=11 -> wr_cmd_to_en_wait = (11>>2)-1 = 1 (phase=3 -> 11 CK)
    //   CWL=9  -> wr_cmd_to_en_wait = (9>>2)-1  = 1 (phase=1 -> 9 CK)
    wire [5:0] rd_cmd_to_en_wait = (eff_rl_dfi > 6'd2) ? (eff_rl_dfi - 6'd2) : 6'd0;
    wire [5:0] wr_cmd_to_en_wait = (eff_wl[7:2] > 6'd1) ? (eff_wl[7:2] - 6'd1) : 6'd0;

    //-------------------------------------------------------------------------
    // Per-Lane Delay & Eye Storage
    //-------------------------------------------------------------------------
    reg [7:0] reg_wlvl_dly   [0:PHY_DM_W-1];
    reg [7:0] reg_gate_dly   [0:PHY_DM_W-1];
    reg [7:0] reg_rd_eye_dly [0:PHY_DM_W-1];
    reg [7:0] reg_wr_eye_dly [0:PHY_DM_W-1];

    // Trained baselines for VT tracking clamp
    reg [7:0] base_gate_dly   [0:PHY_DM_W-1];
    reg [7:0] base_rd_eye_dly [0:PHY_DM_W-1];

    reg [4:0] reg_rd_eye_left  [0:PHY_DM_W-1];
    reg [4:0] reg_rd_eye_right [0:PHY_DM_W-1];
    reg [4:0] reg_wr_eye_left  [0:PHY_DM_W-1];
    reg [4:0] reg_wr_eye_right [0:PHY_DM_W-1];

    // Training sweep working storage
    reg [PHY_DM_W-1:0] wlvl_prev_fb;
    reg [PHY_DM_W-1:0] wlvl_found;
    reg [7:0]          wlvl_locked [0:PHY_DM_W-1];

    reg [PHY_DM_W-1:0] win_in_pass;
    reg [PHY_DM_W-1:0] win_any_pass;
    reg [7:0]          win_cur_left  [0:PHY_DM_W-1];
    reg [7:0]          win_best_left [0:PHY_DM_W-1];
    reg [7:0]          win_best_right[0:PHY_DM_W-1];
    reg [7:0]          win_best_w    [0:PHY_DM_W-1];

    // Sequential multi-rank accumulator storage (when NUM_RANKS > 1)
    reg                train_rank_idx;
    reg                rdeye_rank_loop;
    wire               is_last_rank = (NUM_RANKS <= 1) ? 1'b1 : train_rank_idx;

    reg [7:0]          acc_wlvl_dly  [0:PHY_DM_W-1];
    reg [PHY_DM_W-1:0] acc_win_pass;
    reg [7:0]          acc_win_left  [0:PHY_DM_W-1];
    reg [7:0]          acc_win_right [0:PHY_DM_W-1];

    // Vref sweep tracking
    reg       vref_in_pass;
    reg       vref_any_pass;
    reg [6:0] vref_cur_left;
    reg [6:0] vref_best_left;
    reg [6:0] vref_best_right;
    reg [6:0] vref_best_w;

    reg [6:0] cur_rx_vref;
    reg [6:0] cur_dram_vref;
    reg       mpr_is_enabled;

    reg [5:0] state;
    reg [5:0] tap_cnt;
    reg [5:0] wait_cnt;

    assign train_wr_data = (tap_cnt[0] ^ cur_dram_vref[2]) ? ~WR_EYE_PAT : WR_EYE_PAT;

    integer i, w_i, a_i;
    genvar g;

    generate
        for (g = 0; g < PHY_DM_W; g = g + 1) begin : gen_out_pack
            assign act_wlvl_dly[g*8 +: 8]     = cfg_csr_delay_override ? csr_wlvl_dly[g*8 +: 8]   : reg_wlvl_dly[g];
            assign act_gate_dly[g*8 +: 8]     = cfg_csr_delay_override ? csr_gate_dly[g*8 +: 8]   : reg_gate_dly[g];
            assign act_rd_eye_dly[g*8 +: 8]   = cfg_csr_delay_override ? csr_rd_eye_dly[g*8 +: 8] : reg_rd_eye_dly[g];
            assign act_wr_eye_dly[g*8 +: 8]   = cfg_csr_delay_override ? csr_wr_eye_dly[g*8 +: 8] : reg_wr_eye_dly[g];
        end
    endgenerate

    always @(*) begin
        sts_rd_eye_left  = 5'd0;
        sts_rd_eye_right = 5'd0;
        sts_wr_eye_left  = 5'd0;
        sts_wr_eye_right = 5'd0;
        for (i = 0; i < PHY_DM_W; i = i + 1) begin
            if ({28'd0, cfg_lane_sel} == (i & 32'hFFFF_FFFF)) begin
                sts_rd_eye_left  = reg_rd_eye_left[i];
                sts_rd_eye_right = reg_rd_eye_right[i];
                sts_wr_eye_left  = reg_wr_eye_left[i];
                sts_wr_eye_right = reg_wr_eye_right[i];
            end
        end
    end

    assign act_rx_vref_val   = cfg_csr_delay_override ? cfg_rx_vref_val   : cur_rx_vref;
    assign act_dram_vref_val = cfg_csr_delay_override ? cfg_dram_vref_val : cur_dram_vref;

    //-------------------------------------------------------------------------
    // Helper Combinational Match Detectors per Lane
    //-------------------------------------------------------------------------
    reg [PHY_DM_W-1:0] lane_mpr_match;
    reg [PHY_DM_W-1:0] lane_wreye_match;
    reg [PHY_DM_W-1:0] lane_gate_match;
    reg [PHY_DM_W-1:0] lane_rx_any_valid;

    always @(*) begin
        for (i = 0; i < PHY_DM_W; i = i + 1) begin
            lane_rx_any_valid[i] = |lane_rx_valid[i*4 +: 4];
            lane_gate_match[i]   = lane_rx_any_valid[i] & lane_rx_gate_ok[i];
            lane_mpr_match[i]    = lane_rx_any_valid[i] & (
                                     (lane_rx_data[i*64 +: 64] == MPR0_SERIAL_MSB) ||
                                     (lane_rx_data[i*64 +: 64] == MPR0_SERIAL_LSB) ||
                                     (lane_rx_data[i*64 +: 64] == MPR0_PARALLEL)
                                   );
            lane_wreye_match[i]  = lane_rx_any_valid[i] &
                                   (lane_rx_data[i*64 +: 64] == train_wr_data);
        end
    end

    wire any_lane_rx_valid = |lane_rx_any_valid;
    wire all_lanes_mpr_ok  = &lane_mpr_match;
    wire all_lanes_wr_ok   = &lane_wreye_match;

    //-------------------------------------------------------------------------
    // Periodic VT Tracking State Machine (Stage 5)
    //-------------------------------------------------------------------------
    localparam [1:0] VT_IDLE     = 2'd0;
    localparam [1:0] VT_REQ      = 2'd1;
    localparam [1:0] VT_UPDATE   = 2'd2;
    localparam [1:0] VT_RELEASE  = 2'd3;

    reg [1:0]  vt_state;
    reg [15:0] vt_timer;
    reg [2:0]  vt_hold;
    reg        vt_step_up;
    reg        vt_step_dn;
    reg [7:0]  vt_net_offset; // signed 2's complement drift steps applied

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            vt_state            <= VT_IDLE;
            vt_timer            <= 16'd0;
            vt_hold             <= 3'd0;
            vt_phyupd_req       <= 1'b0;
            vt_step_up          <= 1'b0;
            vt_step_dn          <= 1'b0;
            vt_net_offset       <= 8'd0;
            sts_vt_drift_status <= 8'd0;
        end else begin
            vt_step_up <= 1'b0;
            vt_step_dn <= 1'b0;

            case (vt_state)
                default: begin // VT_IDLE
                    vt_phyupd_req <= 1'b0;
                    if (sts_train_done && cfg_vt_track_en &&
                        (cfg_vt_interval != 16'd0) && !bist_active && !cfg_train_start_pulse) begin
                        if (vt_timer >= cfg_vt_interval) begin
                            vt_timer      <= 16'd0;
                            vt_phyupd_req <= 1'b1;
                            vt_state      <= VT_REQ;
                        end else begin
                            vt_timer <= vt_timer + 16'd1;
                        end
                    end else begin
                        vt_timer <= 16'd0;
                    end
                end

                VT_REQ: begin
                    if (dfi_phyupd_ack) begin
                        vt_hold  <= 3'd2;
                        vt_state <= VT_UPDATE;
                    end
                end

                VT_UPDATE: begin
                    if (vt_hold == 3'd2) begin
                        if (io_vt_drift_dir == 2'b01) begin
                            vt_step_up    <= 1'b1;
                            vt_net_offset <= vt_net_offset + 8'd1;
                        end else if (io_vt_drift_dir == 2'b10) begin
                            vt_step_dn    <= 1'b1;
                            vt_net_offset <= vt_net_offset - 8'd1;
                        end
                        sts_vt_drift_status <= vt_net_offset;
                    end
                    if (vt_hold == 3'd0) begin
                        vt_phyupd_req <= 1'b0;
                        vt_state      <= VT_RELEASE;
                    end else begin
                        vt_hold <= vt_hold - 3'd1;
                    end
                end

                VT_RELEASE: begin
                    vt_state <= VT_IDLE;
                end
            endcase
        end
    end

    //-------------------------------------------------------------------------
    // Window Tracker Sequential Block (widest contiguous passing tap window)
    //-------------------------------------------------------------------------
    wire [7:0] tap_ext       = {2'b00, tap_cnt};
    wire [6:0] vref_step_val = {tap_cnt[4:0], 2'b00}; // 0, 4, 8, ...
    wire [BG_WIDTH-1:0] bg_mr6 = (BG_WIDTH >= 2) ? {{(BG_WIDTH-1){1'b0}}, 1'b1} : {BG_WIDTH{1'b1}};

    wire win_do_clear = (state == ST_GATE_MR3_ON)  ||
                        (state == ST_RDEYE_MR3_ON) ||
                        (state == ST_WREYE_ACT);

    wire win_do_sample = ((state == ST_GATE_RD_WAIT)  ||
                          (state == ST_RDEYE_RD_WAIT) ||
                          (state == ST_WREYE_RD_WAIT)) &&
                         (any_lane_rx_valid || (wait_cnt == 6'd0));

    wire [PHY_DM_W-1:0] win_sample_vec = !any_lane_rx_valid         ? {PHY_DM_W{1'b0}} :
                                         (state == ST_GATE_RD_WAIT)  ? lane_gate_match  :
                                         (state == ST_RDEYE_RD_WAIT) ? lane_mpr_match   :
                                                                       lane_wreye_match;

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n || win_do_clear) begin
            win_in_pass  <= {PHY_DM_W{1'b0}};
            win_any_pass <= {PHY_DM_W{1'b0}};
            for (w_i = 0; w_i < PHY_DM_W; w_i = w_i + 1) begin
                win_cur_left[w_i]   <= 8'd0;
                win_best_left[w_i]  <= 8'd0;
                win_best_right[w_i] <= 8'd0;
                win_best_w[w_i]     <= 8'd0;
            end
        end else if (win_do_sample) begin
            for (w_i = 0; w_i < PHY_DM_W; w_i = w_i + 1) begin
                if (win_sample_vec[w_i]) begin
                    win_any_pass[w_i] <= 1'b1;
                    if (!win_in_pass[w_i]) begin
                        win_in_pass[w_i]  <= 1'b1;
                        win_cur_left[w_i] <= tap_ext;
                        if (win_best_w[w_i] == 8'd0) begin
                            win_best_left[w_i]  <= tap_ext;
                            win_best_right[w_i] <= tap_ext;
                            win_best_w[w_i]     <= 8'd1;
                        end
                    end else if ((tap_ext - win_cur_left[w_i] + 8'd1) > win_best_w[w_i]) begin
                        win_best_left[w_i]  <= win_cur_left[w_i];
                        win_best_right[w_i] <= tap_ext;
                        win_best_w[w_i]     <= tap_ext - win_cur_left[w_i] + 8'd1;
                    end
                end else begin
                    win_in_pass[w_i] <= 1'b0;
                end
            end
        end
    end

    //-------------------------------------------------------------------------
    // Single-Rank Active-Low Chip-Select & AC Command Register Block
    //-------------------------------------------------------------------------
    reg [NUM_RANKS-1:0] cur_rank_cs_n;
    always @(*) begin
        cur_rank_cs_n = {NUM_RANKS{1'b1}};
        for (a_i = 0; a_i < NUM_RANKS; a_i = a_i + 1) begin
            if ((NUM_RANKS == 1) || (train_rank_idx ? (a_i == 1) : (a_i == 0))) begin
                cur_rank_cs_n[a_i] = 1'b0;
            end
        end
    end

    wire [13:0] mr1_wlvl_on  = {ctrl_cfg_mr1[13:8], 1'b1, ctrl_cfg_mr1[6:0]};
    wire [13:0] mr1_wlvl_off = {ctrl_cfg_mr1[13:8], 1'b0, ctrl_cfg_mr1[6:0]};
    wire [13:0] mr3_mpr_on   = {ctrl_cfg_mr3[13:3], 1'b1, 2'b00};
    wire [13:0] mr3_mpr_off  = {ctrl_cfg_mr3[13:3], 1'b0, ctrl_cfg_mr3[1:0]};
    wire [13:0] mr6_vref_set = {ctrl_cfg_mr6[13:8], 1'b1, ctrl_cfg_mr6[6], vref_step_val[5:0]};
    wire [13:0] mr6_vref_end = {ctrl_cfg_mr6[13:8], 1'b1, ctrl_cfg_mr6[6], cur_dram_vref[5:0]};
    wire [13:0] mr6_vref_off = {ctrl_cfg_mr6[13:8], 1'b0, ctrl_cfg_mr6[6], cur_dram_vref[5:0]};

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            train_address <= 17'd0;
            train_bank    <= {BA_WIDTH{1'b0}};
            train_bg      <= {BG_WIDTH{1'b0}};
            train_act_n   <= 1'b1;
            train_ras_n   <= 1'b1;
            train_cas_n   <= 1'b1;
            train_we_n    <= 1'b1;
            train_cs_n    <= {NUM_RANKS{1'b1}};
            train_cke     <= {NUM_RANKS{1'b1}};
            train_odt     <= {NUM_RANKS{1'b0}};
            train_reset_n <= 1'b1;
        end else begin
            train_cke     <= {NUM_RANKS{1'b1}};
            train_odt     <= {NUM_RANKS{1'b0}};
            train_reset_n <= 1'b1;

            case (state)
                ST_WLVL_MR1_ON: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= {{(BA_WIDTH-1){1'b0}}, 1'b1};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= {3'b000, mr1_wlvl_on};
                end

                ST_WLVL_MR1_OFF: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= {{(BA_WIDTH-1){1'b0}}, 1'b1};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= {3'b000, mr1_wlvl_off};
                end

                ST_GATE_MR3_ON: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= {BA_WIDTH{1'b1}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= {3'b000, mr3_mpr_on};
                end

                ST_RDEYE_MR3_ON: begin
                    if (!mpr_is_enabled) begin
                        train_cs_n    <= cur_rank_cs_n;
                        train_act_n   <= 1'b1;
                        train_ras_n   <= 1'b0;
                        train_cas_n   <= 1'b0;
                        train_we_n    <= 1'b0;
                        train_bank    <= {BA_WIDTH{1'b1}};
                        train_bg      <= {BG_WIDTH{1'b0}};
                        train_address <= {3'b000, mr3_mpr_on};
                    end else begin
                        train_cs_n    <= {NUM_RANKS{1'b1}};
                        train_act_n   <= 1'b1;
                        train_ras_n   <= 1'b1;
                        train_cas_n   <= 1'b1;
                        train_we_n    <= 1'b1;
                        train_bank    <= {BA_WIDTH{1'b0}};
                        train_bg      <= {BG_WIDTH{1'b0}};
                        train_address <= 17'd0;
                    end
                end

                ST_GATE_MR3_OFF, ST_MPR_MR3_OFF: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= {BA_WIDTH{1'b1}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= {3'b000, mr3_mpr_off};
                end

                ST_TXVREF_MR6_SET: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= 2'b10;
                    train_bg      <= bg_mr6;
                    train_address <= {3'b000, mr6_vref_set};
                end

                ST_TXVREF_MR6_END: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= 2'b10;
                    train_bg      <= bg_mr6;
                    train_address <= {3'b000, mr6_vref_end};
                end

                ST_TXVREF_MR6_OFF: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= 2'b10;
                    train_bg      <= bg_mr6;
                    train_address <= {3'b000, mr6_vref_off};
                end

                ST_WREYE_ACT: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b0;
                    train_ras_n   <= 1'b1;
                    train_cas_n   <= 1'b1;
                    train_we_n    <= 1'b1;
                    train_bank    <= {BA_WIDTH{1'b0}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= 17'd0;
                end

                ST_WREYE_PRE: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b0;
                    train_cas_n   <= 1'b1;
                    train_we_n    <= 1'b0;
                    train_bank    <= {BA_WIDTH{1'b0}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= 17'd0;
                end

                ST_GATE_RD_CMD, ST_RDEYE_RD_CMD, ST_RXVREF_RD_CMD,
                ST_WREYE_RD_CMD, ST_TXVREF_RD_CMD: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b1;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b1;
                    train_bank    <= {BA_WIDTH{1'b0}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= 17'h01000; // A12=1: BL8 in OTF mode
                end

                ST_WREYE_WR_CMD, ST_TXVREF_WR_CMD: begin
                    train_cs_n    <= cur_rank_cs_n;
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b1;
                    train_cas_n   <= 1'b0;
                    train_we_n    <= 1'b0;
                    train_bank    <= {BA_WIDTH{1'b0}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= 17'h01000; // A12=1: BL8 in OTF mode
                end

                default: begin
                    train_cs_n    <= {NUM_RANKS{1'b1}};
                    train_act_n   <= 1'b1;
                    train_ras_n   <= 1'b1;
                    train_cas_n   <= 1'b1;
                    train_we_n    <= 1'b1;
                    train_bank    <= {BA_WIDTH{1'b0}};
                    train_bg      <= {BG_WIDTH{1'b0}};
                    train_address <= 17'd0;
                end
            endcase
        end
    end

    //-------------------------------------------------------------------------
    // Main Training FSM (Stages 1..4)
    //-------------------------------------------------------------------------
    function [7:0] avg8;
        input [7:0] a;
        input [7:0] b;
        begin
            avg8 = {1'b0, a[7:1]} + {1'b0, b[7:1]} + {7'd0, a[0] & b[0]};
        end
    endfunction

    function [6:0] avg7;
        input [6:0] a;
        input [6:0] b;
        begin
            avg7 = {1'b0, a[6:1]} + {1'b0, b[6:1]} + {6'd0, a[0] & b[0]};
        end
    endfunction

    function [7:0] max8;
        input [7:0] a;
        input [7:0] b;
        begin
            max8 = (a >= b) ? a : b;
        end
    endfunction

    function [7:0] min8;
        input [7:0] a;
        input [7:0] b;
        begin
            min8 = (a <= b) ? a : b;
        end
    endfunction

    function [4:0] max5;
        input [4:0] a;
        input [4:0] b;
        begin
            max5 = (a >= b) ? a : b;
        end
    endfunction

    function [4:0] min5;
        input [4:0] a;
        input [4:0] b;
        begin
            min5 = (a <= b) ? a : b;
        end
    endfunction

    wire [6:0] init_dram_vref = ctrl_cfg_mr6[7] ? {1'b0, ctrl_cfg_mr6[5:0]} : cfg_dram_vref_val;

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            state               <= ST_IDLE;
            dfi_init_complete   <= 1'b0;
            sts_train_done      <= 1'b0;
            sts_train_err       <= 1'b0;
            sts_train_stage     <= 3'd0;
            train_ac_sel        <= 1'b0;
            train_active        <= 1'b0;
            train_wlvl_mode     <= 1'b0;
            train_phyupd_req    <= 1'b0;
            train_wlvl_pulse    <= 1'b0;
            train_wr_en         <= 4'b0000;
            train_rddata_en     <= 4'b0000;
            train_rx_vref_val   <= 7'd36;
            train_dram_vref_val <= 7'd36;
            train_vref_upd      <= 1'b0;
            cur_rx_vref         <= 7'd36;
            cur_dram_vref       <= 7'd36;
            mpr_is_enabled      <= 1'b0;
            train_rank_idx      <= 1'b0;
            rdeye_rank_loop     <= 1'b0;
            acc_win_pass        <= {PHY_DM_W{1'b0}};
            tap_cnt             <= 6'd0;
            wait_cnt            <= 6'd0;
            wlvl_prev_fb        <= {PHY_DM_W{1'b0}};
            wlvl_found          <= {PHY_DM_W{1'b0}};
            vref_in_pass        <= 1'b0;
            vref_any_pass       <= 1'b0;
            vref_cur_left       <= 7'd0;
            vref_best_left      <= 7'd0;
            vref_best_right     <= 7'd0;
            vref_best_w         <= 7'd0;

            for (i = 0; i < PHY_DM_W; i = i + 1) begin
                reg_wlvl_dly[i]     <= 8'd0;
                reg_gate_dly[i]     <= 8'd0;
                reg_rd_eye_dly[i]   <= 8'd0;
                reg_wr_eye_dly[i]   <= 8'd0;
                base_gate_dly[i]    <= 8'd0;
                base_rd_eye_dly[i]  <= 8'd0;
                reg_rd_eye_left[i]  <= 5'd0;
                reg_rd_eye_right[i] <= 5'd0;
                reg_wr_eye_left[i]  <= 5'd0;
                reg_wr_eye_right[i] <= 5'd0;
                wlvl_locked[i]      <= 8'd0;
                acc_wlvl_dly[i]     <= 8'd0;
                acc_win_left[i]     <= 8'd0;
                acc_win_right[i]    <= 8'd0;
            end
        end else begin
            // Default single-cycle pulses
            train_wlvl_pulse <= 1'b0;
            train_wr_en      <= 4'b0000;
            train_rddata_en  <= 4'b0000;
            train_vref_upd   <= 1'b0;

            // Periodic VT bounded adjustment when in DONE/IDLE
            if (vt_step_up && !cfg_csr_delay_override) begin
                for (i = 0; i < PHY_DM_W; i = i + 1) begin
                    if ((reg_rd_eye_dly[i] < 8'd31) &&
                        (reg_rd_eye_dly[i] < (base_rd_eye_dly[i] + cfg_vt_step_limit))) begin
                        reg_rd_eye_dly[i] <= reg_rd_eye_dly[i] + 8'd1;
                    end
                    if ((reg_gate_dly[i] < 8'd31) &&
                        (reg_gate_dly[i] < (base_gate_dly[i] + cfg_vt_step_limit))) begin
                        reg_gate_dly[i] <= reg_gate_dly[i] + 8'd1;
                    end
                end
            end else if (vt_step_dn && !cfg_csr_delay_override) begin
                for (i = 0; i < PHY_DM_W; i = i + 1) begin
                    if ((reg_rd_eye_dly[i] > 8'd0) &&
                        ((reg_rd_eye_dly[i] + cfg_vt_step_limit) > base_rd_eye_dly[i])) begin
                        reg_rd_eye_dly[i] <= reg_rd_eye_dly[i] - 8'd1;
                    end
                    if ((reg_gate_dly[i] > 8'd0) &&
                        ((reg_gate_dly[i] + cfg_vt_step_limit) > base_gate_dly[i])) begin
                        reg_gate_dly[i] <= reg_gate_dly[i] - 8'd1;
                    end
                end
            end

            case (state)
                default: begin // ST_IDLE
                    train_ac_sel    <= 1'b0;
                    train_active    <= 1'b0;
                    train_wlvl_mode <= 1'b0;
                    sts_train_stage <= (vt_state != VT_IDLE) ? 3'd5 : 3'd0;

                    if (!cfg_train_en) begin
                        if (analog_ready) begin
                            dfi_init_complete <= 1'b1;
                        end
                    end else begin
                        if ((dfi_init_start && !sts_train_done) || cfg_train_start_pulse) begin
                            if (dfi_init_start) begin
                                dfi_init_complete <= 1'b0;
                            end
                            sts_train_done      <= 1'b0;
                            sts_train_err       <= 1'b0;
                            train_rank_idx      <= 1'b0;
                            rdeye_rank_loop     <= 1'b0;
                            cur_rx_vref         <= cfg_rx_vref_val;
                            cur_dram_vref       <= init_dram_vref;
                            train_rx_vref_val   <= cfg_rx_vref_val;
                            train_dram_vref_val <= init_dram_vref;
                            for (i = 0; i < PHY_DM_W; i = i + 1) begin
                                reg_rd_eye_left[i]  <= 5'd0;
                                reg_rd_eye_right[i] <= 5'd0;
                                reg_wr_eye_left[i]  <= 5'd0;
                                reg_wr_eye_right[i] <= 5'd0;
                            end
                            state <= ST_WAIT_LOCK;
                        end
                    end
                end

                ST_WAIT_LOCK: begin
                    if (analog_ready && (vt_state == VT_IDLE)) begin
                        mpr_is_enabled  <= ctrl_cfg_mr3[2];
                        train_rank_idx  <= 1'b0;
                        rdeye_rank_loop <= 1'b0;
                        train_active    <= 1'b1;
                        if (!dfi_init_start && (cfg_wlvl_en || cfg_gate_en || cfg_rdeye_en || cfg_wreye_en)) begin
                            train_phyupd_req <= 1'b1;
                            state            <= ST_QUIESCE_BUS;
                        end else begin
                            state <= ST_DONE;
                        end
                    end
                end

                ST_QUIESCE_BUS: begin
                    if (dfi_phyupd_ack) begin
                        train_ac_sel <= 1'b1;
                        if (cfg_wlvl_en) begin
                            state <= ST_WLVL_MR1_ON;
                        end else if (cfg_gate_en) begin
                            state <= ST_GATE_MR3_ON;
                        end else if (cfg_rdeye_en) begin
                            state <= ST_RDEYE_MR3_ON;
                        end else begin
                            state <= ST_WREYE_ACT;
                        end
                    end
                end

                //-------------------------------------------------------------
                // Stage 1: Sequential Per-Rank Write Leveling (MR1[7]=1)
                //-------------------------------------------------------------
                ST_WLVL_MR1_ON: begin
                    sts_train_stage <= 3'd1;
                    train_wlvl_mode <= 1'b1;
                    wait_cnt        <= ctrl_cfg_mr1[7] ? 6'd6 : 6'd7;
                    tap_cnt         <= 6'd0;
                    wlvl_prev_fb    <= {PHY_DM_W{1'b0}};
                    wlvl_found      <= {PHY_DM_W{1'b0}};
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        wlvl_locked[i]  <= 8'd0;
                        reg_wlvl_dly[i] <= 8'd0;
                    end
                    state <= ST_WLVL_WAIT_ON;
                end

                ST_WLVL_WAIT_ON: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_WLVL_PULSE;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WLVL_PULSE: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        reg_wlvl_dly[i] <= tap_ext;
                    end
                    train_wlvl_pulse <= 1'b1;
                    wait_cnt         <= 6'd4;
                    state            <= ST_WLVL_SAMPLE;
                end

                ST_WLVL_SAMPLE: begin
                    if (wait_cnt == 6'd0) begin
                        for (i = 0; i < PHY_DM_W; i = i + 1) begin
                            if (!wlvl_found[i]) begin
                                if (!wlvl_prev_fb[i] && lane_wlvl_dq_fb[i]) begin
                                    wlvl_locked[i] <= tap_ext;
                                    wlvl_found[i]  <= 1'b1;
                                end
                                wlvl_prev_fb[i] <= lane_wlvl_dq_fb[i];
                            end
                        end

                        if (tap_cnt == 6'd31) begin
                            state <= ST_WLVL_MR1_OFF;
                        end else begin
                            tap_cnt <= tap_cnt + 6'd1;
                            state   <= ST_WLVL_PULSE;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WLVL_MR1_OFF: begin
                    train_wlvl_mode <= 1'b0;
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        if (wlvl_found[i]) begin
                            if (!train_rank_idx) begin
                                acc_wlvl_dly[i] <= wlvl_locked[i];
                                reg_wlvl_dly[i] <= wlvl_locked[i];
                            end else begin
                                reg_wlvl_dly[i] <= avg8(acc_wlvl_dly[i], wlvl_locked[i]);
                            end
                        end else begin
                            sts_train_err <= 1'b1;
                        end
                    end
                    wait_cnt <= 6'd6;
                    state    <= ST_WLVL_WAIT_OFF;
                end

                ST_WLVL_WAIT_OFF: begin
                    if (wait_cnt == 6'd0) begin
                        if (!is_last_rank) begin
                            train_rank_idx <= 1'b1;
                            state          <= ST_WLVL_MR1_ON;
                        end else begin
                            train_rank_idx <= 1'b0;
                            if (cfg_gate_en) begin
                                state <= ST_GATE_MR3_ON;
                            end else if (cfg_rdeye_en) begin
                                state <= ST_RDEYE_MR3_ON;
                            end else if (cfg_wreye_en) begin
                                state <= ST_WREYE_ACT;
                            end else begin
                                state <= ST_DONE;
                            end
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                //-------------------------------------------------------------
                // Stage 2: Sequential Per-Rank Read Gate Training (MR3[2]=1)
                //-------------------------------------------------------------
                ST_GATE_MR3_ON: begin
                    sts_train_stage <= 3'd2;
                    mpr_is_enabled  <= 1'b1;
                    wait_cnt        <= 6'd6;
                    tap_cnt         <= 6'd0;
                    state           <= ST_GATE_WAIT_ON;
                end

                ST_GATE_WAIT_ON: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_GATE_RD_CMD;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_GATE_RD_CMD: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        reg_gate_dly[i] <= tap_ext;
                    end
                    wait_cnt <= rd_cmd_to_en_wait;
                    state    <= ST_GATE_RD_EN;
                end

                ST_GATE_RD_EN: begin
                    if (wait_cnt == 6'd0) begin
                        train_rddata_en <= 4'b1111;
                        wait_cnt        <= 6'd10;
                        state           <= ST_GATE_RD_WAIT;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_GATE_RD_WAIT: begin
                    if (any_lane_rx_valid || (wait_cnt == 6'd0)) begin
                        if (tap_cnt == 6'd31) begin
                            state <= ST_GATE_CALC;
                        end else begin
                            tap_cnt <= tap_cnt + 6'd1;
                            state   <= ST_GATE_RD_CMD;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_GATE_CALC: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        if (!train_rank_idx) begin
                            acc_win_pass[i]  <= win_any_pass[i];
                            acc_win_left[i]  <= win_best_left[i];
                            acc_win_right[i] <= win_best_right[i];
                            if (win_any_pass[i]) begin
                                reg_gate_dly[i]  <= avg8(win_best_left[i], win_best_right[i]);
                                base_gate_dly[i] <= avg8(win_best_left[i], win_best_right[i]);
                            end else begin
                                sts_train_err <= 1'b1;
                            end
                        end else begin
                            if (acc_win_pass[i] && win_any_pass[i] &&
                                (max8(acc_win_left[i], win_best_left[i]) <= min8(acc_win_right[i], win_best_right[i]))) begin
                                acc_win_left[i]  <= max8(acc_win_left[i], win_best_left[i]);
                                acc_win_right[i] <= min8(acc_win_right[i], win_best_right[i]);
                                reg_gate_dly[i]  <= avg8(max8(acc_win_left[i], win_best_left[i]),
                                                         min8(acc_win_right[i], win_best_right[i]));
                                base_gate_dly[i] <= avg8(max8(acc_win_left[i], win_best_left[i]),
                                                         min8(acc_win_right[i], win_best_right[i]));
                            end else begin
                                acc_win_pass[i] <= 1'b0;
                                sts_train_err   <= 1'b1;
                            end
                        end
                    end
                    state <= ST_GATE_MR3_OFF;
                end

                ST_GATE_MR3_OFF: begin
                    mpr_is_enabled <= 1'b0;
                    wait_cnt       <= 6'd6;
                    state          <= ST_GATE_WAIT_OFF;
                end

                ST_GATE_WAIT_OFF: begin
                    if (wait_cnt == 6'd0) begin
                        if (!is_last_rank) begin
                            train_rank_idx <= 1'b1;
                            state          <= ST_GATE_MR3_ON;
                        end else begin
                            train_rank_idx <= 1'b0;
                            if (cfg_rdeye_en) begin
                                state <= ST_RDEYE_MR3_ON;
                            end else if (cfg_wreye_en) begin
                                state <= ST_WREYE_ACT;
                            end else begin
                                state <= ST_DONE;
                            end
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                //-------------------------------------------------------------
                // Stage 3: Sequential Per-Rank Read Eye Deskew & PHY Vref
                //-------------------------------------------------------------
                ST_RDEYE_MR3_ON: begin
                    sts_train_stage <= 3'd3;
                    tap_cnt         <= 6'd0;
                    if (!mpr_is_enabled) begin
                        mpr_is_enabled <= 1'b1;
                        wait_cnt       <= 6'd6;
                        state          <= ST_RDEYE_WAIT_ON;
                    end else begin
                        state          <= ST_RDEYE_RD_CMD;
                    end
                end

                ST_RDEYE_WAIT_ON: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_RDEYE_RD_CMD;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_RDEYE_RD_CMD: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        reg_rd_eye_dly[i] <= tap_ext;
                    end
                    wait_cnt <= rd_cmd_to_en_wait;
                    state    <= ST_RDEYE_RD_EN;
                end

                ST_RDEYE_RD_EN: begin
                    if (wait_cnt == 6'd0) begin
                        train_rddata_en <= 4'b1111;
                        wait_cnt        <= 6'd10;
                        state           <= ST_RDEYE_RD_WAIT;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_RDEYE_RD_WAIT: begin
                    if (any_lane_rx_valid || (wait_cnt == 6'd0)) begin
                        if (tap_cnt == 6'd31) begin
                            state <= ST_RDEYE_CALC;
                        end else begin
                            tap_cnt <= tap_cnt + 6'd1;
                            state   <= ST_RDEYE_RD_CMD;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_RDEYE_CALC: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        if (!train_rank_idx) begin
                            acc_win_pass[i]  <= win_any_pass[i];
                            acc_win_left[i]  <= win_best_left[i];
                            acc_win_right[i] <= win_best_right[i];
                            if (win_any_pass[i]) begin
                                reg_rd_eye_left[i]  <= win_best_left[i][4:0];
                                reg_rd_eye_right[i] <= win_best_right[i][4:0];
                                reg_rd_eye_dly[i]   <= avg8(win_best_left[i], win_best_right[i]);
                                base_rd_eye_dly[i]  <= avg8(win_best_left[i], win_best_right[i]);
                            end else begin
                                sts_train_err <= 1'b1;
                            end
                        end else begin
                            if (acc_win_pass[i] && win_any_pass[i] &&
                                (max8(acc_win_left[i], win_best_left[i]) <= min8(acc_win_right[i], win_best_right[i]))) begin
                                acc_win_left[i]     <= max8(acc_win_left[i], win_best_left[i]);
                                acc_win_right[i]    <= min8(acc_win_right[i], win_best_right[i]);
                                reg_rd_eye_left[i]  <= max5(acc_win_left[i][4:0], win_best_left[i][4:0]);
                                reg_rd_eye_right[i] <= min5(acc_win_right[i][4:0], win_best_right[i][4:0]);
                                reg_rd_eye_dly[i]   <= avg8(max8(acc_win_left[i], win_best_left[i]),
                                                            min8(acc_win_right[i], win_best_right[i]));
                                base_rd_eye_dly[i]  <= avg8(max8(acc_win_left[i], win_best_left[i]),
                                                            min8(acc_win_right[i], win_best_right[i]));
                            end else begin
                                acc_win_pass[i] <= 1'b0;
                                sts_train_err   <= 1'b1;
                            end
                        end
                    end

                    if (!is_last_rank) begin
                        rdeye_rank_loop <= 1'b1;
                        state           <= ST_MPR_MR3_OFF;
                    end else begin
                        rdeye_rank_loop <= 1'b0;
                        if (cfg_vref_en) begin
                            tap_cnt         <= 6'd0;
                            vref_in_pass    <= 1'b0;
                            vref_any_pass   <= 1'b0;
                            vref_cur_left   <= 7'd0;
                            vref_best_left  <= 7'd0;
                            vref_best_right <= 7'd0;
                            vref_best_w     <= 7'd0;
                            state           <= ST_RXVREF_RD_CMD;
                        end else begin
                            state <= ST_MPR_MR3_OFF;
                        end
                    end
                end

                // RX Vref sweep (0..60 in steps of 4)
                ST_RXVREF_RD_CMD: begin
                    cur_rx_vref <= vref_step_val;
                    wait_cnt    <= rd_cmd_to_en_wait;
                    state       <= ST_RXVREF_RD_EN;
                end

                ST_RXVREF_RD_EN: begin
                    if (wait_cnt == 6'd0) begin
                        train_rddata_en <= 4'b1111;
                        wait_cnt        <= 6'd10;
                        state           <= ST_RXVREF_RD_WAIT;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_RXVREF_RD_WAIT: begin
                    if (any_lane_rx_valid || (wait_cnt == 6'd0)) begin
                        if (all_lanes_mpr_ok) begin
                            vref_any_pass <= 1'b1;
                            if (!vref_in_pass) begin
                                vref_in_pass  <= 1'b1;
                                vref_cur_left <= vref_step_val;
                                if (vref_best_w == 7'd0) begin
                                    vref_best_left  <= vref_step_val;
                                    vref_best_right <= vref_step_val;
                                    vref_best_w     <= 7'd1;
                                end
                            end else if ((vref_step_val - vref_cur_left + 7'd1) > vref_best_w) begin
                                vref_best_left  <= vref_cur_left;
                                vref_best_right <= vref_step_val;
                                vref_best_w     <= vref_step_val - vref_cur_left + 7'd1;
                            end
                        end else begin
                            vref_in_pass <= 1'b0;
                        end

                        if (tap_cnt == 6'd15) begin
                            state <= ST_RXVREF_CALC;
                        end else begin
                            tap_cnt <= tap_cnt + 6'd1;
                            state   <= ST_RXVREF_RD_CMD;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_RXVREF_CALC: begin
                    if (vref_any_pass) begin
                        cur_rx_vref       <= avg7(vref_best_left, vref_best_right);
                        train_rx_vref_val <= avg7(vref_best_left, vref_best_right);
                        train_vref_upd    <= 1'b1;
                    end
                    state <= ST_MPR_MR3_OFF;
                end

                ST_MPR_MR3_OFF: begin
                    mpr_is_enabled <= 1'b0;
                    wait_cnt       <= 6'd6;
                    state          <= ST_MPR_WAIT_OFF;
                end

                ST_MPR_WAIT_OFF: begin
                    if (wait_cnt == 6'd0) begin
                        if (rdeye_rank_loop) begin
                            rdeye_rank_loop <= 1'b0;
                            train_rank_idx  <= 1'b1;
                            state           <= ST_RDEYE_MR3_ON;
                        end else begin
                            train_rank_idx <= 1'b0;
                            if (cfg_wreye_en) begin
                                state <= ST_WREYE_ACT;
                            end else begin
                                state <= ST_DONE;
                            end
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                //-------------------------------------------------------------
                // Stage 4: Sequential Per-Rank Write Eye & DRAM VrefDQ Training
                //-------------------------------------------------------------
                ST_WREYE_ACT: begin
                    sts_train_stage <= 3'd4;
                    wait_cnt        <= 6'd6;
                    tap_cnt         <= 6'd0;
                    state           <= ST_WREYE_WAIT_ACT;
                end

                ST_WREYE_WAIT_ACT: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_WREYE_WR_CMD;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WREYE_WR_CMD: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        reg_wr_eye_dly[i] <= tap_ext;
                    end
                    wait_cnt <= wr_cmd_to_en_wait;
                    state    <= ST_WREYE_WR_DATA;
                end

                ST_WREYE_WR_DATA: begin
                    if (wait_cnt == 6'd0) begin
                        train_wr_en <= 4'b1111;
                        wait_cnt    <= 6'd6;
                        state       <= ST_WREYE_WTR;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WREYE_WTR: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_WREYE_RD_CMD;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WREYE_RD_CMD: begin
                    wait_cnt <= rd_cmd_to_en_wait;
                    state    <= ST_WREYE_RD_EN;
                end

                ST_WREYE_RD_EN: begin
                    if (wait_cnt == 6'd0) begin
                        train_rddata_en <= 4'b1111;
                        wait_cnt        <= 6'd10;
                        state           <= ST_WREYE_RD_WAIT;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WREYE_RD_WAIT: begin
                    if (any_lane_rx_valid || (wait_cnt == 6'd0)) begin
                        if (tap_cnt == 6'd31) begin
                            state <= ST_WREYE_CALC;
                        end else begin
                            tap_cnt <= tap_cnt + 6'd1;
                            state   <= ST_WREYE_WR_CMD;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WREYE_CALC: begin
                    for (i = 0; i < PHY_DM_W; i = i + 1) begin
                        if (!train_rank_idx) begin
                            acc_win_pass[i]  <= win_any_pass[i];
                            acc_win_left[i]  <= win_best_left[i];
                            acc_win_right[i] <= win_best_right[i];
                            if (win_any_pass[i]) begin
                                reg_wr_eye_left[i]  <= win_best_left[i][4:0];
                                reg_wr_eye_right[i] <= win_best_right[i][4:0];
                                reg_wr_eye_dly[i]   <= avg8(win_best_left[i], win_best_right[i]);
                            end else begin
                                sts_train_err <= 1'b1;
                            end
                        end else begin
                            if (acc_win_pass[i] && win_any_pass[i] &&
                                (max8(acc_win_left[i], win_best_left[i]) <= min8(acc_win_right[i], win_best_right[i]))) begin
                                acc_win_left[i]     <= max8(acc_win_left[i], win_best_left[i]);
                                acc_win_right[i]    <= min8(acc_win_right[i], win_best_right[i]);
                                reg_wr_eye_left[i]  <= max5(acc_win_left[i][4:0], win_best_left[i][4:0]);
                                reg_wr_eye_right[i] <= min5(acc_win_right[i][4:0], win_best_right[i][4:0]);
                                reg_wr_eye_dly[i]   <= avg8(max8(acc_win_left[i], win_best_left[i]),
                                                            min8(acc_win_right[i], win_best_right[i]));
                            end else begin
                                acc_win_pass[i] <= 1'b0;
                                sts_train_err   <= 1'b1;
                            end
                        end
                    end

                    if (cfg_vref_en) begin
                        tap_cnt         <= 6'd0;
                        vref_in_pass    <= 1'b0;
                        vref_any_pass   <= 1'b0;
                        vref_cur_left   <= 7'd0;
                        vref_best_left  <= 7'd0;
                        vref_best_right <= 7'd0;
                        vref_best_w     <= 7'd0;
                        state           <= ST_TXVREF_MR6_SET;
                    end else begin
                        state <= ST_WREYE_PRE;
                    end
                end

                // DRAM VrefDQ sweep via MR6[7]=1 (0..48 in steps of 4)
                ST_TXVREF_MR6_SET: begin
                    cur_dram_vref <= vref_step_val;
                    wait_cnt      <= 6'd6;
                    state         <= ST_TXVREF_MR6_WT;
                end

                ST_TXVREF_MR6_WT: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_TXVREF_WR_CMD;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_TXVREF_WR_CMD: begin
                    wait_cnt <= wr_cmd_to_en_wait;
                    state    <= ST_TXVREF_WR_DATA;
                end

                ST_TXVREF_WR_DATA: begin
                    if (wait_cnt == 6'd0) begin
                        train_wr_en <= 4'b1111;
                        wait_cnt    <= 6'd6;
                        state       <= ST_TXVREF_WTR;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_TXVREF_WTR: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_TXVREF_RD_CMD;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_TXVREF_RD_CMD: begin
                    wait_cnt <= rd_cmd_to_en_wait;
                    state    <= ST_TXVREF_RD_EN;
                end

                ST_TXVREF_RD_EN: begin
                    if (wait_cnt == 6'd0) begin
                        train_rddata_en <= 4'b1111;
                        wait_cnt        <= 6'd10;
                        state           <= ST_TXVREF_RD_WAIT;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_TXVREF_RD_WAIT: begin
                    if (any_lane_rx_valid || (wait_cnt == 6'd0)) begin
                        if (all_lanes_wr_ok) begin
                            vref_any_pass <= 1'b1;
                            if (!vref_in_pass) begin
                                vref_in_pass  <= 1'b1;
                                vref_cur_left <= vref_step_val;
                                if (vref_best_w == 7'd0) begin
                                    vref_best_left  <= vref_step_val;
                                    vref_best_right <= vref_step_val;
                                    vref_best_w     <= 7'd1;
                                end
                            end else if ((vref_step_val - vref_cur_left + 7'd1) > vref_best_w) begin
                                vref_best_left  <= vref_cur_left;
                                vref_best_right <= vref_step_val;
                                vref_best_w     <= vref_step_val - vref_cur_left + 7'd1;
                            end
                        end else begin
                            vref_in_pass <= 1'b0;
                        end

                        if (tap_cnt == 6'd12) begin
                            state <= ST_TXVREF_CALC;
                        end else begin
                            tap_cnt <= tap_cnt + 6'd1;
                            state   <= ST_TXVREF_MR6_SET;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_TXVREF_CALC: begin
                    if (vref_any_pass) begin
                        cur_dram_vref       <= avg7(vref_best_left, vref_best_right);
                        train_dram_vref_val <= avg7(vref_best_left, vref_best_right);
                        train_vref_upd      <= 1'b1;
                    end else begin
                        cur_dram_vref       <= init_dram_vref;
                    end
                    state <= ST_TXVREF_MR6_END;
                end

                ST_TXVREF_MR6_END: begin
                    wait_cnt <= 6'd6;
                    state    <= ST_TXVREF_END_WT;
                end

                ST_TXVREF_END_WT: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_TXVREF_MR6_OFF;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_TXVREF_MR6_OFF: begin
                    wait_cnt <= 6'd6;
                    state    <= ST_TXVREF_OFF_WT;
                end

                ST_TXVREF_OFF_WT: begin
                    if (wait_cnt == 6'd0) begin
                        state <= ST_WREYE_PRE;
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_WREYE_PRE: begin
                    wait_cnt <= 6'd6;
                    state    <= ST_WREYE_WAIT_PRE;
                end

                ST_WREYE_WAIT_PRE: begin
                    if (wait_cnt == 6'd0) begin
                        if (!is_last_rank) begin
                            train_rank_idx <= 1'b1;
                            state          <= ST_WREYE_ACT;
                        end else begin
                            train_rank_idx <= 1'b0;
                            state          <= ST_DONE;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 6'd1;
                    end
                end

                ST_DONE: begin
                    train_ac_sel      <= 1'b0;
                    train_active      <= 1'b0;
                    train_wlvl_mode   <= 1'b0;
                    train_phyupd_req  <= 1'b0;
                    sts_train_done    <= 1'b1;
                    sts_train_stage   <= 3'd0;
                    dfi_init_complete <= 1'b1;
                    state             <= ST_IDLE;
                end
            endcase
        end
    end

    //-------------------------------------------------------------------------
    // PHY BIST Engine (LFSR/PRBS Pattern Generator + Loopback Checker)
    //-------------------------------------------------------------------------
    localparam [1:0] BIST_IDLE = 2'd0;
    localparam [1:0] BIST_RUN  = 2'd1;
    localparam [1:0] BIST_WAIT = 2'd2;
    localparam [1:0] BIST_DONE = 2'd3;

    reg [1:0]  bist_state;
    reg [15:0] bist_lfsr;
    reg [15:0] bist_tx_cnt;
    reg [15:0] bist_rx_cnt;
    reg [15:0] bist_target_len;
    reg [5:0]  bist_timeout;

    // 8-entry expected data FIFO to tolerate internal or IO loopback latency
    reg [63:0] bist_exp_fifo [0:7];
    reg [2:0]  bist_exp_wr;
    reg [2:0]  bist_exp_rd;

    wire        lfsr_fb   = bist_lfsr[15] ^ bist_lfsr[13] ^ bist_lfsr[12] ^ bist_lfsr[10];
    wire [15:0] lfsr_next = {bist_lfsr[14:0], lfsr_fb};
    wire [63:0] bist_word = {bist_lfsr, ~bist_lfsr, bist_lfsr ^ 16'h5A5A, (~bist_lfsr) ^ 16'hA5A5};

    // Combinational error count across all PHY_DM_W lanes for current RX beat
    reg [3:0] bist_lane_errs;
    always @(*) begin
        bist_lane_errs = 4'd0;
        for (i = 0; i < PHY_DM_W; i = i + 1) begin
            if (lane_rx_data[i*64 +: 64] != bist_exp_fifo[bist_exp_rd]) begin
                bist_lane_errs = bist_lane_errs + 4'd1;
            end
        end
    end

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            bist_state       <= BIST_IDLE;
            bist_active      <= 1'b0;
            bist_tx_valid    <= 1'b0;
            bist_tx_data     <= 64'd0;
            bist_lfsr        <= 16'hACE1;
            bist_tx_cnt      <= 16'd0;
            bist_rx_cnt      <= 16'd0;
            bist_target_len  <= 16'd16;
            bist_timeout     <= 6'd0;
            bist_exp_wr      <= 3'd0;
            bist_exp_rd      <= 3'd0;
            sts_bist_done    <= 1'b0;
            sts_bist_pass    <= 1'b0;
            sts_bist_err_cnt <= 16'd0;

            for (i = 0; i < 8; i = i + 1) begin
                bist_exp_fifo[i] <= 64'd0;
            end
        end else begin
            bist_tx_valid <= 1'b0;

            if (!cfg_bist_en) begin
                bist_state       <= BIST_IDLE;
                bist_active      <= 1'b0;
                sts_bist_done    <= 1'b0;
                sts_bist_pass    <= 1'b0;
                sts_bist_err_cnt <= 16'd0;
                bist_exp_wr      <= 3'd0;
                bist_exp_rd      <= 3'd0;
            end else begin
                case (bist_state)
                    default: begin // BIST_IDLE
                        if (!train_active) begin
                            bist_active      <= 1'b1;
                            bist_lfsr        <= (cfg_bist_seed != 16'd0) ? cfg_bist_seed : 16'hACE1;
                            bist_target_len  <= (cfg_bist_len  != 16'd0) ? cfg_bist_len  : 16'd16;
                            bist_tx_cnt      <= 16'd0;
                            bist_rx_cnt      <= 16'd0;
                            bist_exp_wr      <= 3'd0;
                            bist_exp_rd      <= 3'd0;
                            bist_timeout     <= 6'd32;
                            sts_bist_done    <= 1'b0;
                            sts_bist_pass    <= 1'b0;
                            sts_bist_err_cnt <= 16'd0;
                            bist_state       <= BIST_RUN;
                        end
                    end

                    BIST_RUN: begin
                        bist_tx_valid              <= 1'b1;
                        bist_tx_data               <= bist_word;
                        bist_exp_fifo[bist_exp_wr] <= bist_word;
                        bist_exp_wr                <= bist_exp_wr + 3'd1;
                        bist_lfsr                  <= lfsr_next;
                        bist_tx_cnt                <= bist_tx_cnt + 16'd1;

                        // Simultaneously check any returning loopback burst
                        if (lane_rx_any_valid[0]) begin
                            bist_rx_cnt <= bist_rx_cnt + 16'd1;
                            bist_exp_rd <= bist_exp_rd + 3'd1;
                            if (bist_lane_errs != 4'd0) begin
                                sts_bist_err_cnt <= sts_bist_err_cnt + {12'd0, bist_lane_errs};
                            end
                        end

                        if ((bist_tx_cnt + 16'd1) >= bist_target_len) begin
                            bist_timeout <= 6'd32;
                            bist_state   <= BIST_WAIT;
                        end
                    end

                    BIST_WAIT: begin
                        if (lane_rx_any_valid[0]) begin
                            bist_rx_cnt  <= bist_rx_cnt + 16'd1;
                            bist_exp_rd  <= bist_exp_rd + 3'd1;
                            bist_timeout <= 6'd32;
                            if (bist_lane_errs != 4'd0) begin
                                sts_bist_err_cnt <= sts_bist_err_cnt + {12'd0, bist_lane_errs};
                            end
                            if ((bist_rx_cnt + 16'd1) >= bist_target_len) begin
                                bist_state <= BIST_DONE;
                            end
                        end else if (bist_timeout == 6'd0) begin
                            sts_bist_err_cnt <= sts_bist_err_cnt + 16'd1;
                            bist_state       <= BIST_DONE;
                        end else begin
                            bist_timeout <= bist_timeout - 6'd1;
                        end
                    end

                    BIST_DONE: begin
                        bist_active   <= 1'b0;
                        sts_bist_done <= 1'b1;
                        sts_bist_pass <= (sts_bist_err_cnt == 16'd0);
                    end
                endcase
            end
        end
    end

endmodule
