extends "res://VillageKit.gd"
## Public buildings share the street's masonry and carpentry but are
## recognisable from the roofline, even with the shopfront in shadow.
func make(key: String) -> Image:
	match key:
		"hall": _hall()
		"museum": _cabinet()
		"smith": _forge()
		"joja": _emporium()
		"movie": _cinema()
		_: return null
	return finish()

func _hall() -> void:
	canvas(116,84,29)
	foundation(8,74,100,8)
	wall(8,41,100,34,IVORY,SAND)
	for x: int in [28,88]:
		window(x,64,14,17,false)
		r(x-7,56,14,2,BARK)
		for xx: int in range(x-5,x+8,4):
			r(xx,59,1,12,WOOD)
	door(58,79,24,32,WHEAT,false,true)
	roof(0,23,116,23,PEWTER,12,6)
	for dx: int in [11,39,72,100]:
		timber(dx,46,6,30,true)
		r(dx-1,48,8,4,BARK)
		r(dx,49,6,1,GOLD)
		r(dx-1,72,8,4,LINE)
		r(dx,72,6,2,SHELL)
	# Raised clockhouse with a pair of narrow blue louvres.
	wall(40,16,36,28,IVORY,SAND)
	for x: int in [43,69]:
		r(x,24,4,16,DEEP)
		for y: int in range(25,40,3): r(x,y,4,1,FOAM)
	roof(33,7,50,12,PEWTER,10,4)
	r(57,1,3,6,BARK)
	r(57,0,3,4,STRAW)
	dot(57,0,LIME)
	oval(58,31,11,11,LINE)
	oval(58,31,10,10,GOLD)
	oval(58,31,9,9,TEAL)
	oval(58,31,8,8,IVORY)
	for i: int in range(12):
		var a := TAU*i/12.
		var t := Vector2(58,31)+Vector2(sin(a),cos(a))*7.
		dot(roundi(t.x),roundi(t.y),WOOD)
	timber(37,42,42,6)
	r(37,42,42,1,GOLD)
	r(42,44,32,3,RUST)
	for i: int in range(7): dot(43+i*5,45,GOLD)
	line(40,47,45,52,BARK,2)
	line(74,47,69,52,BARK,2)
	for dx: int in [46,67]:
		r(dx,51,4,6,NAVY)
		r(dx+1,52,2,4,GOLD)

func _arch(cx: int, cy: int, radius: int) -> void:
	oval(cx,cy,radius+2,radius+2,WOOD)
	oval(cx,cy,radius+1,radius+1,SHELL)
	oval(cx,cy,radius,radius,NAVY)
	oval(cx,cy,radius-1,radius-1,AIR)
	r(cx-radius-2,cy,2*radius+5,11,WOOD)
	r(cx-radius-1,cy,2*radius+3,10,SHELL)
	r(cx-radius,cy,2*radius+1,10,NAVY)
	r(cx-radius+1,cy,2*radius-1,10,BUTTER)
	r(cx-radius+1,cy+8,2*radius-1,2,STRAW)
	r(cx-radius,cy,2*radius+1,1,DEEP)
	r(cx,cy-radius,1,radius+11,DEEP)
	for i: int in [-1,1]:
		line(cx,cy,cx+i*(radius-2),cy-(radius-2),DEEP)
		r(cx+i*4,cy+1,1,9,CLAY)
	dot(cx-2,cy-4,WHITE)
	timber(cx-radius-2,cy+10,2*radius+5,3)

func _cabinet() -> void:
	canvas(116,85,65)
	foundation(6,76,104,7)
	wall(6,39,104,37,STUCCO,TAN)
	for x: int in [26,90]: _arch(x,60,9)
	roof(0,21,116,23,JUNIPER,10,2)
	# A copper-clad lantern roof above the fossil gallery.
	for x: int in range(26,91):
		var height := roundi(sqrt(maxf(0.,1.-pow((x-58)/32.,2.)))*22.)
		r(x,29-height,1,height,DEEP)
		r(x,31-height,1,height-2,BLUE if x<62 else TEAL)
		if (x-58)%10==0: r(x,30-height,2,height-1,NAVY)
		dot(x,29-height,LINE)
		dot(x,30-height,MINT)
		if x<59 and x%10 in [1,2,3]:
			r(x,32-height,1,5,FOAM)
	timber(25,26,67,5)
	r(27,27,63,1,BUTTER)
	oval(58,6,4,4,WOOD)
	oval(58,5,3,3,GOLD)
	dot(57,4,WHITE)
	wall(39,37,38,41,IVORY,STUCCO)
	gable(58,40,22,17,WHEAT,STUCCO)
	door(58,80,18,32,OCEAN,true,true)
	for x: int in [38,72]:
		r(x,43,6,34,WOOD)
		r(x+1,44,4,31,SHELL)
		r(x+1,45,2,29,WHITE)
		timber(x-1,43,8,4)
		foundation(x-1,73,8,5)
	oval(58,36,9,9,BARK)
	oval(58,36,8,8,GOLD)
	oval(58,36,7,7,TEAL)
	for j: int in range(48):
		var a := j*.29
		var p := Vector2(58,36)+Vector2(cos(a),sin(a))*(.8+j*.111)
		dot(roundi(p.x),roundi(p.y),LIME)

func _forge() -> void:
	canvas(124,78,123)
	foundation(8,69,108,7)
	wall(8,36,108,34,SHELL,SILL)
	roof(13,16,111,24,PEWTER,7,2)
	# The furnace and its leaning stack have their own lower lean-to.
	chimney(42,6,24)
	r(34,13,17,22,LINE)
	for y: int in range(14,35,4):
		r(35,y,15,3,CLAY)
		r(35,y,12,1,TAN)
		r(37+(y%8),y,1,3,BARK)
	timber(33,11,19,4)
	roof(0,28,55,14,OCEAN,5,2)
	# Arch marks the hottest part of the forge.
	oval(28,60,17,17,INK)
	r(11,60,35,10,INK)
	oval(28,60,16,16,BARK)
	r(12,60,33,10,BARK)
	for i: int in range(14):
		var a := PI*i/13.
		var px := 28+roundi(14*cos(a))
		var py := 60-roundi(14*sin(a))
		r(px-1,py-2,3,4,RUST if i%3==0 else CLAY)
		r(px-1,py-2,2,1,TAN)
	for px: int in [12,40]:
		for y: int in [62,66]:
			r(px,y,5,3,CLAY)
			r(px,y,5,1,TAN)
	oval(28,60,10,10,INK)
	r(18,60,21,9,INK)
	oval(28,63,9,6,RUST)
	for i: int in range(14):
		var px := 21+i
		var py := 56+C._hash(i,2,7)%8
		r(px,py,2,68-py,EMBER)
		r(px,py+2,1,66-py,GOLD)
	oval(27,65,6,3,BUTTER)
	oval(27,65,4,2,WHITE)
	timber(13,68,31,4)
	for k: int in range(19): dot(17+k,68,STRAW if k%3==1 else RUST)
	door(62,73,16,25,OCEAN,true)
	window(94,57,21,13,false,true)
	r(84,51,19,2,RUST)
	for x: int in range(87,103,4): r(x,51,1,13,COAL)
	timber(77,67,36,5)
	for k: int in range(4):
		var px := 79+6*k
		r(px,64,6,4,COAL)
		r(px+1,65,4,2,SLATE)
		r(px+1,64,4,1,HAZE)
	gable(83,33,17,16,PEWTER,WOOD)
	# Silhouette of a brass gear on a dark iron plaque.
	oval(83,32,10,10,INK)
	oval(83,32,9,9,COAL)
	for i: int in range(8):
		var a := i*PI/4.
		r(82+roundi(7*cos(a)),31+roundi(7*sin(a)),3,3,HONEY)
	oval(83,32,6,6,GOLD)
	oval(83,32,4,4,OAK)
	oval(83,32,3,3,COAL)
	r(80,27,5,1,BUTTER)

func _basket(x: int, y: int, peel: Color, flesh: Color) -> void:
	for i: int in range(6):
		var px := x-6+(i%4)*4+(i/4)*2
		var py := y-1-(i/4)*3
		oval(px,py,3,3,BARK)
		oval(px,py,2,2,peel)
		r(px-1,py-1,2,2,flesh)
		r(px,py-3,2,1,LEAF)
	timber(x-10,y,21,8)
	r(x-9,y+4,19,1,OAK)
	for px: int in [x-8,x+7]: r(px,y+1,2,6,LIGHT)

func _emporium() -> void:
	canvas(108,80,118)
	foundation(5,71,98,7)
	wall(5,32,98,40,IVORY,SAND)
	for x: int in [24,84]:
		window(x,55,22,25,false,false)
		r(x-10,54,20,10,NAVY)
		for xx: int in range(x-9,x+10,4):
			r(xx,56,3,6,FOAM if xx%3 else GOLD)
			r(xx+1,55,1,2,IVORY)
	door(54,75,18,29,JUNIPER,false,true)
	roof(0,17,108,19,JUNIPER,11,2)
	timber(2,31,104,6)
	for i: int in range(13):
		var xx := 2+i*8
		var green := i%2==0
		r(xx,33,8,15,LINE)
		r(xx+1,47,6,2,LINE)
		r(xx,34,8,11,BLUE if green else STUCCO)
		r(xx+1,35,6,9,SEA if green else IVORY)
		r(xx+1,35,3,9,MINT if green else WHITE)
		r(xx,43,8,1,FOAM if green else BUTTER)
		r(xx+1,45,6,2,TEAL if green else TAN)
		r(xx+2,47,4,1,BLUE if green else LIGHT)
	# Pennant and a wrapped cargo parcel.
	timber(52,2,4,13,true)
	for j: int in range(12): r(56+j,2+j/4,1,7-j/2,VERMILION if j<9 else RUST)
	oval(54,23,13,13,LINE)
	oval(54,23,12,12,STRAW)
	oval(54,23,11,11,DEEP)
	r(47,20,15,10,HONEY)
	r(47,19,15,3,BUTTER)
	r(53,19,3,11,RUST)
	for side: int in [1,-1]:
		oval(54+side*3,17,3,2,EMBER)
		oval(54+side*3,17,1,1,TEAL)
	for px: int in [8,95]: timber(px,48,5,25,true)
	_basket(24,67,VERMILION,TANGERINE)
	_basket(84,67,GREEN,TIP)

func _cinema() -> void:
	canvas(108,82,92)
	foundation(7,73,94,7)
	wall(7,27,94,47,IVORY,SAND)
	roof(0,18,108,15,TERRA,8,2)
	# Stepped cornice in shell-coloured tile.
	for i: int in range(3):
		r(21+i*8,15-i*5,66-i*16,30,LINE)
		r(22+i*8,16-i*5,64-i*16,28,STUCCO)
		r(22+i*8,16-i*5,64-i*16,2,TANGERINE)
		r(23+i*8,18-i*5,62-i*16,1,WHITE)
	for side: int in [-1,1]:
		for j: int in range(3):
			r(53+side*(16+j*4),19+j*4,3,16-j*4,CLAY)
			r(53+side*(16+j*4),19+j*4,1,16-j*4,GOLD)
	oval(54,21,12,12,WOOD)
	oval(54,21,11,11,VERMILION)
	oval(54,21,10,10,RUST)
	for j: int in range(8):
		var a := j*PI*.25
		line(53,20,53+roundi(9*cos(a)),20+roundi(9*sin(a)),BUTTER,2)
	oval(54,21,4,4,GOLD)
	oval(53,20,2,2,WHITE)
	door(54,77,23,29,TERRA,false,true)
	for x: int in [15,35,70,90]:
		r(x,49,4,25,CLAY)
		r(x,49,3,23,GOLD)
		r(x,49,1,22,IVORY)
	for x: int in [27,81]:
		timber(x-7,50,15,21)
		r(x-5,52,11,17,IVORY)
		r(x-4,53,9,15,SEA if x==27 else TEAL)
		oval(x,57,3,3,BUTTER)
		for j: int in range(4):
			r(x-3,64-j,7-j*2,1,WHITE)
		r(x-4,65,9,2,EMBER)
	# Two staggered rows of bulbs under a red marquee.
	timber(3,33,102,14)
	r(4,34,100,2,GOLD)
	r(4,36,100,7,RUST)
	r(4,43,100,1,EMBER)
	r(5,47,98,3,LINE)
	r(5,47,98,1,HONEY)
	for i: int in range(20):
		r(6+5*i,38,2,2,LIME if i%2==0 else GOLD)
		dot(8+5*i,45,GOLD)
	r(35,34,39,11,BARK)
	r(36,35,37,9,BUTTER)
	r(37,36,35,7,IVORY)
	for xx: int in [44,53,62]:
		r(xx,37,3,5,RUST)
		r(xx-1,38,5,2,VERMILION)
