#!/usr/bin/env bash
#
# install_xilinx.sh — Headless install of AMD/Xilinx Vivado + Vitis 2026.2
# for Zynq-7020 (XC7Z020) development.
#
# Usage:
#   ./scripts/install_xilinx.sh [options] [installer.bin]
#
# Options:
#   --config-only    Generate the install config file and exit (no install)
#   --install-dir D  Installation directory (default: /opt/Xilinx)
#   --extract-dir D  Temporary extraction directory (default: /tmp/xilinx_installer)
#   -h, --help       Show this help
#
# Examples:
#   # Just generate the config file for review:
#   ./scripts/install_xilinx.sh --config-only
#
#   # Full headless install:
#   sudo ./scripts/install_xilinx.sh
#
#   # Custom install directory:
#   sudo ./scripts/install_xilinx.sh --install-dir /opt/Xilinx
#
# Notes:
#   - The uploaded installer is a WEB installer (476MB stub). The actual
#     tool payloads are downloaded during installation. Expect 15-40GB
#     of downloads depending on selected modules.
#   - A free AMD/Xilinx account may be required for payload downloads.
#   - Debian 12 is not officially supported by AMD — expect a warning.
#
set -euo pipefail

# ── Defaults ──────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

INSTALLER="${PROJECT_ROOT}/../FPGAs_AdaptiveSoCs_Unified_SDI_2026.2_1109_1430_Lin64.bin"
INSTALL_DIR="/opt/Xilinx"
EXTRACT_DIR="/tmp/xilinx_installer"
CONFIG_FILE="${SCRIPT_DIR}/xilinx_install_config.txt"
CONFIG_ONLY=0
VERSION="2026.2"

EDITION="Vitis Unified Software Platform"
PRODUCT="Vitis"

# Modules to enable for Zynq-7020 development.
# Everything else in the reference config will be deselected.
ENABLED_MODULES=(
    "Zynq-7000 All Programmable SoC"
    "Artix-7 FPGAs"
)

# ── Colors ────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }
log_step()  { echo -e "${BLUE}[STEP]${NC}  $*"; }

# ── Parse arguments ───────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
    case "$1" in
        --config-only)
            CONFIG_ONLY=1
            shift
            ;;
        --install-dir)
            INSTALL_DIR="$2"
            shift 2
            ;;
        --extract-dir)
            EXTRACT_DIR="$2"
            shift 2
            ;;
        -h|--help)
            head -35 "${BASH_SOURCE[0]}" | tail -32
            exit 0
            ;;
        -*)
            log_error "Unknown option: $1"
            exit 1
            ;;
        *)
            INSTALLER="$1"
            shift
            ;;
    esac
done

# ── Step 1: Validate installer ────────────────────────────────────────────
log_step "Step 1: Validating installer..."
if [ ! -f "${INSTALLER}" ]; then
    log_error "Installer not found: ${INSTALLER}"
    echo "Usage: $0 [--config-only] [--install-dir DIR] [installer.bin]"
    exit 1
fi
log_info "  Installer:  ${INSTALLER}"
log_info "  Install to: ${INSTALL_DIR}"
if [ "${CONFIG_ONLY}" = "1" ]; then
    log_info "  Mode:      config-only (no install)"
fi

# ── Step 2: Extract installer ─────────────────────────────────────────────
log_step "Step 2: Extracting installer to ${EXTRACT_DIR}..."
if [ -d "${EXTRACT_DIR}" ] && [ -f "${EXTRACT_DIR}/xsetup" ]; then
    log_info "  Already extracted, skipping."
else
    rm -rf "${EXTRACT_DIR}"
    mkdir -p "${EXTRACT_DIR}"
    "${INSTALLER}" --noexec --target "${EXTRACT_DIR}" 2>&1 | tail -2
    log_info "  Extracted successfully."
fi

XSETUP="${EXTRACT_DIR}/xsetup"
if [ ! -x "${XSETUP}" ]; then
    log_error "xsetup not found or not executable at ${XSETUP}"
    exit 1
fi

# ── Step 3: Generate reference config via ConfigGen ───────────────────────
log_step "Step 3: Generating reference config via ConfigGen..."
log_info "  ConfigGen is interactive; piping '1' to select Product 1 (Vitis)."

rm -f ~/.Xilinx/install_config.txt
# Pipe "1" to select the first product. ConfigGen asks one question:
# "Select a Product from the list:" — option 1 is "Vitis".
yes 1 | timeout 120 "${XSETUP}" -b ConfigGen 2>&1 \
    | grep -E 'Config file|Select a Product|Error|error' || true

REF_CONFIG="${HOME}/.Xilinx/install_config.txt"
if [ ! -s "${REF_CONFIG}" ]; then
    log_error "ConfigGen failed to produce a reference config."
    exit 1
fi
log_info "  Reference config: ${REF_CONFIG}"

# Verify the edition and product are what we expect
REF_EDITION=$(grep '^Edition=' "${REF_CONFIG}" | cut -d= -f2)
REF_PRODUCT=$(grep '^Product=' "${REF_CONFIG}" | cut -d= -f2)
log_info "  Edition: ${REF_EDITION}"
log_info "  Product: ${REF_PRODUCT}"

# ── Step 4: Build minimal Zynq-7020 config ────────────────────────────────
log_step "Step 4: Building minimal Zynq-7020 config..."

# Extract the full Modules line from the reference config
REF_MODULES=$(grep '^Modules=' "${REF_CONFIG}" | sed 's/^Modules=//')

# Rebuild the modules line: deselect everything, enable only what we need
MINIMAL_MODULES=""
ENABLED_COUNT=0
IFS=',' read -ra MODULE_ARRAY <<< "${REF_MODULES}"
for entry in "${MODULE_ARRAY[@]}"; do
    name="${entry%%:*}"
    name="$(echo "${name}" | xargs)"  # trim whitespace
    [ -z "${name}" ] && continue

    selected=0
    for enabled in "${ENABLED_MODULES[@]}"; do
        if [ "${name}" = "${enabled}" ]; then
            selected=1
            ENABLED_COUNT=$((ENABLED_COUNT + 1))
            break
        fi
    done

    if [ -n "${MINIMAL_MODULES}" ]; then
        MINIMAL_MODULES+=","
    fi
    MINIMAL_MODULES+="${name}:${selected}"
done

log_info "  Total modules in reference: ${#MODULE_ARRAY[@]}"
log_info "  Enabled modules (${ENABLED_COUNT}):"
echo "${MINIMAL_MODULES}" | tr ',' '\n' | grep ':1' | sed 's/^/    + /'

# Warn if expected modules were not found
for enabled in "${ENABLED_MODULES[@]}"; do
    if ! echo "${MINIMAL_MODULES}" | tr ',' '\n' | grep -q "^${enabled}:1$"; then
        log_warn "  Expected module not found in reference: ${enabled}"
    fi
done

# ── Step 5: Write the config file ─────────────────────────────────────────
log_step "Step 5: Writing config to ${CONFIG_FILE}..."

cat > "${CONFIG_FILE}" << EOF
#### Vitis Unified Software Platform Install Configuration ####
#### Target: Zynq-7020 (XC7Z020) — minimal device support ####
#### Generated by install_xilinx.sh on $(date) ####
Edition=${EDITION}

Product=${PRODUCT}

# Path where AMD FPGAs & Adaptive SoCs software will be installed.
Destination=${INSTALL_DIR}

# Choose the Products/Devices the you would like to install.
# Only Zynq-7000 and Artix-7 are enabled; everything else is deselected.
Modules=${MINIMAL_MODULES}

# Choose the post install scripts you'd like to run as part of the finalization step.
InstallOptions=Acquire or Manage a License Key:0

## Shortcuts and File associations ##
# Headless server — disable all shortcuts and file associations.
CreateProgramGroupShortcuts=0
ProgramGroupFolder=AMD Adaptive SoC and FPGA Tools
CreateDesktopShortcuts=0
CreateFileAssociation=0
EOF

log_info "  Config written: ${CONFIG_FILE}"

# ── Step 6: Exit if config-only mode ──────────────────────────────────────
if [ "${CONFIG_ONLY}" = "1" ]; then
    echo ""
    log_info "Config-only mode — skipping installation."
    echo ""
    echo "Review the config at: ${CONFIG_FILE}"
    echo ""
    echo "To install, run:"
    echo "  sudo $0 --install-dir ${INSTALL_DIR}"
    exit 0
fi

# ── Step 6b: Check AMD authentication ─────────────────────────────────────
log_step "Step 6b: Checking AMD authentication..."

# The web installer requires an auth token from AMD before downloading.
# Check if a token exists from a previous AuthTokenGen run.
AUTH_TOKEN_FILE="${HOME}/.Xilinx/authToken"
if [ -n "${AMD_USERNAME:-}" ] && [ -n "${AMD_PASSWORD:-}" ]; then
    log_info "  AMD credentials provided via environment — adding to config."
    # Append credentials to config file
    cat >> "${CONFIG_FILE}" << CREDEOF

# AMD account credentials for payload download
UserName=${AMD_USERNAME}
PassWord=${AMD_PASSWORD}
CREDEOF
    log_info "  Credentials added to config."
elif [ -f "${AUTH_TOKEN_FILE}" ] || find "${HOME}/.Xilinx" -name "*token*" -o -name "*auth*" 2>/dev/null | grep -q .; then
    log_info "  Auth token found."
else
    log_warn "  No AMD auth token found. The web installer requires authentication."
    echo ""
    echo "  To authenticate, run one of:"
    echo ""
    echo "  Option A — Interactive token generation:"
    echo "    ${XSETUP} -b AuthTokenGen"
    echo "    (enter your AMD/Xilinx account credentials when prompted)"
    echo ""
    echo "  Option B — Provide credentials via environment:"
    echo "    AMD_USERNAME=you@example.com AMD_PASSWORD=secret \\"
    echo "      sudo -E $0 --install-dir ${INSTALL_DIR}"
    echo ""
    echo "  Option C — Add credentials to the config file manually:"
    echo "    Edit ${CONFIG_FILE} and add:"
    echo "      UserName=your@email.com"
    echo "      PassWord=yourpassword"
    echo ""
    echo "  Don't have an AMD account? Create one free at:"
    echo "    https://www.xilinx.com/registration/create-user.html"
    echo ""
    exit 1
fi

# ── Step 7: Run headless install ──────────────────────────────────────────
log_step "Step 7: Running headless install..."
log_warn "  This is a WEB installer — payloads will be downloaded."
log_warn "  Actual download: ~33GB, installed size: ~64GB (observed on 2026.2)."
log_warn "  Expect 30-90 minutes for download + install."
echo ""

sudo mkdir -p "${INSTALL_DIR}"

log_info "  Starting batch install at $(date)"
sudo "${XSETUP}" \
    -a XilinxEULA,3rdPartyEULA \
    -b Install \
    -c "${CONFIG_FILE}"

INSTALL_EXIT=$?
log_info "  Install finished at $(date) (exit: ${INSTALL_EXIT})"

# ── Step 8: Verify installation ───────────────────────────────────────────
log_step "Step 8: Verifying installation..."

FOUND=0
for subdir in "${VERSION}/Vivado" "${VERSION}/Vitis"; do
    if [ -d "${INSTALL_DIR}/${subdir}" ]; then
        log_info "  Found: ${INSTALL_DIR}/${subdir}"
        FOUND=1
    fi
done

if [ "${FOUND}" = "0" ]; then
    log_warn "  No standard install directories found. Checking..."
    find "${INSTALL_DIR}" -maxfold 4 -name "settings64.sh" 2>/dev/null || true
fi

# ── Step 9: Create environment setup script ───────────────────────────────
log_step "Step 9: Creating environment setup script..."

ENV_SCRIPT="${SCRIPT_DIR}/xilinx_env.sh"
cat > "${ENV_SCRIPT}" << 'ENVEOF'
#!/usr/bin/env bash
# xilinx_env.sh — Source this to set up the Xilinx Vivado/Vitis environment.
# Generated by install_xilinx.sh

export XILINX_INSTALL_DIR="__INSTALL_DIR__"
export XILINX_VERSION="__VERSION__"

_SETTINGS=""
for _path in \
    "__INSTALL_DIR__/__VERSION__/Vivado/settings64.sh" \
    "__INSTALL_DIR__/__VERSION__/Vitis/settings64.sh" \
; do
    if [ -f "${_path}" ]; then
        _SETTINGS="${_path}"
        break
    fi
done

if [ -n "${_SETTINGS}" ]; then
    source "${_SETTINGS}"
    echo "Xilinx __VERSION__ environment loaded from ${_SETTINGS}"
else
    echo "Warning: settings64.sh not found under __INSTALL_DIR__" >&2
    return 1 2>/dev/null || exit 1
fi

for tool in vivado bootgen vitis xsct; do
    if command -v $tool >/dev/null 2>&1; then
        echo "  OK:      $tool"
    else
        echo "  MISSING: $tool" >&2
    fi
done
ENVEOF

# Substitute the actual values (using sed to avoid heredoc escaping issues)
sed -i "s|__INSTALL_DIR__|${INSTALL_DIR}|g; s|__VERSION__|${VERSION}|g" "${ENV_SCRIPT}"
chmod +x "${ENV_SCRIPT}"
log_info "  Environment script: ${ENV_SCRIPT}"

# ── Step 10: Install OS dependencies ─────────────────────────────────────
log_step "Step 10: Installing OS dependencies..."
sudo apt-get install -y -qq xvfb dbus-x11 x11-utils locales 2>&1 | tail -2
sudo sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
sudo locale-gen 2>&1 | tail -2

# ── Done ──────────────────────────────────────────────────────────────────
echo ""
log_info "Installation complete!"
echo ""
echo "To use the Xilinx tools:"
echo "  source ${ENV_SCRIPT}"
echo ""
echo "Verify with:"
echo "  vivado -version"
echo "  bootgen -help"
echo ""
log_warn "Note: XSCT is disabled in Vitis 2026.2 — use the Vitis Python Console instead."
log_warn "Note: Debian 12 is not officially supported by AMD — expect warnings."
