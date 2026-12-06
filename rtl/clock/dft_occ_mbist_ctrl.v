// =============================================================================
// File Name: dft_occ_mbist_ctrl.v
// Design:    ASIC DFT On-Chip Clock Controller (OCC) & March C- MBIST Engine
// Description:
//   Pure-synthesizable commercial ASIC DFT / yield-test infrastructure:
//   1. dft_occ_ctrl:
//      Glitch-free On-Chip Clock Controller for at-speed scan testing.
//      - Functional mode (scan_mode=0): passes func_clk via ICG.
//      - Scan-Shift mode (scan_mode=1, scan_en=1): passes scan_clk via ICG.
//      - At-Speed Capture mode (scan_mode=1, scan_en=0): emits exactly
//        `capture_pulses` (default 2: Launch + Capture) pulses of func_clk.
//   2. mbist_march_ctrl:
//      Parameterized March C- SRAM BIST engine directly compatible with
//      `sram_sp_wrapper` and `sram_sp_be_wrapper` MBIST collar ports.
//      Executes W(0x00) -> R(0x00)/W(0x55) -> R(0x55)/W(0xAA) -> R(0xAA),
//      reporting `mbist_done`, `mbist_fail`, and `fail_addr`.
// =============================================================================

module dft_occ_ctrl (
    input  wire       func_clk,
    input  wire       scan_clk,
    input  wire       rst_n,
    input  wire       scan_mode,
    input  wire       scan_en,
    input  wire [1:0] capture_pulses, // Number of at-speed pulses (e.g. 2'd2)
    output wire       clk_out
);

    reg [1:0] pulse_cnt;
    reg       scan_en_f1, scan_en_f2;

    always @(posedge func_clk or negedge rst_n) begin
        if (!rst_n) begin
            scan_en_f1 <= 1'b1;
            scan_en_f2 <= 1'b1;
            pulse_cnt  <= 2'd0;
        end else begin
            scan_en_f1 <= scan_en;
            scan_en_f2 <= scan_en_f1;
            if (!scan_mode || scan_en_f2) begin
                pulse_cnt <= capture_pulses;
            end else if (pulse_cnt != 2'd0) begin
                pulse_cnt <= pulse_cnt - 2'd1;
            end
        end
    end

    wire func_en = !scan_mode || (!scan_en_f2 && (pulse_cnt != 2'd0));
    wire scan_en_gate = scan_mode && scan_en;

    wire func_clk_g;
    wire scan_clk_g;

    clkgate_icg u_icg_func (
        .clk_in  (func_clk),
        .enable  (func_en),
        .test_en (1'b0),
        .clk_out (func_clk_g)
    );

    clkgate_icg u_icg_scan (
        .clk_in  (scan_clk),
        .enable  (scan_en_gate),
        .test_en (1'b0),
        .clk_out (scan_clk_g)
    );

    assign clk_out = func_clk_g | scan_clk_g;

endmodule

module mbist_march_ctrl #(
    parameter integer DEPTH  = 256,
    parameter integer ADDR_W = 8,
    parameter integer DATA_W = 32,
    parameter integer STRB_W = DATA_W / 8
) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              mbist_start,
    output reg               mbist_done,
    output reg               mbist_fail,
    output reg  [ADDR_W-1:0] fail_addr,

    // Direct MBIST collar interface to sram_sp_wrapper / sram_sp_be_wrapper
    output wire              mbist_en,
    output reg               mbist_cen,
    output reg               mbist_wen,
    output wire [STRB_W-1:0] mbist_wstrb,
    output reg  [ADDR_W-1:0] mbist_addr,
    output reg  [DATA_W-1:0] mbist_wdata,
    input  wire [DATA_W-1:0] mbist_rdata
);

    localparam [3:0] ST_IDLE   = 4'd0;
    localparam [3:0] ST_W0     = 4'd1;
    localparam [3:0] ST_R0_REQ = 4'd2;
    localparam [3:0] ST_R0_CHK = 4'd3;
    localparam [3:0] ST_W1     = 4'd4;
    localparam [3:0] ST_R1_REQ = 4'd5;
    localparam [3:0] ST_R1_CHK = 4'd6;
    localparam [3:0] ST_W2     = 4'd7;
    localparam [3:0] ST_R2_REQ = 4'd8;
    localparam [3:0] ST_R2_CHK = 4'd9;
    localparam [3:0] ST_DONE   = 4'd10;

    localparam [DATA_W-1:0] PAT_ZERO = {DATA_W{1'b0}};
    localparam [DATA_W-1:0] PAT_55   = {STRB_W{8'h55}};
    localparam [DATA_W-1:0] PAT_AA   = {STRB_W{8'hAA}};
    localparam [ADDR_W-1:0] LAST_ADDR = DEPTH - 1;

    reg [3:0] state;

    assign mbist_en    = (state != ST_IDLE) && (state != ST_DONE);
    assign mbist_wstrb = {STRB_W{1'b1}};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= ST_IDLE;
            mbist_done  <= 1'b0;
            mbist_fail  <= 1'b0;
            fail_addr   <= {ADDR_W{1'b0}};
            mbist_cen   <= 1'b1;
            mbist_wen   <= 1'b1;
            mbist_addr  <= {ADDR_W{1'b0}};
            mbist_wdata <= PAT_ZERO;
        end else begin
            case (state)
                ST_IDLE: begin
                    mbist_cen <= 1'b1;
                    mbist_wen <= 1'b1;
                    if (mbist_start) begin
                        mbist_done  <= 1'b0;
                        mbist_fail  <= 1'b0;
                        fail_addr   <= {ADDR_W{1'b0}};
                        mbist_addr  <= {ADDR_W{1'b0}};
                        mbist_wdata <= PAT_ZERO;
                        mbist_cen   <= 1'b0;
                        mbist_wen   <= 1'b0;
                        state       <= ST_W0;
                    end
                end

                // Pass 0: Write 0x00..00 ascending
                ST_W0: begin
                    if (mbist_addr == LAST_ADDR) begin
                        mbist_addr <= {ADDR_W{1'b0}};
                        mbist_cen  <= 1'b0;
                        mbist_wen  <= 1'b1; // Read
                        state      <= ST_R0_REQ;
                    end else begin
                        mbist_addr <= mbist_addr + {{(ADDR_W-1){1'b0}}, 1'b1};
                    end
                end

                // Pass 1: Read 0x00..00, check, then Write 0x55..55 ascending
                ST_R0_REQ: begin
                    mbist_cen <= 1'b1;
                    state     <= ST_R0_CHK;
                end

                ST_R0_CHK: begin
                    if ((mbist_rdata != PAT_ZERO) && !mbist_fail) begin
                        mbist_fail <= 1'b1;
                        fail_addr  <= mbist_addr;
                    end
                    mbist_wdata <= PAT_55;
                    mbist_cen   <= 1'b0;
                    mbist_wen   <= 1'b0;
                    state       <= ST_W1;
                end

                ST_W1: begin
                    if (mbist_addr == LAST_ADDR) begin
                        mbist_addr <= LAST_ADDR;
                        mbist_cen  <= 1'b0;
                        mbist_wen  <= 1'b1;
                        state      <= ST_R1_REQ;
                    end else begin
                        mbist_addr <= mbist_addr + {{(ADDR_W-1){1'b0}}, 1'b1};
                        mbist_cen  <= 1'b0;
                        mbist_wen  <= 1'b1;
                        state      <= ST_R0_REQ;
                    end
                end

                // Pass 2: Read 0x55..55, check, then Write 0xAA..AA descending
                ST_R1_REQ: begin
                    mbist_cen <= 1'b1;
                    state     <= ST_R1_CHK;
                end

                ST_R1_CHK: begin
                    if ((mbist_rdata != PAT_55) && !mbist_fail) begin
                        mbist_fail <= 1'b1;
                        fail_addr  <= mbist_addr;
                    end
                    mbist_wdata <= PAT_AA;
                    mbist_cen   <= 1'b0;
                    mbist_wen   <= 1'b0;
                    state       <= ST_W2;
                end

                ST_W2: begin
                    if (mbist_addr == {ADDR_W{1'b0}}) begin
                        mbist_addr <= {ADDR_W{1'b0}};
                        mbist_cen  <= 1'b0;
                        mbist_wen  <= 1'b1;
                        state      <= ST_R2_REQ;
                    end else begin
                        mbist_addr <= mbist_addr - {{(ADDR_W-1){1'b0}}, 1'b1};
                        mbist_cen  <= 1'b0;
                        mbist_wen  <= 1'b1;
                        state      <= ST_R1_REQ;
                    end
                end

                // Pass 3: Read 0xAA..AA & check ascending
                ST_R2_REQ: begin
                    mbist_cen <= 1'b1;
                    state     <= ST_R2_CHK;
                end

                ST_R2_CHK: begin
                    if ((mbist_rdata != PAT_AA) && !mbist_fail) begin
                        mbist_fail <= 1'b1;
                        fail_addr  <= mbist_addr;
                    end
                    if (mbist_addr == LAST_ADDR) begin
                        mbist_cen  <= 1'b1;
                        mbist_wen  <= 1'b1;
                        mbist_done <= 1'b1;
                        state      <= ST_DONE;
                    end else begin
                        mbist_addr <= mbist_addr + {{(ADDR_W-1){1'b0}}, 1'b1};
                        mbist_cen  <= 1'b0;
                        mbist_wen  <= 1'b1;
                        state      <= ST_R2_REQ;
                    end
                end

                ST_DONE: begin
                    mbist_cen <= 1'b1;
                    mbist_wen <= 1'b1;
                    if (!mbist_start) begin
                        mbist_done <= 1'b0;
                        state      <= ST_IDLE;
                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
