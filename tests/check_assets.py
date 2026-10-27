#!/usr/bin/env python3
"""Validate the runtime art atlases without Pillow or other optional modules.

The renderer samples fixed-size cells directly.  This check therefore treats
the atlas layout as a contract: dimensions/encoding must be usable by raylib,
ground cells must be opaque so neighbouring terrain tiles do not show holes,
and every player/NPC/prop/building cell that the renderer can select must have
visible pixels.
"""

from __future__ import annotations

import argparse
import binascii
import struct
import sys
import zlib
from pathlib import Path


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


class PngError(ValueError):
    pass


def read_rgba(path: Path) -> tuple[int, int, bytes]:
    """Read a non-interlaced 8-bit RGBA PNG and return width, height, pixels."""
    try:
        data = path.read_bytes()
    except OSError as exc:
        raise PngError(f"cannot read {path}: {exc}") from exc
    if len(data) < 33 or data[:8] != PNG_SIGNATURE:
        raise PngError(f"{path}: invalid PNG signature")

    pos = 8
    width = height = bit_depth = color_type = interlace = None
    idat = bytearray()
    saw_iend = False
    while pos < len(data):
        if pos + 12 > len(data):
            raise PngError(f"{path}: truncated chunk header")
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        kind = data[pos + 4 : pos + 8]
        end = pos + 12 + length
        if end > len(data):
            raise PngError(f"{path}: truncated {kind.decode('latin1')} chunk")
        payload = data[pos + 8 : pos + 8 + length]
        expected_crc = struct.unpack(">I", data[pos + 8 + length : end])[0]
        actual_crc = binascii.crc32(kind + payload) & 0xFFFFFFFF
        if actual_crc != expected_crc:
            raise PngError(f"{path}: bad CRC in {kind.decode('latin1')}")
        pos = end

        if kind == b"IHDR":
            if width is not None or length != 13:
                raise PngError(f"{path}: malformed IHDR")
            width, height, bit_depth, color_type, compression, filtering, interlace = struct.unpack(
                ">IIBBBBB", payload
            )
            if compression != 0 or filtering != 0:
                raise PngError(f"{path}: unsupported PNG compression/filter method")
        elif kind == b"IDAT":
            idat.extend(payload)
        elif kind == b"IEND":
            if length != 0:
                raise PngError(f"{path}: malformed IEND")
            saw_iend = True
            break

    if width is None or not saw_iend:
        raise PngError(f"{path}: missing IHDR or IEND")
    if width <= 0 or height <= 0:
        raise PngError(f"{path}: invalid dimensions {width}x{height}")
    if bit_depth != 8 or color_type != 6 or interlace != 0:
        raise PngError(
            f"{path}: expected non-interlaced 8-bit RGBA (got depth={bit_depth}, "
            f"color={color_type}, interlace={interlace})"
        )
    try:
        scan = zlib.decompress(bytes(idat))
    except zlib.error as exc:
        raise PngError(f"{path}: invalid IDAT stream: {exc}") from exc

    stride = width * 4
    row_size = stride + 1
    if len(scan) != row_size * height:
        raise PngError(f"{path}: scanline length mismatch")

    # PNG filtering is row-local. Reconstructing it here catches malformed
    # exports and lets the checks below inspect alpha at exact cell positions.
    pixels = bytearray(stride * height)
    prev = bytearray(stride)
    offset = 0
    for y in range(height):
        filter_type = scan[offset]
        offset += 1
        row = bytearray(scan[offset : offset + stride])
        offset += stride
        if filter_type not in (0, 1, 2, 3, 4):
            raise PngError(f"{path}: unsupported row filter {filter_type}")
        for i in range(stride):
            left = row[i - 4] if i >= 4 else 0
            up = prev[i]
            up_left = prev[i - 4] if i >= 4 else 0
            if filter_type == 1:
                row[i] = (row[i] + left) & 0xFF
            elif filter_type == 2:
                row[i] = (row[i] + up) & 0xFF
            elif filter_type == 3:
                row[i] = (row[i] + ((left + up) // 2)) & 0xFF
            elif filter_type == 4:
                estimate = left + up - up_left
                pa = abs(estimate - left)
                pb = abs(estimate - up)
                pc = abs(estimate - up_left)
                predictor = left if pa <= pb and pa <= pc else up if pb <= pc else up_left
                row[i] = (row[i] + predictor) & 0xFF
        pixels[y * stride : (y + 1) * stride] = row
        prev = row
    return width, height, bytes(pixels)


def alpha_count(pixels: bytes, width: int, x: int, y: int, cell_w: int, cell_h: int) -> int:
    count = 0
    for yy in range(y, y + cell_h):
        row = (yy * width + x) * 4
        for xx in range(cell_w):
            if pixels[row + xx * 4 + 3] >= 16:
                count += 1
    return count


def tile_bytes(pixels: bytes, width: int, tile_id: int) -> bytes:
    x0 = (tile_id % 16) * 16
    y0 = (tile_id // 16) * 16
    return b"".join(
        pixels[((y0 + y) * width + x0) * 4 : ((y0 + y) * width + x0 + 16) * 4]
        for y in range(16)
    )


def tile_edge(pixels: bytes, width: int, tile_id: int, edge: str) -> bytes:
    x0 = (tile_id % 16) * 16
    y0 = (tile_id // 16) * 16
    if edge == "top":
        start = (y0 * width + x0) * 4
        return pixels[start : start + 16 * 4]
    if edge == "bottom":
        start = ((y0 + 15) * width + x0) * 4
        return pixels[start : start + 16 * 4]
    if edge == "left":
        return b"".join(
            pixels[((y0 + y) * width + x0) * 4 : ((y0 + y) * width + x0) * 4 + 4]
            for y in range(16)
        )
    if edge == "right":
        return b"".join(
            pixels[((y0 + y) * width + x0 + 15) * 4 : ((y0 + y) * width + x0 + 15) * 4 + 4]
            for y in range(16)
        )
    raise ValueError(edge)


def check_cells(
    failures: list[str],
    label: str,
    path: Path,
    width: int,
    height: int,
    pixels: bytes,
    cell_w: int,
    cell_h: int,
    cells: list[tuple[int, int]],
    minimum: int = 1,
) -> None:
    for col, row in cells:
        x, y = col * cell_w, row * cell_h
        if x + cell_w > width or y + cell_h > height:
            failures.append(f"{label}: cell ({col},{row}) lies outside {width}x{height}")
            continue
        visible = alpha_count(pixels, width, x, y, cell_w, cell_h)
        if visible < minimum:
            failures.append(f"{label}: cell ({col},{row}) has only {visible} visible pixels")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    art = args.root / "assets" / "art"
    expected = {
        "tiles.png": (256, 64),
        "buildings.png": (256, 128),
        "actors.png": (256, 256),
        "props.png": (128, 128),
        "world_objects.png": (256, 192),
    }
    failures: list[str] = []
    decoded: dict[str, tuple[int, int, bytes]] = {}
    for name, (want_w, want_h) in expected.items():
        path = art / name
        try:
            width, height, pixels = read_rgba(path)
        except PngError as exc:
            failures.append(str(exc))
            continue
        decoded[name] = (width, height, pixels)
        if (width, height) != (want_w, want_h):
            failures.append(f"{path}: expected {want_w}x{want_h}, got {width}x{height}")

    if "tiles.png" in decoded:
        width, height, pixels = decoded["tiles.png"]
        # IDs 0..31 and 36..38 are terrain/interior tiles. Crop and plant
        # overlays (32..35, 39..40) intentionally retain transparent margins.
        ground_ids = list(range(32)) + [36, 37, 38]
        cells = [(i % 16, i // 16) for i in ground_ids]
        check_cells(failures, "tiles ground", art / "tiles.png", width, height, pixels, 16, 16, cells, 16 * 16)
        for first, second in ((8, 9), (10, 11)):
            if tile_bytes(pixels, width, first) == tile_bytes(pixels, width, second):
                failures.append(f"tiles: water animation frames {first}/{second} are identical")
            for edge in ("top", "bottom", "left", "right"):
                if tile_edge(pixels, width, first, edge) != tile_edge(pixels, width, second, edge):
                    failures.append(f"tiles: water frames {first}/{second} differ on {edge} RGBA edge")
        for label, group in (("grass", (0, 1, 2, 18, 20, 22, 23)), ("sand", (6, 19, 36))):
            reference = group[0]
            if tile_edge(pixels, width, reference, "top") != tile_edge(pixels, width, reference, "bottom"):
                failures.append(f"tiles: {label} reference {reference} top/bottom RGBA edges do not tile")
            if tile_edge(pixels, width, reference, "left") != tile_edge(pixels, width, reference, "right"):
                failures.append(f"tiles: {label} reference {reference} left/right RGBA edges do not tile")
            for tile_id in group[1:]:
                for edge in ("top", "bottom", "left", "right"):
                    if tile_edge(pixels, width, tile_id, edge) != tile_edge(pixels, width, reference, edge):
                        failures.append(
                            f"tiles: {label} tile {tile_id} {edge} RGBA edge differs from {reference}"
                        )

    if "actors.png" in decoded:
        width, height, pixels = decoded["actors.png"]
        # Four facing rows × eight walk frames, followed by 28 NPC stills.
        check_cells(
            failures,
            "actors player",
            art / "actors.png",
            width,
            height,
            pixels,
            32,
            32,
            [(col, row) for row in range(4) for col in range(8)],
            1,
        )
        check_cells(
            failures,
            "actors NPC",
            art / "actors.png",
            width,
            height,
            pixels,
            32,
            32,
            [(i % 8, 4 + i // 8) for i in range(28)],
            1,
        )

    if "buildings.png" in decoded:
        width, height, pixels = decoded["buildings.png"]
        # These are the exact source rectangles used by Render::DrawBuilding.
        regions = [
            (0, 0, 4),
            (64, 0, 4),
            (128, 0, 4),
            (192, 0, 4),
            (0, 48, 4),
            (64, 48, 4),
            (128, 48, 6),
        ]
        for x, y, h in regions:
            region_w = 24 if h == 6 else 64
            region_h = 72 if h == 6 else 48
            if x + region_w > width or y + region_h > height:
                failures.append(f"buildings: source region ({x},{y}) lies outside {width}x{height}")
                continue
            visible = alpha_count(pixels, width, x, y, region_w, region_h)
            if visible < 1:
                failures.append(f"buildings: source region ({x},{y}) is empty")

    if "props.png" in decoded:
        width, height, pixels = decoded["props.png"]
        # Render currently addresses IDs 0..46; later cells are reserved.
        check_cells(
            failures,
            "props",
            art / "props.png",
            width,
            height,
            pixels,
            16,
            16,
            [(i % 8, i // 8) for i in range(47)],
            1,
        )

    if "world_objects.png" in decoded:
        width, height, pixels = decoded["world_objects.png"]
        # Fixed slots 0..45: world markers, animals, mobs, hutch critter,
        # and MachineKind 0..6. The final two cells are reserved.
        check_cells(
            failures,
            "world objects",
            art / "world_objects.png",
            width,
            height,
            pixels,
            32,
            32,
            [(i % 8, i // 8) for i in range(46)],
            40,
        )

    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        return 1
    print("asset atlas checks passed (RGBA, dimensions, seamless terrain, animated water, populated runtime cells)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
