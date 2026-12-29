.set noreorder
.set noat
.section .text
.globl _start

_start:
    /* Identify Core 0 vs Core 1 via EBase.CPUNum (15, 1) */
    mfc0  $t0, $15, 1
    andi  $t0, $t0, 0x3ff
    bne   $t0, $zero, core1_entry
    nop

    /* Core 0: init SRAM DMA src buffer (0xA000_8400) & start flag (0xA000_8040) */
    lui   $s0, 0xA000
    ori   $s0, $s0, 0x8040
    sw    $zero, 0($s0)

    lui   $t1, 0xA000
    ori   $t1, $t1, 0x8400
    lui   $t2, 0xAAAA
    ori   $t2, $t2, 0x5555
    addiu $t3, $zero, 0
init_dma_src:
    sw    $t2, 0($t1)
    addiu $t1, $t1, 4
    addiu $t3, $t3, 1
    sltiu $t4, $t3, 64
    bne   $t4, $zero, init_dma_src
    xori  $t2, $t2, 0xFFFF

    /* DMA base = 0x4000_3000, enable global ctrl */
    lui   $t5, 0x4000
    ori   $t5, $t5, 0x3000
    addiu $t0, $zero, 1
    sw    $t0, 0x100($t5)       /* GLOBAL_CTRL = 1 */

    /* Configure DMA ch0: SRAM 0x0000_8400 -> SRAM 0x0000_8800, 1024B */
    ori   $t0, $zero, 0x8400
    sw    $t0, 0x44($t5)
    ori   $t0, $zero, 0x8800
    sw    $t0, 0x48($t5)
    addiu $t0, $zero, 1024
    sw    $t0, 0x4C($t5)
    addiu $t0, $zero, 9         /* EN | DONE_W1C */
    sw    $t0, 0x40($t5)

    /* Configure DMA ch1: SRAM 0x0000_8400 -> DDR 0x0800_0800, 1024B */
    ori   $t0, $zero, 0x8400
    sw    $t0, 0x84($t5)
    lui   $t0, 0x0800
    ori   $t0, $t0, 0x0800
    sw    $t0, 0x88($t5)
    addiu $t0, $zero, 1024
    sw    $t0, 0x8C($t5)
    addiu $t0, $zero, 9         /* EN | DONE_W1C */
    sw    $t0, 0x80($t5)

    /* Release Core 1 into Phase 1 */
    addiu $t0, $zero, 1
    sw    $t0, 0($s0)

    lui   $s1, 0xA000
    ori   $s1, $s1, 0x8100      /* Core 0 uncached SRAM */
    lui   $s2, 0x0000
    ori   $s2, $s2, 0x8000      /* Shared cached SRAM line */
    lui   $s3, 0xA800
    ori   $s3, $s3, 0x0100      /* Core 0 uncached DDR */
    lui   $s4, 0x4000
    ori   $s4, $s4, 0x2000      /* GPIO data out (safe uncached APB) */
    lui   $t6, 0x5555
    ori   $t6, $t6, 0xAAAA

    /* Phase 1: Core 0 hammers pure uncached stores across SRAM/DDR/APB + re-kicks DMA */
    /*          Core 1 hammers cached + uncached stores to hit c0_p0, c1_p0, mem_p0, mem_p1 */
    addiu $t7, $zero, 260
c0_p1:
    sw    $t6, 0($s1)
    sw    $t6, 0($s3)
    sw    $t6, 4($s1)
    sw    $t6, 0($s4)
    sw    $t6, 32($s1)
    sw    $t6, 32($s3)
    sw    $t6, 0($s2)
    sw    $t6, 36($s1)
    sw    $t6, 4($s3)
    sw    $t6, 32($s2)
    /* Periodically re-kick DMA ch0 & ch1 */
    andi  $t8, $t7, 0x1F
    bne   $t8, $zero, c0_p1_skip_dma
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)
    sw    $t0, 0x80($t5)
c0_p1_skip_dma:
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_p1
    nor   $t6, $t6, $zero

    /* Phase 2: Swept NOP offset + independent slaves (Core0 -> SRAM, Core1 -> DDR/APB) for mem_p0_v */
    /* Also trigger DMA ch0 to DECERR 0x2000_0000 briefly to exercise m2_aw_hs && m2_w_hs (wdrive_new=1) */
    lui   $t0, 0x2000
    sw    $t0, 0x48($t5)
    addiu $t0, $zero, 16
    sw    $t0, 0x4C($t5)
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)
    addiu $s5, $zero, 0
c0_p2_outer:
    addiu $t7, $zero, 48
    addiu $t0, $zero, 9
    sw    $t0, 0x80($t5)
c0_p2_inner:
    sw    $t6, 0($s1)
    sw    $t6, 0($s3)
    sw    $t6, 4($s1)
    sw    $t6, 4($s3)
    sw    $t6, 8($s1)
    sw    $t6, 8($s3)
    sw    $t6, 12($s1)
    sw    $t6, 12($s3)
    /* variable delay */
    move  $t9, $s5
c0_p2_dly:
    beq   $t9, $zero, c0_p2_dly_end
    addiu $t9, $t9, -1
    b     c0_p2_dly
    nop
c0_p2_dly_end:
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_p2_inner
    nor   $t6, $t6, $zero
    addiu $s5, $s5, 1
    sltiu $t4, $s5, 8
    bne   $t4, $zero, c0_p2_outer
    nop

    /* Phase 3: Core 0 keeps cached line hot + triggers DMA continuously for c0_p0/c0_dbl */
    addiu $t0, $zero, 2
    sw    $t0, 0($s0)
    addiu $t7, $zero, 260
c0_p3:
    sw    $t6, 0($s2)
    sw    $t6, 32($s2)
    sw    $t6, 64($s2)
    sw    $t6, 96($s2)
    sw    $t6, 0($s1)
    sw    $t6, 0($s3)
    andi  $t8, $t7, 0x1F
    bne   $t8, $zero, c0_p3_skip_dma
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)
    sw    $t0, 0x80($t5)
c0_p3_skip_dma:
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_p3
    nor   $t6, $t6, $zero

    /* Phase 4: Keep re-kicking DMA while waiting for JTAG bursts in TB to finish */
    addiu $t7, $zero, 2000
c0_p4:
    sw    $t6, 0($s1)
    sw    $t6, 0($s3)
    sw    $t6, 0($s2)
    andi  $t8, $t7, 0x0F
    bne   $t8, $zero, c0_p4_skip_dma
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)
    sw    $t0, 0x80($t5)
c0_p4_skip_dma:
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_p4
    nor   $t6, $t6, $zero

    /* Signal PASS to mailbox 0xA000_FFFC = 0xDEAD_BEEF */
    lui   $t0, 0xA000
    ori   $t0, $t0, 0xFFFC
    lui   $t1, 0xDEAD
    ori   $t1, $t1, 0xBEEF
    sw    $t1, 0($t0)
c0_done:
    b     c0_done
    nop

core1_entry:
    lui   $s0, 0xA000
    ori   $s0, $s0, 0x8040
c1_wait:
    lw    $t0, 0($s0)
    beq   $t0, $zero, c1_wait
    nop
    lui   $s1, 0xA000
    ori   $s1, $s1, 0x8140      /* Core 1 uncached SRAM */
    lui   $s2, 0x0000
    ori   $s2, $s2, 0x8000      /* Shared cached SRAM line */
    lui   $s3, 0xA800
    ori   $s3, $s3, 0x0140      /* Core 1 uncached DDR */
    lui   $t6, 0xFFFF
    ori   $t6, $t6, 0xFFFF

    /* Phase 1: interleaved cached + uncached SRAM/DDR stores */
    addiu $t7, $zero, 300
c1_p1:
    sw    $t6, 0($s1)
    sw    $t6, 0($s3)
    sw    $t6, 0($s2)
    sw    $t6, 32($s1)
    sw    $t6, 32($s3)
    sw    $t6, 32($s2)
    sw    $t6, 4($s1)
    sw    $t6, 4($s3)
    sw    $t6, 64($s2)
    sw    $t6, 96($s2)
    addiu $t7, $t7, -1
    bne   $t7, $zero, c1_p1
    nor   $t6, $t6, $zero

    /* Phase 2: pure uncached SRAM/DDR/APB burst (prime-shifted vs Core0) for mem_p0_v + mem_p1_v */
    lui   $s4, 0x4000
    ori   $s4, $s4, 0x2000
    addiu $t7, $zero, 600
c1_p2:
    sw    $t6, 0($s3)
    sw    $t6, 0($s1)
    sw    $t6, 0($s4)
    nop
    sw    $t6, 4($s3)
    sw    $t6, 4($s1)
    addiu $t7, $t7, -1
    bne   $t7, $zero, c1_p2
    nor   $t6, $t6, $zero

    /* Phase 3: cached bounce + uncached stores forever until sim finishes */
    addiu $t7, $zero, 2200
c1_p3:
    sw    $t6, 0($s2)
    sw    $t6, 0($s1)
    sw    $t6, 32($s2)
    sw    $t6, 0($s3)
    sw    $t6, 64($s2)
    sw    $t6, 4($s1)
    addiu $t7, $t7, -1
    bne   $t7, $zero, c1_p3
    nor   $t6, $t6, $zero
c1_done:
    b     c1_done
    nop
