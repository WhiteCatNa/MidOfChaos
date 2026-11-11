extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("MUSEUM_ART_FAIL: ",label)
func digest(image: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(image.get_data())
	return h.finish().hex_encode()
func _initialize() -> void:
	var art = load("res://Art.gd").new()
	var textures: Array = [art.building("museum"),art.building("smith"),art.museum_case(0),art.museum_case(1),art.anvil()]
	var sizes := [Vector2i(86,88),Vector2i(95,88),Vector2i(36,46),Vector2i(34,46),Vector2i(29,30)]
	var hashes := ["5061d48f7f03db973ba8701fde9e60f1ccc589644d22ad2cb85cf4cdafe9f829","daa097ef6d498a7ee5461943080e0d00b82de33a3a47888919cdb23fe5576ad2","d57d200bcf7717089eecbd70967cb0517276e3156d8e2e7b153688604853a381","563cdfab91a43d2c4026f6d056756d79ff9dbb1e90f11ea309ee598433fee64c","a1412871724f38c5dbbfb7827f7e6b7914bdea47d175846fd8481c2215e21184"]
	for i: int in range(textures.size()):
		var tex: Texture2D = textures[i]
		check(tex != null,"texture %d exists" % i)
		if tex == null: continue
		var im := tex.get_image()
		check(im.get_size() == sizes[i],"dimensions %d" % i)
		check(digest(im) == hashes[i],"RGBA matches source %d" % i)
		var transparent := false
		var opaque := false
		var binary := true
		for y: int in range(im.get_height()):
			for x: int in range(im.get_width()):
				var alpha := im.get_pixel(x,y).a8
				transparent = transparent or alpha == 0
				opaque = opaque or alpha == 255
				binary = binary and (alpha == 0 or alpha == 255)
		check(transparent and opaque and binary,"binary transparent texture %d" % i)
	check(art.museum_case(-1)==null and art.museum_case(2)==null,"invalid cabinet returns null")
	var bait: Texture2D = art.item(1)
	check(bait != null and digest(bait.get_image()) == "3ed6e8e66c4b6e47548e8a47bef942d63702ef61a6f5c2574a5f9d4b715764f8","bait unchanged")
	check(art.item(999)==null,"unknown item unchanged")
	print("MUSEUM_ART checks=",checks," failures=",failures)
	quit(1 if failures else 0)
