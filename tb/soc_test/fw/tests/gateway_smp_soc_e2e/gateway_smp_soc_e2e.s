.set noreorder
.set noat
.section .text
.globl _start

/*
 * Full-SoC Dual-Core Gateway E2E Firmware (runs on both Core 0 and Core 1):
 *   1. EBase.CPUNum verification (Core 0 = 0, Core 1 = 1)
 *   2. apb_smp_ctrl (0x4001_0000): bidirectional IPI + Mailbox ping-pong
 *   3. apb_i2c_master (0x4000_D000): CSR config + open-drain NACK probe
 *   4. eth_mac_top (0x4000_E000): AXI4 SG-DMA TX->RMII Loopback->RX + IEEE 802.3 CRC32
 *      reading TX buffer from Boot SRAM 0x0000_8000 and writing RX buffer to 0x0000_8100
 */
_start:
  mfc0  $t8,$15,1            /* EBase */
  andi  $t8,$t8,0x03ff       /* EBase.CPUNum */
  beq   $t8,$zero,core0_main
  nop
  addiu $t9,$zero,1
  bne   $t8,$t9,fail
  nop

/* ---------------- CORE 1 ---------------- */
core1_main:
  lui   $s0,0x4000           /* apb_smp_ctrl base = 0x4000_D800 */
  ori   $s0,$s0,0xD800
c1_wait_ipi:
  lw    $t0,0x28($s0)        /* IPI_C1_STATUS */
  andi  $t0,$t0,0x0001
  beq   $t0,$zero,c1_wait_ipi
  nop

  /* Verify Core 1 received real hardware smp_ipi_irq_c1 on CP0.Cause.IP[3] (bit 11) */
  mfc0  $t3,$13,0            /* CP0 Cause */
  andi  $t3,$t3,0x0800       /* IP[3] = ext_int[1] = smp_ipi_irq_c1 */
  beq   $t3,$zero,fail
  nop

  /* Verify Core 0 -> Core 1 mailbox == 0xCAFE1234 */
  lw    $t1,0x30($s0)        /* MBOX_C0_TO_C1 */
  lui   $t2,0xCAFE
  ori   $t2,$t2,0x1234
  addiu $v1,$zero,1
  bne   $t1,$t2,fail
  nop

  /* Cached MESI M->S intervention from Core 0 + S->M CLEAN_UNIQUE upgrade on 0x0000_8200 */
  lui   $s5,0x0000
  ori   $s5,$s5,0x8200
  lw    $t4,0x00($s5)        /* M->S dirty intervention: must see 0xA5A51111 */
  lui   $t5,0xA5A5
  ori   $t5,$t5,0x1111
  addiu $v1,$zero,7
  bne   $t4,$t5,fail
  nop
  lw    $t4,0x04($s5)        /* must see 0x5A5A2222 */
  lui   $t5,0x5A5A
  ori   $t5,$t5,0x2222
  addiu $v1,$zero,8
  bne   $t4,$t5,fail
  nop
  lw    $t4,0x08($s5)        /* must see 0x33445566 (uncached alias write preserved dirty M line!) */
  lui   $t5,0x3344
  ori   $t5,$t5,0x5566
  addiu $v1,$zero,11
  bne   $t4,$t5,fail
  nop
  lui   $t5,0xC0DE
  ori   $t5,$t5,0x7777
  sw    $t5,0x04($s5)        /* S->M upgrade via SCU CLEAN_UNIQUE (invalidates Core 0) */

  /* Clear Core 1 IPI bit 0, reply 0xBEEF5678 in MBOX_C1_TO_C0, raise Core 0 IPI bit 0 */
  addiu $t0,$zero,1
  sw    $t0,0x24($s0)        /* IPI_C1_CLR */
  lui   $t1,0xBEEF
  ori   $t1,$t1,0x5678
  sw    $t1,0x34($s0)        /* MBOX_C1_TO_C0 */
  sw    $t0,0x10($s0)        /* IPI_C0_SET */

c1_idle:
  b     c1_idle
  nop

/* ---------------- CORE 0 ---------------- */
core0_main:
  /* 1. Write-back cached stores to 0x0000_8200 (M state in Core 0 L1D) + SMP IPI ping-pong */
  lui   $s5,0x0000
  ori   $s5,$s5,0x8200
  lui   $t4,0xA5A5
  ori   $t4,$t4,0x1111
  sw    $t4,0x00($s5)
  lui   $t4,0x5A5A
  ori   $t4,$t4,0x2222
  sw    $t4,0x04($s5)
  /* F2 regression: uncached kseg1 alias write to same 32B line (0xA000_8208) must NOT drop dirty M line */
  lui   $t6,0xA000
  ori   $t6,$t6,0x8208
  lui   $t4,0x3344
  ori   $t4,$t4,0x5566
  sw    $t4,0x00($t6)

  lui   $s0,0x4000
  ori   $s0,$s0,0xD800
  lui   $t1,0xCAFE
  ori   $t1,$t1,0x1234
  sw    $t1,0x30($s0)        /* MBOX_C0_TO_C1 */
  addiu $t0,$zero,1
  sw    $t0,0x20($s0)        /* IPI_C1_SET */

c0_wait_ipi:
  lw    $t0,0x18($s0)        /* IPI_C0_STATUS */
  andi  $t0,$t0,0x0001
  beq   $t0,$zero,c0_wait_ipi
  nop

  lw    $t1,0x34($s0)        /* MBOX_C1_TO_C0 */
  lui   $t2,0xBEEF
  ori   $t2,$t2,0x5678
  addiu $v1,$zero,2
  bne   $t1,$t2,fail
  nop
  addiu $t0,$zero,1
  sw    $t0,0x14($s0)        /* IPI_C0_CLR */

  /* Verify cached M->S dirty intervention back from Core 1 on 0x0000_8200..8204 */
  lw    $t4,0x00($s5)
  lui   $t5,0xA5A5
  ori   $t5,$t5,0x1111
  addiu $v1,$zero,9
  bne   $t4,$t5,fail
  nop
  lw    $t4,0x04($s5)
  lui   $t5,0xC0DE
  ori   $t5,$t5,0x7777
  addiu $v1,$zero,10
  bne   $t4,$t5,fail
  nop

  /* 2. I2C Master (0x4000_D000): configure PRER/CTR + issue STA|STO|WR NACK probe */
  lui   $s1,0x4000
  ori   $s1,$s1,0xD000
  addiu $t0,$zero,2
  sw    $t0,0x00($s1)        /* PRERlo = 2 */
  sw    $zero,0x04($s1)      /* PRERhi = 0 */
  addiu $t0,$zero,0xC0
  sw    $t0,0x08($s1)        /* CTR = EN|IEN */
  addiu $t0,$zero,0xAA
  sw    $t0,0x0C($s1)        /* TXR = 0xAA */
  addiu $t0,$zero,0xD0
  sw    $t0,0x10($s1)        /* CR = STA|STO|WR */

i2c_wait_tip:
  lw    $t1,0x10($s1)        /* SR */
  andi  $t2,$t1,0x0002       /* TIP bit */
  bne   $t2,$zero,i2c_wait_tip
  nop
  andi  $t2,$t1,0x0080       /* RxACK must be 1 (NACK on idle pull-up bus) */
  addiu $v1,$zero,3
  beq   $t2,$zero,fail
  nop
  addiu $t0,$zero,1
  sw    $t0,0x10($s1)        /* IACK */

  /* 3. Ethernet MAC (0x4000_E000): AXI4 SG-DMA TX->Loopback->RX + IEEE 802.3 CRC32 */
  /* Write 16-byte TX payload to uncached Boot SRAM 0xA000_8000 (phys 0x0000_8000) */
  lui   $s2,0xA000
  ori   $s2,$s2,0x8000
  lui   $t0,0x4433
  ori   $t0,$t0,0x2211
  sw    $t0,0x00($s2)
  lui   $t0,0x8877
  ori   $t0,$t0,0x6655
  sw    $t0,0x04($s2)
  lui   $t0,0xCCBB
  ori   $t0,$t0,0xAA99
  sw    $t0,0x08($s2)
  lui   $t0,0x00FF
  ori   $t0,$t0,0xEEDD
  sw    $t0,0x0C($s2)

  /* Clear RX buffer 0xA000_8100..0xA000_810C */
  lui   $s3,0xA000
  ori   $s3,$s3,0x8100
  sw    $zero,0x00($s3)
  sw    $zero,0x04($s3)
  sw    $zero,0x08($s3)
  sw    $zero,0x0C($s3)

  /* Program eth_mac_top CSRs & BDs at 0x4000_E000 */
  lui   $s4,0x4000
  ori   $s4,$s4,0xE000
  addiu $t0,$zero,8
  sw    $t0,0x20($s4)        /* TX_BD_NUM = 8 */
  addiu $t0,$zero,0x0F
  sw    $t0,0x08($s4)        /* INT_MASK = TXB|TXE|RXB|RXE */

  /* RX BD 8 (0x4000_E440): ptr = 0x0000_8100, ctrl = EMPTY|IRQ|WR (0xE000) */
  lui   $t0,0x0000
  ori   $t0,$t0,0x8100
  sw    $t0,0x444($s4)
  ori   $t0,$zero,0xE000
  sw    $t0,0x440($s4)

  /* TX BD 0 (0x4000_E400): ptr = 0x0000_8000, ctrl = {LEN=16, READY|IRQ|WR|CRC=0xE800} */
  ori   $t0,$zero,0x8000
  sw    $t0,0x404($s4)
  lui   $t0,0x0010
  ori   $t0,$t0,0xE800
  sw    $t0,0x400($s4)

  /* Enable MODER = CRCEN(bit13)|LOOPBCK(bit7)|TXEN|RXEN (0x2083) */
  ori   $t0,$zero,0x2083
  sw    $t0,0x00($s4)

eth_wait_txrx:
  lw    $t1,0x04($s4)        /* INT_SOURCE */
  andi  $t2,$t1,0x0005       /* TXB (bit0) | RXB (bit2) */
  addiu $t3,$zero,5
  bne   $t2,$t3,eth_wait_txrx
  nop

  /* Check RX BD 8: LEN == 20 (0x0014) and CRC_ERR (bit 1) == 0 */
  lw    $t1,0x440($s4)
  srl   $t2,$t1,16
  addiu $t3,$zero,20
  addiu $v1,$zero,4
  bne   $t2,$t3,fail
  nop
  andi  $t2,$t1,0x0002
  addiu $v1,$zero,5
  bne   $t2,$zero,fail
  nop

  /* Verify 4-word DMA RX payload at 0xA000_8100 matches TX payload byte-for-byte */
  addiu $v1,$zero,6
  lw    $t0,0x00($s3)
  lui   $t1,0x4433
  ori   $t1,$t1,0x2211
  bne   $t0,$t1,fail
  nop
  lw    $t0,0x04($s3)
  lui   $t1,0x8877
  ori   $t1,$t1,0x6655
  bne   $t0,$t1,fail
  nop
  lw    $t0,0x08($s3)
  lui   $t1,0xCCBB
  ori   $t1,$t1,0xAA99
  bne   $t0,$t1,fail
  nop
  lw    $t0,0x0C($s3)
  lui   $t1,0x00FF
  ori   $t1,$t1,0xEEDD
  bne   $t0,$t1,fail
  nop

  /* All full-SoC dual-core gateway checks PASSED! */
  lui   $t0,0xA000
  ori   $t0,$t0,0xFFFC
  lui   $t1,0xDEAD
  ori   $t1,$t1,0xBEEF
  sw    $t1,0($t0)
done:
  b     done
  nop

fail:
  lui   $t0,0xA000
  ori   $t0,$t0,0xFFFC
  lui   $t1,0xDEAD
  ori   $t1,$t1,0xDE00
  or    $t1,$t1,$v1
  sw    $t1,0($t0)
fail_loop:
  b     fail_loop
  nop
