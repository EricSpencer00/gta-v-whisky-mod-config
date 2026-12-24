# shellcheck shell=bash
# Shared by check-setup.sh, install-config.sh and play-gtav.sh.
# Must stay compatible with the bash 3.2 that ships with macOS.

GTA_ENV_NAMES="GTA_V_BOTTLE GTA_V_GAME_DIR GTA_V_WINE_ROOT GTA_V_SPARSEBUNDLE"

# Read $1/.env when present. Values that are already exported win.
load_env() {
  local file="${GTA_V_ENV_FILE:-$1/.env}" name saved=""
  if [ -f "$file" ]; then
    for name in $GTA_ENV_NAMES; do
      if [ -n "${!name:-}" ]; then
        saved="$saved $name=$(printf '%q' "${!name}")"
      fi
    done
    # shellcheck disable=SC1090
    . "$file"
    [ -z "$saved" ] || eval "$saved"
  fi
  GTA_V_WINE_ROOT="${GTA_V_WINE_ROOT:-$HOME/Library/Application Support/com.isaacmarovitz.Whisky/Libraries/Wine}"
}

# Wine 11 builds may ship only `wine`; older Whisky runtimes ship `wine64`.
find_wine() {
  local name
  for name in wine64 wine; do
    if [ -f "$GTA_V_WINE_ROOT/bin/$name" ] && [ -x "$GTA_V_WINE_ROOT/bin/$name" ]; then
      printf '%s\n' "$GTA_V_WINE_ROOT/bin/$name"
      return 0
    fi
  done
  return 1
}

sha256_of() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | cut -d' ' -f1
  else
    sha256sum "$1" | cut -d' ' -f1
  fi
}
