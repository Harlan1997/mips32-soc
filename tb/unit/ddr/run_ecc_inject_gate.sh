#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/unit_tb/ddr4_ecc_inject"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

mkdir -p "${RUN_ROOT}"
cd "${RUN_ROOT}"

vcs -full64 -sverilog -timescale=1ns/1ps \
    -top tb_ddr4_ecc_inject \
    +incdir+"${ROOT_DIR}/rtl/include" \
    "${ROOT_DIR}/rtl/perips/ecc_secded_32.v" \
    "${ROOT_DIR}/rtl/perips/ddr4_backing_mem_behavioral.v" \
    "${ROOT_DIR}/rtl/perips/axi_ddr4_controller.v" \
    "${ROOT_DIR}/rtl/ddr/axi_ddr4_dfi_controller.v" \
    "${ROOT_DIR}/rtl/ddr/ddr4_phy_wrapper.v" \
    "${ROOT_DIR}/rtl/ddr/ddr4_cmd_scheduler.v" \
    "${ROOT_DIR}/rtl/ddr/ddr_subsys_wrapper.v" \
    "${ROOT_DIR}/tb/models/dfi_phy_stub.sv" \
    "${SCRIPT_DIR}/tb_ddr4_ecc_inject.sv" \
    -o "${RUN_ROOT}/simv" -l compile.log

"${RUN_ROOT}/simv" -l sim.log
grep -q "REGRESSION_TEST_SUCCESS ddr4_ecc_inject" sim.log
echo "DDR4 ECC/RAS Inject Gate: PASS"
