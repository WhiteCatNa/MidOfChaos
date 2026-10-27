#!/usr/bin/env python3
"""32px world-object atlas locked to gen_art.P / STYLE_AUDIT.

Orthogonal south facade, hard pixels, binary alpha. No isometric, no AA.
Coop/barn/hutch/greenhouse/smithy and the seven machines plant opaque grass
or dirt feet. Animals/mobs are 32px chibi with ground-contact like actors.png.
IDs 0..45 live in 8x6 cells (256x192); keep each cell >=40 opaque pixels.
"""
from __future__ import annotations

from pathlib import Path

from gen_art import Img

CELL = 32
COLS = 8
ROWS = 6
OUT = Path(__file__).resolve().with_name("world_objects.png")

SLOT_NAMES = (
    "coop", "barn", "hutch", "greenhouse", "smithy", "fruit_tree", "horse", "scarecrow",
    "fish_pond", "travel_cart", "pet", "ladder", "anvil", "workbench", "hutch_pen", "cask",
    "chicken", "duck", "cow", "goat", "brown_chicken", "void_chicken", "rabbit", "sheep",
    "pig", "dinosaur", "slime_green", "slime_blue", "slime_red", "slime_purple", "slime_yellow", "bat",
    "ghost", "skeleton", "mummy", "dust_sprite", "serpent", "dragon", "hutch_critter",
    "keg", "jar", "hive", "tapper", "mushroom_box", "recycle", "incubator",
)


def xy(i: int) -> tuple[int, int]:
    return (i % COLS) * CELL, (i // COLS) * CELL


def plant_feet(img: Img, x: int, y: int, wood: bool = False) -> None:
    """Opaque ground under the south wall so POINT blit sits on tiles with no halo."""
    for j in range(CELL - 4, CELL):
        for i in range(CELL):
            n = (i * 13 + j * 7) & 7
            if wood:
                c = "K" if n == 0 else ("W" if n == 1 else "w")
            else:
                c = "A" if n == 0 else ("l" if n == 1 else "a")
            img.put(x + i, y + j, c)


def roof(img: Img, x: int, y: int, w: int, h: int, dark: str = "R", light: str = "r") -> None:
    """South-facade gable: ridge at top, wide eaves on the wall. Never isometric."""
    for j in range(h):
        inset = (h - 1 - j) // 2
        img.hline(x + inset, y + j, max(1, w - inset * 2), dark if j % 2 else light)
    img.hline(x, y + h - 1, w, "k")
    ridge_w = max(2, w - (h - 1))
    img.hline(x + (w - ridge_w) // 2, y, ridge_w, "k")


def win(img: Img, x: int, y: int, lit: bool = False, w: int = 6, h: int = 5) -> None:
    img.rect(x, y, w, h, "k")
    img.rect(x + 1, y + 1, w - 2, h - 2, "y" if lit else "I")
    img.vline(x + w // 2, y + 1, h - 2, "k")


def door(img: Img, x: int, y: int, h: int = 10) -> None:
    img.rect(x, y, 8, h, "k")
    img.rect(x + 1, y + 1, 6, h - 2, "w")
    img.rect(x + 2, y + 2, 4, h - 4, "K")
    img.put(x + 6, y + h // 2, "h")


def shadow(img: Img, ox: int, oy: int, sx: int = 8, w: int = 16) -> None:
    img.rect(ox + sx, oy + 30, w, 2, "K")


def eyes(img: Img, x: int, y: int, gap: int = 3) -> None:
    img.put(x, y, "k")
    img.put(x + gap, y, "k")


# --- buildings (south gable, opaque feet) ---------------------------------


def draw_coop(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y)
    img.rect(x + 4, y + 14, 24, 14, "u")
    img.outline(x + 4, y + 14, 24, 14, "k")
    roof(img, x + 2, y + 3, 28, 12, "R", "r")
    door(img, x + 12, y + 18, 10)
    win(img, x + 6, y + 17)
    img.rect(x + 22, y + 20, 5, 6, "h")
    img.outline(x + 22, y + 20, 5, 6, "k")
    img.put(x + 24, y + 22, "y")


def draw_barn(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y)
    img.rect(x + 3, y + 13, 26, 15, "w")
    img.outline(x + 3, y + 13, 26, 15, "k")
    roof(img, x + 1, y + 1, 30, 13, "R", "r")
    img.rect(x + 10, y + 16, 12, 12, "k")
    img.rect(x + 11, y + 17, 10, 10, "W")
    img.vline(x + 16, y + 17, 10, "k")
    img.put(x + 13, y + 20, "k")
    img.put(x + 19, y + 20, "k")
    img.put(x + 14, y + 21, "k")
    img.put(x + 18, y + 21, "k")
    win(img, x + 13, y + 8, w=6, h=4)


def draw_hutch(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y)
    img.rect(x + 4, y + 14, 24, 14, "U")
    img.outline(x + 4, y + 14, 24, 14, "k")
    roof(img, x + 2, y + 4, 28, 11, "H", "h")
    img.rect(x + 6, y + 17, 8, 7, "e")
    img.outline(x + 6, y + 17, 8, 7, "k")
    img.hline(x + 7, y + 20, 6, "E")
    door(img, x + 17, y + 18, 10)
    img.rect(x + 5, y + 25, 10, 3, "g")


def draw_greenhouse(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y)
    img.rect(x + 4, y + 12, 24, 16, "I")
    img.outline(x + 4, y + 12, 24, 16, "k")
    roof(img, x + 2, y + 2, 28, 11, "G", "I")
    img.vline(x + 12, y + 12, 16, "k")
    img.vline(x + 20, y + 12, 16, "k")
    img.hline(x + 4, y + 20, 24, "k")
    img.rect(x + 6, y + 22, 3, 4, "a")
    img.rect(x + 14, y + 21, 3, 5, "A")
    img.rect(x + 23, y + 22, 3, 4, "c")
    img.rect(x + 12, y + 22, 8, 6, "w")
    img.outline(x + 12, y + 22, 8, 6, "k")
    img.put(x + 18, y + 25, "h")


def draw_smithy(img: Img, x: int, y: int) -> None:
    plant_feet(img, x, y, wood=True)
    img.rect(x + 3, y + 13, 26, 15, "g")
    img.outline(x + 3, y + 13, 26, 15, "k")
    roof(img, x + 1, y + 3, 26, 11, "R", "r")
    img.rect(x + 22, y + 1, 6, 12, "G")
    img.outline(x + 22, y + 1, 6, 12, "k")
    img.rect(x + 23, y + 0, 4, 2, "f")
    door(img, x + 6, y + 18, 10)
    img.rect(x + 17, y + 17, 9, 7, "k")
    img.rect(x + 18, y + 18, 7, 5, "z")
    img.put(x + 21, y + 19, "y")
    img.put(x + 20, y + 20, "r")
    img.rect(x + 16, y + 24, 10, 2, "G")


def draw_fruit_tree(img: Img, x: int, y: int) -> None:
    shadow(img, x, y, 10, 12)
    img.rect(x + 14, y + 18, 5, 12, "w")
    img.outline(x + 14, y + 18, 5, 12, "k")
    img.rect(x + 6, y + 6, 20, 16, "A")
    img.rect(x + 8, y + 4, 16, 14, "a")
    img.rect(x + 10, y + 3, 12, 8, "l")
    img.outline(x + 6, y + 3, 20, 19, "k")
    for fx, fy, c in ((9, 10, "r"), (18, 8, "y"), (21, 14, "r"), (12, 6, "y"), (16, 16, "z")):
        img.rect(x + fx, y + fy, 3, 3, c)
        img.outline(x + fx, y + fy, 3, 3, "k")


def draw_horse(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 6, 18)
    img.rect(ox + 8, oy + 22, 4, 10, "k")
    img.rect(ox + 18, oy + 22, 4, 10, "k")
    img.rect(ox + 9, oy + 22, 2, 6, "W")
    img.rect(ox + 19, oy + 22, 2, 6, "W")
    img.rect(ox + 7, oy + 14, 16, 10, "W")
    img.outline(ox + 7, oy + 14, 16, 10, "k")
    img.rect(ox + 19, oy + 8, 9, 10, "W")
    img.outline(ox + 19, oy + 8, 9, 10, "k")
    img.rect(ox + 21, oy + 4, 3, 5, "k")
    img.rect(ox + 26, oy + 5, 2, 4, "k")
    eyes(img, ox + 22, oy + 11, 3)
    img.rect(ox + 4, oy + 16, 4, 3, "K")
    img.put(ox + 27, oy + 12, "k")


def draw_scarecrow(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 12, 8)
    img.rect(ox + 15, oy + 8, 3, 22, "w")
    img.rect(ox + 6, oy + 14, 20, 3, "w")
    img.rect(ox + 10, oy + 8, 12, 8, "h")
    img.outline(ox + 10, oy + 8, 12, 8, "k")
    img.rect(ox + 8, oy + 6, 16, 3, "h")
    eyes(img, ox + 13, oy + 11, 5)
    img.hline(ox + 13, oy + 14, 6, "K")
    img.rect(ox + 11, oy + 17, 11, 8, "b")
    img.outline(ox + 11, oy + 17, 11, 8, "k")
    img.rect(ox + 6, oy + 16, 5, 6, "B")
    img.rect(ox + 21, oy + 16, 5, 6, "B")


def draw_fish_pond(img: Img, ox: int, oy: int) -> None:
    img.rect(ox + 2, oy + 10, 28, 20, "g")
    img.outline(ox + 2, oy + 10, 28, 20, "k")
    img.rect(ox + 5, oy + 13, 22, 14, "e")
    img.outline(ox + 5, oy + 13, 22, 14, "k")
    img.hline(ox + 7, oy + 17, 10, "E")
    img.hline(ox + 12, oy + 21, 8, "f")
    img.rect(ox + 14, oy + 19, 5, 3, "n")
    img.put(ox + 16, oy + 20, "k")
    img.rect(ox + 2, oy + 28, 28, 4, "G")


def draw_travel_cart(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 4, 24)
    img.rect(ox + 4, oy + 14, 22, 12, "w")
    img.outline(ox + 4, oy + 14, 22, 12, "k")
    img.rect(ox + 6, oy + 16, 18, 6, "u")
    img.rect(ox + 7, oy + 17, 4, 4, "r")
    img.rect(ox + 13, oy + 17, 4, 4, "h")
    img.rect(ox + 19, oy + 17, 4, 4, "a")
    roof(img, ox + 3, oy + 6, 24, 9, "R", "r")
    img.rect(ox + 6, oy + 24, 6, 6, "G")
    img.outline(ox + 6, oy + 24, 6, 6, "k")
    img.rect(ox + 18, oy + 24, 6, 6, "G")
    img.outline(ox + 18, oy + 24, 6, 6, "k")
    img.rect(ox + 26, oy + 18, 4, 2, "W")


def draw_pet(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 9, oy + 16, 14, 12, "g")
    img.outline(ox + 9, oy + 16, 14, 12, "k")
    img.rect(ox + 10, oy + 8, 12, 10, "g")
    img.outline(ox + 10, oy + 8, 12, 10, "k")
    img.rect(ox + 10, oy + 4, 4, 6, "g")
    img.outline(ox + 10, oy + 4, 4, 6, "k")
    img.rect(ox + 18, oy + 4, 4, 6, "g")
    img.outline(ox + 18, oy + 4, 4, 6, "k")
    eyes(img, ox + 13, oy + 12, 4)
    img.put(ox + 15, oy + 15, "s")
    img.rect(ox + 22, oy + 20, 6, 3, "g")
    img.outline(ox + 22, oy + 20, 6, 3, "k")
    img.rect(ox + 10, oy + 26, 5, 6, "G")
    img.rect(ox + 17, oy + 26, 5, 6, "G")


def draw_ladder(img: Img, ox: int, oy: int) -> None:
    img.rect(ox + 8, oy + 1, 4, 31, "k")
    img.rect(ox + 20, oy + 1, 4, 31, "k")
    img.rect(ox + 9, oy + 2, 2, 29, "W")
    img.rect(ox + 21, oy + 2, 2, 29, "W")
    for yy in range(6, 28, 5):
        img.rect(ox + 10, oy + yy, 12, 3, "k")
        img.rect(ox + 11, oy + yy + 1, 10, 1, "h")


def draw_anvil(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 6, 20)
    img.rect(ox + 10, oy + 20, 12, 10, "G")
    img.outline(ox + 10, oy + 20, 12, 10, "k")
    img.rect(ox + 6, oy + 12, 20, 8, "g")
    img.outline(ox + 6, oy + 12, 20, 8, "k")
    img.rect(ox + 20, oy + 14, 8, 5, "g")
    img.outline(ox + 20, oy + 14, 8, 5, "k")
    img.hline(ox + 7, oy + 13, 18, "u")


def draw_workbench(img: Img, ox: int, oy: int) -> None:
    img.rect(ox + 4, oy + 20, 4, 12, "K")
    img.rect(ox + 24, oy + 20, 4, 12, "K")
    img.rect(ox + 3, oy + 12, 26, 10, "w")
    img.outline(ox + 3, oy + 12, 26, 10, "k")
    img.hline(ox + 4, oy + 14, 24, "W")
    img.rect(ox + 6, oy + 6, 5, 5, "G")
    img.outline(ox + 6, oy + 6, 5, 5, "k")
    img.vline(ox + 20, oy + 6, 7, "W")
    img.rect(ox + 18, oy + 4, 6, 4, "g")
    img.outline(ox + 18, oy + 4, 6, 4, "k")
    img.rect(ox + 12, oy + 16, 6, 3, "n")


def draw_hutch_pen(img: Img, ox: int, oy: int) -> None:
    img.rect(ox + 3, oy + 10, 26, 18, "e")
    img.outline(ox + 3, oy + 10, 26, 18, "k")
    img.hline(ox + 5, oy + 16, 14, "E")
    img.hline(ox + 8, oy + 22, 12, "f")
    for px in (3, 11, 19, 27):
        img.rect(ox + px, oy + 6, 3, 24, "k")
        img.rect(ox + px + 1, oy + 7, 1, 22, "W")
    img.rect(ox + 3, oy + 8, 26, 3, "k")
    img.rect(ox + 4, oy + 9, 24, 1, "h")
    img.rect(ox + 3, oy + 27, 26, 4, "k")


def draw_cask(img: Img, ox: int, oy: int) -> None:
    img.rect(ox + 8, oy + 4, 16, 26, "w")
    img.outline(ox + 8, oy + 4, 16, 26, "k")
    img.rect(ox + 7, oy + 8, 18, 3, "K")
    img.rect(ox + 7, oy + 22, 18, 3, "K")
    img.vline(ox + 12, oy + 6, 22, "W")
    img.vline(ox + 20, oy + 6, 22, "W")
    img.rect(ox + 14, oy + 14, 4, 4, "y")
    img.outline(ox + 14, oy + 14, 4, 4, "k")
    img.rect(ox + 8, oy + 28, 16, 4, "M")


# --- animals (32px chibi, feet at cell bottom) -----------------------------


def bird(img: Img, ox: int, oy: int, body: str, head: str, bill: str = "y", comb: str = "z") -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 10, oy + 24, 4, 8, "k")
    img.rect(ox + 17, oy + 24, 4, 8, "k")
    img.rect(ox + 11, oy + 24, 2, 6, "h")
    img.rect(ox + 18, oy + 24, 2, 6, "h")
    img.rect(ox + 8, oy + 14, 16, 12, body)
    img.outline(ox + 8, oy + 14, 16, 12, "k")
    img.rect(ox + 16, oy + 8, 10, 10, head)
    img.outline(ox + 16, oy + 8, 10, 10, "k")
    img.rect(ox + 25, oy + 12, 5, 3, bill)
    img.outline(ox + 25, oy + 12, 5, 3, "k")
    img.rect(ox + 18, oy + 5, 3, 4, comb)
    img.rect(ox + 22, oy + 5, 3, 4, comb)
    eyes(img, ox + 19, oy + 11, 3)
    img.rect(ox + 6, oy + 16, 3, 6, body)
    img.outline(ox + 6, oy + 16, 3, 6, "k")


def quadruped(img: Img, ox: int, oy: int, body: str, head: str | None = None,
              horn: str | None = None, snout: str | None = None, spots: str | None = None) -> None:
    head = head or body
    shadow(img, ox, oy, 6, 20)
    img.rect(ox + 7, oy + 24, 5, 8, "k")
    img.rect(ox + 18, oy + 24, 5, 8, "k")
    img.rect(ox + 8, oy + 24, 3, 6, body)
    img.rect(ox + 19, oy + 24, 3, 6, body)
    img.rect(ox + 6, oy + 14, 18, 12, body)
    img.outline(ox + 6, oy + 14, 18, 12, "k")
    if spots:
        img.rect(ox + 8, oy + 16, 5, 4, spots)
        img.rect(ox + 16, oy + 20, 5, 4, spots)
    img.rect(ox + 12, oy + 6, 12, 11, head)
    img.outline(ox + 12, oy + 6, 12, 11, "k")
    eyes(img, ox + 15, oy + 10, 4)
    if horn:
        img.rect(ox + 13, oy + 2, 3, 5, horn)
        img.rect(ox + 21, oy + 2, 3, 5, horn)
    if snout:
        img.rect(ox + 16, oy + 13, 6, 4, snout)
        img.outline(ox + 16, oy + 13, 6, 4, "k")


def draw_chicken(img: Img, x: int, y: int) -> None:
    bird(img, x, y, "u", "u", "y", "z")


def draw_duck(img: Img, x: int, y: int) -> None:
    bird(img, x, y, "W", "c", "y", "c")
    img.rect(x + 17, y + 10, 6, 2, "E")


def draw_cow(img: Img, x: int, y: int) -> None:
    quadruped(img, x, y, "u", "u", horn="h", spots="k")
    img.rect(x + 13, y + 22, 6, 4, "s")


def draw_goat(img: Img, x: int, y: int) -> None:
    quadruped(img, x, y, "U", "U", horn="h")
    img.rect(x + 22, y + 14, 3, 8, "u")


def draw_brown_chicken(img: Img, x: int, y: int) -> None:
    bird(img, x, y, "W", "W", "y", "z")


def draw_void_chicken(img: Img, x: int, y: int) -> None:
    bird(img, x, y, "k", "v", "n", "v")
    img.put(x + 19, y + 11, "z")


def draw_rabbit(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 8, 14)
    img.rect(ox + 9, oy + 16, 14, 12, "U")
    img.outline(ox + 9, oy + 16, 14, 12, "k")
    img.rect(ox + 14, oy + 8, 10, 10, "U")
    img.outline(ox + 14, oy + 8, 10, 10, "k")
    img.rect(ox + 15, oy + 1, 3, 9, "U")
    img.outline(ox + 15, oy + 1, 3, 9, "k")
    img.rect(ox + 16, oy + 2, 1, 6, "s")
    img.rect(ox + 21, oy + 1, 3, 9, "U")
    img.outline(ox + 21, oy + 1, 3, 9, "k")
    img.rect(ox + 22, oy + 2, 1, 6, "s")
    eyes(img, ox + 17, oy + 12, 4)
    img.put(ox + 19, oy + 15, "s")
    img.rect(ox + 10, oy + 26, 5, 6, "k")
    img.rect(ox + 17, oy + 26, 5, 6, "k")


def draw_sheep(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 6, 18)
    img.rect(ox + 7, oy + 24, 5, 8, "k")
    img.rect(ox + 18, oy + 24, 5, 8, "k")
    for px, py in ((6, 12), (10, 8), (16, 8), (20, 12), (8, 16), (14, 14), (18, 16)):
        img.rect(ox + px, oy + py, 8, 8, "u")
        img.outline(ox + px, oy + py, 8, 8, "k")
    img.rect(ox + 20, oy + 12, 8, 9, "K")
    img.outline(ox + 20, oy + 12, 8, 9, "k")
    eyes(img, ox + 22, oy + 15, 3)


def draw_pig(img: Img, ox: int, oy: int) -> None:
    quadruped(img, ox, oy, "s", "s", snout="S")
    img.put(ox + 18, oy + 15, "k")
    img.put(ox + 20, oy + 15, "k")
    img.rect(ox + 13, oy + 4, 3, 4, "s")
    img.rect(ox + 21, oy + 4, 3, 4, "s")


def draw_dinosaur(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 15, oy + 24, 5, 8, "k")
    img.rect(ox + 10, oy + 16, 14, 12, "c")
    img.outline(ox + 10, oy + 16, 14, 12, "k")
    img.rect(ox + 18, oy + 8, 10, 12, "c")
    img.outline(ox + 18, oy + 8, 10, 12, "k")
    img.rect(ox + 4, oy + 18, 8, 4, "c")
    img.outline(ox + 4, oy + 18, 8, 4, "k")
    for hx, hy in ((12, 10), (16, 6), (20, 4)):
        img.rect(ox + hx, oy + hy, 3, 5, "h")
    eyes(img, ox + 21, oy + 11, 3)
    img.rect(ox + 26, oy + 14, 4, 2, "z")


# --- mobs ------------------------------------------------------------------


def slime(img: Img, ox: int, oy: int, color: str, accent: str, feature: str) -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 8, oy + 18, 16, 10, color)
    img.rect(ox + 10, oy + 12, 12, 8, color)
    img.rect(ox + 12, oy + 8, 8, 6, color)
    img.outline(ox + 8, oy + 18, 16, 10, "k")
    img.outline(ox + 10, oy + 12, 12, 8, "k")
    img.outline(ox + 12, oy + 8, 8, 6, "k")
    img.rect(ox + 11, oy + 19, 10, 7, color)
    img.rect(ox + 12, oy + 13, 8, 6, color)
    eyes(img, ox + 13, oy + 16, 6)
    img.rect(ox + 12, oy + 20, 8, 2, accent)
    if feature == "leaf":
        img.rect(ox + 14, oy + 3, 4, 6, "A")
        img.put(ox + 13, oy + 4, "a")
    elif feature == "bubble":
        img.rect(ox + 20, oy + 6, 4, 4, "f")
        img.outline(ox + 20, oy + 6, 4, 4, "k")
    elif feature == "horn":
        img.rect(ox + 15, oy + 3, 3, 6, "h")
    elif feature == "antenna":
        img.vline(ox + 16, oy + 2, 7, "v")
        img.rect(ox + 14, oy + 1, 4, 3, "s")
    elif feature == "crown":
        img.rect(ox + 12, oy + 4, 8, 4, "y")
        img.put(ox + 12, oy + 3, "y")
        img.put(ox + 16, oy + 2, "y")
        img.put(ox + 19, oy + 3, "y")


def draw_slime_green(img: Img, x: int, y: int) -> None:
    slime(img, x, y, "c", "a", "leaf")


def draw_slime_blue(img: Img, x: int, y: int) -> None:
    slime(img, x, y, "b", "I", "bubble")


def draw_slime_red(img: Img, x: int, y: int) -> None:
    slime(img, x, y, "z", "r", "horn")


def draw_slime_purple(img: Img, x: int, y: int) -> None:
    slime(img, x, y, "v", "s", "antenna")


def draw_slime_yellow(img: Img, x: int, y: int) -> None:
    slime(img, x, y, "h", "y", "crown")


def draw_bat(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 12, 8)
    img.rect(ox + 13, oy + 12, 6, 10, "k")
    img.outline(ox + 13, oy + 12, 6, 10, "k")
    img.rect(ox + 2, oy + 10, 12, 8, "v")
    img.outline(ox + 2, oy + 10, 12, 8, "k")
    img.rect(ox + 18, oy + 10, 12, 8, "v")
    img.outline(ox + 18, oy + 10, 12, 8, "k")
    img.put(ox + 14, oy + 15, "z")
    img.put(ox + 17, oy + 15, "z")
    img.rect(ox + 4, oy + 8, 4, 3, "v")
    img.rect(ox + 24, oy + 8, 4, 3, "v")
    img.rect(ox + 14, oy + 22, 4, 6, "k")


def draw_ghost(img: Img, ox: int, oy: int) -> None:
    img.rect(ox + 10, oy + 6, 12, 8, "f")
    img.outline(ox + 10, oy + 6, 12, 8, "k")
    img.rect(ox + 8, oy + 12, 16, 16, "f")
    img.outline(ox + 8, oy + 12, 16, 16, "k")
    img.rect(ox + 8, oy + 26, 4, 4, "f")
    img.rect(ox + 14, oy + 26, 4, 4, "x")
    img.rect(ox + 18, oy + 26, 4, 4, "f")
    img.rect(ox + 11, oy + 12, 4, 5, "B")
    img.rect(ox + 17, oy + 12, 4, 5, "B")
    img.hline(ox + 13, oy + 20, 6, "n")
    img.rect(ox + 10, oy + 28, 12, 3, "f")


def draw_skeleton(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 10, 12)
    img.rect(ox + 11, oy + 4, 10, 8, "u")
    img.outline(ox + 11, oy + 4, 10, 8, "k")
    img.rect(ox + 13, oy + 6, 2, 3, "k")
    img.rect(ox + 17, oy + 6, 2, 3, "k")
    img.hline(ox + 14, oy + 10, 4, "G")
    img.rect(ox + 14, oy + 12, 4, 12, "u")
    img.outline(ox + 14, oy + 12, 4, 12, "k")
    img.rect(ox + 8, oy + 14, 16, 3, "u")
    img.rect(ox + 11, oy + 24, 3, 8, "u")
    img.rect(ox + 18, oy + 24, 3, 8, "u")
    img.hline(ox + 11, oy + 22, 10, "u")


def draw_mummy(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 10, oy + 4, 12, 24, "U")
    img.outline(ox + 10, oy + 4, 12, 24, "k")
    for yy in range(6, 26, 4):
        img.hline(ox + 11, oy + yy, 10, "u")
    img.rect(ox + 12, oy + 8, 8, 4, "k")
    img.put(ox + 14, oy + 9, "z")
    img.put(ox + 18, oy + 9, "z")
    img.rect(ox + 6, oy + 14, 4, 10, "U")
    img.rect(ox + 22, oy + 14, 4, 10, "U")
    img.rect(ox + 11, oy + 26, 4, 6, "U")
    img.rect(ox + 17, oy + 26, 4, 6, "U")


def draw_dust_sprite(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 10, 12)
    img.rect(ox + 12, oy + 10, 8, 12, "G")
    img.outline(ox + 12, oy + 10, 8, 12, "k")
    for px, py in ((8, 8), (20, 8), (6, 14), (22, 14), (10, 20), (18, 20), (14, 4), (14, 22)):
        img.rect(ox + px, oy + py, 4, 4, "g")
        img.outline(ox + px, oy + py, 4, 4, "k")
    eyes(img, ox + 14, oy + 14, 3)
    img.put(ox + 14, oy + 14, "y")
    img.put(ox + 18, oy + 14, "y")


def draw_serpent(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 6, 14)
    img.rect(ox + 6, oy + 22, 8, 6, "c")
    img.outline(ox + 6, oy + 22, 8, 6, "k")
    img.rect(ox + 10, oy + 16, 8, 8, "c")
    img.outline(ox + 10, oy + 16, 8, 8, "k")
    img.rect(ox + 14, oy + 10, 8, 8, "c")
    img.outline(ox + 14, oy + 10, 8, 8, "k")
    img.rect(ox + 18, oy + 4, 10, 10, "a")
    img.outline(ox + 18, oy + 4, 10, 10, "k")
    eyes(img, ox + 21, oy + 8, 3)
    img.rect(ox + 26, oy + 10, 4, 2, "z")


def draw_dragon(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 10, oy + 24, 4, 8, "k")
    img.rect(ox + 18, oy + 24, 4, 8, "k")
    img.rect(ox + 8, oy + 16, 16, 10, "z")
    img.outline(ox + 8, oy + 16, 16, 10, "k")
    img.rect(ox + 16, oy + 8, 12, 10, "z")
    img.outline(ox + 16, oy + 8, 12, 10, "k")
    img.rect(ox + 18, oy + 2, 3, 7, "h")
    img.rect(ox + 23, oy + 2, 3, 7, "h")
    img.rect(ox + 4, oy + 12, 6, 6, "R")
    img.outline(ox + 4, oy + 12, 6, 6, "k")
    eyes(img, ox + 20, oy + 12, 3)
    img.rect(ox + 26, oy + 14, 5, 3, "y")
    img.outline(ox + 26, oy + 14, 5, 3, "k")


def draw_hutch_critter(img: Img, ox: int, oy: int) -> None:
    shadow(img, ox, oy, 8, 16)
    img.rect(ox + 10, oy + 14, 12, 12, "r")
    img.outline(ox + 10, oy + 14, 12, 12, "k")
    img.rect(ox + 12, oy + 8, 8, 8, "z")
    img.outline(ox + 12, oy + 8, 8, 8, "k")
    img.rect(ox + 4, oy + 14, 7, 6, "r")
    img.outline(ox + 4, oy + 14, 7, 6, "k")
    img.rect(ox + 21, oy + 14, 7, 6, "r")
    img.outline(ox + 21, oy + 14, 7, 6, "k")
    eyes(img, ox + 14, oy + 11, 4)
    img.rect(ox + 11, oy + 24, 4, 8, "k")
    img.rect(ox + 18, oy + 24, 4, 8, "k")
    img.rect(ox + 13, oy + 4, 3, 5, "h")
    img.rect(ox + 17, oy + 4, 3, 5, "h")


# --- machines (opaque grass/dirt feet) -------------------------------------


def draw_keg(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy, wood=True)
    img.rect(ox + 8, oy + 4, 16, 24, "w")
    img.outline(ox + 8, oy + 4, 16, 24, "k")
    img.rect(ox + 7, oy + 8, 18, 3, "K")
    img.rect(ox + 7, oy + 20, 18, 3, "K")
    img.vline(ox + 12, oy + 6, 20, "W")
    img.vline(ox + 20, oy + 6, 20, "W")
    img.rect(ox + 22, oy + 14, 5, 3, "k")
    img.rect(ox + 24, oy + 16, 3, 5, "W")
    img.put(ox + 25, oy + 20, "e")


def draw_jar(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy)
    img.rect(ox + 11, oy + 3, 10, 4, "h")
    img.outline(ox + 11, oy + 3, 10, 4, "k")
    img.rect(ox + 8, oy + 7, 16, 21, "u")
    img.outline(ox + 8, oy + 7, 16, 21, "k")
    img.rect(ox + 10, oy + 12, 12, 6, "n")
    img.rect(ox + 11, oy + 13, 10, 2, "I")
    img.rect(ox + 12, oy + 20, 8, 4, "r")


def draw_hive(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy)
    img.rect(ox + 6, oy + 10, 20, 18, "w")
    img.outline(ox + 6, oy + 10, 20, 18, "k")
    img.rect(ox + 8, oy + 12, 16, 4, "h")
    img.rect(ox + 8, oy + 18, 16, 4, "H")
    img.rect(ox + 12, oy + 18, 8, 6, "k")
    img.rect(ox + 13, oy + 20, 6, 2, "y")
    roof(img, ox + 4, oy + 3, 24, 8, "R", "r")
    img.rect(ox + 3, oy + 16, 3, 3, "y")
    img.rect(ox + 26, oy + 14, 3, 3, "y")


def draw_tapper(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy, wood=True)
    img.rect(ox + 11, oy + 2, 10, 24, "w")
    img.outline(ox + 11, oy + 2, 10, 24, "k")
    img.vline(ox + 16, oy + 4, 20, "W")
    img.rect(ox + 18, oy + 12, 8, 3, "G")
    img.rect(ox + 22, oy + 14, 3, 4, "g")
    img.rect(ox + 18, oy + 18, 10, 8, "B")
    img.outline(ox + 18, oy + 18, 10, 8, "k")
    img.rect(ox + 20, oy + 20, 6, 3, "e")
    img.put(ox + 23, oy + 16, "y")


def draw_mushroom_box(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy, wood=True)
    img.rect(ox + 4, oy + 16, 24, 12, "w")
    img.outline(ox + 4, oy + 16, 24, 12, "k")
    img.hline(ox + 5, oy + 20, 22, "K")
    for mx, my, cap in ((7, 8, "z"), (14, 5, "u"), (21, 9, "v")):
        img.rect(ox + mx + 2, oy + my + 4, 3, 8, "U")
        img.rect(ox + mx, oy + my + 2, 7, 4, cap)
        img.outline(ox + mx, oy + my + 2, 7, 4, "k")


def draw_recycle(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy)
    img.rect(ox + 6, oy + 6, 20, 22, "B")
    img.outline(ox + 6, oy + 6, 20, 22, "k")
    img.rect(ox + 8, oy + 8, 16, 5, "G")
    img.rect(ox + 9, oy + 16, 14, 9, "e")
    img.outline(ox + 9, oy + 16, 14, 9, "k")
    img.put(ox + 12, oy + 20, "f")
    img.put(ox + 16, oy + 18, "f")
    img.put(ox + 18, oy + 22, "f")
    img.rect(ox + 10, oy + 9, 4, 3, "a")
    img.rect(ox + 18, oy + 9, 4, 3, "y")
    img.rect(ox + 8, oy + 26, 4, 2, "k")
    img.rect(ox + 20, oy + 26, 4, 2, "k")


def draw_incubator(img: Img, ox: int, oy: int) -> None:
    plant_feet(img, ox, oy, wood=True)
    img.rect(ox + 4, oy + 12, 24, 16, "w")
    img.outline(ox + 4, oy + 12, 24, 16, "k")
    img.rect(ox + 7, oy + 15, 18, 10, "h")
    img.outline(ox + 7, oy + 15, 18, 10, "k")
    img.rect(ox + 12, oy + 16, 8, 8, "u")
    img.outline(ox + 12, oy + 16, 8, 8, "k")
    img.put(ox + 15, oy + 19, "s")
    img.rect(ox + 15, oy + 4, 3, 8, "k")
    img.rect(ox + 11, oy + 3, 11, 5, "r")
    img.outline(ox + 11, oy + 3, 11, 5, "k")
    img.rect(ox + 13, oy + 7, 7, 2, "y")


DRAWERS = (
    draw_coop, draw_barn, draw_hutch, draw_greenhouse, draw_smithy, draw_fruit_tree, draw_horse, draw_scarecrow,
    draw_fish_pond, draw_travel_cart, draw_pet, draw_ladder, draw_anvil, draw_workbench, draw_hutch_pen, draw_cask,
    draw_chicken, draw_duck, draw_cow, draw_goat, draw_brown_chicken, draw_void_chicken, draw_rabbit, draw_sheep,
    draw_pig, draw_dinosaur, draw_slime_green, draw_slime_blue, draw_slime_red, draw_slime_purple, draw_slime_yellow,
    draw_bat, draw_ghost, draw_skeleton, draw_mummy, draw_dust_sprite, draw_serpent, draw_dragon, draw_hutch_critter,
    draw_keg, draw_jar, draw_hive, draw_tapper, draw_mushroom_box, draw_recycle, draw_incubator,
)


def main() -> None:
    if len(SLOT_NAMES) != len(DRAWERS):
        raise ValueError("slot-name and drawer counts differ")
    img = Img(COLS * CELL, ROWS * CELL)
    for slot, draw in enumerate(DRAWERS):
        x, y = xy(slot)
        draw(img, x, y)
    img.save("world_objects.png")
    print(f"wrote {OUT} ({img.w}x{img.h}, {len(DRAWERS)} populated slots)")


if __name__ == "__main__":
    main()
