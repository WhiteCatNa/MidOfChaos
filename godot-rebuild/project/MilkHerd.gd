extends "res://HerdSketch.gd"
## Dairy cattle, little mountain goats and curly sheep. All hoof pairs
## share a baseline but use independent loads in the two stepping poses.
const HIDE := ["564051","926766","ca8a68","edc397","fff0ce","fff7e1"]
const FAWN := ["794033","ad6037","cd7f43","e8a858","ffce80","ffe4a4"]
const FLEECE := ["925745","be8054","dda670","f5cd8d","ffedb6","fffadb"]

func paint(species: int, state: int) -> Image:
	begin(species,state,Vector2i(40,28))
	coat(HIDE if kind==2 else FAWN if kind==3 else FLEECE)
	var low := 1 if pose in [Pose.BREATHE,Pose.LOWER] else 0
	var y := (13 if pose==Pose.NAP else 14) if sleep else 9+low
	if not sleep:
		hoof(13,18,false,true)
		hoof(25,18,false,false)
	else:
		stamp(11,24,["..####....####.",".#3432####5432#","#43211###44211#","##############"])
	_tail(y)
	if not sleep:
		hoof(18,18,true,true)
		hoof(29,18,true,false)
	else:
		stamp(23,24,["..######",".#444432#","#4322321#","########"])
	if kind==7: _wool(y)
	else: _body(y)
	if sleep:
		stamp(17,25,["..12321..","132232112","#########"])
	elif kind==7:
		stamp(11,y+11,[".144333555544333224421",".#3344334443333444331","..#23332222223223321","...##########..####"])
	elif kind==2:
		stamp(15,y+11,[".1234554433.123445","#123454433#.#12334",".#1223311#...#1221"])
	_head(y)
	return image

func _tail(y: int) -> void:
	if kind==2:
		var x := 31
		for i: int in 8:
			if i<5 and (i==0 or i==2 or i==3): x+=1
			if i>=4 and i%2==0: x+=feathers
			rect(x,y+i+2,3,1,PEN)
			spot(x+1,y+i+2,"f9d08e")
		var end := mini(24,y+9)
		stamp(x-1,end,[".#k#","#kvk#","#vvk#",".###"])
	elif kind==3:
		var yy := y + (3 if feathers<0 else 0)
		stamp(31,yy,["...##","..#66#",".#655#","#54321","#4321#","####."])
	else:
		stamp(30,y+3+feathers,["..##",".#65#","#6554#","#5543#",".#321#","..###"])

func _body(y: int) -> void:
	stamp(11,y,[
		".....##############",
		"...##65555555555544##",
		"..#666666556666665543#",
		".#66555555555555555431#",
		".#655555555555555554431#",
		"#6555555555555555554431#",
		"#5555555555555555544431#",
		"#5555555555555555544431#",
		"#5555555555555444444331#",
		"#4555555445555444433331#",
		".#44444443444444333321#",
		"..#334433233333332221#",
		"...##223111111112221#",
		".....###...####.####"])
	if kind==2:
		stamp(15,y+2,["k1k","kk1k","k112k","kk2kk","kkkkk",".1kk","..k"])
		stamp(26,y+1,[".1kkk","112kk1","1221kkk","11kkk11",".k1kk11","..kkk1","...kk"])
		stamp(20,y+6,[".kk.","k112","k111k","1kk1k",".kkk1"])
		if not sleep: stamp(22,y+12,["##ppp#","#pPPP#",".#p#p#"])
	else:
		stamp(17,y+2,["..66...6","6.....6","....5."])
		stamp(25,y+6,["..5",".541","54"])
		stamp(13,y+5,["56","565","6655","66554","56554","55544","44433","332"])

func _curl(x: int, y: int, back := false) -> void:
	if back: stamp(x,y,["..221.",".24431","2455431","2454431","1344321",".12211"])
	else: stamp(x,y,["..555.",".56665","5666554","5655543","4555543",".44433","..333"])

func _wool(y: int) -> void:
	var top := y+1
	stamp(8,top,[
		".....#################",
		"...##55555555555555555##",
		"..#555555555555555555555#",
		".#55555555555555555555555#",
		"#5555555555555555555555555#",
		"#5555555555555555555555555#",
		"#5555555555555555555555555#",
		"#5555555555555555555555555#",
		".#54444444444444444444444#",
		".#43333333333333333333333#",
		"..##2222222222222222222##",
		"....###################"])
	for point: Vector2i in [Vector2i(10,4),Vector2i(14,6),Vector2i(19,6),Vector2i(24,6),Vector2i(28,4)]:
		_curl(point.x,top+point.y,true)
	for point: Vector2i in [Vector2i(9,1),Vector2i(12,-2),Vector2i(17,-3),Vector2i(21,-4),Vector2i(25,-3),Vector2i(28,0)]:
		var cx := point.x
		var cy := top+point.y
		stamp(cx,cy-1,["..###",".#444#","#44444#"])
		_curl(cx,cy)
	_curl(15,top+2)
	_curl(21,top+1)
	stamp(24,top+4,["..54",".6664","55543",".4432"])

func _head(y: int) -> void:
	var x := 7
	var top := 2 if kind==7 else 0
	if pose==Pose.TILT: x+=1
	if pose==Pose.BREATHE: top+=1
	if moving: top += 1 if pose==Pose.LEFT else 0; x += feathers
	if kind==3: x+=1
	if pose==Pose.CHEW: top+=3; x-=1
	if content: x-=1; top+=1 if pose==Pose.HAPPY else 0
	if sleep: x=7; top=9 if pose==Pose.DEEP else 8
	if dip>0: x = 5; top=5 if dip==1 else 10
	if pose==Pose.LEAN: x-=1; top=4 if kind==7 else 2
	if pose==Pose.NIBBLE: x=5; top=8
	# Far horn and ear sit behind the facial plate. Only the near ear
	# turns on the listening pose, independently of the muzzle.
	var ear_y := top + (5 if kind==7 else 6)
	var near := ear_y - (2 if pose in [Pose.TILT,Pose.REACH] else -1 if tucked else 0)
	if kind!=7: _horns(x,top)
	stamp(x-4,ear_y,["..#####",".#54443#","#6544332#",".#Ppp21#","..####"])
	if not sleep and dip<2:
		stamp(x+12,y+1,["4455431","5555541","4555551","55545431","4544431","434431","44331"])
	# A short neck and a broad muzzle, dark on the far edge.
	stamp(x,top+3,[
		"....########",
		"..##66555544##",
		".#666655555544#",
		"#65555565555543#",
		"#655555655555432#",
		"#5555555555555431#",
		"#5555555555555431#",
		"#5555555555555431#",
		"#4555555555555431#",
		"14555555555554431#",
		".145555555554431#",
		"..1344444444331#",
		"...#2333333211#",
		".....#######"])
	if kind==2:
		stamp(x+1,top+5,[".11k.",".1kkk","12kkk","12kk1","11kk1","kkk11","k1k..","....."])
		stamp(x+10,top+4,["1k1.","12kkk","122kkk","112kkk1","112kkk11",".1kkkk11","..1kkk1","..1kkk"])
		stamp(x+5,top+4,["66..","6666","666.","66.."])
	elif kind==7:
		stamp(x,top+6,["..22222222222",".2333334333332",".23333454333332",".23333454333332",".23334454443332",".2333445444332","..23345554432","...223444322",".....12221"])
	else:
		stamp(x+5,top+5,[".66",".66","565","665","666","664"])
		if top<8: stamp(x+4,top+16,["#66664#","#65554#",".#6551#","..#543#","....##"])
	# Soft highlights stop the eyes disappearing into the cow's patches.
	if kind==2:
		for dx: int in [1,9]:
			stamp(x+dx,top+7,["..2..",".343.",".4443","34443",".343."] if not shut else [".22..",".11..","45541","55541","45441"])
	eye(x+2,top+8)
	eye(x+10,top+8)
	rect(x+1,top+12,3,1,ROSE)
	rect(x+13,top+12,2,1,ROSE)
	if kind==7: _tuft(x,top)
	if kind==3:
		stamp(x+5,top+1,[".####.","#65654","#5664#",".#54#"])
	elif kind==2:
		stamp(x+5,top+2,[".#####","#66664","#5665.",".565.."])
	stamp(x+14,near,[".###","#5443##","#444443#",".2Ppp32#","..#321#","...###"])
	if kind==2:
		stamp(x+15,near+1,["k1kkk","kk1kk1","1pp21k",".p21k"])
		if top<6: _bell(x+9,top+17)
	_muzzle(x,top)

func _tuft(x: int, top: int) -> void:
	stamp(x-1,top,[
		"......#####",
		"...###66555###",
		"..#66665555554#",
		".#6666555566554#",
		"#666655556655554#",
		"#654555555555554#",
		"14444355443354331",
		".121122211112211"])
	stamp(x+6,top+2,[".55","564","55."])

func _horns(x: int, top: int) -> void:
	if kind==3:
		stamp(x,top,["###.......###","#32##...##23#",".#321#.#123#","..#21#.#12#","...##...##."])
	elif kind==2:
		stamp(x+1,top,[".#.........#.","#y#.......#y#","#64#.....#46#","#643#...#346#",".#32#...#23#"])

func _muzzle(x: int, top: int) -> void:
	var y := top+12
	if kind==2:
		stamp(x+2,y,["..1111111.",".1PPPPPPP1","1PpPPPPPpp1","1pkpPPpkpp1",".1ppppppp1","..#######"])
	else:
		stamp(x+3,y,[".465654.","#6PPPP5#","155kk54#",".141431","..1111"])
	if pose==Pose.CHEW:
		rect(x+5,y+5,4,1,INK)
		stamp(x+3,y+5,[".21.","2.2."])

func _bell(x: int, y: int) -> void:
	stamp(x-3,y-1,["1rRrRrRr#",".rr#o#rr.","..#ygb#..","..#ggb#..",".#ygggo#.","..##b##.."])
