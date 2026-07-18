#!/usr/bin/env bash
# Launch Editor on Fire (Wine) — Debian / Ubuntu pack
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${SCRIPT_DIR}/.eof-config"

if [[ ! -f "${CONFIG}" ]]; then
  echo "EoF is not installed yet. Run:"
  echo "  ${SCRIPT_DIR}/install-eof.sh"
  exit 1
fi

# shellcheck disable=SC1090
source "${CONFIG}"

export WINEPREFIX="${WINEPREFIX}"
export WINEARCH="${WINEARCH:-win64}"

if [[ "${1:-}" == "--winecfg" ]]; then
  exec winecfg
fi

if [[ ! -f "${EOF_EXE}" ]]; then
  echo "eof.exe missing at: ${EOF_EXE}"
  echo "Re-run install-eof.sh"
  exit 1
fi

cd "$(dirname "${EOF_EXE}")"
exec wine "$(basename "${EOF_EXE}")" "$@"
