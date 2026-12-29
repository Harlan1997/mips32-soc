#!/usr/bin/env bash
set -euo pipefail

ROOT=/home/admin/mips32-soc
OUT="${1:-${OUT:-/data/disk/tmp/mips32-soc/dual_core_sku_suite}}"
FW_SRC="${ROOT}/tb/coverage/dual_core_sku_fw"
LD="${FW_SRC}/sku_bootrom.ld"
CC="${CROSS_COMPILE:-mips64-linux-gnu-}gcc"
OBJCOPY="${CROSS_COMPILE:-mips64-linux-gnu-}objcopy"
CFLAGS=(-mabi=32 -march=mips32r2 -EL -O2 -ffreestanding -nostdlib -G 0 -mno-abicalls -fno-pic -I"${FW_SRC}")

rm -rf "${OUT}"
mkdir -p "${OUT}/fw" "${OUT}/logs"

build_fw() {
  local name="$1"
  local src="$2"
  shift 2
  echo "[FW] Building ${name}..."
  "${CC}" "${CFLAGS[@]}" -T "${LD}" "${FW_SRC}/sku_common_start.s" "$@" "${FW_SRC}/${src}" -o "${OUT}/fw/${name}.elf"
  "${OBJCOPY}" -O binary "${OUT}/fw/${name}.elf" "${OUT}/fw/${name}.bin"
  python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${OUT}/fw/${name}.bin" "${OUT}/fw/${name}.hex"
  echo "  words=$(wc -l < "${OUT}/fw/${name}.hex")"
}

build_fw "02_cpu_mdu_mmu_irq"          "fw_cpu_mdu_mmu_irq.c" "${FW_SRC}/sku_exc_handlers.s"
build_fw "03_periph_eth_i2c_crypto_dma" "fw_periph_eth_i2c_crypto_dma.c"
build_fw "04_ddr4_lp_ecc_ejtag"         "fw_ddr4_lp_ecc_ejtag.c"
build_fw "05_wdt_reboot"                "fw_wdt_reboot.c"
build_fw "06_qspi_mmu_tlb_pmu_ejtag"    "fw_qspi_mmu_tlb_pmu_ejtag.c" "${FW_SRC}/sku_ejtag_tlb.s"
build_fw "07_cache_scu_l2_fabric"       "fw_cache_scu_l2_fabric.c" "${FW_SRC}/sku_cache_ops.s"
build_fw "08_isa_cp0_periph_corners"    "fw_isa_cp0_periph_corners.c" "${FW_SRC}/sku_isa_full.s"
build_fw "09_toggle_fsm_sva_closure"    "fw_toggle_fsm_sva_closure.c" "${FW_SRC}/sku_toggle_closure.s"
build_fw "10_ras_timeout_closure"       "fw_ras_timeout_closure.c" "${FW_SRC}/sku_ras_closure.s"
build_fw "11_p2_cpu_mmu_cache_isa"      "fw_p2_cpu_mmu_cache_isa.c" "${FW_SRC}/sku_p2_cpu_isa.s"
build_fw "12_p2_fabric_ddr4_periph_ras" "fw_p2_fabric_ddr4_periph_ras.c"

echo "[FW] Building 13_p3_dft_fsm_func_cov..."
"${CC}" "${CFLAGS[@]}" -T "${LD}" "${FW_SRC}/sku_p3_start.s" "${FW_SRC}/fw_p3_dft_fsm_func_cov.c" -o "${OUT}/fw/13_p3_dft_fsm_func_cov.elf"
"${OBJCOPY}" -O binary "${OUT}/fw/13_p3_dft_fsm_func_cov.elf" "${OUT}/fw/13_p3_dft_fsm_func_cov.bin"
python3 "${ROOT}/tb/soc_test/fw/common/elf2hex.py" "${OUT}/fw/13_p3_dft_fsm_func_cov.bin" "${OUT}/fw/13_p3_dft_fsm_func_cov.hex"
echo "  words=$(wc -l < "${OUT}/fw/13_p3_dft_fsm_func_cov.hex")"

export MODULES_PAGER=cat PAGER=cat TERM=dumb
if [ -f /etc/profile.d/modules.sh ]; then
  source /etc/profile.d/modules.sh
  if [ -d /tool/module ]; then module use /tool/module; fi
  module load vcs
fi

cd "${ROOT}"
echo "=== [COMPILE ONCE] dual_core_gateway_asic_v1 ==="
"${ROOT}/scripts/run_eda_cgroup.sh" vcs -full64 -sverilog -timescale=1ns/1ps -j1 \
  -assert svaext \
  -cm line+cond+fsm+tgl+branch+assert \
  -cm_instr strict_check \
  -cm_dir "${OUT}/simv.vdb" \
  -cm_hier "${ROOT}/tb/coverage/cov_dual_core_sku_suite.cfg" \
  +define+SOC_USE_COMMERCIAL_DDR4_IP=1 \
  +define+SOC_PRODUCT_BOOT_ENABLE=1 \
  +define+SOC_MMU_ENABLE=1 \
  +define+SOC_MICRO_TLB_ENABLE=1 \
  +define+SOC_PERF_COUNTERS=1 \
  +define+SOC_BPU_ENABLE=1 \
  +define+SOC_ENABLE_DUAL_CORE=1 \
  +define+SOC_EJTAG_ENABLE=1 \
  +define+SOC_GATEWAY_PERIPHS_ENABLE=1 \
  +define+SOC_L2_CACHING=1 \
  +define+SOC_L2_WB_4WAY=1 \
  +define+SVA_ENABLE \
  -f "${ROOT}/filelists/synth.f" \
  "${ROOT}/tb/ddr4ip/models/ddr4_jedec_dram_model.sv" \
  "${ROOT}/tb/ddr4ip/sva/ddr4_jedec_sva.sv" \
  "${ROOT}/tb/ddr4ip/sva/dfi4_protocol_sva.sv" \
  "${ROOT}/tb/coverage/soc_sku_protocol_sva.sv" \
  "${ROOT}/tb/coverage/soc_sku_functional_cov.sv" \
  "${ROOT}/tb/ddr4ip/soc_e2e/tb_soc_dual_core_sku_cov.sv" \
  -Mdir="${OUT}/csrc" \
  -o "${OUT}/simv" \
  -l "${OUT}/compile.log"

run_case() {
  local name="$1"; shift
  echo "=== [RUN] ${name} ==="
  cd "${OUT}"
  "${ROOT}/scripts/run_eda_cgroup.sh" "${OUT}/simv" -no_save \
    -cm line+cond+fsm+tgl+branch+assert \
    -cm_dir "${OUT}/simv.vdb" \
    -cm_name "${name}" \
    "$@" \
    -l "${OUT}/logs/${name}.log" >/dev/null || true
  grep -E "RESULT:|TB_FAIL|UART\]\[.*(PASS|FAIL|EXC|EJTAG)|WDT Hardware Reset|JEDEC DRAM" "${OUT}/logs/${name}.log" | tail -n 12 || true
  if ! grep -q "^RESULT: PASS" "${OUT}/logs/${name}.log"; then
    echo "[ERROR] Workload ${name} did NOT pass! Check ${OUT}/logs/${name}.log" >&2
    exit 1
  fi
  if grep -q "failed at " "${OUT}/logs/${name}.log"; then
    echo "[ERROR] SVA assertion failure detected in ${name}! Check ${OUT}/logs/${name}.log" >&2
    exit 1
  fi
}

run_case "01_smp_ddr4ip_e2e" \
  +BOOT_ROM_HEX="${ROOT}/build/regression_fw/bootrom_dual_core_ddr4ip/boot_rom.hex" \
  +EXPECT_BANNER="DDR4IP_DUAL_CORE_SMP: PASS" \
  +CHECK_SMP_COUNTERS=1 +MAX_CYCLES=500000

run_case "02_cpu_mdu_mmu_irq" \
  +BOOT_ROM_HEX="${OUT}/fw/02_cpu_mdu_mmu_irq.hex" \
  +EXPECT_BANNER="SKU_CPU_MDU_MMU_IRQ: PASS" \
  +CHECK_SMP_COUNTERS=0 +MAX_CYCLES=500000

run_case "03_periph_eth_i2c_crypto_dma" \
  +BOOT_ROM_HEX="${OUT}/fw/03_periph_eth_i2c_crypto_dma.hex" \
  +EXPECT_BANNER="SKU_PERIPH_SUITE: PASS" \
  +CHECK_SMP_COUNTERS=0 +ENABLE_I2C_SLAVE=1 +MAX_CYCLES=800000

run_case "04_ddr4_lp_ecc_ejtag" \
  +BOOT_ROM_HEX="${OUT}/fw/04_ddr4_lp_ecc_ejtag.hex" \
  +EXPECT_BANNER="SKU_DDR4_LP_ECC_EJTAG: PASS" \
  +CHECK_SMP_COUNTERS=0 +MAX_CYCLES=800000

run_case "05_wdt_reboot" \
  +BOOT_ROM_HEX="${OUT}/fw/05_wdt_reboot.hex" \
  +EXPECT_BANNER="SKU_WDT_REBOOT: PASS" \
  +CHECK_SMP_COUNTERS=0 +ALLOW_WDT_REBOOT=1 +MAX_CYCLES=200000

run_case "06_qspi_mmu_tlb_pmu_ejtag" \
  +BOOT_ROM_HEX="${OUT}/fw/06_qspi_mmu_tlb_pmu_ejtag.hex" \
  +EXPECT_BANNER="SKU_R1_QSPI_MMU_TLB_EJTAG: PASS" \
  +CHECK_SMP_COUNTERS=0 +MAX_CYCLES=800000

run_case "07_cache_scu_l2_fabric" \
  +BOOT_ROM_HEX="${OUT}/fw/07_cache_scu_l2_fabric.hex" \
  +EXPECT_BANNER="SKU_R2_CACHE_SCU_L2_FABRIC: PASS" \
  +CHECK_SMP_COUNTERS=0 +MAX_CYCLES=1200000

run_case "08_isa_cp0_periph_corners" \
  +BOOT_ROM_HEX="${OUT}/fw/08_isa_cp0_periph_corners.hex" \
  +EXPECT_BANNER="SKU_R3_ISA_CP0_PERIPH_CORNERS: PASS" \
  +CHECK_SMP_COUNTERS=0 +ENABLE_I2C_SLAVE=1 +MAX_CYCLES=1000000

run_case "09_toggle_fsm_sva_closure" \
  +BOOT_ROM_HEX="${OUT}/fw/09_toggle_fsm_sva_closure.hex" \
  +EXPECT_BANNER="SKU_R4_TOGGLE_FSM_SVA_CLOSURE: PASS" \
  +CHECK_SMP_COUNTERS=0 +ENABLE_I2C_SLAVE=1 +MAX_CYCLES=1000000

run_case "10_ras_timeout_closure" \
  +BOOT_ROM_HEX="${OUT}/fw/10_ras_timeout_closure.hex" \
  +EXPECT_BANNER="SKU_P1_RAS_TIMEOUT_CLOSURE: PASS" \
  +CHECK_SMP_COUNTERS=0 +MAX_CYCLES=400000

run_case "11_p2_cpu_mmu_cache_isa" \
  +BOOT_ROM_HEX="${OUT}/fw/11_p2_cpu_mmu_cache_isa.hex" \
  +EXPECT_BANNER="SKU_P2_CPU_MMU_CACHE_ISA: PASS" \
  +CHECK_SMP_COUNTERS=0 +MAX_CYCLES=1200000

run_case "12_p2_fabric_ddr4_periph_ras" \
  +BOOT_ROM_HEX="${OUT}/fw/12_p2_fabric_ddr4_periph_ras.hex" \
  +EXPECT_BANNER="SKU_P2_FABRIC_DDR4_PERIPH_RAS: PASS" \
  +CHECK_SMP_COUNTERS=0 +ENABLE_I2C_SLAVE=1 +ALLOW_WDT_REBOOT=1 +MAX_CYCLES=1200000

run_case "13_p3_dft_fsm_func_cov" \
  +BOOT_ROM_HEX="${OUT}/fw/13_p3_dft_fsm_func_cov.hex" \
  +EXPECT_BANNER="SKU_P3_DFT_FSM_FUNC_COV: PASS" \
  +CHECK_SMP_COUNTERS=0 +ENABLE_I2C_SLAVE=1 +ALLOW_WDT_REBOOT=1 +MAX_CYCLES=1500000

echo "=== [TRACK 1: 100% HONEST ZERO-.EL RAW SINGLE-SKU REPORT] ==="
"${ROOT}/scripts/run_eda_cgroup.sh" urg -full64 -lca \
  -dir "${OUT}/simv.vdb" \
  -metric line+cond+fsm+tgl+branch+assert+group \
  -format text \
  -report "${OUT}/urg_raw" \
  -log "${OUT}/urg_raw.log"
cat "${OUT}/urg_raw/dashboard.txt"

echo "=== [TRACK 2: AUDITED SIGNOFF CLOSURE REPORT (-excl_strict)] ==="
mkdir -p "${OUT}/raw_excl_catalog"
(
  cd "${OUT}/raw_excl_catalog"
  "${ROOT}/scripts/run_eda_cgroup.sh" urg -full64 -lca \
    -dir "${OUT}/simv.vdb" \
    -metric line+cond+fsm+tgl+branch \
    -dump full_exclusions \
    -format text \
    -report "${OUT}/raw_excl_catalog/tmp_rep" \
    -log "${OUT}/raw_excl_catalog/dump.log"
  rm -rf "${OUT}/raw_excl_catalog/tmp_rep"
)
python3 "${ROOT}/scripts/build_dual_core_sku_exclusions.py" \
  --catalog-dir "${OUT}/raw_excl_catalog" \
  --modinfo "${OUT}/urg_raw/modinfo.txt" \
  --raw-dashboard "${OUT}/urg_raw/dashboard.txt"

"${ROOT}/scripts/run_eda_cgroup.sh" urg -full64 -lca \
  -dir "${OUT}/simv.vdb" \
  -metric line+cond+fsm+tgl+branch+assert+group \
  -elfile "${ROOT}/tb/coverage/dual_core_sku_audited_exclusions.el" \
  -excl_strict \
  -format text \
  -report "${OUT}/urg_audited" \
  -log "${OUT}/urg_audited.log"
if grep -q "UCAPI-ILOAD" "${OUT}/urg_audited.log"; then
  echo "[ERROR] UCAPI-ILOAD covered-item exclusion attempt detected in ${OUT}/urg_audited.log!" >&2
  exit 1
fi
python3 "${ROOT}/scripts/build_dual_core_sku_exclusions.py" \
  --render-md-only \
  --modinfo "${OUT}/urg_raw/modinfo.txt" \
  --raw-dashboard "${OUT}/urg_raw/dashboard.txt" \
  --aud-dashboard "${OUT}/urg_audited/dashboard.txt" \
  --aud-modinfo "${OUT}/urg_audited/modinfo.txt"
cat "${OUT}/urg_audited/dashboard.txt"
