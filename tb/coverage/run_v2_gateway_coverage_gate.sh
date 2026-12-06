#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/coverage/v2_gateway_gate"}
EXCL_DIR="${ROOT_DIR}/tb/coverage/v2_gateway_exclusions"
REPORT_MD=${REPORT_MD:-"${RUN_DIR}/v2_gateway_coverage_report.md"}

source /etc/profile.d/modules.sh
[ -d /tool/module ] && module use /tool/module
module load vcs

# 1. Run all v2.0 unit coverage gates (fast, ~1s each)
bash "${ROOT_DIR}/tb/unit/coherency/run_scu_cov_gate.sh"
bash "${ROOT_DIR}/tb/unit/coherency/run_litmus_gate.sh"
bash "${ROOT_DIR}/tb/unit/eth/run_eth_gate.sh"
bash "${ROOT_DIR}/tb/unit/i2c/run_i2c_gate.sh"
bash "${ROOT_DIR}/tb/unit/smp/run_smp_boot_gate.sh"

# Ensure SoC VDBs exist (build only if missing)
if [ ! -d "${ROOT_DIR}/build/soc_test/gateway_smp_soc_e2e/simv.vdb" ]; then
    make -C "${ROOT_DIR}" gateway-smp-soc-e2e-gate
fi
if [ ! -d "${ROOT_DIR}/build/perf/gateway_smp_perf/simv.vdb" ]; then
    make -C "${ROOT_DIR}" gateway-smp-perf-gate
fi

rm -rf "${RUN_DIR}"
mkdir -p "${RUN_DIR}"

# 2. Merge all v2.0 unit + SoC VDBs (RAW, zero exclusions)
urg -full64 -lca -flex_merge union -flex_merge code_union \
    -dir "${ROOT_DIR}/build/unit_tb/scu_cov_closure/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/scu_mesi_litmus/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/eth_mac/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/i2c_master/simv.vdb" \
    -dir "${ROOT_DIR}/build/unit_tb/smp_boot/simv.vdb" \
    -dir "${ROOT_DIR}/build/soc_test/gateway_smp_soc_e2e/simv.vdb" \
    -dir "${ROOT_DIR}/build/perf/gateway_smp_perf/simv.vdb" \
    -dbname "${RUN_DIR}/merged.vdb" \
    -report "${RUN_DIR}/report_raw" \
    -format text \
    -log "${RUN_DIR}/urg_raw.log" >/dev/null

# 3. Generate strict signoff report with audited structural exclusions (0 FSM exclusions)
urg -full64 -lca -dir "${RUN_DIR}/merged.vdb" \
    -elfile "${EXCL_DIR}/v2_gateway_line.el" \
    -elfile "${EXCL_DIR}/v2_gateway_cond.el" \
    -elfile "${EXCL_DIR}/v2_gateway_tgl.el" \
    -elfile "${EXCL_DIR}/v2_gateway_branch.el" \
    -excl_strict -format text \
    -report "${RUN_DIR}/report_signoff" \
    -log "${RUN_DIR}/urg_signoff.log" >/dev/null

# 3b. Signoff exclusion hygiene checks: zero checksum mismatches, zero invalid IDs, zero covered-object attempts
if grep -E "UCAPI-EL-MCM|UCAPI-EL-EIBI|UCAPI-EL-EIVI|UCAPI-ILOAD" "${RUN_DIR}/urg_signoff.log" >/dev/null; then
    echo "ERROR: exclusion checksum mismatch, invalid ID, or covered-object attempt in ${RUN_DIR}/urg_signoff.log" >&2
    grep -E "UCAPI-EL-MCM|UCAPI-EL-EIBI|UCAPI-EL-EIVI|UCAPI-ILOAD" "${RUN_DIR}/urg_signoff.log" >&2
    exit 1
fi
if [ -f "${RUN_DIR}/report_signoff/attempts.log" ]; then
    ATT_NON_COMMENT=$(grep -vcE '^\s*(//|$)' "${RUN_DIR}/report_signoff/attempts.log" || true)
    if [ "${ATT_NON_COMMENT}" -ne 0 ]; then
        echo "ERROR: ${ATT_NON_COMMENT} covered objects attempted to be excluded in attempts.log" >&2
        exit 1
    fi
fi

# 4. Validate >= 99.0% signoff coverage on all 6 v2.0 modules, 100% RAW FSM, and >= 93.0% RAW average
python3 - "${RUN_DIR}/report_raw/modlist.txt" "${RUN_DIR}/report_signoff/modlist.txt" "${REPORT_MD}" <<'PY'
import re
import sys

raw_path, sig_path, md_path = sys.argv[1], sys.argv[2], sys.argv[3]
target_mods = [
    "apb_smp_ctrl",
    "scu_mesi",
    "scu_axi_bridge",
    "apb_i2c_master",
    "eth_mac_top",
    "dual_core_axi_subsystem",
]
fsm_mods = {"scu_mesi", "scu_axi_bridge", "apb_i2c_master", "eth_mac_top"}

def parse_modlist(path):
    res = {}
    for ln in open(path, encoding="utf-8", errors="replace"):
        toks = ln.split()
        if len(toks) >= 7:
            name = toks[6].replace("(x)", "")
            if name in target_mods:
                res[name] = {
                    "score": float(toks[0]),
                    "line": toks[1],
                    "cond": toks[2],
                    "tgl": toks[3],
                    "fsm": toks[4],
                    "branch": toks[5],
                }
    return res

raw = parse_modlist(raw_path)
sig = parse_modlist(sig_path)

rows = []
failures = []
for m in target_mods:
    if m not in raw or m not in sig:
        failures.append(f"missing module {m} in URG report")
        continue
    r, s = raw[m], sig[m]
    if s["score"] < 99.0:
        failures.append(f"{m} signoff score {s['score']:.2f}% < 99.00%")
    if m in fsm_mods and float(r["fsm"]) < 100.0:
        failures.append(f"{m} RAW FSM coverage {r['fsm']}% < 100.00%")
    rows.append(
        f"| `{m}` | {r['score']:.2f}% | {r['line']}% | {r['cond']}% | {r['tgl']}% | {r['fsm']}{'%' if r['fsm'] != '--' else ''} | {r['branch']}% | **{s['score']:.2f}%** |"
    )

avg_raw = sum(raw[m]["score"] for m in target_mods) / len(target_mods)
avg_sig = sum(sig[m]["score"] for m in target_mods) / len(target_mods)
if avg_raw < 93.0:
    failures.append(f"v2.0 6-module RAW average {avg_raw:.2f}% < 93.00%")

md = f"""# v2.0 Gateway Dual-Core SMP Merged Coverage Report

- **Gate**: `make v2-gateway-coverage-gate` (`-flex_merge union -flex_merge code_union`, `-excl_strict`)
- **Exclusion Hygiene**: **0** checksum mismatches (`UCAPI-EL-MCM`), **0** invalid IDs, **0** covered-object attempts, **0** FSM exclusions
- **Merged Sources**: `scu_cov_closure` + `scu_mesi_litmus` + `eth_mac` + `i2c_master` + `smp_boot` + `gateway_smp_soc_e2e` + `gateway_smp_perf`
- **v2.0 Module Average**: RAW = **{avg_raw:.2f}%**, Signoff (`-excl_strict`) = **{avg_sig:.2f}%**

| Module | RAW Score | RAW Line | RAW Cond | RAW Toggle | RAW FSM | RAW Branch | Signoff Score (`-excl_strict`) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
""" + "\n".join(rows) + "\n"

with open(md_path, "w", encoding="utf-8") as f:
    f.write(md)
print(md)

if failures:
    raise SystemExit("ERROR: v2.0 coverage gate failed:\n  - " + "\n  - ".join(failures))
PY

echo "v2-gateway-coverage-gate: PASS"
