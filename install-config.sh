#!/bin/bash
# Copy this repository's three config files into the game folder and bottle.
# Nothing is downloaded, and no game, mod or credential file is touched.
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

usage() {
  cat <<'EOF'
usage: install-config.sh [--dry-run] [--force] [--profile NAME] [--skip-settings]

  --dry-run        show what would happen and change nothing
  --force          replace files that differ, after saving a .bak-<time> copy
  --profile NAME   Windows user folder to use when the bottle has several
  --skip-settings  leave the graphics settings.xml alone
EOF
}
die() { echo "error: $*" >&2; exit 1; }

dry_run=0 force=0 skip_settings=0 profile=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=1 ;;
    --force) force=1 ;;
    --skip-settings) skip_settings=1 ;;
    --profile)
      [ $# -ge 2 ] || die "--profile needs a name"
      profile="$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

load_env "$ROOT"
[ -n "${GTA_V_GAME_DIR:-}" ] || die "GTA_V_GAME_DIR is not set (copy env.example to .env)"
[ -f "$GTA_V_GAME_DIR/GTA5.exe" ] || die "GTA5.exe not found in GTA_V_GAME_DIR: $GTA_V_GAME_DIR"

sources=("$ROOT/commandline.txt" "$ROOT/dxmt.conf")
targets=("$GTA_V_GAME_DIR/commandline.txt" "$GTA_V_GAME_DIR/dxmt.conf")

if [ "$skip_settings" -eq 0 ]; then
  [ -n "${GTA_V_BOTTLE:-}" ] || die "GTA_V_BOTTLE is not set (copy env.example to .env)"
  users="$GTA_V_BOTTLE/drive_c/users"
  [ -d "$users" ] || die "no drive_c/users in GTA_V_BOTTLE: $GTA_V_BOTTLE"
  if [ -z "$profile" ]; then
    count=0
    for dir in "$users"/*/; do
      [ -d "$dir" ] || continue
      name="$(basename "$dir")"
      case "$name" in Public|Default|"All Users"|"Default User") continue ;; esac
      profile="$name"
      count=$((count + 1))
    done
    [ "$count" -gt 0 ] || die "the bottle has no user folder; start it once first"
    [ "$count" -eq 1 ] || die "the bottle has $count user folders; choose one with --profile NAME"
  fi
  case "$profile" in */*|.|..) die "--profile takes a folder name, not a path" ;; esac
  [ -d "$users/$profile" ] || die "no such user folder: $users/$profile"

  # Wine often links Documents to the Mac's own Documents folder. Writing through
  # a link would leave the bottle, so stop and let the user decide.
  path="$users/$profile"
  for part in "" /Documents "/Rockstar Games" "/GTA V"; do
    path="$path$part"
    [ ! -L "$path" ] || die "$path is a symlink; copy config/settings-low-latency.xml by hand or use --skip-settings"
    if [ -e "$path" ] && [ ! -d "$path" ]; then die "$path is not a folder"; fi
  done
  sources+=("$ROOT/config/settings-low-latency.xml")
  targets+=("$path/settings.xml")
fi

# Check every target before writing any of them.
conflicts=0
for i in "${!targets[@]}"; do
  target="${targets[$i]}"
  [ -f "${sources[$i]}" ] || die "missing from this repository: ${sources[$i]}"
  [ ! -L "$target" ] || die "$target is a symlink; refusing to write through it"
  if [ -e "$target" ] && [ ! -f "$target" ]; then die "$target is not a regular file"; fi
  if [ -f "$target" ] && ! cmp -s "${sources[$i]}" "$target" && [ "$force" -eq 0 ]; then
    echo "conflict: $target already exists and differs" >&2
    conflicts=$((conflicts + 1))
  fi
done
[ "$conflicts" -eq 0 ] || die "nothing was changed; use --force to back up and replace"

stamp="$(date +%Y%m%d-%H%M%S)-$$"
for i in "${!targets[@]}"; do
  source="${sources[$i]}" target="${targets[$i]}"
  if [ -f "$target" ] && cmp -s "$source" "$target"; then
    echo "unchanged: $target"
    continue
  fi
  if [ "$dry_run" -eq 1 ]; then
    if [ -f "$target" ]; then echo "would back up and replace: $target"; else echo "would install: $target"; fi
    continue
  fi
  mkdir -p "$(dirname "$target")"
  if [ -f "$target" ]; then
    cp -p "$target" "$target.bak-$stamp"
    echo "backup: $target.bak-$stamp"
  fi
  cp "$source" "$target"
  echo "installed: $target"
done
