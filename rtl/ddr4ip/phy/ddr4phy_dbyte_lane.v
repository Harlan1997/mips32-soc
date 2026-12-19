//-----------------------------------------------------------------------------
// Module: ddr4phy_dbyte_lane
// Description: Single DDR4 Byte Lane Digital Datapath (8-bit DQ, 1-bit DQS,
//   1-bit DM_n). Instantiated PHY_DM_W times (4..9 lanes for x32/x40/x64/x72).
//   - TX path: 8-beat staging, DFI active-high mask -> DDR4 active-low DM_n
//     inversion, DQS preamble/toggle/postamble control, write leveling DQS
//     pulse control, training/BIST TX mux.
//   - RX path: DQS read gate control, 8-beat capture FIFO synchronous to
//     dfi_clk, dfi_rddata_valid alignment, internal/IO BIST loopback mux.
//   - Pure synthesizable Verilog-2001, zero delays, synchronous active-low rst.
//-----------------------------------------------------------------------------
`timescale 1ns/1ps

module ddr4phy_dbyte_lane #(
    /* verilator lint_off UNUSEDPARAM */
    parameter LANE_ID = 0
    /* verilator lint_on UNUSEDPARAM */
)(
    input  wire        dfi_clk,
    input  wire        dfi_rst_n,

    // Sub-DFI CK phase offset for odd Write Latency (WL % 4 = 0..3 CK)
    input  wire [1:0]  tx_ck_phase,

    // DFI Write Data Interface (per byte lane: 8 beats x 8b DQ, 8 beats x 1b DM)
    input  wire [3:0]  dfi_wrdata_en,
    input  wire [63:0] dfi_lane_wrdata,
    input  wire [7:0]  dfi_lane_wrdata_mask,

    // DFI Read Data Interface (per byte lane)
    input  wire [3:0]  dfi_rddata_en,
    output reg  [63:0] dfi_lane_rddata,
    output reg  [3:0]  dfi_lane_rddata_valid,

    // Training & BIST Controls
    input  wire        train_active,
    input  wire        train_wlvl_mode,
    input  wire        train_wlvl_pulse,
    input  wire [3:0]  train_wr_en,
    input  wire [63:0] train_wr_data,
    input  wire [3:0]  train_rddata_en,

    input  wire        bist_active,
    input  wire        bist_loopback,
    input  wire        bist_tx_valid,
    input  wire [63:0] bist_tx_data,

    // Feedback to Training / BIST Engine
    output reg         lane_wlvl_dq_fb,
    output reg         lane_rx_gate_ok,
    output wire [63:0] lane_rx_data,
    output wire [3:0]  lane_rx_valid,

    // Delay & Vref Controls (pass-through / registered to IO Macro)
    input  wire [7:0]  cfg_wlvl_dly,
    input  wire [7:0]  cfg_gate_dly,
    input  wire [7:0]  cfg_rd_eye_dly,
    input  wire [7:0]  cfg_wr_eye_dly,

    // Interface to IO Macro (per byte lane)
    output reg  [3:0]  io_tx_wr_en,
    output reg  [63:0] io_tx_dq_beats,
    output reg  [7:0]  io_tx_dm_n_beats,
    output reg         io_tx_dqs_preamble,
    output reg         io_tx_dqs_postamble,
    output reg         io_tx_wlvl_mode,
    output reg         io_tx_wlvl_pulse,
    output reg         io_bist_io_lb,

    output reg  [3:0]  io_rx_gate_en,
    input  wire [63:0] io_rx_dq_beats,
    input  wire [3:0]  io_rx_valid,
    input  wire        io_rx_gate_ok,
    input  wire        io_wlvl_dq_fb,

    output reg  [7:0]  io_wlvl_dly,
    output reg  [7:0]  io_gate_dly,
    output reg  [7:0]  io_rd_eye_dly,
    output reg  [7:0]  io_wr_eye_dly
);

    //-------------------------------------------------------------------------
    // TX Path Muxing, Sub-DFI CK Phase Shift & Staging
    //-------------------------------------------------------------------------
    reg  [3:0]  mux_wr_en;
    reg  [63:0] mux_wr_dq;
    reg  [7:0]  mux_wr_dm_n;
    reg         prev_wr_active;

    always @(*) begin
        if (bist_active) begin
            mux_wr_en   = bist_tx_valid ? 4'b1111 : 4'b0000;
            mux_wr_dq   = bist_tx_data;
            mux_wr_dm_n = 8'hFF;
        end else if (train_active) begin
            mux_wr_en   = train_wr_en;
            mux_wr_dq   = train_wr_data;
            mux_wr_dm_n = 8'hFF;
        end else begin
            mux_wr_en   = dfi_wrdata_en;
            mux_wr_dq   = dfi_lane_wrdata;
            // Invert DFI active-high mask to DDR4 active-low DM_n
            mux_wr_dm_n = ~dfi_lane_wrdata_mask;
        end
    end

    // Carry-over remainder phases for odd CWL (WL % 4 = 1, 2, or 3 CK)
    reg  [2:0]  rem_wr_en;
    reg  [47:0] rem_wr_dq;
    reg  [5:0]  rem_wr_dm_n;

    wire [1:0]  eff_tx_phase = bist_active ? 2'b00 : tx_ck_phase;
    reg  [3:0]  sh_wr_en;
    reg  [63:0] sh_wr_dq;
    reg  [7:0]  sh_wr_dm_n;
    reg  [2:0]  nxt_rem_en;
    reg  [47:0] nxt_rem_dq;
    reg  [5:0]  nxt_rem_dm_n;

    always @(*) begin
        case (eff_tx_phase)
            2'd1: begin
                sh_wr_en     = {mux_wr_en[2:0], rem_wr_en[0]};
                sh_wr_dq     = {mux_wr_dq[47:0], rem_wr_dq[15:0]};
                sh_wr_dm_n   = {mux_wr_dm_n[5:0], rem_wr_dm_n[1:0]};
                nxt_rem_en   = {2'b00, mux_wr_en[3]};
                nxt_rem_dq   = {32'd0, mux_wr_dq[63:48]};
                nxt_rem_dm_n = {4'hF, mux_wr_dm_n[7:6]};
            end
            2'd2: begin
                sh_wr_en     = {mux_wr_en[1:0], rem_wr_en[1:0]};
                sh_wr_dq     = {mux_wr_dq[31:0], rem_wr_dq[31:0]};
                sh_wr_dm_n   = {mux_wr_dm_n[3:0], rem_wr_dm_n[3:0]};
                nxt_rem_en   = {1'b0, mux_wr_en[3:2]};
                nxt_rem_dq   = {16'd0, mux_wr_dq[63:32]};
                nxt_rem_dm_n = {2'h3, mux_wr_dm_n[7:4]};
            end
            2'd3: begin
                sh_wr_en     = {mux_wr_en[0], rem_wr_en[2:0]};
                sh_wr_dq     = {mux_wr_dq[15:0], rem_wr_dq[47:0]};
                sh_wr_dm_n   = {mux_wr_dm_n[1:0], rem_wr_dm_n[5:0]};
                nxt_rem_en   = mux_wr_en[3:1];
                nxt_rem_dq   = mux_wr_dq[63:16];
                nxt_rem_dm_n = mux_wr_dm_n[7:2];
            end
            default: begin
                sh_wr_en     = mux_wr_en;
                sh_wr_dq     = mux_wr_dq;
                sh_wr_dm_n   = mux_wr_dm_n;
                nxt_rem_en   = 3'b000;
                nxt_rem_dq   = 48'd0;
                nxt_rem_dm_n = 6'h3F;
            end
        endcase
    end

    // Internal BIST loopback pipeline register
    reg        bist_lb_valid_d1;
    reg [63:0] bist_lb_data_d1;
    reg        io_bist_io_lb_d1;

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            io_tx_wr_en         <= 4'b0000;
            io_tx_dq_beats      <= 64'd0;
            io_tx_dm_n_beats    <= 8'hFF;
            io_tx_dqs_preamble  <= 1'b0;
            io_tx_dqs_postamble <= 1'b0;
            io_tx_wlvl_mode     <= 1'b0;
            io_tx_wlvl_pulse    <= 1'b0;
            io_bist_io_lb       <= 1'b0;
            prev_wr_active      <= 1'b0;
            rem_wr_en           <= 3'b000;
            rem_wr_dq           <= 48'd0;
            rem_wr_dm_n         <= 6'h3F;

            io_rx_gate_en       <= 4'b0000;
            io_wlvl_dly         <= 8'd0;
            io_gate_dly         <= 8'd0;
            io_rd_eye_dly       <= 8'd0;
            io_wr_eye_dly       <= 8'd0;

            bist_lb_valid_d1    <= 1'b0;
            bist_lb_data_d1     <= 64'd0;
            io_bist_io_lb_d1    <= 1'b0;
        end else begin
            rem_wr_en   <= (bist_active && bist_loopback) ? 3'b000 : nxt_rem_en;
            rem_wr_dq   <= nxt_rem_dq;
            rem_wr_dm_n <= nxt_rem_dm_n;

            // In internal digital BIST loopback, do not toggle external pads
            if (bist_active && bist_loopback) begin
                io_tx_wr_en         <= 4'b0000;
                io_tx_dqs_preamble  <= 1'b0;
                io_tx_dqs_postamble <= 1'b0;
                io_bist_io_lb       <= 1'b0;
            end else begin
                io_tx_wr_en         <= sh_wr_en;
                io_tx_dq_beats      <= sh_wr_dq;
                io_tx_dm_n_beats    <= sh_wr_dm_n;
                io_tx_dqs_preamble  <= (|sh_wr_en) & (~prev_wr_active);
                io_tx_dqs_postamble <= (~(|sh_wr_en)) & prev_wr_active;
                io_bist_io_lb       <= bist_active;
            end

            prev_wr_active   <= (|sh_wr_en) & (~(bist_active & bist_loopback));
            io_tx_wlvl_mode  <= train_wlvl_mode;
            io_tx_wlvl_pulse <= train_wlvl_pulse;

            // Read gate enable mux
            if (bist_active && !bist_loopback) begin
                io_rx_gate_en <= bist_tx_valid ? 4'b1111 : 4'b0000;
            end else if (train_active) begin
                io_rx_gate_en <= train_rddata_en;
            end else begin
                io_rx_gate_en <= dfi_rddata_en;
            end

            // Delay line configuration registers
            io_wlvl_dly   <= cfg_wlvl_dly;
            io_gate_dly   <= cfg_gate_dly;
            io_rd_eye_dly <= cfg_rd_eye_dly;
            io_wr_eye_dly <= cfg_wr_eye_dly;

            // Internal digital BIST loopback stage
            bist_lb_valid_d1 <= bist_tx_valid & bist_loopback;
            bist_lb_data_d1  <= bist_tx_data;
            io_bist_io_lb_d1 <= io_bist_io_lb;
        end
    end

    //-------------------------------------------------------------------------
    // RX Path: Synchronous 4-Entry Capture FIFO + Feedback Synchronizers
    //-------------------------------------------------------------------------
    reg [63:0] rx_fifo_data  [0:3];
    reg [3:0]  rx_fifo_valid [0:3];
    reg        rx_fifo_gok   [0:3];
    reg [3:0]  rx_fifo_is_dfi;
    reg [1:0]  rx_wr_ptr;
    reg [1:0]  rx_rd_ptr;
    reg [2:0]  rx_count;

    // 2-FF synchronizer for write-leveling DQ feedback
    reg wlvl_fb_sync0;

    wire rx_src_push = (bist_active && bist_loopback) ? bist_lb_valid_d1 : (|io_rx_valid);
    wire [63:0] rx_src_data  = (bist_active && bist_loopback) ? bist_lb_data_d1 : io_rx_dq_beats;
    wire [3:0]  rx_src_valid = (bist_active && bist_loopback) ? (bist_lb_valid_d1 ? 4'b1111 : 4'b0000) : io_rx_valid;
    wire        rx_src_gok   = (bist_active && bist_loopback) ? 1'b1 : io_rx_gate_ok;

    wire rx_fifo_empty = (rx_count == 3'd0);
    wire do_push = rx_src_push;
    wire do_pop  = (~rx_fifo_empty);

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            rx_wr_ptr             <= 2'd0;
            rx_rd_ptr             <= 2'd0;
            rx_count              <= 3'd0;
            dfi_lane_rddata       <= 64'd0;
            dfi_lane_rddata_valid <= 4'b0000;
            lane_rx_gate_ok       <= 1'b0;
            wlvl_fb_sync0         <= 1'b0;
            lane_wlvl_dq_fb       <= 1'b0;

            rx_fifo_data[0]       <= 64'd0;
            rx_fifo_data[1]       <= 64'd0;
            rx_fifo_data[2]       <= 64'd0;
            rx_fifo_data[3]       <= 64'd0;
            rx_fifo_valid[0]      <= 4'd0;
            rx_fifo_valid[1]      <= 4'd0;
            rx_fifo_valid[2]      <= 4'd0;
            rx_fifo_valid[3]      <= 4'd0;
            rx_fifo_gok[0]        <= 1'b0;
            rx_fifo_gok[1]        <= 1'b0;
            rx_fifo_gok[2]        <= 1'b0;
            rx_fifo_gok[3]        <= 1'b0;
            rx_fifo_is_dfi        <= 4'b0000;
        end else begin
            // 2-FF sync for write leveling DQ feedback
            wlvl_fb_sync0   <= io_wlvl_dq_fb;
            lane_wlvl_dq_fb <= wlvl_fb_sync0;

            // Push incoming RX burst
            if (do_push) begin
                rx_fifo_data[rx_wr_ptr]   <= rx_src_data;
                rx_fifo_valid[rx_wr_ptr]  <= rx_src_valid;
                rx_fifo_gok[rx_wr_ptr]    <= rx_src_gok;
                rx_fifo_is_dfi[rx_wr_ptr] <= !(train_active || bist_active || io_bist_io_lb_d1);
                rx_wr_ptr                 <= rx_wr_ptr + 2'd1;
            end

            // Pop to DFI / training / BIST consumers
            if (do_pop) begin
                dfi_lane_rddata       <= rx_fifo_data[rx_rd_ptr];
                dfi_lane_rddata_valid <= rx_fifo_is_dfi[rx_rd_ptr] ? rx_fifo_valid[rx_rd_ptr] : 4'b0000;
                lane_rx_gate_ok       <= rx_fifo_gok[rx_rd_ptr];
                rx_rd_ptr             <= rx_rd_ptr + 2'd1;
            end else begin
                dfi_lane_rddata_valid <= 4'b0000;
                lane_rx_gate_ok       <= 1'b0;
            end

            case ({do_push, do_pop})
                2'b10:   rx_count <= rx_count + 3'd1;
                2'b01:   rx_count <= rx_count - 3'd1;
                default: rx_count <= rx_count;
            endcase
        end
    end

    // Registered output for training/BIST (always reflects popped word when active)
    reg [3:0] rx_pop_valid_r;
    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            rx_pop_valid_r <= 4'b0000;
        end else if (do_pop) begin
            rx_pop_valid_r <= rx_fifo_valid[rx_rd_ptr];
        end else begin
            rx_pop_valid_r <= 4'b0000;
        end
    end

    assign lane_rx_data  = dfi_lane_rddata;
    assign lane_rx_valid = rx_pop_valid_r;

endmodule
