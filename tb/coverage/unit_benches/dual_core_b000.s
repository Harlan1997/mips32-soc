.set noreorder
.set noat
.section .text
.globl _start

_start:
  /* Core 1 spins quietly while Core 0 orchestrates dual-core B000 + APB slot sweeps */
  mfc0  $t0,$15,1
  andi  $t0,$t0,0x3ff
  bne   $t0,$zero,core1_idle
  nop

  /* 1. Exercise IPI core1 mailbox (0x4000_B000) targeting core 0 then core 1 */
  lui   $t7,0x4000
  ori   $t7,$t7,0xB000

  /* target=0, generation=1 */
  lui   $t0,0x0000
  ori   $t0,$t0,0x0100
  sw    $t0,0x20($t7)
  addiu $t0,$zero,2
  sw    $t0,0x24($t7)
  lui   $t0,0x0002
  ori   $t0,$t0,0x3456
  sw    $t0,0x28($t7)
  sw    $zero,0x2c($t7)
  addiu $t0,$zero,1
  sw    $t0,0x30($t7)
poll_b0:
  lw    $t1,0x34($t7)
  andi  $t2,$t1,0x0004
  beq   $t2,$zero,poll_b0
  nop
  sw    $t1,0x38($t7)

  /* target=1, generation=2 (hits ipi_core1_core1_invalidate & mips_soc_impl:L702!) */
  lui   $t0,0x0000
  ori   $t0,$t0,0x0201
  sw    $t0,0x20($t7)
  addiu $t0,$zero,3
  sw    $t0,0x24($t7)
  lui   $t0,0x0003
  ori   $t0,$t0,0x4567
  sw    $t0,0x28($t7)
  sw    $zero,0x2c($t7)
  addiu $t0,$zero,1
  sw    $t0,0x30($t7)
poll_b1:
  lw    $t1,0x34($t7)
  andi  $t2,$t1,0x0004
  beq   $t2,$zero,poll_b1
  nop
  sw    $t1,0x38($t7)

  /* 2. Also execute core0 IPI mailbox (0x4000_A000) target=1, target=0, and core1 reset to satisfy tb_mips_soc dual-core monitors */
  lui   $t7,0x4000
  ori   $t7,$t7,0xA000
  ori   $t0,$zero,0x0101
  sw    $t0,0x20($t7)
  addiu $t0,$zero,1
  sw    $t0,0x24($t7)
  lui   $t0,0x0001
  ori   $t0,$t0,0x2345
  sw    $t0,0x28($t7)
  sw    $zero,0x2c($t7)
  addiu $t0,$zero,1
  sw    $t0,0x30($t7)
poll_a1:
  lw    $t1,0x34($t7)
  andi  $t2,$t1,0x0004
  beq   $t2,$zero,poll_a1
  nop
  sw    $t1,0x38($t7)

  ori   $t0,$zero,0x0200
  sw    $t0,0x20($t7)
  addiu $t0,$zero,1
  sw    $t0,0x30($t7)
poll_a0:
  lw    $t1,0x34($t7)
  andi  $t2,$t1,0x0004
  beq   $t2,$zero,poll_a0
  nop
  sw    $t1,0x38($t7)
  /* 3. Signal PASS to mailbox cleanly */
  lui   $t0,0xA000
  ori   $t0,$t0,0xFFFC
  lui   $t1,0xDEAD
  ori   $t1,$t1,0xBEEF
  sw    $t1,0($t0)
core1_idle:
  b     core1_idle
  nop
