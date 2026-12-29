// =============================================================================
// File Name: mips_regfile.v
// Design:    MIPS32 Pure-Integer General-Purpose Register File (31 x 32b DFFs)
// Description:
//   Single-bank MIPS32 architectural register file ($1..$31 stored; $0 hardwired
//   to zero). Dual combinational read ports, single synchronous write port,
//   optional internal write-to-read bypass, and 1024-bit context save/restore.
//   Pure synthesizable Verilog-2001 (zero X-comparisons, zero SRS/FPU bloat).
// =============================================================================

`include "../include/soc_config.vh"

module mips_regfile #(
    parameter         INTERNAL_BYPASS  = 1,
    parameter         ENABLE_CTX_IMAGE = 1,
    parameter integer CTX_W            = (ENABLE_CTX_IMAGE != 0) ? 1024 : 1
) (
    input  wire          clk,
    input  wire          rst_n,

    // Read Ports
    input  wire [4:0]    raddr1,
    output wire [31:0]   rdata1,

    input  wire [4:0]    raddr2,
    output wire [31:0]   rdata2,

    // Write Port
    input  wire [4:0]    waddr,
    input  wire [31:0]   wdata,
    input  wire          we,

    // Packed context image uses register index * 32 as bit offset.
    input  wire             ctx_save_req,
    output wire             ctx_save_done,
    output wire [CTX_W-1:0] ctx_save_data,
    input  wire             ctx_restore_req,
    input  wire [CTX_W-1:0] ctx_restore_data,
    output wire             ctx_restore_done
);

    reg [31:0] regs [1:31];

    assign rdata1 = (raddr1 == 5'd0) ? 32'd0 :
                    (((INTERNAL_BYPASS != 0) && we && (waddr == raddr1)) ? wdata : regs[raddr1]);

    assign rdata2 = (raddr2 == 5'd0) ? 32'd0 :
                    (((INTERNAL_BYPASS != 0) && we && (waddr == raddr2)) ? wdata : regs[raddr2]);

    genvar g;
    generate
        if (ENABLE_CTX_IMAGE != 0) begin : g_ctx_image
            assign ctx_save_data[31:0] = 32'd0;
            for (g = 1; g < 32; g = g + 1) begin : gen_ctx_image
                assign ctx_save_data[g*32 +: 32] = regs[g];
            end
            assign ctx_save_done    = ctx_save_req;
            assign ctx_restore_done = ctx_restore_req;

            integer i;
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    for (i = 1; i < 32; i = i + 1) begin
                        regs[i] <= 32'd0;
                    end
                end else if (ctx_restore_req) begin
                    for (i = 1; i < 32; i = i + 1) begin
                        regs[i] <= ctx_restore_data[i*32 +: 32];
                    end
                end else if (we && (waddr != 5'd0)) begin
                    regs[waddr] <= wdata;
                end
            end
        end else begin : g_no_ctx_image
            wire _unused_ctx = &{1'b0, ctx_save_req, ctx_restore_req, ctx_restore_data};
            assign ctx_save_data    = {CTX_W{1'b0}};
            assign ctx_save_done    = 1'b0;
            assign ctx_restore_done = 1'b0;

            integer i;
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    for (i = 1; i < 32; i = i + 1) begin
                        regs[i] <= 32'd0;
                    end
                end else if (we && (waddr != 5'd0)) begin
                    regs[waddr] <= wdata;
                end
            end
        end
    endgenerate

endmodule
