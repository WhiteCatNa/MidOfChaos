extends RefCounted
## Hand-pixelled coastal granite seawall, weathered boardwalk decks, and
## split-rail cedar farmstead fencing on the native 2:1 half-world-unit grid.
## Pure presentation; honors all Core geometry bands, openings, and polygons.

const C := preload("res://CoastPaint.gd")
const INK := Color("271e2d")
const LINE := Color("443039")

# Warm coastal granite & sea-slate ramp harmonized with VillageStreets.gd
const GRANITE_WARM := [
	Color("59504a"), Color("786e60"), Color("998d78"),
	Color("b6aa8f"), Color("cfc3a4"), Color("e8dec2"), Color("f5ecd2")
]
const GRANITE_WINTER := [
	Color("475060"), Color("647284"), Color("8293a6"),
	Color("a0b3c4"), Color("bfd0dd"), Color("dce9f2"), Color("f4f9fc")
]
const MOSS_A := Color("2c5a4b")
const MOSS_B := Color("4d8052")
const BARNACLE := Color("d6ceb8")
const WET_STONE := Color("45585e")
const IRON := Color("313749")
const IRON_HI := Color("65758a")

# Weathered boardwalk timber palette (harmonized with HarborPaint.gd)
const BOARD_INK := Color("38293c")
const BOARD_DARK := Color("6d4032")
const BOARD_MID := Color("a86b45")
const BOARD_WARM := Color("c1824b")
const BOARD_HI := Color("e7bc79")
const BOARD_CREAM := Color("ffebb3")
const BOARD_ROPE := Color("c9b994")

var _dike_cache: Dictionary = {}
var _walk_cache: Dictionary = {}

static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	var rect := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if rect.has_area():
		img.fill_rect(rect, c)

static func _dot(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func draw_seawall_band(
	canvas: CanvasItem,
	x_start: float,
	width: float,
	sea_edge: float,
	crest: float,
	toe: float,
	season: int,
	openings: Array = [],
	scuppers: Array[float] = []
) -> void:
	if canvas == null or not is_finite(width) or width <= 0.0 or toe <= sea_edge:
		return
	var span_h := toe + 2.0 - (sea_edge - 1.5)
	if span_h <= 0.0 or span_h > 48.0 or width > 2048.0:
		return
	var key := "%.1f:%.1f:%.1f:%.1f:%.1f:%d:%d" % [x_start, width, sea_edge, crest, toe, season, openings.size()]
	var baked: Dictionary = _dike_cache.get(key, {})
	if baked.is_empty():
		baked = _bake_seawall(x_start, width, sea_edge, crest, toe, season, openings, scuppers)
		if _dike_cache.size() >= 24:
			_dike_cache.clear()
		_dike_cache[key] = baked
	canvas.draw_texture_rect(
		baked["tex"] as Texture2D,
		Rect2(x_start, sea_edge - 1.5, width, float(baked["h"])),
		false
	)

func _bake_seawall(
	x_start: float,
	width: float,
	sea_edge: float,
	crest: float,
	toe: float,
	season: int,
	openings: Array,
	scuppers: Array[float]
) -> Dictionary:
	# Native 2:1 half-world-unit grid (matches VillageKit & VillageStreets!)
	var px_w := maxi(2, roundi(width * 2.0))
	var origin_y := sea_edge - 1.5
	var world_h := (toe + 2.0) - origin_y
	var px_h := maxi(4, roundi(world_h * 2.0))
	var img := Image.create(px_w, px_h, false, Image.FORMAT_RGBA8)
	var winter := season == 3
	var autumn := season == 2
	var ramp: Array = GRANITE_WINTER if winter else GRANITE_WARM
	var y_sea := roundi((sea_edge - origin_y) * 2.0)
	var y_crest := roundi((crest - origin_y) * 2.0)
	var y_toe := roundi((toe - origin_y) * 2.0)
	var seed_base := roundi(x_start) + 701

	# 1. Seaward damp sand drift & tidal stone splash apron along top lip (beach side)
	var sand_wet := Color("a87e58", 0.55) if not winter else Color("8aa5b5", 0.50)
	var sand_drift := Color("dfb87c", 0.55) if not winter else Color("d8eaf4", 0.60)
	for x: int in range(px_w):
		var wx := x_start + float(x) * 0.5
		var h := C._hash(int(wx * 2.0), 13, seed_base)
		var drift := 1 + (h % 3)
		_r(img, x, y_sea - drift, 1, drift, sand_wet if h % 3 != 0 else sand_drift)
		if h % 19 == 0:
			_dot(img, x, y_sea - 1, MOSS_A)
			if h % 38 == 0:
				_dot(img, x, y_sea - 2, BARNACLE)

	# 2. Grounded drop shadow onto the village verge just south of the seawall toe
	_r(img, 0, y_toe, px_w, 3, Color(0.14, 0.16, 0.22, 0.30))
	_r(img, 0, y_toe, px_w, 1, Color(0.14, 0.12, 0.20, 0.44))

	# 3. Sunlit chamfered granite coping capstones (sea_edge .. crest)
	var cap_h := maxi(3, y_crest - y_sea)
	_r(img, 0, y_sea, px_w, cap_h, ramp[1])
	var cx := 0
	var cap_i := roundi(x_start / 14.0)
	while cx < px_w:
		var k := C._hash(cap_i, 31, seed_base)
		var cw := mini(px_w - cx, 18 + (k % 14))
		var tone := 4 if k % 5 == 0 else 3 if k % 5 < 3 else 2
		_r(img, cx, y_sea, cw, 1, ramp[0]) # crisp sea-edge ink bevel
		_r(img, cx + 1, y_sea + 1, cw - 1, cap_h - 1, ramp[tone])
		_r(img, cx + 1, y_sea + 1, cw - 2, 1, ramp[mini(6, tone + 2)]) # sunlit granite lip
		_r(img, cx + 1, y_sea + 2, 1, maxi(1, cap_h - 3), ramp[mini(6, tone + 1)])
		# Weathering crack or sea-salt fleck
		if cw > 10 and k % 3 == 0:
			var spx := cx + 4 + (k % (cw - 7))
			_r(img, spx, y_sea + 2, 2 + (k % 3), 1, ramp[tone - 1])
		# Periodic barnacles & wet moss along sea edge
		if k % 4 == 1 and cw > 8:
			var mx := cx + 2 + (k % (cw - 5))
			_r(img, mx, y_sea, 3, 1, MOSS_A)
			_dot(img, mx + 1, y_sea, MOSS_B)
			if k % 8 == 1:
				_dot(img, mx + 3, y_sea, BARNACLE)
		# Periodic wrought-iron mooring ring inset into granite coping
		if k % 11 == 5 and cw > 12:
			var rx := cx + cw / 2
			_r(img, rx - 1, y_sea + 1, 3, 2, IRON)
			_dot(img, rx, y_sea + 1, IRON_HI)
		# Sculpted snow pillows on coping in winter
		if winter and k % 3 != 1 and cw > 6:
			var sw := cw - 4
			_r(img, cx + 2, y_sea + 1, sw, 2, Color("dcecf7"))
			_r(img, cx + 3, y_sea, maxi(2, sw - 2), 1, Color("f6fbff"))
		# Mortar joint between capstones
		if cx + cw < px_w:
			_r(img, cx + cw - 1, y_sea, 1, cap_h, ramp[0])
		cx += cw
		cap_i += 1

	# 4. Recessed coping overhang shadow & course-laid weathered ashlar masonry (crest .. toe)
	var face_h := maxi(2, y_toe - y_crest)
	_r(img, 0, y_crest, px_w, face_h, ramp[0])
	var row_y := y_crest + 1
	var row_i := 0
	while row_y + 2 < y_toe:
		var bh := mini(4, y_toe - row_y - 1)
		if bh < 2:
			break
		var bx := -9 if row_i % 2 == 1 else 0
		var blk_i := roundi(x_start / 10.0)
		while bx < px_w:
			var k := C._hash(blk_i, row_i * 19 + 7, seed_base)
			var bw := 14 + (k % 12)
			var x0 := maxi(0, bx)
			var x1 := mini(px_w, bx + bw - 1)
			if x1 > x0:
				var tone := 3 if k % 6 == 0 else 2 if k % 6 < 4 else 1
				# Lower course near village verge gets slightly warmer/damper footing
				var block_c: Color = ramp[tone]
				if row_i == 0 and k % 7 == 0 and not winter:
					block_c = block_c.lerp(WET_STONE, 0.25)
				_r(img, x0, row_y, x1 - x0, bh, block_c)
				_r(img, x0, row_y, x1 - x0, 1, ramp[mini(5, tone + 2)]) # sunlit top chamfer
				_r(img, x0, row_y + 1, 1, maxi(1, bh - 2), ramp[mini(5, tone + 1)])
				_r(img, x0, row_y + bh - 1, x1 - x0, 1, ramp[maxi(0, tone - 1)])
				# Subtle stone texture flecks & mossy mortar crevice
				if x1 - x0 > 6 and k % 4 == 2:
					var fx := x0 + 2 + (k % maxi(1, x1 - x0 - 4))
					_r(img, fx, row_y + 1, 2, 1, ramp[maxi(0, tone - 1)])
				if k % 7 == 3 and x1 - x0 > 5 and not winter:
					_r(img, x0 + 1, row_y + bh - 1, 3, 1, MOSS_A)
					_dot(img, x0 + 2, row_y + bh - 2, MOSS_B)
			bx += bw
			blk_i += 1
		row_y += bh + 1
		row_i += 1

	# 5. Carved arched bronze-grated drainage scuppers with damp tide streaks
	if face_h >= 6:
		for sx: float in scuppers:
			var px := roundi((sx - x_start) * 2.0)
			if px < 4 or px + 8 >= px_w:
				continue
			var sy := y_crest + 2
			_r(img, px - 1, sy - 1, 8, 5, ramp[0])
			_r(img, px, sy - 1, 6, 1, ramp[5])
			_r(img, px, sy, 6, 3, Color("1a2633"))
			# Vertical bronze/iron grate bars
			_r(img, px + 2, sy, 1, 3, IRON_HI)
			_r(img, px + 4, sy, 1, 3, IRON_HI)
			# Damp algae/water stain running down below scupper
			var stain_h := mini(4, y_toe - (sy + 3))
			if stain_h > 0:
				_r(img, px + 1, sy + 3, 4, stain_h, Color(WET_STONE, 0.65))
				if not winter:
					_r(img, px + 1, sy + 3, 2, mini(2, stain_h), Color(MOSS_A, 0.72))

	# Crisp bottom toe plinth line
	_r(img, 0, y_toe - 1, px_w, 1, ramp[0])

	# 5b. Built-in carved granite seawall culvert arch where the coastal creek passes
	# beneath the seawall (x=236..249 in main 640-unit band), flush with sea_edge..toe
	# so Codex's shimmering estuary creek flows organically through a real stone sluice!
	if x_start <= 0.0 and width >= 260.0 and face_h >= 6:
		var cl := roundi((235.0 - x_start) * 2.0)
		var cr := roundi((250.0 - x_start) * 2.0)
		var cw_arch := cr - cl
		# Flanking granite pier buttresses flush with seawall height
		for bx: int in [cl - 4, cr]:
			_r(img, bx, y_sea, 4, y_toe - y_sea, ramp[0])
			_r(img, bx + 1, y_sea + 1, 2, y_toe - y_sea - 2, ramp[3])
			_r(img, bx + 1, y_sea + 1, 1, y_toe - y_sea - 3, ramp[5])
			_r(img, bx + 1, y_sea, 2, 2, MOSS_A)
		# Recessed stone arch voissoir parapet over the creek tunnel
		_r(img, cl, y_sea, cw_arch, y_crest - y_sea + 4, ramp[0])
		_r(img, cl + 1, y_sea + 1, cw_arch - 2, y_crest - y_sea + 2, ramp[3])
		_r(img, cl + 1, y_sea + 1, cw_arch - 2, 1, ramp[5])
		for ki: int in range(5):
			var kx := cl + 2 + ki * 5
			if kx + 4 < cr:
				_r(img, kx, y_sea + 1, 4, y_crest - y_sea + 2, ramp[4 if ki == 2 else 3])
				_r(img, kx, y_sea + 1, 3, 1, ramp[6 if ki == 2 else 5])
				_r(img, kx + 4, y_sea + 1, 1, y_crest - y_sea + 2, ramp[1])
		# Dark recessed arched tunnel mouth & iron sluice grate bars
		var arch_top := y_crest + 2
		var arch_h := maxi(3, y_toe - arch_top)
		for ax: int in range(cl + 1, cr - 1):
			var u := (float(ax - (cl + cr) * 0.5)) / maxf(1.0, float(cw_arch) * 0.5)
			var rise := roundi((1.0 - u * u) * 3.0)
			var top_a := maxi(y_crest, arch_top + 2 - rise)
			_r(img, ax, top_a, 1, y_toe - top_a, Color("142433"))
			if (ax - cl) % 5 == 2:
				_r(img, ax, top_a, 1, y_toe - top_a, IRON_HI)
		if winter:
			_r(img, cl + 2, y_sea + 1, cw_arch - 4, 1, Color("f4f9fc"))

	# 6. Seasonal grass & wildflower tufts along village verge (clearing pier/river/boatyard openings)
	var tc_dark := Color("84a1b5") if winter else Color("7c5b31") if autumn else Color("336339")
	var tc_mid := Color("adc4d4") if winter else Color("ab7e3c") if autumn else Color("599144")
	var tc_hi := Color("ecf6fb") if winter else Color("e0b458") if autumn else Color("98c952")
	var tx := 10
	var ti := roundi(x_start / 12.0)
	while tx < px_w - 10:
		var wx := x_start + float(tx) * 0.5
		var blocked := false
		for op: Vector2 in openings:
			if wx >= op.x and wx <= op.y:
				blocked = true
				break
		if not blocked:
			var k := C._hash(ti, 97, seed_base)
			_r(img, tx - 1, y_toe + 1, 5, 1, tc_dark)
			_r(img, tx, y_toe, 3, 1, tc_mid)
			_dot(img, tx + 1, y_toe - 1, tc_hi)
			if not winter and k % 4 == 0:
				_dot(img, tx + 2, y_toe - 1, C.PETALS[k % C.PETALS.size()])
		tx += 28 + (C._hash(ti, 5, seed_base) % 24)
		ti += 1

	return {"tex": ImageTexture.create_from_image(img), "h": float(px_h) * 0.5}

func draw_walk_surface(canvas: CanvasItem, polygon: PackedVector2Array, vis_override: Variant = null) -> void:
	if canvas == null or polygon.size() < 3:
		return
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for pt: Vector2 in polygon:
		if not pt.is_finite():
			return
		bounds = bounds.expand(pt)
	var vis_rect: Variant = vis_override
	if vis_rect is Rect2 and not bounds.grow(16.0).intersects(vis_rect as Rect2):
		return

	# Key by rounded bounds + vertex count (deterministic static Core polygons)
	var key := "%.1f:%.1f:%.1f:%.1f:%d" % [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y, polygon.size()]
	var baked: Dictionary = _walk_cache.get(key, {})
	if baked.is_empty():
		baked = _bake_walk_surface(bounds)
		if _walk_cache.size() >= 16:
			_walk_cache.clear()
		_walk_cache[key] = baked

	var pad := Vector2(3.0, 3.0)
	canvas.draw_texture_rect(
		baked["tex"] as Texture2D,
		Rect2(bounds.position - pad, Vector2(float(baked["w"]), float(baked["h"]))),
		false
	)

func _bake_walk_surface(bounds: Rect2) -> Dictionary:
	# Bake on native 2:1 half-world-unit grid matching HarborPaint.gd's warm timber planks!
	var pad_px := 6
	var inner_w := maxi(4, roundi(bounds.size.x * 2.0))
	var inner_h := maxi(4, roundi(bounds.size.y * 2.0))
	var px_w := inner_w + pad_px * 2
	var px_h := inner_h + pad_px * 2
	var img := Image.create(px_w, px_h, false, Image.FORMAT_RGBA8)
	var x0 := pad_px
	var y0 := pad_px
	var x1 := x0 + inner_w
	var y1 := y0 + inner_h
	var seed_val := roundi(bounds.position.x) * 31 + roundi(bounds.position.y)

	# 1. Soft ground/sand drop shadow on east & south sides
	_r(img, x0 + 2, y0 + 2, inner_w, inner_h + 1, Color(0.10, 0.14, 0.20, 0.28))

	# 2. Grounded weathered stone-and-timber landing steps at south entrance (village threshold!)
	var step_w := inner_w + 4
	_r(img, x0 - 2, y1 - 1, step_w, 6, LINE)
	_r(img, x0 - 1, y1, step_w - 2, 4, GRANITE_WARM[3])
	_r(img, x0 - 1, y1, step_w - 2, 1, GRANITE_WARM[5])
	_r(img, x0 - 1, y1 + 3, step_w - 2, 1, GRANITE_WARM[1])
	for sx: int in range(x0 + 4, x1 - 3, 6):
		_r(img, sx, y1, 1, 4, GRANITE_WARM[1])

	# 3. Salt-darkened timber support pilings tucked neatly along outer stringers
	# (Skip outer bumps on the long sea_pier since HarborPaint renders its own custom timber facade.)
	var is_long_pier := bounds.size.y > 90.0
	if not is_long_pier:
		for py: int in range(y0 + 10, y1 - 8, 22):
			for sx: int in [x0 - 2, x1 - 1]:
				_r(img, sx, py, 3, 7, BOARD_INK)
				_r(img, sx + 1, py, 1, 5, BOARD_DARK)
				_r(img, sx, py + 5, 3, 2, Color(0.12, 0.16, 0.22, 0.45))

	# 4. Hand-pixelled weathered cedar boardwalk deck planks
	_r(img, x0 - 1, y0 - 1, inner_w + 2, inner_h + 2, BOARD_INK)
	var py_cur := y0
	var row_i := 0
	while py_cur < y1:
		var ph := mini(5, y1 - py_cur)
		if ph < 2:
			break
		var k := C._hash(row_i, 19, seed_val)
		var base_c := BOARD_MID.lerp(BOARD_HI, 0.08 * float(k % 5))
		_r(img, x0, py_cur, inner_w, ph, BOARD_DARK)
		_r(img, x0 + 1, py_cur, inner_w - 2, maxi(1, ph - 1), base_c)
		_r(img, x0 + 1, py_cur, inner_w - 2, 1, base_c.lerp(BOARD_CREAM, 0.48))
		if ph >= 4:
			_r(img, x0 + 1, py_cur + ph - 2, inner_w - 2, 1, base_c.lerp(BOARD_DARK, 0.30))
		# Subtle wood grain streaks & iron nail heads
		if inner_w > 10:
			var gx := x0 + 3 + (k % maxi(1, inner_w - 9))
			_r(img, gx, py_cur + 1, mini(4 + (k % 3), x1 - gx - 3), 1, base_c.lerp(BOARD_DARK, 0.24))
			_dot(img, x0 + 3, py_cur + 2, BOARD_INK)
			_dot(img, x1 - 4, py_cur + 2, BOARD_INK)
			_dot(img, x0 + 3, py_cur + 1, BOARD_HI)
			_dot(img, x1 - 4, py_cur + 1, BOARD_HI)
		py_cur += ph
		row_i += 1

	# 5. Side stringer beams & sturdy mooring posts with rope wrap
	for sx: int in [x0, x1 - 3]:
		_r(img, sx, y0, 3, inner_h, BOARD_DARK)
		_r(img, sx, y0, 1, inner_h, BOARD_HI)
		_r(img, sx + 1, y0, 1, inner_h, BOARD_WARM)
		_r(img, sx + 2, y0, 1, inner_h, BOARD_INK)
		# Mooring bollards at ends & periodic intervals
		var post_ys: Array[int] = [y0 + 1, y1 - 6]
		var mid_y := y0 + 22
		while mid_y < y1 - 14:
			post_ys.append(mid_y)
			mid_y += 24
		for py_p: int in post_ys:
			_r(img, sx - 1, py_p, 5, 6, BOARD_INK)
			_r(img, sx, py_p + 1, 3, 4, BOARD_DARK)
			_r(img, sx, py_p + 1, 2, 2, BOARD_WARM)
			_r(img, sx, py_p + 1, 3, 1, BOARD_CREAM)
			if py_p == y0 + 1:
				# Coiled marine rope band on seaward end posts
				_r(img, sx, py_p + 3, 3, 1, BOARD_ROPE)

	# 6. North fishing-deck cap rail + small coiled fishing line detail
	_r(img, x0 - 1, y0 - 1, inner_w + 2, 3, BOARD_INK)
	_r(img, x0, y0, inner_w, 2, BOARD_WARM)
	_r(img, x0, y0, inner_w, 1, BOARD_CREAM)

	return {"tex": ImageTexture.create_from_image(img), "w": float(px_w) * 0.5, "h": float(px_h) * 0.5}

func draw_culvert_arch_overlay(canvas: CanvasItem, geometry: Dictionary, season: int, vis_rect: Rect2) -> void:
	# Draws the carved granite stone sluice parapet over the seawall river crossing
	# AFTER CoastWater so the shimmering creek flows cleanly UNDER the seawall bridge!
	if canvas == null or not geometry.has("dike_top") or not geometry.has("village_top"):
		return
	var beach := float(geometry.get("beach_top", 180.0))
	var crest := float(geometry.get("dike_top", 184.0))
	var village := float(geometry.get("village_top", 192.0))
	var sea_edge := maxf(beach, crest - 2.0)
	var toe := minf(village, crest + 8.0)
	var arch_rect := Rect2(233.0, sea_edge - 1.0, 20.0, (toe - sea_edge) + 2.0)
	if not vis_rect.grow(16.0).intersects(arch_rect):
		return
	var key := "culvert:%.1f:%.1f:%.1f:%d" % [sea_edge, crest, toe, season]
	var tex: Texture2D = _dike_cache.get(key) as Texture2D
	if tex == null:
		var px_w := 40
		var px_h := maxi(8, roundi((toe - sea_edge + 2.0) * 2.0))
		var img := Image.create(px_w, px_h, false, Image.FORMAT_RGBA8)
		var winter := season == 3
		var ramp: Array = GRANITE_WINTER if winter else GRANITE_WARM
		var y_top := 2
		var y_crest := maxi(4, roundi((crest - sea_edge) * 2.0) + y_top)
		var y_bot := px_h - 2
		# Flanking stone piers sitting flush with seawall top & toe (never overhanging grass)
		for bx: int in [1, px_w - 6]:
			_r(img, bx, y_top, 5, y_bot - y_top, ramp[0])
			_r(img, bx + 1, y_top + 1, 3, y_bot - y_top - 2, ramp[3])
			_r(img, bx + 1, y_top + 1, 1, y_bot - y_top - 3, ramp[5])
			_r(img, bx + 1, y_crest, 3, 1, ramp[1])
			_r(img, bx + 1, y_bot - 3, 3, 2, ramp[1])
			if not winter:
				_r(img, bx + 1, y_top, 3, 2, MOSS_A)
		# Horizontal granite coping & ashlar spandrel matching the seawall courses,
		# with a carved curved stone arch ring directly above the shadowed waterway!
		var span_l := 6
		var span_r := px_w - 6
		var mid_x := float(px_w) * 0.5
		var half_s := float(span_r - span_l) * 0.5
		var cap_h := maxi(3, y_crest - y_top)
		for ax: int in range(span_l, span_r):
			var u := (float(ax) - mid_x) / maxf(1.0, half_s)
			var arch_h := roundi((1.0 - u * u) * 5.0)
			var under_y := y_bot - 2 - arch_h
			var stone_h := maxi(4, under_y - y_top)
			# Solid granite bridge face
			_r(img, ax, y_top, 1, stone_h + 1, ramp[0])
			_r(img, ax, y_top + 1, 1, stone_h - 1, ramp[2])
			# Horizontal granite coping capstone strip aligned with seawall coping
			_r(img, ax, y_top + 1, 1, mini(cap_h, stone_h - 1), ramp[3])
			_r(img, ax, y_top + 1, 1, 1, ramp[5])
			if ax == span_l + 9 or ax == span_r - 10:
				_r(img, ax, y_top, 1, cap_h, ramp[0])
			elif ax == span_l + 10 or ax == span_r - 9:
				_dot(img, ax, y_top + 1, ramp[6])
			# Horizontal course seam at seawall crest line
			if y_crest < under_y - 2:
				_dot(img, ax, y_crest, ramp[0])
				_dot(img, ax, y_crest + 1, ramp[4])
			# Curved arch voussoir trim + proud central keystone just above the dark arch void
			var is_keystone := absf(float(ax) - mid_x) <= 1.6
			var ring_y := maxi(y_crest, under_y - 3)
			var ring_h := under_y - ring_y
			if ring_h > 0:
				var vc: Color = ramp[5] if is_keystone else (ramp[4] if ((ax - span_l) / 4) % 2 == 0 else ramp[3])
				_r(img, ax, ring_y, 1, ring_h, vc)
				if not is_keystone and (ax - span_l) % 4 == 0:
					_r(img, ax, ring_y, 1, ring_h, ramp[1])
				if is_keystone:
					_dot(img, ax, ring_y, ramp[6])
			# Recessed deep shadow + wrought-iron sluice grate bar tips beneath the arch crown
			_r(img, ax, under_y, 1, 2, Color(0.08, 0.14, 0.22, 0.80))
			if (ax - span_l) % 6 == 3 and under_y + 3 <= y_bot:
				_r(img, ax, under_y, 1, 3, IRON)
				_dot(img, ax, under_y + 1, IRON_HI)
		if winter:
			_r(img, 3, y_top + 1, px_w - 6, 2, Color("dcecf7"))
			_r(img, 5, y_top, px_w - 10, 1, Color("f6fbff"))
		tex = ImageTexture.create_from_image(img)
		_dike_cache[key] = tex
	canvas.draw_texture_rect(tex, Rect2(233.0, sea_edge - 1.0, 20.0, float(tex.get_height()) * 0.5), false)


