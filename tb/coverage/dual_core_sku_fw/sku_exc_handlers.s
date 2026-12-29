    .set noreorder
    .set noat

    .section .text, "ax"

    .globl gen_exc_handler_c0
gen_exc_handler_c0:
    mfc0  $k0, $13
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC00
    sw    $k0, 4($k1)
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    /* If TI timer IRQ (Cause[30]=1), clear Compare to stop re-firing */
    mfc0  $k0, $13
    srl   $k0, $k0, 30
    andi  $k0, $k0, 1
    beq   $k0, $zero, 1f
    nop
    li    $k0, -1
    mtc0  $k0, $11
    b     2f
    nop
1:
    mfc0  $k0, $13
    srl   $k0, $k0, 2
    andi  $k0, $k0, 0x1F
    addiu $k1, $zero, 1
    beq   $k0, $k1, 3f
    addiu $k1, $zero, 2
    beq   $k0, $k1, 3f
    addiu $k1, $zero, 3
    beq   $k0, $k1, 3f
    nop
    mfc0  $k0, $14
    addiu $k0, $k0, 4
    mtc0  $k0, $14
    b     2f
    nop
3:
    addiu $k0, $zero, 10
    mtc0  $k0, $0
    lui   $k0, 0x0010
    mtc0  $k0, $10
    addiu $k0, $zero, 0x02D7
    mtc0  $k0, $2
    addiu $k0, $zero, 0x0317
    mtc0  $k0, $3
    mtc0  $zero, $5
    nop
    nop
    tlbwi
    nop
    nop
2:
    nop
    nop
    nop
    eret
    nop

    .globl tlb_refill_handler_c0
tlb_refill_handler_c0:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC10
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    addiu $k0, $zero, 11
    mtc0  $k0, $0
    lui   $k0, 0x0020
    mtc0  $k0, $10
    addiu $k0, $zero, 0x02D7
    mtc0  $k0, $2
    addiu $k0, $zero, 0x0317
    mtc0  $k0, $3
    mtc0  $zero, $5
    nop
    nop
    tlbwi
    nop
    nop
    nop
    eret
    nop

    .globl gen_exc_handler_c1
gen_exc_handler_c1:
    mfc0  $k0, $13
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC08
    sw    $k0, 4($k1)
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    mfc0  $k0, $13
    srl   $k0, $k0, 30
    andi  $k0, $k0, 1
    beq   $k0, $zero, 1f
    nop
    li    $k0, -1
    mtc0  $k0, $11
    b     2f
    nop
1:
    mfc0  $k0, $13
    srl   $k0, $k0, 2
    andi  $k0, $k0, 0x1F
    addiu $k1, $zero, 1
    beq   $k0, $k1, 3f
    addiu $k1, $zero, 2
    beq   $k0, $k1, 3f
    addiu $k1, $zero, 3
    beq   $k0, $k1, 3f
    nop
    mfc0  $k0, $14
    addiu $k0, $k0, 4
    mtc0  $k0, $14
    b     2f
    nop
3:
    addiu $k0, $zero, 10
    mtc0  $k0, $0
    lui   $k0, 0x0010
    mtc0  $k0, $10
    addiu $k0, $zero, 0x02D7
    mtc0  $k0, $2
    addiu $k0, $zero, 0x0317
    mtc0  $k0, $3
    mtc0  $zero, $5
    nop
    nop
    tlbwi
    nop
    nop
2:
    nop
    nop
    nop
    eret
    nop

    .globl tlb_refill_handler_c1
tlb_refill_handler_c1:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC14
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)
    addiu $k0, $zero, 11
    mtc0  $k0, $0
    lui   $k0, 0x0020
    mtc0  $k0, $10
    addiu $k0, $zero, 0x02D7
    mtc0  $k0, $2
    addiu $k0, $zero, 0x0317
    mtc0  $k0, $3
    mtc0  $zero, $5
    nop
    nop
    tlbwi
    nop
    nop
    nop
    eret
    nop
