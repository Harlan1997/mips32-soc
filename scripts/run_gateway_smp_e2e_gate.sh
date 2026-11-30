#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)

cd "${ROOT_DIR}"

echo "================================================================"
echo " v2.0 Industrial Edge / Network Gateway SMP E2E Gate (8 Pillars)"
echo "================================================================"

GATES=(
    "dual-core-soc-gate"
    "gateway-smp-soc-e2e-gate"
    "coherency-litmus-gate"
    "smp-boot-gate"
    "axi-timeout-gate"
    "async-bridge-gate"
    "ddr4-selfrefresh-gate"
    "i2c-unit-gate"
    "eth-loopback-gate"
)

passed=0
total=${#GATES[@]}

for g in "${GATES[@]}"; do
    echo ""
    echo ">>> Running ${g} ..."
    make "${g}"
    passed=$((passed + 1))
done

echo ""
echo "================================================================"
echo "GATEWAY_SMP_E2E_PASS (${passed}/${total} v2.0 pillars verified)"
echo "================================================================"
