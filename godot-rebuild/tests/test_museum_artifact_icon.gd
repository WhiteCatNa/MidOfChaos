extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("ARTIFACT_ICON_FAIL: ",label)
func digest(img: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(img.get_data())
	return h.finish().hex_encode()
func _initialize() -> void:
	var art = load("res://Art.gd").new()
	var category_sha := "48c32caa271db7dfa910237437ba26fdcfc48a9c613f14509b6be7bc877ce937"
	for id: int in range(161,214):
		var t: Texture2D = art.item(id)
		check(t != null and t.get_size()==Vector2(27,24) and digest(t.get_image())==category_sha,"category id %d" % id)
	var before := {5:"298387fc6dd4c0f91f2cbbadd69f1960a27c1172852f9cae1fdc08c4e57dfb93",16:"2468b3e2f809fc17c795d478de1d55a4b50d806e3aa9d0dc1693fe264281397b",34:"88f000a5d56dd5bdd5e2f37a239ab228967dd0a377c95735e54900ff8b7695e8",152:"0f65cc5452cb3383ecd0d764320b0c553d8d7bf220c26ca199c8ddafd273c710",153:"83d1d48181fafe85e2f6922d703189bddaf5b3cf1abcfd5623b519a4c2902b03"}
	# The 53 mineral entries share icon 5; two legacy entries use 16 and 34.
	for row: int in range(53):
		var t: Texture2D = art.item(5)
		check(t != null and digest(t.get_image())==before[5],"mineral row %d" % row)
	for id: int in [16,34,152,153]:
		var t: Texture2D = art.item(id)
		check(t != null and digest(t.get_image())==before[id],"legacy or hook %d" % id)
	for id: int in [160,214,999]: check(art.item(id)==null,"unknown %d" % id)
	var im: Image = art.item(161).get_image()
	var transparent := false
	var opaque := false
	var binary := true
	for y: int in range(im.get_height()):
		for x: int in range(im.get_width()):
			var a := im.get_pixel(x,y).a8
			transparent = transparent or a == 0
			opaque = opaque or a == 255
			binary = binary and (a == 0 or a == 255)
	check(transparent and opaque and binary,"transparent category image")
	print("ARTIFACT_ICON checks=",checks," failures=",failures)
	quit(1 if failures else 0)
