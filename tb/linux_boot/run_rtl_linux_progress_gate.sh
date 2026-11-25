#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
CROSS_COMPILE=${CROSS_COMPILE:-mips64-linux-gnu-}
DTC=${DTC:-}
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/linux_boot/rtl_progress_gate"}
RUN_DIR=$(realpath -m "${RUN_DIR}")
HOST_TIMEOUT=${HOST_TIMEOUT:-180s}
RTL_CYCLE_LIMIT=${RTL_CYCLE_LIMIT:-1000000}
LINUX_TRACE_LIMIT=${LINUX_TRACE_LIMIT:-${RTL_CYCLE_LIMIT}}
# The testbench clock is 10 ns. Keep the simulation bound aligned with the
# requested cycle limit so strict userspace gates terminate normally.
LINUX_TIMEOUT_NS=${LINUX_TIMEOUT_NS:-$((RTL_CYCLE_LIMIT * 10))}
LINUX_TIMEOUT_CYCLES=${LINUX_TIMEOUT_CYCLES:-${RTL_CYCLE_LIMIT}}
LINUX_TIMEOUT_GRACE_CYCLES=${LINUX_TIMEOUT_GRACE_CYCLES:-2}
RTL_SIM_SEED=${RTL_SIM_SEED:-}
# Keep the default bounded because this runner invokes both the Linux build and
# VCS. Use JOBS=2+ only on a host with enough memory.
JOBS=${JOBS:-1}
KERNEL_PHYSICAL_START=${KERNEL_PHYSICAL_START:-0x88800000}
LINUX_PROFILE=${LINUX_PROFILE:-generic}
LINUX_GUEST_CPPFLAGS=${LINUX_GUEST_CPPFLAGS:-}
# Optional guest probes must contribute a required marker to the gate. Keep
# the generic profile unchanged unless the FPU ABI probe was explicitly built.
LINUX_FPU_ABI_REQUIRED=0
if [[ " ${LINUX_GUEST_CPPFLAGS} " == *"SOC_LINUX_FPU_ABI"* ]]; then
    LINUX_FPU_ABI_REQUIRED=1
fi
LINUX_FPU_SIGNAL_ABI_REQUIRED=0
if [[ " ${LINUX_GUEST_CPPFLAGS} " == *"SOC_LINUX_FPU_SIGNAL_ABI"* ]]; then
    LINUX_FPU_SIGNAL_ABI_REQUIRED=1
fi
LINUX_FPU_LEGACY_SIGNAL_ABI_REQUIRED=0
if [[ " ${LINUX_GUEST_CPPFLAGS} " == *"SOC_LINUX_FPU_LEGACY_SIGNAL_ABI"* ]]; then
    LINUX_FPU_LEGACY_SIGNAL_ABI_REQUIRED=1
fi
LINUX_VCS_EXTRA_ARGS=${LINUX_VCS_EXTRA_ARGS:-}
LINUX_DELAY_TRACE=${LINUX_DELAY_TRACE:-0}
LINUX_DELAY_TRACE_LIMIT=${LINUX_DELAY_TRACE_LIMIT:-256}
LINUX_DELAY_TRACE_START=${LINUX_DELAY_TRACE_START:-892434e0}
LINUX_DELAY_TRACE_END=${LINUX_DELAY_TRACE_END:-892434e4}
LINUX_DELAY_TRACE_CYCLE_START=${LINUX_DELAY_TRACE_CYCLE_START:-0}
LINUX_DELAY_TRACE_CYCLE_END=${LINUX_DELAY_TRACE_CYCLE_END:-0}
LINUX_GPR_TRACE=${LINUX_GPR_TRACE:-0}
LINUX_GPR_TRACE_LIMIT=${LINUX_GPR_TRACE_LIMIT:-256}
LINUX_GPR_TRACE_REG=${LINUX_GPR_TRACE_REG:-16}
LINUX_GPR_TRACE_CYCLE_START=${LINUX_GPR_TRACE_CYCLE_START:-0}
LINUX_GPR_TRACE_CYCLE_END=${LINUX_GPR_TRACE_CYCLE_END:-0}
LINUX_GPR_TRACE_VALUE=${LINUX_GPR_TRACE_VALUE:-}
LINUX_FORWARD_TRACE=${LINUX_FORWARD_TRACE:-0}
LINUX_FORWARD_TRACE_LIMIT=${LINUX_FORWARD_TRACE_LIMIT:-32}
LINUX_FORWARD_TRACE_START=${LINUX_FORWARD_TRACE_START:-0}
LINUX_FORWARD_TRACE_END=${LINUX_FORWARD_TRACE_END:-0}
LINUX_FORWARD_TRACE_CYCLE_START=${LINUX_FORWARD_TRACE_CYCLE_START:-0}
LINUX_FORWARD_TRACE_CYCLE_END=${LINUX_FORWARD_TRACE_CYCLE_END:-0}
LINUX_TARGET_DSIDE_TRACE=${LINUX_TARGET_DSIDE_TRACE:-0}
LINUX_TARGET_DSIDE_TRACE_LIMIT=${LINUX_TARGET_DSIDE_TRACE_LIMIT:-160}
LINUX_TARGET_TRACE_LINE=${LINUX_TARGET_TRACE_LINE:-40133b}
LINUX_TARGET_TRACE_CYCLE_START=${LINUX_TARGET_TRACE_CYCLE_START:-0}
LINUX_TARGET_TRACE_CYCLE_END=${LINUX_TARGET_TRACE_CYCLE_END:-0}
LINUX_MEMORY_OWNER_TRACE=${LINUX_MEMORY_OWNER_TRACE:-0}
LINUX_MEMORY_OWNER_TRACE_LIMIT=${LINUX_MEMORY_OWNER_TRACE_LIMIT:-512}
export LINUX_MEMORY_OWNER_TRACE LINUX_MEMORY_OWNER_TRACE_LIMIT
# Explicit simulation-only owner probes (for example DCACHE_ARRAY_TRACE).
# This keeps extra diagnostics reproducible and visible in the run manifest.
LINUX_OWNER_TRACE_SIM_ARGS=${LINUX_OWNER_TRACE_SIM_ARGS:-}
LINUX_UART_TRACE=${LINUX_UART_TRACE:-0}
LINUX_UART_TRACE_LIMIT=${LINUX_UART_TRACE_LIMIT:-256}
LINUX_UART_TRACE_CYCLE_START=${LINUX_UART_TRACE_CYCLE_START:-0}
LINUX_UART_TRACE_CYCLE_END=${LINUX_UART_TRACE_CYCLE_END:-0}
LINUX_UART_TRANSCRIPT=${LINUX_UART_TRANSCRIPT:-}
LINUX_TERMINAL_STOP=${LINUX_TERMINAL_STOP:-0}
LINUX_APB_TRACE=${LINUX_APB_TRACE:-0}
LINUX_APB_TRACE_LIMIT=${LINUX_APB_TRACE_LIMIT:-512}
LINUX_APB_TRACE_CYCLE_START=${LINUX_APB_TRACE_CYCLE_START:-0}
LINUX_APB_TRACE_CYCLE_END=${LINUX_APB_TRACE_CYCLE_END:-0}
LINUX_APB_SELECT_TRACE=${LINUX_APB_SELECT_TRACE:-0}
LINUX_APB_SELECT_TRACE_LIMIT=${LINUX_APB_SELECT_TRACE_LIMIT:-512}
LINUX_APB_SELECT_TRACE_CYCLE_START=${LINUX_APB_SELECT_TRACE_CYCLE_START:-0}
LINUX_APB_SELECT_TRACE_CYCLE_END=${LINUX_APB_SELECT_TRACE_CYCLE_END:-0}
LINUX_VIC_TRACE=${LINUX_VIC_TRACE:-0}
LINUX_VIC_TRACE_LIMIT=${LINUX_VIC_TRACE_LIMIT:-256}
LINUX_VIC_TRACE_CYCLE_START=${LINUX_VIC_TRACE_CYCLE_START:-0}
LINUX_VIC_TRACE_CYCLE_END=${LINUX_VIC_TRACE_CYCLE_END:-0}
LINUX_VIC_ACCEPT_TRACE=${LINUX_VIC_ACCEPT_TRACE:-0}
LINUX_VIC_ACCEPT_TRACE_LIMIT=${LINUX_VIC_ACCEPT_TRACE_LIMIT:-256}
LINUX_VIC_ACCEPT_TRACE_CYCLE_START=${LINUX_VIC_ACCEPT_TRACE_CYCLE_START:-0}
LINUX_VIC_ACCEPT_TRACE_CYCLE_END=${LINUX_VIC_ACCEPT_TRACE_CYCLE_END:-0}
LINUX_EXCEPTION_TRACE=${LINUX_EXCEPTION_TRACE:-0}
LINUX_EXCEPTION_TRACE_LIMIT=${LINUX_EXCEPTION_TRACE_LIMIT:-256}
LINUX_EXCEPTION_TRACE_CYCLE_START=${LINUX_EXCEPTION_TRACE_CYCLE_START:-0}
LINUX_EXCEPTION_TRACE_CYCLE_END=${LINUX_EXCEPTION_TRACE_CYCLE_END:-0}
LINUX_WB_TRACE=${LINUX_WB_TRACE:-0}
LINUX_WB_TRACE_LIMIT=${LINUX_WB_TRACE_LIMIT:-256}
LINUX_WB_TRACE_CYCLE_START=${LINUX_WB_TRACE_CYCLE_START:-0}
LINUX_WB_TRACE_CYCLE_END=${LINUX_WB_TRACE_CYCLE_END:-0}
LINUX_MODE_TRACE=${LINUX_MODE_TRACE:-0}
LINUX_MODE_TRACE_LIMIT=${LINUX_MODE_TRACE_LIMIT:-64}
LINUX_MODE_TRACE_CYCLE_START=${LINUX_MODE_TRACE_CYCLE_START:-0}
LINUX_MODE_TRACE_CYCLE_END=${LINUX_MODE_TRACE_CYCLE_END:-0}
LINUX_PANIC_TRACE=${LINUX_PANIC_TRACE:-0}
LINUX_PANIC_TRACE_LIMIT=${LINUX_PANIC_TRACE_LIMIT:-32}
LINUX_PANIC_TRACE_START=${LINUX_PANIC_TRACE_START:-}
LINUX_PANIC_TRACE_END=${LINUX_PANIC_TRACE_END:-}
LINUX_CACHE_OWNER_TRACE=${LINUX_CACHE_OWNER_TRACE:-0}
LINUX_CACHE_OWNER_TRACE_LIMIT=${LINUX_CACHE_OWNER_TRACE_LIMIT:-256}
LINUX_RETIRE_TRACE=${LINUX_RETIRE_TRACE:-0}
LINUX_RETIRE_TRACE_MAX_RECORDS=${LINUX_RETIRE_TRACE_MAX_RECORDS:-1000000}
LINUX_RETIRE_TRACE_STOP_AT_MAX=${LINUX_RETIRE_TRACE_STOP_AT_MAX:-0}
LINUX_RETIRE_TRACE_COMPACT_FPR=${LINUX_RETIRE_TRACE_COMPACT_FPR:-0}
LINUX_RETIRE_TRACE_PATH=${LINUX_RETIRE_TRACE_PATH:-}
LINUX_RETIRE_TRACE_FLUSH=${LINUX_RETIRE_TRACE_FLUSH:-auto}
LINUX_COUNT_SCHEDULE_PATH=${LINUX_COUNT_SCHEDULE_PATH:-}
LINUX_COUNT_SCHEDULE_START_PC=${LINUX_COUNT_SCHEDULE_START_PC:-}
LINUX_TIMER_PENDING_SCHEDULE_PATH=${LINUX_TIMER_PENDING_SCHEDULE_PATH:-}
LINUX_TIMER_PENDING_SCHEDULE_START_PC=${LINUX_TIMER_PENDING_SCHEDULE_START_PC:-}
LINUX_TIMER_TRACE_PATH=${LINUX_TIMER_TRACE_PATH:-}
LINUX_RANDOM_SCHEDULE_PATH=${LINUX_RANDOM_SCHEDULE_PATH:-}
LINUX_RANDOM_SCHEDULE_START_PC=${LINUX_RANDOM_SCHEDULE_START_PC:-}
LINUX_CYCLE_SCHEDULE_PATH=${LINUX_CYCLE_SCHEDULE_PATH:-}
LINUX_CYCLE_SCHEDULE_START_PC=${LINUX_CYCLE_SCHEDULE_START_PC:-}
LINUX_CYCLE_SCHEDULE_INTERVAL=${LINUX_CYCLE_SCHEDULE_INTERVAL:-8}
LINUX_UART_APB_SCHEDULE_PATH=${LINUX_UART_APB_SCHEDULE_PATH:-}
LINUX_IRQ_SCHEDULE_PATH=${LINUX_IRQ_SCHEDULE_PATH:-}
LINUX_IRQ_SCHEDULE_START_PC=${LINUX_IRQ_SCHEDULE_START_PC:-}
LINUX_REFILL_TRACE=${LINUX_REFILL_TRACE:-0}
LINUX_PROGRESS_TRACE=${LINUX_PROGRESS_TRACE:-1}
LINUX_STALL_TRACE=${LINUX_STALL_TRACE:-0}
LINUX_STALL_TRACE_LIMIT=${LINUX_STALL_TRACE_LIMIT:-256}
LINUX_STALL_TRACE_CYCLE_START=${LINUX_STALL_TRACE_CYCLE_START:-0}
LINUX_STALL_TRACE_PC=${LINUX_STALL_TRACE_PC:-0}
LINUX_REQUIRE_PROGRESS=${LINUX_REQUIRE_PROGRESS:-1}
LINUX_REQUIRE_USERSPACE=${LINUX_REQUIRE_USERSPACE:-0}
LINUX_ALLOW_MARKER_RECOVERY=${LINUX_ALLOW_MARKER_RECOVERY:-0}
LINUX_EXCEPTION_TRACE=${LINUX_EXCEPTION_TRACE:-0}
LINUX_EXCEPTION_TRACE_LIMIT=${LINUX_EXCEPTION_TRACE_LIMIT:-256}
LINUX_EXCEPTION_FRAME_TRACE=${LINUX_EXCEPTION_FRAME_TRACE:-0}
LINUX_EXCEPTION_FRAME_TRACE_LIMIT=${LINUX_EXCEPTION_FRAME_TRACE_LIMIT:-64}
LINUX_EXCEPTION_FRAME_TRACE_CYCLE_START=${LINUX_EXCEPTION_FRAME_TRACE_CYCLE_START:-0}
LINUX_EXCEPTION_FRAME_TRACE_CYCLE_END=${LINUX_EXCEPTION_FRAME_TRACE_CYCLE_END:-0}
LINUX_EBASE_TRACE=${LINUX_EBASE_TRACE:-0}
LINUX_WB_TRACE=${LINUX_WB_TRACE:-0}
LINUX_EBASE_TRACE_LIMIT=${LINUX_EBASE_TRACE_LIMIT:-64}
LINUX_WB_TRACE_LIMIT=${LINUX_WB_TRACE_LIMIT:-256}
LINUX_MODE_TRACE=${LINUX_MODE_TRACE:-0}
LINUX_MODE_TRACE_LIMIT=${LINUX_MODE_TRACE_LIMIT:-64}
LINUX_PC_TRACE=${LINUX_PC_TRACE:-0}
LINUX_PC_TRACE_LIMIT=${LINUX_PC_TRACE_LIMIT:-256}
LINUX_PC_TRACE_RETIRE_ONLY=${LINUX_PC_TRACE_RETIRE_ONLY:-0}
LINUX_PC_TRACE_SYMBOL=${LINUX_PC_TRACE_SYMBOL:-kernel_init}
LINUX_PC_TRACE_START=${LINUX_PC_TRACE_START:-}
LINUX_PC_TRACE_END=${LINUX_PC_TRACE_END:-}
LINUX_PC_TRACE_CYCLE_START=${LINUX_PC_TRACE_CYCLE_START:-0}
LINUX_PC_TRACE_CYCLE_END=${LINUX_PC_TRACE_CYCLE_END:-0}
LINUX_WAIT_TRACE=${LINUX_WAIT_TRACE:-0}
LINUX_WAIT_TRACE_LIMIT=${LINUX_WAIT_TRACE_LIMIT:-256}
LINUX_TIMER_HEARTBEAT=${LINUX_TIMER_HEARTBEAT:-0}
LINUX_TLB_TRACE=${LINUX_TLB_TRACE:-0}
LINUX_TLB_TRACE_LIMIT=${LINUX_TLB_TRACE_LIMIT:-256}
LINUX_TLB_TRACE_CYCLE_START=${LINUX_TLB_TRACE_CYCLE_START:-0}
LINUX_TLB_TRACE_CYCLE_END=${LINUX_TLB_TRACE_CYCLE_END:-0}
LINUX_FAULT_TRACE=${LINUX_FAULT_TRACE:-0}
LINUX_FAULT_TRACE_LIMIT=${LINUX_FAULT_TRACE_LIMIT:-256}
LINUX_FAULT_TRACE_START=${LINUX_FAULT_TRACE_START:-c0000000}
LINUX_FAULT_TRACE_END=${LINUX_FAULT_TRACE_END:-c0010000}
LINUX_FAULT_TRACE_CYCLE_START=${LINUX_FAULT_TRACE_CYCLE_START:-0}
LINUX_FAULT_TRACE_CYCLE_END=${LINUX_FAULT_TRACE_CYCLE_END:-0}
LINUX_VECTOR_TRACE=${LINUX_VECTOR_TRACE:-0}
LINUX_VECTOR_TRACE_LIMIT=${LINUX_VECTOR_TRACE_LIMIT:-1000}
LINUX_CACHEOP_TRACE_LIMIT=${LINUX_CACHEOP_TRACE_LIMIT:-0}
LINUX_CACHEOP_TRACE_LINE=${LINUX_CACHEOP_TRACE_LINE:-}
LINUX_CP0_TRACE_LIMIT=${LINUX_CP0_TRACE_LIMIT:-0}
LINUX_CP0_OP_TRACE=${LINUX_CP0_OP_TRACE:-0}
LINUX_CP0_OP_TRACE_LIMIT=${LINUX_CP0_OP_TRACE_LIMIT:-1024}
LINUX_CP0_OP_TRACE_CYCLE_START=${LINUX_CP0_OP_TRACE_CYCLE_START:-0}
LINUX_CP0_OP_TRACE_CYCLE_END=${LINUX_CP0_OP_TRACE_CYCLE_END:-0}
LINUX_CP0_READ_TRACE_LIMIT=${LINUX_CP0_READ_TRACE_LIMIT:-0}
LINUX_CP0_READ_TRACE_CYCLE_START=${LINUX_CP0_READ_TRACE_CYCLE_START:-0}
LINUX_CP0_READ_TRACE_CYCLE_END=${LINUX_CP0_READ_TRACE_CYCLE_END:-0}
export LINUX_TIMER_HEARTBEAT LINUX_CP0_TRACE_LIMIT
LINUX_VECTOR_LINE_TRACE=${LINUX_VECTOR_LINE_TRACE:-0}
LINUX_VECTOR_LINE_TRACE_LIMIT=${LINUX_VECTOR_LINE_TRACE_LIMIT:-256}
LINUX_VECTOR_LINE=${LINUX_VECTOR_LINE:-470410}
LINUX_FOCUS_TRACE=${LINUX_FOCUS_TRACE:-0}
LINUX_FOCUS_TRACE_LIMIT=${LINUX_FOCUS_TRACE_LIMIT:-16384}
LINUX_FOCUS_TRACE_TARGET_ONLY=${LINUX_FOCUS_TRACE_TARGET_ONLY:-1}
LINUX_FOCUS_TRACE_CYCLE_START=${LINUX_FOCUS_TRACE_CYCLE_START:-0}
LINUX_FOCUS_TRACE_CYCLE_END=${LINUX_FOCUS_TRACE_CYCLE_END:-0}
LINUX_FOCUS_TRACE_START=${LINUX_FOCUS_TRACE_START:-88a35000}
LINUX_FOCUS_TRACE_END=${LINUX_FOCUS_TRACE_END:-88a40000}
SKIP_LINUX_BUILD=${SKIP_LINUX_BUILD:-0}
KERNEL_INPUT=${KERNEL:-}
LINUX_IMAGE_DIR=${LINUX_IMAGE_DIR:-}
REUSE_LINUX_IMAGE=${REUSE_LINUX_IMAGE:-0}
LINUX_RNG_SEED=${LINUX_RNG_SEED:-}

if [[ "${REUSE_LINUX_IMAGE}" == "1" && -z "${LINUX_IMAGE_DIR}" ]]; then
    echo "RTL Linux progress gate: REUSE_LINUX_IMAGE=1 requires LINUX_IMAGE_DIR=/path/to/image" >&2
    exit 2
fi

# Progress is the evidence source for the post-reset progress criterion.  Do
# not spend a long simulator run only to reject it after completion when the
# caller explicitly disabled that trace.
if [[ "${LINUX_REQUIRE_PROGRESS}" == "1" &&
      "${LINUX_PROGRESS_TRACE}" != "1" ]]; then
    echo "RTL Linux progress gate: LINUX_REQUIRE_PROGRESS=1 requires LINUX_PROGRESS_TRACE=1" >&2
    exit 2
fi
if ! [[ "${LINUX_TIMEOUT_NS}" =~ ^[1-9][0-9]*$ ]]; then
    echo "RTL Linux progress gate: LINUX_TIMEOUT_NS must be a positive integer: ${LINUX_TIMEOUT_NS}" >&2
    exit 2
fi
if ! [[ "${LINUX_TIMEOUT_CYCLES}" =~ ^[1-9][0-9]*$ ]]; then
    echo "RTL Linux progress gate: LINUX_TIMEOUT_CYCLES must be a positive integer: ${LINUX_TIMEOUT_CYCLES}" >&2
    exit 2
fi

# VCS warns and may truncate a %h plusarg when the payload includes 0x.
# Normalize trace addresses before forwarding them to the Verilog testbench.
strip_hex_prefix() {
    local value=${1:-}
    value=${value#0x}
    value=${value#0X}
    printf '%s' "${value}"
}

mkdir -p "${RUN_DIR}"

# Build a self-contained relocated image. A paired configuration gate may
# provide one already-validated image directory for both runs.
image_dir=${LINUX_IMAGE_DIR:-${RUN_DIR}/image}
image_dir=$(realpath -m "${image_dir}")
if [[ "${SKIP_LINUX_BUILD}" == "1" || -n "${KERNEL_INPUT}" ]]; then
    if [[ "${SKIP_LINUX_BUILD}" == "1" && -z "${KERNEL_INPUT}" ]]; then
        echo "SKIP_LINUX_BUILD=1 requires KERNEL=/path/to/vmlinux" >&2
        exit 1
    fi
    if [[ -z "${KERNEL_INPUT}" ]]; then
        echo "RTL Linux progress gate: no KERNEL supplied for build skip" >&2
        exit 1
    fi
    test -s "${KERNEL_INPUT}"
    KERNEL_PATH=$(realpath "${KERNEL_INPUT}")
    printf 'Linux kernel build: SKIPPED (reusing supplied KERNEL)\nKERNEL=%s\n' "${KERNEL_PATH}" >"${RUN_DIR}/build.log"
else
    BUILD_DIR="${RUN_DIR}" JOBS="${JOBS}" KERNEL_PHYSICAL_START="${KERNEL_PHYSICAL_START}" \
        LINUX_PROFILE="${LINUX_PROFILE}" \
        LINUX_GUEST_CPPFLAGS="${LINUX_GUEST_CPPFLAGS}" \
        "${SCRIPT_DIR}/build_linux_boot.sh" >"${RUN_DIR}/build.log" 2>&1
    KERNEL_PATH="${RUN_DIR}/kernel/vmlinux"
fi

# A supplied kernel must match the RTL DDR relocation selected for this run.
# Without this check a generic/QEMU image linked at 0x88000000 is accepted by
# the RTL runner, and low-memory Linux metadata can alias the kernel text at
# the first DDR window.  That failure appears later as instruction corruption
# and obscures the image-precondition error.
command -v "${CROSS_COMPILE}readelf" >/dev/null || {
    echo "RTL Linux progress gate: missing ${CROSS_COMPILE}readelf" >&2
    exit 2
}
kernel_load_virtual=$(${CROSS_COMPILE}readelf -l "${KERNEL_PATH}" |
    awk '$1 == "LOAD" {print $3; exit}')
test -n "${kernel_load_virtual}" || {
    echo "RTL Linux progress gate: cannot determine kernel load address" >&2
    exit 2
}
expected_kernel_virtual=$((KERNEL_PHYSICAL_START))
kernel_load_value=$((kernel_load_virtual))
if (( kernel_load_value != expected_kernel_virtual )); then
    printf 'RTL Linux progress gate: kernel/image relocation mismatch: load=0x%08x expected=0x%08x\n' \
        "${kernel_load_value}" "${expected_kernel_virtual}" >&2
    exit 2
fi

# The kernel symbol layout changes with relocation and configuration. Resolve
# the bounded panic diagnostic window from the actual ELF instead of keeping a
# stale hard-coded address from an older image.
if [[ -z "${LINUX_PANIC_TRACE_START}" ]] && command -v "${CROSS_COMPILE}nm" >/dev/null 2>&1; then
    panic_symbol=$(${CROSS_COMPILE}nm -n "${KERNEL_PATH}" 2>/dev/null |
        awk '$3 == "panic" && !found { print $1; found = 1 }')
    if [[ "${panic_symbol}" =~ [0-9a-fA-F]{8}$ ]]; then
        panic_low=${panic_symbol: -8}
        LINUX_PANIC_TRACE_START="0x${panic_low}"
        panic_start_value=$((16#${panic_low}))
        LINUX_PANIC_TRACE_END=$(printf '0x%08x' $((panic_start_value + 0x400)))
    fi
fi
LINUX_PANIC_TRACE_START=${LINUX_PANIC_TRACE_START:-0x89245cbc}
LINUX_PANIC_TRACE_END=${LINUX_PANIC_TRACE_END:-0x89246010}
# Resolve a bounded function window from the supplied ELF when the caller
# enables PC tracing without explicit addresses.
if [[ "${LINUX_PC_TRACE}" == "1" && -z "${LINUX_PC_TRACE_START}" &&
      -z "${LINUX_PC_TRACE_END}" ]] && command -v "${CROSS_COMPILE}nm" >/dev/null 2>&1; then
    pc_symbol=$(${CROSS_COMPILE}nm -n "${KERNEL_PATH}" 2>/dev/null |
        awk -v symbol="${LINUX_PC_TRACE_SYMBOL}" '$3 == symbol && !found { print $1; found = 1 }')
    if [[ "${pc_symbol}" =~ [0-9a-fA-F]{8}$ ]]; then
        pc_low=${pc_symbol: -8}
        LINUX_PC_TRACE_START="0x${pc_low}"
        pc_start_value=$((16#${pc_low}))
        LINUX_PC_TRACE_END=$(printf '0x%08x' $((pc_start_value + 0x400)))
    fi
fi
LINUX_PC_TRACE_START=${LINUX_PC_TRACE_START:-0x00000000}
LINUX_PC_TRACE_END=${LINUX_PC_TRACE_END:-0x00000000}
LINUX_PC_TRACE_START=$(strip_hex_prefix "${LINUX_PC_TRACE_START}")
LINUX_PC_TRACE_END=$(strip_hex_prefix "${LINUX_PC_TRACE_END}")
LINUX_PANIC_TRACE_START=$(strip_hex_prefix "${LINUX_PANIC_TRACE_START}")
LINUX_PANIC_TRACE_END=$(strip_hex_prefix "${LINUX_PANIC_TRACE_END}")
LINUX_STALL_TRACE_PC=$(strip_hex_prefix "${LINUX_STALL_TRACE_PC}")
LINUX_CACHEOP_TRACE_LINE=$(strip_hex_prefix "${LINUX_CACHEOP_TRACE_LINE}")
LINUX_TARGET_TRACE_LINE=$(strip_hex_prefix "${LINUX_TARGET_TRACE_LINE}")
LINUX_DELAY_TRACE_START=$(strip_hex_prefix "${LINUX_DELAY_TRACE_START}")
LINUX_DELAY_TRACE_END=$(strip_hex_prefix "${LINUX_DELAY_TRACE_END}")
LINUX_FAULT_TRACE_START=$(strip_hex_prefix "${LINUX_FAULT_TRACE_START}")
LINUX_FAULT_TRACE_END=$(strip_hex_prefix "${LINUX_FAULT_TRACE_END}")
LINUX_RANDOM_SCHEDULE_START_PC=$(strip_hex_prefix "${LINUX_RANDOM_SCHEDULE_START_PC}")
LINUX_VECTOR_LINE=$(strip_hex_prefix "${LINUX_VECTOR_LINE}")
LINUX_GPR_TRACE_VALUE=$(strip_hex_prefix "${LINUX_GPR_TRACE_VALUE}")
LINUX_FOCUS_TRACE_START=$(strip_hex_prefix "${LINUX_FOCUS_TRACE_START}")
LINUX_FOCUS_TRACE_END=$(strip_hex_prefix "${LINUX_FOCUS_TRACE_END}")
if [[ "${REUSE_LINUX_IMAGE}" == "1" ]]; then
    [[ -s "${image_dir}/bootrom.hex" && -s "${image_dir}/ddr.hex" ]] || {
        echo "RTL Linux progress gate: shared image is incomplete: ${image_dir}" >&2
        exit 1
    }
    if [[ "${image_dir}" != "${RUN_DIR}/image" ]]; then
        if [[ -L "${RUN_DIR}/image" ]]; then
            [[ "$(realpath "${RUN_DIR}/image")" == "${image_dir}" ]] || {
                echo "RTL Linux progress gate: run image symlink target differs: ${RUN_DIR}/image" >&2
                exit 1
            }
        else
            [[ ! -e "${RUN_DIR}/image" ]] || {
                echo "RTL Linux progress gate: run image path already exists: ${RUN_DIR}/image" >&2
                exit 1
            }
            ln -s "${image_dir}" "${RUN_DIR}/image"
        fi
    fi
    printf 'RTL Linux image: REUSED\nIMAGE_DIR=%s\n' "${image_dir}" >"${RUN_DIR}/image.log"
else
    mkdir -p "${image_dir}"
    # The RTL image has a distinct physical RAM map (DDR starts at
    # 0x08000000). Do not reuse the generic/QEMU DTB at memory@0: with
    # CONFIG_MIPS_AUTO_PFN_OFFSET that makes Linux allocate pages through
    # the low alias and lets them overlap the relocated kernel image.
    KERNEL="${KERNEL_PATH}" \
        DTB="${DTB:-${RUN_DIR}/mips32_soc_ref_rtl.dtb}" \
        DTC="${DTC:-$(dirname "${KERNEL_PATH}")/scripts/dtc/dtc}" \
        LINUX_RNG_SEED="${LINUX_RNG_SEED}" \
        RUN_DIR="${image_dir}" \
        "${SCRIPT_DIR}/build_rtl_linux_image.sh" >"${RUN_DIR}/image.log" 2>&1
fi

if [[ ! -s "${image_dir}/bootrom.hex" ||
      ! -s "${image_dir}/ddr.hex" ]]; then
    echo "RTL Linux progress gate: image generation did not produce bootrom/ddr hex" >&2
    exit 1
fi
if [[ -s "${image_dir}/image_manifest.txt" ]]; then
    manifest_kernel_virtual=$(sed -n 's/^KERNEL_LOAD_VIRTUAL=//p' "${image_dir}/image_manifest.txt")
    manifest_kernel_offset=$(sed -n 's/^KERNEL_IMAGE_OFFSET=//p' "${image_dir}/image_manifest.txt")
    if [[ -z "${manifest_kernel_virtual}" || -z "${manifest_kernel_offset}" ]]; then
        echo "RTL Linux progress gate: image manifest is missing kernel relocation fields" >&2
        exit 2
    fi
    manifest_kernel_value=$((manifest_kernel_virtual))
    # The image offset is relative to the KSEG0 alias plus the RTL DDR base:
    # 0x80000000 + 0x08000000 = 0x88000000.
    expected_kernel_offset=$((expected_kernel_virtual - 0x88000000))
    manifest_kernel_offset_value=$((manifest_kernel_offset))
    if (( manifest_kernel_value != expected_kernel_virtual ||
          manifest_kernel_offset_value != expected_kernel_offset )); then
        printf 'RTL Linux progress gate: image manifest relocation mismatch: load=0x%08x offset=0x%08x expected_load=0x%08x expected_offset=0x%08x\n' \
            "${manifest_kernel_value}" "${manifest_kernel_offset_value}" \
            "${expected_kernel_virtual}" "${expected_kernel_offset}" >&2
        exit 2
    fi
    expected_rng_seed_id=$(printf '%s' "${LINUX_RNG_SEED}" | sha256sum | awk '{print $1}')
    image_rng_seed_id=$(sed -n 's/^RNG_SEED_ID=//p' "${image_dir}/image_manifest.txt")
    if [[ "${image_rng_seed_id}" != "${expected_rng_seed_id}" ]]; then
        echo "RTL Linux progress gate: image RNG seed identity mismatch" >&2
        echo "expected=${expected_rng_seed_id} actual=${image_rng_seed_id}" >&2
        exit 2
    fi
else
    echo "RTL Linux progress gate: image manifest is missing RNG_SEED_ID" >&2
    exit 2
fi

sim_dir="${RUN_DIR}/sim"
mkdir -p "${sim_dir}"
if [[ -z "${LINUX_UART_TRANSCRIPT}" ]]; then
    LINUX_UART_TRANSCRIPT="${sim_dir}/uart.transcript"
fi
linux_uart_transcript_arg=" +LINUX_UART_TRANSCRIPT=${LINUX_UART_TRANSCRIPT}"
linux_irq_schedule_arg=""
if [[ -n "${LINUX_IRQ_SCHEDULE_PATH}" ]]; then
    [[ "${LINUX_IRQ_SCHEDULE_START_PC}" =~ ^[0-9a-fA-F]{1,8}$ ]] || {
        echo "RTL Linux progress gate: LINUX_IRQ_SCHEDULE_START_PC must be a 32-bit hexadecimal PC" >&2
        exit 2
    }
    LINUX_IRQ_SCHEDULE_PATH=$(realpath -m "${LINUX_IRQ_SCHEDULE_PATH}")
    mkdir -p "$(dirname "${LINUX_IRQ_SCHEDULE_PATH}")"
    linux_irq_schedule_arg=" +LINUX_IRQ_SCHEDULE_PATH=${LINUX_IRQ_SCHEDULE_PATH} +LINUX_IRQ_SCHEDULE_START_PC=${LINUX_IRQ_SCHEDULE_START_PC}"
fi
linux_timer_schedule_arg=""
if [[ -n "${LINUX_TIMER_PENDING_SCHEDULE_PATH}" ||
      -n "${LINUX_TIMER_TRACE_PATH}" ]]; then
    [[ "${LINUX_TIMER_PENDING_SCHEDULE_START_PC}" =~ ^[0-9a-fA-F]{1,8}$ ]] || {
        echo "RTL Linux progress gate: LINUX_TIMER_PENDING_SCHEDULE_START_PC must be a 32-bit hexadecimal PC" >&2
        exit 2
    }
    if [[ -n "${LINUX_TIMER_PENDING_SCHEDULE_PATH}" ]]; then
        LINUX_TIMER_PENDING_SCHEDULE_PATH=$(realpath -m "${LINUX_TIMER_PENDING_SCHEDULE_PATH}")
        mkdir -p "$(dirname "${LINUX_TIMER_PENDING_SCHEDULE_PATH}")"
        linux_timer_schedule_arg=" +LINUX_TIMER_PENDING_SCHEDULE_PATH=${LINUX_TIMER_PENDING_SCHEDULE_PATH}"
    fi
    if [[ -n "${LINUX_TIMER_TRACE_PATH}" ]]; then
        LINUX_TIMER_TRACE_PATH=$(realpath -m "${LINUX_TIMER_TRACE_PATH}")
        mkdir -p "$(dirname "${LINUX_TIMER_TRACE_PATH}")"
        linux_timer_schedule_arg="${linux_timer_schedule_arg} +LINUX_TIMER_TRACE_PATH=${LINUX_TIMER_TRACE_PATH}"
    fi
    linux_timer_schedule_arg="${linux_timer_schedule_arg} +LINUX_TIMER_PENDING_SCHEDULE_START_PC=${LINUX_TIMER_PENDING_SCHEDULE_START_PC}"
fi
linux_random_schedule_arg=""
if [[ -n "${LINUX_RANDOM_SCHEDULE_PATH}" ]]; then
    [[ "${LINUX_RANDOM_SCHEDULE_START_PC}" =~ ^[0-9a-fA-F]{1,8}$ ]] || {
        echo "RTL Linux progress gate: LINUX_RANDOM_SCHEDULE_START_PC must be a 32-bit hexadecimal PC" >&2
        exit 2
    }
    LINUX_RANDOM_SCHEDULE_PATH=$(realpath -m "${LINUX_RANDOM_SCHEDULE_PATH}")
    mkdir -p "$(dirname "${LINUX_RANDOM_SCHEDULE_PATH}")"
    linux_random_schedule_arg=" +LINUX_RANDOM_SCHEDULE_PATH=${LINUX_RANDOM_SCHEDULE_PATH} +LINUX_RANDOM_SCHEDULE_START_PC=${LINUX_RANDOM_SCHEDULE_START_PC}"
fi
linux_retire_define=""
linux_retire_env=()
linux_retire_flush_arg=""
if [[ "${LINUX_RETIRE_TRACE}" == "1" ]]; then
    linux_retire_define=" +define+TB_RETIRE_TRACE +define+SOC_RETIRE_TRACE_ENABLE=1"
    retire_trace_path="${LINUX_RETIRE_TRACE_PATH:-${sim_dir}/rtl_retire.jsonl}"
    mkdir -p "$(dirname "${retire_trace_path}")"
    linux_retire_env=(RETIRE_TRACE="${retire_trace_path}")
    case "${LINUX_RETIRE_TRACE_FLUSH}" in
        auto)
            if [[ -p "${retire_trace_path}" ]]; then
                LINUX_RETIRE_TRACE_FLUSH=1
            else
                LINUX_RETIRE_TRACE_FLUSH=0
            fi
            ;;
        0|1) ;;
        *)
            echo "RTL Linux progress gate: LINUX_RETIRE_TRACE_FLUSH must be auto, 0, or 1" >&2
            exit 2
            ;;
    esac
    linux_retire_flush_arg=" +RETIRE_TRACE_FLUSH=${LINUX_RETIRE_TRACE_FLUSH}"
fi
linux_count_schedule_arg=""
if [[ -n "${LINUX_COUNT_SCHEDULE_PATH}" ]]; then
    [[ "${LINUX_RETIRE_TRACE}" == "1" ]] || {
        echo "RTL Linux progress gate: LINUX_COUNT_SCHEDULE_PATH requires LINUX_RETIRE_TRACE=1" >&2
        exit 2
    }
    [[ "${LINUX_COUNT_SCHEDULE_START_PC}" =~ ^[0-9a-fA-F]{1,8}$ ]] || {
        echo "RTL Linux progress gate: LINUX_COUNT_SCHEDULE_START_PC must be a 32-bit hexadecimal PC" >&2
        exit 2
    }
    LINUX_COUNT_SCHEDULE_PATH=$(realpath -m "${LINUX_COUNT_SCHEDULE_PATH}")
    mkdir -p "$(dirname "${LINUX_COUNT_SCHEDULE_PATH}")"
    linux_count_schedule_arg=" +RETIRE_COUNT_SCHEDULE=${LINUX_COUNT_SCHEDULE_PATH} +RETIRE_COUNT_SCHEDULE_START_PC=${LINUX_COUNT_SCHEDULE_START_PC}"
fi
linux_cycle_schedule_arg=""
if [[ -n "${LINUX_CYCLE_SCHEDULE_PATH}" ]]; then
    [[ "${LINUX_RETIRE_TRACE}" == "1" ]] || {
        echo "RTL Linux progress gate: LINUX_CYCLE_SCHEDULE_PATH requires LINUX_RETIRE_TRACE=1" >&2
        exit 2
    }
    [[ "${LINUX_CYCLE_SCHEDULE_START_PC}" =~ ^[0-9a-fA-F]{1,8}$ ]] || {
        echo "RTL Linux progress gate: LINUX_CYCLE_SCHEDULE_START_PC must be a 32-bit hexadecimal PC" >&2
        exit 2
    }
    [[ "${LINUX_CYCLE_SCHEDULE_INTERVAL}" =~ ^[1-9][0-9]*$ ]] || {
        echo "RTL Linux progress gate: LINUX_CYCLE_SCHEDULE_INTERVAL must be a positive integer" >&2
        exit 2
    }
    LINUX_CYCLE_SCHEDULE_PATH=$(realpath -m "${LINUX_CYCLE_SCHEDULE_PATH}")
    mkdir -p "$(dirname "${LINUX_CYCLE_SCHEDULE_PATH}")"
    linux_cycle_schedule_arg=" +RETIRE_CYCLE_SCHEDULE=${LINUX_CYCLE_SCHEDULE_PATH} +RETIRE_CYCLE_SCHEDULE_START_PC=${LINUX_CYCLE_SCHEDULE_START_PC} +RETIRE_CYCLE_SCHEDULE_INTERVAL=${LINUX_CYCLE_SCHEDULE_INTERVAL}"
fi
linux_uart_apb_schedule_arg=""
if [[ -n "${LINUX_UART_APB_SCHEDULE_PATH}" ]]; then
    LINUX_UART_APB_SCHEDULE_PATH=$(realpath -m "${LINUX_UART_APB_SCHEDULE_PATH}")
    mkdir -p "$(dirname "${LINUX_UART_APB_SCHEDULE_PATH}")"
    linux_uart_apb_schedule_arg=" +LINUX_UART_APB_SCHEDULE_PATH=${LINUX_UART_APB_SCHEDULE_PATH}"
fi
linux_l1_observation_define=""
if [[ " ${LINUX_VCS_EXTRA_ARGS} " == *" +define+SOC_CPU_NONBLOCKING_ENABLE=1 "* &&
      " ${LINUX_VCS_EXTRA_ARGS} " == *" +define+SOC_L1_NONBLOCKING_ENABLE=1 "* ]]; then
    linux_l1_observation_define=" +define+TB_L1_NONBLOCKING"
fi
linux_seed_arg=""
if [[ -n "${RTL_SIM_SEED}" ]]; then
    linux_seed_arg=" +ntb_random_seed=${RTL_SIM_SEED}"
fi
if [[ "${LINUX_RETIRE_TRACE_STOP_AT_MAX}" == "1" ]]; then
    linux_seed_arg="${linux_seed_arg} +RETIRE_TRACE_STOP_AT_MAX=1"
fi
linux_gpr_trace_value_arg=""
if [[ -n "${LINUX_GPR_TRACE_VALUE}" ]]; then
    linux_gpr_trace_value_arg=" +LINUX_GPR_TRACE_VALUE=${LINUX_GPR_TRACE_VALUE}"
fi
# Pass the cycle bound through the secondary diagnostic argument channel. The
# testbench prefers this integer bound when the legacy nanosecond plusarg would
# exceed the Verilog %d range.
LINUX_OWNER_TRACE_SIM_ARGS="${LINUX_OWNER_TRACE_SIM_ARGS} +LINUX_TIMEOUT_CYCLES=${LINUX_TIMEOUT_CYCLES} +LINUX_TRACE_LIMIT=${LINUX_TRACE_LIMIT} +LINUX_TERMINAL_STOP=${LINUX_TERMINAL_STOP}${linux_irq_schedule_arg}${linux_timer_schedule_arg}${linux_random_schedule_arg}${linux_count_schedule_arg}${linux_cycle_schedule_arg}${linux_retire_flush_arg}"
export LINUX_TRACE_WINDOW_ARGS="+LINUX_EXCEPTION_TRACE_CYCLE_START=${LINUX_EXCEPTION_TRACE_CYCLE_START} +LINUX_EXCEPTION_TRACE_CYCLE_END=${LINUX_EXCEPTION_TRACE_CYCLE_END} +LINUX_WB_TRACE_CYCLE_START=${LINUX_WB_TRACE_CYCLE_START} +LINUX_WB_TRACE_CYCLE_END=${LINUX_WB_TRACE_CYCLE_END} +LINUX_MODE_TRACE=${LINUX_MODE_TRACE} +LINUX_MODE_TRACE_LIMIT=${LINUX_MODE_TRACE_LIMIT} +LINUX_MODE_TRACE_CYCLE_START=${LINUX_MODE_TRACE_CYCLE_START} +LINUX_MODE_TRACE_CYCLE_END=${LINUX_MODE_TRACE_CYCLE_END}${linux_gpr_trace_value_arg}"
export LINUX_TRACE_WINDOW_ARGS="${LINUX_TRACE_WINDOW_ARGS} +LINUX_FORWARD_TRACE=${LINUX_FORWARD_TRACE} +LINUX_FORWARD_TRACE_LIMIT=${LINUX_FORWARD_TRACE_LIMIT} +LINUX_FORWARD_TRACE_START=${LINUX_FORWARD_TRACE_START} +LINUX_FORWARD_TRACE_END=${LINUX_FORWARD_TRACE_END} +LINUX_FORWARD_TRACE_CYCLE_START=${LINUX_FORWARD_TRACE_CYCLE_START} +LINUX_FORWARD_TRACE_CYCLE_END=${LINUX_FORWARD_TRACE_CYCLE_END}"

# Progress, task-load diagnostics, and UART use separate simulator processes,
# so diagnostic records can interleave inside a marker. Normalize only the
# bounded diagnostic records before matching; the raw runtime log remains the
# retained evidence.
normalize_linux_marker_stream() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    tr -d '\r\n' <"${log_path}" |
        sed -E \
            -e 's/LINUX_PROGRESS_TRACE cycle=[0-9]+ pc=[0-9A-Fa-f]{8}[[:space:]]+retire=[0-9A-Fa-f]+//g' \
            -e 's/LINUX_TASK_LOAD_TRACE cycle=[0-9]+ pc=[0-9A-Fa-f]{8} inst=[0-9A-Fa-f]{8} va=[0-9A-Fa-f]{8} pa=[0-9A-Fa-f]{8} data=[0-9A-Fa-f]{8} gp4=[0-9A-Fa-f]{8}//g'
}
has_linux_boot_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_BOOT_SUCCESS'
}
has_linux_terminal_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_TERMINAL'
}
has_linux_fpu_abi_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_FPU_ABI_SUCCESS'
}
has_linux_fpu_abi_failure_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_FPU_ABI_FAILURE'
}
has_linux_fpu_signal_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_FPU_SIGNAL_SUCCESS'
}
has_linux_fpu_signal_failure_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_FPU_SIGNAL_FAILURE'
}
has_linux_fpu_legacy_signal_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_FPU_LEGACY_SIGNAL_SUCCESS'
}
has_linux_fpu_legacy_signal_failure_marker() {
    local log_path=$1
    [[ -s "${log_path}" ]] || return 1
    normalize_linux_marker_stream "${log_path}" |
        grep -q 'MIPS32_SOC_LINUX_FPU_LEGACY_SIGNAL_FAILURE'
}
has_required_linux_marker() {
    if [[ "${LINUX_TERMINAL_STOP}" == "1" ]]; then
        has_linux_terminal_marker "$1" || return 1
    else
        has_linux_boot_marker "$1" || return 1
    fi
    if [[ "${LINUX_FPU_ABI_REQUIRED}" == "1" ]]; then
        has_linux_fpu_abi_marker "$1" || return 1
        if has_linux_fpu_abi_failure_marker "$1"; then
            return 1
        fi
    fi
    if [[ "${LINUX_FPU_SIGNAL_ABI_REQUIRED}" == "1" ]]; then
        has_linux_fpu_signal_marker "$1" || return 1
        if has_linux_fpu_signal_failure_marker "$1"; then
            return 1
        fi
    fi
    if [[ "${LINUX_FPU_LEGACY_SIGNAL_ABI_REQUIRED}" == "1" ]]; then
        has_linux_fpu_legacy_signal_marker "$1" || return 1
        if has_linux_fpu_legacy_signal_failure_marker "$1"; then
            return 1
        fi
    fi
}

# Terminal-marker mode disables the testbench's cycle-derived finish.  The
# host timeout and LINUX_TIMEOUT_CYCLES remain watchdogs for deadlock only.
if [[ "${LINUX_TERMINAL_STOP}" == "1" ]]; then
    RTL_CYCLE_LIMIT=0
fi
set +e
timeout "${HOST_TIMEOUT}" env \
    RUN_DIR="${sim_dir}" \
    FW_HEX="${image_dir}/bootrom.hex" \
    SKIP_COVERAGE="${SKIP_COVERAGE:-0}" \
    VCS_EXTRA_ARGS="+define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_LINUX_GUEST_ENABLE=1 +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+TB_LINUX_BOOT +define+TB_LINUX_BOOT_TRACE${linux_retire_define}${linux_l1_observation_define} ${LINUX_VCS_EXTRA_ARGS}" \
    "${linux_retire_env[@]}" \
    LINUX_TRACE_WINDOW_ARGS="${LINUX_TRACE_WINDOW_ARGS:-} +LINUX_CP0_OP_TRACE=${LINUX_CP0_OP_TRACE} +LINUX_CP0_OP_TRACE_LIMIT=${LINUX_CP0_OP_TRACE_LIMIT} +LINUX_CP0_OP_TRACE_CYCLE_START=${LINUX_CP0_OP_TRACE_CYCLE_START} +LINUX_CP0_OP_TRACE_CYCLE_END=${LINUX_CP0_OP_TRACE_CYCLE_END}" \
    SIM_EXTRA_ARGS="+BOOT_ROM_HEX=${RUN_DIR}/image/bootrom.hex +DDR_HEX=${RUN_DIR}/image/ddr.hex +LINUX_TIMEOUT_NS=${LINUX_TIMEOUT_NS} +LINUX_TIMEOUT_GRACE_CYCLES=${LINUX_TIMEOUT_GRACE_CYCLES} +LINUX_TRACE_LIMIT=${RTL_CYCLE_LIMIT} +LINUX_REFILL_TRACE=${LINUX_REFILL_TRACE} +LINUX_PROGRESS_TRACE=${LINUX_PROGRESS_TRACE} +LINUX_EXCEPTION_TRACE=${LINUX_EXCEPTION_TRACE} +LINUX_EBASE_TRACE=${LINUX_EBASE_TRACE} +LINUX_EBASE_TRACE_LIMIT=${LINUX_EBASE_TRACE_LIMIT} +LINUX_WB_TRACE=${LINUX_WB_TRACE} +LINUX_WB_TRACE_LIMIT=${LINUX_WB_TRACE_LIMIT} +LINUX_WAIT_TRACE=${LINUX_WAIT_TRACE} +LINUX_WAIT_TRACE_LIMIT=${LINUX_WAIT_TRACE_LIMIT} +LINUX_TLB_TRACE=${LINUX_TLB_TRACE} +LINUX_TLB_TRACE_LIMIT=${LINUX_TLB_TRACE_LIMIT} +LINUX_TLB_TRACE_CYCLE_START=${LINUX_TLB_TRACE_CYCLE_START} +LINUX_TLB_TRACE_CYCLE_END=${LINUX_TLB_TRACE_CYCLE_END} +LINUX_VECTOR_TRACE=${LINUX_VECTOR_TRACE} +LINUX_VECTOR_TRACE_LIMIT=${LINUX_VECTOR_TRACE_LIMIT} +LINUX_CACHEOP_TRACE_LIMIT=${LINUX_CACHEOP_TRACE_LIMIT} +LINUX_CACHEOP_TRACE_LINE=${LINUX_CACHEOP_TRACE_LINE} +LINUX_CP0_TRACE_LIMIT=${LINUX_CP0_TRACE_LIMIT} +LINUX_CP0_READ_TRACE_LIMIT=${LINUX_CP0_READ_TRACE_LIMIT} +LINUX_CP0_READ_TRACE_CYCLE_START=${LINUX_CP0_READ_TRACE_CYCLE_START} +LINUX_CP0_READ_TRACE_CYCLE_END=${LINUX_CP0_READ_TRACE_CYCLE_END} +LINUX_VECTOR_LINE_TRACE=${LINUX_VECTOR_LINE_TRACE} +LINUX_VECTOR_LINE_TRACE_LIMIT=${LINUX_VECTOR_LINE_TRACE_LIMIT} +LINUX_VECTOR_LINE=${LINUX_VECTOR_LINE} +LINUX_DELAY_TRACE=${LINUX_DELAY_TRACE} +LINUX_DELAY_TRACE_LIMIT=${LINUX_DELAY_TRACE_LIMIT} +LINUX_DELAY_TRACE_START=${LINUX_DELAY_TRACE_START} +LINUX_DELAY_TRACE_END=${LINUX_DELAY_TRACE_END} +LINUX_DELAY_TRACE_CYCLE_START=${LINUX_DELAY_TRACE_CYCLE_START} +LINUX_DELAY_TRACE_CYCLE_END=${LINUX_DELAY_TRACE_CYCLE_END} +LINUX_TARGET_DSIDE_TRACE=${LINUX_TARGET_DSIDE_TRACE} +LINUX_TARGET_DSIDE_TRACE_LIMIT=${LINUX_TARGET_DSIDE_TRACE_LIMIT} +LINUX_TARGET_TRACE_LINE=${LINUX_TARGET_TRACE_LINE} +LINUX_TARGET_TRACE_CYCLE_START=${LINUX_TARGET_TRACE_CYCLE_START} +LINUX_TARGET_TRACE_CYCLE_END=${LINUX_TARGET_TRACE_CYCLE_END} +LINUX_UART_TRACE=${LINUX_UART_TRACE} +LINUX_UART_TRACE_LIMIT=${LINUX_UART_TRACE_LIMIT} +LINUX_VIC_TRACE=${LINUX_VIC_TRACE} +LINUX_VIC_TRACE_LIMIT=${LINUX_VIC_TRACE_LIMIT} +LINUX_PANIC_TRACE=${LINUX_PANIC_TRACE} +LINUX_PANIC_TRACE_LIMIT=${LINUX_PANIC_TRACE_LIMIT} +LINUX_PANIC_TRACE_START=${LINUX_PANIC_TRACE_START} +LINUX_PANIC_TRACE_END=${LINUX_PANIC_TRACE_END}" \
        LINUX_EXTRA_SIM_ARGS="+LINUX_FOCUS_TRACE=${LINUX_FOCUS_TRACE} +LINUX_FOCUS_TRACE_LIMIT=${LINUX_FOCUS_TRACE_LIMIT} +LINUX_FOCUS_TRACE_TARGET_ONLY=${LINUX_FOCUS_TRACE_TARGET_ONLY} +LINUX_FOCUS_TRACE_CYCLE_START=${LINUX_FOCUS_TRACE_CYCLE_START} +LINUX_FOCUS_TRACE_CYCLE_END=${LINUX_FOCUS_TRACE_CYCLE_END} +LINUX_FOCUS_TRACE_START=${LINUX_FOCUS_TRACE_START} +LINUX_FOCUS_TRACE_END=${LINUX_FOCUS_TRACE_END} +LINUX_GPR_TRACE=${LINUX_GPR_TRACE} +LINUX_GPR_TRACE_LIMIT=${LINUX_GPR_TRACE_LIMIT} +LINUX_GPR_TRACE_REG=${LINUX_GPR_TRACE_REG} +LINUX_GPR_TRACE_CYCLE_START=${LINUX_GPR_TRACE_CYCLE_START} +LINUX_GPR_TRACE_CYCLE_END=${LINUX_GPR_TRACE_CYCLE_END} +LINUX_CACHE_OWNER_TRACE=${LINUX_CACHE_OWNER_TRACE} +LINUX_CACHE_OWNER_TRACE_LIMIT=${LINUX_CACHE_OWNER_TRACE_LIMIT} +LINUX_EXCEPTION_TRACE_LIMIT=${LINUX_EXCEPTION_TRACE_LIMIT} +LINUX_EXCEPTION_FRAME_TRACE=${LINUX_EXCEPTION_FRAME_TRACE} +LINUX_EXCEPTION_FRAME_TRACE_LIMIT=${LINUX_EXCEPTION_FRAME_TRACE_LIMIT} +LINUX_EXCEPTION_FRAME_TRACE_CYCLE_START=${LINUX_EXCEPTION_FRAME_TRACE_CYCLE_START} +LINUX_EXCEPTION_FRAME_TRACE_CYCLE_END=${LINUX_EXCEPTION_FRAME_TRACE_CYCLE_END} +LINUX_FAULT_TRACE=${LINUX_FAULT_TRACE} +LINUX_FAULT_TRACE_LIMIT=${LINUX_FAULT_TRACE_LIMIT} +LINUX_FAULT_TRACE_START=${LINUX_FAULT_TRACE_START} +LINUX_FAULT_TRACE_END=${LINUX_FAULT_TRACE_END} +LINUX_FAULT_TRACE_CYCLE_START=${LINUX_FAULT_TRACE_CYCLE_START} +LINUX_FAULT_TRACE_CYCLE_END=${LINUX_FAULT_TRACE_CYCLE_END} +LINUX_EBASE_TRACE=${LINUX_EBASE_TRACE} +LINUX_EBASE_TRACE_LIMIT=${LINUX_EBASE_TRACE_LIMIT} +LINUX_WB_TRACE=${LINUX_WB_TRACE} +LINUX_WB_TRACE_LIMIT=${LINUX_WB_TRACE_LIMIT} +LINUX_VECTOR_TRACE=${LINUX_VECTOR_TRACE} +LINUX_PANIC_TRACE_START=${LINUX_PANIC_TRACE_START} +LINUX_MODE_TRACE=${LINUX_MODE_TRACE} +LINUX_MODE_TRACE_LIMIT=${LINUX_MODE_TRACE_LIMIT} +LINUX_PC_TRACE=${LINUX_PC_TRACE} +LINUX_PC_TRACE_LIMIT=${LINUX_PC_TRACE_LIMIT} +LINUX_PC_TRACE_RETIRE_ONLY=${LINUX_PC_TRACE_RETIRE_ONLY} +LINUX_PC_TRACE_SYMBOL=${LINUX_PC_TRACE_SYMBOL} +LINUX_PC_TRACE_START=${LINUX_PC_TRACE_START} +LINUX_PC_TRACE_END=${LINUX_PC_TRACE_END} +RETIRE_TRACE_MAX_RECORDS=${LINUX_RETIRE_TRACE_MAX_RECORDS} +LINUX_PC_TRACE_CYCLE_START=${LINUX_PC_TRACE_CYCLE_START} +LINUX_PC_TRACE_CYCLE_END=${LINUX_PC_TRACE_CYCLE_END} +LINUX_STALL_TRACE=${LINUX_STALL_TRACE} +LINUX_STALL_TRACE_LIMIT=${LINUX_STALL_TRACE_LIMIT} +LINUX_STALL_TRACE_CYCLE_START=${LINUX_STALL_TRACE_CYCLE_START} +LINUX_STALL_TRACE_PC=${LINUX_STALL_TRACE_PC} ${LINUX_OWNER_TRACE_SIM_ARGS}${linux_seed_arg}" \
    LINUX_APB_SIM_ARGS="+LINUX_APB_TRACE=${LINUX_APB_TRACE} +LINUX_APB_TRACE_LIMIT=${LINUX_APB_TRACE_LIMIT} +LINUX_APB_TRACE_CYCLE_START=${LINUX_APB_TRACE_CYCLE_START} +LINUX_APB_TRACE_CYCLE_END=${LINUX_APB_TRACE_CYCLE_END} +LINUX_APB_SELECT_TRACE=${LINUX_APB_SELECT_TRACE} +LINUX_APB_SELECT_TRACE_LIMIT=${LINUX_APB_SELECT_TRACE_LIMIT} +LINUX_APB_SELECT_TRACE_CYCLE_START=${LINUX_APB_SELECT_TRACE_CYCLE_START} +LINUX_APB_SELECT_TRACE_CYCLE_END=${LINUX_APB_SELECT_TRACE_CYCLE_END} +LINUX_UART_TRACE_CYCLE_START=${LINUX_UART_TRACE_CYCLE_START} +LINUX_UART_TRACE_CYCLE_END=${LINUX_UART_TRACE_CYCLE_END} +LINUX_VIC_TRACE_CYCLE_START=${LINUX_VIC_TRACE_CYCLE_START} +LINUX_VIC_TRACE_CYCLE_END=${LINUX_VIC_TRACE_CYCLE_END} +LINUX_VIC_ACCEPT_TRACE=${LINUX_VIC_ACCEPT_TRACE} +LINUX_VIC_ACCEPT_TRACE_LIMIT=${LINUX_VIC_ACCEPT_TRACE_LIMIT} +LINUX_VIC_ACCEPT_TRACE_CYCLE_START=${LINUX_VIC_ACCEPT_TRACE_CYCLE_START} +LINUX_VIC_ACCEPT_TRACE_CYCLE_END=${LINUX_VIC_ACCEPT_TRACE_CYCLE_END}${linux_uart_transcript_arg}${linux_uart_apb_schedule_arg}" \
    "${ROOT_DIR}/tb/soc_test/run.sh" >"${RUN_DIR}/sim.log" 2>&1
status=$?
set -e

# Nonzero simulator exit / host timeout must NOT be masked as PASS by default
# (AGENTS.md: no watchdog or EOF condition).  Only an explicit diagnostic
# opt-in (LINUX_ALLOW_MARKER_RECOVERY=1) may recover a post-marker timeout.
if [[ "${status}" -ne 0 &&
      "${LINUX_ALLOW_MARKER_RECOVERY}" == "1" &&
      "${LINUX_REQUIRE_USERSPACE}" == "1" &&
      ( -s "${sim_dir}/sim_runtime.log" || -s "${LINUX_UART_TRANSCRIPT}" ) ]] &&
   ( has_required_linux_marker "${sim_dir}/sim_runtime.log" ||
     has_required_linux_marker "${LINUX_UART_TRANSCRIPT}" ); then
    cp "${sim_dir}/sim_runtime.log" "${sim_dir}/sim.log"
    marker_recovered=1
    status=0
fi

if [[ "${status}" -ne 0 ]]; then
    echo "RTL Linux progress gate: simulator command failed or timed out (status ${status})" >&2
    exit "${status}"
fi

test -s "${sim_dir}/sim.log" || {
    echo "RTL Linux progress gate: simulator log is missing" >&2
    exit 1
}

# A bounded probe is useful only when it demonstrates post-boot instruction
# progress.  It is deliberately not a boot gate: userspace and its success
# marker are checked by the future RTL Linux boot gate.
if [[ "${LINUX_REQUIRE_PROGRESS}" == "1" ]] &&
   ! grep -Pq 'LINUX_PROGRESS_TRACE cycle=[1-9][0-9]* pc=(?!bfc00000)' \
        "${sim_dir}/sim.log"; then
    echo "RTL Linux progress gate: no post-reset CPU progress observed (status ${status})" >&2
    exit 1
fi
if grep -Eq 'REGRESSION_TEST_FAILED|Comprehensive SoC Test Failed|tb_mips_soc: ERROR' \
        "${sim_dir}/sim.log"; then
    echo "RTL Linux progress gate: simulator reported a regression failure" >&2
    exit 1
fi

marker_source="${sim_dir}/sim.log"
if [[ -s "${LINUX_UART_TRANSCRIPT}" ]]; then
    marker_source="${LINUX_UART_TRANSCRIPT}"
fi
marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_BOOT_SUCCESS' || true
} | wc -l | tr -d ' ')
terminal_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_TERMINAL' || true
} | wc -l | tr -d ' ')
fpu_abi_marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_FPU_ABI_SUCCESS' || true
} | wc -l | tr -d ' ')
fpu_abi_failure_marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_FPU_ABI_FAILURE' || true
} | wc -l | tr -d ' ')
fpu_signal_marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_FPU_SIGNAL_SUCCESS' || true
} | wc -l | tr -d ' ')
fpu_signal_failure_marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_FPU_SIGNAL_FAILURE' || true
} | wc -l | tr -d ' ')
fpu_legacy_signal_marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_FPU_LEGACY_SIGNAL_SUCCESS' || true
} | wc -l | tr -d ' ')
fpu_legacy_signal_failure_marker_count=$({
    normalize_linux_marker_stream "${marker_source}" |
        grep -o 'MIPS32_SOC_LINUX_FPU_LEGACY_SIGNAL_FAILURE' || true
} | wc -l | tr -d ' ')
result="PASS (bounded post-reset progress probe)"
if [[ "${LINUX_REQUIRE_USERSPACE}" == "1" && "${marker_count}" -eq 0 ]]; then
    result="FAIL (Linux userspace marker not observed)"
fi
if [[ "${LINUX_FPU_ABI_REQUIRED}" == "1" &&
      ( "${fpu_abi_marker_count}" -ne 1 || "${fpu_abi_failure_marker_count}" -ne 0 ) ]]; then
    result="FAIL (Linux FPU ABI success=${fpu_abi_marker_count}, failure=${fpu_abi_failure_marker_count})"
fi
if [[ "${LINUX_FPU_SIGNAL_ABI_REQUIRED}" == "1" &&
      ( "${fpu_signal_marker_count}" -ne 1 || "${fpu_signal_failure_marker_count}" -ne 0 ) ]]; then
    result="FAIL (Linux FPU signal ABI success=${fpu_signal_marker_count}, failure=${fpu_signal_failure_marker_count})"
fi
if [[ "${LINUX_FPU_LEGACY_SIGNAL_ABI_REQUIRED}" == "1" &&
      ( "${fpu_legacy_signal_marker_count}" -ne 1 || "${fpu_legacy_signal_failure_marker_count}" -ne 0 ) ]]; then
    result="FAIL (Linux FPU legacy signal ABI success=${fpu_legacy_signal_marker_count}, failure=${fpu_legacy_signal_failure_marker_count})"
fi
if [[ "${LINUX_TERMINAL_STOP}" == "1" ]]; then
    if [[ "${terminal_count}" -ne 1 ]]; then
        result="FAIL (terminal marker count=${terminal_count}, expected 1)"
    elif ! grep -q 'LINUX_TERMINAL_STOP_COMPLETE' "${sim_dir}/sim.log"; then
        result="FAIL (missing LINUX_TERMINAL_STOP_COMPLETE in sim.log)"
    else
        result="PASS (terminal-marker full workload)"
    fi
fi
cat >"${RUN_DIR}/completion_report.md" <<EOF
# RTL Linux Progress Gate

- Result: ${result}
- Host timeout: ${HOST_TIMEOUT}
- RTL cycle limit: ${RTL_CYCLE_LIMIT}
- Linux simulation timeout (ns): ${LINUX_TIMEOUT_NS}
- Linux simulation grace cycles: ${LINUX_TIMEOUT_GRACE_CYCLES}
- RTL simulation seed: ${RTL_SIM_SEED:-default}
- Linux profile: ${LINUX_PROFILE}
- Linux guest CPPFLAGS: ${LINUX_GUEST_CPPFLAGS:-none}
- Delay trace: ${LINUX_DELAY_TRACE} (limit=${LINUX_DELAY_TRACE_LIMIT}, window=${LINUX_DELAY_TRACE_START}..${LINUX_DELAY_TRACE_END})
- UART trace: ${LINUX_UART_TRACE} (limit=${LINUX_UART_TRACE_LIMIT}, cycles=${LINUX_UART_TRACE_CYCLE_START}..${LINUX_UART_TRACE_CYCLE_END})
- UART transcript: ${LINUX_UART_TRANSCRIPT}
- UART APB schedule: ${LINUX_UART_APB_SCHEDULE_PATH:-disabled}
- APB trace: ${LINUX_APB_TRACE} (limit=${LINUX_APB_TRACE_LIMIT}, cycles=${LINUX_APB_TRACE_CYCLE_START}..${LINUX_APB_TRACE_CYCLE_END})
- APB select trace: ${LINUX_APB_SELECT_TRACE} (limit=${LINUX_APB_SELECT_TRACE_LIMIT}, cycles=${LINUX_APB_SELECT_TRACE_CYCLE_START}..${LINUX_APB_SELECT_TRACE_CYCLE_END})
- VIC trace: ${LINUX_VIC_TRACE} (limit=${LINUX_VIC_TRACE_LIMIT}, cycles=${LINUX_VIC_TRACE_CYCLE_START}..${LINUX_VIC_TRACE_CYCLE_END})
- VIC accept trace: ${LINUX_VIC_ACCEPT_TRACE} (limit=${LINUX_VIC_ACCEPT_TRACE_LIMIT}, cycles=${LINUX_VIC_ACCEPT_TRACE_CYCLE_START}..${LINUX_VIC_ACCEPT_TRACE_CYCLE_END})
- Panic trace: ${LINUX_PANIC_TRACE} (limit=${LINUX_PANIC_TRACE_LIMIT})
- Panic trace window: ${LINUX_PANIC_TRACE_START}..${LINUX_PANIC_TRACE_END}
- Fault/address trace: ${LINUX_FAULT_TRACE} (limit=${LINUX_FAULT_TRACE_LIMIT}, window=${LINUX_FAULT_TRACE_START}..${LINUX_FAULT_TRACE_END}, cycles=${LINUX_FAULT_TRACE_CYCLE_START}..${LINUX_FAULT_TRACE_CYCLE_END})
- Exception-frame trace: ${LINUX_EXCEPTION_FRAME_TRACE} (limit=${LINUX_EXCEPTION_FRAME_TRACE_LIMIT}, cycles=${LINUX_EXCEPTION_FRAME_TRACE_CYCLE_START}..${LINUX_EXCEPTION_FRAME_TRACE_CYCLE_END})
- GPR trace: ${LINUX_GPR_TRACE} (reg=${LINUX_GPR_TRACE_REG}, limit=${LINUX_GPR_TRACE_LIMIT}, cycles=${LINUX_GPR_TRACE_CYCLE_START}..${LINUX_GPR_TRACE_CYCLE_END})
- Cache owner trace: ${LINUX_CACHE_OWNER_TRACE} (limit=${LINUX_CACHE_OWNER_TRACE_LIMIT}, line=${LINUX_TARGET_TRACE_LINE})
- Owner probe simulation args: ${LINUX_OWNER_TRACE_SIM_ARGS:-none}
- Retire trace: ${LINUX_RETIRE_TRACE} (limit=${LINUX_RETIRE_TRACE_MAX_RECORDS})
- Retire trace flush: ${LINUX_RETIRE_TRACE_FLUSH}
- Count schedule start PC: ${LINUX_COUNT_SCHEDULE_START_PC:-disabled}
- Cycle schedule start PC/interval: ${LINUX_CYCLE_SCHEDULE_START_PC:-disabled}/${LINUX_CYCLE_SCHEDULE_INTERVAL}
- IRQ schedule capture: ${LINUX_IRQ_SCHEDULE_PATH:-disabled}
- CP0 TI pending schedule capture: ${LINUX_TIMER_PENDING_SCHEDULE_PATH:-disabled}
- CP0 timer edge trace: ${LINUX_TIMER_TRACE_PATH:-disabled}
- CP0 Random schedule capture: ${LINUX_RANDOM_SCHEDULE_PATH:-disabled}
- Refill/progress/exception/EBase trace: ${LINUX_REFILL_TRACE}/${LINUX_PROGRESS_TRACE}/${LINUX_EXCEPTION_TRACE}/${LINUX_EBASE_TRACE}
- Stall-reason trace: ${LINUX_STALL_TRACE} (limit=${LINUX_STALL_TRACE_LIMIT}, cycle-start=${LINUX_STALL_TRACE_CYCLE_START}, pc=${LINUX_STALL_TRACE_PC})
- Require progress heartbeat: ${LINUX_REQUIRE_PROGRESS}
- Require userspace marker: ${LINUX_REQUIRE_USERSPACE}
- WB trace: ${LINUX_WB_TRACE}
- Exception trace cycles: ${LINUX_EXCEPTION_TRACE_CYCLE_START}..${LINUX_EXCEPTION_TRACE_CYCLE_END}
- WB trace cycles: ${LINUX_WB_TRACE_CYCLE_START}..${LINUX_WB_TRACE_CYCLE_END}
- EBase trace limit: ${LINUX_EBASE_TRACE_LIMIT}
- WB trace limit: ${LINUX_WB_TRACE_LIMIT}
- Mode trace: ${LINUX_MODE_TRACE} (limit=${LINUX_MODE_TRACE_LIMIT}, cycles=${LINUX_MODE_TRACE_CYCLE_START}..${LINUX_MODE_TRACE_CYCLE_END})
- PC trace: ${LINUX_PC_TRACE} (retire-only=${LINUX_PC_TRACE_RETIRE_ONLY}, limit=${LINUX_PC_TRACE_LIMIT}, window=${LINUX_PC_TRACE_START}..${LINUX_PC_TRACE_END}, cycles=${LINUX_PC_TRACE_CYCLE_START}..${LINUX_PC_TRACE_CYCLE_END})
- PC trace symbol: ${LINUX_PC_TRACE_SYMBOL}
- WAIT trace: ${LINUX_WAIT_TRACE} (limit=${LINUX_WAIT_TRACE_LIMIT})
- Image manifest: ${RUN_DIR}/image/image_manifest.txt
- Marker evidence: ${marker_source}
- Simulator log: ${sim_dir}/sim.log
- Linux userspace success markers observed: ${marker_count}
- Linux FPU ABI marker required: ${LINUX_FPU_ABI_REQUIRED}
- Linux FPU ABI success markers observed: ${fpu_abi_marker_count}
- Linux FPU ABI failure markers observed: ${fpu_abi_failure_marker_count}
- Linux FPU signal ABI marker required: ${LINUX_FPU_SIGNAL_ABI_REQUIRED}
- Linux FPU signal ABI success markers observed: ${fpu_signal_marker_count}
- Linux FPU signal ABI failure markers observed: ${fpu_signal_failure_marker_count}
- Linux FPU legacy signal ABI marker required: ${LINUX_FPU_LEGACY_SIGNAL_ABI_REQUIRED}
- Linux FPU legacy signal ABI success markers observed: ${fpu_legacy_signal_marker_count}
- Linux FPU legacy signal ABI failure markers observed: ${fpu_legacy_signal_failure_marker_count}
- Linux terminal marker count: ${terminal_count}
- Marker recovered after host timeout: ${marker_recovered:-0}
- Scope: relocated Linux image construction, Boot ROM/DDR preload, RTL
  compilation/elaboration and bounded post-reset CPU progress.
- Boundary: this is not RTL/QEMU Linux differential signoff. The userspace
  marker is informational by default and becomes a required boot criterion
  when LINUX_REQUIRE_USERSPACE=1.
EOF

if [[ "${LINUX_REQUIRE_USERSPACE}" == "1" && "${marker_count}" -eq 0 ]]; then
    echo "RTL Linux progress gate: userspace marker not observed" >&2
    exit 1
fi
if [[ "${LINUX_FPU_ABI_REQUIRED}" == "1" &&
      ( "${fpu_abi_marker_count}" -ne 1 || "${fpu_abi_failure_marker_count}" -ne 0 ) ]]; then
    echo "RTL Linux progress gate: invalid FPU ABI marker result (success=${fpu_abi_marker_count}, failure=${fpu_abi_failure_marker_count})" >&2
    exit 1
fi
if [[ "${LINUX_FPU_SIGNAL_ABI_REQUIRED}" == "1" &&
      ( "${fpu_signal_marker_count}" -ne 1 || "${fpu_signal_failure_marker_count}" -ne 0 ) ]]; then
    echo "RTL Linux progress gate: invalid FPU signal ABI marker result (success=${fpu_signal_marker_count}, failure=${fpu_signal_failure_marker_count})" >&2
    exit 1
fi
if [[ "${LINUX_FPU_LEGACY_SIGNAL_ABI_REQUIRED}" == "1" &&
      ( "${fpu_legacy_signal_marker_count}" -ne 1 || "${fpu_legacy_signal_failure_marker_count}" -ne 0 ) ]]; then
    echo "RTL Linux progress gate: invalid FPU legacy signal ABI marker result (success=${fpu_legacy_signal_marker_count}, failure=${fpu_legacy_signal_failure_marker_count})" >&2
    exit 1
fi
if [[ "${LINUX_TERMINAL_STOP}" == "1" && "${terminal_count}" -ne 1 ]]; then
    echo "RTL Linux progress gate: terminal marker count=${terminal_count}, expected 1" >&2
    exit 1
fi
if [[ "${LINUX_TERMINAL_STOP}" == "1" ]] &&
   ! grep -q 'LINUX_TERMINAL_STOP_COMPLETE' "${sim_dir}/sim.log"; then
    echo "RTL Linux progress gate: missing LINUX_TERMINAL_STOP_COMPLETE in ${sim_dir}/sim.log" >&2
    exit 1
fi
echo "RTL Linux progress gate: PASS (userspace marker count=${marker_count}, simulator status=${status})"
