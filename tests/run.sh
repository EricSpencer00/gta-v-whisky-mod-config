#!/bin/bash
# Fixture tests for the setup scripts. Needs no game, Wine, bottle or network.
# Set GTA_TEST_DXMT_DIR to a real DXMT x86_64-windows folder to also check
# dxmt.conf against those binaries.
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
unset GTA_V_BOTTLE GTA_V_GAME_DIR GTA_V_WINE_ROOT GTA_V_SPARSEBUNDLE WINEDLLOVERRIDES
passed=0 failed=0 n=0

t() { # t NAME COMMAND...
  local name="$1"; shift
  if "$@"; then passed=$((passed + 1)); echo "ok   $name"
  else failed=$((failed + 1)); echo "FAIL $name"; sed 's/^/     | /' "$F/out"; fi
}
# Run a repository script; keep its output and exit status.
run() { local s="$1"; shift; "$F/repo/$s" "$@" >"$F/out" 2>&1; status=$?; }
exits() { [ "$status" -eq "$1" ]; }
says() { grep -qF -- "$1" "$F/out"; }
silent() { ! says "$1"; }
no_wine() { [ ! -e "$F/wine-ran" ]; }
tree() { (cd "$F" && find game bottle -type f -exec cksum {} + | sort); }

# A fresh fixture with spaces and shell characters in the paths.
fixture() {
  n=$((n + 1)); F="$TMP/case $n"
  G="$F/game/Grand Theft \$Auto V"; B="$F/bottle"; W="$F/wine root"
  S="$B/drive_c/users/crossover/Documents/Rockstar Games/GTA V/settings.xml"
  mkdir -p "$F/repo" "$G" "$B/drive_c/users/crossover" "$B/drive_c/users/Public" \
    "$B/drive_c/Program Files/Rockstar Games/Launcher" "$W/bin" "$W/lib/wine/x86_64-windows"
  cp -R "$REPO/lib" "$REPO/config" "$REPO"/*.sh "$REPO"/*.command "$REPO"/*.txt "$REPO/dxmt.conf" "$F/repo/"
  : > "$G/GTA5.exe"
  : > "$B/drive_c/Program Files/Rockstar Games/Launcher/Launcher.exe"
  printf 'x\0d3d11.preferredMaxFrameRate\0d3d11.ignoreMapFlagNoWait\0d3d11.maxFeatureLevel\0' > "$W/lib/wine/x86_64-windows/d3d11.dll"
  cat > "$W/bin/wine64" <<EOF
#!/bin/bash
{ pwd; env; printf 'arg:%s\n' "\$@"; } > "$F/wine-ran"
EOF
  chmod +x "$W/bin/wine64"
  { printf 'GTA_V_BOTTLE=%q\n' "$B"; printf 'GTA_V_GAME_DIR=%q\n' "$G"; printf 'GTA_V_WINE_ROOT=%q\n' "$W"; } > "$F/repo/.env"
}
installed() { fixture; run install-config.sh; }

# --- installer ---
fixture; before="$(tree)"; run install-config.sh --dry-run
t "dry run succeeds" exits 0
t "dry run changes nothing" [ "$before" = "$(tree)" ]
t "dry run creates no folders" [ ! -e "$B/drive_c/users/crossover/Documents" ]
run install-config.sh
t "fresh install succeeds" exits 0
t "commandline.txt matches" cmp -s "$REPO/commandline.txt" "$G/commandline.txt"
t "dxmt.conf matches" cmp -s "$REPO/dxmt.conf" "$G/dxmt.conf"
t "settings.xml matches" cmp -s "$REPO/config/settings-low-latency.xml" "$S"
before="$(tree)"; run install-config.sh
t "rerun succeeds" exits 0
t "rerun changes nothing" [ "$before" = "$(tree)" ]

fixture; echo mine > "$G/dxmt.conf"; before="$(tree)"; run install-config.sh
t "conflict is refused" exits 1
t "conflict leaves no partial install" [ "$before" = "$(tree)" ]
run install-config.sh --force --dry-run
t "forced dry run changes nothing" [ "$before" = "$(tree)" ]
run install-config.sh --force
t "force replaces the file" cmp -s "$REPO/dxmt.conf" "$G/dxmt.conf"
t "force keeps a backup" grep -qx mine "$G"/dxmt.conf.bak-*

fixture; mkdir "$B/drive_c/users/second"; before="$(tree)"; run install-config.sh
t "several user folders are refused" exits 1
t "several user folders: nothing written" [ "$before" = "$(tree)" ]
run install-config.sh --profile crossover
t "--profile picks one" [ -f "$S" ]
run install-config.sh --profile ../crossover
t "--profile refuses paths" exits 1

fixture; mkdir "$F/mac-documents"; ln -s "$F/mac-documents" "$B/drive_c/users/crossover/Documents"; run install-config.sh
t "linked Documents is refused" exits 1
t "linked Documents: nothing written" [ ! -e "$G/dxmt.conf" ]
run install-config.sh --skip-settings
t "--skip-settings installs the rest" [ -f "$G/dxmt.conf" ]
t "--skip-settings does not write through the link" [ -z "$(ls "$F/mac-documents")" ]

fixture; echo keep > "$F/elsewhere"; ln -s "$F/elsewhere" "$G/dxmt.conf"; run install-config.sh --force
t "linked target is refused even with --force" exits 1
t "linked target is untouched" grep -qx keep "$F/elsewhere"

# --- preflight ---
installed; run check-setup.sh
t "complete setup is ready" exits 0
t "ready message" says "READY:"
t "no warnings on a complete setup" silent WARN
t "check never starts Wine" no_wine

missing() { # missing NAME PATH TEXT
  installed; rm -rf "$2"; run play-gtav.sh
  t "missing $1 fails" exits 1
  t "missing $1 is named" says "$3"
  t "missing $1 stops before Wine" no_wine
}
fixture; rm "$F/repo/.env"; run play-gtav.sh
t "missing .env fails" exits 1
t "missing .env is explained" says "GTA_V_BOTTLE is not set"
t "missing .env stops before Wine" no_wine
fixture_paths() { F="$TMP/case $((n + 1))"; G="$F/game/Grand Theft \$Auto V"; B="$F/bottle"; W="$F/wine root"; }
fixture_paths; missing GTA5.exe "$G/GTA5.exe" "GTA5.exe not found"
fixture_paths; missing wine64 "$W/bin/wine64" "no executable wine64"
fixture_paths; missing launcher "$B/drive_c/Program Files/Rockstar Games/Launcher/Launcher.exe" "Launcher is not installed"
fixture_paths; missing commandline.txt "$G/commandline.txt" "commandline.txt is missing"
fixture_paths; missing dxmt.conf "$G/dxmt.conf" "dxmt.conf is missing"

installed; printf 'x\0d3d11.preferredMaxFrameRate\0d3d11.ignoreMapFlagNoWait\0' > "$W/lib/wine/x86_64-windows/d3d11.dll"; run check-setup.sh
t "option unknown to an old DXMT is reported" says "does not know 'd3d11.maxFeatureLevel'"
t "option unknown to an old DXMT is not fatal" exits 0
installed; echo wined3d > "$W/lib/wine/x86_64-windows/d3d11.dll"; run check-setup.sh
t "missing DXMT is reported" says "no DXMT d3d11.dll found"
installed; printf -- '-DX11\r\n' > "$G/commandline.txt"; run check-setup.sh
t "missing -nobattleye is reported" says "has no -nobattleye"
installed; printf -- '-nobattleye\r\n-DX11\r\n' > "$G/commandline.txt"; run check-setup.sh
t "CRLF commandline.txt is accepted" silent "has no -nobattleye"
installed; echo other > "$G/ScriptHookV.dll"; : > "$G/dinput8.dll"; run check-setup.sh
t "missing fiber fix is reported" says "without 000_WhiskyFiberFix.asi"
: > "$G/000_WhiskyFiberFix.asi"; run check-setup.sh
t "unsupported ScriptHookV is reported" says "not the build the fiber fix supports"

# --- launcher ---
installed; run "GTA V Free Roam.command"
t "double-click launcher works from .env alone" exits 0
t "Wine runs in the game folder" grep -qxF "$G" "$F/wine-ran"
t "bottle is exported" grep -qxF "WINEPREFIX=$B" "$F/wine-ran"
t "DXMT config is exported" grep -qxF "DXMT_CONFIG_FILE=$G/dxmt.conf" "$F/wine-ran"
t "MSync is on" grep -qxF "WINEMSYNC=1" "$F/wine-ran"
t "launcher argument is passed" grep -qxF 'arg:C:\Program Files\Rockstar Games\Launcher\Launcher.exe' "$F/wine-ran"
t "-nobattleye is passed" grep -qxF 'arg:-nobattleye' "$F/wine-ran"
installed; mv "$W/bin/wine64" "$W/bin/wine"; run play-gtav.sh
t "runtime with only wine works" [ -e "$F/wine-ran" ]
installed; sed '/GAME_DIR/d' "$F/repo/.env" > "$F/e"; { cat "$F/e"; echo GTA_V_GAME_DIR=/wrong; } > "$F/repo/.env"
export GTA_V_GAME_DIR="$G"; run play-gtav.sh; unset GTA_V_GAME_DIR
t "exported value beats .env" [ -e "$F/wine-ran" ]

# hdiutil is replaced by a stand-in that "mounts" by moving the folder back.
installed; mv "$G" "$F/unmounted"; mkdir "$F/bin"; echo "GTA_V_SPARSEBUNDLE=$(printf %q "$F/a b.sparsebundle")" >> "$F/repo/.env"
printf '#!/bin/bash\nprintf "%%s\\n" "$@" > %q\nmv %q %q\n' "$F/hdi" "$F/unmounted" "$G" > "$F/bin/hdiutil"; chmod +x "$F/bin/hdiutil"
run check-setup.sh
t "check explains an unmounted image" says "hdiutil attach"
PATH="$F/bin:$PATH" run play-gtav.sh
t "play mounts the image first" grep -qxF "$F/a b.sparsebundle" "$F/hdi"
t "play starts after mounting" [ -e "$F/wine-ran" ]

# --- real DXMT binaries (optional) ---
if [ -n "${GTA_TEST_DXMT_DIR:-}" ]; then
  installed; cp "$GTA_TEST_DXMT_DIR"/*.dll "$W/lib/wine/x86_64-windows/"; run check-setup.sh
  t "real DXMT build is recognised" says "DXMT: "
  t "real DXMT build knows ignoreMapFlagNoWait" silent "'d3d11.ignoreMapFlagNoWait'"
  grep WARN "$F/out" | sed 's/^/     | /'
fi

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
