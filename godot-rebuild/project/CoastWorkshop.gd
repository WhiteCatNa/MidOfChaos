extends "res://VillageKit.gd"
## The joiner's workshop. A paired end-grain medallion marks both the
## street and the timber rack. Feet and interaction points come from Core.
var _cache := {}

func picture(part: String, variant := 0) -> Texture2D:
	var key := "%s/%d" % [part, variant]
	if _cache.has(key): return _cache[key]
	season = variant if part == "front" else 0
	match part:
		"front": _facade()
		"table": _table(variant > 0)
		"timber": _pile()
		"back": _walls()
		"model": _tender()
		_: return null
	var tex := ImageTexture.create_from_image(finish() if part == "front" else img)
	_cache[key] = tex
	return tex

func _endgrain(x: int, y: int, radius: int) -> void:
	oval(x, y, radius, radius, LINE)
	oval(x, y, radius-1, radius-1, OAK)
	oval(x-1, y-1, radius-2, radius-2, BUTTER)
	if radius >= 5:
		oval(x-1, y-1, radius-3, radius-3, CLAY)
		oval(x-1, y-1, radius-4, radius-4, GOLD)
		line(x, y, x+radius-2, y-2, BARK)
	dot(x-1, y-1, CLAY)

func _log(x: int, y: int, length: int, size: int) -> void:
	r(x, y-size, length, size*2+1, LINE)
	r(x, y-size+1, length-1, size*2-1, BARK)
	r(x, y-size+1, length-2, size, OAK)
	r(x+1, y-size+1, length-3, 1, STRAW)
	for j: int in range(x+size+1, x+length-3, 5):
		r(j, y-1+(j+y)%3, 3, 1, WOOD)
	_endgrain(x, y, size)

func _facade() -> void:
	# A low tiled roof, visible rafters and a half-assembled lattice panel.
	canvas(86, 60, 6381)
	foundation(9, 52, 68, 7)
	wall(9, 23, 68, 30, SAND, TAN)
	for x: int in range(10, 76, 5):
		r(x, 25, 4, 27, HONEY if x%2 else OAK)
		r(x, 27, 1, 23, LIGHT)
		r(x+3, 31, 1, 21, CLAY)
	timber(9, 47, 68, 5)
	for x: int in [9, 27, 55, 73]:
		timber(x, 24, 4, 30, true)
	window(20, 38, 12, 12, false, true)
	window(65, 38, 12, 12, false, true)
	timber(7, 25, 72, 5)
	door(43, 55, 17, 22, JUNIPER, false, true)
	for i: int in range(4):
		r(36+i*4, 36, 3, 4, BUTTER if i<2 else STRAW)
	r(43, 35, 1, 18, DEEP)
	r(40, 44, 2, 3, GOLD)
	r(45, 44, 2, 3, GOLD)
	chimney(65, 7, 14)
	roof(0, 9, 86, 18, JUNIPER, 8, 2)
	for x: int in [7, 12, 19, 25, 58, 65, 72, 77]:
		timber(x, 25, 3, 4, true)
		dot(x+1, 26, BUTTER)
	gable(43, 26, 15, 17, WHEAT, BARK)
	# Round cross-section of a log above the door.
	_endgrain(43, 20, 7)
	r(31, 28, 24, 2, LINE)
	r(32, 28, 22, 1, HONEY)
	for side: int in [11, 70]:
		r(side, 28, 1, 6, LINE)
		oval(side, 34, 3, 4, BARK)
		oval(side, 34, 2, 3, TANGERINE)
		r(side-1, 32, 2, 4, LIME)
		r(side-1, 38, 3, 1, STRAW)
		r(side, 39, 1, 2, RUST)
	for i: int in range(3):
		_log(7+i*7, 53, 9, 4)
	for i: int in range(2):
		_log(10+i*7, 47, 9, 4)
	_log(14, 41, 8, 4)
	# Portable lattice on the right, leaning slats and pale snow caps.
	for i: int in range(3):
		var x := 62+i*6
		line(x-3, 53, x, 34+i, LINE, 5)
		line(x-2, 53, x+1, 35+i, OAK, 3)
		line(x-2, 53, x+1, 35+i, GOLD)
	timber(58, 44, 22, 4)
	planter(76, 53, 14, VERMILION)
	if season == 3:
		r(11, 37, 11, 2, WHITE)
		r(62, 34, 11, 2, WHITE)
		r(70, 50, 12, 2, WHITE)

func _blueprint(x: int, y: int, width: int, height: int) -> void:
	r(x, y, width, height, NAVY)
	r(x+1, y+1, width-2, height-2, TEAL)
	for row: int in range(y+3, y+height-1, 4): r(x+2, row, width-4, 1, BLUE)
	for col: int in range(x+3, x+width-1, 4): r(col, y+2, 1, height-4, BLUE)
	var mx := x+width/2
	var bottom := y+height-4
	var top := y+height/2
	var edge := width/3
	line(mx-edge, top, mx, y+3, IVORY)
	line(mx, y+3, mx+edge, top, IVORY)
	r(mx-edge, top, edge*2+1, 1, IVORY)
	for xx: int in [mx-edge, mx-edge/2, mx, mx+edge/2, mx+edge]:
		r(xx, top, 1, bottom-top, WHITE)
	r(mx-edge, bottom, edge*2+1, 1, IVORY)
	for i: int in [x+1, x+width-3]:
		r(i, y+1, 2, 2, GOLD)

func _table(built: bool) -> void:
	canvas(62, 36, 683)
	for x: int in [5, 49]:
		timber(x, 16, 7, 20, true)
		r(x, 30, 7, 4, COAL)
		r(x+1, 30, 5, 1, SLATE)
	timber(8, 25, 43, 4)
	r(0, 10, 62, 14, INK)
	r(1, 11, 60, 10, CLAY)
	r(2, 11, 58, 7, HONEY)
	r(2, 11, 57, 1, BUTTER)
	r(1, 18, 60, 1, STRAW)
	timber(1, 19, 60, 5)
	for i: int in range(7):
		r(12+i*5, 20, 2, 2, INK)
		r(12+i*5, 22, 2, 1, HONEY)
	r(45, 11, 12, 6, BARK)
	r(46, 10, 11, 5, BUTTER)
	r(47, 11, 9, 1, TAN)
	r(47, 13, 9, 1, TAN)
	line(48, 9, 54, 14, LINE)
	r(5, 7, 7, 9, LINE)
	r(6, 9, 5, 6, VERMILION)
	for i: int in range(3):
		line(7+i, 9, 4+i*4, 2-i, LINE, 2)
		line(7+i, 8, 4+i*4, 2-i, GOLD)
	if not built:
		_blueprint(16, 3, 26, 17)
		r(15, 3, 2, 17, LIME)
		r(42, 3, 2, 17, BUTTER)
	else:
		# The drawing has become a miniature glasshouse.
		r(17, 9, 25, 10, NAVY)
		r(18, 10, 23, 8, AIR)
		for j: int in range(8):
			r(17+j, 9-j, 25-j*2, 1, TEAL if j%2 else MINT)
		for x: int in range(18, 42, 5): r(x, 10, 1, 8, IVORY)
		r(28, 12, 4, 6, TEAL)
		r(18, 16, 8, 2, LEAF)
		r(34, 16, 7, 2, LEAF)
	# Small blue vise at the corner.
	r(3, 19, 9, 7, NAVY)
	r(4, 19, 7, 4, TEAL)
	r(4, 19, 6, 1, FOAM)
	r(7, 23, 1, 6, SHELL)
	r(6, 28, 3, 1, FOG)

func _pile() -> void:
	canvas(50, 33, 45)
	timber(0, 28, 49, 5)
	for x: int in [3, 43]: timber(x, 8, 4, 23, true)
	for row: int in range(3):
		for col: int in range(3-row, -1, -1):
			_log(7+col*8+row*4, 24-row*8, 14, 5)
	r(34, 6, 2, 20, GOLD)
	r(36, 6, 1, 20, BARK)
	r(32, 14, 11, 10, INK)
	r(33, 15, 9, 8, TEAL)
	_endgrain(37, 19, 4)

func _walls() -> void:
	canvas(320, 200, 272)
	timber(122, 6, 76, 26)
	_blueprint(126, 8, 68, 21)
	# A set of steamed ribs and oar blanks drying beside the window.
	for x: int in [26, 33, 40, 47]:
		timber(x, 13+x%4, 5, 36, true)
		r(x+1, 15+x%4, 2, 30, HONEY)
	timber(24, 32, 31, 4)
	for x: int in range(247, 295, 9):
		timber(x, 9+x%5, 7, 32+x%5, true)
	timber(244, 37, 53, 6)
	for i: int in range(86):
		var k := C._hash(i, 55, 793)
		var x := (124+k%72) if i<50 else (235+k%45)
		var y := (89+(k/71)%23) if i<50 else (136+(k/59)%18)
		r(x, y, 1+k%4, 1, BARK if i%3==0 else STRAW)
		if i%8 == 0:
			r(x, y-2, 2, 1, GOLD)
			r(x+2, y-1, 1, 1, LIGHT)
			dot(x+1, y, BUTTER)

func _tender() -> void:
	# A small harbour dinghy being built upside down on two trestles.
	canvas(68, 31, 214)
	for x: int in [12, 47]:
		timber(x, 14, 4, 17, true)
		timber(x+6, 14, 4, 17, true)
		timber(x-2, 16, 14, 4)
	for i: int in range(16):
		var side := roundi(pow((15-i)/15.0, 2.0)*18.0)
		r(side, 2+i, 68-side*2, 1, LINE)
		r(side+2, 2+i, 64-side*2, 1, [WOOD, CLAY, OAK, HONEY][i%4])
	for x: int in [15, 27, 40, 52]:
		line(x, 17, x+(34-x)/5, 4 if x<20 or x>45 else 2, BUTTER, 2)
	r(16, 0, 36, 3, LINE)
	r(17, 0, 34, 1, STRAW)

func room(view: Node2D, state: Dictionary) -> void:
	view.draw_texture_rect(picture("back"), Rect2(0, 0, 160, 100), false)
	view._add_object(picture("model"), Vector2(30, 43), 34, 15.5, 0.5, true)
	var desk: Variant = view._optional_place("carpenter_desk")
	if desk is Vector2:
		view._add_object(picture("table", int(state.get("has_greenhouse", false))), desk, 31, 18, 0.5, true)
	var rack: Variant = view._optional_place("wood_pile")
	if rack is Vector2:
		view._add_object(picture("timber"), rack, 25, 16.5, 0.5, true)
