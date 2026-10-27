#!/usr/bin/env python3
"""Assemble runtime atlases from Kenney CC0 Roguelike packs (16px, 1px margin)."""
from __future__ import annotations

from pathlib import Path

from PIL import Image

from gen_mx import normalize_runtime_tiles
from npc_atlas import NPC_COUNT, expand_npc_sheet

ROOT = Path(__file__).resolve().parent
SHEET = ROOT / "vendor" / "roguelike" / "Spritesheet" / "roguelikeSheet_transparent.png"
CHARS = ROOT / "vendor" / "chars" / "Spritesheet" / "roguelikeChar_transparent.png"
TW, M = 16, 1


def load(path: Path) -> Image.Image:
    return Image.open(path).convert("RGBA")


def cell(im: Image.Image, col: int, row: int) -> Image.Image:
    x, y = col * (TW + M), row * (TW + M)
    return im.crop((x, y, x + TW, y + TW))


def blit(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(src, (int(x), int(y)))


def put_atlas(dst: Image.Image, im: Image.Image, idx: int, cols: int, size: int) -> None:
    blit(dst, im, (idx % cols) * size, (idx // cols) * size)


def make_tiles(sheet: Image.Image) -> None:
    # Hard picks from the Kenney 2015 16x16 sheet (left terrain block).
    ids = [
        (5, 0),   # 0 lime grass
        (5, 1),   # 1 lime grass b
        (0, 9),   # 2 meadow
        (6, 0),   # 3 dirt path
        (5, 2),   # 4 mud
        (5, 4),   # 5 wet mud
        (8, 0),   # 6 sand
        (6, 2),   # 7 pale stone / reef
        (0, 0),   # 8 deep water
        (1, 0),   # 9 deep water b
        (0, 1),   # 10 shallow
        (1, 1),   # 11 shallow b
        (3, 3),   # 12 foam / pool
        (20, 12), # 13 dike stone
        (21, 12), # 14 dike face
        (11, 14), # 15 wood deck
        (15, 10), # 16 bush
        (15, 9),  # 17 reed / shrub
        (0, 12),  # 18 flower meadow
        (8, 1),   # 19 wet sand
        (7, 0),   # 20 pebble grey
        (1, 12),  # 21 hill grass
        (3, 9),   # 22 grass dark
        (3, 13),  # 23 grass flower
        (6, 1),   # 24 path edge
        (8, 2),   # 25 farm dry
        (8, 3),   # 26 farm wet
        (11, 13), # 27 floor wood
        (11, 14), # 28 floor wood 2
        (13, 12), # 29 wall plaster
        (16, 12), # 30 wall sand
        (22, 12), # 31 rug / carpet (if OOB, fallback below)
        (15, 11), # 32 crop sprout
        (19, 10), # 33 crop mid
        (19, 11), # 34 crop tall
        (21, 11), # 35 crop ripe
        (7, 2),   # 36 sand 2
        (2, 0),   # 37 water-grass edge
        (20, 13), # 38 cobble
        (18, 11), # 39 weed
        (13, 10), # 40 tree
        (1, 9),   # 41 grass 4
        (4, 9),   # 42 grass 5
        (7, 3),   # 43 sand 3
        (0, 2),   # 44 water c
        (1, 2),   # 45 water d
        (0, 10),  # 46 grass 6
        (3, 10),  # 47 grass 7
    ]
    atlas = Image.new("RGBA", (16 * 16, 16 * 4), (0, 0, 0, 0))
    cols = (sheet.size[0] + M) // (TW + M)
    rows = (sheet.size[1] + M) // (TW + M)
    for i, (c, r) in enumerate(ids):
        cc, rr = c, r
        if cc >= cols or rr >= rows:
            cc, rr = 5, 0
        put_atlas(atlas, cell(sheet, cc, rr), i, 16, 16)
    normalize_runtime_tiles(atlas).save(ROOT / "tiles.png")


def stamp_rect(dst: Image.Image, tile: Image.Image, x: int, y: int, w: int, h: int) -> None:
    for yy in range(y, y + h, 16):
        for xx in range(x, x + w, 16):
            blit(dst, tile, xx, yy)


def house(sheet: Image.Image, wall: tuple[int, int], roof: tuple[int, int],
          door: tuple[int, int], win: tuple[int, int]) -> Image.Image:
    img = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    stamp_rect(img, cell(sheet, *roof), 0, 0, 64, 16)
    stamp_rect(img, cell(sheet, *wall), 0, 16, 64, 32)
    blit(img, cell(sheet, *win), 8, 20)
    blit(img, cell(sheet, *win), 40, 20)
    blit(img, cell(sheet, *door), 24, 32)
    return img


def make_buildings(sheet: Image.Image) -> None:
    # roof olive (0,6), plaster (13,12), wood (11,14), doors/windows in the 28-35 block
    specs = [
        ((13, 12), (0, 6), (28, 1), (34, 1)),  # shop
        ((13, 13), (1, 6), (29, 1), (35, 1)),  # home
        ((16, 12), (2, 6), (30, 1), (36, 1)),  # resto
        ((11, 14), (3, 6), (31, 1), (34, 2)),  # boat
        ((20, 12), (4, 6), (28, 2), (38, 1)),  # lab
        ((13, 12), (0, 7), (29, 2), (35, 2)),  # hut
    ]
    atlas = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    for i, spec in enumerate(specs):
        h = house(sheet, *spec)
        blit(atlas, h, (i % 4) * 64, (i // 4) * 48)
    lh = Image.new("RGBA", (24, 72), (0, 0, 0, 0))
    stamp_rect(lh, cell(sheet, 20, 12), 4, 16, 16, 56)
    blit(lh, cell(sheet, 0, 6), 4, 4)
    blit(lh, cell(sheet, 34, 1), 4, 20)
    blit(lh, cell(sheet, 28, 1), 4, 56)
    blit(atlas, lh, 128, 48)
    atlas.save(ROOT / "buildings.png")


def compose_char(cs: Image.Image, body: tuple[int, int], extra: list[tuple[int, int]]) -> Image.Image:
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    blit(img, cell(cs, *body), 0, 0)
    for p in extra:
        blit(img, cell(cs, *p), 0, 0)
    return img.resize((32, 32), Image.NEAREST)


def make_actors(cs: Image.Image) -> None:
    # col 0-1 are assembled people; other cols are modular overlays.
    player_bodies = [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2), (0, 3), (1, 3)]
    npc_bodies = [
        (0, 5), (1, 5), (0, 6), (1, 6),
        (0, 7), (1, 7), (0, 8), (1, 8),
        (0, 9), (1, 9), (0, 10), (1, 10),
    ]
    overlays = [
        [(7, 0)], [(8, 0)], [(9, 0)], [(7, 2)],
        [(8, 3)], [(9, 4)], [(7, 5)], [(8, 5)],
        [(7, 8)], [(8, 4)], [(9, 9)], [(7, 4)],
    ]
    # Four player direction rows plus four canonical NPC rows.  Render.cpp
    # addresses NPC id ``i`` at row ``4 + i // 8``.
    atlas = Image.new("RGBA", (32 * 8, 32 * 8), (0, 0, 0, 0))
    for i, b in enumerate(player_bodies):
        put_atlas(atlas, compose_char(cs, b, []), i, 8, 32)
    # The vendor sheet has only front-facing stills.  Duplicate the player
    # row for the fallback directions; MX-generated walk assets can replace
    # these rows later without changing the NPC layout.
    for row in range(1, 4):
        for i, b in enumerate(player_bodies):
            put_atlas(atlas, compose_char(cs, b, []), i + row * 8, 8, 32)
    npc_src = Image.new("RGBA", (32 * 8, 32 * 2), (0, 0, 0, 0))
    for i, b in enumerate(npc_bodies):
        extra = overlays[i] if i < len(overlays) else []
        col, row = i % 8, 1 + i // 8
        sprite = compose_char(cs, b, extra)
        blit(npc_src, sprite, col * 32, (row - 1) * 32)
    expanded = expand_npc_sheet(npc_src, NPC_COUNT)
    atlas.paste(expanded, (0, 4 * 32), expanded)
    atlas.save(ROOT / "actors.png")


def make_props(sheet: Image.Image) -> None:
    coords = [
        (7, 0),    # 0 rock / grey
        (6, 2),    # 1 pebble
        (3, 3),    # 2 bubble / pool
        (25, 8),   # 3 crate empty-ish
        (25, 8),   # 4 crate
        (24, 8),   # 5 rack / table
        (15, 11),  # 6 plant
        (14, 9),   # 7 drift / orange shrub
        (37, 8),   # 8 bottle-ish
        (14, 8),   # 9 boat plank
        (15, 9),   # 10 bird / shrub
        (23, 9),   # 11 lantern / torch
        (18, 11),  # 12 strange plant
        (25, 8),   # 13 crate bin
        (24, 7),   # 14 basket
        (23, 8),   # 15 lamp
        (5, 0),    # 16 sun stand-in (lime)
        (7, 0),    # 17 moon grey
        (2, 3),    # 18 cloud / foam
        (4, 3),    # 19 cloud2
        (28, 1),   # 20 door
        (39, 8),   # 21 bed
        (23, 10),  # 22 stove
        (24, 8),   # 23 table
        (38, 8),   # 24 chest
        (37, 9),   # 25 sign
        (10, 0),   # 26 awning wood
        (23, 7),   # 27 stall
        (13, 10),  # 28 tree
        (18, 11),  # 29 weed
        (0, 12),   # 30 flower
        (32, 10),  # 31 barrel / full tile
        (35, 10),  # 32 sack
        (33, 8),   # 33 chair
        (34, 8),   # 34 shelf
        (35, 8),   # 35 counter
        (19, 10),  # 36 crop
        (21, 11),  # 37 ripe
        (15, 10),  # 38 bush
        (15, 9),   # 39 reed
        (28, 8),   # 40 fence
        (29, 8),   # 41 well
        (38, 10),  # 42 chest
        (23, 9),   # 43 torch
        (26, 9),   # 44 banner
        (27, 9),   # 45 flag
        (32, 11),  # 46 fish-ish
        (8, 0),    # 47 shell / sand
    ]
    atlas = Image.new("RGBA", (16 * 8, 16 * 8), (0, 0, 0, 0))
    cols = (sheet.size[0] + M) // (TW + M)
    rows = (sheet.size[1] + M) // (TW + M)
    for i, (c, r) in enumerate(coords):
        cc, rr = (c, r) if c < cols and r < rows else (5, 0)
        put_atlas(atlas, cell(sheet, cc, rr), i, 8, 16)
    atlas.save(ROOT / "props.png")


def main() -> None:
    sheet = load(SHEET)
    chars = load(CHARS)
    make_tiles(sheet)
    make_buildings(sheet)
    make_actors(chars)
    make_props(sheet)
    print("wrote", ROOT / "tiles.png", ROOT / "buildings.png", ROOT / "actors.png", ROOT / "props.png")


if __name__ == "__main__":
    main()
