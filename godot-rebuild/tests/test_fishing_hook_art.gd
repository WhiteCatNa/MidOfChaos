extends SceneTree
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
		check(first.get_size() == Vector2i(17,24), "barbed native size")
		check(second.get_size() == Vector2i(16,24), "quality native size")
		check(pixel_sha(first) == "0f65cc5452cb3383ecd0d764320b0c553d8d7bf220c26ca199c8ddafd273c710", "barbed pixels")
		check(pixel_sha(second) == "83d1d48181fafe85e2f6922d703189bddaf5b3cf1abcfd5623b519a4c2902b03", "quality pixels")
		check(pixel_sha(bait.get_image()) == "3ed6e8e66c4b6e47548e8a47bef942d63702ef61a6f5c2574a5f9d4b715764f8", "bait unchanged from base")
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
