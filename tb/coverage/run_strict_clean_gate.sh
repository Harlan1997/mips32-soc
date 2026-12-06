#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/coverage/strict_clean"}
# UVM exclusions are refined from the merged current-contract database.  Using
# the phase2-only VDB here makes every merged-module checksum look stale.
UVM_VDB=${UVM_VDB:-"${ROOT_DIR}/build/signoff/current_contract/coverage/merged.vdb"}
if [ ! -d "$UVM_VDB" ] && [ -d "${ROOT_DIR}/build/verify_commercial_cov/uvm_blk_commercial.vdb" ]; then
  UVM_VDB="${ROOT_DIR}/build/verify_commercial_cov/uvm_blk_commercial.vdb"
fi
PRODUCT_VDB=${PRODUCT_VDB:-"${ROOT_DIR}/build/signoff/current_contract/phase3_complete/cpu_cp0_gate/simv.vdb"}
if [ ! -d "$PRODUCT_VDB" ] && [ -d "${ROOT_DIR}/build/soc_test/cpu_cp0_gate/simv.vdb" ]; then
  PRODUCT_VDB="${ROOT_DIR}/build/soc_test/cpu_cp0_gate/simv.vdb"
fi
mkdir -p "${RUN_DIR}"

source /etc/profile.d/modules.sh
module load vcs

for vdb in "$UVM_VDB" "$PRODUCT_VDB"; do
  if [ ! -d "$vdb" ]; then
    echo "ERROR: missing VDB: $vdb" >&2
    exit 1
  fi
done

python3 "${ROOT_DIR}/tb/coverage/audit_exclusions.py" > "${RUN_DIR}/exclusion_audit.log"

run_urg_clean() {
  local name=$1
  local vdb=$2
  local report="${RUN_DIR}/${name}_urgReport"
  local log="${RUN_DIR}/${name}_urg.log"
  local dump_dir="${RUN_DIR}/${name}_strict_exclusions"
  local elfilelist
  rm -rf -- "$report"
  elfilelist=$(python3 "${ROOT_DIR}/tb/coverage/dump_strict_exclusions.py" \
      "$vdb" "$dump_dir" "$name")
  urg -dir "$vdb" \
      -elfilelist "$elfilelist" \
      -excl_strict -format text -report "$report" -log "$log"
  if grep -Eqi 'warning-|invalid|checksum mismatch|illegal exclusion|unknown module|excluded item does not exist|stale|VCM-HFUFR|no source' "$log"; then
    echo "ERROR: strict URG metadata warning in $log" >&2
    return 1
  fi
  test -s "${report}/dashboard.txt"
}

run_urg_clean uvm "$UVM_VDB"
run_urg_clean product "$PRODUCT_VDB"

if [ -n "${COMPILE_LOG:-}" ] && grep -Eqi 'VCM-HFUFR|Warning-\[VCM' "$COMPILE_LOG"; then
  echo "ERROR: coverage compile hierarchy warning in ${COMPILE_LOG}" >&2
  exit 1
fi

echo "REGRESSION_TEST_SUCCESS coverage_strict_clean"
