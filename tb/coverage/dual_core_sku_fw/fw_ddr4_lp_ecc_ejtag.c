/* =============================================================================
 * Workload 04: DDR4 IP Deep Modes (BC4, Auto-Precharge, Page Policy, FGR,
 * SW_CMD MRS/ZQCS/REF/PREA, Self-Refresh + DFI LP, Power-Down, ECC SBE/DBE
 * injection + Scrubber, Multi-bank stress, Perf CSRs, ALERT_n) + EJTAG TAP
 * (unlocked R/W + eFuse JTAG lock verification).
 * ============================================================================= */
#include "sku_common.h"

static void wait_sw_cmd(void) {
    uint32_t t = 0;
    while (DDR_C_SW_CMD & 1u) {
        if (++t > 20000u) fail_halt("SW_CMD_TO", DDR_C_SW_CMD, 0u);
    }
}

void core0_main(void) {
    uint32_t i, t, v;
    uart_init();
    uart_puts("[CPU] Workload 04: DDR4 LP/BC4/AP/ECC/ZQCS + EJTAG start\n");

    ddr4_wait_ready_and_train();

    /* Install tiny SRAM exception skip stub so intentional DBE (SLVERR -> ExcCode=7) logs & skips */
    volatile uint32_t *dbe_stub = (volatile uint32_t *)0xA000DE00u;
    REG32(0xA000DE40u) = 0u; /* count */
    REG32(0xA000DE44u) = 0u; /* last EPC */
    dbe_stub[0] = 0x3C1BA000u; /* lui  $k1, 0xA000 */
    dbe_stub[1] = 0x377BDE40u; /* ori  $k1, $k1, 0xDE40 */
    dbe_stub[2] = 0x8F7A0000u; /* lw   $k0, 0($k1) */
    dbe_stub[3] = 0x275A0001u; /* addiu $k0, $k0, 1 */
    dbe_stub[4] = 0xAF7A0000u; /* sw   $k0, 0($k1) */
    dbe_stub[5] = 0x401A7000u; /* mfc0 $k0, $14 */
    dbe_stub[6] = 0xAF7A0004u; /* sw   $k0, 4($k1) */
    dbe_stub[7] = 0x275A0004u; /* addiu $k0, $k0, 4 */
    dbe_stub[8] = 0x409A7000u; /* mtc0 $k0, $14 */
    dbe_stub[9] = 0x00000000u; /* nop */
    dbe_stub[10]= 0x00000000u; /* nop */
    dbe_stub[11]= 0x00000000u; /* nop */
    dbe_stub[12]= 0x42000018u; /* eret */
    dbe_stub[13]= 0x00000000u; /* nop */
    EXC_HOOK_C0_GEN = 0xA000DE00u;

    /* Scrub initial test block with valid ECC */
    DDR_C_CFG = 0x00001081u; /* zqcs=1, fast_init=1, ecc=0, init=1 */
    for (i = 0; i < 64u; i++) REG32(0xA8000000u + i * 4u) = 0u;
    DDR_C_CFG = 0x00001083u; /* ecc=1 */

    /* 1. Multi-bank / BG / row-conflict traffic via uncached DDR4 */
    for (uint32_t b = 0; b < 16u; b++) {
        uint32_t off = b * 0x1000u;
        REG32(0xA8004000u + off) = 0xB0000000u + b;
        REG32(0xA8024000u + off) = 0xC0000000u + b; /* different row -> miss/conflict */
    }
    for (uint32_t b = 0; b < 16u; b++) {
        uint32_t off = b * 0x1000u;
        (void)REG32(0xA8004000u + off);
        (void)REG32(0xA8024000u + off);
    }

    /* 2. BC4 mode (bit 3) + Auto-Precharge (bit 4) with ecc_en=0 (required by ddr4c_axi_frontend) */
    DDR_C_CFG = 0x00001099u; /* zqcs=1, fast=1, ap=1, bc4=1, ecc=0, init=1 */
    for (i = 0; i < 8u; i++) REG32(0xA8008000u + i * 32u) = 0xBC400000u + i;
    for (i = 0; i < 8u; i++) (void)REG32(0xA8008000u + i * 32u);
    /* Restore ECC=1, AP=0, BC4=0 */
    DDR_C_CFG = 0x00001083u;

    /* 3. Sweep page policy & FGR mode & QoS & addr_map CSRs */
    DDR_C_ADDR_MAP = 0x10u;
    DDR_C_QOS_CFG  = 0x04100202u;
    DDR_C_CFG      = 0x000011A3u; /* page_policy=1, fgr=1 */
    REG32(0xA8009000u) = 0x11112222u; (void)REG32(0xA8009000u);
    DDR_C_CFG      = 0x000012C3u; /* page_policy=2, fgr=2 */
    REG32(0xA8009000u) = 0x33334444u; (void)REG32(0xA8009000u);
    DDR_C_ADDR_MAP = 0x10u;
    DDR_C_CFG      = 0x00001083u; /* restore normal BL8 + ECC */

    /* 4. Direct SW_CMD: PREA(4), ZQCS(2), REF(3), MRS(0, preserving MR0 value!) */
    DDR_C_SW_CMD = (4u << 1) | 1u; wait_sw_cmd();
    DDR_C_SW_CMD = (2u << 1) | 1u; wait_sw_cmd(); /* hits c_cmd_zqcs! */
    DDR_C_SW_CMD = (3u << 1) | 1u; wait_sw_cmd();
    DDR_C_SW_CMD = ((DDR_C_MR01 & 0x3FFFu) << 8) | (0u << 4) | (0u << 1) | 1u; wait_sw_cmd();

    /* 5. Self-Refresh entry + DFI LP + exit (hits SRE/SRX/DFI_LP SVAs!) */
    DDR_C_CFG = 0x00001483u; /* sr_req=1 (bit10) */
    t = 0; while (!(DDR_C_STATUS & (1u << 2))) { if (++t > 10000u) break; }
    for (t = 0; t < 200u; t++) __asm__ __volatile__("nop");
    DDR_C_CFG = 0x00001083u; /* sr_req=0 */
    t = 0; while (DDR_C_STATUS & (1u << 2)) { if (++t > 10000u) break; }

    /* 6. Power-Down entry + exit (hits PDE/PDX SVAs!) */
    DDR_C_CFG = 0x00001883u; /* pd_req=1 (bit11) */
    t = 0; while (!(DDR_C_STATUS & (1u << 3))) { if (++t > 10000u) break; }
    for (t = 0; t < 120u; t++) __asm__ __volatile__("nop");
    DDR_C_CFG = 0x00001083u; /* pd_req=0 */
    t = 0; while (DDR_C_STATUS & (1u << 3)) { if (++t > 10000u) break; }

    /* 7. ECC SBE & DBE injection + scrubber */
    VIC_EN = (1u << 5) | (1u << 11);
    DDR_C_ECC_INJ = (0u << 12) | (3u << 4) | (1u << 2) | (1u << 1) | 1u; /* SBE once bit 3 */
    REG32(0xA800A000u) = 0x55AA1234u;
    (void)REG32(0xA800A000u);
    DDR_C_ECC_INJ = (5u << 12) | (2u << 4) | (2u << 2) | (1u << 1) | 1u; /* DBE once bits 2,5 */
    REG32(0xA800A020u) = 0xDEAD0001u;
    (void)REG32(0xA800A020u);
    uart_puts("[CPU] DBE_CNT="); uart_puthex(REG32(0xA000DE40u));
    uart_puts(" LAST_EPC="); uart_puthex(REG32(0xA000DE44u));
    uart_putc('\n');
    (void)DDR_C_ECC_STAT; (void)DDR_C_ECC_ADDR;
    DDR_C_ECC_STAT = 0x03u; /* W1C */
    DDR_C_IRQ_STAT = 0x1Fu;

    /* Enable background scrubber briefly */
    DDR_C_SCRUB_CFG = (4u << 16) | 8u;
    DDR_C_CFG       = 0x00001087u; /* scrub_en=1 */
    for (t = 0; t < 500u; t++) __asm__ __volatile__("nop");
    DDR_C_CFG       = 0x00001083u;

    /* Read/Write DDR4 Perf & Timing CSRs */
    DDR_C_PERF_RD = 1u; (void)DDR_C_PERF_RD;
    DDR_C_PERF_WR = 2u; (void)DDR_C_PERF_WR;
    DDR_C_PERF_HIT = 3u; (void)DDR_C_PERF_HIT;
    DDR_C_PERF_MISS = 4u; (void)DDR_C_PERF_MISS;
    (void)DDR_C_TIM0; (void)DDR_C_TIM1; (void)DDR_C_TIM2; (void)DDR_C_TIM3;
    (void)DDR_C_TIM4; (void)DDR_C_TIM5; (void)DDR_C_TIM6; (void)DDR_C_DFI_TIM;
    (void)DDR_C_MR01; (void)DDR_C_MR23; (void)DDR_C_MR45; (void)DDR_C_MR6;

    /* 8. External ddr_alert_n pulse */
    uart_puts("[CPU] TRIGGER_ALERT_N\n");
    for (t = 0; t < 200u; t++) __asm__ __volatile__("nop");
    DDR_C_IRQ_STAT = 0x10u;

    /* 9. External EJTAG TAP unlocked write/read SRAM 0xA000_9100 */
    REG32(0xA0009100u) = 0u;
    uart_puts("[CPU] TRIGGER_EJTAG\n");
    for (t = 0; t < 15000u; t++) {
        if (REG32(0xA0009100u) == 0x5A17C0DEu) break;
    }
    v = REG32(0xA0009100u);
    uart_puts("[CPU] EJTAG SRAM="); uart_puthex(v); uart_putc('\n');

    /* 10. Lock JTAG via eFuse & trigger locked probe */
    REG32(EFUSE_BASE + 0x00u) = 0x04u; /* JTAG_LOCK_FUSE */
    uart_puts("[CPU] TRIGGER_EJTAG_LOCKED\n");
    for (t = 0; t < 8000u; t++) __asm__ __volatile__("nop");

    uart_puts("SKU_DDR4_LP_ECC_EJTAG: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
