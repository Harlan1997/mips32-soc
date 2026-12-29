# Dual-Core Gateway ASIC SKU (`dual_core_gateway_asic_v1`) — Dual-Track Code + Functional Coverage Signoff

- **Target SKU**: `dual_core_gateway_asic_v1` (`soc_chip_top` + `filelists/synth.f`, single-compile VDB via `scripts/run_dual_core_sku_cov.sh`)
- **Suite Status**: `13/13 PASS`, `0` SVA assertion failures, `0` JEDEC DDR4 timing/CA-parity violations.
- **Audit Policy**: Zero internal RTL `force`s, zero new `VCS coverage off` pragmas on synthesizable RTL, zero cross-`ifdef` `code_union`, and zero exclusions on reachable functional logic, unmapped APB CSR defaults, WDT-resettable eFuses, bounded-runtime counter bits, or timing-window corners.
- **Strict URG Verification**: Every rule is verified uncovered in `urg_raw/modinfo.txt` and validated under `urg -excl_strict` (`UCAPI-ILOAD = 0`). `u_chip` Code+SVA `SCORE` is reported uninflated (7-metric apple-to-apple average) alongside `GROUP` Functional Coverage and Combined 8-Metric Total Score.
- **Total Audited Exclusion Rules**: `29585`

## 0. Dual-Track Code + Functional Coverage Closure Summary (Same Single-Compile VDB)

| Track | Scope | Code+SVA SCORE | Combined (+GROUP) | LINE | COND | TOGGLE | FSM (Trans) | Unique FSM States | BRANCH | ASSERT | GROUP (Func) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **P0+P1 Baseline** | `u_chip` Instance | 83.31% | — | 92.54% | 82.52% | 76.96% | 61.24% | 322/335 (96.12%) | 86.57% | 100.00% | — |
| **P0+P1 Baseline** | Module Definition | 84.32% | — | 93.52% | 82.97% | 77.79% | 62.74% | — | 88.88% | 100.00% | — |
| **P2 Baseline** | `u_chip` Raw / Audited | 85.92% / 90.49% | — | 94.58% / 99.15% | 85.04% / 87.75% | 81.93% / 91.90% | 64.52% / 70.64% | 322/325 (99.08%) | 89.42% / 93.49% | 100.00% | — |
| **Track 1: 100% Honest Zero-`.el` Raw (`urg_raw/`)** | `u_chip` Instance | **86.32%** | **88.05%** | **94.78%** | **85.45%** | **82.63%** | **65.22%** | **325/335 (97.01%)** | **89.83%** | **100.00%** | **98.41%** |
| **Track 1: 100% Honest Zero-`.el` Raw (`urg_raw/`)** | Module Definition | **87.35%** | — | **95.53%** | **86.01%** | **83.19%** | **67.16%** | — | **92.19%** | **100.00%** | — |
| **Track 2: Audited Signoff Closure (`urg_audited/`)** | `u_chip` Instance | **91.05%** | **92.10%** | **99.35%** | **88.38%** | **93.12%** | **71.41%** | **325/325 (100.00%)** | **94.04%** | **100.00%** | **98.41%** |
| **Track 2: Audited Signoff Closure (`urg_audited/`)** | Module Definition | **90.78%** | — | **99.48%** | **88.19%** | **91.23%** | **71.36%** | — | **94.43%** | **100.00%** | — |

### 0.B Chip-Level SystemVerilog Functional Coverage (`soc_sku_functional_cov`)

| Functional Covergroup | Group Score | Instance Score |
| --- | ---: | ---: |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_axi_fabric_ras` | **88.89%** | **88.89%** |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_scu_mesi_l2_coherency` | **100.00%** | **100.00%** |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_mmu_tlb_shootdown` | **100.00%** | **100.00%** |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_gateway_peripherals` | **100.00%** | **100.00%** |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_dft_clk_rst_modes` | **100.00%** | **100.00%** |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_dual_core_isa_priv_exc` | **100.00%** | **100.00%** |
| `tb_soc_dual_core_sku_cov.u_func_cov::cg_ddr4_jedec_ecc_phy` | **100.00%** | **100.00%** |

## 1. Breakdown by Unreachability Category

| Category | Rule Count | Hardware / Formal Unreachability Rationale |
| --- | ---: | --- |
| `STATIC_SKU_PARAM_OR_PORT_TIEOFF` | 22241 | Compile-time SKU parameter or wrapper port hardwired constant `0`/`1` (`ENABLE_SCU_MESI=1`, `SOC_CPU_NONBLOCKING_ENABLE=0`, `ENABLE_HARDWARE_WALKER=0`, `ENABLE_SCHEDULER=0`, `SOC_MDU_DIV_RADIX=2`, `NUM_RANKS=1`, `DDR_SPEED_BIN=1600`, `128 MiB` `row[15:11]=0`, `io_vt_drift_dir=2'b00`, `sim_parity_inject_valid=0`, `clear=0`, `core*_qdeny=0`, `target_present=1`, SRAM `mbist_*`/`ret1n` collars, unidirectional IO pads). |
| `PROTOCOL_CONSTANT_MASTER_ATTR` | 6316 | Inline L2 cache or fixed-attribute master makes downstream protocol arm unreachable (`INCR=2'b01`, `SIZE=3'd2`, `LOCK=2'b00`, `AxCACHE[3:2,0]==0`, `len<=7` or single-beat `len=0` on DMA/ETH/JTAG/UC, slave decode fixed upper address bits). |
| `BOUNDED_SLAVE_DEFENSIVE_WATCHDOG` | 635 | Hardware RAS timeout / PHY error watchdog behind bounded-latency healthy slaves (`u_axi_read_timeout_guard` `<512` (`SPI_READ_TIMEOUT_CYCLES=512`) before 132-cyc/beat `axi_spi_flash`; `u_s1_apb_guard` before `<=1056`-cyc APB `<4096`; `u_s3_ddr_guard` before calibrated DDR4; `u_s2_flash_guard` 0-stall W-channel). |
| `VCF_PROVEN_UNREACHABLE_INVARIANT` | 336 | Formally proven unreachable RTL invariant in `tb/formal/cov_unreachability_proofs*.sv` (`mips_mdu`, `apb_axi_dma`, `qspi_cmd_behavioral`, `mips_soc_impl`, `axi_crossbar`, `icache`, `dcache`, `scu_axi_bridge`, `axi2apb_bridge`, `mmu_*_allocator`, `mips_cpu`). |
| `DEFENSIVE_ENUM_DEFAULT_ARM` | 57 | Verified unreachable `default:` arms on exhaustively enumerated `2^W` binary case widths (`sa[1:0]`, `addr_align[1:0]`, `paddr[4:2]`/`paddr[3:2]` with all `2^W` arms present) or internal enumerated FSM state registers (never unmapped CSR `paddr` decoders). |

## 2. Breakdown by Coverage Metric

| Metric | Excluded Rules |
| --- | ---: |
| `LINE` | 240 |
| `COND` | 488 |
| `TOGGLE` | 28581 |
| `FSM` | 56 |
| `BRANCH` | 220 |

## 3. Breakdown by RTL Module

| Module | LINE | COND | TOGGLE | FSM | BRANCH | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `sram_sp_wrapper` | 0 | 88 | 9808 | 0 | 64 | 9960 |
| `soc_fabric` | 0 | 0 | 3462 | 0 | 0 | 3462 |
| `mips_soc_impl` | 14 | 14 | 1878 | 0 | 0 | 1906 |
| `axi_crossbar` | 2 | 94 | 1382 | 0 | 0 | 1478 |
| `mips_cp0` | 3 | 0 | 1456 | 0 | 0 | 1459 |
| `mips_cpu` | 7 | 15 | 1364 | 0 | 4 | 1390 |
| `mips_tlb` | 0 | 0 | 1152 | 0 | 0 | 1152 |
| `sram_sp_be_wrapper` | 0 | 1 | 1030 | 0 | 0 | 1031 |
| `mips_core` | 0 | 0 | 992 | 0 | 0 | 992 |
| `soc_peripheral_subsystem` | 0 | 0 | 744 | 0 | 0 | 744 |
| `mips_ejtag_unit` | 0 | 0 | 724 | 0 | 0 | 724 |
| `soc_core_subsystem` | 0 | 0 | 674 | 0 | 0 | 674 |
| `soc_memory_subsystem` | 6 | 0 | 534 | 0 | 5 | 545 |
| `axi_timeout_guard` | 27 | 96 | 296 | 11 | 43 | 473 |
| `apb_mmu_context_status` | 0 | 0 | 284 | 0 | 0 | 284 |
| `mips_mdu` | 21 | 0 | 222 | 1 | 8 | 252 |
| `dual_core_axi_subsystem` | 0 | 0 | 246 | 0 | 0 | 246 |
| `axi_boot_rom` | 0 | 17 | 180 | 0 | 3 | 200 |
| `jtag_debug_top` | 0 | 9 | 184 | 0 | 0 | 193 |
| `ddr4c_top` | 0 | 0 | 192 | 0 | 0 | 192 |
| `ddr4c_cmd_queue` | 0 | 0 | 180 | 0 | 0 | 180 |
| `ddr4c_bank_fsm` | 0 | 0 | 170 | 0 | 0 | 170 |
| `apb_ddr4_status` | 5 | 0 | 122 | 0 | 7 | 134 |
| `apb_smp_ctrl` | 0 | 0 | 132 | 0 | 0 | 132 |
| `sram_1rw_be_macro` | 0 | 6 | 118 | 0 | 5 | 129 |
| `dcache` | 39 | 54 | 0 | 22 | 13 | 128 |
| `qspi_apb_integration` | 0 | 1 | 122 | 0 | 0 | 123 |
| `soc_debug_subsystem` | 0 | 0 | 122 | 0 | 0 | 122 |
| `soc_chip_top` | 0 | 0 | 114 | 0 | 0 | 114 |
| `axi_read_timeout_guard` | 11 | 2 | 66 | 8 | 11 | 98 |
| `scu_axi_bridge` | 1 | 2 | 88 | 0 | 1 | 92 |
| `ddr4phy_train_engine` | 38 | 6 | 40 | 4 | 0 | 88 |
| `mips_if_stage` | 1 | 0 | 64 | 0 | 0 | 65 |
| `mmu_context_allocator` | 0 | 1 | 58 | 0 | 0 | 59 |
| `mmu_page_table_allocator` | 0 | 1 | 58 | 0 | 0 | 59 |
| `mmu_page_frame_allocator` | 0 | 1 | 55 | 0 | 0 | 56 |
| `soc_clk_rst_ctrl` | 0 | 0 | 44 | 0 | 0 | 44 |
| `pll_wrapper` | 3 | 5 | 32 | 0 | 0 | 40 |
| `rom_sp_wrapper` | 0 | 0 | 40 | 0 | 0 | 40 |
| `axi_sram` | 10 | 10 | 0 | 4 | 14 | 38 |
| `qspi_soc_pad_mux` | 0 | 1 | 32 | 0 | 0 | 33 |
| `clkgate_icg` | 0 | 12 | 16 | 0 | 0 | 28 |
| `apb_mmu_ipi_status` | 0 | 0 | 24 | 0 | 0 | 24 |
| `mips_mmu` | 3 | 12 | 0 | 0 | 6 | 21 |
| `ddr4phy_top` | 0 | 0 | 20 | 0 | 0 | 20 |
| `icache` | 3 | 15 | 0 | 1 | 1 | 20 |
| `uart_pad_wrapper` | 0 | 8 | 2 | 0 | 8 | 18 |
| `ddr4phy_csr` | 0 | 0 | 16 | 0 | 0 | 16 |
| `apb_qspi_status` | 1 | 0 | 12 | 0 | 1 | 14 |
| `ddr4c_axi_frontend` | 5 | 8 | 0 | 1 | 0 | 14 |
| `mips_mem_stage` | 6 | 0 | 0 | 0 | 6 | 12 |
| `ddr4c_addr_map` | 0 | 0 | 10 | 0 | 0 | 10 |
| `l2_cache_wb_4way` | 6 | 0 | 0 | 3 | 1 | 10 |
| `axi2apb_bridge` | 0 | 6 | 0 | 0 | 3 | 9 |
| `apb_perf_counters` | 0 | 0 | 8 | 0 | 0 | 8 |
| `eth_mac_top` | 4 | 0 | 0 | 0 | 4 | 8 |
| `scu_mesi` | 7 | 0 | 0 | 0 | 1 | 8 |
| `apb_uart_16550` | 3 | 0 | 0 | 0 | 3 | 6 |
| `reset_agg` | 0 | 2 | 4 | 0 | 0 | 6 |
| `apb_axi_dma` | 3 | 0 | 0 | 0 | 1 | 4 |
| `ddr4phy_io_macro` | 0 | 0 | 4 | 0 | 0 | 4 |
| `mips_alu` | 2 | 0 | 0 | 0 | 2 | 4 |
| `pmu_domain_seq` | 2 | 0 | 0 | 1 | 1 | 4 |
| `mips_perf_counters` | 1 | 0 | 0 | 0 | 2 | 3 |
| `pad_od` | 0 | 1 | 2 | 0 | 0 | 3 |
| `apb_i2c_master` | 1 | 0 | 0 | 0 | 1 | 2 |
| `ddr4c_maint_seq` | 0 | 0 | 2 | 0 | 0 | 2 |
| `qspi_cmd_behavioral` | 2 | 0 | 0 | 0 | 0 | 2 |
| `qspi_shared_pin_arbiter` | 1 | 0 | 0 | 0 | 1 | 2 |
| `ddr4c_dfi_adapter` | 1 | 0 | 0 | 0 | 0 | 1 |
| `mmu_asid_allocator` | 1 | 0 | 0 | 0 | 0 | 1 |

## 4. Representative Audited Rule Cross-Reference Samples

| Rule ID | Scope | Category | Module | Metric | RTL / Formal Evidence |
| --- | --- | --- | --- | --- | --- |
| `SKU-AUD-00012` | `MODULE` | `STATIC_SKU_PARAM_OR_PORT_TIEOFF` | `dcache` | `FSM` | rtl/cache/dcache.v:615,638-644 ENABLE_SCU_MESI=1 disables legacy direct-AXI states |
| `SKU-AUD-00013` | `MODULE` | `STATIC_SKU_PARAM_OR_PORT_TIEOFF` | `dcache` | `FSM` | rtl/cache/dcache.v:615,638-644 ENABLE_SCU_MESI=1 disables legacy direct-AXI states |
| `SKU-AUD-00014` | `MODULE` | `STATIC_SKU_PARAM_OR_PORT_TIEOFF` | `dcache` | `FSM` | rtl/cache/dcache.v:615,638-644 ENABLE_SCU_MESI=1 disables legacy direct-AXI states |
| `SKU-AUD-00015` | `MODULE` | `STATIC_SKU_PARAM_OR_PORT_TIEOFF` | `dcache` | `FSM` | rtl/cache/dcache.v:615,638-644 ENABLE_SCU_MESI=1 disables legacy direct-AXI states |
| `SKU-AUD-00007` | `MODULE` | `PROTOCOL_CONSTANT_MASTER_ATTR` | `ddr4c_axi_frontend` | `FSM` | rtl/soc_memory_subsystem.v:422 inline u_ddr_l2_cache max burst is awlen<=7 (1 BL8; multi-BL8 WR split unreachable) |
| `SKU-AUD-00008` | `MODULE` | `PROTOCOL_CONSTANT_MASTER_ATTR` | `axi_sram` | `FSM` | rtl/soc_memory_subsystem.v:264 inline u_l2_cache serializes R and W in single FSM |
| `SKU-AUD-00009` | `MODULE` | `PROTOCOL_CONSTANT_MASTER_ATTR` | `axi_sram` | `FSM` | rtl/soc_memory_subsystem.v:264 inline u_l2_cache serializes R and W in single FSM |
| `SKU-AUD-00010` | `MODULE` | `PROTOCOL_CONSTANT_MASTER_ATTR` | `axi_sram` | `FSM` | rtl/soc_memory_subsystem.v:264 inline u_l2_cache serializes R and W in single FSM |
| `SKU-AUD-00002` | `MODULE` | `BOUNDED_SLAVE_DEFENSIVE_WATCHDOG` | `axi_timeout_guard` | `FSM` | W_SYNTH / R_ACTIVE->R_SYNTH unreachable across all 3 guards (bounded APB <=1056, 0-stall Flash W, healthy DDR4) |
| `SKU-AUD-00003` | `MODULE` | `BOUNDED_SLAVE_DEFENSIVE_WATCHDOG` | `axi_timeout_guard` | `FSM` | W_SYNTH / R_ACTIVE->R_SYNTH unreachable across all 3 guards (bounded APB <=1056, 0-stall Flash W, healthy DDR4) |
| `SKU-AUD-00004` | `MODULE` | `BOUNDED_SLAVE_DEFENSIVE_WATCHDOG` | `axi_timeout_guard` | `FSM` | W_SYNTH / R_ACTIVE->R_SYNTH unreachable across all 3 guards (bounded APB <=1056, 0-stall Flash W, healthy DDR4) |
| `SKU-AUD-00005` | `MODULE` | `BOUNDED_SLAVE_DEFENSIVE_WATCHDOG` | `axi_timeout_guard` | `FSM` | W_SYNTH / R_ACTIVE->R_SYNTH unreachable across all 3 guards (bounded APB <=1056, 0-stall Flash W, healthy DDR4) |
| `SKU-AUD-00001` | `MODULE` | `VCF_PROVEN_UNREACHABLE_INVARIANT` | `mips_mdu` | `FSM` | tb/formal/cov_unreachability_proofs.sv:70 fpv_mips_mdu_unreach.a_div_le_inv PROVEN |
| `SKU-AUD-00053` | `MODULE` | `VCF_PROVEN_UNREACHABLE_INVARIANT` | `mips_mdu` | `LINE` | tb/formal/cov_unreachability_proofs.sv:62-73 fpv_mips_mdu_unreach PROVEN |
| `SKU-AUD-00055` | `MODULE` | `VCF_PROVEN_UNREACHABLE_INVARIANT` | `mips_mdu` | `LINE` | tb/formal/cov_unreachability_proofs.sv:62-73 fpv_mips_mdu_unreach PROVEN |
| `SKU-AUD-00068` | `MODULE` | `VCF_PROVEN_UNREACHABLE_INVARIANT` | `mips_mdu` | `LINE` | tb/formal/cov_unreachability_proofs.sv:62-73 fpv_mips_mdu_unreach PROVEN |
| `SKU-AUD-00072` | `MODULE` | `DEFENSIVE_ENUM_DEFAULT_ARM` | `mips_mdu` | `LINE` | rtl/cpu/mips_mdu.v:527 unreachable default: on internal MDU state register |
| `SKU-AUD-00075` | `MODULE` | `DEFENSIVE_ENUM_DEFAULT_ARM` | `axi_timeout_guard` | `LINE` | rtl/axi/axi_timeout_guard.v:258 unreachable default: on internal r_state FSM |
| `SKU-AUD-00081` | `MODULE` | `DEFENSIVE_ENUM_DEFAULT_ARM` | `axi_timeout_guard` | `LINE` | rtl/axi/axi_timeout_guard.v:330 unreachable default: on internal w_state FSM |
| `SKU-AUD-00093` | `MODULE` | `DEFENSIVE_ENUM_DEFAULT_ARM` | `axi_sram` | `LINE` | rtl/perips/axi_sram.v:278 unreachable default: on internal 2-bit r_state (0..2 only) |
