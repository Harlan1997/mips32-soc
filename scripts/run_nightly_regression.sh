#!/usr/bin/env bash
# =============================================================================
# Nightly Multi-Seed Frontend Regression Orchestrator (Gap #15)
#
# Runs static, formal, X-prop, AXI self-test, multi-seed UVM RAL/stress,
# multi-seed ISG QEMU cosim, performance benchmarks, and vPlan traceability,
# emitting build/nightly/summary.json and build/nightly/dashboard.md.
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/nightly"}
UVM_SEEDS=${UVM_SEEDS:-"1 2 3 4 5"}
ISG_SEEDS=${ISG_SEEDS:-"1 2 3 4 5 6 7 8 9 10"}
ISG_INSN_COUNT=${ISG_INSN_COUNT:-1000}
DRY_RUN=${DRY_RUN:-0}

mkdir -p "${RUN_DIR}/logs"
RESULTS_TSV="${RUN_DIR}/results.tsv"
: > "${RESULTS_TSV}"

overall_rc=0

run_stage() {
    local name=$1
    local cmd=$2
    local log="${RUN_DIR}/logs/${name}.log"
    local t0 t1 dur status
    t0=$(date +%s)
    echo "=== [NIGHTLY] ${name} ==="
    if [ "${DRY_RUN}" = "1" ]; then
        echo "[DRY_RUN] ${cmd}" | tee "${log}"
        status="DRY_RUN"
    else
        set +e
        bash -c "${cmd}" > "${log}" 2>&1
        rc=$?
        set -e
        if [ "${rc}" -eq 0 ]; then
            status="PASS"
        else
            status="FAIL"
            overall_rc=1
        fi
    fi
    t1=$(date +%s)
    dur=$((t1 - t0))
    printf "%s\t%s\t%s\t%s\n" "${name}" "${status}" "${dur}" "${cmd}" >> "${RESULTS_TSV}"
    echo "  -> ${name}: ${status} (${dur}s)"
}

run_stage "rtl_lint_hygiene"     "make -C '${ROOT_DIR}' rtl-lint-hygiene-gate"
run_stage "verilator_lint"       "make -C '${ROOT_DIR}' verilator-lint-gate"
run_stage "product_config_matrix" "make -C '${ROOT_DIR}' product-config-matrix-gate"
run_stage "spyglass_lint"        "make -C '${ROOT_DIR}' spyglass-lint-gate"
run_stage "spyglass_cdc"         "make -C '${ROOT_DIR}' spyglass-cdc-gate"
run_stage "spyglass_rdc"         "make -C '${ROOT_DIR}' spyglass-rdc-gate"
run_stage "vc_formal"            "make -C '${ROOT_DIR}' vc-formal-gate"
run_stage "xprop_random_init"    "make -C '${ROOT_DIR}' xprop-gate"
run_stage "ddr_dfi_protocol"     "make -C '${ROOT_DIR}' ddr-dfi-protocol-gate"
run_stage "ddr4_jedec_timing"    "make -C '${ROOT_DIR}' ddr4-jedec-timing-gate"
run_stage "ddr4_ecc_inject"      "make -C '${ROOT_DIR}' ddr4-ecc-inject-gate"
run_stage "ddr4_memtest"         "make -C '${ROOT_DIR}' ddr4-memtest-gate"
run_stage "ras_fault_injection"  "make -C '${ROOT_DIR}' ras-fault-injection-gate"
run_stage "ejtag_debug"          "make -C '${ROOT_DIR}' ejtag-debug-gate"
run_stage "clk_rst_lp"           "make -C '${ROOT_DIR}' clk-rst-lp-gate"
run_stage "axi_checker_selftest" "make -C '${ROOT_DIR}' axi-checker-selftest-gate"
run_stage "vplan_traceability"   "make -C '${ROOT_DIR}' vplan-traceability-gate"
run_stage "perf_stream_memcpy"   "make -C '${ROOT_DIR}' perf-stream-memcpy-gate"
run_stage "isa_compliance_cosim" "SEEDS='${ISG_SEEDS}' INSN_COUNT='${ISG_INSN_COUNT}' make -C '${ROOT_DIR}' isa-compliance-cosim-gate"

for seed in ${UVM_SEEDS}; do
    run_stage "uvm_ral_seed_${seed}" \
        "make -C '${ROOT_DIR}' firmware FW_NAME=apb_bit_sweep_idle && FW_HEX='${ROOT_DIR}/build/firmware/apb_bit_sweep_idle/firmware.hex' TESTNAME=soc_ral_bit_bash_test SEED=${seed} RUN_DIR='${RUN_DIR}/uvm_ral_s${seed}' bash '${ROOT_DIR}/tb/uvm_tb/run_uvm.sh'"
done

python3 - "${RESULTS_TSV}" "${RUN_DIR}/summary.json" "${RUN_DIR}/dashboard.md" "${ROOT_DIR}" <<'PY'
import datetime, json, subprocess, sys

tsv_path, json_path, md_path, root_dir = sys.argv[1:5]
sha = subprocess.check_output(["git", "-C", root_dir, "rev-parse", "--short", "HEAD"], text=True).strip()
branch = subprocess.check_output(["git", "-C", root_dir, "branch", "--show-current"], text=True).strip()

rows = []
for line in open(tsv_path):
    parts = line.rstrip("\n").split("\t")
    if len(parts) == 4:
        rows.append({"stage": parts[0], "status": parts[1], "duration_s": int(parts[2]), "cmd": parts[3]})

passed = sum(1 for r in rows if r["status"] in ("PASS", "DRY_RUN"))
failed = sum(1 for r in rows if r["status"] == "FAIL")

summary = {
    "timestamp_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "branch": branch,
    "commit": sha,
    "total_stages": len(rows),
    "passed": passed,
    "failed": failed,
    "stages": rows,
}
open(json_path, "w").write(json.dumps(summary, indent=2) + "\n")

md = [
    "# Nightly Frontend Regression Dashboard",
    "",
    f"- **Branch / Commit**: `{branch}` @ `{sha}`",
    f"- **Timestamp (UTC)**: `{summary['timestamp_utc']}`",
    f"- **Result**: `{passed}/{len(rows)}` passed, `{failed}` failed",
    "",
    "| Stage | Status | Duration (s) |",
    "|---|---|---:|",
]
for r in rows:
    md.append(f"| `{r['stage']}` | **{r['status']}** | {r['duration_s']} |")
open(md_path, "w").write("\n".join(md) + "\n")
print(f"Nightly dashboard written: {md_path} ({passed}/{len(rows)} passed, {failed} failed)")
PY

exit "${overall_rc}"
