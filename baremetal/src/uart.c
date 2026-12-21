/*
 * uart.c — Zynq-7020 PS UART (Cadence) driver implementation
 */

#include "uart.h"

/* IO register access helpers */
#define REG32(addr)  (*(volatile uint32_t *)(addr))

/* Zynq-7000 UART is clocked from IO_PLL / CPU_1XCLK.
 * Default after bootrom: UART_REF_CLK = 50 MHz (from IO_PLL).
 * Formula: baud_rate = ref_clk / (baud_div * (baud_div_reg + 1))
 * Simplified for common case: use BRGR + CD register pair.
 */

#define UART_REF_CLK_HZ  50000000U

void uart_init(uint32_t base, uint32_t baudrate)
{
    uint32_t reg;
    uint32_t baud_div, cd;

    /* Disable TX/RX, reset FIFOs */
    REG32(base + UART_CR) = UART_CR_TXDIS | UART_CR_RXDIS |
                             UART_CR_RST_TX | UART_CR_RST_RX;

    /* Compute baud rate registers.
     * baudrate = ref_clk / (CD * (BDIV + 1))
     * Pick BDIV = 6 (common), solve for CD.
     */
    baud_div = 6;
    cd = UART_REF_CLK_HZ / (baudrate * (baud_div + 1));
    if (cd == 0) cd = 1;

    /* Mode register: 8N1, no parity, 1 stop bit, UART ref clk */
    REG32(base + UART_MR) = 0x00000020; /* 8-bit, no parity, 1 stop */

    /* Baud rate generator and divider */
    REG32(base + UART_BRGR)  = baud_div;
    REG32(base + UART_BAUDDIV) = cd;

    /* RX timeout: 8 character times (typical) */
    REG32(base + UART_RXRTOUT) = 8;

    /* Enable TX and RX */
    reg = REG32(base + UART_CR);
    reg |= UART_CR_TXEN | UART_CR_RXEN;
    reg &= ~(UART_CR_TXDIS | UART_CR_RXDIS);
    REG32(base + UART_CR) = reg;
}

void uart_putc(uint32_t base, char c)
{
    /* Wait until TX FIFO has space */
    while (REG32(base + UART_SR) & UART_SR_TXFULL)
        ;

    REG32(base + UART_FIFO) = (uint32_t)c;
}

void uart_puts(uint32_t base, const char *s)
{
    while (*s) {
        if (*s == '\n')
            uart_putc(base, '\r');
        uart_putc(base, *s++);
    }
}

char uart_getc(uint32_t base)
{
    /* Wait until RX FIFO has data */
    while (REG32(base + UART_SR) & UART_SR_RXEMPTY)
        ;

    return (char)(REG32(base + UART_FIFO) & 0xFF);
}

int uart_tstc(uint32_t base)
{
    return !(REG32(base + UART_SR) & UART_SR_RXEMPTY);
}
