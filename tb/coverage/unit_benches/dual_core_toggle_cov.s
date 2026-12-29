.set noreorder
.set noat
.section .text
.globl _start

_start:
  /* Identify Core 0 vs Core 1 via CP0 EBase.CPUNum (15, 1) */
  mfc0  $t0, $15, 1
  andi  $t0, $t0, 0x3ff
  bne   $t0, $zero, core1_entry
  nop

  /* =========================================================================
   * Core 0: CP0 walking-1/0, cacheable 32B line bounces with Core 1,
   *         IPI TLB shootdowns with alternating VPN2/ASID, and mailbox PASS.
   * ========================================================================= */
  /* CP0 walking-1/0 (EBase, ErrorEPC, EPC, Compare, EntryHi, EntryLo0/1, PageMask, TagLo, TagHi) */
  lui   $t1, 0xAAAA
  ori   $t1, $t1, 0x5555
  lui   $t2, 0x5555
  ori   $t2, $t2, 0xAAAA
  lui   $t3, 0xFFFF
  ori   $t3, $t3, 0xFFFF
  /* Keep BEV=0 / IE=0 / EXL=0 safe while toggling high bits of EPC/ErrorEPC/Compare/EBase/EntryHi */
  mtc0  $t1, $30, 0   /* ErrorEPC */
  mtc0  $t2, $30, 0
  mtc0  $t3, $30, 0
  mtc0  $zero, $30, 0
  mtc0  $t1, $14, 0   /* EPC */
  mtc0  $t2, $14, 0
  mtc0  $t3, $14, 0
  mtc0  $zero, $14, 0
  mtc0  $t1, $11, 0   /* Compare */
  mtc0  $t2, $11, 0
  mtc0  $t3, $11, 0
  mtc0  $zero, $11, 0
  mtc0  $t1, $15, 1   /* EBase (only [29:12] writable) */
  mtc0  $t2, $15, 1
  lui   $t4, 0x8000
  mtc0  $t4, $15, 1
  mtc0  $t1, $10, 0   /* EntryHi */
  mtc0  $t2, $10, 0
  mtc0  $t3, $10, 0
  mtc0  $zero, $10, 0
  mtc0  $t1, $2, 0    /* EntryLo0 */
  mtc0  $t2, $2, 0
  mtc0  $t3, $2, 0
  mtc0  $zero, $2, 0
  mtc0  $t1, $3, 0    /* EntryLo1 */
  mtc0  $t2, $3, 0
  mtc0  $t3, $3, 0
  mtc0  $zero, $3, 0
  mtc0  $t1, $5, 0    /* PageMask */
  mtc0  $t2, $5, 0
  mtc0  $zero, $5, 0
  mtc0  $t1, $28, 0   /* TagLo */
  mtc0  $t2, $28, 0
  mtc0  $t3, $28, 0
  mtc0  $zero, $28, 0
  mtc0  $t1, $29, 0   /* TagHi */
  mtc0  $t2, $29, 0
  mtc0  $zero, $29, 0

  /* Release Core 1 via IPI/SMP mailbox */
  lui   $s0, 0x0000
  ori   $s0, $s0, 0x8000   /* cached 32B line 0 in S0 SRAM (physical compat mode) */
  lui   $s1, 0xA000
  ori   $s1, $s1, 0x8040   /* uncached SRAM alias handshake flag */
  sw    $zero, 0($s1)

  /* Fill 4 cacheable 32B lines with 0x0, 0xFFFF_FFFF, 0xAAAA_5555, 0x5555_AAAA */
  addiu $t5, $zero, 0
line_fill_c0:
  sltiu $t6, $t5, 4
  beq   $t6, $zero, line_fill_done
  nop
  sll   $t6, $t5, 5
  addu  $t7, $s0, $t6
  /* select pattern */
  addiu $t8, $zero, 0
  beq   $t5, $zero, pat_ready
  nop
  addiu $t8, $zero, 1
  beq   $t5, $t8, use_all1
  nop
  addiu $t8, $zero, 2
  beq   $t5, $t8, use_aa55
  nop
  addiu $t9, $t2, 0
  b     pat_store
  nop
use_all1:
  addiu $t9, $t3, 0
  b     pat_store
  nop
use_aa55:
  addiu $t9, $t1, 0
  b     pat_store
  nop
pat_ready:
  addiu $t9, $zero, 0
pat_store:
  sw    $t9, 0($t7)
  sw    $t9, 4($t7)
  sw    $t9, 8($t7)
  sw    $t9, 12($t7)
  sw    $t9, 16($t7)
  sw    $t9, 20($t7)
  sw    $t9, 24($t7)
  sw    $t9, 28($t7)
  addiu $t5, $t5, 1
  b     line_fill_c0
  nop
line_fill_done:
  /* Notify Core 1 (phase 1): Core 1 reads all 4 dirty lines from Core 0 via SCU snoop */
  addiu $t0, $zero, 1
  sw    $t0, 0($s1)
wait_c1_p2:
  lw    $t0, 0($s1)
  addiu $t6, $zero, 2
  bne   $t0, $t6, wait_c1_p2
  nop
  /* Core 0 reads back Core 1's inverted dirty lines (hits c1_scu_snp_resp_data & c0_scu_resp_data!) */
  addiu $t5, $zero, 0
read_back_c0:
  sltiu $t6, $t5, 4
  beq   $t6, $zero, read_back_done
  nop
  sll   $t6, $t5, 5
  addu  $t7, $s0, $t6
  lw    $t8, 0($t7)
  lw    $t8, 4($t7)
  lw    $t8, 8($t7)
  lw    $t8, 12($t7)
  lw    $t8, 16($t7)
  lw    $t8, 20($t7)
  lw    $t8, 24($t7)
  lw    $t8, 28($t7)
  /* Upgrade shared -> modified and writeback-invalidate */
  sw    $t3, 0($t7)
  cache 0x15, 0($t7)
  addiu $t5, $t5, 1
  b     read_back_c0
  nop
read_back_done:

  /* IPI TLB shootdown walking-1/0 on both 0x4000_A000 and 0x4000_B000 */
  lui   $t7, 0x4000
  ori   $t7, $t7, 0xA000
  /* pattern 1: VPN=0x0007_FFFF, ASID=0xFF, target=1 */
  ori   $t0, $zero, 0x0101
  sw    $t0, 0x20($t7)
  addiu $t0, $zero, 3
  sw    $t0, 0x24($t7)
  lui   $t0, 0x0007
  ori   $t0, $t0, 0xFFFF
  sw    $t0, 0x28($t7)
  ori   $t0, $zero, 0x00FF
  sw    $t0, 0x2C($t7)
  addiu $t0, $zero, 1
  sw    $t0, 0x30($t7)
p_a1:
  lw    $t6, 0x34($t7)
  andi  $t8, $t6, 4
  beq   $t8, $zero, p_a1
  nop
  sw    $t6, 0x38($t7)

  /* pattern 2: VPN=0x0000_0000, ASID=0x00, target=0 */
  ori   $t0, $zero, 0x0200
  sw    $t0, 0x20($t7)
  sw    $zero, 0x28($t7)
  sw    $zero, 0x2C($t7)
  addiu $t0, $zero, 1
  sw    $t0, 0x30($t7)
p_a2:
  lw    $t6, 0x34($t7)
  andi  $t8, $t6, 4
  beq   $t8, $zero, p_a2
  nop
  sw    $t6, 0x38($t7)

  lui   $t7, 0x4000
  ori   $t7, $t7, 0xB000
  ori   $t0, $zero, 0x0301
  sw    $t0, 0x20($t7)
  addiu $t0, $zero, 3
  sw    $t0, 0x24($t7)
  lui   $t0, 0x0005
  ori   $t0, $t0, 0x5555
  sw    $t0, 0x28($t7)
  ori   $t0, $zero, 0x00AA
  sw    $t0, 0x2C($t7)
  addiu $t0, $zero, 1
  sw    $t0, 0x30($t7)
p_b1:
  lw    $t6, 0x34($t7)
  andi  $t8, $t6, 4
  beq   $t8, $zero, p_b1
  nop
  sw    $t6, 0x38($t7)

  ori   $t0, $zero, 0x0400
  sw    $t0, 0x20($t7)
  lui   $t0, 0x0002
  ori   $t0, $t0, 0xAAAA
  sw    $t0, 0x28($t7)
  ori   $t0, $zero, 0x0055
  sw    $t0, 0x2C($t7)
  addiu $t0, $zero, 1
  sw    $t0, 0x30($t7)
p_b2:
  lw    $t6, 0x34($t7)
  andi  $t8, $t6, 4
  beq   $t8, $zero, p_b2
  nop
  sw    $t6, 0x38($t7)

  /* 5-way capacity eviction on set 0 (stride 0x800) with ALL-1 then ALL-0 to force SCU_WB_REQ on Core 0 */
  lui   $s2, 0x0000
  ori   $s2, $s2, 0x4000
  addiu $t5, $zero, 0
evict1_c0:
  sltiu $t6, $t5, 5
  beq   $t6, $zero, evict1_c0_done
  nop
  sll   $t6, $t5, 11
  addu  $t7, $s2, $t6
  sw    $t3, 0($t7)
  sw    $t3, 4($t7)
  sw    $t3, 8($t7)
  sw    $t3, 12($t7)
  sw    $t3, 16($t7)
  sw    $t3, 20($t7)
  sw    $t3, 24($t7)
  sw    $t3, 28($t7)
  addiu $t5, $t5, 1
  b     evict1_c0
  nop
evict1_c0_done:
  addiu $t5, $zero, 5
evict0_c0:
  sltiu $t6, $t5, 10
  beq   $t6, $zero, evict0_c0_done
  nop
  sll   $t6, $t5, 11
  addu  $t7, $s2, $t6
  sw    $zero, 0($t7)
  sw    $zero, 4($t7)
  sw    $zero, 8($t7)
  sw    $zero, 12($t7)
  sw    $zero, 16($t7)
  sw    $zero, 20($t7)
  sw    $zero, 24($t7)
  sw    $zero, 28($t7)
  addiu $t5, $t5, 1
  b     evict0_c0
  nop
evict0_c0_done:

  /* eFuse TRIM + ROOT_KEY0..3 toggle (0x4000_680C..0x4000_681C) */
  lui   $t7, 0x4000
  ori   $t7, $t7, 0x6800
  sw    $t3, 0x0C($t7)
  sw    $t3, 0x10($t7)
  sw    $t3, 0x14($t7)
  sw    $t3, 0x18($t7)
  sw    $t3, 0x1C($t7)
  lw    $t6, 0x0C($t7)
  lw    $t6, 0x10($t7)
  lw    $t6, 0x14($t7)
  lw    $t6, 0x18($t7)
  lw    $t6, 0x1C($t7)

  /* DDR4 + SRAM + uncached data toggle sweep */
  lui   $t7, 0x0800
  sw    $t3, 0($t7)
  sw    $zero, 4($t7)
  sw    $t1, 8($t7)
  sw    $t2, 12($t7)
  lw    $t6, 0($t7)
  lw    $t6, 4($t7)
  lw    $t6, 8($t7)
  lw    $t6, 12($t7)
  lui   $t7, 0x08FF
  ori   $t7, $t7, 0xFFE0
  sw    $t3, 0($t7)
  sw    $zero, 4($t7)
  lw    $t6, 0($t7)
  lw    $t6, 4($t7)

  /* Signal PASS to mailbox */
  lui   $t0, 0xA000
  ori   $t0, $t0, 0xFFFC
  lui   $t1, 0xDEAD
  ori   $t1, $t1, 0xBEEF
  sw    $t1, 0($t0)
c0_halt:
  b     c0_halt
  nop

core1_entry:
  lui   $s0, 0x0000
  ori   $s0, $s0, 0x8000
  lui   $s1, 0xA000
  ori   $s1, $s1, 0x8040
wait_c0_p1:
  lw    $t0, 0($s1)
  addiu $t6, $zero, 1
  bne   $t0, $t6, wait_c0_p1
  nop
  /* Core 1 reads all 4 lines (pulls dirty lines from Core 0 -> c0_scu_snp_resp_data & c1_scu_resp_data!) */
  lui   $t1, 0xAAAA
  ori   $t1, $t1, 0x5555
  lui   $t2, 0x5555
  ori   $t2, $t2, 0xAAAA
  lui   $t3, 0xFFFF
  ori   $t3, $t3, 0xFFFF
  addiu $t5, $zero, 0
c1_rw_loop:
  sltiu $t6, $t5, 4
  beq   $t6, $zero, c1_done
  nop
  sll   $t6, $t5, 5
  addu  $t7, $s0, $t6
  lw    $t8, 0($t7)
  lw    $t8, 4($t7)
  lw    $t8, 8($t7)
  lw    $t8, 12($t7)
  lw    $t8, 16($t7)
  lw    $t8, 20($t7)
  lw    $t8, 24($t7)
  lw    $t8, 28($t7)
  /* Invert all 8 words and write back (dirty M in Core 1!) */
  nor   $t8, $t8, $zero
  sw    $t8, 0($t7)
  sw    $t8, 4($t7)
  sw    $t8, 8($t7)
  sw    $t8, 12($t7)
  sw    $t8, 16($t7)
  sw    $t8, 20($t7)
  sw    $t8, 24($t7)
  sw    $t8, 28($t7)
  addiu $t5, $t5, 1
  b     c1_rw_loop
  nop
c1_done:
  /* 5-way capacity eviction on set 0x20 (0x0000_C000, stride 0x800) with ALL-1 then ALL-0 to force SCU_WB_REQ on Core 1 */
  lui   $s2, 0x0000
  ori   $s2, $s2, 0xC000
  addiu $t5, $zero, 0
evict1_c1:
  sltiu $t6, $t5, 5
  beq   $t6, $zero, evict1_c1_done
  nop
  sll   $t6, $t5, 11
  addu  $t7, $s2, $t6
  sw    $t3, 0($t7)
  sw    $t3, 4($t7)
  sw    $t3, 8($t7)
  sw    $t3, 12($t7)
  sw    $t3, 16($t7)
  sw    $t3, 20($t7)
  sw    $t3, 24($t7)
  sw    $t3, 28($t7)
  addiu $t5, $t5, 1
  b     evict1_c1
  nop
evict1_c1_done:
  addiu $t5, $zero, 5
evict0_c1:
  sltiu $t6, $t5, 10
  beq   $t6, $zero, evict0_c1_done
  nop
  sll   $t6, $t5, 11
  addu  $t7, $s2, $t6
  sw    $zero, 0($t7)
  sw    $zero, 4($t7)
  sw    $zero, 8($t7)
  sw    $zero, 12($t7)
  sw    $zero, 16($t7)
  sw    $zero, 20($t7)
  sw    $zero, 24($t7)
  sw    $zero, 28($t7)
  addiu $t5, $t5, 1
  b     evict0_c1
  nop
evict0_c1_done:
  addiu $t0, $zero, 2
  sw    $t0, 0($s1)
c1_halt:
  b     c1_halt
  nop
