#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/eth_mac"}

mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

cat > "${RUN_DIR}/cov.cfg" <<'EOF'
+tree tb_eth_mac_top.dut
EOF

vcs -full64 -sverilog -timescale=1ns/1ps \
    -cm line+cond+fsm+branch+tgl -cm_instr strict_check -cm_hier "${RUN_DIR}/cov.cfg" -cm_dir "${RUN_DIR}/simv.vdb" \
    "${ROOT_DIR}/rtl/clock/gray_counter.v" \
    "${ROOT_DIR}/rtl/clock/sync_2ff.v" \
    "${ROOT_DIR}/rtl/clock/async_fifo.v" \
    "${ROOT_DIR}/rtl/perips/eth_mac/eth_mac_top.v" \
    "${ROOT_DIR}/tb/uvm_tb/checkers/axi_protocol_checker.sv" \
    "${SCRIPT_DIR}/tb_eth_mac_top.sv" \
    -o "${RUN_DIR}/simv" > "${RUN_DIR}/compile.log" 2>&1

"${RUN_DIR}/simv" -cm line+cond+fsm+branch+tgl -cm_dir "${RUN_DIR}/simv.vdb" > "${RUN_DIR}/sim.log" 2>&1
cat "${RUN_DIR}/sim.log"
grep -q "ETH_LOOPBACK_GATE_PASS" "${RUN_DIR}/sim.log"
echo "eth-loopback-gate: PASS"
