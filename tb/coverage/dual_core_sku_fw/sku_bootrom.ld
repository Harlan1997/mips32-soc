OUTPUT_ARCH(mips)
ENTRY(_start)

MEMORY
{
    BOOT_ROM (rx) : ORIGIN = 0xBFC00000, LENGTH = 64K
}

SECTIONS
{
    . = ORIGIN(BOOT_ROM);

    /DISCARD/ : {
        *(.note.gnu.build-id)
        *(.MIPS.abiflags)
        *(.reginfo)
        *(.comment)
        *(.eh_frame*)
    }

    .text.init ORIGIN(BOOT_ROM) : {
        KEEP(*(.text.init))
    } > BOOT_ROM

    .tlb_refill ORIGIN(BOOT_ROM) + 0x200 : {
        KEEP(*(.tlb_refill))
    } > BOOT_ROM

    .cache_err ORIGIN(BOOT_ROM) + 0x300 : {
        KEEP(*(.cache_err))
    } > BOOT_ROM

    .boot_exception ORIGIN(BOOT_ROM) + 0x380 : {
        KEEP(*(.boot_exception))
    } > BOOT_ROM

    .ejtag_debug ORIGIN(BOOT_ROM) + 0x480 : {
        KEEP(*(.ejtag_debug))
    } > BOOT_ROM

    .text ORIGIN(BOOT_ROM) + 0x500 : {
        *(.text*)
        *(.rodata*)
    } > BOOT_ROM
}
