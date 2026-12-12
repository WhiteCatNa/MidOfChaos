#!/usr/bin/env bash
set -euo pipefail
if ! command -v python3 >/dev/null 2>&1; then
  echo "Verification requires Python 3 for candidate hashes and process results." >&2
  exit 1
fi
if ! command -v rg >/dev/null 2>&1; then
  echo "Verification requires ripgrep (rg); install it before running this script." >&2
  exit 1
fi
moc_root="$(cd "$(dirname "$0")/../.." && pwd)"
moc_engine="${GODOT_BIN:?Set GODOT_BIN to the verified Godot 4.7.2 executable}"
moc_build="${MOC_BUILD_DIR:-$moc_root/build-godot}"
moc_project="$moc_root/godot-rebuild/project"
# Isolated fishing module entry; no Main fishing UI or current release-package claim.
if [[ "${MOC_RUN_FISHING_CORE:-0}" == 1 ]]; then
  moc_fishing_output="${MOC_VERIFY_DIR:-$(mktemp -d /tmp/moc-fishing-core-XXXXXX)}"
  exec python3 "$moc_root/godot-rebuild/tools/verify_fishing_core.py" \
    --engine "$moc_engine" --build "$moc_build" --output "$moc_fishing_output"
fi
# Explicit backend entry avoids claiming the later Main/UI freeze was exercised.
if [[ "${MOC_RUN_UNIFIED_BACKEND:-0}" == 1 ]]; then
  moc_backend_output="${MOC_VERIFY_DIR:-$(mktemp -d /tmp/moc-unified-backend-XXXXXX)}"
  moc_backend_flags=()
  if [[ "${MOC_RUN_PASTURE_BACKEND:-0}" == 1 ]]; then moc_backend_flags+=(--pasture); fi
  exec python3 "$moc_root/godot-rebuild/tools/verify_unified_backend.py" \
    --engine "$moc_engine" --build "$moc_build" --output "$moc_backend_output" "${moc_backend_flags[@]}"
fi
# Explicit headless client integration entry; window and package validation remain separate.
if [[ "${MOC_RUN_UNIFIED_CLIENT:-0}" == 1 ]]; then
  moc_client_output="${MOC_VERIFY_DIR:-$(mktemp -d /tmp/moc-unified-client-XXXXXX)}"
  moc_client_flags=()
  if [[ "${MOC_UNIFIED_CLIENT_QUICK:-0}" == 1 ]]; then moc_client_flags+=(--quick); fi
  exec python3 "$moc_root/godot-rebuild/tools/verify_unified_client.py" \
    --engine "$moc_engine" --build "$moc_build" --output "$moc_client_output" ${moc_client_flags[@]+"${moc_client_flags[@]}"}
fi
# A fresh directory prevents old successful logs from being mixed into this run.
if [[ -n "${MOC_VERIFY_DIR:-}" ]]; then
  moc_output="$(python3 - "$MOC_VERIFY_DIR" <<'PYDIR'
from pathlib import Path
import sys
p = Path(sys.argv[1]).expanduser().resolve()
if p.exists() and any(p.iterdir()):
    raise SystemExit("MOC_VERIFY_DIR must be new or empty")
p.mkdir(parents=True, exist_ok=True)
print(p)
PYDIR
)"
else
  moc_output="$(mktemp -d /tmp/moc-godot-verify-XXXXXX)"
fi
moc_snapshot() {
  python3 - "$moc_root" "$moc_engine" "$1" <<'PYHASH'
from pathlib import Path
import hashlib, json, subprocess, sys
root, engine, target = Path(sys.argv[1]), Path(sys.argv[2]).resolve(), Path(sys.argv[3])
files = set()
for folder in ["src", "assets", "tests", "godot-rebuild/project", "godot-rebuild/bridge", "godot-rebuild/tests", "godot-rebuild/tools"]:
    for p in (root / folder).rglob("*"):
        rel = p.relative_to(root)
        if not p.is_file() or any(x in rel.parts for x in [".godot", "__pycache__"]):
            continue
        if p.suffix in [".pyc", ".o", ".a", ".dylib"]:
            continue
        files.add(p)
for name in ["CMakeLists.txt", "godot-rebuild/CMakeLists.txt", "godot-rebuild/build-profile.json"]:
    files.add(root / name)
source = {str(p.relative_to(root)): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(files)}
binary = root / "godot-rebuild/project/bin/libtide_game.dylib"
report = {"root": str(root), "head": subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip(),
          "source": source, "binary": hashlib.sha256(binary.read_bytes()).hexdigest() if binary.exists() else None,
          "engine": str(engine), "engine_sha256": hashlib.sha256(engine.read_bytes()).hexdigest()}
target.write_text(json.dumps(report, indent=2) + "\n")
PYHASH
}
moc_compare() {
  python3 - "$1" "$2" "$3" <<'PYCHECK'
import json, sys
from pathlib import Path
before, after = [json.loads(Path(p).read_text()) for p in sys.argv[1:3]]
changed = [p for p in set(before["source"]) | set(after["source"]) if before["source"].get(p) != after["source"].get(p)]
if before["head"] != after["head"]: changed.append("git HEAD")
if before["engine_sha256"] != after["engine_sha256"]: changed.append("Godot executable")
if sys.argv[3] == "binary" and before["binary"] != after["binary"]: changed.append("libtide_game.dylib")
if changed:
    raise SystemExit("Candidate changed during verification: " + ", ".join(sorted(changed)))
PYCHECK
}
moc_finish() {
  local moc_status=$?
  trap - EXIT
  # A failed command must still leave a candidate fingerprint for diagnosis.
  if [[ "$moc_status" != 0 ]]; then
    moc_snapshot "$moc_output/candidate-failed.json" || true
  fi
  python3 - "$moc_output" "$moc_status" "${MOC_RUN_UI:-0}" <<'PYRESULT'
from pathlib import Path
import hashlib, json, sys
out, status, window = Path(sys.argv[1]), int(sys.argv[2]), sys.argv[3] == "1"
logs = {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(out.glob("*.log"))}
(out / "verification-result.json").write_text(json.dumps({"exit_code": status, "window_suite_requested": window,
    "scope": "source runtime suite; synthetic WM only; native OS-close and delivered PCK require separate evidence",
    "log_sha256": logs}, indent=2) + "\n")
PYRESULT
  echo "Verification exit=$moc_status evidence=$moc_output"
  exit "$moc_status"
}
trap moc_finish EXIT
moc_snapshot "$moc_output/source-before.json"
bash "$moc_root/godot-rebuild/tools/build_sample.sh" > "$moc_output/build.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --editor --import --quit > "$moc_output/import.log" 2>&1
moc_snapshot "$moc_output/candidate-before.json"
moc_compare "$moc_output/source-before.json" "$moc_output/candidate-before.json" source
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_bridge_baseline.cpp" "$moc_build/libtide_core.a" -o "$moc_output/native_baseline"
"$moc_output/native_baseline" 20261106 > "$moc_output/native-baseline.json"
MOC_NATIVE_BASELINE="$moc_output/native-baseline.json" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_bridge.gd > "$moc_output/bridge.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_compat.gd > "$moc_output/compat.log" 2>&1
# Social fixtures are generated from this candidate's Core in the isolated run directory.
for moc_social_kind in player route; do
  c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
    -I"$moc_root/src" "$moc_root/tests/native_social_${moc_social_kind}_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/social-${moc_social_kind}-generator"
  "$moc_output/social-${moc_social_kind}-generator" "$moc_output/social-${moc_social_kind}-fixtures" > "$moc_output/social-${moc_social_kind}-fixtures.log" 2>&1
done
MOC_SOCIAL_PLAYER_FIXTURES="$moc_output/social-player-fixtures" "$moc_engine" --headless --path "$moc_project" --script ../tests/test_social_player.gd > "$moc_output/social-player.log" 2>&1
MOC_SOCIAL_FIXTURES="$moc_output/social-route-fixtures" "$moc_engine" --headless --path "$moc_project" --script ../tests/test_social_bridge.gd > "$moc_output/social-route.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_social_dialog_ui.gd > "$moc_output/social-dialog.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|SOCIAL_PLAYER_FAIL|SOCIAL_FAIL|SOCIAL_DIALOG_FAIL' "$moc_output"/social-{player,route,dialog}.log; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_npc_batch2_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/npc-batch2-generator"
"$moc_output/npc-batch2-generator" "$moc_output/npc-batch2-fixtures" > "$moc_output/npc-batch2-fixtures.log" 2>&1
MOC_SOCIAL_FIXTURES="$moc_output/npc-batch2-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_npc_batch2.gd > "$moc_output/npc-batch2.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_npc_batch2_boat.gd > "$moc_output/npc-batch2-boat.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|SOCIAL_FAIL' "$moc_output"/npc-batch2{,-boat}.log; then exit 1; fi
for moc_supply_test in test_fishing_supply native_fishing_supply_fixtures; do
  c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
    -I"$moc_root/src" "$moc_root/tests/${moc_supply_test}.cpp" "$moc_build/libtide_core.a" -o "$moc_output/$moc_supply_test"
done
"$moc_output/test_fishing_supply" "$moc_output/supply-native-save.txt" > "$moc_output/supply-native.log" 2>&1
"$moc_output/native_fishing_supply_fixtures" "$moc_output/supply-fixtures" > "$moc_output/supply-fixtures.log" 2>&1
MOC_SUPPLY_FIXTURES="$moc_output/supply-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_fishing_supply.gd > "$moc_output/supply-bridge.log" 2>&1
MOC_SUPPLY_FIXTURES="$moc_output/supply-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_fishing_supply_dto.gd > "$moc_output/supply-dto.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|SUPPLY_FAIL|SUPPLY_BRIDGE_FAIL|SUPPLY_DTO_FAIL' "$moc_output"/supply-{native,fixtures,bridge,dto}.log; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/test_joint_fish_effect.cpp" "$moc_build/libtide_core.a" -o "$moc_output/joint-fish-native"
"$moc_output/joint-fish-native" > "$moc_output/joint-fish-native.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_joint_fish_supply.gd > "$moc_output/joint-fish-supply.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|JOINT_FAIL|JOINT_NATIVE_FAIL' "$moc_output"/joint-fish-{native,supply}.log; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_fishing_bait_bridge_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/bait-bridge-generator"
"$moc_output/bait-bridge-generator" "$moc_output/bait-bridge-fixtures" > "$moc_output/bait-bridge-fixtures.log" 2>&1
MOC_BAIT_BRIDGE_FIXTURES="$moc_output/bait-bridge-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_fishing_bait_dto.gd > "$moc_output/bait-dto.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|BAIT_DTO_FAIL' "$moc_output/bait-dto.log"; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_fishing_precast_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/precast-fixture-generator"
"$moc_output/precast-fixture-generator" "$moc_output/bait-bridge-fixtures" > "$moc_output/precast-fixtures.log" 2>&1
MOC_BAIT_BRIDGE_FIXTURES="$moc_output/bait-bridge-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_fishing_precast_dto.gd > "$moc_output/precast-dto.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|PRECAST_DTO_FAIL' "$moc_output/precast-dto.log"; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_museum_bridge_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/museum-fixture-generator"
"$moc_output/museum-fixture-generator" "$moc_output/museum-fixtures" > "$moc_output/museum-fixtures.log" 2>&1
MOC_MUSEUM_FIXTURES="$moc_output/museum-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_museum_bridge.gd > "$moc_output/museum-bridge.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|MUSEUM_BRIDGE_FAIL' "$moc_output/museum-bridge.log"; then exit 1; fi
MOC_MUSEUM_NATURAL_DIR="$moc_output/museum-natural" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_museum_natural_route.gd > "$moc_output/museum-natural.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|MUSEUM_NATURAL_FAIL' "$moc_output/museum-natural.log"; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_museum_geometry_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/museum-geometry-generator"
"$moc_output/museum-geometry-generator" "$moc_output/museum-geometry-fixtures" > "$moc_output/museum-geometry-fixtures.log" 2>&1
MOC_MUSEUM_GEOMETRY_FIXTURES="$moc_output/museum-geometry-fixtures" MOC_MUSEUM_GEOMETRY_DIR="$moc_output/museum-geometry-runtime" \
  "$moc_engine" --headless --audio-driver Dummy --path "$moc_project" --script ../tests/test_museum_geometry.gd > "$moc_output/museum-geometry.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|WARNING:|MUSEUM_GEOMETRY_FAIL' "$moc_output/museum-geometry.log"; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/test_bait_craft.cpp" "$moc_build/libtide_core.a" -o "$moc_output/bait-craft"
"$moc_output/bait-craft" > "$moc_output/bait-craft.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_bait_supply.gd > "$moc_output/bait-supply.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|BAIT_SUPPLY_FAIL|BAIT_CRAFT_FAIL' "$moc_output"/bait-{supply,craft}.log; then exit 1; fi
c++ -std=c++17 -O0 -g -arch arm64 -isysroot "$(xcrun --sdk macosx --show-sdk-path)" \
  -I"$moc_root/src" "$moc_root/tests/native_pasture_reason_fixtures.cpp" "$moc_build/libtide_core.a" -o "$moc_output/pasture-reason-generator"
"$moc_output/pasture-reason-generator" "$moc_output/pasture-reason-fixtures" > "$moc_output/pasture-reason-fixtures.log" 2>&1
MOC_PASTURE_REASON_FIXTURES="$moc_output/pasture-reason-fixtures" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_pasture_reason_utf8.gd > "$moc_output/pasture-reason.log" 2>&1
if grep -E 'SCRIPT ERROR|ERROR:|PASTURE_UTF8_FAIL' "$moc_output/pasture-reason.log"; then exit 1; fi

"$moc_engine" --headless --path "$moc_project" --script ../tests/test_movement.gd > "$moc_output/movement.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_art_contract.gd > "$moc_output/art.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_seasons_journal.gd > "$moc_output/seasons-journal.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_farming.gd > "$moc_output/farming.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_mining.gd > "$moc_output/mining.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_mine_ui.gd > "$moc_output/mine-ui.log" 2>&1
# M3 always exercises actual Main and the independent HUD/art contracts.
mkdir -p "$moc_output/husbandry-art"
MOC_HUSBANDRY_GAMEPLAY_DIR="$moc_output/husbandry-gameplay" MOC_HUSBANDRY_GAMEPLAY_FIXTURES="${MOC_HUSBANDRY_FIXTURES:-}" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_husbandry_gameplay.gd > "$moc_output/husbandry-gameplay.log" 2>&1
MOC_HUSBANDRY_ART_TEST_DIR="$moc_output/husbandry-art" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_husbandry_art.gd > "$moc_output/husbandry-art.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_husbandry_ui.gd > "$moc_output/husbandry-ui.log" 2>&1
# Frozen Core fixtures are explicit optional inputs, not developer-cache paths.
python3 - "$moc_output" "${MOC_HUSBANDRY_FIXTURES:-}" "${MOC_INCUBATION_FIXTURES:-}" <<'PYHERD'
from pathlib import Path
import hashlib, json, shutil, sys
out = Path(sys.argv[1]); result = {}
for key, raw in zip(["husbandry", "incubation"], sys.argv[2:]):
    if not raw:
        result[key] = {"status": "not_run", "reason": "explicit native fixture directory not supplied"}
        continue
    source = Path(raw)
    if not source.is_absolute() or not source.is_dir(): raise SystemExit("Invalid absolute fixture directory: " + raw)
    expected = ["full-bag.txt", "one-space.txt", "incubate.txt", "capacity.txt", "wrong-input.txt", "feeder.txt", "pasture.txt", "rain.txt"] if key == "husbandry" else ["manifest.json"]
    if any(not (source / name).is_file() for name in expected): raise SystemExit("Incomplete " + key + " fixture directory")
    target = out / ("husbandry-bridge/fixtures" if key == "husbandry" else "incubation-fixtures")
    shutil.copytree(source, target)
    result[key] = {"status": "inputs_prepared", "sha256": {str(p.relative_to(target)): hashlib.sha256(p.read_bytes()).hexdigest() for p in target.rglob("*") if p.is_file()}}
(out / "husbandry-fixture-inputs.json").write_text(json.dumps(result, indent=2) + "\n")
PYHERD
if [[ -n "${MOC_HUSBANDRY_FIXTURES:-}" ]]; then
  MOC_HUSBANDRY_TEST_DIR="$moc_output/husbandry-bridge" "$moc_engine" --headless --path "$moc_project" \
    --script ../tests/test_husbandry_bridge.gd > "$moc_output/husbandry-bridge.log" 2>&1
fi
if [[ -n "${MOC_INCUBATION_FIXTURES:-}" ]]; then
  MOC_INCUBATION_TEST_DIR="$moc_output/incubation-bridge" MOC_INCUBATION_FIXTURE_DIR="$moc_output/incubation-fixtures" \
    "$moc_engine" --headless --path "$moc_project" --script ../tests/test_incubation_bridge.gd > "$moc_output/incubation-bridge.log" 2>&1
fi
# Separate OS processes share only this run's explicit test slot, never user://.
MOC_PROGRESS_PHASE=suite MOC_PROGRESS_DIR="$moc_output/progress-suite" \
  "$moc_engine" --headless --path "$moc_project" --script ../tests/test_progress_safety.gd \
  > "$moc_output/progress-suite.log" 2>&1
for moc_phase in save_process reopen_process startup_close_process; do
  MOC_PROGRESS_PHASE="$moc_phase" MOC_PROGRESS_DIR="$moc_output/progress-processes" \
    "$moc_engine" --headless --path "$moc_project" --script ../tests/test_progress_safety.gd \
    > "$moc_output/progress-$moc_phase.log" 2>&1
done
python3 - "$moc_output" <<'PYPROCESS'
from pathlib import Path
import json, sys
out = Path(sys.argv[1])
results = []
for phase in ["save_process", "reopen_process", "startup_close_process"]:
    result = json.loads((out / "progress-processes" / (phase + "-result.json")).read_text())
    if result.get("phase") != phase or result.get("failures") != 0 or result.get("checks", 0) <= 0:
        raise SystemExit("Invalid progress process result: " + phase)
    results.append(result)
if len({r["pid"] for r in results}) != len(results):
    raise SystemExit("Progress phases must run in separate OS processes")
(out / "progress-processes.json").write_text(json.dumps(results, indent=2) + "\n")
PYPROCESS
MOC_TRACK5B_DIR="$moc_output/track5b" "$moc_engine" --headless --audio-driver Dummy --path "$moc_project" \
  --script ../tests/test_track5b_audit_fixes.gd > "$moc_output/track5b.log" 2>&1
"$moc_engine" --headless --audio-driver Dummy --path "$moc_project" \
  --script ../tests/test_v72_features.gd > "$moc_output/v72-features.log" 2>&1
if [[ "${MOC_RUN_UI:-0}" == 1 ]]; then
  MOC_PROGRESS_PHASE=suite MOC_PROGRESS_DIR="$moc_output/progress-window" \
    "$moc_engine" --path "$moc_project" --script ../tests/test_progress_safety.gd \
    > "$moc_output/progress-window.log" 2>&1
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
moc_snapshot "$moc_output/candidate-after.json"
moc_compare "$moc_output/candidate-before.json" "$moc_output/candidate-after.json" binary
if rg -n 'HUSBANDRY_GAMEPLAY_FAIL|HUSBANDRY_BRIDGE_FAIL|HUSBANDRY_UI_FAIL|HUSBANDRY_ART_FAIL|INCUBATION_BRIDGE_FAIL|PROGRESS_SAFETY_FAIL|SCRIPT ERROR|ERROR:|WARNING:|FAIL:|UI_FAIL|COMPAT_FAIL|MOVEMENT_FAIL|ART_FAIL|SEASON_JOURNAL_FAIL|VISUAL_FAIL|FARMING_FAIL|MINING_FAIL|MINE_UI_FAIL|TRACK5B_FAIL|V72_FEATURES_FAIL' "$moc_output"/*.log; then
  echo "Verification log contains errors; see $moc_output" >&2
  exit 1
fi
# This marker covers the selected source suite; native OS-close and PCK are separate gates.
echo "GODOT_SAMPLE_VERIFIED $moc_output"
