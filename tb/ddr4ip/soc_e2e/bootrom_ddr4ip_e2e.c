/* =============================================================================
 * File: bootrom_ddr4ip_e2e.c
 * Description:
 *   Bare-metal MIPS32 Boot ROM Firmware for End-to-End Silicon Validation of
 *   Commercial DDR4 IP (`ddr4_subsys_top`, x32 + 8-bit SECDED ECC = x40) inside
 *   the MIPS32 SoC (`CPU + L1 I$/D$ + 4-Way WB L2$ + AXI Crossbar + DDR4 IP`).
 *
 *   Executes from Boot ROM (`0xBFC0_0000`) and verifies:
 *     1. APB CSR ID checks & `init_done` polling on both SoC status (`0x4000_6000`)
 *        and native DDR4 IP Controller/PHY CSRs (`0x4000_6100..0x4000_61FF`),
 *        plus full 5-stage hardware PHY training over external DDR4 pins.
 *     2. Uncached (`kseg1 0xA800_xxxx`) writes & reads across multiple DDR4
 *        Bank Groups (`BG=0..3`), Banks (`BA=0..3`), and Rows (atomic x40 ECC RMW).
 *     3. Cached (`kseg0 0x8800_xxxx`) 32-byte cache-line fills, multi-bank bursts,
 *        and 8-way conflict dirty evictions through L1 D-Cache AND 4-Way Write-Back
 *        L2 Cache into external JEDEC DDR4 DRAM, verified via both uncached `kseg1`
 *        (bypassing L1/L2) and cached `kseg0` re-refills.
 *     4. Live MIPS32 instruction fetch & execution from cached DDR4 (`kseg0`)
 *        through L1 I-Cache -> L2 Cache -> DDR4 IP -> JEDEC DDR4 DRAM.
 *     5. Zero ECC SBE/DBE errors and non-zero RD/WR/HIT/MISS performance counters.
 * ============================================================================= */

#include <stdint.h>

#define REG32(addr)             (*(volatile uint32_t *)(addr))

/* Virtual APB Base (wired TLB VA 0xC000_0000 -> PA 0x4000_0000, uncached C=2) */
#define APB_VA_BASE             0xC0000000u
#define UART_THR                REG32(APB_VA_BASE + 0x0000u)
#define UART_DLL                REG32(APB_VA_BASE + 0x0000u)
#define UART_DLM                REG32(APB_VA_BASE + 0x0004u)
#define UART_FCR                REG32(APB_VA_BASE + 0x0008u)
#define UART_LCR                REG32(APB_VA_BASE + 0x000Cu)
#define UART_LSR                REG32(APB_VA_BASE + 0x0014u)

/* SoC Vendor-Neutral DDR4 Status Adapter (PA 0x4000_6000) */
#define SOC_DDR4_VERSION        REG32(APB_VA_BASE + 0x6000u)
#define SOC_DDR4_STATUS         REG32(APB_VA_BASE + 0x6004u)
#define SOC_DDR4_ERROR          REG32(APB_VA_BASE + 0x6008u)

/* Commercial DDR4 IP Native APB CSR Window (PA 0x4000_6100..0x4000_61FF)
 *   0x00..0x7F -> Controller CSRs (0x000..0x07F)
 *   0x80..0xFF -> PHY CSRs        (0x200..0x27F) */
#define DDR4IP_CTRL_ID          REG32(APB_VA_BASE + 0x6100u)
#define DDR4IP_CTRL_CFG         REG32(APB_VA_BASE + 0x6104u)
#define DDR4IP_CTRL_STATUS      REG32(APB_VA_BASE + 0x6108u)
#define DDR4IP_CTRL_ECC_STAT    REG32(APB_VA_BASE + 0x614Cu)
#define DDR4IP_CTRL_PERF_RD     REG32(APB_VA_BASE + 0x6160u)
#define DDR4IP_CTRL_PERF_WR     REG32(APB_VA_BASE + 0x6164u)
#define DDR4IP_CTRL_PERF_HIT    REG32(APB_VA_BASE + 0x6168u)
#define DDR4IP_CTRL_PERF_MISS   REG32(APB_VA_BASE + 0x616Cu)

#define DDR4IP_PHY_ID           REG32(APB_VA_BASE + 0x6180u)
#define DDR4IP_PHY_CTRL         REG32(APB_VA_BASE + 0x6184u)
#define DDR4IP_PHY_STATUS       REG32(APB_VA_BASE + 0x6188u)
#define DDR4IP_PHY_EYE_MARGIN   REG32(APB_VA_BASE + 0x61A0u)

/* DDR4 Memory Windows (128 MB physical 0x0800_0000..0x0FFF_FFFF) */
#define DDR_KSEG0_BASE          0x88000000u  /* Cached via L1 I$/D$ + L2$ */
#define DDR_KSEG1_BASE          0xA8000000u  /* Uncached direct to DDR4 IP */

/* SoC Testbench Exit Mailbox in Uncached SRAM */
#define MAILBOX_EXIT            REG32(0xA000FFFCu)
#define MAILBOX_PASS            0xDEADBEEFu
#define MAILBOX_FAIL            0xDEADDEADu

static void uart_init(void) {
    UART_LCR = 0x83u; /* DLAB = 1 */
    UART_DLL = 0x01u; /* Fastest baud divisor for simulation */
    UART_DLM = 0x00u;
    UART_LCR = 0x03u; /* 8N1, DLAB = 0 */
    UART_FCR = 0x07u; /* Enable & reset TX/RX FIFOs */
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

static uint32_t pattern_uc(uint32_t row, uint32_t bank, uint32_t word) {
    return 0xA5000000u ^ (row * 0x00310000u) ^ (bank * 0x00001D00u) ^ (word * 0x11111113u);
}

static uint32_t pattern_wb(uint32_t row, uint32_t word) {
    return 0x5A7C0000u ^ (row * 0x05050101u) ^ (word * 0x33557799u);
}

static uint32_t pattern_bank_cached(uint32_t bank, uint32_t word) {
    return 0xC0DE0000u ^ (bank * 0x01020304u) ^ (word * 0x0F1E2D3Cu);
}

typedef uint32_t (*ddr_fn_t)(uint32_t);

void bootrom_main(void) {
    uint32_t val, timeout;
    uint32_t r, b, w;
    uint32_t rd_cnt, wr_cnt, hit_cnt, miss_cnt;

    uart_init();
    uart_puts("[CPU] MIPS32 Boot ROM DDR4IP E2E start\n");

    /* ----------------------------------------------------------------------
     * 1. Verify CSR IDs, Poll DDR4 Auto-Init Done, & Run 5-Stage PHY Training
     * ---------------------------------------------------------------------- */
    val = SOC_DDR4_VERSION;
    if (val != 0x44445201u) {
        fail_halt("SOC_DDR4_VERSION", val, 0x44445201u);
    }
    val = DDR4IP_CTRL_ID;
    if (val != 0x44340100u) {
        fail_halt("DDR4IP_CTRL_ID", val, 0x44340100u);
    }
    val = DDR4IP_PHY_ID;
    if (val != 0x50480100u) {
        fail_halt("DDR4IP_PHY_ID", val, 0x50480100u);
    }

    timeout = 0;
    while (((DDR4IP_CTRL_STATUS & 0x3u) != 0x3u) ||
           ((SOC_DDR4_STATUS & 0x7u) != 0x7u)) {
        timeout++;
        if (timeout > 20000u) {
            fail_halt("INIT_DONE_TIMEOUT", DDR4IP_CTRL_STATUS, 0x3u);
        }
    }
    uart_puts("[CPU] DDR4 init_done=1 CTRL_STATUS=");
    uart_puthex(DDR4IP_CTRL_STATUS);
    uart_putc('\n');

    /* Trigger full 5-stage hardware PHY training over DDR4 pins */
    DDR4IP_PHY_CTRL = 0x0000007Fu;
    timeout = 0;
    for (;;) {
        val = DDR4IP_PHY_STATUS;
        if (val & 0x10u) {
            fail_halt("PHY_TRAIN_ERR", val, 0x0Fu);
        }
        if ((val & 0x0Fu) == 0x0Fu) {
            break;
        }
        timeout++;
        if (timeout > 30000u) {
            fail_halt("PHY_TRAIN_TIMEOUT", val, 0x0Fu);
        }
    }
    val = DDR4IP_PHY_EYE_MARGIN;
    if (val == 0u) {
        fail_halt("PHY_EYE_MARGIN_ZERO", val, 1u);
    }
    uart_puts("[CPU] PHY 5-stage training PASS EYE=");
    uart_puthex(val);
    uart_putc('\n');

    /* Scrub 32-byte PHY Write-Eye/VrefDQ training scratchpad block (0x00..0x1F):
     * PHY training writes raw 40-bit eye patterns directly to (bg=0,ba=0,row=0,col=0)
     * bypassing the controller's Hsiao SECDED encoder. Zero-initialize those 8
     * beats with ecc_en=0 (0x00_0000_0000 is a valid zero-syndrome codeword),
     * then re-enable ecc_en=1 for all subsequent ECC RMW & burst operations. */
    DDR4IP_CTRL_CFG = 0x00001081u;
    for (w = 0; w < 8u; w++) {
        REG32(DDR_KSEG1_BASE + (w * 4u)) = 0x00000000u;
    }
    DDR4IP_CTRL_CFG = 0x00001083u;

    /* ----------------------------------------------------------------------
     * 2. Uncached (kseg1 0xA800_xxxx) Multi-Bank & Multi-Row Burst Writes/Reads
     *    Address map (DQ=32, COL=10, BA=2, BG=2, ROW=16):
     *      [11:2]=col, [13:12]=BA, [15:14]=BG (0x1000 per bank, 16 banks = 64KB),
     *      [31:16]=ROW (0x10000 per row).
     *    Exercises atomic x40 SECDED ECC RMW across 8 banks x 2 rows x 8 words.
     * ---------------------------------------------------------------------- */
    for (r = 0; r < 2u; r++) {
        for (b = 0; b < 8u; b++) {
            uint32_t base = DDR_KSEG1_BASE + (r * 0x10000u) + (b * 0x2000u);
            for (w = 0; w < 8u; w++) {
                REG32(base + (w * 4u)) = pattern_uc(r, b, w);
            }
        }
    }

    for (r = 0; r < 2u; r++) {
        for (b = 0; b < 8u; b++) {
            uint32_t base = DDR_KSEG1_BASE + (r * 0x10000u) + (b * 0x2000u);
            for (w = 0; w < 8u; w++) {
                uint32_t exp = pattern_uc(r, b, w);
                uint32_t got = REG32(base + (w * 4u));
                if (got != exp) {
                    fail_halt("KSEG1_UNCACHED_VERIFY", got, exp);
                }
            }
        }
    }
    uart_puts("[CPU] Uncached kseg1 multi-bank/row RMW PASS\n");

    /* ----------------------------------------------------------------------
     * 3. Cached (kseg0 0x8800_xxxx) L1/L2 Cache-Line Fills & Writeback Evictions
     *    3a) Read Phase-2 data through cached kseg0 -> triggers 32B L2 + L1
     *        cache-line fills from external JEDEC DDR4 DRAM!
     * ---------------------------------------------------------------------- */
    for (r = 0; r < 2u; r++) {
        for (b = 0; b < 8u; b++) {
            uint32_t base = DDR_KSEG0_BASE + (r * 0x10000u) + (b * 0x2000u);
            for (w = 0; w < 8u; w++) {
                uint32_t exp = pattern_uc(r, b, w);
                uint32_t got = REG32(base + (w * 4u));
                if (got != exp) {
                    fail_halt("KSEG0_REFILL_FROM_UC", got, exp);
                }
            }
        }
    }

    /* 3b) Full L1 D-Cache (4-way) + 4-Way Write-Back L2 Cache (128KB, 32KB
     *     set stride) conflict eviction chain across 8 DDR4 rows!
     *     0x10000 (64KB) steps increment DDR4 ROW[15:0] while hitting the EXACT
     *     same L1 set AND the EXACT same 4-way L2 set. Touching 8 clean conflict
     *     lines (r=8..15) after writing r=0..7 flushes every single dirty line
     *     out of both 4-way L1 and 4-way WB L2 into external JEDEC DDR4 DRAM! */
    for (r = 0; r < 8u; r++) {
        uint32_t line_va = DDR_KSEG0_BASE + 0x0400u + (r * 0x10000u);
        for (w = 0; w < 8u; w++) {
            REG32(line_va + (w * 4u)) = pattern_wb(r, w);
        }
    }
    for (r = 8u; r < 16u; r++) {
        (void)REG32(DDR_KSEG0_BASE + 0x0400u + (r * 0x10000u));
    }

    /* All 8 dirty lines (r=0..7, 64 words) are now evicted out of both L1 and
     * 4-way WB L2 into external DDR4 DRAM. Verify ALL 8 rows directly via
     * uncached kseg1 bypass! */
    for (r = 0; r < 8u; r++) {
        uint32_t uc_va = DDR_KSEG1_BASE + 0x0400u + (r * 0x10000u);
        for (w = 0; w < 8u; w++) {
            uint32_t exp = pattern_wb(r, w);
            uint32_t got = REG32(uc_va + (w * 4u));
            if (got != exp) {
                fail_halt("L1_L2_WB_EVICT_TO_DRAM", got, exp);
            }
        }
    }

    /* Sweep all 8 rows via cached kseg0 (evicting remaining dirty lines r=4..7
     * and re-refilling evicted lines r=0..3 from DDR4 DRAM into L2 & L1)! */
    for (r = 0; r < 8u; r++) {
        uint32_t line_va = DDR_KSEG0_BASE + 0x0400u + (r * 0x10000u);
        for (w = 0; w < 8u; w++) {
            uint32_t exp = pattern_wb(r, w);
            uint32_t got = REG32(line_va + (w * 4u));
            if (got != exp) {
                fail_halt("KSEG0_WB_REREFILL_VERIFY", got, exp);
            }
        }
    }

    /* 3c) Cached burst stripe across ALL 16 DDR4 Banks (BG=0..3 x BA=0..3) */
    for (b = 0; b < 16u; b++) {
        uint32_t line_va = DDR_KSEG0_BASE + 0x20800u + (b * 0x1000u);
        for (w = 0; w < 8u; w++) {
            REG32(line_va + (w * 4u)) = pattern_bank_cached(b, w);
        }
    }
    for (b = 0; b < 16u; b++) {
        uint32_t line_va = DDR_KSEG0_BASE + 0x20800u + (b * 0x1000u);
        for (w = 0; w < 8u; w++) {
            uint32_t exp = pattern_bank_cached(b, w);
            uint32_t got = REG32(line_va + (w * 4u));
            if (got != exp) {
                fail_halt("KSEG0_16BANK_STRIPE", got, exp);
            }
        }
    }
    uart_puts("[CPU] Cached kseg0 L1/L2 fills & dirty writebacks PASS\n");

    /* ----------------------------------------------------------------------
     * 4. Execute MIPS32 Machine Code from Cached DDR4 (L1 I-Cache -> L2 -> DDR4)
     * ---------------------------------------------------------------------- */
    REG32(DDR_KSEG1_BASE + 0x0800u) = 0x24821234u; /* addiu $v0, $a0, 0x1234 */
    REG32(DDR_KSEG1_BASE + 0x0804u) = 0x03E00008u; /* jr    $ra              */
    REG32(DDR_KSEG1_BASE + 0x0808u) = 0x00000000u; /* nop                    */
    REG32(DDR_KSEG1_BASE + 0x080Cu) = 0x00000000u; /* nop                    */

    {
        ddr_fn_t fn = (ddr_fn_t)(uintptr_t)(DDR_KSEG0_BASE + 0x0800u);
        uint32_t fn_res = fn(0x56780000u);
        if (fn_res != 0x56781234u) {
            fail_halt("ICACHE_DDR4_EXEC", fn_res, 0x56781234u);
        }
    }
    uart_puts("[CPU] I-Cache fetch & execution from DDR4 PASS\n");

    /* ----------------------------------------------------------------------
     * 5. Verify DDR4 IP ECC & Performance Telemetry CSRs
     * ---------------------------------------------------------------------- */
    val = DDR4IP_CTRL_ECC_STAT;
    if (val != 0u) {
        fail_halt("CTRL_ECC_STAT_NONZERO", val, 0u);
    }
    val = SOC_DDR4_ERROR;
    if (val != 0u) {
        fail_halt("SOC_DDR4_ERROR_NONZERO", val, 0u);
    }
    rd_cnt   = DDR4IP_CTRL_PERF_RD;
    wr_cnt   = DDR4IP_CTRL_PERF_WR;
    hit_cnt  = DDR4IP_CTRL_PERF_HIT;
    miss_cnt = DDR4IP_CTRL_PERF_MISS;
    if ((rd_cnt == 0u) || (wr_cnt == 0u) || ((hit_cnt + miss_cnt) == 0u)) {
        fail_halt("CTRL_PERF_COUNTERS_ZERO", rd_cnt, wr_cnt);
    }

    uart_puts("[CPU] PERF RD=");
    uart_puthex(rd_cnt);
    uart_puts(" WR=");
    uart_puthex(wr_cnt);
    uart_puts(" HIT=");
    uart_puthex(hit_cnt);
    uart_puts(" MISS=");
    uart_puthex(miss_cnt);
    uart_putc('\n');

    uart_puts("DDR4IP_SOC_E2E: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
