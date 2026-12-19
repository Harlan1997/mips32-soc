# ASIC Physical Backend Handoff Guide (`soc_chip_top` — v5.0)

本文件为 `mips32-soc` 双核商用网关 ASIC 芯片面向后端综合（DC/Genus）与物理实现（ICC2/Innovus）的标准交付包索引。默认综合配置已切换至自研商用级 DDR4 Controller + Digital PHY IP（`SOC_USE_COMMERCIAL_DDR4_IP`，x32 + 8b SECDED ECC = x40，DDR4-1600 @ 200 MHz `dfi_clk` / 800 MHz `ddr_ck`）。

## 1. 交付文件清单

| 交付项 | 路径 | 说明 |
|---|---|---|
| **纯可综合 RTL 清单** | [filelists/synth.f](../filelists/synth.f) | 129 个纯可综合 RTL 源文件（含 17 个 `rtl/ddr4ip/**` 文件；0 行为模型、0 可综合 `initial`、0 未保护 `$readmemh`） |
| **流片顶层** | [rtl/soc_chip_top.v](../rtl/soc_chip_top.v) | 方向化 Pad Ring、PLL/3域异步复位、DFT/MBIST collar、双核 SMP + 商用 x40 DDR4 IP（`DDR_SPEED_BIN=1600`）+ 64-bit `S0` 可选（`SOC_AXI64_ENABLE`；注：`S3` DDR4 通路保持 32-bit AXI 宽度） |
| **时序约束（SDC 2.1）** | [constraints/soc_chip_top.sdc](../constraints/soc_chip_top.sdc) | `sys_clk` 200 MHz、`rmii_clk` 50 MHz、`jtag_tck` 25 MHz、异步时钟组、DFT/Reset 伪路径、x40/`bg[1:0]`/`par`/`alert_n`/`dm_n[4:0]` DDR4 边界伪路径；DDR4-2400（300 MHz `dfi_clk`）约束见 [constraints/ddr4_subsys_top.sdc](../constraints/ddr4_subsys_top.sdc) |
| **低功耗意图（UPF 2.1）** | [constraints/soc_chip_top.upf](../constraints/soc_chip_top.upf) | `PD_TOP`（AON）+ `PD_CORE0` / `PD_CORE1` 可关断域；DDR4 IP 多电压域/隔离/保持意图见 [constraints/ddr4_subsys_top.upf](../constraints/ddr4_subsys_top.upf)（注：当前顶层 UPF 仅注释引用，整芯片 MV 签核前需正式并入） |
| **DDR4 IP 交付与签核报告** | [docs/ddr4ip/ddr4ip_frontend_signoff_report.md](ddr4ip/ddr4ip_frontend_signoff_report.md) | 架构规格、集成手册、IP-XACT XML、HAL、99.77% 覆盖率、VC Formal 125/125 与双核默认切换签核记录 |

## 2. 晶圆厂工艺宏 / 黑盒替换槽位

| 模块名 | 所在文件 | 后端替换说明 |
|---|---|---|
| `sram_sp_wrapper` | `rtl/cache/sram_sp_wrapper.v` | 替换为目标工艺 1RW 单端口同步 SRAM（含 `mbist_*`、`ema`/`emaw`、`ret1n`） |
| `sram_1rw_be_macro` | `rtl/cache/sram_sp_be_wrapper.v` | 替换为目标工艺 1RW 字节写使能同步 SRAM（支持 32b/64b） |
| `rom_sp_wrapper` | `rtl/perips/rom_sp_wrapper.v` | 替换为目标工艺 1RW 掩膜 Boot ROM 硬宏 |
| `ddr4phy_io_macro` | `rtl/ddr4ip/phy/ddr4phy_io_macro.v` | 替换为 TSMC N28 定制 DDR4 POD12 IO/PLL/DLL/ZQ/VREF 数模混合硬核（x40 + `bg[1:0]` + `par` + `alert_n` + `dm_n[4:0]`） |
| `clkgate_icg` | `rtl/clock/clkgate_icg.v` | 替换为目标标准单元库 ICG（如 `CKLNQD*`） |

## 3. 中断、状态寄存器与 DFT / MBIST 接管说明

- **PIC/VIC 中断映射**：源 `5`（`ddr4_ecc_irq`）= `fatal | dbe`；源 `11`（`ddr4_ctrl_irq`）= `ddr4_subsys_top` 聚合中断（开机自动初始化写入 `CTRL_IRQ_EN=0x1C`，含 `alert | fatal | dbe`，其中 `alert_n` 仅触发源 11，`fatal`/`dbe` 同时触发源 5 与源 11）。
- **ECC SBE 状态说明**：因 `CTRL_IRQ_EN[1]=0`（SBE 不触发中断），`SOC_DDR4_STATUS.ecc_correctable_error`（受 `irq_ecc_corr` 门控）默认保持为 `0`；软件需轮询原生 CSR `CTRL_ECC_STAT`（`0x4000_614C`）读取未屏蔽 SBE 粘滞位与计数。
- **`scan_mode`**：旁路片内 PLL 与异步复位同步链，切入扫描测试模式（已直通 `u_ddr4_subsys.dft_scan_mode` / `dft_rst_n`）。
- **`scan_en`**：控制扫描链移位使能与 ICG 测试旁路（已直通 `u_ddr4_subsys.dft_scan_en`）。
- **`dft_cg_en`**：全局时钟门控测试使能。
- **`mbist_mode`**：将所有片上 SRAM 切换至 MBIST 端口。
- **`DEBUG_LOCK_EN`**（[jtag_debug_top.v](../rtl/perips/jtag_debug_top.v)）：量产熔丝使能 64-bit JTAG 鉴权锁，阻断未授权 AXI 访存。
