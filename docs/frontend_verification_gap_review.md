# mips32-soc 前端 RTL 验证缺口评审（商用 SoC 视角）

> 评审对象：`signoff` / `master` @ `a30ac05`（基于冻结基线 `base` @ `b6081f6` / `frontend-baseline-20261129`，新增 SRAM Wrapper 抽取、FPU/DDR4 边界隔离与 `icache` parity `arvalid` 修复，2026-11-29）。
> 复核方法：静态检查仓库内容 + 本轮会话中实际跑过的门禁结果。**不是逐行 diff 评审。**
> 边界：下文凡标注"已通过"的门禁，均指本轮在最新 RTL 上实测通过的结果；其余长期项见 §0.3 与 §1–§5。

## 0. 现状评价

### 0.1 做得好的部分

- **QEMU 差分体系完整**：有 retire trace、IRQ/Count/Random/Cycle/UART 回放、严格 manifest。blocking 与 nonblocking 两种配置均已在最新 RTL 上完成 Linux 终端负载全量差分闭环（`65,203,337` / `66,781,996` 条指令、`0` mismatch，见 [functional_evidence_registry.md](functional_evidence_registry.md#L2-L5)）。
- 随机 ISG（[gen_random_mips_isa_test.py](../scripts/gen_random_mips_isa_test.py)）覆盖异常与 FPU；`tb/soc_test/fw/tests` 下 85 个固件用例、`tb/unit` 下 24 个目录；Makefile 中 `*-gate` 目标共 297 个。
- 证据纪律好：每项结论绑定 commit、命令、产物，并写明 non-claim。
- **本轮新增并已跑通的静态/形式化/覆盖率手段**：Verilator Lint（3/3）、SpyGlass `lint/lint_rtl`、RTL 卫生门禁、VC Formal（12/12 模块、`proven=133`、`covered=42`、`falsified=0`）、商用覆盖率从头全量闭合（`REUSE_EXISTING=0 make commercial-coverage-closure`，41/41 功能组 `100.00%`；77 个纯 RTL 模块 Raw `94.15%`、Tier-A 审计达标，见 [commercial_coverage_report.md](commercial_coverage_report.md)）。

### 0.2 验证新鲜度：最新 RTL 复跑收口情况

本轮先后做了 Lint 修复、JTAG CDC 重写、`reset_sync` 插入及 `axi_crossbar` `!rst_n` 门控修复。所有高优先复跑项均已在最新 RTL 上完成实测验证：

| 结果 | 最新状态 | 说明 |
|---|---|---|
| 商用覆盖率（Raw/Tier-A、41/41） | **已复跑通过**（最新 RTL） | `REUSE_EXISTING=0 make commercial-coverage-closure` 从头全量重跑通过（含 `reset_sync`/`sync_2ff` 与 `axi_crossbar` `!rst_n` 门控修复），77 个纯 RTL 模块、41/41 功能组 `100.00%` |
| VC Formal（FPV） | **已复跑通过**（最新 RTL） | `make vc-formal-gate`（`VCF_WORKERS=2`、`120S` + `sram_sp_wrapper_formal_stub` + `axi_crossbar` 无符号计数器收窄）实测通过：12/12 模块、`proven=171`、`covered=32`、`undetermined=6`（从原 60 条压至 6 条，证明率 **96.6%**，7/12 模块 0 undetermined）、`falsified=0` |
| Linux blocking/nonblocking 全量差分 | **已复跑通过**（最新 RTL） | 已在最新 RTL 上重跑 `qemu-system-linux-full-differential-gate`（Blocking `65,203,337` 条记录）与 `qemu-system-linux-full-differential-nonblocking-gate`（Nonblocking `66,781,996` 条记录），均 `0` mismatch、`LINUX_DIFFERENTIAL_MANIFEST_PASS`；独立多随机种子 FPU/ISG 差分可作为后续抽检 |
| `make frontend-baseline-gate` | **已整链跑通**（`PASS`） | 已在最新 RTL 上端到端单命令跑通全部 10 项基线门禁及 `check_commercial_coverage.py --require-100-groups` |

---

## 0.3 17 项缺口状态总表

| # | 项 | 状态 | 说明 |
|---|---|---|---|
| 1 | 静态验证（Lint/CDC/RDC/Formal） | 🟢 基本闭合（Lint/CDC/RDC 0 ERROR，Formal 96.6% proven） | SpyGlass `lint/lint_rtl`（**0 ERROR / 0 FATAL**，`CombLoop=0`、`InferLatch=0`、`ErrorAnalyzeBBox=0`、`UndrivenInTerm-ML=0`）、`cdc/cdc_verify_struct` + `cdc/cdc_verify`（均 **0 ERROR / 0 FATAL**）、`rdc/rdc_verify_struct`（**0 ERROR / 0 FATAL / 0 WARNING**）与 `jtag-cdc-sweep-gate`（15/15 PASS）均已闭合；VC Formal（12/12 模块、`VCF_WORKERS=2`/`120S`、`sram_sp_wrapper_formal_stub` 抽象与 `axi_crossbar` 计数器位宽收窄）实测 **`proven=171`、`covered=32`、`undetermined=6`（原 60→6，证明率 96.6%，`reset_sync`/`async_fifo`/`axi_sram`/`apb_vic`/`axi_id_tracker`/`mips_cp0`/`icache` 共 7 模块 0 undetermined）、`falsified=0`**（见 §1） |
| 2 | 覆盖率 | 🟢 已在最新 RTL 复跑闭合 | 见 §0.2、§2（41/41 功能组 `100.00%`，77 个纯 RTL 模块 Tier-A 达标） |
| 3 | 产品配置冻结 | 🟢 已冻结 3 档基线并建矩阵回归 | 已在 [product_config_matrix.md](product_config_matrix.md) 冻结 `P0_BASE` / `P1_MMU_BOOT` / `P2_HIGH_PERF_NB` 3 档纯综合产品配置（0 非产品开关），并落地 `make product-config-matrix-gate`（3/3 档位均通过 Verilator `-DSYNTHESIS` Lint、VCS `soc_chip_top` 纯综合 `TFIPC=0` 与全片功能启动冒烟） |
| 4 | `initial` / X-prop | 🟢 已完成 | 可综合 RTL 0 `initial` 块（`rtl-lint-hygiene-gate` 强制门禁，原 `axi_boot_rom`/`axi_ddr4_controller` 豁免已关闭）；L2 WB/NB 已落地 `por_n` 冷启动硬件失效 FSM 与 `rst_n` 热复位保留；新增 `make xprop-gate`（6/6 套件含全芯片 `soc_smoke_xprop` 在 VCS `-xprop=tmerge +vcs+initreg+random` 多初始化模式通过）及冷/热/在途/初始化中复位全组合测试（见 §4） |
| 5 | 存储通路行为模型 | 🟡 前端可控部分（WP1–WP6）已完成；签核待外部 IP | S0 Boot SRAM（128 KB `axi_sram` + `sram_sp_be_wrapper`）、S4 Boot ROM（`axi_boot_rom` + `rom_sp_wrapper`）、S3 纯可综合 DDR4 DFI 4.0 子系统（`rtl/ddr/` + `tb/models/{dfi_phy_stub,ddr4_dram_behavioral}.sv`）、S2 Flash 模型综合隔离、纯可综合芯片顶层 `soc_chip_top` + `filelists/synth.f`（96 文件、0 行为模型、`SPYGLASS_TOP=soc_chip_top` Lint/CDC/RDC 均 0 ERROR、`stop` 仅含 5 个工艺宏/PHY wrapper）及 WP6 全套专项门禁（`ddr-dfi-protocol-gate`、`ddr4-jedec-timing-gate`、`ddr4-ecc-inject-gate`、`ddr4-memtest-gate`、`xprop-gate`）已全部实测通过；剩余外部签核依赖为厂商 DDR4 PHY IP / Micron DRAM 模型 / 晶圆厂 SRAM/ROM Compiler（见 [memory_path_productization_plan.md](memory_path_productization_plan.md) §6） |
| 6 | ISA 合规 / 长程 cosim | 🟢 已落地基线（待夜间跑满 1e9） | 新增 MIPS32 R2 架构合规套件（[mips32_r2_compliance](../tb/soc_test/fw/tests/mips32_r2_compliance/main.c)，10/10 组 PASS）与多种子随机 ISG-QEMU 差分门禁 `make isa-compliance-cosim-gate`（实测 5 种子 3,532 条指令 0 mismatch；支持夜间长程参数扩展） |
| 7 | 多核一致性 | 🔴 未开始 | 依赖产品拍板 |
| 8 | UVM 外设 agent / RAL | 🟢 基本完成 | 已落地 UVM RAL（[soc_ral_block.sv](../tb/uvm_tb/ral/soc_ral_block.sv) + [axi_ral_adapter.sv](../tb/uvm_tb/ral/axi_ral_adapter.sv)，覆盖 Timer/GPIO/DMA/VIC/QSPI/WDT/Boot Status）、4 类外设 Agent（APB/GPIO/JTAG/QSPI）与 [soc_peripheral_scoreboard.sv](../tb/uvm_tb/env/soc_peripheral_scoreboard.sv)；`make uvm-ral-periph-gate`（`uvm_reg_hw_reset_seq`、`uvm_reg_bit_bash_seq`、RO/WO/W1C 策略及 GPIO 主动回环）实测 0 error/0 warning（UART/DDR 物理级 Agent 待对应接口产品化后补齐） |
| 9 | EJTAG / 调试架构 | 🟢 CPU 流水线端到端闭环（TAP/OpenOCD 待产品拍板） | 纯可综合 MIPS32 EJTAG 4.10 调试单元 [mips_ejtag_unit.v](../rtl/cpu/mips_ejtag_unit.v) 已接入 `mips_control`/`mips_cp0`/`mips_cpu` 流水线（`+define+SOC_EJTAG_ENABLE=1` 开启 `Config1.EP=1`、`Debug`/`DEPC`/`DESAVE`、`SDBBP`/`DERET`、单步 `SSt`/`DSS`、2×IBP/2×DBP、`DINT`）；`make ejtag-debug-gate`（单元 8/8 + 全片 CPU 固件 [ejtag_debug_e2e](../tb/soc_test/fw/tests/ejtag_debug_e2e/main.c) 实跑 `EP=1 → SDBBP → 0x0480 Debug Handler → DESAVE → SSt → DERET → DSS → DERET`）与 `soc_chip_top` SpyGlass Lint（0 ERROR）全过；外部 OpenOCD/dmseg TAP 桥接待产品确认 |
| 10 | RAS / 故障注入 | 🟢 已完成（9/9 RAS 矩阵门禁） | 新增统一门禁 `make ras-fault-injection-gate`（[run_ras_fault_injection_gate.sh](../scripts/run_ras_fault_injection_gate.sh)），9/9 全片 RAS 支柱实测通过：DDR4 SBE/DBE ECC + AXI `SLVERR` + Fatal 隔离、`ecc_secded_32` 编解码、L1 D$ parity 注入、CPU `CacheErr`/I$ 错误恢复、DMA/S0 AXI `SLVERR` 传播、QSPI 错误分类与超时守卫、WDT 在途 DMA 复位及产品启动失败 WDT 恢复 |
| 11 | 多时钟/低功耗 | 🟡 多域时钟/ICG 控制子系统已落地（UPF/电源域待产品拍板） | 已新增纯可综合多域时钟/复位/门控控制器 [soc_clk_rst_ctrl.v](../rtl/clock/soc_clk_rst_ctrl.v)（集成 `pll_wrapper`、`reset_agg`、3 域 AASD `reset_sync`、4 路寄存器使能 `clkgate_icg` + DFT `scan_en` 旁路）；`make clk-rst-lp-gate`（PLL 锁定门控、异步 `async_fifo`/`pulse_sync`/`handshake_sync` 跨时钟域、动态 ICG 0 glitch、WDT 域隔离）与 SpyGlass Lint（0 ERROR）PASS；UPF 电源域待后端工艺与产品规格确定 |
| 12 | AXI 合规 | 🟢 自研检查器与负例自检闭合 | [axi_protocol_checker.sv](../tb/uvm_tb/checkers/axi_protocol_checker.sv) 已补齐多 outstanding 上限与 EXOKAY 排他性规则，并新增 13/13 正负例自检门禁 `make axi-checker-selftest-gate`（PASS）；商用 VIP 仍为可选 |
| 13 | 性能 | 🟢 基线已建档 | Dhrystone/CoreMark 与新增 STREAM（Copy/Scale/Add/Triad）+ `memcpy` 门禁 `make perf-stream-memcpy-gate`（5/5 核 PASS，含 I$/D$/BPU 计数器与 100 MHz 带宽基线）均已建档 |
| 14 | 外设范围 | 🔴 待产品拍板 | |
| 15 | 回归基础设施 | 🟢 已落地 | 已新增 CI 工作流（[.github/workflows/frontend-ci.yml](../.github/workflows/frontend-ci.yml)）、多种子夜间回归与看板脚本（[run_nightly_regression.sh](../scripts/run_nightly_regression.sh)）及 `vplan ↔ gate/fw` 自动追溯门禁 `make vplan-traceability-gate`（13/13 PASS） |
| 16 | 文档口径 | 🟢 已完成（`frontend-signoff-v1.0`） | [RELEASE_BASELINE.md](RELEASE_BASELINE.md) 已更新并绑定至冻结发布标签 `frontend-signoff-v1.0`（含 18/18 vPlan 实测结果、3 档冻结配置、纯综合 `filelists/synth.f` 清单与外部依赖边界） |
| 17 | 产品 RTL 卫生 | 🟢 已完成 | 调试/注错宏、零 `initial`、零 `TB_*` 测试宏（原 `apb_uart_16550.v` 中的 `TB_LINUX_DIFF_UART_TIMING` 已迁至 `soc_config.vh` `ifndef SYNTHESIS` 非产品仿真兼容层）与 `filelists/synth.f` 纯净度均已纳入 `rtl-lint-hygiene-gate` 强门禁（见 §1.4） |

---

## P0 — 不补就不能宣称商用前端签核

### 1. 静态验证

| 项 | 现状 | 证据 |
|---|---|---|
| Lint | `rtl-lint-hygiene-gate`、`verilator-lint-gate`（3/3，0 error/latch/multidrive）、`spyglass-lint-gate`（**0 ERROR / 0 FATAL**，fail-closed）已闭合 | [Makefile](../Makefile)、`build/spyglass/lint/lint_summary.rpt` |
| CDC/RDC | `make spyglass-cdc-gate`（`cdc/cdc_verify_struct` + `cdc/cdc_verify`）与 `make spyglass-rdc-gate`（`rdc/rdc_verify_struct`，`report_all_reset_cross no`）均达到 **0 ERROR / 0 FATAL**（fail-closed）；`make jtag-cdc-sweep-gate`（15/15 频比/相位/异步复位动态扫频）PASS；全部 warning 与口径已在 [cdc_waivers.md](cdc_waivers.md) 完成工程审签 | `build/spyglass/cdc/cdc_summary.rpt`、`build/spyglass/cdc/cdc_verify_summary.rpt`、`build/spyglass/rdc/rdc_summary.rpt`、[cdc_waivers.md](cdc_waivers.md) |
| Formal | `make vc-formal-gate`（VC Formal FPV，`VCF_WORKERS=2`、`120S`，`proven=171`、`covered=32`、`undetermined=6`、`falsified=0`，证明率 **96.6%**）；`icache` 3/3、`axi_crossbar` 47/48、`dcache` 8/9 均已证明 | `build/vc_formal/vc_formal_report.md` |

#### 1.1 本轮已修复的 CDC/复位问题（RTL 侧）

- **JTAG `tck` ↔ `clk`**：[jtag_debug_top.v](../rtl/perips/jtag_debug_top.v) 改用 `sync_2ff` 双向 toggle 握手 + 纯 `cmd_req_pulse` 使能门控的 DMUX 锁存级（消除 3 条 `Ac_unsync02`）。
- **SoC 与 JTAG 独立复位同步**：[mips_soc_impl.v](../rtl/mips_soc_impl.v) 例化 3 级 `clk` 域 `reset_sync` 生成 `soc_rst_n`；[soc_debug_subsystem.v](../rtl/soc_debug_subsystem.v) 从顶层原始 `rst_n` 例化 2 级 `tck` 域 `reset_sync` 生成 `tck_rst_n`（消除 `Reset_sync02`）。
- **复位锁存器与衍生时钟误报清零**：[mips_cp0.v](../rtl/cpu/mips_cp0.v) 与 [mips_page_table_walker.v](../rtl/cpu/mips_page_table_walker.v) 的 5 处复位锁存器已全部清零，同步消除了 `Clock_converge01`（1 条）与 `Clock_info05c`（23 条）。

#### 1.2 本轮复核发现的遗留风险

1. **动态 CDC 与 `NULL`-reset RDC 边界**：`cdc/cdc_verify_struct`、`cdc/cdc_verify`、`rdc/rdc_verify_struct` 均已实现 **0 ERROR / 0 FATAL**，且 `make jtag-cdc-sweep-gate` 已覆盖 `10:1` / `7:3` / `13:5` / `3:1` / `2.1:1` 共 15 组异步频比、相位偏移与传输中异步复位恢复（15/15 PASS）；若后续产品需要多主复位或 `report_all_reset_cross yes` 全展开签核，需为无复位外设 FIFO/数据寄存器补齐复位或使能隔离。
2. **JTAG 握手无 overrun 保护**：请求侧没有 busy/ack 反压。若两次 `UPDATE_DR` 的间隔短于约 3 个 `clk` 周期（即 `tck` 过快），第二次 toggle 会被吞掉。需要在文档中明确 `f_tck` 与 `f_clk` 的比例约束，并补扫频测试。
3. **复位域仍不统一**：`u_peripheral_subsystem` 的 `.rst_n` 仍直接接原始 `rst_n`，其余子系统接 `soc_rst_n`；`wdt_reset` 仍经组合逻辑（`rst_n & ~wdt_reset`）进入 `reset_sync` 的异步端。需评估 WDT 复位对外设子系统的覆盖是否符合预期，并补复位释放时序测试。
4. **`rtl/clock/` 库大部分未使用**：10 个模块中，当前只有 `sync_2ff`（`jtag_debug_top`）与 `reset_sync`（`mips_soc_impl`）被 SoC 例化；`async_fifo`、`gray_counter`、`handshake_sync`、`pulse_sync`、`mux_sync`、`reset_agg`、`clkgate_icg`、`pll_wrapper` 均无外部实例。它们虽有 Formal 或单元验证，但没有集成验证。

#### 1.3 SpyGlass Lint 的盲区与未清项（以 `lint_summary.rpt` 为准）

- **核心模块黑盒盲区已清零（`ErrorAnalyzeBBox = 0`）**：`icache`、`dcache`、`l2_cache_wt`、`cpu_scheduler` 的大存储阵列已抽离为独立可替换的 SRAM 包装模块（[sram_sp_wrapper.v](../rtl/cache/sram_sp_wrapper.v)、[sram_async_rd_wrapper.v](../rtl/cache/sram_async_rd_wrapper.v)），控制逻辑已 100% 纳入 SpyGlass Lint 与 CDC 检查。
- **FPU 产品边界已隔离**：[mips_cpu.v](../rtl/cpu/mips_cpu.v) 中 `mips_fpu` 已按 `` `SOC_FPU_ENABLE != 0 `` 条件例化，默认产品配置（`SOC_FPU_ENABLE=0`）不再例化含 `$shortrealtobits` 的仿真级模型（`ELAB_6312 = 0`）；若未来产品启用 FPU，仍需替换为可综合的 IEEE-754 硬件实现。
- **DDR4 控制器与行为存储已解耦**：[axi_ddr4_controller.v](../rtl/perips/axi_ddr4_controller.v) 内部大数组已剥离为独立的仿真后备存储 [ddr4_backing_mem_behavioral.v](../rtl/perips/ddr4_backing_mem_behavioral.v)（`SYNTH_5281 = 0`），控制器 FSM/ECC 逻辑现已 100% 通过 SpyGlass Lint/CDC（外部 DRAM 仍为行为模型，见 §5）。
- **`UndrivenInTerm-ML` 与 `W123` 已清零（0 条）**：`mips_cpu.v` 的 `g_legacy_rob` 分支已补齐 `rob_busy = 1'b0`、`rob_retire_tag = 2'd0` 显式 tie-off。
- **`InferLatch` 已清零（0 条）**：`mips_cp0.v`（`cp0_status`/`cp0_cause` 保留位、`cp0_srs_map`）与 `mips_page_table_walker.v`（`pte_update_addr`/`pte_update_data`）的 5 处复位锁存器已全部改为同步绑零。
- **`CombLoop` 已清零（204 → 0 条，全片 Lint 0 ERROR / 0 FATAL）**：
  - 将 `mips_if_stage` 的非异常 `next_pc_normal` 与中断向量旁路（`if_vaddr_pre_irq` / `irq_vec_pa`）解耦，并将 `ex_mdu_issue_valid` 的 flush 门控收窄为 `sync_exception_flush`（异步中断仍由 `u_mips_ex_stage.flush` 取消 MDU），彻底消除 `u_mmu_i → if_fault_req → interrupt_accept → exception_flush → u_mmu_i` 组合反馈环。
  - 将 `fw_wb_we_selected` 改用 `wb_rf_we || fpu_gpr_bypass_valid` 并在 `mips_id_stage` 中关闭 `mips_regfile` 冗余内部旁路（`INTERNAL_BYPASS(0)`），彻底消除 `rf_we_selected → u_mips_id_stage → stall_req_id / br_taken` 组合反馈环。

#### 1.4 产品 RTL 卫生（🟢 已闭环）

- 原位于 [apb_uart_16550.v](../rtl/perips/apb_uart_16550.v#L467) 中的测试平台命名宏 `TB_LINUX_DIFF_UART_TIMING` 已移除并迁至 [soc_config.vh](../rtl/include/soc_config.vh) 的 `` `ifndef SYNTHESIS `` 非产品仿真兼容层（映射为 `SOC_SIM_UART_INSTANT_TX_EMPTY`，综合视图下完全剥离）；[run_rtl_synth_hygiene_audit.sh](../tb/unit/run_rtl_synth_hygiene_audit.sh) 已新增强制检查，禁止任何 `TB_*` 宏出现在可综合 `rtl/**/*.v` 中。

**需要补的**：

- 若后续产品拆分独立复位域，需按 [cdc_waivers.md](cdc_waivers.md) 中的 `R-RDC-01` 要求重跑扩展 SGDC 下的 RDC。
- 若未来产品启用 FPU（`SOC_FPU_ENABLE=1`），需将 `mips_fpu` 替换为可综合的 IEEE-754 硬件实现。
- Formal：fabric 仲裁 liveness 与无死锁、异常优先级、L1/L2 MSHR 计数不变量（至少 bounded）、ROB/nonblocking ID 保序；放宽 VC Formal 时间窗并补辅助不变式。

### 2. 覆盖率

- 历史基线快照（`urgReport/dashboard.html`，2026-11-24，349 个 test 合并）为 Score 38.83 / Line 41.06 / Cond 32.45 / **Toggle 10.78 / FSM 17.93** / Branch 30.73。
- **功能覆盖**：当前仓库共 41 个 `covergroup`（15 项 UVM 契约 + 26 项 `soc_func_cov_pkg`），覆盖 CPU、MMU/TLB、Cache、FPU、Fabric/DDR4/QSPI/DMA/VIC/WDT/UART；早期评审中"完全没有功能覆盖"的各维度已补齐。
- **代码覆盖（Tier-A 审计口径，77 个纯 RTL 模块）**：Line 100.00% / FSM 100.00% / Branch 99.97% / Toggle 98.04% / Cond 97.25%；Raw 总分 94.15%（Line 98.75% / Cond 92.84% / Toggle 93.95% / FSM 90.24% / Branch 94.96%）。已在最新 RTL 上通过 `REUSE_EXISTING=0 make commercial-coverage-closure` 从头全量复跑通过。
- **口径说明（必须保留）**：Tier-A 是"数学/结构不可达"的人工审计分类，**不等同于**零排除的 Raw 覆盖率；Cond 仍有 447 项、Toggle 仍有 9,224 项 Tier-B 残差，Raw 总分只有 94.15%。对外宣称"商用门槛"时必须同时给出两组数字。
- 模块级 Raw 仍偏低的有：`qspi_axi_xip`、`mips_soc_impl`、`axi_ddr4_controller`、`apb_axi_dma`、`mips_mmu`（Branch 58.73%）、`l1_cache_nb_cpu_axi`。
- 现行签核阈值只有 Score ≥ 75 / Toggle ≥ 60 / FSM ≥ 85（[signoff_criteria.md](signoff_criteria.md)），商用阈值另立于 [commercial_coverage_report.md](commercial_coverage_report.md)，两套口径并存，需在签核文档中明确以哪套为准。
- **随机回归基本是单种子**：[run_real_coverage_closure.sh](../scripts/run_real_coverage_closure.sh) 多数用例固定 `+ntb_random_seed=1`（仅 `soc_bus_stress_test` 使用变量种子）。
- 覆盖闭合过程中暴露的 4 项 RTL 观察点（`qspi_axi_xip` retry 拍差、`apb_axi_dma` ch3 CSR 地址阴影、`mips_cpu` 非阻塞延迟槽 stall 下 `id_bd_r` 竞争、`axi_crossbar` Linux 128 KiB 窗口包含关系）尚未做 RTL 决策，详见 [commercial_coverage_report.md](commercial_coverage_report.md#L76-L83)。

### 3. "被验证的配置"不等于"产品配置"

- `rtl` 中仍有大量编译期开关，部分会改变 CPU/CP0/MMU/crossbar 的架构行为，如 `SOC_LINUX_BOOT_ENABLE`（7 处 `ifdef`，6 个文件）、`SOC_LINUX_GUEST_ENABLE`、`SOC_DELAY_SLOT_ROLLBACK_ENABLE`、`SOC_DISABLE_LINUX_IRQ_RESTART_HAZARD`。
- 默认配置：`SOC_LINUX_BOOT_ENABLE=0`、`SOC_FPU_ENABLE=0`、`SOC_PRODUCT_BOOT_ENABLE=0`，nonblocking cache/CPU 与 L2 WB 需手动 opt-in（[soc_config.vh](../rtl/include/soc_config.vh#L78-L117)）。Linux 闭环是在另一套 define 组合下取得的。
- **进展（🟢 已冻结并建矩阵门禁）**：已在 [product_config_matrix.md](product_config_matrix.md) 冻结 `P0_BASE` / `P1_MMU_BOOT` / `P2_HIGH_PERF_NB` 3 档产品配置（零非产品开关），并落地 `make product-config-matrix-gate`（3/3 档位均通过 `soc_chip_top` + `filelists/synth.f` Verilator Lint、VCS 纯综合编译 `TFIPC=0` 与全片启动冒烟）；`SOC_DELAY_SLOT_ROLLBACK_ENABLE`、`SOC_DISABLE_LINUX_IRQ_RESTART_HAZARD` 明确归为非产品 Linux 带载开关、禁止进入产品配置。

### 4. 仿真专用初始化语义混在可综合 RTL 里（🟢 已完成）

已按业界标准完成可综合 RTL 的 `initial` 块清理、冷/热复位分离与硬件初始化 FSM 落地，并新增 VCS `-xprop` + 随机初始化门禁：

| 文件 | 整改内容 | 状态 |
|---|---|---|
| [l2_cache_caching.v](../rtl/cache/l2_cache_caching.v)、[l2_cache_nb.v](../rtl/cache/l2_cache_nb.v) | 移除 `initial` 块；新增 `por_n` 冷复位驱动的硬件自动失效 FSM（1 set/cycle 清零 `valid_ram`/`dirty_ram`/`plru_ram`，初始化期间反压 AXI 请求并门控 `snoop_hit`），保留 `rst_n` 热复位对脏行的保持语义；SoC 顶层 [mips_soc_impl.v](../rtl/mips_soc_impl.v) 新增独立 3 级 `u_soc_por_sync` 接入 [soc_memory_subsystem.v](../rtl/soc_memory_subsystem.v) 与 [l2_cache.v](../rtl/cache/l2_cache.v) | ✅ 已闭环 |
| [l2_cache_wt.v](../rtl/cache/l2_cache_wt.v)、[sram_async_rd_wrapper.v](../rtl/cache/sram_async_rd_wrapper.v) | 移除冗余 `initial` 清零块，关闭 `INIT_ZERO` | ✅ 已闭环 |
| [axi_sram.v](../rtl/perips/axi_sram.v) | 移除 `initial` 阵列清零块（真实 SRAM 上电未知，写后读经 X-prop 验证） | ✅ 已闭环 |
| [axi_boot_rom.v](../rtl/perips/axi_boot_rom.v)、[rom_sp_wrapper.v](../rtl/perips/rom_sp_wrapper.v) | 将 mask-ROM 存储阵列与 `$readmemh`/`+BOOT_ROM_HEX` 剥离至独立可替换包装模块（`ifndef SYNTHESIS`）；SpyGlass Lint/CDC/RDC 现已 100% 覆盖 `axi_boot_rom` 控制器逻辑 | ✅ 已闭环 |
| [dcache.v](../rtl/cache/dcache.v#L255) | trace 变量初始化位于 `DCACHE_ARRAY_TRACE` 保护内，已被卫生门禁与 `-DSYNTHESIS` 剥离校验覆盖 | ✅ 已闭环 |

- **已落地门禁与实测证据**：
  - `make rtl-lint-hygiene-gate`：已关闭 `axi_boot_rom`/`axi_ddr4_controller` 豁免，新增可综合 RTL **0 `initial` 块**静态扫描门禁（PASS，0 TFIPC warning）。
  - `make xprop-gate`（[run_xprop_gate.sh](../scripts/run_xprop_gate.sh)，已接入 `frontend-baseline-gate`）：在 VCS `-xprop=tmerge +vcs+initreg+random` 及多运行时初始化模式（`0`、`1`、随机种子 `12345`/`67890`）下，6/6 套件全部通过——含冷/热/在途/初始化中复位全组合测试（[tb_reset_combinations.sv](../tb/unit/reset/tb_reset_combinations.sv)）、`l2_wt_xprop`、`icache_xprop`、`dcache_xprop`、`boot_rom_xprop` 及全芯片 `soc_smoke_xprop`。
  - 全量静态/单元复核：`make rtl-frontend-compile`（8/8）、`make verilator-lint-gate`（3/3）、`make spyglass-lint-gate`、`make spyglass-cdc-gate`（0 CDC ERROR）、`make dut-block-unit-gate`（10/10）均通过。

### 5. 存储通路仍是行为模型

- 产品 `soc_memory_subsystem` 的后端存储是 `axi_ddr_model`（行为模型）；`soc_top` 没有任何 DDR 管脚（端口只有 `clk`、`rst_n`、GPIO、UART、SPI/QSPI、JTAG）。DDR4 控制器配的是 `ddr4_phy_behavioral`：没有 DFI 接口、没有 JEDEC 合规的 DRAM 模型、也没有 timing SVA（tRCD/tRP/tRAS/tFAW/tREFI……）。
- checklist D.3 全部未勾，`DDR4_ENTRY_READY` 未置位；`make ddr-contract-entry-audit` 的结论是"BLOCKED（预期）"，外部输入（PHY/IP、DRAM 型号、板级时序）缺失。
- **整改方案**：见 [memory_path_productization_plan.md](memory_path_productization_plan.md)（WP1–WP6 前端可独立完成；PHY/器件签核依赖外部输入）。

---

## P1 — 商用产品通常要求的验证项

| # | 缺口 | 现状 / 证据 | 需要补的 |
|---|---|---|---|
| 6 | ISA 合规与长程 cosim（🟢 已落地基线） | 新增 MIPS32 R2 合规套件（[mips32_r2_compliance](../tb/soc_test/fw/tests/mips32_r2_compliance/main.c)，10/10 组含特权 CP0/精确异常/LL-SC/未对齐/R2 位域指令 PASS）与多种子 ISG-QEMU 门禁 `make isa-compliance-cosim-gate`（5 种子 3,532 条指令 0 mismatch） | 在夜间 CI 中放宽 `SEEDS`/`INSN_COUNT` 并叠加多 Linux 负载跑满 ≥1e9 条指令 |
| 7 | 多核一致性 | 有 `dual_core_axi_subsystem`、IPI、TLB shootdown 切片；MESI/directory 标为 deferred | 若双核进产品：一致性随机测试、litmus（MP/SB/LB）、LL/SC 跨核竞争、snoop × eviction |
| 8 | UVM 外设 Agent 与 RAL（🟢 基本完成） | 已在 `tb/uvm_tb/ral/` 落地 `uvm_reg` RAL（7 大 APB 外设、`axi_ral_adapter`），在 `tb/uvm_tb/agents/` 新增 APB/GPIO/JTAG/QSPI Agent 及 `soc_peripheral_scoreboard`；`make uvm-ral-periph-gate` 实测通过（`uvm_reg_hw_reset_seq` 34 寄存器、`uvm_reg_bit_bash_seq` 33 寄存器、RO/WO/W1C 策略、GPIO 主动回环，`apb_wr=1670`/`apb_rd=1669`/`gpio_out_checks=80`，0 error） | 后续随 UART 物理管脚与 DDR4 DFI 产品化补齐 UART/DDR Agent |
| 9 | 调试架构（🟢 CPU 流水线端到端闭环） | [mips_ejtag_unit.v](../rtl/cpu/mips_ejtag_unit.v) 已接入 `mips_control`/`mips_cp0`/`mips_cpu`（`+define+SOC_EJTAG_ENABLE=1`）；`make ejtag-debug-gate` 实测通过单元 8/8 + 全片 CPU 固件 [ejtag_debug_e2e](../tb/soc_test/fw/tests/ejtag_debug_e2e/main.c)（`EP=1 → SDBBP → 0x0480 Debug Handler → DESAVE → SSt → DERET → DSS → DERET`），且 `soc_chip_top` SpyGlass Lint 0 ERROR | 若产品要求直连 OpenOCD/GDB，后续再补充 JTAG TAP `EJTAGBOOT`/dmseg 外部桥接 |
| 10 | RAS / 故障注入（🟢 已完成） | 新增 `make ras-fault-injection-gate`（9/9 支柱实测 PASS）：覆盖 DDR4 SECDED SBE/DBE + AXI `SLVERR` + Fatal 隔离、L1 D$/I$ parity 与 `CacheErr` 恢复、DMA/S0 AXI `SLVERR` 传播、QSPI 错误分类/超时守卫、WDT 在途 DMA 复位与产品启动失败 WDT 恢复，并叠加 `make xprop-gate` 复位全组合验证 | 后续若产品在片上 SRAM（S0/L2）增加独立硬件 ECC，按同模板追加注入用例 |
| 11 | 时钟/复位/低功耗（🟡 子系统与门禁已落地） | 已新增 [soc_clk_rst_ctrl.v](../rtl/clock/soc_clk_rst_ctrl.v)（集成 `pll_wrapper` + `reset_agg` + 3 域 `reset_sync` + 4 路 `clkgate_icg`），`make clk-rst-lp-gate`（PLL 锁定门控、异步 `async_fifo`/`pulse_sync`/`handshake_sync` 跨时钟域、动态 ICG 0 glitch、DFT `scan_en`、WDT 域隔离）与 SpyGlass Lint（0 ERROR）PASS | 若产品切多时钟/电源域，需在 `soc_chip_top` 顶层接入多域时钟与 UPF power-aware 仿真 |
| 12 | AXI 合规（🟢 自检闭合） | [axi_protocol_checker.sv](../tb/uvm_tb/checkers/axi_protocol_checker.sv) 已扩展保留 burst、位宽越界、WRAP 长度/对齐、INCR 跨 4KB、多 outstanding 上限与 EXOKAY 排他性规则；新增 [tb_axi_protocol_checker_neg.sv](../tb/unit/axi_checker/tb_axi_protocol_checker_neg.sv) 与 `make axi-checker-selftest-gate`（13/13 正负例 PASS） | 若流片要求第三方认证可再接入商用 VIP |

## P2 — 签核闭环和工程化

13. **性能验证（🟢 基线已建档）**：`make perf-benchmark-baseline-gate`（Dhrystone 2.1 100 runs `96,046` cycles ≈ `0.593 DMIPS/MHz`；CoreMark `ITERATIONS=1` `572,591` ticks ≈ `1.746 CoreMark/MHz`）与新增 `make perf-stream-memcpy-gate`（[stream_memcpy](../tb/soc_test/fw/tests/stream_memcpy/main.c)，实测 Copy `85.0 MB/s`、Scale `70.4 MB/s`、Add `89.6 MB/s`、Triad `68.9 MB/s`、`memcpy` `86.2 MB/s` @100MHz 及 I$/D$/BPU 硬件计数）均已实测通过并生成报告。
14. **外设范围**：I2C、SPI master、SD/eMMC、Ethernet、USB、PWM、RTC、eFuse/OTP、secure boot、GPIO 边沿中断目前都没有 RTL，需产品定义后再进入 vPlan。
15. **回归基础设施（🟢 已落地）**：已新增 GitHub Actions CI 工作流（[.github/workflows/frontend-ci.yml](../.github/workflows/frontend-ci.yml)，含 PR 快速门禁与夜间回归）、多种子夜间回归编排与 JSON/Markdown 看板（[run_nightly_regression.sh](../scripts/run_nightly_regression.sh)）及 `vplan ↔ Makefile/FW` 自动追溯门禁 `make vplan-traceability-gate`（[check_vplan_traceability.py](../scripts/check_vplan_traceability.py)，13/13 PASS）。
16. **文档口径（🟢 已完成）**：[RELEASE_BASELINE.md](RELEASE_BASELINE.md) 已绑定至正式冻结标签 **`frontend-signoff-v1.0`**（汇总 18/18 vPlan 门禁实测结果、3 档冻结配置、98 文件纯综合 `filelists/synth.f` 清单及外部 IP/产品范围边界）；[coverage_plan.md](coverage_plan.md)、[signoff_criteria.md](signoff_criteria.md)、[frontend_signoff_checklist.md](frontend_signoff_checklist.md)、[vplan.md](vplan.md) 已对齐，临时文档已归档至 `docs/tmp/` 与 `docs/archive/`。
17. **产品 RTL 卫生（🟢 已完成）**：`DCACHE_ARRAY_TRACE`、`L1_NB_DEBUG`、`ROB_FIFO_DEBUG`、`DEBUG_DIRECT_JAL`、`DEBUG_BRANCH_LIKELY` 已受 `ifdef` 隔离，`SOC_AXI_RESP_ERROR_INJECT_*` 默认值为 `0`，可综合 RTL 强制 0 `initial` 块与 0 `TB_*` 宏（原 `TB_LINUX_DIFF_UART_TIMING` 已隔离于 `soc_config.vh` `` `ifndef SYNTHESIS `` 兼容层），并由 [run_rtl_synth_hygiene_audit.sh](../tb/unit/run_rtl_synth_hygiene_audit.sh)（`make rtl-lint-hygiene-gate`）做静态、`filelists/synth.f` 纯净度与 `-DSYNTHESIS` 预处理强门禁校验。

---

## 建议的收敛顺序

```mermaid
flowchart LR
  A["Signoff 阶段进展（a30ac05）<br/>0 BBox / 0 CDC Err / 0 Latch"] --> B["JTAG 扫频 / 复位释放测试<br/>RDC 进阶签核"]
  B --> C["清未驱动信号 / CombLoop 评估<br/>FPU/DDR4 产品边界拍板"]
  C --> D["清 initial + X-prop 回归"]
  D --> E["冻结产品配置<br/>+ 配置矩阵回归"]
  E --> F["多种子回归 + RAL<br/>放宽 Formal 时间窗"]
  F --> G["ISA compliance + 1e9 cosim"]
  G --> H["DDR 真实模型 / EJTAG / RAS / FPU 可综合化<br/>（按产品范围）"]
  H --> I["Gate F 签核 + Release 包"]
```

> [!IMPORTANT]
> §0.2 的核心复跑项（41/41 商用覆盖率、VC Formal 12/12、`frontend-baseline-gate` 整链、Blocking 与 Nonblocking 两路 Linux 全量差分）均已在最新 RTL 上完成实测通过，具备提交并冻结当前前端验证基线 SHA 的条件。

> [!IMPORTANT]
> 以下几项需要产品定义先拍板，否则验证范围无法收敛：双核是否进入产品、DDR4 PHY 选型、是否需要 EJTAG、FPU 是否进入产品（决定是否要做可综合化）、外设清单、时钟与电源域规划。
