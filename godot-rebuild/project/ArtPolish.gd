extends RefCounted

const BASE_DIR: String = "res://assets/art/coastal-unified-v1/v8-polish/"

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_tex(key: String, target_h: int = 0) -> Texture2D:
	if key.strip_edges().is_empty() or "/" in key or "\\" in key or ".." in key:
		return null
	if not key.is_valid_filename() or key != key.strip_edges():
		return null

	var cache_key: String = "%s:%d" % [key, target_h]
	if _cache.has(cache_key):
		return _cache[cache_key] as Texture2D

	var res_path: String = BASE_DIR + key + ".png"
	var img: Image = null
	if ResourceLoader.exists(res_path, "Texture2D"):
		var loaded: Resource = ResourceLoader.load(res_path, "Texture2D")
		if loaded is Texture2D:
			var imported: Texture2D = loaded as Texture2D
			if target_h <= 0 or imported.get_height() == target_h:
				_cache[cache_key] = imported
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
	if img == null or img.is_empty():
		_cache[cache_key] = null
		return null

	if target_h > 0 and img.get_height() != target_h and img.get_height() > 0:
		if img.is_compressed():
			img.decompress()
		var new_w: int = maxi(1, roundi(float(img.get_width()) * float(target_h) / float(img.get_height())))
		img.resize(new_w, target_h, Image.INTERPOLATE_NEAREST)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex
