extends "res://VillageKit.gd"
## The headland, channel and roofline share a fixed grid. All eight
## landmarks stay recognisable even with motion switched off.
const W := 288
const H := 108
const FPS := 12
const LOOP := 144
const SKYLINE := 65
const POINTS := [
	Vector2i(20,46),Vector2i(56,35),Vector2i(90,68),Vector2i(124,19),
	Vector2i(164,29),Vector2i(193,78),Vector2i(229,68),Vector2i(266,36)]
const LABELS := ["堤头老松","灯塔","帆船","双星","月亮","红浮铃","红瓦房","风向鱼"]
const KELP := Color("11243c")
const ABYSS := Color("11162c")
const VELVET := Color("1d203e")
const INDIGO := Color("282e56")
const LAPIS := Color("364977")
const ROSE := Color("a94e5d")
const PLUM := Color("653955")
const FROST := Color("b8dce1")
const ICE := Color("e0f1e4")
const FLAME := Color("ff9445")
const LIQUID := Color("458ca7")
const SKY := [
	[ABYSS,VELVET,INDIGO,LAPIS,Color("615686"),Color("8f6489"),Color("c38088"),Color("f4a983")],
	[ABYSS,KELP,NAVY,TEAL,BLUE,LIQUID,FOAM,FROST],
	[ABYSS,VELVET,Color("39284e"),Color("59355b"),Color("8a465b"),ROSE,Color("e5795e"),Color("f5a76b")],
	[ABYSS,INDIGO,LAPIS,Color("406c91"),Color("568ba7"),FOAM,FROST,ICE]]
const REFLECTION := [
	[LAPIS,Color("776895"),Color("c98698"),GOLD],
	[TEAL,LIQUID,FOAM,ICE],
	[PLUM,ROSE,Color("e5795e"),GOLD],
	[LAPIS,LIQUID,FROST,WHITE]]
var _cove: Image
var _bank: Image
var _t: int
var _phase: float

func paint(page: int, frame: int, revealed:=false) -> Image:
	var idx := clampi(page,0,3)
	if _cove==null or season!=idx:
		season=idx
		canvas(W,H,714+season)
		_nightfall()
		_shore()
		_cove=img
		canvas(W,H,1180+season)
		_pine()
		_roofs()
		_bank=img
	_t=posmod(frame,LOOP)
	_phase=TAU*float(_t)/LOOP
	img=_cove.duplicate()
	_shimmer()
	_beacon()
	if revealed: _passing()
	_sail()
	_bell()
	# The fish tail rocks on its pivot, behind the body on the ridge.
	for j:int in 10:
		var cy:=35+roundi(.17*j*sin(4.*_phase))
		var offset:=j/3
		r(271+j,cy-offset,1,3+2*offset,KELP)
		r(271+j,cy+1-offset,1,1+2*offset,EMBER if j%3 else HONEY)
	img.blend_rect(_bank,Rect2i(0,0,W,H),Vector2i.ZERO)
	_weather()
	if revealed: _arrival()
	else: _asleep()
	return img

func _passing() -> void:
	pass

func _asleep() -> void:
	pass

func _arrival() -> void:
	pass

func _star(x:int,y:int,f:Color,edge:Color,n:int) -> void:
	r(x-n,y,n*2+1,1,edge)
	r(x,y-n,1,2*n+1,edge)
	dot(x,y,f)

func _nightfall() -> void:
	var sky:Array=SKY[season]
	r(0,0,W,H,sky[0])
	for i:int in range(1,8):
		var middle:int=[0,11,22,32,41,49,55,60][i]
		for x:int in W:
			var y:=middle+roundi(1.5*sin(.05*x+.72*i)+1.35*sin(.037*x+4.1))
			var fuzz:=C._hash(x/3,i,940)
			r(x,y-(fuzz%3),1,8+fuzz%3,sky[i])
			if fuzz%4==0:dot(x,y-2,sky[i])
			r(x,y+5,1,SKYLINE-y,sky[i])
	# A ragged, diagonal stream of small stars. The guiding pair above
	# the gap in the cliffs is the only close pair of large, warm stars.
	for i:int in 468:
		var x:=C._hash(i,31,56)%W
		var y:=C._hash(i,21,66)%56
		if i>216:
			x=64+int(1.6*y)+C._hash(i,3,41)%44+C._hash(i,45,3)%33-38
		if Vector2i(x,y).distance_squared_to(POINTS[3])<142:continue
		if i>216 and i%4==1:
			r(x,y,2,1,sky[mini(5,1+y/11)])
		elif i%97==0:_star(x,y,ICE,FOAM,1)
		else:dot(x,y,[LAPIS,TEAL,LIQUID,FROST,FOAM][i%5])
	# Moon and its ridged craters.
	for i:int in range(4):
		var rad:=24-i*4
		var ink:Color=[sky[3],sky[4],sky[5],BUTTER][i]
		oval(164,29,rad,rad,ink)
	oval(164,29,11,11,LIME)
	oval(162,27,9,9,WHITE)
	oval(158,25,3,2,LIME)
	oval(166,31,2,2,BUTTER)
	r(163,32,3,1,BUTTER)
	oval(168,24,1,1,LIME)
	for i:int in 22:
		var x:=C._hash(i,0,91)%W
		var y:=38+C._hash(56,i,2)%23
		var length:=5+C._hash(i,3,7)%24
		var color:Color=sky[mini(7,3+(y-35)/7)]
		r(x,y,length,1,color)
		r(x+7,y-2,length/3,2,color)
		if i%2==0:r(x-7,y+1,13,1,sky[mini(7,4+(y-35)/7)])
	if season==3:
		# A soft curtain of polar light behind the crest, its ends fade
		# into open sky before reaching the edge of the moon's halo.
		for x:int in range(186,284):
			var k:=roundi(17.+sin(x*.074)*6.+sin(x*.13+.5)*3.)
			var length:=int(sin(PI*(x-186)/98.)*(9.+sin(x*.23)*4.+sin(x*.96)))
			for j:int in length:
				var light:=float(j)/length
				var pigment:Color=VELVET if k-length+j<=10 else INDIGO
				if x%11==0 and j>4:continue
				dot(x,k-length+j,[pigment,INDIGO,DEEP,TEAL,SEA][mini(4,int(light*5.))])
			if length>=5:r(x,k,1,1,MINT if x%3==0 else SEA)

func _shore() -> void:
	var wake:Array=REFLECTION[season]
	for bank:int in 3:
		for x:int in W:
			var ridge:=58+bank*4+roundi(3.*sin(.087*x+2*bank)+1.7*sin(.19*x+.6)+.9*cos(.43*x))
			if x>=142 and x<=185:ridge+=(23-absi(163-x))/3
			r(x,ridge,1,SKYLINE-ridge,[LAPIS,INDIGO,KELP][bank])
			if bank==0 and ridge<56 and season==3:r(x,ridge,1,1,FOAM)
	for i:int in 58:
		var x:=C._hash(i,9,2)%W
		if (x>70 and x<111) or (x>143 and x<184):continue
		var y:=63-C._hash(i,1,1)%3
		var z:=3+i%4
		r(x,y-1,z,SKYLINE-y+1,NAVY)
		r(x+1,y-2,z-2,1,NAVY)
		if i%2:dot(x+1,y,GOLD)
		if i%5==1:r(x+3,y,2,1,EMBER)
	for y:int in range(SKYLINE,H):
		var j:=y-SKYLINE
		r(0,y,W,1,[wake[1],wake[0],TEAL,DEEP,NAVY,KELP][mini(5,(j+3)/7)])
		for i:int in 18:
			var bits:=C._hash(i,j,salt)
			var x:=bits%W
			var ink:Color=[wake[1],wake[0],TEAL,DEEP,NAVY,KELP][clampi((j+3)/7+int(i%4)-2,0,5)]
			r(x,y,1+(bits>>4)%9,1,ink)
		if j%5!=2:
			var off:=int(C._hash(21,j,11)%5)-2
			var length:=7+int((j+5)%13)+j/3
			r(164-length/2+off,y,length,1,wake[1])
			r(162-length/3-off,y,length/2,1,wake[2])
			if j%2==0:r(164-length/4+off,y,length/3,1,wake[3])
		if j<32:
			r(55-j%4+int(sin(j*.86)*4),y,1+j%6,1,GOLD if j%4==0 else wake[1])
	# Stacked steps of the basalt headland.
	for i:int in 56:
		var x:=C._hash(0,i,23)%75
		var y:=57+C._hash(0,i,22)%11+maxi(0,x-55)/2
		var big:=2+i%7
		r(x,y,big,76-y,ABYSS if i%3 else KELP)
		r(x,y,big-1,1,LAPIS)
		if i%9==0:r(x+1,y+1,big/2,2,FOG)
	for i:int in 8:
		var x:=41+i*5
		r(x,74+i%3,4,1,FOAM if i%3==0 else BLUE)

func _shimmer() -> void:
	var wake:Array=REFLECTION[season]
	var extent:=1+roundi(1.+cos(3.*_phase))
	_star(119,17,WHITE,GOLD,extent)
	_star(129,20,WHITE,BUTTER,4-extent)
	for i:int in 11:
		var x:=8+(i*49)%263
		var y:=3+(i*17)%34
		if x>111 and x<188:continue
		if cos(3*_phase+i)<.12:continue
		_star(x,y,ICE,FOAM,1)
	for i:int in 83:
		var y:=65+C._hash(i,23,17)%42
		var pulse:=cos(4*_phase+i*.48)
		var x:=59+C._hash(i,127,11)%162+roundi(2.*pulse)
		if i%3==0:x=154+(i*19)%23+roundi(3.*pulse)
		var ink:Color=wake[2 if pulse>.48 else 1] if absi(164-x)<12 else (LIQUID if pulse>.4 else DEEP)
		if i%4==2 and pulse>.59:ink=WHITE if absi(164-x)<13 else wake[2]
		r(x,y,2+roundi(1.7*pulse)+i%4,1,ink)

# Narrow bands on water and haze, with separate blue and amber ramps.
# Keep the moon, stars and roof lights intact as highlights pass over them.
const COLD := [KELP,NAVY,DEEP,TEAL,BLUE,LIQUID,FOAM,FROST,ICE]
const WARM := [VELVET,INDIGO,LAPIS,Color("646081"),Color("967b8a"),Color("c7998c"),BLUSH,BUTTER,LIME]
const SILVER := [INDIGO,LAPIS,Color("46689a"),Color("5e849f"),Color("7ea4ad"),Color("a2c3bc"),FROST,ICE,WHITE]

func _wash(x:int,y:int,n:int,warm:bool)->void:
	if n<=0:return
	var ink:=img.get_pixel(x,y)
	var l:=ink.r*.29+ink.g*.56+ink.b*.15
	if l>.70:return
	var unit:=clampi(roundi((l-.12)*9.)+n,1,8)
	if warm:
		dot(x,y,WARM[unit] if season%2==0 else SILVER[unit])
	else:
		dot(x,y,COLD[unit])

func _beacon() -> void:
	# A quiet rotating light. Keep the single lantern legible in every frame.
	var width:=roundi(69.*sin(_phase*2.))
	if absi(width)>4:
		for i:int in range(5,absi(width)):
			var x:=56+i*signi(width)
			var m:=1+i/15
			var center:=35-roundi(i*(.07+.04*cos(_phase)))
			for y:int in range(center-m,center+m+1):
				if x<0 or x>=W:continue
				var edge:=1.-.5*absf(y-center)/m
				var light:=.64*pow(1.-i/69.,1.6)*edge
				var k:=roundi(8.*light)
				if k>0:_wash(x,y,k,true)
	for i:int in 24:
		var n:=4+i/10
		r(56-n,39+i,n*2+1,1,ABYSS)
		r(57-n,39+i,2*n-1,1,HAZE if i%12<7 else ROSE)
		r(57-n,39+i,n-1,1,WHITE if i%12<7 else VERMILION)
		r(56+n-3,39+i,3,1,SLATE if i%12<7 else PLUM)
	for y:int in [44,54]:
		r(54,y,2,3,NAVY)
		dot(54,y,GOLD)
	r(49,38,15,2,KELP)
	r(51,30,11,9,KELP)
	r(52,32,9,5,FLAME)
	r(53,32,6,5,GOLD)
	r(54,33,4,3,WHITE)
	r(56,21,1,9,ABYSS)
	r(57,22,6,2,VERMILION)
	dot(56,21,BUTTER)
	for y:int in 5:
		r(55-y,26+y,3+2*y,1,KELP)
		r(55-y,26+y,1+y,1,ROSE)
	for x:int in [49,51,61,63]:r(x,36,1,3,NAVY)
	if absf(sin(_phase*2.))<.5:_star(56,34,WHITE,LIME,4)
	r(49,62,15,4,KELP)
	r(48,61,16,1,FOG)
	r(53,58,3,4,ABYSS)
	dot(54,59,GOLD)
	r(45,68,22,1,NAVY)
	r(53,65,4,6,INDIGO)
	dot(58,67,FOG)

func _sail() -> void:
	var x:=90+roundi(1.5*cos(_phase))
	var y:=80+roundi(sin(_phase*4.))
	for i:int in range(2,17,2):
		r(x-7+(i+_t/6)%7,y+i,13-i/3,1,TEAL)
		r(x-1+roundi(sin(i+_phase)*3.),y+i,i%3+1,1,FOAM if i%6==0 else LIQUID)
	r(x-1,y-29,2,27,KELP)
	r(x,y-29,1,25,FOG)
	for i:int in 8:
		var tail:=y-29+roundi(.15*i*sin(5.*_phase-.50*i))
		r(x+1+i,tail,1,2,ROSE)
		if i<5:dot(x+1+i,tail+1,VERMILION)
	dot(x,y-30,GOLD)
	for i:int in 19:
		var belly:=sin(i*PI/18.)*sin(3.*_phase-i*.11)
		var d:=1+roundi(sqrt(float(i))*2.6+belly*1.75)+i/5
		r(x-d-1,y-25+i,d,1,KELP)
		r(x-d,y-25+i,d-2,1,FROST)
		r(x-d,y-25+i,d/3,1,WHITE)
		if i>7:r(x-d+2,y-25+i,1,1,FOAM)
		if i>2:
			r(x+1,y-25+i,i/2+1,1,KELP)
			r(x+1,y-25+i,i/2,1,FOAM)
	r(x-12,y-7,24,2,KELP)
	r(x+4,y-9,8,5,KELP)
	r(x+5,y-8,6,2,GOLD)
	dot(x+8,y-8,VELVET)
	for i:int in 5:
		r(x-17+i,y-5+i,34-2*i,1,[KELP,WOOD,PLUM,VELVET,KELP][i])
	r(x-14,y-4,23,1,HONEY)
	r(x-12,y,24,1,LIQUID)
	_star(x-12,y-8,WHITE,GOLD,1)

func _bell() -> void:
	var x:=193+roundi(sin(_phase*2.))
	var y:=83+roundi(1.33*cos(_phase*5.))
	oval(x,y+1,9,1,FOAM)
	oval(x,y+1,7,1,TEAL)
	r(x-6,y-3,13,4,KELP)
	r(x-5,y-3,11,2,VERMILION)
	r(x-3,y-3,4,1,GOLD)
	for j:int in [-3,3]:
		r(x+j,y-12,1,10,KELP)
	r(x-2,y-11,5,4,WINE)
	r(x-1,y-11,3,4,GOLD)
	r(x-2,y-8,5,1,BUTTER)
	dot(x,y-7,WHITE)
	r(x-4,y-13,9,2,WINE)
	r(x-3,y-14,7,2,VERMILION)
	r(x-2,y-15,5,2,FLAME)
	_star(x,y-16,WHITE,LIME,1)
	for j:int in 5:
		r(x-2+j%2,y+3+j*2,4-j/2,1,ROSE if j%2 else HONEY)

func _pine() -> void:
	# Only the old stone just below the fork stays bare.
	for i:int in 34:
		var x:=C._hash(i,12,salt)%65-9
		var y:=70+int(i%6)+x/5
		var span:=9+i%7
		r(x,y,span,H-y,KELP)
		r(x,y,span,1,LAPIS)
		r(x+1,y+1,span-1,2,INDIGO)
		r(x+1,y+1,span-2,1,STONE)
	for x:int in range(1,72):
		var y:=76+x/5
		if x%4!=0:r(x,y-3,2,6,DEEP)
		if x%7==1:r(x+2,y-1,2,2,FOAM)
		if season==3:r(x,y,1,2,FROST)
	for i:int in 3:
		r(22-i*2,68+i,15+i*3,7-i,INDIGO)
	r(22,68,14,1,FOG if season!=3 else FROST)
	r(36,69,3,1,SLATE)
	r(25,70,9,1,LAPIS)
	for j:int in 5:
		r(0,82+j*6,66+5*j,1,ABYSS)
		for i:int in 7:
			var x:=12*i-6*((j+1)%2)
			r(x,83+j*6,1,5,ABYSS)
			r(x+1,83+j*6,9+i%2,1,DEEP)
			if (i+j)%3==0:r(x+3,84+j*6,3,1,LAPIS)
	for j:int in 5:
		r(0,78+j*4,37+12*j,3,VELVET)
		r(0,78+j*4,37+12*j,1,SLATE if season!=3 else ICE)
		r(0,79+j*4,37+12*j,1,STONE)
		for i:int in range(13):
			var at:=i*7+2*(j%2)
			if at<37+12*j:r(at,78+j*4,1,2,NAVY)
	# The gnarled trunk and windward branch catch the moon.
	line(3,75,13,56,ABYSS,6)
	line(12,58,5,43,ABYSS,5)
	line(9,52,30,43,ABYSS,3)
	line(3,75,14,58,PLUM,2)
	line(14,58,12,49,PLUM,2)
	line(16,55,27,48,VELVET,2)
	line(17,58,12,72,SLATE)
	line(26,45,32,42,SLATE)
	for j:int in 7:
		line(10,71,5*j-6,77,ABYSS,2)
	for k:Vector3i in [Vector3i(7,31,14),Vector3i(21,37,17),Vector3i(31,42,11),Vector3i(13,50,17),Vector3i(28,53,10),Vector3i(1,60,11)]:
		_bough(k.x,k.y,k.z)
	for i:int in 33:
		var x:=C._hash(73,i,4)%83
		var y:=102+C._hash(37,i,4)%5
		line(x,y,x+3,y-6-i%6,DEEP,2)
		line(x+1,y,x+3,y-6-i%6,BLUE)
		line(x,y,x-3,y-4,TEAL)
		if i%3==0:r(x+3,y-9-i%5,2,3,[ROSE,SEA,STRAW,FOAM][season])
		if season==0 and i%3!=0:_star(x,y-i%6,BLUSH,ROSE,1)
		if season==2:r(x-1,y-4-i%5,1,2,TANGERINE)
		if season==3:r(x+1,y-4-i%3,2,1,FROST)
	for i:int in range(45,77,7):
		var y:=82+(i-45)/3
		r(i,y,2,10,ABYSS)
		r(i,y,2,1,TAN)
		if i<73:line(i,y+3,i+6,y+5,INDIGO)

func _bough(x:int,y:int,radius:int) -> void:
	for j:int in 2*radius:
		var u:=j-radius
		var gap:=C._hash(x,j,29)
		var loft:=1+roundi((1.-absf(float(u)/radius))*6.)
		var top:=y-loft-int(gap%3)
		var height:=y-top
		r(x+u,top,1,height,KELP)
		r(x+u,top,1,height/2,DEEP)
		r(x+u,top,1,1,TEAL if season!=3 else ICE)
		if j%4==1:r(x+u,top-1,1,1,[LIQUID,SEA,ROSE,FROST][season])
		if gap%3==0:r(x+u,y,1,2,ABYSS)
		if u>1 and j%2==1:r(x+u,top+1,2,1,BLUE if season!=3 else FROST)

func _roofs() -> void:
	# Harbour street and reflected windows.
	for i:int in 8:
		var x:=211+i*10
		var y:=59+(i*7)%6
		r(x,y,12,20,KELP)
		r(x+2,y+3,3,5,GOLD)
		r(x+5,y+2,1,9,WOOD)
		r(x-2,y-2,16,2,ABYSS)
		for j:int in 6:
			r(x+3-j%3,81+j*3,2+j%3,1,HONEY if j%3 else GOLD)
	# A fish turns on the ridge.
	r(265,28,2,35,ABYSS)
	r(265,40,1,19,GOLD)
	r(255,44,23,1,ABYSS)
	r(256,43,6,1,FOG)
	r(276,43,3,1,GOLD)
	oval(266,27,2,2,PLUM)
	r(265,25,2,2,GOLD)
	r(262,30,7,4,ABYSS)
	r(263,31,5,3,TANGERINE)
	oval(265,36,10,5,ABYSS)
	oval(265,36,9,4,TANGERINE)
	r(256,36,9,2,GOLD)
	r(262,33,6,1,BUTTER)
	r(260,34,2,2,ABYSS)
	dot(260,34,WHITE)
	for i:int in range(264,271,3):
		r(i,35,1,3,ROSE)
		r(i-1,36,1,2,BUTTER)
	# The roof is red clay in all four seasons.
	r(218,66,78,42,ABYSS)
	r(220,72,67,35,PLUM)
	r(243,58,44,42,KELP)
	for i:int in 5:
		var x:=223+i*15
		r(x,81,13,20,KELP)
		r(x+1,82,11,17,ROSE)
		r(x+2,83,9,4,FLAME)
		r(x+2,87,9,10,STRAW if i!=2 else WINE)
		r(x+5,86,2,12,WOOD)
		r(x+1,93,10,1,WOOD)
	for i:int in 24:
		var x:=221-i/2
		var y:=54+i
		r(x,y,80+i,1,INK)
		r(x+2,y,78+i,1,[PLUM,ROSE,ROSE,WINE][i%4])
		for j:int in 13:
			var at:=x+2+j*6
			dot(at,y,FLAME if i%4==0 else EMBER if i%4==1 else PLUM)
			dot(at+4,y,LINE)
			if i%4==1:r(at+1,y-1,3,1,ROSE)
			if season==3 and i<2:r(at,y,5,1,FROST)
	r(217,53,71,2,ABYSS)
	r(218,53,70,1,STRAW if season!=3 else ICE)
	r(207,77,81,3,KELP)
	r(208,76,80,1,FLAME if season!=3 else FROST)
	for k:int in 2:
		var x:=219+k*16
		for i:int in 13:
			r(x-i/3+3,59+i,12,1,KELP)
			if i>1 and i<11:
				r(x-i/3+5,59+i,8,1,LIQUID if k else GOLD)
			dot(x-i/3+8,59+i,KELP)
		r(x+2,65,11,1,KELP)
	r(257,50,30,H-50,VELVET)
	for i:int in 19:
		r(267-i,46+i,5+i*2,1,ABYSS)
		r(267-i,46+i,2,1,SLATE)
		r(271+i,46+i,1,1,ROSE)
	r(252,64,36,35,INDIGO)
	r(255,64,1,27,SLATE)
	r(282,63,2,28,VELVET)
	for line_y:int in range(69,91,4):
		r(258,line_y,24,1,NAVY)
	r(250,77,38,2,INK)
	r(251,77,37,1,ROSE)
	r(258,81,21,7,VELVET)
	r(261,82,14,3,PLUM)
	for j:int in 5:r(262+3*j,82,1,2,TANGERINE)
	oval(269,65,10,10,KELP)
	oval(269,65,8,8,ROSE)
	oval(269,65,6,6,FLAME)
	oval(269,64,5,5,BUTTER)
	r(268,56,2,18,PLUM)
	r(260,64,18,2,PLUM)
	for i:int in 15:
		r(213-i,99+i,82+i,1,ABYSS)
		r(213-i,99+i,75+i,1,KELP if i%3 else DEEP)
	_seasonal_trim()
	for i:int in 64:
		var x:=203+C._hash(507,i,19)%88
		var y:=103+i%5-roundi(15.*pow(float(x-203)/88.,2.))-int(C._hash(13,i,12)%6)
		var rad:=3+i%4
		var dye:Array=[[DEEP,TEAL,LIQUID,FOAM],[KELP,DEEP,TEAL,SEA],[VELVET,PLUM,WINE,ROSE],[KELP,DEEP,LAPIS,FROST]][season]
		oval(x,y,rad,rad,dye[0])
		oval(x-1,y-2,rad-1,rad-2,dye[1])
		r(x-1,y-rad,rad-1,1,dye[2])
		dot(x-1,y-rad-1,dye[3])
		dot(x-2,y-1,dye[2])
		if i%4==0 and season==0:_star(x,y-2,WHITE,BLUSH,1)
		if i%3==0 and season==2:r(x,y-3,2,1,EMBER)
		if season==3:r(x-rad/2,y-rad+1,rad,1,ICE if i%3==0 else FROST)

func _seasonal_trim() -> void:
	match season:
		0:
			for i:int in 18:
				var x:=252+i*2
				var y:=77+i%2
				r(x,y,1,4+i%4,TEAL)
				r(x-1,y+3,2,2,PLUM)
				r(x-1,y+4,2,2+i%4,ROSE)
				r(x-1,y+4,1,1,BLUSH)
			# A flowering hedge at the stair, distinct from the pine.
			for i:int in 9:
				line(0,78,7+i,60+i,ABYSS)
				line(2,75,i+2,58+i,PLUM)
			for i:int in 23:
				var x:=C._hash(i,12,45)%16
				var y:=56+C._hash(i,2,11)%15+x/4
				if i%3:_star(x,y,BLUSH,ROSE,1)
				dot(x,y,WHITE)
		1:
			r(215,76,1,11,WOOD)
			oval(215,86,4,6,PLUM)
			oval(215,86,3,5,FLAME)
			oval(215,85,2,4,GOLD)
			r(212,81,7,1,BARK)
			r(212,90,7,1,BARK)
			r(215,91,1,4,ROSE)
			for i:int in 9:
				var x:=222+i*3
				var n:=4+i%4
				r(x,77,1,n,DEEP)
				r(x,76,3,2,TEAL)
				r(x-1,79,2,2,SEA)
				if i%2:dot(x-1,78,MINT)
		2:
			for x:int in range(253,285,5):
				r(x,76,1,13,LINE)
				for j:int in range(2+(x%2)):
					var y:=80+j*4+x%2
					oval(x,y,2,1,VERMILION)
					r(x-1,y-1,3,2,TANGERINE)
					dot(x-1,y-1,STRAW)
					dot(x,y-2,WOOD)
			for i:int in 44:
				var x:=C._hash(i,2,66)%29
				var y:=31+C._hash(i,5,2)%20
				r(x,y,i%3+1,1,ROSE if i%3 else FLAME)
		3:
			for x:int in range(209,248):
				r(x,75,1,1+int(x%7<4),ICE)
				if x%4==3:r(x,77,1,2+x%3,FOAM)
			for x:int in range(249,288):
				r(x,46+absi(x-269)-2,1,2+(x%5)/3,FROST)
				dot(x,46+absi(x-269)-2,ICE)
			for i:int in 11:
				var x:=246+C._hash(i,2,14)%38
				r(x,77,i%4+4,1,FROST)
				r(x+2,78,1,i%6+1,FOAM)
			r(261,31,7,1,FROST)
			r(264,30,4,1,ICE)

func _weather() -> void:
	for i:int in (50 if season==3 else 18):
		var z:=i%3
		var x:=posmod(roundi(_t*2.+3.*sin(i+_phase*3.))+i*137,288)
		var y:=posmod(roundi(.75*_t+5.*cos(_phase*4.+i*2.))+i*41,108)
		if season==1:
			y=80+roundi(sin(_phase+i*4.)*4)+i%24
			x=posmod(i*19+roundi(5.*sin(_phase*2.+i)),91)
			if cos(_phase*3.+i)<0.:continue
		if season!=3 and season!=1 and y<43:continue
		var glint:Color=[BLUSH,LIME,GOLD,ICE][season]
		dot(x,y,glint)
		if z==1 and i%5==1:dot(x-1,y,[ROSE,MINT,VERMILION,FOAM][season])
