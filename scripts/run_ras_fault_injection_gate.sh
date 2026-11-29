#!/usr/bin/env bash
# =============================================================================
# SoC-Wide RAS & Fault Injection Matrix Gate (#10 / Checklist F.8)
# Orchestrates and verifies all 8 RAS pillars end-to-end:
#   1. DDR4 SECDED ECC SBE/DBE + AXI SLVERR + Fatal containment (ddr4-ecc-inject-gate)
#   2. SECDED ECC codec unit check (ecc-secded-gate)
#   3. L1 D-Cache parity error injection & detection (dcache-parity-gate)
#   4. CPU CacheErr recovery path (cpu-cache-error-gate)
#   5. CPU I-Cache error & recovery path (cpu-icache-error-gate)
#   6. DMA AXI SLVERR error propagation (dma-axi-error-gate)
#   7. QSPI error taxonomy & timeout/SLVERR handling (qspi-error-taxonomy-gate)
#   8. WDT reset x in-flight DMA/boot-failure recovery (dma-reset-inflight-gate,
#      product-wdt-boot-failure-gate)
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)
RUN_ROOT=${RUN_ROOT:-"${ROOT_DIR}/build/ras_fault_injection"}

mkdir -p "${RUN_ROOT}"
REPORT="${RUN_ROOT}/ras_report.md"

cat > "${REPORT}" <<EOF
# SoC-Wide RAS & Fault Injection Matrix Report (#10 / F.8)

- Run root: \`${RUN_ROOT}\`

| # | RAS Pillar | Gate Target | Status |
|---|---|---|---|
EOF

PILLARS=(
    "1|DDR4 SECDED SBE/DBE + AXI SLVERR + Fatal containment|ddr4-ecc-inject-gate"
    "2|ECC SECDED(39,32) codec unit verification|ecc-secded-gate"
    "3|L1 D-Cache parity injection & detection|dcache-parity-gate"
    "4|CPU CacheErr exception & recovery|cpu-cache-error-gate"
    "5|CPU I-Cache error handling|cpu-icache-error-gate"
    "6|AXI SLVERR propagation via DMA/S0 SRAM|dma-axi-error-gate"
    "7|QSPI error taxonomy & read timeout guard|qspi-error-taxonomy-gate"
    "8|WDT reset x in-flight DMA transaction|dma-reset-inflight-gate"
    "9|Product WDT boot-failure reset & recovery|product-wdt-boot-failure-gate"
)

passed=0
total=${#PILLARS[@]}

for entry in "${PILLARS[@]}"; do
    IFS='|' read -r idx desc target <<< "${entry}"
    log="${RUN_ROOT}/${target}.log"
    echo "=== RAS [${idx}/${total}]: ${desc} (${target}) ==="
    if make -C "${ROOT_DIR}" "${target}" > "${log}" 2>&1; then
        echo "| ${idx} | ${desc} | \`make ${target}\` | PASS |" >> "${REPORT}"
        echo "  -> ${target}: PASS"
        passed=$((passed + 1))
    else
        echo "| ${idx} | ${desc} | \`make ${target}\` | FAIL |" >> "${REPORT}"
        echo "FAIL: ${target} failed (see ${log})" >&2
        tail -n 30 "${log}" >&2
        exit 1
    fi
done

echo "============================================================================="
echo "RAS_FAULT_INJECTION_GATE_PASS (${passed}/${total} RAS pillars verified -> ${REPORT})"
echo "============================================================================="
