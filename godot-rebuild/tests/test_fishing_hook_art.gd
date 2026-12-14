extends SceneTree
const RefArt := preload("museum_reference.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FISHING_HOOK_ART_FAIL: ", label)
func pixel_sha(image: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(image.get_data())
	return h.finish().hex_encode()
func _initialize() -> void:
	var art = load("res://Art.gd").new()
	var barbed: Texture2D = art.item(152)
	var quality: Texture2D = art.item(153)
	var bait: Texture2D = art.item(1)
	check(barbed != null, "barbed loads")
	check(quality != null, "quality loads")
	check(bait != null, "bait loads")
	check(art.item(999) == null, "unknown remains null")
	if barbed != null and quality != null and bait != null:
		var first := barbed.get_image()
		var second := quality.get_image()
		# Verify the archived atlas and the in-game unified palette separately.
		# Both sets are pixel-locked. The old hooks have different silhouettes.
		var original := RefArt.archive()
		var old_first := RefArt.original_icon(original,152).get_image()
		var old_second := RefArt.original_icon(original,153).get_image()
		check(old_first.get_size() == Vector2i(17,24), "barbed source size")
		check(old_second.get_size() == Vector2i(16,24), "quality source size")
		check(pixel_sha(old_first) == "0f65cc5452cb3383ecd0d764320b0c553d8d7bf220c26ca199c8ddafd273c710", "barbed pixels")
		check(pixel_sha(old_second) == "83d1d48181fafe85e2f6922d703189bddaf5b3cf1abcfd5623b519a4c2902b03", "quality pixels")
		check(pixel_sha(RefArt.original_icon(original,1).get_image()) == "3ed6e8e66c4b6e47548e8a47bef942d63702ef61a6f5c2574a5f9d4b715764f8", "original bait")
		check(first.get_size() == Vector2i(18,24), "barbed native size")
		check(second.get_size() == Vector2i(13,24), "quality native size")
		check(pixel_sha(first)==RefArt.CATALOGUE[152], "barbed inventory pixels")
		check(pixel_sha(second)==RefArt.CATALOGUE[153], "quality inventory pixels")
		check(pixel_sha(bait.get_image())==RefArt.BAIT, "unified bait")
		check(pixel_sha(first) != pixel_sha(second), "hooks differ")
		for img: Image in [first,second]:
			var transparent := false
			var opaque := false
			var binary := true
			for y: int in range(img.get_height()):
				for x: int in range(img.get_width()):
					var a := img.get_pixel(x,y).a8
					transparent = transparent or a == 0
					opaque = opaque or a == 255
					binary = binary and (a == 0 or a == 255)
			check(transparent and opaque and binary, "visible icon with transparent binary alpha")
	print("FISHING_HOOK_ART checks=",checks," failures=",failures)
	quit(1 if failures else 0)
