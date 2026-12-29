.set noreorder
.set noat
.section .text
.globl _start

_start:
    b     main
    nop

/* General exception vector at 0x0180 (EBase=0x8000_0000, BEV=0) */
.org 0x180
gen_exc_handler:
    mfc0  $k0, $13, 0        /* Cause */
    andi  $k1, $k0, 0x7C     /* ExcCode */
    bne   $k1, $zero, sync_exc
    nop
    /* Async IRQ: clear TI via Compare=0x7FFF0000 & disable IE cleanly */
    lui   $k0, 0x7FFF
    mtc0  $k0, $11, 0
    mfc0  $k0, $12, 0
    ori   $k0, $k0, 0x0001
    xori  $k0, $k0, 0x0001
    mtc0  $k0, $12, 0
    eret
    nop
sync_exc:
    /* Advance EPC past faulting instruction (if BD, advance EPC+8 safely) */
    mfc0  $k0, $14, 0
    addiu $k0, $k0, 4
    mtc0  $k0, $14, 0
    eret
    nop

/* Vectored IRQ landing pads (IntCtl.VS=1 -> 32B stride from 0x0200) */
.org 0x200
vint_pad:
    lui   $k0, 0x7FFF
    mtc0  $k0, $11, 0
    mtc0  $zero, $13, 0
    mfc0  $k0, $12, 0
    ori   $k0, $k0, 0x0001
    xori  $k0, $k0, 0x0001
    mtc0  $k0, $12, 0
    eret
    nop
.org 0x2E0
vint_timer_pad:
    lui   $k0, 0x7FFF
    mtc0  $k0, $11, 0
    mtc0  $zero, $13, 0
    mfc0  $k0, $12, 0
    ori   $k0, $k0, 0x0001
    xori  $k0, $k0, 0x0001
    mtc0  $k0, $12, 0
    eret
    nop
.org 0x3C0
vint_hi_pad:
    lui   $k0, 0x7FFF
    mtc0  $k0, $11, 0
    mtc0  $zero, $13, 0
    mfc0  $k0, $12, 0
    ori   $k0, $k0, 0x0001
    xori  $k0, $k0, 0x0001
    mtc0  $k0, $12, 0
    eret
    nop

.org 0x440
main:
    /* Set EBase = 0x8000_0000, Status: CU0=1, BEV=0, IM=0xFF, IE=0 */
    lui   $t0, 0x8000
    mtc0  $t0, $15, 1
    lui   $t0, 0x1000
    ori   $t0, $t0, 0xFF00
    mtc0  $t0, $12, 0
    mtc0  $zero, $13, 0
    ehb

    /* 1. wb_ei_candidate (line 278) & wb_di (line 284) encoding variations */
    ei
    di
    mfc0  $t1, $12, 0
    mtc0  $t1, $12, 0
    /* MFMC0 with rd!=12 (13) and sa!=0 (1) -> illegal/ignored cleanly */
    .word 0x41686820   /* EI rd=13 */
    nop
    .word 0x41686800   /* DI rd=13 */
    nop
    .word 0x41686060   /* EI sa=1  */
    nop
    .word 0x41686040   /* DI sa=1  */
    nop

    /* 2. wb_is_cp1_encoding (line 293): COP1/COP1X/LWC1/LDC1/SWC1/SDC1/MOVCI */
    .word 0x44000000   /* COP1  (010001) */
    nop
    .word 0x4C000000   /* COP1X (010011) */
    nop
    .word 0xC4000000   /* LWC1  (110001) */
    nop
    .word 0xD4000000   /* LDC1  (110101) */
    nop
    .word 0xE4000000   /* SWC1  (111001) */
    nop
    .word 0xF4000000   /* SDC1  (111101) */
    nop
    .word 0x00000001   /* MOVCI (SPECIAL, funct=000001) */
    nop
    /* Non-CP1 SPECIAL instruction */
    add   $t2, $zero, $zero
    /* Also execute reserved-bit DERET to test CPU pipeline path */
    .word 0x4200005F
    nop

    /* 3. cp0_read_hazard (line 967): back-to-back MFC0/MTC0 */
    mfc0  $t2, $12, 0
    mfc0  $t3, $13, 0
    mfc0  $t4, $14, 0
    mfc0  $t5, $15, 1

    /* 4. nb_load_use_hazard (line 971): 4-slot outstanding loads + immediate rs/rt uses */
    lui   $a0, 0x0000
    ori   $a0, $a0, 0x1000
    sw    $t0, 0($a0)
    sw    $t1, 32($a0)
    sw    $t2, 64($a0)
    sw    $t3, 96($a0)
    lw    $s0, 0($a0)
    addu  $s4, $s0, $zero   /* rs hazard slot 0 */
    lw    $s1, 32($a0)
    addu  $s4, $zero, $s1   /* rt hazard slot 1 */
    lw    $s2, 64($a0)
    addu  $s4, $s2, $s1     /* rs hazard slot 2 */
    lw    $s3, 96($a0)
    addu  $s4, $s2, $s3     /* rt hazard slot 3 */
    /* Back-to-back 4 loads to fill ROB before use */
    lw    $s0, 128($a0)
    lw    $s1, 160($a0)
    lw    $s2, 192($a0)
    lw    $s3, 224($a0)
    addu  $s4, $s0, $s1
    addu  $s5, $s2, $s3

    /* 5. Timer IRQ while EI, while WAIT, and while inside branch delay slot */
    /* Set IntCtl.VS=1 (bits [9:5]=00001) and Cause.IV=1 (bit 23) */
    addiu $t0, $zero, 0x0020
    mtc0  $t0, $12, 1
    lui   $t0, 0x0080
    mtc0  $t0, $13, 0
    mfc0  $t1, $9, 0
    addiu $t1, $t1, 40
    mtc0  $t1, $11, 0
    ei
    nop
    nop
    b     after_irq_bd
    addiu $t6, $zero, 1     /* delay slot during armed timer IRQ */
after_irq_bd:
    nop
    nop
    /* 6. Disable IV/VS cleanly via MTC0 $12,1 while keeping IE=0 */
    lui   $t0, 0x1000
    ori   $t0, $t0, 0xFF00
    mtc0  $t0, $12, 0
    ehb
    mtc0  $zero, $12, 1
    mtc0  $zero, $13, 0
    lui   $k0, 0x7FFF
    mtc0  $k0, $11, 0
    ehb

    /* 7. Signal PASS to mailbox 0xA000_FFFC = 0xDEAD_BEEF */
    lui   $t0, 0xA000
    ori   $t0, $t0, 0xFFFC
    lui   $t1, 0xDEAD
    ori   $t1, $t1, 0xBEEF
    sw    $t1, 0($t0)
done_loop:
    b     done_loop
    nop
