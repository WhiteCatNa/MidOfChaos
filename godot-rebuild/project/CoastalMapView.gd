extends Control
class_name CoastalMapView
## Hand-crafted nautical parchment village chart visualizing Core layout_geometry,
## seasonal terrain, bathymetric tide contours, 4-tier roads, miniature coastal roofs,
## live villager positions, and player locator.

const TideNotes = preload("res://TideNotes.gd")

const Survey = preload("res://ChartPaint.gd")
var _survey := Survey.new()

signal navigate_to(world_pos: Vector2, label: String)
signal visit_resident(npc_id: int, world_pos: Vector2, label: String)
signal map_blocked(message: String)

var _map_rect := Rect2()
var _map_scale := Vector2.ONE
var _targets: Array[Dictionary] = []
var _hover_index: int = -1
var _hover_target_id: String = ""
var _hover_from_key: bool = false
var _last_scene_key: String = ""
var _state: Dictionary = {}
var _font: Font
var _mouse_inside: bool = false
var _last_mouse_pos := Vector2.ZERO
var _anim_time: float = 0.0
var _anim_redraw_accum: float = 0.0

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
var _cache_places_ref: Variant = null
var _cache_dike_top: float = -1.0
var _cache_farm_origin := Vector2(-1.0, -1.0)
var _cache_bus_pos := Vector2(-1.0, -1.0)

var _s_outer_frame := Rect2()
var _s_inner_frame := Rect2()
var _s_neatline_dark: Array[Rect2] = []
var _s_neatline_light: Array[Rect2] = []
var _s_corner_ticks := PackedVector2Array()
var _s_corner_rivets := PackedVector2Array()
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
var _s_plazas: Array[PackedVector2Array] = []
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
var _s_compass_shade_polys: Array[PackedVector2Array] = []
var _s_compass_minor_polys: Array[PackedVector2Array] = []
var _s_compass_ticks := PackedVector2Array()
var _s_compass_rect := Rect2()
var _s_scale_bar_rect := Rect2()
var _s_scale_bar_segs: Array[Rect2] = []
var _s_scale_bar_label_pos := Vector2.ZERO
var _s_inner_bevel := Rect2()

# Tier 2 cache keys & bathymetry
var _cache_samples_ref: Variant = null
var _cache_samples_len: int = -1
var _cache_sample_s0: float = NAN
var _cache_sample_sm: float = NAN
var _cache_sample_s1: float = NAN
var _cache_fallback_wl: float = NAN
var _cache_tide_dike: float = -1.0
var _cache_tide_size := Vector2.ZERO
var _t_sea_polys_100: Array[PackedVector2Array] = []
var _t_sea_polys_080: Array[PackedVector2Array] = []
var _t_sea_polys_045: Array[PackedVector2Array] = []
var _t_wet_sand_polys: Array[PackedVector2Array] = []
var _t_flats_zone_polys: Array[PackedVector2Array] = []
var _t_hazard_stripes := PackedVector2Array()
var _t_contour_092 := PackedVector2Array()
var _t_contour_080 := PackedVector2Array()
var _t_contour_045 := PackedVector2Array()
var _t_shore_hachures := PackedVector2Array()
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
var _c_forecast_has_spring: bool = false
var _c_forecast_spring_tag: String = ""
var _c_forecast_spring_pos := Vector2.ZERO
var _c_leg_box := Rect2()
var _c_leg_items: Array[Dictionary] = []
var _c_zone_badge_text: String = ""
var _c_zone_badge_rect := Rect2()
var _c_zone_badge_fill := Color(0.98, 0.93, 0.79, 0.92)
var _c_zone_badge_border := Color("512e1c")
var _c_zone_badge_ink := Color("512e1c")
var _c_hud_rects: Array[Rect2] = []
var _placed_rects_scratch: Array[Rect2] = []
var _icon_rects_scratch: Array[Rect2] = []
var _c_icon_draws: Array[Dictionary] = []
var _c_pill_draws: Array[Dictionary] = []
var _c_has_home: bool = false
var _c_home_map := Vector2.ZERO
var _c_any_crop_ready: bool = false
var _c_any_gh_crop_ready: bool = false
var _c_any_machine_ready: bool = false
var _c_player_world := Vector2(60.0, 235.0)
var _c_player_map := Vector2.ZERO
var _c_player_tag: String = ""
var _c_player_tag_rect := Rect2()
var _c_player_tag_has_leader: bool = false
var _c_player_tag_leader_b := Vector2.ZERO
var _c_is_spring_tide: bool = false
var _c_typhoon_surge: bool = false
var _c_flats_walkable: bool = false
var _c_deep_exposed: bool = false
var _cache_orchard_sig: int = -1

# Hover tooltip & route preview cache (zero per-frame string/layout allocations while animating)
var _hover_cache_idx: int = -2
var _hover_cache_valid: bool = false
var _hover_tt_text: String = ""
var _hover_tt_badge := Rect2()
var _hover_tt_text_pos := Vector2.ZERO
var _hover_tt_max_w: float = -1.0
var _hover_tt_dot_pos := Vector2.ZERO
var _hover_tt_fill := Color("fff0bb")
var _hover_tt_border := Color("59351e")
var _hover_tt_ink := Color("59351e")
var _hover_tt_accent := Color("c48a34")
var _hover_route_valid: bool = false
var _hover_route_risk: bool = false
var _hover_route_dist: float = 0.0
var _hover_route_dir := Vector2.ZERO
var _hover_route_steps: int = 0

const SEASON_MEADOW: Array[Color] = [Color("9bbb76"), Color("84ae65"), Color("d9b467"), Color("d7e5ee")]
const SEASON_MEADOW_HI: Array[Color] = [Color("99c774"), Color("88ba64"), Color("dab569"), Color("e7f1f7")]
const SEASON_SAND: Array[Color] = [Color("f0d4a0"), Color("f3d7a4"), Color("dcc391"), Color("d6cebc")]
const SEASON_PLAZA: Array[Color] = [Color("d2c29d"), Color("d2c29d"), Color("c8b68e"), Color("bcc6cf")]

const GROVE_CENTERS: Array[Vector2] = [
	Vector2(22, 224), Vector2(18, 304), Vector2(46, 214),
	Vector2(200, 294), Vector2(246, 298), Vector2(280, 316), Vector2(360, 212),
	Vector2(466, 214), Vector2(560, 226), Vector2(514, 314), Vector2(604, 248)
]
const GROVE_OFFSETS: Array[Vector2] = [Vector2(-3, 1), Vector2(3, 2), Vector2(0, -3)]
const StreetPainter := preload("res://VillageStreets.gd")
const FLOWER_BEDS: Array[Vector2] = [Vector2(272, 224), Vector2(346, 252), Vector2(394, 252), Vector2(158, 234)]
const DAY_TAGS: Array[String] = ["今", "明", "后"]
const WIDE_ROOF_KINDS: Array[String] = ["boatyard", "hall", "museum", "saloon", "joja"]
const FARM_ROOF_KINDS: Array[String] = ["home", "coop", "barn", "carpenter"]
const CIVIC_ROOF_KINDS: Array[String] = ["hall", "museum", "saloon", "movie", "smith"]

func _ready() -> void:
	set_process(is_visible_in_tree())

func _exit_tree() -> void:
	set_process(false)
	_font = null
	_state = {}
	_cache_geom_ref = null
	_cache_places_ref = null
	_cache_samples_ref = null
	_targets.clear()
	_c_places.clear()
	_c_icon_draws.clear()
	_c_pill_draws.clear()
	_c_forecast_chips.clear()
	_c_leg_items.clear()
	_c_hud_rects.clear()
	_placed_rects_scratch.clear()
	_icon_rects_scratch.clear()
	_s_neatline_dark.clear()
	_s_neatline_light.clear()
	_s_water_polys.clear()
	_s_water_strokes.clear()
	_s_plazas.clear()
	_s_roads.clear()
	_s_walk_polys.clear()
	_s_walk_strokes.clear()
	_s_compass_polys.clear()
	_s_compass_shade_polys.clear()
	_s_compass_minor_polys.clear()
	_s_scale_bar_segs.clear()
	_t_sea_polys_100.clear()
	_t_sea_polys_080.clear()
	_t_sea_polys_045.clear()
	_t_wet_sand_polys.clear()
	_t_flats_zone_polys.clear()
	_hover_cache_valid = false
	_hover_index = -1
	_hover_target_id = ""
	_hover_from_key = false
	_cache_orchard_sig = -1
	_c_any_gh_crop_ready = false
	_c_player_tag_has_leader = false
	_c_player_tag_leader_b = Vector2.ZERO

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_finite(delta) or delta <= 0.0:
		return
	if size.x <= 8.0 or size.y <= 8.0:
		return
	_anim_time = fposmod(_anim_time + delta, 3600.0)
	_anim_redraw_accum += delta
	var interval: float = 0.05 if _hover_index >= 0 else 0.10
	if _anim_redraw_accum >= interval:
		_anim_redraw_accum = 0.0
		queue_redraw()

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
		_hover_from_key = false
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
	_hover_from_key = true
	queue_redraw()

func _request_route(target: Dictionary) -> void:
	var pos: Vector2 = target.world_pos
	var label := str(target.get("label",""))
	var key := str(target.get("key",""))
	if target.get("kind") == "npc" and key.is_valid_int() and visit_resident.has_connections():
		visit_resident.emit(key.to_int(), pos, label)
	else:
		navigate_to.emit(pos, label)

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
			_request_route(target)
			return true
	return false

func _blocked_message_for_scene(cur_scene: String) -> String:
	if cur_scene == "desert" or cur_scene == "skull":
		return "荒滩无法直接海图寻路，请先回到潮间村。"
	return "请先走出室外再使用海图寻路。"

func _over_key(pos: Vector2) -> bool:
	for r: Rect2 in _c_hud_rects:
		if r.has_area() and r.has_point(pos): return true
	return false

func _update_cursor_for_pos(pos: Vector2) -> void:
	var sk: String = _current_scene_key("")
	if sk == "overworld" and _map_rect.has_point(pos) and not _over_key(pos):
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

func _is_valid_polygon(pts: PackedVector2Array) -> bool:
	var n: int = pts.size()
	if n < 3:
		return false
	var area2: float = 0.0
	for i: int in range(n):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % n]
		if not is_finite(p0.x) or not is_finite(p0.y) or not is_finite(p1.x) or not is_finite(p1.y):
			return false
		if p0.distance_squared_to(p1) < 0.0625:
			return false
		area2 += p0.x * p1.y - p1.x * p0.y
	return is_finite(area2) and absf(area2) > 2.0

func _build_ribbon_polys(xs: PackedFloat32Array, top_ys: PackedFloat32Array, bot_ys: PackedFloat32Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var count: int = mini(xs.size(), mini(top_ys.size(), bot_ys.size()))
	if count < 2:
		return out
	var min_gap: float = 0.6
	var min_dx: float = 0.5
	var run_start: int = -1
	var run_end: int = -1
	for i: int in range(count):
		var gap: float = bot_ys[i] - top_ys[i]
		var ok: bool = is_finite(xs[i]) and is_finite(top_ys[i]) and is_finite(bot_ys[i]) and gap >= min_gap
		if ok:
			if run_start < 0:
				run_start = i
			run_end = i
		else:
			if run_start >= 0:
				_flush_ribbon_run(out, xs, top_ys, bot_ys, count, run_start, run_end, min_dx)
				run_start = -1
				run_end = -1
	if run_start >= 0:
		_flush_ribbon_run(out, xs, top_ys, bot_ys, count, run_start, run_end, min_dx)
	return out

func _flush_ribbon_run(out: Array[PackedVector2Array], xs: PackedFloat32Array, top_ys: PackedFloat32Array, bot_ys: PackedFloat32Array, count: int, a: int, b: int, min_dx: float) -> void:
	if b > a:
		var kept: PackedInt32Array = PackedInt32Array()
		kept.append(a)
		var last_x: float = xs[a]
		for k: int in range(a + 1, b):
			if xs[k] - last_x >= min_dx:
				kept.append(k)
				last_x = xs[k]
		if xs[b] - last_x >= min_dx:
			kept.append(b)
		elif kept.size() >= 2:
			kept[kept.size() - 1] = b
		if kept.size() >= 2 and xs[kept[kept.size() - 1]] - xs[kept[0]] >= min_dx:
			var strip := PackedVector2Array()
			for f_idx: int in kept:
				strip.append(Vector2(xs[f_idx], top_ys[f_idx]))
			for r_i: int in range(kept.size() - 1, -1, -1):
				var r_idx: int = kept[r_i]
				strip.append(Vector2(xs[r_idx], bot_ys[r_idx]))
			if _is_valid_polygon(strip):
				out.append(strip)
	if a > 0 and is_finite(xs[a - 1]) and is_finite(top_ys[a - 1]) and xs[a] - xs[a - 1] >= min_dx:
		var left_tri := PackedVector2Array([
			Vector2(xs[a - 1], top_ys[a - 1]),
			Vector2(xs[a], top_ys[a]),
			Vector2(xs[a], bot_ys[a])
		])
		if _is_valid_polygon(left_tri):
			out.append(left_tri)
	if b + 1 < count and is_finite(xs[b + 1]) and is_finite(top_ys[b + 1]) and xs[b + 1] - xs[b] >= min_dx:
		var right_tri := PackedVector2Array([
			Vector2(xs[b], top_ys[b]),
			Vector2(xs[b + 1], top_ys[b + 1]),
			Vector2(xs[b], bot_ys[b])
		])
		if _is_valid_polygon(right_tri):
			out.append(right_tri)

func _to_map(wpos: Vector2) -> Vector2:
	return Vector2(_map_rect.position.x + wpos.x * _map_scale.x, _map_rect.position.y + wpos.y * _map_scale.y)

func _compute_map_metrics() -> bool:
	if not is_finite(size.x) or not is_finite(size.y) or size.x <= 8.0 or size.y <= 8.0:
		_map_rect = Rect2()
		_map_scale = Vector2.ONE
		return false
	var aspect: float = 16.0 / 9.0
	var map_h: float = size.y - 8.0
	var map_w: float = minf(size.x - 8.0, map_h * aspect)
	map_h = map_w / aspect
	if not is_finite(map_w) or not is_finite(map_h) or map_w <= 0.0 or map_h <= 0.0:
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

func _fish_site_hint(site_id: String) -> String:
	match site_id:
		"fish_ocean":
			return "台风禁滩" if _c_typhoon_surge else "海鱼水域 · 码头抛竿"
		"fish_river":
			return "溪流河鱼 · 溪口抛竿"
		"fish_lake":
			return "淡水湖鱼 · 湖畔抛竿"
		_:
			return "可抛竿垂钓"

func _weather_label() -> String:
	return TideNotes.weather_label(_state)

func _festival_name_today() -> String:
	if _state.has("festival_name"): return str(_state.get("festival_name",""))
	var season: int = _as_int(_state.get("season"), -1)
	var sd: int = _as_int(_state.get("season_day"), -1)
	if season < 0 or season > 3 or sd < 1 or sd > 28:
		return ""
	if season == 0:
		if sd == 13:
			return "蛋节"
		if sd == 24:
			return "花舞"
		return ""
	if season == 1:
		if sd == 11:
			return "海宴"
		if sd == 28:
			return "水母夜"
		return ""
	if season == 2:
		if sd == 15:
			return "灯会"
		if sd == 16:
			return "农展"
		if sd == 27:
			return "鬼潮"
		return ""
	if sd == 8:
		return "冰钓"
	if sd == 15 or sd == 16 or sd == 17:
		return "夜市"
	if sd == 25:
		return "冬宴"
	return ""

func _compare_targets(a: Dictionary, b: Dictionary) -> bool:
	var ta: int = _as_int(a.get("tab_tier"), 99)
	var tb: int = _as_int(b.get("tab_tier"), 99)
	if ta != tb:
		return ta < tb
	if ta == 3:
		var da: float = _as_float(a.get("sort_d2"), 1e30)
		var db: float = _as_float(b.get("sort_d2"), 1e30)
		if da != db:
			return da < db
	var wa_v: Variant = a.get("world_pos")
	var wb_v: Variant = b.get("world_pos")
	var fa: bool = _is_finite_vec2(wa_v)
	var fb: bool = _is_finite_vec2(wb_v)
	if fa != fb:
		return fa
	if fa and fb:
		var wa: Vector2 = wa_v as Vector2
		var wb: Vector2 = wb_v as Vector2
		if wa.x != wb.x:
			return wa.x < wb.x
		if wa.y != wb.y:
			return wa.y < wb.y
	return str(a.get("id", "")) < str(b.get("id", ""))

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

# Side elevations have no public entrance. Keep them in the chart ink,
# beneath active pins, without a handle, destination or keyboard stop.
const COURT_INK := {
	"miner_court":Color("52677e"), "sail_court":Color("b35e45"),
	"book_court":Color("758b7c"), "herb_court":Color("36837a")
}

func _draw_court(p: Vector2, color: Color) -> void:
	var o := p.round()
	draw_rect(Rect2(o+Vector2(-4,0),Vector2(10,4)), Color("54413666"))
	draw_rect(Rect2(o+Vector2(-5,-1),Vector2(10,4)), Color("604137"))
	draw_rect(Rect2(o+Vector2(-4,0),Vector2(8,2)), Color("f7dcaa"))
	draw_rect(Rect2(o+Vector2(-3,0),Vector2(2,1)), color)
	draw_rect(Rect2(o+Vector2(1,0),Vector2(2,1)), color)
	draw_rect(Rect2(o+Vector2(-6,-3),Vector2(12,2)), Color("554139"))
	draw_rect(Rect2(o+Vector2(-5,-4),Vector2(10,2)), color)
	draw_rect(Rect2(o+Vector2(-4,-5),Vector2(8,1)), color.lightened(0.2))

func _space_for_pin(at: Vector2, icons: Array[Rect2]) -> Vector2:
	# Only the pin moves, never the path goal. The short stem shows its
	# actual location when someone stands right on a counter or name.
	var best := at
	var least := INF
	for ring: int in 6:
		for arm: int in (1 if ring==0 else 12):
			var point := at+Vector2.from_angle(float(arm)*TAU/12.0)*float(ring*5)
			var cap := Rect2(point-Vector2(4.5,4.5),Vector2(9,9))
			if not _map_rect.encloses(cap): continue
			var cost := 0.0
			for r: Rect2 in _c_hud_rects:
				if r.intersects(cap): cost += 1000.
			for r: Rect2 in icons:
				if r.intersects(cap): cost += r.intersection(cap).get_area()
			if cost<=0.0: return point
			if cost<least:
				least = cost
				best = point
	return best

func _float_marker(at: Vector2) -> void:
	# Two bands and a fine top stem distinguish a bobber from villagers
	# and ripe fruit even when the three hues are hard to tell apart.
	var p := at.round()
	draw_rect(Rect2(p+Vector2(-5,1),Vector2(10,2)), Color("194363"))
	draw_rect(Rect2(p+Vector2(-4,2),Vector2(8,1)), Color("98f0ed"))
	draw_rect(Rect2(p+Vector2(-1,-6),Vector2(2,5)), Color("573133"))
	draw_rect(Rect2(p+Vector2(-1,-6),Vector2(2,2)), Color("ff7a48"))
	draw_rect(Rect2(p+Vector2(-3,-3),Vector2(6,6)), Color("143751"))
	draw_rect(Rect2(p+Vector2(-4,-2),Vector2(8,4)), Color("143751"))
	draw_rect(Rect2(p+Vector2(-3,-2),Vector2(6,2)), Color("ff6741"))
	draw_rect(Rect2(p+Vector2(-3,0),Vector2(6,2)), Color("fff0c9"))
	draw_rect(Rect2(p+Vector2(-2,-2),Vector2.ONE),Color("fff7dc"))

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
		draw_circle(mp + Vector2(1.0, -0.5), 1.2, Color("e6d8ad"))
		return
	if kind == "cart":
		draw_rect(Rect2(mp - Vector2(6.0, 5.0), Vector2(12.0, 9.0)), Color("512e1c"))
		draw_rect(Rect2(mp - Vector2(5.0, 1.0), Vector2(10.0, 4.0)), Color("c58b4e"))
		draw_rect(Rect2(mp - Vector2(5.5, 4.5), Vector2(11.0, 4.0)), Color("c44028"))
		draw_rect(Rect2(mp - Vector2(3.5, 4.5), Vector2(2.0, 4.0)), Color("fff0c4"))
		draw_rect(Rect2(mp + Vector2(1.5, -4.5), Vector2(2.0, 4.0)), Color("fff0c4"))
		draw_circle(mp + Vector2(-3.5, 3.8), 1.5, Color("3c2416"))
		draw_circle(mp + Vector2(3.5, 3.8), 1.5, Color("3c2416"))
		return
	if kind == "festival":
		draw_circle(mp, 6.2, Color(0.98, 0.72, 0.24, 0.28))
		draw_rect(Rect2(mp - Vector2(4.5, 5.0), Vector2(9.0, 10.0)), Color("5a1e16"))
		draw_rect(Rect2(mp - Vector2(3.5, 3.8), Vector2(7.0, 7.6)), Color("d63b28"))
		draw_rect(Rect2(mp - Vector2(2.0, 2.2), Vector2(4.0, 4.4)), Color("ffdf72"))
		draw_rect(Rect2(mp - Vector2(2.5, 5.8), Vector2(5.0, 1.4)), Color("e6b858"))
		draw_rect(Rect2(mp - Vector2(2.0, -4.6), Vector2(4.0, 1.4)), Color("e6b858"))
		return
	if kind == "shipping":
		# Use the white letter and dark lid of the real box, even at chart scale.
		draw_rect(Rect2(mp - Vector2(6, 4), Vector2(12, 9)), Color("382636"))
		draw_rect(Rect2(mp - Vector2(5, 2), Vector2(10, 6)), Color("ae5833"))
		draw_rect(Rect2(mp - Vector2(6, 5), Vector2(12, 2)), Color("285356"))
		draw_rect(Rect2(mp - Vector2(3, 1), Vector2(6, 4)), Color("fff1c7"))
		draw_line(mp + Vector2(-2,-1), mp + Vector2(0,1), Color("ae5833"))
		draw_line(mp + Vector2(2,-1), mp + Vector2(0,1), Color("ae5833"))
		return
	if kind == "dike_sit":
		draw_circle(mp,6.,Color("184963"))
		draw_circle(mp+Vector2(-1,-1),3.4,Color("ffdb80"))
		draw_circle(mp+Vector2(.5,-2),2.8,Color("184963"))
		draw_rect(Rect2(mp+Vector2(-4,2),Vector2(8,1)),Color("8ee1de"))
		draw_rect(Rect2(mp+Vector2(-2,4),Vector2(4,1)),Color("fff3cb"))
		return
	if kind == "board":
		draw_rect(Rect2(mp - Vector2(5.0, 4.5), Vector2(10.0, 8.0)), Color("512e1c"))
		draw_rect(Rect2(mp - Vector2(4.0, 3.5), Vector2(8.0, 5.5)), Color("d8b982"))
		draw_rect(Rect2(mp - Vector2(3.0, 2.5), Vector2(2.6, 3.0)), Color("fff3d4"))
		draw_rect(Rect2(mp + Vector2(0.4, -2.5), Vector2(2.6, 2.4)), Color("f6dfab"))
		draw_rect(Rect2(mp - Vector2(1.0, -2.0), Vector2(2.0, 2.5)), Color("6e4425"))
		return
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
	Survey.house(self,mp,kind in WIDE_ROOF_KINDS,roof_col,hi_col)

func _pick_badge_rect(extent: Vector2, anchor: Vector2, offsets: Array[Vector2], placed: Array[Rect2]) -> Rect2:
	var min_pos: Vector2 = _map_rect.position + Vector2(3.0, 3.0)
	var max_pos: Vector2 = (_map_rect.end - extent - Vector2(3.0, 3.0)).max(min_pos)
	var best_rect := Rect2((anchor + offsets[0]).clamp(min_pos, max_pos).floor(), extent)
	var best_area: float = INF
	for off: Vector2 in offsets:
		var cand := Rect2((anchor + off).clamp(min_pos, max_pos).floor(), extent)
		var padded: Rect2 = cand.grow(1.5)
		var overlap: float = 0.0
		for other: Rect2 in placed:
			if padded.intersects(other):
				var inter: Rect2 = padded.intersection(other)
				overlap += inter.size.x * inter.size.y
		if overlap <= 0.0:
			return cand
		if overlap < best_area:
			best_area = overlap
			best_rect = cand
	return best_rect

func _pill_candidate_cost(cand: Rect2, hard_placed: Array[Rect2], soft_icons: Array[Rect2]) -> float:
	var padded: Rect2 = cand.grow(1.5)
	var hard_ov: float = 0.0
	for other: Rect2 in hard_placed:
		if padded.intersects(other):
			var inter: Rect2 = padded.intersection(other)
			hard_ov += inter.size.x * inter.size.y
	var soft_ov: float = 0.0
	for icon_r: Rect2 in soft_icons:
		if cand.intersects(icon_r):
			var inter_i: Rect2 = cand.intersection(icon_r)
			soft_ov += inter_i.size.x * inter_i.size.y
	return hard_ov * 100.0 + soft_ov

func _pick_pill_rect(extent: Vector2, anchor: Vector2, offsets: Array[Vector2], hard_placed: Array[Rect2], soft_icons: Array[Rect2]) -> Rect2:
	var min_pos: Vector2 = _map_rect.position + Vector2(3.0, 3.0)
	var max_pos: Vector2 = (_map_rect.end - extent - Vector2(3.0, 3.0)).max(min_pos)
	var best_rect := Rect2((anchor + offsets[0]).clamp(min_pos, max_pos).floor(), extent)
	var best_cost: float = INF
	for off: Vector2 in offsets:
		var cand := Rect2((anchor + off).clamp(min_pos, max_pos).floor(), extent)
		var cost: float = _pill_candidate_cost(cand, hard_placed, soft_icons)
		if cost <= 0.0:
			return cand
		if cost < best_cost:
			best_cost = cost
			best_rect = cand
	# A crowded centre can have small gaps between houses. In that case
	# solve the nearest free space along the edges of the existing labels.
	# A roof may touch a leader. A printed name may never take over a pin.
	var blocked := false
	for old: Rect2 in hard_placed:
		if best_rect.intersects(old):
			blocked = true
			break
	if blocked:
		var ideal := (anchor - extent * 0.5).clamp(min_pos, max_pos).floor()
		var rows: Array[float] = [ideal.y]
		for old: Rect2 in hard_placed:
			if not old.has_area(): continue
			rows.append(floorf(old.position.y - extent.y - 2.0))
			rows.append(ceilf(old.end.y + 2.0))
		var shortest := INF
		for y: float in rows:
			if y < min_pos.y or y > max_pos.y or (y - ideal.y) ** 2 >= shortest: continue
			var obstacles: Array[Rect2] = []
			for old: Rect2 in hard_placed:
				if old.position.y < y + extent.y + 1.5 and old.end.y > y - 1.5:
					obstacles.append(old)
			for side: int in [-1, 1]:
				var x := ideal.x
				while x >= min_pos.x and x <= max_pos.x:
					var free := true
					for old: Rect2 in obstacles:
						if old.position.x >= x + extent.x + 1.5 or old.end.x <= x - 1.5: continue
						x = floorf(old.position.x - extent.x - 2.0) if side < 0 else ceilf(old.end.x + 2.0)
						free = false
					if free:
						var candidate := Rect2(Vector2(x, y), extent)
						var distance := candidate.position.distance_squared_to(ideal)
						if distance < shortest:
							shortest = distance
							best_rect = candidate
						break
	return best_rect

func _pill_candidates(extent: Vector2, style: String, pref: Vector2) -> Array[Vector2]:
	var ew: float = extent.x
	var eh: float = extent.y
	var half_w: float = ew * 0.5
	var half_h: float = eh * 0.5
	var out: Array[Vector2] = []
	if style == "npc":
		out = [
			Vector2(6.0, -eh - 3.0),
			Vector2(6.0, 6.0),
			Vector2(-ew - 6.0, -eh - 3.0),
			Vector2(-ew - 6.0, 6.0),
			Vector2(-half_w, -eh - 8.0),
			Vector2(-half_w, 8.0),
			Vector2(10.0, -half_h),
			Vector2(-ew - 10.0, -half_h),
			# Ring 2: medium step out when crowded near village plaza landmarks
			Vector2(-half_w, -eh - 20.0),
			Vector2(-half_w, 20.0),
			Vector2(14.0, -eh - 12.0),
			Vector2(-ew - 14.0, -eh - 12.0),
			Vector2(14.0, 14.0),
			Vector2(-ew - 14.0, 14.0),
			Vector2(22.0, -half_h),
			Vector2(-ew - 22.0, -half_h),
			# Ring 3: wider escape slots ensuring zero pill overlap in dense clusters
			Vector2(-half_w, -eh - 34.0),
			Vector2(-half_w, 34.0),
			Vector2(26.0, -eh - 24.0),
			Vector2(-ew - 26.0, -eh - 24.0),
			Vector2(26.0, 26.0),
			Vector2(-ew - 26.0, 26.0),
			Vector2(36.0, -half_h),
			Vector2(-ew - 36.0, -half_h)
		]
	elif style == "orchard":
		out = [
			pref - Vector2(half_w, half_h),
			Vector2(6.0, -eh - 3.0),
			Vector2(6.0, 6.0),
			Vector2(-ew - 6.0, -eh - 3.0),
			Vector2(-ew - 6.0, 6.0),
			Vector2(-half_w, -eh - 8.0),
			Vector2(-half_w, 8.0),
			Vector2(10.0, -half_h),
			Vector2(-ew - 10.0, -half_h),
			Vector2(-half_w, -eh - 20.0),
			Vector2(-half_w, 20.0),
			Vector2(14.0, -eh - 12.0),
			Vector2(-ew - 14.0, -eh - 12.0),
			Vector2(14.0, 14.0),
			Vector2(-ew - 14.0, 14.0),
			Vector2(22.0, -half_h),
			Vector2(-ew - 22.0, -half_h),
			Vector2(-half_w, -eh - 34.0),
			Vector2(-half_w, 34.0),
			Vector2(26.0, -eh - 24.0),
			Vector2(-ew - 26.0, -eh - 24.0),
			Vector2(26.0, 26.0),
			Vector2(-ew - 26.0, 26.0),
			Vector2(36.0, -half_h),
			Vector2(-ew - 36.0, -half_h)
		]
	elif style == "cart" or style == "festival":
		out = [
			Vector2(-half_w, -eh - 8.0),
			Vector2(-half_w, 8.0),
			Vector2(10.0, -half_h),
			Vector2(-ew - 10.0, -half_h),
			Vector2(10.0, -eh - 8.0),
			Vector2(-ew - 10.0, -eh - 8.0),
			Vector2(10.0, 8.0),
			Vector2(-ew - 10.0, 8.0),
			Vector2(-half_w, -eh - 22.0),
			Vector2(-half_w, 22.0),
			Vector2(18.0, -eh - 16.0),
			Vector2(-ew - 18.0, -eh - 16.0),
			Vector2(18.0, 18.0),
			Vector2(-ew - 18.0, 18.0),
			Vector2(26.0, -half_h),
			Vector2(-ew - 26.0, -half_h),
			Vector2(-half_w, -eh - 34.0),
			Vector2(-half_w, 34.0)
		]
	elif style == "player_tag":
		out = [
			Vector2(-half_w, -eh - 9.0),
			Vector2(-half_w, 9.0),
			Vector2(10.0, -half_h),
			Vector2(-ew - 10.0, -half_h),
			Vector2(-half_w, -eh - 22.0),
			Vector2(-half_w, 22.0),
			Vector2(12.0, -eh - 12.0),
			Vector2(-ew - 12.0, -eh - 12.0),
			Vector2(12.0, 14.0),
			Vector2(-ew - 12.0, 14.0),
			Vector2(24.0, -half_h),
			Vector2(-ew - 24.0, -half_h),
			Vector2(-half_w, -eh - 34.0),
			Vector2(-half_w, 34.0),
			Vector2(26.0, -eh - 24.0),
			Vector2(-ew - 26.0, -eh - 24.0),
			Vector2(26.0, 26.0),
			Vector2(-ew - 26.0, 26.0)
		]
	else:
		out = [
			pref - Vector2(half_w, half_h),
			Vector2(-half_w, -eh - 8.0),
			Vector2(-half_w, 8.0),
			Vector2(10.0, -half_h),
			Vector2(-ew - 10.0, -half_h),
			Vector2(10.0, -eh - 6.0),
			Vector2(-ew - 10.0, -eh - 6.0),
			Vector2(10.0, 8.0),
			Vector2(-ew - 10.0, 8.0),
			Vector2(-half_w, -eh - 22.0),
			Vector2(-half_w, 22.0),
			Vector2(18.0, -half_h),
			Vector2(-ew - 18.0, -half_h),
			Vector2(18.0, -eh - 16.0),
			Vector2(-ew - 18.0, -eh - 16.0),
			Vector2(18.0, 18.0),
			Vector2(-ew - 18.0, 18.0),
			Vector2(-half_w, -eh - 34.0),
			Vector2(-half_w, 34.0),
			Vector2(30.0, -half_h),
			Vector2(-ew - 30.0, -half_h)
		]
	return out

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
	var places_raw: Variant = _state.get("places")
	var s_idx: int = clampi(_as_int(_state.get("season"), 0), 0, 3)
	var dike_top: float = _as_float(geom.get("dike_top"), 180.0)
	var fo_raw: Variant = geom.get("farm_origin")
	var farm_origin: Vector2 = (fo_raw as Vector2) if _is_finite_vec2(fo_raw) else Vector2(24.0, 262.0)
	var bus_pos: Vector2 = _cache_bus_pos
	if _static_dirty or not is_same(_cache_geom_ref, geom) or not is_same(_cache_places_ref, places_raw) or bus_pos.x < 0.0:
		bus_pos = _resolve_bus_pos(geom)
		_cache_places_ref = places_raw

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

	var orchard_sig: int = _compute_orchard_sig()
	if orchard_sig != _cache_orchard_sig:
		_state_dirty = true

	if _state_dirty:
		_rebuild_state_cache(geom)

	return true

func _compute_orchard_sig() -> int:
	var trees_v: Variant = _state.get("fruit_trees")
	if not (trees_v is Array):
		return 0
	var trees: Array = trees_v as Array
	var wpos_raw: Variant = _state.get("player")
	var ppos: Vector2 = (wpos_raw as Vector2) if _is_finite_vec2(wpos_raw) else Vector2(60.0, 235.0)
	var h: int = trees.size() * 131 + 17
	var ready_cnt: int = 0
	var nearest_idx: int = -1
	var nearest_d2: float = INF
	for ti: int in range(trees.size()):
		var item: Variant = trees[ti]
		if not (item is Dictionary):
			continue
		var td: Dictionary = item as Dictionary
		var fr: bool = _as_bool(td.get("fruit_ready"))
		var sr: bool = _as_bool(td.get("sap_ready"))
		var bits: int = (1 if fr else 0) | (2 if sr else 0)
		h = ((h * 33) ^ ((ti + 1) * 7 + bits)) & 0x3fffffffffffffff
		if bits == 0:
			continue
		ready_cnt += 1
		var tp_raw: Variant = td.get("pos")
		if _is_finite_vec2(tp_raw):
			var tp: Vector2 = tp_raw as Vector2
			h = ((h * 33) ^ (floori(tp.x) * 19 + floori(tp.y))) & 0x3fffffffffffffff
			var d2: float = tp.distance_squared_to(ppos)
			if is_finite(d2) and (nearest_idx < 0 or d2 < nearest_d2):
				nearest_idx = ti
				nearest_d2 = d2
	h = ((h * 33) ^ (ready_cnt * 29 + nearest_idx + 1)) & 0x3fffffffffffffff
	return h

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
	_s_inner_frame = Rect2(ox - 2.5, oy - 2.5, map_w + 5.0, map_h + 5.0)
	_s_inner_bevel = Rect2(ox + 1.5, oy + 1.5, maxf(2.0, map_w - 3.0), maxf(2.0, map_h - 3.0))
	_s_neatline_dark.clear()
	_s_neatline_light.clear()
	var h_segs: int = 16
	var h_step: float = map_w / float(h_segs)
	for hi: int in range(h_segs):
		var hx: float = ox + float(hi) * h_step
		var top_seg := Rect2(hx, oy - 2.5, h_step, 2.0)
		var bot_seg := Rect2(hx, oy + map_h + 0.5, h_step, 2.0)
		if (hi % 2) == 0:
			_s_neatline_dark.append(top_seg)
			_s_neatline_light.append(bot_seg)
		else:
			_s_neatline_light.append(top_seg)
			_s_neatline_dark.append(bot_seg)
	var v_segs: int = 10
	var v_step: float = map_h / float(v_segs)
	for vi: int in range(v_segs):
		var vy: float = oy + float(vi) * v_step
		var left_seg := Rect2(ox - 2.5, vy, 2.0, v_step)
		var right_seg := Rect2(ox + map_w + 0.5, vy, 2.0, v_step)
		if (vi % 2) == 0:
			_s_neatline_dark.append(left_seg)
			_s_neatline_light.append(right_seg)
		else:
			_s_neatline_light.append(left_seg)
			_s_neatline_dark.append(right_seg)

	_s_corner_ticks = PackedVector2Array()
	_s_corner_rivets = PackedVector2Array()
	var c_in: float = 4.0
	var c_len: float = clampf(10.0 * minf(sx, sy), 7.0, 13.0)
	_append_corner_ticks(Vector2(ox + c_in, oy + c_in), Vector2(1.0, 0.0), Vector2(0.0, 1.0), c_len, Vector2(ox - 2.0, oy - 2.0))
	_append_corner_ticks(Vector2(ox + map_w - c_in, oy + c_in), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), c_len, Vector2(ox + map_w + 2.0, oy - 2.0))
	_append_corner_ticks(Vector2(ox + c_in, oy + map_h - c_in), Vector2(1.0, 0.0), Vector2(0.0, -1.0), c_len, Vector2(ox - 2.0, oy + map_h + 2.0))
	_append_corner_ticks(Vector2(ox + map_w - c_in, oy + map_h - c_in), Vector2(-1.0, 0.0), Vector2(0.0, -1.0), c_len, Vector2(ox + map_w + 2.0, oy + map_h + 2.0))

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
		if _is_valid_polygon(pts):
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
	var anchors := {}
	for record: Variant in _as_array(geom.get("landmarks")):
		if record is Dictionary and _is_finite_vec2(record.get("pos")):
			anchors[str(record.get("id",""))] = record.pos
	for court: Dictionary in StreetPainter.squares(anchors):
		var outline := StreetPainter.outline(court)
		for i: int in range(outline.size()): outline[i] = _to_map(outline[i])
		if _is_valid_polygon(outline): _s_plazas.append(outline)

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
		if _is_valid_polygon(pts):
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

	_s_compass_center = Vector2(ox + map_w - 34.0, oy + 34.0)
	_s_compass_rect = Rect2(_s_compass_center - Vector2(32.0, 32.0), Vector2(64.0, 64.0))
	_s_compass_ticks = PackedVector2Array()
	for ti: int in range(24):
		var ta: float = float(ti) * (TAU / 24.0)
		var tdir := Vector2(cos(ta), sin(ta))
		var r_in: float = 13.0 if (ti % 6) == 0 else (14.2 if (ti % 3) == 0 else 15.4)
		var r_out: float = 17.6 if (ti % 3) == 0 else 17.0
		_s_compass_ticks.append(_s_compass_center + tdir * r_in)
		_s_compass_ticks.append(_s_compass_center + tdir * r_out)
	_s_compass_minor_polys.clear()
	for m_idx: int in range(4):
		var ma: float = float(m_idx) * PI * 0.5 + PI * 0.25
		var mdir := Vector2(cos(ma), sin(ma))
		var mside := Vector2(-mdir.y, mdir.x) * 2.1
		_s_compass_minor_polys.append(PackedVector2Array([
			_s_compass_center + mdir * 10.2,
			_s_compass_center + mside,
			_s_compass_center - mdir * 1.6,
			_s_compass_center - mside
		]))
	_s_compass_polys.clear()
	_s_compass_shade_polys.clear()
	for angle_idx: int in range(4):
		var a: float = float(angle_idx) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x) * 3.0
		_s_compass_polys.append(PackedVector2Array([
			_s_compass_center + dir * 13.4,
			_s_compass_center + side,
			_s_compass_center - dir * 2.0,
			_s_compass_center - side
		]))
		_s_compass_shade_polys.append(PackedVector2Array([
			_s_compass_center + dir * 13.4,
			_s_compass_center + side,
			_s_compass_center
		]))

	# Miniature nautical scale bar in bottom-right chart margin (reserved in placed_rects).
	var sb_w: float = clampf(68.0 * sx, 56.0, 86.0)
	var sb_h: float = 26.0
	_s_scale_bar_rect = Rect2(floorf(ox + map_w - sb_w - 10.0), floorf(oy + map_h - sb_h - 8.0), ceilf(sb_w), sb_h)
	_s_scale_bar_segs.clear()
	var bar_x: float = _s_scale_bar_rect.position.x + 6.0
	var bar_y: float = _s_scale_bar_rect.end.y - 6.0
	var bar_w: float = maxf(24.0, _s_scale_bar_rect.size.x - 12.0)
	var seg_w: float = bar_w / 4.0
	for sbi: int in range(4):
		_s_scale_bar_segs.append(Rect2(bar_x + float(sbi) * seg_w, bar_y, seg_w, 3.0))
	_s_scale_bar_label_pos = Vector2(bar_x, _s_scale_bar_rect.position.y + 2.0)

func _append_corner_ticks(cp: Vector2, dx: Vector2, dy: Vector2, c_len: float, rivet: Vector2) -> void:
	_s_corner_ticks.append(cp)
	_s_corner_ticks.append(cp + dx * c_len)
	_s_corner_ticks.append(cp)
	_s_corner_ticks.append(cp + dy * c_len)
	_s_corner_ticks.append(cp + dx * (c_len * 0.55) - dy * 1.5)
	_s_corner_ticks.append(cp + dx * (c_len * 0.55) + dy * 1.5)
	_s_corner_ticks.append(cp + dy * (c_len * 0.55) - dx * 1.5)
	_s_corner_ticks.append(cp + dy * (c_len * 0.55) + dx * 1.5)
	_s_corner_rivets.append(rivet)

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

	var safe_dike: float = maxf(1.0, dike_top)
	var sampled_wx := PackedFloat32Array()
	var sampled_wy := PackedFloat32Array()
	var slen: int = samples.size()
	if slen > 1:
		var denom: float = float(slen - 1)
		var last_idx: int = -1
		var i: int = 0
		while i < slen:
			sampled_wx.append(640.0 * float(i) / denom)
			sampled_wy.append(clampf(_as_float(samples[i], fallback_wl), 0.0, safe_dike))
			last_idx = i
			i += 4
		if last_idx != slen - 1:
			sampled_wx.append(640.0)
			sampled_wy.append(clampf(_as_float(samples[slen - 1], fallback_wl), 0.0, safe_dike))
	else:
		var wy_fb: float = clampf(fallback_wl, 0.0, safe_dike)
		sampled_wx.append(0.0)
		sampled_wy.append(wy_fb)
		sampled_wx.append(640.0)
		sampled_wy.append(wy_fb)

	_t_surf_pts = PackedVector2Array()
	_t_contour_092 = PackedVector2Array()
	_t_contour_080 = PackedVector2Array()
	_t_contour_045 = PackedVector2Array()
	var px_xs := PackedFloat32Array()
	var surf_ys := PackedFloat32Array()
	var wet_ys := PackedFloat32Array()
	var dike_ys := PackedFloat32Array()
	var top_sea_ys := PackedFloat32Array()
	var sea100_ys := PackedFloat32Array()
	var sea080_ys := PackedFloat32Array()
	var sea045_ys := PackedFloat32Array()
	var dike_px: float = oy + safe_dike * sy
	var count: int = sampled_wx.size()
	for idx: int in range(count):
		var wx_px: float = ox + sampled_wx[idx] * sx
		var wy_raw: float = sampled_wy[idx]
		var sy_surf: float = oy + wy_raw * sy
		var sy_wet: float = oy + minf(safe_dike, wy_raw + 6.0) * sy
		var sy_080: float = oy + clampf(wy_raw * 0.80, 0.0, safe_dike) * sy
		var sy_045: float = oy + clampf(wy_raw * 0.45, 0.0, safe_dike) * sy
		px_xs.append(wx_px)
		surf_ys.append(sy_surf)
		wet_ys.append(sy_wet)
		dike_ys.append(dike_px)
		top_sea_ys.append(oy)
		sea100_ys.append(sy_surf)
		sea080_ys.append(sy_080)
		sea045_ys.append(sy_045)
		_t_surf_pts.append(Vector2(wx_px, sy_surf))
		_t_contour_092.append(Vector2(wx_px, oy + clampf(wy_raw * 0.92, 0.0, safe_dike) * sy))
		_t_contour_080.append(Vector2(wx_px, sy_080))
		_t_contour_045.append(Vector2(wx_px, sy_045))

	_t_wet_sand_polys = _build_ribbon_polys(px_xs, surf_ys, wet_ys)
	_t_flats_zone_polys = _build_ribbon_polys(px_xs, surf_ys, dike_ys)
	_t_sea_polys_100 = _build_ribbon_polys(px_xs, top_sea_ys, sea100_ys)
	_t_sea_polys_080 = _build_ribbon_polys(px_xs, top_sea_ys, sea080_ys)
	_t_sea_polys_045 = _build_ribbon_polys(px_xs, top_sea_ys, sea045_ys)

	_t_hazard_stripes = PackedVector2Array()
	if count >= 2:
		# Diagonal hazard stripes across exposed beach/flats zone (used during typhoon surge).
		var stripe_step: float = clampf(16.0 * sx, 12.0, 22.0)
		var sx_cur: float = ox + 6.0
		while sx_cur < ox + map_w - 6.0:
			var frac: float = clampf((sx_cur - ox) / maxf(1.0, map_w), 0.0, 1.0)
			var sample_pos: float = frac * float(count - 1)
			var si0: int = clampi(int(floorf(sample_pos)), 0, count - 1)
			var si1: int = clampi(si0 + 1, 0, count - 1)
			var s_y: float = lerpf(_t_surf_pts[si0].y, _t_surf_pts[si1].y, sample_pos - float(si0))
			if dike_px - s_y > 4.0:
				var dx_h: float = minf(12.0 * sx, dike_px - s_y)
				var x_end: float = minf(ox + map_w - 2.0, sx_cur + dx_h)
				_t_hazard_stripes.append(Vector2(sx_cur, s_y + 1.5))
				_t_hazard_stripes.append(Vector2(x_end, minf(dike_px - 1.5, s_y + (x_end - sx_cur) + 1.5)))
			sx_cur += stripe_step

	_t_shore_hachures = PackedVector2Array()
	if count >= 3:
		var h_idx: int = 1
		while h_idx + 1 < count:
			var p_a: Vector2 = _t_surf_pts[h_idx]
			var p_b: Vector2 = _t_surf_pts[h_idx + 1]
			var seg_mid: Vector2 = p_a.lerp(p_b, 0.5)
			var h_off_a: float = clampf(3.2 * sy, 2.2, 4.5)
			var h_off_b: float = clampf(6.6 * sy, 4.4, 8.5)
			if p_a.y - h_off_a > oy + 2.0:
				_t_shore_hachures.append(p_a - Vector2(0.0, h_off_a))
				_t_shore_hachures.append(p_b - Vector2(0.0, h_off_a))
			if (h_idx % 4) == 1 and seg_mid.y - h_off_b > oy + 2.0:
				var half_w: float = clampf(4.0 * sx, 2.5, 5.5)
				_t_shore_hachures.append(Vector2(seg_mid.x - half_w, seg_mid.y - h_off_b))
				_t_shore_hachures.append(Vector2(seg_mid.x + half_w, seg_mid.y - h_off_b))
			h_idx += 2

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
	_c_typhoon_surge = TideNotes.surge(_state)
	var deep_exposed: bool = _as_bool(_state.get("tide_deep_exposed"))
	var flats: bool = _as_bool(_state.get("flats_walkable"))
	_c_deep_exposed = deep_exposed
	_c_flats_walkable = flats
	_hover_cache_idx = -2
	_hover_cache_valid = false

	_placed_rects_scratch.clear()
	_icon_rects_scratch.clear()
	_placed_rects_scratch.append(_s_compass_rect)
	_placed_rects_scratch.append(_s_scale_bar_rect)
	var placed_rects: Array[Rect2] = _placed_rects_scratch
	var icon_rects: Array[Rect2] = _icon_rects_scratch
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
	_c_forecast_has_spring = false
	_c_forecast_spring_tag = ""
	_c_forecast_spring_pos = Vector2.ZERO

	# Pre-scan orchard & festival/cart status once so brief strip and legend reflect active highlights.
	var festival_name: String = _festival_name_today()
	var cart_today: bool = _as_bool(_state.get("cart_today"))
	var has_ready_orchard: bool = false
	for raw_ft: Variant in _as_array(_state.get("fruit_trees")):
		if not (raw_ft is Dictionary):
			continue
		var ftd: Dictionary = raw_ft as Dictionary
		if (_as_bool(ftd.get("fruit_ready")) or _as_bool(ftd.get("sap_ready"))) and _is_finite_vec2(ftd.get("pos")):
			var ftp: Vector2 = ftd.get("pos") as Vector2
			if ftp.x >= 0.0 and ftp.x <= 640.0 and ftp.y >= 0.0 and ftp.y <= 360.0:
				has_ready_orchard = true
				break

	# Legend bar (bottom-left)
	_c_leg_box = Rect2()
	var leg_defs: Array[Dictionary] = [
		{"dot": Color("c84539"), "shape": "player", "text": "自己"},
		{"dot": Color("47b8c9"), "shape": "npc", "text": "乡邻"},
		{"dot": Color("56c5df"), "shape": "fish", "text": "渔点"}
	]
	if has_ready_orchard:
		leg_defs.append({"dot": Color("4c8f40"), "shape": "orchard", "text": "果树"})
	leg_defs.append({"dot": Color("2d628c"), "shape": "roof", "text": "地标" if _c_scene == "overworld" else "仅室外可寻路"})

	if _font != null:
		var font_h: float = ceilf(_font.get_height(12))
		var clk: String = str(_state.get("clock", ""))
		var wth: String = _weather_label()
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
		elif flats and TideNotes.rising(_state):
			parts.append("只走近岸" if TideNotes.early_rise(_state) else "留意回程")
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
		if not festival_name.is_empty():
			parts.append("★今日%s" % festival_name)
		if cart_today:
			parts.append("货郎摊到访")
		if _state.has("ecology_percent") or _state.has("ecology"):
			var eco_pct: int = _as_int(_state.get("ecology_percent"), roundi(clampf(_as_float(_state.get("ecology"), 0.72), 0.0, 1.0) * 100.0))
			var eco_grade: String = str(_state.get("ecology_grade", ""))
			parts.append("生态 %d%%%s" % [eco_pct, ("(" + eco_grade + ")") if not eco_grade.is_empty() else ""])
		_c_brief_text = " · ".join(parts)
		if not _c_brief_text.is_empty():
			var raw_bext: Vector2 = _font.get_string_size(_c_brief_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(10.0, 4.0)
			var bext := Vector2(minf(raw_bext.x, hud_max_w), maxf(raw_bext.y, font_h + 4.0))
			_c_brief_max_w = maxf(20.0, bext.x - 10.0)
			_c_brief_rect = Rect2(Vector2(ox + 12.0, oy + 5.0).floor(), bext)
			placed_rects.append(_c_brief_rect)

		# Per-day 3-day tide forecast nautical tide-card with sparklines & golden spring-tide star badge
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
				var low_h: float = clampf(_as_float(fd.get("low_height"), 0.22), 0.02, 0.45)
				var prefix: String = DAY_TAGS[fi] if fi < DAY_TAGS.size() else ("+%d日" % fi)
				var ctext: String = "%s %s%s" % [prefix, ttxt, " 已过" if TideNotes.elapsed(fd, _state) else ""]
				var csz: Vector2 = _font.get_string_size(ctext, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil()
				chip_specs.append({
					"text": ctext,
					"text_w": csz.x,
					"low_height": low_h,
					"is_spring": is_sp
				})
			if not chip_specs.is_empty():
				_c_forecast_has_spring = any_spring
				var fy: float = (_c_brief_rect.end.y + 2.0) if not _c_brief_text.is_empty() else (oy + 10.0)
				_c_forecast_label = "低潮"
				var lbl_w: float = ceilf(_font.get_string_size(_c_forecast_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
				var chip_h: float = font_h + 3.0
				var box_h: float = chip_h + 7.0
				var cur_x: float = ox + 12.0 + 9.0
				_c_forecast_label_pos = Vector2(cur_x, fy + 4.5 + _font.get_ascent(12))
				cur_x += lbl_w + 6.0
				var limit_x: float = ox + 12.0 + hud_max_w - 6.0
				var spark_w: float = 20.0
				var spark_h: float = clampf(chip_h - 5.0, 8.0, 12.0)
				for ci: int in range(chip_specs.size()):
					var cs: Dictionary = chip_specs[ci]
					var is_sp_chip: bool = _as_bool(cs.get("is_spring"))
					var text_x_off: float = 15.0 if is_sp_chip else 5.0
					var text_w: float = _as_float(cs.get("text_w"), 0.0)
					var cw: float = text_x_off + text_w + 4.0 + spark_w + 4.0
					if cur_x + cw > limit_x and ci > 0:
						break
					var crect := Rect2(floorf(cur_x), floorf(fy + 3.5), cw, chip_h)
					var srect := Rect2(floorf(crect.position.x + text_x_off + text_w + 4.0), floorf(crect.position.y + (chip_h - spark_h) * 0.5), spark_w, spark_h)
					var low_h_val: float = _as_float(cs.get("low_height"), 0.22)
					var depth_t: float = clampf((0.45 - low_h_val) / 0.43, 0.0, 1.0)
					var spark_pts := PackedVector2Array()
					var spark_trough: Vector2 = Vector2.ZERO
					for si: int in range(7):
						var u: float = float(si) / 6.0
						var dip: float = sin(u * PI)
						var sx_pt: float = srect.position.x + 1.0 + u * (srect.size.x - 2.0)
						var sy_pt: float = srect.position.y + 1.5 + dip * (srect.size.y - 3.0) * (0.34 + 0.66 * depth_t)
						var spt := Vector2(sx_pt, sy_pt)
						spark_pts.append(spt)
						if si == 3:
							spark_trough = spt
					var star_poly := PackedVector2Array()
					if is_sp_chip:
						var star_c := Vector2(crect.position.x + 7.5, crect.position.y + chip_h * 0.5)
						star_poly = _build_star_poly(star_c, 4.3, 1.9)
					_c_forecast_chips.append({
						"rect": crect,
						"text": str(cs["text"]),
						"text_x_off": text_x_off,
						"is_spring": is_sp_chip,
						"fill": Color("fae0a2") if is_sp_chip else Color(0.93, 0.87, 0.73, 0.90),
						"border": Color("b45824") if is_sp_chip else Color(0.51, 0.28, 0.17, 0.45),
						"ink": Color("7d3110") if is_sp_chip else Color("512e1c"),
						"spark_rect": srect,
						"spark_pts": spark_pts,
						"spark_trough": spark_trough,
						"star_poly": star_poly
					})
					cur_x += cw + 4.0
				if any_spring:
					var stag: String = "★大潮"
					var sw: float = ceilf(_font.get_string_size(stag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
					if cur_x + sw + 2.0 <= limit_x:
						_c_forecast_spring_tag = stag
						_c_forecast_spring_pos = Vector2(cur_x + 2.0, fy + 4.5 + _font.get_ascent(12))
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
		var max_leg_w: float = maxf(60.0, _s_scale_bar_rect.position.x - (ox + 8.0) - 8.0)
		_c_leg_box = Rect2(
			Vector2(ox + 8.0, oy + map_h - leg_h - 10.0).floor(),
			Vector2(minf(ceilf(leg_w) + 6.0, max_leg_w), ceilf(leg_h) + 6.0)
		)
		placed_rects.append(_c_leg_box)

		# Tide-zone risk/walkability badge anchored near the exposed northern beach/seawall edge.
		_c_zone_badge_text = ""
		_c_zone_badge_rect = Rect2()
		if _c_typhoon_surge:
			_c_zone_badge_text = "⚠ 滩涂禁行"
			_c_zone_badge_fill = Color(0.99, 0.89, 0.84, 0.94)
			_c_zone_badge_border = Color("a63c24")
			_c_zone_badge_ink = Color("7d2816")
		elif flats and TideNotes.rising(_state):
			_c_zone_badge_text = "初涨 · 只走近岸" if TideNotes.early_rise(_state) else "涨潮中 · 往岸边走"
			_c_zone_badge_fill = Color("ffedbf")
			_c_zone_badge_border = Color("a63c24")
			_c_zone_badge_ink = Color("7d2816")
		elif deep_exposed:
			_c_zone_badge_text = "★ 深滩露底"
			_c_zone_badge_fill = Color(0.88, 0.96, 0.94, 0.92)
			_c_zone_badge_border = Color("2a6f78")
			_c_zone_badge_ink = Color("1f4f58")
		elif flats:
			_c_zone_badge_text = "浅滩可赶海"
			_c_zone_badge_fill = Color(0.97, 0.94, 0.82, 0.92)
			_c_zone_badge_border = Color("8c6228")
			_c_zone_badge_ink = Color("512e1c")
		if not _c_zone_badge_text.is_empty():
			var zb_ext: Vector2 = _font.get_string_size(_c_zone_badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(10.0, 4.0)
			var zb_y: float = maxf(oy + 12.0, _s_dike_y - zb_ext.y - 6.0)
			var zb_anchor := Vector2(ox + _map_rect.size.x * 0.56, zb_y)
			var zb_cands: Array[Vector2] = [
				Vector2(-zb_ext.x * 0.5, 0.0),
				Vector2(-zb_ext.x - 16.0, 0.0),
				Vector2(16.0, 0.0),
				Vector2(-zb_ext.x * 0.5, -zb_ext.y - 6.0)
			]
			_c_zone_badge_rect = _pick_badge_rect(zb_ext, zb_anchor, zb_cands, placed_rects)
			placed_rects.append(_c_zone_badge_rect)

	_c_hud_rects = [_s_compass_rect, _s_scale_bar_rect]
	if _c_brief_rect.size.x > 0.0:
		_c_hud_rects.append(_c_brief_rect)
	if _c_forecast_box.size.x > 0.0:
		_c_hud_rects.append(_c_forecast_box)
	if _c_leg_box.size.x > 0.0:
		_c_hud_rects.append(_c_leg_box)
	if _c_zone_badge_rect.size.x > 0.0:
		_c_hud_rects.append(_c_zone_badge_rect)

	# Farm, greenhouse & machine ready status (scanned once per set_state, never on hover)
	_c_any_crop_ready = false
	for ft: Variant in _as_array(_state.get("farm")):
		if ft is Dictionary and _as_bool((ft as Dictionary).get("ready")):
			_c_any_crop_ready = true
			break
	var has_gh: bool = _as_bool(_state.get("has_greenhouse"))
	_c_any_gh_crop_ready = false
	if has_gh:
		for gft: Variant in _as_array(_state.get("greenhouse_farm")):
			if gft is Dictionary and _as_bool((gft as Dictionary).get("ready")):
				_c_any_gh_crop_ready = true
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
	var museum_info: Dictionary = _as_dict(_state.get("museum"))
	var museum_total: int = _as_int(museum_info.get("total_count"), 0)
	var museum_goal: int = _as_int(museum_info.get("artifact_total"), 0) + _as_int(museum_info.get("mineral_total"), 0)
	var has_bus: bool = _as_bool(_state.get("has_bus"))
	var has_boat: bool = _as_bool(_state.get("has_boat"))
	var minecart_unlocked: bool = _as_bool(community.get("minecart_unlocked"))
	var quarry_unlocked: bool = _as_bool(community.get("quarry_unlocked"))
	var pond_ready: bool = _as_bool(community.get("pond_ready"))
	var pond_fish_name: String = str(community.get("pond_fish_name", ""))

	for base: Variant in _as_array(geom.get("building_bases")):
		if not base is Dictionary or not COURT_INK.has(base.get("id")) or not _is_finite_vec2(base.get("pos")): continue
		var center := _to_map(base.pos+Vector2(0,-7))
		_c_icon_draws.append({"type":"house","pos":center,"kind":base.id})
		icon_rects.append(Rect2(center-Vector2(6,5),Vector2(12,9)))

	# Build landmark pin specifications
	var pins: Array[Dictionary] = [
		{"key": "home", "label": "外婆小屋", "pref": Vector2(0.0, -15.0)},
		{"key": "shipping", "label": "出货箱", "pref": Vector2(0.0, 15.0)},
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
		{"key": "carpenter", "label": "木工棚", "pref": Vector2(0.0, 16.0)},
		{"key": "joja", "label": "潮贸", "pref": Vector2(0.0, 18.0)},
		{"key": "mine", "label": "潮窟", "pref": Vector2(-6.0, -15.0)},
		{"key": "bus", "label": "荒滩车", "pref": Vector2(-14.0, 18.0)}
	]
	if _as_bool(_state.get("festival_claimed")) and festival_name in ["灯会","水母夜"]:
		pins.append({"key":"dike_sit","label":"堤上座位","pref":Vector2(12.,-19.)})
	if has_gh:
		pins.append({"key": "greenhouse", "label": "暖棚", "pref": Vector2(18.0, -12.0)})
	if minecart_unlocked:
		pins.append({"key": "minecart", "label": "矿车", "pref": Vector2(-12.0, -14.0)})
	if quarry_unlocked:
		pins.append({"key": "quarry", "label": "采石场", "pref": Vector2(0.0, 15.0)})

	# Pass 1 of state-layout: collect all icons & targets, seeding icon rects into icon_rects.
	var pending_pills: Array[Dictionary] = []

	for spec: Dictionary in pins:
		var k: String = str(spec["key"])
		if not _c_places.has(k):
			continue
		var wpos: Vector2 = _c_places[k] as Vector2
		var mp: Vector2 = _to_map(wpos)
		var label: String = str(spec["label"])
		var hint: String = ""
		var is_hl: bool = false
		if k == "home":
			if _c_any_crop_ready and _c_any_machine_ready:
				hint = "农获/成品就绪"
				is_hl = true
			elif _c_any_crop_ready:
				hint = "农获待收"
				is_hl = true
			elif _c_any_machine_ready:
				hint = "加工成品就绪"
				is_hl = true
		elif k == "dike_sit":
			hint = ("看河灯" if festival_name=="灯会" else "看水母") + " · 18:00 后按 E 坐下"
			is_hl = true
		elif k == "shipping":
			var packed := _as_int(_state.get("shipping_count"))
			hint = "Tab 选手持物 · 到箱边按 E · 次日结账"
			if packed > 0:
				hint = "已存 %d 件 · 次日结账" % packed
				is_hl = true
		elif k == "greenhouse" and _c_any_gh_crop_ready:
			hint = "暖棚农获待收"
			is_hl = true
		elif k == "pond":
			if pond_ready:
				hint = ("%s · 鱼籽就绪" % pond_fish_name) if not pond_fish_name.is_empty() else "鱼籽就绪"
				is_hl = true
			elif not pond_fish_name.is_empty():
				hint = "养殖：%s" % pond_fish_name
		elif k == "dock":
			if _c_typhoon_surge:
				hint = "台风禁滩"
			elif has_boat:
				hint = "已备小船 · 可出海"
		elif k == "museum" and museum_goal > 0 and museum_total > 0:
			hint = "已藏 %d/%d" % [museum_total, museum_goal]
		elif k == "bus":
			hint = "已通车 · 可往荒滩" if has_bus else "尚未通车"
		var lm_id: String = "landmark:" + k
		_targets.append({
			"id": lm_id,
			"key": k,
			"map_pos": mp,
			"world_pos": wpos,
			"label": label,
			"kind": "landmark",
			"pill_rect": Rect2(),
			"hint": hint,
			"highlight": is_hl,
			"tab_tier": 0 if k=="dike_sit" else 4
		})
		var icon_entry: Dictionary = {
			"type": "roof",
			"pos": mp,
			"kind": k,
			"pond_ready": (k == "pond" and pond_ready),
			"gh_ready": (k == "greenhouse" and _c_any_gh_crop_ready)
		}
		if k == "quarry":
			icon_entry["q_outer"] = PackedVector2Array([
				mp + Vector2(-5.5, 3.5), mp + Vector2(-3.0, -4.0),
				mp + Vector2(2.5, -4.5), mp + Vector2(5.5, 3.5)
			])
			icon_entry["q_inner"] = PackedVector2Array([
				mp + Vector2(-3.8, 2.5), mp + Vector2(-2.0, -2.5),
				mp + Vector2(1.8, -3.0), mp + Vector2(3.8, 2.5)
			])
		_c_icon_draws.append(icon_entry)
		icon_rects.append(Rect2(mp - Vector2(7.0, 5.5), Vector2(14.0, 11.0)))
		pending_pills.append({
			"target_id": lm_id,
			"pos": mp,
			"label": label,
			"pref": spec["pref"] as Vector2,
			"style": "landmark"
		})

	# Village Quest Board (icon-only navigable landmark so central square stays uncluttered)
	if _c_places.has("board") and _is_finite_vec2(_c_places["board"]):
		var bwpos: Vector2 = _c_places["board"] as Vector2
		var bmp: Vector2 = _to_map(bwpos)
		_targets.append({
			"id": "landmark:board",
			"key": "board",
			"map_pos": bmp,
			"world_pos": bwpos,
			"label": "告示板",
			"kind": "landmark",
			"pill_rect": Rect2(),
			"hint": "村中委托 · 接取/交付",
			"highlight": false,
			"tab_tier": 4
		})
		_c_icon_draws.append({"type": "roof", "pos": bmp, "kind": "board", "pond_ready": false, "gh_ready": false})
		icon_rects.append(Rect2(bmp - Vector2(6.0, 5.5), Vector2(12.0, 11.0)))

	# Active festival stall (only shown on the 12 annual festival days)
	if not festival_name.is_empty() and _c_places.has("festival") and _is_finite_vec2(_c_places["festival"]):
		var fwpos: Vector2 = _c_places["festival"] as Vector2
		var fmp_fest: Vector2 = _to_map(fwpos)
		var fest_label: String = festival_name + "会场"
		var cur_min: float = _as_float(_state.get("minute"), 360.0)
		var fest_hint: String = "节礼已收下" if _as_bool(_state.get("festival_claimed")) else "E 领节礼" if cur_min >= 960.0 else "16:00 开场"
		var missing := _as_int(_state.get("festival_missing_slots"))
		if missing > 0: fest_hint = ("已开场" if cur_min >= 960.0 else "16:00 开场") + " · 先腾 %d 格" % missing
		_targets.append({
			"id": "landmark:festival",
			"key": "festival",
			"map_pos": fmp_fest,
			"world_pos": fwpos,
			"label": fest_label,
			"kind": "landmark",
			"pill_rect": Rect2(),
			"hint": fest_hint,
			"highlight": true,
			"tab_tier": 0
		})
		_c_icon_draws.append({"type": "roof", "pos": fmp_fest, "kind": "festival", "pond_ready": false, "gh_ready": false})
		icon_rects.append(Rect2(fmp_fest - Vector2(6.5, 6.5), Vector2(13.0, 13.0)))
		pending_pills.append({
			"target_id": "landmark:festival",
			"pos": fmp_fest,
			"label": fest_label,
			"pref": Vector2(0.0, -16.0),
			"style": "festival"
		})

	if cart_today and _c_places.has("cart") and _is_finite_vec2(_c_places["cart"]):
		var cwpos: Vector2 = _c_places["cart"] as Vector2
		var cmp: Vector2 = _to_map(cwpos)
		_targets.append({
			"id": "landmark:cart",
			"key": "cart",
			"map_pos": cmp,
			"world_pos": cwpos,
			"label": "货郎摊",
			"kind": "landmark",
			"pill_rect": Rect2(),
			"hint": "今日到访",
			"highlight": true,
			"tab_tier": 1
		})
		_c_icon_draws.append({"type": "roof", "pos": cmp, "kind": "cart", "pond_ready": false, "gh_ready": false})
		icon_rects.append(Rect2(cmp - Vector2(6.5, 6.5), Vector2(13.0, 13.0)))
		pending_pills.append({
			"target_id": "landmark:cart",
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
		_targets.append({
			"id": "fish:" + site_id,
			"key": site_id,
			"map_pos": fmp,
			"world_pos": stand_pos,
			"label": _fish_site_label(site_id),
			"kind": "fish",
			"pill_rect": Rect2(),
			"hint": _fish_site_hint(site_id),
			"highlight": false,
			"tab_tier": 5
		})
		_c_icon_draws.append({"type": "fish", "pos": fmp})
		icon_rects.append(Rect2(fmp - Vector2(5.5, 5.5), Vector2(11.0, 11.0)))

	# Player position (computed before orchard scan so nearest ready fruit tree is relative to player)
	var wpos_raw: Variant = _state.get("player")
	_c_player_world = (wpos_raw as Vector2) if _is_finite_vec2(wpos_raw) else Vector2(60.0, 235.0)
	if _c_scene != "overworld":
		var mapped_key: String = "bus" if (_c_scene == "desert" or _c_scene == "skull") else _c_scene
		if _c_places.has(mapped_key) and _is_finite_vec2(_c_places[mapped_key]):
			_c_player_world = _c_places[mapped_key] as Vector2
	_c_player_map = _to_map(_c_player_world)
	icon_rects.append(Rect2(_c_player_map - Vector2(7.5, 7.5), Vector2(15.0, 15.0)))

	# Ready fruit trees: warm orchard markers + navigable targets for EVERY ready tree, ONE pill for nearest
	var ready_trees: Array[Dictionary] = []
	var orchard_ready_items: int = 0
	var nearest_ready_i: int = -1
	var nearest_tree_d2: float = INF
	var raw_trees: Array = _as_array(_state.get("fruit_trees"))
	for ti_idx: int in range(raw_trees.size()):
		var raw_tree: Variant = raw_trees[ti_idx]
		if not (raw_tree is Dictionary):
			continue
		var td: Dictionary = raw_tree as Dictionary
		var fruit_r: bool = _as_bool(td.get("fruit_ready"))
		var sap_r: bool = _as_bool(td.get("sap_ready"))
		if not fruit_r and not sap_r:
			continue
		var tpos_raw: Variant = td.get("pos")
		if not _is_finite_vec2(tpos_raw):
			continue
		var tpos: Vector2 = tpos_raw as Vector2
		if tpos.x < 0.0 or tpos.x > 640.0 or tpos.y < 0.0 or tpos.y > 360.0:
			continue
		if fruit_r:
			orchard_ready_items += 1
		if sap_r:
			orchard_ready_items += 1
		var tmp: Vector2 = _to_map(tpos)
		var td2: float = tpos.distance_squared_to(_c_player_world)
		var r_idx: int = ready_trees.size()
		ready_trees.append({
			"orig_idx": _as_int(td.get("index"), ti_idx),
			"pos": tpos,
			"mp": tmp,
			"fruit_ready": fruit_r,
			"sap_ready": sap_r,
			"d2": td2 if is_finite(td2) else 1e30
		})
		if is_finite(td2) and (nearest_ready_i < 0 or td2 < nearest_tree_d2):
			nearest_ready_i = r_idx
			nearest_tree_d2 = td2
	var orchard_ready_trees: int = ready_trees.size()
	if orchard_ready_items > 0 and nearest_ready_i >= 0:
		for r_i: int in range(orchard_ready_trees):
			var rt: Dictionary = ready_trees[r_i]
			var is_prim: bool = (r_i == nearest_ready_i)
			var r_mp: Vector2 = rt["mp"] as Vector2
			var r_pos: Vector2 = rt["pos"] as Vector2
			var r_fr: bool = _as_bool(rt.get("fruit_ready"))
			var r_sr: bool = _as_bool(rt.get("sap_ready"))
			_c_icon_draws.append({
				"type": "orchard_tree",
				"pos": r_mp,
				"fruit_ready": r_fr,
				"sap_ready": r_sr,
				"is_primary": is_prim
			})
			icon_rects.append(Rect2(r_mp - Vector2(5.5, 5.5), Vector2(11.0, 11.0)))
			var r_kind_txt: String = "果实与树液" if (r_fr and r_sr) else ("果实" if r_fr else "树液")
			if is_prim:
				var orchard_hint: String = "%s可收 · 共%d棵%d处 · 靠近按E" % [r_kind_txt, orchard_ready_trees, orchard_ready_items]
				_targets.append({
					"id": "orchard:ready",
					"key": "orchard_ready",
					"map_pos": r_mp,
					"world_pos": r_pos,
					"label": "可收果树",
					"kind": "orchard",
					"pill_rect": Rect2(),
					"hint": orchard_hint,
					"highlight": true,
					"tab_tier": 2,
					"sort_d2": 0.0
				})
				pending_pills.append({
					"target_id": "orchard:ready",
					"pos": r_mp,
					"label": "可收果树",
					"pref": Vector2(-12.0, 14.0),
					"style": "orchard"
				})
			else:
				var orig_i: int = _as_int(rt.get("orig_idx"), r_i)
				_targets.append({
					"id": "orchard:tree:%d" % orig_i,
					"key": "orchard_tree_%d" % orig_i,
					"map_pos": r_mp,
					"world_pos": r_pos,
					"label": "可收果树",
					"kind": "orchard",
					"pill_rect": Rect2(),
					"hint": "%s可收 · 靠近按E" % r_kind_txt,
					"highlight": true,
					"tab_tier": 3,
					"sort_d2": _as_float(rt.get("d2"), 1e30)
				})
	_cache_orchard_sig = _compute_orchard_sig()

	# Live villager pins (overworld only; added after stationary/orchard pills for stable pill layout)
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
			var foot := _to_map(npos)
			var nmp := _space_for_pin(foot,icon_rects)
			var npc_name: String = str(ndict.get("name", "乡邻"))
			var npc_id: String = str(ndict.get("id", ""))
			if npc_id.is_empty():
				npc_id = "%s:%d" % [npc_name, npc_idx]
			npc_idx += 1
			var npc_role: String = str(ndict.get("role", ""))
			var npc_rel: int = _as_int(ndict.get("relation"), 0)
			var npc_hearts: int = clampi(npc_rel / 10, 0, 12) if npc_rel >= 10 else 0
			var npc_hint: String = npc_role
			if npc_hearts > 0:
				npc_hint = ("%s · ♥%d" % [npc_role, npc_hearts]) if not npc_role.is_empty() else ("♥%d" % npc_hearts)
			var npc_tid: String = "npc:" + npc_id
			_targets.append({
				"id": npc_tid,
				"key": npc_id,
				"map_pos": nmp,
				"world_pos": npos,
				"label": npc_name,
				"kind": "npc",
				"pill_rect": Rect2(),
				"hint": npc_hint,
				"highlight": false,
				"tab_tier": 6
			})
			_c_icon_draws.append({"type":"npc","pos":nmp,"anchor":foot})
			icon_rects.append(Rect2(nmp - Vector2(5.0, 5.0), Vector2(10.0, 10.0)))
			if not npc_name.is_empty():
				pending_pills.append({
					"target_id": npc_tid,
					"pos": nmp,
					"label": npc_name,
					"pref": Vector2.ZERO,
					"style": "npc"
				})

	# Order targets for intuitive keyboard Tab/arrow cycling:
	# Active events & ready fruit trees first, then West-to-East landmarks, fish spots, and villagers.
	_targets.sort_custom(_compare_targets)
	var target_index_by_id: Dictionary = {}
	for t_i: int in range(_targets.size()):
		target_index_by_id[str(_targets[t_i].get("id", ""))] = t_i

	# An icon's centre is a real click target, including the board, floats
	# and fruit trees without a printed name. Reserve it before laying out
	# any text, not just the labels of the stationary landmarks.
	for target: Dictionary in _targets:
		placed_rects.append(Rect2(target.map_pos - Vector2(4.5, 4.5), Vector2(9, 9)))

	# Pass 2 of state-layout: place all pill badges cleanly without overlapping other pills, HUD, or icons
	_c_player_tag = ""
	_c_player_tag_rect = Rect2()
	_c_player_tag_has_leader = false
	_c_player_tag_leader_b = Vector2.ZERO
	if _font != null:
		var ascent: float = _font.get_ascent(12)
		for pspec: Dictionary in pending_pills:
			var label: String = str(pspec["label"])
			var mp: Vector2 = pspec["pos"] as Vector2
			var style: String = str(pspec["style"])
			var pid: String = str(pspec.get("target_id", ""))
			var target_idx: int = _as_int(target_index_by_id.get(pid), -1)
			var sz: Vector2 = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var pad_x: float = 8.0 if (style == "npc" or style == "orchard" or style == "festival") else 6.0
			var extent: Vector2 = sz.ceil() + Vector2(pad_x, 2.0)
			var pref: Vector2 = pspec["pref"] as Vector2
			var candidates: Array[Vector2] = _pill_candidates(extent, style, pref)
			var pill: Rect2 = _pick_pill_rect(extent, mp, candidates, placed_rects, icon_rects)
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
			elif style == "festival":
				fill_col = Color("fde2d2")
				border_col = Color("b83424")
				ink_col = Color("6e1c12")
				tx_off = 4.0
			elif style == "orchard":
				fill_col = Color("fdebc6")
				border_col = Color("b85d1e")
				ink_col = Color("6e2f10")
				tx_off = 4.0
			elif style == "npc":
				fill_col = Color("dcefe0")
				border_col = Color("285356")
				ink_col = Color("285356")
				tx_off = 4.0
			var nearest_pt := Vector2(
				clampf(mp.x, pill.position.x, pill.end.x),
				clampf(mp.y, pill.position.y, pill.end.y)
			)
			var has_leader: bool = mp.distance_to(nearest_pt) > 10.0
			_c_pill_draws.append({
				"rect": pill,
				"fill": fill_col,
				"border": border_col,
				"ink": ink_col,
				"text": label,
				"text_pos": pill.position + Vector2(tx_off, 1.0 + ascent),
				"has_leader": has_leader,
				"leader_a": mp,
				"leader_b": nearest_pt
			})

		var scene_label: String = str(_state.get("scene_name", _c_scene))
		_c_player_tag = "我在这里" if _c_scene == "overworld" else ("户外：%s" % scene_label if _c_scene == "desert" else "室内：%s" % scene_label)
		var tsz: Vector2 = _font.get_string_size(_c_player_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var textent: Vector2 = tsz.ceil() + Vector2(8.0, 4.0)
		var tag_candidates: Array[Vector2] = _pill_candidates(textent, "player_tag", Vector2.ZERO)
		_c_player_tag_rect = _pick_pill_rect(textent, _c_player_map, tag_candidates, placed_rects, icon_rects)
		_c_player_tag_leader_b = Vector2(
			clampf(_c_player_map.x, _c_player_tag_rect.position.x, _c_player_tag_rect.end.x),
			clampf(_c_player_map.y, _c_player_tag_rect.position.y, _c_player_tag_rect.end.y)
		)
		_c_player_tag_has_leader = _c_player_map.distance_to(_c_player_tag_leader_b) > 10.0
		if _c_player_tag_rect.size.x > 0.0:
			_c_hud_rects.append(_c_player_tag_rect)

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

func _build_star_poly(center: Vector2, outer_r: float, inner_r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(10):
		var a: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var r: float = outer_r if (i % 2) == 0 else inner_r
		pts.append(center + Vector2(cos(a) * r, sin(a) * r))
	return pts

func _draw() -> void:
	if not _ensure_caches():
		return

	var ox: float = _map_rect.position.x
	var map_w: float = _map_rect.size.x

	# 1. Nautical parchment frame with alternating cartography neatline & seasonal meadow background.
	draw_rect(_s_outer_frame, Color("562d1a"))
	draw_rect(_s_inner_frame, Color("eabd7e"))
	for nrect: Rect2 in _s_neatline_dark:
		draw_rect(nrect, Color("6e3b24"))
	for lrect: Rect2 in _s_neatline_light:
		draw_rect(lrect, Color("f6e4bc"))
	for rivet: Vector2 in _s_corner_rivets:
		draw_circle(rivet, 1.6, Color("472415"))
		draw_circle(rivet, 0.9, Color("e6b86a"))
	draw_rect(_map_rect, _s_meadow_col)
	draw_rect(_map_rect, Color("5a3420"), false, 1.0)
	draw_rect(_s_inner_bevel, Color(1.0, 0.96, 0.84, 0.24), false, 1.0)
	for gi: int in range(_s_groves.size()):
		var crown: Vector2 = _s_groves[gi]
		Survey.pine(self,crown,_cache_season,gi)

	# 2. Beach strip, wet-sand apron, tide-zone risk/walkability cues, inland streams & bathymetric ocean.
	draw_rect(_s_sand_rect, _s_sand_col)
	if not _t_flats_zone_polys.is_empty():
		if _c_typhoon_surge:
			var surge_col := Color(0.78, 0.24, 0.16, 0.22)
			for fpoly: PackedVector2Array in _t_flats_zone_polys:
				draw_colored_polygon(fpoly, surge_col)
			if _t_hazard_stripes.size() >= 2:
				var haz_col := Color(0.68, 0.20, 0.12, 0.42)
				var hzi: int = 0
				while hzi + 1 < _t_hazard_stripes.size():
					draw_line(_t_hazard_stripes[hzi], _t_hazard_stripes[hzi + 1], haz_col, 1.2)
					hzi += 2
		elif _c_deep_exposed:
			var deep_col := Color(0.28, 0.68, 0.66, 0.15)
			for fpoly: PackedVector2Array in _t_flats_zone_polys:
				draw_colored_polygon(fpoly, deep_col)
		elif _c_flats_walkable:
			var flat_col := Color(0.86, 0.74, 0.34, 0.12)
			for fpoly: PackedVector2Array in _t_flats_zone_polys:
				draw_colored_polygon(fpoly, flat_col)
	for wpoly: PackedVector2Array in _t_wet_sand_polys:
		draw_colored_polygon(wpoly, Color(0.68, 0.55, 0.34, 0.22))
	for wi: int in range(_s_water_polys.size()):
		draw_colored_polygon(_s_water_polys[wi], Color("3c7c93"))
		draw_polyline(_s_water_strokes[wi], Color("86c6c4"), 1.5, true)

	for sp100: PackedVector2Array in _t_sea_polys_100:
		draw_colored_polygon(sp100, Color("6fbfb6"))
	for sp080: PackedVector2Array in _t_sea_polys_080:
		draw_colored_polygon(sp080, Color("388ea1"))
	for sp045: PackedVector2Array in _t_sea_polys_045:
		draw_colored_polygon(sp045, Color("225770"))
	_survey.paper(self,_map_rect)
	Survey.wash(self,_map_rect,_t_surf_pts,_s_dike_y,_c_typhoon_surge)
	# Soft bathymetric depth contour lines baked in Tier-2 cache.
	if _t_contour_092.size() >= 2:
		draw_polyline(_t_contour_092, Color(0.84, 0.96, 0.95, 0.30), 1.0)
	if _t_contour_080.size() >= 2:
		draw_polyline(_t_contour_080, Color(0.65, 0.87, 0.91, 0.38), 1.0)
	if _t_contour_045.size() >= 2:
		draw_polyline(_t_contour_045, Color(0.45, 0.72, 0.82, 0.36), 1.0)
	# Coastal wave-crest hachures baked in Tier-2 cache.
	if _t_shore_hachures.size() >= 2:
		var hach_col := Color(0.85, 0.96, 0.96, 0.34)
		var hi: int = 0
		while hi + 1 < _t_shore_hachures.size():
			draw_line(_t_shore_hachures[hi], _t_shore_hachures[hi + 1], hach_col, 1.0)
			hi += 2
	if _t_surf_pts.size() >= 2:
		draw_polyline(_t_surf_pts, Color("e3f5f1"), 2.0)
		# Gentle lightweight shoreline wave-shimmer animation (zero cache invalidation).
		if is_visible_in_tree():
			var sh_i: int = 0
			while sh_i + 1 < _t_surf_pts.size():
				var sh_phase: float = 0.5 + 0.5 * sin(_anim_time * 2.3 + float(sh_i) * 0.85)
				if sh_phase > 0.38:
					var sh_alpha: float = (sh_phase - 0.38) * 0.72
					var p0: Vector2 = _t_surf_pts[sh_i]
					var p1: Vector2 = _t_surf_pts[sh_i + 1]
					var lift: Vector2 = Vector2(0.0, -0.7 - sh_phase * 0.8)
					draw_line(p0.lerp(p1, 0.15) + lift, p0.lerp(p1, 0.85) + lift, Color(0.97, 1.0, 1.0, sh_alpha), 1.3)
				sh_i += 2
	if _c_is_spring_tide and _t_surf_pts.size() >= 4:
		var spring_col := Color(0.95, 0.78, 0.34, 0.65)
		var si: int = 0
		while si + 1 < _t_surf_pts.size():
			draw_line(_t_surf_pts[si] + Vector2(0.0, 2.5), _t_surf_pts[si + 1] + Vector2(0.0, 2.5), spring_col, 1.2)
			si += 2

	var ci: int = 0
	var wave_idx: int = 0
	var anim_vis: bool = is_visible_in_tree()
	while ci + 2 < _s_wave_chevrons.size():
		var w_glow: float = (0.5 + 0.5 * sin(_anim_time * 1.7 + float(wave_idx) * 1.1)) if anim_vis else 0.0
		var w_col: Color = Color("8ccad1").lerp(Color("c6ecf0"), w_glow * 0.45)
		draw_line(_s_wave_chevrons[ci], _s_wave_chevrons[ci + 1], w_col, 1.2)
		draw_line(_s_wave_chevrons[ci + 1], _s_wave_chevrons[ci + 2], w_col, 1.2)
		ci += 3
		wave_idx += 1

	# 3. Seawall dike line, Harbor Quay & Saloon Square plazas, farm paddock & flowers.
	draw_line(Vector2(ox, _s_dike_y), Vector2(ox + map_w, _s_dike_y), Color("8d3927") if _c_typhoon_surge else Color("6d7d74"), 3.5)
	draw_line(Vector2(ox, _s_dike_y - 1.0), Vector2(ox + map_w, _s_dike_y - 1.0), Color("f0a07a") if _c_typhoon_surge else Color("d5d3b5"), 1.0)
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
	for pm: PackedVector2Array in _s_plazas:
		draw_colored_polygon(pm,_s_plaza_col)
	for road: Dictionary in _s_roads:
		draw_polyline(road["pts"] as PackedVector2Array, road["fill"] as Color, _as_float(road.get("width"), 2.0), true)

	for pi: int in range(_s_walk_polys.size()):
		draw_colored_polygon(_s_walk_polys[pi], Color("b87b44"))
		draw_polyline(_s_walk_strokes[pi], Color("61391f"), 1.5, true)
	var pki: int = 0
	while pki + 1 < _s_pier_planks.size():
		draw_line(_s_pier_planks[pki], _s_pier_planks[pki + 1], Color("7d4d2a"), 1.0)
		pki += 2

	# Subtle nautical chart latitude/longitude gridlines & maritime corner tick marks.
	var grid_col := Color(0.28, 0.22, 0.14, 0.13)
	var gli: int = 0
	while gli + 1 < _s_grid_lines.size():
		draw_line(_s_grid_lines[gli], _s_grid_lines[gli + 1], grid_col, 1.0)
		gli += 2
	var corner_col := Color(0.36, 0.21, 0.13, 0.45)
	var cti: int = 0
	while cti + 1 < _s_corner_ticks.size():
		draw_line(_s_corner_ticks[cti], _s_corner_ticks[cti + 1], corner_col, 1.1)
		cti += 2

	# 5A. Icon pass (all roofs, pond, cart, fish spots, NPC pins, farm ready dots).
	for icon: Dictionary in _c_icon_draws:
		var itype: String = icon["type"] as String
		var mp: Vector2 = icon["pos"] as Vector2
		if itype == "house":
			_draw_court(mp, COURT_INK[icon.kind])
		elif itype == "roof":
			var rkind: String = icon["kind"] as String
			if rkind == "quarry":
				var q_out_v: Variant = icon.get("q_outer")
				var q_in_v: Variant = icon.get("q_inner")
				if q_out_v is PackedVector2Array and q_in_v is PackedVector2Array:
					draw_colored_polygon(q_out_v as PackedVector2Array, Color("544e46"))
					draw_colored_polygon(q_in_v as PackedVector2Array, Color("9c9385"))
			_draw_roof_icon(mp, rkind)
			if _as_bool(icon.get("pond_ready")):
				draw_circle(mp + Vector2(4.0, -4.0), 2.8, Color("512e1c"))
				draw_circle(mp + Vector2(4.0, -4.0), 1.8, Color("ffd95e"))
			if _as_bool(icon.get("gh_ready")):
				draw_circle(mp + Vector2(4.5, -4.0), 2.8, Color("512e1c"))
				draw_circle(mp + Vector2(4.5, -4.0), 1.8, Color("ffd95e"))
		elif itype == "fish":
			var rip: float = (0.5 + 0.5 * sin(_anim_time * 2.4 + mp.x * 0.05)) if anim_vis else 0.3
			draw_circle(mp, 5.2 + rip * 1.4, Color(0.55, 0.88, 0.96, 0.42 - rip * 0.22), false, 1.0, true)
			_float_marker(mp)
		elif itype == "npc":
			var foot: Vector2 = icon.anchor
			if foot.distance_squared_to(mp)>16.0:
				draw_line(foot,mp,Color("184352ad"),1.0)
			draw_circle(mp, 4.2, Color("1a3147"))
			draw_circle(mp, 3.0, Color("47b8c9"))
			draw_circle(mp + Vector2(-0.9, -0.9), 1.0, Color("dcf8fc"))
		elif itype == "orchard_tree":
			if _as_bool(icon.get("is_primary")):
				var opulse: float = (0.5 + 0.5 * sin(_anim_time * 3.4)) if anim_vis else 0.4
				draw_circle(mp, 6.2 + opulse * 2.2, Color(0.96, 0.68, 0.22, 0.55 - opulse * 0.30), false, 1.3, true)
			draw_circle(mp, 4.6, Color("3c2614"))
			draw_circle(mp, 3.5, Color("4c8f40"))
			draw_circle(mp + Vector2(-1.0, -1.0), 1.8, Color("7ac25c"))
			if _as_bool(icon.get("fruit_ready")):
				draw_circle(mp + Vector2(1.4, -0.8), 1.5, Color("f06c3e"))
				draw_circle(mp + Vector2(1.0, -1.2), 0.7, Color("fff3c4"))
			if _as_bool(icon.get("sap_ready")):
				draw_circle(mp + Vector2(-1.2, 1.4), 1.3, Color("ffd24c"))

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

	# 5B. Pill-label pass (drawn cleanly above all icons, with crisp 1px leaders when displaced).
	if _font != null:
		for pill: Dictionary in _c_pill_draws:
			if _as_bool(pill.get("has_leader")):
				draw_line(pill["leader_a"] as Vector2, pill["leader_b"] as Vector2, pill["border"] as Color, 1.0)
			var prect: Rect2 = pill["rect"] as Rect2
			draw_rect(Rect2(prect.position+Vector2(1,2),prect.size),Color("28364048"))
			draw_rect(prect, pill["fill"] as Color)
			draw_rect(prect, pill["border"] as Color, false, 1.0)
			draw_string(_font, pill["text_pos"] as Vector2, pill["text"] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, pill["ink"] as Color)

	# 6. Ornate 8-point nautical compass rose with radial degree ticks + HUD strips (below player & hover).
	draw_circle(_s_compass_center, 18.0, Color(0.96, 0.87, 0.66, 0.92))
	draw_circle(_s_compass_center, 18.0, Color("6e3b24"), false, 1.6)
	draw_circle(_s_compass_center, 15.2, Color(0.51, 0.28, 0.17, 0.35), false, 0.9)
	draw_circle(_s_compass_center, 12.8, Color(0.51, 0.28, 0.17, 0.42), false, 1.0)
	var tki: int = 0
	while tki + 1 < _s_compass_ticks.size():
		var is_major_tick: bool = ((tki >> 1) % 3) == 0
		draw_line(_s_compass_ticks[tki], _s_compass_ticks[tki + 1], Color(0.43, 0.23, 0.14, 0.72 if is_major_tick else 0.38), 1.1 if is_major_tick else 0.8)
		tki += 2
	for mi: int in range(_s_compass_minor_polys.size()):
		draw_colored_polygon(_s_compass_minor_polys[mi], Color("b88446"))
	for ai: int in range(_s_compass_polys.size()):
		draw_colored_polygon(_s_compass_polys[ai], Color("d44b3e") if ai == 3 else Color("985734"))
		if ai < _s_compass_shade_polys.size():
			draw_colored_polygon(_s_compass_shade_polys[ai], Color("8f2922") if ai == 3 else Color("5c301c"))
	draw_circle(_s_compass_center, 3.2, Color("5a311e"))
	draw_circle(_s_compass_center, 2.2, Color("f6d79b"))
	draw_circle(_s_compass_center, 0.9, Color("fff6d6"))
	if _font != null:
		var cardinal := ["北","东","南","西"]
		var offsets := [Vector2(-6,-20),Vector2(20,5),Vector2(-6,29),Vector2(-31,5)]
		for d: int in range(4):
			var spot: Vector2 = (_s_compass_center+offsets[d]).round()
			draw_string_outline(_font,spot,cardinal[d],HORIZONTAL_ALIGNMENT_LEFT,-1,12,2,Color("253949"))
			draw_string(_font,spot,cardinal[d],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Survey.GILT if d == 0 else Survey.VELLUM)

		var ascent: float = _font.get_ascent(12)
		if not _c_zone_badge_text.is_empty() and _c_zone_badge_rect.size.x > 0.0:
			draw_rect(_c_zone_badge_rect, _c_zone_badge_fill)
			draw_rect(_c_zone_badge_rect, _c_zone_badge_border, false, 1.2 if _c_typhoon_surge else 1.0)
			draw_string(_font, _c_zone_badge_rect.position + Vector2(5.0, 2.0 + ascent), _c_zone_badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _c_zone_badge_ink)

		if _s_scale_bar_rect.size.x > 0.0:
			draw_rect(_s_scale_bar_rect, Color(0.98, 0.93, 0.79, 0.88))
			draw_rect(_s_scale_bar_rect, Color(0.51, 0.28, 0.17, 0.50), false, 1.0)
			for sbi: int in range(_s_scale_bar_segs.size()):
				var srect: Rect2 = _s_scale_bar_segs[sbi]
				draw_rect(srect, Color("512e1c") if (sbi % 2) == 0 else Color("f6e4bc"))
				draw_rect(srect, Color("512e1c"), false, 0.8)
			draw_string(_font, _s_scale_bar_label_pos + Vector2(0.0, ascent), "海里尺", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))
		if not _c_brief_text.is_empty():
			draw_rect(_c_brief_rect, _c_brief_fill)
			draw_line(_c_brief_rect.position + Vector2(1.0, 1.5), Vector2(_c_brief_rect.end.x - 1.0, _c_brief_rect.position.y + 1.5), Color(1.0, 0.98, 0.90, 0.55), 1.0)
			draw_rect(_c_brief_rect, _c_brief_border, false, 1.2 if (_c_typhoon_surge or _c_is_spring_tide) else 1.0)
			draw_string(_font, _c_brief_rect.position + Vector2(5.0, 2.0 + ascent), _c_brief_text, HORIZONTAL_ALIGNMENT_LEFT, _c_brief_max_w, 12, _c_brief_ink)

		if _c_forecast_box.size.x > 0.0 and not _c_forecast_chips.is_empty():
			draw_rect(_c_forecast_box, Color(0.98, 0.93, 0.79, 0.94))
			draw_rect(Rect2(_c_forecast_box.position, Vector2(3.0, _c_forecast_box.size.y)), Color("c46a28") if _c_forecast_has_spring else Color("2a6f78"))
			draw_rect(_c_forecast_box, Color("512e1c"), false, 1.0)
			draw_string(_font, _c_forecast_label_pos, _c_forecast_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))
			for chip: Dictionary in _c_forecast_chips:
				var crect: Rect2 = chip["rect"] as Rect2
				var is_sp: bool = _as_bool(chip.get("is_spring"))
				var tx_off: float = _as_float(chip.get("text_x_off"), 5.0)
				draw_rect(crect, chip["fill"] as Color)
				if is_sp:
					draw_rect(Rect2(crect.position, Vector2(crect.size.x, 1.5)), Color("d98c2b"))
				draw_rect(crect, chip["border"] as Color, false, 1.2 if is_sp else 1.0)
				if is_sp:
					var star_pts: PackedVector2Array = chip["star_poly"] as PackedVector2Array
					if star_pts.size() >= 3:
						draw_colored_polygon(star_pts, Color("d47b1c"))
						var star_center := Vector2(crect.position.x + 7.5, crect.position.y + crect.size.y * 0.5)
						draw_circle(star_center, 2.0, Color("ffe577"))
				draw_string(_font, crect.position + Vector2(tx_off, 1.5 + ascent), chip["text"] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, chip["ink"] as Color)
				var srect: Rect2 = chip["spark_rect"] as Rect2
				var spts: PackedVector2Array = chip["spark_pts"] as PackedVector2Array
				if srect.size.x > 2.0 and spts.size() >= 2:
					draw_rect(srect, Color(0.86, 0.94, 0.95, 0.72) if not is_sp else Color(0.99, 0.94, 0.82, 0.85))
					draw_line(Vector2(srect.position.x + 1.0, srect.end.y - 1.5), Vector2(srect.end.x - 1.0, srect.end.y - 1.5), Color(0.76, 0.62, 0.36, 0.45), 1.0)
					draw_polyline(spts, Color("b45824") if is_sp else Color("2c7992"), 1.3, true)
					var trough_pt: Vector2 = chip["spark_trough"] as Vector2
					draw_circle(trough_pt, 1.6, Color("d46b1e") if is_sp else Color("1f5d74"))
					draw_circle(trough_pt, 0.8, Color("fff4b8") if is_sp else Color("b4edf5"))
			if not _c_forecast_spring_tag.is_empty():
				draw_string(_font, _c_forecast_spring_pos, _c_forecast_spring_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8c3e1d"))

		if _c_leg_box.size.x > 0.0:
			draw_rect(_c_leg_box, Color(0.98, 0.93, 0.79, 0.92))
			draw_line(_c_leg_box.position + Vector2(1.0, 1.5), Vector2(_c_leg_box.end.x - 1.0, _c_leg_box.position.y + 1.5), Color(1.0, 0.98, 0.90, 0.50), 1.0)
			draw_rect(_c_leg_box, Color(0.51, 0.28, 0.17, 0.55), false, 1.0)
			var lx: float = _c_leg_box.position.x + 6.0
			var lcy: float = _c_leg_box.position.y + _c_leg_box.size.y * 0.5
			var lbase: float = _c_leg_box.position.y + 3.0 + ascent
			for entry: Dictionary in _c_leg_items:
				if lx >= _c_leg_box.end.x - 14.0:
					break
				var shape: String = entry["shape"] as String
				var dot_col: Color = entry["dot"] as Color
				var ic := Vector2(lx + 4.5, lcy)
				if shape == "player":
					draw_circle(ic, 4.4, Color("fff0bb"))
					draw_circle(ic, 3.3, dot_col)
					draw_circle(ic, 1.2, Color("fff6c7"))
				elif shape == "npc":
					draw_circle(ic, 4.0, Color("1a3147"))
					draw_circle(ic, 2.8, dot_col)
					draw_circle(ic + Vector2(-0.8, -0.8), 0.9, Color("dcf8fc"))
				elif shape == "fish":
					_float_marker(ic)
				elif shape == "orchard":
					draw_circle(ic, 4.2, Color("3c2614"))
					draw_circle(ic, 3.1, dot_col)
					draw_circle(ic + Vector2(1.1, -0.6), 1.2, Color("f06c3e"))
				else:
					draw_rect(Rect2(ic - Vector2(4.5, 2.5), Vector2(9.0, 6.0)), Color("4e2e1d"))
					draw_rect(Rect2(ic - Vector2(3.5, 0.5), Vector2(7.0, 3.0)), Color("ead7b0"))
					draw_rect(Rect2(ic - Vector2(4.0, 3.0), Vector2(8.0, 2.5)), dot_col)
					draw_rect(Rect2(ic - Vector2(3.0, 3.0), Vector2(6.0, 1.0)), Color("5ea0c9"))
				lx += 13.0
				var avail_w: float = maxf(8.0, _c_leg_box.end.x - lx - 4.0)
				draw_string(_font, Vector2(lx, lbase), entry["text"] as String, HORIZONTAL_ALIGNMENT_LEFT, avail_w, 12, Color("512e1c"))
				lx += _as_float(entry.get("width"), 0.0) + 10.0

	# 7. Player marker & tag (drawn above static HUD strips so never occluded).
	draw_circle(_c_player_map, 7.0, Color("fff0bb"))
	draw_circle(_c_player_map, 5.2, Color("c84539"))
	draw_circle(_c_player_map, 2.0, Color("fff6c7"))
	if _font != null and not _c_player_tag.is_empty():
		if _c_player_tag_has_leader:
			draw_line(_c_player_map, _c_player_tag_leader_b, Color("7d241b"), 1.1)
		draw_rect(_c_player_tag_rect, Color("c84539"))
		draw_rect(_c_player_tag_rect, Color("591d17"), false, 1.0)
		draw_string(_font, _c_player_tag_rect.position + Vector2(4.0, 2.0 + _font.get_ascent(12)), _c_player_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff6c7"))

	# 8. Hover/keyboard selection overlay: cached tooltip/route math + animated preview & target ring.
	if _hover_index >= 0 and _hover_index < _targets.size():
		_ensure_hover_cache()
		var target: Dictionary = _targets[_hover_index]
		var mp: Vector2 = target["map_pos"] as Vector2
		if not is_finite(mp.x) or not is_finite(mp.y):
			return
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 5.2)
		if _hover_route_valid:
			draw_circle(_c_player_map, 9.2 + pulse * 1.4, Color(0.95, 0.74, 0.30, 0.45), false, 1.2, true)
			var march: float = fposmod(_anim_time * 1.6, 1.0)
			for si: int in range(_hover_route_steps):
				var t_dot: float = (float(si) + march) / float(_hover_route_steps)
				if t_dot <= 0.06 or t_dot >= 0.94:
					continue
				var dot_p: Vector2 = _c_player_map.lerp(mp, t_dot)
				var over_sea: bool = dot_p.y < _s_dike_y
				var rim_col: Color
				var core_col: Color
				if _hover_route_risk:
					rim_col = Color(0.54, 0.16, 0.10, 0.82)
					core_col = Color(1.0, 0.82, 0.74, 0.94)
				elif over_sea:
					rim_col = Color(0.11, 0.30, 0.42, 0.70)
					core_col = Color(0.84, 0.97, 1.0, 0.92)
				else:
					rim_col = Color(0.32, 0.18, 0.11, 0.65)
					core_col = Color(1.0, 0.94, 0.73, 0.92)
				draw_circle(dot_p, 2.3, rim_col)
				draw_circle(dot_p, 1.3, core_col)
			var tip_p: Vector2 = mp - _hover_route_dir * 10.5
			var perp: Vector2 = Vector2(-_hover_route_dir.y, _hover_route_dir.x)
			var tip_rim := Color("7d2816") if _hover_route_risk else Color("59351e")
			var tip_core := Color("ffd4c2") if _hover_route_risk else Color("fff0bb")
			draw_line(tip_p, tip_p - _hover_route_dir * 4.2 + perp * 3.0, tip_rim, 2.0)
			draw_line(tip_p, tip_p - _hover_route_dir * 4.2 - perp * 3.0, tip_rim, 2.0)
			draw_line(tip_p, tip_p - _hover_route_dir * 4.0 + perp * 2.8, tip_core, 1.1)
			draw_line(tip_p, tip_p - _hover_route_dir * 4.0 - perp * 2.8, tip_core, 1.1)
		var pill_v: Variant = target.get("pill_rect")
		if pill_v is Rect2:
			var pill_r: Rect2 = pill_v as Rect2
			if pill_r.size.x > 0.0 and pill_r.size.y > 0.0:
				draw_rect(pill_r.grow(1.0), Color("c4472c") if _hover_route_risk else Color("d89b3c"), false, 1.8)
		var ring_col := Color("c4472c") if _hover_route_risk else Color("d89b3c")
		var halo_r: float = 9.0 + pulse * 4.2
		var halo_a: float = 0.62 - pulse * 0.44
		draw_circle(mp, halo_r, Color(ring_col.r, ring_col.g, ring_col.b, halo_a), false, 1.6, true)
		draw_circle(mp, 8.6 + pulse * 0.7, ring_col, false, 2.0, true)
		draw_circle(mp, 7.2 + pulse * 0.4, Color("fff0bb"), false, 1.0, true)
		var tick_in: float = 10.2 + pulse * 0.8
		var tick_out: float = tick_in + 2.6
		draw_line(mp + Vector2(0.0, -tick_in), mp + Vector2(0.0, -tick_out), Color("fff0bb"), 1.2)
		draw_line(mp + Vector2(0.0, tick_in), mp + Vector2(0.0, tick_out), Color("fff0bb"), 1.2)
		draw_line(mp + Vector2(-tick_in, 0.0), mp + Vector2(-tick_out, 0.0), Color("fff0bb"), 1.2)
		draw_line(mp + Vector2(tick_in, 0.0), mp + Vector2(tick_out, 0.0), Color("fff0bb"), 1.2)
		if _font != null and not _hover_tt_text.is_empty() and _hover_tt_badge.size.x > 0.0:
			var sh_rect := Rect2(_hover_tt_badge.position + Vector2(2.0, 2.0), _hover_tt_badge.size)
			draw_rect(sh_rect, Color(0.18, 0.10, 0.04, 0.30))
			draw_rect(_hover_tt_badge, _hover_tt_fill)
			draw_rect(Rect2(_hover_tt_badge.position, Vector2(3.0, _hover_tt_badge.size.y)), _hover_tt_accent)
			draw_rect(_hover_tt_badge, _hover_tt_border, false, 1.2)
			draw_circle(_hover_tt_dot_pos, 2.3, _hover_tt_accent)
			draw_string(_font, _hover_tt_text_pos, _hover_tt_text, HORIZONTAL_ALIGNMENT_LEFT, _hover_tt_max_w, 12, _hover_tt_ink)

func _ensure_hover_cache() -> void:
	if _hover_cache_valid and _hover_cache_idx == _hover_index:
		return
	_hover_cache_idx = _hover_index
	_hover_cache_valid = true
	_hover_tt_text = ""
	_hover_tt_badge = Rect2()
	_hover_tt_max_w = -1.0
	_hover_tt_dot_pos = Vector2.ZERO
	_hover_route_valid = false
	_hover_route_risk = false
	_hover_route_dist = 0.0
	_hover_route_dir = Vector2.ZERO
	_hover_route_steps = 0
	if _hover_index < 0 or _hover_index >= _targets.size():
		return
	var target: Dictionary = _targets[_hover_index]
	var mp: Vector2 = target["map_pos"] as Vector2
	if not is_finite(mp.x) or not is_finite(mp.y):
		return
	var thint: String = str(target.get("hint", ""))
	var tkind: String = str(target.get("kind", "landmark"))
	var is_risk: bool = thint.contains("禁滩")
	_hover_route_risk = is_risk
	if _c_scene == "overworld" and is_finite(_c_player_map.x) and is_finite(_c_player_map.y):
		var dist: float = _c_player_map.distance_to(mp)
		if is_finite(dist) and dist >= 16.0:
			_hover_route_valid = true
			_hover_route_dist = dist
			_hover_route_dir = (mp - _c_player_map) / dist
			_hover_route_steps = clampi(int(dist / 9.5), 3, 24)
	if _font == null:
		return
	var tlabel: String = str(target["label"])
	var suffix: String = " · 仅室外可寻路"
	if _c_scene == "overworld":
		var wpos_t: Variant = target.get("world_pos")
		var eta_part: String = ""
		if _is_finite_vec2(wpos_t):
			var wdist: float = _c_player_world.distance_to(wpos_t as Vector2)
			if is_finite(wdist):
				if wdist < 24.0:
					eta_part = " · 就在附近"
				else:
					var pace_steps: int = maxi(1, roundi(wdist / 12.0))
					eta_part = " · 直线约 %d 步" % pace_steps
		suffix = eta_part + (" · ⚠台风浪险" if is_risk else " · 点击/Enter前往")
	_hover_tt_text = tlabel + ((" (" + thint + ")") if not thint.is_empty() else "") + suffix
	var is_hl_tt: bool = _as_bool(target.get("highlight"))
	if is_risk:
		_hover_tt_fill = Color("fde8dc")
		_hover_tt_border = Color("a63c24")
		_hover_tt_ink = Color("7d2816")
		_hover_tt_accent = Color("c4472c")
	elif _c_scene != "overworld":
		_hover_tt_fill = Color("efe6d2")
		_hover_tt_border = Color("7c6248")
		_hover_tt_ink = Color("5a4430")
		_hover_tt_accent = Color("8c7056")
	elif tkind == "fish" or tkind == "npc":
		_hover_tt_fill = Color("eef7f4")
		_hover_tt_border = Color("2a6470")
		_hover_tt_ink = Color("1e444c")
		_hover_tt_accent = Color("3b8ea5")
	elif is_hl_tt or tkind == "orchard":
		_hover_tt_fill = Color("fff3c8")
		_hover_tt_border = Color("a65329")
		_hover_tt_ink = Color("512e1c")
		_hover_tt_accent = Color("d89228")
	else:
		_hover_tt_fill = Color("fff0bb")
		_hover_tt_border = Color("59351e")
		_hover_tt_ink = Color("59351e")
		_hover_tt_accent = Color("b47a32")
	var raw_ext: Vector2 = _font.get_string_size(_hover_tt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(20.0, 5.0)
	var max_badge_w: float = maxf(80.0, _map_rect.size.x - 16.0)
	var extent := Vector2(minf(raw_ext.x, max_badge_w), raw_ext.y)
	_hover_tt_max_w = maxf(24.0, extent.x - 20.0)
	var tt_offsets: Array[Vector2] = [
		Vector2(12.0, 10.0),
		Vector2(-extent.x - 12.0, 10.0),
		Vector2(12.0, -extent.y - 10.0),
		Vector2(-extent.x - 12.0, -extent.y - 10.0),
		Vector2(-extent.x * 0.5, -extent.y - 14.0),
		Vector2(-extent.x * 0.5, 14.0)
	]
	_hover_tt_badge = _pick_badge_rect(extent, mp, tt_offsets, _c_hud_rects)
	_hover_tt_dot_pos = Vector2(_hover_tt_badge.position.x + 8.5, _hover_tt_badge.position.y + _hover_tt_badge.size.y * 0.5)
	_hover_tt_text_pos = _hover_tt_badge.position + Vector2(14.0, 2.5 + _font.get_ascent(12))

func _closest_target(at: Vector2) -> int:
	if _over_key(at): return -1
	# A printed name is an explicit target. A nearby icon's enlarged hit area
	# must not steal its edge, especially in the crowded town square.
	for i: int in range(_targets.size()):
		var label_rect: Rect2 = _targets[i].get("pill_rect", Rect2())
		if label_rect.has_area() and label_rect.has_point(at):
			return i
	# Enlarged hit areas help the small pictograms. Ties favour the first
	# (landmark) on the same spot, with its visitor still selectable by name.
	var radius := clampf(16.0 * _map_scale.x, 12.0, 22.0)
	var closest := -1
	var best := INF
	for i: int in range(_targets.size()):
		var point: Vector2 = _targets[i]["map_pos"]
		var distance := point.distance_squared_to(at)
		if distance <= radius * radius and distance < best:
			best = distance
			closest = i
	return closest

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_static_dirty = true
		_tide_dirty = true
		_state_dirty = true
		_hover_cache_valid = false
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		var active_vis: bool = is_inside_tree() and is_visible_in_tree()
		set_process(active_vis)
		if active_vis:
			_anim_redraw_accum = 0.0
			queue_redraw()
	elif what == NOTIFICATION_EXIT_TREE:
		set_process(false)
	elif what == NOTIFICATION_MOUSE_EXIT:
		_mouse_inside = false
		if not _hover_from_key and _hover_index != -1:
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
		if not _map_rect.has_point(mm.position):
			if not _hover_from_key and _hover_index != -1:
				_hover_index = -1
				_hover_target_id = ""
				queue_redraw()
			return
		_hover_from_key = false
		var closest: int = _closest_target(mm.position)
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
			if _over_key(mb.position):
				accept_event()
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
				_request_route(target)
			elif _map_scale.x > 0.0 and _map_scale.y > 0.0:
				var wpos: Vector2 = ((mb.position - _map_rect.position) / _map_scale).clamp(Vector2(12.0, 12.0), Vector2(628.0, 348.0))
				accept_event()
				navigate_to.emit(wpos, "地图标点")
