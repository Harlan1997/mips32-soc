    .set noreorder
    .set noat

    .macro cp0_wait
    nop
    nop
    nop
    nop
    nop
    .endm

    .section .text.init, "ax"
    .globl _start
_start:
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
    mtc0    $t0, $6                 /* Wired = 8 */
    cp0_wait

    /* Branch on EBase.CPUNum */
    mfc0    $t8, $15, 1
    cp0_wait
    andi    $t8, $t8, 0x03FF
    bne     $t8, $zero, core1_spin_table
    nop

    /* Zero per-core exception hook slots in uncached SRAM:
     * 0xA000_DD00 = C0 gen hook, 0xDD04 = C0 tlb hook
     * 0xA000_DD08 = C1 gen hook, 0xDD0C = C1 tlb hook
     * 0xA000_DD10 = C0 ejtag hook, 0xDD14 = C1 ejtag hook */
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

    /* BEV=1 TLB Refill Vector (0xBFC0_0200): calls SRAM hook if non-zero */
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

    /* BEV=1 General Exception Vector (0xBFC0_0380): calls SRAM hook if non-zero */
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

    /* EJTAG Debug Exception Vector (0xBFC0_0480): calls SRAM hook 0xDD10 + 4*cpunum */
    .section .ejtag_debug, "ax"
    .globl _ejtag_debug_vec
_ejtag_debug_vec:
    mtc0    $k0, $31                /* Save $k0 in CP0 DESAVE (31,0) */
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
