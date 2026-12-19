//-----------------------------------------------------------------------------
// Module: ddr4phy_ac_lane
// Description: DDR4 Address/Command/Control 4:1 Lane Interface
//   - Muxes between controller DFI 4.0 (1:4) command phases and training
//     engine commands during PHY training.
//   - Enforces DDR4 pin muxing: when act_n == 1, A16=ras_n, A15=cas_n,
//     A14=we_n; when act_n == 0, A[16:0] carries row address.
//   - Pure synthesizable Verilog-2001, zero delays, synchronous active-low rst.
//-----------------------------------------------------------------------------
`timescale 1ns/1ps

module ddr4phy_ac_lane #(
    parameter NUM_RANKS = 1,
    parameter BG_WIDTH  = 2,
    parameter BA_WIDTH  = 2
)(
    input  wire                   dfi_clk,
    input  wire                   dfi_rst_n,

    // Controller DFI 4.0 (1:4) AC inputs
    input  wire [4*17-1:0]        dfi_address,
    input  wire [4*BA_WIDTH-1:0]  dfi_bank,
    input  wire [4*BG_WIDTH-1:0]  dfi_bg,
    input  wire [3:0]             dfi_act_n,
    input  wire [3:0]             dfi_ras_n,
    input  wire [3:0]             dfi_cas_n,
    input  wire [3:0]             dfi_we_n,
    input  wire [4*NUM_RANKS-1:0] dfi_cs_n,
    input  wire [4*NUM_RANKS-1:0] dfi_cke,
    input  wire [4*NUM_RANKS-1:0] dfi_odt,
    input  wire [3:0]             dfi_reset_n,
    input  wire [3:0]             dfi_parity_in,

    // Training Engine AC Override Interface (active when train_ac_sel == 1, 1-phase)
    input  wire                   train_ac_sel,
    input  wire [16:0]            train_address,
    input  wire [BA_WIDTH-1:0]    train_bank,
    input  wire [BG_WIDTH-1:0]    train_bg,
    input  wire                   train_act_n,
    input  wire                   train_ras_n,
    input  wire                   train_cas_n,
    input  wire                   train_we_n,
    input  wire [NUM_RANKS-1:0]   train_cs_n,
    input  wire [NUM_RANKS-1:0]   train_cke,
    input  wire [NUM_RANKS-1:0]   train_odt,
    input  wire                   train_reset_n,

    // Registered 4-phase AC outputs to IO Macro 4:1 serializer
    output reg  [4*17-1:0]        io_ac_addr,
    output reg  [4*BA_WIDTH-1:0]  io_ac_ba,
    output reg  [4*BG_WIDTH-1:0]  io_ac_bg,
    output reg  [3:0]             io_ac_act_n,
    output reg  [4*NUM_RANKS-1:0] io_ac_cs_n,
    output reg  [4*NUM_RANKS-1:0] io_ac_cke,
    output reg  [4*NUM_RANKS-1:0] io_ac_odt,
    output reg  [3:0]             io_ac_reset_n,
    output reg  [3:0]             io_ac_par
);

    wire [4*17-1:0]        mux_address;
    wire [4*BA_WIDTH-1:0]  mux_bank;
    wire [4*BG_WIDTH-1:0]  mux_bg;
    wire [3:0]             mux_act_n;
    wire [3:0]             mux_ras_n;
    wire [3:0]             mux_cas_n;
    wire [3:0]             mux_we_n;
    wire [4*NUM_RANKS-1:0] mux_cs_n;
    wire [4*NUM_RANKS-1:0] mux_cke;
    wire [4*NUM_RANKS-1:0] mux_odt;
    wire [3:0]             mux_reset_n;
    wire [3:0]             mux_par;

    assign mux_address = train_ac_sel ? {4{train_address}}                     : dfi_address;
    assign mux_bank    = train_ac_sel ? {4{train_bank}}                        : dfi_bank;
    assign mux_bg      = train_ac_sel ? {4{train_bg}}                          : dfi_bg;
    assign mux_act_n   = train_ac_sel ? {4{train_act_n}}                       : dfi_act_n;
    assign mux_ras_n   = train_ac_sel ? {4{train_ras_n}}                       : dfi_ras_n;
    assign mux_cas_n   = train_ac_sel ? {4{train_cas_n}}                       : dfi_cas_n;
    assign mux_we_n    = train_ac_sel ? {4{train_we_n}}                        : dfi_we_n;
    assign mux_cs_n    = train_ac_sel ? {{(3*NUM_RANKS){1'b1}}, train_cs_n}    : dfi_cs_n;
    assign mux_cke     = train_ac_sel ? {4{train_cke}}                         : dfi_cke;
    assign mux_odt     = train_ac_sel ? {4{train_odt}}                         : dfi_odt;
    assign mux_reset_n = train_ac_sel ? {4{train_reset_n}}                     : dfi_reset_n;

    // DDR4 pin multiplexing per phase:
    //   act_n == 0 -> A[16:0] = row address
    //   act_n == 1 -> A[16]=ras_n, A[15]=cas_n, A[14]=we_n, A[13:0]=addr[13:0]
    wire [4*17-1:0] mapped_addr;
    wire [3:0]      train_par_calc;
    genvar p;
    generate
        for (p = 0; p < 4; p = p + 1) begin : gen_phase_map
            assign mapped_addr[p*17 +: 17] = mux_act_n[p] ?
                {mux_ras_n[p], mux_cas_n[p], mux_we_n[p], mux_address[p*17 +: 14]} :
                mux_address[p*17 +: 17];
            assign train_par_calc[p] = ^{mux_act_n[p],
                                         mux_bg[p*BG_WIDTH +: BG_WIDTH],
                                         mux_bank[p*BA_WIDTH +: BA_WIDTH],
                                         mapped_addr[p*17 +: 17]};
        end
    endgenerate

    assign mux_par = train_ac_sel ? train_par_calc : dfi_parity_in;

    always @(posedge dfi_clk) begin
        if (!dfi_rst_n) begin
            io_ac_addr    <= {4*17{1'b0}};
            io_ac_ba      <= {4*BA_WIDTH{1'b0}};
            io_ac_bg      <= {4*BG_WIDTH{1'b0}};
            io_ac_act_n   <= 4'b1111;
            io_ac_cs_n    <= {4*NUM_RANKS{1'b1}};
            io_ac_cke     <= {4*NUM_RANKS{1'b0}};
            io_ac_odt     <= {4*NUM_RANKS{1'b0}};
            io_ac_reset_n <= 4'b0000;
            io_ac_par     <= 4'b0000;
        end else begin
            io_ac_addr    <= mapped_addr;
            io_ac_ba      <= mux_bank;
            io_ac_bg      <= mux_bg;
            io_ac_act_n   <= mux_act_n;
            io_ac_cs_n    <= mux_cs_n;
            io_ac_cke     <= mux_cke;
            io_ac_odt     <= mux_odt;
            io_ac_reset_n <= mux_reset_n;
            io_ac_par     <= mux_par;
        end
    end

endmodule
