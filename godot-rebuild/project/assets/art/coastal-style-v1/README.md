# Coastal buildings, warm style v1

`buildings-warm-v1.png` is the coordinator-reviewed source sheet, preserved byte for byte (SHA-256 `e60db69349fda76f36cc1f94c262955cc6862ed34bd012d4759057547358a525`). It is a 1254 × 1254 transparent, four-building sheet. The lower-right building crosses the midpoint; `COASTAL_STYLE_REGIONS` in `Art.gd` is the authoritative set of crop rectangles.

`Art.building` uses the existing palette, alpha cleanup, nearest-neighbour native conversion and cache. The actual output dimensions in pixels are boatyard 110 × 88, hall 66 × 66, movie 66 × 68 and joja 83 × 64. These are source texture dimensions, not proof of placement or interaction alignment in the running game. Keep the old landmark assets until integration accepts the replacement.

Headless regression: `godot --headless --path <project> --script res://test_coastal_style_art.gd` after placing the test in an isolated copy of the project and importing the assets. `godot-rebuild/tests/test_coastal_style_art.gd` is the checked-in test source.
