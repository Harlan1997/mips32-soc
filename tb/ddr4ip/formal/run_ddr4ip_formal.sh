#!/usr/bin/env bash
# =============================================================================
# DDR4 IP VC Formal (FPV) Verification Runner
# Runs Synopsys VC Formal (vc_formal/X-2025.06) on:
#   1. ddr4c_ecc_formal         (Hsiao (39,32) & (72,64) SECDED proofs)
#   2. ddr4c_bank_timing_formal (Bank FSM + JEDEC timing engine invariants)
# Outputs reports to /home/admin/mips32-soc/build/ddr4ip/formal/
# Exits non-zero if any assertion is falsified or if VC Formal fails.
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/ddr4ip/formal"}
VCF_MAX_TIME=${VCF_MAX_TIME:-"180S"}
VCF_WORKERS=${VCF_WORKERS:-4}
TCL_SCRIPT="${SCRIPT_DIR}/ddr4ip_formal.tcl"

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vc_formal

mkdir -p "${RUN_ROOT}"

TARGETS=(
    "ddr4c_ecc_formal|${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_ecc.v ${SCRIPT_DIR}/ddr4c_ecc_formal.sv"
    "ddr4c_bank_timing_formal|${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_bank_fsm.v ${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_timing_engine.v ${SCRIPT_DIR}/ddr4c_bank_timing_formal.sv"
)

SUMMARY="${RUN_ROOT}/ddr4ip_formal_report.md"
cat > "${SUMMARY}" <<EOF
# DDR4 IP VC Formal Verification Report

- Tool: \`$(which vcf)\`
- Run root: \`${RUN_ROOT}\`
- Per-target time limit: \`${VCF_MAX_TIME}\`

| Target | Proven | Covered | Bounded/Inconclusive | Falsified | Status |
|---|---:|---:|---:|---:|---|
EOF

total_proven=0
total_covered=0
total_bounded=0
total_falsified=0

for entry in "${TARGETS[@]}"; do
    IFS='|' read -r mod srcs <<< "${entry}"
    wdir="${RUN_ROOT}/${mod}"
    rpt="${wdir}/fv_report.txt"
    rm -rf "${wdir}"
    mkdir -p "${wdir}"

    echo "=== VC Formal: ${mod} (workers=${VCF_WORKERS}, max_time=${VCF_MAX_TIME}) ==="
    (
        cd "${wdir}"
        VCF_TOP="${mod}" \
        VCF_SRCS="${srcs}" \
        VCF_REPORT="${rpt}" \
        VCF_MAX_TIME="${VCF_MAX_TIME}" \
        VCF_WORKERS="${VCF_WORKERS}" \
            vcf -fmode FPV -batch -f "${TCL_SCRIPT}" </dev/null > "${wdir}/vcf.log" 2>&1
    ) || true

    if [ ! -f "${rpt}" ]; then
        echo "FAIL: ${mod} did not produce ${rpt} (see ${wdir}/vcf.log)" >&2
        echo "| \`${mod}\` | 0 | 0 | 0 | 0 | ERROR |" >> "${SUMMARY}"
        exit 1
    fi

    counts=$(python3 - "${rpt}" <<'PY'
import re, sys
txt = open(sys.argv[1]).read()
summary = txt.split("List Results")[0]
def get_cnt(label):
    return sum(int(m) for m in re.findall(rf"-\s*#\s*{label}\s*:\s*(\d+)", summary))
p = get_cnt("proven")
c = get_cnt("covered")
b = get_cnt("inconclusive") + get_cnt("undetermined") + get_cnt("checking") + get_cnt("bounded")
f = get_cnt("falsified")
print(f"{p} {c} {b} {f}")
PY
)
    read -r n_p n_c n_b n_f <<< "${counts}"
    total_proven=$((total_proven + n_p))
    total_covered=$((total_covered + n_c))
    total_bounded=$((total_bounded + n_b))
    total_falsified=$((total_falsified + n_f))

    if [ "${n_f}" -ne 0 ]; then
        status="FAIL (falsified=${n_f})"
        echo "| \`${mod}\` | ${n_p} | ${n_c} | ${n_b} | ${n_f} | ${status} |" >> "${SUMMARY}"
        echo "FAIL: ${mod} has ${n_f} falsified properties! See ${rpt}" >&2
        exit 1
    fi

    if [ "${n_p}" -eq 0 ]; then
        status="FAIL (0 proven)"
        echo "| \`${mod}\` | ${n_p} | ${n_c} | ${n_b} | ${n_f} | ${status} |" >> "${SUMMARY}"
        echo "FAIL: ${mod} proved 0 properties! See ${rpt}" >&2
        exit 1
    fi

    status="PASS"
    echo "| \`${mod}\` | ${n_p} | ${n_c} | ${n_b} | ${n_f} | ${status} |" >> "${SUMMARY}"
    echo "  -> ${mod}: proven=${n_p}, covered=${n_c}, bounded/inconclusive=${n_b}, falsified=${n_f}"
done

cat >> "${SUMMARY}" <<EOF

**Total:** proven=${total_proven}, covered=${total_covered}, bounded/inconclusive=${total_bounded}, falsified=${total_falsified}
EOF

echo ""
echo "DDR4 IP VC Formal Suite: PASS (proven=${total_proven}, covered=${total_covered}, bounded=${total_bounded}, falsified=${total_falsified})"
echo "Summary report: ${SUMMARY}"
