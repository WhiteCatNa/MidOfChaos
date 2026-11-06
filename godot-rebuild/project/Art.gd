extends RefCounted
class_name SampleArt
## Runtime sprite extraction. Originals remain intact; game-ready pieces are
## keyed, tightly cropped and cached once, with the same reviewed regions as C++.

const BASE: String = "res://assets/art/coastal-v2/"
var _images: Dictionary = {}
var _pieces: Dictionary = {}
var _regions: Dictionary = {}
var _regions_loaded: bool = false

func piece(file: String, columns: int = 1, rows: int = 1, column: int = 0, row: int = 0) -> Texture2D:
	var cache_key: String = "%s:%d:%d:%d:%d" % [file, columns, rows, column, row]
	if _pieces.has(cache_key):
		return _pieces[cache_key] as Texture2D
	_load_regions()
	var path: String = file if file.begins_with("res://") else BASE + file
	var original: Image = _source(path)
	if original == null:
		return null
	var width: int = original.get_width()
	var height: int = original.get_height()
	var rect: Rect2i = Rect2i(column * width / columns, row * height / rows, (column + 1) * width / columns - column * width / columns, (row + 1) * height / rows - row * height / rows)
	var region_key: String = "%s:%d:%d" % [file.trim_prefix("coastal-v2/"), column, row]
	if _regions.has(region_key):
		var source_rect: Rect2i = _regions[region_key]
		var left: int = source_rect.position.x * width / 1536
		var top: int = source_rect.position.y * height / 1024
		var right: int = source_rect.end.x * width / 1536
		var bottom: int = source_rect.end.y * height / 1024
		rect = Rect2i(left, top, right - left, bottom - top)
	rect = rect.intersection(Rect2i(0, 0, width, height))
	if not rect.has_area():
		return null
	var image: Image = original.get_region(rect)
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	for i: int in range(0, data.size(), 4):
		var r: int = data[i]
		var g: int = data[i + 1]
		var b: int = data[i + 2]
		if data[i + 3] < 26 or (r > 175 and b > 150 and g < 110 and r > g + 70 and b > g + 70):
			data[i] = 0
			data[i + 1] = 0
			data[i + 2] = 0
			data[i + 3] = 0
	image = Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
	var used: Rect2i = image.get_used_rect()
	if not used.has_area():
		return null
	image = image.get_region(used)
	var result: ImageTexture = ImageTexture.create_from_image(image)
	_pieces[cache_key] = result
	return result

func _source(path: String) -> Image:
	if _images.has(path):
		return _images[path] as Image
	if not ResourceLoader.exists(path):
		push_warning("Missing coastal art: " + path)
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		image.decompress()
	_images[path] = image
	return image

func _load_regions() -> void:
	if _regions_loaded:
		return
	_regions_loaded = true
	var path: String = BASE + "regions.inc"
	if not FileAccess.file_exists(path):
		return
	var expression: RegEx = RegEx.new()
	var error: Error = expression.compile('COASTAL_REGION\\("([^\"]+)"\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)')
	if error != OK:
		return
	for match_result: RegExMatch in expression.search_all(FileAccess.get_file_as_string(path)):
		var file: String = match_result.get_string(1).trim_prefix("coastal-v2/")
		var left: int = int(match_result.get_string(4))
		var top: int = int(match_result.get_string(5))
		var right: int = int(match_result.get_string(6))
		var bottom: int = int(match_result.get_string(7))
		_regions["%s:%s:%s" % [file, match_result.get_string(2), match_result.get_string(3)]] = Rect2i(left, top, right - left, bottom - top)

func item(id: int) -> Texture2D:
	if id >= 0 and id < 12:
		return piece("res://assets/art/ui-v3/items.png", 4, 3, id % 4, id / 4)
	# Tool IDs 12..15 are presentation-only; 81 is 20 + ItemId::WeaponPole.
	# Core stores tool tiers independently of inventory, so callers may also use
	# these IDs for a tool HUD without inventing item stacks.
	if id >= 12 and id <= 15:
		var tool_index: int = id - 12
		return piece("res://assets/art/ui-v3/tools.png", 2, 2, tool_index % 2, tool_index / 2)
	if id >= 16 and id <= 23:
		var seafood_index: int = id - 16
		return piece("res://assets/art/ui-v3/seafood.png", 4, 2, seafood_index % 4, seafood_index / 4)
	if id == 81:
		return piece("res://assets/art/ui-v3/tools.png", 2, 2, 0, 0)
	# Bridge reserves 20 + ItemId for named items outside the new common set.
	# Only use a legacy cell when its actual silhouette depicts that item.
	var legacy: Dictionary = {34:47, 44:8, 45:47, 51:10, 52:10, 86:30}
	if legacy.has(id):
		var index: int = int(legacy[id])
		return piece("res://assets/art/props@2x.png", 8, 8, index % 8, index / 8)
	return null

func building(key: String) -> Texture2D:
	var names: Dictionary = {"home":"bld_cottage.png", "shop":"bld_fishmonger.png", "saloon":"bld_restaurant.png", "boatyard":"bld_boatyard.png", "lab":"bld_scholar.png", "hut":"bld_thatch.png", "lighthouse":"bld_lighthouse.png"}
	return piece(str(names.get(key, "bld_cottage.png")))

func furniture(id: int) -> Texture2D:
	var definitions: Array = [["props_c.png", 1, 1], ["props_c.png", 2, 1], ["props_c.png", 3, 1], ["props_d.png", 0, 0], ["props_e.png", 2, 0], ["props_e.png", 3, 0], ["props_e.png", 1, 0], ["props_e.png", 0, 0], ["props_f.png", 0, 1], ["props_f.png", 3, 0], ["props_d.png", 3, 1], ["props_d.png", 1, 0], ["props_f.png", 2, 1], ["props_f.png", 3, 1], ["props_d.png", 2, 0]]
	if id < 0 or id >= definitions.size():
		return null
	var entry: Array = definitions[id]
	return piece(str(entry[0]), 4, 2, int(entry[1]), int(entry[2]))

func npc(id: int) -> Texture2D:
	var safe_id: int = clampi(id, 0, 27)
	return piece("npc_%s.png" % ["a", "b", "c", "d"][safe_id / 7], 4, 2, (safe_id % 7) % 4, (safe_id % 7) / 4)

func player(facing: float, frame: int) -> Dictionary:
	var side: bool = absf(cos(facing)) > absf(sin(facing))
	var mirror: bool = side and cos(facing) > 0.0
	var name: String = "walk_left.png" if side else ("walk_down.png" if sin(facing) >= 0.0 else "walk_up.png")
	var index: int = frame % 4 if side else frame % 8
	return {"texture": piece(name, 4, 2, index % 4, index / 4), "mirror": mirror}

func plant(id: int) -> Texture2D:
	return piece("plants.png", 5, 2, clampi(id, 0, 4), 0)

func prop(id: int) -> Texture2D:
	return piece("props_a.png" if id < 8 else "props_b.png", 4, 2, (id % 8) % 4, (id % 8) / 4)
