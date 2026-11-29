    .section .debug_vector, "ax"
    .set noreorder
    .set noat
    .globl _ejtag_debug_handler

# Real MIPS32 EJTAG 4.10 Debug Exception Handler at 0x0000_0480
# Mailbox layout at 0x0000_F000 (kuseg SRAM):
#   +0x00: entry_count
#   +0x04: entry1_debug  (from SDBBP)
#   +0x08: entry1_depc
#   +0x0C: entry2_debug  (from DSS single-step)
#   +0x10: entry2_depc
#   +0x14: desave_echo
_ejtag_debug_handler:
    # Save $k0 in CP0 DESAVE (31,0) and verify DESAVE round-trip
    mtc0    $k0, $31, 0
    nop
    nop
    lui     $k0, 0x0000
    ori     $k0, $k0, 0xF000

    # Read entry_count
    lw      $k1, 0($k0)
    addiu   $k1, $k1, 1
    sw      $k1, 0($k0)

    # Check if this is entry #1 (SDBBP) or entry #2 (DSS single-step)
    addiu   $k1, $k1, -1
    bnez    $k1, _ejtag_entry2
    nop

_ejtag_entry1:
    # Read CP0 Debug (23,0) and DEPC (24,0)
    mfc0    $k1, $23, 0
    nop
    sw      $k1, 4($k0)

    mfc0    $k1, $24, 0
    nop
    sw      $k1, 8($k0)

    # Advance DEPC past SDBBP (+4) so DERET resumes at the next instruction
    addiu   $k1, $k1, 4
    mtc0    $k1, $24, 0
    nop

    # Enable Single-Step (Debug.SSt = bit 8 = 0x100)
    ori     $k1, $zero, 0x0100
    mtc0    $k1, $23, 0
    nop
    b       _ejtag_exit
    nop

_ejtag_entry2:
    # Read CP0 Debug (23,0) and DEPC (24,0) on Single-Step DSS trap
    mfc0    $k1, $23, 0
    nop
    sw      $k1, 12($k0)

    mfc0    $k1, $24, 0
    nop
    sw      $k1, 16($k0)

    # Disable Single-Step (Debug.SSt = 0) and advance DEPC past stepped inst (+4)
    mtc0    $zero, $23, 0
    nop
    addiu   $k1, $k1, 4
    mtc0    $k1, $24, 0
    nop

_ejtag_exit:
    # Read back DESAVE to confirm scratch preservation and restore $k0
    mfc0    $k1, $31, 0
    nop
    sw      $k1, 20($k0)
    move    $k0, $k1
    # DERET (COP0 CO funct=6'b011111 = 0x4200001F)
    .word   0x4200001F
    nop
