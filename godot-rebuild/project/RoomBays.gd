extends "res://VillageKit.gd"
## Each inset is a shallow cupboard between two structural timbers. The
## bottom rail closes the opening. The player can never walk into the
## shelving. It stops at the inner face of the original wall.
const PLANS := {
	"home": ["garden", "", 61, 0],
	"shop": ["", "nets", 0, 56],
	"smith": ["coal", "", 43, 0],
	"saloon": ["", "cellar", 0, 56],
	"hall": ["", "register", 0, 75],
	"museum": ["glass", "glass", 55, 55],
	"coop": ["roost", "", 58, 0],
	"barn": ["", "loft", 0, 76],
	"joja": ["lockers", "", 67, 0]
}
const SHADOW := Color("190f2199")
const GLAZE := Color("b6e0df63")
const PITCH := Color("332336")
const BRASS := [INK, BARK, OAK, HONEY, GOLD, BUTTER]

static func used(scene: String, side: int) -> bool:
	return PLANS.has(scene) and not PLANS[scene][side].is_empty()

static func span(item: String) -> int:
	return 92 if item in ["coal","nets","glass"] else 76

static func spill(scene: String) -> Vector4:
	var lights := Vector4.ZERO
	for side: int in [0,1]:
		if not used(scene,side): continue
		var plan: Array = PLANS[scene]
		var item: String = plan[side]
		lights[side] = float(plan[side+2])*.5+span(item)*.25
		lights[side+2] = 1. if item in ["garden","glass"] else 0.
	return lights

func _rooflet(item: String, x: int, y: int, height: int) -> void:
	# Shouldered masonry and sloping slate caps meet the original rafters.
	if item in ["coal","glass"]:
		for j: int in range(4):
			var start := x+j*6
			for level: int in [y-6-5*j,y+height+5*j]:
				r(start-1,level,63-start,6,INK)
				for a: int in range(start,57,10):
					var span_x := mini(9,60-a)
					r(a,level+1,span_x,4,COAL)
					r(a,level+1,span_x,1,STONE)
		if item=="glass":
			line(x-1,y,56,y-24,INK,3)
			line(x-1,y,56,y-24,SLATE)
			line(x-1,y+height,56,y+height+22,STONE,2)
		return
	if item == "lockers":
		r(x-2,y-8,62-x,9,NAVY)
		r(x-1,y-7,61-x,3,TEAL)
		r(x,y+height,60-x,9,INK)
		r(x,y+height,60-x,5,DEEP)
		return
	var tile := Color("38536a") if item not in ["cellar","roost"] else Color("6d4142")
	var slope := 5 if item in ["nets","loft","register"] else 3
	for j: int in range(5):
		var from_x := x+j*8
		var v := y-(j+1)*slope
		r(from_x-2,v,63-from_x,slope+2,INK)
		for a: int in range(from_x,59,7):
			r(a,v+1,6,slope,tile.darkened(.21))
			r(a,v+1,5,1,tile)
			dot(a+1,v+1,tile.lightened(.17))
	line(x-3,y-3,x+36,y-5*slope-2,INK,4)
	line(x-3,y-4,x+36,y-5*slope-3,WOOD,3)
	line(x-3,y-4,x+36,y-5*slope-3,HONEY)
	for j: int in range(4):
		var start := x+4+j*10
		r(start,y+height+3*j,63-start,5,INK)
		r(start,y+height+3*j,61-start,2,WOOD)
	line(x+2,y+height,58,y+height+15,BARK,3)
	line(x+2,y+height,58,y+height+15,OAK)

func _brackets(item: String, x: int, y: int, bottom: int) -> void:
	if item in ["glass","coal"]:
		for z: int in [y,bottom]:
			r(x-4,z,6,7,COAL)
			r(x-3,z+1,4,4,FOG)
			r(x-1,z+1,2,4,SLATE)
		return
	if item=="lockers": return
	for offset: int in [0,1]:
		var a := x+4 if offset==0 else 64
		var dx := 1 if offset==0 else -1
		line(a,y+16,a+10*dx,y+6,INK,3)
		line(a,y+15,a+9*dx,y+6,WOOD,2)
		line(a,y+15,a+9*dx,y+6,OAK)
		dot(a,y+15,STRAW)
	if item=="nets":
		line(33,y+41,24,bottom-11,TAN,2)
		line(36,y+41,28,bottom-11,BARK)
		oval(34,y+43,4,6,INK)
		oval(34,y+42,3,5,HONEY)
		oval(34,y+42,2,4,BARK)
		r(33,y+39,2,7,STRAW)
	elif item=="garden":
		for j: int in range(4):
			oval(14+j%2*3,bottom+3+j*3,2,3,ROOT)
			oval(14+j%2*3,bottom+2+j*3,1,2,GREEN)
	elif item in ["loft","roost","register"]:
		for x1: int in [x,60]:
			r(x1,bottom+1,6,7,BARK)
			r(x1+1,bottom+1,4,3,OAK)
			dot(x1+1,bottom+1,BUTTER)

func bay(scene: String, side: int) -> Image:
	canvas(69,200,1013)
	var plan: Array = PLANS[scene]
	var y: int = plan[side+2]
	var item: String = plan[side]
	var wide := item in ["garden","cellar","nets","register"]
	var left := 9 if wide else 22
	var height := span(item)
	var stone := item in ["glass","coal"]
	var wall := Color("273549") if stone else PITCH
	_rooflet(item,left,y,height)
	r(left-4,y+4,71-left,height+4,SHADOW)
	r(left-1,y,70-left,height+1,INK)
	r(left+2,y+2,66-left,height-3,wall)
	for i: int in range(left+3,65,6):
		r(i,y+8,5,height-14,Color("31394b") if stone else Color("4e3338"))
		r(i,y+8,1,height-14,Color("3a4456") if stone else Color("624037"))
	var bottom := y+height-6
	# Join the interrupted upright to solid lintels, never a door outline.
	if stone:
		for a: int in range(y+1,bottom,9):
			r(left,a,7,8,STONE)
			r(left+1,a+1,5,6,SLATE)
			r(left+5,a+1,1,6,FOG)
		_cap(left-2,y,71-left,PEWTER)
		_cap(left-2,bottom,71-left,PEWTER)
	else:
		timber(left,y+1,6,height-2,true)
		_cap(left-2,y,71-left,WHEAT)
		_cap(left-2,bottom,71-left,WHEAT)
	for i: int in [left+2,63]:
		for level: int in [y+3,bottom+3]:
			r(i-2,level-2,5,5,NAVY)
			r(i-1,level-1,3,2,HONEY)
			dot(i,level-1,BUTTER)
	r(left+6,y+7,62-left,3,SHADOW)
	# Items are held behind a raised lip, clear of all interaction points.
	match item:
		"garden": _garden(y+11,bottom)
		"nets": _net_loft(y+8,bottom)
		"coal": _hearth(y+10,bottom)
		"glass": _glass(y+9,bottom)
		"register": _registry(y+10,bottom)
		"cellar": _cellar(y+11,bottom)
		"lockers": _lockers(y+10,bottom)
		"loft", "roost": _hay(y+10,bottom,item=="roost")
	# The narrow stile aligns with the original 7..16 pixel post.
	r(65,y+7,4,bottom-y-7,INK)
	r(66,y+7,2,bottom-y-7,SLATE if stone else OAK)
	r(65,y+8,1,bottom-y-9,FOG if stone else HONEY)
	_brackets(item,left,y,bottom)
	if side == 1: img.flip_x()
	return img

func _cap(x: int, y: int, span: int, dye: Array) -> void:
	r(x,y,span,7,INK)
	for j: int in range(5):
		r(x+1,y+1+j,span-2,1,dye[[3,5,3,2,1][j]])
	r(x+6,y+3,7,1,dye[4])
	r(x+23,y+4,6,1,dye[1])

func _shelf(x: int, y: int) -> void:
	r(x,y,65-x,6,INK)
	r(x,y,65-x,1,LIGHT)
	r(x,y+1,65-x,2,OAK)
	for i: int in [x+3,58]:
		r(i,y+1,3,3,BARK)
		dot(i+1,y+1,GOLD)

func _garden(y: int, bottom: int) -> void:
	# A rounded, divided pane, like the old boat window above the bed.
	var cx := 40
	var cy := y+19
	oval(cx,cy,22,21,INK)
	oval(cx,cy,21,20,OAK)
	oval(cx,cy,20,19,STRAW)
	oval(cx,cy,19,18,LINE)
	oval(cx,cy,17,17,TEAL)
	oval(cx,cy-2,16,14,BLUE)
	oval(cx+1,cy-5,14,10,AIR)
	line(cx-13,cy,cx-5,cy-8,FOAM,2)
	line(cx-10,cy+3,cx-5,cy-2,FOAM)
	line(cx+5,cy-6,cx+9,cy-10,GLAZE,2)
	for i: int in [-5,5]:
		r(cx+i,cy-16,2,33,LINE)
		r(cx+i,cy-16,1,33,HONEY)
	r(cx-18,cy,37,2,BARK)
	r(cx-18,cy,37,1,GOLD)
	for i: int in range(3):
		var x := 24+15*i
		var base := bottom-3
		for j: int in range(5):
			var end := Vector2i(x-7+j*3,base-[9,14,8][i]-[6,10,15,8,4][j])
			line(x,base-6,end.x,end.y,ROOT,2)
			oval(end.x,end.y,3,3,ROOT)
			oval(end.x,end.y-1,2,2,GREEN if j%2 else LEAF)
			dot(end.x+1,end.y-2,SPRIG)
			if (i+j)%3==0:
				oval(end.x-1,end.y-2,2,1,BLUSH if i!=1 else GOLD)
				dot(end.x,end.y-3,LIME)
		r(x-5,base-8,11,9,LINE)
		r(x-4,base-7,9,7,[CLAY,TEAL,RUST][i])
		r(x-3,base-7,1,6,[HONEY,FOAM,EMBER][i])
		r(x-6,base-9,13,3,BARK)
		r(x-5,base-9,11,1,LIGHT)
	_shelf(14,bottom-2)

func _net_loft(y: int, bottom: int) -> void:
	# A working hand-net, two rows of cork floats and a coil of line.
	for i: int in range(8):
		var x := 17+6*i
		var sag := roundi(sin(PI*i/7.)*9.)
		for j: int in range(5):
			var t := y+3+sag+6*j
			line(x,t,x+3,t+3,TEAL)
			line(x+3,t+3,x,t+6,BLUE)
			if i!=7:
				line(x+3,t+3,x+6,t,AIR)
				line(x+3,t+3,x+6,t+6,BLUE)
		oval(x,y+3+sag,3,3,INK)
		oval(x,y+3+sag,2,2,EMBER if i%3 else IVORY)
		dot(x-1,y+2+sag,BUTTER)
	for i: int in range(4):
		var cy := bottom-5-3*i
		oval(40,cy,20,5,INK)
		oval(40,cy-1,19,4,CLAY)
		oval(40,cy-2,18,3,HONEY)
		oval(40,cy-2,16,2,BARK)
		for x: int in [25,32,40,48,55]: dot(x,cy+1,STRAW)
	r(21,bottom-13,4,12,NAVY)
	r(22,bottom-13,2,12,TEAL)
	_shelf(13,bottom-1)

func _hearth(y: int, bottom: int) -> void:
	for j: int in range(7):
		for i: int in range(3):
			var x := 29+11*i
			var v := y+j*6
			r(x,v,10,5,STONE)
			r(x,v,9,1,SLATE)
	for i: int in range(4):
		var x := 31+i*9
		var m := y+5+i%2*7
		line(x,y-3,x,m,INK,2)
		oval(x,m+2,3,4,INK)
		oval(x,m+2,2,3,FOG)
		oval(x,m+1,1,2,COAL)
		line(x,m+5,x,m+19,COAL,3)
		line(x,m+6,x,m+16,SLATE)
		r(x-2,m+16,6,6,INK)
		r(x-1,m+17,4,2,STONE)
	_cap(28,y+37,37,PEWTER)
	for i: int in range(34):
		var k := C._hash(i,y,814)
		var cx := 32+k%28
		var cy := bottom-3-(k/86)%18
		oval(cx,cy,4,4,INK)
		oval(cx,cy-1,3,2,COAL)
		line(cx-2,cy-2,cx+1,cy-3,SLATE if i%3 else STONE)
	_cap(27,bottom-7,39,PEWTER)

func _glass(y: int, bottom: int) -> void:
	# Nautical leaded glass. Fixed architecture, no collectible silhouettes.
	var cy := (y+bottom)/2
	oval(46,cy,18,36,INK)
	oval(46,cy,17,35,OAK)
	oval(46,cy,16,34,GOLD)
	oval(46,cy,15,33,NAVY)
	oval(46,cy,13,31,TEAL)
	for i: int in range(-2,3):
		var ay := cy+i*11
		var radius := 10 if i==0 else 6
		oval(46,ay,radius,6,SEA if i%2 else AIR)
		line(46-radius,ay,46,ay-9,NAVY,2)
		line(46+radius,ay,46,ay-9,NAVY,2)
		line(46-radius,ay,46,ay+9,NAVY,2)
		line(46+radius,ay,46,ay+9,NAVY,2)
		dot(46,ay,FOAM)
	r(45,cy-32,2,65,NAVY)
	r(32,cy,29,2,NAVY)
	oval(46,cy,5,5,INK)
	oval(46,cy,4,4,HONEY)
	oval(46,cy,2,2,LIME)
	for i: int in [-1,1]:
		r(46+i*12,cy-14,1,29,FOAM)
		dot(45+i*12,cy-5,IVORY)

func _registry(y: int, bottom: int) -> void:
	for j: int in range(3):
		var shelf := bottom-2-19*j
		_shelf(14,shelf)
		for i: int in range(3):
			var x := 17+i*16
			timber(x-2,shelf-16,3,16,true)
			if (i+j*2)%4:
				for m: int in range(2+(i+2*j)%3):
					r(x+2,shelf-3-2*m,11,2,BARK)
					r(x+2+(i+m)%2,shelf-3-2*m,10,1,SAND if m%2 else LIGHT)
				r(x+5,shelf-4,3,2,TEAL)
			else:
				for m: int in range(3):
					var height := 10+(4*m+i)%5
					r(x+1+m*4,shelf-height,4,height-1,[BLUE,TEAL,RUST][m])
					r(x+2+m*4,shelf-height,1,height-2,[AIR,BLUE,VERMILION][m])
					r(x+2+m*4,shelf-4,2,1,GOLD)

func _cellar(y: int, bottom: int) -> void:
	for j: int in range(3):
		var shelf := bottom-2-19*j
		_shelf(14,shelf)
		for i: int in range(5):
			if (i==1 and j==1) or (i==4 and j==2): continue
			var x := 20+9*i
			var height := 10+(7*i+j*3)%6
			var dye: Array = [JUNIPER,OCEAN,WHEAT,TERRA][(i*3+j)%4]
			r(x-2,shelf-height,5,height-1,INK)
			r(x-1,shelf-height-1,3,6,dye[3])
			r(x-2,shelf-height-2,5,2,OAK)
			r(x-3,shelf-9,7,9,INK)
			r(x-2,shelf-10,5,9,dye[2])
			r(x-2,shelf-7,5,3,SAND if i%2 else LIGHT)
			r(x+1,shelf-10,1,7,dye[4])
			dot(x-1,shelf-9,IVORY)

func _lockers(y: int, bottom: int) -> void:
	for j: int in range(3):
		for i: int in range(2):
			var x := 30+i*17
			var m := bottom-21-j*19
			var tone: Array = PEWTER if i==0 and j==1 else OCEAN
			r(x,m,17,19,INK)
			r(x+1,m+1,15,17,tone[2])
			r(x+1,m+1,14,15,tone[3])
			r(x+2,m+2,13,1,tone[4])
			for k: int in range(3): r(x+5,m+5+2*k,7,1,tone[1])
			r(x+5,m+12,7,3,NAVY)
			r(x+6,m+12,5,2,LIGHT)
			dot(x+7,m+12,LIME)

func _hay(y: int, bottom: int, nest: bool) -> void:
	for j: int in range(2):
		var m := bottom-4-28*j
		for i: int in range(57):
			var k := C._hash(i,j,417)
			var x := 32+k%28
			var top := m-11-(k/41)%10
			line(x+3-(k/97)%7,top,x,m,[OAK,STRAW,HONEY,CLAY][i%4])
			if i%6==1: r(x,top,1,3,BUTTER)
		if nest:
			oval(46,m-11,11,8,BARK)
			oval(46,m-12,9,5,LINE)
			for i: int in range(-2,3):
				line(31,m-6+i,59,m-6-i,HONEY if i%2 else CLAY)
		else:
			for x: int in [35,54]:
				r(x,m-17,3,17,BARK)
				r(x,m-17,1,17,FOG)
		_shelf(27,m-1)
	timber(28,bottom-7,38,5)
	for x: int in [30,58]:
		timber(x,bottom-20,4,20,true)
		dot(x+1,bottom-6,GOLD)

# Individual light fixtures share the light-pool centres in room_light.
func lights(target: Image, scene: String) -> void:
	img = target
	w = img.get_width()
	h = img.get_height()
	if scene in ["home","saloon"]: return
	for x: int in [26,292]:
		var cy := 19 if scene not in ["joja","hall"] else 18
		r(x-1,6,3,10,INK)
		r(x,6,1,10,HONEY)
		match scene:
			"hall","museum":
				var stone := scene=="museum"
				var dye: Array = BRASS if stone else OCEAN
				for side: int in [-1,1]:
					line(x,7,x+side*6,cy-6,LINE,2)
					line(x,7,x+side*6,cy-6,dye[4])
				r(x-5,cy-5,11,14,INK)
				r(x-4,cy-4,9,12,HONEY if stone else LIGHT)
				r(x-3,cy-4,7,11,BUTTER)
				r(x-2,cy-3,4,9,WHITE)
				for v: int in [-6,6]:
					r(x-7,cy+v,15,4,LINE)
					r(x-6,cy+v,13,2,dye[3])
					r(x-4,cy+v,9,1,dye[5])
				for u: int in [-3,3]: r(x+u,cy-4,1,10,dye[2])
				r(x-1,cy+10,3,3,OAK)
				dot(x,cy+11,GOLD)
			"joja":
				oval(x,cy+1,5,6,INK)
				oval(x,cy+1,4,5,LIGHT)
				oval(x,cy,4,4,LIME)
				oval(x-1,cy,2,3,WHITE)
				oval(x,cy-4,6,3,NAVY)
				r(x-8,cy-4,17,3,TEAL)
				r(x-7,cy-3,15,1,FOAM)
				r(x-6,cy-2,13,1,STUCCO)
			_:
				var dye: Array = PEWTER if scene=="smith" else OCEAN if scene=="shop" else WHEAT
				r(x-5,cy-6,11,15,INK)
				oval(x,cy,6,6,dye[2])
				r(x-4,cy-4,9,10,EMBER)
				r(x-3,cy-4,7,9,GOLD)
				r(x-2,cy-3,4,7,LIME)
				for dx: int in [-3,3]: r(x+dx,cy-4,1,10,dye[1])
				for j: int in range(4):
					r(x-3-j,cy-9+j,7+2*j,2,dye[3-j/2])
				r(x-7,cy-6,15,2,INK)
				r(x-6,cy-6,13,1,dye[4])
				r(x-6,cy,13,1,dye[3])
				r(x-5,cy+6,11,2,dye[3])
				dot(x,cy+7,GOLD)
