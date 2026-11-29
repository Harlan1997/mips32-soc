#include <stdint.h>
#include "print.h"
#include "soc_addr.h"

/* Bare-metal STREAM (Copy/Scale/Add/Triad) + memcpy bandwidth & cache/BPU
 * observation benchmark for MIPS32 SoC (Gap #13).
 * Uses 3 x 512 x 4B = 6 KB arrays to stay safely inside Boot SRAM while
 * exercising L1 D-cache refill/writeback and hardware perf counters. */
#define N_ELEMS 512U
#define SCALAR  3U

static uint32_t arr_a[N_ELEMS];
static uint32_t arr_b[N_ELEMS];
static uint32_t arr_c[N_ELEMS];

static void report_kernel(const char *name, uint32_t bytes,
                          uint32_t c0, uint32_t r0, uint32_t ic0,
                          uint32_t dc0, uint32_t br0, uint32_t csum) {
    uint32_t cycles  = PERF_CYCLE_COUNT       - c0;
    uint32_t retires = PERF_RETIRE_COUNT      - r0;
    uint32_t ic_miss = PERF_ICACHE_MISS_COUNT - ic0;
    uint32_t dc_miss = PERF_DCACHE_MISS_COUNT - dc0;
    uint32_t br_miss = PERF_BRANCH_MISPREDICT - br0;

    print_str("STREAM_KERNEL name="); print_str(name);
    print_str(" bytes=");   print_hex(bytes);
    print_str(" cycles=");  print_hex(cycles);
    print_str(" retires="); print_hex(retires);
    print_str(" ic_miss="); print_hex(ic_miss);
    print_str(" dc_miss="); print_hex(dc_miss);
    print_str(" br_miss="); print_hex(br_miss);
    print_str(" csum=");    print_hex(csum);
    print_str("\n");
}

static void word_memcpy(uint32_t *dst, const uint32_t *src, uint32_t n) {
    uint32_t i;
    for (i = 0; i < n; ++i) {
        dst[i] = src[i];
    }
}

int main(void) {
    uint32_t i;
    uint32_t c0, r0, ic0, dc0, br0;
    uint32_t csum;
    uint32_t ver = PERF_VERSION;

    print_str("stream_memcpy: perf_version="); print_hex(ver); print_str("\n");

    for (i = 0; i < N_ELEMS; ++i) {
        arr_a[i] = i + 1U;
        arr_b[i] = 2U;
        arr_c[i] = 0U;
    }

    /* 1. STREAM Copy: c[i] = a[i] (2 * N * 4B) */
    c0 = PERF_CYCLE_COUNT; r0 = PERF_RETIRE_COUNT;
    ic0 = PERF_ICACHE_MISS_COUNT; dc0 = PERF_DCACHE_MISS_COUNT; br0 = PERF_BRANCH_MISPREDICT;
    for (i = 0; i < N_ELEMS; ++i) arr_c[i] = arr_a[i];
    csum = arr_c[0] ^ arr_c[N_ELEMS - 1];
    report_kernel("stream_copy", 2U * N_ELEMS * 4U, c0, r0, ic0, dc0, br0, csum);

    /* 2. STREAM Scale: b[i] = scalar * c[i] (2 * N * 4B) */
    c0 = PERF_CYCLE_COUNT; r0 = PERF_RETIRE_COUNT;
    ic0 = PERF_ICACHE_MISS_COUNT; dc0 = PERF_DCACHE_MISS_COUNT; br0 = PERF_BRANCH_MISPREDICT;
    for (i = 0; i < N_ELEMS; ++i) arr_b[i] = SCALAR * arr_c[i];
    csum = arr_b[0] ^ arr_b[N_ELEMS - 1];
    report_kernel("stream_scale", 2U * N_ELEMS * 4U, c0, r0, ic0, dc0, br0, csum);

    /* 3. STREAM Add: c[i] = a[i] + b[i] (3 * N * 4B) */
    c0 = PERF_CYCLE_COUNT; r0 = PERF_RETIRE_COUNT;
    ic0 = PERF_ICACHE_MISS_COUNT; dc0 = PERF_DCACHE_MISS_COUNT; br0 = PERF_BRANCH_MISPREDICT;
    for (i = 0; i < N_ELEMS; ++i) arr_c[i] = arr_a[i] + arr_b[i];
    csum = arr_c[0] ^ arr_c[N_ELEMS - 1];
    report_kernel("stream_add", 3U * N_ELEMS * 4U, c0, r0, ic0, dc0, br0, csum);

    /* 4. STREAM Triad: a[i] = b[i] + scalar * c[i] (3 * N * 4B) */
    c0 = PERF_CYCLE_COUNT; r0 = PERF_RETIRE_COUNT;
    ic0 = PERF_ICACHE_MISS_COUNT; dc0 = PERF_DCACHE_MISS_COUNT; br0 = PERF_BRANCH_MISPREDICT;
    for (i = 0; i < N_ELEMS; ++i) arr_a[i] = arr_b[i] + SCALAR * arr_c[i];
    csum = arr_a[0] ^ arr_a[N_ELEMS - 1];
    report_kernel("stream_triad", 3U * N_ELEMS * 4U, c0, r0, ic0, dc0, br0, csum);

    /* Expected: a_init = i+1; c = i+1; b = 3*(i+1); c = 4*(i+1); a = 3*(i+1)+12*(i+1) = 15*(i+1) */
    if (arr_a[0] != 15U || arr_a[N_ELEMS - 1] != 15U * N_ELEMS) {
        print_str("stream_memcpy: FAIL triad verification\n");
        *MAILBOX_EXIT = 0xDEADDEADU;
        while (1) { }
    }

    /* 5. memcpy benchmark (2 * N * 4B) */
    c0 = PERF_CYCLE_COUNT; r0 = PERF_RETIRE_COUNT;
    ic0 = PERF_ICACHE_MISS_COUNT; dc0 = PERF_DCACHE_MISS_COUNT; br0 = PERF_BRANCH_MISPREDICT;
    word_memcpy(arr_c, arr_a, N_ELEMS);
    csum = arr_c[0] ^ arr_c[N_ELEMS - 1];
    report_kernel("memcpy_word", 2U * N_ELEMS * 4U, c0, r0, ic0, dc0, br0, csum);

    if (arr_c[0] != arr_a[0] || arr_c[N_ELEMS - 1] != arr_a[N_ELEMS - 1]) {
        print_str("stream_memcpy: FAIL memcpy verification\n");
        *MAILBOX_EXIT = 0xDEADDEADU;
        while (1) { }
    }

    print_str("stream_memcpy: REGRESSION_TEST_SUCCESS\n");
    mailbox_exit();
    return 0;
}
