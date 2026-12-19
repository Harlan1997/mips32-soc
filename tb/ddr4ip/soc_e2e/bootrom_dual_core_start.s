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
    /* Keep Status.CU0=1 and Status.BEV=1, clear Status.ERL so kseg0 is cached! */
    lui     $t0, 0x1040
    mtc0    $t0, $12
    cp0_wait

    /* Install 8 wired 8-KB-pair TLB entries mapping kseg2 VA 0xC000_0000..0xC000_FFFF
     * to APB PA 0x4000_0000..0x4000_FFFF (C=2 uncached, D=1, V=1, G=1 -> 0x17). */
    addiu   $t0, $zero, 0
1:
    mtc0    $t0, $0                 /* CP0 Index */
    cp0_wait
    sll     $t1, $t0, 13
    lui     $t2, 0xC000
    addu    $t2, $t2, $t1
    mtc0    $t2, $10                /* CP0 EntryHi */
    cp0_wait
    sll     $t1, $t0, 7
    lui     $t2, 0x0100             /* PFN 0x40000 << 6 = 0x0100_0000 */
    ori     $t2, $t2, 0x0017        /* C=2 (uncached), D=1, V=1, G=1 */
    addu    $t2, $t2, $t1
    mtc0    $t2, $2                 /* CP0 EntryLo0 */
    cp0_wait
    addiu   $t2, $t2, 0x0040        /* Next 4KB page: PFN + 1 */
    mtc0    $t2, $3                 /* CP0 EntryLo1 */
    cp0_wait
    mtc0    $zero, $5               /* CP0 PageMask = 4KB */
    cp0_wait
    tlbwi
    cp0_wait
    addiu   $t0, $t0, 1
    slti    $t1, $t0, 8
    bne     $t1, $zero, 1b
    nop

    addiu   $t0, $zero, 8
    mtc0    $t0, $6                 /* CP0 Wired = 8 */
    cp0_wait

    /* Branch on EBase.CPUNum: Core 0 runs main, Core 1 enters spin-table */
    mfc0    $t8, $15, 1
    cp0_wait
    andi    $t8, $t8, 0x03FF
    bne     $t8, $zero, core1_spin_table
    nop

    /* Core 0 stack in writable uncached kseg1 SRAM (PA 0x0000_E000) */
    lui     $sp, 0xA000
    ori     $sp, $sp, 0xE000
    lui     $t9, %hi(core0_main)
    addiu   $t9, $t9, %lo(core0_main)
    jalr    $t9
    nop
2:
    b       2b
    nop

core1_spin_table:
    /* Core 1 stack in writable uncached kseg1 SRAM (PA 0x0000_F000) */
    lui     $sp, 0xA000
    ori     $sp, $sp, 0xF000
    lui     $s0, 0xC000
    ori     $s0, $s0, 0xD800        /* apb_smp_ctrl VA */
core1_poll:
    lw      $t0, 0x08($s0)          /* CORE1_BOOT_CTRL */
    andi    $t0, $t0, 0x0001        /* release */
    bne     $t0, $zero, core1_go
    nop
    addiu   $t1, $zero, 128
3:
    addiu   $t1, $t1, -1
    bne     $t1, $zero, 3b
    nop
    b       core1_poll
    nop
core1_go:
    lw      $a0, 0x04($s0)          /* CORE1_BOOT_ARG */
    lw      $t9, 0x00($s0)          /* CORE1_BOOT_ADDR */
    jalr    $t9
    nop
4:
    b       4b
    nop

    /* BEV=1 TLB Refill Exception Vector (0xBFC0_0200) */
    .section .tlb_refill, "ax"
    .globl _tlb_refill_vec
_tlb_refill_vec:
    lui     $k0, 0xA000
    ori     $k0, $k0, 0xFFFC
    lui     $k1, 0xDEAD
    ori     $k1, $k1, 0x0200
    sw      $k1, 0($k0)
1:  b       1b
    nop

    /* BEV=1 Cache Error Exception Vector (0xBFC0_0300) */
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
    mfc0    $k1, $13                /* CP0 Cause */
    cp0_wait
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
