/* =============================================================================
 * Workload 07 (Round 2):
 *   1. Both-Core L1 I-Cache 16KB (2x capacity) 4-Way PLRU + 256b Toggle +
 *      ALL CACHE I-ops (0x00, 0x04, 0x08, 0x10) across ways 0..3 & sets 0..63
 *   2. Both-Core L1 D-Cache + SCU MESI + 128KB 4-Way WB L2 6-way dirty conflict
 *      thrashing (0xAAAAAAAA <-> 0x55555555 across all 8 words of 256b lines)
 *   3. Tight Synchronized Dual-Core MESI Ping-Pong (E->S, E->I, M->S, S->M, M->I)
 *      + Contended Dual-Core LL/SC Atomic Stress
 *   4. ALL CACHE D-ops (0x01, 0x05, 0x09, 0x11, 0x15, 0x19, 0x1D) on both
 *      DIRTY (CACHE_WB_REQ->DATA->RESP) and CLEAN lines across ways 0..3
 *   5. Uncached Alias Coherency in L1D (UC_COH_RD/UC_COH_MERGE across ways 0..3)
 *      and 4-Way WB L2 (evict_hit_uc + clean uncached write invalidate)
 *   6. Subword & Unaligned Load/Store Sweep (LB/LBU/LH/LHU/SB/SH/LWL/LWR/SWL/SWR)
 *   7. Multi-Master AXI Crossbar (Core0 + Core1 + 64B multi-line DMA) +
 *      128KB Upper SRAM Banks + SPI Flash XIP + AXI DECERR / Read-Only Bus Errors
 * ============================================================================= */
#include "sku_common.h"

#define BUS_ERR_C0      REG32(0xA000DC60u)
#define BUS_ERR_C1      REG32(0xA000DC64u)
#define R2_BARRIER_C0   REG32(0xA000DC68u)
#define R2_BARRIER_C1   REG32(0xA000DC6Cu)
#define R2_C1_ABORTS    REG32(0xA000DC70u)
#define R2_C1_DONE      REG32(0xA000DC74u)

extern void r2_bus_err_skip_c0(void);
extern void r2_bus_err_skip_c1(void);
extern void cp0_write_taglo(uint32_t v);
extern uint32_t cp0_read_taglo(void);

extern void cache_idx_inv_i(uint32_t va);
extern void cache_idx_ld_tag_i(uint32_t va);
extern void cache_idx_st_tag_i(uint32_t va);
extern void cache_hit_inv_i(uint32_t va);

extern void cache_idx_wbi_d(uint32_t va);
extern void cache_idx_ld_tag_d(uint32_t va);
extern void cache_idx_st_tag_d(uint32_t va);
extern void cache_hit_inv_d(uint32_t va);
extern void cache_hit_wbi_d(uint32_t va);
extern void cache_hit_wb_d_19(uint32_t va);
extern void cache_hit_wb_d_1d(uint32_t va);

extern uint32_t atomic_llsc_stress(volatile uint32_t *addr, uint32_t iters);
extern uint32_t subword_unaligned_sweep(volatile void *buf);
extern void trigger_bad_ifetch(void);

typedef uint32_t (*tramp_fn_t)(void);

/* 1. 16KB I-Cache 4-Way PLRU + 256-bit line toggle + CACHE I-ops on upper SRAM */
static uint32_t run_icache_full_sweep(uint32_t core_id) {
    /* Core 0 uses 0x0001_0000..0x0001_3FFF (16KB), Core 1 uses 0x0001_4000..0x0001_7FFF (16KB) */
    uint32_t pa_base = (core_id == 0u) ? 0x00010000u : 0x00014000u;
    uint32_t uc_base = 0xA0000000u + pa_base;
    uint32_t ca_base = 0x80000000u + pa_base;
    uint32_t acc = 0, line;

    /* Populate 512 x 32-byte lines (2x 8KB I-Cache) with alternating 0xAAAA/0x5555 payloads */
    for (line = 0; line < 512u; line++) {
        volatile uint32_t *p = (volatile uint32_t *)(uc_base + line * 32u);
        uint32_t pat = (line & 1u) ? 0x55555555u : 0xAAAAAAAAu;
        p[0] = 0x3C020000u | (pat >> 16);     /* lui $v0, hi */
        p[1] = 0x34420000u | (pat & 0xFFFFu); /* ori $v0, $v0, lo */
        p[2] = 0x03E00008u;                   /* jr  $ra */
        p[3] = 0x00000000u;                   /* nop */
        p[4] = pat;
        p[5] = ~pat;
        p[6] = pat;
        p[7] = ~pat;
    }

    /* Pass 1: 512 lines (2x 8KB I-Cache = full 4-way fill + PLRU replacement) */
    for (line = 0; line < 512u; line++) {
        tramp_fn_t fn = (tramp_fn_t)(uintptr_t)(ca_base + line * 32u);
        acc ^= fn();
    }
    /* Pass 2: 64 resident lines (hits LOOKUP->LOOKUP streaming hits) */
    for (line = 256u; line < 320u; line++) {
        tramp_fn_t fn = (tramp_fn_t)(uintptr_t)(ca_base + line * 32u);
        acc ^= fn();
    }

    /* Exercise all 4 CACHE I-ops across ways 0..3 (VA[12:11]) and sets 0..63 (VA[10:5]) */
    for (uint32_t way = 0; way < 4u; way++) {
        for (uint32_t set = 0; set < 64u; set += 4u) {
            uint32_t va = ca_base + (way << 11) + (set << 5);
            cache_idx_ld_tag_i(va);
            acc ^= cp0_read_taglo();
            cache_hit_inv_i(va);
            cp0_write_taglo((way & 1u) ? 0x00555555u : 0x002AAAAAu);
            cache_idx_st_tag_i(va);
            cache_idx_ld_tag_i(va);
            acc ^= cp0_read_taglo();
            cp0_write_taglo(0u);
            cache_idx_inv_i(va);
        }
    }
    return acc;
}

/* 2. 6-way dirty conflict thrashing across L1D + SCU 256b + 128KB 4-Way WB L2 */
static uint32_t run_dcache_l2_dirty_thrash(uint32_t core_id) {
    /* Core 0 uses 0x8800_0000..0x8802_FFFF, Core 1 uses 0x8808_0000..0x880A_FFFF
     * Stride 0x8000 (32KB = L2 way size, multiple of 2KB L1D way size) x 6 ways! */
    uint32_t base = (core_id == 0u) ? 0x88000000u : 0x88080000u;
    uint32_t sum = 0;

    for (uint32_t phase = 0; phase < 2u; phase++) {
        uint32_t pat = (phase == 0u) ? 0xAAAAAAAAu : 0x55555555u;
        for (uint32_t w = 0; w < 6u; w++) {
            for (uint32_t s = 0; s < 16u; s++) {
                volatile uint32_t *ln = (volatile uint32_t *)(base + w * 0x8000u + s * 32u);
                /* Write all 8 words -> toggles all 256 bits in L1D, SCU, bridge, and L2 */
                ln[0] = pat;      ln[1] = ~pat;     ln[2] = pat ^ w;  ln[3] = ~pat ^ s;
                ln[4] = pat;      ln[5] = ~pat;     ln[6] = pat;      ln[7] = ~pat;
            }
        }
        /* Read back all 6 ways -> forces dirty writebacks of ways 2..5 and clean refills of 0..1 */
        for (uint32_t w = 0; w < 6u; w++) {
            for (uint32_t s = 0; s < 16u; s++) {
                volatile uint32_t *ln = (volatile uint32_t *)(base + w * 0x8000u + s * 32u);
                sum ^= ln[0] ^ ln[3] ^ ln[7];
            }
        }
    }
    return sum;
}

/* 3. All CACHE D-ops on BOTH Dirty (CACHE_WB_REQ->DATA->RESP) & Clean lines across ways 0..3 */
static uint32_t run_dcache_maint_ops(uint32_t core_id) {
    uint32_t base = (core_id == 0u) ? 0x88100000u : 0x88120000u;
    uint32_t acc = 0;

    for (uint32_t way = 0; way < 4u; way++) {
        uint32_t va0 = base + way * 0x2000u + 0x000u;
        uint32_t va1 = base + way * 0x2000u + 0x020u;
        uint32_t va2 = base + way * 0x2000u + 0x040u;
        uint32_t va3 = base + way * 0x2000u + 0x060u;
        uint32_t va4 = base + way * 0x2000u + 0x080u;

        /* Dirty line + Hit_Writeback_D (0x19) -> CACHE_WB_REQ, then Hit_Invalidate_D (0x11) on clean */
        for (uint32_t k = 0; k < 8u; k++) REG32(va0 + k * 4u) = (way & 1u) ? 0x55555555u : 0xAAAAAAAAu;
        cache_hit_wb_d_19(va0);
        cache_hit_wb_d_19(va0); /* clean hit no-op WB */
        cache_hit_inv_d(va0);

        /* Dirty line + Hit_Writeback_D R2 alias (0x1D) -> CACHE_WB_REQ */
        for (uint32_t k = 0; k < 8u; k++) REG32(va1 + k * 4u) = 0xA5A55A5Au ^ k;
        cache_hit_wb_d_1d(va1);

        /* Dirty line + Hit_Writeback_Inv_D (0x15) -> CACHE_WB_REQ + clear valid */
        for (uint32_t k = 0; k < 8u; k++) REG32(va2 + k * 4u) = 0x5A5AA5A5u ^ k;
        cache_hit_wbi_d(va2);
        cache_hit_wbi_d(va2); /* miss on already invalidated line */

        /* Dirty line + Index_Writeback_Inv_D (0x01) -> CACHE_WB_REQ via VA[12:11]=way */
        for (uint32_t k = 0; k < 8u; k++) REG32(va3 + k * 4u) = 0x33CC33CCu ^ k;
        cache_idx_ld_tag_d(va3);
        acc ^= cp0_read_taglo();
        cache_idx_wbi_d(va3);
        cache_idx_wbi_d(va3); /* clean/invalid index WBI */

        /* Index_Store_Tag_D (0x09) + Index_Load_Tag_D (0x05) + clean invalidation */
        cp0_write_taglo((way & 1u) ? 0x00155555u : 0x002AAAAAu);
        cache_idx_st_tag_d(va4);
        cache_idx_ld_tag_d(va4);
        acc ^= cp0_read_taglo();
        cp0_write_taglo(0u);
        cache_idx_st_tag_d(va4);
    }
    return acc;
}

/* 4. Uncached Alias Coherency (L1D UC_COH_MERGE across ways 0..3 & L2 evict_hit_uc) */
static uint32_t run_uncached_alias_coherency(uint32_t core_id) {
    uint32_t ca_base = (core_id == 0u) ? 0x88040000u : 0x88048000u;
    uint32_t uc_base = ca_base + 0x20000000u; /* 0xA804_xxxx kseg1 alias */
    uint32_t acc = 0;

    /* Load 4 congruent lines into ways 0..3 of L1D, then write uncached alias -> UC_COH_MERGE! */
    for (uint32_t w = 0; w < 4u; w++) {
        REG32(ca_base + w * 0x2000u) = 0x11110000u + w;
    }
    for (uint32_t w = 0; w < 4u; w++) {
        REG32(uc_base + w * 0x2000u) = 0x22220000u + w;
        acc ^= REG32(ca_base + w * 0x2000u);
    }

    /* Evict dirty lines from L1D into 4-Way WB L2 (making L2 dirty!), then read/write via
     * uncached 0xA804_xxxx alias -> forces L2 evict_hit_uc dirty flush before ST_UC_RD/WR! */
    for (uint32_t w = 0; w < 4u; w++) {
        REG32(ca_base + 0x0100u + w * 0x2000u) = 0x77770000u + w;
        cache_hit_wbi_d(ca_base + 0x0100u + w * 0x2000u); /* pushes dirty line to L2, invalidates L1D */
    }
    acc ^= REG32(uc_base + 0x0100u);                 /* L2 dirty + uncached read -> evict_hit_uc -> ST_UC_RD */
    REG32(uc_base + 0x0100u + 0x2000u) = 0x88880001u;/* L2 dirty + uncached write -> evict_hit_uc -> ST_UC_WR */
    acc ^= REG32(ca_base + 0x0100u + 0x4000u);       /* Make L2 line clean in L2 */
    cache_hit_inv_d(ca_base + 0x0100u + 0x4000u);
    REG32(uc_base + 0x0100u + 0x4000u) = 0x99990002u;/* L2 clean hit + uncached write -> valid_arr <= 0 */
    return acc;
}

/* 5. Dual-Core Synchronized SCU MESI Ping-Pong + Contended LL/SC */
static void run_scu_mesi_ping_pong_c1(void) {
    volatile uint32_t *sh = (volatile uint32_t *)0x88050000u;
    volatile uint32_t *atomic_word = (volatile uint32_t *)0x88050200u;
    uint32_t t;

    /* Ready for ping-pong */
    R2_BARRIER_C1 = 1u;
    t = 0; while (R2_BARRIER_C0 < 1u) { if (++t > 400000u) break; }

    /* Step A: C0 holds clean E at sh[0..7], C1 reads -> clean E->S intervention! */
    (void)sh[0];
    /* C0 holds clean E at sh[8..15], C1 writes -> clean E->I RFO intervention! */
    sh[8] = 0x55555555u;

    R2_BARRIER_C1 = 2u;
    t = 0; while (R2_BARRIER_C0 < 2u) { if (++t > 400000u) break; }

    /* Step B: C0 holds dirty M (0xAAAAAAAA x 8) at sh[16..23] & sh[24..31]:
     *   - C1 reads sh[16..23] -> dirty M->S intervention + L2 writeback!
     *   - C1 then writes sh[16..23] -> S->M upgrade (CMD_CLEAN_UNIQUE)!
     *   - C1 writes sh[24..31] -> dirty M->I cache-to-cache RFO! */
    (void)sh[16];
    for (uint32_t k = 0; k < 8u; k++) sh[16u + k] = 0x55555555u;
    for (uint32_t k = 0; k < 8u; k++) sh[24u + k] = 0x55555555u;

    /* Uncached store snoop from C1 to line cached cleanly in C0 */
    REG32(0xA8050100u) = 0xCAFE1111u;

    R2_BARRIER_C1 = 3u;
    t = 0; while (R2_BARRIER_C0 < 3u) { if (++t > 400000u) break; }

    /* Step C: Tight simultaneous contended LL/SC + rapid shared-line write ping-pong */
    R2_C1_ABORTS = atomic_llsc_stress(atomic_word, 96u);
    for (uint32_t r = 0; r < 64u; r++) {
        sh[(r & 7u) * 8u] = 0x55550000u ^ r;
    }
}

static uint32_t run_scu_mesi_ping_pong_c0(void) {
    volatile uint32_t *sh = (volatile uint32_t *)0x88050000u;
    volatile uint32_t *atomic_word = (volatile uint32_t *)0x88050200u;
    uint32_t t, acc = 0;

    /* Pre-populate clean lines in DDR4/L2 via uncached writes, then load into C0 as Exclusive (E) */
    for (uint32_t i = 0; i < 64u; i++) REG32(0xA8050000u + i * 4u) = (i & 1u) ? 0x55555555u : 0xAAAAAAAAu;
    REG32(0xA8050200u) = 0u;
    acc ^= sh[0];  /* C0 acquires E on line 0 */
    acc ^= sh[8];  /* C0 acquires E on line 1 */

    t = 0; while (R2_BARRIER_C1 < 1u) { if (++t > 400000u) fail_halt("R2_BAR1_TO", R2_BARRIER_C1, 1u); }
    R2_BARRIER_C0 = 1u;
    t = 0; while (R2_BARRIER_C1 < 2u) { if (++t > 400000u) fail_halt("R2_BAR2_TO", R2_BARRIER_C1, 2u); }

    /* Install dirty M (0xAAAAAAAA x 8) on lines 2 & 3 + clean E on 0x8805_0100 */
    for (uint32_t k = 0; k < 8u; k++) sh[16u + k] = 0xAAAAAAAAu;
    for (uint32_t k = 0; k < 8u; k++) sh[24u + k] = 0xAAAAAAAAu;
    acc ^= REG32(0x88050100u);

    R2_BARRIER_C0 = 2u;
    t = 0; while (R2_BARRIER_C1 < 3u) { if (++t > 400000u) fail_halt("R2_BAR3_TO", R2_BARRIER_C1, 3u); }

    /* Now C1 holds dirty M (0x55555555 x 8) on lines 2 & 3:
     *   - C0 reads line 2 -> dirty M->S intervention from C1!
     *   - C0 writes line 2 -> S->M upgrade on C0!
     *   - C0 writes line 3 -> dirty M->I RFO from C1! */
    acc ^= sh[16];
    for (uint32_t k = 0; k < 8u; k++) sh[16u + k] = 0xAAAAAAAAu;
    for (uint32_t k = 0; k < 8u; k++) sh[24u + k] = 0xAAAAAAAAu;

    /* Launch simultaneous contended LL/SC + multi-master DMA + rapid shared-line ping-pong! */
    DMA_GLOBAL_CTRL = 1u;
    DMA_CH_REG(0, 0x04u) = 0x08040000u; /* 64B multi-line uncached burst across L2! */
    DMA_CH_REG(0, 0x08u) = 0x00018000u; /* Upper 128KB SRAM bank! */
    DMA_CH_REG(0, 0x0Cu) = 64u;
    DMA_CH_REG(0, 0x00u) = 0x05u;

    DMA_CH_REG(1, 0x04u) = 0x00018000u;
    DMA_CH_REG(1, 0x08u) = 0x08040100u;
    DMA_CH_REG(1, 0x0Cu) = 64u;
    DMA_CH_REG(1, 0x00u) = 0x05u;

    R2_BARRIER_C0 = 3u;
    uint32_t c0_aborts = atomic_llsc_stress(atomic_word, 96u);
    for (uint32_t r = 0; r < 64u; r++) {
        sh[(r & 7u) * 8u] = 0xAAAA0000u ^ r;
    }

    t = 0; while (!(DMA_CH_REG(0, 0x14u) & 0x02u)) { if (++t > 40000u) break; }
    t = 0; while (!(DMA_CH_REG(1, 0x14u) & 0x02u)) { if (++t > 40000u) break; }
    DMA_CH_REG(0, 0x00u) = 0x08u;
    DMA_CH_REG(1, 0x00u) = 0x08u;
    return acc ^ c0_aborts;
}

static uint32_t run_fabric_flash_buserr_sweep(uint32_t core_id) {
    uint32_t acc = 0;
    /* Subword + unaligned sweep on cached SRAM, uncached SRAM, cached DDR4, uncached DDR4 */
    uint32_t off = core_id * 0x100u;
    acc ^= subword_unaligned_sweep((volatile void *)(0x8001A000u + off));
    acc ^= subword_unaligned_sweep((volatile void *)(0xA001A200u + off));
    acc ^= subword_unaligned_sweep((volatile void *)(0x88060000u + off));
    acc ^= subword_unaligned_sweep((volatile void *)(0xA8060200u + off));

    /* SPI Flash XIP uncached walking-1 reads + cached refill + read-only write SLVERR */
    for (uint32_t k = 2; k < 20u; k++) {
        acc ^= REG32(0xBE000000u + (1u << k));
    }
    acc ^= REG32(0x9E000000u + core_id * 32u);

    /* Intentional AXI DECERR (unmapped PA 0x3000_0000 via kseg1 0xB000_0000) &
     * read-only SLVERR writes to BootROM & SPI Flash -> DBE/IBE skipped by handler! */
    (void)REG32(0xB0000000u + core_id * 4u);
    __asm__ __volatile__("nop" ::: "memory");
    REG32(0xB0000000u + core_id * 4u) = 0xDEAD0001u;
    __asm__ __volatile__("nop" ::: "memory");
    REG32(0xBE000000u + core_id * 4u) = 0xDEAD0002u;
    __asm__ __volatile__("nop" ::: "memory");
    REG32(0xBFC00000u + core_id * 4u) = 0xDEAD0003u;
    __asm__ __volatile__("nop; nop" ::: "memory");
    trigger_bad_ifetch();
    __asm__ __volatile__("nop" ::: "memory");
    return acc;
}

void core1_main(uint32_t arg) {
    uint32_t acc = arg;
    EXC_HOOK_C1_GEN = (uint32_t)(uintptr_t)&r2_bus_err_skip_c1;
    acc ^= run_icache_full_sweep(1u);
    acc ^= run_dcache_l2_dirty_thrash(1u);
    acc ^= run_dcache_maint_ops(1u);
    acc ^= run_uncached_alias_coherency(1u);
    run_scu_mesi_ping_pong_c1();
    acc ^= run_fabric_flash_buserr_sweep(1u);
    SMP_MBOX_10 = acc;
    R2_C1_DONE  = 0xC1600D02u;
    for (;;) {
        __asm__ __volatile__("wait\n\tnop\n\t");
    }
}

void core0_main(void) {
    uint32_t acc = 0, t = 0;
    uart_init();
    uart_puts("[CPU] Workload 07 (Round 2): L1I/L1D/SCU-MESI/4W-WB-L2/Fabric start\n");

    ddr4_wait_ready_and_train();

    BUS_ERR_C0 = 0; BUS_ERR_C1 = 0;
    R2_BARRIER_C0 = 0; R2_BARRIER_C1 = 0;
    R2_C1_ABORTS = 0; R2_C1_DONE = 0;
    EXC_HOOK_C0_GEN = (uint32_t)(uintptr_t)&r2_bus_err_skip_c0;

    SMP_C1_ADDR = (uint32_t)(uintptr_t)&core1_main;
    SMP_C1_ARG  = 0x22220002u;
    SMP_C1_CTRL = 1u;

    acc ^= run_icache_full_sweep(0u);
    acc ^= run_dcache_l2_dirty_thrash(0u);
    acc ^= run_dcache_maint_ops(0u);
    acc ^= run_uncached_alias_coherency(0u);
    acc ^= run_scu_mesi_ping_pong_c0();
    acc ^= run_fabric_flash_buserr_sweep(0u);

    while (R2_C1_DONE != 0xC1600D02u) {
        if (++t > 400000u) fail_halt("R2_C1_TIMEOUT", R2_C1_DONE, 0xC1600D02u);
    }

    uint32_t atomic_final = REG32(0x88050200u);
    uart_puts("[CPU] LLSC="); uart_puthex(atomic_final);
    uart_puts(" BERR C0="); uart_puthex(BUS_ERR_C0);
    uart_puts(" C1="); uart_puthex(BUS_ERR_C1);
    uart_puts(" ACC="); uart_puthex(acc ^ SMP_MBOX_10);
    uart_putc('\n');

    if (atomic_final != 192u) {
        fail_halt("LLSC_SUM_MISMATCH", atomic_final, 192u);
    }
    if (BUS_ERR_C0 < 4u || BUS_ERR_C1 < 4u) {
        fail_halt("BUS_ERR_CNT", BUS_ERR_C0, 4u);
    }

    uart_puts("SKU_R2_CACHE_SCU_L2_FABRIC: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
