#!/usr/bin/env python3
"""Build the 2x runtime atlases (tiles@2x / props@2x / buildings@2x).

The 1x atlases throw away most of the generated art: 128px source cells are
averaged down to 16px and snapped to ~32 colours.  These atlases keep the same
cell layout (the renderer scales source rects by texture width) but sample the
raw sheets at twice the density and keep the full colour range.

    python3 assets/art/build_hd.py            # all three
    python3 assets/art/build_hd.py tiles      # one atlas

Inputs are the cached API sheets in gen/*_raw.png; no network access.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

from gen_mx import (
    SPRITE_TILES,
    TERRAIN_MAP,
    block_downscale,
    darken,
    extract_cell,
    fit_canvas,
    flood_bg,
    force_opaque,
    strip_ground_footing,
    tight_crop,
)

ROOT = Path(__file__).resolve().parent
GEN = ROOT / "gen"
S = 2  # texel density over the 1x atlases
T = 16 * S  # tile edge


def _alpha_binary(im: Image.Image) -> Image.Image:
    a = np.array(im.convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0).astype(np.uint8)
    return Image.fromarray(a)


# --- tiles ----------------------------------------------------------------

def _center_weight(n: int, edge: int) -> np.ndarray:
    """1 inside, 0 on the outer `edge` texels, smooth ramp between."""
    d = np.minimum(np.arange(n), np.arange(n)[::-1]).astype(np.float32)
    r = np.clip((d - 1) / max(1, edge - 1), 0, 1)
    r = r * r * (3 - 2 * r)
    return np.minimum.outer(r, r)


# Ground textures repeat every 8 world units; strong local detail turns the
# repeat into a visible grid.  Pull each texel toward the tile mean.
CALM = {0: 0.75, 1: 0.75, 2: 0.75, 22: 0.75, 23: 0.75, 6: 0.45, 19: 0.45, 36: 0.5,
        4: 0.5, 5: 0.5, 7: 0.7, 8: 0.35, 10: 0.4, 3: 0.65, 24: 0.65, 21: 0.75}


# How far a family variant may drift from its base (flowers/pebbles keep more).
VARIANT_MIX = {18: 0.9, 20: 0.9, 19: 0.35, 36: 0.35, 1: 0.5, 2: 0.5, 22: 0.5, 23: 0.5, 24: 0.6}


def calm(tile: Image.Image, k: float) -> Image.Image:
    a = np.array(tile.convert("RGBA")).astype(np.float32)
    mean = a[..., :3].reshape(-1, 3).mean(axis=0)
    a[..., :3] = mean + (a[..., :3] - mean) * k
    return Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8))


def mix(a: Image.Image, b: Image.Image, t: float) -> Image.Image:
    x = np.array(a.convert("RGBA")).astype(np.float32)
    y = np.array(b.convert("RGBA")).astype(np.float32)
    return Image.fromarray(np.clip(x * (1 - t) + y * t + 0.5, 0, 255).astype(np.uint8))


def seamless(tile: Image.Image) -> Image.Image:
    """Make an opaque tile wrap: borders come from the half-rolled copy."""
    a = np.array(force_opaque(tile)).astype(np.float32)
    rolled = np.roll(a, (T // 2, T // 2), axis=(0, 1))
    w = _center_weight(T, T // 3)[..., None]
    out = a * w + rolled * (1 - w)
    out[..., 3] = 255
    return Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8))


def with_border_of(base: Image.Image, detail: Image.Image) -> Image.Image:
    """Variant tile: `detail` in the interior, `base` on the rim, so every tile
    in a family wraps against every other."""
    b = np.array(base).astype(np.float32)
    d = np.array(force_opaque(detail)).astype(np.float32)
    w = _center_weight(T, T // 4)[..., None]
    out = d * w + b * (1 - w)
    out[..., 3] = 255
    return Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8))


def shift_highlights(water: Image.Image) -> Image.Image:
    """Second water frame: move the bright glints, keep the rim."""
    a = np.array(water)
    lum = a[..., :3].astype(np.int32).sum(axis=2)
    bright = lum > np.percentile(lum, 92)
    base = np.array(water).copy()
    mean = a[..., :3][~bright].mean(axis=0).astype(np.uint8)
    base[bright, :3] = mean
    moved = np.roll(bright, (S * 2, S * 3), axis=(0, 1))
    rim = _center_weight(T, 3) > 0.99
    sel = moved & rim
    base[sel, :3] = a[..., :3][bright].mean(axis=0).astype(np.uint8)
    return Image.fromarray(base)


def foam(sand: Image.Image, water: Image.Image) -> Image.Image:
    """Water on top, wet sand below, a broken white line where they meet."""
    s = np.array(sand).astype(np.float32)
    w = np.array(water).astype(np.float32)
    y = np.arange(T)[:, None]
    x = np.arange(T)[None, :]
    edge = T * 0.5 + np.sin(x * (2 * np.pi / T)) * S * 1.5
    t = np.clip((y - edge + S) / (2 * S), 0, 1)[..., None]
    out = w * (1 - t) + s * t
    line = (np.abs(y - edge) < S * 0.8) & (((x // S) % 5) != 0)
    out[line, :3] = (236, 240, 232)
    out[..., 3] = 255
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def build_tiles() -> Image.Image:
    raw = flood_bg(Image.open(GEN / "terrain_raw.png").convert("RGBA"))
    cells: dict[tuple[int, int], Image.Image] = {}
    out = Image.new("RGBA", (16 * T, 4 * T), (0, 0, 0, 0))

    def src(rc: tuple[int, int], sprite: bool = False) -> Image.Image:
        key = (rc, sprite)
        if key not in cells:
            if sprite:
                cropped = extract_cell(raw, 8, 8, rc[1], rc[0])
            else:
                # Ground texture: inset past the gutter so no neighbour or
                # black edge leaks in (it becomes a stripe once made seamless).
                cell = extract_cell(raw, 8, 8, rc[1], rc[0], tight=False)
                m = cell.width // 8
                cropped = cell.crop((m, m, cell.width - m, cell.height - m))
            cells[key] = (block_downscale(cropped, T) if cropped is not None
                          else Image.new("RGBA", (T, T), (70, 110, 56, 255)))
        return cells[key]

    tiles: dict[int, Image.Image] = {}
    for dest, rc in TERRAIN_MAP.items():
        tile = src(rc, sprite=dest in SPRITE_TILES)
        if dest in CALM:
            tile = calm(force_opaque(tile), CALM[dest])
        if dest == 28:
            tile = darken(force_opaque(tile), 0.88)
        elif dest == 31:
            tile = darken(force_opaque(tile), 0.72)
        elif dest not in SPRITE_TILES:
            tile = seamless(tile)
        tiles[dest] = tile

    # Families share one rim so noise-picked neighbours never show a seam.
    families = {0: (0, 1, 2, 18, 20, 22, 23), 6: (6, 19, 36), 3: (3, 24)}
    for base_id, ids in families.items():
        base = tiles[base_id]
        for i in ids:
            if i != base_id:
                detail = calm(force_opaque(src(TERRAIN_MAP[i])), CALM.get(i, 0.7))
                tiles[i] = with_border_of(base, mix(base, detail, VARIANT_MIX.get(i, 0.5)))
    # Wet mud is a darker take on the same mud so low-tide patches read as
    # damp ground, not as a checkerboard of two materials.
    tiles[5] = darken(tiles[4], 0.92)
    tiles[9] = shift_highlights(tiles[8])
    tiles[11] = shift_highlights(tiles[10])
    tiles[12] = foam(tiles[19], tiles[10])

    for dest, tile in tiles.items():
        out.paste(tile, ((dest % 16) * T, (dest // 16) * T), tile)
    return _alpha_binary(out)


# --- props ----------------------------------------------------------------

def build_props() -> Image.Image:
    sheet = flood_bg(Image.open(GEN / "props_raw.png").convert("RGBA"))
    P = 16 * S
    atlas = Image.new("RGBA", (8 * P, 8 * P), (0, 0, 0, 0))
    for r in range(6):
        for c in range(8):
            cropped = extract_cell(sheet, 8, 6, c, r)
            if cropped is None:
                continue
            spr = block_downscale_rect(cropped, P)
            fitted = fit_canvas(spr, P, P, feet=True)
            atlas.paste(fitted, (c * P, r * P), fitted)
    return _alpha_binary(atlas)


def block_downscale_rect(im: Image.Image, box: int) -> Image.Image:
    """Area-average to fit inside box x box, keeping aspect; alpha stays crisp."""
    w, h = im.size
    k = max(w, h) / box
    nw, nh = max(1, round(w / k)), max(1, round(h / k))
    rgba = np.array(im.convert("RGBA")).astype(np.float32)
    rgba[..., :3] *= rgba[..., 3:4] / 255.0  # premultiply so edges do not go dark
    pre = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8))
    small = np.array(pre.resize((nw, nh), Image.BOX)).astype(np.float32)
    a = small[..., 3:4]
    small[..., :3] = np.where(a > 0, small[..., :3] * 255.0 / np.maximum(a, 1), 0)
    small[..., 3] = np.where(small[..., 3] >= 110, 255, 0)
    return Image.fromarray(np.clip(small, 0, 255).astype(np.uint8))


# --- buildings ------------------------------------------------------------

def _drop_edge_fragments(cell: Image.Image) -> Image.Image:
    """Remove blobs cut by the cell's top/bottom edge (neighbouring houses) and specks."""
    a = np.array(cell.convert("RGBA"))
    mask = a[..., 3] >= 16
    h, w = mask.shape
    seen = np.zeros_like(mask)
    keep = np.zeros_like(mask)
    blobs: list[list[tuple[int, int]]] = []
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        stack = [(y0, x0)]
        seen[y0, x0] = True
        pts = []
        while stack:
            y, x = stack.pop()
            pts.append((y, x))
            for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        ys = [p[0] for p in pts]
        if min(ys) <= 1 or max(ys) >= h - 2:
            continue
        blobs.append(pts)
    # Drop flood-fill specks: keep blobs at least 1.5% of the main building.
    biggest = max((len(b) for b in blobs), default=0)
    for pts in blobs:
        if len(pts) >= biggest * 0.015:
            for y, x in pts:
                keep[y, x] = True
    a[~keep, 3] = 0
    return Image.fromarray(a)


def build_buildings() -> Image.Image:
    sheet = flood_bg(Image.open(GEN / "buildings_raw.png").convert("RGBA"))
    out = Image.new("RGBA", (256 * S, 128 * S), (0, 0, 0, 0))
    for i in range(7):
        cropped = extract_cell(sheet, 4, 2, i % 4, i // 4, tight=False)
        cropped = flood_bg(cropped, thresh=22)
        cropped = tight_crop(strip_ground_footing(_drop_edge_fragments(cropped)))
        if i == 6:
            x, y, sw, sh = 128, 48, 24, 72
        else:
            x = (i % 4) * 64 if i < 4 else (i - 4) * 64
            y, sw, sh = (0 if i < 4 else 48), 64, 48
        fitted = fit_canvas_down(cropped, sw * S, sh * S)
        out.paste(fitted, (x * S, y * S), fitted)
    return _alpha_binary(out)


def fit_canvas_down(sprite: Image.Image, dw: int, dh: int) -> Image.Image:
    """Shrink (area-average) to fit, feet on the bottom edge, centred."""
    if sprite.width > dw or sprite.height > dh:
        k = max(sprite.width / dw, sprite.height / dh)
        sprite = block_downscale_rect(sprite, max(1, round(max(sprite.size) / k)))
    canvas = Image.new("RGBA", (dw, dh), (0, 0, 0, 0))
    canvas.paste(sprite, ((dw - sprite.width) // 2, dh - sprite.height), sprite)
    return canvas


BUILDERS = {"tiles": build_tiles, "props": build_props, "buildings": build_buildings}


def main() -> int:
    names = sys.argv[1:] or list(BUILDERS)
    for name in names:
        im = BUILDERS[name]()
        path = ROOT / f"{name}@2x.png"
        im.save(path)
        print(f"wrote {path.name} {im.size}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
