    .set noreorder
    .set noat

    .macro cp0_wait
    nop
    nop
    nop
    nop
    nop
    .endm

    /* =========================================================================
     * Custom P3-A Cold-Boot Entry (`_start` at 0xBFC0_0000):
     *   Immediately issues an uncached kseg1 APB read of DDR_C_STATUS
     *   (0xA400_6108 -> physical 0x0400_6108) on the very first 3 instructions
     *   after reset release so `ddr4_cfg_psel == 1` overlaps
     *   `soc_memory_subsystem` `shim_state == SHIM_INIT_ACCESS` (`shim_step == 13`),
     *   closing `SHIM_INIT_ACCESS -> SHIM_IDLE` in real hardware!
     * ========================================================================= */
    .section .text.init, "ax"
    .globl _start
_start:
    mfc0    $t8, $15, 1
    andi    $t8, $t8, 0x03FF
    bne     $t8, $zero, 0f
    nop
    lui     $t0, 0xA400
    lw      $t1, 0x6108($t0)
    lw      $t1, 0x6108($t0)
    lw      $t1, 0x6108($t0)
0:
    /* Keep Status.CU0=1, BEV=1, IM=0xFF, clear ERL so kseg0 is cached */
    lui     $t0, 0x1040
    ori     $t0, $t0, 0xFF00
    mtc0    $t0, $12
    cp0_wait

    /* Map kseg2 VA 0xC000_0000..0xC000_FFFF -> APB PA 0x4000_0000..0x4000_FFFF (C=2, D=1, V=1, G=1) */
    addiu   $t0, $zero, 0
1:
    mtc0    $t0, $0
    cp0_wait
    sll     $t1, $t0, 13
    lui     $t2, 0xC000
    addu    $t2, $t2, $t1
    mtc0    $t2, $10
    cp0_wait
    sll     $t1, $t0, 7
    lui     $t2, 0x0100
    ori     $t2, $t2, 0x0017
    addu    $t2, $t2, $t1
    mtc0    $t2, $2
    cp0_wait
    addiu   $t2, $t2, 0x0040
    mtc0    $t2, $3
    cp0_wait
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

    mfc0    $t8, $15, 1
    cp0_wait
    andi    $t8, $t8, 0x03FF
    bne     $t8, $zero, core1_spin_table
    nop

    lui     $t0, 0xA000
    ori     $t0, $t0, 0xDD00
    sw      $zero, 0x00($t0)
    sw      $zero, 0x04($t0)
    sw      $zero, 0x08($t0)
    sw      $zero, 0x0C($t0)
    sw      $zero, 0x10($t0)
    sw      $zero, 0x14($t0)

    lui     $sp, 0xA000
    ori     $sp, $sp, 0xD800
    lui     $t9, %hi(core0_main)
    addiu   $t9, $t9, %lo(core0_main)
    jalr    $t9
    nop
2:  b       2b
    nop

core1_spin_table:
    lui     $sp, 0xA000
    ori     $sp, $sp, 0xD400
    lui     $s0, 0xC000
    ori     $s0, $s0, 0xD800
core1_poll:
    lw      $t0, 0x08($s0)
    andi    $t0, $t0, 0x0001
    bne     $t0, $zero, core1_go
    nop
    addiu   $t1, $zero, 64
3:  addiu   $t1, $t1, -1
    bne     $t1, $zero, 3b
    nop
    b       core1_poll
    nop
core1_go:
    lw      $a0, 0x04($s0)
    lw      $t9, 0x00($s0)
    jalr    $t9
    nop
4:  b       4b
    nop

    /* BEV=1 TLB Refill Vector (0xBFC0_0200) */
    .section .tlb_refill, "ax"
    .globl _tlb_refill_vec
_tlb_refill_vec:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 3
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDD04
    addu    $k1, $k1, $k0
    lw      $k1, 0($k1)
    beq     $k1, $zero, tlb_unhandled
    nop
    jr      $k1
    nop
tlb_unhandled:
    lui     $k0, 0xA000
    ori     $k0, $k0, 0xFFFC
    lui     $k1, 0xDEAD
    ori     $k1, $k1, 0x0200
    sw      $k1, 0($k0)
1:  b       1b
    nop

    /* BEV=1 Cache Error Vector (0xBFC0_0300) */
    .section .cache_err, "ax"
    .globl _cache_err_vec
_cache_err_vec:
    lui     $k0, 0xA000
    ori     $k0, $k0, 0xFFFC
    lui     $k1, 0xDEAD
    ori     $k1, $k1, 0x0300
    sw      $k1, 0($k0)
1:  b       1b
    nop

    /* BEV=1 General Exception Vector (0xBFC0_0380) */
    .section .boot_exception, "ax"
    .globl _boot_exc_vec
_boot_exc_vec:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 3
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDD00
    addu    $k1, $k1, $k0
    lw      $k1, 0($k1)
    beq     $k1, $zero, gen_unhandled
    nop
    jr      $k1
    nop
gen_unhandled:
    mfc0    $k1, $13
    srl     $k1, $k1, 2
    andi    $k1, $k1, 0x001F
    lui     $k0, 0xDEAD
    ori     $k0, $k0, 0xE380
    or      $k1, $k1, $k0
    lui     $k0, 0xA000
    ori     $k0, $k0, 0xFFFC
    sw      $k1, 0($k0)
1:  b       1b
    nop

    /* EJTAG Debug Exception Vector (0xBFC0_0480) */
    .section .ejtag_debug, "ax"
    .globl _ejtag_debug_vec
_ejtag_debug_vec:
    mtc0    $k0, $31
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 2
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDD10
    addu    $k1, $k1, $k0
    lw      $k1, 0($k1)
    beq     $k1, $zero, ejtag_unhandled
    nop
    jr      $k1
    nop
ejtag_unhandled:
    lui     $k0, 0xA000
    ori     $k0, $k0, 0xFFFC
    lui     $k1, 0xDEAD
    ori     $k1, $k1, 0x0480
    sw      $k1, 0($k0)
1:  b       1b
    nop

    /* =========================================================================
     * P3-A Assembly Helpers (.text)
     * ========================================================================= */
    .section .text, "ax"

    /* General / TLB Exception Handler:
     *   - If ExcCode == 0 (Interrupt):
     *       clears Compare timer (Compare = Count + 0x00100000),
     *       clears SW IP1..IP0, clears SMP IPI C0/C1, clears MMU_IPI0/1 status &
     *       VIC/Timer IRQ if routed, increments IRQ counter at 0xA000DE84 + 4*cpu,
     *       disables Status.IE (clears bit 0) so caller resumes cleanly, ERETs!
     *   - Otherwise (Data Bus Error / TLBL / AdEL skip):
     *       increments fault counter at 0xA000DE80, advances EPC by +4 (+8 if BD), ERETs! */
    .globl p3_exc_handler
p3_exc_handler:
    mfc0    $k1, $13                /* Cause */
    srl     $k0, $k1, 2
    andi    $k0, $k0, 0x001F
    bne     $k0, $zero, p3_exc_skip_fault
    nop
    /* Interrupt path: disarm timer Compare, clear SW IP, clear SMP IPI C0 & C1, clear Timer INT */
    mfc0    $k0, $9
    lui     $k1, 0x0010
    addu    $k0, $k0, $k1
    mtc0    $k0, $11
    mtc0    $zero, $13
    lui     $k1, 0xC000
    addiu   $k0, $zero, 1
    sw      $k0, 0x100C($k1)        /* TMR_INT = 1 */
    sw      $zero, 0x1000($k1)      /* TMR_CTRL = 0 */
    ori     $k1, $k1, 0xD800
    sw      $k0, 0x14($k1)          /* SMP_IPI_C0_CLR (0xC000_D814) */
    sw      $k0, 0x24($k1)          /* SMP_IPI_C1_CLR (0xC000_D824) */
    lui     $k1, 0xC000
    addiu   $k0, $zero, 0x0FFF
    sw      $k0, 0x4020($k1)        /* VIC_SOFT_CLR */
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 2
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDE84
    addu    $k1, $k1, $k0
    lw      $k0, 0($k1)
    addiu   $k0, $k0, 1
    sw      $k0, 0($k1)
    /* Clear Status.IE so we return cleanly to caller after taking the IRQ */
    mfc0    $k0, $12
    li      $k1, -2
    and     $k0, $k0, $k1
    mtc0    $k0, $12
    cp0_wait
    eret
    nop
p3_exc_skip_fault:
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDE80
    lw      $k0, 0($k1)
    addiu   $k0, $k0, 1
    sw      $k0, 0($k1)
    mfc0    $k1, $13
    mfc0    $k0, $14
    bltz    $k1, 3f
    addiu   $k0, $k0, 4
    b       4f
    nop
3:  addiu   $k0, $k0, 4
4:  mtc0    $k0, $14
    cp0_wait
    eret
    nop

    /* void p3_sram_uc_storm(uint32_t uc_addr, uint32_t iters)
     * Unrolled back-to-back uncached stores to hit mips_soc_impl mem_q_mem
     * (mem_p0_v && mem_p1_v) and jtag_q_mem concurrently with DMA & JTAG! */
    .globl p3_sram_uc_storm
p3_sram_uc_storm:
    li      $t0, 0xA5A55A5A
    li      $t1, 0x5A5AA5A5
1:
    sw      $t0, 0x00($a0)
    sw      $t1, 0x04($a0)
    sw      $t0, 0x08($a0)
    sw      $t1, 0x0C($a0)
    sw      $t0, 0x10($a0)
    sw      $t1, 0x14($a0)
    sw      $t0, 0x18($a0)
    sw      $t1, 0x1C($a0)
    addiu   $a1, $a1, -1
    bne     $a1, $zero, 1b
    nop
    jr      $ra
    nop

    /* uint32_t p3_llsc_race_step(uint32_t va, uint32_t delay_nops)
     * Widens/varies the LL->SC window so peer core's store hits BOTH:
     *   1) between LL and SC before SC enters dcache (sc_aborted=1)
     *   2) right while SC is in SCU_UPGRADE_REQ / SCU_MISS_REQ (sc_compare_abort=1!) */
    .globl p3_llsc_race_step
p3_llsc_race_step:
    ll      $t0, 0($a0)
    addu    $t1, $a1, $zero
1:  beq     $t1, $zero, 2f
    nop
    addiu   $t1, $t1, -1
    b       1b
    nop
2:  addiu   $t0, $t0, 1
    sc      $t0, 0($a0)
    addu    $v0, $t0, $zero
    jr      $ra
    nop

    /* void p3_tlb_write_idx(uint32_t idx, uint32_t hi, uint32_t lo0, uint32_t lo1) */
    .globl p3_tlb_write_idx
p3_tlb_write_idx:
    mtc0    $a0, $0
    mtc0    $a1, $10
    mtc0    $a2, $2
    mtc0    $a3, $3
    mtc0    $zero, $5
    cp0_wait
    tlbwi
    cp0_wait
    jr      $ra
    nop

    /* void p3_mtc0_entryhi(uint32_t hi) — note: triggers micro_tlb_context_flush! */
    .globl p3_mtc0_entryhi
p3_mtc0_entryhi:
    mtc0    $a0, $10
    cp0_wait
    jr      $ra
    nop

    /* void p3_utlb_tlbr_switch_asid(uint32_t idx)
     * Switches CP0 EntryHi.ASID via MTC0 Index + TLBR WITHOUT asserting
     * micro_tlb_context_flush (waddr==0, tlb_op==3'b001), leaving all 4
     * uTLB I-ways and 4 D-ways valid with their previous ASID! */
    .globl p3_utlb_tlbr_switch_asid
p3_utlb_tlbr_switch_asid:
    mtc0    $a0, $0
    cp0_wait
    tlbr
    cp0_wait
    jr      $ra
    nop

    /* void p3_jump_fault_va(uint32_t va)
     * Saves $ra in $s7-safe stack slot and jumps to `va`; p3_exc_handler
     * advances EPC+4 if a load faults, or for I-fetch fault we restore EPC=$ra! */
    /* void p3_dload_fault_va(uint32_t va) — safe assembly load avoiding GCC NULL UB */
    .globl p3_dload_fault_va
p3_dload_fault_va:
    lw      $v0, 0($a0)
    nop
    jr      $ra
    nop

    .globl p3_ifetch_fault_va
p3_ifetch_fault_va:
    /* Save $ra into per-core slot 0xA000_DE8C + 4*cpunum before jumping to faulting VA */
    mfc0    $t1, $15, 1
    andi    $t1, $t1, 0x03FF
    sll     $t1, $t1, 2
    lui     $t0, 0xA000
    ori     $t0, $t0, 0xDE8C
    addu    $t0, $t0, $t1
    sw      $ra, 0($t0)
    jr      $a0
    nop

    .globl p3_ifetch_tlb_handler
p3_ifetch_tlb_handler:
    mfc0    $k0, $15, 1
    andi    $k0, $k0, 0x03FF
    sll     $k0, $k0, 2
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDE8C
    addu    $k1, $k1, $k0
    lw      $k0, 0($k1)
    beq     $k0, $zero, p3_exc_skip_fault
    nop
    sw      $zero, 0($k1)
    mtc0    $k0, $14
    lui     $k1, 0xA000
    ori     $k1, $k1, 0xDE80
    lw      $k0, 0($k1)
    addiu   $k0, $k0, 1
    sw      $k0, 0($k1)
    cp0_wait
    eret
    nop

    /* void p3_sweep_ipti_timer_irqs(void)
     * Sweeps IntCtl.IPTI = 6, 5, 4, 3, 2, 7 with Cause.IV=1, IntCtl.VS=1 and
     * Compare = Count + 24 so highest_enabled_pending_ip covers pending[6:2] & [7]
     * (mips_cp0.v:430-432 -> 100% LINE & BRANCH!) and restores IntCtl=0xE0000000! */
    .globl p3_sweep_ipti_timer_irqs
p3_sweep_ipti_timer_irqs:
    addiu   $t4, $zero, 2           /* ipti = 2..7 */
1:
    sll     $t0, $t4, 29
    ori     $t0, $t0, 0x0020        /* VS = 1 (32B spacing) */
    mtc0    $t0, $12, 1             /* IntCtl */
    cp0_wait
    /* Enable Cause.IV = 1 (still BEV=1 so uses 0xBFC0_0380 safely while computing vint_offset!) */
    lui     $t0, 0x0080
    mtc0    $t0, $13
    cp0_wait
    /* Enable ONLY Status.IM[ipti] = (1 << (8 + ipti)), CU0=1, BEV=1, IE=1 */
    addiu   $t1, $t4, 8
    addiu   $t2, $zero, 1
    sllv    $t2, $t2, $t1
    lui     $t0, 0x1040
    or      $t0, $t0, $t2
    ori     $t0, $t0, 0x0001
    mfc0    $t3, $9
    addiu   $t3, $t3, 20
    mtc0    $t3, $11                /* Compare = Count + 20 -> raises Cause.TI! */
    mtc0    $t0, $12                /* Status.IE = 1 */
    cp0_wait
    addiu   $t5, $zero, 48
2:  addiu   $t5, $t5, -1
    bne     $t5, $zero, 2b
    nop
    addiu   $t4, $t4, 1
    slti    $t0, $t4, 8
    bne     $t0, $zero, 1b
    nop
    /* Also trigger SW IP0 (pending[0]) with IM0=1 */
    lui     $t0, 0xE000
    mtc0    $t0, $12, 1             /* Restore IntCtl.IPTI = 7, VS = 0 */
    mfc0    $t3, $9
    lui     $t1, 0x0010
    addu    $t3, $t3, $t1
    mtc0    $t3, $11
    ori     $t0, $zero, 0x0100      /* Cause.IP0 = 1 */
    mtc0    $t0, $13
    lui     $t0, 0x1040
    ori     $t0, $t0, 0x0101        /* IM0 = 1, IE = 1 */
    mtc0    $t0, $12
    cp0_wait
    nop
    nop
    /* Restore Status = 0x1040_FF00 (IE=0) */
    mtc0    $zero, $13
    lui     $t0, 0x1040
    ori     $t0, $t0, 0xFF00
    mtc0    $t0, $12
    cp0_wait
    jr      $ra
    nop

    /* void p3_enable_one_im_and_wait(uint32_t im_bit)
     * Enables Status = 0x1040_0001 | (1 << (8 + im_bit)) for up to 64 loops so
     * Core 1 takes external interrupts ext_int[0] (IP2), ext_int[1] (IP3), ext_int[2] (IP4)! */
    .globl p3_enable_one_im_and_wait
p3_enable_one_im_and_wait:
    mfc0    $t3, $9
    lui     $t1, 0x0020
    addu    $t3, $t3, $t1
    mtc0    $t3, $11                /* Disarm timer Compare far in future */
    addiu   $t1, $a0, 8
    addiu   $t2, $zero, 1
    sllv    $t2, $t2, $t1
    lui     $t0, 0x1040
    or      $t0, $t0, $t2
    ori     $t0, $t0, 0x0001
    mtc0    $t0, $12
    cp0_wait
    addiu   $t5, $zero, 64
1:  addiu   $t5, $t5, -1
    bne     $t5, $zero, 1b
    nop
    lui     $t0, 0x1040
    ori     $t0, $t0, 0xFF00
    mtc0    $t0, $12
    cp0_wait
    jr      $ra
    nop

    /* void p3_cache_hit_wb_inv_d(uint32_t va) & p3_cache_hit_inv_d(uint32_t va) */
    .globl p3_cache_hit_wb_inv_d
p3_cache_hit_wb_inv_d:
    cache   0x15, 0($a0)
    jr      $ra
    nop

    .globl p3_cache_hit_inv_d
p3_cache_hit_inv_d:
    cache   0x11, 0($a0)
    jr      $ra
    nop

    /* Restore wired TLB entries 0..7 mapping 0xC000_0000..0xC000_FFFF -> 0x4000_0000..0x4000_FFFF
     * after hardware MMU_IPI / MMU_CTX scope=2 shootdowns (tlb_inv_wired_floor=0) invalidate them! */
    .globl p3_restore_wired_apb_tlb
p3_restore_wired_apb_tlb:
    addiu   $t0, $zero, 0
1:
    mtc0    $t0, $0
    cp0_wait
    sll     $t1, $t0, 13
    lui     $t2, 0xC000
    addu    $t2, $t2, $t1
    mtc0    $t2, $10
    cp0_wait
    sll     $t1, $t0, 7
    lui     $t2, 0x0100
    ori     $t2, $t2, 0x0017
    addu    $t2, $t2, $t1
    mtc0    $t2, $2
    cp0_wait
    addiu   $t2, $t2, 0x0040
    mtc0    $t2, $3
    cp0_wait
    mtc0    $zero, $5
    cp0_wait
    tlbwi
    cp0_wait
    addiu   $t0, $t0, 1
    slti    $t1, $t0, 8
    bne     $t1, $zero, 1b
    nop
    jr      $ra
    nop
