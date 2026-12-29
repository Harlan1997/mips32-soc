    .set noreorder
    .set noat
    .section .text, "ax"

    /* Bus-error (DBE) skipper for intentional out-of-range SLVERR accesses (0x0FFF_FE00) */
    .globl r4_gen_skip
r4_gen_skip:
    mfc0  $k1, $13
    srl   $k1, $k1, 31
    mfc0  $k0, $14
    beq   $k1, $zero, 1f
    addiu $k0, $k0, 4
    addiu $k0, $k0, 4
1:
    mtc0  $k0, $14
    nop; nop
    eret
    nop

    .globl r4_cache_hit_wbi_d
r4_cache_hit_wbi_d:
    cache 0x15, 0($a0)
    nop; jr $ra; nop

    .globl r4_ll_word
r4_ll_word:
    ll    $v0, 0($a0)
    jr    $ra
    nop

    .globl r4_sc_word
r4_sc_word:
    move  $v0, $a1
    sc    $v0, 0($a0)
    jr    $ra
    nop

    /* EJTAG Debug Mode handler for Round 4:
     * Toggles CP0 DEPC (24,0) and DESAVE (31,0) 0xFFFFFFFF -> 0x00000000 -> 0xFFFFFFFF
     * while in Debug Mode (DM=1), then restores DEPC+4 and $k0 and executes DERET! */
    .globl r4_ejtag_toggle_handler
r4_ejtag_toggle_handler:
    mfc0  $k1, $24              /* Save real DEPC in $k1 */
    li    $k0, -1
    mtc0  $k0, $24
    mtc0  $k0, $31
    nop; nop
    mfc0  $k0, $24
    mfc0  $k0, $31
    mtc0  $zero, $24
    mtc0  $zero, $31
    nop; nop
    mfc0  $k0, $24
    mfc0  $k0, $31
    li    $k0, -1
    mtc0  $k0, $24
    mtc0  $k0, $31
    nop; nop
    mtc0  $zero, $31
    addiu $k1, $k1, 4
    mtc0  $k1, $24
    nop; nop
    .word 0x4200001F            /* deret */
    nop

    /* Full 31-GPR ($1..$31) 0xFFFFFFFF -> 0x00000000 -> 0xFFFFFFFF -> 0x00000000
     * + Dual-Read-Port (raddr1 & raddr2) Toggle Sweep on BOTH Core 0 & Core 1!
     * Saves all callee-saved & frame GPRs ($s0..$s7, $fp, $gp, $sp, $ra) in
     * per-core uncached SRAM (0xA000_7C00 + cpunum*64). */
    .globl run_full_31gpr_and_cp0_toggle
run_full_31gpr_and_cp0_toggle:
    mfc0  $t0, $15, 1
    andi  $t0, $t0, 1
    sll   $t0, $t0, 6
    lui   $t1, 0xA000
    addu  $t0, $t1, $t0
    sw    $sp, 0x7C00($t0)
    sw    $ra, 0x7C04($t0)
    sw    $gp, 0x7C08($t0)
    sw    $fp, 0x7C0C($t0)
    sw    $s0, 0x7C10($t0)
    sw    $s1, 0x7C14($t0)
    sw    $s2, 0x7C18($t0)
    sw    $s3, 0x7C1C($t0)
    sw    $s4, 0x7C20($t0)
    sw    $s5, 0x7C24($t0)
    sw    $s6, 0x7C28($t0)
    sw    $s7, 0x7C2C($t0)

    /* Pass 1: all 1s across $1..$31 + read every reg on raddr1 & raddr2 */
    li    $1, -1
    move $2,$1;  move $3,$1;  move $4,$1;  move $5,$1;  move $6,$1;  move $7,$1
    move $8,$1;  move $9,$1;  move $10,$1; move $11,$1; move $12,$1; move $13,$1
    move $14,$1; move $15,$1; move $16,$1; move $17,$1; move $18,$1; move $19,$1
    move $20,$1; move $21,$1; move $22,$1; move $23,$1; move $24,$1; move $25,$1
    move $26,$1; move $27,$1; move $28,$1; move $29,$1; move $30,$1; move $31,$1
    addu $0,$1,$1;   addu $0,$2,$2;   addu $0,$3,$3;   addu $0,$4,$4
    addu $0,$5,$5;   addu $0,$6,$6;   addu $0,$7,$7;   addu $0,$8,$8
    addu $0,$9,$9;   addu $0,$10,$10; addu $0,$11,$11; addu $0,$12,$12
    addu $0,$13,$13; addu $0,$14,$14; addu $0,$15,$15; addu $0,$16,$16
    addu $0,$17,$17; addu $0,$18,$18; addu $0,$19,$19; addu $0,$20,$20
    addu $0,$21,$21; addu $0,$22,$22; addu $0,$23,$23; addu $0,$24,$24
    addu $0,$25,$25; addu $0,$26,$26; addu $0,$27,$27; addu $0,$28,$28
    addu $0,$29,$29; addu $0,$30,$30; addu $0,$31,$31

    /* Pass 2: all 0s across $1..$31 + read every reg on raddr1 & raddr2 */
    move $1,$0;  move $2,$0;  move $3,$0;  move $4,$0;  move $5,$0;  move $6,$0;  move $7,$0
    move $8,$0;  move $9,$0;  move $10,$0; move $11,$0; move $12,$0; move $13,$0; move $14,$0
    move $15,$0; move $16,$0; move $17,$0; move $18,$0; move $19,$0; move $20,$0; move $21,$0
    move $22,$0; move $23,$0; move $24,$0; move $25,$0; move $26,$0; move $27,$0; move $28,$0
    move $29,$0; move $30,$0; move $31,$0
    addu $0,$1,$1;   addu $0,$16,$16; addu $0,$31,$31

    /* Pass 3: all 1s -> Pass 4: all 0s across $1..$31 */
    li    $1, -1
    move $2,$1;  move $3,$1;  move $4,$1;  move $5,$1;  move $6,$1;  move $7,$1
    move $8,$1;  move $9,$1;  move $10,$1; move $11,$1; move $12,$1; move $13,$1
    move $14,$1; move $15,$1; move $16,$1; move $17,$1; move $18,$1; move $19,$1
    move $20,$1; move $21,$1; move $22,$1; move $23,$1; move $24,$1; move $25,$1
    move $26,$1; move $27,$1; move $28,$1; move $29,$1; move $30,$1; move $31,$1
    move $1,$0;  move $2,$0;  move $3,$0;  move $4,$0;  move $5,$0;  move $6,$0;  move $7,$0
    move $8,$0;  move $9,$0;  move $10,$0; move $11,$0; move $12,$0; move $13,$0; move $14,$0
    move $15,$0; move $16,$0; move $17,$0; move $18,$0; move $19,$0; move $20,$0; move $21,$0
    move $22,$0; move $23,$0; move $24,$0; move $25,$0; move $26,$0; move $27,$0; move $28,$0
    move $29,$0; move $30,$0; move $31,$0

    /* Restore all callee-saved & frame GPRs ($sp, $ra, $gp, $fp, $s0..$s7) */
    mfc0  $t0, $15, 1
    andi  $t0, $t0, 1
    sll   $t0, $t0, 6
    lui   $t1, 0xA000
    addu  $t0, $t1, $t0
    lw    $sp, 0x7C00($t0)
    lw    $ra, 0x7C04($t0)
    lw    $gp, 0x7C08($t0)
    lw    $fp, 0x7C0C($t0)
    lw    $s0, 0x7C10($t0)
    lw    $s1, 0x7C14($t0)
    lw    $s2, 0x7C18($t0)
    lw    $s3, 0x7C1C($t0)
    lw    $s4, 0x7C20($t0)
    lw    $s5, 0x7C24($t0)
    lw    $s6, 0x7C28($t0)
    lw    $s7, 0x7C2C($t0)

    /* Toggle CP0 32-bit storage registers 0xFFFFFFFF -> 0 -> 0xFFFFFFFF -> 0 */
    li    $t0, -1
    mtc0  $t0, $0, 0;  mtc0 $t0, $2, 0;  mtc0 $t0, $3, 0;  mtc0 $t0, $4, 0
    mtc0  $t0, $4, 2;  mtc0 $t0, $5, 0;  mtc0 $t0, $7, 0;  mtc0 $t0, $9, 0
    mtc0  $t0, $10, 0; mtc0 $t0, $11, 0; mtc0 $t0, $14, 0; mtc0 $t0, $28, 0
    mtc0  $t0, $29, 0; mtc0 $t0, $30, 0
    nop; nop
    mfc0  $t1, $2, 0;  mfc0 $t1, $3, 0;  mfc0 $t1, $4, 2;  mfc0 $t1, $9, 0
    mfc0  $t1, $10, 0; mfc0 $t1, $11, 0; mfc0 $t1, $14, 0; mfc0 $t1, $28, 0
    mfc0  $t1, $29, 0; mfc0 $t1, $30, 0
    mtc0  $zero, $0, 0;  mtc0 $zero, $2, 0;  mtc0 $zero, $3, 0;  mtc0 $zero, $4, 0
    mtc0  $zero, $4, 2;  mtc0 $zero, $5, 0;  mtc0 $zero, $7, 0;  mtc0 $zero, $9, 0
    mtc0  $zero, $10, 0; mtc0 $zero, $11, 0; mtc0 $zero, $14, 0; mtc0 $zero, $28, 0
    mtc0  $zero, $29, 0; mtc0 $zero, $30, 0
    mtc0  $t0, $11, 0   /* Compare = -1 to clear Cause.TI */
    nop; nop

    /* Enter EJTAG Debug Mode once to toggle DEPC & DESAVE 32-bit registers */
    .word 0x7000003F
    nop

    jr    $ra
    nop

    /* Restore 8 wired APB TLB entries 0..7 mapping 0xC000_0000..FFFF -> 0x4000_0000..FFFF */
    .globl r4_restore_apb_tlb
r4_restore_apb_tlb:
    addiu   $t0, $zero, 0
1:
    mtc0    $t0, $0
    nop; nop
    sll     $t1, $t0, 13
    lui     $t2, 0xC000
    addu    $t2, $t2, $t1
    mtc0    $t2, $10
    nop; nop
    sll     $t1, $t0, 7
    lui     $t2, 0x0100
    ori     $t2, $t2, 0x0017
    addu    $t2, $t2, $t1
    mtc0    $t2, $2
    nop; nop
    addiu   $t2, $t2, 0x0040
    mtc0    $t2, $3
    nop; nop
    mtc0    $zero, $5
    nop; nop
    tlbwi
    nop; nop
    addiu   $t0, $t0, 1
    slti    $t1, $t0, 8
    bne     $t1, $zero, 1b
    nop
    addiu   $t0, $zero, 8
    mtc0    $t0, $6
    nop; nop
    jr      $ra
    nop
