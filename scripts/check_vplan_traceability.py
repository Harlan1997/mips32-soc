#!/usr/bin/env python3
"""Verify vPlan <-> Makefile gate & firmware test traceability (Gap #15)."""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAP_PATH = ROOT / "docs" / "vplan_traceability_map.json"
MAKEFILE = ROOT / "Makefile"
FW_DIR = ROOT / "tb" / "soc_test" / "fw" / "tests"
OUT_MD = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build" / "vplan" / "traceability_report.md"


BUILD_DIR = ROOT / "build"

# Each entry: (rel_path, required_substring, forbidden_regex_or_None)
GATE_EVIDENCE = {
    "coherency-litmus-gate": ("unit_tb/scu_mesi_litmus/sim.log", "SCU_MESI_LITMUS_PASS", r"FAIL|Error-"),
    "scu-mesi-formal-gate": ("vc_formal/scu_mesi_formal/fv_report.txt", "# proven", r"# falsified\s*:\s*[1-9]"),
    "smp-boot-gate": ("unit_tb/smp_boot/sim.log", "SMP_BOOT_GATE_PASS", r"FAIL|Error-"),
    "axi-timeout-gate": ("unit_tb/axi_timeout_guard/sim_fabric.log", "SOC_FABRIC_BUSHANG_PASS", r"FAIL|Error-"),
    "async-bridge-gate": ("unit_tb/async_bridges/sim.log", "ASYNC_BRIDGES_PASS", r"FAIL|Error-"),
    "ddr4-selfrefresh-gate": ("unit_tb/ddr4_selfrefresh/sim.log", "DDR4_SELFREFRESH_GATE_PASS", r"FAIL|Error-"),
    "ddr4-jedec-timing-gate": ("unit_tb/ddr4_jedec_timing/sim.log", "REGRESSION_TEST_SUCCESS", r"ERROR:|Error-"),
    "i2c-unit-gate": ("unit_tb/i2c_master/sim.log", "I2C_UNIT_GATE_PASS", r"FAIL|Error-"),
    "eth-loopback-gate": ("unit_tb/eth_mac/sim.log", "ETH_LOOPBACK_GATE_PASS", r"FAIL|Error-"),
    "gateway-smp-soc-e2e-gate": ("soc_test/gateway_smp_soc_e2e/sim.log", "REGRESSION_TEST_SUCCESS", r"REGRESSION_TEST_FAILED|ERROR:"),
    "dual-core-soc-gate": ("soc_test/dual_core/sim.log", "REGRESSION_TEST_SUCCESS", r"REGRESSION_TEST_FAILED|ERROR:"),
    "coherency-stress-gate": ("soc_test/coherency_stress/sim.log", "REGRESSION_TEST_SUCCESS", r"REGRESSION_TEST_FAILED|ERROR:"),
    "llsc-coherency-gate": ("soc_test/llsc_coherency_gate/sim.log", "REGRESSION_TEST_SUCCESS", r"REGRESSION_TEST_FAILED|ERROR:"),
    "rtl-lint-hygiene-gate": ("unit_tb/rtl_lint_hygiene/lint_compile.log", "simv up to date", r"Warning-\[TFIPC\]|Error-"),
    "spyglass-lint-gate": ("spyglass/lint/lint_summary.rpt", "SUMMARY REPORT", r"^(FATAL|ERROR)\s"),
    "spyglass-cdc-gate": ("spyglass/cdc/cdc_summary.rpt", "SUMMARY REPORT", r"^(FATAL|ERROR)\s"),
    "spyglass-rdc-gate": ("spyglass/rdc/rdc_summary.rpt", "SUMMARY REPORT", r"^(FATAL|ERROR)\s"),
}


def get_head_timestamp() -> int:
    try:
        out = subprocess.check_output(
            ["git", "-C", str(ROOT), "log", "-1", "--format=%ct"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        return int(out)
    except Exception:
        return 0


def check_gate_evidence(gate: str, head_ts: int) -> str:
    if gate not in GATE_EVIDENCE:
        return "UNTRACKED"
    rel, marker, forbid = GATE_EVIDENCE[gate]
    p = BUILD_DIR / rel
    if not p.exists():
        return "NOT_RUN"
    txt = p.read_text(errors="ignore")
    if marker not in txt:
        return "FAIL_LOG"
    if forbid and re.search(forbid, txt, re.MULTILINE):
        return "FAIL_LOG"
    if head_ts > 0 and int(p.stat().st_mtime) < head_ts:
        return "STALE_PASS"
    return "PASS"


def main() -> int:
    data = json.loads(MAP_PATH.read_text())
    mk_txt = MAKEFILE.read_text(errors="ignore")
    mk_targets = set(re.findall(r"^([A-Za-z0-9_.-]+)\s*:", mk_txt, re.MULTILINE))
    fw_tests = {p.name for p in FW_DIR.iterdir() if p.is_dir()} if FW_DIR.exists() else set()
    head_ts = get_head_timestamp()

    missing = []
    ev_pass = 0
    ev_stale = 0
    ev_tracked = 0
    lines = [
        "# vPlan <-> Verification Gate Traceability Report",
        "",
        f"- Source map: `{MAP_PATH.relative_to(ROOT)}`",
        f"- Total Makefile targets indexed: `{len(mk_targets)}`",
        f"- Total firmware test directories indexed: `{len(fw_tests)}`",
        "",
        "| vPlan ID | Feature | Mapped Makefile Gates | Mapped FW Tests | Target Status | Run Evidence |",
        "|---|---|---|---|---|---|",
    ]

    for row in data["mappings"]:
        vid = row["vplan_id"]
        feat = row["feature"]
        gates = row["gates"]
        fws = row["fw_tests"]
        row_missing = []
        ev_tags = []
        for g in gates:
            if g not in mk_targets:
                row_missing.append(f"gate:{g}")
            ev = check_gate_evidence(g, head_ts)
            if ev != "UNTRACKED":
                ev_tracked += 1
                if ev == "PASS":
                    ev_pass += 1
                elif ev == "STALE_PASS":
                    ev_stale += 1
                ev_tags.append(f"{g}:{ev}")
        for f in fws:
            if f not in fw_tests:
                row_missing.append(f"fw:{f}")
        status = "OK" if not row_missing else f"MISSING({', '.join(row_missing)})"
        if row_missing:
            missing.append((vid, row_missing))
        g_str = ", ".join(f"`{g}`" for g in gates) if gates else "-"
        f_str = ", ".join(f"`{f}`" for f in fws) if fws else "-"
        e_str = ", ".join(f"`{e}`" for e in ev_tags) if ev_tags else "-"
        lines.append(f"| `{vid}` | {feat} | {g_str} | {f_str} | **{status}** | {e_str} |")

    lines.append("")
    lines.append(f"- Tracked gate run evidence in `build/`: **{ev_pass}/{ev_tracked} fresh PASS, {ev_stale} STALE_PASS**")

    OUT_MD.parent.mkdir(parents=True, exist_ok=True)
    OUT_MD.write_text("\n".join(lines) + "\n")

    if missing:
        print("FAIL: vPlan traceability check found missing targets:", file=sys.stderr)
        for vid, items in missing:
            print(f"  {vid}: {items}", file=sys.stderr)
        return 1

    print(f"VPLAN_TRACEABILITY_PASS ({len(data['mappings'])}/{len(data['mappings'])} vPlan entries mapped; tracked run evidence={ev_pass}/{ev_tracked} fresh PASS, {ev_stale} stale -> {OUT_MD})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
