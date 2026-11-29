// =============================================================================
// File Name: boot_rom_mem_behavioral.v
// Design:    Simulation-Only Behavioral Boot ROM Array
// Description:
//   Separates the behavioral mask-ROM storage array and simulation image
//   preload hooks (ROM_INIT_FILE / +BOOT_ROM_HEX) from the synthesizable
//   axi_boot_rom AXI controller so static Lint/CDC tools analyze 100% of
//   axi_boot_rom and synthesizable RTL remains free of initial blocks.
// =============================================================================

module boot_rom_mem_behavioral #(
    parameter integer ROM_WORDS     = 4096,
    parameter         ROM_INIT_FILE = ""
) (
    input  wire [31:0] word_index,
    input  wire        in_range,
    output wire [31:0] rdata
);
    reg [31:0] rom [0:ROM_WORDS-1];
    integer i;

    // Long aggregate build paths are valid simulation inputs; do not truncate
    // the Boot ROM image plusarg at the legacy 128-character buffer limit.
    // synopsys translate_off
    reg [4095:0] image_hex;
    // synopsys translate_on

    initial begin
        for (i = 0; i < ROM_WORDS; i = i + 1) begin
            rom[i] = 32'd0;
        end
        // synopsys translate_off
        image_hex = "";
        if (ROM_INIT_FILE != "") begin
            $readmemh(ROM_INIT_FILE, rom);
        end else if ($value$plusargs("BOOT_ROM_HEX=%s", image_hex)) begin
            $display("axi_boot_rom: loading image from %0s", image_hex);
            $readmemh(image_hex, rom);
        end
        // synopsys translate_on
    end

    assign rdata = in_range ? rom[word_index] : 32'd0;

endmodule
