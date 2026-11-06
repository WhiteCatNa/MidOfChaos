# 16-bit coastal-village art, revision 4

2026-11-06: user explicitly changed the target from detailed painterly sprites to the bright, handcrafted pixel farming-RPG aesthetic of Stardew Valley. These are original village assets made with the built-in ChatGPT image-generation tool; official game screenshots were viewed as style references, not imported as game assets.

## Accepted originals

- `environment.png` SHA256 `4bacd5414550646c6fc5105a31c92cf7db12c012a64b47276517f357c7add0cd`
- `furniture.png` SHA256 `f86c9f86c06bc5146a894bb0235017ea8db949e10e03209eb017253f6c0b4ff2`
- `player.png` SHA256 `48993f74eed2a10a6305a9afcc535e6dc0f7b3bced3335d1c860c6c1c345a176`
- `villagers.png` SHA256 `1c08c0bdd544022076fd34a885d6264ee8b17f52db302492ba72fe4a31fa3b92`

## Prompt specifications

- `environment.png`: six isolated top-down orthogonal 16-bit sprites in a 3x2 grid. Top row: centered-door fisherman cottage, right-door fish shop (72 percent requested; accepted sprite door measured at 78 percent of its opaque bounds), centered-door tavern. Bottom: spring oak, orange-fruit tree, flowering shrub. Honey wood, terracotta roofs, cream walls, spring greens, upper-left light, dark stepped outlines, simple coarse pixel clusters. A follow-up imagegen background-extraction edit removed the white canvas while preserving the six sprites. Accepted source is that edited PNG, copied intact.
- `player.png`: 4x4 player sheet. Rows south/west/east/north; columns idle/left-step/idle/right-step. Original straw-hat fisherman with blue jacket and satchel; tiny farmer proportions and matching 16-bit palette. The accepted file has 300px frame spacing and a 40px left gutter, so runtime uses measured crop coordinates instead of assuming exact quarter-width cells.
- `villagers.png`: 3x2 atlas of Chen, Zhen, Lin, Qiang, Po and child Lele, using the new player sheet as style reference. Each distinct outfit reflects the existing role: retired fisherman, restaurant owner, biologist, carpenter, neighbor, child. Main sample uses the first five; no new Core NPC ID was created.
- `furniture.png`: 4x3 atlas. Bed/stove/journal table/chest; cupboard/counter/chair/basket; barrel/noticeboard/workbench/orange cat. Same honey wood, blue cloth, tiny pixel geometry and upper-left light.

## Runtime import contract

`Art.gd` keeps originals unchanged. It discards alpha below 200 (including generated halos), sets sprite interiors opaque, crops reviewed regions, resamples to small native pixels with nearest-neighbor and remaps colors to one shared 16-bit palette. Main-street sprites use half a world unit per native pixel. Inventory icons are 24px high, core villagers 28px, home/shop 88px and tavern 110px.

All player frames use the same 24x28 output canvas and shared row crop, with a fixed bottom sole baseline. Poses are never independently scaled or centered around their changing opaque bounds. This is essential for preventing visual wobble during walking. `test_art_contract.gd` verifies geometry, visible content, clean alpha and the common palette.

Reference: https://www.stardewvalley.net/media/

Full built-in generation prompts are retained in the originating Codex chat; the specifications above record subjects, order, constraints and intended import use.
