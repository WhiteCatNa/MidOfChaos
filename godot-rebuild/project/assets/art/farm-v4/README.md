# 16-bit coastal-village art, revision 4

2026-11-06: user explicitly changed the target from detailed painterly sprites to the bright, handcrafted pixel farming-RPG aesthetic of Stardew Valley. These are original village assets made with the built-in ChatGPT image-generation tool; official game screenshots were viewed as style references, not imported as game assets.

## Accepted originals

- `environment.png` SHA256 `4bacd5414550646c6fc5105a31c92cf7db12c012a64b47276517f357c7add0cd`
- `furniture.png` SHA256 `f86c9f86c06bc5146a894bb0235017ea8db949e10e03209eb017253f6c0b4ff2`
- `player.png` SHA256 `48993f74eed2a10a6305a9afcc535e6dc0f7b3bced3335d1c860c6c1c345a176`
- `villagers.png` SHA256 `1c08c0bdd544022076fd34a885d6264ee8b17f52db302492ba72fe4a31fa3b92`
- `environment-summer.png` SHA256 `2267d635eea80c51579f3498b75d29237ce6d7b03b577648e59477b148918586`
- `environment-autumn.png` SHA256 `c5bb1649b74d62c95207b04804c0c4272dd7e8a005c830411c523c3ff3a0780b`
- `environment-winter.png` SHA256 `d676944719fe1abf2fe7fea5dab822dbb39a039cf1307da8695c2fc0b4ee4118`
- `mayor.png` SHA256 `fd4a3adaabf635422971753512dbdc08cf54eb8dc63569e4ec274d3424871d0b`

## Prompt specifications

- `environment.png`: six isolated top-down orthogonal 16-bit sprites in a 3x2 grid. Top row: centered-door fisherman cottage, right-door fish shop (72 percent requested; accepted sprite door measured at 78 percent of its opaque bounds), centered-door tavern. Bottom: spring oak, orange-fruit tree, flowering shrub. Honey wood, terracotta roofs, cream walls, spring greens, upper-left light, dark stepped outlines, simple coarse pixel clusters. A follow-up imagegen background-extraction edit removed the white canvas while preserving the six sprites. Accepted source is that edited PNG, copied intact.
- `player.png`: 4x4 player sheet. Rows south/west/east/north; columns idle/left-step/idle/right-step. Original straw-hat fisherman with blue jacket and satchel; tiny farmer proportions and matching 16-bit palette. The accepted file has 300px frame spacing and a 40px left gutter, so runtime uses measured crop coordinates instead of assuming exact quarter-width cells.
- `villagers.png`: 3x2 atlas of Chen, Zhen, Lin, Qiang, Po and child Lele, using the new player sheet as style reference. Each distinct outfit reflects the existing role: retired fisherman, restaurant owner, biologist, carpenter, neighbor, child. Main sample uses the first five; no new Core NPC ID was created.
- `furniture.png`: 4x3 atlas. Bed/stove/journal table/chest; cupboard/counter/chair/basket; barrel/noticeboard/workbench/orange cat. Same honey wood, blue cloth, tiny pixel geometry and upper-left light.
- Seasonal environment edits (2026-11-07): use the accepted `environment.png` as the imagegen reference, preserving all six objects, their 3x2 ordering, orthogonal perspective, door positions, sprite bounds and transparent background. Summer has dense deep-green foliage; autumn has golden, copper and amber leaves; winter has bare branches, snow on trees and roof caps, cool blue snow shadows, and dormant shrubs. Preserve warm walls, timber and terracotta under the seasonal details. These are three built-in ChatGPT imagegen edits, copied intact from results `exec-93a2b725-88b9-48a1-971f-e9af347d95cf`, `exec-2573f020-dfc6-41b2-b17a-5ff96cf2bfd3`, and `exec-eccfdf7a-6833-4106-8ab2-9b7e045038e5`, respectively. Spring continues to use the original atlas.
- `mayor.png` (2026-11-07): one original small grey-haired village elder in a navy coat carrying a ledger; use the accepted villagers as the style reference, with the same top-down perspective, tiny proportions, stepped pixel clusters and transparent background. Built-in ChatGPT imagegen result `exec-a85135bd-8c23-4a9d-a42f-d7648a70f5b2`; copied intact. Runtime uses the existing Core Mayor ID 8 and its actual schedule.

## Runtime import contract

`Art.gd` keeps originals unchanged. It discards alpha below 200 (including generated halos), sets sprite interiors opaque, crops reviewed regions, resamples to small native pixels with nearest-neighbor and remaps colors to one shared 16-bit palette. Main-street sprites use half a world unit per native pixel. Inventory icons are 24px high, core villagers 28px, home/shop 88px and tavern 110px.

All player frames use the same 24x28 output canvas and shared row crop, with a fixed bottom sole baseline. Poses are never independently scaled or centered around their changing opaque bounds. This is essential for preventing visual wobble during walking. `test_art_contract.gd` verifies geometry, visible content, clean alpha and the common palette.

The Core calendar alone selects the four environment atlases. Terrain caches include both seed and season; a new spring rebuilds the same spring ground for that seed. Seasonal sprites retain the same runtime sizes and walkability. Snow covers dry land and roofs; cleared paths and the marine shore remain distinguishable, and the ocean does not become walkable ice. The shared palette includes winter whites/blues and autumn leaf colors; hard-alpha cleanup also removes low-alpha colored haze from generated seasonal originals.

Reference: https://www.stardewvalley.net/media/

Full built-in generation prompts are retained in the originating Codex chat; the specifications above record subjects, order, constraints and intended import use.
