#!/bin/bash
# Load values from env.example (copied to .env) before running this script.
set -eu

: "${GTA_V_BOTTLE:?Set GTA_V_BOTTLE to the Whisky bottle path}"
: "${GTA_V_GAME_DIR:?Set GTA_V_GAME_DIR to the GTA V Legacy folder}"

WINE_ROOT="${GTA_V_WINE_ROOT:-$HOME/Library/Application Support/com.isaacmarovitz.Whisky/Libraries/Wine}"

if [ ! -d "$GTA_V_GAME_DIR" ] && [ -n "${GTA_V_SPARSEBUNDLE:-}" ]; then
  hdiutil attach "$GTA_V_SPARSEBUNDLE" -nobrowse
fi

[ -f "$GTA_V_GAME_DIR/GTA5.exe" ] || {
  echo "GTA5.exe not found in GTA_V_GAME_DIR" >&2
  exit 1
}

export WINEPREFIX="$GTA_V_BOTTLE"
export WINEMSYNC=1
export SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1
export SDL_JOYSTICK_MFI=0
export SDL_JOYSTICK_HIDAPI=1
export SDL_JOYSTICK_HIDAPI_XBOX=1
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:+$WINEDLLOVERRIDES;}d3dx11_43=n,b"
export WINEDEBUG=-all
export DYLD_FALLBACK_LIBRARY_PATH="$WINE_ROOT/lib:/usr/local/lib:/usr/lib"
export DXMT_CONFIG_FILE="$GTA_V_GAME_DIR/dxmt.conf"
export DXMT_UNSUPPORTED_MTLAYER=1
export MVK_CONFIG_LOG_LEVEL=0

cd "$GTA_V_GAME_DIR"
exec "$WINE_ROOT/bin/wine64" 'C:\Program Files\Rockstar Games\Launcher\Launcher.exe' \
  -skipPatcherCheck -minmodeApp=gta5 -nobattleye
