/*
 * Dual-Core SMP Differential Verification Firmware (RTL vs QEMU -smp 2)
 *
 * Exercises both Core 0 and Core 1 simultaneously on real Dual-Core MESI RTL
 * and QEMU mips32-soc-ref (-smp 2) so per-core retired instructions and all
 * 32 GPRs are strictly compared instruction-by-instruction:
 *   1. EBase.CPUNum dispatch (Core 0 = 0, Core 1 = 1)
 *   2. apb_smp_ctrl (0x4000_D800) bidirectional IPI + CP0.Cause.IP[3] + Mailbox
 *   3. Shared cached memory MESI M->S dirty intervention & S->M upgrade (16 lines)
 *   4. Concurrent dual-core ALU/MDU/memory workload + checksum cross-check
 *   5. LL/SC atomic read-modify-write on shared word across both cores
 */

#include <stdint.h>
#include "print.h"
#include "soc_addr.h"

#define U32(addr) (*(volatile uint32_t *)(addr))

/* apb_smp_ctrl (0x4000_D800) */
#define SMP_BASE        0x4000D800u
#define SMP_IPI_C0_SET  U32(SMP_BASE + 0x10u)
#define SMP_IPI_C0_CLR  U32(SMP_BASE + 0x14u)
#define SMP_IPI_C0_STAT U32(SMP_BASE + 0x18u)
#define SMP_IPI_C1_SET  U32(SMP_BASE + 0x20u)
#define SMP_IPI_C1_CLR  U32(SMP_BASE + 0x24u)
#define SMP_IPI_C1_STAT U32(SMP_BASE + 0x28u)
#define SMP_MBOX_0_TO_1 U32(SMP_BASE + 0x30u)
#define SMP_MBOX_1_TO_0 U32(SMP_BASE + 0x34u)

/* Shared cached buffer (16 cache lines = 128 words at 0x0000_6000) */
#define SHARED_WORDS    128u
#define SHARED_BUF      ((volatile uint32_t *)0x00006000u)
#define ATOMIC_WORD     ((volatile uint32_t *)0x00006400u)

/* Disjoint per-core scratch buffers for concurrent compute */
#define SCRATCH_C0      ((volatile uint32_t *)0x00007000u)
#define SCRATCH_C1      ((volatile uint32_t *)0x00007400u)

static inline void sync_barrier(void)
{
    __asm__ volatile("sync" ::: "memory");
}

static inline uint32_t read_cause(void)
{
    uint32_t v;
    __asm__ volatile("mfc0 %0, $13, 0" : "=r"(v));
    return v;
}

static uint32_t __attribute__((noinline)) ll_sc_add(volatile uint32_t *addr, uint32_t delta)
{
    uint32_t oldv, tmp;
    do {
        __asm__ volatile("ll %0, 0(%1)" : "=r"(oldv) : "r"(addr) : "memory");
        tmp = oldv + delta;
        __asm__ volatile("sc %0, 0(%1)" : "+r"(tmp) : "r"(addr) : "memory");
    } while (tmp == 0u);
    return oldv + delta;
}

static uint32_t __attribute__((noinline)) compute_mix(volatile uint32_t *buf, uint32_t seed, uint32_t n)
{
    uint32_t acc = seed;
    uint32_t i;
    for (i = 0u; i < n; ++i) {
        uint32_t x = (acc ^ (i * 0x9E3779B1u)) + 0x7F4A7C15u;
        x = (x << 7) | (x >> 25);
        x *= 0x45D9F3Bu;
        buf[i] = x;
        acc ^= x + (i << 3);
    }
    return acc;
}

static void fail(uint32_t code)
{
    print_str("DUAL_CORE_SMP_DIFF_FAIL code=");
    print_hex(code);
    print_str("\n");
    *MAILBOX_EXIT = 0xDEADDEADu;
    while (1) { }
}

/* ---------------- CORE 1 ---------------- */
void core1_main(void)
{
    uint32_t i, cause, msg, c1_hash, aval;

    /* 1. Wait for Core 0 IPI bit 0 */
    while ((SMP_IPI_C1_STAT & 1u) == 0u) { }
    cause = read_cause();
    if ((cause & 0x0800u) == 0u) {
        fail(0x101u); /* IP[3] must be asserted */
    }
    msg = SMP_MBOX_0_TO_1;
    if (msg != 0xCAFE1234u) {
        fail(0x102u);
    }
    SMP_IPI_C1_CLR = 1u;

    /* 2. Read Core 0 dirty MESI lines, transform in-place (S->M upgrade) */
    for (i = 0u; i < SHARED_WORDS; ++i) {
        uint32_t v = SHARED_BUF[i];
        if (v != (0xA5000000u | (i * 17u))) {
            fail(0x103u);
        }
        SHARED_BUF[i] = (v ^ 0x5A5A5A5Au) + (i * 3u);
    }
    sync_barrier();

    /* 3. Notify Core 0 via mailbox + IPI bit 0 */
    SMP_MBOX_1_TO_0 = 0xBEEF5678u;
    SMP_IPI_C0_SET  = 1u;

    /* 4. Wait for Phase 2 (concurrent compute) */
    while ((SMP_IPI_C1_STAT & 2u) == 0u) { }
    SMP_IPI_C1_CLR = 2u;

    c1_hash = compute_mix(SCRATCH_C1, 0x13579BDFu, 64u);
    sync_barrier();

    SMP_MBOX_1_TO_0 = c1_hash;
    SMP_IPI_C0_SET  = 2u;

    /* 5. Wait for Phase 3 (LL/SC atomic add on shared word) */
    while ((SMP_IPI_C1_STAT & 4u) == 0u) { }
    SMP_IPI_C1_CLR = 4u;

    aval = ll_sc_add(ATOMIC_WORD, 0x00010000u);
    sync_barrier();

    SMP_MBOX_1_TO_0 = aval;
    SMP_IPI_C0_SET  = 4u;

    /* Done: spin cleanly until Core 0 triggers mailbox_exit */
    while (1) { }
}

/* ---------------- CORE 0 ---------------- */
void core0_main(void)
{
    uint32_t i, cause, reply, c0_hash, c1_hash, aval;

    /* 1. Initialize shared cached lines (Core 0 holds M state) */
    for (i = 0u; i < SHARED_WORDS; ++i) {
        SHARED_BUF[i] = 0xA5000000u | (i * 17u);
    }
    *ATOMIC_WORD = 0x00001000u;
    sync_barrier();

    /* Send mailbox + IPI bit 0 to Core 1 */
    SMP_MBOX_0_TO_1 = 0xCAFE1234u;
    SMP_IPI_C1_SET  = 1u;

    /* Wait for Core 1 reply on IPI bit 0 */
    while ((SMP_IPI_C0_STAT & 1u) == 0u) { }
    reply = SMP_MBOX_1_TO_0;
    if (reply != 0xBEEF5678u) {
        fail(0x202u);
    }
    SMP_IPI_C0_CLR = 1u;

    /* Verify Core 1 transformed shared lines (MESI M->S intervention back to Core 0) */
    for (i = 0u; i < SHARED_WORDS; ++i) {
        uint32_t exp = ((0xA5000000u | (i * 17u)) ^ 0x5A5A5A5Au) + (i * 3u);
        if (SHARED_BUF[i] != exp) {
            fail(0x203u);
        }
    }

    /* 2. Concurrent dual-core compute */
    SMP_IPI_C1_SET = 2u;
    c0_hash = compute_mix(SCRATCH_C0, 0x2468ACE0u, 64u);
    while ((SMP_IPI_C0_STAT & 2u) == 0u) { }
    c1_hash = SMP_MBOX_1_TO_0;
    SMP_IPI_C0_CLR = 2u;

    /* 3. LL/SC atomic add on Core 0 then Core 1 */
    aval = ll_sc_add(ATOMIC_WORD, 0x00000042u);
    if (aval != 0x00001042u) {
        fail(0x204u);
    }
    sync_barrier();
    SMP_IPI_C1_SET = 4u;
    while ((SMP_IPI_C0_STAT & 4u) == 0u) { }
    reply = SMP_MBOX_1_TO_0;
    SMP_IPI_C0_CLR = 4u;
    if (reply != 0x00011042u || *ATOMIC_WORD != 0x00011042u) {
        fail(0x205u);
    }

    print_str("DUAL_CORE_SMP_DIFF_HASH c0=");
    print_hex(c0_hash);
    print_str(" c1=");
    print_hex(c1_hash);
    print_str(" atomic=");
    print_hex(*ATOMIC_WORD);
    print_str("\nDUAL_CORE_SMP_DIFF_PASS\n");
    mailbox_exit();
}

/* Race-free dual-core stack split via EBase.CPUNum */
__asm__(
    ".section .text\n\t"
    ".globl main\n\t"
    ".set noreorder\n\t"
    "main:\n\t"
    "mfc0  $t0, $15, 1\n\t"
    "andi  $t0, $t0, 0x03ff\n\t"
    "bnez  $t0, 1f\n\t"
    "nop\n\t"
    "lui   $sp, 0x0000\n\t"
    "ori   $sp, $sp, 0xF800\n\t"
    "j     core0_main\n\t"
    "nop\n\t"
    "1:\n\t"
    "lui   $sp, 0x0000\n\t"
    "ori   $sp, $sp, 0xE800\n\t"
    "j     core1_main\n\t"
    "nop\n\t"
    ".set reorder\n\t"
);
