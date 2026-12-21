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

## Xilinx proprietary tools (INSTALLED — Vitis Unified 2026.2)

Installed at `/opt/Xilinx/2026.2/` via `scripts/install_xilinx.sh`.
Total size: ~64GB installed + ~33GB downloads (cleaned up post-install).

### Verified working tools

| Tool | Path | Status | Purpose |
|------|------|--------|---------|
| `vivado` | `/opt/Xilinx/2026.2/Vivado/bin/vivado` | Works | FPGA bitstream generation |
| `bootgen` | `/opt/Xilinx/2026.2/Vivado/bin/bootgen` | Works | BOOT.bin creation from BIF |
| `vitis` | `/opt/Xilinx/2026.2/Vitis/bin/vitis` | GUI (needs display) | IDE for FSBL/BSP/projects |
| `xsct` | `/opt/Xilinx/2026.2/Vitis/bin/xsct` | **DISABLED in 2026.2** | Replaced by Vitis Python Console |

### Important: XSCT is disabled in 2026.2

AMD removed the traditional XSCT Tcl console in Vitis 2026.1+. Use instead:
- **Vitis Python Console** for script-based project creation and builds
- **Python-based XSDB** for debugging
- **Vitis GUI** for interactive development

See UG1400 for the Vitis Python console reference.

### Environment setup

```sh
source scripts/xilinx_env.sh
# or
source /opt/Xilinx/2026.2/Vivado/settings64.sh
```

### OS dependencies (auto-installed by install script)

- `xvfb` — virtual display for headless Vitis/XSCT
- `dbus-x11` — D-Bus session support
- `x11-utils` — provides `xlsclients`
- `en_US.UTF-8` locale — required by Vivado launcher

### Known warnings (harmless on Debian 12)

- "Debian (12) is not a supported host OS" — AMD only officially supports
  Ubuntu/RHEL. Tools work fine on Debian 12 with the dependencies above.

### PetaLinux Tools (optional, NOT installed)

- Download: same Xilinx page
- Wraps kernel + U-Boot + rootfs build for Zynq
- Heavy; only needed if you want a full embedded Linux stack

## Verify installation

```sh
source scripts/xilinx_env.sh

# Open-source tools
arm-linux-gnueabihf-gcc --version
arm-none-eabi-gcc --version
dtc --version
mkimage -V
openocd --version

# Xilinx tools
vivado -version    # Should print "vivado v2026.2 (64-bit)"
bootgen -help      # Should print "Bootgen v2026.2"
```
