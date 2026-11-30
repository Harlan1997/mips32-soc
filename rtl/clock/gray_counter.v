// =============================================================================
// File Name: gray_counter.v
// Design:    N-bit Binary Counter with Gray-code Output
// Author:    Antigravity — Phase E
// Description:
//   Increment on `incr`. Exposes both binary (`bin`) for local logic and
//   gray-encoded value (`gray`) for cross-domain comparison. Gray property:
//   only one bit changes per increment → 2FF sync sees at most 1 metastable
//   bit → correct decode after 1-2 cycles. See spec §4.4.
// =============================================================================

module gray_counter #(
    parameter WIDTH = 4
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire             incr,
    output reg  [WIDTH-1:0] bin,
    output reg  [WIDTH-1:0] gray
);

    wire [WIDTH-1:0] bin_next  = bin + {{(WIDTH-1){1'b0}}, 1'b1};
    wire [WIDTH-1:0] gray_next = bin_next ^ (bin_next >> 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bin  <= {WIDTH{1'b0}};
            gray <= {WIDTH{1'b0}};
        end else if (incr) begin
            bin  <= bin_next;
            gray <= gray_next;
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    reg [WIDTH-1:0] f_prev_gray = {WIDTH{1'b0}};
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid)
            assume (!rst_n);
        if (rst_n) begin
            // Combinational next-Gray invariant: incrementing by 1 flips 1 bit
            assert ($countones(((bin + 1'b1) ^ ((bin + 1'b1) >> 1)) ^ gray) == 1);
            // Sequential Gray invariant: at most 1 bit changes per cycle
            assert ($countones(gray ^ f_prev_gray) <= 1);
        end
    end
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) f_prev_gray <= {WIDTH{1'b0}};
        else        f_prev_gray <= gray;
    end
`endif

endmodule
