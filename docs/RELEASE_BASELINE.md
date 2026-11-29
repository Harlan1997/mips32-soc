# 前端签核基线发布单（Frontend Signoff Release v1.0）

本文件为 `mips32-soc` **v1.0 前端 RTL 签核基线**的单一事实源发布单，绑定至正式标签 **`frontend-signoff-v1.0`**，汇总纯可综合芯片顶层交付物、全部 18 项 vPlan 实测门禁结果、冻结产品配置矩阵、复现命令及清晰的外部 IP/产品范围边界。

---

## 1. 基线标识与交付物边界

- **发布标签**：`frontend-signoff-v1.0`（分支：`signoff` / `master` 同步；原始冻结基线 `base` @ `b6081f6` 保持只读不动）
- **核心 RTL 截止 SHA**：`9600128`（`cpu(ejtag): integrate mips_ejtag_unit into mips_cpu pipeline and close full-SoC SDBBP/DERET/SSt E2E gate`）
- **纯可综合芯片顶层交付物**：
  - 顶层模块：[rtl/soc_chip_top.v](../rtl/soc_chip_top.v)（导出 GPIO、UART/Modem、SPI/QSPI、JTAG 及 14 组片外 DDR4 x16 管脚）
  - 综合文件列表：[filelists/synth.f](../filelists/synth.f)（**98 个纯可综合 RTL 文件**，强门禁校验 0 行为模型、0 `tb/models/`、0 可综合 `initial`、0 未保护 `$readmemh`、0 `TB_*` 宏）
  - 仿真文件列表：[filelists/sim.f](../filelists/sim.f)（引用 `synth.f` + 外置 `tb/models/{dfi_phy_stub,ddr4_dram_behavioral}.sv`）
  - 工艺宏/黑盒替换槽位（SpyGlass `stop` 列表仅此 5 项）：`sram_sp_wrapper`、`sram_sp_be_wrapper`（S0 统一 128 KB）、`sram_async_rd_wrapper`、`rom_sp_wrapper`（S4 Boot ROM）、`ddr4_phy_wrapper`（DFI 4.0 PHY 黑盒）
- **冻结产品配置档位**（[product_config_matrix.md](product_config_matrix.md)）：
  - `P0_BASE`（默认整型单核产品基线）
  - `P1_MMU_BOOT`（标准带 MMU + Boot ROM 产品档位）
  - `P2_HIGH_PERF_NB`（高性能非阻塞 L1/L2 + ROB + BPU + Radix-4 档位）

---

## 2. 已验证门禁与实测结果（18/18 vPlan 全覆盖）

| 类别 | 门禁命令 | 实测结果 | 证据/索引 |
|---|---|---|---|
| **多配置编译** | `make rtl-frontend-compile` | **PASS (10/10)**（含 `ddr_subsys_dfi` 与 `soc_chip_top_synth` `+define+SYNTHESIS`） | `build/unit_tb/rtl_frontend_compile/` |
| **RTL 卫生与纯净度** | `make rtl-lint-hygiene-gate` | **PASS**（0 可综合 `initial`、0 `TB_*` 宏、0 未隔离 `$finish`/debug、`filelists/synth.f` 98 文件纯净审计、`soc_top` 与 `soc_chip_top` 均 `TFIPC=0`） | [run_rtl_synth_hygiene_audit.sh](../tb/unit/run_rtl_synth_hygiene_audit.sh) |
| **开源 Lint** | `make verilator-lint-gate` | **PASS (5/5 configs)**（含 `ddr_subsys_dfi`、`soc_chip_top_synth`，0 error / 0 latch / 0 multidrive） | [run_verilator_lint_gate.sh](../tb/unit/run_verilator_lint_gate.sh) |
| **商用 Lint（SpyGlass）** | `SPYGLASS_TOP=soc_chip_top make spyglass-lint-gate` | **PASS (0 ERROR / 0 FATAL)**（`CombLoop=0`、`InferLatch=0`、`ErrorAnalyzeBBox=0`、`UndrivenInTerm-ML=0`、`stop` 仅 5 个工艺宏/PHY wrapper） | `build/spyglass/lint/lint_summary.rpt` |
| **商用 CDC / RDC（SpyGlass）** | `SPYGLASS_TOP=soc_chip_top make spyglass-cdc-gate` & `spyglass-rdc-gate` | **PASS (0 ERROR / 0 FATAL)**（`cdc_verify_struct` + `cdc_verify` + `rdc_verify_struct` 0 WARNING；全部 waiver 审签见 [cdc_waivers.md](cdc_waivers.md)） | `build/spyglass/{cdc,rdc}/` |
| **动态 JTAG CDC 扫频** | `make jtag-cdc-sweep-gate` | **PASS (15/15)**（覆盖 `10:1`/`7:3`/`13:5`/`3:1`/`2.1:1` 频比、相位偏移与传输中异步复位） | [tb_jtag_cdc_sweep.sv](../tb/unit/jtag/tb_jtag_cdc_sweep.sv) |
| **商用 Formal（VC Formal）** | `make vc-formal-gate` | **PASS (12/12 模块)**（`proven=171`、`covered=32`、`undetermined=6`，证明率 **96.6%**，`falsified=0`） | `build/vc_formal/vc_formal_report.md` |
| **X-prop & 冷/热复位** | `make xprop-gate` | **PASS (6/6)**（VCS `-xprop=tmerge +vcs+initreg+random` 含冷/热/在途复位全组合与 `soc_smoke_xprop`） | [run_xprop_gate.sh](../scripts/run_xprop_gate.sh) |
| **产品配置矩阵** | `make product-config-matrix-gate` | **PASS (3/3)**（`P0_BASE` / `P1_MMU_BOOT` / `P2_HIGH_PERF_NB` 均通过 Verilator `-DSYNTHESIS`、VCS 纯综合 `TFIPC=0` 与全片功能启动冒烟） | [run_product_config_matrix_gate.sh](../scripts/run_product_config_matrix_gate.sh) |
| **DDR4 DFI 4.0 / JEDEC / ECC / 压力** | `make ddr-dfi-protocol-gate` / `ddr4-jedec-timing-gate` / `ddr4-ecc-inject-gate` / `ddr4-memtest-gate` | **4/4 PASS**（DFI 0 vio、JEDEC 时序 0 vio + 5 次 refresh、SBE 6 位纠错 + DBE `SLVERR` + Fatal 隔离、March-C-/Walking/256 随机读写 0 vio） | `tb/unit/ddr/` |
| **全片 RAS / 故障注入矩阵** | `make ras-fault-injection-gate` | **PASS (9/9 支柱)**（DDR4 ECC、L1 D$/I$ parity、`CacheErr`、DMA/S0 AXI `SLVERR`、QSPI 超时/错误、WDT 在途复位与启动失败恢复） | [run_ras_fault_injection_gate.sh](../scripts/run_ras_fault_injection_gate.sh) |
| **MIPS32 R2 合规 & 多随机 Cosim** | `make isa-compliance-cosim-gate` | **PASS**（10/10 R2 架构合规组 + 5 组随机种子 `101..105` QEMU 差分 0 mismatch） | [run_isa_compliance_cosim_gate.sh](../scripts/run_isa_compliance_cosim_gate.sh) |
| **UVM RAL & 外设 Agent** | `make uvm-ral-periph-gate` | **PASS**（7 大 APB 外设 RAL `hw_reset` + `bit_bash` + APB/GPIO/JTAG/QSPI Agent，0 error） | `tb/uvm_tb/ral/`、`tb/uvm_tb/agents/` |
| **AXI4 协议检查器自检** | `make axi-checker-selftest-gate` | **PASS (13/13 正负例)**（保留 burst/size/WRAP/4KB/多 OT/EXOKAY） | [tb_axi_protocol_checker_neg.sv](../tb/unit/axi_checker/tb_axi_protocol_checker_neg.sv) |
| **EJTAG 4.10 调试架构** | `make ejtag-debug-gate` | **PASS**（单元 8/8 + 全片 CPU 固件 `ejtag_debug_e2e` 实跑 `EP=1 → SDBBP → 0x0480 → DESAVE → SSt → DERET → DSS → DERET`） | [mips_ejtag_unit.v](../rtl/cpu/mips_ejtag_unit.v) |
| **多时钟 / ICG / 复位聚合** | `make clk-rst-lp-gate` | **PASS**（PLL 锁定门控、3 域 AASD、4 路 `clkgate_icg` 0 glitch + DFT `scan_en`、异步 FIFO/Pulse/Handshake CDC） | [soc_clk_rst_ctrl.v](../rtl/clock/soc_clk_rst_ctrl.v) |
| **性能基准** | `make perf-benchmark-baseline-gate` & `perf-stream-memcpy-gate` | **PASS**（Dhrystone `0.593 DMIPS/MHz`、CoreMark `1.746 CoreMark/MHz`、STREAM Copy/Scale/Add/Triad & `memcpy` @100 MHz） | `tb/perf/` |
| **覆盖率 & 块级就绪** | `make dut-block-unit-gate` & `coverage-strict-clean-gate` & `commercial-coverage-closure` | **PASS**（块级 10/10；41/41 功能组 `100.00%`；77 纯 RTL 模块 Raw `94.15%`，Tier-A 达标） | [commercial_coverage_report.md](commercial_coverage_report.md) |
| **Linux 全量差分** | `qemu-system-linux-full-differential-gate` & `-nonblocking-gate` | **PASS**（Blocking `65,203,337` 条 / Nonblocking `66,781,996` 条记录，`0` mismatch，`LINUX_DIFFERENTIAL_MANIFEST_PASS`） | [functional_evidence_registry.md](functional_evidence_registry.md) |
| **CI & vPlan 追溯** | `make vplan-traceability-gate` | **PASS (18/18)**（已配置 [.github/workflows/frontend-ci.yml](../.github/workflows/frontend-ci.yml) 与 [run_nightly_regression.sh](../scripts/run_nightly_regression.sh)） | [vplan_traceability_map.json](vplan_traceability_map.json) |

---

## 3. 核心文档索引

- 导航首页：[README.md](README.md)
- 验证规划与签核门槛：[vplan.md](vplan.md)、[coverage_plan.md](coverage_plan.md)、[signoff_criteria.md](signoff_criteria.md)
- 产品配置与存储产品化：[product_config_matrix.md](product_config_matrix.md)、[memory_path_productization_plan.md](memory_path_productization_plan.md)、[cdc_waivers.md](cdc_waivers.md)
- 覆盖率与差距总评：[commercial_coverage_report.md](commercial_coverage_report.md)、[frontend_signoff_checklist.md](frontend_signoff_checklist.md)、[frontend_verification_gap_review.md](frontend_verification_gap_review.md)

---

## 4. 明确边界与 v1.0 Out-of-Scope / 外部依赖

1. **外部工艺库与接口 IP（非前端独立可闭环，#5）**：
   - 晶圆厂 **SRAM/ROM Compiler**（替换 4 个片上存储 wrapper）；
   - 商用 **DDR4 PHY IP**（如 TSMC 28HPC+ DFI 4.0 PHY，替换 `ddr4_phy_wrapper` 黑盒）+ **Micron 官方 DDR4 模型**与板级时序（到位并完成训练/MRS/ZQCL 签核后方可置位 `DDR4_ENTRY_READY`）。
2. **v1.0 产品规格裁剪边界**：
   - **单核 v1.0 定位（#7）**：默认单核产品；双核硬件一致性（MESI/directory/Litmus）归为下一代 SMP 规划。
   - **核心外设集冻结（#14）**：v1.0 冻结为 UART 16550 / Timer / WDT / VIC / GPIO / SG-DMA / QSPI XIP / JTAG & EJTAG；I2C / SPI Master / SD / Ethernet / USB / Secure Boot 按产品需求在 v2 扩展。
   - **多时钟顶层与 UPF（#11）**：`soc_clk_rst_ctrl` 子系统已验证，顶层多域接入与 UPF power-aware 仿真待后端工艺与电源域规格确定。
   - **FPU**：默认 `SOC_FPU_ENABLE=0` 已从产品配置隔离；若后续启用 FPU，需替换 `mips_fpu.v` 中的仿真级 `$shortrealtobits` 为可综合 IEEE-754 硬件。
