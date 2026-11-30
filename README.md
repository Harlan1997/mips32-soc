# MIPS32 SoC Design & Verification Platform

> **当前基线**：`signoff` / `master`（正式发布标签 **`frontend-signoff-v1.0`**，完整发布单见 [`docs/RELEASE_BASELINE.md`](docs/RELEASE_BASELINE.md)）

这是一个完整、模块化、面向商用前端签核的 **32 位 MIPS32 嵌入式 SoC** 软核平台。项目集成了 MIPS32 R2 处理器内核（5 级流水线、CP0、MMU/TLB、BPU、EJTAG 4.10）、L1/L2 Cache（含冷/热复位分离与硬件初始化 FSM）、全互联 AXI4 Crossbar、纯可综合 DDR4 DFI 4.0 存储子系统、标准片内外设，以及覆盖 **Lint / CDC / RDC / VC Formal / X-prop / UVM RAL / RAS 故障注入 / QEMU 全量 Linux 差分 / 商用覆盖率闭合** 的自动化前端验证体系。

---

## 1. 架构总览 (Architecture Overview)

本 SoC 采用 **产品纯可综合顶层 (`soc_chip_top`) + 仿真外置模型 (`filelists/sim.f`)** 的清晰边界分层：

```text
                       +-------------------------------------------------+
                       |                  soc_chip_top                   |
                       | (98 纯可综合 RTL 文件 / filelists/synth.f)       |
                       | Pins: CLK, RST, GPIO, UART, QSPI, JTAG, DDR4x16 |
                       +------------------------+------------------------+
                                                |
                       +------------------------v------------------------+
                       |                  mips_soc_impl                  |
                       +----+-------------------+-------------------+----+
                            |                   |                   |
           +----------------v-----+     +-------v-------+   +-------v-------+
           |    Core Subsystem    |     |  JTAG / EJTAG |   |  SG-DMA Master|
           | - MIPS32 R2 5-Stage  |     |  Debug Subsys |   |  (AXI4 Master)|
           | - CP0 / MMU / TLB    |     |  (sync_2ff    |   +-------+-------+
           | - BPU / MDU / ROB    |     |   CDC bridge) |           |
           | - L1 I$/D$ + L2 Cache|     +-------+-------+           |
           +----------+-----------+             |                   |
                      | (AXI4 I/D)              | (AXI4)            | (AXI4)
                      +-------------------------+-------------------+
                                                |
                                       +--------v--------+
                                       |  axi_crossbar   | (Full AXI4 Interconnect)
                                       +--------+--------+
                                                |
        +----------------+------------------+---+--------------+------------------+
        |                |                  |                  |                  |
+-------v-------+ +------v-------+ +--------v--------+ +-------v-------+ +--------v--------+
| S0 Boot SRAM  | | S4 Boot ROM  | | S3 DDR4 Subsys  | | S2 QSPI Flash | | AXI2APB Bridge  |
| 128 KB        | | 64 KB        | | 128 MB (DFI 4.0 | | XIP / Boot    | +--------+--------+
| (sram_sp_be)  | | (rom_sp)     | | + SECDED ECC)   | | (SPI / QSPI)  |          | (APB)
+---------------+ +--------------+ +-----------------+ +---------------+          |
                                                                                  v
                  +---------------------------------------------------------------+
                  | UART 16550 | Timer | GPIO | SG-DMA | VIC | QSPI CSR | DDR4 CSR | WDT | Boot Status |
                  +---------------------------------------------------------------+
```

---

## 2. 核心子系统与关键特性

### 2.1 处理器与调试 (Core & EJTAG)
- **指令集 (ISA)**：MIPS32 Release 2（含特权 CP0、精确异常、`LL/SC`、位域指令及 10/10 架构合规验证）。
- **流水线与微架构**：经典 5 级流水线（IF → ID → EX → MEM → WB），支持完整 Bypassing/Hazard 控制、可配置分支预测（BPU）、Radix-4 乘除法单元（MDU）以及高性能非阻塞 ROB/Cache 档位（`P2_HIGH_PERF_NB`）。
- **存储管理 (MMU / TLB)**：完整 JTLB + Micro-TLB 与硬件页表遍历（PTW），支持标准 Linux 内核启动与用户态运行。
- **Cache 层次**：独立 L1 I$/D$（支持 parity 错误检测与 `CacheErr` 上报）与可配置 L2 Cache（Write-Through / Write-Back / Non-Blocking），内置 `por_n` 冷复位硬件自动失效 FSM 与 `rst_n` 热复位脏行保持语义。
- **EJTAG 4.10 调试**：集成 `mips_ejtag_unit`（`Debug` / `DEPC` / `DESAVE`、`SDBBP`、`DERET`、单步 `SSt`/`DSS`），配合 IEEE 1149.1 JTAG TAP 与双时钟域 `sync_2ff` 握手桥。

### 2.2 总线与存储子系统 (Interconnect & Memory Path)
- **AXI4 全互联**：`axi_crossbar` 统一仲裁与路由，支持多 outstanding 事务、ID 跟踪与错误响应传播。
- **片上存储封装**：S0 Boot SRAM（128 KB `axi_sram` + `sram_sp_be_wrapper`）与 S4 Boot ROM（64 KB `axi_boot_rom` + `rom_sp_wrapper`），全部存储阵列已抽离为独立可替换工艺宏包装层，可综合 RTL 零 `initial` 块。
- **DDR4 DFI 4.0 子系统 (`rtl/ddr/`)**：纯可综合 AXI4-to-DFI 4.0 控制器（含 JEDEC 时序控制、刷新管理与 32-bit SECDED ECC 纠错/双比特 `SLVERR` 隔离），仿真时通过 `filelists/sim.f` 外接 `dfi_phy_stub` 与 `ddr4_dram_behavioral`。

### 2.3 片内外设与时钟复位 (Peripherals & Clock/Reset)
- **冻结 v1.0 外设集**：16550 兼容 UART、系统 Timer、Watchdog Timer (WDT)、向量中断控制器 (VIC)、32-bit GPIO、Scatter-Gather DMA (SG-DMA)、QSPI XIP 控制器、DDR4 CSR 与 Boot Status 寄存器。
- **时钟/复位控制**：独立 3 级 `reset_sync`（冷/热复位分离）及已验证的多时钟/ICG/AASD 复位聚合控制模块 `soc_clk_rst_ctrl`。

### 2.4 冻结产品配置档位
详见 [`docs/product_config_matrix.md`](docs/product_config_matrix.md)，默认关闭非产品仿真宏与仿真级 FPU（`SOC_FPU_ENABLE=0`）：
- **`P0_BASE`**：默认整型单核产品基线。
- **`P1_MMU_BOOT`**：标准带 MMU + Boot ROM 产品档位。
- **`P2_HIGH_PERF_NB`**：高性能非阻塞 L1/L2 + ROB + BPU + Radix-4 档位。

---

## 3. 地址空间映射 (Address Map)

定义见 [`rtl/include/soc_config.vh`](rtl/include/soc_config.vh)：

| 区域 (Region) | 基地址 (Base) | 大小 (Size) | 访问类型 | 用途说明 |
| :--- | :--- | :--- | :--- | :--- |
| **S0 Boot SRAM** | `0x0000_0000` | 128 KB | Cacheable | 片上 SRAM / 引导与运行区 |
| **S3 DDR4 SDRAM** | `0x0800_0000` | 128 MB | Cacheable | 片外主存（AXI4 → DFI 4.0 + SECDED ECC） |
| **S2 QSPI Flash** | `0x1000_0000` | 256 MB | Read-mostly | 外部 Flash 镜像 / XIP 执行 |
| **S4 Boot ROM** | `0x1FC0_0000` | 64 KB | Read-only | 复位向量入口与一级引导 ROM |
| **APB 外设区** | `0x4000_0000` | 64 KB | Uncached | UART (`+0x0000`), Timer (`+0x1000`), GPIO (`+0x2000`), DMA (`+0x3000`), VIC (`+0x4000`), QSPI (`+0x5000`), DDR4 CSR (`+0x6000`), WDT (`+0x7000`), Boot Status (`+0x8000`), IPI (`+0xA000`) |
| **Boot SRAM Alias** | `0xA000_0000` | 128 KB | Uncached | Boot SRAM 非缓存别名（DMA / Mailbox） |
| **Debug Region** | `0xE000_0000` | — | Uncached | 调试保留地址空间 |

---

## 4. 前端签核验证总览 (`frontend-signoff-v1.0`)

`signoff` 分支已通过全部 **18/18 vPlan 签核门禁**（完整数据与证据链见 [`docs/RELEASE_BASELINE.md`](docs/RELEASE_BASELINE.md)）：

| 验证维度 | 核心门禁 | 实测结论 |
| :--- | :--- | :--- |
| **Lint / 综合纯净度** | `rtl-frontend-compile`、`rtl-lint-hygiene-gate`、`verilator-lint-gate`、`spyglass-lint-gate` | **PASS**：10/10 编译、`synth.f` 98 文件 0 行为模型 / 0 可综合 `initial` / `TFIPC=0`、SpyGlass Lint **0 ERROR / 0 FATAL**（`CombLoop=0`、`InferLatch=0`、`ErrorAnalyzeBBox=0`） |
| **CDC / RDC** | `spyglass-cdc-gate`、`spyglass-rdc-gate`、`jtag-cdc-sweep-gate` | **PASS**：`soc_chip_top` CDC/RDC **0 ERROR / 0 FATAL**（waiver 见 [`docs/cdc_waivers.md`](docs/cdc_waivers.md)）；JTAG 动态跨时钟扫频 15/15 |
| **形式化验证 (FPV)** | `vc-formal-gate` | **PASS (12/12 模块)**：`proven=171`、`covered=32`、`undetermined=6`（证明率 **96.6%**）、`falsified=0` |
| **X-prop & 冷/热复位** | `xprop-gate` | **PASS (6/6)**：VCS `-xprop=tmerge +vcs+initreg+random` 含冷/热/在途复位全组合与全芯片冒烟 |
| **产品配置矩阵** | `product-config-matrix-gate` | **PASS (3/3)**：`P0_BASE` / `P1_MMU_BOOT` / `P2_HIGH_PERF_NB` 均通过 `-DSYNTHESIS` 与全片功能冒烟 |
| **DDR4 / RAS 故障注入** | `ddr-dfi-protocol-gate`、`ddr4-{jedec-timing,ecc-inject,memtest}-gate`、`ras-fault-injection-gate` | **PASS**：DFI 4.0 / JEDEC / SECDED ECC / March-C- 4/4 通过；全片 9/9 RAS 故障注入支柱通过 |
| **UVM RAL & AXI 检查器** | `uvm-ral-periph-gate`、`axi-checker-selftest-gate` | **PASS**：7 大 APB 外设 RAL（`hw_reset` + `bit_bash`）与 APB/GPIO/JTAG/QSPI Agent 0 error；AXI4 检查器 13/13 正负例自检通过 |
| **EJTAG & 多时钟/ICG** | `ejtag-debug-gate`、`clk-rst-lp-gate` | **PASS**：全片 `SDBBP/DERET/SSt` E2E 闭环；PLL/AASD/4 路 `clkgate_icg` 0-glitch + DFT `scan_en` 通过 |
| **ISA 合规 & Linux 差分** | `isa-compliance-cosim-gate`、`qemu-system-linux-full-differential{-nonblocking}-gate` | **PASS**：MIPS32 R2 10/10 合规 + 多种子 ISG 0 mismatch；Blocking `65.2M` / Nonblocking `66.8M` 条 Linux 指令与 QEMU 全量差分 **0 mismatch** |
| **商用覆盖率与性能** | `commercial-coverage-closure`、`perf-{benchmark-baseline,stream-memcpy}-gate` | **PASS**：41/41 功能组 **100.00%**、77 纯 RTL 模块 Raw **94.15%**（Tier-A 达标）；Dhrystone `0.593 DMIPS/MHz`、CoreMark `1.746 CoreMark/MHz`、STREAM/`memcpy` 已建档 |
| **CI 与 vPlan 追溯** | `vplan-traceability-gate`、`.github/workflows/frontend-ci.yml` | **PASS (18/18)**：自动化 PR/夜间回归编排与 `vplan ↔ gate/fw` 追溯闭合 |

> **v1.0 外部依赖与边界**：晶圆厂 SRAM/ROM Compiler、商用 DDR4 PHY IP 与 Micron DRAM 模型属于外部工艺/IP 签核输入；双核一致性（MESI/SMP）、扩展外设（I2C/Ethernet/USB）及后端物理实现/UPF 归属后续演进分支。

---

## 5. 工程规模与目录结构

### 代码规模 (`signoff` @ `frontend-signoff-v1.0`)

| 代码分类 | 文件数 | 总行数 | 非空行数 |
| :--- | ---: | ---: | ---: |
| **RTL 硬件设计** (`rtl/*.v`, `*.vh`) | 109 | 35,046 | 33,082 |
| **验证环境** (`tb/*.sv`, `*.v`, `*.vh`) | 276 | 58,067 | 53,432 |
| **Firmware 固件** (`tb/soc_test/fw/*`) | 125 | 15,533 | 14,175 |
| **自动化脚本** (`scripts/`, `tb/` `.py/.sh/.tcl`) | 311 | 30,660 | 27,596 |
| **工程文档** (`docs/*.md`) | 88 | 26,642 | 21,709 |
| **合计**（另含 `Makefile` 313 个 `*-gate` 目标） | **909** | **165,948** | **149,994** |

### 目录结构 (Directory Layout)

```text
├── .github/workflows/  # CI 工作流 (frontend-ci.yml)
├── docs/               # 发布单、vPlan、签核标准、配置矩阵、CDC Waiver 与覆盖率报告
├── filelists/          # 纯可综合清单 (synth.f, 98 RTL) 与仿真清单 (sim.f)
├── rtl/                # RTL 硬件源代码
│   ├── cpu/            # MIPS32 R2 内核、CP0、MMU/TLB、BPU、MDU、ROB、EJTAG
│   ├── cache/          # L1 I$/D$、L2 WB/NB/WT、SRAM/ROM Wrapper
│   ├── axi/            # AXI4 Crossbar、ID Tracker、AXI2APB Bridge
│   ├── ddr/            # 纯可综合 DDR4 DFI 4.0 控制器与 SECDED ECC
│   ├── clock/          # sync_2ff、reset_sync、clkgate_icg、soc_clk_rst_ctrl
│   ├── perips/         # UART 16550、Timer、WDT、VIC、GPIO、SG-DMA、QSPI、JTAG
│   ├── include/        # soc_config.vh 全局配置与地址映射
│   └── soc_chip_top.v  # 纯可综合芯片顶层 (及 mips_soc_impl.v / soc_top.v)
├── tb/                 # 验证平台 (uvm_tb/, unit/, formal/, perf/, models/, soc_test/fw/, ...)
├── scripts/            # 静态/形式化/X-prop/覆盖率/ISG/夜间回归自动化脚本
└── Makefile            # 顶层构建与 313 个自动化验证门禁入口
```

---

## 6. 快速入门 (Quick Start)

### 环境初始化
在运行 VCS / SpyGlass / VC Formal 等 EDA 工具前，先初始化 Module 环境：
```bash
source /etc/profile.d/modules.sh
[ -d /tool/module ] && module use /tool/module
module load vcs
```

### 常用验证门禁命令
```bash
# 0. 查看主要签核与验证门禁帮助
make help

# 1. 一键运行 v1.0 全量前端签核回归（基线 + CDC/RDC + 配置矩阵 + DDR4/RAS/EJTAG/ICG/RAL/ISA/vPlan）
make signoff-full-regression

# 2. 前端基线整链验证（11 项核心基线门禁）
make frontend-baseline-gate

# 2. 纯可综合芯片顶层 SpyGlass Lint / CDC / RDC
SPYGLASS_TOP=soc_chip_top make spyglass-lint-gate spyglass-cdc-gate spyglass-rdc-gate

# 3. 冻结产品配置矩阵（P0_BASE / P1_MMU_BOOT / P2_HIGH_PERF_NB）
make product-config-matrix-gate

# 4. DDR4 DFI 4.0 / JEDEC / ECC / Memtest 与全片 RAS 故障注入
make ddr-dfi-protocol-gate ddr4-jedec-timing-gate ddr4-ecc-inject-gate ddr4-memtest-gate
make ras-fault-injection-gate

# 5. UVM RAL & 外设 Agent、AXI4 检查器自检、EJTAG、多时钟/ICG
make uvm-ral-periph-gate axi-checker-selftest-gate ejtag-debug-gate clk-rst-lp-gate

# 6. MIPS32 R2 合规 + 多随机种子 QEMU 差分 & vPlan 追溯门禁
make isa-compliance-cosim-gate vplan-traceability-gate

# 7. 全量 Linux 差分闭环（Blocking / Nonblocking）
make qemu-system-linux-full-differential-gate
make qemu-system-linux-full-differential-nonblocking-gate
```

### QEMU 参考模型
项目使用固定版本 QEMU 9.2.0 构建 `mips32-soc-ref` system-mode 与 linux-user `qemu-mipsel` 参考模型，构建与复现要求见 [`docs/qemu_reference_model.md`](docs/qemu_reference_model.md)：
```bash
# 构建 system-mode mips32-soc-ref 参考模型
QEMU_SRC="$PWD/build/deps/src/qemu-9.2.0" \
QEMU_BUILD="$PWD/build/deps/src/qemu-9.2.0/build-mipsel-softmmu" \
make qemu-system-mips32-soc-ref

# 构建 linux-user ISA 参考模型
QEMU_SRC="$PWD/build/deps/src/qemu-9.2.0" \
QEMU_BUILD="$PWD/build/deps/src/qemu-9.2.0/build-mipsel-linux-user" \
make qemu-linux-user
```

---

## 7. 文档导航

- 完整文档目录：[`docs/README.md`](docs/README.md)
- 前端签核基线发布单：[`docs/RELEASE_BASELINE.md`](docs/RELEASE_BASELINE.md)
- 验证规划与签核清单：[`docs/vplan.md`](docs/vplan.md)、[`docs/frontend_signoff_checklist.md`](docs/frontend_signoff_checklist.md)、[`docs/frontend_verification_gap_review.md`](docs/frontend_verification_gap_review.md)
- 产品配置与存储产品化：[`docs/product_config_matrix.md`](docs/product_config_matrix.md)、[`docs/memory_path_productization_plan.md`](docs/memory_path_productization_plan.md)
