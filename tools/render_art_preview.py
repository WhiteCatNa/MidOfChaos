#!/usr/bin/env python3
"""Offline visual audit: stitch terrain transitions and building feet."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"
OUT = ROOT / "shots"
CELL = 16


def tile(im: Image.Image, tid: int) -> Image.Image:
    x, y = (tid % 16) * CELL, (tid // 16) * CELL
    return im.crop((x, y, x + CELL, y + CELL))


def paste_grid(canvas: Image.Image, ox: int, oy: int, im: Image.Image, ids: list[int], cols: int) -> None:
    for i, tid in enumerate(ids):
        c, r = i % cols, i // cols
        canvas.paste(tile(im, tid), (ox + c * CELL, oy + r * CELL))


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    tiles = Image.open(ART / "tiles.png").convert("RGBA")
    buildings = Image.open(ART / "buildings.png").convert("RGBA")
    actors = Image.open(ART / "actors.png").convert("RGBA")
    props = Image.open(ART / "props.png").convert("RGBA")

    # Terrain seam montage (grass / sand / water / foam / path)
    terrain = Image.new("RGBA", (16 * 8, 16 * 6), (0, 0, 0, 255))
    grass_patch = [0, 1, 2, 0, 1, 2, 18, 20, 22, 23, 0, 1, 2, 0, 1, 2]
    sand_patch = [6, 19, 36, 6, 19, 36, 6, 19, 36, 6, 19, 36, 6, 19, 36, 6]
    water_patch = [8, 9, 10, 11, 8, 9, 10, 11, 12, 12, 12, 12, 8, 9, 10, 11]
    path_patch = [3, 24, 4, 5, 3, 24, 4, 5, 3, 24, 4, 5, 3, 24, 4, 5]
    paste_grid(terrain, 0, 0, tiles, grass_patch, 8)
    paste_grid(terrain, 0, 16 * 2, tiles, sand_patch, 8)
    paste_grid(terrain, 0, 16 * 4, tiles, water_patch, 8)
    paste_grid(terrain, 16 * 4, 0, tiles, path_patch, 4)
    # shoreline blend row
    for x in range(8):
        terrain.paste(tile(tiles, 6 if x < 4 else 12), (x * CELL, 16))
        terrain.paste(tile(tiles, 12 if x < 4 else 8), (x * CELL, 16 * 3))
    terrain.save(OUT / "terrain_seams_px.png")

    # Building feet on grass / sand
    feet = Image.new("RGBA", (64 * 4, 48 * 2 + 16), (0, 0, 0, 255))
    for i in range(7):
        bx, by, bw, bh = (
            (0, 0, 64, 48),
            (64, 0, 64, 48),
            (128, 0, 64, 48),
            (192, 0, 64, 48),
            (0, 48, 64, 48),
            (64, 48, 64, 48),
            (128, 48, 24, 72),
        )[i]
        spr = buildings.crop((bx, by, bx + bw, by + bh))
        gx = (i % 4) * 64
        gy = 0 if i < 4 else 48 + 16
        for ty in range(4):
            for tx in range(4):
                feet.paste(tile(tiles, 0), (gx + tx * CELL, gy + ty * CELL))
        feet.paste(spr, (gx, gy - bh + 16 * 4 + 8), spr)
    feet.save(OUT / "building_feet_px.png")

    # Style board: all four atlases scaled 4x
    board = Image.new("RGBA", (512, 512), (24, 18, 20, 255))
    atlas_items = (
        ("tiles", tiles.resize((256, 64), Image.NEAREST).resize((256 * 4, 64 * 4), Image.NEAREST)),
        ("buildings", buildings.resize((256 * 4, 128 * 4), Image.NEAREST)),
        ("actors", actors.resize((256 * 4, 256 * 4), Image.NEAREST)),
        ("props", props.resize((128 * 4, 128 * 4), Image.NEAREST)),
    )
    y = 8
    draw = ImageDraw.Draw(board)
    for label, im in atlas_items:
        draw.text((8, y), label, fill=(240, 228, 184, 255))
        y += 14
        board.paste(im, (8, y), im)
        y += im.height + 12
    board = board.crop((0, 0, 512, min(512, y)))
    board.save(OUT / "style_board_px.png")

    print(f"wrote previews to {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
