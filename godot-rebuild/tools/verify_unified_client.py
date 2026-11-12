#!/usr/bin/env python3
"""Verify integrated Godot client against its own Core and isolated test slots."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / 'godot-rebuild/project'
TESTS = ROOT / 'godot-rebuild/tests'

def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def snapshot(engine):
    folders = ['src', 'tests', 'godot-rebuild/bridge', 'godot-rebuild/tests', 'godot-rebuild/project', 'godot-rebuild/tools']
    paths = [ROOT / 'CMakeLists.txt']
    for folder in folders:
        paths.extend(p for p in (ROOT / folder).rglob('*') if p.is_file()
                     and '.godot' not in p.parts and '__pycache__' not in p.parts
                     and p.suffix not in {'.pyc', '.o', '.a'})
    return {'head': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
            'engine': sha(engine), 'files': {str(p.relative_to(ROOT)): sha(p) for p in sorted(paths)}}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--engine', type=Path, required=True)
    parser.add_argument('--build', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    selection = parser.add_mutually_exclusive_group()
    selection.add_argument('--quick', action='store_true', help='skip social fixture and long normal routes; partial suite only')
    selection.add_argument('--lost-books-only', action='store_true', help='run only controlled lost-book Main routing; partial suite only')
    selection.add_argument('--museum-icons-only', action='store_true', help='run only Museum category icon checks; partial suite only')
    selection.add_argument('--museum-only', action='store_true', help='run only Museum/Smith integration checks; partial suite only')
    selection.add_argument('--precast-only', action='store_true', help='run only the two fishing precast Main regressions; partial suite only')
    args = parser.parse_args()
    engine, build, out = args.engine.resolve(), args.build.resolve(), args.output.resolve()
    if out.exists() and any(out.iterdir()):
        raise SystemExit('output must be a new or empty directory')
    out.mkdir(parents=True, exist_ok=True)
    if not (build / 'libtide_core.a').is_file() or not (PROJECT / 'bin/libtide_game.dylib').is_file():
        raise SystemExit('build Core and Bridge first with build_sample.sh')
    before = snapshot(engine)
    (out / 'candidate-before.json').write_text(json.dumps(before, indent=2) + '\n')
    report = {'scope': 'headless synthetic input, actual Main/Bridge; excludes OS window and packaged PCK',
              'engine': str(engine), 'build': str(build), 'mode': 'lost_books_fixture_partial' if args.lost_books_only else 'museum_icons_partial' if args.museum_icons_only else 'museum_partial' if args.museum_only else 'precast_partial' if args.precast_only else 'quick_partial' if args.quick else 'full', 'tests': [], 'status': 'running'}
    def invoke(name, command, env=None, marker=None):
        merged = os.environ.copy()
        merged.update(env or {})
        proc = subprocess.run(command, cwd=ROOT, env=merged, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log = out / (name + '.log')
        log.write_text(proc.stdout)
        found = re.search(marker, proc.stdout) if marker else True
        bad = re.search(r'SCRIPT ERROR|ERROR:|WARNING:|[A-Z_]+_FAIL(?:\b|:)', proc.stdout)
        passed = proc.returncode == 0 and bool(found) and not bad
        report['tests'].append({'name': name, 'argv': [str(x) for x in command], 'env': env or {},
                                'exit': proc.returncode, 'marker': found.group(0) if marker and found else None,
                                'log_sha256': sha(log), 'passed': passed})
        print(name, 'PASS' if passed else 'FAIL', flush=True)
        if not passed:
            raise RuntimeError(name + ' failed; inspect ' + str(log))
    def godot(name, script, marker, env=None):
        invoke(name, [str(engine), '--headless', '--audio-driver', 'Dummy', '--path', str(PROJECT),
                      '--script', str(TESTS / (script + '.gd'))], env, marker)
    def check_marker(prefix):
        return r'\b' + prefix + r' checks=[1-9][0-9]* .*?failures=0\b'
    def run_precast():
        # Generate this fixture with the same Core archive under test. Never
        # depend on a mutable fixture from another worktree or a player's save.
        sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
        gen = out / 'precast-fixture-generator'
        invoke('precast-fixture-build', ['c++', '-std=c++17', '-O0', '-g', '-arch', 'arm64', '-isysroot', sdk,
               '-I' + str(ROOT / 'src'), str(ROOT / 'tests/native_fishing_bait_bridge_fixtures.cpp'),
               str(build / 'libtide_core.a'), '-o', str(gen)])
        fixtures = out / 'precast-fixtures'
        invoke('precast-fixture-generate', [str(gen), str(fixtures)], marker=r'BAIT_BRIDGE_FIXTURES count=2 save_load_valid=1')
        fixture = fixtures / 'bait-1.txt'
        report['precast_fixture_sha256'] = sha(fixture)
        godot('fishing-precast-modal', 'test_fishing_precast_main', check_marker('FISHING_PRECAST_MAIN'),
              {'MOC_PRECAST_MAIN_DIR': str(out / 'fishing-precast-modal')})
        godot('fishing-precast-live', 'test_fishing_precast_live_main', check_marker('PRECAST_LIVE_MAIN'),
              {'MOC_PRECAST_MAIN_DIR': str(out / 'fishing-precast-live'), 'MOC_PRECAST_FIXTURE': str(fixture)})
    def run_museum(include_natural, icons_only=False):
        # The test fixtures and real DTO are generated in this output directory
        # from this candidate's Core archive and matching Bridge, never from a
        # teammate's mutable cache or from a player's save.
        sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
        gen = out / 'museum-fixture-generator'
        invoke('museum-fixture-build', ['c++', '-std=c++17', '-O0', '-g', '-arch', 'arm64', '-isysroot', sdk,
               '-I' + str(ROOT / 'src'), str(ROOT / 'tests/native_museum_bridge_fixtures.cpp'),
               str(build / 'libtide_core.a'), '-o', str(gen)])
        fixtures = out / 'museum-fixtures'
        invoke('museum-fixture-generate', [str(gen), str(fixtures)], marker=r'MUSEUM_FIXTURES count=6 save_load_valid=1')
        report['museum_fixture_sha256'] = {str(p.relative_to(fixtures)): sha(p) for p in sorted(fixtures.rglob('*')) if p.is_file()}
        godot('museum-artifact-icon', 'test_museum_artifact_icon', check_marker('ARTIFACT_ICON'))
        godot('museum-icons-main', 'test_museum_icons_main', check_marker('MUSEUM_ICONS_MAIN'),
              {'MOC_MUSEUM_ICONS_DIR': str(out / 'museum-icons-main'), 'MOC_MUSEUM_FIXTURES': str(fixtures)})
        if icons_only:
            return
        dto = out / 'museum-dto'
        dto.mkdir(parents=True, exist_ok=False)
        godot('museum-bridge-dto', 'test_museum_bridge', check_marker('MUSEUM_BRIDGE'),
              {'MOC_MUSEUM_FIXTURES': str(fixtures), 'MOC_MUSEUM_DTO_OUT': str(dto)})
        report['museum_dto_sha256'] = {str(p.relative_to(dto)): sha(p) for p in sorted(dto.rglob('*')) if p.is_file()}
        godot('museum-art', 'test_museum_art', check_marker('MUSEUM_ART'))
        godot('museum-ui', 'test_museum_ui', check_marker('MUSEUM_UI'))
        godot('museum-real-dto-ui', 'test_museum_real_dto', check_marker('MUSEUM_REAL_DTO'),
              {'MOC_MUSEUM_DTO_DIR': str(dto)})
        godot('museum-main', 'test_museum_client_main', check_marker('MUSEUM_CLIENT_MAIN'),
              {'MOC_MUSEUM_MAIN_DIR': str(out / 'museum-main')})
        if include_natural:
            godot('museum-natural-main', 'test_museum_natural_main', check_marker('MUSEUM_NATURAL_MAIN'),
                  {'MOC_MUSEUM_NATURAL_MAIN_DIR': str(out / 'museum-natural-main')})
        else:
            report.setdefault('not_run', []).append('museum-natural-main')
    def run_lost_books():
        # Fixture scope is explicit: it covers Main routing, not natural acquisition.
        godot('lost-books-ui', 'test_lost_books_ui', check_marker('LOST_BOOKS_UI'))
        godot('museum-status-ui', 'test_museum_status_layout', check_marker('MUSEUM_STATUS'))
        sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
        dto_gen = out / 'lost-books-dto-fixture-generator'
        invoke('lost-books-dto-fixture-build', ['c++', '-std=c++17', '-O0', '-g', '-arch', 'arm64', '-isysroot', sdk,
               '-I' + str(ROOT / 'src'), str(ROOT / 'tests/native_museum_bridge_fixtures.cpp'),
               str(build / 'libtide_core.a'), '-o', str(dto_gen)])
        dto_dir = out / 'lost-books-dto'
        invoke('lost-books-dto-fixture-generate', [str(dto_gen), str(dto_dir)], marker=r'MUSEUM_FIXTURES count=6 save_load_valid=1')
        godot('lost-books-bridge', 'test_lost_books_bridge', check_marker('LOST_BOOKS'),
              {'MOC_LOST_BOOKS_DIR': str(dto_dir)})
        dto_names = ['locked.json', 'all-books.json', 'fifth-donation.json']
        report['lost_books_dto_sha256'] = {name: sha(dto_dir / name) for name in dto_names}
        godot('lost-books-real-dto-ui', 'test_lost_books_real_dto', check_marker('LOST_BOOKS_REAL_DTO'),
              {'MOC_LOST_BOOKS_DIR': str(dto_dir)})
        gen = out / 'lost-books-client-fixture-generator'
        invoke('lost-books-fixture-build', ['c++', '-std=c++17', '-O0', '-g', '-arch', 'arm64', '-isysroot', sdk,
               '-I' + str(ROOT / 'src'), str(ROOT / 'tests/native_lost_books_client_fixture.cpp'),
               str(build / 'libtide_core.a'), '-o', str(gen)])
        fixtures = out / 'lost-books-fixtures'
        invoke('lost-books-fixture-generate', [str(gen), str(fixtures)], marker=r'LOST_BOOKS_CLIENT_FIXTURE count=1 save_load_valid=1')
        fixture = fixtures / 'lost-books-four-donations.txt'
        report['lost_books_fixture_sha256'] = sha(fixture)
        godot('lost-books-client-main', 'test_lost_books_client_main', check_marker('LOST_BOOKS_CLIENT_MAIN'),
              {'MOC_LOST_BOOKS_CLIENT_DIR': str(out / 'lost-books-client-main'),
               'MOC_LOST_BOOKS_CLIENT_FIXTURE': str(fixture)})
        report.setdefault('not_run', []).append('lost-books-natural-five-collection-route')
    try:
        if args.lost_books_only:
            run_lost_books()
        elif args.precast_only:
            run_precast()
        elif args.museum_icons_only:
            run_museum(False, icons_only=True)
        elif args.museum_only:
            run_museum(True)
        else:
            if not args.quick:
                sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
                gen = out / 'social-player-generator'
                invoke('social-generator-build', ['c++', '-std=c++17', '-O0', '-g', '-arch', 'arm64', '-isysroot', sdk,
                       '-I' + str(ROOT / 'src'), str(ROOT / 'tests/native_social_player_fixtures.cpp'),
                       str(build / 'libtide_core.a'), '-o', str(gen)])
                fixtures = out / 'social-player-fixtures'
                invoke('social-generator', [str(gen), str(fixtures)])
                report['generated_fixtures_sha256'] = {str(p.relative_to(fixtures)): sha(p) for p in sorted(fixtures.rglob('*')) if p.is_file()}
                godot('social-fixtures', 'test_social_gameplay', check_marker('SOCIAL_GAMEPLAY'),
                      {'MOC_SOCIAL_PLAYER_FIXTURES': str(fixtures), 'MOC_SOCIAL_GAMEPLAY_DIR': str(out / 'social-fixtures')})
                for target in (6, 10, 11):
                    godot('social-normal-' + str(target), 'test_social_gameplay', check_marker('SOCIAL_NORMAL'),
                          {'MOC_SOCIAL_TARGET_ID': str(target), 'MOC_SOCIAL_SKIP_DATE': '1' if target == 11 else '0',
                           'MOC_SOCIAL_GAMEPLAY_DIR': str(out / ('social-normal-' + str(target)))})
            for phase in ('suite', 'write', 'read', 'keyboard', 'quit'):
                name = 'audio-' + phase
                directory = out / ('audio-shared' if phase in ('write', 'read') else name)
                godot(name, 'test_audio_main', check_marker('AUDIO_MAIN_QUIT' if phase == 'quit' else 'AUDIO_MAIN'),
                      {'MOC_AUDIO_MAIN_PHASE': phase, 'MOC_AUDIO_MAIN_DIR': str(directory)})
            godot('audio-early', 'test_audio_early_quit', check_marker('AUDIO_EARLY_QUIT'), {'MOC_AUDIO_EXIT_DIR': str(out / 'audio-early')})
            # Actual Main/Bridge/UI fishing paths run in separate processes and slots.
            # A missing API, nonzero exit, missing marker or diagnostic is a failure.
            for phase in ('suite', 'quit'):
                name = 'fishing-' + phase
                godot(name, 'test_fishing_main', check_marker('FISHING_MAIN_QUIT' if phase == 'quit' else 'FISHING_MAIN'),
                      {'MOC_FISHING_MAIN_PHASE': phase, 'MOC_FISHING_MAIN_DIR': str(out / name)})
            godot('fishing-notice', 'test_fishing_notice', check_marker('FISHING_NOTICE'),
                  {'MOC_FISH_NOTICE_DIR': str(out / 'fishing-notice')})
            run_precast()
            run_museum(not args.quick)
            run_lost_books()
            for name, script, marker in [('audio-ui', 'test_audio_ui', r'AUDIO_UI: [1-9][0-9]* checks, 0 failures'),
                                        ('sale-ui', 'test_sale_ui', check_marker('SALE_UI_FIXTURE')),
                                        ('social-ui', 'test_social_player_ui', check_marker('SOCIAL_PLAYER_UI')),
                                        ('pasture-ui', 'test_pasture_ui', check_marker('PASTURE_UI')),
                                        ('unified-ui', 'test_unified_ui', check_marker('UNIFIED_UI_FIXTURE'))]:
                godot(name, script, marker)
            for name, script, variable, phase in [('audio-husbandry', 'test_unified_audio_husbandry', 'MOC_UNIFIED_AUDIO_DIR', 'unified_audio_husbandry'),
                                                   ('pasture-gameplay', 'test_unified_pasture_gameplay', 'MOC_UNIFIED_PASTURE_DIR', 'unified_pasture'),
                                                   ('cross-system', 'test_unified_cross_system', 'MOC_UNIFIED_CROSS_DIR', 'unified_cross_system')]:
                godot(name, script, check_marker('AUDIO_MAIN') + r'.*phase=' + phase, {variable: str(out / name)})
        after = snapshot(engine)
        (out / 'candidate-after.json').write_text(json.dumps(after, indent=2) + '\n')
        if after != before:
            raise RuntimeError('candidate or engine changed during run')
        report['status'] = 'passed'
    except Exception as exc:
        report['status'] = 'failed'
        report['error'] = str(exc)
    finally:
        (out / 'verification-result.json').write_text(json.dumps(report, indent=2) + '\n')
    prefix = 'UNIFIED_CLIENT_LOST_BOOKS_' if args.lost_books_only else 'UNIFIED_CLIENT_MUSEUM_ICONS_' if args.museum_icons_only else 'UNIFIED_CLIENT_MUSEUM_' if args.museum_only else 'UNIFIED_CLIENT_PRECAST_' if args.precast_only else 'UNIFIED_CLIENT_QUICK_' if args.quick else 'UNIFIED_CLIENT_'
    print(prefix + report['status'].upper(), out)
    return 0 if report['status'] == 'passed' else 1

if __name__ == '__main__':
    sys.exit(main())
