extends "res://HerdSketch.gd"
## The rabbit folds its ears to tuck in, the pig roots with its snout,
## and the little dinosaur lowers a three-part neck to reach the grass.
func paint(species: int, state: int) -> Image:
	if species==6:
		begin(species,state,Vector2i(24,20))
		_rabbit()
	elif species==8:
		begin(species,state,Vector2i(40,28))
		_pig()
	else:
		begin(species,state,Vector2i(32,28))
		_dinosaur()
	return image

func _rabbit() -> void:
	coat(CHALK)
	var y := 10 + (1 if pose in [Pose.BREATHE,Pose.NAP,Pose.DEEP] else 0)
	var x := 3 - (1 if dip>0 or content else 0)
	var face := 7
	if pose in [Pose.BREATHE,Pose.CHEW]: face=8
	if dip>0: face=9 if dip==1 else 10
	if pose==Pose.LEAN: face=8; x-=1
	if pose==Pose.NIBBLE: face=10; x-=1
	if content: face=8 if pose==Pose.HAPPY else 7
	if moving: face=6 if pose==Pose.LEFT else 7
	if sleep: face=9 if pose==Pose.NAP else 10
	if not sleep:
		var fore := 6 if pose==Pose.LEFT else 8
		var hind := 10 if pose==Pose.RIGHT else 12
		stamp(fore,16,[".###",".65#","#654#","####"])
		stamp(hind,16,["..#####",".665554#","#555443#","#######"])
	stamp(17,y+1-feathers,["..##",".#66#","#6665#","#6554#",".#44#","..##"])
	stamp(7,y,[
		"....######",
		"..##666665#",
		".#666666554#",
		"#66566665554#",
		"#65555444553#",
		"#55445454443#",
		"#44434555431#",
		".#333344431#",
		"..#########"])
	if not sleep:
		var reach := 5 if pose in [Pose.LEFT,Pose.REACH] else 7
		stamp(reach,17,["..556#",".#665#",".####"])
		stamp(13 if pose!=Pose.RIGHT else 11,16,["..#655#",".#6554#","#665431","######"])
	var top := maxi(0,face-7)
	if sleep:
		stamp(x+2,face-3,["..#######",".#665PPPP4##","#65PPp444331#",".##55443311#","...######"])
	elif dip==2 or content:
		stamp(x+4,top+2,["......####",".....#66P5#","....#65p4#","...#6Pp3#","..#6Pp2#",".#6532#",".#421#"])
		stamp(x+2,top+1,[".##","#65#","#6P#","#6p#","#5P#","#54#","#43#",".##"])
	else:
		stamp(x+1,top,[".##.","#65#","#6P#","#6p4#","#6p4#","#654#",".#54#",".###."])
		if pose in [Pose.TILT,Pose.LEFT,Pose.CHEW,Pose.NIBBLE]:
			stamp(x+6,top,["...##","..#65#",".#6P5#",".#6p4#","#6P4#","#654#","#54#","###"])
		else:
			stamp(x+6,top,["..##",".#65#","#66P#","#6Pp#","#6P4#","#654#","#54#","###"])
	stamp(x,face,[
		"...#####",
		".##66665#",
		"#66666665#",
		"#665666654#",
		"#656655554#",
		"#556655543#",
		"1P56654431",
		".12455431",
		"...####"])
	eye(x+4,face+3,true)
	rect(x+6,face+6,2,1,ROSE)
	spot(x,face+5,INK)
	stamp(x-1,face+6,[".p#","..1"])
	if pose==Pose.CHEW or pose==Pose.GRAZE:
		spot(x,face+7,"9aba42")
		rect(x-1,face+8,3,1,"67863e")
		spot(x-2,face+7,"91bc5a")

func _pig() -> void:
	coat(PEACH)
	var base := (14 if pose==Pose.DEEP else 13) if sleep else (11 if pose==Pose.BREATHE else 10)
	if not sleep:
		hoof(12,17,false,true)
		hoof(24,17,false,false)
		hoof(17,18,true,true)
		hoof(28,18,true,false)
	else:
		stamp(14,24,[".######..#######","#Pppppp##pppPPPp#","#4333321#2333332#","################"])
	var tail := base + (0 if feathers>0 else 2 if feathers<0 else 1)
	stamp(30,tail,["....###","...#5P4#","..#5#P4#",".#5#31#","#54#.#","#43#"])
	stamp(8,base,[
		"......##############",
		"....##65555556555544##",
		"..##665555555555555543#",
		".#655555555555555555544#",
		".#5555555555555555555443#",
		"#555555555555555555544331#",
		"#555555555555555555444331#",
		"#455555555555555554444331#",
		"#445555555555555544443321#",
		".#4455555555544444433321#",
		".#4344444444444333333321#",
		"..#44333333333332222221#",
		"...##33222222222111111#",
		".....#################"])
	stamp(26,base+4,["..4.",".44.","4..4"])
	stamp(15,base+9,[".4.55","..55","555"])
	var x := 6 - dip - (1 if content else 0)
	var top := 6
	if moving: top += feathers
	if pose==Pose.BREATHE: top+=1
	if dip==1: top=9
	if dip==2: top=12
	if pose==Pose.LEAN: x-=1; top=7
	if pose==Pose.NIBBLE: x-=2; top=11
	if pose==Pose.CHEW: top+=2
	if sleep: top=11 if pose==Pose.NAP else 12
	var ears := top + (3 if sleep else 0)
	stamp(x-2,ears,["...###","..#665##",".#655543#","#65544331","#44pprr21",".#43r11#","..###"])
	stamp(x,top+3,[
		".....##########",
		"...##6655555544##",
		"..#66555555555543#",
		".#6555555555555543#",
		".#55555555555555443#",
		"#555555555555555443#",
		"#555555555555555443#",
		"#455555555555555443#",
		"#445555555555554431#",
		".#4455555555544332#",
		"..#44445555443332#",
		"...##44333333321#",
		".....###########"])
	var bend := ears - (2 if pose in [Pose.TILT,Pose.REACH] else 0)
	stamp(x+13,bend,[".####","#6555##","#655544#","#5444443#","143rp443#",".13rr34#","..#211#","...###"])
	eye(x+3,top+6,true)
	eye(x+12,top+6,true)
	rect(x+1,top+10,2,1,"ed806d")
	rect(x+14,top+10,3,1,"ed806d")
	var nose := top + 10
	var nudge := -1 if pose in [Pose.GRAZE,Pose.CHEW] else 0
	stamp(x+4+nudge,nose,["..22222..",".2PPPPP2.","2p1ppp1p2","2p1psp1p2",".2rpppr2.","..11111.."])
	if pose==Pose.HAPPY: stamp(x+7,nose+5,[".rrr.",".###"])

func _dinosaur() -> void:
	coat(SAGE)
	var y := 17 if sleep else (15 if pose==Pose.BREATHE else 14)
	if not sleep:
		hoof(9,18,false,true)
		hoof(17,18,false,false)
		hoof(12,18,true,true)
		hoof(20,18,true,false)
	else:
		stamp(10,25,[".#####..#######","#55443##4333331","###############"])
	var tail := mini(y + 2 - feathers,19)
	stamp(21,tail,[
		".......##","......#55#",
		".....#654#","....#554#.",
		"#..#5543#.","4##5543#..",
		"544443#...","33331#....","211#......"])
	for x: int in [13,17,21]:
		stamp(x,y-3+maxi(0,(x-17)/2),["..#.",".#o#","#ogo#","#obob#",".###"])
	stamp(6,y,[
		"....#########",
		"..##555544443##",
		".#5554444444433#",
		".#544444444444431#",
		"#54444444444444331#",
		"#544444444444443331",
		"#444444444444443331",
		".#3444444444433311",
		"..#3333444443331#",
		"...#############"])
	stamp(17,y+3,[".66..",".65.5","...55"])
	if not sleep:
		stamp(6,y+1,[".14..","1454.","1f654","1ff65","1ff65",".1ff65",".1ff65","..1f65","...141"])
		stamp(11,y+7,["344444443","133444433",".1344331."])
	else:
		stamp(14,24,[".4433333443","43322222331","11222111##.","########..."])
	var top := 1
	if pose in [Pose.TILT,Pose.REACH]: top=0
	if pose in [Pose.BREATHE,Pose.CHEW]: top=2
	if moving: top+=feathers
	if dip>0: top=7 if dip==1 else 13
	if pose==Pose.LEAN: top=4
	if pose==Pose.NIBBLE: top=10
	if sleep: top=11 if pose==Pose.NAP else 12
	var x := 2 - (1 if dip>0 or content or pose==Pose.NIBBLE else 0)
	if top<10:
		for j: int in range(top+9,y+6):
			var n := clampi((j-top-9)/4,0,2)
			var edge := 7-n/2
			rect(edge,j,17+n-edge,1,PEN)
			rect(edge+1,j,15+n-edge,1,"90bb49")
			rect(edge+1,j,4+n,1,"ffe5a0")
			spot(edge+1,j,"dfaa68")
			spot(15+n,j,"70983f")
			if j%4==0 and j<y+1: rect(16+n,j,2,2,"c26734")
	# Back crest and rounded snout.
	stamp(x+7,top,["..#...#.",".#o#.#o#","#ogo#goo#",".#ooooob#","..#######"])
	stamp(x,top+2,[
		".....#######",
		"...##6555554##",
		"..#66555444443#",
		".#6555444444431#",
		".#55544444444431#",
		"#555444444444431#",
		"#544444444444431#",
		"#544444444444331#",
		"#44344444444331#",
		".#433311133331#",
		"..#3ffffff321#",
		"...##5555431#",
		".....#######"])
	eye(x+10,top+6)
	spot(x+2,top+9,PEN)
	spot(x+6,top+9,"699440")
	if pose==Pose.CHEW or content:
		stamp(x+2,top+10,["....#",".###","..p."])
	else: rect(x+2,top+11,5,1,"48613c")
	rect(x+12,top+10,2,1,ROSE)
