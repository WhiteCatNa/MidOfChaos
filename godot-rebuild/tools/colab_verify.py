#!/usr/bin/env python3
"""Run MidOfChaos headless CMake/CTest, Linux GDExtension, and Godot suites on Google Colab.

Features:
- Isolated Colab session state via ``--config`` (defaults to a per-run temp file) and named ``--session``.
- Safe compute-unit hygiene: ``--stop-on-exit`` defaults to True so idle VMs are always stopped in a
  ``finally`` block (including on failures or Ctrl-C). Pass ``--keep`` or ``--no-stop-on-exit`` to
  retain a warm VM for rapid iterative runs.
- Fast code-only delta tar upload: excludes ``.git``, ``__pycache__``, ``shots``, build trees, and
  large cached assets whenever ``/content/moc-cache/assets`` already exists on the remote VM.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time


REPO_DEFAULT = Path(__file__).resolve().parents[2]
DEFAULT_GODOT_VERSION = os.environ.get("MOC_COLAB_GODOT_VERSION", "4.7.2-stable")
DEFAULT_GODOT_URL_TEMPLATE = (
    "https://github.com/godotengine/godot/releases/download/"
    "{version}/Godot_v{version}_linux.x86_64.zip"
)
VALID_SUITES = ("ctest", "gdextension", "godot", "fishing", "backend", "client")
ALL_SUITES = ("ctest", "gdextension", "godot", "fishing", "backend")

EXCLUDED_DIR_NAMES = {
    ".git",
    ".godot",
    "__pycache__",
    ".deps",
    ".pytest_cache",
    ".mypy_cache",
    ".ruff_cache",
    "shots",
    "build",
    "dist",
    "out",
}
EXCLUDED_DIR_PREFIXES = ("build-", "cmake-build-")
EXCLUDED_FILE_NAMES = {".DS_Store"}
EXCLUDED_SUFFIXES = {
    ".o",
    ".a",
    ".dylib",
    ".so",
    ".dll",
    ".pyc",
    ".pyo",
    ".bak",
    ".tmp",
    ".log",
    ".pck",
}


REMOTE_PROBE_SCRIPT = r"""
import json, os, shutil
from pathlib import Path

cache = Path("/content/moc-cache")
assets_dir = cache / "assets"
proj_assets_dir = cache / "project-assets"
unified_assets = (assets_dir / "assets").is_dir()
unified_proj_assets = (assets_dir / "godot-rebuild" / "project" / "assets").is_dir()
godot_cpp = cache / "godot-cpp" / "CMakeLists.txt"

godot_bin = None
for search_dir in (cache, cache / "godot"):
    if not search_dir.is_dir():
        continue
    for cand in sorted(search_dir.rglob("Godot*_linux*")):
        if cand.is_file() and os.access(cand, os.X_OK):
            godot_bin = str(cand)
            break
    if godot_bin:
        break

def has_files(path: Path) -> bool:
    return path.is_dir() and any(path.iterdir())

try:
    import PIL  # noqa: F401
    has_pil = True
except Exception:
    has_pil = False

info = {
    "has_assets": has_files(assets_dir),
    "has_project_assets": has_files(proj_assets_dir) or unified_proj_assets,
    "unified_assets_cache": unified_assets,
    "has_dot_godot": has_files(cache / "dot-godot"),
    "has_godot_cpp": godot_cpp.is_file(),
    "godot_bin": godot_bin,
    "cpu_count": os.cpu_count() or 2,
    "has_cmake": shutil.which("cmake") is not None,
    "has_ninja": shutil.which("ninja") is not None,
    "has_ccache": shutil.which("ccache") is not None,
    "has_unzip": shutil.which("unzip") is not None,
    "has_pil": has_pil,
}
print("MOC_PROBE_JSON=" + json.dumps(info, sort_keys=True), flush=True)
"""


REMOTE_RUNNER_TEMPLATE = r"""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile
import time
import urllib.request
import zipfile

CFG = json.loads(__CFG_JSON__)

WORK_ROOT = Path("/content/moc")
CACHE_ROOT = Path("/content/moc-cache")
CTEST_BUILD = Path("/content/moc-build-ctest")
GODOT_BUILD = Path("/content/moc-build-godot")
OUT_ROOT = Path("/content/moc-verify-out")
CODE_TAR = Path("/content/moc-code.tar.gz")
ASSETS_TAR = Path("/content/moc-assets.tar.gz")


def log(msg: str) -> None:
    print(f"[colab-verify] {msg}", flush=True)


def run_cmd(cmd, cwd=None, env=None, check=True):
    cmd_str = [str(c) for c in cmd]
    log("$ " + " ".join(cmd_str))
    proc = subprocess.run(cmd_str, cwd=str(cwd) if cwd else None, env=env)
    if check and proc.returncode != 0:
        raise RuntimeError(f"Command failed (exit={proc.returncode}): {' '.join(cmd_str)}")
    return proc.returncode


def link_or_copy_tree(src: Path, dst: Path) -> None:
    if not src.is_dir():
        return
    if dst.is_symlink() or dst.is_file():
        dst.unlink()
    elif dst.is_dir():
        shutil.rmtree(dst)
    dst.parent.mkdir(parents=True, exist_ok=True)
    rc = subprocess.run(["cp", "-al", str(src), str(dst)], check=False).returncode
    if rc != 0:
        os.symlink(src, dst, target_is_directory=True)


def ensure_system_deps(need_godot: bool) -> None:
    missing = []
    if shutil.which("cmake") is None:
        missing.append("cmake")
    if shutil.which("ninja") is None:
        missing.append("ninja-build")
    if need_godot and shutil.which("unzip") is None:
        missing.append("unzip")
    try:
        import PIL  # noqa: F401
    except Exception:
        missing.append("python3-pil")
    if not missing:
        return
    log("Installing missing packages: " + ", ".join(missing))
    env = os.environ.copy()
    env["DEBIAN_FRONTEND"] = "noninteractive"
    run_cmd(["apt-get", "-qq", "update"], env=env)
    run_cmd(["apt-get", "-qq", "install", "-y", "--no-install-recommends", *missing], env=env)


def prepare_workspace() -> None:
    CACHE_ROOT.mkdir(parents=True, exist_ok=True)
    if OUT_ROOT.exists():
        shutil.rmtree(OUT_ROOT)
    OUT_ROOT.mkdir(parents=True, exist_ok=True)

    if not CFG["incremental"]:
        for build_dir in (CTEST_BUILD, GODOT_BUILD):
            if build_dir.exists():
                shutil.rmtree(build_dir)

    if ASSETS_TAR.is_file():
        log(f"Extracting uploaded assets into {CACHE_ROOT}...")
        staging = CACHE_ROOT / "_staging_assets"
        if staging.exists():
            shutil.rmtree(staging)
        staging.mkdir(parents=True, exist_ok=True)
        with tarfile.open(ASSETS_TAR, "r:gz") as tf:
            tf.extractall(staging)
        if (staging / "assets").is_dir():
            target = CACHE_ROOT / "assets"
            if target.exists():
                shutil.rmtree(target)
            shutil.move(str(staging / "assets"), str(target))
        proj_src = staging / "godot-rebuild" / "project" / "assets"
        if proj_src.is_dir():
            target = CACHE_ROOT / "project-assets"
            if target.exists():
                shutil.rmtree(target)
            shutil.move(str(proj_src), str(target))
        shutil.rmtree(staging, ignore_errors=True)
        ASSETS_TAR.unlink(missing_ok=True)

    if WORK_ROOT.exists():
        shutil.rmtree(WORK_ROOT)
    WORK_ROOT.mkdir(parents=True, exist_ok=True)

    log(f"Extracting code delta archive into {WORK_ROOT}...")
    with tarfile.open(CODE_TAR, "r:gz") as tf:
        tf.extractall(WORK_ROOT)
    CODE_TAR.unlink(missing_ok=True)

    if (CACHE_ROOT / "assets" / "assets").is_dir():
        # Unified cache layout: /content/moc-cache/assets/{assets,godot-rebuild/project/assets}
        if not (WORK_ROOT / "assets").exists():
            link_or_copy_tree(CACHE_ROOT / "assets" / "assets", WORK_ROOT / "assets")
        proj_cached = CACHE_ROOT / "assets" / "godot-rebuild" / "project" / "assets"
        if proj_cached.is_dir() and not (WORK_ROOT / "godot-rebuild/project/assets").exists():
            link_or_copy_tree(proj_cached, WORK_ROOT / "godot-rebuild/project/assets")
    else:
        if (CACHE_ROOT / "assets").is_dir() and not (WORK_ROOT / "assets").exists():
            link_or_copy_tree(CACHE_ROOT / "assets", WORK_ROOT / "assets")
        if (CACHE_ROOT / "project-assets").is_dir() and not (WORK_ROOT / "godot-rebuild/project/assets").exists():
            link_or_copy_tree(CACHE_ROOT / "project-assets", WORK_ROOT / "godot-rebuild/project/assets")

    if (CACHE_ROOT / "dot-godot").is_dir() and not (WORK_ROOT / "godot-rebuild/project/.godot").exists():
        link_or_copy_tree(CACHE_ROOT / "dot-godot", WORK_ROOT / "godot-rebuild/project/.godot")

    # Verification scripts invoke `git rev-parse HEAD` to fingerprint the source snapshot.
    if not (WORK_ROOT / ".git").exists():
        run_cmd(["git", "init", "-q"], cwd=WORK_ROOT)
        run_cmd(["git", "config", "user.name", "colab-verify"], cwd=WORK_ROOT)
        run_cmd(["git", "config", "user.email", "colab-verify@local"], cwd=WORK_ROOT)
        run_cmd(
            ["git", "commit", "--allow-empty", "-q", "-m", f"snapshot {CFG['local_head']}"],
            cwd=WORK_ROOT,
        )


def ensure_godot_binary() -> Path:
    for search_dir in (CACHE_ROOT, CACHE_ROOT / "godot" / CFG["godot_version"], CACHE_ROOT / "godot"):
        if not search_dir.is_dir():
            continue
        for cand in sorted(search_dir.rglob("Godot*_linux*")):
            if cand.is_file():
                cand.chmod(cand.stat().st_mode | 0o755)
                return cand
    godot_dir = CACHE_ROOT / "godot" / CFG["godot_version"]
    godot_dir.mkdir(parents=True, exist_ok=True)
    zip_path = godot_dir / "godot.zip"
    url = CFG["godot_url"]
    log(f"Downloading Godot Linux headless binary from {url}...")
    urllib.request.urlretrieve(url, str(zip_path))
    with zipfile.ZipFile(zip_path, "r") as zf:
        zf.extractall(godot_dir)
    zip_path.unlink(missing_ok=True)
    for cand in sorted(godot_dir.rglob("Godot*_linux*")):
        if cand.is_file():
            cand.chmod(cand.stat().st_mode | 0o755)
            return cand
    raise RuntimeError(f"No Godot Linux binary found after extracting {url}")


def suite_ctest(jobs: int) -> None:
    env = os.environ.copy()
    cmake_cmd = [
        "cmake",
        "-S",
        str(WORK_ROOT),
        "-B",
        str(CTEST_BUILD),
        "-DCMAKE_BUILD_TYPE=Release",
        "-DINTERTIDAL_BUILD_APP=OFF",
    ]
    if shutil.which("ninja") is not None:
        cmake_cmd += ["-G", "Ninja"]
    if shutil.which("ccache") is not None:
        env["CCACHE_DIR"] = str(CACHE_ROOT / "ccache")
        cmake_cmd += ["-DCMAKE_CXX_COMPILER_LAUNCHER=ccache"]
    run_cmd(cmake_cmd, env=env)
    run_cmd(["cmake", "--build", str(CTEST_BUILD), "-j", str(jobs)], env=env)
    ctest_cmd = [
        "ctest",
        "--test-dir",
        str(CTEST_BUILD),
        "--output-on-failure",
        "-j",
        str(jobs),
    ]
    if CFG["ctest_regex"]:
        ctest_cmd += ["-R", CFG["ctest_regex"]]
    run_cmd(ctest_cmd, env=env)


def suite_gdextension(jobs: int) -> None:
    env = os.environ.copy()
    env["GODOT_CPP_DIR"] = str(CACHE_ROOT / "godot-cpp")
    env["MOC_BUILD_DIR"] = str(GODOT_BUILD)
    env["MOC_JOBS"] = str(jobs)
    if shutil.which("ccache") is not None:
        env["CCACHE_DIR"] = str(CACHE_ROOT / "ccache")
    run_cmd(["bash", str(WORK_ROOT / "godot-rebuild/tools/build_sample.sh")], cwd=WORK_ROOT, env=env)
    so_path = WORK_ROOT / "godot-rebuild/project/bin/libtide_game.so"
    if not so_path.is_file():
        raise RuntimeError(f"Expected Linux GDExtension not found: {so_path}")
    log(f"Built Linux GDExtension: {so_path} ({so_path.stat().st_size} bytes)")


def run_targeted_gd_scripts(godot_bin: Path, scripts: list[str]) -> None:
    project = WORK_ROOT / "godot-rebuild/project"
    target_out = OUT_ROOT / "gd-scripts"
    target_out.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    env["GODOT_SILENCE_ROOT_WARNING"] = "1"

    import_log = target_out / "import.log"
    with import_log.open("w") as f:
        rc = subprocess.run(
            [str(godot_bin), "--headless", "--audio-driver", "Dummy", "--path", str(project), "--editor", "--import", "--quit"],
            cwd=str(WORK_ROOT),
            env=env,
            stdout=f,
            stderr=subprocess.STDOUT,
        ).returncode
    if rc != 0:
        raise RuntimeError(f"Godot --import failed (exit={rc}); tail:\n" + import_log.read_text(errors="replace")[-2000:])

    fail_pat = re.compile(r"SCRIPT ERROR|ERROR:|_FAIL\b|FAIL:")
    failures = []
    for script in scripts:
        script_path = WORK_ROOT / "godot-rebuild/tests" / script
        if not script_path.is_file():
            raise RuntimeError(f"Requested GDScript test does not exist: {script_path}")
        log_path = target_out / f"{script_path.stem}.log"
        log(f"Running GDScript: {script}")
        with log_path.open("w") as f:
            rc = subprocess.run(
                [
                    str(godot_bin),
                    "--headless",
                    "--audio-driver",
                    "Dummy",
                    "--path",
                    str(project),
                    "--script",
                    str(script_path),
                ],
                cwd=str(WORK_ROOT),
                env=env,
                stdout=f,
                stderr=subprocess.STDOUT,
            ).returncode
        text = log_path.read_text(errors="replace")
        bad_lines = [line for line in text.splitlines() if fail_pat.search(line)]
        if rc != 0 or bad_lines:
            failures.append((script, rc, bad_lines[:10], text[-1500:]))
            log(f"FAIL {script} (exit={rc}, matches={len(bad_lines)})")
        else:
            tail = text.splitlines()[-2:] if text.splitlines() else []
            log(f"PASS {script} " + (" | ".join(tail)))
    if failures:
        details = "\n".join(f"- {s}: exit={rc}, errors={errs}" for s, rc, errs, _ in failures)
        raise RuntimeError("Targeted GDScript failures:\n" + details)


def main() -> int:
    suites = list(CFG["suites"])
    need_godot = any(s in {"godot", "fishing", "backend", "client"} for s in suites)
    need_gdext = need_godot or ("gdextension" in suites)
    jobs = max(2, os.cpu_count() or 2)

    ensure_system_deps(need_godot=need_godot)
    prepare_workspace()

    godot_bin = ensure_godot_binary() if need_godot else None
    gdext_built = False

    summary = {"suites": {}, "ok": True, "local_head": CFG["local_head"]}
    for suite in suites:
        t0 = time.monotonic()
        try:
            if suite == "ctest":
                suite_ctest(jobs)
            elif suite == "gdextension":
                suite_gdextension(jobs)
                gdext_built = True
            elif suite in {"godot", "fishing", "backend", "client"}:
                so_path = WORK_ROOT / "godot-rebuild/project/bin/libtide_game.so"
                if not gdext_built and not so_path.is_file():
                    suite_gdextension(jobs)
                    gdext_built = True
                assert godot_bin is not None
                env = os.environ.copy()
                env["GODOT_BIN"] = str(godot_bin)
                env["MOC_GODOT_BIN"] = str(godot_bin)
                env["GODOT_CPP_DIR"] = str(CACHE_ROOT / "godot-cpp")
                env["MOC_BUILD_DIR"] = str(GODOT_BUILD)
                env["MOC_JOBS"] = str(jobs)
                env["GODOT_SILENCE_ROOT_WARNING"] = "1"
                if suite == "godot":
                    if CFG["gd_scripts"]:
                        run_targeted_gd_scripts(godot_bin, CFG["gd_scripts"])
                    else:
                        env["MOC_VERIFY_DIR"] = str(OUT_ROOT / "sample")
                        run_cmd(
                            ["bash", str(WORK_ROOT / "godot-rebuild/tools/verify_sample.sh")],
                            cwd=WORK_ROOT,
                            env=env,
                        )
                elif suite == "fishing":
                    run_cmd(
                        [
                            sys.executable,
                            str(WORK_ROOT / "godot-rebuild/tools/verify_fishing_core.py"),
                            "--engine",
                            str(godot_bin),
                            "--build",
                            str(GODOT_BUILD),
                            "--output",
                            str(OUT_ROOT / "fishing"),
                        ],
                        cwd=WORK_ROOT,
                        env=env,
                    )
                elif suite == "backend":
                    run_cmd(
                        [
                            sys.executable,
                            str(WORK_ROOT / "godot-rebuild/tools/verify_unified_backend.py"),
                            "--engine",
                            str(godot_bin),
                            "--build",
                            str(GODOT_BUILD),
                            "--output",
                            str(OUT_ROOT / "backend"),
                        ],
                        cwd=WORK_ROOT,
                        env=env,
                    )
                elif suite == "client":
                    run_cmd(
                        [
                            sys.executable,
                            str(WORK_ROOT / "godot-rebuild/tools/verify_unified_client.py"),
                            "--engine",
                            str(godot_bin),
                            "--build",
                            str(GODOT_BUILD),
                            "--output",
                            str(OUT_ROOT / "client"),
                        ],
                        cwd=WORK_ROOT,
                        env=env,
                    )
            else:
                raise RuntimeError(f"Unknown suite: {suite}")
            elapsed = round(time.monotonic() - t0, 2)
            summary["suites"][suite] = {"ok": True, "elapsed_s": elapsed}
            log(f"SUITE {suite}: PASS ({elapsed}s)")
        except Exception as exc:
            elapsed = round(time.monotonic() - t0, 2)
            summary["suites"][suite] = {"ok": False, "elapsed_s": elapsed, "error": str(exc)}
            summary["ok"] = False
            log(f"SUITE {suite}: FAIL ({elapsed}s) -> {exc}")
            if not CFG["continue_on_error"]:
                break

    (OUT_ROOT / "colab-summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    if CFG["archive_logs"]:
        with tarfile.open("/content/moc-verify-logs.tar.gz", "w:gz") as tf:
            tf.add(OUT_ROOT, arcname="moc-verify-out")
    log("SUMMARY " + json.dumps(summary))
    return 0 if summary["ok"] else 1


sys.exit(main())
"""


def find_colab_bin(explicit: str | None) -> str:
    if explicit:
        return explicit
    found = shutil.which("colab")
    if found:
        return found
    local_bin = Path.home() / ".local" / "bin" / "colab"
    if local_bin.is_file():
        return str(local_bin)
    return "colab"


def parse_suites(raw: str) -> list[str]:
    result: list[str] = []
    for token in raw.split(","):
        item = token.strip().lower()
        if not item:
            continue
        if item == "all":
            for s in ALL_SUITES:
                if s not in result:
                    result.append(s)
        elif item in VALID_SUITES:
            if item not in result:
                result.append(item)
        else:
            raise SystemExit(f"Unknown suite {item!r}; valid suites: {', '.join(VALID_SUITES)}, all")
    if not result:
        raise SystemExit("At least one suite must be specified via --suites")
    return result


def get_local_head(repo: Path) -> str:
    try:
        return subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"], text=True).strip()
    except Exception:
        return "unknown"


def should_exclude_rel(rel: Path, exclude_assets: bool, is_dir: bool = False) -> bool:
    parts = rel.parts
    if not parts:
        return False
    if exclude_assets:
        if parts[0] == "assets":
            return True
        if len(parts) >= 3 and parts[:3] == ("godot-rebuild", "project", "assets"):
            return True
    dir_parts = parts if is_dir else parts[:-1]
    for part in dir_parts:
        if part in EXCLUDED_DIR_NAMES:
            return True
        if any(part.startswith(prefix) for prefix in EXCLUDED_DIR_PREFIXES):
            return True
    if not is_dir:
        if rel.name in EXCLUDED_FILE_NAMES or rel.name.startswith("._"):
            return True
        if rel.suffix in EXCLUDED_SUFFIXES:
            return True
    return False


def build_code_tar(repo: Path, dest: Path, exclude_assets: bool) -> tuple[int, int]:
    file_count = 0
    with tarfile.open(dest, "w:gz", compresslevel=6) as tf:
        for dirpath, dirnames, filenames in os.walk(repo):
            rel_dir = Path(dirpath).relative_to(repo)
            dirnames[:] = [
                d
                for d in sorted(dirnames)
                if not should_exclude_rel(rel_dir / d, exclude_assets=exclude_assets, is_dir=True)
            ]
            for fname in sorted(filenames):
                rel_file = rel_dir / fname
                if should_exclude_rel(rel_file, exclude_assets=exclude_assets, is_dir=False):
                    continue
                full = Path(dirpath) / fname
                if full.is_symlink() or full.is_file():
                    tf.add(full, arcname=str(rel_file), recursive=False)
                    file_count += 1
    return file_count, dest.stat().st_size


def build_assets_tar(repo: Path, dest: Path, include_root_assets: bool, include_project_assets: bool) -> tuple[int, int]:
    file_count = 0
    roots: list[Path] = []
    if include_root_assets and (repo / "assets").is_dir():
        roots.append(Path("assets"))
    if include_project_assets and (repo / "godot-rebuild/project/assets").is_dir():
        roots.append(Path("godot-rebuild/project/assets"))
    with tarfile.open(dest, "w:gz", compresslevel=1) as tf:
        for rel_root in roots:
            base = repo / rel_root
            for dirpath, dirnames, filenames in os.walk(base):
                dirnames[:] = [d for d in sorted(dirnames) if d not in {".godot", "__pycache__"}]
                for fname in sorted(filenames):
                    if fname in EXCLUDED_FILE_NAMES or fname.startswith("._") or fname.endswith(".pyc"):
                        continue
                    full = Path(dirpath) / fname
                    rel_file = full.relative_to(repo)
                    if full.is_file():
                        tf.add(full, arcname=str(rel_file), recursive=False)
                        file_count += 1
    return file_count, dest.stat().st_size


class ColabClient:
    def __init__(self, colab_bin: str, config_path: Path, session: str, auth: str | None) -> None:
        self.colab_bin = colab_bin
        self.config_path = config_path
        self.session = session
        self.auth = auth

    def _base(self) -> list[str]:
        cmd = [self.colab_bin]
        if self.auth:
            cmd += ["--auth", self.auth]
        cmd += ["--config", str(self.config_path)]
        return cmd

    def status_ok(self) -> bool:
        proc = subprocess.run(
            self._base() + ["status", "-s", self.session],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        return proc.returncode == 0

    def new(self, gpu: str | None = None, high_mem: bool = False) -> None:
        cmd = self._base() + ["new", "-s", self.session]
        if gpu:
            cmd += ["--gpu", gpu]
        if high_mem:
            cmd += ["--high-mem"]
        subprocess.run(cmd, check=True)

    def upload(self, local_path: Path, remote_path: str) -> None:
        # Stream large archives over `colab ssh` to avoid `colab upload` 30s timeout on big files.
        if local_path.stat().st_size > 8 * 1024 * 1024:
            ssh_cmd = self._base() + ["ssh", "-s", self.session, "--", "bash", "-c", f'cat > "$1"', "--", remote_path]
            with local_path.open("rb") as fh:
                proc = subprocess.run(ssh_cmd, stdin=fh, check=False)
            if proc.returncode == 0:
                return
        cmd = self._base() + ["upload", "-s", self.session, str(local_path), remote_path]
        subprocess.run(cmd, check=True)

    def download(self, remote_path: str, local_path: Path) -> None:
        cmd = self._base() + ["download", "-s", self.session, remote_path, str(local_path)]
        subprocess.run(cmd, check=True)

    def exec_file(self, script_path: Path, timeout: float, capture: bool = False) -> subprocess.CompletedProcess[str]:
        cmd = self._base() + [
            "exec",
            "-s",
            self.session,
            "--timeout",
            str(timeout),
            "-f",
            str(script_path),
        ]
        if capture:
            return subprocess.run(cmd, text=True, capture_output=True, check=False)
        return subprocess.run(cmd, text=True, check=False)

    def stop(self) -> int:
        cmd = self._base() + ["stop", "-s", self.session]
        return subprocess.run(cmd, check=False).returncode


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run MidOfChaos CMake/CTest + Linux GDExtension + Godot headless suites on Google Colab."
    )
    parser.add_argument("--repo", type=Path, default=REPO_DEFAULT, help="MidOfChaos repository root")
    parser.add_argument("--colab-bin", default=None, help="Path to the `colab` CLI executable")
    parser.add_argument("--auth", choices=["oauth2", "adc"], default=None, help="Colab CLI auth mode")
    parser.add_argument(
        "--config",
        type=Path,
        default=None,
        help="Isolated Colab CLI session state JSON path (defaults to a per-run temp file)",
    )
    parser.add_argument(
        "--session",
        "-s",
        default=None,
        help="Colab session name (defaults to an auto-generated moc-verify-<hex> name)",
    )
    parser.add_argument(
        "--reuse-session",
        action="store_true",
        help="Reuse an existing --session if active instead of provisioning a brand-new VM",
    )
    parser.add_argument("--gpu", default=None, help="Optional GPU type (T4, L4, G4, H100, A100); default CPU")
    parser.add_argument("--high-mem", action="store_true", help="Request high-RAM Colab shape")
    parser.add_argument(
        "--stop-on-exit",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Stop the Colab VM automatically on exit/failure (default: True so idle VMs never burn compute)",
    )
    parser.add_argument(
        "--keep",
        action="store_true",
        help="Keep the Colab VM running after completion (alias for --no-stop-on-exit)",
    )
    parser.add_argument(
        "--suites",
        default="ctest,gdextension,godot",
        help="Comma-separated suites: ctest,gdextension,godot,fishing,backend,client,all",
    )
    parser.add_argument(
        "--gd-scripts",
        nargs="+",
        default=None,
        help="Run only these specific scripts under godot-rebuild/tests/ for the `godot` suite",
    )
    parser.add_argument("--ctest-regex", default=None, help="Optional -R regex filter passed to ctest")
    parser.add_argument(
        "--godot-version",
        default=DEFAULT_GODOT_VERSION,
        help=f"Godot Linux release version (default: {DEFAULT_GODOT_VERSION})",
    )
    parser.add_argument(
        "--godot-url",
        default=os.environ.get("MOC_COLAB_GODOT_URL"),
        help="Explicit Godot Linux x86_64 .zip download URL override",
    )
    parser.add_argument(
        "--code-only",
        action="store_true",
        help="Upload only the code delta tar (never upload assets; assumes /content/moc-cache/assets or C++-only run)",
    )
    parser.add_argument(
        "--sync-assets",
        action="store_true",
        help="Force uploading assets into /content/moc-cache/ even if a remote cache already exists",
    )
    parser.add_argument(
        "--incremental",
        action="store_true",
        help="Preserve /content/moc-build-* directories when reusing a warm VM",
    )
    parser.add_argument(
        "--continue-on-error",
        action="store_true",
        help="Run remaining suites even if an earlier suite fails",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=1800.0,
        help="Colab exec idle timeout in seconds (default: 1800; 0 for no limit)",
    )
    parser.add_argument(
        "--download-logs",
        type=Path,
        default=None,
        help="Download remote verification logs archive to this local directory before stopping the VM",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Show planned Colab session settings and exit without provisioning a VM",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    repo = args.repo.resolve()
    if not (repo / "CMakeLists.txt").is_file():
        raise SystemExit(f"Repository root does not contain CMakeLists.txt: {repo}")

    suites = parse_suites(args.suites)
    stop_on_exit = False if args.keep else bool(args.stop_on_exit)
    session = args.session or f"moc-verify-{secrets.token_hex(3)}"
    colab_bin = find_colab_bin(args.colab_bin)
    godot_url = args.godot_url or DEFAULT_GODOT_URL_TEMPLATE.format(version=args.godot_version)
    local_head = get_local_head(repo)

    auto_config = args.config is None
    config_path = (
        Path(tempfile.gettempdir()) / f"moc-colab-{session}.json"
        if auto_config
        else args.config.expanduser().resolve()
    )

    if args.dry_run:
        plan = {
            "repo": str(repo),
            "local_head": local_head,
            "colab_bin": colab_bin,
            "config": str(config_path),
            "session": session,
            "reuse_session": args.reuse_session,
            "stop_on_exit": stop_on_exit,
            "suites": suites,
            "gd_scripts": args.gd_scripts,
            "ctest_regex": args.ctest_regex,
            "godot_url": godot_url,
            "code_only": args.code_only,
            "sync_assets": args.sync_assets,
        }
        print(json.dumps(plan, indent=2))
        return 0

    client = ColabClient(colab_bin=colab_bin, config_path=config_path, session=session, auth=args.auth)
    session_active = False
    need_godot = any(s in {"godot", "fishing", "backend", "client"} for s in suites)
    need_root_assets = ("ctest" in suites) or need_godot

    with tempfile.TemporaryDirectory(prefix="moc-colab-stage-") as stage_str:
        stage = Path(stage_str)
        try:
            if args.reuse_session and client.status_ok():
                print(f"[colab-verify] Reusing active Colab session {session!r} (config={config_path})", flush=True)
                session_active = True
            else:
                print(f"[colab-verify] Provisioning Colab session {session!r} (config={config_path})...", flush=True)
                client.new(gpu=args.gpu, high_mem=args.high_mem)
                session_active = True

            probe_script = stage / "probe.py"
            probe_script.write_text(REMOTE_PROBE_SCRIPT)
            probe_proc = client.exec_file(probe_script, timeout=120.0, capture=True)
            if probe_proc.returncode != 0:
                raise RuntimeError(
                    f"Remote probe failed (exit={probe_proc.returncode}):\n{probe_proc.stdout}\n{probe_proc.stderr}"
                )
            probe_match = re.search(r"MOC_PROBE_JSON=(\{.*\})", probe_proc.stdout)
            probe = json.loads(probe_match.group(1)) if probe_match else {}
            print(f"[colab-verify] Remote probe: {json.dumps(probe, sort_keys=True)}", flush=True)

            code_tar = stage / "moc-code.tar.gz"
            code_count, code_bytes = build_code_tar(repo, code_tar, exclude_assets=True)
            print(
                f"[colab-verify] Uploading code-only delta tar ({code_count} files, {code_bytes / (1024 * 1024):.2f} MiB)...",
                flush=True,
            )
            client.upload(code_tar, "/content/moc-code.tar.gz")

            upload_root_assets = (
                not args.code_only
                and need_root_assets
                and (args.sync_assets or not probe.get("has_assets", False))
            )
            upload_proj_assets = (
                not args.code_only
                and need_godot
                and (args.sync_assets or not probe.get("has_project_assets", False))
            )
            if upload_root_assets or upload_proj_assets:
                assets_tar = stage / "moc-assets.tar.gz"
                asset_count, asset_bytes = build_assets_tar(
                    repo,
                    assets_tar,
                    include_root_assets=upload_root_assets,
                    include_project_assets=upload_proj_assets,
                )
                print(
                    f"[colab-verify] Caching assets to /content/moc-cache ({asset_count} files, {asset_bytes / (1024 * 1024):.2f} MiB)...",
                    flush=True,
                )
                client.upload(assets_tar, "/content/moc-assets.tar.gz")
            else:
                print("[colab-verify] Reusing cached remote assets in /content/moc-cache (0 MiB asset upload)", flush=True)

            remote_cfg = {
                "suites": suites,
                "gd_scripts": args.gd_scripts or [],
                "ctest_regex": args.ctest_regex,
                "godot_version": args.godot_version,
                "godot_url": godot_url,
                "incremental": bool(args.incremental),
                "continue_on_error": bool(args.continue_on_error),
                "archive_logs": args.download_logs is not None,
                "local_head": local_head,
            }
            runner_script = stage / "remote_runner.py"
            runner_script.write_text(
                REMOTE_RUNNER_TEMPLATE.replace("__CFG_JSON__", repr(json.dumps(remote_cfg)))
            )
            run_proc = client.exec_file(runner_script, timeout=args.timeout, capture=False)

            if args.download_logs is not None:
                dest_dir = args.download_logs.expanduser().resolve()
                dest_dir.mkdir(parents=True, exist_ok=True)
                local_archive = dest_dir / f"{session}-logs.tar.gz"
                try:
                    client.download("/content/moc-verify-logs.tar.gz", local_archive)
                    print(f"[colab-verify] Downloaded verification logs to {local_archive}", flush=True)
                except Exception as exc:
                    print(f"[colab-verify] Warning: failed to download logs: {exc}", file=sys.stderr, flush=True)

            return run_proc.returncode
        finally:
            if session_active and stop_on_exit:
                print(f"[colab-verify] Stopping Colab session {session!r} to avoid idle compute burn...", flush=True)
                stop_rc = client.stop()
                if stop_rc != 0:
                    print(
                        f"[colab-verify] WARNING: `colab stop -s {session}` exited {stop_rc}; "
                        f"manually run: {colab_bin} --config {config_path} stop -s {session}",
                        file=sys.stderr,
                        flush=True,
                    )
                elif auto_config and config_path.exists():
                    config_path.unlink(missing_ok=True)
            elif session_active:
                print(
                    f"[colab-verify] Session {session!r} kept alive (--keep / --no-stop-on-exit). "
                    f"Stop it when finished:\n  {colab_bin} --config {config_path} stop -s {session}",
                    flush=True,
                )


if __name__ == "__main__":
    raise SystemExit(main())
