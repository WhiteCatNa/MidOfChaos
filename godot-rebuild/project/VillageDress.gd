extends "res://ShoreGait.gd"
## Outdoor layers share the same joint positions as the fair-weather clothes.
## Only an open umbrella needs a bigger canvas. Boots never move to make room.
enum Wear { EVERYDAY, SLICKER, UMBRELLA, WOOL }
var gear:=Wear.EVERYDAY
var dye:Array=OCEAN

static func dressed(id:int, season:int, weather:int) -> int:
	if season==3: return Wear.WOOL
	if weather<2: return Wear.EVERYDAY
	# Leave hands free for heavy work. In high wind everyone ties on a hood.
	if weather==2 and id in [1,4,7,8,12,13]: return Wear.UMBRELLA
	return Wear.SLICKER

func fit(id:int, style:int) -> void:
	gear=clampi(style,0,Wear.WOOL)
	match id:
		0,3,7,14: dye=WHEAT
		1,6,10,12,15: dye=TERRA
		4,11,13,16: dye=JUNIPER
		_: dye=OCEAN

func coat() -> void:
	var x:=7 if not side else 8
	var span:=10 if not side else 8
	if gear==Wear.SLICKER:
		# A short waxed cape. The storm flap trails the shoulders.
		for y:int in range(11,22):
			var wide:=mini((y-11)/3,2)
			r(x-wide-1,y,span+wide*2+2,1,INK)
			r(x-wide,y,span+wide*2,1,dye[4])
			r(x-wide,y,2,1,dye[5])
			r(x+span+wide-2,y,2,1,dye[3])
		# Folded lapels, an asymmetric pocket and a stitched hem keep the
		# coat from reading as a single block of colour at street scale.
		r(x-2,20,span+4,1,dye[6])
		r(x-2,22,span+4,1,INK)
		r(x,21,span-2,1,dye[3])
		r(x+1,16,1,4,dye[5])
		r(x+span-2,17,1,3,dye[3])
		r(x,16,3,2,dye[2])
		r(x,16,3,1,dye[5])
		if back:
			r(x-1,14,span+2,1,dye[2])
			r(x-1,13,span+2,1,dye[5])
			r(x+1,15,span-2,1,dye[5])
			for i:int in range(3):dot(x+3+i*2,17,dye[6])
		else:
			var seam:=14 if side else 11
			r(seam,13,1,8,dye[2])
			line(seam-3,12,seam,15,dye[3])
			line(seam-2,12,seam,14,dye[6])
			for y:int in [14,16,18]: dot(seam+1,y,IVORY)
		r(x+1,12,span-2,1,dye[2])
	elif gear==Wear.WOOL:
		# Thick, individually coloured collars and two dangling ends.
		var tail:=x+1 if side else x+span-4
		r(x-1,11,span+2,4,INK)
		r(x-1,12,span+2,2,dye[4])
		r(x,12,span-1,1,dye[6])
		r(x+1,14,span-3,1,dye[3])
		if not back or side:
			var sway:=int(walking and phase in [4,5,6,7])
			r(tail,14,4,5,dye[2])
			r(tail-sway,14,3,5,dye[4])
			r(tail-sway,16,3,1,dye[6])
			dot(tail-sway,19,dye[3])
			dot(tail+2-sway,19,dye[3])

func hat(id:int) -> void:
	if gear==Wear.SLICKER:
		# Straw hats have their own waterproof brim.
		if id in [0,9,10,15]: return
		for j:int in range(5):
			var a:=[3,5,7,8,8][j] as int
			r(12-a,j,a*2,1,INK)
			if j: r(13-a,j,a*2-2,1,dye[5 if j<=2 else 4])
		r(8,2,5,1,dye[6])
		r(4,4,16,1,dye[3])
		r(6,4,12,1,dye[5])
		r(10,4,3,1,dye[6])
		if back:
			oval(11,7,7,6,INK)
			oval(11,7,6,5,dye[4])
			r(7,4,3,5,dye[5])
			r(11,3,1,7,dye[3])
			r(8,11,7,1,dye[3])
		else:
			r(4,5,3,7,INK)
			r(5,5,2,6,dye[4])
			r(6,9,1,3,dye[5])
			if side:
				r(6,5,4,7,dye[4])
				r(7,5,1,5,dye[3])
				r(12,4,9,2,INK)
				r(12,4,8,1,dye[5])
			else:
				r(17,5,3,7,INK)
				r(17,5,2,6,dye[3])
				dot(17,10,dye[5])
	elif gear==Wear.WOOL and id in [2,3,5,6,11,14,16,17]:
		# Ribbed fisherman caps retain the colour of the owner's scarf.
		r(6,1,12,4,INK)
		r(8,0,8,2,INK)
		r(7,2,10,2,dye[4])
		r(9,1,6,1,dye[5])
		r(5,3,14,3,INK)
		r(6,3,12,2,dye[3])
		for i:int in range(6,18,2): r(i,3,1,2,dye[5])
		dot(8,3,dye[6])

# Raise the far hand and keep the shaft behind the head. The canopy has
# five stitched gores, with a shallow scallop between the tips of the ribs.
func canopy() -> Image:
	var body:=img
	canvas(40,40,200)
	var grip:=Vector2i(17 if side else 18,15+sink)
	var center:=21 if side else 20
	var top:=3
	line(center,top+1,grip.x+8,grip.y+13,LINE,2)
	line(center,top+1,grip.x+8,grip.y+12,HONEY)
	img.blend_rect(body,Rect2i(0,0,24,28),Vector2i(8,12))
	if not back:
		r(grip.x+8,24,2,grip.y-10,BARK)
		r(grip.x+8,24,1,grip.y-10,STRAW)
		dot(grip.x+8,30+sink,BARK)
		r(grip.x+7,grip.y+12,3,2,LIGHT)
		dot(grip.x+8,grip.y+12,IVORY)
	r(center-1,0,3,4,INK)
	r(center,1,1,3,HONEY)
	for i:int in range(-16,17):
		var u:=absi(i)
		var first:=top+roundi(8.*pow(float(u)/16.,1.7))
		var last:=15-mini(posmod(i,8),posmod(-i,8))/2
		var tone:=5 if i<0 and u<8 else 4 if u<8 or i<0 else 3
		r(center+i,first-1,1,last-first+2,INK)
		r(center+i,first,1,last-first,dye[tone])
		if u<15:dot(center+i,first,dye[5 if i>0 else 6])
		dot(center+i,last-1,dye[2])
		if u<=14: dot(center+i,last-3,IVORY)
	for i:int in [-16,-8,0,8,16]:
		line(center,top+1,center+i,14,dye[3 if i<=0 else 2])
		dot(center+i,14,GOLD)
	r(center-2,top,5,1,dye[6])
	return img
