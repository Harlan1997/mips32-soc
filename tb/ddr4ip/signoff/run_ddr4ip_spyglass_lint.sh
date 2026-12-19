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

mkdir -p "${RUN_ROOT}/tmp"
rm -f "${RUN_ROOT}/lint_summary.rpt" "${RUN_ROOT}/lint_moresimple.rpt"
export ROOT_DIR RUN_ROOT
export TMPDIR="${RUN_ROOT}/tmp"
export SPYGLASS_TMPDIR="${RUN_ROOT}/tmp"
cd "${RUN_ROOT}"

sg_shell -tcl "${SCRIPT_DIR}/ddr4ip_lint.tcl" </dev/null | tee "${RUN_ROOT}/sg_lint.log"

echo "=== SpyGlass Lint Summary (ddr4_subsys_top) ==="
if [ ! -f "${RUN_ROOT}/lint_summary.rpt" ]; then
    echo "ERROR: missing ${RUN_ROOT}/lint_summary.rpt" >&2
    exit 1
fi
cat "${RUN_ROOT}/lint_summary.rpt"

if grep -Eq '^(FATAL|ERROR|WARNING)[[:space:]]' "${RUN_ROOT}/lint_summary.rpt"; then
    echo "ERROR: SpyGlass Lint reported FATAL/ERROR/WARNING in ${RUN_ROOT}/lint_summary.rpt" >&2
    grep -E '^(FATAL|ERROR|WARNING)[[:space:]]' "${RUN_ROOT}/lint_summary.rpt" >&2
    exit 1
fi
