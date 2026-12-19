#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/product_kernel_boot"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

mkdir -p "${RUN_DIR}"
RUN_DIR=$(cd "${RUN_DIR}" && pwd)
FW_DIR="${RUN_DIR}/firmware"

make -C "${ROOT_DIR}/tb/soc_test/fw/tests/boot_manifest_handoff" \
    OUT_DIR="${FW_DIR}" FW_BASE=firmware kernel

cd "${RUN_DIR}"
vcs -full64 -sverilog -timescale=1ns/1ps \
    +define+SOC_PRODUCT_BOOT_ENABLE=1 \
    +define+SOC_MMU_ENABLE=1 \
    +define+TB_PRODUCT_KERNEL_DUAL_CORE \
    +incdir+"${ROOT_DIR}/rtl/include" +incdir+"${ROOT_DIR}/rtl/cpu" \
    +incdir+"${ROOT_DIR}/rtl/axi" +incdir+"${ROOT_DIR}/rtl/perips" \
    "${ROOT_DIR}"/rtl/clock/clkgate_icg.v "${ROOT_DIR}"/rtl/clock/reset_sync.v "${ROOT_DIR}"/rtl/clock/sync_2ff.v "${ROOT_DIR}"/rtl/cpu/*.v "${ROOT_DIR}"/rtl/axi/*.v \
    "${ROOT_DIR}"/rtl/perips/*.v "${ROOT_DIR}"/rtl/cache/*.v \
    "${ROOT_DIR}"/rtl/soc_fabric.v "${ROOT_DIR}"/rtl/soc_core_subsystem.v \
    "${ROOT_DIR}"/rtl/soc_memory_subsystem.v \
    "${ROOT_DIR}"/rtl/soc_peripheral_subsystem.v \
    "${ROOT_DIR}"/rtl/soc_debug_subsystem.v \
    "${ROOT_DIR}"/rtl/mips_soc_impl.v "${ROOT_DIR}"/rtl/mips_soc.v \
    "${SCRIPT_DIR}/tb_product_manifest_handoff.sv" -l compile.log

./simv -no_save \
    +BOOT_ROM_HEX="${FW_DIR}/boot_rom.hex" \
    +SPI_FLASH_HEX="${FW_DIR}/flash_image_kernel.hex" \
    +EXPECT_PRODUCT_KERNEL \
    -l sim.log

grep -q "REGRESSION_TEST_SUCCESS product_kernel_boot" sim.log
echo "product kernel boot gate: PASS"
