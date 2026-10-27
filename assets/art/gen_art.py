#!/usr/bin/env python3
"""Pixel-perfect coastal-village atlas. Indexed colors, no antialiasing.

Canonical generator for runtime tiles/buildings/actors/props.
Camera: orthogonal top-down 16px, south facade toward the player, roof on the wall.
Palette locked to STYLE_AUDIT.md (grass/mud/tide/roof hex exact).
"""
from __future__ import annotations

import struct
import zlib
from pathlib import Path

from PIL import Image

from npc_atlas import NPC_COUNT, expand_npc_sheet

OUT = Path(__file__).resolve().parent

# 32-color 潮间带 palette (RGBA). 0 is transparent.
# STYLE_AUDIT locks: grass #84A72A, wet mud #6B5125, tide #035458, red tile #B84438.
P = {
    "x": (0, 0, 0, 0),
    "k": (24, 18, 20, 255),  # ink
    "K": (48, 36, 32, 255),  # dark wood
    "w": (92, 64, 44, 255),  # wood
    "W": (140, 96, 60, 255),  # light wood
    "p": (188, 148, 100, 255),  # plank
    "u": (232, 220, 196, 255),  # oyster plaster
    "U": (200, 184, 156, 255),
    "r": (184, 68, 56, 255),  # red tile #B84438
    "R": (140, 40, 36, 255),
    "g": (88, 88, 96, 255),  # grey tile
    "G": (56, 56, 64, 255),
    "s": (232, 196, 164, 255),  # skin
    "S": (196, 148, 112, 255),
    "b": (62, 90, 132, 255),  # player blue
    "B": (36, 52, 88, 255),
    "z": (176, 60, 56, 255),  # zhen
    "h": (220, 176, 72, 255),  # straw
    "H": (168, 128, 48, 255),
    "n": (90, 132, 148, 255),  # lin
    "o": (168, 124, 88, 255),  # po
    "a": (132, 167, 42, 255),  # grass #84A72A
    "A": (92, 118, 28, 255),
    "l": (164, 196, 72, 255),  # light grass
    "m": (140, 108, 56, 255),  # dry mud
    "M": (107, 81, 37, 255),  # wet mud #6B5125
    "d": (214, 196, 148, 255),  # sand
    "e": (3, 84, 88, 255),  # tide / deep sea #035458
    "E": (18, 122, 118, 255),  # shallow
    "f": (214, 232, 232, 255),  # foam
    "y": (240, 208, 84, 255),  # sun
    "v": (96, 72, 120, 255),  # dusk purple
    "c": (70, 120, 90, 255),  # seaweed
    "i": (40, 48, 56, 255),  # window
    "I": (160, 196, 208, 255),  # glass
    "t": (248, 228, 184, 255),  # paper
    "q": (80, 140, 160, 255),  # bottle
}

PALETTE_RGB = frozenset(v[:3] for v in P.values() if v[3] >= 250)


def write_png(path: Path, w: int, h: int, pix: list[tuple[int, int, int, int]]) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            raw.extend(pix[y * w + x])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


class Img:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.p = [(0, 0, 0, 0)] * (w * h)

    def get(self, x: int, y: int) -> tuple[int, int, int, int]:
        if x < 0 or y < 0 or x >= self.w or y >= self.h:
            return (0, 0, 0, 0)
        return self.p[y * self.w + x]

    def put(self, x: int, y: int, c: str | tuple) -> None:
        if x < 0 or y < 0 or x >= self.w or y >= self.h:
            return
        col = P[c] if isinstance(c, str) else c
        self.p[y * self.w + x] = col

    def rect(self, x: int, y: int, w: int, h: int, c: str) -> None:
        for j in range(h):
            for i in range(w):
                self.put(x + i, y + j, c)

    def hline(self, x: int, y: int, w: int, c: str) -> None:
        for i in range(w):
            self.put(x + i, y, c)

    def vline(self, x: int, y: int, h: int, c: str) -> None:
        for j in range(h):
            self.put(x, y + j, c)

    def outline(self, x: int, y: int, w: int, h: int, c: str = "k") -> None:
        self.hline(x, y, w, c)
        self.hline(x, y + h - 1, w, c)
        self.vline(x, y, h, c)
        self.vline(x + w - 1, y, h, c)

    def blit_map(self, ox: int, oy: int, rows: list[str]) -> None:
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in ". ":
                    continue
                self.put(ox + i, oy + j, ch)

    def save(self, name: str) -> None:
        snap_pixels(self.p)
        write_png(OUT / name, self.w, self.h, self.p)


def snap_rgba(px: tuple[int, int, int, int]) -> tuple[int, int, int, int]:
    r, g, b, a = px
    if a < 16:
        return (0, 0, 0, 0)
    if max(r, g, b) <= 48 and min(r, g, b) <= 40:
        return P["k"]
    best = P["k"]
    best_d = 10**9
    for col in P.values():
        if col[3] < 250:
            continue
        d = (r - col[0]) ** 2 + (g - col[1]) ** 2 + (b - col[2]) ** 2
        if d < best_d:
            best_d = d
            best = (col[0], col[1], col[2], 255)
    return best


def snap_pixels(pix: list[tuple[int, int, int, int]]) -> None:
    for i, px in enumerate(pix):
        pix[i] = snap_rgba(px)


def quantize_image(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    out = Image.new("RGBA", im.size)
    src = im.load()
    dst = out.load()
    for y in range(im.height):
        for x in range(im.width):
            dst[x, y] = snap_rgba(src[x, y])
    return out


def wrap_n(i: int, j: int, seed: int = 0) -> int:
    return (i * 13 + j * 7 + seed * 11) & 7


def fill_wrap_field(img: Img, x: int, y: int, base: str, dark: str, lite: str, seed: int) -> None:
    """Fill 16x16 with a torus-friendly dither, then lock a shared wrap ring."""
    img.rect(x, y, 16, 16, base)
    for j in range(16):
        for i in range(16):
            n = wrap_n(i, j, seed)
            if n == 0:
                img.put(x + i, y + j, dark)
            elif n == 1:
                img.put(x + i, y + j, lite)


def stamp_wrap_edges(img: Img, x: int, y: int, src_x: int, src_y: int) -> None:
    """Copy the 1px ring from src onto dest so POINT sampling has zero cracks."""
    for i in range(16):
        img.put(x + i, y, img.get(src_x + i, src_y))
        img.put(x + i, y + 15, img.get(src_x + i, src_y + 15))
    for j in range(16):
        img.put(x, y + j, img.get(src_x, src_y + j))
        img.put(x + 15, y + j, img.get(src_x + 15, src_y + j))


def force_wrap(img: Img, x: int, y: int) -> None:
    """Make top==bottom and left==right, with consistent corners."""
    tl = img.get(x, y)
    for i in range(16):
        img.put(x + i, y + 15, img.get(x + i, y))
    for j in range(16):
        img.put(x + 15, y + j, img.get(x, y + j))
    for cx, cy in ((0, 0), (15, 0), (0, 15), (15, 15)):
        img.put(x + cx, y + cy, tl)


def tile_xy(tile_id: int) -> tuple[int, int]:
    return (tile_id % 16) * 16, (tile_id // 16) * 16


def tile_grass(img: Img, x: int, y: int, variant: int) -> None:
    fill_wrap_field(img, x, y, "a", "A", "l", variant)
    if variant == 2:
        img.put(x + 4, y + 6, "l")
        img.put(x + 4, y + 5, "A")
        img.put(x + 11, y + 10, "l")
        img.put(x + 3, y + 12, "y")
        img.put(x + 12, y + 4, "r")
    if variant == 0:
        img.hline(x + 2, y + 3, 2, "A")
        img.hline(x + 9, y + 11, 3, "l")


def tile_path(img: Img, x: int, y: int) -> None:
    fill_wrap_field(img, x, y, "m", "M", "p", 3)
    for j in range(2, 14, 4):
        img.hline(x + 2, y + j, 12, "p")
        img.hline(x + 2, y + j + 1, 12, "W")
    img.vline(x + 5, y + 2, 12, "K")
    img.vline(x + 11, y + 2, 12, "K")


def tile_mud(img: Img, x: int, y: int, wet: bool) -> None:
    base, dark, spark = ("M", "K", "e") if wet else ("m", "M", "d")
    lite = "e" if wet else "p"
    fill_wrap_field(img, x, y, base, dark, lite, 5 if wet else 4)
    img.put(x + 3, y + 7, dark)
    img.put(x + 4, y + 7, dark)
    img.put(x + 10, y + 4, dark)
    img.put(x + 11, y + 12, dark)
    if wet:
        img.put(x + 6, y + 9, spark)
        img.put(x + 12, y + 6, spark)


def tile_sand(img: Img, x: int, y: int, variant: int = 0) -> None:
    fill_wrap_field(img, x, y, "d", "p", "U", 6 + variant)
    if variant == 1:
        img.hline(x + 3, y + 6, 5, "E")
        img.put(x + 5, y + 7, "e")
        img.put(x + 10, y + 11, "E")


def tile_reef(img: Img, x: int, y: int) -> None:
    fill_wrap_field(img, x, y, "M", "G", "g", 7)
    img.rect(x + 3, y + 6, 5, 4, "G")
    img.rect(x + 9, y + 4, 4, 5, "g")
    img.put(x + 4, y + 7, "I")
    img.put(x + 11, y + 5, "c")
    img.put(x + 7, y + 11, "c")
    img.put(x + 6, y + 10, "A")


def stamp_water_ring(img: Img, x: int, y: int, shallow: bool) -> None:
    deep, hi = ("E", "f") if shallow else ("e", "E")
    for i in range(16):
        n = wrap_n(i, 0, 8)
        c = hi if n == 0 else deep
        img.put(x + i, y, c)
        img.put(x + i, y + 15, c)
    for j in range(16):
        n = wrap_n(0, j, 8)
        c = hi if n == 0 else deep
        img.put(x, y + j, c)
        img.put(x + 15, y + j, c)
    img.put(x, y, deep)
    img.put(x + 15, y, deep)
    img.put(x, y + 15, deep)
    img.put(x + 15, y + 15, deep)


def tile_water(img: Img, x: int, y: int, shallow: bool, frame: int) -> None:
    deep, hi = ("E", "f") if shallow else ("e", "E")
    img.rect(x, y, 16, 16, deep)
    off = 2 if frame else 0
    for i in range(2, 14, 4):
        img.put(x + 2 + (i + off) % 12, y + 4, hi)
        img.put(x + 2 + (i + 2 + off) % 12, y + 9, hi)
        img.put(x + 3 + (i + off) % 11, y + 12, hi)
    if shallow:
        img.put(x + 4 + off, y + 6, "f")
        img.put(x + 11 - off, y + 11, "u")
    stamp_water_ring(img, x, y, shallow)


def tile_foam(img: Img, x: int, y: int) -> None:
    """Sand (south) to foam to shallow sea (north). Left==right for a strip."""
    for j in range(16):
        if j < 5:
            row_c, spec = "e", "E"
        elif j < 8:
            row_c, spec = "E", "f"
        elif j < 11:
            row_c, spec = "f", "u"
        else:
            row_c, spec = "d", "p"
        for i in range(16):
            img.put(x + i, y + j, row_c)
            n = wrap_n(i, j, 12)
            if n == 0:
                img.put(x + i, y + j, spec)
    for j in range(16):
        img.put(x + 15, y + j, img.get(x, y + j))


def tile_dike_top(img: Img, x: int, y: int) -> None:
    fill_wrap_field(img, x, y, "g", "G", "u", 13)
    img.hline(x + 1, y + 1, 14, "u")
    img.hline(x + 1, y + 2, 14, "U")
    for i in range(2, 14, 4):
        img.vline(x + i, y + 3, 3, "G")
        img.put(x + i + 1, y + 5, "K")


def tile_dike_face(img: Img, x: int, y: int) -> None:
    fill_wrap_field(img, x, y, "G", "g", "K", 14)
    for j in range(2, 14, 4):
        img.hline(x + 1, y + j, 14, "g")
    img.vline(x + 7, y + 2, 12, "K")
    img.vline(x + 8, y + 2, 12, "k")


def tile_deck(img: Img, x: int, y: int) -> None:
    fill_wrap_field(img, x, y, "w", "K", "W", 15)
    for j in range(2, 14, 4):
        img.hline(x + 1, y + j, 14, "W")
        img.hline(x + 1, y + j + 1, 14, "p")
    img.vline(x + 5, y + 2, 12, "K")
    img.vline(x + 11, y + 2, 12, "K")


def tile_bush(img: Img, x: int, y: int) -> None:
    tile_grass(img, x, y, 0)
    img.rect(x + 4, y + 8, 8, 5, "A")
    img.rect(x + 3, y + 6, 10, 4, "a")
    img.rect(x + 5, y + 5, 6, 3, "l")
    img.put(x + 6, y + 6, "r")
    img.put(x + 10, y + 8, "y")
    img.outline(x + 3, y + 5, 10, 8, "k")


def tile_reed(img: Img, x: int, y: int) -> None:
    tile_mud(img, x, y, True)
    for i, hh in enumerate((10, 12, 9, 13, 11)):
        xx = x + 4 + i * 2
        img.vline(xx, y + 14 - hh, hh - 1, "c")
        img.put(xx, y + 14 - hh, "A")
        img.put(xx + 1, y + 15 - hh, "l")


def make_tiles() -> None:
    img = Img(16 * 16, 16 * 4)

    def flower(x, y):
        tile_grass(img, x, y, 1)
        img.put(x + 4, y + 8, "r")
        img.put(x + 5, y + 8, "y")
        img.put(x + 10, y + 5, "z")
        img.put(x + 11, y + 12, "h")

    def pebble(x, y):
        # Grass-family edges; sandy/pebble interior for grass→sand transition.
        tile_grass(img, x, y, 0)
        img.rect(x + 4, y + 6, 4, 3, "d")
        img.rect(x + 9, y + 9, 3, 2, "p")
        img.put(x + 5, y + 7, "U")
        img.put(x + 10, y + 10, "g")
        img.put(x + 7, y + 11, "d")
        img.put(x + 12, y + 5, "p")

    def hill(x, y):
        tile_grass(img, x, y, 0)
        img.rect(x + 2, y + 6, 12, 8, "A")
        img.hline(x + 2, y + 6, 12, "K")
        img.put(x + 4, y + 8, "a")
        img.put(x + 11, y + 10, "l")

    def path_edge(x, y):
        tile_path(img, x, y)
        img.put(x + 2, y + 4, "a")
        img.put(x + 3, y + 8, "A")
        img.put(x + 13, y + 5, "l")
        img.put(x + 12, y + 11, "a")

    def farm(x, y, wet):
        tile_mud(img, x, y, wet)
        for xx in (4, 8, 12):
            img.vline(x + xx, y + 2, 12, "K" if wet else "M")

    def floor(x, y, dark=False):
        fill_wrap_field(img, x, y, "w" if dark else "W", "K", "p", 27 if dark else 26)
        for yy in range(3, 14, 4):
            img.hline(x + 1, y + yy, 14, "K")
            img.hline(x + 1, y + yy + 1, 14, "p")

    def wall(x, y, stone=False):
        fill_wrap_field(img, x, y, "g" if stone else "u", "U" if not stone else "G", "K", 29)
        img.hline(x + 1, y + 10, 14, "K")
        img.rect(x + 1, y + 11, 14, 3, "w")
        for xx in range(2, 14, 5):
            img.vline(x + xx, y + 11, 3, "K")

    def rug(x, y):
        fill_wrap_field(img, x, y, "R", "r", "h", 31)
        img.outline(x + 2, y + 2, 12, 12, "h")
        img.rect(x + 5, y + 5, 6, 6, "b")

    def crop(x, y, stage):
        # overlays: keep transparent ground so farms show dirt underneath
        stem_h = 4 + stage * 3
        img.vline(x + 8, y + 15 - stem_h, stem_h, "A")
        img.vline(x + 9, y + 16 - stem_h, stem_h - 1, "a")
        for yy in range(y + 14 - stage * 2, y + 7 - stage, -3):
            img.hline(x + 5, yy, 7, "l" if stage < 3 else "h")
        img.rect(x + 6, y + 14, 5, 2, "M")

    def water_edge(x, y):
        """Grass (south) to foam to tide (north)."""
        for j in range(16):
            if j < 6:
                row_c, spec = "e", "E"
            elif j < 9:
                row_c, spec = "E", "f"
            elif j < 11:
                row_c, spec = "f", "a"
            else:
                row_c, spec = "a", "A"
            for i in range(16):
                img.put(x + i, y + j, row_c)
                n = wrap_n(i, j, 37)
                if n == 0:
                    img.put(x + i, y + j, spec)
        for j in range(16):
            img.put(x + 15, y + j, img.get(x, y + j))

    def cobble(x, y):
        fill_wrap_field(img, x, y, "G", "g", "K", 38)
        for yy in range(2, 14, 4):
            img.hline(x + 1, y + yy, 14, "g")
            for xx in range(2 + (yy // 4 % 2) * 4, 14, 8):
                img.vline(x + xx, y + yy, 3, "k")

    def weed(x, y):
        tile_grass(img, x, y, 1)
        for xx, hh in ((5, 7), (8, 11), (11, 8)):
            img.vline(x + xx, y + 14 - hh, hh - 2, "A")
            img.put(x + xx + 1, y + 15 - hh, "a")

    def tree(x, y):
        tile_grass(img, x, y, 0)
        img.rect(x + 7, y + 9, 3, 5, "w")
        img.rect(x + 4, y + 3, 9, 8, "A")
        img.rect(x + 5, y + 2, 7, 7, "a")
        img.outline(x + 4, y + 2, 9, 9, "k")

    specs = [
        lambda x, y: tile_grass(img, x, y, 0),
        lambda x, y: tile_grass(img, x, y, 1),
        lambda x, y: tile_grass(img, x, y, 2),
        lambda x, y: tile_path(img, x, y),
        lambda x, y: tile_mud(img, x, y, False),
        lambda x, y: tile_mud(img, x, y, True),
        lambda x, y: tile_sand(img, x, y, 0),
        lambda x, y: tile_reef(img, x, y),
        lambda x, y: tile_water(img, x, y, False, 0),
        lambda x, y: tile_water(img, x, y, False, 1),
        lambda x, y: tile_water(img, x, y, True, 0),
        lambda x, y: tile_water(img, x, y, True, 1),
        lambda x, y: tile_foam(img, x, y),
        lambda x, y: tile_dike_top(img, x, y),
        lambda x, y: tile_dike_face(img, x, y),
        lambda x, y: tile_deck(img, x, y),
        lambda x, y: tile_bush(img, x, y),
        lambda x, y: tile_reed(img, x, y),
        flower,
        lambda x, y: tile_sand(img, x, y, 1),
        pebble,
        hill,
        lambda x, y: tile_grass(img, x, y, 3),
        lambda x, y: tile_grass(img, x, y, 4),
        path_edge,
        lambda x, y: farm(x, y, False),
        lambda x, y: farm(x, y, True),
        lambda x, y: floor(x, y, False),
        lambda x, y: floor(x, y, True),
        lambda x, y: wall(x, y, False),
        lambda x, y: wall(x, y, True),
        rug,
        lambda x, y: crop(x, y, 0),
        lambda x, y: crop(x, y, 1),
        lambda x, y: crop(x, y, 2),
        lambda x, y: crop(x, y, 3),
        lambda x, y: tile_sand(img, x, y, 2),
        water_edge,
        cobble,
        weed,
        tree,
    ]
    for n, fn in enumerate(specs):
        fn((n % 16) * 16, (n // 16) * 16)

    grass_ids = (0, 1, 2, 18, 20, 22, 23)
    gx, gy = tile_xy(grass_ids[0])
    force_wrap(img, gx, gy)
    for tid in grass_ids[1:]:
        tx, ty = tile_xy(tid)
        stamp_wrap_edges(img, tx, ty, gx, gy)
    # Hill sits next to grass4 in the hills band — share the grass ring.
    hx, hy = tile_xy(21)
    stamp_wrap_edges(img, hx, hy, gx, gy)
    wx, wy = tile_xy(39)
    stamp_wrap_edges(img, wx, wy, gx, gy)

    sand_ids = (6, 19, 36)
    sx, sy = tile_xy(sand_ids[0])
    force_wrap(img, sx, sy)
    for tid in sand_ids[1:]:
        tx, ty = tile_xy(tid)
        stamp_wrap_edges(img, tx, ty, sx, sy)

    for first, second in ((8, 9), (10, 11)):
        ax, ay = tile_xy(first)
        bx, by = tile_xy(second)
        force_wrap(img, ax, ay)
        stamp_wrap_edges(img, bx, by, ax, ay)

    for tid in list(range(32)) + [36, 37, 38]:
        tx, ty = tile_xy(tid)
        fillc = img.get(tx + 8, ty + 8)
        if fillc[3] < 250:
            fillc = P["a"]
        for j in range(16):
            for i in range(16):
                if img.get(tx + i, ty + j)[3] < 250:
                    img.put(tx + i, ty + j, fillc)

    img.save("tiles.png")


def roof(img: Img, x: int, y: int, w: int, h: int, dark: str, light: str) -> None:
    """South-facade gable: ridge at top, wide eaves on the wall. Never isometric."""
    for j in range(h):
        inset = (h - 1 - j) // 2
        img.hline(x + inset, y + j, max(1, w - inset * 2), dark if j % 2 else light)
    img.hline(x, y + h - 1, w, "k")
    ridge_w = max(2, w - (h - 1))
    img.hline(x + (w - ridge_w) // 2, y, ridge_w, "k")


def win(img: Img, x: int, y: int, lit: bool = False) -> None:
    img.rect(x, y, 7, 6, "k")
    img.rect(x + 1, y + 1, 5, 4, "y" if lit else "I")
    img.vline(x + 3, y + 1, 4, "k")
    img.hline(x + 1, y + 3, 5, "k")


def door(img: Img, x: int, y: int, h: int = 12) -> None:
    img.rect(x, y, 8, h, "k")
    img.rect(x + 1, y + 1, 6, h - 2, "w")
    img.rect(x + 2, y + 2, 4, h - 4, "K")
    img.put(x + 6, y + h // 2, "h")


def plant_feet(img: Img, x: int, y: int, w: int, h: int, wood: bool = False) -> None:
    """Opaque ground under the south wall so POINT blit sits on tiles with no halo."""
    for j in range(h - 4, h):
        for i in range(w):
            n = (i * 13 + j * 7) & 7
            if wood:
                c = "K" if n == 0 else ("W" if n == 1 else "w")
            else:
                c = "A" if n == 0 else ("l" if n == 1 else "a")
            img.put(x + i, y + j, c)


def draw_shop(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 64, 48)
    img.rect(x + 6, y + 18, 52, 26, "u")
    img.outline(x + 6, y + 18, 52, 26)
    roof(img, x + 2, y + 4, 60, 16, "R", "r")
    img.rect(x + 8, y + 18, 48, 6, "h")
    img.outline(x + 8, y + 18, 48, 6)
    for i in range(0, 48, 6):
        img.rect(x + 8 + i, y + 18, 3, 6, "H")
    win(img, x + 12, y + 28)
    door(img, x + 28, y + 32, 12)
    win(img, x + 44, y + 28)
    img.rect(x + 22, y + 8, 20, 8, "K")
    img.outline(x + 22, y + 8, 20, 8)
    img.rect(x + 24, y + 10, 16, 4, "y")
    img.vline(x + 16, y + 24, 5, "k")
    img.rect(x + 14, y + 28, 5, 3, "n")


def draw_home(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 64, 48)
    img.rect(x + 8, y + 16, 48, 28, "u")
    img.outline(x + 8, y + 16, 48, 28)
    roof(img, x + 4, y + 2, 56, 16, "R", "r")
    img.rect(x + 44, y + 2, 8, 10, "U")
    img.outline(x + 44, y + 2, 8, 10)
    img.put(x + 46, y + 0, "g")
    img.put(x + 48, y + 1, "G")
    win(img, x + 14, y + 24, lit=True)
    door(img, x + 28, y + 32, 12)
    win(img, x + 44, y + 24, lit=True)
    img.rect(x + 12, y + 30, 11, 3, "w")
    img.put(x + 14, y + 28, "a")
    img.put(x + 16, y + 27, "r")
    img.put(x + 18, y + 28, "y")


def draw_resto(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 64, 48)
    img.rect(x + 6, y + 16, 52, 28, "U")
    img.outline(x + 6, y + 16, 52, 28)
    roof(img, x + 2, y + 0, 60, 18, "R", "z")
    for lx in (12, 48):
        img.vline(x + lx + 3, y + 16, 4, "k")
        img.rect(x + lx, y + 20, 8, 8, "r")
        img.outline(x + lx, y + 20, 8, 8)
        img.rect(x + lx + 2, y + 22, 4, 4, "y")
    door(img, x + 28, y + 32, 12)
    win(img, x + 14, y + 28)
    win(img, x + 44, y + 28)
    img.rect(x + 24, y + 6, 16, 6, "r")
    img.hline(x + 24, y + 6, 16, "y")


def draw_boat(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 64, 48, wood=True)
    img.rect(x + 10, y + 18, 44, 26, "w")
    img.outline(x + 10, y + 18, 44, 26)
    roof(img, x + 6, y + 4, 52, 16, "G", "g")
    img.rect(x + 4, y + 34, 26, 10, "K")
    img.rect(x + 6, y + 32, 22, 4, "W")
    img.outline(x + 4, y + 32, 26, 12)
    img.rect(x + 8, y + 30, 16, 3, "p")
    door(img, x + 36, y + 32, 12)
    win(img, x + 16, y + 24)
    img.vline(x + 50, y + 26, 10, "W")
    img.rect(x + 48, y + 24, 6, 3, "K")


def draw_lab(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 64, 48)
    img.rect(x + 8, y + 14, 48, 30, "u")
    img.outline(x + 8, y + 14, 48, 30)
    roof(img, x + 4, y + 0, 56, 16, "G", "g")
    img.rect(x + 12, y + 20, 22, 14, "k")
    img.rect(x + 13, y + 21, 20, 12, "I")
    img.vline(x + 23, y + 21, 12, "k")
    img.hline(x + 13, y + 27, 20, "k")
    door(img, x + 38, y + 30, 14)
    img.vline(x + 40, y + 2, 8, "k")
    img.rect(x + 36, y + 2, 10, 3, "g")
    img.put(x + 46, y + 3, "I")


def draw_hut(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 64, 48)
    img.rect(x + 10, y + 18, 44, 26, "U")
    img.outline(x + 10, y + 18, 44, 26)
    roof(img, x + 6, y + 4, 52, 16, "A", "a")
    door(img, x + 28, y + 30, 14)
    win(img, x + 14, y + 24)
    img.rect(x + 42, y + 34, 6, 6, "w")
    img.put(x + 44, y + 32, "a")
    img.put(x + 45, y + 31, "r")
    img.put(x + 46, y + 32, "l")


def draw_lighthouse(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, 24, 72)
    img.rect(x + 6, y + 18, 12, 50, "u")
    img.outline(x + 6, y + 18, 12, 50)
    img.rect(x + 4, y + 56, 16, 12, "U")
    img.outline(x + 4, y + 56, 16, 12)
    img.rect(x + 7, y + 30, 10, 6, "r")
    img.rect(x + 7, y + 42, 10, 6, "r")
    img.rect(x + 4, y + 8, 16, 12, "k")
    img.rect(x + 5, y + 9, 14, 10, "y")
    img.vline(x + 11, y + 9, 10, "k")
    img.hline(x + 5, y + 14, 14, "k")
    roof(img, x + 2, y + 0, 20, 10, "R", "r")
    img.rect(x + 10, y + 60, 4, 8, "K")


def make_buildings() -> None:
    img = Img(256, 128)
    draw_shop(img, 0, 0)
    draw_home(img, 64, 0)
    draw_resto(img, 128, 0)
    draw_boat(img, 192, 0)
    draw_lab(img, 0, 48)
    draw_hut(img, 64, 48)
    draw_lighthouse(img, 128, 48)
    img.save("buildings.png")

def person(
    img: Img,
    ox: int,
    oy: int,
    *,
    hat: str,
    body: str,
    pants: str,
    shoes: str,
    hat_style: str = "straw",
    frame: int = 0,
    face: str = "down",
    item: str = "",
) -> None:
    """32x32 doll, feet at bottom of cell."""
    # shadow
    img.rect(ox + 10, oy + 30, 12, 2, "K")
    # legs
    lx = 11 + (1 if frame else 0)
    rx = 17 - (1 if frame else 0)
    if face == "left":
        lx, rx = 10, 16
    if face == "right":
        lx, rx = 14, 20
    img.rect(ox + lx, oy + 22, 4, 7, pants)
    img.rect(ox + rx, oy + 22, 4, 7, pants)
    img.rect(ox + lx, oy + 28, 4, 3, shoes)
    img.rect(ox + rx, oy + 28, 4, 3, shoes)
    # body
    img.rect(ox + 10, oy + 13, 12, 10, body)
    img.outline(ox + 10, oy + 13, 12, 10, "k")
    img.rect(ox + 11, oy + 14, 10, 3, P[body] if False else body)
    # highlight
    img.hline(ox + 12, oy + 15, 4, "u")
    # arms
    if face == "left":
        img.rect(ox + 7, oy + 14, 4, 8, body)
        img.rect(ox + 7, oy + 21, 3, 3, "s")
    elif face == "right":
        img.rect(ox + 21, oy + 14, 4, 8, body)
        img.rect(ox + 22, oy + 21, 3, 3, "s")
    else:
        img.rect(ox + 8, oy + 14, 3, 8, body)
        img.rect(ox + 21, oy + 14, 3, 8, body)
        img.rect(ox + 8, oy + 21, 3, 2, "s")
        img.rect(ox + 21, oy + 21, 3, 2, "s")
    # head
    img.rect(ox + 11, oy + 6, 10, 8, "s")
    img.outline(ox + 11, oy + 6, 10, 8, "k")
    # eyes
    if face == "up":
        pass
    elif face == "left":
        img.put(ox + 13, oy + 9, "k")
    elif face == "right":
        img.put(ox + 18, oy + 9, "k")
    else:
        img.put(ox + 14, oy + 9, "k")
        img.put(ox + 17, oy + 9, "k")
        img.hline(ox + 14, oy + 11, 4, "S")
    # hat / hair
    if hat_style == "straw":
        img.rect(ox + 10, oy + 3, 12, 4, hat)
        img.rect(ox + 8, oy + 5, 16, 2, hat)
        img.outline(ox + 8, oy + 3, 16, 5, "k")
        img.hline(ox + 10, oy + 4, 12, "H")
    elif hat_style == "cap":
        img.rect(ox + 11, oy + 3, 10, 4, hat)
        img.rect(ox + 9, oy + 5, 6, 2, hat)
        img.outline(ox + 11, oy + 3, 10, 4, "k")
    elif hat_style == "bun":
        img.rect(ox + 11, oy + 4, 10, 3, hat)
        img.rect(ox + 20, oy + 2, 4, 4, hat)
        img.outline(ox + 11, oy + 4, 10, 3, "k")
    elif hat_style == "scarf":
        img.rect(ox + 10, oy + 3, 12, 5, hat)
        img.rect(ox + 8, oy + 12, 3, 6, hat)
        img.outline(ox + 10, oy + 3, 12, 5, "k")
    elif hat_style == "none":
        img.rect(ox + 11, oy + 4, 10, 3, hat)
    elif hat_style == "headband":
        img.rect(ox + 11, oy + 4, 10, 3, "K")
        img.hline(ox + 11, oy + 6, 10, hat)
    # items
    if item == "basket":
        img.rect(ox + 22, oy + 18, 7, 6, "W")
        img.outline(ox + 22, oy + 18, 7, 6, "k")
        img.hline(ox + 23, oy + 20, 5, "p")
    if item == "rod":
        img.vline(ox + 25, oy + 2, 22, "W")
        img.hline(ox + 25, oy + 2, 5, "p")
        img.put(ox + 30, oy + 8, "n")
    if item == "apron":
        img.rect(ox + 12, oy + 16, 8, 7, "t")
        img.hline(ox + 12, oy + 16, 8, "u")
    if item == "book":
        img.rect(ox + 22, oy + 16, 5, 6, "r")
        img.outline(ox + 22, oy + 16, 5, 6, "k")
    if item == "mallet":
        img.vline(ox + 24, oy + 12, 12, "W")
        img.rect(ox + 22, oy + 10, 7, 4, "K")



def _slot_occupied(im: Image.Image, col: int, row: int, size: int = 32) -> int:
    n = 0
    for y in range(size):
        for x in range(size):
            if im.getpixel((col * size + x, row * size + y))[3] >= 16:
                n += 1
    return n


def make_actors() -> None:
    existing = OUT / "actors.png"
    src = None
    if existing.exists():
        cand = Image.open(existing).convert("RGBA")
        if cand.size == (256, 256):
            ok = True
            for row in range(4):
                for col in range(8):
                    if _slot_occupied(cand, col, row) < 40:
                        ok = False
            for i in range(28):
                if _slot_occupied(cand, i % 8, 4 + i // 8) < 40:
                    ok = False
            if ok:
                src = cand
    if src is not None:
        q = quantize_image(src)
        pix = list(q.getdata())
        snap_pixels(pix)
        write_png(OUT / "actors.png", q.width, q.height, pix)
        return

    img = Img(32 * 8, 32 * 8)
    faces = ["down", "down", "left", "left", "right", "right", "up", "up"]
    frames = [0, 1, 0, 1, 0, 1, 0, 1]
    for i, (fa, fr) in enumerate(zip(faces, frames)):
        person(
            img,
            i * 32,
            0,
            hat="h",
            body="b",
            pants="B",
            shoes="K",
            hat_style="straw",
            frame=fr,
            face=fa,
            item="basket" if fa == "down" else "",
        )
    player_pixels = img.p[: 32 * 8 * 32]
    for row in range(1, 4):
        for y in range(32):
            for x in range(32 * 8):
                img.p[(row * 32 + y) * img.w + x] = player_pixels[y * img.w + x]
    npcs = [
        dict(hat="H", body="g", pants="G", shoes="k", hat_style="straw", item="rod"),
        dict(hat="z", body="z", pants="R", shoes="K", hat_style="scarf", item="apron"),
        dict(hat="B", body="n", pants="B", shoes="k", hat_style="none", item="book"),
        dict(hat="w", body="W", pants="K", shoes="k", hat_style="headband", item="mallet"),
        dict(hat="u", body="o", pants="w", shoes="K", hat_style="bun", item=""),
        dict(hat="A", body="a", pants="A", shoes="K", hat_style="cap", item=""),
        dict(hat="h", body="p", pants="w", shoes="K", hat_style="none", item=""),
        dict(hat="R", body="z", pants="g", shoes="K", hat_style="scarf", item="book"),
        dict(hat="G", body="G", pants="k", shoes="k", hat_style="cap", item=""),
        dict(hat="v", body="v", pants="B", shoes="K", hat_style="none", item=""),
        dict(hat="u", body="g", pants="G", shoes="k", hat_style="cap", item=""),
        dict(hat="B", body="n", pants="B", shoes="k", hat_style="headband", item=""),
    ]
    npc_src = Img(32 * 8, 32 * 2)
    for i, kw in enumerate(npcs):
        col, row = i % 8, i // 8
        person(npc_src, col * 32, row * 32, frame=0, face="down", **kw)
    raw = Image.new("RGBA", (npc_src.w, npc_src.h), (0, 0, 0, 0))
    raw.putdata(npc_src.p)
    expanded = expand_npc_sheet(raw, NPC_COUNT)
    for y in range(expanded.height):
        for x in range(expanded.width):
            img.p[(4 * 32 + y) * img.w + x] = expanded.getpixel((x, y))
    img.save("actors.png")


def make_props() -> None:
    img = Img(16 * 8, 16 * 8)

    def cell(i):
        return (i % 8) * 16, (i // 8) * 16

    # 0 rock
    x, y = cell(0)
    img.rect(x + 2, y + 8, 12, 7, "g")
    img.rect(x + 3, y + 6, 10, 5, "G")
    img.put(x + 5, y + 7, "u")
    img.outline(x + 2, y + 6, 12, 9, "k")
    # 1 small rock
    x, y = cell(1)
    img.rect(x + 3, y + 10, 10, 5, "g")
    img.rect(x + 4, y + 9, 8, 3, "G")
    img.outline(x + 3, y + 9, 10, 6, "k")
    # 2 bubble
    x, y = cell(2)
    img.put(x + 7, y + 8, "f")
    img.put(x + 7, y + 7, "I")
    img.put(x + 8, y + 8, "f")
    img.put(x + 6, y + 9, "u")
    # 3 clam empty
    x, y = cell(3)
    img.rect(x + 3, y + 10, 10, 5, "w")
    img.outline(x + 3, y + 10, 10, 5, "k")
    img.hline(x + 4, y + 12, 8, "M")
    # 4 clam full
    x, y = cell(4)
    img.rect(x + 3, y + 9, 10, 6, "w")
    img.outline(x + 3, y + 9, 10, 6, "k")
    img.rect(x + 5, y + 11, 6, 3, "U")
    img.put(x + 7, y + 12, "s")
    # 5 oyster rack
    x, y = cell(5)
    img.vline(x + 7, y + 2, 13, "W")
    img.hline(x + 3, y + 4, 10, "p")
    img.rect(x + 4, y + 3, 8, 3, "U")
    img.outline(x + 4, y + 3, 8, 3, "k")
    # 6 seaweed
    x, y = cell(6)
    img.vline(x + 8, y + 3, 12, "c")
    img.put(x + 7, y + 6, "a")
    img.put(x + 9, y + 9, "l")
    img.put(x + 6, y + 12, "A")
    img.rect(x + 6, y + 13, 5, 2, "a")
    # 7 driftwood
    x, y = cell(7)
    img.rect(x + 2, y + 10, 12, 4, "w")
    img.outline(x + 2, y + 10, 12, 4, "k")
    img.put(x + 4, y + 11, "p")
    # 8 bottle
    x, y = cell(8)
    img.rect(x + 6, y + 6, 4, 8, "q")
    img.rect(x + 7, y + 4, 2, 3, "q")
    img.outline(x + 6, y + 4, 4, 10, "k")
    img.put(x + 7, y + 7, "I")
    # 9 boat south
    x, y = cell(9)
    img.rect(x + 1, y + 10, 14, 4, "w")
    img.rect(x + 3, y + 8, 10, 3, "p")
    img.outline(x + 1, y + 8, 14, 6, "k")
    img.vline(x + 8, y + 4, 5, "W")
    img.rect(x + 7, y + 3, 3, 2, "r")
    # 10 swallow
    x, y = cell(10)
    img.hline(x + 4, y + 8, 8, "k")
    img.put(x + 3, y + 7, "k")
    img.put(x + 12, y + 7, "k")
    img.put(x + 7, y + 8, "G")
    # 11 lantern
    x, y = cell(11)
    img.rect(x + 5, y + 4, 6, 8, "r")
    img.outline(x + 5, y + 4, 6, 8, "k")
    img.rect(x + 6, y + 6, 4, 4, "y")
    img.vline(x + 7, y + 2, 3, "k")
    # 12 plant
    x, y = cell(12)
    img.vline(x + 8, y + 6, 9, "A")
    img.put(x + 7, y + 5, "a")
    img.put(x + 9, y + 4, "z")
    img.put(x + 8, y + 3, "r")
    img.put(x + 10, y + 6, "l")
    # 13 crate
    x, y = cell(13)
    img.rect(x + 3, y + 6, 10, 9, "w")
    img.outline(x + 3, y + 6, 10, 9, "k")
    img.hline(x + 3, y + 10, 10, "K")
    img.hline(x + 3, y + 7, 10, "p")
    # 14 basket
    x, y = cell(14)
    img.rect(x + 4, y + 8, 8, 6, "W")
    img.outline(x + 4, y + 8, 8, 6, "k")
    img.hline(x + 5, y + 10, 6, "p")
    # 15 lamp post
    x, y = cell(15)
    img.vline(x + 8, y + 2, 13, "K")
    img.rect(x + 6, y + 2, 6, 5, "g")
    img.outline(x + 6, y + 2, 6, 5, "k")
    img.put(x + 8, y + 4, "y")
    # 16 sun
    x, y = cell(16)
    for j in range(-5, 6):
        for i in range(-5, 6):
            if abs(i) + abs(j) <= 6:
                img.put(x + 8 + i, y + 8 + j, "y")
    img.put(x + 8, y + 1, "y")
    img.put(x + 8, y + 15, "y")
    img.put(x + 1, y + 8, "y")
    img.put(x + 15, y + 8, "y")
    # 17 moon
    x, y = cell(17)
    for j in range(-5, 6):
        for i in range(-5, 6):
            if abs(i) + abs(j) <= 6:
                img.put(x + 8 + i, y + 8 + j, "f")
    for j in range(-4, 5):
        for i in range(-4, 5):
            if abs(i) + abs(j) <= 5:
                img.put(x + 10 + i, y + 7 + j, "x")
    # 18 cloud
    x, y = cell(18)
    img.rect(x + 2, y + 8, 12, 4, "u")
    img.rect(x + 4, y + 6, 8, 4, "u")
    img.outline(x + 2, y + 6, 12, 6, "U")
    # 19 cloud b
    x, y = cell(19)
    img.rect(x + 1, y + 9, 14, 3, "U")
    img.rect(x + 4, y + 7, 9, 4, "u")

    for i in range(20, 48):
        x, y = cell(i)
        if i == 20:  # south door
            img.rect(x + 3, y + 1, 10, 15, "K")
            img.rect(x + 4, y + 2, 8, 13, "w")
            img.outline(x + 3, y + 1, 10, 15, "k")
            img.vline(x + 8, y + 2, 13, "K")
            img.put(x + 10, y + 9, "h")
        elif i == 21:  # bed, pillow north, foot south
            img.rect(x + 2, y + 2, 12, 13, "w")
            img.outline(x + 2, y + 2, 12, 13, "k")
            img.rect(x + 3, y + 3, 10, 4, "u")
            img.rect(x + 3, y + 7, 10, 7, "b")
            img.hline(x + 3, y + 7, 10, "B")
        elif i == 22:  # stove facing south
            img.rect(x + 3, y + 3, 10, 12, "g")
            img.outline(x + 3, y + 3, 10, 12, "k")
            img.rect(x + 5, y + 6, 6, 5, "k")
            img.rect(x + 6, y + 7, 4, 3, "r")
            img.put(x + 7, y + 8, "y")
            img.rect(x + 4, y + 2, 8, 2, "G")
        elif i == 23:  # table south
            img.rect(x + 2, y + 5, 12, 5, "w")
            img.outline(x + 2, y + 5, 12, 5, "k")
            img.vline(x + 4, y + 10, 5, "K")
            img.vline(x + 11, y + 10, 5, "K")
            img.put(x + 7, y + 6, "t")
        elif i in (24, 42):  # chest
            img.rect(x + 2, y + 6, 12, 9, "w")
            img.outline(x + 2, y + 6, 12, 9, "k")
            img.hline(x + 2, y + 10, 12, "K")
            img.put(x + 8, y + 12, "y")
        elif i == 25:  # notice
            img.rect(x + 3, y + 2, 10, 10, "t")
            img.outline(x + 3, y + 2, 10, 10, "k")
            img.hline(x + 5, y + 5, 6, "K")
            img.hline(x + 5, y + 7, 6, "K")
            img.vline(x + 8, y + 12, 4, "w")
        elif i == 26:  # awning
            img.rect(x + 1, y + 4, 14, 5, "h")
            img.outline(x + 1, y + 4, 14, 5, "k")
            img.vline(x + 3, y + 9, 6, "k")
            img.vline(x + 12, y + 9, 6, "k")
        elif i == 27:  # stall
            img.rect(x + 1, y + 3, 14, 5, "r")
            img.outline(x + 1, y + 3, 14, 5, "k")
            img.hline(x + 1, y + 7, 14, "y")
            img.rect(x + 2, y + 8, 12, 7, "w")
            img.outline(x + 2, y + 8, 12, 7, "k")
            img.put(x + 5, y + 10, "a")
            img.put(x + 9, y + 10, "n")
        elif i == 28:  # tree
            img.rect(x + 7, y + 10, 3, 6, "w")
            img.rect(x + 3, y + 2, 11, 10, "A")
            img.rect(x + 5, y + 1, 7, 8, "a")
            img.outline(x + 3, y + 1, 11, 11, "k")
            img.put(x + 6, y + 5, "l")
        elif i == 29:  # bush/weed
            img.rect(x + 3, y + 8, 10, 7, "A")
            img.rect(x + 4, y + 6, 8, 5, "a")
            img.put(x + 6, y + 7, "l")
            img.put(x + 10, y + 9, "r")
            img.outline(x + 3, y + 6, 10, 9, "k")
        elif i == 30:  # flowers
            img.rect(x + 2, y + 11, 12, 4, "a")
            for xx, yy, c in ((4, 8, "r"), (8, 6, "y"), (11, 9, "z")):
                img.put(x + xx, y + yy, c)
                img.put(x + xx, y + yy + 1, "A")
        elif i == 31:  # barrel
            img.rect(x + 4, y + 3, 8, 12, "w")
            img.outline(x + 4, y + 3, 8, 12, "k")
            img.hline(x + 4, y + 6, 8, "K")
            img.hline(x + 4, y + 12, 8, "K")
        elif i == 32:  # stool
            img.rect(x + 4, y + 7, 8, 3, "W")
            img.outline(x + 4, y + 7, 8, 3, "k")
            img.vline(x + 5, y + 10, 5, "K")
            img.vline(x + 10, y + 10, 5, "K")
        elif i == 33:  # shelf
            img.rect(x + 2, y + 3, 12, 12, "w")
            img.outline(x + 2, y + 3, 12, 12, "k")
            img.hline(x + 2, y + 7, 12, "K")
            img.hline(x + 2, y + 11, 12, "K")
            img.put(x + 5, y + 5, "q")
            img.put(x + 10, y + 9, "t")
        elif i == 34:  # display cabinet
            img.rect(x + 3, y + 2, 10, 13, "U")
            img.outline(x + 3, y + 2, 10, 13, "k")
            img.rect(x + 4, y + 3, 8, 8, "I")
            img.hline(x + 4, y + 7, 8, "k")
            img.rect(x + 4, y + 12, 8, 2, "w")
        elif i == 35:  # bar counter south
            img.rect(x + 1, y + 6, 14, 8, "w")
            img.outline(x + 1, y + 6, 14, 8, "k")
            img.rect(x + 2, y + 4, 12, 3, "p")
            img.hline(x + 2, y + 4, 12, "K")
            img.put(x + 4, y + 8, "q")
            img.put(x + 10, y + 8, "t")
        elif i == 36:  # well
            img.rect(x + 3, y + 7, 10, 7, "g")
            img.outline(x + 3, y + 7, 10, 7, "k")
            img.rect(x + 5, y + 9, 6, 3, "e")
            img.hline(x + 4, y + 5, 8, "W")
            img.vline(x + 4, y + 3, 5, "K")
            img.vline(x + 11, y + 3, 5, "K")
        elif i == 37:  # fence
            img.vline(x + 3, y + 4, 11, "w")
            img.vline(x + 12, y + 4, 11, "w")
            img.hline(x + 3, y + 7, 10, "W")
            img.hline(x + 3, y + 11, 10, "W")
            img.outline(x + 3, y + 4, 2, 11, "k")
            img.outline(x + 12, y + 4, 2, 11, "k")
        elif i == 38:  # small tree
            img.rect(x + 7, y + 10, 2, 5, "w")
            img.rect(x + 4, y + 3, 8, 8, "A")
            img.rect(x + 5, y + 2, 6, 6, "a")
            img.outline(x + 4, y + 2, 8, 9, "k")
        elif i == 39:  # rock pile
            img.rect(x + 3, y + 9, 10, 5, "g")
            img.rect(x + 5, y + 7, 6, 4, "G")
            img.outline(x + 3, y + 7, 10, 7, "k")
        elif i == 40:  # lantern post village
            img.vline(x + 8, y + 4, 11, "K")
            img.rect(x + 5, y + 2, 6, 6, "r")
            img.outline(x + 5, y + 2, 6, 6, "k")
            img.rect(x + 6, y + 3, 4, 4, "y")
        elif i == 41:  # tall reed
            img.vline(x + 6, y + 3, 12, "c")
            img.vline(x + 8, y + 2, 13, "A")
            img.vline(x + 10, y + 5, 10, "c")
            img.put(x + 8, y + 2, "l")
        elif i == 43:  # crate open
            img.rect(x + 3, y + 7, 10, 8, "W")
            img.outline(x + 3, y + 7, 10, 8, "k")
            img.rect(x + 4, y + 5, 8, 3, "p")
        else:
            img.rect(x + 3, y + 8, 10, 6, "w")
            img.outline(x + 3, y + 8, 10, 6, "k")
            img.rect(x + 6, y + 5, 4, 4, "h" if i % 2 else "g")
    img.save("props.png")


def _relock(name: str) -> None:
    path = OUT / name
    im = Image.open(path).convert("RGBA")
    pix = list(im.getdata())
    snap_pixels(pix)
    write_png(path, im.width, im.height, pix)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    make_tiles()
    make_buildings()
    make_actors()
    make_props()
    for name in ("tiles.png", "buildings.png", "actors.png", "props.png"):
        _relock(name)
    print("wrote", OUT)
