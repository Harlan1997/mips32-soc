// =============================================================================
// File Name: ddr4_backing_mem_behavioral.v
// Design:    Simulation-Only Behavioral DDR4 Backing Memory Array
// Description:
//   Separates the large behavioral DRAM/ECC storage arrays from the
//   synthesizable axi_ddr4_controller FSM/ECC/status RTL so static Lint/CDC
//   tools can analyze 100% of axi_ddr4_controller while stopping this
//   behavioral memory model.
// =============================================================================

module ddr4_backing_mem_behavioral #(
    parameter integer MEM_DEPTH_WORDS = 8388608
) (
    input  wire        clk,
    input  wire [31:0] rd_idx_cur,
    output wire [31:0] rd_data_cur,
    output wire [38:0] rd_ecc_cur,
    input  wire [31:0] rd_idx_next,
    output wire [31:0] rd_data_next,
    output wire [38:0] rd_ecc_next,
    input  wire [31:0] wr_idx,
    output wire [38:0] wr_old_ecc,
    input  wire        we,
    input  wire [3:0]  wstrb,
    input  wire [31:0] wdata,
    input  wire        ecc_we,
    input  wire [38:0] wecc
);
    reg [31:0] ram     [0:MEM_DEPTH_WORDS-1];
    reg [38:0] ecc_ram [0:MEM_DEPTH_WORDS-1];
    integer i;

    assign rd_data_cur  = ram[rd_idx_cur];
    assign rd_ecc_cur   = ecc_ram[rd_idx_cur];
    assign rd_data_next = ram[rd_idx_next];
    assign rd_ecc_next  = ecc_ram[rd_idx_next];
    assign wr_old_ecc   = ecc_ram[wr_idx];

    // synopsys translate_off
    reg [4095:0] image_hex;
    task load_hex;
        input [4095:0] hex_path;
        begin
            $readmemh(hex_path, ram);
        end
    endtask
    // synopsys translate_on

    initial begin
        for (i = 0; i < MEM_DEPTH_WORDS; i = i + 1) begin
            ram[i]     = 32'd0;
            ecc_ram[i] = 39'd0;
        end
        // synopsys translate_off
        image_hex = "";
        if ($value$plusargs("DDR_HEX=%s", image_hex)) load_hex(image_hex);
        // synopsys translate_on
    end

    always @(posedge clk) begin
        if (we) begin
            if (ecc_we) ecc_ram[wr_idx] <= wecc;
            if (wstrb[0]) ram[wr_idx][7:0]   <= wdata[7:0];
            if (wstrb[1]) ram[wr_idx][15:8]  <= wdata[15:8];
            if (wstrb[2]) ram[wr_idx][23:16] <= wdata[23:16];
            if (wstrb[3]) ram[wr_idx][31:24] <= wdata[31:24];
        end
    end
endmodule
