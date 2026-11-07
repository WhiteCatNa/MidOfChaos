#!/usr/bin/env bash
set -euo pipefail
if ! command -v rg >/dev/null 2>&1; then
  echo "Verification requires ripgrep (rg); install it before running this script." >&2
  exit 1
fi
moc_root="$(cd "$(dirname "$0")/../.." && pwd)"
moc_engine="${GODOT_BIN:?Set GODOT_BIN to the verified Godot 4.7.2 executable}"
moc_build="${MOC_BUILD_DIR:-$moc_root/build-godot}"
moc_project="$moc_root/godot-rebuild/project"
moc_output="${MOC_VERIFY_DIR:-$(mktemp -d /tmp/moc-godot-verify-XXXXXX)}"
mkdir -p "$moc_output"
bash "$moc_root/godot-rebuild/tools/build_sample.sh"
"$moc_engine" --headless --path "$moc_project" --editor --import --quit > "$moc_output/import.log" 2>&1
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_bridge_baseline.cpp" "$moc_build/libtide_core.a" -o "$moc_output/native_baseline"
"$moc_output/native_baseline" 20261106 > "$moc_output/native-baseline.json"
MOC_NATIVE_BASELINE="$moc_output/native-baseline.json" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_bridge.gd > "$moc_output/bridge.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_compat.gd > "$moc_output/compat.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_movement.gd > "$moc_output/movement.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_art_contract.gd > "$moc_output/art.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_seasons_journal.gd > "$moc_output/seasons-journal.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_farming.gd > "$moc_output/farming.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_mining.gd > "$moc_output/mining.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_mine_ui.gd > "$moc_output/mine-ui.log" 2>&1
if [[ "${MOC_RUN_UI:-0}" == 1 ]]; then
  MOC_CAPTURE_DIR="$moc_output/screenshots" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_ui_flow.gd > "$moc_output/ui-flow.log" 2>&1
  MOC_CAPTURE_DIR="$moc_output/conditions" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_visual.gd > "$moc_output/visual.log" 2>&1
  "$moc_engine" --path "$moc_project" --script ../tests/test_movement.gd > "$moc_output/movement-window.log" 2>&1
  MOC_CAPTURE_DIR="$moc_output/seasons-story" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_seasons_journal.gd > "$moc_output/seasons-journal-window.log" 2>&1
  MOC_CAPTURE_DIR="$moc_output/farming" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_farming.gd > "$moc_output/farming-window.log" 2>&1
  MOC_CAPTURE_DIR="$moc_output/mining" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_mining.gd > "$moc_output/mining-window.log" 2>&1
  MOC_CAPTURE_DIR="$moc_output/mine-ui" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_mine_ui.gd > "$moc_output/mine-ui-window.log" 2>&1
fi
if rg -n 'SCRIPT ERROR|ERROR:|WARNING:|FAIL:|UI_FAIL|COMPAT_FAIL|MOVEMENT_FAIL|ART_FAIL|SEASON_JOURNAL_FAIL|VISUAL_FAIL|FARMING_FAIL|MINING_FAIL|MINE_UI_FAIL' "$moc_output"/*.log; then
  echo "Verification log contains errors; see $moc_output" >&2
  exit 1
fi
echo "GODOT_SAMPLE_VERIFIED $moc_output"
