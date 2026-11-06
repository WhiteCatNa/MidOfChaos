# ChatGPT-generated inventory art — 2026-11-06

Built-in `image_gen` was used for all three atlases; no API/CLI fallback. These are the accepted project originals, not UI mockups. The tool atlas references the item atlas for style. Originals were copied intact from Codex generated_images; runtime decoding discards alpha below26/255 and crops each reviewed cell.

## items.png

SHA256: `207592ccd155cf45dde7c0c4ca2f05ae8acd154ac81b3ed4f0ff9c239f991b39`

Prompt specification:

Create a production-ready inventory icon sprite atlas for a cozy Chinese coastal fishing-village 2D game named 潮间带. Exactly 12 separate objects in an even 4-column by 3-row transparent grid. Row 1: closed cream clam shell; pink bait worms; three baby clam shells; ochre seed packet with two green leaves. Row 2: tied cut firewood; three grey stones; stacked wooden planks; jade seaweed. Row 3: silver blue coastal fish; brown ceramic rice-wine flask; pale ceramic teacup with green tea; brass coins. Exquisite hand-painted pixel-art, clean stepped edges, ochre highlights, selective brown outlines, short shadows, restrained teal accents, lighting from upper left. Equal detail scale, recognizable at32/48px, clear padding. No labels, numbers, frames, 3D, blur or magenta; real alpha.

## tools.png

SHA256: `41a493735ba11043c24ddd90964b1cb0585d909a8f2a09f6cd68c3d7eac071ec`

Prompt specification:

Use items.png only as style reference; NEW transparent 2x2 atlas. Top-left bamboo staff with bound grip and no fishing line; top-right bamboo fishing rod with reel, fine line and hook; bottom-left wooden-handled iron hoe; bottom-right weathered pale teal watering can. Same hand-painted pixel treatment, ochre/brown/teal palette and upper-left lighting. Complete centered objects, equal scale, clear padding, no labels, frames, hands, scenery, blur or photorealism; true alpha.

items.png: 4 columns ×3 rows, IDs0–11 in row order. tools.png:2×2, display IDs12 staff/13 rod/14 hoe/15 can; original WeaponPole item uses the staff. No new gameplay item IDs were invented. Final prompts above preserve the production specification; the complete tool-call wording is retained in the originating Codex chat.

## seafood.png

Built-in image_gen, using items.png as the visual style reference. Eight icons in an even4×2 transparent grid: top row starfish/crab/oyster/sea snail; bottom row sea urchin/octopus/razor clam/flower clam. Same hand-painted pixel edges, upper-left light, selective brown outline, warm ochre and teal palette, clear padding and readable32/48px silhouettes; no text, frames, 3D or blur. Display IDs16–23 in row order, mapped to the actual named harvests.

SHA256: `3836b44a3633a7a2b359f6bdc297b972447a7b2abc33468bc17346ffe260f223`
