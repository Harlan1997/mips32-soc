#!/usr/bin/env bash
# =============================================================================
# VCS X-Propagation & Random-Initialization Verification Gate (P0-#4 / F.8)
#
# Runs with:
#   -xprop=tmerge          (VCS X-propagation in tmerge mode)
#   +vcs+initreg+random    (compile-time random register/memory initialization)
#   +vcs+initreg+<seed>    (runtime multi-seed 0 / 1 / random seeds)
#
# Suites:
#   1. reset_combinations  (L2 WB/NB hardware init FSM, cold/warm/in-flight/mid-init, AXI SRAM)
#   2. l2_wt_xprop         (L2 write-through + sram_sp_wrapper + sram_sp_be_wrapper)
#   3. icache_xprop        (L1 I-cache + sram_sp_wrapper)
#   4. dcache_xprop        (L1 D-cache + sram_sp_wrapper)
#   5. boot_rom_xprop      (axi_boot_rom + boot_rom_mem_behavioral)
#   6. soc_smoke_xprop     (Full soc_top running soc_smoke firmware)
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/xprop_gate"}
FW_HEX=${FW_HEX:-"${ROOT_DIR}/build/firmware/soc_smoke/firmware.hex"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then module use /tool/module; fi
module load vcs

mkdir -p "${RUN_ROOT}"

XPROP_COMPILE_FLAGS=(
    -full64 -sverilog -timescale=1ns/1ps
    -xprop=tmerge
    +vcs+initreg+random
    +incdir+"${ROOT_DIR}/rtl/include"
    +incdir+"${ROOT_DIR}/rtl/cpu"
    +incdir+"${ROOT_DIR}/rtl/axi"
    +incdir+"${ROOT_DIR}/rtl/cache"
    +incdir+"${ROOT_DIR}/rtl/perips"
    +incdir+"${ROOT_DIR}/rtl/clock"
)

run_unit_xprop() {
    local name=$1
    local top=$2
    local pass_pat=$3
    shift 3
    local dir="${RUN_ROOT}/${name}"
    mkdir -p "${dir}"
    echo "=== [X-PROP] ${name} ==="
    (
        cd "${dir}"
        vcs "${XPROP_COMPILE_FLAGS[@]}" "$@" -top "${top}" -l compile.log
        for init_arg in "+vcs+initreg+0" "+vcs+initreg+1" "+vcs+initreg+12345" "+vcs+initreg+67890"; do
            local tag="${init_arg#+vcs+initreg+}"
            ./simv "${init_arg}" -l "sim_${tag}.log"
            if ! grep -q "${pass_pat}" "sim_${tag}.log"; then
                echo "FAIL [X-PROP] ${name} (${init_arg}): missing '${pass_pat}'" >&2
                tail -n 30 "sim_${tag}.log" >&2
                exit 1
            fi
        done
    )
    echo "PASS [X-PROP] ${name} (4 init modes: 0, 1, seed=12345, seed=67890)"
}

# 1. Cold/Warm/In-Flight/Mid-Init Reset Combinations + Hardware L2 Init FSM + AXI SRAM
run_unit_xprop reset_combinations tb_reset_combinations "REGRESSION_TEST_SUCCESS reset_combinations" \
    "${ROOT_DIR}/rtl/cache/l2_cache_caching.v" \
    "${ROOT_DIR}/rtl/cache/l2_cache_nb.v" \
    "${ROOT_DIR}/rtl/cache/sram_sp_be_wrapper.v" \
    "${ROOT_DIR}/rtl/perips/axi_sram.v" \
    "${ROOT_DIR}/tb/unit/reset/tb_reset_combinations.sv"

# 2. L2 write-through + 1RW synchronous SRAM wrappers
run_unit_xprop l2_wt_xprop tb_l2_wt "WT_TEST_SUCCESS" \
    "${ROOT_DIR}/rtl/cache/sram_sp_wrapper.v" \
    "${ROOT_DIR}/rtl/cache/sram_sp_be_wrapper.v" \
    "${ROOT_DIR}/rtl/cache/l2_cache_wt.v" \
    "${ROOT_DIR}/tb/unit/l2/tb_l2_wt.v"

# 3. L1 I-Cache + sram_sp_wrapper
run_unit_xprop icache_xprop tb_icache "REGRESSION_TEST_SUCCESS" \
    "${ROOT_DIR}/rtl/cache/sram_sp_wrapper.v" \
    "${ROOT_DIR}/rtl/cache/icache.v" \
    "${ROOT_DIR}/tb/unit/icache/tb_icache.v"

# 4. L1 D-Cache + sram_sp_wrapper
run_unit_xprop dcache_xprop tb_dcache "REGRESSION_TEST_SUCCESS" \
    "${ROOT_DIR}/rtl/cache/sram_sp_wrapper.v" \
    "${ROOT_DIR}/rtl/cache/dcache.v" \
    "${ROOT_DIR}/tb/unit/dcache/tb_dcache.v"

# 5. AXI Boot ROM + rom_sp_wrapper
run_unit_xprop boot_rom_xprop tb_axi_boot_rom "REGRESSION_TEST_SUCCESS axi_boot_rom" \
    "${ROOT_DIR}/rtl/perips/rom_sp_wrapper.v" \
    "${ROOT_DIR}/rtl/perips/axi_boot_rom.v" \
    "${ROOT_DIR}/tb/unit/bootrom/tb_axi_boot_rom.v"

# 6. Full SoC smoke under VCS -xprop=tmerge + +vcs+initreg+random
if [ ! -f "${FW_HEX}" ]; then
    echo "Building soc_smoke firmware..."
    make -C "${ROOT_DIR}" firmware FW_NAME=soc_smoke
fi

echo "=== [X-PROP] soc_smoke_xprop ==="
SOC_DIR="${RUN_ROOT}/soc_smoke_xprop"
mkdir -p "${SOC_DIR}"
(
    cd "${SOC_DIR}"
    cp "${FW_HEX}" firmware.hex
    vcs "${XPROP_COMPILE_FLAGS[@]}" \
        +incdir+"${ROOT_DIR}/tb/soc_test" \
        "${ROOT_DIR}"/rtl/clock/*.v \
        "${ROOT_DIR}"/rtl/cpu/*.v \
        "${ROOT_DIR}"/rtl/axi/*.v \
        "${ROOT_DIR}"/rtl/cache/*.v \
        "${ROOT_DIR}"/rtl/perips/*.v \
        "${ROOT_DIR}"/rtl/soc_fabric.v \
        "${ROOT_DIR}"/rtl/soc_core_subsystem.v \
        "${ROOT_DIR}"/rtl/soc_memory_subsystem.v \
        "${ROOT_DIR}"/rtl/soc_peripheral_subsystem.v \
        "${ROOT_DIR}"/rtl/soc_debug_subsystem.v \
        "${ROOT_DIR}"/rtl/mips_soc_impl.v \
        "${ROOT_DIR}"/rtl/mips_soc.v \
        "${ROOT_DIR}"/rtl/soc_top.v \
        "${ROOT_DIR}"/tb/soc_test/tb_mips_soc.v \
        -top tb_mips_soc -l compile.log
    for init_arg in "+vcs+initreg+0" "+vcs+initreg+1" "+vcs+initreg+12345"; do
        tag="${init_arg#+vcs+initreg+}"
        ./simv "${init_arg}" +FW_HEX=firmware.hex -l "sim_${tag}.log"
        if ! grep -q "REGRESSION_TEST_SUCCESS" "sim_${tag}.log"; then
            echo "FAIL [X-PROP] soc_smoke_xprop (${init_arg}): missing REGRESSION_TEST_SUCCESS" >&2
            tail -n 30 "sim_${tag}.log" >&2
            exit 1
        fi
    done
)
echo "PASS [X-PROP] soc_smoke_xprop (3 init modes: 0, 1, seed=12345)"
echo "============================================================================="
echo "XPROP_GATE_PASS: all 6 suites passed under VCS -xprop=tmerge + +vcs+initreg+random"
echo "============================================================================="
