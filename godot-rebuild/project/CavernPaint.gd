extends RefCounted
## Tidal grotto. The only area inside the 128x64 play floor here is paint:
## the ore, ladder, lift and inhabitants are still supplied by the Core.
const C := preload("res://CoastPaint.gd")
const JEWELS := [
	[Color("1e3e52"),Color("227380"),Color("38bda5"),Color("99ffdc"),Color("eaffdb")],
	[Color("303e73"),Color("426ca3"),Color("5eb9e4"),Color("bceeff"),Color("f6fbfc")],
	[Color("5b263e"),Color("aa3942"),Color("ec6a33"),Color("ffc35c"),Color("fff79c")],
	[Color("403060"),Color("704a99"),Color("a775d2"),Color("e3a9fc"),Color("fff1ed")]
]
const EARTH := [Color("887366"),Color("788992"),Color("815c56"),Color("ab785e")]
const INK := [Color("101127"),Color("101631"),Color("210e25"),Color("1c112a")]
const ROCK := [Color("444760"),Color("485879"),Color("68354c"),Color("614469")]
const EDGE := [Color("52748a"),Color("6c99bc"),Color("b85a44"),Color("ac7590")]
const WALL_STONES := [
	Vector3(58,147,14),Vector3(96,95,14),Vector3(215,76,12),
	Vector3(363,87,17),Vector3(442,169,24),Vector3(377,228,12),
	Vector3(155,228,14),Vector3(77,204,20),Vector3(257,67,13)
]

static func _cut(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var rect := Rect2i(x,y,w,h).intersection(Rect2i(0,0,512,296))
	if rect.has_area(): img.fill_rect(rect,c)

static func _seam(img: Image, x: int, y: int, size: int, angle: float, dye: Array) -> void:
	for j: int in range(size):
		var u := float(j)/size
		var px := x+roundi(size*angle*u)
		var half := maxi(1,roundi(size*.22*minf(1.,(1.-u)*3.6)))
		_cut(img,px-half-1,y-j,2*half+2,1,dye[0])
		_cut(img,px-half,y-j,2*half,1,dye[1])
		_cut(img,px-half,y-j,half,1,dye[2])
		_cut(img,px-half,y-j,1,1,dye[3])
		if j > size*.7:
			_cut(img,px-half+1,y-j,half,1,dye[3])
			_cut(img,px-half,y-j,1,1,dye[4])
		elif j%5 == 1: _cut(img,px+1,y-j,1,1,dye[2])

static func decorate(shell: Image, layer: int, floor_number: int) -> Image:
	var img := Image.create(512,296,false,Image.FORMAT_RGBA8)
	var key := floor_number+layer*91
	var noise := FastNoiseLite.new()
	noise.seed = key
	noise.frequency = .043
	noise.fractal_octaves = 3
	var floor_ink: Color = EARTH[layer]
	var cold: Color = INK[layer]
	var vein: Array = JEWELS[layer]
	var slate: Color = ROCK[layer]
	var mist: Color = EDGE[layer]
	img.fill(cold)
	# A continuous mineral face, cut towards the centre in four tiers.
	# This avoids mirroring the same freestanding ore sprite around the rim.
	for y: int in range(28,267):
		for x: int in range(16,496):
			var left := minf(x-128,383-x)
			var up := minf(y-96,223-y)
			var d := minf(left,up)
			var n := noise.get_noise_2d(x*.93,y*1.55)
			var fleck := noise.get_noise_2d(x*2.61,y*3.32)
			if d >= 0:
				var from_edge := 1.-smoothstep(-5,21,d+n*4.)
				var bright := clampf(.62+n*.38+fleck*.12,.0,1.)
				var shade := slate.lerp(floor_ink,roundf(bright*8.)/8.)
				if fleck > .46 and d < 24.: shade = shade.lerp(mist,.49)
				if n < -.28 and fleck < -.16: shade = shade.lerp(cold,.19)
				if n > .27: shade = shade.lerp(floor_ink.lightened(.32),.23)
				var base := shell.get_pixel(x-96,y-48)
				if base.a > .5:
					shade = shade.lerp(base,.18 if d>3 else .08)
				shade = shade.lerp(cold,from_edge*.73)
				img.set_pixel(x,y,shade)
				continue
			var ridge := d+n*13.+fleck*2.5
			var strata := fposmod(ridge,18.)
			var amount := .18+smoothstep(1.,17.,strata)*.74
			if strata > 15.: amount = .95
			if strata < 3.: amount = .22
			var lit := smoothstep(-78.,-4.,d)
			var stone := cold.lerp(slate,amount*lit)
			if strata > 15.5 and n > -.19: stone = stone.lerp(mist,lit*.66)
			if fleck < -.29: stone = stone.lerp(cold,.42)
			if fleck > .30 and n > .16: stone = stone.lerp(mist,lit*.39)
			if absf(n+.098)<.018 and fleck>.24:
				stone = stone.lerp(vein[2],lit*.47)
			img.set_pixel(x,y,stone)
	# Crevices, shale chips, little pools of mineral salt in the floor.
	for i: int in range(244):
		var k := C._hash(i,13,key)
		var x := 133+k%244
		var y := 103+(k>>10)%113
		var c := img.get_pixel(x,y)
		var w := k%5+1
		_cut(img,x,y,w,1,c.lerp(cold,.29))
		_cut(img,x,y+1,w,1,c.lerp(mist.lightened(.24),.41))
		if k%5 == 0:
			_cut(img,x+1,y-1,w-1,1,c.lerp(cold,.39))
			_cut(img,x+3,y-2,w-1,1,c.lerp(floor_ink.lightened(.41),.48))
	# Wet moss and sea glass cling to cap rock; keep them off the play floor.
	for i: int in range(57):
		var k := C._hash(i,key,484)
		var x := 86+k%345
		var y := 56+(k>>9)%23
		var len_y := 4+(k>>5)%14
		for j: int in range(len_y):
			var px := x+roundi(sin(j*.33+i)*1.41)
			var c: Color = vein[1] if j%5 == 1 else vein[0]
			_cut(img,px,y+j,1,1,c)
			if j%4 == 1: _cut(img,px-1,y+j,3,1,c)
		if k%4 == 0:
			_cut(img,x,y+len_y,2,2,vein[2])
			_cut(img,x,y+len_y,1,1,vein[4])
	for pos: Vector3 in WALL_STONES:
		var x := int(pos.x)
		var y := int(pos.y)
		var r := int(pos.z)
		# Mineral outcrops grow along a fractured ledge.
		var shelf := slate.lerp(cold,.62)
		C._oval(img,x,y+4,r,6,cold)
		for f: int in range(7):
			var dx := x-r+3+roundi(2.*f*(r-3)/6.)
			var dy := y+absi(3-f)+C._hash(x,f,2)%3
			var w := 3+C._hash(f,dx,2)%3
			C._oval(img,dx,dy,w,4,shelf)
			C._oval(img,dx,dy-2,w,2,slate)
			_cut(img,dx-w+1,dy-3,w+2,1,mist)
		_seam(img,x-4,y,r*2/3,-.58,vein)
		_seam(img,x+4,y,r-4,.47,vein)
		_seam(img,x,y,r,.065,vein)
		_seam(img,x+1,y+1,r/2,-.19,vein)
	# Recessed steps lie behind the real exit reticle.
	for i: int in range(6):
		var x := 234-i
		var y := 222+i*4
		var dark := Color("49344a").lerp(cold,i*.17)
		_cut(img,x-1,y,45+2*i,4,cold)
		_cut(img,x,y,44+2*i,3,dark)
		_cut(img,x,y,43+2*i,1,Color("d0925d").lerp(cold,i*.16))
		_cut(img,x+5+i*3,y+1,9,1,Color("946655").lerp(cold,i*.14))
	for x: int in [230,282]:
		_cut(img,x-3,216,7,13,cold)
		_cut(img,x-2,216,5,11,Color("804337"))
		_cut(img,x-2,216,2,9,Color("b06740"))
		_cut(img,x-3,218,7,2,Color("323044"))
		_cut(img,x-3,224,7,2,Color("323044"))
		_cut(img,x-4,210,9,7,cold)
		_cut(img,x-3,211,7,5,Color("df7237"))
		_cut(img,x-2,211,4,4,Color("ffdf8b"))
		_cut(img,x-4,208,9,2,Color("6c4260"))
		_cut(img,x-2,207,5,1,mist)
	return img

static func lintel(view: Node2D) -> void:
	var iron := Color("2c2939")
	var brass := Color("daad67")
	view.draw_rect(Rect2(19,14.5,123,4.5),iron)
	view.draw_rect(Rect2(19.5,15,122,3.5),Color("744135"))
	view.draw_rect(Rect2(19.5,15,122,1.5),Color("a5623f"))
	view.draw_rect(Rect2(19.5,15,122,.5),Color("d58b52"))
	for n: int in range(26):
		var j := C._hash(31,n,48)
		view.draw_rect(Rect2(20.+float(j%222)*.5,15.5+(j%5)*.5,1.0+j%6,.5),Color("875137") if j%2 == 0 else Color("542e31"))
	for x: float in [22.,36.,57.,80.,103.,124.,136.]:
		view.draw_rect(Rect2(x,14,2.5,5.5),iron)
		view.draw_rect(Rect2(x+.5,14,1,5.),Color("515064"))
		for y: float in [15.,17.5]:
			view.draw_rect(Rect2(x+.5,y,1,.5),brass)
	# Two short swags of old chain hang just clear of the play floor.
	for x: int in [36,103]:
		for n: int in range(20):
			var y := 18.+roundf(6.*sin(float(n)*PI/19.))*.5
			view.draw_rect(Rect2(x+1+n,y,1.5,1),iron)
			if n%2 == 1: view.draw_rect(Rect2(x+1+n,y,.5,.5),Color("aa7952"))

static func sheen(view: Node2D, layer: int, time: float) -> void:
	var vein: Array = JEWELS[layer]
	for pos: Vector3 in WALL_STONES:
		var p := Vector2(pos.x*.5-48.,pos.y*.5-24.-pos.z*.33)
		var pulse := .5+.5*sin(time*1.8+p.x)
		view._push_emissive(p,16.+pos.z*.24,vein[2],.30+pulse*.26)
		if pulse > .78:
			view.draw_rect(Rect2(p.snapped(Vector2(.5,.5)),Vector2(.5,1.5)),vein[4])
			view.draw_rect(Rect2((p+Vector2(-.5,.5)).snapped(Vector2(.5,.5)),Vector2(1.5,.5)),vein[3])
	for x: float in [67.,93.]:
		view._push_emissive(Vector2(x,83.),14.,Color("ffa443"),.47+sin(time*3.1+x)*.05)

static func pool(view: Node2D, p: Vector2, time: float) -> void:
	view._push_emissive(p,18.,Color("40d6dc"),.51)
	for i: int in range(24):
		var k := C._hash(i,2,51)
		var angle := TAU*i/24.
		var lip := (p+Vector2(cos(angle)*10.,sin(angle)*5.)).snapped(Vector2(.5,.5))
		var w := 1.+.5*(k%4)
		view.draw_rect(Rect2(lip-Vector2(1.,0.),Vector2(w+1.,1.)),Color("26314b"))
		view.draw_rect(Rect2(lip-Vector2(.5,.5),Vector2(w,1.)),Color("596579"))
		view.draw_rect(Rect2(lip-Vector2(.5,.5),Vector2(w*.5,.5)),Color("8cc5bd"))
	for i: int in range(4):
		var phase := fposmod(time*.52+i*.28,1.)
		var pos := p+Vector2(-4.+i*2.5,-2.+fmod(i*1.77,4.))
		var w := snappedf(1.+phase*3.,.5)
		view.draw_rect(Rect2((pos-Vector2(w*.5,0)).snapped(Vector2(.5,.5)),Vector2(w,.5)),Color(.69,1.,.93,1.-phase))
