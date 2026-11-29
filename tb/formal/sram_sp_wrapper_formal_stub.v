// =============================================================================
// File Name: sram_sp_wrapper_formal_stub.v
// Design:    Sound Over-Approximating Formal Abstraction for sram_sp_wrapper
// Description:
//   Replaces the large DEPTH x WIDTH SRAM storage array with an unconstrained
//   (free-input) read model during FPV of cache controllers (icache/dcache).
//   Because the stub can return any value on read (while holding rdata stable
//   when re == 0, matching the synchronous read port contract), any safety
//   property proven with this stub is soundly guaranteed for the concrete SRAM.
// =============================================================================

module sram_sp_wrapper #(
    parameter DEPTH      = 64,
    parameter WIDTH      = 256,
    parameter ADDR_W     = 6,
    parameter RESET_ZERO = 1
) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              re,
    input  wire [ADDR_W-1:0] raddr,
    output reg  [WIDTH-1:0]  rdata,
    input  wire              we,
    input  wire [ADDR_W-1:0] waddr,
    input  wire [WIDTH-1:0]  wdata,
    input  wire [ADDR_W-1:0] c_raddr,
    output wire [WIDTH-1:0]  c_rdata
);
    // Unconstrained free nets in VC Formal (sound over-approximation of SRAM contents)
    wire [WIDTH-1:0] f_sync_rdata;
    wire [WIDTH-1:0] f_comb_rdata;

    assign c_rdata = f_comb_rdata;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rdata <= {WIDTH{1'b0}};
        end else if (re) begin
            rdata <= f_sync_rdata;
        end
    end
endmodule
