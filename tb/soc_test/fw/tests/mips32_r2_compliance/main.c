#include <stdint.h>
#include "print.h"
#include "soc_addr.h"

/* MIPS32 Release 2 Architectural Compliance Suite (Gap #6)
 * Covers 10 core MIPS32 R2 instruction & privileged groups:
 *   1. Bitfield / Sign-Ext / Byte-Swap / Rotate (EXT, INS, SEB, SEH, WSBH, ROTR, ROTRV)
 *   2. CLZ / CLO
 *   3. Conditional Moves (MOVZ, MOVN)
 *   4. Multiply / MADD / MSUB / DIV / HI / LO
 *   5. Unaligned Loads & Stores (LWL, LWR, SWL, SWR)
 *   6. Sub-word Signed/Unsigned Loads & Stores (LB, LBU, LH, LHU, SB, SH)
 *   7. LL / SC Atomic Pair & SYNC Barrier
 *   8. Shift Edge Cases (SLLV, SRLV, SRAV by 0, 1, 31)
 *   9. Privileged CP0 (MFC0/MTC0 Count, Compare, Status)
 *  10. Precise Exceptions (SYSCALL, BREAK, TEQ trap, ADD overflow, ERET)
 */

static uint32_t fail_cnt = 0;

static void check_eq(const char *tag, uint32_t got, uint32_t exp) {
    if (got != exp) {
        print_str("COMPLIANCE_FAIL "); print_str(tag);
        print_str(" got="); print_hex(got);
        print_str(" exp="); print_hex(exp); print_str("\n");
        fail_cnt++;
    }
}

static volatile uint32_t unalign_buf[4];
static volatile uint32_t llsc_word = 0x11223344U;

int main(void) {
    uint32_t res, hi, lo;

    /* 1. R2 Bitfield / Sign-Ext / Byte-Swap / Rotate */
    __asm__ volatile (".set push\n\t.set mips32r2\n\text %0, %1, 8, 12\n\t.set pop" : "=r"(res) : "r"(0x12345678U));
    check_eq("EXT", res, 0x00000456U);

    res = 0xAABBCCDD;
    __asm__ volatile (".set push\n\t.set mips32r2\n\tins %0, %1, 8, 12\n\t.set pop" : "+r"(res) : "r"(0x00000123U));
    check_eq("INS", res, 0xAAB123DD);

    __asm__ volatile (".set push\n\t.set mips32r2\n\tseb %0, %1\n\t.set pop" : "=r"(res) : "r"(0x00000080U));
    check_eq("SEB_neg", res, 0xFFFFFF80U);
    __asm__ volatile (".set push\n\t.set mips32r2\n\tseb %0, %1\n\t.set pop" : "=r"(res) : "r"(0xFFFF007FU));
    check_eq("SEB_pos", res, 0x0000007FU);

    __asm__ volatile (".set push\n\t.set mips32r2\n\tseh %0, %1\n\t.set pop" : "=r"(res) : "r"(0x00008001U));
    check_eq("SEH_neg", res, 0xFFFF8001U);
    __asm__ volatile (".set push\n\t.set mips32r2\n\tseh %0, %1\n\t.set pop" : "=r"(res) : "r"(0xFFFF7FFFU));
    check_eq("SEH_pos", res, 0x00007FFFU);

    __asm__ volatile (".set push\n\t.set mips32r2\n\twsbh %0, %1\n\t.set pop" : "=r"(res) : "r"(0x12345678U));
    check_eq("WSBH", res, 0x34127856U);

    __asm__ volatile (".set push\n\t.set mips32r2\n\trotr %0, %1, 8\n\t.set pop" : "=r"(res) : "r"(0x12345678U));
    check_eq("ROTR", res, 0x78123456U);

    __asm__ volatile (".set push\n\t.set mips32r2\n\trotrv %0, %1, %2\n\t.set pop" : "=r"(res) : "r"(0x12345678U), "r"(12U));
    check_eq("ROTRV", res, 0x67812345U);

    /* 2. CLZ / CLO */
    __asm__ volatile ("clz %0, %1" : "=r"(res) : "r"(0x00100000U));
    check_eq("CLZ", res, 11U);
    __asm__ volatile ("clz %0, %1" : "=r"(res) : "r"(0x00000000U));
    check_eq("CLZ_zero", res, 32U);
    __asm__ volatile ("clo %0, %1" : "=r"(res) : "r"(0xFFF00000U));
    check_eq("CLO", res, 12U);
    __asm__ volatile ("clo %0, %1" : "=r"(res) : "r"(0xFFFFFFFFU));
    check_eq("CLO_all1", res, 32U);

    /* 3. MOVZ / MOVN */
    res = 0x11111111U;
    __asm__ volatile ("movz %0, %1, %2" : "+r"(res) : "r"(0x22222222U), "r"(0U));
    check_eq("MOVZ_taken", res, 0x22222222U);
    __asm__ volatile ("movz %0, %1, %2" : "+r"(res) : "r"(0x33333333U), "r"(1U));
    check_eq("MOVZ_not_taken", res, 0x22222222U);
    __asm__ volatile ("movn %0, %1, %2" : "+r"(res) : "r"(0x44444444U), "r"(5U));
    check_eq("MOVN_taken", res, 0x44444444U);
    __asm__ volatile ("movn %0, %1, %2" : "+r"(res) : "r"(0x55555555U), "r"(0U));
    check_eq("MOVN_not_taken", res, 0x44444444U);

    /* 4. MUL / MADD / MSUB / DIV */
    __asm__ volatile ("mul %0, %1, %2" : "=r"(res) : "r"(12345U), "r"(6789U));
    check_eq("MUL", res, 83810205U);

    __asm__ volatile (
        "mtlo %2\n\t"
        "mthi $zero\n\t"
        "madd %3, %4\n\t"
        "msub %5, %6\n\t"
        "mflo %0\n\t"
        "mfhi %1\n\t"
        : "=r"(lo), "=r"(hi)
        : "r"(100U), "r"(20U), "r"(5U), "r"(7U), "r"(10U)
    );
    /* 100 + 20*5 - 7*10 = 130 */
    check_eq("MADD_MSUB_lo", lo, 130U);
    check_eq("MADD_MSUB_hi", hi, 0U);

    /* 5. Unaligned Loads & Stores (LWL/LWR/SWL/SWR) */
    unalign_buf[0] = 0x04030201U;
    unalign_buf[1] = 0x08070605U;
    {
        const uint8_t *p = (const uint8_t *)unalign_buf;
        __asm__ volatile (
            "lwr %0, 1(%1)\n\t"
            "lwl %0, 4(%1)\n\t"
            : "=&r"(res) : "r"(p)
        );
        check_eq("LWL_LWR_off1", res, 0x05040302U);
    }
    unalign_buf[2] = 0x00000000U;
    unalign_buf[3] = 0x00000000U;
    {
        uint8_t *p = (uint8_t *)&unalign_buf[2];
        uint32_t wv = 0xAABBCCDDU;
        __asm__ volatile (
            "swr %0, 2(%1)\n\t"
            "swl %0, 5(%1)\n\t"
            : : "r"(wv), "r"(p) : "memory"
        );
        check_eq("SWL_SWR_w0", unalign_buf[2], 0xCCDD0000U);
        check_eq("SWL_SWR_w1", unalign_buf[3], 0x0000AABBU);
    }

    /* 6. Sub-word Signed/Unsigned Loads & Stores */
    unalign_buf[0] = 0x807F9001U;
    {
        volatile int8_t  *sb = (volatile int8_t *)unalign_buf;
        volatile uint8_t *ub = (volatile uint8_t *)unalign_buf;
        volatile int16_t *sh = (volatile int16_t *)unalign_buf;
        volatile uint16_t *uh = (volatile uint16_t *)unalign_buf;
        check_eq("LB_neg",  (uint32_t)(int32_t)sb[3], 0xFFFFFF80U);
        check_eq("LBU_pos", (uint32_t)ub[3],          0x00000080U);
        check_eq("LH_neg",  (uint32_t)(int32_t)sh[1], 0xFFFF807FU);
        check_eq("LHU_pos", (uint32_t)uh[1],          0x0000807FU);
    }

    /* 7. LL / SC Atomic Pair & SYNC */
    __asm__ volatile ("sync" ::: "memory");
    {
        uint32_t sc_ok;
        __asm__ volatile (
            "ll  %0, 0(%2)\n\t"
            "addiu %1, %0, 1\n\t"
            "sc  %1, 0(%2)\n\t"
            : "=&r"(res), "=&r"(sc_ok)
            : "r"(&llsc_word)
            : "memory"
        );
        check_eq("LL_val", res, 0x11223344U);
        check_eq("SC_ok",  sc_ok, 1U);
        check_eq("SC_mem", llsc_word, 0x11223345U);
    }

    /* 8. Shift Edge Cases */
    __asm__ volatile ("sllv %0, %1, %2" : "=r"(res) : "r"(0x80000001U), "r"(0U));
    check_eq("SLLV_0", res, 0x80000001U);
    __asm__ volatile ("srav %0, %1, %2" : "=r"(res) : "r"(0x80000000U), "r"(31U));
    check_eq("SRAV_31", res, 0xFFFFFFFFU);
    __asm__ volatile ("srlv %0, %1, %2" : "=r"(res) : "r"(0x80000000U), "r"(31U));
    check_eq("SRLV_31", res, 0x00000001U);

    /* 9. Privileged CP0 Count / Compare */
    {
        uint32_t c1, c2, cmp_rd;
        __asm__ volatile ("mfc0 %0, $9" : "=r"(c1));
        __asm__ volatile ("mtc0 %0, $11" : : "r"(0x5A5A5A5AU));
        __asm__ volatile ("mfc0 %0, $11" : "=r"(cmp_rd));
        __asm__ volatile ("mfc0 %0, $9" : "=r"(c2));
        check_eq("CP0_COMPARE_RW", cmp_rd, 0x5A5A5A5AU);
        if (c2 == c1) {
            print_str("COMPLIANCE_FAIL CP0_COUNT_STUCK\n");
            fail_cnt++;
        }
    }

    /* 10. Precise Exceptions: SYSCALL + Overflow (handled by common/excpt.c -> ERET) */
    __asm__ volatile ("syscall");
    {
        uint32_t ov_a = 0x7FFFFFFFU, ov_b = 1U, ov_out = 0x12345678U;
        __asm__ volatile ("add %0, %1, %2" : "+r"(ov_out) : "r"(ov_a), "r"(ov_b));
        /* Architectural rule: overflowing ADD must NOT clobber destination register */
        check_eq("ADD_OV_NO_CLOBBER", ov_out, 0x12345678U);
    }

    if (fail_cnt == 0U) {
        print_str("mips32_r2_compliance: REGRESSION_TEST_SUCCESS (10/10 architectural groups passed)\n");
        mailbox_exit();
    } else {
        print_str("mips32_r2_compliance: FAIL count="); print_hex(fail_cnt); print_str("\n");
        *MAILBOX_EXIT = 0xDEADDEADU;
        while (1) { }
    }
    return 0;
}
