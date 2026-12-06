# 存储通路产品化方案（关闭缺口 #5：存储通路仍是行为模型）

> 状态：`PLAN / P0_CONFIRMED`
> 基线：`signoff` / `master` @ `dc89ef1`
> 关联文档：[frontend_verification_gap_review.md](frontend_verification_gap_review.md#L129)（§5）、[address_map.md](address_map.md)、[boot_memory_contract.md](boot_memory_contract.md)、[asic_c1_ddr4_phy_selection_plan.md](asic_c1_ddr4_phy_selection_plan.md)、[asic_c1_ddr4_parameter_decision.md](asic_c1_ddr4_parameter_decision.md)、[ddr4_external_input_acquisition.md](ddr4_external_input_acquisition.md)、[frontend_signoff_checklist.md](frontend_signoff_checklist.md)（D.3）

---

## 1. 目标与原则

**目标**：让可综合芯片顶层内部**不再包含任何行为级存储模型**；片上存储全部落到工艺宏 wrapper，片外 DDR 通过标准接口（DFI）对接外购 Controller/PHY IP，行为模型只存在于 `tb/`。

业界通行的五条原则（本方案逐条落实）：

1. **可综合边界清晰**：综合文件列表里只能出现可综合 RTL + 工艺宏/IP 黑盒，不能出现 `$readmemh`、`initial` 存储清零、`$shortrealtobits`、行为级 DRAM 数组。
2. **工艺宏走 wrapper**：所有 SRAM/ROM 阵列只通过 `sram_*_wrapper` / `rom_*_wrapper` 例化；wrapper 内部仿真用行为数组、综合时替换为晶圆厂 Memory Compiler 生成的宏。
3. **外购 IP 走标准接口**：DDR Controller 与 PHY 之间用 **DFI**；Controller 对 SoC 侧用 **AXI4（数据）+ APB（配置）**；PHY 对片外为 DDR4 管脚。SoC 前端只负责接缝，不手写量产 PHY。
4. **两套文件列表**：`synth.f`（综合/Lint/CDC/RDC/LEC）与 `sim.f`（仿真，追加行为模型/厂商加密模型），由门禁强制检查。
5. **仿真模型与 RTL 解耦**：片外器件（DRAM、SPI Flash）与"IP 未到位前的占位模型"一律放到 `tb/models/`，在 testbench 层与芯片顶层管脚相连。

---

## 2. 现状盘点（`dc89ef1`）

| # | 地址窗口 / 通道 | 当前实现 | 问题 |
|---|---|---|---|
| A | S0 Boot SRAM `0x0000_0000`（64 KB） | [soc_memory_subsystem.v](../rtl/soc_memory_subsystem.v#L284) 例化 `axi_ddr_model`（实例名 `u_axi_sram`，深度 `DDR_DEPTH_WORDS=4M` 字），`SOC_USE_L2_CACHE` 下挂在 `l2_cache` 之后 | 片上 SRAM 用行为级 DDR 模型实现；容量与产品 64 KB 不一致；含 `load_hex`/注错钩子 |
| B | S3 DDR4 `0x0800_0000`（128 MB） | [axi_ddr4_controller.v](../rtl/perips/axi_ddr4_controller.v) + 内部 `ddr4_backing_mem_behavioral`；`phy_cmd_*` 仅为观测输出；`ddr4_phy_behavioral.v` 为独立占位 PHY | 无 DFI；无片外 DDR 管脚；后备存储在芯片内部；无 JEDEC 时序检查 |
| C | S4 Boot ROM `0x1FC0_0000`（64 KB） | [axi_boot_rom.v](../rtl/perips/axi_boot_rom.v#L61) 内部 `rom[]` + `initial` 清零 + `$readmemh` | 整个 `axi_boot_rom` 在 SpyGlass 中被 `stop` 黑盒化，AXI 读通路未被静态检查 |
| D | S2 SPI/QSPI Flash XIP | 产品路径为可综合 `axi_spi_flash` / `qspi_axi_xip`；`ENABLE_FLASH_IMAGE_MODEL=1` 时改用 `axi_flash_image_model` | 行为模型通过参数混在 `rtl/` 的 generate 分支里 |
| E | 死代码 | `rtl/perips/axi_sram.v`、`rtl/perips/axi_ddr_behavioral.v` 无 RTL 实例 | 含 `initial` 清零，应删除或迁到 `tb/` |
| F | 芯片顶层 | [soc_top.v](../rtl/soc_top.v) 无任何 DDR/DFI 管脚，无 PAD 环 | 无法对接外部 DRAM，也不是流片意义上的 die top |

---

## 3. 目标架构

```mermaid
flowchart LR
  subgraph DIE["soc_chip_top（可综合，synth.f）"]
    CORE["CPU / L1 / L2 / Fabric"] --> S0["axi_sram_ctrl<br/>+ sram_sp_wrapper（64 KB）"]
    CORE --> S4["axi_rom_ctrl<br/>+ rom_sp_wrapper（64 KB）"]
    CORE --> S2["axi_spi_flash / qspi_axi_xip"]
    CORE -->|"AXI4 + APB"| DDRSS["ddr_subsys_wrapper"]
    subgraph DDRSS_IN["ddr_subsys_wrapper 内部"]
      CTRL["DDR4 Controller<br/>（外购 IP 槽位 / 自研 ctrl）"] -->|"DFI 4.0"| PHY["DDR4 PHY<br/>（外购 IP 黑盒）"]
    end
    DDRSS --- DDRSS_IN
  end
  PHY -->|"DDR4 管脚"| DRAM["tb/models：Micron DDR4 模型<br/>或厂商 VIP"]
  S2 -->|"SPI/QSPI 管脚"| FLASH["tb/models：SPI Flash 模型"]
```

关键点：

- **S0/S4**：控制器（AXI 状态机）是可综合 RTL，阵列走 wrapper；SpyGlass 只 `stop` wrapper，控制器全部纳入 Lint/CDC/RDC。
- **S3**：新增 `ddr_subsys_wrapper`，对 SoC 暴露 AXI4 slave + APB slave（沿用 `0x4000_6000` 寄存器契约），对片外暴露 DDR4 管脚；内部 Controller↔PHY 用 DFI。
- **IP 未到位前**：PHY 槽位放 `dfi_phy_stub`（DFI 接口、零延迟、跳过训练）+ `tb/models/ddr4_dram_behavioral`；IP 到位后只替换 wrapper 内部实例，顶层不动。

---

## 4. 工作包

### WP1 片上 Boot SRAM 产品化（S0，统一 128 KB）【RTL 改造与门禁已完成；待补跑 Linux 全量差分】

1. 新建 `rtl/perips/axi_sram_ctrl.v`：AXI4 slave（INCR/WRAP，32 B 行突发，`wstrb` 字节写，越界 `DECERR`），阵列通过 `sram_sp_wrapper`（64 KB = 16K × 32，带 byte-enable）例化。
2. `soc_memory_subsystem` 中 S0 改为 `axi_sram_ctrl`；`axi_ddr_model` 迁到 `tb/models/`，仅供遗留单元测试使用。
3. 预加载改走 wrapper 的 `` `ifndef SYNTHESIS `` 后门任务（`preload_sram_hex` 接口保持不变），可综合 RTL 中不再有 `initial` 清零。
4. 注错钩子（`SOC_AXI_RESP_ERROR_INJECT_*`、`SOC_HARDWARE_WALKER_AD_WRITE_ERROR_ENABLE`）改为 testbench 侧 AXI 注错桥 `tb/models/axi_resp_error_injector.sv`，从产品 RTL 中移除。
5. 删除死代码 `axi_sram.v`、`axi_ddr_behavioral.v`（或迁入 `tb/models/`）。

**验收**：`make rtl-frontend-compile`、`dut-block-unit-gate`、`coverage-strict-clean-gate` 通过；SpyGlass Lint/CDC/RDC 0 ERROR 且 `stop` 列表不含 S0 控制器；Blocking/Nonblocking Linux 全量差分 0 mismatch。

> [!NOTE]
> **P0 确认结果（2026-11-29，`cf8b835`）**：Linux 镜像**不依赖** S0 的超额容量，WP1 不必等 WP3。
> - 内核镜像 `ddr.hex`（实测 8,159,232 字 ≈ 31.1 MB）通过 `+DDR_HEX` → `preload_ddr_hex` 加载到 **S3** `axi_ddr4_controller`（Linux 配置 `DDR_DEPTH_WORDS=8M` 字 = 32 MB）。
> - `bootrom.hex` 仅 28 字，经 `+BOOT_ROM_HEX` 进 S4；`FW_HEX` 同时把它冗余预载到 S0。
> - S0 可寻址范围由 [axi_crossbar.v](../rtl/axi/axi_crossbar.v#L193) 决定：默认 64 KB（`addr[15:2]` 索引）；`SOC_LINUX_BOOT_ENABLE` 下扩为 **128 KB**（`0x0000_0000–0x0001_FFFF` 及 kseg0/kseg1 别名），Linux 把重定位后的异常桩放在上半 64 KB（如 `0x8001_0000`）；`0x0002_0000–0x07FF_FFFF` 由 crossbar 平移到 S3。
> - 现有固件最大 6,145 字（`cp0_sweep`，约 24 KB），均在 64 KB 内。
> - S0 例化的 `axi_ddr_model` 用的是 `DDR_DEPTH_WORDS`（4M/8M 字），`SRAM_DEPTH_WORDS` 参数在 RTL 中**未被使用**，阵列超出实际可寻址容量 32–64 倍。
>
> **WP1 拍板决议**：
> 1. **S0 物理容量统一为 128 KB（`SRAM_DEPTH_WORDS = 32768`，`32768 × 32-bit`）**：产品与 Linux 共用同一容量与地址映射，消除 `#ifdef SOC_LINUX_BOOT_ENABLE` 导致的 SRAM 容量分叉。
> 2. **S0 时序**：默认配置下 `axi_ddr_model`（`FAST_MODE=0`）带 LFSR 随机延迟，换成确定性 SRAM 控制器后周期行为会变；WP1 完成后复跑覆盖率与 Linux 全量差分，确认 IRQ 重放调度不受影响。

### WP2 Boot ROM 产品化（S4）【已完成】

1. 新建 `rtl/cache/rom_sp_wrapper.v`（或 `rtl/perips/`）：同步读 ROM 宏占位；`$readmemh` / `+BOOT_ROM_HEX` 仅在 `` `ifndef SYNTHESIS `` 内。
2. `axi_boot_rom` 只保留 AXI 读状态机 + 写通道 `SLVERR` 响应，阵列经 `rom_sp_wrapper` 例化。
3. SpyGlass `stop` 列表用 `rom_sp_wrapper` 替换 `axi_boot_rom`。
4. 同步读引入 1 拍延迟时，更新 `axi_boot_rom` 读时序并复跑 product boot 门禁。

**验收**：`product-*` bootrom 门禁、`dut-block-unit-gate`（BOOTROM 10/10）通过；`rtl-lint-hygiene-gate` 移除对 `axi_boot_rom` 的 `initial` 豁免。

### WP3 DDR 子系统边界（S3）【接口/DFI/占位/门禁已完成；签核需外部 IP】

已落地交付物：
1. **纯可综合 DDR4 子系统（`rtl/ddr/`，0 内部行为数组、0 `initial` 块）**：
   - [axi_ddr4_dfi_controller.v](../rtl/ddr/axi_ddr4_dfi_controller.v)：AXI4-to-DFI 4.0 子集控制器（实现 `T_RCD`/`T_RP`/`T_RAS`/`T_RFC`/`T_REFI`/`T_WR` 时序、`dfi_init_start/complete` 与 `dfi_phyupd_req/ack` 握手、无损 row/bank/col 地址切片、状态/错误接口兼容 `0x4000_6000`）。旧 `rtl/perips/axi_ddr4_controller.v` 在过渡期保留以维持现有 `soc_top` 门禁兼容，待 WP5 `soc_chip_top` 切换后退场。
   - [ddr4_phy_wrapper.v](../rtl/ddr/ddr4_phy_wrapper.v)：厂商 DDR4 PHY 黑盒槽位（综合视图为黑盒，仿真视图下 `` `ifndef SYNTHESIS `` 例化 `dfi_phy_stub`），已加入 SpyGlass `stop` 列表。
   - [ddr_subsys_wrapper.v](../rtl/ddr/ddr_subsys_wrapper.v)：产品 DDR4 子系统顶层（SoC AXI4 + 控制/状态 ↔ 片外 DDR4 x16 管脚组）。
2. **仿真模型外置（`tb/models/`，永不进入 `synth.f`）**：
   - [dfi_phy_stub.sv](../tb/models/dfi_phy_stub.sv)：DFI 4.0 ↔ DDR4 x16 双沿管脚仿真 PHY stub。
   - [ddr4_dram_behavioral.sv](../tb/models/ddr4_dram_behavioral.sv)：仅通过片外 DDR4 x16 管脚连接的独立片外 DRAM 行为模型（8 bank × open-row 跟踪、active-low `DM_n` 字节掩码）。
3. **协议检查与门禁**：
   - [ddr4_dfi_jedec_checker.sv](../tb/sva/ddr4_dfi_jedec_checker.sv) + [tb_ddr_subsys_dfi.sv](../tb/unit/ddr/tb_ddr_subsys_dfi.sv) + `make ddr-dfi-protocol-gate`：端到端实测通过（`act=8 rd=14 wr=14 pre=7 ref=1 vio=0`，含单字/字节掩码、跨 bank/row burst4、主动 refresh、PHY update 握手、越界 DECERR）。
   - 静态验收：`rtl-frontend-compile`（9/9，含 `ddr_subsys_dfi` `+define+SYNTHESIS`）、`verilator-lint-gate`（4/4，含 `ddr_subsys_dfi` `-DSYNTHESIS`）、`rtl-lint-hygiene-gate`、SpyGlass `lint/lint_rtl` on `ddr_subsys_wrapper`（**0 FATAL / 0 ERROR**）均 PASS。

**剩余外部签核依赖**：见 §6（厂商 DDR4 PHY IP / Micron 官方 DRAM 模型 / speed bin 冻结后方可置位 `DDR4_ENTRY_READY`）。

### WP4 SPI Flash 模型外置（S2）【已完成】

- [soc_memory_subsystem.v](../rtl/soc_memory_subsystem.v) 中 `g_flash_image_model`（`axi_flash_image_model`）已用 `` `ifndef SYNTHESIS `` 严格隔离，综合视图与 [filelists/synth.f](../filelists/synth.f) 仅保留可综合的 `axi_spi_flash` / `qspi_axi_xip`，彻底移除了 `axi_flash_image_model`、`spi_flash_behavioral`、`qspi_flash_quad_behavioral`（旧 `soc_top` / UVM 仿真兼容分支继续保留于非综合路径）。

### WP5 芯片顶层与文件列表【已完成】

1. 新增纯可综合芯片顶层 [soc_chip_top.v](../rtl/soc_chip_top.v)：在 GPIO/UART/SPI/QSPI/JTAG 之外完整导出片外 DDR4 x16 管脚组（`ddr_ck_t/c`、`ddr_cke`、`ddr_cs_n`、`ddr_act_n`、`ddr_addr[16:0]`、`ddr_ba[1:0]`、`ddr_bg`、`ddr_odt`、`ddr_reset_n`、`ddr_dq[15:0]`、`ddr_dqs_t/c[1:0]`、`ddr_dm_n[1:0]`），在 `SOC_USE_DFI_DDR_SUBSYS` 下经 `mips_soc_impl` / `soc_memory_subsystem` 直连纯可综合 `ddr_subsys_wrapper`。
2. `soc_top` 保留为过渡期仿真兼容顶层（现有门禁、UVM、覆盖率、Linux 差分不受影响）。
3. 新增 [filelists/synth.f](../filelists/synth.f)（129 个纯可综合 RTL 文件，`v2.1.x` 已消除全部异步读 SRAM，统一收敛至同步 `1RW` 单端口 SRAM/ROM 宏封装）与 [filelists/sim.f](../filelists/sim.f)（引用 `synth.f` + `tb/models/{dfi_phy_stub,ddr4_dram_behavioral}.sv`）；[run_rtl_synth_hygiene_audit.sh](../tb/unit/run_rtl_synth_hygiene_audit.sh) 已强门禁校验 `synth.f` 严禁包含 `tb/models/`、行为模型或未保护 `$readmemh`，并验证 `soc_chip_top` 在 `+define+SYNTHESIS +define+SOC_USE_DFI_DDR_SUBSYS` 下 `TFIPC=0`。
4. [spyglass_lint.tcl](../tb/lint/spyglass_lint.tcl)、[spyglass_cdc.tcl](../tb/cdc/spyglass_cdc.tcl) 与 [soc_chip_top.sgdc](../tb/cdc/soc_chip_top.sgdc) 已支持 `SPYGLASS_TOP=soc_chip_top`，`stop` 列表收缩为仅含 5 个工艺宏/PHY/ICG 黑盒（`rom_sp_wrapper`、`ddr4_phy_wrapper`、`sram_sp_wrapper`、`sram_1rw_be_macro`、`clkgate_icg`，**0 个行为模型、0 个异步读 SRAM wrapper**）。实测 `SPYGLASS_TOP=soc_chip_top` 下 `spyglass-lint-gate`、`spyglass-rdc-gate`、`spyglass-cdc-gate` 全部 **0 FATAL / 0 ERROR**。

### WP6 存储通路验证补强【已完成（前端可控部分）】

| 项 | 内容 | 门禁 | 实测结果 |
|---|---|---|---|
| DFI 协议检查 | 命令/写数据/读使能时序关系、`init_start/complete` 握手、`ctrlupd/phyupd` 互斥 | `make ddr-dfi-protocol-gate` | **PASS**（`act=8 rd=14 wr=14 pre=7 ref=1 vio=0`） |
| JEDEC 时序 SVA | `tRCD`/`tRP`/`tRAS`/`tRC`/`tRRD_S/L`/`tFAW`/`tWTR_S/L`/`tRTP`/`tWR`/`tRFC`/`tREFI`；同 bank 开页合法性；refresh 不饿死（[ddr4_dfi_jedec_checker.sv](../tb/sva/ddr4_dfi_jedec_checker.sv)） | `make ddr4-jedec-timing-gate` | **PASS**（`act=48 rd=32 wr=32 pre=48 ref=5 vio=0`） |
| ECC / RAS | 单比特（SBE 6 位）自动纠错 + 双比特（DBE）`ecc_uncorrectable_error` + AXI `SLVERR (2'b10)` 传播 + `ddr_subsys_wrapper` `INJECT_FATAL` 隔离（同步修复 `axi_ddr4_controller.v` DBE 漏报 `SLVERR` 缺陷） | `make ddr4-ecc-inject-gate` | **PASS**（`sbe=6 dbe=1 fatal_ok=1`） |
| 内存压力 | March-C- + 32b 数据/地址线 walking + 256 次伪随机读写/字节掩码并发 auto-refresh 与 `dfi_phyupd` 握手 | `make ddr4-memtest-gate` | **PASS**（`ops=256 act=599 rd=433 wr=431 pre=598 ref=13 vio=0`） |
| X-prop | 去掉 `initial` 后 `-xprop=tmerge +vcs+initreg+random` 上电回归 | `make xprop-gate` | **PASS (6/6)** |

> 边界说明：MRS（MR3→MR6→MR5→MR4→MR2→MR1→MR0）→ ZQCL 初始化序列与真实 PHY 训练（write leveling / read DQS gate / Vref）需待 §6 外部 DDR4 PHY/Controller IP 与 Micron 官方模型到位后补齐。

---

## 5. 实施顺序

```mermaid
flowchart LR
  P0["P0 已确认：Linux 镜像在 S3<br/>S0 仅需 64/128 KB"] --> W2["WP2 Boot ROM wrapper"]
  P0 --> W1["WP1 S0 收缩为 SRAM 宏"]
  P0 --> W3["WP3 DDR 子系统 + DFI + stub"]
  W2 --> W5["WP5 soc_chip_top + synth.f/sim.f"]
  W1 --> W5
  W3 --> W5
  W4["WP4 Flash 模型外置"] --> W5
  W5 --> W6["WP6 DFI/JEDEC/ECC/memtest/X-prop 门禁"]
  W6 --> EXT["外部 IP 到位后：PHY/Controller 替换 + 训练签核"]
```

每个 WP 完成后必须复跑：`rtl-frontend-compile`、`verilator-lint-gate`、`spyglass-lint/cdc/rdc-gate`、`dut-block-unit-gate`、`coverage-strict-clean-gate`；触及 S0/S3 数据通路的 WP 额外复跑 Blocking 与 Nonblocking Linux 全量差分（完整 7 个 nonblocking define）。

---

## 6. 外部依赖与解锁条件

以下项**不能**由前端单独关闭，状态以 [asic_c1_ddr4_phy_selection_plan.md](asic_c1_ddr4_phy_selection_plan.md)（`PHY_NOT_SELECTED`）和 [ddr4_external_input_acquisition.md](ddr4_external_input_acquisition.md) 为准：

| 依赖 | 用途 | 解锁后动作 |
|---|---|---|
| DDR4 PHY IP（含 DFI 端口表、加密仿真模型、`.lib`/LEF） | 替换 `dfi_phy_stub` / PHY 黑盒 | 适配 DFI 频率比与时序参数；跑 PHY 训练（fast-sim skip 与 full training 两种模式） |
| DDR4 Controller IP（可选） | 替换自研 `axi_ddr4_controller` | 寄存器映射与 `0x4000_6000` 契约对齐；驱动初始化序列 |
| DRAM 器件型号与 speed bin | JEDEC 时序参数、Micron 模型 | 冻结 SVA 参数；接入官方 DRAM 模型 |
| 板级拓扑与时序 | 读写延迟、ODT、Vref 训练范围 | 完成 D.3 剩余勾选项 |
| 晶圆厂 SRAM/ROM Compiler | 替换 wrapper 内部行为数组 | 宏实例化、BIST 接口、LEC |

满足以上条件并通过 D.3 全部条目后，方可置位 `DDR4_ENTRY_READY`。

---

## 7. 完成判据（关闭缺口 #5）

前端可独立关闭的部分（WP1–WP6）完成时，应同时满足：

1. `soc_chip_top` + `synth.f` 中**零行为级存储模型**，`rtl-lint-hygiene-gate` 强制检查通过。
2. SpyGlass `stop` 列表仅含 `sram_sp_wrapper`、`sram_1rw_be_macro`、`rom_sp_wrapper`、`ddr4_phy_wrapper`、`clkgate_icg`；Lint/CDC/RDC 均 0 ERROR / 0 FATAL。
3. 芯片顶层具备 DDR4 管脚；Controller↔PHY 为 DFI；DFI 协议 checker 与 JEDEC 时序 SVA 门禁通过。
4. 现有回归（覆盖率、UVM、Linux Blocking/Nonblocking 全量差分）全部通过，结果绑定提交 SHA。

此时缺口 #5 状态更新为 **🟡 RTL 边界已闭合，PHY/器件签核待外部输入**；外部依赖全部到位并完成 §6 后更新为 🟢。

---

## 8. 非目标

- 不自研量产级 DDR4 PHY（模拟/混合信号，属外购 IP）。
- 不在本方案内实现 LPDDR4/DDR5、多 rank、多通道。
- 不改变现有地址映射与 `0x4000_6000` 寄存器契约（如需调整另立变更）。
