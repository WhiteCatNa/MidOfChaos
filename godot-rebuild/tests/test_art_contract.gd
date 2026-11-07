extends SceneTree
## Visual movement depends on stable frame geometry, opaque pixel interiors and
## one native resolution. These checks guard atlas recuts and import changes.
var failures := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("ART_FAIL: ", message)

func check_pixels(texture: Texture2D, label: String, palette: Dictionary) -> void:
	check(texture != null, label + " exists")
	if texture == null:
		return
	var pixels: Image = texture.get_image()
	var bytes: PackedByteArray = pixels.get_data()
	var binary := true
	var limited := true
	for offset: int in range(0, bytes.size(), 4):
		if bytes[offset + 3] != 0 and bytes[offset + 3] != 255:
			binary = false
		if bytes[offset + 3] == 255:
			var key: int = (int(bytes[offset]) << 16) | (int(bytes[offset + 1]) << 8) | int(bytes[offset + 2])
			if not palette.has(key):
				limited = false
	check(binary, label + " has clean binary alpha")
	check(limited, label + " uses the shared pixel palette")
	check(pixels.get_used_rect().has_area(), label + " has visible content")

func _initialize() -> void:
	var art = preload("res://Art.gd").new()
	var palette: Dictionary = {}
	for value: String in art.PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8 << 16) | (color.g8 << 8) | color.b8] = true
	for direction: float in [PI * 0.5, PI, 0.0, -PI * 0.5]:
		var first: PackedByteArray
		for frame: int in range(4):
			var texture: Texture2D = art.player(direction, frame).texture
			var label := "player %s/%d" % [direction, frame]
			check_pixels(texture, label, palette)
			if texture == null:
				continue
			check(texture.get_size() == Vector2(24, 28), label + " keeps a fixed frame canvas")
			var pixels: Image = texture.get_image()
			var bounds: Rect2i = pixels.get_used_rect()
			check(bounds.end.y == 28, label + " keeps soles on the shared baseline")
			check(bounds.position.x >= 2 and bounds.end.x <= 22, label + " does not clip swing poses")
			if frame == 0:
				first = pixels.get_data()
			if frame == 1:
				check(first != pixels.get_data(), label + " retains a real walk pose")
	for index: int in range(24):
		var texture: Texture2D = art.item(index)
		check_pixels(texture, "inventory %d" % index, palette)
		if texture != null:
			check(texture.get_height() == 24, "Inventory has one native icon height")
	for key: String in ["home", "shop", "saloon"]:
		check_pixels(art.building(key), key, palette)
	for index: int in range(5):
		check_pixels(art.npc(index), "villager %d" % index, palette)
	for index: int in [0,1,2,3,4,5,6,7,10,11]:
		check_pixels(art.furniture(index), "furniture %d" % index, palette)
	check_pixels(art.pet(), "cat", palette)
	check_pixels(art.workbench(), "workbench", palette)
	check_pixels(art.npc(8), "village mayor", palette)
	for season: int in range(4):
		art.set_season(season)
		for key: String in ["home", "shop", "saloon"]:
			check_pixels(art.building(key), "%s season %d" % [key,season], palette)
		for index: int in [0,1,2,3,4]:
			check_pixels(art.plant(index), "plant %d season %d" % [index,season], palette)
	check(art.item(-1) == null, "Empty slots stay empty")
	var silhouettes: Dictionary = {}
	for id: int in range(1,31):
		var texture: Texture2D = art.crop(id)
		check_pixels(texture,"crop %d" % id,palette)
		check_pixels(art.seed_packet(id),"seed packet %d" % id,palette)
		if texture != null:
			check(texture.get_height()==24,"Crop icons share native 24px height")
			var signature := str(texture.get_image().get_data())
			check(not silhouettes.has(signature),"Crop has its own image instead of a shared placeholder")
			silhouettes[signature] = true
	for id: int in range(9):
		check_pixels(art.farm_prop(id),"farm prop %d" % id,palette)
	for id: int in range(15):
		check_pixels(art.machine(id),"machine or product %d" % id,palette)
	for family: String in ["mine_prop","mine_creature","mine_weapon"]:
		var mine_signatures: Dictionary = {}
		for id: int in range(12):
			var texture: Texture2D = art.call(family,id)
			check_pixels(texture,"%s %d" % [family,id],palette)
			if texture != null:
				check(texture.get_height()==24,"Mine assets keep 24px native height")
				var signature := str(texture.get_image().get_data())
				check(not mine_signatures.has(signature),"Every mine sprite has its own silhouette")
				mine_signatures[signature] = true
	art = null
	print("ART_CONTRACT checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
