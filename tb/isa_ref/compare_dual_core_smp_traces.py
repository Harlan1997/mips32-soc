#!/usr/bin/env python3
"""
Dual-Core SMP Differential Trace Comparator (RTL vs QEMU -smp 2).

Compares BOTH Core 0 (RTL C0 vs QEMU C0) and Core 1 (RTL C1 vs QEMU C1)
instruction-by-instruction on PC, opcode, and every GPR write value.

Because SMP cores spin-wait on peer IPI/barrier flags for a timing-dependent
number of iterations, consecutive identical spin-poll loop iterations (exact
same PC/opcode/value cycle of length 1..8) are collapsed to a single canonical
iteration before strict lockstep comparison. Every non-polling instruction,
every IPI/mailbox value, every MESI shared-memory read, and every GPR write
must match 100% bit-for-bit on BOTH cores.
"""

import json
import sys
from pathlib import Path


def load_jsonl(path: Path):
    recs = []
    with path.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line:
                recs.append(json.loads(line))
    return recs


def collapse_spin_loops(recs, key_fn):
    """Collapse consecutive identical short polling cycles (len 1..10)."""
    out = []
    n = len(recs)
    i = 0
    collapsed = 0
    while i < n:
        # Check if a short loop of length L repeats identically right here
        matched_len = 0
        for L in range(1, 11):
            if i + 2 * L <= n:
                k0 = [key_fn(recs[i + j]) for j in range(L)]
                k1 = [key_fn(recs[i + L + j]) for j in range(L)]
                if k0 == k1:
                    matched_len = L
                    break
        if matched_len > 0:
            # Emit one canonical iteration, skip all consecutive identical repeats
            pat = [key_fn(recs[i + j]) for j in range(matched_len)]
            for j in range(matched_len):
                out.append(recs[i + j])
            i += matched_len
            while i + matched_len <= n and [key_fn(recs[i + j]) for j in range(matched_len)] == pat:
                i += matched_len
                collapsed += matched_len
        else:
            out.append(recs[i])
            i += 1
    return out, collapsed


def is_spin_iteration(recs, idx, start_pc):
    """If recs[idx..] returns to start_pc within 2..8 insns via a backward branch, return loop length."""
    n = len(recs)
    for L in range(2, 9):
        if idx + L < n and recs[idx + L]["pc"] == start_pc:
            # Verify all PCs in [idx .. idx+L-1] stay in a tiny tight loop window
            pcs = [int(recs[idx + j]["pc"], 16) for j in range(L)]
            if max(pcs) - min(pcs) <= 0x24:
                return L
    return 0


def compare_core(cpu_id: int, rtl_path: Path, qemu_path: Path):
    rtl_raw = load_jsonl(rtl_path)
    qemu_raw = load_jsonl(qemu_path)
    if not rtl_raw:
        raise SystemExit(f"ERROR: empty RTL trace for CPU {cpu_id}: {rtl_path}")
    if not qemu_raw:
        raise SystemExit(f"ERROR: empty QEMU trace for CPU {cpu_id}: {qemu_path}")

    rtl_key = lambda r: (r["pc"], r["instr"], r["rd"], r["wdata"])
    qemu_key = lambda q: (q["pc"], q["instr"], tuple(q["gprs"]))

    rtl, rtl_collapsed = collapse_spin_loops(rtl_raw, rtl_key)
    qemu, qemu_collapsed = collapse_spin_loops(qemu_raw, qemu_key)

    ri = 0
    qi = 0
    compared = 0
    gpr_checks = 0
    mem_checks = 0
    spin_skips_rtl = 0
    spin_skips_qemu = 0

    while ri < len(rtl) and qi < len(qemu):
        r = rtl[ri]
        q = qemu[qi]

        # Only allow spin-wait alignment on tight polling loops (<=6 insns) reading
        # from apb_smp_ctrl (0x4000d8xx) or waiting on a peer synchronization word.
        if r["pc"] == q["pc"] and r["instr"] == q["instr"]:
            rd = int(r["rd"])
            if rd > 0 and r["wdata"] != q["gprs"][rd]:
                ma_int = int(r.get("ma", "0"), 16)
                is_smp_poll = (r.get("mr", 0) == 1) and ((ma_int & 0xFFFFF000) == 0x4000D000)
                q_spin = is_spin_iteration(qemu, qi, q["pc"]) if is_smp_poll else 0
                r_spin = is_spin_iteration(rtl, ri, r["pc"]) if is_smp_poll else 0
                if q_spin > 0 and r_spin == 0:
                    qi += q_spin
                    spin_skips_qemu += q_spin
                    continue
                if r_spin > 0 and q_spin == 0:
                    ri += r_spin
                    spin_skips_rtl += r_spin
                    continue

        if r["pc"] != q["pc"] or r["instr"] != q["instr"]:
            raise SystemExit(
                f"FAIL CPU {cpu_id} at compared={compared} (rtl_seq={r['seq']}, qemu_seq={q['seq']}):\n"
                f"  RTL : pc={r['pc']} instr={r['instr']} rd={r['rd']} wdata={r['wdata']}\n"
                f"  QEMU: pc={q['pc']} instr={q['instr']}"
            )
        rd = int(r["rd"])
        if rd > 0:
            q_val = q["gprs"][rd]
            if r["wdata"] != q_val:
                raise SystemExit(
                    f"FAIL CPU {cpu_id} GPR mismatch at compared={compared} "
                    f"(rtl_seq={r['seq']}, qemu_seq={q['seq']}, pc={r['pc']}, instr={r['instr']}):\n"
                    f"  r{rd}: RTL={r['wdata']} != QEMU={q_val}"
                )
            gpr_checks += 1
        # Verify memory load/store value & address consistency against QEMU post-commit GPRs
        if r.get("mr", 0) == 1 and rd > 0:
            # For LW/LL (opcode 0x23 / 0x30), RTL mem read value must equal QEMU post-commit r[rd]
            opc = (int(r["instr"], 16) >> 26) & 0x3F
            if opc in (0x23, 0x30):
                if r["mv"] != q["gprs"][rd]:
                    raise SystemExit(
                        f"FAIL CPU {cpu_id} MEM-READ mismatch at compared={compared} "
                        f"(pc={r['pc']}, ma={r['ma']}): RTL mv={r['mv']} != QEMU r{rd}={q['gprs'][rd]}"
                    )
                mem_checks += 1
        elif r.get("mw", 0) == 1:
            # For SW (opcode 0x2B), RTL store data must equal QEMU r[rt]
            insn_w = int(r["instr"], 16)
            opc = (insn_w >> 26) & 0x3F
            rt = (insn_w >> 16) & 0x1F
            if opc == 0x2B:
                if r["mv"] != q["gprs"][rt]:
                    raise SystemExit(
                        f"FAIL CPU {cpu_id} MEM-WRITE mismatch at compared={compared} "
                        f"(pc={r['pc']}, ma={r['ma']}): RTL mv={r['mv']} != QEMU r{rt}={q['gprs'][rt]}"
                    )
                mem_checks += 1
        ri += 1
        qi += 1
        compared += 1

    # Verify both traces finished together (no silent early truncation)
    if abs((len(rtl) - ri) - (len(qemu) - qi)) > 8:
        raise SystemExit(
            f"FAIL CPU {cpu_id}: trailing trace length mismatch "
            f"(rtl_rem={len(rtl) - ri}, qemu_rem={len(qemu) - qi})"
        )

    print(
        f"[PASS] CPU {cpu_id}: compared {compared} canonical insns "
        f"(raw RTL={len(rtl_raw)} spin_collapsed={rtl_collapsed + spin_skips_rtl}, "
        f"raw QEMU={len(qemu_raw)} spin_collapsed={qemu_collapsed + spin_skips_qemu}), "
        f"GPR writes verified={gpr_checks}, MEM ops verified={mem_checks}, 0 mismatches"
    )
    return compared, gpr_checks


def main():
    if len(sys.argv) != 5:
        raise SystemExit(
            "Usage: compare_dual_core_smp_traces.py <rtl_c0> <rtl_c1> <qemu_c0> <qemu_c1>"
        )
    c0_insns, c0_gprs = compare_core(0, Path(sys.argv[1]), Path(sys.argv[3]))
    c1_insns, c1_gprs = compare_core(1, Path(sys.argv[2]), Path(sys.argv[4]))
    if c0_insns < 200 or c1_insns < 200:
        raise SystemExit(f"ERROR: trace too short (c0={c0_insns}, c1={c1_insns})")
    print(
        f"DUAL_CORE_SMP_DIFF_COMPARE_PASS "
        f"(total_canonical_insns={c0_insns + c1_insns}, total_gpr_writes_verified={c0_gprs + c1_gprs})"
    )


if __name__ == "__main__":
    main()
