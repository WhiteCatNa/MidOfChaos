extends RefCounted
## Hand-pixelled scenery. All contours are drawn in half-world units and
## authored relative to a visual footing. No sim clock, RNG or geometry edits.

const SUN := Color("ffe396")
const FOAM := Color("fff4cf")
const EAVES := Color("493543")
const CYPRESS := Color("23585a")
const SHADE := Color("326b5e")
const STEM := Color("4f8859")
const LEAF := Color("86af4d")
const TIP := Color("cbda67")
const COAL := Color("403142")
const BRICK := Color("b75438")
const RED := Color("e45e37")
const GOLD := Color("ffaa42")
const RIND := Color("f8b95f")
const IRIS := Color("5576b6")
const SKY := Color("85c9de")
const TIMBER := Color("925037")
const PINE := Color("c08146")
const JUTE := Color("ecbb77")
const SEA := Color("278687")
const HARBOUR := Color("265466")
const PETALS: Array[Color] = [FOAM, Color("ffbd91"), SUN, Color("c4e3e2"), Color("ffd0bd")]
const GRASS: Array = [
	[Color("558c5a"), Color("8db753"), Color("c5d765"), Color("e3e072")],
	[Color("397957"), Color("77a951"), Color("9ac453"), Color("c5da5a")],
	[Color("955f38"), Color("c58840"), Color("edb74b"), Color("ffcd65")],
	[Color("96aebe"), Color("bbd2d9"), Color("edf4f3"), Color("fcf8e7")],
]

var _cache: Dictionary = {}
var _season := -1
var _minute := 0.0
var _wet := false
var _night := 0.0
var _sun := 0.0
var _slant := 0.0
var _length := 0.0

static func _hash(x: int, y: int, seed_value: int) -> int:
	var bits := (x * 73856093 ^ y * 19349663 ^ seed_value * 83492791) & 0x7fffffff
	bits = ((bits ^ (bits >> 16)) * 0x45d9f3b) & 0x7fffffff
	return (bits ^ (bits >> 16)) & 0x7fffffff

static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w > 0 and h > 0: img.fill_rect(Rect2i(x, y, w, h), c)

static func _oval(img: Image, x: int, y: int, rx: int, ry: int, c: Color) -> void:
	for i: int in range(-ry, ry + 1):
		var dx := roundi(rx * sqrt(maxf(0.0, 1.0 - float(i * i) / ((ry + 0.2) * (ry + 0.2)))))
		_r(img, x - dx, y + i, 2 * dx + 1, 1, c)

static func _meadow(c: Color, season: int) -> bool:
	if season == 3: return c.b8 > 207 and c.g8 > 200 and c.r8 < 236
	if season == 2: return c.r8 >= 172 and c.r8 < 208 and c.b8 < 90 and c.g8 > 108
	return c.g8 - c.r8 > 23 and c.g8 - c.b8 > 29

static func finish_ground(img: Image, season: int, seed_value: int, land_y: float) -> void:
	# Deliberately use two scales. Scattered strokes merge into wind-swept
	# hummocks, with quiet gaps at crossings and on cultivated ground.
	var ramp: Array = GRASS[season]
	var top := maxi(8, int(land_y * 2))
	var span := img.get_height() - top - 10
	var width := img.get_width() - 24
	if span <= 0 or width <= 0: return
	for i: int in range(2300):
		var h := _hash(i, 23, seed_value)
		var x := 12 + h % width
		var y := top + 5 + (h >> 12) % span
		var base := img.get_pixel(x,y)
		if not _meadow(base, season): continue
		var broad := h % 7 == 0
		var bloom := h % 11 == 2
		var radius := 11 if broad else 6
		var petal: Color = PETALS[(h >> 6) % PETALS.size()]
		for tuft: int in range(14 if broad else 4):
			var mix := _hash(i, tuft, 843)
			var a := x + mix % (radius * 2) - radius
			var b := y + (mix >> 7) % 7 - 3 + (a - x) / 5
			if not _meadow(img.get_pixel(a, b), season): continue
			var height := 2 + mix % 3
			var length := 2 + (mix >> 10) % 5
			var under := base.lerp(ramp[0], 0.56 if broad else 0.35)
			_r(img,a - length / 2,b,length,1,under)
			var light := base.lerp(ramp[2],0.77 if broad else 0.57)
			_r(img,a,b-1,1,1,light)
			if mix % 4 == 0:
				_r(img,a+1,b-2,1,1,light)
				_r(img,a-2,b-1,1,1,ramp[1])
			if not bloom or mix % 4 != 1 or season == 3: continue
			_r(img,a,b-height,1,height,ramp[0])
			_r(img,a+1,b-2,1,1,ramp[2])
			_r(img,a-1,b-height,3,1,petal)
			_r(img,a,b-height-1,1,1,FOAM)
			_r(img,a,b-height,1,1,RIND)
	# Warm little splinters of reflected sky on patches of damp sand.
	for i: int in range(810):
		var h := _hash(i, 11, seed_value)
		var x := 12 + h % width
		var y := 85 + (h >> 12) % 274
		if y >= top - 25 or y >= img.get_height() - 8: continue
		var base := img.get_pixel(x,y)
		if base.b8 > base.r8: continue
		var length := 3 + h % 7
		_r(img,x - length,y,length,1,base.lerp(Color("a46658"),0.22))
		_r(img,x - length + 2,y+1,length-2,1,base.lerp(FOAM,0.34))
		if h % 3 != 0: continue
		_r(img,x-3,y+4,5,1,base.lerp(Color("b9785b"),0.30))
		_r(img,x+4,y-2,3,1,base.lerp(FOAM,0.50))

static func seawall(img: Image, cap_bottom: int, base: int, season: int) -> void:
	# The seawall cache is 4 px per world unit. Paint in pairs of pixels
	# to keep the chisel marks on the same grid as the foreground.
	var width := img.get_width()
	if cap_bottom<4 or width<48 or base<=cap_bottom+4 or base+2>=img.get_height(): return
	var frost := season==3
	var moss: Color = [Color("587446"),Color("4a7154"),Color("836743"),Color("a2bac3")][season]
	var tips: Color = [Color("99b457"),Color("94ab4e"),Color("c8a459"),Color("f0fbff")][season]
	for j: int in range(0,base-2,2):
		var row := j/10
		for i: int in range(2,width-6,2):
			var shade := img.get_pixel(i,j)
			if shade.a8<255 or shade.r8<90: continue
			var k := _hash(i/2,row,117)
			var fine := _hash(i/2,j/2,103)
			var sun := (k/71)%11
			if j<cap_bottom:
				if fine%18==1: _r(img,i,j,4,2,shade.lerp(FOAM,.43))
				elif k%13==2: _r(img,i,j,2,2,shade.lerp(TIMBER,.22))
				continue
			if fine%14==0:
				_r(img,i,j,2+2*(fine%3),2,shade.lerp(FOAM if sun>4 else EAVES,.27))
			elif k%12==2 and fine%3:
				_r(img,i,j,2,2,shade.lerp(HARBOUR,.17))
			if j>base-12: _r(img,i,j,2,2,shade.lerp(moss,.15 if fine%3 else .26))
	for i: int in range(10,width-28,32):
		var k := _hash(i,14,3)
		var x := i+2*(k%11)
		var y := cap_bottom+2+10*int((k/2)%maxi(1,(base-cap_bottom-2)/10))
		if x+10>=width or y+6>=base: continue
		# Striations along the bedding planes, and a broken face below.
		_r(img,x,y,8,2,Color("cccab2") if not frost else Color("dce6eb"))
		_r(img,x+4,y+2,4,2,Color("929c85"))
		if k%3==1:
			_r(img,x-4,y-2,10,2,moss)
			_r(img,x-2,y-4,4,2,tips)
			_r(img,x,y,4,2,moss)
			if k%2: _r(img,x+2,y+2,2,4,moss)
	# Iron rings are sparse, with a salt stain below each pin.
	for x: int in range(86,width-30,216):
		if base-cap_bottom<24: break
		var y := cap_bottom+6
		_r(img,x+2,y+8,8,8,moss)
		_r(img,x+4,y+12,4,6,Color("818977"))
		_r(img,x+2,y,8,4,EAVES)
		_r(img,x,y+2,4,8,COAL)
		_r(img,x+8,y+2,4,8,COAL)
		_r(img,x+2,y+8,8,4,COAL)
		_r(img,x+2,y,6,2,Color("e0b16e"))
		_r(img,x,y+2,2,4,JUTE)
		_r(img,x+2,y+8,4,2,Color("94704b"))
		_r(img,x+4,y+4,4,4,Color("7d8b82"))

func begin(s: Dictionary, season: int) -> void:
	if season != _season:
		_season = season
		_cache.clear()
	_minute = float(s.get("minute", 720.0))
	var weather := str(s.get("weather", "晴"))
	_wet = weather in ["雨","台风","暴雨","大风"]
	_night = maxf(smoothstep(1030, 1190, _minute), 1.0 - smoothstep(290, 390, _minute))
	var angle := clampf((_minute - 750) / 440.0, -1.0, 1.0)
	_slant = 0.23 - angle * 0.48
	_length = 0.14 + absf(angle) * 0.21
	_sun = (1.0 - _night) * (0.22 if _wet else (0.56 if weather == "阴" else 1.0))

func cast_shadows(view: Node2D, objects: Array, scene: String) -> void:
	# Project the actual alpha silhouette of each sprite onto the ground
	# around its sole, so canopy, chimney, eaves and mast have distinct shadows.
	var outside := scene in ["overworld", "desert"]
	var strength := 0.12 + _sun * 0.23 if outside else 0.22
	var slant := _slant if outside else 0.18
	var stretch := _length if outside else 0.16
	var shadow := Color(0.14,0.20,0.33,strength)
	for obj: Dictionary in objects:
		var rect: Rect2 = obj.rect
		if rect.size.y < 4.0 or obj.has("grounded"): continue
		var p: Vector2 = obj.feet
		var w := rect.size.x
		var h := rect.size.y
		var fade: float = obj.opacity
		var projected := Transform2D(Vector2.RIGHT, Vector2(-slant,-stretch), p)
		view.draw_set_transform_matrix(projected)
		shadow.a = strength * fade
		var target := Rect2(rect.position - p, rect.size)
		if obj.mirror: target.size.x = -w
		view.draw_texture_rect(obj.texture, target, false, shadow)
		view.draw_set_transform_matrix(Transform2D.IDENTITY)
		if (obj.has("garden") and h>=13.) or obj.has("orchard"):
			# Root shade must stay attached even at dawn, when the projected
			# crown is several paces away. The final ring reaches the trunk.
			var reach := clampf(w*.23,1.5,10.)
			for j: int in 3:
				var half := roundf((reach-j*reach*.18)*2.)*.5
				view.draw_rect(Rect2(p-Vector2(half,1.5-j*.5),Vector2(half*2.,3.-j*.5)),Color(.12,.19,.12,.13*fade))
		elif w > 27 and obj.occludes and not obj.has("garden"):
			for j: int in range(3):
				var pad := 1.0 + j * 1.5
				var core := Rect2(rect.position.x+pad,p.y-1.5,w-2.0*pad,3.5-j*0.5)
				view.draw_rect(core, Color(0.16,0.12,0.21,fade*0.13))
		elif h > 7 and w < 21:
			view.draw_rect(Rect2(p - Vector2(0.3*w,0.5),Vector2(0.6*w,1.5)), Color(0.15,0.11,0.18,fade*0.17))

# Foreground and background foliage use a shared ramp; the upper left mass
# is cut into little fans instead of uniformly speckling the whole crown.
const FOLIAGE := [
	["204b4a","2f6550","438354","65a548","93c04b","c1d959","efeb91"],
	["163f49","235d50","2c7957","459855","71bb4a","a5d75e","dee885"],
	["593c43","803d37","ac5231","d3722f","e99c37","f8c856","ffe093"],
	["354656","4c6674","7294a0","9cb8be","c5d9d8","d9efed","fff8e4"],
]
const CHERRY := ["653e4b","904654","be5869","df7977","f59d8e","ffc2a1","ffe6bc"]
const MAPLE := ["582e3e","7c3736","a73e31","d34a27","ea7738","f7a849","ffc561"]
const OCHRE := ["47323d","633936","985535","bf7b32","d99426","f4c746","ffee86"]
const SPRAY := ["24414c","295863","376e75","568d89","7cab83","bad071","f6e795"]

func _ramp(variant: int) -> Array[Color]:
	var colors: Array[Color] = []
	var scheme: Array = FOLIAGE[_season]
	if variant == 1 and _season == 0: scheme = CHERRY
	elif variant == 2 and _season < 2: scheme = SPRAY
	elif variant == 1 and _season == 2: scheme = MAPLE
	elif variant == 2 and _season == 2: scheme = OCHRE
	for c: String in scheme: colors.append(Color(c))
	return colors

func _fan(img: Image, x: int, y: int, rx: int, ry: int, c: Array[Color], seed_value: int, value: int) -> void:
	_oval(img,x,y,rx,ry,c[0])
	_oval(img,x,y-1,rx-1,ry-1,c[1+value])
	_oval(img,x-1,y-ry/3,rx-2,maxi(2,ry*2/3),c[2+value])
	_oval(img,x-2,y-ry/2,rx*2/3,maxi(1,ry/3),c[3+value])
	for tuft: int in range(rx*2):
		var h := _hash(x+tuft,y,seed_value)
		var dx := h % (rx*2-1) - rx + 1
		var reach := roundi(ry * sqrt(maxf(0.0,1.0 - float(dx * dx) / (rx * rx))))
		var dy := (h >> 9) % maxi(2, 2*reach) - reach
		var slope := float(dx+dy*2)/maxi(1,ry*2)
		var shade := clampi(2+value-roundi(slope*1.8),1,5)
		var leaf := 2 + (h >> 3) % 3
		_r(img,x+dx-1,y+dy,leaf,2,c[shade])
		_r(img,x+dx-1,y+dy-1,leaf-1,1,c[shade+1])
		if h % 3 == 0: _r(img,x+dx+2,y+dy-2,2,1,c[shade+1])

func _tree(variant: int, seed_value: int) -> Texture2D:
	var key := "tree-%d-%d" % [variant,seed_value]
	if _cache.has(key): return _cache[key]
	var img := Image.create(90,93,false,Image.FORMAT_RGBA8)
	var ramp := _ramp(variant)
	# A trunk with two buttress roots and a bend from the sea breeze.
	for y: int in range(38,92):
		var d := y-38
		var shift := roundi(4.0*sin(d*0.112) + 5.0 - d*0.085)
		var x := 43 + shift
		var spread := 4 + maxi(0,(d-42)/2)
		_r(img,x-spread,y,2*spread+3,1,COAL)
		_r(img,x-spread+1,y,spread*2,1,Color("704039"))
		_r(img,x-spread+1,y,spread,1,TIMBER)
		_r(img,x-spread+2,y,1,1,PINE)
		if d%12 < 8: _r(img,x+1,y,1,1,STROKE_BARK)
	for side: int in [-1,1]:
		for i: int in range(30):
			var x := 43+side*i
			var y := 74-roundi(i*0.66+i*i*0.019)
			_r(img,x,y-3,2,maxi(3,8-i/6),COAL)
			_r(img,x,y-3,2,maxi(1,5-i/6),TIMBER)
			if i%7<4: _r(img,x,y-3,2,1,PINE)
		for i: int in range(14):
			_r(img,42+i*side,83+i/2,2,9-i/2,STROKE_BARK)
			_r(img,42+i*side,83+i/2,2,1,PINE)
	# Interlocking, asymmetric leaf masses share a single broken contour.
	# Vary the contour at two scales while preserving sun-facing leaf planes.
	var noise := FastNoiseLite.new()
	noise.seed = 812 + seed_value * 7
	noise.frequency = 0.115
	noise.fractal_octaves = 3
	var mask := PackedByteArray()
	mask.resize(90*76)
	var lean := float(seed_value-2)*3.3
	var masses := [Vector4(44+lean,24,21,18),Vector4(29,35,19,17),
		Vector4(59,36,19,17),Vector4(19,50,16,12),
		Vector4(41,47,24,20),Vector4(63,54,17,11)]
	# A sheltered pear-shaped crown, a spreading blossom canopy and
	# a sea-leaning one. Preserve the registered trunk and rooting point.
	if variant==1:
		masses=[Vector4(46+lean,25,19,15),Vector4(29,36,18,15),
			Vector4(61,37,20,15),Vector4(21,47,17,15),
			Vector4(45,52,19,16),Vector4(68,50,17,12)]
	elif seed_value%2==0:
		masses=[Vector4(46+lean,20,16,16),Vector4(32,30,15,16),
			Vector4(58,34,16,16),Vector4(26,48,16,15),
			Vector4(45,53,21,16),Vector4(61,49,14,16)]
	else:
		masses=[Vector4(34+lean,26,18,17),Vector4(24,39,19,13),
			Vector4(55,31,15,14),Vector4(22,53,17,12),
			Vector4(44,50,23,17),Vector4(65,46,17,13)]
	for y: int in range(3,73):
		for x: int in range(2,88):
			var d := -99.0
			for mass: Vector4 in masses:
				var dx := (x-mass.x)/mass.z
				var dy := (y-mass.y)/mass.w
				d = maxf(d,1.0 - dx*dx - dy*dy)
			var n := noise.get_noise_2d(x,y*1.24)
			var fine := noise.get_noise_2d(x*2.3+196,y*3.2)
			if d + 0.54*n + 0.36*fine < 0.03: continue
			var light := 3.4-(x-39)*0.026-(y-33)*0.066+n*2.45+fine*1.12
			var shade := clampi(roundi(light),1,5)
			if d < 0.19 and y > 39: shade = mini(2,shade)
			mask[y*90+x] = shade
	for y: int in range(2,74):
		for x: int in range(1,89):
			var k := y*90+x
			var tint := int(mask[k])
			if tint == 0:
				if mask[k-90] or mask[k-1] or mask[k+1]:
					img.set_pixel(x,y,ramp[0])
				continue
			if mask[k-90] == 0 and y < 44: tint = mini(6,tint+1)
			elif mask[k+90] == 0: tint = maxi(0,tint-2)
			img.set_pixel(x,y,ramp[tint])
	for i: int in range(322):
		var h := _hash(i,51,seed_value)
		var xx := 6 + h%77
		var yy := 8 + (h>>10)%58
		var level := mask[yy*90+xx]
		if level < 1: continue
		var sh := mini(6,level+(1 if h%4 else 2))
		_r(img,xx,yy,2+h%3,1,ramp[level-1])
		_r(img,xx-1,yy-1,2+h%2,1,ramp[sh])
		if h%5 == 0: _r(img,xx+1,yy-2,2,1,ramp[sh])
		if h%7 == 0: img.set_pixel(xx-2,yy,ramp[level])
	for i: int in range(14):
		var h := _hash(i,51,seed_value)
		var xx := 20 + h%49
		var yy := 67 + (h>>7)%24
		_r(img,xx,yy,2,1,ramp[4])
	# Ground cover at the base keeps the roots attached to the lawn.
	var ground := _ramp(0)
	for i: int in range(25):
		var h := _hash(i,712,seed_value)
		var xx := 25+h%40
		var yy := 87+(h>>7)%5
		_r(img,xx,yy,3,1,ground[1])
		_r(img,xx+1,yy-2,1,2,ground[4])
		_r(img,xx-1,yy-1,1,1,ground[3])
	var occupied := img.get_used_rect()
	var tex := ImageTexture.create_from_image(img.get_region(Rect2i(0,0,img.get_width(),occupied.end.y)))
	_cache[key] = tex
	return tex

const STROKE_BARK := Color("542f31")
func _sprig(img: Image, x: int, y: int, height: int, c: Array[Color], petal: Color) -> void:
	_r(img,x,y-height,1,height,c[1])
	_r(img,x+1,y-height+2,1,height-2,c[3])
	for j: int in range(2, height-1, 3):
		var side := 1 if j%2 else -1
		_r(img,x+side-1,y-j,3,1,c[4])
		_r(img,x+side*2-1,y-j-1,2,1,c[5])
	_r(img,x-2,y-height,5,2,petal.darkened(0.17))
	_r(img,x-1,y-height-2,3,5,petal)
	_r(img,x-2,y-height,4,1,petal)
	_r(img,x,y-height,1,1,SUN)
	_r(img,x-1,y-height-1,1,1,FOAM)

func _hedge(variant: int, seed_value: int) -> Texture2D:
	var key := "bed-%d-%d" % [variant,seed_value]
	if _cache.has(key): return _cache[key]
	var img := Image.create(52,27,false,Image.FORMAT_RGBA8)
	var c := _ramp(0)
	for i: int in [1,4,0,3,2]:
		var h := _hash(i,37,seed_value)
		_fan(img,9+8*i,19-h%4,7+h%2,5+h%3,c,h, i%2)
	for i: int in range(12):
		var h := _hash(i,85,seed_value)
		var x := 6+h%40
		var y := 21+(h>>8)%5
		var hot := [Color("ff994e"),Color("fff3c3"),Color("f97761"),Color("ffe778")]
		var cool := [Color("7693e5"),Color("e5daef"),Color("87cced"),Color("ab98d4")]
		var petal: Color = (hot if variant == 1 else cool)[(h>>12)%4]
		if _season < 2 and variant > 0:
			_sprig(img,x,y,6+(h>>3)%9,c,petal)
		else:
			_r(img,x,y-4,3,2,c[3])
			_r(img,x,y-5,2,1,c[5])
	var occupied := img.get_used_rect()
	var tex := ImageTexture.create_from_image(img.get_region(Rect2i(0,0,img.get_width(),occupied.end.y)))
	_cache[key] = tex
	return tex

func _jar(variant: int) -> Texture2D:
	var key := "jar-%d" % variant
	if _cache.has(key): return _cache[key]
	var img := Image.create(24,32,false,Image.FORMAT_RGBA8)
	_r(img,5,18,14,11,COAL)
	_r(img,6,28,12,3,COAL)
	_r(img,6,19,12,8,BRICK)
	_r(img,7,26,10,3,TIMBER)
	_r(img,4,16,16,5,COAL)
	_r(img,5,17,14,2,PINE)
	_r(img,7,17,5,1,FOAM)
	_r(img,7,21,2,5,RIND)
	_r(img,9,21,7,1,RED)
	_r(img,6,24,12,1,FOAM)
	_r(img,14,21,4,5,Color("813731"))
	_r(img,14,24,4,1,JUTE)
	var c := _ramp(0)
	_fan(img,12,14,9,5,c,127,0)
	if _season != 3:
		for i: int in range(4):
			_sprig(img,5+i*4,16-i%2,7+(i*4+variant)%6,c,[FOAM,Color("ff7b62"),SUN,FOAM][(i+variant)%4])
	var occupied := img.get_used_rect()
	var tex := ImageTexture.create_from_image(img.get_region(Rect2i(0,0,img.get_width(),occupied.end.y)))
	_cache[key] = tex
	return tex

func _place_item(view: Node2D, tex: Texture2D, foot: Vector2, scale: float, occludes: bool) -> void:
	var before: int = view._objects.size()
	view._add_object(tex,foot,tex.get_width()*scale,tex.get_height()*scale,0.5,occludes,false,1.,Color.WHITE,0.,view.Contact.ROOTS if occludes else view.Contact.NORMAL)
	if view._objects.size() <= before: return
	var item: Dictionary = view._objects[before]
	item.garden = true

# Preserve the moving silhouette of a tree above the traveller. A single
# indexed draw fades a small ellipse around each occluded character.
const SIGHT_GRID := 12
var _faces := PackedVector2Array()
var _uv := PackedVector2Array()
var _verts := PackedVector2Array()
var _shades := PackedColorArray()
var _indices := PackedInt32Array()
var _holes := PackedVector2Array()
var _amounts := PackedFloat32Array()

func _init_sight_grid() -> void:
	var pitch := SIGHT_GRID+1
	for j: int in range(pitch):
		for i: int in range(pitch):
			_uv.append(Vector2(i,j)/SIGHT_GRID)
			if i==0 or j==0: continue
			var t := j*pitch+i
			_indices.append_array(PackedInt32Array([t-pitch-1,t-pitch,t,t-pitch-1,t,t-1]))
	_verts.resize(_uv.size())
	_shades.resize(_uv.size())

func paint_canopy(view: Node2D, tex: Texture2D, rect: Rect2, tint: Color, player: Vector2, foot: Vector2, foliage := true) -> void:
	_holes.clear()
	_amounts.clear()
	var region := rect.grow(18.)
	var face := player-Vector2(0,7)
	# Fade in over the first few steps behind the actual depth plane.
	# Merely crossing a trunk or a doorstep leaves the rest of it intact.
	if player.y<foot.y and region.has_point(face):
		_holes.append(face)
		_amounts.append(.82*smoothstep(0.,5.5,foot.y-player.y))
	for at: Vector2 in _faces:
		var depth := foot.y-at.y-7.
		if depth<=0. or not region.has_point(at): continue
		# Neighbours far down the street may pass behind a house naturally.
		# Only reveal a nearby conversation through the eaves, never a
		# procession of transparent circles in the ground-floor wall.
		var close := 1.-smoothstep(15.,31.,at.distance_to(face))
		var strength := (.30+.43*close)*smoothstep(0.,6.,depth) if foliage else .76*close*smoothstep(10.,17.,depth)
		if strength<.002: continue
		_holes.append(at)
		_amounts.append(strength)
	# Changing a scaled canopy from a rectangle to a triangle grid can
	# change the nearest texel along an entire row or column. Keep the
	# sampling grid identical on both sides of the first occlusion.
	if _indices.is_empty(): _init_sight_grid()
	for i: int in range(_uv.size()):
		var point := rect.position+_uv[i]*rect.size
		var opacity := 1.
		for j: int in range(_holes.size()):
			var distance := ((point-_holes[j])*Vector2(1.,.76)).length()
			if distance<12.:
				opacity=minf(opacity,1.-_amounts[j]*(1.-smoothstep(4.5,12.,distance)))
		_verts[i]=point
		_shades[i]=Color(tint,tint.a*opacity)
	RenderingServer.canvas_item_add_triangle_array(view.get_canvas_item(),_indices,_verts,_shades,_uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

func _limb(img: Image, a: Vector2, b: Vector2, width: int, tilt: float) -> void:
	var n := ceili(a.distance_to(b)*1.25)
	for layer: int in range(4):
		for i: int in range(n+1):
			var t := float(i)/n
			var p := Vector2i((a.lerp(b,t)+Vector2(tilt,2.)*sin(t*PI)).round())
			var wr := maxi(1,roundi(width*(1.-.68*t)))
			match layer:
				0: _r(img,p.x-wr,p.y-wr,wr*2+1,wr*2+1,STROKE_BARK)
				1: _r(img,p.x-wr+1,p.y-wr+1,wr*2-1,wr*2-1,Color("743c30"))
				2: _r(img,p.x-wr+1,p.y-wr+1,wr,wr,TIMBER)
				3:
					if i%13<10: _r(img,p.x-wr+1,p.y-wr+1,1,wr,PINE)
					if i%9<5 and wr>=3: _r(img,p.x+1,p.y,1,wr-1,STROKE_BARK)

func _pine(code: int) -> Texture2D:
	var key := "pine-%d" % code
	if _cache.has(key): return _cache[key]
	var img := Image.create(96,84,false,Image.FORMAT_RGBA8)
	var colors: Array[Color] = []
	var c: Array = [["143c49","235350","2c7360","448b56","7eae51","adce68","dbe884"],
		["133a4b","20524d","27695c","398959","63ab57","94c95a","d2e27e"],
		["223b45","2b524c","41694b","71833b","94973c","ccbb52","f5d888"],
		["223e4e","285761","377477","7ca8ad","b9d1d8","d5e9ed","fff8e8"]][_season]
	for color: String in c: colors.append(Color(color))
	_limb(img,Vector2(48,77),Vector2(42,40),5,-2.-code)
	_limb(img,Vector2(42,40),Vector2(57+code,14),4,-1.)
	for row: Array in [[40,62,19,43,3],[40,62,72,47,4],[42,49,36,28,3],[46,43,74,31,3],[42,53,48,38,2]]:
		_limb(img,Vector2(row[0],row[1]),Vector2(row[2],row[3]),row[4],-1.)
	for side: int in [-1,1]:
		_limb(img,Vector2(47,76),Vector2(47+side*14,81),3,1.)
	# Tiers of needles flattened by the wind, supported by a crooked trunk.
	for row: Array in [[24,43,18,9],[33,37,15,9],[63,52,18,9],[76,46,14,7],[49,45,16,10],
				[69,31,18,9],[32,29,15,8],[43,23,14,11],[61,18,17,10],[50,14,12,9]]:
		var bend := roundi((1.-float(row[1])/54.)*[-10.,-4.,2.,6.,11.][code])
		var s := _hash(code,row[0],row[1])
		var rx := int(row[2])+(s%5)-2
		var ry := int(row[3])+((s/7)%3)-1
		var x := clampi(int(row[0])+bend+(s%7)-3,rx+5,90-rx)
		var y := maxi(ry+6,int(row[1])+(s/19)%9-4)
		if code==3 and row[0]==63 or code==0 and row[0]==49: continue
		var seed_value := _hash(x,code,53)
		_fan(img,x,y,rx,ry,colors,seed_value,1 if y<32 else 0)
		for i: int in range(4):
			var k := _hash(i,x+code,y)
			var xx := x+(i-2)*rx/3
			var yy := y-ry/2+k%5-2
			_fan(img,xx,yy,rx/3+2,ry/2,colors,k,2 if i<2 and y<40 else 1)
			for j: int in range(8):
				var dx := xx-7+_hash(k,j,y)%15
				_r(img,dx,yy+ry/3,2,1+k%3,colors[1])
				_r(img,dx-2,yy+ry/3-1,2,1,colors[3])
			if _season==3: _oval(img,xx-1,yy-ry/2,rx/4,1,colors[6])
	var ground := _ramp(0)
	for i: int in range(26):
		var h := _hash(i,33,code)
		var x := 32+h%34
		var y := 80+(h>>6)%3
		_r(img,x,y,3,1,ground[1])
		_r(img,x+1,y-2,1,2,ground[3])
		_r(img,x+2,y-2,1,1,ground[5])
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# The tree above the old lake is a pollarded willow. Leaf pennants hang
# from the outer forks, with windows of sky and a visible crook below.
func _willow() -> Texture2D:
	if _cache.has("willow"): return _cache.willow
	var img:=Image.create(84,84,false,Image.FORMAT_RGBA8)
	var tones:=_ramp(0 if _season!=2 else 2)
	var base:=_ramp(0)
	_limb(img,Vector2(42,78),Vector2(34,44),6,2.)
	_limb(img,Vector2(37,59),Vector2(23,28),4,-4.)
	_limb(img,Vector2(37,60),Vector2(60,27),5,7.)
	_limb(img,Vector2(48,50),Vector2(68,36),3,0.)
	_limb(img,Vector2(36,49),Vector2(39,18),4,-5.)
	for i: int in range(4):
		_limb(img,Vector2(41,75),Vector2(26+10*i,80),3,1.)
	_r(img,35,77,16,5,STROKE_BARK)
	_r(img,36,77,5,4,TIMBER)
	_r(img,38,76,2,4,PINE)
	for layer: Array in [[55,31,17,9],[25,31,18,12],[37,20,18,15],
			[53,20,14,11],[19,38,14,12],[61,35,16,11],[39,32,14,12]]:
		var n:=_hash(layer[0],layer[1],17)
		var cx: int=layer[0]
		var cy: int=layer[1]
		var rx: int=layer[2]
		var ry: int=layer[3]
		var lit:=2 if cy<28 else 1
		_fan(img,cx,cy,rx,ry,tones,n,lit)
		for j: int in range(-rx+1,rx,2):
			var salt:=_hash(j,cx,cy)
			var x:=cx+j
			var y:=cy-roundi(sqrt(maxf(0.,1.-float(j*j)/(rx*rx)))*ry)
			var reach:=mini(71-y,ry+salt%12+5)
			if (x<23 or x>60) and cy>28: reach+=7
			if _season==3: reach-=5
			var peak:=clampi(lit+3-j/7,3,5)
			for k: int in reach:
				var u:=x+roundi(sin(k*.13+cx*.3)*1.3)
				var tint:=clampi(peak-k*4/reach+int(k%6<3)+int(salt%3)-1,0,6)
				_r(img,u,y+k,2,1,tones[maxi(0,tint-1)])
				if k%5<4:
					_r(img,u,y+k,1,1,tones[tint])
				if k%6==salt%6:
					_r(img,u-1,y+k,2,2,tones[mini(6,tint+1)])
			_r(img,x-1,y,3,1,tones[peak])
			if j%3==0: _r(img,x,y-1,2,1,tones[mini(peak+1,6)])
	for j: int in 27:
		var n:=_hash(j,49,32)
		var x:=23+n%39
		var y:=79+(n/58)%5
		_r(img,x,y,3,1,base[0])
		_r(img,x+1,y-2,1,2,base[3])
		_r(img,x,y-2,1,1,base[5])
	_cache.willow=ImageTexture.create_from_image(img)
	return _cache.willow

func coastal_tree(view: Node2D, point: Vector2, height: float, variant: int) -> void:
	var salt := _hash(roundi(point.x),roundi(point.y),21)
	var tex: Texture2D
	match variant:
		5: tex=_willow()
		4: tex=_pine((roundi(point.x)/7+roundi(point.y)/13)%5)
		_: tex=_tree(2 if salt%3==0 else 0,salt%5)
	# Trees that only decorate a verge must not advertise a fruit pickup.
	_place_item(view,tex,point,height/tex.get_height(),true)

func village(view: Node2D, bounds: Rect2) -> void:
	_faces.clear()
	for npc: Variant in view._state.get("npcs",[]):
		var npc_pos: Variant = view._valid_npc_feet(npc,"overworld")
		if npc_pos is Vector2 and bounds.grow(32).has_point(npc_pos):
			var pose: Dictionary = view._npc_motion.get(int(npc.get("id",-1)),{})
			var p: Vector2 = view._village_foot(pose) if pose.has("at") else npc_pos
			_faces.append(p.snapped(Vector2(.5,.5))-Vector2(0,7))
	# Backdrops stay on the land side, behind existing houses. Small planted
	# borders frame their footprints, leaving doors and interaction zones clear.
	var home := Vector2(view._place("home",Vector2(60,235)))
	if home != Vector2(60,235): return
	for row: Array in [
		[5,221,2,1.06],[18,227,0,0.71],[55,219,1,0.88],[183,222,0,0.81],[206,216,2,0.64],
		[240,263,1,0.79],[300,215,2,0.64],[381,213,0,0.74],[417,217,2,0.73],[476,213,2,0.79],
		[531,223,0,0.72],[600,218,2,0.85],[631,235,0,0.97],[630,343,2,1.04],[253,352,0,0.56],
		[180,357,1,0.44],[10,342,2,0.85],[338,349,1,0.59],[348,282,0,0.72],
		[570,336,1,0.64],
	]:
		var point := Vector2(row[0],row[1])
		if not bounds.has_point(point): continue
		_place_item(view,_tree(row[2],row[0]%5),point,0.5*row[3],true)
	for row: Array in [
		[10,249,2],[30,228,0],[37,222,1],[43,236,2],[77,236,1],
		[87,224,0],[169,235,0],[181,241,1],[210,274,2],[231,292,0],
		[266,296,2],[274,249,1],[290,226,0],[305,224,2],[343,224,1],
		[378,236,0],[420,234,1],[432,235,0],[458,235,1],[502,233,2],
		[494,284,1],[558,232,0],[575,240,0],[622,327,2],[113,320,0],
		[28,335,1],[29,353,2],[116,350,0],[304,325,1],[360,335,2],
		[386,303,0],[12,273,0],[193,271,1],[204,351,1],[374,273,2],
		[425,320,1],[536,309,1],[517,246,2],[340,260,0],[616,299,1],
		[582,337,0],
	]:
		var point := Vector2(row[0],row[1])
		if not bounds.has_point(point): continue
		_place_item(view,_hedge(row[2],row[0]%6),point,0.32+(row[0]%4)*0.03,false)
	for row: Array in [
		[51,236],[69,236],[190,241],[218,241],[262,296],
		[304,223],[338,224],[386,235],[417,235],[496,234],
		[101,287],[491,284],[324,311],[409,339],[430,337],
		[587,243],
	]:
		var point := Vector2(row[0],row[1])
		if bounds.has_point(point):
			_place_item(view,_jar(row[0]%3),point,0.32,false)
