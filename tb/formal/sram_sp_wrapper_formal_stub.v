// =============================================================================
// File Name: sram_sp_wrapper_formal_stub.v
// Design:    Sound Over-Approximating Formal Abstraction for sram_sp_wrapper
// Description:
//   Replaces the DEPTH x WIDTH 1RW SRAM storage array with an unconstrained
//   (free-input) synchronous read model during FPV of cache controllers.
//   Holds rdata stable whenever no synchronous read occurs.
// =============================================================================

module sram_sp_wrapper #(
    parameter integer DEPTH  = 64,
    parameter integer WIDTH  = 256,
    parameter integer ADDR_W = 6
) (
    input  wire              clk,
    input  wire              cen,
    input  wire              wen,
    input  wire [ADDR_W-1:0] addr,
    input  wire [WIDTH-1:0]  wdata,
    output reg  [WIDTH-1:0]  rdata,

    input  wire              mbist_en,
    input  wire              mbist_cen,
    input  wire              mbist_wen,
    input  wire [ADDR_W-1:0] mbist_addr,
    input  wire [WIDTH-1:0]  mbist_wdata,
    output wire [WIDTH-1:0]  mbist_rdata,
    input  wire [2:0]        ema,
    input  wire [1:0]        emaw,
    input  wire              ret1n
);
    wire [WIDTH-1:0] f_sync_rdata;
    wire             eff_cen = mbist_en ? mbist_cen : cen;
    wire             eff_wen = mbist_en ? mbist_wen : wen;

    assign mbist_rdata = rdata;

    always @(posedge clk) begin
        if (ret1n && !eff_cen && eff_wen) begin
            rdata <= f_sync_rdata;
        end
    end
endmodule
