#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/ddr4ip/signoff/cdc"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load spyglass

mkdir -p "${RUN_ROOT}/tmp"
rm -f "${RUN_ROOT}"/*_summary.rpt "${RUN_ROOT}"/*_moresimple.rpt
export ROOT_DIR RUN_ROOT
export TMPDIR="${RUN_ROOT}/tmp"
export SPYGLASS_TMPDIR="${RUN_ROOT}/tmp"
cd "${RUN_ROOT}"

GOALS=(
    "cdc/cdc_setup_check:cdc_setup_check"
    "cdc/cdc_verify_struct:cdc_verify_struct"
    "cdc/cdc_verify:cdc_verify"
    "rdc/rdc_verify_struct:rdc_verify_struct"
)

for entry in "${GOALS[@]}"; do
    goal="${entry%%:*}"
    prefix="${entry##*:}"
    echo "=== Running SpyGlass Goal: ${goal} ==="
    CDC_GOAL="${goal}" CDC_RPT_PREFIX="${prefix}" \
        sg_shell -tcl "${SCRIPT_DIR}/ddr4ip_cdc.tcl" </dev/null | tee "${RUN_ROOT}/sg_${prefix}.log"
done

FAIL=0
for entry in "${GOALS[@]}"; do
    goal="${entry%%:*}"
    prefix="${entry##*:}"
    rpt="${RUN_ROOT}/${prefix}_summary.rpt"
    echo "=== SpyGlass Summary (${goal}) ==="
    if [ ! -f "${rpt}" ]; then
        echo "ERROR: missing ${rpt}" >&2
        FAIL=1
        continue
    fi
    cat "${rpt}"
    if grep -Eq '^(FATAL|ERROR|WARNING)[[:space:]]' "${rpt}"; then
        echo "ERROR: SpyGlass ${goal} reported FATAL/ERROR/WARNING in ${rpt}" >&2
        grep -E '^(FATAL|ERROR|WARNING)[[:space:]]' "${rpt}" >&2
        FAIL=1
    fi
done

exit "${FAIL}"
