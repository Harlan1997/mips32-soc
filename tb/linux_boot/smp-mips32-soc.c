// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * Dual-core SMP platform ops for mips32-soc gateway (apb_smp_ctrl @ 0x4000_D800)
 * Register map (matching rtl/perips/apb_smp_ctrl.v):
 *   0x00: CORE1_BOOT_ADDR  (Core 1 entry PC)
 *   0x04: CORE1_BOOT_ARG   (Core 1 kernel $gp / thread_info)
 *   0x08: CORE1_CTRL       (bit 0 = core1_release, bit 1 = core1_soft_reset)
 *   0x10: IPI_C0_SET       (W1S Core 0 IPI -> VIC source 8)
 *   0x14: IPI_C0_CLR       (W1C Core 0 IPI)
 *   0x18: IPI_C0_STATUS    (RO  Core 0 IPI pending)
 *   0x20: IPI_C1_SET       (W1S Core 1 IPI -> Core 1 CPU IP3)
 *   0x24: IPI_C1_CLR       (W1C Core 1 IPI)
 *   0x28: IPI_C1_STATUS    (RO  Core 1 IPI pending)
 *   0x30: MBOX_C0_TO_C1    (Core 1 kernel $sp / __KSTK_TOS)
 *   0x34: MBOX_C1_TO_C0
 */
#include <linux/cpumask.h>
#include <linux/init.h>
#include <linux/interrupt.h>
#include <linux/io.h>
#include <linux/of.h>
#include <linux/of_address.h>
#include <linux/of_irq.h>
#include <linux/sched/task_stack.h>
#include <linux/smp.h>
#include <asm/mipsregs.h>
#include <asm/ptrace.h>
#include <asm/smp-ops.h>

#define SMP_REG_CORE1_BOOT_ADDR  0x00
#define SMP_REG_CORE1_BOOT_ARG   0x04
#define SMP_REG_CORE1_CTRL       0x08
#define SMP_REG_IPI_C0_SET       0x10
#define SMP_REG_IPI_C0_CLR       0x14
#define SMP_REG_IPI_C0_STATUS    0x18
#define SMP_REG_IPI_C1_SET       0x20
#define SMP_REG_IPI_C1_CLR       0x24
#define SMP_REG_IPI_C1_STATUS    0x28
#define SMP_REG_MBOX_C0_TO_C1    0x30
#define SMP_REG_MBOX_C1_TO_C0    0x34

static void __iomem *smp_ctrl_base;
static int ipi_irq_c0;
static int ipi_irq_c1;

static irqreturn_t mips32_soc_ipi_isr(int irq, void *dev_id)
{
	int cpu = smp_processor_id();
	u32 status_off = (cpu == 0) ? SMP_REG_IPI_C0_STATUS : SMP_REG_IPI_C1_STATUS;
	u32 clr_off    = (cpu == 0) ? SMP_REG_IPI_C0_CLR    : SMP_REG_IPI_C1_CLR;
	u32 pending;

	if (!smp_ctrl_base)
		return IRQ_NONE;

	pending = readl(smp_ctrl_base + status_off);
	if (!pending)
		return IRQ_NONE;

	writel(pending, smp_ctrl_base + clr_off);

	if (pending & SMP_RESCHEDULE_YOURSELF)
		scheduler_ipi();
	if (pending & SMP_CALL_FUNCTION)
		generic_smp_call_function_interrupt();

	return IRQ_HANDLED;
}

static void mips32_soc_send_ipi_single(int cpu, unsigned int action)
{
	if (!smp_ctrl_base)
		return;
	if (cpu == 0)
		writel(action & 0xff, smp_ctrl_base + SMP_REG_IPI_C0_SET);
	else if (cpu == 1)
		writel(action & 0xff, smp_ctrl_base + SMP_REG_IPI_C1_SET);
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

	/* Pass Core 1 kernel stack ($sp) in MBOX_C0_TO_C1 (0x30) and
	 * thread_info ($gp) in CORE1_BOOT_ARG (0x04), then release via
	 * CORE1_CTRL (0x08) bit 0. */
	writel((u32)__KSTK_TOS(idle), smp_ctrl_base + SMP_REG_MBOX_C0_TO_C1);
	writel((u32)(unsigned long)task_thread_info(idle), smp_ctrl_base + SMP_REG_CORE1_BOOT_ARG);
	writel((u32)(unsigned long)&smp_bootstrap, smp_ctrl_base + SMP_REG_CORE1_BOOT_ADDR);
	wmb();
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
		ipi_irq_c0 = of_irq_get_byname(np, "ipi-c0");
		ipi_irq_c1 = of_irq_get_byname(np, "ipi-c1");
		of_node_put(np);
	}
	if (!smp_ctrl_base)
		smp_ctrl_base = ioremap(0x4000d800, 0x100);

	if (ipi_irq_c0 > 0 &&
	    request_irq(ipi_irq_c0, mips32_soc_ipi_isr, IRQF_PERCPU | IRQF_NO_THREAD,
			"mips32-soc-ipi-c0", NULL))
		pr_err("mips32-soc: failed to request Core 0 IPI irq %d\n", ipi_irq_c0);

	if (ipi_irq_c1 > 0 &&
	    request_irq(ipi_irq_c1, mips32_soc_ipi_isr, IRQF_PERCPU | IRQF_NO_THREAD,
			"mips32-soc-ipi-c1", NULL))
		pr_err("mips32-soc: failed to request Core 1 IPI irq %d\n", ipi_irq_c1);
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
