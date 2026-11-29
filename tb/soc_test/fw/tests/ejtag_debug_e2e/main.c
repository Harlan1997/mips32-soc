#include <stdint.h>
#include "print.h"

#define EJTAG_MBOX_BASE ((volatile uint32_t *)0x0000F000U)

static inline uint32_t read_config1(void) {
    uint32_t v;
    __asm__ volatile("mfc0 %0, $16, 1" : "=r"(v));
    return v;
}

int main(void) {
    uint32_t cfg1;
    uint32_t count, dbg1, depc1, dbg2, depc2, desave_echo;
    volatile uint32_t sentinel = 0x12345678U;

    /* Clear EJTAG handler mailbox */
    for (int i = 0; i < 6; i++) {
        EJTAG_MBOX_BASE[i] = 0U;
    }

    /* 1. Verify Config1.EP (bit 1) advertises EJTAG 4.10 support */
    cfg1 = read_config1();
    if ((cfg1 & (1U << 1)) == 0U) {
        print_str("ejtag_debug_e2e: FAIL Config1.EP=0\n");
        return 1;
    }

    /* 2. Seed $k0 with a recognizable pattern, execute SDBBP (.word 0x7000003F),
     *    followed by a single-stepped instruction, then resume normal execution. */
    __asm__ volatile(
        ".set push\n\t"
        ".set noreorder\n\t"
        "lui   $k0, 0xCAFE\n\t"
        "ori   $k0, $k0, 0xBEEF\n\t"
        ".word 0x7000003F\n\t"   /* SDBBP -> Entry #1 (DBp=1, enables SSt=1) */
        "nop\n\t"                /* Stepped instruction -> Entry #2 (DSS=1)  */
        "nop\n\t"                /* Normal execution resumes here            */
        ".set pop\n\t"
        :
        :
        : "$k0", "$k1", "memory"
    );

    count       = EJTAG_MBOX_BASE[0];
    dbg1        = EJTAG_MBOX_BASE[1];
    depc1       = EJTAG_MBOX_BASE[2];
    dbg2        = EJTAG_MBOX_BASE[3];
    depc2       = EJTAG_MBOX_BASE[4];
    desave_echo = EJTAG_MBOX_BASE[5];

    if (count != 2U) {
        print_str("ejtag_debug_e2e: FAIL count=");
        print_hex(count);
        print_str("\n");
        return 1;
    }
    /* Entry #1: DM (bit 30) = 1, DBp (bit 1) = 1 */
    if (((dbg1 & (1U << 30)) == 0U) || ((dbg1 & (1U << 1)) == 0U)) {
        print_str("ejtag_debug_e2e: FAIL dbg1=");
        print_hex(dbg1);
        print_str("\n");
        return 1;
    }
    /* Entry #2: DM (bit 30) = 1, DSS (bit 0) = 1, DEPC2 == DEPC1 + 4 */
    if (((dbg2 & (1U << 30)) == 0U) || ((dbg2 & (1U << 0)) == 0U) || (depc2 != (depc1 + 4U))) {
        print_str("ejtag_debug_e2e: FAIL dbg2=");
        print_hex(dbg2);
        print_str(" depc1=");
        print_hex(depc1);
        print_str(" depc2=");
        print_hex(depc2);
        print_str("\n");
        return 1;
    }
    /* DESAVE round-trip check */
    if (desave_echo != 0xCAFEBEEFU || sentinel != 0x12345678U) {
        print_str("ejtag_debug_e2e: FAIL desave=");
        print_hex(desave_echo);
        print_str("\n");
        return 1;
    }

    print_str("ejtag_debug_e2e: REGRESSION_TEST_SUCCESS (EP=1, SDBBP->DM->DESAVE->SSt->DERET->DSS->DERET)\n");
    *(volatile uint32_t *)0xA000FFFCU = 0xDEADBEEFU;
    while (1) { }
    return 0;
}
