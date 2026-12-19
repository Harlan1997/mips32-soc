`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_bank_fsm
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : Open-Page Bank State Tracker for All Ranks / Bank Groups / Banks
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_bank_fsm #(
    parameter NUM_RANKS = 1,
    parameter BG_WIDTH  = 2,
    parameter BA_WIDTH  = 2,
    parameter ROW_WIDTH = 16,
    parameter TOT_BANKS = NUM_RANKS * (1 << BG_WIDTH) * (1 << BA_WIDTH)
) (
    input  wire                             clk,
    input  wire                             rst_n,

    // Issued Command Interface
    input  wire [3:0]                       cmd_type,
    input  wire                             cmd_rank,
    input  wire                             cmd_all_ranks,
    input  wire [BG_WIDTH-1:0]              cmd_bg,
    input  wire [BA_WIDTH-1:0]              cmd_bank,
    input  wire [ROW_WIDTH-1:0]             cmd_row,

    // Bank State Outputs
    output reg  [TOT_BANKS-1:0]             bank_open,
    output reg  [TOT_BANKS*ROW_WIDTH-1:0]   open_row,
    output wire                             any_bank_open,
    output reg  [7:0]                       active_banks_cnt
);

    localparam [3:0] CMD_ACT  = 4'd1;
    localparam [3:0] CMD_PRE  = 4'd2;
    localparam [3:0] CMD_PREA = 4'd3;
    localparam [3:0] CMD_RDA  = 4'd5;
    localparam [3:0] CMD_WRA  = 4'd7;

    localparam BANKS_PER_RANK = (1 << BG_WIDTH) * (1 << BA_WIDTH);

    wire [BG_WIDTH+BA_WIDTH-1:0] bank_in_rank = {cmd_bg, cmd_bank};

    integer rk_i;
    integer b_i;

    always @(posedge clk) begin
        if (!rst_n) begin
            bank_open <= {TOT_BANKS{1'b0}};
            open_row  <= {(TOT_BANKS*ROW_WIDTH){1'b0}};
        end else begin
            case (cmd_type)
                CMD_ACT: begin
                    for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
                        if ((NUM_RANKS == 1) || (cmd_rank ? (rk_i == 1) : (rk_i == 0))) begin
                            for (b_i = 0; b_i < BANKS_PER_RANK; b_i = b_i + 1) begin
                                if ({{(32-BG_WIDTH-BA_WIDTH){1'b0}}, bank_in_rank} == (b_i & 32'hFFFF_FFFF)) begin
                                    bank_open[rk_i * BANKS_PER_RANK + b_i] <= 1'b1;
                                    open_row[(rk_i * BANKS_PER_RANK + b_i)*ROW_WIDTH +: ROW_WIDTH] <= cmd_row;
                                end
                            end
                        end
                    end
                end

                CMD_PRE, CMD_RDA, CMD_WRA: begin
                    for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
                        if ((NUM_RANKS == 1) || (cmd_rank ? (rk_i == 1) : (rk_i == 0))) begin
                            for (b_i = 0; b_i < BANKS_PER_RANK; b_i = b_i + 1) begin
                                if ({{(32-BG_WIDTH-BA_WIDTH){1'b0}}, bank_in_rank} == (b_i & 32'hFFFF_FFFF)) begin
                                    bank_open[rk_i * BANKS_PER_RANK + b_i] <= 1'b0;
                                end
                            end
                        end
                    end
                end

                CMD_PREA: begin
                    for (rk_i = 0; rk_i < NUM_RANKS; rk_i = rk_i + 1) begin
                        if ((NUM_RANKS == 1) || cmd_all_ranks || (cmd_rank ? (rk_i == 1) : (rk_i == 0))) begin
                            for (b_i = 0; b_i < BANKS_PER_RANK; b_i = b_i + 1) begin
                                bank_open[rk_i * BANKS_PER_RANK + b_i] <= 1'b0;
                            end
                        end
                    end
                end

                default: begin
                    // No bank state change
                end
            endcase
        end
    end

    assign any_bank_open = |bank_open;

    integer p_i;
    always @(*) begin
        active_banks_cnt = 8'd0;
        for (p_i = 0; p_i < TOT_BANKS; p_i = p_i + 1) begin
            active_banks_cnt = active_banks_cnt + {7'd0, bank_open[p_i]};
        end
    end

endmodule
