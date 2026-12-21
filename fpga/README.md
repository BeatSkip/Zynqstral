# FPGA (PL) — Vivado project

This directory holds the Vivado project for the Zynq-7020's programmable
logic (Artix-7 fabric).

## Getting started

1. Install **Vivado HL WebPACK** (free, supports XC7Z020):
   <https://www.xilinx.com/support/download.html>

2. Create a new project:
   - Part: `xc7z020clg400-1` (common Zynq-7020 package — check your board)
   - Or use your board vendor's board files if available (e.g. Digilent,
     Avnet, MicroZed)

3. Create a **Block Design** with the `ZYNQ7 Processing System` IP.
   - Run **Block Automation** to apply board presets (DDR, UART, etc.)
   - Add your custom PL peripherals (AXI GPIO, DMA, custom IP, etc.)

4. Generate the bitstream (`system.bit`) and export hardware (`.xsa`)
   for Vitis.

## Files to commit

- `*.tcl` — Vivado project generation scripts (recommended over committing
  the GUI project)
- `*.xdc` — constraints files (pin assignments, timing)
- Block design `.bd` sources if not using TCL

## Files to gitignore

- `*.xpr`, `*.hw`, `*.bit`, `*.ltx`, `*.mmi`, `*.rpt`, `*.dcp`
- `.vivado/` cache directories

See the top-level `.gitignore` — these are already covered.
