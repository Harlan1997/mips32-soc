//-----------------------------------------------------------------------------
// Module: ddr4phy_top
// Description: Commercial ASIC DDR4 Digital PHY Top-Level (DFI 4.0 1:4)
//   - Integrates:
//       * ddr4phy_csr          (APB3 CSR slave 0x200-0x224)
//       * ddr4phy_train_engine (5-stage hardware training + LFSR BIST)
//       * ddr4phy_ac_lane      (4:1 AC serializer interface + DDR4 pin mux)
//       * PHY_DM_W x ddr4phy_dbyte_lane (8-bit DQ + DQS + DM_n datapaths)
//       * ddr4phy_io_macro     (TSMC N28 Analog/IO Hard Macro boundary)
//   - Implements DFI 4.0 handshakes:
//       dfi_init_start/complete, dfi_ctrlupd_req/ack,
//       dfi_phyupd_req/type/ack, dfi_lp_ctrl_req/data_req/wakeup/ack
//   - Pure synthesizable Verilog-2001, zero delays, synchronous active-low rst.
//-----------------------------------------------------------------------------
`timescale 1ns/1ps

module ddr4phy_top #(
    parameter DQ_WIDTH         = 32,
    parameter ECC_ENABLE       = 1,
    parameter PHY_DQ_W         = DQ_WIDTH + ((ECC_ENABLE != 0) ? 8 : 0),
    parameter PHY_DM_W         = PHY_DQ_W / 8,
    parameter NUM_RANKS        = 1,
    parameter BG_WIDTH         = 2,
    parameter BA_WIDTH         = 2,
    /* verilator lint_off UNUSEDPARAM */
    parameter ROW_WIDTH        = 16,
    parameter COL_WIDTH        = 10,
    /* verilator lint_on UNUSEDPARAM */
    // Simulation/IO Macro calibration target parameters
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
    // Clocks & Reset
    input  wire                   dfi_clk,
    input  wire                   dfi_rst_n,

    // APB3 CSR Slave Interface (0x200 - 0x3FF, synchronous to dfi_clk)
    input  wire                   psel,
    input  wire                   penable,
    input  wire                   pwrite,
    input  wire [11:0]            paddr,
    input  wire [31:0]            pwdata,
    output wire [31:0]            prdata,
    output wire                   pready,
    output wire                   pslverr,

    // DFI 4.0 (1:4) Control / Command Interface (Controller -> PHY)
    input  wire [4*17-1:0]        dfi_address,
    input  wire [4*BA_WIDTH-1:0]  dfi_bank,
    input  wire [4*BG_WIDTH-1:0]  dfi_bg,
    input  wire [3:0]             dfi_act_n,
    input  wire [3:0]             dfi_ras_n,
    input  wire [3:0]             dfi_cas_n,
    input  wire [3:0]             dfi_we_n,
    input  wire [4*NUM_RANKS-1:0] dfi_cs_n,
    input  wire [4*NUM_RANKS-1:0] dfi_cke,
    input  wire [4*NUM_RANKS-1:0] dfi_odt,
    input  wire [3:0]             dfi_reset_n,

    // DFI 4.0 Write Data Interface (Controller -> PHY)
    input  wire [3:0]             dfi_wrdata_en,
    input  wire [8*PHY_DQ_W-1:0]  dfi_wrdata,
    input  wire [8*PHY_DM_W-1:0]  dfi_wrdata_mask,

    // DFI 4.0 Read Data Interface (Controller <-> PHY)
    input  wire [3:0]             dfi_rddata_en,
    output wire [8*PHY_DQ_W-1:0]  dfi_rddata,
    output wire [3:0]             dfi_rddata_valid,

    // DFI 4.0 Update, Status, Low-Power & Training Interface
    input  wire                   dfi_init_start,
    output wire                   dfi_init_complete,
    input  wire                   dfi_ctrlupd_req,
    output wire                   dfi_ctrlupd_ack,
    output wire                   dfi_phyupd_req,
    output wire [1:0]             dfi_phyupd_type,
    input  wire                   dfi_phyupd_ack,
    input  wire                   dfi_lp_ctrl_req,
    input  wire                   dfi_lp_data_req,
    input  wire [3:0]             dfi_lp_wakeup,
    output wire                   dfi_lp_ack,
    input  wire [NUM_RANKS-1:0]   dfi_dram_clk_disable,
    input  wire [3:0]             dfi_parity_in,
    output reg                    dfi_alert_n,

    // Speed-Bin & Mode Register Configuration from Controller
    input  wire [7:0]             ctrl_cfg_cl,
    input  wire [7:0]             ctrl_cfg_cwl,
    input  wire [13:0]            ctrl_cfg_mr1,
    input  wire [13:0]            ctrl_cfg_mr3,
    input  wire [13:0]            ctrl_cfg_mr6,

    // DDR4 DRAM Pin Interface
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
);

    /* verilator lint_off UNUSEDPARAM */
    /* verilator lint_off UNUSEDSIGNAL */

    //-------------------------------------------------------------------------
    // Internal Interconnects
    //-------------------------------------------------------------------------
    wire        cfg_train_en;
    wire        cfg_train_start_pulse;
    wire        cfg_wlvl_en;
    wire        cfg_gate_en;
    wire        cfg_rdeye_en;
    wire        cfg_wreye_en;
    wire        cfg_vref_en;
    wire        cfg_vt_track_en;
    wire        cfg_bist_en;
    wire        cfg_bist_loopback;
    wire        cfg_csr_delay_override;

    wire [15:0] cfg_bist_len;
    wire [15:0] cfg_bist_seed;
    wire [6:0]  cfg_rx_vref_val;
    wire [6:0]  cfg_dram_vref_val;
    wire [15:0] cfg_vt_interval;
    wire [7:0]  cfg_vt_step_limit;

    wire        pll_lock;
    wire        zq_cal_done;
    wire        dll_lock;
    wire [7:0]  zq_pu_code;
    wire [7:0]  zq_pd_code;
    wire [1:0]  io_vt_drift_dir;

    wire        sts_train_done;
    wire        sts_train_err;
    wire [2:0]  sts_train_stage;
    wire        sts_bist_done;
    wire        sts_bist_pass;
    wire [15:0] sts_bist_err_cnt;
    wire [6:0]  train_rx_vref_val;
    wire [6:0]  train_dram_vref_val;
    wire        train_vref_upd;
    wire [7:0]  sts_vt_drift_status;

    wire [PHY_DM_W*8-1:0] csr_wlvl_dly;
    wire [PHY_DM_W*8-1:0] csr_gate_dly;
    wire [PHY_DM_W*8-1:0] csr_rd_eye_dly;
    wire [PHY_DM_W*8-1:0] csr_wr_eye_dly;

    wire [PHY_DM_W*8-1:0] act_wlvl_dly;
    wire [PHY_DM_W*8-1:0] act_gate_dly;
    wire [PHY_DM_W*8-1:0] act_rd_eye_dly;
    wire [PHY_DM_W*8-1:0] act_wr_eye_dly;
    wire [6:0]            act_rx_vref_val;
    wire [6:0]            act_dram_vref_val;

    wire [3:0]            cfg_lane_sel;
    wire [4:0]            sts_rd_eye_left;
    wire [4:0]            sts_rd_eye_right;
    wire [4:0]            sts_wr_eye_left;
    wire [4:0]            sts_wr_eye_right;

    // Training AC override wires (1-phase)
    wire                  train_ac_sel;
    wire [16:0]           train_address;
    wire [BA_WIDTH-1:0]   train_bank;
    wire [BG_WIDTH-1:0]   train_bg;
    wire                  train_act_n;
    wire                  train_ras_n;
    wire                  train_cas_n;
    wire                  train_we_n;
    wire [NUM_RANKS-1:0]  train_cs_n;
    wire [NUM_RANKS-1:0]  train_cke;
    wire [NUM_RANKS-1:0]  train_odt;
    wire                  train_reset_n;

    // Training & BIST DBYTE controls
    wire        train_active;
    wire        train_wlvl_mode;
    wire        train_wlvl_pulse;
    wire [3:0]  train_wr_en;
    wire [63:0] train_wr_data;
    wire [3:0]  train_rddata_en;

    wire        bist_active;
    wire        bist_tx_valid;
    wire [63:0] bist_tx_data;
    wire [1:0]  tx_ck_phase;

    // AC Lane -> IO Macro
    wire [4*17-1:0]        io_ac_addr;
    wire [4*BA_WIDTH-1:0]  io_ac_ba;
    wire [4*BG_WIDTH-1:0]  io_ac_bg;
    wire [3:0]             io_ac_act_n;
    wire [4*NUM_RANKS-1:0] io_ac_cs_n;
    wire [4*NUM_RANKS-1:0] io_ac_cke;
    wire [4*NUM_RANKS-1:0] io_ac_odt;
    wire [3:0]             io_ac_reset_n;
    wire [3:0]             io_ac_par;
    wire                   io_alert_n;

    // DBYTE Lanes <-> IO Macro & Training Engine
    wire [PHY_DM_W*4-1:0]  io_tx_wr_en;
    wire [PHY_DM_W*64-1:0] io_tx_dq_beats;
    wire [PHY_DM_W*8-1:0]  io_tx_dm_n_beats;
    wire [PHY_DM_W-1:0]    io_tx_dqs_preamble;
    wire [PHY_DM_W-1:0]    io_tx_dqs_postamble;
    wire [PHY_DM_W-1:0]    io_tx_wlvl_mode;
    wire [PHY_DM_W-1:0]    io_tx_wlvl_pulse;
    wire [PHY_DM_W-1:0]    io_bist_io_lb;

    wire [PHY_DM_W*4-1:0]  io_rx_gate_en;
    wire [PHY_DM_W*64-1:0] io_rx_dq_beats;
    wire [PHY_DM_W*4-1:0]  io_rx_valid;
    wire [PHY_DM_W-1:0]    io_rx_gate_ok;
    wire [PHY_DM_W-1:0]    io_wlvl_dq_fb;

    wire [PHY_DM_W*8-1:0]  io_wlvl_dly;
    wire [PHY_DM_W*8-1:0]  io_gate_dly;
    wire [PHY_DM_W*8-1:0]  io_rd_eye_dly;
    wire [PHY_DM_W*8-1:0]  io_wr_eye_dly;

    wire [PHY_DM_W-1:0]    lane_wlvl_dq_fb;
    wire [PHY_DM_W-1:0]    lane_rx_gate_ok;
    wire [PHY_DM_W*64-1:0] lane_rx_data;
    wire [PHY_DM_W*4-1:0]  lane_rx_valid;

    wire [PHY_DM_W*4-1:0]  lane_dfi_rddata_valid;

    //-------------------------------------------------------------------------
    // DFI 4.0 CtrlUpd, Low-Power & Alert Synchronizer
    //-------------------------------------------------------------------------
    reg alert_n_sync0;
    reg ctrlupd_ack_r;
    reg lp_ack_r;

    wire lp_req            = dfi_lp_ctrl_req | dfi_lp_data_req;
    assign dfi_ctrlupd_ack = ctrlupd_ack_r & dfi_ctrlupd_req;
    assign dfi_lp_ack      = lp_ack_r & lp_req;

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            ctrlupd_ack_r   <= 1'b0;
            lp_ack_r        <= 1'b0;
            alert_n_sync0   <= 1'b1;
            dfi_alert_n     <= 1'b1;
        end else begin
            // DFI 4.0 ctrlupd handshake: ack when requested and not in phyupd
            if (dfi_ctrlupd_req && !dfi_phyupd_req) begin
                ctrlupd_ack_r <= 1'b1;
            end else begin
                ctrlupd_ack_r <= 1'b0;
            end

            // DFI 4.0 low-power handshake: ack when idle and valid wakeup threshold specified
            if (lp_req && (|dfi_lp_wakeup) && !train_active && !bist_active && !dfi_phyupd_req) begin
                lp_ack_r <= 1'b1;
            end else if (!lp_req) begin
                lp_ack_r <= 1'b0;
            end

            // 2-FF synchronizer for DRAM ALERT_n
            alert_n_sync0 <= io_alert_n;
            dfi_alert_n   <= alert_n_sync0;
        end
    end

    //-------------------------------------------------------------------------
    // 1. PHY APB3 CSR Slave
    //-------------------------------------------------------------------------
    ddr4phy_csr #(
        .PHY_DM_W (PHY_DM_W)
    ) u_csr (
        .clk                    (dfi_clk),
        .rst_n                  (dfi_rst_n),
        .psel                   (psel),
        .penable                (penable),
        .pwrite                 (pwrite),
        .paddr                  (paddr),
        .pwdata                 (pwdata),
        .prdata                 (prdata),
        .pready                 (pready),
        .pslverr                (pslverr),

        .cfg_train_en           (cfg_train_en),
        .cfg_train_start_pulse  (cfg_train_start_pulse),
        .cfg_wlvl_en            (cfg_wlvl_en),
        .cfg_gate_en            (cfg_gate_en),
        .cfg_rdeye_en           (cfg_rdeye_en),
        .cfg_wreye_en           (cfg_wreye_en),
        .cfg_vref_en            (cfg_vref_en),
        .cfg_vt_track_en        (cfg_vt_track_en),
        .cfg_bist_en            (cfg_bist_en),
        .cfg_bist_loopback      (cfg_bist_loopback),
        .cfg_csr_delay_override (cfg_csr_delay_override),

        .sts_pll_lock           (pll_lock),
        .sts_zq_cal_done        (zq_cal_done),
        .sts_dll_lock           (dll_lock),
        .sts_train_done         (sts_train_done),
        .sts_train_err          (sts_train_err),
        .sts_train_stage        (sts_train_stage),
        .sts_bist_done          (sts_bist_done),
        .sts_bist_pass          (sts_bist_pass),

        .cfg_bist_len           (cfg_bist_len),
        .cfg_bist_seed          (cfg_bist_seed),
        .sts_bist_err_cnt       (sts_bist_err_cnt),

        .cfg_rx_vref_val        (cfg_rx_vref_val),
        .cfg_dram_vref_val      (cfg_dram_vref_val),
        .train_rx_vref_val      (train_rx_vref_val),
        .train_dram_vref_val    (train_dram_vref_val),
        .train_vref_upd         (train_vref_upd),
        .sts_zq_pu_code         (zq_pu_code),
        .sts_zq_pd_code         (zq_pd_code),

        .csr_wlvl_dly           (csr_wlvl_dly),
        .csr_gate_dly           (csr_gate_dly),
        .csr_rd_eye_dly         (csr_rd_eye_dly),
        .csr_wr_eye_dly         (csr_wr_eye_dly),

        .act_wlvl_dly           (act_wlvl_dly),
        .act_gate_dly           (act_gate_dly),
        .act_rd_eye_dly         (act_rd_eye_dly),
        .act_wr_eye_dly         (act_wr_eye_dly),

        .cfg_lane_sel           (cfg_lane_sel),
        .sts_rd_eye_left        (sts_rd_eye_left),
        .sts_rd_eye_right       (sts_rd_eye_right),
        .sts_wr_eye_left        (sts_wr_eye_left),
        .sts_wr_eye_right       (sts_wr_eye_right),

        .cfg_vt_interval        (cfg_vt_interval),
        .cfg_vt_step_limit      (cfg_vt_step_limit),
        .sts_vt_drift_status    (sts_vt_drift_status)
    );

    //-------------------------------------------------------------------------
    // 2. PHY Hardware Training & BIST Engine
    //-------------------------------------------------------------------------
    ddr4phy_train_engine #(
        .PHY_DM_W  (PHY_DM_W),
        .NUM_RANKS (NUM_RANKS),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH)
    ) u_train_engine (
        .dfi_clk                (dfi_clk),
        .dfi_rst_n              (dfi_rst_n),

        .dfi_init_start         (dfi_init_start),
        .dfi_init_complete      (dfi_init_complete),
        .dfi_phyupd_req         (dfi_phyupd_req),
        .dfi_phyupd_type        (dfi_phyupd_type),
        .dfi_phyupd_ack         (dfi_phyupd_ack),

        .pll_lock               (pll_lock),
        .zq_cal_done            (zq_cal_done),
        .dll_lock               (dll_lock),
        .io_vt_drift_dir        (io_vt_drift_dir),

        .ctrl_cfg_cl            (ctrl_cfg_cl),
        .ctrl_cfg_cwl           (ctrl_cfg_cwl),
        .ctrl_cfg_mr1           (ctrl_cfg_mr1),
        .ctrl_cfg_mr3           (ctrl_cfg_mr3),
        .ctrl_cfg_mr6           (ctrl_cfg_mr6),
        .tx_ck_phase            (tx_ck_phase),

        .cfg_train_en           (cfg_train_en),
        .cfg_train_start_pulse  (cfg_train_start_pulse),
        .cfg_wlvl_en            (cfg_wlvl_en),
        .cfg_gate_en            (cfg_gate_en),
        .cfg_rdeye_en           (cfg_rdeye_en),
        .cfg_wreye_en           (cfg_wreye_en),
        .cfg_vref_en            (cfg_vref_en),
        .cfg_vt_track_en        (cfg_vt_track_en),
        .cfg_bist_en            (cfg_bist_en),
        .cfg_csr_delay_override (cfg_csr_delay_override),

        .cfg_bist_len           (cfg_bist_len),
        .cfg_bist_seed          (cfg_bist_seed),
        .cfg_rx_vref_val        (cfg_rx_vref_val),
        .cfg_dram_vref_val      (cfg_dram_vref_val),
        .cfg_vt_interval        (cfg_vt_interval),
        .cfg_vt_step_limit      (cfg_vt_step_limit),

        .cfg_lane_sel           (cfg_lane_sel),
        .csr_wlvl_dly           (csr_wlvl_dly),
        .csr_gate_dly           (csr_gate_dly),
        .csr_rd_eye_dly         (csr_rd_eye_dly),
        .csr_wr_eye_dly         (csr_wr_eye_dly),

        .sts_train_done         (sts_train_done),
        .sts_train_err          (sts_train_err),
        .sts_train_stage        (sts_train_stage),
        .sts_bist_done          (sts_bist_done),
        .sts_bist_pass          (sts_bist_pass),
        .sts_bist_err_cnt       (sts_bist_err_cnt),
        .train_rx_vref_val      (train_rx_vref_val),
        .train_dram_vref_val    (train_dram_vref_val),
        .train_vref_upd         (train_vref_upd),
        .sts_vt_drift_status    (sts_vt_drift_status),

        .act_wlvl_dly           (act_wlvl_dly),
        .act_gate_dly           (act_gate_dly),
        .act_rd_eye_dly         (act_rd_eye_dly),
        .act_wr_eye_dly         (act_wr_eye_dly),
        .act_rx_vref_val        (act_rx_vref_val),
        .act_dram_vref_val      (act_dram_vref_val),

        .sts_rd_eye_left        (sts_rd_eye_left),
        .sts_rd_eye_right       (sts_rd_eye_right),
        .sts_wr_eye_left        (sts_wr_eye_left),
        .sts_wr_eye_right       (sts_wr_eye_right),

        .train_ac_sel           (train_ac_sel),
        .train_address          (train_address),
        .train_bank             (train_bank),
        .train_bg               (train_bg),
        .train_act_n            (train_act_n),
        .train_ras_n            (train_ras_n),
        .train_cas_n            (train_cas_n),
        .train_we_n             (train_we_n),
        .train_cs_n             (train_cs_n),
        .train_cke              (train_cke),
        .train_odt              (train_odt),
        .train_reset_n          (train_reset_n),

        .train_active           (train_active),
        .train_wlvl_mode        (train_wlvl_mode),
        .train_wlvl_pulse       (train_wlvl_pulse),
        .train_wr_en            (train_wr_en),
        .train_wr_data          (train_wr_data),
        .train_rddata_en        (train_rddata_en),

        .bist_active            (bist_active),
        .bist_tx_valid          (bist_tx_valid),
        .bist_tx_data           (bist_tx_data),

        .lane_wlvl_dq_fb        (lane_wlvl_dq_fb),
        .lane_rx_gate_ok        (lane_rx_gate_ok),
        .lane_rx_data           (lane_rx_data),
        .lane_rx_valid          (lane_rx_valid)
    );

    //-------------------------------------------------------------------------
    // 3. AC 4:1 Lane Interface
    //-------------------------------------------------------------------------
    ddr4phy_ac_lane #(
        .NUM_RANKS (NUM_RANKS),
        .BG_WIDTH  (BG_WIDTH),
        .BA_WIDTH  (BA_WIDTH)
    ) u_ac_lane (
        .dfi_clk       (dfi_clk),
        .dfi_rst_n     (dfi_rst_n),

        .dfi_address   (dfi_address),
        .dfi_bank      (dfi_bank),
        .dfi_bg        (dfi_bg),
        .dfi_act_n     (dfi_act_n),
        .dfi_ras_n     (dfi_ras_n),
        .dfi_cas_n     (dfi_cas_n),
        .dfi_we_n      (dfi_we_n),
        .dfi_cs_n      (dfi_cs_n),
        .dfi_cke       (dfi_cke),
        .dfi_odt       (dfi_odt),
        .dfi_reset_n   (dfi_reset_n),
        .dfi_parity_in (dfi_parity_in),

        .train_ac_sel  (train_ac_sel),
        .train_address (train_address),
        .train_bank    (train_bank),
        .train_bg      (train_bg),
        .train_act_n   (train_act_n),
        .train_ras_n   (train_ras_n),
        .train_cas_n   (train_cas_n),
        .train_we_n    (train_we_n),
        .train_cs_n    (train_cs_n),
        .train_cke     (train_cke),
        .train_odt     (train_odt),
        .train_reset_n (train_reset_n),

        .io_ac_addr    (io_ac_addr),
        .io_ac_ba      (io_ac_ba),
        .io_ac_bg      (io_ac_bg),
        .io_ac_act_n   (io_ac_act_n),
        .io_ac_cs_n    (io_ac_cs_n),
        .io_ac_cke     (io_ac_cke),
        .io_ac_odt     (io_ac_odt),
        .io_ac_reset_n (io_ac_reset_n),
        .io_ac_par     (io_ac_par)
    );

    //-------------------------------------------------------------------------
    // 4. DBYTE Lanes (PHY_DM_W instances, 4..9 lanes)
    //    Beat packing per spec 2.2:
    //      dfi_wrdata[b*PHY_DQ_W + ln*8 +: 8] -> lane ln beat b (b = 0..7)
    //      dfi_wrdata_mask[b*PHY_DM_W + ln]   -> lane ln beat b mask
    //-------------------------------------------------------------------------
    genvar ln_idx, b_idx;
    generate
        for (ln_idx = 0; ln_idx < PHY_DM_W; ln_idx = ln_idx + 1) begin : gen_dbyte
            wire [63:0] ln_dfi_wrdata;
            wire [7:0]  ln_dfi_wrmask;
            wire [63:0] ln_dfi_rddata;

            for (b_idx = 0; b_idx < 8; b_idx = b_idx + 1) begin : gen_beat_slice
                assign ln_dfi_wrdata[b_idx*8 +: 8] = dfi_wrdata[b_idx*PHY_DQ_W + ln_idx*8 +: 8];
                assign ln_dfi_wrmask[b_idx]        = dfi_wrdata_mask[b_idx*PHY_DM_W + ln_idx];
                assign dfi_rddata[b_idx*PHY_DQ_W + ln_idx*8 +: 8] = ln_dfi_rddata[b_idx*8 +: 8];
            end

            ddr4phy_dbyte_lane #(
                .LANE_ID (ln_idx)
            ) u_dbyte_lane (
                .dfi_clk               (dfi_clk),
                .dfi_rst_n             (dfi_rst_n),
                .tx_ck_phase           (tx_ck_phase),

                .dfi_wrdata_en         (dfi_wrdata_en),
                .dfi_lane_wrdata       (ln_dfi_wrdata),
                .dfi_lane_wrdata_mask  (ln_dfi_wrmask),

                .dfi_rddata_en         (dfi_rddata_en),
                .dfi_lane_rddata       (ln_dfi_rddata),
                .dfi_lane_rddata_valid (lane_dfi_rddata_valid[ln_idx*4 +: 4]),

                .train_active          (train_active),
                .train_wlvl_mode       (train_wlvl_mode),
                .train_wlvl_pulse      (train_wlvl_pulse),
                .train_wr_en           (train_wr_en),
                .train_wr_data         (train_wr_data),
                .train_rddata_en       (train_rddata_en),

                .bist_active           (bist_active),
                .bist_loopback         (cfg_bist_loopback),
                .bist_tx_valid         (bist_tx_valid),
                .bist_tx_data          (bist_tx_data),

                .lane_wlvl_dq_fb       (lane_wlvl_dq_fb[ln_idx]),
                .lane_rx_gate_ok       (lane_rx_gate_ok[ln_idx]),
                .lane_rx_data          (lane_rx_data[ln_idx*64 +: 64]),
                .lane_rx_valid         (lane_rx_valid[ln_idx*4 +: 4]),

                .cfg_wlvl_dly          (act_wlvl_dly[ln_idx*8 +: 8]),
                .cfg_gate_dly          (act_gate_dly[ln_idx*8 +: 8]),
                .cfg_rd_eye_dly        (act_rd_eye_dly[ln_idx*8 +: 8]),
                .cfg_wr_eye_dly        (act_wr_eye_dly[ln_idx*8 +: 8]),

                .io_tx_wr_en           (io_tx_wr_en[ln_idx*4 +: 4]),
                .io_tx_dq_beats        (io_tx_dq_beats[ln_idx*64 +: 64]),
                .io_tx_dm_n_beats      (io_tx_dm_n_beats[ln_idx*8 +: 8]),
                .io_tx_dqs_preamble    (io_tx_dqs_preamble[ln_idx]),
                .io_tx_dqs_postamble   (io_tx_dqs_postamble[ln_idx]),
                .io_tx_wlvl_mode       (io_tx_wlvl_mode[ln_idx]),
                .io_tx_wlvl_pulse      (io_tx_wlvl_pulse[ln_idx]),
                .io_bist_io_lb         (io_bist_io_lb[ln_idx]),

                .io_rx_gate_en         (io_rx_gate_en[ln_idx*4 +: 4]),
                .io_rx_dq_beats        (io_rx_dq_beats[ln_idx*64 +: 64]),
                .io_rx_valid           (io_rx_valid[ln_idx*4 +: 4]),
                .io_rx_gate_ok         (io_rx_gate_ok[ln_idx]),
                .io_wlvl_dq_fb         (io_wlvl_dq_fb[ln_idx]),

                .io_wlvl_dly           (io_wlvl_dly[ln_idx*8 +: 8]),
                .io_gate_dly           (io_gate_dly[ln_idx*8 +: 8]),
                .io_rd_eye_dly         (io_rd_eye_dly[ln_idx*8 +: 8]),
                .io_wr_eye_dly         (io_wr_eye_dly[ln_idx*8 +: 8])
            );
        end
    endgenerate

    // Unified DFI rddata_valid: asserted when all lanes deliver valid phase data
    reg [3:0] rddata_valid_all;
    integer v_ln;
    always @(*) begin
        rddata_valid_all = 4'b1111;
        for (v_ln = 0; v_ln < PHY_DM_W; v_ln = v_ln + 1) begin
            rddata_valid_all = rddata_valid_all & lane_dfi_rddata_valid[v_ln*4 +: 4];
        end
    end
    assign dfi_rddata_valid = rddata_valid_all;

    //-------------------------------------------------------------------------
    // 5. Analog / IO Hard Macro Boundary
    //-------------------------------------------------------------------------
    wire delay_cal_en = cfg_train_en | cfg_csr_delay_override;

    ddr4phy_io_macro #(
        .PHY_DQ_W         (PHY_DQ_W),
        .PHY_DM_W         (PHY_DM_W),
        .NUM_RANKS        (NUM_RANKS),
        .BG_WIDTH         (BG_WIDTH),
        .BA_WIDTH         (BA_WIDTH),
        .SIM_PLL_LOCK_CYC (SIM_PLL_LOCK_CYC),
        .SIM_ZQ_CAL_CYC   (SIM_ZQ_CAL_CYC),
        .SIM_DLL_LOCK_CYC (SIM_DLL_LOCK_CYC),
        .SIM_WLVL_TARGET  (SIM_WLVL_TARGET),
        .SIM_GATE_TARGET  (SIM_GATE_TARGET),
        .SIM_RDEYE_CENTER (SIM_RDEYE_CENTER),
        .SIM_WREYE_CENTER (SIM_WREYE_CENTER),
        .SIM_EYE_HALF_W   (SIM_EYE_HALF_W),
        .SIM_VREF_CENTER  (SIM_VREF_CENTER),
        .SIM_VREF_HALF_W  (SIM_VREF_HALF_W)
    ) u_io_macro (
        .dfi_clk              (dfi_clk),
        .dfi_rst_n            (dfi_rst_n),
        .delay_cal_en         (delay_cal_en),
        .dfi_dram_clk_disable (dfi_dram_clk_disable),

        .pll_lock             (pll_lock),
        .zq_cal_done          (zq_cal_done),
        .dll_lock             (dll_lock),
        .zq_pu_code           (zq_pu_code),
        .zq_pd_code           (zq_pd_code),
        .io_vt_drift_dir      (io_vt_drift_dir),

        .rx_vref_val          (act_rx_vref_val),
        .dram_vref_val        (act_dram_vref_val),

        .io_ac_addr           (io_ac_addr),
        .io_ac_ba             (io_ac_ba),
        .io_ac_bg             (io_ac_bg),
        .io_ac_act_n          (io_ac_act_n),
        .io_ac_cs_n           (io_ac_cs_n),
        .io_ac_cke            (io_ac_cke),
        .io_ac_odt            (io_ac_odt),
        .io_ac_reset_n        (io_ac_reset_n),
        .io_ac_par            (io_ac_par),
        .io_alert_n           (io_alert_n),

        .io_tx_wr_en          (io_tx_wr_en),
        .io_tx_dq_beats       (io_tx_dq_beats),
        .io_tx_dm_n_beats     (io_tx_dm_n_beats),
        .io_tx_dqs_preamble   (io_tx_dqs_preamble),
        .io_tx_dqs_postamble  (io_tx_dqs_postamble),
        .io_tx_wlvl_mode      (io_tx_wlvl_mode),
        .io_tx_wlvl_pulse     (io_tx_wlvl_pulse),
        .io_bist_io_lb        (io_bist_io_lb),

        .io_rx_gate_en        (io_rx_gate_en),
        .io_rx_dq_beats       (io_rx_dq_beats),
        .io_rx_valid          (io_rx_valid),
        .io_rx_gate_ok        (io_rx_gate_ok),
        .io_wlvl_dq_fb        (io_wlvl_dq_fb),

        .io_wlvl_dly          (io_wlvl_dly),
        .io_gate_dly          (io_gate_dly),
        .io_rd_eye_dly        (io_rd_eye_dly),
        .io_wr_eye_dly        (io_wr_eye_dly),

        .ddr_ck_t             (ddr_ck_t),
        .ddr_ck_c             (ddr_ck_c),
        .ddr_cke              (ddr_cke),
        .ddr_cs_n             (ddr_cs_n),
        .ddr_act_n            (ddr_act_n),
        .ddr_addr             (ddr_addr),
        .ddr_ba               (ddr_ba),
        .ddr_bg               (ddr_bg),
        .ddr_odt              (ddr_odt),
        .ddr_reset_n          (ddr_reset_n),
        .ddr_par              (ddr_par),
        .ddr_alert_n          (ddr_alert_n),
        .ddr_dm_n             (ddr_dm_n),
        .ddr_dq               (ddr_dq),
        .ddr_dqs_t            (ddr_dqs_t),
        .ddr_dqs_c            (ddr_dqs_c)
    );

endmodule
