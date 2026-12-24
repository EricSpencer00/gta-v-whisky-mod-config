#!/bin/bash
# Check the GTA V setup without starting Wine or changing any file.
# Exit status: 0 = ready (warnings allowed), 1 = something required is missing.
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

case "${1:-}" in
  '') ;;
  -h|--help) echo "usage: check-setup.sh   (reads .env; exported values win)"; exit 0 ;;
  *) echo "unknown option: $1" >&2; exit 2 ;;
esac

failures=0
ok()   { echo "OK    $*"; }
warn() { echo "WARN  $*"; }
fail() { echo "FAIL  $*" >&2; failures=$((failures + 1)); }

SUPPORTED_SHV=126be57ca9dca00e471f9de611766009c900aad88f89ae6c2926ec62e5aaeb4f

load_env "$ROOT"

# --- Wine runtime -----------------------------------------------------------
if wine_bin=$(find_wine); then
  ok "Wine: $wine_bin"
else
  fail "no executable wine64 or wine in $GTA_V_WINE_ROOT/bin (set GTA_V_WINE_ROOT)"
fi

# --- Bottle -----------------------------------------------------------------
if [ -z "${GTA_V_BOTTLE:-}" ]; then
  fail "GTA_V_BOTTLE is not set (copy env.example to .env)"
elif [ ! -d "$GTA_V_BOTTLE/drive_c" ]; then
  fail "GTA_V_BOTTLE is not a Wine bottle (no drive_c): $GTA_V_BOTTLE"
elif [ ! -f "$GTA_V_BOTTLE/drive_c/Program Files/Rockstar Games/Launcher/Launcher.exe" ]; then
  fail "Rockstar Games Launcher is not installed in this bottle"
else
  ok "bottle and Rockstar Games Launcher"
fi

# --- Game folder ------------------------------------------------------------
game="${GTA_V_GAME_DIR:-}"
if [ -z "$game" ]; then
  fail "GTA_V_GAME_DIR is not set (copy env.example to .env)"
elif [ ! -f "$game/GTA5.exe" ]; then
  if [ ! -d "$game" ] && [ -n "${GTA_V_SPARSEBUNDLE:-}" ]; then
    fail "game folder is not mounted; run: hdiutil attach \"$GTA_V_SPARSEBUNDLE\" -nobrowse"
  else
    fail "GTA5.exe not found in GTA_V_GAME_DIR: $game"
  fi
else
  ok "GTA5.exe"

  if [ ! -f "$game/commandline.txt" ]; then
    fail "commandline.txt is missing from the game folder (run install-config.sh)"
  elif ! tr -d '\r' < "$game/commandline.txt" | grep -Eqi '(^|[[:space:]])-nobattleye([[:space:]]|$)'; then
    warn "commandline.txt has no -nobattleye; BattlEye does not run under Wine"
  else
    ok "commandline.txt"
  fi

  if [ ! -f "$game/dxmt.conf" ]; then
    fail "dxmt.conf is missing from the game folder (run install-config.sh)"
  else
    ok "dxmt.conf"
    # DXMT ignores options it does not know, without an error. Every option name
    # is a plain string in its DLLs, so look there instead of trusting a version.
    dll=""
    for dir in "$GTA_V_WINE_ROOT/lib/wine/x86_64-windows" \
               "${GTA_V_BOTTLE:-}/drive_c/windows/system32"; do
      if [ -f "$dir/d3d11.dll" ] && LC_ALL=C grep -aqF 'd3d11.preferredMaxFrameRate' "$dir/d3d11.dll"; then
        dll="$dir/d3d11.dll"
        break
      fi
    done
    if [ -z "$dll" ]; then
      warn "no DXMT d3d11.dll found in the runtime or bottle; dxmt.conf may have no effect"
    else
      ok "DXMT: $dll"
      while IFS= read -r key; do
        [ -n "$key" ] || continue
        if ! LC_ALL=C grep -aqF "$key" "$dll" &&
           ! { [ -f "${dll%/*}/dxgi.dll" ] && LC_ALL=C grep -aqF "$key" "${dll%/*}/dxgi.dll"; }; then
          warn "this DXMT build does not know '$key' and will ignore it"
        fi
      done <<EOF
$(tr -d '\r' < "$game/dxmt.conf" | sed -n 's/^[[:space:]]*\([A-Za-z0-9_.]*\)[[:space:]]*=.*/\1/p')
EOF
    fi
  fi

  # --- Optional mods --------------------------------------------------------
  if [ -f "$game/ScriptHookV.dll" ]; then
    if [ ! -f "$game/dinput8.dll" ]; then
      warn "ScriptHookV.dll is present without dinput8.dll; ASI mods will not load"
    fi
    if [ ! -f "$game/000_WhiskyFiberFix.asi" ]; then
      warn "ScriptHookV.dll is present without 000_WhiskyFiberFix.asi; Story Mode may stall while loading"
    elif [ "$(sha256_of "$game/ScriptHookV.dll")" != "$SUPPORTED_SHV" ]; then
      warn "ScriptHookV.dll is not the build the fiber fix supports; the fix will refuse to load"
    else
      ok "ScriptHookV.dll matches the fiber fix"
    fi
  fi
fi

if [ "$failures" -gt 0 ]; then
  echo "NOT READY: $failures problem(s)" >&2
  exit 1
fi
echo "READY: required files are in place (this does not test the game itself)"
