extends "res://VillageKit.gd"
## Clam beds sit in the sand. Oyster trestles stand above it, and a long
## seaweed line sags between stakes. The two deep sites carry marker floats.
## One 32x23 cell, sole at (16,18) for every state. Only fronds move.
enum Gear { CLAM, OYSTER, WEED, POT, LONGLINE }

func make(kind: int, stage: int, variant: int, frame: int) -> Image:
	canvas(32,23,variant)
	match kind:
		Gear.CLAM: _bed(stage)
		Gear.OYSTER: _rails(stage)
		Gear.WEED: _rope(stage,frame)
		Gear.POT,Gear.LONGLINE: _floats(kind==Gear.POT,stage)
	return img

func _stake(x: int, bottom: int, high: int, trim: Color, lean := 0) -> void:
	r(x-3,bottom,7,1,GREY)
	r(x-1,bottom+1,4,1,SILL)
	line(x-1,bottom-2,x-1+lean,bottom-high,WOOD,3)
	line(x,bottom-2,x+lean,bottom-high,OAK)
	r(x-1,bottom-2,3,2,BARK)
	x+=lean
	var y := bottom-high
	r(x-1,y,3,1,STUCCO)
	r(x-1,y+1,2,1,HONEY)
	r(x-2,y+2,5,2,trim)
	r(x-2,y+2,3,1,IVORY)
	dot(x-2,y+3,TAN)

func _bed(stage: int) -> void:
	# A low oval of combed sand and a shell-white tag on the back stake.
	var side := 1 if salt%2==0 else -1
	var x := 15+7*side
	for j: int in range(4):
		var y := 12+2*j
		var width := 14-j%3*3
		var start := 8+j%2*2
		r(start,y,width,1,Color("c5b189"))
		r(start+1,y+1,width-3,1,SAND)
		dot(start-2,y,TAN)
	r(12,20,8,1,LIGHT)
	r(11,19,3,1,IVORY)
	_stake(x,15,7+salt%3,TEAL,side)
	r(x-3*side-1,10-salt%3,4,2,IVORY)
	dot(x-2*side,10-salt%3,BLUE)
	dot(15-8*side,17,OAK)
	if stage==0: return
	for j: int in range(stage+1):
		var xx: int = 15+[-4,3,-1,1][j]*side
		var yy := 16+int([0,1,-3,2][j])
		r(xx-2,yy,5,1,WOOD)
		r(xx-2,yy-1,4,1,TAN)
		r(xx-1,yy-2,3,2,SHELL)
		dot(xx-1,yy-2,WHITE)
		dot(xx+1,yy-1,FOG)
		if stage==3: r(xx,yy-3,2,1,LIME)

func _rails(stage: int) -> void:
	var slant := salt%3-1
	var y := 9+int(salt==2)
	_stake(7,17-slant,10,TEAL,-1)
	_stake(24,17+slant,10,TEAL,1)
	for x: int in range(4,28):
		var yy := y+roundi(float(x-15)*slant/10)
		r(x,yy,1,3,BARK)
		dot(x,yy,LIGHT if x%6 else OAK)
		dot(x,yy+1,CLAY)
		if x in [6,8,23,25]: r(x,yy,1,3,IVORY)
	for i: int in range(3):
		var x := 10+i*5
		var yy := y+2+(i-1)*slant
		if stage==0:
			if i!=(salt%3): continue
			r(x,yy,1,4,WOOD)
			r(x+3,yy,1,3,WOOD)
			r(x+1,yy+3,3,1,TAN)
			continue
		r(x+1,yy,1,5+stage,WOOD)
		for j: int in range(stage):
			var xx := x+(i+j)%2
			var top := yy+1+j*2
			r(xx-1,top,4,3,DEEP)
			r(xx,top,3,2,SLATE)
			r(xx-1,top,2,1,SHELL)
			dot(xx,top,WHITE)
			dot(xx+2,top+1,FOAM)

func _rope(stage: int, frame: int) -> void:
	var left := 6+salt%3
	var right := 8-salt%2
	var drop := 3 if stage==0 else 2
	for x: int in range(4,28):
		var u := (x-4)/23.0
		var y := roundi(lerpf(left,right,u)+drop*4*u*(1-u))
		r(x,y,1,2,WOOD)
		dot(x,y,LIGHT)
	_stake(5,18,20-left,RUST,-1)
	_stake(26,18,20-right,RUST,1)
	for j: int in range(4):
		var x := 8+j*5
		var u := (x-4)/23.0
		var y := roundi(lerpf(left,right,u)+drop*4*u*(1-u))
		if j in [0,3]:
			r(x-1,y-1,4,3,RUST)
			r(x,y-2,2,4,EMBER)
			r(x-1,y-1,3,1,BUTTER)
		if stage==0: continue
		var size := 1+stage*2+j%2
		for d: int in range(size):
			var sway := roundi(sin(.5*d+j*2+frame*TAU/6.)*float(d)/size)
			var xx := x-1+sway
			r(xx,y+2+d,3,1,ROOT)
			r(xx,y+2+d,2,1,LEAF if j%2 else GREEN)
			if d%3==0: dot(xx,y+2+d,SPRIG)
		r(x-1,y+1,3,1,GREEN)

func _floats(pot: bool, stage: int) -> void:
	var c := VERMILION if pot else BLUE
	var lit := TANGERINE if pot else MINT
	r(8,18,17,1,TEAL)
	r(5,19,8,1,FOAM)
	r(20,19,6,1,MINT)
	if not pot:
		line(5,17,26,15,DEEP)
		for x: int in [5,25]:
			oval(x,15,2,2,TEAL)
			r(x-1,14,3,2,LIME)
	if pot and stage>0:
		r(9,14,13,5,DEEP)
		for x: int in range(10,22,3):
			line(x,15,x+2,18,AIR)
		r(9,14,12,1,FOAM)
	oval(15,15,5,3,LINE)
	oval(15,14,4,3,c)
	r(12,12,4,2,lit)
	r(11,14,9,1,IVORY)
	r(15,5,2,7,WOOD)
	r(15,5,1,5,HONEY)
	r(16,5,7,4,lit if stage>0 else c)
	r(17,5,6,1,LIME)
	if stage>1: r(17,7,3,1,WHITE)
	if stage==3: r(14,4,3,2,GOLD)
