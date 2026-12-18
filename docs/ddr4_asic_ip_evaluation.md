# ASIC 可商用 DDR4 IP 评估

> 分支：`feature/ddr4-ip-eval`（基于 `v4.2.0` / `2cee036`）
> 日期：2026-12-18
> 目标：可商用（可授权/可量产）的 ASIC DDR4 IP，速率档位要求不高（DDR4-1600 ~ 2400）。

> [!NOTE]
> 2026-12-18 立项输入已确定：TSMC N28、PHY 自研、自用 + 对外授权、DDR4-2133/2400、x32/x64+ECC、
> 没有商用 VIP/颗粒模型。路线定为方案 C，详细计划见 [ddr4_n28_ip_project_plan.md](ddr4_n28_ip_project_plan.md)。

## 0. 结论摘要

1. **Controller（数字 IP）可以自研并做到商用级。** 仓库现有的 DDR4 代码可以当协议原型和验证框架的起点，
   但按商用标准需要**重新设计架构**：频率比、BL8 数据通路、时序引擎、DFI 合规、可配置性和验证体系都要重做。
   估算 **4–6 名数字工程师 × 9–12 个月**做到首个可交付版本，硅验证另计。
2. **PHY（数模混合硬核）是决定性难点。** 需要按工艺节点定制的 POD12 IO、ZQ 校准、DLL/延迟线、
   VREF、训练逻辑和固件，还要做测试芯片硅验证和 PVT 特性化。自研需要模拟/版图团队
   **10–15 人 × 18–24 个月，至少 1–2 次 test chip 流片**。
3. **推荐路线：自研商用级 controller + 外购工艺对应的 DDR4 PHY 硬核**
   （Synopsys / Cadence / 国内 PHY 厂商），接口用标准 DFI 4.0。
   这也是业界大多数 SoC 和 IP 公司的做法。如果目标是把 **controller+PHY 打包成 IP 对外授权**，
   PHY 必须自研或与 PHY 厂商合作，见方案 C。
4. 之前的 “DLL-off DDR4-Lite” 方案**不满足商用要求**：DLL-off 不在 JEDEC 正常工作模式的保证范围内，
   各颗粒厂商也不保证互通性，**已作废**。

## 1. 商用级 DDR4 IP 的定义（验收口径）

| 维度 | 商用级要求 | “标准不高”的裁剪 |
|---|---|---|
| 速率 | 遵守 JESD79-4 speed bin，全部 AC 时序 | DDR4-1600/1866/2133/2400；不做 2666+ |
| 拓扑 | x16/x32/x64(+ECC)，1–2 rank | 首版：x16/x32 单 rank + x64/72 可选；不做 LRDIMM/3DS |
| 协议特性 | BL8/BC4 OTF、所有 MR 可编程、refresh/FGR、ZQCS、self-refresh、power-down、MPR、PDA | 首版可不做 CRC、CA parity、DBI、MPSM、geardown |
| PHY 训练 | write leveling、read gate、read/write eye（per-bit deskew）、VrefDQ 训练、周期性重训 | 全部需要；这是 DDR4 互通性的底线 |
| RAS | sideband SECDED（x72）、错误注入、scrub、错误日志/中断 | inline ECC 可二期 |
| 可配置性 | 时序/地址映射/QoS/端口数参数化 + CSR 运行时可编程 | 端口数 1–4 |
| 交付件 | RTL、IP-XACT、SDC、UPF、DFT 说明、lint/CDC/RDC 报告、覆盖率报告、集成手册、驱动/初始化软件、release notes | 全部需要 |
| 质量证据 | 商用 VIP 合规、formal、100% 功能覆盖/≥95% 代码覆盖、gate-level sim、多工艺综合 STA | 全部需要 |
| 硅证据 | test chip、多颗粒厂商互通（Micron/Samsung/SK hynix/CXMT）、PVT 特性化 | PHY 必须有；纯 controller IP 可以借助 FPGA 原型和客户硅 |

## 2. 现有代码与商用级的差距

基线：`run_dfi/jedec_timing/memtest/ecc_inject/selfrefresh` 5 个 gate 在本分支全部 PASS。
但这些 gate 依赖 controller、`dfi_phy_stub` 和 `ddr4_dram_behavioral` 三者**共享的私有协议**，不能算 JEDEC 合规证据。

| 项目 | 现状 | 商用级需要 | 处理 |
|---|---|---|---|
| 频率比 | DFI 1:1，controller 跑在 CK 频率 | DDR4-1600+ 的 CK ≥800 MHz，controller 必须 1:2 或 1:4（DDR4-1600 用 1:4 时 controller=200 MHz，正好等于当前 sys_clk） | **重写** |
| 数据通路 | 每 32-bit word 发一次 CAS；MR0 却设为 BL8 | 每次 CAS 传 BL8/BC4，tCCD_S/L，读写数据按 DFI phase 打包 | **重写** |
| 读写延迟 | 无 CL/CWL，依赖 stub 的 `RD_LATENCY=2` | DFI `tphy_wrlat`/`trddata_en`/`tphy_wrdata`，CL/CWL/AL/PL 可编程 | **重写** |
| 调度 | 单命令 FSM + 4 项 FR-FCFS 队列（在 controller 之外） | 每 bank 独立状态机、命令流水、读写分组/turnaround 优化、page policy、QoS/老化 | 重构（FR-FCFS 思路可复用） |
| 时序引擎 | 只有部分参数，单位是 controller 周期 | 全部 JEDEC 参数（tRC、tRRD_S/L、tFAW、tWTR_S/L、tRTW、tRFC1/2/4、tXS、tXP、tCKE、tMOD、tMRD、tZQ*…），CSR 运行时可编程 | 重写 |
| 初始化 | 象征性 MRS + ZQCL | 完整上电序列，含 RESET_n/CKE 时序、tXPR、tDLLK、tZQinit；与 PHY 训练协同（DFI training 或 PHY 自主训练） | 重写 |
| 地址映射 | 按 word 的固定映射 | 可配置 row/bank/BG/col 交织，支持多种密度 | 重写 |
| PHY | 综合时是空壳；仿真用 tb stub | 外购 PHY 硬核，或自研（见 §4） | 新增 |
| ECC | 32+7 SECDED，sideband 仿真 | x64+8 SECDED、scrubber、注入、日志 | 扩展 |
| 验证 | 自研 directed TB + 简单 SVA | UVM 环境 + 商用 DDR4 VIP/颗粒模型 + DFI VIP + formal + 覆盖率收敛 | 新建 |
| 交付/签核 | 仓库已有 SDC/UPF 框架 | IP 级 SDC/UPF/DFT、多节点综合、IP-XACT、文档 | 新建 |

**结论**：现有代码适合当参考原型和回归框架。商用 controller 应在新目录（如 `rtl/ddr4c/`）中**重新实现**，
现有 `rtl/ddr/` 保留为 legacy 路径，直到新 controller 通过系统回归。

## 3. 路线对比

| 方案 | 内容 | 人力 / 周期 | 主要风险 | 适用场景 |
|---|---|---|---|---|
| **A. 自研 controller + 外购 PHY（推荐）** | 商用级 controller + DFI 4.0；PHY 按工艺采购 | 4–6 人 × 9–12 月 | PHY 授权费/交期；需要拿到 PHY 的 DFI 时序参数和训练接口 | 自有 SoC 量产；或只授权 controller IP |
| B. 全外购 controller+PHY | Synopsys/Cadence/国内厂商整套 | 集成 1–2 人 × 3 月 | 成本高，差异化低 | 时间最紧 |
| C. controller + PHY 全自研 | 另建混合信号 PHY 团队 | 数字 5–6 人 + 模拟/版图 10–15 人，18–24 月，1–2 次 test chip | 硅风险高、互通性、特性化成本 | 以 DDR IP 为商业产品 |
| D. 自研 controller + “数字化 PHY” | 用 foundry 提供的 DDR IO 库 + 自研数字 DLL/延迟线/训练 | 数字 6–8 人 + 少量模拟支持，12–18 月，至少 1 次 test chip | 取决于 foundry 是否有经过验证的 DDR4 POD12 IO；数字延迟线精度在 2400 档位比较紧张 | 速率要求不高（≤2133）时的折中 |

## 4. PHY 自研范围（方案 C/D 参考）

| 子模块 | 类型 | 难度 |
|---|---|---|
| POD12 TX/RX IO（Ron 34/48 Ω、ODT 34–240 Ω、ESD） | 模拟 / 定制版图 | 高 |
| ZQ 校准（240 Ω 外接电阻 + 比较器 + 校准 FSM） | 混合信号 | 中 |
| 接收端 VREF 发生器 | 模拟 | 中 |
| PLL / 多相时钟 | 模拟（也可复用 foundry PLL） | 中–高 |
| Master/Slave DLL、per-bit 延迟线（DDR4-2400 时 UI=417 ps，需要约 10 ps 级步进） | 混合信号或全数字 | 高 |
| DQS gating、FIFO、CDC | 数字 | 中 |
| 训练：write leveling、gate、read/write eye、VrefDQ、周期性重训 | 数字 + 固件（常用嵌入式 MCU） | 中–高 |
| DFI 4.0 接口、BIST/环回、DFT | 数字 | 中 |
| 封装/SI/PI、PVT 特性化、颗粒互通测试 | 系统 / 实验室 | 高 |

## 5. 方案 A 的 controller 架构（建议）

```mermaid
flowchart LR
    P0["AXI4 port 0..N"] --> ARB["Port arbiter / QoS"]
    ARB --> MAP["Address mapper"]
    MAP --> CQ["Command queue (CAM, 16-32 entries)"]
    CQ --> BS["Per-bank state machines + timing engine"]
    BS --> CS["Command scheduler (FR-FCFS, R/W grouping, aging)"]
    CS --> DFI["DFI 4.0 adapter (1:2 / 1:4 phases)"]
    WB["Write data buffer + ECC enc"] --> DFI
    DFI --> RB["Read reorder buffer + ECC dec"]
    RB --> ARB
    MNT["Refresh / ZQ / power / init / training sequencer"] --> CS
    CSR["APB CSR: timing, MR, map, RAS"] --> BS
    CSR --> MNT
```

工作分解（人月）：

| # | 工作包 | 人月 |
|---|---|---|
| 1 | 架构规格、微架构文档、CSR 规格、DFI 参数表 | 3 |
| 2 | 前端：多端口 AXI、QoS、地址映射、读写缓冲 | 6 |
| 3 | 命令队列、bank 状态机、时序引擎、调度器 | 8 |
| 4 | DFI 适配（频率比、phase 打包、训练/update/lowpower 接口） | 4 |
| 5 | 维护：init、refresh/FGR、ZQ、self-refresh/power-down、MR 访问 | 4 |
| 6 | RAS：x72 SECDED、scrub、注入、日志/中断 | 3 |
| 7 | UVM 环境 + 商用 DDR4 VIP/颗粒模型 + DFI VIP + 覆盖率收敛 | 14 |
| 8 | Formal（调度/时序/ID 顺序）、lint/CDC/RDC、综合/STA、DFT、UPF | 5 |
| 9 | FPGA 原型（FPGA 硬 PHY 或 DFI 桥）+ 软件驱动/初始化库 | 4 |
| 10 | 交付件：IP-XACT、集成手册、release 流程 | 2 |
| | **合计** | **≈53 人月（约 5 人 × 11 月）** |

## 6. 立项前必须确定的外部输入

现有文档已标为阻塞项：`PHY_NOT_SELECTED`、`DDR4_ENTRY_READY=0`。

1. **工艺节点与 foundry**（文档中提到 TSMC N28）。它决定 PHY 可选供应商以及有没有 DDR IO 库。
2. **PHY 路线**：外购（指定厂商的 DFI 版本、频率比、训练模式）还是自研。
3. **目标速率和位宽**：建议 DDR4-2133/2400、x32 或 x64+ECC。
4. **商业模式**：只用于自有 SoC，还是对外授权。对外授权时，交付件和硅证据要求会高很多。
5. **验证资源**：商用 DDR4 VIP（Synopsys/Cadence）以及颗粒厂商模型（Micron 等需要签协议获取）。

## 7. 建议的下一步（不依赖外部输入、可以马上开始）

1. 编写商用 controller 的架构规格（DFI 4.0、1:2/1:4 频率比、BL8、全 JEDEC 时序 CSR）。
2. 建立 UVM 验证骨架，并编写一个**JEDEC 合规的 pin-level DDR4 模型 + 全时序 SVA**，
   在拿到商用 VIP/颗粒模型之前替代当前的私有协议模型。
3. PHY 侧：并行启动 RFQ（或确认 foundry DDR IO 库），尽早拿到 DFI 时序参数。
