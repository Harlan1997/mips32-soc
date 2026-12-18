# TSMC N28 自研 DDR4 Controller + PHY IP 立项评估与计划

> 分支：`feature/ddr4-ip-eval`　日期：2026-12-18
> 前置文档：[ddr4_asic_ip_evaluation.md](ddr4_asic_ip_evaluation.md)（方案对比）

## 0. 已冻结的立项输入

| 项目 | 决定 |
|---|---|
| 工艺 | TSMC N28（建议首选 **HPC+**，其他变体在后续版本移植） |
| PHY | **全自研**（数模混合硬核） |
| 商业模式 | 用于自有 SoC，**同时对外授权** |
| 速率 | DDR4-2133 / 2400（向下兼容 1600/1866） |
| 位宽 | x32、x64，各自可加 ECC（x40 / x72） |
| 验证资源 | **没有**商用 DDR4 VIP，**没有**颗粒厂商仿真模型 |

## 1. 总体结论

- **可行，但这是一个约 28 人、30 个月、两次 test chip 的项目。** 难度主要在 PHY，以及“没有厂商模型”带来的协议理解风险。
- 因为没有 VIP 和颗粒模型，**真实 DRAM 颗粒就是最终 golden**。计划中设一道硬门槛：
  **TC1 流片前，自研 controller 必须先在 FPGA 上和至少 3 家厂商的真实颗粒/SODIMM 跑通**。
- 对外授权还要求：TSMC9000 合规、多颗粒互通的硅报告、PVT 特性化、ESD/LU/可靠性报告，以及**专利 FTO 审查**
  （DDR PHY 和训练领域专利很密集）。这些必须从一开始就进入计划，不能事后补。
- 现有仓库的 `rtl/ddr/` 只保留为 legacy 参考路径。商用 IP 在新目录独立开发。

## 2. 产品定义（v1.0 授权版）

| 项目 | v1.0 | v2.0 规划 |
|---|---|---|
| 速率 | DDR4-1600/1866/2133/2400 | 2666/3200 |
| 位宽 | DFI/PHY 按 byte lane 切片：x16/x32/x64，ECC 再加 1 个 lane；**PHY 编译参数 4–9 个 DBYTE** | — |
| rank / 拓扑 | 1–2 rank；component（颗粒直贴）、UDIMM、SODIMM | RDIMM（RCD）、LRDIMM、3DS |
| 协议 | BL8/BC4 OTF、MR 全可编程、FGR 1x/2x/4x、ZQCS/ZQCL、SR/PD、MPR、PDA、ODT 控制、DM 或 DBI | CRC、CA parity、geardown、MPSM |
| 训练 | write leveling、read gate、read/write eye per-bit deskew、PHY 与 DRAM 双侧 VrefDQ 训练、周期性 VT 补偿 | — |
| RAS | x72 SECDED、scrub、错误注入、错误地址日志、中断 | inline ECC（x32 无 ECC 颗粒场景） |
| 接口 | 多端口 AXI4（1–4 口）+ APB CSR；controller↔PHY 为 **DFI 4.0**（1:4 频率比；1:2 可选） | DFI 5.0 / LPDDR4 复用 |
| 频率 | DDR4-2400：CK 1200 MHz，DFI 300 MHz；DDR4-2133：DFI 266 MHz | — |

**对自有 SoC 的说明**：现在 SoC 的 sys_clk 是 200 MHz，DDR 入口是 64-bit AXI，峰值约 1.6 GB/s。
x32 DDR4-2400 的峰值是 9.6 GB/s，对现有 SoC 已有很大富余。SoC 端建议用 **x32 + ECC（x40）**；
x64/x72 是给授权客户用的配置，在 TC2 上做完整验证。

## 3. 架构

```mermaid
flowchart LR
    subgraph CTRL["DDR4 Controller (soft RTL)"]
        AXI["AXI4 ports x1-4"] --> ARB["QoS arbiter"] --> MAP["Address map"]
        MAP --> CQ["CAM cmd queue"] --> SCH["Per-bank FSM + timing engine + scheduler"]
        WDB["Write buffer + ECC enc"] --> DFIA
        SCH --> DFIA["DFI 4.0 1:4"]
        DFIA --> RDB["Read reorder + ECC dec"]
        MNT["Init / REF / ZQ / power / training seq"] --> SCH
    end
    subgraph PHY["DDR4 PHY (hard macro, N28)"]
        PD["PHY digital: DFI, training engine, VT tracking, BIST, CSR"]
        MST["Master: PLL, ZQ cal, bias, VREF, DLL master"]
        AC["AC lane: CK, CMD/ADDR, CS/CKE/ODT"]
        DB["DBYTE lane x4-9: DQ x8, DQS, DM/DBI"]
        PD --> AC
        PD --> DB
        MST --> AC
        MST --> DB
    end
    DFIA --> PD
    AC --> PINS["DDR4 pins"]
    DB --> PINS
```

### 3.1 PHY 在 N28 上的关键设计点

| 子模块 | 设计要点 | 主要风险 |
|---|---|---|
| POD12 TX | VDDQ=1.2 V，用 1.8 V 厚氧器件；ZQ 校准的分段 240 Ω 单元，Ron 34/48 Ω，ODT 34–240 Ω；可调摆率 | 不同 PVT 下的阻抗精度和摆率 |
| RX | DQ 单端比较器 + 内部可训练 VREF；DQS/CK 差分接收 | 2400 下的输入灵敏度和占空比失真 |
| ZQ | 外接 240 Ω、比较器、PU/PD 二分校准 FSM、周期性更新 | 比较器失调 |
| PLL | 环形 PLL，输出 1200 MHz 和 2400 MHz（串行化） | 抖动预算：DDR4-2400 的 tJIT(per) 只有几十 ps 量级 |
| 延迟 | master DLL 锁定 1 tCK；slave 粗调 + 相位插值细调。DDR4-2400 的 UI 是 417 ps，per-bit deskew 步进目标 ≤ 8 ps | 线性度、VT 漂移、面积和功耗 |
| SerDes | 8:1 / 4:1 串行化与解串、DQS gating、读 FIFO | 时序收敛 |
| 训练引擎 | 硬件 FSM 顺序执行各训练步骤，CSR 可覆盖每一步（便于授权客户调试）；不引入嵌入式 MCU，降低交付复杂度 | 训练算法的鲁棒性 |
| DFT/BIST | IO 环回、内部 PRBS 环回、眼图扫描（eye scan）、ATPG 和 boundary scan 兼容 | — |

## 4. 没有 VIP/厂商模型时的验证策略（最关键）

| 层次 | 手段 | 作用 |
|---|---|---|
| L0 规范 | JESD79-4（JEDEC 免费注册下载）+ DFI 4.0 规范；建立**规范条款追溯矩阵**：每条时序/功能对应一个 check ID 和 test ID | 把“规范 = golden”落到可审计的条目 |
| L1 自研 DRAM 模型 | SystemVerilog pin-level DDR4 模型：全部命令、MR 解码、BL8/BC4、CL/CWL/AL/PL、MPR、write leveling 响应、VrefDQ 训练模式、PDA、ODT、刷新、SR/PD；内置全部 AC 时序违规检查；可随机化 tDQSCK/偏斜/延迟 | 替代颗粒厂商模型；**必须由不写 controller 的人独立编写**（双人独立实现，避免同一误解两边一致） |
| L2 协议检查 | 绑定在 pin 和 DFI 上的 SVA（JEDEC 时序、DFI 握手、频率比相位），并做 formal 证明（调度器不会违规、AXI ID 顺序正确） | 发现违规，不依赖测试用例碰巧触发 |
| L3 UVM | 自研 AXI/APB/DFI agent，scoreboard 用参考内存模型，约束随机 + 覆盖率收敛 | 代替商用 VIP |
| L4 第二意见 | 和开源实现交叉比对（LiteDRAM / UberDDR4 的命令时序和初始化序列），作为对规范理解的参考，不作为 golden | 交叉验证规范理解 |
| L5 FPGA 真实颗粒 | AMD UltraScale+ MIG 的 **PHY-only 模式**（厂商 PHY + 训练）+ 自研 controller（写一个 DFI→MIG native 适配层），对接 Micron/Samsung/SK hynix/CXMT 的颗粒和 SODIMM，跑长时间 memtest 和压力测试 | **真实 DRAM 作为 golden**；TC1 流片前的硬门槛 |
| L6 PHY 模拟 | TSMC N28 PDK SPICE、PVT/蒙特卡洛；DRAM 用公开 IBIS 模型做通道仿真；用 real-number model（RNM）把 PHY 模拟部分接入数字仿真 | 模拟电路签核 |
| L7 硅 | TC1/TC2 评估板：多厂商颗粒、SODIMM/UDIMM、shmoo、内建眼图、PVT、长时间压力测试、HTOL/ESD/LU | 授权需要的硅证据 |

> [!IMPORTANT]
> “没有厂商模型”的主要风险是**对规范的系统性误解**：模型和 controller 犯同样的错，仿真全过，硅上失败。
> 缓解手段只有三个：独立编写模型、条款追溯矩阵、TC1 前完成 FPGA 真实颗粒互通。三项缺一不可。

## 5. 团队与进度

### 5.1 团队（峰值约 28 人）

| 角色 | 人数 |
|---|---|
| Controller 设计 | 4 |
| PHY 数字（DFI、训练、VT、BIST） | 3 |
| 验证（模型、UVM、formal、FPGA） | 6 |
| 模拟电路（IO、ZQ、PLL、DLL/PI、VREF、RX） | 6 |
| 版图 | 4 |
| PD/STA/DFT/硬核签核 | 3 |
| 评估板/实验室/特性化 | 2 |
| 软件（驱动、训练调试工具）、文档/QA/项目管理 | 2 |

### 5.2 里程碑

```mermaid
flowchart LR
    M0["M0-3 规格冻结 + DRAM 模型 + FPGA 平台"] --> M1["M3-10 Controller/PHY 数字 RTL, 模拟电路设计"]
    M1 --> G1{"M10 门槛: FPGA 三家颗粒互通"}
    G1 --> TC1["M12-13 TC1 流片 (CyberShuttle, x32+ECC)"]
    TC1 --> B1["M16-21 TC1 bring-up / 特性化"]
    B1 --> TC2["M21-22 TC2 流片 (修正 + 完整 x72 + 2rank)"]
    TC2 --> B2["M25-28 TC2 特性化 / 可靠性"]
    B2 --> R["M28-30 v1.0 授权发布 + 自有 SoC 量产集成"]
```

- 自有 SoC 可以在 TC1 硅验证通过后（约 M20）开始集成，但要承担风险。
- TC1 只做 x32+ECC（5 个 DBYTE），以控制面积和成本。lane 切片架构保证可以扩展到 9 lane。TC2 验证 x72 完整配置。

## 6. 授权交付件清单

| 类别 | 交付件 |
|---|---|
| Controller | RTL（可加密）、参数化配置工具、IP-XACT、SDC、UPF、lint/CDC/RDC 报告、覆盖率报告、综合参考脚本 |
| PHY 硬核 | GDS、LEF、LIB（多 corner）、Verilog 行为/时序模型、CDL、IBIS（PHY IO）、DRC/LVS/ERC/ANT 报告（TSMC 官方 deck）、EM/IR、ESD/LU 报告 |
| 集成 | 集成手册、bump/封装/PCB 布线指南、参考评估板设计、SI/PI 指南 |
| 软件 | 初始化和训练驱动、CSR 手册、调试工具（眼图、shmoo） |
| 质量 | 硅验证报告（多厂商互通、PVT）、特性化报告、可靠性报告、TSMC9000 合规材料、release notes / errata |
| 法务 | 专利 FTO 报告、开源成分清单（应为零）、出口合规 |

## 7. 主要风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| 规范误解（无厂商模型） | 高 | §4 的 L1 独立模型 + L0 追溯矩阵 + L5 FPGA 门槛 |
| PHY 模拟电路（IO/PLL/DLL）一次流片不成功 | 高 | TC1 带测试结构和充分的旁路/调节手段；预算 TC2 |
| 专利侵权（DDR PHY/训练相关） | 高 | 立项即启动 FTO 审查，架构设计上规避已知专利 |
| 2400 档位的时序/抖动余量 | 中 | 2133 作为保底；PLL/DLL 抖动预算在规格阶段冻结 |
| 授权客户的工艺变体和金属层选项不同 | 中 | v1.0 只支持 N28 HPC+ 一种金属层方案，其他按客户需求移植 |
| 团队里缺少有 DDR PHY 经验的模拟工程师 | 高 | 关键岗位必须招到有量产经验的人，或者请顾问 |

## 8. 本仓库可以立即开始的工作

这些都是纯数字工作，不依赖 PDK：

1. **规格**：`docs/ddr4ip/` 下的 controller 微架构规格、PHY 数字规格、DFI 参数表、CSR 规格、JESD79-4 条款追溯矩阵。
2. **L1 DRAM 模型 + L2 SVA**：`tb/ddr4ip/models/`，按追溯矩阵逐条实现；并用现有 legacy controller 做第一轮对拍
   （预计会暴露 §2 评估中指出的 BL8/CL 缺口，正好用来检验模型本身）。
3. **Controller v2 RTL**：`rtl/ddr4ip/ctrl/`，从时序引擎和 bank 状态机开始。
4. **PHY 数字 RTL + 模拟部分的 RNM 行为模型**：`rtl/ddr4ip/phy/`，用于训练 FSM 的早期开发。
