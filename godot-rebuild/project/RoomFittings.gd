extends "res://VillageKit.gd"
## Secondary furnishings are painted once into RoomPaint's trim surface.
## Nothing drawn here is a pickup. The actual animals, feed, products,
## incubator and their feedback all remain on the live scene layer.
const SHADOW := Color("32152d65")
const SUET := Color("ffedbbbc")

func _straw(x: int, y: int, rx: int, ry: int, count: int) -> void:
	var tones := [Color("d0844173"),Color("ffcf6581"),Color("e4943da8"),Color("ffe79993")]
	for i: int in range(count):
		var k := C._hash(i,x,y)
		var dx := k%(rx*2+1)-rx
		var dy := (k/117)%(ry*2+1)-ry
		if dx*dx*ry*ry+dy*dy*rx*rx>rx*rx*ry*ry: continue
		var fx := x+dx
		var fy := y+dy
		line(fx,fy,fx+2+k%3,fy+(k/53)%5-2,tones[(k/37)%4])

func _hayrack(x: int, y: int) -> void:
	oval(x,y+1,24,5,SHADOW)
	for a: int in [-20,16]:
		timber(x+a,y-22,5,24,true)
		r(x+a+1,y-21,3,2,GOLD)
	r(x-17,y-17,34,15,LINE)
	r(x-16,y-15,32,10,BARK)
	for i: int in range(75):
		var k := C._hash(x,i,41)
		var u := x-14+k%28
		var v := y-13-(k/38)%9
		line(u,v,u+int((x-u)*.23),y-6,[CLAY,HONEY,STRAW,BUTTER][(k/57)%4])
		if k%3 == 1: line(u,v,u+2,v-2,GOLD)
	for a: int in [-15,-7,1,9]:
		line(x+a,y-12,x+a+4,y-2,WOOD,3)
		line(x+a,y-12,x+a+4,y-2,HONEY)
	timber(x-21,y-14,43,5)
	timber(x-19,y-5,39,4)
	for a: int in [-18,18]:
		dot(x+a,y-12,BUTTER)
		dot(x+a,y-11,BARK)

func _nest(x: int, y: int) -> void:
	oval(x,y,19,3,SHADOW)
	timber(x-17,y-22,35,22)
	r(x-14,y-18,29,15,INK)
	r(x-13,y-16,27,9,LINE)
	for a: int in [-8,8]:
		oval(x+a,y-7,7,4,OAK)
		oval(x+a,y-8,6,3,STRAW)
		oval(x+a,y-9,5,2,CLAY)
		_straw(x+a-1,y-8,6,2,20)
	timber(x-1,y-19,3,17,true)
	timber(x-18,y-23,37,5)
	r(x-16,y-22,26,1,GOLD)
	timber(x-18,y-6,37,6)
	r(x-15,y-5,30,1,HONEY)
	for a: int in [-15,0,15]:
		dot(x+a,y-4,BUTTER)
		r(x+a-1,y-1,3,2,BARK)

func _perch(x: int, y: int) -> void:
	oval(x+3,y,11,2,SHADOW)
	for step: int in range(6):
		var py := y-5-6*step
		timber(x-8-step,py,17,4)
		r(x-6-step,py+1,10,1,STRAW)
	for a: int in [-9,6]:
		line(x+a-6,y-37,x+a,y-3,LINE,4)
		line(x+a-5,y-36,x+a+1,y-4,CLAY,2)
		line(x+a-5,y-36,x+a+1,y-3,HONEY)
		dot(x+a+1,y-7,BUTTER)
	timber(x-21,y-38,31,5)
	r(x-20,y-37,28,1,STRAW)

func _trough(x: int, y: int, tall: bool) -> void:
	var span := 34 if tall else 24
	oval(x,y,10,3,SHADOW)
	timber(x-8,y-span,17,span,true)
	r(x-6,y-span+2,13,span-5,INK)
	r(x-5,y-span+3,11,span-7,TEAL)
	r(x-5,y-span+6,10,span-11,BLUE)
	for u: int in [0,8]:
		r(x-5+u,y-span+7,1,span-15,AIR)
	r(x-3,y-span+8,1,5,FOAM)
	r(x+1,y-9,3,1,MINT)
	for sy: int in [y-span,y-4]:
		timber(x-9,sy,19,4)
		r(x-7,sy+1,14,1,HONEY)
		for a: int in [-6,6]: dot(x+a,sy+1,BUTTER)

func _corn(x: int, y: int, forward: int) -> void:
	line(x,y,x+17*forward,y-5,STRAW)
	for i: int in range(4):
		var u := x+(4+i*3)*forward
		var v := y-1-i
		line(u,v-1,u+forward,v-4,BUTTER,2)
		line(u+1,v+1,u+3*forward+1,v+3,GOLD,2)

func _livestock_sign(barn: bool) -> void:
	var ink := RUST if barn else TEAL
	var rim := VERMILION if barn else SEA
	r(109,8,102,22,LINE)
	r(110,9,100,20,HONEY)
	r(111,10,98,18,ink)
	r(112,11,96,2,rim)
	r(112,26,96,2,BARK if barn else DEEP)
	for s: int in [-1,1]:
		_corn(160+s*23,21,s)
		for y: int in [12,24]: r(159+s*46,y,2,2,GOLD)
	oval(160,19,19,14,LINE)
	oval(160,19,18,13,GOLD)
	oval(160,19,16,12,ink)
	if barn:
		for s: int in [-1,1]:
			line(159+s*4,14,159+s*8,10,LINE,3)
			line(160+s*4,14,160+s*8,10,IVORY,2)
			oval(160+s*10,16,4,3,INK)
			oval(160+s*10,16,3,2,CLAY)
			dot(160+s*10,16,BLUSH)
		oval(160,19,9,9,INK)
		oval(160,19,8,8,IVORY)
		oval(156,16,4,4,COAL)
		oval(160,24,7,4,LINE)
		oval(160,24,6,3,BLUSH)
		for s: int in [-1,1]:
			r(159+s*4,17,2,3,INK)
			dot(159+s*4,17,WHITE)
			r(159+s*3,23,2,2,BARK)
		r(158,11,5,3,WHITE)
	else:
		oval(163,23,4,5,VERMILION)
		oval(160,19,8,8,INK)
		oval(160,19,7,7,IVORY)
		oval(159,17,5,5,WHITE)
		for a: int in [154,158,162]:
			oval(a,11,3,4,LINE)
			oval(a,11,2,3,VERMILION)
			r(a-1,9,2,1,TANGERINE)
		r(162,16,2,3,INK)
		dot(162,16,WHITE)
		for i: int in range(5):
			r(166+i,17+i/2,1,5-i,OAK)
			r(166+i,17+i/2,1,maxi(1,3-i/2),GOLD)
		oval(158,21,2,1,BLUSH)

func _living_quarters(barn: bool) -> void:
	_livestock_sign(barn)
	for s: int in [-1,1]:
		_straw(160+110*s,65,32,18,77)
		_straw(160+117*s,163,21,17,48)
	_straw(269,112,18,44,56)
	_trough(28,128,barn)
	if barn:
		_hayrack(106,54)
		_hayrack(214,54)
		for x: int in [30,284]:
			timber(x-8,72,19,7)
			timber(x-8,94,19,6)
			timber(x-3,70,6,31,true)
			r(x-2,71,4,2,GOLD)
			dot(x,96,STRAW)
	else:
		_nest(38,57)
		_nest(77,57)
		_perch(283,93)
		for v: Vector2i in [Vector2i(41,72),Vector2i(52,68),Vector2i(258,149),Vector2i(118,170),Vector2i(262,96)]:
			line(v.x,v.y,v.x+5,v.y-4,SUET,2)
			line(v.x,v.y+2,v.x+6,v.y-3,Color("a26844aa"))
			dot(v.x+3,v.y-3,SUET)

func decorate(target: Image, scene: String) -> void:
	img = target
	w = img.get_width()
	h = img.get_height()
	match scene:
		"smith": _forge_wall()
		"coop","barn": _living_quarters(scene == "barn")

func _forge_wall() -> void:
	# Workshop rail above the bucket. Cooler blue-black iron, warm oak pegs.
	timber(151,9,62,6)
	for x: int in [156,168,180,192,204]:
		r(x-2,11,4,4,LINE)
		r(x-1,11,2,3,STRAW)
		dot(x-1,11,LIME)
		if x in [156,180]:
			r(x,14,1,5,INK)
			oval(x,21,5,5,COAL)
			oval(x,21,4,4,FOG)
			oval(x,20,2,3,STONE)
			r(x-2,18,4,3,STONE)
			r(x-3,18,2,1,WHITE)
			dot(x-3,22,HAZE)
		elif x == 168:
			r(x-2,14,4,10,LINE)
			r(x-1,15,2,8,OAK)
			r(x-5,21,10,5,NAVY)
			r(x-4,22,8,2,SLATE)
			r(x-4,22,4,1,IVORY)
		else:
			r(x,14,1,4,INK)
			oval(x,17,4,3,LINE)
			oval(x,17,3,2,TANGERINE if x == 192 else FOG)
			r(x-2,16,3,1,BUTTER)
	# Stone inlay with a brass pin at each corner of the working area.
	for band: int in range(5):
		var cx := 160
		var cy := 94
		var sx := 32-band
		var sy := 15-band
		var cut := 9-band
		for y: int in range(-sy,sy+1):
			var span := sx-maxi(0,absi(y)-sy+cut)
			r(cx-span,cy+y,1+2*span,1,[COAL,SLATE,STONE,Color("997558"),Color("3c3b47")][band])
	for y: int in range(87,105,5):
		r(137,y,47,1,COAL)
		r(138,y+1,45,1,Color("4f4850"))
	for x: int in [138,182]:
		for y: int in [82,105]:
			r(x-1,y,3,2,COAL)
			r(x,y,2,1,STRAW)
			dot(x,y,BUTTER)

func steps(depth: int, scene: String) -> Image:
	canvas(48,depth,279)
	r(0,1,w,h-1,INK)
	for x: int in [0,43]:
		timber(x,0,5,h,true)
		r(x,0,5,5,LINE)
		r(x+1,1,3,3,HONEY)
		r(x+1,1,2,1,BUTTER)
		r(x,h-6,5,3,NAVY)
		r(x+1,h-6,3,1,FOG)
		dot(x+2,h-5,GOLD)
	var count := 3 if depth < 22 else 5
	for j: int in range(count):
		var y := 1+j*(depth-2)/count
		var ht := 1+(j+1)*(depth-2)/count-y
		r(5,y,38,ht-1,[CLAY,WOOD,WOOD,BARK,LINE][j])
		r(5,y,38,1,[GOLD,HONEY,OAK,CLAY,WOOD][j])
		r(6,y+1,36,1,[HONEY,OAK,CLAY,WOOD,BARK][j])
		for a: int in [7,39]: dot(a,y+1,LINE)
		r(10+j*4,y+2,9+j%4,1,BARK)
	# The stone gallery, forge and shipping office have different sills.
	# Keep the chevron centred on the same exit in every room.
	if scene in ["smith","museum","joja"]:
		var dye: Array = PEWTER if scene=="smith" else OCEAN if scene=="joja" else [INK,LINE,GREY,SILL,SHELL,SAND,IVORY]
		for x: int in [0,42]:
			r(x,0,6,h,INK)
			r(x+1,1,4,h-2,dye[2])
			r(x+1,1,1,h-2,dye[4])
			r(x+1,1,4,3,dye[4])
			for a: int in [3,h-4]: dot(x+3,a,LIME if scene=="joja" else GOLD)
		for j: int in range(3):
			var y := 1+j*(depth-2)/3
			var ht := 1+(j+1)*(depth-2)/3-y
			r(5,y,38,ht,dye[1])
			r(5,y,38,ht-1,dye[3-j/2])
			r(5,y,38,1,dye[5-j])
			for x: int in [8,39]: dot(x,y+1,dye[1])
			if scene=="smith":
				for x: int in range(10,37,4): dot(x,y+2,dye[4])
			elif scene=="museum":
				r(17,y,14,ht,Color("883540"))
				r(17,y,14,1,RUST)
				for x: int in [16,31]: r(x,y,1,ht,GOLD)
	elif scene in ["shop","saloon","hall"]:
		var dye: Array = TERRA if scene=="saloon" else JUNIPER if scene=="hall" else OCEAN
		for x: int in [4,34]:
			r(x,0,10,h-2,dye[1])
			r(x+1,1,8,h-5,dye[3])
			for y: int in range(2,h-4,4):
				r(x+1,y,8,1,dye[4])
				r(x+2,y+1,6,1,dye[2])
			for a: int in [1,8]: r(x+a,1,1,h-5,STRAW)
			for a: int in [2,4,6]: r(x+a,h-4,1,3,SAND)
	for j: int in range(4):
		r(17+2*j,3+j,3,1,IVORY)
		r(28-2*j,3+j,3,1,IVORY)
	return img
