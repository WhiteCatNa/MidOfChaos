extends "res://HarborInk.gd"
## Harbour catchbook. Entries 0–44 follow FishName order. Keep the head
## pointing left so a carried fish can be recognized at ten pixels high.
## These profiles are half heights, starting at the snout and ending at the
## tail joint. The fins sit behind the body, the gill and pectoral in front.
const CARP := [1,2,3,3,4,5,5,5,5,5,5,4,4,3,2,2,1]
const DISK := [1,3,4,5,6,6,7,7,7,7,6,6,5,4,3,2,1]
const PERCH := [2,3,4,4,4,5,5,5,5,4,4,3,3,3,2,1,1]
const SHOAL := [0,1,2,2,3,3,3,3,3,3,3,3,2,2,2,1,1]
const PIKE := [0,0,1,1,2,2,3,3,4,4,4,4,3,3,2,2,1]
const CAT := [2,3,4,4,4,4,4,4,4,3,3,3,2,2,2,2,1]
const PUFF := [1,3,5,6,7,7,8,8,8,8,7,7,6,5,4,2,1]
const RIBBON := [1,2,3,3,3,3,3,2,2,2,2,2,2,2,1,1,0]
const RAY := [0,2,4,5,7,8,9,9,8,7,5,4,3,2,2,1,1]
const GLASS := [NAVY,TEAL,AIR,TINT,WHITE]
const COPPER := [BARK,RUST,EMBER,TANGERINE,BUTTER]
const CORAL := [WINE,RUST,VERMILION,PINK,BLUSH]
const BRASS := [WOOD,OAK,STRAW,GOLD,LIME]
const JADE := [DEEP,LEAF,SEA,MINT,LIME]
const SMOKE := [NAVY,STONE,SLATE,FOG,IVORY]
const LAGOON := [NAVY,TEAL,BLUE,FOAM,TINT]
const EBONY := [INK,NAVY,DEEP,BLUE,FOAM]
const VIOLET := [INK,PLUM,IRIS,PINK,TINT]

func picture(index: int) -> Texture2D:
	canvas(24,24,index)
	match index:
		0: _body(CARP,COPPER,GOLD)
		1: _body(DISK,[ROOT,TEAL,SLATE,HAZE,SAND],FOAM)
		2: _body(PERCH,[NAVY,LEAF,GREEN,SPRIG,BUTTER],GOLD)
		3: _body(SHOAL,LAGOON,IVORY)
		4: _body(DISK,[LINE,BARK,TAN,BLUSH,IVORY],BLUSH)
		5: _body([1,2,3,3,4,4,4,4,4,4,4,3,3,3,2,1,1],GLASS,FOAM)
		6: _body(DISK,CORAL,GOLD)
		7: _body(RIBBON,EBONY,BLUE)
		8: _body(PUFF,BRASS,STRAW)
		9: _body(PIKE,SMOKE,SILL)
		10: _body(PERCH,CORAL,EMBER)
		11: _body([0,0,1,1,1,2,2,2,2,2,2,2,2,2,1,1,1],JADE,MINT)
		12: _body(CAT,EBONY,SLATE)
		13: _body(CARP,COPPER,VERMILION)
		14: _body(PERCH,[INK,ROOT,LEAF,SEA,SHELL],SEA)
		15: _body(CAT,[LINE,WOOD,GREY,SILL,SAND],TAN)
		16: _body(SHOAL,[TEAL,AIR,FOAM,TINT,WHITE],TINT)
		17: _body(CAT,[PLUM,SLATE,HAZE,TINT,WHITE],HAZE)
		18: _body(DISK,EBONY,IRIS)
		19: _body(PERCH,LAGOON,TINT)
		20: _body(SHOAL,VIOLET,MINT)
		21: _body(CARP,[PLUM,SLATE,FOAM,TINT,WHITE],TINT)
		22: _body(RIBBON,[INK,LINE,RUST,EMBER,TANGERINE],EMBER)
		23: _body(CAT,[ROOT,LEAF,GREY,SILL,SAND],GREEN)
		24: _ray()
		25: _body(CAT,BRASS,HONEY)
		26: _body(CARP,COPPER,VERMILION)
		27: _body(CARP,[ROOT,LEAF,GREEN,STRAW,LIME],SPRIG)
		28: _body(DISK,JADE,PINK)
		29: _body(PERCH,[INK,NAVY,PLUM,IRIS,BLUSH],GOLD)
		30: _body(DISK,LAGOON,AIR)
		31: _body(DISK,[RUST,VERMILION,EMBER,GOLD,BUTTER],TANGERINE)
		32: _body(RIBBON,[WINE,RED,PINK,BLUSH,LIME],BLUSH)
		33: _body(PERCH,BRASS,EMBER)
		34: _body(CARP,LAGOON,MINT)
		35: _body(CAT,[WOOD,OAK,TAN,SAND,IVORY],LIGHT)
		36: _body(PIKE,[ROOT,LEAF,GREEN,TIP,LIME],GREEN)
		37: _body(SHOAL,JADE,MINT)
		38: _body(PERCH,CORAL,TANGERINE)
		39: _body([0,1,1,2,2,2,2,3,3,3,3,4,4,3,2,2,1],LAGOON,STRAW)
		40: _body(CARP,[INK,NAVY,TEAL,AIR,MINT],GOLD)
		41: _body(PERCH,[NAVY,STONE,SLATE,HAZE,IVORY],GOLD)
		42: _body(RIBBON,[INK,PLUM,NAVY,BLUE,MINT],FOAM)
		43: _body(PERCH,VIOLET,IRIS)
		44: _skeleton()
		45: _body(DISK,[BARK,WOOD,OAK,HONEY,LIGHT],EMBER)
		46: _worm()
		47: _body(CARP,GLASS,SEA)
		48: _jar()
		49: _tin()
		_: return null
	return cutout()

func _body(profile: Array, p: Array, fin: Color) -> void:
	var eel := profile == RIBBON
	var needle := profile == PIKE or salt == 11
	var eye_x := 8 if needle else 5
	var eye_y := 15 if eel else 12 if salt in [3,5,11,20,37,39] else 11
	if not eel: _fins(profile,p,fin)
	for i: int in range(profile.size()):
		var x := i+2
		var radius: int = profile[i]
		var y := 12
		if eel: y = [15,15,15,15,15,15,14,13,11,9,8,8,9,10,11,11,10][i]
		if salt in [3,5,20,37,39]: y += clampi((8-i)/5,-1,1)
		if salt==11: y += clampi((8-i)/4,-2,2)
		var lower := maxi(1,radius-1) if radius > 0 else 0
		r(x,y-radius,1,radius+lower+1,p[1])
		r(x,y-radius+1,1,radius,p[2])
		r(x,y+1,1,lower,p[3])
		if radius > 1:
			r(x,y+maxi(1,lower-1),1,mini(2,lower),p[4])
			if i in [5,6,7,8,9,11]: dot(x,y-radius+1,p[3])
		_flank(x,y,radius,lower,p)
	if eel:
		line(17,11,20,9,p[1],2)
		line(18,11,21,9,fin)
		r(20,6,2,4,p[2])
		r(19,4,2,4,p[2])
		line(19,3,17,3,fin,2)
		dot(20,5,p[3])
		dot(21,8,p[3])
		line(17,3,16,4,p[1])
		# Each eel leaves a different contour in the curl of its tail.
		if salt == 7: line(13,8,14,6,BLUE)
		if salt == 22:
			line(10,7,12,4,EMBER,2)
			r(12,2,1,3,GOLD)
			r(17,7,1,2,TANGERINE)
		if salt == 32: spark(14,4,BLUSH)
		if salt == 42: _lightning()
	_eye(eye_x,eye_y,salt in [18,20,29,40,42,43])
	if not needle:
		r(2,eye_y+2,2,1,p[0])
		dot(2,eye_y+1,p[4])
	if profile not in [RIBBON,SHOAL] and salt not in [5,11,39]:
		var gx := eye_x+3
		line(gx-1,eye_y-2,gx,eye_y-1,p[1])
		r(gx,eye_y,1,3,p[1])
		dot(gx-1,eye_y+3,p[1])
		if salt not in [13,18,21,34,40,43]:
			line(gx+1,13,gx+3,15,p[0],2)
			line(gx+1,13,gx+3,14,fin,2)
			r(gx+1,13,3,1,p[4])
	_marks(p,fin)

func _eye(x: int, y: int, lit := false) -> void:
	r(x-1,y-1,3,3,INK)
	dot(x-1,y-1,WHITE)
	dot(x+1,y-1,BUTTER if lit else INK)
	dot(x+1,y,STRAW if lit else WHITE)
	dot(x+1,y+1,GOLD if lit else IVORY)

func _fins(profile: Array, p: Array, c: Color) -> void:
	if profile in [CARP,DISK,CAT,PUFF]:
		for i: int in range(5):
			var span := i+1 if profile != PUFF else 1+i/2
			if i==4: span -= 1
			r(17+i,12-span,1,2*span+1,p[0])
			r(17+i,12-span,1,2*span,c)
			if i > 1: dot(17+i,13,p[1])
		if salt in [0,6,13,21,26,28,40]:
			line(18,11,22,6,c)
			line(19,13,22,17,c)
			line(19,10,21,8,p[4])
			line(19,14,21,15,p[4])
		if salt in [12,23,25]:
			r(20,8,2,8,p[1])
			r(20,9,2,5,c)
	else:
		for i: int in range(5):
			var y := 12-i
			r(18+i,y-1,1,3,p[1])
			r(18+i,22-y,1,3,p[0])
			dot(18+i,y-1,c)
			dot(18+i,23-y,c)
		if salt == 9:
			r(21,6,2,3,SLATE)
			dot(22,5,HAZE)
		if salt == 39:
			r(21,5,2,3,STRAW)
			line(22,16,21,18,GOLD,2)
			line(14,14,17,16,GOLD)
		if salt in [3,11,39]:
			r(21,9,1,6,p[2])
			r(20,9,1,6,c)
	if profile == PERCH or salt in [13,45]:
		for j: int in range(4):
			var x := 8+j*2
			var y := 4+j/2
			line(x,y+5,x+2,y,p[0],2)
			line(x,y+4,x+2,y,c)
			dot(x+2,y,p[4])
		line(15,10,18,7,p[1],2)
	elif salt in [15,17]:
		for i: int in range(3):
			line(7+i*4,8+i,9+i*4,6+i,p[0],2)
			line(7+i*4,8+i,9+i*4,6+i,c)
	elif profile != PUFF and salt not in [18,40]:
		var top := 12-int(profile[7])-2
		line(8,top+3,12,top,p[0],2)
		r(11,top+1,3,3,c)
		line(9,top+2,12,top,c)
		if profile == CARP: line(13,top,15,top+3,p[1])
	var bottom := 12+int(profile[7])-1
	if profile in [CARP,DISK,PERCH]:
		line(11,bottom-1,13,bottom+2,p[1],2)
		line(11,bottom-1,14,bottom+1,c,2)
		r(8,bottom,2,2,c)
	if salt == 8:
		for n: int in range(4):
			var x := 5+n*3
			r(x,11-int(profile[x-2]),1,2,p[0])
			r(x+1,11+int(profile[x-1]),1,2,TAN)
		dot(15,5,OAK)
		dot(16,18,SAND)

func _flank(x: int, y: int, top: int, bottom: int, p: Array) -> void:
	if x <= 4 or x >= 18: return
	match salt:
		0,1,27,28:
			if x > 8 and top >= 3:
				if x%3 == 1: dot(x,y-1,p[1])
				if x%3 == 2: dot(x,y,p[1])
				if x%3 == 0: dot(x,y-1,p[4])
				if top > 4 and x%3 == 0: dot(x,y-3,p[4])
				if bottom > 3 and x%3 == 0: dot(x,y+2,p[2])
		2,14,19,29,33:
			if x >= 8 and (x%3==0 or (salt==19 and x%3==1)):
				r(x,y-top,1,top,WHITE if salt==19 else p[0])
			if salt == 2: dot(x,y,GOLD)
			if salt == 14: dot(x,y+1,DEEP)
		3,5,11,20,39:
			if x > 6: dot(x,y,LIME if salt==39 else WHITE)
			if x in [8,11,14]:
				if salt==5: r(x,y-2,2,2,NAVY)
				if salt==20: dot(x,y-1,MINT)
		4,6,31:
			if x>8 and x%2==1: dot(x,y-top+2,p[4])
			if salt == 31 and x%3 == 1: dot(x,y-1,GOLD)
			if salt == 6 and x in [10,11,14]: dot(x,y-2,WINE)
		7,22,32,42:
			if salt == 22:
				dot(x,y,GOLD)
				if x in [8,12,15]: r(x,y-1,1,3,TANGERINE)
			elif salt == 42:
				dot(x,y,BUTTER)
			else: dot(x,y-top+1,FOAM if salt==7 else WHITE)
		8:
			if x%3 == 0:
				dot(x,y-2,BARK)
				dot(x-1,y-3,WOOD)
				if top > 6: dot(x,y-5,OAK)
			dot(x,y+1,BUTTER)
		9:
			if x > 7 and x%3 == 0:
				r(x,y-top,2,2,IVORY)
				dot(x+1,y-top,SLATE)
			if x > 9: dot(x,y,SHELL if x%2==0 else FOG)
		10:
			if x<8: r(x,y-top,1,top+2,LEAF)
			if x>=8 and x%3 == 1: dot(x,y-top+1,NAVY)
		12,15,17,23,25,35,36,45:
			if x > 7 and x%3==0:
				r(x,y-top+1,1,2,p[1])
				dot(x+1,y,p[4])
			if salt == 36 and x > 9: dot(x,y,ROOT)
			if salt == 45 and x in [7,10,13,16]:
				r(x,y-2,2,2,BARK)
				dot(x-1,y+1,WOOD)
				dot(x,y+2,WOOD)
		16:
			dot(x,y-1,WHITE)
			if x%2==0: dot(x,y,FOAM)
		18:
			if x >= 8 and x%2==1: dot(x,y+1,MINT)
		21:
			if x >= 9:
				dot(x,y,WHITE)
				if x%3==0: r(x,y-2,1,5,WHITE)
		26:
			if x in [6,7,10,11,12,15,16]:
				r(x,y-top+1,1,top+bottom,IVORY)
				if x%3 == 1: r(x,y-top+2,1,top,WHITE)
			if x in [8,9,13,14]: dot(x,y-top+1,VERMILION)
		30:
			if x >= 8 and x%3==0:
				r(x,y-3,1,3,FOAM)
				dot(x-1,y-1,WHITE)
		38:
			if x in [7,8,9,13,14,15]:
				r(x,y-top+1,1,top+bottom,WHITE if x%3!=0 else INK)
			elif x in [6,12]: r(x,y-top+1,1,top+bottom,WINE)
		41:
			if x > 8: r(x,y-top+1,1,2,GOLD if x%4 else STONE)
			if x >= 8: dot(x,y,HAZE if x%4!=2 else NAVY)
		43:
			if x>8 and x%2==1: dot(x,y-top+2,PINK)
		47:
			if x>7: dot(x,y,TEAL)

func _marks(p: Array, fin: Color) -> void:
	if salt in [0,15,26,27,28]:
		line(3,14,2,16,p[1])
		dot(3,17,p[1])
		if salt in [0,27]: line(4,15,5,18,p[2])
	elif salt in [12,23,25]:
		line(5,14,2,17,fin)
		line(2,17,3,20,fin)
		line(6,15,7,18,p[1])
		if salt in [12,25]: line(4,14,1,15,p[4])
	match salt:
		4:
			for x: int in [9,11,13,15]: line(11,12,x,7+(x-10)/2,BUTTER)
			r(10,12,3,1,SAND)
		6: line(6,7,9,6,GOLD)
		8:
			r(9,13,3,2,WOOD)
			dot(11,13,GOLD)
		9: r(2,12,4,1,HAZE)
		10: dot(7,9,SPRIG)
		11: r(1,14,5,1,GOLD)
		13:
			for i: int in range(4):
				line(8,13,13+2*i,18-i*2,LINE,2)
				line(8,13,13+2*i,18-i*2,EMBER)
				dot(13+2*i,18-i*2,BUTTER)
		15: r(6,15,1,3,IVORY)
		16: spark(15,7,FOAM)
		17:
			spark(10,9,FOAM)
			spark(15,12,FOAM)
		18:
			line(10,6,8,2,PLUM)
			r(4,2,5,1,IRIS)
			r(3,3,1,3,IRIS)
			oval(3,6,2,2,MINT)
			r(2,5,2,2,WHITE)
			r(2,13,6,2,INK)
			for x: int in [3,5,7]: dot(x,13,WHITE)
			r(8,15,3,1,IRIS)
		20:
			dot(9,13,MINT)
			dot(12,12,MINT)
			dot(15,11,MINT)
		21:
			line(7,13,3,20,TINT)
			line(10,13,7,19,WHITE)
		26:
			r(4,9,2,1,WHITE)
			dot(6,8,IVORY)
		28: line(4,14,7,14,PINK)
		29:
			oval(12,9,2,2,GOLD)
			oval(13,8,1,2,NAVY)
		31:
			oval(11,9,2,2,LIME)
			r(9,11,6,1,TANGERINE)
		34,40:
			line(8,13,11,10,WHITE,2)
			r(11,10,4,1,WHITE)
			r(14,11,1,2,WHITE)
			r(12,12,2,1,TINT)
			line(10,14,16,14,MINT)
			if salt==40:
				r(6,5,8,2,HONEY)
				r(6,4,8,2,GOLD)
				for x: int in [5,9,13]:
					r(x,2 if x==9 else 3,2,2,BUTTER)
					dot(x,1 if x==9 else 2,GOLD)
				r(9,5,2,1,RED)
				dot(6,4,WHITE)
				spark(18,4,BUTTER)
		35:
			for i: int in range(3): r(10+i*2,16,1,2,TAN)
		37:
			oval(6,6,1,1,SEA)
			dot(6,5,WHITE)
			dot(9,4,TINT)
		41:
			for i: int in range(3):
				r(8+3*i,4+i,3,4,STONE)
				r(8+3*i,4+i,3,2,HAZE)
				dot(8+3*i,6+i,SLATE)
		43:
			_crystal(8,8,3)
			_crystal(11,8,6)
			_crystal(14,9,4)
			_crystal(11,14,2)
			spark(16,4,PINK)
		45: r(2,14,4,1,EMBER)

func _lightning() -> void:
	line(13,2,8,6,GOLD,2)
	r(9,6,3,2,BUTTER)
	line(11,7,7,10,GOLD)
	dot(10,5,WHITE)
	line(17,13,14,16,FOAM)
	line(14,16,17,16,TINT)
	line(17,16,13,20,FOAM)

func _crystal(x: int, y: int, height: int) -> void:
	r(x-1,y-height+1,3,height,PLUM)
	r(x,y-height,2,height,IRIS)
	r(x,y-height+1,1,height-1,PINK)
	dot(x,y-height,WHITE)

func _ray() -> void:
	for i: int in range(17):
		var height: int = RAY[i]
		r(2+i,12-height,1,height*2+1,WOOD)
		r(2+i,13-height,1,height*2,TAN)
		r(2+i,14-height,1,height*2-2,HONEY)
		if i in [4,6,8,10,12]:
			dot(2+i,15-height,BUTTER)
			dot(2+i,10+height,BUTTER)
	line(7,12,19,12,WOOD,2)
	line(18,12,22,9,WOOD)
	line(20,10,21,10,GOLD)
	oval(8,12,5,2,OAK)
	r(6,12,9,1,LIGHT)
	_eye(6,10)
	_eye(6,14)

func _skeleton() -> void:
	_fins(SHOAL,SMOKE,SAND)
	r(5,11,15,3,LINE)
	r(6,12,14,1,LIME)
	for i: int in range(4):
		var x := 10+2*i
		line(x,12,x+2,7+i,WOOD)
		line(x,12,x+1,7+i,SAND)
		line(x,12,x+1,16-i,BUTTER)
	r(5,7,4,9,SHELL)
	oval(6,11,4,3,IVORY)
	r(4,8,3,2,WHITE)
	r(2,13,5,2,LINE)
	r(3,15,5,1,IVORY)
	oval(6,11,1,1,INK)
	dot(6,11,EMBER)
	dot(3,11,WOOD)
	for x: int in [2,4]: dot(x,13,WHITE)

func _worm() -> void:
	oval(12,17,10,3,CLAY)
	oval(12,16,10,3,LIGHT)
	r(8,13,10,3,WOOD)
	r(13,15,4,1,HONEY)
	for point: Vector2i in [Vector2i(7,16),Vector2i(8,13),Vector2i(11,11),Vector2i(14,11),
			Vector2i(16,9),Vector2i(16,6),Vector2i(14,5),Vector2i(11,5)]:
		var x := point.x
		var y := point.y
		oval(x,y,2,2,WINE)
		oval(x,y-1,2,1,PINK)
		r(x-1,y-2,2,1,BLUSH)
	line(10,5,6,3,RED)
	line(10,5,6,7,RED)
	r(17,16,3,1,BUTTER)
	dot(13,18,CLAY)
	dot(4,15,IVORY)

func _jar() -> void:
	r(5,5,14,16,DEEP)
	r(4,8,16,12,TEAL)
	r(5,8,14,11,FOAM)
	r(6,6,12,3,TINT)
	r(6,10,12,9,SEA)
	r(6,3,12,3,WOOD)
	r(6,3,11,2,HONEY)
	r(6,5,2,1,CLAY)
	r(5,6,13,1,WHITE)
	oval(12,14,4,4,WINE)
	oval(12,13,4,3,GOLD)
	oval(12,13,2,2,EMBER)
	r(12,13,2,2,BUTTER)
	line(11,14,9,16,BUTTER)
	dot(9,9,WHITE)
	r(5,9,1,7,WHITE)
	r(7,10,1,3,TINT)
	r(17,13,1,4,TINT)
	r(7,19,9,1,FOAM)
	spark(18,6,BUTTER)

func _tin() -> void:
	oval(11,16,9,4,NAVY)
	r(2,10,19,7,TEAL)
	r(3,10,16,7,SEA)
	r(5,16,13,2,SEA)
	r(8,16,6,3,MINT)
	oval(11,10,9,4,STRAW)
	oval(11,9,9,4,BUTTER)
	oval(11,9,8,3,LINE)
	for x: int in [6,10,14]:
		oval(x,8,2,2,VERMILION)
		r(x-1,7,2,2,EMBER)
		dot(x,7,GOLD)
		oval(x+2,10,2,1,TANGERINE)
		dot(x+1,10,BUTTER)
	spark(11,16,BUTTER)
	spark(18,5,GOLD)
