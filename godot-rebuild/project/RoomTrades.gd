extends "res://VillageKit.gd"
## Work surfaces share a material palette with the street elevations. Only
## fixed joinery and textiles are painted into the room. Freestanding furniture
## gets its own footpoint, like an outdoor prop, so a walker can pass in front.

func _saucer(x: int, y: int, soup: bool) -> void:
	oval(x,y+2,6,3,BARK)
	oval(x,y+1,6,3,NAVY)
	oval(x,y+1,5,3,BLUE)
	oval(x,y,6,3,WHITE)
	oval(x,y,5,2,EMBER if soup else SHELL)
	oval(x-1,y,3,1,GOLD if soup else WHITE)
	if soup:
		r(x-2,y,2,1,LEAF)
		dot(x+2,y-1,WHITE)
		dot(x+3,y,VERMILION)

func _cup(x: int, y: int, glaze: Color) -> void:
	oval(x,y+1,3,1,WOOD)
	r(x-2,y-4,5,6,LINE)
	r(x-2,y-4,5,4,glaze)
	r(x-2,y-4,1,4,WHITE)
	r(x-2,y-5,5,2,IVORY)
	r(x-1,y-4,3,1,BARK)
	dot(x,y-1,FOAM)

func _flask(x: int, y: int, col: Color, tall: int) -> void:
	r(x-3,y-tall,7,tall,LINE)
	r(x-2,y-tall-2,5,tall+3,LINE)
	r(x-1,y-tall-5,3,5,LINE)
	r(x-2,y-tall+1,5,tall-2,col)
	r(x-1,y-tall-2,3,4,col)
	r(x-2,y-tall-5,5,2,GOLD)
	r(x-1,y-tall-4,2,2,STRAW)
	r(x-2,y-tall+2,1,tall-4,FOAM)
	r(x-1,y-5,4,3,IVORY)
	dot(x,y-4,RUST)

func _fish(x: int, y: int, col: Color, belly: Color) -> void:
	# Iced silvery fish, dark backs and a split tail, laid nose to tail.
	for j: int in range(4):
		r(x+5+j,y-j,1,j*2+1,LINE)
		if j: r(x+5+j,y-j+1,1,j*2-1,col)
	oval(x,y,7,3,DEEP)
	oval(x,y,6,2,col)
	r(x-5,y,9,2,belly)
	r(x-3,y-2,6,1,FOAM)
	r(x-2,y-1,1,2,BLUE)
	dot(x,y-1,WHITE)
	dot(x+3,y,WHITE)
	dot(x-4,y-1,WHITE)
	dot(x-4,y,NAVY)

func _board(x: int, y: int, width: int, depth: int) -> void:
	r(x,y,width,depth+3,LINE)
	r(x+1,y+2,width-2,depth,CLAY)
	for i: int in range(0,depth,4):
		r(x+1,y+i+1,width-2,mini(3,depth-i),OAK)
		r(x+1,y+i+1,width-2,1,HONEY)
		for j: int in range(width/12):
			var k := C._hash(i,j,712)
			r(x+j*12+2+k%4,y+i+2,2+k%6,1,LIGHT if k%4 else CLAY)
	r(x+1,y+depth,width-2,1,STRAW)
	r(x+2,y+depth+1,width-4,1,WOOD)

func _skirt(x: int, y: int, width: int, height: int, ramp: Array) -> void:
	r(x,y,width,height,INK)
	for i: int in range(1,width-1):
		var v := i%10
		r(x+i,y+1,1,height-2,ramp[2 if v < 2 else 3 if v < 4 else 4 if v < 9 else 5])
		r(x+i,y+height-5,1,1,LIME)
		if i%3: r(x+i,y+height-2,1,2+(i%3),GOLD)
	for i: int in range(4,width-4,9):
		for v: int in range(-3,4):
			dot(x+i+v,y+5+absi(v),WHITE)
			dot(x+i+v,y+10-absi(v),BUTTER)

func _register(x: int, y: int) -> void:
	r(x-8,y-4,17,6,NAVY)
	r(x-7,y-3,15,4,BLUE)
	r(x-6,y-2,13,2,DEEP)
	r(x-2,y-2,5,1,GOLD)
	r(x-7,y-13,15,10,LINE)
	r(x-6,y-12,13,8,TEAL)
	r(x-6,y-12,13,1,MINT)
	r(x-4,y-11,9,3,NAVY)
	r(x-3,y-10,3,1,BUTTER)
	for i: int in range(4):
		r(x-5+i*3,y-7,2,1,WHITE)
		r(x-5+i*3,y-5,2,1,STRAW)
	r(x-4,y-16,7,4,IVORY)
	r(x-3,y-15,5,1,TAN)

func _scale(x: int, y: int) -> void:
	r(x-7,y-2,15,4,LINE)
	r(x-6,y-2,13,2,HONEY)
	r(x-3,y-11,7,10,NAVY)
	oval(x,y-6,6,6,DEEP)
	oval(x,y-6,5,5,GOLD)
	oval(x,y-6,4,4,WHITE)
	for i: int in range(-2,3):
		dot(x+roundi(3.*sin(.73*i)),y-6-roundi(3.*cos(.73*i)),COAL)
	line(x,y-6,x-2,y-8,VERMILION)
	dot(x,y-6,LINE)
	oval(x,y-14,9,3,NAVY)
	oval(x,y-14,8,2,FOG)
	oval(x,y-15,8,1,IVORY)
	r(x-5,y-15,8,1,SILL)

# A few small parcels have just come in. Folded ends, a cord which
# wraps under the base, a slip of paper and a red seal on the knot.
func _box(x: int, y: int, sx: int, sy: int, col: Color) -> void:
	var mid := x+sx/2
	var lid := y+maxi(3,sy/3)
	var shade: Color=SHADE.get(col,OAK)
	var sun: Color=SUN.get(col,STRAW)
	r(x,y,sx,sy,LINE)
	r(x+1,y+1,sx-2,sy-2,col)
	r(x+1,y+1,sx-2,lid-y-1,sun)
	r(x+1,y+1,sx-2,1,LIGHT)
	r(x+sx-4,lid,3,y+sy-lid-1,shade)
	r(x+1,y+sy-3,sx-2,2,shade)
	r(x+1,lid-1,sx-2,1,BARK)
	r(x+1,lid,sx-2,1,sun)
	for i:int in range(lid-y-1):
		dot(x+1+i,y+1+i,shade)
		dot(x+sx-2-i,y+1+i,shade)
	r(mid-1,y+1,2,sy-2,WOOD)
	r(mid-1,y+1,1,sy-2,LIME)
	r(mid-3,lid+1,6,1,IVORY)
	r(mid+1,lid+2,4,3,WHITE)
	r(mid+2,lid+3,2,1,TAN)
	r(mid-1,lid,2,2,RUST)
	dot(mid-1,lid,EMBER)
	if sx>=16:
		r(x+2,y+sy-5,3,2,TEAL)
		dot(x+3,y+sy-5,FOAM)

func _handcart() -> void:
	canvas(58,54,585)
	# A hand truck in profile. Its curved handle rises behind the cases.
	for x:int in [8,44]:
		oval(x,49,4,4,INK)
		oval(x,48,3,3,SLATE)
		oval(x,48,2,2,NAVY)
		dot(x,48,GOLD)
	for i:int in range(4):
		line(43+i,44,53+i,9,LINE if i in [0,3] else TEAL if i==1 else AIR)
		r(46,5+i,10,1,[BARK,HONEY,CLAY,LINE][i])
	r(47,6,4,1,GOLD)
	r(54,7,3,4,NAVY)
	timber(2,41,47,6)
	r(3,45,45,2,TEAL)
	r(5,45,39,1,FOAM)
	for x:int in [5,14,33,44]: dot(x,45,GOLD)
	_box(3,22,23,20,OAK)
	_box(23,26,21,16,HONEY)
	_box(9,9,22,17,TAN)
	# Rolled packing paper peeks out from the twine.
	for j:int in [1,0]:
		var x:=32+j*5
		var y:=13+j*3
		r(x-1,y,7,26-y,LINE)
		r(x,y,5,25-y,SAND)
		r(x,y,2,25-y,WHITE)
		r(x,y+6,5,2,VERMILION)
		oval(x+2,y,3,2,WOOD)
		oval(x+2,y-1,2,1,IVORY)
		dot(x+2,y-1,BARK)

func _oilskins() -> void:
	canvas(47,53,186)
	for x:int in [4,39]:
		timber(x,8,4,43,true)
		timber(x-3,48,10,5)
	timber(1,6,45,5)
	for j:int in [1,0]:
		var x:=14+j*17
		var y:=8+j*3
		var cloth:=OCEAN if j else WHEAT
		r(x-1,y-5,4,5,NAVY)
		r(x,y-4,2,3,GOLD)
		dot(x+1,y-2,LINE)
		for side:int in [-1,1]:
			line(x,y,x+side*9,y+6,STRAW,2)
		r(x-6,y-1,13,11,LINE)
		r(x-5,y,11,10,cloth[3])
		r(x-3,y+1,7,5,cloth[1])
		for i:int in range(26):
			var span:=mini(10,4+i/2)
			r(x-span-1,y+4+i,span*2+3,1,LINE)
			r(x-span,y+4+i,span*2+1,1,cloth[4])
			r(x-span,y+4+i,2,1,cloth[5])
			r(x+span-2,y+4+i,3,1,cloth[3])
			if i>5:
				dot(x-6,y+4+i,cloth[2])
				dot(x+5,y+4+i,cloth[2])
			if i in [20,21]: r(x-span,y+4+i,span*2+1,1,LIME)
		r(x-7,y+28,15,6,LINE)
		r(x-6,y+28,13,5,cloth[4])
		r(x-6,y+31,13,1,cloth[5])
		r(x,y+7,1,25,cloth[2])
		for i:int in [10,15,20,26]: dot(x+1,y+i,WHITE)
		for side:int in [-1,1]:
			line(x,y+10,x+side*5,y+3,cloth[1],2)
			line(x,y+9,x+side*5,y+3,cloth[6])
	# Small wellies sit on the crossbar under the hem.
	for x:int in [12,19]:
		r(x,42,6,10,INK)
		r(x,43,5,7,TEAL)
		r(x+1,44,1,6,SEA)
		r(x,43,5,1,GOLD)
		r(x-2,49,8,4,NAVY)
		r(x-1,49,6,2,BLUE)
		dot(x,49,FOAM)

func _kettle(x: int, y: int) -> void:
	oval(x,y+2,9,2,WOOD)
	for side: int in [-1,1]:
		oval(x+side*9,y-5,4,3,COAL)
		oval(x+side*9,y-5,2,1,HONEY)
	oval(x,y-5,10,7,INK)
	oval(x,y-5,9,6,STONE)
	oval(x-2,y-6,7,4,SLATE)
	oval(x,y-9,10,4,COAL)
	oval(x,y-9,9,3,HAZE)
	oval(x,y-9,8,2,EMBER)
	oval(x-2,y-10,5,1,GOLD)
	r(x+4,y-9,2,2,TIP)
	r(x-5,y-10,2,1,WHITE)
	r(x-7,y-5,3,1,HAZE)

func _counter(scene: String) -> void:
	var fishery := scene in ["shop","open_shop"]
	var bar := scene == "saloon"
	canvas(96 if bar else 80 if fishery else 68,46,311)
	var cladding := OCEAN if fishery else TERRA if bar else JUNIPER
	var left := 3
	r(left+1,25,w-7,18,INK)
	for i: int in range(5,w-9,7):
		r(i,26,6,16,CLAY if bar else WOOD if fishery else TEAL)
		r(i,29,1,11,OAK if bar or fishery else BLUE)
		r(i+3,29+i%4,1,5,WOOD if bar or fishery else DEEP)
	timber(4,38,w-8,5)
	for x: int in [5,w-11]:
		timber(x,25,6,21,true)
		r(x+1,40,4,2,STRAW)
		dot(x+2,40,WHITE)
	if fishery:
		_skirt(12,25,42,18,cladding)
		# A simple white fish printed on the dark cotton curtain.
		oval(32,32,7,3,IVORY)
		for j: int in range(4): r(38+j,32-j,1,1+j*2,STUCCO)
		dot(28,32,INK)
	elif bar:
		_skirt(59,25,23,18,cladding)
		for x: int in range(13,58,14):
			r(x,30,12,8,BARK)
			r(x+1,31,10,6,CLAY)
			r(x+2,31,8,1,OAK)
	else:
		for x: int in [14,31]:
			r(x,30,14,8,NAVY)
			r(x+1,31,12,6,BLUE)
			r(x+5,32,5,2,GOLD)
			r(x+6,32,2,1,LIME)
	_board(1,14,w-2,12)
	if fishery:
		r(9,13,38,12,DEEP)
		r(10,14,36,10,HAZE)
		for i: int in range(36): dot(10+i,14+C._hash(i,0,104)%10,WHITE)
		if scene=="open_shop":
			_fish(17,16,BLUE,IVORY)
			_fish(34,16,RUST,BLUSH)
			_fish(21,21,SEA,IVORY)
			_fish(38,21,BLUE,WHITE)
		else:
			# The daily catch is unpacked only after the player opens.
			_box(12,11,15,12,HONEY)
			_box(24,13,13,10,OAK)
			r(36,16,10,8,DEEP)
			r(37,17,8,6,TEAL)
			r(37,19,8,1,FOAM)
		_scale(61,22)
	elif bar:
		_flask(9,18,SEA,10)
		_flask(16,20,RUST,8)
		_cup(23,22,BLUE)
		r(31,16,25,8,RUST)
		_saucer(40,19,true)
		_cup(51,21,TEAL)
		_kettle(73,22)
	else:
		_box(6,9,18,14,HONEY)
		r(23,17,14,7,TEAL)
		r(24,15,12,8,IVORY)
		for i:int in [1,3,5]: r(25,15+i,5+i,1,SILL)
		r(31,19,4,3,VERMILION)
		dot(33,20,LIME)
		_register(48,23)

func _seating(kind: String) -> void:
	if kind == "stool":
		canvas(20,19,273)
		for x: int in [4,14]:
			timber(x,7,3,12,true)
		oval(10,8,9,5,LINE)
		oval(10,6,9,5,CLAY)
		oval(10,5,8,4,HONEY)
		oval(10,5,6,3,WOOD)
		oval(10,5,5,2,STRAW)
	elif kind == "bench":
		canvas(48,25,279)
		for x: int in [4,39]:
			timber(x,1,5,24,true)
			r(x+1,2,3,2,GOLD)
		timber(1,4,46,6)
		_board(0,11,48,7)
		r(5,12,18,5,DEEP)
		r(6,12,16,4,BLUE)
		r(7,12,14,1,FOAM)
	else:
		canvas(50,38,275)
		for x: int in [11,33]: timber(x,23,6,15,true)
		oval(25,20,24,12,LINE)
		oval(25,18,24,12,CLAY)
		oval(25,16,24,11,STRAW)
		oval(25,16,22,10,OAK)
		oval(25,16,21,9,HONEY)
		for j: int in range(-2,3): r(6+absi(j)*3,16+j*3,38-absi(j)*6,1,OAK)
		_saucer(18,16,true)
		_saucer(29,21,false)
		_flask(29,12,SEA,7)
		_cup(38,18,TEAL)
		for j: int in range(2): line(9+j*2,18,13+j*2,10,BARK)

func furniture(key: String) -> Image:
	match key:
		"shop","saloon","joja","open_shop": _counter(key)
		"stool","bench","supper": _seating(key)
		"oilskins": _oilskins()
		"handcart": _handcart()
		_: return null
	return img

func _braid(cx: int, cy: int, rx: int, ry: int, warp: Color, weft: Color) -> void:
	oval(cx+2,cy+2,rx,ry,Color("37223860"))
	for j: int in range(ry):
		var strand: Color = [BARK,warp,weft,warp,STRAW,warp,weft,warp,warp][j%9]
		oval(cx,cy,rx-roundi(float(rx*j)/ry),ry-j,strand)
	for j: int in range(ry*2):
		var a := TAU*j/(ry*2)
		var x := cx+roundi((rx-3)*cos(a))
		var y := cy+roundi((ry-2)*sin(a))
		r(x,y,1,1,weft if j%2 else GOLD)

func _reed(x: int, y: int, sx: int, sy: int, edge: Color) -> void:
	r(x+2,y+2,sx,sy,Color("391c3560"))
	r(x,y,sx,sy,BARK)
	for i: int in range(1,sx-1):
		r(x+i,y+1,1,sy-2,LIGHT if i%2 else HONEY)
		for v: int in range(4,sy-1,7):
			dot(x+i,y+v+i%2,OAK)
	for u: int in [x+1,x+sx-5]:
		r(u,y+1,4,sy-2,edge)
		r(u+1,y+1,1,sy-2,BUTTER)
		for v: int in range(y+2,y+sy-3,4):
			dot(u+2,v,STRAW)
			dot(u+3,v+1,STUCCO)
	for u: int in range(x+5,x+sx-4,2):
		r(u,y-2,1,3,STRAW if u%3 else OAK)
		r(u,y+sy-1,1,2,STUCCO if u%4 else OAK)

func _rod(x: int, y: int, span: int) -> void:
	timber(x,y,span,4)
	for u: int in [x+2,x+span-5]:
		r(u,y-1,3,6,NAVY)
		r(u+1,y,1,2,GOLD)
		dot(u+1,y+3,BUTTER)

func _braids(x: int, y: int) -> void:
	_rod(x,y,38)
	for i: int in range(5):
		var px := x+i*6+6
		var py := y+9+i%2*3
		r(px,y+2,1,py-y,GOLD)
		for k: int in range(3):
			var xx := px-1+k
			var yy := py+k*3
			oval(xx,yy,2,3,ROOT if i < 2 else RUST)
			r(xx-1,yy-2,2,4,GREEN if i < 2 else VERMILION if i != 4 else EMBER)
			dot(xx-1,yy-2,TIP if i < 2 else GOLD)
		r(px-2,py-4,4,2,LIME)

func _sail(x: int, y: int, width: int) -> void:
	_rod(x-1,y-2,width+2)
	var k := 0
	for i: int in range(width):
		var sag := roundi(18.*sin(PI*i/width))
		if i%5 == 0:
			r(x+i,y+2,1,sag,TAN)
		r(x+i,y+1+sag,1,3,WOOD)
		dot(x+i,y+1+sag,BUTTER)
		for j: int in range(5,sag,3): dot(x+i,y+j+i%2,SAND)
		if i%8 == 4:
			oval(x+i,y+sag,2,3,LINE)
			oval(x+i,y-1+sag,2,2,EMBER if k%2 else LIME)
			dot(x+i-1,y-2+sag,WHITE)
			k += 1

func _shelves(x: int, y: int, span: int, rows: int, library: bool) -> void:
	var depth := rows*13+4
	r(x+2,y+4,span+2,depth,Color("3d2736aa"))
	r(x,y,span,depth,LINE)
	for edge: int in [x,x+span-4]: timber(edge,y+1,4,depth,true)
	r(x+4,y+1,span-8,depth-2,Color("402939"))
	for shelf: int in range(rows):
		var v := y+13*(shelf+1)
		var u := x+5
		while u < x+span-8:
			var k := C._hash(u,v,817)
			var sx := 3+k%3
			var sy := 6+k%5
			var hue: Color = [TEAL,SEA,RUST,OAK,TANGERINE,SLATE,LEAF][k%7]
			if library:
				r(u,v-sy,sx,sy,hue)
				r(u,v-sy,1,sy,hue.lightened(.35))
				r(u,v-3,sx-1,1,GOLD)
			elif u < x+span-11:
				_flask(u+3,v-1,hue,5+k%2)
				sx = 7
			u += sx+1
		timber(x+2,v,span-4,4)
		r(x+2,v+1,span-4,1,HONEY)
	timber(x-1,y-2,span+2,4)

func _scroll(x: int, y: int) -> void:
	r(x+2,y+2,24,26,WOOD)
	r(x+1,y,23,26,RUST)
	r(x+3,y+1,19,22,STUCCO)
	_rod(x-1,y-1,27)
	for i: int in range(4):
		r(x+6,y+5+i*4,3+i%3*2,2,BARK)
		r(x+15,y+5+i*4,4,1,RUST)
		dot(x+17,y+6+i*4,RUST)
	r(x,y+23,25,3,LINE)
	r(x+2,y+24,21,1,STRAW)

func _pile(x: int, y: int, rows: int) -> void:
	for j: int in range(rows):
		for i: int in range(4-j):
			var u := x+9*i+j*4
			var v := y-j*7
			line(u,v-2,u+6,v-7,BARK,5)
			line(u,v-3,u+6,v-8,CLAY,3)
			oval(u,v,5,5,LINE)
			oval(u,v,4,4,OAK)
			oval(u,v,3,3,LIGHT)
			oval(u,v,2,2,WOOD)
			r(u-1,v-1,3,2,HONEY)

func _pantry() -> void:
	# A rough stone fireback runs under both the hearth and the workbench.
	for j: int in range(8):
		var u := 190
		while u < 290:
			var k := C._hash(u,j,16)
			var span := mini(290-u,10+k%10)
			var v := 35+j*7
			r(u,v,span,7,Color("3a2933b0"))
			var col: Color = [GREY,Color("937064"),Color("aa795c")][k%3]
			r(u,v,span-1,6,col)
			r(u,v,span-1,1,col.lightened(.17))
			r(u+2,v+3,mini(4,span-4),1,col.darkened(.09))
			u += span
	_braids(230,8)
	_pile(270,53,2)
	_reed(44,55,56,44,TEAL)
	_braid(133,108,36,20,TEAL,FOAM)
	# A small ball of yarn by the cat, and the loose end disappearing under its mat.
	line(67,141,74,144,STRAW)
	line(73,144,79,141,STRAW)
	line(79,141,84,142,STRAW)
	oval(86,142,5,4,WINE)
	oval(86,141,4,3,VERMILION)
	line(83,141,87,139,LIGHT)
	line(85,143,89,140,EMBER)
	_shelves(20,40,24,2,true)
	# Partition with a hanging indigo half-curtain frames the sleeping berth.
	timber(98,32,6,50,true)
	for j: int in range(3):
		var x := 92+j*4
		r(x,33,4,19+j*6,NAVY)
		r(x+1,34,3,16+j*6,TEAL if j%2 else BLUE)
		r(x,48+j*6,4,1,BUTTER)
	r(97,79,8,4,LINE)
	r(98,79,6,2,HONEY)

func _gear() -> void:
	_sail(216,10,61)
	_rods(233,81)
	_shelves(20,37,30,2,false)
	_spools()
	_reed(104,80,112,28,TEAL)

func _foundry() -> void:
	_pile(26,56,3)
	# Quarried stone flue beside the window, spare copper rolls in the corner.
	for x: int in [94,151]:
		for j: int in range(6):
			r(x,8+j*6,6,6,COAL)
			r(x,8+j*6,5,5,GREY if j%2 else STONE)
			r(x,8+j*6,5,1,SILL)
	_rod(110,33,29)
	for n: int in range(95):
		var k := C._hash(n,49,664)
		var px := 124+k%74-36
		var py := 46+(k/74)%38
		if (px-124)*(px-124)+(py-36)*(py-36) > 1660: continue
		r(px,py,1+k%3,1,Color("2f20287a") if k%5 else Color("e5a554a4"))
	_spools()
	_pile(253,149,3)

func decorate(target: Image, scene: String) -> void:
	img = target
	w = img.get_width()
	h = img.get_height()
	match scene:
		"home": _pantry()
		"shop": _gear()
		"saloon":
			_scroll(105,8)
			_braids(230,10)
			_shelves(253,38,45,2,false)
			_braid(238,131,42,25,RUST,TANGERINE)
			_reed(29,91,65,47,WINE)
		"museum":
			_shelves(39,9,33,2,true)
			_shelves(232,133,51,2,true)
			_scroll(80,8)
		"hall":
			_shelves(224,10,49,2,true)
			_reed(27,127,65,26,TEAL)
			_scroll(51,42)
		"smith": _foundry()
		"joja":
			_sign(125,8)
			# Window-side delivery, a dry boot rail and the packing bay.
			oval(71,121,35,6,Color("22354563"))
			oval(246,84,24,4,Color("22354558"))
			oval(234,163,28,5,Color("22354573"))
			_reed(118,87,85,26,TEAL)
		"barn": _sail(39,10,50)
		"coop": _braids(233,10)

func _rods(cx: int, base: int) -> void:
	timber(cx-21,base-4,43,6)
	timber(cx-19,base-19,38,4)
	for u: int in [-18,14]:
		timber(cx+u,base-24,5,26,true)
		r(cx+u+1,base-23,3,2,GOLD)
	for j: int in range(4):
		var x := cx-12+j*8
		var tip := x+7+j%3
		var top := base-49+5*(j%3)
		line(x,base-6,tip,top,LINE,2)
		line(x,base-6,tip,top,GOLD if j%2 else TAN)
		line(tip+2,top+3,tip+1,top+16,SHELL)
		line(x,base-4,x+1,base-14,NAVY,3)
		line(x+1,base-4,x+2,base-12,TEAL)
		r(tip-1,top,4,2,INK)
		oval(x+4,base-13,3,3,INK)
		oval(x+4,base-13,2,2,SLATE)
		dot(x+3,base-14,WHITE)
		oval(tip+1,top+16,2,4,LINE)
		r(tip,top+13,3,4,VERMILION if j%2 else SEA)
		r(tip,top+17,3,2,IVORY)
		dot(tip,top+14,BUTTER)
	_rod(cx-21,base-7,44)

func _spools() -> void:
	for q: int in range(3):
		var u := 35+q*20
		var v := 142+q%2*5
		oval(u+1,v+5,12,4,Color("291d3078"))
		for i: int in range(3):
			oval(u,v-i*4,11,5,INK)
			oval(u,v-i*4-1,10,4,CLAY if q==2 else STONE)
			oval(u-1,v-i*4-1,9,3,HONEY if q==2 else FOG)
			oval(u,v-i*4-1,6,2,LINE)
			r(u-6,v-i*4+1,2,1,BUTTER if q==2 else IVORY)
		r(u+2,v-7,3,12,LINE)
		r(u+3,v-7,1,10,GOLD)

func _sign(x: int,y: int) -> void:
	# A tied parcel on green enamel echo the trade office box sign.
	timber(x,y,71,24)
	r(x+1,y+1,69,22,STRAW)
	r(x+2,y+2,67,20,DEEP)
	for j: int in range(64):
		var k := roundi(2.*sin(j*.47))
		r(x+3+j,y+9+k,1,1,FOAM)
		r(x+3+j,y+13+k,1,1,SEA)
	oval(x+35,y+11,12,12,LINE)
	oval(x+35,y+11,11,11,GOLD)
	oval(x+35,y+11,10,10,TEAL)
	_box(x+28,y+5,15,13,HONEY)
