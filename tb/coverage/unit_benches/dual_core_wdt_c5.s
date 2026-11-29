.set noreorder
.set noat
.section .text
.globl _start

_start:
  /* Distinguish Core 0 vs Core 1 immediately using RDHWR $t0, $0 (CPUNum) with Status.CU0=1 */
  lui   $t0, 0x1000
  mtc0  $t0, $12, 0
  nop
  nop
  .word 0x7C08003B    /* rdhwr $t0, $0 -> 0 on Core 0, 1 on Core 1 */
  bne   $t0, $zero, core1_loop
  nop

  /* Check WDT STATUS (0x4000_7010): on reboot after wdt_reset, bit0 == 1 */
  lui   $t6, 0x4000
  ori   $t6, $t6, 0x7000
  lw    $t1, 0x10($t6)
  andi  $t2, $t1, 0x1
  bne   $t2, $zero, after_wdt_reboot
  nop

  /* 1. Trigger fast 1-byte APB QSPI cmd at 0x4000_5000 (div=0, len=1) for spi_cs_n=0 activity */
  lui   $t5, 0x4000
  ori   $t5, $t5, 0x5000
  addiu $t0, $zero, 1
  sw    $t0, 0x20($t5)   /* ctrl=1 (0x000) */
  sw    $zero, 0x28($t5) /* clk_div=0 (0x008) */
  addiu $t0, $zero, 0x05
  sw    $t0, 0x40($t5)   /* cmd=0x05 (0x020) */
  addiu $t0, $zero, 1
  sw    $t0, 0x128($t5)  /* len=1 (0x108) */
  addiu $t0, $zero, 0xAA
  sw    $t0, 0x130($t5)  /* tx_fifo (0x110) */
  sw    $t0, 0x120($t5)  /* trigger (0x100) */
  addiu $t3, $zero, 40
qspi_wait:
  addiu $t3, $t3, -1
  bne   $t3, $zero, qspi_wait
  nop

  /* 2. Assert core1_reset_req=1 (0x4000_B03C=8) and fire IPI target=1 while core1 resetting! */
  lui   $t7, 0x4000
  ori   $t7, $t7, 0xB000
  addiu $t0, $zero, 8
  sw    $t0, 0x3C($t7)
  lui   $t6, 0x4000
  ori   $t6, $t6, 0xA000
  ori   $t0, $zero, 0x0601
  sw    $t0, 0x20($t6)
  addiu $t0, $zero, 1
  sw    $t0, 0x30($t6) /* ipi_invalidate_valid=1, target=1 while core1_tlb_inv_applied==0 */
  addiu $t3, $zero, 8
reset_hold:
  addiu $t3, $t3, -1
  bne   $t3, $zero, reset_hold
  nop
  /* Release core1_reset_req so Core 1 wakes up and ACKs */
  sw    $zero, 0x3C($t7)
  addiu $t3, $zero, 40
wait_ipi_done:
  lw    $t1, 0x34($t6)
  addiu $t3, $t3, -1
  bne   $t3, $zero, wait_ipi_done
  nop
  sw    $t1, 0x38($t6)

  /* 3. Trigger WDT reset at 0x4000_7000: LOAD=4, CTRL=1 -> hits mips_soc_impl L540 ('1 0') */
  lui   $t6, 0x4000
  ori   $t6, $t6, 0x7000
  addiu $t0, $zero, 4
  sw    $t0, 0x04($t6)
  addiu $t0, $zero, 1
  sw    $t0, 0x00($t6)
wdt_spin:
  b     wdt_spin
  nop

after_wdt_reboot:
  /* Clear expired bit and signal PASS at 0xA000_FFFC */
  sw    $t1, 0x10($t6)
  lui   $t0, 0xA000
  ori   $t0, $t0, 0xFFFC
  lui   $t1, 0xDEAD
  ori   $t1, $t1, 0xBEEF
  sw    $t1, 0($t0)
core1_loop:
  b     core1_loop
  nop
