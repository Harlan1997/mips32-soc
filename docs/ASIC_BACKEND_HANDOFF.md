# ASIC Physical Backend Handoff Guide (`soc_chip_top` — v4.2.0)

本文件为 `mips32-soc` 双核商用网关 ASIC 芯片面向后端综合（DC/Genus）与物理实现（ICC2/Innovus）的标准交付包索引。

## 1. 交付文件清单

| 交付项 | 路径 | 说明 |
|---|---|---|
| **纯可综合 RTL 清单** | [filelists/synth.f](../filelists/synth.f) | 117 个纯可综合 RTL 源文件（0 行为模型、0 `initial`、0 异步读 SRAM、0 未保护 `$readmemh`） |
| **流片顶层** | [rtl/soc_chip_top.v](../rtl/soc_chip_top.v) | 方向化 Pad Ring、PLL/3域异步复位、DFT/MBIST collar、双核 SMP + 64-bit 主存可选（`SOC_AXI64_ENABLE`） |
| **时序约束（SDC 2.1）** | [constraints/soc_chip_top.sdc](../constraints/soc_chip_top.sdc) | `sys_clk` 200 MHz、`rmii_clk` 50 MHz、`jtag_tck` 25 MHz、异步时钟组、DFT/Reset 伪路径、IO 时序预算 |
| **低功耗意图（UPF 2.1）** | [constraints/soc_chip_top.upf](../constraints/soc_chip_top.upf) | `PD_TOP`（AON）+ `PD_CORE0` / `PD_CORE1` 可关断域、隔离策略与 3 态 PST |

## 2. 晶圆厂工艺宏 / 黑盒替换槽位（仅 5 项）

| 模块名 | 所在文件 | 后端替换说明 |
|---|---|---|
| `sram_sp_wrapper` | `rtl/cache/sram_sp_wrapper.v` | 替换为目标工艺 1RW 单端口同步 SRAM（含 `mbist_*`、`ema`/`emaw`、`ret1n`） |
| `sram_1rw_be_macro` | `rtl/cache/sram_sp_be_wrapper.v` | 替换为目标工艺 1RW 字节写使能同步 SRAM（支持 32b/64b） |
| `rom_sp_wrapper` | `rtl/perips/rom_sp_wrapper.v` | 替换为目标工艺 1RW 掩膜 Boot ROM 硬宏 |
| `ddr4_phy_wrapper` | `rtl/ddr/ddr4_phy_wrapper.v` | 替换为商用 DFI 4.0 DDR4 x16 PHY 硬宏 |
| `clkgate_icg` | `rtl/clock/clkgate_icg.v` | 替换为目标标准单元库 ICG（如 `CKLNQD*`） |

## 3. DFT / MBIST 顶层接管引脚

- `scan_mode`：旁路片内 PLL 与异步复位同步链，切入扫描测试模式
- `scan_en`：控制扫描链移位使能与 ICG 测试旁路
- `dft_cg_en`：全局时钟门控测试使能
- `mbist_mode`：将所有片上 SRAM 切换至 MBIST 端口
- `DEBUG_LOCK_EN`（[jtag_debug_top.v](../rtl/perips/jtag_debug_top.v)）：量产熔丝使能 64-bit JTAG 鉴权锁，阻断未授权 AXI 访存
