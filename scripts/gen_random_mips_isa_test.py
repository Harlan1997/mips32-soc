#!/usr/bin/env python3
"""Constrained-random MIPS32 Release 2 ISA program generator (v2) for RTL-vs-QEMU differential testing.

Expands coverage beyond v1 with:
- Conditional integer moves (MOVZ/MOVN)
- Defined DIV/DIVU sequences (with zero-divisor & INT_MIN/-1 guards so HI/LO stay deterministic) plus MADDU/MSUBU/MTHI/MTLO
- Branch-likely (BEQL/BNEL/BLEZL/BGTZL/BLTZL/BGEZL) and link control transfers (BAL/BGEZAL/BLTZAL/JAL/JALR/JR)
- Paired LL/SC atomic sequences (clean success and intervening-store paths)
- Reserved-Instruction (RI) and misaligned-address (AdEL/AdES) synchronous exception probes
- Full FPU coverage (--enable-fpu): odd single-precision FPRs in FR=0, FR=1 64-bit mode transitions with odd double FPRs & MFHC1/MTHC1, COP1X indexed/unaligned loads/stores (LWXC1/SWXC1/LDXC1/SDXC1/LUXC1/SUXC1/PREFX) and fused multiply-add (MADD/MSUB/NMADD/NMSUB.{S,D}), conversions, C.cond on FCC0..FCC7, BC1FL/BC1TL, MOVF/MOVT/MOVZ/MOVN, and FCSR aliases ($0, $25, $26, $28, $31).
"""

import argparse
import os
import random

# Safe GPR pool (avoid $0, $at=$1, $k0=$26, $k1=$27, $gp=$28, $sp=$29, $s0=$16 base pointer, $ra=$31 link scratch)
GPRS = [
    "$v0", "$v1",
    "$a0", "$a1", "$a2", "$a3",
    "$t0", "$t1", "$t2", "$t3", "$t4", "$t5", "$t6", "$t7",
    "$s1", "$s2", "$s3", "$s4", "$s5", "$s6", "$s7",
    "$t8", "$t9",
]

EVEN_FPRS = [f"$f{i}" for i in range(0, 16, 2)]
ALL_FPRS = [f"$f{i}" for i in range(0, 16)]
ODD_FPRS = [f"$f{i}" for i in range(1, 16, 2)]

# Safe finite IEEE-754 single/double seed words so random FP arithmetic/FMA/conversions stay deterministic
SAFE_FP32_WORDS = [
    (0x3F80, 0x0000),  # +1.0
    (0xBF80, 0x0000),  # -1.0
    (0x4000, 0x0000),  # +2.0
    (0xC040, 0x0000),  # -3.0
    (0x3F00, 0x0000),  # +0.5
    (0x3EC0, 0x0000),  # +0.375
    (0x4120, 0x0000),  # +10.0
    (0xC148, 0x0000),  # -12.5
    (0x0000, 0x0000),  # +0.0
    (0x8000, 0x0000),  # -0.0
]


def reg(rng: random.Random) -> str:
    return rng.choice(GPRS)


def distinct_regs(rng: random.Random, n: int) -> list[str]:
    return rng.sample(GPRS, n)


def generate_program(
    seed: int,
    count: int,
    enable_exceptions: bool = True,
    enable_fpu: bool = False,
    enable_llsc: bool = True,
    enable_fr1: bool = True,
) -> str:
    rng = random.Random(seed)
    lines = [
        "    .set noreorder",
        "    .set noat",
        "    .section .text.init",
        "    .globl _start",
        "_start:",
    ]
    if enable_fpu:
        lines += [
            "    .set fp=32",
            "    .set oddspreg",
            "    lui   $t0, 0x2000            /* Status.CU1=1, FR=0, BEV=0 */",
            "    mtc0  $t0, $12",
        ]
    else:
        lines += [
            "    mtc0  $zero, $12             /* Status.BEV=0 */",
        ]
    lines += [
        "    ehb",
        "    j     rand_main",
        "    nop",
        "",
        "    .section .except_vector, \"ax\"",
        "    .align 2",
        "    .globl _except_handler",
        "_except_handler:",
        "    mfc0  $k0, $13               /* Cause */",
        "    mfc0  $k1, $14               /* EPC */",
        "    bltz  $k0, 1f                /* Cause.BD=1 -> skip branch + slot */",
        "    addiu $k1, $k1, 4",
        "    j     2f",
        "    nop",
        "1:",
        "    addiu $k1, $k1, 4",
        "2:",
        "    mtc0  $k1, $14",
        "    ehb",
        "    eret",
        "    nop",
        "",
        "    .section .text",
        "    .align 2",
        "rand_main:",
        "    /* Seed GPRs deterministically */",
    ]
    for r in GPRS:
        hi = rng.randint(0, 0xFFFF)
        lo = rng.randint(0, 0xFFFF)
        lines.append(f"    lui   {r}, 0x{hi:04x}")
        lines.append(f"    ori   {r}, {r}, 0x{lo:04x}")

    # Scratch data base in $s0 (within SRAM .data region, 8-byte aligned)
    lines += [
        "    lui   $s0, %hi(scratch_buf)",
        "    ori   $s0, $s0, %lo(scratch_buf)",
        "    mtlo  $t0",
        "    mthi  $t1",
    ]
    if enable_fpu:
        lines.append("    ctc1  $zero, $31")
        for idx, fr in enumerate(ALL_FPRS):
            hi, lo = SAFE_FP32_WORDS[idx % len(SAFE_FP32_WORDS)]
            lines.append(f"    lui   $ra, 0x{hi:04x}")
            lines.append(f"    ori   $ra, $ra, 0x{lo:04x}")
            lines.append(f"    mtc1  $ra, {fr}")
        lines.append("    ehb")

    lines.append("    /* Constrained-random MIPS32 R2 instruction stream */")

    kinds = [
        "alu_r",
        "alu_i",
        "cond_move",
        "shift",
        "r2_bit",
        "mdu",
        "branch",
        "jump_link",
        "mem",
        "barrier",
    ]
    weights = [16, 14, 6, 10, 10, 10, 10, 6, 12, 4]
    if enable_llsc:
        kinds.append("llsc")
        weights.append(5)
    if enable_exceptions:
        kinds.append("trap_exc")
        weights.append(10)
    if enable_fpu:
        kinds.append("fpu")
        weights.append(22)

    lbl_id = 0
    hilo_valid = True
    fr1_active = False

    def set_fr_mode(want_fr1: bool) -> None:
        nonlocal fr1_active
        if fr1_active == want_fr1:
            return
        status_hi = 0x2400 if want_fr1 else 0x2000
        lines.append(f"    lui   $ra, 0x{status_hi:04x}")
        lines.append("    mtc0  $ra, $12")
        lines.append("    ehb")
        if want_fr1:
            lines.append("    .set fp=64")
            for idx, fr in enumerate(ALL_FPRS):
                hi, lo = SAFE_FP32_WORDS[(idx + 3) % len(SAFE_FP32_WORDS)]
                lines.append(f"    lui   $ra, 0x{hi:04x}")
                lines.append(f"    ori   $ra, $ra, 0x{lo:04x}")
                lines.append(f"    mtc1  $zero, {fr}")
                lines.append(f"    mthc1 $ra, {fr}")
            lines.append("    ehb")
        else:
            lines.append("    .set fp=32")
            for idx, fr in enumerate(ALL_FPRS):
                hi, lo = SAFE_FP32_WORDS[idx % len(SAFE_FP32_WORDS)]
                lines.append(f"    lui   $ra, 0x{hi:04x}")
                lines.append(f"    ori   $ra, $ra, 0x{lo:04x}")
                lines.append(f"    mtc1  $ra, {fr}")
            lines.append("    ehb")
        fr1_active = want_fr1

    for step in range(count):
        if enable_fpu and enable_fr1 and step > 0 and (step % max(25, count // 4) == 0):
            set_fr_mode(not fr1_active)

        kind = rng.choices(kinds, weights=weights)[0]
        rd, rs, rt = reg(rng), reg(rng), reg(rng)
        imm16 = rng.randint(0, 0xFFFF)
        simm16 = rng.randint(-32768, 32767)
        sa = rng.randint(0, 31)

        if kind == "alu_r":
            op = rng.choice(["addu", "subu", "and", "or", "xor", "nor", "slt", "sltu"])
            lines.append(f"    {op:<6s} {rd}, {rs}, {rt}")
        elif kind == "alu_i":
            op = rng.choice(["addiu", "slti", "sltiu"])
            lines.append(f"    {op:<6s} {rd}, {rs}, {simm16}")
            if rng.random() < 0.35:
                lop = rng.choice(["andi", "ori", "xori"])
                lines.append(f"    {lop:<6s} {rd}, {rs}, 0x{imm16:04x}")
        elif kind == "cond_move":
            op = rng.choice(["movz", "movn"])
            if rng.random() < 0.5:
                lines.append(f"    ori    {rt}, $zero, 0")
            lines.append(f"    {op:<6s} {rd}, {rs}, {rt}")
        elif kind == "shift":
            if rng.random() < 0.6:
                op = rng.choice(["sll", "srl", "sra", "rotr"])
                lines.append(f"    {op:<6s} {rd}, {rt}, {sa}")
            else:
                op = rng.choice(["sllv", "srlv", "srav", "rotrv"])
                lines.append(f"    {op:<6s} {rd}, {rt}, {rs}")
        elif kind == "r2_bit":
            sub = rng.choice(["seb", "seh", "wsbh", "clz", "clo", "ext", "ins"])
            if sub in ("seb", "seh", "wsbh", "clz", "clo"):
                lines.append(f"    {sub:<6s} {rd}, {rt}")
            else:
                pos = rng.randint(0, 31)
                size = rng.randint(1, 32 - pos)
                lines.append(f"    {sub:<6s} {rd}, {rs}, {pos}, {size}")
        elif kind == "mdu":
            choices = ["mult", "multu", "mul", "div", "divu", "mthi_mtlo"]
            if hilo_valid:
                choices.extend(["madd", "maddu", "msub", "msubu"])
            op = rng.choice(choices)
            if op == "mul":
                lines.append(f"    mul    {rd}, {rs}, {rt}")
                hilo_valid = False
            elif op == "mthi_mtlo":
                lines.append(f"    mthi   {rs}")
                lines.append(f"    mtlo   {rt}")
                lines.append(f"    {rng.choice(['mfhi', 'mflo']):<6s} {rd}")
                hilo_valid = True
            elif op in ("div", "divu"):
                # Guard against architectural UNPREDICTABLE cases: rt==0 and signed INT_MIN / -1
                d_num, d_den, d_out = distinct_regs(rng, 3)
                lbl_nz = f"div_nz_{lbl_id}"
                lbl_id += 1
                lines.append(f"    bne    {d_den}, $zero, {lbl_nz}")
                lines.append("    nop")
                lines.append(f"    addiu  {d_den}, $zero, {rng.choice([-7, -3, 1, 3, 5, 17])}")
                lines.append(f"{lbl_nz}:")
                if op == "div":
                    lbl_ov = f"div_no_ov_{lbl_id}"
                    lbl_id += 1
                    lines.append("    addiu  $ra, $zero, -1")
                    lines.append(f"    bne    {d_den}, $ra, {lbl_ov}")
                    lines.append("    nop")
                    lines.append(f"    andi   {d_num}, {d_num}, 0x7fff")
                    lines.append(f"{lbl_ov}:")
                lines.append(f"    .word  0x{(0 << 26) | (GPRS_INDEX[d_num] << 21) | (GPRS_INDEX[d_den] << 16) | (0x1a if op == 'div' else 0x1b):08x} /* {op} $zero, {d_num}, {d_den} */")
                lines.append(f"    mflo   {d_out}")
                lines.append(f"    mfhi   {rd}")
                hilo_valid = True
            else:
                lines.append(f"    {op:<6s} {rs}, {rt}")
                lines.append(f"    {rng.choice(['mfhi', 'mflo']):<6s} {rd}")
                hilo_valid = True
        elif kind == "branch":
            lbl = f"br_skip_{lbl_id}"
            lbl_id += 1
            bop = rng.choice([
                "beq", "bne", "blez", "bgtz", "bltz", "bgez",
                "beql", "bnel", "blezl", "bgtzl", "bltzl", "bgezl",
            ])
            d_rd, d_rs, d_rt = reg(rng), reg(rng), reg(rng)
            if bop in ("beq", "bne", "beql", "bnel"):
                lines.append(f"    {bop:<6s} {rs}, {rt}, {lbl}")
            else:
                lines.append(f"    {bop:<6s} {rs}, {lbl}")
            lines.append(f"    addu   {d_rd}, {d_rs}, {d_rt}")
            lines.append(f"    xori   {d_rd}, {d_rd}, 0x{rng.randint(0, 0xffff):04x}")
            lines.append(f"{lbl}:")
        elif kind == "jump_link":
            lbl_target = f"jl_tgt_{lbl_id}"
            lbl_done = f"jl_done_{lbl_id}"
            lbl_id += 1
            jtype = rng.choice(["jal", "jalr", "bal", "bgezal", "bltzal"])
            if jtype == "jal":
                lines.append(f"    jal    {lbl_target}")
                lines.append(f"    addiu  {rd}, {rs}, 1")
                lines.append(f"    j      {lbl_done}")
                lines.append("    nop")
                lines.append(f"{lbl_target}:")
                lines.append("    jr     $ra")
                lines.append(f"    addu   {rt}, {rd}, $zero")
                lines.append(f"{lbl_done}:")
            elif jtype == "jalr":
                j_link, j_dst, j_src = distinct_regs(rng, 3)
                lines.append(f"    lui    $ra, %hi({lbl_target})")
                lines.append(f"    ori    $ra, $ra, %lo({lbl_target})")
                lines.append(f"    jalr   {j_link}, $ra")
                lines.append(f"    addiu  {j_dst}, {j_src}, 2")
                lines.append(f"    j      {lbl_done}")
                lines.append("    nop")
                lines.append(f"{lbl_target}:")
                lines.append(f"    jr     {j_link}")
                lines.append("    nop")
                lines.append(f"{lbl_done}:")
                lines.append(f"    ori    {j_link}, $zero, 0x1234")
            else:
                lines.append(f"    {jtype:<6s} {rs}, {lbl_target}" if jtype != "bal" else f"    bal    {lbl_target}")
                lines.append(f"    addiu  {rd}, {rt}, 3")
                lines.append(f"{lbl_target}:")
                lines.append(f"    ori    $ra, $zero, 0")
        elif kind == "mem":
            mop = rng.choice(["sw", "lw", "sh", "lh", "lhu", "sb", "lb", "lbu", "swl", "swr", "lwl", "lwr"])
            if mop in ("sw", "lw"):
                off = rng.randrange(0, 256, 4)
            elif mop in ("sh", "lh", "lhu"):
                off = rng.randrange(0, 256, 2)
            else:
                off = rng.randrange(0, 256, 1)
            lines.append(f"    {mop:<6s} {rt}, {off}($s0)")
        elif kind == "llsc":
            r_val, r_tmp = distinct_regs(rng, 2)
            off = rng.randrange(0, 236, 4)
            llsc_mode = rng.choice(["clean", "clean", "mismatch_addr", "double_sc"])
            lines.append(f"    ll     {r_val}, {off}($s0)")
            lines.append(f"    addiu  {r_tmp}, {r_val}, 1")
            if llsc_mode == "mismatch_addr":
                lines.append(f"    sc     {r_tmp}, {off + 4}($s0)")
            elif llsc_mode == "double_sc":
                lines.append(f"    sc     {r_tmp}, {off}($s0)")
                lines.append(f"    sc     {r_tmp}, {off}($s0)")
            else:
                lines.append(f"    sc     {r_tmp}, {off}($s0)")
        elif kind == "barrier":
            b = rng.choice(["sync 0", "sync 16", "pref 0, 0($s0)", "synci 0($s0)"])
            lines.append(f"    {b}")
        elif kind == "trap_exc":
            sub = rng.choice([
                "syscall", "break", "ov_add", "ov_sub", "ov_addi",
                "trap_r", "trap_i", "ri_probe", "align_fault",
            ])
            if sub == "syscall":
                lines.append(f"    syscall {rng.randint(0, 63)}")
            elif sub == "break":
                lines.append(f"    break  {rng.randint(0, 63)}")
            elif sub == "ov_add":
                lines.append(f"    add    {rd}, {rs}, {rt}")
            elif sub == "ov_sub":
                lines.append(f"    sub    {rd}, {rs}, {rt}")
            elif sub == "ov_addi":
                lines.append(f"    addi   {rd}, {rs}, {simm16}")
            elif sub == "trap_r":
                top = rng.choice(["teq", "tne", "tge", "tgeu", "tlt", "tltu"])
                lines.append(f"    {top:<6s} {rs}, {rt}, {rng.randint(0, 31)}")
            elif sub == "trap_i":
                top = rng.choice(["teqi", "tnei", "tgei", "tgeiu", "tlti", "tltiu"])
                lines.append(f"    {top:<6s} {rs}, {simm16}")
            elif sub == "ri_probe":
                # Architecturally unallocated MIPS32 R2 encodings that raise RI
                # (ExcCode=10) consistently on both RTL and QEMU 24Kc/24Kf.
                ri_word = rng.choice([
                    0x7000003E,  # SPECIAL2 unallocated funct=0x3e (avoid 0x3f=SDBBP)
                    0x7C00003F,  # SPECIAL3 unallocated funct=0x3f
                    0xFC000000,  # unallocated major opcode 6'b111111
                    0x04070000,  # REGIMM unallocated rt=7
                ])
                lines.append(f"    .word  0x{ri_word:08x} /* RI negative probe */")
            else:
                fop = rng.choice([
                    f"lw     {rt}, {rng.randrange(0, 240, 4) + rng.choice([1, 2, 3])}($s0)",
                    f"lh     {rt}, {rng.randrange(0, 240, 2) + 1}($s0)",
                    f"sw     {rt}, {rng.randrange(0, 240, 4) + rng.choice([1, 2, 3])}($s0)",
                    f"sh     {rt}, {rng.randrange(0, 240, 2) + 1}($s0)",
                ])
                lines.append(f"    {fop}")
        elif kind == "fpu":
            double_pool = ALL_FPRS if fr1_active else EVEN_FPRS
            fs_s, ft_s, fd_s, fr_s = (rng.choice(ALL_FPRS) for _ in range(4))
            fs_d, ft_d, fd_d, fr_d = (rng.choice(double_pool) for _ in range(4))
            fsub = rng.choice([
                "arith_s", "arith_d", "fma_cop1x", "mem_scalar", "mem_cop1x",
                "cvt", "cmp_br", "cond_mov", "xfer_fcsr",
            ])
            if fsub == "arith_s":
                # Include odd single-precision FPRs in both FR=0 and FR=1
                if rng.random() < 0.5:
                    fd_s, fs_s, ft_s = rng.choice(ODD_FPRS), rng.choice(ALL_FPRS), rng.choice(ODD_FPRS)
                fop = rng.choice(["add.s", "sub.s", "mul.s", "abs.s", "neg.s", "mov.s"])
                if fop in ("abs.s", "neg.s", "mov.s"):
                    lines.append(f"    {fop:<6s} {fd_s}, {fs_s}")
                else:
                    lines.append(f"    {fop:<6s} {fd_s}, {fs_s}, {ft_s}")
            elif fsub == "arith_d":
                fop = rng.choice(["add.d", "sub.d", "mul.d", "abs.d", "neg.d", "mov.d"])
                if fop in ("abs.d", "neg.d", "mov.d"):
                    lines.append(f"    {fop:<6s} {fd_d}, {fs_d}")
                else:
                    lines.append(f"    {fop:<6s} {fd_d}, {fs_d}, {ft_d}")
            elif fsub == "fma_cop1x":
                if rng.random() < 0.5:
                    fop = rng.choice(["madd.s", "msub.s", "nmadd.s", "nmsub.s"])
                    lines.append(f"    {fop:<7s} {fd_s}, {fr_s}, {fs_s}, {ft_s}")
                else:
                    fop = rng.choice(["madd.d", "msub.d", "nmadd.d", "nmsub.d"])
                    lines.append(f"    {fop:<7s} {fd_d}, {fr_d}, {fs_d}, {ft_d}")
            elif fsub == "mem_scalar":
                fmop = rng.choice(["swc1", "lwc1", "sdc1", "ldc1"])
                if fmop in ("sdc1", "ldc1"):
                    off = rng.randrange(0, 248, 8)
                    lines.append(f"    {fmop:<6s} {ft_d}, {off}($s0)")
                else:
                    off = rng.randrange(0, 252, 4)
                    lines.append(f"    {fmop:<6s} {ft_s}, {off}($s0)")
            elif fsub == "mem_cop1x":
                r_idx = reg(rng)
                cop1x_mem_ops = ["lwxc1", "swxc1", "ldxc1", "sdxc1", "prefx"]
                if fr1_active:
                    # MIPS32 R2 defines LUXC1/SUXC1 as predictable only in FR=1.
                    cop1x_mem_ops.extend(["luxc1", "suxc1"])
                cmop = rng.choice(cop1x_mem_ops)
                if cmop in ("lwxc1", "swxc1"):
                    off = rng.randrange(0, 252, 4)
                    lines.append(f"    ori    {r_idx}, $zero, {off}")
                    lines.append(f"    {cmop:<6s} {ft_s}, {r_idx}($s0)")
                elif cmop in ("ldxc1", "sdxc1"):
                    off = rng.randrange(0, 248, 8)
                    lines.append(f"    ori    {r_idx}, $zero, {off}")
                    lines.append(f"    {cmop:<6s} {ft_d}, {r_idx}($s0)")
                elif cmop in ("luxc1", "suxc1"):
                    # LUXC1/SUXC1 ignore low 3 bits of EA; exercise unaligned low bits [2:0]
                    off = rng.randrange(0, 240, 8) + rng.randint(1, 7)
                    lines.append(f"    ori    {r_idx}, $zero, {off}")
                    lines.append(f"    {cmop:<6s} {ft_d}, {r_idx}($s0)")
                else:
                    off = rng.randrange(0, 240, 4)
                    lines.append(f"    ori    {r_idx}, $zero, {off}")
                    lines.append(f"    prefx  0, {r_idx}($s0)")
            elif fsub == "cvt":
                cvtop = rng.choice(["cvt.d.s", "cvt.s.d", "cvt.w.s", "cvt.w.d", "trunc.w.s", "trunc.w.d"])
                if cvtop == "cvt.d.s":
                    lines.append(f"    cvt.d.s {fd_d}, {fs_s}")
                elif cvtop == "cvt.s.d":
                    lines.append(f"    cvt.s.d {fd_s}, {fs_d}")
                elif cvtop in ("cvt.w.s", "trunc.w.s"):
                    lines.append(f"    {cvtop:<7s} {fd_s}, {fs_s}")
                    lines.append(f"    cvt.s.w {fd_s}, {fd_s}")
                else:
                    lines.append(f"    {cvtop:<7s} {fd_s}, {fs_d}")
                    lines.append(f"    cvt.d.w {fd_d}, {fd_s}")
            elif fsub == "cmp_br":
                lbl = f"fbr_skip_{lbl_id}"
                lbl_id += 1
                cc = rng.randint(0, 7)
                cop = rng.choice(["c.eq.s", "c.lt.s", "c.le.s", "c.un.s", "c.eq.d", "c.lt.d", "c.ule.d"])
                bop = rng.choice(["bc1t", "bc1f", "bc1tl", "bc1fl"])
                lhs, rhs = (fs_d, ft_d) if cop.endswith(".d") else (fs_s, ft_s)
                if cc == 0:
                    lines.append(f"    {cop:<7s} {lhs}, {rhs}")
                    lines.append(f"    {bop:<7s} {lbl}")
                else:
                    lines.append(f"    {cop:<7s} $fcc{cc}, {lhs}, {rhs}")
                    lines.append(f"    {bop:<7s} $fcc{cc}, {lbl}")
                lines.append(f"    addiu  {rd}, {rs}, 1")
                lines.append(f"    xori   {rd}, {rd}, 0x00ff")
                lines.append(f"{lbl}:")
            elif fsub == "cond_mov":
                cc = rng.randint(0, 7)
                cm = rng.choice(["movf_gpr", "movt_gpr", "movf.s", "movt.s", "movz.s", "movn.s", "movz.d", "movn.d"])
                if cm in ("movf_gpr", "movt_gpr"):
                    mnem = "movf" if cm == "movf_gpr" else "movt"
                    lines.append(f"    {mnem:<6s} {rd}, {rs}, $fcc{cc}")
                elif cm in ("movf.s", "movt.s"):
                    lines.append(f"    {cm:<6s} {fd_s}, {fs_s}, $fcc{cc}")
                elif cm in ("movz.s", "movn.s"):
                    lines.append(f"    {cm:<6s} {fd_s}, {fs_s}, {rt}")
                else:
                    lines.append(f"    {cm:<6s} {fd_d}, {fs_d}, {rt}")
            else:
                rm = rng.randint(0, 3)
                fs_bit = rng.choice([0, 1]) << 24
                ctrl_val = fs_bit | rm
                lines.append(f"    lui    {rt}, 0x{(ctrl_val >> 16) & 0xffff:04x}")
                lines.append(f"    ori    {rt}, {rt}, 0x{ctrl_val & 0xffff:04x}")
                lines.append(f"    ctc1   {rt}, $31")
                alias_reg = rng.choice(["$0", "$25", "$26", "$28", "$31"])
                lines.append(f"    cfc1   {rd}, {alias_reg}")
                if fr1_active:
                    lines.append(f"    mfhc1  {rs}, {fs_d}")

    if fr1_active:
        set_fr_mode(False)

    lines += [
        "    /* Standard differential completion mailbox */",
        "    lui   $t0, 0xa000",
        "    ori   $t0, $t0, 0xfffc",
        "    lui   $t1, 0xdead",
        "    ori   $t1, $t1, 0xbeef",
        "    sw    $t1, 0($t0)",
        "1:",
        "    b     1b",
        "    nop",
        "",
        "    .section .data",
        "    .align 3",
        "scratch_buf:",
        "    .space 256",
        "",
    ]
    return "\n".join(lines)


GPRS_INDEX = {
    "$v0": 2, "$v1": 3,
    "$a0": 4, "$a1": 5, "$a2": 6, "$a3": 7,
    "$t0": 8, "$t1": 9, "$t2": 10, "$t3": 11, "$t4": 12, "$t5": 13, "$t6": 14, "$t7": 15,
    "$s1": 17, "$s2": 18, "$s3": 19, "$s4": 20, "$s5": 21, "$s6": 22, "$s7": 23,
    "$t8": 24, "$t9": 25,
}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--count", type=int, default=200)
    parser.add_argument("--no-exceptions", action="store_true")
    parser.add_argument("--enable-fpu", action="store_true")
    parser.add_argument("--no-llsc", action="store_true")
    parser.add_argument("--no-fr1", action="store_true")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as fh:
        fh.write(
            generate_program(
                args.seed,
                args.count,
                enable_exceptions=not args.no_exceptions,
                enable_fpu=args.enable_fpu,
                enable_llsc=not args.no_llsc,
                enable_fr1=not args.no_fr1,
            )
        )


if __name__ == "__main__":
    main()
