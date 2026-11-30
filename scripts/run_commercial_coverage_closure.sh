#!/usr/bin/env bash
set -euo pipefail

# Unified Commercial Coverage Closure Flow:
#   - Zero fake exclusions (no -elfile passed to URG for report_commercial)
#   - 41 required functional covergroups (15 UVM contract + 26 soc_func_cov_pkg)
#   - Clean strict-check hierarchy (-cm_instr strict_check + -module cov_*)
#   - Stages:
#       A: UVM Blocking SoC (directed + stress + firmware + 12 ISG v2 seeds)
#       B: UVM Nonblocking SoC (L1 NB + CPU NB + ROB FIFO + FPU + 12 ISG v2 seeds)
#       C: Clean Unit Gates & Wrapped SoC Variants (scripts/lib/commercial_units.sh)
#       D: Wave E Targeted Subsystem Closure Benches
#       E: Fresh Zero-Fake-Exclusion URG Merge & Commercial Gate Audit

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUT_DIR="${OUT_DIR:-${ROOT}/build/verify_commercial_cov}"
U="${OUT_DIR}/units"
FW_STAGE_DIR="${OUT_DIR}/fw_stage"
EDA="${ROOT}/scripts/run_eda_cgroup.sh"
REUSE_EXISTING="${REUSE_EXISTING:-1}"
ONLY_STAGES="${ONLY_STAGES:-A B C D E}"
ONLY_TESTS="${ONLY_TESTS:-}"

CM="-cm line+cond+fsm+tgl+branch"
CM_COMP="-cm line+cond+fsm+tgl+branch -cm_instr strict_check"

export MODULES_PAGER=cat PAGER=cat TERM=dumb
source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then module use /tool/module; fi
module load vcs

has_stage() {
    [[ " ${ONLY_STAGES} " == *" $1 "* ]]
}

mkdir -p "${OUT_DIR}" "${U}" "${FW_STAGE_DIR}" "${OUT_DIR}/isg_corpus"

FCOV_SRCS_ARR=(
    "${ROOT}/tb/coverage/functional/soc_func_cov_pkg.sv"
    "${ROOT}/tb/coverage/functional/cov_cpu_isa_pipeline.sv"
    "${ROOT}/tb/coverage/functional/cov_mmu_tlb.sv"
    "${ROOT}/tb/coverage/functional/cov_cache_subsys.sv"
    "${ROOT}/tb/coverage/functional/cov_fpu_ieee.sv"
    "${ROOT}/tb/coverage/functional/cov_fabric_periphs.sv"
    "${ROOT}/tb/coverage/functional/cov_functional_binds.sv"
)
FCOV_SRCS=$(printf "'%s' " "${FCOV_SRCS_ARR[@]}")

UVM_RTL_FILES=(
    "${ROOT}/rtl/cache/sram_async_rd_wrapper.v" "${ROOT}/rtl/cpu/cpu_scheduler.v" "${ROOT}/rtl/cpu/mips_alu.v" "${ROOT}/rtl/cpu/mips_bpu.v"
    "${ROOT}/rtl/cpu/mips_control.v" "${ROOT}/rtl/cpu/mips_core.v" "${ROOT}/rtl/cpu/mips_cp0.v"
    "${ROOT}/rtl/cpu/mips_cpu.v" "${ROOT}/rtl/cpu/mips_ejtag_unit.v" "${ROOT}/rtl/cpu/mips_ex_mem_reg.v" "${ROOT}/rtl/cpu/mips_ex_stage.v"
    "${ROOT}/rtl/cpu/mips_fpu.v" "${ROOT}/rtl/cpu/mips_id_ex_reg.v" "${ROOT}/rtl/cpu/mips_id_stage.v"
    "${ROOT}/rtl/cpu/mips_if_id_reg.v" "${ROOT}/rtl/cpu/mips_if_stage.v" "${ROOT}/rtl/cpu/mips_mdu.v"
    "${ROOT}/rtl/cpu/mips_mem_stage.v" "${ROOT}/rtl/cpu/mips_micro_tlb.v" "${ROOT}/rtl/cpu/mips_mmu.v"
    "${ROOT}/rtl/cpu/mips_page_table_walker.v" "${ROOT}/rtl/cpu/mips_perf_counters.v" "${ROOT}/rtl/cpu/mips_regfile.v"
    "${ROOT}/rtl/cpu/mips_rob.v" "${ROOT}/rtl/cpu/mips_rob_fifo.v" "${ROOT}/rtl/cpu/mips_tlb.v"
    "${ROOT}/rtl/cpu/mips_wb_stage.v" "${ROOT}/rtl/cpu/mmu_asid_allocator.v" "${ROOT}/rtl/cpu/mmu_context_allocator.v"
    "${ROOT}/rtl/cpu/mmu_page_frame_allocator.v" "${ROOT}/rtl/cpu/mmu_page_table_allocator.v"
    "${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v"
    "${ROOT}/rtl/axi/axi2apb_bridge.v" "${ROOT}/rtl/axi/axi_crossbar.v" "${ROOT}/rtl/axi/axi_read_timeout_guard.v"
    "${ROOT}/rtl/cache/dcache.v" "${ROOT}/rtl/cache/sram_sp_wrapper.v" "${ROOT}/rtl/cache/icache.v" "${ROOT}/rtl/cache/l1_cache_nb.v"
    "${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v" "${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v"
    "${ROOT}/rtl/cache/l2_cache.v" "${ROOT}/rtl/cache/l2_cache_wt.v"
    "${ROOT}/rtl/perips/apb_axi_dma.v" "${ROOT}/rtl/perips/apb_boot_status.v" "${ROOT}/rtl/perips/apb_ddr4_status.v"
    "${ROOT}/rtl/perips/apb_gpio.v" "${ROOT}/rtl/perips/apb_mmu_context_status.v" "${ROOT}/rtl/perips/apb_perf_counters.v"
    "${ROOT}/rtl/perips/apb_qspi_status.v" "${ROOT}/rtl/perips/apb_timer.v" "${ROOT}/rtl/perips/apb_uart_16550.v"
    "${ROOT}/rtl/perips/apb_vic.v" "${ROOT}/rtl/perips/apb_wdt.v" "${ROOT}/rtl/perips/rom_sp_wrapper.v" "${ROOT}/rtl/perips/axi_boot_rom.v"
    "${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v" "${ROOT}/rtl/perips/axi_ddr4_controller.v" "${ROOT}/rtl/perips/axi_ddr_model.v" "${ROOT}/rtl/perips/axi_flash_image_model.v"
    "${ROOT}/rtl/perips/axi_spi_flash.v" "${ROOT}/rtl/cache/sram_sp_be_wrapper.v" "${ROOT}/rtl/perips/axi_sram.v" "${ROOT}/rtl/perips/ecc_secded_32.v"
    "${ROOT}/rtl/clock/reset_sync.v" "${ROOT}/rtl/clock/sync_2ff.v"
    "${ROOT}/rtl/perips/jtag_debug_top.v" "${ROOT}/rtl/perips/qspi_apb_integration.v" "${ROOT}/rtl/perips/qspi_cmd_behavioral.v"
    "${ROOT}/rtl/perips/qspi_shared_pin_arbiter.v" "${ROOT}/rtl/perips/qspi_soc_pad_mux.v"
    "${ROOT}/rtl/perips/uart_pad_wrapper.v" "${ROOT}/rtl/soc_fabric.v"
    "${ROOT}/rtl/soc_core_subsystem.v" "${ROOT}/rtl/soc_memory_subsystem.v"
    "${ROOT}/rtl/soc_peripheral_subsystem.v" "${ROOT}/rtl/soc_debug_subsystem.v"
    "${ROOT}/rtl/mips_soc_impl.v"
)

TB_SOC_RTL_FILES=(
    "${UVM_RTL_FILES[@]}"
    "${ROOT}/rtl/cpu/dual_core_axi_subsystem.v"
    "${ROOT}/rtl/cpu/mips_mem_wb_reg.v"
    "${ROOT}/rtl/cpu/mmu_ipi_shootdown.v"
    "${ROOT}/rtl/perips/apb_mmu_ipi_status.v"
    "${ROOT}/rtl/perips/qspi_axi_xip.v"
    "${ROOT}/rtl/cache/l2_cache_caching.v"
    "${ROOT}/rtl/cache/l2_cache_nb.v"
    "${ROOT}/rtl/mips_soc.v"
    "${ROOT}/rtl/soc_top.v"
)
TB_SOC_STR=$(printf "'%s' " "${TB_SOC_RTL_FILES[@]}")

export ROOT OUT_DIR U FW_STAGE_DIR EDA CM CM_COMP FCOV_SRCS CORE_SRCS CPU_SRCS CPU_BLK_FILES SMOKE_HEX \
       SOC_ALL_SRCS PERIP_SRCS XSB_SRCS XSB_HIER SOC_EXCL SOC_HIER_EXCL SOC_CLEAN_CFG

make_hier() {
    local top=$1
    printf "+tree %s.u_rob1\n+tree %s.u_rob4\n+tree %s.u_rob8\n+tree %s.u_fpu\n+tree %s.u_mdu\n+tree %s.u_cpu_veic\n+tree %s.u_cpu_noveic\n+tree %s.u_core\n" \
        "${top}" "${top}" "${top}" "${top}" "${top}" "${top}" "${top}" "${top}"
}
export -f make_hier
SOC_ALL_SRCS="'${ROOT}'/rtl/clock/reset_sync.v '${ROOT}'/rtl/clock/sync_2ff.v '${ROOT}'/rtl/cpu/*.v '${ROOT}'/rtl/axi/*.v '${ROOT}'/rtl/perips/*.v '${ROOT}'/rtl/cache/*.v '${ROOT}/rtl/soc_fabric.v' '${ROOT}/rtl/soc_core_subsystem.v' '${ROOT}/rtl/soc_memory_subsystem.v' '${ROOT}/rtl/soc_peripheral_subsystem.v' '${ROOT}/rtl/soc_debug_subsystem.v' '${ROOT}/rtl/mips_soc_impl.v' '${ROOT}/rtl/mips_soc.v' '${ROOT}/rtl/soc_top.v'"
PERIP_SRCS="'${ROOT}/rtl/axi/axi2apb_bridge.v' '${ROOT}/rtl/perips/apb_axi_dma.v' '${ROOT}/rtl/perips/apb_gpio.v' '${ROOT}/rtl/perips/apb_timer.v' '${ROOT}/rtl/perips/apb_uart_16550.v' '${ROOT}/rtl/perips/apb_vic.v' '${ROOT}/rtl/perips/apb_wdt.v' '${ROOT}/rtl/perips/apb_boot_status.v' '${ROOT}/rtl/perips/apb_qspi_status.v' '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' '${ROOT}/rtl/cpu/mmu_context_allocator.v' '${ROOT}/rtl/perips/apb_mmu_context_status.v' '${ROOT}/rtl/perips/apb_ddr4_status.v' '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' '${ROOT}/rtl/cpu/mmu_asid_allocator.v' '${ROOT}/rtl/perips/apb_perf_counters.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_apb_integration.v' '${ROOT}/rtl/soc_peripheral_subsystem.v'"
XSB_SRCS="'${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/rtl/soc_fabric.v' '${ROOT}/rtl/cache/sram_async_rd_wrapper.v' '${ROOT}/rtl/cpu/cpu_scheduler.v' '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v'"
XSB_HIER="+tree tb_xbar_sched_brom_cov.u_xbar0\n+tree tb_xbar_sched_brom_cov.u_xbar1\n+tree tb_xbar_sched_brom_cov.u_fab_ext\n+tree tb_xbar_sched_brom_cov.u_fab_noext\n+tree tb_xbar_sched_brom_cov.u_sched\n+tree tb_xbar_sched_brom_cov.u_brom_init\n+tree tb_xbar_sched_brom_cov.u_brom_plus"
CORE_SRCS="'${ROOT}/rtl/include/soc_config.vh' '${ROOT}/rtl/cache/sram_async_rd_wrapper.v' '${ROOT}/rtl/cpu/cpu_scheduler.v' '${ROOT}/rtl/cpu/mips_alu.v' '${ROOT}/rtl/cpu/mips_bpu.v' '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/rtl/cpu/mips_core.v' '${ROOT}/rtl/cpu/mips_cp0.v' '${ROOT}/rtl/cpu/mips_cpu.v' '${ROOT}/rtl/cpu/mips_ejtag_unit.v' '${ROOT}/rtl/cpu/mips_ex_mem_reg.v' '${ROOT}/rtl/cpu/mips_ex_stage.v' '${ROOT}/rtl/cpu/mips_fpu.v' '${ROOT}/rtl/cpu/mips_id_ex_reg.v' '${ROOT}/rtl/cpu/mips_id_stage.v' '${ROOT}/rtl/cpu/mips_if_id_reg.v' '${ROOT}/rtl/cpu/mips_if_stage.v' '${ROOT}/rtl/cpu/mips_mdu.v' '${ROOT}/rtl/cpu/mips_mem_stage.v' '${ROOT}/rtl/cpu/mips_mem_wb_reg.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/rtl/cpu/mips_page_table_tlb_refill.v' '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/rtl/cpu/mips_perf_counters.v' '${ROOT}/rtl/cpu/mips_regfile.v' '${ROOT}/rtl/cpu/mips_rob.v' '${ROOT}/rtl/cpu/mips_rob_fifo.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_wb_stage.v' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/icache.v' '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' '${ROOT}/rtl/clock/reset_sync.v' '${ROOT}/rtl/clock/sync_2ff.v' '${ROOT}/rtl/perips/jtag_debug_top.v' '${ROOT}/rtl/soc_debug_subsystem.v' '${ROOT}/rtl/soc_core_subsystem.v'"
CPU_SRCS="'${ROOT}'/rtl/cpu/*.v '${ROOT}'/rtl/cache/*.v"
CPU_BLK_FILES="'${ROOT}/rtl/cpu/mips_bpu.v' '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/rtl/cpu/mips_regfile.v' '${ROOT}/rtl/cpu/mips_id_stage.v' '${ROOT}/rtl/cpu/mips_if_stage.v' '${ROOT}/rtl/cpu/mips_rob.v' '${ROOT}/rtl/cpu/mips_rob_fifo.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_cp0.v' '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/cpu_test/tb_cpu_blocks_cov.sv'"
SMOKE_HEX="${ROOT}/build/firmware/soc_smoke/firmware.hex"

SOC_EXCL="-module axi_sram\n-module axi_ddr_model\n-module axi_flash_image_model\n-module spi_flash_behavioral\n-module qspi_flash_quad_behavioral\n-module axi_protocol_checker\n-module soc_observation_bind\n-module soc_observation_if\n-module retire_trace_capture"
SOC_HIER_EXCL="-module axi_sram\n-module axi_ddr_model\n-module axi_flash_image_model\n-module spi_flash_behavioral\n-module qspi_flash_quad_behavioral\n-module soc_observation_bind\n-module soc_observation_if\n-module retire_trace_capture"
SOC_CLEAN_CFG="${OUT_DIR}/cov_tb_mips_soc_clean.cfg"
printf "+tree tb_mips_soc.u_soc.u_impl\n%b\n" "${SOC_EXCL}" > "${SOC_CLEAN_CFG}"

UVM_TB_FILES=(
    "${ROOT}/tb/uvm_tb/tb_top/soc_verif_top.sv"
    "${ROOT}/tb/uvm_tb/tb_top/tb_top.sv"
)

FAIL_COUNT=0

ensure_isg_corpus() {
    local s isg_dir
    for s in $(seq 101 112); do
        isg_dir="${OUT_DIR}/isg_corpus/seed_${s}"
        if [ ! -f "${isg_dir}/firmware.hex" ]; then
            mkdir -p "${isg_dir}"
            echo "[ISG v2] Generating seed_${s}..."
            python3 "${ROOT}/scripts/gen_random_mips_isa_test.py" \
                --seed "${s}" --count 320 --enable-fpu --out "${isg_dir}/rand_test.s"
            mips64-linux-gnu-gcc -mabi=32 -mips32r2 -mfp64 -mhard-float -EL -O2 -ffreestanding -nostdlib \
                -G 0 -mno-abicalls -fno-pic \
                -T "${ROOT}/tb/soc_test/fw/common/link.ld" \
                "${isg_dir}/rand_test.s" \
                -o "${isg_dir}/firmware.elf"
            mips64-linux-gnu-objcopy -O binary "${isg_dir}/firmware.elf" "${isg_dir}/firmware.bin"
            python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${isg_dir}/firmware.bin" "${isg_dir}/firmware.hex"
        fi
    done
}

ensure_firmwares() {
    local fw
    for fw in soc_smoke apb_bit_sweep_idle bitswap branch_likely cache_sweep cp0_sweep \
              cpu_irq_delay_slot cpu_load_return ddr4_status direct_jal dma_axi_error dma_cpu \
              dma_reset_inflight dual_core_ipi fpu_branch fpu_cop1x_reverse_endian fpu_cop1x_unaligned \
              fpu_cop1x_unaligned_fr0 fpu_cu1_exception fpu_double fpu_fpe_double \
              fpu_fpe_double_inexact fpu_fpe_double_underflow fpu_fpe_exception fpu_fpe_inexact \
              fpu_fpe_invalid fpu_fpe_overflow fpu_fpe_underflow fpu_rounding fpu_single \
              isa_r2_sweep l1_axi_error l1_axi_error_two l1_maintenance l2_cpu l2_e2e llsc \
              mdu_cpu perf_cpu perf_workloads qemu_system_bd_exception qemu_system_break \
              qemu_system_cp0_timer_wait qemu_system_di_ei qemu_system_dma_sg qemu_system_exception \
              qemu_system_l1_ddr qemu_system_trap qemu_system_trap_imm qemu_system_uart_vic \
              qemu_system_unaligned qemu_system_vic_irq qemu_system_wait srs_exception srs_nested \
              uart_cpu uart_cts uart_external_rx vic_cpu vic_full_sources wdt_boot_failure \
              mmu_dual_core_shootdown; do
        if [ ! -f "${ROOT}/build/firmware/${fw}/firmware.hex" ]; then
            if [ -f "${ROOT}/tb/soc_test/fw/tests/${fw}/Makefile" ]; then
                make -C "${ROOT}/tb/soc_test/fw/tests/${fw}" OUT_DIR="${ROOT}/build/firmware/${fw}" FW_BASE=firmware all >/dev/null
            else
                make -C "${ROOT}/tb/soc_test/fw" FW_NAME="${fw}" OUT_DIR="${ROOT}/build/firmware/${fw}" FW_BASE=firmware all >/dev/null
            fi
        fi
    done
    if [ ! -f "${ROOT}/build/firmware/srs/firmware.hex" ]; then
        make -C "${ROOT}/tb/soc_test/fw/tests/srs" OUT_DIR="${ROOT}/build/firmware/srs" FW_BASE=firmware all >/dev/null
    fi
    if [ ! -f "${ROOT}/build/firmware/l1_nonblocking_maintenance/firmware.hex" ]; then
        if [ -f "${ROOT}/tb/soc_test/fw/tests/l1_maintenance/Makefile" ]; then
            make -C "${ROOT}/tb/soc_test/fw/tests/l1_maintenance" OUT_DIR="${ROOT}/build/firmware/l1_nonblocking_maintenance" FW_BASE=firmware all >/dev/null
        else
            make -C "${ROOT}/tb/soc_test/fw" FW_NAME=l1_maintenance OUT_DIR="${ROOT}/build/firmware/l1_nonblocking_maintenance" FW_BASE=firmware all >/dev/null
        fi
    fi
}

run_u() {
    local name=$1
    local hier=$2
    local cmd=$3
    if [ -n "${ONLY_TESTS}" ] && [[ " ${ONLY_TESTS} " != *" ${name} "* ]]; then
        return 0
    fi
    local dir="${U}/${name}"
    local vdb="${U}/${name}.vdb"
    if [ "${REUSE_EXISTING}" = "1" ] && [ -f "${dir}/.pass" ] && [ -d "${vdb}/snps" ]; then
        echo "[StageC reuse] PASS: ${name}"
        return 0
    fi
    rm -rf "${dir}" "${vdb}"
    mkdir -p "${dir}"
    printf "%b\n" "${hier}" > "${dir}/hier.cfg"
    echo "[StageC] Running ${name}..."
    if ! (
        cd "${dir}"
        export WORK_DIR="${dir}" VDB_DIR="${vdb}" HIER_CFG="${dir}/hier.cfg"
        bash -euo pipefail -c "${cmd}"
    ) > "${dir}/run.log" 2>&1; then
        echo "  FAIL: ${name} (see ${dir}/run.log)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    else
        touch "${dir}/.pass"
        echo "  PASS: ${name}"
    fi
}

run_soc_wrapped() {
    local name=$1
    local vcs_defs=$2
    local fw_hex=$3
    local sim_args=$4
    local expect_pat=$5
    if [ -n "${ONLY_TESTS}" ] && [[ " ${ONLY_TESTS} " != *" ${name} "* ]]; then
        return 0
    fi
    local dir="${U}/${name}"
    local vdb="${U}/${name}.vdb"
    if [ "${REUSE_EXISTING}" = "1" ] && [ -f "${dir}/.pass" ] && [ -d "${vdb}/snps" ]; then
        echo "[StageC reuse] PASS: ${name}"
        return 0
    fi
    rm -rf "${dir}" "${vdb}"
    mkdir -p "${dir}"
    printf "module tb_wrap_%s;\n  tb_mips_soc u_tb();\nendmodule\n" "${name}" > "${dir}/wrap.sv"
    printf "+tree tb_wrap_%s.u_tb.u_soc.u_impl\n%b\n-module cov_cpu_isa_pipeline\n-module cov_bpu\n-module cov_mdu\n" "${name}" "${SOC_EXCL}" > "${dir}/hier.cfg"
    echo "[StageC] Running wrapped SoC ${name}..."
    if ! (
        cd "${dir}"
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${vcs_defs} +define+COV_BIND_CPU \
            ${CM_COMP} -cm_dir "${vdb}" -cm_hier "${dir}/hier.cfg" \
            +incdir+"${ROOT}/rtl/include" +incdir+"${ROOT}/rtl/cpu" +incdir+"${ROOT}/rtl/axi" \
            +incdir+"${ROOT}/rtl/perips" +incdir+"${ROOT}/tb/soc_test" \
            "${FCOV_SRCS_ARR[@]}" "${TB_SOC_RTL_FILES[@]}" "${ROOT}/tb/soc_test/tb_mips_soc.v" "${dir}/wrap.sv" \
            -top "tb_wrap_${name}" -l compile.log &&
        timeout 180s ${EDA} ./simv -no_save +FW_HEX="${fw_hex}" ${sim_args} \
            ${CM} -cm_dir "${vdb}" -cm_name "${name}" -l sim.log &&
        grep -aqE "${expect_pat}" sim.log &&
        ! grep -aqE "REGRESSION_TEST_FAILED|Comprehensive SoC Test Failed" sim.log
    ) > "${dir}/run.log" 2>&1; then
        echo "  FAIL: ${name} (see ${dir}/run.log)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    else
        touch "${dir}/.pass"
        echo "  PASS: ${name}"
    fi
}

run_soc_group() {
    local grp=$1
    local vcs_defs=$2
    shift 2
    if [ -n "${ONLY_TESTS}" ] && [[ " ${ONLY_TESTS} " != *" ${grp} "* ]]; then
        return 0
    fi
    local dir="${U}/${grp}"
    local vdb="${U}/${grp}.vdb"
    if [ "${REUSE_EXISTING}" = "1" ] && [ -f "${dir}/.pass" ] && [ -d "${vdb}/snps" ]; then
        echo "[StageC reuse] PASS: ${grp}"
        return 0
    fi
    rm -rf "${dir}" "${vdb}"
    mkdir -p "${dir}"
    printf "module tb_wrap_%s;\n  tb_mips_soc u_tb();\nendmodule\n" "${grp}" > "${dir}/wrap.sv"
    printf "+tree tb_wrap_%s.u_tb.u_soc.u_impl\n%b\n-module cov_cpu_isa_pipeline\n-module cov_bpu\n-module cov_mdu\n" "${grp}" "${SOC_EXCL}" > "${dir}/hier.cfg"
    echo "[StageC] Compiling grouped wrapped SoC ${grp}..."
    if ! (
        cd "${dir}"
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${vcs_defs} +define+COV_BIND_CPU \
            ${CM_COMP} -cm_dir "${vdb}" -cm_hier "${dir}/hier.cfg" \
            +incdir+"${ROOT}/rtl/include" +incdir+"${ROOT}/rtl/cpu" +incdir+"${ROOT}/rtl/axi" \
            +incdir+"${ROOT}/rtl/perips" +incdir+"${ROOT}/tb/soc_test" \
            "${FCOV_SRCS_ARR[@]}" "${TB_SOC_RTL_FILES[@]}" "${ROOT}/tb/soc_test/tb_mips_soc.v" "${dir}/wrap.sv" \
            -top "tb_wrap_${grp}" -l compile.log
    ) > "${dir}/compile_outer.log" 2>&1; then
        echo "  FAIL: ${grp} compile (see ${dir}/compile_outer.log)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        return 0
    fi
    local grp_ok=1
    for spec in "$@"; do
        local sub="${spec%%|*}"
        local rest="${spec#*|}"
        local fw_hex="${rest%%|*}"
        local sim_args="${rest#*|}"
        echo "[StageC]   Running ${grp}::${sub}..."
        if ! (
            cd "${dir}"
            timeout 180s ${EDA} ./simv -no_save +FW_HEX="${fw_hex}" ${sim_args} \
                ${CM} -cm_dir "${vdb}" -cm_name "${grp}_${sub}" -l "sim_${sub}.log" &&
            grep -aqE "REGRESSION_TEST_SUCCESS|FPU PASS|L1_MAINTENANCE_PASS|L2_E2E_TEST_SUCCESS|COH_STRESS_SHARED_MEMORY_PASS" "sim_${sub}.log" &&
            ! grep -aqE "REGRESSION_TEST_FAILED|Comprehensive SoC Test Failed|FPU FAIL|FPU CONV FAIL" "sim_${sub}.log"
        ) > "${dir}/run_${sub}.log" 2>&1; then
            echo "    FAIL: ${grp}::${sub} (see ${dir}/sim_${sub}.log)"
            FAIL_COUNT=$((FAIL_COUNT + 1))
            grp_ok=0
        else
            echo "    PASS: ${grp}::${sub}"
        fi
    done
    if [ "${grp_ok}" -eq 1 ]; then
        touch "${dir}/.pass"
    fi
}

# =====================================================================
# Stage A: UVM Blocking SoC (+ full functional binds, 0 leaked wrappers)
# =====================================================================
if has_stage A; then
    ensure_firmwares
    ensure_isg_corpus
    BLK_DIR="${OUT_DIR}/uvm_blk_commercial"
    BLK_VDB="${OUT_DIR}/uvm_blk_commercial.vdb"
    if [ "${REUSE_EXISTING}" = "1" ] && [ -f "${BLK_DIR}/.pass" ] && [ -d "${BLK_VDB}/snps" ]; then
        echo "[StageA reuse] PASS: uvm_blk_commercial"
    else
        rm -rf "${BLK_DIR}" "${BLK_VDB}"
        mkdir -p "${BLK_DIR}"
        cat > "${BLK_DIR}/hier.cfg" <<'EOF'
+tree tb_top.u_soc.u_dut
-module axi_sram
-module axi_ddr_model
-module axi_flash_image_model
-module spi_flash_behavioral
-module qspi_flash_quad_behavioral
-module axi_protocol_checker
-module soc_observation_bind
-module soc_observation_if
-module retire_trace_capture
-module cov_cpu_isa_pipeline
-module cov_bpu
-module cov_mdu
-module cov_mmu_tlb
-module cov_mmu_unit
-module cov_mmu_ptw
-module cov_icache
-module cov_dcache
-module cov_l1_cache_nb
-module cov_l2_cache_wt
-module cov_fpu_ieee
-module cov_fabric_xbar
-module cov_ddr4_ctrl
-module cov_dma
-module cov_vic_uart_wdt
EOF
        echo "[StageA] Compiling UVM Blocking SoC..."
        (
            cd "${BLK_DIR}"
            ${EDA} vcs -j1 -full64 -sverilog -ntb_opts uvm -timescale=1ns/1ps -debug_access+all \
                +define+SOC_FPU_ENABLE=1 +define+SOC_SRS_ENABLE=1 +define+SOC_PERF_COUNTERS=1 \
                +define+COV_BIND_CPU +define+COV_BIND_MMU +define+COV_BIND_CACHE_BLK +define+COV_BIND_FPU \
                +define+COV_BIND_FABRIC +define+COV_BIND_DDR4 +define+COV_BIND_DMA +define+COV_BIND_SOC_PERIPHS \
                ${CM_COMP} -cm_dir "${BLK_VDB}" -cm_hier "${BLK_DIR}/hier.cfg" \
                +incdir+"${ROOT}/rtl/include" +incdir+"${ROOT}/rtl/cpu" +incdir+"${ROOT}/rtl/axi" \
                +incdir+"${ROOT}/rtl/perips" +incdir+"${ROOT}/rtl/cache" \
                +incdir+"${ROOT}/tb/uvm_tb/agents" +incdir+"${ROOT}/tb/uvm_tb/env" \
                +incdir+"${ROOT}/tb/uvm_tb/tests" +incdir+"${ROOT}/tb/uvm_tb/seqs" \
                +incdir+"${ROOT}/tb/uvm_tb/checkers" +incdir+"${ROOT}/tb/uvm_tb/tb_top" \
                "${FCOV_SRCS_ARR[@]}" "${UVM_RTL_FILES[@]}" "${UVM_TB_FILES[@]}" -l compile.log
        ) > "${BLK_DIR}/compile_outer.log" 2>&1

        run_blk_sim() {
            local cm_name=$1 uvm_test=$2 seed=$3 fw_hex=$4 flash_arg=$5 expect_mode=$6
            local log="${BLK_DIR}/sim_${cm_name}.log"
            echo "[StageA]   Running ${cm_name}..."
            if ! (
                cd "${BLK_DIR}"
                timeout 180s ${EDA} ./simv -no_save +UVM_TESTNAME="${uvm_test}" +UVM_VERBOSITY=UVM_LOW \
                    +ntb_random_seed="${seed}" +FW_HEX="${fw_hex}" ${flash_arg} \
                    ${CM} -cm_dir "${BLK_VDB}" -cm_name "${cm_name}" -l "${log}"
            ) >/dev/null 2>&1; then
                echo "  FAIL (exec): ${cm_name} (see ${log})"
                FAIL_COUNT=$((FAIL_COUNT + 1))
                return 0
            fi
            if grep -qE "UVM_ERROR : +[1-9]|UVM_FATAL : +[1-9]|REGRESSION_TEST_FAILED|Simulation Timeout" "${log}"; then
                echo "  FAIL (err): ${cm_name} (see ${log})"
                FAIL_COUNT=$((FAIL_COUNT + 1))
                return 0
            fi
            if [ "${expect_mode}" = "UVM" ]; then
                if ! grep -q "UVM_ERROR :    0" "${log}" || ! grep -q "UVM_FATAL :    0" "${log}"; then
                    echo "  FAIL (uvm_sum): ${cm_name}"
                    FAIL_COUNT=$((FAIL_COUNT + 1))
                    return 0
                fi
            else
                if ! grep -q "REGRESSION_TEST_SUCCESS" "${log}"; then
                    echo "  FAIL (fw_mark): ${cm_name}"
                    FAIL_COUNT=$((FAIL_COUNT + 1))
                    return 0
                fi
            fi
            echo "    PASS: ${cm_name}"
        }

        FLASH_ARG="+FLASH_IMAGE=${ROOT}/tb/uvm_tb/data/flash_xip_image.hex"
        SMOKE_HEX="${ROOT}/build/firmware/soc_smoke/firmware.hex"

        # 20 directed UVM tests + apb_bit_pattern_sweep + base + 10-seed bus stress
        for t in soc_dma_irq_test soc_timer_irq_test soc_pic_combined_irq_test soc_dma_copy_test \
                 soc_apb_reg_model_test soc_apb_burst_stress_test soc_gpio_reg_model_test \
                 soc_sram_data_integrity_test soc_axi_id_sweep_test soc_axi_overlap_probe_test \
                 soc_jtag_reset_recovery_test soc_fabric_contract_test soc_unmapped_error_test \
                 soc_flash_write_error_test soc_uart_irq_test soc_apb_fault_stress_test \
                 soc_flash_image_test soc_axi_attribute_cross_sweep_test \
                 soc_cpu_cp0_exception_test; do
            run_blk_sim "uvm_${t}" "${t}" 1 "${SMOKE_HEX}" "${FLASH_ARG}" "UVM"
        done
        run_blk_sim "uvm_soc_pic_mask_arbitration_test" "soc_pic_mask_arbitration_test" 1 "${ROOT}/build/firmware/apb_bit_sweep_idle/firmware.hex" "${FLASH_ARG}" "UVM"
        run_blk_sim "uvm_apb_bit_pattern_sweep" "soc_apb_bit_pattern_sweep_test" 1 "${ROOT}/build/firmware/apb_bit_sweep_idle/firmware.hex" "${FLASH_ARG}" "UVM"
        run_blk_sim "uvm_soc_base_test" "soc_base_test" 1 "${SMOKE_HEX}" "${FLASH_ARG}" "FW"
        for s in $(seq 1 10); do
            run_blk_sim "uvm_soc_bus_stress_s${s}" "soc_bus_stress_test" "${s}" "${SMOKE_HEX}" "${FLASH_ARG}" "FW"
        done

        # Full single-core bare-metal firmware suite
        for fw in bitswap branch_likely cache_sweep cp0_sweep direct_jal dma_axi_error dma_cpu dma_reset_inflight \
                  fpu_branch fpu_cop1x_reverse_endian fpu_cop1x_unaligned fpu_cop1x_unaligned_fr0 \
                  fpu_cu1_exception fpu_double fpu_fpe_double fpu_fpe_double_inexact fpu_fpe_double_underflow \
                  fpu_fpe_exception fpu_fpe_inexact fpu_fpe_invalid fpu_fpe_overflow fpu_fpe_underflow \
                  fpu_rounding fpu_single isa_r2_sweep l2_cpu llsc mdu_cpu perf_cpu perf_workloads \
                  qemu_system_bd_exception qemu_system_break qemu_system_cp0_timer_wait qemu_system_di_ei \
                  qemu_system_dma_sg qemu_system_exception qemu_system_trap qemu_system_trap_imm \
                  qemu_system_uart_vic qemu_system_unaligned qemu_system_vic_irq qemu_system_wait \
                  srs srs_exception srs_nested uart_cpu uart_cts vic_cpu vic_full_sources; do
            run_blk_sim "fw_${fw}" "soc_base_test" 1 "${ROOT}/build/firmware/${fw}/firmware.hex" "${FLASH_ARG}" "FW"
        done

        # 12-seed ISG v2 constrained-random ISA+FPU+Exception corpus
        for s in $(seq 101 112); do
            run_blk_sim "isg_blk_${s}" "soc_base_test" 1 "${OUT_DIR}/isg_corpus/seed_${s}/firmware.hex" "" "FW"
        done
        if [ "${FAIL_COUNT}" -eq 0 ]; then
            touch "${BLK_DIR}/.pass"
        fi
    fi
fi

# =====================================================================
# Stage B: UVM Nonblocking SoC (L1 NB + CPU NB + ROB FIFO + FPU + ISG v2)
# =====================================================================
if has_stage B; then
    ensure_firmwares
    ensure_isg_corpus
    NB_DIR="${OUT_DIR}/uvm_nb_commercial"
    NB_VDB="${OUT_DIR}/uvm_nb_commercial.vdb"
    if [ "${REUSE_EXISTING}" = "1" ] && [ -f "${NB_DIR}/.pass" ] && [ -d "${NB_VDB}/snps" ]; then
        echo "[StageB reuse] PASS: uvm_nb_commercial"
    else
        rm -rf "${NB_DIR}" "${NB_VDB}"
        mkdir -p "${NB_DIR}"
        cat > "${NB_DIR}/hier.cfg" <<'EOF'
+tree tb_top.u_soc.u_dut
-module axi_sram
-module axi_ddr_model
-module axi_flash_image_model
-module spi_flash_behavioral
-module qspi_flash_quad_behavioral
-module axi_protocol_checker
-module soc_observation_bind
-module soc_observation_if
-module retire_trace_capture
-module cov_cpu_isa_pipeline
-module cov_bpu
-module cov_mdu
-module cov_l1_cache_nb
-module cov_fpu_ieee
-module cov_fabric_xbar
EOF
        echo "[StageB] Compiling UVM Nonblocking SoC..."
        (
            cd "${NB_DIR}"
            ${EDA} vcs -j1 -full64 -sverilog -ntb_opts uvm -timescale=1ns/1ps -debug_access+all \
                +define+SOC_FPU_ENABLE=1 +define+SOC_SRS_ENABLE=1 +define+SOC_PERF_COUNTERS=1 \
                +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 \
                +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 \
                +define+COV_BIND_CPU +define+COV_BIND_CACHE_NB +define+COV_BIND_FPU +define+COV_BIND_FABRIC \
                ${CM_COMP} -cm_dir "${NB_VDB}" -cm_hier "${NB_DIR}/hier.cfg" \
                +incdir+"${ROOT}/rtl/include" +incdir+"${ROOT}/rtl/cpu" +incdir+"${ROOT}/rtl/axi" \
                +incdir+"${ROOT}/rtl/perips" +incdir+"${ROOT}/rtl/cache" \
                +incdir+"${ROOT}/tb/uvm_tb/agents" +incdir+"${ROOT}/tb/uvm_tb/env" \
                +incdir+"${ROOT}/tb/uvm_tb/tests" +incdir+"${ROOT}/tb/uvm_tb/seqs" \
                +incdir+"${ROOT}/tb/uvm_tb/checkers" +incdir+"${ROOT}/tb/uvm_tb/tb_top" \
                "${FCOV_SRCS_ARR[@]}" "${UVM_RTL_FILES[@]}" "${UVM_TB_FILES[@]}" -l compile.log
        ) > "${NB_DIR}/compile_outer.log" 2>&1

        run_nb_sim() {
            local cm_name=$1 uvm_test=$2 seed=$3 fw_hex=$4 expect_mode=$5
            local log="${NB_DIR}/sim_${cm_name}.log"
            echo "[StageB]   Running ${cm_name}..."
            if ! (
                cd "${NB_DIR}"
                timeout 180s ${EDA} ./simv -no_save +UVM_TESTNAME="${uvm_test}" +UVM_VERBOSITY=UVM_LOW \
                    +ntb_random_seed="${seed}" +FW_HEX="${fw_hex}" +FLASH_IMAGE="${ROOT}/tb/uvm_tb/data/flash_xip_image.hex" \
                    ${CM} -cm_dir "${NB_VDB}" -cm_name "${cm_name}" -l "${log}"
            ) >/dev/null 2>&1; then
                echo "  FAIL (exec): ${cm_name} (see ${log})"
                FAIL_COUNT=$((FAIL_COUNT + 1))
                return 0
            fi
            if grep -qE "UVM_ERROR : +[1-9]|UVM_FATAL : +[1-9]|REGRESSION_TEST_FAILED|Simulation Timeout" "${log}"; then
                echo "  FAIL (err): ${cm_name} (see ${log})"
                FAIL_COUNT=$((FAIL_COUNT + 1))
                return 0
            fi
            if [ "${expect_mode}" = "UVM" ]; then
                if ! grep -q "UVM_ERROR :    0" "${log}" || ! grep -q "UVM_FATAL :    0" "${log}"; then
                    echo "  FAIL (uvm_sum): ${cm_name}"
                    FAIL_COUNT=$((FAIL_COUNT + 1))
                    return 0
                fi
            else
                if ! grep -q "REGRESSION_TEST_SUCCESS" "${log}"; then
                    echo "  FAIL (fw_mark): ${cm_name}"
                    FAIL_COUNT=$((FAIL_COUNT + 1))
                    return 0
                fi
            fi
            echo "    PASS: ${cm_name}"
        }

        SMOKE_HEX="${ROOT}/build/firmware/soc_smoke/firmware.hex"
        for fw in bitswap branch_likely cache_sweep fpu_branch fpu_double fpu_rounding fpu_single \
                  isa_r2_sweep l1_axi_error l1_nonblocking_maintenance llsc mdu_cpu \
                  qemu_system_l1_ddr soc_smoke; do
            run_nb_sim "nb_fw_${fw}" "soc_base_test" 1 "${ROOT}/build/firmware/${fw}/firmware.hex" "FW"
        done
        for s in 1 2 3; do
            run_nb_sim "nb_uvm_bus_stress_s${s}" "soc_bus_stress_test" "${s}" "${SMOKE_HEX}" "FW"
        done
        run_nb_sim "nb_uvm_cp0_exc" "soc_cpu_cp0_exception_test" 1 "${SMOKE_HEX}" "UVM"
        run_nb_sim "nb_uvm_fabric"  "soc_fabric_contract_test" 1 "${SMOKE_HEX}" "UVM"
        for s in $(seq 101 112); do
            run_nb_sim "nb_isg_${s}" "soc_base_test" 1 "${OUT_DIR}/isg_corpus/seed_${s}/firmware.hex" "FW"
        done
        if [ "${FAIL_COUNT}" -eq 0 ]; then
            touch "${NB_DIR}/.pass"
        fi
    fi
fi

# =====================================================================
# Stage C: Clean Unit Gates & Wrapped SoC Variants (199+ VDBs)
# =====================================================================
if has_stage C; then
    ensure_firmwares
    source "${ROOT}/scripts/lib/commercial_units.sh"
    run_commercial_units
fi

# =====================================================================
# Stage D: Wave E Targeted Subsystem Closure Benches
# =====================================================================
if has_stage D; then
    run_u wave_e_xbar_cov "+tree tb_wave_e_xbar_cov.u_xbar5\n+tree tb_wave_e_xbar_cov.u_brom\n-module cov_fabric_xbar" "
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+COV_BIND_FABRIC \
            ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
            ${FCOV_SRCS} '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' \
            '${ROOT}/tb/coverage/unit_benches/tb_wave_e_xbar_cov.sv' -top tb_wave_e_xbar_cov -l compile.log &&
        timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_e_xbar_cov -l sim.log &&
        grep -q 'REGRESSION_TEST_SUCCESS tb_wave_e_xbar_cov' sim.log
    "

    run_u wave_e_cache_cov "+tree tb_wave_e_cache_cov.u_nb_wt\n+tree tb_wave_e_cache_cov.u_dc\n+tree tb_wave_e_cache_cov.u_dc_coh\n+tree tb_wave_e_cache_cov.u_ic\n+tree tb_wave_e_cache_cov.u_l2\n-module cov_icache\n-module cov_dcache\n-module cov_l2_cache_wt\n-module cov_l1_cache_nb" "
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+COV_BIND_CACHE_BLK +define+COV_BIND_CACHE_NB \
            ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
            ${FCOV_SRCS} '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/icache.v' '${ROOT}/rtl/cache/sram_async_rd_wrapper.v' '${ROOT}/rtl/cache/l2_cache_wt.v' \
            '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/tb/coverage/unit_benches/tb_wave_e_cache_cov.sv' -top tb_wave_e_cache_cov -l compile.log &&
        timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_e_cache_cov -l sim.log &&
        grep -q 'REGRESSION_TEST_SUCCESS tb_wave_e_cache_cov' sim.log
    "

    run_u wave_e_periph_toggle_cond_cov "+tree tb_wave_e_periph_toggle_cond_cov.u_qspi_std\n+tree tb_wave_e_periph_toggle_cond_cov.u_qspi_quad\n+tree tb_wave_e_periph_toggle_cond_cov.u_qspi_cmd_abort\n+tree tb_wave_e_periph_toggle_cond_cov.u_ddr_corr\n+tree tb_wave_e_periph_toggle_cond_cov.u_ddr_uncorr\n+tree tb_wave_e_periph_toggle_cond_cov.u_ddr_fatal\n+tree tb_wave_e_periph_toggle_cond_cov.u_dma\n+tree tb_wave_e_periph_toggle_cond_cov.u_vic\n+tree tb_wave_e_periph_toggle_cond_cov.u_uart\n+tree tb_wave_e_periph_toggle_cond_cov.u_wdt\n+tree tb_wave_e_periph_toggle_cond_cov.u_jtag\n+tree tb_wave_e_periph_toggle_cond_cov.u_mmu_ctx\n-module cov_qspi_xip\n-module cov_ddr4_ctrl\n-module cov_dma" "
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
            +define+COV_BIND_QSPI +define+COV_BIND_DDR4 +define+COV_BIND_DMA \
            ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
            ${FCOV_SRCS} '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_retry_policy.v' \
            '${ROOT}/rtl/perips/qspi_axi_xip.v' '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' \
            '${ROOT}/rtl/perips/apb_axi_dma.v' '${ROOT}/rtl/perips/apb_vic.v' '${ROOT}/rtl/perips/apb_uart_16550.v' \
            '${ROOT}/rtl/perips/apb_wdt.v' '${ROOT}/rtl/clock/sync_2ff.v' '${ROOT}/rtl/perips/jtag_debug_top.v' '${ROOT}/rtl/cpu/mmu_asid_allocator.v' \
            '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' '${ROOT}/rtl/cpu/mmu_context_allocator.v' \
            '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' '${ROOT}/rtl/perips/apb_mmu_context_status.v' \
            '${ROOT}/tb/coverage/unit_benches/tb_wave_e_periph_toggle_cond_cov.sv' -top tb_wave_e_periph_toggle_cond_cov -l compile.log &&
        timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_e_periph_toggle_cond_cov -l sim.log &&
        grep -q 'REGRESSION_TEST_SUCCESS tb_wave_e_periph_toggle_cond_cov' sim.log
    "

    run_u wave_e_cpu_fpu_mmu_cov "+tree tb_wave_e_cpu_fpu_mmu_cov.u_rob_f4_raa\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_rob_f4_nraa\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_fpu\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_mdu\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_tlb\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_mmu\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_ptw_ad\n+tree tb_wave_e_cpu_fpu_mmu_cov.u_cpu_e\n-module cov_cpu_isa_pipeline\n-module cov_bpu\n-module cov_mdu\n-module cov_mmu_tlb\n-module cov_mmu_unit\n-module cov_mmu_ptw\n-module cov_fpu_ieee" "
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
            +define+SOC_MMU_ENABLE=1 +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_FPU_ENABLE=1 +define+SOC_SRS_ENABLE=1 +define+SOC_PERF_COUNTERS=1 +define+SOC_BPU_ENABLE=1 \
            +define+COV_BIND_CPU +define+COV_BIND_MMU +define+COV_BIND_FPU \
            ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
            ${FCOV_SRCS} '${ROOT}/rtl/cpu/mips_alu.v' '${ROOT}/rtl/cpu/mips_bpu.v' '${ROOT}/rtl/cpu/mips_control.v' \
            '${ROOT}/rtl/cpu/mips_cp0.v' '${ROOT}/rtl/cpu/mips_ex_mem_reg.v' '${ROOT}/rtl/cpu/mips_ex_stage.v' \
            '${ROOT}/rtl/cpu/mips_fpu.v' '${ROOT}/rtl/cpu/mips_id_ex_reg.v' '${ROOT}/rtl/cpu/mips_id_stage.v' \
            '${ROOT}/rtl/cpu/mips_if_id_reg.v' '${ROOT}/rtl/cpu/mips_if_stage.v' '${ROOT}/rtl/cpu/mips_mdu.v' \
            '${ROOT}/rtl/cpu/mips_mem_stage.v' '${ROOT}/rtl/cpu/mips_mem_wb_reg.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' \
            '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/rtl/cpu/mips_page_table_tlb_refill.v' '${ROOT}/rtl/cpu/mips_page_table_walker.v' \
            '${ROOT}/rtl/cpu/mips_perf_counters.v' '${ROOT}/rtl/cpu/mips_regfile.v' '${ROOT}/rtl/cpu/mips_rob.v' \
            '${ROOT}/rtl/cpu/mips_rob_fifo.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_wb_stage.v' \
            '${ROOT}/rtl/cpu/mips_cpu.v' '${ROOT}/tb/coverage/unit_benches/tb_wave_e_cpu_fpu_mmu_cov.sv' -top tb_wave_e_cpu_fpu_mmu_cov -l compile.log &&
        timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_e_cpu_fpu_mmu_cov -l sim.log &&
        grep -q 'REGRESSION_TEST_SUCCESS tb_wave_e_cpu_fpu_mmu_cov' sim.log
    "

    run_u wave_f_cov "+tree tb_wave_f_cov.u_mdu\n+tree tb_wave_f_cov.u_sram_be" "
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' \
            ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
            '${ROOT}/rtl/cpu/mips_mdu.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
            '${ROOT}/tb/coverage/unit_benches/tb_wave_f_cov.sv' -top tb_wave_f_cov -l compile.log &&
        timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_f_cov -l sim.log &&
        grep -q 'REGRESSION_TEST_SUCCESS tb_wave_f_cov' sim.log
    "

    run_u wave_f_ejtag_cov "+tree tb_mips_ejtag_unit.u_dut" "
        ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' \
            ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
            '${ROOT}/rtl/cpu/mips_ejtag_unit.v' \
            '${ROOT}/tb/unit/ejtag/tb_mips_ejtag_unit.sv' -top tb_mips_ejtag_unit -l compile.log &&
        timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_f_ejtag_cov -l sim.log &&
        grep -q 'REGRESSION_TEST_SUCCESS ejtag_debug' sim.log
    "
fi

if [ "${FAIL_COUNT}" -ne 0 ]; then
    echo "COMMERCIAL_CLOSURE_ABORT: fail_count=${FAIL_COUNT}" >&2
    exit 1
fi

# =====================================================================
# Stage E: Fresh Zero-Fake-Exclusion URG Merge & Commercial Audit
# =====================================================================
if has_stage E; then
    URG_DIRS=()
    [ -d "${OUT_DIR}/uvm_blk_commercial.vdb/snps" ] && URG_DIRS+=("-dir" "${OUT_DIR}/uvm_blk_commercial.vdb")
    [ -d "${OUT_DIR}/uvm_nb_commercial.vdb/snps" ]  && URG_DIRS+=("-dir" "${OUT_DIR}/uvm_nb_commercial.vdb")
    for v in "${U}"/*.vdb; do
        [ -d "${v}/snps" ] && URG_DIRS+=("-dir" "${v}")
    done
    if [ "${#URG_DIRS[@]}" -eq 0 ]; then
        echo "ERROR: no VDBs found to merge under ${OUT_DIR}" >&2
        exit 1
    fi
    echo "[StageE] Merging ${#URG_DIRS[@]} VDB args into report_commercial (zero fake exclusions)..."
    rm -rf "${OUT_DIR}/merged_commercial.vdb" "${OUT_DIR}/report_commercial"
    EDA_MEMORY_MAX="${EDA_MEMORY_MAX:-3000M}" "${EDA}" urg -full64 -lca "${URG_DIRS[@]}" \
        -flex_merge union -flex_merge code_union \
        -dbname "${OUT_DIR}/merged_commercial.vdb" \
        -report "${OUT_DIR}/report_commercial" -format text -log "${OUT_DIR}/urg_commercial.log"

    for pat in UCAPI-UNNOSTR UCAPI-MSRCCHG UCAPI-INSTANCEMISMATCH; do
        cnt=$(grep -c "${pat}" "${OUT_DIR}/urg_commercial.log" || true)
        echo "  URG check ${pat}=${cnt}"
        if [ "${cnt}" -ne 0 ]; then
            echo "ERROR: URG emitted ${cnt} ${pat} errors (see ${OUT_DIR}/urg_commercial.log)" >&2
            exit 1
        fi
    done

    cat "${OUT_DIR}/report_commercial/dashboard.txt"
    if [ "${SKIP_GROUP_100_GATE:-0}" = "1" ]; then
        python3 "${ROOT}/scripts/check_commercial_coverage.py" "${OUT_DIR}/report_commercial" || true
    else
        python3 "${ROOT}/scripts/check_commercial_coverage.py" "${OUT_DIR}/report_commercial" --require-100-groups
    fi
fi

echo "REGRESSION_TEST_SUCCESS commercial_coverage_closure"
