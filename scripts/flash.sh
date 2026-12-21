#!/usr/bin/env bash
# flash.sh — Load baremetal firmware onto Zynq-7020 via JTAG (OpenOCD)
#
# Usage:
#   ./scripts/flash.sh [path-to-elf] [interface-config]
#
# Defaults:
#   ELF:        build/baremetal.elf
#   Interface:  Digilent HS1 (change for your JTAG probe)
#
# Common interface configs in /usr/share/openocd/scripts/interface/:
#   ftdi/digilent-hs1.cfg       — Digilent HS1
#   ftdi/digilent-hs2.cfg       — Digilent HS2
#   ftdi/digilent-hs3.cfg       — Digilent HS3
#   xilinx/xvc.cfg              — Xilinx Virtual Cable
#   ftdi/olimex-arm-usb-tiny-h.cfg — Olimex ARM-USB-TINY-H

set -euo pipefail

ELF="${1:-build/baremetal.elf}"
IFACE="${2:-ftdi/digilent-hs1.cfg}"
ENTRY="${3:-0x00100000}"

if [ ! -f "${ELF}" ]; then
    echo "Error: ${ELF} not found. Run 'make -C baremetal' first." >&2
    exit 1
fi

echo "Flashing ${ELF} via ${IFACE}, entry point ${ENTRY}"

openocd \
    -f "interface/${IFACE}" \
    -f target/zynq_7000.cfg \
    -c "init; targets; load_image ${ELF}; resume ${ENTRY}; shutdown"

echo "Done."
