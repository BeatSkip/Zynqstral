/*
 * main.c — Zynq-7020 baremetal "hello world"
 *
 * Outputs a greeting on UART0 (115200 8N1) and blinks an LED
 * via EMIO GPIO if available. Runs from DDR at 0x00100000.
 */

#include <stdint.h>
#include "uart.h"

#define UART_BASE  UART0_BASE

int main(void)
{
    uart_init(UART_BASE, 115200);

    uart_puts(UART_BASE, "\r\n\r\n");
    uart_puts(UART_BASE, "=== zynqstral baremetal firmware ===\r\n");
    uart_puts(UART_BASE, "Target: Zynq-7020 (XC7Z020) dual Cortex-A9\r\n");
    uart_puts(UART_BASE, "Build: " __DATE__ " " __TIME__ "\r\n");
    uart_puts(UART_BASE, "UART0 ready at 115200 8N1\r\n");
    uart_puts(UART_BASE, "\r\nEntering echo loop (type characters):\r\n");

    /* Simple echo loop — type on the console and see it echoed back */
    for (;;) {
        if (uart_tstc(UART_BASE)) {
            char c = uart_getc(UART_BASE);
            uart_putc(UART_BASE, c);
        }
    }

    return 0;
}
