/* =============================================================================
 * Workload 11 (P2 — Dual-Core CPU, MMU, 64-Entry TLB, I$/D$/L2 & ISA Closure):
 *   100% pure-hardware stimulus on frozen Dual-Core Gateway ASIC SKU:
 *   - Core 0 & Core 1 I-Cache 4-way x 256-bit (1s/0s) refill + hit-read +
 *     CACHE 0x10 (Hit_Invalidate_I) hit-invalidation & maint_addr sweep
 *   - Core 0 & Core 1 User-Mode Reverse-Endian (Status.RE=1, KSU=2'b10) +
 *     Kernel-Mode SWL/SWR/LWL/LWR all 4 byte alignments, COP1X (PREFX + RI),
 *     BLEZ/BGTZ/BLTZ/BGEZ, delay-slot SYSCALL, Cause.IP1 software interrupt
 *   - Core 0 & Core 1 MDU functional corners (signed DIV |rt|>|rs|, short
 *     MADD/MSUB/MADDU/MSUBU, divisor bit toggles) + mid-op Timer-IRQ flushes
 *     (ST_DIV_ITR/ST_DIV_FIX/ST_MUL/ST_ACC -> ST_IDLE) + perf counter boost
 *   - Core 0 & Core 1 u_mmu_i (AdEL, TLBL Invalid V=0, TLB Multi-Hit MCheck),
 *     TLBP multi-hit Status.TS, 64-entry TLB PageMask/VPN2/PFN sweep,
 *     I-Cache Timer-IRQ flushes (UC_RDATA->UC_DRAIN, REFILL, MISS), and
 *     Branch-Delay-Slot 8-beat DECERR CacheErr (axi_crossbar rd_beat[DEC])
 *   - Dual-Core SCU MESI upgrade_line_buf 256-bit 1s/0s S->M upgrades, 4-way
 *     clean snoop invalidation, u_l2_cache & u_ddr_l2_cache 4-way data/tag
 *     sweeps, and high-VA DDR4 WAIT/BEQL/LL-SC/micro_i_pfn execution
 * ============================================================================= */
#include "sku_common.h"

#define P2_STATE_BASE(cid)  (0xA000DC00u + ((cid) * 0x40u))
#define C1_STAGE            REG32(0xA000DC90u)
#define C0_STAGE            REG32(0xA000DC94u)

#define QCMD_CTRL           REG32(QSPI_BASE + 0x020u)
#define QCMD_STATUS         REG32(QSPI_BASE + 0x024u)
#define QCMD_CLK_DIV        REG32(QSPI_BASE + 0x028u)
#define QCMD_CS_CTRL        REG32(QSPI_BASE + 0x02Cu)
#define QCMD_TIMEOUT        REG32(QSPI_BASE + 0x038u)
#define QCMD_LUT0           REG32(QSPI_BASE + 0x040u)
#define QCMD_TRIG           REG32(QSPI_BASE + 0x120u)
#define QCMD_LEN            REG32(QSPI_BASE + 0x128u)

extern void p2_gen_exc_handler(void);
extern void p2_tlb_exc_handler(void);
extern void p2_ejtag_dbg_handler(void);
extern void p2_exercise_ejtag_regs(uint32_t state_base);
extern uint32_t p2_cache_err_stub_start[];
extern uint32_t p2_cache_err_stub_end[];
extern uint32_t p2_user_re_stub_start[];
extern uint32_t p2_user_re_stub_end[];
extern uint32_t p2_high_va_wait_beql_start[];
extern uint32_t p2_high_va_wait_beql_end[];

extern void p2_enter_user_re_mode(uint32_t user_va, uint32_t scratch_va, uint32_t state_base);
extern void p2_run_isa_mdu_corners(uint32_t scratch_kseg0);
extern void p2_mdu_timer_flush_once(uint32_t delta);
extern void p2_trigger_sw_ip1(void);
extern void p2_jump_and_recover(uint32_t fault_va, uint32_t state_base);
extern void p2_load_and_recover(uint32_t fault_va, uint32_t state_base);
extern void p2_icache_irq_flush(uint32_t slow_va, uint32_t state_base, uint32_t delta);
extern void p2_trigger_bd_cache_err(uint32_t page_end_va, uint32_t state_base);

extern void p2_cache_hit_inv_i(uint32_t va);
extern void p2_cache_idx_inv_i(uint32_t va);
extern void p2_cache_hit_wb_inv_d(uint32_t va);
extern void p2_cache_hit_inv_d(uint32_t va);
extern void p2_trigger_dcache_wb_err(uint32_t kseg0_ro_va, uint32_t state_base);

extern void p2_tlb_write_indexed(uint32_t idx, uint32_t hi, uint32_t lo0, uint32_t lo1, uint32_t mask);
extern uint32_t p2_tlb_read_indexed(uint32_t idx);
extern uint32_t p2_tlb_probe_only(uint32_t hi);
extern uint32_t p2_tlb_probe_check_ts(uint32_t hi);
extern void p2_restore_wired_apb_tlb(void);
extern uint32_t p2_ll_sc_probe(uint32_t va);
extern void p2_boost_perf_counters(uint32_t iters);

typedef void (*fn_void_t)(void);

static inline uint32_t make_lo(uint32_t pa, uint32_t flags) {
    return ((pa >> 12) << 6) | flags;
}

static void qcmd_wait_idle(void) {
    uint32_t guard = 80000u;
    while ((QCMD_STATUS & 1u) != 0u && --guard != 0u) {
        __asm__ __volatile__("nop");
    }
}

static void qcmd_hold_arbiter(uint32_t clk_div) {
    qcmd_wait_idle();
    QCMD_CTRL    = 1u;
    QCMD_CS_CTRL = 0u;
    QCMD_CLK_DIV = clk_div;
    QCMD_TIMEOUT = 40000u;
    QCMD_LEN     = 0u;
    QCMD_LUT0    = 0x0000009Fu;
    QCMD_TRIG    = 0u;
}

static void install_cache_err_vector(void) {
    volatile uint32_t *dst_uc = (volatile uint32_t *)0xA0000100u;
    volatile uint32_t *dst_c  = (volatile uint32_t *)0x80000100u;
    const uint32_t *src = p2_cache_err_stub_start;
    uint32_t n = 0;
    while (src < p2_cache_err_stub_end) {
        uint32_t w = *src++;
        dst_uc[n] = w;
        dst_c[n]  = w;
        n++;
    }
    p2_cache_hit_wb_inv_d(0x80000100u);
    p2_cache_hit_wb_inv_d(0x80000120u);
    p2_cache_idx_inv_i(0x80000100u);
    p2_cache_idx_inv_i(0x80000120u);
    __asm__ __volatile__("sync" ::: "memory");
}

/* Exercise all 256 data bits across all 4 ways of I-Cache + CACHE 0x10 Hit_Invalidate_I */
static void exercise_icache_4way_256b(uint32_t base_kseg0) {
    /* For 4 sets (s=0..3) and 4 ways (way=0..3, stride 0x800 = 2 KiB):
     * Build two 2-line (64B) stubs per way:
     *   Pattern 1s:
     *     Line 0 (+0x00): word0=jr $ra, word1=nop, words2..7=0xFFFFFFFF (bits [255:64] = 1)
     *     Line 1..2 (+0x20..+0x5F): +0x38 = b +12 (0x10000003), +0x3C = nop,
     *       +0x40..+0x44 = 0xFFFFFFFF (bits [63:0] = 1!), +0x48 = jr $ra, +0x4C = nop, +0x50..+0x5C = 0xFFFFFFFF
     *   Then overwrite with Pattern 0s (all NOPs 0x00000000 + jr $ra at word6/word0) so every bit [255:0]
     *   toggles 0->1->0 in BOTH wdata and rdata/mbist_rdata of g_data_sram[0..3]! */
    for (uint32_t pass = 0; pass < 2u; pass++) {
        for (uint32_t way = 0; way < 4u; way++) {
            uint32_t wbase = base_kseg0 + (way * 0x800u);
            volatile uint32_t *p = (volatile uint32_t *)wbase;
            if (pass == 0u) {
                p[0] = 0x03E00008u; /* jr $ra */
                p[1] = 0x00000000u; /* nop */
                for (uint32_t k = 2; k < 8u; k++) p[k] = 0xFFFFFFFFu;

                for (uint32_t k = 8; k < 14u; k++) p[k] = 0x00000000u;
                p[14] = 0x10000003u; /* b +12 -> jumps to p[18] */
                p[15] = 0x00000000u;
                p[16] = 0xFFFFFFFFu; /* bits [31:0]  = all 1s */
                p[17] = 0xFFFFFFFFu; /* bits [63:32] = all 1s */
                p[18] = 0x03E00008u; /* jr $ra */
                p[19] = 0x00000000u;
                for (uint32_t k = 20; k < 24u; k++) p[k] = 0xFFFFFFFFu;
            } else {
                for (uint32_t k = 0; k < 6u; k++) p[k] = 0x00000000u;
                p[6] = 0x03E00008u; /* jr $ra (word 7 is 0x00000000!) */
                p[7] = 0x00000000u;

                for (uint32_t k = 8; k < 22u; k++) p[k] = 0x00000000u;
                p[22] = 0x03E00008u;
                p[23] = 0x00000000u;
            }
            p2_cache_hit_wb_inv_d(wbase + 0x00u);
            p2_cache_hit_wb_inv_d(wbase + 0x20u);
            p2_cache_hit_wb_inv_d(wbase + 0x40u);
            p2_cache_idx_inv_i(wbase + 0x00u);
            p2_cache_idx_inv_i(wbase + 0x20u);
            p2_cache_idx_inv_i(wbase + 0x40u);
            __asm__ __volatile__("sync" ::: "memory");
        }
        /* First call refills all 4 ways; second call hits all 4 ways (reading rdata[255:0]!) */
        for (uint32_t rep = 0; rep < 2u; rep++) {
            for (uint32_t way = 0; way < 4u; way++) {
                uint32_t wbase = base_kseg0 + (way * 0x800u);
                ((fn_void_t)(wbase + 0x00u))();
                ((fn_void_t)(wbase + 0x20u))();
            }
        }
        /* Hit-invalidate active lines in I-Cache (covers icache.v lines 479-480!) */
        for (uint32_t way = 0; way < 4u; way++) {
            uint32_t wbase = base_kseg0 + (way * 0x800u);
            p2_cache_hit_inv_i(wbase + 0x00u);
            p2_cache_hit_inv_i(wbase + 0x40u);
        }
    }
    /* Toggle all maint_addr bits in icache & dcache */
    p2_cache_hit_inv_i(0xFFFFFFFFu);
    p2_cache_hit_inv_i(0x80000000u);
    p2_cache_hit_inv_d(0xFFFFFFFFu);
    p2_cache_hit_inv_d(0x80000000u);
}

static void run_per_core_p2_suite(uint32_t cid) {
    uint32_t sbase = P2_STATE_BASE(cid);
    REG32(sbase + 0x00u) = 0u;
    REG32(sbase + 0x04u) = 0u;
    REG32(sbase + 0x08u) = 0u;
    REG32(sbase + 0x0Cu) = 0u;
    REG32(sbase + 0x10u) = 0u;

    if (cid == 0u) {
        EXC_HOOK_C0_GEN = (uint32_t)&p2_gen_exc_handler;
        EXC_HOOK_C0_TLB = (uint32_t)&p2_tlb_exc_handler;
    } else {
        EXC_HOOK_C1_GEN = (uint32_t)&p2_gen_exc_handler;
        EXC_HOOK_C1_TLB = (uint32_t)&p2_tlb_exc_handler;
    }
    REG32(0xA000DD10u + (cid * 4u)) = (uint32_t)&p2_ejtag_dbg_handler;
    __asm__ __volatile__("sync" ::: "memory");

    /* 0. EJTAG CP0 DESAVE/DEPC/DBD 32-bit toggle closure on both cores */
    p2_exercise_ejtag_regs(sbase);

    /* 1. 4-way 256-bit I-Cache refill/hit/Hit_Invalidate_I closure */
    exercise_icache_4way_256b(cid == 0u ? 0x80010000u : 0x80012000u);

    /* 2. Kernel ISA, COP1X, branches, LWL/LWR/SWL/SWR, delay-slot SYSCALL & MDU corners */
    uint32_t kscratch = (cid == 0u) ? 0x80014800u : 0x80016800u;
    p2_run_isa_mdu_corners(kscratch);

    /* 3. Mid-operation MDU Timer-IRQ flushes across ST_DIV_ITR, ST_DIV_FIX, ST_MUL, ST_ACC */
    for (uint32_t d = 24u; d <= 80u; d += 4u) {
        p2_mdu_timer_flush_once(d);
    }

    /* 4. Software Interrupt Cause.IP1 */
    p2_trigger_sw_ip1();

    /* 5. 64-Entry TLB Full Storage Toggle + Per-Slot KUSEG CAM Lookup Hit & ASID-Mismatch Sweep */
    uint32_t stub_pa = (cid == 0u) ? 0x00014000u : 0x00016000u;
    volatile uint32_t *tlb_stub = (volatile uint32_t *)(0xA0000000u | stub_pa);
    tlb_stub[0] = 0x03E00008u; /* jr $ra */
    tlb_stub[1] = 0x00000000u; /* nop */
    p2_cache_idx_inv_i(0x80000000u | stub_pa);

    for (uint32_t idx = 0; idx < 64u; idx++) {
        p2_tlb_write_indexed(idx, 0x7FFFE0FFu, 0x3FFFFFFFu, 0x3FFFFFFFu, 0x1FFE0000u);
        (void)p2_tlb_read_indexed(idx);
        p2_tlb_write_indexed(idx, (0x60000000u + (idx << 14)), 0u, 0u, 0u);
        (void)p2_tlb_read_indexed(idx);
    }
    /* Exercise g_probe[0..63], g_lookup0[0..63] (I-side), and g_lookup1[0..63] (D-side)
     * for BOTH (vpn2_match=1, asid_match=1) AND (vpn2_match=1, asid_match=0, G=0)! */
    for (uint32_t idx = 0; idx < 64u; idx++) {
        uint32_t va = 0x01000000u + (idx << 13);
        /* Install non-global (G=0 -> flags=0x16: C=2 uncached, D=1, V=1, G=0) with ASID=0x2A */
        p2_tlb_write_indexed(idx, va | 0x2Au, make_lo(stub_pa, 0x16u), 0u, 0u);
        /* Hit with matching ASID=0x2A on probe, I-fetch, and D-load */
        (void)p2_tlb_probe_only(va | 0x2Au);
        ((fn_void_t)va)();
        (void)REG32(va);
        /* VPN2 match with mismatching ASID=0x2B on probe, I-fetch, and D-load */
        (void)p2_tlb_probe_only(va | 0x2Bu);
        p2_jump_and_recover(va, sbase);
        p2_load_and_recover(va, sbase);
        /* Clear slot to non-matching VPN2 */
        p2_tlb_write_indexed(idx, (0x60000000u + (idx << 14)), 0u, 0u, 0u);
    }
    p2_restore_wired_apb_tlb();

    /* 5b. Dirty D-Cache Hit_Writeback_Inv_D (CACHE 0x15) to read-only S4 Boot ROM & S2 SPI Flash:
     *     Exercises dcache.v:923 (maint_error<=1 on BRESP=SLVERR), axi_boot_rom.v:191 (8-beat wr_beat+1),
     *     and s4_arlen/s4_awlen/s2_arlen/s2_awlen/flash_arlen[2:0] toggles on both cores! */
    p2_trigger_dcache_wb_err(0x9FC00200u + (cid * 0x40u), sbase);
    p2_trigger_dcache_wb_err(0x90001000u + (cid * 0x40u), sbase);

    /* 6. User-Mode Reverse-Endian (Status.RE=1, KSU=2'b10) SWL/SWR/LWL/LWR all 4 alignments */
    uint32_t code_pa = (cid == 0u) ? 0x00014000u : 0x00016000u;
    uint32_t data_pa = code_pa + 0x1000u;
    volatile uint32_t *uc_code = (volatile uint32_t *)(0xA0000000u | code_pa);
    const uint32_t *usrc = p2_user_re_stub_start;
    uint32_t uw = 0;
    while (usrc < p2_user_re_stub_end) {
        uc_code[uw++] = *usrc++;
    }
    p2_cache_idx_inv_i(0x80000000u | code_pa);
    p2_tlb_write_indexed(8u, 0x00200000u, make_lo(code_pa, 0x1Fu), make_lo(data_pa, 0x1Fu), 0u);
    p2_enter_user_re_mode(0x00200000u, 0x00201010u, sbase);

    /* 7. u_mmu_i & u_mmu_d Fault Corners:
     *    - I-fetch AdEL at 0x7FFF_FFFF and 0x0000_0001 (toggles if_fault_vaddr_q[31:0])
     *    - D-load  AdEL at 0x7FFF_FFFF and 0x0000_0001 (toggles d_fault_vaddr_q[31:0])
     *    - I-fetch TLBL Invalid (TLB hit with V=0 at 0x0030_0000)
     *    - TLBP duplicate multi-hit Status.TS (mips_cp0.v:703)
     *    - I-fetch TLB Multi-Hit Machine Check (ExcCode=0x18 -> u_mmu_i L143-144, mips_tlb:245, mips_cp0:642) */
    p2_jump_and_recover(0x7FFFFFFFu, sbase);
    p2_jump_and_recover(0x00000001u, sbase);
    p2_load_and_recover(0x7FFFFFFFu, sbase);
    p2_load_and_recover(0x00000001u, sbase);

    /* Uncached (C=2 -> flags=0x17u) I-fetch to unmapped DECERR PA 0x3000_0000 -> IBE (if_bus_fault=1, if_cache_fault=0) */
    p2_tlb_write_indexed(9u, 0x00320000u, make_lo(0x30000000u, 0x17u), 0u, 0u);
    p2_jump_and_recover(0x00320000u, sbase);
    p2_tlb_write_indexed(9u, 0x7FC00000u, 0u, 0u, 0u);

    /* I-fetch TLBL Invalid (V=0) */
    p2_tlb_write_indexed(9u, 0x00300000u, make_lo(code_pa, 0x1Du), 0u, 0u); /* V=0 */
    p2_jump_and_recover(0x00300000u, sbase);
    p2_tlb_write_indexed(9u, 0x7FC00000u, 0u, 0u, 0u);

    /* TLBP Multi-Hit + I-fetch Multi-Hit Machine Check */
    p2_tlb_write_indexed(10u, 0x00340000u, make_lo(code_pa, 0x1Fu), 0u, 0u);
    p2_tlb_write_indexed(11u, 0x00340000u, make_lo(code_pa, 0x1Fu), 0u, 0u);
    uint32_t ts_status = p2_tlb_probe_check_ts(0x00340000u);
    if ((ts_status & (1u << 21)) == 0u) {
        fail_halt("TLBP_TS_MISS", ts_status, (1u << 21));
    }
    p2_jump_and_recover(0x00340000u, sbase); /* Handler invalidates slot 11 & clears TS */
    p2_tlb_write_indexed(10u, 0x7FC20000u, 0u, 0u, 0u);

    /* 8. Branch-Delay-Slot 8-Beat DECERR CacheErr (axi_crossbar:608 + mips_cp0:651-654):
     *    Place `jr $t6` (0x01C00008) at last word of even page 0x0040_0FFC (PA=code_pa+0xFFC),
     *    map odd page 0x0040_1000 cached (C=3, V=1) -> unmapped DECERR PA 0x3000_0000! */
    REG32(0xA0000000u | (code_pa + 0xFFCu)) = 0x01C00008u; /* jr $t6 */
    p2_cache_idx_inv_i(0x80000000u | (code_pa + 0xFE0u));
    p2_tlb_write_indexed(12u, 0x00400000u, make_lo(code_pa, 0x1Fu), make_lo(0x30000000u, 0x1Fu), 0u);
    p2_trigger_bd_cache_err(0x00400FFCu, sbase);
    p2_tlb_write_indexed(12u, 0x7FC40000u, 0u, 0u, 0u);

    /* 9. I-Cache UC_RDATA -> UC_DRAIN & REFILL Timer-IRQ Flushes over slow S2 SPI Flash */
    p2_icache_irq_flush(0xB0000200u + (cid * 0x40u), sbase, 48u);
    p2_icache_irq_flush(0xB0000220u + (cid * 0x40u), sbase, 84u);
    p2_icache_irq_flush(0x90003000u + (cid * 0x100u), sbase, 160u);
    p2_icache_irq_flush(0x90003040u + (cid * 0x100u), sbase, 360u);

    /* 10. High-VA DDR4 (0x8FFF_E000 + KUSEG micro_i_pfn 0x0FFFE / 0x08000) WAIT + BEQL + LL/SC */
    uint32_t ddr_hi_kseg0 = 0x8FFFE000u + (cid * 0x200u);
    volatile uint32_t *hi_dst = (volatile uint32_t *)ddr_hi_kseg0;
    const uint32_t *hsrc = p2_high_va_wait_beql_start;
    uint32_t hw = 0;
    while (hsrc < p2_high_va_wait_beql_end) {
        hi_dst[hw++] = *hsrc++;
    }
    for (uint32_t off = 0u; off < 0x80u; off += 0x20u) {
        p2_cache_hit_wb_inv_d(ddr_hi_kseg0 + off);
        p2_cache_idx_inv_i(ddr_hi_kseg0 + off);
    }
    __asm__ __volatile__("sync" ::: "memory");
    ((fn_void_t)ddr_hi_kseg0)();

    /* Also execute via KUSEG TLB with PFN=0x0FFFE and PFN=0x08000 to toggle micro_i_pfn/i_lo */
    uint32_t ddr_lo_kseg0 = 0x88000400u + (cid * 0x200u);
    volatile uint32_t *lo_dst = (volatile uint32_t *)ddr_lo_kseg0;
    hsrc = p2_high_va_wait_beql_start;
    hw = 0;
    while (hsrc < p2_high_va_wait_beql_end) {
        lo_dst[hw++] = *hsrc++;
    }
    for (uint32_t off = 0u; off < 0x80u; off += 0x20u) {
        p2_cache_hit_wb_inv_d(ddr_lo_kseg0 + off);
        p2_cache_idx_inv_i(ddr_lo_kseg0 + off);
    }
    __asm__ __volatile__("sync" ::: "memory");

    p2_tlb_write_indexed(13u, 0x00500000u,
                         make_lo(0x0FFFE000u, 0x1Fu),
                         make_lo(0x08000000u, 0x1Fu), 0u);
    ((fn_void_t)(0x00500000u + (cid * 0x200u)))();
    ((fn_void_t)(0x00501400u + (cid * 0x200u)))();
    p2_tlb_write_indexed(13u, 0x7FC60000u, 0u, 0u, 0u);

    /* Walking-1 LL/SC across 128 MiB cached DDR4 to toggle ll_reservation_addr/lladdr_visible/sc_trace_addr */
    for (uint32_t b = 5u; b <= 26u; b++) {
        uint32_t va = 0x88000000u | ((1u << b) & 0x07FFFFE0u);
        (void)p2_ll_sc_probe(va);
    }
    (void)p2_ll_sc_probe(0x8FFFFFE0u);
    (void)p2_ll_sc_probe(0x88000000u);

    /* 11. Boost BPU mispredict & MDU stall performance counters into upper bits */
    p2_boost_perf_counters(2200u);
}

static void core1_p2_main(uint32_t arg) {
    (void)arg;
    /* Exercise Core 1 IPI alias remap (dual_core_axi_subsystem.v:80-84) on both AR and AW paths:
     *   - MMU_IPI0_BASE + 0x00u (PA 0x4000_A000 -> remapped to 0x4000_B000 on AR)
     *   - MMU_IPI0_BASE + 0x0Cu (PA 0x4000_A00C -> remapped to 0x4000_B00C on AW, harmless no-op)
     *   - MMU_IPI0_BASE + 0x40u (PA 0x4000_A040 -> addr[31:12]==20'h4000a && addr[11:6]!=6'd0 sub-condition) */
    (void)REG32(MMU_IPI0_BASE + 0x00u);
    REG32(MMU_IPI0_BASE + 0x0Cu) = 0u;
    (void)REG32(MMU_IPI0_BASE + 0x40u);
    REG32(MMU_IPI0_BASE + 0x40u) = 0u;

    run_per_core_p2_suite(1u);

    /* Signal ready for I-Cache MISS Timer-IRQ flush (Core 0 holds QSPI arbiter) */
    C1_STAGE = 1u;
    while (C0_STAGE < 1u) { __asm__ __volatile__("nop"); }
    p2_icache_irq_flush(0x90003400u, P2_STATE_BASE(1u), 48u);
    p2_icache_irq_flush(0x90003440u, P2_STATE_BASE(1u), 96u);
    C1_STAGE = 2u;

    /* Shared SCU upgrade_line_buf 256-bit all-1s / all-0s S->M upgrades */
    volatile uint32_t *sh_ones  = (volatile uint32_t *)0x80009000u;
    volatile uint32_t *sh_zeros = (volatile uint32_t *)0x80009020u;
    while (C0_STAGE < 2u) { __asm__ __volatile__("nop"); }
    (void)sh_ones[0];
    (void)sh_zeros[0];
    C1_STAGE = 3u;

    while (C0_STAGE < 3u) { __asm__ __volatile__("nop"); }
    (void)sh_ones[1];
    (void)sh_zeros[1];
    C1_STAGE = 4u;
    while (C0_STAGE < 4u) { __asm__ __volatile__("nop"); }
    /* Core 1 upgrades SHARED -> MODIFIED on all-1s then all-0s lines! */
    sh_ones[2]  = 0xFFFFFFFFu;
    sh_zeros[2] = 0x00000000u;

    /* Fill 4 ways of D-Cache set 0x10 clean on Core 1 for uncached snoop invalidation */
    volatile uint32_t dummy = 0u;
    dummy += REG32(0x80004200u);
    dummy += REG32(0x80004A00u);
    dummy += REG32(0x80005200u);
    dummy += REG32(0x80005A00u);
    (void)dummy;
    C1_STAGE = 5u;

    while (1) {
        __asm__ __volatile__("wait");
    }
}

void core0_main(void) {
    uart_init();
    uart_puts("[SKU11] P2 Dual-Core CPU, MMU, 64-TLB, Cache & ISA Closure...\n");

    ddr4_wait_ready_and_train();
    install_cache_err_vector();

    C0_STAGE = 0u;
    C1_STAGE = 0u;

    /* Release Core 1 in parallel */
    SMP_C1_ADDR = (uint32_t)&core1_p2_main;
    SMP_C1_ARG  = 0u;
    SMP_C1_CTRL = 1u;

    /* Run full per-core P2 suite on Core 0 concurrently with Core 1 */
    run_per_core_p2_suite(0u);

    /* Core 0 I-Cache MISS Timer-IRQ flush while QSPI arbiter holds OWNER_CMD */
    qcmd_hold_arbiter(160u);
    p2_icache_irq_flush(0x90003200u, P2_STATE_BASE(0u), 80u);
    qcmd_wait_idle();

    /* Hold QSPI arbiter for Core 1's I-Cache MISS Timer-IRQ flush */
    while (C1_STAGE < 1u) { __asm__ __volatile__("nop"); }
    qcmd_hold_arbiter(260u);
    C0_STAGE = 1u;
    while (C1_STAGE < 2u) { __asm__ __volatile__("nop"); }
    qcmd_wait_idle();

    /* Dual-Core SCU upgrade_line_buf 256-bit all-1s & all-0s S -> M upgrades */
    volatile uint32_t *sh_ones  = (volatile uint32_t *)0x80009000u;
    volatile uint32_t *sh_zeros = (volatile uint32_t *)0x80009020u;
    for (uint32_t i = 0; i < 8u; i++) {
        sh_ones[i]  = 0xFFFFFFFFu;
        sh_zeros[i] = 0x00000000u;
    }
    p2_cache_hit_wb_inv_d(0x80009000u);
    p2_cache_hit_wb_inv_d(0x80009020u);
    (void)sh_ones[0];
    (void)sh_zeros[0];
    C0_STAGE = 2u;
    while (C1_STAGE < 3u) { __asm__ __volatile__("nop"); }
    /* Both cores hold SHARED; Core 0 upgrades all-1s then all-0s! */
    sh_ones[0]  = 0xFFFFFFFFu;
    sh_zeros[0] = 0x00000000u;

    /* Re-establish all-1s and all-0s in SHARED for Core 1 to upgrade */
    for (uint32_t i = 0; i < 8u; i++) {
        sh_ones[i]  = 0xFFFFFFFFu;
        sh_zeros[i] = 0x00000000u;
    }
    p2_cache_hit_wb_inv_d(0x80009000u);
    p2_cache_hit_wb_inv_d(0x80009020u);
    (void)sh_ones[1];
    (void)sh_zeros[1];
    C0_STAGE = 3u;
    while (C1_STAGE < 4u) { __asm__ __volatile__("nop"); }
    C0_STAGE = 4u;
    while (C1_STAGE < 5u) { __asm__ __volatile__("nop"); }

    /* Fill 4 ways of D-Cache set 0x10 clean on Core 0, then snoop-invalidate all 4 ways on both cores */
    volatile uint32_t dummy = 0u;
    dummy += REG32(0x80004200u);
    dummy += REG32(0x80004A00u);
    dummy += REG32(0x80005200u);
    dummy += REG32(0x80005A00u);
    (void)dummy;
    REG32(0xA0004200u) = 0x11111111u;
    REG32(0xA0004A00u) = 0x22222222u;
    REG32(0xA0005200u) = 0x33333333u;
    REG32(0xA0005A00u) = 0x44444444u;

    /* u_l2_cache (S0 128 KiB SRAM) 4-way x 32-bit all-1s/all-0s data & address sweep */
    static const uint32_t s0_ways[4] = { 0x80004000u, 0x8000C000u, 0x80014000u, 0x8001C000u };
    for (uint32_t pass = 0; pass < 2u; pass++) {
        uint32_t pat = (pass == 0u) ? 0xFFFFFFFFu : 0x00000000u;
        for (uint32_t w = 0; w < 4u; w++) {
            for (uint32_t off = 0; off < 0x800u; off += 0x40u) {
                volatile uint32_t *cl = (volatile uint32_t *)(s0_ways[w] + off);
                cl[0] = pat; cl[1] = pat; cl[2] = pat; cl[3] = pat;
                cl[4] = pat; cl[5] = pat; cl[6] = pat; cl[7] = pat;
                p2_cache_hit_wb_inv_d(s0_ways[w] + off);
            }
        }
        /* Hit-read all 4 ways in u_l2_cache to toggle rdata/mbist_rdata */
        for (uint32_t w = 0; w < 4u; w++) {
            for (uint32_t off = 0; off < 0x800u; off += 0x40u) {
                p2_cache_hit_inv_d(s0_ways[w] + off);
                (void)REG32(s0_ways[w] + off);
            }
        }
    }

    /* u_ddr_l2_cache (S3 128 MiB DDR4) 5-way x walking tag bits [26:15] 1s/0s + eviction */
    for (uint32_t b = 15u; b <= 26u; b++) {
        uint32_t base = 0x88000000u | (1u << b);
        for (uint32_t w = 0; w < 5u; w++) {
            uint32_t va = (base + (w * 0x8000u)) & 0x8FFFFFFFu;
            va = 0x88000000u | (va & 0x07FFFFE0u);
            volatile uint32_t *cl = (volatile uint32_t *)va;
            uint32_t pat = (w & 1u) ? 0x00000000u : 0xFFFFFFFFu;
            for (uint32_t k = 0; k < 8u; k++) cl[k] = pat;
            p2_cache_hit_wb_inv_d(va);
        }
    }
    for (uint32_t w = 0; w < 5u; w++) {
        uint32_t va1 = 0x8FFF8000u - (w * 0x8000u);
        uint32_t va0 = 0x88000000u + (w * 0x8000u);
        REG32(va1) = 0xFFFFFFFFu;
        p2_cache_hit_wb_inv_d(va1);
        REG32(va0) = 0x00000000u;
        p2_cache_hit_wb_inv_d(va0);
    }

    /* u_l2_cache 4-way upper physical tag bits [16, 14] (PA[31]=1, PA[29]=1 via S0 alias 0xA000_0000..0xA001_FFFF)
     * + axi2apb_bridge 8-beat cached read burst (R_RESP -> R_SETUP, lines 144 & 209, s1_arlen[2:0]): */
    {
        static const uint32_t s0_hi_pa[4] = { 0xA0006000u, 0xA000E000u, 0xA0016000u, 0xA001E000u };
        for (uint32_t w = 0; w < 4u; w++) {
            volatile uint32_t *st = (volatile uint32_t *)s0_hi_pa[w];
            st[0] = 0x03E00008u; /* jr $ra */
            st[1] = 0x00000000u; /* nop */
            p2_cache_idx_inv_i(0x80000000u | (s0_hi_pa[w] & 0x0001FFFFu));
            uint32_t kva = 0x00700000u + (w << 15);
            /* Map KUSEG kva cached (C=3 -> flags=0x1Fu) to PA = 0xA00x_x000 (PFN = 0xA0006..0xA001E)! */
            p2_tlb_write_indexed(14u + w, kva, make_lo(s0_hi_pa[w], 0x1Fu), 0u, 0u);
        }
        /* Pass 0 refills all 4 ways of u_l2_cache set with tag bits [16,14]=1; Pass 1 hit-reads them */
        for (uint32_t rep = 0; rep < 2u; rep++) {
            for (uint32_t iw = 0; iw < 4u; iw++) p2_cache_idx_inv_i(0x80000000u + (iw * 0x800u));
            for (uint32_t w = 0; w < 4u; w++) {
                uint32_t kva = 0x00700000u + (w << 15);
                ((fn_void_t)kva)();
            }
        }
        /* Replace all 4 ways of that u_l2_cache set with PA = 0x0000_6000..0x0001_E000 (tag bits [16,14]=0) & hit-read */
        for (uint32_t rep = 0; rep < 2u; rep++) {
            for (uint32_t iw = 0; iw < 4u; iw++) p2_cache_idx_inv_i(0x80000000u + (iw * 0x800u));
            for (uint32_t w = 0; w < 4u; w++) {
                uint32_t kseg0_va = 0x80006000u + (w * 0x8000u);
                ((fn_void_t)kseg0_va)();
            }
        }
        for (uint32_t w = 0; w < 4u; w++) {
            p2_tlb_write_indexed(14u + w, 0x7FD00000u + (w << 14), 0u, 0u, 0u);
        }

        /* Cached (C=3) 8-beat read burst from S1 APB read-only PERF_BASE (PA = 0x4000_C000) */
        p2_tlb_write_indexed(14u, 0x00600000u, make_lo(0x4000C000u, 0x1Fu), 0u, 0u);
        (void)REG32(0x00600000u);
        p2_cache_hit_inv_d(0x00600000u);
        p2_tlb_write_indexed(14u, 0x7FD00000u, 0u, 0u, 0u);
    }

    /* APB Perf Counters: exercise APB write condition (pwrite=1) + read all offsets */
    REG32(PERF_BASE + 0x00u) = 0u;
    uint32_t psum = 0u;
    for (uint32_t off = 0u; off <= 0x3Cu; off += 4u) {
        psum ^= REG32(PERF_BASE + off);
    }
    if (REG32(PERF_BASE + 0x18u) != 0x50430001u) {
        fail_halt("PERF_VER_MISMATCH", REG32(PERF_BASE + 0x18u), 0x50430001u);
    }
    (void)psum;

    if (REG32(P2_STATE_BASE(0u) + 0x04u) < 12u || REG32(P2_STATE_BASE(1u) + 0x04u) < 12u) {
        fail_halt("P2_EXC_CNT_LOW",
                  (REG32(P2_STATE_BASE(0u) + 0x04u) << 16) | REG32(P2_STATE_BASE(1u) + 0x04u),
                  0x000C000Cu);
    }

    uart_puts("SKU_P2_CPU_MMU_CACHE_ISA: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
