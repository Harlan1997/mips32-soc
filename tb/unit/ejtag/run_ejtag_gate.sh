#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/unit_tb/ejtag_debug"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

mkdir -p "${RUN_ROOT}"
cd "${RUN_ROOT}"

vcs -full64 -sverilog -timescale=1ns/1ps \
    -top tb_mips_ejtag_unit \
    +incdir+"${ROOT_DIR}/rtl/include" \
    "${ROOT_DIR}/rtl/cpu/mips_ejtag_unit.v" \
    "${SCRIPT_DIR}/tb_mips_ejtag_unit.sv" \
    -o "${RUN_ROOT}/simv" -l compile.log

"${RUN_ROOT}/simv" -l sim.log
grep -q "REGRESSION_TEST_SUCCESS ejtag_debug" sim.log
echo "EJTAG 4.10 Debug Architecture Gate: PASS"
