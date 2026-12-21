/*
 * uart.h — Zynq-7020 UART (PS UART0/1) driver
 *
 * The Zynq-7000 PS has two UART controllers (Cadence UART):
 *   UART0: 0xE0000000
 *   UART1: 0xE0001000
 */

#ifndef UART_H
#define UART_H

#include <stdint.h>

#define UART0_BASE  0xE0000000
#define UART1_BASE  0xE0001000

/* Register offsets from UART base */
#define UART_CR       0x00  /* Control */
#define UART_MR       0x04  /* Mode */
#define UART_IER      0x08  /* Interrupt Enable */
#define UART_IDR      0x0C  /* Interrupt Disable */
#define UART_IMR      0x10  /* Interrupt Mask */
#define UART_ISR      0x14  /* Interrupt Status */
#define UART_BRGR     0x18  /* Baud Rate Generator */
#define UART_ROUTER   0x1C  /* Receive Timeout */
#define UART_RXRTOUT  0x1C
#define UART_RXWM     0x20  /* RX FIFO Watermark */
#define UART_TXWM     0x44  /* TX FIFO Watermark */
#define UART_SR       0x2C  /* Channel Status */
#define UART_FIFO     0x30  /* TX/RX FIFO */
#define UART_BAUDDIV  0x34  /* Baud Rate Divider */

/* Channel Status Register bits */
#define UART_SR_RXEMPTY  (1 << 1)
#define UART_SR_TXEMPTY  (1 << 3)
#define UART_SR_TXFULL   (1 << 4)

/* Control Register bits */
#define UART_CR_RXEN     (1 << 0)
#define UART_CR_RXDIS    (1 << 1)
#define UART_CR_TXEN     (1 << 2)
#define UART_CR_TXDIS    (1 << 3)
#define UART_CR_RST_RX   (1 << 6)
#define UART_CR_RST_TX   (1 << 7)

void uart_init(uint32_t base, uint32_t baudrate);
void uart_putc(uint32_t base, char c);
void uart_puts(uint32_t base, const char *s);
char uart_getc(uint32_t base);
int  uart_tstc(uint32_t base);

#endif /* UART_H */
