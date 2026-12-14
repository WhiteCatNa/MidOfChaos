extends "res://VillageKit.gd"
## The south garden follows the clipped lake spans. The working fishpond
## is a smaller stone-lined basin, with an intake and a harvest basket.
## Bake the banks once. Only caustics, rain rings and stocked fish move.
const SNOW := Color("e8f1f5")
const ICE := Color("cbdfea")
const COLD := Color("82a9d0")
const GLASS := Color("b2d9da")
const MOSS := Color("5d7c3e")
const TWIG := Color("8a8170")
const LAKE := [
	Color("183f4b"),Color("225a62"),Color("256e78"),Color("2a8490"),
	Color("31969e"),Color("40abaa"),Color("5abcb6"),Color("83d1bf")
]
const WINTER := [
	Color("243e5c"),Color("305775"),Color("477695"),Color("538fa9"),
	Color("71a8bc"),Color("91c2ce"),Color("afd8dc"),Color("d0ebed")
]
const VERGE := [
	[ROOT,LEAF,GREEN,SPRIG,TIP],
	[DEEP,ROOT,LEAF,GREEN,SPRIG],
	[WOOD,CLAY,OAK,STRAW,BUTTER],
	[STONE,SLATE,FOG,ICE,SNOW]
]
var _stems: Array
var _basins := {}
var _south: Texture2D
var _quarter := -1
var _edges: Array[PackedVector2Array]=[]
var _origin := Vector2.ZERO
var _sparkles: Array[Vector3] = []

func _start(quarter: int, wide: int, tall: int) -> void:
	season=clampi(quarter,0,3)
	_stems=VERGE[season]
	canvas(wide,tall,131)

func _granite(x: int, y: int, rx: int, ry: int, moss := false) -> void:
	var n := C._hash(x,y,57)
	var top := y-ry
	var crown := IVORY if n%4==1 else SHELL
	var shade := STONE if n%2 else GREY
	var pitch := n%3-1
	for dx: int in range(-rx,rx+1):
		var dist := absf(float(dx)/rx)
		var lift := maxi(0,absi(dx)-rx+2)
		var cap := top+lift+int(dx*pitch>1)
		var foot := y+ry-roundi(dist*dist*1.5)-int(dx*pitch<-1)
		var seam := y-roundi(dist)+int(dx<1)
		r(x+dx,cap,1,foot-cap+2,COAL)
		r(x+dx,cap+1,1,foot-cap,shade)
		r(x+dx,cap,1,seam-cap,TWIG if dx>rx/2 else SILL)
		r(x+dx,cap,1,1,crown if dx<=rx/2 else TWIG)
		if dx<0 and dx>-rx: dot(x+dx,cap+1,SHELL)
		if dx==-rx or dx==rx: r(x+dx,cap,1,foot-cap+1,STONE)
		if season==3 and dist<.9:
			r(x+dx,cap-1,1,3 if dx%3==0 else 2,ICE)
			r(x+dx,cap-1,1,2 if dx<0 else 1,SNOW)
	if rx>3:
		r(x-1,top+1,2,1,SNOW if season==3 else crown)
		r(x-2,y+1,2,1,SLATE if n%2 else TWIG)
		dot(x+1,y,shade)
		dot(x+2,y-1,TWIG)
	if season!=3 and moss:
		r(x-rx+1,top+1,rx+1,1,_stems[2])
		r(x-rx,top+2,3,2,_stems[1])
		r(x-rx+1,top+1,2,1,_stems[3])
		dot(x-rx,top+4,_stems[2])

func _rush(x: int, y: int, length: int, catkins: bool) -> void:
	# Dark, arcing outer blades, then two nearer stems catching the light.
	var seed_value := C._hash(x,y,9)
	oval(x,y,5,1,_stems[0])
	for i: int in 9:
		var n := C._hash(i,11,seed_value)
		var lean := int([-7,6,-3,4,1,-5,3,-2,6][i])
		var rise := maxi(3,length+n%4-2-absi(lean)/2)
		var start := x+lean/3
		for j: int in range(rise):
			var f := float(j)/rise
			var u := start+roundi(lean*f*f*.78)
			var v := y-j
			var tone := clampi(1+int(i>4)+int(f>.51)+int(f>.78)-int(i%4==0),0,4)
			if j<rise-2: r(u,v,2,1,_stems[maxi(0,tone-1)])
			dot(u,v,_stems[tone])
	if catkins:
		for offset: int in [-3,2]:
			var tip := y-length+offset/2
			line(x+offset,y-1,x+offset-1,tip,_stems[1])
			var stalk := x+offset-1
			r(stalk,tip-3,2,4,WOOD)
			r(stalk,tip-3,1,3,HONEY)
			dot(stalk,tip-3,SNOW if season==3 else BUTTER)
	r(x-3,y,5,1,_stems[1])
	r(x-2,y-1,3,1,_stems[3])

func _sedge(x: int, y: int, size: int) -> void:
	for i: int in range(size):
		var n := C._hash(i,x,y)
		var u := x-5+n%11
		var v := y-1+(n/11)%5
		var reach := 1+(n/31)%3
		r(u-1,v,3,1,_stems[1])
		line(u-1,v-1,u-1+n%3-1,v-reach,_stems[2])
		dot(u-2,v-reach,_stems[3])
		if i==1 and season!=3:
			r(u,v-3,2,2,IVORY if season==0 else GOLD)
			dot(u,v-3,WHITE)

func _leaf(x: int, y: int, radius: int, bloom := false) -> void:
	oval(x+1,y+1,radius,2,DEEP)
	oval(x,y,radius,2,ROOT)
	oval(x,y-1,radius,1,MOSS if season==2 else GREEN)
	r(x-radius+1,y-2,radius+1,1,STRAW if season==2 else SPRIG)
	r(x+1,y,radius,1,TEAL)
	r(x-radius+1,y-1,2,1,BUTTER if season==2 else TIP)
	if not bloom: return
	r(x-2,y-2,5,2,WINE)
	r(x-3,y-3,7,2,Color("da9c9d"))
	r(x-1,y-5,3,4,BLUSH)
	r(x-2,y-3,5,1,WHITE)
	dot(x,y-5,WHITE)
	dot(x-3,y-4,IVORY)
	dot(x+3,y-4,IVORY)
	r(x-1,y-2,3,1,GOLD)
	dot(x,y-3,LIME)

func _floe(x: int,y: int,rx: int) -> void:
	oval(x,y,rx,2,COLD)
	oval(x-1,y-1,rx-1,2,ICE)
	r(x-rx,y-1,rx,1,SNOW)
	r(x+1,y-3,rx-3,1,SNOW)
	r(x+2,y+1,rx/2,1,GLASS)

# Each pair is one unit tall. The edges are rasterised at half-unit scale,
# using the same centres as the bridge. A short distance field gives the
# water a dark bank reflection and clear, pale shallows at the near edge.
func _garden(rows: Array[PackedVector2Array], quarter: int) -> bool:
	if rows.size()!=32 or rows[0].size()!=2: return false
	var left := rows[0][0].x
	var right := left
	for j: int in rows.size():
		var span := rows[j]
		if span.size()!=2 or not span[0].is_finite() or not span[1].is_finite(): return false
		if span[0].x>=span[1].x or not is_equal_approx(span[0].y,span[1].y): return false
		if not is_equal_approx(span[0].y,rows[0][0].y+j): return false
		left=minf(left,span[0].x)
		right=maxf(right,span[1].x)
	left=floorf(left)
	if not is_equal_approx(ceilf(right)-left,20.): return false
	# Fixed stone groups belong to this bank only. Let the generic
	# water renderer handle clipped contours and other lake layouts.
	for at: Array in [[0,4,16],[8,2,20],[16,0,20],[25,3,20],[28,5,17],[31,13,15]]:
		var span := rows[at[0]]
		if absf(span[0].x-left-at[1])>1. or absf(span[1].x-left-at[2])>1.: return false
	_start(quarter,64,88)
	_origin=Vector2(left-6.,rows[0][0].y-6.5)
	var dist := PackedInt32Array()
	dist.resize(w*h)
	for j: int in 32:
		var l := roundi((rows[j][0].x-_origin.x)*2)
		var hi := roundi((rows[j][1].x-_origin.x)*2)
		for dy: int in 2:
			var v := j*2+12+dy
			for x: int in range(l,hi):
				dist[v*w+x]=mini(x-l+1,hi-x)
			# Uneven grass tufts catch the light above a narrow cut bank.
			var n := C._hash(5,v/3,801)
			r(l-4-n%2,v,hi-l+8+(n/7)%3,1,_stems[2])
			r(l-2-(n/7)%2,v,hi-l+5,1,_stems[1])
			r(l-1,v,hi-l+2,1,_stems[0])
	for j: int in range(1,h):
		for x: int in range(12,52):
			var off := j*w+x
			dist[off]=mini(dist[off],dist[off-w]+1)
	for j: int in range(h-2,0,-1):
		for x: int in range(12,52):
			var off := j*w+x
			dist[off]=mini(dist[off],dist[off+w]+1)
	_sparkles.clear()
	var tones: Array = WINTER if season==3 else LAKE
	for y: int in range(12,76):
		var phase := sin(y*.29)*.9+sin(y*.83)*.45
		for x: int in range(12,52):
			var d := dist[y*w+x]
			if d==0: continue
			var n := C._hash(x/4,y,61)
			var ray := sin(x*.24+y*.116+phase*.32)+sin(x*.32-y*.21+phase*.27)
			var cloud := clampf(1.-absf(x-42.+y*.37+phase*2.)/12.,0.,1.)
			var value := 2.65+ray*.48+phase*.45+cloud*1.7+y*.022
			# A broken reflection beneath the east willow. Ribbons of
			# daylight lie diagonally across the open centre.
			if x>36+phase*1.6+(n/73)%3 and y>26 and y<57:
				value-=.8+.5*cos(x*1.2+phase)
			if (n/17)%7==0: value+=.65
			if x>40+phase and y<54: value-=.9
			if y<21+phase*3. or x<19+phase: value-=1.2
			if d<6: value+=float(6-d)*.31
			var idx := clampi(roundi(value)+int(n%13==0),1,7)
			if d<=2: idx=0 if d==1 else 1
			if d==3 and (y<28 or x>42): idx=1
			dot(x,y,tones[idx])
			if d>4 and n%13==0 and x%4==0:
				r(x-2,y,2+n%3,1,tones[mini(7,idx+1)])
	for v: Vector3 in [Vector3(31,24,4),Vector3(34,29,6),Vector3(25,32,5),
			Vector3(22,35,4),Vector3(30,42,7),Vector3(29,44,3),Vector3(19,49,5),
			Vector3(24,54,4),Vector3(32,58,5),Vector3(28,63,3),Vector3(35,67,6)]:
		if dist[int(v.y)*w+int(v.x)]>4:
			var fleck := int(v.x)
			var line_y := int(v.y)
			r(fleck-1,line_y,int(v.z)+1,1,tones[6])
			dot(fleck,line_y,tones[7])
			_sparkles.append(v)
	_bank_details()
	_south=ImageTexture.create_from_image(img)
	_edges=rows.duplicate()
	_quarter=quarter
	return true

func _bank_details() -> void:
	# South of the fork in the footpath, stone steps on one side, a soft
	# reed bed on the other. No regular ring of equally sized cobbles.
	for pos: Array in [[26,12,9],[37,12,10],[48,19,6],[12,38,5],[20,66,6],[32,73,9],
		[40,74,7],[45,71,6],[49,67,5],[50,56,5]]:
		oval(pos[0],pos[1],pos[2],4,_stems[2])
		oval(pos[0],pos[1],pos[2]-1,3,_stems[0])
	for t: Array in [
		[18,17,4,3,true],[24,13,5,4,false],[33,12,6,3,true],[42,14,5,4,false],
		[47,18,4,3,false],[50,23,3,2,true],[16,27,4,3,false],
		[12,42,3,2,true],[11,47,5,4,false],[15,51,4,3,true],[19,63,3,3,false],
		[20,68,5,3,true],[26,69,4,3,false],[32,73,5,3,true],[41,75,5,3,false],
		[46,70,4,3,true],[50,62,4,3,false],[51,55,4,2,true]]:
		_granite(t[0],t[1],t[2],t[3],t[4])
	for g: Array in [[15,22,8],[9,37,8],[9,54,9],[16,63,11],[21,71,6],
		[34,77,8],[46,76,9],[52,66,8],[54,54,7],[53,43,7],[53,30,9],[46,16,7],[19,15,9]]:
		_sedge(g[0],g[1],g[2])
	if season!=3:
		_leaf(27,19,3)
		_leaf(20,25,3)
		_leaf(24,23,4,season!=2)
		_leaf(39,37,3)
		_leaf(43,34,4,season==1)
		_leaf(33,62,4,season!=2)
		_leaf(39,64,3)
		_leaf(39,59,2)
		if season==2:
			for p: Vector2i in [Vector2i(30,30),Vector2i(22,42),Vector2i(34,53),Vector2i(31,67)]:
				r(p.x,p.y,4,1,TEAL)
				r(p.x,p.y-1,3,1,EMBER)
				dot(p.x+2,p.y-2,STRAW)
	else:
		_floe(29,18,7)
		_floe(22,27,5)
		_floe(42,54,6)
		_floe(32,66,7)
		_floe(27,65,4)
	_rush(16,25,11,true)
	_sedge(12,38,12)
	_rush(16,59,8,false)
	_rush(47,69,13,true)
	_sedge(50,58,10)
	_sedge(30,75,10)

func garden(view: CanvasItem, rows: Array[PackedVector2Array], quarter: int, bounds: Rect2, t: float, rain: bool, minute: float) -> bool:
	if not _south or quarter!=_quarter or rows!=_edges:
		if not _garden(rows,quarter): return false
	var rect := Rect2(_origin,_south.get_size()*.5)
	if not bounds.intersects(rect): return true
	view.draw_texture_rect(_south,rect,false)
	var dusk := smoothstep(965.,1055.,minute)*(1.-smoothstep(1090.,1150.,minute))
	var daylight := smoothstep(305.,410.,minute)*(1.-smoothstep(1050.,1190.,minute))
	var ink := GLASS.lerp(LIME,dusk) if not rain else GLASS
	for i: int in _sparkles.size():
		var v := _sparkles[i]
		var pulse := sin(t*(1.4+i%3*.27)+i*2.31)
		var at := _origin+Vector2(v.x,v.y)*.5
		var a := (.44+.32*pulse)*(.5+.5*daylight)
		view.draw_rect(Rect2(at,Vector2(v.z*.5,.5)),Color(ink,a))
		if i%3==1:
			view.draw_rect(Rect2(at+Vector2(.5,-.5),Vector2(1,.5)),Color(WHITE,a*.54))
	if rain:
		for i: int in 4:
			_drop(view,_origin+[Vector2(16.,14.),Vector2(13.,20.),Vector2(19.,25.),Vector2(14.,29.)][i],t+i*.43)
	return true

func _drop(view: CanvasItem, at: Vector2, t: float) -> void:
	var phase := fposmod(t*1.26,1.)
	var width := 1.+phase*3.
	var ink := Color(GLASS,sin(phase*PI)*.46)
	view.draw_rect(Rect2(at-Vector2(width*.5,.5+phase*.5),Vector2(width,.5)),ink)
	view.draw_rect(Rect2(at+Vector2(-width*.5,phase),Vector2(width,.5)),ink)
	for side: int in [-1,1]:
		view.draw_rect(Rect2(at+Vector2(side*(width*.5+.5),0),Vector2(.5,.5)),ink)

func basin(quarter: int, upgraded := false) -> Texture2D:
	var key := quarter*2+int(upgraded)
	if _basins.has(key): return _basins[key]
	_start(quarter,52,28)
	oval(26,15,25,12,_stems[0])
	oval(25,14,25,12,STONE)
	oval(25,13,24,11,GREY)
	# The back cap is higher than the low lip at the feeding step.
	for stone: Array in [[6,10,4,3,true],[12,7,5,3,false],[19,5,4,3,true],[26,4,5,3,false],
			[35,5,5,3,false],[41,8,4,3,true],[46,11,3,3,false]]:
		_granite(stone[0],stone[1],stone[2],stone[3],stone[4])
	oval(26,14,22,10,COAL)
	oval(26,14,21,9,DEEP)
	oval(25,14,19,8,TEAL)
	oval(27,15,17,7,BLUE)
	oval(27,15,15,6,AIR if season==3 else SEA)
	oval(24,16,10,4,FOAM if season==3 else AIR)
	for row: Array in [[16,9,3],[27,10,5],[24,11,6],[32,12,4],[13,15,5],[25,16,4],[30,17,6],[20,18,6],[22,19,3]]:
		r(row[0],row[1],row[2],1,FOAM if row[1]%3==0 else MINT)
	if season==3:
		_floe(17,11,5)
		_floe(36,17,6)
	else:
		_leaf(14,14,4)
		_leaf(18,11,3,season!=2)
		_leaf(39,15,3)
	for stone: Array in [[4,15,3,3,true],[8,20,5,3,false],[15,22,4,3,true],[22,24,5,3,false],
			[30,24,4,3,false],[38,22,5,3,true],[44,20,4,3,false],[48,16,3,3,false]]:
		_granite(stone[0],stone[1],stone[2],stone[3],stone[4])
	_sedge(11,23,8)
	_sedge(38,24,6)
	_rush(8,16,7,true)
	_sedge(12,22,7)
	_rush(44,22,5,false)
	# Cedar feed chute and a copper lip on the upgraded inlet.
	timber(39,3,5,9,true)
	line(34,7,41,5,LINE,3)
	line(34,7,42,5,HONEY if upgraded else OAK,2)
	r(34,8,4,2,BARK)
	r(34,7,4,1,BUTTER if upgraded else LIGHT)
	r(35,9,2,4,FOAM)
	r(35,10,1,3,WHITE)
	r(33,13,6,1,MINT)
	dot(34,12,WHITE)
	if upgraded:
		r(38,2,7,2,LINE)
		r(39,2,5,1,GOLD)
		for y: int in [20,23]:
			timber(17,y,17,4)
			r(18,y,14,1,LIGHT)
			dot(20,y+1,STONE)
			dot(31,y+1,STONE)
	_basins[key]=ImageTexture.create_from_image(img)
	return _basins[key]

func paint_basin(view: CanvasItem, quarter: int, p: Vector2, stocked: bool, ready: bool, upgraded: bool, t: float) -> void:
	view.draw_texture_rect(basin(quarter,upgraded),Rect2(p-Vector2(13,12),Vector2(26,14)),false)
	for i: int in 2:
		var pulse := sin(t*2.4+i*2.)
		var at := p+Vector2(4.,-5.) if i==0 else p+Vector2(-2.,-6.5)
		view.draw_rect(Rect2(at-Vector2(1,0),Vector2(2,.5)),Color(WHITE,.49+.36*pulse))
	if stocked:
		var angle := t*.82
		var dx := cos(angle)
		var fish := p+Vector2(-.4+3.7*sin(angle),-4.55+1.1*dx)
		var axis := Vector2(dx,-sin(angle)*.45).normalized()
		var tail := fish-axis*1.7
		view.draw_rect(Rect2(fish-Vector2(1.,0.),Vector2(2.5,1.5)),Color(NAVY,.45))
		for side: int in [-1,1]:
			view.draw_rect(Rect2(tail+axis.orthogonal()*(.4*side+.2*sin(t*6.)),Vector2(.75,.75)),GOLD)
		view.draw_rect(Rect2(fish-Vector2(1.,.5),Vector2(2.5,1.)),STRAW)
		view.draw_rect(Rect2(fish-Vector2(.5,1.),Vector2(1.5,1.5)),LIME)
		view.draw_rect(Rect2(fish+axis*.7,Vector2(.5,.5)),DEEP)
		_drop(view,p+Vector2(-2.,-4.5),t*.34)
	if ready:
		# Brass egg basket rests on the ledge even with the HUD hidden.
		var ledge := p+Vector2(6.,-1.5)
		view.draw_rect(Rect2(ledge-Vector2(2.,1.5),Vector2(4.,2.)),BARK)
		view.draw_rect(Rect2(ledge-Vector2(1.5,1.),Vector2(3.,1.5)),HONEY)
		for i: int in 3:
			var egg := ledge+Vector2(i-1.5,-2.-.5*int(i==1))
			view.draw_rect(Rect2(egg,Vector2.ONE),TANGERINE)
			view.draw_rect(Rect2(egg,Vector2(.5,.5)),LIME)
