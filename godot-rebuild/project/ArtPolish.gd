extends RefCounted

const BASE_DIR: String = "res://assets/art/coastal-unified-v1/v8-polish/"
const MAX_CACHE_ENTRIES: int = 128

static var _cache: Dictionary = {}
static var _cache_order: Array[String] = []
static var _exists_cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()
	_cache_order.clear()
	_exists_cache.clear()


static func get_cache_size() -> int:
	return _cache.size()


static func _touch_cache(cache_key: String) -> void:
	var idx: int = _cache_order.find(cache_key)
	if idx >= 0:
		if idx < _cache_order.size() - 1:
			_cache_order.remove_at(idx)
			_cache_order.append(cache_key)
	else:
		_cache_order.append(cache_key)


static func _put_cache(cache_key: String, value: Variant) -> void:
	if _cache.has(cache_key):
		_cache[cache_key] = value
		_touch_cache(cache_key)
		return
	while _cache_order.size() >= MAX_CACHE_ENTRIES:
		var evicted: String = _cache_order.pop_front()
		_cache.erase(evicted)
	_cache[cache_key] = value
	_cache_order.append(cache_key)


static func _valid_key(key: String) -> bool:
	if key.strip_edges().is_empty() or "/" in key or "\\" in key or ".." in key:
		return false
	return key.is_valid_filename() and key == key.strip_edges()


static func has_tex(key: String) -> bool:
	if not _valid_key(key):
		return false
	if _exists_cache.has(key):
		return _exists_cache[key] is bool and _exists_cache[key] == true
	var res_path: String = BASE_DIR + key + ".png"
	var found: bool = ResourceLoader.exists(res_path, "Texture2D") or FileAccess.file_exists(res_path)
	if not found:
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		found = abs_path.is_absolute_path() and FileAccess.file_exists(abs_path)
	if _exists_cache.size() >= MAX_CACHE_ENTRIES * 2:
		_exists_cache.clear()
	_exists_cache[key] = found
	return found


static func get_tex(key: String, target_h: int = 0) -> Texture2D:
	if not _valid_key(key):
		return null

	var safe_h: int = clampi(target_h, 0, 2048)
	var cache_key: String = "%s:%d" % [key, safe_h]
	if _cache.has(cache_key):
		_touch_cache(cache_key)
		var cached: Variant = _cache.get(cache_key)
		return cached as Texture2D if cached is Texture2D else null

	var res_path: String = BASE_DIR + key + ".png"
	var img: Image = null
	if ResourceLoader.exists(res_path, "Texture2D"):
		var loaded: Resource = ResourceLoader.load(res_path, "Texture2D")
		if loaded is Texture2D:
			var imported: Texture2D = loaded as Texture2D
			if safe_h <= 0 or imported.get_height() == safe_h:
				_put_cache(cache_key, imported)
				return imported
			var source: Image = imported.get_image()
			if source != null and not source.is_empty():
				img = source.duplicate() as Image

	if img == null or img.is_empty():
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		img = Image.new()
		# A packed project can globalize res:// to a relative path.
		if abs_path.is_absolute_path() and FileAccess.file_exists(abs_path):
			if img.load(abs_path) != OK:
				img = null
		elif FileAccess.file_exists(res_path):
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
			if bytes.is_empty() or img.load_png_from_buffer(bytes) != OK:
				img = null
	if img == null or img.is_empty() or img.get_width() <= 0 or img.get_height() <= 0:
		_put_cache(cache_key, null)
		return null

	if safe_h > 0 and img.get_height() != safe_h:
		if img.is_compressed() and img.decompress() != OK:
			_put_cache(cache_key, null)
			return null
		var new_w: int = maxi(1, roundi(float(img.get_width()) * float(safe_h) / float(img.get_height())))
		img.resize(new_w, safe_h, Image.INTERPOLATE_NEAREST)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_put_cache(cache_key, tex)
	return tex
