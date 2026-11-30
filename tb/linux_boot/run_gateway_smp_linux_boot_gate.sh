#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
SMP_BUILD_DIR=${SMP_BUILD_DIR:-"${ROOT_DIR}/build/linux_boot/gateway_smp"}
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/linux_boot/gateway_smp_rtl_boot"}
RTL_CYCLE_LIMIT=${RTL_CYCLE_LIMIT:-1500000}

if [[ ! -s "${SMP_BUILD_DIR}/kernel/vmlinux" || ! -s "${SMP_BUILD_DIR}/mips32_soc_gateway_smp.dtb" ]]; then
    "${SCRIPT_DIR}/build_gateway_smp_linux.sh"
fi

# Note: skip full kernel rebuild inside run_rtl_linux_progress_gate by supplying KERNEL_PATH + DTB
BOOTROM_SOURCE="${SCRIPT_DIR}/rtl_bootrom_smp.S" \
DTB_SOURCE="${SCRIPT_DIR}/mips32_soc_gateway_smp.dts" \
KERNEL="${SMP_BUILD_DIR}/kernel/vmlinux" \
DTB="${SMP_BUILD_DIR}/mips32_soc_gateway_smp.dtb" \
DTC="${SMP_BUILD_DIR}/kernel/scripts/dtc/dtc" \
RUN_DIR="${RUN_DIR}" \
RTL_CYCLE_LIMIT="${RTL_CYCLE_LIMIT}" \
HOST_TIMEOUT="240s" \
LINUX_VCS_EXTRA_ARGS="+define+SOC_ENABLE_DUAL_CORE=1 +define+SOC_GATEWAY_PERIPHS_ENABLE=1 +define+SOC_FAST_SIM" \
"${SCRIPT_DIR}/run_rtl_linux_progress_gate.sh"
