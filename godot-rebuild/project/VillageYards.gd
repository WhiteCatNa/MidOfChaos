extends "res://VillageKit.gd"
## Objects seen in use by the people on these streets. Low pieces use
## their own contact shadow. Larger silhouettes can pass behind a walker.
## The same registration is used to keep lamps and saplings out of them.
const LOTS := [
	["linen","home",Vector2(-45,15)],
	["drying","shop",Vector2(-52,-3)],
	["fish","shop",Vector2(-48,1)],
	["mail","board",Vector2(1,35)],
	["market","saloon",Vector2(34,-22)],
	["lunch","saloon",Vector2(32,1)],
	["kitchen","saloon",Vector2(-20,2)],
	["fodder","coop",Vector2(29,-10)],
	["wash","barn",Vector2(-30,-2)],
	["boots","barn",Vector2(16,1)],
	["rope","pond",Vector2(16,2)],
	["stand","hall",Vector2(21,9)],
	["well","museum",Vector2(-41,32)],
	["easel","museum",Vector2(-20,23)],
	["logs","carpenter",Vector2(23,-6)],
	["charcoal","smith",Vector2(-34,3)],
	["kiln","smith",Vector2(30,6)],
	["packing","joja",Vector2(24,4)],
	["tailor","book_court",Vector2(26,-4)],
	["trays","herb_court",Vector2(20,-1)],
	["wood","miner_court",Vector2(-22,2)],
	["coil","sail_court",Vector2(17,1)],
	["stop","bus",Vector2(-22,18)]
]
const DYE := [NAVY,TEAL,BLUE,AIR,FOAM]
var _cache := {}
var _places: Array[Dictionary]=[]
var _layout: Variant
var _wet := false
var _open := false

func locations(geometry: Dictionary) -> Array[Dictionary]:
	if is_same(_layout,geometry): return _places
	_layout=geometry
	_places=[]
	var points: Dictionary={}
	for field: String in ["landmarks","building_bases"]:
		var entries: Variant=geometry.get(field)
		if not entries is Array: return _places
		for d: Variant in entries:
			if d is Dictionary and d.get("pos") is Vector2 and d.pos.is_finite():
				points[d.get("id","")]=d.pos
	for lot: Array in LOTS:
		if not points.has(lot[1]): continue
		var foot: Vector2=points[lot[1]]+lot[2]
		_places.append({"id":lot[0],"pos":foot})
	return _places

func picture(key: String, quarter: int, rain:=false, working:=true) -> Texture2D:
	# Closed shutters only change the relevant trade. Wet days put
	# clothes and leaves under cover. The frame and feet stay fixed.
	_wet=rain and key in ["linen","tailor","drying","trays","easel"]
	_open=working and key in ["fish","lunch","market","kitchen","kiln","easel"]
	season=quarter
	var code:=key+str(quarter)+str(int(_wet))+str(int(_open))
	if _cache.has(code): return _cache[code]
	match key:
		"linen","tailor": _laundry(key=="linen")
		"drying": _rack()
		"fish": _crates()
		"mail": _postbag()
		"market": _seller()
		"lunch": _tables()
		"kitchen": _stove()
		"fodder": _sheaves()
		"wash": _trough()
		"boots": _pail()
		"rope","coil": _nets(key=="rope")
		"stand": _chalkboard()
		"well": _cistern()
		"easel": _easel()
		"logs","wood": _firewood(key=="logs")
		"charcoal": _ore()
		"kiln": _coals()
		"packing": _packages()
		"trays": _bamboo()
		"stop": _post()
		_: return null
	var tex:=ImageTexture.create_from_image(finish())
	_cache[code]=tex
	return tex

func reserve(view: Node2D, ground: Image, geometry: Dictionary) -> void:
	for item: Dictionary in locations(geometry):
		var tex:=picture(item.id,view._season)
		var half:=Vector2(tex.get_width()*.25+1.,4.)
		view._mark_ground_rect(ground,Rect2(item.pos-half,2.*half))

func paint(view: Node2D, geometry: Dictionary, bounds: Rect2) -> void:
	var minute:=float(view._state.get("minute",720.))
	var wet:=int(view._weather_code(str(view._state.get("weather",""))))>=2 or str(view._state.get("weather","")).contains("雪")
	for slot: Dictionary in locations(geometry):
		var p: Vector2=slot.pos
		if not bounds.has_point(p): continue
		var key:=str(slot.id)
		var busy:=minute>=370. and minute<1100.
		if key=="lunch" or key=="kitchen": busy=not wet and ((minute>=600. and minute<840.) or (minute>=960. and minute<1200.))
		if key=="fish": busy=view._state.get("tackle_receiving",false)
		if key=="market": busy=minute>=390. and minute<1040.
		if key=="easel":
			if view._season!=1: continue
			busy=minute>=480. and minute<1080.
		var tex:=picture(key,view._season,wet,busy)
		var sz:=tex.get_size()*.5
		var at: int=view._objects.size()
		view._add_object(tex,p,sz.x,sz.y,.5,sz.y>=18.)
		if view._objects.size()>at: view._objects[at].yard=key
		if key=="kitchen" and busy: view._push_emissive(p+Vector2(0,-4),6.,Color("ff983e"),.42)

func _laundry(domestic: bool) -> void:
	var width:=54 if domestic else 42
	canvas(width,34,831)
	for x:int in [2,width-5]:
		timber(x,3,3,30,true)
		r(x-1,7,5,3,STRAW)
		r(x-1,29,5,4,STONE)
		r(x,29,3,1,HAZE)
	var cord:=PackedInt32Array()
	for x:int in range(width):
		var y:=4+roundi(5.*sin(PI*x/float(width)))
		cord.append(y)
		dot(x,y,LINE)
		dot(x,y+1,TAN)
	if _wet: return
	var specs: Array=[[6,11,15,IVORY],[20,9,10,VERMILION],[32,13,17,BLUE]] if domestic else [[8,11,16,FOAM],[23,10,13,BUTTER]]
	for t: Array in specs:
		var x:=int(t[0])
		var width_px:=int(t[1])
		var ht:=int(t[2])
		var tint: Color=t[3]
		for i:int in width_px:
			var yy:=cord[x+i]+1
			var dx:=i%6
			var length:=ht-int(dx in [0,5])-i/6
			var color:=tint.darkened(.22) if dx==4 else tint
			r(x+i,yy,1,length+1,LINE)
			r(x+i,yy,1,length,color)
			if dx==1: r(x+i,yy+2,1,length-3,tint.lightened(.2))
			dot(x+i,yy+length-3,tint.darkened(.32))
		for xx:int in [x+1,x+width_px-2]:
			r(xx,cord[xx]-1,2,4,BARK)
			r(xx,cord[xx]-1,1,3,HONEY)

func _rack() -> void:
	canvas(42,36,513)
	for x:int in [2,36]:
		timber(x,2,4,33,true)
		r(x-1,5,6,4,HONEY)
		r(x-1,7,6,1,BARK)
	timber(0,3,42,4)
	line(4,28,38,16,WOOD,2)
	line(4,28,38,16,TAN)
	for i:int in range(1,35):
		var y:=7+roundi(2.*sin(float(i)*PI/35.))
		dot(i+3,y,BARK)
	if _wet: return
	for i:int in 5:
		var x:=8+6*i
		var y:=10+(i%3)*2
		var side:=1 if i%2 else -1
		line(x,6,x,y,BARK)
		# Dried fish tied through the tails, silver sides in sunlight.
		for dx: int in [-1,1]: line(x+dx,y-1,x,y+2,TEAL,2)
		oval(x,y+6,2,5,INK)
		oval(x,y+6,1,4,FOAM if i%2 else SAND)
		r(x-1,y+4,1,5,WHITE)
		r(x+side,y+4,1,3,BLUE)
		dot(x,y+9,NAVY)

func _crate(x:int,y:int,sx:int,sy:int) -> void:
	r(x,y,sx,sy,LINE)
	r(x+1,y+1,sx-2,sy-2,OAK)
	for j:int in range(y+3,y+sy-1,3): r(x+1,j,sx-2,1,CLAY)
	r(x+1,y+1,sx-2,1,STRAW)
	for xx:int in [x+2,x+sx-4]:
		r(xx,y+1,2,sy-2,WOOD)
		dot(xx,y+2,BUTTER)
	r(x+sx/2-2,y+3,4,1,LINE)

func _crates() -> void:
	canvas(34,18,683)
	_crate(15,4,17,12)
	_crate(1,8,17,10)
	if _open:
		for j:int in 3:
			var x:=10+j*7
			var y:=6-j*2
			oval(x,y,5,2,NAVY)
			r(x-6,y-1,3,3,BLUE)
			r(x-4,y-1,8,2,AIR if j!=1 else EMBER)
			r(x-3,y+1,7,1,IVORY)
			dot(x+3,y,NAVY)
	else:
		line(3,16,15,9,TAN,2)
		line(18,5,29,14,LIGHT,2)

func _postbag() -> void:
	canvas(24,32,33)
	timber(8,12,6,19,true)
	foundation(4,26,14,6)
	r(2,7,17,15,LINE)
	oval(10,6,8,5,LINE)
	oval(10,6,7,4,RUST)
	r(3,6,15,14,RUST)
	r(4,5,10,14,VERMILION)
	r(4,5,10,1,TANGERINE)
	r(1,7,19,4,LINE)
	r(2,7,17,1,GOLD)
	r(5,8,9,2,INK)
	r(6,13,7,5,IVORY)
	line(6,13,9,15,HONEY)
	line(12,13,9,15,HONEY)
	r(2,20,17,2,BARK)
	r(15,20,7,8,OAK)
	r(16,19,5,4,SAND)
	r(16,24,6,2,BARK)
	dot(18,24,GOLD)

func _seller() -> void:
	canvas(40,36,225)
	for x:int in [4,32]:
		timber(x,9,4,26,true)
	timber(6,19,28,12)
	r(6,22,28,5,LINE)
	for i:int in 7:
		var x:=6+i*4
		r(x,24,3,7,OAK if i%3 else CLAY)
		r(x,25,1,5,HONEY)
	# A striped ochre cloth pitched over a bamboo rail.
	for i:int in 7:
		var x:=2+i*5
		var pale:=i%2==0
		r(x,7,5,8,LINE)
		r(x,5,5,6,IVORY if pale else TANGERINE)
		r(x,9,5,1,WHITE if pale else STRAW)
		r(x,11,5,3,SAND if pale else RUST)
		r(x+1,13,3,2,TAN if pale else VERMILION)
		r(x,15,5,1,BARK)
	r(2,4,35,1,WOOD)
	# At night the removable worktop is folded down across the counter.
	if not _open:
		timber(4,15,33,12)
		r(17,18,7,5,STRAW)
		dot(20,20,LINE)
		return
	for j:int in 3:
		var colors: Array=[[LEAF,SPRIG,TIP],[RUST,EMBER,STRAW],[WINE,Color("cd7c96"),BLUSH]][j]
		var x:=9+9*j
		for t:Vector2i in [Vector2i(-2,0),Vector2i(2,0),Vector2i(0,-2)]:
			var xx:=x+t.x
			var y:=21+t.y
			oval(xx,y,2,2,colors[0])
			oval(xx-1,y-1,1,1,colors[1])
			dot(xx-1,y-2,colors[2])
	r(4,23,32,3,WOOD)
	r(4,23,32,1,STRAW)
	r(16,25,8,7,TEAL)
	r(18,25,1,6,FOAM)
	r(22,25,1,6,FOAM)

func _tables() -> void:
	canvas(42,24,143)
	for q:Vector2i in [Vector2i(9,15), Vector2i(35,18), Vector2i(16,22)]:
		r(q.x-3,q.y-4,2,5,LINE)
		r(q.x+1,q.y-4,2,5,BARK)
		oval(q.x,q.y-5,5,3,BARK)
		oval(q.x,q.y-6,4,2,HONEY)
	for x:int in [12,26]: timber(x,9,4,11,true)
	oval(21,11,13,6,LINE)
	oval(21,9,13,6,CLAY)
	oval(21,8,12,5,LIGHT)
	oval(21,8,11,4,OAK)
	for y:int in [6,10]: r(12,y,19,1,HONEY)
	if _open:
		for x:int in [15,25]:
			oval(x,7,4,2,DEEP)
			oval(x,6,4,2,IVORY)
			oval(x,6,2,1,EMBER)
		r(19,1,3,5,NAVY)
		r(20,1,1,4,MINT)
		r(19,1,3,1,GOLD)
		line(18,11,23,9,WHEAT[0])
	else:
		r(17,5,9,7,SAND)
		r(17,6,9,1,TEAL)
		r(17,8,9,1,TEAL)

func _stove() -> void:
	canvas(21,22,379)
	r(3,10,15,11,BARK)
	for y:int in [11,15,19]:
		r(4,y,13,2,CLAY)
		r(6,y,4,1,OAK)
	r(7,14,7,6,INK)
	if _open:
		oval(10,17,2,2,VERMILION)
		r(9,16,2,3,GOLD)
		dot(10,15,EMBER)
	r(1,6,19,2,LINE)
	oval(10,7,7,5,INK)
	oval(10,6,6,4,STONE)
	oval(10,5,7,2,COAL)
	r(5,4,11,1,FOG)
	r(8,1,4,3,BARK)
	r(5,8,2,2,SLATE)

func _sheaves() -> void:
	canvas(38,27,553)
	for pt: Vector2i in [Vector2i(26,10),Vector2i(12,14),Vector2i(25,17)]:
		var x:=pt.x
		var y:=pt.y
		oval(x,y,10,9,WOOD)
		oval(x,y-1,9,8,HONEY)
		for i:int in range(25):
			var k:=C._hash(i,x,y)
			var xx:=x-8+k%14
			var yy:=y-7+(k/23)%13
			line(xx,yy,xx+3,yy-int(k%3),STRAW if k%2 else OAK)
		oval(x-3,y,6,7,CLAY)
		oval(x-3,y,5,6,STRAW)
		oval(x-3,y,3,4,HONEY)
		r(x-4,y-2,2,4,OAK)
		r(x-7,y-4,2,5,BUTTER)
		r(x+4,y-6,2,14,WOOD)
		dot(x+5,y-7,IVORY)

func _trough() -> void:
	canvas(29,16,534)
	_crate(2,5,25,11)
	r(1,2,27,7,BARK)
	r(2,3,25,5,LIGHT)
	r(4,4,21,3,DEEP)
	r(5,5,19,2,AIR)
	r(6,5,6,1,FOAM)
	r(16,6,5,1,FOAM)
	dot(9,5,IVORY)
	dot(20,5,IVORY)

func _pail() -> void:
	canvas(18,17,104)
	oval(7,7,6,6,LINE)
	oval(7,7,5,5,SILL)
	oval(7,7,4,5,Color.TRANSPARENT)
	_crate(1,6,13,10)
	r(1,7,13,2,STONE)
	r(2,7,6,1,HAZE)
	r(2,13,11,1,COAL)
	line(11,11,15,2,BARK,2)
	line(12,10,16,2,HONEY)

func _nets(water: bool) -> void:
	canvas(28,25,326)
	timber(5,2,4,22,true)
	r(4,4,6,3,STRAW)
	for j:int in range(4):
		var xx:=4+5*j
		var yy:=11+j*2
		line(xx,yy,xx+5,yy-1,TEAL)
		line(xx,yy-3,xx+6,yy+3,NAVY)
		line(xx,yy,xx+3,yy+4,AIR)
		oval(xx+1,yy-2,2,2,BARK)
		oval(xx,yy-3,1,1,IVORY if j%2 else VERMILION)
	for i:int in range(3):
		var y:=21-i*2
		oval(17,y,8,3,BARK)
		oval(17,y-1,7,2,HONEY)
		oval(17,y-1,4,1,WOOD)
		r(12,y,4,1,LIGHT)
	if water:
		line(7,4,19,7,LINE)
		r(16,7,7,5,RUST)
		r(16,8,7,2,EMBER)
		r(22,10,2,2,TANGERINE)

func _chalkboard() -> void:
	canvas(18,21,224)
	line(6,2,2,20,BARK,2)
	line(11,2,16,20,BARK,2)
	timber(1,3,16,15)
	r(3,5,12,10,DEEP)
	r(5,7,7,1,IVORY)
	r(5,10,5,1,HAZE)
	r(5,12,7,1,HAZE)
	dot(13,12,TANGERINE)

func _cistern() -> void:
	canvas(38,35,511)
	for y:int in range(28,18,-1):
		oval(18,y,15,5,STONE)
		if y%4==0: continue
		oval(18,y,14,5,SILL if y%4==3 else GREY)
		for x:int in range(7+y/4%2*4,32,8): r(x,y+3,1,2,STONE)
	oval(18,19,16,6,LINE)
	oval(18,18,15,6,SHELL)
	oval(18,18,12,4,DEEP)
	oval(18,19,10,3,TEAL)
	r(12,19,6,1,FOAM)
	for x: int in [5,28]:
		timber(x,4,4,21,true)
		r(x,7,4,2,STRAW)
	timber(2,3,34,4)
	r(16,2,6,6,BARK)
	for i:int in 3:
		r(16+i*2,2,1,6,LIGHT)
	r(18,7,1,12,HONEY)
	line(32,4,35,10,BARK,2)
	r(34,9,4,3,OAK)
	_crate(24,24,11,10)

func _firewood(long_poles: bool) -> void:
	canvas(31,22,901)
	for x:int in [3,26]: timber(x,3,3,18,true)
	for j:int in 3:
		for i:int in range(3-j/2):
			var x:=6+i*6+2*j
			var y:=18-5*j
			var length:=11 if long_poles else 7
			line(x,y-2,x+length,y-6,LINE,4)
			line(x,y-3,x+length,y-7,CLAY,2)
			line(x,y-3,x+length,y-7,HONEY)
			oval(x,y,3,3,BARK)
			oval(x,y,2,2,TAN)
			r(x-1,y-1,2,1,BUTTER)
			dot(x,y,OAK)
	if season==3:
		r(8,4,14,1,WHITE)

func _ore() -> void:
	canvas(34,21,906)
	_crate(3,10,26,10)
	for j:int in 18:
		var k:=C._hash(j,salt,9)
		var x:=6+k%22
		var y:=11-k%6+absi(x-17)/4
		oval(x,y,3,3,INK)
		oval(x-1,y,2,2,COAL)
		r(x-2,y-2,3,1,SLATE)
		dot(x-1,y-1,FOG)
	r(2,14,29,3,BARK)
	r(2,14,29,1,HONEY)

func _coals() -> void:
	canvas(22,27,727)
	foundation(3,19,16,7)
	wall(4,7,14,14,STONE,COAL)
	r(8,11,7,8,INK)
	if _open:
		r(9,14,5,4,VERMILION)
		r(9,16,5,2,STRAW)
		dot(11,13,EMBER)
	r(5,4,12,4,STONE)
	r(3,2,16,4,COAL)
	r(5,2,12,1,FOG)

func _packages() -> void:
	canvas(35,22,761)
	_crate(3,4,19,16)
	_crate(19,12,15,10)
	r(20,5,11,10,BARK)
	r(21,6,9,7,TAN)
	r(23,6,2,7,STRAW)
	r(1,3,22,4,TEAL)
	r(2,3,19,1,FOAM)
	r(6,9,8,6,SAND)
	r(7,11,5,1,BARK)

func _bamboo() -> void:
	canvas(26,20,507)
	r(1,12,24,3,BARK)
	for x:int in [3,20]: timber(x,11,3,9,true)
	oval(13,9,12,5,CLAY)
	oval(13,8,11,4,HONEY)
	if _wet:
		oval(13,7,9,4,TAN)
	else:
		oval(13,8,9,3,LEAF)
		for i:int in 18:
			var k:=C._hash(i,94,63)
			r(6+k%14,6+(k/19)%4,2,1,SPRIG if k%3 else BLUSH)
		r(8,11,4,1,BUTTER)

func _post() -> void:
	# A round enamel stop sign, small timetable and cast-iron shoe.
	canvas(17,29,29)
	foundation(3,25,11,4)
	r(6,7,5,19,COAL)
	r(7,10,3,15,TEAL)
	r(7,12,1,13,FOAM)
	r(6,23,5,2,STONE)
	r(6,23,4,1,SLATE)
	r(4,14,10,8,BARK)
	r(5,15,8,6,OAK)
	r(5,15,7,5,SHELL)
	r(6,16,5,3,IVORY)
	r(6,16,4,1,RUST)
	r(6,18,2,1,FOG)
	dot(10,18,SLATE)
	oval(8,8,8,8,COAL)
	oval(8,7,7,7,HONEY)
	oval(8,7,6,6,TEAL)
	r(5,3,7,8,WHITE)
	r(4,4,9,6,IVORY)
	r(5,5,7,3,BLUE)
	r(5,5,3,1,FOAM)
	r(8,5,1,3,SAND)
	r(6,3,5,1,SAND)
	for x: int in [5,10]:
		r(x,11,2,2,COAL)
		r(x,9,2,1,STRAW)
		dot(x,9,WHITE)
	if season==3:
		r(4,1,8,1,Color("cbdfea"))
		r(6,0,6,1,Color("e8f1f5"))
	else:
		r(4,1,6,1,BUTTER)
		dot(3,2,LIME)
	r(2,27,3,1,GREEN if season!=3 else HAZE)
	dot(2,26,TIP if season!=3 else WHITE)

func flower_box(spec: Dictionary, quarter:int, flowers:Array) -> Texture2D:
	var kind:=str(spec.get("kind","timber_rect"))
	var width:=roundi(float(spec.size.x)*2.)
	var height:=roundi(float(spec.size.y)*2.)
	var variant:=int(spec.get("variant",0))
	var code:="box-%s-%d-%d-%d-%d"%[kind,width,height,quarter,variant]
	if _cache.has(code):return _cache[code]
	season=quarter
	canvas(width+4,height+6,variant+73)
	if kind=="stone_round":
		oval(w/2,h-7,width/2,6,STONE)
		oval(w/2,h-9,width/2,6,SILL)
		oval(w/2,h-10,width/2,5,SHELL)
		oval(w/2,h-10,width/2-2,4,BARK)
	else:
		if kind=="stone_rect":foundation(2,h-7,width,7)
		else:
			timber(2,h-7,width,7)
			for x:int in [4,w-6]:
				r(x,h-7,2,6,WOOD)
				dot(x,h-5,STRAW)
		r(2,h-11,width,4,BARK)
		r(2,h-11,width,1,CLAY)
	var foliage: Array=[
		[ROOT,LEAF,GREEN,SPRIG,TIP], [ROOT,LEAF,Color("458547"),GREEN,Color("9cc648")],
		[Color("664931"),Color("856436"),Color("b79a47"),STRAW,GOLD],
		[TEAL,Color("456864"),Color("68948c"),HAZE,WHITE]][quarter]
	var k:=0
	for i:int in range(width-2):
		k=C._hash(i,variant,19)
		var height_leaf:=3+k%6
		var bottom:=h-7
		var x:=3+i
		r(x,bottom-height_leaf,2,height_leaf+1,foliage[0])
		r(x,bottom-height_leaf-1,2,3,foliage[1])
		r(x-1,bottom-height_leaf,2,1,foliage[3])
		dot(x,bottom-height_leaf-1,foliage[4])
		if k%3==1:
			r(x+1,bottom-3,2,2,foliage[2])
			dot(x+1,bottom-3,foliage[3])
	for i:int in range(5,w-4,4):
		k=C._hash(i+variant,31,17)
		var y:=maxi(2,h-13-k%5)
		var tint:Color=flowers[(variant+(k/9)%2)%flowers.size()]
		r(i-1,y,3,2,tint.darkened(.19))
		r(i,y-1,2,3,tint)
		dot(i-1,y,IVORY)
		dot(i,y,BUTTER)
	if quarter==3:r(5,h-7,width-5,1,WHITE)
	var tex:=ImageTexture.create_from_image(img)
	_cache[code]=tex
	return tex

# The visiting painter keeps the last light of the bay. In the rain the
# canvas goes back in its waxed cover. The three feet stay exactly put.
func _easel() -> void:
	canvas(26,33,393)
	timber(11,0,4,31,true)
	for side: int in [-1,1]:
		var foot:=12+side*9
		line(11,4,foot-1,29,LINE,4)
		line(12,5,foot,29,HONEY,2)
		r(foot-1,30,4,3,WOOD)
	r(1,5,24,17,LINE)
	r(2,6,22,15,TAN)
	if _wet or not _open:
		r(2,5,22,16,TEAL)
		for x: int in [3,5,17,19,21]: r(x,6,1,14,BLUE)
		r(2,7,22,2,AIR)
		r(2,9,22,1,DEEP)
		for x: int in [6,19]:
			r(x,5,2,16,BARK)
			r(x,5,1,16,STRAW)
		r(11,9,4,3,GOLD)
	else:
		r(2,5,22,16,WHITE)
		r(3,6,20,13,BLUSH)
		r(3,6,20,2,Color("6ea7c7"))
		r(4,8,5,1,LIME)
		r(18,7,5,1,SAND)
		oval(9,11,2,2,STRAW)
		oval(9,10,1,1,LIME)
		r(3,13,20,6,BLUE)
		r(3,13,20,1,FOAM)
		for i:int in 3: r(7+i%2,14+i*2,4-i,1,BUTTER)
		line(16,9,16,16,NAVY)
		for i:int in 4: r(15-i,10+i,i+1,1,WHITE)
		r(12,15,8,1,VERMILION)
		r(13,16,6,1,BARK)
		for i:int in 4: r(3,12-i,6-i,1,TEAL if i else DEEP)
	r(9,3,8,3,WOOD)
	r(9,3,7,1,GOLD)
	timber(0,21,26,4)
	r(2,18,6,6,DEEP)
	r(3,19,4,4,SEA)
	r(4,19,1,4,FOAM)
	line(5,19,2,14,BARK)
	dot(2,14,EMBER)
