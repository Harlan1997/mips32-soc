#!/usr/bin/env bash
# =============================================================================
# Frozen Product Configuration Matrix Regression Gate (#3)
# Verifies all 3 frozen product profiles across:
#   1. Pure-synthesis Verilator -Wall lint on soc_chip_top + filelists/synth.f
#   2. Pure-synthesis VCS elaboration (+lint=TFIPC-L, TFIPC=0) on soc_chip_top
#   3. Full-SoC functional smoke execution (soc_smoke) with the profile defines
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/product_config_matrix"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then
    module use /tool/module
fi
module load vcs

if ! command -v verilator >/dev/null 2>&1; then
    echo "ERROR: verilator not found in PATH" >&2
    exit 1
fi

mkdir -p "${RUN_ROOT}"

# Build soc_smoke firmware (for P0_BASE) and product boot manifest firmware (for P1/P2)
make -C "${ROOT_DIR}" firmware FW_NAME=soc_smoke >/dev/null
SMOKE_HEX="${ROOT_DIR}/build/firmware/soc_smoke/firmware.hex"

BOOT_FW_DIR="${RUN_ROOT}/boot_manifest_fw"
mkdir -p "${BOOT_FW_DIR}"
make -C "${ROOT_DIR}/tb/soc_test/fw/tests/boot_manifest_handoff" \
    OUT_DIR="${BOOT_FW_DIR}" FW_BASE=firmware all layout >/dev/null

# Frozen Product Profiles: "name|smoke_mode|verilator_defs|vcs_defs"
PROFILES=(
    "P0_BASE|soc_smoke||"
    "P1_MMU_BOOT|product_boot|-DSOC_PRODUCT_BOOT_ENABLE=1 -DSOC_MMU_ENABLE=1 -DSOC_MICRO_TLB_ENABLE=1 -DSOC_PERF_COUNTERS=1|+define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 +define+SOC_PERF_COUNTERS=1"
    "P2_HIGH_PERF_NB|product_boot|-DSOC_PRODUCT_BOOT_ENABLE=1 -DSOC_MMU_ENABLE=1 -DSOC_MICRO_TLB_ENABLE=1 -DSOC_PERF_COUNTERS=1 -DSOC_L1_NONBLOCKING_ENABLE=1 -DSOC_CPU_NONBLOCKING_ENABLE=1 -DSOC_ROB_FIFO_ENABLE=1 -DSOC_L2_NONBLOCKING=1 -DSOC_BPU_ENABLE=1 -DSOC_MDU_DIV_RADIX=4|+define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 +define+SOC_PERF_COUNTERS=1 +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_L2_NONBLOCKING=1 +define+SOC_BPU_ENABLE=1 +define+SOC_MDU_DIV_RADIX=4"
    "P3_GATEWAY_SMP|dual_core|-DSOC_PRODUCT_BOOT_ENABLE=1 -DSOC_MMU_ENABLE=1 -DSOC_MICRO_TLB_ENABLE=1 -DSOC_PERF_COUNTERS=1 -DSOC_ENABLE_DUAL_CORE=1 -DSOC_EJTAG_ENABLE=1|+define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 +define+SOC_PERF_COUNTERS=1 +define+SOC_ENABLE_DUAL_CORE=1 +define+SOC_EJTAG_ENABLE=1"
)

REPORT="${RUN_ROOT}/matrix_report.md"
cat > "${REPORT}" <<EOF
# Frozen Product Configuration Matrix Report

- Run root: \`${RUN_ROOT}\`
- Top (synth/lint): \`soc_chip_top\` via \`filelists/synth.f\` (\`+define+SYNTHESIS +define+SOC_USE_DFI_DDR_SUBSYS\`)
- Functional smoke: \`soc_smoke\` (\`P0_BASE\`) / \`boot_manifest_handoff\` (\`P1_MMU_BOOT\`, \`P2_HIGH_PERF_NB\`)

| Profile | Verilator Lint | VCS Synth Elab (TFIPC) | Functional Smoke | Status |
|---|---|---|---|---|
EOF

for entry in "${PROFILES[@]}"; do
    IFS='|' read -r name smoke_mode vdefs cdefs <<< "${entry}"
    pdir="${RUN_ROOT}/${name}"
    mkdir -p "${pdir}/vcs_synth" "${pdir}/smoke"
    echo "=== Product Config Matrix: ${name} ==="

    # 1. Verilator pure-synth lint
    (
        cd "${ROOT_DIR}"
        # shellcheck disable=SC2086
        verilator --lint-only -Wall --no-std \
            -Wno-DECLFILENAME -Wno-BLKLOOPINIT -Wno-fatal \
            -DSYNTHESIS -DSOC_USE_DFI_DDR_SUBSYS ${vdefs} \
            --top-module soc_chip_top \
            -f filelists/synth.f > "${pdir}/verilator.log" 2>&1 || true
    )
    verrs=$(grep -c '^%Error' "${pdir}/verilator.log" || true)
    vhsev=$(grep -cE '^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${pdir}/verilator.log" || true)
    if [ "${verrs}" -ne 0 ] || [ "${vhsev}" -ne 0 ]; then
        echo "FAIL (${name}): Verilator errors=${verrs} high_sev=${vhsev}" >&2
        grep -E '^%Error|^%Warning-(LATCH|MULTIDRIVEN|CASEINCOMPLETE|PINMISSING):' "${pdir}/verilator.log" | head -20 >&2
        exit 1
    fi

    # 2. VCS pure-synth elaboration (TFIPC=0)
    (
        cd "${ROOT_DIR}"
        # shellcheck disable=SC2086
        vcs -full64 -sverilog +lint=TFIPC-L -timescale=1ns/1ps \
            +define+SYNTHESIS +define+SOC_USE_DFI_DDR_SUBSYS ${cdefs} \
            -f filelists/synth.f \
            -top soc_chip_top \
            -Mdir="${pdir}/vcs_synth/csrc" \
            -o "${pdir}/vcs_synth/simv" \
            -l "${pdir}/vcs_synth/compile.log" >/dev/null
    )
    tfipc=$(grep -c 'Warning-\[TFIPC\]' "${pdir}/vcs_synth/compile.log" || true)
    if [ "${tfipc}" -ne 0 ]; then
        echo "FAIL (${name}): VCS synth elaboration has ${tfipc} TFIPC warnings" >&2
        exit 1
    fi
    if [ "${smoke_mode}" = "dual_core" ]; then
        if ! grep -q "dual_core_axi_subsystem" "${pdir}/vcs_synth/compile.log"; then
            echo "FAIL (${name}): dual_core_axi_subsystem was NOT elaborated in VCS synth" >&2
            exit 1
        fi
    fi

    # 3. Functional smoke run with exact profile defines
    if [ "${smoke_mode}" = "soc_smoke" ]; then
        FW_HEX="${SMOKE_HEX}" \
            RUN_DIR="${pdir}/smoke" \
            VCS_EXTRA_ARGS="${cdefs}" \
            bash "${ROOT_DIR}/tb/soc_test/run.sh" > "${pdir}/smoke/run.log" 2>&1
        if ! grep -q "REGRESSION_TEST_SUCCESS" "${pdir}/smoke/run.log"; then
            echo "FAIL (${name}): soc_smoke did not report REGRESSION_TEST_SUCCESS" >&2
            tail -n 30 "${pdir}/smoke/run.log" >&2
            exit 1
        fi
        smoke_label="\`soc_smoke\`"
    elif [ "${smoke_mode}" = "dual_core" ]; then
        FW_DIR="${pdir}/smoke/fw" \
            RUN_DIR="${pdir}/smoke/sim" \
            bash "${ROOT_DIR}/tb/soc_test/run_gateway_smp_soc_e2e_gate.sh" > "${pdir}/smoke/run.log" 2>&1
        if ! grep -q "gateway-smp-soc-e2e-gate: PASS" "${pdir}/smoke/run.log"; then
            echo "FAIL (${name}): gateway_smp_soc_e2e failed" >&2
            tail -n 30 "${pdir}/smoke/run.log" >&2
            exit 1
        fi
        smoke_label="\`gateway_smp_soc_e2e (dual-core)\`"
    else
        (
            cd "${pdir}/smoke"
            # shellcheck disable=SC2086
            vcs -full64 -sverilog -timescale=1ns/1ps \
                ${cdefs} \
                +incdir+"${ROOT_DIR}/rtl/include" +incdir+"${ROOT_DIR}/rtl/cpu" \
                +incdir+"${ROOT_DIR}/rtl/axi" +incdir+"${ROOT_DIR}/rtl/perips" \
                "${ROOT_DIR}"/rtl/clock/reset_sync.v "${ROOT_DIR}"/rtl/clock/sync_2ff.v \
                "${ROOT_DIR}"/rtl/cpu/*.v "${ROOT_DIR}"/rtl/axi/*.v \
                "${ROOT_DIR}"/rtl/perips/*.v "${ROOT_DIR}"/rtl/cache/*.v \
                "${ROOT_DIR}"/rtl/soc_fabric.v "${ROOT_DIR}"/rtl/soc_core_subsystem.v \
                "${ROOT_DIR}"/rtl/soc_memory_subsystem.v "${ROOT_DIR}"/rtl/soc_peripheral_subsystem.v \
                "${ROOT_DIR}"/rtl/soc_debug_subsystem.v "${ROOT_DIR}"/rtl/mips_soc_impl.v \
                "${ROOT_DIR}"/rtl/mips_soc.v "${ROOT_DIR}"/rtl/soc_top.v \
                "${ROOT_DIR}/tb/unit/bootrom/tb_product_manifest_handoff.sv" \
                -l compile.log >/dev/null
            ./simv -no_save \
                +BOOT_ROM_HEX="${BOOT_FW_DIR}/boot_rom.hex" \
                +SPI_FLASH_HEX="${BOOT_FW_DIR}/flash_image_layout.hex" \
                +EXPECT_KSEG0_RUNTIME +EXPECT_KSEG0_LAYOUT \
                -l sim.log >/dev/null
        )
        if ! grep -q "REGRESSION_TEST_SUCCESS product_manifest_handoff_valid" "${pdir}/smoke/sim.log"; then
            echo "FAIL (${name}): boot_manifest_handoff failed" >&2
            tail -n 30 "${pdir}/smoke/sim.log" >&2
            exit 1
        fi
        smoke_label="\`boot_manifest_handoff\`"
    fi

    echo "| \`${name}\` | PASS (0 err) | PASS (TFIPC=0) | PASS (${smoke_label}) | PASS |" >> "${REPORT}"
    echo "  -> ${name}: PASS (verilator=0 err, vcs_synth TFIPC=0, smoke=${smoke_mode} PASS)"
done

echo "============================================================================="
echo "PRODUCT_CONFIG_MATRIX_GATE_PASS (${#PROFILES[@]}/${#PROFILES[@]} frozen profiles verified -> ${REPORT})"
echo "============================================================================="
