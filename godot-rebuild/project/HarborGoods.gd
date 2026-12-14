extends "res://HarborInk.gd"
## Icon codes are presentation keys from compute_item_icon, never save IDs.
## Art owns the texture cache; the small canvas is only allocated on a miss.
var _seeds := preload("res://HarborSeeds.gd").new()
var _home := preload("res://HarborFurnishings.gd").new()
var _dishes := preload("res://HarborDishes.gd").new()
var _fish := preload("res://HarborFish.gd").new()
var _relics := preload("res://HarborRelics.gd").new()
var _stones := preload("res://HarborMinerals.gd").new()
var _letters := preload("res://HarborPaper.gd").new()

func packet(crop_id: int) -> Texture2D:
	return _seeds.packet(crop_id)

func picture(code: int) -> Texture2D:
	if code >= 10000 and code < 10053: return _relics.picture(code-10000)
	if code >= 10100 and code < 10153: return _stones.picture(code-10100)
	if code >= 9000 and code < 9050: return _fish.picture(code-9000)
	if code == 9: return _dishes.picture(6)
	if code == 4008: return _dishes.picture(9)
	if code >= 8000 and code < 8092 and code not in [8006,8009]: return _dishes.picture(code-8000)
	if code >= 267 and code <= 312: return _letters.picture(code)
	if code >= 313 and code <= 412: return _home.picture(code-313)
	if code not in [46,49,61,67,68,69,70,74,83,87,96,97,98,103,118,119,127,128,129,
			130,131,132,133,137,138,141,142,148,149,150,155,7016,7023,7031,7032,7062,7068,7088,7120,7123,7140]: return null
	canvas(24,24,code)
	match code:
		46: _buoy()
		49: return _letters.picture(code)
		61: _thread()
		67,68,69,70: _bar(code-67)
		74: _roe()
		83: _fruit()
		87: _foam()
		96,103: _jar(code == 103)
		97: _cheese()
		98: _cloth()
		118,119: _machine(code == 118)
		127,128,129: _shoe(code-127)
		130,131,132,133: _ring(code-130)
		137: _pass()
		138: _walnut()
		141: _slime()
		142: _debris()
		148: _jug()
		149: _bell()
		150: _feather()
		155: _bait()
		7016: _spat()
		7023: _driftwood()
		7031: _scale_and_line()
		7032: _resting_gull()
		7062: _fresh_resin()
		7068: _cellar_wine()
		7088: _shell_meal()
		7120: _hatchling()
		7123: _heartwood()
		7140: _hat()
	return cutout()

func _fruit() -> void:
	oval(12,13,8,6,WINE)
	oval(9,14,5,7,RUST)
	oval(15,14,5,7,WINE)
	oval(9,13,6,6,RED)
	oval(14,13,6,6,RED)
	oval(10,13,6,5,EMBER)
	oval(15,12,4,4,VERMILION)
	oval(8,12,4,4,TANGERINE)
	oval(8,13,3,3,EMBER)
	r(6,10,3,2,BUTTER)
	dot(6,11,WHITE)
	dot(5,13,GOLD)
	r(10,8,5,1,RUST)
	r(12,19,2,2,LINE)
	leaves(11,8)

func _spat() -> void:
	# Oyster seed hangs from a bamboo crosspiece, in three uneven strings.
	r(2,4,20,4,BARK)
	r(2,4,19,2,HONEY)
	r(3,4,16,1,BUTTER)
	for i: int in range(3):
		var x := 5+i*7
		r(x-1,3,2,5,ROOT)
		r(x-1,3,1,4,SEA)
		r(x,7,1,12,WOOD)
		for j: int in range(2):
			var y := 10+i%2*2+6*j
			oval(x,y,3,3,COAL)
			oval(x,y,2,2,FOG)
			line(x-2,y,x,y-2,IVORY)
			line(x,y+1,x+2,y-1,SLATE)
			dot(x,y,WHITE)
			dot(x,y-3,STRAW)

func _buoy() -> void:
	r(10,2,4,9,BARK)
	r(11,2,2,7,HONEY)
	r(13,3,6,3,RED)
	r(13,3,4,1,TANGERINE)
	oval(12,14,8,7,COAL)
	oval(12,13,8,6,RUST)
	oval(11,13,7,6,RED)
	oval(10,12,5,5,EMBER)
	r(4,12,17,4,SHELL)
	r(4,12,13,3,WHITE)
	r(6,10,2,7,BUTTER)
	r(7,9,3,2,WHITE)
	r(10,17,4,1,RED)
	r(3,19,6,1,FOAM)
	r(14,19,7,1,MINT)
	dot(6,18,WHITE)

func _thread() -> void:
	for side: int in [-1,1]:
		oval(12+side*5,8,4,5,WINE)
		oval(12+side*5,8,3,4,RED)
		oval(12+side*5,8,2,3,Color.TRANSPARENT)
		line(12,10,12+side*7,17,WINE,3)
		line(12,10,12+side*7,18,RED,2)
		line(12+side*5,4,12+side*7,5,TANGERINE)
		r(12+side*7,17,2,3,EMBER)
		dot(12+side*7,20,GOLD)
	oval(12,10,3,3,LINE)
	oval(12,10,2,2,VERMILION)
	r(11,9,2,2,GOLD)
	dot(11,9,WHITE)

func _bar(kind: int) -> void:
	var ramp: Array = [TERRA, PEWTER, WHEAT, JUNIPER][kind]
	for j: int in range(7):
		r(2+j,12-j,14,7,ramp[1])
		r(3+j,11-j,12,6,ramp[3])
		r(4+j,10-j,10,5,ramp[5])
		r(5+j,10-j,8,1,ramp[6])
	r(2,13,14,5,ramp[2])
	r(3,12,12,4,ramp[4])
	r(4,12,10,1,ramp[6])
	r(8,14,2,2,ramp[2])
	line(6,10,11,5,WHITE)
	line(13,10,18,5,ramp[3])
	line(15,14,20,9,ramp[4])
	if kind>1: spark(18,5, LIME if kind == 2 else MINT)

func _roe() -> void:
	oval(12,15,9,5,TEAL)
	oval(12,14,9,4,SEA)
	line(3,15,18,11,MINT)
	for center: Vector2i in [Vector2i(6,12),Vector2i(11,8),Vector2i(17,10),Vector2i(14,14),Vector2i(9,15)]:
		oval(center.x,center.y,3,3,RUST)
		oval(center.x,center.y,2,2,EMBER)
		oval(center.x-1,center.y-1,1,1,GOLD)
		dot(center.x-1,center.y-1,WHITE)

func _foam() -> void:
	for center: Vector3i in [Vector3i(6,15,4),Vector3i(16,14,5),Vector3i(15,5,2),Vector3i(8,8,3),Vector3i(11,15,6)]:
		var rad := center.z
		oval(center.x,center.y,rad,rad,TEAL)
		oval(center.x,center.y-1,rad-1,rad-1,SEA)
		oval(center.x,center.y-1,rad-1,rad-2,MINT)
		oval(center.x-1,center.y-2,maxi(0,rad-2),maxi(0,rad-3),TINT)
		r(center.x-rad+1,center.y-1,2,1,WHITE)
	spark(8,13,WHITE)
	dot(14,17,WHITE)

func _jar(caviar: bool) -> void:
	var tint := TEAL if caviar else HONEY
	var shade := NAVY if caviar else OAK
	var light := FOAM if caviar else LIME
	var lid := 6 if caviar else 3
	r(5,lid+2,14,19-lid,shade)
	r(4,lid+5,16,14-lid,shade)
	r(5,lid+4,13,16-lid,tint)
	r(6,lid+4,10,15-lid,light)
	r(5,lid,14,4,LINE)
	r(5,lid,14,3,OAK if caviar else RED)
	r(5,lid,12,1,BUTTER if caviar else TANGERINE)
	for x: int in [7,10,13,16]: r(x,lid,1,2,GOLD)
	r(5,12,14,6,STUCCO)
	r(6,12,11,5,WHITE)
	r(7,lid+4,1,4,WHITE)
	if caviar:
		for x: int in [8,12,16]: pip(x,10,NAVY,FOAM)
		oval(11,14,3,1,TEAL)
		r(14,13,2,3,TEAL)
		dot(10,14,WHITE)
	else:
		oval(12,14,3,3,OAK)
		oval(12,14,2,2,GOLD)
		dot(11,13,LIME)

func _cheese() -> void:
	for y: int in range(7):
		r(3+y,11-y,18-2*y,9,OAK)
		r(3+y,10-y,17-2*y,7,STRAW)
		r(3+y,10-y,17-2*y,3,BUTTER)
	r(3,12,18,7,HONEY)
	r(3,12,15,6,GOLD)
	r(4,12,12,1,LIME)
	for p: Vector2i in [Vector2i(11,7),Vector2i(6,15),Vector2i(15,16),Vector2i(18,13)]:
		oval(p.x,p.y,1,1,OAK)
		dot(p.x+1,p.y+1,BUTTER)
	r(9,17,2,1,HONEY)
	r(3,13,1,4,BUTTER)

func _cloth() -> void:
	for layer: int in [2,1,0]:
		var x := 4+layer%2
		var y := 4+4*layer
		r(x,y+1,15,7,TEAL)
		r(x-1,y+2,17,5,TEAL)
		r(x,y+1,15,5,FOAM)
		r(x+1,y,13,3,TINT)
		r(x+2,y+4,12,2,BLUE)
		r(x,y+1,2,4,IVORY)
		r(x+2,y+5,11,1,TINT)
		for i: int in [9,11]:
			r(x+i,y,1,5,SEA)
			dot(x+i,y,WHITE)
	r(5,4,5,1,WHITE)
	r(8,3,4,1,IVORY)

func _machine(feeder: bool) -> void:
	var mid := GREEN if feeder else BLUE
	var hi := TIP if feeder else MINT
	var base := ROOT if feeder else NAVY
	for x: int in [4,16]: r(x,10,4,11,COAL)
	r(4,5,16,14,base)
	r(5,6,13,12,mid)
	r(4,5,2,12,hi)
	r(3,4,18,4,BARK)
	r(3,4,17,2,HONEY)
	r(5,3,14,2,STRAW)
	r(6,3,10,1,BUTTER)
	r(7,9,10,7,base)
	if feeder:
		for x: int in [9,12,15]:
			line(x-1,9,x,12,STRAW)
			dot(x-1,9,GOLD)
			dot(x-2,11,BUTTER)
		r(2,16,19,4,BARK)
		r(2,16,18,2,OAK)
		for x: int in range(5,20,3): r(x,15-x%2,2,2,GOLD)
	else:
		oval(12,13,3,4,COAL)
		oval(12,13,2,3,SAND)
		oval(11,12,1,2,WHITE)
		r(2,14,4,3,SLATE)
		r(2,12,2,4,FOAM)
		r(18,14,4,3,SLATE)
		r(20,12,2,4,FOAM)
	dot(17,8,WHITE)

func _shoe(style: int) -> void:
	var ramp: Array = [WHEAT, JUNIPER, PEWTER][style]
	var top := 8 if style==0 else 3
	r(5,top,10,19-top,ramp[2])
	r(5,top,8,16-top,ramp[3])
	r(6,top,2,15-top,ramp[5])
	r(4,top,12,4,LINE)
	r(4,top,11,2,ramp[5])
	r(5,top,7,1,ramp[6])
	r(6,13,13,6,ramp[2])
	oval(16,16,4,3,ramp[3])
	r(5,18,16,2,COAL)
	r(5,19,5,2,INK)
	r(13,19,6,2,INK)
	r(6,17,14,1,ramp[5])
	if style==1:
		r(5,7,9,2,GOLD)
		line(6,12,9,10,FOAM)
		line(9,10,12,12,FOAM)
	elif style==2:
		r(14,14,6,3,OAK)
		r(15,13,4,3,STRAW)
		r(16,13,2,1,WHITE)
		r(6,8,7,3,LINE)
		r(7,8,3,3,STRAW)
		dot(8,9,WOOD)
	else:
		line(8,12,12,14,GOLD)
		line(10,12,14,14,BUTTER)
		r(15,14,3,1,TAN)

func _ring(kind: int) -> void:
	var cool := kind in [1,2]
	oval(11,14,8,7,LINE)
	oval(11,14,7,6,SLATE if cool else OAK)
	oval(11,13,7,6,HAZE if cool else GOLD)
	oval(11,14,5,4,LINE)
	oval(11,14,4,3,Color.TRANSPARENT)
	r(5,11,2,3,WHITE)
	r(12,18,3,1,WHITE)
	match kind:
		0:
			for y: int in range(-5,6):
				var half := 5-absi(y)
				r(14-half,7+y,half*2+1,1,WINE)
				r(14-half+1,7+y,half*2-1,1,RED)
				r(14-half+1,7+y,half,1,EMBER)
			r(12,6,2,2,BUTTER)
		1:
			r(9,3,11,6,NAVY)
			r(10,4,9,5,BLUE)
			line(9,8,14,12,NAVY)
			line(19,8,14,12,NAVY)
			for i: int in range(3): r(11+i,9+i,7-2*i,1,AIR)
			r(12,4,2,6,FOAM)
			r(10,4,7,1,WHITE)
		2:
			oval(14,8,5,4,LINE)
			oval(14,8,4,3,RED)
			r(9,3,4,6,RUST)
			r(16,3,4,6,RUST)
			r(9,3,4,2,FOAM)
			r(16,3,4,2,TINT)
			r(10,5,2,4,EMBER)
			r(17,5,2,4,RED)
			r(13,4,3,5,Color.TRANSPARENT)
		3:
			oval(14,7,5,5,OAK)
			oval(14,7,4,4,GOLD)
			oval(14,7,3,3,BUTTER)
			r(10,7,9,1,WHITE)
			r(14,3,1,9,WHITE)
			dot(19,4,LIME)
			dot(19,11,LIME)

func _pass() -> void:
	r(2,6,20,13,OAK)
	r(3,5,18,15,OAK)
	r(3,5,17,13,GOLD)
	r(3,6,17,11,TEAL)
	r(3,6,15,2,AIR)
	r(5,8,7,8,DEEP)
	oval(8,10,2,2,STUCCO)
	oval(8,15,3,2,BUTTER)
	for y: int in [9,11,14]: r(13,y,6-y%3,1,IVORY)
	dot(4,6,WHITE)
	spark(18,6)

func _walnut() -> void:
	oval(12,13,9,8,BARK)
	oval(11,12,8,8,OAK)
	oval(9,12,5,7,STRAW)
	oval(15,12,4,6,GOLD)
	line(10,6,14,2,OAK,2)
	line(11,7,14,3,BUTTER,2)
	for x: int in [6,10,14]:
		line(x+2,7,x,12,OAK)
		line(x,12,x+1,17,HONEY)
		line(x+1,10,x+1,13,BUTTER)
	line(13,4,11,12,BARK)
	line(11,12,13,19,WOOD)
	spark(7,9)
	spark(18,5)

func _slime() -> void:
	oval(12,13,9,8,ROOT)
	oval(11,12,8,7,LEAF)
	oval(11,12,7,6,SEA)
	oval(10,11,6,5,MINT)
	oval(11,13,4,4,GREEN)
	oval(12,12,3,3,SPRIG)
	r(7,8,3,2,WHITE)
	dot(6,11,WHITE)
	dot(16,15,TIP)
	r(12,17,3,1,FOAM)

func _debris() -> void:
	line(8,9,5,4,COAL,4)
	line(11,9,15,3,SLATE,4)
	r(6,7,10,2,BARK)
	r(7,7,6,1,OAK)
	oval(11,15,9,6,COAL)
	oval(11,14,8,6,STONE)
	oval(10,14,6,5,SLATE)
	line(9,9,6,14,FOG,2)
	line(12,10,14,15,COAL)
	r(11,17,5,2,STONE)
	line(14,19,20,15,TAN,2)
	dot(19,17,STUCCO)
	dot(7,12,HAZE)

func _jug() -> void:
	oval(16,11,5,6,STONE)
	oval(16,11,3,4,Color.TRANSPARENT)
	oval(10,15,7,6,COAL)
	oval(10,14,6,5,STONE)
	r(6,5,8,6,STONE)
	r(4,4,11,3,COAL)
	r(4,4,11,2,RED)
	r(4,4,8,1,BUTTER)
	r(7,6,2,5,SLATE)
	line(4,5,3,10,EMBER)
	r(3,10,2,2,GOLD)
	line(7,10,11,14,VERMILION,2)
	line(11,14,15,12,EMBER,2)
	line(11,14,9,18,GOLD,2)
	line(6,17,8,15,EMBER)
	dot(10,15,LIME)

func _bell() -> void:
	oval(12,19,2,2,OAK)
	oval(12,3,2,1,STRAW)
	oval(12,12,7,8,BARK)
	oval(11,12,6,8,HONEY)
	oval(10,12,4,7,GOLD)
	r(7,7,10,2,OAK)
	r(8,7,8,1,BUTTER)
	r(5,13,14,3,STRAW)
	r(4,15,16,3,OAK)
	r(3,16,18,2,HONEY)
	r(4,16,14,1,LIME)
	r(8,9,2,6,BUTTER)
	r(8,10,1,4,WHITE)
	spark(17,5)

func _feather() -> void:
	line(3,20,18,4,BARK,2)
	for j: int in range(13):
		var x := j+7
		var span := mini(4,mini(j+2,13-j))
		var col: Color = [BLUE,SEA,SPRIG,STRAW,RED][j/3]
		line(x-span,17-j,x,17-j-span,col,2)
		if j not in [3,8]: line(x,17-j+span,x+span,17-j,col,2)
	line(6,17,19,4,BUTTER)
	line(7,17,17,7,OAK)
	r(3,17,6,3,BARK)
	r(4,17,4,2,RED)
	dot(5,17,WHITE)

func _bait() -> void:
	oval(12,14,8,7,ROOT)
	oval(11,13,7,6,LEAF)
	for j: int in range(2):
		for i: int in range(3):
			oval(7+i*4,11+j*5,2,2,RED)
			oval(7+i*4,10+j*5,1,1,TANGERINE)
	for i: int in range(3):
		line(5+i*4,9,10+i*4,17,SAND)
		line(6+i*4,17,11+i*4,9,SAND)
	r(8,6,7,3,WOOD)
	r(8,6,6,1,STRAW)
	line(9,5,7,3,HONEY,2)
	line(12,5,15,2,GOLD,2)
	r(10,6,2,3,BUTTER)

func _hat() -> void:
	oval(12,15,10,5,WOOD)
	oval(12,14,10,5,HONEY)
	oval(12,14,9,4,GOLD)
	oval(12,10,6,6,OAK)
	oval(11,10,5,6,STRAW)
	oval(11,8,4,4,GOLD)
	r(8,6,5,1,BUTTER)
	for y: int in [7,9,15,17]:
		for x: int in range(7+y%3,18,3): dot(x,y,HONEY)
	r(6,11,12,3,RUST)
	r(6,11,10,2,RED)
	r(7,11,4,1,EMBER)
	r(16,11,4,4,WINE)
	r(17,11,2,3,RED)
	dot(17,12,BUTTER)

# Seawater has taken the bark off the fork. The milled timber and the
# hardwood log on the other hand still have their cut ends.
func _driftwood() -> void:
	line(4,17,16,10,WOOD,4)
	line(3,16,16,10,SILL,4)
	line(4,16,12,12,SHELL,3)
	line(11,12,19,5,TAN,3)
	line(10,13,19,5,SHELL,2)
	line(10,15,19,6,GREY)
	line(11,14,18,15,GREY,3)
	line(11,14,19,14,SHELL,2)
	line(9,14,6,8,SILL,3)
	line(8,13,6,8,IVORY)
	line(4,17,12,12,SAND)
	line(11,12,19,4,IVORY)
	r(4,18,3,1,WOOD)
	r(17,15,4,1,TAN)
	dot(13,12,BARK)
	dot(6,17,WHITE)
	dot(20,5,LIME)

func _heartwood() -> void:
	line(4,10,13,4,BARK,8)
	line(7,13,15,7,LINE,6)
	oval(16,9,5,6,WOOD)
	line(5,10,14,4,CLAY,4)
	line(6,10,14,4,OAK)
	line(10,11,18,6,HONEY)
	line(12,16,20,11,WOOD)
	line(13,16,18,13,CLAY)
	oval(9,15,6,6,BARK)
	oval(8,15,5,5,HONEY)
	oval(8,15,4,4,RUST)
	oval(8,15,3,3,TAN)
	oval(7,15,1,2,WOOD)
	r(4,12,2,2,BUTTER)
	line(11,16,12,18,BARK)
	dot(15,5,STRAW)

func _scale_and_line() -> void:
	for i:int in 3:
		var x:=13+i*2
		oval(x,9+i*2,3,5,AIR)
		oval(x,9+i*2,2,4,TEAL)
		r(x-2,7+i*2,1,3,TINT)
	line(15,14,10,19,MINT)
	line(10,19,5,17,BLUE)
	for j:int in 10:
		var half:=mini(4,mini(j+1,10-j))
		r(8-half,7+j,2*half+1,1,BLUE)
		r(8-half,7+j,half+1,1,FOAM if j>3 else MINT)
		if half>2:r(8,7+j,half,1,SEA)
	line(4,11,7,14,TINT)
	line(7,14,11,11,TINT)
	spark(7,9,WHITE)
	spark(15,5,GOLD)

func _resting_gull() -> void:
	# Resting in a folded cloth, wing tucked in.
	oval(12,17,9,4,DEEP)
	oval(12,16,9,3,BLUE)
	oval(11,16,8,2,FOAM)
	oval(12,13,7,4,SHELL)
	line(14,14,20,11,SLATE,2)
	line(15,13,20,10,IVORY)
	oval(10,12,5,4,IVORY)
	oval(8,9,4,4,WHITE)
	oval(8,7,3,2,HAZE)
	r(2,9,4,2,STRAW)
	r(2,10,2,1,EMBER)
	r(6,8,2,1,INK)
	oval(14,12,4,3,FOG)
	oval(14,11,3,2,HAZE)
	line(14,9,12,13,WHITE,2)
	r(6,16,10,2,BLUE)
	r(5,16,7,1,MINT)
	r(14,18,4,1,FOAM)
	dot(7,19,TEAL)

func _fresh_resin() -> void:
	oval(12,17,8,3,WOOD)
	oval(12,15,9,4,HONEY)
	oval(12,14,8,3,BUTTER)
	oval(12,14,7,2,RUST)
	oval(11,14,6,1,EMBER)
	r(6,17,11,1,CLAY)
	r(7,16,3,1,LIME)
	oval(12,10,4,4,RUST)
	for k:int in 6:r(12-k/2,3+k,k+1,1,STRAW)
	oval(11,10,3,3,TANGERINE)
	r(10,7,2,3,GOLD)
	dot(10,9,WHITE)
	dot(14,13,GOLD)
	spark(17,7,GOLD)

func _cellar_wine() -> void:
	r(9,3,7,9,WINE)
	r(10,4,2,6,RED)
	r(8,3,9,3,RUST)
	r(9,3,6,2,VERMILION)
	r(10,2,5,1,STRAW)
	r(10,5,4,1,GOLD)
	oval(12,14,7,6,PLUM)
	r(5,13,15,7,INK)
	oval(11,14,6,5,WINE)
	r(6,13,12,6,WINE)
	r(7,11,2,4,PINK)
	r(8,10,1,2,BLUSH)
	r(5,17,15,2,HONEY)
	r(6,17,10,1,BUTTER)
	r(8,12,9,5,STUCCO)
	r(12,11,2,7,RED)
	r(10,13,5,3,RED)
	pip(13,14,GOLD,LIME)
	r(6,20,13,1,COAL)

func _shell_meal() -> void:
	oval(12,15,8,6,DEEP)
	oval(11,14,7,6,TEAL)
	r(4,16,16,4,BLUE)
	r(5,17,14,2,AIR)
	line(9,10,6,4,TEAL,3)
	line(13,9,15,4,AIR,3)
	r(8,5,7,4,FOAM)
	r(8,7,9,2,HONEY)
	r(9,7,6,1,LIME)
	oval(11,14,5,3,STRAW)
	oval(11,13,5,3,LIME)
	for x:int in [8,11,14]:line(11,16,x,12,TAN)
	r(9,16,5,1,WHITE)
	spark(18,5,GOLD)

func _hatchling() -> void:
	oval(12,14,7,7,ROOT)
	oval(12,10,6,7,LEAF)
	oval(11,11,6,7,GREEN)
	oval(11,9,5,6,SPRIG)
	oval(10,9,4,5,TIP)
	oval(12,13,4,4,SEA)
	oval(11,13,3,3,MINT)
	r(8,6,3,3,LIME)
	dot(9,6,WHITE)
	r(7,11,1,2,TINT)
	dot(10,13,DEEP)
	dot(13,13,DEEP)
	r(8,18,7,1,GREEN)
	r(6,19,4,1,STRAW)
	r(14,19,3,1,STRAW)
