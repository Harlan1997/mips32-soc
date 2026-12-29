/* =============================================================================
 * Workload 02: Dual-Core CPU / MDU / MIPS32r2 / BPU / Exceptions / MMU / WAIT+IRQ
 * Exercises BOTH Core 0 and Core 1 so core1 coverage & all reachable CPU SVAs hit.
 * ============================================================================= */
#include "sku_common.h"

#define EXC_COUNT_C0    REG32(0xA000DC00u)
#define EXC_LAST_CAUSE0 REG32(0xA000DC04u)
#define EXC_COUNT_C1    REG32(0xA000DC08u)
#define EXC_LAST_CAUSE1 REG32(0xA000DC0Cu)
#define TLB_CNT_C0      REG32(0xA000DC10u)
#define TLB_CNT_C1      REG32(0xA000DC14u)
#define C1_DONE_FLAG    REG32(0xA000DC20u)
#define C1_RESULT_WORD  REG32(0xA000DC24u)

extern void gen_exc_handler_c0(void);
extern void tlb_refill_handler_c0(void);
extern void gen_exc_handler_c1(void);
extern void tlb_refill_handler_c1(void);

static uint32_t run_mdu_and_isa_suite(void) {
    uint32_t acc = 0;
    int32_t a = -1234567, b = 76543, r1, r2;
    uint32_t ua = 0xFEDCBA98u, ub = 0x01234567u;
    uint32_t hi, lo;

    /* MULT, MULTU, MADD, MADDU, MSUB, MSUBU, MUL, DIV, DIVU, DIV-by-0 */
    __asm__ __volatile__(
        "mtlo %2\n\tmthi %3\n\t"
        "mult %4, %5\n\t"
        "madd %4, %5\n\t"
        "msub %5, %4\n\t"
        "multu %6, %7\n\t"
        "maddu %6, %7\n\t"
        "msubu %7, %6\n\t"
        "mflo %0\n\tmfhi %1\n\t"
        : "=r"(lo), "=r"(hi)
        : "r"(0x11112222u), "r"(0x33334444u), "r"(a), "r"(b), "r"(ua), "r"(ub)
    );
    acc ^= lo ^ hi;

    __asm__ __volatile__(
        "div  %2, %3\n\tmflo %0\n\tmfhi %1\n\t"
        : "=r"(r1), "=r"(r2) : "r"(a), "r"(b)
    );
    acc ^= (uint32_t)r1 ^ (uint32_t)r2;

    __asm__ __volatile__(
        "divu %2, %3\n\tmflo %0\n\tmfhi %1\n\t"
        : "=r"(lo), "=r"(hi) : "r"(ua), "r"(ub)
    );
    acc ^= lo ^ hi;

    /* Signed INT_MIN / -1 and divide by zero */
    __asm__ __volatile__(
        "div  %2, %3\n\tmflo %0\n\tmfhi %1\n\t"
        : "=r"(r1), "=r"(r2) : "r"(0x80000000), "r"(-1)
    );
    acc ^= (uint32_t)r1;
    __asm__ __volatile__(
        "divu %2, $zero\n\tmflo %0\n\tmfhi %1\n\t"
        : "=r"(lo), "=r"(hi) : "r"(12345u)
    );

    /* MIPS32r2 MUL/CLO/CLZ/SEB/SEH/WSBH/ROTR/ROTRV/EXT/INS/MOVN/MOVZ */
    __asm__ __volatile__(
        ".set push\n\t.set arch=mips32r2\n\t"
        "mul  $t0, %1, %2\n\t"
        "clz  $t1, %1\n\t"
        "clo  $t2, %2\n\t"
        "seb  $t3, %1\n\t"
        "seh  $t4, %2\n\t"
        "wsbh $t5, %1\n\t"
        "rotr $t6, %1, 7\n\t"
        "rotrv $t7, %2, $t1\n\t"
        "ext  $t8, %1, 4, 12\n\t"
        "ins  $t8, %2, 16, 8\n\t"
        "movn $t0, $t8, $t1\n\t"
        "movz $t0, $t7, $zero\n\t"
        "xor  %0, $t0, $t2\n\t"
        "xor  %0, %0, $t3\n\t"
        "xor  %0, %0, $t4\n\t"
        "xor  %0, %0, $t5\n\t"
        "xor  %0, %0, $t6\n\t"
        ".set pop\n\t"
        : "=r"(lo) : "r"(ua), "r"(0xFF0081ABu)
        : "t0","t1","t2","t3","t4","t5","t6","t7","t8"
    );
    acc ^= lo;

    /* Unaligned & subword loads/stores in uncached SRAM scratch 0xA000_D000 */
    volatile uint8_t *buf = (volatile uint8_t *)0xA000D000u;
    REG32(0xA000D000u) = 0x11223344u;
    REG32(0xA000D004u) = 0x55667788u;
    buf[1] = 0xAAu;
    *(volatile uint16_t *)(buf + 2) = 0xBEEFu;
    acc ^= (uint32_t)(int8_t)buf[1] ^ (uint32_t)buf[1] ^ (uint32_t)(int16_t)(*(volatile uint16_t *)(buf + 2));
    __asm__ __volatile__(
        "lwl $t0, 1(%1)\n\tlwr $t0, 4(%1)\n\t"
        "swl $t0, 9(%1)\n\tswr $t0, 12(%1)\n\t"
        "xor %0, %0, $t0\n\t"
        : "+r"(acc) : "r"(buf) : "t0", "memory"
    );
    return acc;
}

static uint32_t run_bpu_branch_likely_ras(uint32_t depth) {
    uint32_t r = 0;
    if (depth > 0u) {
        r = depth + run_bpu_branch_likely_ras(depth - 1u);
    }
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "li    $t0, 1\n\t"
        "beql  $t0, $zero, 1f\n\t"
        "addiu %0, %0, 99\n\t"   /* annulled */
        "bnel  $t0, $zero, 2f\n\t"
        "addiu %0, %0, 3\n\t"    /* executed */
        "1: nop\n\t"
        "2:\n\t"
        "bgezl $t0, 3f\n\t"
        "addiu %0, %0, 5\n\t"
        "3:\n\t"
        "bltzl $t0, 4f\n\t"
        "addiu %0, %0, 77\n\t"
        "4:\n\t"
        "bgtzl $t0, 5f\n\t"
        "addiu %0, %0, 7\n\t"
        "5:\n\t"
        "blezl $t0, 6f\n\t"
        "addiu %0, %0, 55\n\t"
        "6:\n\t"
        ".set reorder\n\t"
        : "+r"(r) : : "t0"
    );
    return r;
}

static void run_mmu_and_irq_self_test(int is_core1) {
    volatile uint32_t *va_inv = (volatile uint32_t *)0x00100000u;
    volatile uint32_t *va_ref = (volatile uint32_t *)0x00200000u;
    uint32_t cnt;

    /* 1. Install invalid TLB entry 10 (V=0, D=0) -> trigger TLBL Invalid, handler fixes V=1,D=1 */
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "addiu $t0, $zero, 10\n\t"
        "mtc0  $t0, $0\n\t"
        "lui   $t0, 0x0010\n\t"
        "mtc0  $t0, $10\n\t"     /* EntryHi VA=0x0010_0000 ASID=0 */
        "mtc0  $zero, $2\n\t"    /* V=0, D=0 */
        "mtc0  $zero, $3\n\t"
        "mtc0  $zero, $5\n\t"    /* PageMask=4KB */
        "nop\n\tnop\n\ttlbwi\n\tnop\n\tnop\n\t"
        /* Probe & read back */
        "tlbp\n\tnop\n\ttlbr\n\tnop\n\t"
        ".set reorder\n\t"
        : : : "t0"
    );
    /* Write to va_inv triggers TLBS/Invalid -> handler repairs entry 10 -> retries cleanly */
    *va_inv = is_core1 ? 0xC1C155AAu : 0xC0C0AA55u;
    if (*va_inv != (is_core1 ? 0xC1C155AAu : 0xC0C0AA55u)) {
        fail_halt(is_core1 ? "C1_TLB_INV" : "C0_TLB_INV", *va_inv, 0xC0C0AA55u);
    }

    /* 2. Install entry 10 valid=1, dirty=0 -> write triggers TLB Mod (ExcCode=1) */
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "addiu $t0, $zero, 10\n\t"
        "mtc0  $t0, $0\n\t"
        "lui   $t0, 0x0010\n\t"
        "mtc0  $t0, $10\n\t"
        "addiu $t0, $zero, 0x02D3\n\t" /* PFN 0xB, C=2, D=0, V=1, G=1 */
        "mtc0  $t0, $2\n\t"
        "addiu $t0, $zero, 0x0313\n\t"
        "mtc0  $t0, $3\n\t"
        "nop\n\tnop\n\ttlbwi\n\tnop\n\tnop\n\t"
        ".set reorder\n\t"
        : : : "t0"
    );
    *va_inv = 0x12345678u; /* Triggers Mod -> handler sets D=1 */

    /* 3. Unmapped VA 0x0020_0000 -> triggers TLB Refill vector (0xBFC0_0200) */
    (void)*va_ref;

    /* 4. Synchronous exceptions: SYSCALL, BREAK, TEQ, TNE, OV */
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "syscall\n\tnop\n\t"
        "break\n\tnop\n\t"
        "teq $zero, $zero\n\tnop\n\t"
        "li  $t0, 1\n\t"
        "tne $t0, $zero\n\tnop\n\t"
        "lui $t0, 0x7FFF\n\tori $t0, $t0, 0xFFFF\n\t"
        "addi $t0, $t0, 1\n\tnop\n\t"
        ".set reorder\n\t"
        : : : "t0"
    );

    /* 5. CP0 Timer + WAIT (hits WAIT_INTERRUPT_PRECISE_RESUME SVA!) */
    __asm__ __volatile__(
        ".set noreorder\n\t"
        /* Enable IE=1, BEV=1, CU0=1, IM=0xFF */
        "lui   $t0, 0x1040\n\t"
        "ori   $t0, $t0, 0xFF01\n\t"
        "mtc0  $t0, $12\n\t"
        "mfc0  $t0, $9\n\t"
        "addiu $t0, $t0, 40\n\t"
        "mtc0  $t0, $11\n\t"
        "nop\n\tnop\n\t"
        "wait\n\t"
        "nop\n\tnop\n\t"
        /* Disable IE cleanly */
        "di\n\tnop\n\t"
        "ei\n\tnop\n\t"
        "di\n\tnop\n\t"
        ".set reorder\n\t"
        : : : "t0"
    );
    (void)cnt;
}

void core1_main(uint32_t arg) {
    uint32_t r = 0;
    (void)arg;
    EXC_HOOK_C1_GEN = (uint32_t)(uintptr_t)&gen_exc_handler_c1;
    EXC_HOOK_C1_TLB = (uint32_t)(uintptr_t)&tlb_refill_handler_c1;
    r ^= run_mdu_and_isa_suite();
    r ^= run_bpu_branch_likely_ras(10u);
    run_mmu_and_irq_self_test(1);
    C1_RESULT_WORD = r;
    C1_DONE_FLAG   = 0xC1D00001u;
    for (;;) { }
}

void core0_main(void) {
    uint32_t r, t = 0;
    uart_init();
    uart_puts("[CPU] Workload 02: Dual-Core MDU/ISA/BPU/MMU/WAIT+IRQ start\n");

    EXC_COUNT_C0 = 0; EXC_COUNT_C1 = 0;
    TLB_CNT_C0   = 0; TLB_CNT_C1   = 0;
    C1_DONE_FLAG = 0;
    EXC_HOOK_C0_GEN = (uint32_t)(uintptr_t)&gen_exc_handler_c0;
    EXC_HOOK_C0_TLB = (uint32_t)(uintptr_t)&tlb_refill_handler_c0;

    /* Launch Core 1 concurrently */
    SMP_C1_ADDR = (uint32_t)(uintptr_t)&core1_main;
    SMP_C1_ARG  = 0x11223344u;
    SMP_C1_CTRL = 1u;

    /* Core 0 exercises MDU, MIPS32r2, BPU/RAS/branch-likely, MMU faults, WAIT+IRQ */
    r = run_mdu_and_isa_suite();
    r ^= run_bpu_branch_likely_ras(10u);
    run_mmu_and_irq_self_test(0);

    /* Exercise MMU context / IPI shootdown status APB blocks */
    REG32(MMU_CTX_BASE + 0x00u) = 0x1u;
    (void)REG32(MMU_CTX_BASE + 0x04u);
    (void)REG32(MMU_CTX_BASE + 0x08u);
    (void)REG32(MMU_CTX_BASE + 0x0Cu);
    REG32(MMU_CTX_BASE + 0x1Cu) = 0x1u; /* trigger shootdown */
    (void)REG32(MMU_IPI0_BASE + 0x00u);
    (void)REG32(MMU_IPI0_BASE + 0x04u);
    REG32(MMU_IPI1_BASE + 0x00u) = 0x1u;
    (void)REG32(MMU_IPI1_BASE + 0x08u);

    /* Read hardware perf counters APB window */
    for (uint32_t i = 0; i < 8u; i++) (void)REG32(PERF_BASE + (i * 4u));

    /* Wait for Core 1 */
    while (C1_DONE_FLAG != 0xC1D00001u) {
        if (++t > 200000u) fail_halt("C1_MDU_MMU_TO", C1_DONE_FLAG, 0xC1D00001u);
    }

    uart_puts("[CPU] C0_EXC="); uart_puthex(EXC_COUNT_C0);
    uart_puts(" C0_TLB="); uart_puthex(TLB_CNT_C0);
    uart_puts(" C1_EXC="); uart_puthex(EXC_COUNT_C1);
    uart_puts(" C1_TLB="); uart_puthex(TLB_CNT_C1);
    uart_puts(" R="); uart_puthex(r ^ C1_RESULT_WORD);
    uart_putc('\n');

    if (EXC_COUNT_C0 < 6u || TLB_CNT_C0 == 0u || EXC_COUNT_C1 < 6u || TLB_CNT_C1 == 0u) {
        fail_halt("EXC_TLB_COUNTS", EXC_COUNT_C0, 6u);
    }

    /* Quick CACHE op exercise (Index Invalidate / Store Tag on safe line) */
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "mtc0 $zero, $28\n\t"
        "lui  $t0, 0x8000\n\t"
        "cache 0x01, 0($t0)\n\t"
        "cache 0x00, 0($t0)\n\t"
        "cache 0x11, 0($t0)\n\t"
        "sync\n\t"
        ".set reorder\n\t"
        : : : "t0"
    );

    uart_puts("SKU_CPU_MDU_MMU_IRQ: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
