extends Control
class_name CoastalMapView
## Read-only hand-crafted parchment village map visualizing Core layout_geometry,
## live tide shoreline, buildings, NPC positions, and player location.

var _state: Dictionary = {}
var _font: Font

const SEASON_MEADOW := [Color("8bb967"), Color("7dae57"), Color("cfa85d"), Color("dae7ef")]
const SEASON_SAND := [Color("e6cf9b"), Color("e7d09c"), Color("dcc391"), Color("d7d0be")]

func setup(font: Font) -> void:
	_font = font
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_state(state: Dictionary) -> void:
	_state = state
	queue_redraw()

func _place_lookup() -> Dictionary:
	var out: Dictionary = {}
	for p: Variant in _state.get("places", []):
		if p is Dictionary and p.has("key") and p.get("pos") is Vector2:
			out[str(p["key"])] = p["pos"]
	var geom: Variant = _state.get("layout_geometry")
	if geom is Dictionary:
		for lm: Variant in geom.get("landmarks", []):
			if lm is Dictionary and lm.has("id") and lm.get("pos") is Vector2 and not out.has(str(lm["id"])):
				out[str(lm["id"])] = lm["pos"]
	return out

func _draw() -> void:
	var aspect := 16.0 / 9.0
	var map_h := size.y - 8.0
	var map_w := minf(size.x - 8.0, map_h * aspect)
	map_h = map_w / aspect
	var ox := floorf((size.x - map_w) * 0.5)
	var oy := floorf((size.y - map_h) * 0.5)
	var sx := map_w / 640.0
	var sy := map_h / 360.0
	var to_map := func(wpos: Vector2) -> Vector2:
		return Vector2(ox + wpos.x * sx, oy + wpos.y * sy)

	# 1. Parchment frame & seasonal meadow background.
	var s_idx := clampi(int(_state.get("season", 0)), 0, 3)
	draw_rect(Rect2(ox - 3, oy - 3, map_w + 6, map_h + 6), Color("81472c"))
	draw_rect(Rect2(ox - 1, oy - 1, map_w + 2, map_h + 2), Color("eabd7e"))
	draw_rect(Rect2(ox, oy, map_w, map_h), SEASON_MEADOW[s_idx])

	var geom: Dictionary = _state.get("layout_geometry", {}) if _state.get("layout_geometry") is Dictionary else {}
	var dike_top := float(geom.get("dike_top", 180.0))
	var samples: Array = _state.get("waterline_samples", []) if _state.get("waterline_samples") is Array else []
	var fallback_wl := float(_state.get("waterline", 130.0))

	# 2. Beach strip down to dike_top, inland river & south lake, then live ocean above waterline.
	draw_rect(Rect2(ox, oy, map_w, dike_top * sy), SEASON_SAND[s_idx])
	for body: Variant in geom.get("water_bodies", []):
		if not body is Dictionary or int(body.get("kind", -1)) not in [1, 2]: continue
		var pts := PackedVector2Array()
		for pt: Variant in body.get("polygon", []):
			if pt is Vector2: pts.append(to_map.call(pt))
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color("4d97ac"))
	var sea_poly := PackedVector2Array()
	sea_poly.append(Vector2(ox, oy))
	sea_poly.append(Vector2(ox + map_w, oy))
	if samples.size() > 1:
		for i: int in range(samples.size() - 1, -1, -1):
			var wx := 640.0 * float(i) / float(samples.size() - 1)
			var wy := clampf(float(samples[i]), 0.0, dike_top)
			sea_poly.append(Vector2(ox + wx * sx, oy + wy * sy))
	else:
		var wy := clampf(fallback_wl, 0.0, dike_top)
		sea_poly.append(Vector2(ox + map_w, oy + wy * sy))
		sea_poly.append(Vector2(ox, oy + wy * sy))
	draw_colored_polygon(sea_poly, Color("488fa8"))

	# Seawall dike coping line.
	draw_line(Vector2(ox, oy + dike_top * sy), Vector2(ox + map_w, oy + dike_top * sy), Color("7d8d7d"), 3.0)

	# 4. Planned coastal road network + piers.
	for road: Variant in geom.get("roads", []):
		if not road is Dictionary: continue
		var pts: Variant = road.get("points", [])
		if not pts is Array or pts.size() < 2: continue
		var style := str(road.get("style", "village"))
		var rw := maxf(2.0, float(road.get("width", 10.0)) * sx * 0.72)
		var col := Color("dfd2b5") if style == "village" else Color("c9b186") if style == "farm" else Color("b4b0a4")
		for i: int in range(pts.size() - 1):
			if pts[i] is Vector2 and pts[i + 1] is Vector2:
				draw_line(to_map.call(pts[i]), to_map.call(pts[i + 1]), Color("8a6a44"), rw + 1.5)
				draw_line(to_map.call(pts[i]), to_map.call(pts[i + 1]), col, rw)

	for surf: Variant in geom.get("walk_surfaces", []):
		if not surf is Dictionary: continue
		var pts := PackedVector2Array()
		for pt: Variant in surf.get("polygon", []):
			if pt is Vector2: pts.append(to_map.call(pt))
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color("a96a38"))

	# 5. Buildings / landmarks + non-overlapping pill tags.
	var places := _place_lookup()
	var has_gh := bool(_state.get("has_greenhouse", false))
	var pins: Array = [
		["home", "外婆小屋", Vector2(0, -14)],
		["coop", "鸡舍", Vector2(-18, 15)],
		["barn", "牲口棚", Vector2(16, 16)],
		["boatyard", "船坞", Vector2(0, -15)],
		["shop", "渔具铺", Vector2(0, -14)],
		["saloon", "海盐酒馆", Vector2(0, 17)],
		["hall", "市政厅", Vector2(0, -14)],
		["movie", "影院", Vector2(0, 17)],
		["museum", "博物馆", Vector2(0, 17)],
		["smith", "铁匠铺", Vector2(0, -14)],
		["joja", "潮贸", Vector2(0, 17)],
		["mine", "潮窟", Vector2(-6, -15)],
		["bus", "荒滩车", Vector2(-14, 17)],
	]
	if has_gh:
		pins.append(["greenhouse", "暖棚", Vector2(18, -12)])

	for spec: Array in pins:
		var k: String = spec[0]
		if not places.has(k): continue
		var mp: Vector2 = to_map.call(places[k])
		draw_rect(Rect2(mp - Vector2(4, 4), Vector2(8, 8)), Color("512e1c"))
		draw_rect(Rect2(mp - Vector2(3, 3), Vector2(6, 6)), Color("f6d79b"))
		if _font != null:
			var label: String = spec[1]
			var sz := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var lp: Vector2 = mp + (spec[2] as Vector2) - Vector2(sz.x * 0.5, -sz.y * 0.3)
			lp.x = clampf(lp.x, ox + 4.0, ox + map_w - sz.x - 6.0)
			lp.y = clampf(lp.y, oy + sz.y + 2.0, oy + map_h - 4.0)
			var pill := Rect2(Vector2(lp.x - 3, lp.y - sz.y + 1), Vector2(sz.x + 6, sz.y + 2))
			draw_rect(pill, Color(0.98, 0.92, 0.78, 0.90))
			draw_rect(pill, Color(0.51, 0.28, 0.17, 0.65), false, 1.0)
			draw_string(_font, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))

	# 6. Live villager pins (coastal teal).
	for npc: Variant in _state.get("npcs", []):
		if not npc is Dictionary or not npc.get("pos") is Vector2: continue
		var npos: Vector2 = npc["pos"]
		if npos.x < 0 or npos.x > 640 or npos.y < 0 or npos.y > 360: continue
		var mp: Vector2 = to_map.call(npos)
		draw_circle(mp, 4.0, Color("1a3147"))
		draw_circle(mp, 2.8, Color("47b8c9"))

	# 7. Player marker (outdoors exact coordinate; indoors/mine anchored on entrance).
	var scene := str(_state.get("scene_key", "overworld"))
	var p_world: Vector2 = _state.get("player", Vector2(60, 235)) if _state.get("player") is Vector2 else Vector2(60, 235)
	if scene != "overworld":
		var mapped_key := "bus" if scene in ["desert", "skull"] else scene
		if places.has(mapped_key):
			p_world = places[mapped_key]
	var p_map: Vector2 = to_map.call(p_world)
	draw_circle(p_map, 6.5, Color("fff0bb"))
	draw_circle(p_map, 5.0, Color("c84539"))
	draw_circle(p_map, 2.0, Color("fff6c7"))
	if _font != null:
		var tag := "我在这里" if scene == "overworld" else "室内：%s" % str(_state.get("scene_name", scene))
		var tsz := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var tp := Vector2(clampf(p_map.x - tsz.x * 0.5, ox + 6.0, ox + map_w - tsz.x - 8.0), maxf(oy + 18.0, p_map.y - 10.0))
		draw_rect(Rect2(Vector2(tp.x - 4, tp.y - tsz.y), Vector2(tsz.x + 8, tsz.y + 4)), Color("c84539"))
		draw_string(_font, tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff6c7"))

	# 8. Miniature compass rose in top-right of map.
	var cx := ox + map_w - 22.0
	var cy := oy + 22.0
	draw_circle(Vector2(cx, cy), 14.0, Color(0.96, 0.85, 0.62, 0.88))
	draw_circle(Vector2(cx, cy), 14.0, Color("81472c"), false, 1.5)
	if _font != null:
		draw_string(_font, Vector2(cx - 6, cy + 5), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("512e1c"))
