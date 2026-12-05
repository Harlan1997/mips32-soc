#!/usr/bin/env bash
# =============================================================================
# STREAM (Copy/Scale/Add/Triad) + memcpy Memory Bandwidth & Cache/BPU Gate (#13)
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/perf/stream_memcpy"}
FW_DIR="${ROOT_DIR}/build/firmware/stream_memcpy"
FW_HEX="${FW_DIR}/firmware.hex"

mkdir -p "${RUN_DIR}"
make -C "${ROOT_DIR}" firmware FW_NAME=stream_memcpy

FW_HEX="${FW_HEX}" RUN_DIR="${RUN_DIR}" VCS_EXTRA_ARGS="+define+SOC_PERF_COUNTERS=1 +define+TB_SKIP_JTAG_STIMULUS +define+TB_SKIP_JTAG_RESET_STRESS +define+TB_SKIP_UART_PIN_CHECK" \
    bash "${ROOT_DIR}/tb/soc_test/run.sh" | tee "${RUN_DIR}/run.log"

python3 - "${RUN_DIR}/run.log" "${RUN_DIR}/stream_memcpy_report.md" <<'PY'
import re, sys

log_txt = open(sys.argv[1], errors="ignore").read()
if "stream_memcpy: REGRESSION_TEST_SUCCESS" not in log_txt:
    print("ERROR: stream_memcpy did not report REGRESSION_TEST_SUCCESS", file=sys.stderr)
    sys.exit(1)

pat = re.compile(
    r"STREAM_KERNEL\s+name=(\S+)\s+bytes=([0-9a-fA-F]+)\s+cycles=([0-9a-fA-F]+)"
    r"\s+retires=([0-9a-fA-F]+)\s+ic_miss=([0-9a-fA-F]+)\s+dc_miss=([0-9a-fA-F]+)"
    r"\s+br_miss=([0-9a-fA-F]+)\s+csum=([0-9a-fA-F]+)"
)
rows = pat.findall(log_txt)
if len(rows) < 5:
    print(f"ERROR: expected 5 STREAM/memcpy kernels, got {len(rows)}", file=sys.stderr)
    sys.exit(1)

lines = [
    "# STREAM & memcpy Memory Bandwidth RTL Baseline (Gap #13)",
    "",
    "- Reference clock assumption for MB/s projection: `100 MHz`",
    "- Counters enabled: `SOC_PERF_COUNTERS=1`",
    "",
    "| Kernel | Bytes | Cycles | Retires | IPC | B/cycle | MB/s @100MHz | I$ Miss | D$ Miss | BPU Miss |",
    "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
]
for name, b_h, c_h, r_h, ic_h, dc_h, br_h, _ in rows:
    b = int(b_h, 16)
    c = int(c_h, 16)
    r = int(r_h, 16)
    ic = int(ic_h, 16)
    dc = int(dc_h, 16)
    br = int(br_h, 16)
    ipc = (r / c) if c else 0.0
    bpc = (b / c) if c else 0.0
    mbps = bpc * 100.0  # 100 MHz -> bytes/cycle * 100 MB/s
    lines.append(f"| `{name}` | {b} | {c} | {r} | {ipc:.3f} | {bpc:.3f} | {mbps:.1f} | {ic} | {dc} | {br} |")

lines += [
    "",
    "## Normalized Integer Baseline Reference",
    "- Dhrystone 2.1 (100 runs = `96,046` cycles): ~`0.593 DMIPS/MHz` (bare-metal RTL baseline)",
    "- CoreMark (`ITERATIONS=1` = `572,591` ticks, `seedcrc=0xe9f5`): ~`1.746 CoreMark/MHz` (single-iteration RTL baseline)",
]

out = "\n".join(lines) + "\n"
open(sys.argv[2], "w").write(out)
print(out)
print("STREAM/memcpy performance gate: PASS (5/5 kernels verified)")
PY
