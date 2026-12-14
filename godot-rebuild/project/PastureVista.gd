extends Control
## A picture on the facing page of the stock book. The landscape is drawn
## at native pixel size once on opening. The sitter is the live herd sprite.
const Frames = preload("res://HerdFrames.gd")
const W := 224
const H := 84
var _sheet: Image
var _painting: ImageTexture
var _sitter: Texture2D
var _flock: Array[Texture2D] = []
var _company: Array[int] = []
var _poses: Array[int] = []
var _portrait := Callable()
var _species := -1
var _seat := -1
var _here := ""
var _motion := -1
var _pasture := false
var _asleep := false
var _seconds := 0.
var _last := -1.
var _nuzzle := -1.
var _egg := false
var _happy := false
var _sky := 0
var _rain := false
var _season := 0
var _moss := ["31584b", "537648", "7ea552", "a7c25c", "d4d880"]
var _house := ["532f30", "8b4632", "b25a36", "da7742", "f2ab57"]
var _timber := ["453338","774937","b16e3b","dc9851","f8d788"]

func _r(x: int, y: int, w: int, h: int, ink: String) -> void:
	if w > 0 and h > 0: _sheet.fill_rect(Rect2i(x,y,w,h),Color(ink))

func _oval(x: int, y: int, rx: int, ry: int, ink: String) -> void:
	for dy: int in range(-ry,ry+1):
		var dx := roundi(rx*sqrt(1. - pow(float(dy) / (float(ry)+.2),2.)))
		_r(x-dx,y+dy,2*dx+1,1,ink)

func _vapor(x: int, y: int, white: String, low: String) -> void:
	_r(x,y,31,2,low)
	_r(x+3,y-2,25,3,white)
	_r(x+8,y-4,9,3,white)
	_r(x+10,y-6,6,3,white)
	_r(x+16,y-3,5,3,white)
	_r(x-3,y+3,9,1,low)
	_r(x+26,y+4,9,1,low)

func _horizon() -> void:
	var palettes := [
		["66b8c7","8bd1ce","b6dfc7","fee0a0","ffefbb","fff6ca","83ad98","66948a","488997","72bbb6"],
		["418fb3","60b7cf","82cfd5","b5e4d5","e2f2cd","fff9de","739d97","577b83","358093","52acab"],
		["575995","997196","d98071","f69c6e","ffc87c","fff5b3","a56468","725569","635573","ba7074"],
		["132743","1f385b","264369","31577a","527a8a","ffecaa","315065","233b56","244363","396481"],
		["465f77","598296","80a4a5","94b5af","afd0bf","cae0c6","527784","426570","395971","5c8994"]]
	var p: Array = palettes[4 if _rain else _sky]
	for i: int in 5: _r(0, i*6, W, 7, p[i])
	if _sky == 3:
		for n: int in 21:
			_r((n*61+21)%W, 2+(n*n*13)%20, 1,1,"ffd681")
		_oval(146,14,7,7,p[5])
		_oval(143,12,6,6,p[1])
	elif not _rain:
		var y: int = [22,12,27][_sky]
		_oval(144,y,9,9,p[4])
		_oval(144,y,7,7,p[5])
		_r(134,y+4,14,1,p[4])
	for xy: Vector2i in [Vector2i(64,14),Vector2i(100,22),Vector2i(163,10),Vector2i(13,14)]:
		_vapor(xy.x,xy.y,p[3 if _sky == 3 or _rain else 5],p[2 if _sky == 3 else 4])
	_r(0,29,W,22,p[8])
	_r(0,29,W,1,p[5])
	for i: int in 80:
		var x := (i*37+4)%W
		var y := 31+(i*i*13+i*3)%17
		_r(x,y,1+i%8,1,p[4 if abs(x-144)<9 and _sky != 1 else 9])
	for x: int in W:
		var dist := minf(1., absf(x-140.)/56.)
		var y := 34 - roundi((10. + 3.*sin(x*.13)+2.*sin(x*.21)) * dist)
		_r(x,y,1,35-y,p[6])
		y += 2 + roundi(2.*sin(x*.23))
		_r(x,y,1,37-y,p[7])
	# Lighthouse between the sitter and the windswept willow.
	const LIGHT := 159
	for i: int in 3:
		var dx := 4-i
		_r(LIGHT-dx,28-i*5,dx*2+1,6,"ffde9c" if i!=1 else "cc5937")
		_r(LIGHT-dx,28-i*5,2,6,"c79877" if i!=1 else "97413c")
	_r(LIGHT-6,17,13,2,"4e3c4c")
	_r(LIGHT-4,12,9,5,"543e45")
	_r(LIGHT-3,12,7,4,"ffc061")
	_r(LIGHT-1,12,4,3,"fff2b0")
	for i: int in 5: _r(LIGHT-5+i,11-i,11-i*2,1,"b74b37" if i<4 else "4c3947")
	_r(LIGHT,5,1,3,"553845")
	_r(LIGHT,5,6,2,"c7583d")
	for n: int in 3:
		var x := 117+n*5
		var y := 8+(n%2)*3-n
		_r(x,y,2,1,p[7])
		_r(x+2,y+1,1,1,p[7])
		_r(x+3,y,1,1,p[7])
	for x: int in W:
		var coast := 43 + roundi(3.5*sin(x*.048) - 3.*sin(x*.075))
		_r(x,coast,1,H-coast,_moss[2])
		_r(x,coast,1,2,_moss[4])
		_r(x,coast+2,1,3,_moss[3])
		_r(x,coast+6,1,1,_moss[1])
		_r(x,60+roundi(2.*sin(x*.08)),1,27,_moss[3])

func _barn() -> void:
	var w := _timber
	var h := _house
	_oval(38,52,39,5,_moss[1])
	_r(14,28,57,25,w[0])
	_r(46,30,24,21,h[1])
	for n: int in 6: _r(47+4*n,31,3,19,h[2])
	_r(15,30,30,22,h[3])
	for n: int in 7: _r(17+4*n,31,3,19,h[2+n%2])
	_r(46,31,2,21,w[0])
	for x: int in [15,43,68]:
		_r(x,31,2,21,w[4] if x<48 else w[3])
	for x: int in [49,59]:
		_r(x,36,8,8,w[0])
		_r(x+1,37,6,5,"674047" if _sky < 2 else "ffce66")
		_r(x+1,37,2,4,"365260" if _sky < 2 else "fff490")
		_r(x,43,8,1,w[3])
	# A gambrel roof with overlapping, sunlit shingles.
	for i: int in 19:
		var left := 30 - (i*5/4 if i<=8 else 10+(i-8)*3/4)
		var right := 60-left
		_r(right,13+i,26,1,w[0])
		_r(right+2,13+i,23,1,["9c4235","bb4e38","cd6440","d26440"][i%4])
		if i%3 == 2:
			for k: int in range(right+3+(i%2)*3,right+25,7): _r(k,13+i,3,1,"e88b48")
		_r(left,13+i,right-left+1,1,h[3])
		_r(left,13+i,2,1,h[0])
		_r(right-1,13+i,2,1,h[0])
		if i>2:
			_r(left+2,13+i,2,1,"fff0ae")
			_r(right-3,13+i,2,1,w[4])
	_r(29,12,28,2,w[0])
	_r(30,13,26,1,"ffbd65")
	if _season == 3:
		_r(29,11,28,2,"f3eee0")
		for i: int in 17:
			var x := 31 + (i*5/4 if i<=8 else 10+(i-8)*3/4)
			_r(x,13+i,23,1,"bed8d6")
			_r(x,13+i,19,1,"f1ecd8")
			if i%4==0: _r(x+5,13+i,4,1,"fffbed")
		_r(12,30,63,1,"efeee5")
	_r(11,31,64,2,w[0])
	_r(12,31,37,1,w[4])
	_r(26,21,10,9,w[4])
	_r(27,22,8,7,"593c40")
	_r(30,22,1,6,w[3])
	_r(25,28,12,1,w[4])
	_r(22,35,17,17,w[0])
	_r(21,34,19,2,w[4])
	_r(23,36,2,16,w[4])
	_r(36,36,2,16,w[4])
	_r(25,40,10,12,"3d3441" if _sky < 2 else "f3ac50")
	for n: int in 5: _r(25+n,39+n*2,1,2,w[2])
	_r(26,51,9,1,w[2])
	_r(46,7,1,6,w[0])
	_r(42,9,9,1,w[0])
	_r(44,5,5,4,w[0])
	_r(47,4,3,2,w[0])
	_r(49,5,2,1,"f1bd5b")
	_r(42,4,2,4,w[0])
	_r(60,47,12,6,w[1])
	_r(61,47,10,5,"e6a842")
	_r(65,47,1,5,w[1])
	_r(61,46,9,1,"ffe588")

func _fence() -> void:
	for row: int in [50,55]:
		_r(0,row,W,4,_timber[0])
		_r(0,row,W,2,_timber[3])
		_r(0,row,W,1,"fbf5e6" if _season == 3 else _timber[4])
	for x: int in range(6,W,18):
		_r(x,47,5,15,_timber[0])
		_r(x+1,46,3,15,_timber[0])
		_r(x+1,48,3,12,_timber[2])
		_r(x+1,48,1,12,_timber[4])
		_r(x+1,47,3,2,_timber[4])
		_r(x+3,53,1,1,_timber[0])
		_r(x-3,60,5,2,_moss[1])

func _willow() -> void:
	for i: int in 43:
		var x := 201 + roundi(sin(i*.13)*3.) - maxi(0,i-24)/3
		var thick := 2 + (43-i)/10
		_r(x-thick,61-i,thick*2+1,1,_timber[0])
		_r(x-thick+1,61-i,thick,1,_timber[1])
		if i<16: _r(x-thick+2,61-i,1,1,_timber[2])
		if i<20:
			_r(x-3-i,37-i,4,3,_timber[0])
			_r(x+i/2,41-i,3,3,_timber[0])
	for cluster: Vector3i in [Vector3i(219,29,13),Vector3i(188,25,9),Vector3i(199,20,14),Vector3i(180,19,8),Vector3i(218,13,13),Vector3i(205,8,15),Vector3i(193,10,9)]:
		var x := cluster.x
		var y := cluster.y
		var r := cluster.z
		_oval(x,y,r+1,r-2,_moss[0])
		_oval(x-1,y-2,r,r-3,_moss[1])
		_oval(x-4,y-4,r-3,r-5,_moss[2])
		for j: int in 18:
			var xx := x-4+j*7%(r*2)-r
			var yy := y-5+j*j%r-r/2
			_r(xx,yy,2+j%3,1,_moss[j%3+1])
			if j%3 == 1: _r(xx+1,yy-1,2,1,_moss[4])
		if _season == 0: _r(x-4,y-2,3,2,"ffdda0")
	for x: int in [184,188,220,224]:
		for i: int in 4: _r(x+i%2,31+i*2,1,2,_moss[1])

func _flowers() -> void:
	for n: int in 240:
		var x := posmod(hash(391+n),W)
		var y := 61+posmod(hash(1250+n),21)
		_r(x,y,n%4+1,1,_moss[2+n%3])
		if abs(x-112)<34 and y < 75: continue
		if n%2 == 0:
			_r(x,y,1,3,_moss[1])
			_r(x+n%3-1,y+1,1,2,_moss[1])
		if n%5==0 and _season!=3:
			_r(x-1,y-1,3,2,["ffcc49","ffc7a0","fdf6bd","f6f6df"][n%4])
			_r(x,y-2,1,2,"fff6ce")
	for x: int in range(0,W,3):
		var ht := int((x*19+x/5*2)%7)+2
		if x<42 or x>158: ht += 3
		_r(x,H-ht,3,ht,_moss[1])
		_r(x,H-ht,1,ht,_moss[0])
		_r(x+1,H-ht,1,ht/2,_moss[3])

func ink(state: Dictionary, farm: Dictionary) -> void:
	_season = posmod(int(state.get("day",0)),112)/28
	var minute := int(state.get("minute",520))
	_sky = 3 if minute<330 or minute>=1150 else (2 if minute>=980 else (1 if minute>=500 else 0))
	_rain = farm.get("rain") == true
	if _season == 1: _moss = ["245755","417c57","69a94e","9fc254","d6df74"]
	if _season == 2: _moss = ["643c3b","a35431","cf7839","e3aa4c","e8cf70"]
	if _season == 3: _moss = ["415671","608a97","8ebbc2","bed8d6","f7ecca"]
	_sheet = Image.create(W,H,false,Image.FORMAT_RGBA8)
	_horizon()
	_barn()
	_fence()
	_willow()
	_flowers()
	if _sky == 3 or _rain or _sky == 2:
		var tint := Color("304d70") if _rain else (Color("182549") if _sky == 3 else Color("bb574b"))
		for y: int in range(35,H):
			for x: int in W:
				var c := _sheet.get_pixel(x,y)
				if c.r>.9 and c.g>.67 and _sky==3 and y<52: continue
				_sheet.set_pixel(x,y,c.lerp(tint,.53 if _sky==3 else .24))
	if _rain:
		for n: int in 70:
			var x := (n*83+3)%W
			var y := (n*61+n*n)%H
			_r(x,y,1,2,"acd5c8")
			_r(x-1,y+2,1,2,"8fb7bf")
	_painting = ImageTexture.create_from_image(_sheet)
	_sheet = null
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func sit(sprite: Texture2D, egg: bool, happy: bool) -> void:
	_sitter = sprite
	_egg = egg
	_happy = happy
	queue_redraw()

func listen(row: Dictionary, portrait: Callable, minute: int) -> void:
	var spot := "%s_%s_%s" % [row.get("epoch",-1),row.get("area_id",-1),row.get("index",-1)]
	if _here!=spot: _nuzzle = -1.
	_here = spot
	_portrait = portrait
	_company.clear()
	_flock.clear()
	_poses.clear()
	_motion = -1
	_species = row.kind if not _egg and row.get("kind") is int else -1
	_seat = row.index if row.get("index") is int else 0
	_pasture = row.get("actual_scene")=="overworld"
	_asleep = not _pasture and minute>=1260
	_last = -1.
	_animate()

func nuzzle() -> void:
	if not _happy or _sitter==null or _species<0: return
	_nuzzle = _seconds
	_animate()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _portrait.is_valid() or not is_finite(delta) or delta<=0.: return
	_seconds+=delta
	if _seconds-_last>=.045: _animate()

func _animate() -> void:
	_last = _seconds
	if not _portrait.is_valid(): return
	if _species>=0 and _sitter:
		var pose := Frames.expression(_seconds-_nuzzle) if _nuzzle>=0. else -1
		if pose<0: pose=Frames.resting(_species,_seat,_seconds,_pasture,_asleep)
		if pose==_motion: return
		_motion = pose
		var tex: Texture2D = _portrait.call({"kind":_species,"portrait_pose":pose})
		if tex and tex!=_sitter:
			_sitter=tex
			queue_redraw()
	elif not _sitter:
		for i: int in _company.size():
			var kind := _company[i]
			var pose := Frames.resting(kind,i,_seconds,true,false)
			if pose==_poses[i]: continue
			_poses[i] = pose
			var tex: Texture2D = _portrait.call({"kind":kind,"portrait_pose":pose,"portrait_right":Frames.leans_right(kind,i)})
			if tex and tex!=_flock[i]:
				_flock[i]=tex
				queue_redraw()

func companions(kinds: Array, portrait: Callable) -> void:
	_portrait=portrait
	_flock.clear()
	_company.clear()
	_poses.clear()
	if not portrait.is_valid(): return
	for kind: Variant in kinds:
		if not kind is int or kind < 0 or kind > 9 or _flock.size() >= 16: continue
		var tex: Texture2D = portrait.call({"kind":kind})
		if tex:
			_flock.append(tex)
			_company.append(kind)
			_poses.append(-1)
	_animate()
	queue_redraw()

func _graze() -> void:
	var total := _flock.size()
	if total == 0: return
	var behind := total/2 if total > 7 else 0
	for i: int in total:
		var back := i < behind
		var index := i if back else i-behind
		var n := behind if back else total-behind
		var gap := minf(69.,398./float(n))
		var x := roundf(224+(index-(n-1)*.5)*gap + (-12 if back else 9))
		var y := roundf((126 if back else (155 if behind > 0 else 143)) + 2.*sin(i*2.43))
		var factor := 2. if total<=4 else 1.
		var dims := _flock[i].get_size()*factor
		draw_rect(Rect2(x-dims.x*.46,y-2,dims.x*.92,4),Color("284d36a0"))
		draw_texture_rect(_flock[i], Rect2(Vector2(roundf(x-dims.x*.5),y-dims.y),dims),false)

func _draw() -> void:
	if not _painting: return
	draw_texture_rect(_painting,Rect2(Vector2.ZERO,size),false)
	if not _sitter:
		_graze()
		return
	var raw := _sitter.get_size()
	var factor := clampf(floorf(minf(150./raw.x,118./raw.y)),1.,6.)
	var span := raw*factor
	var pos := Vector2(roundf(size.x*.5 - span.x*.5),146. - span.y)
	var shadow := Color("263f36b9")
	draw_rect(Rect2(224.-span.x*.4,140,roundf(span.x*.8),8),shadow)
	draw_rect(Rect2(224.-span.x*.3,148,roundf(span.x*.6),2),shadow)
	if _egg:
		for k: int in 8:
			draw_rect(Rect2(194+k*8,142-2*(k%3),10,5),Color("825032"))
			draw_rect(Rect2(194+k*8,140-2*(k%3),10,3),Color("ffce62"))
	draw_texture_rect(_sitter,Rect2(pos,span),false)
	if _happy:
		var y := maxf(72.,pos.y+6.)
		for i: int in 2:
			var tint := Color("813b38" if i==0 else "ff815c")
			draw_rect(Rect2(288+i*3,y+i*3,12-i*3,6),tint)
			draw_rect(Rect2(303,y+i*3,12-i*3,6),tint)
			for k: int in 5-i:
				draw_rect(Rect2(288+k*3+i*3,y+(k+2)*3,27-k*6-i*6,3),tint)
