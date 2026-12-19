#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VCS_BIN="/data/disk/vcs/X-2025.06/bin/vcs"
URG_BIN="/data/disk/vcs/X-2025.06/bin/urg"
WORK_DIR="${ROOT_DIR}/tb/ddr4ip/work_vcs"
mkdir -p "${WORK_DIR}"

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

ALL_TESTS=(
  smoke_init_rw
  phy_training
  ecc_ras_scrub
  power_maint_fgr
  multiport_qos_hazard
  random_stress
  csr_walk_and_errors
  addr_bank_toggle_stress
  ecc_all_bits_and_scrub
  phy_train_corners
  maint_fsm_corners
  speed_bins_parity
)

compile_and_run_cfg() {
  local cfg_name="$1"
  local pvalues="$2"
  shift 2
  local tests=("$@")

  local cfg_dir="${WORK_DIR}/${cfg_name}"
  local bld_dir="${ROOT_DIR}/build/ddr4ip/reg_build/${cfg_name}"
  if [[ "${SINGLE_MODE:-0}" == "0" ]]; then
    rm -rf "${cfg_dir}" "${bld_dir}"
  fi
  mkdir -p "${cfg_dir}" "${bld_dir}"
  echo "====================================================================="
  echo "[REG] Compiling config: ${cfg_name} (${pvalues})"
  echo "====================================================================="

  (
    cd "${bld_dir}"
    # shellcheck disable=SC2086
    "${VCS_BIN}" -full64 -sverilog -timescale=1ns/1ps \
      -assert svaext \
      -cm line+cond+fsm+tgl+branch+assert \
      -cm_hier "${ROOT_DIR}/tb/ddr4ip/ddr4ip_cm_hier.cfg" \
      -cm_fsmresetfilter "${ROOT_DIR}/tb/ddr4ip/ddr4ip_fsm_rst.cfg" \
      -cm_dir "${cfg_dir}/simv.vdb" \
      -Mdir="${bld_dir}/csrc" \
      -o "${bld_dir}/simv" \
      ${pvalues} \
      "${RTL_FILES[@]}" "${TB_FILES[@]}" \
      -l "${cfg_dir}/compile.log"
  )

  for t in "${tests[@]}"; do
    echo "---------------------------------------------------------------------"
    echo "[REG] Running ${cfg_name} :: ${t}"
    echo "---------------------------------------------------------------------"
    local log_file="${cfg_dir}/${t}.log"
    (
      cd "${cfg_dir}"
      "${bld_dir}/simv" -no_save +TEST="${t}" \
        -cm line+cond+fsm+tgl+branch+assert \
        -cm_dir "${cfg_dir}/simv.vdb" \
        -cm_name "${cfg_name}_${t}" \
        -l "${log_file}"
    )
    if grep -q "RESULT: PASS" "${log_file}" && ! grep -qE "\[DDR4_SVA\]|\[DFI4_SVA\]|TIMING/PROTOCOL VIOLATION|\[TB_FAIL\]" "${log_file}"; then
      echo "[REG] PASS: ${cfg_name} :: ${t}"
    else
      echo "[REG] FAIL: ${cfg_name} :: ${t} (see ${log_file})"
      return 1
    fi
  done
}

# Support optional single-test quick mode: ./run_ddr4ip_regression.sh --single <test>
if [[ "${1:-}" == "--single" ]]; then
  SINGLE_MODE=1
  SINGLE_TEST="${2:-smoke_init_rw}"
  compile_and_run_cfg "x32_ecc_1r_2p" \
    "-pvalue+tb_ddr4_subsys.NUM_PORTS=2 -pvalue+tb_ddr4_subsys.DQ_WIDTH=32 -pvalue+tb_ddr4_subsys.ECC_ENABLE=1 -pvalue+tb_ddr4_subsys.NUM_RANKS=1" \
    "${SINGLE_TEST}"
  exit 0
fi

# 1. Config A: x32+ECC, 1-rank, 2-port (full suite)
compile_and_run_cfg "x32_ecc_1r_2p" \
  "-pvalue+tb_ddr4_subsys.NUM_PORTS=2 -pvalue+tb_ddr4_subsys.DQ_WIDTH=32 -pvalue+tb_ddr4_subsys.ECC_ENABLE=1 -pvalue+tb_ddr4_subsys.NUM_RANKS=1" \
  "${ALL_TESTS[@]}"

# 2. Config B: x32 no-ECC, 1-rank, 1-port
compile_and_run_cfg "x32_noecc_1r_1p" \
  "-pvalue+tb_ddr4_subsys.NUM_PORTS=1 -pvalue+tb_ddr4_subsys.DQ_WIDTH=32 -pvalue+tb_ddr4_subsys.ECC_ENABLE=0 -pvalue+tb_ddr4_subsys.NUM_RANKS=1" \
  smoke_init_rw ecc_ras_scrub power_maint_fgr random_stress addr_bank_toggle_stress ecc_all_bits_and_scrub maint_fsm_corners

# 3. Config C: x64+ECC, 2-rank, 4-port
compile_and_run_cfg "x64_ecc_2r_4p" \
  "-pvalue+tb_ddr4_subsys.NUM_PORTS=4 -pvalue+tb_ddr4_subsys.DQ_WIDTH=64 -pvalue+tb_ddr4_subsys.ECC_ENABLE=1 -pvalue+tb_ddr4_subsys.NUM_RANKS=2" \
  "${ALL_TESTS[@]}"

echo "====================================================================="
echo "[REG] Merging Coverage with URG"
echo "====================================================================="
rm -rf "${WORK_DIR}/merged.vdb" "${WORK_DIR}/urgReport"
"${URG_BIN}" -full64 \
  -dir "${WORK_DIR}/x64_ecc_2r_4p/simv.vdb" \
  -dir "${WORK_DIR}/x32_ecc_1r_2p/simv.vdb" \
  -dir "${WORK_DIR}/x32_noecc_1r_1p/simv.vdb" \
  -dbname "${WORK_DIR}/merged.vdb" \
  -report "${WORK_DIR}/urgReport" \
  -format text

echo "====================================================================="
echo "[REG] URG Coverage Summary (dashboard.txt)"
echo "====================================================================="
cat "${WORK_DIR}/urgReport/dashboard.txt"
