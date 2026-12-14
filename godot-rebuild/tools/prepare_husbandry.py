"""Create the optional, synthetic fixture inputs for verify_sample.sh.

Compile tests/native_husbandry_fixtures.cpp with -I src and libtide_core.a.
Pass the executable and a fresh directory here. No user saves are used.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shlex
import subprocess


def case(folder, version, slot):
    # Independent expectations from the stable animal kind and house order.
    coop, barn = [0, 4, 1, 6, 5], [3, 2, 7, 8, 9]
    kind = slot if slot < 10 else int(slot == 10)
    area = "barn" if kind in barn else "coop"
    index = 0 if slot == 10 else (barn if area == "barn" else coop).index(kind)
    path = folder / f"v{version}-{slot}.txt"
    delay = 2 if slot == 10 else int(slot < 10 and version == 9)
    return {
        "file": path.name, "name": path.stem, "area": area, "index": index,
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "mode": "only_egg" if slot == 10 else "adult" if slot == 11 else "hatch",
        "expected": dict(kind=kind, incubating=slot != 11, incubate_days=delay,
                         fed=True, petted=True, outside=slot != 11, produce_ready=True, mood=100),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("generator", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    base = args.output.resolve()
    subprocess.run([str(args.generator.resolve()), str(base)], check=True)
    folder = base / "incubation"
    manifest = {
        "newborn_default": dict(incubate_days=0, mood=50, fed=False, petted=False,
                                outside=False, produce_ready=False),
        "cases": [case(folder, version, slot) for version in (9, 10) for slot in range(12)],
    }
    (folder / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    for key, path in [("HUSBANDRY", base / "fixtures"), ("INCUBATION", folder)]:
        print(f"export MOC_{key}_FIXTURES={shlex.quote(str(path))}")


if __name__ == "__main__":
    main()
