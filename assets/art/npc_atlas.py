"""Build the 28-NPC portion of the runtime actor atlas.

The generated source sheet currently contains twelve detailed stills.  The
runtime has twenty-eight NPC ids, so this module fills the remaining slots
with deterministic, role-specific variants that retain the source art's
silhouette and palette.  It is deliberately independent of the image API so
asset rebuilds remain reproducible offline.
"""
from __future__ import annotations

from PIL import Image, ImageDraw


CELL = 32
NPC_COUNT = 28
NPC_COLS = 8
NPC_ROWS = 4

# Base still and a restrained clothing tint for NPC ids 12..27.  The first
# twelve source characters are kept untouched; these entries add visual cues
# for the newer roles without introducing a second art style.
_VARIANTS = (
    (1, (214, 226, 222), "doctor"),       # Mei
    (2, (188, 206, 232), "book"),         # Yun
    (0, (132, 144, 154), "miner"),        # Shan
    (5, (168, 202, 112), "farmer"),       # He
    (3, (184, 132, 82), "plank"),         # Tao
    (6, (142, 74, 70), "guard"),          # Jun
    (7, (142, 96, 176), "wizard"),        # Xian
    (2, (92, 154, 150), "clerk"),         # JojaClerk / 潮贸店员
    (9, (190, 148, 76), "basket"),        # Cart
    (6, (226, 184, 122), "kid"),           # Kid
    (3, (106, 102, 108), "smith"),        # SmithNpc
    (1, (190, 130, 82), "tray"),          # Inn
    (10, (90, 158, 190), "diver"),        # Diver
    (8, (72, 156, 116), "parrot"),        # Parrot
    (4, (194, 154, 104), "granny"),       # GrannyShop
    (11, (76, 82, 126), "lamp"),          # QQ
)

_INK = (42, 28, 20, 255)
_WHITE = (232, 224, 202, 255)
_BLUE = (56, 122, 172, 255)
_DARK_BLUE = (34, 62, 96, 255)
_WOOD = (132, 82, 44, 255)
_GOLD = (222, 170, 62, 255)
_GREEN = (74, 142, 76, 255)
_PURPLE = (126, 76, 158, 255)
_RED = (184, 64, 60, 255)


def _alpha_count(im: Image.Image) -> int:
    return sum(1 for px in im.convert("RGBA").getdata() if px[3] >= 16)


def _source_cells(sheet: Image.Image) -> list[Image.Image]:
    """Extract non-empty 32px cells from a still atlas."""
    sheet = sheet.convert("RGBA")
    cols = max(1, sheet.width // CELL)
    rows = max(1, sheet.height // CELL)
    out: list[Image.Image] = []
    for row in range(rows):
        for col in range(cols):
            cell = sheet.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL))
            if _alpha_count(cell) >= 40:
                out.append(cell)
    return out


def _tint_clothes(im: Image.Image, tint: tuple[int, int, int]) -> Image.Image:
    """Blend mid-tone clothing pixels toward a role tint, preserving faces/ink."""
    src = im.convert("RGBA")
    pix = src.load()
    tr, tg, tb = tint
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = pix[x, y]
            if a < 16:
                continue
            mx, mn = max(r, g, b), min(r, g, b)
            # Keep outlines, hair, skin and bright highlights stable.  Most
            # jacket/trouser pixels fall in this mid-tone band.
            warm_skin = r > g + 22 and r > b + 18 and g < 205
            if mx < 58 or warm_skin or mn > 224:
                continue
            blend = 0.24 if mx < 150 else 0.18
            pix[x, y] = (
                int(r * (1.0 - blend) + tr * blend),
                int(g * (1.0 - blend) + tg * blend),
                int(b * (1.0 - blend) + tb * blend),
                a,
            )
    return src


def _draw_accessory(im: Image.Image, kind: str) -> Image.Image:
    """Add a small, crisp role prop to a 32x32 still."""
    out = im.copy().convert("RGBA")
    d = ImageDraw.Draw(out)

    if kind == "doctor":
        d.rectangle((10, 14, 21, 23), fill=_WHITE)
        d.rectangle((14, 16, 17, 21), fill=_BLUE)
        d.rectangle((12, 18, 19, 19), fill=_BLUE)
        d.line((21, 18, 25, 22), fill=_RED, width=1)
    elif kind == "book":
        d.rectangle((22, 16, 27, 23), fill=_INK)
        d.rectangle((23, 16, 26, 22), fill=(58, 112, 172, 255))
        d.line((24, 17, 24, 21), fill=_WHITE, width=1)
    elif kind == "miner":
        d.rectangle((10, 3, 21, 6), fill=(82, 88, 96, 255))
        d.rectangle((13, 2, 19, 3), fill=_INK)
        d.rectangle((16, 2, 18, 4), fill=_GOLD)
        d.rectangle((24, 18, 27, 23), fill=(84, 88, 96, 255))
    elif kind == "farmer":
        d.rectangle((3, 17, 8, 25), fill=_GREEN)
        d.line((4, 18, 4, 25), fill=(164, 194, 94, 255), width=1)
        d.line((6, 18, 7, 25), fill=(164, 194, 94, 255), width=1)
    elif kind == "plank":
        d.rectangle((23, 11, 28, 25), fill=_INK)
        d.rectangle((24, 12, 27, 24), fill=_WOOD)
        d.line((25, 13, 25, 23), fill=(190, 132, 76, 255), width=1)
    elif kind == "guard":
        d.rectangle((11, 14, 21, 22), fill=(136, 56, 64, 255))
        d.rectangle((24, 4, 25, 27), fill=_WOOD)
        d.rectangle((23, 4, 27, 6), fill=_GOLD)
    elif kind == "wizard":
        d.polygon(((10, 8), (16, 1), (22, 8)), fill=_PURPLE)
        d.rectangle((9, 8, 23, 10), fill=_INK)
        d.rectangle((11, 14, 21, 24), fill=_PURPLE)
        d.rectangle((22, 18, 25, 25), fill=(84, 54, 116, 255))
        d.rectangle((23, 16, 24, 18), fill=_GOLD)
    elif kind == "clerk":
        d.rectangle((12, 15, 20, 23), fill=(66, 142, 138, 255))
        d.rectangle((13, 16, 19, 17), fill=_WHITE)
        d.rectangle((22, 17, 27, 23), fill=_INK)
        d.rectangle((23, 18, 26, 22), fill=_WHITE)
    elif kind == "basket":
        d.rectangle((22, 18, 29, 24), fill=_INK)
        d.rectangle((23, 19, 28, 23), fill=(192, 138, 72, 255))
        d.arc((22, 14, 29, 22), 180, 360, fill=_WOOD, width=1)
    elif kind == "kid":
        # A compact body makes the child read smaller than adult NPCs.
        bbox = out.getbbox()
        if bbox:
            cropped = out.crop(bbox)
            scale = 0.78
            small = cropped.resize((max(1, int(cropped.width * scale)), max(1, int(cropped.height * scale))), Image.Resampling.NEAREST)
            out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            out.paste(small, ((CELL - small.width) // 2, CELL - small.height), small)
            d = ImageDraw.Draw(out)
        d.rectangle((22, 18, 25, 22), fill=_RED)
    elif kind == "smith":
        d.rectangle((11, 15, 21, 24), fill=(74, 70, 68, 255))
        d.rectangle((23, 12, 25, 24), fill=_WOOD)
        d.rectangle((21, 11, 27, 14), fill=(106, 108, 116, 255))
        d.rectangle((22, 12, 26, 13), fill=(168, 168, 160, 255))
    elif kind == "tray":
        d.rectangle((22, 17, 29, 20), fill=_WOOD)
        d.rectangle((23, 16, 25, 18), fill=(228, 184, 88, 255))
        d.rectangle((26, 16, 28, 18), fill=_RED)
    elif kind == "diver":
        d.rectangle((10, 4, 21, 8), fill=_DARK_BLUE)
        d.rectangle((12, 6, 19, 9), fill=(72, 162, 192, 255))
        d.rectangle((13, 7, 15, 8), fill=_INK)
        d.rectangle((18, 7, 20, 8), fill=_INK)
        d.rectangle((22, 13, 25, 25), fill=(56, 122, 154, 255))
    elif kind == "parrot":
        # Replace the copied human prop with a compact, readable island bird.
        out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        d = ImageDraw.Draw(out)
        d.polygon(((7, 15), (15, 9), (25, 13), (22, 22), (12, 24)), fill=_INK)
        d.polygon(((9, 15), (16, 11), (22, 14), (19, 21), (12, 22)), fill=(54, 156, 110, 255))
        d.polygon(((16, 11), (22, 14), (20, 18), (15, 16)), fill=(228, 70, 58, 255))
        d.rectangle((22, 13, 26, 16), fill=_GOLD)
        d.rectangle((11, 13, 12, 14), fill=_WHITE)
        d.point((11, 13), fill=_INK)
        d.line((12, 23, 11, 27), fill=_GOLD, width=1)
        d.line((18, 22, 19, 27), fill=_GOLD, width=1)
    elif kind == "granny":
        d.rectangle((20, 3, 24, 8), fill=(212, 212, 196, 255))
        d.rectangle((22, 4, 26, 7), fill=(180, 180, 174, 255))
        d.rectangle((22, 18, 29, 25), fill=(180, 122, 72, 255))
        d.arc((21, 14, 30, 24), 180, 360, fill=_WOOD, width=1)
    elif kind == "lamp":
        # 雾灯人 must read as a person, even when the recycled source silhouette
        # is an animal or prop. Build a compact hooded keeper around the lamp.
        out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        d = ImageDraw.Draw(out)
        d.rectangle((10, 27, 22, 28), fill=(40, 34, 44, 180))
        d.rectangle((11, 22, 15, 27), fill=_DARK_BLUE)
        d.rectangle((18, 22, 22, 27), fill=_DARK_BLUE)
        d.rectangle((10, 27, 15, 29), fill=_INK)
        d.rectangle((18, 27, 23, 29), fill=_INK)
        d.polygon(((10, 12), (22, 12), (25, 24), (7, 24)), fill=(58, 62, 94, 255))
        d.line((10, 13, 8, 22), fill=_INK, width=2)
        d.line((22, 13, 24, 22), fill=_INK, width=2)
        d.rectangle((12, 7, 20, 14), fill=(210, 158, 116, 255))
        d.rectangle((11, 6, 21, 9), fill=_INK)
        d.polygon(((9, 7), (13, 2), (20, 2), (23, 7)), fill=(50, 54, 82, 255))
        d.rectangle((9, 7, 23, 9), fill=_INK)
        d.point((14, 10), fill=_INK)
        d.point((19, 10), fill=_INK)
        d.line((10, 14, 21, 17), fill=(96, 166, 174, 255), width=2)
        d.line((12, 17, 20, 23), fill=(76, 82, 126, 255), width=1)
        d.rectangle((25, 8, 26, 26), fill=_WOOD)
        d.rectangle((22, 8, 29, 14), fill=_INK)
        d.rectangle((23, 9, 28, 13), fill=(164, 112, 48, 255))
        d.rectangle((24, 10, 27, 12), fill=_GOLD)
        d.point((25, 10), fill=_WHITE)
    return out


def _variant(source: Image.Image, tint: tuple[int, int, int], kind: str) -> Image.Image:
    return _draw_accessory(_tint_clothes(source, tint), kind)


def expand_npc_sheet(source: Image.Image, count: int = NPC_COUNT) -> Image.Image:
    """Return a 256x128 sheet (rows 0..3) containing ``count`` stills."""
    cells = _source_cells(source)
    if not cells:
        raise ValueError("NPC source sheet has no visible cells")
    out = Image.new("RGBA", (NPC_COLS * CELL, NPC_ROWS * CELL), (0, 0, 0, 0))
    # Keep all source characters in their original order first.
    for i in range(min(count, len(cells))):
        out.paste(cells[i], ((i % NPC_COLS) * CELL, (i // NPC_COLS) * CELL), cells[i])
    for i in range(len(cells), min(count, NPC_COUNT)):
        base, tint, kind = _VARIANTS[(i - len(cells)) % len(_VARIANTS)]
        # If a future source sheet has fewer than twelve cells, wrap safely.
        src = cells[base % len(cells)]
        sprite = _variant(src, tint, kind)
        out.paste(sprite, ((i % NPC_COLS) * CELL, (i // NPC_COLS) * CELL), sprite)
    return out


def npc_slot_alpha(source: Image.Image, count: int = NPC_COUNT) -> list[int]:
    """Return alpha coverage for each canonical NPC slot (useful in checks)."""
    sheet = expand_npc_sheet(source, count)
    return [
        _alpha_count(sheet.crop(((i % NPC_COLS) * CELL, (i // NPC_COLS) * CELL,
                                 (i % NPC_COLS + 1) * CELL, (i // NPC_COLS + 1) * CELL)))
        for i in range(count)
    ]


__all__ = ["CELL", "NPC_COUNT", "NPC_COLS", "NPC_ROWS", "expand_npc_sheet", "npc_slot_alpha"]
