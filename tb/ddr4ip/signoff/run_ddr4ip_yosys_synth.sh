#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/ddr4ip/signoff/yosys"}

if [ -f /etc/profile.d/modules.sh ]; then
    source /etc/profile.d/modules.sh
    if [ -d /tool/module ]; then
        module use /tool/module
    fi
    module load oss-cad-suite/2026-11-26 2>/dev/null || true
fi

if ! command -v yosys >/dev/null 2>&1; then
    echo "ERROR: yosys not found in PATH after loading oss-cad-suite/2026-11-26" >&2
    exit 1
fi

mkdir -p "${RUN_ROOT}"

RTL_FILES=(
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/"*.v
    "${ROOT_DIR}/rtl/ddr4ip/phy/"*.v
    "${ROOT_DIR}/rtl/ddr4ip/ddr4_subsys_top.v"
)

YOSYS_SCRIPT="${RUN_ROOT}/ddr4ip_synth.ys"
{
    printf 'read_verilog -DSYNTHESIS'
    for f in "${RTL_FILES[@]}"; do
        printf ' %q' "${f}"
    done
    printf '\n'
    cat <<'EOF'
hierarchy -check -top ddr4_subsys_top
proc
opt
fsm
opt
memory
opt
techmap
opt
stat
check -assert
EOF
} > "${YOSYS_SCRIPT}"

echo "=== Running Yosys Synthesis on ddr4_subsys_top ==="
yosys -s "${YOSYS_SCRIPT}" 2>&1 | tee "${RUN_ROOT}/yosys_synth.log"
