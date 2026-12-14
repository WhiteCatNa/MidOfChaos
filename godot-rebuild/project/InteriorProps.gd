extends "res://VillageKit.gd"
## Hand-pixelled interior furniture upgrades (smithy anvil, indoor town-hall
## community board, travelling merchant wagon) plus rich room wall props for
## Smithy, Town Hall, and Tide Mart (strictly outside walkable/interaction zones).

const ICE_WHITE := Color("d6ebf7")

var _room_cache: Dictionary = {}

func make(key: String) -> Image:
	match key:
		"anvil": _anvil()
		"hall_board": _hall_board()
		"travel_cart": _travel_cart()
		_: return null
	return img

func _anvil() -> void:
	# A single native 29 × 30 sprite. Warm reflected light on the left,
	# cool bevels on the upper face, iron bands around the cut stump.
	canvas(29,30,219)
	oval(15,27,10,2,INK)
	r(5,16,21,12,INK)
	for x: int in range(6,25):
		var grain: Color = [WOOD,HONEY,CLAY,OAK,BARK,WOOD][C._hash(x,1,17)%6]
		r(x,17,1,10,grain if x<20 else SHADE.get(grain,grain))
		r(x,18+x%5,1,1+x%3,WOOD)
	for y: int in [20,25]:
		r(5,y,21,3,INK)
		r(6,y+1,19,1,STONE)
		r(7,y+1,10,1,SLATE)
		for x: int in [8,14,22]: dot(x,y+1,BUTTER)
	oval(15,16,11,3,LINE)
	oval(15,16,10,2,OAK)
	r(6,13,19,4,INK)
	r(7,14,17,2,NAVY)
	r(7,14,12,1,FOG)
	for i: int in range(7):
		var inset := [0,2,3,3,3,2,0][i] as int
		r(7+inset,7+i,17-2*inset,1,INK)
		r(8+inset,7+i,15-2*inset,1,COAL if i<3 else STONE)
		r(8+inset,7+i,3,1,SLATE)
		dot(8+inset,7+i,EMBER if i<5 else STRAW)
	r(7,1,21,7,INK)
	r(8,2,19,5,STONE)
	r(8,2,19,2,FOG)
	r(8,2,15,1,HAZE)
	r(10,2,7,1,WHITE)
	r(8,4,19,1,TEAL)
	r(21,5,6,2,COAL)
	r(23,2,2,2,INK)
	for i: int in range(9):
		r(i,3,1,2+i/2,INK)
		if i>0: r(i,4,1,1+i/3,SLATE)
		if i>1: dot(i,4,HAZE)
	dot(10,5,FOAM)
	dot(11,5,IVORY)
	dot(16,11,FOG)

func _hall_board() -> void:
	# Carved civic cedar community bundle board for Town Hall (44x38 native px)
	canvas(44, 38, 277)
	# Heavy floor legs with brass shoes
	for px: int in [5, 34]:
		timber(px, 10, 5, 26, true)
		r(px - 1, 33, 7, 5, LINE)
		r(px, 34, 5, 3, BARK)
		r(px, 34, 5, 1, GOLD)
	# Deep carved mahogany-cedar frame & cork backing
	timber(3, 8, 38, 23)
	r(6, 11, 32, 17, BARK)
	r(7, 12, 30, 15, CLAY)
	for ry: int in [16, 21]:
		r(7, ry, 30, 1, WOOD)
	# Crown molding & carved coastal brass crest at top center
	timber(2, 5, 40, 5)
	r(4, 5, 36, 1, STRAW)
	oval(22, 6, 6, 5, LINE)
	oval(22, 6, 5, 4, GOLD)
	oval(22, 6, 3, 3, TEAL)
	dot(22, 5, WHITE)
	# Six colorful community bundle cards pinned neatly in 2x3 rows!
	var cards := [
		[8, 13, IVORY, SEA], [18, 13, STUCCO, VERMILION], [28, 13, BUTTER, GREEN],
		[8, 20, STUCCO, GOLD], [18, 20, IVORY, BLUE], [28, 20, BUTTER, EMBER],
	]
	for card: Array in cards:
		var cx: int = card[0]
		var cy: int = card[1]
		r(cx + 1, cy + 1, 8, 6, LINE)
		r(cx, cy, 8, 6, card[2])
		r(cx + 1, cy + 1, 6, 1, card[3])
		r(cx + 1, cy + 3, 5, 1, WOOD)
		r(cx + 1, cy + 4, 3, 1, SILL)
		dot(cx + 3, cy - 1, VERMILION)
	# Lower brass-trimmed chalk/ledger ledge
	timber(2, 28, 40, 4)
	r(4, 28, 36, 1, GOLD)

func _travel_cart() -> void:
	# Striped-canopy coastal travelling merchant wagon (88x56 native px)
	canvas(88, 56, 261)
	for x: int in range(10, 78):
		var u := (float(x) - 44.0) / 34.0
		var top_y := 6 + roundi(u * u * 8.0)
		var stripe := ((x - 10) / 8) % 2 == 0
		r(x, top_y, 1, 25 - top_y, LINE)
		r(x, top_y + 1, 1, 23 - top_y, VERMILION if stripe else IVORY)
		r(x, top_y + 1, 1, 4, EMBER if stripe else WHITE)
		if (x - 10) % 8 == 0:
			r(x, top_y + 1, 1, 23 - top_y, RUST if stripe else TAN)
	for i: int in range(17):
		var vx := 10 + i * 4
		var c := VERMILION if i % 2 == 0 else GOLD
		r(vx, 24, 4, 4, LINE)
		r(vx + 1, 24, 2, 3, c)
		dot(vx + 1, 24, WHITE if i % 2 == 1 else TANGERINE)
	r(12, 27, 64, 20, LINE)
	r(13, 28, 62, 18, WOOD)
	r(15, 29, 58, 9, NAVY)
	r(16, 30, 56, 7, DEEP)
	r(20, 31, 6, 6, TEAL)
	r(21, 32, 4, 4, MINT)
	dot(22, 32, WHITE)
	r(32, 30, 7, 7, CLAY)
	r(33, 31, 5, 5, GOLD)
	r(46, 31, 8, 6, RUST)
	r(47, 32, 6, 4, EMBER)
	dot(48, 32, LIME)
	r(60, 30, 7, 7, BLUE)
	r(61, 31, 5, 5, FOAM)
	timber(12, 37, 64, 4)
	for i: int in range(5):
		var px := 16 + i * 11
		r(px, 41, 9, 5, CLAY)
		r(px, 41, 8, 1, HONEY)
	for wx: int in [24, 64]:
		oval(wx, 47, 8, 8, LINE)
		oval(wx, 47, 7, 7, OAK)
		oval(wx, 47, 5, 5, LINE)
		oval(wx, 47, 4, 4, BARK)
		r(wx - 5, 47, 11, 1, HONEY)
		r(wx, 42, 1, 11, HONEY)
		oval(wx, 47, 2, 2, GOLD)
	r(76, 39, 10, 3, LINE)
	r(76, 40, 9, 1, OAK)

# ---------- HAND-PIXELLED ROOM SIDE PROPS (SMITH, HALL, JOJA) ----------

func _cached_tex(key: String) -> Texture2D:
	if _room_cache.has(key):
		return _room_cache[key] as Texture2D
	match key:
		"smith_coal_bin": _smith_coal_bin()
		"smith_weapon_rack": _smith_weapon_rack()
		"joja_shelf_left": _joja_shelf(false)
		"joja_shelf_right": _joja_shelf(true)
		"joja_bin_left": _joja_produce_bin(false)
		"joja_bin_right": _joja_produce_bin(true)
		"hall_banner": _hall_banner()
		"hall_map": _hall_map()
		"hall_bench": _hall_bench()
		_: return null
	var tex := ImageTexture.create_from_image(img)
	_room_cache[key] = tex
	return tex

func _smith_coal_bin() -> void:
	# Oak coal & glowing ore bin + stacked copper/iron/gold ingots (24x34)
	canvas(24, 34, 281)
	# Heavy slatted coal bunker
	r(1, 5, 22, 14, LINE)
	r(2, 6, 20, 12, WOOD)
	r(2, 6, 20, 2, OAK)
	for sy: int in [10, 14]:
		r(2, sy, 20, 1, BARK)
		r(2, sy + 1, 20, 1, CLAY)
	# Mound of dark charcoal & glowing orange coal nuggets
	oval(12, 6, 9, 4, INK)
	oval(12, 6, 8, 3, COAL)
	for c_pt: Array in [[6, 5, SLATE], [10, 4, STONE], [15, 5, SLATE], [9, 6, EMBER], [14, 6, GOLD]]:
		r(c_pt[0], c_pt[1], 3, 2, c_pt[2])
	# Stacked metal ingots neatly on lower timber pallet
	r(2, 20, 20, 13, LINE)
	r(3, 21, 18, 11, BARK)
	for row: int in range(3):
		var iy := 22 + row * 3
		var base_c := GOLD if row == 0 else FOG if row == 1 else EMBER
		var hi_c := WHITE if row == 0 else IVORY if row == 1 else GOLD
		for col: int in range(2):
			var ix := 4 + col * 8
			r(ix, iy, 7, 3, INK)
			r(ix + 1, iy, 5, 2, base_c)
			r(ix + 1, iy, 4, 1, hi_c)

func _smith_weapon_rack() -> void:
	# Wall-mounted forged hammer, iron tongs & tempered sea-blade rack (22x36)
	canvas(22, 36, 283)
	timber(1, 2, 20, 5)
	timber(1, 24, 20, 4)
	for px: int in [3, 17]:
		timber(px, 5, 3, 28, true)
	# Forged sledgehammer hanging on left
	r(6, 7, 2, 16, LINE)
	r(6, 7, 1, 15, HONEY)
	r(4, 19, 6, 5, INK)
	r(5, 20, 4, 3, SLATE)
	r(5, 20, 3, 1, HAZE)
	# Tempered coastal broadsword in center
	r(11, 6, 3, 14, INK)
	r(12, 7, 1, 12, ICE_WHITE)
	dot(12, 8, WHITE)
	r(9, 19, 7, 2, GOLD)
	r(11, 21, 3, 4, BARK)
	dot(12, 24, GOLD)
	# Crossed blacksmith tongs on right
	line(15, 7, 18, 22, INK, 2)
	line(18, 7, 15, 22, SLATE, 1)

func _joja_shelf(right_side: bool) -> void:
	# Stocked coastal retail merchandise display shelving unit (24x72)
	canvas(24, 72, 291 + int(right_side) * 7)
	# Clean marine-blue & white shelving cabinet frame
	r(1, 1, 22, 70, NAVY)
	r(2, 2, 20, 68, DEEP)
	r(2, 2, 20, 3, AIR)
	r(3, 2, 18, 1, FOAM)
	# 5 stocked retail shelves with colorful coastal goods (cans, jars, rope, fruit)
	var rows := [
		[VERMILION, GOLD, SEA],
		[TEAL, FOAM, EMBER],
		[GREEN, TIP, STRAW],
		[BLUE, ICE_WHITE, VERMILION],
		[OAK, HONEY, SEA],
	]
	for i: int in range(5):
		var sy := 7 + i * 12
		r(3, sy, 18, 9, INK)
		r(3, sy + 8, 18, 3, AIR)
		r(3, sy + 8, 18, 1, IVORY)
		# Stocked merchandise jars / tins / crates
		var pal: Array = rows[(i + int(right_side) * 2) % rows.size()]
		for j: int in range(3):
			var ix := 4 + j * 5 + (1 if right_side else 0)
			var col: Color = pal[j]
			r(ix, sy + 2, 4, 6, LINE)
			r(ix + 1, sy + 3, 2, 5, col)
			r(ix + 1, sy + 2, 2, 1, WHITE)
			dot(ix + 1, sy + 4, LIME)
		# Tiny brass price tag strip on shelf lip
		r(5, sy + 9, 4, 1, GOLD)
		r(13, sy + 9, 4, 1, GOLD)
	# Sturdy cabinet plinth
	r(1, 67, 22, 4, INK)
	r(2, 68, 20, 2, SLATE)

func _joja_produce_bin(right_side: bool) -> void:
	# Native 2:1 aspect coastal produce & dried-seafood display bin (24x36 -> 12x18 world)
	canvas(24, 36, 299 + int(right_side) * 5)
	r(1, 1, 22, 34, NAVY)
	r(2, 2, 20, 32, DEEP)
	r(2, 2, 20, 3, AIR)
	r(3, 2, 18, 1, FOAM)
	# Two angled timber produce crates brimming with coastal goods (citrus, kelp, tins)
	for row: int in range(2):
		var by := 7 + row * 13
		r(3, by, 18, 10, LINE)
		r(4, by + 1, 16, 8, WOOD)
		r(4, by + 1, 16, 2, OAK)
		var pal := [EMBER, GOLD, TANGERINE] if (row == 0) != right_side else [GREEN, SPRIG, MINT]
		for j: int in range(3):
			var px := 5 + j * 5
			oval(px + 2, by + 4, 2, 2, LINE)
			oval(px + 2, by + 4, 2, 1, pal[j])
			dot(px + 1, by + 3, WHITE)
		# Clean marine shelf lip + brass price tag
		r(3, by + 9, 18, 2, AIR)
		r(4, by + 9, 16, 1, IVORY)
		r(8, by + 10, 8, 1, GOLD)
	r(1, 32, 22, 3, INK)
	r(2, 33, 20, 1, SLATE)

func _hall_banner() -> void:
	# Embroidered marine-blue & gold coastal crest tapestry banner (16x24)
	canvas(16, 24, 293)
	r(1, 1, 14, 3, LINE)
	r(2, 2, 12, 1, GOLD)
	for y: int in range(4, 22):
		var cut := maxi(0, (y - 16) * 2)
		r(2, y, 12, 1, NAVY)
		if y < 17:
			r(3, y, 10, 1, TEAL)
			r(4, y, 8, 1, BLUE)
			r(3, y, 1, 1, GOLD)
			r(12, y, 1, 1, GOLD)
		else:
			if cut < 6:
				r(3 + cut / 2, y, 10 - cut, 1, TEAL)
	# Golden embroidered star-compass crest
	oval(8, 10, 3, 3, GOLD)
	oval(8, 10, 2, 2, BUTTER)
	dot(8, 10, WHITE)

func _hall_map() -> void:
	# Miniature relief of a finger of land meeting the sea.
	canvas(48,18,295)
	timber(0,0,48,18)
	r(1,1,46,16,GOLD)
	r(2,2,44,14,BARK)
	r(3,3,42,12,TEAL)
	for x: int in range(3,45):
		var k := C._hash(x,6,9)
		var y := roundi(10.+sin(x*.2)*2.+cos(x*.5))
		r(x,3,1,y-3,AIR if x%9 else BLUE)
		if k%4 == 0: dot(x,5+k%3,FOAM)
		if x in [26,27,28,29]: continue
		r(x,y-1,1,16-y,SAND)
		r(x,y,1,15-y,STRAW)
		if x>4: r(x,y+1,1,14-y,LEAF)
		if x>4: r(x,y+1,1,1,GREEN)
	for dx: int in [12,20,32]:
		r(dx,10,3,3,WHITE)
		r(dx-1,10,5,1,VERMILION)
		r(dx,9,3,1,VERMILION)
		dot(dx+1,12,BARK)
	r(40,4,1,5,GOLD)
	r(38,6,5,1,GOLD)
	dot(40,6,WHITE)

func _hall_bench() -> void:
	# Carved cedar civic gallery bench (14x42, vertical orientation for side walls)
	canvas(14, 42, 297)
	r(1, 2, 12, 38, LINE)
	r(2, 3, 10, 36, WOOD)
	r(3, 4, 8, 34, OAK)
	r(3, 4, 3, 34, HONEY)
	for y: int in [4, 14, 26, 36]:
		r(2, y, 10, 2, BARK)
		r(3, y, 8, 1, STRAW)

func draw_room_extras(canvas: CanvasItem, scene: String) -> void:
	if canvas == null:
		return
	match scene:
		"smith":
			canvas.draw_texture_rect(_cached_tex("smith_coal_bin"), Rect2(10.0, 34.0, 12.0, 17.0), false)
			canvas.draw_texture_rect(_cached_tex("smith_weapon_rack"), Rect2(138.0, 34.0, 11.0, 18.0), false)
		"hall":
			var btex := _cached_tex("hall_banner")
			canvas.draw_texture_rect(btex, Rect2(50.0, 3.0, 8.0, 12.0), false)
			canvas.draw_texture_rect(btex, Rect2(102.0, 3.0, 8.0, 12.0), false)
			canvas.draw_texture_rect(_cached_tex("hall_map"), Rect2(63.0, 4.5, 24.0, 9.0), false)
			var bench := _cached_tex("hall_bench")
			canvas.draw_texture_rect(bench, Rect2(10.0, 41.0, 7.0, 21.0), false)
			canvas.draw_texture_rect(bench, Rect2(143.0, 41.0, 7.0, 21.0), false)
		"joja":
			# Stocked coastal Tide Mart retail shelving + native-aspect produce bins flanking both walls
			canvas.draw_texture_rect(_cached_tex("joja_shelf_left"), Rect2(10.0, 29.0, 12.0, 36.0), false)
			canvas.draw_texture_rect(_cached_tex("joja_shelf_right"), Rect2(138.0, 29.0, 12.0, 36.0), false)
			canvas.draw_texture_rect(_cached_tex("joja_bin_left"), Rect2(10.0, 67.0, 12.0, 18.0), false)
			canvas.draw_texture_rect(_cached_tex("joja_bin_right"), Rect2(138.0, 67.0, 12.0, 18.0), false)
