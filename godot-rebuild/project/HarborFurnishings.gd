extends "res://HarborInk.gd"
## Ten kinds of household pieces grouped into ten coordinated finishes.
const FINISHES := [WHEAT, OCEAN, TERRA, JUNIPER, PEWTER,
	[LINE,WINE,Color("95526b"),Color("ba7686"),PINK,BLUSH,IVORY],
	[INK,ROOT,LEAF,GREEN,SPRIG,TIP,LIME],
	[INK,LINE,BARK,WOOD,CLAY,OAK,LIGHT],
	[INK,NAVY,Color("2c446e"),PLUM,IRIS,Color("738fe0"),TINT],
	[LINE,WOOD,OAK,TAN,LIGHT,STUCCO,WHITE]]
var tone: Array
var style: int

func picture(index: int) -> Texture2D:
	canvas(24,24,index)
	style = index/10
	tone = FINISHES[style]
	match index%10:
		0: _seat(true)
		1: _table()
		2: _cabinet()
		3: _lamp()
		4: _mat()
		5: _vase()
		6: _painting()
		7: _clock()
		8: _screen()
		9: _seat(false)
	return cutout()

func _box(x: int,y: int,sx: int,sy: int) -> void:
	r(x,y,sx,sy,tone[1])
	r(x,y,sx-1,sy-1,tone[3])
	r(x,y,sx-1,1,tone[5])
	r(x,y+1,1,sy-2,tone[4])

func _legs(x: int,top: int) -> void:
	for xx: int in [x,21-x]:
		_box(xx,top,3,21-top)
		if style%2: r(xx-1,19,4,1,tone[2])
		else: r(xx,top+2,3,1,tone[4])

func _seat(back: bool) -> void:
	_legs(6,15)
	r(9,17,6,1,tone[2])
	if back:
		_box(6,4,3,11)
		_box(15,4,3,11)
		for j: int in range(2):
			if style%2: _box(10+j*3,5,2,7)
			else: _box(8,6+j*3,9,2)
		_box(6,3,12,3)
		if style%3==0: _box(9,2,6,3)
		_box(5,12,14,4)
		r(7,12,9,2,tone[4])
	else:
		oval(12,12,8,4,tone[1])
		oval(12,11,8,4,tone[3])
		oval(12,10,7,3,tone[5])
		oval(12,10,5,2,tone[4])
		if style%2: r(8,10,9,1,tone[6])
		else: _box(10,9,5,3)

func _table() -> void:
	_legs(4,12)
	_box(6,12,12,3)
	if style%2: _box(6,17,12,2)
	if style%3==0:
		oval(12,10,9,5,tone[1])
		oval(12,9,9,5,tone[3])
		oval(11,8,8,4,tone[5])
		oval(11,8,6,3,tone[4])
	else:
		_box(2,7,20,6)
		_box(4,5,16,3)
		r(3,7,17,3,tone[4])
		r(5,6,13,1,tone[6])
		if style%2: r(10,5,4,7,tone[2])
		else: r(4,9,15,1,tone[5])

func _cabinet() -> void:
	_legs(5,15)
	_box(4,4,16,15)
	_box(3,3,18,3)
	if style%2:
		for y: int in [6,10,14]:
			_box(6,y,12,4)
			r(11,y+1,2,1,GOLD)
	else:
		for x: int in [6,12]:
			_box(x,6,6,11)
			r(x+1,8,3,6,tone[2])
			r(x+2,8,2,5,tone[3])
		r(10,11,3,2,LINE)
		r(10,11,3,1,GOLD)

func _lamp() -> void:
	_box(7,19,10,3)
	_box(10,8,4,12)
	if style%2: oval(12,16,3,2,tone[2])
	r(11,11,1,8,GOLD)
	r(11,2,2,3,tone[2])
	for j: int in range(9):
		var span := 4+j/(2+style%2)
		r(12-span,4+j,span*2,1,tone[2])
		r(13-span,4+j,span*2-2,1,tone[4])
		r(14-span,4+j,span-1,1,tone[5])
	r(6,12,12,1,tone[1])
	r(8,13,8,1,BUTTER)
	r(16,12,1,4,OAK)
	dot(16,16,GOLD)

func _mat() -> void:
	for x: int in range(3,21,2):
		r(x,4,1,16,tone[2])
		dot(x,5,tone[5])
		if style%2: dot(x,19,tone[6])
	r(2,6,20,12,tone[1])
	r(3,7,18,10,tone[5])
	r(4,8,16,8,tone[3])
	for i: int in range(5):
		var a := absi(i-2)
		for x: int in [6,12,18]: r(x-2+a,9+i,5-2*a,1,tone[5])
		dot(12,9+i,tone[2])
	if style%2: r(3,15,18,1,tone[2])

func _vase() -> void:
	var slim := style%3
	r(9,4,6,15,tone[2])
	r(10,4,3,10,tone[4])
	_box(7,3,10,3)
	_box(8,19,8,2)
	oval(12,14,8-slim,6,tone[1])
	oval(11,13,7-slim,6,tone[3])
	oval(10,13,5-slim,5,tone[4])
	r(6+slim,12,12-2*slim,1,tone[5])
	if style%2:
		for x: int in [9,12,15]: dot(x,14,tone[6])
	else: r(7+slim,15,11-2*slim,1,tone[5])
	r(8+slim,10,2,2,tone[6])

func _painting() -> void:
	line(4,8,12,3,tone[1])
	line(19,8,12,3,tone[1])
	_box(2,6,20,14)
	r(4,8,16,10,tone[1])
	r(5,9,14,8,tone[5])
	oval(8+style%8,11,1,1,LIME)
	for x: int in range(5,19):
		var hill := clampi(5-absi(x-(15-style%5)),0,5)
		r(x,17-hill,1,hill,tone[3])
	r(5,15,14,2,BLUE)
	r(6+style%6,15,4,1,FOAM)

func _clock() -> void:
	_box(7,7,10,13)
	_box(5,18,14,3)
	r(9,10,6,8,tone[1])
	r(11,11,1,4,HONEY)
	oval(11+style%2,16,1,1,GOLD)
	oval(12,8,7,6,tone[1])
	oval(12,7,6,5,tone[4])
	oval(12,8,5,4,tone[2])
	oval(12,8,4,3,IVORY)
	r(12,6,1,3,LINE)
	line(12,8,14,9-style%3,LINE)
	dot(12,8,RUST)

func _screen() -> void:
	for j: int in range(3):
		var x := 3+6*j
		var top := 3 if j==1 else 5
		_box(x,top,6,17-top)
		r(x,17,1,4,tone[1])
		r(x+1,top+2,4,11,tone[5])
		r(x+2,top+2,2,10,tone[6])
		r(x,16,6,1,tone[2])
		line(x+2,15,x+3,9+j,tone[3])
		r(x+1,11+j,2,2,tone[4])
		if style%2: r(x+3,8+j,2,3,tone[4])
	r(20,17,1,4,tone[1])
