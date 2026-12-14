extends RefCounted
## Coastal carp windsocks, signalling cloth and salt-stained jetty wood.
## The route, the usable width and all lamp positions come from WorldView.
const C := preload("res://CoastPaint.gd")
const PENNANTS := [C.RED,C.SUN,C.SEA,C.FOAM,C.BRICK,C.GOLD,C.SKY,C.RED]
const INK := Color("38293c")
const LACQUER := Color("852d32")
const LIME := Color("fff5bc")
const SEA_GLASS := Color("65dec6")
var _tiles := {}

func _save(img: Image,key: String) -> Texture2D:
	var tex := ImageTexture.create_from_image(img)
	_tiles[key] = tex
	return tex

func _windsock(index: int, red: bool) -> Texture2D:
	var key := "fish-%d-%d" % [index,int(red)]
	if _tiles.has(key): return _tiles[key]
	var tex := Image.create(48,28,false,Image.FORMAT_RGBA8)
	var angle := TAU*index/12.0
	var cloth: Color = C.RED if red else C.SEA
	var silk: Color = C.GOLD if red else SEA_GLASS
	var fold: Color = LACQUER if red else C.HARBOUR
	for x: int in range(44):
		var u := float(x)/43.0
		var wave := sin(angle-7.8*u)
		var y := 14+roundi(u*(5.5*wave+sin(angle*2.0-9*u)))
		if x < 8:
			var h := roundi(x*.74)
			C._r(tex,x,14-h,1,1,C.JUTE)
			C._r(tex,x,14+h,1,1,C.JUTE)
			continue
		var r := roundi(6.2+1.1*sin(u*6.2)-3.8*u*u)
		if x >= 34:
			r = 3+roundi((x-34)*.54)
			var inner := maxi(0,roundi((x-37)*.94))
			for j: int in range(-r,r+1):
				if absi(j) < inner: continue
				var edge := absi(j) == r or absi(j) == inner
				C._r(tex,x,y+j,1,1,fold if edge else (LIME if x in [35,36,39] else silk if j < 0 else cloth))
			continue
		C._r(tex,x,y-r,1,2*r+1,INK)
		C._r(tex,x,y-r+1,1,2*r-1,cloth if wave > -.72 else cloth.lerp(fold,.21))
		C._r(tex,x,y-r+1,1,2,silk)
		C._r(tex,x,y+r-2,1,2,fold)
		if x in [9,10,18,19,32]:
			C._r(tex,x,y-r+1,1,2*r-1,LIME if x in [9,18,19,32] else silk)
		if x >= 21 and x < 32:
			for j: int in range(-r+2,r-1):
				var offset := (j+9)%4
				var mark := (x+(j+9)/4*2+int(offset in [1,2]))%4
				if mark == 1: C._r(tex,x,y+j,1,1,silk if j < 1 else LIME)
	var eye_y := 13+roundi(.32*(5.5*sin(angle-2.50)+sin(angle*2.-2.88)))
	C._oval(tex,14,eye_y,3,3,fold)
	C._oval(tex,14,eye_y,2,2,LIME)
	C._r(tex,13,eye_y-1,3,3,INK)
	C._r(tex,13,eye_y-1,1,1,C.FOAM)
	return _save(tex,key)

func _bunting(index: int) -> Texture2D:
	var key := "pennants-%d" % index
	if _tiles.has(key): return _tiles[key]
	var img := Image.create(110,27,false,Image.FORMAT_RGBA8)
	for x: int in range(110):
		var u := x/109.0
		var y := 1+roundi(32*u*(1.-u))
		C._r(img,x,y,1,2,INK)
		C._r(img,x,y,1,1,C.JUTE)
	for i: int in range(8):
		var x := 9+13*i
		var u := x/109.0
		var top := 2+roundi(32*u*(1.-u))
		var swing := sin(index*TAU/10.-i*.91)
		var tone: Color = PENNANTS[i]
		var darker := tone.lerp(INK,.43)
		var height := 10+i%3
		for j: int in range(height):
			var v := j/float(height)
			var center := x+roundi((2.1+swing*2.4)*v)
			var radius := roundi(4.3*(1.-v))
			C._r(img,center-radius,top+j,2*radius+1,1,darker)
			if radius > 0:
				C._r(img,center-radius,top+j,2*radius,1,tone)
				C._r(img,center-radius,top+j,1,1,tone.lerp(LIME,.55))
			if (i % 3 == 0 and j == 3) or (i == 2 and j in [3,4]): C._r(img,center-radius,top+j,2*radius,1,LIME)
		C._r(img,x-4,top-1,9,1,INK)
		C._r(img,x-4,top-2,1,2,LIME)
		C._r(img,x+4,top-2,1,2,LIME)
	return _save(img,key)

func _buoy_lantern() -> Texture2D:
	if _tiles.has("lantern"): return _tiles.lantern
	var img := Image.create(14,24,false,Image.FORMAT_RGBA8)
	C._r(img,3,12,8,12,INK)
	C._r(img,4,13,6,10,C.TIMBER)
	C._r(img,5,13,2,10,C.PINE)
	for y: int in [16,20]:
		C._r(img,3,y,8,3,INK)
		C._r(img,3,y,7,1,C.JUTE)
		C._r(img,4,y+1,5,1,C.PINE)
	C._r(img,1,5,12,11,INK)
	C._r(img,2,6,10,8,C.BRICK)
	C._r(img,3,6,8,7,C.GOLD)
	C._r(img,4,6,4,7,LIME)
	C._r(img,4,8,2,3,C.FOAM)
	for x: int in [2,9]: C._r(img,x,6,2,8,C.TIMBER)
	C._r(img,0,4,14,2,INK)
	C._r(img,2,2,10,2,INK)
	C._r(img,5,0,4,2,INK)
	C._r(img,5,1,3,1,C.GOLD)
	C._r(img,2,3,9,1,C.HARBOUR)
	C._r(img,1,4,6,1,SEA_GLASS)
	C._r(img,1,14,8,1,C.PINE)
	return _save(img,"lantern")

func _timber() -> Texture2D:
	if _tiles.has("planks"): return _tiles.planks
	var img := Image.create(30,252,false,Image.FORMAT_RGBA8)
	for i: int in range(25):
		var y := i*10
		var k := C._hash(i,5,123)
		var timber := Color("b17049").lerp(Color("ffde95"),.09*(k%7))
		C._r(img,4,y,22,10,Color("734334"))
		C._r(img,5,y+1,20,8,timber)
		C._r(img,5,y+1,19,1,timber.lerp(LIME,.62))
		C._r(img,5,y+7,19,2,timber.lerp(C.TIMBER,.29))
		C._r(img,6+k%6,y+4,k%7+5,1,timber.lerp(C.TIMBER,.25))
		C._r(img,14+k%4,y+6,k%4+4,1,timber.lerp(LIME,.36))
		if i%4 == 2:
			C._r(img,15,y+4,5,2,C.TIMBER)
			C._r(img,16,y+4,3,1,C.PINE)
			C._r(img,15,y+6,4,1,C.JUTE)
		for x: int in [7,22]:
			C._r(img,x,y+4,1,2,INK)
			C._r(img,x,y+4,1,1,C.JUTE)
	for x: int in [2,24]:
		C._r(img,x,0,4,250,C.TIMBER)
		C._r(img,x,1,1,248,C.JUTE)
		C._r(img,x+3,1,1,249,C.COAL)
		C._r(img,x+1,1,2,248,C.PINE)
		for y: int in range(5,250,26):
			C._r(img,x-1,y,6,8,INK)
			C._r(img,x,y+1,4,5,C.TIMBER)
			C._r(img,x-1,y+1,5,1,C.JUTE)
			C._r(img,x,y+2,3,2,C.PINE)
	return _save(img,"planks")

func pier(view: Node2D, bounds: Rect2, lamps: Array, time: float) -> void:
	if not bounds.intersects(Rect2(91,50,49,160)) or lamps.size() < 4: return
	var first: Vector2 = lamps[0]
	var foot: Vector2 = lamps[1]
	var head := (first + foot)*.5-Vector2(0,6)
	# Narrow, broken dark reflection on the lee side of the walkway.
	for side: float in [-1.,1.]:
		var x := head.x + side*6.
		var wet := minf(view._waterline(x)-head.y,103.)
		for j: int in range(ceili(maxf(0.,wet))):
			var y := head.y+j
			var wave := .5+.5*sin(time*1.9+y*1.52+side)
			var reach := snappedf(1.5+wave*(1.5 if side<0. else 4.5),.5)
			var pos := Vector2(x if side > 0 else x-reach,y)
			view.draw_rect(Rect2(pos,Vector2(reach,1)),Color(.055,.118,.239,.44-wave*.19))
			if j%4 == 1:
				pos.x += reach-.5 if side > 0 else -.5
				view.draw_rect(Rect2(pos,Vector2(1.5,.5)),Color(.83,1.,.96,.42))
	view.draw_texture_rect(_timber(),Rect2(head-Vector2(7.5,0),Vector2(15,125)),false)
	for p: Vector2 in lamps:
		if not bounds.has_point(p): continue
		view.draw_texture_rect(_buoy_lantern(),Rect2(p-Vector2(3.5,10.5),Vector2(7,12)),false)
	# The silk tail flutters in the same wind as the village trees.
	var pole := foot+Vector2(1,0)
	var wind := time*(1.45 if view._weather_code(str(view._state.get("weather","晴"))) >= 2 else 1.)
	view.draw_rect(Rect2(pole-Vector2(.5,30.),Vector2(1.5,27)),INK)
	view.draw_rect(Rect2(pole-Vector2(.5,29.),Vector2(.5,25)),C.JUTE)
	view.draw_rect(Rect2(pole-Vector2(1.,30.),Vector2(2.5,2.5)),C.TIMBER)
	view.draw_rect(Rect2(pole-Vector2(.5,30.),Vector2(1.5,1.5)),LIME)
	for i: int in range(2):
		var shift := 25.-9.*i
		var stretch := 1.0-.25*i
		var origin := pole-Vector2(0,shift+14*.5*stretch)
		view.draw_texture_rect(_windsock(int(wind*10.+i*4)%12,i == 0),Rect2(origin.snapped(Vector2(.5,.5)),Vector2(24,14)*stretch),false)
		view.draw_rect(Rect2(pole-Vector2(1.,shift+.5),Vector2(2.5,1)),C.JUTE)

func eaves(view: Node2D, tag: String, foot: Vector2, opacity: float, time: float) -> void:
	if tag == "boatyard":
		var start := foot+Vector2(-26.,-27.)
		view.draw_texture_rect(_bunting(int(time*8.)%10),Rect2(start,Vector2(52,13)),false,Color(1,1,1,opacity))
	elif tag == "home":
		var bell := (foot+Vector2(20,-15.5)).snapped(Vector2(.5,.5))
		var breeze := 1.+.25*sin(time*.7+foot.x)
		var phase := posmod(roundi(sin(time*2.3)*breeze*2.),7)
		view.draw_texture_rect(_windbell(phase),Rect2(bell-Vector2(3,0), Vector2(6,10)),false,Color(1,1,1,opacity))
	elif tag == "saloon":
		for x: float in [-8.,8.]:
			var point := foot+Vector2(x,-15.)
			var phase := clampi(roundi(1.45*sin(time*1.87+x*.05)),-1,1)
			view.draw_texture_rect(_red_lamp(phase),Rect2(point-Vector2(4,0),Vector2(8,11)),false,Color(1,1,1,opacity))
			var minute := float(view._state.get("minute",720.))
			var dark := maxf(smoothstep(985,1135,minute),1.-smoothstep(308,386,minute))
			if dark > .1:
				view._push_emissive(point+Vector2(phase*.5,5),10.,Color("ff7b35"),opacity*dark*(.47+.025*sin(time*4.2)))
	elif tag == "hall":
		# The hands use simulation time like the clock above the hearth.
		var hub := foot+Vector2(0,-26.5)
		var day_minute := float(view._state.get("minute",720.))
		for period: float in [720.,60.]:
			var a := TAU*day_minute/period
			var end := hub + Vector2(sin(a),-cos(a))*(2.5 if period==720. else 3.5)
			view.draw_line(hub,end.snapped(Vector2(.5,.5)), Color("352b38",opacity), .75 if period==720. else .5)
		view.draw_rect(Rect2(hub-Vector2(.5,.5),Vector2.ONE),Color("b14739",opacity))
		for x: float in [-21.,21.]:
			var pt := foot+Vector2(x,-21.5)
			var phase := posmod(roundi(time*5+x*4),9)
			view.draw_texture_rect(_hall_flag(phase),Rect2(pt-Vector2(3.5,0),Vector2(7,12)),false,Color(1,1,1,opacity))

func _red_lamp(phase: int) -> Texture2D:
	var key := "red-lamp%d" % phase
	if _tiles.has(key): return _tiles[key]
	var img := Image.create(16,22,false,Image.FORMAT_RGBA8)
	var x := 7+phase
	C._r(img,7,0,1,4,C.COAL)
	C._r(img,x-3,3,7,3,INK)
	C._r(img,x-2,4,5,1,C.SUN)
	C._oval(img,x,10,5,6,INK)
	C._oval(img,x,10,4,5,LACQUER)
	C._oval(img,x-1,9,3,4,C.RED)
	C._r(img,x-2,6,2,7,C.GOLD)
	for row: int in [7,10,13]:
		C._r(img,x-4,row,8,1,LACQUER)
		C._r(img,x-3,row,4,1,Color("dc4933"))
	C._r(img,x-2,7,1,4,C.SUN)
	C._r(img,x-3,15,7,2,INK)
	C._r(img,x-2,15,5,1,C.JUTE)
	C._r(img,x,17,1,2,C.COAL)
	C._r(img,x-1,18,3,1,C.SUN)
	C._r(img,x-1+phase,19,3,3,LACQUER)
	C._r(img,x-1+phase,19,1,2,C.RED)
	return _save(img,key)

func _windbell(phase: int) -> Texture2D:
	var key := "glass-%d" % phase
	if _tiles.has(key): return _tiles[key]
	var img := Image.create(12,20,false,Image.FORMAT_RGBA8)
	var d := phase-7 if phase>3 else phase
	var x := 5+roundi(float(d)*.36)
	C._r(img,5,0,1,4,INK)
	C._oval(img,x,6,4,4,INK)
	C._oval(img,x,6,3,3,C.SEA)
	C._oval(img,x-1,5,2,2,SEA_GLASS)
	C._r(img,x-2,5,1,2,LIME)
	C._r(img,x-4,8,9,2,INK)
	C._r(img,x-3,8,7,1,C.SUN)
	C._r(img,x,10,1,3,C.TIMBER)
	for y: int in range(7):
		var u := x+roundi(float(y)*d/6.)
		C._r(img,u-1,13+y,3,1,INK)
		C._r(img,u-1,13+y,2,1,C.RED if y in [0,4,5] else C.FOAM)
	return _save(img,key)

func _hall_flag(index: int) -> Texture2D:
	var key := "hall-%d" % index
	if _tiles.has(key): return _tiles[key]
	var img := Image.create(14,24,false,Image.FORMAT_RGBA8)
	for y: int in range(22):
		var x := 1+roundi(sin(TAU*index/9.-y*.19)*y/22.)
		C._r(img,x,y,12,1,INK)
		C._r(img,x+1,y,10,1,C.HARBOUR)
		C._r(img,x+2,y,2,1,C.SEA)
		if y in [3,18]: C._r(img,x+1,y,10,1,C.SUN)
		if y in [0,20]: C._r(img,x,y,12,1,C.PINE)
		if y in [6,7,8,9,10,11,12]:
			var dx := 3-absi(9-y)
			C._r(img,x+5-dx,y,2*dx+2,1,C.FOAM)
			if dx>1: C._r(img,x+7-dx,y,2*dx-2,1,C.SEA)
		if y == 15: C._r(img,x+3,y,6,1,C.SKY)
	return _save(img,key)
