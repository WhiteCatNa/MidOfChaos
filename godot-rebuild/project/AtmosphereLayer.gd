extends Node2D
## Self-contained world-space additive emissive glow, coastal water shimmer/caustics,
## and subtle screen-space atmospheric vignette layer for MidOfChaos.
##
## Designed to be instantiated and attached as a child of WorldView or Main.
## Coordinate space: 640x360 world coordinates (PIXEL = 0.5, 4x overworld camera zoom).
## 100% safe and leak-free in both GPU rendering (GL Compatibility / Forward+) and
## Godot --headless Dummy renderer.

const PIXEL: float = 0.5
const GLOW_TEX_SIZE: int = 64
const GLOW_Z_INDEX: int = 20
const WATER_Z_INDEX: int = -2
const CAUSTICS_Z_INDEX: int = -1
const VIGNETTE_CANVAS_LAYER: int = 0

const WATER_SHIMMER_SHADER_PATH: String = "res://shaders/water_shimmer.gdshader"
const CAUSTICS_SHADER_PATH: String = "res://shaders/caustics_overlay.gdshader"
const VIGNETTE_SHADER_PATH: String = "res://shaders/vignette_grade.gdshader"

const SEASON_CAUSTIC_COLORS: Array[Color] = [
	Color(0.56, 0.94, 0.90, 0.20), # 0: Spring
	Color(0.64, 0.98, 0.88, 0.24), # 1: Summer
	Color(0.86, 0.88, 0.72, 0.19), # 2: Autumn
	Color(0.72, 0.90, 1.00, 0.17), # 3: Winter
]

const SEASON_FALLBACK_GLINT_COLORS: Array[Color] = [
	Color(0.86, 0.97, 0.96, 1.0), # 0: Spring
	Color(1.00, 0.96, 0.84, 1.0), # 1: Summer
	Color(0.98, 0.89, 0.72, 1.0), # 2: Autumn
	Color(0.90, 0.96, 1.00, 1.0), # 3: Winter
]


class _AdditiveGlowCanvas extends Node2D:
	var glow_tex: Texture2D = null
	var positions: PackedVector2Array = PackedVector2Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	var colors: PackedColorArray = PackedColorArray()
	var count: int = 0

	func _visible_world_rect(pad: float) -> Rect2:
		var vp: Viewport = get_viewport()
		if vp == null or vp.get_camera_2d() == null:
			return Rect2(-200.0, -100.0, 1040.0, 560.0)
		var vis: Rect2 = vp.get_visible_rect()
		if not vis.has_area():
			return Rect2(-200.0, -100.0, 1040.0, 560.0)
		var inv: Transform2D = get_global_transform_with_canvas().affine_inverse()
		var tl: Vector2 = inv * vis.position
		var br: Vector2 = inv * vis.end
		var min_p := Vector2(minf(tl.x, br.x), minf(tl.y, br.y))
		var max_p := Vector2(maxf(tl.x, br.x), maxf(tl.y, br.y))
		return Rect2(min_p, max_p - min_p).grow(pad)

	func _draw() -> void:
		if count <= 0 or glow_tex == null:
			return
		var vis_rect: Rect2 = _visible_world_rect(36.0)
		for i: int in range(count):
			var pos: Vector2 = positions[i]
			var r: float = radii[i]
			if not pos.is_finite() or not is_finite(r) or r <= 0.05:
				continue
			var rect := Rect2(pos.x - r, pos.y - r, r * 2.0, r * 2.0)
			if not vis_rect.intersects(rect):
				continue
			draw_texture_rect(glow_tex, rect, false, colors[i])


class _WaterShimmerCanvas extends Node2D:
	var white_tex: Texture2D = null
	var water_rect: Rect2 = Rect2()
	var profile_xs: PackedFloat32Array = PackedFloat32Array()
	var profile_ys: PackedFloat32Array = PackedFloat32Array()
	var use_shader: bool = false
	var time_sec: float = 0.0
	var season: int = 0
	var tide_height: float = 0.5
	var weather_code: int = 0
	var glint_tint: Color = Color.WHITE
	var light_level: float = 1.0
	var has_drawn: bool = false
	var _quad_pts: PackedVector2Array = PackedVector2Array()
	var _quad_uvs: PackedVector2Array = PackedVector2Array()
	var _quad_cols: PackedColorArray = PackedColorArray()

	func _init() -> void:
		_quad_pts.resize(4)
		_quad_uvs.resize(4)
		_quad_cols.resize(4)
		_quad_cols.fill(Color.WHITE)

	func _sample_profile_y(x: float, fallback_y: float) -> float:
		var n: int = profile_xs.size()
		if n < 2 or n != profile_ys.size():
			return fallback_y
		if x <= profile_xs[0]:
			return profile_ys[0]
		if x >= profile_xs[n - 1]:
			return profile_ys[n - 1]
		for i: int in range(n - 1):
			var x0: float = profile_xs[i]
			var x1: float = profile_xs[i + 1]
			if x <= x1:
				var span: float = maxf(0.001, x1 - x0)
				return lerpf(profile_ys[i], profile_ys[i + 1], clampf((x - x0) / span, 0.0, 1.0))
		return fallback_y

	func _draw() -> void:
		if not water_rect.has_area():
			return
		has_drawn = true
		if use_shader and white_tex != null:
			var pn: int = profile_xs.size()
			if pn >= 2 and pn == profile_ys.size():
				var top_y: float = water_rect.position.y
				var x_min: float = water_rect.position.x
				var inv_w: float = 1.0 / maxf(1.0, water_rect.size.x)
				for i: int in range(pn - 1):
					var x0: float = profile_xs[i]
					var x1: float = profile_xs[i + 1]
					if x1 <= x0 + 0.01:
						continue
					var y0: float = profile_ys[i] - PIXEL
					var y1: float = profile_ys[i + 1] - PIXEL
					if y0 <= top_y + 0.5 and y1 <= top_y + 0.5:
						continue
					var b0: float = maxf(top_y + 0.25, y0)
					var b1: float = maxf(top_y + 0.25, y1)
					var u0: float = clampf((x0 - x_min) * inv_w, 0.0, 1.0)
					var u1: float = clampf((x1 - x_min) * inv_w, 0.0, 1.0)
					_quad_pts[0] = Vector2(x0, top_y)
					_quad_pts[1] = Vector2(x1, top_y)
					_quad_pts[2] = Vector2(x1, b1)
					_quad_pts[3] = Vector2(x0, b0)
					_quad_uvs[0] = Vector2(u0, 0.0)
					_quad_uvs[1] = Vector2(u1, 0.0)
					_quad_uvs[2] = Vector2(u1, 1.0)
					_quad_uvs[3] = Vector2(u0, 1.0)
					draw_polygon(_quad_pts, _quad_cols, _quad_uvs, white_tex)
				return
			draw_texture_rect(white_tex, water_rect, false, Color.WHITE)
			return
		# Clean procedural pixel-snapped shimmer fallback when shader is unavailable.
		var season_col: Color = SEASON_FALLBACK_GLINT_COLORS[clampi(season, 0, 3)]
		var base_col := Color(
			clampf(season_col.r * glint_tint.r, 0.0, 1.0),
			clampf(season_col.g * glint_tint.g, 0.0, 1.0),
			clampf(season_col.b * glint_tint.b, 0.0, 1.0),
			1.0
		)
		var sun_scale: float = (1.0 if weather_code == 0 else (0.65 if weather_code == 1 else 0.35)) * clampf(light_level, 0.25, 1.25)
		var speed: float = 1.0 + float(clampi(weather_code, 0, 4)) * 0.35
		var t: float = time_sec * speed
		var rows: int = clampi(int(water_rect.size.y / 6.0), 1, 28)
		for row: int in range(rows):
			var frac: float = (float(row) + 0.5) / float(rows)
			var y: float = roundf((water_rect.position.y + frac * water_rect.size.y) / PIXEL) * PIXEL
			var phase: float = float(row) * 1.73
			for k: int in range(4):
				var u: float = fposmod(0.12 + float(k) * 0.24 + sin(t * 0.45 + phase + float(k) * 2.1) * 0.06, 1.0)
				var w: float = roundf((2.0 + (1.0 + sin(t * 2.2 + phase + float(k))) * 1.5) / PIXEL) * PIXEL
				var x: float = roundf((water_rect.position.x + u * maxf(0.0, water_rect.size.x - w)) / PIXEL) * PIXEL
				if y >= _sample_profile_y(x + w * 0.5, water_rect.end.y) - PIXEL:
					continue
				var a: float = (0.12 + 0.14 * sun_scale) * (0.65 + 0.35 * sin(t * 1.9 + phase + float(k) * 1.3))
				draw_rect(Rect2(x, y, w, PIXEL), Color(base_col.r, base_col.g, base_col.b, clampf(a, 0.0, 0.35)))


class _CausticsCanvas extends Node2D:
	var white_tex: Texture2D = null
	var caustics_rect: Rect2 = Rect2()
	var profile_xs: PackedFloat32Array = PackedFloat32Array()
	var profile_ys: PackedFloat32Array = PackedFloat32Array()
	var band_height: float = 18.0
	var use_shader: bool = false
	var time_sec: float = 0.0
	var tint: Color = Color(0.56, 0.94, 0.90, 0.20)
	var intensity: float = 1.0
	var has_drawn: bool = false
	var _quad_pts: PackedVector2Array = PackedVector2Array()
	var _quad_uvs: PackedVector2Array = PackedVector2Array()
	var _quad_cols: PackedColorArray = PackedColorArray()

	func _init() -> void:
		_quad_pts.resize(4)
		_quad_uvs.resize(4)
		_quad_cols.resize(4)
		_quad_cols.fill(Color.WHITE)

	func _draw() -> void:
		if not caustics_rect.has_area() or intensity <= 0.001:
			return
		has_drawn = true
		if use_shader and white_tex != null:
			var pn: int = profile_xs.size()
			if pn >= 2 and pn == profile_ys.size() and band_height > 1.0:
				var x_min: float = caustics_rect.position.x
				var inv_w: float = 1.0 / maxf(1.0, caustics_rect.size.x)
				for i: int in range(pn - 1):
					var x0: float = profile_xs[i]
					var x1: float = profile_xs[i + 1]
					if x1 <= x0 + 0.01:
						continue
					var y0: float = maxf(0.0, profile_ys[i] - PIXEL)
					var y1: float = maxf(0.0, profile_ys[i + 1] - PIXEL)
					if y0 <= 1.0 and y1 <= 1.0:
						continue
					var t0: float = maxf(0.0, y0 - band_height)
					var t1: float = maxf(0.0, y1 - band_height)
					var b0: float = maxf(t0 + 0.25, y0)
					var b1: float = maxf(t1 + 0.25, y1)
					var u0: float = clampf((x0 - x_min) * inv_w, 0.0, 1.0)
					var u1: float = clampf((x1 - x_min) * inv_w, 0.0, 1.0)
					_quad_pts[0] = Vector2(x0, t0)
					_quad_pts[1] = Vector2(x1, t1)
					_quad_pts[2] = Vector2(x1, b1)
					_quad_pts[3] = Vector2(x0, b0)
					_quad_uvs[0] = Vector2(u0, 0.0)
					_quad_uvs[1] = Vector2(u1, 0.0)
					_quad_uvs[2] = Vector2(u1, 1.0)
					_quad_uvs[3] = Vector2(u0, 1.0)
					draw_polygon(_quad_pts, _quad_cols, _quad_uvs, white_tex)
				return
			draw_texture_rect(white_tex, caustics_rect, false, Color.WHITE)
			return
		# Lightweight shallow-shoreline glint fallback when shader is unavailable.
		var alpha_base: float = clampf(tint.a * intensity * 0.45, 0.0, 0.22)
		if alpha_base <= 0.002:
			return
		var cols: int = clampi(int(caustics_rect.size.x / 22.0), 1, 32)
		var pn_fb: int = profile_xs.size()
		var has_prof: bool = pn_fb >= 2 and pn_fb == profile_ys.size()
		for i: int in range(cols):
			var u: float = (float(i) + 0.5) / float(cols)
			var wave: float = 0.5 + 0.5 * sin(time_sec * 1.7 + float(i) * 1.9)
			var x: float = roundf((caustics_rect.position.x + u * caustics_rect.size.x) / PIXEL) * PIXEL
			var bot_y: float = caustics_rect.end.y
			var top_y: float = caustics_rect.position.y
			if has_prof:
				var idx_p: int = clampi(int(u * float(pn_fb - 1)), 0, pn_fb - 1)
				bot_y = maxf(0.0, profile_ys[idx_p] - PIXEL)
				top_y = maxf(0.0, bot_y - maxf(4.0, band_height))
			if bot_y <= top_y + 1.0:
				continue
			var y: float = roundf((top_y + (bot_y - top_y) * (0.35 + 0.35 * wave)) / PIXEL) * PIXEL
			draw_rect(Rect2(x - 1.0, y, 2.5, PIXEL), Color(tint.r, tint.g, tint.b, alpha_base * (0.4 + 0.6 * wave)))


var _water_node: _WaterShimmerCanvas = null
var _caustics_node: _CausticsCanvas = null
var _glow_node: _AdditiveGlowCanvas = null
var _screen_layer: CanvasLayer = null
var _vignette_rect: ColorRect = null

var _glow_tex: ImageTexture = null
var _white_tex: ImageTexture = null
var _glow_material: CanvasItemMaterial = null
var _water_material: ShaderMaterial = null
var _caustics_material: ShaderMaterial = null
var _vignette_material: ShaderMaterial = null
var _shaders_attempted: bool = false
var _vignette_active: bool = false
var _glow_stream_count: int = 0
var _glow_prev_count: int = 0
var _water_glint_tint: Color = Color.WHITE
var _water_sun_x: float = 0.5
var _water_light_level: float = 1.0
var _water_shimmer_strength: float = 1.0
var _water_profile_dirty: bool = false
var _sun_glow_strength: float = 0.0
var _sun_glow_uv: Vector2 = Vector2(0.5, 0.08)


static func _float_or(value: Variant, fallback: float) -> float:
	if value is float:
		var f: float = value
		return f if is_finite(f) else fallback
	if value is int:
		return float(value)
	return fallback


static func _safe_color(col: Color, max_alpha: float = 1.0) -> Color:
	var r: float = clampf(col.r, 0.0, 1.0) if is_finite(col.r) else 0.0
	var g: float = clampf(col.g, 0.0, 1.0) if is_finite(col.g) else 0.0
	var b: float = clampf(col.b, 0.0, 1.0) if is_finite(col.b) else 0.0
	var a: float = clampf(col.a, 0.0, max_alpha) if is_finite(col.a) else 0.0
	return Color(r, g, b, a)


func _init() -> void:
	z_index = GLOW_Z_INDEX
	z_as_relative = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_ensure_nodes()
	_sync_screen_layer_visibility()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_screen_layer_visibility()
	elif what == NOTIFICATION_PREDELETE:
		# Release all RefCounted resources cleanly even if freed without entering the SceneTree.
		_glow_tex = null
		_white_tex = null
		_glow_material = null
		_water_material = null
		_caustics_material = null
		_vignette_material = null


func _exit_tree() -> void:
	clear_effects()
	if is_instance_valid(_glow_node):
		_glow_node.glow_tex = null
		_glow_node.material = null
		_glow_node.positions.clear()
		_glow_node.radii.clear()
		_glow_node.colors.clear()
		_glow_node.count = 0
	if is_instance_valid(_water_node):
		_water_node.white_tex = null
		_water_node.material = null
		_water_node.profile_xs.clear()
		_water_node.profile_ys.clear()
		_water_node.has_drawn = false
	if is_instance_valid(_caustics_node):
		_caustics_node.white_tex = null
		_caustics_node.material = null
		_caustics_node.profile_xs.clear()
		_caustics_node.profile_ys.clear()
		_caustics_node.has_drawn = false
	if is_instance_valid(_vignette_rect):
		_vignette_rect.material = null
	_glow_tex = null
	_white_tex = null
	_glow_material = null
	_water_material = null
	_caustics_material = null
	_vignette_material = null
	_shaders_attempted = false


func _ensure_nodes() -> void:
	if not is_instance_valid(_water_node):
		_water_node = _WaterShimmerCanvas.new()
		_water_node.name = "WaterShimmer"
		_water_node.z_as_relative = false
		_water_node.z_index = WATER_Z_INDEX
		_water_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_water_node.visible = false
		add_child(_water_node)

	if not is_instance_valid(_caustics_node):
		_caustics_node = _CausticsCanvas.new()
		_caustics_node.name = "ShallowCaustics"
		_caustics_node.z_as_relative = false
		_caustics_node.z_index = CAUSTICS_Z_INDEX
		_caustics_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_caustics_node.visible = false
		add_child(_caustics_node)

	if not is_instance_valid(_glow_node):
		_glow_node = _AdditiveGlowCanvas.new()
		_glow_node.name = "WorldGlows"
		_glow_node.z_as_relative = true
		_glow_node.z_index = 0
		_glow_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_glow_node.visible = false
		add_child(_glow_node)

	if not is_instance_valid(_screen_layer):
		_screen_layer = CanvasLayer.new()
		_screen_layer.name = "AtmosphereScreenLayer"
		_screen_layer.layer = VIGNETTE_CANVAS_LAYER
		_screen_layer.follow_viewport_enabled = false
		_screen_layer.visible = false
		add_child(_screen_layer)

	if not is_instance_valid(_vignette_rect):
		_vignette_rect = ColorRect.new()
		_vignette_rect.name = "VignetteGrade"
		_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vignette_rect.color = Color.WHITE
		_vignette_rect.visible = false
		_screen_layer.add_child(_vignette_rect)
		_vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ensure_glow_tex() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var size: int = GLOW_TEX_SIZE
	var data := PackedByteArray()
	data.resize(size * size * 4)
	var half: float = float(size) * 0.5
	var max_r: float = half - 0.5
	for y: int in range(size):
		var dy: float = float(y) + 0.5 - half
		for x: int in range(size):
			var dx: float = float(x) + 0.5 - half
			var dist: float = sqrt(dx * dx + dy * dy) / max_r
			var intensity: float = 0.0
			if dist < 1.0:
				var fall: float = clampf(1.0 - dist, 0.0, 1.0)
				# Smooth pow falloff with soft luminous core and zero visible quad edge.
				var halo: float = pow(fall, 2.35)
				var core: float = pow(fall, 6.0) * 0.35
				intensity = clampf(halo * 0.82 + core, 0.0, 1.0)
			var idx: int = (y * size + x) * 4
			data[idx] = 255
			data[idx + 1] = 255
			data[idx + 2] = 255
			data[idx + 3] = clampi(int(roundf(intensity * 255.0)), 0, 255)
	var img: Image = Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


func _ensure_white_tex() -> ImageTexture:
	if _white_tex != null:
		return _white_tex
	var data := PackedByteArray()
	data.resize(4)
	data[0] = 255
	data[1] = 255
	data[2] = 255
	data[3] = 255
	var img: Image = Image.create_from_data(1, 1, false, Image.FORMAT_RGBA8, data)
	_white_tex = ImageTexture.create_from_image(img)
	return _white_tex


func _ensure_glow_material() -> CanvasItemMaterial:
	if _glow_material != null:
		return _glow_material
	_glow_material = CanvasItemMaterial.new()
	_glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _glow_material


func _try_load_shader_material(shader_path: String) -> ShaderMaterial:
	if not ResourceLoader.exists(shader_path):
		return null
	var loaded: Resource = load(shader_path)
	if not (loaded is Shader):
		return null
	var shader: Shader = loaded as Shader
	if shader == null or shader.code.is_empty():
		return null
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _ensure_shaders() -> void:
	if _shaders_attempted:
		return
	_shaders_attempted = true
	_water_material = _try_load_shader_material(WATER_SHIMMER_SHADER_PATH)
	_caustics_material = _try_load_shader_material(CAUSTICS_SHADER_PATH)
	_vignette_material = _try_load_shader_material(VIGNETTE_SHADER_PATH)


func _sync_screen_layer_visibility() -> void:
	if not is_instance_valid(_screen_layer):
		return
	var owner_vis: bool = is_visible_in_tree() if is_inside_tree() else visible
	_screen_layer.visible = owner_vis and _vignette_active


func begin_world_glows() -> void:
	_ensure_nodes()
	_glow_prev_count = _glow_node.count
	_glow_stream_count = 0


func push_world_glow(pos: Vector2, radius: float, color: Color, alpha: float) -> void:
	if not pos.is_finite() or not is_finite(radius) or radius <= 0.05 or not is_finite(alpha) or alpha <= 0.001:
		return
	var base_col: Color = _safe_color(color, 1.0)
	var final_a: float = clampf(base_col.a * clampf(alpha, 0.0, 1.5), 0.0, 1.0)
	if final_a <= 0.001:
		return
	if not is_instance_valid(_glow_node):
		_ensure_nodes()
	var idx: int = _glow_stream_count
	if _glow_node.positions.size() <= idx:
		var new_cap: int = maxi(16, maxi(idx + 1, _glow_node.positions.size() * 2))
		_glow_node.positions.resize(new_cap)
		_glow_node.radii.resize(new_cap)
		_glow_node.colors.resize(new_cap)
	_glow_node.positions[idx] = pos
	_glow_node.radii[idx] = radius
	_glow_node.colors[idx] = Color(base_col.r, base_col.g, base_col.b, final_a)
	_glow_stream_count = idx + 1


func commit_world_glows() -> void:
	if not is_instance_valid(_glow_node):
		return
	_glow_node.count = _glow_stream_count
	if _glow_stream_count <= 0:
		_glow_node.visible = false
		if _glow_prev_count > 0:
			_glow_node.queue_redraw()
		return
	_glow_node.glow_tex = _ensure_glow_tex()
	_glow_node.material = _ensure_glow_material()
	_glow_node.visible = true
	_glow_node.queue_redraw()


func configure_world_glows(glows: Array) -> void:
	begin_world_glows()
	if glows.is_empty():
		commit_world_glows()
		return

	var cap: int = glows.size()
	if _glow_node.positions.size() < cap:
		_glow_node.positions.resize(cap)
		_glow_node.radii.resize(cap)
		_glow_node.colors.resize(cap)

	for raw_entry: Variant in glows:
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = raw_entry as Dictionary
		var raw_pos: Variant = entry.get("pos")
		if not (raw_pos is Vector2):
			continue
		var radius: float = _float_or(entry.get("radius"), 0.0)
		var alpha: float = _float_or(entry.get("alpha"), 1.0)
		var raw_col: Variant = entry.get("color", Color.WHITE)
		var base_col: Color = raw_col as Color if raw_col is Color else Color.WHITE
		push_world_glow(raw_pos as Vector2, radius, base_col, alpha)

	commit_world_glows()


func configure_water_lighting(
	glint_tint: Color,
	sun_x: float,
	light_level: float,
	shimmer_strength: float = 1.0
) -> void:
	_water_glint_tint = _safe_color(glint_tint, 1.0)
	_water_sun_x = clampf(sun_x if is_finite(sun_x) else 0.5, 0.12, 0.88)
	_water_light_level = clampf(light_level if is_finite(light_level) else 1.0, 0.25, 1.25)
	_water_shimmer_strength = clampf(shimmer_strength if is_finite(shimmer_strength) else 1.0, 0.0, 1.5)
	if is_instance_valid(_water_node):
		_water_node.glint_tint = _water_glint_tint
		_water_node.light_level = _water_light_level
	if _water_material != null and _water_material.shader != null:
		_water_material.set_shader_parameter("glint_tint", Vector3(_water_glint_tint.r, _water_glint_tint.g, _water_glint_tint.b))
		_water_material.set_shader_parameter("sun_x", _water_sun_x)
		_water_material.set_shader_parameter("light_level", _water_light_level)
		_water_material.set_shader_parameter("shimmer_strength", _water_shimmer_strength)


func configure_sun_bloom(sun_glow: float, sun_uv: Vector2) -> void:
	_sun_glow_strength = clampf(sun_glow if is_finite(sun_glow) else 0.0, 0.0, 1.0)
	if sun_uv.is_finite():
		_sun_glow_uv = Vector2(clampf(sun_uv.x, 0.0, 1.0), clampf(sun_uv.y, 0.0, 1.0))
	else:
		_sun_glow_uv = Vector2(0.5, 0.08)
	if _vignette_material != null and _vignette_material.shader != null:
		_vignette_material.set_shader_parameter("sun_glow", _sun_glow_strength)
		_vignette_material.set_shader_parameter("sun_uv", _sun_glow_uv)


func configure_water_profile(xs: PackedFloat32Array, ys: PackedFloat32Array) -> void:
	_ensure_nodes()
	var n: int = mini(xs.size(), ys.size())
	if n < 2:
		if not _water_node.profile_xs.is_empty() or not _caustics_node.profile_xs.is_empty():
			_water_node.profile_xs.clear()
			_water_node.profile_ys.clear()
			_caustics_node.profile_xs.clear()
			_caustics_node.profile_ys.clear()
			_water_profile_dirty = true
		return
	var valid: bool = true
	var prev_x: float = -INF
	for i: int in range(n):
		var xi: float = xs[i]
		var yi: float = ys[i]
		if not is_finite(xi) or not is_finite(yi) or xi <= prev_x:
			valid = false
			break
		prev_x = xi
	if not valid:
		return
	var changed: bool = _water_node.profile_xs.size() != n or _water_node.profile_ys.size() != n
	if not changed:
		for i: int in range(n):
			if absf(_water_node.profile_xs[i] - xs[i]) > 0.25 or absf(_water_node.profile_ys[i] - ys[i]) > 0.25:
				changed = true
				break
	if not changed:
		return
	_water_node.profile_xs.resize(n)
	_water_node.profile_ys.resize(n)
	_caustics_node.profile_xs.resize(n)
	_caustics_node.profile_ys.resize(n)
	for i: int in range(n):
		var xi: float = xs[i]
		var yi: float = maxf(0.0, ys[i])
		_water_node.profile_xs[i] = xi
		_water_node.profile_ys[i] = yi
		_caustics_node.profile_xs[i] = xi
		_caustics_node.profile_ys[i] = yi
	_water_profile_dirty = true


func configure_water_shimmer(
	water_rect: Rect2,
	time_sec: float,
	season: int,
	tide_height: float,
	weather_code: int,
	enabled: bool
) -> void:
	_ensure_nodes()
	if not enabled or not water_rect.has_area() or not water_rect.position.is_finite() or not water_rect.size.is_finite():
		_water_node.visible = false
		_caustics_node.visible = false
		return

	_ensure_shaders()
	var safe_time: float = time_sec if is_finite(time_sec) else 0.0
	var safe_season: int = clampi(season, 0, 3)
	var safe_tide: float = clampf(tide_height if is_finite(tide_height) else 0.5, 0.0, 1.0)
	var safe_weather: int = clampi(weather_code, 0, 4)

	var use_water_shader: bool = _water_material != null and _water_material.shader != null
	var rect_changed: bool = _water_node.water_rect != water_rect
	var mode_changed: bool = _water_node.use_shader != use_water_shader
	var tex: ImageTexture = _ensure_white_tex()
	var tex_changed: bool = _water_node.white_tex != tex
	var profile_changed: bool = _water_profile_dirty
	_water_profile_dirty = false

	_water_node.white_tex = tex
	_water_node.water_rect = water_rect
	_water_node.use_shader = use_water_shader
	_water_node.time_sec = safe_time
	_water_node.season = safe_season
	_water_node.tide_height = safe_tide
	_water_node.weather_code = safe_weather
	_water_node.glint_tint = _water_glint_tint
	_water_node.light_level = _water_light_level

	if use_water_shader:
		if _water_node.material != _water_material:
			_water_node.material = _water_material
		_water_material.set_shader_parameter("time_sec", safe_time)
		_water_material.set_shader_parameter("season", safe_season)
		_water_material.set_shader_parameter("tide_height", safe_tide)
		_water_material.set_shader_parameter("weather_code", safe_weather)
		_water_material.set_shader_parameter("rect_size", water_rect.size)
		_water_material.set_shader_parameter("pixel_step", PIXEL)
		_water_material.set_shader_parameter("shimmer_strength", _water_shimmer_strength)
		_water_material.set_shader_parameter("glint_tint", Vector3(_water_glint_tint.r, _water_glint_tint.g, _water_glint_tint.b))
		_water_material.set_shader_parameter("sun_x", _water_sun_x)
		_water_material.set_shader_parameter("light_level", _water_light_level)
	else:
		if _water_node.material != null:
			_water_node.material = null

	_water_node.visible = true
	if rect_changed or mode_changed or tex_changed or profile_changed or not _water_node.has_drawn or not use_water_shader:
		_water_node.queue_redraw()

	# Shallow-coast caustics strip along the curving shoreline edge (strictly attenuated at night).
	var max_shallow_h: float = minf(22.0, water_rect.size.y)
	var min_shallow_h: float = minf(6.0, max_shallow_h)
	var shallow_h: float = clampf(water_rect.size.y * (0.18 + 0.10 * safe_tide), min_shallow_h, max_shallow_h)
	var caustics_rect := Rect2(water_rect.position.x, water_rect.end.y - shallow_h, water_rect.size.x, shallow_h)
	var caustics_intensity: float = 1.0
	var caustics_speed: float = 1.0
	if safe_weather == 1:
		caustics_intensity = 0.55
		caustics_speed = 0.90
	elif safe_weather == 2:
		caustics_intensity = 0.30
		caustics_speed = 1.30
	elif safe_weather == 3:
		caustics_intensity = 0.22
		caustics_speed = 1.65
	elif safe_weather >= 4:
		caustics_intensity = 0.18
		caustics_speed = 2.00
	var light_gate: float = smoothstep(0.45, 0.95, _water_light_level)
	caustics_intensity *= light_gate * 0.57
	var base_caustic: Color = SEASON_CAUSTIC_COLORS[safe_season]
	var caustic_col := Color(
		clampf(base_caustic.r * lerpf(1.0, _water_glint_tint.r, 0.45), 0.0, 1.0),
		clampf(base_caustic.g * lerpf(1.0, _water_glint_tint.g, 0.45), 0.0, 1.0),
		clampf(base_caustic.b * lerpf(1.0, _water_glint_tint.b, 0.45), 0.0, 1.0),
		base_caustic.a
	)
	var band_changed: bool = absf(_caustics_node.band_height - shallow_h) > 0.25
	_caustics_node.band_height = shallow_h
	_apply_caustics(caustics_rect, safe_time, safe_tide, caustics_intensity, caustics_speed, caustic_col, caustics_intensity > 0.005, profile_changed or band_changed)


func configure_caustics(
	caustics_rect: Rect2,
	time_sec: float,
	tide_height: float,
	intensity: float,
	tint: Color,
	enabled: bool
) -> void:
	_ensure_nodes()
	if not enabled or not caustics_rect.has_area() or not caustics_rect.position.is_finite() or not caustics_rect.size.is_finite():
		_caustics_node.visible = false
		return
	_ensure_shaders()
	var safe_time: float = time_sec if is_finite(time_sec) else 0.0
	var safe_tide: float = clampf(tide_height if is_finite(tide_height) else 0.5, 0.0, 1.0)
	var safe_int: float = clampf(intensity if is_finite(intensity) else 1.0, 0.0, 1.5)
	var safe_col: Color = _safe_color(tint, 0.65)
	_apply_caustics(caustics_rect, safe_time, safe_tide, safe_int, 1.0, safe_col, true)


func _apply_caustics(
	caustics_rect: Rect2,
	safe_time: float,
	safe_tide: float,
	safe_intensity: float,
	safe_speed: float,
	safe_col: Color,
	enabled: bool,
	force_redraw: bool = false
) -> void:
	if not enabled or safe_intensity <= 0.001 or not caustics_rect.has_area():
		_caustics_node.visible = false
		return

	var use_caustics_shader: bool = _caustics_material != null and _caustics_material.shader != null
	var rect_changed: bool = _caustics_node.caustics_rect != caustics_rect
	var mode_changed: bool = _caustics_node.use_shader != use_caustics_shader
	var tex: ImageTexture = _ensure_white_tex()
	var tex_changed: bool = _caustics_node.white_tex != tex

	_caustics_node.white_tex = tex
	_caustics_node.caustics_rect = caustics_rect
	_caustics_node.use_shader = use_caustics_shader
	_caustics_node.time_sec = safe_time
	_caustics_node.tint = safe_col
	_caustics_node.intensity = safe_intensity

	if use_caustics_shader:
		if _caustics_node.material != _caustics_material:
			_caustics_node.material = _caustics_material
		_caustics_material.set_shader_parameter("time_sec", safe_time)
		_caustics_material.set_shader_parameter("rect_size", caustics_rect.size)
		_caustics_material.set_shader_parameter("pixel_step", PIXEL)
		_caustics_material.set_shader_parameter("caustic_color", safe_col)
		_caustics_material.set_shader_parameter("tide_height", safe_tide)
		_caustics_material.set_shader_parameter("intensity", safe_intensity)
		_caustics_material.set_shader_parameter("wave_speed", safe_speed)
	else:
		if _caustics_node.material != null:
			_caustics_node.material = null

	_caustics_node.visible = true
	if rect_changed or mode_changed or tex_changed or force_redraw or not _caustics_node.has_drawn or not use_caustics_shader:
		_caustics_node.queue_redraw()


func configure_atmosphere(
	tint: Color,
	vignette_strength: float,
	warmth: float,
	time_sec: float
) -> void:
	_ensure_nodes()
	var safe_tint: Color = _safe_color(tint, 0.42)
	var safe_vig: float = clampf(vignette_strength if is_finite(vignette_strength) else 0.0, 0.0, 1.0)
	var safe_warmth: float = clampf(warmth if is_finite(warmth) else 0.0, -1.0, 1.0)
	var safe_time: float = time_sec if is_finite(time_sec) else 0.0

	var active: bool = safe_vig > 0.001 or safe_tint.a > 0.001 or absf(safe_warmth) > 0.001 or _sun_glow_strength > 0.001
	_vignette_active = active
	if not active:
		_vignette_rect.visible = false
		_sync_screen_layer_visibility()
		return

	_ensure_shaders()
	var use_vig_shader: bool = _vignette_material != null and _vignette_material.shader != null
	if use_vig_shader:
		if _vignette_rect.material != _vignette_material:
			_vignette_rect.material = _vignette_material
		_vignette_rect.color = Color.WHITE
		_vignette_material.set_shader_parameter("tint", safe_tint)
		_vignette_material.set_shader_parameter("vignette_strength", safe_vig)
		_vignette_material.set_shader_parameter("warmth", safe_warmth)
		_vignette_material.set_shader_parameter("time_sec", safe_time)
		_vignette_material.set_shader_parameter("sun_glow", _sun_glow_strength)
		_vignette_material.set_shader_parameter("sun_uv", _sun_glow_uv)
	else:
		if _vignette_rect.material != null:
			_vignette_rect.material = null
		# Clean readable fallback tint when shader is unavailable.
		var fallback_a: float = minf(safe_tint.a, 0.22)
		_vignette_rect.color = Color(safe_tint.r, safe_tint.g, safe_tint.b, fallback_a)

	_vignette_rect.visible = true
	_sync_screen_layer_visibility()


func clear_effects() -> void:
	_vignette_active = false
	_glow_stream_count = 0
	_glow_prev_count = 0
	_water_profile_dirty = false
	_sun_glow_strength = 0.0
	if is_instance_valid(_glow_node):
		var had_glows: bool = _glow_node.count > 0
		_glow_node.count = 0
		_glow_node.visible = false
		if had_glows:
			_glow_node.queue_redraw()
	if is_instance_valid(_water_node):
		_water_node.visible = false
		_water_node.profile_xs.clear()
		_water_node.profile_ys.clear()
	if is_instance_valid(_caustics_node):
		_caustics_node.visible = false
		_caustics_node.profile_xs.clear()
		_caustics_node.profile_ys.clear()
	if is_instance_valid(_vignette_rect):
		_vignette_rect.visible = false
		if _vignette_material != null and _vignette_material.shader != null:
			_vignette_material.set_shader_parameter("tint", Color(0.0, 0.0, 0.0, 0.0))
			_vignette_material.set_shader_parameter("vignette_strength", 0.0)
			_vignette_material.set_shader_parameter("warmth", 0.0)
			_vignette_material.set_shader_parameter("time_sec", 0.0)
			_vignette_material.set_shader_parameter("sun_glow", 0.0)
	_sync_screen_layer_visibility()
