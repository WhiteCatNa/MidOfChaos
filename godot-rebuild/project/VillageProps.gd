extends "res://VillageKit.gd"
## Common harbour fittings. The lantern glass and scarecrow's wick
## share their exact positions with the pools of light after dusk.
const SNOW := Color("e8f1f5")
const FROST := Color("cbdfea")
const INDIGO := Color("316288")

func make(key: String) -> Image:
	match key:
		"shipping": _locker()
		"notice": _notice()
		"lamp": _lamp()
		"bench": _bench()
		"signpost","sign_foundry","sign_bus": _fingerpost(key)
		"bollard": _cleat()
		"planter": _flowers()
		"scarecrow": _straw_friend()
		_: return null
	return img

func _locker() -> void:
	canvas(24,22,4)
	# Blue-painted lid, dark slot, hemp handle and a sealed waybill.
	r(1,7,22,14,INK)
	r(2,8,20,12,WOOD)
	for i: int in range(4):
		var x := 3+i*5
		r(x,10,4,9,CLAY if i<3 else WOOD)
		r(x,10,1,9,TAN if i<3 else OAK)
		r(x+1,12,2,5,OAK if i<3 else CLAY)
	r(2,19,20,1,BARK)
	for xx: int in [2,19]:
		r(xx,10,3,12,COAL)
		r(xx+1,10,1,10,SLATE)
		r(xx,11,2,1,HAZE)
		dot(xx+1,18,GOLD)
	for j: int in range(4):
		r(3-j,3+j,18+j*2,5,INK)
		r(4-j,4+j,16+j*2,3,TEAL)
		r(5-j,4+j,12+j*2,1,AIR)
	r(1,8,22,1,SEA)
	r(1,9,22,1,DEEP)
	r(7,5,11,2,NAVY)
	r(8,5,9,1,INK)
	if season==3:
		r(3,3,17,1,SNOW)
		r(2,4,6,1,FROST)
		r(1,5,4,1,SNOW)
		r(19,5,3,1,FROST)
	r(7,11,10,7,BARK)
	r(8,11,8,6,STUCCO)
	line(8,11,11,14,OAK)
	line(15,11,12,14,OAK)
	r(11,13,2,2,VERMILION)
	dot(11,13,TANGERINE)
	for x: int in [1,20]:
		r(x,16,3,2,COAL)
		r(x,16,2,1,GOLD)

func _notice() -> void:
	canvas(44,38,39)
	for xx: int in [4,35]:
		timber(xx,8,5,29,true)
		foundation(xx-1,33,7,5)
		r(xx-1,30,7,3,BARK)
		r(xx-1,30,7,1,HONEY)
	timber(3,10,38,19)
	r(5,12,34,15,BARK)
	for i: int in range(3):
		r(6,13+i*4,31,3,WOOD)
		dot(6,14+i*4,OAK)
	# Three ragged corners and three different seals.
	for row: Array in [[7,15,9,10,STUCCO,RUST],[17,13,11,12,IVORY,TEAL],[29,15,7,9,BUTTER,RUST]]:
		var x: int = row[0]
		var y: int = row[1]
		var sx: int = row[2]
		var sy: int = row[3]
		r(x+1,y+1,sx,sy,LINE)
		r(x,y,sx,sy,row[4])
		r(x+1,y+sy-1,sx-1,1,LIGHT)
		r(x+sx-2,y+sy-2,2,2,TAN)
		r(x+sx/2-1,y-1,2,2,row[5])
		dot(x+sx/2-1,y-1,TANGERINE)
		r(x+1,y+3,sx-2,1,CLAY)
		r(x+1,y+5,sx-3,1,TAN)
		if sy>10:
			r(x+1,y+7,sx-4,1,TAN)
			r(x+sx-4,y+sy-4,2,2,RUST)
	roof(0,4,44,5,OCEAN,5,1)
	oval(22,6,5,5,LINE)
	oval(22,6,4,4,STRAW)
	oval(22,6,3,3,DEEP)
	r(20,5,5,3,WHITE)
	r(21,6,3,1,CLAY)
	dot(22,7,VERMILION)
	timber(2,27,40,4)
	r(4,27,35,1,LIGHT)
	r(6,12,32,1,WOOD)

func _lamp() -> void:
	canvas(22,33,13)
	timber(3,3,5,28,true)
	r(2,1,7,4,INK)
	r(3,1,5,2,RUST)
	r(4,0,3,2,CLAY)
	r(4,0,2,1,GOLD)
	r(1,30,9,3,COAL)
	r(2,28,7,4,STONE)
	r(3,28,5,2,SLATE)
	r(3,28,3,1,HAZE)
	r(2,25,7,3,NAVY)
	r(3,26,5,1,HONEY)
	# Forged bracket with a brass curl.
	line(7,11,14,4,NAVY,2)
	r(4,4,15,3,INK)
	r(4,4,13,1,CLAY)
	r(7,5,10,1,OAK)
	r(15,6,1,4,COAL)
	r(17,5,3,3,DEEP)
	dot(18,6,HONEY)
	oval(15,10,2,3,LINE)
	r(14,9,3,2,HONEY)
	# Octagonal paper lantern and fringe, centre at (15,16).
	oval(15,16,5,6,INK)
	oval(15,16,4,5,RUST)
	oval(15,16,3,5,EMBER)
	r(13,12,4,9,GOLD)
	r(13,13,2,6,BUTTER)
	r(14,13,1,4,WHITE)
	r(11,11,9,2,LINE)
	r(12,11,6,1,HONEY)
	r(11,20,9,2,BARK)
	r(12,20,7,1,HONEY)
	r(13,21,5,2,NAVY)
	r(15,23,1,3,RUST)
	dot(15,25,GOLD)
	if season==3:
		r(3,0,5,1,SNOW)
		r(8,3,9,1,FROST)
		r(9,3,5,1,WHITE)

func _bench() -> void:
	canvas(26,17,91)
	for xx: int in [3,20]:
		r(xx,2,3,14,COAL)
		r(xx+1,2,1,11,SLATE)
		r(xx-1,15,5,2,NAVY)
		r(xx-1,15,4,1,STONE)
	for y: int in [1,5]:
		timber(2,y,22,4)
		r(3,y+1,18,1,TAN)
		r(6,y+2,9,1,OAK)
		for x: int in [4,21]: dot(x,y+2,COAL)
	timber(0,9,26,5)
	r(1,9,24,1,STRAW)
	r(3,10,19,1,TAN)
	for x: int in [0,23]:
		r(x,7,3,5,DEEP)
		r(x,7,3,1,AIR)
		r(x+1,8,1,2,SLATE)
	if season==3:
		r(3,0,19,2,FROST)
		r(4,0,16,1,SNOW)
		r(8,9,7,1,FROST)

# A sign is a carved silhouette and a painted destination. Make the point
# with the plank itself, leaving all of the inlay for the shop emblem.
const MARKS := {
	"bowl":["..#.#.#..",".#.#.#...","#########",".#######.","..#####..","...###..."],
	"fish":["....###..","#.######.","#####.#.#","#########","#.######.","....###.."],
	"hammer":["..#####..",".#######.",".##.####.","...##.##.","..##.....",".##......"],
	"clock":["..#####..",".##.#.##.",".#..#..#.",".#..##.#.",".##...##.","..#####.."],
	"bus":[".#######.","##..#..##","##..#..##","#########","#.#.#.#.#",".##...##."],
	"crate":["#########","#.#...#.#","#..#.#..#","#...#...#","#.##.##.#","#########"]
}

func _fingerpost(key: String) -> void:
	canvas(21,24,87)
	timber(8,1,5,23,true)
	r(7,1,7,2,BARK)
	r(8,0,5,2,HONEY)
	r(8,0,4,1,SNOW if season==3 else BUTTER)
	var symbols: Array=["bowl","fish"]
	var panels: Array=[RUST,TEAL]
	if key=="sign_foundry":
		symbols=["hammer","clock"]
		panels=[STONE,TEAL]
	elif key=="sign_bus":
		symbols=["bus","crate"]
		panels=[TEAL,WOOD]
	for i: int in 2:
		var y:=2+i*9
		var dx:=1 if i==0 else -1
		for j: int in 21:
			var x:=10+dx*(j-10)
			var d:=maxi(0,j-16)
			r(x,y+d,1,9-d*2,LINE)
			if j==0 or j==20: continue
			r(x,y+d+1,1,7-d*2,OAK)
			if j>=15:
				r(x,y+d+1,1,6-d*2,STRAW)
				dot(x,y+d+1,LIME)
			elif j>1:
				r(x,y+1,1,7,panels[i])
			dot(x,y+d,SNOW if season==3 and i==0 else LIGHT if j<16 else BARK)
		var pattern: Array=MARKS[symbols[i]]
		for row: int in range(pattern.size()):
			for col: int in 9:
				if pattern[row][col]=="#": dot(6+col-dx*2,y+row+1,WHITE if row<4 else BUTTER)
		dot(10-dx*8,y+4,GOLD)
		dot(10-dx*8,y+5,LINE)
		for step: int in 3:
			dot(10+dx*(5+step),y+2+step,BARK)
			dot(10+dx*(5+step),y+6-step,BARK)
	r(7,22,8,2,COAL)
	r(8,21,5,2,WOOD)
	r(9,20,1,3,HONEY)
	r(5,23,4,1,GREY)
	r(5,22,3,1,FROST if season==3 else SHELL)
	r(12,23,5,1,ROOT if season<2 else GREY)
	r(13,22,3,1,[GREEN,LEAF,CLAY,HAZE][season])
	r(15,21,2,1,[TIP,SPRIG,STRAW,SNOW][season])

# Emblems fit inside the existing eight-world-unit click region. Each
# maker left tools, a stone or some clover at the foot of the marker.
const PLANS := [
	["..#####..",".##.#.##.","#########","#.#...#.#","#.#...#.#","#########",".##.#.##.","..#####.."],
	[".#######.","..#####..","..#...#..",".#######.",".#######.",".#######.",".#######.","..#####.."],
	["...###...","..#####..",".#######.",".........",".#######.","#########","###...###","###...###"],
	["....#....","...###...","...###...","..#####..",".##.####.",".##.####.","..#####..","...###..."],
	["...###...","..#####..",".#######.","#########","#########","...###...","...###...","..#####.."],
	["...###...",".#######.",".##...##.","###...###","###...###",".##...##.",".#######.","...###..."]
]
func plan(kind: int) -> Image:
	if kind<0 or kind>=PLANS.size(): return null
	canvas(26,16,kind)
	# Built from offcuts. A low sign sits on a pair of rails, a high one
	# is pegged into a log. The stone and wood supplies stay at the site.
	var x: int=[1,9,5,2,8,1][kind]
	var y: int=[3,0,2,0,1,3][kind]
	var face: Color=[BARK,TEAL,WOOD,DEEP,ROOT,STONE][kind]
	var letter: Color=[GOLD,IVORY,STRAW,MINT,STUCCO,FOAM][kind]
	for post: int in [x+3,x+11]:
		r(post,8,3,8,LINE)
		r(post+1,9,1,6,OAK)
		r(post,13,3,1,CLAY)
	if kind in [1,3]:
		r(x+4,12,8,3,WOOD)
		r(x+5,13,6,1,HONEY)
	if kind==2:
		r(x-2,1,20,3,LINE)
		r(x-1,0,18,3,OAK)
		r(x+1,0,14,1,GOLD)
		r(x,2,16,1,HONEY)
	r(x+1,y,14,12,LINE)
	r(x,y+1,16,10,LINE)
	r(x+1,y+1,14,9,CLAY)
	r(x+2,y+1,12,9,face)
	r(x+1,y,14,1,OAK)
	r(x+1,y,8,1,LIGHT)
	r(x+1,y+10,14,1,WOOD)
	r(x+2,y+10,7,1,OAK)
	if season==3:
		r(x+1,y,12,1,FROST)
		r(x+2,y,7,1,SNOW)
	for bolt: int in [x+1,x+14]:
		r(bolt,y+5,1,2,LINE)
		dot(bolt,y+4,GOLD)
	for j: int in 8:
		var pattern: String=PLANS[kind][j]
		for i: int in 9:
			if pattern[i]=="#":
				var tone := letter if j>3 else IVORY
				if kind==4 and j<5: tone=EMBER if j<4 else VERMILION
				if kind==1 and j in [4,5,6]: tone=RUST
				dot(x+3+i,y+1+j,tone)
	if kind==4:
		for spot: Vector2i in [Vector2i(5,3),Vector2i(8,2),Vector2i(9,4)]:
			dot(x+spot.x,y+spot.y,WHITE)
	elif kind==1:
		r(x+5,y+5,5,2,BUTTER)
		r(x+6,y+5,3,2,IVORY)
		r(x+5,y+1,5,1,STRAW)
	elif kind==5:
		r(x+7,y+4,2,2,FOG)
	match kind:
		0:
			# Staves, bound with a loose hoop.
			for k: int in 4:
				var yy := 6+k%3
				r(15+2*k,yy,3,16-yy,BARK)
				r(15+2*k,yy,1,15-yy,HONEY if k%2 else OAK)
				dot(15+2*k,yy,BUTTER)
			r(14,11,10,3,COAL)
			r(15,11,8,1,SLATE)
			r(16,11,3,1,HAZE)
		1,3:
			# Low clay jars and copper sap cans waiting to be filled.
			var pos := 5 if kind==1 else 21
			oval(pos,12,4,3,LINE)
			oval(pos,12,3,3,RUST if kind==1 else OAK)
			r(pos-2,10,2,4,EMBER if kind==1 else HONEY)
			r(pos-2,11,1,2,LIGHT)
			r(pos-3,7,7,3,BARK)
			r(pos-2,8,5,1,INK)
			r(pos-2,7,5,1,TAN)
			if kind==3:
				r(pos-1,3,2,5,WOOD)
				r(pos-1,3,1,4,HONEY)
		2:
			for j: int in [1,4,21,24]:
				r(j,10+j%3,1,4,GREEN)
				r(j-1,9+j%3,3,2,IVORY if season!=3 else FROST)
				dot(j,10+j%3,STRAW)
		4:
			for log_pos: Vector2i in [Vector2i(4,13),Vector2i(10,13),Vector2i(7,9)]:
				oval(log_pos.x,log_pos.y,3,2,LINE)
				oval(log_pos.x,log_pos.y,2,2,CLAY)
				oval(log_pos.x-1,log_pos.y,1,1,LIGHT)
				dot(log_pos.x-1,log_pos.y,TAN)
		5:
			oval(20,11,4,4,COAL)
			oval(20,11,3,3,SLATE)
			oval(20,11,2,2,DEEP)
			r(18,8,3,1,HAZE)
			line(19,13,23,9,FOG)
			timber(14,12,11,4)
			r(16,12,8,1,TAN)
	var clump := 22 if kind in [1,4] else 3
	var green := FROST if season==3 else SPRIG if season!=2 else STRAW
	r(clump-2,15,5,1,ROOT)
	r(clump-1,14,3,1,LEAF)
	r(clump,12+kind%2,1,3-kind%2,green)
	dot(clump+1,13,green)
	dot(clump-2,13,green)
	return img

func _cleat() -> void:
	canvas(15,15,46)
	oval(7,12,7,2,COAL)
	oval(7,11,6,2,SLATE)
	timber(3,2,9,11,true)
	oval(7,3,6,3,INK)
	oval(7,2,5,2,TEAL)
	r(4,1,6,1,AIR)
	for i: int in range(3):
		r(2,5+i*2,11,2,BARK)
		r(2,5+i*2,10,1,HONEY)
		r(3+i,5+i*2,4,1,BUTTER)
	r(11,8,2,5,WOOD)
	dot(12,12,GOLD)

func _flowers() -> void:
	canvas(16,16,58)
	var blossom: Color = [Color("fcdfc6"),GOLD,EMBER,FROST][season]
	planter(8,8,14,blossom)
	r(3,12,10,4,LINE)
	r(4,12,8,2,RUST)
	r(3,11,10,1,HONEY)
	if season==3:
		oval(7,6,6,2,FROST)
		oval(5,5,4,2,SNOW)

func _straw_friend() -> void:
	canvas(36,37,66)
	timber(16,17,4,20,true)
	timber(2,16,31,3)
	# Loose work shirt and a square patch.
	for i: int in range(14):
		var dx := 5+i/5
		r(18-dx,15+i,2*dx,1,NAVY)
		r(19-dx,15+i,2*dx-2,1,TEAL)
		r(19-dx,15+i,4,1,BLUE)
	for side: int in [-1,1]:
		var x := 16+side*9
		timber(x,15,5,6)
		r(x,16,5,4,TEAL)
		r(x,16,5,1,AIR)
		for i: int in range(3):
			dot(18+side*(5+i),28+i%2,STRAW)
			dot(18+side*(5+i),29+i%2,OAK)
	r(19,22,4,4,CLAY)
	r(19,22,3,3,STRAW)
	r(13,14,10,4,RUST)
	r(13,14,10,2,VERMILION)
	line(14,16,9,22,RUST,2)
	line(13,16,8,21,EMBER)
	oval(18,10,6,5,LINE)
	oval(18,10,5,4,LIGHT)
	r(14,9,8,2,STRAW)
	for i: int in [15,20]: r(i,10,2,2,INK)
	r(17,13,3,1,BARK)
	oval(18,6,7,5,LINE)
	oval(18,6,6,4,HONEY)
	oval(16,4,4,2,GOLD)
	r(11,5,14,2,RUST)
	oval(18,7,12,2,LINE)
	oval(18,7,11,1,STRAW)
	r(9,6,11,1,BUTTER)
	r(24,2,2,4,LEAF)
	r(25,1,3,2,SPRIG)
	r(28,17,1,4,LINE)
	oval(28,22,3,4,LINE)
	oval(28,22,2,3,EMBER)
	r(27,20,2,4,BUTTER)
	r(26,19,5,1,BARK)
	r(26,24,5,1,BARK)

# The fence is a transparent ground decal. Only the outer verge and gate
# are painted. Soil, crop, reach and placement overlays stay above it.
func boundary(edges: Array[PackedVector2Array], bounds: Rect2) -> Image:
	canvas(roundi(bounds.size.x*2.),roundi(bounds.size.y*2.),31)
	var posts: Dictionary = {}
	for edge: PackedVector2Array in edges:
		if edge.size()<2: continue
		var a := Vector2i(((edge[0]-bounds.position)*2.).round())
		var b := Vector2i(((edge[1]-bounds.position)*2.).round())
		var delta := b-a
		var run := maxi(absi(delta.x),absi(delta.y))
		if run<3: continue
		var flat := absi(delta.x)>absi(delta.y)
		var steps := maxi(1,roundi(run/17.))
		for i: int in range(steps+1):
			var p := a+Vector2i((Vector2(delta)*i/steps).round())
			var end := i==0 or i==steps
			var entrance := end and p.y==24 and p.x>14 and p.x<w-14
			var key := C._hash(p.x,p.y,salt)
			var height := 17 if entrance else (12 if end else 10+key%3)
			posts[p] = [height,entrance,key,end]
		if flat:
			var left := mini(a.x,b.x)
			var y := a.y
			r(left,y,run,3,Color("32402a49"))
			for x: int in range(left,left+run,2):
				var k := C._hash(x,y,salt)
				r(x,y+1,2,1+k%3,Color("82714c59"))
			timber(left,y-5,run,3)
			timber(left,y-9,run,4)
			r(left,y-9,run,1,LIGHT if season!=3 else SNOW)
			for x: int in range(left+1,left+run-3,6):
				var k := C._hash(x,y,salt)
				if k%3==0: r(x,y-8,3,1,HONEY if season!=3 else FROST)
				if k%3==2: r(x,y-4,3,1,CLAY)
		else:
			var x := a.x
			var top := mini(a.y,b.y)
			r(x-2,top+2,6,run,Color("2c39254d"))
			r(x-1,top,3,run,BARK)
			r(x,top,1,run,OAK if season!=3 else FROST)
			for y: int in range(top+2,top+run-2,4):
				if C._hash(x,y,salt)%4==1: r(x, y,1,2,LIGHT)
	for key: Vector2i in posts:
		var v: Array = posts[key]
		_stake(key.x,key.y,v[0],v[1],v[2],v[3])
	return img

func _stake(x: int,y: int,height: int,entrance: bool,k: int,end: bool) -> void:
	var top := y-height
	var width := 7 if end else 5
	var left := x-width/2
	oval(x+2,y+1,width-1,2,Color("242e335d"))
	timber(left,top,width,height+1,true)
	r(left+1,top+1,1,height-3,TAN)
	if end: r(left+2,top+3,2,height-5,OAK)
	r(left,top,width,3,LINE)
	r(left+1,top,width-2,2,HONEY)
	r(left+1,top,width-3,1,BUTTER if season!=3 else SNOW)
	if season==3: r(left+1,top-1,width-3,1,FROST)
	dot(x,y-7,INK)
	dot(x,y-4,INK)
	if entrance:
		r(x-4,top-1,9,5,LINE)
		r(x-3,top,7,2,TEAL)
		r(x-3,top,7,1,AIR if season!=3 else FROST)
		r(x-1,top-4,3,3,WOOD)
		r(x-1,top-4,2,2,GOLD)
		r(x-4,top+4,9,2,BARK)
		r(x-3,top+4,7,1,STRAW)
		r(x-2,top+6,5,6,RUST)
		r(x-1,top+6,2,5,VERMILION)
		r(x-1,top+7,3,2,GOLD)
		dot(x,top+9,GOLD)
	if end or k%3==0:
		var cold := season==3
		var base := ROOT if season!=2 else BARK
		var leaf := [GREEN,LEAF,OAK,SLATE][season] as Color
		var tip := [SPRIG,SPRIG,STRAW,FROST][season] as Color
		var blossom := [Color("fcdfc6"),GOLD,EMBER,SNOW][season] as Color
		var u := 1 if x>w/2 else -1
		if entrance: u = -u
		var off := 4 if end else 3
		for j: int in range(10 if end else 5):
			var t := C._hash(x,j,k)
			var px := x+u*(off+t%4)
			var py := y-j+2
			r(px-1,py,4,3,base)
			r(px-1,py-1,4,2,leaf)
			r(px-1,py-1,2,1,tip)
			if cold or t%4==1:
				r(px-1,py-2,2+int(cold),2,blossom)
				dot(px-1,py-2,WHITE)
		if not entrance and end:
			oval(x-u*2,y,4,2,base)
			oval(x-u*2,y-1,4,1,leaf)
			r(x-u*2,y-2,2,1,tip)
			dot(x-u*3,y-3,blossom)
