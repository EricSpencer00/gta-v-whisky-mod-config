#!/bin/bash
# Check the setup, then start GTA V Legacy through the Rockstar Games Launcher.
# Paths come from .env (see env.example); values already exported win.
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"
load_env "$ROOT"

if [ -n "${GTA_V_GAME_DIR:-}" ] && [ ! -d "$GTA_V_GAME_DIR" ] && [ -n "${GTA_V_SPARSEBUNDLE:-}" ]; then
  hdiutil attach "$GTA_V_SPARSEBUNDLE" -nobrowse
fi

"$ROOT/check-setup.sh"
WINE_BIN="$(find_wine)"

export WINEPREFIX="$GTA_V_BOTTLE"
export WINEMSYNC=1
export SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1
export SDL_JOYSTICK_MFI=0
export SDL_JOYSTICK_HIDAPI=1
export SDL_JOYSTICK_HIDAPI_XBOX=1
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:+$WINEDLLOVERRIDES;}d3dx11_43=n,b"
export WINEDEBUG=-all
export DYLD_FALLBACK_LIBRARY_PATH="$GTA_V_WINE_ROOT/lib:/usr/local/lib:/usr/lib"
export DXMT_CONFIG_FILE="$GTA_V_GAME_DIR/dxmt.conf"
# Only DXMT v0.40 up to (not including) v0.60 reads this. Newer builds always
# expose ID3D11Multithread and ignore it. Kept for old runtimes.
export DXMT_UNSUPPORTED_MTLAYER=1
export MVK_CONFIG_LOG_LEVEL=0

cd "$GTA_V_GAME_DIR"
exec "$WINE_BIN" 'C:\Program Files\Rockstar Games\Launcher\Launcher.exe' \
  -skipPatcherCheck -minmodeApp=gta5 -nobattleye
