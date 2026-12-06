// =============================================================================
// File Name: apb_pmu.v
// Design:    APB3 Power Management Unit (UPF Power Sequencer + Peripheral CG)
// Description:
//   Pure-synthesizable commercial ASIC Power Management Unit driving the
//   IEEE 1801 UPF power domains (`PD_CORE0`, `PD_CORE1`) and per-peripheral
//   dynamic clock-gating enables:
//   - Strict Q-Channel -> ICG -> Isolation -> SRAM Retention -> Power Switch
//     ordering on power-down, with clean Q-Channel `qdeny` abort.
//   - Strict reverse ordering on software or hardware-IRQ wake-up.
//   - Per-peripheral clock-gate enable mask (`periph_cg_en`, reset all-1).
// =============================================================================

module pmu_domain_seq (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sleep_req,
    input  wire       wake_event,

    // ARM Q-Channel Handshake to Domain
    output reg        qreqn,
    input  wire       qacceptn,
    input  wire       qdeny,

    // UPF / Physical Power Control Outputs
    output reg        clk_en,      // 1 = functional clock enabled
    output reg        iso_en,      // 1 = isolation clamp active
    output reg        ret1n,       // 0 = SRAM retention active, 1 = normal
    output reg        pwr_sw_en,   // 1 = MTCMOS header power switch ON
    input  wire       pwr_sw_ack,  // 1 = power rail settled

    output wire [3:0] fsm_state,
    output wire       is_powered_off
);

    localparam [3:0] ST_RUN     = 4'd0;
    localparam [3:0] ST_Q_REQ   = 4'd1;
    localparam [3:0] ST_CLK_OFF = 4'd2;
    localparam [3:0] ST_ISO_EN  = 4'd3;
    localparam [3:0] ST_RET_EN  = 4'd4;
    localparam [3:0] ST_PWR_OFF = 4'd5;
    localparam [3:0] ST_PWR_ON  = 4'd6;
    localparam [3:0] ST_RET_DIS = 4'd7;
    localparam [3:0] ST_ISO_DIS = 4'd8;
    localparam [3:0] ST_CLK_ON  = 4'd9;
    localparam [3:0] ST_Q_EXIT  = 4'd10;

    reg [3:0] state;

    assign fsm_state      = state;
    assign is_powered_off = (state == ST_PWR_OFF);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= ST_RUN;
            qreqn     <= 1'b1;
            clk_en    <= 1'b1;
            iso_en    <= 1'b0;
            ret1n     <= 1'b1;
            pwr_sw_en <= 1'b1;
        end else begin
            case (state)
                ST_RUN: begin
                    qreqn     <= 1'b1;
                    clk_en    <= 1'b1;
                    iso_en    <= 1'b0;
                    ret1n     <= 1'b1;
                    pwr_sw_en <= 1'b1;
                    if (sleep_req && !wake_event) begin
                        qreqn <= 1'b0;
                        state <= ST_Q_REQ;
                    end
                end

                ST_Q_REQ: begin
                    if (qdeny) begin
                        // Domain denied quiescence: abort safely back to RUN
                        qreqn <= 1'b1;
                        state <= ST_Q_EXIT;
                    end else if (!qacceptn) begin
                        clk_en <= 1'b0;
                        state  <= ST_CLK_OFF;
                    end
                end

                ST_CLK_OFF: begin
                    iso_en <= 1'b1;
                    state  <= ST_ISO_EN;
                end

                ST_ISO_EN: begin
                    ret1n <= 1'b0;
                    state <= ST_RET_EN;
                end

                ST_RET_EN: begin
                    pwr_sw_en <= 1'b0;
                    state     <= ST_PWR_OFF;
                end

                ST_PWR_OFF: begin
                    if (!sleep_req || wake_event) begin
                        pwr_sw_en <= 1'b1;
                        state     <= ST_PWR_ON;
                    end
                end

                ST_PWR_ON: begin
                    if (pwr_sw_ack) begin
                        ret1n <= 1'b1;
                        state <= ST_RET_DIS;
                    end
                end

                ST_RET_DIS: begin
                    iso_en <= 1'b0;
                    state  <= ST_ISO_DIS;
                end

                ST_ISO_DIS: begin
                    clk_en <= 1'b1;
                    state  <= ST_CLK_ON;
                end

                ST_CLK_ON: begin
                    qreqn <= 1'b1;
                    state <= ST_Q_EXIT;
                end

                ST_Q_EXIT: begin
                    if (qacceptn && !qdeny) begin
                        state <= ST_RUN;
                    end
                end

                default: state <= ST_RUN;
            endcase
        end
    end

endmodule

module apb_pmu (
    input  wire        pclk,
    input  wire        presetn,
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [7:0]  paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,

    // Hardware Wake-up Events (e.g., VIC IRQ / SMP IPI)
    input  wire        core0_wake_irq,
    input  wire        core1_wake_irq,

    // Core 0 UPF Power Sequencer Interface
    output wire        core0_qreqn,
    input  wire        core0_qacceptn,
    input  wire        core0_qdeny,
    output wire        core0_clk_en,
    output wire        core0_iso_en,
    output wire        core0_ret1n,
    output wire        core0_pwr_sw_en,
    input  wire        core0_pwr_sw_ack,

    // Core 1 UPF Power Sequencer Interface
    output wire        core1_qreqn,
    input  wire        core1_qacceptn,
    input  wire        core1_qdeny,
    output wire        core1_clk_en,
    output wire        core1_iso_en,
    output wire        core1_ret1n,
    output wire        core1_pwr_sw_en,
    input  wire        core1_pwr_sw_ack,

    // Per-Peripheral Dynamic Clock-Gating Enables (reset all-1)
    output reg  [7:0]  periph_cg_en
);

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    reg [1:0] pwr_req_r;
    reg [1:0] wake_en_r;

    wire [3:0] c0_fsm, c1_fsm;
    wire       c0_off, c1_off;

    pmu_domain_seq u_seq_core0 (
        .clk            (pclk),
        .rst_n          (presetn),
        .sleep_req      (pwr_req_r[0]),
        .wake_event     (wake_en_r[0] && core0_wake_irq),
        .qreqn          (core0_qreqn),
        .qacceptn       (core0_qacceptn),
        .qdeny          (core0_qdeny),
        .clk_en         (core0_clk_en),
        .iso_en         (core0_iso_en),
        .ret1n          (core0_ret1n),
        .pwr_sw_en      (core0_pwr_sw_en),
        .pwr_sw_ack     (core0_pwr_sw_ack),
        .fsm_state      (c0_fsm),
        .is_powered_off (c0_off)
    );

    pmu_domain_seq u_seq_core1 (
        .clk            (pclk),
        .rst_n          (presetn),
        .sleep_req      (pwr_req_r[1]),
        .wake_event     (wake_en_r[1] && core1_wake_irq),
        .qreqn          (core1_qreqn),
        .qacceptn       (core1_qacceptn),
        .qdeny          (core1_qdeny),
        .clk_en         (core1_clk_en),
        .iso_en         (core1_iso_en),
        .ret1n          (core1_ret1n),
        .pwr_sw_en      (core1_pwr_sw_en),
        .pwr_sw_ack     (core1_pwr_sw_ack),
        .fsm_state      (c1_fsm),
        .is_powered_off (c1_off)
    );

    wire apb_wr = psel && penable && pwrite;

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            pwr_req_r    <= 2'b00;
            wake_en_r    <= 2'b11;
            periph_cg_en <= 8'hFF;
        end else begin
            // Auto-clear sleep request when hardware wake-up triggers while powered off
            if (c0_off && wake_en_r[0] && core0_wake_irq) pwr_req_r[0] <= 1'b0;
            if (c1_off && wake_en_r[1] && core1_wake_irq) pwr_req_r[1] <= 1'b0;

            if (apb_wr) begin
                case (paddr[7:2])
                    6'h00: pwr_req_r    <= pwdata[1:0];
                    6'h02: periph_cg_en <= pwdata[7:0];
                    6'h03: wake_en_r    <= pwdata[1:0];
                    default: ;
                endcase
            end
        end
    end

    always @(*) begin
        case (paddr[7:2])
            6'h00: prdata = {30'd0, pwr_req_r};
            6'h01: prdata = {22'd0, c1_off, c0_off, c1_fsm, c0_fsm};
            6'h02: prdata = {24'd0, periph_cg_en};
            6'h03: prdata = {30'd0, wake_en_r};
            default: prdata = 32'd0;
        endcase
    end

endmodule
