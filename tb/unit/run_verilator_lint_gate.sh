#!/usr/bin/env bash
# =============================================================================
# Verilator RTL Lint Gate (soc_top)
# Runs Verilator --lint-only -Wall across key product/opt-in configurations.
# Zero-tolerance for parse/elaboration errors, LATCH, MULTIDRIVEN,
# CASEINCOMPLETE, and PINMISSING; prints full summary of remaining hygiene
# warnings (BLKSEQ, WIDTHTRUNC, WIDTHEXPAND, SHORTREAL, etc.).
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/unit_tb/verilator_lint"}

if ! command -v verilator >/dev/null 2>&1; then
    echo "ERROR: verilator not found in PATH" >&2
    exit 1
fi

mkdir -p "${RUN_ROOT}"

run_verilator_cfg() {
    local name="$1"
    shift
    local log="${RUN_ROOT}/${name}.log"
    echo "--- Verilator lint: ${name} ---"
    verilator --lint-only -Wall --no-std \
        -Wno-DECLFILENAME -Wno-BLKLOOPINIT -Wno-fatal \
        --top-module soc_top \
        -I"${ROOT_DIR}/rtl/include" \
        -I"${ROOT_DIR}/rtl/cpu" \
        -I"${ROOT_DIR}/rtl/axi" \
        -I"${ROOT_DIR}/rtl/perips" \
        -y "${ROOT_DIR}/rtl" \
        -y "${ROOT_DIR}/rtl/clock" \
        -y "${ROOT_DIR}/rtl/cpu" \
        -y "${ROOT_DIR}/rtl/axi" \
        -y "${ROOT_DIR}/rtl/perips" \
        -y "${ROOT_DIR}/rtl/perips/eth_mac" \
        -y "${ROOT_DIR}/rtl/cache" \
        "$@" \
        "${ROOT_DIR}/rtl/soc_top.v" >"${log}" 2>&1 || true

    local errs high_sev
    errs=$(grep -c '^%Error' "${log}" || true)
    high_sev=$(grep -cE '^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${log}" || true)

    echo "Summary (${name}):"
    grep -oE '^%(Error|Warning-[A-Z0-9_]+)' "${log}" | sort | uniq -c | sort -rn || true

    if [ "${errs}" -ne 0 ] || [ "${high_sev}" -ne 0 ]; then
        echo "FAIL (${name}): errors=${errs}, high_severity=${high_sev}" >&2
        grep -E '^%Error|^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${log}" | head -30 >&2
        exit 1
    fi
    echo "${name}: PASS (0 errors, 0 LATCH/MULTIDRIVEN/CASEINCOMPLETE/PINMISSING)"
}

run_verilator_ddr_dfi() {
    local name="ddr_subsys_dfi"
    local log="${RUN_ROOT}/${name}.log"
    echo "--- Verilator lint: ${name} (pure-synth -DSYNTHESIS) ---"
    verilator --lint-only -Wall --no-std \
        -Wno-DECLFILENAME -Wno-BLKLOOPINIT -Wno-fatal \
        -DSYNTHESIS \
        --top-module ddr_subsys_wrapper \
        -I"${ROOT_DIR}/rtl/include" \
        -y "${ROOT_DIR}/rtl/ddr" \
        -y "${ROOT_DIR}/rtl/perips" \
        "${ROOT_DIR}/rtl/ddr/ddr4_cmd_scheduler.v" \
        "${ROOT_DIR}/rtl/ddr/ddr_subsys_wrapper.v" >"${log}" 2>&1 || true

    local errs high_sev
    errs=$(grep -c '^%Error' "${log}" || true)
    high_sev=$(grep -cE '^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${log}" || true)

    echo "Summary (${name}):"
    grep -oE '^%(Error|Warning-[A-Z0-9_]+)' "${log}" | sort | uniq -c | sort -rn || true

    if [ "${errs}" -ne 0 ] || [ "${high_sev}" -ne 0 ]; then
        echo "FAIL (${name}): errors=${errs}, high_severity=${high_sev}" >&2
        grep -E '^%Error|^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${log}" | head -30 >&2
        exit 1
    fi
    echo "${name}: PASS (0 errors, 0 LATCH/MULTIDRIVEN/CASEINCOMPLETE/PINMISSING)"
}

run_verilator_chip_top() {
    local name="soc_chip_top_synth"
    local log="${RUN_ROOT}/${name}.log"
    echo "--- Verilator lint: ${name} (filelists/synth.f -DSYNTHESIS -DSOC_USE_COMMERCIAL_DDR4_IP) ---"
    (
        cd "${ROOT_DIR}"
        verilator --lint-only -Wall --no-std \
            -Wno-DECLFILENAME -Wno-BLKLOOPINIT -Wno-fatal \
            -DSYNTHESIS -DSOC_USE_COMMERCIAL_DDR4_IP \
            --top-module soc_chip_top \
            -f filelists/synth.f >"${log}" 2>&1 || true
    )

    local errs high_sev
    errs=$(grep -c '^%Error' "${log}" || true)
    high_sev=$(grep -cE '^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${log}" || true)

    echo "Summary (${name}):"
    grep -oE '^%(Error|Warning-[A-Z0-9_]+)' "${log}" | sort | uniq -c | sort -rn || true

    if [ "${errs}" -ne 0 ] || [ "${high_sev}" -ne 0 ]; then
        echo "FAIL (${name}): errors=${errs}, high_severity=${high_sev}" >&2
        grep -E '^%Error|^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${log}" | head -30 >&2
        exit 1
    fi
    echo "${name}: PASS (0 errors, 0 LATCH/MULTIDRIVEN/CASEINCOMPLETE/PINMISSING)"
}

run_verilator_cfg default
run_verilator_cfg product_mmu -DSOC_PRODUCT_BOOT_ENABLE=1 -DSOC_MMU_ENABLE=1 -DSOC_MICRO_TLB_ENABLE=1
run_verilator_cfg nb_gateway_mmu \
    -DSOC_L1_NONBLOCKING_ENABLE=1 \
    -DSOC_CPU_NONBLOCKING_ENABLE=1 \
    -DSOC_ROB_FIFO_ENABLE=1 \
    -DSOC_L2_NONBLOCKING=1 \
    -DSOC_GATEWAY_PERIPHS_ENABLE=1 \
    -DSOC_MMU_ENABLE=1
run_verilator_ddr_dfi
run_verilator_chip_top

echo "Verilator RTL lint gate: PASS (5/5 configs)"
