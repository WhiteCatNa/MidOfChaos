extends "res://VillageKit.gd"
## A pop-up stall above the boardwalk. The same pitch is reused throughout
## the year. Only the calendar, opening and collection change the display.
const DAYS := [13,24,39,56,71,72,83,92,99,100,101,109]
const CLOTH := [TERRA, [LINE,WINE,Color("95526b"),Color("ba7686"),Color("da9c9d"),BLUSH,IVORY],
	OCEAN, JUNIPER, TERRA, WHEAT, [INK,NAVY,Color("2c446e"),Color("52377c"),Color("805ac2"),Color("738fe0"),IVORY],
	OCEAN, JUNIPER, OCEAN, [INK,ROOT,LEAF,GREEN,SPRIG,TIP,LIME], TERRA]
var _pictures := {}
var lights := preload("res://FestivalLights.gd").new()
var _tone: Array
var _opened: bool

func street(view: Node, state: Dictionary) -> void:
	if str(state.get("festival_name","")).is_empty(): return
	var point: Variant = view._optional_place("festival")
	if not point is Vector2 or not (point as Vector2).is_finite(): return
	var index := int(state.get("season",0))*28 + int(state.get("season_day",0))
	var open: bool = state.get("festival_open",false) == true
	var claimed: bool = state.get("festival_claimed",false) == true
	var stall := picture(index,open,claimed)
	if stall == null: return
	# The front skirt sits behind the point where the player stops.
	var foot: Vector2 = point + Vector2(4.5,-2.5)
	view._add_object(stall,foot,38.0,27.0,0.5,true)
	if open:
		if view._is_coastal_layout():
			var minute := float(state.get("minute",960.))
			if index == 71: lights.evening(view,minute)
			if index == 56: lights.moon_tide(view,minute)
		for side: int in [-1,1]:
			view._push_emissive(foot+Vector2(side*13.0,-11.5),8.,Color("ffd173"),.39)
		view._push_emissive(foot+Vector2(.0,-18.),8.,Color("fff1ad"),.18)

func picture(day: int, open: bool, claimed: bool) -> Texture2D:
	var n := DAYS.find(day)
	if n < 0: return null
	var key := n*3+(2 if claimed else 1 if open else 0)
	if _pictures.has(key): return _pictures[key]
	canvas(76,54,day)
	_tone = CLOTH[n]
	_opened = open
	_frame()
	_awning()
	_badge(day)
	for x: int in [12,64]: _lamp(x)
	_counter(day,claimed)
	var tex := ImageTexture.create_from_image(img)
	_pictures[key] = tex
	return tex

func _frame() -> void:
	for x: int in [7,64]:
		timber(x,9,5,44,true)
		r(x+1,11,1,37,HONEY)
		for y: int in [24,35,46]:
			r(x-1,y,7,3,LINE)
			r(x,y,5,1,LIGHT)
			r(x+1,y+1,3,1,OAK)
		r(x-1,50,7,4,COAL)
		r(x,50,5,2,SLATE)
	timber(7,21,62,5)
	r(13,26,50,2,LINE)
	for x: int in [17,27,37,47,57]:
		for j: int in range(5): r(x-4+j,26+j,8-2*j,1,[_tone[4],STRAW,SEA][(x/10)%3])
		r(x-3,27,5,1,BUTTER)
	# Two split curtains leave an opening behind the server.
	for x: int in [14,52]:
		r(x,26,10,14,LINE)
		r(x+1,27,8,12,_tone[1])
		r(x+1,27,5,11,_tone[2])
		r(x+1,31,7,1,_tone[4])
		r(x+2,27,1,10,_tone[3])
	# The keeper wears a knotted teal kerchief.
	r(41,34,11,9,NAVY)
	r(42,34,8,7,SEA)
	r(44,35,5,5,BUTTER)
	oval(46,31,5,5,INK)
	r(42,29,8,6,TAN)
	r(42,29,7,5,STUCCO)
	r(43,30,1,2,LINE)
	r(47,30,1,2,LINE)
	r(44,33,2,1,RUST)
	dot(42,32,EMBER)
	r(41,26,11,3,NAVY)
	r(42,25,8,3,TEAL)
	r(43,25,6,2,SEA)
	r(42,27,9,1,MINT)
	r(50,26,3,2,ROOT)
	r(51,27,3,3,SEA)

func _awning() -> void:
	# Canvas stretches over nine battens, with a narrow shadow at each join.
	for y: int in range(11):
		var half := 27+y*7/10
		r(37-half,9+y,2*half+2,1,LINE)
		for x: int in range(-half+1,half):
			var v := (x+half-1)*9
			var stripe := v/(half*2-1)
			var seam := v%(half*2-1) < 9
			var darken := int(y>=8)+int(seam)+int(x>22)
			var tint: Color = _tone[maxi(1,5-darken)] if stripe%2==0 else [IVORY,STUCCO,LIGHT,TAN][darken]
			dot(38+x,9+y,tint)
	r(10,8,56,2,LINE)
	r(11,8,53,1,HONEY)
	r(3,19,70,3,LINE)
	r(4,19,68,1,BUTTER)
	for i: int in range(9):
		var x := 6+i*7
		r(x,20,8,4,LINE)
		r(x+1,23,6,2,LINE)
		r(x+1,20,6,4,_tone[2] if i%2==0 else TAN)
		r(x+1,20,6,3,_tone[4] if i%2==0 else STUCCO)
		r(x+1,20,6,1,_tone[5] if i%2==0 else LIME)
		dot(x+2,21,WHITE)
	for x: int in [9,66]:
		r(x,2,2,10,LINE)
		r(x,2,1,7,OAK)
		r(x-1,1,4,2,GOLD)
		for j: int in range(4):
			var wide := 9-j*2
			r(x+2 if x==9 else x-wide,3+j,wide,1,VERMILION if x==9 else SEA)
			dot(x+3 if x==9 else x-2,3+j,BUTTER)

func _badge(day: int) -> void:
	oval(38,12,12,11,INK)
	oval(38,12,11,10,WOOD)
	oval(38,11,10,9,GOLD)
	oval(38,11,9,8,BARK)
	oval(38,11,8,7,NAVY)
	dot(31,6,WHITE)
	dot(44,5,LIME)
	match day:
		13:
			oval(38,12,5,6,OAK)
			oval(38,11,4,5,STUCCO)
			r(37,5,3,2,IVORY)
			r(34,12,9,2,EMBER)
			for x: int in [35,38,41]: dot(x,12,WHITE)
			r(36,7,2,3,WHITE)
		24:
			_bloom(38,11,BLUSH)
			_bloom(42,8,STUCCO)
		39,92,99:
			oval(37,11,5,3,MINT if day==39 else FOAM)
			for i: int in range(4): r(41+i,10-i,1,3+i*2,STRAW if day==39 else IVORY)
			r(34,12,7,2,STUCCO)
			dot(34,10,INK)
			if day==92: r(35,15,7,1,WHITE)
			if day==99: r(38,8,1,6,IVORY)
		56:
			for x: int in range(34,44,3):
				line(x,10,x-1,14,MINT)
				line(x-1,14,x,16,SEA)
			oval(38,9,6,3,AIR)
			oval(38,8,5,3,FOAM)
			oval(37,8,3,2,IVORY)
			r(33,11,10,1,WHITE)
		71:
			oval(38,11,6,5,Color("c84539"))
			oval(38,11,4,5,EMBER)
			oval(38,11,2,5,GOLD)
			r(35,6,7,1,STRAW)
			r(35,15,7,1,STRAW)
			r(38,16,1,2,EMBER)
		72,83:
			for x: int in [34,38,42]:
				oval(x,12,3,4,OAK)
				oval(x,12,2,4,TANGERINE)
			r(37,6,2,3,GREEN)
			r(39,6,3,2,SPRIG)
			if day==83:
				r(35,11,2,2,LINE)
				r(40,11,2,2,LINE)
				r(36,14,5,1,LINE)
				dot(39,14,GOLD)
		100:
			oval(41,11,3,3,STUCCO)
			oval(41,11,2,2,NAVY)
			oval(37,13,5,3,EMBER)
			r(34,7,6,7,HONEY)
			r(33,6,8,2,BUTTER)
			r(35,8,2,6,GOLD)
			dot(35,8,WHITE)
		101:
			r(37,10,2,7,GREEN)
			oval(35,9,3,2,SPRIG)
			oval(41,8,3,2,GREEN)
			line(34,8,38,11,TIP)
			line(38,10,42,7,TIP)
			r(34,15,8,1,BUTTER)
		109:
			oval(38,13,6,4,AIR)
			oval(38,12,6,2,LIME)
			r(35,15,5,1,WHITE)
			r(37,5,1,4,IVORY)
			r(40,6,1,3,FOAM)

func _bloom(x: int,y: int,hue: Color) -> void:
	for p: Vector2i in [Vector2i(-3,0),Vector2i(0,-3),Vector2i(3,0),Vector2i(0,3)]:
		oval(x+p.x,y+p.y,2,2,hue)
	oval(x,y,2,2,HONEY)
	oval(x,y-1,1,1,BUTTER)

func _lamp(x: int) -> void:
	r(x-1,22,2,18,LINE)
	oval(x,31,5,6,INK)
	oval(x,31,4,5,RUST)
	oval(x,31,3,5,TANGERINE if _opened else VERMILION)
	oval(x,31,2,4,GOLD if _opened else EMBER)
	r(x-1,28,2,6,LIME if _opened else STRAW)
	for y: int in [25,36]:
		r(x-3,y,7,2,BARK)
		r(x-2,y,4,1,STRAW)
	r(x,38,1,3,EMBER)
	r(x-1,40,3,2,STRAW)

func _counter(day: int, claimed: bool) -> void:
	timber(14,41,48,12)
	r(15,42,46,10,WOOD)
	r(15,43,46,1,OAK)
	for x: int in range(17,62,6):
		r(x,45,1,6,BARK)
		r(x+1,46,1,5,CLAY)
	timber(11,39,54,5)
	r(14,39,46,1,BUTTER)
	for x: int in [18,47]:
		r(x,40,12,13,LINE)
		r(x+1,40,10,12,_tone[2])
		r(x+1,40,9,10,_tone[3])
		r(x+1,40,10,1,_tone[5])
		r(x+1,49,10,1,BUTTER)
		line(x+2,47,x+5,44,IVORY)
		line(x+5,44,x+9,47,IVORY)
		r(x+5,46,2,2,GOLD)
	# Covered baskets at dawn, a seasonal sample at opening, a tied ribbon
	# at closing. Taking a keepsake doesn't make the whole market disappear.
	if not _opened:
		for x: int in [21,34,56]:
			oval(x,36,6,4,BARK)
			oval(x,36,5,3,OAK)
			r(x-5,35,11,2,TAN)
			r(x-4,34,7,1,LIGHT)
			r(x,33,2,7,TEAL)
		return
	oval(26,37,10,3,BARK)
	oval(26,36,9,2,HONEY)
	for i: int in range(4):
		var x := 20+i*4
		if day==24: _bloom(x,35+i%2,BLUSH if i%2 else WHITE)
		elif day==13:
			oval(x,35-i%2,2,3,BARK)
			oval(x,35-i%2,1,2,[BLUSH,WHITE,MINT,BUTTER][i])
		else:
			oval(x,35-i%2,2,2,_tone[4])
			r(x-1,34-i%2,2,1,_tone[6])
	r(17,37,19,2,OAK)
	r(18,37,17,1,GOLD)
	r(52,34,9,6,LINE)
	r(53,35,7,4,TAN)
	r(52,34,9,1,STRAW)
	r(55,34,2,5,VERMILION)
	if claimed:
		r(51,32,11,3,LEAF)
		line(53,32,55,34,TIP)
		line(55,34,59,30,MINT)
	else:
		oval(53,32,2,1,EMBER)
		oval(58,32,2,1,VERMILION)
		r(55,32,2,2,GOLD)
