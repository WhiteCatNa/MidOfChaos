#!/usr/bin/env python3
"""Generate atlases via MX image API. Key from env MX_API_KEY only — never commit it.

Re-slice existing raw sheets (no API):

    python3 assets/art/gen_mx.py --slice
"""
from __future__ import annotations

import base64
import io
import json
import os
import sys
import urllib.error
import urllib.request
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

from npc_atlas import CELL as NPC_CELL
from npc_atlas import NPC_COUNT, expand_npc_sheet

ROOT = Path(__file__).resolve().parent
GEN = ROOT / "gen"
API = os.environ.get("MX_API_BASE", "https://mxzzz.xyz/v1")
MODEL = os.environ.get("MX_IMAGE_MODEL", "gpt-image-2")

PALETTE = (
    "Shared 16-color village palette, must match existing tiles/actors: "
    "lime grass #84A72A, dark grass #426821, flower white #F4F0D8, dirt path #A38A3C, "
    "wet mud #6B5125, dry earth #967031, beige sand #DEBB78, reef grey #857764, "
    "deep water #035458, shallow teal #4E9275, oyster plaster #E8D4B8, wood #604020, "
    "red clay roof #B84438, indigo jacket #2F5A8A, straw hat #C8A44A, outline #2A1C14. "
)

CONSTRAINTS = (
    "Refined anime-influenced pixel art — clean 1px #2A1C14 outlines, controlled cel-shading "
    "with 2–3 tones per surface, subtle interior dithering OK but NO blur, NO photorealism, "
    "NO chunky 8-bit blocks, NO muddy low-res smear. High pixel density in each cell so detail "
    "survives downscale to 16px tiles / 32px characters. "
    "NO isometric 2:1 diamond tiles, NO 45-degree cube houses, NO text, NO numbers, NO labels, "
    "NO watermark, NO UI chrome. Pure black #000000 gutters and unused space. "
    "Eastward / Octopath mini-sprite polish crossed with Stardew Valley GBA warmth. "
)

PROMPTS = {
    "terrain": (
        "1024x1024 pixel-art TILE spritesheet. Strict 8 columns by 8 rows of equal cells (128px each) "
        "with 4px black gutters. Orthographic TRUE TOP-DOWN (like a 16x16 RPG Maker Autotile), "
        "seamless fill textures, not objects. Row 0 empty black. "
        + PALETTE + CONSTRAINTS +
        "Row 1 cells L→R: lime grass with 3 tiny flowers; darker thick grass; grass+white daisies; "
        "worn dirt path with grass edges; wet dark mud; cracked dry earth; beige sand with 2 shell specks; grey cobble. "
        "Row 2: extra marsh grass; teal wet grass; another grass clump; sandy dirt; brown path; wet sand; olive scrub; moss. "
        "Row 3: deep teal seawater with 2 sparkles; turquoise shallow water; foam where water meets sand; "
        "flat stone dike TOP (horizontal slabs); stone dike FACE (vertical blocks); wood pier planks; "
        "small round leafy bush on grass; cluster of green reeds. "
        "Row 4: daisy meadow; wet sand with ripple; pebble scatter; long hill grass; dry tilled furrows; "
        "wet dark tilled furrows; indoor horizontal wood floorboards; oyster-plaster interior wall with wood wainscot. "
        "Row 5: crop sprout on soil; mid green stalks; tall ripe gold grain; sandy stones; swamp grass; "
        "river cobbles; weeds on dirt; small pine on grass. "
        "Row 6: extra sand; extra wet sand; extra cobble; extra path; water-grass blend; extra wall; extra floor; extra reed. "
        "Row 7 empty black. Every ground cell must be a FULL opaque square, no sky holes."
    ),
    "buildings": (
        "1024x1024 pixel-art HOUSE spritesheet for a Fujian fishing village. "
        "Strict 4 columns × 2 rows, equal cells 256×512, 8px black gutters. "
        "Camera: Harvest Moon GBA / Stardew HOUSE camera — south wall faces the viewer, roof is a trapezoid "
        "SITTING ON TOP of the front wall. You see the front eave and two roof slopes. "
        "NOT isometric, NOT 2:1 diamond, NOT 45-degree cube, NOT SimCity iso. "
        "A 16px chibi villager should be able to stand at the door; houses are about 3 tiles wide. "
        "Feet of each building sit on the BOTTOM of its cell; leftover space is pure black. "
        "CRITICAL: NO grass strip, NO sand strip, NO dirt platform under the house — transparent/black footing only; "
        "the game places buildings on map tiles. Walls meet the bottom edge of the sprite. "
        + PALETTE + CONSTRAINTS +
        "Row 0 L→R: "
        "(0) one-story fishmonger: oyster plaster, red clay tile roof, dark-blue cloth awning over a wood counter "
        "with two fish, brown south door, one barrel left of the door. "
        "(1) grandmother cottage: small one-story, chimney on the right roof slope, climbing vine on left wall, "
        "low wood fence in front, single brown door. "
        "(2) two-story restaurant: second-floor balcony with TWO red paper lanterns, ground-floor open shopfront, "
        "one table and two stools outside. "
        "(3) boatyard: open timber frame, red tiled roof, wooden boat hull on stocks inside, ladder and planks at right. "
        "Row 1 L→R: "
        "(0) scholar house: two-story, more dark-wood lattice windows, stone steps, two potted trees by the door. "
        "(1) thatched hut: white plaster, thick brown THATCH roof (not red tiles), ceramic jars and a fishing net on the wall. "
        "(2) lighthouse: tall cylinder with wide HORIZONTAL red-and-white stripes, grey rock base, small red-roof "
        "entrance hut at the foot, glass lantern room and red dome on top; tower uses most of the cell height; still south-facing, not iso. "
        "(3) leave this cell empty black."
    ),
    "actors": (
        "1024x1024 pixel-art CHARACTER spritesheet. Strict 8×4 grid, 128×256 cells, black gutters. "
        "Chibi dolls 32px tall in-game (draw them large in each cell, feet on the bottom). "
        "TRUE south/east/west/north facings like Stardew, NOT isometric. "
        + PALETTE + CONSTRAINTS +
        "Row 0 — PLAYER fisher, messy black hair, straw conical hat, indigo jacket, dark trousers, brown boots. "
        "Eight frames L→R: walk-down A, walk-down B, walk-left A, walk-left B, walk-right A, walk-right B, walk-up A, walk-up B. "
        "Same outfit every frame. "
        "Row 1 NPCs L→R: elderly fisherman with white beard + rod; woman red bandana + red apron; student with book and satchel; "
        "carpenter white headband carrying a plank; grandmother grey bun purple robe; farmer with sickle and greens; "
        "young man no hat blue jacket; teacher glasses and dark robe. "
        "Row 2: village mayor ornate hat + fan; painter beret + palette; lighthouse keeper sailor cap + lantern; "
        "dock worker head wrap + rope. Remaining cells empty black. "
        "Row 3 empty black."
    ),
    "props": (
        "1024x1024 pixel-art PROP spritesheet. Strict 8 columns × 6 rows of equal cells (~128px), 4px black gutters. "
        "Each cell ONE object, feet on the bottom, black elsewhere. Same camera as the houses: south-facing 3/4 for furniture, "
        "true top-down for floor items (rocks, clams, crate). 16px game icons, chunky readable silhouettes. "
        + PALETTE + CONSTRAINTS +
        "Row 0 L→R: grey coastal rock; flipped darker rock; three blue air bubbles; empty clam shell; clam with white pearl; "
        "wood oyster rack with hanging shells; bright green seaweed tuft; brown driftwood. "
        "Row 1: corked glass bottle; small top-down rowboat; swallow in flight; red paper lantern with gold tassel; "
        "purple coastal flower; square wood crate (shipping bin); round wicker basket; iron lamp post with orange glow. "
        "Row 2 FURNITURE (must match houses, south-facing): yellow sun disk; yellow crescent moon; white cloud A; white cloud B; "
        "brown wood door with iron hinges (south face); bed with wood frame + blue blanket + white pillow seen from above-south; "
        "brick stove with a pot and small fire; low wood table with a blue book. "
        "Row 3: closed wood chest; village notice board with papers; blue-white striped awning; market stall with jars; "
        "leafy round tree; dark grass tuft; white daisies; wood barrel. "
        "Row 4: brown seed sack; wood chair; shelf of jars; shop counter (south face, wood top); leafy crop; ripe gold wheat; "
        "round green bush; tall reeds. "
        "Row 5: low wood picket fence; stone well with roof and bucket; open empty chest; torch with orange flame; "
        "red festival banner; yellow-red triangular flag; silver fish; tan conch shell."
    ),
}

# Ground tiles must stay opaque. Overlay sprites keep flood-fill alpha.
SPRITE_TILES = {16, 17, 18, 32, 33, 34, 35, 39, 40}  # bush reed flower crops weed tree

# dest tile id -> (row, col) in the 8x8 raw sheet (row 0 and 7 are empty padding).
TERRAIN_MAP = {
    0: (1, 0), 1: (1, 1), 2: (1, 2), 3: (1, 3), 4: (1, 5), 5: (1, 4), 6: (1, 6), 7: (1, 7),
    8: (3, 0), 9: (3, 0), 10: (3, 1), 11: (3, 1), 12: (3, 2), 13: (3, 3), 14: (3, 4), 15: (3, 5),
    16: (3, 6), 17: (3, 7), 18: (4, 0), 19: (4, 1), 20: (4, 2), 21: (4, 3), 22: (2, 0), 23: (2, 2),
    24: (1, 3), 25: (4, 4), 26: (4, 5), 27: (4, 6), 28: (4, 6), 29: (4, 7), 30: (4, 7), 31: (4, 6),
    32: (5, 0), 33: (5, 1), 34: (5, 2), 35: (5, 3), 36: (6, 3), 37: (6, 4), 38: (6, 5), 39: (6, 6),
    40: (6, 7),
}


def generate(prompt: str) -> Image.Image:
    import time

    import requests

    key = os.environ.get("MX_API_KEY") or os.environ.get("MX_KEY")
    if not key:
        sys.exit("set MX_API_KEY")
    models = [MODEL]
    for alt in ("gpt-image-2", "gpt-image-2-兜底组"):
        if alt not in models:
            models.append(alt)
    url = API.rstrip("/") + "/images/generations"
    headers = {
        "Authorization": f"Bearer {key}",
        "Content-Type": "application/json",
        # Cloudflare blocks bare urllib User-Agent with 1010; browser UA works.
        "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36",
    }
    last_err = ""
    payload = None
    for attempt in range(8):
        model = models[min(attempt // 2, len(models) - 1)]
        body = {"model": model, "prompt": prompt, "n": 1, "size": "1024x1024"}
        try:
            r = requests.post(url, headers=headers, json=body, timeout=240)
            if r.status_code != 200:
                last_err = f"HTTP {r.status_code}: {r.text[:500]}"
                print(f"  retry {attempt + 1}/8 [{model}]: {last_err[:160]}", flush=True)
                time.sleep(5 + attempt * 5)
                continue
            payload = r.json()
            if model != MODEL:
                print(f"  used fallback model {model}", flush=True)
            break
        except requests.RequestException as e:
            last_err = str(e)
            print(f"  retry {attempt + 1}/8 [{model}]: {last_err}", flush=True)
            time.sleep(5 + attempt * 5)
    if payload is None:
        sys.exit(last_err)
    item = payload["data"][0]
    if item.get("b64_json"):
        raw = base64.b64decode(item["b64_json"])
    elif item.get("url"):
        rr = requests.get(item["url"], headers={"User-Agent": headers["User-Agent"]}, timeout=90)
        rr.raise_for_status()
        raw = rr.content
    else:
        sys.exit(f"no image in {payload.keys()}")
    return Image.open(io.BytesIO(raw)).convert("RGBA")


def strip_ground_footing(im: Image.Image) -> Image.Image:
    """Remove green/sand footing strips under buildings so they sit on map tiles."""
    a = np.array(im.convert("RGBA"))
    h, w = a.shape[:2]
    if h < 6 or w < 6:
        return im
    rgb = a[..., :3].astype(np.int16)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    opaque = a[..., 3] >= 16
    # lime/dark grass or beige sand footing under the façade
    grass = opaque & (g > r + 18) & (g > b + 10) & (g > 70)
    sand = opaque & (r > 160) & (g > 130) & (b < 140) & (r > b + 30) & ((r - g) < 55)
    footing = grass | sand
    # Only erase contiguous footing connected to the bottom edge of the sprite.
    reach = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if footing[h - 1, x]:
            reach[h - 1, x] = True
            q.append((h - 1, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < h and 0 <= nx < w and footing[ny, nx] and not reach[ny, nx]:
                # Don't climb more than ~28% of the cell — keep vines/bushes.
                if ny < int(h * 0.72):
                    continue
                reach[ny, nx] = True
                q.append((ny, nx))
    a[reach, 3] = 0
    return Image.fromarray(a)

def flood_bg(im: Image.Image, thresh: int = 36) -> Image.Image:
    """Make near-black pixels connected to the border transparent. Interior dark stays.

    Already-transparent pixels are traversable so a white gutter does not trap
    a black card inside each cell. thresh=36 catches GPT sheets that use
    charcoal (≈26,27,26) gutters instead of pure #000.
    """
    a = np.array(im.convert("RGBA"))
    h, w = a.shape[:2]
    dark = a[..., :3].max(axis=2) <= thresh
    hole = a[..., 3] < 16
    walk = dark | hole
    reach = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    def seed(y: int, x: int) -> None:
        if walk[y, x] and not reach[y, x]:
            reach[y, x] = True
            q.append((y, x))

    for x in range(w):
        seed(0, x)
        seed(h - 1, x)
    for y in range(h):
        seed(y, 0)
        seed(y, w - 1)
    while q:
        y, x = q.popleft()
        if y > 0:
            seed(y - 1, x)
        if y + 1 < h:
            seed(y + 1, x)
        if x > 0:
            seed(y, x - 1)
        if x + 1 < w:
            seed(y, x + 1)
    a[reach & dark, 3] = 0
    return Image.fromarray(a)


def strip_card(im: Image.Image) -> Image.Image:
    """Drop black / white / flat-gray cards behind a sprite. Keep dyed pixels."""
    a = np.array(im.convert("RGBA"))
    h, w = a.shape[:2]
    if h < 4 or w < 4:
        return im
    rgb = a[..., :3].astype(np.int16)
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    chroma = mx - mn
    opaque = a[..., 3] >= 16
    black = mx <= 30
    white = (mn >= 200) & (chroma <= 40)
    gray = (chroma <= 16) & (mx >= 90)
    backdrop = opaque & (black | white | gray)
    walk = backdrop | ~opaque
    reach = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    def seed(y: int, x: int) -> None:
        if walk[y, x] and not reach[y, x]:
            reach[y, x] = True
            q.append((y, x))

    for x in range(w):
        seed(0, x)
        seed(h - 1, x)
    for y in range(h):
        seed(y, 0)
        seed(y, w - 1)
    while q:
        y, x = q.popleft()
        if y > 0:
            seed(y - 1, x)
        if y + 1 < h:
            seed(y + 1, x)
        if x > 0:
            seed(y, x - 1)
        if x + 1 < w:
            seed(y, x + 1)
    a[reach & backdrop, 3] = 0
    return Image.fromarray(a)


def tight_crop(im: Image.Image) -> Image.Image:
    arr = np.array(im.convert("RGBA"))
    bb = content_bbox(arr, pad=0)
    if bb is None:
        return im
    return im.crop(bb)


def _opaque_mask(cell: np.ndarray) -> np.ndarray:
    return cell[..., 3] >= 16


def content_bbox(cell: np.ndarray, pad: int = 1) -> tuple[int, int, int, int] | None:
    m = _opaque_mask(cell)
    if not m.any():
        return None
    ys, xs = np.where(m)
    h, w = m.shape
    y0 = max(0, int(ys.min()) - pad)
    x0 = max(0, int(xs.min()) - pad)
    y1 = min(h, int(ys.max()) + 1 + pad)
    x1 = min(w, int(xs.max()) + 1 + pad)
    return x0, y0, x1, y1


def block_downscale(im: Image.Image, blocks: int) -> Image.Image:
    """Average high-res cells into runtime pixels (keeps color clusters, not blurry)."""
    arr = np.array(im.convert("RGBA"))
    h, w = arr.shape[:2]
    if w < blocks or h < blocks:
        return im.resize((blocks, blocks), Image.NEAREST)
    bs_x = max(1, w // blocks)
    bs_y = max(1, h // blocks)
    out = np.zeros((blocks, blocks, 4), dtype=np.float64)
    counts = np.zeros((blocks, blocks), dtype=np.int32)
    for by in range(blocks):
        for bx in range(blocks):
            y0, y1 = by * bs_y, min(h, (by + 1) * bs_y)
            x0, x1 = bx * bs_x, min(w, (bx + 1) * bs_x)
            block = arr[y0:y1, x0:x1]
            opaque = block[block[..., 3] >= 128]
            if opaque.size == 0:
                continue
            out[by, bx, :3] = opaque[:, :3].mean(axis=0)
            out[by, bx, 3] = 255
            counts[by, bx] = opaque.shape[0]
    result = np.zeros((blocks, blocks, 4), dtype=np.uint8)
    for by in range(blocks):
        for bx in range(blocks):
            if counts[by, bx]:
                result[by, bx, :3] = np.clip(out[by, bx, :3], 0, 255).astype(np.uint8)
                result[by, bx, 3] = 255
    return Image.fromarray(result)


def fit_canvas(sprite: Image.Image, dw: int, dh: int, feet: bool = True) -> Image.Image:
    sw, sh = sprite.size
    if sw < 1 or sh < 1:
        return Image.new("RGBA", (dw, dh), (0, 0, 0, 0))
    scale = min(dw / sw, dh / sh)
    nw = max(1, int(round(sw * scale)))
    nh = max(1, int(round(sh * scale)))
    resized = sprite.resize((nw, nh), Image.NEAREST)
    canvas = Image.new("RGBA", (dw, dh), (0, 0, 0, 0))
    x = (dw - nw) // 2
    y = dh - nh if feet else (dh - nh) // 2
    canvas.paste(resized, (x, y), resized)
    return canvas


def force_opaque(tile: Image.Image) -> Image.Image:
    a = np.array(tile.convert("RGBA"))
    vis = a[..., 3] >= 128
    if vis.any():
        mean = a[..., :3][vis].mean(axis=0)
    else:
        mean = np.array([80, 120, 64], dtype=np.float64)
    a[~vis, 0] = int(mean[0])
    a[~vis, 1] = int(mean[1])
    a[~vis, 2] = int(mean[2])
    a[..., 3] = 255
    return Image.fromarray(a)


def darken(im: Image.Image, f: float) -> Image.Image:
    a = np.array(im.convert("RGBA"))
    a[..., :3] = np.clip(a[..., :3].astype(np.float32) * f, 0, 255).astype(np.uint8)
    return Image.fromarray(a)


def _runtime_tile(atlas: Image.Image, tile_id: int) -> Image.Image:
    x = (tile_id % 16) * 16
    y = (tile_id // 16) * 16
    return atlas.crop((x, y, x + 16, y + 16)).convert("RGBA")


def _put_runtime_tile(atlas: Image.Image, tile_id: int, tile: Image.Image) -> None:
    atlas.paste(tile.convert("RGBA"), ((tile_id % 16) * 16, (tile_id // 16) * 16))


def _seamless_base(tile: Image.Image) -> Image.Image:
    """Return an opaque tile whose opposite one-pixel edges match exactly."""
    out = force_opaque(tile).copy()
    px = out.load()
    corner = px[1, 1]
    horizontal = [corner] + [px[x, 1] for x in range(1, 15)] + [corner]
    vertical = [corner] + [px[1, y] for y in range(1, 15)] + [corner]
    for x, color in enumerate(horizontal):
        px[x, 0] = color
        px[x, 15] = color
    for y, color in enumerate(vertical):
        px[0, y] = color
        px[15, y] = color
    return out


def _grass_variant(base: Image.Image, original: Image.Image, tile_id: int) -> Image.Image:
    out = base.copy()
    px = out.load()
    src = force_opaque(original).load()

    if tile_id in (2, 18, 23):
        # Preserve the source flowers, but never let variant pixels touch an edge.
        for y in range(2, 14):
            for x in range(2, 14):
                r, g, b, a = src[x, y]
                white = r > 178 and g > 172 and b > 138
                yellow = r > 168 and g > 124 and b < 116
                red = r > 132 and r > g * 1.22 and r > b * 1.18
                if white or yellow or red:
                    px[x, y] = (r, g, b, a)

    if tile_id in (1, 22):
        dark = (53, 105, 39, 255)
        light = (135, 174, 55, 255)
        tufts = ((3, 6), (7, 11), (11, 5), (13, 12)) if tile_id == 1 else (
            (4, 12), (8, 5), (12, 9), (3, 3)
        )
        for x, y in tufts:
            px[x, y] = dark
            px[x, y - 1] = light

    if tile_id == 20:
        # TPebble is selected as village ground, so stones sit on grass rather
        # than carrying the source tile's full grey rectangular backdrop.
        dark = (75, 76, 65, 255)
        mid = (126, 124, 101, 255)
        light = (190, 184, 146, 255)
        for x, y in ((4, 5), (10, 10), (12, 4)):
            px[x, y] = dark
            px[x + 1, y] = mid
            px[x, y + 1] = mid
            px[x + 1, y + 1] = light
    return out


def _sand_variant(base: Image.Image, tile_id: int) -> Image.Image:
    out = base.copy()
    px = out.load()
    dark = (177, 142, 88, 255)
    light = (240, 220, 174, 255)
    wet = (139, 174, 157, 255)
    if tile_id == 19:
        for x in range(3, 9):
            px[x, 6] = wet
        for x in range(8, 13):
            px[x, 11] = light if x in (8, 12) else wet
        px[4, 7] = light
        px[10, 10] = dark
    elif tile_id == 36:
        for x, y in ((4, 5), (11, 9), (7, 12)):
            px[x, y] = dark
            px[x + 1, y] = light
        px[12, 4] = light
    return out


def _shift_water_highlights(base: Image.Image) -> Image.Image:
    """Move a sparse set of bright interior pixels while preserving all edges."""
    out = base.copy()
    src = base.load()
    px = out.load()

    def luminance(color: tuple[int, int, int, int]) -> int:
        return color[0] * 3 + color[1] * 6 + color[2]

    candidates = sorted(
        ((luminance(src[x, y]), x, y) for y in range(2, 14) for x in range(2, 14)),
        reverse=True,
    )
    used: set[tuple[int, int]] = set()
    moved = 0
    for _, x, y in candidates:
        nx = 2 + ((x - 2 + 3) % 12)
        if (x, y) in used or (nx, y) in used or src[x, y] == src[nx, y]:
            continue
        px[x, y] = src[nx, y]
        px[nx, y] = src[x, y]
        used.add((x, y))
        used.add((nx, y))
        moved += 1
        if moved == 12:
            break
    if moved == 0:  # Defensive fallback for a future perfectly flat source.
        r, g, b, _ = px[5, 5]
        px[8, 5] = (min(255, r + 24), min(255, g + 24), min(255, b + 24), 255)
    return out


def _path_variant(base: Image.Image, tile_id: int) -> Image.Image:
    """Dirt/path/mud variants share one seamless rim; detail stays interior."""
    out = base.copy()
    px = out.load()
    if tile_id == 3:  # worn path — faint wear marks
        for x, y in ((5, 5), (10, 8), (7, 11)):
            r, g, b, a = px[x, y]
            px[x, y] = (min(255, r + 18), min(255, g + 12), max(0, b - 4), a)
    elif tile_id == 4:  # dry cracked earth
        dark = (110, 84, 40, 255)
        for x, y in ((4, 6), (9, 5), (11, 10), (6, 12)):
            px[x, y] = dark
            px[x + 1, y] = dark
    elif tile_id == 5:  # wet mud
        dark = (78, 52, 28, 255)
        shine = (120, 92, 48, 255)
        for x, y in ((5, 7), (10, 10), (8, 4)):
            px[x, y] = dark
            px[x + 1, y] = shine
    return out


def _foam_blend(sand: Image.Image, water: Image.Image) -> Image.Image:
    """Sand→water foam: top half sand rim, bottom half water rim, white crest mid-row."""
    out = sand.copy()
    sp, wp, op = sand.load(), water.load(), out.load()
    for x in range(16):
        for y in range(16):
            if y >= 10:
                op[x, y] = wp[x, y]
            elif y >= 7:
                # crest band
                t = (y - 7) / 3.0
                sr, sg, sb, _ = sp[x, y]
                wr, wg, wb, _ = wp[x, y]
                # palette foam "f" / slightly darker edge foam
                foam = (214, 232, 232, 255) if 2 <= x <= 13 else (160, 196, 208, 255)
                if t < 0.45:
                    op[x, y] = foam
                else:
                    op[x, y] = (wr, wg, wb, 255)
            else:
                op[x, y] = sp[x, y]
    # lock outer rim to sand on top/sides and water on bottom so neighbours match
    for x in range(16):
        op[x, 0] = sp[x, 0]
        op[x, 15] = wp[x, 15]
    for y in range(16):
        op[0, y] = op[1, y]
        op[15, y] = op[14, y]
    return out


def normalize_runtime_tiles(atlas: Image.Image) -> Image.Image:
    """Normalize runtime ground tiles without changing the 256x64 contract.

    Noise-selected grass and sand variants can touch in any order, so they use
    one seamless base with details confined to the 12x12 interior. Water keeps
    matching, opaque borders while its second frame moves interior highlights.
    Path/mud/earth share a dirt rim family. Foam is rebuilt from sand+water edges.
    """
    if atlas.size != (256, 64):
        raise ValueError(f"runtime tiles must be 256x64, got {atlas.size}")
    source = atlas.convert("RGBA")
    out = source.copy()

    ground_ids = tuple(range(32)) + (36, 37, 38)
    for tile_id in ground_ids:
        _put_runtime_tile(out, tile_id, force_opaque(_runtime_tile(source, tile_id)))

    grass_ids = (0, 1, 2, 18, 20, 22, 23)
    grass_base = _seamless_base(_runtime_tile(source, 0))
    for tile_id in grass_ids:
        _put_runtime_tile(out, tile_id, _grass_variant(grass_base, _runtime_tile(source, tile_id), tile_id))

    sand_ids = (6, 19, 36)
    sand_base = _seamless_base(_runtime_tile(source, 6))
    for tile_id in sand_ids:
        _put_runtime_tile(out, tile_id, _sand_variant(sand_base, tile_id))

    # Path / dry earth / wet mud — each family gets a seamless rim so farm↔village
    # abutments don't flash mismatched edge pixels.
    for tile_id, src_id, variant_id in (
        (3, 3, 3),
        (24, 3, 3),
        (4, 4, 4),
        (5, 5, 5),
    ):
        base = _seamless_base(force_opaque(_runtime_tile(source, src_id)))
        _put_runtime_tile(out, tile_id, _path_variant(base, variant_id))

    for first, second in ((8, 9), (10, 11)):
        water = _seamless_base(_runtime_tile(source, first))
        _put_runtime_tile(out, first, water)
        _put_runtime_tile(out, second, _shift_water_highlights(water))

    # Tile 12 is foam / water-meets-sand in TERRAIN_MAP row3 col2.
    foam = _foam_blend(_runtime_tile(out, 6), _runtime_tile(out, 8))
    _put_runtime_tile(out, 12, foam)
    return out


def extract_cell(sheet: Image.Image, cols: int, rows: int, c: int, r: int, *, tight: bool = True) -> Image.Image | None:
    cw, ch = sheet.size[0] / cols, sheet.size[1] / rows
    box = (int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch))
    cell_im = sheet.crop(box)
    if not tight:
        return cell_im
    arr = np.array(cell_im)
    bb = content_bbox(arr)
    if bb is None:
        return None
    return cell_im.crop(bb)


def slice_terrain(raw: Image.Image) -> Image.Image:
    sheet = flood_bg(raw)
    tiles = Image.new("RGBA", (16 * 16, 16 * 4), (0, 0, 0, 0))
    cache: dict[tuple[int, int], Image.Image] = {}
    for dest, (sr, sc) in TERRAIN_MAP.items():
        key = (sr, sc)
        if key not in cache:
            cropped = extract_cell(sheet, 8, 8, sc, sr)
            if cropped is None:
                cache[key] = Image.new("RGBA", (16, 16), (70, 110, 56, 255))
            else:
                cache[key] = block_downscale(cropped, 16)
        tile = cache[key]
        if dest == 28:  # TFloor2: slightly worn boards
            tile = darken(force_opaque(tile), 0.88)
        elif dest == 31:  # TRug
            tile = darken(force_opaque(tile), 0.72)
        elif dest not in SPRITE_TILES:
            tile = force_opaque(tile)
        tiles.paste(tile, ((dest % 16) * 16, (dest // 16) * 16), tile)
    return normalize_runtime_tiles(tiles)


def _ensure_slot_feet(atlas: Image.Image, sx: int, sy: int, sw: int, sh: int) -> None:
    """Fill the bottom two rows of a building slot with opaque foundation pixels.

    Map code samples the façade bottom against ground tiles; any transparent
    pixel in the footing band creates a hard crack between house and grass.
    """
    px = atlas.load()
    foundation = (48, 36, 32, 255)  # palette K
    shadow = (24, 18, 20, 255)  # palette k
    for row_off, color in ((2, foundation), (1, foundation), (0, shadow)):
        y = sy + sh - 1 - row_off
        if y < sy:
            continue
        for i in range(sw):
            r, g, b, a = px[sx + i, y]
            if a < 250:
                px[sx + i, y] = color


def slice_buildings(raw: Image.Image) -> Image.Image:
    sheet = flood_bg(raw)
    out = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    slots: list[tuple[int, int, int, int]] = []
    for i in range(8):
        cropped = extract_cell(sheet, 4, 2, i % 4, i // 4, tight=False)
        if cropped is None:
            continue
        cropped = strip_ground_footing(flood_bg(cropped, thresh=22))
        cropped = tight_crop(cropped)
        if i == 6:
            fitted = fit_canvas(cropped, 24, 72, feet=True)
            out.paste(fitted, (128, 48), fitted)
            slots.append((128, 48, 24, 72))
        elif i < 6:
            fitted = fit_canvas(cropped, 64, 48, feet=True)
            x = (i % 4) * 64 if i < 4 else (i - 4) * 64
            y = 0 if i < 4 else 48
            out.paste(fitted, (x, y), fitted)
            slots.append((x, y, 64, 48))
    for slot in slots:
        _ensure_slot_feet(out, *slot)
    return out


def _components(mask: np.ndarray, min_w: int = 24, min_h: int = 40, min_pix: int = 120):
    """Label blobs on a 4× downsampled mask, then scale boxes back."""
    step = 4
    small = mask[::step, ::step]
    h, w = small.shape
    seen = np.zeros((h, w), dtype=bool)
    boxes = []
    ys, xs = np.where(small)
    for y, x in zip(ys, xs):
        if seen[y, x]:
            continue
        stack = [(int(y), int(x))]
        seen[y, x] = True
        minx = maxx = int(x)
        miny = maxy = int(y)
        n = 0
        while stack:
            cy, cx = stack.pop()
            n += 1
            if cx < minx:
                minx = cx
            if cx > maxx:
                maxx = cx
            if cy < miny:
                miny = cy
            if cy > maxy:
                maxy = cy
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < h and 0 <= nx < w and small[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        bw, bh = (maxx - minx + 1) * step, (maxy - miny + 1) * step
        if bw >= min_w and bh >= min_h and n * step * step >= min_pix:
            boxes.append((miny * step, minx * step, (maxy + 1) * step, (maxx + 1) * step, n))
    boxes.sort()
    return boxes


def slice_actors(raw: Image.Image) -> Image.Image:
    sheet = flood_bg(raw)
    arr = np.array(sheet)
    mask = arr[..., 3] >= 16
    boxes = _components(mask)
    print(f"  actors components: {len(boxes)}")
    # Runtime actor atlas is 8x8 cells: four player direction rows followed
    # by four rows reserved for all 28 NPC ids (Render.cpp maps row 4+i//8).
    atlas = Image.new("RGBA", (8 * 32, 8 * 32), (0, 0, 0, 0))

    def paste_box(box, col, row):
        y0, x0, y1, x1, _ = box
        spr = sheet.crop((x0, y0, x1, y1))
        fitted = fit_canvas(spr, 32, 32, feet=True)
        atlas.paste(fitted, (col * 32, row * 32), fitted)

    if len(boxes) >= 12:
        # Cluster by y: top row is the player walk cycle.
        cy = [((b[0] + b[2]) * 0.5) for b in boxes]
        order = sorted(range(len(boxes)), key=lambda i: (cy[i], boxes[i][1]))
        ys = [cy[i] for i in order]
        cut = ys[0] + 90
        player = [boxes[i] for i in order if cy[i] <= cut]
        npcs = [boxes[i] for i in order if cy[i] > cut]
        player.sort(key=lambda b: b[1])
        npcs.sort(key=lambda b: ((b[0] + b[2]) * 0.5, b[1]))
        if len(player) < 2:
            player, npcs = boxes[: min(8, len(boxes))], boxes[min(8, len(boxes)) :]
        frames = list(player)
        while len(frames) < 8:
            frames.append(frames[len(frames) // 2] if frames else player[0])
        frames = frames[:8]
        for i, b in enumerate(frames):
            paste_box(b, i, 0)
        # ``--slice actors`` must still emit the canonical 4-direction atlas
        # when walk sheets are not being regenerated.  Reuse cached walk raws
        # when present; otherwise duplicate the detected front row so no
        # direction resolves to a transparent cell.
        walk_names = ("down", "left", "right", "up")
        for row, name in enumerate(walk_names, start=0):
            walk_path = GEN / f"walk_{name}_raw.png"
            walk_frames = []
            if walk_path.exists():
                walk_frames = slice_walk_sheet(Image.open(walk_path).convert("RGBA"))
            for col in range(8):
                if walk_frames and np.array(walk_frames[col])[..., 3].max() >= 16:
                    atlas.paste(walk_frames[col], (col * NPC_CELL, row * NPC_CELL), walk_frames[col])
                else:
                    paste_box(frames[col], col, row)
        npc_src = Image.new("RGBA", (8 * NPC_CELL, 2 * NPC_CELL), (0, 0, 0, 0))
        for i, b in enumerate(npcs[:16]):
            paste_box(b, i % 8, 1 + i // 8)
            if i < NPC_COUNT:
                y0, x0, y1, x1, _ = b
                spr = sheet.crop((x0, y0, x1, y1))
                fitted = fit_canvas(spr, NPC_CELL, NPC_CELL, feet=True)
                npc_src.paste(fitted, ((i % 8) * NPC_CELL, (i // 8) * NPC_CELL), fitted)
        expanded = expand_npc_sheet(npc_src, NPC_COUNT)
        atlas.paste(expanded, (0, 4 * NPC_CELL), expanded)
    else:
        # Grid fallback: 8x4 cells with content.
        n = 0
        for r in range(4):
            for c in range(8):
                cropped = extract_cell(sheet, 8, 4, c, r)
                if cropped is None:
                    continue
                fitted = fit_canvas(cropped, 32, 32, feet=True)
                atlas.paste(fitted, (c * 32, r * 32), fitted)
                n += 1
        print(f"  actors grid fallback placed {n}")
        # Keep NPC rows available even if the API response has too few
        # connected components for the normal actor slicer.
        fallback_npc = GEN / "npc_stills.png"
        if fallback_npc.exists():
            npc_rows = expand_npc_sheet(Image.open(fallback_npc).convert("RGBA"), NPC_COUNT)
            atlas.paste(npc_rows, (0, 4 * NPC_CELL), npc_rows)
    # The source prompt has twelve NPCs.  Keep the contract explicit so a
    # malformed API response cannot silently produce invisible runtime ids.
    npc_rows = atlas.crop((0, 4 * NPC_CELL, 8 * NPC_CELL, 8 * NPC_CELL))
    npc_rows = expand_npc_sheet(npc_rows, NPC_COUNT)
    for i in range(NPC_COUNT):
        cell = npc_rows.crop(((i % 8) * NPC_CELL, (i // 8) * NPC_CELL,
                              (i % 8 + 1) * NPC_CELL, (i // 8 + 1) * NPC_CELL))
        if cell.getbbox() is None:
            raise ValueError(f"actor atlas NPC slot {i} is empty")
    atlas.paste(npc_rows, (0, 4 * NPC_CELL), npc_rows)
    return atlas


def slice_props(raw: Image.Image) -> Image.Image:
    sheet = flood_bg(raw)
    # Generated sheet is 8x6 of 48 props (not 8x8).
    atlas = Image.new("RGBA", (8 * 16, 8 * 16), (0, 0, 0, 0))
    placed = 0
    for r in range(6):
        for c in range(8):
            cropped = extract_cell(sheet, 8, 6, c, r)
            if cropped is None:
                continue
            fitted = fit_canvas(cropped, 16, 16, feet=True)
            atlas.paste(fitted, (c * 16, r * 16), fitted)
            placed += 1
    print(f"  props placed {placed}")
    return atlas


def _quantize_atlas(im: Image.Image) -> Image.Image:
    """Snap to the locked coastal palette and binary alpha for POINT sampling."""
    from gen_art import quantize_image

    q = quantize_image(im.convert("RGBA"))
    a = np.array(q)
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0).astype(np.uint8)
    return Image.fromarray(a)


def write_atlas(name: str, raw: Image.Image) -> None:
    GEN.mkdir(parents=True, exist_ok=True)
    if name == "terrain":
        tiles = _quantize_atlas(slice_terrain(raw))
        # Quantize can nudge edge pixels; re-lock seamless rims after snap.
        tiles = normalize_runtime_tiles(tiles)
        tiles = _quantize_atlas(tiles)
        tiles.save(ROOT / "tiles.png")
        print("wrote tiles.png")
    elif name == "buildings":
        _quantize_atlas(slice_buildings(raw)).save(ROOT / "buildings.png")
        print("wrote buildings.png")
    elif name == "actors":
        _quantize_atlas(slice_actors(raw)).save(ROOT / "actors.png")
        print("wrote actors.png")
    elif name == "props":
        _quantize_atlas(slice_props(raw)).save(ROOT / "props.png")
        print("wrote props.png")


def slice_existing(names: list[str]) -> None:
    mapping = {
        "terrain": GEN / "terrain_raw.png",
        "buildings": GEN / "buildings_raw.png",
        "actors": GEN / "actors_raw.png",
        "props": GEN / "props_raw.png",
    }
    for name in names:
        path = mapping[name]
        if not path.exists():
            sys.exit(f"missing {path}")
        print("slicing", name, flush=True)
        write_atlas(name, Image.open(path).convert("RGBA"))


def main() -> None:
    args = sys.argv[1:]
    slice_only = False
    if args and args[0] in ("--slice", "slice"):
        slice_only = True
        args = args[1:]
    force = "--force" in args
    args = [a for a in args if a != "--force"]
    names = args or list(PROMPTS)
    if names == ["walk"] or names == ["actors-walk"]:
        GEN.mkdir(parents=True, exist_ok=True)
        generate_player_walk(force=force)
        return
    for n in names:
        if n not in PROMPTS:
            sys.exit(f"unknown sheet {n} (or use: walk)")
    if slice_only:
        slice_existing(names)
        return
    GEN.mkdir(parents=True, exist_ok=True)
    for name in names:
        print("generating", name, flush=True)
        raw = generate(PROMPTS[name])
        raw.save(GEN / f"{name}_raw.png")
        write_atlas(name, raw)


HERO = (
    "ONE identical chibi fisher in EVERY cell — same person, same clothes, only the pose changes. "
    "3-heads-tall doll: round oversized head, short messy black hair peeking from a yellow-straw "
    "conical douli hat (#C8A44A), indigo short jacket (#2F5A8A) with two brown buttons, dark grey "
    "trousers, brown boots, peach skin, tiny hands, 1px #2A1C14 outline. No rod, no backpack, no NPC, "
    "no extra props. Hat brim stays on the head in every frame. "
)

WALK_CYCLE = (
    "8-frame GAME WALK CYCLE, looping, even timing, feet always on the BOTTOM of the cell: "
    "(1) left foot planted forward, right foot back, right arm forward, left arm back; "
    "(2) left foot flattening, body dips; "
    "(3) passing pose, legs together, one foot lifted; "
    "(4) right foot swinging forward, body rises; "
    "(5) right foot planted forward, left foot back, arms swapped; "
    "(6) right foot flattening, body dips; "
    "(7) passing pose opposite; "
    "(8) left foot swinging forward, body rises. "
    "Arms swing opposite the legs. The stride is small. Do not change outfit or hat. "
)

WALK_DIRS = (
    (
        "down",
        "facing SOUTH toward the camera — you see the FACE, two eyes, and the front of the jacket. "
        "NOT a profile. Hat brim is a trapezoid.",
    ),
    (
        "left",
        "facing WEST, TRUE LEFT PROFILE — you see the left ear, one eye, left arm. "
        "Character walks toward the left side of each cell. Nose points left. NOT a front view.",
    ),
    (
        "right",
        "facing EAST, TRUE RIGHT PROFILE — you see the right ear, one eye, right arm. "
        "Character walks toward the right side of each cell. Nose points right. Mirror of the left walk, not a front view.",
    ),
    (
        "up",
        "facing NORTH, BACK VIEW — you see the BACK of the straw hat and the back of the indigo jacket. "
        "NO face, NO eyes. Hair at the nape. Walking away from the camera.",
    ),
)


def walk_prompt(direction: str, facing: str) -> str:
    return (
        "1024x1024 pixel-art WALK CYCLE spritesheet. Strict 4 columns × 2 rows of equal cells "
        "(each cell 256×512), 8px pure-black gutters. Each cell ONE pose of the SAME character, "
        "feet planted on the BOTTOM edge, leftover space pure black #000000. "
        "Row 0 left→right = walk frames 1,2,3,4. Row 1 left→right = walk frames 5,6,7,8. "
        f"Direction: {facing} "
        + HERO + PALETTE + CONSTRAINTS + WALK_CYCLE +
        f"This sheet is ONLY the {direction} walk. Do not mix other facings in this image."
    )


def knock_out_grid(im: Image.Image, white: int = 210) -> Image.Image:
    """Erase white/light cell borders that image models draw around sprites."""
    a = np.array(im.convert("RGBA"))
    rgb = a[..., :3].astype(np.int16)
    is_white = (rgb.min(axis=2) >= white) & ((rgb.max(axis=2) - rgb.min(axis=2)) < 40)
    row_frac = is_white.mean(axis=1)
    col_frac = is_white.mean(axis=0)
    kill = np.zeros(is_white.shape, dtype=bool)
    kill[row_frac > 0.22, :] |= is_white[row_frac > 0.22, :]
    kill[:, col_frac > 0.22] |= is_white[:, col_frac > 0.22]
    a[kill, 3] = 0
    return Image.fromarray(a)


def _character_blobs(sheet: Image.Image) -> list[Image.Image]:
    arr = np.array(sheet)
    mask = arr[..., 3] >= 16
    boxes = _components(mask, min_w=24, min_h=48, min_pix=120)
    chars: list[tuple[int, int, int, int, int]] = []
    for y0, x0, y1, x1, n in boxes:
        w, h = x1 - x0, y1 - y0
        if w < 40 or h < 70:
            continue
        if w > h * 1.6:  # horizontal junk / merged pair
            continue
        if h > w * 6:  # vertical line
            continue
        chars.append((y0, x0, y1, x1, n))
    if not chars:
        return []
    areas = [c[4] for c in chars]
    med = float(np.median(areas))
    chars = [c for c in chars if c[4] >= med * 0.35]
    chars.sort(key=lambda b: ((b[0] + b[2]) // 2 // 90, b[1]))
    return [sheet.crop((b[1], b[0], b[3], b[2])) for b in chars]


def _fit_frames(sprites: list[Image.Image]) -> list[Image.Image]:
    if not sprites:
        return [Image.new("RGBA", (32, 32), (0, 0, 0, 0))] * 8
    if len(sprites) > 8:
        idx = np.linspace(0, len(sprites) - 1, 8)
        sprites = [sprites[int(round(i))] for i in idx]
    out = [fit_canvas(tight_crop(strip_card(s)), 32, 32, feet=True) for s in sprites]
    while len(out) < 8:
        out.append(out[-1])
    return out[:8]


def slice_walk_sheet(raw: Image.Image) -> list[Image.Image]:
    sheet = flood_bg(knock_out_grid(raw), thresh=22)
    blobs = _character_blobs(sheet)
    if len(blobs) >= 6:
        print(f"  walk blobs: {len(blobs)}")
        return _fit_frames(blobs)

    def grid(cols: int, rows: int) -> list[Image.Image]:
        found: list[Image.Image] = []
        for r in range(rows):
            for c in range(cols):
                cropped = extract_cell(sheet, cols, rows, c, r)
                if cropped is not None:
                    found.append(cropped)
        return found

    for cols, rows in ((4, 2), (4, 3), (3, 4), (8, 1), (2, 4)):
        found = grid(cols, rows)
        if len(found) >= 6:
            print(f"  walk grid {cols}x{rows}: {len(found)}")
            return _fit_frames(found)

    print(f"  walk sparse ({len(blobs)} blobs)")
    return _fit_frames(blobs)


def copy_npc_rows(atlas: Image.Image) -> None:
    old_path = ROOT / "actors.png"
    backup = GEN / "npc_stills.png"
    src = None
    if backup.exists():
        src = Image.open(backup).convert("RGBA")
    elif old_path.exists():
        old = Image.open(old_path).convert("RGBA")
        if old.size[1] >= 192:
            src = old.crop((0, 4 * 32, min(old.size[0], 256), min(old.size[1], 6 * 32)))
        else:
            src = old.crop((0, 32, min(old.size[0], 256), min(old.size[1], 96)))
        GEN.mkdir(parents=True, exist_ok=True)
        src.save(backup)
    if src is None:
        return
    expanded = expand_npc_sheet(src, NPC_COUNT)
    atlas.paste(expanded, (0, 4 * NPC_CELL), expanded)


def compose_player_walk(dir_frames: dict[str, list[Image.Image]]) -> Image.Image:
    # East walk is a mirror of west so both side-views share the same stride.
    if dir_frames.get("left"):
        dir_frames["right"] = [im.transpose(Image.FLIP_LEFT_RIGHT) for im in dir_frames["left"]]
    atlas = Image.new("RGBA", (8 * 32, 8 * 32), (0, 0, 0, 0))
    order = ("down", "left", "right", "up")
    for row, name in enumerate(order):
        frames = dir_frames[name]
        for col in range(8):
            spr = frames[col] if col < len(frames) else frames[-1]
            atlas.paste(spr, (col * 32, row * 32), spr)
    copy_npc_rows(atlas)
    preview = atlas.resize((atlas.size[0] * 4, atlas.size[1] * 4), Image.NEAREST)
    GEN.mkdir(parents=True, exist_ok=True)
    preview.save(GEN / "walk_preview.png")
    return atlas


def generate_player_walk(force: bool = False) -> None:
    dir_frames: dict[str, list[Image.Image]] = {}
    for name, facing in WALK_DIRS:
        path = GEN / f"walk_{name}_raw.png"
        if path.exists() and not force:
            print(f"reuse {path.name}", flush=True)
            raw = Image.open(path).convert("RGBA")
        else:
            print(f"generating walk {name}", flush=True)
            raw = generate(walk_prompt(name, facing))
            GEN.mkdir(parents=True, exist_ok=True)
            raw.save(path)
        frames = slice_walk_sheet(raw)
        filled = sum(1 for im in frames if np.array(im)[..., 3].max() > 16)
        print(f"  {name}: {filled}/8 frames", flush=True)
        dir_frames[name] = frames
    atlas = compose_player_walk(dir_frames)
    atlas = _quantize_atlas(atlas)
    atlas.save(ROOT / "actors.png")
    print("wrote actors.png (8-frame walk × 4 dirs + NPCs)")


if __name__ == "__main__":
    main()
