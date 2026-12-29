/* =============================================================================
 * Workload 12 (P2 — Fabric Multi-Master Arbitration, DDR4 IP/Status, Peripherals & WDT):
 *   100% pure-hardware stimulus on frozen Dual-Core Gateway ASIC SKU:
 *   1. DDR4 16-Bank x 11-Row (128 MiB) open_row & map_mode sweep (0xA800_0000..0xAFFF_FFFF)
 *   2. apb_ddr4_status SBE irq_ecc_corr (DDR_C_IRQ_EN[1]=1) + 40-bit ECC inj_mask &
 *      ecc_err_addr sweep across all 40 x40 DQ+ECC lanes
 *   3. ddr4c_cmd_queue rw_batch_limit=1 R/W turnaround + ddr4c_maint_seq SW_CMD ZQCL
 *      (type=1) & default (type=5) + ddr4phy_train_engine stage-subset transitions
 *      (0-stage, WLVL-only, WLVL+RDEYE, WLVL+WREYE, GATE+WREYE, MR3[2]=1 RDEYE) +
 *      idle DDR4 controller & PHY CSR toggle/restore sweep
 *   4. Multi-master concurrent crossbar arbitration + axi_sram W_WAIT_RD +
 *      mips_soc_impl mem_q_mem (Core0 + Core1 + DMA concurrent uncached stores) +
 *      EJTAG P2 TAP stimulus (0x0400_0000, 0x8800_0040, 0xA800_0040, S2/S4 writes,
 *      u_l2_cache clean-hit uncached write invalidation, jtag_q_mem snoop queue)
 *   5. Peripheral corners:
 *      - eth_mac_top: false-SFD (RR_SFD->RR_IDLE), len=0 TX BD (TX_IDLE->TX_DONE),
 *        no-CRC unpadded TX BD at 0x0FFF_FE00 (TX_PUSH->TX_DONE + RXE CRC err +
 *        rx_bd_idx+1 + eth_m_araddr/awaddr toggles), no-CRC padded TX BD (TX_PAD->TX_DONE)
 *      - apb_i2c_master: STA|STO (ST_STA_C->ST_STO_A), STA-only (ST_STA_C->ST_DONE),
 *        external open-drain arbitration loss (ST_BIT_C->ST_DONE, sr_al=1)
 *      - apb_axi_dma: unaligned SG head ERR_DESC, direct len=0, SG len=0
 *      - apb_uart_16550: false-start glitch (RX_START->RX_IDLE), stick & even parity
 *        RX errors, DLL=2 baud_cnt+1, 7-bit LCR, IER/DLM/LCR/MCR/SCR reads
 *      - apb_vic (edge mode + EN/SOFT reads), apb_timer (VAL write + CTRL toggle),
 *        apb_crypto_engine & qspi_cmd_behavioral RW register/FIFO toggle sweeps,
 *        u_s1_apb_guard r_timer/w_timer & APB address toggle sweep + WDT warm reboot
 * ============================================================================= */
#include "sku_common.h"

#define BOOT_STAGE_REG      REG32(BOOT_STAT_BASE + 0x00u)
#define BOOT_FAIL_REG       REG32(BOOT_STAT_BASE + 0x04u)
#define BOOT_CAUSE_REG      REG32(BOOT_STAT_BASE + 0x08u)

#define SOC_DDR4_CTRL       REG32(APB_VA + 0x600Cu)

#define DDR_PHY_ID          REG32(APB_VA + 0x6180u)
#define DDR_PHY_BIST_CFG    REG32(APB_VA + 0x618Cu)
#define DDR_PHY_BIST_ERR    REG32(APB_VA + 0x6190u)
#define DDR_PHY_VREF_CFG    REG32(APB_VA + 0x6194u)
#define DDR_PHY_LANE_SEL    REG32(APB_VA + 0x6198u)
#define DDR_PHY_LANE_DLY    REG32(APB_VA + 0x619Cu)
#define DDR_PHY_VT_CFG      REG32(APB_VA + 0x61A4u)

#define QCMD_CTRL           REG32(QSPI_BASE + 0x020u)
#define QCMD_STATUS         REG32(QSPI_BASE + 0x024u)
#define QCMD_CLK_DIV        REG32(QSPI_BASE + 0x028u)
#define QCMD_CS_CTRL        REG32(QSPI_BASE + 0x02Cu)
#define QCMD_IRQ_EN         REG32(QSPI_BASE + 0x030u)
#define QCMD_IRQ_STATUS     REG32(QSPI_BASE + 0x034u)
#define QCMD_TIMEOUT        REG32(QSPI_BASE + 0x038u)
#define QCMD_LUT(i)         REG32(QSPI_BASE + 0x040u + ((i) * 4u))
#define QCMD_TRIG           REG32(QSPI_BASE + 0x120u)
#define QCMD_ADDR           REG32(QSPI_BASE + 0x124u)
#define QCMD_LEN            REG32(QSPI_BASE + 0x128u)
#define QCMD_TX_FIFO        REG32(QSPI_BASE + 0x130u)
#define QCMD_RX_FIFO        REG32(QSPI_BASE + 0x134u)

#define C1_FAB_GO           REG32(0xA000DCA0u)
#define C1_FAB_DONE         REG32(0xA000DCA4u)

static void run_phy_train_cfg(uint32_t ctrl_val) {
    DDR_PHY_CTRL = ctrl_val;
    uint32_t guard = 60000u;
    while (--guard != 0u) {
        uint32_t st = DDR_PHY_STATUS;
        if (st & 0x08u) break; /* sts_train_done */
    }
}

static void run_sw_cmd(uint32_t cmd_type) {
    DDR_C_SW_CMD = ((cmd_type & 0x7u) << 1) | 1u;
    uint32_t guard = 20000u;
    while ((DDR_C_SW_CMD & 1u) != 0u && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
}

static void i2c_wait_tip_clear(void) {
    uint32_t guard = 40000u;
    while ((I2C_SR & 0x02u) != 0u && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
}

static void qcmd_wait_idle(void) {
    uint32_t guard = 60000u;
    while ((QCMD_STATUS & 1u) != 0u && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
}

static void core1_fabric_worker(uint32_t arg) {
    (void)arg;
    while (C1_FAB_GO == 0u) {
        __asm__ __volatile__("nop");
    }
    /* Tight concurrent uncached SRAM stores + loads to hit axi_sram W_WAIT_RD
     * and mips_soc_impl mem_q_mem (mem_p0_v && mem_p1_v) alongside Core 0 & DMA! */
    volatile uint32_t *p = (volatile uint32_t *)0xA0015000u;
    uint32_t acc = 0u;
    for (uint32_t r = 0; r < 48u; r++) {
        p[0] = 0xFFFFFFFFu;
        p[1] = 0x00000000u;
        p[2] = 0xAAAA5555u;
        p[3] = 0x5555AAAAu;
        acc ^= p[0] + p[2];
    }
    (void)acc;
    C1_FAB_DONE = 1u;
    while (1) {
        __asm__ __volatile__("wait");
    }
}

void core0_main(void) {
    uart_init();

    /* Step 0: Post-WDT Warm Reboot Verification */
    if (WDT_STATUS & 1u) {
        if (BOOT_FAIL_REG != 0x5032CAFEu) {
            fail_halt("P2_BOOT_MAGIC_LOST", BOOT_FAIL_REG, 0x5032CAFEu);
        }
        WDT_STATUS     = 1u;
        BOOT_FAIL_REG  = 0u;
        BOOT_CAUSE_REG = 0x3u;
        uart_puts("[SKU12] Post-WDT warm reboot verified!\n");
        uart_puts("SKU_P2_FABRIC_DDR4_PERIPH_RAS: PASS\n");
        MAILBOX_EXIT = MAILBOX_PASS;
        for (;;) { }
    }

    uart_puts("[SKU12] P2 Fabric, DDR4 IP/Status, Peripherals & WDT Closure...\n");
    ddr4_wait_ready_and_train();

    /* Install SRAM exception skip stub so intentional DBE (SLVERR -> ExcCode=7) skips EPC+4 (or +8 if BD).
     * Keep counter at 0xA000DE80 well clear of dbe_stub[0..17] (0xA000DE00..0xA000DE44)! */
    volatile uint32_t *dbe_stub = (volatile uint32_t *)0xA000DE00u;
    REG32(0xA000DE80u) = 0u;
    dbe_stub[0]  = 0x3C1BA000u; /* lui   $k1, 0xA000 */
    dbe_stub[1]  = 0x377BDE80u; /* ori   $k1, $k1, 0xDE80 */
    dbe_stub[2]  = 0x8F7A0000u; /* lw    $k0, 0($k1) */
    dbe_stub[3]  = 0x275A0001u; /* addiu $k0, $k0, 1 */
    dbe_stub[4]  = 0xAF7A0000u; /* sw    $k0, 0($k1) */
    dbe_stub[5]  = 0x401B6800u; /* mfc0  $k1, $13 (Cause) */
    dbe_stub[6]  = 0x401A7000u; /* mfc0  $k0, $14 (EPC) */
    dbe_stub[7]  = 0x07600002u; /* bltz  $k1, +8 (if BD==1, add extra 4) */
    dbe_stub[8]  = 0x275A0004u; /* addiu $k0, $k0, 4 (delay slot: always +4) */
    dbe_stub[9]  = 0x10000002u; /* b     +8 */
    dbe_stub[10] = 0x00000000u; /* nop */
    dbe_stub[11] = 0x275A0004u; /* addiu $k0, $k0, 4 (BD==1: total +8) */
    dbe_stub[12] = 0x409A7000u; /* mtc0  $k0, $14 */
    dbe_stub[13] = 0x00000000u; /* nop */
    dbe_stub[14] = 0x00000000u; /* nop */
    dbe_stub[15] = 0x00000000u; /* nop */
    dbe_stub[16] = 0x42000018u; /* eret */
    dbe_stub[17] = 0x00000000u; /* nop */
    EXC_HOOK_C0_GEN = 0xA000DE00u;

    /* ---------------------------------------------------------------------
     * Step 1: DDR4 16-Bank x 11-Row open_row Sweep + map_mode Toggle
     *   Run with ECC=0 and PREA across map_mode changes so uninitialized RMW
     *   never spuriously trips ECC DBE.
     * --------------------------------------------------------------------- */
    static const uint32_t row_pats[4] = { 0x7FFu, 0x2AAu, 0x555u, 0x000u };
    DDR_C_CFG = 0x00001081u; /* zqcs=1, fast_init=1, ecc=0, init=1 */
    uint32_t orig_map = DDR_C_ADDR_MAP;
    for (uint32_t mode = 0; mode < 2u; mode++) {
        run_sw_cmd(4u); /* PREA before changing map_mode */
        DDR_C_ADDR_MAP = (mode == 0u) ? (orig_map & ~0x3u) : ((orig_map & ~0x3u) | 0x2u);
        for (uint32_t rp = 0; rp < 4u; rp++) {
            uint32_t row11 = row_pats[rp];
            for (uint32_t b16 = 0; b16 < 16u; b16++) {
                uint32_t addr = 0xA8000000u | (row11 << 16) | (b16 << 12) | ((b16 & 7u) << 5);
                REG32(addr) = (rp & 1u) ? 0x00000000u : 0xFFFFFFFFu;
                (void)REG32(addr);
            }
        }
    }
    run_sw_cmd(4u);
    DDR_C_ADDR_MAP = orig_map;

    /* Pre-scrub the 40 target 32B BL8 lines with valid all-zero data+checkbits (0,0) */
    for (uint32_t bit = 0; bit < 40u; bit++) {
        uint32_t off = ((bit * 0x00211040u) & 0x07FFFFE0u);
        uint32_t va  = 0xA8000000u | off;
        for (uint32_t w = 0; w < 8u; w++) {
            REG32(va + (w * 4u)) = 0u;
        }
    }
    /* Also pre-scrub Step 3 & Step 4 & Step 6 target DDR4 ranges with valid all-zero ECC */
    for (uint32_t k = 0; k < 16u; k++) {
        uint32_t a1 = 0xA8001000u + (k * 0x1000u);
        uint32_t a2 = 0xA8021000u + (k * 0x1000u);
        for (uint32_t w = 0; w < 8u; w++) {
            REG32(a1 + (w * 4u)) = 0u;
            REG32(a1 + 0x10000u + (w * 4u)) = 0u;
            REG32(a2 + (w * 4u)) = 0u;
            REG32(a2 + 0x10000u + (w * 4u)) = 0u;
        }
    }
    for (uint32_t w = 0; w < 8u; w++) {
        REG32(0xA8020000u + (w * 4u)) = 0u;
        REG32(0xA8000000u + (w * 4u)) = 0u;
        REG32(0xA8000040u + (w * 4u)) = 0u;
        REG32(0xA8000400u + (w * 4u)) = 0u;
        REG32(0xAFFFC000u + (w * 4u)) = 0u;
        REG32(0xAFFFC020u + (w * 4u)) = 0u;
        REG32(0xAFFFFFE0u + (w * 4u)) = 0u;
    }
    for (uint32_t i = 0; i < 16u; i++) {
        REG32(0xAFFFFE00u + (i * 4u)) = 0u;
    }
    DDR_C_CFG = 0x00001083u; /* Re-enable ECC=1 */

    /* ---------------------------------------------------------------------
     * Step 2: apb_ddr4_status SBE irq_ecc_corr + 40-Bit SBE & DBE inj_mask Sweep
     * --------------------------------------------------------------------- */
    uint32_t orig_irq_en = DDR_C_IRQ_EN;
    DDR_C_IRQ_STAT = 0x1Fu;
    DDR_C_ECC_STAT = 0x03u;
    SOC_DDR4_CTRL  = 0x01u;
    DDR_C_IRQ_EN   = 0x1Fu; /* Enable bit 1 (irq_ecc_corr) -> apb_ddr4_status.ecc_correctable_error! */

    uint32_t saw_corr_stat = 0u;
    for (uint32_t bit = 0; bit < 40u; bit++) {
        uint32_t bit2 = (bit + 1u) % 40u;
        uint32_t off  = ((bit * 0x00211040u) & 0x07FFFFE0u);
        uint32_t va   = 0xA8000000u | off;
        /* 1-shot SBE injection on `bit` */
        DDR_C_ECC_INJ = 0x03u | (0x1u << 2) | (bit << 4) | (bit2 << 12);
        REG32(va) = (bit & 1u) ? 0xAAAA5555u : 0x5555AAAAu;
        (void)REG32(va);
        if (SOC_DDR4_STAT & 0x10u) {
            saw_corr_stat = 1u;
        }
        (void)DDR_C_ECC_STAT;
        (void)DDR_C_ECC_ADDR;
        DDR_C_IRQ_STAT = 0x1Fu;
        DDR_C_ECC_STAT = 0x03u;
        (void)SOC_DDR4_STAT;

        /* Also exercise 1-shot DBE injection on `(bit, bit2)` (caught cleanly by dbe_stub!) */
        DDR_C_ECC_INJ = 0x03u | (0x2u << 2) | (bit << 4) | (bit2 << 12);
        REG32(va) = (bit & 1u) ? 0x13579BDFu : 0x2468ACE0u;
        __asm__ __volatile__("nop" ::: "memory");
        (void)REG32(va);
        __asm__ __volatile__("nop" ::: "memory");
        (void)SOC_DDR4_STAT;
        (void)SOC_DDR4_ERR;
        DDR_C_IRQ_STAT = 0x1Fu;
        DDR_C_ECC_STAT = 0x03u;
        SOC_DDR4_CTRL  = 0x01u;
        /* Restore clean (0, 0) ECC codeword on va with ecc=0 so RMW read does not fault */
        DDR_C_CFG = 0x00001081u;
        REG32(va) = 0u;
        DDR_C_CFG = 0x00001083u;
    }
    SOC_DDR4_CTRL = 0x07u;
    (void)SOC_DDR4_VER;
    (void)SOC_DDR4_ERR;
    (void)REG32(APB_VA + 0x6010u); /* default prdata arm */
    DDR_C_IRQ_EN = orig_irq_en;
    if (!saw_corr_stat) {
        fail_halt("DDR4_STAT_SBE_CORR", SOC_DDR4_STAT, 0x17u);
    }

    /* ---------------------------------------------------------------------
     * Step 3: ddr4c_cmd_queue batch_limit=1 R/W Switch + SW_CMD ZQCL/default
     *         + PHY Train Stage Subsets + BIST / CWL=11 DBYTE Closure + Idle CSRs
     * --------------------------------------------------------------------- */
    uint32_t orig_qos = DDR_C_QOS_CFG;
    DDR_C_QOS_CFG = (1u << 24) | 0x00040202u; /* rw_batch_limit = 1 */
    /* Launch concurrent DMA DDR4 reads alongside Core 0 row-miss DDR4 writes
     * so cmd_queue holds opposite R & W entries simultaneously on CAS pop (lines 419-420)! */
    DMA_GLOBAL_CTRL = 1u;
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x08021000u;
    DMA_CH_REG(0u, 0x08u) = 0x00017000u;
    DMA_CH_REG(0u, 0x0Cu) = 256u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    for (uint32_t k = 0; k < 16u; k++) {
        uint32_t a_wr0 = 0xA8001000u + (k * 0x1000u);
        uint32_t a_wr1 = a_wr0 + 0x10000u; /* same bank, different row -> PRE+ACT stall in cmd_queue */
        uint32_t a_rd  = 0xA8021000u + (k * 0x1000u);
        REG32(a_wr0) = 0xCAFE0000u | k;
        REG32(a_wr1) = 0xBEEF0000u | k;
        (void)REG32(a_rd);
        (void)REG32(a_rd + 0x10000u);
    }
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {}
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DDR_C_QOS_CFG = orig_qos;

    /* Exercise ddr4phy_dbyte_lane rem_wr_dq[47:16] & nxt_rem_dq[47:16] (eff_tx_phase=3 via idle CWL=11)
     * across all 5 DBYTE lanes (32-bit data + 8-bit SECDED checkbits) with zero DRAM bus traffic: */
    {
        static const uint32_t cwl_pats[10] = {
            0xFFFFFFFFu, 0x00000001u, 0x00000002u, 0x00000004u, 0x00000008u,
            0x00000010u, 0x00000020u, 0x00000040u, 0x00000080u, 0x00000000u
        };
        uint32_t orig_t3 = DDR_C_TIM3;
        for (uint32_t pi = 0; pi < 10u; pi++) {
            uint32_t pv = cwl_pats[pi];
            for (uint32_t w = 0; w < 8u; w++) {
                REG32(0xA8000000u + (w * 4u)) = pv;
            }
            for (volatile uint32_t d = 0; d < 24u; d++) {}
            DDR_C_TIM3 = (orig_t3 & 0x00FFFFFFu) | (11u << 24); /* eff_wl[1:0] = 3 */
            for (volatile uint32_t d = 0; d < 4u; d++) {}
            DDR_C_TIM3 = orig_t3;
        }
    }

    /* SW_CMD type=1 (ZQCL) and type=5 (default NOP ack) */
    run_sw_cmd(1u);
    run_sw_cmd(5u);

    /* PHY Train Stage-Subset FSM Transitions:
     *   bit0=en, bit1=start, bit2=wlvl, bit3=gate, bit4=rdeye, bit5=wreye, bit6=vref */
    run_phy_train_cfg(0x03u);                       /* 0 stages: ST_WAIT_LOCK -> ST_DONE */
    run_phy_train_cfg(0x03u | (1u << 2));           /* WLVL only: ST_WLVL_WAIT_OFF -> ST_DONE */
    run_phy_train_cfg(0x03u | (1u << 2) | (1u << 4)); /* WLVL+RDEYE: ST_WLVL_WAIT_OFF -> ST_RDEYE_MR3_ON */
    run_phy_train_cfg(0x03u | (1u << 2) | (1u << 5)); /* WLVL+WREYE: ST_WLVL_WAIT_OFF -> ST_WREYE_ACT */
    run_phy_train_cfg(0x03u | (1u << 3) | (1u << 5)); /* GATE+WREYE: ST_GATE_WAIT_OFF -> ST_WREYE_ACT */

    uint32_t orig_mr23 = DDR_C_MR23;
    uint32_t mr3_mpr_on = (((orig_mr23 >> 16) & 0x3FFFu) | 0x0004u);
    run_sw_cmd(4u); /* PREA all banks before JEDEC MRS MR3[2]=1 (MPR enable) */
    DDR_C_SW_CMD = (mr3_mpr_on << 8) | (3u << 4) | (0u << 1) | 1u;
    {
        uint32_t mg = 20000u;
        while ((DDR_C_SW_CMD & 1u) != 0u && --mg != 0u) {
            __asm__ __volatile__("nop");
        }
    }
    DDR_C_MR23 = orig_mr23 | (1u << 18);            /* ctrl_cfg_mr3[2] = 1 -> mpr_is_enabled = 1 */
    run_phy_train_cfg(0x03u | (1u << 4));           /* RDEYE with mpr_is_enabled=1: ST_RDEYE_MR3_ON -> ST_RDEYE_RD_CMD */
    DDR_C_MR23 = orig_mr23;
    /* PHY BIST FSM & Timeout Closure (precharge all banks first):
     *   1) BIST_IDLE wait while train_active==1 (Branch 35 (6))
     *   2) BIST_RUN -> BIST_IDLE via cfg_bist_en=0
     *   3) BIST_WAIT -> BIST_IDLE and BIST_WAIT timeout (lines 1669-1673) via mid-flight loopback switch */
    run_sw_cmd(4u);
    DDR_PHY_CTRL = 0x07Fu; /* start training -> train_active=1 */
    DDR_PHY_CTRL = 0x37Du; /* cfg_bist_en=1 while train_active==1 */
    DDR_PHY_CTRL = 0x27Du; /* clear cfg_bist_en=0 */
    {
        uint32_t tg = 60000u;
        while (--tg != 0u && (DDR_PHY_STATUS & 0x08u) == 0u) {}
    }
    {
        uint32_t orig_bcfg = DDR_PHY_BIST_CFG;
        /* BIST_RUN -> BIST_IDLE */
        DDR_PHY_BIST_CFG = (0xACE1u << 16) | 4096u;
        DDR_PHY_CTRL     = 0x37Du; /* cfg_bist_en=1, loopback=1 */
        DDR_PHY_CTRL     = 0x27Du; /* cfg_bist_en=0 mid-BIST_RUN */
        /* BIST_WAIT -> BIST_IDLE & BIST_WAIT timeout (drop IO-loopback beats by switching loopback 0->1) */
        for (uint32_t blen = 4u; blen <= 10u; blen += 2u) {
            DDR_PHY_BIST_CFG = (0xACE1u << 16) | blen;
            DDR_PHY_CTRL     = 0x17Du; /* cfg_bist_en=1, loopback=0 (4-cyc IO pipeline) */
            DDR_PHY_CTRL     = 0x37Du; /* switch loopback=1 while beats in flight -> stalls in BIST_WAIT */
            DDR_PHY_CTRL     = 0x27Du; /* BIST_WAIT -> BIST_IDLE */

            DDR_PHY_CTRL     = 0x17Du;
            DDR_PHY_CTRL     = 0x37Du;
            for (volatile uint32_t d = 0; d < 96u; d++) {} /* let 32-cyc bist_timeout expire -> BIST_DONE */
            (void)DDR_PHY_BIST_ERR;
            DDR_PHY_CTRL     = 0x27Du;
        }
        DDR_PHY_BIST_CFG = orig_bcfg;
    }
    run_phy_train_cfg(0x7Fu);                       /* Restore full calibrated training */

    /* Idle DDR4 Controller & PHY RW CSR save / toggle / restore */
    uint32_t s_t0 = DDR_C_TIM0, s_t1 = DDR_C_TIM1, s_t2 = DDR_C_TIM2, s_t3 = DDR_C_TIM3;
    uint32_t s_t4 = DDR_C_TIM4, s_t5 = DDR_C_TIM5, s_t6 = DDR_C_TIM6, s_df = DDR_C_DFI_TIM;
    uint32_t s_sc = DDR_C_SCRUB_CFG;
    DDR_C_PERF_RD   = 0xFFFFFFFFu; (void)DDR_C_PERF_RD;   DDR_C_PERF_RD   = 0u;
    DDR_C_PERF_WR   = 0xFFFFFFFFu; (void)DDR_C_PERF_WR;   DDR_C_PERF_WR   = 0u;
    DDR_C_PERF_HIT  = 0xFFFFFFFFu; (void)DDR_C_PERF_HIT;  DDR_C_PERF_HIT  = 0u;
    DDR_C_PERF_MISS = 0xFFFFFFFFu; (void)DDR_C_PERF_MISS; DDR_C_PERF_MISS = 0u;
    DDR_C_TIM0 = ~s_t0; (void)DDR_C_TIM0; DDR_C_TIM0 = s_t0;
    DDR_C_TIM1 = ~s_t1; (void)DDR_C_TIM1; DDR_C_TIM1 = s_t1;
    DDR_C_TIM2 = ~s_t2; (void)DDR_C_TIM2; DDR_C_TIM2 = s_t2;
    DDR_C_TIM3 = ~s_t3; (void)DDR_C_TIM3; DDR_C_TIM3 = s_t3;
    DDR_C_TIM4 = ~s_t4; (void)DDR_C_TIM4; DDR_C_TIM4 = s_t4;
    DDR_C_TIM5 = ~s_t5; (void)DDR_C_TIM5; DDR_C_TIM5 = s_t5;
    DDR_C_TIM6 = ~s_t6; (void)DDR_C_TIM6; DDR_C_TIM6 = s_t6;
    DDR_C_DFI_TIM   = ~s_df; (void)DDR_C_DFI_TIM;   DDR_C_DFI_TIM   = s_df;
    DDR_C_SCRUB_CFG = ~s_sc; (void)DDR_C_SCRUB_CFG; DDR_C_SCRUB_CFG = s_sc;

    uint32_t s_bist = DDR_PHY_BIST_CFG, s_vref = DDR_PHY_VREF_CFG, s_vt = DDR_PHY_VT_CFG;
    DDR_PHY_BIST_CFG = 0xFFFFFFFFu; (void)DDR_PHY_BIST_CFG; DDR_PHY_BIST_CFG = 0u; DDR_PHY_BIST_CFG = s_bist;
    DDR_PHY_VREF_CFG = 0x00007F7Fu; (void)DDR_PHY_VREF_CFG; DDR_PHY_VREF_CFG = 0u; DDR_PHY_VREF_CFG = s_vref;
    DDR_PHY_VT_CFG   = 0x00FFFFFFu; (void)DDR_PHY_VT_CFG;   DDR_PHY_VT_CFG   = 0u; DDR_PHY_VT_CFG   = s_vt;
    for (uint32_t ln = 0; ln < 5u; ln++) {
        DDR_PHY_LANE_SEL = ln;
        DDR_PHY_LANE_DLY = 0xFFFFFFFFu;
        (void)DDR_PHY_LANE_DLY;
        (void)DDR_PHY_EYE;
        DDR_PHY_LANE_DLY = 0x00000000u;
    }
    DDR_PHY_LANE_SEL = 0u;
    (void)DDR_PHY_ID;
    (void)DDR_PHY_BIST_ERR;

    /* ---------------------------------------------------------------------
     * Step 4: Concurrent Multi-Master SRAM/Crossbar + mem_q_mem + EJTAG P2
     * --------------------------------------------------------------------- */
    C1_FAB_GO   = 0u;
    C1_FAB_DONE = 0u;
    SMP_C1_ADDR = (uint32_t)&core1_fabric_worker;
    SMP_C1_ARG  = 0u;
    SMP_C1_CTRL = 1u;
    for (volatile uint32_t d = 0; d < 80u; d++) {}

    DMA_GLOBAL_CTRL = 1u;
    /* DMA Ch0 copies 512B in SRAM while Core 0 & Core 1 hammer uncached SRAM stores + loads */
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x00014400u;
    DMA_CH_REG(0u, 0x08u) = 0x00014800u;
    DMA_CH_REG(0u, 0x0Cu) = 512u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    C1_FAB_GO = 1u;

    volatile uint32_t *c0_uc = (volatile uint32_t *)0xA0014000u;
    uint32_t c0_acc = 0u;
    for (uint32_t r = 0; r < 48u; r++) {
        c0_uc[0] = 0xFFFFFFFFu;
        c0_uc[1] = 0x00000000u;
        c0_uc[2] = 0x12345678u;
        c0_uc[3] = 0x87654321u;
        c0_acc  ^= c0_uc[1] + c0_uc[3];
    }
    (void)c0_acc;
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {}
    while (C1_FAB_DONE == 0u) {}

    /* Exercise axi_crossbar low-RAM alias to DDR (0x0002_0000 -> lines 217, 252) on both AR and AW via DMA Ch0 */
    REG32(0xA8020000u) = 0xA5C35A3Cu;
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x00020000u;
    DMA_CH_REG(0u, 0x08u) = 0x00017000u;
    DMA_CH_REG(0u, 0x0Cu) = 16u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {}
    if (REG32(0xA0017000u) != 0xA5C35A3Cu) {
        fail_halt("XBAR_LOW_DDR_ALIAS", REG32(0xA0017000u), 0xA5C35A3Cu);
    }
    REG32(0xA0017000u) = 0x3C5AC3A5u;
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x00017000u;
    DMA_CH_REG(0u, 0x08u) = 0x00020000u;
    DMA_CH_REG(0u, 0x0Cu) = 16u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {}
    if (REG32(0xA8020000u) != 0x3C5AC3A5u) {
        fail_halt("XBAR_LOW_DDR_ALIAS_WR", REG32(0xA8020000u), 0x3C5AC3A5u);
    }

    /* Populate clean line 0x8001_6000 in u_l2_cache, start 2048B DMA copy, and fire TRIGGER_EJTAG_P2 */
    REG32(0xA0016000u) = 0xCAFE1234u;
    REG32(0xA001682Cu) = 0u;
    (void)REG32(0x80016000u);
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x00014000u;
    DMA_CH_REG(0u, 0x08u) = 0x00017000u;
    DMA_CH_REG(0u, 0x0Cu) = 2048u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    uart_puts("[CPU] TRIGGER_EJTAG_P2\n");
    uint32_t ej_g = 80000u;
    while (REG32(0xA001682Cu) != 0xAAAA5555u && --ej_g != 0u) {}
    for (volatile uint32_t d = 0; d < 200u; d++) {}
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {}

    /* ---------------------------------------------------------------------
     * Step 5: DMA Descriptor / Zero-Length Corners (apb_axi_dma)
     * --------------------------------------------------------------------- */
    /* 5a) Unaligned SG descriptor head -> ERR_DESC (lines 304-308) */
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x10u) = 0x00017801u;
    DMA_CH_REG(0u, 0x00u) = 0x03u; /* EN | SG */
    for (volatile uint32_t d = 0; d < 16u; d++) {}
    if ((DMA_CH_REG(0u, 0x14u) & 0x04u) == 0u) {
        fail_halt("DMA_UNALIGN_DESC", DMA_CH_REG(0u, 0x14u), 0x04u);
    }
    DMA_CH_REG(0u, 0x00u) = 0x18u;

    /* 5b) Direct mode len == 0 -> immediate done (lines 327-329) */
    DMA_CH_REG(0u, 0x04u) = 0x00017000u;
    DMA_CH_REG(0u, 0x08u) = 0x00017100u;
    DMA_CH_REG(0u, 0x0Cu) = 0u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    for (volatile uint32_t d = 0; d < 16u; d++) {}
    if ((DMA_CH_REG(0u, 0x14u) & 0x02u) == 0u) {
        fail_halt("DMA_ZERO_LEN_DIRECT", DMA_CH_REG(0u, 0x14u), 0x02u);
    }
    DMA_CH_REG(0u, 0x00u) = 0x18u;

    /* 5c) SG mode descriptor with len == 0 && next == 0 -> immediate done (lines 389-391) */
    volatile uint32_t *sg0 = (volatile uint32_t *)0xA0017800u;
    sg0[0] = 0x00017000u;
    sg0[1] = 0x00017100u;
    sg0[2] = 0u;
    sg0[3] = 0u;
    DMA_CH_REG(0u, 0x10u) = 0x00017800u;
    DMA_CH_REG(0u, 0x00u) = 0x03u;
    while ((DMA_CH_REG(0u, 0x14u) & 0x06u) == 0u) {}
    DMA_CH_REG(0u, 0x00u) = 0x18u;

    /* 5d) Direct mode write to unmapped 0xFFFF_FFFC (DECERR -> toggles soc_peripheral_subsystem.m_awaddr[31:2])
     *     + unmapped APB CSR default arms (lines 457, 484, 528) */
    DMA_CH_REG(0u, 0x04u) = 0x00017000u;
    DMA_CH_REG(0u, 0x08u) = 0xFFFFFFFCu;
    DMA_CH_REG(0u, 0x0Cu) = 4u;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    while ((DMA_CH_REG(0u, 0x14u) & 0x06u) == 0u) {}
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    REG32(DMA_BASE + 0x14u) = 0u;        /* v1_alias write default (apb_axi_dma.v:457) */
    DMA_CH_REG(0u, 0x18u)   = 0u;        /* ch write default (apb_axi_dma.v:484) */
    (void)DMA_CH_REG(0u, 0x28u);         /* ch read default (apb_axi_dma.v:528 + Branch 6 (17)) */

    /* ---------------------------------------------------------------------
     * Step 6: Ethernet MAC Corners (eth_mac_top)
     * --------------------------------------------------------------------- */
    ETH_MODER    = 0xFFFFFFFFu;
    (void)ETH_MODER;
    ETH_MODER    = 0x00000000u;
    ETH_TX_BD_NUM = 4u;
    ETH_INT_SRC  = 0x7Fu;

    /* 6a) External RMII false-SFD pulse -> RR_SFD -> RR_IDLE (line 355) */
    ETH_MODER = 0x00000001u; /* RXEN=1, LOOPBCK=0 */
    uart_puts("[CPU] TRIGGER_RMII_FALSE_SFD\n");
    for (volatile uint32_t d = 0; d < 400u; d++) {}

    /* 6b) TX BD len=0 -> TX_IDLE -> TX_DONE (line 579) */
    ETH_MODER      = 0x00000083u; /* LOOPBCK (bit 7) | TXEN (bit 1) | RXEN (bit 0), PAD=0, CRCEN=0 */
    ETH_BD_PTR(0u)  = 0x00017200u;
    ETH_BD_CTRL(0u) = (0u << 16) | (1u << 15) | (1u << 14) | (1u << 13); /* len=0, RD=1, IRQ=1, WRAP=1 */
    while ((ETH_BD_CTRL(0u) & (1u << 15)) != 0u) {}
    ETH_INT_SRC = 0x7Fu;

    /* 6c) No-CRC unpadded 64B frame from top of DDR4 (0x0FFF_FE00) -> RX BD 4 (WRAP=0!):
     *     Covers TX_PUSH->TX_DONE (line 619), RXE CRC error int_source[3] (line 749),
     *     rx_bd_idx+1 (line 754), and eth_m_araddr/awaddr [27:16] toggles! */
    for (uint32_t i = 0; i < 16u; i++) {
        REG32(0xAFFFFE00u + (i * 4u)) = (i & 1u) ? 0xFFFFFFFFu : 0x12345678u;
    }
    ETH_BD_PTR(4u)  = 0x0FFFC000u;
    ETH_BD_CTRL(4u) = (1u << 15) | (1u << 14); /* EMPTY=1, IRQ=1, WRAP=0! */
    ETH_BD_PTR(5u)  = 0x08000400u;
    ETH_BD_CTRL(5u) = (1u << 15) | (1u << 14) | (1u << 13); /* EMPTY=1, IRQ=1, WRAP=1 */

    ETH_BD_PTR(0u)  = 0x0FFFFE00u;
    ETH_BD_CTRL(0u) = (64u << 16) | (1u << 15) | (1u << 13); /* len=64, PAD=0, CRC=0 */
    uint32_t eth_g = 80000u;
    while ((ETH_BD_CTRL(4u) & (1u << 15)) != 0u && --eth_g != 0u) {}

    /* 6d) No-CRC padded 16B frame (PAD=1, CRC=0) -> TX_PAD -> TX_DONE (line 638) */
    ETH_BD_PTR(0u)  = 0x08000000u;
    ETH_BD_CTRL(0u) = (16u << 16) | (1u << 15) | (1u << 13) | (1u << 12); /* len=16, PAD=1, CRC=0 */
    eth_g = 80000u;
    while ((ETH_BD_CTRL(5u) & (1u << 15)) != 0u && --eth_g != 0u) {}
    ETH_MODER   = 0u;
    ETH_INT_SRC = 0x7Fu;

    /* ---------------------------------------------------------------------
     * Step 7: I2C Master Corners (STA|STO, STA-only, Arbitration Loss)
     * --------------------------------------------------------------------- */
    I2C_CTR     = 0u;
    I2C_PRER_LO = 2u;
    I2C_PRER_HI = 0u;
    I2C_CTR     = 0xC0u; /* EN | IEN */

    /* 7a) STA | STO (no RD/WR) -> ST_STA_C -> ST_STO_A (line 206) */
    I2C_CR = 0xC0u;
    i2c_wait_tip_clear();

    /* 7b) STA only (no RD/WR/STO) -> ST_STA_C -> ST_DONE (line 208) */
    I2C_CR = 0x80u;
    i2c_wait_tip_clear();

    /* 7c) Multi-master arbitration loss: external slave pulls SDA low while master sends 0xFF.
     *     Arm PRER_LO=1 and TXR=0xFF BEFORE TRIGGER_I2C_AL so ST_BIT_C samples SDA ~20 cycles after '\n'! */
    I2C_PRER_LO = 1u;
    I2C_TXR     = 0xFFu;
    uart_puts("[CPU] TRIGGER_I2C_AL\n");
    I2C_CR      = 0x10u; /* WR=1 immediately while i2c_slv_sda_oe==1 (160 cycles) */
    i2c_wait_tip_clear();
    if ((I2C_SR & 0x20u) == 0u) { /* sr_al bit 5 */
        fail_halt("I2C_ARB_LOSS_MISS", I2C_SR, 0x20u);
    }
    for (volatile uint32_t d = 0; d < 160u; d++) {}
    I2C_PRER_LO = 2u;
    I2C_CR      = 0x41u; /* STO | IACK */
    i2c_wait_tip_clear();

    /* ---------------------------------------------------------------------
     * Step 8: VIC, Timer, Crypto, QSPI CMD & UART 16550 Corners
     * --------------------------------------------------------------------- */
    /* apb_vic: edge-triggered pending (line 149 via live timer_int rising edge!) + unmapped read default */
    VIC_EN_CLR   = 0xFFFFFFFFu;
    VIC_SOFT_CLR = 0xFFFFFFFFu;
    VIC_POL      = 0x00000000u;
    VIC_TYPE     = 0xFFFFFFFFu;
    TMR_CTRL     = 0u;
    TMR_INT      = 1u;
    for (volatile uint32_t d = 0; d < 8u; d++) {}
    TMR_LOAD     = 4u;
    TMR_CTRL     = 0x03u; /* enable + IRQ enable -> timer_int rises 0->1 while VIC_TYPE==1! */
    for (volatile uint32_t d = 0; d < 24u; d++) {}
    VIC_SOFT     = 0x00000FFFu;
    (void)VIC_EN;
    (void)VIC_SOFT;
    (void)REG32(VIC_BASE + 0x0FCu); /* unmapped APB read default (apb_vic.v:280) */
    VIC_ACK      = 0xFFFFFFFFu;
    VIC_SOFT_CLR = 0xFFFFFFFFu;
    VIC_TYPE     = 0u;

    /* apb_timer: r_val write (line 73) & r_ctrl upper-bit toggle */
    TMR_CTRL = 0xFFFFFFFFu;
    TMR_VAL  = 0xFFFFFFFFu;
    (void)TMR_VAL;
    TMR_VAL  = 0x00000000u;
    TMR_CTRL = 0x00000000u;
    TMR_INT  = 1u;

    /* apb_mmu_ipi_status:86 + mmu_ipi_shootdown:34 (back-to-back send_valid while busy==1 -> rejected) */
    REG32(MMU_IPI0_BASE + 0x3Cu) = 0x02u; /* block ACK so shootdown stays busy for 16 cycles */
    REG32(MMU_IPI0_BASE + 0x30u) = 0x01u; /* send #1 -> busy=1 */
    REG32(MMU_IPI0_BASE + 0x30u) = 0x01u; /* send #2 while busy=1 -> rejected=1! */
    for (volatile uint32_t d = 0; d < 32u; d++) {}
    REG32(MMU_IPI0_BASE + 0x3Cu) = 0x00u;
    REG32(MMU_IPI0_BASE + 0x38u) = 0x3Fu;
    REG32(MMU_IPI1_BASE + 0x3Cu) = 0x02u;
    REG32(MMU_IPI1_BASE + 0x30u) = 0x01u;
    REG32(MMU_IPI1_BASE + 0x30u) = 0x01u;
    for (volatile uint32_t d = 0; d < 32u; d++) {}
    REG32(MMU_IPI1_BASE + 0x3Cu) = 0x00u;
    REG32(MMU_IPI1_BASE + 0x38u) = 0x3Fu;

    /* apb_crypto_engine: key/din register toggle sweep */
    for (uint32_t off = 0x10u; off <= 0x8Cu; off += 4u) {
        REG32(CRYPTO_BASE + off) = 0xFFFFFFFFu;
        REG32(CRYPTO_BASE + off) = 0x00000000u;
    }

    /* qspi_cmd_behavioral: RW config / LUT / FIFO toggle sweep + empty-TX-FIFO write error (lines 274-275) */
    qcmd_wait_idle();
    QCMD_IRQ_EN  = 0xFFFFFFFFu; (void)QCMD_IRQ_EN;  QCMD_IRQ_EN  = 0u;
    QCMD_CS_CTRL = 0xFFFFFFFFu; (void)QCMD_CS_CTRL; QCMD_CS_CTRL = 0u;
    QCMD_CTRL    = 0xFFFFFFFFu; (void)QCMD_CTRL;    QCMD_CTRL    = 1u;
    QCMD_ADDR    = 0xFFFFFFFFu; (void)QCMD_ADDR;    QCMD_ADDR    = 0u;
    for (uint32_t i = 0; i < 16u; i++) {
        QCMD_LUT(i) = 0xFFFFFFFFu;
        QCMD_LUT(i) = 0x00000000u;
    }
    for (uint32_t i = 0; i < 8u; i++) {
        QCMD_TX_FIFO = (i & 1u) ? 0x00000000u : 0xFFFFFFFFu;
    }
    QCMD_CTRL    = 0x07u; /* Reset TX/RX FIFOs (tx_empty=1) + enable */
    QCMD_CLK_DIV = 0u;
    QCMD_LEN     = 4u;
    QCMD_LUT(0u) = (1u << 17) | 0x02u; /* data_write=1 with empty TX FIFO -> error_r<=1 (lines 274-275) */
    QCMD_TRIG    = 0u;
    qcmd_wait_idle();
    QCMD_IRQ_STATUS = 0xFFFFFFFFu;
    QCMD_CTRL    = 0x07u;

    /* Unmapped APB CSR write default arms across GPIO, PMU, SMP, I2C, ETH, WDT, UART */
    REG32(APB_VA + 0x2008u)   = 0u; /* apb_gpio.v:52 */
    REG32(PMU_BASE + 0x04u)   = 0u; /* apb_pmu.v:243 */
    REG32(APB_VA + 0xD87Cu)   = 0u; /* apb_smp_ctrl.v:109 */
    REG32(APB_VA + 0xD018u)   = 0u; /* apb_i2c_master.v:173 */
    REG32(ETH_BASE + 0x07Cu)  = 0u; /* eth_mac_top.v:530 */
    WDT_VAL                   = 0u; /* apb_wdt.v:81 (VAL is read-only) */
    UART_LSR                  = 0u; /* apb_uart_16550.v:435 */

    /* apb_uart_16550:
     *   1) False-start glitch (RX_START -> RX_IDLE, line 335)
     *   2) Stick-parity RX bad+good pair (LCR=0x3B -> line 350 + RX_PARITY branches)
     *   3) Even-parity RX bad+good pair  (LCR=0x1B -> line 353 + RX_PARITY branches)
     *   4) Odd-parity  RX bad+good pair  (LCR=0x0B -> remaining RX_PARITY branches)
     *   5) DLL=2 (baud_cnt+1, line 135) + 7-bit LCR=0x02 (data_bits=7, line 145) + CSR reads */
    uart_puts("[CPU] TRIGGER_UART_FS\n");
    for (volatile uint32_t d = 0; d < 200u; d++) {}

    uart_puts("[CPU] TRIGGER_UART_SPAR\n");
    UART_LCR = 0x3Bu; /* Set immediately after THR '\n' write (before 128-cyc TB RX delay)! */
    for (volatile uint32_t d = 0; d < 600u; d++) {}
    (void)UART_LSR;
    (void)UART_RBR;
    (void)UART_RBR;
    while ((UART_LSR & 0x40u) == 0u) {}

    UART_LCR = 0x03u;
    uart_puts("[CPU] TRIGGER_UART_EPAR\n");
    UART_LCR = 0x1Bu; /* 8-bit, PEN=1, EPS=1, SP=0 */
    for (volatile uint32_t d = 0; d < 600u; d++) {}
    (void)UART_LSR;
    (void)UART_RBR;
    (void)UART_RBR;
    while ((UART_LSR & 0x40u) == 0u) {}

    UART_LCR = 0x03u;
    uart_puts("[CPU] TRIGGER_UART_OPAR\n");
    UART_LCR = 0x0Bu; /* 8-bit, PEN=1, EPS=0, SP=0 */
    for (volatile uint32_t d = 0; d < 600u; d++) {}
    (void)UART_LSR;
    (void)UART_RBR;
    (void)UART_RBR;
    while ((UART_LSR & 0x40u) == 0u) {}

    /* DLL=2 + DLM read + 7-bit internal loopback + IER/LCR/MCR/default reads */
    UART_LCR = 0x82u; /* DLAB=1, 7-bit */
    UART_DLL = 0x02u;
    UART_DLM = 0x00u;
    (void)UART_DLM;   /* line 539 (dlab=1) */
    UART_LCR = 0x02u; /* DLAB=0, 7-bit (line 145) */
    (void)UART_IER;   /* line 539 (dlab=0) */
    (void)UART_LCR;   /* line 541 */
    UART_MCR = 0x10u; /* internal loopback */
    (void)UART_MCR;   /* line 542 */
    (void)UART_SCR;   /* line 548 */
    UART_THR = 0x2Au;
    for (volatile uint32_t d = 0; d < 600u; d++) {}
    (void)UART_RBR;
    UART_MCR = 0x00u;
    uart_init();

    /* ---------------------------------------------------------------------
     * Step 9: u_s1_apb_guard r_timer / w_timer & APB Address Toggle + WDT Warm Reboot
     * --------------------------------------------------------------------- */
    /* Exercise arbiter_wait stall on S1 APB (< 1056 cycles) while DMA M2 owns S2 Flash */
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x04u) = 0x10000040u;
    DMA_CH_REG(0u, 0x08u) = 0x00017400u;
    DMA_CH_REG(0u, 0x0Cu) = 16u;
    QCMD_CLK_DIV = 4u;
    QCMD_LEN     = 0u;
    QCMD_LUT(0u) = 0x0000009Fu;
    DMA_CH_REG(0u, 0x00u) = 0x01u;
    QCMD_TRIG    = 0u; /* Stalls in u_s1_apb_guard W_BRESP incrementing w_timer! */
    while ((DMA_CH_REG(0u, 0x14u) & 0x6u) == 0u) {}
    qcmd_wait_idle();

    /* Toggle upper APB offset bits on u_s1_apb_guard / u_axi2apb */
    REG32(APB_VA + 0xFFFCu) = 0xFFFFFFFFu;
    (void)REG32(APB_VA + 0xFFFCu);
    REG32(APB_VA + 0x0000u) = 0x00000000u;

    /* Record persistent survival magic in BOOT_FAIL_REG and arm WDT hardware warm reboot!
     * Keep DRAM completely idle during warm reset; launch SRAM-only DMA + I2C + UART + QSPI CMD
     * so warm reset cleanly exercises mid-flight peripheral reset recovery. */
    uart_puts("[SKU12] Arming WDT warm reboot...\n");
    while ((UART_LSR & 0x40u) == 0u) {}

    /* Program all apb_efuse_ctrl words to 1s (+ unmapped default offset + PROG_LOCK pslverr pulse)
     * right before WDT warm reset so periph_rst_n=0 transitions all 688 fuse/key bits 1 -> 0! */
    REG32(EFUSE_BASE + 0x40u) = 0u; /* apb_efuse_ctrl.v:113 default arm */
    for (uint32_t off = 0x04u; off <= 0x3Cu; off += 4u) {
        REG32(EFUSE_BASE + off) = 0xFFFFFFFFu;
    }
    REG32(EFUSE_BASE + 0x00u) = 0x8000001Fu; /* PROG_LOCK | SEC_KEY_LOCK | SEC_BOOT_EN | JTAG_LOCK | LCS=3 */
    REG32(EFUSE_BASE + 0x00u) = 0x00000001u; /* write while PROG_LOCK==1 -> pulses efuse_pslverr 0->1->0 (caught by dbe_stub)! */

    BOOT_STAGE_REG = 0xA5u;
    BOOT_FAIL_REG  = 0x5032CAFEu;

    I2C_PRER_LO = 64u;
    QCMD_CLK_DIV = 64u;
    WDT_LOAD = 256u;
    WDT_CTRL = 1u;

    /* Start SRAM-only SG DMA + slow I2C + slow QSPI CMD + UART TX during final 256 cycles */
    sg0[0] = 0x00014000u;
    sg0[1] = 0x00017000u;
    sg0[2] = 1024u;
    sg0[3] = 0u;
    DMA_CH_REG(0u, 0x00u) = 0x18u;
    DMA_CH_REG(0u, 0x10u) = 0x00017800u;
    DMA_CH_REG(0u, 0x00u) = 0x03u;
    I2C_TXR   = 0xA5u;
    I2C_CR    = 0x90u;
    QCMD_TRIG = 0u;
    UART_THR  = 0x55u;

    for (;;) {
        __asm__ __volatile__("nop");
    }
}
