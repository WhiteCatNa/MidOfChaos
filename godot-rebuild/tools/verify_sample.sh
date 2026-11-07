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
import hashlib, json, os, subprocess, sys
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
for variable in ["MOC_SLEEP_PROJECTION_FIXTURES", "MOC_SLEEP_UI_FIXTURES"]:
    fixture_manifest = os.environ.get(variable, "")
    if not fixture_manifest: continue
    manifest = Path(fixture_manifest)
    if not manifest.is_absolute(): raise SystemExit("Sleep projection manifest must be absolute")
    cases = json.loads(manifest.read_text())
    if not isinstance(cases, list) or not cases: raise SystemExit("Sleep projection manifest must be a nonempty array")
    files.add(manifest)
    for case in cases:
        slot = Path(case["save_path"])
        if not slot.is_absolute() or not slot.is_file(): raise SystemExit("Unreadable absolute fixture save: " + str(slot))
        files.add(slot)
source = {str(p.relative_to(root)) if p.is_relative_to(root) else str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(files)}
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
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_movement.gd > "$moc_output/movement.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_art_contract.gd > "$moc_output/art.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_seasons_journal.gd > "$moc_output/seasons-journal.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_farming.gd > "$moc_output/farming.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_mining.gd > "$moc_output/mining.log" 2>&1
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_mine_ui.gd > "$moc_output/mine-ui.log" 2>&1
# These scripts are tracked; optional native fixtures require an explicit manifest.
"$moc_engine" --headless --path "$moc_project" --script ../tests/test_sleep_preview.gd > "$moc_output/sleep-preview.log" 2>&1
MOC_CAPTURE_DIR="$moc_output/sleep-headless" "$moc_engine" --headless --path "$moc_project" \
  --script ../tests/test_sleep_ui.gd > "$moc_output/sleep-ui.log" 2>&1
python3 - "$moc_output" "${MOC_SLEEP_PROJECTION_FIXTURES:-}" "${MOC_SLEEP_UI_FIXTURES:-}" <<'PYSLEEP'
from pathlib import Path
import json, sys
out = Path(sys.argv[1])
statuses = {}
for name, manifest in zip(["sleep_preview", "sleep_ui"], sys.argv[2:4]):
    statuses[name] = {"status": "executed" if manifest else "not_run",
        "manifest": manifest or None,
        "cases": len(json.loads(Path(manifest).read_text())) if manifest else 0,
        "reason": "explicit native inputs" if manifest else "optional manifest not supplied; normal checks run independently"}
(out / "sleep-fixture-status.json").write_text(json.dumps(statuses, indent=2) + "\n")
PYSLEEP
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
if [[ "${MOC_RUN_UI:-0}" == 1 ]]; then
  MOC_CAPTURE_DIR="$moc_output/sleep-window" "$moc_engine" --path "$moc_project" \
    --script ../tests/test_sleep_ui.gd > "$moc_output/sleep-ui-window.log" 2>&1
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
# Audio settings use independent directories; write/read intentionally share only
# their own configuration. These are source/Dummy checks, not device listening.
for moc_audio_phase in suite keyboard write read quit; do
  moc_audio_state="$moc_output/audio-$moc_audio_phase"
  if [[ "$moc_audio_phase" == write || "$moc_audio_phase" == read ]]; then
    moc_audio_state="$moc_output/audio-persistence"
  fi
  MOC_AUDIO_MAIN_PHASE="$moc_audio_phase" MOC_AUDIO_MAIN_DIR="$moc_audio_state" \
    "$moc_engine" --headless --audio-driver Dummy --path "$moc_project" \
    --script ../tests/test_audio_main.gd > "$moc_output/audio-$moc_audio_phase.log" 2>&1
done
"$moc_engine" --headless --audio-driver Dummy --path "$moc_project" \
  --script ../tests/test_audio_ui.gd > "$moc_output/audio-ui.log" 2>&1
python3 - "$moc_output" <<'PYAUDIO'
import json, re, sys
from pathlib import Path
out = Path(sys.argv[1])
results = {}
for phase in ["suite", "keyboard", "write", "read", "quit", "ui"]:
    log = (out / ("audio-" + phase + ".log")).read_text()
    if phase == "quit":
        pattern = r"AUDIO_MAIN_QUIT checks=(\d+) failures=(\d+)"
    elif phase == "ui":
        pattern = r"AUDIO_UI: (\d+) checks, (\d+) failures"
    else:
        pattern = r"AUDIO_MAIN checks=(\d+) failures=(\d+) phase=" + phase + r"\b"
    matches = re.findall(pattern, log)
    if len(matches) != 1 or int(matches[0][0]) <= 0 or int(matches[0][1]) != 0:
        raise SystemExit("Missing or failed audio completion marker: " + phase)
    results[phase] = {"checks": int(matches[0][0]), "failures": 0}
(out / "audio-source-results.json").write_text(json.dumps({"results": results,
    "scope": "Source headless/Dummy; actual PCK, OS input and listening are separate"}, indent=2) + "\n")
PYAUDIO
MOC_AUDIO_EXIT_DIR="$moc_output/audio-early-quit" "$moc_engine" --headless --audio-driver Dummy \
  --path "$moc_project" --script ../tests/test_audio_early_quit.gd \
  > "$moc_output/audio-early-quit.log" 2>&1
python3 - "$moc_output/audio-early-quit/result.json" <<'PYAUDIOEXIT'
import json, sys
from pathlib import Path
result = json.loads(Path(sys.argv[1]).read_text())
if (result.get("checks") != 4 or result.get("failures") != 0
        or result.get("elapsed_real_ms", 0) < 500
        or not result.get("director_closed") or not result.get("streams_cleared")):
    raise SystemExit("Audio early-quit regression did not complete cleanly")
PYAUDIOEXIT
moc_snapshot "$moc_output/candidate-after.json"
moc_compare "$moc_output/candidate-before.json" "$moc_output/candidate-after.json" binary
if rg -n 'SLEEP_PREVIEW_FAIL|SLEEP_UI_FAIL|PROGRESS_SAFETY_FAIL|SCRIPT ERROR|ERROR:|WARNING:|FAIL:|UI_FAIL|COMPAT_FAIL|MOVEMENT_FAIL|ART_FAIL|SEASON_JOURNAL_FAIL|VISUAL_FAIL|FARMING_FAIL|MINING_FAIL|MINE_UI_FAIL' "$moc_output"/*.log; then
  echo "Verification log contains errors; see $moc_output" >&2
  exit 1
fi
# This marker covers the selected source suite; native OS-close and PCK are separate gates.
echo "GODOT_SAMPLE_VERIFIED $moc_output"
