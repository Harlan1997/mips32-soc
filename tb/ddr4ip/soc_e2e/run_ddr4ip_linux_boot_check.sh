#!/usr/bin/env bash
# =============================================================================
# File: run_ddr4ip_linux_boot_check.sh
# Description:
#   Bounded real Linux 6.6 SMP boot milestone check on full-chip `soc_chip_top`
#   + Commercial DDR4-1600 IP (x40 SECDED ECC) + pin-level JEDEC DRAM + SVA.
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
IMG_DIR="${IMG_DIR:-${ROOT_DIR}/build/linux_boot/gateway_smp_rtl_boot_v202/image}"
RUN_DIR="${RUN_DIR:-${ROOT_DIR}/build/ddr4ip_linux_boot}"
MAX_CYCLES="${MAX_CYCLES:-2000000}"
VCS_JOBS="${VCS_JOBS:-2}"
EDA_RUNNER="${EDA_RUNNER:-${ROOT_DIR}/scripts/run_eda_cgroup.sh}"

if [[ ! -s "${IMG_DIR}/ddr.bin" ]]; then
    echo "ERROR: Missing ${IMG_DIR}/ddr.bin" >&2
    exit 1
fi

mkdir -p "${RUN_DIR}"

CROSS_COMPILE="${CROSS_COMPILE:-mips64-linux-gnu-}"
CC="${CROSS_COMPILE}gcc"
OBJCOPY="${CROSS_COMPILE}objcopy"

echo "[LINUX_DDR4IP] Building bootrom_linux_ddr4ip.S (polls DDR4 init_done before kernel jump)..."
"${CC}" -mabi=32 -mips32 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
    -DKERNEL_ENTRY=0x88e14154 \
    -DDTB_LOAD_VIRTUAL=0x89f00000 \
    -DRNG_ENV_LOAD_VIRTUAL=0x89d00000 \
    -T "${ROOT_DIR}/tb/linux_boot/rtl_bootrom.ld" \
    "${SCRIPT_DIR}/bootrom_linux_ddr4ip.S" \
    -o "${RUN_DIR}/bootrom.elf"
"${OBJCOPY}" -O binary "${RUN_DIR}/bootrom.elf" "${RUN_DIR}/bootrom.bin"
python3 "${ROOT_DIR}/tb/soc_test/fw/common/elf2hex.py" "${RUN_DIR}/bootrom.bin" "${RUN_DIR}/bootrom.hex"

if [[ ! -s "${RUN_DIR}/ddr_ecc_sparse.hex" || "${IMG_DIR}/ddr.bin" -nt "${RUN_DIR}/ddr_ecc_sparse.hex" ]]; then
    echo "[LINUX_DDR4IP] Generating sparse Hsiao (39,32) ECC preload image from ddr.bin..."
    python3 - "${IMG_DIR}/ddr.bin" "${RUN_DIR}/ddr_ecc_sparse.hex" <<'PY'
import struct, sys

H_COLS = [
    0x07, 0x0B, 0x13, 0x23, 0x43, 0x0D, 0x15, 0x25,
    0x45, 0x19, 0x29, 0x49, 0x31, 0x51, 0x61, 0x0E,
    0x16, 0x26, 0x46, 0x1A, 0x2A, 0x4A, 0x32, 0x52,
    0x62, 0x1C, 0x2C, 0x4C, 0x34, 0x54, 0x64, 0x38,
]

# Precompute 4 x 256-entry byte LUTs for fast exact Hsiao (39,32) encoding
LUT = []
for b_idx in range(4):
    tbl = [0] * 256
    for val in range(256):
        c = 0
        for bit in range(8):
            if (val >> bit) & 1:
                c ^= H_COLS[b_idx * 8 + bit]
        tbl[val] = c
    LUT.append(tbl)

src_path, dst_path = sys.argv[1], sys.argv[2]
data = open(src_path, "rb").read()
count = 0
with open(dst_path, "w") as out:
    for off in range(0, len(data), 4):
        w, = struct.unpack_from("<I", data, off)
        if w != 0:
            chk = (LUT[0][w & 0xFF] ^
                   LUT[1][(w >> 8) & 0xFF] ^
                   LUT[2][(w >> 16) & 0xFF] ^
                   LUT[3][(w >> 24) & 0xFF])
            code = (chk << 32) | w
            out.write(f"{off:08x} {code:010x}\n")
            count += 1
print(f"[LINUX_DDR4IP] Wrote {count} non-zero Hsiao(39,32) ECC words -> {dst_path}")
PY
fi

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

echo "[LINUX_DDR4IP] Compiling soc_chip_top Linux boot TB with VCS..."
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
        "${SCRIPT_DIR}/tb_soc_linux_ddr4ip_boot.sv" \
        -Mdir="${RUN_DIR}/csrc" \
        -o "${RUN_DIR}/simv" \
        -l "${RUN_DIR}/compile.log"
)

echo "[LINUX_DDR4IP] Running bounded Linux 6.6 SMP boot (max ${MAX_CYCLES} DFI cycles)..."
(
    cd "${RUN_DIR}"
    "${RUNNER[@]}" "${RUN_DIR}/simv" -no_save \
        +BOOT_ROM_HEX="${RUN_DIR}/bootrom.hex" \
        +DDR_ECC_SPARSE="${RUN_DIR}/ddr_ecc_sparse.hex" \
        +MAX_CYCLES="${MAX_CYCLES}" \
        -l "${RUN_DIR}/sim.log"
)
