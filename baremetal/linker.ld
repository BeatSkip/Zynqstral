/*
 * linker.ld — Linker script for Zynq-7020 baremetal firmware
 *
 * Memory layout (typical Zynq-7020 board with 1GB DDR):
 *   0x00000000 - 0x000FFFFF : reserved (1MB, used by FSBL/bootrom)
 *   0x00100000 - 0x3FFFFFFF : DDR (firmware lives here)
 *   0xFFFC0000 - 0xFFFFFFFF : OCM (256KB on-chip memory)
 *
 * This script links the firmware at 0x00100000 in DDR.
 * Load via JTAG (XSCT/OpenOCD) or from SD card via FSBL/U-Boot.
 */

OUTPUT_ARCH(arm)
ENTRY(_vector_table)

MEMORY
{
    DDR  (rwx) : ORIGIN = 0x00100000, LENGTH = 64M
    OCM  (rwx) : ORIGIN = 0xFFFC0000, LENGTH = 256K
}

SECTIONS
{
    /* Vector table must be at the very start */
    .vector_table ORIGIN(DDR) :
    {
        KEEP(*(.vector_table))
    } > DDR

    .text :
    {
        *(.text.boot)
        *(.text)
        *(.text.*)
        *(.rodata)
        *(.rodata.*)
        *(.glue_7)
        *(.glue_7t)
    } > DDR

    .data :
    {
        _data_start = .;
        *(.data)
        *(.data.*)
        _data_end = .;
    } > DDR

    .bss (NOLOAD) :
    {
        _bss_start = .;
        *(.bss)
        *(.bss.*)
        *(COMMON)
        _bss_end = .;
    } > DDR

    /* Stack: 1MB at the top of our 64MB DDR region */
    .stack (NOLOAD) :
    {
        . = ALIGN(8);
        _stack_bottom = .;
        . = . + 1M;
        _stack_top = .;
    } > DDR

    /DISCARD/ :
    {
        *(.comment)
        *(.note.*)
        *(.ARM.attributes)
    }
}
