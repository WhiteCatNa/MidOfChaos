extends RefCounted
## Native half-unit sprites for the intertidal survey. A rock grows barnacles
## along its wet edge, and exposes its darker underside when turned.
const C := preload("res://CoastPaint.gd")
const INK := Color("271e2d")
const WET := Color("1a3147")
const SHADE := Color("214354")
const TIDE := Color("2b5c70")
const CLEAR := Color("4c9fb1")
const GLASS := Color("6ad6c7")
const SLATE := Color("313749")
const MIDDLE := Color("4b5364")
const LIGHT := Color("65758a")
const COOL := Color("8f9ca9")
const CAP := Color("b6c2c4")
const WARM := Color("eee2c1")
const CHALK := Color("fff0bb")
const WOOD := Color("643d3a")
const RED := Color("963f39")
const PINE := Color("b57842")
const STRAW := Color("f4c66a")
const ROPE := Color("cec4a8")
const LAVA := Color("c45139")
const CORAL := Color("f39544")
const KELP := [Color("194b3a"),Color("28643d"),Color("5a9b3e"),Color("7cb83e"),Color("a2ce49")]
const PROFILES := [
	[1,3,4,6,6,8,9,10,10,11,11,11,11,10,10,8,6,6,5,4,3,1],
	[2,3,6,7,9,10,10,10,9,9,8,8,8,9,9,9,7,6,5,3,2,1],
	[1,3,4,4,5,6,7,7,8,10,11,12,12,12,11,10,10,8,6,3,3,1],
	[2,4,5,7,7,9,9,8,8,7,7,7,9,10,10,10,9,8,6,6,3,2]
]

static func _barnacle(img: Image, x: int, y: int) -> void:
	C._r(img,x-1,y,3,2,SLATE)
	C._r(img,x-1,y-1,2,2,CAP)
	C._r(img,x-1,y-1,1,1,CHALK)
	C._r(img,x,y,1,1,MIDDLE)

static func rock(turned: bool, index: int) -> Image:
	var img := Image.create(24,16,false,Image.FORMAT_RGBA8)
	var n := posmod(index,4)
	C._oval(img,12,13,11,2,SHADE)
	C._r(img,2,14,7,1,TIDE)
	C._r(img,14,15,4,1,CLEAR)
	var profile: Array = PROFILES[n]
	for x: int in range(1,23):
		var j := C._hash(x/2,n,55)
		var base := 12-maxi(0,(absi(x-11)-6)/2)
		var top := 13-int(profile[x-1])
		if turned:
			top = 12-roundi(float(profile[x-1])*.80)
			base = mini(base,8+absi(x-10)/4)
		var bright := x < 13
		C._r(img,x,top,1,maxi(1,base-top+2),INK)
		if x in [1,22]: continue
		C._r(img,x,top+1,1,base-top,SLATE if not turned else WET)
		C._r(img,x,top+1,1,base-top-2,MIDDLE if bright else SLATE)
		C._r(img,x,top+1,1,1+j%2,COOL if bright else LIGHT)
		if bright: C._r(img,x,top+2,1,mini(1+j%3,base-top-2),LIGHT)
		if bright and x < 11+n and j%3: C._r(img,x,top+1,1,1,WARM if j%4==1 else CAP)
		if x in [4+n,5+n,14+n,15+n]:
			C._r(img,x,top+2+(x+n)%2,1,2,SLATE)
			C._r(img,x-1,top+4+(x+n)%2,1,1,MIDDLE)
		if base-top>=5 and j%3==1: C._r(img,x,base-2,1,1,TIDE)
	if turned:
		# A glint of water and a small orange sponge under the lifted lip.
		C._oval(img,11,12,8,2,WET)
		C._oval(img,11,12,7,1,TIDE)
		C._r(img,6,12,7,1,CLEAR)
		C._r(img,8,12,3,1,GLASS)
		C._r(img,15,13,3,1,GLASS)
		C._r(img,4,8,2,4,RED)
		C._r(img,6,9,2,2,LAVA)
		C._r(img,4,8,2,1,CORAL)
		_barnacle(img,15,8)
		_barnacle(img,17,9)
		_barnacle(img,9,7)
	else:
		_barnacle(img,6+n,10)
		_barnacle(img,4+n,11)
		_barnacle(img,17-n,10)
		C._r(img,8,13,3,1,LIGHT)
		C._r(img,15,13,5,1,WET)
		C._r(img,13,12,3,1,CLEAR)
		C._r(img,15,12,1,1,GLASS)
		C._r(img,3+n,12,3,1,KELP[1])
		C._r(img,4+n,12,1,1,KELP[3])
	return img

static func rack(stage: int, frame: int) -> Image:
	var img := Image.create(32,23,false,Image.FORMAT_RGBA8)
	# Salt-darkened pegs, a bamboo crosspiece, and an empty loop of twine.
	for side: int in [0,1]:
		var x := 5 if side == 0 else 26
		var sign_x := 1 if side == 0 else -1
		C._oval(img,x,20,5,1,WOOD)
		for j: int in range(14):
			var dx := x+sign_x*(1-j/5)
			C._r(img,dx+j/5*sign_x*2,4+j,2,1,WOOD)
			C._r(img,dx-1,6+j,3,1,INK)
			C._r(img,dx,6+j,1,1,PINE if j<10 else WOOD)
		C._r(img,x-1,3,3,5,INK)
		C._r(img,x,3,1,4,PINE)
		C._r(img,x,3,1,1,STRAW)
		C._r(img,x-1,9,3,1,ROPE)
		C._r(img,x-2,18,5,1,SHADE)
		C._r(img,x,21,4,1,TIDE)
		C._r(img,x,21,2,1,CLEAR)
	C._r(img,2,5,28,4,WOOD)
	C._r(img,2,5,28,1,INK)
	C._r(img,2,6,28,1,STRAW)
	C._r(img,3,7,26,1,PINE)
	for x: int in [4,6,25,27]: C._r(img,x,5,1,4,ROPE)
	for x: int in range(8,24):
		var t := (x-8)/15.
		C._r(img,x,8+roundi(t*(1.-t)*9),1,1,WOOD)
	for j: int in range(4):
		var x := 9+j*4
		C._r(img,x,6,1,3,CHALK)
		if stage == 0: continue
		var height := 3+stage*2+(j*3)%4
		for i: int in range(height):
			var bend := roundi(sin((i+j)*.53+TAU*frame/6.)*float(i)/height*1.7)
			var px := x-1+bend
			C._r(img,px,7+i,3 if i+1<height else 2,1,KELP[0])
			C._r(img,px+1,7+i,1,1,KELP[1+(i+j)%2])
			if i%4==1: C._r(img,px,7+i,1,1,KELP[2+stage/2])
		C._r(img,x-1,6,2,1,KELP[3])
	return img
