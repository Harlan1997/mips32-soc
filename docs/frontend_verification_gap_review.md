# mips32-soc 前端 RTL 验证缺口评审（商用 SoC 视角）

> 评审对象：`master` @ `6013a54`（2026-11-27），工作区干净。最近一次 RTL 改动是 `cedd1fa`（cache/CPU/FPU hazard 加固）。本文是整体缺口分析，不是逐行 diff 评审。
> 本次没有跑任何仿真，下文结论全部来自静态检查仓库内容。

## 0. 现状评价

做得好的部分值得先肯定：

- **QEMU 差分体系完整**：有 retire trace、IRQ/Count/Random/Cycle/UART 回放、严格 manifest。blocking 和 nonblocking 两种配置都在 `39e60a8` 上完成了 Linux 终端负载闭环，各约 6.6e7 条指令、0 mismatch（见 [functional_evidence_registry.md](functional_evidence_registry.md#L2-L3)）。
- 有随机 ISG（[gen_random_mips_isa_test.py](../scripts/gen_random_mips_isa_test.py)），覆盖异常和 FPU。块级 unit tb、产品固件 gate 都比较齐全（`tb/unit`、`tb/soc_test/fw/tests` 下有 90 多个用例）。
- 证据纪律好：每项结论都绑定 commit、命令和产物，并明确写出 non-claim。

不过，按商用前端签核（Gate A–F）的标准看，**动态仿真的"深度"做得不错，"广度"和"正交手段"缺得很多**。[frontend_signoff_checklist.md](frontend_signoff_checklist.md) 中 Gate A/C/D/E/F 都还是 ⬜ pending。

---

## P0 — 不补就不能宣称商用前端签核

### 1. 静态验证基本空白：Lint / CDC / RDC / Formal

| 项 | 现状 | 证据 |
|---|---|---|
| Lint | 只有自研的 `rtl-lint-hygiene-gate`（脚本审计），尚未接入 SpyGlass/Ascent/Verilator lint 门禁 | [Makefile](../Makefile#L1328-L1329) |
| CDC/RDC | 没有工具，waiver 清单为空 | [cdc_waivers.md](cdc_waivers.md) |
| Formal | 只有 property 脚手架和"能编译"的 gate，没有引擎，也就没有任何 proven/bounded 结果 | [tb/formal/README.md](../tb/formal/README.md) |

已经能看到的**真实 CDC/RDC 风险**：

- **JTAG `tck` → `clk` 跨域是"演示级"实现**。RTL 注释原文是 *"Very simple CDC for demonstration (real JTAG needs proper async FIFOs)"*。目前只对 req 电平打 3 拍同步，32 位的 `axi_addr`/`axi_wdata` 多比特总线直接在 `clk` 域采样，回程的 `axi_rdata_sync` 也一样。见 [jtag_debug_top.v](../rtl/perips/jtag_debug_top.v#L209-L250)。
- **复位**：`soc_rst_n = rst_n & ~wdt_reset` 是组合逻辑生成的异步复位，没有同步释放。`rtl/clock/` 下的 `reset_sync`、`reset_agg`、`async_fifo`、`handshake_sync`、`clkgate_icg`、`pll_wrapper` **全部没有在 SoC 中例化**。见 [mips_soc_impl.v](../rtl/mips_soc_impl.v#L539-L547)。另外同一文件 L747 还在直接使用原始 `rst_n`，复位域不一致。

**需要补的**：

- 引入商用或开源 lint（如 Verilator/Verible）及商用 CDC、RDC 工具，做到 0 violation，waiver 必须有依据。
- 用 formal 证明以下内容：fabric 仲裁的 liveness 和无死锁、TLB、异常优先级、VIC 编码器、L1/L2 MSHR 计数不变量（至少 bounded）、ROB/nonblocking 的 ID 保序。

### 2. 覆盖率离商用门槛差距很大

- `urgReport/dashboard.html`（2026-11-24，349 个 test 合并）的 **Total** 结果：Score 38.83 / Line 41.06 / Cond 32.45 / **Toggle 10.78 / FSM 17.93** / Branch 30.73。
- 模块级（modlist）看，以下模块的 toggle 或 FSM 明显偏低：`qspi_axi_xip`、`mips_soc_impl`、`axi_ddr4_controller`、`apb_axi_dma`、`l1_cache_nb_cpu_axi`、`mips_cp0`、`axi_crossbar`、`mips_mdu`。
- 现行签核阈值只有 Score ≥ 75 / Toggle ≥ 60 / FSM ≥ 85（见 [signoff_criteria.md](signoff_criteria.md#L47-L51)），vPlan 目标是 99%，两者口径冲突。
- **功能覆盖面太窄**：全仓库约 20 个 covergroup，基本都集中在总线和 IRQ 上（`bus_contract_cg`、`pic_*`、`timer_*`、`uart_irq_*`……）。所谓"GROUP 100%"只说明这 15 个组打满了，不代表功能覆盖完整。下列维度**完全没有功能覆盖**：
  - CPU：指令类型 × 流水级冒险 × 前递路径，异常类型 × BD × EXL/ERL × 中断时机，分支预测命中/误预测 × 延迟槽
  - MMU/TLB：页尺寸 × hit/miss/invalid/modified × ASID × wired/random
  - Cache：line 状态转换、MSHR 占用深度、hit-under-miss、secondary-miss 合并、维护指令 × 脏行
  - FPU：运算 × 舍入模式 × 异常标志 × 特殊值（NaN/Inf/denorm）
  - DDR、QSPI、DMA 的协议状态与错误组合
- 随机回归基本是单种子（例如 `run_real_coverage_closure.sh` 固定 `+ntb_random_seed=1`）。

### 3. "被验证的配置"不等于"产品配置"

- RTL 里大约有 30 个 `` `define `` 开关，而且其中一部分会**改变 CPU/CP0/MMU/crossbar 的架构行为**，例如 `SOC_LINUX_BOOT_ENABLE`、`SOC_LINUX_GUEST_ENABLE`、`SOC_DELAY_SLOT_ROLLBACK_ENABLE`、`SOC_DISABLE_LINUX_IRQ_RESTART_HAZARD`。
- 默认配置是：`SOC_LINUX_BOOT_ENABLE=0`、`SOC_FPU_ENABLE=0`、`SOC_PRODUCT_BOOT_ENABLE=0`，nonblocking cache/CPU 和 L2 WB 都要手动 opt-in（见 [soc_config.vh](../rtl/include/soc_config.vh#L78-L117)）。而 Linux 闭环是在另一套 define 组合下跑出来的。
- `*_HAZARD_*`、`*_ROLLBACK_*` 这类开关看起来是针对 Linux 问题打的定点补丁（例如 `MEM PC = WB PC + 12` 推断 BD 的修复），需要做根因级验证（formal 或定向随机），不能只靠单一负载覆盖。

**需要补的**：

- 冻结**唯一的产品配置**，把只服务于仿真或调试的开关从产品 RTL 中移出。
- 对剩下的合法配置建立 config matrix 回归，每个配置都要跑 smoke、ISG 和 coverage。

### 4. 仿真专用初始化语义混在可综合 RTL 里

- `l2_cache_caching` 的 valid/dirty/plru 阵列依赖 `initial` 完成"冷启动初始化"，以此实现"warm reset 保留内容"（[l2_cache_caching.v](../rtl/cache/l2_cache_caching.v#L157-L159)）。`l2_cache_nb.v` 和 `axi_ddr4_controller.v` 也有 `initial`。**综合会忽略 `initial`，硅片上电后 valid 位是 X**，仿真通过并不能说明硅上正确。
- 要补的验证：
  - X-propagation 仿真（例如 VCS `-xprop`），以及"去掉 `initial`、随机初始化"的回归。
  - 硬件 cache 初始化/失效 FSM 及对应测试。
  - 明确 warm/cold reset 的规格（哪些阵列保留、哪些清零），并做复位场景的全组合测试（checklist F.8）。
- `l2_cache_wt` 在异步复位里循环清零 `valid_ram`（[l2_cache_wt.v](../rtl/cache/l2_cache_wt.v#L323-L324)）。功能上没问题，但需要和后端确认 flop 数量和实现方式。

### 5. 存储通路仍是行为模型

- 产品 `soc_memory_subsystem` 的后端存储是 `axi_ddr_model`（行为模型，见 [soc_memory_subsystem.v](../rtl/soc_memory_subsystem.v#L196-L290)）。`soc_top` 没有任何 DDR 管脚。DDR4 控制器配的是 `ddr4_phy_behavioral`：没有 DFI 接口，没有 JEDEC 合规的 DRAM 模型（例如 Micron DDR4 model），也没有 timing SVA（tRCD/tRP/tRAS/tFAW/tREFI……）。
- checklist D.3 全部未勾，文档自己也写明 `DDR4_ENTRY_READY` 尚未置位。

---

## P1 — 商用产品通常要求的验证项

| # | 缺口 | 现状 / 证据 | 需要补的 |
|---|---|---|---|
| 6 | ISA 合规与长程 cosim | 没有官方或第三方 compliance suite；Linux 差分约 6.6e7 条指令，单一负载 | 引入 MIPS32 R2 compliance（含特权态），完成 ≥1e9 条指令、多种子、多负载（busybox/LTP/stress-ng/FPU 用例）的 cosim，并纳入夜间回归（F.4/F.5） |
| 7 | 多核一致性 | 有 `dual_core_axi_subsystem`、IPI、TLB shootdown 切片；MESI/directory 标为 deferred | 如果双核在产品范围内：做内存一致性随机测试、litmus 测试（MP/SB/LB），LL/SC 跨核竞争，snoop 与 eviction 交叉 |
| 8 | UVM 环境只覆盖总线 | 只有 AXI master/slave agent；**没有** APB/UART/QSPI/JTAG/GPIO/DDR agent；全仓库**没有 `uvm_reg`（RAL）** | 建 RAL，自动跑复位值、bit-bash、access policy（RO/W1C/RC）测试（vPlan Gate D 要求 RAL 100%）；补外设协议 agent 和 scoreboard |
| 9 | 调试架构 | 没有 EJTAG（`Config` 的 EP=0），没有 SDBBP/DERET/DEPC、硬件断点、trace；JTAG 只是一个自定义 AXI master | 商用 MIPS 需要 EJTAG 或等价的 debug spec，才能接 OpenOCD/GDB；要验证 debug mode 进出、单步、断点 × 异常交互 |
| 10 | RAS / 故障注入 | 有 `ecc_secded_32` 模块和 cache parity gate，但 F.8 全部未勾 | SRAM/DDR ECC 单/双比特注入、AXI SLVERR/DECERR 在各个 master 上的传播矩阵、WDT 复位 × 在途事务、复位场景全组合 |
| 11 | 时钟/复位/低功耗架构 | 单时钟、单复位输入；ICG/PLL 没接；没有复位时序 FSM（E.2 未勾） | 如果产品有多个时钟域或时钟门控：补多域集成、CDC，以及 clock-gating 下的功能仿真；如果有电源域：UPF power-aware 仿真 |
| 12 | AXI 合规 | 自研 `axi_protocol_checker`；只支持 INCR、word size；没有 VIP | 用商用 AXI VIP 做 compliance，或者把自研 checker 扩展到全规范；明确 FIXED/WRAP/窄传输的支持边界或 SLVERR 策略 |

## P2 — 签核闭环和工程化

13. **性能验证**：CoreMark、STREAM、memcpy 都还没建档，BPU 命中率和 L2 命中率目标也没有验证（B.6/C.2/F.7）。
14. **外设范围**：I2C、SPI master、SD/eMMC、Ethernet、USB、PWM、RTC、eFuse/OTP、secure boot、GPIO 边沿中断目前都没有 RTL。需要先由产品定义确定范围，再进入 vPlan。
15. **回归基础设施**：没有 CI/夜间回归配置，没有多种子管理，没有回归看板，也没有 test ↔ vPlan 条目的自动追溯。
16. **文档口径冲突**：
    - [frontend_signoff_checklist.md](frontend_signoff_checklist.md) 基本还是 7 月的快照：FPU 写的是 N/A，但 RTL 已有 2.5k 行 FPU；UART D.1 未勾，但另一份文档已标 CLOSED。
    - [vplan.md](vplan.md#L189-L202) 的工具表仍写 QEMU/U-Boot/Linux 为 ✗。
    - vPlan 的 99% 覆盖率目标与 signoff_criteria 的 75% 阈值不一致。
    - 需要合并成一份单一事实源的 signoff tracker，并建立 release 包（RTL 冻结 SHA、命令、报告、未决风险）。
17. **产品 RTL 卫生**：`DCACHE_ARRAY_TRACE`、`L1_NB_DEBUG`、`DEBUG_*`、`SOC_AXI_RESP_ERROR_INJECT_*` 等调试和注错逻辑仍在产品 RTL 中，需要确认产品配置下这些逻辑被完全裁掉（lint/综合报告中可见）。

---

## 建议的收敛顺序

```mermaid
flowchart LR
  A["冻结产品配置<br/>清理 sim-only 语义"] --> B["Lint + CDC/RDC<br/>修 JTAG CDC / 复位同步"]
  B --> C["X-prop + 随机初始化回归"]
  C --> D["功能覆盖模型扩展<br/>CPU/MMU/Cache/FPU/DDR"]
  D --> E["多种子回归 + RAL<br/>覆盖率冲到 99%"]
  E --> F["Formal 关键块<br/>ISA compliance + 1e9 cosim"]
  F --> G["DDR 真实模型 / EJTAG / RAS<br/>（按产品范围）"]
  G --> H["Gate F 签核 + Release 包"]
```

> [!IMPORTANT]
> 有几项需要先由产品定义拍板，否则验证范围无法收敛：双核是否进入产品、DDR4 PHY 的选型、是否需要 EJTAG、外设清单、时钟和电源域规划。
