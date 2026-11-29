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

sg_shell -tcl "${ROOT_DIR}/tb/cdc/spyglass_cdc.tcl" </dev/null | tee "${RUN_ROOT}/sg_cdc.log"

echo "=== SpyGlass CDC Summary ==="
if [ -f "${RUN_ROOT}/cdc_summary.rpt" ]; then
    cat "${RUN_ROOT}/cdc_summary.rpt"
fi
