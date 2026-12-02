#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/i2c_master"}

mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

cat > "${RUN_DIR}/cov.cfg" <<'EOF'
+tree tb_apb_i2c_master.dut
EOF

vcs -full64 -sverilog -timescale=1ns/1ps \
    -cm line+cond+fsm+branch+tgl -cm_instr strict_check -cm_hier "${RUN_DIR}/cov.cfg" -cm_dir "${RUN_DIR}/simv.vdb" \
    "${ROOT_DIR}/rtl/perips/apb_i2c_master.v" \
    "${SCRIPT_DIR}/tb_apb_i2c_master.sv" \
    -o "${RUN_DIR}/simv" > "${RUN_DIR}/compile.log" 2>&1

"${RUN_DIR}/simv" -cm line+cond+fsm+branch+tgl -cm_dir "${RUN_DIR}/simv.vdb" > "${RUN_DIR}/sim.log" 2>&1
cat "${RUN_DIR}/sim.log"
grep -q "I2C_UNIT_GATE_PASS" "${RUN_DIR}/sim.log"
echo "i2c-unit-gate: PASS"
