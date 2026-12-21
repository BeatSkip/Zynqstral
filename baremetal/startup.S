/*
 * startup.S — Cortex-A9 startup code for Zynq-7020 (XC7Z020)
 *
 * Sets up the vector table, invalidates caches, configures the stack
 * pointer, and branches to main().
 *
 * Target: ARMv7-A (Cortex-A9), runs from DDR at 0x00100000.
 */

.section .vector_table, "ax"
.global _vector_table

_vector_table:
    ldr pc, =_reset_handler      /* 0x00: Reset          */
    ldr pc, =_undefined_handler  /* 0x04: Undefined instr */
    ldr pc, =_swi_handler        /* 0x08: SVC / SWI       */
    ldr pc, =_prefetch_handler   /* 0x0C: Prefetch abort  */
    ldr pc, =_data_handler       /* 0x10: Data abort      */
    ldr pc, =_unused_handler     /* 0x14: Reserved        */
    ldr pc, =_irq_handler        /* 0x18: IRQ             */
    ldr pc, =_fiq_handler        /* 0x1C: FIQ             */

.section .text.boot, "ax"
.global _reset_handler

_reset_handler:
    /* Set CPU to SVC mode, disable IRQ/FIQ */
    mrs r0, cpsr
    bic r0, r0, #0x1F
    orr r0, r0, #0xD3
    msr cpsr, r0

    /* Invalidate L1 I-cache and D-cache */
    mov r0, #0
    mcr p15, 0, r0, c7, c5, 0     /* Invalidate entire I-cache */
    mcr p15, 0, r0, c7, c6, 0     /* Invalidate entire D-cache */
    mcr p15, 0, r0, c7, c10, 4    /* Drain write buffer        */

    /* Disable MMU, caches, branch prediction */
    mrc p15, 0, r0, c1, c0, 0
    bic r0, r0, #(1 << 0)         /* MMU off                   */
    bic r0, r0, #(1 << 2)         /* D-cache off               */
    bic r0, r0, #(1 << 12)        /* I-cache off               */
    bic r0, r0, #(1 << 11)        /* Branch prediction off     */
    mcr p15, 0, r0, c1, c0, 0

    /* Set VBAR to our vector table */
    ldr r0, =_vector_table
    mcr p15, 0, r0, c12, c0, 0

    /* Set up stack pointer (top of 1MB stack region in DDR) */
    ldr sp, =_stack_top

    /* Clear .bss */
    ldr r0, =_bss_start
    ldr r1, =_bss_end
    mov r2, #0
1:
    cmp r0, r1
    strlo r2, [r0], #4
    blo 1b

    /* Branch to main */
    bl main

    /* main() returned — hang */
hang:
    wfe
    b hang

/* Default exception handlers — just hang */
_undefined_handler:
_prefetch_handler:
_data_handler:
_unused_handler:
_irq_handler:
_fiq_handler:
_swi_handler:
    b hang
