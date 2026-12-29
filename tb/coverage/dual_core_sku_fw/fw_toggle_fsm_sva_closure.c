/* =============================================================================
 * Workload 09 (Round 4 — Toggle, Remaining FSM States/Transitions & SVA Closure):
 *   1. Both-Core Full 31-GPR ($1..$31) + Dual-Read-Port + CP0 + EJTAG DEPC/DESAVE
 *      4-pass 0xFFFFFFFF -> 0x00000000 -> 0xFFFFFFFF -> 0x00000000 Toggle Sweep
 *   2. Both-Core Full 64-Entry TLB 4-pass All-Bits (VPN2/ASID/Mask/Lo0/Lo1/G)
 *      0 -> 1 -> 0 -> 1 -> 0 + TLBR Readback Toggle Sweep
 *   3. AXI Fabric All-Master (C0 M1, C1 M5, DMA M2, EJTAG TAP) Address/Data
 *      0xFFFFFFFF <-> 0x00000000 + High-Address Toggle Sweep
 *   4. Remaining Reachable FSM States & Transitions:
 *      - ddr4c_maint_seq ST_ZQCS_PRE (25/25 = 100% FSM states!)
 *      - ddr4phy_train_engine partial-stage skip transitions (gate/rdeye/wreye)
 *      - apb_i2c_master mid-transfer disable transitions (ST_* -> ST_IDLE)
 *      - jtag_debug_top all 26/26 IEEE 1149.1 TAP transitions + AUTH key unlock
 *   5. Peripheral & DDR4 CSR 0xFFFFFFFF -> 0 -> 0xFFFFFFFF -> Restore Toggle Sweep
 * ============================================================================= */
#include "sku_common.h"

#define EXC_HOOK_C0_EJTAG   REG32(0xA000DD10u)
#define EXC_HOOK_C1_EJTAG   REG32(0xA000DD14u)
#define R4_LL_STEP          REG32(0xA000DC8Cu)
#define R4_C1_DONE          REG32(0xA000DC90u)

extern void r4_gen_skip(void);
extern void r4_cache_hit_wbi_d(uint32_t va);
extern uint32_t r4_ll_word(volatile uint32_t *p);
extern uint32_t r4_sc_word(volatile uint32_t *p, uint32_t val);
extern void r4_ejtag_toggle_handler(void);
extern void run_full_31gpr_and_cp0_toggle(void);
extern void r4_restore_apb_tlb(void);

static void tlb_wr_rd(uint32_t idx, uint32_t hi, uint32_t lo0, uint32_t lo1, uint32_t pmask) {
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "mtc0 %0, $0\n\tnop\n\t"
        "mtc0 %1, $10\n\tnop\n\t"
        "mtc0 %2, $2\n\tnop\n\t"
        "mtc0 %3, $3\n\tnop\n\t"
        "mtc0 %4, $5\n\tnop\n\t"
        "tlbwi\n\tnop\n\tnop\n\t"
        "tlbr\n\tnop\n\t"
        ".set reorder\n\t"
        : : "r"(idx), "r"(hi), "r"(lo0), "r"(lo1), "r"(pmask)
    );
}

static void run_64tlb_full_bit_toggle(void) {
    uint32_t i;
    for (i = 0; i < 64u; i++) tlb_wr_rd(i, 0xFFFFE0FFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0x1FFFE000u);
    for (i = 0; i < 64u; i++) tlb_wr_rd(i, 0x00000000u, 0x00000000u, 0x00000000u, 0x00000000u);
    for (i = 0; i < 64u; i++) tlb_wr_rd(i, 0xFFFFE0FFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0x1FFFE000u);
    for (i = 0; i < 64u; i++) tlb_wr_rd(i, 0x00000000u, 0x00000000u, 0x00000000u, 0x00000000u);
    r4_restore_apb_tlb();
}

static void run_axi_master_bus_toggle(uint32_t core_id) {
    uint32_t off = core_id * 0x10u;
    /* Toggle full 32-bit data & high/walking-1 physical address bits across SRAM & DDR4 */
    REG32(0xA001FF00u + off) = 0xFFFFFFFFu;
    (void)REG32(0xA001FF00u + off);
    REG32(0xA001FF00u + off) = 0x00000000u;
    (void)REG32(0xA001FF00u + off);
    REG32(0xA001FF00u + off) = 0xFFFFFFFFu;

    /* High DDR4 physical offset (0x0FFF_FE00 -> triggers ddr4c_axi_frontend WR_ERR_DRAIN & RR_ERR SLVERR,
     * skipped cleanly by r4_gen_skip!) + valid walking-1 DDR4 offsets */
    REG32(0xAFFFFE00u + off) = 0xFFFFFFFFu;
    __asm__ __volatile__("nop" ::: "memory");
    (void)REG32(0xAFFFFE00u + off);
    __asm__ __volatile__("nop" ::: "memory");
    for (uint32_t b = 2; b < 27u; b++) {
        uint32_t a = 0xA8000000u + (1u << b) + off;
        if (a < 0xAFC00000u) {
            REG32(a) = (b & 1u) ? 0xFFFFFFFFu : 0x00000000u;
            __asm__ __volatile__("nop" ::: "memory");
            (void)REG32(a);
            __asm__ __volatile__("nop" ::: "memory");
        }
    }
    /* High SPI Flash XIP address bit toggle */
    (void)REG32(0xBEBFFFF0u + core_id * 4u);
    __asm__ __volatile__("nop" ::: "memory");

    /* Unmapped PA 0x3000_0000 via TLB entry 57 (C=2 uncached) -> exercises axi_crossbar DECERR
     * virtual slave on both M1 (Core 0) and M5 (Core 1), skipped cleanly by r4_gen_skip! */
    tlb_wr_rd(57u, 0x20004000u, (0x30000u << 6) | 0x17u, (0x30001u << 6) | 0x17u, 0u);
    REG32(0x20004000u + off) = 0xFFFFFFFFu;
    __asm__ __volatile__("nop" ::: "memory");
    (void)REG32(0x20004000u + off);
    __asm__ __volatile__("nop" ::: "memory");
    tlb_wr_rd(57u, 0u, 0u, 0u, 0u);
}

/* S0 128KB 4-Way WB L2 Dirty Eviction (ST_EVICT_RD -> ST_EVICT_AW -> ST_EVICT_W -> ST_EVICT_B):
 *   1. Uncached read/write hitting dirty S0 L2 lines (`evict_hit_uc`)
 *   2. 5th-way cached capacity eviction on S0 L2 via TLB mapping PA 0xA000_2000 (SOC_SRAM_ALIAS_BASE)! */
static void run_s0_l2_wb_eviction_closure(void) {
    /* 1. Make S0 L2 lines at 0x0001_6000 & 0x0001_6020 dirty by writing via kseg0 0x8001_6000
     *    and flushing L1D to S0 L2 via Hit_Writeback_Inv_D (0x15)! */
    for (uint32_t k = 0; k < 8u; k++) {
        REG32(0x80016000u + k * 4u) = 0xAAAAAAAAu ^ k;
        REG32(0x80016020u + k * 4u) = 0x55555555u ^ k;
    }
    r4_cache_hit_wbi_d(0x80016000u);
    r4_cache_hit_wbi_d(0x80016020u);
    /* Uncached read & uncached write to 0xA001_6000 / 0xA001_6020 -> triggers S0 L2 evict_hit_uc! */
    (void)REG32(0xA0016000u);
    REG32(0xA0016020u) = 0x12345678u;

    /* 2. Fill all 4 ways of S0 L2 set (offset +0x2000 within each 32KB way:
     *    0x8000_2000, 0x8000_A000, 0x8001_2000, 0x8001_A000 — all safe scratch SRAM!)
     *    with dirty lines, then access a 5th congruent S0 tag via TLB entry 58 mapping
     *    useg VA 0x2000_2000 -> PA 0xA000_2000 (SOC_SRAM_ALIAS_BASE, C=3 cached)! */
    static const uint32_t s0_ways[4] = { 0x80002000u, 0x8000A000u, 0x80012000u, 0x8001A000u };
    for (uint32_t w = 0; w < 4u; w++) {
        for (uint32_t k = 0; k < 8u; k++) REG32(s0_ways[w] + k * 4u) = 0xCAFE0000u + (w << 8) + k;
        r4_cache_hit_wbi_d(s0_ways[w]); /* push dirty line into S0 L2 way w! */
    }
    /* Map TLB entry 58: even=0x2000_2000 -> PA 0xA000_2000 (PFN=0xA0002), C=3(0x18)|D=4|V=2|G=1 = 0x1F */
    tlb_wr_rd(58u, 0x20002000u, (0xA0002u << 6) | 0x1Fu, (0xA0003u << 6) | 0x1Fu, 0u);
    REG32(0x20002000u) = 0x55AA55AAu;
    r4_cache_hit_wbi_d(0x20002000u); /* 5th dirty way in S0 L2 -> forces cached ST_EVICT_RD..B! */
    tlb_wr_rd(58u, 0u, 0u, 0u, 0u);
}

static void run_ddr4_fsm_and_csr_toggle(void) {
    uint32_t i, t;
    uint32_t save_regs[14];
    static const uint32_t csr_offs[14] = {
        0x610Cu, 0x6110u, 0x6114u, 0x6118u, 0x611Cu, 0x6120u, 0x6124u,
        0x6128u, 0x612Cu, 0x6130u, 0x6134u, 0x6138u, 0x6140u, 0x6154u
    };

    /* 1. Partial-stage PHY training transitions:
     *    - Gate-only (0x0B): ST_WAIT_LOCK -> ST_GATE_MR3_ON .. ST_GATE_WAIT_OFF -> ST_DONE!
     *    - RdEye-only (0x13), WrEye-only (0x23), then full 5-stage (0x7F)! */
    static const uint32_t train_modes[4] = { 0x0Bu, 0x13u, 0x23u, 0x7Fu };
    for (i = 0; i < 4u; i++) {
        DDR_PHY_CTRL = train_modes[i];
        t = 0;
        while ((DDR_PHY_STATUS & 0x08u) == 0u) {
            if (++t > 40000u) break;
        }
    }

    /* 2. Guarantee ST_ZQCS_PRE (25/25 FSM states in ddr4c_maint_seq!):
     *    Set FGR=4x, tREFI=480 DFI (eff_trefi=120 > tRFC=105), and continuously open bank 0
     *    every 4 iterations across 140 refreshes so any_bank_open==1 when zqcs_ref_cnt==128! */
    uint32_t saved_cfg  = DDR_C_CFG;
    uint32_t saved_tim4 = DDR_C_TIM4;
    DDR_C_TIM4 = (480u << 16) | (saved_tim4 & 0xFFFFu);
    DDR_C_CFG  = saved_cfg | (1u << 12) | (2u << 5);
    for (t = 0; t < 4500u; t++) {
        if ((t & 3u) == 0u) REG32(0xA8400000u + ((t & 0x3Cu) << 10)) = t;
    }
    DDR_C_TIM4 = saved_tim4;
    DDR_C_CFG  = saved_cfg;

    /* 3. Safe DDR4 Controller & PHY CSR 0xFFFFFFFF -> 0 -> 0xFFFFFFFF -> Restore toggle
     *    Disable auto-refresh (tREFI=0) for the 40-cycle CSR bit-toggle window so no
     *    maintenance command uses temporary timing values, then restore exact timings! */
    DDR_C_TIM4 = (saved_tim4 & 0xFFFFu); /* tREFI=0 pauses trefi_active cleanly! */
    for (i = 0; i < 14u; i++) save_regs[i] = REG32(APB_VA + csr_offs[i]);
    for (i = 0; i < 14u; i++) {
        if (csr_offs[i] == 0x611Cu) continue; /* keep tREFI=0 until loop finishes */
        REG32(APB_VA + csr_offs[i]) = 0xFFFFFFFFu;
        (void)REG32(APB_VA + csr_offs[i]);
        REG32(APB_VA + csr_offs[i]) = 0x00000000u;
        (void)REG32(APB_VA + csr_offs[i]);
        REG32(APB_VA + csr_offs[i]) = 0xFFFFFFFFu;
        REG32(APB_VA + csr_offs[i]) = save_regs[i];
    }
    DDR_C_IRQ_EN = 0x1Fu; (void)DDR_C_IRQ_EN; DDR_C_IRQ_EN = 0x00u;
    DDR_C_TIM4   = saved_tim4;

    /* PHY CSR 0xFFFFFFFF -> 0 -> 0xFFFFFFFF -> restore */
    uint32_t sv_vref = REG32(APB_VA + 0x6194u);
    REG32(APB_VA + 0x618Cu) = 0xFFFFFFFFu; REG32(APB_VA + 0x618Cu) = 0u; REG32(APB_VA + 0x618Cu) = 0xACE10040u;
    REG32(APB_VA + 0x6194u) = 0xFFFFFFFFu; REG32(APB_VA + 0x6194u) = 0u; REG32(APB_VA + 0x6194u) = sv_vref;
    REG32(APB_VA + 0x61A4u) = 0xFFFFFFFFu; REG32(APB_VA + 0x61A4u) = 0u; REG32(APB_VA + 0x61A4u) = 0x00040400u;
    for (uint32_t ln = 0; ln < 5u; ln++) {
        REG32(APB_VA + 0x6198u) = ln;
        REG32(APB_VA + 0x619Cu) = 0xFFFFFFFFu;
        REG32(APB_VA + 0x619Cu) = 0x00000000u;
        REG32(APB_VA + 0x619Cu) = 0xFFFFFFFFu;
        REG32(APB_VA + 0x619Cu) = 0x00000000u;
    }

    /* 4. ECC Patrol Scrubber SBE Writeback (`SCRUB_WR_REQ` -> 29/29 = 100% FSM states in ddr4c_maint_seq!)
     *    + full 256-bit `scrub_wb_data[255:0]` 0xFFFFFFFF <-> 0x00000000 toggle across blocks 0..3! */
    for (uint32_t blk = 0; blk < 4u; blk++) {
        uint32_t pat = (blk & 1u) ? 0x00000000u : 0xFFFFFFFFu;
        for (uint32_t w = 0; w < 7u; w++) {
            REG32(0xA8000000u + blk * 32u + w * 4u) = pat;
        }
        DDR_C_ECC_INJ = (0u << 12) | (3u << 4) | (1u << 2) | (1u << 1) | 1u; /* 1-bit SBE once */
        REG32(0xA8000000u + blk * 32u + 28u) = pat;
    }
    DDR_C_SCRUB_CFG = (4u << 16) | 4u;       /* max_blks=4 (blocks 0..3), interval=4 */
    DDR_C_CFG       = saved_cfg | (1u << 2); /* scrub_en=1 */
    for (t = 0; t < 2000u; t++) __asm__ __volatile__("nop");
    DDR_C_CFG       = saved_cfg;
    DDR_C_ECC_STAT  = 0x03u;
    DDR_C_IRQ_STAT  = 0x1Fu;
}

static void run_periph_csr_and_i2c_fsm_closure(void) {
    uint32_t i, d, t;

    /* 1. apb_i2c_master mid-state core_en=0 abort transitions (ST_STA/BIT/ACK/STO -> ST_IDLE) */
    I2C_PRER_LO = 0xFFu; I2C_PRER_HI = 0xFFu;
    I2C_PRER_LO = 0x00u; I2C_PRER_HI = 0x00u;
    I2C_PRER_LO = 1u;    I2C_PRER_HI = 0u;
    for (d = 1u; d <= 64u; d += 3u) {
        I2C_CTR = 0x80u;
        I2C_TXR = (d & 1u) ? 0xFFu : 0x00u;
        I2C_CR  = 0xD0u; /* STA | STO | WR */
        for (t = 0; t < d; t++) __asm__ __volatile__("nop");
        I2C_CTR = 0x00u; /* abort from active state -> ST_IDLE! */
    }

    /* 2. apb_vic full 32-bit CSR & 32-entry PRIO toggle (CP0 Status.IE=0 so no CPU IRQ taken) */
    VIC_TYPE = 0xFFFFFFFFu; (void)VIC_TYPE; VIC_TYPE = 0u;
    VIC_POL  = 0xFFFFFFFFu; (void)VIC_POL;  VIC_POL  = 0u;
    for (i = 0; i < 32u; i++) {
        VIC_PRIO(i) = 0xFFFFFFFFu; (void)VIC_PRIO(i);
        VIC_PRIO(i) = 0x00000000u; (void)VIC_PRIO(i);
    }
    VIC_EN_SET   = 0xFFFFFFFFu;
    VIC_SOFT     = 0xFFFFFFFFu;
    (void)VIC_RAW; (void)VIC_MASKED; (void)VIC_VEC_ID; (void)VIC_VEC_IPRIO;
    VIC_SOFT_CLR = 0xFFFFFFFFu;
    VIC_EN_CLR   = 0xFFFFFFFFu;

    /* 3. Timer, GPIO + external GPIO pad toggle, QSPI LUT/FIFO toggle, eFuse OTP all-1s */
    TMR_LOAD = 0xFFFFFFFFu; (void)TMR_LOAD; TMR_LOAD = 0u;
    GPIO_DIR = 0xFFFFFFFFu;
    GPIO_DATA = 0xFFFFFFFFu; (void)GPIO_DATA;
    GPIO_DATA = 0x00000000u; (void)GPIO_DATA;
    GPIO_DATA = 0xFFFFFFFFu;
    GPIO_DIR  = 0x00000000u;
    uart_puts("[CPU] TRIGGER_GPIO\n");
    for (t = 0; t < 400u; t++) __asm__ __volatile__("nop");
    (void)GPIO_DATA;

    const uint32_t QCMD = QSPI_BASE + 0x020u;
    REG32(QCMD + 0x008u) = 0xFFFFFFFFu; REG32(QCMD + 0x008u) = 0u;
    REG32(QCMD + 0x018u) = 0xFFFFFFFFu; REG32(QCMD + 0x018u) = 0u;
    REG32(QCMD + 0x104u) = 0xFFFFFFFFu; REG32(QCMD + 0x104u) = 0u;
    REG32(QCMD + 0x108u) = 0xFFFFFFFFu; REG32(QCMD + 0x108u) = 0u;
    for (i = 0; i < 8u; i++) {
        REG32(QCMD + 0x020u + i * 4u) = 0xFFFFFFFFu; (void)REG32(QCMD + 0x020u + i * 4u);
        REG32(QCMD + 0x020u + i * 4u) = 0x00000000u; (void)REG32(QCMD + 0x020u + i * 4u);
        REG32(QCMD + 0x110u) = (i & 1u) ? 0x00000000u : 0xFFFFFFFFu;
    }
    REG32(QCMD + 0x000u) = 0x2u; /* soft_reset */

    for (i = 1; i < 16u; i++) REG32(EFUSE_BASE + i * 4u) = 0xFFFFFFFFu;
    for (i = 0; i < 16u; i++) (void)REG32(EFUSE_BASE + i * 4u);

    /* 4. SMP Mailboxes / Affinity / IPI bitmaps + ETH BD table + DMA M2 high-addr toggle */
    SMP_MBOX_01 = 0xFFFFFFFFu; (void)SMP_MBOX_01; SMP_MBOX_01 = 0u;
    SMP_MBOX_10 = 0xFFFFFFFFu; (void)SMP_MBOX_10; SMP_MBOX_10 = 0u;
    REG32(APB_VA + 0xD840u) = 0x00000000u; (void)REG32(APB_VA + 0xD840u); REG32(APB_VA + 0xD840u) = 0xFFFFFFFFu;
    REG32(APB_VA + 0xD844u) = 0xFFFFFFFFu; (void)REG32(APB_VA + 0xD844u); REG32(APB_VA + 0xD844u) = 0x00000000u;
    (void)REG32(APB_VA + 0xD848u); (void)REG32(APB_VA + 0xD84Cu);
    SMP_IPI_C0_SET = 0xFFu; (void)SMP_IPI_C0_STAT; SMP_IPI_C0_CLR = 0xFFu;
    SMP_IPI_C1_SET = 0xFFu; (void)SMP_IPI_C1_STAT; SMP_IPI_C1_CLR = 0xFFu;

    ETH_MAC0 = 0xFFFFFFFFu; ETH_MAC0 = 0u;
    ETH_MAC1 = 0xFFFFFFFFu; ETH_MAC1 = 0u;
    ETH_MIITX = 0xFFFFu;    ETH_MIITX = 0u;
    ETH_MIIADDR = 0x1F1Fu;  ETH_MIIADDR = 0u;
    for (i = 0; i < 16u; i++) {
        ETH_BD_CTRL(i) = 0xFFFF7FFFu; (void)ETH_BD_CTRL(i); ETH_BD_CTRL(i) = 0u;
        ETH_BD_PTR(i)  = 0xFFFFFFFFu; (void)ETH_BD_PTR(i);  ETH_BD_PTR(i)  = 0u;
    }
    /* ETH TX_PAD -> TX_DONE (len=40, PAD=1, CRC=0) & TX_PUSH -> TX_DONE (len=64, PAD=0, CRC=0) */
    ETH_TX_BD_NUM  = 8u;
    ETH_BD_PTR(0)  = 0x00009400u;
    ETH_BD_CTRL(0) = (40u << 16) | (1u << 15) | (1u << 13) | (1u << 12);
    ETH_MODER      = (1u << 15) | (1u << 13) | (1u << 7) | (1u << 1);
    for (t = 0; t < 1500u; t++) __asm__ __volatile__("nop");
    ETH_MODER      = 0xA000u;
    ETH_BD_PTR(0)  = 0x00009400u;
    ETH_BD_CTRL(0) = (64u << 16) | (1u << 15) | (1u << 13);
    ETH_MODER      = (1u << 15) | (1u << 13) | (1u << 7) | (1u << 1);
    for (t = 0; t < 2000u; t++) __asm__ __volatile__("nop");
    ETH_MODER      = 0xA000u;
    ETH_INT_SRC    = 0xFFu;

    /* UART 16550 TX_STOP2 (11/11 = 100% FSM states: LCR=0x1F -> 8E2 two stop bits!) */
    UART_MCR = 0x13u;
    UART_LCR = 0x1Fu;
    UART_THR = 0x5Au;
    for (t = 0; t < 600u; t++) __asm__ __volatile__("nop");
    (void)UART_RBR;
    UART_LCR = 0x03u;
    UART_MCR = 0x00u;
    UART_FCR = 0x07u;

    /* MMU Context / ASID / Root / Page Frame Allocator & Dual-Core PMU APB CSR toggle */
    for (i = 0; i < 5u; i++) REG32(MMU_CTX_BASE + 0x14u) = 1u;
    REG32(MMU_CTX_BASE + 0x18u) = 0x80000101u;
    REG32(MMU_CTX_BASE + 0x18u) = 0x8000FFFEu;
    for (i = 0; i < 5u; i++) REG32(MMU_CTX_BASE + 0x28u) = 1u;
    REG32(MMU_CTX_BASE + 0x2Cu) = 0xFFFFFFFFu; REG32(MMU_CTX_BASE + 0x2Cu) = 0x00000000u;
    REG32(MMU_CTX_BASE + 0x30u) = 0x800000FFu;
    for (i = 0; i < 17u; i++) REG32(MMU_CTX_BASE + 0x40u) = 1u;
    REG32(MMU_CTX_BASE + 0x44u) = 0xFFFFFFFFu; REG32(MMU_CTX_BASE + 0x44u) = 0x00006000u;
    REG32(MMU_CTX_BASE + 0x48u) = 0x80000001u;
    REG32(MMU_CTX_BASE + 0x44u) = 0x00000000u;
    REG32(MMU_CTX_BASE + 0x48u) = 0x800000FFu;
    for (i = 0; i < 5u; i++) REG32(MMU_CTX_BASE + 0x3Cu) = 1u;
    REG32(MMU_CTX_BASE + 0x3Cu) = 0x8000FFFFu;
    REG32(MMU_CTX_BASE + 0x00u) = 0x0000FFFFu; (void)REG32(MMU_CTX_BASE + 0x00u); REG32(MMU_CTX_BASE + 0x00u) = 0u;
    REG32(MMU_CTX_BASE + 0x04u) = 0x000FFFFFu; (void)REG32(MMU_CTX_BASE + 0x04u); REG32(MMU_CTX_BASE + 0x04u) = 0u;
    REG32(MMU_CTX_BASE + 0x08u) = 0x00000003u; (void)REG32(MMU_CTX_BASE + 0x08u); REG32(MMU_CTX_BASE + 0x08u) = 0u;
    REG32(MMU_CTX_BASE + 0x0Cu) = 0x0Fu;       (void)REG32(MMU_CTX_BASE + 0x0Cu); REG32(MMU_CTX_BASE + 0x10u) = 0x0Fu;
    REG32(MMU_CTX_BASE + 0x34u) = 0x0Fu;       (void)REG32(MMU_CTX_BASE + 0x34u); REG32(MMU_CTX_BASE + 0x38u) = 0x0Fu;
    REG32(MMU_CTX_BASE + 0x50u) = 0x0Fu;
    for (i = 0; i <= 0x50u; i += 4u) (void)REG32(MMU_CTX_BASE + i);
    for (i = 0; i <= 0x34u; i += 4u) (void)REG32(PERF_BASE + i);

    DMA_GLOBAL_CTRL = 1u;
    REG32(0xA001FF80u) = 0xFFFFFFFFu;
    REG32(0xA001FF84u) = 0x00000000u;
    DMA_CH_REG(0, 0x04u) = 0x0001FF80u;
    DMA_CH_REG(0, 0x08u) = 0x0FFFFF80u;
    DMA_CH_REG(0, 0x0Cu) = 8u;
    DMA_CH_REG(0, 0x00u) = 0x05u;
    t = 0; while (!(DMA_CH_REG(0, 0x14u) & 0x06u)) { if (++t > 20000u) break; }
    DMA_CH_REG(0, 0x00u) = 0x18u;

    /* 5. Boot Status, QSPI/DDR4 Status W1C, and WDT full 32-bit LOAD/VAL/LOCK toggle */
    REG32(BOOT_STAT_BASE + 0x00u) = 0xFFu;       (void)REG32(BOOT_STAT_BASE + 0x00u);
    REG32(BOOT_STAT_BASE + 0x00u) = 0x00u;       (void)REG32(BOOT_STAT_BASE + 0x00u);
    REG32(BOOT_STAT_BASE + 0x04u) = 0xFFFFFFFFu; (void)REG32(BOOT_STAT_BASE + 0x04u);
    REG32(BOOT_STAT_BASE + 0x04u) = 0x00000000u; (void)REG32(BOOT_STAT_BASE + 0x04u);
    REG32(BOOT_STAT_BASE + 0x08u) = 0x03u;       (void)REG32(BOOT_STAT_BASE + 0x08u);
    REG32(BOOT_STAT_BASE + 0x0Cu) = 0xFFFFFFFFu; (void)REG32(BOOT_STAT_BASE + 0x0Cu);

    REG32(QSPI_BASE + 0x0Cu) = 0xFFFFFFFFu; REG32(QSPI_BASE + 0x0Cu) = 0x00000000u;
    for (i = 0; i < 5u; i++) (void)REG32(QSPI_BASE + i * 4u);
    REG32(APB_VA + 0x600Cu) = 0xFFFFFFFFu;  REG32(APB_VA + 0x600Cu) = 0x00000000u;
    for (i = 0; i < 4u; i++) (void)REG32(APB_VA + 0x6000u + i * 4u);

    WDT_LOAD = 0xFFFFFFFFu; (void)WDT_LOAD;
    WDT_CTRL = 0x01u;       (void)WDT_CTRL; (void)WDT_VAL;
    WDT_CTRL = 0x00u;       /* disarm before kicking 0 into val_r so wdt_reset never fires! */
    WDT_LOAD = 0x00000000u; (void)WDT_LOAD;
    WDT_KICK = 0xDEADBEEFu;
    WDT_KICK = 0x1ACCE551u; (void)WDT_VAL;
    WDT_LOAD = 0xFFFFFFFFu;
    WDT_KICK = 0x1ACCE551u; (void)WDT_VAL;
    WDT_LOAD = 0x00000000u;
    WDT_KICK = 0x1ACCE551u; (void)WDT_VAL;
    WDT_STATUS = 0x01u;     (void)WDT_STATUS; (void)WDT_KICK;
    WDT_CTRL = 0x02u;       /* lock disabled */
    WDT_CTRL = 0x01u;       /* rejected while ctrl_lock==1 */
    WDT_LOAD = 0xFFFFFFFFu; /* rejected while ctrl_lock==1 */

    /* 6. Trigger external IEEE 1149.1 JTAG TAP 26/26 transitions + AUTH unlock + 32b AXI toggle */
    uart_puts("[CPU] TRIGGER_EJTAG\n");
    for (t = 0; t < 25000u; t++) __asm__ __volatile__("nop");
}

void core1_main(uint32_t arg) {
    uint32_t t = 0;
    (void)arg;
    EXC_HOOK_C1_GEN   = (uint32_t)(uintptr_t)&r4_gen_skip;
    EXC_HOOK_C1_EJTAG = (uint32_t)(uintptr_t)&r4_ejtag_toggle_handler;
    run_full_31gpr_and_cp0_toggle();
    run_64tlb_full_bit_toggle();
    run_axi_master_bus_toggle(1u);

    /* Deterministic SCU LL/SC reservation invalidation handshake with Core 0:
     * 1) Core 0 holds res0 on 0x8001_9000 -> Core 1 stores to 0x8001_9000 (clears res0!)
     * 2) Core 1 sets res1 on 0x8001_9040 -> Core 0 stores to 0x8001_9040 (clears res1!) */
    while (R4_LL_STEP < 1u) { if (++t > 400000u) break; }
    REG32(0x80019000u) = 0xC1C10001u; /* invalidates Core 0 res0_valid! */
    (void)r4_ll_word((volatile uint32_t *)0x80019040u); /* sets Core 1 res1_valid! */
    R4_LL_STEP = 2u;
    t = 0; while (R4_LL_STEP < 3u) { if (++t > 400000u) break; }
    (void)r4_sc_word((volatile uint32_t *)0x80019040u, 0x22u);

    R4_C1_DONE = 0xC1600D04u;
    for (;;) {
        __asm__ __volatile__("wait\n\tnop\n\t");
    }
}

void core0_main(void) {
    uint32_t t = 0;
    uart_init();
    uart_puts("[CPU] Workload 09 (Round 4): Full Bit-Toggle, FSM Closure & SVA start\n");

    ddr4_wait_ready_and_train();

    R4_LL_STEP = 0;
    R4_C1_DONE = 0;
    EXC_HOOK_C0_GEN   = (uint32_t)(uintptr_t)&r4_gen_skip;
    EXC_HOOK_C0_EJTAG = (uint32_t)(uintptr_t)&r4_ejtag_toggle_handler;

    SMP_C1_ADDR = (uint32_t)(uintptr_t)&core1_main;
    SMP_C1_ARG  = 0xFFFFFFFFu;
    SMP_C1_CTRL = 1u;

    run_full_31gpr_and_cp0_toggle();
    run_64tlb_full_bit_toggle();
    run_axi_master_bus_toggle(0u);

    /* Deterministic SCU LL/SC reservation clear handshake */
    REG32(0xA0019000u) = 0x11110000u;
    REG32(0xA0019040u) = 0x22220000u;
    (void)r4_ll_word((volatile uint32_t *)0x80019000u); /* sets Core 0 res0_valid! */
    R4_LL_STEP = 1u;
    t = 0; while (R4_LL_STEP < 2u) { if (++t > 400000u) fail_halt("R4_LL_TO", R4_LL_STEP, 2u); }
    (void)r4_sc_word((volatile uint32_t *)0x80019000u, 0x11u);
    REG32(0x80019040u) = 0xC0C00002u; /* invalidates Core 1 res1_valid! */
    R4_LL_STEP = 3u;

    t = 0;
    while (R4_C1_DONE != 0xC1600D04u) {
        if (++t > 400000u) fail_halt("R4_C1_TIMEOUT", R4_C1_DONE, 0xC1600D04u);
    }

    SMP_C1_ADDR = 0x00000000u;
    SMP_C1_ARG  = 0x00000000u;

    run_s0_l2_wb_eviction_closure();
    run_ddr4_fsm_and_csr_toggle();
    run_periph_csr_and_i2c_fsm_closure();

    uart_puts("SKU_R4_TOGGLE_FSM_SVA_CLOSURE: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
