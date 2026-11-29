# 产品配置分类与回归矩阵（Product Config Matrix）

本文件梳理 [rtl/include/soc_config.vh](../rtl/include/soc_config.vh) 中的全部编译期宏开关，明确**架构固定常量**、**合法产品特性矩阵**与**仿真/兼容/注错专用开关**，供后续配置冻结与矩阵回归使用。

---

## 1. 架构与存储器映射固定常量（不可裁剪）

- **总线位宽**：`SOC_AXI_ID_WIDTH=4`、`SOC_AXI_ADDR_WIDTH=32`、`SOC_AXI_DATA_WIDTH=32`、`SOC_AXI_LEN_WIDTH=8`、`SOC_APB_ADDR_WIDTH=12`、`SOC_APB_DATA_WIDTH=32`
- **基址与区域掩码**：`SOC_BOOT_BASE=32'h0000_0000`、`SOC_DDR_BASE=32'h0800_0000`（`SOC_DDR_SIZE=128MB`）、`SOC_FLASH_BASE=32'h1000_0000`、`SOC_BOOT_ROM_BASE=32'h1FC0_0000`（`kseg1=32'hBFC0_0000`）、`SOC_APB_BASE=32'h4000_0000`、`SOC_SRAM_ALIAS_BASE=32'hA000_0000`、`SOC_DEBUG_BASE=32'hE000_0000`
- **APB 外设偏移**：UART (`0x0000`)、Timer (`0x1000`)、GPIO (`0x2000`)、DMA (`0x3000`)、PIC (`0x4000`)、QSPI (`0x5000`)、DDRCTRL (`0x6000`)、WDT (`0x7000`)、BootStatus (`0x8000`)、IPI (`0xA000`)

---

## 2. 合法特性开关（Product Feature Matrix）

| 宏开关 | 默认值 | 说明 | 覆盖门禁 |
|---|---|---|---|
| `SOC_USE_L2_CACHE` / `SOC_L2_CACHING` | `1` / `1` | 启用 L2 Cache | `rtl-frontend-compile` |
| `SOC_USE_UART_16550` | `1` | 启用 16550 UART | `rtl-frontend-compile` |
| `SOC_PRODUCT_BOOT_ENABLE` | `0` | 启用 Boot ROM / QSPI 产品启动流 | `product_mmu`、`verilator-lint-gate` |
| `SOC_MMU_ENABLE` / `SOC_MICRO_TLB_ENABLE` | `0` / `0` | 启用完整 TLB MMU 与 I/D micro-TLB | `product_mmu`、`nb_fpu_mmu` |
| `SOC_FPU_ENABLE` | `0` | 启用 IEEE-754 单/双精度 COP1 FPU | `fpu_opt_in`、`nb_fpu_mmu` |
| `SOC_MDU_DIV_RADIX` / `SOC_SRS_ENABLE` | `2` / `0` | Radix-4 除法器 / MIPS32r2 影子寄存器组 | `dut-block-unit-gate` |
| `SOC_BPU_ENABLE` | `0` | 启用分支预测器（BTB/BHT/RAS） | `commercial-coverage-closure` |
| `SOC_L1_NONBLOCKING_ENABLE` / `SOC_CPU_NONBLOCKING_ENABLE` / `SOC_ROB_FIFO_ENABLE` / `SOC_L2_NONBLOCKING` | `0` | 非阻塞 L1/L2 + ROB | `l1_nonblocking`、`cpu_nonblocking`、`nb_fpu_mmu` |
| `SOC_PERF_COUNTERS` | `0` | APB 性能计数器（Dhrystone/CoreMark） | `perf-dhrystone-gate`、`perf-coremark-gate` |

---

## 3. 非产品 / 仿真 / Linux Bring-Up / 注错专用开关

> 以下开关禁止在最终量产综合配置中开启；其中调试/注错默认已由 `make rtl-lint-hygiene-gate` 强制校验为 `0`：

- `SOC_LINUX_BOOT_ENABLE`（默认 `0`）：SRAM 地址 0 启动 Linux 内核专用映射
- `SOC_LINUX_GUEST_ENABLE`（默认 `0`）：LL/SC Linux guest 兼容语义
- `SOC_DELAY_SLOT_ROLLBACK_ENABLE` / `SOC_DISABLE_LINUX_IRQ_RESTART_HAZARD`：Linux 带载调试补丁开关
- `SOC_AXI_RESP_ERROR_INJECT_ENABLE` / `SOC_AXI_RESP_ERROR_INJECT_TWO_ENABLE`（默认 `0`）：AXI SLVERR 注错开关
- `SOC_RETIRE_TRACE_ENABLE`（默认 `0`）：retire trace 捕获接口
- `DCACHE_ARRAY_TRACE` / `L1_NB_DEBUG` / `ROB_FIFO_DEBUG` / `DEBUG_DIRECT_JAL` / `DEBUG_BRANCH_LIKELY`：未定义，`-DSYNTHESIS` 下完全裁除
