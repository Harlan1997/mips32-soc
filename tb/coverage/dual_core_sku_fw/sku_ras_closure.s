    .set noreorder
    .set noat

    .section .text, "ax"

    /* Copyable CacheErr handler stub installed at uncached PA 0x0000_0100
     * (fetched via 0x8000_0100 while Status.ERL=1, BEV=0, EBase=0x8000_0000).
     * Increments counter at 0xA000_DC80, sets CP0 ErrorEPC ($30) = $t7, and ERETs. */
    .globl ras_cache_err_stub_start
    .globl ras_cache_err_stub_end
ras_cache_err_stub_start:
    lui     $k0, 0xA000
    ori     $k0, $k0, 0xDC80
    lw      $k1, 0($k0)
    addiu   $k1, $k1, 1
    sw      $k1, 0($k0)
    mtc0    $t7, $30
    nop
    nop
    nop
    nop
    eret
    nop
ras_cache_err_stub_end:

    /* Jump to KSEG0 Flash VA ($a0) while QSPI shared arbiter holds S2 Flash > 4096 cycles.
     * Temporarily switches CP0 Status.BEV=0 (preserving CU0/IM) with EBase=0x8000_0000
     * so CacheErr (ExcCode=30) vectors to 0x8000_0100, then restores Status.BEV=1. */
    .globl ras_trigger_icache_timeout_cache_err
ras_trigger_icache_timeout_cache_err:
    addiu   $sp, $sp, -16
    sw      $ra, 0($sp)
    sw      $s0, 4($sp)

    /* Program EBase = 0x8000_0000 */
    lui     $t0, 0x8000
    mtc0    $t0, $15, 1
    nop
    nop
    nop

    /* Save CP0 Status and clear BEV (bit 22) */
    mfc0    $s0, $12
    nop
    lui     $t1, 0x0040
    nor     $t1, $t1, $zero
    and     $t0, $s0, $t1
    mtc0    $t0, $12
    nop
    nop
    nop
    nop

    /* Set $t7 to local resume label and jump to $a0 (8-beat I-Cache refill -> R_SYNTH SLVERR -> CacheErr) */
    lui     $t7, %hi(1f)
    addiu   $t7, $t7, %lo(1f)
    jr      $a0
    nop

1:
    /* Restore original CP0 Status (BEV=1) */
    mtc0    $s0, $12
    nop
    nop
    nop
    nop

    lw      $s0, 4($sp)
    lw      $ra, 0($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop
