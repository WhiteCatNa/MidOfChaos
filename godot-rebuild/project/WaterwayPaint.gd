extends RefCounted
## Painterly coastal estuary creek, seawall stone culvert, and village garden pond.
## Pure presentation over Core's tide-clipped water rows; never alters collision,
## shoreline geometry, fishing cast coordinates, or simulation state.

const C := preload("res://CoastPaint.gd")
const PIXEL := 0.5

static func _snap(v: float) -> float:
	return floor(v * 2.0 + 0.5) * 0.5

static func _snap_v(p: Vector2) -> Vector2:
	return Vector2(_snap(p.x), _snap(p.y))

static func _row_wobble(y: float, seed_off: int) -> float:
	return sin(y * 0.37 + float(seed_off) * 1.1) * 0.65 + sin(y * 0.91 + float(seed_off) * 2.3) * 0.35

static func draw_inland_water(
	canvas: CanvasItem,
	rows: Array[PackedVector2Array],
	lake: bool,
	geometry: Dictionary,
	season: int,
	minute: float,
	rainy: bool,
	time: float,
	vis_rect: Rect2
) -> void:
	if canvas == null or rows.is_empty():
		return
	var first_y: float = rows[0][0].y
	var last_y: float = rows[-1][0].y
	if last_y + 12.0 < vis_rect.position.y or first_y - 12.0 > vis_rect.end.y:
		return

	var golden := 0.0
	if not rainy:
		var dawn := smoothstep(335.0, 375.0, minute) * (1.0 - smoothstep(435.0, 470.0, minute))
		var dusk := smoothstep(1010.0, 1055.0, minute) * (1.0 - smoothstep(1130.0, 1170.0, minute))
		golden = maxf(dawn, dusk)
	var night := maxf(smoothstep(1065.0, 1185.0, minute), 1.0 - smoothstep(295.0, 375.0, minute))
	var sunlit := (not rainy) and minute >= 345.0 and minute <= 1155.0

	if lake:
		_draw_garden_pond(canvas, rows, season, golden, night, sunlit, time, vis_rect)
	else:
		_draw_estuary_creek(canvas, rows, geometry, season, golden, night, sunlit, time, vis_rect)

static func _draw_estuary_creek(
	canvas: CanvasItem,
	rows: Array[PackedVector2Array],
	geometry: Dictionary,
	season: int,
	golden: float,
	night: float,
	sunlit: bool,
	time: float,
	vis_rect: Rect2
) -> void:
	var dike_top := float(geometry.get("dike_top", 184.0))
	var village_y := float(geometry.get("village_top", 192.0))
	var sea_edge := maxf(float(geometry.get("beach_top", 180.0)), dike_top - 2.0)
	var toe := minf(village_y, dike_top + 8.0)
	var winter := season == 3
	var autumn := season == 2

	# Harmonized coastal palette (matches CoastWater / CoastPaint / VillageStreets)
	var wet_sand_outer := Color("b48c62") if not winter else Color("9db4c0")
	var wet_sand_inner := Color("886348") if not winter else Color("7790a2")
	var sand_rim_hi := Color("e6c893") if not winter else Color("d8eaf2")
	var turf_dark := Color("91a9ba") if winter else Color("7d5c33") if autumn else Color("34663c")
	var turf_mid := Color("bcd1dc") if winter else Color("a87a3d") if autumn else Color("568d45")
	var turf_hi := Color("ecf6fb") if winter else Color("deb159") if autumn else Color("8ec050")
	var pebble_dark := Color("59534c") if not winter else Color("596778")
	var pebble_hi := Color("cfc4a8") if not winter else Color("d6e6f0")

	var col_shallow := Color("6ec2bd") if not winter else Color("89c4d1")
	var col_mid := Color("3b8c9d") if not winter else Color("4a88a3")
	var col_deep := Color("245b72") if not winter else Color("2b5672")
	if golden > 0.05:
		col_shallow = col_shallow.lerp(Color("f4ba74"), golden * 0.36)
		col_mid = col_mid.lerp(Color("c97b58"), golden * 0.24)
		col_deep = col_deep.lerp(Color("5d4d6b"), golden * 0.22)
	if night > 0.05:
		col_shallow = col_shallow.lerp(Color("2b546b"), night * 0.55)
		col_mid = col_mid.lerp(Color("1c3a54"), night * 0.62)
		col_deep = col_deep.lerp(Color("13263d"), night * 0.68)

	var foam_col := Color("f0faf7")
	if golden > 0.1:
		foam_col = foam_col.lerp(Color("ffdfb0"), golden * 0.45)
	if night > 0.1:
		foam_col = foam_col.lerp(Color("7aa8bf"), night * 0.52)

	var glint_col := Color("ffe59e") if golden > 0.2 else (Color("b5dced") if night > 0.35 else Color("e5faf5"))

	var n := rows.size()
	var culvert_left := INF
	var culvert_right := -INF
	var culvert_found := false

	# Pass 1: Soft wet-sand estuary banks (beach) & recessed mossy turf banks (village).
	# Near the ocean mouth (i < 16), smoothly dissolve bank edges into a shallow tidal delta
	# so the creek blends organically into the surf instead of ending in a hard rectangle.
	for i: int in range(n):
		var row := rows[i]
		var a := row[0]
		var b := row[1]
		var y := a.y
		if y + 3.0 < vis_rect.position.y or y - 3.0 > vis_rect.end.y:
			continue
		if b.x + 8.0 < vis_rect.position.x or a.x - 8.0 > vis_rect.end.x:
			continue
		var span := b.x - a.x
		if span <= 0.5:
			continue

		if y >= sea_edge - 1.0 and y <= toe + 1.0:
			culvert_left = minf(culvert_left, a.x)
			culvert_right = maxf(culvert_right, b.x)
			culvert_found = true

		var on_sand := y < sea_edge
		var in_culvert := y >= sea_edge and y <= toe + 0.5
		if in_culvert:
			continue

		var wob_l := _snap(_row_wobble(y, 11))
		var wob_r := _snap(_row_wobble(y, 29))
		var lx := _snap(a.x) + wob_l * 0.5
		var rx := _snap(b.x) + wob_r * 0.5

		if on_sand:
			# Smooth delta feathering over top 15 rows where creek meets live surf
			var mouth_t := clampf(float(i) / 14.0, 0.0, 1.0)
			var delta_fan := (1.0 - mouth_t) * (1.0 - mouth_t) * 4.5
			var outer_a := 0.34 * smoothstep(0.0, 0.35, mouth_t) + 0.16 * (1.0 - mouth_t)
			var inner_a := 0.62 * smoothstep(0.14, 0.85, mouth_t)
			canvas.draw_rect(
				Rect2(lx - 2.5 - delta_fan, y - 0.5, (rx - lx) + 5.0 + delta_fan * 2.0, 1.5),
				Color(wet_sand_outer, outer_a)
			)
			if inner_a > 0.04:
				canvas.draw_rect(
					Rect2(lx - 1.0 - delta_fan * 0.35, y - 0.5, (rx - lx) + 2.0 + delta_fan * 0.7, 1.5),
					Color(wet_sand_inner, inner_a)
				)
				# Subtle sunlit sand rim highlight on east bank
				if mouth_t > 0.45 and posmod(i, 3) != 0:
					canvas.draw_rect(Rect2(rx + 1.0, y - 0.5, 1.0, 1.0), Color(sand_rim_hi, 0.38 * mouth_t))
		else:
			# Village brook: recessed grassy overhang + stone/mud lip
			var pad_l := 1.5 + maxf(0.0, wob_l * 0.5)
			var pad_r := 1.5 + maxf(0.0, -wob_r * 0.5)
			canvas.draw_rect(Rect2(lx - pad_l - 1.0, y - 0.5, (rx - lx) + pad_l + pad_r + 2.0, 1.5), Color(turf_mid, 0.58))
			canvas.draw_rect(Rect2(lx - pad_l, y - 0.5, (rx - lx) + pad_l + pad_r, 1.5), Color(turf_dark, 0.88))
			# Keep south tail rounded
			if i == n - 1:
				canvas.draw_rect(Rect2(lx, y + 0.5, rx - lx, 1.0), Color(turf_dark, 0.82))
				canvas.draw_rect(Rect2(lx + 1.0, y + 1.5, maxf(1.0, (rx - lx) - 2.0), 0.5), Color(turf_hi, 0.55))

	# Pass 2: Translucent layered stream water + directional flowing currents + mouth foam.
	for i: int in range(n):
		var row := rows[i]
		var a := row[0]
		var b := row[1]
		var y := a.y
		if y + 3.0 < vis_rect.position.y or y - 3.0 > vis_rect.end.y:
			continue
		if b.x + 8.0 < vis_rect.position.x or a.x - 8.0 > vis_rect.end.x:
			continue
		var span := b.x - a.x
		if span <= 1.0:
			continue

		var on_sand := y < sea_edge
		var mouth_t := clampf(float(i) / 14.0, 0.0, 1.0) if on_sand else 1.0
		var fade_a := smoothstep(0.0, 0.42, mouth_t)
		var delta_fan := (1.0 - mouth_t) * (1.0 - mouth_t) * 3.0 if on_sand else 0.0
		var wob := _snap(_row_wobble(y, 17)) * 0.5
		var lx := _snap(a.x) + wob * 0.45 - delta_fan * 0.5
		var rx := _snap(b.x) + wob * 0.45 + delta_fan * 0.5
		var w := rx - lx

		# Translucent shallow edge wash
		canvas.draw_rect(Rect2(lx, y - 0.5, w, 1.5), Color(col_shallow, (0.68 if on_sand else 0.84) * fade_a))
		# Coastal teal mid-channel
		if w > 3.0:
			var m_in := 1.0 + delta_fan * 0.35
			canvas.draw_rect(Rect2(lx + m_in, y - 0.5, maxf(1.0, w - m_in * 2.0), 1.5), Color(col_mid, 0.86 * smoothstep(0.08, 0.55, mouth_t)))
		# Deep cool center flow
		if w > 5.5:
			var d_in := 2.5 + delta_fan * 0.55
			if w - d_in * 2.0 > 0.5:
				canvas.draw_rect(Rect2(lx + d_in, y - 0.5, w - d_in * 2.0, 1.0), Color(col_deep, 0.82 * smoothstep(0.18, 0.72, mouth_t)))
		# Left-bank subtle shadow inside water (top-left sunlight)
		if w > 3.5 and mouth_t > 0.45:
			canvas.draw_rect(Rect2(lx + 0.5, y - 0.5, 1.0, 1.0), Color(col_deep, 0.42 * mouth_t))

		# Soft swirling estuary foam where creek merges into the ocean surf
		if on_sand and i < 12 and w > 3.0:
			var wave_shift := sin(time * 2.4 + float(i) * 0.55) * 1.0
			var f_alpha := (1.0 - float(i) / 12.0) * 0.52
			if i in [1, 2, 4, 7, 10]:
				var fw := minf(w - 1.5, 3.0 + float(12 - i) * 0.45)
				var fx := _snap((lx + rx) * 0.5 - fw * 0.5 + wave_shift)
				canvas.draw_rect(Rect2(fx, y - 0.5, fw, PIXEL), Color(foam_col, f_alpha))

		# Animated subtle northward current threads (flows down to the sea)
		var flow := fposmod(y + time * 4.5, 12.0)
		if w >= 5.0 and flow < 2.2 and mouth_t > 0.25:
			var h := C._hash(int(floor((y + time * 4.5) / 12.0)), 37, 91)
			var lane := float(h % 3 - 1) * minf(2.0, (w - 4.0) * 0.3)
			var cx := _snap((lx + rx) * 0.5 + lane)
			var len_x := 1.0 if flow < 1.0 else 0.5
			canvas.draw_rect(Rect2(cx, y - 0.5, len_x, 1.0), Color(glint_col, 0.34 * mouth_t))
		# Smoothly modulated sunlit sparkle on deterministic rows (no discrete jump-blinking)
		if sunlit and w >= 5.5 and posmod(int(y), 11) == 3 and mouth_t > 0.35:
			var pulse_s := 0.5 + 0.5 * sin(time * 1.45 + y * 0.41)
			if pulse_s > 0.15:
				var spx := _snap(lx + 2.0 + float(C._hash(i, 7, 19) % maxi(1, int(w - 4.0))))
				canvas.draw_rect(Rect2(spx, y - 0.5, 1.5, PIXEL), Color(glint_col, 0.42 * pulse_s * mouth_t))

	# Pass 3: Shore micro-details (pebbles, tidal tufts, reeds on village east bank)
	for i: int in range(3, n - 1):
		var row := rows[i]
		var a := row[0]
		var b := row[1]
		var y := a.y
		if y + 4.0 < vis_rect.position.y or y - 4.0 > vis_rect.end.y:
			continue
		if y >= sea_edge - 2.0 and y <= toe + 2.0:
			continue
		var h := C._hash(int(y), 73, 41)
		if y < sea_edge - 4.0:
			var mouth_t := clampf(float(i) / 14.0, 0.0, 1.0)
			if mouth_t < 0.55:
				continue
			# Occasional wet pebbles & shells tucked along damp sand creek bank
			if h % 11 == 0:
				var side := -1.0 if (h >> 4) % 2 == 0 else 1.0
				var px := _snap((a.x - 1.5) if side < 0 else (b.x + 1.0))
				canvas.draw_rect(Rect2(px, y - 0.5, 1.5, 1.0), Color(pebble_dark, 0.72))
				canvas.draw_rect(Rect2(px, y - 0.5, 1.0, PIXEL), Color(pebble_hi, 0.68))
		else:
			# Village bank pebbles & reeds (keep left side clear of river_approach deck!)
			if h % 5 == 0:
				var px := _snap(b.x + 1.0)
				canvas.draw_rect(Rect2(px, y - 0.5, 2.0, 1.0), pebble_dark)
				canvas.draw_rect(Rect2(px, y - 0.5, 1.5, PIXEL), pebble_hi)
			if h % 7 == 2:
				var rx := _snap(b.x + 1.5)
				canvas.draw_rect(Rect2(rx, y - 2.0, PIXEL, 2.5), turf_dark)
				canvas.draw_rect(Rect2(rx, y - 3.0, PIXEL, 1.5), turf_hi)
				canvas.draw_rect(Rect2(rx + 1.0, y - 1.5, PIXEL, 2.0), turf_mid)

	# Pass 4: Masonry Stone Culvert & Tidal Sluice Bridge where the creek crosses the seawall!
	if culvert_found and culvert_right > culvert_left + 2.0:
		_draw_seawall_culvert(canvas, culvert_left, culvert_right, sea_edge, dike_top, toe, season, time, foam_col)

static func _draw_seawall_culvert(
	canvas: CanvasItem,
	left_x: float,
	right_x: float,
	sea_edge: float,
	dike_top: float,
	toe: float,
	season: int,
	time: float,
	foam_col: Color
) -> void:
	var winter := season == 3
	var lx := _snap(left_x) - 1.5
	var rx := _snap(right_x) + 1.5
	var w := rx - lx
	var stone_ink := Color("3b3640")
	var stone_dark := Color("5a626b") if winter else Color("6e6a61")
	var stone_mid := Color("94a1ad") if winter else Color("a8a08b")
	var stone_hi := Color("dce8f0") if winter else Color("e6ddc2")
	var moss := Color("6e8b96") if winter else Color("4a7554")
	var arch_void := Color("162634")

	# Flanking granite wing-walls framing the culvert channel through the seawall
	for side_x: float in [lx - 2.0, rx - 0.5]:
		canvas.draw_rect(Rect2(side_x - 0.5, sea_edge - 0.5, 3.5, (toe - sea_edge) + 2.0), stone_ink)
		canvas.draw_rect(Rect2(side_x, sea_edge, 2.5, (toe - sea_edge) + 1.0), stone_mid)
		canvas.draw_rect(Rect2(side_x, sea_edge, 1.5, (toe - sea_edge) + 0.5), stone_hi)
		canvas.draw_rect(Rect2(side_x, toe - 1.0, 2.5, 1.5), stone_dark)
		# Sea-moss collar on seaward footing
		canvas.draw_rect(Rect2(side_x, sea_edge - 0.5, 2.5, 1.0), moss)

	# Heavy stone bridge lintel spanning over the culvert at the seawall crest
	var bridge_y := sea_edge
	var bridge_h := maxf(3.0, (dike_top - sea_edge) + 2.5)
	canvas.draw_rect(Rect2(lx - 1.5, bridge_y - 0.5, w + 3.0, bridge_h + 1.0), stone_ink)
	canvas.draw_rect(Rect2(lx - 1.0, bridge_y, w + 2.0, bridge_h), stone_mid)
	canvas.draw_rect(Rect2(lx - 1.0, bridge_y, w + 2.0, 1.0), stone_hi)
	# Voussoir keystones across culvert crown
	var cx := _snap((lx + rx) * 0.5)
	for kx: float in [cx - 4.0, cx - 1.5, cx + 1.0, cx + 3.5]:
		if kx >= lx and kx + 2.0 <= rx:
			canvas.draw_rect(Rect2(kx, bridge_y, 2.0, bridge_h), stone_dark)
			canvas.draw_rect(Rect2(kx, bridge_y, 1.5, bridge_h - 0.5), stone_hi if absf(kx - cx) < 2.0 else stone_mid)
	if winter:
		canvas.draw_rect(Rect2(lx, bridge_y, w, 1.0), Color("eef7fc"))

	# Dark arched tunnel mouth & iron sluice grate peeking out the seaward face
	var mouth_y := sea_edge - 1.5
	canvas.draw_rect(Rect2(lx + 1.0, mouth_y, maxf(2.0, w - 2.0), 1.5), arch_void)
	var bar_x := lx + 2.5
	while bar_x < rx - 2.0:
		canvas.draw_rect(Rect2(_snap(bar_x), mouth_y, PIXEL, 1.5), stone_dark)
		bar_x += 2.5

	# South village culvert lip shadow where brook ducks under the seawall
	canvas.draw_rect(Rect2(lx + 1.0, bridge_y + bridge_h, maxf(2.0, w - 2.0), 1.5), Color(arch_void, 0.78))

	# Animated frothy whitewater outflow ripples emerging from the seaward culvert mouth
	var pulse := fposmod(time * 1.9, 1.0)
	var r1_y := _snap(mouth_y - 1.0 - pulse * 2.5)
	var r2_y := _snap(mouth_y - 2.5 - fposmod(pulse + 0.5, 1.0) * 3.0)
	canvas.draw_rect(Rect2(lx + 1.5, mouth_y - 0.5, maxf(2.0, w - 3.0), PIXEL), Color(foam_col, 0.72))
	canvas.draw_rect(Rect2(lx + 2.0, r1_y, maxf(2.0, w - 4.0), PIXEL), Color(foam_col, (1.0 - pulse) * 0.62))
	canvas.draw_rect(Rect2(lx + 2.5, r2_y, maxf(1.5, w - 5.0), PIXEL), Color(foam_col, (1.0 - fposmod(pulse + 0.5, 1.0)) * 0.45))

static func _draw_garden_pond(
	canvas: CanvasItem,
	rows: Array[PackedVector2Array],
	season: int,
	golden: float,
	night: float,
	sunlit: bool,
	time: float,
	vis_rect: Rect2
) -> void:
	var winter := season == 3
	var autumn := season == 2
	var n := rows.size()

	var bank_shadow := Color(0.14, 0.22, 0.16, 0.34) if not winter else Color(0.24, 0.34, 0.44, 0.30)
	var turf_dark := Color("7d98ad") if winter else Color("77572f") if autumn else Color("2c5c38")
	var turf_mid := Color("acc5d4") if winter else Color("a87a3d") if autumn else Color("4f8944")
	var turf_hi := Color("e8f4fa") if winter else Color("e0b256") if autumn else Color("8cc24e")
	var stone_ink := Color("3b3440")
	var stone_mid := Color("8d9ca8") if winter else Color("9e9580")
	var stone_hi := Color("e2eff7") if winter else Color("e5dcbf")

	var col_rim := Color("20434e") if not winter else Color("4a6b82")
	var col_shallow := Color("5cb7b2") if not winter else Color("a8d3e3")
	var col_mid := Color("327b91") if not winter else Color("6ea1bc")
	var col_deep := Color("1f4d68") if not winter else Color("346482")
	if golden > 0.05:
		col_shallow = col_shallow.lerp(Color("f0b975"), golden * 0.34)
		col_mid = col_mid.lerp(Color("bd7558"), golden * 0.22)
		col_deep = col_deep.lerp(Color("4c4466"), golden * 0.22)
	if night > 0.05:
		col_shallow = col_shallow.lerp(Color("274f66"), night * 0.55)
		col_mid = col_mid.lerp(Color("19364f"), night * 0.62)
		col_deep = col_deep.lerp(Color("112338"), night * 0.68)

	var glint_col := Color("ffe59e") if golden > 0.2 else (Color("b5dced") if night > 0.35 else Color("e6faf5"))

	# Pass 1: Recessed natural turf & mossy cobble shoreline collar (rounded organic corners)
	for i: int in range(n):
		var row := rows[i]
		var a := row[0]
		var b := row[1]
		var y := a.y
		if y + 12.0 < vis_rect.position.y or y - 12.0 > vis_rect.end.y:
			continue
		var corner_taper := 1.5 if (i == 0 or i == n - 1) else (0.5 if (i == 1 or i == n - 2) else 0.0)
		var wob := _snap(_row_wobble(y, 53)) * 0.5
		var lx := _snap(a.x + corner_taper) + wob * 0.4
		var rx := _snap(b.x - corner_taper) - wob * 0.4
		var w := rx - lx
		if w <= 1.0:
			continue
		canvas.draw_rect(Rect2(lx - 2.5, y - 0.5, w + 5.0, 2.0), bank_shadow)
		canvas.draw_rect(Rect2(lx - 1.5, y - 0.5, w + 3.0, 1.5), turf_mid)
		canvas.draw_rect(Rect2(lx - 1.0, y - 0.5, w + 2.0, 1.5), turf_dark)
		canvas.draw_rect(Rect2(lx - 0.5, y - 0.5, w + 1.0, 1.0), col_rim)
	# North & south rounded stone/turf caps + NW/NE rounded corner boulders
	if n >= 2:
		var top_r := rows[0]
		var bot_r := rows[-1]
		var tw := maxf(2.0, (top_r[1].x - top_r[0].x) - 3.0)
		var bw := maxf(2.0, (bot_r[1].x - bot_r[0].x) - 3.0)
		canvas.draw_rect(Rect2(_snap(top_r[0].x + 1.5), top_r[0].y - 1.5, tw, 1.5), turf_dark)
		canvas.draw_rect(Rect2(_snap(top_r[0].x + 2.0), top_r[0].y - 2.0, maxf(1.0, tw - 1.0), PIXEL), turf_hi)
		canvas.draw_rect(Rect2(_snap(bot_r[0].x + 1.5), bot_r[0].y + 0.5, bw, 1.5), turf_dark)
		canvas.draw_rect(Rect2(_snap(bot_r[0].x + 2.0), bot_r[0].y + 1.5, maxf(1.0, bw - 1.0), PIXEL), turf_hi)
		for cx_b: float in [_snap(top_r[0].x - 1.0), _snap(top_r[1].x - 2.0)]:
			canvas.draw_rect(Rect2(cx_b - 0.5, top_r[0].y - 1.5, 4.0, 3.0), stone_ink)
			canvas.draw_rect(Rect2(cx_b, top_r[0].y - 1.0, 3.0, 2.0), stone_mid)
			canvas.draw_rect(Rect2(cx_b, top_r[0].y - 1.0, 2.5, PIXEL), stone_hi)

	# Pass 2: Layered basin water (north bank overhang shadow + concentric depth)
	for i: int in range(n):
		var row := rows[i]
		var a := row[0]
		var b := row[1]
		var y := a.y
		if y + 12.0 < vis_rect.position.y or y - 12.0 > vis_rect.end.y:
			continue
		var corner_taper := 1.5 if (i == 0 or i == n - 1) else (0.5 if (i == 1 or i == n - 2) else 0.0)
		var lx := _snap(a.x + corner_taper)
		var rx := _snap(b.x - corner_taper)
		var w := rx - lx
		if w <= 1.0:
			continue
		var v_edge := mini(i, n - 1 - i)
		# Shallow sunlit rim + soft turquoise sky reflection sheen
		canvas.draw_rect(Rect2(lx + 0.5, y - 0.5, maxf(0.5, w - 1.0), 1.5), col_shallow)
		# Mid basin
		if w > 3.5 and v_edge >= 1:
			canvas.draw_rect(Rect2(lx + 1.5, y - 0.5, w - 3.0, 1.5), col_mid)
		# Deep cool center (in winter this reads as an unfrozen dark fishing pool)
		if w > 6.5 and v_edge >= 3:
			canvas.draw_rect(Rect2(lx + 3.0, y - 0.5, w - 6.0, 1.0), col_deep)
		# Soft diagonal sunlit water reflection band across center-south basin
		if not winter and sunlit and w > 7.5 and i >= int(n * 0.30) and i <= int(n * 0.72):
			var band_x := _snap(lx + 2.5 + float(i - int(n * 0.30)) * 0.25)
			var band_w := minf(4.5, maxf(1.0, rx - band_x - 3.0))
			canvas.draw_rect(Rect2(band_x, y - 0.5, band_w, PIXEL), Color(col_shallow.lerp(glint_col, 0.38), 0.35))
		# Recessed overhang shadow along north lip (top-left light!)
		if i < 3:
			canvas.draw_rect(Rect2(lx + 0.5, y - 0.5, maxf(0.5, w - 1.0), 1.0), Color(col_deep, 0.52 - float(i) * 0.15))
		# Diagonal ice sheen glints on winter pond rim
		if winter and v_edge in [1, 2] and w > 4.0 and posmod(i, 2) == 0:
			canvas.draw_rect(Rect2(lx + 1.5, y - 0.5, minf(2.5, w * 0.25), PIXEL), Color("eef9ff", 0.72))
		# Smoothly breathing pond surface shimmer on fixed deterministic rows (zero discrete pop!)
		if not winter and w >= 7.0 and posmod(i, 5) == 2:
			var wave_a := 0.5 + 0.5 * sin(time * 1.25 + float(i) * 0.85)
			var gx := _snap(lx + 2.5 + float(C._hash(i, 17, 61) % maxi(1, int(w - 6.0))))
			canvas.draw_rect(Rect2(gx, y - 0.5, 2.5, PIXEL), Color(glint_col, (0.44 if sunlit else 0.24) * wave_a))

	# Pass 3: Hand-pixelled mossy rim boulders breaking straight vertical walls & cattail reeds
	for i: int in range(1, n - 1, 3):
		var row := rows[i]
		var y := row[0].y
		if y + 12.0 < vis_rect.position.y or y - 12.0 > vis_rect.end.y:
			continue
		var h := C._hash(i, 89, 23)
		if h % 3 != 1:
			var big := (i == 4 or i == n - 6)
			var px := _snap(row[0].x - (2.5 if big else 2.0))
			var sw := 3.5 if big else (2.0 + float(h % 2) * 0.5)
			var sh := 2.5 if big else 1.5
			canvas.draw_rect(Rect2(px - 0.5, y - 1.0, sw + 1.0, sh + 1.0), stone_ink)
			canvas.draw_rect(Rect2(px, y - 0.5, sw, sh), stone_mid)
			canvas.draw_rect(Rect2(px, y - 0.5, sw - 0.5, PIXEL), stone_hi)
			if big and not winter:
				canvas.draw_rect(Rect2(px + 0.5, y - 1.0, 2.0, PIXEL), turf_hi)
		if (h >> 3) % 3 != 1:
			var big := (i == 7 or i == n - 4)
			var px := _snap(row[1].x + (0.0 if big else 0.5))
			var sw := 3.5 if big else (2.0 + float((h >> 5) % 2) * 0.5)
			var sh := 2.5 if big else 1.5
			canvas.draw_rect(Rect2(px - 0.5, y - 1.0, sw + 1.0, sh + 1.0), stone_ink)
			canvas.draw_rect(Rect2(px, y - 0.5, sw, sh), stone_mid)
			canvas.draw_rect(Rect2(px, y - 0.5, sw - 0.5, PIXEL), stone_hi)
			if big and not winter:
				canvas.draw_rect(Rect2(px + 1.0, y - 1.0, 2.0, PIXEL), turf_hi)

	# Shoreline cattail reeds clustered at north-west & south-east corners
	if n >= 10:
		var reed_spots := [
			Vector2(rows[2][0].x - 1.5, rows[2][0].y),
			Vector2(rows[5][0].x - 1.5, rows[5][0].y),
			Vector2(rows[n - 5][1].x + 1.0, rows[n - 5][1].y),
			Vector2(rows[n - 3][1].x + 1.0, rows[n - 3][1].y),
		]
		var head_col := Color("a8bfce") if winter else Color("6e402c")
		for ri: int in range(reed_spots.size()):
			var rp := _snap_v(reed_spots[ri])
			canvas.draw_rect(Rect2(rp + Vector2(0.0, -3.5), Vector2(PIXEL, 4.0)), turf_dark)
			canvas.draw_rect(Rect2(rp + Vector2(0.0, -4.5), Vector2(PIXEL, 1.5)), head_col)
			canvas.draw_rect(Rect2(rp + Vector2(1.0, -2.5), Vector2(PIXEL, 3.0)), turf_mid)
			canvas.draw_rect(Rect2(rp + Vector2(1.0, -3.5), Vector2(PIXEL, 1.5)), turf_hi)
			canvas.draw_rect(Rect2(rp + Vector2(-1.0, -2.0), Vector2(PIXEL, 2.5)), turf_mid)

	# Pass 4: Seasonal water surface accents (stable lily pads & lotus / autumn leaves)
	if not winter and n >= 10:
		var pad_indices := [int(n * 0.25), int(n * 0.52), int(n * 0.76)]
		for pi: int in range(pad_indices.size()):
			var idx: int = clampi(pad_indices[pi], 2, n - 3)
			var span := rows[idx]
			var w := span[1].x - span[0].x
			if w < 9.0:
				continue
			var frac := 0.32 if pi % 2 == 0 else 0.68
			var pp := _snap_v(Vector2(span[0].x + w * frac, span[0].y))
			if autumn:
				# Drifting golden & vermilion autumn leaves
				var leaf_c := Color("e7743c") if pi % 2 == 0 else Color("f4c66a")
				canvas.draw_rect(Rect2(pp + Vector2(-1.0, 0.5), Vector2(2.5, PIXEL)), Color(col_deep, 0.55))
				canvas.draw_rect(Rect2(pp + Vector2(-1.0, -0.5), Vector2(2.0, 1.0)), leaf_c)
				canvas.draw_rect(Rect2(pp + Vector2(-0.5, -0.5), Vector2(1.0, PIXEL)), Color("fff0bb"))
			else:
				# Crisp notched emerald lily pad with shadow & spring/summer lotus bud
				canvas.draw_rect(Rect2(pp + Vector2(-2.0, 0.5), Vector2(4.0, 1.0)), Color(col_deep, 0.55))
				canvas.draw_rect(Rect2(pp + Vector2(-2.0, -1.0), Vector2(4.0, 2.0)), Color("28643d"))
				canvas.draw_rect(Rect2(pp + Vector2(-1.5, -1.0), Vector2(3.0, 1.5)), Color("5a9b3e"))
				canvas.draw_rect(Rect2(pp + Vector2(-1.5, -1.0), Vector2(2.0, PIXEL)), Color("a2ce49"))
				# Classic V-notch on pad edge
				canvas.draw_rect(Rect2(pp + Vector2(1.0, -0.5), Vector2(1.0, PIXEL)), col_mid)
				if pi != 1:
					var bud := Color("f7b8c9") if season == 0 else Color("fff0bb")
					canvas.draw_rect(Rect2(pp + Vector2(-0.5, -1.5), Vector2(1.5, 1.0)), bud)
					canvas.draw_rect(Rect2(pp + Vector2(0.0, -2.0), Vector2(PIXEL, PIXEL)), Color("fff8ea"))
