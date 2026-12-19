// =============================================================================
// filelists/ddr4ip_synth.f — Commercial DDR4 Controller + Digital PHY IP
// Target:  TSMC N28 HPC+ (ddr4_subsys_top)
// Tools:   Synopsys Design Compiler / Cadence Genus / Yosys / Synopsys SpyGlass
// Notes:
//   - Self-contained synthesis filelist for all 17 pure-synthesizable Verilog-2001
//     source files of the DDR4 Subsystem IP.
//   - Defines SYNTHESIS so ddr4phy_io_macro elaborates as a clean blackbox
//     shell ready for foundry TSMC N28 GDS/LEF/LIB hard-macro binding.
//   - Excludes all SystemVerilog testbenches, behavioral DRAM models, and SVA.
// =============================================================================

+define+SYNTHESIS

+incdir+rtl/ddr4ip
+incdir+rtl/ddr4ip/ctrl
+incdir+rtl/ddr4ip/phy

// -----------------------------------------------------------------------------
// 1. DDR4 Memory Controller (rtl/ddr4ip/ctrl/ — 10 modules)
// -----------------------------------------------------------------------------
rtl/ddr4ip/ctrl/ddr4c_csr.v
rtl/ddr4ip/ctrl/ddr4c_ecc.v
rtl/ddr4ip/ctrl/ddr4c_addr_map.v
rtl/ddr4ip/ctrl/ddr4c_axi_frontend.v
rtl/ddr4ip/ctrl/ddr4c_cmd_queue.v
rtl/ddr4ip/ctrl/ddr4c_timing_engine.v
rtl/ddr4ip/ctrl/ddr4c_bank_fsm.v
rtl/ddr4ip/ctrl/ddr4c_maint_seq.v
rtl/ddr4ip/ctrl/ddr4c_dfi_adapter.v
rtl/ddr4ip/ctrl/ddr4c_top.v

// -----------------------------------------------------------------------------
// 2. DDR4 Digital PHY & N28 Hard-Macro Shell (rtl/ddr4ip/phy/ — 6 modules)
// -----------------------------------------------------------------------------
rtl/ddr4ip/phy/ddr4phy_io_macro.v
rtl/ddr4ip/phy/ddr4phy_csr.v
rtl/ddr4ip/phy/ddr4phy_ac_lane.v
rtl/ddr4ip/phy/ddr4phy_dbyte_lane.v
rtl/ddr4ip/phy/ddr4phy_train_engine.v
rtl/ddr4ip/phy/ddr4phy_top.v

// -----------------------------------------------------------------------------
// 3. DDR4 Subsystem IP Top-Level Wrapper (1 module)
// -----------------------------------------------------------------------------
rtl/ddr4ip/ddr4_subsys_top.v
