// =============================================================================
// File Name: rom_sp_wrapper.v
// Design:    Foundry-replaceable Single-Port Synchronous Mask-ROM Wrapper
// Description:
//   Isolates the Boot ROM storage array and simulation hex-preload hooks from
//   the synthesizable AXI4 Boot ROM controller (axi_boot_rom.v). Exposes
//   standard ASIC Mask-ROM MBIST, EMA, and retention collar pins.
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
    output reg  [DATA_WIDTH-1:0] rdata,

    // DFT / MBIST & Foundry ROM Assist / Retention Pins
    input  wire                  mbist_en,
    input  wire                  mbist_cen,
    input  wire [ADDR_WIDTH-1:0] mbist_addr,
    output wire [DATA_WIDTH-1:0] mbist_rdata,
    input  wire [2:0]            ema,
    input  wire                  ret1n
);

    wire                  eff_en   = mbist_en ? ~mbist_cen : en;
    wire [ADDR_WIDTH-1:0] eff_addr = mbist_en ? mbist_addr : addr;
    wire                  _unused_ema = ^ema;

    assign mbist_rdata = rdata;

`ifndef SYNTHESIS
    reg [DATA_WIDTH-1:0] rom [0:DEPTH_WORDS-1];
    // VCS coverage off
    integer i;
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
        if (ret1n && eff_en) begin
            rdata <= rom[eff_addr];
        end
    end
`else
    always @(posedge clk) begin
        if (ret1n && eff_en) begin
            rdata <= {DATA_WIDTH{eff_addr[0] & 1'b0}};
        end
    end
`endif

endmodule
