# ==============================================================================
# File Name: constraints/ddr4_subsys_top.sdc
# Design:    Commercial DDR4 Controller + Digital PHY IP (ddr4_subsys_top)
# Standard:  Synopsys Design Constraints (SDC) 2.1
# Target:    TSMC N28 HPC+ (0.90V Core / 1.20V POD12 IO / 1.80V Analog)
# Speed Bin: DDR4-2400 (2400 MT/s, DFI 4.0 1:4 ratio)
#              - dfi_clk  : 300.0 MHz (3.333 ns)
#              - v_ddr_ck : 1200.0 MHz (0.833 ns virtual IO macro boundary ref)
# ==============================================================================

set_units -time ns -capacitance pF -resistance kOhm -voltage V -current mA

# ------------------------------------------------------------------------------
# 1. Clock Definitions
# ------------------------------------------------------------------------------
set DFI_CLK_PERIOD 3.333
set DFI_CLK_HALF   1.667
set DDR_CK_PERIOD  0.833
set DDR_CK_HALF    0.4165

# Primary DFI 4.0 1:4 digital subsystem clock (300 MHz for DDR4-2400)
create_clock -name dfi_clk \
    -period $DFI_CLK_PERIOD \
    -waveform [list 0.000 $DFI_CLK_HALF] \
    [get_ports dfi_clk]

# Virtual 4x DDR4 DRAM clock (1200 MHz) for hard-macro / board timing reference
create_clock -name v_ddr_ck \
    -period $DDR_CK_PERIOD \
    -waveform [list 0.000 $DDR_CK_HALF]

# ------------------------------------------------------------------------------
# 2. Clock Uncertainty, Transition & DRC Targets (TSMC N28 HPC+ Signoff)
# ------------------------------------------------------------------------------
# Setup uncertainty covers PLL jitter + OCV/POCV margin + CTS skew at 300 MHz
set_clock_uncertainty -setup 0.150 [get_clocks dfi_clk]
set_clock_uncertainty -hold  0.050 [get_clocks dfi_clk]

set_clock_uncertainty -setup 0.045 [get_clocks v_ddr_ck]
set_clock_uncertainty -hold  0.025 [get_clocks v_ddr_ck]

set_clock_transition 0.080 [get_clocks dfi_clk]
set_max_transition   0.200 [current_design]
set_max_fanout       24    [current_design]

# ------------------------------------------------------------------------------
# 3. DFT Collar Case Analysis & Reset / Static Mode False Paths
# ------------------------------------------------------------------------------
# Functional mission-mode signoff (override in scan_shift / scan_capture modes)
if {[sizeof_collection [get_ports -quiet dft_scan_mode]] > 0} {
    set_case_analysis 0 [get_ports dft_scan_mode]
    set_false_path -from [get_ports dft_scan_mode]
}
if {[sizeof_collection [get_ports -quiet dft_scan_en]] > 0} {
    set_case_analysis 0 [get_ports dft_scan_en]
    set_false_path -from [get_ports dft_scan_en]
}

# Reset deassertion is externally synchronized to dfi_clk in SoC CRG;
# exclude raw top-level reset ports from functional synchronous data-path STA
if {[sizeof_collection [get_ports -quiet dft_rst_n]] > 0} {
    set_false_path -from [get_ports {dfi_rst_n dft_rst_n}]
} else {
    set_false_path -from [get_ports dfi_rst_n]
}

# ------------------------------------------------------------------------------
# 4. SoC-Side Digital IO Timing Budgets (35% of dfi_clk = 1.167 ns)
# ------------------------------------------------------------------------------
set IO_MAX_DLY [expr {0.35 * $DFI_CLK_PERIOD}] ;# 1.16655 ns
set IO_MIN_DLY 0.150

# 4.1 Multi-Port AXI4 Slave Inputs & Outputs
set AXI_IN_PORTS [get_ports { \
    s_axi_awid[*]   s_axi_awaddr[*] s_axi_awlen[*]  s_axi_awsize[*] \
    s_axi_awburst[*] s_axi_awqos[*] s_axi_awvalid[*] \
    s_axi_wdata[*]  s_axi_wstrb[*]  s_axi_wlast[*]  s_axi_wvalid[*] \
    s_axi_bready[*] \
    s_axi_arid[*]   s_axi_araddr[*] s_axi_arlen[*]  s_axi_arsize[*] \
    s_axi_arburst[*] s_axi_arqos[*] s_axi_arvalid[*] \
    s_axi_rready[*] \
}]

set AXI_OUT_PORTS [get_ports { \
    s_axi_awready[*] \
    s_axi_wready[*] \
    s_axi_bid[*]    s_axi_bresp[*]  s_axi_bvalid[*] \
    s_axi_arready[*] \
    s_axi_rid[*]    s_axi_rdata[*]  s_axi_rresp[*]  s_axi_rlast[*] s_axi_rvalid[*] \
}]

set_input_delay  -clock dfi_clk -max $IO_MAX_DLY $AXI_IN_PORTS
set_input_delay  -clock dfi_clk -min $IO_MIN_DLY $AXI_IN_PORTS
set_output_delay -clock dfi_clk -max $IO_MAX_DLY $AXI_OUT_PORTS
set_output_delay -clock dfi_clk -min $IO_MIN_DLY $AXI_OUT_PORTS

# 4.2 Unified APB3 CSR Slave Inputs & Outputs
set APB_IN_PORTS  [get_ports {psel penable pwrite paddr[*] pwdata[*]}]
set APB_OUT_PORTS [get_ports {prdata[*] pready pslverr}]

set_input_delay  -clock dfi_clk -max $IO_MAX_DLY $APB_IN_PORTS
set_input_delay  -clock dfi_clk -min $IO_MIN_DLY $APB_IN_PORTS
set_output_delay -clock dfi_clk -max $IO_MAX_DLY $APB_OUT_PORTS
set_output_delay -clock dfi_clk -min $IO_MIN_DLY $APB_OUT_PORTS

# 4.3 Interrupt Outputs
set IRQ_OUT_PORTS [get_ports {irq irq_ecc_corr irq_ecc_uncorr}]
set_output_delay -clock dfi_clk -max $IO_MAX_DLY $IRQ_OUT_PORTS
set_output_delay -clock dfi_clk -min $IO_MIN_DLY $IRQ_OUT_PORTS

# ------------------------------------------------------------------------------
# 5. Digital PHY <-> TSMC N28 Hard Macro (u_phy/u_io_macro) Boundary Budgets
# ------------------------------------------------------------------------------
# When u_phy/u_io_macro is synthesized as a blackbox prior to foundry ETM/.lib
# swap, constrain the 4:1 AC & 8:1 DBYTE digital macro pins to 55% of dfi_clk
# (leaving 45% = 1.500 ns internal setup inside the hard macro serializer).
set MACRO_SETUP_BUDGET [expr {0.55 * $DFI_CLK_PERIOD}] ;# 1.833 ns
set MACRO_HOLD_BUDGET  0.100

if {[sizeof_collection [get_cells -quiet u_phy/u_io_macro]] > 0} {
    # High-speed synchronous 4-phase AC & 8-beat DBYTE TX paths into hard macro
    set MACRO_SYNC_IN_PINS [get_pins -quiet { \
        u_phy/u_io_macro/io_ac_addr* \
        u_phy/u_io_macro/io_ac_ba* \
        u_phy/u_io_macro/io_ac_bg* \
        u_phy/u_io_macro/io_ac_act_n* \
        u_phy/u_io_macro/io_ac_cs_n* \
        u_phy/u_io_macro/io_ac_cke* \
        u_phy/u_io_macro/io_ac_odt* \
        u_phy/u_io_macro/io_ac_reset_n* \
        u_phy/u_io_macro/io_ac_par* \
        u_phy/u_io_macro/io_tx_wr_en* \
        u_phy/u_io_macro/io_tx_dq_beats* \
        u_phy/u_io_macro/io_tx_dm_n_beats* \
        u_phy/u_io_macro/io_tx_dqs_preamble* \
        u_phy/u_io_macro/io_tx_dqs_postamble* \
        u_phy/u_io_macro/io_tx_wlvl_mode* \
        u_phy/u_io_macro/io_tx_wlvl_pulse* \
        u_phy/u_io_macro/io_bist_io_lb* \
        u_phy/u_io_macro/io_rx_gate_en* \
        u_phy/u_io_macro/dfi_dram_clk_disable* \
    }]
    if {[sizeof_collection $MACRO_SYNC_IN_PINS] > 0} {
        set_max_delay $MACRO_SETUP_BUDGET -to $MACRO_SYNC_IN_PINS
        set_min_delay $MACRO_HOLD_BUDGET  -to $MACRO_SYNC_IN_PINS
    }

    # High-speed synchronous 8-beat DBYTE RX & calibration status out of hard macro
    set MACRO_SYNC_OUT_PINS [get_pins -quiet { \
        u_phy/u_io_macro/io_rx_dq_beats* \
        u_phy/u_io_macro/io_rx_valid* \
        u_phy/u_io_macro/io_rx_gate_ok* \
        u_phy/u_io_macro/io_wlvl_dq_fb* \
        u_phy/u_io_macro/pll_lock \
        u_phy/u_io_macro/zq_cal_done \
        u_phy/u_io_macro/dll_lock \
        u_phy/u_io_macro/zq_pu_code* \
        u_phy/u_io_macro/zq_pd_code* \
        u_phy/u_io_macro/io_vt_drift_dir* \
    }]
    if {[sizeof_collection $MACRO_SYNC_OUT_PINS] > 0} {
        set_max_delay $MACRO_SETUP_BUDGET -from $MACRO_SYNC_OUT_PINS
        set_min_delay $MACRO_HOLD_BUDGET  -from $MACRO_SYNC_OUT_PINS
    }

    # Quasi-static calibrated delay-line taps and VREF DAC codes (settled >= 2 dfi_clk
    # cycles before training strobe / normal traffic via DFI phyupd/ctrlupd quiesce)
    set MACRO_STATIC_CAL_PINS [get_pins -quiet { \
        u_phy/u_io_macro/delay_cal_en \
        u_phy/u_io_macro/rx_vref_val* \
        u_phy/u_io_macro/dram_vref_val* \
        u_phy/u_io_macro/io_wlvl_dly* \
        u_phy/u_io_macro/io_gate_dly* \
        u_phy/u_io_macro/io_rd_eye_dly* \
        u_phy/u_io_macro/io_wr_eye_dly* \
    }]
    if {[sizeof_collection $MACRO_STATIC_CAL_PINS] > 0} {
        set_multicycle_path 2 -setup -to $MACRO_STATIC_CAL_PINS
        set_multicycle_path 1 -hold  -to $MACRO_STATIC_CAL_PINS
    }

    # Asynchronous DRAM ALERT_n passes through u_io_macro into 2-FF sync in u_phy
    set MACRO_ALERT_PIN [get_pins -quiet u_phy/u_io_macro/io_alert_n]
    if {[sizeof_collection $MACRO_ALERT_PIN] > 0} {
        set_false_path -from $MACRO_ALERT_PIN
    }
}

# ------------------------------------------------------------------------------
# 6. External DDR4 POD12 Pads (Owned by Hard Macro / Virtual v_ddr_ck Domain)
# ------------------------------------------------------------------------------
# External 1.2V POD12 pads are timed internally by u_phy/u_io_macro DLL/PLL
# against v_ddr_ck (1200 MHz); decouple from 300 MHz digital dfi_clk STA.
set DDR_AC_OUT_PADS [get_ports { \
    ddr_ck_t[*] ddr_ck_c[*] ddr_cke[*] ddr_cs_n[*] \
    ddr_act_n ddr_addr[*] ddr_ba[*] ddr_bg[*] \
    ddr_odt[*] ddr_reset_n ddr_par \
}]
set DDR_BIDIR_PADS [get_ports { \
    ddr_dm_n[*] ddr_dq[*] ddr_dqs_t[*] ddr_dqs_c[*] \
}]

set_clock_groups -asynchronous \
    -group [get_clocks dfi_clk] \
    -group [get_clocks v_ddr_ck]

set_false_path -to   $DDR_AC_OUT_PADS
set_false_path -from [get_ports ddr_alert_n]
set_false_path -from $DDR_BIDIR_PADS
set_false_path -to   $DDR_BIDIR_PADS

# ------------------------------------------------------------------------------
# 7. Output Capacitive Load Budgets (TSMC N28 Interconnect & Package Defaults)
# ------------------------------------------------------------------------------
# On-die SoC fabric signals: 25 fF (0.025 pF)
set_load 0.025 $AXI_OUT_PORTS
set_load 0.025 $APB_OUT_PORTS
set_load 0.025 $IRQ_OUT_PORTS

# External flip-chip / wirebond DDR4 POD12 bumps + package trace: 2.5 pF
set_load 2.500 $DDR_AC_OUT_PADS
set_load 2.500 $DDR_BIDIR_PADS
