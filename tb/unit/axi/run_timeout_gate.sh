#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/axi_timeout_guard"}

mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

vcs -full64 -sverilog -timescale=1ns/1ps \
    "${ROOT_DIR}/rtl/axi/axi_timeout_guard.v" \
    "${SCRIPT_DIR}/tb_axi_timeout_guard.sv" \
    -o "${RUN_DIR}/simv" > "${RUN_DIR}/compile.log" 2>&1

"${RUN_DIR}/simv" > "${RUN_DIR}/sim.log" 2>&1
cat "${RUN_DIR}/sim.log"
grep -q "AXI_TIMEOUT_GUARD_PASS" "${RUN_DIR}/sim.log"
echo "axi-timeout-gate: PASS"
