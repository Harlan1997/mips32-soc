#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
LINUX_SOURCE_DIR=${LINUX_SOURCE_DIR:-"${ROOT_DIR}/third_party/linux"}
BUILD_DIR=${BUILD_DIR:-"${ROOT_DIR}/build/linux_boot/gateway_smp"}
CROSS_COMPILE=${CROSS_COMPILE:-mips64-linux-gnu-}
JOBS=${JOBS:-1}
KERNEL_PHYSICAL_START=${KERNEL_PHYSICAL_START:-0x88800000}

BUILD_DIR=$(realpath -m "${BUILD_DIR}")
mkdir -p "${BUILD_DIR}/kernel"

# Apply both VIC irqchip and dual-core apb_smp_ctrl SMP overlays
chmod +x "${ROOT_DIR}/scripts/linux/apply_mips32_soc_vic.sh"
chmod +x "${ROOT_DIR}/scripts/linux/apply_mips32_soc_smp.sh"
LINUX_SOURCE_DIR="${LINUX_SOURCE_DIR}" "${ROOT_DIR}/scripts/linux/apply_mips32_soc_vic.sh"
LINUX_SOURCE_DIR="${LINUX_SOURCE_DIR}" "${ROOT_DIR}/scripts/linux/apply_mips32_soc_smp.sh"

scripts_config="${LINUX_SOURCE_DIR}/scripts/config"
test -x "${scripts_config}"

if [[ ! -f "${BUILD_DIR}/kernel/.config" ]]; then
    make -C "${LINUX_SOURCE_DIR}" O="${BUILD_DIR}/kernel" \
        ARCH=mips CROSS_COMPILE="${CROSS_COMPILE}" 32r2el_defconfig
fi

"${scripts_config}" --file "${BUILD_DIR}/kernel/.config" \
    --enable CONFIG_SMP \
    --set-val CONFIG_NR_CPUS 2 \
    --enable CONFIG_CRASH_DUMP \
    --set-val CONFIG_PHYSICAL_START "${KERNEL_PHYSICAL_START}" \
    --enable CONFIG_SERIAL_8250 \
    --enable CONFIG_SERIAL_8250_CONSOLE \
    --enable CONFIG_MIPS32_SOC_VIC \
    --enable CONFIG_GPIOLIB \
    --enable CONFIG_GPIO_GENERIC_PLATFORM \
    --enable CONFIG_NET \
    --enable CONFIG_INET \
    --enable CONFIG_NETDEVICES \
    --enable CONFIG_ETHERNET \
    --enable CONFIG_NET_VENDOR_OPENCORES \
    --enable CONFIG_ETHOC \
    --enable CONFIG_PHYLIB \
    --enable CONFIG_I2C \
    --enable CONFIG_I2C_CHARDEV \
    --enable CONFIG_I2C_OCORES \
    --enable CONFIG_DEVTMPFS \
    --enable CONFIG_DEVTMPFS_MOUNT \
    --disable CONFIG_MODULES \
    --disable CONFIG_DEBUG_INFO

make -C "${LINUX_SOURCE_DIR}" O="${BUILD_DIR}/kernel" \
    ARCH=mips CROSS_COMPILE="${CROSS_COMPILE}" olddefconfig

make -C "${LINUX_SOURCE_DIR}" O="${BUILD_DIR}/kernel" \
    ARCH=mips CROSS_COMPILE="${CROSS_COMPILE}" -j"${JOBS}" vmlinux scripts_dtc

"${BUILD_DIR}/kernel/scripts/dtc/dtc" -I dts -O dtb \
    -o "${BUILD_DIR}/mips32_soc_gateway_smp.dtb" \
    "${SCRIPT_DIR}/mips32_soc_gateway_smp.dts"

# Compile dual-core spin-table bootrom
entry=$(${CROSS_COMPILE}readelf -h "${BUILD_DIR}/kernel/vmlinux" | awk '/Entry point address:/ {print $NF}')
"${CROSS_COMPILE}gcc" -EL -mabi=32 -march=mips32r2 -mno-abicalls -fno-pic \
    -nostdlib -nostartfiles -nodefaultlibs -DKERNEL_ENTRY="${entry}" \
    -DDTB_LOAD_VIRTUAL=0x89f00000 -DRNG_ENV_LOAD_VIRTUAL=0x89d00000 \
    -Wl,-T,"${SCRIPT_DIR}/rtl_bootrom.ld" \
    -o "${BUILD_DIR}/bootrom_smp.elf" "${SCRIPT_DIR}/rtl_bootrom_smp.S"

# Verify required SMP + gateway driver symbols are linked into vmlinux
grep -q " register_mips32_soc_smp_ops$" "${BUILD_DIR}/kernel/System.map"
grep -q " ethoc_probe$" "${BUILD_DIR}/kernel/System.map"
grep -q " ocores_i2c_probe$" "${BUILD_DIR}/kernel/System.map"

echo "GATEWAY_SMP_LINUX_BUILD_PASS (vmlinux=${BUILD_DIR}/kernel/vmlinux, dtb=${BUILD_DIR}/mips32_soc_gateway_smp.dtb, entry=${entry})"
