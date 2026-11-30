// =============================================================================
// File Name: rom_sp_wrapper.v
// Design:    Foundry-replaceable Single-Port Synchronous Mask-ROM Wrapper
// Description:
//   Isolates the Boot ROM storage array and simulation hex-preload hooks from
//   the synthesizable AXI4 Boot ROM controller (axi_boot_rom.v). For ASIC
//   synthesis/tape-out, replace the behavioral body below with a foundry
//   mask-ROM compiler macro; SpyGlass Lint/CDC/RDC treats this wrapper as a
//   blackbox stop unit while checking axi_boot_rom's AXI4 FSM in full.
// =============================================================================

module rom_sp_wrapper #(
    parameter integer DEPTH_WORDS   = 16384,
    parameter integer ADDR_WIDTH    = 14,
    parameter integer DATA_WIDTH    = 32,
    parameter         ROM_INIT_FILE = ""
) (
    input  wire                  clk,
    input  wire                  en,
    input  wire [ADDR_WIDTH-1:0] addr,
    output reg  [DATA_WIDTH-1:0] rdata
);

`ifndef SYNTHESIS
    reg [DATA_WIDTH-1:0] rom [0:DEPTH_WORDS-1];
    // VCS coverage off
    integer i;
    // Long aggregate build paths are valid simulation inputs; do not truncate
    // the Boot ROM image plusarg at a legacy 128-character buffer limit.
    reg [4095:0] image_hex;

    initial begin
        rdata = {DATA_WIDTH{1'b0}};
        for (i = 0; i < DEPTH_WORDS; i = i + 1) begin
            rom[i] = {DATA_WIDTH{1'b0}};
        end
        image_hex = "";
        if (ROM_INIT_FILE != "") begin
            $readmemh(ROM_INIT_FILE, rom);
        end else if ($value$plusargs("BOOT_ROM_HEX=%s", image_hex)) begin
            $display("axi_boot_rom: loading image from %0s", image_hex);
            $readmemh(image_hex, rom);
        end
    end
    // VCS coverage on

    always @(posedge clk) begin
        if (en) begin
            rdata <= rom[addr];
        end
    end
`else
    always @(posedge clk) begin
        if (en) begin
            rdata <= {DATA_WIDTH{1'b0}};
        end
    end
`endif

endmodule
