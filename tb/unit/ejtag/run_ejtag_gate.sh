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

mkdir -p "${RUN_ROOT}/unit" "${RUN_ROOT}/soc_e2e"

echo "=== [1/2] EJTAG 4.10 Unit Verification (8/8 scenarios) ==="
(
    cd "${RUN_ROOT}/unit"
    vcs -full64 -sverilog -timescale=1ns/1ps \
        -top tb_mips_ejtag_unit \
        +incdir+"${ROOT_DIR}/rtl/include" \
        "${ROOT_DIR}/rtl/cpu/mips_ejtag_unit.v" \
        "${SCRIPT_DIR}/tb_mips_ejtag_unit.sv" \
        -o "${RUN_ROOT}/unit/simv" -l compile.log
    "${RUN_ROOT}/unit/simv" -l sim.log
    grep -q "REGRESSION_TEST_SUCCESS ejtag_debug" sim.log
)
echo "PASS [1/2]: mips_ejtag_unit (8/8 scenarios)"

echo "=== [2/2] Full-SoC CPU EJTAG End-to-End Firmware (SDBBP -> Debug Handler -> SSt/DSS -> DERET) ==="
make -C "${ROOT_DIR}" firmware FW_NAME=ejtag_debug_e2e
FW_HEX="${ROOT_DIR}/build/firmware/ejtag_debug_e2e/firmware.hex" \
    RUN_DIR="${RUN_ROOT}/soc_e2e" \
    VCS_EXTRA_ARGS="+define+SOC_EJTAG_ENABLE=1" \
    bash "${ROOT_DIR}/tb/soc_test/run.sh" | tee "${RUN_ROOT}/soc_e2e/run.log"

if grep -q "ejtag_debug_e2e: FAIL" "${RUN_ROOT}/soc_e2e/sim_runtime.log"; then
    echo "FAIL: ejtag_debug_e2e reported failure" >&2
    exit 1
fi
grep -q "^REGRESSION_TEST_SUCCESS$" "${RUN_ROOT}/soc_e2e/sim_runtime.log"
echo "EJTAG 4.10 Debug Architecture Gate (Unit 8/8 + Full-SoC CPU E2E): PASS"
