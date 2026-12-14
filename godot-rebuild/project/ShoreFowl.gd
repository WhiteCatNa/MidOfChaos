extends "res://HerdSketch.gd"
## Chicken, brown hen, void hen and mallard. Anchor (12,20).
func paint(species: int, state: int) -> Image:
	begin(species,state,Vector2i(24,20))
	coat(CHALK if kind==0 else INDIGO if kind==5 else TOAST)
	var duck := kind==1
	var low := 1 if pose in [Pose.BREATHE,Pose.GRAZE,Pose.CHEW] else 0
	var base := 10 if sleep else 8+low
	var tail := 1 if tucked else (-1 if feathers>0 else 0)
	if not sleep: _legs(duck)
	if duck:
		_duck_body(base,tail)
		_duck_head(base)
	else:
		_hen_body(base,tail)
		_hen_head(base)
	return image

func _legs(duck: bool) -> void:
	var left := 0
	var right := 2 if pose==Pose.LEFT else 0
	if pose==Pose.LEFT or pose==Pose.REACH: left = -2
	if pose==Pose.RIGHT: right = -1; left = 1
	var back := 1 if pose==Pose.LEFT else 0
	rect(14+right,15,2,4,PEN)
	stamp(11+right,18-(1 if right<0 else 0),[".boo#","#ogo#" if duck else "#bb##"])
	rect(10+left+back,16,2,3,PEN)
	if left < 0: stamp(7+left+back,17,["..bo#",".ogy#","#bb##"] if pose==Pose.REACH else ["..bo#",".ogy#"])
	elif duck: stamp(6+left,18,[".boog#","#oggob#"])
	else: stamp(7+left,18,["..bg#",".#ob#"])

func _hen_body(y: int, tail: int) -> void:
	# A split tail, with three independent primaries on the near wing.
	if sleep:
		stamp(15,y-1+(1 if pose==Pose.DEEP else 0),["...##","..#53#",".#542#","#5421#","3211#"])
	else:
		stamp(15,y-3+tail,["...##","..#65#","..#54#",".#4321#","#43132#","431431#","32231#","2121#",".##"])
	stamp(5,y,[
		"...########",
		"..#65555543##",
		".#65555555442#",
		"#6555444444431#",
		"#6554555554331#",
		"#5543555443321#",
		".#54344433321#",
		"..#433332211#",
		"...##22111##",
		".....#####"])
	var tilt := -1 if pose in [Pose.TILT,Pose.REACH] else 0
	stamp(11,y+2+tilt,[
		".1244441",
		"156555541",
		"155554431",
		".1443431",
		"..12121"])
	if kind==5:
		stamp(13,y+2+tilt,["..5.","..6.",".656","..5."])
		stamp(18,y+1,["t","B"])
	elif kind==4:
		stamp(14,y+3+tilt,["55.","454"])
	else:
		stamp(12,y+4+tilt,["66.6"])

func _hen_head(y: int) -> void:
	var x := 4 + (1 if sleep else -1 if content else 0)
	var neck_y := 1 if pose==Pose.WATCH else 2
	if pose==Pose.TILT or pose==Pose.REACH: neck_y=0
	if pose==Pose.CHEW: neck_y=4
	if pose==Pose.HAPPY: neck_y=2
	if pose==Pose.BLINK: neck_y=1
	if sleep: neck_y=y-3+(1 if pose==Pose.DEEP else 0)
	if dip==1: x=2; neck_y=5
	if dip==2: x=2; neck_y=8
	if pose==Pose.LEAN: x=3; neck_y=3
	if pose==Pose.NIBBLE: x=2; neck_y=7
	if neck_y+4 < y:
		stamp(6,y-1,["#654421","#655542","#55443","#4544"])
	if not sleep and dip<2:
		stamp(x+2,neck_y,["...##",".##sR#","#sRRRr#","#Rrrr#"])
	else:
		stamp(x+2,neck_y,["...##",".##Rr#","#RRrr#"])
	stamp(x,neck_y+3,[
		"..#####",
		".#65554#",
		"#6655543#",
		"#6555554#",
		"#55555431",
		"14555443",
		".2444432",
		"..23232"])
	if dip==2 or pose==Pose.NIBBLE:
		stamp(x-1,neck_y+7,[".#bo#","#og#","#g#"])
		stamp(x+3,neck_y+8,["#r#",".#"])
	else:
		var beak := 5 if pose!=Pose.TILT else 4
		stamp(x-2,neck_y+beak,["..#b.",".#og#","#oggb",".###r"])
		stamp(x+1,neck_y+8,["#Rr","#r#",".#"])
		if pose==Pose.CHEW: spot(x-2,neck_y+beak+4,GOLD)
	eye(x+4,neck_y+5,true)
	if not sleep: rect(x+6,neck_y+7,2,1,"cb6a79" if kind==5 else ROSE)

func _duck_body(y: int, tail: int) -> void:
	stamp(17,y+tail,["...##","..#53#",".#431#","#413#","212#","1##"])
	stamp(4,y,[
		".....#########",
		"...##53333321##",
		"..#64444433211##",
		".#55533333222111#",
		"#54333222f44321#",
		"#4322221ff4441#",
		"#332211ff44431#",
		".#2211ff44431#",
		"..##1133331##",
		"....#######"])
	stamp(12,y+1,[".23331","2454321","1433321",".13321",".1Buu1","..1tf"])
	if not sleep and dip<2:
		rect(7,y-1,6,2,CREAM)

func _duck_head(y: int) -> void:
	var x := 4 if dip==0 else 3
	var top := ((y if pose==Pose.DEEP else y-1) if sleep else 0)
	if pose in [Pose.TILT,Pose.CHEW,Pose.REACH]: x-=1
	if pose==Pose.LEFT: x+=1
	if pose in [Pose.BREATHE,Pose.HAPPY,Pose.RIGHT]: top=1
	if dip>0: top=5 if dip==1 else 9
	if pose==Pose.REACH: top=2
	if pose==Pose.LEAN: top=2
	if pose==Pose.NIBBLE: top=7; x=3
	coat(TEAL)
	stamp(x,top,[
		"...#####",
		".##55543#",
		"#65544432#",
		"#554433321#",
		"#444433321#",
		"#334333221#",
		".23332211#",
		".#122211#",
		"...1fff#"])
	if dip==2 or pose==Pose.NIBBLE:
		stamp(x-2,top+6,["..#bo#",".#ogg#","#ogoo#","#oo##","###"])
	else:
		stamp(x-3,top+5,["..#bb#",".#ogg#","#ogyygo#",".##bo##"])
		if pose==Pose.CHEW: rect(x-2,top+9,4,1,GOLD)
	eye(x+4,top+3,true)
	spot(x+7,top+6,"7cb775")
