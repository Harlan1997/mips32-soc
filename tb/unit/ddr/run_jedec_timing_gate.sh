#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/unit_tb/ddr4_jedec_timing"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

mkdir -p "${RUN_ROOT}"
cd "${RUN_ROOT}"

vcs -full64 -sverilog -timescale=1ns/1ps \
    -top tb_ddr4_jedec_timing \
    +incdir+"${ROOT_DIR}/rtl/include" \
    "${ROOT_DIR}/rtl/perips/ecc_secded_32.v" \
    "${ROOT_DIR}/rtl/ddr/axi_ddr4_dfi_controller.v" \
    "${ROOT_DIR}/rtl/ddr/ddr4_phy_wrapper.v" \
    "${ROOT_DIR}/rtl/ddr/ddr4_cmd_scheduler.v" \
    "${ROOT_DIR}/rtl/ddr/ddr_subsys_wrapper.v" \
    "${ROOT_DIR}/tb/models/dfi_phy_stub.sv" \
    "${ROOT_DIR}/tb/models/ddr4_dram_behavioral.sv" \
    "${ROOT_DIR}/tb/sva/ddr4_dfi_jedec_checker.sv" \
    "${SCRIPT_DIR}/tb_ddr4_jedec_timing.sv" \
    -o "${RUN_ROOT}/simv" -l compile.log

"${RUN_ROOT}/simv" -l sim.log
grep -q "REGRESSION_TEST_SUCCESS ddr4_jedec_timing" sim.log
echo "DDR4 JEDEC Timing Gate: PASS"
