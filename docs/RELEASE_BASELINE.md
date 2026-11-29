# 前端验证基线发布单（Frontend Baseline Release Tracker）

本文件为 `mips32-soc` 当前前端验证基线的**单一事实源汇总单**，记录基线范围、已验证门禁命令与结果、核心报告索引及已知未决缺口，供后续优化分支对照回归。

---

## 1. 基线范围与统一验收入口

- **冻结基线版本**：
  - **RTL 基线 SHA**：`b55a5f0`（`rtl: fix SpyGlass lint issues, JTAG CDC, SoC reset_sync, and crossbar reset gating`）
  - **验证资产与门禁 SHA**：`84c2525`（`verif: add commercial coverage closure, SpyGlass Lint/CDC, VC Formal, and AXI4 checks`）
  - **发布标签**：`frontend-baseline-20261129`
- **统一基线门禁命令**：`make frontend-baseline-gate`
  - 串联：`rtl-frontend-compile`、`rtl-lint-hygiene-gate`、`verilator-lint-gate`、`spyglass-lint-gate`、`verification-foundation-gate`、`ddr-contract-entry-audit`、`vc-formal-gate`、`dut-block-unit-gate`、`perf-benchmark-baseline-gate`、`coverage-strict-clean-gate`，并在存在 `report_commercial` 时校验 `check_commercial_coverage.py --require-100-groups`。
- **完整商业覆盖率闭环命令**：`make commercial-coverage-closure`

---

## 2. 已验证门禁与实测结果

| 类别 | 门禁命令 | 实测结果 | 证据/产物 |
|---|---|---|---|
| **多配置编译** | `make rtl-frontend-compile` | `PASS (8/8)` | `build/unit_tb/rtl_frontend_compile/` |
| **RTL 卫生门禁** | `make rtl-lint-hygiene-gate` | `PASS`（0 未隔离调试/终止任务、注错宏默认 `0`、`-DSYNTHESIS` 0 调试残留、`TFIPC warnings=0`） | [run_rtl_synth_hygiene_audit.sh](../tb/unit/run_rtl_synth_hygiene_audit.sh) |
| **开源 Lint** | `make verilator-lint-gate` | `PASS (3/3 configs)`（0 error / 0 latch / 0 multidrive） | [run_verilator_lint_gate.sh](../tb/unit/run_verilator_lint_gate.sh) |
| **商用 Lint** | `make spyglass-lint-gate` | `PASS`（`lint/lint_rtl` 0 Fatal；已清零 `InferLatch`、`W442a`/`W442f`/`W122`/`UndrivenInTerm-ML`） | `build/spyglass/lint/lint_summary.rpt` |
| **商用 CDC** | `make spyglass-cdc-gate` | `PASS (0 CDC ERROR)`（`cdc/cdc_verify_struct` 全部 533 规则通过；`Ac_unsync01/02=0`、`Clock_converge01=0`、`Reset_sync02=0`、`Ac_conv01~04=0`、`Ar_unsync01=0`） | `build/spyglass/cdc/cdc_summary.rpt` |
| **商用 Formal** | `make vc-formal-gate` | `PASS (12/12 modules, proven=133, covered=42, falsified=0)`（VC Formal FPV，单 worker 低内存策略 `45S`） | `build/vc_formal/vc_formal_report.md` |
| **JTAG CDC & 复位同步** | `make spyglass-cdc-gate` + `make rtl-lint-hygiene-gate` + `make coverage-strict-clean-gate` | `PASS`（[jtag_debug_top.v](../rtl/perips/jtag_debug_top.v) 改用纯 `cmd_req_pulse` DMUX + `sync_2ff` 双向 toggle 握手；[soc_debug_subsystem.v](../rtl/soc_debug_subsystem.v) 与 [mips_soc_impl.v](../rtl/mips_soc_impl.v) 分别例化 `tck`/`clk` 域 `reset_sync`） | [jtag_debug_top.v](../rtl/perips/jtag_debug_top.v)、[soc_debug_subsystem.v](../rtl/soc_debug_subsystem.v)、[mips_soc_impl.v](../rtl/mips_soc_impl.v) |
| **AXI4 协议检查** | `make coverage-strict-clean-gate` | `PASS`（[axi_protocol_checker.sv](../tb/uvm_tb/checkers/axi_protocol_checker.sv) 已扩展保留 burst、位宽、WRAP 对齐/长度、INCR 跨 4KB 边界检查） | [axi_protocol_checker.sv](../tb/uvm_tb/checkers/axi_protocol_checker.sv) |
| **性能基准** | `make perf-benchmark-baseline-gate` | `PASS`（Dhrystone 2.1 100 runs = `96,046` cycles；CoreMark `ITERATIONS=1` = `572,591` ticks，`seedcrc=0xe9f5`） | `build/perf/{dhrystone,coremark}_gate/completion_report.md` |
| **块级就绪** | `make dut-block-unit-gate` | `PASS (10/10)` | [run_dut_block_unit_gate.sh](../tb/unit/run_dut_block_unit_gate.sh) |
| **契约覆盖率** | `make coverage-strict-clean-gate` | `REGRESSION_TEST_SUCCESS coverage_strict_clean` | [run_strict_clean_gate.sh](../tb/coverage/run_strict_clean_gate.sh) |
| **商用覆盖率** | `REUSE_EXISTING=0 make commercial-coverage-closure` | **41 / 41** 功能组 `100.00%`；77 纯 RTL 模块 Raw `94.15%`，Tier-A 审计达标（Line `100.00%` / FSM `100.00%` / Branch `99.97%` / Toggle `98.04%` / Cond `97.25%`） | [commercial_coverage_report.md](commercial_coverage_report.md) |
| **基础与接口审计** | `make verification-foundation-gate` & `make ddr-contract-entry-audit` | `PASS`（DDR4 外部输入按预期 `BLOCKED`） | `build/verification_foundation/tool_inventory.tsv` |
| **Linux 全量差分** | `qemu-system-linux-full-differential-gate` & `qemu-system-linux-full-differential-nonblocking-gate` | **PASS**（最新 RTL 复跑通过：Blocking `65,203,337` 条 / Nonblocking `66,781,996` 条记录，`0` mismatch，`12/12` 标记，`LINUX_DIFFERENTIAL_MANIFEST_PASS`） | [functional_evidence_registry.md](functional_evidence_registry.md) |

---

## 3. 核心文档索引

- 导航首页：[README.md](README.md)
- 验证规划与签核门槛：[vplan.md](vplan.md)、[coverage_plan.md](coverage_plan.md)、[signoff_criteria.md](signoff_criteria.md)
- 覆盖率与签核状态：[commercial_coverage_report.md](commercial_coverage_report.md)、[frontend_signoff_checklist.md](frontend_signoff_checklist.md)
- 商用差距评审：[frontend_verification_gap_review.md](frontend_verification_gap_review.md)

---

## 4. 已知未决风险与后续分支规划

1. **P0-#1 深层 CDC/RDC 与 Formal**：
   - `make spyglass-cdc-gate`（`cdc/cdc_verify_struct`）已跑通并清零全部 CDC ERROR（剩余 2 条 WARNING：`Reset_sync04=1`、`Setup_blackbox01=1`）；JTAG 跨时钟比例扫频与 RDC 进阶签核待后续分支补齐。
   - VC Formal 在 `45S` 上限下仍有部分 `undetermined`（含 `axi_crossbar` 37 条），以及 SpyGlass `CombLoop`（204 条）待后续分支深挖。
2. **P0-#3 配置冻结**：宏分类矩阵已梳理至 [product_config_matrix.md](product_config_matrix.md)，尚待拍板冻结唯一量产配置并跑完整矩阵覆盖回归。
3. **P0-#4 `initial` 与 `-xprop`**：`l2_cache_caching`/`l2_cache_nb`/`axi_ddr4_controller`/`axi_boot_rom` 仍依赖 `initial`，需改硬件初始化 FSM 并跑 VCS `-xprop`。
4. **P0-#5 DDR4 模型**：仍为行为模型（`DDR4_ENTRY_READY` 未置位）。
5. **覆盖率暴露的 4 项 RTL 观察点**：`qspi_axi_xip` retry 拍差、`apb_axi_dma` ch3 CSR 地址阴影、`mips_cpu` 非阻塞延迟槽 stall `id_bd_r` 竞争、`axi_crossbar` Linux 128 KiB 窗口包含关系（详见 [commercial_coverage_report.md](commercial_coverage_report.md#L76-L83)）。
6. **P1 商用扩展项**：ISA compliance + `>=1e9` 多负载 cosim、多核一致性、UVM RAL/外设 agent、EJTAG、RAS 故障注入矩阵、多时钟/低功耗、AXI 全规范检查与性能基准建档。
