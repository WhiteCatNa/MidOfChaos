# Coastal sample, 2026-10-28

Selected, unmodified originals from the existing `gen/hd` candidate set. No new generation request was made. These files are copied into the tracked art directory so the playable sample does not depend on the ignored generation cache.

`Render.cpp` decodes chroma-key backgrounds, extracts the reviewed cells, and keeps each sprite's own aspect ratio at load time. The source PNGs remain unchanged. Buildings use explicit door anchors rather than a uniform cell centre.

- bld_fishmonger: one shop; door anchor 0.78 across its cropped width.
- bld_cottage: one cottage; centre door.
- bld_restaurant: one restaurant; centre entrance.
- plants: 5 columns × 2 rows; sample uses top-row shrub, reeds, flowers and tree.
- props_a / props_b: 4 columns × 2 rows; only reviewed coastal prop cells are used.

This is the first playable district sample. The remaining cast and locations retain the established atlases.

## Runtime integration — 2026-11-02

The three buildings now render at their original aspect ratios and use the shared
shop/home/saloon interaction points as door anchors. Reviewed plants frame their
yards. Buildings, these plants and characters sort by foot position; a building
or plant fades while covering the player. Other districts retain the old atlas.

`regions.inc` contains exceptions to the nominal sheet grid, in original
1536×1024 coordinates. The tree extends left of column 4; the swallow wings reach
into the boat and lantern cells. Both `LoadCoastalPiece` and `check_art.py` read
these exact regions. The source PNGs are unchanged. Missing coastal textures
fall back to the established building/reed/prop atlas.

`intertidal --shots` includes matching-camera clear, dusk, rain, night, expanded
forecast, player-occlusion and long-notification views (`coastal_*.png`). The HUD forecast defaults
to collapsed; press T or click the tide card once the forecast is unlocked.


## Village and cast integration — 2026-11-02, second pass

The reviewed originals now also include boatyard, scholar/lab, thatched hut and
lighthouse buildings; `wo_struct_a/b` and `wo_small` supply common farm structures,
work furniture and animals. Seven main buildings and exterior objects use the
same foot-position draw queue. Indoor architecture and many late-game markers
still use the previous atlas; this is not a full-map replacement.

Each `npc_a/b/c/d` sheet contains seven characters in a 4×2 grid (the last cell is
blank). Runtime IDs 0–27 map sheet-by-sheet without selecting a blank eighth
cell. NPCs share a source-pixel scale so children remain shorter. The three walk
sheets are loaded separately. The left sheet changes facing in its second row,
so west uses only the four reviewed top-row poses and east mirrors those poses.
North/south use eight poses each.

Additional `regions.inc` exceptions follow actual silhouettes in the livestock
building sheet, `npc_c`, and the horse/scarecrow/cat row of `wo_small`. Both the
loader and asset checks share those boundaries; originals remain unmodified.

Screenshot coverage now includes `village_east`, `farmyard` and
`coastal_rain_night`, for 46 named scene pairs in total. `--benchmark` provides
repeatable rendering timings without simulation or save writes.


## Interior and landmark pass — 2026-11-02

`props_c/d/e/f.png` are reviewed, unmodified originals copied from the existing
`gen/hd` collection: bed, stove, journal table, storage chest, cupboard, counter,
chair, grain sack, banner, torch, barrel, notice board, fish, shell and awning.
Runtime loads only the reviewed cells. The cupboard and counter require explicit
boundaries in `regions.inc`; the source images are not rewritten.

`landmarks-v3.png` is new art generated for this project with the imagegen skill
and built-in image generation tool, then revised to separate the eight shapes.
Source output: `exec-e29246ed-e34c-4e1f-9365-707514855380.png` (2026-11-02).
It supplies community hall, cinema, trading warehouse, tower, mine cave, waterway
arch, rural bus and quarry. The sheet has real alpha; RGB under transparent pixels
must not be treated as a backdrop. Source spacing is not uniform: `regions.inc`
records the reviewed regions used by both importer and validator. Alpha below
26/255 is discarded by both, matching the renderer's .1 alpha-border threshold.
Original art is preserved. The first, crowded draft is kept only in the local
build backup and is not a runtime asset.

Furniture and characters now share indoor foot-position sorting; plaster walls,
wood floors, indigo textiles and open thresholds define the rooms. Interactive
furniture and exterior landmarks remain anchored to shared simulation places.
The workshop and specimen entrance are attached awning stalls because their
existing interaction coordinates sit beside the boatyard and scholar's house.

`--shots` now exports 64 named scene pairs, including furnished rooms, exterior
landmarks, normal/full/empty inventory, and inventory at 960×540 and 1920×1080.
