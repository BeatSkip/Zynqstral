#!/usr/bin/env bash
# Source this file to set up the Zynq-7020 cross-compile environment.
# Usage:  source scripts/setup_env.sh

_ZYNQSTRAL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ── Cross-compiler triplet ────────────────────────────────────────────────
export CROSS_COMPILE_BAREMETAL="arm-none-eabi-"
export CROSS_COMPILE_LINUX="arm-linux-gnueabihf-"
export ARCH=arm

# ── Xilinx tools (uncomment and adjust if installed) ──────────────────────
# XILINX_VIVADO="/opt/Xilinx/Vivado/2024.1"
# XILINX_VITIS="/opt/Xilinx/Vitis/2024.1"
# [ -f "${XILINX_VIVADO}/settings64.sh" ] && source "${XILINX_VIVADO}/settings64.sh"
# [ -f "${XILINX_VITIS}/settings64.sh" ]  && source "${XILINX_VITIS}/settings64.sh"

# ── Build output ──────────────────────────────────────────────────────────
export ZYNQSTRAL_BUILD="${_ZYNQSTRAL_ROOT}/build"
mkdir -p "${ZYNQSTRAL_BUILD}"

# ── Path ──────────────────────────────────────────────────────────────────
export PATH="${_ZYNQSTRAL_ROOT}/scripts:${PATH}"

echo "zynqstral environment ready."
echo "  BAREMETAL cross: ${CROSS_COMPILE_BAREMETAL}gcc"
echo "  LINUX    cross: ${CROSS_COMPILE_LINUX}gcc"
echo "  Build dir:      ${ZYNQSTRAL_BUILD}"
