// =============================================================================
// File Name: sram_async_rd_wrapper.v
// Design:    Foundry-Replaceable Sync-Write / Async-Read Array Wrapper
// Description:
//   Isolates large register banks and L2 tag/data arrays from controller
//   logic so static Lint/CDC tools check 100% of controller RTL while
//   treating this macro wrapper as the memory boundary.
// =============================================================================

module sram_async_rd_wrapper #(
    parameter DEPTH      = 4,
    parameter WIDTH      = 32,
    parameter ADDR_W     = 2,
    parameter RESET_ZERO = 1,
    parameter INIT_ZERO  = 0,
    parameter BYTE_EN    = 0,
    parameter STRB_W     = 1
) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              we,
    input  wire [ADDR_W-1:0] waddr,
    input  wire [WIDTH-1:0]  wdata,
    input  wire [STRB_W-1:0] wstrb,
    input  wire [ADDR_W-1:0] raddr0,
    output wire [WIDTH-1:0]  rdata0,
    input  wire [ADDR_W-1:0] raddr1,
    output wire [WIDTH-1:0]  rdata1
);
    reg [WIDTH-1:0] mem [0:DEPTH-1];
    integer i;
    integer b;

    assign rdata0 = mem[raddr0];
    assign rdata1 = mem[raddr1];

`ifndef SYNTHESIS
    generate
        if (INIT_ZERO != 0) begin : g_init_zero
            initial begin
                for (i = 0; i < DEPTH; i = i + 1) begin
                    mem[i] = {WIDTH{1'b0}};
                end
            end
        end
    endgenerate
`endif

    generate
        if (RESET_ZERO != 0) begin : g_rst_zero
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    for (i = 0; i < DEPTH; i = i + 1) begin
                        mem[i] <= {WIDTH{1'b0}};
                    end
                end else if (we) begin
                    if (BYTE_EN != 0) begin
                        for (b = 0; b < STRB_W; b = b + 1) begin
                            if (wstrb[b]) begin
                                mem[waddr][b*8 +: 8] <= wdata[b*8 +: 8];
                            end
                        end
                    end else begin
                        mem[waddr] <= wdata;
                    end
                end
            end
        end else begin : g_no_rst
            always @(posedge clk) begin
                if (we) begin
                    if (BYTE_EN != 0) begin
                        for (b = 0; b < STRB_W; b = b + 1) begin
                            if (wstrb[b]) begin
                                mem[waddr][b*8 +: 8] <= wdata[b*8 +: 8];
                            end
                        end
                    end else begin
                        mem[waddr] <= wdata;
                    end
                end
            end
        end
    endgenerate
endmodule
