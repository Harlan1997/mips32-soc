// =============================================================================
// File Name: sram_sp_wrapper.v
// Design:    Synthesizable / Foundry-Replaceable Single-Port SRAM Wrapper
// Description:
//   Isolates large cache data arrays from control FSMs so static lint/CDC
//   tools can black-box only the SRAM macro while checking 100% of the
//   surrounding cache controller logic, and backend flows can swap in a
//   Foundry Memory Compiler macro.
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
    reg [WIDTH-1:0] mem [0:DEPTH-1];
    integer i;

    assign c_rdata = mem[c_raddr];

    always @(posedge clk) begin
        if (re) begin
            rdata <= mem[raddr];
        end
    end

    generate
        if (RESET_ZERO != 0) begin : g_rst_zero
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    for (i = 0; i < DEPTH; i = i + 1) begin
                        mem[i] <= {WIDTH{1'b0}};
                    end
                end else if (we) begin
                    mem[waddr] <= wdata;
                end
            end
        end else begin : g_no_rst
            always @(posedge clk) begin
                if (we) begin
                    mem[waddr] <= wdata;
                end
            end
        end
    endgenerate
endmodule
