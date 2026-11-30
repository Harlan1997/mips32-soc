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
    /* Spin on apb_smp_ctrl.CORE1_CTRL (0x4000_D808) bit 0 (core1_release) */
    lui     $s0, 0x4000
    ori     $s0, $s0, 0xD800
core1_wait:
    lw      $t0, 0x08($s0)
    andi    $t0, $t0, 0x0001
    beq     $t0, $zero, core1_wait
    nop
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
