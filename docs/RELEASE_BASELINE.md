# 商业级双核网关版 RTL 签核发布单（Release Baseline v4.2.0）

本文件为 `mips32-soc` **v4.2.0 纯整型双核网关版（Commercial Tapeout-Ready Dual-Core Gateway ASIC SKU）** 的单一事实源发布单，绑定至正式标签 **`v4.2.0`**（在 `v4.0.0` 基础上，经 `v4.1.0` 完成整片硬件边带真闭环与 FIPS-197 AES-128 解密，再由 `v4.2.0` 补齐原生 64-bit 多未完成 FR-FCFS DDR4 命令调度队列与商用千兆 RGMII GMAC 融合控制器），汇总纯可综合流片顶层交付物、门禁与覆盖率闭环结果、冻结产品配置矩阵及外部物理 IP 交付边界。

---

## 1. 基线标识与交付物边界

- **发布标签**：`v4.2.0`（`master` 与 `v2-gateway` 分支同步；历史标签 `frontend-signoff-v1.0`、`v2.0`、`v2.1.0`、`v2.1.1`、`v2.2.0`、`v3.0.0`、`v3.1.0`、`v3.2.0`、`v3.3.0`、`v3.4.0`、`v4.0.0`、`v4.1.0` 保持只读不可变）
- **v4.2.0 路由器数据面性能升级**：
  - **原生 64-bit 多未完成 FR-FCFS DDR4 命令队列**（[rtl/ddr/axi_ddr4_dfi_queue.v](../rtl/ddr/axi_ddr4_dfi_queue.v)）：纯可综合 4-entry 64-bit AXI4 命令调度器，内置 8-Bank 影子开页表，跨不同 AXI ID 优先调度行命中（FR-FCFS）同时严格保证同 ID 保序与 64B 粒度 RAW/WAR/WAW 冒险保序，并实现 64b↔2×32b 突发无损拆分重组（[tb_ddr4_axi64_frfcfs.sv](../tb/unit/ddr/tb_ddr4_axi64_frfcfs.sv) 4/4 PASS）。
  - **商用千兆 RGMII GMAC 融合控制器**（[rtl/perips/eth_mac/gmac_rgmii_top.v](../rtl/perips/eth_mac/gmac_rgmii_top.v)）：将 `gmac_rgmii_adapter`（125 MHz DDR RGMII）+ `eth_ipv4_csum_offload`（TX IPv4 校验和硬件自动插补 + RX 硬件校验）+ 硬件 L2 MAC 过滤（单播/广播/混杂）+ IEEE 802.1Q VLAN 标签检测与 TCI 提取（`0x8100`）+ IEEE 802.3 CRC32 + APB3 控制面完整融合（[tb_gmac_rgmii_top.sv](../tb/unit/eth/tb_gmac_rgmii_top.sv) 5/5 PASS）。
- **v4.1.0 整片硬件边带真闭环与 AES-128 解密**：
  - **FIPS-197 AES-128 解密与硬件根密钥直连**（[rtl/perips/apb_crypto_engine.v](../rtl/perips/apb_crypto_engine.v)）：新增 `CTRL[6]=AES_DEC` 完整 `InvCipher` 解密与 `CTRL[5]=USE_HW_KEY` 硬件根密钥模式（[tb_apb_crypto_engine.sv](../tb/unit/crypto/tb_apb_crypto_engine.sv) 7/7 NIST KAT PASS）。
  - **真实整片边带连线**：`u_efuse.hw_root_key` → `u_crypto.hw_root_key`；`u_efuse.jtag_lock_active`（寄存防毛刺）→ `soc_debug_subsystem` → `jtag_debug_top`（经 `sync_2ff` 跨时钟域同步至 `tck`）；`u_pmu.periph_cg_en[7]` → 真实 `clkgate_icg u_icg_crypto` 门控 `u_crypto.pclk`（支持 `scan_mode` 旁路）；`mbist_mode` 贯通 `soc_memory_subsystem` → `l2_cache` → `l2_cache_wb_4way` SRAM 封装。
- **v4.0.0 商业流片 P0 闭环能力**：
  - **P0-1 整片级 IP 集成**：在 [soc_peripheral_subsystem.v](../rtl/soc_peripheral_subsystem.v) 中正式挂载 `0x4000_6400` 硬件安全加密引擎（`apb_crypto_engine`，中断接入 `irq_sources[10]`）、`0x4000_6800` OTP/eFuse 控制器（`apb_efuse_ctrl`）与 `0x4000_6C00` 电源管理单元（`apb_pmu`）；在 [l2_cache.v](../rtl/cache/l2_cache.v) 中通过 `SOC_L2_WB_4WAY` 开放四路写回 1RW L2 缓存整片切换。
  - **P0-2 硬件信任根与总线防火墙**：新增纯可综合 [apb_efuse_ctrl.v](../rtl/perips/apb_efuse_ctrl.v)（粘滞位 `0→1` OTP 烧录、LCS 生命周期、`SEC_KEY_LOCK` 软件屏蔽/硬件直连密钥、`PROG_LOCK` 写保护）与 [axi_security_firewall.v](../rtl/axi/axi_security_firewall.v)（`AxPROT` 特权/安全域过滤、非法访存 `SLVERR` 拦截与违规日志中断，[tb_efuse_and_firewall.sv](../tb/unit/security/tb_efuse_and_firewall.sv) 4/4 PASS）。
  - **P0-3 DFT OCC 与 March C- MBIST**：新增纯可综合 [dft_occ_mbist_ctrl.v](../rtl/clock/dft_occ_mbist_ctrl.v)（无毛刺 ICG 实速扫描 2 拍发射/捕获 OCC + March C- SRAM MBIST 引擎，[tb_dft_occ_mbist.sv](../tb/unit/dft/tb_dft_occ_mbist.sv) 3/3 PASS）。
  - **P0-4 PMU 电源与时钟门控状态机**：新增纯可综合 [apb_pmu.v](../rtl/perips/apb_pmu.v)（严格执行 Q-Channel → ICG → ISO → SRAM `ret1n` → 电源开关掉电与硬件 IRQ 反向唤醒时序 + 8 路外设动态时钟门控 CSR，[tb_apb_pmu.sv](../tb/unit/pmu/tb_apb_pmu.sv) 4/4 PASS），并同步绑定至 [constraints/soc_chip_top.upf](../constraints/soc_chip_top.upf)。
- **v3.4.0 既有后端交付包与四路写回 L2**：
  - **四路组相联写回 1RW L2 缓存**（[rtl/cache/l2_cache_wb_4way.v](../rtl/cache/l2_cache_wb_4way.v)）：纯同步 `1RW` 工艺 SRAM 封装（4×Tag `sram_sp_wrapper` + 4×Data `sram_sp_be_wrapper`），支持 32b/64b 位宽、Tree-PLRU 替换、写命中零下游访存吸收、脏行自动写回与非缓存旁路（[tb_l2_cache_wb_4way.sv](../tb/unit/cache/tb_l2_cache_wb_4way.sv) 5/5 PASS）。
  - **ASIC 物理后端交付包**（[ASIC_BACKEND_HANDOFF.md](ASIC_BACKEND_HANDOFF.md)）：新增 Synopsys SDC 2.1 时序约束（[constraints/soc_chip_top.sdc](../constraints/soc_chip_top.sdc)）与 IEEE 1801 UPF 2.1 多电源域意图（[constraints/soc_chip_top.upf](../constraints/soc_chip_top.upf)，`PD_TOP` + `PD_CORE0`/`PD_CORE1` 可关断域与隔离策略）。
- **v3.3.0 商用网关核心 IP**：
  - **千兆 RGMII 适配器与硬件 IPv4 校验和卸载**（[gmac_rgmii_csum.v](../rtl/perips/eth_mac/gmac_rgmii_csum.v)）：1000Mbps DDR RGMII（125 MHz）与 10/100M 兼容转换 + 流式 RFC 1071 IPv4 头部校验和 TX 计算 / RX 校验（[tb_gmac_rgmii_csum.sv](../tb/unit/eth/tb_gmac_rgmii_csum.sv) 5/5 PASS）。
  - **硬件密码安全引擎**（[apb_crypto_engine.v](../rtl/perips/apb_crypto_engine.v)）：纯可综合 APB3 **AES-128（FIPS-197，11 拍/块）** + **SHA-256（FIPS-180-4，65 拍/块）** + **双 LFSR 白化 TRNG**（[tb_apb_crypto_engine.sv](../tb/unit/crypto/tb_apb_crypto_engine.sv) NIST 官方 KAT 5/5 PASS）。
- **v3.2.0 整片 64-bit 主存骨干网集成**：
  - 在 [soc_fabric.v](../rtl/soc_fabric.v)、[soc_memory_subsystem.v](../rtl/soc_memory_subsystem.v) 与 [mips_soc_impl.v](../rtl/mips_soc_impl.v) 中打通 `SOC_AXI64_ENABLE`，整片 `soc_chip_top` 可一键切换至 64-bit SCU + Crossbar + L2/SRAM 骨干网，并通过完整双核 SMP 网关固件实跑验证（`REGRESSION_TEST_SUCCESS`、`SCU_MESI_TELEMETRY_PASS`、`FULL_SOC_AXI_CHECKERS_PASS`）。
- **v3.1.0 64-bit 主存突发带宽基础**：
  - **64-bit 主存 AXI4 突发通路参数化**：将 [rtl/cpu/scu_axi_bridge.v](../rtl/cpu/scu_axi_bridge.v)、[rtl/axi/axi_crossbar.v](../rtl/axi/axi_crossbar.v)（`SW = DW / 8`）、[rtl/cache/l2_cache_wt.v](../rtl/cache/l2_cache_wt.v) 与 [rtl/perips/axi_sram.v](../rtl/perips/axi_sram.v) 全面参数化支持 `DATA_WIDTH = 64`（默认保持 `32` 100% 向后兼容）；256-bit 缓存行突发由 8 拍 × 32-bit 缩减为 **4 拍 × 64-bit**（`awlen/arlen = 8'd3`、`awsize/arsize = 3'b011`、`wstrb = 8'hFF`），端到端 VCS 实测（[tb_axi64_mem_path.sv](../tb/unit/fabric/tb_axi64_mem_path.sv)）Writeback / Cold Refill 周期从 `21` 降至 **`13`**（**-38.1% / 1.62x**），Warm L2 Hit 从 `11` 降至 **`7`**（**-36.4% / 1.57x**）。
  - **纯可综合 32↔64 AXI4 位宽转换器**（[rtl/axi/axi_width_converter_32_64.v](../rtl/axi/axi_width_converter_32_64.v)）：新增 `axi_upsizer_32_to_64`（按 `addr[2]` 精确分流 32-bit 读写数据与字节选通至 64-bit 总线）与 `axi_downsizer_64_to_32`（将 64-bit 突发自动拆分为 2×32-bit 突发并透传窄传输），实现 32-bit 外设/DMA 与 64-bit 主存骨干网无缝互联。
- **v3.0.0 既有商用架构能力**：
  - **DDR4 DFI 8-Bank 并发开页表**（[rtl/ddr/axi_ddr4_dfi_controller.v](../rtl/ddr/axi_ddr4_dfi_controller.v)）：支持 2 Bank Group × 4 Bank 共 8 个独立行缓冲表、每 Bank 独立 `tRAS`/`tWR`/`tRP`、跨 Bank Group `tRRD_S`/`tRRD_L`、4-ACT `tFAW` 滑窗、`tWTR_L`/`tRTP`、冲突单 Bank `PRE` 及刷新/自刷新全 Bank `PREA`。
  - **DDR4 JEDEC 上电初始化与周期校准**：上电自动顺序执行 `MR3→MR6→MR5→MR4→MR2→MR1→MR0` 与 `ZQCL`（`A10=1`），并在每 `ZQCS_REFS` 次自动刷新后周期执行 `ZQCS`（`A10=0`）校准。
  - **DDR4 DFI 在线 SEC-DED ECC**：内置 [rtl/perips/ecc_secded_32.v](../rtl/perips/ecc_secded_32.v) 与 7-bit 边带校验通路（`ecc_enable`/`dfi_wrdata_ecc`/`dfi_rddata_ecc`），支持单比特读自动纠错（`OKAY` + `ecc_correctable_error=1`）与双比特不可纠检测（`SLVERR` + `ecc_uncorrectable_error=1`）。
  - **量产级 JTAG 安全鉴权锁**（[rtl/perips/jtag_debug_top.v](../rtl/perips/jtag_debug_top.v)）：新增 `DEBUG_LOCK_EN` 与 `IR_AUTH (4'hA)` 64-bit 密钥解锁门控；锁定态允许 `IDCODE`/边界扫描但严格阻断所有未授权 AXI4 读写，进入 `TEST_LOGIC_RESET` 或 `trst_n` 时自动重新上锁。
- **v2.2.0 既有硬件增强**：
  - `apb_axi_dma` 通道 3 开放无阴影 CSR 窗口 `0x140..0x17C`（完整保留 `0x100`/`0x104` 全局控制与中断状态向后兼容），4 通道全功能可用且 RAW FSM 覆盖率达 **`100.00%`**。
  - `qspi_axi_xip` 在 `ST_CLEAR` 采样已寄存的 `retry_request`，修复与 `qspi_retry_policy` 的 1 拍时序差并移除死寄存器 `retry_pending_r`，RAW FSM 覆盖率达 **`100.00%`**。
  - 打通双核 SMP 外部中断亲和性（IRQ Affinity）：`apb_smp_ctrl` 接收全部外设中断向量，`irq_out_c0` 经 `apb_vic` 驱动 Core 0（默认全 1 向后兼容），`|irq_out_c1` 接入 Core 1 `ext_int[2]`（默认全 0，软件按需分流 ETH/I2C/DMA 中断至 Core 1）。
  - 补齐 Core 1 对称性能计数器（`apb_perf_counters` 偏移 `0x20..0x34` 暴露 Core 1 的 6 项硬件性能计数）与 `core1_debug_stall`/`core1_debug_flush` 观测连线。
- **CPU 架构定位**：**MIPS32 Release 2 24Kc 纯整型双核 SMP 网关处理器**（`Config1.FP=0`、`Status.CU1=0`、`Status.FR=0`、`SRSCtl.HSS=0`；物理移除 COP1 FPU 与影子寄存器组 SRS，Linux 6.6 SMP 采用标准 `-msoft-float` O32 ABI；保留 `PREFX` 整型预取空操作语义与硬件 EJTAG 4.10 调试单元）
- **纯可综合流片顶层交付物**：
  - 芯片顶层：[rtl/soc_chip_top.v](../rtl/soc_chip_top.v)（含方向化 IO Pad Ring `pad_bidir`/`pad_in`/`pad_out`、片内 PLL + 3 域异步复位同步释放 `soc_clk_rst_ctrl`、DFT 扫描测试复用引脚 `scan_mode`/`scan_en`/`scan_clk`/`dft_rst_n`、双核 SCU MESI 一致性簇、RMII 10/100M 以太网 MAC、I2C Master、QSPI XIP、UART 16550、SG-DMA、VIC、WDT、EJTAG 及片外 DDR4 x16 接口）
  - 综合文件列表：[filelists/synth.f](../filelists/synth.f)（**117 个纯可综合 RTL 源文件**，强门禁校验 0 行为模型、0 `tb/models/`、0 可综合 `initial`、0 未保护 `$readmemh`、0 `TB_*` 宏、0 异步读端口 SRAM，全部片上缓存/目录/存储阵列统一采用同步 `1RW` 工艺宏封装）
  - 仿真文件列表：[filelists/sim.f](../filelists/sim.f)（引用 `synth.f` + 外置 `tb/models/{dfi_phy_stub,ddr4_dram_behavioral}.sv`）
  - 工艺宏/黑盒替换槽位（SpyGlass `stop` 列表仅此 5 项）：`sram_sp_wrapper`（同步 `1RW` 单端口 SRAM）、`sram_1rw_be_macro`（`sram_sp_be_wrapper` 内部字节写使能 `1RW` SRAM）、`rom_sp_wrapper`（S4 同步单端口 Boot ROM）、`ddr4_phy_wrapper`（DFI 4.0 PHY 黑盒）、`clkgate_icg`（标准单元库 ICG 门控时钟宏）
- **冻结产品配置档位**（[product_config_matrix.md](product_config_matrix.md)）：
  - `P0_BASE`（最小纯整型单核嵌入式基线）
  - `P1_MMU_BOOT`（带 MMU + Boot ROM 产品档位）
  - `P2_HIGH_PERF_NB`（高性能非阻塞 L1/L2 + ROB + BPU + Radix-4 档位）
  - `P3_GATEWAY_SMP`（双核 SCU MESI + RMII MAC + I2C + SMP Control 商业网关主推档位）

---

## 2. 已验证门禁与实测结果

| 类别 | 门禁命令 | 实测结果 | 证据/索引 |
|---|---|---|---|
| **RTL 卫生与文件列表** | `make rtl-lint-hygiene-gate` & `soc-filelist-audit` | **PASS**（137 文件 `synth.f` 零行为模型、`soc_top` 与 `soc_chip_top` 均 `TFIPC=0`、0 异步读 SRAM） | [run_rtl_synth_hygiene_audit.sh](../tb/unit/run_rtl_synth_hygiene_audit.sh) |
| **开源 Lint（Verilator）** | `make verilator-lint-gate` | **PASS (0 error / 0 latch / 0 multidrive)**（覆盖 `soc_chip_top` `-DSYNTHESIS` 与双核网关配置） | [run_verilator_lint_gate.sh](../tb/unit/run_verilator_lint_gate.sh) |
| **商用 Lint / CDC / RDC（SpyGlass）** | `SPYGLASS_TOP=soc_chip_top make spyglass-{lint,cdc,rdc}-gate` | **PASS (0 ERROR / 0 FATAL / 0 WARNING)**（含 `soc_chip_top` Pad Ring、PLL/Reset/DFT 复用与 RMII `async_fifo` 跨时钟域） | `build/spyglass/{lint,cdc,rdc}/` |
| **商用 Formal（VC Formal）** | `make vc-formal-gate` & `scu-mesi-formal-gate` | **PASS**（12 模块 `falsified=0` + 双核 `scu_mesi` 互斥/无死锁形式化属性全通过） | `build/vc_formal/` |
| **X-prop & 冷/热复位** | `make xprop-gate` | **PASS (6/6)**（VCS `-xprop=tmerge +vcs+initreg+random` 含 1RW L2 Cache 与全片冒烟） | [run_xprop_gate.sh](../scripts/run_xprop_gate.sh) |
| **单核性能基准** | `make perf-benchmark-baseline-gate` & `perf-stream-memcpy-gate` | **PASS**（纯整型 `24Kc` + 同步 `1RW` L2：Dhrystone **`0.619 DMIPS/MHz`**、CoreMark **`1.771 CoreMark/MHz`**） | `tb/perf/` |
| **双核 SMP 网关基准与差分** | `make dual-core-smp-diff-gate` & `gateway-smp-perf-gate` | **PASS**（双核并发扩展比 **`1.95x`**；RMII 线速环回零丢包 + I2C + SG-DMA 并发通过） | `build/perf/gateway_smp_perf/` |
| **Linux 6.6 单核差分 & 双核 SMP 启动** | `make qemu-system-linux-differential-gate` & 双核 SMP Userspace Boot | **PASS**（单核 `0` mismatch；双核 Linux 6.6.0 SMP 挂载 2 CPUs、`18.92 BogoMIPS`、双核亲和性与 IPI 实测 `84,092,797` 周期零异常进 `/init`） | `tb/linux_boot/` |
| **全片 / 网关商业覆盖率闭环** | `make commercial-coverage-closure` & `v2-gateway-coverage-gate` & `v2-whole-chip-coverage-gate` & `coverage-strict-clean-gate` | **PASS**（39/39 功能覆盖组 `100.00%`；网关新增模块与全片模块 RAW `>= 93%/94%`、Signoff `>= 99.0%`；`-excl_strict` 零 `UCAPI-EL-*` 告警、零已覆盖项误豁免） | [commercial_coverage_report.md](commercial_coverage_report.md) |
| **ISA 矩阵与 vPlan 追溯** | `make isa-implementation-audit` & `vplan-traceability-gate` | **PASS**（23/23 vPlan 映射，14/14 实跑门禁 fresh PASS，`0 stale`） | [vplan_traceability_map.json](vplan_traceability_map.json) |

---

## 3. 核心文档索引

- 导航首页：[README.md](README.md)
- 验证规划与签核门槛：[vplan.md](vplan.md)、[coverage_plan.md](coverage_plan.md)、[signoff_criteria.md](signoff_criteria.md)
- 产品配置与存储产品化：[product_config_matrix.md](product_config_matrix.md)、[memory_path_productization_plan.md](memory_path_productization_plan.md)、[cdc_waivers.md](cdc_waivers.md)
- ISA 实现边界与覆盖率报告：[isa_implementation_matrix.md](isa_implementation_matrix.md)、[commercial_coverage_report.md](commercial_coverage_report.md)
- 历史归档规格（非现行 SKU）：[archive/fpu_spec.md](archive/fpu_spec.md)

---

## 4. 外部物理 IP 与晶圆厂交付边界

1. **晶圆厂 Memory Compiler 宏替换**：将 `sram_sp_wrapper`、`sram_sp_be_wrapper`（`sram_1rw_be_macro`）及 `rom_sp_wrapper` 内部仿真行为数组替换为目标工艺节点的单端口同步 `1RW` SRAM / ROM 硬宏并接入 MBIST collar。
2. **晶圆厂标准单元与 IO / PLL IP 替换**：将 `clkgate_icg`、`pll_wrapper` 与 `pad_bidir`/`pad_in`/`pad_out` 替换为目标工艺节点标准单元 ICG、模拟 PLL 硬宏与 GPIO/DDR IO Pad 库。
3. **商用 DDR4 PHY IP 与板级签核**：替换 `ddr4_phy_wrapper` 黑盒并结合目标 DRAM 颗粒模型完成 MRS/ZQCL 与读写训练时序签核。
