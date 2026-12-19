# ==============================================================================
# File Name: constraints/soc_chip_top.sdc
# Design:    mips32-soc Commercial Dual-Core Gateway ASIC (soc_chip_top)
# Standard:  Synopsys Design Constraints (SDC) 2.1
# Target:    28nm / 40nm CMOS — 200 MHz System Core, 50 MHz RMII, 25 MHz JTAG
# ==============================================================================

set_units -time ns -capacitance pF -resistance kOhm -voltage V -current mA

# ------------------------------------------------------------------------------
# 1. Primary Clocks
# ------------------------------------------------------------------------------
# Primary SoC reference / core clock (200 MHz = 5.0 ns period)
create_clock -name sys_clk -period 5.000 -waveform {0.000 2.500} [get_ports clk]

# Ethernet 50 MHz RMII reference clock (20.0 ns period)
create_clock -name rmii_clk -period 20.000 -waveform {0.000 10.000} [get_ports rmii_ref_clk]

# IEEE 1149.1 / EJTAG TCK (25 MHz = 40.0 ns period)
create_clock -name jtag_tck -period 40.000 -waveform {0.000 20.000} [get_ports tck]

# ------------------------------------------------------------------------------
# 2. Clock Uncertainty, Latency & Transition
# ------------------------------------------------------------------------------
set_clock_uncertainty -setup 0.250 [get_clocks sys_clk]
set_clock_uncertainty -hold  0.080 [get_clocks sys_clk]
set_clock_uncertainty -setup 0.400 [get_clocks rmii_clk]
set_clock_uncertainty -hold  0.100 [get_clocks rmii_clk]
set_clock_uncertainty -setup 0.500 [get_clocks jtag_tck]
set_clock_uncertainty -hold  0.100 [get_clocks jtag_tck]

set_clock_transition 0.150 [all_clocks]
set_max_transition   0.350 [current_design]
set_max_fanout       32    [current_design]

# ------------------------------------------------------------------------------
# 3. Asynchronous Clock Domain Relationships
# ------------------------------------------------------------------------------
# sys_clk, rmii_clk, and jtag_tck are mutually asynchronous (crossed strictly
# via dual-FF synchronizers and Gray-coded async_fifo verified by SpyGlass CDC)
set_clock_groups -asynchronous \
    -group [get_clocks sys_clk] \
    -group [get_clocks rmii_clk] \
    -group [get_clocks jtag_tck]

# ------------------------------------------------------------------------------
# 4. Static Mode / DFT / Async Reset False Paths
# ------------------------------------------------------------------------------
# Functional mode case analysis (override in DFT/ATPG signoff scripts)
set_case_analysis 0 [get_ports scan_mode]
set_case_analysis 0 [get_ports scan_en]
set_case_analysis 0 [get_ports dft_cg_en]
set_case_analysis 0 [get_ports mbist_mode]

# Asynchronous resets (synchronized internally via reset_sync)
set_false_path -from [get_ports {rst_n trst_n}]
set_false_path -from [get_ports {pll_bypass scan_mode scan_en dft_cg_en mbist_mode}]
set_false_path -to   [get_ports pll_lock_pad]

# ------------------------------------------------------------------------------
# 5. IO Timing Budgets
# ------------------------------------------------------------------------------
# RMII 50 MHz interface (IEEE 802.3u / RMII 1.2: 4ns setup / 2ns hold)
set_input_delay  -clock rmii_clk -max 14.000 [get_ports {rmii_crs_dv rmii_rxd[*]}]
set_input_delay  -clock rmii_clk -min  2.000 [get_ports {rmii_crs_dv rmii_rxd[*]}]
set_output_delay -clock rmii_clk -max  4.000 [get_ports {rmii_txen rmii_txd[*]}]
set_output_delay -clock rmii_clk -min -2.000 [get_ports {rmii_txen rmii_txd[*]}]

# JTAG IEEE 1149.1 (TMS/TDI sampled on posedge TCK; TDO driven on negedge TCK)
set_input_delay  -clock jtag_tck -max 10.000 [get_ports {tms tdi}]
set_input_delay  -clock jtag_tck -min  2.000 [get_ports {tms tdi}]
set_output_delay -clock jtag_tck -clock_fall -max 10.000 [get_ports tdo]
set_output_delay -clock jtag_tck -clock_fall -min  1.000 [get_ports tdo]

# QSPI / SPI Flash interface (synchronous to sys_clk divider)
set_input_delay  -clock sys_clk -max 2.000 [get_ports {spi_miso qspi_io[*]}]
set_input_delay  -clock sys_clk -min 0.400 [get_ports {spi_miso qspi_io[*]}]
set_output_delay -clock sys_clk -max 2.000 [get_ports {spi_sclk spi_cs_n spi_mosi qspi_io[*]}]
set_output_delay -clock sys_clk -min 0.200 [get_ports {spi_sclk spi_cs_n spi_mosi qspi_io[*]}]

# Slow asynchronous / open-drain peripherals (UART, I2C, MDIO, GPIO)
set_input_delay  -clock sys_clk -max 2.500 [get_ports {uart_rx uart_cts_n uart_dsr_n uart_dcd_n uart_ri_n i2c_scl i2c_sda eth_mdio gpio_pins[*]}]
set_input_delay  -clock sys_clk -min 0.200 [get_ports {uart_rx uart_cts_n uart_dsr_n uart_dcd_n uart_ri_n i2c_scl i2c_sda eth_mdio gpio_pins[*]}]
set_output_delay -clock sys_clk -max 2.500 [get_ports {uart_tx uart_rts_n uart_dtr_n i2c_scl i2c_sda eth_mdc eth_mdio gpio_pins[*]}]
set_output_delay -clock sys_clk -min 0.200 [get_ports {uart_tx uart_rts_n uart_dtr_n i2c_scl i2c_sda eth_mdc eth_mdio gpio_pins[*]}]

# DDR4 x40 + ECC + PAR + ALERT_n external pads owned by commercial DDR4 PHY hard macro
# (u_soc/u_memory_subsystem/u_ddr4_subsys/u_phy/u_io_macro; DDR4-1600 @ 200 MHz dfi_clk / 800 MHz ddr_ck)
# For DDR4-2400 signoff (300 MHz dfi_clk), see constraints/ddr4_subsys_top.sdc.
set_false_path -to   [get_ports {ddr_ck_t ddr_ck_c ddr_cke ddr_cs_n ddr_act_n ddr_addr[*] ddr_ba[*] ddr_bg[*] ddr_odt ddr_reset_n ddr_par}]
set_false_path -from [get_ports {ddr_alert_n ddr_dq[*] ddr_dqs_t[*] ddr_dqs_c[*] ddr_dm_n[*]}]
set_false_path -to   [get_ports {ddr_dq[*] ddr_dqs_t[*] ddr_dqs_c[*] ddr_dm_n[*]}]

# ------------------------------------------------------------------------------
# 6. Default Output Load & Driving Cell Placeholders (Foundry Lib Override)
# ------------------------------------------------------------------------------
set_load 5.0 [all_outputs]
