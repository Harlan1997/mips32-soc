// =============================================================================
// File Name: pad_cells.v
// Design:    Foundry-Replaceable Digital IO Pad Ring Cells
// Description:
//   Clean structural boundary for chip-top IO pads (`soc_chip_top.v`).
//   Isolates package-level `1'bz` tristate and open-drain drivers strictly to
//   the chip periphery so internal SoC core RTL contains zero tristate buses.
//   For ASIC tape-out, swap these leaf modules with Foundry GPIO/LVCMOS IO
//   library cells (e.g., PDIDGZ, PDO08CDG, PDB08DGZ, PDOD08DGZ).
// =============================================================================

module pad_in (
    input  wire pad,
    output wire c
);
    assign c = pad;
endmodule

module pad_out (
    input  wire i,
    output wire pad
);
    assign pad = i;
endmodule

module pad_bidir (
    inout  wire pad,
    input  wire i,
    input  wire oe,
    output wire c
);
    assign pad = oe ? i : 1'bz;
    assign c   = pad;
endmodule

module pad_od (
    inout  wire pad,
    input  wire i,
    input  wire oen,
    output wire c
);
    assign pad = (!oen && !i) ? 1'b0 : 1'bz;
    assign c   = pad;
endmodule
