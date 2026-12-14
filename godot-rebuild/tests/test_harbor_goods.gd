extends "test_art_contract.gd"
## Keep the non-atlas items covered by Art.item on both full and carried
## scales. Zero is a clam; only negative slots and reserved codes are empty.
func _initialize() -> void:
	var art := preload("res://Art.gd").new()
	var palette := {}
	for value: String in art.PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8 << 16) | (color.g8 << 8) | color.b8] = true
	var goods := [46,49,61,67,68,69,70,74,83,87,96,97,98,103,118,119,127,128,129,
			130,131,132,133,137,138,141,142,148,149,150,155,7016,7140,1001,1002,1003,1004]
	goods.append_array([7023,7031,7032,7062,7068,7088,7120,7123])
	goods.append_array(range(267,413))
	goods.append_array(range(10000,10053))
	goods.append_array(range(10100,10153))
	var seen := {}
	var in_hand := {}
	for key: int in goods:
		var tex := art.item(key)
		var desc := "harbor goods %d" % key
		check_pixels(tex,desc,palette)
		if tex == null: continue
		check(tex.get_size() == Vector2(24,24),desc+" native canvas")
		check(tex == art.item(key),desc+" cached sprite")
		var pixels := tex.get_image()
		var rect := pixels.get_used_rect()
		check(rect.size.x >= 11 and rect.size.y >= 11,desc+" readable silhouette")
		var sig := pixels.get_data().hex_encode().sha256_text()
		check(not seen.has(sig),desc+" distinct from "+str(seen.get(sig)))
		seen[sig] = key
		var detail := art.item_small(key)
		check_pixels(detail,desc+" in hand",palette)
		if not detail: continue
		check(detail.get_height() == 10,desc+" small height")
		if key < 267 or key > 412:
			var miniature := detail.get_image().get_data().hex_encode().sha256_text()
			check(not in_hand.has(miniature),desc+" miniature differs from "+str(in_hand.get(miniature)))
			in_hand[miniature] = key
	for crop: int in range(1,5):
		check(art.seed_packet(crop) == art.item(1000+crop),"bag uses the crop packet")
	for reserved: int in [-1,160,214,999]:
		check(art.item(reserved)==null,"preserves empty and reserved keys")
	check(art.item(2).get_image().get_data() != art.item(7016).get_image().get_data(),"clam seed and oyster spat differ")
	for pair: Array in [[7023,4],[7123,4],[7031,7032],[7062,4014],[7068,4007],[7088,3007],[7120,5100],[7,2029],[7,2030]]:
		for height:int in [10,24]:
			var left: Texture2D=art.item_small(pair[0],height)
			var right: Texture2D=art.item_small(pair[1],height)
			check(left!=null and right!=null and left.get_image().get_data()!=right.get_image().get_data(),"avoid look-alikes %s @%d" % [str(pair),height])
	print("HARBOR_GOODS items=",seen.size()," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
