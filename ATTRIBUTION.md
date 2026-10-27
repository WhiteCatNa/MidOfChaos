# Attribution

Pixel tiles, buildings, characters, and props in `assets/art/` are generated for 《潮间带》 via an OpenAI-compatible image API (`gpt-image-2` fallback) and sliced into runtime atlases. Kenney CC0 packs remain under `assets/art/vendor/` as a layout reference. Original programmer-art generators remain in `assets/art/gen_art.py` but are not used at runtime.

Rebuild generated atlases (requires `MX_API_KEY`):

```bash
MX_API_KEY=... python3 assets/art/gen_mx.py terrain buildings actors props
```

Re-slice existing `assets/art/gen/*_raw.png` without calling the API (corner flood-fill, opaque ground tiles):

```bash
python3 assets/art/gen_mx.py --slice
```

Validate atlas dimensions, opaque terrain edges, all 32 player frames, and
the 28 runtime NPC slots before launching the game:

```bash
python3 tools/check_art.py
```

No Stardew Valley, ConcernedApe, or other commercial IP assets are included.

## Kenney — Roguelike/RPG pack (1,700+ tiles)

- Author: Kenney Vleugels (www.kenney.nl), 16×16 conversion by Lynn Evers
- License: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- Source: https://opengameart.org/content/roguelikerpg-pack-1700-tiles
- Files kept: `assets/art/vendor/roguelike/`

## Kenney — Roguelike Character pack

- Author: Kenney Vleugels (www.kenney.nl)
- License: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- Source: https://opengameart.org/content/roguelike-character-pack
- Files kept: `assets/art/vendor/chars/`

Credit “Kenney.nl” is appreciated, not required. No Stardew Valley, ConcernedApe, or other commercial IP assets are included.

## Kenney — RPG Audio (SFX)

- Author: Kenney Vleugels (www.kenney.nl)
- License: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- Source: https://opengameart.org/content/50-rpg-sound-effects
- Files used: `assets/audio/pickup.ogg` (handleCoins), `door.ogg` (doorOpen_1), `till.ogg` (chop), `fest.ogg` (metalClick)

## qubodup — Two Simple Game Music Loops

- Author: qubodup
- License: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- Source: https://opengameart.org/content/two-simple-game-music-loops
- File used: `assets/audio/village.ogg` (levelmusicloop-tigrun)

Style notes for generated houses/furniture: `assets/art/STYLE_AUDIT.md`.

Rebuild atlases after changing vendor files:

```bash
python3 assets/art/compose_art.py
```
