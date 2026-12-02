# v2.0 改造方案：工业边缘网关 Linux SoC（双核 SMP）

> 基线：`frontend-signoff-v1.0`（`8324455`）。v1.0 保持冻结，v2.0 在新分支 `v2-gateway` 上开发。
> 范围：仅前端 RTL 设计与验证（不含 DFT 插入、APR、STA 签核、厂商硬核替换，不跑重内存综合）。
> 状态：**`v2.0-rc7`（F0–F5 + F7 全闭环完成：双核 MESI RTL 已完整启动真实 Linux 6.6.0 SMP 至用户态 `/init` 并干净停机（83.50M 周期、0 Oops/0 Panic/0 AXI 违规、`SCU snoops=377073 interventions=21894 upgrades=6225`），依次通过 `smp: Brought up 1 node, 2 CPUs`、`MIPS32_SOC_SMP_ONLINE_0_1_PASS`、`MIPS32_SOC_SMP_AFFINITY_MIGRATE_PASS`（Core 0/1 真实跨核迁移）、`MIPS32_SOC_GATEWAY_I2C_PASS`（`/dev/i2c-0` + `i2c-ocores` + VIC[6]）、`MIPS32_SOC_GATEWAY_ETH_NET_PASS`（`eth0` MAC `02:00:00:20:26:01` + `ethoc` MDIO PHY0 + IPv4 UDP 环回）与 `GATEWAY_SMP_LINUX_USERSPACE_GATE_PASS`；剩余可选待办：F6 双核性能基准对比）**。

---

## 1. 产品定义

| 项 | v1.0（冻结） | v2.0 目标 |
| :--- | :--- | :--- |
| 定位 | 单核 Linux SoC 前端基线 | 工业边缘 / 网络网关 Linux SoC |
| CPU | 1× MIPS32r2 + MMU/FPU/EJTAG | **2× MIPS32r2 SMP**，硬件 D-cache 一致性 |
| 软件 | 单核 Linux | **SMP Linux（`CONFIG_SMP`，`nr_cpus=2`）** |
| 时钟 | 单主时钟 | CPU/L2 · AXI/DDR · APB · ETH TX/RX · JTAG 异步分域 |
| 互联 | 5M×5S AXI Crossbar | 加超时防挂死、QoS、两核 + DMA + ETH 主端口 |
| DDR4 | 编译期固定时序 | APB CSR 可编程时序 + Self-Refresh + 浅调度队列 |
| 新外设 | — | **Ethernet MAC（RMII，含 MDIO + SG-DMA）**、**I2C Master** |
| 明确不做 | — | 4 核及以上、L1 I-cache 硬件一致性、DMA 硬件 IO 一致性（v2.0 用软件维护）、USB/PCIe/SDIO、显示 |

---

## 2. 现状盘点：双核已有的原型（需要升级，不是从零开始）

仓库里已有一套 opt-in 的 `ENABLE_DUAL_CORE` 原型：

| 已有 | 文件 | 现状评估 |
| :--- | :--- | :--- |
| Core1 封装 | `rtl/cpu/dual_core_axi_subsystem.v` | Core1 的 I/D 读通道仲裁到**一个** AXI 主端口，并**占用了 crossbar 的 `ext` 主端口（slot 4）** |
| 一致性 | `rtl/cache/dcache.v`（`ENABLE_COHERENCY`） | **写穿透 + 广播失效**：一致性模式下所有 store 走 uncached，对端按地址失效。正确但写性能很差，相当于没有写回 cache |
| LL/SC | `rtl/cpu/mips_cpu.v` | 对端 store 命中同一 cache line 时清除 reservation |
| IPI / TLB shootdown | `rtl/perips/apb_mmu_ipi_status.v` | 有 shootdown 协议与门禁 |
| 门禁 | `dual-core-soc-gate`、`dcache-coherency-gate`、`coherency-stress-gate`、`llsc-coherency-gate`、`dual-core-mmu-shootdown-gate` | 可作回归基线继续使用 |

**已知 Bug（P0 首个修复）**：`rtl/cpu/mips_cp0.v:295` 的 `EBase.CPUNum` 使用了全局宏 `` `SOC_CP0_CPUNUM ``（=0），而不是模块参数 `CPUNUM`。导致两个核读 `EBase` 都得到 `CPUNum=0`（只有 `RDHWR` 路径用了参数）。MIPS Linux SMP 靠 `EBase.CPUNum` 识别核号，P0 立即修复。

---

## 3. 目标架构

```mermaid
flowchart TD
    subgraph CPU["CPU 集群（clk_cpu）"]
        C0["Core0 + L1I/L1D"]
        C1["Core1 + L1I/L1D"]
        SCU["SCU 侦听控制单元（MESI，含 snoop filter / 全局 LL/SC 监视）"]
        L2["共享 L2（inclusive）"]
        C0 --> SCU
        C1 --> SCU
        SCU --> L2
    end
    L2 --> AXB["AXI 异步桥"]
    AXB --> XBAR["AXI Crossbar（clk_axi）：超时 / QoS"]
    DMA["APB-AXI DMA"] --> XBAR
    ETH["ETH MAC SG-DMA"] --> XBAR
    JTAG["JTAG 调试主端口"] --> XBAR
    XBAR --> DDR["DDR4 控制器（CSR 可编程）"]
    XBAR --> SRAM["Boot SRAM / ROM / QSPI"]
    XBAR --> APBB["APB 异步桥（clk_apb）"]
    APBB --> PER["UART · Timer · WDT · GPIO · I2C · ETH CSR · DDR CSR · IPI/Mailbox · VIC×2"]
```

关键设计决策（已批准）：

1. **一致性协议：SCU + MESI 侦听**（类似 Cortex-A9 MPCore），基于 blocking `dcache.v` + 共享 inclusive L2（`P3_GATEWAY_SMP`）；non-blocking L1 + 一致性推迟到 v2.x。
2. **IO 一致性**：v2.0 中 DMA / ETH 走**非一致路径**，由 Linux `dma_map_*` 做软件 cache 维护；SCU 预留 ACP 端口给 v2.x。
3. **中断**：每核独立 VIC / CPU 接口，外设中断支持 affinity 路由；IPI 改成每核 set/clear 寄存器 + mailbox；CP0 Count/Compare 每核私有。
4. **启动协议**：Core1 复位后停在 BootROM 的 spin-table（WAIT + mailbox 轮询），Core0 写入入口地址并发 IPI 释放 Core1。
5. **软件兼容策略**：新外设寄存器映射兼容 Linux 主线驱动（clean-room RTL）：
   - Ethernet MAC 兼容 `ethoc`（RMII 100M + MDIO + SG-DMA）
   - I2C 兼容 `i2c-ocores`
   - UART 保持 16550

---

## 4. 分阶段路线图

| 阶段 | 内容 | 主要改动文件 | 验收门禁（新增 / 沿用） |
| :--- | :--- | :--- | :--- |
| **P0 准备** | 拉出 `v2-gateway` 分支；修 `EBase.CPUNum` bug；Yosys 综合试跑，摸 v1.0 面积和单元基线 | `mips_cp0.v`、`scripts/synth/` | `dual-core-soc-gate`（两核 CPUNum 分别为 0/1）、`synth-baseline-report` |
| **P1 双核 SMP 一致性** | 新增 SCU + MESI；L1D 改为写回一致性；去掉“一致性模式 store 走 uncached”；Core1 分配独立主端口；全局 LL/SC 监视器 | 新增 `rtl/cpu/scu_mesi.v`；改 `dcache.v`、`dual_core_axi_subsystem.v`（→ `cpu_cluster.v`）、`mips_soc_impl.v`、`axi_crossbar.v`（`N_M` 加 1） | `scu-mesi-formal-gate`、`coherency-litmus-gate`、`coherency-stress-gate`、UVM 一致性记分板 |
| **P2 SMP 系统** | 每核 VIC / IRQ affinity；IPI + mailbox；spin-table 启动；BootROM 双核启动流程 | `apb_vic.v`、`apb_mmu_ipi_status.v`（→ `apb_smp_ctrl.v`）、BootROM 固件 | `smp-boot-gate`、`smp-linux-boot-gate`（`Brought up 2 CPUs`） |
| **P3 互联健壮性** | Slave 超时自动回 SLVERR/DECERR；按主端口配 QoS 优先级；复位 / 关钟前的总线排空握手（Q-Channel 风格） | `axi_crossbar.v`、新增 `axi_timeout_guard.v`、`soc_clk_rst_ctrl.v` | `axi-timeout-gate`、`qos-arb-gate`、`ras-fault-injection-gate` |
| **P4 时钟 / 复位分域 + DFT-ready** | `soc_clk_rst_ctrl` 接入 `soc_chip_top`；CPU / AXI / APB / ETH / JTAG 分域并插 AXI/APB 异步桥；分级复位；`scan_mode` / `dft_cg_en` 穿透 | `soc_chip_top.v`、`mips_soc_impl.v`、新增 `axi_async_bridge.v` / `apb_async_bridge.v`、SGDC | `SPYGLASS_TOP=soc_chip_top` Lint / CDC / RDC **0 ERROR**、`clk-rst-lp-gate` |
| **P5 DDR4 可编程** | `tRCD/tRP/tRAS/tRFC/tREFI/tFAW` 等参数接入 APB CSR；Self-Refresh 进出；4~8 深命令队列 + FR-FCFS | `axi_ddr4_dfi_controller.v`、`apb_ddr4_status.v` | `ddr4-jedec-timing-gate`、`ddr4-memtest-gate`、`ddr4-selfrefresh-gate`、`stream_memcpy` |
| **P6 网关外设** | **I2C Master**（兼容 `i2c-ocores`）；**ETH MAC**（兼容 `ethoc`，RMII 50 MHz，MDIO，TX/RX 描述符环 SG-DMA，CRC32，TX/RX CDC） | 新增 `rtl/perips/apb_i2c_master.v`、`rtl/perips/eth_mac/*`、pad wrapper | `i2c-unit-gate`、`eth-loopback-gate`、`eth-dma-ring-gate`、UVM `eth_agent` / `i2c_agent` + RAL |
| **P7 系统闭环** | 双核 Linux 下 ping / iperf 收发包、i2c-tools 读 EEPROM、WDT / 总线超时恢复；产品配置矩阵加 `P3_GATEWAY_SMP` | `docs/product_config_matrix.md`、vPlan JSON、CI | `gateway-smp-linux-e2e-gate`、`product-config-matrix-gate`（4/4）、`vplan-traceability-gate`、冻结 `frontend-signoff-v2.0` |

---

## 5. 已批准决策记录

1. **SMP 缓存基线**：基于 blocking `dcache.v` + 共享 inclusive L2（`P3_GATEWAY_SMP`）；NB 留给单核高性能配置。
2. **IO 一致性**：v2.0 采用 Linux 软件 cache 维护，SCU 预留 ACP 端口。
3. **外设驱动兼容性**：Ethernet MAC 兼容 `ethoc`，I2C 兼容 `i2c-ocores`（clean-room RTL）。
4. **以太网接口**：RMII 100M 先行（RGMII 1000M 留到 v2.x）。
5. **实施启动**：本方案落盘为 `docs/v2_gateway_dual_core_plan.md`，并在 `v2-gateway` 分支立即执行 P0。

---

## 实施进展与实测基准（v2.0-rc8，F0–F7 全部闭环）

- **`v2.0-rc6`（F0–F5）**：vPlan 门禁加固（`STALE_PASS` + 禁用错误正则）、cache/DDR4 广度回归、D-cache MESI dirty-alias 修复、全 SoC AXI 协议检查器 + SCU MESI 遥测、DDR4 APB CSR（`0x4000_6100`）+ JEDEC `SRE`/`tXS` + `timeout_inhibit` + VIC[9]。
- **`v2.0-rc7`（F7）**：真实双核 MESI RTL（`P3_GATEWAY_SMP`）启动 Linux 6.6.0 SMP 至用户态 `/init`（`GATEWAY_SMP_LINUX_USERSPACE_GATE_PASS`，零 Oops/Panic/AXI 错，`SCU_MESI_TELEMETRY snoops=377073 interventions=21894 upgrades=6225`）。
- **`v2.0-rc8`（F6）**：双核 SMP vs 单核性能与 ETH SG-DMA 吞吐实测闭环（`make gateway-smp-perf-gate` + `make perf-stream-memcpy-gate`，均通过 `SCU_MESI_TELEMETRY_PASS` 与 `FULL_SOC_AXI_CHECKERS_PASS`）：

### F6 真实 RTL 基准汇总（`P3_GATEWAY_SMP`，Boot SRAM，裸机）

| 基准项 | 单核 Cycles | 双核 Cycles | 2C / 1C 加速比 | 关键指标 |
| :--- | ---: | ---: | ---: | :--- |
| **Compute Kernel**（2048 次整型哈希/乘加） | 32,894 | 16,572 | **1.98x** | 1C IPC = 0.499（16,403 条退休指令，并行效率 99.2%） |
| **STREAM Triad**（24,576 B，12 KB 工作集） | 63,878 | 22,927 | **2.79x** | 1C: 0.385 B/cyc（38.5 MB/s @100MHz）；2C: 1.072 B/cyc（107.2 MB/s @100MHz，双倍聚合 L1D 缓存容量带来超线性加速） |
| **MESI Coherency Ping-Pong**（128 次 `M->M` 脏行交接） | — | 5,623 | — | **43.9 cycles / 次脏行交接**（`snoops=2359, interventions=482, upgrades=127`） |
| **ETH SG-DMA Loopback**（8 × 128B = 1,024B 载荷） | — | 4,628 | — | **0.2213 B/cyc**（达 RMII 0.25 B/cyc 线速上限的 88.5%；50MHz RMII 约 **88.5 Mbps** / 100MHz 系统时钟投影 **177.0 Mbps**） |

> 同步复核单核 `make perf-stream-memcpy-gate`（5/5 内核通过，@100MHz）：`stream_copy` 86.2 MB/s、`stream_scale` 71.2 MB/s、`stream_add` 90.6 MB/s、`stream_triad` 69.4 MB/s、`memcpy_word` 87.0 MB/s。

### v2.0 Signoff 覆盖率闭环（`v2.0-rc10`，`make v2-gateway-coverage-gate` PASS）

- **门禁硬约束**：0 checksum mismatch（`UCAPI-EL-MCM`）、0 无效排除 ID、0 覆盖项误排除（`attempts.log` 0 条）、**0 FSM 排除**、6 模块 RAW 均值 ≥ 93%、Signoff 全部 ≥ 99%。
- **排除规模（全 6 模块总计）**：Line 仅 **7** 行（均为防御性 `default:` / 不可达下溢）、FSM **0** 条、Branch 仅 **14** 条、Cond 仅 **51** 条叶子行、Toggle 精确到未翻转 bit。

| 模块 | RAW 综合 | RAW Line | RAW Cond | RAW Toggle | RAW FSM | RAW Branch | Signoff（`-excl_strict`） |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `apb_smp_ctrl` | **99.81%** | 100.00% | 100.00% | 99.24% | — | 100.00% | **100.00%** |
| `scu_mesi` | **98.38%** | 99.34% | 96.58% | 97.78% | **100.00%** | 98.21% | **100.00%** |
| `apb_i2c_master` | **94.14%** | 99.24% | 91.67% | 83.43% | **100.00%** | 96.36% | **100.00%** |
| `eth_mac_top` | **93.90%** | 98.40% | 91.89% | 88.58% | **100.00%** | 90.60% | **100.00%** |
| `scu_axi_bridge` | **93.42%** | 100.00% | 73.68% | 93.41% | **100.00%** | 100.00% | **100.00%** |
| `dual_core_axi_subsystem` | **81.14%** | 100.00% | 92.59% | 31.96% | — | 100.00% | **100.00%** |
| **6 模块均值** | **93.46%** | — | — | — | **100.00%** | — | **100.00%** |

### 全芯片（Whole-Chip）v2.0 Signoff 合并覆盖率（`v2.0-rc11`，`make v2-whole-chip-coverage-gate` PASS）

- **合并来源**：全芯片商用基线（`merged_commercial.vdb`，373 tests）+ 5 个 v2.0 `strict_check` 单元测试（`scu_cov_closure`、`scu_mesi_litmus`、`eth_mac`、`i2c_master`、`smp_boot`），全套使用 `-cm_instr strict_check -cm_hier`（仅监测 DUT RTL，0 testbench 污染）。
- **排除卫生**：**0** checksum mismatch（`UCAPI-EL-MCM`）、**0** 无效排除 ID（`UCAPI-EL-EIBI`/`UCAPI-EL-EIVI`），排除总大小 699 KB（`tb/coverage/v2_whole_chip_exclusions/`）。

| 口径 | SCORE | LINE | COND | TOGGLE | FSM | BRANCH | Functional Groups |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **全芯片 v2.0 RAW（零排除）** | **94.56%** | 98.78% | 92.79% | 93.98% | 92.42% | 94.85% | **100.00%** |
| **全芯片 v2.0 Signoff（`-excl_strict`）** | **99.12%** | 100.00% | 100.00% | 99.76% | 95.85% | 100.00% | **100.00%** |
