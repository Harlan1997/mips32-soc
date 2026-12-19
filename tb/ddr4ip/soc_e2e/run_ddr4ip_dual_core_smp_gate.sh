#!/usr/bin/env bash
# =============================================================================
# File: run_ddr4ip_dual_core_smp_gate.sh
# Description:
#   Full-Chip `soc_chip_top` Dual-Core SMP + Commercial DDR4-1600 IP (x40 ECC,
#   200 MHz dfi_clk) + 128B DMA (32x4B single-beat) Coherency + PIC Source 11 + DFT Collar
#   End-to-End Silicon Signoff Gate using `filelists/synth.f`.
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
RUN_DIR="${RUN_DIR:-${ROOT_DIR}/build/ddr4ip_dual_core_smp}"
VCS_JOBS="${VCS_JOBS:-2}"
EDA_RUNNER="${EDA_RUNNER:-${ROOT_DIR}/scripts/run_eda_cgroup.sh}"

mkdir -p "${RUN_DIR}"

CROSS_COMPILE="${CROSS_COMPILE:-mips64-linux-gnu-}"
CC="${CROSS_COMPILE}gcc"
OBJCOPY="${CROSS_COMPILE}objcopy"

if ! command -v "${CC}" >/dev/null 2>&1; then
    echo "ERROR: Missing MIPS32 cross-compiler: ${CC}" >&2
    exit 1
fi

CFLAGS=(-mabi=32 -mips32 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic)

echo "[DUAL_CORE_E2E] Compiling dual-core SMP Boot ROM firmware -> ${RUN_DIR}/boot_rom.hex"
"${CC}" "${CFLAGS[@]}" \
    -T "${SCRIPT_DIR}/bootrom.ld" \
    -Wl,-Map,"${RUN_DIR}/boot_rom.map" \
    "${SCRIPT_DIR}/bootrom_dual_core_start.s" \
    "${SCRIPT_DIR}/bootrom_dual_core_ddr4ip.c" \
    -o "${RUN_DIR}/boot_rom.elf"

"${OBJCOPY}" -O binary "${RUN_DIR}/boot_rom.elf" "${RUN_DIR}/boot_rom.bin"
python3 "${ROOT_DIR}/tb/soc_test/fw/common/elf2hex.py" \
    "${RUN_DIR}/boot_rom.bin" "${RUN_DIR}/boot_rom.hex"

echo "[DUAL_CORE_E2E] Boot ROM words: $(wc -l < "${RUN_DIR}/boot_rom.hex") (SHA256: $(sha256sum "${RUN_DIR}/boot_rom.hex" | awk '{print $1}'))"

export MODULES_PAGER=cat PAGER=cat TERM=dumb
if [ -f /etc/profile.d/modules.sh ]; then
    # shellcheck disable=SC1091
    source /etc/profile.d/modules.sh
    if [ -d /tool/module ]; then
        module use /tool/module
    fi
    module load vcs
fi

VCS_BIN="${VCS_BIN:-$(command -v vcs || echo /data/disk/vcs/X-2025.06/bin/vcs)}"

RUNNER=()
if [ -x "${EDA_RUNNER}" ]; then
    RUNNER=("${EDA_RUNNER}")
fi

echo "[DUAL_CORE_E2E] Compiling soc_chip_top (filelists/synth.f, +define+SOC_USE_COMMERCIAL_DDR4_IP) with VCS..."
(
    cd "${ROOT_DIR}"
    "${RUNNER[@]}" "${VCS_BIN}" -full64 -sverilog -timescale=1ns/1ps \
        -j"${VCS_JOBS}" \
        -assert svaext \
        +define+SOC_USE_COMMERCIAL_DDR4_IP \
        +define+SOC_PRODUCT_BOOT_ENABLE=1 \
        +define+SOC_MMU_ENABLE=1 \
        +define+SOC_L2_CACHING \
        +define+SOC_L2_WB_4WAY \
        -f "${ROOT_DIR}/filelists/synth.f" \
        "${ROOT_DIR}/tb/ddr4ip/models/ddr4_jedec_dram_model.sv" \
        "${ROOT_DIR}/tb/ddr4ip/sva/ddr4_jedec_sva.sv" \
        "${ROOT_DIR}/tb/ddr4ip/sva/dfi4_protocol_sva.sv" \
        "${SCRIPT_DIR}/tb_soc_dual_core_ddr4ip_e2e.sv" \
        -Mdir="${RUN_DIR}/csrc" \
        -o "${RUN_DIR}/simv" \
        -l "${RUN_DIR}/compile.log"
)

echo "[DUAL_CORE_E2E] Running full-chip soc_chip_top Dual-Core SMP simulation..."
(
    cd "${RUN_DIR}"
    "${RUNNER[@]}" "${RUN_DIR}/simv" -no_save \
        +BOOT_ROM_HEX="${RUN_DIR}/boot_rom.hex" \
        -l "${RUN_DIR}/sim.log"
)

if ! grep -q "DDR4IP_DUAL_CORE_SMP: PASS" "${RUN_DIR}/sim.log"; then
    echo "[DUAL_CORE_E2E] FAIL: Missing CPU UART pass banner (see ${RUN_DIR}/sim.log)" >&2
    exit 1
fi
if ! grep -q "RESULT: PASS (DDR4IP_DUAL_CORE_SMP)" "${RUN_DIR}/sim.log"; then
    echo "[DUAL_CORE_E2E] FAIL: Missing TB signoff pass marker (see ${RUN_DIR}/sim.log)" >&2
    exit 1
fi
if grep -qE "\[DDR4_SVA\]|\[DFI4_SVA\]|TIMING/PROTOCOL VIOLATION|\[TB_FAIL\]|\[CPU\]\[FAIL\]" "${RUN_DIR}/sim.log"; then
    echo "[DUAL_CORE_E2E] FAIL: SVA, JEDEC timing, or CPU error detected in ${RUN_DIR}/sim.log" >&2
    exit 1
fi

echo "======================================================================"
echo " [DUAL_CORE_E2E] GATE PASS: soc_chip_top Dual-Core SMP + DDR4-1600 IP"
echo "======================================================================"
