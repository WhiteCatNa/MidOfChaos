extends "res://VillageKit.gd"
## Small movable pieces. Their anchors are the midpoint between the feet.
## The hearth, case glass and brass straps repeat the metalwork on the street.

func _leg(x: int, top: int) -> void:
	timber(x,top,5,h-top,true)
	r(x,top+2,5,3,DEEP)
	r(x+1,top+2,3,1,GOLD)
	r(x+1,h-3,3,1,LINE)

func _rail(x: int, y: int, a: int) -> void:
	timber(x,y,a,4)
	r(x+1,y+1,a-2,1,HONEY)
	r(x+2,y+1,4,1,GOLD)
	dot(x+a-4,y+1,BUTTER)

func _straps(x: int, y: int, d: int) -> void:
	r(x,y,4,d,INK)
	r(x+1,y+1,2,d-2,TEAL)
	r(x+1,y+1,1,d-3,BLUE)
	for i: int in [y+2,y+d/2+1,y+d-4]:
		r(x+1,i,2,1,GOLD)
		dot(x+1,i,BUTTER)
	r(x+1,y+3,1,3,FOAM)

func _trunk() -> void:
	canvas(40,24,792)
	_leg(4,10)
	_leg(31,10)
	r(2,4,36,17,LINE)
	r(3,2,34,16,BARK)
	r(5,1,30,3,LINE)
	r(6,2,28,2,HONEY)
	for j: int in range(4):
		var y := 4+j*4
		r(3,y,34,3,OAK if j < 2 else CLAY)
		r(4,y,32,1,HONEY if j < 2 else OAK)
		r(14+j*2,y+1,8,1,STRAW if j < 2 else OAK)
		r(27-j,y+2,4,1,WOOD)
	r(1,10,38,2,INK)
	r(2,10,36,1,TEAL)
	_rail(2,18,36)
	for x: int in [6,30]: _straps(x,2,19)
	r(16,8,8,8,INK)
	r(17,9,6,6,STRAW)
	r(17,9,5,1,LIME)
	r(19,11,2,2,LINE)
	r(20,13,1,1,INK)
	r(23,13,1,4,VERMILION)
	r(22,16,3,4,RUST)
	r(23,16,1,3,EMBER)
	dot(23,15,BUTTER)

func _hearth() -> void:
	canvas(38,34,816)
	# A low stone and clay cookstove, black iron ring and lidded stock pot.
	r(2,15,34,18,LINE)
	r(3,16,32,16,BARK)
	for j: int in range(3):
		var x := 3
		var y := 20+4*j
		while x<35:
			var k := C._hash(x,j,841)
			var sx := mini(35-x,6+k%7)
			r(x,y,sx-1,3,CLAY if k%2 else WOOD)
			r(x,y,sx-1,1,OAK if k%2 else GREY)
			x += sx
	r(1,14,36,6,COAL)
	r(0,13,38,5,LINE)
	r(1,14,36,3,SLATE)
	r(1,14,35,1,HAZE)
	oval(19,27,10,8,LINE)
	oval(19,27,9,7,OAK)
	oval(19,27,7,6,INK)
	r(10,26,18,7,WOOD)
	r(11,25,16,7,INK)
	oval(19,29,7,2,VERMILION)
	for i: int in [14,18,21,24]:
		var height: int = [3,6,4,2][i%4]
		oval(i,30-height/2,2,height/2+1,EMBER)
		r(i,30-height,1,height,GOLD)
		r(i,28,1,2,LIME)
	r(5,32,28,2,LINE)
	r(11,31,16,1,CLAY)
	oval(19,15,14,3,INK)
	for s: int in [-1,1]:
		oval(19+s*12,10,4,3,LINE)
		oval(19+s*12,10,2,1,HONEY)
	oval(19,10,11,7,INK)
	oval(19,10,10,6,COAL)
	oval(16,10,7,5,STONE)
	r(11,10,3,2,SLATE)
	oval(19,7,12,3,INK)
	oval(19,6,11,3,WOOD)
	oval(18,6,9,2,OAK)
	r(11,6,6,1,GOLD)
	r(16,1,6,4,LINE)
	r(17,1,4,2,HONEY)
	r(17,1,2,1,LIME)

func _workbench() -> void:
	canvas(42,29,742)
	for x: int in [3,33]: _leg(x,13)
	timber(6,23,31,4)
	timber(3,13,35,9)
	for x: int in [10,24]:
		r(x,18,9,5,BARK)
		r(x+1,18,7,4,OAK)
		r(x+3,19,3,2,LINE)
		r(x+3,19,3,1,GOLD)
	r(1,6,40,12,LINE)
	for i: int in range(3):
		r(2,7+i*3,38,3,OAK)
		r(2,7+i*3,38,1,HONEY)
		r(6+6*i,8+i*3,6,1,CLAY)
	_rail(0,14,42)
	line(8,12,26,6,BARK,3)
	line(8,11,26,5,BUTTER,2)
	line(8,11,26,5,STRAW)
	for j: int in range(5): dot(11+3*j,10-j,WOOD)
	r(27,7,11,6,DEEP)
	r(28,6,9,5,IVORY)
	r(30,7,8,1,BLUE)
	r(29,9,4,1,FOAM)
	r(3,5,5,8,NAVY)
	r(3,6,4,6,TEAL)
	r(4,9,1,2,MINT)
	line(5,6,3,2,TANGERINE)
	line(6,6,8,1,BUTTER)

func _cabinet() -> void:
	canvas(28,35,826)
	for x: int in [2,21]: _leg(x,22)
	r(1,2,26,30,LINE)
	r(3,3,22,26,BARK)
	for x: int in [1,23]: timber(x,2,4,29,true)
	for j: int in [0,10,20,29]: _rail(0,j,28)
	for i: int in [0,1,2]:
		var x := 7+i*6
		var y := 9 if i!=2 else 18
		oval(x,y-2,3,3,DEEP)
		oval(x,y-2,2,2,BLUE if i == 1 else SEA)
		r(x-1,y-5,3,1,IVORY)
		r(x-2,y-3,1,2,LIME)
	for x: int in [7,12]:
		for y: int in [14,16,18]:
			r(x-1,y,6,2,TEAL)
			r(x-1,y,6,1,IVORY)
	for x: int in [5,14]:
		r(x,24,8,5,OAK)
		r(x+1,25,6,3,CLAY)
		r(x+3,25,2,1,GOLD)
	for x: int in [16,19,21]:
		r(x,5,2,5,RUST if x==19 else HONEY)
		r(x,6,2,1,BUTTER)

func _chair() -> void:
	canvas(17,24,826)
	for x: int in [1,12]:
		timber(x,2,4,22,true)
		r(x+1,1,2,3,GOLD)
		dot(x+1,1,LIME)
	for x: int in [5,9]: timber(x,4,3,8,true)
	_rail(0,2,17)
	r(0,11,17,6,LINE)
	r(1,12,15,4,BLUE)
	r(1,12,15,1,FOAM)
	r(3,13,11,2,TEAL)
	_rail(0,16,17)

func _basket() -> void:
	canvas(32,17,872)
	oval(16,9,15,7,LINE)
	oval(16,8,14,7,OAK)
	oval(16,6,14,6,BARK)
	oval(16,6,13,5,STRAW)
	oval(16,6,11,4,CLAY)
	oval(16,6,10,3,WOOD)
	oval(16,6,8,2,RUST)
	r(12,4,7,1,VERMILION)
	for i: int in range(-12,13,3):
		var y := 13-absi(i)/3
		r(15+i,y,2,2,HONEY)
		r(15+i,y,1,1,LIME)
		r(14+i,y-1,2,1,GOLD)

func _television() -> void:
	# Bent aerial, two Bakelite dials and a scan of the local weather map.
	canvas(26,31,781)
	for x: int in [4,18]: _leg(x,22)
	_rail(1,23,24)
	line(11,7,5,1,INK)
	line(12,7,19,0,INK)
	dot(4,1,FOG)
	dot(20,0,FOG)
	r(9,5,6,3,WOOD)
	r(1,7,24,16,INK)
	r(2,6,22,18,LINE)
	r(2,7,22,14,OAK)
	r(3,7,19,1,GOLD)
	r(2,9,22,12,WOOD)
	r(3,9,16,12,NAVY)
	r(5,10,12,10,DEEP)
	r(4,11,14,8,TEAL)
	r(5,11,12,7,BLUE)
	r(6,11,9,1,AIR)
	r(5,17,12,1,FOAM)
	line(6,16,10,13,STRAW)
	line(10,13,13,15,STRAW)
	line(13,15,15,13,STRAW)
	r(6,12,2,1,WHITE)
	dot(7,13,FOAM)
	for y: int in [11,15]:
		oval(21,y,2,2,LINE)
		oval(21,y,1,1,FOG)
		dot(20,y,WHITE)
	r(20,19,3,1,STRAW)
	r(3,21,20,1,CLAY)
	dot(20,21,SEA)

func make(key: String) -> Image:
	match key:
		"chest": _trunk()
		"stove": _hearth()
		"workbench": _workbench()
		"cupboard": _cabinet()
		"television": _television()
		"chair": _chair()
		"basket": _basket()
		_: return null
	return img
