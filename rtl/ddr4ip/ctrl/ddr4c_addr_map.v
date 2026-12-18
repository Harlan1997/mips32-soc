`timescale 1ns/1ps
//==============================================================================
// Module  : ddr4c_addr_map
// Project : Commercial ASIC DDR4 IP Controller
// Purpose : Programmable Combinational Byte Address -> DRAM {rank,bg,bank,row,col}
// Standard: Pure Synthesizable Verilog-2001
//==============================================================================
module ddr4c_addr_map #(
    parameter AXI_ADDR_W = 32,
    parameter DQ_WIDTH   = 32,
    parameter NUM_RANKS  = 1,
    parameter BG_WIDTH   = 2,
    parameter BA_WIDTH   = 2,
    parameter ROW_WIDTH  = 16,
    parameter COL_WIDTH  = 10
) (
    /* verilator lint_off UNUSEDSIGNAL */
    input  wire [AXI_ADDR_W-1:0] addr,
    /* verilator lint_on UNUSEDSIGNAL */
    input  wire [1:0]            map_mode,
    output reg                   rank,
    output reg  [BG_WIDTH-1:0]   bg,
    output reg  [BA_WIDTH-1:0]   bank,
    output reg  [ROW_WIDTH-1:0]  row,
    output reg  [COL_WIDTH-1:0]  col,
    output wire                  addr_oob
);

    // Byte offset within a single DDR beat: 2 bits for x32 (4B), 3 bits for x64 (8B)
    localparam BYTE_OFF_W = (DQ_WIDTH == 64) ? 3 : 2;
    localparam RANK_BITS  = (NUM_RANKS > 1)  ? 1 : 0;
    localparam COL_HI_W   = COL_WIDTH - 3;
    localparam USED_BITS  = BYTE_OFF_W + COL_WIDTH + BA_WIDTH + BG_WIDTH + ROW_WIDTH + RANK_BITS;

    // Bit offsets for each mapping mode
    localparam P_COL_LO   = BYTE_OFF_W;
    localparam P_COL_HI   = BYTE_OFF_W + 3;
    localparam P_AFTER_C  = BYTE_OFF_W + COL_WIDTH;

    generate
        if (NUM_RANKS > 1) begin : gen_dual_rank
            always @(*) begin
                col[2:0]           = addr[P_COL_LO +: 3];
                col[COL_WIDTH-1:3] = addr[P_COL_HI +: COL_HI_W];
                case (map_mode)
                    2'd1: begin
                        bank = addr[P_AFTER_C +: BA_WIDTH];
                        bg   = addr[(P_AFTER_C + BA_WIDTH) +: BG_WIDTH];
                        row  = addr[(P_AFTER_C + BA_WIDTH + BG_WIDTH) +: ROW_WIDTH];
                        rank = addr[P_AFTER_C + BA_WIDTH + BG_WIDTH + ROW_WIDTH];
                    end
                    2'd2: begin
                        rank = addr[P_AFTER_C];
                        bg   = addr[(P_AFTER_C + 1) +: BG_WIDTH];
                        bank = addr[(P_AFTER_C + 1 + BG_WIDTH) +: BA_WIDTH];
                        row  = addr[(P_AFTER_C + 1 + BG_WIDTH + BA_WIDTH) +: ROW_WIDTH];
                    end
                    default: begin
                        bank = addr[P_AFTER_C +: BA_WIDTH];
                        bg   = addr[(P_AFTER_C + BA_WIDTH) +: BG_WIDTH];
                        rank = addr[P_AFTER_C + BA_WIDTH + BG_WIDTH];
                        row  = addr[(P_AFTER_C + BA_WIDTH + BG_WIDTH + 1) +: ROW_WIDTH];
                    end
                endcase
            end
        end else begin : gen_single_rank
            always @(*) begin
                col[2:0]           = addr[P_COL_LO +: 3];
                col[COL_WIDTH-1:3] = addr[P_COL_HI +: COL_HI_W];
                rank               = 1'b0;
                case (map_mode)
                    2'd2: begin
                        bg   = addr[P_AFTER_C +: BG_WIDTH];
                        bank = addr[(P_AFTER_C + BG_WIDTH) +: BA_WIDTH];
                        row  = addr[(P_AFTER_C + BG_WIDTH + BA_WIDTH) +: ROW_WIDTH];
                    end
                    default: begin
                        bank = addr[P_AFTER_C +: BA_WIDTH];
                        bg   = addr[(P_AFTER_C + BA_WIDTH) +: BG_WIDTH];
                        row  = addr[(P_AFTER_C + BA_WIDTH + BG_WIDTH) +: ROW_WIDTH];
                    end
                endcase
            end
        end
    endgenerate

    generate
        if (AXI_ADDR_W > USED_BITS) begin : gen_oob
            assign addr_oob = |addr[AXI_ADDR_W-1:USED_BITS];
        end else begin : gen_no_oob
            assign addr_oob = 1'b0;
        end
    endgenerate

endmodule
