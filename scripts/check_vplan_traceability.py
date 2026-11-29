#!/usr/bin/env python3
"""Verify vPlan <-> Makefile gate & firmware test traceability (Gap #15)."""
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAP_PATH = ROOT / "docs" / "vplan_traceability_map.json"
MAKEFILE = ROOT / "Makefile"
FW_DIR = ROOT / "tb" / "soc_test" / "fw" / "tests"
OUT_MD = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build" / "vplan" / "traceability_report.md"


def main() -> int:
    data = json.loads(MAP_PATH.read_text())
    mk_txt = MAKEFILE.read_text(errors="ignore")
    mk_targets = set(re.findall(r"^([A-Za-z0-9_.-]+)\s*:", mk_txt, re.MULTILINE))
    fw_tests = {p.name for p in FW_DIR.iterdir() if p.is_dir()} if FW_DIR.exists() else set()

    missing = []
    lines = [
        "# vPlan <-> Verification Gate Traceability Report",
        "",
        f"- Source map: `{MAP_PATH.relative_to(ROOT)}`",
        f"- Total Makefile targets indexed: `{len(mk_targets)}`",
        f"- Total firmware test directories indexed: `{len(fw_tests)}`",
        "",
        "| vPlan ID | Feature | Mapped Makefile Gates | Mapped FW Tests | Status |",
        "|---|---|---|---|---|",
    ]

    for row in data["mappings"]:
        vid = row["vplan_id"]
        feat = row["feature"]
        gates = row["gates"]
        fws = row["fw_tests"]
        row_missing = []
        for g in gates:
            if g not in mk_targets:
                row_missing.append(f"gate:{g}")
        for f in fws:
            if f not in fw_tests:
                row_missing.append(f"fw:{f}")
        status = "OK" if not row_missing else f"MISSING({', '.join(row_missing)})"
        if row_missing:
            missing.append((vid, row_missing))
        g_str = ", ".join(f"`{g}`" for g in gates) if gates else "-"
        f_str = ", ".join(f"`{f}`" for f in fws) if fws else "-"
        lines.append(f"| `{vid}` | {feat} | {g_str} | {f_str} | **{status}** |")

    OUT_MD.parent.mkdir(parents=True, exist_ok=True)
    OUT_MD.write_text("\n".join(lines) + "\n")

    if missing:
        print("FAIL: vPlan traceability check found missing targets:", file=sys.stderr)
        for vid, items in missing:
            print(f"  {vid}: {items}", file=sys.stderr)
        return 1

    print(f"VPLAN_TRACEABILITY_PASS ({len(data['mappings'])}/{len(data['mappings'])} vPlan entries verified -> {OUT_MD})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
