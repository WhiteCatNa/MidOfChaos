extends "res://VillageKit.gd"
## Farmstead. Sun-bleached timber, sheaves and painted sliding doors.
func make(key: String) -> Image:
	match key:
		"coop": _poultry()
		"barn": _byre()
		"greenhouse": _glasshouse()
		_: return null
	return finish()

func _poultry() -> void:
	canvas(72,57,27)
	foundation(5,50,62,6)
	wall(5,24,62,26,IVORY,STUCCO)
	# Little shaded porch and weathered thatch.
	for i: int in range(4):
		var x := 50+i*3
		r(x,32,2,15,BARK)
		r(x,32,1,15,STRAW)
	timber(48,32,14,3)
	timber(48,45,15,4)
	r(10,31,12,14,BARK)
	r(11,32,10,12,NAVY)
	for x: int in range(12,21,3):
		r(x,32,1,12,SHELL)
	for y: int in [34,38,42]: r(11,y,10,1,SILL)
	roof(0,10,72,17,WHEAT,7,2)
	for x: int in range(3,69):
		var k := C._hash(x,8,31)
		var row := 13+k%12
		if x<8 or x>63: row = 21
		r(x,row,1,27-row,CLAY if k%2 else HONEY)
		r(x,row,1,2,(GOLD if k%3 else OAK) if season!=3 else Color("cbdfea"))
		if season==3 and row<21: r(x,row,1,21-row,Color("cbdfea") if k%3 else WHITE)
		r(x,27,1,1+k%3,BARK)
	for x: int in [9,19,48,58]: line(x,11,x-2,26,WOOD)
	gable(36,23,12,14,WHEAT,RUST)
	# A white hen silhouette on the loft board.
	oval(36,20,4,3,WHITE)
	r(38,16,3,5,WHITE)
	r(41,17,2,1,GOLD)
	r(31,17,2,4,WHITE)
	r(38,14,2,2,VERMILION)
	dot(40,17,INK)
	door(36,52,13,19,OCEAN,true,true)
	r(36,41,1,9,DEEP)
	for i: int in range(4):
		r(46,44+i,8,1,STRAW if i%2==0 else OAK)
	oval(53,43,3,2,WHITE)
	r(55,40,2,3,IVORY)
	dot(56,39,LAVA_RED)
	dot(56,41,INK)

const LAVA_RED := Color("c84539")

func _byre() -> void:
	canvas(88,66,39)
	foundation(4,58,80,6)
	r(4,25,80,33,LINE)
	for x: int in range(6,82,4):
		r(x,28,4,30,RUST)
		r(x,28,1,30,VERMILION)
		r(x+2,32,1,26,BARK)
	for x: int in [5,23,61,79]:
		timber(x,27,4,33,true)
		r(x,31,2,28,SAND)
		r(x,31,1,26,LIME)
	r(6,56,76,2,LIGHT)
	roof(0,13,88,18,PEWTER,7,3)
	# Gambrel roof. White fascia and a loft with dry hay behind the jamb.
	roof(6,7,76,9,PEWTER,6,1)
	gable(44,25,16,17,PEWTER,RUST)
	r(35,16,19,15,LINE)
	r(36,17,17,13,STUCCO)
	r(38,18,13,10,INK)
	for i: int in range(13):
		var k := C._hash(i,17,salt)
		r(38+i,25-k%4,1,3+k%4,OAK if i%2 else GOLD)
	timber(34,28,21,4)
	for cx: int in [15,73]:
		window(cx,44,9,11,false,false)
		r(cx-6,37,12,1,STUCCO)
		r(cx-6,50,12,1,STUCCO)
	door(44,61,26,26,WHEAT,false,true)
	for dx: int in [31,45]:
		r(dx,35,12,24,LINE)
		r(dx+1,36,10,22,RUST)
		for xx: int in range(dx+1,dx+10,3): r(xx,37,1,20,VERMILION)
		line(dx+1,37,dx+9,55,WOOD,2)
		line(dx+9,37,dx+1,55,WOOD,2)
		line(dx+1,36,dx+9,54,STUCCO,2)
		line(dx+9,36,dx+1,54,STUCCO,2)
		for xx: int in [dx,dx+11]: r(xx,36,1,22,SAND)
		r(dx,57,12,2,LIGHT)
	timber(27,31,34,4)
	r(28,32,32,2,IVORY)
	r(43,45,2,5,NAVY)
	dot(43,46,GOLD)

func _glasshouse() -> void:
	canvas(90,76,31)
	foundation(5,67,80,8)
	wall(5,33,80,35,FOAM,BLUE)
	for x: int in range(10,80,10):
		r(x,33,9,32,AIR)
		r(x+1,35,7,17,FOAM)
		r(x+2,39,2,7,WHITE)
		r(x+1,55,7,10,TEAL)
		r(x,36,1,31,DEEP)
		var t := 53+(x%3)
		for j: int in range(8):
			var d := C._hash(x,j,salt)%7
			r(x+j,t+d,1,65-t-d,LEAF)
			r(x+j,t+d-1,1,2,SPRIG)
			dot(x+j,t+d-1,TIP)
	timber(4,34,82,4)
	for x: int in range(90):
		var y := 6+roundi(absf(x-45)*.43)
		r(x,y,1,34-y,DEEP)
		r(x,y+2,1,31-y,FOAM if x<45 else AIR)
		if x%12<2: r(x,y+1,2,32-y,TEAL)
		if x%12==1: r(x,y+1,1,32-y,IVORY)
		if x%12>4 and x%12<8:
			var t := 30-x%12-int((45-absf(x-45))*.32)
			r(x,maxi(t,y+2),1,5,WHITE)
		dot(x,y,LINE)
		dot(x,y+1,HONEY)
		dot(x,y+2,GOLD)
	r(43,4,4,30,BARK)
	r(44,4,2,30,STRAW)
	oval(45,4,3,3,LINE)
	oval(45,4,2,2,GOLD)
	door(45,71,17,29,OCEAN,true,true)
	porthole(45,46,5,false)
	for x: int in [16,74]: planter(x,63,15,EMBER)
