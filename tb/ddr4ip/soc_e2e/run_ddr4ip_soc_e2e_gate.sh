#!/usr/bin/env bash
# =============================================================================
# File: run_ddr4ip_soc_e2e_gate.sh
# Description:
#   End-to-End Silicon Signoff Gate for Commercial DDR4 IP (`ddr4_subsys_top`,
#   x32 + 8b SECDED ECC = x40) integrated inside the repository's MIPS32r2 SoC:
#     1. Compiles bare-metal MIPS32 Boot ROM firmware (`0xBFC0_0000`)
#     2. Compiles full MIPS32 SoC + L1 I$/D$ + 4-Way WB L2$ + AXI Crossbar +
#        `soc_memory_subsystem` (`+define+SOC_USE_COMMERCIAL_DDR4_IP`) +
#        `ddr4_subsys_top` + pin-level `ddr4_jedec_dram_model` (`DQ_WIDTH=40,
#        CHECK_TIMING=1`) + `ddr4_jedec_sva` + `dfi4_protocol_sva`
#     3. Runs simulation and verifies CPU PASS, 0 JEDEC timing errors, and 0 SVA
#        protocol errors.
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
RUN_DIR="${RUN_DIR:-${ROOT_DIR}/build/ddr4ip_soc_e2e}"
VCS_JOBS="${VCS_JOBS:-2}"
EDA_RUNNER="${EDA_RUNNER:-${ROOT_DIR}/scripts/run_eda_cgroup.sh}"

mkdir -p "${RUN_DIR}"

# -----------------------------------------------------------------------------
# 1. Build MIPS32 Boot ROM Firmware (bootrom_start.s + bootrom_ddr4ip_e2e.c)
# -----------------------------------------------------------------------------
CROSS_COMPILE="${CROSS_COMPILE:-mips64-linux-gnu-}"
CC="${CROSS_COMPILE}gcc"
OBJCOPY="${CROSS_COMPILE}objcopy"

if ! command -v "${CC}" >/dev/null 2>&1; then
    echo "ERROR: Missing MIPS32 cross-compiler: ${CC}" >&2
    exit 1
fi

CFLAGS=(-mabi=32 -mips32 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic)

echo "[SOC_E2E] Compiling MIPS32 Boot ROM firmware -> ${RUN_DIR}/boot_rom.hex"
"${CC}" "${CFLAGS[@]}" \
    -T "${SCRIPT_DIR}/bootrom.ld" \
    -Wl,-Map,"${RUN_DIR}/boot_rom.map" \
    "${SCRIPT_DIR}/bootrom_start.s" \
    "${SCRIPT_DIR}/bootrom_ddr4ip_e2e.c" \
    -o "${RUN_DIR}/boot_rom.elf"

"${OBJCOPY}" -O binary "${RUN_DIR}/boot_rom.elf" "${RUN_DIR}/boot_rom.bin"
python3 "${ROOT_DIR}/tb/soc_test/fw/common/elf2hex.py" \
    "${RUN_DIR}/boot_rom.bin" "${RUN_DIR}/boot_rom.hex"

echo "[SOC_E2E] Boot ROM image words: $(wc -l < "${RUN_DIR}/boot_rom.hex") (SHA256: $(sha256sum "${RUN_DIR}/boot_rom.hex" | awk '{print $1}'))"

# -----------------------------------------------------------------------------
# 2. Load VCS & Compile Full MIPS32 SoC + Commercial DDR4 IP + JEDEC DRAM/SVA
# -----------------------------------------------------------------------------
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

SOC_RTL_FILES=(
    "${ROOT_DIR}/rtl/cpu/scu_mesi.v"
    "${ROOT_DIR}/rtl/cpu/scu_axi_bridge.v"
    "${ROOT_DIR}/rtl/cpu/dual_core_axi_subsystem.v"
    "${ROOT_DIR}/rtl/cpu/cpu_scheduler.v"
    "${ROOT_DIR}/rtl/cpu/mips_page_table_walker.v"
    "${ROOT_DIR}/rtl/cpu/mips_alu.v"
    "${ROOT_DIR}/rtl/cpu/mips_control.v"
    "${ROOT_DIR}/rtl/cpu/mips_core.v"
    "${ROOT_DIR}/rtl/cpu/mips_cp0.v"
    "${ROOT_DIR}/rtl/cpu/mips_tlb.v"
    "${ROOT_DIR}/rtl/cpu/mips_micro_tlb.v"
    "${ROOT_DIR}/rtl/cpu/mips_mmu.v"
    "${ROOT_DIR}/rtl/cpu/mips_bpu.v"
    "${ROOT_DIR}/rtl/cpu/mips_ejtag_unit.v"
    "${ROOT_DIR}/rtl/cpu/mips_cpu.v"
    "${ROOT_DIR}/rtl/cpu/mips_ex_mem_reg.v"
    "${ROOT_DIR}/rtl/cpu/mips_ex_stage.v"
    "${ROOT_DIR}/rtl/cpu/mips_id_ex_reg.v"
    "${ROOT_DIR}/rtl/cpu/mips_id_stage.v"
    "${ROOT_DIR}/rtl/cpu/mips_perf_counters.v"
    "${ROOT_DIR}/rtl/cpu/mips_if_id_reg.v"
    "${ROOT_DIR}/rtl/cpu/mips_if_stage.v"
    "${ROOT_DIR}/rtl/cpu/mips_mdu.v"
    "${ROOT_DIR}/rtl/cpu/mips_mem_stage.v"
    "${ROOT_DIR}/rtl/cpu/mips_mem_wb_reg.v"
    "${ROOT_DIR}/rtl/cpu/mips_rob.v"
    "${ROOT_DIR}/rtl/cpu/mips_regfile.v"
    "${ROOT_DIR}/rtl/cpu/mips_wb_stage.v"
    "${ROOT_DIR}/rtl/cpu/mips_rob_fifo.v"
    "${ROOT_DIR}/rtl/cpu/mmu_asid_allocator.v"
    "${ROOT_DIR}/rtl/cpu/mmu_page_table_allocator.v"
    "${ROOT_DIR}/rtl/cpu/mmu_page_frame_allocator.v"
    "${ROOT_DIR}/rtl/cpu/mmu_context_allocator.v"
    "${ROOT_DIR}/rtl/cpu/mmu_ipi_shootdown.v"
    "${ROOT_DIR}/rtl/cpu/mmu_tlb_shootdown_mailbox.v"
    "${ROOT_DIR}/rtl/axi/axi2apb_bridge.v"
    "${ROOT_DIR}/rtl/axi/axi_timeout_guard.v"
    "${ROOT_DIR}/rtl/axi/axi_crossbar.v"
    "${ROOT_DIR}/rtl/axi/axi_read_timeout_guard.v"
    "${ROOT_DIR}/rtl/axi/axi_width_converter_32_64.v"
    "${ROOT_DIR}/rtl/axi/axi_security_firewall.v"
    "${ROOT_DIR}/rtl/clock/gray_counter.v"
    "${ROOT_DIR}/rtl/clock/async_fifo.v"
    "${ROOT_DIR}/rtl/clock/clkgate_icg.v"
    "${ROOT_DIR}/rtl/clock/reset_sync.v"
    "${ROOT_DIR}/rtl/clock/sync_2ff.v"
    "${ROOT_DIR}/rtl/perips/apb_axi_dma.v"
    "${ROOT_DIR}/rtl/perips/apb_gpio.v"
    "${ROOT_DIR}/rtl/perips/apb_vic.v"
    "${ROOT_DIR}/rtl/perips/apb_wdt.v"
    "${ROOT_DIR}/rtl/perips/apb_boot_status.v"
    "${ROOT_DIR}/rtl/perips/apb_ddr4_status.v"
    "${ROOT_DIR}/rtl/perips/apb_perf_counters.v"
    "${ROOT_DIR}/rtl/perips/apb_crypto_engine.v"
    "${ROOT_DIR}/rtl/perips/apb_efuse_ctrl.v"
    "${ROOT_DIR}/rtl/perips/apb_pmu.v"
    "${ROOT_DIR}/rtl/perips/apb_mmu_context_status.v"
    "${ROOT_DIR}/rtl/perips/apb_mmu_ipi_status.v"
    "${ROOT_DIR}/rtl/perips/apb_i2c_master.v"
    "${ROOT_DIR}/rtl/perips/apb_smp_ctrl.v"
    "${ROOT_DIR}/rtl/perips/eth_mac/eth_mac_top.v"
    "${ROOT_DIR}/rtl/perips/apb_timer.v"
    "${ROOT_DIR}/rtl/perips/apb_uart_16550.v"
    "${ROOT_DIR}/rtl/perips/uart_pad_wrapper.v"
    "${ROOT_DIR}/rtl/perips/apb_qspi_status.v"
    "${ROOT_DIR}/rtl/perips/qspi_cmd_behavioral.v"
    "${ROOT_DIR}/rtl/perips/qspi_apb_integration.v"
    "${ROOT_DIR}/rtl/perips/qspi_shared_pin_arbiter.v"
    "${ROOT_DIR}/rtl/perips/qspi_soc_pad_mux.v"
    "${ROOT_DIR}/rtl/perips/qspi_axi_xip.v"
    "${ROOT_DIR}/rtl/perips/axi_spi_flash.v"
    "${ROOT_DIR}/rtl/perips/axi_flash_image_model.v"
    "${ROOT_DIR}/rtl/perips/axi_sram.v"
    "${ROOT_DIR}/rtl/perips/rom_sp_wrapper.v"
    "${ROOT_DIR}/rtl/perips/axi_boot_rom.v"
    "${ROOT_DIR}/rtl/perips/jtag_debug_top.v"
    "${ROOT_DIR}/rtl/cache/sram_sp_be_wrapper.v"
    "${ROOT_DIR}/rtl/cache/sram_sp_wrapper.v"
    "${ROOT_DIR}/rtl/cache/dcache.v"
    "${ROOT_DIR}/rtl/cache/icache.v"
    "${ROOT_DIR}/rtl/cache/l1_cache_nb.v"
    "${ROOT_DIR}/rtl/cache/l1_cache_nb_axi_bridge.v"
    "${ROOT_DIR}/rtl/cache/l1_cache_nb_cpu_axi.v"
    "${ROOT_DIR}/rtl/cache/l2_cache.v"
    "${ROOT_DIR}/rtl/cache/l2_cache_caching.v"
    "${ROOT_DIR}/rtl/cache/l2_cache_wt.v"
    "${ROOT_DIR}/rtl/cache/l2_cache_wb_4way.v"
    "${ROOT_DIR}/rtl/cache/l2_cache_nb.v"
    "${ROOT_DIR}/rtl/soc_fabric.v"
    "${ROOT_DIR}/rtl/soc_core_subsystem.v"
    "${ROOT_DIR}/rtl/soc_memory_subsystem.v"
    "${ROOT_DIR}/rtl/soc_peripheral_subsystem.v"
    "${ROOT_DIR}/rtl/soc_debug_subsystem.v"
    "${ROOT_DIR}/rtl/mips_soc_impl.v"
)

DDR4IP_RTL_FILES=(
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_addr_map.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_axi_frontend.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_bank_fsm.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_cmd_queue.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_csr.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_dfi_adapter.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_ecc.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_maint_seq.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_timing_engine.v"
    "${ROOT_DIR}/rtl/ddr4ip/ctrl/ddr4c_top.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_ac_lane.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_csr.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_dbyte_lane.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_io_macro.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_train_engine.v"
    "${ROOT_DIR}/rtl/ddr4ip/phy/ddr4phy_top.v"
    "${ROOT_DIR}/rtl/ddr4ip/ddr4_subsys_top.v"
)

TB_FILES=(
    "${ROOT_DIR}/tb/ddr4ip/models/ddr4_jedec_dram_model.sv"
    "${ROOT_DIR}/tb/ddr4ip/sva/ddr4_jedec_sva.sv"
    "${ROOT_DIR}/tb/ddr4ip/sva/dfi4_protocol_sva.sv"
    "${SCRIPT_DIR}/tb_soc_ddr4ip_e2e.sv"
)

RUNNER=()
if [ -x "${EDA_RUNNER}" ]; then
    RUNNER=("${EDA_RUNNER}")
fi

echo "[SOC_E2E] Compiling SoC + Commercial DDR4 IP (x40 ECC) with VCS..."
(
    cd "${RUN_DIR}"
    "${RUNNER[@]}" "${VCS_BIN}" -full64 -sverilog -timescale=1ns/1ps \
        -j"${VCS_JOBS}" \
        -assert svaext \
        +define+SOC_USE_COMMERCIAL_DDR4_IP \
        +define+SOC_PRODUCT_BOOT_ENABLE=1 \
        +define+SOC_MMU_ENABLE=1 \
        +define+SOC_L2_CACHING \
        +define+SOC_L2_WB_4WAY \
        +incdir+"${ROOT_DIR}/rtl/include" \
        +incdir+"${ROOT_DIR}/rtl/cpu" \
        +incdir+"${ROOT_DIR}/rtl/axi" \
        +incdir+"${ROOT_DIR}/rtl/perips" \
        -Mdir="${RUN_DIR}/csrc" \
        -o "${RUN_DIR}/simv" \
        "${SOC_RTL_FILES[@]}" \
        "${DDR4IP_RTL_FILES[@]}" \
        "${TB_FILES[@]}" \
        -l "${RUN_DIR}/compile.log"
)

# -----------------------------------------------------------------------------
# 3. Execute End-to-End Simulation & Enforce Strict Signoff Gates
# -----------------------------------------------------------------------------
echo "[SOC_E2E] Running full-chip MIPS32 SoC + DDR4 IP pin-level simulation..."
(
    cd "${RUN_DIR}"
    "${RUNNER[@]}" "${RUN_DIR}/simv" -no_save \
        +BOOT_ROM_HEX="${RUN_DIR}/boot_rom.hex" \
        -l "${RUN_DIR}/sim.log"
)

if ! grep -q "DDR4IP_SOC_E2E: PASS" "${RUN_DIR}/sim.log"; then
    echo "[SOC_E2E] FAIL: Missing MIPS32 CPU UART pass banner (see ${RUN_DIR}/sim.log)" >&2
    exit 1
fi
if ! grep -q "RESULT: PASS (DDR4IP_SOC_E2E)" "${RUN_DIR}/sim.log"; then
    echo "[SOC_E2E] FAIL: Missing TB signoff pass marker (see ${RUN_DIR}/sim.log)" >&2
    exit 1
fi
if grep -qE "\[DDR4_SVA\]|\[DFI4_SVA\]|TIMING/PROTOCOL VIOLATION|\[TB_FAIL\]|\[CPU\]\[FAIL\]" "${RUN_DIR}/sim.log"; then
    echo "[SOC_E2E] FAIL: SVA, JEDEC timing, or CPU error detected in ${RUN_DIR}/sim.log" >&2
    exit 1
fi

echo "======================================================================"
echo " [SOC_E2E] GATE PASS: MIPS32 SoC + Commercial DDR4 IP (x40 ECC) E2E"
echo "======================================================================"
