    .set noreorder
    .set noat
    .section .text, "ax"

    /* Bus-error (IBE=6 / DBE=7) recovery handler for Core 0 (0xA000_DC60) & Core 1 (0xDC64) */
    .globl r2_bus_err_skip_c0
r2_bus_err_skip_c0:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC60
    b     r2_bus_err_common
    nop

    .globl r2_bus_err_skip_c1
r2_bus_err_skip_c1:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC64

r2_bus_err_common:
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    /* If EPC is in 0xB0xx_xxxx (intentional bad instruction fetch), return to $t9! */
    mfc0  $k0, $14
    srl   $k1, $k0, 24
    addiu $k0, $zero, 0x00B0
    beq   $k1, $k0, 1f
    nop
    mfc0  $k1, $13
    srl   $k1, $k1, 31          /* Cause.BD */
    mfc0  $k0, $14
    beq   $k1, $zero, 2f
    addiu $k0, $k0, 4
    addiu $k0, $k0, 4           /* BD=1 -> skip branch + faulting delay slot */
2:
    mtc0  $k0, $14
    nop; nop
    eret
    nop
1:
    mtc0  $t9, $14
    nop; nop
    eret
    nop

    /* Trigger unmapped 0xB000_0000 instruction fetch cleanly (return addr in $t9) */
    .globl trigger_bad_ifetch
trigger_bad_ifetch:
    lui   $t0, 0xB000
    jalr  $t9, $t0
    nop
    jr    $ra
    nop

    /* TagLo / TagHi CP0 accessors */
    .globl cp0_write_taglo
cp0_write_taglo:
    mtc0  $a0, $28, 0
    mtc0  $a0, $29, 0
    nop; nop
    jr    $ra
    nop

    .globl cp0_read_taglo
cp0_read_taglo:
    mfc0  $v0, $28, 0
    mfc0  $v1, $29, 0
    nop; nop
    addu  $v0, $v0, $v1
    jr    $ra
    nop

    /* All 11 MIPS32r2 CACHE maintenance ops */
    .globl cache_idx_inv_i
cache_idx_inv_i:
    cache 0x00, 0($a0)
    nop; jr $ra; nop

    .globl cache_idx_ld_tag_i
cache_idx_ld_tag_i:
    cache 0x04, 0($a0)
    nop; jr $ra; nop

    .globl cache_idx_st_tag_i
cache_idx_st_tag_i:
    cache 0x08, 0($a0)
    nop; jr $ra; nop

    .globl cache_hit_inv_i
cache_hit_inv_i:
    cache 0x10, 0($a0)
    nop; jr $ra; nop

    .globl cache_idx_wbi_d
cache_idx_wbi_d:
    cache 0x01, 0($a0)
    nop; jr $ra; nop

    .globl cache_idx_ld_tag_d
cache_idx_ld_tag_d:
    cache 0x05, 0($a0)
    nop; jr $ra; nop

    .globl cache_idx_st_tag_d
cache_idx_st_tag_d:
    cache 0x09, 0($a0)
    nop; jr $ra; nop

    .globl cache_hit_inv_d
cache_hit_inv_d:
    cache 0x11, 0($a0)
    nop; jr $ra; nop

    .globl cache_hit_wbi_d
cache_hit_wbi_d:
    cache 0x15, 0($a0)
    nop; jr $ra; nop

    .globl cache_hit_wb_d_19
cache_hit_wb_d_19:
    cache 0x19, 0($a0)
    nop; jr $ra; nop

    .globl cache_hit_wb_d_1d
cache_hit_wb_d_1d:
    cache 0x1D, 0($a0)
    nop; jr $ra; nop

    /* Contended LL/SC atomic increment: a0=addr, a1=iters -> returns abort count */
    .globl atomic_llsc_stress
atomic_llsc_stress:
    move  $v0, $zero
1:
    beq   $a1, $zero, 3f
    nop
2:
    ll    $t0, 0($a0)
    addiu $t0, $t0, 1
    sc    $t0, 0($a0)
    bne   $t0, $zero, 4f
    nop
    addiu $v0, $v0, 1
    b     2b
    nop
4:
    sync
    addiu $a1, $a1, -1
    b     1b
    nop
3:
    jr    $ra
    nop

    /* Exhaustive subword & unaligned load/store sweep across byte offsets 0..3:
     * Exercises SB, SH, LB, LBU, LH, LHU, SWL, SWR, LWL, LWR in mips_mem_stage! */
    .globl subword_unaligned_sweep
subword_unaligned_sweep:
    li    $t0, 0x89ABCDEF
    /* SB across offsets 0..3 */
    sb    $t0, 0($a0)
    srl   $t1, $t0, 8
    sb    $t1, 1($a0)
    srl   $t1, $t0, 16
    sb    $t1, 2($a0)
    srl   $t1, $t0, 24
    sb    $t1, 3($a0)

    /* LB & LBU across offsets 0..3 (both sign=0 and sign=1 values) */
    li    $t2, 0x817F827E
    sw    $t2, 4($a0)
    lb    $t3, 4($a0); lbu $t4, 4($a0); xor $v0, $t3, $t4
    lb    $t3, 5($a0); lbu $t4, 5($a0); xor $v0, $v0, $t3; xor $v0, $v0, $t4
    lb    $t3, 6($a0); lbu $t4, 6($a0); xor $v0, $v0, $t3; xor $v0, $v0, $t4
    lb    $t3, 7($a0); lbu $t4, 7($a0); xor $v0, $v0, $t3; xor $v0, $v0, $t4

    /* SH, LH, LHU across halfword offsets 0 & 2 */
    li    $t2, 0x8001
    sh    $t2, 8($a0)
    li    $t2, 0x7FFF
    sh    $t2, 10($a0)
    lh    $t3, 8($a0);  lhu $t4, 8($a0);  xor $v0, $v0, $t3; xor $v0, $v0, $t4
    lh    $t3, 10($a0); lhu $t4, 10($a0); xor $v0, $v0, $t3; xor $v0, $v0, $t4

    /* SWL & SWR across all 4 alignments (0, 1, 2, 3) */
    li    $t0, 0xA55A3CC3
    swl   $t0, 12($a0); swr $t0, 12($a0)
    swl   $t0, 13($a0); swr $t0, 13($a0)
    swl   $t0, 14($a0); swr $t0, 14($a0)
    swl   $t0, 15($a0); swr $t0, 12($a0)
    swl   $t0, 19($a0); swr $t0, 16($a0)

    /* LWL & LWR across all 4 alignments (0, 1, 2, 3) */
    lwl   $t1, 12($a0); lwr $t1, 12($a0); xor $v0, $v0, $t1
    lwl   $t1, 13($a0); lwr $t1, 13($a0); xor $v0, $v0, $t1
    lwl   $t1, 14($a0); lwr $t1, 14($a0); xor $v0, $v0, $t1
    lwl   $t1, 15($a0); lwr $t1, 12($a0); xor $v0, $v0, $t1
    lwl   $t1, 19($a0); lwr $t1, 16($a0); xor $v0, $v0, $t1

    jr    $ra
    nop
