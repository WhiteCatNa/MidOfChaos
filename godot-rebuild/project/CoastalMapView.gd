extends Control
class_name CoastalMapView
## Hand-crafted nautical parchment village chart visualizing Core layout_geometry,
## seasonal terrain, bathymetric tide contours, 4-tier roads, miniature coastal roofs,
## live villager positions, and player locator.

signal navigate_to(world_pos: Vector2, label: String)
signal map_blocked(message: String)

var _map_rect := Rect2()
var _map_scale := Vector2.ONE
var _targets: Array[Dictionary] = []
var _hover_index: int = -1
var _hover_target_id: String = ""
var _last_scene_key: String = ""
var _state: Dictionary = {}
var _font: Font
var _mouse_inside: bool = false
var _last_mouse_pos := Vector2.ZERO

# 3-tier dirty flags:
# 1. Static terrain/layout/season geometry cache
# 2. Tide waterline polygon & surf foam cache (downsampled step-4 + final endpoint)
# 3. State layout cache (targets, icons, pills, HUD strips, legend widths)
var _static_dirty: bool = true
var _tide_dirty: bool = true
var _state_dirty: bool = true

# Tier 1 cache keys & geometry
var _cache_size := Vector2.ZERO
var _cache_season: int = -1
var _cache_geom_ref: Variant = null
var _cache_dike_top: float = -1.0
var _cache_farm_origin := Vector2(-1.0, -1.0)
var _cache_bus_pos := Vector2(-1.0, -1.0)

var _s_outer_frame := Rect2()
var _s_inner_frame := Rect2()
var _s_sand_rect := Rect2()
var _s_meadow_col := Color("88b764")
var _s_meadow_hi_col := Color("99c774")
var _s_sand_col := Color("e6cf9b")
var _s_plaza_col := Color("d2c29d")
var _s_groves := PackedVector2Array()
var _s_grove_r_outer: float = 3.8
var _s_grove_r_inner: float = 2.0
var _s_water_polys: Array[PackedVector2Array] = []
var _s_water_strokes: Array[PackedVector2Array] = []
var _s_wave_chevrons := PackedVector2Array()
var _s_dike_y: float = 0.0
var _s_plazas: Array[Rect2] = []
var _s_farm_pad := Rect2()
var _s_farm_rows := PackedVector2Array()
var _s_flower_pink := PackedVector2Array()
var _s_flower_yellow := PackedVector2Array()
var _s_flower_r: float = 1.4
var _s_roads: Array[Dictionary] = []
var _s_walk_polys: Array[PackedVector2Array] = []
var _s_walk_strokes: Array[PackedVector2Array] = []
var _s_pier_planks := PackedVector2Array()
var _s_grid_lines := PackedVector2Array()
var _s_compass_center := Vector2.ZERO
var _s_compass_polys: Array[PackedVector2Array] = []
var _s_compass_rect := Rect2()

# Tier 2 cache keys & bathymetry
var _cache_samples_ref: Variant = null
var _cache_samples_len: int = -1
var _cache_sample_s0: float = NAN
var _cache_sample_sm: float = NAN
var _cache_sample_s1: float = NAN
var _cache_fallback_wl: float = NAN
var _cache_tide_dike: float = -1.0
var _cache_tide_size := Vector2.ZERO
var _t_sea_poly_100 := PackedVector2Array()
var _t_sea_poly_080 := PackedVector2Array()
var _t_sea_poly_045 := PackedVector2Array()
var _t_surf_pts := PackedVector2Array()

# Tier 3 state-layout cache
var _c_scene: String = "overworld"
var _c_places: Dictionary = {}
var _c_brief_text: String = ""
var _c_brief_rect := Rect2()
var _c_brief_border := Color("512e1c")
var _c_brief_ink := Color("512e1c")
var _c_brief_fill := Color(0.98, 0.93, 0.79, 0.92)
var _c_brief_max_w: float = -1.0
var _c_forecast_box := Rect2()
var _c_forecast_label: String = ""
var _c_forecast_label_pos := Vector2.ZERO
var _c_forecast_chips: Array[Dictionary] = []
var _c_forecast_spring_tag: String = ""
var _c_forecast_spring_pos := Vector2.ZERO
var _c_leg_box := Rect2()
var _c_leg_items: Array[Dictionary] = []
var _c_icon_draws: Array[Dictionary] = []
var _c_pill_draws: Array[Dictionary] = []
var _c_has_home: bool = false
var _c_home_map := Vector2.ZERO
var _c_any_crop_ready: bool = false
var _c_any_machine_ready: bool = false
var _c_player_world := Vector2(60.0, 235.0)
var _c_player_map := Vector2.ZERO
var _c_player_tag: String = ""
var _c_player_tag_rect := Rect2()
var _c_is_spring_tide: bool = false
var _c_typhoon_surge: bool = false

const SEASON_MEADOW: Array[Color] = [Color("88b764"), Color("78aa55"), Color("cca357"), Color("d7e5ee")]
const SEASON_MEADOW_HI: Array[Color] = [Color("99c774"), Color("88ba64"), Color("dab569"), Color("e7f1f7")]
const SEASON_SAND: Array[Color] = [Color("e6cf9b"), Color("e7d09c"), Color("dcc391"), Color("d6cebc")]
const SEASON_PLAZA: Array[Color] = [Color("d2c29d"), Color("d2c29d"), Color("c8b68e"), Color("bcc6cf")]

const GROVE_CENTERS: Array[Vector2] = [
	Vector2(22, 224), Vector2(18, 304), Vector2(46, 214),
	Vector2(200, 294), Vector2(246, 298), Vector2(280, 316), Vector2(360, 212),
	Vector2(466, 214), Vector2(560, 226), Vector2(514, 314), Vector2(604, 248)
]
const GROVE_OFFSETS: Array[Vector2] = [Vector2(-3, 1), Vector2(3, 2), Vector2(0, -3)]
const PLAZA_RECTS: Array[Rect2] = [Rect2(104, 214, 42, 36), Rect2(242, 252, 56, 36)]
const FLOWER_BEDS: Array[Vector2] = [Vector2(272, 224), Vector2(346, 252), Vector2(394, 252), Vector2(158, 234)]
const DAY_TAGS: Array[String] = ["今", "明", "后"]
const WIDE_ROOF_KINDS: Array[String] = ["boatyard", "hall", "museum", "saloon", "joja"]
const FARM_ROOF_KINDS: Array[String] = ["home", "coop", "barn", "carpenter"]
const CIVIC_ROOF_KINDS: Array[String] = ["hall", "museum", "saloon", "movie", "smith"]

func setup(font: Font) -> void:
	_font = font
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_state_dirty = true
	queue_redraw()

func _current_scene_key(fallback: String = "") -> String:
	var sk: String = str(_state.get("scene_key", ""))
	if not sk.is_empty():
		return sk
	var s: String = str(_state.get("scene", ""))
	if not s.is_empty():
		return s
	return fallback

func set_state(state: Dictionary) -> void:
	_state = state
	var sk: String = _current_scene_key("")
	if sk != _last_scene_key:
		_last_scene_key = sk
		_hover_index = -1
		_hover_target_id = ""
	_state_dirty = true
	if _mouse_inside:
		_update_cursor_for_pos(_last_mouse_pos)
	else:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if sk == "overworld" else Control.CURSOR_ARROW
	queue_redraw()

func step_target(delta: int = 1) -> void:
	_ensure_caches()
	var count: int = _targets.size()
	if count <= 0:
		return
	if _hover_index < 0 or _hover_index >= count:
		_hover_index = 0 if delta >= 0 else (count - 1)
	else:
		_hover_index = posmod(_hover_index + delta, count)
	_hover_target_id = str(_targets[_hover_index].get("id", ""))
	queue_redraw()

func activate_hovered() -> bool:
	_ensure_caches()
	var cur_scene: String = _current_scene_key("")
	if cur_scene != "overworld":
		map_blocked.emit(_blocked_message_for_scene(cur_scene))
		return true
	if _hover_index >= 0 and _hover_index < _targets.size():
		var target: Dictionary = _targets[_hover_index]
		var wpos: Variant = target.get("world_pos")
		if _is_finite_vec2(wpos):
			navigate_to.emit(wpos as Vector2, str(target.get("label", "")))
			return true
	return false

func _blocked_message_for_scene(cur_scene: String) -> String:
	if cur_scene == "desert" or cur_scene == "skull":
		return "荒滩无法直接海图寻路，请先回到潮间村。"
	return "请先走出室外再使用海图寻路。"

func _update_cursor_for_pos(pos: Vector2) -> void:
	var sk: String = _current_scene_key("")
	if sk == "overworld" and _map_rect.has_point(pos):
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		mouse_default_cursor_shape = Control.CURSOR_ARROW

func _as_bool(v: Variant) -> bool:
	return v is bool and v == true

func _as_int(v: Variant, fallback: int = 0) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return fallback

func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if (v is float or v is int) and is_finite(float(v)):
		return float(v)
	return fallback

func _as_array(v: Variant) -> Array:
	return v as Array if v is Array else []

func _as_dict(v: Variant) -> Dictionary:
	return v as Dictionary if v is Dictionary else {}

func _is_finite_vec2(v: Variant) -> bool:
	return v is Vector2 and is_finite((v as Vector2).x) and is_finite((v as Vector2).y)

func _to_map(wpos: Vector2) -> Vector2:
	return Vector2(_map_rect.position.x + wpos.x * _map_scale.x, _map_rect.position.y + wpos.y * _map_scale.y)

func _compute_map_metrics() -> bool:
	if size.x <= 8.0 or size.y <= 8.0:
		_map_rect = Rect2()
		_map_scale = Vector2.ONE
		return false
	var aspect: float = 16.0 / 9.0
	var map_h: float = size.y - 8.0
	var map_w: float = minf(size.x - 8.0, map_h * aspect)
	map_h = map_w / aspect
	if map_w <= 0.0 or map_h <= 0.0:
		_map_rect = Rect2()
		_map_scale = Vector2.ONE
		return false
	var ox: float = floorf((size.x - map_w) * 0.5)
	var oy: float = floorf((size.y - map_h) * 0.5)
	_map_rect = Rect2(ox, oy, map_w, map_h)
	_map_scale = Vector2(map_w / 640.0, map_h / 360.0)
	return true

func _fish_site_label(site_id: String) -> String:
	match site_id:
		"fish_ocean":
			return "海边钓点"
		"fish_river":
			return "溪口钓点"
		"fish_lake":
			return "湖畔钓点"
		_:
			return "钓点"

func _place_lookup() -> Dictionary:
	var out: Dictionary = {}
	for p: Variant in _as_array(_state.get("places")):
		if p is Dictionary and (p as Dictionary).has("key"):
			var pd: Dictionary = p as Dictionary
			var pos: Variant = pd.get("pos")
			if _is_finite_vec2(pos):
				out[str(pd.get("key", ""))] = pos as Vector2
	var geom: Dictionary = _as_dict(_state.get("layout_geometry"))
	for lm: Variant in _as_array(geom.get("landmarks")):
		if lm is Dictionary and (lm as Dictionary).has("id"):
			var lmd: Dictionary = lm as Dictionary
			var lm_id: String = str(lmd.get("id", ""))
			if not lm_id.is_empty() and not out.has(lm_id):
				var pos: Variant = lmd.get("pos")
				if _is_finite_vec2(pos):
					out[lm_id] = pos as Vector2
	return out

func _road_tier(road_id: String, style_fallback: String) -> String:
	match road_id:
		"main_street", "sea_boardwalk", "harbor_work_yard", "market_approach", "market_south", "market_lane", "civic_connector", "civic_street", "east_avenue", "joja_front_link", "boatyard_street_link", "shop_front_link", "saloon_front_link", "hall_board_link", "smith_front_link", "market_museum_connector", "museum_front_link", "museum_door_link", "joja_door_link", "carpenter_front_link", "carpenter_lane", "south_lane", "movie_lane", "movie_door_link":
			return "village"
		"farm_gate_link", "western_daily_loop", "home_front_link", "home_door_link", "greenhouse_link", "coop_front_link", "coop_door_link", "barn_front_link", "barn_door_link":
			return "farm"
		"east_mountain", "mine_service_yard", "minecart_service_link", "quarry_link", "bus_outbound":
			return "mine"
		_:
			return "footpath" if not road_id.is_empty() else style_fallback

func _draw_roof_icon(mp: Vector2, kind: String) -> void:
	if kind == "mine":
		draw_circle(mp + Vector2(0.0, 1.0), 5.5, Color("49433d"))
		draw_circle(mp + Vector2(0.0, 1.0), 4.0, Color("6c665a"))
		draw_rect(Rect2(mp + Vector2(-2.0, -1.0), Vector2(4.0, 4.0)), Color("261d1c"))
		return
	if kind == "bus":
		draw_rect(Rect2(mp - Vector2(6.0, 4.0), Vector2(12.0, 7.0)), Color("512e1c"))
		draw_rect(Rect2(mp - Vector2(5.0, 3.0), Vector2(10.0, 5.0)), Color("e6b858"))
		draw_rect(Rect2(mp - Vector2(4.0, 2.0), Vector2(8.0, 2.0)), Color("5c9cb4"))
		return
	if kind == "pond":
		draw_circle(mp, 6.0, Color("6e6759"))
		draw_circle(mp, 4.5, Color("4795a8"))
		draw_circle(mp + Vector2(-1.5, -1.0), 1.2, Color("b8e9f2"))
		return
	if kind == "dock":
		draw_rect(Rect2(mp - Vector2(5.0, 4.0), Vector2(10.0, 8.0)), Color("61391f"))
		draw_rect(Rect2(mp - Vector2(4.0, 3.0), Vector2(8.0, 6.0)), Color("c58b4e"))
		draw_circle(mp + Vector2(-2.0, 0.0), 1.5, Color("512e1c"))
		draw_circle(mp + Vector2(2.0, 0.0), 1.5, Color("512e1c"))
		return
	if kind == "minecart":
		draw_rect(Rect2(mp - Vector2(5.0, 3.0), Vector2(10.0, 6.0)), Color("3c3631"))
		draw_rect(Rect2(mp - Vector2(4.0, 2.0), Vector2(8.0, 4.0)), Color("7b7166"))
		draw_circle(mp + Vector2(2.0, -1.0), 1.5, Color("ffd466"))
		return
	if kind == "quarry":
		var q_outer := PackedVector2Array([
			mp + Vector2(-5.5, 3.5), mp + Vector2(-3.0, -4.0),
			mp + Vector2(2.5, -4.5), mp + Vector2(5.5, 3.5)
		])
		var q_inner := PackedVector2Array([
			mp + Vector2(-3.8, 2.5), mp + Vector2(-2.0, -2.5),
			mp + Vector2(1.8, -3.0), mp + Vector2(3.8, 2.5)
		])
		draw_colored_polygon(q_outer, Color("544e46"))
		draw_colored_polygon(q_inner, Color("9c9385"))
		draw_circle(mp + Vector2(1.0, -0.5), 1.2, Color("e6d8ad"))
		return
	if kind == "cart":
		draw_circle(mp, 5.5, Color("b8442a"))
		draw_circle(mp, 3.0, Color("ffd966"))
		return
	var rw: float = 10.0 if kind in WIDE_ROOF_KINDS else 8.0
	var rh: float = 5.0
	var roof_col := Color("2d628c")
	var hi_col := Color("5ea0c9")
	if kind == "greenhouse":
		roof_col = Color("3c8b85")
		hi_col = Color("7ad0c4")
	elif kind in FARM_ROOF_KINDS:
		roof_col = Color("b25638")
		hi_col = Color("d9825d")
	elif kind in CIVIC_ROOF_KINDS:
		roof_col = Color("a67128")
		hi_col = Color("dfb058")
	draw_rect(Rect2(mp - Vector2(rw * 0.5 + 1.0, rh * 0.5), Vector2(rw + 2.0, rh + 3.0)), Color("4e2e1d"))
	draw_rect(Rect2(mp - Vector2(rw * 0.5, rh * 0.5 - 2.0), Vector2(rw, 4.0)), Color("ead7b0"))
	draw_rect(Rect2(mp - Vector2(rw * 0.5 + 0.5, rh * 0.5 + 0.5), Vector2(rw + 1.0, 3.0)), roof_col)
	draw_rect(Rect2(mp - Vector2(rw * 0.5 - 1.0, rh * 0.5 + 0.5), Vector2(rw - 2.0, 1.0)), hi_col)

func _pick_badge_rect(extent: Vector2, anchor: Vector2, offsets: Array[Vector2], placed: Array[Rect2]) -> Rect2:
	var min_pos: Vector2 = _map_rect.position + Vector2(3.0, 3.0)
	var max_pos: Vector2 = (_map_rect.end - extent - Vector2(3.0, 3.0)).max(min_pos)
	var best_rect := Rect2((anchor + offsets[0]).clamp(min_pos, max_pos).floor(), extent)
	var best_area: float = INF
	for off: Vector2 in offsets:
		var cand := Rect2((anchor + off).clamp(min_pos, max_pos).floor(), extent)
		var overlap: float = 0.0
		for other: Rect2 in placed:
			if cand.intersects(other):
				var inter: Rect2 = cand.intersection(other)
				overlap += inter.size.x * inter.size.y
		if overlap <= 0.0:
			return cand
		if overlap < best_area:
			best_area = overlap
			best_rect = cand
	return best_rect

func _resolve_bus_pos(geom: Dictionary) -> Vector2:
	for p: Variant in _as_array(_state.get("places")):
		if p is Dictionary and str((p as Dictionary).get("key", "")) == "bus":
			var pv: Variant = (p as Dictionary).get("pos")
			if _is_finite_vec2(pv):
				return pv as Vector2
	for lm: Variant in _as_array(geom.get("landmarks")):
		if lm is Dictionary and str((lm as Dictionary).get("id", "")) == "bus":
			var lv: Variant = (lm as Dictionary).get("pos")
			if _is_finite_vec2(lv):
				return lv as Vector2
	return Vector2(612.0, 286.0)

func _ensure_caches() -> bool:
	if not _compute_map_metrics():
		return false
	var geom: Dictionary = _as_dict(_state.get("layout_geometry"))
	var s_idx: int = clampi(_as_int(_state.get("season"), 0), 0, 3)
	var dike_top: float = _as_float(geom.get("dike_top"), 180.0)
	var fo_raw: Variant = geom.get("farm_origin")
	var farm_origin: Vector2 = (fo_raw as Vector2) if _is_finite_vec2(fo_raw) else Vector2(24.0, 262.0)
	var bus_pos: Vector2 = _resolve_bus_pos(geom)

	var need_static: bool = (
		_static_dirty
		or _cache_size != size
		or _cache_season != s_idx
		or not is_same(_cache_geom_ref, geom)
		or not is_equal_approx(_cache_dike_top, dike_top)
		or _cache_farm_origin != farm_origin
		or _cache_bus_pos != bus_pos
	)
	if need_static:
		_rebuild_static_cache(geom, s_idx, dike_top, farm_origin, bus_pos)
		_tide_dirty = true
		_state_dirty = true

	var samples: Array = _as_array(_state.get("waterline_samples"))
	var fallback_wl: float = _as_float(_state.get("waterline"), 130.0)
	var slen: int = samples.size()
	var s0: float = _as_float(samples[0], fallback_wl) if slen > 0 else fallback_wl
	var sm: float = _as_float(samples[slen >> 1], fallback_wl) if slen > 0 else fallback_wl
	var s1: float = _as_float(samples[slen - 1], fallback_wl) if slen > 0 else fallback_wl
	var need_tide: bool = (
		_tide_dirty
		or _cache_tide_size != size
		or not is_equal_approx(_cache_tide_dike, dike_top)
		or not is_equal_approx(_cache_fallback_wl, fallback_wl)
		or not is_same(_cache_samples_ref, samples)
		or _cache_samples_len != slen
		or not is_equal_approx(_cache_sample_s0, s0)
		or not is_equal_approx(_cache_sample_sm, sm)
		or not is_equal_approx(_cache_sample_s1, s1)
	)
	if need_tide:
		_rebuild_tide_cache(samples, fallback_wl, dike_top, s0, sm, s1)

	if _state_dirty:
		_rebuild_state_cache(geom)

	return true

func _rebuild_static_cache(geom: Dictionary, s_idx: int, dike_top: float, farm_origin: Vector2, bus_pos: Vector2) -> void:
	_static_dirty = false
	_cache_size = size
	_cache_season = s_idx
	_cache_geom_ref = geom
	_cache_dike_top = dike_top
	_cache_farm_origin = farm_origin
	_cache_bus_pos = bus_pos

	var ox: float = _map_rect.position.x
	var oy: float = _map_rect.position.y
	var map_w: float = _map_rect.size.x
	var map_h: float = _map_rect.size.y
	var sx: float = _map_scale.x
	var sy: float = _map_scale.y

	_s_outer_frame = Rect2(ox - 4.0, oy - 4.0, map_w + 8.0, map_h + 8.0)
	_s_inner_frame = Rect2(ox - 2.0, oy - 2.0, map_w + 4.0, map_h + 4.0)
	_s_sand_rect = Rect2(ox, oy, map_w, dike_top * sy)
	_s_meadow_col = SEASON_MEADOW[s_idx]
	_s_meadow_hi_col = SEASON_MEADOW_HI[s_idx]
	_s_sand_col = SEASON_SAND[s_idx]
	_s_plaza_col = SEASON_PLAZA[s_idx]

	_s_groves = PackedVector2Array()
	for grove: Vector2 in GROVE_CENTERS:
		for offset: Vector2 in GROVE_OFFSETS:
			_s_groves.append(_to_map(grove + offset))
	_s_grove_r_outer = 3.8 * sx
	_s_grove_r_inner = 2.0 * sx

	_s_water_polys.clear()
	_s_water_strokes.clear()
	for body: Variant in _as_array(geom.get("water_bodies")):
		if not (body is Dictionary):
			continue
		var bdict: Dictionary = body as Dictionary
		var bkind: int = _as_int(bdict.get("kind"), -1)
		if bkind != 1 and bkind != 2:
			continue
		var pts := PackedVector2Array()
		for pt: Variant in _as_array(bdict.get("polygon")):
			if _is_finite_vec2(pt):
				pts.append(_to_map(pt as Vector2))
		if pts.size() >= 3:
			_s_water_polys.append(pts)
			var closed: PackedVector2Array = pts.duplicate()
			closed.append(pts[0])
			_s_water_strokes.append(closed)

	_s_wave_chevrons = PackedVector2Array()
	for wi: int in range(9):
		var wxp: float = ox + (52.0 + float(wi) * 64.0) * sx
		var wyp: float = oy + (26.0 + float((wi * 19) % 44)) * sy
		_s_wave_chevrons.append(Vector2(wxp - 5.0, wyp))
		_s_wave_chevrons.append(Vector2(wxp, wyp - 2.0))
		_s_wave_chevrons.append(Vector2(wxp + 5.0, wyp))

	_s_dike_y = oy + dike_top * sy

	_s_plazas.clear()
	for plaza: Rect2 in PLAZA_RECTS:
		_s_plazas.append(Rect2(ox + plaza.position.x * sx, oy + plaza.position.y * sy, plaza.size.x * sx, plaza.size.y * sy))

	_s_farm_pad = Rect2(ox + farm_origin.x * sx, oy + farm_origin.y * sy, 64.0 * sx, 48.0 * sy)
	_s_farm_rows = PackedVector2Array()
	var row_y: float = farm_origin.y + 6.0
	var row_end: float = farm_origin.y + 44.0
	while row_y <= row_end:
		_s_farm_rows.append(_to_map(Vector2(farm_origin.x + 4.0, row_y)))
		_s_farm_rows.append(_to_map(Vector2(farm_origin.x + 60.0, row_y)))
		row_y += 6.0

	_s_flower_pink = PackedVector2Array()
	_s_flower_yellow = PackedVector2Array()
	_s_flower_r = 1.4 * sx
	for bed: Vector2 in FLOWER_BEDS:
		for flower: int in range(5):
			var petal: Vector2 = _to_map(bed + Vector2(float(flower * 2 - 4), float((flower % 2) * 2)))
			if flower % 2 == 1:
				_s_flower_pink.append(petal)
			else:
				_s_flower_yellow.append(petal)

	_s_roads.clear()
	var raw_roads: Array = _as_array(geom.get("roads"))
	for road: Variant in raw_roads:
		if road is Dictionary:
			_append_cached_road(road as Dictionary, sx)
	_append_cached_road({
		"id": "bus_outbound",
		"points": [bus_pos, Vector2(640.0, bus_pos.y)],
		"width": 7.0
	}, sx)

	_s_walk_polys.clear()
	_s_walk_strokes.clear()
	_s_pier_planks = PackedVector2Array()
	var plank_step_y: float = clampf(4.5 * sy, 3.0, 6.0)
	for surf: Variant in _as_array(geom.get("walk_surfaces")):
		if not (surf is Dictionary):
			continue
		var pts := PackedVector2Array()
		var min_x: float = INF
		var max_x: float = -INF
		var min_y: float = INF
		var max_y: float = -INF
		for pt: Variant in _as_array((surf as Dictionary).get("polygon")):
			if _is_finite_vec2(pt):
				var mpt: Vector2 = _to_map(pt as Vector2)
				pts.append(mpt)
				min_x = minf(min_x, mpt.x)
				max_x = maxf(max_x, mpt.x)
				min_y = minf(min_y, mpt.y)
				max_y = maxf(max_y, mpt.y)
		if pts.size() >= 3:
			_s_walk_polys.append(pts)
			var closed: PackedVector2Array = pts.duplicate()
			closed.append(pts[0])
			_s_walk_strokes.append(closed)
			if max_x - min_x > 3.0:
				var x0: float = min_x + 1.5
				var x1: float = max_x - 1.5
				var py: float = min_y + 3.0
				while py < max_y - 2.0:
					_s_pier_planks.append(Vector2(x0, py))
					_s_pier_planks.append(Vector2(x1, py))
					py += plank_step_y

	_s_grid_lines = PackedVector2Array()
	for gx: int in range(1, 8):
		var lx: float = ox + map_w * (float(gx) / 8.0)
		_s_grid_lines.append(Vector2(lx, oy))
		_s_grid_lines.append(Vector2(lx, oy + map_h))
	for gy: int in range(1, 5):
		var ly: float = oy + map_h * (float(gy) / 5.0)
		_s_grid_lines.append(Vector2(ox, ly))
		_s_grid_lines.append(Vector2(ox + map_w, ly))

	_s_compass_center = Vector2(ox + map_w - 28.0, oy + 34.0)
	_s_compass_rect = Rect2(_s_compass_center - Vector2(22.0, 34.0), Vector2(44.0, 56.0))
	_s_compass_polys.clear()
	for angle_idx: int in range(4):
		var a: float = float(angle_idx) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x) * 3.0
		_s_compass_polys.append(PackedVector2Array([
			_s_compass_center + dir * 13.0,
			_s_compass_center + side,
			_s_compass_center - dir * 2.0,
			_s_compass_center - side
		]))

func _append_cached_road(rdict: Dictionary, sx: float) -> void:
	var pts_raw: Array = _as_array(rdict.get("points"))
	if pts_raw.size() < 2:
		return
	var tier: String = _road_tier(str(rdict.get("id", "")), str(rdict.get("style", "village")))
	var rw: float = maxf(2.0, _as_float(rdict.get("width"), 6.0) * sx * 0.72)
	var col := Color("e2d3b3") if tier == "village" else Color("d1b480") if tier == "farm" else Color("bab29d") if tier == "mine" else Color("d6c9a9")
	var rim := Color("7e6343") if tier == "village" else Color("8a6a44")
	var run := PackedVector2Array()
	for pt: Variant in pts_raw:
		if _is_finite_vec2(pt):
			run.append(_to_map(pt as Vector2))
		else:
			if run.size() >= 2:
				_s_roads.append({"pts": run, "rim": rim, "fill": col, "width": rw, "rim_width": rw + 1.6})
			run = PackedVector2Array()
	if run.size() >= 2:
		_s_roads.append({"pts": run, "rim": rim, "fill": col, "width": rw, "rim_width": rw + 1.6})

func _rebuild_tide_cache(samples: Array, fallback_wl: float, dike_top: float, s0: float, sm: float, s1: float) -> void:
	_tide_dirty = false
	_cache_samples_ref = samples
	_cache_samples_len = samples.size()
	_cache_sample_s0 = s0
	_cache_sample_sm = sm
	_cache_sample_s1 = s1
	_cache_fallback_wl = fallback_wl
	_cache_tide_dike = dike_top
	_cache_tide_size = size

	var ox: float = _map_rect.position.x
	var oy: float = _map_rect.position.y
	var map_w: float = _map_rect.size.x
	var sx: float = _map_scale.x
	var sy: float = _map_scale.y

	var sampled_wx := PackedFloat32Array()
	var sampled_wy := PackedFloat32Array()
	var slen: int = samples.size()
	if slen > 1:
		var denom: float = float(slen - 1)
		var last_idx: int = -1
		var i: int = 0
		while i < slen:
			sampled_wx.append(640.0 * float(i) / denom)
			sampled_wy.append(clampf(_as_float(samples[i], fallback_wl), 0.0, dike_top))
			last_idx = i
			i += 4
		if last_idx != slen - 1:
			sampled_wx.append(640.0)
			sampled_wy.append(clampf(_as_float(samples[slen - 1], fallback_wl), 0.0, dike_top))
	else:
		var wy_fb: float = clampf(fallback_wl, 0.0, dike_top)
		sampled_wx.append(0.0)
		sampled_wy.append(wy_fb)
		sampled_wx.append(640.0)
		sampled_wy.append(wy_fb)

	_t_surf_pts = PackedVector2Array()
	var count: int = sampled_wx.size()
	for idx: int in range(count):
		_t_surf_pts.append(Vector2(ox + sampled_wx[idx] * sx, oy + sampled_wy[idx] * sy))

	_t_sea_poly_100 = _build_sea_poly(sampled_wx, sampled_wy, 1.0, dike_top, ox, oy, map_w, sx, sy)
	_t_sea_poly_080 = _build_sea_poly(sampled_wx, sampled_wy, 0.80, dike_top, ox, oy, map_w, sx, sy)
	_t_sea_poly_045 = _build_sea_poly(sampled_wx, sampled_wy, 0.45, dike_top, ox, oy, map_w, sx, sy)

func _build_sea_poly(sampled_wx: PackedFloat32Array, sampled_wy: PackedFloat32Array, depth_ratio: float, dike_top: float, ox: float, oy: float, map_w: float, sx: float, sy: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	poly.append(Vector2(ox, oy))
	poly.append(Vector2(ox + map_w, oy))
	for i: int in range(sampled_wx.size() - 1, -1, -1):
		var wy: float = clampf(sampled_wy[i] * depth_ratio, 0.0, dike_top)
		poly.append(Vector2(ox + sampled_wx[i] * sx, oy + wy * sy))
	return poly

func _rebuild_state_cache(geom: Dictionary) -> void:
	_state_dirty = false
	var prev_hover_id: String = _hover_target_id
	var prev_hover_index: int = _hover_index
	_targets.clear()
	_c_icon_draws.clear()
	_c_pill_draws.clear()
	_c_forecast_chips.clear()
	_c_leg_items.clear()

	var ox: float = _map_rect.position.x
	var oy: float = _map_rect.position.y
	var map_h: float = _map_rect.size.y
	_c_scene = _current_scene_key("overworld")
	_c_places = _place_lookup()
	_c_is_spring_tide = _as_bool(_state.get("is_spring_tide"))
	_c_typhoon_surge = _as_bool(_state.get("tide_typhoon_surge"))
	var deep_exposed: bool = _as_bool(_state.get("tide_deep_exposed"))
	var flats: bool = _as_bool(_state.get("flats_walkable"))

	var placed_rects: Array[Rect2] = [_s_compass_rect]
	var hud_max_w: float = maxf(80.0, _s_compass_rect.position.x - (ox + 12.0) - 8.0)

	# Brief HUD strip (top-left)
	_c_brief_text = ""
	_c_brief_rect = Rect2()
	_c_brief_fill = Color(0.98, 0.93, 0.79, 0.92)
	_c_brief_border = Color("512e1c")
	_c_brief_ink = Color("512e1c")
	_c_brief_max_w = -1.0

	# 3-day tide forecast strip (below brief strip)
	_c_forecast_box = Rect2()
	_c_forecast_label = ""
	_c_forecast_label_pos = Vector2.ZERO
	_c_forecast_spring_tag = ""
	_c_forecast_spring_pos = Vector2.ZERO

	# Legend bar (bottom-left)
	_c_leg_box = Rect2()
	var leg_defs: Array[Dictionary] = [
		{"dot": Color("c84539"), "shape": "player", "text": "自己"},
		{"dot": Color("47b8c9"), "shape": "npc", "text": "乡邻"},
		{"dot": Color("6fd0e8"), "shape": "fish", "text": "渔点"},
		{"dot": Color("2d628c"), "shape": "roof", "text": "地标 · " + ("点击自动寻路" if _c_scene == "overworld" else "仅室外可寻路")}
	]

	if _font != null:
		var font_h: float = ceilf(_font.get_height(12))
		var clk: String = str(_state.get("clock", ""))
		var wth: String = str(_state.get("weather", "晴"))
		var tname: String = str(_state.get("tide_phase", ""))
		if tname.is_empty():
			tname = str(_state.get("tide_name", ""))
		var parts := PackedStringArray()
		for part: String in [clk, wth, tname]:
			if not part.is_empty():
				parts.append(part)
		if _c_typhoon_surge:
			parts.append("台风禁滩")
			_c_brief_fill = Color(0.99, 0.90, 0.84, 0.95)
			_c_brief_border = Color("a63c24")
			_c_brief_ink = Color("7d2816")
		elif _c_is_spring_tide:
			if deep_exposed:
				parts.append("★今日大潮·深滩可赶海")
			elif flats:
				parts.append("★今日大潮·可赶海")
			else:
				parts.append("★今日大潮")
			_c_brief_fill = Color(0.99, 0.94, 0.80, 0.95)
			_c_brief_border = Color("b45824")
			_c_brief_ink = Color("6e2f12")
		elif deep_exposed:
			parts.append("深滩可赶海")
			_c_brief_border = Color("2a6f78")
		elif flats:
			parts.append("可赶海")
		if _state.has("ecology_percent") or _state.has("ecology"):
			var eco_pct: int = _as_int(_state.get("ecology_percent"), roundi(clampf(_as_float(_state.get("ecology"), 0.72), 0.0, 1.0) * 100.0))
			var eco_grade: String = str(_state.get("ecology_grade", ""))
			parts.append("生态 %d%%%s" % [eco_pct, ("(" + eco_grade + ")") if not eco_grade.is_empty() else ""])
		_c_brief_text = " · ".join(parts)
		if not _c_brief_text.is_empty():
			var raw_bext: Vector2 = _font.get_string_size(_c_brief_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(10.0, 4.0)
			var bext := Vector2(minf(raw_bext.x, hud_max_w), maxf(raw_bext.y, font_h + 4.0))
			_c_brief_max_w = maxf(20.0, bext.x - 10.0)
			_c_brief_rect = Rect2(Vector2(ox + 12.0, oy + 10.0).floor(), bext)
			placed_rects.append(_c_brief_rect)

		# Per-day 3-day tide forecast chips (highlighting ONLY spring-tide day chip)
		var forecast_arr: Array = _as_array(_state.get("tide_forecast"))
		if not forecast_arr.is_empty():
			var chip_specs: Array[Dictionary] = []
			var any_spring: bool = false
			for fi: int in range(mini(3, forecast_arr.size())):
				if not (forecast_arr[fi] is Dictionary):
					continue
				var fd: Dictionary = forecast_arr[fi] as Dictionary
				var ttxt: String = str(fd.get("time_text", ""))
				if ttxt.is_empty():
					continue
				var is_sp: bool = _as_bool(fd.get("is_spring_tide"))
				if is_sp:
					any_spring = true
				var prefix: String = DAY_TAGS[fi] if fi < DAY_TAGS.size() else ("+%d日" % fi)
				var ctext: String = "%s %s%s" % [prefix, ttxt, "★" if is_sp else ""]
				var csz: Vector2 = _font.get_string_size(ctext, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil()
				chip_specs.append({
					"text": ctext,
					"text_w": csz.x,
					"is_spring": is_sp
				})
			if not chip_specs.is_empty():
				var fy: float = (_c_brief_rect.end.y + 4.0) if not _c_brief_text.is_empty() else (oy + 10.0)
				_c_forecast_label = "低潮："
				var lbl_w: float = ceilf(_font.get_string_size(_c_forecast_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
				var chip_h: float = font_h + 2.0
				var box_h: float = chip_h + 6.0
				var cur_x: float = ox + 12.0 + 6.0
				_c_forecast_label_pos = Vector2(cur_x, fy + 4.0 + _font.get_ascent(12))
				cur_x += lbl_w + 4.0
				var limit_x: float = ox + 12.0 + hud_max_w - 6.0
				for ci: int in range(chip_specs.size()):
					var cs: Dictionary = chip_specs[ci]
					var cw: float = _as_float(cs.get("text_w"), 0.0) + 8.0
					if cur_x + cw > limit_x and ci > 0:
						break
					var crect := Rect2(floorf(cur_x), floorf(fy + 3.0), cw, chip_h)
					var is_sp_chip: bool = _as_bool(cs.get("is_spring"))
					_c_forecast_chips.append({
						"rect": crect,
						"text": str(cs["text"]),
						"is_spring": is_sp_chip,
						"fill": Color("fae0a2") if is_sp_chip else Color(0.93, 0.87, 0.73, 0.90),
						"border": Color("b45824") if is_sp_chip else Color(0.51, 0.28, 0.17, 0.45),
						"ink": Color("7d3110") if is_sp_chip else Color("512e1c")
					})
					cur_x += cw + 4.0
				if any_spring:
					var stag: String = "★大潮"
					var sw: float = ceilf(_font.get_string_size(stag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
					if cur_x + sw + 2.0 <= limit_x:
						_c_forecast_spring_tag = stag
						_c_forecast_spring_pos = Vector2(cur_x + 2.0, fy + 4.0 + _font.get_ascent(12))
						cur_x += sw + 6.0
				var box_w: float = clampf(cur_x - (ox + 12.0) + 4.0, 40.0, hud_max_w)
				_c_forecast_box = Rect2(floorf(ox + 12.0), floorf(fy), ceilf(box_w), ceilf(box_h))
				placed_rects.append(_c_forecast_box)

		# Legend bar (pre-measure widths once)
		var leg_w: float = 8.0
		var leg_h: float = _font.get_height(12)
		for li: int in range(leg_defs.size()):
			var entry: Dictionary = leg_defs[li]
			var ltxt: String = str(entry["text"])
			var lw: float = _font.get_string_size(ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_c_leg_items.append({
				"dot": entry["dot"],
				"shape": str(entry["shape"]),
				"text": ltxt,
				"width": lw
			})
			leg_w += 13.0 + lw
			if li < leg_defs.size() - 1:
				leg_w += 10.0
		var max_leg_w: float = maxf(60.0, _map_rect.size.x - 16.0)
		_c_leg_box = Rect2(
			Vector2(ox + 8.0, oy + map_h - leg_h - 10.0).floor(),
			Vector2(minf(ceilf(leg_w) + 6.0, max_leg_w), ceilf(leg_h) + 6.0)
		)
		placed_rects.append(_c_leg_box)

	# Farm & machine ready status (scanned once per set_state, never on hover)
	_c_any_crop_ready = false
	for ft: Variant in _as_array(_state.get("farm")):
		if ft is Dictionary and _as_bool((ft as Dictionary).get("ready")):
			_c_any_crop_ready = true
			break
	_c_any_machine_ready = false
	for m: Variant in _as_array(_state.get("machines")):
		if m is Dictionary and _as_bool((m as Dictionary).get("ready")):
			_c_any_machine_ready = true
			break
	_c_has_home = _c_places.has("home") and _is_finite_vec2(_c_places["home"])
	if _c_has_home:
		_c_home_map = _to_map(_c_places["home"] as Vector2)

	var community: Dictionary = _as_dict(_state.get("community_rewards"))
	var has_gh: bool = _as_bool(_state.get("has_greenhouse"))
	var minecart_unlocked: bool = _as_bool(community.get("minecart_unlocked"))
	var quarry_unlocked: bool = _as_bool(community.get("quarry_unlocked"))
	var pond_ready: bool = _as_bool(community.get("pond_ready"))

	# Build landmark pin specifications
	var pins: Array[Dictionary] = [
		{"key": "home", "label": "外婆小屋", "pref": Vector2(0.0, -15.0)},
		{"key": "coop", "label": "鸡舍", "pref": Vector2(-18.0, 15.0)},
		{"key": "barn", "label": "牲口棚", "pref": Vector2(18.0, 16.0)},
		{"key": "pond", "label": "鱼塘", "pref": Vector2(0.0, 14.0)},
		{"key": "dock", "label": "码头", "pref": Vector2(20.0, 0.0)},
		{"key": "boatyard", "label": "船坞", "pref": Vector2(0.0, -16.0)},
		{"key": "shop", "label": "渔具铺", "pref": Vector2(0.0, -15.0)},
		{"key": "saloon", "label": "阿珍的餐厅", "pref": Vector2(0.0, 18.0)},
		{"key": "hall", "label": "公所", "pref": Vector2(0.0, -15.0)},
		{"key": "movie", "label": "影院(未开)", "pref": Vector2(0.0, 18.0)},
		{"key": "museum", "label": "标本屋", "pref": Vector2(0.0, 18.0)},
		{"key": "smith", "label": "铁匠铺", "pref": Vector2(0.0, -15.0)},
		{"key": "carpenter", "label": "木匠铺", "pref": Vector2(0.0, 16.0)},
		{"key": "joja", "label": "潮贸", "pref": Vector2(0.0, 18.0)},
		{"key": "mine", "label": "潮窟", "pref": Vector2(-6.0, -15.0)},
		{"key": "bus", "label": "荒滩车", "pref": Vector2(-14.0, 18.0)}
	]
	if has_gh:
		pins.append({"key": "greenhouse", "label": "暖棚", "pref": Vector2(18.0, -12.0)})
	if minecart_unlocked:
		pins.append({"key": "minecart", "label": "矿车", "pref": Vector2(-12.0, -14.0)})
	if quarry_unlocked:
		pins.append({"key": "quarry", "label": "采石场", "pref": Vector2(0.0, 15.0)})

	# Pass 1 of state-layout: collect all icons & targets, seeding icon rects into placed_rects!
	var pending_pills: Array[Dictionary] = []

	for spec: Dictionary in pins:
		var k: String = str(spec["key"])
		if not _c_places.has(k):
			continue
		var wpos: Vector2 = _c_places[k] as Vector2
		var mp: Vector2 = _to_map(wpos)
		var label: String = str(spec["label"])
		var hint: String = ""
		if k == "home":
			if _c_any_crop_ready and _c_any_machine_ready:
				hint = "农获/成品就绪"
			elif _c_any_crop_ready:
				hint = "农获待收"
			elif _c_any_machine_ready:
				hint = "加工成品就绪"
		elif k == "pond" and pond_ready:
			hint = "鱼籽就绪"
		elif k == "dock" and _c_typhoon_surge:
			hint = "台风禁滩"
		var target_idx: int = _targets.size()
		_targets.append({
			"id": "landmark:" + k,
			"key": k,
			"map_pos": mp,
			"world_pos": wpos,
			"label": label,
			"kind": "landmark",
			"pill_rect": Rect2(),
			"hint": hint
		})
		_c_icon_draws.append({
			"type": "roof",
			"pos": mp,
			"kind": k,
			"pond_ready": (k == "pond" and pond_ready)
		})
		placed_rects.append(Rect2(mp - Vector2(7.0, 5.5), Vector2(14.0, 11.0)))
		pending_pills.append({
			"target_idx": target_idx,
			"pos": mp,
			"label": label,
			"pref": spec["pref"] as Vector2,
			"style": "landmark"
		})

	if _as_bool(_state.get("cart_today")) and _c_places.has("cart") and _is_finite_vec2(_c_places["cart"]):
		var cwpos: Vector2 = _c_places["cart"] as Vector2
		var cmp: Vector2 = _to_map(cwpos)
		var cart_idx: int = _targets.size()
		_targets.append({
			"id": "landmark:cart",
			"key": "cart",
			"map_pos": cmp,
			"world_pos": cwpos,
			"label": "货郎摊",
			"kind": "landmark",
			"pill_rect": Rect2(),
			"hint": "今日到访"
		})
		_c_icon_draws.append({"type": "roof", "pos": cmp, "kind": "cart", "pond_ready": false})
		placed_rects.append(Rect2(cmp - Vector2(6.5, 6.5), Vector2(13.0, 13.0)))
		pending_pills.append({
			"target_idx": cart_idx,
			"pos": cmp,
			"label": "货郎摊",
			"pref": Vector2(0.0, -15.0),
			"style": "cart"
		})

	for site: Variant in _as_array(geom.get("fish_sites")):
		if not (site is Dictionary):
			continue
		var sdict: Dictionary = site as Dictionary
		var site_id: String = str(sdict.get("id", ""))
		if _as_int(sdict.get("scene"), 0) != 0 or site_id == "fish_mine":
			continue
		var stand_raw: Variant = sdict.get("standing", sdict.get("cast"))
		var cast_raw: Variant = sdict.get("cast", stand_raw)
		if not _is_finite_vec2(stand_raw) or not _is_finite_vec2(cast_raw):
			continue
		var stand_pos: Vector2 = stand_raw as Vector2
		var draw_wpos: Vector2 = cast_raw as Vector2
		var fmp: Vector2 = _to_map(draw_wpos)
		var fhint: String = "台风禁滩" if (_c_typhoon_surge and site_id == "fish_ocean") else ""
		_targets.append({
			"id": "fish:" + site_id,
			"key": site_id,
			"map_pos": fmp,
			"world_pos": stand_pos,
			"label": _fish_site_label(site_id),
			"kind": "fish",
			"pill_rect": Rect2(),
			"hint": fhint
		})
		_c_icon_draws.append({"type": "fish", "pos": fmp})
		placed_rects.append(Rect2(fmp - Vector2(5.0, 5.0), Vector2(10.0, 10.0)))

	# Live villager pins (overworld only)
	if _c_scene == "overworld":
		var npc_idx: int = 0
		for npc: Variant in _as_array(_state.get("npcs")):
			if not (npc is Dictionary):
				continue
			var ndict: Dictionary = npc as Dictionary
			var npos_raw: Variant = ndict.get("pos")
			if not _is_finite_vec2(npos_raw):
				continue
			var npos: Vector2 = npos_raw as Vector2
			if npos.x < 0.0 or npos.x > 640.0 or npos.y < 0.0 or npos.y > 360.0:
				continue
			var nmp: Vector2 = _to_map(npos)
			var npc_name: String = str(ndict.get("name", "乡邻"))
			var npc_id: String = str(ndict.get("id", ""))
			if npc_id.is_empty():
				npc_id = "%s:%d" % [npc_name, npc_idx]
			npc_idx += 1
			var target_idx: int = _targets.size()
			_targets.append({
				"id": "npc:" + npc_id,
				"key": npc_id,
				"map_pos": nmp,
				"world_pos": npos,
				"label": npc_name,
				"kind": "npc",
				"pill_rect": Rect2(),
				"hint": ""
			})
			_c_icon_draws.append({"type": "npc", "pos": nmp})
			placed_rects.append(Rect2(nmp - Vector2(5.0, 5.0), Vector2(10.0, 10.0)))
			if not npc_name.is_empty():
				pending_pills.append({
					"target_idx": target_idx,
					"pos": nmp,
					"label": npc_name,
					"pref": Vector2.ZERO,
					"style": "npc"
				})

	# Player position (reserve pin rect before pills so pills avoid player pin)
	var wpos_raw: Variant = _state.get("player")
	_c_player_world = (wpos_raw as Vector2) if _is_finite_vec2(wpos_raw) else Vector2(60.0, 235.0)
	if _c_scene != "overworld":
		var mapped_key: String = "bus" if (_c_scene == "desert" or _c_scene == "skull") else _c_scene
		if _c_places.has(mapped_key) and _is_finite_vec2(_c_places[mapped_key]):
			_c_player_world = _c_places[mapped_key] as Vector2
	_c_player_map = _to_map(_c_player_world)
	placed_rects.append(Rect2(_c_player_map - Vector2(7.5, 7.5), Vector2(15.0, 15.0)))

	# Pass 2 of state-layout: place all pill badges cleanly without overlapping icons or HUD
	_c_player_tag = ""
	_c_player_tag_rect = Rect2()
	if _font != null:
		var ascent: float = _font.get_ascent(12)
		for pspec: Dictionary in pending_pills:
			var label: String = str(pspec["label"])
			var mp: Vector2 = pspec["pos"] as Vector2
			var style: String = str(pspec["style"])
			var target_idx: int = _as_int(pspec.get("target_idx"), -1)
			var sz: Vector2 = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var pad_x: float = 8.0 if style == "npc" else 6.0
			var extent: Vector2 = sz.ceil() + Vector2(pad_x, 2.0)
			var candidates: Array[Vector2] = []
			if style == "npc":
				candidates = [
					Vector2(6.0, -extent.y - 3.0),
					Vector2(6.0, 6.0),
					Vector2(-extent.x - 6.0, -extent.y - 3.0),
					Vector2(-extent.x - 6.0, 6.0),
					Vector2(-extent.x * 0.5, -extent.y - 8.0)
				]
			elif style == "cart":
				candidates = [
					Vector2(-extent.x * 0.5, -extent.y - 8.0),
					Vector2(-extent.x * 0.5, 8.0),
					Vector2(10.0, -extent.y * 0.5),
					Vector2(-extent.x - 10.0, -extent.y * 0.5)
				]
			else:
				var pref: Vector2 = pspec["pref"] as Vector2
				candidates = [
					pref - Vector2(extent.x * 0.5, extent.y * 0.5),
					Vector2(-extent.x * 0.5, -extent.y - 8.0),
					Vector2(-extent.x * 0.5, 8.0),
					Vector2(10.0, -extent.y * 0.5),
					Vector2(-extent.x - 10.0, -extent.y * 0.5)
				]
			var pill: Rect2 = _pick_badge_rect(extent, mp, candidates, placed_rects)
			placed_rects.append(pill)
			if target_idx >= 0 and target_idx < _targets.size():
				_targets[target_idx]["pill_rect"] = pill
			var fill_col := Color(0.98, 0.92, 0.78, 0.92)
			var border_col := Color(0.51, 0.28, 0.17, 0.72)
			var ink_col := Color("512e1c")
			var tx_off: float = 3.0
			if style == "cart":
				fill_col = Color(0.99, 0.91, 0.72, 0.94)
				border_col = Color("b8442a")
			elif style == "npc":
				fill_col = Color("dcefe0")
				border_col = Color("285356")
				ink_col = Color("285356")
				tx_off = 4.0
			_c_pill_draws.append({
				"rect": pill,
				"fill": fill_col,
				"border": border_col,
				"ink": ink_col,
				"text": label,
				"text_pos": pill.position + Vector2(tx_off, 1.0 + ascent)
			})

		var scene_label: String = str(_state.get("scene_name", _c_scene))
		_c_player_tag = "我在这里" if _c_scene == "overworld" else ("户外：%s" % scene_label if _c_scene == "desert" else "室内：%s" % scene_label)
		var tsz: Vector2 = _font.get_string_size(_c_player_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var textent: Vector2 = tsz.ceil() + Vector2(8.0, 4.0)
		var tag_candidates: Array[Vector2] = [
			Vector2(-textent.x * 0.5, -textent.y - 9.0),
			Vector2(-textent.x * 0.5, 9.0),
			Vector2(10.0, -textent.y * 0.5),
			Vector2(-textent.x - 10.0, -textent.y * 0.5)
		]
		_c_player_tag_rect = _pick_badge_rect(textent, _c_player_map, tag_candidates, placed_rects)

	# Re-resolve _hover_index cleanly after target rebuilds
	if not prev_hover_id.is_empty():
		var matched: int = -1
		for i: int in range(_targets.size()):
			if str(_targets[i].get("id", "")) == prev_hover_id:
				matched = i
				break
		if matched >= 0:
			_hover_index = matched
		elif _mouse_inside and _map_rect.has_point(_last_mouse_pos):
			_hover_index = _closest_target(_last_mouse_pos)
			_hover_target_id = str(_targets[_hover_index].get("id", "")) if _hover_index >= 0 and _hover_index < _targets.size() else ""
		else:
			_hover_index = -1
			_hover_target_id = ""
	elif prev_hover_index >= 0:
		if not _targets.is_empty() and prev_hover_index >= _targets.size():
			_hover_index = -1

func _draw() -> void:
	if not _ensure_caches():
		return

	var ox: float = _map_rect.position.x
	var map_w: float = _map_rect.size.x

	# 1. Nautical parchment frame & seasonal meadow background.
	draw_rect(_s_outer_frame, Color("6e3b24"))
	draw_rect(_s_inner_frame, Color("eabd7e"))
	draw_rect(_map_rect, _s_meadow_col)
	for gi: int in range(_s_groves.size()):
		var crown: Vector2 = _s_groves[gi]
		draw_circle(crown, _s_grove_r_outer, Color("486c46"))
		draw_circle(crown - _map_scale, _s_grove_r_inner, _s_meadow_hi_col)

	# 2. Beach strip, inland streams & multi-band bathymetric ocean.
	draw_rect(_s_sand_rect, _s_sand_col)
	for wi: int in range(_s_water_polys.size()):
		draw_colored_polygon(_s_water_polys[wi], Color("3c7c93"))
		draw_polyline(_s_water_strokes[wi], Color("86c6c4"), 1.5, true)

	if _t_sea_poly_100.size() >= 3:
		draw_colored_polygon(_t_sea_poly_100, Color("62a9b5"))
	if _t_sea_poly_080.size() >= 3:
		draw_colored_polygon(_t_sea_poly_080, Color("448ba3"))
	if _t_sea_poly_045.size() >= 3:
		draw_colored_polygon(_t_sea_poly_045, Color("2f6e88"))
	if _t_surf_pts.size() >= 2:
		draw_polyline(_t_surf_pts, Color("e3f5f1"), 2.0)
	if _c_is_spring_tide and _t_surf_pts.size() >= 4:
		var spring_col := Color(0.95, 0.78, 0.34, 0.65)
		var si: int = 0
		while si + 1 < _t_surf_pts.size():
			draw_line(_t_surf_pts[si] + Vector2(0.0, 2.5), _t_surf_pts[si + 1] + Vector2(0.0, 2.5), spring_col, 1.2)
			si += 2

	var ci: int = 0
	while ci + 2 < _s_wave_chevrons.size():
		draw_line(_s_wave_chevrons[ci], _s_wave_chevrons[ci + 1], Color("8ccad1"), 1.2)
		draw_line(_s_wave_chevrons[ci + 1], _s_wave_chevrons[ci + 2], Color("8ccad1"), 1.2)
		ci += 3

	# 3. Seawall dike line, Harbor Quay & Saloon Square plazas, farm paddock & flowers.
	draw_line(Vector2(ox, _s_dike_y), Vector2(ox + map_w, _s_dike_y), Color("6d7d74"), 3.5)
	draw_line(Vector2(ox, _s_dike_y - 1.0), Vector2(ox + map_w, _s_dike_y - 1.0), Color("d5d3b5"), 1.0)
	for pm: Rect2 in _s_plazas:
		draw_rect(pm, _s_plaza_col)
		draw_rect(pm, Color("8d7a58"), false, 1.5)
	draw_rect(_s_farm_pad, Color("7b5230"), false, 1.5)
	var ri: int = 0
	while ri + 1 < _s_farm_rows.size():
		draw_line(_s_farm_rows[ri], _s_farm_rows[ri + 1], Color("976e46"), 1.2)
		ri += 2
	for fp: Vector2 in _s_flower_pink:
		draw_circle(fp, _s_flower_r, Color("f2beb1"))
	for fy: Vector2 in _s_flower_yellow:
		draw_circle(fy, _s_flower_r, Color("fae7ac"))

	# 4. 4-tier coastal road network in 2 passes (all rims, then all fills) + planked piers.
	for road: Dictionary in _s_roads:
		draw_polyline(road["pts"] as PackedVector2Array, road["rim"] as Color, _as_float(road.get("rim_width"), 3.6), true)
	for road: Dictionary in _s_roads:
		draw_polyline(road["pts"] as PackedVector2Array, road["fill"] as Color, _as_float(road.get("width"), 2.0), true)

	for pi: int in range(_s_walk_polys.size()):
		draw_colored_polygon(_s_walk_polys[pi], Color("b87b44"))
		draw_polyline(_s_walk_strokes[pi], Color("61391f"), 1.5, true)
	var pki: int = 0
	while pki + 1 < _s_pier_planks.size():
		draw_line(_s_pier_planks[pki], _s_pier_planks[pki + 1], Color("7d4d2a"), 1.0)
		pki += 2

	# Subtle nautical chart latitude/longitude gridlines.
	var grid_col := Color(0.28, 0.22, 0.14, 0.13)
	var gli: int = 0
	while gli + 1 < _s_grid_lines.size():
		draw_line(_s_grid_lines[gli], _s_grid_lines[gli + 1], grid_col, 1.0)
		gli += 2

	# 5A. Icon pass (all roofs, pond, cart, fish spots, NPC pins, farm ready dots).
	for icon: Dictionary in _c_icon_draws:
		var itype: String = str(icon["type"])
		var mp: Vector2 = icon["pos"] as Vector2
		if itype == "roof":
			_draw_roof_icon(mp, str(icon["kind"]))
			if _as_bool(icon.get("pond_ready")):
				draw_circle(mp + Vector2(4.0, -4.0), 2.8, Color("512e1c"))
				draw_circle(mp + Vector2(4.0, -4.0), 1.8, Color("ffd95e"))
		elif itype == "fish":
			draw_circle(mp, 4.2, Color("245b78"))
			draw_circle(mp, 2.6, Color("6fd0e8"))
			draw_circle(mp, 1.0, Color("eef9ff"))
		elif itype == "npc":
			draw_circle(mp, 4.0, Color("1a3147"))
			draw_circle(mp, 2.8, Color("47b8c9"))

	if _c_has_home:
		var dot_dx: float = clampf(10.0 * _map_scale.x, 8.0, 14.0)
		var dot_dy: float = clampf(11.0 * _map_scale.y, 9.0, 15.0)
		if _c_any_crop_ready:
			var fdot: Vector2 = _c_home_map + Vector2(-dot_dx, dot_dy)
			draw_circle(fdot, 4.0, Color("512e1c"))
			draw_circle(fdot, 2.8, Color("ffd95e"))
		if _c_any_machine_ready:
			var mdot: Vector2 = _c_home_map + Vector2(dot_dx, dot_dy)
			draw_circle(mdot, 4.0, Color("512e1c"))
			draw_circle(mdot, 2.8, Color("7ce06c"))

	# 5B. Pill-label pass (drawn cleanly above all icons).
	if _font != null:
		for pill: Dictionary in _c_pill_draws:
			var prect: Rect2 = pill["rect"] as Rect2
			draw_rect(prect, pill["fill"] as Color)
			draw_rect(prect, pill["border"] as Color, false, 1.0)
			draw_string(_font, pill["text_pos"] as Vector2, str(pill["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, pill["ink"] as Color)

	# 6. Ornate nautical compass rose + HUD strips (drawn below player marker & hover).
	draw_circle(_s_compass_center, 18.0, Color(0.96, 0.87, 0.66, 0.90))
	draw_circle(_s_compass_center, 18.0, Color("6e3b24"), false, 1.5)
	draw_circle(_s_compass_center, 14.0, Color(0.51, 0.28, 0.17, 0.45), false, 1.0)
	for ai: int in range(_s_compass_polys.size()):
		draw_colored_polygon(_s_compass_polys[ai], Color("c84539") if ai == 3 else Color("81472c"))
	draw_circle(_s_compass_center, 3.0, Color("f6d79b"))
	if _font != null:
		draw_string(_font, _s_compass_center + Vector2(-6.0, -20.0), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

		var ascent: float = _font.get_ascent(12)
		if not _c_brief_text.is_empty():
			draw_rect(_c_brief_rect, _c_brief_fill)
			draw_rect(_c_brief_rect, _c_brief_border, false, 1.2 if (_c_typhoon_surge or _c_is_spring_tide) else 1.0)
			draw_string(_font, _c_brief_rect.position + Vector2(5.0, 2.0 + ascent), _c_brief_text, HORIZONTAL_ALIGNMENT_LEFT, _c_brief_max_w, 12, _c_brief_ink)

		if _c_forecast_box.size.x > 0.0 and not _c_forecast_chips.is_empty():
			draw_rect(_c_forecast_box, Color(0.98, 0.93, 0.79, 0.93))
			draw_rect(_c_forecast_box, Color("512e1c"), false, 1.0)
			draw_string(_font, _c_forecast_label_pos, _c_forecast_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))
			for chip: Dictionary in _c_forecast_chips:
				var crect: Rect2 = chip["rect"] as Rect2
				var is_sp: bool = _as_bool(chip.get("is_spring"))
				draw_rect(crect, chip["fill"] as Color)
				draw_rect(crect, chip["border"] as Color, false, 1.2 if is_sp else 1.0)
				draw_string(_font, crect.position + Vector2(4.0, 1.0 + ascent), str(chip["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, chip["ink"] as Color)
			if not _c_forecast_spring_tag.is_empty():
				draw_string(_font, _c_forecast_spring_pos, _c_forecast_spring_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8c3e1d"))

		if _c_leg_box.size.x > 0.0:
			draw_rect(_c_leg_box, Color(0.98, 0.93, 0.79, 0.92))
			draw_rect(_c_leg_box, Color(0.51, 0.28, 0.17, 0.55), false, 1.0)
			var lx: float = _c_leg_box.position.x + 6.0
			var lcy: float = _c_leg_box.position.y + _c_leg_box.size.y * 0.5
			var lbase: float = _c_leg_box.position.y + 3.0 + ascent
			for entry: Dictionary in _c_leg_items:
				if lx >= _c_leg_box.end.x - 14.0:
					break
				var shape: String = str(entry["shape"])
				var dot_col: Color = entry["dot"] as Color
				var ic := Vector2(lx + 4.5, lcy)
				if shape == "player":
					draw_circle(ic, 4.4, Color("fff0bb"))
					draw_circle(ic, 3.3, dot_col)
					draw_circle(ic, 1.2, Color("fff6c7"))
				elif shape == "npc":
					draw_circle(ic, 4.0, Color("1a3147"))
					draw_circle(ic, 2.8, dot_col)
				elif shape == "fish":
					draw_circle(ic, 4.0, Color("245b78"))
					draw_circle(ic, 2.5, dot_col)
					draw_circle(ic, 1.0, Color("eef9ff"))
				else:
					draw_rect(Rect2(ic - Vector2(4.5, 2.5), Vector2(9.0, 6.0)), Color("4e2e1d"))
					draw_rect(Rect2(ic - Vector2(3.5, 0.5), Vector2(7.0, 3.0)), Color("ead7b0"))
					draw_rect(Rect2(ic - Vector2(4.0, 3.0), Vector2(8.0, 2.5)), dot_col)
					draw_rect(Rect2(ic - Vector2(3.0, 3.0), Vector2(6.0, 1.0)), Color("5ea0c9"))
				lx += 13.0
				var avail_w: float = maxf(8.0, _c_leg_box.end.x - lx - 4.0)
				draw_string(_font, Vector2(lx, lbase), str(entry["text"]), HORIZONTAL_ALIGNMENT_LEFT, avail_w, 12, Color("512e1c"))
				lx += _as_float(entry.get("width"), 0.0) + 10.0

	# 7. Player marker & tag (drawn above static HUD strips so never occluded).
	draw_circle(_c_player_map, 7.0, Color("fff0bb"))
	draw_circle(_c_player_map, 5.2, Color("c84539"))
	draw_circle(_c_player_map, 2.0, Color("fff6c7"))
	if _font != null and not _c_player_tag.is_empty():
		draw_rect(_c_player_tag_rect, Color("c84539"))
		draw_string(_font, _c_player_tag_rect.position + Vector2(4.0, 1.0 + _font.get_ascent(12)), _c_player_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff6c7"))

	# 8. Hover/keyboard selection overlay (lightweight; zero layout work).
	if _hover_index >= 0 and _hover_index < _targets.size():
		var target: Dictionary = _targets[_hover_index]
		var mp: Vector2 = target["map_pos"] as Vector2
		if _c_scene == "overworld" and is_finite(_c_player_map.x) and is_finite(_c_player_map.y):
			var dist: float = _c_player_map.distance_to(mp)
			if dist >= 18.0:
				var steps: int = clampi(int(dist / 10.0), 3, 18)
				for si: int in range(1, steps):
					var dot_p: Vector2 = _c_player_map.lerp(mp, float(si) / float(steps))
					draw_circle(dot_p, 2.2, Color(0.32, 0.18, 0.11, 0.55))
					draw_circle(dot_p, 1.2, Color(Color("fff0bb"), 0.85))
		var pill_v: Variant = target.get("pill_rect")
		if pill_v is Rect2:
			var pill_r: Rect2 = pill_v as Rect2
			if pill_r.size.x > 0.0 and pill_r.size.y > 0.0:
				draw_rect(pill_r.grow(1.0), Color("d89b3c"), false, 1.8)
		draw_circle(mp, 9.0, Color("d89b3c"), false, 2.0, true)
		draw_circle(mp, 7.5, Color("fff0bb"), false, 1.0, true)
		if _font != null:
			var tlabel: String = str(target["label"])
			var thint: String = str(target.get("hint", ""))
			var suffix: String = " · 仅室外可寻路"
			if _c_scene == "overworld":
				var wpos_t: Variant = target.get("world_pos")
				var eta_part: String = ""
				if _is_finite_vec2(wpos_t):
					var wdist: float = _c_player_world.distance_to(wpos_t as Vector2)
					if wdist >= 24.0:
						eta_part = " · 约%d秒" % maxi(1, roundi(wdist / 65.0))
				suffix = eta_part + " · 点击前往"
			var tooltip: String = tlabel + ((" (" + thint + ")") if not thint.is_empty() else "") + suffix
			_draw_tooltip(tooltip, mp, 12, Color("fff0bb"), Color("59351e"))

func _draw_tooltip(text: String, anchor: Vector2, font_size: int, fill: Color, ink: Color) -> void:
	var extent: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).ceil() + Vector2(8.0, 4.0)
	var pos := Vector2(anchor.x + 10.0, anchor.y + 8.0)
	if pos.x + extent.x > _map_rect.end.x - 4.0:
		pos.x = anchor.x - extent.x - 10.0
	if pos.y + extent.y > _map_rect.end.y - 4.0:
		pos.y = anchor.y - extent.y - 8.0
	var min_p: Vector2 = _map_rect.position + Vector2(2.0, 2.0)
	var max_p: Vector2 = (_map_rect.end - extent - Vector2(2.0, 2.0)).max(min_p)
	var badge := Rect2(pos.clamp(min_p, max_p).floor(), extent)
	draw_rect(badge, fill)
	draw_rect(badge, ink, false, 1.0)
	draw_string(_font, badge.position + Vector2(4.0, 2.0 + _font.get_ascent(font_size)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)

func _closest_target(at: Vector2) -> int:
	# Pass 1: scaled icon-center hit test with strict `<` so landmarks beat co-located NPCs.
	var hit_r: float = clampf(16.0 * _map_scale.x, 12.0, 22.0)
	var max_d2: float = hit_r * hit_r
	var closest: int = -1
	var best_d2: float = INF
	for i: int in range(_targets.size()):
		var pos: Vector2 = _targets[i]["map_pos"] as Vector2
		var d2: float = pos.distance_squared_to(at)
		if d2 <= max_d2 and d2 < best_d2:
			best_d2 = d2
			closest = i
	if closest >= 0:
		return closest
	# Pass 2: clickable pill-badge fallback so clicking any landmark/NPC label works accurately.
	for i: int in range(_targets.size()):
		var pill_v: Variant = _targets[i].get("pill_rect")
		if pill_v is Rect2:
			var pill: Rect2 = pill_v as Rect2
			if pill.size.x > 0.0 and pill.size.y > 0.0 and pill.has_point(at):
				return i
	return -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_static_dirty = true
		_tide_dirty = true
		_state_dirty = true
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_mouse_inside = false
		if _hover_index != -1:
			_hover_index = -1
			_hover_target_id = ""
			queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_ensure_caches()
		_mouse_inside = true
		_last_mouse_pos = mm.position
		_update_cursor_for_pos(mm.position)
		var closest: int = _closest_target(mm.position) if _map_rect.has_point(mm.position) else -1
		if closest != _hover_index:
			_hover_index = closest
			_hover_target_id = str(_targets[closest].get("id", "")) if closest >= 0 and closest < _targets.size() else ""
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_ensure_caches()
			if not _map_rect.has_point(mb.position):
				return
			var cur_scene: String = _current_scene_key("")
			if cur_scene != "overworld":
				accept_event()
				map_blocked.emit(_blocked_message_for_scene(cur_scene))
				return
			var closest: int = _closest_target(mb.position)
			if closest >= 0:
				var target: Dictionary = _targets[closest]
				accept_event()
				navigate_to.emit(target["world_pos"] as Vector2, str(target["label"]))
			elif _map_scale.x > 0.0 and _map_scale.y > 0.0:
				var wpos: Vector2 = ((mb.position - _map_rect.position) / _map_scale).clamp(Vector2(12.0, 12.0), Vector2(628.0, 348.0))
				accept_event()
				navigate_to.emit(wpos, "地图标点")
