extends RefCounted
## Original furniture at the exact footprint and baseline of the room atlas.
## The tide-book on the home table is a real interaction. In the dining room
## the same-sized table is set for supper instead.
const Household := preload("res://Housewares.gd")
const B := preload("res://RoomPaint.gd")
const C := preload("res://CoastPaint.gd")

static func _post(img: Image, x: int, y: int, h: int) -> void:
	C._r(img,x,y,6,h,B.K)
	C._r(img,x+1,y+1,4,h-2,B.D)
	C._r(img,x+1,y+2,2,h-5,B.L)
	C._r(img,x+1,y+h-4,4,3,B.W)
	C._r(img,x,y+3,6,3,B.P)
	C._r(img,x+1,y+4,4,1,B.A)
	C._r(img,x+1,y+1,4,2,B.M)
	C._r(img,x+1,y+1,2,1,B.H)

static func _bed() -> Image:
	var img := Image.create(46,54,false,Image.FORMAT_RGBA8)
	C._r(img,3,4,40,46,B.K)
	C._r(img,5,2,36,11,B.P)
	C._r(img,8,1,30,12,B.D)
	C._r(img,10,1,26,1,B.L)
	C._r(img,6,3,34,2,B.M)
	C._r(img,7,9,32,5,B.W)
	for x: int in range(9,39,4):
		C._r(img,x,5,1,9,B.W)
		C._r(img,x+1,5,1,9,B.L)
	for x: int in [1,39]: _post(img,x,1,18)
	C._r(img,5,12,36,21,B.A)
	C._r(img,5,13,34,9,B.H)
	# Embroidered bolster with two cinched ends and a warm linen fold.
	C._r(img,10,8,26,11,B.D)
	C._r(img,9,9,28,8,B.W)
	C._r(img,10,9,26,8,B.A)
	C._r(img,12,8,21,9,B.H)
	C._r(img,14,8,18,7,B.I)
	C._r(img,11,9,8,1,B.I)
	C._r(img,12,13,6,1,B.I)
	C._r(img,32,12,3,1,B.A)
	C._r(img,29,14,4,1,B.H)
	for x: int in [11,34]: C._r(img,x,10,1,5,B.M)
	C._r(img,1,21,44,25,B.K)
	C._r(img,3,19,40,27,B.BLUE)
	C._r(img,2,22,42,20,B.MARINE)
	C._r(img,6,21,34,22,B.BLUEGREEN)
	# Alternating rows of overlapping indigo sea waves.
	for j: int in range(3):
		for i: int in range(5):
			var x := 5+10*i-5*(j%2)
			for u: int in range(-4,5):
				var v := roundi(sqrt(maxf(0.,23.-u*u)))
				if x+u < 6 or x+u > 39: continue
				var y := 29+5*j-v
				C._r(img,x+u,y,1,6,B.MARINE)
				C._r(img,x+u,y,1,1,B.GLASS)
				C._r(img,x+u,y+2,1,1,B.BLUEGREEN)
				if absi(u) <= 1: C._r(img,x+u,y+3,1,1,B.GLASS)
	for y: int in [20,23,39]:
		C._r(img,5,y,36,1,B.GLASS)
	C._r(img,5,21,36,2,B.WHITE)
	C._r(img,7,21,19,1,B.I)
	for x: int in [3,40]:
		C._r(img,x,24,2,17,B.BLUE)
		C._r(img,x,31,1,9,B.BLUEGREEN)
	C._r(img,3,41,40,9,B.P)
	C._r(img,3,42,40,6,B.M)
	C._r(img,4,42,36,1,B.A)
	C._r(img,9,44,28,3,B.D)
	C._r(img,10,45,25,1,B.L)
	C._r(img,21,43,4,5,B.W)
	C._r(img,19,44,8,3,B.W)
	C._r(img,21,44,4,3,B.A)
	C._r(img,22,44,2,2,B.H)
	for x: int in [1,39]: _post(img,x,38,16)
	return img

static func _table(supper: bool) -> Image:
	var img := Image.create(30,32,false,Image.FORMAT_RGBA8)
	for x: int in [2,22]: _post(img,x,14,18)
	C._r(img,0,2,30,19,B.K)
	C._r(img,1,3,28,17,B.W)
	for i: int in range(3):
		C._r(img,1,3+4*i,28,4,B.M)
		C._r(img,1,3+4*i,28,1,B.L)
		C._r(img,5+i*4,4+4*i,8,1,B.D)
	C._r(img,1,14,28,2,B.L)
	C._r(img,1,14,28,1,B.H)
	C._r(img,2,16,26,3,B.D)
	C._r(img,6,16,18,1,B.M)
	for x: int in [4,25]: C._r(img,x,17,1,1,B.A)
	if not supper:
		C._r(img,5,2,20,11,B.K)
		C._r(img,6,2,18,10,B.BLUE)
		C._r(img,7,1,8,10,B.H)
		C._r(img,15,1,8,10,B.A)
		C._r(img,7,2,7,8,B.I)
		C._r(img,16,2,7,8,B.H)
		for i: int in range(3):
			C._r(img,8,4+i*2,4+i%2,1,B.L)
			C._r(img,17,3+i*2,3+i,1,B.MARINE if not i else B.L)
		C._r(img,16,8,2,6,B.CRIMSON)
		C._r(img,16,8,1,6,B.CHILLI)
		C._r(img,25,4,1,8,B.H)
		C._r(img,25,3,2,2,B.BLUE)
	else:
		C._r(img,3,4,23,10,B.CRIMSON)
		C._r(img,4,5,21,8,B.CHILLI)
		C._oval(img,13,9,8,4,B.P)
		C._oval(img,13,8,8,4,B.BLUE)
		C._oval(img,13,7,7,3,B.WHITE)
		C._oval(img,13,7,6,2,B.I)
		C._oval(img,13,7,4,2,B.AMBER)
		C._r(img,11,6,4,1,B.H)
		C._r(img,9,7,2,2,B.LIME)
		C._r(img,21,4,5,7,B.MARINE)
		C._r(img,21,4,5,3,B.WHITE)
		C._r(img,22,5,3,1,B.D)
		C._r(img,22,7,1,3,B.GLASS)
		for x: int in [4,6]: C._r(img,x,4,1,8,B.H)
	return img

static func _barrel() -> Image:
	var img := Image.create(20,26,false,Image.FORMAT_RGBA8)
	C._oval(img,10,21,8,4,B.K)
	C._r(img,1,5,18,17,B.P)
	for x: int in range(2,18):
		var y := 5+roundi(3.*sin((x-2)/16.*PI))
		C._r(img,x,y,1,16,[B.W,B.M,B.L,B.D][x%4])
		for dy: int in [1,10]:
			C._r(img,x,y+dy,1,4,B.K)
			C._r(img,x,y+dy+1,1,2,B.BLUE)
			C._r(img,x,y+dy+1,1,1,B.MARINE if x>10 else B.GLASS)
	C._oval(img,10,5,9,5,B.P)
	C._oval(img,10,5,8,4,B.A)
	C._oval(img,10,5,6,3,B.W)
	C._oval(img,10,6,6,2,B.M)
	for x: int in [7,11,14]: C._r(img,x,4,1,4,B.D)
	C._r(img,10,4,2,2,B.K)
	C._r(img,10,4,1,1,B.L)
	return img

static func image(id: int) -> Image:
	match id:
		0: return _bed()
		1: return Household.new().make("stove")
		2: return _table(false)
		3: return Household.new().make("chest")
		4: return Household.new().make("cupboard")
		6: return Household.new().make("chair")
		7: return Household.new().make("basket")
		10: return _barrel()
		12: return _table(true)
		15: return Household.new().make("television")
	return null
