// =============================================================================
// File Name: sram_sp_wrapper.v
// Design:    Foundry-Replaceable Synchronous Single-Port (1RW) SRAM Wrapper
// Description:
//   True single-port (1RW) synchronous SRAM macro wrapper for L1 cache data
//   arrays and L2 tag arrays. Exposes standard ASIC Memory Compiler pins:
//     - Single shared address (`addr`), active-low chip enable (`cen`),
//       active-low write enable (`wen`), synchronous read data (`rdata`).
//     - Integrated MBIST collar mux (`mbist_*`), Extra Margin Adjustment
//       (`ema`, `emaw`), and Retention sleep control (`ret1n`).
//   Contains zero asynchronous read ports and zero array-wide reset loops.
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

    // DFT / MBIST & Foundry Memory Compiler Assist / Retention Pins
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
    reg [WIDTH-1:0] mem [0:DEPTH-1];

    wire              eff_cen   = mbist_en ? mbist_cen   : cen;
    wire              eff_wen   = mbist_en ? mbist_wen   : wen;
    wire [ADDR_W-1:0] eff_addr  = mbist_en ? mbist_addr  : addr;
    wire [WIDTH-1:0]  eff_wdata = mbist_en ? mbist_wdata : wdata;
    wire              _unused_assist = ^{ema, emaw};

    assign mbist_rdata = rdata;

    always @(posedge clk) begin
        if (ret1n && !eff_cen) begin
            if (!eff_wen) begin
                mem[eff_addr] <= eff_wdata;
            end else begin
                rdata <= mem[eff_addr];
            end
        end
    end
endmodule
