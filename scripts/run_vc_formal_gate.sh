#!/usr/bin/env bash
# =============================================================================
# VC Formal (FPV) Verification Gate
# Runs Synopsys VC Formal (vcf) on key SoC RTL modules with +define+FORMAL,
# checks that zero assertions are falsified, and writes a summary report.
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/vc_formal"}
VCF_MAX_TIME=${VCF_MAX_TIME:-"120S"}
VCF_WORKERS=${VCF_WORKERS:-2}
VCF_FILTER=${VCF_FILTER:-""}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vc_formal

mkdir -p "${RUN_ROOT}"

# Format: "top_module|clock_cmds|reset_cmds|extra_vcs_args|source_files"
MODULES=(
    "reset_sync|create_clock clk -period 10|create_reset rst_pre_n -sense low|+define+SVA_ENABLE|${ROOT_DIR}/rtl/clock/reset_sync.v ${ROOT_DIR}/tb/sva/reset_sync_props.sv ${ROOT_DIR}/tb/sva/reset_sync_bind.sv"
    "async_fifo|create_clock wr_clk -period 10; create_clock rd_clk -period 14|create_reset wr_rst_n -sense low; create_reset rd_rst_n -sense low||${ROOT_DIR}/rtl/clock/gray_counter.v ${ROOT_DIR}/rtl/clock/sync_2ff.v ${ROOT_DIR}/rtl/clock/async_fifo.v"
    "axi_sram|create_clock clk -period 10|create_reset rst_n -sense low|-pvalue+axi_sram.MEM_DEPTH_WORDS=64|${ROOT_DIR}/rtl/cache/sram_sp_be_wrapper.v ${ROOT_DIR}/rtl/perips/axi_sram.v"
    "apb_vic|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/rtl/perips/apb_vic.v"
    "axi_id_tracker|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/rtl/axi/axi_id_tracker.v"
    "mips_bpu|create_clock clk -period 10|create_reset rst_n -sense low|-pvalue+mips_bpu.BTB_ENTRIES=8 -pvalue+mips_bpu.BTB_IDX_BITS=3 -pvalue+mips_bpu.BHT_ENTRIES=16 -pvalue+mips_bpu.BHT_IDX_BITS=4 -pvalue+mips_bpu.RAS_DEPTH=4 -pvalue+mips_bpu.RAS_PTR_BITS=2|${ROOT_DIR}/rtl/cpu/mips_bpu.v"
    "mips_tlb|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/rtl/cpu/mips_tlb.v"
    "mips_cp0|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/rtl/cpu/mips_micro_tlb.v ${ROOT_DIR}/rtl/cpu/mips_tlb.v ${ROOT_DIR}/rtl/cpu/mips_cp0.v"
    "axi_crossbar|create_clock clk -period 10|create_reset rst_n -sense low|-pvalue+axi_crossbar.N_M=4 -pvalue+axi_crossbar.N_OT=2 -pvalue+axi_crossbar.DW=8|${ROOT_DIR}/rtl/axi/axi_crossbar.v"
    "icache|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/tb/formal/sram_sp_wrapper_formal_stub.v ${ROOT_DIR}/rtl/cache/icache.v"
    "dcache|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/tb/formal/sram_sp_wrapper_formal_stub.v ${ROOT_DIR}/rtl/cache/dcache.v"
    "l2_cache_nb|create_clock clk -period 10|create_reset por_n -sense low; create_reset rst_n -sense low|-pvalue+l2_cache_nb.SIZE_BYTES=512 -pvalue+l2_cache_nb.WAYS=8 -pvalue+l2_cache_nb.N_MSHR=2 -pvalue+l2_cache_nb.ORD_DEPTH=2 -pvalue+l2_cache_nb.WB_DEPTH=2|${ROOT_DIR}/rtl/cache/l2_cache_nb.v"
    "scu_mesi_formal|create_clock clk -period 10|create_reset rst_n -sense low||${ROOT_DIR}/rtl/cpu/scu_mesi.v ${ROOT_DIR}/tb/formal/scu_mesi_formal.sv"
)

REPORT="${RUN_ROOT}/vc_formal_report.md"
cat > "${REPORT}" <<EOF
# VC Formal Verification Report

- Run root: \`${RUN_ROOT}\`
- Per-module time limit: \`${VCF_MAX_TIME}\`

| Module | Proven | Covered | Undetermined | Falsified | Status |
|---|---:|---:|---:|---:|---|
EOF

total_falsified=0
passed=0
total=${#MODULES[@]}

for entry in "${MODULES[@]}"; do
    IFS='|' read -r mod clk_cmds rst_cmds extra_args srcs <<< "${entry}"
    if [ -n "${VCF_FILTER}" ] && [[ ! " ${VCF_FILTER} " =~ " ${mod} " ]]; then
        continue
    fi
    wdir="${RUN_ROOT}/${mod}"
    rm -rf "${wdir}"
    mkdir -p "${wdir}"
    echo "=== VC Formal: ${mod} (workers=${VCF_WORKERS}, max_time=${VCF_MAX_TIME}) ==="

    cat > "${wdir}/run.tcl" <<EOF
set_fml_appmode FPV
set_fml_var fml_max_time ${VCF_MAX_TIME}
set_fml_var fml_max_mem 1500MB
set_fml_var fml_max_worker_per_property ${VCF_WORKERS}
read_file -top ${mod} -format sverilog -sva -vcs {-assert svaext +define+FORMAL +incdir+${ROOT_DIR}/rtl/include ${extra_args} ${srcs}}
${clk_cmds}
${rst_cmds}
sim_run -stable
sim_save_reset
check_fv -block
report_fv -list > ${wdir}/fv_report.txt
exit
EOF

    (
        cd "${wdir}"
        vcf -batch -f "${wdir}/run.tcl" </dev/null > "${wdir}/vcf.log" 2>&1
    ) || true

    if [ ! -f "${wdir}/fv_report.txt" ]; then
        echo "FAIL: ${mod} did not produce fv_report.txt (see ${wdir}/vcf.log)" >&2
        echo "| \`${mod}\` | 0 | 0 | 0 | 0 | ERROR |" >> "${REPORT}"
        exit 1
    fi

    counts=$(python3 - "${wdir}/fv_report.txt" <<'PY'
import re, sys
txt = open(sys.argv[1]).read()
# Parse exact counts from the Summary Results block (avoid double-counting headers)
summary = txt.split("List Results")[0]
def get_cnt(label):
    return sum(int(m) for m in re.findall(rf"-\s*#\s*{label}\s*:\s*(\d+)", summary))
p = get_cnt("proven")
c = get_cnt("covered")
u = get_cnt("inconclusive") + get_cnt("undetermined") + get_cnt("checking")
f = get_cnt("falsified")
print(f"{p} {c} {u} {f}")
PY
)
    read -r n_p n_c n_u n_f <<< "${counts}"
    total_falsified=$((total_falsified + n_f))
    if [ "${n_f}" -ne 0 ]; then
        status="FAIL (falsified=${n_f})"
        echo "| \`${mod}\` | ${n_p} | ${n_c} | ${n_u} | ${n_f} | ${status} |" >> "${REPORT}"
        echo "FAIL: ${mod} has ${n_f} falsified properties" >&2
        exit 1
    fi
    if [ $((n_p + n_c)) -eq 0 ]; then
        status="WARN (0 proved/covered)"
    else
        status="PASS"
    fi
    echo "| \`${mod}\` | ${n_p} | ${n_c} | ${n_u} | ${n_f} | ${status} |" >> "${REPORT}"
    echo "  -> ${mod}: proven=${n_p}, covered=${n_c}, undetermined=${n_u}, falsified=${n_f}"
    passed=$((passed + 1))
done

echo "" | tee -a "${REPORT}"
echo "VC Formal gate: PASS (${passed}/${total} modules, falsified=${total_falsified})" | tee -a "${REPORT}"
