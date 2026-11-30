#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/async_bridges"}

mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

vcs -full64 -sverilog -timescale=1ns/1ps \
    "${ROOT_DIR}/rtl/clock/gray_counter.v" \
    "${ROOT_DIR}/rtl/clock/sync_2ff.v" \
    "${ROOT_DIR}/rtl/clock/async_fifo.v" \
    "${ROOT_DIR}/rtl/clock/axi_async_bridge.v" \
    "${ROOT_DIR}/rtl/clock/apb_async_bridge.v" \
    "${ROOT_DIR}/rtl/clock/qchannel_ctrl.v" \
    "${ROOT_DIR}/tb/uvm_tb/checkers/axi_protocol_checker.sv" \
    "${SCRIPT_DIR}/tb_async_bridges.sv" \
    -o "${RUN_DIR}/simv" > "${RUN_DIR}/compile.log" 2>&1

"${RUN_DIR}/simv" > "${RUN_DIR}/sim.log" 2>&1
cat "${RUN_DIR}/sim.log"
grep -q "ASYNC_BRIDGES_PASS" "${RUN_DIR}/sim.log"
echo "async-bridge-gate: PASS"
