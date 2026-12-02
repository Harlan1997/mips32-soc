#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/soc_test/gateway_smp_soc_e2e"}
FW_DIR=${FW_DIR:-"${ROOT_DIR}/build/firmware/gateway_smp_soc_e2e"}
FW_HEX=${FW_HEX:-"${FW_DIR}/firmware.hex"}

make -C "${ROOT_DIR}/tb/soc_test/fw" FW_NAME=gateway_smp_soc_e2e OUT_DIR="${FW_DIR}" FW_BASE=firmware all

FW_HEX="${FW_HEX}" \
RUN_DIR="${RUN_DIR}" \
VCS_EXTRA_ARGS="+define+SOC_ENABLE_DUAL_CORE +define+SOC_GATEWAY_PERIPHS_ENABLE -cm_instr strict_check -cm_hier ${ROOT_DIR}/tb/coverage/cov_tb_mips_soc_clean.cfg ${ROOT_DIR}/tb/uvm_tb/checkers/axi_protocol_checker.sv" \
"${SCRIPT_DIR}/run.sh"

grep -q "DUAL_CORE_EBASE_CPUNUM core0=0 core1=1" "${RUN_DIR}/sim.log"
grep -q "DUAL_CORE_CORE1_ACTIVE" "${RUN_DIR}/sim.log"
grep -q "SCU_MESI_TELEMETRY_PASS" "${RUN_DIR}/sim.log"
grep -q "FULL_SOC_AXI_CHECKERS_PASS" "${RUN_DIR}/sim.log"
grep -q "REGRESSION_TEST_SUCCESS" "${RUN_DIR}/sim.log"
echo "gateway-smp-soc-e2e-gate: PASS"
