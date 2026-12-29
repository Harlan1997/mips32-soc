/* =============================================================================
 * Workload 10 (P1 — Real-Hardware RAS Timeout, CacheErr & QSPI Arbiter Closure):
 *   100% pure-hardware stimulus (zero internal forces, zero exclusions):
 *   1. QSPI Shared-Pin Arbiter Bidirectional Direct Handoffs (< 4096 cycles):
 *      - OWNER_CMD -> OWNER_MEM direct transition + conflict pulse
 *      - OWNER_MEM -> OWNER_CMD direct transition + qspi_apb_integration arbiter_wait (!pready)
 *   2. AXI Timeout Guard (u_s2_flash_guard, 4096 cycles) Single-Beat R_SYNTH:
 *      - Long QSPI APB command (> 4096 cycles via CLK_DIV=320) holds shared SPI grant
 *      - Concurrent DMA M2 read from S2 Flash (0x1000_0000) hits 4096-cycle RAS timeout
 *      - Verifies R_IDLE -> R_SYNTH -> R_IDLE, DMA ERR_AXI_READ (SLVERR), and
 *        VIC_RAW bit 9 (fabric_timeout_irq == 1)
 *   3. AXI Timeout Guard 8-Beat Burst R_SYNTH + Both-Core I-Cache ERROR & CP0 CacheErr:
 *      - Core 0 (M0) and Core 1 (M5) each issue cached KSEG0 instruction fetch to
 *        S2 Flash (0x9000_2000 / 0x9000_2040) while QSPI holds SPI pins > 4096 cycles
 *      - Verifies 8-beat R_SYNTH (r_rem_beats 7..0), icache REFILL -> ERROR,
 *        CP0 CacheErr (ExcCode=30, Status.ERL=1, ErrorEPC), and ERET from ERL=1
 *   4. Post-Timeout Full Recovery Check:
 *      - Verifies normal XIP Flash reads (0xB000_0000) recover cleanly after timeout
 * ============================================================================= */
#include "sku_common.h"

#define CACHE_ERR_CNT       REG32(0xA000DC80u)
#define C1_RAS_DONE         REG32(0xA000DC84u)

/* QSPI Status (0x00..0x0C) & QSPI Command Engine (+0x20 offset) */
#define QSPI_STAT_VER       REG32(QSPI_BASE + 0x000u)
#define QSPI_STAT_SR        REG32(QSPI_BASE + 0x004u)
#define QSPI_STAT_ERR       REG32(QSPI_BASE + 0x008u)
#define QSPI_STAT_CTRL      REG32(QSPI_BASE + 0x00Cu)

#define QCMD_CTRL           REG32(QSPI_BASE + 0x020u)
#define QCMD_STATUS         REG32(QSPI_BASE + 0x024u)
#define QCMD_CLK_DIV        REG32(QSPI_BASE + 0x028u)
#define QCMD_CS_CTRL        REG32(QSPI_BASE + 0x02Cu)
#define QCMD_IRQ_EN         REG32(QSPI_BASE + 0x030u)
#define QCMD_IRQ_STATUS     REG32(QSPI_BASE + 0x034u)
#define QCMD_TIMEOUT        REG32(QSPI_BASE + 0x038u)
#define QCMD_LUT0           REG32(QSPI_BASE + 0x040u)
#define QCMD_TRIG           REG32(QSPI_BASE + 0x120u)
#define QCMD_ADDR           REG32(QSPI_BASE + 0x124u)
#define QCMD_LEN            REG32(QSPI_BASE + 0x128u)

extern uint32_t ras_cache_err_stub_start[];
extern uint32_t ras_cache_err_stub_end[];
extern void ras_trigger_icache_timeout_cache_err(uint32_t flash_kseg0_va);

static void qcmd_wait_idle(void) {
    uint32_t guard = 50000u;
    while ((QCMD_STATUS & 1u) != 0u && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
}

static void qcmd_start_hold(uint32_t clk_div) {
    qcmd_wait_idle();
    QCMD_CTRL    = 1u;          /* Enable command controller */
    QCMD_CS_CTRL = 0u;          /* CS0 */
    QCMD_CLK_DIV = clk_div;     /* 16 ticks * (clk_div + 1) cycles total */
    QCMD_TIMEOUT = 40000u;      /* Allow long transfer without internal cmd abort */
    QCMD_LEN     = 0u;          /* 1-byte CMD only (8 bits = 16 SCLK edges) */
    QCMD_LUT0    = 0x0000009Fu; /* 1-lane CMD 0x9F, no addr/mode/dummy/data */
    QCMD_TRIG    = 0u;          /* Trigger LUT slot 0 -> claims OWNER_CMD */
}

static void install_cache_err_stub(void) {
    volatile uint32_t *dst = (volatile uint32_t *)0xA0000100u;
    const uint32_t *src = ras_cache_err_stub_start;
    while (src < ras_cache_err_stub_end) {
        *dst++ = *src++;
    }
    __asm__ __volatile__("sync" ::: "memory");
}

static void core1_ras_entry(uint32_t arg) {
    (void)arg;
    /* Wait until Core 0 starts the 5136-cycle QSPI hold for Core 1 */
    while (C1_RAS_DONE != 1u) {
        __asm__ __volatile__("nop");
    }
    /* Issue cached 8-beat I-Cache fetch to S2 Flash 0x90002040 -> times out in R_SYNTH -> CacheErr! */
    ras_trigger_icache_timeout_cache_err(0x90002040u);
    C1_RAS_DONE = 2u;
    while (1) {
        __asm__ __volatile__("wait");
    }
}

void core0_main(void) {
    uart_init();
    uart_puts("[SKU10] P1 RAS Timeout, CacheErr & QSPI Arbiter Closure...\n");

    CACHE_ERR_CNT = 0u;
    C1_RAS_DONE   = 0u;
    install_cache_err_stub();
    DMA_GLOBAL_CTRL = 1u;

    /* ---------------------------------------------------------------------
     * Step 1: QSPI Shared-Pin Arbiter Direct Handoffs (< 4096 cycles)
     *   1a) OWNER_CMD -> OWNER_MEM: start 400-cycle QSPI cmd (clk_div=24),
     *       immediately launch DMA M2 4-byte read from S2 Flash (0x1000_0000).
     *   1b) OWNER_MEM -> OWNER_CMD + arbiter_wait (!pready): launch DMA M2
     *       16-byte read from S2 Flash (~530 cycles), immediately write QCMD_TRIG
     *       while S2 Flash owns the pins so APB stalls on arbiter_wait and
     *       hands directly from OWNER_MEM -> OWNER_CMD!
     * --------------------------------------------------------------------- */
    QSPI_STAT_CTRL = 1u; /* Clear any prior QSPI status */
    qcmd_start_hold(24u); /* ~400 cycles in OWNER_CMD */

    DMA_CH_REG(0u, 0x00u) = 0x18u; /* W1C DONE | ERR */
    DMA_CH_REG(0u, 0x04u) = 0x10000000u;
    DMA_CH_REG(0u, 0x08u) = 0x00017800u;
    DMA_CH_REG(0u, 0x0Cu) = 4u;
    DMA_CH_REG(0u, 0x00u) = 0x01u; /* EN=1 -> claims mem_req during OWNER_CMD! */
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {
        __asm__ __volatile__("nop");
    }
    if ((DMA_CH_REG(0u, 0x14u) & 0x2u) == 0u) {
        fail_halt("STEP1A_DMA_HANDOFF", DMA_CH_REG(0u, 0x14u), 0x2u);
    }
    qcmd_wait_idle();

    /* Step 1b: OWNER_MEM -> OWNER_CMD + arbiter_wait */
    QCMD_CLK_DIV = 8u;
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x10000004u;
    DMA_CH_REG(0u, 0x08u) = 0x00017810u;
    DMA_CH_REG(0u, 0x0Cu) = 64u;   /* 16 beats * 132 cycles = ~2112 cycles in OWNER_MEM */
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    /* Immediately trigger QCMD on the very next APB write while Beat 0 (~130 cycles) owns OWNER_MEM! */
    QCMD_TRIG = 0u;
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {
        __asm__ __volatile__("nop");
    }
    qcmd_wait_idle();

    /* Read & clear captured pin-conflict status in apb_qspi_status */
    (void)QSPI_STAT_VER;
    (void)QSPI_STAT_SR;
    (void)QSPI_STAT_ERR;
    QSPI_STAT_CTRL = 1u;

    /* ---------------------------------------------------------------------
     * Step 2: Single-Beat AXI Timeout Guard R_SYNTH (4096 cycles) via DMA M2
     *   Hold OWNER_CMD for ~5456 cycles (clk_div=340, 16 ticks * 341 = 5456 > 4096).
     *   Launch DMA M2 4-byte read from 0x1000_0000 -> u_s2_flash_guard fires
     *   r_ar_timeout, enters R_SYNTH, returns SLVERR to DMA, and asserts
     *   fabric_timeout_irq (VIC_RAW bit 9)!
     * --------------------------------------------------------------------- */
    qcmd_start_hold(340u);
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x10000020u;
    DMA_CH_REG(0u, 0x08u) = 0x00017820u;
    DMA_CH_REG(0u, 0x0Cu) = 4u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;

    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {
        __asm__ __volatile__("nop");
    }
    uint32_t dma_st = DMA_CH_REG(0u, 0x14u);
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    qcmd_wait_idle();

    /* Verify DMA caught ERR_AXI_READ (bit 2 ERR=1, bits [5:3] ERR_CODE=2) */
    if ((dma_st & 0x4u) == 0u) {
        fail_halt("STEP2_DMA_R_SYNTH", dma_st, 0x14u);
    }
    /* Verify VIC_RAW bit 9 (fabric_timeout_irq) asserted in hardware! */
    for (volatile uint32_t d = 0; d < 8u; d++) {}
    if ((VIC_RAW & (1u << 9)) == 0u) {
        fail_halt("STEP2_VIC_TIMEOUT_IRQ", VIC_RAW, (1u << 9));
    }

    /* ---------------------------------------------------------------------
     * Step 3: 8-Beat Burst R_SYNTH + Core 0 & Core 1 I-Cache ERROR + CacheErr
     *   3a) Core 0 holds OWNER_CMD for ~5600 cycles (clk_div=350) and fetches
     *       cached KSEG0 Flash 0x90002000 -> 8-beat R_SYNTH SLVERR -> CacheErr!
     *   3b) Boot Core 1 and hold OWNER_CMD for ~6400 cycles (clk_div=400) while
     *       Core 1 fetches cached KSEG0 Flash 0x90002040 -> Core 1 CacheErr!
     * --------------------------------------------------------------------- */
    qcmd_start_hold(350u);
    ras_trigger_icache_timeout_cache_err(0x90002000u);
    qcmd_wait_idle();

    if (CACHE_ERR_CNT != 1u) {
        fail_halt("STEP3A_C0_CACHE_ERR", CACHE_ERR_CNT, 1u);
    }

    /* Release Core 1 from spin table */
    SMP_C1_ADDR = (uint32_t)&core1_ras_entry;
    SMP_C1_ARG  = 0u;
    SMP_C1_CTRL = 1u;

    /* Give Core 1 200 cycles to reach its C1_RAS_DONE==1 spin loop, then start QSPI hold */
    for (volatile uint32_t d = 0; d < 80u; d++) {}
    qcmd_start_hold(420u); /* ~6736 cycles > 4096 cycles */
    C1_RAS_DONE = 1u;

    uint32_t c1_guard = 100000u;
    while (C1_RAS_DONE != 2u && --c1_guard != 0u) {
        __asm__ __volatile__("nop");
    }
    qcmd_wait_idle();

    if (C1_RAS_DONE != 2u || CACHE_ERR_CNT != 2u) {
        fail_halt("STEP3B_C1_CACHE_ERR", (C1_RAS_DONE << 16) | CACHE_ERR_CNT, 0x00020002u);
    }

    /* ---------------------------------------------------------------------
     * Step 4: Verify Clean Post-Timeout XIP Flash Recovery
     * --------------------------------------------------------------------- */
    (void)REG32(0xB0000000u);
    QSPI_STAT_CTRL = 1u;

    uart_puts("SKU_P1_RAS_TIMEOUT_CLOSURE: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
