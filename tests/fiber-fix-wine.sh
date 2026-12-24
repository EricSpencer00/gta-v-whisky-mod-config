#!/bin/bash
# Build the fiber fix and run it under Wine. Needs MinGW-w64 and wine.
# Covers the TEB read and the refusal paths. It cannot cover the ACTIVE path,
# which needs the original ScriptHookV.dll.
set -eu
REPO="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
# A clean environment: some Wine builds abort on unrelated inherited variables.
clean() { env -i PATH="$PATH" HOME="$TMP" WINEPREFIX="$TMP/prefix" WINEDEBUG=-all "$@"; }
cleanup() { clean wineserver -k 2>/dev/null || true; rm -rf "$TMP"; }
trap cleanup EXIT

cp -R "$REPO/fiber-fix" "$TMP/build"
sh "$TMP/build/build.sh"
x86_64-w64-mingw32-gcc -O1 -Wall -Wextra -Werror -o "$TMP/probe.exe" "$REPO/tests/fiber_probe.c"
cp "$TMP/build/000_WhiskyFiberFix.asi" "$TMP/fix.dll"
cd "$TMP"

clean wine probe.exe 'fix.dll'
grep -F 'REFUSED: ScriptHookV.dll is absent or does not match' WhiskyFiberFix.log
echo "ok   refuses when ScriptHookV.dll is absent"

echo 'not the supported build' > ScriptHookV.dll
clean wine probe.exe 'fix.dll'
grep -F 'REFUSED: ScriptHookV.dll is absent or does not match' WhiskyFiberFix.log
grep -qx 'not the supported build' ScriptHookV.dll
echo "ok   refuses an unknown ScriptHookV.dll and leaves it unchanged"
