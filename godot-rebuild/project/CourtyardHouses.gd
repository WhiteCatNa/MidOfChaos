extends "res://VillageKit.gd"
## Modest side elevations. A house with a public door has steps and a
## handle. The owners of these private porches work out front.
const SIZE := {
	"miner_court":Vector2i(72,64), "sail_court":Vector2i(72,60),
	"herb_court":Vector2i(76,56), "book_court":Vector2i(68,54)
}
const WINDOWS := {
	"miner_court":Vector2(-6.,-9.5), "sail_court":Vector2(-8.,-10.),
	"book_court":Vector2(6.5,-9.), "herb_court":Vector2(5.,-9.)
}
const LICHEN := [INK, Color("35414a"),Color("435453"),Color("556962"),Color("6a8577"),Color("8aa393"),Color("c0ccae")]
const OXIDE := [LINE,Color("5b373b"),Color("814040"),Color("a3543e"),Color("bc6a43"),Color("e68d57"),LIGHT]
const TAR := [INK,Color("283040"),Color("374456"),Color("455973"),Color("58728c"),Color("7996ad"),HAZE]
var _textured := {}

func texture(key: String, quarter: int) -> Texture2D:
	if not SIZE.has(key): return null
	var code := key+str(quarter)
	if _textured.has(code): return _textured[code]
	season = quarter
	var size: Vector2i = SIZE[key]
	canvas(size.x,size.y,key.hash()%1231)
	match key:
		"miner_court": _miner()
		"sail_court": _sail()
		"book_court": _books()
		"herb_court": _herbs()
	var art := finish()
	if season==3:
		# Snow catches in the lee of the ridge. Leave the warm eaves
		# and the lowest rows exposed above the windows.
		for zone: Rect2i in roof_zones:
			for x: int in range(zone.position.x+7,zone.end.x-7):
				var k:=C._hash(x/4,zone.position.y,salt)
				var y:=zone.position.y
				if art.get_pixel(x,y).a<.9: continue
				r(x,y-1,1,1+k%3,Color("c1d6da"))
				r(x,y-1,1,1,Color("f6f7e9"))
	var tex := ImageTexture.create_from_image(art)
	_textured[code] = tex
	return tex

func row(view: Node2D, bases: Array, bounds: Rect2) -> void:
	var minute := float(view._state.get("minute",720.))
	var night := maxf(smoothstep(995.,1135.,minute),1.-smoothstep(307.,398.,minute))
	for base: Variant in bases:
		if not base is Dictionary or not SIZE.has(base.get("id")): continue
		var p: Variant = base.get("pos")
		if not p is Vector2 or not p.is_finite() or not bounds.has_point(p): continue
		var key := str(base.id)
		var native := Vector2(SIZE[key])*.5
		var index: int = view._objects.size()
		view._add_object(texture(key,view._season),p,native.x,native.y,.5,true)
		if view._objects.size()<=index: continue
		view._objects[index].facade=key
		var light := night*(1.-.82*smoothstep(1270.,1350.,minute)) if key!="book_court" else night
		if light>.01: view._push_emissive(p+WINDOWS[key],11.,Color("ffb555"),light*.57)

func _bricks(x: int,y: int,cols: int,rows: int) -> void:
	for j: int in rows:
		for i: int in cols:
			var k := C._hash(i,j,salt)
			var xx:=x+i*6+(j%2)*3
			var yy:=y+j*4
			r(xx,yy,5,3,CLAY if k%3 else OAK)
			r(xx,yy,5,1,TAN if k%4 else LIGHT)

func _miner() -> void:
	# A patched slate roof over brick, kindling under the lean-to and a
	# coal-stained blue overshirt left on its peg.
	foundation(6,56,60,7)
	wall(6,28,60,29,CLAY,BARK)
	_bricks(9,31,8,6)
	roof(1,14,60,18,TAR,6,1)
	chimney(15,5,17)
	r(38,20,9,6,STONE)
	r(39,21,7,1,FOG)
	r(39,22,1,3,SLATE)
	dot(45,24,HAZE)
	window(24,45,14,13,true)
	timber(44,39,4,22,true)
	timber(62,39,4,22,true)
	r(48,40,14,17,BARK)
	for i: int in range(3):
		for j: int in range(3-i%2):
			var x:=49+5*j+i%2*2
			var y:=56-i*4
			oval(x,y,3,2,LINE)
			oval(x,y,2,1,OAK if j%2 else TAN)
			dot(x-1,y,STRAW)
			dot(x+1,y,WOOD)
	roof(40,30,31,9,OXIDE,5,0)
	r(34,39,9,2,LINE)
	r(38,36,1,5,GOLD)
	r(35,41,7,13,NAVY)
	r(33,42,11,6,DEEP)
	r(35,41,6,10,TEAL)
	r(38,41,1,12,NAVY)
	r(35,46,3,1,AIR)
	r(34,43,1,3,BLUE)
	r(39,41,2,2,IVORY)
	r(37,55,6,3,LINE)
	r(35,57,9,2,BARK)
	dot(41,54,CLAY)

func _sail() -> void:
	# A shutter and a faded stitched sail hanging over the parapet.
	foundation(6,53,60,6)
	wall(6,26,60,29,IVORY,SHELL)
	roof(0,12,72,18,OXIDE,8,2)
	timber(41,11,21,12,true)
	gable(51,15,12,10,OXIDE,CLAY)
	r(45,13,13,8,BARK)
	for j: int in range(3):
		r(46,14+j*2,11,1,LIGHT)
	window(20,40,12,12,true)
	timber(36,29,4,26,true)
	timber(39,34,22,17)
	for i: int in 20:
		var k:=C._hash(i/3,21,salt)
		var y:=34+(i/4)%2
		var length:=15+i/5+k%2
		r(40+i,y,1,length+1,LINE)
		r(40+i,y,1,length,SAND if k%3 else IVORY)
		r(40+i,y+4,1,3,AIR if i%5 else TEAL)
		r(40+i,y+8,1,1,TEAL)
		if i%4==0: dot(40+i,y+length-2,TAN)
	r(43,32,2,5,WOOD)
	r(56,32,2,5,CLAY)
	r(45,50,5,3,BLUSH)
	dot(45,51,WOOD)
	planter(17,53,23,VERMILION)

func _books() -> void:
	foundation(4,47,60,6)
	wall(4,20,60,28,STUCCO,LIGHT)
	roof(0,6,68,17,LICHEN,5,2)
	window(47,35,13,13,true)
	# Uneven old books. The top shelf is recessed into the wall, the
	# lower shelf projects and has one sewn pamphlet spread out to air.
	timber(7,26,26,23)
	r(9,27,22,19,INK)
	for j: int in 2:
		var x:=10
		var y:=35+j*10
		while x<29:
			var n:=C._hash(x,j,63)
			var length:=5+n%4
			var wide:=2+(n/5)%2
			var color: Color=[VERMILION,BLUE,LEAF,TAN,IVORY,WINE][(n/13)%6]
			r(x,y-length,wide,length,color)
			r(x,y-length,1,length,BARK)
			dot(x+1,y-2,BUTTER)
			x+=wide
		r(8,y,24,2,CLAY)
		r(8,y,24,1,TAN)
	timber(14,46,28,6)
	r(18,43,16,5,WOOD)
	r(19,42,7,5,IVORY)
	r(26,43,7,5,BUTTER)
	r(20,43,4,1,SILL)
	r(21,45,3,1,SILL)
	r(28,44,4,1,CLAY)
	r(26,42,1,5,TAN)
	line(26,48,25,51,VERMILION)
	planter(54,47,15,BUTTER)

func _herbs() -> void:
	foundation(5,49,66,6)
	wall(5,21,66,29,IVORY,SAND)
	roof(0,8,76,16,JUNIPER,7,2)
	chimney(62,3,10)
	window(48,37,14,12,false)
	timber(33,25,4,26,true)
	r(7,27,26,20,BARK)
	r(8,27,25,2,OAK)
	var green: Color=[GREEN,LEAF,OAK,TEAL][season]
	for j: int in 3:
		var x:=13+7*j
		var y:=30+j%2*2
		r(x,27,1,4,HONEY)
		for i: int in range(-2,3):
			var tip := y+7+C._hash(i+2,j,salt)%5
			line(x,y,x+i,tip,ROOT)
			line(x,y+1,x+i,tip-2,green)
			dot(x+i,tip-2,(SPRIG if season<2 else STRAW) if j!=1 else Color("ca94a6"))
		r(x-1,y+1,3,2,RUST)
		dot(x-1,y+1,TANGERINE)
	# Shallow bamboo trays and a porridge jar.
	for pos: Vector2i in [Vector2i(17,48),Vector2i(30,51)]:
		oval(pos.x,pos.y,8,4,BARK)
		oval(pos.x,pos.y-1,8,3,HONEY)
		oval(pos.x,pos.y-1,6,2,LEAF)
		for i: int in range(5):
			dot(pos.x-4+2*i,pos.y-i%3,SPRIG if i%2 else TIP)
	oval(61,48,6,6,NAVY)
	oval(61,47,5,5,TEAL)
	r(57,40,8,3,DEEP)
	r(58,40,6,1,FOAM)
	r(58,45,2,4,AIR)
