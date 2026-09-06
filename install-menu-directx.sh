#!/bin/sh
# Extract only the x64 menu image loader from Microsoft's runtime package.
set -eu
: "${GTA_V_GAME_DIR:?Set GTA_V_GAME_DIR first}"
command -v cabextract >/dev/null
[ -f "$GTA_V_GAME_DIR/GTA5.exe" ]
runtime_tmp=$(mktemp -d)
trap 'rm -rf "$runtime_tmp"' EXIT HUP INT TERM
curl -fL 'https://download.microsoft.com/download/8/4/A/84A35BF1-DAFE-4AE8-82AF-AD2AE20B6B14/directx_Jun2010_redist.exe' -o "$runtime_tmp/directx.exe"
cabextract -q -F 'Jun2010_d3dx11_43_x64.cab' -d "$runtime_tmp" "$runtime_tmp/directx.exe"
cabextract -q -F 'd3dx11_43.dll' -d "$runtime_tmp" "$runtime_tmp/Jun2010_d3dx11_43_x64.cab"
if [ -f "$GTA_V_GAME_DIR/d3dx11_43.dll" ]; then
  cmp "$runtime_tmp/d3dx11_43.dll" "$GTA_V_GAME_DIR/d3dx11_43.dll" && exit 0
  echo 'Existing d3dx11_43.dll differs; preserve it before installing.' >&2
  exit 1
fi
cp "$runtime_tmp/d3dx11_43.dll" "$GTA_V_GAME_DIR/d3dx11_43.dll"
