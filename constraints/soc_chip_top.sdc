# =============================================================================
# File Name: constraints/soc_chip_top.sdc
# Design:    Baseline ASIC Signoff Timing Constraints for `soc_chip_top`
# Target:    Pure-Integer Dual-Core MIPS32r2 Gateway SoC (v2.1 ASIC RTL Freeze)
# =============================================================================

set sdc_version 2.1

# -----------------------------------------------------------------------------
# 1. Primary Asynchronous Clock Domains
#    - clk_sys      : 100 MHz (10.0 ns) nominal / scalable to 400 MHz via PLL
#    - clk_rmii     :  50 MHz (20.0 ns) IEEE 802.3 RMII PHY reference clock
#    - clk_jtag_tck :  10 MHz (100.0 ns) IEEE 1149.1 / EJTAG test clock
# -----------------------------------------------------------------------------
create_clock -name clk_sys      -period 10.0  -waveform {0.0 5.0}   [get_ports clk]
create_clock -name clk_rmii     -period 20.0  -waveform {0.0 10.0}  [get_ports rmii_ref_clk]
create_clock -name clk_jtag_tck -period 100.0 -waveform {0.0 50.0}  [get_ports tck]

set_clock_uncertainty -setup 0.30 [all_clocks]
set_clock_uncertainty -hold  0.08 [all_clocks]
set_clock_transition  0.15 [all_clocks]

# Physically asynchronous clock groups (crossings protected by async_fifo / sync_2ff / handshake_sync)
set_clock_groups -asynchronous \
    -group [get_clocks clk_sys] \
    -group [get_clocks clk_rmii] \
    -group [get_clocks clk_jtag_tck]

# -----------------------------------------------------------------------------
# 2. Functional Mode Case Analysis (DFT / Scan / MBIST inactive in mission mode)
# -----------------------------------------------------------------------------
set_case_analysis 0 [get_ports scan_mode]
set_case_analysis 0 [get_ports scan_en]
set_case_analysis 0 [get_ports dft_cg_en]
set_case_analysis 0 [get_ports mbist_mode]

# -----------------------------------------------------------------------------
# 3. Asynchronous Reset & Quasi-Static Strap False Paths
# -----------------------------------------------------------------------------
set_false_path -from [get_ports {rst_n trst_n pll_bypass}]

# -----------------------------------------------------------------------------
# 4. Peripheral & PHY IO Timing Budgets
# -----------------------------------------------------------------------------
# 50 MHz RMII PHY interface (20 ns period; 4 ns setup / 2 ns hold budget)
set_input_delay  -clock clk_rmii -max 14.0 [get_ports {rmii_crs_dv rmii_rxd[*]}]
set_input_delay  -clock clk_rmii -min  2.0 [get_ports {rmii_crs_dv rmii_rxd[*]}]
set_output_delay -clock clk_rmii -max  6.0 [get_ports {rmii_txen rmii_txd[*]}]
set_output_delay -clock clk_rmii -min -1.0 [get_ports {rmii_txen rmii_txd[*]}]

# JTAG TAP interface (10 MHz TCK; TDO launched on falling edge / sampled next rising)
set_input_delay  -clock clk_jtag_tck -max 20.0 [get_ports {tms tdi}]
set_input_delay  -clock clk_jtag_tck -min  0.0 [get_ports {tms tdi}]
set_output_delay -clock clk_jtag_tck -max 20.0 [get_ports {tdo}]
set_output_delay -clock clk_jtag_tck -min  0.0 [get_ports {tdo}]

# System-clocked SPI/QSPI, UART, MDIO, I2C, and GPIO pads
set_input_delay  -clock clk_sys -max 4.0 [get_ports {spi_miso qspi_io[*] uart_rx uart_cts_n uart_dsr_n uart_dcd_n uart_ri_n gpio_pins[*] i2c_scl i2c_sda eth_mdio}]
set_input_delay  -clock clk_sys -min 0.5 [get_ports {spi_miso qspi_io[*] uart_rx uart_cts_n uart_dsr_n uart_dcd_n uart_ri_n gpio_pins[*] i2c_scl i2c_sda eth_mdio}]
set_output_delay -clock clk_sys -max 4.0 [get_ports {spi_sclk spi_cs_n spi_mosi qspi_io[*] uart_tx uart_rts_n uart_dtr_n gpio_pins[*] i2c_scl i2c_sda eth_mdc eth_mdio pll_lock_pad}]
set_output_delay -clock clk_sys -min 0.0 [get_ports {spi_sclk spi_cs_n spi_mosi qspi_io[*] uart_tx uart_rts_n uart_dtr_n gpio_pins[*] i2c_scl i2c_sda eth_mdc eth_mdio pll_lock_pad}]
