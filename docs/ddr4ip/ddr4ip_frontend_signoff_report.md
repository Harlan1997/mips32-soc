# TSMC N28 商用 DDR4 Controller + Digital PHY IP 前端设计与验证签核报告

> 分支：`feature/ddr4-ip-eval`
> 日期：2026-12-18
> 状态：**FRONTEND_RTL_AND_VERIFICATION_SIGNED_OFF**

## 1. 交付总览

| 类别 | 路径 | 模块/文件数 | 说明 |
|---|---|---:|---|
| 架构与接口规格 | `docs/ddr4ip/ddr4ip_arch_spec.md` | 1 | DFI 4.0 1:4、APB3 CSR、ECC 布局、JESD79-4 追溯矩阵 |
| DDR4 控制器 RTL | `rtl/ddr4ip/ctrl/*.v` | 10 | 多口 AXI4+QoS、地址映射、FR-FCFS CAM、CK 级时序引擎、每 bank FSM、初始化/FGR/SR/PD/ZQ/Scrub 维护、Hsiao SECDED ECC、DFI 4.0 1:4 适配、APB CSR |
| DDR4 数字 PHY RTL | `rtl/ddr4ip/phy/*.v` | 6 | APB CSR、5 阶段硬件训练引擎 + LFSR BIST、AC 4:1 lane、可配置 4–9 组 DBYTE lane、N28 模拟/IO 硬核黑盒边界 |
| 子系统顶层 | `rtl/ddr4ip/ddr4_subsys_top.v` | 1 | 统一 APB3 译码（`0x000-0x1FF` Ctrl / `0x200-0x3FF` PHY）、内部 DFI 4.0 1:4 互连、x32/x40/x64/x72 + 1–2 Rank 参数化 |
| 独立验证模型与 SVA | `tb/ddr4ip/models/`、`tb/ddr4ip/sva/` | 3 | 独立编写的 JESD79-4 引脚级 DDR4 SDRAM 模型（含全 AC 时序检查）、JEDEC SVA、DFI 4.0 SVA |
| 验证平台与回归 | `tb/ddr4ip/` | 5 | `tb_ddr4_subsys.sv`、`ddr4_func_cov.sv`、`ddr4ip_cm_hier.cfg`、`ddr4ip_fsm_rst.cfg`、`run_ddr4ip_regression.sh` |
| 形式化与静态签核 | `tb/ddr4ip/formal/`、`tb/ddr4ip/signoff/` | 10 | VC Formal FPV、SpyGlass Lint/CDC/RDC、Yosys 综合脚本 |

## 2. 仿真回归与覆盖率签核（VCS X-2025.06 + URG）

- **回归规模**：29 项测试覆盖 3 套典型配置，全部 **PASS**（0 JEDEC 时序违规、0 SVA 断言错误、0 计分板错误）：
  - `x32_ecc_1r_2p`（2-port AXI4, x32+ECC x40, 1-rank）：11/11 PASS
  - `x32_noecc_1r_1p`（1-port AXI4, x32 无 ECC + DM_n, 1-rank）：7/7 PASS
  - `x64_ecc_2r_4p`（4-port AXI4, x64+ECC x72, 2-rank）：11/11 PASS
- **覆盖率范围**：通过 `tb/ddr4ip/ddr4ip_cm_hier.cfg` 严格限定为全部 16 个可综合 RTL 模块（仅排除模拟/IO 行为黑盒 `ddr4phy_io_macro`），**0 条 exclusion waiver**：

| 指标 | 实测结果 | 目标 | 结论 |
|---|---:|---:|---|
| **Total Score** | **99.61%** | ≥ 99.0% | PASS |
| **Line** | **99.93%** | ≥ 99.0% | PASS |
| **Cond** | **99.21%** | ≥ 99.0% | PASS |
| **Toggle** | **99.00%** | ≥ 99.0% | PASS |
| **FSM** | **100.00%** | ≥ 99.0% | PASS |
| **Branch** | **99.15%** | ≥ 99.0% | PASS |
| **Assert (82 assertions + 40 covers)** | **100.00%** | 100.0% | PASS |
| **Functional Groups (7 covergroups)** | **100.00%** | 100.0% | PASS |

## 3. 静态检查、综合与形式化签核

| 签核项 | 工具 | 结果 | 摘要 |
|---|---|---|---|
| **Verilator Lint** | Verilator 5.022 (`-Wall -DSYNTHESIS`) | **PASS** | 0 errors, 0 warnings |
| **SpyGlass Lint** | SpyGlass X-2025.06 (`lint/lint_rtl`) | **PASS** | 0 FATAL, 0 ERROR |
| **SpyGlass CDC** | SpyGlass X-2025.06 (`cdc_setup_check`, `cdc_verify_struct`, `cdc_verify`) | **PASS** | 0 FATAL, 0 ERROR, 0 WARNING |
| **SpyGlass RDC** | SpyGlass X-2025.06 (`rdc_verify_struct`) | **PASS** | 0 FATAL, 0 ERROR, 0 WARNING |
| **Yosys 综合** | Yosys 0.71 (`-DSYNTHESIS`, `check -assert`) | **PASS** | 0 latches, 0 comb loops, 0 problems; 109,580 门单元 + 1 `ddr4phy_io_macro` 黑盒 |
| **VC Formal FPV** | VC Formal X-2025.06 | **PASS** | **114 / 114 proven**, 10 / 10 covered, 0 bounded/inconclusive, 0 falsified（32b/64b Hsiao SECDED 全空间数学证明 + 16 bank FSM & `tRCD`/`tRAS`/`tRP`/`tRFC` 不变量证明） |
| **独立主审 Review** | Independent IP Reviewer（只读审查） | **PASS** | 6/6 反作弊/反 mock/零 waiver 项全通过 |

## 4. 集成与验证过程中捕获并修复的真实缺陷（摘录）

1. `ddr4phy_io_macro.v`：4x PLL 倍频混叠、AC/TX 相位偏斜、RX DQS preamble 忽略与 1-bit 读流水线覆盖。
2. `ddr4c_csr.v`：默认 `MR0` 误编码为 CL=22（修正为 CL=16）及 `tphy_wrlat` 对齐修正。
3. `ddr4phy_top.v` / `ddr4c_maint_seq.v`：DFI 4.0 `ctrlupd`/`phyupd`/`lp` ack 拖尾 1 拍违规。
4. `ddr4c_maint_seq.v`：`SRE` 同拍拉高 `dfi_dram_clk_disable` 导致时钟提前门控（补齐 `tCKSRE` 延迟）。
5. `ddr4c_axi_frontend.v`：4 端口轮询取模为 0 (`% 2'd0 = X`)；`BC4` 读未置位 `req_is_bc4`。
6. `ddr4phy_train_engine.v`：OTF 模式下 `RD`/`WR` 缺 `A12=1`（误发 BC4）；`VT_REQ` 在禁用时非法撤销违反 DFI 4.0。
7. `ddr4phy_dbyte_lane.v`：BIST 结束/中止时残留虚假 `dfi_rddata_valid`。

## 5. 透明披露的已知边界与后续后端事项

以下事项由独立主审提出，记录为后续迭代及物理/模拟后端输入：
1. **多速度档位/多 Rank 训练解耦**：`ddr4phy_train_engine` 当前训练读写等待拍数对齐 DDR4-2400 默认 `CL=16/CWL=12`，MR1/MR6 恢复值需在多档位切换时改为从控制器镜像继承；多 Rank 实板训练需扩展为逐 Rank 独立延迟表以避免同时读冲突。
2. **双 Rank 跨 Rank `tWTR_R2R`**：当前在默认 `CL=16, CWL=12` 下安全；若配置 `CL <= CWL+1` 的双 Rank 场景建议增加全局跨 Rank WR→RD 保护计数器。
3. **后端与模拟范围**：`ddr4phy_io_macro` 模拟/IO 硬核（TSMC N28 POD12 IO、PLL、DLL/PI、ZQ、VREF）、跨 `dfi_clk`/`ddr_ck`/`dqs` 多时钟域 CDC、工艺库 STA、门级 SDF、DFT/Scan、FPGA 实颗互通与 TC1/TC2 硅验证属于后续模拟/物理实现与量产阶段。
