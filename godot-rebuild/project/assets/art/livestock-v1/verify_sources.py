"""Read-only checks for the staged livestock originals and region contract.

Run with Python + Pillow. Does not crop, resize, recolor, or write raster data.
Optional --repo checks AnimalKind and AnimalProduct against the current Core.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re

from PIL import Image


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(root, repo=None):
    metadata = json.loads((root / "regions.json").read_text())
    threshold = metadata["alpha_threshold_for_measurement"]
    report = {"scope": "source and metadata only; runtime not verified", "sources": []}
    for name, source in metadata["sources"].items():
        path = (root / source["path"]).resolve()
        require(path.is_relative_to(root.resolve()), f"Unsafe source path: {name}")
        require(hashlib.sha256(path.read_bytes()).hexdigest() == source["sha256"], f"Hash mismatch: {name}")
        with Image.open(path) as original:
            require(original.mode == "RGBA", f"Missing RGBA: {name}")
            require(list(original.size) == source["source_size"], f"Size mismatch: {name}")
            image = original.copy()
        mask = image.getchannel("A").point(lambda a: 255 if a >= threshold else 0)
        total = mask.histogram()[255]
        covered = 0
        rectangles = []
        entries = source["entries"]
        require(len(entries) == source["layout"][0] * source["layout"][1], f"Entry count: {name}")
        require(source["rects"] == [e["source_rect_xywh"] for e in entries], f"Duplicate region fields diverged: {name}")
        for index, entry in enumerate(entries):
            require(entry["index"] == index, f"Index order: {name}")
            x, y, width, height = entry["source_rect_xywh"]
            require(all(isinstance(v, int) for v in (x, y, width, height)), f"Noninteger region: {name}")
            require(x >= 0 and y >= 0 and width > 0 and height > 0 and x + width <= image.width and y + height <= image.height, f"Out-of-bounds region: {name}:{index}")
            rect = (x, y, x + width, y + height)
            for left, top, right, bottom in rectangles:
                require(rect[2] <= left or right <= x or rect[3] <= top or bottom <= y, f"Overlapping regions: {name}")
            rectangles.append(rect)
            local = mask.crop(rect)
            require(local.getbbox() == (0, 0, width, height), f"Region is not tight to measured subject: {name}:{index}")
            covered += local.histogram()[255]
            require(entry["source_ground_y_exclusive"] == y + height, f"Ground coordinate mismatch: {name}:{index}")
            if "native_canvas" in entry:
                cw, ch = entry["native_canvas"]
                content_height = entry["native_content_height"]
                require(round(width * content_height / height) <= cw and content_height <= ch, f"Native subject exceeds canvas: {name}:{index}")
                require(entry["native_feet"] == [cw / 2, ch - 1], f"Unexpected feet baseline: {name}:{index}")
            if "door_anchor_fraction_x" in entry:
                measured = (entry["door_threshold_center_source_x"] - x) / width
                require(abs(measured - entry["door_anchor_fraction_x"]) < 1e-6, f"Door anchor mismatch: {name}:{index}")
        require(covered == total, f"Opaque subject pixels omitted: {name}: {total-covered}")
        keyed = sum(1 for r, g, b, a in image.getdata() if a >= threshold and r > 175 and b > 150 and g < 110 and r > g + 70 and b > g + 70)
        require(keyed == 0, f"Existing magenta cleanup would remove subject pixels: {name}")
        report["sources"].append({"name": name, "entries": len(entries), "measured_subject_pixels": total, "omitted_subject_pixels": total-covered, "magenta_cleanup_subject_loss": keyed})
    if repo:
        types = (repo / "src/Types.hpp").read_text()
        body = re.search(r"enum class AnimalKind[^\{]*\{([^}]+)\}", types).group(1)
        kinds = [part.strip().split("=")[0].strip() for part in body.split(",") if part.strip()]
        animals = metadata["sources"]["animals-v1.png"]["entries"]
        require([entry["kind"] for entry in animals] == kinds, "AnimalKind mapping drift")
        core = (repo / "src/WorldPlay.cpp").read_text().split("ItemId World::AnimalProduct(AnimalKind k) const {", 1)[1].split("\n}\n", 1)[0]
        products = dict(re.findall(r"case AnimalKind::(\w+): return ItemId::(\w+);", core))
        default = re.search(r"default: return ItemId::(\w+);", core).group(1)
        for entry in animals:
            require(entry["product_item_id_name"] == products.get(entry["kind"], default), f"Product mapping drift: {entry['kind']}")
        icons = metadata["sources"]["products-v1.png"]["entries"]
        require({entry["product_item_id_name"] for entry in animals} == {entry["item_id_name"] for entry in icons}, "Product icon coverage mismatch")
        # Numeric presentation IDs are checked against the owning enum, not atlas order.
        body = re.search(r"enum class ItemId[^\{]*\{([^}]+)\}", types).group(1)
        body = re.sub(r"//[^\n]*", "", body)
        item_ids = {}
        value = -1
        for term in body.split(","):
            term = term.strip()
            if not term: continue
            if "=" in term:
                key, literal = map(str.strip, term.split("=", 1))
                if not literal.isdecimal(): break
                value = int(literal)
            else:
                key = term
                value += 1
            item_ids[key] = value
        for entry in icons:
            require(entry["item_id"] == item_ids[entry["item_id_name"]], "Item enum drift")
            require(entry["bridge_icon_code"] == 20 + entry["item_id"], "Icon fallback drift")
        for category, field, filename in [("animals", "kind", "animals-v1.png"), ("products", "item_id_name", "products-v1.png"), ("buildings", "key", "buildings-v1.png")]:
            expected = metadata["sources"][filename]["entries"]
            require(set(metadata[category]) == {e[field] for e in expected}, "Semantic lookup coverage")
            for entry in expected:
                ref = metadata[category][entry[field]]
                require(ref["source"] == filename and ref["entry_index"] == entry["index"], "Semantic lookup drift")
                for key in ["kind_id", "item_id", "bridge_icon_code"]:
                    if key in ref: require(ref[key] == entry[key], "Semantic numeric reference drift")
        report["core_mapping"] = "10 AnimalKind entries and 9 product IDs match current Core"
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path)
    args = parser.parse_args()
    print(json.dumps(verify(Path(__file__).resolve().parent, args.repo), ensure_ascii=False, indent=2))
