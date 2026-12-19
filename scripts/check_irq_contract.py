#!/usr/bin/env python3
"""Audit the CPU/PIC/UART interrupt mapping shared by RTL and QEMU."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
rtl = (ROOT / "rtl/soc_peripheral_subsystem.v").read_text()
qemu = (ROOT / "scripts/qemu/mips32_soc_ref.c").read_text()
dts_paths = (
    ROOT / "tb/linux_boot/mips32_soc_ref.dts",
    ROOT / "tb/linux_boot/mips32_soc_ref_rtl.dts",
)

errors = []


def extract_function(text, name):
    """Return one C function body without being confused by nested blocks."""
    match = re.search(rf'\b{re.escape(name)}\s*\([^;]*\)\s*\{{', text, re.S)
    if not match:
        return None
    open_brace = text.find("{", match.start(), match.end())
    depth = 0
    for index in range(open_brace, len(text)):
        if text[index] == "{":
            depth += 1
        elif text[index] == "}":
            depth -= 1
            if depth == 0:
                return text[match.start():index + 1]
    return None

expected_low6 = [
    "ddr4_ecc_irq",
    "qspi_irq",
    "dma_int",
    "timer_int",
    "uart_tx_int",
    "uart_rx_int",
]
irq_source_defs = re.findall(r'irq_sources\s*=\s*\{([^}]+)\}', rtl)
if not irq_source_defs:
    errors.append("RTL irq_sources assignment is missing")
else:
    for raw_def in irq_source_defs:
        parts = [item.strip() for item in raw_def.split(",") if item.strip()]
        if parts[-6:] != expected_low6:
            errors.append(f"RTL VIC source ordering does not match source 0..5 contract: {parts[-6:]}")
        width = 0
        width_ok = True
        for item in parts:
            zero_match = re.fullmatch(r"(\d+)'d0", item)
            if zero_match:
                width += int(zero_match.group(1))
            elif re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", item):
                width += 1
            else:
                width_ok = False
        if not width_ok or width != 32:
            errors.append(f"RTL irq_sources concat does not total 32 explicit bits: {raw_def.strip()}")
if not re.search(r'\.ext_int\s*\(\{5\'d0,\s*cpu_int\}\)',
                 (ROOT / "rtl/soc_core_subsystem.v").read_text()):
    errors.append("RTL VIC aggregate is not connected to CPU ext_int[0]/IP2")

uart_fn = extract_function(qemu, "soc_ref_uart_update_irq")
if not uart_fn:
    errors.append("QEMU UART IRQ update function is missing")
else:
    body = uart_fn
    if "pic_raw |= 1U << 1" not in body or "pic_raw &= ~(1U << 1)" not in body:
        errors.append("QEMU UART does not drive mirrored VIC source 1")
    if "env->irq[4]" in body:
        errors.append("QEMU UART still directly drives CPU IP4")
if not re.search(r'qemu_set_irq\(s->cpu->env\.irq\[2\]', qemu):
    errors.append("QEMU VIC aggregate is not connected to CPU IP2")

for path in dts_paths:
    text = path.read_text()
    vic = re.search(r'(?s)vic: interrupt-controller@40004000\s*\{.*?\n\s*\};', text)
    if not vic or not re.search(r'\binterrupt-parent\s*=\s*<&cpuintc>\s*;', vic.group(0)):
        errors.append(f"{path.relative_to(ROOT)} VIC is not parented by the CPU interrupt controller")
    if not vic or not re.search(r'\binterrupts\s*=\s*<2>\s*;', vic.group(0)):
        errors.append(f"{path.relative_to(ROOT)} VIC does not declare CPU IP2")
    uart = re.search(r'(?s)uart0: serial@40000000\s*\{.*?\n\s*\};', text)
    if not uart or not re.search(r'\binterrupt-parent\s*=\s*<&vic>\s*;', uart.group(0)):
        errors.append(f"{path.relative_to(ROOT)} UART is not a child of the VIC")
    if not uart or not re.search(r'\binterrupts\s*=\s*<1>\s*;', uart.group(0)):
        errors.append(f"{path.relative_to(ROOT)} UART does not declare VIC source 1")

if not all(token in qemu for token in (
    "static bool soc_ref_linux_guest;",
    "static bool soc_ref_get_linux_guest",
    "static void soc_ref_set_linux_guest",
)):
    errors.append("QEMU Linux guest compatibility property is missing")
if "env->irq[4]" in qemu:
    errors.append("QEMU still contains a direct CPU IP4 UART path")

if errors:
    for error in errors:
        print(f"IRQ_CONTRACT_AUDIT_FAIL {error}", file=sys.stderr)
    sys.exit(1)

print("IRQ_CONTRACT_AUDIT_PASS uart_vic_source=1 cpu_ip=2")
