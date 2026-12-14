extends "res://VillageKit.gd"
## Local wear is painted once, before paths. Grass, stubble and planting
## marks never depend on the viewer or on where a passerby happens to be.
const STUBBLE := [
	[Color("798849"),Color("afb44e"),Color("d5bc72"),Color("ebd68a")],
	[Color("697d42"),Color("9baf4e"),Color("bdbe69"),Color("ead988")],
	[Color("985f38"),Color("c28642"),Color("dea657"),Color("f0c879")],
	[Color("91a2b6"),Color("b5bfbd"),Color("d6dede"),Color("f8f6ed")]
]
const MOSS := [Color("4b773c"),Color("4c8243"),Color("9a753a"),Color("c7ddd9")]
const SOIL := [Color("b78b53"),Color("b99658"),Color("b77440"),Color("afada4")]
const EDGE := [
	["home",Vector2(-39,4),12],["home",Vector2(18,-3),10],
	["shop",Vector2(-10,-2),18],["saloon",Vector2(17,2),7],
	["hall",Vector2(-32,3),20],["hall",Vector2(14,3),16],
	["museum",Vector2(-32,3),17],["museum",Vector2(13,2),22],
	["smith",Vector2(10,2),18],["movie",Vector2(-31,0),17],
	["movie",Vector2(13,0),12],["carpenter",Vector2(-23,1),12],
	["joja",Vector2(-29,2),15],["miner_court",Vector2(-22,3),14],
	["sail_court",Vector2(-20,2),12],["herb_court",Vector2(10,2),12],
	["book_court",Vector2(-20,0),14],["barn",Vector2(10,1),13]
]

func lay(ground: Image, geometry: Dictionary, farm: Array, quarter: int, world_seed: int) -> void:
	img=ground
	w=ground.get_width()
	h=ground.get_height()
	season=quarter
	salt=world_seed
	var points: Dictionary={}
	for group: String in ["landmarks","building_bases"]:
		var rows: Variant=geometry.get(group)
		if not rows is Array: return
		for b: Variant in rows:
			if b is Dictionary and b.get("pos") is Vector2 and b.pos.is_finite():
				points[b.get("id","")]=b.pos
	# Dirt around shed doors and the forge is more compacted than under
	# fruit trees. No paint enters the water or crosses the dry seawall.
	for row: Array in [
		["home",0,2,26,9,.58],["shop",-16,2,33,9,.67],["coop",4,3,19,10,.82],
		["barn",-1,2,28,11,.79],["boatyard",0,28,19,13,.47],
		["saloon",6,2,33,14,.7],["smith",0,6,39,13,.86],
		["carpenter",0,3,24,10,.9],["mine",6,2,36,14,.84],
		["quarry",-4,2,20,15,.95],["miner_court",0,3,22,9,.68],
		["sail_court",0,1,25,9,.56],["book_court",0,2,24,8,.46],
		["herb_court",0,4,25,8,.66],["movie",0,0,30,8,.65]
	]:
		if not points.has(row[0]):continue
		_wear(points[row[0]]+Vector2(row[1],row[2]),Vector2(row[3],row[4]),row[5])
	for piece: Array in EDGE:
		if not points.has(piece[0]): continue
		_retaining_wall(Vector2i((points[piece[0]]+piece[1])*2.),piece[2]*2)
	_workyard(points)
	_field(farm)

func _wear(p:Vector2,radius:Vector2,strength:float) -> void:
	var c:=Vector2i(p*2.)
	var ext:=Vector2i(radius*2.)
	var lo:=maxi(400,c.y-ext.y)
	var hi:=mini(h-1,c.y+ext.y)
	for y:int in range(lo,hi,2):
		var dy:=(y-c.y)/float(ext.y)
		for x:int in range(maxi(0,c.x-ext.x),mini(w-1,c.x+ext.x),2):
			var dx:=(x-c.x)/float(ext.x)
			var d:=dx*dx+dy*dy
			if d>1.:continue
			var k:=C._hash(x/2,y/2,salt)
			var gap:=(k%15-7)*.047+(C._hash(x/7,y/6,7)%7-3)*.053
			var alpha:=strength*clampf(1.2-1.45*d+gap,0.,1.)
			if alpha<.08:continue
			var shade:Color=SOIL[season].lerp(STUBBLE[season][2],(k%6)*.11)
			var color:=img.get_pixel(x,y).lerp(shade,alpha)
			r(x,y,2,1+k%2,color)
			if k%11==1: r(x,y+1,1+k%3,1,color.lerp(STUBBLE[season][3],.38))

func _retaining_wall(start: Vector2i, length: int) -> void:
	var x:=start.x
	var end:=start.x+length
	var y:=start.y
	while x<end-2:
		var k:=C._hash(x,y,salt)
		var size:=mini(5+k%7,end-x)
		var rise:=6+(k/61)%3
		var top:=y-rise
		r(x,top,size,rise,Color("575046"))
		r(x,top+1,size-1,rise-2,SILL if k%4 else GREY)
		r(x,top+1,size-1,2,HAZE if season==3 else SHELL)
		r(x+1,top+1,size-3,1,WHITE if season==3 else IVORY)
		r(x,top+4,1,2,SHELL)
		r(x+size-2,y-3,1,2,GREY)
		r(x,y-1,size,1,MOSS[season])
		if k%3!=0:
			r(x,y-3,3,3,MOSS[season])
			dot(x+1,y-4,STUBBLE[season][2])
		x+=size

func _field(farm: Array) -> void:
	if farm.size()!=48: return
	var a:=Vector2(INF,INF)
	var b:=-a
	for tile: Variant in farm:
		if not tile is Dictionary or not tile.get("pos") is Vector2 or not tile.pos.is_finite(): return
		a=a.min(tile.pos)
		b=b.max(tile.pos)
	if b-a!=Vector2(56,40): return
	var start:=Vector2i(a*2.)-Vector2i(6,6)
	if start.x<0 or start.y<0 or start.x+124>=w or start.y+92>=h:return
	# Six low strips of cut grass, a trodden aisle at the gate and a
	# shallow ditch. Cultivated squares paint over this, never vice versa.
	var colors:Array=STUBBLE[season]
	for j:int in range(92):
		var row:=(j+2)%16
		for i:int in range(124):
			var edge:=mini(mini(i,123-i),mini(j,91-j))
			var k:=C._hash(i/3,j/2,salt)
			var aisle:=absi(i-62+roundi(1.65*sin(j*.078)))
			var tone:=1 if row<5 or row>=12 else 2
			if row in [1,2,13,14]: tone=0
			var worn:=aisle<=2+k%3 or edge<2 or j==4
			var color:Color=SOIL[season] if worn else colors[tone]
			var strength:=(.39 if edge>2 else .25)+.08*(k%4)
			if worn:strength+=.18
			if season==3:strength*=.71
			var x:=start.x+i
			var y:=start.y+j
			var base:=img.get_pixel(x,y)
			dot(x,y,base.lerp(color,strength))
	for i:int in range(235):
		var k:=C._hash(i,18,salt)
		var x:=start.x+3+k%118
		var y:=start.y+4+(k/197)%86
		if absi(x-start.x-62)<6:continue
		r(x,y,2+k%3,1,colors[0] if k%4 else colors[2])
		r(x+1,y-1,1,1,colors[3])
		if k%3:dot(x+3,y-1,colors[2])

# A soft track worn between the pasture, the drying yard and the apiary.
# Both empty stakes and finished workshop tools share the same ground.
# It is baked beneath the real roads and never marks a hard footstep.
func _workyard(points: Dictionary) -> void:
	for key: String in ["hive","tapper","keg","jar","mushroom_box","recycle"]:
		if not points.has(key): continue
		var p: Vector2=points[key]
		_wear(p+Vector2(0,1),Vector2(10.,6.5),.97)
		var centre := Vector2i(p*2.)
		for i: int in 15:
			var n := C._hash(centre.x,i,salt)
			var x := centre.x+n%36-17
			var y := centre.y+(n/39)%13-5
			var ink: Color=STUBBLE[season][1 if n%2 else 3]
			r(x,y,1+n%3,1,ink)
			if n%4==1: dot(x+1,y+1,MOSS[season])
		if key=="hive" or key=="tapper": continue
		# Two stones, offset at each workstation.
		for j: int in 2:
			var n := C._hash(j,centre.x,salt)
			var x := centre.x-10+j*10+n%3
			var y := centre.y+4+(n/7)%3
			oval(x+3,y,4,2,GREY)
			oval(x+3,y-1,4,2,SILL)
			r(x+1,y-2,6,1,SHELL if season!=3 else WHITE)
			dot(x,y-1,IVORY)
	if points.get("keg")!=Vector2(184,334) or points.get("recycle")!=Vector2(232,334): return
	# Curves are interrupted by pockets of clover rather than a square plot.
	for i: int in 16:
		var p:=Vector2(158.+5.4*i,319.+minf(19.,i*3.)+1.7*sin(i*.72))
		_wear(p,Vector2(7.,4.5),.54)
	for j: int in 6:
		var p:=Vector2(179.+j*.8,314.+j*4.)
		_wear(p,Vector2(4.5,5.),.51)
	for i: int in 42:
		var n:=C._hash(i,703,salt)
		var x:=349+n%130
		var y:=651+(n/127)%6 if i%2==0 else 684+(n/71)%6
		if x<370 and i%2==0:continue
		r(x,y,3,1,MOSS[season])
		r(x+1,y-2,1,2,STUBBLE[season][2])
		if n%3==0: r(x+2,y-2,2,1,STUBBLE[season][3])
