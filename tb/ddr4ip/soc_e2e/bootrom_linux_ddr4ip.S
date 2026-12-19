    .set noreorder
    .set noat
    .section .text.init, "ax"
    .globl _start

_start:
    /* Set BEV|ERL matching reset-visible CP0 Status */
    lui     $t1, 0x0040
    ori     $t1, $t1, 0x0004
    mtc0    $t1, $12
    nop
    nop
    nop
    nop

    /* Check EBase.CPUNum: Core 0 waits for DDR4 init & boots kernel, Core 1 enters spin-table */
    mfc0    $t8, $15, 1
    nop
    nop
    nop
    andi    $t8, $t8, 0x03ff
    bne     $t8, $zero, core1_spin_table
    nop

    /* Temporarily map kseg2 VA 0xC000_6000..0xC000_7FFF -> PA 0x4000_6000..0x4000_7FFF
     * (uncached C=2, D=1, V=1, G=1 -> 0x17) so Core 0 polls real DDR4 IP CTRL_STATUS
     * before jumping to DDR4 (respects S3's 4096-cycle AXI timeout firewall). */
    mtc0    $zero, $0               /* Index = 0 */
    nop; nop; nop; nop
    lui     $t2, 0xC000
    ori     $t2, $t2, 0x6000
    mtc0    $t2, $10                /* EntryHi */
    nop; nop; nop; nop
    lui     $t2, 0x0100             /* PFN 0x40006 << 6 = 0x0100_0180 */
    ori     $t2, $t2, 0x0197        /* C=2, D=1, V=1, G=1 */
    mtc0    $t2, $2                 /* EntryLo0 */
    nop; nop; nop; nop
    addiu   $t2, $t2, 0x0040        /* PFN 0x40007 */
    mtc0    $t2, $3                 /* EntryLo1 */
    nop; nop; nop; nop
    mtc0    $zero, $5               /* PageMask = 4KB */
    nop; nop; nop; nop
    tlbwi
    nop; nop; nop; nop

    lui     $t3, 0xC000
    ori     $t3, $t3, 0x6108        /* DDR4IP_CTRL_STATUS */
wait_ddr_init:
    lw      $t4, 0($t3)
    andi    $t4, $t4, 0x0003        /* init_done & dfi_init_complete */
    xori    $t4, $t4, 0x0003
    bne     $t4, $zero, wait_ddr_init
    nop

    /* Remove temporary TLB entry 0 cleanly */
    mtc0    $zero, $0
    nop; nop; nop; nop
    lui     $t2, 0x8000
    mtc0    $t2, $10
    nop; nop; nop; nop
    mtc0    $zero, $2
    mtc0    $zero, $3
    nop; nop; nop; nop
    tlbwi
    nop; nop; nop; nop

    lui     $t1, 0x8000
    mtc0    $t1, $15, 1
    nop
    nop
    nop
    nop

    /* UHI firmware arguments for Core 0 */
    addiu   $a0, $zero, -2
    lui     $a1, %hi(DTB_LOAD_VIRTUAL)
    addiu   $a1, $a1, %lo(DTB_LOAD_VIRTUAL)
    lui     $a2, %hi(RNG_ENV_LOAD_VIRTUAL)
    addiu   $a2, $a2, %lo(RNG_ENV_LOAD_VIRTUAL)
    move    $a3, $zero
    lui     $t0, %hi(KERNEL_ENTRY)
    addiu   $t0, $t0, %lo(KERNEL_ENTRY)
    jr      $t0
    nop

core1_spin_table:
    la      $t2, core1_wait
    lui     $t3, 0xDFFF
    ori     $t3, $t3, 0xFFFF
    and     $t2, $t2, $t3
    lui     $s0, 0xA400
    ori     $s0, $s0, 0xD800
    jr      $t2
    nop

core1_wait:
    lw      $t0, 0x08($s0)
    andi    $t0, $t0, 0x0001
    bne     $t0, $zero, core1_go
    nop
    li      $t2, 2048
1:
    addiu   $t2, $t2, -1
    bne     $t2, $zero, 1b
    nop
    b       core1_wait
    nop
core1_go:
    lw      $sp, 0x30($s0)
    lw      $gp, 0x04($s0)
    lw      $t1, 0x00($s0)
    jr      $t1
    nop

boot_hang:
    b       boot_hang
    nop
