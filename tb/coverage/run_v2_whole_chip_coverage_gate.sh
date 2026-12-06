#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/coverage/v2_whole_chip_gate"}
EXCL_DIR="${ROOT_DIR}/tb/coverage/v2_whole_chip_exclusions"
COMMERCIAL_VDB=${COMMERCIAL_VDB:-"${ROOT_DIR}/build/verify_commercial_cov/merged_commercial.vdb"}
REPORT_MD=${REPORT_MD:-"${RUN_DIR}/whole_chip_coverage_report.md"}

source /etc/profile.d/modules.sh
[ -d /tool/module ] && module use /tool/module
module load vcs

if [ ! -d "${COMMERCIAL_VDB}" ]; then
    echo "ERROR: missing whole-chip commercial baseline VDB: ${COMMERCIAL_VDB}" >&2
    exit 1
fi

# 1. Refresh all 5 v2.0 strict_check unit coverage VDBs
bash "${ROOT_DIR}/tb/unit/coherency/run_scu_cov_gate.sh"
bash "${ROOT_DIR}/tb/unit/coherency/run_litmus_gate.sh"
bash "${ROOT_DIR}/tb/unit/eth/run_eth_gate.sh"
bash "${ROOT_DIR}/tb/unit/i2c/run_i2c_gate.sh"
bash "${ROOT_DIR}/tb/unit/smp/run_smp_boot_gate.sh"

# Ensure SoC gateway VDBs exist
if [ ! -d "${ROOT_DIR}/build/soc_test/gateway_smp_soc_e2e/simv.vdb" ]; then
    make -C "${ROOT_DIR}" gateway-smp-soc-e2e-gate
fi
if [ ! -d "${ROOT_DIR}/build/perf/gateway_smp_perf/simv.vdb" ]; then
    make -C "${ROOT_DIR}" gateway-smp-perf-gate
fi

rm -rf "${RUN_DIR}"
mkdir -p "${RUN_DIR}"

# 2. Merge whole-chip commercial baseline + v2.0 strict_check unit & gateway SoC VDBs (RAW)
urg -full64 -lca -flex_merge union -flex_merge code_union \
    -dir "${COMMERCIAL_VDB}" \
    -dir "${ROOT_DIR}/build/unit_tb/scu_cov_closure/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/scu_mesi_litmus/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/eth_mac/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/i2c_master/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/smp_boot/simv.vdb" \
    -dir "${ROOT_DIR}/build/soc_test/gateway_smp_soc_e2e/simv.vdb" \
    -dir "${ROOT_DIR}/build/perf/gateway_smp_perf/simv.vdb" \
    -dbname "${RUN_DIR}/merged_whole_chip.vdb" \
    -report "${RUN_DIR}/report_raw" \
    -format text \
    -log "${RUN_DIR}/urg_raw.log" >/dev/null

# 3. Generate strict whole-chip signoff report
urg -full64 -lca -dir "${RUN_DIR}/merged_whole_chip.vdb" \
    -elfile "${EXCL_DIR}/v2_whole_chip_line.el" \
    -elfile "${EXCL_DIR}/v2_whole_chip_cond.el" \
    -elfile "${EXCL_DIR}/v2_whole_chip_tgl.el" \
    -elfile "${EXCL_DIR}/v2_whole_chip_fsm.el" \
    -elfile "${EXCL_DIR}/v2_whole_chip_branch.el" \
    -excl_strict -format text \
    -report "${RUN_DIR}/report_signoff" \
    -log "${RUN_DIR}/urg_signoff.log" >/dev/null

# 3b. Assert zero checksum mismatches, zero invalid exclusion IDs, and zero covered-object attempts
if grep -E "UCAPI-EL-MCM|UCAPI-EL-EIBI|UCAPI-EL-EIVI|UCAPI-ILOAD" "${RUN_DIR}/urg_signoff.log" >/dev/null; then
    echo "ERROR: exclusion checksum mismatch, invalid ID, or covered-object attempt in ${RUN_DIR}/urg_signoff.log" >&2
    grep -E "UCAPI-EL-MCM|UCAPI-EL-EIBI|UCAPI-EL-EIVI|UCAPI-ILOAD" "${RUN_DIR}/urg_signoff.log" >&2
    exit 1
fi

# 4. Parse dashboards & enforce pure-integer v2.1.1 RAW floors, >= 99.0% Signoff, 100.0% Functional Groups
python3 - "${RUN_DIR}/report_raw/dashboard.txt" "${RUN_DIR}/report_signoff/dashboard.txt" "${REPORT_MD}" <<'PY'
import re
import sys

raw_path, sig_path, md_path = sys.argv[1], sys.argv[2], sys.argv[3]

def parse_dash(path):
    txt = open(path, encoding="utf-8", errors="replace").read()
    m_mod = re.search(
        r"Total Module Definition Coverage Summary\s*\n\s*SCORE\s+LINE\s+COND\s+TOGGLE\s+FSM\s+BRANCH\s*\n\s*([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)",
        txt,
    )
    if not m_mod:
        raise SystemExit(f"ERROR: failed to parse Module Definition summary in {path}")
    m_grp = re.search(
        r"Total Groups Coverage Summary\s*\n\s*SCORE\s+INST SCORE\s+WEIGHT\s*\n\s*([0-9.]+)",
        txt,
    )
    return {
        "score": float(m_mod.group(1)),
        "line": float(m_mod.group(2)),
        "cond": float(m_mod.group(3)),
        "tgl": float(m_mod.group(4)),
        "fsm": float(m_mod.group(5)),
        "branch": float(m_mod.group(6)),
        "group": float(m_grp.group(1)) if m_grp else 0.0,
    }

r = parse_dash(raw_path)
s = parse_dash(sig_path)

md = f"""# Whole-Chip v2.1.1 Pure-Integer Signoff Coverage Report

- **Gate**: `make v2-whole-chip-coverage-gate` (`-flex_merge union -flex_merge code_union`, `-excl_strict`)
- **SKU**: Pure-Integer MIPS32 24Kc Dual-Core Gateway (`mips_fpu.v` removed; true `1RW` Foundry SRAM/ROM wrappers)
- **Exclusion Hygiene**: **0** checksum mismatches (`UCAPI-EL-MCM`), **0** invalid IDs (`UCAPI-EL-EIBI`/`UCAPI-EL-EIVI`), **0** covered-object attempts (`UCAPI-ILOAD`)
- **Merged Sources**: Whole-chip commercial baseline (`merged_commercial.vdb`, 382 VDBs, 39/39 functional covergroups) + 5 `strict_check` unit coverage gates (`scu_cov_closure`, `scu_mesi_litmus`, `eth_mac`, `i2c_master`, `smp_boot`) + 2 Gateway SMP SoC E2E/Perf VDBs

| Coverage View | SCORE | LINE | COND | TOGGLE | FSM | BRANCH | Functional Groups |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Whole-Chip v2.1.1 RAW (Zero Exclusions)** | **{r['score']:.2f}%** | {r['line']:.2f}% | {r['cond']:.2f}% | {r['tgl']:.2f}% | {r['fsm']:.2f}% | {r['branch']:.2f}% | **{r['group']:.2f}%** |
| **Whole-Chip v2.1.1 Signoff (`-excl_strict`)** | **{s['score']:.2f}%** | {s['line']:.2f}% | {s['cond']:.2f}% | {s['tgl']:.2f}% | {s['fsm']:.2f}% | {s['branch']:.2f}% | **{s['group']:.2f}%** |

> Note: Removing the 305k-bit combinational `mips_fpu.v` array (99.96% toggle) and introducing `rom_sp_wrapper`/`sram_sp_be_wrapper` simulation plusarg filename buffers shifted the unexcluded raw toggle denominator from ~490k to ~195k while Line (`{r['line']:.2f}%`), Branch (`{r['branch']:.2f}%`), and FSM (`{r['fsm']:.2f}%`) remain >= 90–98.5% RAW.
"""

with open(md_path, "w", encoding="utf-8") as f:
    f.write(md)
print(md)

failures = []
if r["score"] < 89.0:
    failures.append(f"Whole-Chip Pure-Integer RAW score {r['score']:.2f}% < 89.00%")
if r["line"] < 98.0:
    failures.append(f"Whole-Chip RAW line {r['line']:.2f}% < 98.00%")
if r["branch"] < 94.0:
    failures.append(f"Whole-Chip RAW branch {r['branch']:.2f}% < 94.00%")
if r["fsm"] < 90.0:
    failures.append(f"Whole-Chip RAW fsm {r['fsm']:.2f}% < 90.00%")
if s["score"] < 99.0:
    failures.append(f"Whole-Chip Signoff score {s['score']:.2f}% < 99.00%")
if s["group"] < 100.0:
    failures.append(f"Functional Groups score {s['group']:.2f}% < 100.00%")
if failures:
    raise SystemExit("ERROR: whole-chip coverage gate failed:\n  - " + "\n  - ".join(failures))
PY

echo "v2-whole-chip-coverage-gate: PASS"
