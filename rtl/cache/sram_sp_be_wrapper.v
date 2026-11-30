// =============================================================================
// File Name: sram_sp_be_wrapper.v
// Design:    Foundry-Replaceable Synchronous SRAM Wrapper with Byte Enables
// Description:
//   Isolates the on-chip Boot SRAM data array (default 128 KB = 32768 x 32b)
//   from the synthesizable AXI4 SRAM controller (axi_sram.v). Contains zero
//   synthesizable `initial` blocks; simulation hex preloading is exposed via
//   `load_hex` inside `ifndef SYNTHESIS. For ASIC tape-out, swap the body
//   below with a foundry Memory Compiler SRAM macro.
// =============================================================================

module sram_sp_be_wrapper #(
    parameter integer DEPTH  = 32768,
    parameter integer ADDR_W = 15,
    parameter integer DATA_W = 32,
    parameter integer STRB_W = DATA_W / 8
) (
    input  wire              clk,
    input  wire              re,
    input  wire [ADDR_W-1:0] raddr,
    output reg  [DATA_W-1:0] rdata,
    input  wire              we,
    input  wire [STRB_W-1:0] wstrb,
    input  wire [ADDR_W-1:0] waddr,
    input  wire [DATA_W-1:0] wdata
);

    reg [DATA_W-1:0] ram [0:DEPTH-1];
    integer b;

`ifndef SYNTHESIS
    // VCS coverage off
    integer init_idx;
    reg [4095:0] fw_hex_file;
    initial begin
        rdata = {DATA_W{1'b0}};
        for (init_idx = 0; init_idx < DEPTH; init_idx = init_idx + 1) begin
            ram[init_idx] = {DATA_W{1'b0}};
        end
        fw_hex_file = "";
        if ($value$plusargs("FW_HEX=%s", fw_hex_file)) begin
            $display("sram_sp_be_wrapper: loading firmware from %0s", fw_hex_file);
            $readmemh(fw_hex_file, ram);
        end
    end

    task load_hex;
        input [4095:0] hex_path;
        integer idx;
        begin
            for (idx = 0; idx < DEPTH; idx = idx + 1) begin
                ram[idx] = {DATA_W{1'b0}};
            end
            $readmemh(hex_path, ram);
        end
    endtask
    // VCS coverage on
`endif

    always @(posedge clk) begin
        if (we) begin
            for (b = 0; b < STRB_W; b = b + 1) begin
                if (wstrb[b]) begin
                    ram[waddr][b*8 +: 8] <= wdata[b*8 +: 8];
                end
            end
        end
        if (re) begin
            if (we && (waddr == raddr)) begin
                for (b = 0; b < STRB_W; b = b + 1) begin
                    rdata[b*8 +: 8] <= wstrb[b] ? wdata[b*8 +: 8] : ram[raddr][b*8 +: 8];
                end
            end else begin
                rdata <= ram[raddr];
            end
        end
    end

endmodule
