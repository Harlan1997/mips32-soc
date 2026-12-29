/* =============================================================================
 * Workload 08 (Round 3):
 *   1. Both-Core Exhaustive MIPS32r2 Valid + Illegal-Encoding RI + Trap + Ov +
 *      AdEL/AdES + Full CP0 Register + User-Mode CpU/Privilege Sweep (~115 EXCs/core)
 *   2. DDR4 All-16-Bank (4 BG x 4 BA) 2-Row Sweep under ADDR_MAP=0 & ADDR_MAP=2,
 *      Auto-Precharge (RDA/WRA), FGR 2x/4x, Periodic ZQCS (ST_ZQCS_PRE/ISSUE/WAIT),
 *      Open-Bank Refresh/Self-Refresh (ST_REF_PRE / ST_SR_PRE)
 *   3. DDR4 PHY VT Tracking (vt_state), Hardware PRBS BIST (loopback + non-loopback),
 *      5-Lane Delay Override Toggle (0xAAAA/0x5555), VREF_CFG, & CSR pslverr
 *   4. All 4-Channel AXI DMA SG Descriptor Chains (ch0..ch3 -> all 36 FSM states!) +
 *      Legacy v1 Alias + Busy Guard + All 5 Error Codes (ALIGN/RD/WR/DESC/LIMIT)
 *   5. Peripheral Corners: Dual-Core APB Perf Counters (0x00..0x3C), I2C STA/STO/NACK,
 *      UART 16550 Parity/Break/Trigger Levels, ETH MAC RX Busy Drop + Multi-BD Wrap
 * ============================================================================= */
#include "sku_common.h"

#define R3_EXC_C0   REG32(0xA000DC80u)
#define R3_EXC_C1   REG32(0xA000DC84u)
#define R3_C1_DONE  REG32(0xA000DC88u)

extern void r3_exc_handler_c0(void);
extern void r3_exc_handler_c1(void);
extern uint32_t run_exhaustive_isa_and_ri_sweep(void);

static void run_ddr4_16bank_zqcs_phy_bist(void) {
    uint32_t b, t, saved_cfg, saved_tim4;

    /* 1. apb_ddr4_status full CSR read + W1C control write */
    (void)SOC_DDR4_VER; (void)SOC_DDR4_STAT; (void)SOC_DDR4_ERR;
    REG32(APB_VA + 0x600Cu) = 0x7u;
    (void)REG32(APB_VA + 0x600Cu);

    /* 2. Sweep ALL 16 DDR4 Banks (4 BG x 4 BA) across 2 rows under ADDR_MAP=0 and ADDR_MAP=2!
     * P_AFTER_C = 12 (2b byte + 10b col), so bits [15:12] index {bg, bank} = 0..15,
     * and bit 16+ indexes row! */
    for (uint32_t mode = 0; mode <= 2u; mode += 2u) {
        DDR_C_ADDR_MAP = mode;
        (void)DDR_C_ADDR_MAP;
        for (uint32_t row = 0; row < 2u; row++) {
            uint32_t pat = (row == 0u) ? 0xAAAAAAAAu : 0x55555555u;
            for (b = 0; b < 16u; b++) {
                uint32_t a = 0xA8200000u + (row << 17) + (b << 12) + (b << 3);
                REG32(a) = pat ^ b;
            }
            for (b = 0; b < 16u; b++) {
                uint32_t a = 0xA8200000u + (row << 17) + (b << 12) + (b << 3);
                (void)REG32(a);
            }
        }
    }
    DDR_C_ADDR_MAP = 0u;

    /* 3. Auto-Precharge (RDA / WRA) + QoS CSR toggle */
    saved_cfg = DDR_C_CFG;
    DDR_C_QOS_CFG = 0x04100802u;
    (void)DDR_C_QOS_CFG;
    DDR_C_CFG = saved_cfg | (1u << 4); /* auto_precharge = 1 */
    for (b = 0; b < 4u; b++) {
        REG32(0xA8300000u + (b << 12)) = 0xCAFE0000u + b;
        (void)REG32(0xA8300000u + (b << 12));
    }

    /* 4. Open-Bank Self-Refresh (hits ST_SR_PRE -> ST_SR_ENTER -> ST_SR_ACTIVE -> ST_SR_EXIT) */
    DDR_C_CFG = saved_cfg; /* open-page policy */
    REG32(0xA8310000u) = 0x12345678u; /* leave bank 0 open! */
    DDR_C_CFG = saved_cfg | (1u << 10); /* sr_req = 1 while bank open */
    t = 0; while (!(DDR_C_STATUS & (1u << 2))) { if (++t > 20000u) break; }
    DDR_C_CFG = saved_cfg;
    t = 0; while (DDR_C_STATUS & (1u << 2)) { if (++t > 20000u) break; }

    /* 5. Fast FGR 2x & 4x + 128-Refresh Periodic ZQCS (hits ST_REF_PRE & ST_ZQCS_PRE/ISSUE/WAIT!) */
    saved_tim4 = DDR_C_TIM4;
    /* tRFC is low 16b (420 CK = 105 DFI); set tREFI = 480 DFI -> eff_trefi(4x)=120 DFI (>105 DFI!) */
    DDR_C_TIM4 = (480u << 16) | (saved_tim4 & 0xFFFFu);
    DDR_C_CFG  = saved_cfg | (1u << 12) | (1u << 5); /* zqcs_en=1, fgr=1 (2x) */
    for (t = 0; t < 300u; t++) __asm__ __volatile__("nop");
    DDR_C_CFG  = saved_cfg | (1u << 12) | (2u << 5); /* zqcs_en=1, fgr=2 (4x -> 120 DFI/ref) */
    /* Perform periodic bank-opening accesses during 135 refreshes (~16,500 DFI cycles)
     * so BOTH ST_REF_PRE and ST_ZQCS_PRE (with any_bank_open=1) fire! */
    for (t = 0; t < 2400u; t++) {
        if ((t & 31u) == 0u) REG32(0xA8320000u + ((t & 0x1E0u) << 7)) = t;
    }
    DDR_C_TIM4 = saved_tim4;
    DDR_C_CFG  = saved_cfg;

    /* 6. DDR4 PHY CSRs + VT Tracking (vt_state) + Hardware PRBS BIST + 5-Lane Delay Override */
    (void)REG32(APB_VA + 0x6180u); /* PHY_ID */
    REG32(APB_VA + 0x6194u) = (40u << 8) | 40u; /* VREF_CFG */
    (void)REG32(APB_VA + 0x6194u);

    /* VT Tracking: interval = 8, step_limit = 4, vt_track_en (bit7) = 1 */
    REG32(APB_VA + 0x61A4u) = (4u << 16) | 8u;
    DDR_PHY_CTRL = (1u << 7) | 1u;
    for (t = 0; t < 400u; t++) __asm__ __volatile__("nop");
    (void)REG32(APB_VA + 0x61A4u);

    /* Hardware PHY BIST (internal loopback = 1 -> PASS) */
    REG32(APB_VA + 0x618Cu) = (0x5A5Au << 16) | 16u;
    (void)REG32(APB_VA + 0x618Cu);
    DDR_PHY_CTRL = (1u << 9) | (1u << 8) | 1u;
    t = 0; while (!(DDR_PHY_STATUS & (1u << 8))) { if (++t > 10000u) break; }
    (void)REG32(APB_VA + 0x6190u); /* BIST_ERR */
    DDR_PHY_CTRL = 1u;

    /* Hardware PHY BIST (seed=0, len=0 default arms, loopback=0 -> error/timeout arm) */
    REG32(APB_VA + 0x618Cu) = 0u;
    DDR_PHY_CTRL = (1u << 8) | 1u;
    t = 0; while (!(DDR_PHY_STATUS & (1u << 8))) { if (++t > 10000u) break; }
    (void)REG32(APB_VA + 0x6190u);
    DDR_PHY_CTRL = 1u;

    /* Per-lane delay override toggle across all 5 lanes (0..4) + out-of-range lane 7 */
    DDR_PHY_CTRL = (1u << 10) | 1u; /* csr_delay_override = 1 */
    for (uint32_t ln = 0; ln < 6u; ln++) {
        REG32(APB_VA + 0x6198u) = ln;
        (void)REG32(APB_VA + 0x6198u);
        REG32(APB_VA + 0x619Cu) = 0xAAAAAAAAu;
        (void)REG32(APB_VA + 0x619Cu);
        REG32(APB_VA + 0x619Cu) = 0x55555555u;
        (void)REG32(APB_VA + 0x619Cu);
        (void)DDR_PHY_EYE;
    }
    DDR_PHY_CTRL = 1u; /* restore trained delays! */
    for (uint32_t ln = 0; ln < 5u; ln++) {
        REG32(APB_VA + 0x6198u) = ln;
        (void)REG32(APB_VA + 0x619Cu);
    }

    /* Intentional invalid CTRL CSR (0x6170) & invalid PHY CSR (0x61A8) -> pslverr -> DBE skipped! */
    (void)REG32(APB_VA + 0x6170u);
    __asm__ __volatile__("nop" ::: "memory");
    (void)REG32(APB_VA + 0x61A8u);
    __asm__ __volatile__("nop" ::: "memory");
}

static void run_dma_all_4ch_sg_and_errors(void) {
    uint32_t ch, t;

    DMA_GLOBAL_CTRL = 1u;
    for (uint32_t i = 0; i < 16u; i++) REG32(0xA000A000u + i * 4u) = 0xA5A50000u + i;

    /* 1. Legacy v1 alias on Ch0 (0x00=SRC, 0x04=DST, 0x08=LEN, 0x0C=CTRL) */
    REG32(DMA_BASE + 0x00u) = 0x0000A000u;
    REG32(DMA_BASE + 0x04u) = 0x0000A100u;
    REG32(DMA_BASE + 0x08u) = 8u;
    (void)REG32(DMA_BASE + 0x00u); (void)REG32(DMA_BASE + 0x04u); (void)REG32(DMA_BASE + 0x08u);
    REG32(DMA_BASE + 0x0Cu) = 0x05u;
    /* Busy-reprogram attempt while Ch0 running */
    REG32(DMA_BASE + 0x00u) = 0x0000BEE0u;
    t = 0; while (!(DMA_CH_REG(0, 0x14u) & 0x02u)) { if (++t > 20000u) break; }
    (void)REG32(DMA_BASE + 0x0Cu);
    DMA_CH_REG(0, 0x00u) = 0x08u;

    /* 2. Run 2-descriptor Scatter-Gather chain on ALL 4 CHANNELS (ch0..ch3 -> all 36 FSM states!) */
    for (ch = 0; ch < 4u; ch++) {
        uint32_t d0 = 0xA000A400u + ch * 0x40u;
        uint32_t d1 = d0 + 0x10u;
        REG32(d0 + 0x00u) = 0x0000A000u;
        REG32(d0 + 0x04u) = 0x0000A200u + ch * 0x40u;
        REG32(d0 + 0x08u) = 8u;
        REG32(d0 + 0x0Cu) = (d1 & 0x1FFFFFFFu);
        REG32(d1 + 0x00u) = 0x0000A008u;
        REG32(d1 + 0x04u) = 0x0000A208u + ch * 0x40u;
        REG32(d1 + 0x08u) = 8u;
        REG32(d1 + 0x0Cu) = 0u;

        DMA_CH_REG(ch, 0x10u) = (d0 & 0x1FFFFFFFu);
        DMA_CH_REG(ch, 0x00u) = 0x07u; /* EN | SG | INT_EN */
        t = 0; while (!(DMA_CH_REG(ch, 0x14u) & 0x06u)) { if (++t > 30000u) break; }
        /* Read all per-channel status & telemetry CSRs (+0x00..+0x24) */
        for (uint32_t off = 0; off <= 0x24u; off += 4u) (void)DMA_CH_REG(ch, off);
        DMA_CH_REG(ch, 0x00u) = 0x18u;
    }

    /* 3. All 5 DMA Error Codes:
     *    a) ERR_ALIGN (1): unaligned SRC
     *    b) ERR_AXI_READ (2): SRC = 0x3000_0000 (DECERR)
     *    c) ERR_AXI_WRITE (3): DST = 0x3000_0000 (DECERR)
     *    d) ERR_DESC (4): SG descriptor with unaligned LEN=3 or unmapped DESC_HEAD
     *    e) ERR_DESC_LIMIT (5): self-looping SG descriptor exceeding MAX_DESCRIPTORS=16! */
    /* (a) ERR_ALIGN */
    DMA_CH_REG(0, 0x04u) = 0x0000A001u;
    DMA_CH_REG(0, 0x08u) = 0x0000A100u;
    DMA_CH_REG(0, 0x0Cu) = 8u;
    DMA_CH_REG(0, 0x00u) = 0x05u;
    t = 0; while (!(DMA_CH_REG(0, 0x14u) & 0x06u)) { if (++t > 10000u) break; }
    DMA_CH_REG(0, 0x00u) = 0x18u;

    /* (b) ERR_AXI_READ */
    DMA_CH_REG(1, 0x04u) = 0x30000000u;
    DMA_CH_REG(1, 0x08u) = 0x0000A100u;
    DMA_CH_REG(1, 0x0Cu) = 4u;
    DMA_CH_REG(1, 0x00u) = 0x05u;
    t = 0; while (!(DMA_CH_REG(1, 0x14u) & 0x06u)) { if (++t > 10000u) break; }
    DMA_CH_REG(1, 0x00u) = 0x18u;

    /* (c) ERR_AXI_WRITE */
    DMA_CH_REG(2, 0x04u) = 0x0000A000u;
    DMA_CH_REG(2, 0x08u) = 0x30000000u;
    DMA_CH_REG(2, 0x0Cu) = 4u;
    DMA_CH_REG(2, 0x00u) = 0x05u;
    t = 0; while (!(DMA_CH_REG(2, 0x14u) & 0x06u)) { if (++t > 10000u) break; }
    DMA_CH_REG(2, 0x00u) = 0x18u;

    /* (d) ERR_DESC (descriptor LEN = 3 unaligned, plus unmapped DESC_HEAD = 0x3000_0000) */
    REG32(0xA000A580u) = 0x0000A000u;
    REG32(0xA000A584u) = 0x0000A100u;
    REG32(0xA000A588u) = 3u;
    REG32(0xA000A58Cu) = 0u;
    DMA_CH_REG(3, 0x10u) = 0x0000A580u;
    DMA_CH_REG(3, 0x00u) = 0x07u;
    t = 0; while (!(DMA_CH_REG(3, 0x14u) & 0x06u)) { if (++t > 10000u) break; }
    DMA_CH_REG(3, 0x00u) = 0x18u;

    DMA_CH_REG(3, 0x10u) = 0x30000000u;
    DMA_CH_REG(3, 0x00u) = 0x07u;
    t = 0; while (!(DMA_CH_REG(3, 0x14u) & 0x06u)) { if (++t > 10000u) break; }
    DMA_CH_REG(3, 0x00u) = 0x18u;

    /* (e) ERR_DESC_LIMIT (self-looping descriptor at 0x0000_A5A0 -> hits 16-desc limit!) */
    REG32(0xA000A5A0u) = 0x0000A000u;
    REG32(0xA000A5A4u) = 0x0000A100u;
    REG32(0xA000A5A8u) = 4u;
    REG32(0xA000A5ACu) = 0x0000A5A0u;
    DMA_CH_REG(0, 0x10u) = 0x0000A5A0u;
    DMA_CH_REG(0, 0x00u) = 0x07u;
    t = 0; while (!(DMA_CH_REG(0, 0x14u) & 0x06u)) { if (++t > 40000u) break; }
    DMA_CH_REG(0, 0x00u) = 0x18u;

    DMA_GLOBAL_CTRL = 0u;
    (void)DMA_GLOBAL_CTRL;
    DMA_GLOBAL_CTRL = 1u;
}

static void run_periph_corners(void) {
    uint32_t i, t;

    /* 1. apb_perf_counters: read ALL 16 offsets 0x00..0x3C (Core 0 + VERSION + Core 1 + default!) */
    for (i = 0; i < 16u; i++) (void)REG32(PERF_BASE + i * 4u);

    /* 2. apb_i2c_master: STA-only, WR-only, RD+ACK, RD+NACK, STO-only, IACK */
    I2C_CTR     = 0x00u;
    I2C_PRER_LO = 1u;
    I2C_PRER_HI = 0u;
    (void)I2C_PRER_LO; (void)I2C_PRER_HI;
    I2C_CTR     = 0xC0u; /* EN + IEN */
    /* STA + WR addr (0xA0 write) */
    I2C_TXR = 0xA0u; I2C_CR = 0x90u;
    t = 0; while (I2C_SR & 2u) { if (++t > 10000u) break; }
    /* Repeated STA + WR addr (0xA1 read) */
    I2C_TXR = 0xA1u; I2C_CR = 0x90u;
    t = 0; while (I2C_SR & 2u) { if (++t > 10000u) break; }
    /* RD with ACK (CR = RD) */
    I2C_CR = 0x20u;
    t = 0; while (I2C_SR & 2u) { if (++t > 10000u) break; }
    (void)I2C_RXR;
    /* RD with NACK (CR = RD | ACK) */
    I2C_CR = 0x28u;
    t = 0; while (I2C_SR & 2u) { if (++t > 10000u) break; }
    (void)I2C_RXR;
    /* Standalone STO (CR = STO | IACK) */
    I2C_CR = 0x41u;
    t = 0; while (I2C_SR & 2u) { if (++t > 10000u) break; }
    I2C_CTR = 0x00u;

    /* 3. apb_uart_16550: loopback with all 4 FCR trigger levels, 5/6/7/8-bit, odd/even/stick parity, break! */
    static const uint8_t fcr_trigs[4] = { 0x07u, 0x47u, 0x87u, 0xC7u };
    static const uint8_t lcr_modes[5] = { 0x00u, 0x09u, 0x1Bu, 0x2Bu, 0x3Fu };
    UART_MCR = 0x1Fu; /* loopback + all modem control bits */
    UART_IER = 0x0Fu;
    for (i = 0; i < 4u; i++) {
        UART_FCR = fcr_trigs[i];
        UART_LCR = lcr_modes[i];
        UART_THR = 0x55u ^ i;
        for (t = 0; t < 400u; t++) __asm__ __volatile__("nop");
        (void)UART_IIR; (void)UART_LSR; (void)UART_MSR; (void)UART_RBR;
    }
    /* Break condition (LCR[6]=1) -> triggers BI/FE in loopback RX! */
    UART_LCR = 0x43u;
    for (t = 0; t < 500u; t++) __asm__ __volatile__("nop");
    UART_LCR = 0x03u;
    for (t = 0; t < 300u; t++) __asm__ __volatile__("nop");
    (void)UART_LSR; (void)UART_RBR;
    UART_MCR = 0x00u;
    UART_IER = 0x00u;
    uart_init();

    /* 4. eth_mac_top: RX BUSY drop (RX BD READY=0 while loopback TX sends frame!) + 2-BD non-wrap -> wrap */
    for (i = 0; i < 16u; i++) REG32(0xA0009400u + i * 4u) = 0x55AA0000u + i;
    ETH_TX_BD_NUM  = 4u;
    ETH_INT_MASK   = 0xFFu;
    ETH_INT_SRC    = 0xFFu;
    ETH_BD_PTR(4)  = 0x00009800u;
    ETH_BD_CTRL(4) = (1u << 13); /* READY=0! -> incoming loopback frame triggers RX BUSY drop! */
    ETH_BD_PTR(0)  = 0x00009400u;
    ETH_BD_CTRL(0) = (64u << 16) | (1u << 15) | (1u << 14) | (0u << 13) | (1u << 11); /* WRAP=0 -> advances to BD 1 */
    ETH_BD_PTR(1)  = 0x00009400u;
    ETH_BD_CTRL(1) = (64u << 16) | (1u << 15) | (1u << 14) | (1u << 13) | (1u << 11); /* WRAP=1 */
    ETH_MODER      = (1u << 15) | (1u << 13) | (1u << 10) | (1u << 7) | (1u << 1) | (1u << 0);
    for (t = 0; t < 8000u; t++) {
        if ((ETH_INT_SRC & 0x11u) == 0x11u) break;
    }
    (void)ETH_INT_SRC;
    ETH_INT_SRC = 0xFFu;
    ETH_MODER   = 0xA000u;
}

void core1_main(uint32_t arg) {
    (void)arg;
    EXC_HOOK_C1_GEN = (uint32_t)(uintptr_t)&r3_exc_handler_c1;
    SMP_MBOX_10     = run_exhaustive_isa_and_ri_sweep();
    R3_C1_DONE      = 0xC1600D03u;
    for (;;) {
        __asm__ __volatile__("wait\n\tnop\n\t");
    }
}

void core0_main(void) {
    uint32_t r0, t = 0;
    uart_init();
    uart_puts("[CPU] Workload 08 (Round 3): Full ISA/RI/CP0/16B-DDR4/PHY-BIST/4Ch-DMA start\n");

    ddr4_wait_ready_and_train();

    R3_EXC_C0  = 0;
    R3_EXC_C1  = 0;
    R3_C1_DONE = 0;
    EXC_HOOK_C0_GEN = (uint32_t)(uintptr_t)&r3_exc_handler_c0;

    SMP_C1_ADDR = (uint32_t)(uintptr_t)&core1_main;
    SMP_C1_ARG  = 0x33330003u;
    SMP_C1_CTRL = 1u;

    r0 = run_exhaustive_isa_and_ri_sweep();

    while (R3_C1_DONE != 0xC1600D03u) {
        if (++t > 400000u) fail_halt("R3_C1_TIMEOUT", R3_C1_DONE, 0xC1600D03u);
    }

    run_ddr4_16bank_zqcs_phy_bist();
    run_dma_all_4ch_sg_and_errors();
    run_periph_corners();

    uart_puts("[CPU] R3 EXC C0="); uart_puthex(R3_EXC_C0);
    uart_puts(" C1="); uart_puthex(R3_EXC_C1);
    uart_puts(" R="); uart_puthex(r0 ^ SMP_MBOX_10);
    uart_putc('\n');

    if (R3_EXC_C0 < 100u || R3_EXC_C1 < 100u) {
        fail_halt("R3_EXC_COUNTS", R3_EXC_C0, 100u);
    }

    uart_puts("SKU_R3_ISA_CP0_PERIPH_CORNERS: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
