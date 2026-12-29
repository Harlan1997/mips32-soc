/* =============================================================================
 * Workload 06 (Round 1):
 *   1. Full 64-entry TLB + Micro-TLB + PageMask/ASID toggle & lookup sweep (C0 & C1)
 *   2. Full GPR Regfile bit-toggle sweep + EJTAG Debug Mode (SDBBP, delay-slot DBD,
 *      Single-Step DSS, DERET, illegal DERET -> RI) on BOTH Core 0 & Core 1
 *   3. QSPI Command Controller (`0x4000_5020+`) all 6 FSM states, 1/2/4-lane LUTs,
 *      TX/RX FIFOs, busy/disabled/abort/disable_abort/timeout/soft_reset
 *   4. MMU Context/ASID/PT/PF Allocators + Shootdown Mailbox (`0x4000_9000`) &
 *      Dual-Core MMU IPI Shootdown (`0x4000_A020..3C` & `0x4000_B020..3C`)
 *   5. PMU UPF Power Sequencer (`pmu_domain_seq`) all 11 FSM states on C0 & C1
 *   6. Crypto 16-block AES-128 S-Box & Inv-S-Box full 0x00..0xFF byte sweep
 * ============================================================================= */
#include "sku_common.h"

#define EXC_HOOK_C0_EJTAG   REG32(0xA000DD10u)
#define EXC_HOOK_C1_EJTAG   REG32(0xA000DD14u)
#define GEN_CNT_C0          REG32(0xA000DC30u)
#define GEN_CNT_C1          REG32(0xA000DC34u)
#define EJTAG_CNT_C0        REG32(0xA000DC38u)
#define EJTAG_CNT_C1        REG32(0xA000DC3Cu)
#define C1_R1_DONE          REG32(0xA000DC40u)

extern void r1_gen_skip_c0(void);
extern void r1_gen_skip_c1(void);
extern void r1_ejtag_handler_c0(void);
extern void r1_ejtag_handler_c1(void);
extern uint32_t run_ejtag_self_test(void);
extern void run_gpr_toggle_sweep(void);
extern void restore_wired_apb_tlb(void);

typedef uint32_t (*fn_u32_t)(void);

extern void apb_shootdown_tlb_recover(void);

static void tlb_write_entry(uint32_t idx, uint32_t hi, uint32_t lo0, uint32_t lo1, uint32_t pmask) {
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "mtc0 %0, $0\n\tnop\n\tnop\n\t"
        "mtc0 %1, $10\n\tnop\n\tnop\n\t"
        "mtc0 %2, $2\n\tnop\n\tnop\n\t"
        "mtc0 %3, $3\n\tnop\n\tnop\n\t"
        "mtc0 %4, $5\n\tnop\n\tnop\n\t"
        "tlbwi\n\tnop\n\tnop\n\t"
        "tlbr\n\tnop\n\t"
        "tlbp\n\tnop\n\t"
        ".set reorder\n\t"
        : : "r"(idx), "r"(hi), "r"(lo0), "r"(lo1), "r"(pmask)
    );
}

static void run_full_64_tlb_sweep(uint32_t core_id) {
    static const uint32_t pmasks[9] = {
        0x00000000u, 0x00006000u, 0x0001E000u, 0x0007E000u, 0x001FE000u,
        0x007FE000u, 0x01FFE000u, 0x07FFE000u, 0x1FFFE000u
    };
    uint32_t i;
    /* Disjoint 8KB backing SRAM pair per core: C0=0x9000..0xAFFF, C1=0xB000..0xCFFF */
    uint32_t code_pa = (core_id == 0u) ? 0x00009000u : 0x0000B000u;
    volatile uint32_t *stub = (volatile uint32_t *)(0xA0000000u + code_pa);

    /* Install tiny return-constant function in backing SRAM page for I-TLB hits! */
    stub[0] = 0x24025A5Au; /* li $v0, 0x5A5A */
    stub[1] = 0x03E00008u; /* jr $ra */
    stub[2] = 0x00000000u; /* nop */
    stub[3] = 0x12345678u;

    /* 1. Toggle ALL 64 TLB entries (0..63) with complementary bit patterns!
     * Note: avoid APB access until restore_wired_apb_tlb() finishes! */
    for (i = 0; i < 64u; i++) {
        uint32_t hi_a = (0x55554000u ^ (i << 13)) | (0xAAu ^ i);
        uint32_t lo_a = 0x2AAAAA80u | 0x3Fu;
        tlb_write_entry(i, hi_a, lo_a, ~lo_a & 0x3FFFFFFFu, pmasks[i % 9u]);
    }
    for (i = 0; i < 64u; i++) {
        uint32_t hi_b = (0x2AAA8000u ^ (i << 13)) | (0x55u ^ i);
        uint32_t lo_b = 0x15555540u;
        tlb_write_entry(i, hi_b, lo_b, ~lo_b & 0x3FFFFFFFu, pmasks[(i + 4u) % 9u]);
    }
    /* Restore 8 wired APB entries 0..7 immediately */
    restore_wired_apb_tlb();

    /* 2. Map entries 8..63 to 56 distinct 8KB useg pairs (0x1000_0000 + (i-8)*0x2000)
     * with ASID = 0x10 + core_id, G=0, V=1, D=1, C=2, and perform BOTH D-side load/store
     * AND I-side jalr on EVERY entry 8..63 (hitting all lookup0/lookup1 comparators + uTLB)! */
    uint32_t asid = 0x10u + core_id;
    uint32_t pfn_lo0 = ((code_pa >> 12) << 6) | 0x16u; /* C=2, D=1, V=1, G=0 */
    uint32_t pfn_lo1 = (((code_pa + 0x1000u) >> 12) << 6) | 0x16u;
    for (i = 8u; i < 64u; i++) {
        uint32_t va = 0x10000000u + ((i - 8u) << 13);
        tlb_write_entry(i, va | asid, pfn_lo0, pfn_lo1, 0u);
    }
    /* Set active EntryHi ASID = asid */
    __asm__ __volatile__("mtc0 %0, $10\n\tnop\n\tnop\n\t" : : "r"(asid));

    for (i = 8u; i < 64u; i++) {
        uint32_t va_even = 0x10000000u + ((i - 8u) << 13);
        uint32_t va_odd  = va_even + 0x1000u;
        /* D-side load on even page + store/load on odd page */
        uint32_t w = REG32(va_even + 12u);
        REG32(va_odd) = w ^ i;
        (void)REG32(va_odd);
        /* I-side jalr on even page */
        fn_u32_t fn = (fn_u32_t)(uintptr_t)va_even;
        (void)fn();
    }
    /* Exercise TLBWR & TLBP miss */
    __asm__ __volatile__(
        ".set noreorder\n\t"
        "lui  $t0, 0x3FFF\n\t"
        "mtc0 $t0, $10\n\tnop\n\tnop\n\t"
        "tlbp\n\tnop\n\t"
        "mtc0 $zero, $2\n\tmtc0 $zero, $3\n\t"
        "tlbwr\n\tnop\n\tnop\n\t"
        "mtc0 $zero, $10\n\tnop\n\tnop\n\t"
        ".set reorder\n\t"
        : : : "t0"
    );
}

static void run_qspi_cmd_full_suite(void) {
    const uint32_t QCMD = QSPI_BASE + 0x020u;
    uint32_t i, t;

    /* 1. Trigger while disabled -> trigger_disabled error -> status block */
    REG32(QCMD + 0x000u) = 0u;
    REG32(QCMD + 0x100u) = 0u;
    (void)REG32(QSPI_BASE + 0x00u);
    (void)REG32(QSPI_BASE + 0x04u);
    (void)REG32(QSPI_BASE + 0x08u);
    (void)REG32(QSPI_BASE + 0x0Cu);

    /* 2. Program 8 LUTs covering 1/2/4 lanes, 24b/32b addr, mode, dummy, R/W, cmd-only */
    REG32(QCMD + 0x008u) = 0u;      /* CLK_DIV = 0 (fastest) */
    REG32(QCMD + 0x010u) = 1u;      /* IRQ_EN = 1 */
    REG32(QCMD + 0x018u) = 4096u;   /* TIMEOUT */
    /* LUT layout: [7:0]=cmd, [9:8]=addr_type(0,1=24b,2=32b), [11:10]=mode_type,
     * [16:12]=dummy, [17]=data_write, [19:18]=cmd_lane, [21:20]=addr_lane, [23:22]=data_lane */
    REG32(QCMD + 0x020u) = 0xEB | (1u<<8) | (1u<<10) | (4u<<12) | (0u<<17) | (0u<<18) | (1u<<20) | (2u<<22); /* ALL 6 STATES, 1-2-4 lane RD */
    REG32(QCMD + 0x024u) = 0x12 | (2u<<8) | (0u<<10) | (0u<<12) | (1u<<17) | (1u<<18) | (2u<<20) | (1u<<22); /* 32b ADDR + 2-lane WR */
    REG32(QCMD + 0x028u) = 0x06; /* CMD only -> ST_CMD -> ST_IDLE */
    REG32(QCMD + 0x02Cu) = 0x0B | (0u<<8) | (1u<<10) | (2u<<12); /* CMD -> MODE -> DUMMY -> IDLE/DATA */
    REG32(QCMD + 0x030u) = 0x9F | (0u<<8) | (0u<<10) | (0u<<12) | (0u<<17) | (0u<<22); /* CMD -> 1-lane RD */
    REG32(QCMD + 0x034u) = 0x3B | (0u<<8) | (0u<<10) | (4u<<12) | (0u<<17) | (1u<<22); /* CMD -> DUMMY -> 2-lane RD */
    REG32(QCMD + 0x038u) = 0x02 | (1u<<8) | (0u<<10) | (0u<<12) | (1u<<17); /* 24b ADDR + empty TX FIFO error! */
    REG32(QCMD + 0x03Cu) = 0xFF | (0u<<8) | (1u<<10) | (0u<<12); /* CMD -> MODE -> IDLE */

    for (i = 0; i < 8u; i++) {
        REG32(QCMD + 0x044u) = i;
        (void)REG32(QCMD + 0x044u);
        (void)REG32(QCMD + 0x020u + i * 4u);
    }
    REG32(QCMD + 0x000u) = 1u; /* enable */

    /* Run LUT0 (6-state quad read, 3 bytes) on CS 0 */
    REG32(QCMD + 0x00Cu) = 0u;
    REG32(QCMD + 0x104u) = 0x00A55A12u;
    REG32(QCMD + 0x108u) = 3u;
    REG32(QCMD + 0x100u) = 0u;
    t = 0; while (REG32(QCMD + 0x004u) & 1u) { if (++t > 5000u) break; }
    (void)REG32(QCMD + 0x118u);
    for (i = 0; i < 4u; i++) (void)REG32(QCMD + 0x114u);
    REG32(QCMD + 0x014u) = 0x7u;

    /* Run LUT1 (32b addr + 6-byte write from 2 TX FIFO words) on CS 1 */
    REG32(QCMD + 0x00Cu) = 1u;
    REG32(QCMD + 0x110u) = 0x11223344u;
    REG32(QCMD + 0x110u) = 0x55667788u;
    REG32(QCMD + 0x104u) = 0x89ABCDEFu;
    REG32(QCMD + 0x108u) = 6u;
    REG32(QCMD + 0x100u) = 1u;
    t = 0; while (REG32(QCMD + 0x004u) & 1u) { if (++t > 5000u) break; }
    REG32(QCMD + 0x014u) = 0x7u;

    /* Run LUT2 (CMD only, len=0) on CS 2, LUT3 (len=0), LUT4 (len=2) on CS 3, LUT5 (len=2), LUT6 (TX underflow), LUT7 (len=0) */
    uint32_t lens[6] = {0u, 0u, 2u, 2u, 2u, 0u};
    for (i = 0; i < 6u; i++) {
        REG32(QCMD + 0x00Cu) = (i + 2u) & 3u;
        REG32(QCMD + 0x108u) = lens[i];
        REG32(QCMD + 0x100u) = i + 2u;
        t = 0; while (REG32(QCMD + 0x004u) & 1u) { if (++t > 5000u) break; }
        (void)REG32(QCMD + 0x114u);
        (void)REG32(QCMD + 0x114u);
        REG32(QCMD + 0x014u) = 0x7u;
    }

    /* Slow transfer -> trigger_busy + explicit abort_cmd (CTRL[2]=1) */
    REG32(QCMD + 0x008u) = 32u;
    REG32(QCMD + 0x108u) = 4u;
    REG32(QCMD + 0x100u) = 0u;
    REG32(QCMD + 0x100u) = 0u; /* trigger_busy */
    REG32(QCMD + 0x000u) = 0x5u; /* abort_cmd */
    (void)REG32(QCMD + 0x004u); (void)REG32(QCMD + 0x014u);
    REG32(QCMD + 0x014u) = 0x7u;

    /* Slow transfer -> disable_abort (CTRL[0]=0) */
    REG32(QCMD + 0x000u) = 1u;
    REG32(QCMD + 0x100u) = 0u;
    REG32(QCMD + 0x000u) = 0u; /* disable_abort */
    REG32(QCMD + 0x014u) = 0x7u;

    /* Timeout expiry (A_TIMEOUT = 3) */
    REG32(QCMD + 0x000u) = 1u;
    REG32(QCMD + 0x018u) = 3u;
    REG32(QCMD + 0x100u) = 0u;
    for (t = 0; t < 64u; t++) __asm__ __volatile__("nop");
    (void)REG32(QCMD + 0x004u);
    REG32(QCMD + 0x014u) = 0x7u;

    /* Read all CSRs + soft_reset */
    (void)REG32(QCMD + 0x000u); (void)REG32(QCMD + 0x008u); (void)REG32(QCMD + 0x00Cu);
    (void)REG32(QCMD + 0x010u); (void)REG32(QCMD + 0x018u); (void)REG32(QCMD + 0x104u); (void)REG32(QCMD + 0x108u);
    REG32(QCMD + 0x000u) = 0x2u; /* soft_reset */
    REG32(QSPI_BASE + 0x04u) = 0xFFu;
}

static void run_mmu_allocators_and_shootdown(void) {
    uint32_t i, t, v, gen;

    /* 1. ASID allocator (4 slots + 5th fail + bad-gen reject + valid release) */
    for (i = 0; i < 5u; i++) REG32(MMU_CTX_BASE + 0x14u) = 1u;
    v = REG32(MMU_CTX_BASE + 0x00u); /* {gen, asid} */
    REG32(MMU_CTX_BASE + 0x18u) = (1u << 31) | (v ^ 0xFF00u); /* bad gen -> reject */
    REG32(MMU_CTX_BASE + 0x18u) = (1u << 31) | v;             /* valid release */
    REG32(MMU_CTX_BASE + 0x0Cu) = 0xFu;
    (void)REG32(MMU_CTX_BASE + 0x0Cu);
    REG32(MMU_CTX_BASE + 0x10u) = 0xFu;

    /* 2. Page-table root allocator (4 slots + 5th fail + reject + valid release) */
    for (i = 0; i < 5u; i++) REG32(MMU_CTX_BASE + 0x28u) = 1u;
    uint32_t root = REG32(MMU_CTX_BASE + 0x28u);
    uint32_t rgen = REG32(MMU_CTX_BASE + 0x2Cu);
    REG32(MMU_CTX_BASE + 0x2Cu) = root;
    REG32(MMU_CTX_BASE + 0x30u) = (1u << 31) | ((rgen ^ 0xFFu) & 0xFFu); /* reject */
    REG32(MMU_CTX_BASE + 0x30u) = (1u << 31) | (rgen & 0xFFu);           /* valid */
    REG32(MMU_CTX_BASE + 0x34u) = 0xFu;
    (void)REG32(MMU_CTX_BASE + 0x34u);
    REG32(MMU_CTX_BASE + 0x38u) = 0xFu;

    /* 3. Page-frame allocator (16 slots + 17th fail + reject + valid release) */
    for (i = 0; i < 17u; i++) REG32(MMU_CTX_BASE + 0x40u) = 1u;
    uint32_t page = REG32(MMU_CTX_BASE + 0x40u);
    uint32_t pgen = REG32(MMU_CTX_BASE + 0x44u);
    REG32(MMU_CTX_BASE + 0x44u) = page;
    REG32(MMU_CTX_BASE + 0x48u) = (1u << 31) | ((pgen ^ 0xFFu) & 0xFFu); /* reject */
    REG32(MMU_CTX_BASE + 0x48u) = (1u << 31) | (pgen & 0xFFu);           /* valid */
    (void)REG32(MMU_CTX_BASE + 0x4Cu);
    REG32(MMU_CTX_BASE + 0x50u) = 0xFu;

    /* 4. Context allocator (4 slots + 5th fail + reject + valid release) */
    for (i = 0; i < 5u; i++) REG32(MMU_CTX_BASE + 0x3Cu) = 1u;
    v    = REG32(MMU_CTX_BASE + 0x00u);
    root = REG32(MMU_CTX_BASE + 0x28u);
    REG32(MMU_CTX_BASE + 0x2Cu) = root;
    REG32(MMU_CTX_BASE + 0x3Cu) = (1u << 31) | (v ^ 0xFF00u); /* reject */
    REG32(MMU_CTX_BASE + 0x3Cu) = (1u << 31) | v;             /* valid */

    /* 5. Shootdown mailbox: stale ACK + busy reject + valid ACK, then timeout */
    for (uint32_t sc = 0; sc < 4u; sc++) {
        gen = 0x20u + sc;
        REG32(MMU_CTX_BASE + 0x00u) = (gen << 8) | (0x10u + sc);
        REG32(MMU_CTX_BASE + 0x04u) = 0xABCDEu ^ sc;
        REG32(MMU_CTX_BASE + 0x08u) = sc;
        (void)REG32(MMU_CTX_BASE + 0x04u); (void)REG32(MMU_CTX_BASE + 0x08u);
        REG32(MMU_CTX_BASE + 0x1Cu) = 1u; /* shootdown_req */
        if (sc == 0u) {
            REG32(MMU_CTX_BASE + 0x1Cu) = 1u; /* busy -> sd_rejected */
            REG32(MMU_CTX_BASE + 0x20u) = ((gen ^ 0xFFu) << 8) | 1u; /* stale ack */
        }
        if (sc < 3u) {
            REG32(MMU_CTX_BASE + 0x20u) = (gen << 8) | 1u; /* valid ack */
        } else {
            for (t = 0; t < 120u; t++) __asm__ __volatile__("nop"); /* timeout */
        }
        (void)REG32(MMU_CTX_BASE + 0x24u);
    }

    /* 6. Dual-Core MMU IPI Shootdown Status (0x4000_A020..3C & 0x4000_B020..3C) */
    uint32_t bases[2] = { MMU_IPI0_BASE, MMU_IPI1_BASE };
    for (uint32_t b = 0; b < 2u; b++) {
        uint32_t base = bases[b];
        for (uint32_t mode = 0; mode < 4u; mode++) {
            /* mode 0=normal done, 1=target absent(rejected), 2=block ack(timeout), 3=stale ack */
            uint32_t finj = (mode == 0u) ? 0u : (1u << (mode - 1u));
            REG32(base + 0x3Cu) = finj;
            REG32(base + 0x20u) = ((0x30u + mode) << 8) | (b ^ 1u);
            REG32(base + 0x24u) = 0x12u + mode;
            REG32(base + 0x28u) = 0x12345u ^ mode;
            REG32(base + 0x2Cu) = mode & 3u;
            (void)REG32(base + 0x20u); (void)REG32(base + 0x24u);
            (void)REG32(base + 0x28u); (void)REG32(base + 0x2Cu); (void)REG32(base + 0x3Cu);
            REG32(base + 0x30u) = 1u; /* send_valid */
            for (t = 0; t < 120u; t++) __asm__ __volatile__("nop");
            (void)REG32(base + 0x34u);
            REG32(base + 0x38u) = 0x3Fu; /* W1C */
        }
        REG32(base + 0x3Cu) = 0u;
    }
}

static void run_pmu_and_sbox_sweep(void) {
    uint32_t i, b, t;

    /* 1. PMU Domain Sequencer: full sleep -> ST_PWR_OFF -> SW wake & HW IRQ wake on C0 & C1 */
    REG32(PMU_BASE + 0x0Cu) = 0x00u; /* disable HW wake first */
    REG32(PMU_BASE + 0x00u) = 0x03u; /* request sleep on C0 & C1 */
    for (t = 0; t < 32u; t++) (void)REG32(PMU_BASE + 0x04u);
    REG32(PMU_BASE + 0x00u) = 0x00u; /* SW wake */
    for (t = 0; t < 32u; t++) (void)REG32(PMU_BASE + 0x04u);

    /* Second sleep -> wake via hardware IRQs (VIC_SOFT -> cpu_int, SMP_IPI_C1_SET -> c1 wake) */
    REG32(PMU_BASE + 0x0Cu) = 0x03u;
    REG32(PMU_BASE + 0x00u) = 0x03u;
    for (t = 0; t < 32u; t++) __asm__ __volatile__("nop");
    VIC_EN_SET     = 1u;
    VIC_SOFT       = 1u;
    SMP_IPI_C1_SET = 1u;
    for (t = 0; t < 32u; t++) (void)REG32(PMU_BASE + 0x04u);
    VIC_SOFT_CLR   = 1u;
    VIC_EN_CLR     = 1u;
    SMP_IPI_C1_CLR = 0xFFu;

    /* 2. AES-128 S-Box & Inv-S-Box exhaustive 0x00..0xFF byte sweep (16 blocks enc + 16 blocks dec) */
    for (b = 0; b < 16u; b++) {
        uint32_t base_byte = b * 16u;
        for (i = 0; i < 4u; i++) {
            uint32_t v = ((base_byte + i*4u + 0u) << 24) |
                         ((base_byte + i*4u + 1u) << 16) |
                         ((base_byte + i*4u + 2u) << 8)  |
                         ((base_byte + i*4u + 3u));
            REG32(CRYPTO_BASE + 0x10u + i * 4u) = v ^ 0xA55AA55Au;
            REG32(CRYPTO_BASE + 0x20u + i * 4u) = v;
        }
        /* Encrypt */
        REG32(CRYPTO_BASE + 0x00u) = 1u;
        t = 0; while (!(REG32(CRYPTO_BASE + 0x04u) & 2u)) { if (++t > 500u) break; }
        REG32(CRYPTO_BASE + 0x04u) = 2u;
        /* Decrypt */
        REG32(CRYPTO_BASE + 0x00u) = (1u << 6) | 1u;
        t = 0; while (!(REG32(CRYPTO_BASE + 0x04u) & 2u)) { if (++t > 500u) break; }
        REG32(CRYPTO_BASE + 0x04u) = 2u;
    }
    /* TRNG zero-seed branch coverage */
    REG32(CRYPTO_BASE + 0xA4u) = 0u;
    (void)REG32(CRYPTO_BASE + 0xA0u);
}

void core1_main(uint32_t arg) {
    (void)arg;
    EXC_HOOK_C1_TLB   = (uint32_t)(uintptr_t)&apb_shootdown_tlb_recover;
    EXC_HOOK_C1_GEN   = (uint32_t)(uintptr_t)&r1_gen_skip_c1;
    EXC_HOOK_C1_EJTAG = (uint32_t)(uintptr_t)&r1_ejtag_handler_c1;
    run_gpr_toggle_sweep();
    (void)run_ejtag_self_test();
    run_full_64_tlb_sweep(1u);
    C1_R1_DONE = 0xC1600D01u;
    for (;;) {
        __asm__ __volatile__("wait\n\tnop\n\t");
    }
}

void core0_main(void) {
    uint32_t t = 0;
    uart_init();
    uart_puts("[CPU] Workload 06 (Round 1): QSPI/MMU/64-TLB/PMU/EJTAG/SBox start\n");

    GEN_CNT_C0 = 0; GEN_CNT_C1 = 0;
    EJTAG_CNT_C0 = 0; EJTAG_CNT_C1 = 0;
    C1_R1_DONE = 0;
    EXC_HOOK_C0_TLB   = (uint32_t)(uintptr_t)&apb_shootdown_tlb_recover;
    EXC_HOOK_C0_GEN   = (uint32_t)(uintptr_t)&r1_gen_skip_c0;
    EXC_HOOK_C0_EJTAG = (uint32_t)(uintptr_t)&r1_ejtag_handler_c0;

    /* Boot Core 1 to run GPR toggle + EJTAG + 64-entry TLB sweep in parallel */
    SMP_C1_ADDR = (uint32_t)(uintptr_t)&core1_main;
    SMP_C1_ARG  = 0x600DC0DEu;
    SMP_C1_CTRL = 1u;

    run_gpr_toggle_sweep();
    (void)run_ejtag_self_test();
    run_full_64_tlb_sweep(0u);
    run_qspi_cmd_full_suite();

    /* Wait for Core 1 to finish its 64-entry useg TLB sweep BEFORE firing
     * cross-core hardware TLB shootdowns so we don't shoot down Core 1's active
     * 0x1000_xxxx code page mid-call (Core 1 stays alive in kseg1 spin loop to ACK IPIs!). */
    while (C1_R1_DONE != 0xC1600D01u) {
        if (++t > 300000u) fail_halt("C1_R1_TIMEOUT", C1_R1_DONE, 0xC1600D01u);
    }

    run_mmu_allocators_and_shootdown();
    restore_wired_apb_tlb();
    run_pmu_and_sbox_sweep();

    /* Park Core 1 cleanly in soft_reset while quiescent in WAIT (no in-flight BootROM AXI AR!) */
    for (t = 0; t < 64u; t++) __asm__ __volatile__("nop");
    SMP_C1_CTRL = 2u;
    REG32(MMU_IPI0_BASE + 0x3Cu) = 0x8u;
    REG32(MMU_IPI1_BASE + 0x3Cu) = 0x8u;
    REG32(MMU_IPI0_BASE + 0x3Cu) = 0x0u;
    REG32(MMU_IPI1_BASE + 0x3Cu) = 0x0u;

    uart_puts("[CPU] EJTAG C0="); uart_puthex(EJTAG_CNT_C0);
    uart_puts(" C1="); uart_puthex(EJTAG_CNT_C1);
    uart_puts(" RI C0="); uart_puthex(GEN_CNT_C0);
    uart_puts(" C1="); uart_puthex(GEN_CNT_C1);
    uart_putc('\n');

    if (EJTAG_CNT_C0 < 4u || EJTAG_CNT_C1 < 4u || GEN_CNT_C0 < 1u || GEN_CNT_C1 < 1u) {
        fail_halt("EJTAG_COUNTS", EJTAG_CNT_C0, 4u);
    }

    uart_puts("SKU_R1_QSPI_MMU_TLB_EJTAG: PASS\n");
    MAILBOX_EXIT = MAILBOX_PASS;
    for (;;) { }
}
