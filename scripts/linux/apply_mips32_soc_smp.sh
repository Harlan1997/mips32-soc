#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd)
LINUX_SOURCE_DIR=${LINUX_SOURCE_DIR:-"${ROOT_DIR}/third_party/linux"}
SMP_SRC="${ROOT_DIR}/tb/linux_boot/smp-mips32-soc.c"

test -f "${LINUX_SOURCE_DIR}/arch/mips/generic/Makefile"
test -f "${LINUX_SOURCE_DIR}/arch/mips/generic/init.c"
test -f "${SMP_SRC}"

install -m 0644 "${SMP_SRC}" \
    "${LINUX_SOURCE_DIR}/arch/mips/generic/smp-mips32-soc.c"

if ! grep -q 'smp-mips32-soc\.o' "${LINUX_SOURCE_DIR}/arch/mips/generic/Makefile"; then
    printf '\nobj-$(CONFIG_SMP) += smp-mips32-soc.o\n' >> "${LINUX_SOURCE_DIR}/arch/mips/generic/Makefile"
fi

if ! grep -q 'register_mips32_soc_smp_ops' "${LINUX_SOURCE_DIR}/arch/mips/generic/init.c"; then
    python3 - "${LINUX_SOURCE_DIR}/arch/mips/generic/init.c" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
txt = p.read_text()
decl = "\n#ifdef CONFIG_SMP\nextern int register_mips32_soc_smp_ops(void);\n#else\nstatic inline int register_mips32_soc_smp_ops(void) { return -ENODEV; }\n#endif\n"
target = "\tregister_up_smp_ops();"
replacement = "\tif (!register_mips32_soc_smp_ops())\n\t\treturn;\n\n\tregister_up_smp_ops();"
assert target in txt, "register_up_smp_ops not found"
txt = txt.replace("void __init device_tree_init(void)", decl + "\nvoid __init device_tree_init(void)", 1)
txt = txt.replace(target, replacement, 1)
p.write_text(txt)
PY
fi

# Skip generic IPI irqdomain allocation when custom plat_smp_ops provides its
# own send_ipi_single/send_ipi_mask (apb_smp_ctrl on mips32-soc).
if ! grep -q 'mp_ops->send_ipi_single != mips_smp_send_ipi_single' "${LINUX_SOURCE_DIR}/arch/mips/kernel/smp.c"; then
    python3 - "${LINUX_SOURCE_DIR}/arch/mips/kernel/smp.c" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
txt = p.read_text()
target = "\tif (num_possible_cpus() == 1)\n\t\treturn 0;"
replacement = "\tif (num_possible_cpus() == 1 ||\n\t    (mp_ops && mp_ops->send_ipi_single != mips_smp_send_ipi_single))\n\t\treturn 0;"
assert target in txt, "mips_smp_ipi_init guard not found"
txt = txt.replace(target, replacement, 1)
p.write_text(txt)
PY
fi
