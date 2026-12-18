# DDR4-Lite IP 可行性评估

> 分支：`feature/ddr4-ip-eval`（基于 `v4.2.0` / `2cee036`）
> 日期：2026-12-18
> 结论：**可行，推荐方案 A（DLL-off 低速 DDR4-Lite，自研 controller + 自研数字 PHY）**，
> 估算 8–11 人周达到“pin-level JEDEC 模型 + FPGA 板级 memtest”标准。

## 1. 目标定义（“标准不需要太高”的具体化）

| 项目 | DDR4-Lite 目标 | 不做（明确排除） |
|---|---|---|
| 器件 | 单颗 x16 DDR4，单 rank，2 BG × 4 bank | 多 rank、DIMM、x4/x8、3DS |
| 速率 | DLL-off 模式，CK 100–125 MHz（200–250 MT/s，峰值 ≈0.4–0.5 GB/s） | DDR4-1600 及以上 DLL-on 速率 |
| 突发 | BL8 固定（MR0 BL=00），部分写用 DM_n | BC4 OTF、CRC、DBI |
| 训练 | 上电 ZQCL；基于 MPR 的读捕获相位/周期训练 | Write leveling、per-bit deskew、Vref DQ 训练（使用固定 MR6 值） |
| 维护 | 自动 refresh、周期 ZQCS、self-refresh（已有） | 温控刷新、PDA、MPSM |
| ECC | 沿用现有 SECDED 旁路选项（仅 sideband 模型） | x16 上真实 ECC 颗粒 |
| 验证标准 | pin-level JEDEC 行为模型 + SVA 时序检查 + FPGA 板级 memtest | ASIC IO/SI/PI 签核、STA 签核 |

DLL-off 是 JEDEC DDR4 定义的模式（tCK(DLL_OFF) 约 8–20 ns，即 50–125 MHz，具体以
所选器件 datasheet 为准）。代价是 tDQSCK 不再受 DLL 锁定、读数据相对 CK 漂移较大，
因此必须有一个简单的读捕获训练；但 PHY 不再需要精细延迟线和 write leveling，
可以完全用标准单元 + PLL 多相时钟实现，这是“低标准”方案成立的关键。

## 2. 现状评估（仓库已有内容）

| 模块 | 文件 | 结论 |
|---|---|---|
| AXI→DFI controller | [axi_ddr4_dfi_controller.v](../rtl/ddr/axi_ddr4_dfi_controller.v) (887 行) | **可复用框架**：bank 开行表、tRCD/tRP/tRAS/tRRD/tFAW/tWTR、refresh、MRS+ZQ 初始化、self-refresh、ECC、APB 状态都在 |
| 64-bit FR-FCFS 队列 | [axi_ddr4_dfi_queue.v](../rtl/ddr/axi_ddr4_dfi_queue.v) | 可复用；64B cache line = 4 个 BL8，天然匹配 |
| 时序 CSR/调度 | [ddr4_cmd_scheduler.v](../rtl/ddr/ddr4_cmd_scheduler.v) | 可复用，需增加 CL/CWL/tCCD 等字段 |
| PHY | [ddr4_phy_wrapper.v](../rtl/ddr/ddr4_phy_wrapper.v) | **综合时为空壳**（`dfi_init_complete=0`、DQ 高阻），仿真时用 tb 内 `dfi_phy_stub` |
| DRAM 模型 | [ddr4_dram_behavioral.sv](../tb/models/ddr4_dram_behavioral.sv) | 与 stub 配套的私有协议模型，非 JEDEC |
| SVA | [ddr4_dfi_jedec_checker.sv](../tb/sva/ddr4_dfi_jedec_checker.sv) | 有 DFI 规则和部分 bank 时序，无 tCCD/BL8/CL 检查 |

基线回归（本分支，VCS X-2025.06）：`run_dfi_gate`、`run_jedec_timing_gate`、
`run_memtest_gate`、`run_ecc_inject_gate`、`run_selfrefresh_gate` 全部 PASS。

### 2.1 关键缺口（为何现有代码还不是“真 DDR4”）

1. **每 32-bit word 发一次 CAS**（`ST_READ_ISSUE`/`ST_WRITE_DATA`），而 MR0 写的是 BL8。
   真实 DDR4 一次 CAS 传 8 拍 × 16 bit = 16 B，且 CAS 间隔受 tCCD_S/L(4/5 ck) 约束。
   现有 controller、stub、DRAM 模型三者共享同一个私有协议，所以 gate 能过，但接真实颗粒会失败。
2. **没有 CL/CWL 延迟**：读数据靠 stub 的 `RD_LATENCY=2`，写数据和 WRITE 命令同拍发出；
   真实器件 DLL-off 下需要 CWL 后写、CL-1 后读（以 datasheet 为准），并带 DQS preamble/postamble。
3. **地址映射按 word**：`col` 只有 7 位且低位不是突发序号；x16 DDR4 需要 10 位列地址
   （A2:A0 为突发起始，BL8 时置 0）、最多 17 位行地址（取决于容量）。
4. **初始化时间为象征值**：缺 RESET_n 200 µs、CKE 500 µs、tXPR、tMOD、tZQinit=1024 ck；
   MR1 写的是 DLL enable，与 DLL-off 方案相反。
5. **PHY 无可综合实现**：无 ODDR/IDDR、无 DQS 生成/捕获、无训练、无 IO 方向控制。

## 3. 方案对比

| 方案 | 描述 | 工作量 | 风险 | 评价 |
|---|---|---|---|---|
| **A. DDR4-Lite（推荐）** | 现有 controller 改 BL8 + 自研 DLL-off 数字 PHY | 8–11 人周 | 中：DLL-off 下 tDQSCK 漂移，需要读训练 | 满足“低标准”，完全自主，可上 FPGA |
| B. 厂商 PHY + 现有 controller | ASIC 用 Synopsys/Cadence PHY，FPGA 用 MIG/Lattice | controller 4–6 人周 + 集成 | 依赖授权/RFQ（仓库文档已标记 `PHY_NOT_SELECTED`） | 产品级路线，与“低标准”不符 |
| C. 整体用开源 IP（如 LiteDRAM） | Migen 生成，替换现有 controller | 3–5 人周集成 | 语言/验证体系不一致，丢失现有 APB/ECC/FR-FCFS 投入 | 仅作参考或对拍 |
| D. DLL-on DDR4-1600 自研 PHY | 需要延迟线、write leveling、per-bit deskew | 6 个月以上 | 高 | 不建议 |

## 4. 推荐方案 A 架构

```mermaid
flowchart LR
    AXI["SoC AXI 64b (sys_clk 200MHz)"] --> Q["axi_ddr4_dfi_queue (FR-FCFS)"]
    Q --> CDC["axi_async_bridge"]
    CDC --> C["axi_ddr4_dfi_controller v2 (BL8, CL/CWL, ddr_clk 100-125MHz)"]
    C -- "DFI 1:1, 32b/ck" --> P["ddr4_lite_phy (ODDR/IDDR, DQS gen, read-capture train)"]
    P --> PADS["DDR4 x16 pins"]
    PLL["PLL: ck0 / ck90 / ck180 / ck270"] --> P
    PADS --> M["tb: JEDEC BL8 DRAM model + SVA"]
```

- **频率比**：DFI 1:1（controller 时钟 = DRAM CK），每 ck 32 bit（x16 DDR）。BL8 = 4 ck 数据。
  这样 controller 时序参数全部以 ck 计，最简单。
- **时钟域**：DDR 域 100–125 MHz 独立于 sys_clk 200 MHz，复用现有 `axi_async_bridge`。
- **写路径**：CK 由 ck0 经 ODDR 输出；DQS 用 ck0 相位输出，DQ/DM 用 ck270（−90°）输出，
  使 DQS 边沿落在 DQ 眼中心；1 ck 写 preamble 由 PHY 生成。
- **读路径（低标准关键点）**：不用 DQS 作捕获时钟，改为在 PHY 内用 4 相时钟中选一相 +
  整周期延迟采样 DQ，再同步回 ck0。上电后通过 MR3 MPR 模式读固定 pattern（0101…）扫描
  {相位 0–3} × {周期 0–N}，选中窗口中心。每次 ZQCS 后可选做一次快速复训。
- **IO 抽象**：`ddr4_lite_io_cell`（ODDR/IDDR/三态）做薄封装，仿真用 RTL、FPGA 映射到原语、
  ASIC 映射到 IO 库，保持 vendor-neutral 边界。

## 5. 工作分解与估算

| # | 工作包 | 主要改动 | 人周 |
|---|---|---|---|
| 1 | JEDEC BL8 DRAM 模型 + SVA | 重写 `ddr4_dram_behavioral`：BL8、CL/CWL、DQS preamble、MPR、tCCD/tRCD/tRP/tWR/tRFC 违规报错；DLL-off 下 tDQSCK 可随机化 | 1.5 |
| 2 | Controller BL8 化 | AXI 突发拆成 16B 块；一个 CAS 对应 4 ck 数据；tCCD_S/L、tRTW/tWTR_S/L、tRTP、tWR 按 BL8 计；DM 部分写；读数据重排；新地址映射 | 2.5–3 |
| 3 | 初始化 / MRS 修正 | JEDEC 上电序列（FAST_MODE 缩放）、DLL-off 的 MR1/MR0、tMOD/tXPR/tZQinit；CSR 化 CL/CWL | 1 |
| 4 | DDR4-Lite PHY | ODDR/IDDR 封装、CK/DQS/DQ 发送、读相位采样、MPR 训练 FSM、`dfi_init_complete` | 2–3 |
| 5 | 集成与回归 | `ddr_subsys_wrapper` 接 PHY、CDC、现有 5 个 gate 迁移到新模型、Linux/QEMU 对拍不回退 | 1 |
| 6 | FPGA 板级验证（可选） | 约束、IO 标准（SSTL12/POD12）、memtest 固件 | 1–2 |
| | **合计** | | **8–11（含 FPGA）** |

## 6. 风险与缓解

| 风险 | 影响 | 缓解 |
|---|---|---|
| 部分 DDR4 器件对 DLL-off 支持有限或参数不全 | 读数据窗口不稳定 | 选型时确认 datasheet 的 DLL-off 章节；读训练留足相位/周期扫描范围 |
| tDQSCK 随温度/电压漂移 | 长时间运行后读错误 | ZQCS 时周期性复训；ECC 状态用于监控 |
| BL8 改造影响现有 FR-FCFS 队列和 L2/Linux 回归 | 系统回归退化 | 保留旧路径宏 `SOC_DDR4_LEGACY_WORD_CAS`，新旧路径并行跑 gate |
| 带宽降低（≈0.4–0.5 GB/s 峰值） | Linux 性能 | 对当前 MIPS32 单/双核足够；需要更高带宽时转方案 B |
| 板级 SI（无 write leveling） | 写失败 | 单颗点对点、CK 与 DQS 等长布线；FPGA 上先用 ODDR 相位微调 |

## 7. 验收标准（DDR4-Lite）

1. 新 JEDEC 模型 + SVA 下 0 时序违规；BL8 读写、部分写、row hit/miss、refresh、self-refresh、
   ZQCS、MPR 训练全部覆盖。
2. 现有 DDR gate（dfi/jedec_timing/memtest/ecc_inject/selfrefresh）迁移后全 PASS。
3. `ddr_subsys_wrapper` 在 `SYNTHESIS` 下不再是空壳：Yosys/DC 可综合、Verilator lint 通过。
4. SoC smoke + `SOC_USE_DFI_DDR_SUBSYS` 下固件 memtest 通过；Linux 差分不回退。
5. （可选）FPGA 板上 memtest 连续运行无错误。

## 8. 建议的下一步

1. 先做工作包 1（JEDEC BL8 模型）：它会让现有 controller 的协议缺口在仿真中暴露出来，
   之后的 controller/PHY 改造都以它为准。
2. 确认目标器件（或 FPGA 开发板型号）以固定 DLL-off 下的 CL/CWL 和 tDQSCK 范围。
