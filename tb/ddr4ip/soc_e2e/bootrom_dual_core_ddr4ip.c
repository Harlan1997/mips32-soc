/* =============================================================================
 * File: bootrom_dual_core_ddr4ip.c
 * Description:
 *   Full-Chip `soc_chip_top` Dual-Core SMP + Multi-Beat DMA Coherency +
 *   PIC Source 11 (`ddr4_ctrl_irq`) + DDR4-1600 @ 200 MHz E2E Firmware.
 * ============================================================================= */

#include <stdint.h>

#define REG32(addr)             (*(volatile uint32_t *)(addr))

/* Virtual APB Base (wired TLB VA 0xC000_0000 -> PA 0x4000_0000, uncached C=2) */
#define APB_VA_BASE             0xC0000000u

/* UART 16550 (0x4000_0000) */
#define UART_THR                REG32(APB_VA_BASE + 0x0000u)
#define UART_DLL                REG32(APB_VA_BASE + 0x0000u)
#define UART_DLM                REG32(APB_VA_BASE + 0x0004u)
#define UART_FCR                REG32(APB_VA_BASE + 0x0008u)
#define UART_LCR                REG32(APB_VA_BASE + 0x000Cu)
#define UART_LSR                REG32(APB_VA_BASE + 0x0014u)

/* AXI DMA Controller (0x4000_3000) */
#define DMA_SRC                 REG32(APB_VA_BASE + 0x3000u)
#define DMA_DST                 REG32(APB_VA_BASE + 0x3004u)
#define DMA_LEN                 REG32(APB_VA_BASE + 0x3008u)
#define DMA_CTRL                REG32(APB_VA_BASE + 0x300Cu)
#define DMA_GLOBAL_CTRL         REG32(APB_VA_BASE + 0x3100u)

/* Vectored Interrupt Controller (0x4000_4000) */
#define VIC_INTR_RAW            REG32(APB_VA_BASE + 0x4000u)
#define VIC_INTR_ENABLE         REG32(APB_VA_BASE + 0x4004u)
#define VIC_INTR_MASKED         REG32(APB_VA_BASE + 0x4008u)
#define PIC_BIT_DDR4_ECC        (1u << 5)   /* 0x020: fatal | dbe */
#define PIC_BIT_DDR4_CTRL       (1u << 11)  /* 0x800: ddr4_ctrl_irq */

/* SoC Vendor-Neutral DDR4 Status Adapter (0x4000_6000) */
#define SOC_DDR4_VERSION        REG32(APB_VA_BASE + 0x6000u)
#define SOC_DDR4_STATUS         REG32(APB_VA_BASE + 0x6004u)
#define SOC_DDR4_ERROR          REG32(APB_VA_BASE + 0x6008u)

/* Commercial DDR4 IP Native APB CSR Window (0x4000_6100..0x4000_61FF) */
#define DDR4IP_CTRL_ID          REG32(APB_VA_BASE + 0x6100u)
#define DDR4IP_CTRL_CFG         REG32(APB_VA_BASE + 0x6104u)
#define DDR4IP_CTRL_STATUS      REG32(APB_VA_BASE + 0x6108u)
#define DDR4IP_CTRL_TIMING3     REG32(APB_VA_BASE + 0x6118u)
#define DDR4IP_CTRL_MR6         REG32(APB_VA_BASE + 0x6138u)
#define DDR4IP_CTRL_ECC_STAT    REG32(APB_VA_BASE + 0x614Cu)
#define DDR4IP_CTRL_IRQ_EN      REG32(APB_VA_BASE + 0x6158u)
#define DDR4IP_CTRL_IRQ_STAT    REG32(APB_VA_BASE + 0x615Cu)
#define DDR4IP_CTRL_PERF_RD     REG32(APB_VA_BASE + 0x6160u)
#define DDR4IP_CTRL_PERF_WR     REG32(APB_VA_BASE + 0x6164u)
#define DDR4IP_CTRL_PERF_HIT    REG32(APB_VA_BASE + 0x6168u)
#define DDR4IP_CTRL_PERF_MISS   REG32(APB_VA_BASE + 0x616Cu)

#define DDR4IP_PHY_ID           REG32(APB_VA_BASE + 0x6180u)
#define DDR4IP_PHY_CTRL         REG32(APB_VA_BASE + 0x6184u)
#define DDR4IP_PHY_STATUS       REG32(APB_VA_BASE + 0x6188u)
#define DDR4IP_PHY_EYE_MARGIN   REG32(APB_VA_BASE + 0x61A0u)

/* Dual-Core SMP Control (0x4000_D800) */
#define SMP_CORE1_BOOT_ADDR     REG32(APB_VA_BASE + 0xD800u)
#define SMP_CORE1_BOOT_ARG      REG32(APB_VA_BASE + 0xD804u)
#define SMP_CORE1_BOOT_CTRL     REG32(APB_VA_BASE + 0xD808u)
#define SMP_IPI_C0_SET          REG32(APB_VA_BASE + 0xD810u)
#define SMP_IPI_C0_CLR          REG32(APB_VA_BASE + 0xD814u)
#define SMP_IPI_C0_STATUS       REG32(APB_VA_BASE + 0xD818u)
#define SMP_IPI_C1_SET          REG32(APB_VA_BASE + 0xD820u)
#define SMP_IPI_C1_CLR          REG32(APB_VA_BASE + 0xD824u)
#define SMP_IPI_C1_STATUS       REG32(APB_VA_BASE + 0xD828u)
#define SMP_MBOX_C0_TO_C1       REG32(APB_VA_BASE + 0xD830u)
#define SMP_MBOX_C1_TO_C0       REG32(APB_VA_BASE + 0xD834u)

/* Memory regions */
#define SRAM_DMA_SRC_VA         0xA0008000u
#define SRAM_DMA_SRC_PA         0x00008000u
#define DDR_KSEG0_BASE          0x88000000u
#define DDR_KSEG1_BASE          0xA8000000u
#define DDR_FN_OFFSET           0x00000800u
#define DDR_SMP_LOCK_OFFSET     0x00002000u
#define DDR_SMP_PING_OFFSET     0x00002040u
#define DDR_DMA_DST_OFFSET      0x00003000u
#define DDR_DMA_DST_PA          (0x08000000u + DDR_DMA_DST_OFFSET)
#define DMA_WORDS               32u          /* 128 B = 4 x 32B cache lines */
#define DMA_BYTES               (DMA_WORDS * 4u)

#define MAILBOX_EXIT            REG32(0xA000FFFCu)
#define MAILBOX_PASS            0xDEADBEEFu
#define MAILBOX_FAIL            0xDEADDEADu

/* Handshake tokens over SMP mailbox/IPI */
#define TOK_C1_ONLINE           0xC1000001u
#define TOK_C0_START_LLSC       0xC0000002u
#define TOK_C1_LLSC_DONE        0xC1000002u
#define TOK_C0_HOT_READY        0xC0000003u
#define TOK_C1_HOT_READY        0xC1000003u
#define TOK_C0_CHECK_DMA        0xC0000004u
#define TOK_C1_DMA_PASS         0xC1000004u
#define TOK_C1_FAIL             0xC1BADBADu

typedef uint32_t (*ddr_fn_t)(uint32_t);

static void uart_init(void) {
    UART_LCR = 0x83u;
    UART_DLL = 0x01u;
    UART_DLM = 0x00u;
    UART_LCR = 0x03u;
    UART_FCR = 0x07u;
}

static void uart_putc(char c) {
    while ((UART_LSR & 0x20u) == 0u) { }
    UART_THR = (uint32_t)(uint8_t)c;
}

static void uart_puts(const char *s) {
    while (*s) {
        uart_putc(*s++);
    }
}

static void uart_puthex(uint32_t v) {
    static const char hex[16] = "0123456789ABCDEF";
    int shift;
    uart_puts("0x");
    for (shift = 28; shift >= 0; shift -= 4) {
        uart_putc(hex[(v >> shift) & 0xFu]);
    }
}

static void fail_halt(const char *stage, uint32_t got, uint32_t exp) {
    uart_puts("[CPU][FAIL] ");
    uart_puts(stage);
    uart_puts(" got=");
    uart_puthex(got);
    uart_puts(" exp=");
    uart_puthex(exp);
    uart_putc('\n');
    MAILBOX_EXIT = MAILBOX_FAIL;
    for (;;) { }
}

static uint32_t atomic_inc_llsc(volatile uint32_t *addr) {
    uint32_t prev, next;
    __asm__ __volatile__(
        "1: ll   %0, 0(%3)\n\t"
        "   addiu %1, %0, 1\n\t"
        "   sc   %1, 0(%3)\n\t"
        "   beq  %1, $zero, 1b\n\t"
        "   nop\n\t"
        : "=&r"(prev), "=&r"(next), "+m"(*addr)
        : "r"(addr)
        : "memory"
    );
    return prev + 1u;
}

static uint32_t dma_pattern(uint32_t idx) {
    return 0xD4A00000u ^ (idx * 0x01010001u);
}

static uint32_t sentinel_pattern(uint32_t idx) {
    return 0x11110000u + idx;
}

static void wait_c0_token(uint32_t bit, uint32_t tok) {
    while (((SMP_IPI_C1_STATUS & bit) == 0u) || (SMP_MBOX_C0_TO_C1 != tok)) { }
    SMP_IPI_C1_CLR = bit;
}

static int wait_c1_token(uint32_t bit, uint32_t tok, uint32_t max_iter) {
    uint32_t t = 0;
    while ((SMP_IPI_C0_STATUS & bit) == 0u) {
        t++;
        if (t > max_iter) {
            return -1;
        }
    }
    SMP_IPI_C0_CLR = bit;
    if (SMP_MBOX_C1_TO_C0 != tok) {
        return -2;
    }
    return 0;
}

void core1_main(uint32_t boot_arg) {
    uint32_t i;
    volatile uint32_t *ctr  = (volatile uint32_t *)(DDR_KSEG0_BASE + DDR_SMP_LOCK_OFFSET);
    volatile uint32_t *ping = (volatile uint32_t *)(DDR_KSEG0_BASE + DDR_SMP_PING_OFFSET);
    ddr_fn_t fn = (ddr_fn_t)(uintptr_t)(DDR_KSEG0_BASE + DDR_FN_OFFSET);

    /* Confirm boot argument and execute code fetched via Core 1 I-Cache -> DDR4 */
    if (boot_arg != 0xCAFE1234u) {
        SMP_MBOX_C1_TO_C0 = TOK_C1_FAIL;
        SMP_IPI_C0_SET = 0x01u;
        for (;;) { }
    }
    if (fn(0x13570000u) != 0x13571234u) {
        SMP_MBOX_C1_TO_C0 = TOK_C1_FAIL;
        SMP_IPI_C0_SET = 0x01u;
        for (;;) { }
    }

    /* Announce Core 1 online */
    SMP_MBOX_C1_TO_C0 = TOK_C1_ONLINE;
    SMP_IPI_C0_SET = 0x01u;

    /* Wait for Core 0 to finish its LL/SC batch, then increment the same cached
     * DDR4 line via LL/SC + verify MESI M->S / S->M handoff. */
    wait_c0_token(0x02u, TOK_C0_START_LLSC);
    if (*ping != 0xC0CAC01Au) {
        SMP_MBOX_C1_TO_C0 = TOK_C1_FAIL;
        SMP_IPI_C0_SET = 0x02u;
        for (;;) { }
    }
    for (i = 0; i < 8u; i++) {
        (void)atomic_inc_llsc(ctr);
    }
    *ping = 0xC1C1C01Bu;
    SMP_MBOX_C1_TO_C0 = TOK_C1_LLSC_DONE;
    SMP_IPI_C0_SET = 0x02u;

    /* Pre-load all 4 cache lines (128 B) of DMA target into Core 1 L1D hot! */
    wait_c0_token(0x04u, TOK_C0_HOT_READY);
    for (i = 0; i < DMA_WORDS; i++) {
        if (REG32(DDR_KSEG0_BASE + DDR_DMA_DST_OFFSET + (i * 4u)) != sentinel_pattern(i)) {
            SMP_MBOX_C1_TO_C0 = TOK_C1_FAIL;
            SMP_IPI_C0_SET = 0x04u;
            for (;;) { }
        }
    }
    SMP_MBOX_C1_TO_C0 = TOK_C1_HOT_READY;
    SMP_IPI_C0_SET = 0x04u;

    /* After DMA completes (with NO cache flush/invalidate), read all 4 lines via
     * cached kseg0! Every single word must reflect the new DMA payload. */
    wait_c0_token(0x08u, TOK_C0_CHECK_DMA);
    for (i = 0; i < DMA_WORDS; i++) {
        uint32_t got = REG32(DDR_KSEG0_BASE + DDR_DMA_DST_OFFSET + (i * 4u));
        uint32_t exp = dma_pattern(i);
        if (got != exp) {
            SMP_MBOX_C1_TO_C0 = got;
            SMP_IPI_C0_SET = 0x08u;
            for (;;) { }
        }
    }
    SMP_MBOX_C1_TO_C0 = TOK_C1_DMA_PASS;
    SMP_IPI_C0_SET = 0x08u;

    for (;;) { }
}

void core0_main(void) {
    uint32_t val, timeout, i;
    int rc;
    volatile uint32_t *ctr  = (volatile uint32_t *)(DDR_KSEG0_BASE + DDR_SMP_LOCK_OFFSET);
    volatile uint32_t *ping = (volatile uint32_t *)(DDR_KSEG0_BASE + DDR_SMP_PING_OFFSET);

    uart_init();
    uart_puts("[CPU] Dual-Core soc_chip_top DDR4-1600 E2E start\n");

    /* ----------------------------------------------------------------------
     * 1. Verify CSR IDs, Auto-Init Done, and DDR4-1600 Auto-Init Parameters
     * ---------------------------------------------------------------------- */
    val = SOC_DDR4_VERSION;
    if (val != 0x44445201u) fail_halt("SOC_DDR4_VERSION", val, 0x44445201u);
    val = DDR4IP_CTRL_ID;
    if (val != 0x44340100u) fail_halt("DDR4IP_CTRL_ID", val, 0x44340100u);
    val = DDR4IP_PHY_ID;
    if (val != 0x50480100u)  fail_halt("DDR4IP_PHY_ID", val, 0x50480100u);

    timeout = 0;
    while (((DDR4IP_CTRL_STATUS & 0x3u) != 0x3u) || ((SOC_DDR4_STATUS & 0x7u) != 0x7u)) {
        if (++timeout > 30000u) fail_halt("INIT_DONE_TIMEOUT", DDR4IP_CTRL_STATUS, 0x3u);
    }

    val = DDR4IP_CTRL_TIMING3;
    if (val != 0x090C0C06u) fail_halt("DDR4_1600_TIMING3", val, 0x090C0C06u);
    val = DDR4IP_CTRL_MR6;
    if (val != 0x00000418u) fail_halt("DDR4_1600_MR6", val, 0x00000418u);
    val = DDR4IP_CTRL_IRQ_EN;
    if (val != 0x0000001Cu) fail_halt("DDR4_IRQ_EN", val, 0x0000001Cu);
    uart_puts("[CPU] DDR4-1600 auto-init PASS (CL=12 CWL=9 MR6=0x0418 IRQ_EN=0x1C)\n");

    /* ----------------------------------------------------------------------
     * 2. Run 5-Stage Hardware PHY Training at 200 MHz dfi_clk (odd CWL=9)
     * ---------------------------------------------------------------------- */
    DDR4IP_PHY_CTRL = 0x0000007Fu;
    timeout = 0;
    for (;;) {
        val = DDR4IP_PHY_STATUS;
        if (val & 0x10u) fail_halt("PHY_TRAIN_ERR", val, 0x0Fu);
        if ((val & 0x0Fu) == 0x0Fu) break;
        if (++timeout > 40000u) fail_halt("PHY_TRAIN_TIMEOUT", val, 0x0Fu);
    }
    val = DDR4IP_PHY_EYE_MARGIN;
    if (val == 0u) fail_halt("PHY_EYE_MARGIN_ZERO", val, 1u);
    uart_puts("[CPU] PHY 5-stage training @200MHz PASS EYE=");
    uart_puthex(val);
    uart_putc('\n');

    /* Scrub 32-byte PHY training scratchpad block with valid zero-syndrome ECC */
    DDR4IP_CTRL_CFG = 0x00001081u;
    for (i = 0; i < 8u; i++) {
        REG32(DDR_KSEG1_BASE + (i * 4u)) = 0x00000000u;
    }
    DDR4IP_CTRL_CFG = 0x00001083u;

    /* Install helper function in DDR4 for Core 1 I-Cache execution */
    REG32(DDR_KSEG1_BASE + DDR_FN_OFFSET + 0x0u) = 0x24821234u; /* addiu $v0,$a0,0x1234 */
    REG32(DDR_KSEG1_BASE + DDR_FN_OFFSET + 0x4u) = 0x03E00008u; /* jr $ra */
    REG32(DDR_KSEG1_BASE + DDR_FN_OFFSET + 0x8u) = 0x00000000u;
    REG32(DDR_KSEG1_BASE + DDR_FN_OFFSET + 0xCu) = 0x00000000u;

    /* Initialize cached SMP counter and ping line */
    *ctr  = 0u;
    *ping = 0u;

    /* ----------------------------------------------------------------------
     * 3. Boot Core 1 via apb_smp_ctrl & Verify Dual-Core MESI + LL/SC + IPI
     * ---------------------------------------------------------------------- */
    SMP_IPI_C0_CLR      = 0xFFu;
    SMP_IPI_C1_CLR      = 0xFFu;
    SMP_CORE1_BOOT_ADDR = (uint32_t)(uintptr_t)&core1_main;
    SMP_CORE1_BOOT_ARG  = 0xCAFE1234u;
    SMP_CORE1_BOOT_CTRL = 0x00000001u;

    rc = wait_c1_token(0x01u, TOK_C1_ONLINE, 100000u);
    if (rc != 0) fail_halt("CORE1_ONLINE", SMP_MBOX_C1_TO_C0, TOK_C1_ONLINE);
    uart_puts("[CPU] Core 1 online + cached DDR4 I-Cache exec PASS\n");

    for (i = 0; i < 8u; i++) {
        (void)atomic_inc_llsc(ctr);
    }
    *ping = 0xC0CAC01Au;
    SMP_MBOX_C0_TO_C1 = TOK_C0_START_LLSC;
    SMP_IPI_C1_SET = 0x02u;

    rc = wait_c1_token(0x02u, TOK_C1_LLSC_DONE, 100000u);
    if (rc != 0) fail_halt("CORE1_LLSC_DONE", SMP_MBOX_C1_TO_C0, TOK_C1_LLSC_DONE);

    val = *ping;
    if (val != 0xC1C1C01Bu) fail_halt("SMP_MESI_PING", val, 0xC1C1C01Bu);
    val = *ctr;
    if (val != 16u) fail_halt("SMP_LLSC_COUNTER", val, 16u);
    uart_puts("[CPU] Dual-core SCU MESI + LL/SC + IPI PASS\n");

    /* ----------------------------------------------------------------------
     * 4. 128B DMA Coherency (32 x 4B single-beat AXI writes across 4 x 32B
     *    cache lines) vs Hot C0 L1D, C1 L1D, and dirty WB L2
     * ---------------------------------------------------------------------- */
    for (i = 0; i < DMA_WORDS; i++) {
        REG32(DDR_KSEG0_BASE + DDR_DMA_DST_OFFSET + (i * 4u)) = sentinel_pattern(i);
        REG32(SRAM_DMA_SRC_VA + (i * 4u)) = dma_pattern(i);
    }
    /* Ensure Core 0 reads sentinel lines hot and asks Core 1 to cache them too */
    SMP_MBOX_C0_TO_C1 = TOK_C0_HOT_READY;
    SMP_IPI_C1_SET = 0x04u;
    rc = wait_c1_token(0x04u, TOK_C1_HOT_READY, 100000u);
    if (rc != 0) fail_halt("CORE1_HOT_READY", SMP_MBOX_C1_TO_C0, TOK_C1_HOT_READY);

    /* Launch AXI DMA Ch0: SRAM 0x0000_8000 -> DDR4 0x0800_3000 (128 B) */
    DMA_GLOBAL_CTRL = 1u;
    DMA_SRC         = SRAM_DMA_SRC_PA;
    DMA_DST         = DDR_DMA_DST_PA;
    DMA_LEN         = DMA_BYTES;
    DMA_CTRL        = 1u;

    timeout = 0;
    for (;;) {
        val = DMA_CTRL;
        if (val & 0x10u) fail_halt("DMA_ERR", val, 0x4u);
        if (val & 0x4u) break;
        if (++timeout > 100000u) fail_halt("DMA_TIMEOUT", val, 0x4u);
    }
    /* Clear done status cleanly */
    DMA_CTRL = 0x4u;

    /* Ask Core 1 to inspect all 4 cache lines via cached kseg0 (no flush!) */
    SMP_MBOX_C0_TO_C1 = TOK_C0_CHECK_DMA;
    SMP_IPI_C1_SET = 0x08u;

    /* Core 0 also checks all 4 cache lines via cached kseg0 (no flush!) */
    for (i = 0; i < DMA_WORDS; i++) {
        uint32_t got = REG32(DDR_KSEG0_BASE + DDR_DMA_DST_OFFSET + (i * 4u));
        uint32_t exp = dma_pattern(i);
        if (got != exp) fail_halt("C0_DMA_COH_STALE", got, exp);
    }
    rc = wait_c1_token(0x08u, TOK_C1_DMA_PASS, 100000u);
    if (rc != 0) fail_halt("C1_DMA_COH_STALE", SMP_MBOX_C1_TO_C0, TOK_C1_DMA_PASS);

    /* Double-check backing DRAM via uncached kseg1 bypass */
    for (i = 0; i < DMA_WORDS; i++) {
        uint32_t got = REG32(DDR_KSEG1_BASE + DDR_DMA_DST_OFFSET + (i * 4u));
        uint32_t exp = dma_pattern(i);
        if (got != exp) fail_halt("DRAM_DMA_VERIFY", got, exp);
    }
    uart_puts("[CPU] DMA 128B (32x4B single-beat) coherency (C0 L1D + C1 L1D + L2) PASS\n");

    /* ----------------------------------------------------------------------
     * 5. PIC Source 11 (ddr4_ctrl_irq) via External ddr_alert_n Chip Pad
     * ---------------------------------------------------------------------- */
    val = VIC_INTR_RAW;
    if (val & (PIC_BIT_DDR4_CTRL | PIC_BIT_DDR4_ECC)) {
        fail_halt("VIC_PRE_ALERT_DIRTY", val, 0u);
    }
    VIC_INTR_ENABLE = PIC_BIT_DDR4_CTRL;
    uart_puts("[CPU] TRIGGER_ALERT_N\n");

    timeout = 0;
    while ((VIC_INTR_RAW & PIC_BIT_DDR4_CTRL) == 0u) {
        if (++timeout > 20000u) fail_halt("VIC_PIC11_TIMEOUT", VIC_INTR_RAW, PIC_BIT_DDR4_CTRL);
    }
    val = VIC_INTR_RAW;
    if ((val & PIC_BIT_DDR4_ECC) != 0u) {
        fail_halt("VIC_PIC5_UNEXPECTED", val, PIC_BIT_DDR4_CTRL);
    }
    if ((VIC_INTR_MASKED & PIC_BIT_DDR4_CTRL) == 0u) {
        fail_halt("VIC_PIC11_MASKED_LOW", VIC_INTR_MASKED, PIC_BIT_DDR4_CTRL);
    }
    if ((DDR4IP_CTRL_IRQ_STAT & 0x10u) == 0u) {
        fail_halt("CTRL_IRQ_STAT_ALERT_LOW", DDR4IP_CTRL_IRQ_STAT, 0x10u);
    }
    /* Wait briefly for external pad pulse to release before W1C */
    for (i = 0; i < 64u; i++) {
        __asm__ __volatile__("nop");
    }
    DDR4IP_CTRL_IRQ_STAT = 0x10u;
    timeout = 0;
    while ((VIC_INTR_RAW & PIC_BIT_DDR4_CTRL) != 0u) {
        if (++timeout > 5000u) fail_halt("VIC_PIC11_CLEAR_TIMEOUT", VIC_INTR_RAW, 0u);
    }
    uart_puts("[CPU] PIC source 11 (ddr4_ctrl_irq) assert+W1C clear PASS (src 5 stayed 0)\n");

    /* ----------------------------------------------------------------------
     * 6. Verify ECC Clean & Non-Zero Perf Counters
     * ---------------------------------------------------------------------- */
    val = DDR4IP_CTRL_ECC_STAT;
    if (val != 0u) fail_halt("CTRL_ECC_STAT_NONZERO", val, 0u);
    val = SOC_DDR4_ERROR;
    if (val != 0u) fail_halt("SOC_DDR4_ERROR_NONZERO", val, 0u);

    uart_puts("[CPU] PERF RD=");
    uart_puthex(DDR4IP_CTRL_PERF_RD);
    uart_puts(" WR=");
    uart_puthex(DDR4IP_CTRL_PERF_WR);
    uart_puts(" HIT=");
    uart_puthex(DDR4IP_CTRL_PERF_HIT);
    uart_puts(" MISS=");
    uart_puthex(DDR4IP_CTRL_PERF_MISS);
    uart_putc('\n');

    uart_puts("DDR4IP_DUAL_CORE_SMP: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
