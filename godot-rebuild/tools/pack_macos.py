#!/usr/bin/env python3
"""Build a local macOS .app using --export-pack and an existing editor binary.

The source project is copied before import/export; player data and source are
untouched. This deliberately avoids downloading all export templates. Use an
actual release template and Developer ID signing for a production distribution.
"""
import argparse
import datetime
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import unicodedata


def candidate_project_config(original, user_dir):
    """Return an export-copy configuration; absent override preserves all bytes."""
    if user_dir is None:
        return original, None
    if (not user_dir or len(user_dir.encode('utf-8')) > 160 or
            not user_dir[0].isalnum() or
            any(not (c.isalnum() or c in '._-') for c in user_dir)):
        raise ValueError('Candidate user directory must be a simple nonempty folder name, without paths or whitespace')
    text = original.decode('utf-8')
    sections = list(re.finditer(r'(?m)^\[([^\]\r\n]+)\][ \t]*(?:\r?\n|$)', text))
    matches = [i for i, section in enumerate(sections) if section[1] == 'application']
    if len(matches) != 1:
        raise ValueError('Candidate export requires exactly one [application] section')
    index = matches[0]
    start = sections[index].end()
    end = sections[index + 1].start() if index + 1 < len(sections) else len(text)
    body = text[start:end]
    if re.search(r'(?m)^config/(?:use_custom_user_dir|custom_user_dir_name)\.[^=\r\n]+=', body):
        raise ValueError('Candidate export cannot inherit feature-specific user directory overrides')
    current = re.findall(r'(?m)^config/custom_user_dir_name[ \t]*=([^\r\n]*)', body)
    if len(current) > 1:
        raise ValueError('Duplicate application/config/custom_user_dir_name')
    previous = json.loads(current[0]) if current else None
    custom_enabled = re.findall(r'(?m)^config/use_custom_user_dir[ \t]*=([^\r\n]*)', body)
    project_name = re.findall(r'(?m)^config/name[ \t]*=([^\r\n]*)', body)
    effective_previous = previous
    if not effective_previous and custom_enabled == ['true'] and len(project_name) == 1:
        effective_previous = json.loads(project_name[0])
    normalize = lambda value: unicodedata.normalize('NFC', value).casefold()
    if isinstance(effective_previous, str) and normalize(effective_previous) == normalize(user_dir):
        raise ValueError('Candidate user directory must differ from the source profile')
    newline = '\r\n' if '\r\n' in body else '\n'
    for key, value in [('config/use_custom_user_dir', 'true'),
                       ('config/custom_user_dir_name', json.dumps(user_dir, ensure_ascii=False))]:
        pattern = re.compile(r'(?m)^' + re.escape(key) + r'[ \t]*=[^\r\n]*(?:\r?\n|$)')
        if len(pattern.findall(body)) > 1:
            raise ValueError('Duplicate application/' + key)
        replacement = key + '=' + value + newline
        if pattern.search(body):
            body = pattern.sub(lambda _match: replacement, body, count=1)
        else:
            body += ('' if not body or body.endswith(('\n', '\r')) else newline) + replacement
    effective = (text[:start] + body + text[end:]).encode('utf-8')
    return effective, {
        'schema': 1, 'candidate_user_dir': user_dir, 'source_user_dir': previous,
        'requested_project_keys': ['application/config/use_custom_user_dir',
                                   'application/config/custom_user_dir_name'],
        'source_config_sha256': hashlib.sha256(original).hexdigest(),
        'effective_config_before_import_sha256': hashlib.sha256(effective).hexdigest(),
        'scope': 'Export-copy profile override only; source and installed player data are not modified',
    }

LAUNCHER = r'''
#include <mach-o/dyld.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
int main(int argc, char **argv) {
    char executable[PATH_MAX], canonical[PATH_MAX];
    uint32_t length = sizeof(executable);
    if (_NSGetExecutablePath(executable, &length) || !realpath(executable, canonical)) {
        perror("Find app executable"); return 1;
    }
    char *slash = strrchr(canonical, '/');
    if (!slash) return 1;
    *slash = '\0';
    char engine[PATH_MAX], resources[PATH_MAX], pack[PATH_MAX];
    snprintf(engine, sizeof(engine), "%s/Godot", canonical);
    snprintf(resources, sizeof(resources), "%s/../Resources", canonical);
    snprintf(pack, sizeof(pack), "%s/game.pck", resources);
    char **args = calloc((size_t)argc + 7, sizeof(char*));
    if (!args) return 1;
    int n = 0;
    args[n++] = engine; args[n++] = "--path"; args[n++] = resources;
    args[n++] = "--main-pack"; args[n++] = pack;
    for (int i = 1; i < argc; ++i) {
        if (strncmp(argv[i], "-psn_", 5) != 0) args[n++] = argv[i];
    }
    args[n] = NULL;
    execv(engine, args);
    perror("Start bundled game"); return 1;
}
'''

def run(args, **kwargs):
    print('+', ' '.join(str(x) for x in args), flush=True)
    return subprocess.run([str(x) for x in args], check=True, **kwargs)

def minimum_macos_version(binary):
    """Read every macOS slice, including older LC_VERSION_MIN_MACOSX records."""
    inspected = subprocess.run(['xcrun', 'vtool', '-show-build', str(binary)],
                               capture_output=True, text=True)
    if inspected.returncode:
        raise SystemExit('Cannot inspect minimum macOS version for '+str(binary)+': '+inspected.stderr.strip())
    versions = []
    for block in re.split(r'(?=^Load command \d+\s*$)', inspected.stdout, flags=re.MULTILINE):
        modern = re.search(r'^\s*cmd\s+LC_BUILD_VERSION\s*$', block, re.MULTILINE)
        legacy = re.search(r'^\s*cmd\s+LC_VERSION_MIN_MACOSX\s*$', block, re.MULTILINE)
        if modern and re.search(r'^\s*platform\s+MACOS\s*$', block, re.MULTILINE):
            match = re.search(r'^\s*minos\s+(\d+(?:\.\d+){0,2})\s*$', block, re.MULTILINE)
        elif legacy:
            match = re.search(r'^\s*version\s+(\d+(?:\.\d+){0,2})\s*$', block, re.MULTILINE)
        else:
            continue
        if not match:
            raise SystemExit('Unrecognized macOS minimum-version record in '+str(binary))
        numbers = tuple(int(part) for part in match.group(1).split('.'))
        versions.append(numbers + (0,) * (3-len(numbers)))
    if not versions:
        raise SystemExit('No macOS minimum-version load command found in '+str(binary))
    return max(versions)


def is_macho(path):
    with path.open('rb') as source:
        return source.read(4) in (
            bytes.fromhex('feedface'), bytes.fromhex('cefaedfe'),
            bytes.fromhex('feedfacf'), bytes.fromhex('cffaedfe'),
            bytes.fromhex('cafebabe'), bytes.fromhex('bebafeca'),
            bytes.fromhex('cafebabf'), bytes.fromhex('bfbafeca'))


def build(options):
    project = options.project.resolve()
    engine_app = options.godot_app.resolve()
    output = options.output.resolve()
    if not (project / 'project.godot').is_file():
        raise SystemExit('Input must be a Godot project directory')
    source_config = (project / 'project.godot').read_bytes()
    try:
        effective_config, candidate_profile = candidate_project_config(
            source_config, getattr(options, 'candidate_user_dir', None))
    except (ValueError, UnicodeError) as error:
        raise SystemExit(str(error)) from error
    if output.suffix != '.app':
        raise SystemExit('--output must end in .app')
    if project == output or output.is_relative_to(project):
        raise SystemExit('Output app must be outside the source Godot project')
    engine = engine_app / 'Contents/MacOS/Godot'
    if not engine.is_file():
        raise SystemExit('Godot.app is missing Contents/MacOS/Godot')
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='moc-pack-') as temporary:
        temp = Path(temporary)
        staged = temp / 'project'
        shutil.copytree(project, staged, symlinks=False,
            ignore=shutil.ignore_patterns('.git', '.godot', '._*', '*.pck', '*.zip', '*.app', '*.log', '*.tmp'))
        if candidate_profile is not None:
            (staged / 'project.godot').write_bytes(effective_config)
        preset = staged / 'export_presets.cfg'
        if options.preset is None:
            preset.write_text('[preset.0]\nname="Local macOS Sample"\nplatform="macOS"\nrunnable=true\nexport_filter="all_resources"\ninclude_filter="*.inc,*.json,*.txt,*.csv"\nexclude_filter=""\nexport_path=""\nscript_export_mode=2\n[preset.0.options]\nbinary_format/architecture="arm64"\napplication/bundle_identifier="'+options.bundle_id+'"\n')
            preset_name = 'Local macOS Sample'
        else:
            preset_name = options.preset
            if not preset.exists():
                raise SystemExit('--preset requires export_presets.cfg in source project')
        run([engine, '--headless', '--path', staged, '--editor', '--import', '--quit'])
        pack = temp / 'game.pck'
        run([engine, '--headless', '--path', staged, '--export-pack', preset_name, pack])
        if not pack.is_file() or pack.stat().st_size == 0:
            raise SystemExit('Godot did not produce a resource pack')
        app = temp / output.name
        mac = app / 'Contents/MacOS'
        resources = app / 'Contents/Resources'
        mac.mkdir(parents=True); resources.mkdir(parents=True)
        if candidate_profile is not None:
            if (project / 'project.godot').read_bytes() != source_config:
                raise SystemExit('Source project configuration changed during candidate export')
            candidate_profile['effective_config_after_export_sha256'] = hashlib.sha256(
                (staged / 'project.godot').read_bytes()).hexdigest()
            candidate_profile['source_config_unchanged'] = True
            (resources / 'candidate-profile.json').write_text(
                json.dumps(candidate_profile, ensure_ascii=False, indent=2) + '\n')
        shutil.copyfile(engine, mac / 'Godot'); os.chmod(mac / 'Godot', 0o755)
        shutil.copyfile(pack, resources / 'game.pck')
        # Native libraries cannot be loaded directly from PCK. Keep their res://
        # relative paths on disk beneath the explicit resource directory.
        native = []
        for source in staged.rglob('*.dylib'):
            if '.godot' in source.parts:
                continue
            target = resources / source.relative_to(staged)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, target); os.chmod(target, 0o755)
            native.append(target)
        for source in staged.rglob('*.framework'):
            if source.is_dir() and '.godot' not in source.parts:
                target = resources / source.relative_to(staged)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copytree(source, target, symlinks=True)
        # Declare the actual requirement of the runtime and every packaged
        # native library, rather than a lower launcher-only deployment target.
        binaries = [mac / 'Godot', *native]
        for framework in resources.rglob('*.framework'):
            if framework.is_dir():
                binaries.extend(p for p in framework.rglob('*') if p.is_file() and is_macho(p))
        versions = [minimum_macos_version(binary) for binary in sorted(set(p.resolve() for p in binaries))]
        minimum = max(versions)
        minimum_version = '.'.join(str(part) for part in minimum[:2])
        if minimum[2]:
            minimum_version += '.'+str(minimum[2])
        print('REQUIRED_MACOS_VERSION', minimum_version, flush=True)
        launcher = temp / 'launcher.c'; launcher.write_text(LAUNCHER)
        sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
        run(['cc', '-arch', 'arm64', '-isysroot', sdk, '-mmacosx-version-min='+minimum_version,
             '-O2', launcher, '-o', mac / 'Intertidal'])
        info = dict(CFBundleExecutable='Intertidal', CFBundleName=options.name,
            CFBundleDisplayName=options.name, CFBundleIdentifier=options.bundle_id,
            CFBundlePackageType='APPL', CFBundleShortVersionString=getattr(options, 'short_version', '0.1'),
            CFBundleVersion=options.version, NSHighResolutionCapable=True,
            LSMinimumSystemVersion=minimum_version, LSApplicationCategoryType='public.app-category.games')
        if options.icon:
            shutil.copyfile(options.icon, resources / 'Game.icns')
            info['CFBundleIconFile'] = 'Game.icns'
        (app / 'Contents/Info.plist').write_bytes(plistlib.dumps(info))
        # A copied signed Godot binary can be killed by macOS until re-signed
        # for its new bundle context. Ad-hoc signing is sufficient for local use.
        for item in [mac / 'Godot', *native, mac / 'Intertidal']:
            run(['codesign', '--force', '--sign', '-', item])
        run(['codesign', '--force', '--deep', '--sign', '-', app])
        run(['codesign', '--verify', '--deep', '--strict', app])
        archive = output.with_suffix('.zip')
        if archive.exists():
            archive_backup = archive.with_name(archive.name + '.previous-' + datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))
            archive.rename(archive_backup)
        run(['ditto', '-c', '-k', '--keepParent', '--norsrc', '--noextattr', app, archive])
        print('CLEAN_SIGNED_ARCHIVE', archive)
        if output.exists():
            backup = output.with_name(output.name + '.previous-' + datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))
            if backup.exists():
                raise SystemExit('Backup destination already exists: '+str(backup))
            output.rename(backup)
            print('Previous output preserved:', backup)
        shutil.copytree(app, output, symlinks=True)
        # File-provider-backed Documents folders can add empty FinderInfo to
        # the newly copied .app. Strip only signing-forbidden metadata on our
        # own output, then sign and verify the actual delivered location.
        for attribute in ['com.apple.FinderInfo', 'com.apple.ResourceFork']:
            subprocess.run(['xattr', '-dr', attribute, str(output)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        run(['codesign', '--force', '--deep', '--sign', '-', output])
        verified = subprocess.run(['codesign', '--verify', '--deep', '--strict', str(output)],
                                  capture_output=True, text=True)
        if verified.returncode:
            has_provider_metadata = subprocess.run(['xattr', '-p', 'com.apple.fileprovider.fpfs#P', str(output)],
                                                    capture_output=True).returncode == 0
            if 'resource fork' in verified.stderr and has_provider_metadata:
                print('SIGNATURE_NOTE: Documents/FileProvider automatically adds FinderInfo to this output app.')
                print('SIGNATURE_NOTE: Clean staged app was verified; signed ZIP is preserved. Install to a non-FileProvider folder.')
            else:
                print(verified.stderr)
                verified.check_returncode()
        else:
            print('DELIVERED_SIGNATURE_VERIFY_OK')
        print('APP_READY', output)
        print('LAUNCHER', output / 'Contents/MacOS/Intertidal')
        print('NOTE: local arm64 sample with universal editor runtime; no export templates or notarization.')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--project', type=Path, required=True)
    parser.add_argument('--godot-app', type=Path, default=Path(__file__).resolve().parent.parent/'Godot.app')
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--name', default='潮间带·重建样板')
    parser.add_argument('--bundle-id', default='local.midofchaos.rebuild')
    parser.add_argument('--version', default='20261106.1')
    parser.add_argument('--short-version', default='0.1', help='Marketing version shown by Finder, e.g. 8.3.0')
    parser.add_argument('--preset')
    parser.add_argument('--candidate-user-dir',
                        help='Isolated candidate profile folder; overrides only the temporary export copy. Omit for normal release behavior.')
    parser.add_argument('--icon', type=Path)
    build(parser.parse_args())
