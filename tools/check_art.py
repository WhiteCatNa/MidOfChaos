#!/usr/bin/env python3
"""Validate runtime atlas dimensions, occupancy, and tile edge continuity.

This check is intentionally independent of raylib/CMake so it can run in CI
before a window is available: ``python3 tools/check_art.py``.
"""
from __future__ import annotations

import sys
import re
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"
CELL = 32


def alpha_count(im: Image.Image, threshold: int = 16) -> int:
    rgba = im.convert("RGBA")
    return sum(1 for y in range(rgba.height) for x in range(rgba.width)
               if rgba.getpixel((x, y))[3] >= threshold)


def cell(im: Image.Image, col: int, row: int, size: int) -> Image.Image:
    return im.crop((col * size, row * size, (col + 1) * size, (row + 1) * size))


def edge_signature(im: Image.Image, edge: str) -> tuple[tuple[int, int, int, int], ...]:
    rgba = im.convert("RGBA")
    if edge == "top":
        return tuple(rgba.getpixel((x, 0)) for x in range(rgba.width))
    if edge == "bottom":
        return tuple(rgba.getpixel((x, rgba.height - 1)) for x in range(rgba.width))
    if edge == "left":
        return tuple(rgba.getpixel((0, y)) for y in range(rgba.height))
    if edge == "right":
        return tuple(rgba.getpixel((rgba.width - 1, y)) for y in range(rgba.height))
    raise ValueError(edge)


def fail(errors: list[str], message: str) -> None:
    errors.append(message)



def check_coastal(errors: list[str]) -> None:
    """Validate source cells after the runtime key decode, before alpha cropping.

    Alpha bounds alone cannot distinguish a valid sprite from a blank magenta
    cell or a neighbouring sprite clipped by an incorrect sheet grid.
    """
    specs = {
        "bld_fishmonger": (1, 1, [0]),
        "bld_cottage": (1, 1, [0]),
        "bld_restaurant": (1, 1, [0]),
        "bld_boatyard": (1, 1, [0]),
        "bld_scholar": (1, 1, [0]),
        "bld_thatch": (1, 1, [0]),
        "bld_lighthouse": (1, 1, [0]),
        "wo_struct_a": (4, 1, list(range(4))),
        "wo_struct_b": (4, 1, list(range(4))),
        "wo_small": (4, 2, list(range(8))),
        **{name: (4, 2, list(range(7))) for name in ("npc_a", "npc_b", "npc_c", "npc_d")},
        **{name: (4, 2, list(range(8))) for name in ("walk_down", "walk_up")},
        "walk_left": (4, 2, list(range(4))),
        "plants": (5, 2, [0, 1, 2, 4]),
        "props_a": (4, 2, [0, 1, 3, 4, 5, 6, 7]),
        "props_b": (4, 2, [1, 3, 4, 5, 6, 7]),
        "props_c": (4, 2, [5, 6, 7]),
        "props_d": (4, 2, [0, 1, 2, 7]),
        "props_e": (4, 2, [0, 1, 2, 3]),
        "props_f": (4, 2, [3, 4, 6, 7]),
        "landmarks-v3": (4, 2, list(range(8))),
    }
    overrides = {}
    manifest = ART / "coastal-v2" / "regions.inc"
    try:
        for line in manifest.read_text().splitlines():
            if not line.startswith("COASTAL_REGION("):
                continue
            match = re.fullmatch(r'COASTAL_REGION\("coastal-v2/([^"/]+)\.png", (\d+), (\d+), (\d+), (\d+), (\d+), (\d+)\)', line)
            if not match:
                fail(errors, f"invalid coastal crop: {line}")
                continue
            name, col, row, left, top, right, bottom = match.groups()
            overrides[(name, int(col), int(row))] = tuple(map(int, (left, top, right, bottom)))
    except OSError as exc:
        fail(errors, f"coastal crop manifest: {exc}")
    for name, (cols, rows, selected) in specs.items():
        path = ART / "coastal-v2" / (name + ".png")
        try:
            source = Image.open(path).convert("RGBA")
        except (OSError, ValueError) as exc:
            fail(errors, f"coastal {name}: {exc}")
            continue
        if source.size != ((1024, 1536) if name == "bld_lighthouse" else (1536, 1024)):
            fail(errors, f"coastal {name}: source size changed; review crop manifest")
            continue
        # Same alpha threshold and near-magenta rule as LoadCoastalPiece; no source edits.
        mask = Image.new("L", source.size)
        mask.putdata([0 if a < 26 or (r > 175 and b > 150 and g < 110 and r > g + 70 and b > g + 70)
                      else a for r, g, b, a in source.getdata()])
        for index in selected:
            col, row = index % cols, index // cols
            region = overrides.get((name, col, row),
                                   (col * source.width // cols, row * source.height // rows,
                                    (col + 1) * source.width // cols, (row + 1) * source.height // rows))
            crop = mask.crop(region)
            bounds = crop.getbbox()
            label = f"coastal {name} cell {index}"
            if bounds is None:
                fail(errors, f"{label}: empty after key removal")
                continue
            left, top, right, bottom = bounds
            if left == 0 or top == 0 or right == crop.width or bottom == crop.height:
                fail(errors, f"{label}: silhouette touches cell boundary; check slicing")
            visible = sum(n for value, n in enumerate(crop.histogram()) if value >= 26)
            if visible < crop.width * crop.height * .025:
                fail(errors, f"{label}: too few opaque pixels ({visible})")
            if name.startswith("bld_") and name != "bld_lighthouse":
                aspect = (right - left) / max(1, bottom - top)
                if not .8 <= aspect <= 1.8:
                    fail(errors, f"{label}: unexpected building proportions {aspect:.2f}")


def main() -> int:
    errors: list[str] = []
    expected = {
        "tiles.png": (256, 64),
        "buildings.png": (256, 128),
        "actors.png": (256, 256),
        "props.png": (128, 128),
        "world_objects.png": (256, 192),
    }
    loaded: dict[str, Image.Image] = {}
    for name, dims in expected.items():
        path = ART / name
        if not path.exists():
            fail(errors, f"missing {path}")
            continue
        try:
            im = Image.open(path).convert("RGBA")
        except Exception as exc:  # pragma: no cover - diagnostic path
            fail(errors, f"cannot decode {path}: {exc}")
            continue
        loaded[name] = im
        if im.size != dims:
            fail(errors, f"{name}: expected {dims}, got {im.size}")

    actors = loaded.get("actors.png")
    if actors is not None and actors.size == (256, 256):
        # Player rows 0..3 are eight walk frames each.
        for row in range(4):
            for col in range(8):
                n = alpha_count(cell(actors, col, row, CELL))
                if n < 40:
                    fail(errors, f"actors player slot row={row} col={col} has {n} visible pixels")
        # Render.cpp maps NPC id i to row 4+i//8, col i%8.
        for i in range(28):
            n = alpha_count(cell(actors, i % 8, 4 + i // 8, CELL))
            if n < 40:
                fail(errors, f"actors NPC id={i} has {n} visible pixels")

    world_objects = loaded.get("world_objects.png")
    if world_objects is not None and world_objects.size == (256, 192):
        # IDs 0..45 are world markers, animals, mobs, and seven machines.
        for object_id in range(46):
            n = alpha_count(cell(world_objects, object_id % 8, object_id // 8, CELL))
            if n < 40:
                fail(errors, f"world object id={object_id} has {n} visible pixels")

    tiles = loaded.get("tiles.png")
    if tiles is not None and tiles.size == (256, 64):
        # Crops/plants are overlays; all other addressed ground cells must be
        # opaque or POINT sampling exposes black seams between neighbouring tiles.
        ground_ids = list(range(32)) + [36, 37, 38]
        tile_cells = {
            tile_id: cell(tiles, tile_id % 16, tile_id // 16, 16) for tile_id in ground_ids
        }
        for tile_id, t in tile_cells.items():
            a = [t.getpixel((x, y))[3] for y in range(t.height) for x in range(t.width)]
            if min(a, default=0) < 250:
                fail(errors, f"tiles id={tile_id} is not fully opaque (min alpha {min(a, default=0)})")
            for edge_name, values in (
                ("top", [t.getpixel((x, 0))[3] for x in range(16)]),
                ("bottom", [t.getpixel((x, 15))[3] for x in range(16)]),
                ("left", [t.getpixel((0, y))[3] for y in range(16)]),
                ("right", [t.getpixel((15, y))[3] for y in range(16)]),
            ):
                if min(values, default=0) < 250:
                    fail(errors, f"tiles id={tile_id} {edge_name} edge has transparent pixels")

        for first, second in ((8, 9), (10, 11)):
            a, b = tile_cells[first], tile_cells[second]
            if a.tobytes() == b.tobytes():
                fail(errors, f"water animation frames {first}/{second} are identical")
            for edge in ("top", "bottom", "left", "right"):
                if edge_signature(a, edge) != edge_signature(b, edge):
                    fail(errors, f"water animation frames {first}/{second} differ on {edge} RGBA edge")

        for label, group in (("grass", (0, 1, 2, 18, 20, 22, 23)), ("sand", (6, 19, 36))):
            reference = tile_cells[group[0]]
            ref_edges = {edge: edge_signature(reference, edge) for edge in ("top", "bottom", "left", "right")}
            if ref_edges["top"] != ref_edges["bottom"]:
                fail(errors, f"{label} reference tile {group[0]} top/bottom RGBA edges do not tile")
            if ref_edges["left"] != ref_edges["right"]:
                fail(errors, f"{label} reference tile {group[0]} left/right RGBA edges do not tile")
            for tile_id in group[1:]:
                for edge, signature in ref_edges.items():
                    if edge_signature(tile_cells[tile_id], edge) != signature:
                        fail(errors, f"{label} tile {tile_id} {edge} RGBA edge differs from {group[0]}")

    # Shared coastal palette + transparent only on the four runtime atlases.
    try:
        import sys as _sys
        _sys.path.insert(0, str(ART))
        from gen_art import PALETTE_RGB as _PAL
    except Exception as exc:  # pragma: no cover
        fail(errors, f"cannot import gen_art palette: {exc}")
        _PAL = frozenset()
    for name in ("tiles.png", "buildings.png", "actors.png", "props.png", "world_objects.png"):
        im = loaded.get(name)
        if im is None:
            continue
        off = 0
        semi = 0
        sample = None
        for px in im.getdata():
            if px[3] < 16:
                continue
            if px[3] < 250:
                semi += 1
                if sample is None:
                    sample = px
                continue
            if px[:3] not in _PAL:
                off += 1
                if sample is None:
                    sample = px
        if semi:
            fail(errors, f"{name}: {semi} semi-transparent pixels (need binary alpha); sample {sample}")
        if off:
            fail(errors, f"{name}: {off} off-palette RGB pixels; sample {sample}")

    buildings = loaded.get("buildings.png")
    if buildings is not None and buildings.size == (256, 128):
        slots = (
            (0, 0, 64, 48),
            (64, 0, 64, 48),
            (128, 0, 64, 48),
            (192, 0, 64, 48),
            (0, 48, 64, 48),
            (64, 48, 64, 48),
            (128, 48, 24, 72),
        )
        for sx, sy, sw, sh in slots:
            for row in (sh - 2, sh - 1):
                for i in range(sw):
                    a = buildings.getpixel((sx + i, sy + row))[3]
                    if a < 250:
                        fail(errors, f"buildings slot ({sx},{sy},{sw}x{sh}) row {row} col {i} is transparent")
                        break
                else:
                    continue
                break


    world_objects = loaded.get("world_objects.png")
    if world_objects is not None and world_objects.size == (256, 192):
        # Coop/barn/hutch/greenhouse/smithy and seven machines: opaque grass/dirt feet.
        for object_id in (0, 1, 2, 3, 4, 39, 40, 41, 42, 43, 44, 45):
            sx = (object_id % 8) * CELL
            sy = (object_id // 8) * CELL
            for row in (CELL - 2, CELL - 1):
                for i in range(CELL):
                    a = world_objects.getpixel((sx + i, sy + row))[3]
                    if a < 250:
                        fail(errors, f"world object id={object_id} row {row} col {i} is transparent")
                        break
                else:
                    continue
                break

    check_coastal(errors)
    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1
    print("art check ok: atlas dimensions, actors, 46 world objects, seamless terrain RGBA, animated water, shared palette, building feet, coastal source cells")
    return 0


if __name__ == "__main__":
    sys.exit(main())
