# Zynq-7020 Toolchain

Target: **XC7Z020** (Zynq-7000 SoC) — dual ARM Cortex-A9 MPCore (PS) + Artix-7
FPGA fabric (PL). 32-bit ARMv7-A, hardfloat.

## Open-source tools (installed via apt on Debian 12)

| Tool | Version | Purpose |
|------|---------|---------|
| `arm-linux-gnueabihf-gcc` | 12.x | Cross-compile Linux userspace apps for Cortex-A9 |
| `arm-none-eabi-gcc` | 12.x | Cross-compile baremetal firmware (no OS) |
| `arm-none-eabi-gdb` / `gdb-multiarch` | — | Debug baremetal / Linux apps |
| `dtc` | 1.6.x | Compile `.dts` → `.dtb` |
| `mkimage` | 2023.x | Wrap kernel/dtb/ramdisk into uImage for U-Boot |
| `openocd` | 0.12.x | JTAG debug + flash via Digilent/Xilinx cables |
| `qemu-system-arm` | 7.2 | Emulate `xilinx-zynq-a9` machine for testing |
| `dfu-util` | 0.11 | USB DFU firmware loading |

Install all of the above:

```sh
sudo apt-get install -y \
  build-essential cmake ninja-build \
  gcc-arm-linux-gnueabihf g++-arm-linux-gnueabihf \
  gcc-arm-none-eabi binutils-arm-none-eabi gdb-multiarch \
  device-tree-compiler u-boot-tools \
  openocd dfu-util qemu-system-arm \
  python3-dev python3-pip python3-venv \
  bison flex libssl-dev libncurses-dev libusb-1.0-0-dev \
  screen minicom git-lfs
```

## Xilinx proprietary tools (NOT yet installed)

These require a Xilinx account, accept a EULA, and are tens of GB. They are
**not** in the Debian repos.

### Vivado Design Suite (for FPGA bitstream)

- Download: <https://www.xilinx.com/support/download.html>
- Version: 2023.2 or 2024.1 recommended for Zynq-7000
- Edition: **Vivado HL WebPACK** is free and supports the XC7Z020
- Install to e.g. `/opt/Xilinx/Vivado/2024.1`
- After install: `source /opt/Xilinx/Vivado/2024.1/settings64.sh`

### Vitis Unified Platform (for FSBL, PMUFW, baremetal BSP)

- Bundled with Vivado or standalone: same download page
- Provides `xsct` (batch tool), Vitis IDE, Bootgen
- After install: `source /opt/Xilinx/Vitis/2024.1/settings64.sh`

### Bootgen (for BOOT.bin)

- Bundled with Vivado/Vitis (`bootgen` binary)
- Standalone install also available from Xilinx
- Consumes a `.bif` file (see `boot/boot.bif`) to produce `BOOT.bin`

### PetaLinux Tools (optional, for full Linux)

- Download: same Xilinx page
- Wraps kernel + U-Boot + rootfs build for Zynq
- Heavy; only needed if you want a full embedded Linux stack

## Verify installation

```sh
# Open-source tools
arm-linux-gnueabihf-gcc --version
arm-none-eabi-gcc --version
dtc --version
mkimage -V
openocd --version

# Xilinx tools (after sourcing settings64.sh)
vivado -version
xsct -version
bootgen -help
```
