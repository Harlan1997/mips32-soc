// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * Dual-core SMP platform ops for mips32-soc gateway (apb_smp_ctrl @ 0x4000_D800)
 */
#include <linux/cpumask.h>
#include <linux/init.h>
#include <linux/io.h>
#include <linux/of.h>
#include <linux/of_address.h>
#include <linux/sched/task_stack.h>
#include <linux/smp.h>
#include <asm/mipsregs.h>
#include <asm/ptrace.h>
#include <asm/smp-ops.h>

#define SMP_REG_CORE1_BOOT_ADDR  0x00
#define SMP_REG_CORE1_CTRL       0x04
#define SMP_REG_IPI_C0_SET       0x10
#define SMP_REG_IPI_C0_CLR       0x14
#define SMP_REG_IPI_C0_STATUS    0x18
#define SMP_REG_IPI_C1_SET       0x20
#define SMP_REG_IPI_C1_CLR       0x24
#define SMP_REG_IPI_C1_STATUS    0x28
#define SMP_REG_MBOX_C0_TO_C1    0x30
#define SMP_REG_MBOX_C1_TO_C0    0x34

static void __iomem *smp_ctrl_base;
unsigned long mips32_soc_secondary_sp;
unsigned long mips32_soc_secondary_gp;

static void mips32_soc_send_ipi_single(int cpu, unsigned int action)
{
	if (!smp_ctrl_base)
		return;
	if (cpu == 0)
		writel(action & 0x3, smp_ctrl_base + SMP_REG_IPI_C0_SET);
	else if (cpu == 1)
		writel(action & 0x3, smp_ctrl_base + SMP_REG_IPI_C1_SET);
}

static void mips32_soc_send_ipi_mask(const struct cpumask *mask, unsigned int action)
{
	unsigned int cpu;

	for_each_cpu(cpu, mask)
		mips32_soc_send_ipi_single(cpu, action);
}

static void mips32_soc_init_secondary(void)
{
	change_c0_status(ST0_IM, STATUSF_IP2 | STATUSF_IP3 | STATUSF_IP7);
}

static void mips32_soc_smp_finish(void)
{
	write_c0_compare(read_c0_count() + 10000);
	local_irq_enable();
}

static int mips32_soc_boot_secondary(int cpu, struct task_struct *idle)
{
	if (cpu != 1 || !smp_ctrl_base)
		return -EINVAL;

	mips32_soc_secondary_sp = __KSTK_TOS(idle);
	mips32_soc_secondary_gp = (unsigned long)task_thread_info(idle);
	wmb();

	writel((u32)(unsigned long)&smp_bootstrap, smp_ctrl_base + SMP_REG_CORE1_BOOT_ADDR);
	writel(0x1, smp_ctrl_base + SMP_REG_CORE1_CTRL);
	return 0;
}

static void __init mips32_soc_smp_setup(void)
{
	init_cpu_possible(cpumask_of(0));
	init_cpu_present(cpumask_of(0));
	set_cpu_possible(1, true);
	set_cpu_present(1, true);
	pr_info("mips32-soc: registered dual-core SMP ops (apb_smp_ctrl)\n");
}

static void __init mips32_soc_prepare_cpus(unsigned int max_cpus)
{
	struct device_node *np;

	np = of_find_compatible_node(NULL, NULL, "harlan,mips32-soc-smp");
	if (np) {
		smp_ctrl_base = of_iomap(np, 0);
		of_node_put(np);
	}
	if (!smp_ctrl_base)
		smp_ctrl_base = ioremap(0x4000d800, 0x100);
}

static const struct plat_smp_ops mips32_soc_smp_ops = {
	.send_ipi_single = mips32_soc_send_ipi_single,
	.send_ipi_mask   = mips32_soc_send_ipi_mask,
	.init_secondary  = mips32_soc_init_secondary,
	.smp_finish      = mips32_soc_smp_finish,
	.boot_secondary  = mips32_soc_boot_secondary,
	.smp_setup       = mips32_soc_smp_setup,
	.prepare_cpus    = mips32_soc_prepare_cpus,
};

int __init register_mips32_soc_smp_ops(void)
{
	struct device_node *np;

	np = of_find_compatible_node(NULL, NULL, "harlan,mips32-soc-smp");
	if (!np)
		return -ENODEV;
	of_node_put(np);

	register_smp_ops(&mips32_soc_smp_ops);
	return 0;
}
