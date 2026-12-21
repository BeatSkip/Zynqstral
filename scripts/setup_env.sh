#!/usr/bin/env bash
# Source this file to set up the Zynq-7020 cross-compile environment.
# Usage:  source scripts/setup_env.sh

_ZYNQSTRAL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ── Cross-compiler triplet ────────────────────────────────────────────────
export CROSS_COMPILE_BAREMETAL="arm-none-eabi-"
export CROSS_COMPILE_LINUX="arm-linux-gnueabihf-"
export ARCH=arm

# ── Xilinx tools (auto-loaded if installed) ───────────────────────────────
_XILINX_ENV="${_ZYNQSTRAL_ROOT}/scripts/xilinx_env.sh"
if [ -f "${_XILINX_ENV}" ]; then
    source "${_XILINX_ENV}" 2>/dev/null || true
fi

# ── Build output ──────────────────────────────────────────────────────────
export ZYNQSTRAL_BUILD="${_ZYNQSTRAL_ROOT}/build"
mkdir -p "${ZYNQSTRAL_BUILD}"

# ── Path ──────────────────────────────────────────────────────────────────
export PATH="${_ZYNQSTRAL_ROOT}/scripts:${PATH}"

echo "zynqstral environment ready."
echo "  BAREMETAL cross: ${CROSS_COMPILE_BAREMETAL}gcc"
echo "  LINUX    cross: ${CROSS_COMPILE_LINUX}gcc"
echo "  Build dir:      ${ZYNQSTRAL_BUILD}"
