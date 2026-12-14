extends RefCounted
## Elevations are drawn from eave to sill on a half-world-unit grid. Every
## opening has a centreline. No antialiasing or scaled illustrations.
const C := preload("res://CoastPaint.gd")
const INK := Color("271e2d")
const LINE := Color("443039")
const BARK := Color("643d3a")
const WOOD := Color("80503d")
const CLAY := Color("9b5d3c")
const OAK := Color("b57842")
const HONEY := Color("d18e46")
const STRAW := Color("e7a94f")
const GOLD := Color("f4c66a")
const BUTTER := Color("f8dc93")
const LIME := Color("fff0bb")
const WHITE := Color("fff5d8")
const RUST := Color("963f39")
const VERMILION := Color("c45139")
const EMBER := Color("e7743c")
const TANGERINE := Color("f39544")
const WINE := Color("6e3953")
const NAVY := Color("1a3147")
const DEEP := Color("214354")
const TEAL := Color("2b5c70")
const BLUE := Color("397c94")
const AIR := Color("4c9fb1")
const FOAM := Color("78bac7")
const SEA := Color("2fa69a")
const MINT := Color("6ad6c7")
const IVORY := Color("eee2c1")
const SAND := Color("e8d8b5")
const STUCCO := Color("f5dfb0")
const BLUSH := Color("f2c2ac")
const TAN := Color("cf925f")
const LIGHT := Color("e8b780")
const GREY := Color("7d7261")
const SILL := Color("aba38c")
const SHELL := Color("cec4a8")
const COAL := Color("313749")
const STONE := Color("4b5364")
const SLATE := Color("65758a")
const FOG := Color("8f9ca9")
const HAZE := Color("b6c2c4")
const ROOT := Color("194b3a")
const LEAF := Color("28643d")
const GREEN := Color("5a9b3e")
const SPRIG := Color("7cb83e")
const TIP := Color("c4e35b")
const TERRA := [LINE,BARK,RUST,VERMILION,EMBER,TANGERINE,LIGHT]
const OCEAN := [INK,NAVY,DEEP,TEAL,BLUE,AIR,FOAM]
const JUNIPER := [INK,NAVY,DEEP,TEAL,SEA,FOAM,MINT]
const PEWTER := [INK,COAL,STONE,SLATE,FOG,HAZE,IVORY]
const WHEAT := [LINE,BARK,CLAY,OAK,HONEY,GOLD,BUTTER]
var season := 0
var img: Image
var salt: int
var w: int
var h: int
var roof_zones: Array[Rect2i] = []

# Each material has a short value ramp within the native palette. Keep
# the line weight continuous under eaves and avoid dither on whitewash.
const SHADE := {
	LINE:INK,BARK:LINE,WOOD:BARK,CLAY:WOOD,OAK:CLAY,HONEY:OAK,STRAW:HONEY,GOLD:STRAW,
	BUTTER:GOLD,LIME:BUTTER,WHITE:SAND,STUCCO:LIGHT,LIGHT:TAN,TAN:OAK,
	BLUSH:Color("da9c9d"),IVORY:SHELL,SAND:Color("c5b189"),SHELL:SILL,SILL:GREY,GREY:STONE,
	VERMILION:RUST,RUST:BARK,EMBER:VERMILION,TANGERINE:EMBER,SLATE:STONE,FOG:SLATE,HAZE:FOG,
	FOAM:AIR,AIR:BLUE,BLUE:TEAL,TEAL:DEEP,DEEP:NAVY,NAVY:INK,SEA:TEAL,MINT:SEA
}
const SUN := {
	WOOD:CLAY,CLAY:OAK,OAK:HONEY,HONEY:STRAW,STRAW:GOLD,GOLD:BUTTER,BUTTER:LIME,
	STUCCO:IVORY,IVORY:WHITE,SAND:IVORY,LIGHT:STUCCO,SHELL:SAND,TAN:LIGHT,
	VERMILION:EMBER,EMBER:TANGERINE,TEAL:BLUE,BLUE:AIR,FOG:HAZE,SLATE:FOG
}

func finish() -> Image:
	var exposure := PackedByteArray()
	exposure.resize(w*h)
	for zone: Rect2i in roof_zones:
		var end := zone.end
		for j: int in range(8):
			for xx: int in range(zone.position.x+1,end.x-1):
				var yy := end.y+j
				if xx<0 or xx>=w or yy>=h: continue
				var tail := 4+int(xx>w*.56)+int(xx>w*.81)+int(xx%9 in [5,6])
				if j<=tail: exposure[yy*w+xx] = 2 if j<3 else 1
	for y: int in range(h):
		for x: int in range(w):
			var px := img.get_pixel(x,y)
			if px.a8==0: continue
			var k := C._hash(x/3,y/2,salt)
			var shade := int(exposure[x+y*w])
			if y>h*.52 and (x>w*.90 or y>=h-5 and absf(x-w*.5)>w*.28): shade+=1
			elif y>h*.56 and x>w*.67+(y-h*.56)*.57 and k%4!=1: shade+=1
			if shade>0:
				px = SHADE.get(px,px)
				if shade>=2 and k%3!=1: px = SHADE.get(px,px)
			elif y>h*.54 and x<w*.36+(y-h*.56)*.60 and k%6==1: px = SUN.get(px,px)
			img.set_pixel(x,y,px)
	return img

func canvas(width: int, height: int, seed_value: int) -> void:
	w = width
	h = height
	salt = seed_value
	img = Image.create(w,h,false,Image.FORMAT_RGBA8)
	roof_zones.clear()

func r(x: int, y: int, width: int, height: int, c: Color) -> void:
	if width<=0 or height<=0: return
	var clipped := Rect2i(x,y,width,height).intersection(Rect2i(0,0,w,h))
	if clipped.has_area(): img.fill_rect(clipped,c)

func dot(x: int, y: int, c: Color) -> void:
	if x>=0 and x<w and y>=0 and y<h: img.set_pixel(x,y,c)

func line(x1: int, y1: int, x2: int, y2: int, color: Color, thick := 1) -> void:
	var steps := maxi(1,maxi(absi(x2-x1),absi(y2-y1)))
	for i: int in range(steps+1):
		var f := float(i)/steps
		r(x1+roundi((x2-x1)*f),y1+roundi((y2-y1)*f),thick,thick,color)

func oval(x: int, y: int, rx: int, ry: int, color: Color) -> void:
	for j: int in range(-ry,ry+1):
		var span := roundi(rx*sqrt(maxf(0.,1.-float(j*j)/((ry+.23)*(ry+.23)))))
		r(x-span,y+j,span*2+1,1,color)

func timber(x: int, y: int, width: int, height: int, vertical := false) -> void:
	r(x,y,width,height,LINE)
	if vertical:
		r(x+1,y,width-2,height,WOOD)
		r(x+1,y,1,height,OAK)
		r(x+2,y+2,1,height-4,CLAY)
		for i: int in range(height/6):
			var k := C._hash(i,x,y)
			r(x+1+k%maxi(1,width-2),y+i*6,1,1+k%4,BARK if k%2 else HONEY)
	else:
		r(x,y+1,width,height-2,WOOD)
		r(x+1,y+1,width-2,1,OAK)
		for i: int in range(width/8):
			var k := C._hash(x,i,y)
			r(x+1+i*8,y+1+k%maxi(1,height-2),1+k%5,1,BARK if k%3 else HONEY)

func foundation(x: int, y: int, width: int, height := 7) -> void:
	r(x-1,y,width+2,height,LINE)
	r(x,y+1,width,height-2,GREY)
	var j := 0
	var xx := x
	while xx < x+width-1:
		var k := C._hash(j,x,y)
		var size := mini(6+k%7,x+width-xx)
		r(xx,y+1,size-1,height-3,SILL if k%4 else Color("c5b189"))
		r(xx,y+1,size-1,1,SHELL)
		r(xx,y+2,1,height-5,IVORY if k%3==2 else SHELL)
		if size>4: r(xx+2,y+height-3,size-4,1,GREY if k%5==1 else SILL)
		xx += size
		j += 1

func wall(x: int, y: int, width: int, height: int, paint := STUCCO, trim := LIGHT) -> void:
	r(x,y,width,height,LINE)
	r(x+1,y+1,width-2,height-2,trim)
	r(x+2,y+3,width-5,height-6,paint)
	r(x+2,y+3,width-5,2,trim)
	r(x+width-9,y+3,4,height-4,trim)
	r(x+3,y+5,3,height-8,LIGHT)
	r(x+3,y+5,width-9,1,IVORY)
	for i: int in range(width*height/92):
		var k := C._hash(i,x+y,salt)
		var px := x+3+k%maxi(1,width-10)
		var py := y+5+(k/108)%maxi(1,height-9)
		r(px,py,1+k%4,1,trim if k%3==0 else IVORY)
	for px: int in [x,x+width-5]:
		timber(px,y,5,height,true)
		r(px-1,y+height-4,7,4,BARK)
		r(px,y+height-4,5,1,HONEY)
		r(px-1,y+2,7,3,LINE)
		r(px,y+3,5,1,OAK)

func roof(x: int, y: int, width: int, height: int, dye: Array, inset := 5, upturn := 2) -> void:
	# Broad rows and broken vertical highlights pick out curved pan tiles.
	# Sun-facing edges share a hue, leaving large quiet planes at the right.
	var rim := y+height
	var ridge := x+inset
	var span := width-2*inset
	roof_zones.append(Rect2i(x,y,width,height+1))
	for j: int in range(height+1):
		var t := float(j)/height
		var margin := roundi(inset*(1.-t*t))
		var lo := x+margin
		var hi := x+width-margin
		# A shallow bowed course. Barrel ends leave a small shadow
		# between successive rows. Offset the hipped returns at each end.
		for xx: int in range(lo,hi):
			var edge := mini(xx-lo,hi-xx-1)
			var corner := clampf(1.-float(edge)/11.,0.,1.)
			var curl := roundi(upturn*corner*corner*t*t)
			var yy := y+j-curl
			var side := xx-lo if xx-lo<hi-xx else hi-xx-1
			var hip := side < maxi(2,roundi(inset*t*1.6)+1)
			var phase := xx-x-2+int(curl*.5)
			var col := posmod(phase,6)
			var barrel := 1 if col in [1,2,3] else 0
			var course := j-barrel
			var row := course/5
			var k := C._hash(phase/6,row,salt)
			var high := xx < x+width*.64+j*.39
			var low := xx > x+width*.78+j*.3
			var level := 3 if high or (not low and k%3>0) else 2
			if k%9==1 and not low: level += 1
			if k%12==5: level -= 1
			if col==0 or col==5: level -= 1
			if col==1 and course%5 in [2,3,4]: level += 1
			if col==2 and course%5 in [2,3] and k%4: level += 1
			match posmod(course,5):
				0: level -= 1
				1:
					if col in [1,2,3]: level -= 1
				4:
					if col in [1,2,3] and k%3: level += 1
			if j < 3: level -= 1
			if hip:
				var left := xx < x+width*.5
				level = (3 if left else 2) - int(j%4==0)
				if side == roundi(inset*t*1.6):
					level = 5 if left else 4
				elif side==roundi(inset*t*1.6)-1: level = 1
			if j==height or edge==0: level = 0
			var tile: Color = dye[clampi(level,0,5)]
			if season == 3 and level>0 and j>0:
				var wind := .47+.13*sin(xx*.26+salt)+.18*sin(xx*.081+salt*.89)
				var end := roundi(height*wind)+C._hash(xx/2,11,salt)%2
				if j<end-1: tile = Color("e8f1f5") if level>=4 else Color("cbdfea")
				elif j==end-1: tile = Color("a9c9e4")
				elif j==end: tile = Color("82a9d0")
				elif height-j<=2 and k%3==1: tile = Color("cbdfea")
			elif j >= height-5 and level>0 and k%3==1:
				var seed_value := C._hash(xx,j,salt)
				if season==2 and seed_value%9==1: tile = GOLD if k%2 else EMBER
				if season==0 and seed_value%23==1: tile = Color("fcdfc6")
			dot(xx,yy,tile)
	# Caps at the top and along the underside.
	r(ridge-1,y-2,span+2,4,dye[0])
	r(ridge,y-1,span,2,dye[3])
	for xx: int in range(ridge,ridge+span-4,7):
		r(xx,y-1,5,1,dye[5])
		r(xx+5,y-1,1,2,dye[1])
	for px: int in [ridge-2,ridge+span-3]:
		r(px,y-3,5,5,dye[0])
		r(px+1,y-2,3,3,dye[3])
		r(px+1,y-2,2,1,dye[5])
	for a: int in range(width):
		var n := roundi(upturn*pow(clampf(1.-float(mini(a,width-1-a))/10.,0.,1.),2.))
		var xx := x+a
		var yy := rim-n
		r(xx,yy,1,3,LINE)
		dot(xx,yy,dye[1])
		if a%6 in [3,4,5]:
			dot(xx,yy,dye[4] if a%6==3 else dye[3])
			dot(xx,yy+1,dye[1] if a%6==4 else dye[2])
			if a%6==4: dot(xx,yy+2,dye[0])
		if a%9 in [3,4,5] and a>4 and a<width-4:
			r(xx,yy+2,1,3,BARK)
			dot(xx,yy+2,OAK)
			dot(xx,yy+3,CLAY)

func porthole(cx: int, cy: int, radius: int, bright := true) -> void:
	oval(cx,cy,radius+1,radius+1,LINE)
	oval(cx,cy,radius,radius,OAK)
	oval(cx,cy-1,radius-1,radius-1,GOLD)
	oval(cx,cy,radius-1,radius-1,DEEP)
	oval(cx,cy,radius-2,radius-2,BUTTER if bright else BLUE)
	r(cx-radius+2,cy,2*radius-3,1,BARK)
	r(cx,cy-radius+2,1,2*radius-3,BARK)
	dot(cx-1,cy-1,WHITE)

func gable(cx: int, base: int, radius: int, rise: int, dye: Array, panel: Color) -> void:
	var apex := base-rise
	for j: int in range(rise+1):
		var reach := roundi(float(radius)*j/rise)
		r(cx-reach,apex+j,2*reach+1,1,LINE)
		if reach < 3: continue
		r(cx-reach+2,apex+j,reach*2-3,1,panel)
		if j%4==1: r(cx-reach+2,apex+j,reach*2-3,1,WOOD)
	for side: int in [-1,1]:
		for j: int in range(radius+4):
			var xx := cx+side*j
			var yy := apex+roundi(j*float(rise)/radius)
			r(xx-1,yy-3,3,6,LINE)
		for j: int in range(radius+3):
			var xx := cx+side*j
			var yy := apex+roundi(j*float(rise)/radius)
			r(xx,yy-2,1,4,dye[2])
			r(xx,yy-2,1,2,dye[4] if side<0 else dye[3])
			dot(xx,yy-2,dye[5] if side<0 else dye[4])
			dot(xx,yy+1,HONEY if j%4 else GOLD)
	timber(cx-radius,base+2,radius*2+1,3)

func window(cx: int, cy: int, width := 13, height := 15, shutters := true, amber := true) -> void:
	var x := cx-width/2
	var y := cy-height/2
	r(x-1,y,width+5,height+6,TAN)
	r(x-2,y-2,width+4,height+5,CLAY)
	r(x-2,y-2,width+4,height+4,LINE)
	r(x-1,y-1,width+2,height+2,OAK)
	r(x,y,width,height,DEEP)
	for i: int in range(1,width-1):
		for j: int in range(1,height-1):
			var level := 1
			if j>2: level+=1
			if j>height*.56: level+=1
			if j>height*.72 and i<width*.54: level+=1
			if i==1 or i==width-2 or j==height-2: level-=1
			if i+j in [6,7,width+5] and j>=3 and i>2: level+=1
			dot(x+i,y+j,([RUST,EMBER,TANGERINE,STRAW,GOLD,BUTTER] if amber else [DEEP,TEAL,BLUE,AIR,FOAM,IVORY])[clampi(level,0,5)])
	r(x+2,y+3,2,2,LIME)
	r(cx+2,cy+2,1,height/2-3,BUTTER)
	r(x+1,cy,width-2,1,BARK)
	r(x+1,cy-1,width-2,1,CLAY)
	r(cx,y+1,1,height-2,BARK)
	r(cx+1,y+1,1,height-2,OAK)
	if shutters:
		for side: int in [-1,1]:
			var sx := x-6 if side<0 else x+width+2
			r(sx,y-1,4,height+2,NAVY)
			r(sx+1,y,2,height,TEAL)
			r(sx+1,y,1,height,SEA)
			for k: int in range(y+2,y+height,4): r(sx+1,k,2,1,DEEP)
	r(x-3,y-2,width+6,1,BARK)
	r(x-3,y+height+1,width+6,3,LINE)
	r(x-2,y+height+1,width+4,1,HONEY)
	r(x-1,y+height+2,width+2,1,CLAY)

func door(cx: int, floor_y: int, width: int, height: int, dye := WHEAT, arch := false, split := false) -> void:
	var x := cx-width/2
	var top := floor_y-height
	var curve := 5 if arch else 0
	r(x-3,top+curve,width+6,height-curve,LINE)
	if arch:
		oval(cx,top+curve,width/2+3,7,LINE)
		oval(cx,top+curve,width/2+2,6,CLAY)
	else:
		timber(x-4,top-3,width+8,5)
	for dx: int in range(width):
		var t := absf(float(dx-width/2)/(width*.5))
		var y := top+roundi(curve*t*t)
		r(x+dx,y,1,floor_y-y,dye[1])
		if dx==0 or dx==width-1: continue
		r(x+dx,y+1,1,floor_y-y-2,dye[2 if dx%4==0 else 3])
		if dx%4==1: r(x+dx,y+2,1,floor_y-y-5,dye[4])
	timber(x-3,top+curve,3,height-curve,true)
	timber(x+width,top+curve,3,height-curve,true)
	if split:
		r(cx-1,top+1,2,height-1,dye[0])
		for side: int in [-1,1]:
			r(cx+side*3,top+height/2,2,4,INK)
			dot(cx+side*3,top+height/2+1,GOLD)
	else:
		porthole(cx,top+7,4)
		r(x+width-5,floor_y-10,3,3,LINE)
		r(x+width-5,floor_y-10,2,2,GOLD)
	for dx: int in [-1,1]:
		for dy: int in [4,13]:
			r(cx+(width/2-3)*dx-1,floor_y-dy,3,1,dye[1])
			dot(cx+(width/2-3)*dx,floor_y-dy,GOLD)
	r(x-4,floor_y-1,width+8,3,LINE)
	r(x-3,floor_y-1,width+6,1,SHELL)
	r(x-3,floor_y,width+6,1,GREY)
	r(x-6,floor_y+2,width+12,3,BARK)
	r(x-5,floor_y+2,width+10,1,IVORY)
	r(x-5,floor_y+3,width+10,1,SILL)

func planter(cx: int, y: int, width: int, blossom: Color) -> void:
	var x := cx-width/2
	r(x,y,width,5,LINE)
	r(x+1,y+1,width-2,3,CLAY)
	r(x,y,width,1,HONEY)
	for i: int in range(width-2):
		var k := C._hash(i,x,y)
		var py := y-1-k%4
		r(x+i,py,3,y-py,ROOT)
		dot(x+i,py,GREEN)
		dot(x+i+1,py-1,SPRIG)
		if k%4==2:
			r(x+i,py-2,2,2,blossom)
			dot(x+i,py-2,WHITE)

func chimney(cx: int, y: int, length: int) -> void:
	r(cx-5,y,11,length,LINE)
	r(cx-4,y+1,9,length-2,CLAY)
	for j: int in range(1,length-2,3):
		r(cx-4,y+j,9,1,BARK)
		r(cx-4,y+j+1,6,1,TAN)
		r(cx-2+(j%2)*3,y+j,1,3,WOOD)
	r(cx-6,y-1,13,5,LINE)
	r(cx-5,y,11,3,SLATE)
	r(cx-5,y,10,1,HAZE)
	r(cx-3,y-2,7,2,INK)
