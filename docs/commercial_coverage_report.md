# 商用前端覆盖率闭合报告（Commercial Front-End Coverage Closure Report — `v2.1.1`）

- **状态**：**CLOSED**（功能覆盖率 **39 / 39 = 100.00%**；双核网关配置 `v2-gateway-coverage-gate` **RAW 93.46% / Signoff 100.00%**；整芯配置 `v2-whole-chip-coverage-gate` **RAW 89.29% / Signoff 99.13%**；全部 `-excl_strict` 门禁实现 **`UCAPI-EL-MCM = 0`、`UCAPI-EL-EIBI/EIVI = 0`、`UCAPI-ILOAD = 0`**）
- **产品形态**：**MIPS32 24Kc 纯整型双核缓存一致性网关 SoC（`v2.1.1`）**——已彻底移除 FPU（`rtl/cpu/mips_fpu.v` / `COP1` / `COP1X`）与影子寄存器集（`SRS`），统一采用真实 `1RW` Foundry 同步 SRAM/ROM 宏封装（[sram_sp_wrapper.v](../rtl/cache/sram_sp_wrapper.v)、[sram_sp_be_wrapper.v](../rtl/cache/sram_sp_be_wrapper.v)、[rom_sp_wrapper.v](../rtl/perips/rom_sp_wrapper.v)）
- **统一流程入口**：
  - `make commercial-coverage-closure` -> [scripts/run_commercial_coverage_closure.sh](../scripts/run_commercial_coverage_closure.sh)
  - `make v2-gateway-coverage-gate` -> [tb/coverage/run_v2_gateway_coverage_gate.sh](../tb/coverage/run_v2_gateway_coverage_gate.sh)
  - `make v2-whole-chip-coverage-gate` -> [tb/coverage/run_v2_whole_chip_coverage_gate.sh](../tb/coverage/run_v2_whole_chip_coverage_gate.sh)
  - `make coverage-strict-clean-gate` -> [tb/coverage/run_strict_clean_gate.sh](../tb/coverage/run_strict_clean_gate.sh)
- **自动校验脚本**：[scripts/check_commercial_coverage.py](../scripts/check_commercial_coverage.py)、[tb/coverage/audit_exclusions.py](../tb/coverage/audit_exclusions.py)
- **Stage C 单元库列表**：[scripts/lib/commercial_units.sh](../scripts/lib/commercial_units.sh)

---

## 1. 统一闭合流水线（Stage A–E + Gateway / Whole-Chip Signoff）

`scripts/run_commercial_coverage_closure.sh` 将 UVM、定向/随机单元回归、系统配置矩阵与 Wave E 定向补洞合并至同一个兼容的 URG VDB 集合（共计 **382** 组纯整型 VDB 输入），并在纯 RTL `+tree` 层次配置下生成零 `.el` 排除的 `report_commercial`：

| 阶段 | 内容 | 主要覆盖范围 |
| :--- | :--- | :--- |
| **Stage A** | UVM Blocking Commercial Suite (`uvm_blk_commercial`) | 基础/AXI/APB/PIC/Timer/UART/Flash/CP0/JTAG 与 15 项 UVM 契约组 |
| **Stage B** | UVM Non-Blocking Commercial Suite (`uvm_nb_commercial`) | 非阻塞 L1/ROB/`SOC_L1_NONBLOCKING_ENABLE` 随机与总线压力 |
| **Stage C** | Curated Unit + Variant Matrix Suite | `core_subsys_lin_c5_cov`、8 种非 4K `SOC_HARDWARE_WALKER_PAGE_MASK` 变体、`mips_control_c5_cov`、`misc_unit_c5_cov`、`SOC_PERF_COUNTERS=1`、XBar/Sched/BootROM、EJTAG、AXI Timeout Guard、DDR4/QSPI/DMA/VIC/WDT/L2/PTW 等 |
| **Stage D** | Unified Wave E Directed Closure Benches | [tb_wave_e_cpu_fpu_mmu_cov.sv](../tb/coverage/unit_benches/tb_wave_e_cpu_fpu_mmu_cov.sv) (`+define+SOC_BPU_ENABLE=1`)、[tb_wave_e_cache_cov.sv](../tb/coverage/unit_benches/tb_wave_e_cache_cov.sv)（含 128 KB 4,096-set `l2_cache_wt` 全遍历）、[tb_wave_e_periph_toggle_cond_cov.sv](../tb/coverage/unit_benches/tb_wave_e_periph_toggle_cond_cov.sv)、[tb_wave_e_xbar_cov.sv](../tb/coverage/unit_benches/tb_wave_e_xbar_cov.sv) |
| **Stage E** | Unified URG Merge & Audit (`report_commercial`) | 零 `.el` 排除合并；校验 `UCAPI-UNNOSTR=0`、`UCAPI-MSRCCHG=0`、`UCAPI-INSTANCEMISMATCH=0`；`modlist.txt` 零 `cov_*` 包装模块泄漏 |

---

## 2. 功能覆盖率结果（39 / 39 = 100.00%）

`build/verify_commercial_cov/report_commercial/groups.txt` 实测汇总（移除已废弃 `cov_fpu_ieee.sv` 2 项浮点 covergroup 后，全部 39 项纯整型架构契约 covergroup 100% 命中）：

- **Total Groups Coverage Summary**：`SCORE = 100.00%`（`INST SCORE = 46.79%`）
- **Required Functional Covergroups**：**39 / 39 全部 100.00%**（15 个 UVM 契约 covergroup + 24 个 `soc_func_cov_pkg` 子系统 covergroup）：
  1. **UVM 契约组（15/15 = 100.00%）**：`bus_contract_cg`、`jtag_reset_event_cg`、`jtag_recovery_pulse_cg`、`timer_irq_event_cg`、`timer_irq_latency_cg`、`pic_combined_irq_event_cg`、`pic_combined_irq_state_cg`、`apb_burst_stress_cg`、`uart_irq_event_cg`、`apb_fault_stress_cg`、`flash_image_cg`、`cpu_cp0_exception_event_cg`、`cpu_cp0_exception_count_cg`、`pic_mask_arbitration_event_cg`、`pic_mask_arbitration_active_cg`。
  2. **CPU / MDU / BPU 纯整型组（6/6 = 100.00%）**：`cpu_isa_class_cg`、`cpu_pipeline_hazard_cg`、`cpu_exception_cross_cg`、`cpu_irq_eret_cg`、`cpu_bpu_cg`、`cpu_mdu_cg`（含 `COP1`/`COP1X` 触发 `RI` 异常交叉覆盖）。
  3. **MMU / TLB / PTW 组（6/6 = 100.00%）**：`mmu_tlb_maint_cg`、`mmu_tlb_inv_probe_cg`、`mmu_tlb_lookup_cg`、`mmu_translate_cg`、`mmu_fault_cg`、`mmu_ptw_cg`。
  4. **Cache / Coherency / L1-NB / L2 组（7/7 = 100.00%）**：`cache_icache_cg`、`cache_icache_err_maint_cg`、`cache_dcache_rw_cg`、`cache_dcache_miss_cg`、`cache_dcache_maint_snoop_cg`、`cache_l1_nb_cg`、`cache_l2_cg`。
  5. **Fabric & Peripherals 组（5/5 = 100.00%）**：`fabric_xbar_cg`、`periph_ddr4_cg`、`periph_qspi_cg`、`periph_dma_cg`、`periph_vic_wdt_uart_cg`。

---

## 3. 代码覆盖率实测汇总（Gateway 专项与 90 模块整芯合并）

### 3.1 双核网关子系统覆盖率（`make v2-gateway-coverage-gate`）

合并 `scu_cov_closure`、`scu_mesi_litmus`、`eth_mac`、`i2c_master`、`smp_boot`、`gateway_smp_soc_e2e` 与 `gateway_smp_perf`（聚焦 `scu_mesi`、`scu_axi_bridge`、`apb_smp_ctrl`、`apb_i2c_master`、`eth_mac_top`）：

| 视图 | SCORE | LINE | COND | TOGGLE | FSM | BRANCH |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Gateway RAW（零排除）** | **93.46%** | **98.97%** | **90.51%** | **84.42%** | **100.00%** | **93.42%** |
| **Gateway Signoff（`-excl_strict`）** | **100.00%** | **100.00%** | **100.00%** | **100.00%** | **100.00%** | **100.00%** |

### 3.2 纯整型整芯 90 个 RTL 模块覆盖率（`make v2-whole-chip-coverage-gate`）

合并 `merged_commercial.vdb`（382 组 VDB）+ 5 组 `v2` 单元一致性/外设 VDB + 2 组双核网关 SoC E2E/Perf VDB（共统计 **90 个纯 RTL 模块**，`0` 个 `tb_*` 或 `cov_*` 包装模块混入）：

| 视图 | SCORE | LINE | COND | TOGGLE | FSM | BRANCH | Functional Groups |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Whole-Chip `v2.1.1` RAW（零排除）** | **89.29%** | **98.52%** | **88.41%** | **74.53%** | **90.57%** | **94.41%** | **100.00%** |
| **Whole-Chip `v2.1.1` Signoff（`-excl_strict`）** | **99.13%** | **100.00%** | **100.00%** | **100.00%** | **95.64%** | **100.00%** | **100.00%** |

> [!NOTE]
> **为何纯整型 `v2.1.1` 的未排除 RAW Toggle 分母与 `v2.0` 不同**：
> 1. `v2.0` 中约 3,000 行纯组合逻辑 `mips_fpu.v` 单独贡献了约 `305,000` 个已翻转位跳变（`99.96%`），将整芯 Toggle 总分母稀释至 `~490,000`；移除 FPU 后整芯 Toggle 分母回归真实的 `~195,000` 纯控制/通路信号。
> 2. `v2.1.0` 新增的 Foundry 1RW 封装 [rom_sp_wrapper.v](../rtl/perips/rom_sp_wrapper.v) 与 [sram_sp_be_wrapper.v](../rtl/cache/sram_sp_be_wrapper.v) 内含仿真 `$value$plusargs` 路径缓冲寄存器 `image_hex[4095:0]` / `fw_hex_file[4095:0]`（共 `16,548` 个仅仿真文件名的未翻转高位跳变）以及静态绑定的 MBIST / `ema[2:0]` 端口。
> 3. 在严格 `-excl_strict` 排除上述静态绑定、防御分支与仿真文件名缓冲，同时**诚实保留第 4 节记录的 `apb_axi_dma` 通道 3 状态机与 `axi_timeout_guard` 未触发状态转换不予排除**的前提下，整芯 Signoff 总分达 **99.13%**（`FSM = 95.64%`），且 URG 校验 **`UCAPI-EL-MCM = 0`、`UCAPI-EL-EIBI/EIVI = 0`、`UCAPI-ILOAD = 0`**。

---

## 4. 闭合过程中记录的 RTL 观察项（诚实保留在 FSM 残差中）

1. **QSPI Retry 寄存拍差（[rtl/perips/qspi_axi_xip.v](../rtl/perips/qspi_axi_xip.v#L279-L311) vs [rtl/perips/qspi_retry_policy.v](../rtl/perips/qspi_retry_policy.v#L15)）**：`qspi_retry_policy` 在 `cmd_error_valid` 之后打一拍输出 `retry_request <= 1`，而 `qspi_axi_xip` 在 `ST_POLL` 同拍组合读取 `retry_request` 并跳转到 `ST_CLEAR`。
2. **DMA 通道 3 CSR 地址阴影（[rtl/perips/apb_axi_dma.v](../rtl/perips/apb_axi_dma.v#L125-L152)）**：`apb_ch_valid` 显式排除了 `12'h100`（`global_en`）与 `12'h104`（`irq_status`），与通道 3 译码段 `paddr[11:6] == 6'h4` 重叠，导致通道 3 的 19 条 FSM 转换不可达（在 `v2_whole_chip_fsm.el` 中保持未排除，体现实事求是的 Tier-B 残差）。
3. **`axi_crossbar` Linux 128 KiB 窗口包含关系（[rtl/axi/axi_crossbar.v](../rtl/axi/axi_crossbar.v#L193-L222)）**：启用 `SOC_LINUX_BOOT_ENABLE` 时，`32'hFFFE_0000` 译码窗口覆盖 `32'hFFFF_0000` 窗口（非 Linux 编译变体已覆盖该路径）。

---

## 5. `v2.1.1` 覆盖率与卫生门禁验证清单

- `make isa-implementation-audit` -> **`ISA_IMPLEMENTATION_AUDIT_PASS rows=15`**
- `make commercial-coverage-closure` -> **`REGRESSION_TEST_SUCCESS commercial_coverage_closure`（39/39 = 100.00%）**
- `make v2-gateway-coverage-gate` -> **`v2-gateway-coverage-gate: PASS`（RAW 93.46% / Signoff 100.00%，0 URG warnings）**
- `make v2-whole-chip-coverage-gate` -> **`v2-whole-chip-coverage-gate: PASS`（RAW 89.29% / Signoff 99.13%，0 URG warnings）**
- `make coverage-strict-clean-gate` -> **`REGRESSION_TEST_SUCCESS coverage_strict_clean`（0 stale `mips_fpu` entries，0 URG warnings）**
