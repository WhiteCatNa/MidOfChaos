extends "res://VillageKit.gd"
## Outer walls of the waterfront. All entrance centrelines match the place
## anchors. The tackle shop has a long counter to the left of its door.

func make(key: String) -> Image:
	match key:
		"home": _home()
		"shop","shop_packed","shop_late": _shop(key)
		"saloon": _inn()
		"boatyard": _slip()
		_: return null
	return finish()

func _home() -> void:
	canvas(92,88,15)
	foundation(6,79,80)
	wall(6,45,80,35)
	roof(0,24,92,25,TERRA,8,3)
	chimney(74,18,16)
	# A little loft above the left-hand window.
	wall(18,29,24,17,SAND,TAN)
	gable(30,32,13,13,TERRA,WOOD)
	porthole(30,34,6)
	r(19,42,23,3,BARK)
	r(20,42,21,1,LIGHT)
	for a: int in [20,72]:
		window(a,68,13,15,true)
		planter(a,76,19,Color("fcdfc6") if a==20 else EMBER)
	# Deep porch, lacquered teal door and a three-course shellstone stoop.
	for xx: int in [32,56]:
		timber(xx,50,4,31,true)
		r(xx-1,79,6,4,LINE)
		r(xx,79,4,2,SILL)
	door(46,83,16,26,OCEAN,true)
	roof(29,48,34,6,TERRA,3,1)
	for s: int in [-1,1]:
		var x := 46+13*s
		r(x-1,55,3,4,BARK)
		dot(x,57,GOLD)
	# Climbing vine under the left fascia.
	for i: int in range(15):
		var k := C._hash(i,44,71)
		var x := 7+k%6
		var y := 51+i
		r(x,y,3,2,LEAF)
		r(x,y,2,1,TIP if k%3==1 else SPRIG)

func _fish(x: int, y: int, blue := false) -> void:
	oval(x,y,6,3,NAVY)
	oval(x-1,y,5,2,BLUE if blue else HONEY)
	r(x-4,y+1,8,1,FOAM if blue else BUTTER)
	r(x-3,y-2,6,1,FOAM if blue else GOLD)
	for i: int in range(4):
		r(x+5+i,y-i,1,2*i+1,TEAL if blue else STRAW)
	r(x-4,y-1,2,2,INK)
	dot(x-4,y-1,WHITE)
	for k: int in range(3): dot(x-1+k*2,y-(k%2),WHITE)

func _shop(trade: String) -> void:
	canvas(98,88,121)
	foundation(5,79,88)
	wall(5,40,88,40,IVORY,LIGHT)
	roof(0,20,98,26,OCEAN,7,3)
	# The hanging carved fish sign sits on a three-plank gable.
	gable(30,30,19,16,OCEAN,WOOD)
	timber(13,24,34,14)
	r(15,26,30,9,BARK)
	r(16,27,28,1,CLAY)
	_fish(29,31)
	for xx: int in [15,44]:
		r(xx,23,1,5,GOLD)
		dot(xx,35,GOLD)
	door(78,83,16,28,WHEAT)
	r(66,51,24,4,LINE)
	r(67,52,22,1,GOLD)
	r(9,51,51,27,INK)
	r(11,54,47,17,DEEP)
	for i: int in range(7):
		var xx := 12+i*7
		var yy := 65+i%3-2
		r(xx,53,1,yy-53,SILL)
		r(xx-1,yy-3,3,4,LINE)
		r(xx-1,yy-3,3,2,VERMILION if i%2 else AIR)
		dot(xx,yy-2,WHITE)
	for xx: int in [6,58]:
		timber(xx,47,5,35,true)
	timber(8,70,52,10)
	for k: int in range(6):
		var x := 10+k*8
		r(x,73,7,6,CLAY)
		r(x,73,6,1,OAK)
		r(x,74,1,5,TAN)
	r(8,70,53,2,GOLD)
	for i: int in range(3):
		r(12+i*15,67,13,3,BARK)
		r(13+i*15,67,11,1,LIGHT)
		_fish(17+i*15,66,i!=1)
	# A split indigo curtain covers the trays before the player opens.
	# The side door is always free. After the last customers leave, the
	# catches are packed up but the little vermilion flag stays outside.
	if trade!="shop":
		for i: int in range(3):
			var x:=11+i*15
			r(x,55,16,16,NAVY)
			r(x,55,15,14,TEAL if i==1 else BLUE)
			r(x+1,55,1,13,AIR if i!=1 else BLUE)
			r(x+12,55,2,14,TEAL if i!=1 else DEEP)
			r(x+3,57,7,1,TEAL)
			for j: int in range(13):
				var v:=65+roundi(sin(float(j)*.5))
				dot(x+j,v,IVORY)
				dot(x+j,v+2,FOAM)
		oval(33,61,3,3,STRAW)
		oval(32,60,2,2,BUTTER)
		for i: int in [18,44]:
			dot(i,61,WHITE)
			dot(i+1,62,WHITE)
			dot(i+2,61,WHITE)
			dot(i+3,60,WHITE)
	_awning(5,45,56,10,EMBER,VERMILION)
	r(90,59,4,13,DEEP)
	r(91,60,2,4,LIME)
	r(91,65,2,5,SEA)
	if trade!="shop_packed":
		r(85,47,13,3,LINE)
		r(86,47,11,1,HONEY)
		r(88,49,9,17,LINE)
		r(89,50,7,15,VERMILION)
		r(94,50,2,15,RUST)
		r(90,51,1,12,EMBER)
		oval(92,56,3,3,GOLD)
		r(90,56,5,2,LIME)
		r(91,58,3,1,TEAL)
		r(89,62,7,1,BUTTER)
		r(92,63,1,3,LINE)


func _awning(x: int, y: int, width: int, height: int, main: Color, shade: Color) -> void:
	var count := width/7
	r(x-1,y,width+2,height+2,LINE)
	for j: int in range(count):
		var xx := x+j*7
		var cream := j%2==1
		r(xx,y+1,7,height-2,SAND if cream else main)
		r(xx+1,y+3,6,height-5,LIME if cream else TANGERINE if main==EMBER else main)
		r(xx+1,y+3,2,height-5,WHITE if cream else LIGHT)
		r(xx,y+height-2,7,4,LINE)
		r(xx+1,y+height-2,5,5,LINE)
		r(xx,y+height-2,6,3,LIGHT if cream else shade)
		r(xx+1,y+height,5,2,SHELL if cream else shade)
		r(xx,y+height-3,7,1,WHITE if cream else GOLD)
		dot(xx+3,y+height+1,IVORY if cream else main)

func _inn() -> void:
	canvas(98,110,134)
	foundation(6,100,86,8)
	wall(6,71,86,30,BLUSH,TAN)
	for px: int in [23,75]: window(px,91,15,17,false)
	door(49,105,20,27,WHEAT,false,true)
	for i: int in range(4):
		var x := 38+i*6
		r(x,78,6,10,LINE)
		r(x,79,5,8,RUST)
		r(x,80,4,6,VERMILION)
		r(x+1,84,3,1,BUTTER)
	wall(10,35,78,33,STUCCO,TAN)
	for px: int in [23,75]:
		window(px,56,11,16,false)
	window(49,55,19,18,true)
	roof(3,21,92,21,JUNIPER,6,2)
	chimney(80,15,13)
	gable(49,34,18,19,JUNIPER,CLAY)
	# Cobalt roundel: the white curl of steam over a bowl.
	oval(49,30,10,10,LINE)
	oval(49,30,9,9,GOLD)
	oval(49,30,8,8,TEAL)
	for i: int in range(4): r(43+i,31+i,13-i*2,1,WHITE if i==0 else BUTTER)
	r(46,35,7,1,GOLD)
	for xx: int in [45,49,53]:
		for i: int in range(5): dot(xx+int(i in [1,2]),25+i,WHITE)
	# Two-storey loggia, shadow under its projecting lower eave.
	roof(0,65,98,10,JUNIPER,4,2)
	r(6,56,86,12,BARK)
	for x: int in range(7,89,6):
		r(x,58,5,8,WOOD)
		r(x,58,1,8,HONEY)
		r(x+2,59,3,6,LINE)
		dot(x+1,62,GOLD)
	for x: int in [6,32,62,88]:
		timber(x,53,5,15,true)
		r(x-1,53,7,3,LINE)
		r(x,53,5,1,GOLD)
	timber(4,55,90,4)
	r(6,56,86,1,TAN)
	timber(5,65,88,3)
	for x: int in [20,77]: planter(x,62,18,LIME)
	for x: int in [33,61]:
		timber(x,78,4,24,true)
		r(x,99,4,2,GREY)
		r(x,99,4,1,SAND)

func _slip() -> void:
	canvas(131,92,115)
	for x: int in [7,108]:
		foundation(x-3,84,21)
		timber(x,25,14,60,true)
		for j: int in range(3):
			r(x-1,70+3*j,16,2,NAVY)
			r(x,70+3*j,12,1,TEAL)
		r(x-2,80,18,6,BARK)
		r(x-1,81,16,1,HONEY)
	timber(6,27,118,10)
	for i: int in range(2):
		var x := 20 if i==0 else 104
		var dx := 19 if i==0 else -19
		line(x-3,56,x+dx-3,35,LINE,6)
		line(x-2,56,x+dx-2,35,CLAY,4)
		line(x-1,56,x+dx-1,35,OAK)
	roof(0,9,131,24,OCEAN,10,3)
	for i: int in range(2):
		var x := 15 if i==0 else 114
		if i==0:
			oval(x,56,9,9,LINE)
			oval(x,56,8,8,VERMILION)
			oval(x,56,5,5,LINE)
			oval(x,56,4,4,WOOD)
			for d: int in [-1,1]:
				r(x-2,55+d*6,4,3,IVORY)
				r(x-1+d*6,54,3,4,IVORY)
		else:
			for u: int in range(4):
				oval(x,53+u*3,7,11,LINE)
				oval(x,52+u*3,6,10,OAK)
				oval(x,52+u*3,4,8,BARK)
				r(x-4,43+u*3,7,1,GOLD)
	# Ochre hull on blocks, keel in shadow. Open arch shows the tide behind.
	for x: int in [41,78]:
		timber(x,82,10,9,true)
	for i: int in range(76):
		var t := (i-37.5)/37.5
		var y := roundi(62-t*t*11.)
		var low := roundi(87-pow(absf(t),5.)*32.)
		var x := 27+i
		r(x,y,1,low-y+1,LINE)
		r(x,y+2,1,low-y-5,RUST)
		r(x,y+1,1,2,HONEY)
		r(x,y+3,1,1,GOLD)
		for j: int in range(3):
			if low-y < 12+j*6: continue
			r(x,y+6+j*5,1,4,CLAY if j==2 else OAK)
			dot(x,y+6+j*5,LIGHT if j==0 else HONEY)
			if i%13==4: dot(x,y+8+j*5,BARK)
	r(42,84,45,3,BARK)
	timber(62,62,7,24,true)
	r(61,65,9,4,DEEP)
	r(62,66,7,1,FOAM)
