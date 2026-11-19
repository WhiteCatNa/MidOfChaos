# Coastal village building candidates

Three original transparent imagegen outputs; originals preserved byte for byte. `home-v2.png`, `shop-v3.png`, `saloon-v2.png` share warm lime plaster, stone footings, grey tiled eaves and dark wooden doors. The shop door is right-offset to match the existing visual anchor. Existing farm-v4 art remains the fallback.

Art.gd applies the existing hard-alpha/palette/nearest pipeline, then fits each candidate uniformly inside its original 92×88, 98×88, or 98×110 native canvas and bottom-aligns it with transparent padding. This preserves the existing renderer's output dimensions and does not move Core anchors. Earlier wide candidates are retained in the local review cache and are not shipped here. Final door alignment, resulting proportions, consistency, and actual scenes require visual validation. These are not accepted game visuals merely because the asset loads.
