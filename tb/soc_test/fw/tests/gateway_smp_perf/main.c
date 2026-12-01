/*
 * Dual-Core SMP & Gateway ETH SG-DMA Performance Benchmark (F6)
 *
 * Runs on real P3_GATEWAY_SMP RTL (SOC_ENABLE_DUAL_CORE=1,
 * SOC_GATEWAY_PERIPHS_ENABLE=1, SOC_PERF_COUNTERS=1) and measures:
 *   1. Compute-bound integer kernel: 1-Core vs 2-Core parallel speedup
 *   2. Memory-bound STREAM Triad (a[i] = b[i] + 3*c[i]): 1-Core vs 2-Core
 *   3. Hardware MESI coherency ping-pong latency (64 round-trips = 128 M->M handoffs)
 *   4. ETH MAC AXI4 SG-DMA internal loopback burst throughput (8 x 128B frames)
 *
 * Every benchmark verifies architectural correctness (checksums / payload)
 * before reporting cycles via UART.
 */

#include <stdint.h>
#include "print.h"
#include "soc_addr.h"

#define U32(addr) (*(volatile uint32_t *)(addr))

/* Uncached rendezvous / sync region (phys 0x0000_4000 .. 0x0000_40FF) */
#define SYNC_PHASE     U32(0xA0004000u)
#define SYNC_C1_READY  U32(0xA0004004u)
#define SYNC_GO        U32(0xA0004008u)
#define SYNC_C1_DONE   U32(0xA000400Cu)
#define SYNC_C1_RES    U32(0xA0004010u)
#define SYNC_FAIL      U32(0xA0004014u)

/* Cached shared line for hardware MESI ping-pong (32B aligned) */
#define PINGPONG_LINE  ((volatile uint32_t *)0x00004100u)

/* Cached STREAM Triad arrays (1024 words = 4 KB each, staggered by 256B to
 * avoid 2-way L1D set-associativity thrashing across a[i], b[i], c[i]). */
#define STREAM_N       1024u
#define STREAM_PASSES  2u
#define STREAM_A       ((uint32_t *)0x00006000u)
#define STREAM_B       ((uint32_t *)0x00007100u)
#define STREAM_C       ((uint32_t *)0x00008200u)

/* Compute kernel size: 2048 total iterations (1024 per core in 2C mode) */
#define COMP_HALF_N    1024u
#define COMP_TOTAL_N   (2u * COMP_HALF_N)

/* MESI ping-pong: 64 round-trips = 128 directed dirty M->M handoffs */
#define PP_ROUNDS      64u

/* ETH MAC SG-DMA (0x4000_E000) + uncached Boot SRAM DMA buffers */
#define ETH_BASE       0x4000E000u
#define ETH_MODER      U32(ETH_BASE + 0x00u)
#define ETH_INT_SRC    U32(ETH_BASE + 0x04u)
#define ETH_INT_MASK   U32(ETH_BASE + 0x08u)
#define ETH_TX_BD_NUM  U32(ETH_BASE + 0x20u)
#define ETH_BD_CTRL(i) U32(ETH_BASE + 0x400u + ((i) * 8u))
#define ETH_BD_PTR(i)  U32(ETH_BASE + 0x404u + ((i) * 8u))

#define ETH_FRAMES     8u
#define ETH_FRAME_LEN  128u
#define ETH_TX_PHYS    0x0000C000u
#define ETH_RX_PHYS    0x0000C400u
#define ETH_TX_UC      0xA000C000u
#define ETH_RX_UC      0xA000C400u

/* Phase IDs */
#define PHASE_COMPUTE_2C  1u
#define PHASE_STREAM_2C   2u
#define PHASE_PINGPONG    3u
#define PHASE_EXIT        4u

static inline void sync_barrier(void)
{
    __asm__ volatile("sync" ::: "memory");
}

static inline uint32_t rd_cycles(void)
{
    return PERF_CYCLE_COUNT;
}

static inline uint32_t rd_retire(void)
{
    return PERF_RETIRE_COUNT;
}

static inline uint32_t rd_dmiss(void)
{
    return PERF_DCACHE_MISS_COUNT;
}

static void print_u32(uint32_t v)
{
    char buf[12];
    int i = 0;
    if (v == 0u) {
        print_str("0");
        return;
    }
    while (v > 0u) {
        buf[i++] = (char)('0' + (v % 10u));
        v /= 10u;
    }
    while (i > 0) {
        char ch[2];
        ch[0] = buf[--i];
        ch[1] = '\0';
        print_str(ch);
    }
}

static void fail(uint32_t code, uint32_t detail)
{
    SYNC_FAIL = code;
    print_str("GATEWAY_SMP_PERF_FAIL code=");
    print_hex(code);
    print_str(" detail=");
    print_hex(detail);
    print_str("\n");
    sync_barrier();
    *MAILBOX_EXIT = 0xDEADDEADu;
    while (1) { }
}

/* Pure compute kernel: deterministic integer mix over [start, end). */
static uint32_t __attribute__((noinline)) compute_range(uint32_t start, uint32_t end)
{
    uint32_t acc = 0u;
    uint32_t i;
    for (i = start; i < end; ++i) {
        uint32_t x = (i + 1u) * 0x9E3779B1u;
        x ^= (x >> 13);
        x *= 0x45D9F3Bu;
        x ^= (x >> 16);
        acc ^= x;
    }
    return acc;
}

/* STREAM Triad: a[i] = b[i] + 3 * c[i] over [start, end) for `passes` passes. */
static void __attribute__((noinline)) stream_triad_range(uint32_t start, uint32_t end, uint32_t passes)
{
    uint32_t p, i;
    uint32_t *a = STREAM_A;
    const uint32_t *b = STREAM_B;
    const uint32_t *c = STREAM_C;
    for (p = 0u; p < passes; ++p) {
        for (i = start; i < end; ++i) {
            a[i] = b[i] + (c[i] + (c[i] << 1));
        }
    }
}

/* ---------------- CORE 1 WORKER ---------------- */
void core1_worker(void)
{
    uint32_t r;

    /* Exercise Core 1 local IPI alias decode (0x4000_A000 -> 0x4000_B000) & non-alias (0x4000_A040) */
    (void)U32(0x4000A000u);
    (void)U32(0x4000A040u);

    /* Phase 1: 2-Core parallel compute */
    while (SYNC_PHASE != PHASE_COMPUTE_2C) { }
    SYNC_C1_READY = PHASE_COMPUTE_2C;
    sync_barrier();
    while (SYNC_GO != PHASE_COMPUTE_2C) { }

    SYNC_C1_RES = compute_range(COMP_HALF_N, COMP_TOTAL_N);
    sync_barrier();
    SYNC_C1_DONE = PHASE_COMPUTE_2C;

    /* Phase 2: 2-Core parallel STREAM Triad */
    while (SYNC_PHASE != PHASE_STREAM_2C) { }
    SYNC_C1_READY = PHASE_STREAM_2C;
    sync_barrier();
    while (SYNC_GO != PHASE_STREAM_2C) { }

    stream_triad_range(STREAM_N / 2u, STREAM_N, STREAM_PASSES);
    sync_barrier();
    SYNC_C1_DONE = PHASE_STREAM_2C;

    /* Phase 3: Hardware MESI coherency ping-pong */
    while (SYNC_PHASE != PHASE_PINGPONG) { }
    SYNC_C1_READY = PHASE_PINGPONG;
    sync_barrier();
    while (SYNC_GO != PHASE_PINGPONG) { }

    for (r = 0u; r < PP_ROUNDS; ++r) {
        uint32_t expect = (2u * r) + 1u;
        while (*PINGPONG_LINE != expect) { }
        *PINGPONG_LINE = expect + 1u;
    }
    sync_barrier();
    SYNC_C1_DONE = PHASE_PINGPONG;

    /* Wait for Core 0 to finish ETH benchmark & exit */
    while (SYNC_PHASE != PHASE_EXIT) { }
    while (1) { }
}

/* ---------------- CORE 0 BENCHMARK DRIVER ---------------- */
void core0_driver(void)
{
    uint32_t i, f, w, r;
    uint32_t t0, t1, r0, r1, dm0, dm1;
    uint32_t cyc_comp_1c, ret_comp_1c, cyc_comp_2c;
    uint32_t cyc_stream_1c, dm_stream_1c, cyc_stream_2c, dm_stream_2c;
    uint32_t cyc_pp, cyc_eth;
    uint32_t sum_1c, sum_2c_c0, sum_2c;

    SYNC_PHASE    = 0u;
    SYNC_C1_READY = 0u;
    SYNC_GO       = 0u;
    SYNC_C1_DONE  = 0u;
    SYNC_C1_RES   = 0u;
    SYNC_FAIL     = 0u;
    sync_barrier();

    print_str("=== GATEWAY_SMP_PERF_START ===\n");

    /* --------------------------------------------------------------------
     * 1. Compute-bound Integer Kernel: 1-Core vs 2-Core Parallel
     * ------------------------------------------------------------------ */
    t0 = rd_cycles();
    r0 = rd_retire();
    __asm__ volatile("" ::: "memory");
    sum_1c = compute_range(0u, COMP_TOTAL_N);
    __asm__ volatile("" ::: "memory");
    t1 = rd_cycles();
    r1 = rd_retire();
    cyc_comp_1c = t1 - t0;
    ret_comp_1c = r1 - r0;

    SYNC_PHASE = PHASE_COMPUTE_2C;
    sync_barrier();
    while (SYNC_C1_READY != PHASE_COMPUTE_2C) { }

    t0 = rd_cycles();
    SYNC_GO = PHASE_COMPUTE_2C;
    sync_barrier();
    sum_2c_c0 = compute_range(0u, COMP_HALF_N);
    while (SYNC_C1_DONE != PHASE_COMPUTE_2C) { }
    t1 = rd_cycles();
    cyc_comp_2c = t1 - t0;

    sum_2c = sum_2c_c0 ^ SYNC_C1_RES;
    if (sum_2c != sum_1c) {
        fail(0x101u, sum_2c);
    }

    print_str("BENCH_COMPUTE_1C iters=");
    print_u32(COMP_TOTAL_N);
    print_str(" cycles=");
    print_u32(cyc_comp_1c);
    print_str(" retire=");
    print_u32(ret_comp_1c);
    print_str("\n");

    print_str("BENCH_COMPUTE_2C iters=");
    print_u32(COMP_TOTAL_N);
    print_str(" cycles=");
    print_u32(cyc_comp_2c);
    print_str(" checksum_ok=1\n");

    /* --------------------------------------------------------------------
     * 2. Memory-bound STREAM Triad (a[i] = b[i] + 3*c[i]): 1-Core vs 2-Core
     * ------------------------------------------------------------------ */
    for (i = 0u; i < STREAM_N; ++i) {
        STREAM_A[i] = 0u;
        STREAM_B[i] = (i * 3u) + 7u;
        STREAM_C[i] = (i * 5u) + 11u;
    }
    sync_barrier();

    t0 = rd_cycles();
    dm0 = rd_dmiss();
    stream_triad_range(0u, STREAM_N, STREAM_PASSES);
    t1 = rd_cycles();
    dm1 = rd_dmiss();
    cyc_stream_1c = t1 - t0;
    dm_stream_1c = dm1 - dm0;

    for (i = 0u; i < STREAM_N; ++i) {
        uint32_t exp = STREAM_B[i] + 3u * STREAM_C[i];
        if (STREAM_A[i] != exp) {
            fail(0x201u, i);
        }
        STREAM_A[i] = 0u;
    }
    sync_barrier();

    SYNC_PHASE = PHASE_STREAM_2C;
    sync_barrier();
    while (SYNC_C1_READY != PHASE_STREAM_2C) { }

    t0 = rd_cycles();
    dm0 = rd_dmiss();
    SYNC_GO = PHASE_STREAM_2C;
    sync_barrier();
    stream_triad_range(0u, STREAM_N / 2u, STREAM_PASSES);
    while (SYNC_C1_DONE != PHASE_STREAM_2C) { }
    t1 = rd_cycles();
    dm1 = rd_dmiss();
    cyc_stream_2c = t1 - t0;
    dm_stream_2c = dm1 - dm0;

    for (i = 0u; i < STREAM_N; ++i) {
        uint32_t exp = STREAM_B[i] + 3u * STREAM_C[i];
        if (STREAM_A[i] != exp) {
            fail(0x202u, i);
        }
    }

    print_str("BENCH_STREAM_1C bytes=");
    print_u32(STREAM_N * 12u * STREAM_PASSES);
    print_str(" cycles=");
    print_u32(cyc_stream_1c);
    print_str(" dmiss=");
    print_u32(dm_stream_1c);
    print_str("\n");

    print_str("BENCH_STREAM_2C bytes=");
    print_u32(STREAM_N * 12u * STREAM_PASSES);
    print_str(" cycles=");
    print_u32(cyc_stream_2c);
    print_str(" dmiss=");
    print_u32(dm_stream_2c);
    print_str("\n");

    /* --------------------------------------------------------------------
     * 3. Hardware MESI Coherency Ping-Pong (64 rounds = 128 M->M handoffs)
     * ------------------------------------------------------------------ */
    *PINGPONG_LINE = 0u;
    sync_barrier();

    SYNC_PHASE = PHASE_PINGPONG;
    sync_barrier();
    while (SYNC_C1_READY != PHASE_PINGPONG) { }

    t0 = rd_cycles();
    SYNC_GO = PHASE_PINGPONG;
    sync_barrier();

    for (r = 0u; r < PP_ROUNDS; ++r) {
        uint32_t send_val = (2u * r) + 1u;
        *PINGPONG_LINE = send_val;
        while (*PINGPONG_LINE != (send_val + 1u)) { }
    }
    while (SYNC_C1_DONE != PHASE_PINGPONG) { }
    t1 = rd_cycles();
    cyc_pp = t1 - t0;

    if (*PINGPONG_LINE != (2u * PP_ROUNDS)) {
        fail(0x301u, *PINGPONG_LINE);
    }

    print_str("BENCH_MESI_PINGPONG handoffs=");
    print_u32(2u * PP_ROUNDS);
    print_str(" cycles=");
    print_u32(cyc_pp);
    print_str("\n");

    /* --------------------------------------------------------------------
     * 4. ETH MAC AXI4 SG-DMA Internal Loopback Burst (8 x 128B frames)
     * ------------------------------------------------------------------ */
    for (f = 0u; f < ETH_FRAMES; ++f) {
        volatile uint32_t *txp = (volatile uint32_t *)(ETH_TX_UC + f * ETH_FRAME_LEN);
        volatile uint32_t *rxp = (volatile uint32_t *)(ETH_RX_UC + f * 256u);
        for (w = 0u; w < (ETH_FRAME_LEN / 4u); ++w) {
            txp[w] = ((f + 1u) << 24) | (w << 8) | 0xA5u;
            rxp[w] = 0u;
        }
    }
    sync_barrier();

    ETH_MODER     = 0u;
    ETH_INT_SRC   = 0x7Fu;
    ETH_TX_BD_NUM = ETH_FRAMES;
    ETH_INT_MASK  = 0x0Fu;

    /* Program RX BDs [ETH_FRAMES .. 2*ETH_FRAMES - 1] */
    for (f = 0u; f < ETH_FRAMES; ++f) {
        uint32_t idx  = ETH_FRAMES + f;
        uint32_t ctrl = 0xC000u | ((f == (ETH_FRAMES - 1u)) ? 0x2000u : 0u);
        ETH_BD_PTR(idx)  = ETH_RX_PHYS + f * 256u;
        ETH_BD_CTRL(idx) = ctrl;
    }

    /* Program TX BDs [0 .. ETH_FRAMES - 1] */
    for (f = 0u; f < ETH_FRAMES; ++f) {
        uint32_t ctrl = (ETH_FRAME_LEN << 16) | 0xC800u |
                        ((f == (ETH_FRAMES - 1u)) ? 0x2000u : 0u);
        ETH_BD_PTR(f)  = ETH_TX_PHYS + f * ETH_FRAME_LEN;
        ETH_BD_CTRL(f) = ctrl;
    }
    sync_barrier();

    /* Start timed burst: MODER = CRCEN(13)|LOOPBCK(7)|TXEN(1)|RXEN(0) = 0x2083 */
    t0 = rd_cycles();
    ETH_MODER = 0x2083u;

    for (f = 0u; f < ETH_FRAMES; ++f) {
        while ((ETH_BD_CTRL(f) & 0x8000u) != 0u) { }
        while ((ETH_BD_CTRL(ETH_FRAMES + f) & 0x8000u) != 0u) { }
    }
    t1 = rd_cycles();
    cyc_eth = t1 - t0;

    /* Verify RX BD lengths, zero CRC errors, and byte-exact payloads */
    for (f = 0u; f < ETH_FRAMES; ++f) {
        uint32_t rx_ctrl = ETH_BD_CTRL(ETH_FRAMES + f);
        uint32_t rx_len  = rx_ctrl >> 16;
        volatile uint32_t *rxp = (volatile uint32_t *)(ETH_RX_UC + f * 256u);
        if (rx_len != (ETH_FRAME_LEN + 4u)) {
            fail(0x401u, (f << 16) | rx_len);
        }
        if ((rx_ctrl & 0x0002u) != 0u) {
            fail(0x402u, rx_ctrl);
        }
        for (w = 0u; w < (ETH_FRAME_LEN / 4u); ++w) {
            uint32_t exp = ((f + 1u) << 24) | (w << 8) | 0xA5u;
            if (rxp[w] != exp) {
                fail(0x403u, (f << 16) | w);
            }
        }
    }

    print_str("BENCH_ETH_SGDMA frames=");
    print_u32(ETH_FRAMES);
    print_str(" payload_bytes=");
    print_u32(ETH_FRAMES * ETH_FRAME_LEN);
    print_str(" wire_bytes=");
    print_u32(ETH_FRAMES * (ETH_FRAME_LEN + 4u));
    print_str(" cycles=");
    print_u32(cyc_eth);
    print_str("\n");

    SYNC_PHASE = PHASE_EXIT;
    sync_barrier();

    print_str("GATEWAY_SMP_PERF_PASS\n");
    mailbox_exit();
}

/* Race-free dual-core entry: split Core 0 and Core 1 stacks before any C frame */
__asm__(
    ".section .text\n\t"
    ".globl main\n\t"
    ".set noreorder\n\t"
    "main:\n\t"
    "mfc0  $t0, $15, 1\n\t"
    "andi  $t0, $t0, 0x03ff\n\t"
    "bnez  $t0, 1f\n\t"
    "nop\n\t"
    "lui   $sp, 0x0000\n\t"
    "ori   $sp, $sp, 0xF800\n\t"
    "j     core0_driver\n\t"
    "nop\n\t"
    "1:\n\t"
    "lui   $sp, 0x0000\n\t"
    "ori   $sp, $sp, 0xE800\n\t"
    "j     core1_worker\n\t"
    "nop\n\t"
    ".set reorder\n\t"
);
