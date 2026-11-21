extends RefCounted
class_name SampleArt
## Runtime sprite extraction. Originals remain intact; game-ready pieces are
## keyed, tightly cropped and cached once, with the same reviewed regions as C++.

const BASE: String = "res://assets/art/coastal-v2/"
const FARM: String = "res://assets/art/farm-v4/"
const LIVESTOCK: String = "res://assets/art/livestock-v1/"
# One sprite pixel is half a world unit.  The same small native sprites are
# used in the world and the UI, so neither inherits the old illustration scale.
const PIXEL_PALETTE: Array[String] = [
	"271e2d","443039","643d3a","80503d","9b5d3c","b57842","d18e46","e7a94f","f4c66a","f8dc93","fff0bb","fff5d8",
	"453f3d","66605a","8a8170","aba38c","cec4a8","eee2c1","194b3a","28643d","3d803d","5a9b3e","7cb83e","a2ce49","c4e35b",
	"214354","2b5c70","397c94","4c9fb1","78bac7","b2d9da","f5dfb0","e8b780","cf925f","b2744c","963f39","c45139","e7743c","f39544",
	"6e3953","95526b","ba7686","da9c9d","f2c2ac","fcdfc6","313749","4b5364","65758a","8f9ca9","b6c2c4","efeee1",
	"e8f1f5","cbdfea","a9c9e4","82a9d0","f8fbfc","d27833","a44731","1e713b","398b35"
]
var _images: Dictionary = {}
var _pieces: Dictionary = {}
var _regions: Dictionary = {}
var _regions_loaded: bool = false
var _farm_regions: Dictionary = {}
var _farm_regions_loaded := false
var _livestock_regions: Dictionary = {}
var _livestock_regions_loaded := false
var _livestock_cache: Dictionary = {}
var _native_cache: Dictionary = {}
var _piece_native_cache: Dictionary = {}
var _item_cache: Dictionary = {}
var _livestock_animal_by_kind: Dictionary = {}
var _livestock_product_by_icon: Dictionary = {}
var _actor_rows: Dictionary = {}
var _palette: Array[Color] = []
var _pal_packed: PackedInt32Array = PackedInt32Array()
var _color_cache: Dictionary = {}
var _season: int = 0

func set_season(value: int) -> void:
	_season = clampi(value, 0, 3)

func _environment() -> String:
	return ["environment.png", "environment-summer.png", "environment-autumn.png", "environment-winter.png"][_season]

func _hard_image(source: Image) -> Image:
	var pixels: Image = source
	if pixels.get_format() != Image.FORMAT_RGBA8:
		pixels = source.duplicate()
		pixels.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = pixels.get_data()
	for offset: int in range(0, data.size(), 4):
		var a: int = data[offset + 3]
		if a < 200:
			if a != 0 or data[offset] != 0 or data[offset + 1] != 0 or data[offset + 2] != 0:
				data[offset] = 0
				data[offset + 1] = 0
				data[offset + 2] = 0
				data[offset + 3] = 0
		elif a != 255:
			data[offset + 3] = 255
	return Image.create_from_data(pixels.get_width(), pixels.get_height(), false, Image.FORMAT_RGBA8, data)

func _ensure_palette() -> void:
	if not _pal_packed.is_empty():
		return
	for value: String in PIXEL_PALETTE:
		var c := Color(value)
		_palette.append(c)
		_pal_packed.append((c.r8 << 16) | (c.g8 << 8) | c.b8)

func _palette_image(pixels: Image) -> void:
	_ensure_palette()
	var pal_count: int = _pal_packed.size()
	var data: PackedByteArray = pixels.get_data()
	for offset: int in range(0, data.size(), 4):
		if data[offset + 3] == 0:
			continue
		var r8: int = data[offset]
		var g8: int = data[offset + 1]
		var b8: int = data[offset + 2]
		var key: int = (r8 << 16) | (g8 << 8) | b8
		var chosen: int
		if _color_cache.has(key):
			chosen = _color_cache[key]
		else:
			var source := Color8(r8, g8, b8)
			var sr: float = source.r
			var sg: float = source.g
			var sb: float = source.b
			var best: float = INF
			chosen = _pal_packed[0]
			for i: int in range(pal_count):
				var candidate: Color = _palette[i]
				var dr: float = sr - candidate.r
				var dg: float = sg - candidate.g
				var db: float = sb - candidate.b
				var distance: float = dr * dr * 0.9 + dg * dg + db * db * 0.8
				if distance < best:
					best = distance
					chosen = _pal_packed[i]
			_color_cache[key] = chosen
		data[offset] = (chosen >> 16) & 0xff
		data[offset + 1] = (chosen >> 8) & 0xff
		data[offset + 2] = chosen & 0xff
	pixels.set_data(pixels.get_width(), pixels.get_height(), false, Image.FORMAT_RGBA8, data)

func _native_from_image(pixels: Image, height: int) -> Texture2D:
	var used: Rect2i = pixels.get_used_rect()
	if not used.has_area():
		return null
	pixels = pixels.get_region(used)
	var width: int = maxi(1, roundi(float(pixels.get_width()) * float(height) / float(pixels.get_height())))
	pixels.resize(width, height, Image.INTERPOLATE_NEAREST)
	_palette_image(pixels)
	return ImageTexture.create_from_image(pixels)

func _native_from_path(path: String, height: int) -> Texture2D:
	var key := "path:%s:%d" % [path, height]
	if _native_cache.has(key):
		return _native_cache[key] as Texture2D
	var image: Image = _source(path)
	if image == null:
		return null
	var result: Texture2D = _native_from_image(_hard_image(image), height)
	if result != null:
		_native_cache[key] = result
	return result

func _native(texture: Texture2D, height: int) -> Texture2D:
	if texture == null:
		return null
	var key := "%d:%d" % [texture.get_instance_id(), height]
	if _native_cache.has(key):
		return _native_cache[key] as Texture2D
	var result: Texture2D = _native_from_image(_hard_image(texture.get_image()), height)
	if result != null:
		_native_cache[key] = result
	return result

func _resolve_piece_rect(file: String, columns: int, rows: int, column: int, row: int, width: int, height: int) -> Rect2i:
	var rect: Rect2i = Rect2i(column * width / columns, row * height / rows, (column + 1) * width / columns - column * width / columns, (row + 1) * height / rows - row * height / rows)
	if file.begins_with(FARM):
		if not _farm_regions_loaded:
			_farm_regions_loaded = true
			var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(FARM + "regions.json"))
			if decoded is Dictionary: _farm_regions = decoded
		var metadata: Dictionary = _farm_regions.get(file.get_file(), {})
		if not metadata.is_empty():
			var dimensions: Array = metadata.get("source_size", [])
			var bounds: Array = metadata.get("rects", [])
			var index := row * columns + column
			if dimensions.size() != 2 or int(dimensions[0]) != width or int(dimensions[1]) != height or index < 0 or index >= bounds.size():
				push_error("Farm atlas does not match its reviewed regions: " + file)
				return Rect2i()
			var source_bounds: Array = bounds[index]
			rect = Rect2i(int(source_bounds[0]), int(source_bounds[1]), int(source_bounds[2]), int(source_bounds[3]))
	var region_key: String = "%s:%d:%d" % [file.trim_prefix("coastal-v2/"), column, row]
	if _regions.has(region_key):
		var source_rect: Rect2i = _regions[region_key]
		var left: int = source_rect.position.x * width / 1536
		var top: int = source_rect.position.y * height / 1024
		var right: int = source_rect.end.x * width / 1536
		var bottom: int = source_rect.end.y * height / 1024
		rect = Rect2i(left, top, right - left, bottom - top)
	return rect.intersection(Rect2i(0, 0, width, height))

func _piece_native(file: String, columns: int, rows: int, column: int, row: int, height: int) -> Texture2D:
	var cache_key := "%s:%d:%d:%d:%d:%d" % [file, columns, rows, column, row, height]
	if _piece_native_cache.has(cache_key):
		return _piece_native_cache[cache_key] as Texture2D
	_load_regions()
	var path: String = file if file.begins_with("res://") else BASE + file
	var original: Image = _source(path)
	if original == null:
		return null
	var rect: Rect2i = _resolve_piece_rect(file, columns, rows, column, row, original.get_width(), original.get_height())
	if not rect.has_area():
		return null
	var image: Image = original.get_region(rect)
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	for i: int in range(0, data.size(), 4):
		var a: int = data[i + 3]
		if a < 200:
			if a != 0 or data[i] != 0 or data[i + 1] != 0 or data[i + 2] != 0:
				data[i] = 0
				data[i + 1] = 0
				data[i + 2] = 0
				data[i + 3] = 0
		else:
			var r: int = data[i]
			var g: int = data[i + 1]
			var b: int = data[i + 2]
			if r > 175 and b > 150 and g < 110 and r > g + 70 and b > g + 70:
				data[i] = 0
				data[i + 1] = 0
				data[i + 2] = 0
				data[i + 3] = 0
			elif a != 255:
				data[i + 3] = 255
	image = Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
	var result: Texture2D = _native_from_image(image, height)
	if result != null:
		_piece_native_cache[cache_key] = result
	return result

func _farm_piece(file: String, columns: int, rows: int, column: int, row: int, height: int) -> Texture2D:
	return _piece_native(FARM + file, columns, rows, column, row, height)

func piece(file: String, columns: int = 1, rows: int = 1, column: int = 0, row: int = 0) -> Texture2D:
	var cache_key: String = "%s:%d:%d:%d:%d" % [file, columns, rows, column, row]
	if _pieces.has(cache_key):
		return _pieces[cache_key] as Texture2D
	_load_regions()
	var path: String = file if file.begins_with("res://") else BASE + file
	var original: Image = _source(path)
	if original == null:
		return null
	var rect: Rect2i = _resolve_piece_rect(file, columns, rows, column, row, original.get_width(), original.get_height())
	if not rect.has_area():
		return null
	var image: Image = original.get_region(rect)
	if image.get_format() != Image.FORMAT_RGBA8:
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
	if id < 0:
		return null
	if _item_cache.has(id):
		return _item_cache[id] as Texture2D
	var tex: Texture2D = _item_uncached(id)
	_item_cache[id] = tex
	return tex

func _item_uncached(id: int) -> Texture2D:
	if id >= 161 and id <= 213:
		return _native_from_path("res://assets/art/museum-category-v1/artifact-category.png", 24)
	if id == 152:
		return _native_from_path("res://assets/art/fishing-tackle-v1/barbed.png", 24)
	if id == 153:
		return _native_from_path("res://assets/art/fishing-tackle-v1/quality.png", 24)
	var animal_product := livestock_product(id)
	if animal_product != null: return animal_product
	if id >= 5000 and id <= 5011: return mine_prop(id-5000)
	if id >= 5100 and id <= 5111: return mine_creature(id-5100)
	if id >= 6000 and id <= 6011: return mine_weapon(id-6000)
	if id >= 1001 and id <= 1030:
		return seed_packet(id-1000)
	if id >= 2001 and id <= 2030:
		return crop(id-2000)
	if id >= 3000 and id <= 3008:
		return farm_prop(id-3000,24)
	if id == 3010: return _native(furniture(3),24)
	if id >= 4000 and id <= 4014: return machine(id-4000)
	if id >= 0 and id < 12:
		return _piece_native("res://assets/art/ui-v3/items.png", 4, 3, id % 4, id / 4, 24)
	# Tool IDs 12..15 are presentation-only; 81 is 20 + ItemId::WeaponPole.
	# Core stores tool tiers independently of inventory, so callers may also use
	# these IDs for a tool HUD without inventing item stacks.
	if id >= 12 and id <= 15:
		var tool_index: int = id - 12
		return _piece_native("res://assets/art/ui-v3/tools.png", 2, 2, tool_index % 2, tool_index / 2, 24)
	if id >= 16 and id <= 23:
		var seafood_index: int = id - 16
		return _piece_native("res://assets/art/ui-v3/seafood.png", 4, 2, seafood_index % 4, seafood_index / 4, 24)
	if id == 81:
		return _piece_native("res://assets/art/ui-v3/tools.png", 2, 2, 0, 0, 24)
	# Bridge reserves 20 + ItemId for named items outside the new common set.
	# Only use a legacy cell when its actual silhouette depicts that item.
	var legacy: Dictionary = {34:47, 44:8, 45:47, 51:10, 52:10, 86:30}
	if legacy.has(id):
		var index: int = int(legacy[id])
		return _piece_native("res://assets/art/props@2x.png", 8, 8, index % 8, index / 8, 24)
	return null

func _load_livestock() -> void:
	if _livestock_regions_loaded: return
	_livestock_regions_loaded = true
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIVESTOCK + "regions.json"))
	if decoded is Dictionary and int(decoded.get("schema_version",0)) == 1:
		_livestock_regions = decoded
		var animals: Dictionary = _livestock_regions.get("animals", {})
		for k: String in animals:
			_livestock_animal_by_kind[int(animals[k].get("kind_id", -1))] = k
		var products: Dictionary = _livestock_regions.get("products", {})
		for k: String in products:
			_livestock_product_by_icon[int(products[k].get("bridge_icon_code", -1))] = k
	else:
		push_warning("Livestock atlas metadata is missing or invalid")

func _livestock_entry(category: String, key: String) -> Dictionary:
	_load_livestock()
	var lookup: Dictionary = (_livestock_regions.get(category,{}) as Dictionary).get(key,{})
	if lookup.is_empty(): return {}
	var source_name := str(lookup.get("source",""))
	var source: Dictionary = (_livestock_regions.get("sources",{}) as Dictionary).get(source_name,{})
	var entries: Array = source.get("entries",[])
	var index := int(lookup.get("entry_index",-1))
	if index < 0 or index >= entries.size(): return {}
	return {"lookup":lookup,"source":source,"entry":entries[index]}

func _livestock_piece(category: String, key: String) -> Dictionary:
	var cache_key := category + ":" + key
	if _livestock_cache.has(cache_key): return _livestock_cache[cache_key]
	var record := _livestock_entry(category,key)
	if record.is_empty(): return {}
	var metadata: Dictionary = record.entry
	var source: Dictionary = record.source
	var image := _source(LIVESTOCK + str(source.get("path","")))
	if image == null: return {}
	var dimensions: Array = source.get("source_size",[])
	var bounds: Array = metadata.get("source_rect_xywh",[])
	if dimensions.size()!=2 or bounds.size()!=4 or image.get_width()!=int(dimensions[0]) or image.get_height()!=int(dimensions[1]):
		push_error("Livestock atlas does not match reviewed regions: " + key)
		return {}
	var rect := Rect2i(int(bounds[0]),int(bounds[1]),int(bounds[2]),int(bounds[3]))
	if not Rect2i(0,0,image.get_width(),image.get_height()).encloses(rect) or not rect.has_area(): return {}
	var pixels := _hard_image(image.get_region(rect))
	var result: Dictionary = {}
	if category == "animals":
		var canvas: Array = metadata.get("native_canvas",[])
		var feet: Array = metadata.get("native_feet",[])
		if canvas.size()!=2 or feet.size()!=2: return {}
		var height := int(metadata.get("native_content_height",0))
		if height<=0: return {}
		var width := maxi(1,roundi(float(pixels.get_width())*height/float(pixels.get_height())))
		var offset := Vector2i(floori((float(canvas[0])-width)*0.5),roundi(float(feet[1])+1-height))
		if offset.x<0 or offset.y<0 or offset.x+width>int(canvas[0]) or offset.y+height>int(canvas[1]): return {}
		pixels.resize(width,height,Image.INTERPOLATE_NEAREST)
		_palette_image(pixels)
		var fixed := Image.create(int(canvas[0]),int(canvas[1]),false,Image.FORMAT_RGBA8)
		fixed.blit_rect(pixels,Rect2i(0,0,width,height),offset)
		result = {"texture":ImageTexture.create_from_image(fixed),"feet":Vector2(float(feet[0]),float(feet[1])+1),"canvas":Vector2i(int(canvas[0]),int(canvas[1]))}
	elif category == "buildings":
		var size: Array = metadata.get("native_size",[])
		if size.size()!=2 or int(size[0])<=0 or int(size[1])<=0: return {}
		pixels.resize(int(size[0]),int(size[1]),Image.INTERPOLATE_NEAREST)
		_palette_image(pixels)
		result = {"texture":ImageTexture.create_from_image(pixels),"anchor":float(metadata.get("door_anchor_fraction_x",0.5))}
	else:
		var max_size: Array = metadata.get("native_max_bounds",[])
		if max_size.size()!=2: return {}
		var scale := minf(float(max_size[0])/pixels.get_width(),float(max_size[1])/pixels.get_height())
		pixels.resize(maxi(1,roundi(pixels.get_width()*scale)),maxi(1,roundi(pixels.get_height()*scale)),Image.INTERPOLATE_NEAREST)
		_palette_image(pixels)
		result = {"texture":ImageTexture.create_from_image(pixels)}
	_livestock_cache[cache_key] = result
	return result

func livestock_animal(kind: int) -> Dictionary:
	_load_livestock()
	var key: Variant = _livestock_animal_by_kind.get(kind, null)
	if key is String:
		return _livestock_piece("animals", key)
	return {}

func livestock_building(key: String) -> Dictionary:
	return _livestock_piece("buildings",key)

func livestock_product(icon: int) -> Texture2D:
	_load_livestock()
	var key: Variant = _livestock_product_by_icon.get(icon, null)
	if key is String:
		return _livestock_piece("products", key).get("texture") as Texture2D
	return null

func mine_prop(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 11: return null
	return _farm_piece("mine-props-v1.png",4,3,index%4,index/4,height)

func mine_creature(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 11: return null
	return _farm_piece("mine-creatures-v1.png",4,3,index%4,index/4,height)

func mine_weapon(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 11: return null
	return _farm_piece("mine-weapons-v1.png",4,3,index%4,index/4,height)

func crop(id: int, height: int = 24) -> Texture2D:
	if id < 1 or id > 30: return null
	var index := id-1
	return _farm_piece("crops-v1.png",6,5,index%6,index/6,height)

func farm_prop(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 8: return null
	return _farm_piece("farm-props-v1.png",3,3,index%3,index/3,height)

func machine(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 14: return null
	return _farm_piece("farm-machines-v1.png",5,3,index%5,index/5,height)

func seed_packet(crop_id: int) -> Texture2D:
	var key := "seed-packet:%d" % crop_id
	if _native_cache.has(key): return _native_cache[key]
	var packet := farm_prop(2,24)
	var badge := crop(crop_id,12)
	if packet == null or badge == null: return null
	var pixels := Image.create(28,24,false,Image.FORMAT_RGBA8)
	pixels.fill(Color.TRANSPARENT)
	pixels.blend_rect(packet.get_image(),Rect2i(Vector2i.ZERO,packet.get_size()),Vector2i(0,0))
	var badge_image := badge.get_image()
	pixels.blend_rect(badge_image,Rect2i(Vector2i.ZERO,badge_image.get_size()),Vector2i(28-badge_image.get_width(),12))
	var texture := ImageTexture.create_from_image(pixels)
	_native_cache[key] = texture
	return texture

func building(key: String) -> Texture2D:
	if key == "museum":
		return _native_from_path("res://assets/art/museum-smith-v1/museum.png", 88)
	if key == "smith":
		return _native_from_path("res://assets/art/museum-smith-v1/smith.png", 88)
	var rebuilt: Dictionary = {"home":0, "shop":1, "saloon":2}
	if rebuilt.has(key):
		return _farm_piece(_environment(), 3, 2, int(rebuilt[key]), 0, 110 if key == "saloon" else 88)
	var names: Dictionary = {"home":"bld_cottage.png", "shop":"bld_fishmonger.png", "saloon":"bld_restaurant.png", "boatyard":"bld_boatyard.png", "lab":"bld_scholar.png", "hut":"bld_thatch.png", "lighthouse":"bld_lighthouse.png"}
	return _piece_native(str(names.get(key, "bld_cottage.png")), 1, 1, 0, 0, 88)

func furniture(id: int) -> Texture2D:
	var rebuilt: Dictionary = {0:0, 1:1, 2:2, 3:3, 4:4, 5:5, 6:6, 7:7, 10:8, 11:9}
	if rebuilt.has(id):
		var index: int = int(rebuilt[id])
		var heights: Array[int] = [54,42,32,30,46,50,26,22,26,34,30,22]
		return _farm_piece("furniture.png", 4, 3, index % 4, index / 4, heights[index])
	var definitions: Array = [["props_c.png", 1, 1], ["props_c.png", 2, 1], ["props_c.png", 3, 1], ["props_d.png", 0, 0], ["props_e.png", 2, 0], ["props_e.png", 3, 0], ["props_e.png", 1, 0], ["props_e.png", 0, 0], ["props_f.png", 0, 1], ["props_f.png", 3, 0], ["props_d.png", 3, 1], ["props_d.png", 1, 0], ["props_f.png", 2, 1], ["props_f.png", 3, 1], ["props_d.png", 2, 0]]
	if id < 0 or id >= definitions.size():
		return null
	var entry: Array = definitions[id]
	return _piece_native(str(entry[0]), 4, 2, int(entry[1]), int(entry[2]), 30)

func museum_case(cabinet: int) -> Texture2D:
	if cabinet == 0:
		return _native_from_path("res://assets/art/museum-smith-v1/artifact-case.png", 46)
	if cabinet == 1:
		return _native_from_path("res://assets/art/museum-smith-v1/mineral-case.png", 46)
	return null

func anvil() -> Texture2D:
	return _native_from_path("res://assets/art/museum-smith-v1/anvil.png", 30)

func workbench() -> Texture2D:
	return _farm_piece("furniture.png", 4, 3, 2, 2, 30)

func pet() -> Texture2D:
	return _farm_piece("furniture.png", 4, 3, 3, 2, 22)

func npc(id: int) -> Texture2D:
	if id == 8:
		return _farm_piece("mayor.png", 1, 1, 0, 0, 28)
	if id >= 0 and id < 5:
		return _farm_piece("villagers.png", 3, 2, id % 3, id / 3, 28)
	if id == 21:
		return _farm_piece("villagers.png", 3, 2, 2, 1, 22)
	var safe_id: int = clampi(id, 0, 27)
	return _piece_native("npc_%s.png" % ["a", "b", "c", "d"][safe_id / 7], 4, 2, (safe_id % 7) % 4, (safe_id % 7) / 4, 28)

func player(facing: float, frame: int) -> Dictionary:
	var side: bool = absf(cos(facing)) > absf(sin(facing))
	var row: int = (2 if cos(facing) > 0.0 else 1) if side else (0 if sin(facing) >= 0.0 else 3)
	var column: int = posmod(frame, 4)
	var cache_key := "actor:%d:%d" % [row, column]
	if _native_cache.has(cache_key):
		return {"texture":_native_cache[cache_key], "mirror":false}
	# The generated sheet uses 300px spacing with a 40px left gutter. Uniform
	# row crops preserve the same body axis and sole baseline for all four poses;
	# independently fitting each pose to its opaque bounds causes visible wobble.
	if not _actor_rows.has(row):
		var original: Image = _source(FARM + "player.png")
		if original == null:
			return {"texture":null, "mirror":false}
		var cells: Array[Image] = []
		var shared: Rect2i = Rect2i()
		for index: int in range(4):
			var cell: Image = _hard_image(original.get_region(Rect2i(40 + index * 300, row * 300, 300, 300)))
			cells.append(cell)
			var used: Rect2i = cell.get_used_rect()
			shared = shared.merge(used) if shared.has_area() else used
		_actor_rows[row] = {"cells":cells, "crop":shared}
	var definition: Dictionary = _actor_rows[row]
	var pixels: Image = (definition["cells"][column] as Image).get_region(definition["crop"])
	var width: int = maxi(1, roundi(float(pixels.get_width()) * 26.0 / float(pixels.get_height())))
	pixels.resize(width, 26, Image.INTERPOLATE_NEAREST)
	_palette_image(pixels)
	var canvas: Image = Image.create(24, 28, false, Image.FORMAT_RGBA8)
	canvas.fill(Color.TRANSPARENT)
	canvas.blit_rect(pixels, Rect2i(0, 0, width, 26), Vector2i((24 - width) / 2, 2))
	var texture: ImageTexture = ImageTexture.create_from_image(canvas)
	_native_cache[cache_key] = texture
	return {"texture":texture, "mirror":false}

func plant(id: int) -> Texture2D:
	if id == 4:
		return _farm_piece(_environment(), 3, 2, 0, 1, 64)
	if id == 0 or id == 2:
		return _farm_piece(_environment(), 3, 2, 2, 1, 14 if id == 0 else 12)
	if id == 3:
		return _farm_piece(_environment(), 3, 2, 1, 1, 64)
	if _season == 3:
		return _farm_piece(_environment(), 3, 2, 2, 1, 16)
	return _piece_native("plants.png", 5, 2, clampi(id, 0, 4), 0, 16)

func prop(id: int) -> Texture2D:
	return _piece_native("props_a.png" if id < 8 else "props_b.png", 4, 2, (id % 8) % 4, (id % 8) / 4, 68 if id == 9 else 32)

# South-facing white-chicken motion is an independent, reviewed native atlas.
# Keep old livestock readers unchanged; callers fall back to their static animal
# when this optional reader returns null. Frame indexes are local to each state.
const CHICKEN_MOTION_BASE := "res://assets/art/livestock-motion-v1/"
const CHICKEN_MOTION_PNG_SHA := "ecad77c127e50fddfeb6eb2fb472e843d47f7eb226c9e957029eaa89b5d86464"
const CHICKEN_MOTION_RGBA_SHA := "1c970b1a408cc57c67c1a88de21002b8bcf6b1a137674213ef91d6b31df370eb"
const CHICKEN_MOTION_FRAME_SHAS := [
	"a32af659d6c7b915da8f4942e5d096e10d08e90aec6c235f409b9581414eb6cf",
	"0c87ac699f8a6a07f6b2e68e3993fb644ee4ce5b12c8f9581656700883478aab",
	"c158c4e0fed3a57e34d3996ccf4c7a0cea7a7f692072f344c90a2ee7eff5ad1e",
	"bc8841ef94039d1c3315c97b87ab1b1e5ecdc3ae06005fbce7a8c96dc1f0ec24",
	"a999924872ee030965d07bbd87df0e639d160c04b369527fa636e79ea6b15485",
	"0488285b469ef9d0becc02e5820dffff5db5472118102a4370278be9be1382af"
]
var _chicken_motion_loaded := false
var _chicken_motion_error := "not_loaded"
var _chicken_motion_textures: Array[Texture2D] = []

func _chicken_motion_numbers(value: Variant, expected: Array) -> bool:
	if not value is Array or value.size() != expected.size(): return false
	for i: int in range(expected.size()):
		if not (value[i] is int or value[i] is float): return false
		if not is_finite(float(value[i])) or value[i] != expected[i]: return false
	return true

func _chicken_motion_validate_metadata(value: Variant) -> String:
	if not value is Dictionary: return "metadata_not_dictionary"
	if not _chicken_motion_numbers([value.get("schema_version")], [1]): return "schema_version"
	if value.get("source") != "chicken-front-six-frames.png": return "source_path"
	if value.get("source_sha256") != CHICKEN_MOTION_PNG_SHA: return "source_hash"
	if value.get("direction") != "south": return "direction"
	for pair: Array in [["source_size",[144,20]],["native_canvas",[24,20]],["native_feet",[12,19]],["idle_sequence",[0,1]],["walk_sequence",[2,3,4,5]]]:
		if not _chicken_motion_numbers(value.get(pair[0]),pair[1]): return str(pair[0])
	if not _chicken_motion_numbers([value.get("world_units_per_native_pixel")],[0.5]): return "world_pixel_scale"
	if value.get("no_recenter_or_resize_per_frame") != true: return "fixed_canvas_required"
	var frames: Variant = value.get("frames")
	if not frames is Array or frames.size()!=6: return "frame_count"
	for i: int in range(6):
		var frame: Variant = frames[i]
		if not frame is Dictionary: return "frame_dictionary"
		if not _chicken_motion_numbers([frame.get("index")],[i]): return "frame_index"
		if not _chicken_motion_numbers(frame.get("rect_xywh"),[i*24,0,24,20]): return "frame_region"
		if not _chicken_motion_numbers(frame.get("feet"),[12,19]): return "frame_feet"
		if frame.get("rgba_sha256") != CHICKEN_MOTION_FRAME_SHAS[i]: return "frame_hash"
	return ""

func _chicken_motion_pixel_hash(pixels: Image) -> String:
	# Imported textures may fill RGB underneath zero alpha. Canonicalize only
	# invisible RGB for hashing; visible colors and alpha must remain exact.
	var data := pixels.get_data()
	for offset: int in range(0,data.size(),4):
		if data[offset+3] == 0:
			data[offset] = 0
			data[offset+1] = 0
			data[offset+2] = 0
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish().hex_encode()

func _chicken_motion_validate_pixels(pixels: Image) -> String:
	if pixels == null or pixels.is_empty(): return "texture_empty"
	if pixels.get_size() != Vector2i(144,20): return "texture_size"
	if pixels.get_format() != Image.FORMAT_RGBA8: return "texture_format"
	if _chicken_motion_pixel_hash(pixels) != CHICKEN_MOTION_RGBA_SHA: return "texture_pixels"
	return ""

func _load_chicken_motion() -> void:
	if _chicken_motion_loaded: return
	_chicken_motion_loaded = true
	var metadata_path := CHICKEN_MOTION_BASE+"regions.json"
	if not FileAccess.file_exists(metadata_path):
		_chicken_motion_error = "metadata_missing"
		return
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(metadata_path))
	_chicken_motion_error = _chicken_motion_validate_metadata(decoded)
	if not _chicken_motion_error.is_empty(): return
	var path := CHICKEN_MOTION_BASE+"chicken-front-six-frames.png"
	if not ResourceLoader.exists(path):
		_chicken_motion_error = "texture_missing"
		return
	var texture := load(path) as Texture2D
	if texture == null:
		_chicken_motion_error = "texture_not_texture2d"
		return
	var pixels := texture.get_image()
	if pixels != null and pixels.is_compressed():
		if pixels.decompress() != OK:
			_chicken_motion_error = "texture_decompress"
			return
	if pixels != null: pixels.convert(Image.FORMAT_RGBA8)
	_chicken_motion_error = _chicken_motion_validate_pixels(pixels)
	if not _chicken_motion_error.is_empty(): return
	for i: int in range(6):
		_chicken_motion_textures.append(ImageTexture.create_from_image(pixels.get_region(Rect2i(i*24,0,24,20))))

func chicken_motion_frame(state: String, frame: int) -> Texture2D:
	var count := 2 if state == "idle" else 4 if state == "walk" else 0
	if frame < 0 or frame >= count: return null
	_load_chicken_motion()
	if not _chicken_motion_error.is_empty(): return null
	return _chicken_motion_textures[frame if state == "idle" else frame+2]

func chicken_motion_status() -> Dictionary:
	_load_chicken_motion()
	return {"ok":_chicken_motion_error.is_empty(),"error":_chicken_motion_error}

func chicken_motion_metadata() -> Dictionary:
	_load_chicken_motion()
	if not _chicken_motion_error.is_empty(): return {}
	return {"native_canvas":Vector2i(24,20),"native_feet":Vector2(12,19),"feet":Vector2(12,20),"world_pixel_size":0.5,"direction":"south","idle_count":2,"walk_count":4}
