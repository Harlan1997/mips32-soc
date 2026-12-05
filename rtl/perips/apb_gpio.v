// =============================================================================
// File Name: apb_gpio.v
// Design:    APB GPIO Peripheral
// Description:
//   32-bit APB GPIO peripheral supporting both split core IO signals
//   (`SPLIT_PAD_IF = 1`, zero internal tristates for ASIC `soc_chip_top`) and
//   direct `inout` compatibility (`SPLIT_PAD_IF = 0`, for legacy `soc_top`).
// =============================================================================

module apb_gpio #(
    parameter APB_ADDR_WIDTH = 12,
    parameter SPLIT_PAD_IF   = 1'b0
) (
    input  wire                      pclk,
    input  wire                      presetn,

    // APB Slave Interface
    input  wire [APB_ADDR_WIDTH-1:0] paddr,
    input  wire                      psel,
    input  wire                      penable,
    input  wire                      pwrite,
    input  wire [31:0]               pwdata,
    output wire                      pready,
    output wire [31:0]               prdata,
    output wire                      pslverr,

    // Legacy Bidirectional GPIO Interface (used when SPLIT_PAD_IF == 0)
    inout  wire [31:0]               gpio_pins,

    // Split Core-to-Pad Interface (used when SPLIT_PAD_IF == 1)
    input  wire [31:0]               gpio_in,
    output wire [31:0]               gpio_out,
    output wire [31:0]               gpio_oe
);

    localparam GPIO_DATA_REG = 12'h000;
    localparam GPIO_DIR_REG  = 12'h004;

    reg [31:0] gpio_data_out;
    reg [31:0] gpio_dir;

    wire apb_write_en = psel & penable & pwrite;

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            gpio_data_out <= 32'd0;
            gpio_dir      <= 32'd0;
        end else if (apb_write_en) begin
            case (paddr)
                GPIO_DATA_REG: gpio_data_out <= pwdata;
                GPIO_DIR_REG:  gpio_dir      <= pwdata;
                default: ;
            endcase
        end
    end

    wire [31:0] gpio_sample_raw;
    genvar i;
    generate
        if (SPLIT_PAD_IF) begin : g_split_pad
            assign gpio_sample_raw = gpio_in;
        end else begin : g_legacy_tristate
            wire _unused_gpio_in = |gpio_in;
            assign gpio_sample_raw = gpio_pins;
            for (i = 0; i < 32; i = i + 1) begin : gpio_tristate
                assign gpio_pins[i] = gpio_dir[i] ? gpio_data_out[i] : 1'bz;
            end
        end
    endgenerate

    assign gpio_out = gpio_data_out;
    assign gpio_oe  = gpio_dir;

    // 2-stage input synchronizer
    reg [31:0] gpio_in_sync1;
    reg [31:0] gpio_in_sync2;

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            gpio_in_sync1 <= 32'd0;
            gpio_in_sync2 <= 32'd0;
        end else begin
            gpio_in_sync1 <= gpio_sample_raw;
            gpio_in_sync2 <= gpio_in_sync1;
        end
    end

    reg [31:0] rdata_reg;
    always @(*) begin
        case (paddr)
            GPIO_DATA_REG: rdata_reg = (gpio_data_out & gpio_dir) | (gpio_in_sync2 & ~gpio_dir);
            GPIO_DIR_REG:  rdata_reg = gpio_dir;
            default:       rdata_reg = 32'd0;
        endcase
    end

    assign prdata  = rdata_reg;
    assign pready  = 1'b1;
    assign pslverr = 1'b0;

endmodule
