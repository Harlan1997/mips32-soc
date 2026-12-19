// =============================================================================
// filelists/synth.f — Pure-Synthesizable RTL Filelist for soc_chip_top (v5.0)
// Strictly excludes all behavioral memory models, tb/models/, and legacy
// axi_ddr4_controller / ddr4_backing_mem_behavioral / rtl/ddr/.
// Uses commercial DDR4 Controller + Digital PHY IP (`rtl/ddr4ip/**`).
// Compile with: +define+SYNTHESIS +define+SOC_USE_COMMERCIAL_DDR4_IP
// =============================================================================
+incdir+rtl/include
+incdir+rtl/cpu
+incdir+rtl/axi
+incdir+rtl/cache
+incdir+rtl/ddr4ip
+incdir+rtl/ddr4ip/ctrl
+incdir+rtl/ddr4ip/phy
+incdir+rtl/perips
+incdir+rtl/clock
+incdir+rtl/io

// Foundry IO Pad Ring cells
rtl/io/pad_cells.v

// Clock & Reset primitives
rtl/clock/async_fifo.v
rtl/clock/apb_async_bridge.v
rtl/clock/axi_async_bridge.v
rtl/clock/clkgate_icg.v
rtl/clock/dft_occ_mbist_ctrl.v
rtl/clock/gray_counter.v
rtl/clock/handshake_sync.v
rtl/clock/mux_sync.v
rtl/clock/pll_wrapper.v
rtl/clock/pulse_sync.v
rtl/clock/reset_agg.v
rtl/clock/reset_sync.v
rtl/clock/soc_clk_rst_ctrl.v
rtl/clock/qchannel_ctrl.v
rtl/clock/sync_2ff.v

// CPU & MMU subsystem
rtl/cpu/cpu_scheduler.v
rtl/cpu/scu_mesi.v
rtl/cpu/scu_axi_bridge.v
rtl/cpu/dual_core_axi_subsystem.v
rtl/cpu/mips_alu.v
rtl/cpu/mips_bpu.v
rtl/cpu/mips_control.v
rtl/cpu/mips_core.v
rtl/cpu/mips_cp0.v
rtl/cpu/mips_cpu.v
rtl/cpu/mips_ejtag_unit.v
rtl/cpu/mips_ex_mem_reg.v
rtl/cpu/mips_ex_stage.v
rtl/cpu/mips_id_ex_reg.v
rtl/cpu/mips_id_stage.v
rtl/cpu/mips_if_id_reg.v
rtl/cpu/mips_if_stage.v
rtl/cpu/mips_mdu.v
rtl/cpu/mips_mem_stage.v
rtl/cpu/mips_mem_wb_reg.v
rtl/cpu/mips_micro_tlb.v
rtl/cpu/mips_mmu.v
rtl/cpu/mips_page_table_tlb_refill.v
rtl/cpu/mips_page_table_walker.v
rtl/cpu/mips_perf_counters.v
rtl/cpu/mips_regfile.v
rtl/cpu/mips_rob.v
rtl/cpu/mips_rob_fifo.v
rtl/cpu/mips_tlb.v
rtl/cpu/mips_wb_stage.v
rtl/cpu/mmu_asid_allocator.v
rtl/cpu/mmu_context_allocator.v
rtl/cpu/mmu_ipi_shootdown.v
rtl/cpu/mmu_page_frame_allocator.v
rtl/cpu/mmu_page_table_allocator.v
rtl/cpu/mmu_tlb_shootdown_mailbox.v

// AXI interconnect
rtl/axi/axi2apb_bridge.v
rtl/axi/axi_timeout_guard.v
rtl/axi/axi_crossbar.v
rtl/axi/axi_id_tracker.v
rtl/axi/axi_read_timeout_guard.v
rtl/axi/axi_width_converter_32_64.v
rtl/axi/axi_security_firewall.v

// Cache & SRAM macro wrappers
rtl/cache/sram_sp_wrapper.v
rtl/cache/sram_sp_be_wrapper.v
rtl/cache/icache.v
rtl/cache/dcache.v
rtl/cache/l1_cache_nb.v
rtl/cache/l1_cache_nb_axi_bridge.v
rtl/cache/l1_cache_nb_cpu_axi.v
rtl/cache/l2_cache_wt.v
rtl/cache/l2_cache_wb_4way.v
rtl/cache/l2_cache_caching.v
rtl/cache/l2_cache_nb.v
rtl/cache/l2_cache.v

// Commercial ASIC DDR4 Controller + Digital PHY IP (x40 SECDED ECC, DFI 4.0 1:4)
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
rtl/ddr4ip/phy/ddr4phy_io_macro.v
rtl/ddr4ip/phy/ddr4phy_csr.v
rtl/ddr4ip/phy/ddr4phy_ac_lane.v
rtl/ddr4ip/phy/ddr4phy_dbyte_lane.v
rtl/ddr4ip/phy/ddr4phy_train_engine.v
rtl/ddr4ip/phy/ddr4phy_top.v
rtl/ddr4ip/ddr4_subsys_top.v

// Synthesizable peripherals & on-chip memory controllers (WP1/WP2/WP4)
rtl/perips/apb_axi_dma.v
rtl/perips/apb_boot_status.v
rtl/perips/apb_crypto_engine.v
rtl/perips/apb_efuse_ctrl.v
rtl/perips/apb_pmu.v
rtl/perips/apb_ddr4_status.v
rtl/perips/apb_gpio.v
rtl/perips/apb_i2c_master.v
rtl/perips/apb_mmu_context_status.v
rtl/perips/apb_mmu_ipi_status.v
rtl/perips/apb_smp_ctrl.v
rtl/perips/apb_perf_counters.v
rtl/perips/apb_qspi_status.v
rtl/perips/apb_timer.v
rtl/perips/apb_uart_16550.v
rtl/perips/apb_vic.v
rtl/perips/apb_wdt.v
rtl/perips/rom_sp_wrapper.v
rtl/perips/axi_boot_rom.v
rtl/perips/axi_spi_flash.v
rtl/perips/axi_sram.v
rtl/perips/ecc_secded_32.v
rtl/perips/jtag_debug_top.v
rtl/perips/qspi_cmd_behavioral.v
rtl/perips/qspi_apb_integration.v
rtl/perips/qspi_axi_xip.v
rtl/perips/qspi_pad_wrapper.v
rtl/perips/qspi_retry_policy.v
rtl/perips/qspi_shared_pin_arbiter.v
rtl/perips/qspi_soc_pad_mux.v
rtl/perips/uart_pad_wrapper.v
rtl/perips/eth_mac/eth_mac_top.v
rtl/perips/eth_mac/gmac_rgmii_csum.v
rtl/perips/eth_mac/gmac_rgmii_top.v

// SoC subsystems & product chip top
rtl/soc_fabric.v
rtl/soc_core_subsystem.v
rtl/soc_memory_subsystem.v
rtl/soc_peripheral_subsystem.v
rtl/soc_debug_subsystem.v
rtl/mips_soc_impl.v
rtl/soc_chip_top.v
