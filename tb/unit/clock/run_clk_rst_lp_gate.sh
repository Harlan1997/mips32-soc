#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/unit_tb/clk_rst_lp"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

mkdir -p "${RUN_ROOT}"
cd "${RUN_ROOT}"

vcs -full64 -sverilog -timescale=1ns/1ps \
    -top tb_soc_clk_rst_lp \
    "${ROOT_DIR}/rtl/clock/pll_wrapper.v" \
    "${ROOT_DIR}/rtl/clock/reset_agg.v" \
    "${ROOT_DIR}/rtl/clock/reset_sync.v" \
    "${ROOT_DIR}/rtl/clock/clkgate_icg.v" \
    "${ROOT_DIR}/rtl/clock/sync_2ff.v" \
    "${ROOT_DIR}/rtl/clock/gray_counter.v" \
    "${ROOT_DIR}/rtl/clock/async_fifo.v" \
    "${ROOT_DIR}/rtl/clock/pulse_sync.v" \
    "${ROOT_DIR}/rtl/clock/handshake_sync.v" \
    "${ROOT_DIR}/rtl/clock/soc_clk_rst_ctrl.v" \
    "${SCRIPT_DIR}/tb_soc_clk_rst_lp.sv" \
    -o "${RUN_ROOT}/simv" -l compile.log

"${RUN_ROOT}/simv" -l sim.log
grep -q "REGRESSION_TEST_SUCCESS clk_rst_lp" sim.log
echo "Multi-Clock / ICG / Reset-Agg Gate: PASS"
