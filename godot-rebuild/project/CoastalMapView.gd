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
var _last_scene_key: String = ""
var _state: Dictionary = {}
var _font: Font

const SEASON_MEADOW := [Color("88b764"), Color("78aa55"), Color("cca357"), Color("d7e5ee")]
const SEASON_MEADOW_HI := [Color("99c774"), Color("88ba64"), Color("dab569"), Color("e7f1f7")]
const SEASON_SAND := [Color("e6cf9b"), Color("e7d09c"), Color("dcc391"), Color("d6cebc")]
const SEASON_PLAZA := [Color("d2c29d"), Color("d2c29d"), Color("c8b68e"), Color("bcc6cf")]

func setup(font: Font) -> void:
	_font = font
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _current_scene_key(fallback: String = "") -> String:
	var sk := str(_state.get("scene_key", ""))
	if not sk.is_empty():
		return sk
	var s := str(_state.get("scene", ""))
	if not s.is_empty():
		return s
	return fallback

func set_state(state: Dictionary) -> void:
	_state = state
	var sk := _current_scene_key("")
	if sk != _last_scene_key:
		_last_scene_key = sk
		_hover_index = -1
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if sk == "overworld" else Control.CURSOR_ARROW
	queue_redraw()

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
		if p is Dictionary and p.has("key"):
			var pos: Variant = (p as Dictionary).get("pos")
			if _is_finite_vec2(pos):
				out[str(p["key"])] = pos
	var geom: Dictionary = _as_dict(_state.get("layout_geometry"))
	for lm: Variant in _as_array(geom.get("landmarks")):
		if lm is Dictionary and lm.has("id") and not out.has(str(lm["id"])):
			var pos: Variant = (lm as Dictionary).get("pos")
			if _is_finite_vec2(pos):
				out[str(lm["id"])] = pos
	return out

func _road_tier(road_id: String, style_fallback: String) -> String:
	match road_id:
		"main_street","sea_boardwalk","harbor_work_yard","market_approach","market_south","market_lane","civic_connector","civic_street","east_avenue","joja_front_link","boatyard_street_link","shop_front_link","saloon_front_link","hall_board_link","smith_front_link","market_museum_connector","museum_front_link","museum_door_link","joja_door_link":
			return "village"
		"farm_gate_link","western_daily_loop","home_front_link","home_door_link","greenhouse_link","coop_front_link","coop_door_link","barn_front_link","barn_door_link":
			return "farm"
		"east_mountain","mine_service_yard","minecart_service_link","quarry_link":
			return "mine"
		_:
			return "footpath" if not road_id.is_empty() else style_fallback

func _draw_roof_icon(mp: Vector2, kind: String) -> void:
	if kind == "mine":
		draw_circle(mp + Vector2(0, 1), 5.5, Color("49433d"))
		draw_circle(mp + Vector2(0, 1), 4.0, Color("6c665a"))
		draw_rect(Rect2(mp + Vector2(-2, -1), Vector2(4, 4)), Color("261d1c"))
		return
	if kind == "bus":
		draw_rect(Rect2(mp - Vector2(6, 4), Vector2(12, 7)), Color("512e1c"))
		draw_rect(Rect2(mp - Vector2(5, 3), Vector2(10, 5)), Color("e6b858"))
		draw_rect(Rect2(mp - Vector2(4, 2), Vector2(8, 2)), Color("5c9cb4"))
		return
	var rw := 10.0 if kind in ["boatyard", "hall", "museum", "saloon", "joja"] else 8.0
	var rh := 5.0
	draw_rect(Rect2(mp - Vector2(rw * 0.5 + 1.0, rh * 0.5), Vector2(rw + 2.0, rh + 3.0)), Color("4e2e1d"))
	draw_rect(Rect2(mp - Vector2(rw * 0.5, rh * 0.5 - 2.0), Vector2(rw, 4.0)), Color("ead7b0"))
	draw_rect(Rect2(mp - Vector2(rw * 0.5 + 0.5, rh * 0.5 + 0.5), Vector2(rw + 1.0, 3.0)), Color("2d628c"))
	draw_rect(Rect2(mp - Vector2(rw * 0.5 - 1.0, rh * 0.5 + 0.5), Vector2(rw - 2.0, 1.0)), Color("5ea0c9"))

func _pick_badge_rect(extent: Vector2, anchor: Vector2, offsets: Array[Vector2], placed: Array[Rect2]) -> Rect2:
	var min_pos: Vector2 = _map_rect.position + Vector2(3.0, 3.0)
	var max_pos: Vector2 = (_map_rect.end - extent - Vector2(3.0, 3.0)).max(min_pos)
	var best_rect := Rect2((anchor + offsets[0]).clamp(min_pos, max_pos).floor(), extent)
	var best_area := INF
	for off: Vector2 in offsets:
		var cand := Rect2((anchor + off).clamp(min_pos, max_pos).floor(), extent)
		var overlap := 0.0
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

func _draw() -> void:
	_targets.clear()
	if size.x <= 8.0 or size.y <= 8.0:
		return
	var aspect := 16.0 / 9.0
	var map_h := size.y - 8.0
	var map_w := minf(size.x - 8.0, map_h * aspect)
	map_h = map_w / aspect
	if map_w <= 0.0 or map_h <= 0.0:
		return
	var ox := floorf((size.x - map_w) * 0.5)
	var oy := floorf((size.y - map_h) * 0.5)
	var sx := map_w / 640.0
	var sy := map_h / 360.0
	_map_rect = Rect2(ox, oy, map_w, map_h)
	_map_scale = Vector2(sx, sy)
	var to_map := func(wpos: Vector2) -> Vector2:
		return Vector2(ox + wpos.x * sx, oy + wpos.y * sy)

	# 1. Nautical parchment frame & seasonal meadow background.
	var s_idx := clampi(_as_int(_state.get("season"), 0), 0, 3)
	draw_rect(Rect2(ox - 4, oy - 4, map_w + 8, map_h + 8), Color("6e3b24"))
	draw_rect(Rect2(ox - 2, oy - 2, map_w + 4, map_h + 4), Color("eabd7e"))
	draw_rect(Rect2(ox, oy, map_w, map_h), SEASON_MEADOW[s_idx])
	for grove: Vector2 in [Vector2(22, 224), Vector2(18, 304), Vector2(46, 214),
			Vector2(200, 294), Vector2(246, 298), Vector2(280, 316), Vector2(360, 212),
			Vector2(466, 214), Vector2(560, 226), Vector2(514, 314), Vector2(604, 248)]:
		for offset: Vector2 in [Vector2(-3, 1), Vector2(3, 2), Vector2(0, -3)]:
			var crown: Vector2 = to_map.call(grove + offset)
			draw_circle(crown, 3.8 * sx, Color("486c46"))
			draw_circle(crown - _map_scale, 2.0 * sx, SEASON_MEADOW_HI[s_idx])

	var geom: Dictionary = _as_dict(_state.get("layout_geometry"))
	var dike_top: float = _as_float(geom.get("dike_top"), 180.0)
	var samples: Array = _as_array(_state.get("waterline_samples"))
	var fallback_wl: float = _as_float(_state.get("waterline"), 130.0)

	# 2. Beach strip, inland streams, farm lily pond & multi-band bathymetric ocean.
	draw_rect(Rect2(ox, oy, map_w, dike_top * sy), SEASON_SAND[s_idx])
	for body: Variant in _as_array(geom.get("water_bodies")):
		if not body is Dictionary or _as_int((body as Dictionary).get("kind"), -1) not in [1, 2]:
			continue
		var pts := PackedVector2Array()
		for pt: Variant in _as_array((body as Dictionary).get("polygon")):
			if _is_finite_vec2(pt):
				pts.append(to_map.call(pt as Vector2))
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color("3c7c93"))
			draw_polyline(pts, Color("86c6c4"), 1.5, true)

	var make_sea_poly := func(depth_ratio: float) -> PackedVector2Array:
		var poly := PackedVector2Array()
		poly.append(Vector2(ox, oy))
		poly.append(Vector2(ox + map_w, oy))
		if samples.size() > 1:
			for i: int in range(samples.size() - 1, -1, -1):
				var wx := 640.0 * float(i) / float(samples.size() - 1)
				var sample_y := _as_float(samples[i], fallback_wl)
				var wy := clampf(sample_y * depth_ratio, 0.0, dike_top)
				poly.append(Vector2(ox + wx * sx, oy + wy * sy))
		else:
			var wy := clampf(fallback_wl * depth_ratio, 0.0, dike_top)
			poly.append(Vector2(ox + map_w, oy + wy * sy))
			poly.append(Vector2(ox, oy + wy * sy))
		return poly

	draw_colored_polygon(make_sea_poly.call(1.0), Color("62a9b5"))
	draw_colored_polygon(make_sea_poly.call(0.80), Color("448ba3"))
	draw_colored_polygon(make_sea_poly.call(0.45), Color("2f6e88"))
	# Surf foam contour line & gentle nautical sea wave chevrons.
	var surf_pts := PackedVector2Array()
	if samples.size() > 1:
		for i: int in range(0, samples.size(), 4):
			var wx := 640.0 * float(i) / float(samples.size() - 1)
			var wy := clampf(_as_float(samples[i], fallback_wl), 0.0, dike_top)
			surf_pts.append(Vector2(ox + wx * sx, oy + wy * sy))
	else:
		var sy_wl := oy + clampf(fallback_wl, 0.0, dike_top) * sy
		surf_pts.append(Vector2(ox, sy_wl))
		surf_pts.append(Vector2(ox + map_w, sy_wl))
	if surf_pts.size() >= 2:
		draw_polyline(surf_pts, Color("e3f5f1"), 2.0)
	for wi: int in range(9):
		var wxp := ox + (52.0 + float(wi) * 64.0) * sx
		var wyp := oy + (26.0 + float((wi * 19) % 44)) * sy
		draw_line(Vector2(wxp - 5.0, wyp), Vector2(wxp, wyp - 2.0), Color("8ccad1"), 1.2)
		draw_line(Vector2(wxp, wyp - 2.0), Vector2(wxp + 5.0, wyp), Color("8ccad1"), 1.2)

	# 3. Seawall dike line, Harbor Quay & Saloon Square plazas, farm paddock & pond oval.
	draw_line(Vector2(ox, oy + dike_top * sy), Vector2(ox + map_w, oy + dike_top * sy), Color("6d7d74"), 3.5)
	draw_line(Vector2(ox, oy + dike_top * sy - 1.0), Vector2(ox + map_w, oy + dike_top * sy - 1.0), Color("d5d3b5"), 1.0)
	for plaza: Rect2 in [Rect2(104, 214, 42, 36), Rect2(242, 252, 56, 36)]:
		var pm := Rect2(ox + plaza.position.x * sx, oy + plaza.position.y * sy, plaza.size.x * sx, plaza.size.y * sy)
		draw_rect(pm, SEASON_PLAZA[s_idx])
		draw_rect(pm, Color("8d7a58"), false, 1.5)
	var pad := Rect2(ox + 24.0 * sx, oy + 262.0 * sy, 64.0 * sx, 48.0 * sy)
	draw_rect(pad, Color("7b5230"), false, 1.5)

	for row: int in range(268, 308, 6):
		draw_line(to_map.call(Vector2(28, row)), to_map.call(Vector2(84, row)), Color("976e46"), 1.2)
	for bed: Vector2 in [Vector2(272, 224), Vector2(346, 252), Vector2(394, 252), Vector2(158, 234)]:
		for flower: int in range(5):
			var petal: Vector2 = to_map.call(bed + Vector2(flower * 2 - 4, (flower % 2) * 2))
			draw_circle(petal, 1.4 * sx, Color("f2beb1") if flower % 2 else Color("fae7ac"))

	# 4. 4-tier coastal road network + outbound highway + planked piers.
	var road_list: Array = _as_array(geom.get("roads")).duplicate()
	road_list.append({"id": "bus_outbound", "points": [Vector2(612, 286), Vector2(640, 286)], "width": 7.0})
	for road: Variant in road_list:
		if not road is Dictionary: continue
		var rdict := road as Dictionary
		var pts: Array = _as_array(rdict.get("points"))
		if pts.size() < 2: continue
		var tier := _road_tier(str(rdict.get("id", "")), str(rdict.get("style", "village")))
		var rw := maxf(2.0, _as_float(rdict.get("width"), 6.0) * sx * 0.72)
		var col := Color("e2d3b3") if tier == "village" else Color("d1b480") if tier == "farm" else Color("bab29d") if tier == "mine" else Color("d6c9a9")
		var rim := Color("7e6343") if tier == "village" else Color("8a6a44")
		for i: int in range(pts.size() - 1):
			if _is_finite_vec2(pts[i]) and _is_finite_vec2(pts[i + 1]):
				draw_line(to_map.call(pts[i] as Vector2), to_map.call(pts[i + 1] as Vector2), rim, rw + 1.6)
				draw_line(to_map.call(pts[i] as Vector2), to_map.call(pts[i + 1] as Vector2), col, rw)

	for surf: Variant in _as_array(geom.get("walk_surfaces")):
		if not surf is Dictionary: continue
		var pts := PackedVector2Array()
		var min_y := INF
		var max_y := -INF
		var avg_x := 0.0
		for pt: Variant in _as_array((surf as Dictionary).get("polygon")):
			if _is_finite_vec2(pt):
				var mpt: Vector2 = to_map.call(pt as Vector2)
				pts.append(mpt)
				min_y = minf(min_y, mpt.y)
				max_y = maxf(max_y, mpt.y)
				avg_x += mpt.x
		if pts.size() >= 3:
			avg_x /= float(pts.size())
			draw_colored_polygon(pts, Color("b87b44"))
			draw_polyline(pts, Color("61391f"), 1.5, true)
			var py := min_y + 3.0
			while py < max_y - 2.0:
				draw_line(Vector2(avg_x - 3.5, py), Vector2(avg_x + 3.5, py), Color("7d4d2a"), 1.0)
				py += 4.5

	# Subtle nautical chart latitude/longitude gridlines across the canvas.
	var grid_col := Color(0.28, 0.22, 0.14, 0.13)
	for gx: int in range(1, 8):
		var lx := ox + map_w * (float(gx) / 8.0)
		draw_line(Vector2(lx, oy), Vector2(lx, oy + map_h), grid_col, 1.0)
	for gy: int in range(1, 5):
		var ly := oy + map_h * (float(gy) / 5.0)
		draw_line(Vector2(ox, ly), Vector2(ox + map_w, ly), grid_col, 1.0)

	# Reserve HUD corner regions before placing dynamic pills/badges so they avoid collisions.
	var scene := _current_scene_key("overworld")
	var center := Vector2(ox + map_w - 28.0, oy + 34.0)
	var placed_rects: Array[Rect2] = [Rect2(center - Vector2(22.0, 28.0), Vector2(44.0, 50.0))]
	var brief_text := ""
	var brief_rect := Rect2()
	var forecast_text := ""
	var forecast_rect := Rect2()
	var forecast_spring := false
	var leg_items: Array = [
		{"dot": Color("c84539"), "shape": "circle", "text": "自己"},
		{"dot": Color("47b8c9"), "shape": "circle", "text": "乡邻"},
		{"dot": Color("6fd0e8"), "shape": "diamond", "text": "渔点/地标 · " + ("点击自动寻路" if scene == "overworld" else "仅室外可寻路")}
	]
	var leg_box := Rect2()
	if _font != null:
		var clk := str(_state.get("clock", ""))
		var wth := str(_state.get("weather", "晴"))
		var tname := str(_state.get("tide_phase", ""))
		if tname.is_empty():
			tname = str(_state.get("tide_name", ""))
		var flats: bool = _as_bool(_state.get("flats_walkable"))
		var parts := PackedStringArray()
		for part: String in [clk, wth, tname]:
			if not part.is_empty():
				parts.append(part)
		if flats:
			parts.append("可赶海")
		if _state.has("ecology_percent") or _state.has("ecology"):
			var eco_pct := _as_int(_state.get("ecology_percent"), roundi(clampf(_as_float(_state.get("ecology"), 0.72), 0.0, 1.0) * 100.0))
			var eco_grade := str(_state.get("ecology_grade", ""))
			parts.append("生态 %d%%%s" % [eco_pct, ("(" + eco_grade + ")") if not eco_grade.is_empty() else ""])
		brief_text = " · ".join(parts)
		if not brief_text.is_empty():
			var bext := _font.get_string_size(brief_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(8, 2)
			brief_rect = Rect2(Vector2(ox + 12.0, oy + 12.0).clamp(_map_rect.position, (_map_rect.end - bext).max(_map_rect.position)).floor(), bext)
			placed_rects.append(brief_rect)
		var forecast_arr: Array = _as_array(_state.get("tide_forecast"))
		if not forecast_arr.is_empty():
			var day_tags: Array[String] = ["今", "明", "后"]
			var fparts := PackedStringArray()
			for fi: int in range(mini(3, forecast_arr.size())):
				if not (forecast_arr[fi] is Dictionary):
					continue
				var fd := forecast_arr[fi] as Dictionary
				var ttxt := str(fd.get("time_text", ""))
				if ttxt.is_empty():
					continue
				var is_sp := _as_bool(fd.get("is_spring_tide"))
				if is_sp:
					forecast_spring = true
				var prefix: String = day_tags[fi] if fi < day_tags.size() else ("+%d日" % fi)
				fparts.append("%s %s%s" % [prefix, ttxt, "★" if is_sp else ""])
			if not fparts.is_empty():
				forecast_text = "低潮预报：" + " · ".join(fparts) + ("  (★大潮)" if forecast_spring else "")
				var fext := _font.get_string_size(forecast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(8, 2)
				var fy := (brief_rect.end.y + 4.0) if not brief_text.is_empty() else (oy + 12.0)
				forecast_rect = Rect2(Vector2(ox + 12.0, fy).clamp(_map_rect.position, (_map_rect.end - fext).max(_map_rect.position)).floor(), fext)
				placed_rects.append(forecast_rect)
		var leg_w := 8.0
		var leg_h := _font.get_height(12)
		for li: int in range(leg_items.size()):
			var entry: Dictionary = leg_items[li]
			leg_w += 12.0 + _font.get_string_size(str(entry["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if li < leg_items.size() - 1:
				leg_w += 10.0
		leg_box = Rect2(Vector2(ox + 8.0, oy + map_h - leg_h - 10.0), Vector2(ceilf(leg_w) + 4.0, ceilf(leg_h) + 6.0))
		placed_rects.append(leg_box)

	# 5. Buildings / landmarks with miniature pixel roofs + non-overlapping pill tags.
	var places := _place_lookup()
	if places.has("pond") and _is_finite_vec2(places["pond"]):
		var pp: Vector2 = to_map.call(places["pond"] as Vector2)
		draw_circle(pp, 6.0, Color("6e6759"))
		draw_circle(pp, 4.5, Color("4795a8"))
	var has_gh: bool = _as_bool(_state.get("has_greenhouse"))
	var pins: Array = [
		["home", "外婆小屋", Vector2(0, -15)],
		["coop", "鸡舍", Vector2(-18, 15)],
		["barn", "牲口棚", Vector2(18, 16)],
		["boatyard", "船坞", Vector2(0, -16)],
		["shop", "渔具铺", Vector2(0, -15)],
		["saloon", "阿珍的餐厅", Vector2(0, 18)],
		["hall", "公所", Vector2(0, -15)],
		["movie", "影院(未开)", Vector2(0, 18)],
		["museum", "标本屋", Vector2(0, 18)],
		["smith", "铁匠铺", Vector2(0, -15)],
		["joja", "潮贸", Vector2(0, 18)],
		["mine", "潮窟", Vector2(-6, -15)],
		["bus", "荒滩车", Vector2(-14, 18)],
	]
	if has_gh:
		pins.append(["greenhouse", "暖棚", Vector2(18, -12)])

	for spec: Array in pins:
		var k: String = spec[0]
		if not places.has(k): continue
		var mp: Vector2 = to_map.call(places[k] as Vector2)
		var label: String = spec[1]
		_targets.append({"map_pos": mp, "world_pos": places[k], "label": label, "kind": "landmark"})
		_draw_roof_icon(mp, k)
		if _font != null:
			var sz := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var extent := sz.ceil() + Vector2(6, 2)
			var pref: Vector2 = spec[2] as Vector2
			var candidates: Array[Vector2] = [
				pref - Vector2(extent.x * 0.5, extent.y * 0.5),
				Vector2(-extent.x * 0.5, -extent.y - 8.0),
				Vector2(-extent.x * 0.5, 8.0),
				Vector2(10.0, -extent.y * 0.5),
				Vector2(-extent.x - 10.0, -extent.y * 0.5)
			]
			var pill := _pick_badge_rect(extent, mp, candidates, placed_rects)
			placed_rects.append(pill)
			draw_rect(pill, Color(0.98, 0.92, 0.78, 0.92))
			draw_rect(pill, Color(0.51, 0.28, 0.17, 0.72), false, 1.0)
			draw_string(_font, pill.position + Vector2(3, 1 + _font.get_ascent(12)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

	if _as_bool(_state.get("cart_today")) and places.has("cart") and _is_finite_vec2(places["cart"]):
		var cmp: Vector2 = to_map.call(places["cart"] as Vector2)
		_targets.append({"map_pos": cmp, "world_pos": places["cart"], "label": "货郎摊", "kind": "landmark"})
		draw_circle(cmp, 5.5, Color("b8442a"))
		draw_circle(cmp, 3.0, Color("ffd966"))
		if _font != null:
			var clbl := "货郎摊"
			var cext := _font.get_string_size(clbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(6, 2)
			var cpill := _pick_badge_rect(cext, cmp, [Vector2(-cext.x * 0.5, -cext.y - 8.0), Vector2(-cext.x * 0.5, 8.0), Vector2(10.0, -cext.y * 0.5)], placed_rects)
			placed_rects.append(cpill)
			draw_rect(cpill, Color(0.99, 0.91, 0.72, 0.94))
			draw_rect(cpill, Color("b8442a"), false, 1.0)
			draw_string(_font, cpill.position + Vector2(3, 1 + _font.get_ascent(12)), clbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

	var any_crop_ready := false
	for ft: Variant in _as_array(_state.get("farm")):
		if ft is Dictionary and _as_bool((ft as Dictionary).get("ready")):
			any_crop_ready = true
			break
	var any_machine_ready := false
	for m: Variant in _as_array(_state.get("machines")):
		if m is Dictionary and _as_bool((m as Dictionary).get("ready")):
			any_machine_ready = true
			break
	if places.has("home") and _is_finite_vec2(places["home"]):
		var hp: Vector2 = to_map.call(places["home"] as Vector2)
		if any_crop_ready:
			var fdot := hp + Vector2(-12.0, 14.0)
			draw_circle(fdot, 4.0, Color("512e1c"))
			draw_circle(fdot, 2.8, Color("ffd95e"))
		if any_machine_ready:
			var mdot := hp + Vector2(12.0, 14.0)
			draw_circle(mdot, 4.0, Color("512e1c"))
			draw_circle(mdot, 2.8, Color("7ce06c"))

	for site: Variant in _as_array(geom.get("fish_sites")):
		if not site is Dictionary: continue
		var sdict := site as Dictionary
		var site_id := str(sdict.get("id", ""))
		if _as_int(sdict.get("scene"), 0) != 0 or site_id == "fish_mine":
			continue
		var stand_raw: Variant = sdict.get("standing", sdict.get("cast"))
		var cast_raw: Variant = sdict.get("cast", stand_raw)
		if not _is_finite_vec2(stand_raw) or not _is_finite_vec2(cast_raw):
			continue
		var stand_pos: Vector2 = stand_raw as Vector2
		var draw_wpos: Vector2 = cast_raw as Vector2
		var mp: Vector2 = to_map.call(draw_wpos)
		draw_circle(mp, 4.2, Color("245b78"))
		draw_circle(mp, 2.6, Color("6fd0e8"))
		draw_circle(mp, 1.0, Color("eef9ff"))
		_targets.append({"map_pos": mp, "world_pos": stand_pos, "label": _fish_site_label(site_id), "kind": "fish"})

	# 6. Live villager pins (coastal teal, overworld only).
	if scene == "overworld":
		for npc: Variant in _as_array(_state.get("npcs")):
			if not npc is Dictionary: continue
			var ndict := npc as Dictionary
			var npos_raw: Variant = ndict.get("pos")
			if not _is_finite_vec2(npos_raw): continue
			var npos: Vector2 = npos_raw as Vector2
			if npos.x < 0 or npos.x > 640 or npos.y < 0 or npos.y > 360: continue
			var mp: Vector2 = to_map.call(npos)
			draw_circle(mp, 4.0, Color("1a3147"))
			draw_circle(mp, 2.8, Color("47b8c9"))

			var npc_name := str(ndict.get("name", "乡邻"))
			_targets.append({"map_pos": mp, "world_pos": npos, "label": npc_name, "kind": "npc"})
			if _font != null and not npc_name.is_empty():
				var next := _font.get_string_size(npc_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(8, 2)
				var nrect := _pick_badge_rect(next, mp, [Vector2(5, -next.y - 3), Vector2(5, 5), Vector2(-next.x - 5, -next.y - 3), Vector2(-next.x * 0.5, -next.y - 8)], placed_rects)
				placed_rects.append(nrect)
				draw_rect(nrect, Color("dcefe0"))
				draw_rect(nrect, Color("285356"), false, 1.0)
				draw_string(_font, nrect.position + Vector2(4, 1 + _font.get_ascent(12)), npc_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("285356"))

	# 7. Player marker (outdoors exact coordinate; indoors/mine anchored on entrance).
	var wpos: Variant = _state.get("player")
	var p_world: Vector2 = wpos as Vector2 if _is_finite_vec2(wpos) else Vector2(60, 235)
	if scene != "overworld":
		var mapped_key := "bus" if scene in ["desert", "skull"] else scene
		if places.has(mapped_key) and _is_finite_vec2(places[mapped_key]):
			p_world = places[mapped_key] as Vector2
	var p_map: Vector2 = to_map.call(p_world)
	draw_circle(p_map, 7.0, Color("fff0bb"))
	draw_circle(p_map, 5.2, Color("c84539"))
	draw_circle(p_map, 2.0, Color("fff6c7"))
	if _font != null:
		var scene_label := str(_state.get("scene_name", scene))
		var tag := "我在这里" if scene == "overworld" else ("户外：%s" % scene_label if scene == "desert" else "室内：%s" % scene_label)
		var tsz := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var textent := tsz.ceil() + Vector2(8, 4)
		var trect := _pick_badge_rect(textent, p_map, [Vector2(-textent.x * 0.5, -textent.y - 9.0), Vector2(-textent.x * 0.5, 9.0)], placed_rects)
		draw_rect(trect, Color("c84539"))
		draw_string(_font, trect.position + Vector2(4, 1 + _font.get_ascent(12)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff6c7"))

	# 8. Ornate nautical compass rose in top-right corner of chart.
	draw_circle(center, 18.0, Color(0.96, 0.87, 0.66, 0.90))
	draw_circle(center, 18.0, Color("6e3b24"), false, 1.5)
	draw_circle(center, 14.0, Color(0.51, 0.28, 0.17, 0.45), false, 1.0)
	for angle_idx: int in range(4):
		var a := float(angle_idx) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x) * 3.0
		var poly := PackedVector2Array([center + dir * 13.0, center + side, center - dir * 2.0, center - side])
		draw_colored_polygon(poly, Color("c84539") if angle_idx == 3 else Color("81472c"))
	draw_circle(center, 3.0, Color("f6d79b"))
	if _font != null:
		draw_string(_font, center + Vector2(-6.0, -20.0), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

	if _font != null:
		if not brief_text.is_empty():
			draw_rect(brief_rect, Color(0.98, 0.93, 0.79, 0.92))
			draw_rect(brief_rect, Color("512e1c"), false, 1.0)
			draw_string(_font, brief_rect.position + Vector2(4, 1 + _font.get_ascent(12)), brief_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))
		if not forecast_text.is_empty():
			draw_rect(forecast_rect, Color(0.99, 0.94, 0.80, 0.93))
			draw_rect(forecast_rect, Color("a65329") if forecast_spring else Color("512e1c"), false, 1.2 if forecast_spring else 1.0)
			draw_string(_font, forecast_rect.position + Vector2(4, 1 + _font.get_ascent(12)), forecast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8c3e1d") if forecast_spring else Color("512e1c"))

		draw_rect(leg_box, Color(0.98, 0.93, 0.79, 0.92))
		draw_rect(leg_box, Color(0.51, 0.28, 0.17, 0.55), false, 1.0)
		var lx := leg_box.position.x + 6.0
		var lcy := leg_box.position.y + leg_box.size.y * 0.5
		var lbase := leg_box.position.y + 3.0 + _font.get_ascent(12)
		for li: int in range(leg_items.size()):
			var entry: Dictionary = leg_items[li]
			var dot_col: Color = entry["dot"] as Color
			if str(entry["shape"]) == "diamond":
				var dcenter := Vector2(lx + 4.0, lcy)
				draw_colored_polygon(PackedVector2Array([dcenter + Vector2(0, -4), dcenter + Vector2(4, 0), dcenter + Vector2(0, 4), dcenter + Vector2(-4, 0)]), Color("245b78"))
				draw_colored_polygon(PackedVector2Array([dcenter + Vector2(0, -2.5), dcenter + Vector2(2.5, 0), dcenter + Vector2(0, 2.5), dcenter + Vector2(-2.5, 0)]), dot_col)
			else:
				draw_circle(Vector2(lx + 4.0, lcy), 4.2, Color("512e1c"))
				draw_circle(Vector2(lx + 4.0, lcy), 3.0, dot_col)
			lx += 12.0
			var ltext := str(entry["text"])
			draw_string(_font, Vector2(lx, lbase), ltext, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))
			lx += _font.get_string_size(ltext, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0

	if _hover_index >= 0 and _hover_index < _targets.size():
		var target := _targets[_hover_index]
		var mp: Vector2 = target["map_pos"]
		if scene == "overworld" and is_finite(p_map.x) and is_finite(p_map.y):
			var dist := p_map.distance_to(mp)
			if dist >= 18.0:
				var steps := clampi(int(dist / 10.0), 3, 18)
				for si: int in range(1, steps):
					var dot_p := p_map.lerp(mp, float(si) / float(steps))
					draw_circle(dot_p, 2.2, Color(0.32, 0.18, 0.11, 0.55))
					draw_circle(dot_p, 1.2, Color(Color("fff0bb"), 0.85))
		draw_circle(mp, 9.0, Color("d89b3c"), false, 2.0, true)
		draw_circle(mp, 7.5, Color("fff0bb"), false, 1.0, true)
		if _font != null:
			var tooltip := str(target["label"]) + (" · 点击前往" if scene == "overworld" else " · 仅室外可寻路")
			_draw_badge(tooltip, mp + Vector2(10, 8), 12, Color("fff0bb"), Color("59351e"))

func _draw_badge(text: String, at: Vector2, font_size: int, fill: Color, ink: Color) -> void:
	var extent := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).ceil() + Vector2(8, 2)
	var min_p: Vector2 = _map_rect.position
	var max_p: Vector2 = (_map_rect.end - extent).max(min_p)
	var badge := Rect2(at.clamp(min_p, max_p).floor(), extent)
	draw_rect(badge, fill)
	draw_rect(badge, ink, false, 1.0)
	draw_string(_font, badge.position + Vector2(4, 1 + _font.get_ascent(font_size)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)

func _closest_target(at: Vector2) -> int:
	var closest := -1
	var best := 22.0 * 22.0
	for i in _targets.size():
		var pos: Vector2 = _targets[i]["map_pos"]
		var distance := pos.distance_squared_to(at)
		if distance <= best:
			best = distance
			closest = i
	return closest

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover_index != -1:
		_hover_index = -1
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var closest := _closest_target(event.position)
		if closest != _hover_index:
			_hover_index = closest
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cur_scene := _current_scene_key("")
		if cur_scene != "overworld":
			accept_event()
			var msg := "荒滩无法直接海图寻路，请先回到潮间村。" if cur_scene == "desert" else "请先走出室外再使用海图寻路。"
			map_blocked.emit(msg)
			return
		var closest := _closest_target(event.position)
		if closest >= 0:
			var target := _targets[closest]
			accept_event()
			navigate_to.emit(target["world_pos"], target["label"])
		elif _map_rect.has_point(event.position) and _map_scale.x > 0.0 and _map_scale.y > 0.0:
			var wpos: Vector2 = ((event.position - _map_rect.position) / _map_scale).clamp(Vector2(12, 12), Vector2(628, 348))
			accept_event()
			navigate_to.emit(wpos, "地图标点")
