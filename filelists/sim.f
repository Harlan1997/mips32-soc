// =============================================================================
// filelists/sim.f — Simulation Filelist for soc_chip_top + Off-Chip Models (WP5)
// Extends filelists/synth.f with external simulation-only PHY stub & DRAM model.
// =============================================================================
+define+SOC_USE_DFI_DDR_SUBSYS
-f filelists/synth.f

// Simulation-only external PHY stub & off-chip DDR4 DRAM model
tb/models/dfi_phy_stub.sv
tb/models/ddr4_dram_behavioral.sv
