#!/usr/bin/env python3
"""Audit commercial functional and RTL code coverage from a merged URG report directory."""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path

LEGACY_UVM_GROUPS = [
    "soc_bus_coverage::bus_contract_cg",
    "soc_jtag_reset_recovery_test::jtag_reset_event_cg",
    "soc_jtag_reset_recovery_test::jtag_recovery_pulse_cg",
    "axi_timer_irq_seq::timer_irq_event_cg",
    "axi_timer_irq_seq::timer_irq_latency_cg",
    "axi_pic_combined_irq_seq::pic_combined_irq_event_cg",
    "axi_pic_combined_irq_seq::pic_combined_irq_state_cg",
    "axi_apb_burst_stress_seq::apb_burst_stress_cg",
    "axi_uart_irq_seq::uart_irq_event_cg",
    "axi_apb_fault_stress_seq::apb_fault_stress_cg",
    "axi_flash_image_seq::flash_image_cg",
    "soc_cpu_cp0_exception_test::cpu_cp0_exception_event_cg",
    "soc_cpu_cp0_exception_test::cpu_cp0_exception_count_cg",
    "axi_pic_mask_arbitration_seq::pic_mask_arbitration_event_cg",
    "axi_pic_mask_arbitration_seq::pic_mask_arbitration_active_cg",
]

COMMERCIAL_SUBSYSTEM_GROUPS = [
    "soc_func_cov_pkg::cov_cpu_holders::cpu_isa_class_cg",
    "soc_func_cov_pkg::cov_cpu_holders::cpu_pipeline_hazard_cg",
    "soc_func_cov_pkg::cov_cpu_holders::cpu_exception_cross_cg",
    "soc_func_cov_pkg::cov_cpu_holders::cpu_irq_eret_cg",
    "soc_func_cov_pkg::cov_cpu_holders::cpu_bpu_cg",
    "soc_func_cov_pkg::cov_cpu_holders::cpu_mdu_cg",
    "soc_func_cov_pkg::cov_mmu_holders::mmu_tlb_maint_cg",
    "soc_func_cov_pkg::cov_mmu_holders::mmu_tlb_inv_probe_cg",
    "soc_func_cov_pkg::cov_mmu_holders::mmu_tlb_lookup_cg",
    "soc_func_cov_pkg::cov_mmu_holders::mmu_translate_cg",
    "soc_func_cov_pkg::cov_mmu_holders::mmu_fault_cg",
    "soc_func_cov_pkg::cov_mmu_holders::mmu_ptw_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_icache_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_icache_err_maint_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_dcache_rw_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_dcache_miss_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_dcache_maint_snoop_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_l1_nb_cg",
    "soc_func_cov_pkg::cov_cache_holders::cache_l2_cg",
    "soc_func_cov_pkg::cov_fpu_holders::fpu_op_prec_rm_cg",
    "soc_func_cov_pkg::cov_fpu_holders::fpu_special_flags_cg",
    "soc_func_cov_pkg::cov_periph_holders::fabric_xbar_cg",
    "soc_func_cov_pkg::cov_periph_holders::periph_ddr4_cg",
    "soc_func_cov_pkg::cov_periph_holders::periph_qspi_cg",
    "soc_func_cov_pkg::cov_periph_holders::periph_dma_cg",
    "soc_func_cov_pkg::cov_periph_holders::periph_vic_wdt_uart_cg",
]

ALL_REQUIRED_GROUPS = LEGACY_UVM_GROUPS + COMMERCIAL_SUBSYSTEM_GROUPS


def parse_groups(groups_path: Path) -> dict[str, tuple[float, float]]:
    results: dict[str, tuple[float, float]] = {}
    for line in groups_path.read_text(errors="ignore").splitlines():
        m = re.match(
            r"^\s*([\d.]+)\s+([\d.]+|--)\s+\d+\s+\d+\s+\d+\s+\d+\s+\d+\s+\d+.*?(\S+::\S+)\s*$",
            line,
        )
        if m:
            score = float(m.group(1))
            inst_score = float(m.group(2)) if m.group(2) != "--" else score
            name = m.group(3)
            results[name] = (score, inst_score)
    return results


def parse_modlist(modlist_path: Path):
    text = modlist_path.read_text(errors="ignore")
    summary = None
    m_sum = re.search(
        r"Total Module Definition Coverage Summary\s+SCORE\s+LINE\s+COND\s+TOGGLE\s+FSM\s+BRANCH\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)",
        text,
    )
    if m_sum:
        summary = tuple(float(x) for x in m_sum.groups())

    leaked = []
    mods = []
    for line in text.splitlines():
        m = re.match(
            r"^\s*([\d.]+|--)\s+([\d.]+|--)\s+([\d.]+|--)\s+([\d.]+|--)\s+([\d.]+|--)\s+([\d.]+|--)\s+(\S+)\s*$",
            line,
        )
        if m:
            name = m.group(7)
            if name.startswith("cov_") or "soc_func_cov" in name:
                leaked.append(name)
            elif m.group(1) != "--":
                mods.append((float(m.group(1)), m.group(2), m.group(3), m.group(4), m.group(5), m.group(6), name))
    return summary, leaked, mods


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("report_dir", type=Path)
    parser.add_argument("--require-100-groups", action="store_true")
    parser.add_argument("--min-line", type=float, default=0.0)
    parser.add_argument("--min-cond", type=float, default=0.0)
    parser.add_argument("--min-toggle", type=float, default=0.0)
    parser.add_argument("--min-fsm", type=float, default=0.0)
    parser.add_argument("--min-branch", type=float, default=0.0)
    args = parser.parse_args()

    groups_path = args.report_dir / "groups.txt"
    modlist_path = args.report_dir / "modlist.txt"
    if not groups_path.is_file() or not modlist_path.is_file():
        print(f"ERROR: missing groups.txt or modlist.txt under {args.report_dir}", file=sys.stderr)
        return 2

    groups = parse_groups(groups_path)
    missing_groups = []
    below_100 = []
    print(f"=== Functional Groups Audit ({len(ALL_REQUIRED_GROUPS)} required) ===")
    for req in ALL_REQUIRED_GROUPS:
        matched = [k for k in groups if k.endswith(req)]
        if not matched:
            missing_groups.append(req)
            print(f"  MISSING: {req}")
        else:
            sc, isc = groups[matched[0]]
            status = "OK" if sc >= 99.995 else "GAP"
            if sc < 99.995:
                below_100.append((matched[0], sc))
            print(f"  [{status}] {sc:6.2f}%  {matched[0]}")

    summary, leaked, mods = parse_modlist(modlist_path)
    print("\n=== RTL Module-Definition Coverage Audit ===")
    if leaked:
        print(f"ERROR: covergroup wrappers leaked into RTL code coverage: {leaked}", file=sys.stderr)
        return 1
    print("  Clean hierarchy check: 0 cov_* wrapper modules in modlist.txt")
    if summary:
        print(
            f"  Raw URG Module-Def Summary ({len(mods)} RTL modules): "
            f"SCORE={summary[0]:.2f}% LINE={summary[1]:.2f}% COND={summary[2]:.2f}% "
            f"TOGGLE={summary[3]:.2f}% FSM={summary[4]:.2f}% BRANCH={summary[5]:.2f}%"
        )
    print("\n  Lowest 15 RTL modules by raw score:")
    for row in sorted(mods)[:15]:
        print(f"    {row[6]:30s} S={row[0]:6.2f} L={row[1]:>6s} C={row[2]:>6s} T={row[3]:>6s} F={row[4]:>6s} B={row[5]:>6s}")

    if args.require_100_groups and (missing_groups or below_100):
        print(
            f"ERROR: functional coverage gate failed (missing={len(missing_groups)}, below_100={len(below_100)})",
            file=sys.stderr,
        )
        return 1

    if summary:
        checks = [
            ("LINE", summary[1], args.min_line),
            ("COND", summary[2], args.min_cond),
            ("TOGGLE", summary[3], args.min_toggle),
            ("FSM", summary[4], args.min_fsm),
            ("BRANCH", summary[5], args.min_branch),
        ]
        for label, val, floor in checks:
            if val < floor:
                print(f"ERROR: raw {label} {val:.2f}% < minimum {floor:.2f}%", file=sys.stderr)
                return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
