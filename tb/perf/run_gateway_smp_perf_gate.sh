#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/perf/gateway_smp_perf"}
FW_DIR=${FW_DIR:-"${ROOT_DIR}/build/firmware/gateway_smp_perf"}
FW_HEX=${FW_HEX:-"${FW_DIR}/firmware.hex"}
REPORT_MD=${REPORT_MD:-"${RUN_DIR}/smp_perf_report.md"}

mkdir -p "${RUN_DIR}"

make -C "${ROOT_DIR}/tb/soc_test/fw" \
    FW_NAME=gateway_smp_perf \
    OUT_DIR="${FW_DIR}" \
    FW_BASE=firmware \
    all

FW_HEX="${FW_HEX}" \
RUN_DIR="${RUN_DIR}" \
VCS_EXTRA_ARGS="+define+SOC_ENABLE_DUAL_CORE +define+SOC_GATEWAY_PERIPHS_ENABLE +define+SOC_PERF_COUNTERS=1 -cm_instr strict_check -cm_hier ${ROOT_DIR}/tb/coverage/cov_tb_mips_soc_clean.cfg ${ROOT_DIR}/tb/uvm_tb/checkers/axi_protocol_checker.sv" \
SIM_EXTRA_ARGS="+SIM_TIMEOUT_NS=50000000" \
"${ROOT_DIR}/tb/soc_test/run.sh"

LOG="${RUN_DIR}/sim.log"

# Forbidden failure checks (avoid matching +SIM_TIMEOUT_NS= CLI arg echo)
if grep -E "GATEWAY_SMP_PERF_FAIL|ASSERTION_FAIL|AXI_CHECKER_FAIL|SIMULATION TIMED OUT|WATCHDOG_TIMEOUT" "${LOG}" >/dev/null; then
    echo "ERROR: failure signature detected in ${LOG}" >&2
    grep -E "GATEWAY_SMP_PERF_FAIL|ASSERTION_FAIL|AXI_CHECKER_FAIL|SIMULATION TIMED OUT|WATCHDOG_TIMEOUT" "${LOG}" >&2
    exit 1
fi

# Required functional & protocol checker markers
grep -q "DUAL_CORE_EBASE_CPUNUM core0=0 core1=1" "${LOG}"
grep -q "DUAL_CORE_CORE1_ACTIVE" "${LOG}"
grep -q "SCU_MESI_TELEMETRY_PASS" "${LOG}"
grep -q "FULL_SOC_AXI_CHECKERS_PASS" "${LOG}"
grep -q "GATEWAY_SMP_PERF_PASS" "${LOG}"
grep -q "REGRESSION_TEST_SUCCESS" "${LOG}"

python3 - "${LOG}" "${REPORT_MD}" <<'PY'
import re
import sys

log_path, report_path = sys.argv[1], sys.argv[2]
text = open(log_path, "r", encoding="utf-8", errors="replace").read()

def parse_kv(tag):
    m = re.search(rf"{tag}\s+([^\r\n]+)", text)
    if not m:
        raise SystemExit(f"ERROR: missing {tag} line in {log_path}")
    kv = {}
    for tok in m.group(1).split():
        if "=" in tok:
            k, v = tok.split("=", 1)
            kv[k] = int(v) if v.isdigit() else v
    return kv

comp_1c   = parse_kv("BENCH_COMPUTE_1C")
comp_2c   = parse_kv("BENCH_COMPUTE_2C")
stream_1c = parse_kv("BENCH_STREAM_1C")
stream_2c = parse_kv("BENCH_STREAM_2C")
pp        = parse_kv("BENCH_MESI_PINGPONG")
eth       = parse_kv("BENCH_ETH_SGDMA")
scu       = parse_kv("SCU_MESI_TELEMETRY")

# Sanity assertions
for name, d in [
    ("BENCH_COMPUTE_1C", comp_1c),
    ("BENCH_COMPUTE_2C", comp_2c),
    ("BENCH_STREAM_1C", stream_1c),
    ("BENCH_STREAM_2C", stream_2c),
    ("BENCH_MESI_PINGPONG", pp),
    ("BENCH_ETH_SGDMA", eth),
]:
    if d.get("cycles", 0) <= 0:
        raise SystemExit(f"ERROR: {name} reported non-positive cycles: {d}")

comp_speedup = comp_1c["cycles"] / comp_2c["cycles"]
comp_ipc_1c  = comp_1c["retire"] / comp_1c["cycles"]
if comp_speedup < 1.30:
    raise SystemExit(f"ERROR: unexpected low 2C compute speedup: {comp_speedup:.2f}x")

s1_bpc = stream_1c["bytes"] / stream_1c["cycles"]
s2_bpc = stream_2c["bytes"] / stream_2c["cycles"]
s1_mbs_100 = s1_bpc * 100.0
s2_mbs_100 = s2_bpc * 100.0
stream_speedup = stream_1c["cycles"] / stream_2c["cycles"]

pp_cyc_per_handoff = pp["cycles"] / pp["handoffs"]

# ETH SG-DMA internal loopback throughput
# Note: in mips_soc.v, rmii_ref_clk = clk (2 bits/cycle = 0.25 B/cycle wire ceiling).
# Reference 100 MHz system clock => 100M cycles/sec (note RMII spec is 50 MHz -> 100 Mbps).
eth_payload_bpc = eth["payload_bytes"] / eth["cycles"]
eth_wire_bpc    = eth["wire_bytes"] / eth["cycles"]
eth_mbps_50mhz  = eth_payload_bpc * 50.0 * 8.0   # 50 MHz RMII ref_clk => 100 Mbps ceiling
eth_mbps_100mhz = eth_payload_bpc * 100.0 * 8.0  # 100 MHz sys_clk projection

md = f"""# Gateway Dual-Core SMP & ETH SG-DMA Performance Report (F6)

- **RTL Profile**: `P3_GATEWAY_SMP` (`SOC_ENABLE_DUAL_CORE=1 + SOC_GATEWAY_PERIPHS_ENABLE=1 + SOC_PERF_COUNTERS=1`)
- **Verification**: `GATEWAY_SMP_PERF_PASS`, `SCU_MESI_TELEMETRY_PASS`, `FULL_SOC_AXI_CHECKERS_PASS`
- **SCU MESI Telemetry**: `snoops={scu.get('snoops', 'N/A')}`, `interventions={scu.get('interventions', 'N/A')}`, `upgrades={scu.get('upgrades', 'N/A')}`
- **Scope**: Bare-metal Boot SRAM (128 KB) + real `scu_mesi` + real `eth_mac_top` AXI4 SG-DMA internal loopback (`MODER=0x2083`)

## Measured Results

| Benchmark | 1-Core Cycles | 2-Core Cycles | 2C / 1C Speedup | Key Metric |
| :--- | ---: | ---: | ---: | :--- |
| **Compute Kernel** ({comp_1c['iters']} iters) | {comp_1c['cycles']:,} | {comp_2c['cycles']:,} | **{comp_speedup:.2f}x** | 1C IPC = {comp_ipc_1c:.3f} ({comp_1c['retire']:,} insts) |
| **STREAM Triad** ({stream_1c['bytes']:,} B, 12 KB set) | {stream_1c['cycles']:,} | {stream_2c['cycles']:,} | **{stream_speedup:.2f}x** | 1C: {s1_bpc:.3f} B/cyc ({s1_mbs_100:.1f} MB/s @100MHz); 2C: {s2_bpc:.3f} B/cyc ({s2_mbs_100:.1f} MB/s @100MHz) |
| **MESI Coherency Ping-Pong** ({pp['handoffs']} M->M handoffs) | — | {pp['cycles']:,} | — | **{pp_cyc_per_handoff:.1f} cycles / dirty handoff** |
| **ETH SG-DMA Loopback** ({eth['frames']} × {eth['payload_bytes'] // eth['frames']}B = {eth['payload_bytes']}B payload) | — | {eth['cycles']:,} | — | **{eth_payload_bpc:.4f} B/cyc** ({eth_mbps_50mhz:.1f} Mbps @50MHz RMII / {eth_mbps_100mhz:.1f} Mbps @100MHz) |
"""

with open(report_path, "w", encoding="utf-8") as f:
    f.write(md)

print(md)
PY

echo "gateway-smp-perf-gate: PASS"
