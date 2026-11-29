#!/usr/bin/env bash
# =============================================================================
# MIPS32 R2 Architectural Compliance + Multi-Seed QEMU Differential Gate (#6)
#
# 1. Builds & runs mips32_r2_compliance firmware on RTL (10 R2 architectural +
#    privileged CP0/exception groups).
# 2. Runs multi-seed constrained-random ISG vs QEMU architectural differential
#    comparison (configurable via SEEDS and INSN_COUNT for nightly long-run).
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/isa_compliance_cosim"}
SEEDS=${SEEDS:-"101 102 103 104 105"}
INSN_COUNT=${INSN_COUNT:-300}

mkdir -p "${RUN_DIR}/compliance_rtl"

echo "=== [1/2] MIPS32 R2 Architectural Compliance Suite (RTL) ==="
make -C "${ROOT_DIR}" firmware FW_NAME=mips32_r2_compliance
FW_HEX="${ROOT_DIR}/build/firmware/mips32_r2_compliance/firmware.hex" \
    RUN_DIR="${RUN_DIR}/compliance_rtl" \
    bash "${ROOT_DIR}/tb/soc_test/run.sh" | tee "${RUN_DIR}/compliance_rtl/run.log"

if ! grep -q "mips32_r2_compliance: REGRESSION_TEST_SUCCESS" "${RUN_DIR}/compliance_rtl/run.log"; then
    echo "FAIL: mips32_r2_compliance did not report REGRESSION_TEST_SUCCESS" >&2
    exit 1
fi
echo "PASS [1/2]: mips32_r2_compliance (10/10 MIPS32 R2 groups verified on RTL)"

echo "=== [2/2] Multi-Seed Constrained-Random ISG vs QEMU Differential Cosim ==="
SEEDS="${SEEDS}" INSN_COUNT="${INSN_COUNT}" \
    RUN_DIR="${RUN_DIR}/random_cosim" \
    bash "${ROOT_DIR}/tb/isa_ref/run_qemu_system_random_isa_differential_gate.sh"

echo "============================================================================="
echo "ISA_COMPLIANCE_COSIM_GATE_PASS (compliance=10/10, seeds='${SEEDS}', insn_count=${INSN_COUNT})"
echo "============================================================================="
