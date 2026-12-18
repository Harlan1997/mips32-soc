//-----------------------------------------------------------------------------
// Module: ddr4phy_csr
// Description: Commercial DDR4 PHY APB3 CSR Slave (Offsets 0x200 - 0x224)
//   - Pure synthesizable Verilog-2001, synchronous active-low reset
//   - Supports indirect per-lane read/write via PHY_LANE_SEL across PHY_DM_W
//     byte lanes (4..9 lanes)
//-----------------------------------------------------------------------------
`timescale 1ns/1ps

module ddr4phy_csr #(
    parameter PHY_DM_W = 5
)(
    input  wire                   clk,
    input  wire                   rst_n,

    // APB3 Slave Interface
    input  wire                   psel,
    input  wire                   penable,
    input  wire                   pwrite,
    input  wire [11:0]            paddr,
    input  wire [31:0]            pwdata,
    output reg  [31:0]            prdata,
    output wire                   pready,
    output wire                   pslverr,

    // PHY_CTRL outputs
    output reg                    cfg_train_en,
    output reg                    cfg_train_start_pulse,
    output reg                    cfg_wlvl_en,
    output reg                    cfg_gate_en,
    output reg                    cfg_rdeye_en,
    output reg                    cfg_wreye_en,
    output reg                    cfg_vref_en,
    output reg                    cfg_vt_track_en,
    output reg                    cfg_bist_en,
    output reg                    cfg_bist_loopback,
    output reg                    cfg_csr_delay_override,

    // PHY_STATUS inputs
    input  wire                   sts_pll_lock,
    input  wire                   sts_zq_cal_done,
    input  wire                   sts_dll_lock,
    input  wire                   sts_train_done,
    input  wire                   sts_train_err,
    input  wire [2:0]             sts_train_stage,
    input  wire                   sts_bist_done,
    input  wire                   sts_bist_pass,

    // PHY_BIST_CFG / PHY_BIST_ERR
    output reg  [15:0]            cfg_bist_len,
    output reg  [15:0]            cfg_bist_seed,
    input  wire [15:0]            sts_bist_err_cnt,

    // PHY_VREF_CFG
    output reg  [6:0]             cfg_rx_vref_val,
    output reg  [6:0]             cfg_dram_vref_val,
    input  wire [6:0]             train_rx_vref_val,
    input  wire [6:0]             train_dram_vref_val,
    input  wire                   train_vref_upd,
    input  wire [7:0]             sts_zq_pu_code,
    input  wire [7:0]             sts_zq_pd_code,

    // Per-lane delay CSR override outputs (flattened across PHY_DM_W lanes)
    output wire [PHY_DM_W*8-1:0]  csr_wlvl_dly,
    output wire [PHY_DM_W*8-1:0]  csr_gate_dly,
    output wire [PHY_DM_W*8-1:0]  csr_rd_eye_dly,
    output wire [PHY_DM_W*8-1:0]  csr_wr_eye_dly,

    // Active per-lane delays from training engine (for readback)
    input  wire [PHY_DM_W*8-1:0]  act_wlvl_dly,
    input  wire [PHY_DM_W*8-1:0]  act_gate_dly,
    input  wire [PHY_DM_W*8-1:0]  act_rd_eye_dly,
    input  wire [PHY_DM_W*8-1:0]  act_wr_eye_dly,

    // Selected lane eye margins from training engine (RO, 5-bit tap indices 0..31)
    output wire [3:0]             cfg_lane_sel,
    input  wire [4:0]             sts_rd_eye_left,
    input  wire [4:0]             sts_rd_eye_right,
    input  wire [4:0]             sts_wr_eye_left,
    input  wire [4:0]             sts_wr_eye_right,

    // PHY_VT_CFG
    output reg  [15:0]            cfg_vt_interval,
    output reg  [7:0]             cfg_vt_step_limit,
    input  wire [7:0]             sts_vt_drift_status
);

    //-------------------------------------------------------------------------
    // Register Offsets (Spec 4.2)
    //-------------------------------------------------------------------------
    localparam [11:0] ADDR_PHY_ID         = 12'h200;
    localparam [11:0] ADDR_PHY_CTRL       = 12'h204;
    localparam [11:0] ADDR_PHY_STATUS     = 12'h208;
    localparam [11:0] ADDR_PHY_BIST_CFG   = 12'h20C;
    localparam [11:0] ADDR_PHY_BIST_ERR   = 12'h210;
    localparam [11:0] ADDR_PHY_VREF_CFG   = 12'h214;
    localparam [11:0] ADDR_PHY_LANE_SEL   = 12'h218;
    localparam [11:0] ADDR_PHY_LANE_DLY   = 12'h21C;
    localparam [11:0] ADDR_PHY_EYE_MARGIN = 12'h220;
    localparam [11:0] ADDR_PHY_VT_CFG     = 12'h224;

    localparam [31:0] PHY_ID_VAL          = 32'h5048_0100; // "PH" v1.0

    //-------------------------------------------------------------------------
    // APB3 Handshake
    //-------------------------------------------------------------------------
    wire apb_wr = psel & penable & pwrite;
    wire apb_rd = psel & (~pwrite);

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    //-------------------------------------------------------------------------
    // Internal Registers
    //-------------------------------------------------------------------------
    reg [3:0] lane_sel;
    assign cfg_lane_sel = lane_sel;

    reg [7:0] ovr_wlvl_dly   [0:PHY_DM_W-1];
    reg [7:0] ovr_gate_dly   [0:PHY_DM_W-1];
    reg [7:0] ovr_rd_eye_dly [0:PHY_DM_W-1];
    reg [7:0] ovr_wr_eye_dly [0:PHY_DM_W-1];

    integer i;
    genvar g;

    generate
        for (g = 0; g < PHY_DM_W; g = g + 1) begin : gen_pack_ovr
            assign csr_wlvl_dly[g*8 +: 8]   = ovr_wlvl_dly[g];
            assign csr_gate_dly[g*8 +: 8]   = ovr_gate_dly[g];
            assign csr_rd_eye_dly[g*8 +: 8] = ovr_rd_eye_dly[g];
            assign csr_wr_eye_dly[g*8 +: 8] = ovr_wr_eye_dly[g];
        end
    endgenerate

    //-------------------------------------------------------------------------
    // APB Write Logic
    //-------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            cfg_train_en           <= 1'b0;
            cfg_train_start_pulse  <= 1'b0;
            cfg_wlvl_en            <= 1'b1;
            cfg_gate_en            <= 1'b1;
            cfg_rdeye_en           <= 1'b1;
            cfg_wreye_en           <= 1'b1;
            cfg_vref_en            <= 1'b1;
            cfg_vt_track_en        <= 1'b0;
            cfg_bist_en            <= 1'b0;
            cfg_bist_loopback      <= 1'b1;
            cfg_csr_delay_override <= 1'b0;

            cfg_bist_len           <= 16'd64;
            cfg_bist_seed          <= 16'hACE1;

            cfg_rx_vref_val        <= 7'd36;
            cfg_dram_vref_val      <= 7'd36;

            lane_sel               <= 4'd0;

            cfg_vt_interval        <= 16'd1024;
            cfg_vt_step_limit      <= 8'd4;

            for (i = 0; i < PHY_DM_W; i = i + 1) begin
                ovr_wlvl_dly[i]   <= 8'd0;
                ovr_gate_dly[i]   <= 8'd0;
                ovr_rd_eye_dly[i] <= 8'd0;
                ovr_wr_eye_dly[i] <= 8'd0;
            end
        end else begin
            // Self-clearing trigger
            cfg_train_start_pulse <= 1'b0;

            // Training engine updates VREF registers unless overridden
            if (train_vref_upd && !cfg_csr_delay_override) begin
                cfg_rx_vref_val   <= train_rx_vref_val;
                cfg_dram_vref_val <= train_dram_vref_val;
            end

            if (apb_wr) begin
                case (paddr)
                    ADDR_PHY_CTRL: begin
                        cfg_train_en           <= pwdata[0];
                        cfg_train_start_pulse  <= pwdata[1];
                        cfg_wlvl_en            <= pwdata[2];
                        cfg_gate_en            <= pwdata[3];
                        cfg_rdeye_en           <= pwdata[4];
                        cfg_wreye_en           <= pwdata[5];
                        cfg_vref_en            <= pwdata[6];
                        cfg_vt_track_en        <= pwdata[7];
                        cfg_bist_en            <= pwdata[8];
                        cfg_bist_loopback      <= pwdata[9];
                        cfg_csr_delay_override <= pwdata[10];
                    end
                    ADDR_PHY_BIST_CFG: begin
                        cfg_bist_len  <= pwdata[15:0];
                        cfg_bist_seed <= pwdata[31:16];
                    end
                    ADDR_PHY_VREF_CFG: begin
                        cfg_rx_vref_val   <= pwdata[6:0];
                        cfg_dram_vref_val <= pwdata[14:8];
                    end
                    ADDR_PHY_LANE_SEL: begin
                        lane_sel <= pwdata[3:0];
                    end
                    ADDR_PHY_LANE_DLY: begin
                        for (i = 0; i < PHY_DM_W; i = i + 1) begin
                            if (lane_sel == i[3:0]) begin
                                ovr_wlvl_dly[i]   <= pwdata[7:0];
                                ovr_gate_dly[i]   <= pwdata[15:8];
                                ovr_rd_eye_dly[i] <= pwdata[23:16];
                                ovr_wr_eye_dly[i] <= pwdata[31:24];
                            end
                        end
                    end
                    ADDR_PHY_VT_CFG: begin
                        cfg_vt_interval   <= pwdata[15:0];
                        cfg_vt_step_limit <= pwdata[23:16];
                    end
                    default: begin
                        // RO or unmapped registers ignored
                    end
                endcase
            end
        end
    end

    //-------------------------------------------------------------------------
    // Indirect Lane Muxes for Readback
    //-------------------------------------------------------------------------
    reg [7:0] sel_wlvl_dly;
    reg [7:0] sel_gate_dly;
    reg [7:0] sel_rd_eye_dly;
    reg [7:0] sel_wr_eye_dly;

    always @(*) begin
        sel_wlvl_dly     = 8'd0;
        sel_gate_dly     = 8'd0;
        sel_rd_eye_dly   = 8'd0;
        sel_wr_eye_dly   = 8'd0;

        for (i = 0; i < PHY_DM_W; i = i + 1) begin
            if (lane_sel == i[3:0]) begin
                sel_wlvl_dly     = cfg_csr_delay_override ? ovr_wlvl_dly[i]   : act_wlvl_dly[i*8 +: 8];
                sel_gate_dly     = cfg_csr_delay_override ? ovr_gate_dly[i]   : act_gate_dly[i*8 +: 8];
                sel_rd_eye_dly   = cfg_csr_delay_override ? ovr_rd_eye_dly[i] : act_rd_eye_dly[i*8 +: 8];
                sel_wr_eye_dly   = cfg_csr_delay_override ? ovr_wr_eye_dly[i] : act_wr_eye_dly[i*8 +: 8];
            end
        end
    end

    //-------------------------------------------------------------------------
    // APB Read Logic
    //-------------------------------------------------------------------------
    always @(*) begin
        prdata = 32'd0;
        if (apb_rd) begin
            case (paddr)
                ADDR_PHY_ID: begin
                    prdata = PHY_ID_VAL;
                end
                ADDR_PHY_CTRL: begin
                    prdata = {21'd0,
                              cfg_csr_delay_override,
                              cfg_bist_loopback,
                              cfg_bist_en,
                              cfg_vt_track_en,
                              cfg_vref_en,
                              cfg_wreye_en,
                              cfg_rdeye_en,
                              cfg_gate_en,
                              cfg_wlvl_en,
                              1'b0,
                              cfg_train_en};
                end
                ADDR_PHY_STATUS: begin
                    prdata = {22'd0,
                              sts_bist_pass,
                              sts_bist_done,
                              sts_train_stage,
                              sts_train_err,
                              sts_train_done,
                              sts_dll_lock,
                              sts_zq_cal_done,
                              sts_pll_lock};
                end
                ADDR_PHY_BIST_CFG: begin
                    prdata = {cfg_bist_seed, cfg_bist_len};
                end
                ADDR_PHY_BIST_ERR: begin
                    prdata = {16'd0, sts_bist_err_cnt};
                end
                ADDR_PHY_VREF_CFG: begin
                    prdata = {sts_zq_pd_code,
                              sts_zq_pu_code,
                              1'b0, cfg_dram_vref_val,
                              1'b0, cfg_rx_vref_val};
                end
                ADDR_PHY_LANE_SEL: begin
                    prdata = {28'd0, lane_sel};
                end
                ADDR_PHY_LANE_DLY: begin
                    prdata = {sel_wr_eye_dly,
                              sel_rd_eye_dly,
                              sel_gate_dly,
                              sel_wlvl_dly};
                end
                ADDR_PHY_EYE_MARGIN: begin
                    prdata = {3'd0, sts_wr_eye_right,
                              3'd0, sts_wr_eye_left,
                              3'd0, sts_rd_eye_right,
                              3'd0, sts_rd_eye_left};
                end
                ADDR_PHY_VT_CFG: begin
                    prdata = {sts_vt_drift_status,
                              cfg_vt_step_limit,
                              cfg_vt_interval};
                end
                default: begin
                    prdata = 32'd0;
                end
            endcase
        end
    end

endmodule
