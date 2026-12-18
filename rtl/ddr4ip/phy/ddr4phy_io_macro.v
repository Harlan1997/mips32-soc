//-----------------------------------------------------------------------------
// Module: ddr4phy_io_macro
// Description: TSMC N28 DDR4 Analog/IO Hard Macro Boundary
//   - Under `ifdef SYNTHESIS: clean blackbox shell (`synopsys black_box`),
//     zero behavioral delays or logic.
//   - Under `else (Simulation): behavioral model of:
//       * PLL (4x ddr_ck from dfi_clk, zero drift, programmable lock cycles)
//       * ZQ calibration engine (zq_cal_done, zq_pu_code, zq_pd_code)
//       * Master DLL (dll_lock, VT drift indicator)
//       * AC 4:1 serializer driving DDR4 command/address pins on negedge CK
//       * DBYTE 8:1 TX / 1:8 RX POD12 IO with programmable delay-line & Vref
//         eye modeling and configurable flight-time skew targets
//-----------------------------------------------------------------------------
`timescale 1ns/1ps

`ifdef SYNTHESIS

/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off UNDRIVEN */
(* blackbox *)
module ddr4phy_io_macro #(
    parameter PHY_DQ_W         = 40,
    parameter PHY_DM_W         = 5,
    parameter NUM_RANKS        = 1,
    parameter BG_WIDTH         = 2,
    parameter BA_WIDTH         = 2,
    parameter SIM_PLL_LOCK_CYC = 16,
    parameter SIM_ZQ_CAL_CYC   = 12,
    parameter SIM_DLL_LOCK_CYC = 8,
    parameter SIM_WLVL_TARGET  = 8'd10,
    parameter SIM_GATE_TARGET  = 8'd12,
    parameter SIM_RDEYE_CENTER = 8'd14,
    parameter SIM_WREYE_CENTER = 8'd15,
    parameter SIM_EYE_HALF_W   = 8'd5,
    parameter SIM_VREF_CENTER  = 7'd36,
    parameter SIM_VREF_HALF_W  = 7'd16
)(
    input  wire                   dfi_clk,
    input  wire                   dfi_rst_n,
    input  wire                   delay_cal_en,
    input  wire [NUM_RANKS-1:0]   dfi_dram_clk_disable,

    // Analog status
    output wire                   pll_lock,
    output wire                   zq_cal_done,
    output wire                   dll_lock,
    output wire [7:0]             zq_pu_code,
    output wire [7:0]             zq_pd_code,
    output wire [1:0]             io_vt_drift_dir,

    // VREF controls
    input  wire [6:0]             rx_vref_val,
    input  wire [6:0]             dram_vref_val,

    // AC 4-phase inputs
    input  wire [4*17-1:0]        io_ac_addr,
    input  wire [4*BA_WIDTH-1:0]  io_ac_ba,
    input  wire [4*BG_WIDTH-1:0]  io_ac_bg,
    input  wire [3:0]             io_ac_act_n,
    input  wire [4*NUM_RANKS-1:0] io_ac_cs_n,
    input  wire [4*NUM_RANKS-1:0] io_ac_cke,
    input  wire [4*NUM_RANKS-1:0] io_ac_odt,
    input  wire [3:0]             io_ac_reset_n,
    input  wire [3:0]             io_ac_par,
    output wire                   io_alert_n,

    // DBYTE lane interfaces (flattened across PHY_DM_W lanes)
    input  wire [PHY_DM_W*4-1:0]  io_tx_wr_en,
    input  wire [PHY_DM_W*64-1:0] io_tx_dq_beats,
    input  wire [PHY_DM_W*8-1:0]  io_tx_dm_n_beats,
    input  wire [PHY_DM_W-1:0]    io_tx_dqs_preamble,
    input  wire [PHY_DM_W-1:0]    io_tx_dqs_postamble,
    input  wire [PHY_DM_W-1:0]    io_tx_wlvl_mode,
    input  wire [PHY_DM_W-1:0]    io_tx_wlvl_pulse,
    input  wire [PHY_DM_W-1:0]    io_bist_io_lb,

    input  wire [PHY_DM_W*4-1:0]  io_rx_gate_en,
    output wire [PHY_DM_W*64-1:0] io_rx_dq_beats,
    output wire [PHY_DM_W*4-1:0]  io_rx_valid,
    output wire [PHY_DM_W-1:0]    io_rx_gate_ok,
    output wire [PHY_DM_W-1:0]    io_wlvl_dq_fb,

    input  wire [PHY_DM_W*8-1:0]  io_wlvl_dly,
    input  wire [PHY_DM_W*8-1:0]  io_gate_dly,
    input  wire [PHY_DM_W*8-1:0]  io_rd_eye_dly,
    input  wire [PHY_DM_W*8-1:0]  io_wr_eye_dly,

    // DDR4 External Pad Interface
    output wire [NUM_RANKS-1:0]   ddr_ck_t,
    output wire [NUM_RANKS-1:0]   ddr_ck_c,
    output wire [NUM_RANKS-1:0]   ddr_cke,
    output wire [NUM_RANKS-1:0]   ddr_cs_n,
    output wire                   ddr_act_n,
    output wire [16:0]            ddr_addr,
    output wire [BA_WIDTH-1:0]    ddr_ba,
    output wire [BG_WIDTH-1:0]    ddr_bg,
    output wire [NUM_RANKS-1:0]   ddr_odt,
    output wire                   ddr_reset_n,
    output wire                   ddr_par,
    input  wire                   ddr_alert_n,
    inout  wire [PHY_DM_W-1:0]    ddr_dm_n,
    inout  wire [PHY_DQ_W-1:0]    ddr_dq,
    inout  wire [PHY_DM_W-1:0]    ddr_dqs_t,
    inout  wire [PHY_DM_W-1:0]    ddr_dqs_c
); /* synopsys black_box */
endmodule
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_on UNUSEDPARAM */
/* verilator lint_on UNDRIVEN */

`else

module ddr4phy_io_macro #(
    parameter PHY_DQ_W         = 40,
    parameter PHY_DM_W         = 5,
    parameter NUM_RANKS        = 1,
    parameter BG_WIDTH         = 2,
    parameter BA_WIDTH         = 2,
    parameter SIM_PLL_LOCK_CYC = 16,
    parameter SIM_ZQ_CAL_CYC   = 12,
    parameter SIM_DLL_LOCK_CYC = 8,
    parameter SIM_WLVL_TARGET  = 8'd10,
    parameter SIM_GATE_TARGET  = 8'd12,
    parameter SIM_RDEYE_CENTER = 8'd14,
    parameter SIM_WREYE_CENTER = 8'd15,
    parameter SIM_EYE_HALF_W   = 8'd5,
    parameter SIM_VREF_CENTER  = 7'd36,
    parameter SIM_VREF_HALF_W  = 7'd16
)(
    input  wire                   dfi_clk,
    input  wire                   dfi_rst_n,
    input  wire                   delay_cal_en,
    input  wire [NUM_RANKS-1:0]   dfi_dram_clk_disable,

    // Analog status
    output reg                    pll_lock,
    output reg                    zq_cal_done,
    output reg                    dll_lock,
    output reg  [7:0]             zq_pu_code,
    output reg  [7:0]             zq_pd_code,
    output reg  [1:0]             io_vt_drift_dir,

    // VREF controls
    input  wire [6:0]             rx_vref_val,
    input  wire [6:0]             dram_vref_val,

    // AC 4-phase inputs
    input  wire [4*17-1:0]        io_ac_addr,
    input  wire [4*BA_WIDTH-1:0]  io_ac_ba,
    input  wire [4*BG_WIDTH-1:0]  io_ac_bg,
    input  wire [3:0]             io_ac_act_n,
    input  wire [4*NUM_RANKS-1:0] io_ac_cs_n,
    input  wire [4*NUM_RANKS-1:0] io_ac_cke,
    input  wire [4*NUM_RANKS-1:0] io_ac_odt,
    input  wire [3:0]             io_ac_reset_n,
    input  wire [3:0]             io_ac_par,
    output wire                   io_alert_n,

    // DBYTE lane interfaces (flattened across PHY_DM_W lanes)
    input  wire [PHY_DM_W*4-1:0]  io_tx_wr_en,
    input  wire [PHY_DM_W*64-1:0] io_tx_dq_beats,
    input  wire [PHY_DM_W*8-1:0]  io_tx_dm_n_beats,
    input  wire [PHY_DM_W-1:0]    io_tx_dqs_preamble,
    input  wire [PHY_DM_W-1:0]    io_tx_dqs_postamble,
    input  wire [PHY_DM_W-1:0]    io_tx_wlvl_mode,
    input  wire [PHY_DM_W-1:0]    io_tx_wlvl_pulse,
    input  wire [PHY_DM_W-1:0]    io_bist_io_lb,

    input  wire [PHY_DM_W*4-1:0]  io_rx_gate_en,
    output reg  [PHY_DM_W*64-1:0] io_rx_dq_beats,
    output reg  [PHY_DM_W*4-1:0]  io_rx_valid,
    output reg  [PHY_DM_W-1:0]    io_rx_gate_ok,
    output wire [PHY_DM_W-1:0]    io_wlvl_dq_fb,

    input  wire [PHY_DM_W*8-1:0]  io_wlvl_dly,
    input  wire [PHY_DM_W*8-1:0]  io_gate_dly,
    input  wire [PHY_DM_W*8-1:0]  io_rd_eye_dly,
    input  wire [PHY_DM_W*8-1:0]  io_wr_eye_dly,

    // DDR4 External Pad Interface
    output wire [NUM_RANKS-1:0]   ddr_ck_t,
    output wire [NUM_RANKS-1:0]   ddr_ck_c,
    output reg  [NUM_RANKS-1:0]   ddr_cke,
    output reg  [NUM_RANKS-1:0]   ddr_cs_n,
    output reg                    ddr_act_n,
    output reg  [16:0]            ddr_addr,
    output reg  [BA_WIDTH-1:0]    ddr_ba,
    output reg  [BG_WIDTH-1:0]    ddr_bg,
    output reg  [NUM_RANKS-1:0]   ddr_odt,
    output reg                    ddr_reset_n,
    output reg                    ddr_par,
    input  wire                   ddr_alert_n,
    inout  wire [PHY_DM_W-1:0]    ddr_dm_n,
    inout  wire [PHY_DQ_W-1:0]    ddr_dq,
    inout  wire [PHY_DM_W-1:0]    ddr_dqs_t,
    inout  wire [PHY_DM_W-1:0]    ddr_dqs_c
);

    //-------------------------------------------------------------------------
    // 1. PLL, ZQ Calibration, and Master DLL Lock Models
    //-------------------------------------------------------------------------
    reg [15:0] pll_cnt;
    reg [15:0] zq_cnt;
    reg [15:0] dll_cnt;

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            pll_cnt         <= 16'd0;
            zq_cnt          <= 16'd0;
            dll_cnt         <= 16'd0;
            pll_lock        <= 1'b0;
            zq_cal_done     <= 1'b0;
            dll_lock        <= 1'b0;
            zq_pu_code      <= 8'd0;
            zq_pd_code      <= 8'd0;
            io_vt_drift_dir <= 2'b00;
        end else begin
            if (!pll_lock) begin
                if (pll_cnt >= SIM_PLL_LOCK_CYC[15:0]) begin
                    pll_lock <= 1'b1;
                end else begin
                    pll_cnt <= pll_cnt + 16'd1;
                end
            end else begin
                if (!zq_cal_done) begin
                    if (zq_cnt >= SIM_ZQ_CAL_CYC[15:0]) begin
                        zq_cal_done <= 1'b1;
                        zq_pu_code  <= 8'h2A;
                        zq_pd_code  <= 8'h26;
                    end else begin
                        zq_cnt <= zq_cnt + 16'd1;
                    end
                end
                if (!dll_lock) begin
                    if (dll_cnt >= SIM_DLL_LOCK_CYC[15:0]) begin
                        dll_lock <= 1'b1;
                    end else begin
                        dll_cnt <= dll_cnt + 16'd1;
                    end
                end
            end
        end
    end

    assign io_alert_n = ddr_alert_n;

    //-------------------------------------------------------------------------
    // 2. 4x DDR_CK Generation & AC 4:1 Serializer (Zero Drift)
    //-------------------------------------------------------------------------
    reg ddr_ck_int;
    reg [1:0] cur_phase;

    /* verilator lint_off STMTDLY */
    /* verilator lint_off BLKSEQ */
    realtime t_prev_dfi;
    realtime t_dfi_per;
    realtime t_half_ck;
    realtime t_qtr_ck;
    reg      per_valid;

    initial begin
        ddr_ck_int = 1'b0;
        cur_phase  = 2'd0;
        t_prev_dfi = 0.0;
        t_dfi_per  = 4.0;
        t_half_ck  = 0.5;
        t_qtr_ck   = 0.25;
        per_valid  = 1'b0;
        ddr_cke    = {NUM_RANKS{1'b0}};
        ddr_cs_n   = {NUM_RANKS{1'b1}};
        ddr_act_n  = 1'b1;
        ddr_addr   = 17'd0;
        ddr_ba     = {BA_WIDTH{1'b0}};
        ddr_bg     = {BG_WIDTH{1'b0}};
        ddr_odt    = {NUM_RANKS{1'b0}};
        ddr_reset_n= 1'b0;
        ddr_par    = 1'b0;
    end

    // Drive AC outputs for a given phase (0..3)
    task drive_ac_phase;
        input [1:0] ph;
        begin
            if (!dfi_rst_n) begin
                ddr_addr    = 17'd0;
                ddr_ba      = {BA_WIDTH{1'b0}};
                ddr_bg      = {BG_WIDTH{1'b0}};
                ddr_act_n   = 1'b1;
                ddr_cs_n    = {NUM_RANKS{1'b1}};
                ddr_cke     = {NUM_RANKS{1'b0}};
                ddr_odt     = {NUM_RANKS{1'b0}};
                ddr_reset_n = 1'b0;
                ddr_par     = 1'b0;
            end else begin
                ddr_addr    = io_ac_addr[ph*17 +: 17];
                ddr_ba      = io_ac_ba[ph*BA_WIDTH +: BA_WIDTH];
                ddr_bg      = io_ac_bg[ph*BG_WIDTH +: BG_WIDTH];
                ddr_act_n   = io_ac_act_n[ph];
                ddr_cs_n    = io_ac_cs_n[ph*NUM_RANKS +: NUM_RANKS];
                ddr_cke     = io_ac_cke[ph*NUM_RANKS +: NUM_RANKS];
                ddr_odt     = io_ac_odt[ph*NUM_RANKS +: NUM_RANKS];
                ddr_reset_n = io_ac_reset_n[ph];
                ddr_par     = io_ac_par[ph];
            end
        end
    endtask

    // Per-lane TX pad drivers
    reg [PHY_DQ_W-1:0] tx_dq_drv;
    reg [PHY_DM_W-1:0] tx_dm_n_drv;
    reg [PHY_DM_W-1:0] tx_dq_oe;
    reg [PHY_DM_W-1:0] tx_dqs_t_drv;
    reg [PHY_DM_W-1:0] tx_dqs_c_drv;
    reg [PHY_DM_W-1:0] tx_dqs_oe;

    initial begin
        tx_dq_drv    = {PHY_DQ_W{1'b0}};
        tx_dm_n_drv  = {PHY_DM_W{1'b1}};
        tx_dq_oe     = {PHY_DM_W{1'b0}};
        tx_dqs_t_drv = {PHY_DM_W{1'b0}};
        tx_dqs_c_drv = {PHY_DM_W{1'b1}};
        tx_dqs_oe    = {PHY_DM_W{1'b0}};
    end

    // Eye & Vref helper check functions (per-lane skew = base + lane_idx)
    function automatic [0:0] in_window_8b;
        input [7:0] val;
        input [7:0] center;
        input [7:0] half_w;
        reg   [8:0] lo;
        reg   [8:0] hi;
        begin
            lo = ({1'b0, center} > {1'b0, half_w}) ? ({1'b0, center} - {1'b0, half_w}) : 9'd0;
            hi = {1'b0, center} + {1'b0, half_w};
            in_window_8b = ({1'b0, val} >= lo) && ({1'b0, val} <= hi);
        end
    endfunction

    function automatic [0:0] in_window_7b;
        input [6:0] val;
        input [6:0] center;
        input [6:0] half_w;
        reg   [7:0] lo;
        reg   [7:0] hi;
        begin
            lo = ({1'b0, center} > {1'b0, half_w}) ? ({1'b0, center} - {1'b0, half_w}) : 8'd0;
            hi = {1'b0, center} + {1'b0, half_w};
            in_window_7b = ({1'b0, val} >= lo) && ({1'b0, val} <= hi);
        end
    endfunction

    // Drive TX DQ/DM/DQS for a given phase (0..3) and half (0=rise beat, 1=fall beat)
    integer ln;
    reg [7:0] beat_byte;
    reg [7:0] wr_center;
    reg       wr_ok;

    task drive_tx_rise;
        input [1:0] ph;
        begin
            for (ln = 0; ln < PHY_DM_W; ln = ln + 1) begin
                if (io_tx_wlvl_mode[ln]) begin
                    tx_dq_oe[ln]  = 1'b0;
                    tx_dqs_oe[ln] = 1'b1;
                end else if (io_tx_wr_en[ln*4 + {30'd0, ph}] && !io_bist_io_lb[ln]) begin
                    wr_center = SIM_WREYE_CENTER + ln[7:0];
                    wr_ok     = (!delay_cal_en) ||
                                (in_window_8b(io_wr_eye_dly[ln*8 +: 8], wr_center, SIM_EYE_HALF_W) &&
                                 in_window_7b(dram_vref_val, SIM_VREF_CENTER, SIM_VREF_HALF_W));
                    beat_byte = io_tx_dq_beats[ln*64 + (ph*2)*8 +: 8];
                    tx_dq_drv[ln*8 +: 8] = wr_ok ? beat_byte : (beat_byte ^ 8'hA5);
                    tx_dm_n_drv[ln]      = io_tx_dm_n_beats[ln*8 + (ph*2)];
                    tx_dq_oe[ln]         = 1'b1;
                    tx_dqs_oe[ln]        = 1'b1;
                end else begin
                    tx_dq_oe[ln]  = 1'b0;
                    tx_dqs_oe[ln] = (io_tx_dqs_preamble[ln] && (ph == 2'd0)) ? 1'b1 : 1'b0;
                end
            end
        end
    endtask

    task drive_tx_dqs_high;
        input [1:0] ph;
        begin
            for (ln = 0; ln < PHY_DM_W; ln = ln + 1) begin
                if (!io_tx_wlvl_mode[ln]) begin
                    if (io_tx_wr_en[ln*4 + {30'd0, ph}] && !io_bist_io_lb[ln]) begin
                        tx_dqs_t_drv[ln] = 1'b1;
                        tx_dqs_c_drv[ln] = 1'b0;
                    end else begin
                        tx_dqs_t_drv[ln] = 1'b0;
                        tx_dqs_c_drv[ln] = 1'b1;
                    end
                end
            end
        end
    endtask

    task drive_tx_fall_dq;
        input [1:0] ph;
        begin
            for (ln = 0; ln < PHY_DM_W; ln = ln + 1) begin
                if (!io_tx_wlvl_mode[ln] && io_tx_wr_en[ln*4 + {30'd0, ph}] && !io_bist_io_lb[ln]) begin
                    wr_center = SIM_WREYE_CENTER + ln[7:0];
                    wr_ok     = (!delay_cal_en) ||
                                (in_window_8b(io_wr_eye_dly[ln*8 +: 8], wr_center, SIM_EYE_HALF_W) &&
                                 in_window_7b(dram_vref_val, SIM_VREF_CENTER, SIM_VREF_HALF_W));
                    beat_byte = io_tx_dq_beats[ln*64 + (ph*2 + 1)*8 +: 8];
                    tx_dq_drv[ln*8 +: 8] = wr_ok ? beat_byte : (beat_byte ^ 8'h5A);
                    tx_dm_n_drv[ln]      = io_tx_dm_n_beats[ln*8 + (ph*2 + 1)];
                end
            end
        end
    endtask

    task drive_tx_dqs_low;
        begin
            for (ln = 0; ln < PHY_DM_W; ln = ln + 1) begin
                if (!io_tx_wlvl_mode[ln]) begin
                    tx_dqs_t_drv[ln] = 1'b0;
                    tx_dqs_c_drv[ln] = 1'b1;
                end
            end
        end
    endtask

    // Write leveling pulse helper: rises before CK if wlvl_dly < target,
    // rises during CK high if wlvl_dly >= target
    task drive_wlvl_edges;
        input [0:0] is_early_slot;
        input [0:0] val;
        reg   [7:0] wl_target;
        begin
            for (ln = 0; ln < PHY_DM_W; ln = ln + 1) begin
                if (io_tx_wlvl_mode[ln] && io_tx_wlvl_pulse[ln]) begin
                    wl_target = SIM_WLVL_TARGET + ln[7:0];
                    if (is_early_slot && (io_wlvl_dly[ln*8 +: 8] < wl_target)) begin
                        tx_dqs_t_drv[ln] = val;
                        tx_dqs_c_drv[ln] = ~val;
                    end else if (!is_early_slot && (io_wlvl_dly[ln*8 +: 8] >= wl_target)) begin
                        tx_dqs_t_drv[ln] = val;
                        tx_dqs_c_drv[ln] = ~val;
                    end
                end
            end
        end
    endtask

    // Zero-delay period measurement so 4x PLL never aliases on any dfi_clk frequency
    always @(posedge dfi_clk) begin
        if (t_prev_dfi > 0.0) begin
            t_dfi_per = $realtime - t_prev_dfi;
            if (t_dfi_per > 0.1) begin
                t_half_ck = t_dfi_per / 8.0;
                t_qtr_ck  = t_dfi_per / 16.0;
                per_valid = 1'b1;
            end
        end
        t_prev_dfi = $realtime;
    end

    always @(posedge dfi_clk) begin
        if (per_valid) begin
            // Phase 0: t = 0 .. 4*q (90-deg AC & TX setup/hold around every CK edge;
            // sampling io_ac_* and io_tx_* at t=1*q guarantees both are post-NBA for this DFI cycle)
            ddr_ck_int = 1'b0;
            cur_phase  = 2'd0;
            drive_tx_dqs_low;
            #(t_qtr_ck);
            drive_ac_phase(2'd0);
            drive_tx_rise(2'd0);
            drive_wlvl_edges(1'b1, 1'b1); // Early WLVL DQS rise while CK=0
            #(t_qtr_ck);
            ddr_ck_int = 1'b1;            // Phase 0 CK rise
            drive_tx_dqs_high(2'd0);
            #(t_qtr_ck);
            drive_tx_fall_dq(2'd0);
            drive_wlvl_edges(1'b1, 1'b0);
            drive_wlvl_edges(1'b0, 1'b1); // Late WLVL DQS rise while CK=1
            #(t_qtr_ck);

            // Phase 1: t = 4*q .. 8*q
            ddr_ck_int = 1'b0;
            cur_phase  = 2'd1;
            drive_tx_dqs_low;
            #(t_qtr_ck);
            drive_ac_phase(2'd1);
            drive_tx_rise(2'd1);
            drive_wlvl_edges(1'b0, 1'b0);
            #(t_qtr_ck);
            ddr_ck_int = 1'b1;            // Phase 1 CK rise
            drive_tx_dqs_high(2'd1);
            #(t_qtr_ck);
            drive_tx_fall_dq(2'd1);
            #(t_qtr_ck);

            // Phase 2: t = 8*q .. 12*q
            ddr_ck_int = 1'b0;
            cur_phase  = 2'd2;
            drive_tx_dqs_low;
            #(t_qtr_ck);
            drive_ac_phase(2'd2);
            drive_tx_rise(2'd2);
            #(t_qtr_ck);
            ddr_ck_int = 1'b1;            // Phase 2 CK rise
            drive_tx_dqs_high(2'd2);
            #(t_qtr_ck);
            drive_tx_fall_dq(2'd2);
            #(t_qtr_ck);

            // Phase 3: t = 12*q .. 15*q (finishes 1*q before next posedge dfi_clk)
            ddr_ck_int = 1'b0;
            cur_phase  = 2'd3;
            drive_tx_dqs_low;
            #(t_qtr_ck);
            drive_ac_phase(2'd3);
            drive_tx_rise(2'd3);
            #(t_qtr_ck);
            ddr_ck_int = 1'b1;            // Phase 3 CK rise
            drive_tx_dqs_high(2'd3);
            #(t_qtr_ck);
            drive_tx_fall_dq(2'd3);
        end
    end
    /* verilator lint_on STMTDLY */
    /* verilator lint_on BLKSEQ */

    // Clock outputs gated by dfi_dram_clk_disable
    genvar r;
    generate
        for (r = 0; r < NUM_RANKS; r = r + 1) begin : gen_ck_out
            assign ddr_ck_t[r] = dfi_dram_clk_disable[r] ? 1'b0 : ddr_ck_int;
            assign ddr_ck_c[r] = dfi_dram_clk_disable[r] ? 1'b1 : ~ddr_ck_int;
        end
    endgenerate

    //-------------------------------------------------------------------------
    // 3. Bidirectional POD12 Pad Drivers & Per-Lane RX Deserializer
    //-------------------------------------------------------------------------
    wire _unused_io_ok = (&io_tx_dqs_postamble) & per_valid & (|cur_phase);

    genvar g;
    generate
        for (g = 0; g < PHY_DM_W; g = g + 1) begin : gen_dbyte_io
            assign ddr_dq[g*8 +: 8] = tx_dq_oe[g]  ? tx_dq_drv[g*8 +: 8] : 8'hzz;
            assign ddr_dm_n[g]      = tx_dq_oe[g]  ? tx_dm_n_drv[g]      : 1'bz;
            assign ddr_dqs_t[g]     = tx_dqs_oe[g] ? tx_dqs_t_drv[g]     : 1'bz;
            assign ddr_dqs_c[g]     = tx_dqs_oe[g] ? tx_dqs_c_drv[g]     : 1'bz;

            // Write leveling DQ feedback (bit 0 of lane DQ)
            assign io_wlvl_dq_fb[g] = ddr_dq[g*8];

            // RX DQS Deserializer per byte lane (8-entry arm & done FIFOs for pipelined reads)
            reg [63:0] cap_shift;
            reg [3:0]  cap_beat_cnt;
            reg        cap_active;
            reg [3:0]  cap_cur_beats;
            reg [3:0]  cap_cur_phases;

            reg [3:0]  arm_q_beats  [0:7];
            reg [3:0]  arm_q_phases [0:7];
            reg [3:0]  arm_wr_ptr;
            reg [3:0]  arm_rd_ptr;

            reg [63:0] done_q_data   [0:7];
            reg [3:0]  done_q_phases [0:7];
            reg        done_q_gok    [0:7];
            reg [3:0]  done_wr_ptr;
            reg [3:0]  done_rd_ptr;

            integer qi;
            initial begin
                cap_shift      = 64'd0;
                cap_beat_cnt   = 4'd0;
                cap_active     = 1'b0;
                cap_cur_beats  = 4'd8;
                cap_cur_phases = 4'd0;
                arm_wr_ptr     = 4'd0;
                arm_rd_ptr     = 4'd0;
                done_wr_ptr    = 4'd0;
                done_rd_ptr    = 4'd0;
                for (qi = 0; qi < 8; qi = qi + 1) begin
                    arm_q_beats[qi]   = 4'd8;
                    arm_q_phases[qi]  = 4'd0;
                    done_q_data[qi]   = 64'd0;
                    done_q_phases[qi] = 4'd0;
                    done_q_gok[qi]    = 1'b0;
                end
            end

            wire [7:0] ln_gate_target  = SIM_GATE_TARGET  + g[7:0];
            wire [7:0] ln_rdeye_center = SIM_RDEYE_CENTER + g[7:0];
            wire       ln_gate_ok      = (!delay_cal_en) ||
                                         in_window_8b(io_gate_dly[g*8 +: 8], ln_gate_target, SIM_EYE_HALF_W);
            wire       ln_rdeye_ok     = (!delay_cal_en) ||
                                         (in_window_8b(io_rd_eye_dly[g*8 +: 8], ln_rdeye_center, SIM_EYE_HALF_W) &&
                                          in_window_7b(rx_vref_val, SIM_VREF_CENTER, SIM_VREF_HALF_W));

            // Count expected beats from io_rx_gate_en[g*4 +: 4]
            wire [3:0] gate_en_bits  = io_rx_gate_en[g*4 +: 4];
            wire [2:0] num_exp_beats = {2'b00, gate_en_bits[0]} + {2'b00, gate_en_bits[1]} +
                                       {2'b00, gate_en_bits[2]} + {2'b00, gate_en_bits[3]};
            wire [3:0] exp_beats_x2  = {num_exp_beats, 1'b0};
            wire [7:0] sampled_dq    = ln_rdeye_ok ? ddr_dq[g*8 +: 8] : (ddr_dq[g*8 +: 8] ^ 8'hA5);

            // 90-degree delayed DQS strobe to center-sample edge-aligned DRAM DQ
            wire dqs_rx_raw = (!tx_dqs_oe[g] && !io_tx_wlvl_mode[g]) ? ddr_dqs_t[g] : 1'bz;
            reg  dqs_rx_dly;
            initial dqs_rx_dly = 1'bz;
            always @(dqs_rx_raw) begin
                dqs_rx_dly <= #(t_qtr_ck) dqs_rx_raw;
            end

            // Capture rising & falling edges of 90-deg shifted DQS from DRAM
            always @(posedge dqs_rx_dly or negedge dqs_rx_dly or negedge dfi_rst_n) begin
                if (!dfi_rst_n) begin
                    cap_shift      <= 64'd0;
                    cap_beat_cnt   <= 4'd0;
                    cap_active     <= 1'b0;
                    cap_cur_beats  <= 4'd8;
                    cap_cur_phases <= 4'd0;
                    arm_rd_ptr     <= 4'd0;
                    done_wr_ptr    <= 4'd0;
                end else if (dqs_rx_dly === 1'b1 || dqs_rx_dly === 1'b0) begin
                    if (!cap_active) begin
                        // Ignore DQS low preamble (z->0); start capture on first rising DQS edge
                        if ((arm_rd_ptr != arm_wr_ptr) && (dqs_rx_dly === 1'b1)) begin
                            cap_cur_beats  <= arm_q_beats[arm_rd_ptr[2:0]];
                            cap_cur_phases <= arm_q_phases[arm_rd_ptr[2:0]];
                            arm_rd_ptr     <= arm_rd_ptr + 4'd1;
                            cap_shift[7:0] <= sampled_dq;
                            cap_beat_cnt   <= 4'd1;
                            cap_active     <= 1'b1;
                        end
                    end else begin
                        cap_shift[cap_beat_cnt[2:0]*8 +: 8] <= sampled_dq;
                        if ((cap_beat_cnt + 4'd1) >= cap_cur_beats) begin
                            done_q_data[done_wr_ptr[2:0]]   <= (cap_shift & ~(64'hFF << (cap_beat_cnt[2:0]*8))) |
                                                               ({56'd0, sampled_dq} << (cap_beat_cnt[2:0]*8));
                            done_q_phases[done_wr_ptr[2:0]] <= cap_cur_phases;
                            done_q_gok[done_wr_ptr[2:0]]    <= ln_gate_ok;
                            done_wr_ptr                     <= done_wr_ptr + 4'd1;
                            cap_beat_cnt                    <= 4'd0;
                            cap_active                      <= 1'b0;
                        end else begin
                            cap_beat_cnt <= cap_beat_cnt + 4'd1;
                        end
                    end
                end
            end

            // Sync to dfi_clk + BIST IO loopback
            always @(posedge dfi_clk) begin
                if (!dfi_rst_n) begin
                    arm_wr_ptr                  <= 4'd0;
                    done_rd_ptr                 <= 4'd0;
                    io_rx_dq_beats[g*64 +: 64]  <= 64'd0;
                    io_rx_valid[g*4 +: 4]       <= 4'd0;
                    io_rx_gate_ok[g]            <= 1'b0;
                end else begin
                    io_rx_valid[g*4 +: 4] <= 4'd0;
                    io_rx_gate_ok[g]      <= 1'b0;

                    if (io_bist_io_lb[g] && (|io_tx_wr_en[g*4 +: 4])) begin
                        // IO Pad Loopback path for BIST
                        io_rx_dq_beats[g*64 +: 64] <= io_tx_dq_beats[g*64 +: 64];
                        io_rx_valid[g*4 +: 4]      <= io_tx_wr_en[g*4 +: 4];
                        io_rx_gate_ok[g]           <= 1'b1;
                    end else begin
                        // Enqueue read gate on dfi_rddata_en
                        if (|gate_en_bits) begin
                            arm_q_beats[arm_wr_ptr[2:0]]  <= (exp_beats_x2 != 4'd0) ? exp_beats_x2 : 4'd8;
                            arm_q_phases[arm_wr_ptr[2:0]] <= gate_en_bits;
                            arm_wr_ptr                    <= arm_wr_ptr + 4'd1;
                        end

                        // Deliver captured burst to digital DBYTE lane
                        if (done_rd_ptr != done_wr_ptr) begin
                            if (done_q_gok[done_rd_ptr[2:0]]) begin
                                io_rx_dq_beats[g*64 +: 64] <= done_q_data[done_rd_ptr[2:0]];
                                io_rx_valid[g*4 +: 4]      <= done_q_phases[done_rd_ptr[2:0]];
                                io_rx_gate_ok[g]           <= 1'b1;
                            end
                            done_rd_ptr <= done_rd_ptr + 4'd1;
                        end
                    end
                end
            end
        end
    endgenerate

endmodule

`endif
