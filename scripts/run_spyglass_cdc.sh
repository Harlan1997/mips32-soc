#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/spyglass/cdc"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load spyglass

mkdir -p "${RUN_ROOT}"
export ROOT_DIR RUN_ROOT
cd "${RUN_ROOT}"

CDC_GOAL="cdc/cdc_verify_struct" CDC_RPT_PREFIX="cdc" \
    sg_shell -tcl "${ROOT_DIR}/tb/cdc/spyglass_cdc.tcl" </dev/null | tee "${RUN_ROOT}/sg_cdc.log"

CDC_GOAL="cdc/cdc_verify" CDC_RPT_PREFIX="cdc_verify" \
    sg_shell -tcl "${ROOT_DIR}/tb/cdc/spyglass_cdc.tcl" </dev/null | tee "${RUN_ROOT}/sg_cdc_verify.log"

echo "=== SpyGlass CDC Structural Summary (cdc/cdc_verify_struct) ==="
if [ ! -f "${RUN_ROOT}/cdc_summary.rpt" ]; then
    echo "ERROR: missing ${RUN_ROOT}/cdc_summary.rpt" >&2
    exit 1
fi
cat "${RUN_ROOT}/cdc_summary.rpt"

echo "=== SpyGlass CDC Functional Summary (cdc/cdc_verify) ==="
if [ ! -f "${RUN_ROOT}/cdc_verify_summary.rpt" ]; then
    echo "ERROR: missing ${RUN_ROOT}/cdc_verify_summary.rpt" >&2
    exit 1
fi
cat "${RUN_ROOT}/cdc_verify_summary.rpt"

for rpt in "${RUN_ROOT}/cdc_summary.rpt" "${RUN_ROOT}/cdc_verify_summary.rpt"; do
    if grep -Eq '^(FATAL|ERROR)[[:space:]]' "${rpt}"; then
        echo "ERROR: SpyGlass CDC reported FATAL/ERROR in ${rpt}" >&2
        grep -E '^(FATAL|ERROR)[[:space:]]' "${rpt}" >&2
        exit 1
    fi
done
