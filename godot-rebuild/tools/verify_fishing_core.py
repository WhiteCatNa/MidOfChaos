#!/usr/bin/env python3
"""Bound author-side fishing Core/Bridge suite. No Main fishing UI/window/PCK claim."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
IS_DARWIN = sys.platform == 'darwin'
IS_LINUX = sys.platform.startswith('linux')
if IS_DARWIN:
    LIB_NAME = 'libtide_game.dylib'
elif IS_LINUX:
    LIB_NAME = 'libtide_game.so'
else:
    raise SystemExit(f'Unsupported platform: {sys.platform}')
parser = argparse.ArgumentParser()
parser.add_argument('--engine', required=True, type=Path)
parser.add_argument('--build', required=True, type=Path)
parser.add_argument('--output', required=True, type=Path)
args = parser.parse_args()
out = args.output.resolve()
if out.exists() and any(out.iterdir()):
    raise SystemExit('Output must be new or empty')
out.mkdir(parents=True, exist_ok=True)
build = args.build.resolve()
cache = build / 'CMakeCache.txt'
if not cache.exists() or f'CMAKE_HOME_DIRECTORY:INTERNAL={ROOT / "godot-rebuild"}' not in cache.read_text():
    raise SystemExit('Use a configured Godot build directory for this exact source tree')

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def snapshot():
    paths = []
    for folder in ['src', 'godot-rebuild/bridge', 'godot-rebuild/project', 'godot-rebuild/tests', 'godot-rebuild/tools', 'tests']:
        paths += [p for p in (ROOT / folder).rglob('*') if p.is_file() and '.godot' not in p.parts and '__pycache__' not in p.parts and p.suffix not in ['.pyc', '.o', '.a', '.dylib', '.so', '.dll']]
    paths += [ROOT / 'CMakeLists.txt', ROOT / 'godot-rebuild/CMakeLists.txt']
    return {'head': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
            'files': {str(p.relative_to(ROOT)): digest(p) for p in sorted(paths)},
            'engine_sha256': digest(args.engine.resolve())}

def run(name, argv, extra=None):
    env = os.environ.copy()
    env.update(extra or {})
    with (out / (name + '.log')).open('w') as log:
        completed = subprocess.run([str(x) for x in argv], cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=600)
    text = (out / (name + '.log')).read_text()
    if completed.returncode or re.search(r'SCRIPT ERROR|ERROR:|WARNING:|FISHING_\w*FAIL|PROGRESS_SAFETY_FAIL', text):
        raise RuntimeError(f'{name} failed; inspect {out / (name + ".log")}')
    return text

before = snapshot()
(out / 'source-before.json').write_text(json.dumps(before, indent=2) + '\n')
report = {'scope': 'Fishing Core/public Bridge and headless P1 regression; excludes Main fishing UI/window/PCK', 'ok': False}
try:
    jobs = os.environ.get('MOC_JOBS') or str(max(2, os.cpu_count() or 2))
    run('build', ['cmake', '--build', build, '-j', jobs])
    run('import', [args.engine, '--headless', '--audio-driver', 'Dummy', '--path', ROOT / 'godot-rebuild/project', '--editor', '--import', '--quit'])
    if snapshot() != before:
        raise RuntimeError('Source changed during build/import')
    binary = ROOT / 'godot-rebuild/project/bin' / LIB_NAME
    binary_sha = digest(binary)
    archive = build / 'libtide_core.a'
    cxx_cmd = [os.environ.get('CXX', 'c++'), '-std=c++17', '-O0', '-g']
    if IS_DARWIN:
        sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
        cxx_cmd += ['-arch', 'arm64', '-isysroot', sdk]
    cxx_cmd += ['-I' + str(ROOT / 'src'), '-I' + str(ROOT / 'tests'), ROOT / 'tests/test_fishing_session.cpp', archive, '-o', out / 'native']
    run('native-build', cxx_cmd)
    native = run('native', [out / 'native'])
    bridge = run('bridge', [args.engine, '--headless', '--audio-driver', 'Dummy', '--path', ROOT / 'godot-rebuild/project', '--script', ROOT / 'godot-rebuild/tests/test_fishing_bridge.gd'],
                 {'MOC_FISHING_TEST_DIR': str(out / 'bridge')})
    progress = run('progress', [args.engine, '--headless', '--audio-driver', 'Dummy', '--path', ROOT / 'godot-rebuild/project', '--script', ROOT / 'godot-rebuild/tests/test_progress_safety.gd'],
                   {'MOC_PROGRESS_DIR': str(out / 'progress'), 'MOC_PROGRESS_PHASE': 'suite'})
    for name, raw, pattern in [('native', native, r'FISHING_SESSION_RESULT checks=(\d+) failures=(\d+)'),
                                ('bridge', bridge, r'FISHING_BRIDGE_RESULT checks=(\d+) failures=(\d+)'),
                                ('progress', progress, r'PROGRESS_SAFETY checks=(\d+) failures=(\d+)')]:
        match = re.search(pattern, raw)
        if not match or int(match[1]) <= 0 or int(match[2]):
            raise RuntimeError(f'Missing/nonzero {name} result')
        report[name] = {'checks': int(match[1]), 'failures': int(match[2])}
    after = snapshot()
    (out / 'source-after.json').write_text(json.dumps(after, indent=2) + '\n')
    if after != before or digest(binary) != binary_sha:
        raise RuntimeError('Candidate changed during runtime checks')
    report.update(ok=True, head=before['head'], library_sha256=binary_sha, core_archive_sha256=digest(archive), source_stable=True)
finally:
    report['log_sha256'] = {p.name: digest(p) for p in sorted(out.glob('*.log'))}
    (out / 'result.json').write_text(json.dumps(report, indent=2) + '\n')
print('FISHING_CORE_VERIFIED', out)
