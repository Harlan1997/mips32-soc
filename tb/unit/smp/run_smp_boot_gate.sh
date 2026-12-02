#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/smp_boot"}

mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

cat > "${RUN_DIR}/cov.cfg" <<'EOF'
+tree tb_apb_smp_ctrl.dut
EOF

vcs -full64 -sverilog -timescale=1ns/1ps \
    -cm line+cond+fsm+branch+tgl -cm_instr strict_check -cm_hier "${RUN_DIR}/cov.cfg" -cm_dir "${RUN_DIR}/simv.vdb" \
    "${ROOT_DIR}/rtl/perips/apb_smp_ctrl.v" \
    "${SCRIPT_DIR}/tb_apb_smp_ctrl.sv" \
    -o "${RUN_DIR}/simv" > "${RUN_DIR}/compile.log" 2>&1

"${RUN_DIR}/simv" -cm line+cond+fsm+branch+tgl -cm_dir "${RUN_DIR}/simv.vdb" > "${RUN_DIR}/sim.log" 2>&1
cat "${RUN_DIR}/sim.log"
grep -q "SMP_BOOT_GATE_PASS" "${RUN_DIR}/sim.log"
echo "smp-boot-gate: PASS"
