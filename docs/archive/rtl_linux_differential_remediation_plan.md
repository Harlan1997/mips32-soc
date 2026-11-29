# RTL Linux Differential Remediation Plan

Plan date: 2026-09-20

Status:
- Clean-commit `HEAD` (`39e60a8`) blocking full Linux terminal differential (2026-11-26): `PASS` (`65,203,337` compared records, `41` classified RTL alignment records `first_pc_prefix:23,rtl_sync_exception_redirect:18`, `0` mismatches, `0` resyncs/drops, `LINUX_DIFFERENTIAL_MANIFEST_PASS` `sha256=85621ee498d6f89917844f70c6456ee56b93d2644b09346fbb7e31bfa9370441`, `QEMU_TERMINAL_DRAIN_RECORDS=43`)
- Clean-commit `HEAD` (`39e60a8`) nonblocking full Linux terminal differential (2026-11-26): `PASS` (`66,781,996` compared records, `42` classified RTL alignment records `first_pc_prefix:23,rtl_sync_exception_redirect:19`, `0` mismatches, `0` resyncs/drops, `LINUX_DIFFERENTIAL_MANIFEST_PASS` `sha256=18be10a0fa0eaa41d63e0c5015163a7b12764711dd6f30e10ea98baa18d93386`, `QEMU_TERMINAL_DRAIN_RECORDS=43`, all 7 `AGENTS.md` defines)
- Pre-closure RTL hardening, real unexcluded coverage audit, and P0/P1 gate hardening (2026-11-22): `PASS`
  - **25-seed constrained-random ISA v2 (`INSN_COUNT=250`)**: `25/25 PASS` (`18,836` strictly compared retire records across blocking + nonblocking × integer + FPU, zero AXI/UVM errors; `fpu_single` `sdxc1` `mem_wdata_hi` resolved and legacy `is_cop1_branch` workaround removed)
  - **16/16 FPU firmware tests in nonblocking mode** + **11/11 FPU QEMU differential gates** + **`qemu-system-selected-differential-gate` (31/31)** + **`l1-nonblocking-cpu-complete-gate`** + **`coherency-stress-gate`** + **`mmu-os-pressure-complete-gate`** + **`retire-trace-fifo-gate`**: `PASS`
  - **Real unexcluded VCS coverage audit** (82 merged blocking + nonblocking tests with `mips_core` included, zero exclusions): `mips_ex_stage`/`mips_id_stage`/`mips_wb_stage`/`mips_rob`/`l1_cache_nb_axi_bridge` 100.0% Line, `axi_crossbar` 97.3%, `mips_alu` 95.8%, `mips_rob_fifo` 93.7%, `l1_cache_nb_cpu_axi` 91.2%, `l2_cache_wt` 89.4%, `l1_cache_nb` 88.4%, `mips_cpu` 86.7%, `mips_control` 86.5%, `mips_if_stage` 85.7%, `mips_mdu` 83.3%, `dcache` 82.0%, `mips_fpu` 77.5%, `icache` 76.6%
  - **`start_kernel` 3-way focus differential (2026-11-22, frozen RTL)**: `PASS` (`17` records, exact match across QEMU / blocking / nonblocking)
- Pre-merge RTL/FPU/ISG/signoff-isolation pass & clean-tree preparation (2026-11-26): `PASS`
  - **Constrained-random ISA v2 (`SEEDS=1..15`, `INSN_COUNT=250`)**: `15/15 PASS` across blocking (`8,693` records), FPU (`12,935` records, incl. Seed 11 `sdc1` converter fix & Seed 14 `round_double_add_exact` `-0.0` fix), and nonblocking (`8,693` records)
  - **`qemu-system-selected-differential-gate` (31/31)** + **`qemu-system-fpu-cop1x-{unaligned,reverse-endian}-differential-gate`** + **`l1-l2-nonblocking-complete-gate`** + **`coherency-stress-gate`** + **`retire-trace-fifo-gate`** + **`dut-block-unit-gate`** + **`rtl-frontend-compile` (`8/8`)** + **`rtl-lint-hygiene-gate`** + all modified `tb/unit/` & 12 `*_cov.sv` benches: `PASS`
  - **2026-11-21 closure-criteria audit P0/P1 gaps**: `CLOSED_IN_WORKTREE` (unit-tested via `test_validate_linux_differential.py`, `test_qemu_system_state_to_jsonl.py`, `test_trace_compare_stream.py`, `test_merge_irq_replay_schedule.py`); P2 comparator field-expansion items (`BadVAddr` sync-redirect check, `mem_be` byte-lane compare, streaming Linux+FPU) remain documented scope boundaries
- Deterministic terminal shutdown alignment (`39e60a8`, 2026-11-26): `scripts/qemu/mips32_soc_ref.c` sets `qatomic_set(&CPU(s->cpu)->stop, true)` at `soc_ref_terminal_shutdown_tick` so both blocking and nonblocking full Linux closures stop deterministically with `QEMU_TERMINAL_DRAIN_RECORDS=43` (`qemu-system-selected-differential-gate` 31/31 also re-verified after the edit).
- Historical reference closures: blocking (`4074659`, 2026-10-25, `70,056,146` records), nonblocking (`ff76b15`, 2026-11-17, `66,914,265` records), and `4cade80` (2026-11-21/22, `66,895,442` NB / `65,203,337` BLK)

### 2026-11-21 Full differential closure criteria audit

A line-by-line review of the documented closure rules (`AGENTS.md`, this plan,
`docs/signoff_criteria.md`, `docs/vplan.md`) against the active gate scripts and
validators (`Makefile`, `tb/isa_ref/run_qemu_linux_full_closure_gate.sh`,
`tb/linux_boot/run_rtl_linux_progress_gate.sh`, `tb/isa_ref/trace_compare.py`,
`tb/isa_ref/qemu_system_state_to_jsonl_stream.py`,
`scripts/validate_linux_differential.py`,
`scripts/validate_qemu_linux_terminal.py`, and `scripts/qemu/mips32_soc_ref.c`)
established that full differential closure is a **bounded full-stream retire
differential** on the declared seeded generic Linux workload (`~66.9M-70.1M`
instructions, not the strategic `docs/vplan.md` `>10^9` cosim target or
unrestricted Linux), and identified the following gaps that must be closed:

1. **P0 — `Makefile` entrypoint aliasing and missing arguments**:
   - `make qemu-system-linux-full-closure-gate` (and `FULL_QEMU_CLOSURE=1` in
     `tb/isa_ref/run_qemu_linux_differential_gate.sh`) invokes
     `tb/isa_ref/run_qemu_linux_terminal_closure_gate.sh` (`QEMU_SUMMARY_ONLY=1`,
     `SKIP_COMPARE=1`), which is a **QEMU-only** run with no RTL execution or
     retire comparison.
   - `make qemu-system-linux-full-differential-gate` invokes the real live-FIFO
     gate (`tb/isa_ref/run_qemu_linux_full_closure_gate.sh`), but omits required
     `RTL_SIM_SEED` (causing immediate exit `2` unless set externally) and
     `LINUX_VCS_EXTRA_ARGS`.
   - `make qemu-system-linux-bounded-retire-differential-gate` referenced in
     this plan is absent from `Makefile`.
2. **P0 — Missing 12-marker order & fatal-log checks, plus validator order conflict**:
   - `run_qemu_linux_full_closure_gate.sh` verifies only `MIPS32_SOC_LINUX_TERMINAL`
     count (`== 1`) and `BOOT_SUCCESS` (`>= 1`); it does not run the 12-marker
     workload check or the `Kernel panic|Oops:|BUG:|MIPS32_SOC_LINUX_*_FAILURE`
     scan on `rtl/sim/uart.transcript` and `qemu/qemu_stdout.log`.
   - `scripts/validate_qemu_linux_terminal.py` (`YIELD_SUCCESS` before
     `EXEC_SUCCESS`) and `tb/linux_boot/run_rtl_linux_generic_userspace_gate.sh`
     (`EXEC_SUCCESS` before `YIELD_SUCCESS`) enforce opposite strict orderings
     across the concurrent `fork`/`execve`/`sched_yield` window in
     `tb/linux_boot/init.S`.
3. **P0 — RTL nonzero-exit / timeout masking**:
   - `tb/linux_boot/run_rtl_linux_progress_gate.sh` converts any nonzero
     simulator status (`status -ne 0`, including host timeout `124` or simulator
     fatal exit) into `status=0` (`marker_recovered=1`) when
     `LINUX_REQUIRE_USERSPACE=1` and the terminal marker was already emitted,
     violating `AGENTS.md` ("no watchdog or EOF condition"). The full closure
     gate never asserts `marker_recovered=0` or `LINUX_TERMINAL_STOP_COMPLETE`.
4. **P1 — Producer-vs-consumer accounting & silent stream/schedule resyncs**:
   - `run_qemu_linux_full_closure_gate.sh` sets `rtl_records` from comparator
     `rtl_consumed` and logs `rtl_produced` (`RETIRE_TRACE_CAPTURE_FINAL`)
     without asserting `rtl_produced == rtl_consumed`.
   - `tb/isa_ref/qemu_system_state_to_jsonl_stream.py` (`StateWindow.align_current`
     and `EventWindow.__next__`) can silently drop up to 8 mismatched state or
     event records per step without recording resync counts in
     `qemu_stream_status.json`, and the gate does not audit
     `qemu_stream_status.json` or cross-check `qemu_capture_status.txt`
     (`record + QEMU_TERMINAL_DRAIN_RECORDS`).
   - `scripts/qemu/mips32_soc_ref.c` fast-forwards `cpu_cycle_retire_seq` on
     `sample.retire_seq > cpu_cycle_retire_seq + 1` for arbitrary lag
     (`SOC_REF_CP0_COUNT_SCHEDULE_SEQ_RESYNC`), which the gate never bounds.
5. **P1 — Unaudited schedule reuse & two-pass RTL overwrite**:
   - `REUSE_LINUX_IMAGE` defaults to `1`, and `REUSE_*_SCHEDULE` overrides check
     only non-emptiness and `start_pc`, without verifying manifest commit,
     `RTL_SIM_SEED`, defines, or image hashes (recording reuse provenance only
     for `irq_schedule_source`).
   - Fresh schedule capture (Pass 1) and live-FIFO comparison (Pass 2) share
     `RUN_DIR="${RUN_DIR}/rtl"`, overwriting Pass 1 logs without verifying Pass 1
     vs. Pass 2 schedule identity.
6. **P1 — Manifest schema gaps & guest configuration drift**:
   - `scripts/validate_linux_differential.py` validates only legacy
     bounded-prefix keys, ignores full-closure record/schedule/define fields,
     forces `RTL_WATCHDOG_CYCLES` into `retire_bound`, and does not verify the 7
     required nonblocking defines in `AGENTS.md`.
   - Guest RAM and bootargs differ across closure gates (`64M` + DTB bootargs in
     terminal closure, `128M` + custom `-append` in full closure, `32M` +
     duplicated `0x04000000`/`0x40000000` `earlycon` in focus differential).
7. **P2 — Comparator alignment bounds & architectural field exclusions**:
   - `validate_alignment_summary()` imposes no upper bound on allowed alignment
     reasons (for example, `rtl:first_pc_prefix` is not pinned to the 23
     Boot-ROM instructions).
   - `validate_rtl_sync_exception_state()` checks `ExcCode`, `BD`, and `EPC`
     but not `BadVAddr` on synchronous address/TLB faults; async interrupt
     boundaries strip `next_pc`/`except`/`except_code`/`bd` without a direct
     `EPC`/`BD` check in `trace_compare.py`.
   - Store byte enables (`mem_be`) are excluded on `SB`/`SH`/`SWL`/`SWR`, so
     byte-lane corruption is caught only if later read back.
   - Streaming full closure disables FPU (`+RETIRE_TRACE_COMPACT_FPR=1`, `-cpu 24Kc`)
     and `stream_compare()` lacks `fpu_state_matches_window()`, leaving Linux+FPU
     full-stream differential open alongside `sdxc1` `mem_wdata_hi`.

### 2026-11-20 UART/VIC transaction differential recheck

The fresh deterministic firmware run compares all three UART APB accesses
(including the LSR read) and all six VIC state transitions between current RTL
and the rebuilt `mips32-soc-ref` model. The strict normalized comparators pass
under `/data/disk/tmp/mips32-soc/uart-vic-transaction-current-20261120-r2/`.
The first RTL VIC record shares its console line with a UART byte, so the trace
extractor and parser now retain a prefixed VIC record. The comparator no longer
discards an unmatched initial VIC state, and the gate requires the exact
deterministic counts. This closes only the selected UART APB and two-source
software-VIC transaction workload; it does not establish all UART modes,
physical interrupt timing, or unrestricted peripheral equivalence.

### 2026-11-17 Delay-slot WB-to-EX/WB-to-ID current-source recheck

The fresh `cpu-irq-delay-slot-gate` run uses the repository's explicit bubble
stimulus and observes both recovery terms from current source. Mode 1 places
the branch in WB and its delay slot in EX, reporting
`CPU_CP0_SUMMARY intr=2 ... eret=2 wb_ex=1 wb_id=0 unowned_bd=0`; mode 2 places
the delay slot in ID and reports
`CPU_CP0_SUMMARY intr=2 ... eret=2 wb_ex=0 wb_id=1 unowned_bd=0`. Both runs
reach `REGRESSION_TEST_SUCCESS` and retain the pre-slot register value across
ERET. This closes the two required positive placement terms for the bounded
firmware contract. Taken/not-taken branch-class expansion, negative adjacency,
stale-stage replay, and older-synchronous-exception priority remain open.

### 2026-11-16 BadVAddr owner context identity recheck

The D-side fault token now includes store/load direction and the CP0 ASID at
capture. The WB commit match requires those fields alongside PC, instruction,
virtual address, and exception code. A scheduler context restore clears the
token before matching, so a fault cannot cross an address-space switch. The
fresh owner gate passes with `captures=15 commits=14 squashes=1`, and the
CPU/CP0 firmware gate passes. This advances Phase 1 owner identity for the
bounded refill workload; reset, interrupt-coincident, ERET, and broad replay
pressure are still outside the closure claim.

### 2026-11-16 BadVAddr owner clear-boundary gate

The direct CPU owner-context gate captures a live D-side translation-fault
token and proves that context restore, ERET, interrupt flush, and reset clear
the token before a later WB bundle can consume it. Fresh evidence reports
`BADVADDR_OWNER_CONTEXT_PASS restore=1 eret=1 irq=1 reset=1`. This closes the
four invalidation boundaries in the unit contract; arbitrary replay pressure
and Linux VM ownership remain open.

### 2026-11-16 Retire FIFO producer root cause and current-source recheck

The earlier discontinuity in
`/data/disk/tmp/mips32-soc/full-qemu-nb-closure-current-20261110`
(`expected 46248219, got 46248236`) was owned by the VCS retire producer. The
capture module used a many-argument `$fdisplay` directly on a backpressured
FIFO, allowing a JSON record to be split across writes. Commit `5ad2826`
formats each record first and emits it with one `$fwrite`; configured flushes
remain explicit.

The focused VCS/FIFO regression passes 50,000 contiguous records under
deliberate consumer backpressure, including strict negative gap checks. A
fresh exact-manifest current-source run at
`/data/disk/tmp/mips32-soc/full-qemu-nb-current-src-20261115-r11` then passes
`TRACE_COMPARE_PASS records=66911669`: RTL produced and consumed 66,911,710
records, QEMU produced and consumed 66,911,669, and the 41 RTL-only records
are limited to the documented boot-prefix and synchronous-exception redirect
records. All IRQ, timer-pending, Count, Random, and UART APB schedules were
consumed, the terminal marker was flushed once, and QEMU exited cleanly.

This closes the current-source declared Linux terminal differential and its
retire transport blocker. It remains a bounded workload result; unrestricted
Linux semantics, complete ISA/privileged/FPU/MMU/OS semantics, and product
signoff remain separate open contracts.

### 2026-11-11 Nonblocking Linux terminal differential closure

The current-source nonblocking configuration completed the declared generic
Linux workload through the terminal userspace marker and compared the complete
retire stream with the replayed QEMU reference. The strict streaming comparator
passed `66,876,536` aligned records; RTL produced `66,876,577` records with 41
documented producer-specific prefix/synchronous-exception records. All 1,429
interrupt schedule entries, 1,397 timer boundaries, 129 CP0 Random events,
8,359,571 cycle samples, and 16,700 UART APB transfers were consumed. QEMU
flushed the terminal marker and exited with child status 0. The run is retained
under `/data/disk/tmp/mips32-soc/full-qemu-nb-current-src-20261111-r3/`.

This is a bounded pass for the declared generic Linux image and nonblocking
configuration. It does not establish unrestricted Linux runtime, full ISA
compliance, complete privileged/MMU/FPU/OS semantics, or product signoff.

### 2026-11-10 CP0 timer replay boundary diagnosis

The current timer mismatch is owned by CP0 timer replay. The narrow RTL
capture records `MFC0 Cause` at `PC=0x88016468`, retire sequence
`66,758,870`, returning `0x00800020`. The CP0 edge capture records the next
`Cause.TI` rising edge at cycle `291,208,895`; after accounting for the timer
schedule's 23-retirement epoch offset, it is the same completed-retirement
boundary. QEMU's translated retire helper checks replay before executing the
instruction at that sequence, so replaying the captured TI sequence directly
asserts TI too early for the Cause read.

The full-closure schedule builder now releases TI at the captured sequence
plus one, while preserving the captured IRQ-acceptance sequence and placing TI
before IRQ acceptance when both share a boundary. A focused schedule test
passes. The corrected QEMU replay was run against the exact Cause read at
`PC=0x88016468`, instruction `0x40036800`: QEMU returned `0x00800020`, matching
the RTL value. The focused run then exited nonzero when its bounded CP0 Count
schedule was exhausted at `PC=0x8801033c`, before the Linux terminal marker.
This closes the local Cause-read diagnosis only; the full differential remains
`OPEN`, and the result is not closure evidence. The run and inputs are recorded
under `/data/disk/tmp/mips32-soc/timer-cause-focused-replay-20261110-r2/`.

The replay runner also had an option-precedence defect: the full-closure gate
put the merged timer/IRQ schedule in `QEMU_MACHINE_PROPERTIES` and separately
passed the raw IRQ schedule through `IRQ_SCHEDULE`. The QEMU 9.2 machine-option
parser keeps the last duplicate key, so the wrapper appended a second
`irq-schedule` property and replaced the merged schedule with the IRQ-only
schedule. The full-closure invocation now supplies the combined schedule once,
and the generic capture wrapper rejects both sources being set together while
retaining `one-insn-per-tb=on` for schedule-driven replay. Shell syntax checks,
the duplicate-source rejection check, both schedule merge tests, and a fresh
QEMU smoke capture with one schedule property and single-instruction TCG pass.
The focused replay confirms the exact `MFC0 Cause` value, but it is not a full
replay: QEMU later exhausts the bounded CP0 Count schedule before reaching the
Linux terminal marker. No full differential closure is claimed.

## 1. Objective and current non-claims

This plan replaces the unsupported closure interpretation in
`docs/rtl_linux_userspace_blocker_review.md`. The delay-slot interrupt diagnosis
is useful evidence, but the current focus gate is not sufficient to sign off
generic RTL Linux, BadVAddr replay, UART/VIC equivalence, or a full QEMU/RTL
architectural differential.

Until the acceptance criteria in this document pass from current source, the
project status is:

| Capability | Current status | Maximum supported claim |
| --- | --- | --- |
| Delay-slot interrupt root cause | `BOUNDED_PASS` | Current-source directed coverage observes both WB-to-EX and WB-to-ID recovery terms with precise interrupt/ERET behavior. Broader branch classes, negative adjacency, stale-stage replay, and older-synchronous-exception priority remain open. |
| Generic RTL Linux declared userspace workload | `CLOSED` | The current-source seeded terminal gate reaches `/init` and all declared userspace markers in order with a clean simulator terminal stop. Unrestricted Linux and full RTL/QEMU differential remain separate open contracts. |
| BadVAddr fault/replay | `BOUNDED_PASS` | Current-source integration and unit gates prove PC/instruction/address/code/store/ASID identity, one older-exception/younger-fault squash, and token clearing at reset, interrupt flush, ERET, and context restore. Arbitrary replay pressure and Linux VM ownership remain open. |
| QEMU/RTL focus comparison | `BOUNDED_PASS` | Fresh current-source `rtl-linux-focus-differential-gate` compares all 17 `start_kernel` retire records (`0x88cec768..0x88cec7a8`, all 32 GPRs, writeback, exception, EPC, BD, BadVAddr) with exact match across QEMU, blocking RTL, and nonblocking RTL (`/data/disk/tmp/mips32-soc/focus-diff-phase1-20261121/linux_boot/focus_differential/`). |
| Bounded full retire differential | `PENDING_REVERIFICATION` | Historical blocking (`4074659`) and nonblocking (`ff76b15`) runs passed on prior commits, but current `HEAD` (`502dfb3`) requires fresh blocking and nonblocking re-verification after closing the 2026-11-21 closure-criteria audit gaps. Unrestricted Linux and broader ISA/OS contracts remain separate. |
| UART/VIC equivalence | `BOUNDED_PASS` | Fresh strict current-source comparison checks all three UART APB accesses and all six VIC state transitions in `qemu-system-uart-vic-transaction-differential-gate`. Other UART modes, physical timing, and unrestricted peripheral equivalence remain open. |
| Minimal RTL userspace profile | `BOUNDED_PASS` | Only the existing opt-in minimal image and its declared marker contract are covered. |

Passing a bounded gate must not be described as unrestricted Linux, complete
ISA/MMU behavior, product signoff, or a full-system differential.

## 2. Evidence baseline

The remediation starts from branch `product-boot-expansion`, base commit
`f899620`, plus the worktree changes under review. Because those changes are
not represented by the base commit, retained artifacts that identify only
`f899620` are stale for signoff purposes.

Known defects and residual gaps in the current implementation and gate are:

1. The current owner token and squash clear are implemented and pass the
   directed older-syscall/younger-load case; arbitrary replay pressure and
   multi-process Linux VM ownership remain beyond the bounded unit/integration
   gates.
2. `Makefile` target wiring conflates QEMU-only terminal summary closure
   (`make qemu-system-linux-full-closure-gate`) with the real live-FIFO RTL/QEMU
   differential (`make qemu-system-linux-full-differential-gate`), omits
   `RTL_SIM_SEED` and `LINUX_VCS_EXTRA_ARGS` on the latter, and lacks
   `make qemu-system-linux-bounded-retire-differential-gate`.
3. `run_qemu_linux_full_closure_gate.sh` defaults `REUSE_LINUX_IMAGE=1`, accepts
   `REUSE_*_SCHEDULE` files without manifest identity verification, overwrites
   Pass 1 (`rtl/`) logs during Pass 2, omits the 12-marker + fatal-log check,
   and does not assert `rtl_produced == rtl_consumed`, `marker_recovered == 0`,
   `LINUX_TERMINAL_STOP_COMPLETE`, zero silent event/state drops in
   `qemu_stream_status.json`, bounded `CP0 Count` sequence resync lag, or
   bounded `first_pc_prefix` count.
4. `scripts/validate_qemu_linux_terminal.py` and
   `tb/linux_boot/run_rtl_linux_generic_userspace_gate.sh` disagree on the
   ordering of `YIELD_SUCCESS` versus `EXEC_SUCCESS`, and closure gates drift in
   `QEMU_MEMORY` (`32M`/`64M`/`128M`) and kernel command-line overrides.
5. `scripts/validate_linux_differential.py` validates only legacy bounded-prefix
   manifest fields rather than the full-closure record/schedule/define contract,
   and `trace_compare.py` leaves synchronous-exception `BadVAddr`, store
   `mem_be`, and streaming FPU state outside direct per-record comparison.

All new build and simulation artifacts must be rooted under
`/data/disk/tmp/mips32-soc` to avoid pressure on `/`.

## 3. Execution order

The phases below are ordered by dependency. A later phase may be developed in
parallel, but it cannot be accepted using evidence from an incomplete earlier
phase.

### Phase 0: correct status and freeze reproducible inputs

Update `docs/rtl_linux_userspace_blocker_review.md` and the functional evidence
registry so they use the statuses in Section 1. Preserve the old observations
as historical evidence; remove only unsupported closure language.

Add a machine-readable manifest to every differential run containing:

- Git commit, branch, dirty status, and a deterministic hash of tracked and
  untracked source inputs used by the build.
- SHA-256 for the kernel, DTB, Boot ROM, DDR image, QEMU binary, plugin source,
  plugin shared object, RTL file list, and generated simulator.
- QEMU machine, CPU, command line, plugin arguments, RTL defines, plusargs,
  cycle bounds, and host timeout.
- VCS, compiler, Python, QEMU, and host tool versions.
- Start/end timestamps and unmasked process exit statuses.

Fresh current-source compile and execution must be the default. Artifact reuse
must require an explicit `REUSE_ARTIFACTS=1` and an exact manifest match. A
missing field, dirty-source mismatch, changed tool version, changed option, or
changed input hash invalidates reuse.

Acceptance:

- A run from a dirty worktree cannot claim the base commit alone.
- A deliberately changed RTL file, plugin source, define, or image causes reuse
  to be rejected.
- Completion reports link to the manifest and label fresh versus reused steps.

### Phase 1: make BadVAddr ownership precise

Replace the untagged pending-address latch with fault ownership metadata. The
minimum token contains:

- valid bit and monotonically distinguishable instruction/flush generation;
- faulting PC and instruction word;
- effective virtual address and exception code;
- data access type and, where relevant, ASID/context identity;
- pipeline or ROB owner identity used to match the eventual WB exception.

Required behavior:

- Capture the first accepted data translation fault for its owner and hold it
  across stalls or replay of that same instruction.
- Use the saved address only when the committing data exception matches the
  saved owner.
- Clear the token when that exact fault commits, or when an older exception,
  ERET, reset, context restore, or explicit squash proves the owner cannot
  commit.
- Do not let a younger fault overwrite a live older owner.
- Do not let a squashed younger fault supply BadVAddr to a later instruction.
- Give synchronous translation faults documented priority over asynchronous
  interrupts without retaining metadata for instructions the interrupt or an
  older exception actually squashes.

Add assertions for capture stability, owner-match consumption, squash clear,
single-owner behavior, and `BadVAddr == owner.virtual_address` at CP0 commit.

Required directed tests:

- First fault, refill/replay, then matching exception commit.
- Older WB exception with a younger MEM translation fault in the same window;
  prove the younger token is discarded.
- A later unrelated data exception after that squash; prove stale state is not
  consumed.
- Interrupt coincident with a data translation fault.
- Back-to-back faults from different PCs and addresses.
- Reset, ERET, and context restore while a token is live.

Create `make cpu-badvaddr-owner-gate`. It must fail on PC, instruction, address,
exception-code, or owner-token mismatch, not only on a prohibited address
literal.

### Phase 2: close delay-slot bubble coverage

Extend `cpu-irq-delay-slot-gate` with explicit pipeline-placement tests for:

- A control transfer in WB, invalid MEM bubble, and its architectural delay
  slot in EX.
- A control transfer in WB, invalid MEM and EX bubbles, and its delay slot in
  ID.
- Taken and not-taken conditional branches, plus `jr`/`jalr` where supported.
- Positive cases with an interrupt accepted at each placement.
- Negative adjacency: sequential PCs that are not a branch/delay-slot pair.
- Replay and stale-stage cases that must not manufacture `Cause.BD`.
- An older synchronous exception that must beat the asynchronous interrupt.

Each positive test must check interrupt acceptance, `except_pc`, `Cause.BD`,
EPC, ERET resume PC, and one canary write after return. Functional coverage
must directly hit `interrupt_wb_branch_delay_from_ex` and
`interrupt_wb_branch_delay_from_id`; line or expression coverage alone is not
sufficient.

Acceptance:

- Both recovery terms are observed in the directed coverage report.
- Every negative case leaves the recovery term deasserted.
- `make cpu-cp0-gate`, `make cpu-irq-delay-slot-gate`, and frontend compile pass
  from the same source manifest.

### Phase 3: repair the QEMU plugin lifecycle

Do not call `qemu_plugin_read_register()` from `plugin_exit`. Read registers
only in callbacks with a valid current vCPU and cache the last complete record
per vCPU. The exit callback may flush cached bytes and summary counters, but it
must not query live vCPU state.

Define record semantics explicitly:

- `phase=pre` means state immediately before the named instruction.
- `phase=post` means state after that instruction has executed and before the
  next architectural instruction.
- Every record has vCPU ID, sequence, occurrence index, PC, instruction, and
  all selected GPRs.
- Partial records are marked incomplete and cannot satisfy a gate.

The runner must preserve QEMU's status. Accept a timeout only when the gate
declares a bounded timeout contract, the status is the expected timeout code,
all required records were flushed before termination, and logs contain no
assertion, signal, abort, or fatal error. Other nonzero statuses fail.

Add plugin unit/integration tests for normal guest exit, expected timeout,
record-limit exit, missing target PCs, and forced plugin failure. Rebuild the
plugin whenever its source, QEMU headers, compiler identity, or flags change.

Acceptance: no `current_cpu` assertion appears, crash statuses cannot be
masked, and a clean run has an internally consistent final sequence count.

### Phase 4: make RTL focus records represent real retirement

Generate focus records only from the actual architectural commit event. Use
`wb_commit_valid` and the real RF write enable/data path rather than
`wb_arch_valid && wb_reg_write` as a speculative bypass condition.

Define whether a record is pre-retire or post-retire. For post-retire records,
apply the committing write exactly once to the reported register snapshot. An
exception, rollback, killed ROB entry, or invalid WB slot must not modify the
reported post-state.

Every RTL record must include:

- global retire sequence and target-PC occurrence index;
- PC, instruction, phase, and selected GPR snapshot;
- actual committed GPR write enable/address/data;
- delay-slot, exception, EPC, Cause.BD, BadVAddr, and fault-owner token when
  those fields are valid;
- RTL cycle for diagnostics only, never for QEMU alignment.

Add monitor self-checks for contiguous sequences, exactly one record per
commit, no record on rollback/exception-only bubbles, `$zero == 0`, and correct
pre/post behavior on a write to every selected GPR class.

Acceptance: injected squashed and excepting writes do not alter the trace, and
the trace agrees with direct register-file state after committed writes.

### Phase 5: make comparison strict and test the checker

Refactor `scripts/compare_focus_differential.py` so malformed lines, missing
fields, and ambiguous alignment are errors rather than silently skipped data.

Full-trace mode must:

- Require equal complete-record counts unless a declared prefix boundary is
  present in both traces.
- Require unique, contiguous sequence numbers and valid phases.
- Compare PC, instruction, occurrence identity, all selected GPRs, and every
  architectural metadata field available on both sides.
- Reject missing required target PCs, unexpected duplicate occurrences,
  reordered occurrences, trailing records, and premature end of either trace.
- Report the first mismatch with both records and a classified owner area.

Checkpoint mode must:

- Require an explicit occurrence selector when a PC occurs more than once.
- Compare PC, instruction, phase, all selected GPRs, occurrence identity, and
  common metadata.
- Fail if the checkpoint is absent, duplicated ambiguously, malformed, or
  incomplete.

Add automated positive and negative fixtures. At minimum, prove failure for:

- one-record DUT versus a longer reference;
- mutation of each selected GPR, including `a0`;
- changed PC or instruction;
- missing target PC;
- duplicate or non-contiguous sequence number;
- reordered occurrences;
- pre/post phase mismatch;
- missing final record and extra trailing record;
- exception, EPC, BD, BadVAddr, and writeback metadata mutation when present on
  both sides.

Create `make focus-differential-checker-test`. The test is accepted only when
every negative fixture fails for the intended reason.

### Phase 6: rebuild the focus gate around fresh evidence

Change `rtl-linux-focus-differential-gate` into an aggregate of independently
reportable sub-gates:

1. `rtl-linux-root-cause-checkpoint-gate`: proves the repaired instruction
   window with strict QEMU, blocking RTL, and nonblocking RTL records.
2. `cpu-badvaddr-owner-gate`: proves fault/replay ownership independently of
   Linux console progress.
3. `rtl-linux-generic-init-gate`: requires generic RTL to bind `ttyS0` and
   execute `/init`.
4. `rtl-linux-generic-userspace-gate`: requires the declared userspace marker
   set from the same generic image.
5. `qemu-system-uart-vic-transaction-differential-gate`: compares the declared
   UART/VIC transaction contract.
6. `qemu-system-linux-bounded-retire-differential-gate`: compares every retire
   record through a bound fixed before execution.

The aggregate must compile blocking and nonblocking simulators from current
source by default. It must never select a precompiled simulator merely because
one exists. Each sub-gate writes its own log, manifest, status, and report; the
aggregate propagates the first nonzero status and summarizes all results.

Reports must use scope-specific language. For example, a strict match through
two target PCs is a root-cause checkpoint pass, not a full architectural
differential or generic Linux userspace pass.

Acceptance: stale logs, stale simulators, stale plugins, and incomplete QEMU
runs are rejected by tests, and a clean fresh run is reproducible from its
manifest.

### Phase 7: close generic Linux and peripheral behavior separately

Use one hashed generic kernel/DTB/Boot ROM/DDR set for QEMU and RTL. The image,
command line, RAM size, CPU features, timer frequency, and peripheral address
map must match or be listed as an intentional modeled difference.

The generic init gate requires ordered evidence for:

1. kernel entry and early console;
2. serial driver registration and `ttyS0` binding;
3. initramfs discovery and `/init` execution;
4. transition to the expected user mode;
5. no panic, oops, assertion, or unexpected watchdog termination.

The userspace gate adds deterministic process, VM, GPIO, timer/sleep, and exit
markers. Each marker must be emitted by guest behavior, not injected by the
testbench.

The UART/VIC differential must compare normalized transactions rather than
wall-clock cycles:

- UART address, width, byte lanes, read/write data, response, IRQ assertion and
  deassertion, and acknowledged source;
- VIC raw, mask, pending, active/source ID, priority decision, acknowledge, and
  completion/re-entry ordering;
- occurrence ordering and causal relationships, with documented normalization
  for implementation-specific idle polling.

Run blocking and nonblocking configurations independently. A nonblocking pass
does not replace the default blocking baseline, and vice versa.

### Phase 8: bounded full architectural differential

After Phases 0-7 pass, run a strict retire differential over a bound declared
before the run. The comparison begins from an agreed reset state or a fully
described architectural handoff and continues without sampled gaps to the
declared end marker.

The compared state includes, where architecturally observable:

- PC, instruction, all 32 GPRs, HI/LO, and FPU state when enabled;
- CP0 state affected by the implemented ISA contract;
- exception code, EPC, ErrorEPC, Cause.BD, BadVAddr, and mode transitions;
- committed memory operations and LL/SC outcome;
- interrupt acceptance/source ordering;
- TLB operations and translation outcomes at the agreed abstraction boundary.

Any field intentionally excluded (such as store `mem_be`, uncached/narrow raw
bus `mem_rdata`, or disabled FPU state in integer profiles) needs a written
rationale and a checker test showing the exclusion cannot hide sequence
truncation or misalignment. In addition, the full terminal closure gate must
enforce:

- Clear `Makefile` separation between QEMU-only terminal summary runs and full
  RTL/QEMU live-FIFO differential runs, with explicit blocking and nonblocking
  targets and manifest verification of the 7 nonblocking defines required by
  `AGENTS.md`.
- Unified 12-marker presence/order validation (permitting scheduler-determined
  relative ordering of `{YIELD_SUCCESS, EXEC_SUCCESS}` across `fork`/`execve`)
  and zero fatal diagnostics (`Kernel panic`, `Oops:`, `BUG:`, `*_FAILURE`) on
  both RTL UART and QEMU stdout/UART streams.
- Clean termination on both sides: QEMU `terminal_marker=flushed` with
  `child_status=0`, and RTL `LINUX_TERMINAL_STOP_COMPLETE` with simulator exit
  `0` and `marker_recovered=0` (no masked timeout or crash).
- Exact producer-to-consumer accounting (`rtl_produced == rtl_consumed`,
  `qemu_produced == qemu_consumed`, `qemu_stream_status.json` `emitted == written`
  with zero silent event/state drops), bounded `CP0 Count` sequence-resync lag,
  and explicit upper bounds on producer-specific alignment counts (including
  `rtl:first_pc_prefix == 23` for the Boot ROM handoff).
- Separate Pass 1 (`rtl_preflight/`) and Pass 2 (`rtl/`) run directories when
  capturing schedules fresh, manifest-locked `REUSE_ARTIFACTS=1` checks for any
  reused image or schedule, aligned guest RAM/DTB `bootargs`, and schema
  validation of all full-closure manifest fields.

The report must state the exact record count and terminal marker. This remains a
`BOUNDED_PASS`; only an explicitly defined longer-running campaign can expand
the bound (including the strategic `>10^9`-instruction Phase F cosim goal in
`docs/vplan.md`).

## 4. Required regression matrix

| Area | Directed/negative gate | Integration gate | Required artifact |
| --- | --- | --- | --- |
| Source identity/reuse | manifest mutation tests | fresh focus aggregate | source/tool/input manifest |
| BadVAddr ownership | `cpu-badvaddr-owner-gate` | MMU-enabled Linux checkpoint | token and CP0 commit trace |
| Delay-slot IRQ | expanded `cpu-irq-delay-slot-gate` | generic Linux root-cause checkpoint | functional and code coverage |
| QEMU plugin | lifecycle/status tests | QEMU generic boot capture | plugin log and exit-status record |
| RTL retire monitor | squash/exception/write tests | blocking and nonblocking capture | retire trace and monitor summary |
| Comparator | `focus-differential-checker-test` | checkpoint and bounded full compare | positive/negative test report |
| Generic init | panic/timeout/missing-marker negatives | `rtl-linux-generic-init-gate` | serial log and ordered markers |
| Generic userspace | missing/reordered marker negatives | `rtl-linux-generic-userspace-gate` | guest marker report |
| UART/VIC | transaction mutation fixtures | UART/VIC transaction differential | normalized transaction traces |
| Full bounded state | truncate/reorder/mutate fixtures | bounded retire differential | first-mismatch or exact-match report |

After the focused gates pass, rerun at minimum:

```sh
make rtl-frontend-compile
make cpu-cp0-gate
make cpu-irq-delay-slot-gate
make cpu-badvaddr-owner-gate
make cpu-badvaddr-owner-context-gate
make focus-differential-checker-test
make rtl-linux-root-cause-checkpoint-gate
make rtl-linux-generic-init-gate
make rtl-linux-generic-userspace-gate
make qemu-system-uart-vic-transaction-differential-gate
make qemu-system-linux-full-differential-gate
```

VCS commands must load the module environment first and preserve the configured
license setting. Resource-heavy output belongs under `/data/disk/tmp/mips32-soc`.

## 5. Final acceptance criteria

The remediation is complete only when all of the following are true:

- Unsupported closure statements are downgraded and no report broadens a
  bounded result (and QEMU-only terminal runs are never labeled as RTL/QEMU
  differential closure).
- Current-source fresh builds and schedule captures are the default, Pass 1 and
  Pass 2 RTL directories are isolated, and content-addressed manifest reuse
  checks cover images and all 7 replay/timer artifacts.
- BadVAddr is consumed only by its owning fault, including the older-exception
  and younger-fault negative case, and synchronous-exception fault-address
  exclusions (if any) are explicitly documented or checked at redirect.
- Both new WB-to-EX and WB-to-ID delay-slot cases have direct functional
  coverage and precise EPC/BD/ERET checks.
- QEMU and RTL both exit cleanly according to an explicit terminal-marker
  contract (`child_status=0`, `LINUX_TERMINAL_STOP_COMPLETE`,
  `marker_recovered=0`) without plugin assertions, watchdog recovery, or masked
  failures.
- RTL and QEMU producer counts match comparator consumed counts
  (`rtl_produced == rtl_consumed`, `qemu_produced == qemu_consumed`), with zero
  unreported stream-converter drops and bounded `CP0 Count` sequence resyncs.
- Comparator adversarial tests all fail closed.
- Generic RTL and replayed QEMU both emit all 12 declared userspace markers
  with consistent `{YIELD_SUCCESS, EXEC_SUCCESS}` ordering rules and zero fatal
  diagnostics, in addition to the standalone init/userspace gates.
- UART/VIC transaction equivalence passes independently.
- Default blocking and opt-in nonblocking (with all 7 `AGENTS.md` defines
  verified) full retire streams independently compare strictly from current
  `HEAD` through the predeclared terminal marker, with all 5 replay schedules
  consumed (`consumed == total`) and bounded producer-specific alignment counts
  (`rtl:first_pc_prefix == 23` plus validated exception/async-IRQ boundaries).
- Full-closure manifests validate record counts, schedule consumption, guest
  RAM/cmdline alignment, and simulator defines under one run root.

## 6. Residual risks after closure

Even after this plan passes, QEMU remains a software reference model rather
than an independent proof of all implementation-defined CP0, timing, cache, or
peripheral behavior. A bounded Linux run does not establish indefinite runtime
stability, complete ISA compliance, physical DDR/QSPI behavior, CDC/RDC
signoff, synthesis timing, or product release readiness. Those claims require
their own contracts and evidence.
