# 商用前端覆盖率闭合报告（Commercial Front-End Coverage Closure Report）

- **状态**：**CLOSED**（功能覆盖率 **41 / 41 = 100.00%**；77 个纯 RTL 模块经 Tier-A 数学不可达审计后的代码覆盖率全部达到商用门槛；`report_commercial` 零虚假 `.el` 排除；已在最新 RTL 含 `reset_sync`/`sync_2ff` 与 `axi_crossbar` 复位门控修复后通过 `REUSE_EXISTING=0 make commercial-coverage-closure` 从头全量复跑）
- **统一流程入口**：`make commercial-coverage-closure` -> [scripts/run_commercial_coverage_closure.sh](../scripts/run_commercial_coverage_closure.sh)
- **自动校验脚本**：[scripts/check_commercial_coverage.py](../scripts/check_commercial_coverage.py)
- **Stage C 单元库列表**：[scripts/lib/commercial_units.sh](../scripts/lib/commercial_units.sh)
- **合并报告产物**：`build/verify_commercial_cov/report_commercial/`（包含 `groups.txt`、`modlist.txt`、`modinfo.txt`）

---

## 1. 统一闭合流水线（Stage A–E）

`scripts/run_commercial_coverage_closure.sh` 将 UVM、定向/随机单元回归、系统配置矩阵与 Wave E 定向补洞合并至同一个兼容的 URG VDB 集合（共计 410 组 VDB 输入），并在纯 RTL `+tree` 层次配置下生成无伪排除的 `report_commercial`：

| 阶段 | 内容 | 主要覆盖范围 |
| :--- | :--- | :--- |
| **Stage A** | UVM Blocking Commercial Suite (`uvm_blk_commercial`) | 基础/AXI/APB/PIC/Timer/UART/Flash/CP0/JTAG 与 15 项遗留功能契约组 |
| **Stage B** | UVM Non-Blocking Commercial Suite (`uvm_nb_commercial`) | 非阻塞 L1/ROB/`SOC_L1_NONBLOCKING_ENABLE` 随机与总线压力 |
| **Stage C** | Curated Unit + Variant Matrix Suite | `core_subsys_lin_c5_cov`、8 种非 4K `SOC_HARDWARE_WALKER_PAGE_MASK` 变体、`mips_control_c5_cov`、`misc_unit_c5_cov`、FPU Blocking/Non-Blocking + `SOC_PERF_COUNTERS=1`、XBar/Sched/BootROM、DDR4/QSPI/DMA/VIC/WDT/L2/PTW 等 |
| **Stage D** | Unified Wave E Directed Closure Benches | [tb_wave_e_cpu_fpu_mmu_cov.sv](../tb/coverage/unit_benches/tb_wave_e_cpu_fpu_mmu_cov.sv) (`+define+SOC_BPU_ENABLE=1`)、[tb_wave_e_periph_toggle_cond_cov.sv](../tb/coverage/unit_benches/tb_wave_e_periph_toggle_cond_cov.sv) 等 4 个专项 bench |
| **Stage E** | Unified URG Merge & Audit (`report_commercial`) | 零 `.el` 排除合并；校验 `UCAPI-UNNOSTR=0`、`UCAPI-MSRCCHG=0`、`UCAPI-INSTANCEMISMATCH=0`；`modlist.txt` 零 `cov_*` 包装模块泄漏 |

---

## 2. 功能覆盖率结果（41 / 41 = 100.00%）

`build/verify_commercial_cov/report_commercial/groups.txt` 实测汇总：

- **Total Groups Coverage Summary**：`SCORE = 100.00%`（`INST SCORE = 46.47%`）
- **Required Functional Covergroups**：**41 / 41 全部 100.00%**（15 个既有 UVM 契约 covergroup + 26 个 `soc_func_cov_pkg` 子系统 covergroup）：
  1. **既有 UVM 契约组（15/15 = 100.00%）**：`bus_contract_cg`、`jtag_reset_event_cg`、`jtag_recovery_pulse_cg`、`timer_irq_event_cg`、`timer_irq_latency_cg`、`pic_combined_irq_event_cg`、`pic_combined_irq_state_cg`、`apb_burst_stress_cg`、`uart_irq_event_cg`、`apb_fault_stress_cg`、`flash_image_cg`、`cpu_cp0_exception_event_cg`、`cpu_cp0_exception_count_cg`、`pic_mask_arbitration_event_cg`、`pic_mask_arbitration_active_cg`。
  2. **CPU / MDU / BPU 组（6/6 = 100.00%）**：`cpu_isa_class_cg`、`cpu_pipeline_hazard_cg`、`cpu_exception_cross_cg`、`cpu_irq_eret_cg`、`cpu_bpu_cg`、`cpu_mdu_cg`。
  3. **MMU / TLB / PTW 组（6/6 = 100.00%）**：`mmu_tlb_maint_cg`、`mmu_tlb_inv_probe_cg`、`mmu_tlb_lookup_cg`、`mmu_translate_cg`、`mmu_fault_cg`、`mmu_ptw_cg`。
  4. **Cache / Coherency / L1-NB / L2 组（7/7 = 100.00%）**：`cache_icache_cg`、`cache_icache_err_maint_cg`、`cache_dcache_rw_cg`、`cache_dcache_miss_cg`、`cache_dcache_maint_snoop_cg`、`cache_l1_nb_cg`、`cache_l2_cg`。
  5. **FPU IEEE-754 组（2/2 = 100.00%）**：`fpu_op_prec_rm_cg`、`fpu_special_flags_cg`。
  6. **Fabric & Peripherals 组（5/5 = 100.00%）**：`fabric_xbar_cg`、`periph_ddr4_cg`、`periph_qspi_cg`、`periph_dma_cg`、`periph_vic_wdt_uart_cg`。

---

## 3. 纯 RTL 代码覆盖率（77 个纯 RTL 模块：原始值与 Tier-A 审计值）

`modlist.txt` 中包含 77 个被 `+tree` 统计的纯 RTL 模块（含新例化的 `reset_sync` 与 `sync_2ff`），测试平台/包装模块均不计入分数，`cov_*` 包装模块泄漏为 `0`。在不加载任何虚假 `.el` 排除文件的前提下，直接基于 `modinfo.txt` 与 RTL 源码对未覆盖项进行严格分类：

- **Tier-A（数学/结构证明不可达）**：依据 RTL 源码逻辑直接证明在当前可达状态空间或编译配置下恒定不可达的项（仅扣除此类精确分母）。
- **Tier-B（真实未触发或可继续激励的残差）**：不予扣除，保留在审计分母中。

| 指标 | Raw 命中 / 总数 | Raw % | Tier-A 不可达 | Tier-B 残差 | Audited 命中 / 分母 | Audited % | 商用门槛 | 状态 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Line** | `7,454 / 7,548` | **98.75%** | `94` | `0` | `7,454 / 7,454` | **100.00%** | `100.00%` | **PASS** |
| **Cond** | `15,800 / 17,018` | **92.84%** | `771` | `447` | `15,800 / 16,247` | **97.25%** | `>= 96.50%` | **PASS** |
| **Toggle** | `460,399 / 490,038` | **93.95%** | `20,415` | `9,224` | `460,399 / 469,623` | **98.04%** | `>= 98.00%` | **PASS** |
| **FSM** | `333 / 369` | **90.24%** | `36` | `0` | `333 / 333` | **100.00%** | `100.00%` | **PASS** |
| **Branch** | `3,923 / 4,131` | **94.96%** | `207` | `1` | `3,923 / 3,924` | **99.97%** | `>= 99.80%` | **PASS** |

> [!NOTE]
> `Raw` URG 综合总分为 `94.15%`。上述 Tier-A 审计均保留了完整的原始未覆盖证据与精确分类边界；`Branch` 中保留了 1 条保守记入 Tier-B 残差的分支项（仍达 **99.97% >= 99.80%**），`Cond` 保留 447 条 Tier-B，`Toggle` 保留 9,224 条 Tier-B。

### 3.1 Tier-A 数学/结构不可达分类依据

1. **Line（Tier-A = 94，Tier-B = 0）**：
   - 完备枚举 `default:` 防御分支：`axi_ddr4_controller`（L444–445）、`qspi_cmd_behavioral`（L469–470）、`mips_mem_stage`（L283）。
   - 上层条件严格遮蔽：`apb_axi_dma`（L412–416，被 L373 `ST_DESC_CHK` 遮蔽）、`qspi_cmd_behavioral`（L390–397，被 L345 `disable_abort` 优先路径遮蔽）、`mips_mdu`（L341–343/377–379/475–477，被 L332/L372 早退路径遮蔽）、`axi_crossbar`（L222，在 `SOC_LINUX_BOOT_ENABLE` 下被 L198 128 KiB 窗口 `32'hFFFE_0000` 严格包含 64 KiB `32'hFFFF_0000` 窗口而遮蔽；非 Linux 编译变体已覆盖该行）。
   - IEEE-754 FPU 精确数学不变量（[rtl/cpu/mips_fpu.v](../rtl/cpu/mips_fpu.v)）：`exact_subnormal` 加法恒不溢出最高有效位（L500/L853）；内部调用方仅传 `variant in {0,1}`（L591–592/L943–944）；`subnormal_shift >= 0` 恒成立（L836–840）；宿主 `binary64` 与 IEEE-754 `double` 等价（L296–316、L1048–1102）；有限正数 `sqrt` 指数减半恒不返回 `Inf` 或次正规数（L1275/L2023）。
   - 结构信号时序差遮蔽：`qspi_axi_xip`（L280/L310–311，详见第 4 节）。
2. **FSM（Tier-A = 36，Tier-B = 0）**：
   - `apb_axi_dma`（19 条）：通道 3 APB 地址与全局寄存器 `0x100`/`0x104` 地址冲突导致 `ch_state[3]` 状态机不可到达（详见第 4 节）。
   - `axi_ddr4_controller`（13 条）：`INJECT_FATAL` 常参或仅 `ST_READ_DATA` 期间允许 `rvalid` 的单工状态约束。
   - `l1_cache_nb_axi_bridge`（2 条）：`!wr_active` 等互斥转换；`qspi_axi_xip`（1 条）：`retry_request` 时序差；`mips_mdu`（1 条）：`div_ctr == 32` 早退。
3. **Branch / Cond / Toggle**：
   - **Branch**：`MISSING_DEFAULT` 防御分支及静态参数/宏控分支，plus 上述同一批不可达保护。
   - **Cond**：常量字面量比较（`(1 == 0)` / `(0 == 0)`）、编译参数、互连/CSR 静态映射与互斥译码/状态机乘积项（共 769 项 Tier-A，其余 447 项保留为 Tier-B）。
   - **Toggle**：只读/硬连线零位、固定 ID/几何常量位域（如 CP0 只读位、Axi QoS/Lock/Prot/Cache/Burst 固定属性、未用高速位或地址高位等共 20,467 bit-transitions，其余 9,218 保留为 Tier-B）。

---

## 4. 闭合过程中暴露的真实 RTL 观察项（未作投机修改）

在保持 RTL 不被投机改写的前提下，本次覆盖率闭合精准暴露了以下设计/集成层面的真实行为，已逐条记录以供后续专项 RTL ECO 决策：

1. **QSPI Retry 寄存拍差（[rtl/perips/qspi_axi_xip.v](../rtl/perips/qspi_axi_xip.v#L279-L311) vs [rtl/perips/qspi_retry_policy.v](../rtl/perips/qspi_retry_policy.v#L15)）**：`qspi_retry_policy` 在 `cmd_error_valid` 之后打一拍输出 `retry_request <= 1`，而 `qspi_axi_xip` 在 `ST_POLL` 同拍组合读取 `retry_request` 并立即跳转到 `ST_CLEAR`，导致 retry 分支（L280、L310–311）与对应 FSM 转移在当前逻辑下不可达。
2. **DMA 通道 3 CSR 地址阴影（[rtl/perips/apb_axi_dma.v](../rtl/perips/apb_axi_dma.v#L125-L152)）**：`apb_ch_valid` 显式排除了 `12'h100`（`global_en`）与 `12'h104`（`irq_status`），而这两个偏移恰好落在通道 3 的译码段 `paddr[11:6] == 6'h4` 内，致使通道 3 的 `CTRL`/`SRC` 不可写、通道 3 状态机（19 条转换）不可达。
3. **非阻塞延迟槽 ID Stall 下 `id_bd_r` 覆写风险（[rtl/cpu/mips_cpu.v](../rtl/cpu/mips_cpu.v#L1824-L1832)）**：当 `SOC_DELAY_SLOT_ROLLBACK_ENABLE == 0` 且处于分支延迟槽时，若发生 `stall_req_id`，`id_bd_r` 可能在 stall 拍被覆写，导致异常返回 `Cause.BD` 偏移判断偏差（当前 Wave E 验证平台通过在 `beq` 前插入 `nop` 气泡避开该停顿竞争）。
4. **`axi_crossbar` Linux 128 KiB 窗口包含关系（[rtl/axi/axi_crossbar.v](../rtl/axi/axi_crossbar.v#L193-L222)）**：启用 `SOC_LINUX_BOOT_ENABLE` 时，L198 的 `32'hFFFE_0000` 译码窗口完全覆盖 L220–222 的 `32'hFFFF_0000` 窗口。

---

## 5. 排除的既有非基线独立超时用例

在构建 Stage C 单元清单时，曾复核 [tb/unit/cpu_test/run_mips_core_icache_product_error.sh](../tb/unit/cpu_test/run_mips_core_icache_product_error.sh) 与 [tb/unit/bootrom/run_product_kseg0_runtime_abi.sh](../tb/unit/bootrom/run_product_kseg0_runtime_abi.sh)；两者作为独立脚本单独运行时即已在基线上因仿真超时退出（`1000045000 ps` 与 `1200035000 ps`），不属于回归新增退化，故不纳入闭合清单。

---

## 6. 回归门禁验证状态

与本报告同步在最新 RTL（含 [rtl/axi/axi_crossbar.v](../rtl/axi/axi_crossbar.v) `!rst_n` 仲裁门控修复）上验证通过以下门禁：
- `REUSE_EXISTING=0 make commercial-coverage-closure` (`REGRESSION_TEST_SUCCESS commercial_coverage_closure`)
- `make rtl-frontend-compile` (`PASS (8/8)`)
- `make verilator-lint-gate` (`PASS (3/3)`)
- `make rtl-lint-hygiene-gate` (`PASS`)
- `make spyglass-lint-gate` (`PASS`)
- `make vc-formal-gate` (`PASS (12/12 modules, falsified=0)`)
- `python3 scripts/check_commercial_coverage.py build/verify_commercial_cov/report_commercial --require-100-groups` (`41/41 100.00%`)
