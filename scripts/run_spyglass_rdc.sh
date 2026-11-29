#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/spyglass/rdc"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load spyglass

mkdir -p "${RUN_ROOT}"
export ROOT_DIR RUN_ROOT
cd "${RUN_ROOT}"

CDC_GOAL="rdc/rdc_verify_struct" CDC_RPT_PREFIX="rdc" \
    sg_shell -tcl "${ROOT_DIR}/tb/cdc/spyglass_cdc.tcl" </dev/null | tee "${RUN_ROOT}/sg_rdc.log"

echo "=== SpyGlass RDC Structural Summary (rdc/rdc_verify_struct) ==="
if [ ! -f "${RUN_ROOT}/rdc_summary.rpt" ]; then
    echo "ERROR: missing ${RUN_ROOT}/rdc_summary.rpt" >&2
    exit 1
fi
cat "${RUN_ROOT}/rdc_summary.rpt"

if grep -Eq '^(FATAL|ERROR)[[:space:]]' "${RUN_ROOT}/rdc_summary.rpt"; then
    echo "ERROR: SpyGlass RDC reported FATAL/ERROR in ${RUN_ROOT}/rdc_summary.rpt" >&2
    grep -E '^(FATAL|ERROR)[[:space:]]' "${RUN_ROOT}/rdc_summary.rpt" >&2
    exit 1
fi
