#!/usr/bin/env bash
# Install Editor on Fire (Windows build) under Wine on Debian / Ubuntu.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOWNLOADS_DIR="${SCRIPT_DIR}/downloads"
EOF_DIR="${SCRIPT_DIR}/eof-windows"
PREFIX_DIR="${SCRIPT_DIR}/prefix"
WINEPREFIX="${PREFIX_DIR}"
export WINEPREFIX
export WINEARCH=win64

FROM_DOWNLOADS_ONLY=0
if [[ "${1:-}" == "--from-downloads" ]]; then
  FROM_DOWNLOADS_ONLY=1
fi

die() { echo "ERROR: $*" >&2; exit 1; }
info() { echo "==> $*"; }
ok() { echo "OK: $*"; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || return 1
}

is_debian_like() {
  [[ -f /etc/debian_version ]] && return 0
  if [[ -f /etc/os-release ]]; then
    grep -qiE 'debian|ubuntu|linuxmint|pop|elementary' /etc/os-release && return 0
  fi
  return 1
}

install_wine() {
  if need_cmd wine && need_cmd wineserver; then
    ok "Wine already installed: $(wine --version 2>/dev/null || true)"
    return 0
  fi

  info "Installing Wine (needs sudo)…"
  if ! is_debian_like; then
    die "This script targets Debian/Ubuntu. Install Wine yourself, then re-run."
  fi

  sudo dpkg --add-architecture i386 || true
  sudo apt-get update
  # wine / wine64 / wine32 names vary slightly by release
  if ! sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
      wine wine64 wine32 winetricks cabextract unzip p7zip-full curl ca-certificates 2>/dev/null; then
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
      wine wine64 winetricks cabextract unzip p7zip-full curl ca-certificates \
      || die "apt could not install Wine. See README."
  fi

  need_cmd wine || die "wine still missing after apt install"
  ok "Wine installed: $(wine --version)"
}

init_prefix() {
  info "Creating private Wine prefix at: ${WINEPREFIX}"
  mkdir -p "${WINEPREFIX}"
  # Quiet first-run
  wineboot -u >/dev/null 2>&1 || wineboot >/dev/null 2>&1 || true
  # Prefer Win10 behavior for modern Wine
  if need_cmd winetricks; then
    winetricks -q win10 >/dev/null 2>&1 || true
  fi
  ok "Wine prefix ready"
}

find_zips() {
  mkdir -p "${DOWNLOADS_DIR}"
  mapfile -t ZIPS < <(find "${DOWNLOADS_DIR}" -maxdepth 1 -type f \( -iname '*.zip' -o -iname '*.7z' \) 2>/dev/null | sort)
  if [[ ${#ZIPS[@]} -eq 0 ]]; then
    return 1
  fi
  return 0
}

prompt_for_zips() {
  mkdir -p "${DOWNLOADS_DIR}"
  cat <<EOF

----------------------------------------------------------
Download the OFFICIAL Windows Editor on Fire files:

  https://ignition4.customsforge.com/eof

You need:
  1) Windows release candidate zip (contains eof.exe)
  2) Latest Windows hotfix zip (extract OVER the RC)

Put BOTH zip files into:

  ${DOWNLOADS_DIR}

Then press Enter here to continue (or Ctrl+C to abort).
----------------------------------------------------------
EOF
  read -r _
  find_zips || die "No zip files found in ${DOWNLOADS_DIR}"
}

extract_all_zips() {
  info "Extracting EoF Windows files into ${EOF_DIR}"
  rm -rf "${EOF_DIR}"
  mkdir -p "${EOF_DIR}"

  local z
  for z in "${ZIPS[@]}"; do
    info "Extracting: $(basename "$z")"
    case "${z,,}" in
      *.7z)
        if need_cmd 7z; then
          7z x -y -o"${EOF_DIR}" "$z" >/dev/null
        else
          die "Need p7zip-full for .7z: $z"
        fi
        ;;
      *)
        unzip -o -q "$z" -d "${EOF_DIR}"
        ;;
    esac
  done

  # If everything landed in a single subfolder, flatten one level
  local exe
  exe="$(find "${EOF_DIR}" -type f -iname 'eof.exe' | head -n 1 || true)"
  if [[ -z "${exe}" ]]; then
    die "eof.exe not found after extract. Wrong zips? Need Windows RC + hotfix."
  fi

  # Prefer directory that contains eof.exe as run root
  local exedir
  exedir="$(cd "$(dirname "${exe}")" && pwd)"
  if [[ "${exedir}" != "${EOF_DIR}" ]]; then
    # Move contents of that dir up if RC nested a folder
    if [[ "$(find "${EOF_DIR}" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1 ]]; then
      local only
      only="$(find "${EOF_DIR}" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
      if [[ -n "${only}" ]]; then
        shopt -s dotglob
        mv "${only}"/* "${EOF_DIR}/" 2>/dev/null || true
        rmdir "${only}" 2>/dev/null || true
        shopt -u dotglob
      fi
    fi
  fi

  exe="$(find "${EOF_DIR}" -type f -iname 'eof.exe' | head -n 1 || true)"
  [[ -n "${exe}" ]] || die "eof.exe missing after flatten"
  ok "Found: ${exe}"
}

write_desktop_entry() {
  local desktop="${HOME}/.local/share/applications/editor-on-fire.desktop"
  mkdir -p "$(dirname "${desktop}")"
  cat > "${desktop}" <<EOF
[Desktop Entry]
Type=Application
Name=Editor on Fire
Comment=Rhythm game chart editor (Wine)
Exec=${SCRIPT_DIR}/run-eof.sh
Path=${SCRIPT_DIR}
Terminal=false
Categories=AudioVideo;Audio;
EOF
  ok "Desktop entry: ${desktop}"
}

main() {
  echo "Editor on Fire — Debian/Ubuntu installer (Wine)"
  echo "Install root: ${SCRIPT_DIR}"
  echo

  if [[ "${FROM_DOWNLOADS_ONLY}" -eq 0 ]]; then
    install_wine
    init_prefix
  else
    need_cmd wine || die "Wine not installed. Run without --from-downloads first."
    [[ -d "${WINEPREFIX}" ]] || init_prefix
  fi

  if ! find_zips; then
    prompt_for_zips
    find_zips || die "Still no zips in ${DOWNLOADS_DIR}"
  else
    ok "Using zips already in downloads/"
  fi

  extract_all_zips

  # Smoke: ensure wine can see the exe
  local exe
  exe="$(find "${EOF_DIR}" -type f -iname 'eof.exe' | head -n 1)"
  chmod +x "${SCRIPT_DIR}/run-eof.sh" 2>/dev/null || true

  cat > "${SCRIPT_DIR}/.eof-config" <<EOF
WINEPREFIX=${WINEPREFIX}
EOF_DIR=${EOF_DIR}
EOF_EXE=${exe}
EOF

  echo
  ok "Install complete."
  echo
  echo "Launch with:"
  echo "  ${SCRIPT_DIR}/run-eof.sh"
  echo

  if [[ -t 0 ]]; then
    read -r -p "Create a desktop menu entry? [y/N] " ans || true
    if [[ "${ans:-}" =~ ^[Yy]$ ]]; then
      write_desktop_entry
    fi
  fi

  echo "Done."
}

main "$@"
