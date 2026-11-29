// =============================================================================
// File Name: qchannel_ctrl.v
// Design:    ARM Q-Channel Style Bus-Drain & Quiescence Handshake Controller
// Description:
//   Pure-synthesizable low-power / soft-reset quiescence controller.
//   Before gating a domain clock or asserting a subsystem soft reset, software
//   or PMU asserts `sleep_req`. This controller drives `qreqn = 0` to the
//   downstream bus/subsystem, waits for `qacceptn == 0` (all in-flight AXI
//   transactions drained) before asserting `clk_gate_ok` / `reset_ok`, or
//   aborts cleanly if `qdeny == 1`. Under `scan_mode`, gating/reset is
//   bypassed for DFT testability.
// =============================================================================

module qchannel_ctrl (
    input  wire clk,
    input  wire rst_n,
    input  wire scan_mode,

    // PMU / Software side
    input  wire sleep_req,      // 1 = request bus drain & quiesce
    output wire clk_gate_ok,    // 1 = bus drained, safe to gate clock or soft-reset
    output wire sleep_denied,   // 1 = device denied sleep request

    // Q-Channel Device Interface
    output reg  qreqn,
    input  wire qacceptn,
    input  wire qdeny
);

    localparam [1:0] Q_RUN      = 2'd0;
    localparam [1:0] Q_REQUEST  = 2'd1;
    localparam [1:0] Q_STOPPED  = 2'd2;
    localparam [1:0] Q_DENIED   = 2'd3;

    reg [1:0] state;

    assign clk_gate_ok  = (state == Q_STOPPED) && !scan_mode;
    assign sleep_denied = (state == Q_DENIED);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= Q_RUN;
            qreqn <= 1'b1;
        end else if (scan_mode) begin
            state <= Q_RUN;
            qreqn <= 1'b1;
        end else begin
            case (state)
                Q_RUN: begin
                    qreqn <= 1'b1;
                    if (sleep_req && qacceptn && !qdeny) begin
                        qreqn <= 1'b0;
                        state <= Q_REQUEST;
                    end
                end

                Q_REQUEST: begin
                    qreqn <= 1'b0;
                    if (!qacceptn) begin
                        state <= Q_STOPPED;
                    end else if (qdeny) begin
                        qreqn <= 1'b1;
                        state <= Q_DENIED;
                    end
                end

                Q_STOPPED: begin
                    qreqn <= 1'b0;
                    if (!sleep_req) begin
                        qreqn <= 1'b1;
                        state <= Q_RUN;
                    end
                end

                Q_DENIED: begin
                    qreqn <= 1'b1;
                    if (!qdeny) begin
                        state <= Q_RUN;
                    end
                end

                default: begin
                    state <= Q_RUN;
                    qreqn <= 1'b1;
                end
            endcase
        end
    end

endmodule
