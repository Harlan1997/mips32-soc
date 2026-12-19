#!/usr/bin/env bash
# =============================================================================
# RTL Synthesis/Lint Hygiene Audit Gate
# 1. Verifies behavioral simulation models are explicitly isolated from core RTL.
# 2. Audits synthesizable RTL for unguarded simulation-only tasks ($finish/$stop).
# 3. Compiles soc_top with VCS lint diagnostics (+lint=TFIPC-L).
# =============================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
RUN_DIR=${RUN_DIR:-"${ROOT_DIR}/build/unit_tb/rtl_lint_hygiene"}

source /etc/profile.d/modules.sh
if [ -d /tool/module ]; then module use /tool/module; fi
module load vcs

mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

# 1. Check for unguarded $finish / $stop and unguarded debug/trace tasks in synthesizable RTL
#    and verify error-injection / debug macro defaults in soc_config.vh.
python3 - "${ROOT_DIR}/rtl" <<'PY'
import os, re, sys

rtl_root = sys.argv[1]
behav_suffixes = ("_behavioral.v", "axi_ddr_model.v", "axi_flash_image_model.v")
unguarded_fatal = []
unguarded_debug = []
unguarded_initial = []
tb_macro_leaks = []
allowed_ifdef_macros = (
    "SIMULATION", "DCACHE_ARRAY_TRACE", "L1_NB_DEBUG", "ROB_FIFO_DEBUG",
    "DEBUG_DIRECT_JAL", "DEBUG_BRANCH_LIKELY", "FORMAL",
)

for dp, _, fns in os.walk(rtl_root):
    for fn in sorted(fns):
        if not fn.endswith(".v") or fn.endswith(behav_suffixes):
            continue
        p = os.path.join(dp, fn)
        rel = os.path.relpath(p, rtl_root)
        in_translate_off = False
        ifdef_stack = []
        with open(p, "r", errors="ignore") as fh:
            for ln, line in enumerate(fh, 1):
                if re.search(r"//\s*(synopsys|synthesis)\s+translate_off", line):
                    in_translate_off = True
                elif re.search(r"//\s*(synopsys|synthesis)\s+translate_on", line):
                    in_translate_off = False
                m_if = re.match(r"^\s*`(ifdef|ifndef)\s+(\w+)", line)
                if m_if:
                    ifdef_stack.append((m_if.group(1), m_if.group(2)))
                elif re.match(r"^\s*`else\b", line) and ifdef_stack:
                    k, v = ifdef_stack[-1]
                    if k == "ifdef":
                        ifdef_stack[-1] = ("ifndef", v)
                    elif k == "ifndef":
                        ifdef_stack[-1] = ("ifdef", v)
                elif re.match(r"^\s*`endif\b", line) and ifdef_stack:
                    ifdef_stack.pop()

                is_guarded_debug = in_translate_off or any(
                    (k == "ifdef" and v in allowed_ifdef_macros) or (k == "ifndef" and v == "SYNTHESIS")
                    for k, v in ifdef_stack
                )
                code_only = re.sub(r"//.*", "", line)
                if not in_translate_off and re.search(r"\$(finish|stop)\b", code_only):
                    unguarded_fatal.append(f"{rel}:{ln}: {line.strip()}")
                elif not is_guarded_debug and re.search(r"\$(display|write|value\$plusargs|test\$plusargs)\b", code_only):
                    unguarded_debug.append(f"{rel}:{ln}: {line.strip()}")
                if not is_guarded_debug and re.search(r"\binitial\b", code_only):
                    unguarded_initial.append(f"{rel}:{ln}: {line.strip()}")
                if re.search(r"\bTB_[A-Z0-9_]+\b", code_only):
                    tb_macro_leaks.append(f"{rel}:{ln}: {line.strip()}")

if unguarded_fatal:
    print("ERROR: unguarded $finish/$stop in synthesizable RTL:", file=sys.stderr)
    for item in unguarded_fatal:
        print("  " + item, file=sys.stderr)
    sys.exit(1)
if unguarded_debug:
    print("ERROR: unguarded $display/$write/$*plusargs in synthesizable RTL:", file=sys.stderr)
    for item in unguarded_debug:
        print("  " + item, file=sys.stderr)
    sys.exit(1)
if unguarded_initial:
    print("ERROR: unguarded initial block in synthesizable RTL:", file=sys.stderr)
    for item in unguarded_initial:
        print("  " + item, file=sys.stderr)
    sys.exit(1)
if tb_macro_leaks:
    print("ERROR: testbench-named TB_* macro leaked into synthesizable RTL:", file=sys.stderr)
    for item in tb_macro_leaks:
        print("  " + item, file=sys.stderr)
    sys.exit(1)

cfg_path = os.path.join(rtl_root, "include", "soc_config.vh")
cfg_txt = open(cfg_path, "r", errors="ignore").read()
for macro in ("SOC_AXI_RESP_ERROR_INJECT_ENABLE", "SOC_AXI_RESP_ERROR_INJECT_TWO_ENABLE"):
    m = re.search(rf"`define\s+{macro}\s+(\S+)", cfg_txt)
    if not m or m.group(1) != "0":
        print(f"ERROR: {macro} must default to 0 in soc_config.vh", file=sys.stderr)
        sys.exit(1)
for dbg_macro in ("DCACHE_ARRAY_TRACE", "L1_NB_DEBUG", "ROB_FIFO_DEBUG", "DEBUG_DIRECT_JAL", "DEBUG_BRANCH_LIKELY"):
    if re.search(rf"`define\s+{dbg_macro}\b", cfg_txt):
        print(f"ERROR: debug macro {dbg_macro} must not be defined in soc_config.vh", file=sys.stderr)
        sys.exit(1)

print("RTL hygiene check: 0 unguarded $finish/$stop, 0 unguarded debug tasks, 0 synthesizable initial blocks, inject/debug defaults clean.")

# 1b. Audit filelists/synth.f for behavioral models, tb/models/, or unguarded $readmemh
synth_f = os.path.join(os.path.dirname(rtl_root), "filelists", "synth.f")
if not os.path.isfile(synth_f):
    print(f"ERROR: missing {synth_f}", file=sys.stderr)
    sys.exit(1)

forbidden_patterns = (
    "tb/models/",
    "axi_ddr_model.v",
    "axi_ddr_behavioral.v",
    "axi_ddr4_controller.v",
    "ddr4_backing_mem_behavioral.v",
    "ddr4_phy_behavioral.v",
    "axi_flash_image_model.v",
    "spi_flash_behavioral.v",
    "qspi_flash_quad_behavioral.v",
)
synth_files = []
with open(synth_f, "r") as fh:
    for raw in fh:
        line = raw.strip()
        if not line or line.startswith("//") or line.startswith("+") or line.startswith("-"):
            continue
        for pat in forbidden_patterns:
            if pat in line:
                print(f"ERROR: forbidden simulation/behavioral file in filelists/synth.f: {line}", file=sys.stderr)
                sys.exit(1)
        full = os.path.join(os.path.dirname(rtl_root), line)
        if not os.path.isfile(full):
            print(f"ERROR: missing file listed in filelists/synth.f: {line}", file=sys.stderr)
            sys.exit(1)
        synth_files.append((line, full))

unguarded_readmem = []
for rel, full in synth_files:
    in_translate_off = False
    ifdef_stack = []
    with open(full, "r", errors="ignore") as fh:
        for ln, line in enumerate(fh, 1):
            if re.search(r"//\s*(synopsys|synthesis)\s+translate_off", line):
                in_translate_off = True
            elif re.search(r"//\s*(synopsys|synthesis)\s+translate_on", line):
                in_translate_off = False
            m_if = re.match(r"^\s*`(ifdef|ifndef)\s+(\w+)", line)
            if m_if:
                ifdef_stack.append((m_if.group(1), m_if.group(2)))
            elif re.match(r"^\s*`else\b", line) and ifdef_stack:
                k, v = ifdef_stack[-1]
                if k == "ifdef":
                    ifdef_stack[-1] = ("ifndef", v)
                elif k == "ifndef":
                    ifdef_stack[-1] = ("ifdef", v)
            elif re.match(r"^\s*`endif\b", line) and ifdef_stack:
                ifdef_stack.pop()
            is_guarded = in_translate_off or any(
                (k == "ifndef" and v == "SYNTHESIS") for k, v in ifdef_stack
            )
            code_only = re.sub(r"//.*", "", line)
            if not is_guarded and re.search(r"\$readmem[hb]\b", code_only):
                unguarded_readmem.append(f"{rel}:{ln}: {line.strip()}")

if unguarded_readmem:
    print("ERROR: unguarded $readmemh/$readmemb in filelists/synth.f:", file=sys.stderr)
    for item in unguarded_readmem:
        print("  " + item, file=sys.stderr)
    sys.exit(1)

print(f"filelists/synth.f audit: PASS ({len(synth_files)} pure-synth RTL files, 0 behavioral models, 0 unguarded $readmemh).")
PY

# 2. Preprocessor strip check under default product config + -DSYNTHESIS
if module is-avail verilator 2>/dev/null || command -v verilator >/dev/null 2>&1; then
    module load verilator 2>/dev/null || true
    if command -v verilator >/dev/null 2>&1; then
        verilator -E -P -DSYNTHESIS \
            -I"${ROOT_DIR}/rtl/include" \
            -I"${ROOT_DIR}/rtl/cpu" \
            -I"${ROOT_DIR}/rtl/axi" \
            -I"${ROOT_DIR}/rtl/cache" \
            -I"${ROOT_DIR}/rtl/perips" \
            -I"${ROOT_DIR}/rtl/clock" \
            "${ROOT_DIR}"/rtl/clock/*.v \
            "${ROOT_DIR}"/rtl/cpu/*.v \
            "${ROOT_DIR}"/rtl/axi/*.v \
            "${ROOT_DIR}"/rtl/cache/*.v \
            "${ROOT_DIR}"/rtl/io/*.v \
            "${ROOT_DIR}"/rtl/perips/*.v \
    "${ROOT_DIR}"/rtl/perips/eth_mac/*.v \
            "${ROOT_DIR}"/rtl/perips/eth_mac/*.v \
            "${ROOT_DIR}"/rtl/soc_*.v \
            "${ROOT_DIR}"/rtl/mips_soc*.v > preproc_product.v
        if grep -n -E 'DCACHE_ARRAY_TRACE|L1NB |DIRECT_JAL|BRLIKELY|ROBF |EXCEPTION TAKEN' preproc_product.v; then
            echo "ERROR: debug trace strings leaked into preprocessed product RTL" >&2
            exit 1
        fi
        echo "RTL product macro strip check: PASS (0 debug trace artifacts under default + -DSYNTHESIS)"
    fi
fi

# 2. VCS lint compile check on soc_top (default product/RTL config)
vcs -full64 -sverilog +lint=TFIPC-L -timescale=1ns/1ps \
    +incdir+"${ROOT_DIR}/rtl/include" \
    +incdir+"${ROOT_DIR}/rtl/cpu" \
    +incdir+"${ROOT_DIR}/rtl/axi" \
    +incdir+"${ROOT_DIR}/rtl/cache" \
    +incdir+"${ROOT_DIR}/rtl/perips" \
    +incdir+"${ROOT_DIR}/rtl/clock" \
    "${ROOT_DIR}"/rtl/clock/*.v \
    "${ROOT_DIR}"/rtl/cpu/*.v \
    "${ROOT_DIR}"/rtl/axi/*.v \
    "${ROOT_DIR}"/rtl/cache/*.v \
    "${ROOT_DIR}"/rtl/perips/*.v \
    "${ROOT_DIR}"/rtl/perips/eth_mac/*.v \
    "${ROOT_DIR}"/rtl/soc_fabric.v \
    "${ROOT_DIR}"/rtl/soc_core_subsystem.v \
    "${ROOT_DIR}"/rtl/soc_memory_subsystem.v \
    "${ROOT_DIR}"/rtl/soc_peripheral_subsystem.v \
    "${ROOT_DIR}"/rtl/soc_debug_subsystem.v \
    "${ROOT_DIR}"/rtl/mips_soc_impl.v \
    "${ROOT_DIR}"/rtl/mips_soc.v \
    "${ROOT_DIR}"/rtl/soc_top.v \
    -top soc_top -l lint_compile.log

tfipc_count=$(grep -c 'Warning-\[TFIPC\]' lint_compile.log || true)
echo "RTL lint hygiene audit (soc_top): PASS (soc_top compiled cleanly, TFIPC warnings=${tfipc_count})"

# 3. VCS lint compile check on pure-synthesizable soc_chip_top via filelists/synth.f
mkdir -p "${RUN_DIR}/chip_top"
(
    cd "${ROOT_DIR}"
    vcs -full64 -sverilog +lint=TFIPC-L -timescale=1ns/1ps \
        +define+SYNTHESIS +define+SOC_USE_COMMERCIAL_DDR4_IP \
        -f filelists/synth.f \
        -top soc_chip_top \
        -Mdir="${RUN_DIR}/chip_top/csrc" \
        -o "${RUN_DIR}/chip_top/simv" \
        -l "${RUN_DIR}/chip_top/lint_compile.log"
)
chip_tfipc=$(grep -c 'Warning-\[TFIPC\]' "${RUN_DIR}/chip_top/lint_compile.log" || true)
if [ "${chip_tfipc}" -ne 0 ]; then
    echo "ERROR: soc_chip_top has ${chip_tfipc} TFIPC warnings" >&2
    exit 1
fi
echo "RTL lint hygiene audit (soc_chip_top + synth.f): PASS (TFIPC warnings=0)"
