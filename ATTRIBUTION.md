# Attribution & Third-Party Licenses

《潮间带》（Intertidal / MidOfChaos）采用**代码与素材分离许可**：

- **源代码**（C++17 Core、GDExtension Bridge、GDScript、着色器、构建与测试脚本）：[MIT License](./LICENSE)
- **原创美术、剧情、对话文本与原创编曲素材**：[CC BY-NC-SA 4.0](./LICENSE-ASSETS.md)
- **第三方开源素材与字体**：各自遵循上游许可证（CC0 1.0 / SIL OFL 1.1），清单如下。

No Stardew Valley, ConcernedApe, or other commercial IP assets are included.

---

## Fonts (SIL Open Font License 1.1)

### Fusion Pixel 12px (zh-Hans)
- **Author**: TakWolf ([fusion-pixel-font](https://github.com/TakWolf/fusion-pixel-font))
- **License**: SIL Open Font License 1.1 (OFL-1.1)
- **Files**: `godot-rebuild/project/assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf`
- **License texts**: `godot-rebuild/project/assets/fonts/FusionPixel-LICENSE-*.txt` & `FusionPixel-README.md`

### Noto Sans SC
- **Author**: Google / Adobe ([notofonts/noto-cjk](https://github.com/notofonts/noto-cjk))
- **License**: SIL Open Font License 1.1 (OFL-1.1)
- **Files**: `assets/fonts/NotoSansSC-Regular.otf`, `godot-rebuild/project/assets/fonts/NotoSansSC-Regular.otf`
- **License text**: [assets/fonts/NotoSansSC-OFL.txt](./assets/fonts/NotoSansSC-OFL.txt)

---

## Audio (CC0 1.0 Public Domain)

### Meta Open Sound — Meta Nylon Guitar & Meta Piano
- **Source**: Meta Open Sound
- **License**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Used in**: `godot-rebuild/project/assets/audio/natural-v2/`, `godot-rebuild/project/assets/audio/fishing-v1/`
- **License text**: `godot-rebuild/project/assets/audio/natural-v2/LICENSE-CC0.txt`

### DenisChardonnet / LaSonothèque — *Vagues et Sternes*
- **Source**: https://lasonotheque.org/mer-vagues-moyennes-et-mouettes-s0267.html
- **License**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Used in**: `godot-rebuild/project/assets/audio/natural-sea-v1/shore_real_loop.wav`
- **License text**: `godot-rebuild/project/assets/audio/natural-sea-v1/LICENSE-CC0.txt`

### Kenney — RPG Audio (SFX)
- **Author**: Kenney Vleugels (www.kenney.nl)
- **License**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Source**: https://opengameart.org/content/50-rpg-sound-effects
- **Files used**: `assets/audio/pickup.ogg`, `door.ogg`, `till.ogg`, `fest.ogg`

### qubodup — Two Simple Game Music Loops
- **Author**: qubodup
- **License**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Source**: https://opengameart.org/content/two-simple-game-music-loops
- **File used**: `assets/audio/village.ogg`

---

## Reference Art Packs (CC0 1.0)

### Kenney — Roguelike/RPG pack (1,700+ tiles)
- **Author**: Kenney Vleugels (www.kenney.nl), 16×16 conversion by Lynn Evers
- **License**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Source**: https://opengameart.org/content/roguelikerpg-pack-1700-tiles
- **Files kept**: `assets/art/vendor/roguelike/`

### Kenney — Roguelike Character pack
- **Author**: Kenney Vleugels (www.kenney.nl)
- **License**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Source**: https://opengameart.org/content/roguelike-character-pack
- **Files kept**: `assets/art/vendor/chars/`

---

## Original Pixel Art Pipeline Notes

Pixel tiles, buildings, characters, and props in `assets/art/` and `godot-rebuild/project/assets/art/` are created specifically for 《潮间带》 with unified palette quantization and anchor contracts.

```bash
# Re-slice existing raw atlases without external API calls
python3 assets/art/gen_mx.py --slice

# Validate atlas dimensions, terrain edges, player frames, and NPC slots
python3 tools/check_art.py
```
