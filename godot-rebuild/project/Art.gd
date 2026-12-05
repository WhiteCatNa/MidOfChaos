extends RefCounted
class_name SampleArt
## Runtime sprite extraction. Originals remain intact; game-ready pieces are
## keyed, tightly cropped and cached once, with the same reviewed regions as C++.

const BASE: String = "res://assets/art/coastal-v2/"
const FARM: String = "res://assets/art/farm-v4/"
const LIVESTOCK: String = "res://assets/art/livestock-v1/"
const UNIFIED: String = "res://assets/art/coastal-unified-v1/"
const COASTAL_STYLE_SHEET: String = "res://assets/art/coastal-style-v1/buildings-warm-v1.png"
# Measured from the reviewed sheet; the lower-right building crosses x=627.
const COASTAL_STYLE_REGIONS: Array[Rect2i] = [Rect2i(0,0,627,627),Rect2i(627,0,627,627),Rect2i(0,627,610,627),Rect2i(610,627,644,627)]
# One sprite pixel is half a world unit.  The same small native sprites are
# used in the world and the UI, so neither inherits the old illustration scale.
const PIXEL_PALETTE: Array[String] = [
	"271e2d","443039","643d3a","80503d","9b5d3c","b57842","d18e46","e7a94f","f4c66a","f8dc93","fff0bb","fff5d8",
	"453f3d","66605a","8a8170","aba38c","cec4a8","eee2c1","194b3a","28643d","3d803d","5a9b3e","7cb83e","a2ce49","c4e35b",
	"214354","2b5c70","397c94","4c9fb1","78bac7","b2d9da","f5dfb0","e8b780","cf925f","b2744c","963f39","c45139","e7743c","f39544",
	"6e3953","95526b","ba7686","da9c9d","f2c2ac","fcdfc6","313749","4b5364","65758a","8f9ca9","b6c2c4","efeee1",
	"e8f1f5","cbdfea","a9c9e4","82a9d0","f8fbfc","d27833","a44731","1e713b","398b35",
	"1a3147","234868","316288","4782a8","6ea7c7","9bc7dd","e8d8b5","d9c69e","c5b189","7d7261","542d1e","784126","a95d2d","cc7a38",
	"f5b878","e09b5f","94332d","c84539","5d7c3e","2c446e","7e3256","d4a548",
	"14592b","348836","6cc438","9ee34e","b54c22","e37d2c","738fe0","d6ebf7",
	"52377c","805ac2","2fa69a","6ad6c7"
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
var _building_source_cache: Dictionary = {}
var _village_building_cache: Dictionary = {}
var _actor_rows: Dictionary = {}
var _walk_surface_cache: Dictionary = {}
var _water_cache_samples_ref: Array = []
var _water_cache_fallback: float = NAN
var _water_cache_width: float = -1.0
var _water_cache_tick: int = -1
var _water_band_runs: Array = []
var _water_shore_runs: Array = []
var _flats_cache_samples_ref: Array = []
var _flats_cache_samples_size: int = -1
var _flats_cache_s0: float = NAN
var _flats_cache_sm: float = NAN
var _flats_cache_s1: float = NAN
var _flats_cache_fallback: float = NAN
var _flats_cache_seed: int = -1
var _flats_cache_dike_y: float = NAN
var _flats_cache_width: float = -1.0
var _flats_cache_excl_ref: Array = []
var _flats_cache_excl_copy: Array = []
var _flats_cache_bands: Array[Dictionary] = []
var _flats_cache_patches: Array[Dictionary] = []
var _dike_tex_cache: Dictionary = {}
var _palette: Array[Color] = []
var _pal_packed: PackedInt32Array = PackedInt32Array()
var _color_cache: Dictionary = {}
var _season: int = 0

static func _as_bool(value: Variant) -> bool:
	return value is bool and value == true

func _canvas_visible_rect(canvas: CanvasItem, pad: float = 48.0) -> Variant:
	if canvas == null or not canvas is Node2D:
		return null
	var node := canvas as Node2D
	var vp := node.get_viewport()
	if vp == null or vp.get_camera_2d() == null:
		return null
	var vis := vp.get_visible_rect()
	if not vis.has_area():
		return null
	var inv := node.get_global_transform_with_canvas().affine_inverse()
	var tl := inv * vis.position
	var br := inv * vis.end
	var min_p := Vector2(minf(tl.x, br.x), minf(tl.y, br.y))
	var max_p := Vector2(maxf(tl.x, br.x), maxf(tl.y, br.y))
	return Rect2(min_p, max_p - min_p).grow(pad)

func set_season(value: int) -> void:
	_season = clampi(value, 0, 3)

func _environment() -> String:
	return ["environment.png", "environment-summer.png", "environment-autumn.png", "environment-winter.png"][_season]

func _hard_image(source: Image) -> Image:
	if source == null or source.is_empty():
		return null
	var pixels: Image = source
	if pixels.is_compressed():
		pixels = source.duplicate()
		if pixels.decompress() != OK:
			return null
	if pixels.get_format() != Image.FORMAT_RGBA8:
		if is_same(pixels, source):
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
	if pixels == null or pixels.is_empty() or height <= 0:
		return null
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
		_native_cache[key] = null
		return null
	var hard: Image = _hard_image(image)
	var result: Texture2D = _native_from_image(hard, height)
	_native_cache[key] = result
	return result

func _native_smooth_pixels(source: Image, width: int, height: int) -> Image:
	if source == null or source.is_empty() or height <= 0:
		return null
	var rgba: Image = source.duplicate()
	if rgba.is_compressed() and rgba.decompress() != OK:
		return null
	if rgba.get_format() != Image.FORMAT_RGBA8:
		rgba.convert(Image.FORMAT_RGBA8)
	var hard: Image = _hard_image(rgba)
	if hard == null:
		return null
	var used: Rect2i = hard.get_used_rect()
	if not used.has_area():
		return null
	var cropped: Image = rgba.get_region(used)
	var w: int = width if width > 0 else maxi(1, roundi(float(cropped.get_width()) * float(height) / float(cropped.get_height())))
	cropped.resize(w, height, Image.INTERPOLATE_LANCZOS)
	var data: PackedByteArray = cropped.get_data()
	for offset: int in range(0, data.size(), 4):
		if data[offset + 3] < 115:
			data[offset] = 0
			data[offset + 1] = 0
			data[offset + 2] = 0
			data[offset + 3] = 0
		elif data[offset + 3] != 255:
			data[offset + 3] = 255
	cropped.set_data(w, height, false, Image.FORMAT_RGBA8, data)
	_palette_image(cropped)
	return cropped

func _native_smooth_from_path(path: String, height: int) -> Texture2D:
	var key := "smooth:%s:%d" % [path, height]
	if _native_cache.has(key):
		return _native_cache[key] as Texture2D
	var image: Image = _source(path)
	if image == null:
		_native_cache[key] = null
		return null
	var out: Image = _native_smooth_pixels(image, 0, height)
	if out == null:
		_native_cache[key] = null
		return null
	var result: Texture2D = ImageTexture.create_from_image(out)
	_native_cache[key] = result
	return result

func _native(texture: Texture2D, height: int) -> Texture2D:
	if texture == null or height <= 0:
		return null
	var key := "%d:%d" % [texture.get_instance_id(), height]
	if _native_cache.has(key):
		return _native_cache[key] as Texture2D
	var img: Image = texture.get_image()
	if img == null or img.is_empty():
		_native_cache[key] = null
		return null
	if img.is_compressed():
		img = img.duplicate()
		if img.decompress() != OK:
			_native_cache[key] = null
			return null
	var result: Texture2D = _native_from_image(_hard_image(img), height)
	_native_cache[key] = result
	return result

func _resolve_piece_rect(file: String, columns: int, rows: int, column: int, row: int, width: int, height: int) -> Rect2i:
	var rect: Rect2i = Rect2i(column * width / columns, row * height / rows, (column + 1) * width / columns - column * width / columns, (row + 1) * height / rows - row * height / rows)
	if file == COASTAL_STYLE_SHEET:
		if width != 1254 or height != 1254 or columns != 2 or rows != 2 or column < 0 or column > 1 or row < 0 or row > 1:
			push_error("Coastal style atlas or selection is invalid")
			return Rect2i()
		rect = COASTAL_STYLE_REGIONS[row * 2 + column]
	if file.begins_with(FARM):
		if not _farm_regions_loaded:
			_farm_regions_loaded = true
			var farm_regions_path := FARM + "regions.json"
			if FileAccess.file_exists(farm_regions_path):
				var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(farm_regions_path))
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
		_piece_native_cache[cache_key] = null
		return null
	var rect: Rect2i = _resolve_piece_rect(file, columns, rows, column, row, original.get_width(), original.get_height())
	if not rect.has_area():
		_piece_native_cache[cache_key] = null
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
		_pieces[cache_key] = null
		return null
	var rect: Rect2i = _resolve_piece_rect(file, columns, rows, column, row, original.get_width(), original.get_height())
	if not rect.has_area():
		_pieces[cache_key] = null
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
		_pieces[cache_key] = null
		return null
	image = image.get_region(used)
	var result: ImageTexture = ImageTexture.create_from_image(image)
	_pieces[cache_key] = result
	return result

func _source(path: String) -> Image:
	var alternatives := {
		"res://assets/art/coastal-style-v1/buildings-warm-v1.png":UNIFIED+"buildings-warm.png",
		BASE+"landmarks-v3.png":UNIFIED+"landmarks.png",
		LIVESTOCK+"buildings-v1.png":UNIFIED+"livestock-buildings.png",
	}
	if alternatives.has(path) and ResourceLoader.exists(alternatives[path]): path = alternatives[path]
	if _images.has(path):
		return _images[path] as Image
	if not ResourceLoader.exists(path):
		push_warning("Missing coastal art: " + path)
		_images[path] = null
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		_images[path] = null
		return null
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		_images[path] = null
		return null
	if image.is_compressed() and image.decompress() != OK:
		_images[path] = null
		return null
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
		var apath := UNIFIED + "ui/artifact-category.png"
		if ResourceLoader.exists(apath):
			return _native_smooth_from_path(apath, 24)
		return _native_from_path("res://assets/art/museum-category-v1/artifact-category.png", 24)
	if id == 152:
		var bpath := UNIFIED + "ui/tackle-barbed.png"
		if ResourceLoader.exists(bpath):
			return _native_smooth_from_path(bpath, 24)
		return _native_from_path("res://assets/art/fishing-tackle-v1/barbed.png", 24)
	if id == 153:
		var qpath := UNIFIED + "ui/tackle-quality.png"
		if ResourceLoader.exists(qpath):
			return _native_smooth_from_path(qpath, 24)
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
		var ipath := UNIFIED + "ui/item_%d.png" % id
		if ResourceLoader.exists(ipath):
			return _native_smooth_from_path(ipath, 24)
		return _piece_native("res://assets/art/ui-v3/items.png", 4, 3, id % 4, id / 4, 24)
	# Tool IDs 12..15 are presentation-only; 81 is 20 + ItemId::WeaponPole.
	# Core stores tool tiers independently of inventory, so callers may also use
	# these IDs for a tool HUD without inventing item stacks.
	if id >= 12 and id <= 15:
		var tool_index: int = id - 12
		var tpath := UNIFIED + "ui/tool_%d.png" % tool_index
		if ResourceLoader.exists(tpath):
			return _native_smooth_from_path(tpath, 24)
		return _piece_native("res://assets/art/ui-v3/tools.png", 2, 2, tool_index % 2, tool_index / 2, 24)
	if id >= 16 and id <= 23:
		var seafood_index: int = id - 16
		var spath := UNIFIED + "ui/seafood_%d.png" % seafood_index
		if ResourceLoader.exists(spath):
			return _native_smooth_from_path(spath, 24)
		return _piece_native("res://assets/art/ui-v3/seafood.png", 4, 2, seafood_index % 4, seafood_index / 4, 24)
	if id == 81:
		var pole_path := UNIFIED + "ui/tool_0.png"
		if ResourceLoader.exists(pole_path):
			return _native_smooth_from_path(pole_path, 24)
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
	var livestock_regions_path := LIVESTOCK + "regions.json"
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(livestock_regions_path)) if FileAccess.file_exists(livestock_regions_path) else null
	if decoded is Dictionary and int(decoded.get("schema_version",0)) == 1:
		_livestock_regions = decoded
		var animals: Variant = _livestock_regions.get("animals", {})
		if animals is Dictionary:
			for k: String in animals:
				var entry: Variant = animals[k]
				if entry is Dictionary:
					_livestock_animal_by_kind[int(entry.get("kind_id", -1))] = k
		var products: Variant = _livestock_regions.get("products", {})
		if products is Dictionary:
			for k: String in products:
				var pentry: Variant = products[k]
				if pentry is Dictionary:
					_livestock_product_by_icon[int(pentry.get("bridge_icon_code", -1))] = k
	else:
		push_warning("Livestock atlas metadata is missing or invalid")

func _livestock_entry(category: String, key: String) -> Dictionary:
	_load_livestock()
	var cat_var: Variant = _livestock_regions.get(category, {})
	if not cat_var is Dictionary: return {}
	var lookup_var: Variant = (cat_var as Dictionary).get(key, {})
	if not lookup_var is Dictionary or (lookup_var as Dictionary).is_empty(): return {}
	var lookup: Dictionary = lookup_var
	var source_name := str(lookup.get("source",""))
	var sources_var: Variant = _livestock_regions.get("sources", {})
	if not sources_var is Dictionary: return {}
	var source_var: Variant = (sources_var as Dictionary).get(source_name, {})
	if not source_var is Dictionary: return {}
	var source: Dictionary = source_var
	var entries_var: Variant = source.get("entries", [])
	if not entries_var is Array: return {}
	var entries: Array = entries_var
	var index := int(lookup.get("entry_index",-1))
	if index < 0 or index >= entries.size() or not entries[index] is Dictionary: return {}
	return {"lookup":lookup,"source":source,"entry":entries[index]}

func _livestock_piece(category: String, key: String) -> Dictionary:
	var cache_key := category + ":" + key
	if _livestock_cache.has(cache_key): return _livestock_cache[cache_key]
	var record := _livestock_entry(category,key)
	if record.is_empty():
		_livestock_cache[cache_key] = {}
		return {}
	var metadata: Dictionary = record.entry
	var source: Dictionary = record.source
	var image := _source(LIVESTOCK + str(source.get("path","")))
	if image == null:
		_livestock_cache[cache_key] = {}
		return {}
	var dimensions_var: Variant = source.get("source_size", [])
	var bounds_var: Variant = metadata.get("source_rect_xywh", [])
	if not dimensions_var is Array or not bounds_var is Array:
		_livestock_cache[cache_key] = {}
		return {}
	var dimensions: Array = dimensions_var
	var bounds: Array = bounds_var
	if dimensions.size()!=2 or bounds.size()!=4 or image.get_width()!=int(dimensions[0]) or image.get_height()!=int(dimensions[1]):
		push_error("Livestock atlas does not match reviewed regions: " + key)
		_livestock_cache[cache_key] = {}
		return {}
	var rect := Rect2i(int(bounds[0]),int(bounds[1]),int(bounds[2]),int(bounds[3]))
	if not Rect2i(0,0,image.get_width(),image.get_height()).encloses(rect) or not rect.has_area():
		_livestock_cache[cache_key] = {}
		return {}
	var pixels := _hard_image(image.get_region(rect))
	if pixels == null:
		_livestock_cache[cache_key] = {}
		return {}
	var result: Dictionary = {}
	if category == "animals":
		var canvas_var: Variant = metadata.get("native_canvas", [])
		var feet_var: Variant = metadata.get("native_feet", [])
		if not canvas_var is Array or not feet_var is Array:
			_livestock_cache[cache_key] = {}
			return {}
		var canvas: Array = canvas_var
		var feet: Array = feet_var
		if canvas.size()!=2 or feet.size()!=2:
			_livestock_cache[cache_key] = {}
			return {}
		var height := int(metadata.get("native_content_height",0))
		if height<=0:
			_livestock_cache[cache_key] = {}
			return {}
		var width := maxi(1,roundi(float(pixels.get_width())*height/float(pixels.get_height())))
		var offset := Vector2i(floori((float(canvas[0])-width)*0.5),roundi(float(feet[1])+1-height))
		if offset.x<0 or offset.y<0 or offset.x+width>int(canvas[0]) or offset.y+height>int(canvas[1]):
			_livestock_cache[cache_key] = {}
			return {}
		pixels.resize(width,height,Image.INTERPOLATE_NEAREST)
		_palette_image(pixels)
		var fixed := Image.create(int(canvas[0]),int(canvas[1]),false,Image.FORMAT_RGBA8)
		fixed.blit_rect(pixels,Rect2i(0,0,width,height),offset)
		result = {"texture":ImageTexture.create_from_image(fixed),"feet":Vector2(float(feet[0]),float(feet[1])+1),"canvas":Vector2i(int(canvas[0]),int(canvas[1]))}
	elif category == "buildings":
		var size_var: Variant = metadata.get("native_size", [])
		if not size_var is Array:
			_livestock_cache[cache_key] = {}
			return {}
		var size: Array = size_var
		if size.size()!=2 or int(size[0])<=0 or int(size[1])<=0:
			_livestock_cache[cache_key] = {}
			return {}
		pixels.resize(int(size[0]),int(size[1]),Image.INTERPOLATE_NEAREST)
		_palette_image(pixels)
		result = {"texture":ImageTexture.create_from_image(pixels),"anchor":float(metadata.get("door_anchor_fraction_x",0.5))}
	else:
		var max_size_var: Variant = metadata.get("native_max_bounds", [])
		if not max_size_var is Array:
			_livestock_cache[cache_key] = {}
			return {}
		var max_size: Array = max_size_var
		if max_size.size()!=2 or int(max_size[0])<=0 or int(max_size[1])<=0:
			_livestock_cache[cache_key] = {}
			return {}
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
	var path := UNIFIED + ("props/mine-entrance.png" if index == 0 else "mine/prop_%d.png" % index)
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, height)
	return _farm_piece("mine-props-v1.png",4,3,index%4,index/4,height)

func mine_creature(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 11: return null
	var path := UNIFIED + "mine/creature_%d.png" % index
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, height)
	return _farm_piece("mine-creatures-v1.png",4,3,index%4,index/4,height)

func mine_weapon(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 11: return null
	var path := UNIFIED + "mine/weapon_%d.png" % index
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, height)
	return _farm_piece("mine-weapons-v1.png",4,3,index%4,index/4,height)

func crop(id: int, height: int = 24) -> Texture2D:
	if id < 1 or id > 30: return null
	var path := UNIFIED + "farm/crop_%d.png" % id
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, height)
	var index := id-1
	return _farm_piece("crops-v1.png",6,5,index%6,index/6,height)

func farm_prop(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 8: return null
	var path := UNIFIED + "farm/prop_%d.png" % index
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, height)
	return _farm_piece("farm-props-v1.png",3,3,index%3,index/3,height)

func machine(index: int, height: int = 24) -> Texture2D:
	if index < 0 or index > 14: return null
	var path := UNIFIED + ("farm/machine_%d.png" % index if index <= 6 else "farm/artisan_%d.png" % (index - 7))
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, height)
	return _farm_piece("farm-machines-v1.png",5,3,index%5,index/5,height)

func seed_packet(crop_id: int) -> Texture2D:
	var key := "seed-packet:%d" % crop_id
	if _native_cache.has(key): return _native_cache[key] as Texture2D
	var packet := farm_prop(2,24)
	var badge := crop(crop_id,12)
	if packet == null or badge == null:
		_native_cache[key] = null
		return null
	var packet_img: Image = packet.get_image()
	var badge_image: Image = badge.get_image()
	if packet_img == null or packet_img.is_empty() or badge_image == null or badge_image.is_empty():
		_native_cache[key] = null
		return null
	var pixels := Image.create(28,24,false,Image.FORMAT_RGBA8)
	pixels.fill(Color.TRANSPARENT)
	pixels.blend_rect(packet_img,Rect2i(Vector2i.ZERO,packet.get_size()),Vector2i(0,0))
	pixels.blend_rect(badge_image,Rect2i(Vector2i.ZERO,badge_image.get_size()),Vector2i(28-badge_image.get_width(),12))
	var texture := ImageTexture.create_from_image(pixels)
	_native_cache[key] = texture
	return texture

# Keep the original imported texture alive so _native can reuse its result.
func _cached_building_texture(path: String) -> Texture2D:
	var alternatives := {
		"res://assets/art/museum-smith-v1/museum.png":UNIFIED+"museum.png",
		"res://assets/art/museum-smith-v1/smith.png":UNIFIED+"smith.png",
	}
	if alternatives.has(path) and ResourceLoader.exists(alternatives[path]): path = alternatives[path]
	if not _building_source_cache.has(path):
		var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
		_building_source_cache[path] = texture
	return _building_source_cache[path] as Texture2D

func _village_building(key: String) -> Texture2D:
	if _village_building_cache.has(key): return _village_building_cache[key] as Texture2D
	var sizes := {"home":Vector2i(92,88),"shop":Vector2i(98,88),"saloon":Vector2i(98,110)}
	if not sizes.has(key):
		_village_building_cache[key] = null
		return null
	var filenames := {"home":"home-v2.png", "shop":"shop-v3.png", "saloon":"saloon-v2.png"}
	var path := UNIFIED+key+".png"
	if not ResourceLoader.exists(path): path = "res://assets/art/coastal-village-v1/"+str(filenames[key])
	if not ResourceLoader.exists(path):
		_village_building_cache[key] = null
		return null
	var target: Vector2i = sizes[key]
	var tex_raw := _cached_building_texture(path)
	if tex_raw == null:
		_village_building_cache[key] = null
		return null
	var raw_img := tex_raw.get_image()
	if raw_img == null or raw_img.is_empty():
		_village_building_cache[key] = null
		return null
	var hard_img := _hard_image(raw_img)
	if hard_img == null:
		_village_building_cache[key] = null
		return null
	var used: Rect2i = hard_img.get_used_rect()
	if not used.has_area():
		_village_building_cache[key] = null
		return null
	var scale_factor := minf(float(target.x)/float(used.size.x),float(target.y)/float(used.size.y))
	var fit := Vector2i(maxi(1,roundi(float(used.size.x)*scale_factor)),maxi(1,roundi(float(used.size.y)*scale_factor)))
	var image := _native_smooth_pixels(raw_img, fit.x, fit.y)
	if image == null:
		_village_building_cache[key] = null
		return null
	var output := Image.create(target.x,target.y,false,Image.FORMAT_RGBA8)
	output.fill(Color.TRANSPARENT)
	output.blit_rect(image,Rect2i(Vector2i.ZERO,fit),Vector2i((target.x-fit.x)/2,target.y-fit.y))
	var texture := ImageTexture.create_from_image(output)
	_village_building_cache[key] = texture
	return texture

func building(key: String) -> Texture2D:
	var unified_heights := {
		"boatyard": 92,
		"hall": 84,
		"movie": 84,
		"joja": 80,
		"museum": 88,
		"smith": 88,
		"greenhouse": 76,
		"coop": 58,
		"barn": 68,
	}
	if unified_heights.has(key):
		var unified_path := UNIFIED + key + ".png"
		if ResourceLoader.exists(unified_path):
			return _native_smooth_from_path(unified_path, int(unified_heights[key]))
	if key == "boatyard":
		return _native(piece(COASTAL_STYLE_SHEET,2,2,0,0),88)
	if key == "hall":
		return _native(piece(COASTAL_STYLE_SHEET,2,2,1,0),66)
	if key == "movie":
		return _native(piece(COASTAL_STYLE_SHEET,2,2,0,1),68)
	if key == "joja":
		return _native(piece(COASTAL_STYLE_SHEET,2,2,1,1),64)
	if key == "museum":
		return _native(_cached_building_texture("res://assets/art/museum-smith-v1/museum.png"), 88)
	if key == "smith":
		return _native(_cached_building_texture("res://assets/art/museum-smith-v1/smith.png"), 88)
	if key == "greenhouse":
		return null
	var rebuilt: Dictionary = {"home":0, "shop":1, "saloon":2}
	if rebuilt.has(key):
		var replacement := _village_building(key)
		if replacement != null: return replacement
		return _farm_piece(_environment(), 3, 2, int(rebuilt[key]), 0, 110 if key == "saloon" else 88)
	var names: Dictionary = {"home":"bld_cottage.png", "shop":"bld_fishmonger.png", "saloon":"bld_restaurant.png", "boatyard":"bld_boatyard.png", "lab":"bld_scholar.png", "hut":"bld_thatch.png", "lighthouse":"bld_lighthouse.png"}
	return _piece_native(str(names.get(key, "bld_cottage.png")), 1, 1, 0, 0, 88)

func shipping_bin() -> Texture2D:
	var path := UNIFIED + "shipping-bin.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 24)
	return furniture(3)

func travel_bus() -> Texture2D:
	var path := UNIFIED + "props/bus.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 56)
	return _native(piece("landmarks-v3.png",4,2,2,1),56)

func mine_entrance() -> Texture2D:
	var path := UNIFIED + "props/mine-entrance.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 68)
	return mine_prop(0, 64)

func notice_board() -> Texture2D:
	var path := UNIFIED + "props/notice-board.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 36)
	return furniture(11)

func lamp_post() -> Texture2D:
	var path := UNIFIED + "props/lamp-post.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 34)
	return prop(15)

func road_signpost() -> Texture2D:
	var path := UNIFIED + "props/signpost.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 28)
	return null

func road_bench() -> Texture2D:
	var path := UNIFIED + "props/road-bench.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 18)
	return null

func road_planter() -> Texture2D:
	var file := "props/planter-box-winter.png" if _season == 3 else "props/planter-box-autumn.png" if _season == 2 else "props/planter-box.png"
	var path := UNIFIED + file
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 16)
	var fallback := UNIFIED + "props/planter-box.png"
	if ResourceLoader.exists(fallback):
		return _native_smooth_from_path(fallback, 16)
	return null

func mooring_bollard() -> Texture2D:
	var path := UNIFIED + "props/mooring-bollard.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 20)
	return null

func community_pond_tex(winter: bool = false) -> Texture2D:
	var file := "props/lily-pond-winter.png" if (winter or _season == 3) else "props/lily-pond-autumn.png" if _season == 2 else "props/lily-pond.png"
	var path := UNIFIED + file
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 28)
	var fallback := UNIFIED + "props/lily-pond.png"
	if ResourceLoader.exists(fallback):
		return _native_smooth_from_path(fallback, 28)
	return null

func moored_boat() -> Texture2D:
	var path := UNIFIED + "props/boat.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 56)
	return prop(9)

func scarecrow() -> Texture2D:
	var path := UNIFIED + "props/scarecrow.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 36)
	return farm_prop(1, 34)

func minecart_prop() -> Texture2D:
	var path := UNIFIED + "props/minecart.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 28)
	return null

func quarry_prop() -> Texture2D:
	var path := UNIFIED + "props/quarry-rocks.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 32)
	return null

func flower_bush() -> Texture2D:
	if _season == 2:
		var apath := UNIFIED + "nature/flower-autumn.png"
		if ResourceLoader.exists(apath):
			return _native_smooth_from_path(apath, 20)
	var path := UNIFIED + "nature/flower-bush.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 20)
	return prop(12)

func deep_cave_entry() -> Texture2D:
	var path := UNIFIED + "props/deep-cave.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 64)
	return _native(piece("landmarks-v3.png",4,2,0,1),62)

func desert_palm() -> Texture2D:
	var path := UNIFIED + "props/desert-palm.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 48)
	return null

func desert_cactus() -> Texture2D:
	var path := UNIFIED + "props/desert-cactus.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 24)
	return null

func greenhouse_fern() -> Texture2D:
	var path := UNIFIED + "props/greenhouse-fern.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 20)
	return null

func travel_cart() -> Texture2D:
	var path := UNIFIED + "props/travel-cart.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 56)
	return farm_prop(0, 56)

func tidal_rock(flipped: bool = false) -> Texture2D:
	var path := UNIFIED + "props/tidal-rock.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 22)
	return prop(1 if flipped else 0)

func kelp_rack() -> Texture2D:
	var path := UNIFIED + "props/kelp-rack.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 26)
	return prop(5)

func furniture(id: int) -> Texture2D:
	var rebuilt: Dictionary = {0:0, 1:1, 2:2, 3:3, 4:4, 5:5, 6:6, 7:7, 10:8, 11:9}
	if rebuilt.has(id):
		var index: int = int(rebuilt[id])
		var heights: Array[int] = [54,42,32,30,46,50,26,22,26,34,30,22]
		var path := UNIFIED + "interiors/furn_%d.png" % id
		if ResourceLoader.exists(path):
			return _native_smooth_from_path(path, heights[index])
		return _farm_piece("furniture.png", 4, 3, index % 4, index / 4, heights[index])
	var definitions: Array = [["props_c.png", 1, 1], ["props_c.png", 2, 1], ["props_c.png", 3, 1], ["props_d.png", 0, 0], ["props_e.png", 2, 0], ["props_e.png", 3, 0], ["props_e.png", 1, 0], ["props_e.png", 0, 0], ["props_f.png", 0, 1], ["props_f.png", 3, 0], ["props_d.png", 3, 1], ["props_d.png", 1, 0], ["props_f.png", 2, 1], ["props_f.png", 3, 1], ["props_d.png", 2, 0]]
	if id < 0 or id >= definitions.size():
		return null
	var entry: Array = definitions[id]
	return _piece_native(str(entry[0]), 4, 2, int(entry[1]), int(entry[2]), 30)

func museum_case(cabinet: int) -> Texture2D:
	if cabinet == 0:
		var path := UNIFIED + "interiors/artifact-case.png"
		if ResourceLoader.exists(path):
			return _native_smooth_from_path(path, 46)
		return _native_from_path("res://assets/art/museum-smith-v1/artifact-case.png", 46)
	if cabinet == 1:
		var path := UNIFIED + "interiors/mineral-case.png"
		if ResourceLoader.exists(path):
			return _native_smooth_from_path(path, 46)
		return _native_from_path("res://assets/art/museum-smith-v1/mineral-case.png", 46)
	return null

func anvil() -> Texture2D:
	var path := UNIFIED + "interiors/anvil.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 30)
	return _native_from_path("res://assets/art/museum-smith-v1/anvil.png", 30)

func workbench() -> Texture2D:
	var path := UNIFIED + "interiors/workbench.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 30)
	return _farm_piece("furniture.png", 4, 3, 2, 2, 30)

func pet() -> Texture2D:
	var path := UNIFIED + "interiors/pet.png"
	if ResourceLoader.exists(path):
		return _native_smooth_from_path(path, 22)
	return _farm_piece("furniture.png", 4, 3, 3, 2, 22)

func npc(id: int) -> Texture2D:
	var safe_id: int = clampi(id, 0, 27)
	var unified_path := UNIFIED + "chars/npc_%d.png" % safe_id
	if ResourceLoader.exists(unified_path):
		return _native_smooth_from_path(unified_path, 22 if safe_id == 21 else 28)
	if id == 8:
		return _farm_piece("mayor.png", 1, 1, 0, 0, 28)
	if id >= 0 and id < 5:
		return _farm_piece("villagers.png", 3, 2, id % 3, id / 3, 28)
	if id == 21:
		return _farm_piece("villagers.png", 3, 2, 2, 1, 22)
	return _piece_native("npc_%s.png" % ["a", "b", "c", "d"][safe_id / 7], 4, 2, (safe_id % 7) % 4, (safe_id % 7) / 4, 28)

func npc_portrait(id: int) -> Texture2D:
	var safe_id: int = clampi(id, 0, 27)
	var key := "portrait:%d" % safe_id
	if _native_cache.has(key):
		return _native_cache[key] as Texture2D
	var unified_path := UNIFIED + "chars/npc_%d.png" % safe_id
	if ResourceLoader.exists(unified_path):
		var src: Image = _source(unified_path)
		if src != null:
			var rgba: Image = src.duplicate()
			if rgba.get_format() != Image.FORMAT_RGBA8:
				rgba.convert(Image.FORMAT_RGBA8)
			var hard: Image = _hard_image(rgba)
			var used: Rect2i = hard.get_used_rect() if hard != null else Rect2i()
			if used.has_area():
				var bust_h := maxi(1, roundi(float(used.size.y) * 0.72))
				var bust: Image = rgba.get_region(Rect2i(used.position, Vector2i(used.size.x, bust_h)))
				var scale_factor := minf(56.0 / float(bust.get_width()), 58.0 / float(bust.get_height()))
				var fw := maxi(1, roundi(float(bust.get_width()) * scale_factor))
				var fh := maxi(1, roundi(float(bust.get_height()) * scale_factor))
				var smooth: Image = _native_smooth_pixels(bust, fw, fh)
				if smooth != null:
					var canvas := Image.create(64, 64, false, Image.FORMAT_RGBA8)
					canvas.fill(Color.TRANSPARENT)
					canvas.blit_rect(smooth, Rect2i(Vector2i.ZERO, Vector2i(fw, fh)), Vector2i((64 - fw) / 2, 64 - fh))
					var tex := ImageTexture.create_from_image(canvas)
					_native_cache[key] = tex
					return tex
	var fallback_tex: Texture2D = npc(id)
	_native_cache[key] = fallback_tex
	return fallback_tex

func player(facing: float, frame: int) -> Dictionary:
	var safe_facing: float = facing if is_finite(facing) else PI * 0.5
	var side: bool = absf(cos(safe_facing)) > absf(sin(safe_facing))
	var row: int = (2 if cos(safe_facing) > 0.0 else 1) if side else (0 if sin(safe_facing) >= 0.0 else 3)
	var column: int = posmod(frame, 4)
	var cache_key := "actor:%d:%d" % [row, column]
	if _native_cache.has(cache_key):
		return {"texture":_native_cache[cache_key], "mirror":false}
	var unified_player := UNIFIED + "chars/player.png"
	var use_smooth := ResourceLoader.exists(unified_player)
	# The generated sheet uses 300px spacing with a 40px left gutter. Uniform
	# row crops preserve the same body axis and sole baseline for all four poses;
	# independently fitting each pose to its opaque bounds causes visible wobble.
	if not _actor_rows.has(row):
		var original: Image = _source(unified_player if use_smooth else FARM + "player.png")
		if original == null:
			_actor_rows[row] = {}
			return {"texture":null, "mirror":false}
		var cells: Array[Image] = []
		var shared: Rect2i = Rect2i()
		for index: int in range(4):
			var raw_cell: Image = original.get_region(Rect2i(40 + index * 300, row * 300, 300, 300))
			if raw_cell.get_format() != Image.FORMAT_RGBA8:
				raw_cell.convert(Image.FORMAT_RGBA8)
			var hard := _hard_image(raw_cell)
			if hard == null:
				_actor_rows[row] = {}
				return {"texture":null, "mirror":false}
			cells.append(raw_cell if use_smooth else hard)
			var used: Rect2i = hard.get_used_rect()
			shared = shared.merge(used) if shared.has_area() else used
		_actor_rows[row] = {"cells":cells, "crop":shared, "smooth":use_smooth}
	var definition: Dictionary = _actor_rows[row]
	if definition.is_empty():
		return {"texture":null, "mirror":false}
	var crop_rect: Rect2i = definition.get("crop", Rect2i())
	if not crop_rect.has_area():
		return {"texture":null, "mirror":false}
	var pixels: Image = (definition["cells"][column] as Image).get_region(crop_rect)
	if pixels.is_empty() or pixels.get_width() <= 0 or pixels.get_height() <= 0:
		return {"texture":null, "mirror":false}
	var is_smooth: bool = _as_bool(definition.get("smooth", false))
	var scale := minf(26.0 / float(pixels.get_height()), 20.0 / float(pixels.get_width()))
	var width: int = maxi(1, roundi(float(pixels.get_width()) * scale))
	var height: int = maxi(1, roundi(float(pixels.get_height()) * scale))
	pixels.resize(width, height, Image.INTERPOLATE_LANCZOS if is_smooth else Image.INTERPOLATE_NEAREST)
	if is_smooth:
		var data: PackedByteArray = pixels.get_data()
		for off: int in range(0, data.size(), 4):
			if data[off + 3] < 115:
				data[off] = 0
				data[off + 1] = 0
				data[off + 2] = 0
				data[off + 3] = 0
			elif data[off + 3] != 255:
				data[off + 3] = 255
		pixels.set_data(width, height, false, Image.FORMAT_RGBA8, data)
	_palette_image(pixels)
	var pose_used: Rect2i = pixels.get_used_rect()
	if not pose_used.has_area():
		_native_cache[cache_key] = null
		return {"texture":null, "mirror":false}
	var canvas: Image = Image.create(24, 28, false, Image.FORMAT_RGBA8)
	canvas.fill(Color.TRANSPARENT)
	var dst_x: int = clampi((24 - width) / 2, 2 - pose_used.position.x, 22 - pose_used.end.x)
	var dst_y: int = 28 - pose_used.end.y
	canvas.blit_rect(pixels, Rect2i(0, 0, width, height), Vector2i(dst_x, dst_y))
	var texture: ImageTexture = ImageTexture.create_from_image(canvas)
	_native_cache[cache_key] = texture
	return {"texture":texture, "mirror":false}

func plant(id: int) -> Texture2D:
	if id == 3 or id == 4:
		var tree_file := "tree-spring.png"
		if _season == 2:
			tree_file = "tree-autumn.png"
		elif _season == 3:
			tree_file = "tree-winter.png"
		elif id == 3:
			tree_file = "tree-fruit.png"
		var tree_path := UNIFIED + "nature/" + tree_file
		if ResourceLoader.exists(tree_path):
			return _native_smooth_from_path(tree_path, 64)
		return _farm_piece(_environment(), 3, 2, 1 if id == 3 else 0, 1, 64)
	if id == 0:
		var bfile := "nature/bush-winter.png" if _season == 3 else "nature/bush-autumn.png" if _season == 2 else "nature/bush.png"
		var bush_path := UNIFIED + bfile
		if ResourceLoader.exists(bush_path):
			return _native_smooth_from_path(bush_path, 18)
		return _farm_piece(_environment(), 3, 2, 2, 1, 14)
	if id == 2:
		var sbfile := "nature/bush-winter.png" if _season == 3 else "nature/bush-autumn.png" if _season == 2 else "nature/bush.png"
		var small_bush_path := UNIFIED + sbfile
		if ResourceLoader.exists(small_bush_path):
			return _native_smooth_from_path(small_bush_path, 13)
		return _farm_piece(_environment(), 3, 2, 2, 1, 12)
	if _season == 3:
		var winter_path := UNIFIED + "nature/bush-winter.png"
		if ResourceLoader.exists(winter_path):
			return _native_smooth_from_path(winter_path, 15)
		return _farm_piece(_environment(), 3, 2, 2, 1, 16)
	var herb_path := UNIFIED + "nature/forage-herb.png"
	if ResourceLoader.exists(herb_path):
		return _native_smooth_from_path(herb_path, 16)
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

# Coastal presentation helpers consume the same sampled waterline as gameplay.
# They draw only: collision, water depth, tidal safety and path placement remain
# authoritative in the world. Exclusion rectangles are supplied by the caller.
func coastal_waterline_at(samples: Array, fallback: float, x: float, width: float) -> float:
	var safe_fb: float = fallback if is_finite(fallback) else 0.0
	if samples.size() < 2 or not is_finite(width) or width <= 0.0 or not is_finite(x):
		return safe_fb
	var step := width / float(samples.size()-1)
	var index := clampi(int(x/step),0,samples.size()-2)
	var s0: Variant = samples[index]
	var s1: Variant = samples[index+1]
	if not (s0 is float or s0 is int) or not (s1 is float or s1 is int):
		return safe_fb
	var f0 := float(s0)
	var f1 := float(s1)
	if not is_finite(f0) or not is_finite(f1):
		return safe_fb
	return lerpf(f0, f1, clampf((x-float(index)*step)/step,0.0,1.0))

func _coastal_blocked(box: Rect2, exclusions: Array) -> bool:
	for value: Variant in exclusions:
		if value is Rect2 and value.position.is_finite() and value.size.is_finite() and box.intersects(value): return true
	return false

func _filter_flats_exclusions(exclusions: Array, max_y: float, width: float) -> Array:
	var filtered: Array = []
	for value: Variant in exclusions:
		if not value is Rect2 or not value.position.is_finite() or not value.size.is_finite():
			return [{"invalid": true}]
		var r: Rect2 = value
		if r.position.y < max_y and r.end.y > 0.0 and r.end.x > 0.0 and r.position.x < width:
			filtered.append(r)
	return filtered

# Deterministic decorative patches only on exposed shore. These are never
# resources or obstacles; caller supplies padding around real targets/routes.
func coastal_flats_patches(samples: Array, fallback: float, seed: int, dike_y: float, width: float, exclusions: Array) -> Array[Dictionary]:
	var patches: Array[Dictionary] = []
	if samples.size() < 2 or samples.size() > 1025 or not is_finite(fallback) or not is_finite(dike_y) or not is_finite(width) or width <= 24.0:
		return patches
	for sample: Variant in samples:
		if not (sample is float or sample is int) or not is_finite(float(sample)):
			return patches
	var relevant := _filter_flats_exclusions(exclusions, dike_y - 6.0, width)
	if relevant.size() == 1 and relevant[0] is Dictionary:
		return patches
	for i: int in range(24):
		var x := 12.0 + float(posmod(i*137 + seed*17, maxi(1,int(width)-24)))
		var water := coastal_waterline_at(samples,fallback,x,width)
		var low := maxf(0.0,water+9.0)
		var high := dike_y-9.0
		if high-low < 4.0: continue
		var y := low + float(posmod(i*47 + seed*7,1000))/1000.0*(high-low)
		var kind := i%4
		var bounds := Rect2(Vector2(x-4.0,y-2.0),Vector2(8.0,4.0))
		if not _coastal_blocked(bounds,relevant):
			patches.append({"pos":Vector2(x,y),"kind":kind})
	return patches

# Decorative depth bands are clipped inside the supplied water extent. They
# never create a separate shoreline, depth rule or collision surface.
func coastal_water_bands(level: float, x: float, time: float) -> PackedFloat32Array:
	var bottom := maxf(0.0, level if is_finite(level) else 0.0)
	var sx := x if is_finite(x) else 0.0
	var st := time if is_finite(time) else 0.0
	var far := clampf(bottom*0.30 + sin(sx*0.012+st*0.08)*1.4,0.0,bottom)
	var middle := clampf(bottom*0.64 + sin(sx*0.017+1.2+st*0.06)*1.8,far,bottom)
	var near := clampf(bottom-12.0,middle,bottom)
	var shallow := clampf(bottom-4.0,near,bottom)
	return PackedFloat32Array([far,middle,near,shallow,bottom])

const WATER_BAND_COLORS: Array[Color] = [
	Color("275c72"),
	Color("327488"),
	Color("438f9d"),
	Color("60aaa9"),
	Color("93c8be")
]
const WATER_WET_INNER := Color("b49d72")
const WATER_WET_OUTER := Color("c6b186")
const WATER_FOAM_SOFT := Color("cbe8df")
const WATER_FOAM_CREST := Color("eef8f5")
const WATER_WAVE_CREST := Color("7abcc0")
const WATER_WAVE_SHADOW := Color("2b667a")
const WATER_GLINT := Color("dcf2ec")

func draw_coastal_water(canvas: CanvasItem, samples: Array, fallback: float, time: float, width: float = 640.0) -> void:
	if canvas == null or samples.size() < 2 or not is_finite(fallback) or not is_finite(time) or not is_finite(width) or width <= 0.0:
		return
	for s: Variant in samples:
		if not (s is float or s is int) or not is_finite(float(s)):
			return
	var vis_var: Variant = _canvas_visible_rect(canvas, 16.0)
	var has_vis := vis_var is Rect2
	var vis_rect: Rect2 = vis_var if has_vis else Rect2(0.0, -1000.0, width, 2000.0)
	if has_vis and (vis_rect.end.x <= 0.0 or vis_rect.position.x >= width):
		return
	var tick := int(floorf(time * 4.0))
	var quantized_time := float(tick) * 0.25
	var cache_valid: bool = not _water_band_runs.is_empty() and is_same(samples, _water_cache_samples_ref) and _water_cache_fallback == fallback and _water_cache_width == width and _water_cache_tick == tick
	if not cache_valid:
		_water_cache_samples_ref = samples
		_water_cache_fallback = fallback
		_water_cache_width = width
		_water_cache_tick = tick
		_water_band_runs = [[], [], [], [], []]
		_water_shore_runs = []
		var cols := ceili(width)
		var open_x: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0, -1.0, -1.0])
		var open_top: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
		var open_bot: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
		var shore_x := -1.0
		var shore_y := -1.0
		var step := 2
		var x := 0
		while x < cols:
			var seg_w := minf(float(step), width - float(x))
			var sample_x := float(x) + seg_w * 0.5
			var level := roundf(maxf(0.0, coastal_waterline_at(samples, fallback, sample_x, width)) * 2.0) * 0.5
			var bands := coastal_water_bands(level, sample_x, quantized_time)
			var prev_top := 0.0
			for b: int in range(5):
				var b_top := roundf(prev_top * 2.0) * 0.5
				var b_bot := roundf(float(bands[b]) * 2.0) * 0.5
				prev_top = float(bands[b])
				if b_bot <= b_top:
					if open_x[b] >= 0.0:
						(_water_band_runs[b] as Array).append(Rect2(open_x[b], open_top[b], float(x) - open_x[b], open_bot[b] - open_top[b]))
						open_x[b] = -1.0
					continue
				if open_x[b] >= 0.0 and open_top[b] == b_top and open_bot[b] == b_bot:
					continue
				if open_x[b] >= 0.0:
					(_water_band_runs[b] as Array).append(Rect2(open_x[b], open_top[b], float(x) - open_x[b], open_bot[b] - open_top[b]))
				open_x[b] = float(x)
				open_top[b] = b_top
				open_bot[b] = b_bot
			if level > 0.0:
				if shore_x >= 0.0 and shore_y == level:
					pass
				else:
					if shore_x >= 0.0:
						_water_shore_runs.append(Vector3(shore_x, float(x) - shore_x, shore_y))
					shore_x = float(x)
					shore_y = level
			elif shore_x >= 0.0:
				_water_shore_runs.append(Vector3(shore_x, float(x) - shore_x, shore_y))
				shore_x = -1.0
			x += step
		for b: int in range(5):
			if open_x[b] >= 0.0:
				(_water_band_runs[b] as Array).append(Rect2(open_x[b], open_top[b], width - open_x[b], open_bot[b] - open_top[b]))
		if shore_x >= 0.0:
			_water_shore_runs.append(Vector3(shore_x, width - shore_x, shore_y))

	for b: int in range(5):
		var col: Color = WATER_BAND_COLORS[b]
		for rect: Rect2 in _water_band_runs[b]:
			if has_vis and not rect.intersects(vis_rect):
				continue
			canvas.draw_rect(rect, col)

	# Wet-sand swash margin + scalloped breaking surf foam right on the live waterline.
	var foam_shift := floorf(time * 2.5)
	var vis_left: float = vis_rect.position.x if has_vis else 0.0
	var vis_right: float = vis_rect.end.x if has_vis else width
	for run: Vector3 in _water_shore_runs:
		var rx := run.x
		var rw := run.y
		var ry := run.z
		if has_vis:
			if rx + rw <= vis_left or rx >= vis_right or ry + 3.0 < vis_rect.position.y or ry - 2.0 > vis_rect.end.y:
				continue
		canvas.draw_rect(Rect2(rx, ry, rw, 1.5), WATER_WET_INNER)
		canvas.draw_rect(Rect2(rx, ry + 1.5, rw, 1.0), WATER_WET_OUTER)
		canvas.draw_rect(Rect2(rx, maxf(0.0, ry - 1.0), rw, 1.0), WATER_FOAM_SOFT)
		var f_end := rx + rw
		var fx := rx
		if has_vis and vis_left > rx:
			fx = rx + floorf((vis_left - rx) / 4.0) * 4.0
		var fx_stop := minf(f_end, vis_right) if has_vis else f_end
		while fx < fx_stop:
			var phase := posmod(int(fx * 0.5) + int(foam_shift), 9)
			if phase < 5:
				var seg := minf(3.0, f_end - fx)
				canvas.draw_rect(Rect2(fx, maxf(0.0, ry - 0.5), seg, 0.5), WATER_FOAM_CREST)
				if phase == 1 or phase == 2:
					canvas.draw_rect(Rect2(fx + 0.5, maxf(0.0, ry - 1.5), maxf(0.5, seg - 1.0), 0.5), WATER_FOAM_CREST)
			elif phase == 6 or phase == 7:
				canvas.draw_rect(Rect2(fx, ry + 1.0, minf(2.0, f_end - fx), 0.5), WATER_FOAM_SOFT)
			if posmod(int(fx * 0.25) + int(foam_shift), 11) == 0:
				canvas.draw_rect(Rect2(fx + 0.5, ry + 0.75, 1.0, 0.5), WATER_GLINT)
			fx += 4.0

	# Layered drifting coastal wavelets and sunlit glints inside the real sea.
	for i: int in range(56):
		var x := 10.0 + float(posmod(i * 139 + 23, maxi(1, int(width) - 20)))
		if has_vis and (x + 6.0 < vis_left or x > vis_right):
			continue
		var level := coastal_waterline_at(samples, fallback, x, width)
		var y := 6.0 + float(posmod(i * 31 + 11, maxi(1, int(maxf(1.0, level - 16.0)))))
		if has_vis and (y + 2.0 < vis_rect.position.y or y - 2.0 > vis_rect.end.y):
			continue
		if y < level - 7.0:
			var drift := fposmod(floorf(time * (1.2 if i % 2 == 0 else 0.7) + float(i % 5)), 6.0) * 0.5
			var wx := x + drift
			var wlen := 3.5 if i % 3 == 0 else 2.5
			canvas.draw_rect(Rect2(wx, y + 0.5, wlen, 0.5), WATER_WAVE_SHADOW)
			canvas.draw_rect(Rect2(wx + 0.5, y, wlen - 0.5, 0.5), WATER_WAVE_CREST)
			if (i + int(time * 2.0)) % 4 == 0:
				canvas.draw_rect(Rect2(wx + 1.0, y - 0.5, 1.0, 0.5), WATER_GLINT)

# A mask is valid only when the caller has assembled all authoritative and
# dynamic exclusions. Empty is allowed only when explicitly certified valid.
func coastal_flats_bands(samples: Array, fallback: float, seed: int, dike_y: float, width: float, exclusions: Array, mask_valid: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not mask_valid or samples.size() < 2 or samples.size() > 1025 or not is_finite(fallback) or not is_finite(width) or width <= 0.0 or not is_finite(dike_y): return result
	for sample: Variant in samples:
		if not (sample is float or sample is int) or not is_finite(float(sample)): return []
	var relevant := _filter_flats_exclusions(exclusions, dike_y, width)
	if relevant.size() == 1 and relevant[0] is Dictionary:
		return []
	var x := 0.0
	var step := maxf(4.0,ceilf(width/160.0))
	var count := 0
	while x + step <= width and count < 160:
		var water := maxf(coastal_waterline_at(samples,fallback,x,width),coastal_waterline_at(samples,fallback,x+step,width))
		var sample_step := width/float(samples.size()-1)
		var first := maxi(0,ceili(x/sample_step))
		var last := mini(samples.size()-1,floori((x+step)/sample_step))
		for index: int in range(first,last+1): water = maxf(water,float(samples[index]))
		var band := Rect2(x,ceilf(water*2.0)*0.5+1.0,step,1.0)
		if band.end.y < dike_y-2.0 and not _coastal_blocked(band,relevant):
			result.append({"rect":band,"kind":"wet","highlight":posmod(count+seed,4)!=0})
		var foot := Rect2(x,dike_y-2.0,step,1.0)
		if water+2.0 < foot.position.y and not _coastal_blocked(foot,relevant):
			result.append({"rect":foot,"kind":"foot","highlight":posmod(count,3)!=0})
		x += step
		count += 1
	return result

func draw_coastal_flats(canvas: CanvasItem, samples: Array, fallback: float, seed: int, dike_y: float, width: float, exclusions: Array, mask_valid: bool = false) -> void:
	if canvas == null or not mask_valid or samples.size() < 2 or samples.size() > 1025 or not is_finite(fallback) or not is_finite(width) or width <= 0.0 or not is_finite(dike_y): return
	for sample: Variant in samples:
		if not (sample is float or sample is int) or not is_finite(float(sample)): return
	for exclusion: Variant in exclusions:
		if not exclusion is Rect2 or not exclusion.position.is_finite() or not exclusion.size.is_finite(): return
	var vis_var: Variant = _canvas_visible_rect(canvas, 16.0)
	var has_vis := vis_var is Rect2
	var vis_rect: Rect2 = vis_var if has_vis else Rect2(0.0, -1000.0, width, 2000.0)
	if has_vis and (vis_rect.end.x <= 0.0 or vis_rect.position.x >= width or vis_rect.position.y >= dike_y):
		return
	var s_count := samples.size()
	var s0 := float(samples[0])
	var sm := float(samples[s_count / 2])
	var s1 := float(samples[s_count - 1])
	var same_samples := is_same(samples, _flats_cache_samples_ref) and s_count == _flats_cache_samples_size and s0 == _flats_cache_s0 and sm == _flats_cache_sm and s1 == _flats_cache_s1
	var same_excl := is_same(exclusions, _flats_cache_excl_ref) or (exclusions.size() <= 64 and exclusions == _flats_cache_excl_copy)
	var cache_ok := same_samples and same_excl and _flats_cache_fallback == fallback and _flats_cache_seed == seed and _flats_cache_dike_y == dike_y and _flats_cache_width == width
	if not cache_ok:
		_flats_cache_samples_ref = samples
		_flats_cache_samples_size = s_count
		_flats_cache_s0 = s0
		_flats_cache_sm = sm
		_flats_cache_s1 = s1
		_flats_cache_fallback = fallback
		_flats_cache_seed = seed
		_flats_cache_dike_y = dike_y
		_flats_cache_width = width
		_flats_cache_excl_ref = exclusions
		_flats_cache_excl_copy = exclusions.duplicate() if exclusions.size() <= 64 else []
		_flats_cache_bands = coastal_flats_bands(samples, fallback, seed, dike_y, width, exclusions, true)
		_flats_cache_patches = coastal_flats_patches(samples, fallback, seed, dike_y, width, exclusions)
	for band: Dictionary in _flats_cache_bands:
		var rect: Rect2 = band.rect
		if has_vis and not rect.intersects(vis_rect):
			continue
		if band.kind == "wet":
			canvas.draw_rect(rect,Color("bbaa82"))
			if band.highlight: canvas.draw_rect(Rect2(rect.position,Vector2(rect.size.x,0.5)),Color("ddd0a4"))
		else:
			canvas.draw_rect(rect,Color("aa9e7e") if band.highlight else Color("958e76"))
	for patch: Dictionary in _flats_cache_patches:
		var p: Vector2 = patch["pos"]
		if has_vis and not vis_rect.has_point(p):
			continue
		match int(patch["kind"]):
			0: # Shallow reflective wet sand; no dark deep-hole silhouette.
				canvas.draw_rect(Rect2(p+Vector2(-3,0),Vector2(6,0.5)),Color("d5c393"))
				canvas.draw_rect(Rect2(p+Vector2(-1,-0.5),Vector2(2,0.5)),Color("e8d7aa"))
			1: # Varied, low reef cluster, within the checked 8x4 footprint.
				canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-3.5,1),p+Vector2(-3,-1),p+Vector2(-1.5,-2),p+Vector2(0,-1),p+Vector2(0.5,1)]),Color("66605a"))
				canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-2.8,-0.5),p+Vector2(-1.5,-1.5),p+Vector2(-0.5,-0.5),p+Vector2(-1,0.5)]),Color("aba38c"))
				canvas.draw_rect(Rect2(p+Vector2(-2.5,-1),Vector2(1,0.5)),Color("cec4a8"))
				canvas.draw_rect(Rect2(p+Vector2(1,0),Vector2(2,1)),Color("8a8170"))
				canvas.draw_rect(Rect2(p+Vector2(1.5,-0.5),Vector2(1,0.5)),Color("cec4a8"))
			2: # A loose, asymmetrical seaweed group, not a harvestable item.
				canvas.draw_rect(Rect2(p+Vector2(-3,0.5),Vector2(6,0.5)),Color("81916a"))
				canvas.draw_line(p+Vector2(-2,1),p+Vector2(-2.5,-1),Color("516f50"),0.5)
				canvas.draw_line(p+Vector2(-1,1),p+Vector2(-0.5,-2),Color("516f50"),0.5)
				canvas.draw_line(p+Vector2(1,1),p+Vector2(2,-0.5),Color("5a7954"),0.5)
				canvas.draw_rect(Rect2(p+Vector2(2.5,0),Vector2(1,0.5)),Color("a4ae80"))

			3: # A pale, shallow tide-pool sheen, not a deep obstacle.
				canvas.draw_rect(Rect2(p+Vector2(-2,-0.5),Vector2(4,1)),Color("b5c5a4"))
				canvas.draw_rect(Rect2(p+Vector2(-1,-1),Vector2(2,0.5)),Color("d9d7b0"))

func _dike_fill_rect(data: PackedByteArray, tex_w: int, tex_h: int, origin_y: float, rect: Rect2, col: Color) -> void:
	var x0 := clampi(roundi(rect.position.x * 4.0), 0, tex_w)
	var x1 := clampi(roundi(rect.end.x * 4.0), 0, tex_w)
	var y0 := clampi(roundi((rect.position.y - origin_y) * 4.0), 0, tex_h)
	var y1 := clampi(roundi((rect.end.y - origin_y) * 4.0), 0, tex_h)
	if x1 <= x0 or y1 <= y0:
		return
	var r8 := col.r8
	var g8 := col.g8
	var b8 := col.b8
	var a8 := col.a8
	if a8 == 255:
		for py: int in range(y0, y1):
			var row_off := py * tex_w * 4
			for px: int in range(x0, x1):
				var off := row_off + px * 4
				data[off] = r8
				data[off + 1] = g8
				data[off + 2] = b8
				data[off + 3] = 255
	else:
		var sa := float(a8) / 255.0
		var inv := 1.0 - sa
		for py: int in range(y0, y1):
			var row_off := py * tex_w * 4
			for px: int in range(x0, x1):
				var off := row_off + px * 4
				var da := float(data[off + 3]) / 255.0
				var out_a := sa + da * inv
				if out_a > 0.0001:
					data[off] = clampi(roundi((float(r8) * sa + float(data[off]) * da * inv) / out_a), 0, 255)
					data[off + 1] = clampi(roundi((float(g8) * sa + float(data[off + 1]) * da * inv) / out_a), 0, 255)
					data[off + 2] = clampi(roundi((float(b8) * sa + float(data[off + 2]) * da * inv) / out_a), 0, 255)
					data[off + 3] = clampi(roundi(out_a * 255.0), 0, 255)

# Draw the seawall beneath the actual raised walk polygons. The caller paints
# those polygons afterward; no guessed entrance or collision is created here.
func draw_coastal_dike(canvas: CanvasItem, geometry: Dictionary, width: float) -> void:
	if canvas == null or not is_finite(width) or width <= 0.0 or not geometry.has("beach_top") or not geometry.has("dike_top") or not geometry.has("village_top"): return
	var b_v: Variant = geometry.get("beach_top")
	var c_v: Variant = geometry.get("dike_top")
	var v_v: Variant = geometry.get("village_top")
	if not (b_v is float or b_v is int) or not (c_v is float or c_v is int) or not (v_v is float or v_v is int): return
	var beach := float(b_v)
	var crest := float(c_v)
	var village := float(v_v)
	if not is_finite(beach) or not is_finite(crest) or not is_finite(village) or beach >= crest or crest >= village: return
	var sea_edge := maxf(beach,crest-2.0)
	var toe := minf(village,crest+8.0)
	if toe <= sea_edge: return
	var vis_var: Variant = _canvas_visible_rect(canvas, 8.0)
	if vis_var is Rect2:
		var vis_rect: Rect2 = vis_var
		if vis_rect.end.x <= 0.0 or vis_rect.position.x >= width or vis_rect.end.y <= sea_edge or vis_rect.position.y >= toe + 2.0:
			return
	var origin_y := sea_edge
	var span_h := toe + 1.5 - origin_y
	if width <= 2048.0 and span_h <= 64.0:
		var dkey := "%.2f:%.2f:%.2f:%.2f:%d" % [beach, crest, village, width, _season]
		var entry: Variant = _dike_tex_cache.get(dkey)
		if not entry is Dictionary:
			var tex_w := maxi(1, ceili(width * 4.0))
			var tex_h := maxi(1, ceili(span_h * 4.0))
			var data := PackedByteArray()
			data.resize(tex_w * tex_h * 4)
			data.fill(0)
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,toe,width,1.5), Color(0.14,0.20,0.12,0.26))
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,sea_edge,width,crest-sea_edge), Color("b5bda5"))
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,sea_edge,width,minf(0.5,crest-sea_edge)), Color("65776c"))
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,sea_edge+0.5,width,minf(0.5,maxf(0.0,crest-sea_edge-0.5))), Color("e1dac0"))
			var cap_x := 0.0
			var cap_i := 0
			while cap_x < width:
				var cw := 13.0 + float(posmod(cap_i * 7, 6))
				if cap_x + cw < width:
					_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(cap_x + cw, sea_edge + 0.5, 0.5, maxf(0.5, crest - sea_edge - 0.5)), Color("7d8d7d"))
				if _season == 3 and cap_i % 3 != 1:
					var sw := maxf(3.0, cw - 2.0)
					_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(cap_x + 1.0, sea_edge + 0.5, sw, 0.75), Color("d6ebf7"))
					_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(cap_x + 1.5, sea_edge + 0.25, sw - 1.0, 0.5), Color("eef7fd"))
				cap_x += cw + 0.5
				cap_i += 1
			var moss_x := 14.0
			var moss_i := 0
			while moss_x < width - 8.0:
				_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(moss_x, sea_edge + 0.25, 2.5, 0.5), Color("5d7b54") if moss_i % 2 == 0 else Color("779164"))
				moss_x += 19.0 + float(posmod(moss_i * 11, 13))
				moss_i += 1
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,crest,width,toe-crest), Color("596b63"))
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,crest,width,minf(0.5,toe-crest)), Color("4b5c54"))
			var row_y := crest+0.5
			var row := 0
			while row_y+1.5 < toe:
				var x := -5.0 if row%2==1 else 0.0
				var index := 0
				while x < width:
					var stone_width := 9.0+float(posmod(index*17+row*11,8))
					var left := maxf(0.0,x)
					var right := minf(width,x+stone_width)
					if right > left:
						var tone_idx := posmod(index*3+row*5,4)
						var color := Color("c4c0a4") if tone_idx == 0 else Color("aeb39b") if tone_idx < 3 else Color("949e8a")
						_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(left,row_y,right-left,2.0), color)
						_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(left,row_y,right-left,0.5), Color("dedac0") if tone_idx == 0 else Color("cbc9ad"))
						_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(left,row_y+1.5,right-left,0.5), Color("6a7d71"))
						if index%6==2 and right-left>4.0:
							_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(left+1.0,row_y+1.0,2.0,0.5), Color("67835d"))
					x += stone_width+0.5
					index += 1
				row_y += 2.5
				row += 1
			if toe - crest >= 3.5:
				for sx: float in [46.0, 118.0, 190.0, 262.0, 334.0, 406.0, 478.0, 550.0, 618.0]:
					if sx + 3.0 < width:
						_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(sx, crest + 1.0, 3.0, 2.0), Color("46544e"))
						_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(sx + 0.5, crest + 1.5, 2.0, 1.0), Color("283432"))
						_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(sx + 0.5, crest + 3.0, 2.0, minf(2.0, toe - crest - 3.5)), Color("5c7853"))
			_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(0,toe-0.5,width,0.5), Color("495c55"))
			var tuft_x := 18.0
			var tuft_i := 0
			while tuft_x < width - 12.0:
				var in_opening := (tuft_x >= 95.0 and tuft_x <= 113.0) or (tuft_x >= 222.0 and tuft_x <= 252.0)
				if not in_opening:
					var tc_dark := Color("9bb3c4") if _season == 3 else Color("427433")
					var tc_hi := Color("dce9f2") if _season == 3 else Color("77b052")
					_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(tuft_x, toe + 0.5, 2.5, 0.5), tc_dark)
					_dike_fill_rect(data, tex_w, tex_h, origin_y, Rect2(tuft_x + 0.5, toe, 1.5, 0.5), tc_hi)
				tuft_x += 23.0 + float(posmod(tuft_i * 7, 11))
				tuft_i += 1
			var img := Image.create_from_data(tex_w, tex_h, false, Image.FORMAT_RGBA8, data)
			entry = {"tex": ImageTexture.create_from_image(img), "h": float(tex_h) * 0.25}
			if _dike_tex_cache.size() >= 16:
				_dike_tex_cache.clear()
			_dike_tex_cache[dkey] = entry
		var baked: Dictionary = entry
		canvas.draw_texture_rect(baked["tex"] as Texture2D, Rect2(0.0, origin_y, width, float(baked["h"])), false)
		return
	# Grounded drop shadow onto the village verge just south of the seawall toe.
	canvas.draw_rect(Rect2(0,toe,width,1.5),Color(0.14,0.20,0.12,0.26))
	# Sea-facing wet masonry apron + sunlit granite coping capstone.
	canvas.draw_rect(Rect2(0,sea_edge,width,crest-sea_edge),Color("b5bda5"))
	canvas.draw_rect(Rect2(0,sea_edge,width,minf(0.5,crest-sea_edge)),Color("65776c"))
	canvas.draw_rect(Rect2(0,sea_edge+0.5,width,minf(0.5,maxf(0.0,crest-sea_edge-0.5))),Color("e1dac0"))
	var cap_x := 0.0
	var cap_i := 0
	while cap_x < width:
		var cw := 13.0 + float(posmod(cap_i * 7, 6))
		if cap_x + cw < width:
			canvas.draw_rect(Rect2(cap_x + cw, sea_edge + 0.5, 0.5, maxf(0.5, crest - sea_edge - 0.5)), Color("7d8d7d"))
		if _season == 3 and cap_i % 3 != 1:
			var sw := maxf(3.0, cw - 2.0)
			canvas.draw_rect(Rect2(cap_x + 1.0, sea_edge + 0.5, sw, 0.75), Color("d6ebf7"))
			canvas.draw_rect(Rect2(cap_x + 1.5, sea_edge + 0.25, sw - 1.0, 0.5), Color("eef7fd"))
		cap_x += cw + 0.5
		cap_i += 1
	# Tidewater barnacle & wet-moss flecks clinging cleanly along sea-facing granite toe.
	var moss_x := 14.0
	var moss_i := 0
	while moss_x < width - 8.0:
		canvas.draw_rect(Rect2(moss_x, sea_edge + 0.25, 2.5, 0.5), Color("5d7b54") if moss_i % 2 == 0 else Color("779164"))
		moss_x += 19.0 + float(posmod(moss_i * 11, 13))
		moss_i += 1
	# Recessed dark mortar backing & coping overhang shadow along seawall face.
	canvas.draw_rect(Rect2(0,crest,width,toe-crest),Color("596b63"))
	canvas.draw_rect(Rect2(0,crest,width,minf(0.5,toe-crest)),Color("4b5c54"))
	var row_y := crest+0.5
	var row := 0
	while row_y+1.5 < toe:
		var x := -5.0 if row%2==1 else 0.0
		var index := 0
		while x < width:
			var stone_width := 9.0+float(posmod(index*17+row*11,8))
			var left := maxf(0.0,x)
			var right := minf(width,x+stone_width)
			if right > left:
				var tone_idx := posmod(index*3+row*5,4)
				var color := Color("c4c0a4") if tone_idx == 0 else Color("aeb39b") if tone_idx < 3 else Color("949e8a")
				canvas.draw_rect(Rect2(left,row_y,right-left,2.0),color)
				canvas.draw_rect(Rect2(left,row_y,right-left,0.5),Color("dedac0") if tone_idx == 0 else Color("cbc9ad"))
				canvas.draw_rect(Rect2(left,row_y+1.5,right-left,0.5),Color("6a7d71"))
				if index%6==2 and right-left>4.0:
					# Subtle coastal sea-moss patina clinging to weathered stone.
					canvas.draw_rect(Rect2(left+1.0,row_y+1.0,2.0,0.5),Color("67835d"))
			x += stone_width+0.5
			index += 1
		row_y += 2.5
		row += 1
	# Carved stone drainage scuppers spaced cleanly along seawall masonry.
	if toe - crest >= 3.5:
		for sx: float in [46.0, 118.0, 190.0, 262.0, 334.0, 406.0, 478.0, 550.0, 618.0]:
			if sx + 3.0 < width:
				canvas.draw_rect(Rect2(sx, crest + 1.0, 3.0, 2.0), Color("46544e"))
				canvas.draw_rect(Rect2(sx + 0.5, crest + 1.5, 2.0, 1.0), Color("283432"))
				canvas.draw_rect(Rect2(sx + 0.5, crest + 3.0, 2.0, minf(2.0, toe - crest - 3.5)), Color("5c7853"))
	canvas.draw_rect(Rect2(0,toe-0.5,width,0.5),Color("495c55"))
	# Warm-green coastal grass & sea-oat tufts grounding the seawall south toe (clearing pier & river approach).
	var tuft_x := 18.0
	var tuft_i := 0
	while tuft_x < width - 12.0:
		var in_opening := (tuft_x >= 95.0 and tuft_x <= 113.0) or (tuft_x >= 222.0 and tuft_x <= 252.0)
		if not in_opening:
			var tc_dark := Color("9bb3c4") if _season == 3 else Color("427433")
			var tc_hi := Color("dce9f2") if _season == 3 else Color("77b052")
			canvas.draw_rect(Rect2(tuft_x, toe + 0.5, 2.5, 0.5), tc_dark)
			canvas.draw_rect(Rect2(tuft_x + 0.5, toe, 1.5, 0.5), tc_hi)
		tuft_x += 23.0 + float(posmod(tuft_i * 7, 11))
		tuft_i += 1

# Horizontal hatch segments are clipped to the supplied polygon. Concave shapes
# may return several separate pairs on one row; nothing outside is painted.
func coastal_polygon_rows(polygon: PackedVector2Array, spacing: float = 2.0) -> Array[PackedVector2Array]:
	var rows: Array[PackedVector2Array] = []
	if polygon.size() < 3 or not is_finite(spacing) or spacing < 0.5: return rows
	var top := INF
	var bottom := -INF
	for point: Vector2 in polygon:
		if not is_finite(point.x) or not is_finite(point.y): return rows
		top = minf(top,point.y)
		bottom = maxf(bottom,point.y)
	if bottom-top > 4096.0: return rows
	var y := top+spacing*0.5
	while y < bottom:
		var crossings: Array[float] = []
		for i: int in range(polygon.size()):
			var a := polygon[i]
			var b := polygon[(i+1)%polygon.size()]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
				crossings.append(a.x+(y-a.y)*(b.x-a.x)/(b.y-a.y))
		crossings.sort()
		for i: int in range(0,crossings.size()-1,2):
			rows.append(PackedVector2Array([Vector2(crossings[i],y),Vector2(crossings[i+1],y)]))
		y += spacing
	return rows

func _walk_surface_key(polygon: PackedVector2Array) -> String:
	var parts := PackedStringArray()
	parts.resize(polygon.size())
	for i: int in range(polygon.size()):
		var pt: Vector2 = polygon[i]
		parts[i] = "%.3f,%.3f" % [pt.x, pt.y]
	return "|".join(parts)

func draw_coastal_walk_surface(canvas: CanvasItem, polygon: PackedVector2Array) -> void:
	if canvas == null or polygon.size() < 3: return
	for pt: Vector2 in polygon:
		if not pt.is_finite():
			return
	var key := _walk_surface_key(polygon)
	var cached: Dictionary
	if _walk_surface_cache.has(key):
		cached = _walk_surface_cache[key]
	else:
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		var shadow_poly := PackedVector2Array()
		shadow_poly.resize(polygon.size())
		for i: int in range(polygon.size()):
			bounds = bounds.expand(polygon[i])
			shadow_poly[i] = polygon[i] + Vector2(1.0, 1.5)
		var planks := coastal_polygon_rows(polygon, 2.5)
		var pilings: Array[Vector2] = []
		var rails: Array[PackedVector2Array] = []
		var ropes: Array[PackedVector2Array] = []
		var left_posts: Array[Vector2] = []
		var right_posts: Array[Vector2] = []
		var top_y := INF
		var bot_y := -INF
		for seg: PackedVector2Array in planks:
			top_y = minf(top_y, seg[0].y)
			bot_y = maxf(bot_y, seg[0].y)
		for idx: int in range(planks.size()):
			var seg := planks[idx]
			var lx := seg[0].x + 0.5
			var rx := seg[1].x - 0.5
			var y := seg[0].y
			if rx - lx <= 3.5:
				continue
			if idx % 7 == 2 or idx == planks.size() - 1:
				pilings.append(Vector2(lx - 1.5, y))
				pilings.append(Vector2(rx, y))
			if idx % 5 == 1:
				left_posts.append(Vector2(lx - 0.5, y - 1.5))
				right_posts.append(Vector2(rx - 0.5, y - 1.5))
			if idx > 0:
				var prev := planks[idx - 1]
				var plx := prev[0].x + 0.5
				var prx := prev[1].x - 0.5
				if prx - plx > 3.5 and y - prev[0].y <= 3.0 and y > top_y + 2.0 and y < bot_y - 2.0:
					if absf(lx - plx) <= 1.5:
						rails.append(PackedVector2Array([Vector2(plx, prev[0].y - 1.5), Vector2(lx, y - 1.5)]))
					if absf(rx - prx) <= 1.5:
						rails.append(PackedVector2Array([Vector2(prx - 0.5, prev[0].y - 1.5), Vector2(rx - 0.5, y - 1.5)]))
		for i: int in range(left_posts.size() - 1):
			var pa := left_posts[i]
			var pb := left_posts[i + 1]
			if pb.y - pa.y <= 20.0:
				var mid := (pa + pb) * 0.5 + Vector2(-0.5, 1.5)
				ropes.append(PackedVector2Array([pa, mid, pb]))
		for i: int in range(right_posts.size() - 1):
			var pa := right_posts[i]
			var pb := right_posts[i + 1]
			if pb.y - pa.y <= 20.0:
				var mid := (pa + pb) * 0.5 + Vector2(0.5, 1.5)
				ropes.append(PackedVector2Array([pa, mid, pb]))
		cached = {
			"bounds": bounds.grow(8.0),
			"shadow": shadow_poly,
			"planks": planks,
			"pilings": pilings,
			"rails": rails,
			"ropes": ropes,
		}
		_walk_surface_cache[key] = cached
	var vis_var: Variant = _canvas_visible_rect(canvas, 8.0)
	if vis_var is Rect2 and not (cached["bounds"] as Rect2).intersects(vis_var as Rect2):
		return
	# Vertical timber support pilings anchored outside the pier deck with wet-tide bases & water ripples.
	for pile: Vector2 in cached["pilings"]:
		var px := pile.x
		var py := pile.y
		canvas.draw_rect(Rect2(px, py - 0.5, 1.5, 4.5), Color("4f311f"))
		canvas.draw_rect(Rect2(px, py - 0.5, 0.5, 4.5), Color("8a5d3a"))
		canvas.draw_rect(Rect2(px, py + 3.0, 1.5, 1.0), Color("2b4e4a"))
		canvas.draw_rect(Rect2(px - 0.5, py + 4.0, 2.5, 0.5), Color(0.72, 0.90, 0.92, 0.62))
	# Drop shadow beneath pier/bridge deck over sand and water.
	canvas.draw_colored_polygon(cached["shadow"], Color(0.08, 0.14, 0.16, 0.28))
	# Dark weathered timber border framing the deck edges.
	canvas.draw_colored_polygon(polygon, Color("6d472d"))
	var planks_list: Array = cached["planks"]
	var row := 0
	for segment: PackedVector2Array in planks_list:
		var left := segment[0] + Vector2(0.5, 0.0)
		var right := segment[1] - Vector2(0.5, 0.0)
		var span := right.x - left.x
		if span <= 0.5:
			row += 1
			continue
		var plank_col := Color("be935e") if row % 3 == 0 else Color("b38754") if row % 3 == 1 else Color("c89d68")
		# Individual weathered timber plank with crisp sunlit top rim, subtle salt grain & warm recessed seam.
		canvas.draw_rect(Rect2(left.x, left.y - 1.0, span, 2.0), plank_col)
		canvas.draw_rect(Rect2(left.x, left.y - 1.0, span, 0.5), Color("dfc28d") if row % 2 == 0 else Color("d1b17a"))
		canvas.draw_rect(Rect2(left.x, left.y + 1.0, span, 0.5), Color("8c643e"))
		if span > 5.0 and row % 4 != 3:
			var gx := left.x + 1.5 + float(posmod(row * 7, maxi(1, int(span - 4.0))))
			canvas.draw_rect(Rect2(gx, left.y, minf(2.0, right.x - gx - 1.0), 0.5), Color("966d43") if row % 2 == 0 else Color("d7b884"))
		# Side edge beams + iron bolt heads + periodic pier mooring posts.
		if span > 3.5:
			canvas.draw_rect(Rect2(left.x, left.y - 1.0, 1.0, 2.5), Color("8d603b"))
			canvas.draw_rect(Rect2(right.x - 1.0, left.y - 1.0, 1.0, 2.5), Color("8d603b"))
			if row % 2 == 0:
				canvas.draw_rect(Rect2(left.x + 1.0, left.y - 0.5, 0.5, 0.5), Color("4f3c33"))
				canvas.draw_rect(Rect2(right.x - 1.5, left.y - 0.5, 0.5, 0.5), Color("4f3c33"))
			if row % 5 == 1:
				# Sturdy timber pier posts along both edges of the boardwalk.
				for px: float in [left.x - 0.5, right.x - 1.0]:
					canvas.draw_rect(Rect2(px, left.y - 2.5, 1.5, 3.0), Color("5b3926"))
					canvas.draw_rect(Rect2(px, left.y - 2.5, 1.5, 0.5), Color("e5c994"))
		row += 1
	# Grounded stone-and-timber landing threshold apron at the south entrance of each boardwalk.
	if not planks_list.is_empty():
		var south: PackedVector2Array = planks_list[-1]
		var sx0 := south[0].x - 0.5
		var sspan := (south[1].x + 0.5) - sx0
		if sspan > 3.0:
			canvas.draw_rect(Rect2(sx0, south[0].y + 1.5, sspan, 2.0), Color("7d725c"))
			canvas.draw_rect(Rect2(sx0 + 0.5, south[0].y + 1.5, sspan - 1.0, 1.5), Color("b8ae90"))
			canvas.draw_rect(Rect2(sx0 + 0.5, south[0].y + 1.5, sspan - 1.0, 0.5), Color("e0d5b5"))
	# Low weathered timber side handrails & sagging marine ropes between pier posts.
	for rail: PackedVector2Array in cached["rails"]:
		canvas.draw_line(rail[0], rail[1], Color("6d4429"), 1.0)
		canvas.draw_line(rail[0] + Vector2(0.0, -0.5), rail[1] + Vector2(0.0, -0.5), Color("cfa972"), 0.5)
	for rope: PackedVector2Array in cached.get("ropes", []):
		canvas.draw_polyline(rope, Color("7d6644"), 1.0)
		canvas.draw_polyline(PackedVector2Array([rope[0] + Vector2(0, -0.25), rope[1] + Vector2(0, -0.25), rope[2] + Vector2(0, -0.25)]), Color("c4ab7e"), 0.5)

# Roads are painted from the supplied authoritative centerline and width. The
# darker rim and sparse sand flecks stay inside that visual stroke.
func draw_coastal_road(canvas: CanvasItem, points: PackedVector2Array, width: float, seed: int) -> void:
	if points.size()<2 or not is_finite(width) or width<=0.0: return
	canvas.draw_polyline(points,Color("ad8b60"),width)
	if width>1.0: canvas.draw_polyline(points,Color("d7b67b"),width-1.0)
	if width<4.0: return
	for i: int in range(points.size()-1):
		var segment := points[i+1]-points[i]
		var length := segment.length()
		if length<4.0: continue
		var normal := Vector2(-segment.y,segment.x)/length
		var count := mini(16,int(length/12.0))
		for j: int in range(count):
			var t := (float(j)+0.5)/float(count)
			var side := float(posmod(i*29+j*17+seed,5)-2)*minf(0.5,(width-3.0)/4.0)
			var at := points[i]+segment*t+normal*side
			canvas.draw_rect(Rect2(at,Vector2(1.0,0.5)),Color("c6a36f"))

# The caller supplies already tide-clipped scanline segments inside the real
# lake polygon. Marks never author a shoreline, obstacle or extra water area.
func coastal_lake_marks(rows: Array) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	for index: int in range(rows.size()):
		var row: Variant = rows[index]
		if not row is PackedVector2Array or row.size()!=2: continue
		var a: Vector2 = row[0]
		var b: Vector2 = row[1]
		if not is_finite(a.x) or not is_finite(a.y) or not is_finite(b.x) or not is_finite(b.y): continue
		if not is_equal_approx(a.y,b.y) or b.x-a.x < 2.0: continue
		# Two tiny inside-edge marks suggest shoreline without painting land.
		marks.append({"a":Vector2(a.x+0.5,a.y),"b":Vector2(a.x+1.0,a.y),"kind":0})
		marks.append({"a":Vector2(b.x-1.0,a.y),"b":Vector2(b.x-0.5,a.y),"kind":0})
		# Infrequent, short and low-contrast glints within the same segment.
		if index%6==2 and b.x-a.x>=6.0:
			var start := a.x+2.0+float((index*7)%3)*0.5
			var finish := minf(start+2.0,b.x-1.0)
			if finish>start: marks.append({"a":Vector2(start,a.y),"b":Vector2(finish,a.y),"kind":1})
	return marks

func draw_coastal_lake_details(canvas: CanvasItem, rows: Array) -> void:
	for mark: Dictionary in coastal_lake_marks(rows):
		var color := Color("9abca6") if int(mark.kind)==0 else Color("a5ccc0")
		canvas.draw_line(mark.a,mark.b,color,0.5)
	if _season == 3 or rows.size() < 8:
		return
	var pad_count := 0
	for i: int in range(2, rows.size() - 2, maxi(3, rows.size() / 4)):
		var span: PackedVector2Array = rows[i]
		var w := span[1].x - span[0].x
		if w < 10.0: continue
		var px := span[0].x + w * (0.28 if pad_count % 2 == 0 else 0.72)
		var py := span[0].y
		canvas.draw_rect(Rect2(px - 1.5, py - 0.5, 3.0, 1.5), Color("3c703b"))
		canvas.draw_rect(Rect2(px - 1.0, py - 0.5, 2.0, 1.0), Color("5da34a"))
		if _season < 2 and pad_count % 2 == 0:
			canvas.draw_rect(Rect2(px - 0.5, py - 1.0, 1.0, 1.0), Color("f5b6c8"))
		pad_count += 1
		if pad_count >= 4: break

# Presentation-only helpers. Anchors and state come exclusively from Core.
# All dimensions are in world units; the existing camera scales these 4x.
func draw_community_minecart(canvas: CanvasItem, anchor: Vector2, unlocked: bool) -> void:
	var p := anchor
	var cart_tex := minecart_prop()
	if cart_tex != null:
		var cw := float(cart_tex.get_width()) * 0.48
		var ch := float(cart_tex.get_height()) * 0.48
		canvas.draw_rect(Rect2(p + Vector2(-cw * 0.44, -1.0), Vector2(cw * 0.88, 1.5)), Color(0.10, 0.14, 0.18, 0.28))
		var tint := Color.WHITE if unlocked else Color(0.82, 0.80, 0.76, 0.90)
		canvas.draw_texture_rect(cart_tex, Rect2(p + Vector2(-cw * 0.5, -ch + 1.0), Vector2(cw, ch)), false, tint)
		if not unlocked:
			# Grounded wooden wheel-chock barricade + amber lock seal instead of a diagonal scar line.
			canvas.draw_rect(Rect2(p + Vector2(-7.0, -2.5), Vector2(14.0, 1.5)), Color("6d4227"))
			canvas.draw_rect(Rect2(p + Vector2(-6.5, -2.0), Vector2(13.0, 0.75)), Color("b57842"))
			canvas.draw_rect(Rect2(p + Vector2(-1.5, -3.5), Vector2(3.0, 2.5)), Color("f4c66a"))
			canvas.draw_rect(Rect2(p + Vector2(-0.5, -2.5), Vector2(1.0, 1.0)), Color("443039"))
		return
	# Wheels and rails sit on the same ground anchor as the original marker.
	canvas.draw_rect(Rect2(p+Vector2(-6.5,-1.0),Vector2(13,0.5)),Color("80503d"))
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-7),p+Vector2(6,-7),p+Vector2(5,-2),p+Vector2(-5,-2)]),Color("80503d"))
	canvas.draw_rect(Rect2(p+Vector2(-5.5,-6.5),Vector2(11,1)),Color("b57842"))
	canvas.draw_rect(Rect2(p+Vector2(-5,-4),Vector2(10,0.5)),Color("d18e46"))
	canvas.draw_rect(Rect2(p+Vector2(-5,-7.5),Vector2(10,1)),Color("443039"))
	for x: float in [-4.0,3.5]:
		canvas.draw_rect(Rect2(p+Vector2(x,-6.5),Vector2(0.5,4)),Color("65758a"))
		canvas.draw_rect(Rect2(p+Vector2(x,-5.5),Vector2(0.5,0.5)),Color("cec4a8"))
	if unlocked:
		for stone: Rect2 in [Rect2(-4,-8.5,3,1.5),Rect2(-1,-9,3,2),Rect2(2,-8.5,2.5,1.5)]:
			canvas.draw_rect(Rect2(p+stone.position,stone.size),Color("8a8170"))
		canvas.draw_rect(Rect2(p+Vector2(-1,-9),Vector2(1.5,0.5)),Color("cec4a8"))
	else:
		canvas.draw_line(p+Vector2(-5,-7),p+Vector2(5,-2.5),Color("f4c66a"),0.75)
	# Draw the visible wheel faces in front of the body, not behind its rim.
	for x: float in [-4.5,2.5]:
		canvas.draw_rect(Rect2(p+Vector2(x,-2),Vector2(3,3)),Color("443039"))
		canvas.draw_rect(Rect2(p+Vector2(x+0.5,-1.5),Vector2(2,2)),Color("65758a"))
		canvas.draw_rect(Rect2(p+Vector2(x+1,-1),Vector2(1,1)),Color("cec4a8"))

func draw_community_quarry(canvas: CanvasItem, anchor: Vector2, unlocked: bool) -> void:
	var p := anchor
	var q_tex := quarry_prop()
	if q_tex != null:
		# The central approach and quarry road stay clear between the two flanking boulders.
		var tint := Color.WHITE if unlocked else Color(0.84, 0.80, 0.74, 0.92)
		canvas.draw_texture_rect(q_tex, Rect2(p + Vector2(-12.5, -10.0), Vector2(9.0, 10.0)), false, tint)
		canvas.draw_texture_rect(q_tex, Rect2(p + Vector2(11.5, -9.0), Vector2(-7.5, 9.0)), false, tint)
		if not unlocked:
			# Small wooden survey post & amber seal beside the quarry boulders.
			canvas.draw_rect(Rect2(p + Vector2(-9.5, -5.0), Vector2(1.5, 5.0)), Color("6d4227"))
			canvas.draw_rect(Rect2(p + Vector2(-11.0, -6.0), Vector2(4.5, 2.5)), Color("f4c66a"))
			canvas.draw_rect(Rect2(p + Vector2(-9.5, -5.0), Vector2(1.5, 0.75)), Color("784126"))
		return
	var dark := Color("66605a") if unlocked else Color("80503d")
	var stone := Color("aba38c") if unlocked else Color("8a8170")
	# The central approach and quarry road stay clear of these two clusters.
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-9,0),p+Vector2(-9,-4),p+Vector2(-7,-8),p+Vector2(-5,-6),p+Vector2(-5,0)]),dark)
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-8.5,-4),p+Vector2(-7,-7),p+Vector2(-5.5,-5),p+Vector2(-6,-2)]),stone)
	canvas.draw_line(p+Vector2(-8,-5),p+Vector2(-7,-6.5),Color("eee2c1"),0.5)
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(7,0),p+Vector2(7,-5),p+Vector2(8,-8),p+Vector2(9,-6),p+Vector2(9,0)]),dark)
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(7.5,-5),p+Vector2(8,-7),p+Vector2(8.5,-5),p+Vector2(8.5,-2)]),stone)
	canvas.draw_line(p+Vector2(7.5,-5.5),p+Vector2(8,-6.5),Color("eee2c1"),0.5)
	if not unlocked: canvas.draw_line(p+Vector2(-8,-1),p+Vector2(-6,-5),Color("f4c66a"),0.5)

func draw_community_pond(canvas: CanvasItem, anchor: Vector2, fish_id: int, ready: bool, upgraded: bool) -> void:
	var p := anchor
	var pond_tex := community_pond_tex(_season == 3)
	if pond_tex != null:
		var pw := float(pond_tex.get_width()) * 0.5
		var ph := float(pond_tex.get_height()) * 0.5
		canvas.draw_rect(Rect2(p + Vector2(-pw * 0.44, -1.5), Vector2(pw * 0.88, 2.0)), Color(0.14, 0.20, 0.12, 0.22))
		var pond_tint := Color("f5fbfd") if upgraded and _season != 3 else Color.WHITE
		canvas.draw_texture_rect(pond_tex, Rect2(p + Vector2(-pw * 0.5, -ph + 2.0), Vector2(pw, ph)), false, pond_tint)
		if fish_id > 0:
			canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-6.5,-5.5),p+Vector2(-5.5,-6.2),p+Vector2(-3.5,-6.2),p+Vector2(-2.5,-5.2),p+Vector2(-3.5,-4.2),p+Vector2(-5.5,-4.2)]),Color("fff0bb"))
			canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-6.5,-5.2),p+Vector2(-7.5,-6.0),p+Vector2(-7.5,-4.4)]),Color("f4c66a"))
			canvas.draw_rect(Rect2(p+Vector2(-3.5,-5.7),Vector2(0.5,0.5)),Color("214354"))
		if ready:
			canvas.draw_rect(Rect2(p+Vector2(6.5,-5.5),Vector2(1.5,1.5)),Color("f4c66a"))
			canvas.draw_rect(Rect2(p+Vector2(7.0,-5.5),Vector2(0.5,0.5)),Color("fff5d8"))
		return
	# Soft outer ground shadow & weathered rounded granite/mossy stone rim.
	canvas.draw_colored_polygon(PackedVector2Array([
		p+Vector2(-15.5,-5.5), p+Vector2(-12.5,-9.5), p+Vector2(-2.5,-10.0), p+Vector2(6.5,-8.5),
		p+Vector2(13.0,-5.5), p+Vector2(14.0,-1.5), p+Vector2(10.5,1.0), p+Vector2(-11.5,1.0), p+Vector2(-15.5,-1.5)
	]), Color(0.14, 0.20, 0.12, 0.25))
	var rim_dark := Color("5f5a53") if upgraded else Color("6a5b4a")
	var rim_mid := Color("a8a08a") if upgraded else Color("988e78")
	var rim_hi := Color("dcd4b8") if upgraded else Color("cfc6ab")
	canvas.draw_colored_polygon(PackedVector2Array([
		p+Vector2(-15.0,-6.0), p+Vector2(-12.0,-9.5), p+Vector2(-2.0,-10.0), p+Vector2(6.0,-8.5),
		p+Vector2(12.5,-5.5), p+Vector2(13.5,-2.0), p+Vector2(10.0,0.5), p+Vector2(-11.0,0.5), p+Vector2(-15.0,-2.0)
	]), rim_dark)
	# Individual rounded rim stones around the basin.
	for stone: Array in [
		[Vector2(-14.5,-5.5), Vector2(3.5,2.5), true], [Vector2(-11.0,-9.0), Vector2(4.5,2.5), true],
		[Vector2(-6.0,-9.5), Vector2(4.5,2.0), false], [Vector2(-1.0,-9.5), Vector2(5.0,2.0), true],
		[Vector2(4.5,-8.0), Vector2(4.5,2.0), false], [Vector2(9.0,-6.0), Vector2(4.0,2.5), true],
		[Vector2(9.5,-2.5), Vector2(3.5,2.5), false], [Vector2(5.0,-1.5), Vector2(4.5,2.0), true],
		[Vector2(0.0,-1.5), Vector2(4.5,2.0), false], [Vector2(-5.5,-1.5), Vector2(5.0,2.0), true],
		[Vector2(-11.0,-1.5), Vector2(5.0,2.0), false], [Vector2(-14.5,-3.0), Vector2(3.0,2.0), true]
	]:
		var sp: Vector2 = p + stone[0]
		var ss: Vector2 = stone[1]
		canvas.draw_rect(Rect2(sp, ss), rim_mid)
		canvas.draw_rect(Rect2(sp, Vector2(ss.x, 0.5)), rim_hi if stone[2] else rim_mid.lightened(0.12))
	# Mossy edge accents on 2 rim boulders.
	canvas.draw_rect(Rect2(p + Vector2(-10.5, -8.5), Vector2(2.0, 1.0)), Color("587d44"))
	canvas.draw_rect(Rect2(p + Vector2(5.5, -1.5), Vector2(2.0, 0.5)), Color("587d44"))
	# Layered coastal teal & translucent shallow aqua water basin.
	canvas.draw_colored_polygon(PackedVector2Array([
		p+Vector2(-13.0,-5.5), p+Vector2(-10.5,-8.0), p+Vector2(-2.0,-8.5), p+Vector2(5.5,-7.0),
		p+Vector2(11.0,-4.5), p+Vector2(11.5,-2.5), p+Vector2(9.0,-1.5), p+Vector2(-10.0,-1.5), p+Vector2(-13.0,-2.5)
	]), Color("255468"))
	canvas.draw_colored_polygon(PackedVector2Array([
		p+Vector2(-11.5,-5.0), p+Vector2(-9.5,-7.0), p+Vector2(-2.5,-7.5), p+Vector2(4.5,-6.2),
		p+Vector2(9.5,-4.0), p+Vector2(9.5,-2.5), p+Vector2(-9.0,-2.0), p+Vector2(-11.5,-3.0)
	]), Color("3d8699"))
	canvas.draw_colored_polygon(PackedVector2Array([
		p+Vector2(-9.5,-4.5), p+Vector2(-7.5,-6.0), p+Vector2(-2.0,-6.5), p+Vector2(3.5,-5.5),
		p+Vector2(6.5,-3.8), p+Vector2(6.0,-2.8), p+Vector2(-8.0,-2.8)
	]), Color("63adba"))
	# Two small pixel lily pads (one with pink lotus blossom) + water glints.
	canvas.draw_rect(Rect2(p + Vector2(-2.5, -6.0), Vector2(3.0, 2.0)), Color("3d803d"))
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -6.0), Vector2(2.0, 1.0)), Color("7cb83e"))
	canvas.draw_rect(Rect2(p + Vector2(-1.5, -5.5), Vector2(1.0, 0.5)), Color("f2c2ac"))
	canvas.draw_rect(Rect2(p + Vector2(4.0, -4.5), Vector2(2.5, 1.5)), Color("3d803d"))
	canvas.draw_rect(Rect2(p + Vector2(4.5, -4.5), Vector2(1.5, 0.5)), Color("7cb83e"))
	canvas.draw_line(p + Vector2(-8.0, -6.5), p + Vector2(-5.0, -6.5), Color("c4e6e3"), 0.5)
	canvas.draw_rect(Rect2(p + Vector2(1.5, -3.5), Vector2(2.5, 0.5)), Color("c4e6e3"))
	if fish_id > 0:
		canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-8.5,-4.5),p+Vector2(-7.5,-5.2),p+Vector2(-5.5,-5.2),p+Vector2(-4.5,-4.2),p+Vector2(-5.5,-3.2),p+Vector2(-7.5,-3.2)]),Color("fff0bb"))
		canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-8.5,-4.2),p+Vector2(-9.5,-5.0),p+Vector2(-9.5,-3.4)]),Color("f4c66a"))
		canvas.draw_rect(Rect2(p+Vector2(-5.5,-4.7),Vector2(0.5,0.5)),Color("214354"))
	if ready:
		canvas.draw_rect(Rect2(p+Vector2(7.5,-4.0),Vector2(1.5,1.5)),Color("f4c66a"))
		canvas.draw_rect(Rect2(p+Vector2(8.0,-4.0),Vector2(0.5,0.5)),Color("fff5d8"))

# Paint all road surfaces first. Caller supplies only union-exterior edge segments
# after excluding intersections with other roads; roads remain Core-owned geometry.
func draw_coastal_road_surface(canvas: CanvasItem, points: PackedVector2Array, width: float, style: String = "village") -> void:
	if points.size() < 2 or not is_finite(width) or width <= 0.0: return
	for point: Vector2 in points:
		if not is_finite(point.x) or not is_finite(point.y): return
	var base := Color("c6ae82")
	var crown := Color("d5c095")
	if style == "mine":
		base = Color("a29a86")
		crown = Color("b6ae99")
	elif style == "farm":
		base = Color("d1ab72")
		crown = Color("e1bf89")
	canvas.draw_polyline(points,base,width)
	if width >= 3.0:
		canvas.draw_polyline(points,crown,width - 1.5)

func draw_coastal_road_edge(canvas: CanvasItem, a: Vector2, b: Vector2) -> void:
	if not is_finite(a.x) or not is_finite(a.y) or not is_finite(b.x) or not is_finite(b.y) or a == b: return
	canvas.draw_line(a,b,Color("9e784c"),0.5)

# Caller supplies horizontal segments already clipped to the authoritative road
# union. The paving remains inside each segment and never adds a road surface.
func draw_village_stone_paving(canvas: CanvasItem, road_rows: Array) -> void:
	for value: Variant in road_rows:
		if not value is PackedVector2Array or value.size() != 2: continue
		var a: Vector2 = value[0]
		var b: Vector2 = value[1]
		if not is_finite(a.x) or not is_finite(a.y) or not is_finite(b.x) or not is_finite(b.y): continue
		if absf(a.y-b.y) > 0.001 or b.x-a.x < 3.0: continue
		var stagger := 1.5 if posmod(int(a.y * 0.5), 2) == 1 else 0.0
		var x := ceilf((a.x + 0.5) / 3.5) * 3.5 + stagger
		if x < a.x + 0.5: x += 3.5
		while x + 2.5 <= b.x - 0.5:
			var h := posmod(int(x * 3.0) + int(a.y * 7.0), 4)
			var stone_col := Color("dfd5b6") if h == 0 else Color("cabf9f") if h < 3 else Color("b4aa8e")
			canvas.draw_rect(Rect2(x, a.y - 0.5, 2.5, 1.0), stone_col)
			canvas.draw_rect(Rect2(x, a.y + 0.5, 2.5, 0.5), Color("948a72"))
			x += 3.5

# Conservative containment: reject if the polygon cuts into the rectangle,
# including a concave notch whose corners alone would not reveal the overlap.
func _village_rect_in_polygon(box: Rect2, polygon: PackedVector2Array) -> bool:
	if polygon.size() < 3 or not box.has_area(): return false
	for v: Vector2 in polygon:
		if not is_finite(v.x) or not is_finite(v.y): return false
	var corners := PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
	for point: Vector2 in corners:
		if not Geometry2D.is_point_in_polygon(point,polygon): return false
	for i: int in range(polygon.size()):
		var a := polygon[i]
		var b := polygon[(i+1)%polygon.size()]
		if box.has_point(a): return false
		for j: int in range(4):
			if Geometry2D.segment_intersects_segment(a,b,corners[j],corners[(j+1)%4]) != null: return false
	return true

# Visual fishing-work materials only. A valid Core/Bridge-derived site polygon
# and complete exclusion mask are mandatory; no fake obstacle or interaction.
func _village_harbor_allowed(anchor: Vector2, available_polygon: PackedVector2Array, exclusions: Array, mask_valid: bool) -> bool:
	if not mask_valid or not is_finite(anchor.x) or not is_finite(anchor.y): return false
	var footprint := Rect2(anchor-Vector2(9,6),Vector2(18,12))
	if not _village_rect_in_polygon(footprint,available_polygon): return false
	for value: Variant in exclusions:
		if not value is Rect2: return false
		if footprint.intersects(value): return false
	return true

func draw_village_harbor_work(canvas: CanvasItem, anchor: Vector2, available_polygon: PackedVector2Array, exclusions: Array, mask_valid: bool) -> void:
	if not _village_harbor_allowed(anchor,available_polygon,exclusions,mask_valid): return
	# A ground-laid net with cork floats, coiled rope, and weathered wooden crates; render under actors.
	var p := anchor
	canvas.draw_rect(Rect2(p+Vector2(-8,1.5),Vector2(10.5,1.0)),Color(0.14,0.18,0.12,0.22))
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-4),p+Vector2(0,-4.5),p+Vector2(2,0),p+Vector2(-8,1.5)]),Color("3b6967"))
	for y: float in [-3.5,-2,-0.5,1]:
		canvas.draw_line(p+Vector2(-7.5,y),p+Vector2(0,y-0.5),Color("b5ceb4"),0.5)
	for x: float in [-7,-5,-3,-1]:
		canvas.draw_line(p+Vector2(x,-3.5),p+Vector2(x+0.5,1),Color("b5ceb4"),0.5)
	# Two low timber drying pegs + coiled hemp mooring rope.
	for peg: Vector2 in [Vector2(-8.5, -5.0), Vector2(0.5, -5.0)]:
		canvas.draw_rect(Rect2(p + peg, Vector2(1.0, 2.0)), Color("6c422c"))
		canvas.draw_rect(Rect2(p + peg, Vector2(1.0, 0.5)), Color("d5b37c"))
	for fx: float in [-7.5,-4.5,-1.5]:
		canvas.draw_rect(Rect2(p+Vector2(fx,-4.5),Vector2(1.0,1.0)),Color("d89a52"))
		canvas.draw_rect(Rect2(p+Vector2(fx,-4.5),Vector2(1.0,0.5)),Color("f4d38c"))
	canvas.draw_rect(Rect2(p+Vector2(-7.5,2.0),Vector2(4.0,2.5)),Color("b88b52"))
	canvas.draw_rect(Rect2(p+Vector2(-7.0,2.5),Vector2(3.0,1.5)),Color("e7c689"))
	canvas.draw_rect(Rect2(p+Vector2(-6.0,3.0),Vector2(1.0,0.5)),Color("8d6338"))
	# Two weathered wooden fish crates with grounded shadow and sunlit rims.
	canvas.draw_rect(Rect2(p+Vector2(2.5,1.0),Vector2(5.0,0.5)),Color(0.14,0.18,0.12,0.25))
	canvas.draw_rect(Rect2(p+Vector2(2,-3),Vector2(5,4)),Color("6c422c"))
	canvas.draw_rect(Rect2(p+Vector2(2.5,-2.5),Vector2(4,3)),Color("b57842"))
	canvas.draw_rect(Rect2(p+Vector2(2.5,-2.5),Vector2(4,0.5)),Color("e7a94f"))
	canvas.draw_line(p+Vector2(3,-2),p+Vector2(6,0),Color("80503d"),0.5)
	canvas.draw_rect(Rect2(p+Vector2(4,1.5),Vector2(3.5,2.5)),Color("6c422c"))
	canvas.draw_rect(Rect2(p+Vector2(4.5,2.0),Vector2(2.5,1.5)),Color("9b5d3c"))
	canvas.draw_rect(Rect2(p+Vector2(4.5,2.0),Vector2(2.5,0.5)),Color("e7a94f"))
