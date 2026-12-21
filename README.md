# zynqstral

Firmware for a Zynq-7020 (XC7Z020) board — dual ARM Cortex-A9 PS + Artix-7 PL.

## Project layout

```
├── baremetal/          # Baremetal firmware for Cortex-A9 (PS side)
│   ├── src/            #   C sources
│   ├── include/        #   Headers
│   ├── startup.S       #   Cortex-A9 startup / vector table
│   ├── linker.ld       #   Linker script (DDR @ 0x00100000)
│   └── Makefile
├── linux/
│   ├── device-trees/   # Device tree sources (.dts)
│   └── u-boot/         # U-Boot configuration fragments
├── fpga/               # FPGA bitstream (Vivado project — see fpga/README.md)
├── boot/               # Boot image assembly (BIF files for Bootgen)
├── scripts/            # Environment setup, flashing helpers
├── docs/               # Toolchain and board documentation
└── build/              # Build output (gitignored)
```

## Quick start

```sh
source scripts/setup_env.sh   # set up cross-compile environment
make -C baremetal             # build baremetal firmware → build/baremetal.elf
```

## Toolchain

See [docs/toolchain.md](docs/toolchain.md) for the full list of required tools
and installation instructions.

### Already installed (open-source, via apt)

| Tool | Package | Purpose |
|------|---------|---------|
| `arm-linux-gnueabihf-gcc` | `gcc-arm-linux-gnueabihf` | Linux userspace cross-compiler (Cortex-A9, hardfloat) |
| `arm-none-eabi-gcc` | `gcc-arm-none-eabi` | Baremetal cross-compiler (Cortex-A9/R5) |
| `dtc` | `device-tree-compiler` | Device tree compiler |
| `mkimage` | `u-boot-tools` | U-Boot image tool |
| `openocd` | `openocd` | JTAG debugging / flashing |
| `qemu-system-arm` | `qemu-system-arm` | Emulation for testing |
| `gdb-multiarch` | `gdb-multiarch` | GDB with ARM support |

### Still needed (Xilinx proprietary)

- **Vivado Design Suite** — FPGA bitstream generation (PL side)
- **Vitis / XSCT** — FSBL, PMUFW, baremetal BSP, boot image creation
- **Bootgen** — stands alone or bundled with Vitis; creates `BOOT.bin`

See [docs/toolchain.md](docs/toolchain.md) for details.
