#!/usr/bin/env bash
# Headless import + script parse + tide-math checks for godot/.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_DIR="$ROOT/godot"

find_godot() {
  if [[ -n "${GODOT:-}" && -x "${GODOT}" ]]; then
    printf '%s\n' "$GODOT"
    return 0
  fi
  local candidates=(
    "$ROOT/tools/Godot.app/Contents/MacOS/Godot"
    "/Applications/Godot.app/Contents/MacOS/Godot"
    "$HOME/Applications/Godot.app/Contents/MacOS/Godot"
  )
  local p
  for p in "${candidates[@]}"; do
    if [[ -x "$p" ]]; then
      printf '%s\n' "$p"
      return 0
    fi
  done
  if command -v godot >/dev/null 2>&1; then
    command -v godot
    return 0
  fi
  echo "verify.sh: Godot 4.7.2 not found. Set GODOT= or install to $ROOT/tools/Godot.app" >&2
  return 127
}

BIN="$(find_godot)"
echo "== Godot =="
"$BIN" --version

echo "== import (parse / load errors) =="
"$BIN" --headless --path "$GODOT_DIR" --import --quit

echo "== tide math =="
"$BIN" --headless --path "$GODOT_DIR" --script res://tools/verify_tide.gd

echo "== one-frame boot =="
"$BIN" --headless --path "$GODOT_DIR" --quit-after 2

echo "verify.sh: OK"
