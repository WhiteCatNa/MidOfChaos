extends SceneTree
const RefArt = preload("museum_reference.gd")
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
	var original_sizes := [Vector2i(86,88),Vector2i(95,88),Vector2i(36,46),Vector2i(34,46),Vector2i(29,30)]
	var original_hashes := ["5061d48f7f03db973ba8701fde9e60f1ccc589644d22ad2cb85cf4cdafe9f829","daa097ef6d498a7ee5461943080e0d00b82de33a3a47888919cdb23fe5576ad2","d57d200bcf7717089eecbd70967cb0517276e3156d8e2e7b153688604853a381","563cdfab91a43d2c4026f6d056756d79ff9dbb1e90f11ea309ee598433fee64c","a1412871724f38c5dbbfb7827f7e6b7914bdea47d175846fd8481c2215e21184"]
	var original=RefArt.archive()
	var filenames:=["museum","smith","artifact-case","mineral-case","anvil"]
	for i: int in range(filenames.size()):
		var source: Texture2D=load("res://assets/art/museum-smith-v1/"+filenames[i]+".png")
		var cut: Texture2D=original._native(source,original_sizes[i].y)
		check(cut.get_image().get_size()==original_sizes[i],"source dimensions "+filenames[i])
		check(digest(cut.get_image())==original_hashes[i],"source pixels "+filenames[i])
	var sizes := [Vector2i(116,85),Vector2i(124,78),Vector2i(44,46),Vector2i(44,46),Vector2i(29,30)]
	var hashes := [
		"d6e8fc18d65c4a78a54c2bba4a8b1f43b27a965b059f6d05c3edcef9a5d9b5a1",
		"e7d7555dfda2f22ef2dad744d49255f57817e21c84cff12c689406f69f9b0ada",
		"01d1d016b748988d1dfe3bf2312bc9ab69eaf167bd22fefe156f12347ee84415",
		"3219e0e1af85394168e2734d0233d855fc8d9cf49deced62ad7cdaa075a4ffd3",
		"ea811b4a4f5b6297d5a0e0ccfcaef51803fbc74f3a06e8319ff637d57d17b992"
	]
	for i: int in range(textures.size()):
		var tex: Texture2D = textures[i]
		check(tex != null,"texture %d exists" % i)
		if tex == null: continue
		var im := tex.get_image()
		check(im.get_size() == sizes[i],"dimensions %d" % i)
		check(digest(im) == hashes[i],"RGBA matches coastal design %d" % i)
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
	var kit:=preload("res://MuseumJoinery.gd").new()
	for mineral: bool in [false,true]:
		var seen:={}
		for number: int in range(1,54):
			var piece:=kit.specimen(mineral,number)
			var code:=digest(piece)
			check(piece.get_size()==Vector2i(10,9) and piece.get_used_rect().has_area(),"fits shelf")
			check(not seen.has(code),"distinct accession "+str(number))
			seen[code]=true
			# Compare the mount to a separate lookup of the actual inventory art.
			var item:Texture2D=art.item((10100 if mineral else 10000)+number-1)
			if item==null:
				check(false,"missing catalogue illustration "+str(number))
				continue
			var page:=item.get_image()
			var crop:=page.get_region(page.get_used_rect())
			var factor:=minf(10./crop.get_width(),9./crop.get_height())
			crop.resize(roundi(crop.get_width()*factor),roundi(crop.get_height()*factor),Image.INTERPOLATE_NEAREST)
			var start:=Vector2i((10-crop.get_width())/2,9-crop.get_height())
			check(digest(piece.get_region(Rect2i(start,crop.get_size())))==digest(crop),"same accession as catalogue "+str(number))
		check(kit.specimen(mineral,0)==null and kit.specimen(mineral,54)==null,"reject unknown specimen")
	check(digest(RefArt.original_icon(original,1).get_image())==RefArt.BAIT_OLD,"source bait")
	var bait: Texture2D = art.item(1)
	check(bait != null and digest(bait.get_image()) == RefArt.BAIT,"current bait")
	check(art.item(999)==null,"unknown item unchanged")
	print("MUSEUM_ART checks=",checks," failures=",failures)
	quit(1 if failures else 0)
