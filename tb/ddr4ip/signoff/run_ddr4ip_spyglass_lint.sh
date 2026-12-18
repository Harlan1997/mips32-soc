#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/ddr4ip/signoff/lint"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load spyglass

mkdir -p "${RUN_ROOT}"
export ROOT_DIR RUN_ROOT
cd "${RUN_ROOT}"

sg_shell -tcl "${SCRIPT_DIR}/ddr4ip_lint.tcl" </dev/null | tee "${RUN_ROOT}/sg_lint.log"

echo "=== SpyGlass Lint Summary (ddr4_subsys_top) ==="
if [ ! -f "${RUN_ROOT}/lint_summary.rpt" ]; then
    echo "ERROR: missing ${RUN_ROOT}/lint_summary.rpt" >&2
    exit 1
fi
cat "${RUN_ROOT}/lint_summary.rpt"

if grep -Eq '^(FATAL|ERROR)[[:space:]]' "${RUN_ROOT}/lint_summary.rpt"; then
    echo "ERROR: SpyGlass Lint reported FATAL/ERROR in ${RUN_ROOT}/lint_summary.rpt" >&2
    grep -E '^(FATAL|ERROR)[[:space:]]' "${RUN_ROOT}/lint_summary.rpt" >&2
    exit 1
fi
