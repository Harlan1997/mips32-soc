#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/isa_ref/dual_core_smp_diff"}
FW_DIR=${FW_DIR:-"${ROOT_DIR}/build/firmware/dual_core_smp_diff"}
QEMU_SRC=${QEMU_SRC:-"/data/disk/tmp/mips32-soc/qemu-9.2.0"}
QEMU_BUILD=${QEMU_BUILD:-"${QEMU_SRC}/build-mipsel-softmmu"}
QEMU_BIN="${QEMU_BUILD}/qemu-system-mipsel"
PLUGIN_SO="${RUN_DIR}/libqemu_dual_core_plugin.so"

mkdir -p "${RUN_DIR}"

# 1. Build dual_core_smp_diff firmware
make -C "${ROOT_DIR}/tb/soc_test/fw" \
    FW_NAME=dual_core_smp_diff \
    OUT_DIR="${FW_DIR}" \
    FW_BASE=firmware \
    all

# 2. Ensure QEMU mips32-soc-ref (-smp 2) is built and compile dual-core TCG plugin
QEMU_SRC="${QEMU_SRC}" QEMU_BUILD="${QEMU_BUILD}" QEMU_BUILD_JOBS=4 \
    bash "${ROOT_DIR}/scripts/qemu/build_mips32_soc_ref.sh"

gcc -O2 -shared -fPIC \
    -I"${QEMU_SRC}/include/qemu" \
    $(pkg-config --cflags glib-2.0) \
    "${ROOT_DIR}/tb/isa_ref/qemu_dual_core_plugin.c" \
    -o "${PLUGIN_SO}"

# 3. Run real Dual-Core MESI RTL simulation capturing BOTH Core 0 and Core 1 retire traces
RTL_C0="${RUN_DIR}/rtl_c0.jsonl"
RTL_C1="${RUN_DIR}/rtl_c1.jsonl"
rm -f "${RTL_C0}" "${RTL_C1}"

FW_HEX="${FW_DIR}/firmware.hex" \
RUN_DIR="${RUN_DIR}/rtl_sim" \
SKIP_COVERAGE=1 \
VCS_EXTRA_ARGS="+define+SOC_ENABLE_DUAL_CORE +define+SOC_GATEWAY_PERIPHS_ENABLE ${ROOT_DIR}/tb/uvm_tb/checkers/axi_protocol_checker.sv" \
SIM_EXTRA_ARGS="+DUAL_CORE_TRACE_C0=${RTL_C0} +DUAL_CORE_TRACE_C1=${RTL_C1}" \
"${ROOT_DIR}/tb/soc_test/run.sh"

grep -q "DUAL_CORE_EBASE_CPUNUM core0=0 core1=1" "${RUN_DIR}/rtl_sim/sim.log"
grep -q "DUAL_CORE_SMP_DIFF_PASS" "${RUN_DIR}/rtl_sim/sim.log"
grep -q "SCU_MESI_TELEMETRY_PASS" "${RUN_DIR}/rtl_sim/sim.log"
grep -q "FULL_SOC_AXI_CHECKERS_PASS" "${RUN_DIR}/rtl_sim/sim.log"
grep -q "REGRESSION_TEST_SUCCESS" "${RUN_DIR}/rtl_sim/sim.log"

# 4. Run Dual-Core QEMU (-M mips32-soc-ref -smp 2) capturing BOTH CPU 0 and CPU 1 traces
QEMU_C0="${RUN_DIR}/qemu_c0.jsonl"
QEMU_C1="${RUN_DIR}/qemu_c1.jsonl"
QEMU_UART="${RUN_DIR}/qemu_uart.log"
rm -f "${QEMU_C0}" "${QEMU_C1}" "${QEMU_UART}"

timeout 60s "${QEMU_BIN}" \
    -M mips32-soc-ref,rtl-cp0-identity=on \
    -smp 2 \
    -accel tcg,thread=single \
    -nographic -monitor none \
    -serial "file:${QEMU_UART}" \
    -kernel "${FW_DIR}/firmware.elf" \
    -plugin "${PLUGIN_SO},out_c0=${QEMU_C0},out_c1=${QEMU_C1},max_records=500000" \
    > "${RUN_DIR}/qemu.stdout.log" 2> "${RUN_DIR}/qemu.stderr.log"

cat "${RUN_DIR}/qemu.stdout.log"
grep -q "DUAL_CORE_SMP_DIFF_PASS" "${RUN_DIR}/qemu.stdout.log"

# 5. Strictly compare Core 0 (RTL vs QEMU) and Core 1 (RTL vs QEMU)
python3 "${ROOT_DIR}/tb/isa_ref/compare_dual_core_smp_traces.py" \
    "${RTL_C0}" "${RTL_C1}" "${QEMU_C0}" "${QEMU_C1}"

echo "dual-core-smp-diff-gate: PASS"
