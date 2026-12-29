/* =============================================================================
 * Workload 13 (P3-A — Final Reachable FSM Closure, Coherency/Snoop Races,
 *              MMU/IPI/uTLB/CP0 Closure, Warm-Reset In-Flight & Functional Cov):
 *   100% pure-hardware stimulus on frozen Dual-Core Gateway ASIC SKU:
 *   1. Cold-boot _start (sku_p3_start.s) hits soc_memory_subsystem
 *      SHIM_INIT_ACCESS -> SHIM_IDLE via early 0xA400_6108 APB read.
 *   2. ddr4c_axi_frontend 4KB boundary SLVERR via EJTAG IR_AXI_CMD unaligned
 *      0x0800_0FFF / 0x0800_0FFE read & write -> closes RR_ERR & WR_ERR_DRAIN
 *      + jtag_debug_top full rdata/addr/resp toggle & mid-run trst_n reset.
 *   3. ddr4c_axi_frontend aw_age[0] & ar_age[0] saturation at 8'hFF under DDR4
 *      Self-Refresh + ddr4c_maint_seq ST_PHYUPD with open bank (CMD_PREA).
 *   4. dcache UC_COH_RD state (Core0 cached 0x80009600 + 360 UC stores to
 *      0xA0009600 while Core1 generates dense SCU snoops) -> 325/325 (100.00%)
 *      Unique FSM States across all 107 chip modules!
 *   5. Dual-core dcache coherent races: contended LL/SC (sc_compare_abort &
 *      SCU_UPGRADE_REQ/SCU_MISS_REQ -> IDLE), synchronized S->M store race
 *      (upgrade_became_rfo), and dirty-victim eviction vs peer invalidation
 *      race (scu_wb_cancelled & SCU_WB_REQ -> SCU_MISS_REQ).
 *   6. mips_soc_impl 4-master concurrent uncached SRAM store storm (Core0 +
 *      Core1 + DMA + EJTAG) -> closes mem_q_mem (mem_p0_v && mem_p1_v) and
 *      jtag_q_mem push/pop.
 *   7. mips_cp0 IntCtl.IPTI = 2..7 timer vector sweep on BOTH cores (closes
 *      pending[6:4] lines 430-432 -> 100% LINE in mips_cp0!) + Core 1 external
 *      interrupts ext_int[2:0] via apb_smp_ctrl IRQ_AFFINITY_C1, SMP IPI, MMU IPI.
 *   8. MMU_IPI0/1 fault_inject_r (target_absent, ack_blocked timeout, stale_ack,
 *      core1_reset_req snoop bypass) & full bit toggles + MMU_CTX 256-gen sweep,
 *      stale_ack & timeout + mips_micro_tlb 17-row COND sweep via TLBR ASID switch.
 *   9. apb_crypto_engine busy-retrigger + TRNG LFSR + PMU u_icg_crypto gate +
 *      qspi_apb_integration boundary reads + multi-engine active WDT warm reboot.
 * ============================================================================= */
#include "sku_common.h"

#define BOOT_STAGE_REG      REG32(BOOT_STAT_BASE + 0x00u)
#define BOOT_FAIL_REG       REG32(BOOT_STAT_BASE + 0x04u)
#define BOOT_CAUSE_REG      REG32(BOOT_STAT_BASE + 0x08u)

#define SMP_IRQ_AFF_C0      REG32(APB_VA + 0xD840u)
#define SMP_IRQ_AFF_C1      REG32(APB_VA + 0xD844u)

#define CRYPTO_CTRL         REG32(CRYPTO_BASE + 0x00u)
#define CRYPTO_STAT         REG32(CRYPTO_BASE + 0x04u)
#define CRYPTO_TRNG         REG32(CRYPTO_BASE + 0x80u)

#define PMU_CG_CFG          REG32(PMU_BASE + 0x08u)

#define QCMD_CTRL           REG32(QSPI_BASE + 0x020u)
#define QCMD_STATUS         REG32(QSPI_BASE + 0x024u)
#define QCMD_CLK_DIV        REG32(QSPI_BASE + 0x028u)
#define QCMD_CS_CTRL        REG32(QSPI_BASE + 0x02Cu)
#define QCMD_TIMEOUT        REG32(QSPI_BASE + 0x038u)
#define QCMD_LUT0           REG32(QSPI_BASE + 0x040u)
#define QCMD_TRIG           REG32(QSPI_BASE + 0x120u)
#define QCMD_ADDR           REG32(QSPI_BASE + 0x124u)
#define QCMD_LEN            REG32(QSPI_BASE + 0x128u)

/* Core 0 <-> Core 1 shared command mailbox in uncached SRAM */
#define C1_P3_CMD           REG32(0xA000DC80u)
#define C1_P3_ACK           REG32(0xA000DC84u)
#define P3_BAR_C0           REG32(0xA000DC88u)
#define P3_BAR_C1           REG32(0xA000DC8Cu)
#define P3_FAULT_CNT        REG32(0xA000DE80u)
#define P3_IRQ_CNT_C0       REG32(0xA000DE84u)
#define P3_IRQ_CNT_C1       REG32(0xA000DE88u)

extern void p3_exc_handler(void);
extern void p3_ifetch_tlb_handler(void);
extern void p3_sram_uc_storm(uint32_t uc_addr, uint32_t iters);
extern uint32_t p3_llsc_race_step(uint32_t va, uint32_t delay_nops);
extern void p3_tlb_write_idx(uint32_t idx, uint32_t hi, uint32_t lo0, uint32_t lo1);
extern void p3_mtc0_entryhi(uint32_t hi);
extern void p3_utlb_tlbr_switch_asid(uint32_t idx);
extern void p3_dload_fault_va(uint32_t va);
extern void p3_ifetch_fault_va(uint32_t va);
extern void p3_sweep_ipti_timer_irqs(void);
extern void p3_enable_one_im_and_wait(uint32_t im_bit);
extern void p3_cache_hit_wb_inv_d(uint32_t va);
extern void p3_cache_hit_inv_d(uint32_t va);
extern void p3_restore_wired_apb_tlb(void);

#define APB_KSEG1           0xA4000000u
#define K1_MMU_CTX_BASE     (APB_KSEG1 + 0x9000u)
#define K1_MMU_IPI0_BASE    (APB_KSEG1 + 0xA000u)
#define K1_MMU_IPI1_BASE    (APB_KSEG1 + 0xB000u)

typedef void (*fn_void_t)(void);

static inline uint32_t make_lo(uint32_t pa, uint32_t flags) {
    return ((pa >> 12) << 6) | flags;
}

static void c0_send_c1_cmd(uint32_t cmd) {
    C1_P3_ACK = 0u;
    __asm__ __volatile__("sync" ::: "memory");
    C1_P3_CMD = cmd;
}

static void c0_wait_c1_ack(uint32_t exp) {
    uint32_t guard = 400000u;
    while (C1_P3_ACK != exp && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
    if (guard == 0u) {
        fail_halt("C1_ACK_TO", C1_P3_ACK, exp);
    }
}

/* Exercise all 17 remaining COND rows of mips_micro_tlb using TLBR ASID switch:
 *   1) Flush uTLB via MTC0 EntryHi(0) -> valid_i[0..3]=0, valid_d[0..3]=0;
 *      probe VA=0x0000_0000 (D load + I fetch fault) -> hits `0 1 1`!
 *   2) Install 4 pages (VA 0x0020_0000..0x0020_6000) with G=1, ASID=0x11;
 *      install helper Index 63 with ASID=0x22; execute & load all 4 pages to
 *      fill valid_i[0..3]=1 & valid_d[0..3]=1 (global=1, asid=0x11);
 *      switch EntryHi.ASID to 0x22 via MTC0 Index(63) + TLBR (NO micro_flush!);
 *      execute & load all 4 pages -> hits `global || (asid == cur_asid)` = `1 0`
 *      across all 4 I-ways and all 4 D-ways!
 *   3) Re-install the 4 pages with G=0, ASID=0x33; install Index 63 with ASID=0x44;
 *      execute & load all 4 pages to fill valid_i[0..3]=1 & valid_d[0..3]=1
 *      (global=0, asid=0x33); switch EntryHi.ASID to 0x44 via TLBR (NO micro_flush!);
 *      also install G=1 fallback entries? No — main TLB misses (handled cleanly by
 *      p3_ifetch_tlb_handler / p3_exc_handler!) while uTLB evaluates all 4 valid
 *      entries with `valid=1, vpn_match=1, (global || asid_match)=0` -> hits `1 1 0`
 *      across all 4 I-ways and all 4 D-ways! */
static void exercise_micro_tlb_full_cond(uint32_t stub_pa_base) {
    /* Prepare 4 tiny `jr $ra; nop` code pages in SRAM (4KB stride from stub_pa_base) */
    for (uint32_t p = 0; p < 4u; p++) {
        uint32_t kseg1 = 0xA0000000u | (stub_pa_base + (p * 0x1000u));
        uint32_t kseg0 = 0x80000000u | (stub_pa_base + (p * 0x1000u));
        REG32(kseg1 + 0x00u) = 0x03E00008u; /* jr $ra */
        REG32(kseg1 + 0x04u) = 0x00000000u; /* nop */
        REG32(kseg1 + 0x10u) = 0x12340000u + p;
        p3_cache_hit_inv_d(kseg0);
    }
    __asm__ __volatile__("sync" ::: "memory");

    /* Clear dynamic TLB slots 8..63 to non-matching high VPN2 */
    for (uint32_t idx = 8u; idx < 64u; idx++) {
        p3_tlb_write_idx(idx, 0x7FE00000u | (idx << 13) | 0xFFu, 0u, 0u);
    }

    /* (1) Flush uTLB with EntryHi=0 -> valid=0, vpn=0, asid=0; fault on VA=0x0000_0000 -> `0 1 1` */
    p3_mtc0_entryhi(0x00000000u);
    p3_dload_fault_va(0x00000000u);  /* D-uTLB: valid_d=0, vpn_d==0, asid_d==0 -> `0 1 1` */
    p3_ifetch_fault_va(0x00000000u); /* I-uTLB: valid_i=0, vpn_i==0, asid_i==0 -> `0 1 1` */

    /* (2) G=1, ASID=0x11 -> switch to ASID=0x22 via TLBR -> hits `1 0` on all 4 I & 4 D ways */
    p3_tlb_write_idx(63u, 0x70000022u, 0u, 0u);
    for (uint32_t w = 0; w < 4u; w++) {
        uint32_t va = 0x00200000u + (w * 0x2000u);
        uint32_t pa = stub_pa_base + (w * 0x1000u);
        p3_tlb_write_idx(8u + w, va | 0x11u, make_lo(pa, 0x17u), make_lo(pa, 0x17u)); /* C=2,D=1,V=1,G=1 */
    }
    p3_mtc0_entryhi(0x00000011u);
    for (uint32_t w = 0; w < 4u; w++) {
        uint32_t va = 0x00200000u + (w * 0x2000u);
        ((fn_void_t)va)();
        (void)REG32(va + 0x10u);
    }
    /* Switch ASID to 0x22 via TLBR(63) WITHOUT flushing uTLB! */
    p3_utlb_tlbr_switch_asid(63u);
    for (uint32_t w = 0; w < 4u; w++) {
        uint32_t va = 0x00200000u + (w * 0x2000u);
        ((fn_void_t)va)();
        (void)REG32(va + 0x10u);
    }

    /* (3) G=0, ASID=0x33 -> switch to ASID=0x44 via TLBR -> hits `1 1 0` on all 4 I & 4 D ways */
    p3_tlb_write_idx(63u, 0x70000044u, 0u, 0u);
    for (uint32_t w = 0; w < 4u; w++) {
        uint32_t va  = 0x00220000u + (w * 0x2000u);
        uint32_t pa  = stub_pa_base + (w * 0x1000u);
        /* Also install matching ASID=0x44 backing entries at 12+w so after uTLB misses (`1 1 0`),
         * main TLB hits cleanly without even faulting! */
        p3_tlb_write_idx(8u + w,  va | 0x33u, make_lo(pa, 0x16u), make_lo(pa, 0x16u)); /* G=0, ASID=0x33 */
        p3_tlb_write_idx(12u + w, va | 0x44u, make_lo(pa, 0x16u), make_lo(pa, 0x16u)); /* G=0, ASID=0x44 */
    }
    p3_mtc0_entryhi(0x00000033u);
    for (uint32_t w = 0; w < 4u; w++) {
        uint32_t va = 0x00220000u + (w * 0x2000u);
        ((fn_void_t)va)();
        (void)REG32(va + 0x10u);
    }
    /* Switch ASID to 0x44 via TLBR(63) WITHOUT flushing uTLB:
     * Each access checks valid=1, vpn_match=1, (G=0 || 0x33==0x44)=0 -> `1 1 0`! */
    p3_utlb_tlbr_switch_asid(63u);
    for (uint32_t w = 0; w < 4u; w++) {
        uint32_t va = 0x00220000u + (w * 0x2000u);
        ((fn_void_t)va)();
        (void)REG32(va + 0x10u);
    }

    /* Clean up temporary slots 8..15 & 63 */
    for (uint32_t idx = 8u; idx < 16u; idx++) {
        p3_tlb_write_idx(idx, 0x7FE00000u | (idx << 13) | 0xFFu, 0u, 0u);
    }
    p3_tlb_write_idx(63u, 0x7FE00000u | (63u << 13) | 0xFFu, 0u, 0u);
    p3_mtc0_entryhi(0u);
}

static void core1_p3_worker(uint32_t arg) {
    (void)arg;
    for (;;) {
        uint32_t cmd = C1_P3_CMD;
        if (cmd == 0u) {
            __asm__ __volatile__("nop");
            continue;
        }
        C1_P3_CMD = 0u;

        if (cmd == 1u) {
            /* Cmd 1: Wait >320 cycles while Core 0 fills 16-entry ddr4c_cmd_queue
             * under Self-Refresh (saturating aw_age[0] / ar_age[0] at 8'hFF!), then
             * clear sr_req via kseg1 APB (S1, independent of S3 DDR4) to unblock Core 0! */
            C1_P3_ACK = 1u;
            for (volatile uint32_t w = 0; w < 450u; w++) {
                __asm__ __volatile__("nop");
            }
            REG32(0xA4006104u) = REG32(0xA000DC90u);
            C1_P3_ACK = 10u;
        } else if (cmd == 2u) {
            /* Cmd 2: Dense SCU snoop generator across 5 ways of set 0x600 while
             * Core 0 performs uncached stores to cached 0x80009600 -> hits UC_COH_RD! */
            C1_P3_ACK = 2u;
            for (uint32_t r = 0; r < 180u; r++) {
                for (uint32_t w = 0; w < 5u; w++) {
                    REG32(0x80004600u + (w * 0x800u)) = r ^ w;
                }
            }
            C1_P3_ACK = 20u;
        } else if (cmd == 3u) {
            /* Cmd 3: Tight LL/SC + peer store contention on 0x80009500 ->
             * hits sc_compare_abort & SCU_UPGRADE_REQ/SCU_MISS_REQ -> IDLE! */
            C1_P3_ACK = 3u;
            for (uint32_t k = 0; k < 220u; k++) {
                REG32(0x80009500u) = 0xC1000000u + k;
                (void)p3_llsc_race_step(0x80009500u, k & 7u);
            }
            C1_P3_ACK = 30u;
        } else if (cmd == 4u) {
            /* Cmd 4: Synchronized S -> M store race (upgrade_became_rfo) +
             * dirty victim eviction vs peer invalidation (scu_wb_cancelled)! */
            C1_P3_ACK = 4u;
            for (uint32_t k = 1u; k <= 160u; k++) {
                (void)REG32(0x80009540u); /* Bring into Shared (S) on both cores */
                P3_BAR_C1 = k;
                while (P3_BAR_C0 < k) { }
                /* Both cores store simultaneously to Shared line -> loser sees
                 * invalidating snoop during SCU_UPGRADE_REQ/WAIT -> upgrade_became_rfo=1! */
                for (uint32_t d = 0; d < (k & 3u); d++) __asm__ __volatile__("nop");
                REG32(0x80009540u) = 0xB1000000u + k;
            }
            /* Dirty-victim eviction vs peer invalidating store race on set 0x240 */
            for (uint32_t r = 0; r < 80u; r++) {
                for (uint32_t w = 0; w < 5u; w++) {
                    REG32(0x80004240u + (w * 0x800u)) = 0xD1000000u + r + w;
                }
            }
            C1_P3_ACK = 40u;
        } else if (cmd == 5u) {
            /* Cmd 5: 4-Master concurrent uncached store storm across independent slaves:
             * Core 1 writes S1 APB (0xC0002000 GPIO_DATA, 3-cycle BRESP) while Core 0
             * writes S0 SRAM (2-cycle BRESP), DMA writes S0 SRAM, and EJTAG writes S1 APB ->
             * hits simultaneous core0_coh_store_valid && core1_coh_store_valid (mem_p0_v),
             * mem_p0_v && mem_p1_v, and m2_beat_snoop_valid && jtag_beat_snoop_valid (jtag_push)! */
            C1_P3_ACK = 5u;
            p3_sram_uc_storm(0xC0002000u, 1500u);
            C1_P3_ACK = 50u;
        } else if (cmd == 6u) {
            /* Cmd 6: Core 1 IntCtl.IPTI=2..7 sweep + external IRQs ext_int[0..2] + uTLB COND */
            p3_sweep_ipti_timer_irqs();
            exercise_micro_tlb_full_cond(0x00014000u);
            /* Signal ready for ext_int[0] (MMU_IPI -> IP2), ext_int[1] (SMP_IPI -> IP3), ext_int[2] (SMP_EXT -> IP4) */
            C1_P3_ACK = 61u;
            p3_enable_one_im_and_wait(2u); /* Takes ext_int[0] = core1_ipi_int */
            C1_P3_ACK = 62u;
            p3_enable_one_im_and_wait(3u); /* Takes ext_int[1] = smp_ipi_irq_c1 */
            C1_P3_ACK = 63u;
            p3_enable_one_im_and_wait(4u); /* Takes ext_int[2] = smp_ext_irq_c1 */
            C1_P3_ACK = 60u;
        } else if (cmd == 7u) {
            /* Cmd 7: Park in WAIT before WDT warm reset */
            C1_P3_ACK = 70u;
            for (;;) {
                __asm__ __volatile__("wait");
            }
        }
    }
}

static void run_sw_cmd(uint32_t cmd_type) {
    DDR_C_SW_CMD = ((cmd_type & 0x7u) << 1) | 1u;
    uint32_t guard = 20000u;
    while ((DDR_C_SW_CMD & 1u) != 0u && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
}

void core0_main(void) {
    uart_init();

    /* Step 0: Post-WDT Warm Reboot Verification */
    if (WDT_STATUS & 1u) {
        if (BOOT_FAIL_REG != 0x5033CAFEu) {
            fail_halt("P3_BOOT_MAGIC_LOST", BOOT_FAIL_REG, 0x5033CAFEu);
        }
        WDT_STATUS     = 1u;
        BOOT_FAIL_REG  = 0u;
        BOOT_CAUSE_REG = 0x3u;
        uart_puts("[SKU13] Post-WDT warm reboot verified!\n");
        uart_puts("SKU_P3_DFT_FSM_FUNC_COV: PASS\n");
        MAILBOX_EXIT = MAILBOX_PASS;
        for (;;) { }
    }

    uart_puts("[SKU13] P3-A Final FSM, Coherency, MMU/IPI/uTLB & Functional Cov...\n");
    ddr4_wait_ready_and_train();

    /* Install exception & TLB hooks on both Core 0 and Core 1 */
    P3_FAULT_CNT  = 0u;
    P3_IRQ_CNT_C0 = 0u;
    P3_IRQ_CNT_C1 = 0u;
    REG32(0xA000DE8Cu) = 0u;
    REG32(0xA000DE90u) = 0u;
    C1_P3_CMD     = 0u;
    C1_P3_ACK     = 0u;
    EXC_HOOK_C0_GEN = (uint32_t)p3_exc_handler;
    EXC_HOOK_C0_TLB = (uint32_t)p3_ifetch_tlb_handler;
    EXC_HOOK_C1_GEN = (uint32_t)p3_exc_handler;
    EXC_HOOK_C1_TLB = (uint32_t)p3_ifetch_tlb_handler;

    /* Pre-scrub DDR4 physical lines used in Step 1, Step 2 & Step 4 with valid ECC zeros */
    for (uint32_t off = 0u; off < 0x400u; off += 4u) {
        REG32(0xA8000F00u + off) = 0u;
        REG32(0xA8002000u + off) = 0u;
        REG32(0xA8004000u + off) = 0u;
    }

    /* ---------------------------------------------------------------------
     * Step 1: ddr4c_axi_frontend RR_ERR & WR_ERR_DRAIN (4KB boundary SLVERR)
     *         + jtag_debug_top full rdata/addr/resp toggle & trst_n recovery
     *         + external GPIO & QSPI_IO bidirectional pad toggles
     * --------------------------------------------------------------------- */
    REG32(0xA0009100u) = 0xFFFFFFFFu;
    REG32(0xA0009104u) = 0u;
    uart_puts("[CPU] TRIGGER_GPIO\n");
    uart_puts("[CPU] TRIGGER_EJTAG_P3_4K\n");
    {
        uint32_t guard = 250000u;
        while (REG32(0xA0009104u) != 0x4B34D04Eu && --guard != 0u) {
            __asm__ __volatile__("nop");
        }
        if (guard == 0u) {
            fail_halt("EJTAG_P3_4K_TO", REG32(0xA0009104u), 0x4B34D04Eu);
        }
    }

    /* Toggle apb_smp_ctrl.core1_boot_addr[31:2] & core1_online_ack[16] before/with Core 1 release! */
    SMP_C1_CTRL = 0u;
    SMP_C1_ADDR = 0xFFFFFFFCu;
    SMP_C1_ADDR = 0x00000000u;
    SMP_C1_ADDR = (uint32_t)core1_p3_worker;
    SMP_C1_ARG  = 0x50330001u;
    SMP_C1_CTRL = 0x00010001u;
    (void)SMP_C1_CTRL;
    SMP_C1_CTRL = 0x00000001u;

    /* ---------------------------------------------------------------------
     * Step 2: ddr4c_axi_frontend aw_age[0] & ar_age[0] 8'hFF Saturation
     *         + ddr4c_maint_seq Open-Bank ST_PHYUPD (CMD_PREA)
     * --------------------------------------------------------------------- */
    {
        uint32_t base_cfg = DDR_C_CFG & ~(3u << 6); /* page_policy = 0 (Open-Page) */
        REG32(0xA000DC90u) = base_cfg;

        /* Pass A: Saturate aw_age[0] to 8'hFF (18 UC DDR4 stores fill 16-entry cmd_queue
         * during Self-Refresh so store #17 holds s_axi_awvalid=1 && !s_axi_awready >300 cyc
         * until Core 1 clears sr_req via S1 kseg1 APB!) */
        DDR_C_CFG = base_cfg | (1u << 10);
        uint32_t guard = 10000u;
        while (((DDR_C_STATUS & (1u << 2)) == 0u) && --guard != 0u) {
            __asm__ __volatile__("nop");
        }
        c0_send_c1_cmd(1u);
        c0_wait_c1_ack(1u);
        for (uint32_t k = 0; k < 18u; k++) {
            REG32(0xA8004000u + (k * 32u)) = 0u;
        }
        c0_wait_c1_ack(10u);

        /* Pass B: Saturate ar_age[0] to 8'hFF (16 UC DDR4 stores fill cmd_queue during
         * Self-Refresh, then 1 UC DDR4 load holds s_axi_arvalid=1 && !s_axi_arready >300 cyc!) */
        DDR_C_CFG = base_cfg | (1u << 10);
        guard = 10000u;
        while (((DDR_C_STATUS & (1u << 2)) == 0u) && --guard != 0u) {
            __asm__ __volatile__("nop");
        }
        c0_send_c1_cmd(1u);
        c0_wait_c1_ack(1u);
        for (uint32_t k = 0; k < 16u; k++) {
            REG32(0xA8004000u + (k * 32u)) = 0u;
        }
        (void)REG32(0xA8004380u);
        c0_wait_c1_ack(10u);
        DMA_GLOBAL_CTRL = 1u;

        /* Open a DDR4 bank under Open-Page policy, then trigger short WLVL PHY training
         * so train_phyupd_req enters ddr4c_maint_seq ST_PHYUPD with any_bank_open == 1 -> CMD_PREA! */
        (void)REG32(0xA8004000u);
        DDR_PHY_CTRL = 0x00000007u; /* train_en=1, start_pulse=1, wlvl_en=1 */
        guard = 60000u;
        while (((DDR_PHY_STATUS & 0x08u) == 0u) && --guard != 0u) {
            __asm__ __volatile__("nop");
        }
        /* Also exercise page_policy = 1 (Close-Page) and 2 (Smart-Page) & map_mode = 1 for functional cov */
        DDR_C_CFG = (base_cfg & ~0x2u) | (1u << 6); /* ECC=0 temporarily for map_mode=1 touch */
        run_sw_cmd(4u);
        uint32_t orig_map = DDR_C_ADDR_MAP;
        DDR_C_ADDR_MAP = (orig_map & ~0x3u) | 0x1u;
        REG32(0xA8004000u) = 0u;
        (void)REG32(0xA8004000u);
        run_sw_cmd(4u);
        DDR_C_ADDR_MAP = orig_map;
        DDR_C_CFG = base_cfg | (2u << 6);
        REG32(0xA8004000u) = 0u;
        DDR_C_CFG = base_cfg;
    }

    /* ---------------------------------------------------------------------
     * Step 3: dcache UC_COH_RD State + LL/SC Contention + S->M Upgrade Race +
     *         Dirty-Victim Eviction vs Peer Invalidation Race
     * --------------------------------------------------------------------- */
    /* 3a: UC_COH_RD (Core 0 caches 0x80009600, then performs 360 uncached stores
     *     to 0xA0009600 while Core 1 generates dense SCU snoops on set 0x600) */
    REG32(0x80009600u) = 0x55AA1234u;
    (void)REG32(0x80009600u);
    c0_send_c1_cmd(2u);
    c0_wait_c1_ack(2u);
    for (uint32_t k = 0; k < 360u; k++) {
        REG32(0xA0009600u) = 0xA0000000u + k;
    }
    c0_wait_c1_ack(20u);

    /* 3b: Contended LL/SC loop -> sc_compare_abort & SCU_UPGRADE_REQ/SCU_MISS_REQ -> IDLE */
    REG32(0x80009500u) = 0u;
    c0_send_c1_cmd(3u);
    c0_wait_c1_ack(3u);
    for (uint32_t k = 0; k < 220u; k++) {
        (void)p3_llsc_race_step(0x80009500u, (k + 3u) & 7u);
        REG32(0x80009500u) = 0xC0000000u + k;
    }
    c0_wait_c1_ack(30u);

    /* 3c: Synchronized S->M upgrade_became_rfo + dirty-victim scu_wb_cancelled */
    REG32(0x80009540u) = 0x11223344u;
    P3_BAR_C0 = 0u;
    P3_BAR_C1 = 0u;
    c0_send_c1_cmd(4u);
    c0_wait_c1_ack(4u);
    for (uint32_t k = 1u; k <= 160u; k++) {
        while (P3_BAR_C1 < k) { }
        (void)REG32(0x80009540u); /* Both Core 0 and Core 1 now hold 0x80009540 in Shared (S)! */
        P3_BAR_C0 = k;
        for (uint32_t d = 0; d < ((k + 1u) & 3u); d++) __asm__ __volatile__("nop");
        REG32(0x80009540u) = 0xB0000000u + k;
    }
    for (uint32_t r = 0; r < 80u; r++) {
        for (uint32_t w = 0; w < 5u; w++) {
            REG32(0x80004240u + (w * 0x800u)) = 0xD0000000u + r + w;
        }
    }
    c0_wait_c1_ack(40u);

    /* ---------------------------------------------------------------------
     * Step 4: mips_soc_impl 4-Master Concurrent Uncached Store Storm
     *         (Print trigger FIRST so UART TX completes before launching Core 1,
     *          DMA Ch0/Ch1 -> S0 SRAM [25% AW_HS density], Core 0 -> S0 SRAM,
     *          Core 1 -> S1 APB, and EJTAG -> S1 APB in full parallel overlap!)
     * --------------------------------------------------------------------- */
    GPIO_DIR = 0u;
    REG32(0xA0009108u) = 0u;
    uart_puts("[CPU] TRIGGER_EJTAG_P3_STORM\n");
    while ((UART_LSR & 0x40u) == 0u) { }
    DMA_CH_REG(0u, 0x00u) = 0x00018000u;
    DMA_CH_REG(0u, 0x04u) = 0x0001A000u;
    DMA_CH_REG(0u, 0x08u) = 8192u;
    DMA_CH_REG(0u, 0x0Cu) = 0x01u;
    DMA_CH_REG(1u, 0x00u) = 0x00018000u;
    DMA_CH_REG(1u, 0x04u) = 0x08002000u;
    DMA_CH_REG(1u, 0x08u) = 512u;
    DMA_CH_REG(1u, 0x0Cu) = 0x01u;
    c0_send_c1_cmd(5u);
    c0_wait_c1_ack(5u);
    p3_sram_uc_storm(0xA0008000u, 1800u);
    c0_wait_c1_ack(50u);
    {
        uint32_t guard = 250000u;
        while (((DMA_CH_REG(0u, 0x10u) & 1u) != 0u ||
                (DMA_CH_REG(1u, 0x10u) & 1u) != 0u ||
                REG32(0xA0009108u) != 0x5354D04Eu) && --guard != 0u) {
            __asm__ __volatile__("nop");
        }
        DMA_IRQ_STATUS = 0xFFu;
        GPIO_DATA = 0u;
    }

    /* ---------------------------------------------------------------------
     * Step 5: mips_cp0 IntCtl.IPTI=2..7 Sweep, mips_micro_tlb 17-Row COND
     *         Sweep, and Core 1 External Interrupts ext_int[2:0]
     * --------------------------------------------------------------------- */
    p3_sweep_ipti_timer_irqs();
    exercise_micro_tlb_full_cond(0x00010000u);

    /* Route VIC interrupts to Core 1 via SMP_IRQ_AFF_C1 (0xFFF) while masking C0 */
    SMP_IRQ_AFF_C0 = 0x000u;
    SMP_IRQ_AFF_C1 = 0xFFFu;
    VIC_EN_SET     = 0x0FFFu;
    /* Pulse all 12 VIC soft sources so apb_smp_ctrl.irq_out_c1[11:0] toggles 0->1->0! */
    VIC_SOFT       = 0x0FFFu;
    (void)VIC_MASKED;
    VIC_SOFT_CLR   = 0x0FFFu;

    c0_send_c1_cmd(6u);
    /* 1) Wait for Core 1 ready for ext_int[0] (MMU_IPI0 -> target Core 1) */
    c0_wait_c1_ack(61u);
    REG32(MMU_IPI0_BASE + 0x3Cu) = 0u;
    REG32(MMU_IPI0_BASE + 0x20u) = 0x00005A01u; /* target=1 (Core 1), gen=0x5A */
    REG32(MMU_IPI0_BASE + 0x24u) = 0x00000033u;
    REG32(MMU_IPI0_BASE + 0x28u) = 0x00055555u;
    REG32(MMU_IPI0_BASE + 0x2Cu) = 0x00000000u;
    REG32(MMU_IPI0_BASE + 0x30u) = 1u;

    /* 2) Wait for Core 1 ready for ext_int[1] (SMP_IPI_C1_SET) */
    c0_wait_c1_ack(62u);
    SMP_IPI_C1_SET = 1u;

    /* 3) Wait for Core 1 ready for ext_int[2] (smp_ext_irq_c1 via real Timer IRQ source 0!) */
    c0_wait_c1_ack(63u);
    TMR_INT  = 1u;
    TMR_LOAD = 8u;
    TMR_CTRL = 0x3u;
    c0_wait_c1_ack(60u);
    TMR_CTRL = 0u;
    TMR_INT  = 1u;

    VIC_SOFT_CLR   = 0x0FFFu;
    VIC_EN_CLR     = 0xFFFFu;
    SMP_IRQ_AFF_C1 = 0x000u;
    SMP_IRQ_AFF_C0 = 0xFFFu;

    /* ---------------------------------------------------------------------
     * Step 6: MMU_IPI0 & MMU_IPI1 Full Bit/Fault/Timeout/Stale/Core1-Reset
     *         Sweep + MMU_CTX Stale/Timeout & 256-Gen Allocator Sweep
     *         (Accessed via kseg1 0xA400_xxxx so hardware TLB shootdowns with
     *          tlb_inv_wired_floor=0 never fault on APB accesses, then restore
     *          wired 0xC000_xxxx TLB slots 0..7 immediately after!)
     * --------------------------------------------------------------------- */
    c0_send_c1_cmd(7u);
    c0_wait_c1_ack(70u);

    for (uint32_t b = 0; b < 2u; b++) {
        uint32_t base = (b == 0u) ? K1_MMU_IPI0_BASE : K1_MMU_IPI1_BASE;
        /* Sweep all payload register bits 1s & 0s + scopes 0..2 */
        static const uint32_t vpns[4] = { 0x000FFFFFu, 0x00000000u, 0x000AAAAAu, 0x00055555u };
        static const uint32_t gens[4] = { 0xFFu, 0x00u, 0xAAu, 0x55u };
        for (uint32_t p = 0; p < 4u; p++) {
            REG32(base + 0x38u) = 0x3Fu;
            REG32(base + 0x3Cu) = 0x0u;
            REG32(base + 0x20u) = (gens[p] << 8) | (p & 1u);
            REG32(base + 0x24u) = gens[p];
            REG32(base + 0x28u) = vpns[p];
            REG32(base + 0x2Cu) = p & 3u;
            (void)REG32(base + 0x20u);
            (void)REG32(base + 0x24u);
            (void)REG32(base + 0x28u);
            (void)REG32(base + 0x2Cu);
            REG32(base + 0x30u) = 1u;
            for (volatile uint32_t w = 0; w < 16u; w++) __asm__ __volatile__("nop");
            (void)REG32(base + 0x34u);
        }
        /* Fault 0: target_present = 0 -> immediate timeout */
        REG32(base + 0x38u) = 0x3Fu;
        REG32(base + 0x3Cu) = 0x1u;
        REG32(base + 0x30u) = 1u;
        (void)REG32(base + 0x34u);
        (void)REG32(base + 0x3Cu);

        /* Fault 2 + Fault 1: stale_ack (bit 2) + ack blocked (bit 1 -> 64-cycle timeout + busy reject!) */
        REG32(base + 0x38u) = 0x3Fu;
        REG32(base + 0x3Cu) = 0x4u; /* Flip ack_generation[0] -> triggers stale_ack, then stays busy until timeout! */
        REG32(base + 0x20u) = 0x0000A501u;
        REG32(base + 0x30u) = 1u;
        REG32(base + 0x30u) = 1u;   /* Back-to-back send while busy -> triggers rejected_pulse! */
        for (volatile uint32_t w = 0; w < 90u; w++) __asm__ __volatile__("nop");
        (void)REG32(base + 0x34u);

        REG32(base + 0x38u) = 0x3Fu;
        REG32(base + 0x3Cu) = 0x2u; /* Block ack_valid -> counts 0..63 -> timeout! */
        REG32(base + 0x30u) = 1u;
        for (volatile uint32_t w = 0; w < 90u; w++) __asm__ __volatile__("nop");
        (void)REG32(base + 0x34u);
        REG32(base + 0x3Cu) = 0x0u;
        REG32(base + 0x38u) = 0x3Fu;
    }

    REG32(K1_MMU_IPI0_BASE + 0x3Cu) = 0x8u; /* Assert core1_reset_req -> core1_in_reset = 1! */
    /* Issue cached miss/store on Core 0 while core1_in_reset==1 -> exercises mips_soc_impl SCU snoop bypass! */
    REG32(0x80009700u) = 0xCAFE1234u;
    p3_cache_hit_wb_inv_d(0x80009700u);
    REG32(0x80009700u) = 0x1234CAFEu;
    REG32(K1_MMU_IPI0_BASE + 0x3Cu) = 0x0u; /* Release core1_reset_req */

    /* MMU_CTX (0xA4009000): shootdown stale_ack, busy reject, 64-cycle timeout, and 256-gen sweep */
    REG32(K1_MMU_CTX_BASE + 0x00u) = 0x00005A11u; /* asid=0x11, gen=0x5A */
    REG32(K1_MMU_CTX_BASE + 0x04u) = 0x000FFFFFu;
    REG32(K1_MMU_CTX_BASE + 0x04u) = 0x00000000u;
    REG32(K1_MMU_CTX_BASE + 0x08u) = 0x2u;
    REG32(K1_MMU_CTX_BASE + 0x1Cu) = 1u;          /* shootdown_req */
    REG32(K1_MMU_CTX_BASE + 0x1Cu) = 1u;          /* shootdown_req while busy -> sd_rejected! */
    REG32(K1_MMU_CTX_BASE + 0x20u) = 0x0000A501u; /* wrong gen 0xA5 != 0x5A -> shootdown_stale_ack! */
    for (volatile uint32_t w = 0; w < 90u; w++) __asm__ __volatile__("nop"); /* let 64-cycle sd_timeout fire! */
    (void)REG32(K1_MMU_CTX_BASE + 0x24u);
    /* Legal shootdown + matching ack */
    REG32(K1_MMU_CTX_BASE + 0x00u) = 0x00003C22u;
    REG32(K1_MMU_CTX_BASE + 0x1Cu) = 1u;
    REG32(K1_MMU_CTX_BASE + 0x20u) = 0x00003C01u;
    (void)REG32(K1_MMU_CTX_BASE + 0x24u);

    /* 256-iteration alloc -> release sweep on ASID, Root, Context, and Page allocators
     * to toggle all 8 generation[7:0] bits 0->1->0 across all 4 allocator modules! */
    for (uint32_t g = 0; g < 260u; g++) {
        REG32(K1_MMU_CTX_BASE + 0x14u) = 1u; /* ASID alloc */
        uint32_t ag = REG32(K1_MMU_CTX_BASE + 0x00u);
        REG32(K1_MMU_CTX_BASE + 0x18u) = 0x80000000u | (ag & 0xFFFFu); /* ASID release */

        REG32(K1_MMU_CTX_BASE + 0x28u) = 1u; /* Root alloc */
        uint32_t r_addr = REG32(K1_MMU_CTX_BASE + 0x28u);
        uint32_t r_gen  = REG32(K1_MMU_CTX_BASE + 0x2Cu);
        REG32(K1_MMU_CTX_BASE + 0x2Cu) = r_addr;
        REG32(K1_MMU_CTX_BASE + 0x30u) = 0x80000000u | (r_gen & 0xFFu); /* Root release */

        REG32(K1_MMU_CTX_BASE + 0x40u) = 1u; /* Page alloc */
        uint32_t p_addr = REG32(K1_MMU_CTX_BASE + 0x40u);
        uint32_t p_gen  = REG32(K1_MMU_CTX_BASE + 0x44u);
        REG32(K1_MMU_CTX_BASE + 0x44u) = p_addr;
        REG32(K1_MMU_CTX_BASE + 0x48u) = 0x80000000u | (p_gen & 0xFFu); /* Page release */

        REG32(K1_MMU_CTX_BASE + 0x3Cu) = 1u; /* Context alloc */
        uint32_t c_ag   = REG32(K1_MMU_CTX_BASE + 0x00u);
        uint32_t c_root = REG32(K1_MMU_CTX_BASE + 0x28u);
        REG32(K1_MMU_CTX_BASE + 0x2Cu) = c_root;
        REG32(K1_MMU_CTX_BASE + 0x3Cu) = 0x80000000u | (c_ag & 0xFFFFu); /* Context release */
    }

    p3_restore_wired_apb_tlb();

    /* ---------------------------------------------------------------------
     * Step 7: apb_crypto_engine Busy-Retrigger + TRNG LFSR + u_icg_crypto Gate
     *         + qspi_apb_integration Boundary Reads
     * --------------------------------------------------------------------- */
    CRYPTO_CTRL = 0x01u; /* Start AES-128 */
    CRYPTO_CTRL = 0x01u; /* Re-write start while aes_busy==1 -> covers (!aes_busy) == 0 (`1 0`)! */
    while ((CRYPTO_STAT & 0x02u) == 0u) { }
    CRYPTO_STAT = 0x02u;

    CRYPTO_CTRL = 0x02u; /* Start SHA-256 (pwdata[1]=1!) */
    CRYPTO_CTRL = 0x02u; /* Re-write start while sha_busy==1 -> covers (!sha_busy) == 0 (`1 0`)! */
    for (uint32_t t = 0; t < 320u; t++) {
        (void)CRYPTO_TRNG; /* Advance/sample LFSR >256 cycles across all 16 4-tap XOR states */
    }
    while ((CRYPTO_STAT & 0x08u) == 0u) { }
    CRYPTO_STAT = 0x0Au;

    /* Gate & ungate Crypto ICG via PMU_CG_CFG (offset +0x08) -> covers clkgate_icg enable=0 & latch=0! */
    PMU_CG_CFG = 0x00u;
    (void)PMU_CG_CFG;
    for (volatile uint32_t w = 0; w < 16u; w++) __asm__ __volatile__("nop");
    PMU_CG_CFG = 0xFFu;
    (void)PMU_CG_CFG;

    /* qspi_apb_integration boundary reads: QCMD_TRIG read (1 1 0 1) & +0x1A0 out-of-window read (1 1 0) */
    (void)QCMD_TRIG;
    (void)REG32(QSPI_BASE + 0x1A0u);

    /* ---------------------------------------------------------------------
     * Step 8: Multi-Engine In-Flight WDT Warm Reset Launch
     *         (Covers active-state -> IDLE warm-reset arcs across DMA, QSPI,
     *          I2C, UART, ETH, and DDR4 PHY while rebooting cleanly!)
     * --------------------------------------------------------------------- */
    BOOT_STAGE_REG = 0x13u;
    BOOT_FAIL_REG  = 0x5033CAFEu;
    uart_puts("[SKU13] Launching multi-engine active WDT warm reset...\n");
    while ((UART_LSR & 0x40u) == 0u) { }

    /* Arm WDT for ~80 cycles, then kick off slow QSPI command + I2C START + DMA copy + UART TX */
    WDT_LOAD = 96u;
    WDT_CTRL = 0x3u; /* en=1, rst_en=1 */

    QCMD_CTRL    = 1u;
    QCMD_CLK_DIV = 16u;
    QCMD_ADDR    = 0x00123456u;
    QCMD_LEN     = 16u;
    QCMD_LUT0    = 0x04180003u; /* CMD 0x03 + 24-bit ADDR -> holds ST_CMD/ST_ADDR across WDT reset */
    QCMD_TRIG    = 0u;

    I2C_PRER_LO  = 16u;
    I2C_PRER_HI  = 0u;
    I2C_CTR      = 0x80u;
    I2C_TXR      = 0xA0u;
    I2C_CR       = 0x90u; /* STA | WR */

    DMA_CH_REG(0u, 0x00u) = 0x08000000u;
    DMA_CH_REG(0u, 0x04u) = 0x08002000u;
    DMA_CH_REG(0u, 0x08u) = 2048u;
    DMA_CH_REG(0u, 0x0Cu) = 0x01u;

    UART_THR     = 0x55u;

    for (;;) {
        __asm__ __volatile__("nop");
    }
}
