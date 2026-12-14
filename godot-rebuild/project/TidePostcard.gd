extends Control
## 164 x 72 pixel vignette for the tide notes. Decorative motion only.
## Height, daylight and weather are frozen to the snapshot used by the card.
const TideNotes = preload("res://TideNotes.gd")
const DARK := Color("3d464c")
const INK := Color("522c21")
const WOOD := Color("8e6f68")
const SUN := Color("ebb371")
const RED := Color("98483d")
const ROOF := Color("c0663e")
const IVORY := Color("ffedbf")
const FOAM := Color("fff6dc")
const GRASS := Color("777f54")
const LEAF := Color("aba376")
const PINE := Color("335954")
const ROCK := Color("7c716c")
var _level := 0.0
var _night := false
var _storm := false
var _golden := false
var _crabs := 0
var _frame := 0
var _elapsed := 0.0

func setup(s: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var restored := TideNotes.returned(s)
	_crabs = 3 if restored > 0 and restored == s.rocks.size() else mini(2, (restored + 2) / 3)
	_level = clampf(float(s.get("tide_height", 0.5)), 0, 1)
	var minute := int(s.get("minute", 720))
	_night = minute < 300 or minute >= 1180
	_golden = minute <= 430 or minute >= 1020
	_storm = TideNotes.surge(s) or TideNotes.weather_label(s) in ["雨", "大风", "暴雨"]
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 0.24: return
	_elapsed = fmod(_elapsed, 0.24)
	_frame = (_frame + 1) % 120
	queue_redraw()

func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _sun(x: int, y: int) -> void:
	var widths: Array[int] = [2,4,5,5,6,6,6,6,6,5,5,4,2]
	for i: int in range(widths.size()):
		_r(x - widths[i], y + i, widths[i] * 2 + 1, 1, FOAM)

func _sky() -> void:
	var top := Color("7bb9c1")
	var mid := Color("add6cc")
	var low := Color("ffdfa0")
	if _golden:
		top = Color("979cb0"); mid = Color("efaf89"); low = Color("ffda93")
	if _night:
		top = Color("293855"); mid = Color("415879"); low = Color("708ca0")
	if _storm:
		top = Color("49566b"); mid = Color("738394"); low = Color("a1aba6")
	_r(0, 0, 164, 34, top)
	_r(0, 10, 164, 23, top.lerp(mid, 0.5))
	_r(0, 17, 164, 16, mid)
	_r(0, 23, 164, 10, mid.lerp(low, 0.5))
	_r(0, 27, 164, 6, low)
	if not _storm:
		_sun(108, 5 if _night else 14)
		if _night:
			for i: int in range(24): _r((i * 41 + i * i * 5) % 164, 1 + i * 13 % 22, 1, 1, FOAM)
	for p: Vector2i in [Vector2i(-6,10), Vector2i(53,13), Vector2i(84,24), Vector2i(134,7)]:
		var cloud := low if _night or _storm else FOAM
		_r(p.x, p.y, 23, 1, cloud)
		_r(p.x + 4, p.y - 2, 14, 2, cloud)
		_r(p.x + 7, p.y - 3, 7, 1, cloud)
		_r(p.x + 20, p.y + 2, 11, 1, cloud)
	for x: int in range(0,164,2):
		var h := 2 + roundi(2 * sin(x * 0.146) + 1.7 * sin(x * 0.064)) + (3 if x > 130 else 0)
		if h > 0: _r(x, 33 - h, 2, h, Color("818b92") if _golden else Color("63848e"))
		if x > 120:
			var ridge := maxi(0, (x - 119) / 6 + roundi(1.4 * sin(x * 0.31)))
			if ridge > 0: _r(x, 34 - ridge, 2, ridge, PINE)
	if not _storm and not _night:
		for p: Vector2i in [Vector2i(76,9),Vector2i(83,6),Vector2i(88,12)]:
			var lift := (_frame / 2 + p.x) % 2
			_r(p.x, p.y, 2, 1, DARK)
			_r(p.x - 2, p.y - lift, 2, 1, DARK)
			_r(p.x + 2, p.y - lift, 2, 1, DARK)

func _bay() -> void:
	var sea := Color("438895") if not _storm else Color("526f78")
	var shoal := Color("69b4ae") if not _storm else Color("749191")
	_r(0, 33, 164, 39, sea)
	_r(0, 33, 164, 1, Color("80c4c1"))
	_r(0, 41, 164, 31, sea.lerp(shoal, 0.4))
	_r(0, 48, 164, 24, shoal)
	for i: int in range(62):
		var x := (i * 29 + i * i * 2) % 164
		var y := 34 + (i * 11) % 29
		_r(x, y, 1 + (i + _frame) % 5, 1, sea if i % 3 else Color("a9d8cc"))
	if not _storm:
		for y: int in range(34, 53, 2):
			var glint := (y * 7 + _frame / 2) % 9
			_r(103 + glint, y, 3 + (y + _frame) % 6, 1, IVORY if y < 45 else SUN)
			_r(101 - glint, y + 1, 3, 1, IVORY)
	var water := 48 + roundi(_level * 19)
	for x: int in range(0, 164, 2):
		var edge := water + roundi(2.0 * sin(x * 0.1) + sin(x * 0.32 + _frame * PI / 6.0)) - maxi(0, (x - 115) / 5)
		_r(x, edge, 2, 72 - edge, Color("e5b677"))
		_r(x, edge + 3, 2, 72 - edge - 3, Color("f2cf91"))
		_r(x, edge - 1, 2, 1, FOAM)
		if x % 8 == 0: _r(x, edge - 3, 3, 1, IVORY)
		if x % 6 == 0: _r(x, edge + 4 + x % 5, 1 + x % 3, 1, Color("bc865b"))
	for p: Vector2i in [Vector2i(96,54), Vector2i(120,62), Vector2i(84,65), Vector2i(54,59)]:
		if p.y < water + 4: continue
		_r(p.x - 5, p.y, 11, 2, WOOD)
		_r(p.x - 3, p.y - 1, 8, 3, shoal)
		_r(p.x - 2, p.y, 3, 1, FOAM)
		_r(p.x + 6, p.y - 1, 3, 1, RED)
		_r(p.x + 7, p.y - 2, 1, 3, ROOF)
		_r(p.x + 5, p.y, 1, 1, ROOF)

	if _level < 0.47 and not _storm:
		for i: int in range(_crabs):
			_crab(68 + i * 19 + roundi(3.0 * sin(_frame * PI / 12.0 + i)), [67, 59, 68][i], i)

func _crab(x: int, y: int, i: int) -> void:
	var bob := (_frame / 2 + i) % 2
	_r(x - 4, y + 2, 9, 1, Color("c98e61"))
	_r(x - 3, y - 1, 7, 3, RED)
	_r(x - 2, y - 2, 5, 3, Color("df6535"))
	for side: int in [-1, 1]:
		_r(x + side, y - 2, 1, 1, INK)
		_r(x + 3 * side, y + 1 + bob, 1, 1, INK)
		_r(x + 4 * side, y - bob, 1, 1, RED)
		_r(x + 5 * side - 1, y - 2 - bob, 3, 2, ROOF)
		_r(x + 5 * side, y - 2 - bob, 1, 1, SUN)

func _headland() -> void:
	for x: int in range(0,63,3):
		var y := 29 + x / 6 + roundi(1.7 * sin(x * 0.22))
		_r(x, y, 3, 43 - y, DARK)
		_r(x, y, 3, 3, GRASS)
		_r(x, y, 3, 1, LEAF)
		if x % 4 != 0: _r(x, y + 4, 2, 2, ROCK)
		if x % 5 != 0: _r(x, 43, 4, 1, IVORY)
	for x: int in [1, 7, 13, 19, 43]:
		var base := 32 + x / 9
		var h := 9 + x * 5 % 9
		_r(x, base - h, 1, h, INK)
		for i: int in range(h - 2):
			var d := 1 + i / 4
			_r(x - d, base - h + i, d * 2 + 1, 1, PINE)
			if i % 3 != 2: _r(x - d, base - h + i, d, 1, GRASS)
	# Beacon tower, lantern gallery and attached keeper's cottage.
	_r(24, 31, 16, 3, INK)
	_r(25, 23, 14, 9, DARK)
	_r(26, 15, 12, 12, INK)
	_r(27, 15, 10, 16, IVORY)
	_r(26, 25, 11, 6, IVORY)
	_r(34, 16, 3, 15, Color("b9a288"))
	_r(27, 19, 10, 4, ROOF); _r(34, 19, 3, 4, RED)
	_r(30, 17, 2, 2, DARK); _r(30, 24, 2, 2, DARK)
	_r(30, 28, 3, 4, INK); _r(31, 29, 1, 3, WOOD)
	_r(24, 13, 16, 3, INK); _r(25, 13, 14, 1, RED)
	_r(27, 8, 10, 5, DARK); _r(28, 9, 8, 4, SUN)
	_r(29, 9, 3, 3, FOAM); _r(33, 9, 1, 4, INK)
	_r(26, 7, 12, 2, INK); _r(28, 5, 8, 2, RED)
	_r(30, 4, 4, 2, ROOF); _r(31, 2, 1, 3, INK)
	_r(30, 2, 3, 1, RED)
	_r(39, 29, 15, 7, DARK); _r(40, 29, 13, 6, IVORY)
	_r(42, 31, 3, 4, WOOD); _r(48, 31, 3, 2, DARK)
	_r(47, 23, 3, 4, INK)
	for i: int in range(5):
		_r(42 - i, 25 + i, 9 + i * 2, 1, ROOF if i < 3 else RED)

func _foreground() -> void:
	var y := 42 + (_frame / 3) % 2
	_r(73, y + 4, 17, 1, DARK)
	_r(72, y, 20, 2, INK); _r(74, y + 2, 16, 2, RED)
	_r(73, y, 17, 1, SUN); _r(81, y - 16, 1, 16, INK)
	for i: int in range(12):
		var w := 1 + i * 2 / 3
		_r(81 - w, y - 13 + i, w, 1, IVORY)
		_r(82, y - 10 + i * 3 / 4, 1 + i / 2, 1, SUN)
	_r(82, y - 16, 6, 1, RED); _r(82, y - 15, 3, 1, RED)
	for x: int in range(0, 46, 5):
		var top := 55 + x / 5
		_r(x, top, 5, 12, INK); _r(x, top + 1, 4, 9, Color("ad7151"))
		_r(x, top + 1, 4, 1, SUN); _r(x + 1, top + 4, 1, 4, WOOD)
	for x: int in [7, 36, 137, 158]:
		var top := 46 + (x % 5) * 2
		_r(x, top, 7, 72 - top, INK)
		_r(x + 1, top + 1, 4, 71 - top, WOOD)
		_r(x + 1, top, 5, 2, SUN)
		_r(x + 2, top + 5, 1, 11, DARK)
		_r(x - 1, top + 3, 9, 1, IVORY)
		_r(x - 1, top + 5, 9, 1, SUN)
	for x: int in range(9, 39):
		var ry := 54 + roundi(sin(PI * (x - 9) / 29.0) * 5.0)
		_r(x, ry, 1, 2, INK); _r(x, ry, 1, 1, IVORY)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(3, 3))
	_sky()
	_bay()
	_headland()
	_foreground()
	if _storm:
		for i: int in range(48):
			_r((i * 73 - _frame * 2 + 328) % 164, (i * 17 + _frame * 4) % 72, 1, 3, Color(0.85,0.94,0.99,0.45))
	if _night or _storm:
		_r(0, 0, 164, 72, Color(0.08,0.13,0.27,0.42 if _night else 0.25))
		_r(29, 9, 6, 3, SUN)
		_r(29, 9, 3, 2, FOAM)
		_r(48, 31, 3, 2, SUN)
