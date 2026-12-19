#!/usr/bin/env bash
# =============================================================================
# DDR4 IP VCS X-Propagation & Random-Initialization Signoff Gate
#
# Compiles ddr4_subsys_top + tb_ddr4_subsys.sv with:
#   -xprop=tmerge          (VCS X-propagation in tmerge mode)
#   +vcs+initreg+random    (compile-time random register/memory initialization)
#   +vcs+initreg+<seed>    (runtime multi-seed 0 / 1 / random seeds)
#
# Verifies key tests (smoke_init_rw, phy_training, ecc_ras_scrub, speed_bins_parity)
# across both 1-rank (x32_ecc_1r_2p) and 2-rank (x64_ecc_2r_4p) configurations
# with zero X-propagation bugs, zero uninitialized FF leaks, zero SVA/JEDEC errors.
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/ddr4ip/signoff/xprop"}

if [ -f /etc/profile.d/modules.sh ]; then
    source /etc/profile.d/modules.sh
    if [ -d /tool/module ]; then
        module use /tool/module
    fi
    module load vcs 2>/dev/null || true
fi

VCS_BIN=${VCS_BIN:-$(command -v vcs || echo "/data/disk/vcs/X-2025.06/bin/vcs")}

mkdir -p "${RUN_ROOT}"

RTL_FILES=(
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_addr_map.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_axi_frontend.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_bank_fsm.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_cmd_queue.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_csr.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_dfi_adapter.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_ecc.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_maint_seq.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_timing_engine.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_top.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_ac_lane.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_csr.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_dbyte_lane.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_io_macro.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_train_engine.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_top.v"
    "${ROOT_DIR}/rtl/ddr4ip/ddr4_subsys_top.v"
)

TB_FILES=(
    "${ROOT_DIR}/tb/ddr4ip/models/ddr4_jedec_dram_model.sv"
    "${ROOT_DIR}/tb/ddr4ip/sva/ddr4_jedec_sva.sv"
    "${ROOT_DIR}/tb/ddr4ip/sva/dfi4_protocol_sva.sv"
    "${ROOT_DIR}/tb/ddr4ip/ddr4_func_cov.sv"
    "${ROOT_DIR}/tb/ddr4ip/tb_ddr4_subsys.sv"
)

XPROP_TESTS=(
    smoke_init_rw
    phy_training
    ecc_ras_scrub
    speed_bins_parity
)

INIT_ARGS=(
    "+vcs+initreg+0"
    "+vcs+initreg+1"
    "+vcs+initreg+12345"
    "+vcs+initreg+67890"
)

run_cfg_xprop() {
    local cfg_name="$1"
    local pvalues="$2"
    local cfg_dir="${RUN_ROOT}/${cfg_name}"
    mkdir -p "${cfg_dir}"

    echo "====================================================================="
    echo "[DDR4-XPROP] Compiling ${cfg_name} (-xprop=tmerge +vcs+initreg+random)"
    echo "====================================================================="
    (
        cd "${cfg_dir}"
        # shellcheck disable=SC2086
        "${VCS_BIN}" -full64 -sverilog -timescale=1ns/1ps \
            -assert svaext \
            -xprop=tmerge \
            +vcs+initreg+random \
            -Mdir="${cfg_dir}/csrc" \
            -o "${cfg_dir}/simv" \
            ${pvalues} \
            "${RTL_FILES[@]}" "${TB_FILES[@]}" \
            -top tb_ddr4_subsys \
            -l "${cfg_dir}/compile.log"
    )

    for t in "${XPROP_TESTS[@]}"; do
        for init_arg in "${INIT_ARGS[@]}"; do
            local tag="${init_arg#+vcs+initreg+}"
            local log_file="${cfg_dir}/${t}_init_${tag}.log"
            (
                cd "${cfg_dir}"
                ./simv -no_save "${init_arg}" +TEST="${t}" -l "${log_file}"
            )
            if grep -q "RESULT: PASS" "${log_file}" && \
               ! grep -qE "\[DDR4_SVA\]|\[DFI4_SVA\]|TIMING/PROTOCOL VIOLATION|\[TB_FAIL\]" "${log_file}"; then
                echo "[DDR4-XPROP] PASS: ${cfg_name} :: ${t} (${init_arg})"
            else
                echo "[DDR4-XPROP] FAIL: ${cfg_name} :: ${t} (${init_arg}) -> see ${log_file}" >&2
                tail -n 40 "${log_file}" >&2
                exit 1
            fi
        done
    done
}

# 1. Single-rank x32+ECC 2-port configuration
run_cfg_xprop "x32_ecc_1r_2p" \
    "-pvalue+tb_ddr4_subsys.NUM_PORTS=2 -pvalue+tb_ddr4_subsys.DQ_WIDTH=32 -pvalue+tb_ddr4_subsys.ECC_ENABLE=1 -pvalue+tb_ddr4_subsys.NUM_RANKS=1"

# 2. Dual-rank x64+ECC 4-port configuration
run_cfg_xprop "x64_ecc_2r_4p" \
    "-pvalue+tb_ddr4_subsys.NUM_PORTS=4 -pvalue+tb_ddr4_subsys.DQ_WIDTH=64 -pvalue+tb_ddr4_subsys.ECC_ENABLE=1 -pvalue+tb_ddr4_subsys.NUM_RANKS=2"

echo "============================================================================="
echo "DDR4IP_XPROP_GATE_PASS: all configs/tests/seeds passed under VCS -xprop=tmerge + +vcs+initreg+random"
echo "============================================================================="
