OUTPUT_ARCH(mips)
ENTRY(_start)

MEMORY
{
    SRAM (rwx) : ORIGIN = 0x00000000, LENGTH = 64K
    SPI  (rx)  : ORIGIN = 0x10000000, LENGTH = 16M
}

SECTIONS
{
    . = ORIGIN(SRAM);

    /DISCARD/ : {
        *(.note.gnu.build-id)
        *(.MIPS.abiflags)
        *(.reginfo)
    }

    .text.init : {
        *(.text.init)
    } > SRAM

    .except 0x0180 : {
        *(.except_vector)
    } > SRAM

    .debug_vec 0x0480 : {
        *(.debug_vector)
    } > SRAM

    .text 0x0600 : {
        *(.text .text.*)
    } > SRAM

    .rodata : {
        *(.rodata .rodata.*)
    } > SRAM

    .data : {
        *(.data .data.*)
    } > SRAM

    .bss : {
        __bss_start = .;
        *(.bss .bss.*)
        *(COMMON)
        __bss_end = .;
    } > SRAM
}
