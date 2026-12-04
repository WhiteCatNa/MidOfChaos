extends Control
class_name CoastalMapView
## Hand-crafted nautical parchment village chart visualizing Core layout_geometry,
## seasonal terrain, bathymetric tide contours, 4-tier roads, miniature coastal roofs,
## live villager positions, and player locator.

signal navigate_to(world_pos: Vector2, label: String)

var _map_rect := Rect2()
var _map_scale := Vector2.ONE
var _targets: Array[Dictionary] = []
var _hover_index: int = -1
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

func set_state(state: Dictionary) -> void:
	_state = state
	queue_redraw()

func _place_lookup() -> Dictionary:
	var out: Dictionary = {}
	for p: Variant in _state.get("places", []):
		if p is Dictionary and p.has("key"):
			var pos: Variant = p.get("pos")
			if pos is Vector2 and is_finite(pos.x) and is_finite(pos.y):
				out[str(p["key"])] = pos
	var geom: Variant = _state.get("layout_geometry")
	if geom is Dictionary:
		for lm: Variant in geom.get("landmarks", []):
			if lm is Dictionary and lm.has("id") and not out.has(str(lm["id"])):
				var pos: Variant = lm.get("pos")
				if pos is Vector2 and is_finite(pos.x) and is_finite(pos.y):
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

func _draw() -> void:
	_targets.clear()
	var aspect := 16.0 / 9.0
	var map_h := size.y - 8.0
	var map_w := minf(size.x - 8.0, map_h * aspect)
	map_h = map_w / aspect
	var ox := floorf((size.x - map_w) * 0.5)
	var oy := floorf((size.y - map_h) * 0.5)
	var sx := map_w / 640.0
	var sy := map_h / 360.0
	_map_rect = Rect2(ox, oy, map_w, map_h)
	_map_scale = Vector2(sx, sy)
	var to_map := func(wpos: Vector2) -> Vector2:
		return Vector2(ox + wpos.x * sx, oy + wpos.y * sy)

	# 1. Nautical parchment frame & seasonal meadow background.
	var s_idx := clampi(int(_state.get("season", 0)), 0, 3)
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

	var geom: Dictionary = _state.get("layout_geometry", {}) if _state.get("layout_geometry") is Dictionary else {}
	var dike_top := float(geom.get("dike_top", 180.0))
	var samples: Array = _state.get("waterline_samples", []) if _state.get("waterline_samples") is Array else []
	var fallback_wl := float(_state.get("waterline", 130.0))

	# 2. Beach strip, inland streams, farm lily pond & multi-band bathymetric ocean.
	draw_rect(Rect2(ox, oy, map_w, dike_top * sy), SEASON_SAND[s_idx])
	for body: Variant in geom.get("water_bodies", []):
		if not body is Dictionary or int(body.get("kind", -1)) not in [1, 2]: continue
		var pts := PackedVector2Array()
		for pt: Variant in body.get("polygon", []):
			if pt is Vector2: pts.append(to_map.call(pt))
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
				var wy := clampf(float(samples[i]) * depth_ratio, 0.0, dike_top)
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
			var wy := clampf(float(samples[i]), 0.0, dike_top)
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
	var road_list: Array = geom.get("roads", []).duplicate()
	road_list.append({"id": "bus_outbound", "points": [Vector2(612, 286), Vector2(640, 286)], "width": 7.0})
	for road: Variant in road_list:
		if not road is Dictionary: continue
		var pts: Variant = road.get("points", [])
		if not pts is Array or pts.size() < 2: continue
		var tier := _road_tier(str(road.get("id", "")), str(road.get("style", "village")))
		var rw := maxf(2.0, float(road.get("width", 6.0)) * sx * 0.72)
		var col := Color("e2d3b3") if tier == "village" else Color("d1b480") if tier == "farm" else Color("bab29d") if tier == "mine" else Color("d6c9a9")
		var rim := Color("7e6343") if tier == "village" else Color("8a6a44")
		for i: int in range(pts.size() - 1):
			if pts[i] is Vector2 and pts[i + 1] is Vector2:
				draw_line(to_map.call(pts[i]), to_map.call(pts[i + 1]), rim, rw + 1.6)
				draw_line(to_map.call(pts[i]), to_map.call(pts[i + 1]), col, rw)

	for surf: Variant in geom.get("walk_surfaces", []):
		if not surf is Dictionary: continue
		var pts := PackedVector2Array()
		var min_y := INF
		var max_y := -INF
		var avg_x := 0.0
		for pt: Variant in surf.get("polygon", []):
			if pt is Vector2:
				var mpt: Vector2 = to_map.call(pt)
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

	# 5. Buildings / landmarks with miniature pixel roofs + non-overlapping pill tags.
	var places := _place_lookup()
	if places.has("pond") and places["pond"] is Vector2:
		var pp: Vector2 = to_map.call(places["pond"])
		draw_circle(pp, 6.0, Color("6e6759"))
		draw_circle(pp, 4.5, Color("4795a8"))
	var has_gh: bool = _state.get("has_greenhouse") is bool and _state.get("has_greenhouse") == true
	var pins: Array = [
		["home", "外婆小屋", Vector2(0, -15)],
		["coop", "鸡舍", Vector2(-18, 15)],
		["barn", "牲口棚", Vector2(18, 16)],
		["boatyard", "船坞", Vector2(0, -16)],
		["shop", "渔具铺", Vector2(0, -15)],
		["saloon", "海盐酒馆", Vector2(0, 18)],
		["hall", "市政厅", Vector2(0, -15)],
		["movie", "影院", Vector2(0, 18)],
		["museum", "博物馆", Vector2(0, 18)],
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
		var mp: Vector2 = to_map.call(places[k])
		var label: String = spec[1]
		_targets.append({"map_pos": mp, "world_pos": places[k], "label": label, "kind": "landmark"})
		_draw_roof_icon(mp, k)
		if _font != null:
			var sz := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var lp: Vector2 = mp + (spec[2] as Vector2) - Vector2(sz.x * 0.5, -sz.y * 0.3)
			lp.x = clampf(lp.x, ox + 4.0, ox + map_w - sz.x - 6.0)
			lp.y = clampf(lp.y, oy + sz.y + 2.0, oy + map_h - 4.0)
			var pill := Rect2(Vector2(lp.x - 3, lp.y - sz.y + 1), Vector2(sz.x + 6, sz.y + 2))
			draw_rect(pill, Color(0.98, 0.92, 0.78, 0.92))
			draw_rect(pill, Color(0.51, 0.28, 0.17, 0.72), false, 1.0)
			draw_string(_font, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

	if _state.get("cart_today") is bool and _state.get("cart_today") == true and places.has("cart") and places["cart"] is Vector2:
		var cmp: Vector2 = to_map.call(places["cart"])
		_targets.append({"map_pos": cmp, "world_pos": places["cart"], "label": "货郎摊", "kind": "landmark"})
		draw_circle(cmp, 5.5, Color("b8442a"))
		draw_circle(cmp, 3.0, Color("ffd966"))
		if _font != null:
			var clbl := "货郎摊"
			var csz := _font.get_string_size(clbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var clp := Vector2(clampf(cmp.x - csz.x * 0.5, ox + 4.0, ox + map_w - csz.x - 6.0), clampf(cmp.y - 10.0, oy + csz.y + 2.0, oy + map_h - 4.0))
			var cpill := Rect2(Vector2(clp.x - 3, clp.y - csz.y + 1), Vector2(csz.x + 6, csz.y + 2))
			draw_rect(cpill, Color(0.99, 0.91, 0.72, 0.94))
			draw_rect(cpill, Color("b8442a"), false, 1.0)
			draw_string(_font, clp, clbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

	var any_crop_ready := false
	for ft: Variant in _state.get("farm", []):
		if ft is Dictionary and (ft as Dictionary).get("ready") is bool and (ft as Dictionary).get("ready") == true:
			any_crop_ready = true
			break
	var any_machine_ready := false
	for m: Variant in _state.get("machines", []):
		if m is Dictionary and (m as Dictionary).get("ready") is bool and (m as Dictionary).get("ready") == true:
			any_machine_ready = true
			break
	if places.has("home") and places["home"] is Vector2:
		var hp: Vector2 = to_map.call(places["home"])
		if any_crop_ready:
			var fdot := hp + Vector2(-12.0, 14.0)
			draw_circle(fdot, 4.0, Color("512e1c"))
			draw_circle(fdot, 2.8, Color("ffd95e"))
		if any_machine_ready:
			var mdot := hp + Vector2(12.0, 14.0)
			draw_circle(mdot, 4.0, Color("512e1c"))
			draw_circle(mdot, 2.8, Color("7ce06c"))

	if geom.get("fish_sites") is Array:
		for site: Variant in geom.get("fish_sites", []):
			if not site is Dictionary or int(site.get("scene", 0)) != 0 or str(site.get("id", "")) == "fish_mine":
				continue
			var stand_raw: Variant = site.get("standing", site.get("cast"))
			var cast_raw: Variant = site.get("cast", stand_raw)
			if not (stand_raw is Vector2 and is_finite((stand_raw as Vector2).x) and is_finite((stand_raw as Vector2).y)):
				continue
			if not (cast_raw is Vector2 and is_finite((cast_raw as Vector2).x) and is_finite((cast_raw as Vector2).y)):
				continue
			var stand_pos: Vector2 = stand_raw
			var draw_wpos: Vector2 = cast_raw
			var mp: Vector2 = to_map.call(draw_wpos)
			draw_circle(mp, 4.2, Color("245b78"))
			draw_circle(mp, 2.6, Color("6fd0e8"))
			draw_circle(mp, 1.0, Color("eef9ff"))
			_targets.append({"map_pos": mp, "world_pos": stand_pos, "label": "钓点", "kind": "fish"})

	# 6. Live villager pins (coastal teal).
	for npc: Variant in _state.get("npcs", []):
		if not npc is Dictionary or not npc.get("pos") is Vector2: continue
		var npos: Vector2 = npc["pos"]
		if not is_finite(npos.x) or not is_finite(npos.y): continue
		if npos.x < 0 or npos.x > 640 or npos.y < 0 or npos.y > 360: continue
		var mp: Vector2 = to_map.call(npos)
		draw_circle(mp, 4.0, Color("1a3147"))
		draw_circle(mp, 2.8, Color("47b8c9"))

		var npc_name := str(npc.get("name", "乡邻"))
		_targets.append({"map_pos": mp, "world_pos": npos, "label": npc_name, "kind": "npc"})
		if _font != null and not npc_name.is_empty():
			_draw_badge(npc_name, mp + Vector2(5, -7), 10, Color("dcefe0"), Color("285356"))

	# 7. Player marker (outdoors exact coordinate; indoors/mine anchored on entrance).
	var scene := str(_state.get("scene_key", "overworld"))
	var wpos: Variant = _state.get("player")
	var p_world: Vector2 = wpos if wpos is Vector2 and is_finite(wpos.x) and is_finite(wpos.y) else Vector2(60, 235)
	if scene != "overworld":
		var mapped_key := "bus" if scene in ["desert", "skull"] else scene
		if places.has(mapped_key):
			p_world = places[mapped_key]
	var p_map: Vector2 = to_map.call(p_world)
	draw_circle(p_map, 7.0, Color("fff0bb"))
	draw_circle(p_map, 5.2, Color("c84539"))
	draw_circle(p_map, 2.0, Color("fff6c7"))
	if _font != null:
		var tag := "我在这里" if scene == "overworld" else "室内：%s" % str(_state.get("scene_name", scene))
		var tsz := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var tp := Vector2(clampf(p_map.x - tsz.x * 0.5, ox + 6.0, ox + map_w - tsz.x - 8.0), maxf(oy + 18.0, p_map.y - 11.0))
		draw_rect(Rect2(Vector2(tp.x - 4, tp.y - tsz.y), Vector2(tsz.x + 8, tsz.y + 4)), Color("c84539"))
		draw_string(_font, tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff6c7"))

	# 8. Ornate nautical compass rose in top-right corner of chart.
	var center := Vector2(ox + map_w - 28.0, oy + 34.0)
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
		draw_string(_font, center + Vector2(-4.5, -19.5), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("512e1c"))

	if _font != null:
		var clk := str(_state.get("clock", ""))
		var wth := str(_state.get("weather", "晴"))
		var tname := str(_state.get("tide_name", ""))
		var flats: bool = _state.get("flats_walkable") is bool and _state.get("flats_walkable") == true
		var parts := PackedStringArray()
		for part: String in [clk, wth, tname]:
			if not part.is_empty(): parts.append(part)
		if flats: parts.append("可赶海")
		var brief := " · ".join(parts)
		if not brief.is_empty():
			_draw_badge(brief, Vector2(ox + 12.0, oy + 12.0), 12, Color(0.98, 0.93, 0.79, 0.90), Color("512e1c"))

		var leg := "● 自己   ● 乡邻   ◆ 渔点/地标 · 点击自动寻路"
		var lsz := _font.get_string_size(leg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var lpos := Vector2(ox + 12.0, oy + map_h - 10.0)
		var lbox := Rect2(Vector2(lpos.x - 5, lpos.y - lsz.y), Vector2(lsz.x + 10, lsz.y + 4))
		draw_rect(lbox, Color(0.98, 0.93, 0.79, 0.88))
		draw_rect(lbox, Color(0.51, 0.28, 0.17, 0.55), false, 1.0)
		draw_string(_font, lpos, leg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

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
			var tooltip := str(target["label"]) + (" · 点击前往" if str(_state.get("scene_key", "")) == "overworld" else "")
			_draw_badge(tooltip, mp + Vector2(10, 8), 12, Color("fff0bb"), Color("59351e"))

func _draw_badge(text: String, at: Vector2, font_size: int, fill: Color, ink: Color) -> void:
	var extent := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).ceil() + Vector2(8, 2)
	var badge := Rect2(at.clamp(_map_rect.position, _map_rect.end - extent).floor(), extent)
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
		var closest := _closest_target(event.position)
		if closest >= 0:
			var target := _targets[closest]
			accept_event()
			navigate_to.emit(target["world_pos"], target["label"])
		elif _map_rect.has_point(event.position) and str(_state.get("scene_key", "")) == "overworld":
			var wpos: Vector2 = ((event.position - _map_rect.position) / _map_scale).clamp(Vector2(12, 12), Vector2(628, 348))
			accept_event()
			navigate_to.emit(wpos, "地图标点")
