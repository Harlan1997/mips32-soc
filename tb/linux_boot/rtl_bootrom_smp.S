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

    /* Check EBase.CPUNum: Core 0 boots kernel, Core 1 enters spin-table */
    mfc0    $t8, $15, 1
    andi    $t8, $t8, 0x03ff
    bne     $t8, $zero, core1_spin_table
    nop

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
    /* Jump to kseg0 (0x9FC0_xxxx) so the backoff loop hits Core 1's I-cache
     * and generates almost zero AXI traffic while Core 0 boots Linux. */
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
    /* Cached backoff so Core 1 polling stays off the crossbar while Core 0 boots */
    li      $t2, 2048
1:
    addiu   $t2, $t2, -1
    bne     $t2, $zero, 1b
    nop
    b       core1_wait
    nop
core1_go:
    /* Load Core 1 kernel $sp (0x30 MBOX_C0_TO_C1), $gp (0x04 CORE1_BOOT_ARG),
     * and smp_bootstrap entry (0x00 CORE1_BOOT_ADDR) before jumping to Linux. */
    lw      $sp, 0x30($s0)
    lw      $gp, 0x04($s0)
    lw      $t1, 0x00($s0)
    jr      $t1
    nop

boot_hang:
    b       boot_hang
    nop
