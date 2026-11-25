# 浮点协处理器 (FPU / CP1 & COP1X) 微架构规格 (v1.0)

> 状态：v1.0 草案（针对当前 `SOC_FPU_ENABLE=1` 可选开发切片整理）。
> 当前架构与功能状态以 `docs/functional_completeness_plan.md`、
> `docs/functional_evidence_registry.md` 与 `docs/isa_implementation_matrix.md`
> 为准；本文档补齐 `docs/vplan.md` 第 1.1 节长期缺失的 `docs/block_specs/fpu_spec.md`
> 模块级契约。

---

## 0. 目标与范围边界

### 0.1 设计目标

- 提供可选编译（`SOC_FPU_ENABLE=1`）的 MIPS32 Release 2 浮点协处理器（CP1 / `COP1` + `COP1X`），与 QEMU `24Kf` 参考模型对齐。
- 支持 **32-bit 单精度 (`fmt=S`)** 与 **64-bit 双精度 (`fmt=D`)** 算术、比较、分支、条件传送、32/64 位定点转换（`W` / `L`）及 `COP1X` 变址访存与融合乘加（FMA）。
- 完整支持 `CP0.Status.CU1` 协处理器使能检查、**`Status.FR=0`（传统偶/奇 32-bit 配对视图）与 `Status.FR=1`（32×64-bit 独立 FPR 视图）** 动态切换、上下文保存/恢复以及精确浮点异常（`FPE`, `ExcCode=15`）。

### 0.2 明确不在当前模块闭合范围内的项目（Non-Goals / Open Boundaries）

- **可综合性（Synthesis）**：`rtl/cpu/mips_fpu.v` 当前采用精确位宽整数尾数通路（`ADD/SUB.{S,D}`、`MADD/MSUB/NMADD/NMSUB.{S,D}`、`MUL/DIV/SQRT.D` 精确关系修正、`CVT/ROUND/TRUNC/CEIL/FLOOR.{W,L}`）与 SystemVerilog `real` / `shortreal` 混合行为建模，**仅用于架构/差分功能验证，尚未闭合 ASIC/FPGA 综合门级时序与面积签核**。
- **未实现指令族**：`Paired-Single (fmt=PS, rs=5'b10110)`、MIPS-3D ASE、`COP1X` 中的 `ALNV.PS` 不实现，译码触发保留指令异常（`RI`, `ExcCode=10`）。
- **IEEE 754-2008 模式位**：仅实现传统 Legacy-MIPS（Pre-2008）NaN 编码与安静化规则；`FCSR.ABS2008` / `FCSR.NAN2008` 不置位。
- **Linux ABI 边界**：当前 Linux 内核默认配置仍采用内核/用户态软浮点或受控 `CU1` 契约，完整 O32 FPXX / FP64 Linux 用户态长时负载签核需单独纳入系统级门禁。

---

## 1. 寄存器模型与控制状态契约

### 1.1 数据寄存器组（FPR `fpr[0:31]` 与 `fpr_hi[0:31]`）

FPU 物理状态由 `rtl/cpu/mips_cpu.v` 维护：

| 模式 | `CP0.Status.FR` (`Status[26]`) | 单精度 (`S` / `W`) 寻址 | 双精度 (`D` / `L`) 寻址 | 奇数双精度寄存器号处理 |
|---|---|---|---|---|
| **Legacy 32-bit 配对模式** | `FR = 0` | `fpr[0..31]`（含奇数号 `$f1..$f31`） | 偶数号 `2k`：低 32 位为 `fpr[2k]`，高 32 位为 `fpr[2k+1]` | `D`/`L` 算术、转换及 `LDC1/SDC1/LDXC1/SDXC1/LUXC1/SUXC1` 使用奇数 FPR 选择子时在 ID 译码报 `RI` (`ExcCode=10`) |
| **Full 64-bit 独立模式** | `FR = 1` | `fpr[0..31]` 低 32 位 | 任意 `0..31`：低 32 位为 `fpr[i]`，高 32 位为 `fpr_hi[i]` | 奇偶号 `$f0..$f31` 均合法 |

- **上下文切换接口**：`ctx_save_fpr[1023:0]` 导出 `fpr[0..31]`；当 `cpu_fpu_fr=1` 时，`ctx_save_fpr_hi[1023:0]` 导出 `fpr_hi[0..31]`（`FR=0` 时导出全 0）。`ctx_restore_req` 仅当 `ctx_restore_status[26]==1` 时恢复 `fpr_hi`，防止 `FR=0` 任务残留高字污染。

### 1.2 实现寄存器 `FIR` (`FCR0`)

- 固定只读常量：`FCR0_VALUE = 32'h0073_9300`（对齐 QEMU `24Kf` 能力位：`F64=1, L=1, W=1, D=1, S=1`，`ProcessorID = 8'h93, Revision = 8'h00`）。
- `CFC1 rt, $0` 返回 `32'h0073_9300`；`CTC1 rt, $0` 作为架构允许的空写忽略，不报 `RI`，不修改状态。

### 1.3 浮点控制状态寄存器 `FCSR` (`FCR31`) 与架构别名

- 可读写掩码：`FCSR_RW_MASK = 32'hff83_ffff`（位 `[22:18]` 恒为保留 0，`CFC1` 与上下文保存均强制掩码）。

| 位域 | 名称 | 读写属性 | 功能说明 |
|---|---|---|---|
| `[31:25]` | `FCC[7:1]` | RW | 条件码 7..1，由 `C.cond.{S,D}` 写入，由 `BC1*` / `MOVF*` / `MOVT*` 读取 |
| `[24]` | `FS` | RW | Flush Subnormals：置 1 时算术及 `CVT.S.D` 产生的非零次正规数结果刷新为带符号 `±0.0`，并清除当次 `U`/`I` 标志 |
| `[23]` | `FCC[0]` | RW | 条件码 0 |
| `[22:18]` | `0` | R0 | 保留位，恒读为 0 |
| `[17]` | `Cause.E` | RW | Unimplemented Operation；`CTC1` 置 1 时无条件触发精确 `FPE` |
| `[16:12]` | `Cause[V,Z,O,U,I]` | RW | 最近一次浮点算术指令产生的异常原因（`[16]=Invalid, [15]=DivZero, [14]=Overflow, [13]=Underflow, [12]=Inexact`） |
| `[11:7]` | `Enables[V,Z,O,U,I]` | RW | 精确 `FPE` 陷门使能位，对应 `[16:12]` |
| `[6:2]` | `Flags[V,Z,O,U,I]` | RW | 粘滞（Sticky）异常标志位；仅当指令未触发 `FPE` 陷门时随结果一同提交（或由异常路径按架构规则记录） |
| `[1:0]` | `RM` | RW | IEEE-754 舍入模式：`00`=最近偶数 (`RN`)，`01`=向零 (`RZ`)，`10`=向 `+Inf` (`RP`)，`11`=向 `-Inf` (`RM`) |

- **MIPS32 R2 控制寄存器别名**（`CFC1` / `CTC1` 仅允许 `fs ∈ {0, 25, 26, 28, 31}`，其余 `fs` 报 `RI`）：
  - **`FCCR` (`$25`)**：映射 `{24'd0, FCSR[31:25], FCSR[23]}`；写操作仅更新 `FCC[7:0]`。
  - **`FEXR` (`$26`)**：映射 `FCSR & 32'h0003_f07c`（仅暴露/更新 `Cause[17:12]` 与 `Flags[6:2]`）。
  - **`FENR` (`$28`)**：映射 `{20'd0, FCSR[11:7], 4'd0, FCSR[24], FCSR[1:0]}`（暴露/更新 `Enables`、`FS` 与 `RM`）。

---

## 2. 指令集覆盖契约 (`COP1` / `COP1X` / `SPECIAL`)

当 `SOC_FPU_ENABLE=0` 时，除 `PREFX`（作为整数缓存预取空操作保留合法）外，所有 `COP1`、`COP1X`、`LWC1/SWC1/LDC1/SDC1` 及 `SPECIAL` `MOVF/MOVT` 均译码为 `RI` (`ExcCode=10`)。

当 `SOC_FPU_ENABLE=1` 时：

1. **GPR ↔ CP1 传送 (`COP1`)**
   - `MFC1 rt, fs` / `MTC1 rt, fs`：低 32 位传送。
   - `MFHC1 rt, fs` / `MTHC1 rt, fs`：高 32 位传送（`FR=1` 访问 `fpr_hi[fs]`；`FR=0` 访问 `fpr[fs+1]`）。
   - `CFC1 rt, fs` / `CTC1 rt, fs`：控制寄存器及别名读写；指令低 11 位 `inst[10:0] != 0` 时报 `RI`。
2. **标量与变址浮点访存 (`LWC1/SWC1/LDC1/SDC1` & `COP1X`)**
   - 基址偏移型：`LWC1`, `SWC1`（4B 对齐，否则 `AdEL`/`AdES`）；`LDC1`, `SDC1`（8B 对齐 `EA[2:0]==0`，否则 `AdEL`/`AdES`）。
   - `COP1X` 变址对齐型：`LWXC1` (`0x00`), `SWXC1` (`0x08`)（4B 对齐）；`LDXC1` (`0x01`), `SDXC1` (`0x09`)（8B 对齐）。
   - `COP1X` 变址非对齐双字型：`LUXC1` (`0x05`), `SUXC1` (`0x0d`)：架构上忽略 `EffectiveAddress[2:0]`（按 `{EA[31:3], 3'b000}` 对齐后拆分为两个 32-bit 字拍），不产生对齐异常。
   - `PREFX` (`0x0f`)：`sa != 0` 报 `RI`；合法编码作为有序空操作退休。
   - **`Status.RE` 逆序端模式**：双字访存在虚拟地址完成 MMU 转换后再通过翻转物理地址 `PA[2]` 交换高低拍物理字序，保证 `BadVAddr` 与页归属始终绑定原始虚拟拍地址。
3. **单/双精度基础算术 (`fmt = S, D`)**
   - `ADD`, `SUB`, `MUL`, `DIV`, `SQRT`, `ABS`, `MOV`, `NEG`, `RECIP` (`0x15`), `RSQRT` (`0x16`)。
   - `ABS`, `MOV`, `NEG` 为逐位符号操作：不规格化次正规数、不安静化 NaN、不触发 `FS` 刷新、不修改 `FCSR.Cause/Flags`。
4. **乘加 (`COP1X`)**
   - `MADD.S` (`0x20`), `MADD.D` (`0x21`), `MSUB.S` (`0x28`), `MSUB.D` (`0x29`), `NMADD.S` (`0x30`), `NMADD.D` (`0x31`), `NMSUB.S` (`0x38`), `NMSUB.D` (`0x39`)。
   - 对齐 MIPS32 R2 `24Kf`（`FIR.HAS2008=0` / `FIR.MAC2008=0`）非融合乘加契约：单精度与双精度先对中间乘积按当前舍入规则（含向零/各向无穷保护及 `-0.0` 符号规则）做精确中间舍入，再与 `fr` 执行加减与最终舍入；`NMADD = -((fs * ft) + fr)`，`NMSUB = -((fs * ft) - fr)`。
5. **格式转换与定点取整 (`S / D / W / L`)**
   - 浮点互转：`CVT.D.S`, `CVT.S.D`。
   - 整数 → 浮点：`CVT.S.W`, `CVT.D.W`, `CVT.S.L`, `CVT.D.L`。
   - 浮点 → 32 位有符号字：`CVT.W.{S,D}`（遵循 `FCSR.RM`）、`ROUND.W.{S,D}`、`TRUNC.W.{S,D}`、`CEIL.W.{S,D}`、`FLOOR.W.{S,D}`；NaN、`±Inf` 或舍入后越界返回 `32'h8000_0000` 并置 `Invalid`。
   - 浮点 → 64 位有符号长整：`CVT.L.{S,D}`、`ROUND.L.{S,D}`、`TRUNC.L.{S,D}`、`CEIL.L.{S,D}`、`FLOOR.L.{S,D}`；NaN、`±Inf` 或舍入后越界返回 `64'h8000_0000_0000_0000` 并置 `Invalid`。
   - **已知行为模型细微差异说明**：`mips_fpu.v` 中 `round_real_nearest_away` 将 `ROUND.W/L` 的 `0.5` 半程结向远离零方向舍入；后续硬件可综合化改写时需与 IEEE-754 最近偶数（ties-to-even）及目标合规套件逐例核对。
6. **比较、分支与条件传送**
   - `C.cond.{S,D}`（`funct = 0x30..0x3f`，`cc = inst[10:8]`，`inst[7:6] != 0` 或 `fmt ∈ {W,L}` 报 `RI`）：覆盖全部 16 种有序/无序谓词（`F, UN, EQ, UEQ, OLT, ULT, OLE, ULE, SF, NGLE, SEQ, NGL, LT, NGE, LE, NGT`）。
   - 分支：`BC1F`, `BC1T`, `BC1FL`, `BC1TL`（`cc = rt[4:2]`；`BC1FL/BC1TL` 条件不成立时取消延迟槽指令）。
   - 条件传送：浮点侧 `MOVF.{S,D}`, `MOVT.{S,D}`, `MOVZ.{S,D}`, `MOVN.{S,D}`（条件不成立时抑制 FPR 写且不更新 `FCSR`）；整数侧 `SPECIAL` `MOVF rd, rs, cc` / `MOVT rd, rs, cc`。

---

## 3. IEEE-754 / Legacy-MIPS 数值与异常边界

1. **Legacy-MIPS NaN 极性与默认 NaN**
   - 采用 Pre-2008 MIPS 约定：尾数最高位为 `1` 表示 **Signaling NaN (SNaN)**，最高位为 `0`（且低位非全 0）表示 **Quiet NaN (QNaN)**。
   - 算术运算遇任一 SNaN 或非法运算（`0*Inf`, `Inf-Inf`, `0/0`, `Inf/Inf`, `sqrt(x<0)`）置 `Invalid (V=1)`，并输出规范默认 QNaN：单精度 `32'h7fbf_ffff`，双精度 `64'h7ff7_ffff_ffff_ffff`（不泄露宿主机仿真器 NaN payload）。
   - 算术运算仅含 QNaN 且无 SNaN 时不置 `V`，按源操作数顺序（`a` → `b` → `c`）透传首个 QNaN 位模式；信号比较（`compare_condition[3]==1`）遇任意 QNaN/SNaN 均置 `V=1`。
2. **下溢（Underflow）与 `FS` 模式**
   - 当 `FCSR.Enables.U == 0` 时，仅当结果落入次正规数区间且同时丢失精度（`Inexact == 1`）才置架构 `Underflow` 标志；当 `FCSR.Enables.U == 1` 时，单独的 tininess 即可触发 `Underflow` 陷门。
   - 当 `FCSR.FS == 1` 且无 `V`/`Z` 异常时，算术及 `CVT.S.D` 的次正规数输出刷新为带符号零并清零当次 `U`/`I`。
3. **精确异常优先级与提交抑制**
   - ID 级异常优先级：`IF 取指异常 > CpU (ExcCode=11, Cause.CE=1) > FPE (ExcCode=15) > BREAK > TRAP > SYSCALL > RI (ExcCode=10)`。
   - 当 `(fpu_arch_flags & FCSR.Enables) != 0` 时触发 `FPE`：**禁止写入目标 FPR**，但更新 `FCSR.Cause[16:12] <= fpu_arch_flags` 及粘滞标志 `FCSR.Flags[6:2]` 供异常处理程序通过 `CFC1` 诊断；`CTC1` 若写入使 `(Cause & Enables) != 0` 或 `Cause.E == 1`，先提交掩码后的 `FCSR` 值再触发精确 `FPE`。
   - 当指令携带任何上游 IF/ID 异常（含 `Status.CU1 == 0` 触发的 `CpU`）时，**必须抑制后续流水级的 `mem_read`、`mem_write`、`cache_op_valid`、ID 级 `FPR/FCSR` 提交与 `MFC1/CFC1` GPR 写回**，确保不产生推测性内存写或寄存器污染，且所有 CP1 编码（`COP1`、`COP1X`、`LWC1/LDC1/SWC1/SDC1`、`SPECIAL MOVF/MOVT`）在 `CU1=0` 时统一报告 `Cause.CE = 2'b01`。

---

## 4. 微架构与流水线集成

### 4.1 ID 级执行与单写口仲裁

- 算术、转换、`MTC1/MTHC1/CTC1` 在 ID 级组合求值，并在满足 `!global_stall && !stall_req_id && !older_except_pending && !id_except_req_in && !id_fpu_unusable && !id_illegal_inst && !id_fpu_exception` 的时钟沿提交至 `fpr` / `fpr_hi` / `fcsr`。
- `MFC1/MFHC1/CFC1` 复用整数寄存器堆写口：当同拍 WB 级存在有效整数写回（`wb_reg_write`）时，`fpu_rf_conflict` 拉高 `stall_req_id` 等待一拍；写回完成后的下一拍通过 `fpu_gpr_bypass_*` 与 `fpu_gpr_pending_reg` 对紧邻分支/ALU 消费者提供旁路与相关性保护。

### 4.2 跨级相关性（Hazard）联锁

- **`fpu_lwc1_hazard`**：当 EX 或 MEM 级存在在途 `LWC1/LDC1/LWXC1/LDXC1/LUXC1` 且目标 FPR（含双字加载的 `reg+1` 伴随槽）命中 ID 级 CP1 指令源/目的字段时，冻结 ID/IF 直至加载完成写回。
- **`fpu_cp0_status_hazard`**：当 EX/MEM/WB 级存在在途 `MTC0 Status` (`$12, sel 0`) 时，冻结 ID 级所有 CP1 算术与访存指令，防止使用更新前的 `CU1` 或 `FR` 视图。

### 4.3 双拍 64-bit 访存状态机 (`EX/MEM`)

- `LDC1/SDC1/LDXC1/SDXC1/LUXC1/SUXC1` 在 `EX/MEM` 中通过 `mem_double_phase` (`0` → `1`) 顺序发起两次 32-bit 对齐访存，并通过 `double_response_stall` 冻结前端流水级：
  - **加载原子性**：第 0 拍返回数据仅暂存于 `fpu_double_low`；仅当第 1 拍无异常响应时（`fpu_mem_ldc1_commit`），高低两字在同一时钟沿原子写入 `fpr` / `fpr_hi`。
  - **双拍异常精确性**：在 `g_legacy_rob` 与 `g_fifo_rob` 两种退休缓冲模式下，`blocking_response_commit` 在 `mem_double_mem` 期间保持为 `0`，禁止第 0 拍提前触发 `wb_valid`；第 0 拍或第 1 拍若发生 MMU 转换异常（`TLBL/TLBS/Mod/AdEL/AdES`）或总线/缓存错误（`DBE`/`CacheErr`），立即阻断后续拍访存并将锁存的异常码与精确拍虚拟地址（`BadVAddr`）送达 WB 提交给 CP0。

---

## 5. 模块接口 (`rtl/cpu/mips_fpu.v`)

```verilog
module mips_fpu (
    input  wire [5:0]  op,                // 内部操作码 0..40 (ADD..FLOOR.L.D)
    input  wire [31:0] a,                 // 单精度/字源操作数 fs
    input  wire [31:0] b,                 // 单精度源操作数 ft
    output reg  [31:0] result,            // 单精度结果
    output reg         compare_true,      // C.cond 比较结果
    input  wire [3:0]  compare_condition, // C.cond 谓词编码 0x0..0xf
    input  wire        fmt_double,        // 1: 双精度源格式; 0: 单精度/定点源格式
    input  wire [1:0]  rounding_mode,     // FCSR.RM (00 RN, 01 RZ, 10 RP, 11 RM)
    input  wire        flush_subnormals,  // FCSR.FS (bit 24)
    input  wire [63:0] a_double,          // 64-bit 源操作数 fs (FR=0/1 组装后)
    input  wire [63:0] b_double,          // 64-bit 源操作数 ft
    input  wire [31:0] c,                 // COP1X FMA 第三操作数 fr (S)
    input  wire [63:0] c_double,          // COP1X FMA 第三操作数 fr (D)
    output reg  [63:0] result_double,     // 双精度 / 64-bit 定点 (L) 结果
    output reg  [31:0] result_word,       // 32-bit 定点 (W) 转换结果
    output reg  [4:0]  exception_flags    // {Invalid, DivZero, Overflow, Underflow, Inexact}
);
```

---

## 6. 验证要求与闭合追踪

| 验证层级 | 目标入口 / 证据 | 覆盖重点 | 当前状态 |
|---|---|---|---|
| **单元级译码与算术边界** | `tb/unit/cpu_test/tb_mips_control_fpu_cond.sv` 等块级 TB | `FCSR` 别名、`FR=0/1` 奇偶选择子 `RI`、舍入模式、NaN/次正规数、`C.cond`/`BC1*`/`MOVF/T` | 已建立定向单测 |
| **COP1X 双拍故障与逆序端边界** | `make cpu-cop1x-fault-boundary-gate` / `make cpu-badvaddr-owner-context-gate` | 第 0/1 拍 MMU 故障、`DBE`/`CacheErr` 传递、FPR 原子不半写、`Status.RE` 物理拍交换、`CU1=0` 访存抑制与 `Cause.CE=1` | 已在当前树验证通过 |
| **固件与 QEMU 系统级差分** | `tb/soc_test/fw/tests/fpu_single/main.s` + `make qemu-system-fpu-{single,double,rounding,branch,cop1x-*,fpe-*}-differential-gate` | 单/双精度、`FR=0/1`、`COP1X` (`lwxc1/ldxc1/luxc1/swxc1/sdxc1/suxc1/madd.*`)、`FPE` 精确异常与 `-0.0` 边界 | 已在当前树验证通过（`sdxc1` `FR=0` 及精确 `-0.0` `add.d/sub.d` 均已闭合） |
| **受约束随机 ISA 差分** | `make SEEDS='1..15' INSN_COUNT=250 qemu-system-random-isa-fpu-differential-gate` | 多 seed 覆盖奇偶 FPR、`FR=0/1` 切换、`COP1X` FMA/非对齐双字、条件分支与转换组合 | `SEEDS=1..15`（`12,935` 条 retire）全部通过 |
| **综合与 IEEE 合规套件** | 待接入可综合 FPU RTL + TestFloat / MIPS Compliance | 消除 `real`/`shortreal` 系统函数、多周期流水化 hazard、全量 IEEE-754 corner signoff | **OPEN（后续硬件实现阶段）** |

---

## 版本记录

- v1.0 (2026-11-21)：首版模块规格草案，完整梳理 `mips_fpu.v` 与 `mips_cpu.v` 的 `COP1/COP1X`、`FR=0/1`、`FCSR` 别名、Legacy-MIPS NaN/`FS`/下溢规则、双拍访存异常边界及待闭合综合/合规缺口。
