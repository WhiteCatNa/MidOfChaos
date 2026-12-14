extends RefCounted
## The original PNG sources and six legacy UI icons were reviewed on the
## first 60 colours. Preserve those tests without constraining the new
## native pixel illustrations to the dimensions of downsampled paintings.
const BAIT_OLD := "3ed6e8e66c4b6e47548e8a47bef942d63702ef61a6f5c2574a5f9d4b715764f8"
const BAIT := "3448e94ab457937079b6da9cb0b41efbc306e75aab87fdcfbcb8fb459aab607a"
const CATALOGUE := {
	5:"c1b32c9461667cfddfd0063364f545d2e1424991f0636d57c38e2f12f0a90554",
	16:"78d8106ab36139820c426295e202ebec83e8e09382f9fb659370682bee3ddf1d",
	34:"4a5a1df89f600b23ba8e95a0951ba503d6b8defac5ad24d080239c270de281bb",
	152:"1299e3f1c518244169984166f4a4d9ff714ef1e090c9e9d04833900d38f62ba2",
	153:"eadfc24a093a6e470a8cb1f63e79c1aa992fee2b1ca65f4d9cf80c1a4dd2b1b6",
	161:"f8607ae85c988c17047d5db0f0d3e10079b374cd4c8e5f0dddf531cf67f7499f"
}

static func archive() -> RefCounted:
	var art = preload("res://Art.gd").new()
	art._ensure_palette()
	assert(art.PIXEL_PALETTE[59]=="398b35")
	art._pal_packed.resize(60)
	return art

static func original_icon(art: Variant, code: int) -> Texture2D:
	match code:
		1,5: return art._native(art.piece("res://assets/art/ui-v3/items.png",4,3,code%4,code/4),24)
		16: return art._native(art.piece("res://assets/art/ui-v3/seafood.png",4,2,0,0),24)
		34: return art._native(art.piece("res://assets/art/props@2x.png",8,8,7,5),24)
		152: return art._native(load("res://assets/art/fishing-tackle-v1/barbed.png"),24)
		153: return art._native(load("res://assets/art/fishing-tackle-v1/quality.png"),24)
		161: return art._native(load("res://assets/art/museum-category-v1/artifact-category.png"),24)
	return null
