    .set noreorder
    .set noat
    .section .text, "ax"

    /* RI/general exception handler for Core 0 (0xA000_DC30) and Core 1 (0xDC34):
     * If ExcCode == 2 (TLBL) or 3 (TLBS) on APB 0xC000_xxxx after shootdown,
     * branch to apb_shootdown_tlb_recover and retry instruction; otherwise increment
     * GEN_CNT and skip faulting instruction (EPC += 4, or +8 if Cause.BD=1). */
    .globl r1_gen_skip_c0
r1_gen_skip_c0:
    mfc0  $k0, $13
    srl   $k1, $k0, 2
    andi  $k1, $k1, 0x1F
    addiu $k0, $zero, 2
    beq   $k1, $k0, apb_shootdown_tlb_recover
    addiu $k0, $zero, 3
    beq   $k1, $k0, apb_shootdown_tlb_recover
    nop
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC30
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    mfc0  $k0, $14
    addiu $k0, $k0, 4
    mtc0  $k0, $14
    nop
    nop
    eret
    nop

    .globl r1_gen_skip_c1
r1_gen_skip_c1:
    mfc0  $k0, $13
    srl   $k1, $k0, 2
    andi  $k1, $k1, 0x1F
    addiu $k0, $zero, 2
    beq   $k1, $k0, apb_shootdown_tlb_recover
    addiu $k0, $zero, 3
    beq   $k1, $k0, apb_shootdown_tlb_recover
    nop
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC34
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    mfc0  $k0, $14
    addiu $k0, $k0, 4
    mtc0  $k0, $14
    nop
    nop
    eret
    nop

    /* EJTAG Debug Mode handler for Core 0 (counter @ 0xA000_DC38) & Core 1 (@ 0xDC3C):
     * First entry (DBp from SDBBP): test CP0 Debug/DEPC/DESAVE rw, arm SSt=1 (bit 8),
     * advance DEPC (+8 if DBD bit31=1, else +4), DERET -> single-steps 1 inst ->
     * Second entry (DSS=1 bit0): clear SSt=0, DERET! */
    .globl r1_ejtag_handler_c0
r1_ejtag_handler_c0:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC38
    b     r1_ejtag_common
    nop

    .globl r1_ejtag_handler_c1
r1_ejtag_handler_c1:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC3C

r1_ejtag_common:
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    mfc0  $k0, $23              /* CP0 Debug (23,0) */
    andi  $k1, $k0, 0x0001      /* DSS (single-step trap)? */
    bne   $k1, $zero, 1f
    nop
    /* SDBBP entry: check DBD (bit 31) */
    srl   $k1, $k0, 31
    mfc0  $k0, $24              /* CP0 DEPC (24,0) */
    beq   $k1, $zero, 2f
    addiu $k0, $k0, 4
    addiu $k0, $k0, 4           /* DBD=1 -> skip branch + delay-slot SDBBP (+8 total) */
2:
    mtc0  $k0, $24
    /* Arm SSt (bit 8 = 0x100) */
    addiu $k0, $zero, 0x0100
    mtc0  $k0, $23
    mfc0  $k0, $31              /* Restore $k0 from DESAVE */
    nop
    nop
    .word 0x4200001F            /* deret */
    nop
1:
    /* DSS single-step entry: clear SSt=0 and return cleanly */
    mtc0  $zero, $23
    mfc0  $k0, $31
    nop
    nop
    .word 0x4200001F            /* deret */
    nop

    /* Trigger illegal DERET outside Debug Mode, SDBBP, and delay-slot SDBBP */
    .globl run_ejtag_self_test
run_ejtag_self_test:
    /* 1. Illegal DERET outside Debug Mode + DERET reserved-field RI -> skipped by gen_skip */
    .word 0x4200001F
    nop
    .word 0x4200005F
    nop
    /* 2. Direct SDBBP -> enters Debug Mode -> single-steps next addiu -> DSS -> returns */
    .word 0x7000003F            /* sdbbp 0 */
    addiu $v0, $zero, 0x1234
    nop
    /* 3. Delay-slot SDBBP (DBD=1) */
    beq   $zero, $zero, 3f
    .word 0x7000003F
3:
    addiu $v0, $v0, 1
    jr    $ra
    nop

    /* Full GPR Bit-Toggle Sweep ($1..$25, preserving $26/$27/$28/$29/$30/$31) */
    .globl run_gpr_toggle_sweep
run_gpr_toggle_sweep:
    addiu $sp, $sp, -40
    sw    $s0, 0($sp)
    sw    $s1, 4($sp)
    sw    $s2, 8($sp)
    sw    $s3, 12($sp)
    sw    $s4, 16($sp)
    sw    $s5, 20($sp)
    sw    $s6, 24($sp)
    sw    $s7, 28($sp)
    sw    $fp, 32($sp)
    sw    $gp, 36($sp)

    li    $t0, 0xAAAAAAAA
    move  $1,  $t0; move $2,  $t0; move $3,  $t0; move $4,  $t0
    move  $5,  $t0; move $6,  $t0; move $7,  $t0; move $8,  $t0
    move  $9,  $t0; move $10, $t0; move $11, $t0; move $12, $t0
    move  $13, $t0; move $14, $t0; move $15, $t0; move $16, $t0
    move  $17, $t0; move $18, $t0; move $19, $t0; move $20, $t0
    move  $21, $t0; move $22, $t0; move $23, $t0; move $24, $t0
    move  $25, $t0; move $28, $t0; move $30, $t0

    li    $t0, 0x55555555
    move  $1,  $t0; move $2,  $t0; move $3,  $t0; move $4,  $t0
    move  $5,  $t0; move $6,  $t0; move $7,  $t0; move $8,  $t0
    move  $9,  $t0; move $10, $t0; move $11, $t0; move $12, $t0
    move  $13, $t0; move $14, $t0; move $15, $t0; move $16, $t0
    move  $17, $t0; move $18, $t0; move $19, $t0; move $20, $t0
    move  $21, $t0; move $22, $t0; move $23, $t0; move $24, $t0
    move  $25, $t0; move $28, $t0; move $30, $t0

    move  $1,  $zero; move $2,  $zero; move $3,  $zero; move $4,  $zero
    move  $5,  $zero; move $6,  $zero; move $7,  $zero

    lw    $s0, 0($sp)
    lw    $s1, 4($sp)
    lw    $s2, 8($sp)
    lw    $s3, 12($sp)
    lw    $s4, 16($sp)
    lw    $s5, 20($sp)
    lw    $s6, 24($sp)
    lw    $s7, 28($sp)
    lw    $fp, 32($sp)
    lw    $gp, 36($sp)
    addiu $sp, $sp, 40
    jr    $ra
    nop

    /* Restore 8 wired APB TLB entries 0..7 mapping 0xC000_0000..FFFF -> 0x4000_0000..FFFF */
    .globl restore_wired_apb_tlb
restore_wired_apb_tlb:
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

    /* APB wired-TLB refill recovery after hardware TLB shootdown (saves $t0 in uncached SRAM) */
    .globl apb_shootdown_tlb_recover
apb_shootdown_tlb_recover:
    mfc0    $k1, $15, 1
    andi    $k1, $k1, 1
    sll     $k1, $k1, 2
    lui     $k0, 0xA000
    addu    $k1, $k0, $k1
    sw      $t0, 0x7C50($k1)
    addiu   $k0, $zero, 0
2:
    mtc0    $k0, $0
    nop; nop
    sll     $t0, $k0, 13
    lui     $k1, 0xC000
    addu    $k1, $k1, $t0
    mtc0    $k1, $10
    nop; nop
    sll     $t0, $k0, 7
    lui     $k1, 0x0100
    ori     $k1, $k1, 0x0017
    addu    $k1, $k1, $t0
    mtc0    $k1, $2
    nop; nop
    addiu   $k1, $k1, 0x0040
    mtc0    $k1, $3
    nop; nop
    mtc0    $zero, $5
    nop; nop
    tlbwi
    nop; nop
    addiu   $k0, $k0, 1
    slti    $t0, $k0, 8
    bne     $t0, $zero, 2b
    nop
    mfc0    $k1, $15, 1
    andi    $k1, $k1, 1
    sll     $k1, $k1, 2
    lui     $k0, 0xA000
    addu    $k1, $k0, $k1
    lw      $t0, 0x7C50($k1)
    mtc0    $zero, $10
    nop; nop; nop
    eret
    nop
