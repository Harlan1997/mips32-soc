#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/unit_tb/jtag_cdc_sweep"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

mkdir -p "${RUN_ROOT}"
cd "${RUN_ROOT}"

vcs -full64 -sverilog +v2k -timescale=1ns/1ps \
    "${ROOT_DIR}/rtl/clock/reset_sync.v" \
    "${ROOT_DIR}/rtl/clock/sync_2ff.v" \
    "${ROOT_DIR}/rtl/perips/jtag_debug_top.v" \
    "${ROOT_DIR}/rtl/soc_debug_subsystem.v" \
    "${ROOT_DIR}/tb/unit/jtag/tb_jtag_cdc_sweep.sv" \
    -o "${RUN_ROOT}/simv"

# Matrix: "<label> <clk_half_ps> <tck_half_ps> <tck_phase_ps> <axi_max_lat> <seed>"
CASES=(
    "ratio_10to1_ph0      5000 50000    0  8 1"
    "ratio_10to1_ph2500   5000 50000 2500  8 2"
    "ratio_10to1_ph5000   5000 50000 5000  8 3"
    "ratio_10to1_ph7500   5000 50000 7500  8 4"
    "ratio_7to3_ph0       5000 11667    0  6 5"
    "ratio_7to3_ph3333    5000 11667 3333  6 6"
    "ratio_7to3_ph6667    5000 11667 6667  6 7"
    "ratio_13to5_ph0      5000 13000    0 10 8"
    "ratio_13to5_ph4000   5000 13000 4000 10 9"
    "ratio_3to1_ph0       5000 15000    0  8 10"
    "ratio_3to1_ph5000    5000 15000 5000  8 11"
    "ratio_2p1to1_ph0     5000 10500    0  4 12"
    "ratio_2p1to1_ph1000  5000 10500 1000  4 13"
    "ratio_2p1to1_ph5000  5000 10500 5000  4 14"
    "ratio_2p1to1_ph9000  5000 10500 9000  4 15"
)

PASS_COUNT=0
TOTAL=${#CASES[@]}
for entry in "${CASES[@]}"; do
    read -r label clk_h tck_h phase lat seed <<< "${entry}"
    echo "--- JTAG CDC Sweep: ${label} (clk_half=${clk_h}ps tck_half=${tck_h}ps phase=${phase}ps lat=${lat}) ---"
    "${RUN_ROOT}/simv" -no_save \
        +CLK_HALF_PS="${clk_h}" \
        +TCK_HALF_PS="${tck_h}" \
        +TCK_PHASE_PS="${phase}" \
        +AXI_MAX_LAT="${lat}" \
        +SEED="${seed}" \
        +NUM_TXNS=16 | tee "${RUN_ROOT}/${label}.log"
    if ! grep -q "REGRESSION_TEST_SUCCESS jtag_cdc_sweep" "${RUN_ROOT}/${label}.log"; then
        echo "ERROR: ${label} failed" >&2
        exit 1
    fi
    PASS_COUNT=$((PASS_COUNT + 1))
done

echo "======================================================================"
echo " JTAG CDC Dynamic Sweep Gate Passed (${PASS_COUNT}/${TOTAL})"
echo "======================================================================"
