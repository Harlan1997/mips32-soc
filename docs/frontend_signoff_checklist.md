# 前端签核清单 (v0)

> 状态：v0 草案。逐 phase 展开 `docs/vplan.md` §3 phase gate 为**可勾选清单**。每 phase 结束时由验证 lead + 架构师逐条 sign-off；未打勾项进入 blocker list，不允许过 gate。
>
> 与 `docs/signoff_criteria.md`（当前"current-contract"签核，只覆盖既有 RTL 契约）互补：本文件是**面向 AP 级前端交付**的完整签核契约。
>
> **当前状态口径（2026-08-08）**：下方 2026-07-26 Session 是历史快照，不覆盖后续
> `integration/function-contract` 的功能证据。当前功能状态以
> `docs/functional_completeness_plan.md` 的 gate 记录为准；本清单只保留“有限切片已验证”
> 与“完整产品能力仍 deferred”的区分。

---

## Session 2026-07-26 进度速览

Phase B **CPU 内核商用化** 主体交付完成（core-done 或 partial），共 15 个 commit（`cedcd5f` – `8429467`）已推送至 origin/master。子系统在 `SOC_MMU_ENABLE=0`, `SOC_BPU_ENABLE=0` 默认下与前一 baseline 保持 bit-identical，或行为按规格改进（RI/ERET 计数下降）。

| Phase | 交付 | commits | unit tb |
|---|---|---|---|
| A 部分 | 仓库清理 + 前端文档基线（编码规范 / vPlan / 签核清单 / 13 块级 spec） | cedcd5f, edfa5c1, 91a3dab, c2f7c9e | — |
| B.1 | CP0 静态寄存器 (PRId/EBase/Config 0-3/HWREna/IntCtl/ErrorEPC) + sub-select | a9306ea | ✔ (cp0) |
| B.2 | CP0 Timer (Count/Compare/TI/DC/IPTI) | 8739eb8 | ✔ (cp0) |
| B.3.a | CP0 MMU 寄存器（Index/Random/Wired/EntryHi/EntryLo0/1/PageMask/Context/BadVAddr）| 0f6c7bd | ✔ (cp0) |
| B.3.b | TLB 数据阵列 (64-entry FA) + TLBR/TLBWI/TLBWR/TLBP | 4160ea1 | ✔ (cp0) |
| B.3.c | MMU 翻译模块 + TLB 双 lookup 端口 (identity 默认) | 0b63cb1 | ✔ (mmu) |
| B.3.d | MMU fault → 异常路径 + BadVAddr / Context.BadVPN2 硬件更新 | 43303b7 | ✔ (cp0) |
| B.4 | 用户/内核态 (KSU + CU0 + user-kseg AdEL/AdES + CpU 异常) | 11e3a9d | ✔ (cp0) |
| B.5 | 精确异常 (BD-in-pipeline + ErrorEPC/ERL 语义) | d3e0fd5 | ✔ (cp0) |
| B.6 | BPU (BTB/BHT/RAS, observer 模式) | b1183a4 | ✔ (bpu) |
| B ISA R2 | CLZ/CLO/SEB/SEH | 99c8bee | ✔ (alu) |
| B ISA R2 v2 | MOVN/MOVZ/WSBH/ROTR/ROTRV | 8429467 | ✔ (alu) |
| C.1 (rev) | tb mailbox 观察绑定改看 VA (mem_vaddr) — 未来 MMU 上线前置 | 15c50ed | — |

累计 unit tb 覆盖 ~130 checks，SoC 冒烟 `REGRESSION_TEST_SUCCESS` 全程保持。

**当前未完成 / 明确 deferred**：Phase A.1 覆盖率 99% 闭合、完整 ISA/compliance、BPU 性能基准与完整 speculative fetch、FPU（可选）、Linux/kernel boot、完整 OS 级多页尺度压力、ECC、外部 EIC/VEIC、formal 和综合相关签核。`SOC_MMU_ENABLE=1` 已有最小 kseg1 Boot ROM、TLB refill/invalid/Modified、ASID/context-switch、opt-in I/D micro-TLB、kseg0 runtime 和 CacheErr/vector directed gates；完整 OS/MMU 语义仍未闭合。产品普通 BEV/EBase、TLB refill、有限 vectored interrupt 和 CacheErr 向量已有切片证据，但不代表量产异常策略完成。

---

## 使用方式

- 每条清单格式：`- [ ] 描述  (依据文档 / 命令)`
- 已完成打勾 `[x]`；不适用打 `[N/A]` 且必须注明原因
- 每 phase 单独 Sign-off 记录段：日期 / 签核人 / 备注 / blocker

---

## Phase A — 稳定基础 & 清理 (Gate A)

### A.1 覆盖率商用闭合（Stage A–E / Tier-A 审计）
- [x] `make current-contract-signoff` / `make coverage-strict-clean-gate` 通过（15 项既有功能契约组 100.00%）
- [x] `make commercial-coverage-closure` 统一合并报告闭合，且 `report_commercial` **零虚假 `.el` 排除**（见 [commercial_coverage_report.md](commercial_coverage_report.md)）
- [x] 纯 RTL 77 模块 Tier-A 审计覆盖率全部达标：Line **100.00%**、FSM **100.00%**、Branch **99.97%** (≥ 99.80%)、Toggle **98.04%** (≥ 98.00%)、Cond **97.25%** (≥ 96.50%)
- [x] **41 / 41** 项必需功能覆盖组全部 **100.00%**（15 项既有契约 + 26 项 `soc_func_cov_pkg`；`check_commercial_coverage.py --require-100-groups` 通过）
- [x] URG 合并零结构污染：`UCAPI-UNNOSTR=0`、`UCAPI-MSRCCHG=0`、`UCAPI-INSTANCEMISMATCH=0`，`modlist.txt` 零 `cov_*` 包装泄漏

### A.2 仓库清理
- [x] `.gitignore` 覆盖 `fullexclude.*` / `scratch/`
- [x] `tb/coverage/` 生产资产纳入 git 追踪
- [x] `rtl/` 内无仿真产物 (simv, csrc) 与 patch_*.py 脚本 —— 已从 git 移除（可复现的 VCS 产物 + 无引用的死脚本；其一 `patch_soc.py` 含硬编码 `/home/admin/iccode/...` 路径，属签核违规）。`.gitignore` 已覆盖，未来重生成不再入库。
- [x] `git status --short` 除 build/ 外全干净（`.claude/` 会话状态已 gitignore 并 untrack）

### A.3 Lint 基线
- [x] Verilator RTL Lint 门禁通过（`make verilator-lint-gate`，3/3 配置 0 error / 0 latch / 0 multidrive）
- [x] SpyGlass `lint/lint_rtl` 与 `cdc/cdc_verify_struct` 已通过（`make spyglass-lint-gate` 0 Fatal / 0 `InferLatch`；`make spyglass-cdc-gate` 0 CDC ERROR；`CombLoop` 204 条待后续分支评估）
- [x] VC Formal FPV 已接入（`make vc-formal-gate`，12/12 模块 `falsified=0`，133 proven / 42 covered）

### A.4 文档基线
- [x] `docs/rtl_coding_style.md` v0 通过
- [x] `docs/vplan.md` 已更新至 v0.2（对齐 Lint/Formal/QEMU/Linux/FPU/覆盖率现状）
- [x] `docs/RELEASE_BASELINE.md`、`docs/frontend_signoff_checklist.md` & `docs/commercial_coverage_report.md` 已建立/对齐
- [x] Phase B 前置 spec 全部 v0：cp0 / mmu_tlb / bpu / mdu (+ fpu)
- [x] Phase C 前置 spec 全部 v0：icache / dcache / l2 / axi_fabric
- [x] Phase D 前置 spec 全部 v0：vic / uart_16550 / qspi / ddr3（其余外设复用行业标准，spec 随实施同步补）
- [x] Phase E 前置 spec：clock_reset

### Gate A Sign-off

| 项 | 状态 | 签核人 | 日期 | 备注 |
|---|---|---|---|---|
| A.1 覆盖率 | ✅ 已闭合 |  | 2026-11-28 | 41/41 功能组 100%，77 RTL 模块 Tier-A 审计达标（已于最新 RTL 复跑） |
| A.2 清理 | ✅ 完成 |  | 2026-11-27 | 无产物/死脚本污染 |
| A.3 Lint/CDC/Formal | ✅ 阶段闭合 |  | 2026-11-29 | Verilator 3/3 + SpyGlass Lint (0 InferLatch) + SpyGlass CDC (0 ERROR) + VC Formal (12/12) 全部通过 |
| A.4 文档 | ✅ 全部 |  | 2026-11-28 | 已完成 P2-#16 收口与 `RELEASE_BASELINE.md` |

---

## Phase B — CPU 内核商用化 (Gate B)

### B.1 静态寄存器扩展 (commit a9306ea)
- [x] CP0 PRId 只读寄存器实现 (硬编码 vendor/PID/rev)
- [x] CP0 EBase 可写基址 + CPUNum 只读
- [x] CP0 Config / Config1 / Config2 / Config3 实现（值反映真实几何）
- [x] CP0 HWREna 存储 + 写掩码 (RDHWR 指令暂 defer 到 B.4.2)
- [x] CP0 内 `$display` 语句迁至 `SIMULATION` 围栏
- [x] 现有 firmware regression 全绿（不引入回归）
- [x] (bonus) sub-select routing (inst[2:0]) 支持 (regnum, sel) 全 8-bit CP0 地址

### B.2 定时器与中断 (commit 8739eb8)
- [x] CP0 Count 自由计数 + Compare 相等触发
- [x] Cause.TI / Cause.IV / IntCtl.IPTI 联动 Timer
- [~] IntCtl.VS / vectored interrupt：IP-based `EBase+VS` 路由已有 directed gate；完整 VS 间距策略和量产中断契约仍 deferred
- [x] 8 位 IM × 8 位 IP 中断裁决正确
- [x] Timer/UART/DMA/PIC 中断 firmware 场景全绿（regression preserved）

### B.3 MMU / TLB (commits 0f6c7bd + 4160ea1 + 0b63cb1 + 43303b7)
- [x] 64-entry 主 TLB (fully-assoc, PageMask-aware probe)
- [x] 4-entry micro-TLB 分离 (I / D) — `SOC_MICRO_TLB_ENABLE=1`，`make micro-tlb-gate product-mmu-micro-tlb-gate`
- [x] PageMask-aware 页尺度 lookup — 4KB/16KB/64KB/256KB/1MB/4MB/16MB 已有 TLB 与 product gate；完整 OS 页表压力仍 deferred
- [x] TLBR / TLBWI / TLBWR / TLBP 指令语义正确 (35/35 unit tb)
- [x] Refill / Invalid / Modified 异常路径 (ExcCode 1/2/3) 挂到 pipeline
- [x] Machine Check (multi-hit) 检测 — lookup/probe 对所有重复有效匹配置位 multi-hit，`make tlb-asid-policy-gate`
- [x] ASID 8-bit 隔离 firmware 测试 —— `tlb_asid_policy`、OS context-switch 和 process-pressure gates 已通过；长期 OS allocator/shootdown 仍 deferred
- [x] Wired / Random 语义（Random 硬件递减到 Wired，Wired 写重置 Random）
- [x] kseg0/1 直通决策、useg/kseg2/3 走 TLB 决策（gated by SOC_MMU_ENABLE=0 默认 identity 兼容当前 firmware）
- [x] `SOC_MMU_ENABLE=0` 兼容模式：现有 firmware regression 全绿
- [~] `SOC_MMU_ENABLE=1` 产品启动 —— kseg1 Boot ROM、BEV refill、wired mapping、kseg0 runtime
      和 EBase `Mod` recovery 已有 firmware/SoC gates；Linux head.S、完整 allocator/page-table、
      TLB shootdown 和 kernel boot 仍 deferred。

### B.4 用户 / 内核态 (commit 11e3a9d)
- [x] Status.KSU=00/10 切换正确 (RTL 支持，unit tb 验证)
- [x] User 模式访问 kseg0/1/2/3 → AdEL/AdES (MMU 硬架构性检查)
- [x] User 模式访问 CP0 → Coprocessor Unusable 异常 (id_cpu_unusable 门)
- [x] Status.CU0 使能允许 User 模式访问 CP0
- [x] RDHWR $rd, sel 指令 (Count/CPUNum/UserLocal) —— `$0/$1/$2/$3/$29` 解码、HWREna 用户权限、CpU 负例和 TLS runtime 已由 `make cp0-rdhwr-gate` 验证；完整 privileged ISA 仍 deferred

### B.5 精确异常 (commit d3e0fd5)
- [x] BD-in-pipeline: 前一 cycle branch/jump → 下一 cycle ID 指令标 delay slot
- [x] Cause.BD 正确设置; EPC = PC-4 (延迟槽异常)
- [x] Status.ERL 可写; ERET 按 ERL 优先级清 ERL 或 EXL
- [x] intr_req 加 !ERL 条件
- [x] epc_out 按 ERL 选 ErrorEPC / EPC
- [x] 产品普通异常向量：BEV=1 时 `0xBFC0_0380`，BEV=0 时 `EBase+0x180`；prototype 保持 literal `0x00000180`
- [~] TLB refill / vectored interrupt / cache-error 向量 —— refill/invalid/Modified、IP-based
      vectored interrupt、CacheErr hardware/ERL/ErrorEPC 和产品 I-cache CacheErr recovery 已有
      directed gates；ECC、外部 EIC/VEIC 和量产异常策略仍 deferred
- [ ] Formal proof: 异常优先级正确 — 待 Phase F formal 设施

### B.6 分支预测 (commit b1183a4)
- [x] BTB 256 + BHT 256 (2-bit sat) + RAS 8 存储与预测逻辑 (12/12 unit tb)
- [x] `SOC_BPU_ENABLE=0` 兼容模式 (预测输出不消费)
- [x] IF next_pc 从 BPU 重定向 —— `SOC_BPU_ENABLE=1` opt-in gate 已覆盖 delay-slot 后 target、实际 resolve recovery；完整 fetch queue/多在途分支仍 deferred
- [ ] CoreMark / Dhrystone 分支命中率 ≥ 88%/90% — 需 CoreMark 集成
- [ ] 误预测 1-bubble 冲刷 — 待 IF 重定向

### B.7 MDU 多周期
- [x] DUT 合入后的功能完备性复审：当前 `rtl/cpu/mips_mdu.v` 已接入 CPU，块级与 CPU-visible 门禁通过
- [ ] Booth radix-4 乘法 5-cycle（当前为 behavioral `*` 的 3-cycle 模型）
- [ ] Radix-2 除法 18-cycle，早退出到 3 cycle（当前为最多 32 次迭代）
- [x] MADD/MADDU/MSUB/MSUBU + MUL 实现；CLO/CLZ 保持在 ALU 路径
- [x] MFHI/MFLO stall 遇 busy MDU（由 CPU MDU hazard/stall 路径和 CPU 门禁覆盖）
- [x] Flush-to-IDLE 语义 —— `mips_mdu.flush` 接入 CPU `exception_flush | ctx_restore_req`；在途乘法/除法取消后回到 IDLE、保持 HI/LO、抑制完成脉冲，`make mdu-flush-gate` 覆盖取消与重新发射；BPU 无独立 flush 输入仍属当前架构边界
- [ ] MDU stall 占正常 workload < 5% cycles（缺少 CoreMark/Dhrystone 性能基准）

当前可签收范围：`make mdu-cpu-gate` 与 `make dut-block-unit-gate` 的 MDU 子项均通过，覆盖
MULT/MULTU/DIV/DIVU、HI/LO 移动、MADD/MADDU/MSUB/MSUBU、MUL、除零、符号边界和
小操作数早退。上述未勾选项是性能/取消语义扩展，不属于当前 CPU-visible 功能闭合。

### B.8 FPU CP1（可选）
- [N/A] 决策：Phase B 是否含 FPU
- 若含：IEEE 754 单精度加减乘除/sqrt/比较/转换全通过 SoftFloat compliance

### B.9 综合验证
- [ ] MIPS32 R2 ISA compliance test suite 100%
- [ ] ISA-Ref 联合仿真 (QEMU-MIPS) ≥ 1e9 retired instructions 无 mismatch
- [ ] CoreMark 基线跑通 + CPI 建档
- [x] Dhrystone 基线跑通（`make perf-dhrystone-gate`；100-run RTL validation baseline；不等同于 DMIPS/MHz 成绩）
- [ ] SVA 断言库 (bind checker) 全 assert 通过 + 关键 property 100% cover
- [ ] Formal proof 记录：TLB FSM / 异常优先级 / BPU FSM (proven or bounded)

### 历史 Session Sign-off（2026-07-26，不作为当前 integration 状态）

| 项 | 状态 | 签核人 | 日期 | 备注 |
|---|---|---|---|---|
| B.1 静态寄存器 | ✅ core done |  | 2026-07-26 | 存储/写掩码/读回全套；RDHWR defer B.4.2 |
| B.2 Timer      | ✅ core done |  | 2026-07-26 | Count/Compare/TI/DC/IPTI 全落地；VS 向量化 defer |
| B.3 MMU/TLB    | ⚠ partial   |  | 2026-07-26 | Register+array+lookup+fault path 全套；micro-TLB / PageMask 变尺度 / Linux boot defer |
| B.4 用户态     | ✅ core done |  | 2026-08-24 | KSU/CU0/kseg 保护/CpU 与 RDHWR HWREna 用户权限、UserLocal/TLS runtime 已验证；完整 privileged ISA deferred |
| B.5 精确异常   | ⚠ partial   |  | 2026-07-26 | BD-in-pipeline + ErrorEPC/ERL 落地；EBase-vector defer |
| B.6 BPU        | ⚠ partial   | Codex | 2026-08-08 | BTB/BHT/RAS 与 opt-in IF redirect 已验证；CoreMark/Dhrystone 命中率、fetch queue、多在途恢复和 formal 仍 deferred |
| B.7 MDU 多周期 | ⚠ partial   | Codex | 2026-08-08 | CPU-visible MDU 已闭合；Booth/除法低延迟、flush 取消和 workload 性能仍 deferred |
| B.8 FPU CP1    | ⏸ deferred  |        |            | 决策：Phase B 不含 FPU |
| B.9 综合验证   | ⬜ pending   |        |            | 依赖 Phase F formal 与 CoreMark/Dhrystone/ISA compliance 基础设施 |

---

## Phase C — 缓存与总线 (Gate C)

### C.1 L1 升级
- [x] I-cache 8KB 4-way non-aliasing + tree-PLRU —— `rtl/cache/icache.v`（64 sets、index [10:5]、tag [31:11]、物理寻址、只读、阻塞单-outstanding）。unit `tb/unit/icache/tb_icache.v`，`dut-block-unit-gate` [7/7]。
- [x] D-cache 8KB 4-way WB/WA —— `rtl/cache/dcache.v`（4-way + tree-PLRU + VIPT non-aliasing + WB/WA）已交付；blocking 单 outstanding、unit/CPU/SoC gates 通过。非阻塞多-MSHR和 store buffer 明确不属于当前产品 baseline。
- [~] CACHE 指令子集 —— D-cache 六种 maintenance op、有限 TagLo/TagHi、SYNC ordered-no-op，以及 I-cache index TagLo ABI 已有 CPU/block/integration gates；parity/ECC、复杂 ordering 和完整 OS cache ABI 仍 deferred。
- [x] Uncached bypass 正确 —— kseg1 (0xA…) / MMIO (0x4…) 旁路保持；dcache/icache unit + `cache_sweep` 固件覆盖。
- [x] AXI 8-beat burst 正确 —— refill/writeback 8-beat INCR；unit + SoC 回归覆盖。

### C.2 L2 新增
- [ ] DUT wrapper/pass-through 与真实 caching enablement 分开签核：详见
  `docs/functional_completeness_plan.md` 和
  `docs/functional_evidence_registry.md`
- [~] 128 KB 8-way NINE + 8 MSHR + 4 WB buffer —— 几何/8-way/写回已在 `l2_cache_caching`
  签核（L2_WRITEBACK green）。**非阻塞 full-MSHR 实现已交付**：`rtl/cache/l2_cache_nb.v`
  （8 项 MSHR，hit-under-miss + miss-under-miss + secondary-miss 合并 + 跨-id 乱序响应，
  下游单-outstanding），经 `+define+SOC_L2_NONBLOCKING` 选中。单元证明见 `tb/unit/l2nb`
  （peak_mshr=8、hit_under_miss_beats=26、55 拍记分板校验 + 下游单-outstanding 断言），
  已并入 dut-block-unit-gate；SoC drop-in smoke green（`L2_NONBLOCKING=1 make soc-smoke`）。
  仍缺：独立 4-entry WB buffer（当前 eviction 由 miss 引擎串行发起）；SoC 级并发收益需
  CPU/L1 hit-under-miss（见 `docs/block_specs/dcache_spec.md` 依赖链）才能兑现——当前 L1 阻塞，SoC 层每次
  只发一个请求，为正确 drop-in、无 perf delta。
- [ ] Snoop 端口 tie-off 且无副作用
- [x] L1→L2→DDR 三级数据路径端到端通 —— `make l2-end-to-end-gate` 与
  `make l2-end-to-end-gate L2_WRITEBACK=1` 均通过；focused SoC gate 覆盖
  cold refill、L1 conflict eviction、L2 hit 和 WT/WB readback。L2 8-way
  capacity eviction 与 WB dirty victim 的完整 downstream AW/W/B 仍由
  `dut-block-unit-gate` 覆盖，当前 128KB behavioral DDR 地址窗口不作为
  SoC capacity-eviction 证据。
- [ ] CoreMark L2 hit rate ≥ 80% (L1 miss 的 80% 命中 L2)

### C.3 多 outstanding AXI Fabric
- [x] Crossbar M×N 全连接 —— `rtl/axi/axi_crossbar.v`（5 master × 3 slave + 内置 DECERR），任意 master 可达任意 slave，不同 slave 并发。
- [x] Per-master 至少 4 outstanding（crossbar boundary）—— per-slave `SOC_XBAR_N_OT=4` 接受并跟踪；端到端同-slave 深度仍受当前单-outstanding L2/APB/flash 限制为 1。`tb_xbar_multi_ot` 证明边界深度 4 + 跨-slave 同时在途。
- [x] 乱序响应 + ID tag 正确 route —— `tb_xbar_ooo` 证明不同 ID 反序返回时按 RID 正确回送；同 ID 采用最老 live entry，保持 AXI 顺序。
- [x] QoS 4-bit 仲裁生效 —— per-slave arbiter 取最大 AxQOS，平局 round-robin；静态 per-master QoS class（D$>I$>DMA>jtag>ext，`soc_config.vh`）。`tb_xbar_qos` 证明优先级与 RR。动态 per-transaction QoS 待 master 输出 AxQOS 后启用。
- [x] Round-robin 公平性长期无饥饿 —— 平局 RR 指针每次授权轮转；per-slave FIFO-full 背压不跨 slave 阻塞。`soc_bus_stress_test` 长压通过。
- [x] 内置 DECERR slave 未映射地址响应 —— 合成 DECERR（多-beat 读 arlen+1、单-beat 写），per-master 不互相阻塞；保持 legacy decoder 语义。
- [ ] AXI Compliance (VIP or 自建) 通过 —— 无商用 VIP；自建协议 checker（`axi_protocol_checker`）绑定 3 个 slave 口 + ext master，payload 稳定/W-after-AW/单-outstanding(每-slave) 均通过。完整 VIP compliance 待工具。
- [ ] Formal：arbitration liveness / deadlock freedom / ID 保序 proven —— 无 formal 工具（环境未装）；以定向单元测试 + `soc_bus_stress` 覆盖，未做形式化证明。

### Gate C Sign-off

⬜ pending

---

## Phase D — 外设商用化 (Gate D)

### D.1 UART 16550
- [ ] DUT 合入后的功能完备性复审：详见功能完整性计划和证据登记
- [ ] 波特率 115200 @ 48MHz APB clock 精度 ≤ 3%
- [ ] 帧格式全组合 (5-8 位 × 1/1.5/2 stop × 5 种 parity)
- [ ] FIFO 64 深度 + 阈值中断
- [ ] Loopback 模式回环
- [ ] Linux 8250 driver 挂载 + printk 输出

### D.2 QSPI Flash
- [~] vendor-neutral x1/quad LUT、lane 切换、AXI/XIP 单/多 beat、shared-pin arbiter 和 SoC
      quad opt-in 已有 block/SoC gates；continuous mode 仍 deferred
- [~] vendor-neutral erase/program/read-status behavioral API 已有 flash model gate；商用 flash
      command timing、4 CS 多片切换和 production error policy 仍 deferred
- [ ] Linux MTD driver 挂载

### D.3 DDR4
> 当前 DDR4 范围是 vendor-neutral RTL/仿真契约；`DDR4_ENTRY_READY` 尚未置位。
- [ ] Init 序列符合 JEDEC
- [ ] Timing (tRCD/tRP/tRAS/tFAW/tRRD/tWTR/tRTP) SVA 通过
- [ ] Auto-refresh tREFI 遵守
- [ ] U-Boot memtest 全 DDR 空间通
- [ ] STREAM 带宽 ≥ 60% 峰值
- [ ] Linux 引导 kernel 加载到 DDR

### D.4 VIC
- [x] DUT 合入后的功能完备性复审：`make interrupt-priority-gate` 与现有 VIC block/CPU gates
- [x] 32 源 × 4-bit 优先级 + 嵌套 + 软触发；最高优先级/最低 ID checker 已接入
- [ ] Formal：优先级编码器 max 正确性 proven（工具未安装）

### D.5 其他外设（SD/eMMC, GMAC, USB, I2C/SPI, WDT/PWM, DMA, GPIO, eFuse）
- [ ] `apb_axi_dma` DUT 合入后的功能完备性复审：详见功能完整性计划和证据登记
- 每外设完成时逐条添加子清单，本 v0 不展开

### Gate D Sign-off

⬜ pending

---

## Phase E — 时钟 / 复位 / CDC (Gate E)

### E.1 多时钟域
- [ ] 多时钟域接口与复位依赖声明

### E.2 复位架构
- [ ] AASD (async assert / sync deassert) 统一实现
- [ ] 每域独立复位同步器 (STAGES ≥ 3)
- [ ] POR / 软复位 / WDT / JTAG 聚合正确
- [ ] 复位顺序 FSM 正确 (CPU → DDR → APB → 外设)

### E.3 CDC 单元库
- [ ] sync_2ff / pulse_sync / handshake_sync / async_fifo / mux_sync 五类实现
- [ ] CDC 静态验证工具 0 违规
- [ ] 100% CDC 路径被工具识别为已同步
- [x] CDC waiver 清单建立（当前无批准 waiver，见 `docs/cdc_waivers.md`）

### E.4 RDC
- [ ] RDC 静态验证 0 违规

### Gate E Sign-off

⬜ pending

---

## Phase F — 验证扩展与前端签核 (Gate F — 前端最终签核)

### F.1 SVA 断言库
- [~] AXI / APB / reset / VIC bind checker：simulation slice 已由 `make sva-gate` 接通，VIC 32-source output contract 已增加真实 DUT 断言；cache/TLB/CDC checker 和完整 assertion coverage 仍 deferred
- [ ] 关键 property 100% assert 通过 + 100% cover 命中
- [ ] SVA 断言覆盖率纳入 gate 门槛

### F.2 Formal Verification
- [~] Fabric arbitration liveness + deadlock freedom proven —— `axi_crossbar`（`N_M=4, N_OT=2, DW=8` + 无符号 `OT_CNT_W` 计数器，47/48 `proven`、0 `falsified`）与 `axi_id_tracker`（4/4 `proven`、0 `falsified`）已通过 `make vc-formal-gate`；长周期 liveness 仍待后续扩展
- [~] Cache 控制 FSM proven or bounded ≥ 32 cycles —— `icache`（3/3 `proven`）、`dcache`（8/9 `proven`）、`l2_cache_nb`（4/6 `proven`，其余 bounded ≥ 41 cycles）均 `falsified=0`；全尺寸与剩余 3 条属性待后续扩展
- [x] TLB FSM proven —— `mips_tlb` 64-entry probe/lookup/multi-hit 一致性已通过 `make vc-formal-gate`（`falsified=0`）
- [x] 中断优先级 / VIC 编码器 proven —— `apb_vic` 32 源最高优先级、同优先级最小 ID tie-break 与 `RUNNING_PRIO` 抢占已通过 `make vc-formal-gate`（73 proven / 4 covered / 0 falsified）
- [x] 每个 formal proof 报告状态记录（proven / bounded / cex）—— 由 `make vc-formal-gate` 统一生成 `build/vc_formal/vc_formal_report.md`（覆盖 12 模块，记录 `proven / covered / undetermined / falsified` 状态）

### F.3 静态验证收敛
- [ ] Lint 0 violation (waiver 有据)
- [ ] CDC 0 violation
- [ ] RDC 0 violation

### F.4 ISA 参考模型联合仿真
- [ ] QEMU-MIPS harness 集成到回归
- [ ] > 1e9 retired instructions 累计无 mismatch
- [ ] 每次 major RTL 变更后重跑至少 1e8 instructions

### F.5 MIPS ISA Compliance Suite
- [ ] 100% test cases 通过（含 privileged）

### F.6 Linux Boot 回归
- [ ] U-Boot 从 QSPI Flash boot 到 shell 提示符
- [ ] Linux kernel 从 U-Boot 加载并 boot 到 busybox shell prompt
- [ ] 100 次连续 boot 无 hang / 无 kernel panic
- [ ] 纳入夜间回归

### F.7 性能基准
- [ ] CoreMark 达标（AP-lite 目标：≥ 1.6 CoreMark/MHz）
- [ ] Dhrystone 达标（≥ 1.5 DMIPS/MHz）
- [x] STREAM 带宽建档 —— `make perf-stream-memcpy-gate`（Copy `85.0` / Scale `70.4` / Add `89.6` / Triad `68.9 MB/s` @100MHz，含 I$/D$/BPU 计数器）
- [x] memcpy 带宽建档 —— `make perf-stream-memcpy-gate`（`memcpy_word` `86.2 MB/s` @100MHz，`0.862 B/cycle`）

### F.8 Fault Injection
- [ ] AXI SLVERR / DECERR 传播恢复
- [ ] WDT reset 场景
- [ ] ECC 错误注入（若 DDR ECC 启用）
- [x] 复位场景全组合 —— 冷复位（POR 硬件失效 FSM）、热复位脏行保持、在途 AXI 事务复位恢复、二次 POR 全失效、初始化扫描中途热复位恢复及无 `initial` 写后读均已通过 `make xprop-gate`（[tb_reset_combinations.sv](../tb/unit/reset/tb_reset_combinations.sv)，VCS `-xprop=tmerge +vcs+initreg+random` 多初始化模式）

### F.9 覆盖率最终
- [x] 商业前端代码覆盖率 Tier-A 审计闭合（77 纯 RTL 模块：Line 100.00% / FSM 100.00% / Branch 99.97% / Toggle 98.04% / Cond 97.25%，见 [commercial_coverage_report.md](commercial_coverage_report.md)）
- [x] 功能覆盖率 **41 / 41 = 100.00%**（15 既有契约 + 26 `soc_func_cov_pkg`）
- [ ] SVA 断言覆盖率 100% cover on critical properties（独立 SVA 门禁另行追踪）

### F.10 文档最终
- [ ] 所有 block spec v1+（每模块变更完成后更新）
- [ ] `docs/rtl_coding_style.md` v1+
- [ ] `docs/vplan.md` 反映实际覆盖
- [ ] 前端 release 记录版本 / SHA / 报告链接（release 文档尚未建立）
- [ ] RTL/仿真交付包（RTL 版本冻结 + 测试命令 + 报告链接 + 未决功能风险）

### Gate F Sign-off — RTL/仿真前端交付

⬜ pending

**签核人**：CPU-DV lead / Cache-DV lead / Bus-DV lead / Perf-DV lead / Infra lead / Integ lead / 架构师 / 项目 PM

---

## 附录 A：跨 Phase 通用要求

- 每次 RTL 变更 → 相应 SVA / UVM 更新 → 回归
- 每次 spec 变更 → 版本记录段更新
- Phase gate 失败允许回滚到上一 gate 状态并重跑
- 所有工具版本 (VCS / URG / formal / CDC) 在 sign-off 报告中登记

---

## 版本记录

- v0 (2026-07-26)：初版清单，覆盖 Phase A – F 全部 gate。Phase A 部分已 sign-off；Phase B-F 待启动。
