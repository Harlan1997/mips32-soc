// =============================================================================
// File Name: mips_soc.v
// Design:    Product-facing MIPS32 SoC integration
// =============================================================================

module mips_soc #(
    parameter ENABLE_DUAL_CORE = 1'b0,
    parameter ENABLE_UART_PINS = 1'b0,
    parameter integer SPI_READ_TIMEOUT_CYCLES = 512,
    parameter ENABLE_QSPI_QUAD = 1'b0,
    parameter ENABLE_DDR4_STATUS = 1'b0,
    parameter ENABLE_DDR4_STATUS_FATAL = 1'b0,
    // Verification-only APB error source. Keep disabled for product builds;
    // directed CacheErr recovery tests opt in explicitly at the top level.
    parameter ENABLE_APB_FAULT_INJECTOR = 1'b0,
    parameter ENABLE_VEIC = 1'b0,
    parameter ENABLE_HARDWARE_WALKER = 1'b0,
    parameter [31:0] HARDWARE_WALKER_PTBR = 32'd0,
`ifdef SOC_GATEWAY_PERIPHS_ENABLE
    parameter ENABLE_GATEWAY_PERIPHS = 1'b1
`else
    parameter ENABLE_GATEWAY_PERIPHS = 1'b0
`endif
) (
    input  wire clk,
    input  wire rst_n,

    inout  wire [31:0] gpio_pins,

    input  wire        uart_rx,
    output wire        uart_tx,
    input  wire        uart_cts_n,
    output wire        uart_rts_n,
    input  wire        uart_dsr_n,
    output wire        uart_dtr_n,
    input  wire        uart_dcd_n,
    input  wire        uart_ri_n,

    output wire        spi_sclk,
    output wire        spi_cs_n,
    output wire        spi_mosi,
    input  wire        spi_miso,
    inout  wire [3:0]  qspi_io,

    input  wire        tck,
    input  wire        tms,
    input  wire        tdi,
    output wire        tdo
);

    wire        ext_awready;
    wire        ext_wready;
    wire [3:0]  ext_bid;
    wire [1:0]  ext_bresp;
    wire        ext_bvalid;
    wire        ext_arready;
    wire [3:0]  ext_rid;
    wire [31:0] ext_rdata;
    wire [1:0]  ext_rresp;
    wire        ext_rlast;
    wire        ext_rvalid;

    mips_soc_impl #(
        .ENABLE_EXT_AXI_MASTER     (1'b0),
        .ENABLE_DUAL_CORE          (ENABLE_DUAL_CORE),
        .ENABLE_APB_FAULT_INJECTOR (ENABLE_APB_FAULT_INJECTOR),
        .ENABLE_VEIC              (ENABLE_VEIC),
        .ENABLE_FLASH_IMAGE_MODEL  (1'b0),
        .ENABLE_DDR4_STATUS        (ENABLE_DDR4_STATUS),
        .ENABLE_DDR4_STATUS_FATAL  (ENABLE_DDR4_STATUS_FATAL),
        .ENABLE_HARDWARE_WALKER    (ENABLE_HARDWARE_WALKER),
        .HARDWARE_WALKER_PTBR      (HARDWARE_WALKER_PTBR),
        .ENABLE_UART_PINS          (ENABLE_UART_PINS),
        .SPI_READ_TIMEOUT_CYCLES   (SPI_READ_TIMEOUT_CYCLES),
        .ENABLE_QSPI_QUAD          (ENABLE_QSPI_QUAD),
        .ENABLE_GATEWAY_PERIPHS    (ENABLE_GATEWAY_PERIPHS)
    ) u_impl (
        .clk           (clk),
        .por_n         (rst_n),
        .rst_n         (rst_n),
        .scan_mode     (1'b0),
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .scan_en       (1'b0),
`endif
        .mbist_mode    (1'b0),
        .wdt_reset_out (),
`ifdef SOC_USE_COMMERCIAL_DDR4_IP
        .ddr_ck_t      (),
        .ddr_ck_c      (),
        .ddr_cke       (),
        .ddr_cs_n      (),
        .ddr_act_n     (),
        .ddr_addr      (),
        .ddr_ba        (),
        .ddr_bg        (),
        .ddr_odt       (),
        .ddr_reset_n   (),
        .ddr_par       (),
        .ddr_alert_n   (1'b1),
        .ddr_dq        (),
        .ddr_dqs_t     (),
        .ddr_dqs_c     (),
        .ddr_dm_n      (),
`endif

        .gpio_pins     (gpio_pins),
        .gpio_in       (32'd0),
        .gpio_out      (),
        .gpio_oe       (),

        .uart_rx       (uart_rx),
        .uart_tx       (uart_tx),
        .uart_cts_n    (uart_cts_n),
        .uart_rts_n    (uart_rts_n),
        .uart_dsr_n    (uart_dsr_n),
        .uart_dtr_n    (uart_dtr_n),
        .uart_dcd_n    (uart_dcd_n),
        .uart_ri_n     (uart_ri_n),

        .spi_sclk      (spi_sclk),
        .spi_cs_n      (spi_cs_n),
        .spi_mosi      (spi_mosi),
        .spi_miso      (spi_miso),
        .qspi_io       (qspi_io),
        .qspi_io_in    (4'd0),
        .qspi_io_out   (),
        .qspi_io_oen_p (),

        .tck           (tck),
        .trst_n        (rst_n),
        .tms           (tms),
        .tdi           (tdi),
        .tdo           (tdo),

        .ext_awid     (4'd0),
        .ext_awaddr   (32'd0),
        .ext_awlen    (8'd0),
        .ext_awsize   (3'd0),
        .ext_awburst  (2'd0),
        .ext_awlock   (2'd0),
        .ext_awcache  (4'd0),
        .ext_awprot   (3'd0),
        .ext_awvalid  (1'b0),
        .ext_awready  (ext_awready),
        .ext_wdata    (32'd0),
        .ext_wstrb    (4'd0),
        .ext_wlast    (1'b0),
        .ext_wvalid   (1'b0),
        .ext_wready   (ext_wready),
        .ext_bid      (ext_bid),
        .ext_bresp    (ext_bresp),
        .ext_bvalid   (ext_bvalid),
        .ext_bready   (1'b1),
        .ext_arid     (4'd0),
        .ext_araddr   (32'd0),
        .ext_arlen    (8'd0),
        .ext_arsize   (3'd0),
        .ext_arburst  (2'd0),
        .ext_arlock   (2'd0),
        .ext_arcache  (4'd0),
        .ext_arprot   (3'd0),
        .ext_arvalid  (1'b0),
        .ext_arready  (ext_arready),
        .ext_rid      (ext_rid),
        .ext_rdata    (ext_rdata),
        .ext_rresp    (ext_rresp),
        .ext_rlast    (ext_rlast),
        .ext_rvalid   (ext_rvalid),
        .ext_rready   (1'b1),
        .i2c_scl_i    (1'b1),
        .i2c_scl_o    (),
        .i2c_scl_oen  (),
        .i2c_sda_i    (1'b1),
        .i2c_sda_o    (),
        .i2c_sda_oen  (),
        .eth_mdc      (),
        .eth_mdio_o   (),
        .eth_mdio_oen (),
        .eth_mdio_i   (1'b1),
        .rmii_ref_clk (clk),
        .rmii_txen    (),
        .rmii_txd     (),
        .rmii_crs_dv  (1'b0),
        .rmii_rxd     (2'b00)
    );

`ifndef SYNTHESIS
    // synopsys translate_off
    task preload_sram_hex;
        input [4095:0] hex_path;
        begin
            u_impl.preload_sram_hex(hex_path);
        end
    endtask
    // synopsys translate_on
`endif

endmodule
