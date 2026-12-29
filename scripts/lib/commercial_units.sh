#!/usr/bin/env bash
# Auto-generated clean unit & wrapped-SoC coverage matrix (all 199 baseline VDBs + functional binds).
# Sourced by scripts/run_commercial_coverage_closure.sh; never invoked standalone.

run_commercial_units() {
    mkdir -p "${FW_STAGE_DIR}/fw_core_subsys_c5" "${FW_STAGE_DIR}/fw_dual_core_wdt_c5" \
             "${FW_STAGE_DIR}/dual_core_b000" "${FW_STAGE_DIR}/dual_core_toggle_cov" "${FW_STAGE_DIR}/mmu_refill_hw" \
             "${FW_STAGE_DIR}/wave_s_cpu_cond_cov" "${FW_STAGE_DIR}/wave_u_snoop_stress" \
             "${FW_STAGE_DIR}/wave_aa_soc_snoop"

    # Build self-contained custom assembly/C firmwares required by Stage C tests
    mips64-linux-gnu-gcc -mabi=32 -march=mips32r2 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/core_subsys_c5.s" -o "${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.elf" "${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.bin" "${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.hex"

    mips64-linux-gnu-gcc -mabi=32 -mips32 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/dual_core_wdt_c5.s" -o "${FW_STAGE_DIR}/fw_dual_core_wdt_c5/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/fw_dual_core_wdt_c5/firmware.elf" "${FW_STAGE_DIR}/fw_dual_core_wdt_c5/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/fw_dual_core_wdt_c5/firmware.bin" "${FW_STAGE_DIR}/fw_dual_core_wdt_c5/firmware.hex"

    mips64-linux-gnu-gcc -mabi=32 -mips32 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/dual_core_b000.s" -o "${FW_STAGE_DIR}/dual_core_b000/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/dual_core_b000/firmware.elf" "${FW_STAGE_DIR}/dual_core_b000/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/dual_core_b000/firmware.bin" "${FW_STAGE_DIR}/dual_core_b000/firmware.hex"

    mips64-linux-gnu-gcc -mabi=32 -march=mips32r2 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/dual_core_toggle_cov.s" -o "${FW_STAGE_DIR}/dual_core_toggle_cov/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/dual_core_toggle_cov/firmware.elf" "${FW_STAGE_DIR}/dual_core_toggle_cov/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/dual_core_toggle_cov/firmware.bin" "${FW_STAGE_DIR}/dual_core_toggle_cov/firmware.hex"

    mips64-linux-gnu-gcc -mabi=32 -march=mips32r2 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/wave_s_cpu_cond_cov.s" -o "${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.elf" "${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.bin" "${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.hex"

    mips64-linux-gnu-gcc -mabi=32 -march=mips32r2 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/wave_u_snoop_stress.s" -o "${FW_STAGE_DIR}/wave_u_snoop_stress/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/wave_u_snoop_stress/firmware.elf" "${FW_STAGE_DIR}/wave_u_snoop_stress/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/wave_u_snoop_stress/firmware.bin" "${FW_STAGE_DIR}/wave_u_snoop_stress/firmware.hex"

    mips64-linux-gnu-gcc -mabi=32 -march=mips32r2 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic \
        -T "${ROOT}/tb/soc_test/fw/tests/dual_core_ipi/link.ld" -nostdlib \
        "${ROOT}/tb/coverage/unit_benches/wave_aa_soc_snoop.s" -o "${FW_STAGE_DIR}/wave_aa_soc_snoop/firmware.elf"
    mips64-linux-gnu-objcopy -O binary "${FW_STAGE_DIR}/wave_aa_soc_snoop/firmware.elf" "${FW_STAGE_DIR}/wave_aa_soc_snoop/firmware.bin"
    python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${FW_STAGE_DIR}/wave_aa_soc_snoop/firmware.bin" "${FW_STAGE_DIR}/wave_aa_soc_snoop/firmware.hex"

    make -C "${ROOT}/tb/soc_test/fw/tests/mmu_refill" OUT_DIR="${FW_STAGE_DIR}/mmu_refill_hw" FW_BASE=firmware \
        EXTRA_CFLAGS=-DSOC_HW_WALKER clean all >/dev/null

    # Ensure prerequisite build/firmware hexes exist cleanly
    for fw in llsc ddr4_status vic_full_sources uart_cts uart_external_rx \
              dma_reset_inflight wdt_boot_failure direct_jal dma_cpu cpu_load_return \
              l1_maintenance l2_e2e coh_diag vic_cpu l1_axi_error l1_axi_error_two \
              dma_axi_error mmu_dual_core_shootdown soc_smoke \
              isa_r2_sweep branch_likely mdu_cpu perf_cpu cp0_sweep l2_cpu \
              uart_cpu qemu_system_wait qemu_system_bd_exception qemu_system_di_ei qemu_system_unaligned; do
        if [ ! -f "${ROOT}/build/firmware/${fw}/firmware.hex" ]; then
            if [ -d "${ROOT}/tb/soc_test/fw/tests/${fw}" ] && [ -f "${ROOT}/tb/soc_test/fw/tests/${fw}/Makefile" ]; then
                make -C "${ROOT}/tb/soc_test/fw/tests/${fw}" OUT_DIR="${ROOT}/build/firmware/${fw}" FW_BASE=firmware all >/dev/null
            else
                make -C "${ROOT}/tb/soc_test/fw" FW_NAME="${fw}" OUT_DIR="${ROOT}/build/firmware/${fw}" FW_BASE=firmware all >/dev/null
            fi
        fi
    done
    if [ ! -f "${ROOT}/build/firmware/llsc_coherency/firmware.hex" ]; then
        make -C "${ROOT}/tb/soc_test/fw" FW_NAME=llsc COHERENCY=1 OUT_DIR="${ROOT}/build/firmware/llsc_coherency" FW_BASE=firmware all >/dev/null
    fi
    if [ ! -f "${ROOT}/build/firmware/l1_ddr_nonblocking/firmware.hex" ]; then
        make -C "${ROOT}/tb/soc_test/fw/tests/l1_ddr_nonblocking" OUT_DIR="${ROOT}/build/firmware/l1_ddr_nonblocking" FW_BASE=firmware all >/dev/null
    fi
    if [ ! -f "${ROOT}/build/firmware/dual_core_ipi/firmware.hex" ]; then
        make -C "${ROOT}/tb/soc_test/fw" FW_NAME=dual_core_ipi OUT_DIR="${ROOT}/build/firmware/dual_core_ipi" FW_BASE=firmware all >/dev/null
    fi

run_u alu "+tree tb_mips_alu.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_alu.v' '${ROOT}/tb/unit/alu/tb_mips_alu.sv' -top tb_mips_alu -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name alu -l sim.log && grep -q 'TB PASS' sim.log
"

run_u apb_ddr4_status "+tree tb_apb_ddr4_status.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_ddr4_status.v' '${ROOT}/tb/unit/ddr4/tb_apb_ddr4_status.sv' -top tb_apb_ddr4_status -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name apb_ddr4_status -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS apb_ddr4_status' sim.log
"

run_u apb_misc_perips_cov "+tree tb_apb_misc_perips_cov.u_perf\n+tree tb_apb_misc_perips_cov.u_wdt\n+tree tb_apb_misc_perips_cov.u_boot\n+tree tb_apb_misc_perips_cov.u_qspi_st\n+tree tb_apb_misc_perips_cov.u_ddr4_st\n+tree tb_apb_misc_perips_cov.u_ddr4_st_inj\n+tree tb_apb_misc_perips_cov.u_gpio\n+tree tb_apb_misc_perips_cov.u_timer\n+tree tb_apb_misc_perips_cov.u_vic\n+tree tb_apb_misc_perips_cov.u_arb" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_perf_counters.v' '${ROOT}/rtl/perips/apb_wdt.v' '${ROOT}/rtl/perips/apb_boot_status.v' \
        '${ROOT}/rtl/perips/apb_qspi_status.v' '${ROOT}/rtl/perips/apb_ddr4_status.v' '${ROOT}/rtl/perips/apb_gpio.v' \
        '${ROOT}/rtl/perips/apb_timer.v' '${ROOT}/rtl/perips/apb_vic.v' '${ROOT}/rtl/perips/qspi_shared_pin_arbiter.v' \
        '${ROOT}/tb/unit/wdt/tb_apb_misc_perips_cov.sv' -top tb_apb_misc_perips_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name apb_misc_perips_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS apb_misc_perips_cov' sim.log
"

run_u apb_mmu_ipi_status "+tree tb_apb_mmu_ipi_status.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_ipi_shootdown.v' '${ROOT}/rtl/perips/apb_mmu_ipi_status.v' '${ROOT}/tb/unit/tlb/tb_apb_mmu_ipi_status.sv' -top tb_apb_mmu_ipi_status -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name apb_mmu_ipi_status -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS apb_mmu_ipi_status' sim.log
"

run_u axi2apb "+tree tb_axi2apb_bridge.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi2apb_bridge.v' '${ROOT}/tb/unit/axi/tb_axi2apb_bridge.sv' -top tb_axi2apb_bridge -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name axi2apb -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS axi2apb_write_timing' sim.log
"

run_u axi_timeout_guard "+tree tb_axi_timeout_guard.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' '${ROOT}/tb/unit/axi/tb_axi_timeout_guard.sv' -top tb_axi_timeout_guard -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name axi_timeout_guard -l sim.log && grep -q 'AXI_TIMEOUT_GUARD_PASS' sim.log
"

run_u soc_fabric_bushang "+tree tb_soc_fabric_bushang.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/rtl/soc_fabric.v' '${ROOT}/tb/unit/axi/tb_soc_fabric_bushang.sv' -top tb_soc_fabric_bushang -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name soc_fabric_bushang -l sim.log && grep -q 'SOC_FABRIC_BUSHANG_PASS' sim.log
"

run_u mips_ejtag_unit "+tree tb_mips_ejtag_unit.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_ejtag_unit.v' '${ROOT}/tb/unit/ejtag/tb_mips_ejtag_unit.sv' -top tb_mips_ejtag_unit -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_ejtag_unit -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS ejtag_debug' sim.log
"

run_soc_wrapped "soc_ejtag_e2e" "+define+SOC_EJTAG_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" "${ROOT}/build/firmware/ejtag_debug_e2e/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_u axi_ddr4_controller "+tree tb_axi_ddr4_controller.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' '${ROOT}/tb/unit/ddr4/tb_axi_ddr4_controller.sv' -top tb_axi_ddr4_controller -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +DDR_HEX='${ROOT}/tb/unit/ddr4/ddr_preload.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name axi_ddr4_controller -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS axi_ddr4_controller' sim.log
"

run_u axi_ddr4_cov "+tree tb_axi_ddr4_cov.u_norm\n+tree tb_axi_ddr4_cov.u_init_fail\n+tree tb_axi_ddr4_cov.u_fatal\n+tree tb_axi_ddr4_cov.u_ecc_corr\n+tree tb_axi_ddr4_cov.u_ecc_uncorr\n+tree tb_axi_ddr4_cov.u_lat2" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' '${ROOT}/tb/unit/ddr4/tb_axi_ddr4_cov.sv' -top tb_axi_ddr4_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name axi_ddr4_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS axi_ddr4_cov' sim.log
"

run_u axi_ddr4_stress "+tree tb_axi_ddr4_controller_stress.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' '${ROOT}/tb/unit/ddr4/tb_axi_ddr4_controller_stress.sv' -top tb_axi_ddr4_controller_stress -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name axi_ddr4_stress -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS axi_ddr4_controller_stress' sim.log
"

run_u axi_spi_flash "+tree tb_axi_spi_flash.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/axi_spi_flash.v' '${ROOT}/tb/unit/flash/tb_axi_spi_flash.sv' -top tb_axi_spi_flash -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name axi_spi_flash -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS axi_spi_flash' sim.log
"

run_u boot_rom "+tree tb_axi_boot_rom.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' '${ROOT}/tb/unit/bootrom/tb_axi_boot_rom.v' -top tb_axi_boot_rom -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name boot_rom -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS axi_boot_rom' sim.log
"

run_u boot_rom_plus "+tree tb_wrap_boot_rom_plus.u_tb.dut" "
    printf 'module tb_wrap_boot_rom_plus;\n  tb_axi_boot_rom u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' '${ROOT}/tb/unit/bootrom/tb_axi_boot_rom.v' wrap.sv -top tb_wrap_boot_rom_plus -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +BOOT_ROM_HEX='${ROOT}/build/firmware/soc_smoke/firmware.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name boot_rom_plus -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS axi_boot_rom' sim.log
"

run_u boot_status "+tree tb_boot_status.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_boot_status.v' '${ROOT}/tb/unit/wdt/tb_boot_status.v' -top tb_boot_status -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name boot_status -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS boot_status' sim.log
"

run_u bpu "+tree tb_mips_bpu.dut\n-module cov_cpu_isa_pipeline\n-module cov_bpu\n-module cov_mdu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_bpu.v' '${ROOT}/tb/unit/bpu/tb_mips_bpu.sv' -top tb_mips_bpu -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name bpu -l sim.log && grep -q 'TB PASS' sim.log
"

run_u cache_d4_cov "+tree tb_cache_d4_cov.u_dc\n+tree tb_cache_d4_cov.u_ic\n+tree tb_cache_d4_cov.u_nb\n+tree tb_cache_d4_cov.u_cax" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/include/soc_config.vh' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/icache.v' \
        '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_cache_d4_cov.sv' -top tb_cache_d4_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cache_d4_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_cache_d4_cov' sim.log
"

run_u cache_subsystem_cov "+tree tb_cache_subsystem_cov.u_dc\n+tree tb_cache_subsystem_cov.u_ic\n+tree tb_cache_subsystem_cov.u_l2\n+tree tb_cache_subsystem_cov.u_l1_wb\n+tree tb_cache_subsystem_cov.u_l1_wt\n+tree tb_cache_subsystem_cov.u_br\n+tree tb_cache_subsystem_cov.u_cpu_ax_m0\n+tree tb_cache_subsystem_cov.u_cpu_ax_m1" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/include/soc_config.vh' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' '${ROOT}/rtl/cache/icache.v' '${ROOT}/rtl/cache/l2_cache_wt.v' '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' '${ROOT}/tb/unit/cache/tb_cache_subsystem_cov.sv' -top tb_cache_subsystem_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cache_subsystem_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cache_subsystem_cov' sim.log
"

run_u core_subsys_blk_c5_cov "+tree tb_core_subsys_c5_cov.u_sub\n-module cov_cpu_isa_pipeline\n-module cov_bpu\n-module cov_mdu" "
    cp '${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.hex' ./firmware.hex &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_PERF_COUNTERS_ENABLE=1 +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_core_subsys_c5_cov.sv' -top tb_core_subsys_c5_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name core_subsys_blk_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_core_subsys_c5_cov' sim.log
"

run_u core_subsys_lin_c5_cov "+tree tb_wrap_core_subsys_lin_c5.u_tb.u_sub\n-module cov_cpu_isa_pipeline\n-module cov_bpu\n-module cov_mdu" "
    cp '${FW_STAGE_DIR}/fw_core_subsys_c5/firmware.hex' ./firmware.hex &&
    printf 'module tb_wrap_core_subsys_lin_c5;\n  tb_core_subsys_c5_cov u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_MMU_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+SOC_CP0_RETIRE_COUNT_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_PERF_COUNTERS_ENABLE=1 +define+SOC_BPU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_core_subsys_c5_cov.sv' wrap.sv -top tb_wrap_core_subsys_lin_c5 -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name core_subsys_lin_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_core_subsys_c5_cov' sim.log
"

run_u cp0_blk_c5_cov "+tree tb_cp0_c5_cov.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_cp0.v' '${ROOT}/tb/coverage/unit_benches/tb_cp0_c5_cov.sv' -top tb_cp0_c5_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cp0_blk_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_cp0_c5_cov' sim.log
"

run_u cp0_lin_c5_cov "+tree tb_wrap_cp0_lin_c5.u_tb.dut" "
    printf 'module tb_wrap_cp0_lin_c5;\n  tb_cp0_c5_cov u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_CP0_RETIRE_COUNT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_cp0.v' '${ROOT}/tb/coverage/unit_benches/tb_cp0_c5_cov.sv' wrap.sv -top tb_wrap_cp0_lin_c5 -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cp0_lin_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_cp0_c5_cov' sim.log
"

run_u cp0_timer "+tree tb_cp0_timer.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_cp0.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/tb/unit/cp0/tb_cp0_timer.sv' -top tb_cp0_timer -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cp0_timer -l sim.log && grep -q '^TB PASS' sim.log
"

run_u cpu_blocks_cov_a "+tree tb_cpu_blocks_cov.u_bpu\n+tree tb_cpu_blocks_cov.u_ctrl\n+tree tb_cpu_blocks_cov.u_id\n+tree tb_cpu_blocks_cov.u_if\n+tree tb_cpu_blocks_cov.u_rob1\n+tree tb_cpu_blocks_cov.u_rob4\n+tree tb_cpu_blocks_cov.u_rfifo4\n+tree tb_cpu_blocks_cov.u_rfifo1\n+tree tb_cpu_blocks_cov.u_cp0\n+tree tb_cpu_blocks_cov.u_mmu\n+tree tb_cpu_blocks_cov.u_pw_4k\n+tree tb_cpu_blocks_cov.u_pw_256m" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_MICRO_TLB_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=0 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CPU_BLK_FILES} -top tb_cpu_blocks_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_blocks_cov_a -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS cpu_blocks_cov' sim.log
"

run_u cpu_blocks_cov_b "+tree tb_wrap_cpu_blocks_b.u_tb.u_bpu\n+tree tb_wrap_cpu_blocks_b.u_tb.u_ctrl\n+tree tb_wrap_cpu_blocks_b.u_tb.u_id\n+tree tb_wrap_cpu_blocks_b.u_tb.u_if\n+tree tb_wrap_cpu_blocks_b.u_tb.u_rob1\n+tree tb_wrap_cpu_blocks_b.u_tb.u_rob4\n+tree tb_wrap_cpu_blocks_b.u_tb.u_rfifo4\n+tree tb_wrap_cpu_blocks_b.u_tb.u_rfifo1\n+tree tb_wrap_cpu_blocks_b.u_tb.u_cp0\n+tree tb_wrap_cpu_blocks_b.u_tb.u_mmu\n+tree tb_wrap_cpu_blocks_b.u_tb.u_pw_4k\n+tree tb_wrap_cpu_blocks_b.u_tb.u_pw_256m" "
    printf 'module tb_wrap_cpu_blocks_b;\n  tb_cpu_blocks_cov u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_MICRO_TLB_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CPU_BLK_FILES} wrap.sv -top tb_wrap_cpu_blocks_b -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_blocks_cov_b -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS cpu_blocks_cov' sim.log
"

run_u cpu_d4_nb_guest_cov "$(make_hier tb_cpu_d4_nb_guest_cov)" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
        +define+TB_TOP_NAME=tb_cpu_d4_nb_guest_cov \
        +define+SOC_LINUX_GUEST_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 \
        +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 \
        +define+SOC_BPU_ENABLE=1 \
        +define+SOC_PERF_COUNTERS=1 +define+SOC_PERF_COUNTERS_ENABLE=1 +define+SOC_CP0_RETIRE_COUNT_ENABLE=1 \
        +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 \
        ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_cpu_d4_cov.sv' -top tb_cpu_d4_nb_guest_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_d4_nb_guest_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_cpu_d4_cov' sim.log
"

run_u cpu_d4_nb_nol1_cov "$(make_hier tb_cpu_d4_nb_nol1_cov)" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
        +define+TB_TOP_NAME=tb_cpu_d4_nb_nol1_cov \
        +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 \
        +define+SOC_BPU_ENABLE=1 \
        +define+SOC_PERF_COUNTERS=1 +define+SOC_PERF_COUNTERS_ENABLE=1 +define+SOC_CP0_RETIRE_COUNT_ENABLE=1 \
        +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 \
        ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_cpu_d4_cov.sv' -top tb_cpu_d4_nb_nol1_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_d4_nb_nol1_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_cpu_d4_cov' sim.log
"

run_u cpu_d4_rollback_cov "$(make_hier tb_cpu_d4_rollback_cov)" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
        +define+TB_TOP_NAME=tb_cpu_d4_rollback_cov \
        +define+SOC_DELAY_SLOT_ROLLBACK_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 \
        +define+SOC_BPU_ENABLE=1 \
        +define+SOC_PERF_COUNTERS=1 +define+SOC_PERF_COUNTERS_ENABLE=1 +define+SOC_CP0_RETIRE_COUNT_ENABLE=1 \
        +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 \
        ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_cpu_d4_cov.sv' -top tb_cpu_d4_rollback_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_d4_rollback_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_cpu_d4_cov' sim.log
"

run_u cpu_dside_hardware_walker "+tree tb_cpu_dside_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_dside_hardware_walker.sv' -top tb_cpu_dside_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_dside_hardware_walker -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_dside_hardware_walker' sim.log
"

run_u cpu_hw_walker_16K "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h0003\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_16K -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_16M "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h0fff\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_16M -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_1M "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h00ff\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_1M -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_256K "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h003f\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_256K -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_256M "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'hffff\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_256M -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_4K "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps  +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_4K -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_4M "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h03ff\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_4M -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_64K "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h000f\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_64K -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_hw_walker_64M "+tree tb_cpu_hardware_walker.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \"+define+SOC_HARDWARE_WALKER_PAGE_MASK=16'h3fff\" +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${CPU_SRCS} '${ROOT}/tb/unit/mmu/tb_cpu_hardware_walker.sv' -top tb_cpu_hardware_walker -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_hw_walker_64M -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS cpu_hardware_walker' sim.log
"

run_u cpu_scheduler "+tree tb_cpu_scheduler.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/cpu_scheduler.v' '${ROOT}/tb/unit/cpu_test/tb_cpu_scheduler.sv' -top tb_cpu_scheduler -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_scheduler -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS cpu_scheduler' sim.log
"

run_u cpu_scheduler_llsc "+tree tb_cpu_scheduler_integration.u_sched\n+tree tb_cpu_scheduler_integration.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+LL_INTERRUPT_BOUNDARY_TEST \
        ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_cpu_scheduler_integration.sv' -top tb_cpu_scheduler_integration -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_scheduler_llsc -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u cpu_scheduler_ctx "+tree tb_wrap_sched_ctx.u_tb.u_sched\n+tree tb_wrap_sched_ctx.u_tb.u_cpu" "
    printf 'module tb_wrap_sched_ctx;\n  tb_cpu_scheduler_integration u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_cpu_scheduler_integration.sv' wrap.sv -top tb_wrap_sched_ctx -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name cpu_scheduler_ctx -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS cpu_scheduler_integration' sim.log
"

run_u dcache_attr "+tree tb_dcache_attr.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/tb/unit/dcache/tb_dcache_attr.sv' -top tb_dcache_attr -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name dcache_attr -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS dcache_attr' sim.log
"

run_u dcache_coh "+tree tb_dcache_coherency.c0\n+tree tb_dcache_coherency.c1" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/tb/unit/dcache/tb_dcache_coherency.sv' -top tb_dcache_coherency -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name dcache_coh -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS dcache_coherency' sim.log
"

run_u dcache_parity "+tree tb_dcache.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/tb/unit/dcache/tb_dcache.v' -top tb_dcache -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name dcache_parity -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS dcache' sim.log
"

run_u ddr4_phy_behavioral "+tree tb_ddr4_phy_behavioral.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/ddr4_phy_behavioral.v' '${ROOT}/tb/unit/ddr4/tb_ddr4_phy_behavioral.sv' -top tb_ddr4_phy_behavioral -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ddr4_phy_behavioral -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS ddr4_phy_behavioral' sim.log
"

run_u ddr4_pic_integration "+tree tb_ddr4_pic_integration.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" ${PERIP_SRCS} '${ROOT}/tb/unit/ddr4/tb_ddr4_pic_integration.sv' -top tb_ddr4_pic_integration -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ddr4_pic_integration -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS ddr4_pic_integration' sim.log
"

run_u ddr_periph_d4_cov "+tree tb_ddr_periph_d4_cov.u_phy\n+tree tb_ddr_periph_d4_cov.u_ddr_ecc\n+tree tb_ddr_periph_d4_cov.u_ddr_noecc\n+tree tb_ddr_periph_d4_cov.u_dma\n+tree tb_ddr_periph_d4_cov.u_mmu_ctx\n+tree tb_ddr_periph_d4_cov.u_timer\n+tree tb_ddr_periph_d4_cov.u_brom\n+tree tb_ddr_periph_d4_cov.u_qcmd\n+tree tb_ddr_periph_d4_cov.u_uart\n+tree tb_ddr_periph_d4_cov.u_dbg" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/ddr4_phy_behavioral.v' '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' \
        '${ROOT}/rtl/perips/apb_axi_dma.v' '${ROOT}/rtl/cpu/mmu_asid_allocator.v' '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' \
        '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' '${ROOT}/rtl/cpu/mmu_context_allocator.v' '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' \
        '${ROOT}/rtl/perips/apb_mmu_context_status.v' '${ROOT}/rtl/perips/apb_timer.v' '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/apb_uart_16550.v' '${ROOT}/rtl/clock/reset_sync.v' '${ROOT}/rtl/clock/sync_2ff.v' '${ROOT}/rtl/perips/jtag_debug_top.v' \
        '${ROOT}/rtl/soc_debug_subsystem.v' '${ROOT}/tb/coverage/unit_benches/tb_ddr_periph_d4_cov.sv' -top tb_ddr_periph_d4_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ddr_periph_d4_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_ddr_periph_d4_cov' sim.log
"

run_u dma "+tree tb_dma.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_axi_dma.v' '${ROOT}/tb/unit/dma/tb_dma.v' -top tb_dma -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name dma -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS dma' sim.log
"

run_u dma_cov "+tree tb_dma_cov.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_axi_dma.v' '${ROOT}/tb/unit/dma/tb_dma_cov.sv' -top tb_dma_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name dma_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS dma_cov' sim.log
"

run_u dual_core_axi_c5_cov "+tree tb_dual_core_axi_c5_cov.u_dc" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/rtl/cpu/scu_mesi.v' '${ROOT}/rtl/cpu/scu_axi_bridge.v' '${ROOT}/rtl/cpu/dual_core_axi_subsystem.v' '${ROOT}/tb/coverage/unit_benches/tb_dual_core_axi_c5_cov.sv' -top tb_dual_core_axi_c5_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name dual_core_axi_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_dual_core_axi_c5_cov' sim.log
"

run_u ecc_secded "+tree tb_ecc_secded_32.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/tb/unit/ddr4/tb_ecc_secded_32.sv' -top tb_ecc_secded_32 -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ecc_secded -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS ecc_secded_32' sim.log
"

run_u fetch_pc_alignment "+tree tb_fetch_pc_alignment.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_fetch_pc_alignment.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX='${ROOT}/tb/unit/bootrom/data/fetch_pc_alignment.hex' +SRAM_HEX='${ROOT}/tb/unit/bootrom/data/fetch_pc_alignment.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name fetch_pc_alignment -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS fetch_pc_alignment' sim.log
"

run_u flash_timeout_cov "+tree tb_flash_timeout_cov.u_guard\n+tree tb_flash_timeout_cov.u_guard_notmo\n+tree tb_flash_timeout_cov.u_qcmd\n+tree tb_flash_timeout_cov.u_xip_norm\n+tree tb_flash_timeout_cov.u_xip_to\n+tree tb_flash_timeout_cov.u_xip_norm.u_cmd\n+tree tb_flash_timeout_cov.u_xip_to.u_cmd" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_read_timeout_guard.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' \
        '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/qspi_axi_xip.v' \
        '${ROOT}/tb/unit/flash/tb_flash_timeout_cov.sv' -top tb_flash_timeout_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name flash_timeout_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS flash_timeout_cov' sim.log
"

run_u icache_error "+tree tb_mips_core_icache_exec.u_core" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_mips_core_icache_exec.sv' -top tb_mips_core_icache_exec -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name icache_normal -l sim_norm.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_icache_exec' sim_norm.log &&
    timeout 60s ${EDA} ./simv -no_save +INJECT_ICACHE_ERROR ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name icache_error -l sim_err.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_icache_exec_error' sim_err.log
"

run_u icache_stress "+tree tb_mips_core_icache_stress.u_core" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_mips_core_icache_stress.sv' -top tb_mips_core_icache_stress -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name icache_stress -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_icache_stress' sim.log
"

run_u icache_tag "+tree tb_mips_core_icache_tag.u_core" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_mips_core_icache_tag.sv' -top tb_mips_core_icache_tag -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name icache_tag -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_icache_tag' sim.log
"

run_u icache_unit "+tree tb_icache.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/icache.v' '${ROOT}/tb/unit/icache/tb_icache.v' -top tb_icache -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name icache_unit -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS icache' sim.log
"

run_u l1_nb "+tree tb_l1_cache_nb.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/tb/unit/cache/tb_l1_cache_nb.sv' -top tb_l1_cache_nb -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name l1_nb -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS l1nb' sim.log
"

run_u l1_nb_bridge "+tree tb_l1_cache_nb_axi_bridge.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/tb/unit/cache/tb_l1_cache_nb_axi_bridge.sv' -top tb_l1_cache_nb_axi_bridge -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name l1_nb_bridge -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS l1nb_axi_bridge' sim.log
"

run_u l1_nb_err "+tree tb_l1_cache_nb_errors.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/tb/unit/cache/tb_l1_cache_nb_errors.sv' -top tb_l1_cache_nb_errors -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name l1_nb_err -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS l1nb_errors' sim.log
"

run_u l1_nb_sync "+tree tb_l1_cache_nb_sync.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/l1_cache_nb.v' '${ROOT}/tb/unit/cache/tb_l1_cache_nb_sync.sv' -top tb_l1_cache_nb_sync -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name l1_nb_sync -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS l1nb_sync' sim.log
"

run_u l2_wt "+tree tb_l2_wt.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cache' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' '${ROOT}/rtl/cache/l2_cache_wt.v' '${ROOT}/tb/unit/l2/tb_l2_wt.v' -top tb_l2_wt -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name l2_wt -l sim.log &&
    grep -q 'WT_TEST_SUCCESS' sim.log
"

run_u mdu "+tree tb_mdu.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_mdu.v' '${ROOT}/tb/unit/mdu/tb_mdu.v' -top tb_mdu -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mdu -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mdu' sim.log
"

run_u mdu_cov_r2 "+tree tb_mdu_cov.u_mdu\n+tree tb_mdu_cov.u_ex" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} \
        -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_alu.v' '${ROOT}/rtl/cpu/mips_mdu.v' '${ROOT}/rtl/cpu/mips_ex_stage.v' \
        '${ROOT}/tb/unit/mdu/tb_mdu_cov.sv' -top tb_mdu_cov -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mdu_cov_r2 -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mdu_cov' sim.log
"

run_u mdu_cov_r4 "+tree tb_mdu_cov.u_mdu\n+tree tb_mdu_cov.u_ex" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_MDU_DIV_RADIX=4 ${CM_COMP} \
        -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_alu.v' '${ROOT}/rtl/cpu/mips_mdu.v' '${ROOT}/rtl/cpu/mips_ex_stage.v' \
        '${ROOT}/tb/unit/mdu/tb_mdu_cov.sv' -top tb_mdu_cov -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mdu_cov_r4 -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mdu_cov' sim.log
"

run_u micro_tlb "+tree tb_micro_tlb.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/tb/unit/tlb/tb_micro_tlb.sv' -top tb_micro_tlb -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name micro_tlb -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS micro_tlb' sim.log
"

run_u mips_control_c5_cov "+tree tb_mips_control_c5_cov.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/tb/coverage/unit_benches/tb_mips_control_c5_cov.sv' -top tb_mips_control_c5_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_control_c5_cov -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS tb_mips_control_c5_cov' sim.log
"

run_u mips_control_cache "+tree tb_mips_control_cache.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include'  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/tb/unit/cpu_test/tb_mips_control_cache.sv' -top tb_mips_control_cache -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_control_cache -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u mips_control_cp0 "+tree tb_mips_control_cp0.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/tb/unit/cpu_test/tb_mips_control_cp0.sv' -top tb_mips_control_cp0 -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_control_cp0 -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u mips_control_special2 "+tree tb_mips_control_special2.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include'  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/tb/unit/cpu_test/tb_mips_control_special2.sv' -top tb_mips_control_special2 -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_control_special2 -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u mips_control_special3 "+tree tb_mips_control_special3.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include'  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/tb/unit/cpu_test/tb_mips_control_special3.sv' -top tb_mips_control_special3 -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_control_special3 -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u mips_core_full_features_cov "+tree tb_mips_core_full_features_cov.u_rf\n+tree tb_mips_core_full_features_cov.u_perf\n+tree tb_mips_core_full_features_cov.u_dbg\n+tree tb_mips_core_full_features_cov.u_core\n+tree tb_mips_core_full_features_cov.u_sub\n+tree tb_mips_core_full_features_cov.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_PERF_COUNTERS=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_mips_core_full_features_cov.sv' -top tb_mips_core_full_features_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_core_full_features_cov -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_full_features_cov' sim.log
"

run_u mips_core_full_features_lin_cov "+tree tb_wrap_core_lin.u_tb.u_cpu\n+tree tb_wrap_core_lin.u_tb.u_core\n+tree tb_wrap_core_lin.u_tb.u_sub\n+tree tb_wrap_core_lin.u_tb.u_dbg" "
    printf 'module tb_wrap_core_lin;\n  tb_mips_core_full_features_cov u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_MMU_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+SOC_CP0_RETIRE_COUNT_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_PERF_COUNTERS_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_mips_core_full_features_cov.sv' wrap.sv -top tb_wrap_core_lin -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_core_full_features_lin_cov -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_full_features_cov' sim.log
"

run_u mips_core_icache_exec "+tree tb_mips_core_icache_exec.u_core" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_core_icache_exec.sv' -top tb_mips_core_icache_exec -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name exec_norm -l sim_norm.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_core_icache_exec' sim_norm.log &&
    timeout 60s ${EDA} ./simv -no_save +INJECT_ICACHE_ERROR ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name exec_err -l sim_err.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_core_icache_exec_error' sim_err.log
"


run_u mips_cpu_badvaddr_owner_context "+tree tb_mips_cpu_badvaddr_owner_context.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_cpu_badvaddr_owner_context.sv' -top tb_mips_cpu_badvaddr_owner_context -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_cpu_badvaddr_owner_context -l sim.log &&
    grep -q 'BADVADDR_OWNER_CONTEXT_PASS' sim.log
"

run_u mips_cpu_cacheerr "+tree tb_mips_cpu_cacheerr.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_cpu_cacheerr.v' -top tb_mips_cpu_cacheerr -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_cpu_cacheerr -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_cpu_cacheerr' sim.log
"

run_u mips_cpu_cacheop "+tree tb_mips_cpu_cacheop.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_cpu_cacheop.sv' -top tb_mips_cpu_cacheop -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_cpu_cacheop -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_cpu_cacheop' sim.log
"

run_u mips_cpu_cachetag "+tree tb_mips_cpu_cachetag.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_cpu_cachetag.sv' -top tb_mips_cpu_cachetag -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_cpu_cachetag -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_cpu_cachetag' sim.log
"

run_u mips_cpu_irq_mem_pending "+tree tb_mips_cpu_irq_mem_pending.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_cpu_irq_mem_pending.sv' -top tb_mips_cpu_irq_mem_pending -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_cpu_irq_mem_pending -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_cpu_irq_mem_pending' sim.log
"

run_u mips_cpu_lui_lw_forward "+tree tb_mips_cpu_lui_lw_forward.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/unit/cpu_test/tb_mips_cpu_lui_lw_forward.sv' -top tb_mips_cpu_lui_lw_forward -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_cpu_lui_lw_forward -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_cpu_lui_lw_forward' sim.log
"

run_u mips_id_stage_llsc_hazard "+tree tb_mips_id_stage_llsc_hazard.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' '${ROOT}/rtl/cpu/mips_regfile.v' '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/rtl/cpu/mips_id_stage.v' '${ROOT}/tb/unit/cpu_test/tb_mips_id_stage_llsc_hazard.sv' -top tb_mips_id_stage_llsc_hazard -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_id_stage_llsc_hazard -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_id_stage_llsc_hazard' sim.log
"

run_u mips_mem_stage "+tree tb_mips_mem_stage_llsc_alignment.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_mem_stage.v' '${ROOT}/tb/unit/cpu_test/tb_mips_mem_stage_llsc_alignment.sv' -top tb_mips_mem_stage_llsc_alignment -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_mem_stage -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mips_mem_stage_llsc_alignment' sim.log
"

run_u mips_mem_stage_cov "+tree tb_mips_mem_stage_cov.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} \
        -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_mem_stage.v' \
        '${ROOT}/tb/unit/cpu_test/tb_mips_mem_stage_cov.sv' -top tb_mips_mem_stage_cov -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_mem_stage_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mips_mem_stage_cov' sim.log
"

run_u mips_mmu "+tree tb_mips_mmu.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/tb/unit/mmu/tb_mips_mmu.sv' -top tb_mips_mmu -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_mmu -l sim.log && grep -q '^TB PASS' sim.log
"

run_u mips_rob_fifo "+tree tb_mips_rob_fifo.dut\n+tree tb_mips_rob_fifo.dut_d1" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_rob_fifo.v' '${ROOT}/tb/unit/cpu_test/tb_mips_rob_fifo.sv' -top tb_mips_rob_fifo -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mips_rob_fifo -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS rob_fifo' sim.log
"

run_u misc_unit_c5_cov "+tree tb_misc_unit_c5_cov.u_alu\n+tree tb_misc_unit_c5_cov.u_rf" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_alu.v' '${ROOT}/rtl/cpu/mips_regfile.v' '${ROOT}/tb/coverage/unit_benches/tb_misc_unit_c5_cov.sv' -top tb_misc_unit_c5_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name misc_unit_c5_cov -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS tb_misc_unit_c5_cov' sim.log
"

run_u mmu_active "+tree tb_mips_mmu_active.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/tb/unit/mmu/tb_mips_mmu_active.sv' -top tb_mips_mmu_active -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mmu_active -l sim.log && grep -q 'TB PASS' sim.log
"

run_u mmu_ctx_status "+tree tb_mmu_context_status.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_asid_allocator.v' '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' '${ROOT}/rtl/cpu/mmu_context_allocator.v' '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' '${ROOT}/rtl/perips/apb_mmu_context_status.v' '${ROOT}/tb/unit/tlb/tb_mmu_context_status.sv' -top tb_mmu_context_status -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mmu_ctx_status -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mmu_context_status' sim.log
"

run_u mmu_ipi_shootdown "+tree tb_mmu_ipi_shootdown.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_ipi_shootdown.v' '${ROOT}/tb/unit/tlb/tb_mmu_ipi_shootdown.sv' -top tb_mmu_ipi_shootdown -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mmu_ipi_shootdown -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS mmu_ipi_shootdown' sim.log
"

run_u mmu_ipi_shootdown_pressure "+tree tb_mmu_ipi_shootdown_pressure.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_ipi_shootdown.v' '${ROOT}/tb/unit/tlb/tb_mmu_ipi_shootdown_pressure.sv' -top tb_mmu_ipi_shootdown_pressure -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mmu_ipi_shootdown_pressure -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mmu_ipi_shootdown_pressure' sim.log
"

run_u mmu_pf_alloc "+tree tb_mmu_page_frame_allocator.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' '${ROOT}/tb/unit/tlb/tb_mmu_page_frame_allocator.sv' -top tb_mmu_page_frame_allocator -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mmu_pf_alloc -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mmu_page_frame_allocator' sim.log
"

run_u mmu_pt_alloc "+tree tb_mmu_page_table_allocator.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' '${ROOT}/tb/unit/tlb/tb_mmu_page_table_allocator.sv' -top tb_mmu_page_table_allocator -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name mmu_pt_alloc -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mmu_page_table_allocator' sim.log
"

run_u page_table_tlb_refill "+tree tb_page_table_tlb_refill.dut\n+tree tb_page_table_tlb_refill.dut_ad" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/rtl/cpu/mips_page_table_tlb_refill.v' '${ROOT}/tb/unit/mmu/tb_page_table_tlb_refill.sv' -top tb_page_table_tlb_refill -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name page_table_tlb_refill -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS page_table_tlb_refill_ad' sim.log
"

run_u perf_counters "+tree tb_perf_counters.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_perf_counters.v' '${ROOT}/tb/unit/cpu_test/tb_perf_counters.sv' -top tb_perf_counters -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name perf_counters -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS perf_counters' sim.log
"

run_u periph_dc_c5_cov "+tree tb_periph_dc_c5_cov.d_dc_fi0\n+tree tb_periph_dc_c5_cov.d_dc_fi1" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${PERIP_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_periph_dc_c5_cov.sv' -top tb_periph_dc_c5_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name periph_dc_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_periph_dc_c5_cov' sim.log
"

run_u periph_subsys_cov "+tree tb_periph_subsys_cov.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${PERIP_SRCS} '${ROOT}/tb/coverage/unit_benches/tb_periph_subsys_cov.sv' -top tb_periph_subsys_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name periph_subsys_cov -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS periph_subsys_cov' sim.log
"

run_u product_cacheerr "+tree tb_product_cacheerr.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=product_cacheerr OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_cacheerr.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_cacheerr -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_cacheerr' sim.log
"


run_u product_manifest_handoff "+tree tb_product_manifest_handoff.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=boot_manifest_handoff OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+TB_QSPI_QUAD=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_manifest_handoff.sv' -l compile.log &&
    ${EDA} ./simv -no_save +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/boot_rom.hex\" +SPI_FLASH_HEX=\"\${WORK_DIR}/fw/flash_image.hex\" +EXPECT_KSEG0_RUNTIME +EXPECT_KSEG0_DATA ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name handoff_valid -l sim_valid.log &&
    grep -q 'REGRESSION_TEST_SUCCESS product_manifest_handoff_valid' sim_valid.log &&
    ${EDA} ./simv -no_save +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/boot_rom.hex\" +SPI_FLASH_HEX=\"\${WORK_DIR}/fw/flash_image_bad_crc.hex\" +EXPECT_BOOT_FAILURE +EXPECT_FAILURE_NAME=bad_crc ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name handoff_bad_crc -l sim_bad_crc.log &&
    grep -q 'REGRESSION_TEST_SUCCESS product_manifest_handoff_bad_crc' sim_bad_crc.log &&
    for neg in bad_magic bad_version bad_header_bytes bad_payload_offset bad_payload_length_zero bad_payload_length_unaligned bad_payload_length_bounds bad_load_address bad_entry_address bad_flags; do
        ${EDA} ./simv -no_save +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/boot_rom.hex\" +SPI_FLASH_HEX=\"\${WORK_DIR}/fw/negative/\${neg}.hex\" +EXPECT_BOOT_FAILURE +EXPECT_FAILURE_NAME=\${neg} ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name handoff_\${neg} -l sim_\${neg}.log
        grep -q \"REGRESSION_TEST_SUCCESS product_manifest_handoff_\${neg}\" sim_\${neg}.log
    done
"

run_u product_manifest_xip_timeout "+tree tb_product_manifest_xip_timeout.u_timeout_test.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=boot_manifest_handoff OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+TB_QSPI_QUAD=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' +incdir+'${ROOT}/tb/unit/bootrom' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_manifest_xip_timeout.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/boot_rom.hex\" +SPI_FLASH_HEX=\"\${WORK_DIR}/fw/flash_image.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name handoff_xip_timeout -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_manifest_handoff_xip_timeout' sim.log
"

run_u product_mmu_asid_context "+tree tb_product_mmu_asid_context.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=mmu_asid_context OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' +incdir+'${ROOT}/tb/uvm_tb/tb_top' +incdir+'${ROOT}/tb/isa_ref' ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_mmu_asid_context.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_mmu_asid_context -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u product_mmu_boot "+tree tb_product_mmu_boot.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=mmu_product_boot OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_mmu_boot.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_mmu_boot -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_mmu_boot' sim.log
"

run_u product_mmu_ebase_modified "+tree tb_product_mmu_ebase_modified.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=mmu_ebase_modified OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_mmu_ebase_modified.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_mmu_ebase_modified -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_mmu_ebase_modified' sim.log
"

run_u product_mmu_machine_check "+tree tb_product_mmu_machine_check.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=mmu_machine_check OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_mmu_machine_check.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_mmu_machine_check -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_mmu_machine_check' sim.log
"

run_u product_mmu_pagemask "+tree tb_product_mmu_pagemask.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=mmu_pagemask OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1  ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' +incdir+'${ROOT}/tb/uvm_tb/tb_top' +incdir+'${ROOT}/tb/isa_ref' ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_mmu_pagemask.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_mmu_pagemask -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u product_mmu_process_pressure "+tree tb_product_mmu_process_pressure.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=mmu_process_pressure OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' +incdir+'${ROOT}/tb/uvm_tb/tb_top' +incdir+'${ROOT}/tb/isa_ref' ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_mmu_process_pressure.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_mmu_process_pressure -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS' sim.log
"

run_u product_tlb_data_vectors "+tree tb_product_tlb_data_vectors.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_tlb_data_vectors.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX='${ROOT}/tb/uvm_tb/data/flash_xip_image.hex' +BOOT_ROM_HEX='${ROOT}/tb/unit/bootrom/data/product_tlb_data_vectors_boot.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_tlb_data_vectors -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_tlb_data_vectors' sim.log
"

run_u product_tlb_vectors "+tree tb_product_tlb_vectors.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_tlb_vectors.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX='${ROOT}/tb/unit/bootrom/data/product_tlb_vectors_sram.hex' +SRAM_HEX='${ROOT}/tb/unit/bootrom/data/product_tlb_vectors_sram.hex' +BOOT_ROM_HEX='${ROOT}/tb/unit/bootrom/data/product_tlb_vectors_boot.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_tlb_vectors -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_tlb_vectors' sim.log
"

run_u product_vectored_interrupt "+tree tb_product_vectored_interrupt.u_soc.u_impl\n${SOC_HIER_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw' FW_NAME=vectored_interrupt OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_vectored_interrupt.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save +FW_HEX=\"\${WORK_DIR}/fw/firmware.hex\" +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/firmware.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name product_vectored_interrupt -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS product_vectored_interrupt' sim.log
"

run_u ptw_16K "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_16K ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_16K -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_16M "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_16M ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_16M -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_1M "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_1M ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_1M -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_256K "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_256K ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_256K -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_256m "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_256M ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_256m -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_4M "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_4M ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_4M -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_4k "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_4k -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_64K "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_64K ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_64K -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u ptw_64M "+tree tb_page_table_walker.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+WALKER_64M ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/unit/mmu/tb_page_table_walker.sv' -top tb_page_table_walker -l compile.log &&
    timeout 30s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name ptw_64M -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS page_table_walker' sim.log
"

run_u qspi_arbiter "+tree tb_qspi_shared_pin_arbiter.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_shared_pin_arbiter.v' '${ROOT}/tb/unit/flash/tb_qspi_shared_pin_arbiter.sv' -top tb_qspi_shared_pin_arbiter -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_arbiter -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_shared_pin_arbiter' sim.log
"

run_u qspi_axi_xip "+tree tb_wrap_qspi_axi_xip.u_tb.dut" "
    printf 'module tb_wrap_qspi_axi_xip;\n  tb_qspi_axi_xip u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_axi_xip.v' '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/spi_flash_behavioral.v' '${ROOT}/tb/unit/flash/tb_qspi_axi_xip.sv' wrap.sv -top tb_wrap_qspi_axi_xip -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_axi_xip -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_axi_xip' sim.log
"

run_u qspi_axi_xip_quad "+tree tb_qspi_axi_xip.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+QSPI_AXI_XIP_QUAD ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_axi_xip.v' '${ROOT}/rtl/perips/qspi_retry_policy.v' \
        '${ROOT}/rtl/perips/qspi_flash_quad_behavioral.v' '${ROOT}/tb/unit/flash/tb_qspi_axi_xip.sv' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_axi_xip_quad -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS qspi_axi_xip' sim.log
"

run_u qspi_cmd "+tree tb_qspi_cmd_behavioral.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/tb/unit/flash/tb_qspi_cmd_behavioral.sv' -top tb_qspi_cmd_behavioral -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_cmd -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_cmd_behavioral' sim.log
"

run_u qspi_err "+tree tb_qspi_error_taxonomy.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_qspi_status.v' '${ROOT}/tb/unit/flash/tb_qspi_error_taxonomy.sv' -top tb_qspi_error_taxonomy -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_err -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_error_taxonomy' sim.log
"

run_u qspi_flash_behavioral "+tree tb_qspi_flash_behavioral.dut\n+tree tb_qspi_flash_behavioral.dut_arb\n-module spi_flash_behavioral" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_qspi_status.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' \
        '${ROOT}/rtl/perips/qspi_apb_integration.v' '${ROOT}/rtl/perips/spi_flash_behavioral.v' \
        '${ROOT}/tb/unit/flash/tb_qspi_flash_behavioral.sv' -top tb_qspi_flash_behavioral -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_flash_behavioral -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS qspi_flash_behavioral' sim.log
"

run_u qspi_pad_mux "+tree tb_qspi_soc_pad_mux.dut\n+tree tb_qspi_soc_pad_mux.dut_noquad" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_soc_pad_mux.v' '${ROOT}/tb/unit/flash/tb_qspi_soc_pad_mux.sv' -top tb_qspi_soc_pad_mux -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_pad_mux -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_soc_pad_mux' sim.log
"

run_u qspi_pad_wrapper "+tree tb_qspi_pad_wrapper.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_pad_wrapper.v' \
        '${ROOT}/tb/unit/flash/tb_qspi_pad_wrapper.sv' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_pad_wrapper -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS qspi_pad_wrapper' sim.log
"

run_u qspi_retry_policy "+tree tb_qspi_retry_policy.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/tb/unit/flash/tb_qspi_retry_policy.sv' -top tb_qspi_retry_policy -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_retry_policy -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS qspi_retry_policy' sim.log
"

run_u qspi_shared_pin_arbiter "+tree tb_qspi_shared_pin_arbiter.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_shared_pin_arbiter.v' '${ROOT}/tb/unit/flash/tb_qspi_shared_pin_arbiter.sv' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_shared_pin_arbiter -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS qspi_shared_pin_arbiter' sim.log
"

run_u qspi_status_int "+tree tb_qspi_status_integration.dut\n+tree tb_qspi_status_integration.u_guard\n+tree tb_qspi_status_integration.u_qspi_pad_mux\n+tree tb_qspi_status_integration.u_qspi_arbiter" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_read_timeout_guard.v' ${PERIP_SRCS} '${ROOT}/rtl/perips/qspi_soc_pad_mux.v' \
        '${ROOT}/tb/unit/flash/tb_qspi_status_integration.sv' -top tb_qspi_status_integration -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_status_int -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_status_integration' sim.log
"

run_u qspi_xip "+tree tb_qspi_axi_xip.dut\n-module spi_flash_behavioral\n-module qspi_flash_quad_behavioral" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_axi_xip.v' '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/spi_flash_behavioral.v' \
        '${ROOT}/tb/unit/flash/tb_qspi_axi_xip.sv' -top tb_qspi_axi_xip -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name qspi_xip -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS qspi_axi_xip' sim.log
"

run_u read_timeout "+tree tb_axi_read_timeout_guard.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_read_timeout_guard.v' '${ROOT}/tb/unit/flash/tb_axi_read_timeout_guard.sv' -top tb_axi_read_timeout_guard -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name read_timeout -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS axi_read_timeout_guard' sim.log
"

run_u rob "+tree tb_mips_rob.golden\n+tree tb_mips_rob.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_rob.v' '${ROOT}/tb/unit/rob/tb_mips_rob.v' -top tb_mips_rob -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name rob -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS rob' sim.log
"

run_u rob_ptw_c5_cov "+tree tb_rob_ptw_c5_cov.u_rf1\n+tree tb_rob_ptw_c5_cov.u_ptw" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_rob_fifo.v' '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/tb/coverage/unit_benches/tb_rob_ptw_c5_cov.sv' -top tb_rob_ptw_c5_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name rob_ptw_c5_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_rob_ptw_c5_cov' sim.log
"

run_u scheduler_timer_ipi "+tree tb_scheduler_timer_ipi.timer\n+tree tb_scheduler_timer_ipi.sched" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_timer.v' '${ROOT}/rtl/cpu/cpu_scheduler.v' '${ROOT}/tb/unit/cpu_test/tb_scheduler_timer_ipi.sv' -top tb_scheduler_timer_ipi -l compile.log &&
    timeout 15s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name scheduler_timer_ipi -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS scheduler_timer_ipi' sim.log
"

run_soc_group "soc_blk_int_suite" "+define+SOC_PERF_COUNTERS=1 +define+SOC_PERF_COUNTERS_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "isa_r2_sweep|${ROOT}/build/firmware/isa_r2_sweep/firmware.hex|" \
  "branch_likely|${ROOT}/build/firmware/branch_likely/firmware.hex|" \
  "llsc|${ROOT}/build/firmware/llsc/firmware.hex|" \
  "mdu_cpu|${ROOT}/build/firmware/mdu_cpu/firmware.hex|" \
  "perf_cpu|${ROOT}/build/firmware/perf_cpu/firmware.hex|" \
  "cp0_sweep|${ROOT}/build/firmware/cp0_sweep/firmware.hex|" \
  "l2_cpu|${ROOT}/build/firmware/l2_cpu/firmware.hex|" \
  "uart_cpu|${ROOT}/build/firmware/uart_cpu/firmware.hex|" \
  "vic_cpu|${ROOT}/build/firmware/vic_cpu/firmware.hex|" \
  "cpu_load_return|${ROOT}/build/firmware/cpu_load_return/firmware.hex|" \
  "qemu_system_wait|${ROOT}/build/firmware/qemu_system_wait/firmware.hex|" \
  "qemu_system_bd_exception|${ROOT}/build/firmware/qemu_system_bd_exception/firmware.hex|" \
  "qemu_system_di_ei|${ROOT}/build/firmware/qemu_system_di_ei/firmware.hex|" \
  "qemu_system_unaligned|${ROOT}/build/firmware/qemu_system_unaligned/firmware.hex|"

run_soc_wrapped "soc_ddr4_status_fatal" "+define+SOC_ENABLE_DDR4_STATUS +define+SOC_DDR4_STATUS_FATAL" "${ROOT}/build/firmware/ddr4_status/firmware.hex" "" "ddr4_status:[_ ]FATAL_REGRE"

run_soc_wrapped "soc_ddr4_status_ready" "+define+SOC_ENABLE_DDR4_STATUS" "${ROOT}/build/firmware/ddr4_status/firmware.hex" "" "ddr4_status:[_ ]READY_"

run_soc_group "soc_delay_slot" "+define+TB_SKIP_UART_PIN_CHECK +define+TB_SKIP_JTAG_RESET_STRESS +define+SOC_DELAY_SLOT_ROLLBACK_ENABLE=1" \
  "mode1|${ROOT}/build/firmware/cpu_irq_delay_slot/firmware.hex|+IRQ_DELAY_BUBBLE_MODE=1" \
  "mode2|${ROOT}/build/firmware/cpu_irq_delay_slot/firmware.hex|+IRQ_DELAY_BUBBLE_MODE=2"

run_soc_wrapped "soc_direct_jal" "+define+TB_SKIP_UART_PIN_CHECK" "${ROOT}/build/firmware/direct_jal/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_group "soc_dma_axi_error" "+define+SOC_AXI_RESP_ERROR_INJECT_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "dma_axi_err|${ROOT}/build/firmware/dma_axi_error/firmware.hex|"

run_soc_wrapped "soc_dma_cpu" "" "${ROOT}/build/firmware/dma_cpu/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_dma_reset_inflight" "+define+TB_DMA_RESET_STRESS +define+TB_SKIP_JTAG_RESET_STRESS" "${ROOT}/build/firmware/dma_reset_inflight/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_dual_core" "+define+SOC_ENABLE_DUAL_CORE" "${ROOT}/build/firmware/dual_core_ipi/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_group "soc_dual_core_b000" "+define+SOC_ENABLE_DUAL_CORE +define+TB_DUAL_CORE_MMU_SHOOTDOWN +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "b000|${FW_STAGE_DIR}/dual_core_b000/firmware.hex|"

run_soc_group "soc_dual_core_coh_stress" "+define+SOC_ENABLE_DUAL_CORE +define+SOC_COHERENCY_FW_STRESS +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "coh_diag|${ROOT}/build/firmware/coh_diag/firmware.hex|"

run_soc_group "soc_dual_core_llsc" "+define+SOC_ENABLE_DUAL_CORE +define+SOC_COHERENCY_LL_SC +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "llsc_coh|${ROOT}/build/firmware/llsc_coherency/firmware.hex|"

run_soc_wrapped "soc_dual_core_mmu_shootdown" "+define+SOC_ENABLE_DUAL_CORE +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_MICRO_TLB_ENABLE=1 +define+TB_DUAL_CORE_MMU_SHOOTDOWN +define+TB_LINUX_BOOT_TRACE +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" "${ROOT}/build/firmware/mmu_dual_core_shootdown/firmware.hex" "+BOOT_ROM_HEX=${ROOT}/build/firmware/mmu_dual_core_shootdown/firmware.hex +LINUX_PC_TRACE=1 +LINUX_PC_TRACE_LIMIT=160 +LINUX_PC_TRACE_START=bfc00000 +LINUX_PC_TRACE_END=bfc00500" "REGRESSION_TEST_SUCCESS"

run_u soc_dual_core_wdt_c5 "+tree tb_wrap_dc_wdt_c5.u_tb.u_soc.u_impl\n${SOC_EXCL}" "
    printf 'module tb_wrap_dc_wdt_c5;\n  tb_mips_soc u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_ENABLE_DUAL_CORE +define+TB_DUAL_CORE_MMU_SHOOTDOWN +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK \
        ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' +incdir+'${ROOT}/tb/soc_test' \
        ${TB_SOC_STR} '${ROOT}/tb/soc_test/tb_mips_soc.v' wrap.sv -top tb_wrap_dc_wdt_c5 -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save +FW_HEX='${FW_STAGE_DIR}/fw_dual_core_wdt_c5/firmware.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name soc_dual_core_wdt_c5 -l sim.log &&
    grep -aq 'REGRESSION_TEST_SUCCESS' sim.log
"

run_soc_wrapped "soc_hw_walker_ad" "+define+SOC_MMU_ENABLE=1 +define+SOC_MMU_BOOTSTRAP_ENABLE=1 +define+TB_SKIP_UART_PIN_CHECK +define+TB_MMU_REFILL +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HW_WALKER=1 +define+TB_MMU_HW_WALKER +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+TB_MMU_HW_WALKER_AD" "${FW_STAGE_DIR}/mmu_refill_hw/firmware.hex" "" "MMU_AD_AXI_WRITEBACK_PASS|SUCCESS: MMU REFILL GATE PASSED"

run_soc_wrapped "soc_hw_walker_ad_err" "+define+SOC_MMU_ENABLE=1 +define+SOC_MMU_BOOTSTRAP_ENABLE=1 +define+TB_SKIP_UART_PIN_CHECK +define+TB_MMU_REFILL +define+SOC_HARDWARE_WALKER_ENABLE=1 +define+SOC_HW_WALKER=1 +define+TB_MMU_HW_WALKER +define+SOC_HARDWARE_WALKER_AD_WRITE_ERROR_ENABLE=1 +define+TB_MMU_HW_WALKER_AD_WRITE_ERROR +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+TB_MMU_HW_WALKER_AD" "${FW_STAGE_DIR}/mmu_refill_hw/firmware.hex" "" "MMU_AD_AXI_WRITE_ERROR_PASS|SUCCESS: MMU A/D WRITE ERROR GATE PASSED"

run_soc_group "soc_l1_maint" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_L1_MAINTENANCE +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "l1_maint|${ROOT}/build/firmware/l1_maintenance/firmware.hex|"

run_soc_wrapped "soc_l1_nb_ddr" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" "${ROOT}/build/firmware/l1_ddr_nonblocking/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_l1_nb_err_reset" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_L1_AXI_ERROR +define+TB_L1_AXI_ERROR_RESET_STRESS +define+SOC_AXI_RESP_ERROR_INJECT_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS" "${ROOT}/build/firmware/l1_axi_error/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_l1_nb_stress_s11" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_L1_NONBLOCKING_RESET_STRESS" "${SMOKE_HEX}" "+ntb_random_seed=11" "Testing AXI mid-flight reset via JTAG"

run_soc_wrapped "soc_l1_nb_two_err" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_L1_AXI_ERROR +define+TB_L1_AXI_ERROR_TWO +define+SOC_AXI_RESP_ERROR_INJECT_ENABLE=1 +define+SOC_AXI_RESP_ERROR_INJECT_TWO_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS" "${ROOT}/build/firmware/l1_axi_error_two/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_l1_nb_two_err_reset" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_L1_AXI_ERROR +define+TB_L1_AXI_ERROR_TWO +define+TB_L1_AXI_ERROR_TWO_RESET_STRESS +define+SOC_AXI_RESP_ERROR_INJECT_ENABLE=1 +define+SOC_AXI_RESP_ERROR_INJECT_TWO_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS" "${ROOT}/build/firmware/l1_axi_error_two/firmware.hex" "" "L1_AXI_TWO_PRECISE_REPLAY_PASS"

run_soc_group "soc_l2_e2e" "+define+SOC_L2_E2E +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "l2_e2e|${ROOT}/build/firmware/l2_e2e/firmware.hex|"

run_u soc_memory_quad_xip "+tree tb_soc_memory_quad_xip.dut\n-module axi_sram\n-module axi_ddr_model\n-module axi_flash_image_model" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_read_timeout_guard.v' '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' \
        '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' '${ROOT}/rtl/perips/axi_sram.v' '${ROOT}/rtl/perips/axi_ddr_model.v' '${ROOT}/rtl/perips/axi_flash_image_model.v' '${ROOT}/rtl/perips/axi_spi_flash.v' \
        '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_axi_xip.v' \
        '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/qspi_flash_quad_behavioral.v' \
        '${ROOT}/rtl/cache/l2_cache.v' '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/l2_cache_wt.v' '${ROOT}/rtl/soc_memory_subsystem.v' \
        '${ROOT}/tb/unit/flash/tb_soc_memory_quad_xip.sv' -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name soc_memory_quad_xip -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS soc_memory_quad_xip' sim.log
"

run_soc_group "soc_nb_int_suite" "+define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_PERF_COUNTERS=1 +define+SOC_PERF_COUNTERS_ENABLE=1 +define+TB_L1_NONBLOCKING +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "isa_r2_sweep|${ROOT}/build/firmware/isa_r2_sweep/firmware.hex|" \
  "branch_likely|${ROOT}/build/firmware/branch_likely/firmware.hex|" \
  "llsc|${ROOT}/build/firmware/llsc/firmware.hex|" \
  "mdu_cpu|${ROOT}/build/firmware/mdu_cpu/firmware.hex|" \
  "perf_cpu|${ROOT}/build/firmware/perf_cpu/firmware.hex|" \
  "cp0_sweep|${ROOT}/build/firmware/cp0_sweep/firmware.hex|" \
  "qemu_system_wait|${ROOT}/build/firmware/qemu_system_wait/firmware.hex|"

run_soc_wrapped "soc_uart_cts" "+define+SOC_UART_CTS_FLOW_CONTROL" "${ROOT}/build/firmware/uart_cts/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_uart_ext_rx" "+define+SOC_UART_EXTERNAL_RX_WAVEFORM" "${ROOT}/build/firmware/uart_external_rx/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_vic_full_sources" "+define+TB_SKIP_UART_PIN_CHECK" "${ROOT}/build/firmware/vic_full_sources/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_soc_wrapped "soc_wdt_boot_failure" "" "${ROOT}/build/firmware/wdt_boot_failure/firmware.hex" "" "REGRESSION_TEST_SUCCESS"

run_u tlb_asid_alloc "+tree tb_tlb_asid_allocator.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_asid_allocator.v' '${ROOT}/tb/unit/tlb/tb_tlb_asid_allocator.sv' -top tb_tlb_asid_allocator -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name tlb_asid_alloc -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS tlb_asid_allocator' sim.log
"

run_u tlb_asid_policy "+tree tb_tlb_asid_policy.dut_tlb\n+tree tb_tlb_asid_policy.dut_mmu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/tb/unit/tlb/tb_tlb_asid_policy.sv' -top tb_tlb_asid_policy -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name tlb_asid_policy -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS tlb_asid_policy' sim.log
"

run_u tlb_invalidate "+tree tb_tlb_invalidate.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_MICRO_TLB_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/tb/unit/tlb/tb_tlb_invalidate.sv' -top tb_tlb_invalidate -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name tlb_invalidate -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS tlb_invalidate' sim.log
"

run_u tlb_os_context "+tree tb_tlb_os_context.dut_tlb\n+tree tb_tlb_os_context.dut_mmu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/tb/unit/tlb/tb_tlb_os_context.sv' -top tb_tlb_os_context -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name tlb_os_context -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS tlb_os_context' sim.log
"

run_u tlb_shootdown_mailbox "+tree tb_tlb_shootdown_mailbox.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' '${ROOT}/tb/unit/tlb/tb_tlb_shootdown_mailbox.sv' -top tb_tlb_shootdown_mailbox -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name tlb_shootdown_mailbox -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tlb_shootdown_mailbox' sim.log
"

run_u uart_16550 "+tree tb_uart_16550.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_uart_16550.v' '${ROOT}/tb/unit/uart/tb_uart_16550.v' -top tb_uart_16550 -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name uart_16550 -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS uart_16550' sim.log
"

run_u uart_16550_cov "+tree tb_uart_16550_cov.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_uart_16550.v' '${ROOT}/tb/unit/uart/tb_uart_16550_cov.sv' -top tb_uart_16550_cov -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name uart_16550_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS uart_16550_cov' sim.log
"

run_u uart_ext_rx "+tree tb_uart_external_rx.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_uart_16550.v' '${ROOT}/tb/unit/uart/tb_uart_external_rx.sv' -top tb_uart_external_rx -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name uart_ext_rx -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS uart_external_rx' sim.log
"

run_u uart_pad "+tree tb_uart_pad_wrapper.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/uart_pad_wrapper.v' '${ROOT}/tb/unit/uart/tb_uart_pad_wrapper.sv' -top tb_uart_pad_wrapper -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name uart_pad -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS uart_pad_wrapper' sim.log
"

run_u vic "+tree tb_vic.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_vic.v' '${ROOT}/tb/unit/vic/tb_vic.v' -top tb_vic -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name vic -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS vic' sim.log
"

run_u wdt "+tree tb_wdt.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/perips/apb_wdt.v' '${ROOT}/tb/unit/wdt/tb_wdt.v' -top tb_wdt -l compile.log &&
    timeout 60s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wdt -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS wdt' sim.log
"

run_u wdt_boot "+tree tb_product_wdt_boot_failure.u_soc.u_impl\n${SOC_EXCL}" "
    make -C '${ROOT}/tb/soc_test/fw/tests/wdt_boot_failure_bootrom' OUT_DIR=\"\${WORK_DIR}/fw\" FW_BASE=firmware all &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 \
        ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} '${ROOT}/tb/unit/bootrom/tb_product_wdt_boot_failure.sv' -top tb_product_wdt_boot_failure -l compile.log &&
    timeout 90s ${EDA} ./simv -no_save +BOOT_ROM_HEX=\"\${WORK_DIR}/fw/boot_rom.hex\" ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wdt_boot -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS product_wdt_boot_failure' sim.log
"

run_u wdt_peripheral "+tree tb_wdt_peripheral.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/axi' +incdir+'${ROOT}/rtl/perips' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" ${PERIP_SRCS} '${ROOT}/tb/unit/wdt/tb_wdt_peripheral.sv' -top tb_wdt_peripheral -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wdt_peripheral -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS wdt_peripheral' sim.log
"

run_u wrap_core_bpu "+tree tb_wrap_core_bpu.u_tb.u_cpu\n+tree tb_wrap_core_bpu.u_tb.u_core" "
    printf 'module tb_wrap_core_bpu;\n  tb_mips_core_full_features_cov u_tb();\nendmodule\n' > wrap.sv &&
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +define+SOC_BPU_ENABLE=1 +define+SOC_MMU_ENABLE=1 +define+SOC_PERF_COUNTERS_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        ${CORE_SRCS} '${ROOT}/tb/unit/cpu_test/tb_mips_core_full_features_cov.sv' wrap.sv -top tb_wrap_core_bpu -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wrap_core_bpu -l sim.log && grep -q 'REGRESSION_TEST_SUCCESS mips_core_full_features_cov' sim.log
"

run_u xbar_core "+tree tb_xbar_core.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/tb/unit/fabric/axi_mem_slave.v' '${ROOT}/tb/unit/fabric/tb_xbar_core.v' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_core -l sim.log &&
    grep -qE 'REGRESSION_TEST_SUCCESS (xbar|core)' sim.log
"

run_u xbar_d4_cov "+tree tb_xbar_d4_cov.u_xbar0\n+tree tb_xbar_d4_cov.u_xbar1" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/tb/coverage/unit_benches/tb_xbar_d4_cov.sv' -top tb_xbar_d4_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_d4_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_xbar_d4_cov' sim.log
"

run_u xbar_ddr "+tree tb_xbar_ddr.dut\n+tree tb_xbar_ddr.u_ddr" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/tb/unit/fabric/axi_mem_slave.v' '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' '${ROOT}/rtl/perips/axi_ddr4_controller.v' '${ROOT}/tb/unit/fabric/tb_xbar_ddr.v' -top tb_xbar_ddr -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_ddr -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS xbar_ddr' sim.log
"

run_u xbar_multi_ot "+tree tb_xbar_multi_ot.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/tb/unit/fabric/axi_mo_slave.v' '${ROOT}/tb/unit/fabric/tb_xbar_multi_ot.v' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_multi_ot -l sim.log &&
    grep -qE 'REGRESSION_TEST_SUCCESS (xbar|multi_ot)' sim.log
"

run_u xbar_ooo "+tree tb_xbar_ooo.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_crossbar.v'  '${ROOT}/tb/unit/fabric/tb_xbar_ooo.v' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_ooo -l sim.log &&
    grep -qE 'REGRESSION_TEST_SUCCESS (xbar|ooo)' sim.log
"

run_u xbar_qos "+tree tb_xbar_qos.dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +incdir+'${ROOT}/rtl/include' ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/tb/unit/fabric/axi_mem_slave.v' '${ROOT}/tb/unit/fabric/tb_xbar_qos.v' -l compile.log &&
    ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_qos -l sim.log &&
    grep -qE 'REGRESSION_TEST_SUCCESS (xbar|qos)' sim.log
"

run_u xbar_sched_brom_cov "${XSB_HIER}" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${XSB_SRCS} \
        '${ROOT}/tb/unit/fabric/tb_xbar_sched_brom_cov.sv' -top tb_xbar_sched_brom_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_sched_brom_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS xbar_sched_brom_cov' sim.log
"

run_u xbar_sched_brom_lin_cov "${XSB_HIER}" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_LINUX_BOOT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' ${XSB_SRCS} \
        '${ROOT}/tb/unit/fabric/tb_xbar_sched_brom_cov.sv' -top tb_xbar_sched_brom_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save +BOOT_ROM_HEX='${ROOT}/build/firmware/soc_smoke/firmware.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name xbar_sched_brom_lin_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS xbar_sched_brom_cov' sim.log
"

run_u scu_dcache_cov "+tree tb_scu_dcache_cov.u_br\n+tree tb_scu_dcache_cov.u_scu\n+tree tb_scu_dcache_cov.u_dc" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/dcache.v' \
        '${ROOT}/rtl/cpu/scu_axi_bridge.v' '${ROOT}/rtl/cpu/scu_mesi.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_scu_dcache_cov.sv' -top tb_scu_dcache_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name scu_dcache_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_scu_dcache_cov' sim.log
"

run_u periph_gap_cov "+tree tb_periph_gap_cov.u_tg\n+tree tb_periph_gap_cov.u_dma" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' '${ROOT}/rtl/perips/apb_axi_dma.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_periph_gap_cov.sv' -top tb_periph_gap_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name periph_gap_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_periph_gap_cov' sim.log
"

run_u wave_f_mem_ejtag_cov "+tree tb_wave_f_mem_ejtag_cov.u_sram_banked\n+tree tb_wave_f_mem_ejtag_cov.u_sram_single\n+tree tb_wave_f_mem_ejtag_cov.u_sram_sp\n+tree tb_wave_f_mem_ejtag_cov.u_rom\n+tree tb_wave_f_mem_ejtag_cov.u_ejtag" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' '${ROOT}/rtl/cache/sram_sp_wrapper.v' \
        '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/cpu/mips_ejtag_unit.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_f_mem_ejtag_cov.sv' -top tb_wave_f_mem_ejtag_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_f_mem_ejtag_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_f_mem_ejtag_cov' sim.log
"

run_u wave_g_toggle_cov "+tree tb_wave_g_toggle_cov.u_mctx\n+tree tb_wave_g_toggle_cov.u_mpt\n+tree tb_wave_g_toggle_cov.u_mpf\n+tree tb_wave_g_toggle_cov.u_ddr4_st\n+tree tb_wave_g_toggle_cov.u_ipi_st\n+tree tb_wave_g_toggle_cov.u_mctx_st\n+tree tb_wave_g_toggle_cov.u_tmr\n+tree tb_wave_g_toggle_cov.u_wdt\n+tree tb_wave_g_toggle_cov.u_boot_st\n+tree tb_wave_g_toggle_cov.u_qspi_st\n+tree tb_wave_g_toggle_cov.u_perf_apb\n+tree tb_wave_g_toggle_cov.u_qpad" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cpu/mmu_asid_allocator.v' '${ROOT}/rtl/cpu/mmu_context_allocator.v' \
        '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' \
        '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' '${ROOT}/rtl/cpu/mmu_ipi_shootdown.v' \
        '${ROOT}/rtl/perips/apb_ddr4_status.v' '${ROOT}/rtl/perips/apb_mmu_ipi_status.v' \
        '${ROOT}/rtl/perips/apb_mmu_context_status.v' '${ROOT}/rtl/perips/apb_timer.v' \
        '${ROOT}/rtl/perips/apb_wdt.v' '${ROOT}/rtl/perips/apb_boot_status.v' \
        '${ROOT}/rtl/perips/apb_qspi_status.v' '${ROOT}/rtl/perips/apb_perf_counters.v' \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_pad_wrapper.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_g_toggle_cov.sv' -top tb_wave_g_toggle_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_g_toggle_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_g_toggle_cov' sim.log
"

run_u wave_h_fsm_line_cov "+tree tb_wave_h_fsm_line_cov.u_qcmd\n+tree tb_wave_h_fsm_line_cov.u_xip\n+tree tb_wave_h_fsm_line_cov.u_l2" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_retry_policy.v' \
        '${ROOT}/rtl/perips/qspi_axi_xip.v' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/l2_cache_wt.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_h_fsm_line_cov.sv' -top tb_wave_h_fsm_line_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_h_fsm_line_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_h_fsm_line_cov' sim.log
"

run_u apb_crypto_engine_cov "+tree tb_apb_crypto_engine.u_dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/perips/apb_crypto_engine.v' \
        '${ROOT}/tb/unit/crypto/tb_apb_crypto_engine.sv' -top tb_apb_crypto_engine -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name apb_crypto_engine_cov -l sim.log &&
    grep -q 'ALL 7 NIST KAT TESTS PASSED' sim.log
"

run_u apb_pmu_cov "+tree tb_apb_pmu.u_dut" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/perips/apb_pmu.v' \
        '${ROOT}/tb/unit/pmu/tb_apb_pmu.sv' -top tb_apb_pmu -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name apb_pmu_cov -l sim.log &&
    grep -q 'ALL 4 TESTS PASSED' sim.log
"

run_u apb_efuse_fw_cov "+tree tb_efuse_and_firewall.u_efuse\n+tree tb_efuse_and_firewall.u_fw" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' '${ROOT}/rtl/perips/axi_sram.v' \
        '${ROOT}/rtl/perips/apb_efuse_ctrl.v' '${ROOT}/rtl/axi/axi_security_firewall.v' \
        '${ROOT}/tb/unit/security/tb_efuse_and_firewall.sv' -top tb_efuse_and_firewall -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name apb_efuse_fw_cov -l sim.log &&
    grep -q 'ALL 4 TESTS PASSED' sim.log
"

run_u wave_i_new_perips_cov "+tree tb_wave_i_new_perips_cov.u_icg\n+tree tb_wave_i_new_perips_cov.u_pmu\n+tree tb_wave_i_new_perips_cov.u_efuse\n+tree tb_wave_i_new_perips_cov.u_crypto\n+tree tb_wave_i_new_perips_cov.u_fw\n+tree tb_wave_i_new_perips_cov.u_jtag_auth" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/clock/clkgate_icg.v' '${ROOT}/rtl/clock/sync_2ff.v' \
        '${ROOT}/rtl/perips/apb_pmu.v' '${ROOT}/rtl/perips/apb_efuse_ctrl.v' \
        '${ROOT}/rtl/perips/apb_crypto_engine.v' '${ROOT}/rtl/axi/axi_security_firewall.v' \
        '${ROOT}/rtl/perips/jtag_debug_top.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_i_new_perips_cov.sv' -top tb_wave_i_new_perips_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_i_new_perips_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_i_new_perips_cov' sim.log
"

run_u wave_j_branch_cond_cov "+tree tb_wave_j_branch_cond_cov.u_macro\n+tree tb_wave_j_branch_cond_cov.u_mmu\n+tree tb_wave_j_branch_cond_cov.u_mdu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_MMU_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' '${ROOT}/rtl/cpu/mips_mmu.v' '${ROOT}/rtl/cpu/mips_mdu.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_j_branch_cond_cov.sv' -top tb_wave_j_branch_cond_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_j_branch_cond_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_j_branch_cond_cov' sim.log
"

run_u wave_j_xbar_linux_cov "+tree tb_wave_j_xbar_linux_cov.u_xbar" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_LINUX_BOOT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/axi/axi_crossbar.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_j_xbar_linux_cov.sv' -top tb_wave_j_xbar_linux_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_j_xbar_linux_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_j_xbar_linux_cov' sim.log
"

run_soc_group "soc_dual_core_toggle_cov" "+define+SOC_ENABLE_DUAL_CORE +define+TB_DUAL_CORE_MMU_SHOOTDOWN +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "tgl|${FW_STAGE_DIR}/dual_core_toggle_cov/firmware.hex|"

run_u wave_k_toggle_cov "+tree tb_wave_k_toggle_cov.u_fab" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' '${ROOT}/rtl/axi/axi_read_timeout_guard.v' \
        '${ROOT}/rtl/axi/axi_crossbar.v' '${ROOT}/rtl/soc_fabric.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_k_toggle_cov.sv' -top tb_wave_k_toggle_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_k_toggle_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_k_toggle_cov' sim.log
"

run_u wave_l_toggle_cov "+tree tb_wave_l_toggle_cov.u_cp0\n+tree tb_wave_l_toggle_cov.u_l1nb\n+tree tb_wave_l_toggle_cov.u_l2p\n+tree tb_wave_l_toggle_cov.u_rtg\n+tree tb_wave_l_toggle_cov.u_spif\n+tree tb_wave_l_toggle_cov.u_qint" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/perips' \
        +define+SOC_MMU_ENABLE=1 +define+SOC_L1_NONBLOCKING_ENABLE=1 \
        '${ROOT}/rtl/cpu/mips_micro_tlb.v' '${ROOT}/rtl/cpu/mips_tlb.v' '${ROOT}/rtl/cpu/mips_cp0.v' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/rtl/cache/l2_cache_wt.v' '${ROOT}/rtl/cache/l2_cache.v' '${ROOT}/rtl/axi/axi_read_timeout_guard.v' \
        '${ROOT}/rtl/perips/axi_spi_flash.v' '${ROOT}/rtl/perips/apb_qspi_status.v' \
        '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_shared_pin_arbiter.v' \
        '${ROOT}/rtl/perips/qspi_apb_integration.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_l_toggle_cov.sv' -top tb_wave_l_toggle_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_l_toggle_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_l_toggle_cov' sim.log
"

run_u wave_m_toggle_cov "+tree tb_wave_m_toggle_cov.u_mem\n+tree tb_wave_m_toggle_cov.u_xip\n+tree tb_wave_m_toggle_cov.u_qpad\n+tree tb_wave_m_toggle_cov.u_mctx\n-module axi_sram\n-module axi_ddr_model\n-module axi_flash_image_model" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/l2_cache_wt.v' '${ROOT}/rtl/cache/l2_cache.v' \
        '${ROOT}/rtl/perips/axi_sram.v' '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' \
        '${ROOT}/rtl/perips/axi_ddr4_controller.v' '${ROOT}/rtl/perips/axi_ddr_model.v' \
        '${ROOT}/rtl/perips/axi_flash_image_model.v' '${ROOT}/rtl/perips/axi_spi_flash.v' \
        '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' \
        '${ROOT}/rtl/perips/qspi_axi_xip.v' '${ROOT}/rtl/perips/qspi_pad_wrapper.v' \
        '${ROOT}/rtl/axi/axi_read_timeout_guard.v' '${ROOT}/rtl/soc_memory_subsystem.v' \
        '${ROOT}/rtl/cpu/mmu_asid_allocator.v' '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' \
        '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' '${ROOT}/rtl/cpu/mmu_context_allocator.v' \
        '${ROOT}/rtl/cpu/mmu_tlb_shootdown_mailbox.v' '${ROOT}/rtl/perips/apb_mmu_context_status.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_m_toggle_cov.sv' -top tb_wave_m_toggle_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_m_toggle_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_m_toggle_cov' sim.log
"

run_u wave_o_cond_cov "+tree tb_wave_o_cond_cov.u_dbg\n+tree tb_wave_o_cond_cov.u_pmu_c\n+tree tb_wave_o_cond_cov.u_mctx_c\n+tree tb_wave_o_cond_cov.u_mpt_c\n+tree tb_wave_o_cond_cov.u_mpf_c" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/clock/reset_sync.v' '${ROOT}/rtl/clock/sync_2ff.v' \
        '${ROOT}/rtl/perips/jtag_debug_top.v' '${ROOT}/rtl/soc_debug_subsystem.v' \
        '${ROOT}/rtl/perips/apb_pmu.v' \
        '${ROOT}/rtl/cpu/mmu_context_allocator.v' '${ROOT}/rtl/cpu/mmu_page_table_allocator.v' \
        '${ROOT}/rtl/cpu/mmu_page_frame_allocator.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_o_cond_cov.sv' -top tb_wave_o_cond_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_o_cond_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_o_cond_cov' sim.log
"

run_u wave_p_cond_cov "+tree tb_wave_p_cond_cov.u_ejtag\n+tree tb_wave_p_cond_cov.u_l1_wb\n+tree tb_wave_p_cond_cov.u_l1_wt\n+tree tb_wave_p_cond_cov.u_tg\n+tree tb_wave_p_cond_cov.u_rob1\n+tree tb_wave_p_cond_cov.u_rob4\n+tree tb_wave_p_cond_cov.u_xip\n+tree tb_wave_p_cond_cov.u_brom\n+tree tb_wave_p_cond_cov.u_jtag" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        '${ROOT}/rtl/cpu/mips_ejtag_unit.v' '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' '${ROOT}/rtl/cpu/mips_rob_fifo.v' \
        '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' \
        '${ROOT}/rtl/perips/qspi_axi_xip.v' '${ROOT}/rtl/perips/rom_sp_wrapper.v' \
        '${ROOT}/rtl/perips/axi_boot_rom.v' '${ROOT}/rtl/clock/sync_2ff.v' \
        '${ROOT}/rtl/perips/jtag_debug_top.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_p_cond_cov.sv' -top tb_wave_p_cond_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_p_cond_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_p_cond_cov' sim.log
"

run_u wave_q_periph_tgl_cov "+tree tb_wave_q_periph_tgl_cov.u_periph\n+tree tb_wave_q_periph_tgl_cov.u_qpad\n+tree tb_wave_q_periph_tgl_cov.u_l1nb" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' +define+SOC_L1_NONBLOCKING_ENABLE=1 \
        '${ROOT}/rtl/clock/reset_sync.v' '${ROOT}/rtl/clock/sync_2ff.v' \
        ${PERIP_SRCS} \
        '${ROOT}/rtl/perips/qspi_pad_wrapper.v' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_q_periph_tgl_cov.sv' -top tb_wave_q_periph_tgl_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_q_periph_tgl_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_q_periph_tgl_cov' sim.log
"

run_u wave_r_ctrl_xbar_cov "+tree tb_wave_r_ctrl_xbar_cov.u_ctrl\n+tree tb_wave_r_ctrl_xbar_cov.u_xbar" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_EJTAG_ENABLE=1 +define+SOC_LINUX_BOOT_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/rtl/axi/axi_crossbar.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_r_ctrl_xbar_cov.sv' -top tb_wave_r_ctrl_xbar_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_r_ctrl_xbar_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_r_ctrl_xbar_cov' sim.log
"

run_soc_group "soc_wave_s_cpu_blk" "+define+SOC_EJTAG_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "s_blk|${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.hex|"

run_soc_group "soc_wave_s_cpu_nb" "+define+SOC_EJTAG_ENABLE=1 +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 +define+TB_L1_NONBLOCKING +define+SOC_DELAY_SLOT_ROLLBACK_ENABLE=1 +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
  "s_nb|${FW_STAGE_DIR}/wave_s_cpu_cond_cov/firmware.hex|"

run_u wave_t_small_cov "+tree tb_wave_t_small_cov.u_ab\n+tree tb_wave_t_small_cov.u_fw\n+tree tb_wave_t_small_cov.u_id" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
        '${ROOT}/rtl/axi/axi2apb_bridge.v' '${ROOT}/rtl/axi/axi_security_firewall.v' \
        '${ROOT}/rtl/cpu/mips_regfile.v' '${ROOT}/rtl/cpu/mips_control.v' '${ROOT}/rtl/cpu/mips_id_stage.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_t_small_cov.sv' -top tb_wave_t_small_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_t_small_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_t_small_cov' sim.log
"

run_u wave_u_soc_snoop "+tree tb_wave_u_soc_snoop.u_dut\n${SOC_EXCL}" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_ENABLE_DUAL_CORE=1 +define+SOC_EJTAG_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_u_soc_snoop.sv' -top tb_wave_u_soc_snoop -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save +FW_HEX='${FW_STAGE_DIR}/wave_u_snoop_stress/firmware.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_u_soc_snoop -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_u_soc_snoop' sim.log
"

run_u wave_v_cache_cov "+tree tb_wave_v_cache_cov.u_ic\n+module l1_cache_nb\n+module dcache" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' \
        '${ROOT}/rtl/cache/icache.v' \
        '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/dcache.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_v_cache_cov.sv' -top tb_wave_v_cache_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_v_cache_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_v_cache_cov' sim.log
"

run_u wave_w_cpu_unit "+tree tb_wave_w_cpu_unit.u_cpu" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \
        +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 \
        +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 \
        +define+SOC_DELAY_SLOT_ROLLBACK_ENABLE=1 +define+SOC_HARDWARE_WALKER_ENABLE=1 \
        +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+SOC_BPU_ENABLE=1 \
        +define+SOC_PERF_COUNTERS=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_w_cpu_unit.sv' -top tb_wave_w_cpu_unit -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_w_cpu_unit -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_w_cpu_unit' sim.log
"

run_u wave_x_toggle_cov "+module dual_core_axi_subsystem\n+module soc_core_subsystem\n+module mips_core" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \
        +define+SOC_MMU_ENABLE=1 +define+SOC_HARDWARE_WALKER_ENABLE=1 \
        +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+SOC_BPU_ENABLE=1 \
        +define+SOC_PERF_COUNTERS=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/axi' \
        ${CPU_SRCS} \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' \
        '${ROOT}/rtl/cache/icache.v' \
        '${ROOT}/rtl/cache/dcache.v' \
        '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/rtl/cpu/cpu_scheduler.v' \
        '${ROOT}/rtl/cpu/mips_core.v' \
        '${ROOT}/rtl/soc_core_subsystem.v' \
        '${ROOT}/rtl/cpu/dual_core_axi_subsystem.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_x_toggle_cov.sv' -top tb_wave_x_toggle_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_x_toggle_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_x_toggle_cov' sim.log
"

run_u wave_y_high_roi_cov "+tree tb_wave_y_high_roi_cov.u_scu_br\n+tree tb_wave_y_high_roi_cov.u_asid4\n+tree tb_wave_y_high_roi_cov.u_brom\n+tree tb_wave_y_high_roi_cov.u_tg\n+tree tb_wave_y_high_roi_cov.u_rtg\n+tree tb_wave_y_high_roi_cov.u_d4s\n+tree tb_wave_y_high_roi_cov.u_pmu\n+tree tb_wave_y_high_roi_cov.u_tmr\n+tree tb_wave_y_high_roi_cov.u_if\n+tree tb_wave_y_high_roi_cov.u_pt" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
        '${ROOT}/rtl/cpu/scu_axi_bridge.v' '${ROOT}/rtl/cpu/mmu_asid_allocator.v' \
        '${ROOT}/rtl/perips/rom_sp_wrapper.v' '${ROOT}/rtl/perips/axi_boot_rom.v' \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' '${ROOT}/rtl/axi/axi_read_timeout_guard.v' \
        '${ROOT}/rtl/perips/apb_ddr4_status.v' '${ROOT}/rtl/perips/apb_pmu.v' \
        '${ROOT}/rtl/perips/apb_timer.v' '${ROOT}/rtl/cpu/mips_if_stage.v' \
        '${ROOT}/rtl/cpu/mips_page_table_walker.v' '${ROOT}/rtl/cpu/mips_page_table_tlb_refill.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_y_high_roi_cov.sv' -top tb_wave_y_high_roi_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_y_high_roi_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_y_high_roi_cov' sim.log
"

run_u wave_z_dcache_cond_cov "+tree tb_wave_z_dcache_cond_cov.u_dc_scu\n+tree tb_wave_z_dcache_cond_cov.u_dc_leg" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/dcache.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_z_dcache_cond_cov.sv' -top tb_wave_z_dcache_cond_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_z_dcache_cond_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_z_dcache_cond_cov' sim.log
"

run_u wave_aa_soc_impl_cov "+tree tb_wave_aa_soc_impl_cov.u_dut\n${SOC_EXCL}\n-module mips_mdu\n-module mips_cp0" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_ENABLE_DUAL_CORE=1 +define+SOC_EJTAG_ENABLE=1 +define+SOC_PERF_COUNTERS=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/perips' \
        ${SOC_ALL_SRCS} \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_aa_soc_impl_cov.sv' -top tb_wave_aa_soc_impl_cov -l compile.log &&
    timeout 180s ${EDA} ./simv -no_save +FW_HEX='${FW_STAGE_DIR}/wave_aa_soc_snoop/firmware.hex' ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_aa_soc_impl_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_aa_soc_impl_cov' sim.log
"

run_u wave_ab_cpu_cov "+tree tb_wave_ab_cpu_cov.u_cpu\n-module mips_mdu\n-module mips_cp0" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps \
        +define+SOC_PRODUCT_BOOT_ENABLE=1 +define+SOC_MMU_ENABLE=1 \
        +define+SOC_CPU_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_ROB_FIFO_ENABLE=1 \
        +define+SOC_DELAY_SLOT_ROLLBACK_ENABLE=1 +define+SOC_HARDWARE_WALKER_ENABLE=1 \
        +define+SOC_HARDWARE_WALKER_AD_ENABLE=1 +define+SOC_BPU_ENABLE=1 \
        +define+SOC_PERF_COUNTERS=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' ${CPU_SRCS} \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ab_cpu_cov.sv' -top tb_wave_ab_cpu_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ab_cpu_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ab_cpu_cov' sim.log
"

run_u wave_ac_qspi_ddr_cov "+tree tb_wave_ac_qspi_ddr_cov.u_qspi_xip\n+tree tb_wave_ac_qspi_ddr_cov.u_ddr4" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        '${ROOT}/rtl/perips/qspi_retry_policy.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' '${ROOT}/rtl/perips/qspi_axi_xip.v' \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' \
        '${ROOT}/rtl/perips/axi_ddr4_controller.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ac_qspi_ddr_cov.sv' -top tb_wave_ac_qspi_ddr_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ac_qspi_ddr_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ac_qspi_ddr_cov' sim.log
"

run_u wave_ad_signoff_cov "+tree tb_wave_ad_signoff_cov.u_crypto\n+tree tb_wave_ad_signoff_cov.u_dc_leg\n+tree tb_wave_ad_signoff_cov.u_dc_scu\n+tree tb_wave_ad_signoff_cov.u_l1" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        '${ROOT}/rtl/perips/apb_crypto_engine.v' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ad_signoff_cov.sv' -top tb_wave_ad_signoff_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ad_signoff_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ad_signoff_cov' sim.log
"

run_u wave_ae_signoff_cov "+tree tb_wave_ae_signoff_cov.u_jtag\n+tree tb_wave_ae_signoff_cov.u_qcmd\n+tree tb_wave_ae_signoff_cov.u_nb" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        '${ROOT}/rtl/cpu/jtag_debug_top.v' '${ROOT}/rtl/perips/qspi_cmd_behavioral.v' \
        '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ae_signoff_cov.sv' -top tb_wave_ae_signoff_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ae_signoff_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ae_signoff_cov' sim.log
"

run_u wave_af_mem_core_cov "+tree tb_wave_af_mem_core_cov.u_mem\n-module axi_sram\n-module axi_ddr_model\n-module axi_flash_image_model\n-module spi_flash_behavioral\n-module qspi_flash_quad_behavioral" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        ${ROOT}/rtl/axi/*.v ${ROOT}/rtl/perips/*.v \
        '${ROOT}/rtl/cache/l2_cache_wt.v' '${ROOT}/rtl/cache/l2_cache.v' \
        '${ROOT}/rtl/cache/l2_cache_caching.v' '${ROOT}/rtl/cache/l2_cache_nb.v' \
        '${ROOT}/rtl/soc_memory_subsystem.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_af_mem_core_cov.sv' -top tb_wave_af_mem_core_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_af_mem_core_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_af_mem_core_cov' sim.log
"

run_u wave_ag_signoff_cov "+tree tb_wave_ag_signoff_cov.u_dc_leg\n+tree tb_wave_ag_signoff_cov.u_dc_scu\n+tree tb_wave_ag_signoff_cov.u_nb\n+tree tb_wave_ag_signoff_cov.u_l1a\n+tree tb_wave_ag_signoff_cov.u_ddr\n+tree tb_wave_ag_signoff_cov.u_tg\n+tree tb_wave_ag_signoff_cov.u_rob1\n+tree tb_wave_ag_signoff_cov.u_rob0" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_L1_NONBLOCKING_DDR_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/perips' \
        '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/rtl/perips/ecc_secded_32.v' '${ROOT}/rtl/perips/ddr4_backing_mem_behavioral.v' \
        '${ROOT}/rtl/perips/axi_ddr4_controller.v' '${ROOT}/rtl/axi/axi_timeout_guard.v' \
        '${ROOT}/rtl/cpu/mips_rob_fifo.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ag_signoff_cov.sv' -top tb_wave_ag_signoff_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ag_signoff_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ag_signoff_cov' sim.log
"

run_u wave_ah_subsys_cov "+tree tb_wave_ah_subsys_cov.u_mem_spi\n+tree tb_wave_ah_subsys_cov.u_periph\n+tree tb_wave_ah_subsys_cov.u_core_sub\n+tree tb_wave_ah_subsys_cov.u_dc1\n-module mips_cpu\n-module mips_mdu\n-module mips_cp0\n-module axi_sram\n-module axi_ddr_model\n-module axi_flash_image_model\n-module spi_flash_behavioral\n-module qspi_flash_quad_behavioral" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_L1_NONBLOCKING_ENABLE=1 +define+SOC_PERF_COUNTERS=1 +define+SOC_ENABLE_DUAL_CORE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' +incdir+'${ROOT}/rtl/perips' \
        ${ROOT}/rtl/clock/*.v ${ROOT}/rtl/cpu/*.v ${ROOT}/rtl/axi/*.v ${ROOT}/rtl/perips/*.v \
        '${ROOT}/rtl/perips/eth_mac/eth_mac_top.v' ${ROOT}/rtl/cache/*.v \
        '${ROOT}/rtl/soc_fabric.v' '${ROOT}/rtl/soc_core_subsystem.v' '${ROOT}/rtl/soc_memory_subsystem.v' \
        '${ROOT}/rtl/soc_peripheral_subsystem.v' '${ROOT}/rtl/soc_debug_subsystem.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ah_subsys_cov.sv' -top tb_wave_ah_subsys_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ah_subsys_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ah_subsys_cov' sim.log
"

run_u wave_ai_final_tgl_cov "+tree tb_wave_ai_final_tgl_cov.u_core\n+tree tb_wave_ai_final_tgl_cov.u_tg\n-module mips_cpu\n-module mips_mdu\n-module mips_cp0" "
    ${EDA} vcs -j1 -full64 -sverilog -timescale=1ns/1ps +define+SOC_PERF_COUNTERS=1 +define+SOC_L1_NONBLOCKING_ENABLE=1 ${CM_COMP} -cm_dir \"\${VDB_DIR}\" -cm_hier \"\${HIER_CFG}\" \
        +incdir+'${ROOT}/rtl/include' +incdir+'${ROOT}/rtl/cpu' \
        ${ROOT}/rtl/cpu/*.v '${ROOT}/rtl/cache/sram_sp_wrapper.v' '${ROOT}/rtl/cache/sram_sp_be_wrapper.v' \
        '${ROOT}/rtl/cache/icache.v' '${ROOT}/rtl/cache/dcache.v' '${ROOT}/rtl/cache/l1_cache_nb.v' \
        '${ROOT}/rtl/cache/l1_cache_nb_axi_bridge.v' '${ROOT}/rtl/cache/l1_cache_nb_cpu_axi.v' \
        '${ROOT}/rtl/axi/axi_timeout_guard.v' \
        '${ROOT}/tb/coverage/unit_benches/tb_wave_ai_final_tgl_cov.sv' -top tb_wave_ai_final_tgl_cov -l compile.log &&
    timeout 120s ${EDA} ./simv -no_save ${CM} -cm_dir \"\${VDB_DIR}\" -cm_name wave_ai_final_tgl_cov -l sim.log &&
    grep -q 'REGRESSION_TEST_SUCCESS tb_wave_ai_final_tgl_cov' sim.log
"

}