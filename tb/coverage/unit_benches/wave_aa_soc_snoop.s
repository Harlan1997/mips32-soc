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

    /* === Core 0 === */
    /* 1. Fire IPI TLB shootdowns via 0x4000_A000 (target=0 AND target=1) */
    lui   $a0, 0x4000
    ori   $a0, $a0, 0xA000
    ori   $t1, $zero, 0x0001
    sw    $t1, 0x24($a0)        /* ASID = 1 */
    ori   $t1, $zero, 0x1234
    sw    $t1, 0x28($a0)        /* VPN = 0x1234 */
    ori   $t1, $zero, 0x0001
    sw    $t1, 0x2C($a0)        /* scope = 1 */
    /* target=0, gen=1 */
    ori   $t1, $zero, 0x0100
    sw    $t1, 0x20($a0)
    ori   $t1, $zero, 1
    sw    $t1, 0x30($a0)        /* send */
    nop; nop; nop; nop; nop; nop
    /* target=1, gen=2 */
    ori   $t1, $zero, 0x0201
    sw    $t1, 0x20($a0)
    ori   $t1, $zero, 1
    sw    $t1, 0x30($a0)        /* send */
    nop; nop; nop; nop; nop; nop
    /* clear status */
    ori   $t1, $zero, 0x3F
    sw    $t1, 0x38($a0)

    /* 1b. Walk MMU context TLB invalidate VPN2/ASID via 0x4000_9000..0x4000_901C (shootdown_req is paddr[5:2]==7 -> 0x1C!) */
    lui   $a0, 0x4000
    ori   $a0, $a0, 0x9000
    ori   $t1, $zero, 0x00FF
    sw    $t1, 0x00($a0)
    lui   $t1, 0x000F
    ori   $t1, $t1, 0xFFFF
    sw    $t1, 0x04($a0)
    ori   $t1, $zero, 1
    sw    $t1, 0x1C($a0)
    nop; nop; nop; nop; nop; nop
    sw    $zero, 0x00($a0)
    sw    $zero, 0x04($a0)
    ori   $t1, $zero, 1
    sw    $t1, 0x1C($a0)
    nop; nop; nop; nop; nop; nop

    /* 2. Init DMA src buffer + kick DMA ch0/ch1 */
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
    sltiu $t4, $t3, 32
    bne   $t4, $zero, init_dma_src
    xori  $t2, $t2, 0xFFFF

    lui   $t5, 0x4000
    ori   $t5, $t5, 0x3000
    addiu $t0, $zero, 1
    sw    $t0, 0x100($t5)       /* GLOBAL_CTRL = 1 */
    /* 2b. DMA ch0 reads DDR 0x0800_0400 -> writes DDR 0x0800_0800 (s3 ONLY; leaves s1 APB for c0 & s0 SRAM for c1!) */
    lui   $t0, 0x0800
    ori   $t0, $t0, 0x0400
    sw    $t0, 0x44($t5)
    lui   $t0, 0x0800
    ori   $t0, $t0, 0x0800
    sw    $t0, 0x48($t5)
    addiu $t0, $zero, 1024
    sw    $t0, 0x4C($t5)
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)

    /* Release Core 1 */
    addiu $t0, $zero, 1
    sw    $t0, 0($s0)

    /* 3. Tight phase-swept SRAM uncached + cached store loops */
    lui   $s1, 0xA000
    ori   $s1, $s1, 0x8100      /* Core 0 uncached SRAM (s0) */
    lui   $s2, 0x0000
    ori   $s2, $s2, 0x8000      /* Shared cached line (SCU) */
    lui   $s3, 0x0800
    ori   $s3, $s3, 0x0100      /* Core 0 DDR (s3) */
    lui   $t6, 0x5555
    ori   $t6, $t6, 0xAAAA

    addiu $s5, $zero, 0
c0_outer:
    addiu $t7, $zero, 64
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)
c0_inner:
    sw    $t6, 0($s1)
    sw    $t6, 0($s2)
    sw    $t6, 4($s1)
    sw    $t6, 32($s2)
    sw    $t6, 0($s3)
    move  $t9, $s5
c0_dly:
    beq   $t9, $zero, c0_dly_end
    addiu $t9, $t9, -1
    b     c0_dly
    nop
c0_dly_end:
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_inner
    nor   $t6, $t6, $zero
    addiu $s5, $s5, 1
    sltiu $t4, $s5, 12
    bne   $t4, $zero, c0_outer
    nop

    /* 4. Core 0 writes uncached APB GPIO (s1), Core 1 writes uncached SRAM (s0), DMA ch0 writes DDR (s3) -> 3 disjoint OKAY slaves! */
    lui   $s4, 0x4000
    ori   $s4, $s4, 0x2000
    addiu $t7, $zero, 4000
c0_flood:
    sw    $t6, 0($s4)
    sw    $t6, 0($s4)
    sw    $t6, 0($s4)
    sw    $t6, 0($s4)
    sw    $t6, 0($s4)
    sw    $t6, 0($s4)
    andi  $t4, $t7, 63
    bne   $t4, $zero, c0_flood_next
    nop
    addiu $t0, $zero, 0xFF
    sw    $t0, 0x50($t5)
    lui   $t0, 0x0800
    ori   $t0, $t0, 0x0400
    sw    $t0, 0x44($t5)
    lui   $t0, 0x0800
    ori   $t0, $t0, 0x0800      /* ch0 dst = DDR (s3), disjoint from c0 APB (s1) & c1 uncached SRAM (s0)! */
    sw    $t0, 0x48($t5)
    addiu $t0, $zero, 1024
    sw    $t0, 0x4C($t5)
    addiu $t0, $zero, 9
    sw    $t0, 0x40($t5)
c0_flood_next:
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_flood
    nor   $t6, $t6, $zero

    /* 5. Pure uncached DDR/SRAM mix for c0_scu_inv_snoop && c1_store_eff */
    addiu $t7, $zero, 600
c0_mix:
    sw    $t6, 0($s3)
    sw    $t6, 0($s2)
    sw    $t6, 32($s2)
    sw    $t6, 64($s2)
    sw    $t6, 0($s1)
    addiu $t7, $t7, -1
    bne   $t7, $zero, c0_mix
    nor   $t6, $t6, $zero

    /* 6. Pulse core1_reset_req (0x4000_A03C = 8), wait briefly, clear */
    lui   $a0, 0x4000
    ori   $a0, $a0, 0xA000
    addiu $t1, $zero, 8
    sw    $t1, 0x3C($a0)
    nop; nop; nop; nop; nop; nop; nop; nop
    sw    $zero, 0x3C($a0)
    nop; nop; nop; nop

    /* 7. Signal core0 done before arming WDT reset */
    lui   $t0, 0xA000
    ori   $t0, $t0, 0xFFFC
    lui   $t1, 0xDEAD
    ori   $t1, $t1, 0xBEEF
    sw    $t1, 0($t0)

    /* Wait for Core 1 IPI shootdowns + signal (0xA000_8044 != 0) */
    lui   $s6, 0xA000
    ori   $s6, $s6, 0x8044
    addiu $t7, $zero, 400
wait_c1:
    lw    $t1, 0($s6)
    bne   $t1, $zero, arm_wdt
    addiu $t7, $t7, -1
    bne   $t7, $zero, wait_c1
    nop

arm_wdt:
    /* Arm APB WDT (0x4000_7000) to expire in 8 cycles and pulse wdt_reset */
    lui   $t0, 0x4000
    ori   $t0, $t0, 0x7000
    addiu $t1, $zero, 8
    sw    $t1, 0x04($t0)        /* LOAD = 8 */
    addiu $t1, $zero, 1
    sw    $t1, 0x00($t0)        /* CTRL.EN = 1 */
c0_spin:
    b     c0_spin
    nop

core1_entry:
    lui   $s0, 0xA000
    ori   $s0, $s0, 0x8040
c1_wait:
    lw    $t0, 0($s0)
    beq   $t0, $zero, c1_wait
    nop

    /* Core 1: Fire IPI TLB shootdowns via 0x4000_B000 (target=0 AND target=1) */
    lui   $a0, 0x4000
    ori   $a0, $a0, 0xB000
    ori   $t1, $zero, 0x0002
    sw    $t1, 0x24($a0)
    ori   $t1, $zero, 0x5678
    sw    $t1, 0x28($a0)
    ori   $t1, $zero, 0x0002
    sw    $t1, 0x2C($a0)
    /* target=0, gen=3, VPN=0xFFFFF (toggle all vpn2 bits 1) */
    lui   $t1, 0x000F
    ori   $t1, $t1, 0xFFFF
    sw    $t1, 0x28($a0)
    ori   $t1, $zero, 0x0300
    sw    $t1, 0x20($a0)
    ori   $t1, $zero, 1
    sw    $t1, 0x30($a0)
    nop; nop; nop; nop; nop; nop
    /* target=1, gen=4, VPN=0x00000 (toggle all vpn2 bits 0) */
    sw    $zero, 0x28($a0)
    ori   $t1, $zero, 0x0401
    sw    $t1, 0x20($a0)
    ori   $t1, $zero, 1
    sw    $t1, 0x30($a0)
    nop; nop; nop; nop; nop; nop
    ori   $t1, $zero, 0x3F
    sw    $t1, 0x38($a0)

    lui   $s1, 0xA000
    ori   $s1, $s1, 0x8140      /* Core 1 uncached SRAM */
    lui   $s2, 0x0000
    ori   $s2, $s2, 0x8000      /* Shared cached line */
    lui   $s3, 0x0800
    ori   $s3, $s3, 0x0140      /* Core 1 DDR */
    lui   $s4, 0x4000
    ori   $s4, $s4, 0x2000      /* APB GPIO out */
    lui   $t6, 0xFFFF
    ori   $t6, $t6, 0xFFFF

    /* Phase 1: Pure UNCACHED SRAM flood (0xA000_8140 = s0, disjoint from c0 APB s1 & DMA DDR s3 -> coh_store_valid every store!) */
    addiu $t7, $zero, 4500
c1_flood:
    sw    $t6, 0($s1)
    sw    $t6, 4($s1)
    sw    $t6, 8($s1)
    sw    $t6, 12($s1)
    sw    $t6, 16($s1)
    sw    $t6, 20($s1)
    addiu $t7, $t7, -1
    bne   $t7, $zero, c1_flood
    nor   $t6, $t6, $zero

    /* Phase 2: Interleaved cached + uncached SRAM/DDR */
    addiu $t7, $zero, 700
c1_mix:
    sw    $t6, 0($s1)
    sw    $t6, 0($s2)
    sw    $t6, 32($s2)
    sw    $t6, 64($s2)
    sw    $t6, 0($s3)
    addiu $t7, $t7, -1
    bne   $t7, $zero, c1_mix
    nor   $t6, $t6, $zero

    lui   $s6, 0xA000
    ori   $s6, $s6, 0x8044
    addiu $t1, $zero, 1
    sw    $t1, 0($s6)
c1_done:
    b     c1_done
    nop
