    .set noreorder
    .set noat
    .section .text, "ax"

    /* General exception skipper for Round 3 (Core 0 @ 0xA000_DC80, Core 1 @ 0xDC84):
     * - Increments per-core exception counter
     * - If Status.KSU != 0 and Cause.ExcCode == 8 (SYSCALL), clears Status.KSU = 0
     *   to return cleanly from User Mode to Kernel Mode!
     * - Advances EPC (+8 if Cause.BD == 1, else +4) and executes ERET. */
    .globl r3_exc_handler_c0
r3_exc_handler_c0:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC80
    b     r3_exc_common
    nop

    .globl r3_exc_handler_c1
r3_exc_handler_c1:
    lui   $k1, 0xA000
    ori   $k1, $k1, 0xDC84

r3_exc_common:
    lw    $k0, 0($k1)
    addiu $k0, $k0, 1
    sw    $k0, 0($k1)

    mfc0  $k0, $13              /* Cause */
    srl   $k1, $k0, 2
    andi  $k1, $k1, 0x1F        /* ExcCode */
    addiu $k0, $zero, 8         /* SYSCALL? */
    bne   $k1, $k0, 1f
    nop
    /* Clear Status.KSU [4:3] -> return to Kernel Mode */
    mfc0  $k0, $12
    li    $k1, 0xFFFFFFE7
    and   $k0, $k0, $k1
    mtc0  $k0, $12
1:
    mfc0  $k1, $13
    srl   $k1, $k1, 31          /* Cause.BD */
    mfc0  $k0, $14
    beq   $k1, $zero, 2f
    addiu $k0, $k0, 4
    addiu $k0, $k0, 4
2:
    mtc0  $k0, $14
    nop; nop
    eret
    nop

    /* =========================================================================
     * Exhaustive MIPS32r2 Valid Instruction + Illegal-Field RI + Trap + Ov +
     * AdEL/AdES + User-Mode CpU/Privilege Sweep (runs on BOTH Core 0 & Core 1!)
     * ========================================================================= */
    .globl run_exhaustive_isa_and_ri_sweep
run_exhaustive_isa_and_ri_sweep:
    addiu $sp, $sp, -32
    sw    $ra, 28($sp)
    sw    $s0, 24($sp)
    sw    $s1, 20($sp)
    sw    $s2, 16($sp)
    move  $s0, $zero

    /* 1. Valid ALU + Overflow (ADD, SUB, ADDI) + SLT/SLTU sign corners */
    li    $t0, 0x7FFFFFFF
    li    $t1, 1
    add   $t2, $t0, $t1         /* ADD signed overflow -> Ov! */
    nop
    addi  $t2, $t0, 1           /* ADDI signed overflow -> Ov! */
    nop
    li    $t0, 0x80000000
    sub   $t2, $t0, $t1         /* SUB signed overflow -> Ov! */
    nop
    li    $t0, -5
    li    $t1, 7
    add   $t2, $t0, $t1; addu $t3, $t0, $t1; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    sub   $t2, $t0, $t1; subu $t3, $t0, $t1; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    and   $t2, $t0, $t1; or   $t3, $t0, $t1; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    xor   $t2, $t0, $t1; nor  $t3, $t0, $t1; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    slt   $t2, $t0, $t1; slt  $t3, $t1, $t0; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    slt   $t2, $t0, $t0; sltu $t3, $t0, $t1; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    slti  $t2, $t0, 3;   sltiu $t3, $t0, 3;  xor $s0, $s0, $t2; xor $s0, $s0, $t3
    andi  $t2, $t0, 0x55AA; ori $t3, $t0, 0xAA55; xori $t4, $t0, 0xFFFF
    xor   $s0, $s0, $t2; xor $s0, $s0, $t3; xor $s0, $s0, $t4
    movz  $t2, $t1, $zero
    movz  $t2, $t0, $t1
    movn  $t3, $t1, $t0
    movn  $t3, $t0, $zero
    xor   $s0, $s0, $t2; xor $s0, $s0, $t3

    /* 2. Shifts & Rotates: SLL, SRL, SRA, ROTR, SLLV, SRLV, SRAV, ROTRV */
    li    $t0, 0xA5A5F00F
    li    $t1, 7
    sll   $t2, $t0, 5;   srl  $t3, $t0, 5;   sra  $t4, $t0, 5
    rotr  $t5, $t0, 0;   rotr $t6, $t0, 13
    sllv  $t7, $t0, $t1; srlv $t8, $t0, $t1; srav $t9, $t0, $t1; rotrv $t2, $t0, $t1
    xor   $s0, $s0, $t2; xor  $s0, $s0, $t5; xor  $s0, $s0, $t6; xor   $s0, $s0, $t9

    /* 3. SPECIAL3 & MIPS32r2 Bit/Byte Ops: CLZ, CLO, SEB, SEH, WSBH, WSBW, BITSWAP, ALIGN, EXT, INS */
    clz   $t2, $zero;    li $t0, 0x80000000; clz $t3, $t0; li $t0, 0x00010000; clz $t4, $t0
    li    $t0, -1;       clo $t5, $t0;       clo $t6, $zero; li $t0, 0xFFFF0000; clo $t7, $t0
    xor   $s0, $s0, $t2; xor $s0, $s0, $t3;  xor $s0, $s0, $t4; xor $s0, $s0, $t5; xor $s0, $s0, $t7
    li    $t1, 0x89AB8081
    seb   $t2, $t1;      seh  $t3, $t1;      wsbh $t4, $t1
    .word 0x7C0951A0            /* WSBW  $t2, $t1 (rt=$9, rd=$10, sa=00110) */
    .word 0x7C095820            /* BITSWAP $t3, $t1 (rt=$9, rd=$11, sa=00000) */
    .word 0x7D096220            /* ALIGN $t4, $t0, $t1, bp=0 (rs=$8, rt=$9, rd=$12, sa=01000) */
    .word 0x7D096260            /* ALIGN $t4, $t0, $t1, bp=1 (sa=01001) */
    .word 0x7D0962A0            /* ALIGN $t4, $t0, $t1, bp=2 (sa=01010) */
    .word 0x7D0962E0            /* ALIGN $t4, $t0, $t1, bp=3 (sa=01011) */
    ext   $t2, $t1, 0, 32       /* full 32-bit EXT width==32 arm! */
    ext   $t3, $t1, 4, 12       /* partial EXT width<32 arm! */
    ins   $t2, $t1, 0, 32       /* full 32-bit INS width==32 arm! */
    ins   $t3, $t1, 8, 12       /* partial INS width<32 arm! */
    xor   $s0, $s0, $t2; xor $s0, $s0, $t3; xor $s0, $s0, $t4

    /* 4. RDHWR ($0, $1, $2, $3, $29) */
    li    $t0, 0x2000000F
    mtc0  $t0, $7, 0            /* HWREna = ULR | [3:0] */
    li    $t0, 0xA55A3CC3
    mtc0  $t0, $4, 2            /* CP0 UserLocal (4,2) */
    nop; nop
    rdhwr $t2, $0
    rdhwr $t3, $1
    rdhwr $t4, $2
    rdhwr $t5, $3
    rdhwr $t6, $29
    xor   $s0, $s0, $t2; xor $s0, $s0, $t3; xor $s0, $s0, $t4; xor $s0, $s0, $t5; xor $s0, $s0, $t6

    /* 5. MDU Corner Cases: short 16b early-exit, full 32b signed/unsigned, div early-exit, div-by-0 */
    li    $t0, 0x1234;       li $t1, 0x5678
    mult  $t0, $t1;          mflo $t2; mfhi $t3; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    multu $t0, $t1;          mflo $t2; xor $s0, $s0, $t2
    li    $t0, -0x12345678;  li $t1, 0x35AA55AA
    mult  $t0, $t1;          mflo $t2; mfhi $t3; xor $s0, $s0, $t2; xor $s0, $s0, $t3
    mthi  $t0;               mtlo $t1
    madd  $t0, $t1;          maddu $t0, $t1
    msub  $t0, $t1;          msubu $t0, $t1
    mul   $t4, $t0, $t1;     xor  $s0, $s0, $t4
    li    $t0, 5;            li   $t1, 100
    divu  $zero, $t0, $t1;   mflo $t2; mfhi $t3; xor $s0, $s0, $t3 /* divisor > dividend early exit */
    div   $zero, $t0, $zero  /* divide by zero */
    li    $t0, -1000;        li   $t1, -33
    div   $zero, $t0, $t1;   mflo $t2; mfhi $t3; xor $s0, $s0, $t2; xor $s0, $s0, $t3

    /* 6. All 12 Traps (BOTH not-taken AND taken -> ExcCode=Tr!), SYSCALL, BREAK */
    li    $t0, 10; li $t1, 20; li $t2, -5
    /* Not-taken traps */
    tge   $t0, $t1
    tgeu  $t0, $t1
    tlt   $t1, $t0
    tltu  $t1, $t0
    teq   $t0, $t1
    tne   $t0, $t0
    tgei  $t0, 20
    tgeiu $t0, 20
    tlti  $t1, 10
    tltiu $t1, 10
    teqi  $t0, 20
    tnei  $t0, 10
    /* Taken traps -> handler increments counter & skips! */
    tge   $t1, $t0; nop
    tgeu  $t2, $t1; nop
    tlt   $t2, $t0; nop
    tltu  $t0, $t1; nop
    teq   $t0, $t0; nop
    tne   $t0, $t1; nop
    tgei  $t1, 10;  nop
    tgeiu $t2, 10;  nop
    tlti  $t2, 0;   nop
    tltiu $t0, 20;  nop
    teqi  $t0, 10;  nop
    tnei  $t0, 20;  nop
    break 0;        nop

    /* 7. All Branch, Branch-Likely, Branch-and-Link, JR.HB, JALR.HB, SYNCI, PREF */
    li    $t0, -1; li $t1, 1
    bltzal  $t0, 1f; nop
1:  bltzal  $t1, 2f; nop
2:  bgezal  $t1, 3f; nop
3:  bgezal  $t0, 4f; nop
4:  bltzall $t0, 5f; nop
5:  bltzall $t1, 6f; nop
6:  bgezall $t1, 7f; nop
7:  bgezall $t0, 8f; nop
8:  blezl   $t0, 9f; nop
9:  blezl   $t1, 10f; nop
10: bgtzl   $t1, 11f; nop
11: bgtzl   $t0, 12f; nop
12: bltzl   $t0, 13f; nop
13: bltzl   $t1, 14f; nop
14: bgezl   $t1, 15f; nop
15: bgezl   $t0, 16f; nop
16:
    la    $t0, 17f
    .word 0x01000408            /* jr.hb $t0 (rs=$8, sa=16, func=001000) */
    nop
17: la    $t0, 18f
    .word 0x01007C09            /* jalr.hb $t7, $t0 (rs=$8, rd=$15, sa=16, func=001001) */
    nop
18:
    .word 0x041F0000            /* synci 0($zero) / 0($sp): use $sp ($29): 0x07BF0000 */
    .word 0x07BF0000            /* synci 0($sp) */
    pref  0, 0($sp)
    sync  0
    .word 0x0000040F            /* sync 0x10 */

    /* 8. Exhaustive Illegal-Encoding RI Table (every guard arm in mips_control.v!) */
    .word 0x00000060; nop       /* ADD  sa!=0 */
    .word 0x00000061; nop       /* ADDU sa!=0 */
    .word 0x00000062; nop       /* SUB  sa!=0 */
    .word 0x00000063; nop       /* SUBU sa!=0 */
    .word 0x00000064; nop       /* AND  sa!=0 */
    .word 0x00000065; nop       /* OR   sa!=0 */
    .word 0x00000066; nop       /* XOR  sa!=0 */
    .word 0x00000067; nop       /* NOR  sa!=0 */
    .word 0x0000004A; nop       /* MOVZ sa!=0 */
    .word 0x0000004B; nop       /* MOVN sa!=0 */
    .word 0x00000001; nop       /* MOVF/MOVT  */
    .word 0x00200000; nop       /* SLL  rs!=0 */
    .word 0x00400002; nop       /* SRL  rs[4:1]!=0 */
    .word 0x00200003; nop       /* SRA  rs!=0 */
    .word 0x00000044; nop       /* SLLV sa!=0 */
    .word 0x00000086; nop       /* SRLV inst[10:7]!=0 */
    .word 0x00000047; nop       /* SRAV sa!=0 */
    .word 0x0000006A; nop       /* SLT  sa!=0 */
    .word 0x0000006B; nop       /* SLTU sa!=0 */
    .word 0x00010008; nop       /* JR   rt!=0 */
    .word 0x00000808; nop       /* JR   rd!=0 */
    .word 0x00000048; nop       /* JR   sa=1  */
    .word 0x00010009; nop       /* JALR rt!=0 */
    .word 0x00000049; nop       /* JALR sa=1  */
    .word 0x0020000F; nop       /* SYNC rs!=0 */
    .word 0x0001000F; nop       /* SYNC rt!=0 */
    .word 0x0000080F; nop       /* SYNC rd!=0 */
    .word 0x00200010; nop       /* MFHI rs!=0 */
    .word 0x00010010; nop       /* MFHI rt!=0 */
    .word 0x00000050; nop       /* MFHI sa!=0 */
    .word 0x00200012; nop       /* MFLO rs!=0 */
    .word 0x00010012; nop       /* MFLO rt!=0 */
    .word 0x00000052; nop       /* MFLO sa!=0 */
    .word 0x00010011; nop       /* MTHI rt!=0 */
    .word 0x00000811; nop       /* MTHI rd!=0 */
    .word 0x00000051; nop       /* MTHI sa!=0 */
    .word 0x00010013; nop       /* MTLO rt!=0 */
    .word 0x00000813; nop       /* MTLO rd!=0 */
    .word 0x00000053; nop       /* MTLO sa!=0 */
    .word 0x00000818; nop       /* MULT  rd!=0 */
    .word 0x00000058; nop       /* MULT  sa!=0 */
    .word 0x00000819; nop       /* MULTU rd!=0 */
    .word 0x00000059; nop       /* MULTU sa!=0 */
    .word 0x0000081A; nop       /* DIV   rd!=0 */
    .word 0x0000005A; nop       /* DIV   sa!=0 */
    .word 0x0000081B; nop       /* DIVU  rd!=0 */
    .word 0x0000005B; nop       /* DIVU  sa!=0 */
    .word 0x0000003F; nop       /* SPECIAL default */
    .word 0x3C220000; nop       /* LUI   rs!=0 */
    .word 0xC4000000; nop       /* LWC1 */
    .word 0xD4000000; nop       /* LDC1 */
    .word 0xE4000000; nop       /* SWC1 */
    .word 0xF4000000; nop       /* SDC1 */
    .word 0xBFBF0000; nop       /* CACHE rt=0x1F unsupported */
    .word 0x18010000; nop       /* BLEZ  rt!=0 */
    .word 0x58010000; nop       /* BLEZL rt!=0 */
    .word 0x1C010000; nop       /* BGTZ  rt!=0 */
    .word 0x5C010000; nop       /* BGTZL rt!=0 */
    .word 0x04070000; nop       /* REGIMM default */
    .word 0x70000800; nop       /* MADD  rd!=0 */
    .word 0x70000040; nop       /* MADD  sa!=0 */
    .word 0x70000801; nop       /* MADDU rd!=0 */
    .word 0x70000041; nop       /* MADDU sa!=0 */
    .word 0x70000042; nop       /* MUL   sa!=0 */
    .word 0x70000804; nop       /* MSUB  rd!=0 */
    .word 0x70000044; nop       /* MSUB  sa!=0 */
    .word 0x70000805; nop       /* MSUBU rd!=0 */
    .word 0x70000045; nop       /* MSUBU sa!=0 */
    .word 0x70221820; nop       /* CLZ   rt!=rd */
    .word 0x70221060; nop       /* CLZ   sa!=0 */
    .word 0x70221821; nop       /* CLO   rt!=rd */
    .word 0x70221061; nop       /* CLO   sa!=0 */
    .word 0x70000003; nop       /* SPECIAL2 default */
    .word 0x7C22F500; nop       /* EXT   pos+size > 32 */
    .word 0x7C222504; nop       /* INS   msbd < pos */
    .word 0x7C22103B; nop       /* RDHWR rs!=0 */
    .word 0x7C02107B; nop       /* RDHWR sa!=0 */
    .word 0x7C02283B; nop       /* RDHWR rd=5 invalid */
    .word 0x7C2210A0; nop       /* BSHFL rs!=0 (non-ALIGN) */
    .word 0x7C021160; nop       /* BSHFL sa=5 default */
    .word 0x7C000001; nop       /* SPECIAL3 default */
    .word 0x40026008; nop       /* MFC0  inst[10:3]!=0 */
    .word 0x40826008; nop       /* MTC0  inst[10:3]!=0 */
    .word 0x42000058; nop       /* ERET  inst[24:6]!=0 */
    .word 0x42000041; nop       /* TLBR  inst[24:6]!=0 */
    .word 0x42000042; nop       /* TLBWI inst[24:6]!=0 */
    .word 0x42000046; nop       /* TLBWR inst[24:6]!=0 */
    .word 0x42000048; nop       /* TLBP  inst[24:6]!=0 */
    .word 0x42000060; nop       /* WAIT  inst[24:6]!=0 */
    .word 0x4200003F; nop       /* CO    default */
    .word 0x41620000; nop       /* MFMC0 rd!=12 */
    .word 0x41626040; nop       /* MFMC0 sa!=0 */
    .word 0x41626001; nop       /* MFMC0 func=1 */
    .word 0x40200000; nop       /* COP0  rs=1 default */
    .word 0x44000000; nop       /* COP1 -> CpU ce=1 */
    .word 0x48000000; nop       /* COP2 */
    .word 0xF8000000; nop       /* Primary opcode 0x3E default */

    /* 9. Unaligned AdEL / AdES on LW, LH, LHU, SW, SH */
    addiu $t0, $sp, 1
    lw    $t1, 0($t0); nop
    lh    $t1, 0($t0); nop
    lhu   $t1, 0($t0); nop
    sw    $t1, 0($t0); nop
    sh    $t1, 0($t0); nop

    /* 10. CP0 Full Register Read/Write Sweep */
    mfc0  $t0, $0, 0;  li $t1, 0x80000007; mtc0 $t1, $0, 0;  mfc0 $t2, $0, 0; mtc0 $t0, $0, 0
    mfc0  $t2, $1, 0;  xor $s0, $s0, $t2
    mfc0  $t2, $4, 0;  li $t1, 0xAA800000; mtc0 $t1, $4, 0;  mfc0 $t3, $4, 0; mtc0 $t2, $4, 0
    mfc0  $t2, $4, 2;  xor $s0, $s0, $t2
    mfc0  $t2, $8, 0;  xor $s0, $s0, $t2
    mfc0  $t2, $9, 0;  li $t1, 0x00001234; mtc0 $t1, $9, 0;  mfc0 $t3, $9, 0
    /* Pause Count via Cause.DC (bit 27) + Cause.IV (bit 23) */
    li    $t1, 0x08800000; mtc0 $t1, $13, 0; nop; nop; mfc0 $t3, $13, 0; mtc0 $zero, $13, 0
    /* IntCtl (12,1): sweep IPTI = 2..7 and VS = 1, 2, 4, 8, 16 */
    li    $t1, 0x40000020; mtc0 $t1, $12, 1; mfc0 $t2, $12, 1
    li    $t1, 0x60000040; mtc0 $t1, $12, 1; mfc0 $t2, $12, 1
    li    $t1, 0x80000080; mtc0 $t1, $12, 1; mfc0 $t2, $12, 1
    li    $t1, 0xA0000100; mtc0 $t1, $12, 1; mfc0 $t2, $12, 1
    li    $t1, 0xC0000200; mtc0 $t1, $12, 1; mfc0 $t2, $12, 1
    li    $t1, 0xE0000000; mtc0 $t1, $12, 1
    mtc0  $zero, $12, 2; mfc0 $t2, $12, 2
    mtc0  $zero, $12, 3; mfc0 $t2, $12, 3
    mfc0  $t2, $15, 0; xor $s0, $s0, $t2
    /* Write EBase (15,1) while BEV=0 & EXL=0, then restore BEV=1 */
    mfc0  $s1, $12, 0
    li    $t1, 0x1000FF00; mtc0 $t1, $12, 0; nop; nop
    li    $t1, 0x80155800; mtc0 $t1, $15, 1; nop; mfc0 $t2, $15, 1; xor $s0, $s0, $t2
    li    $t1, 0x80000000; mtc0 $t1, $15, 1; nop
    mtc0  $s1, $12, 0; nop; nop
    /* Config 0..3, LLAddr (17,0), ErrorEPC (30,0) */
    mfc0  $t2, $16, 0; li $t1, 3; mtc0 $t1, $16, 0; mtc0 $t2, $16, 0
    mfc0  $t2, $16, 1; xor $s0, $s0, $t2
    mfc0  $t2, $16, 2; xor $s0, $s0, $t2
    mfc0  $t2, $16, 3; xor $s0, $s0, $t2
    mfc0  $t2, $17, 0; xor $s0, $s0, $t2
    li    $t1, 0xA5A55A50; mtc0 $t1, $30, 0; mfc0 $t2, $30, 0; xor $s0, $s0, $t2

    /* 11. Supervisor Mode (KSU=01) & User Mode (KSU=10, CU0=0) Privilege Traps!
     * Map useg VA 0x0040_0000 (8KB) -> BootROM PA 0x1FC0_0000..1FC0_1FFF in TLB entry 60
     * so we can execute User-Mode code directly via ERET! */
    mfc0  $t0, $15, 1
    andi  $t0, $t0, 1
    addiu $t1, $zero, 60
    mtc0  $t1, $0, 0
    lui   $t1, 0x0040
    mtc0  $t1, $10, 0
    li    $t1, (0x1FC00 << 6) | 0x17    /* PA 0x1FC0_0000, C=2, D=1, V=1, G=1 */
    mtc0  $t1, $2, 0
    li    $t1, (0x1FC01 << 6) | 0x17    /* PA 0x1FC0_1000, C=2, D=1, V=1, G=1 */
    mtc0  $t1, $3, 0
    mtc0  $zero, $5, 0
    nop; nop
    tlbwi
    nop; nop
    /* Compute useg alias of user_mode_snippet: 0x0040_0000 + (offset from 0xBFC0_0000) */
    la    $t0, user_mode_snippet
    li    $t1, 0x00001FFF
    and   $t0, $t0, $t1
    lui   $t1, 0x0040
    or    $t0, $t0, $t1
    mtc0  $t0, $14              /* EPC = useg 0x0040_xxxx */
    /* Supervisor mode check first, then User mode (KSU=2'b10, EXL=1, CU0=0, BEV=1) */
    li    $t1, 0x00400012       /* BEV=1, KSU=2'b10 (User), EXL=1, CU0=0 */
    mtc0  $t1, $12, 0
    nop; nop
    eret
    nop

user_mode_snippet:
    rdhwr $t2, $2               /* Legal in User Mode (HWREna[2]=1)! */
    mfc0  $t3, $12, 0           /* Illegal in User Mode with CU0=0 -> CpU (ce=0)! */
    nop
    lui   $t4, 0x8000
    lw    $t3, 0($t4)           /* Illegal kseg0 load in User Mode -> AdEL! */
    nop
    sw    $t3, 0($t4)           /* Illegal kseg0 store in User Mode -> AdES! */
    nop
    syscall                     /* Handler clears KSU=0 -> back in Kernel Mode! */
    nop
    /* Return back from useg 0x0040_xxxx to kseg1 0xBFC0_xxxx */
    la    $t0, back_in_kseg1
    jr    $t0
    nop

back_in_kseg1:
    /* Restore Status (CU0=1, BEV=1, IM=0xFF) */
    li    $t0, 0x1040FF00
    mtc0  $t0, $12, 0
    nop; nop

    move  $v0, $s0
    lw    $s2, 16($sp)
    lw    $s1, 20($sp)
    lw    $s0, 24($sp)
    lw    $ra, 28($sp)
    addiu $sp, $sp, 32
    jr    $ra
    nop
