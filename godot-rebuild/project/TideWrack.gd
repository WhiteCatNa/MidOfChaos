extends "res://VillageKit.gd"
## The high wrack line is mostly empty sand. Plant tips, shell hinges and
## broken pebbles lie flat. Only loose salvage has a dark contour and a glint.
const LICHEN := Color("5d7c3e")
const TAUPE := Color("8a8170")
const DRY := Color("d9c69e")
const WASH := Color("c5b189")
# HarborGoods assigns separate inventory art to driftwood and the
# injured gull. Keep both versions on the sand-sized drawing and cache.
const BEACH_SHAPES := {7023:4, 7032:52}
const PICKUPS := [3,4,6,7,44,45,46,49,52]
var _images := {}

func _store(key: int) -> Texture2D:
	var tex := ImageTexture.create_from_image(img)
	_images[key] = tex
	return tex

# Draw in two or three loose groups with a strip of bare sand between.
# Shadows are built into the contact edge, so no projected block floats
# beneath tiny fragments of shell. These never enter the pick/depth list.
func line_remnant(code: int) -> Texture2D:
	var k := posmod(code,12)
	if _images.has(k): return _images[k]
	canvas(42,16,k)
	for i: int in range(23):
		var n := C._hash(i,k,293)
		var x := 2+n%37
		var y := 7+(n/43)%5-roundi(2*sin(x*.16+k))
		if i%4==1:
			r(x,y,2,1,SILL)
			dot(x,y-1,SAND if i%3 else LIGHT)
		else:
			r(x,y,1+n%2,1,[WASH,LIGHT,STUCCO,TAN][i%4])
	match k%4:
		0:
			# A loose ribbon of sea lettuce, shrunk at the sunward edge.
			var x := 8+k
			for j: int in 14:
				var y := 8+roundi(sin(j*.57)*1.4)-j/6
				r(x+j,y,1,2,TAUPE)
				dot(x+j,y,LICHEN if j%5<3 else SILL)
				if j in [1,2,8,9,10]: dot(x+j,y-1,Color("a2ce49"))
			_valve(27+k/2,11,k)
			_chip(7,8,1)
		1:
			_valve(10+k,7,k)
			_valve(24+k/2,10,k+1)
			_chip(18+k,9,0)
			_chip(34,8,1)
		2:
			# A fan of drift needles and a twist of reed.
			var x := 11+k/2
			line(x,10,x+14,7,TAUPE)
			line(x+2,9,x+15,6,LIGHT)
			line(x+6,8,x+9,5,TAN)
			line(x-1,11,x+4,10,STUCCO)
			_chip(x+14,9,1)
			_chip(x-2,8,2)
		3:
			_chip(11,9,1)
			_chip(14,10,2)
			_chip(20+k,6,0)
			_valve(8+k,7,k)
			line(21,10,27,8,SILL)
			r(24,8,5,1,DRY)
	return _store(k)

func _chip(x: int, y: int, value: int) -> void:
	r(x-1,y,4,1,TAN)
	r(x-1,y-1,3,1,[GREY,TAUPE,SILL][value])
	r(x-1,y-2,2,1,[SILL,DRY,IVORY][value])
	dot(x,y-2,SAND)

func _valve(x: int, y: int, code: int) -> void:
	r(x-2,y,6,1,TAN)
	r(x-2,y-1,5,1,OAK)
	r(x-3,y-2,6,1,BLUSH if code%2 else SHELL)
	r(x-2,y-3,4,1,IVORY)
	r(x-1,y-1,2,1,STUCCO)
	dot(x+1,y-2,LIGHT)
	dot(x-1,y-3,WHITE)

# The bridge sends the inventory icon code here, not the raw item id.
func salvage(icon: int, variant: int) -> Texture2D:
	icon=BEACH_SHAPES.get(icon,icon)
	if icon not in PICKUPS: return null
	variant=posmod(variant,4)
	var key := 100+icon*4+variant
	if _images.has(key): return _images[key]
	canvas(20,13,key)
	match icon:
		4,6:
			# Split end grain and a fork, or a painted remnant of a plank.
			var plank := icon==6
			var tilt := 1 if variant%2==0 else -1
			if not plank:
				var spur := 7+variant%3
				line(spur,6,spur+4*tilt,1,LINE,2)
				line(spur,6,spur+4*tilt,2,HONEY)
				r(spur+4*tilt,1,2,1,SAND)
			for j: int in 16:
				var y := 6+roundi((j-8)*.16)*tilt+int(not plank and j in [2,3,11])
				var x := 2+j
				r(x,y,1,5,LINE)
				r(x,y+1,1,3,OAK if j%7 else CLAY)
				dot(x,y+1,LIGHT if j%5 else SAND)
				if j>4 and j<11: dot(x,y+3,WOOD)
				if plank and j in [2,13]: dot(x,y+2,COAL)
			var end_y := 6-tilt
			r(1,end_y+1,4,3,WOOD)
			r(1,end_y+1,3,2,LIGHT)
			dot(2,end_y+2,CLAY)
		7:
			for j: int in 3:
				for i: int in 10:
					var x := 5+i
					var y := 9+roundi(1.5*sin(.69*i+j*2))-i*j/4
					r(x,y,3,3,ROOT)
					r(x,y,2,2,LEAF if j==0 else GREEN)
					dot(x,y,SPRIG if i%3 else TIP)
			r(3,9,5,2,LICHEN)
			r(3,9,4,1,SPRIG)
		45:
			# Five rounded flutes splay out from the little hinge. A
			# warm pink inner lip reads clearly even by lantern light.
			r(5,11,10,1,OAK)
			r(7,10,6,2,BARK)
			for dx: int in range(-7,8):
				var x := 10+dx
				var d := absi(dx)
				var y := 1+d*d/12+int(d in [2,5])
				var base := 11-maxi(0,d-2)
				r(x,y,1,base-y+1,WOOD)
				r(x,y+1,1,base-y-1,Color("da9c9d"))
				if d<7: r(x,y+1,1,2,IVORY)
			for side: int in [-1,1]:
				line(10+side,9,10+side*6,5,BLUSH)
				line(10+side,8,10+side*4,3,STUCCO)
				line(10+side,8,10+side*3,3,WHITE)
				line(10+side*2,10,10+side*5,8,TAN)
				r(10+side*3-1,10,2,1,SAND)
			r(9,2,2,6,WHITE)
			r(9,7,2,2,BUTTER)
			r(9,9,3,2,CLAY)
			r(9,9,2,1,STRAW)
		46:
			oval(10,10,8,2,WOOD)
			oval(10,10,6,1,TAN)
			r(9,1,3,4,BARK)
			r(10,2,5,1,CLAY)
			oval(9,7,6,5,LINE)
			oval(9,7,5,4,VERMILION)
			oval(8,6,4,3,EMBER)
			r(4,7,11,2,IVORY)
			r(4,7,6,1,WHITE)
			r(6,4,3,1,STRAW)
			dot(6,5,LIME)
			r(7,10,5,1,RUST)
		3,44:
			# Long-necked bottle on its side, sand gathering at the cork.
			line(10,6,15,2,DEEP,4)
			line(10,7,16,3,AIR,2)
			oval(8,8,6,4,NAVY)
			oval(8,8,5,3,SEA if icon==44 else WINE)
			line(5,7,11,5,MINT if icon==44 else BLUSH)
			line(7,9,10,7,IVORY,2)
			r(15,2,3,3,WOOD)
			r(15,2,2,1,GOLD)
			dot(5,6,WHITE)
		49:
			line(3,5,12,2,WOOD,6)
			line(3,5,12,2,STUCCO,5)
			line(5,6,13,4,CLAY)
			line(6,8,11,7,TAN)
			r(12,6,2,2,RUST)
		52:
			oval(9,9,7,3,COAL)
			oval(10,8,6,3,IVORY)
			line(3,8,10,9,SLATE,2)
			oval(13,5,3,3,DEEP)
			oval(13,5,3,2,WHITE)
			dot(14,5,INK)
			r(16,6,3,1,HONEY)
			r(9,8,3,2,VERMILION)
	return _store(key)

func sand_crab(step: int, coat := 0) -> Texture2D:
	coat=posmod(coat,3)
	var key := 20+coat*2+posmod(step,2)
	if _images.has(key): return _images[key]
	canvas(14,9,key)
	var base: Color=[RUST,WOOD,Color("a44731")][coat]
	var shell: Color=[VERMILION,OAK,CLAY][coat]
	var cap: Color=[EMBER,TAN,HONEY][coat]
	for side: int in [-1,1]:
		var cx := 6 if side==-1 else 7
		var dx := cx+side*4
		var foot := int((side==1)==(step%2==0))
		r(dx-1,6+foot,3,1,base)
		dot(dx+side*2,7+foot,base)
		dot(dx+side,5,CLAY)
		r(dx-1,2,3,2,shell)
		r(dx-1,2,2,1,cap)
		dot(dx+side,1,TANGERINE)
		dot(dx-side,4,base)
		r(cx+side*2,1,1,3,LINE)
		dot(cx+side*2,1,INK)
	r(4,4,6,4,base)
	r(3,4,8,2,base)
	r(4,3,6,4,shell)
	r(4,3,5,2,cap)
	r(5,3,3,1,LIGHT)
	r(5,6,4,1,STRAW)
	dot(4,5,base)
	dot(9,5,base)
	return _store(key)

# Salt-dulled accents fit the checked 8x4 sand exclusion, including shade.
func fragment(code: int, variant: int) -> Texture2D:
	var key := 40+code*4+posmod(variant,4)
	if _images.has(key): return _images[key]
	canvas(16,8,key)
	match code:
		0:
			r(2,3,9,1,DRY)
			r(1,4,7,1,SAND)
			r(10,5,4,1,IVORY)
			dot(12,3,LIGHT)
		1:
			_chip(4+variant,4,0)
			_chip(10,5,2)
			r(2,5,4,1,WASH)
			dot(12,2,SHELL)
		2:
			line(2,4,8,5,SILL)
			line(7,5,13,2,LICHEN)
			line(8,4,12,2,SILL)
			dot(5,3,TAUPE)
			r(2,3,2,1,DRY)
			dot(14,4,STUCCO)
		3:
			_valve(5+variant,5,variant)
			r(11,5,3,1,WASH)
			dot(10,4,IVORY)
	return _store(key)

# Shallow scour marks in the wet flats. Keep the palette close to the
# reflected sky and sand with no dark contour or collectible sparkle.
func hollow(index: int) -> Texture2D:
	var k := posmod(index,4)
	var key := 60+k
	if _images.has(key): return _images[key]
	canvas(72,30,key)
	var water := [SILL,SHELL,HAZE,Color("b2d9da"),FOAM]
	var wide := 26.+2.*k
	for x: int in range(3,69):
		var u := (x-36.)/wide
		var cy := 15.+sin(x*.18+k)*1.35+u*(3.-k*2.)
		var lip := (1.-u*u)*(6.6+1.5*cos(x*.25+k)+sin(x*.59))
		if lip<.3: continue
		var top := roundi(cy-lip)
		var low := roundi(cy+lip)
		r(x,top-1,1,low-top+3,WASH)
		for y: int in range(top,low):
			var v := float(y-top)/maxi(1,low-top)
			var d := (1.-u*u)*sin(v*PI)
			var n := C._hash(x/4,y,key)
			var tone := clampi(roundi(d*3.5+sin(y*2.+x*.11)*.54)+int(n%13==2),1,4)
			dot(x,y,water[tone])
		if x%7>1: dot(x,top,SILL)
		if x%8>2: dot(x,low+1,STUCCO)
	for i: int in 14:
		var n := C._hash(i,k,key)
		var x := 15+n%37
		var y := 11+(n/53)%9
		r(x,y,2+n%5,1,SAND if i%2 else Color("b2d9da"))
		if i%3==0: r(x-1,y,3,1,IVORY)
	# Grit and a few bleached shells mark one open edge.
	var shore := 15 if k%2 else 51
	for i: int in 16:
		var n := C._hash(i,k,311)
		var x := shore+n%13-7
		var y := 19+(n/37)%7
		r(x,y,1+n%2,1,SILL if i%3 else TAN)
		if i%4==1: dot(x,y-1,SAND)
	_chip(shore+1,22,k%3)
	_chip(shore-4,21,1)
	if k==1 or k==3:
		_valve(shore+5,24,k)
	else:
		for i: int in 13:
			var y := 20+roundi(sin(i*.7)*1.3)-i/4
			r(shore-8+i,y,1,2,SILL)
			dot(shore-8+i,y,LICHEN if i%3 else SPRIG)
	return _store(key)
