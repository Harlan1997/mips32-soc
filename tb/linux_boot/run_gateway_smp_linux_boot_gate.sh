#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
SMP_BUILD_DIR=${SMP_BUILD_DIR:-"${ROOT_DIR}/build/linux_boot/gateway_smp"}
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/linux_boot/gateway_smp_rtl_boot"}
RTL_CYCLE_LIMIT=${RTL_CYCLE_LIMIT:-100000000}
SKIP_COVERAGE=${SKIP_COVERAGE:-1}
LINUX_TERMINAL_STOP=${LINUX_TERMINAL_STOP:-1}
HOST_TIMEOUT=${HOST_TIMEOUT:-3600s}

if [[ ! -s "${SMP_BUILD_DIR}/kernel/vmlinux" || ! -s "${SMP_BUILD_DIR}/mips32_soc_gateway_smp.dtb" ]]; then
    "${SCRIPT_DIR}/build_gateway_smp_linux.sh"
fi

# Note: skip full kernel rebuild inside run_rtl_linux_progress_gate by supplying KERNEL + DTB
BOOTROM_SOURCE="${SCRIPT_DIR}/rtl_bootrom_smp.S" \
DTB_SOURCE="${SCRIPT_DIR}/mips32_soc_gateway_smp.dts" \
KERNEL="${SMP_BUILD_DIR}/kernel/vmlinux" \
DTB="${SMP_BUILD_DIR}/mips32_soc_gateway_smp.dtb" \
DTC="${SMP_BUILD_DIR}/kernel/scripts/dtc/dtc" \
RUN_DIR="${RUN_DIR}" \
RTL_CYCLE_LIMIT="${RTL_CYCLE_LIMIT}" \
SKIP_COVERAGE="${SKIP_COVERAGE}" \
LINUX_TERMINAL_STOP="${LINUX_TERMINAL_STOP}" \
HOST_TIMEOUT="${HOST_TIMEOUT}" \
LINUX_VCS_EXTRA_ARGS="+define+SOC_ENABLE_DUAL_CORE=1 +define+SOC_GATEWAY_PERIPHS_ENABLE=1 +define+SOC_FAST_SIM ${ROOT_DIR}/tb/uvm_tb/checkers/axi_protocol_checker.sv" \
"${SCRIPT_DIR}/run_rtl_linux_progress_gate.sh"

UART_LOG="${RUN_DIR}/sim/uart.transcript"
SIM_LOG="${RUN_DIR}/sim/sim.log"
if [[ "${LINUX_TERMINAL_STOP}" == "1" ]]; then
    for marker in \
        "smp: Brought up 1 node, 2 CPUs" \
        "MIPS32_SOC_SMP_ONLINE_0_1_PASS" \
        "MIPS32_SOC_SMP_AFFINITY_MIGRATE_PASS" \
        "MIPS32_SOC_GATEWAY_I2C_PASS" \
        "MIPS32_SOC_GATEWAY_ETH_NET_PASS" \
        "MIPS32_SOC_GATEWAY_SMP_USERSPACE_PASS" \
        "MIPS32_SOC_LINUX_TERMINAL"; do
        grep -q "${marker}" "${UART_LOG}" || {
            echo "Gateway SMP Linux gate: missing marker '${marker}' in ${UART_LOG}" >&2
            exit 1
        }
    done
    grep -q "SCU_MESI_TELEMETRY_PASS" "${SIM_LOG}" || {
        echo "Gateway SMP Linux gate: missing SCU_MESI_TELEMETRY_PASS" >&2
        exit 1
    }
    grep -q "FULL_SOC_AXI_CHECKERS_PASS" "${SIM_LOG}" || {
        echo "Gateway SMP Linux gate: missing FULL_SOC_AXI_CHECKERS_PASS" >&2
        exit 1
    }
    if grep -Eq "Kernel panic|Oops:|BUG:|MIPS32_SOC_LINUX_GATEWAY_SMP_FAILURE" "${UART_LOG}"; then
        echo "Gateway SMP Linux gate: fatal kernel/userspace error detected in ${UART_LOG}" >&2
        exit 1
    fi
    echo "GATEWAY_SMP_LINUX_USERSPACE_GATE_PASS"
fi
