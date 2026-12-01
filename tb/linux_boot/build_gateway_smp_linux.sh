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
mkdir -p "${BUILD_DIR}/kernel" "${BUILD_DIR}/rootfs"

# Build standalone MIPS32 O32 static /init for Gateway SMP userspace checks
"${CROSS_COMPILE}gcc" -EL -mabi=32 -march=mips32r2 -mno-abicalls -fno-pic \
    -O2 -ffreestanding -fno-builtin -nostdlib -nostartfiles -nodefaultlibs -static \
    -Wl,-e,_start -Wl,--build-id=none \
    -o "${BUILD_DIR}/rootfs/init" "${SCRIPT_DIR}/gateway_smp_init.c"
chmod 0755 "${BUILD_DIR}/rootfs/init"

cat > "${BUILD_DIR}/initramfs.list" <<EOF
dir /dev 0755 0 0
nod /dev/console 0600 0 0 c 5 1
nod /dev/ttyS0 0600 0 0 c 4 64
dir /sys 0755 0 0
dir /proc 0755 0 0
file /init ${BUILD_DIR}/rootfs/init 0755 0 0
EOF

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
    --enable CONFIG_BLK_DEV_INITRD \
    --enable CONFIG_INITRAMFS_COMPRESSION_NONE \
    --set-str CONFIG_INITRAMFS_SOURCE "${BUILD_DIR}/initramfs.list" \
    --disable CONFIG_MODULES \
    --disable CONFIG_DEBUG_INFO \
    --disable CONFIG_DEBUG_FS \
    --disable CONFIG_BLOCK \
    --disable CONFIG_BLK_DEV \
    --disable CONFIG_PPS \
    --disable CONFIG_FUSE_FS \
    --disable CONFIG_NFS_FS \
    --disable CONFIG_NETWORK_FILESYSTEMS \
    --disable CONFIG_EXT4_FS \
    --disable CONFIG_MTD \
    --disable CONFIG_MMC \
    --disable CONFIG_SPI \
    --disable CONFIG_SCSI \
    --disable CONFIG_ATA \
    --disable CONFIG_USB_SUPPORT \
    --disable CONFIG_DRM \
    --disable CONFIG_SOUND \
    --disable CONFIG_PCI \
    --disable CONFIG_WLAN \
    --disable CONFIG_WIRELESS \
    --disable CONFIG_NET_DSA \
    --disable CONFIG_9P_FS \
    --disable CONFIG_HID \
    --disable CONFIG_INPUT \
    --disable CONFIG_VT \
    --disable CONFIG_LEGACY_PTYS \
    --disable CONFIG_VGA_ARB \
    --disable CONFIG_BPF_SYSCALL \
    --disable CONFIG_CRYPTO_MANAGER_DISABLE_TESTS \
    --enable CONFIG_CRYPTO_MANAGER_DISABLE_TESTS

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
