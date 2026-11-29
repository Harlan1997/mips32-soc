.set noreorder
.set noat
.section .text
.globl _start

_start:
    b     main
    nop

.org 0x400
main:
    /* 1. Clear Cause & enable Status (CU0=1, IM=0xFF, BEV=0, IE=1 -> 0x1000_FF01) */
    lui   $t0, 0x1000
    ori   $t0, $t0, 0xFF01
    mtc0  $t0, $12, 0
    mtc0  $zero, $13, 0
    nop
    nop
    nop

    /* 2. Sweep writable CP0 registers through 0xFFFFFFFF / 0xAAAA5555 / 0x5555AAAA / 0 */
    lui   $t1, 0xFFFF
    ori   $t1, $t1, 0xFFFF
    mtc0  $t1, $4, 0     /* Context.PTEBase */
    mtc0  $t1, $4, 2     /* UserLocal */
    mtc0  $t1, $7, 0     /* HWREna */
    mtc0  $t1, $12, 1    /* IntCtl */
    mtc0  $t1, $15, 1    /* EBase */
    mtc0  $t1, $16, 0    /* Config.K0 */
    mtc0  $t1, $28, 0    /* TagLo */
    mtc0  $t1, $29, 0    /* TagHi */

    lui   $t1, 0xAAAA
    ori   $t1, $t1, 0x5555
    mtc0  $t1, $4, 0
    mtc0  $t1, $4, 2
    mtc0  $t1, $7, 0
    mtc0  $t1, $12, 1
    mtc0  $t1, $15, 1
    mtc0  $t1, $16, 0
    mtc0  $t1, $28, 0
    mtc0  $t1, $29, 0

    lui   $t1, 0x5555
    ori   $t1, $t1, 0xAAAA
    mtc0  $t1, $4, 0
    mtc0  $t1, $4, 2
    mtc0  $t1, $7, 0
    mtc0  $t1, $12, 1
    mtc0  $t1, $15, 1
    mtc0  $t1, $16, 0
    mtc0  $t1, $28, 0
    mtc0  $t1, $29, 0

    mtc0  $zero, $12, 1
    /* Set EBase = 0x8000_2000 (cleanly separated from 0x0000 and 0x0400) and Config.K0 = 3 */
    lui   $t1, 0x8000
    ori   $t1, $t1, 0x2000
    mtc0  $t1, $15, 1
    addiu $t1, $zero, 3
    mtc0  $t1, $16, 0
    mtc0  $zero, $28, 0
    mtc0  $zero, $29, 0

    /* Enable HWREna[29,3:0] */
    lui   $t1, 0x2000
    ori   $t1, $t1, 0x000F
    mtc0  $t1, $7, 0
    nop
    nop
    nop

    /* 3. Execute RDHWR rd=0,1,2,3,29,4 with rs=0 AND illegal rs=1 (.word) for mips_id_stage B456/C446/452/455 */
    .word 0x7C02003B    /* rdhwr $v0, $0  (rs=0, rd=0) */
    .word 0x7C02083B    /* rdhwr $v0, $1  (rs=0, rd=1) */
    .word 0x7C02103B    /* rdhwr $v0, $2  (rs=0, rd=2) */
    .word 0x7C02183B    /* rdhwr $v0, $3  (rs=0, rd=3) */
    .word 0x7C02E83B    /* rdhwr $v0, $29 (rs=0, rd=29) */
    .word 0x7C02203B    /* rdhwr $v0, $4  (invalid rd=4 -> RI caught by handler) */
    nop
    nop
    .word 0x7C22003B    /* rdhwr with rs=1 -> invalid rs -> C446 '1 0 1 1' */
    nop
    nop

    /* 4. Cached stores/loads + D-cache maintenance + PTW walk (A=0,D=0 L2 PTE) on VA 0x1001_0000 */
    lui   $a0, 0x8001
    lui   $t2, 0xFFFF
    ori   $t2, $t2, 0xFFFF
    lui   $t3, 0xAAAA
    ori   $t3, $t3, 0x5555
    lui   $t4, 0x5555
    ori   $t4, $t4, 0xAAAA
    sw    $t2, 0($a0)
    sw    $t3, 4($a0)
    sw    $t4, 8($a0)
    sw    $zero, 12($a0)
    lw    $t5, 0($a0)
    lw    $t6, 4($a0)

    /* Trigger D-cache maintenance op while fetching continues (Hit_Writeback_Inv_D = 0x15) */
    cache 0x15, 0($a0)
    nop

    /* PTW test: read & write VA 0x1001_0000 (useg, triggers HW PTW if enabled, else direct) */
    lui   $a1, 0x1001
    sw    $t3, 0($a1)
    lw    $t7, 0($a1)

    /* Uncached stores causing staggered AXI writes */
    lui   $a2, 0xA001
    sw    $t2, 0($a2)
    sw    $t3, 4($a2)

    /* WAIT to cover mips_core C[201] ('0 1') and wakeup via external cpu_int */
    wait
    nop
    nop

    /* Toggle $t2/$t3/$t4 back to 0 and signal completion to 0xA000_FFFC */
    move  $t2, $zero
    move  $t3, $zero
    move  $t4, $zero
    lui   $t0, 0xA000
    ori   $t0, $t0, 0xFFFC
    lui   $t1, 0xDEAD
    ori   $t1, $t1, 0xBEEF
    sw    $t1, 0($t0)
done_loop:
    b     done_loop
    nop
