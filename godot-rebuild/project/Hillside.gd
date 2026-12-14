extends "res://VillageKit.gd"
## Out by the headland. The lamp and blue mineral seam carry through to
## the first chamber of the grotto. The coach faces back towards the town.
const SNOW := Color("e8f1f5")
const FROST := Color("cbdfea")
const ROCKS := [INK,COAL,STONE,SLATE,FOG,HAZE]
const LICHEN := [ROOT,LEAF,GREEN,SPRIG,TIP]
const COPPER := [BARK,WOOD,CLAY,HONEY,STRAW]
const ICE := [STONE,SLATE,FOG,FROST,SNOW]

func make(key: String) -> Image:
	match key:
		"mine": _adit()
		"cart": _cart()
		"bus": _bus()
		"stone": _stone()
		"pool": _pool()
		_: return null
	return img

func _boulder(cx: int, floor_y: int, rx: int, rise: int, moss: bool) -> void:
	var saltines := C._hash(cx,rx,floor_y)
	var lean := float(saltines%7-3)*.065
	var plant: Array = ICE if season==3 else COPPER if season==2 else LICHEN
	for i: int in range(-rx,rx+1):
		var x := cx+i
		var t := float(i)/rx
		var k := C._hash(x/2,rx,saltines)
		var top := floor_y-roundi(rise*(1.-pow(absf(t-lean),2.)*.73)*(.97-.026*(k%3)))
		var base := floor_y-roundi(t*t*rise*.12)
		if base<=top+1: continue
		r(x,top,1,base-top+1,COAL)
		for y: int in range(top+1,base):
			var z := float(y-top)/(base-top)
			var face := t+.37*z
			var crease := fposmod(y*.105+x*.031,1.)
			var shade := 3 if face<.29 else 2
			if face>.80: shade=1
			if z<.19 and face<.54: shade+=1
			if z>.78: shade-=1
			if crease>.84 and z>.16: shade-=1
			if crease<.16 and face<0.: shade+=1
			if C._hash(x,y,saltines)%27==5: shade+=1
			if i==-rx or i==rx: shade=0
			dot(x,y,ROCKS[clampi(shade,0,5)])
		if i> -rx and i<rx and t<.75:
			dot(x,top+1,HAZE if t<0 else FOG)
		if moss and absf(t)<.83:
			var lip := clampi(2+k%3+int(1.3*cos(t*7.+cx*.53)),1,base-top)
			r(x,top+1,1,lip,plant[1])
			r(x,top,1,maxi(1,lip-2),plant[3] if t<.2 else plant[2])
			if k%4: dot(x,top-1,plant[4])

func _vein(x: int,y: int,dx: int,n: int) -> void:
	for i: int in range(n):
		var xx := x+roundi(dx*i/float(n))
		var wr := 1 if i>n-3 else 2
		r(xx-wr,y-i,wr*2+1,1,NAVY)
		r(xx-wr+1,y-i,wr*2-1,1,TEAL)
		dot(xx-wr+1,y-i,MINT if i>1 else SEA)
		if i>n*.5: dot(xx,y-i,SEA if i<n-2 else WHITE)

func _adit() -> void:
	canvas(92,68,37)
	oval(46,61,44,6,COAL)
	# Bedded slate in offset shelves, clear of the walking line.
	for shelf: Array in [[46,51,33,47],[27,47,15,30],[62,49,18,36],[67,53,15,33],[20,60,14,29],[76,62,13,25],[11,64,11,19]]:
		_boulder(shelf[0],shelf[1],shelf[2],shelf[3],true)
	r(22,24,49,40,INK)
	r(29,30,35,32,COAL)
	r(31,32,31,28,NAVY)
	r(34,35,25,24,COAL)
	r(36,37,21,22,INK)
	for j: int in range(9):
		r(32-j,57+j,29+j*2,1,[COAL,STONE,STONE,SLATE,SLATE,GREY,GREY,SILL,GREY][j])
	for side: int in [-1,1]:
		line(46+side*4,54,46+side*11,65,COAL,2)
		line(46+side*4,54,46+side*11,65,SLATE)
		timber(44+side*15,30,4,29,true)
		var x := 42+side*20
		timber(x,22,8,43,true)
		for y: int in [30,53,59]:
			r(x-1,y,10,4,INK)
			r(x-1,y,9,2,STONE)
			r(x,y,5,1,FOG)
			dot(x+2,y+1,GOLD)
		line(x+1,36,44+side*9,24,LINE,5)
		line(x+1,36,44+side*9,24,OAK,3)
		line(x+1,36,44+side*9,24,HONEY)
	timber(15,20,63,8)
	r(17,21,58,1,TAN)
	r(20,23,39,1,CLAY)
	for x: int in [19,65]:
		r(x,19,6,10,COAL)
		r(x+1,19,4,8,STONE)
		r(x+1,19,2,8,SLATE)
		dot(x+2,24,GOLD)
	# Keystone carries a small octagonal tide crystal.
	oval(46,24,7,7,INK)
	oval(46,24,6,6,HONEY)
	oval(46,24,5,5,DEEP)
	for j: int in range(7):
		var dx := mini(j,6-j)
		r(46-dx,21+j,2*dx+1,1,BLUE)
		r(46-dx,21+j,dx+1,1,MINT if j<=3 else SEA)
	r(45,22,1,3,WHITE)
	_boulder(17,66,13,14,false)
	_boulder(6,65,6,9,true)
	_boulder(73,66,12,12,true)
	_boulder(85,66,6,8,false)
	_vein(75,56,-4,9)
	_vein(77,56,1,12)
	_vein(80,56,5,8)
	# One lit lantern on the timber portal.
	r(35,28,1,8,WOOD)
	oval(35,39,5,6,INK)
	oval(35,39,4,5,CLAY)
	r(32,35,7,8,EMBER)
	r(33,36,5,7,STRAW)
	r(34,36,2,5,WHITE)
	r(31,34,9,2,LINE)
	r(31,42,9,2,BARK)
	r(32,42,7,1,HONEY)
	for i: int in range(3):
		var x := 62+i*3
		var v := 20+i*4
		for j: int in range(v):
			var px := x+roundi(sin(j*.64+i))
			dot(px,13+j,ROOT)
			if j%3==1: r(px,13+j,3,1,SPRIG if season!=3 else FROST)

func _wheel(cx: int, cy: int, radius: int) -> void:
	oval(cx,cy,radius,radius,INK)
	oval(cx,cy,radius-1,radius-1,COAL)
	oval(cx,cy,radius-2,radius-2,STONE)
	oval(cx,cy,radius-3,radius-3,SILL)
	oval(cx,cy,maxi(1,radius-4),maxi(1,radius-4),BARK)
	dot(cx-1,cy-1,BUTTER)
	dot(cx,cy,GOLD)

func _cart() -> void:
	canvas(34,28,91)
	timber(2,20,30,4)
	_wheel(8,23,4)
	_wheel(25,23,4)
	_boulder(19,13,11,10,false)
	_vein(10,12,2,9)
	_vein(13,10,-4,6)
	for y: int in range(9,21):
		var i := (y-9)/4
		r(1+i,y,32-2*i,1,INK)
		r(2+i,y,30-2*i,1,STONE)
		r(3+i,y,16-i,1,SLATE)
		if y%4==0: r(3+i,y,27-2*i,1,COAL)
	timber(0,8,34,4)
	for x: int in [6,24]:
		r(x,8,4,14,INK)
		r(x+1,8,2,13,WOOD)
		dot(x+1,10,GOLD)
		dot(x+1,18,GOLD)
	r(6,12,5,7,COAL)
	r(7,13,3,4,HONEY)
	r(7,13,1,3,BUTTER)

func _stone() -> void:
	canvas(18,20,19)
	_boulder(8,18,8,16,false)
	_boulder(13,19,4,10,true)
	_boulder(4,19,4,9,false)
	_vein(8,14,-2,8)
	_vein(9,14,2,6)

func _bus() -> void:
	canvas(96,56,43)
	# The roof rack sits just behind the name board and its rain hood.
	for x: int in [26,48,78]:
		r(x,6,2,11,COAL)
	for box: Array in [[24,4,15,OAK],[41,2,18,VERMILION],[60,5,17,TEAL]]:
		var px: int = box[0]
		var py: int = box[1]
		var size: int = box[2]
		r(px+4,py-2,6,4,COAL)
		r(px,py,size,12-py,LINE)
		r(px+1,py+1,size-2,11-py,box[3])
		r(px+1,py+1,size-2,1,LIGHT)
		for xx: int in [px+3,px+size-4]:
			r(xx,py,2,12-py,BARK)
			dot(xx,py+3,GOLD)
	r(22,9,58,3,NAVY)
	r(23,9,56,1,FOG)
	for x: int in range(26,79,7): r(x,7,2,5,COAL)
	# Stepped corners, cream over marine blue and a vermilion pinstripe.
	for j: int in range(39):
		var x := 4+maxi(0,15-j)/3+maxi(0,6-j)*2
		var right := 92-maxi(0,6-j)
		var yy := 11+j
		if j>35:
			x+=j-35
			right-=j-35
		r(x,yy,right-x,1,INK)
		if j==0 or j==38: continue
		var body := SAND if j<24 else SEA if j<29 else TEAL if j<34 else DEEP
		if j<3: body = IVORY
		if j==23: body = VERMILION
		r(x+1,yy,right-x-2,1,body)
		r(x+1,yy,25,1,SUN.get(body,body))
		if j>3: r(right-4,yy,3,1,SHADE.get(body,body))
	# Sloped, split driver's windscreen with long diagonal sky reflections.
	for j: int in range(16):
		var x := 10-j/4
		r(x,17+j,24-x,1,NAVY)
		if j==0 or j==15: continue
		r(x+1,17+j,22-x,1,BLUE if j<9 else TEAL)
		r(x+2,17+j,2,1,FOAM)
		if j<9: r(20-j/2,17+j,3,1,AIR)
		if j==1: r(x+1,18,22-x,1,DEEP)
	line(12,31,19,28,NAVY)
	r(4,26,6,2,INK)
	r(2,22,4,7,INK)
	r(3,23,2,5,FOG)
	# Side windows, seats, pale curtains and two brass catches.
	for i: int in range(4):
		var xx := 44+i*11
		r(xx,18,10,15,BARK)
		r(xx+1,19,8,13,NAVY)
		r(xx+1,20,8,10,TEAL)
		r(xx+2,20,5,6,BLUE)
		line(xx+6,20,xx+2,25,AIR)
		r(xx+1,20,2,6,STRAW if i%2==0 else LIGHT)
		r(xx+1,20,1,4,IVORY)
		r(xx+3,27,5,4,DEEP)
		r(xx+4,27,3,1,SILL)
		r(xx+1,32,8,1,WHITE)
		dot(xx+4,36,BUTTER)
	# Folding entry door.
	r(25,17,18,31,INK)
	for xx: int in [26,34]:
		r(xx,18,8,29,DEEP)
		r(xx+1,19,6,26,TEAL)
		r(xx+1,20,5,12,NAVY)
		r(xx+2,21,3,10,AIR)
		r(xx+2,21,2,7,FOAM)
		r(xx,34,7,1,STRAW)
		r(xx+1,37,5,7,SEA)
	r(24,46,20,3,COAL)
	r(25,46,18,1,FOG)
	r(25,48,18,1,GOLD)
	r(9,33,14,7,IVORY)
	r(8,33,16,2,TANGERINE)
	r(10,35,12,1,GOLD)
	r(13,37,8,4,COAL)
	r(14,38,6,1,FOG)
	for i: int in [8,23]:
		oval(i,38,3,3,BARK)
		oval(i,38,2,2,GOLD)
		oval(i-1,37,1,1,WHITE)
	r(2,43,23,4,INK)
	r(3,43,21,2,FOG)
	r(4,43,10,1,WHITE)
	r(88,34,4,9,RUST)
	r(88,35,3,4,EMBER)
	r(87,44,7,2,INK)
	r(87,44,6,1,FOG)
	r(2,45,23,1,STONE)
	for cx: int in [18,76]:
		oval(cx,47,8,7,INK)
		_wheel(cx,48,7)
		r(cx-5,40,11,1,GOLD)
	# Three white gulls on the side panel.
	for offset: Vector2i in [Vector2i(49,39),Vector2i(56,41),Vector2i(61,38)]:
		r(offset.x,offset.y,2,1,IVORY)
		dot(offset.x+2,offset.y+1,IVORY)
		r(offset.x+3,offset.y,2,1,IVORY)
	r(13,13,76,2,HONEY)
	r(14,13,73,1,BUTTER)
	r(34,11,28,11,LINE)
	r(35,12,26,9,STRAW)
	r(36,13,24,7,DEEP)
	if season==3:
		r(11,13,20,1,FROST)
		r(65,12,18,2,SNOW)

func _pool() -> void:
	canvas(52,28,576)
	var cold := season==3
	oval(26,15,25,12,ROOT if not cold else SLATE)
	oval(26,14,25,12,STONE)
	oval(26,13,24,11,SILL)
	for i: int in range(21):
		var a := TAU*i/21
		var px := roundi(26+22*cos(a))
		var py := roundi(13+10*sin(a))
		var k := C._hash(i,17,11)
		oval(px,py,3,3,STONE)
		oval(px,py-1,3,2,GREY)
		oval(px-1,py-2,2,1,FROST if cold else SILL if k%2 else SHELL)
		if k%3==1: dot(px-2,py-2,SNOW if cold else IVORY)
	oval(26,12,20,9,NAVY)
	oval(26,13,19,8,TEAL)
	oval(26,14,17,7,BLUE)
	oval(28,14,14,6,SEA if not cold else AIR)
	oval(31,14,10,5,AIR if not cold else FOAM)
	for i: int in range(13):
		var k := C._hash(i,2,54)
		var x := 15+k%22
		var y := 9+(k/19)%8
		r(x,y,2+k%4,1,MINT if k%3 and not cold else FOAM)
	for t: Array in [[16,10,3],[21,8,4],[12,13,3],[36,16,4],[32,18,3]]:
		var x: int = t[0]
		var y: int = t[1]
		oval(x,y+1,t[2],2,DEEP)
		oval(x,y,t[2],2,GREEN if not cold else FROST)
		r(x-2,y-1,3,1,TIP if not cold else SNOW)
		r(x,y+1,2,1,TEAL)
	if not cold:
		for t: Vector2i in [Vector2i(15,9),Vector2i(35,15)]:
			oval(t.x,t.y,3,1,WINE)
			r(t.x-1,t.y-2,3,3,BLUSH)
			r(t.x-3,t.y-1,6,1,WHITE)
			dot(t.x,t.y,GOLD)
	for i: int in range(7):
		var x := 7+i
		var y := 7-(i*7)%5
		r(x,y,1,12-y,ROOT)
		dot(x,y,GOLD if not cold else SNOW)
		r(x+1,y+1,1,4,SPRIG if not cold else FROST)
