extends "test_art_contract.gd"
## Species should read distinctly in receipts, in the basket and in hand.
## Includes four shore finds and deluxe bait after the catalogue.
func _initialize() -> void:
	var art := preload("res://Art.gd").new()
	var palette := {}
	for value: String in art.PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8 << 16) | (color.g8 << 8) | color.b8] = true
	var full := {}
	var carried := {}
	for i: int in range(50):
		var key := 9000+i
		var tex := art.item(key)
		var detail := art.item_small(key)
		var desc := "catch %d" % i
		check_pixels(tex,desc,palette)
		check_pixels(detail,desc+" carried",palette)
		if not tex or not detail: continue
		check(tex.get_size() == Vector2(24,24) and detail.get_height() == 10,desc+" scales")
		check(tex == art.item(key) and detail == art.item_small(key),desc+" cache")
		var rect := tex.get_image().get_used_rect()
		check(rect.size.x >= 15 and rect.size.y >= 9,desc+" silhouette")
		var large_hash := tex.get_image().get_data().hex_encode().sha256_text()
		var tiny_hash := detail.get_image().get_data().hex_encode().sha256_text()
		check(not full.has(large_hash),desc+" distinct from "+str(full.get(large_hash)))
		check(not carried.has(tiny_hash),desc+" carried distinct from "+str(carried.get(tiny_hash)))
		full[large_hash] = i
		carried[tiny_hash] = i
	print("CATCH_ART full=",full.size()," carried=",carried.size()," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
