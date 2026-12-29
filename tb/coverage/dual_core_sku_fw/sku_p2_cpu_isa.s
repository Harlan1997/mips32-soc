    .set noreorder
    .set noat

    .macro cp0_wait
    nop
    nop
    nop
    nop
    nop
    .endm

    .section .text, "ax"

    /* =========================================================================
     * Per-core P2 exception state block at uncached SRAM:
     *   base = 0xA000_DC00 + (cpunum << 6)
     *   0x00(base) : resume_pc    (if != 0, redirect EPC/ErrorEPC here & clear)
     *   0x04(base) : exc_count    (incremented on every exception)
     *   0x08(base) : last_cause   (latest CP0 Cause)
     *   0x0C(base) : saved_status (if != 0, restore CP0 Status | EXL & clear)
     * ========================================================================= */
    .globl p2_gen_exc_handler
p2_gen_exc_handler:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 6
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDC00
    addu    $k0, $k1, $k0               /* $k0 = per-core state base */

    lw      $k1, 0x04($k0)
    addiu   $k1, $k1, 1
    sw      $k1, 0x04($k0)

    mfc0    $k1, $13                    /* Cause */
    nop
    sw      $k1, 0x08($k0)
    srl     $k1, $k1, 2
    andi    $k1, $k1, 0x001F            /* ExcCode */

    /* Check ExcCode == 0 (Interrupt) */
    bne     $k1, $zero, .Lp2_not_irq
    nop

    /* Clear software IP0/IP1 in Cause ($13) and push Compare ($11) behind Count ($9) */
    mtc0    $zero, $13
    mfc0    $k1, $9
    nop
    addiu   $k1, $k1, -16
    mtc0    $k1, $11
    cp0_wait

    lw      $k1, 0x10($k0)
    beq     $k1, $zero, 1f
    nop
    mtc0    $k1, $14
    cp0_wait
    b       .Lp2_eret
    nop
1:
    lw      $k1, 0x00($k0)
    beq     $k1, $zero, .Lp2_eret
    nop
    sw      $zero, 0x00($k0)
    mtc0    $k1, $14
    cp0_wait
    b       .Lp2_eret
    nop

.Lp2_not_irq:
    /* Check ExcCode == 0x18 (Machine Check: TLB multi-hit) */
    addiu   $k1, $k1, -24
    bne     $k1, $zero, .Lp2_sync_exc
    nop

    /* Invalidate duplicate TLB slot 11 and clear Status.TS (bit 21) */
    addiu   $k1, $zero, 11
    mtc0    $k1, $0
    cp0_wait
    lui     $k1, 0x7FE0
    mtc0    $k1, $10
    mtc0    $zero, $2
    mtc0    $zero, $3
    mtc0    $zero, $5
    cp0_wait
    tlbwi
    cp0_wait

    mfc0    $k1, $12
    nop
    lui     $k0, 0x0020
    nor     $k0, $k0, $zero
    and     $k1, $k1, $k0
    mtc0    $k1, $12
    cp0_wait

    /* Reload per-core base into $k0 */
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 6
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDC00
    addu    $k0, $k1, $k0

.Lp2_sync_exc:
    /* Restore saved_status if returning from User-Mode RE=1 test */
    lw      $k1, 0x0C($k0)
    beq     $k1, $zero, .Lp2_check_resume
    nop
    sw      $zero, 0x0C($k0)
    ori     $k1, $k1, 0x0002            /* keep EXL=1 for clean ERET */
    mtc0    $k1, $12
    cp0_wait

.Lp2_check_resume:
    lw      $k1, 0x10($k0)
    beq     $k1, $zero, 1f
    nop
    mtc0    $k1, $14
    mfc0    $k1, $9
    nop
    addiu   $k1, $k1, -16
    mtc0    $k1, $11
    cp0_wait
    b       .Lp2_eret
    nop
1:
    lw      $k1, 0x00($k0)
    beq     $k1, $zero, .Lp2_step_epc
    nop
    sw      $zero, 0x00($k0)
    mtc0    $k1, $14
    cp0_wait
    b       .Lp2_eret
    nop

.Lp2_step_epc:
    mfc0    $k1, $13                    /* Check Cause.BD (bit 31) */
    mfc0    $k0, $14                    /* EPC */
    bltz    $k1, .Lp2_bd_step
    nop
    addiu   $k0, $k0, 4
    mtc0    $k0, $14
    cp0_wait
    b       .Lp2_eret
    nop
.Lp2_bd_step:
    addiu   $k0, $k0, 8
    mtc0    $k0, $14
    cp0_wait

.Lp2_eret:
    eret
    nop

    /* =========================================================================
     * Per-core TLB Refill Handler (0xBFC0_0200 hook)
     * ========================================================================= */
    .globl p2_tlb_exc_handler
p2_tlb_exc_handler:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 6
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDC00
    addu    $k0, $k1, $k0

    lw      $k1, 0x04($k0)
    addiu   $k1, $k1, 1
    sw      $k1, 0x04($k0)

    lw      $k1, 0x00($k0)
    sw      $zero, 0x00($k0)
    mtc0    $k1, $14
    cp0_wait
    eret
    nop

    /* =========================================================================
     * Copyable CacheErr handler stub installed at 0xA000_0100 / 0x8000_0100
     * ========================================================================= */
    .globl p2_cache_err_stub_start
    .globl p2_cache_err_stub_end
p2_cache_err_stub_start:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 6
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDC00
    addu    $k0, $k1, $k0
    lw      $k1, 0x04($k0)
    addiu   $k1, $k1, 1
    sw      $k1, 0x04($k0)
    lw      $k1, 0x00($k0)
    sw      $zero, 0x00($k0)
    mtc0    $k1, $30                    /* ErrorEPC */
    nop
    nop
    nop
    nop
    eret
    nop
p2_cache_err_stub_end:

    /* =========================================================================
     * User-Mode Reverse-Endian (Status.RE=1) copyable snippet:
     *   $a1 points to KUSEG data scratch (e.g. 0x0020_0800 / 0x0020_1800)
     *   Exercises SWL, SWR, LWL, LWR across all 4 byte alignments (0,1,2,3)
     *   under Status.KSU=2'b10, Status.RE=1, then returns via SYSCALL.
     * ========================================================================= */
    .globl p2_user_re_stub_start
    .globl p2_user_re_stub_end
p2_user_re_stub_start:
    lui     $t0, 0xA55A
    ori     $t0, $t0, 0xF00F
    swl     $t0, 0($a1)
    swl     $t0, 1($a1)
    swl     $t0, 2($a1)
    swl     $t0, 3($a1)
    swr     $t0, 0($a1)
    swr     $t0, 1($a1)
    swr     $t0, 2($a1)
    swr     $t0, 3($a1)
    move    $t1, $t0
    lwl     $t1, 0($a1)
    lwl     $t1, 1($a1)
    lwl     $t1, 2($a1)
    lwl     $t1, 3($a1)
    lwr     $t1, 0($a1)
    lwr     $t1, 1($a1)
    lwr     $t1, 2($a1)
    lwr     $t1, 3($a1)
    sb      $t0, 3($a1)
    lb      $t2, 3($a1)
    lbu     $t3, 3($a1)
    /* User-Mode jump to word-aligned KSEG0 triggers u_mmu_i User-KSEG AdEL (mips_mmu.v:124-125) */
    lui     $t4, 0x8000
    jr      $t4
    nop
p2_user_re_stub_end:

    /* Enter User-Mode with Status.RE=1 at KUSEG $a0 with scratch $a1 and state base $a2 */
    .globl p2_enter_user_re_mode
p2_enter_user_re_mode:
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)

    mfc0    $t0, $12
    nop
    sw      $t0, 0x0C($a2)              /* saved_status */
    lui     $t1, %hi(.Lp2_user_done)
    addiu   $t1, $t1, %lo(.Lp2_user_done)
    sw      $t1, 0x00($a2)              /* resume_pc */

    /* Clear low 5 bits, set KSU=2'b10 (0x10), EXL=1 (0x02), RE=1 (bit 25 = 0x0200_0000) */
    li      $t2, 0xFFFFFFE0
    and     $t0, $t0, $t2
    lui     $t2, 0x0200
    ori     $t2, $t2, 0x0012
    or      $t0, $t0, $t2
    mtc0    $t0, $12
    mtc0    $a0, $14                    /* EPC = User VA */
    cp0_wait
    eret
    nop

.Lp2_user_done:
    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

    /* =========================================================================
     * Kernel-mode ISA, COP1X, Branch, LWL/LWR/SWL/SWR, MDU & Delay-Slot Helpers
     * ========================================================================= */
    .globl p2_run_isa_mdu_corners
p2_run_isa_mdu_corners:
    /* $a0 = KSEG0 scratch pointer (e.g. 0x8001_4800) */
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)

    /* 1. Kernel re=0 SWL/SWR/LWL/LWR all 4 alignments + SB/LB/LBU at offset 3 */
    li      $t0, 0x12345678
    swl     $t0, 0($a0)
    swl     $t0, 1($a0)
    swl     $t0, 2($a0)
    swl     $t0, 3($a0)
    swr     $t0, 0($a0)
    swr     $t0, 1($a0)
    swr     $t0, 2($a0)
    swr     $t0, 3($a0)
    lwl     $t1, 0($a0)
    lwl     $t1, 1($a0)
    lwl     $t1, 2($a0)
    lwl     $t1, 3($a0)
    lwr     $t1, 0($a0)
    lwr     $t1, 1($a0)
    lwr     $t1, 2($a0)
    lwr     $t1, 3($a0)
    sb      $t0, 3($a0)
    lb      $t2, 3($a0)
    lbu     $t3, 3($a0)

    /* 2. Explicit BLEZ, BGTZ, BLTZ, BGEZ (taken + not-taken) */
    li      $t0, -1
    li      $t1, 1
    blez    $t0, 1f
    nop
1:  blez    $t1, 2f
    nop
2:  bgtz    $t1, 3f
    nop
3:  bgtz    $t0, 4f
    nop
4:  bltz    $t0, 5f
    nop
5:  bltz    $t1, 6f
    nop
6:  bgez    $t1, 7f
    nop
7:  bgez    $t0, 8f
    nop
8:

    /* 3. COP1X: legal PREFX (func=0x0F, sa=0), illegal sa!=0 (RI), illegal func!=0x0F (RI) */
    .word   0x4C85000F                  /* PREFX hint=5, $a0(0) - legal */
    .word   0x4C85004F                  /* COP1X func=0x0F, sa=1 - illegal RI */
    .word   0x4C850000                  /* COP1X func=0x00, sa=0 - illegal RI */

    /* 4. Branch-delay-slot exception (Cause.BD == 1 -> EPC - 4) on BOTH cores */
    beq     $zero, $zero, 9f
    syscall
9:

    /* 5. MDU corners:
     *    - Signed DIV with abs(rt) > abs(rs) (lines 337-339)
     *    - Unsigned DIVU with rt > rs
     *    - Short MADD, MSUB, MADDU, MSUBU (< 0x10000 -> ST_MUL -> ST_ACC line 413)
     *    - Wide div_divisor toggle patterns */
    li      $t0, 5
    li      $t1, 10
    div     $zero, $t0, $t1
    mflo    $t2
    mfhi    $t3
    li      $t0, -5
    div     $zero, $t0, $t1
    mflo    $t2
    mfhi    $t3
    li      $t0, 3
    li      $t1, 9
    divu    $zero, $t0, $t1
    mflo    $t2
    mfhi    $t3

    mtlo    $zero
    mthi    $zero
    li      $t0, 7
    li      $t1, 11
    madd    $t0, $t1
    msub    $t0, $t1
    maddu   $t0, $t1
    msubu   $t0, $t1
    mflo    $t2
    mfhi    $t3

    li      $t0, 0xFFFFFFFF
    li      $t1, 0x55555555
    divu    $zero, $t0, $t1
    mflo    $t2
    li      $t1, 0x2AAAAAAA
    divu    $zero, $t0, $t1
    mflo    $t2
    li      $t0, 0x80000000
    li      $t1, 0x7FFFFFFF
    div     $zero, $t0, $t1
    mflo    $t2

    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

    /* =========================================================================
     * Trigger MDU mid-operation Timer-IRQ flushes across ST_DIV_ITR, ST_DIV_FIX,
     * ST_MUL, and ST_ACC on current core.
     * $a0 = Compare delta cycles (e.g. 12..40)
     * ========================================================================= */
    .globl p2_mdu_timer_flush_once
p2_mdu_timer_flush_once:
    mfc0    $t4, $12                    /* Save Status */
    nop
    ori     $t5, $t4, 0x8001            /* Enable IM7 (Timer) | IE */
    /* Clear EXL/ERL bits in $t5 just in case */
    li      $t6, 0xFFFFFFF9
    and     $t5, $t5, $t6

    mfc0    $t0, $9                     /* Count */
    nop
    addu    $t0, $t0, $a0
    mtc0    $t0, $11                    /* Compare = Count + delta */
    mtc0    $t5, $12
    nop

    /* Back-to-back long DIV (32 cyc), long MULT (8 cyc), long MADD (9 cyc) */
    li      $t1, 0x76543210
    li      $t2, 0x00000003
    divu    $zero, $t1, $t2
    mflo    $t3
    li      $t1, 0x12345678
    li      $t2, 0x9ABCDEF0
    mult    $t1, $t2
    mflo    $t3
    madd    $t1, $t2
    mflo    $t3

    /* Restore Status & disarm Compare */
    mtc0    $t4, $12
    mfc0    $t0, $9
    nop
    addiu   $t0, $t0, -16
    mtc0    $t0, $11
    cp0_wait
    jr      $ra
    nop

    /* =========================================================================
     * Trigger Software Interrupt Cause.IP1 (bit 9)
     * ========================================================================= */
    .globl p2_trigger_sw_ip1
p2_trigger_sw_ip1:
    mfc0    $t4, $12
    nop
    ori     $t5, $t4, 0x0201            /* IM1 | IE */
    li      $t6, 0xFFFFFFF9
    and     $t5, $t5, $t6
    mtc0    $t5, $12
    cp0_wait
    li      $t0, 0x0200                 /* Cause.IP1 */
    mtc0    $t0, $13
    cp0_wait
    nop
    nop
    mtc0    $t4, $12
    cp0_wait
    jr      $ra
    nop

    /* =========================================================================
     * Safe Jump-to-Faulting-PC helper ($a0 = fault_va, $a1 = per-core state base)
     * Handler redirects EPC back to 1f!
     * ========================================================================= */
    .globl p2_jump_and_recover
p2_jump_and_recover:
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)
    lui     $t0, %hi(1f)
    addiu   $t0, $t0, %lo(1f)
    sw      $t0, 0x00($a1)
    jr      $a0
    nop
1:
    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

    /* =========================================================================
     * Safe Load-from-Faulting-VA helper ($a0 = fault_va, $a1 = per-core state base)
     * ========================================================================= */
    .globl p2_load_and_recover
p2_load_and_recover:
    lui     $t0, %hi(1f)
    addiu   $t0, $t0, %lo(1f)
    sw      $t0, 0x00($a1)
    lw      $t1, 0($a0)
    nop
1:
    jr      $ra
    nop

    /* =========================================================================
     * Trigger I-Cache Timer-IRQ Flush while fetching slow VA ($a0 = slow_va,
     * $a1 = per-core state base, $a2 = timer_delta_cycles)
     * ========================================================================= */
    .globl p2_icache_irq_flush
p2_icache_irq_flush:
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)
    sw      $s0, 4($sp)

    mfc0    $s0, $12
    nop
    lui     $t0, %hi(1f)
    addiu   $t0, $t0, %lo(1f)
    sw      $t0, 0x10($a1)              /* persistent safe redirect PC -> 1f! */

    ori     $t1, $s0, 0x8001            /* IM7 | IE */
    li      $t2, 0xFFFFFFF9
    and     $t1, $t1, $t2
    mfc0    $t3, $9
    nop
    addu    $t3, $t3, $a2
    mtc0    $t3, $11
    mtc0    $t1, $12
    nop
    jr      $a0
    nop
1:
    sw      $zero, 0x10($a1)
    mtc0    $s0, $12
    mfc0    $t3, $9
    nop
    addiu   $t3, $t3, -16
    mtc0    $t3, $11
    cp0_wait
    lw      $s0, 4($sp)
    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

    /* =========================================================================
     * Trigger Delay-Slot CacheErr (BEV=0, EBase=0x8000_0000):
     *   $a0 = VA of `jr $t6` at page end (0x0040_0FFC) whose delay slot
     *         (0x0040_1000) maps cached C=3 to DECERR PA 0x3000_0000!
     *   $a1 = per-core state base
     * ========================================================================= */
    .globl p2_trigger_bd_cache_err
p2_trigger_bd_cache_err:
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)
    sw      $s0, 4($sp)

    lui     $t0, 0x8000
    mtc0    $t0, $15, 1                 /* EBase = 0x8000_0000 */
    cp0_wait

    mfc0    $s0, $12
    nop
    lui     $t1, 0x0040
    nor     $t1, $t1, $zero
    and     $t0, $s0, $t1               /* Clear Status.BEV */
    mtc0    $t0, $12
    cp0_wait

    lui     $t6, %hi(1f)
    addiu   $t6, $t6, %lo(1f)
    sw      $t6, 0x00($a1)              /* CacheErr ErrorEPC -> 1f */
    jr      $a0
    nop
1:
    mtc0    $s0, $12                    /* Restore Status (BEV=1) */
    cp0_wait
    lw      $s0, 4($sp)
    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

    /* =========================================================================
     * Cache Ops, TLB Ops, LL/SC, High-VA WAIT/BEQL Copyable Stub, & BPU/MDU Perf
     * ========================================================================= */
    .globl p2_cache_hit_inv_i
p2_cache_hit_inv_i:
    cache   0x10, 0($a0)
    jr      $ra
    nop

    .globl p2_cache_idx_inv_i
p2_cache_idx_inv_i:
    cache   0x00, 0($a0)
    jr      $ra
    nop

    .globl p2_cache_hit_wb_inv_d
p2_cache_hit_wb_inv_d:
    cache   0x15, 0($a0)
    jr      $ra
    nop

    .globl p2_cache_hit_inv_d
p2_cache_hit_inv_d:
    cache   0x11, 0($a0)
    jr      $ra
    nop

    /* Trigger dirty D-Cache Hit_Writeback_Inv_D (0x15) to read-only S4 Boot ROM
     * or S2 SPI Flash ($a0 = KSEG0 VA e.g. 0x9FC0_0000 / 0x9000_0000, $a1 = state_base):
     *   1) Cached SW refills 8 beats (s4_arlen/s2_arlen=7) and marks line dirty
     *   2) With BEV=0, EBase=0x8000_0000, CACHE 0x15 writes back 8 beats (awlen=7 ->
     *      axi_boot_rom.v:191 wr_beat+1), receives SLVERR -> dcache.v:923 maint_error<=1
     *      -> traps to CacheErr stub at 0x8000_0100 -> redirects ErrorEPC to 1f
     *   3) Clears dirty tag across all 4 ways of that set via Index_Store_Tag_D (0x08) */
    .globl p2_trigger_dcache_wb_err
p2_trigger_dcache_wb_err:
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)
    sw      $s0, 4($sp)

    li      $t0, 0x5A5AA5A5
    sw      $t0, 0($a0)

    lui     $t0, 0x8000
    mtc0    $t0, $15, 1                 /* EBase = 0x8000_0000 */
    cp0_wait

    mfc0    $s0, $12
    nop
    lui     $t1, 0x0040
    nor     $t1, $t1, $zero
    and     $t0, $s0, $t1               /* Clear Status.BEV */
    mtc0    $t0, $12
    cp0_wait

    lui     $t2, %hi(1f)
    addiu   $t2, $t2, %lo(1f)
    sw      $t2, 0x00($a1)              /* CacheErr ErrorEPC -> 1f */
    cache   0x15, 0($a0)
    nop
1:
    mtc0    $zero, $28                  /* TagLo = 0 (clear valid & dirty) */
    cp0_wait
    cache   0x08, 0x0000($a0)
    cache   0x08, 0x0800($a0)
    cache   0x08, 0x1000($a0)
    cache   0x08, 0x1800($a0)
    mtc0    $s0, $12                    /* Restore Status (BEV=1) */
    cp0_wait
    lw      $s0, 4($sp)
    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

    .globl p2_tlb_probe_only
p2_tlb_probe_only:
    mtc0    $a0, $10
    cp0_wait
    tlbp
    cp0_wait
    mfc0    $v0, $0
    jr      $ra
    nop

    .globl p2_tlb_write_indexed
p2_tlb_write_indexed:
    /* $a0=idx, $a1=entryhi, $a2=lo0, $a3=lo1, 16($sp)=pagemask */
    lw      $t0, 16($sp)
    mtc0    $a0, $0
    mtc0    $a1, $10
    mtc0    $a2, $2
    mtc0    $a3, $3
    mtc0    $t0, $5
    cp0_wait
    tlbwi
    cp0_wait
    jr      $ra
    nop

    .globl p2_tlb_read_indexed
p2_tlb_read_indexed:
    mtc0    $a0, $0
    cp0_wait
    tlbr
    cp0_wait
    mfc0    $v0, $10
    jr      $ra
    nop

    .globl p2_tlb_probe_check_ts
p2_tlb_probe_check_ts:
    /* $a0 = entryhi to probe; returns Status ($12) after TLBP and clears TS */
    mtc0    $a0, $10
    cp0_wait
    tlbp
    cp0_wait
    mfc0    $v0, $12
    nop
    lui     $t0, 0x0020
    nor     $t0, $t0, $zero
    and     $t1, $v0, $t0
    mtc0    $t1, $12
    cp0_wait
    jr      $ra
    nop

    .globl p2_restore_wired_apb_tlb
p2_restore_wired_apb_tlb:
    addiu   $t0, $zero, 0
1:
    mtc0    $t0, $0
    sll     $t1, $t0, 13
    lui     $t2, 0xC000
    addu    $t2, $t2, $t1
    mtc0    $t2, $10
    sll     $t1, $t0, 7
    lui     $t2, 0x0100
    ori     $t2, $t2, 0x0017
    addu    $t2, $t2, $t1
    mtc0    $t2, $2
    addiu   $t2, $t2, 0x0040
    mtc0    $t2, $3
    mtc0    $zero, $5
    cp0_wait
    tlbwi
    cp0_wait
    addiu   $t0, $t0, 1
    slti    $t1, $t0, 8
    bne     $t1, $zero, 1b
    nop
    addiu   $t0, $zero, 8
    mtc0    $t0, $6
    cp0_wait
    jr      $ra
    nop

    .globl p2_ll_sc_probe
p2_ll_sc_probe:
    ll      $t0, 0($a0)
    addiu   $t0, $t0, 1
    sc      $t0, 0($a0)
    move    $v0, $t0
    jr      $ra
    nop

    /* Copyable High-VA WAIT + BEQL stub (position-independent!) */
    .globl p2_high_va_wait_beql_start
    .globl p2_high_va_wait_beql_end
p2_high_va_wait_beql_start:
    mfc0    $t4, $12
    nop
    ori     $t5, $t4, 0x8001
    li      $t6, 0xFFFFFFF9
    and     $t5, $t5, $t6
    mfc0    $t0, $9
    nop
    addiu   $t0, $t0, 48
    mtc0    $t0, $11
    mtc0    $t5, $12
    nop
    wait
    nop
    mtc0    $t4, $12
    beql    $zero, $zero, 1f
    addiu   $t0, $t0, 1
1:  li      $t1, 1
    beql    $t1, $zero, 2f
    addiu   $t0, $t0, 1
2:  jr      $ra
    nop
p2_high_va_wait_beql_end:

    .globl p2_ejtag_dbg_handler
p2_ejtag_dbg_handler:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 6
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDC00
    addu    $k0, $k1, $k0
    lw      $t8, 0x00($k0)
    sw      $zero, 0x00($k0)
    /* Trigger synchronous exceptions inside Debug Mode (mips_ejtag_unit.v:237 dbg_dexccode) */
    syscall
    teq     $zero, $zero
    mfc0    $k0, $23
    addiu   $k0, $zero, -1
    mtc0    $k0, $24
    cp0_wait
    mfc0    $k0, $24
    mtc0    $zero, $24
    cp0_wait
    mfc0    $k0, $24
    mtc0    $t8, $24
    cp0_wait
    mfc0    $k0, $31
    cp0_wait
    deret
    nop

    .globl p2_exercise_ejtag_regs
p2_exercise_ejtag_regs:
    /* $a0 = per-core state base */
    li      $t0, -1
    mtc0    $t0, $31
    cp0_wait
    mfc0    $t1, $31
    mtc0    $zero, $31
    cp0_wait
    mfc0    $t1, $31

    /* 1. SDBBP in branch delay slot (sets Debug.DBD = 1) + DEPC 32-bit toggle */
    lui     $t0, %hi(1f)
    addiu   $t0, $t0, %lo(1f)
    sw      $t0, 0x00($a0)
    beq     $zero, $zero, 1f
    sdbbp
1:
    /* 2. SDBBP outside branch delay slot (clears Debug.DBD = 0) */
    lui     $t0, %hi(2f)
    addiu   $t0, $t0, %lo(2f)
    sw      $t0, 0x00($a0)
    sdbbp
    nop
2:
    mtc0    $zero, $31
    cp0_wait
    jr      $ra
    nop

    /* Fast BPU mispredict + MDU stall counter booster ($a0 = iterations) */
    .globl p2_boost_perf_counters
p2_boost_perf_counters:
    move    $t0, $a0
    lui     $t2, %hi(.Lp2_tgt_a)
    addiu   $t2, $t2, %lo(.Lp2_tgt_a)
    lui     $t3, %hi(.Lp2_tgt_b)
    addiu   $t3, $t3, %lo(.Lp2_tgt_b)
    li      $t6, 0x7FFFFFFF
    li      $t7, 3
.Lp2_perf_loop:
    andi    $t1, $t0, 1
    movn    $t4, $t2, $t1
    movz    $t4, $t3, $t1
    jr      $t4
    nop
.Lp2_tgt_a:
    b       .Lp2_perf_join
    nop
.Lp2_tgt_b:
    andi    $t5, $t0, 3
    bne     $t5, $zero, .Lp2_perf_join
    nop
    divu    $zero, $t6, $t7
    mflo    $t5
.Lp2_perf_join:
    addiu   $t0, $t0, -1
    bne     $t0, $zero, .Lp2_perf_loop
    nop
    jr      $ra
    nop
