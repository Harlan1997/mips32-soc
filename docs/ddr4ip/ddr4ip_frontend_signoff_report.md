# TSMC N28 商用级 DDR4 Controller + Digital PHY IP 前端与验证签核报告 (v1.0)

> 分支：`feature/ddr4-ip-eval`
> 日期：2026-12-19
> 状态：**COMMERCIAL_FRONTEND_IP_SIGNED_OFF (Tier-1 Commercial Bar)**

## 1. 商用交付包总览（对标商用 IP 授权与 ASIC 后端移交标准）

| 交付类别 | 路径 | 数量 | 商用标准说明 |
|---|---|---:|---|
| **纯可综合 RTL 清单** | `filelists/ddr4ip_synth.f` | 17 模块 | 纯 Verilog-2001 可综合 RTL（10 控制器 + 6 PHY + 1 顶层），`+define+SYNTHESIS` 下零行为结构 |
| **控制器与数字 PHY RTL** | `rtl/ddr4ip/ctrl/*.v`、`rtl/ddr4ip/phy/*.v`、`rtl/ddr4ip/ddr4_subsys_top.v` | 17 | 多口 AXI4+QoS、FR-FCFS CAM、CK 级时序引擎 + 跨 Rank `tRTRS`、多速档动态 `CL/CWL` + 奇数 `CWL` 子周期移位器、逐 Rank 独立 5 阶段硬件训练、Hsiao SECDED ECC+RMW+Scrub、CA Parity、DFI 4.0 1:4、DFT 扫描复位接管 collar、严格 APB3 `pslverr` |
| **自有 SoC 集成实装** | `rtl/soc_memory_subsystem.v`（`SOC_USE_COMMERCIAL_DDR4_IP`）、`tb/ddr4ip/soc_e2e/` | 6 | 接入真实 MIPS32r2 CPU + MMU + L1 I$/D$ + 4-Way WB L2$ + 40-bit 引脚级 DRAM 模型，Boot ROM 固件端到端驱动 5 阶段训练、RMW、L1/L2 脏行回写及 DDR4 取指执行 |
| **TSMC N28 时序约束** | `constraints/ddr4_subsys_top.sdc` | 1 | SDC 2.1：DDR4-2400 `dfi_clk` 300 MHz（3.333 ns）、虚拟 `v_ddr_ck` 1200 MHz、N28 不确定度、35% IO 预算、DFT 伪路径、硬核宏边界时序 |
| **TSMC N28 多电压低功耗意图** | `constraints/ddr4_subsys_top.upf` | 1 | IEEE 1801 UPF 2.1：`VDD` 0.9V / `VDD_PHY_SW` 0.9V MTCMOS 门控 / `VDDQ` 1.2V POD12 / `VAA` 1.8V 模拟、DFI 隔离夹位、`u_csr`+`u_train_engine` 训练抽头保持（Retention）、3 态 PST |
| **IEEE 1685 IP-XACT 封装** | `docs/ddr4ip/ddr4_subsys_ipxact.xml` | 1 | IEEE 1685-2014 标准组件 XML（6 类总线接口、14 项参数、57/63 端口、38 个 CSR 寄存器精确位域） |
| **商用 ANSI C99 HAL 驱动** | `sw/ddr4ip/ddr4ip_hal.{h,c}`、`test_ddr4ip_hal.c` | 3 | MISRA-clean C99 裸机驱动，内置 DDR4-1600/1866/2133/2400 × 4Gb/8Gb/16Gb 参数表与完整控制/训练/BIST/ECC/低功耗 API（137/137 自测断言 PASS） |
| **架构规格与客户集成手册** | `docs/ddr4ip/ddr4ip_arch_spec.md`、`ddr4ip_integration_manual.md` | 2 | 完整接口规格、跨时钟域指南、DFT/BIST 指南、N28 硬核物理集成与 PCB Fly-by SI/PI 布线规范 |
| **独立验证模型、SVA、形式化与签核套件** | `tb/ddr4ip/{models,sva,formal,signoff}/`、`tb_ddr4_subsys.sv` | 18 | 独立 JESD79-4 引脚级 DRAM 模型（含全 AC 时序、CA Parity、`tREFI` 饥饿与双 Rank DQ 冲突检测）、JEDEC/DFI SVA、VC Formal FPV、VCS X-Prop、SpyGlass Lint/CDC/RDC、Yosys 综合 |

---

## 2. 仿真回归、X-Prop 与覆盖率商用签核（VCS X-2025.06 + URG）

- **多配置全功能回归（31/31 PASS）**：覆盖 `x32_ecc_1r_2p`（x40 ECC 1-Rank 2-Port）、`x32_noecc_1r_1p`（x32 DM_n 1-Rank 1-Port）、`x64_ecc_2r_4p`（x72 ECC 2-Rank 4-Port），以及 **DDR4-1600 (`CWL=9`) / DDR4-1866 (`CWL=10`) / DDR4-2133 (`CWL=11`) / DDR4-2400 (`CWL=12`)** 四档速率、奇数 CWL 子周期全部 4 个相位、双 Rank 逐 Rank 无冲突训练、CA Parity 故障注入 -> `ddr_alert_n` -> IRQ 闭环与 DFT 扫描复位接管，全程 **0 时序违规、0 SVA 错、0 计分板错**。
- **VCS X-Propagation 签核（32/32 PASS）**：`-xprop=tmerge +vcs+initreg+random` 覆盖双配置 × 4 项核心测试 × 4 种寄存器初态种子（`0`, `1`, `12345`, `67890`），0 X 态泄漏、0 未初始化触发器故障。
- **可综合 RTL 覆盖率（`tb/ddr4ip/ddr4ip_cm_hier.cfg` 覆盖全部 16 个可综合 RTL 模块，0 `.el` 排除文件）**：

| 覆盖率维度 | 实测结果 (Instance / Merged) | 模块定义汇总 (Module Def) | 商用目标 | 结论 |
|---|---:|---:|---:|---|
| **Total Score** | **99.77%** | **99.68%** | ≥ 99.5% | **PASS** |
| **Line（行覆盖）** | **100.00%** | **100.00%** | ≥ 99.5% | **PASS（16/16 模块全 100%）** |
| **FSM（状态机状态与跳转）** | **100.00%** | **100.00%** | 100.0% | **PASS（全状态全跳转 100%）** |
| **Branch（分支覆盖）** | **99.85%** | **99.80%** | ≥ 99.5% | **PASS（15/16 模块达 100%）** |
| **Cond（条件覆盖）** | **99.44%** | **99.25%** | ≥ 99.0% | **PASS** |
| **Toggle（翻转覆盖）** | **99.11%** | **99.04%** | ≥ 99.0% | **PASS** |
| **Assert（SVA 断言与覆盖点）** | **100.00%** | **100.00%** | 100.0% | **PASS（零空真断言）** |
| **Functional Groups（7 大功能组）** | **100.00%** | — | 100.0% | **PASS** |

---

## 3. 静态签核、门级综合、形式化证明与自有 SoC 端到端签核

| 商用签核门禁 | 工具与版本 | 结果 | 关键证据 |
|---|---|---|---|
| **SpyGlass Lint** | SpyGlass X-2025.06 (`lint/lint_rtl`) | **PASS** | **0 Fatals, 0 Errors, 0 Warnings**（所有 `W215/W216/W240/W426/W528/STARC05-2.2.3.3` 已在 RTL 根治；仅对 Verilog-2001 单段时序 FSM 与组合循环累加保留审计过的 `.swl` 结构规则声明） |
| **SpyGlass CDC & RDC** | SpyGlass X-2025.06（4 项检查） | **PASS** | `cdc_setup_check` / `cdc_verify_struct` / `cdc_verify` / `rdc_verify_struct` 全部 **0 Fatals, 0 Errors, 0 Warnings, 0 Waivers** |
| **Verilator 严格 Lint** | Verilator 5.022 (`-Wall -DSYNTHESIS`) | **PASS** | **0 errors, 0 warnings** |
| **Yosys 全流程综合** | Yosys 0.71 (`-DSYNTHESIS`, `check -assert`) | **PASS** | **0 latches, 0 comb loops, 0 problems**（113,409 标准单元 + 1 `ddr4phy_io_macro` 硬核黑盒） |
| **VC Formal 形式化证明** | Synopsys VC Formal X-2025.06 (`-fmode FPV`) | **PASS** | **125 / 125 proven (100%), 12 / 12 covered (100%), 0 bounded/inconclusive, 0 falsified**（含 32b/64b Hsiao SECDED 全空间纠 1 检 2 数学证明 + 双 Rank 32-Bank 状态机、`tRCD`/`tRAS`/`tRP`/`tRFC` 与跨 Rank `tRTRS` 防冲突完备证明） |
| **自有 MIPS32 SoC 实装门禁** | VCS X-2025.06 (`run_ddr4ip_soc_e2e_gate.sh`) | **PASS** | 真实 MIPS32r2 CPU + L1/L2 Cache + `ddr4_subsys_top` (x40 ECC) + 引脚级 DRAM 模型运行 91,410 拍：完成 CPU 驱动 5 阶段 PHY 训练、Uncached RMW、72 次 L1 D$ 填充/24 次脏回写、64 次 L2$ 填充/8 次脏驱逐、DDR4 直接 I$ 取指执行，0 时序/SVA/Parity 错；默认旧配置 SoC 门禁零回退 |
| **C99 HAL 与 IP-XACT 校验** | GCC (`-Wall -Wextra -Werror -pedantic -Wconversion`) + Python XML | **PASS** | 0 编译警告，**137 / 137** HAL 断言通过；IEEE 1685-2014 XML 解析通过且与最终冻结 RTL 100% 对齐 |
| **独立商用主审终审** | Final Commercial Signoff Auditor（两轮独立只读审计） | **PASS** | 16/16 技术与反作弊项全通过；终审指出的 7 项文档/UPF/HAL 细节漂移已 100% 同步清零 |

---

## 4. 物理/模拟后端移交边界说明（Frontend -> Physical/Analog Handoff）

前端数字 RTL、验证、形式化、约束与软件交付包已达到商用签核闭环；进入 TSMC N28 流片物理实现阶段需按 [ddr4ip_integration_manual.md](ddr4ip_integration_manual.md) 接入以下晶圆厂/后端工作：
1. 将黑盒 `ddr4phy_io_macro` 绑定至 TSMC N28 定制数模混合硬核（POD12 IO、1200 MHz PLL、Master/Slave DLL + 相位插值器、ZQ 240 Ω 校准模拟电路、RX VREF DAC）的 GDS/LEF/LIB/CDL。
2. 在硬核 `.lib` 就位后用 Synopsys DC / PrimeTime 执行多 Corner STA、门级带反标 SDF 仿真（含 `dfi_clk` ↔ `ddr_ck` ↔ `DQS` 硬核内部跨时钟域签核）及 Tessent/TestMAX Scan ATPG 插入。
3. 按立项计划执行 AMD UltraScale+ PHY-only FPGA 多厂商真实颗粒互通门禁与 TC1/TC2 测试芯片硅特性化。

---

## 5. 双核 Gateway SoC 默认切换签核（Option B — 2026-12-19）

在保持 `rtl/ddr4ip/**` 完全冻结（前述 99.77% 覆盖率、X-Prop 32/32、VC Formal 125/125、独立 SpyGlass 0F/0E/0W 与 Yosys 综合证据继续有效）的前提下，已完成 `soc_chip_top` / `filelists/synth.f` / `SYNTHESIS` 默认路径向 `SOC_USE_COMMERCIAL_DDR4_IP`（x40 SECDED ECC + `bg[1:0]` + `par` + `alert_n` + `inout dm_n[4:0]`）的正式切换：

- **默认配置与关键集成修复**：
  - `rtl/include/soc_config.vh`：`SYNTHESIS` 下默认启用 `SOC_USE_COMMERCIAL_DDR4_IP=1`；`rtl/mips_soc.v` 同步补齐兼容端口接法以确保 `soc_top -DSYNTHESIS` 正常编译。
  - `rtl/soc_memory_subsystem.v`：新增 `DDR_SPEED_BIN` 参数（`soc_chip_top` 固定 `1600` 匹配 200 MHz `dfi_clk` / 800 MHz `ddr_ck`），表驱动开机 APB3 shim 写入完整 DDR4-1600 时序与 MR 寄存器、**`MR45`（`MR5=0x0401` 开启真实 CA Parity `PL=4` 校验）**、`MR6`（1600=`0x0418`、2400=`0x0818`）与 `CTRL_IRQ_EN=0x1C`；直连 `scan_mode`/`scan_en`/`dft_rst_n` 与 `ddr4_ctrl_irq`。
  - `rtl/soc_peripheral_subsystem.v`：`ddr4_ctrl_irq` 接入 PIC/VIC 源 `11`（`0x800`）；源 `5`（`0x020`）保留 `fatal | dbe`（`alert_n` 仅触发源 11，`fatal`/`dbe` 同时触发源 5 与源 11；因 `CTRL_IRQ_EN[1]=0`，`SOC_DDR4_STATUS.ecc_correctable_error` 默认保持 `0`，软件读取原生 `CTRL_ECC_STAT` 获取未屏蔽 SBE 状态）。
  - `rtl/cpu/mips_cpu.v`（双核 E2E 发现并根治的真实 RTL 缺陷）：锁存已完成的 `SC` 结果 `sc_result_q`，修复全局 stall 保持 `EX/MEM` 期间 `ll_reservation_valid` 清零导致 `fw_mem_val` 跌回 `0` 并错误重取分支的问题。
  - `rtl/cache/l2_cache_wb_4way.v`（双核 E2E 发现并根治的真实 RTL 缺陷）：对 uncached/DMA 访问先执行 `ST_LOOKUP`（含 `uc_scan_addr`/`uc_end_addr` 多行遍历与 `FIXED` burst 保护），命中脏行时先回写至 DRAM 再旁路/无效化，杜绝 DMA 写入后读出陈旧 L2 脏行。
  - `rtl/mips_soc_impl.v`：将 `m2`/`jtag` 及双核/L2 挂起 snoop 逻辑升级为 4-deep 非丢包环形 FIFO（支持同周期最多 2 冲突源入队及流水 `AW`/`W` 重叠处理）。
  - `tb/lint/soc_chip_top_ddr4ip_lint.swl`：将 `STARC05-2.11.3.1` 与 `W415a` 豁免严格按 `-du` 限定于冻结的 16 个 DDR4 IP 模块（不再全局豁免 SoC 其他模块）。
  - 已知架构边界：`SOC_AXI64_ENABLE` 下仅主存 `S0` 为 64-bit，`S3` DDR4 通路保持 32-bit AXI 宽度；`constraints/soc_chip_top.upf` 目前仅注释引用 `ddr4_subsys_top.upf`，整芯片 MV 签核阶段需正式合并多电源域定义。

- **双核默认切换验证结果**：
  - `tb/ddr4ip/soc_e2e/run_ddr4ip_dual_core_smp_gate.sh`（`soc_chip_top` + `filelists/synth.f` + 200 MHz `dfi_clk` / DDR4-1600 + `MR5=0x0401`）：**PASS**（DFT collar、PLL lock、auto-init、5 阶段 PHY 训练、Core 1 启动与 DDR4 I-Cache 取指、SCU MESI + `LL`/`SC` + IPI、128B DMA [32×4B 单拍] 一致性、外部 `ddr_alert_n` 触发 PIC 源 11 与 W1C 清零，**0 时序违规、0 CA Parity 错、0 SVA 错**）。
  - `tb/ddr4ip/soc_e2e/run_ddr4ip_soc_e2e_gate.sh`（DDR4-2400、`MR5=0x0401`、`MR6=0x0818`）：**PASS**（0 时序违规、0 CA Parity 错、0 SVA 错）。
  - `tb/ddr4ip/soc_e2e/run_ddr4ip_linux_boot_check.sh`（真实 `ddr.bin` 1,827,895 非零字 Hsiao (39,32) ECC 预载入引脚级 JEDEC DRAM）：**PASS_BOUNDED**（2,000,000 DFI 拍打印 `Linux version 6.6.0` 至 `Reserving 0KB ... for kdump`，无 Panic/Oops；7,109 ACT / 10,119 RD / 5,923 WR / 1,280 REF / 10 ZQCS，0 时序违规 / 0 CA Parity 错 / 0 SVA 错；完整 `smp: Brought up 1 node, 2 CPUs` 在 14.7M 拍左右，超出本次有界仿真窗口）。
  - `tb/unit/run_verilator_lint_gate.sh`：**PASS (5/5)**；`tb/unit/run_rtl_frontend_compile.sh`：**PASS (10/10)**；`tb/unit/run_rtl_synth_hygiene_audit.sh`：**PASS（129 文件，TFIPC=0）**。
  - SpyGlass `soc_chip_top` Lint（`-du` 精确豁免）：**0 FATAL, 0 ERROR, 0 Latch**（豁免由 499 降至 133）；`cdc/cdc_verify_struct` 与 `rdc/rdc_verify_struct`：**DDR4 IP 及本次改动 0 ERROR, 0 WARNING**（仅既有无关模块 `apb_crypto_engine.v:499` 的 `crypto_clk` 未约束 `Clock_info03a`；`cdc/cdc_verify` `Ac_cdc01a` 在整芯片规模下被 SIGTERM 143 中断，中断前 `Violation Count = 0`）。
  - 传统默认配置回归：`run_dfi_gate.sh` **PASS**；`run_gateway_smp_soc_e2e_gate.sh` **PASS**（含 `SCU_MESI_TELEMETRY_PASS`、`FULL_SOC_AXI_CHECKERS_PASS`）；`run_ddr4_pic_integration.sh` 因既有脚本漏列 `clkgate_icg.v`/`apb_crypto_engine.v`/`apb_efuse_ctrl.v`/`apb_pmu.v` 编译失败（与本次改动无关）。
