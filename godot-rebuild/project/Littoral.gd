extends RefCounted
## Native half-unit sprites for the intertidal survey. A rock grows barnacles
## along its wet edge, and exposes its darker underside when turned.
const C := preload("res://CoastPaint.gd")
const INK := Color("271e2d")
const WET := Color("1a3147")
const SHADE := Color("214354")
const TIDE := Color("2b5c70")
const LICHEN := Color("5d7c3e")
const SALT := Color("cec4a8")
const DRY := Color("8a8170")
const CLAY := Color("7d7261")
const CLEAR := Color("4c9fb1")
const GLASS := Color("6ad6c7")
const SLATE := Color("313749")
const MIDDLE := Color("4b5364")
const LIGHT := Color("65758a")
const COOL := Color("8f9ca9")
const CAP := Color("b6c2c4")
const WARM := Color("eee2c1")
const CHALK := Color("fff0bb")
const RED := Color("963f39")
const LAVA := Color("c45139")
const CORAL := Color("f39544")
const KELP := [Color("194b3a"),Color("28643d"),Color("5a9b3e"),Color("7cb83e"),Color("a2ce49")]
# Low sandstone, twin knobs, split granite, a slate shelf scraped by
# the tide. Heights in pixels above the contact edge.
const PROFILES := [
	[1,2,4,5,5,5,5,6,7,7,8,8,8,8,8,8,7,7,6,5,3,1],
	[2,3,6,7,9,10,10,10,9,8,7,5,5,4,6,7,7,7,6,5,3,1],
	[1,3,4,4,5,5,5,6,7,8,9,10,11,11,11,11,11,10,9,7,4,2],
	[1,3,4,4,5,5,5,5,6,6,6,6,6,6,6,5,4,3,3,3,2,1]
]

static func _barnacle(img: Image, x: int, y: int) -> void:
	C._r(img,x-1,y,3,2,SLATE)
	C._r(img,x-1,y-1,2,2,CAP)
	C._r(img,x-1,y-1,1,1,CHALK)
	C._r(img,x,y,1,1,MIDDLE)

static func rock(turned: bool, index: int) -> Image:
	var img := Image.create(24,16,false,Image.FORMAT_RGBA8)
	var n := posmod(index,4)
	var profile: Array = PROFILES[n]
	var base_shade := CLAY if n==0 else MIDDLE
	var plane := SALT if n==0 else COOL if n%2 else LIGHT
	for x: int in range(1,23):
		var j := C._hash(x/3,n,55)
		var h := int(profile[x-1])
		var base := 13-maxi(0,(absi(x-12)-6)/3)
		if turned:
			h = roundi(h*.62)
			base = mini(base,9+absi(x-10)/4)
		var top := mini(base,13-h)
		var width := base-top+1
		var light := x<10+n or (n==1 and x in [15,16])
		C._r(img,x,top,1,width,SLATE if not turned else WET)
		if width<3: continue
		C._r(img,x,top+1,1,width-2,base_shade)
		var face := clampi(1+int(light)+j%2,1,width-2)
		if n==2: face=clampi((x-5)/3,1,width-2)
		C._r(img,x,top+1,1,face,plane if light else DRY if n==0 else LIGHT)
		if light and (x+n)%7!=0:
			C._r(img,x,top,1,1,WARM if n==0 else CAP if n!=2 else COOL)
		if width>=6 and (x>=10 or j%3==1):
			C._r(img,x,base-2,1,1,LIGHT if n%2==1 else DRY)
			if x==15: C._r(img,x,base-2,3,1,SLATE)
		if width>4 and (x-3*n)%9==0:
			C._r(img,x,top+2,1,2,SLATE)
			C._r(img,x-1,top+3,1,1,MIDDLE)
	# Broken wet edge in sand colours, leaving visible sand in the gaps.
	C._r(img,3+n,14,10-n,1,CLAY)
	C._r(img,12,14,5+n,1,DRY)
	C._r(img,14-n,15,3+n,1,DRY)
	C._r(img,3,13,2,1,SALT)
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
		_barnacle(img,15,9 if n==3 else 8)
		_barnacle(img,17,9)
		_barnacle(img,9,9 if n==3 else 7)
	else:
		var x: int = [6,7,9,14][n]
		_barnacle(img,x,11)
		if n!=3: _barnacle(img,x-2,12)
		if n==1 or n==2: _barnacle(img,17,9)
		C._r(img,x+1,12,3,1,KELP[1])
		C._r(img,x+2,11,3,1,LICHEN)
		C._r(img,x+3,11,1,1,KELP[3])
		C._r(img,x-1,13,4,1,SHADE)
		C._r(img,11-n,13,3,1,CLEAR if n%2 else CAP)
		C._r(img,19,13,2,1,DRY)
	return img
