extends RefCounted
## Cached interiors drawn on the same 2:1 pixel grid as the outside world.
## The shell has its own light-independent colours. Windows are left open
## for the live sky, rain and snow that WorldView already draws.
const C := preload("res://CoastPaint.gd")
const Bays := preload("res://RoomBays.gd")
const Joinery := preload("res://MuseumJoinery.gd")
const Trades := preload("res://RoomTrades.gd")
const RoomFittings := preload("res://RoomFittings.gd")
const K := Color("271d32")
const P := Color("462538")
const W := Color("63313a")
const D := Color("804137")
const M := Color("a75b3d")
const L := Color("d38546")
const A := Color("edb563")
const H := Color("ffdf8f")
const I := Color("fff2bd")
const BLUE := Color("223a54")
const MARINE := Color("245875")
const BLUEGREEN := Color("277e85")
const GLASS := Color("6ab9b5")
const WHITE := Color("e0ebc2")
const AMBER := Color("ff9041")
const CHILLI := Color("d64637")
const CRIMSON := Color("872739")
const ROOT := Color("224749")
const JADE := Color("297653")
const LIME := Color("79b955")
const YOUNG := Color("c0d666")
const BRASS := Color("cfa65e")
const PINE := [Color("9f553d"),Color("ba6943"),Color("763c37"),Color("914932")]
const CLOTH := {
	"home":[BLUE,MARINE,BLUEGREEN,GLASS,I],
	"museum":[Color("262943"),Color("393a61"),Color("375880"),Color("72b1c5"),H],
	"saloon":[P,CRIMSON,CHILLI,AMBER,I],
	"shop":[Color("342845"),Color("613153"),Color("ae4751"),Color("ef8863"),I],
	"smith":[Color("352937"),Color("572d37"),Color("994132"),Color("c2763e"),A],
	"hall":[BLUE,ROOT,JADE,GLASS,I],
	"barn":[P,W,CRIMSON,L,H],
	"coop":[BLUE,ROOT,JADE,YOUNG,I],
	"joja":[BLUE,MARINE,BLUEGREEN,GLASS,WHITE],
}
var _atlas := {}

func _keep(key: String, img: Image) -> Texture2D:
	var tex := ImageTexture.create_from_image(img)
	_atlas[key] = tex
	return tex

static func _planks(img: Image, scene: String, theme: Dictionary) -> void:
	var base := Color("bb7846")
	match scene:
		"home": base = Color("bd7342")
		"saloon": base = Color("955138")
		"shop": base = Color("bf814b")
		"hall": base = Color("b27951")
		"barn": base = Color("96513c")
		"coop": base = Color("bd844b")
		_: base = theme.boards[0]
	C._r(img,16,32,288,154,base.lerp(P,.64))
	for j: int in range(18):
		var y := 32+j*9
		var x := 16
		var i := 0
		while x < 304:
			var k := C._hash(i,j,1783)
			var width := mini(304-x,(k%24+22) if i > 0 else (k%28+11))
			var w := width-1
			var wood := base.lerp(PINE[k%4],.11+.048*(k%5))
			if k%3 == 0: wood = wood.lerp(A,.19)
			var pale := wood.lerp(H,.38)
			var grain := wood.lerp(W,.26)
			if w > 0:
				C._r(img,x,y,w,8,wood)
				C._r(img,x,y,w,1,pale)
				C._r(img,x,y+7,w,1,grain)
				C._r(img,x,y,1,7,wood.lerp(A,.34))
			if w > 9:
				for end: int in [x+1,x+w-3]:
					C._r(img,end,y+2+k%3,1,2,grain)
					C._r(img,end,y+2+k%3,1,1,pale)
				for f: int in range(4):
					var b := C._hash(i*4+f,j,39)
					var px := x+2+b%(w-6)
					C._r(img,px,y+1+b%6,mini(2+(b>>4)%9,x+w-px),1,wood.lerp(pale if f%2 else grain,.62))
			if w >= 24 and k%4 == 1:
				var xx := x+7+k%(w-16)
				C._oval(img,xx,y+4,4,1,grain)
				C._r(img,xx-2,y+3,4,1,wood)
				C._r(img,xx-1,y+4,3,1,wood.lerp(D,.72))
				C._r(img,xx-3,y+6,6,1,wood.lerp(A,.39))
			x += width
			i += 1

static func _tiles(img: Image, scene: String, theme: Dictionary) -> void:
	var floor_base := Color("c2bf9f") if scene == "museum" else (theme.boards[0] as Color)
	if scene=="joja": floor_base=Color("cacdc2")
	var dark := floor_base.lerp(BLUE,.28 if scene=="joja" else .5)
	var pale := floor_base.lerp(I,.6)
	C._r(img,16,32,288,154,dark)
	for y: int in range(32,186,12):
		for x: int in range(16,304,12):
			var k := C._hash(x,y,371)
			var edge := x < 30 or x >= 280 or y <= 44 or y >= 164
			var col := floor_base.lerp(dark,(k%5)*.054)
			if scene=="joja":
				# Shell-lime tiles in the aisle, enamel splash tiles at the edges.
				if edge: col=BLUE.lerp(MARINE,.45+.08*(k%4))
				elif y==152 or x in [40,268]: col=GLASS.lerp(floor_base,.58)
			if edge and scene == "museum": col = MARINE if k%3 else BLUE
			C._r(img,x,y,11,11,col)
			C._r(img,x,y,11,1,col.lerp(pale,.63))
			C._r(img,x,y+1,1,10,col.lerp(pale,.36))
			C._r(img,x+10,y+2,1,9,col.lerp(BLUE,.18))
			if k%4 == 0:
				C._r(img,x+3,y+6,5,1,col.lerp(pale,.27))
				C._r(img,x+7,y+5,2,1,col.lerp(pale,.27))
			if scene == "museum" and edge:
				for j: int in range(4):
					C._r(img,x+2+j,y+5-j,1,1,BRASS)
					C._r(img,x+8-j,y+5-j,1,1,BRASS)
					C._r(img,x+2+j,y+5+j,1,1,GLASS)
					C._r(img,x+8-j,y+5+j,1,1,GLASS)
	if scene=="joja":
		for x:int in [39,280]: C._r(img,x,42,1,124,BRASS)
		for y:int in [55,164]:
			C._r(img,39,y,242,1,BRASS)
			C._r(img,39,y+1,242,1,MARINE)
			for x:int in range(47,274,14):
				for j:int in range(-3,4): C._r(img,x+j,y-4+absi(j),1,1,WHITE)
	if scene == "museum":
		for x: int in [39,280]: C._r(img,x,33,2,152,BRASS)
		for y: int in [54,162]: C._r(img,39,y,243,2,BRASS)

static func floorboards(img: Image, scene: String, theme: Dictionary) -> void:
	if theme.tile: _tiles(img,scene,theme)
	else: _planks(img,scene,theme)
	for y: int in range(32,186):
		var north := 1.-smoothstep(33,57,y)
		var south := smoothstep(169,186,y)
		for x: int in range(16,304):
			var edge := 1.-smoothstep(0.,25.,minf(x-16,303-x))
			var shadow := (.38*north+.30*south+.32*edge)
			if shadow < .02: continue
			img.set_pixel(x,y,img.get_pixel(x,y).lerp(P,shadow))
	# The last board disappears into a kickboard at the threshold.
	C._r(img,16,186,288,3,W)

func _outside() -> Texture2D:
	if _atlas.has("outside"): return _atlas.outside
	var img := Image.create(512,296,false,Image.FORMAT_RGBA8)
	img.fill(Color("151727"))
	for k: int in range(32):
		var tone := Color("101424").lerp(Color("342437"),k/32.)
		C._r(img,4*k,2*k,512-8*k,296-4*k,tone)
	# Deep overlapping roof tiles on the cut edges of the room.
	for side: int in [0,1]:
		for band: int in range(4):
			var shade := Color("17162b").lerp(Color("463247"),band*.19)
			for j: int in range(19):
				var x := 45+band*14 if side == 0 else 453-band*14
				var y := 33+j*12+band*2
				C._r(img,x,y,17,10,Color("120f20"))
				C._r(img,x+1,y+1,16,7,shade)
				C._r(img,x+1,y+2,15,1,shade.lerp(Color("665062"),.20))
				C._r(img,x+1,y+8,15,2,shade.lerp(K,.59))
				if side == 1: C._r(img,x+15,y+1,1,9,shade.lerp(P,.5))
		for j: int in range(25):
			var xx := C._hash(j,side,921)%42
			var yy := C._hash(j,side,718)%230
			var x := 37+xx if side == 0 else 472-xx
			var y := 30+yy
			C._oval(img,x,y,8+j%5,7,Color("101426"))
			C._oval(img,x,y-3,8,6,Color("192034"))
			C._oval(img,x+2,y-4,4,3,Color("1c2839"))
	for j: int in range(33):
		var x := 91+j*10
		C._r(img,x,33,9,21,Color("151329"))
		C._r(img,x+1,33,6,20,Color("2c253a"))
		C._r(img,x+1,35,1,17,Color("3f3043"))
		C._r(img,x,243,9,7,Color("281b2b"))
		C._r(img,x+1,244,6,1,Color("5a3441"))
	return _keep("outside",img)

func backdrop(view: Node2D) -> void:
	view.draw_rect(Rect2(-160,-130,480,360),Color("151727"))
	view.draw_texture_rect(_outside(),Rect2(-48,-24,256,148),false)

static func _tie(img: Image, x: int, y: int, span: int, upright: bool) -> void:
	if upright:
		C._r(img,x,y,10,span,K)
		for i: int in range(8):
			C._r(img,x+1+i,y+1,1,span-2,[W,L,M,D,D,W,P,W][i])
		for i: int in range(y+11,y+span-6,42):
			C._r(img,x,i,10,5,K)
			C._r(img,x+1,i+1,8,2,BLUE)
			C._r(img,x+2,i+1,2,2,BRASS)
			C._r(img,x+2,i+1,1,1,I)
			C._r(img,x+4,i+11,1,9,M)
	else:
		C._r(img,x,y,span,9,K)
		for i: int in range(7):
			C._r(img,x+1,y+1+i,span-2,1,[M,L,D,M,D,W,P][i])
		for i: int in range(x+9,x+span-5,49):
			C._r(img,i,y,5,9,K)
			C._r(img,i+1,y+1,3,6,BLUE)
			C._r(img,i+2,y+2,1,2,H)
			C._r(img,i+9,y+4,12,1,W)

static func _window(img: Image, x: int, cloth: Array) -> void:
	# Casement, brass latches, tied-back curtains, hand-stitched hem.
	C._r(img,x-5,7,48,4,W)
	C._r(img,x-4,8,46,1,A)
	C._r(img,x-6,7,3,3,BRASS)
	C._r(img,x+41,7,3,3,BRASS)
	for xx: int in [x-2,x+36]:
		C._r(img,xx,11,4,18,P)
		C._r(img,xx+1,12,2,14,M)
	C._r(img,x+17,11,2,16,D)
	C._r(img,x+18,11,1,16,H)
	C._r(img,x+1,19,36,2,D)
	C._r(img,x+1,19,36,1,H)
	for i: int in range(4):
		var px := x+4+i*8
		for j: int in range(3):
			C._r(img,px+j,16-j,1,1,Color(I,.67))
	C._r(img,x-4,27,46,5,W)
	C._r(img,x-4,27,46,1,I)
	C._r(img,x-3,28,44,2,A)
	C._r(img,x,31,39,1,D)
	for side: int in [0,1]:
		for j: int in range(24):
			var width := 5+roundi(5.5*absf((j-14)/14.))
			var px := x-5 if side == 0 else x+43-width
			C._r(img,px,9+j,width,1,cloth[0])
			C._r(img,px+1,9+j,width-2,1,cloth[1])
			C._r(img,px+2,9+j,1,1,cloth[2])
			C._r(img,px+width-3,9+j,2,1,cloth[2])
			C._r(img,px+width-2,9+j,1,1,cloth[3])
			if j in [2,14,15,21]:
				C._r(img,px+1,9+j,width-2,1,cloth[4] if j != 15 else A)
		var hook := x if side == 0 else x+38
		C._r(img,hook-1,23,2,5,L)
		C._r(img,hook-1,23,1,4,H)
		C._r(img,hook-2,27,3,2,A)
		C._r(img,hook-2,27,2,1,I)

static func _fern(img: Image, x: int, ground: int, flower: bool = false) -> void:
	C._oval(img,x+3,ground,10,2,Color(K,.54))
	for i: int in range(12):
		var span := 6+i/5
		C._r(img,x-span,ground-i,span*2,1,P)
		C._r(img,x-span+1,ground-i,span*2-3,1,CRIMSON)
		C._r(img,x-span+2,ground-i,span,1,M)
		C._r(img,x-span+3,ground-i,2,1,L)
	C._r(img,x-8,ground-4,15,2,A)
	C._r(img,x-9,ground-12,18,4,W)
	C._r(img,x-9,ground-12,17,2,L)
	C._r(img,x-8,ground-12,8,1,H)
	for i: int in range(11):
		var vx := (i-5)*1.94
		var vy := -(8+i*7%13)
		for j: int in range(10):
			var px := x+roundi(vx*j/10.)
			var py := ground-11+roundi(vy*j/10.+vx*vx*.04*j/10.)
			var w := 1 if j in [0,1,9] else 2
			C._r(img,px-w,py,w*2,2,ROOT)
			C._r(img,px-w,py,w,2,LIME if (i+j)%3 == 1 else JADE)
			if j >= 7: C._r(img,px-w,py,1,1,YOUNG)
			if flower and i%2 == 1 and j == 9:
				C._oval(img,px,py,2,2,CHILLI if i%4 == 1 else I)
				C._r(img,px-1,py-1,2,2,H)

static func _lantern(img: Image, x: int, y: int) -> void:
	C._r(img,x-1,6,2,y-8,K)
	C._r(img,x-1,6,1,y-8,BRASS)
	C._r(img,x-3,y+6,7,3,K)
	C._r(img,x-1,y+8,3,4,M)
	C._r(img,x,y+8,1,3,H)
	C._oval(img,x,y,6,7,P)
	C._oval(img,x,y,5,6,CHILLI)
	C._oval(img,x,y,4,6,AMBER)
	C._oval(img,x-1,y-1,3,5,H)
	C._r(img,x-2,y-3,2,6,I)
	C._r(img,x-4,y-8,9,3,P)
	C._r(img,x-3,y-7,7,1,BRASS)
	for j: int in [-4,0,5]:
		C._r(img,x-4,y+j,9,1,A)

static func _pendulum(img: Image, x: int) -> void:
	C._r(img,x-6,12,13,19,W)
	C._r(img,x-5,16,11,14,L)
	C._r(img,x-4,18,9,11,P)
	C._r(img,x,21,1,6,BRASS)
	C._oval(img,x,26,2,2,A)
	C._oval(img,x,15,9,8,P)
	C._oval(img,x,15,8,7,L)
	C._oval(img,x,15,7,6,W)
	C._oval(img,x,15,6,5,I)
	C._r(img,x,15,1,1,P)
	C._r(img,x-5,15,1,1,M)
	C._r(img,x,19,1,1,M)

static func _compass(img: Image, x: int, y: int, r: int) -> void:
	for i: int in range(5):
		var radius := r-i
		C._oval(img,x,y,radius,roundi(radius*.69),[K,BRASS,H,BLUE,MARINE][i])
	for i: int in range(32):
		var a := i*PI/16.
		var dx := roundi(cos(a)*(r-7))
		var dy := roundi(.69*sin(a)*(r-7))
		C._r(img,x+dx-1,y+dy,2,1,H if i%4 == 0 else GLASS)
	for k: int in range(8):
		var length: float = r-6 if k%2 == 0 else (r-5)*.65
		var a := k*PI/4
		for j: int in range(int(length)):
			var w := roundi((1.-j/float(length))*4)
			for u: int in range(-w,w+1):
				var dx := roundi(cos(a)*j-sin(a)*u)
				var dy := roundi((sin(a)*j+cos(a)*u)*.69)
				var color := H if u < 0 else L
				if k%2: color = GLASS if u < 0 else BLUEGREEN
				if k == 6: color = AMBER if u < 0 else CHILLI
				C._r(img,x+dx,y+dy,1,1,color)
	C._oval(img,x,y,5,4,BLUE)
	C._oval(img,x,y,3,2,BRASS)
	C._r(img,x-1,y-1,2,2,I)

static func _fishbone(img: Image, x: int, y: int) -> void:
	# Enamel maritime emblems form part of the panelling, separate from
	# the two game-owned collection cases.
	C._r(img,x-49,y-12,98,25,P)
	C._r(img,x-48,y-11,96,23,BRASS)
	C._r(img,x-46,y-10,92,21,BLUE)
	C._r(img,x-43,y-8,86,17,MARINE)
	C._r(img,x-37,y,68,2,A)
	for i: int in range(17):
		var k := 6-roundi(absf(i-6.)*.44)
		for j: int in range(-k,k+1):
			C._r(img,x-18+3*i+absi(j)/2,y+j,1,1,I if j < 2 else BRASS)
	C._oval(img,x-29,y,10,6,BRASS)
	C._oval(img,x-28,y-1,9,4,I)
	C._oval(img,x-31,y-2,2,2,BLUE)
	C._r(img,x-38,y+1,11,1,MARINE)
	for i: int in range(8):
		C._r(img,x+30+i,y-i,2,2,I)
		C._r(img,x+30+i,y+i,2,2,A)

static func _market(img: Image) -> void:
	C._r(img,109,10,102,2,W)
	C._r(img,109,10,102,1,A)
	for i: int in range(6):
		var x := 114+i*16
		var dye := MARINE if i%2 else BLUEGREEN
		C._r(img,x,11,14,19,BLUE)
		C._r(img,x+1,11,12,18,dye)
		C._r(img,x+2,11,1,18,GLASS)
		C._r(img,x+1,12,12,1,I)
		C._r(img,x+1,26,12,1,A)
		for u: int in range(10):
			var w := roundi(sin(u*.63)*2)
			C._r(img,x+2+u,20+w,1,2,WHITE)

static func _crates(img: Image) -> void:
	# A woven slat runs in front of each tier. The colours read at 1x.
	C._r(img,19,87,21,46,Color("4a243554"))
	for i: int in range(3):
		var x := 20
		var y := 88+i*14
		C._r(img,x,y,18,14,P)
		C._r(img,x+1,y+1,16,10,D)
		C._r(img,x+2,y+2,14,7,W)
		var row: Array = [[CRIMSON,CHILLI,Color("ff9863")],[ROOT,LIME,YOUNG],[D,AMBER,H]][i]
		for j: int in range(5):
			var cx := x+4+5*(j%3)+2*(j/3)
			var cy := y+3+4*(j/3)+j%2
			C._oval(img,cx,cy,3,3,row[0])
			C._oval(img,cx,cy-1,2,2,row[1])
			C._r(img,cx-1,cy-2,2,1,row[2])
			C._r(img,cx,cy-4,2,1,JADE)
		C._r(img,x+1,y+9,16,4,M)
		C._r(img,x+1,y+9,16,1,A)
		C._r(img,x+7,y+11,5,1,W)
		for edge: int in [x+1,x+15]:
			C._r(img,edge,y+2,2,11,L)
			C._r(img,edge,y+3,1,1,I)
			C._r(img,edge,y+11,1,1,BLUE)

static func _bale(img: Image, x: int, y: int) -> void:
	C._oval(img,x,y,16,4,Color("43233173"))
	C._r(img,x-14,y-14,28,14,W)
	C._r(img,x-13,y-16,26,17,W)
	C._r(img,x-13,y-14,26,13,M)
	C._r(img,x-12,y-15,24,9,A)
	for i: int in range(80):
		var k := C._hash(x,i,y)
		var row := k%14
		var dye: Color = H if row < 4 else (A if row < 11 else L)
		C._r(img,x-12+(k/19)%23,y-15+row,1+(k/85)%4,1,dye if k%3 != 1 else M)
	for u: int in [x-8,x+6]:
		C._r(img,u,y-15,3,15,P)
		C._r(img,u,y-15,2,14,BLUEGREEN)
		C._r(img,u,y-15,1,5,GLASS)

static func _hayloft(img: Image, barn: bool) -> void:
	for n: int in range(162):
		var k := C._hash(16,n,82 if barn else 21)
		var x := 24+k%270
		var y := 45+(k/413)%131
		if x > 65 and x < 250 and y > 66 and k%4 != 0: continue
		var color := Color("ffe2948c") if n%6 == 0 else Color("e8af6777")
		C._r(img,x,y,2+k%3,1,color)
		C._r(img,x+2,y+(1 if n%2 else -1),2,1,color)
	if barn:
		_bale(img,37,49)
		_bale(img,65,46)
		_bale(img,281,46)
		_bale(img,254,49)
		_bale(img,268,40)
	else:
		_bale(img,254,49)
		_bale(img,281,49)

# Left edges in world units. The shell, weather, dust and shader all read
# this plan. A narrow trade building has a single bank of light.
const WINDOWS := {
	"home":[26.],
	"shop":[22.],
	"saloon":[21.],
	"museum":[115.],
	"smith":[114.],
	"hall":[24.],
	"coop":[28.],
	"barn":[114.],
	"joja":[23.,113.],
}
const WINDOW_PAIR := [25.,113.]

static func windows(scene: String) -> Array:
	return WINDOWS.get(scene,WINDOW_PAIR)

static func light_centres(scene: String) -> Vector2:
	var edges := windows(scene)
	return Vector2(edges[0]+9.5,edges[1]+9.5 if edges.size()>1 else -200.)

func piece(view: Node2D, key: String, feet: Vector2) -> void:
	var id := "piece-"+key
	if not _atlas.has(id):
		_keep(id,Trades.new().furniture(key))
	var tex: Texture2D = _atlas[id]
	view._add_object(tex,feet,tex.get_width()*.5,tex.get_height()*.5,.5,true)

func _trim(scene: String) -> Texture2D:
	if _atlas.has(scene): return _atlas[scene]
	var img := Image.create(320,200,false,Image.FORMAT_RGBA8)
	var cloth: Array = CLOTH.get(scene,CLOTH.home)
	for x: int in [7,303]:
		_tie(img,x,3,190,true)
		for y: int in [39,88,140,178]:
			C._r(img,x-1,y,12,3,W)
			C._r(img,x,y,10,1,A)
	_tie(img,7,0,306,false)
	_tie(img,7,185,130,false)
	_tie(img,183,185,130,false)
	RoomFittings.new().decorate(img,scene)
	Trades.new().decorate(img,scene)
	for x: float in windows(scene): _window(img,roundi(x*2.),cloth)
	if scene in ["home","saloon"] or not Bays.PLANS.has(scene):
		for x: int in [26,292]: _lantern(img,x,19)
	else:
		Bays.new().lights(img,scene)
	match scene:
		"home":
			_pendulum(img,186)
			_fern(img,287,164,true)
			_fern(img,27,116)
		"museum":
			_compass(img,84,104,36)
			_fishbone(img,160,19)
			_fern(img,44,145)
		"shop":
			_market(img)
			_crates(img)
			_fern(img,283,165,true)
		"saloon":
			_fern(img,290,134)
			_lantern(img,96,29)
			_lantern(img,216,29)
		"coop","barn":
			_hayloft(img,scene == "barn")
		"hall":
			_pendulum(img,193)
	return _keep(scene,img)

func dress(view: Node2D, scene: String) -> void:
	view.draw_texture_rect(_trim(scene),Rect2(0,0,160,100),false)
	for side: int in [0,1]:
		if not Bays.used(scene,side): continue
		var key := "bay-%s-%d" % [scene,side]
		if not _atlas.has(key): _keep(key,Bays.new().bay(scene,side))
		view.draw_texture_rect(_atlas[key],Rect2(-26. if side==0 else 151.5,0,34.5,100.),false)
	# Highlights below the curtains, with rain and sunset sampled live.
	var minute := float(view._state.get("minute",720.))
	if scene in ["home","hall"]:
		# Real minute and hour hands, shared with the upper-right clock.
		var hub := Vector2(96.5 if scene == "hall" else 93.,7.5)
		for period: float in [720.,60.]:
			var extent := 2. if period == 60. else 1.5
			var axis := Vector2.UP.rotated(minute*TAU/period)
			for i: int in range(roundi(extent*2.)+1):
				var tip := (hub+axis*i*.5).snapped(Vector2(.5,.5))
				view.draw_rect(Rect2(tip,Vector2(.5,.5)),P if period == 60. else D)
	var nights := maxf(1.-smoothstep(288,382,minute),smoothstep(1060,1160,minute))
	var bad: bool = view._weather_code(str(view._state.get("weather","晴"))) >= 2
	var hue := Color("aeccef") if bad or nights > .5 else Color("ffea92")
	var strength := .15 if bad else lerpf(.26,.17,nights)
	var dx := 7.5-.017*clampf(minute-360.,0.,720.)
	for edge_x: float in windows(scene):
		var x := edge_x+1.
		for i: int in range(52):
			if i in [24,25,26,27]: continue
			var u := i/51.
			var alpha := strength*(.62+.38*sin(PI*u))
			for edge: float in [0.,9.]:
				var px := snappedf(x+edge+dx*(u+.31),.5)
				view.draw_rect(Rect2(px,21.+i*.5,8.5,.5),Color(hue,alpha))
		if not bad:
			for i: int in range(10):
				var age := fposmod(view._time*.123+i*.31,1.)
				var p := Vector2(x+2.+i*1.53+dx*age,19.+age*26.)
				view.draw_rect(Rect2(p.snapped(Vector2(.5,.5)),Vector2(.5,.5)),Color(I,sin(PI*age)*.91))
	for p: Vector2 in [Vector2(13.,9.5),Vector2(146.,9.5)]:
		view._push_emissive(p,16.,Color("ffb847"),.27+nights*.25)

func threshold(view: Node2D, feet: Vector2, scene: String) -> void:
	var top := feet.y-7.
	var depth := clampi(roundi((96.-top)*2.),16,34)
	var key := "sill-%s-%d" % [scene,depth]
	if not _atlas.has(key): _keep(key,RoomFittings.new().steps(depth,scene))
	view.draw_texture_rect(_atlas[key],Rect2(feet.x-12.,top,24.,depth*.5),false)

func carpet(view: Node2D, scene: String, rect: Rect2) -> void:
	var w := roundi(rect.size.x*2.)
	var h := roundi(rect.size.y*2.)
	var key := "%s-%s" % [scene,rect.size]
	var area := Rect2(rect.position-Vector2(1,1),rect.size+Vector2(2,2))
	if _atlas.has(key):
		view.draw_texture_rect(_atlas[key],area,false)
		return
	var img := Image.create(w+4,h+4,false,Image.FORMAT_RGBA8)
	var cloth: Array = CLOTH.get(scene,CLOTH.home)
	C._r(img,4,4,w,h,Color(K,.39))
	for k: int in range(7):
		C._r(img,2+k,2+k,w-2*k,h-2*k,cloth[[0,3,1,4,2,3,1][k]])
	for i: int in range(3,w,2):
		for y: int in [0,h+2]:
			C._r(img,i,y,1,2,cloth[4 if i%4 == 1 else 3])
	for i: int in range(9,w-5):
		for y: int in [9,h-6]:
			var dy := [-1,0,1,1,0,-1][i%6] as int
			C._r(img,i,y+dy,1,1,cloth[3])
	var mx := w/2+2
	var my := h/2+2
	# A little two-colour trawler motif, stitched into the welcome mat.
	for j: int in range(8):
		C._r(img,mx+1,my-5+j,j,1,cloth[4])
		C._r(img,mx-j-1,my-5+j,j,1,cloth[2])
	C._r(img,mx,my-6,1,10,A)
	C._r(img,mx,my-6,4,1,AMBER)
	C._r(img,mx-10,my+2,20,1,cloth[0])
	C._r(img,mx-8,my+3,16,1,A)
	C._r(img,mx-7,my+4,14,1,cloth[4])
	for x: int in [mx-15,mx+15]:
		for y: int in range(-2,3):
			C._r(img,x-2+absi(y),my+y,5-2*absi(y),1,cloth[3])
		C._r(img,x,my,1,1,cloth[4])
	view.draw_texture_rect(_keep(key,img),area,false)

func cabinet(view: Node2D, feet: Vector2, state: Dictionary, id: int, opacity: float) -> void:
	var category := "artifact" if id == 0 else "mineral"
	var total := int(view._safe_float(state.get(category+"_total"),0.))
	if total <= 0: return
	var count := clampi(int(view._safe_float(state.get(category+"_count"),0.)),0,total)
	var shelf: Variant=state.get(category+"_shelf")
	if shelf is Array:
		var origin:=feet-Vector2(Joinery.CASE_SIZE)*Vector2(.25,.5)
		for i: int in range(mini(mini(shelf.size(),count),6)):
			var accession:=int(view._safe_float(shelf[i],0.))
			if accession<1 or accession>53: continue
			var key:=category+str(accession)
			if not _atlas.has(key):
				_keep(key,Joinery.new().specimen(id==1,accession))
			var top:=Vector2(Joinery.MOUNTS[i%3]-5,Joinery.SHELVES[i/3]-9)
			view.draw_texture_rect(_atlas[key],Rect2(origin+top*.5,Vector2(5,4.5)),false,Color(1,1,1,opacity))
	# Enamel studs mark collection progress beyond the six visible mounts.
	var segments := mini(10,total)
	var filled := segments if count == total else mini(segments - 1, ceili(count*float(segments)/total))
	var lit := H if id == 0 else GLASS
	for j: int in range(segments):
		var pos := feet+Vector2((j-(segments-1)*.5)*1.3,-2.5)
		var tone := lit if j < filled else BLUE
		view.draw_rect(Rect2(pos.snapped(Vector2(.5,.5)),Vector2(1.,1.)),Color(tone,opacity))
