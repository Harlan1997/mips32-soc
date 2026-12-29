// =============================================================================
// File Name: sram_sp_be_wrapper.v
// Design:    Foundry-Replaceable Banked 1RW Synchronous Byte-Enable SRAM Wrapper
// Description:
//   True single-port (1RW) synchronous byte-enable SRAM subsystem wrapper.
//   For the 128 KB SoC configuration (32768 x 32b), physically banks the memory
//   into 4 x 8192 x 32b (32 KB) Foundry 1RW SRAM macros (`sram_1rw_be_macro`)
//   selected by `addr[14:13]` so each macro stays within standard foundry
//   compiler cut limits and only 1 bank is activated per access cycle.
//   Exposes MBIST (`mbist_*`), Extra Margin Adjustment (`ema`, `emaw`), and
//   Retention (`ret1n`) collar pins.
// =============================================================================

module sram_1rw_be_macro #(
    parameter integer DEPTH  = 8192,
    parameter integer ADDR_W = 13,
    parameter integer DATA_W = 32,
    parameter integer STRB_W = DATA_W / 8
) (
    input  wire              clk,
    input  wire              cen,
    input  wire              wen,
    input  wire [STRB_W-1:0] bwen,
    input  wire [ADDR_W-1:0] addr,
    input  wire [DATA_W-1:0] wdata,
    output reg  [DATA_W-1:0] rdata,

    input  wire              mbist_en,
    input  wire              mbist_cen,
    input  wire              mbist_wen,
    input  wire [STRB_W-1:0] mbist_bwen,
    input  wire [ADDR_W-1:0] mbist_addr,
    input  wire [DATA_W-1:0] mbist_wdata,
    output wire [DATA_W-1:0] mbist_rdata,
    input  wire [2:0]        ema,
    input  wire [1:0]        emaw,
    input  wire              ret1n
);
    reg [DATA_W-1:0] mem [0:DEPTH-1];
    integer b;

    wire              eff_cen   = mbist_en ? mbist_cen   : cen;
    wire              eff_wen   = mbist_en ? mbist_wen   : wen;
    wire [STRB_W-1:0] eff_bwen  = mbist_en ? mbist_bwen  : bwen;
    wire [ADDR_W-1:0] eff_addr  = mbist_en ? mbist_addr  : addr;
    wire [DATA_W-1:0] eff_wdata = mbist_en ? mbist_wdata : wdata;
    wire              _unused_assist = ^{ema, emaw};

    assign mbist_rdata = rdata;

    always @(posedge clk) begin
        if (ret1n && !eff_cen) begin
            if (!eff_wen) begin
                for (b = 0; b < STRB_W; b = b + 1) begin
                    if (!eff_bwen[b]) begin
                        mem[eff_addr][b*8 +: 8] <= eff_wdata[b*8 +: 8];
                    end
                end
            end else begin
                rdata <= mem[eff_addr];
            end
        end
    end
endmodule

module sram_sp_be_wrapper #(
    parameter integer DEPTH         = 32768,
    parameter integer ADDR_W        = 15,
    parameter integer DATA_W        = 32,
    parameter integer STRB_W        = DATA_W / 8,
    parameter         ALLOW_FW_LOAD = 1'b0
) (
    input  wire              clk,
    input  wire              cen,
    input  wire              wen,
    input  wire [STRB_W-1:0] wstrb,
    input  wire [ADDR_W-1:0] addr,
    input  wire [DATA_W-1:0] wdata,
    output wire [DATA_W-1:0] rdata,

    // DFT / MBIST & Foundry Memory Compiler Assist / Retention Pins
    input  wire              mbist_en,
    input  wire              mbist_cen,
    input  wire              mbist_wen,
    input  wire [STRB_W-1:0] mbist_wstrb,
    input  wire [ADDR_W-1:0] mbist_addr,
    input  wire [DATA_W-1:0] mbist_wdata,
    output wire [DATA_W-1:0] mbist_rdata,
    input  wire [2:0]        ema,
    input  wire [1:0]        emaw,
    input  wire              ret1n
);

    wire              eff_cen   = mbist_en ? mbist_cen   : cen;
    wire              eff_wen   = mbist_en ? mbist_wen   : wen;
    wire [STRB_W-1:0] eff_wstrb = mbist_en ? mbist_wstrb : wstrb;
    wire [ADDR_W-1:0] eff_addr  = mbist_en ? mbist_addr  : addr;
    wire [DATA_W-1:0] eff_wdata = mbist_en ? mbist_wdata : wdata;

    generate
        if ((DEPTH == 32768) && (ADDR_W == 15)) begin : g_banked_4x8k
            wire [1:0]        bank_sel = eff_addr[14:13];
            wire [12:0]       row_addr = eff_addr[12:0];
            reg  [1:0]        bank_sel_q;
            wire [DATA_W-1:0] bank_rdata [0:3];
            genvar gb;

            for (gb = 0; gb < 4; gb = gb + 1) begin : g_bank
                wire bank_cen = eff_cen || (bank_sel != gb[1:0]);
                sram_1rw_be_macro #(
                    .DEPTH  (8192),
                    .ADDR_W (13),
                    .DATA_W (DATA_W),
                    .STRB_W (STRB_W)
                ) u_macro (
                    .clk         (clk),
                    .cen         (bank_cen),
                    .wen         (eff_wen),
                    .bwen        (~eff_wstrb),
                    .addr        (row_addr),
                    .wdata       (eff_wdata),
                    .rdata       (bank_rdata[gb]),
                    .mbist_en    (1'b0),
                    .mbist_cen   (1'b1),
                    .mbist_wen   (1'b1),
                    .mbist_bwen  ({STRB_W{1'b1}}),
                    .mbist_addr  (13'd0),
                    .mbist_wdata ({DATA_W{1'b0}}),
                    .mbist_rdata (),
                    .ema         (ema),
                    .emaw        (emaw),
                    .ret1n       (ret1n)
                );
            end

            always @(posedge clk) begin
                if (ret1n && !eff_cen && eff_wen) begin
                    bank_sel_q <= bank_sel;
                end
            end

            assign rdata = bank_rdata[bank_sel_q];
        end else begin : g_single
            sram_1rw_be_macro #(
                .DEPTH  (DEPTH),
                .ADDR_W (ADDR_W),
                .DATA_W (DATA_W),
                .STRB_W (STRB_W)
            ) u_macro (
                .clk         (clk),
                .cen         (eff_cen),
                .wen         (eff_wen),
                .bwen        (~eff_wstrb),
                .addr        (eff_addr),
                .wdata       (eff_wdata),
                .rdata       (rdata),
                .mbist_en    (1'b0),
                .mbist_cen   (1'b1),
                .mbist_wen   (1'b1),
                .mbist_bwen  ({STRB_W{1'b1}}),
                .mbist_addr  ({ADDR_W{1'b0}}),
                .mbist_wdata ({DATA_W{1'b0}}),
                .mbist_rdata (),
                .ema         (ema),
                .emaw        (emaw),
                .ret1n       (ret1n)
            );
        end
    endgenerate

    assign mbist_rdata = rdata;

`ifndef SYNTHESIS
    // VCS coverage off
    // Simulation-only unified probe mirror & hex preload helper for testbenches
    reg [DATA_W-1:0] ram [0:DEPTH-1];
    integer sim_b;

    generate
        if ((DEPTH == 32768) && (ADDR_W == 15)) begin : g_sim_sync
            task sync_ram_to_macros;
                integer idx;
                begin
                    for (idx = 0; idx < 8192; idx = idx + 1) begin
                        g_banked_4x8k.g_bank[0].u_macro.mem[idx] = ram[idx];
                        g_banked_4x8k.g_bank[1].u_macro.mem[idx] = ram[8192 + idx];
                        g_banked_4x8k.g_bank[2].u_macro.mem[idx] = ram[16384 + idx];
                        g_banked_4x8k.g_bank[3].u_macro.mem[idx] = ram[24576 + idx];
                    end
                end
            endtask
        end else begin : g_sim_sync
            task sync_ram_to_macros;
                integer idx;
                begin
                    for (idx = 0; idx < DEPTH; idx = idx + 1) begin
                        g_single.u_macro.mem[idx] = ram[idx];
                    end
                end
            endtask
        end
    endgenerate

    generate
        if (DATA_W == 64) begin : g_hex_loader
            reg [31:0] tmp32 [0:(DEPTH*2)-1];
            task load_hex_internal;
                input [4095:0] hex_path;
                integer idx;
                begin
                    for (idx = 0; idx < (DEPTH*2); idx = idx + 1) begin
                        tmp32[idx] = 32'd0;
                    end
                    $readmemh(hex_path, tmp32);
                    for (idx = 0; idx < DEPTH; idx = idx + 1) begin
                        ram[idx] = {tmp32[2*idx + 1], tmp32[2*idx]};
                    end
                    g_sim_sync.sync_ram_to_macros();
                end
            endtask
        end else begin : g_hex_loader
            task load_hex_internal;
                input [4095:0] hex_path;
                integer idx;
                begin
                    for (idx = 0; idx < DEPTH; idx = idx + 1) begin
                        ram[idx] = {DATA_W{1'b0}};
                    end
                    $readmemh(hex_path, ram);
                    g_sim_sync.sync_ram_to_macros();
                end
            endtask
        end
    endgenerate

    task load_hex;
        input [4095:0] hex_path;
        begin
            g_hex_loader.load_hex_internal(hex_path);
        end
    endtask

    reg [4095:0] fw_hex_file;
    integer init_idx;
    initial begin
        for (init_idx = 0; init_idx < DEPTH; init_idx = init_idx + 1) begin
            ram[init_idx] = {DATA_W{1'b0}};
        end
        if (ALLOW_FW_LOAD) begin
            fw_hex_file = "";
            if ($value$plusargs("FW_HEX=%s", fw_hex_file)) begin
                $display("sram_sp_be_wrapper: loading firmware from %0s", fw_hex_file);
                g_hex_loader.load_hex_internal(fw_hex_file);
            end else begin
                g_sim_sync.sync_ram_to_macros();
            end
        end else begin
            g_sim_sync.sync_ram_to_macros();
        end
    end

    always @(posedge clk) begin
        if (ret1n && !eff_cen && !eff_wen) begin
            for (sim_b = 0; sim_b < STRB_W; sim_b = sim_b + 1) begin
                if (eff_wstrb[sim_b]) begin
                    ram[eff_addr][sim_b*8 +: 8] <= eff_wdata[sim_b*8 +: 8];
                end
            end
        end
    end
    // VCS coverage on
`endif

endmodule
