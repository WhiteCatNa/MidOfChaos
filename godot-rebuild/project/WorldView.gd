extends Node2D
class_name SampleWorldView
## The Core remains authoritative. All presentation pixels use half-world-unit
## steps, so the normal 4x camera displays a stable two-screen-pixel art grid.
const ArtSource = preload("res://Art.gd")
const PIXEL: float = 0.5
const TIMBER: Color = Color("81472c")
const SHADOW: Color = Color(0.16, 0.23, 0.10, 0.24)
var _art: SampleArt = ArtSource.new()
var _font: Font
var _state: Dictionary = {}
var _time: float = 0.0
var _terrain: Texture2D
var _terrain_seed: int = -1
var _season: int = -1
var _grass: Array[Color] = []
var _dirt: Array[Color] = []
const SEASON_GROUND: Array = [
	{"grass":["76ad41","78af43","74ab40"],"dirt":["e3af60","e8b86b","d9a353"],"edge":"538c32","dark":"579835","light":"9ecb57","sand":"edcc87"},
	{"grass":["599b39","5d9e3c","569737"],"dirt":["e5b465","eabc73","dca85e"],"edge":"397334","dark":"3d8035","light":"8cbb4d","sand":"edcc87"},
	{"grass":["c6a34c","c9a750","c2a049"],"dirt":["d0a05d","ddae6d","c59655"],"edge":"92753b","dark":"aa793d","light":"e4c476","sand":"dbc390"},
	{"grass":["e7f0f4","eaf3f7","e2edf3"],"dirt":["b5a38f","bfad99","aa9d8d"],"edge":"a0bacb","dark":"c3d6e1","light":"f7fbfc","sand":"d4ccb8"}
]
var _objects: Array[Dictionary] = []
var _plants: Array[Dictionary] = []
var _mine_effect := ""
var _mine_effect_at := Vector2.ZERO
var _mine_effect_age := 1.0
var _last_hp := 100.0
var _hurt_age := 1.0
var _animal_positions: Dictionary = {}
var _animal_moving: Dictionary = {}

func setup(font: Font) -> void:
	_font = font
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = false
	_create_plant_layout()
	queue_redraw()

func update_state(state: Dictionary, delta: float) -> void:
	var current_positions: Dictionary = {}
	_animal_moving.clear()
	for animal: Dictionary in state.get("husbandry",{}).get("animals",[]):
		var key := _animal_key(state, animal)
		var position: Vector2 = animal.get("actual_pos",animal.get("pos",Vector2.ZERO))
		if _animal_positions.has(key) and _animal_positions[key] != position:
			_animal_moving[key] = true
		current_positions[key] = position
	_animal_positions = current_positions
	_state = state
	_time += maxf(delta, 0.0)
	_mine_effect_age += maxf(delta,0.0)
	_hurt_age += maxf(delta,0.0)
	var hp := float(state.get("hp",100))
	if hp < _last_hp: _hurt_age = 0.0
	_last_hp = hp
	var world_seed: int = int(state.get("seed", 20261106))
	var season: int = clampi(int(state.get("season",0)),0,3)
	if _terrain == null or world_seed != _terrain_seed or season != _season:
		_terrain_seed = world_seed
		_season = season
		_art.set_season(season)
		_grass.clear()
		_dirt.clear()
		for value: String in SEASON_GROUND[season]["grass"]: _grass.append(Color(value))
		for value: String in SEASON_GROUND[season]["dirt"]: _dirt.append(Color(value))
		_make_ground(world_seed)
	queue_redraw()

func _animal_key(state: Dictionary, animal: Dictionary) -> String:
	return "%s/%d/%d/%d" % [str(state.get("scene_key","")),int(animal.get("epoch",0)),int(animal.get("area_id",-1)),int(animal.get("index",-1))]

func icon(id: int) -> Texture2D:
	return _art.item(id)

func portrait(id: int) -> Texture2D:
	return _art.npc(id)

func _draw() -> void:
	if _state.is_empty():
		return
	_objects.clear()
	var scene: String = str(_state.get("scene_key", "overworld"))
	if scene == "overworld":
		_draw_outdoors()
	elif scene == "mine":
		_draw_mine()
	else:
		_draw_room(scene)
	_draw_people(scene)
	_objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["feet"].y) < float(b["feet"].y))
	for object: Dictionary in _objects:
		_paint_object(object)
	if scene in ["overworld","coop","barn"]:
		_draw_husbandry_badges()
	if scene == "mine":
		_draw_mine_light()
		_draw_mine_effect()
	_draw_evening(scene)

func _snap(value: float) -> float:
	return roundf(value / PIXEL) * PIXEL

func _snap_point(point: Vector2) -> Vector2:
	return Vector2(_snap(point.x), _snap(point.y))

func _hash(x: int, y: int, seed_value: int) -> int:
	return (x * 73856093 ^ y * 19349663 ^ seed_value * 83492791) & 0x7fffffff

func _road_y(x: float) -> float:
	return _snap(248.0 + sin(x * 0.014 + 0.4) * 3.0 + sin(x * 0.031) * 1.5)

func _make_ground(world_seed: int) -> void:
	var broad: FastNoiseLite = FastNoiseLite.new()
	broad.seed = world_seed % 2147483647
	broad.frequency = 0.036
	broad.fractal_octaves = 1
	var image: Image = Image.create(1280, 720, false, Image.FORMAT_RGB8)
	var spurs: Array[Vector2] = [Vector2(72,240),Vector2(160,232),Vector2(232,228),Vector2(112,224)]
	for x: int in range(1280):
		var wx: float = float(x) * PIXEL
		var coast_edge: float = _snap(201.0 + broad.get_noise_2d(wx, 181.0) * 5.0)
		var road_y: float = _road_y(wx)
		var road_width: float = 5.5 + _snap(sin(wx * 0.063) * 0.6)
		for y: int in range(720):
			var wy: float = float(y) * PIXEL
			var n: float = broad.get_noise_2d(wx, wy)
			var h: int = _hash(x, y, world_seed)
			var color: Color
			if wy < coast_edge:
				color = Color(SEASON_GROUND[_season]["sand"]) if n > -0.35 else Color(SEASON_GROUND[_season]["sand"]).darkened(0.025)
				if h % 151 == 0:
					color = Color("d4ad68")
			else:
				color = _grass[1] if n > 0.55 else (_grass[2] if n < -0.58 else _grass[0])
				if wy < coast_edge + PIXEL:
					color = Color(SEASON_GROUND[_season]["edge"])
			var distance: float = absf(wy - road_y)
			if wy >= road_y and wy <= 295.0:
				var mine_x := 568.0 + sin((wy-road_y)*0.05)*2.0
				distance = minf(distance,absf(wx-mine_x)+2.5)
			for door: Vector2 in spurs:
				if wy >= door.y and wy <= road_y + 1.0:
					distance = minf(distance, absf(wx - door.x) + 2.7)
			if wy > 208.0 and distance <= road_width + PIXEL:
				if distance > road_width:
					color = Color("a7793e")
				elif distance > road_width - 1.0:
					color = Color("ce964c") if h % 5 != 0 else _grass[0]
				else:
					color = _dirt[0]
					if h % 49 == 0:
						color = _dirt[1]
					elif h % 103 == 0:
						color = _dirt[2]
			image.set_pixel(x, y, color)
	# Sparse, small pixel tufts create patches without a fuzzy noise overlay.
	for i: int in range(1150):
		var x: int = 16 + _hash(i, 83, world_seed) % 1248
		var y: int = 410 + _hash(i, 137, world_seed) % 294
		if image.get_pixel(x,y) not in _grass:
			continue
		for offset: Vector2i in [Vector2i(-1,0),Vector2i(0,-1),Vector2i(0,0),Vector2i(1,0),Vector2i(1,-2)]:
			image.set_pixel(x+offset.x,y+offset.y,Color(SEASON_GROUND[_season]["dark"]))
		image.set_pixel(x,y-2,Color(SEASON_GROUND[_season]["light"]))
		image.set_pixel(x+2,y-1,Color(SEASON_GROUND[_season]["light"]))
	# Sandy flecks and little pebbles are grouped around the exposed upper flats.
	for i: int in range(210):
		var x: int = 14 + _hash(i, 29, world_seed) % 1250
		var y: int = 198 + _hash(i, 47, world_seed) % 182
		image.set_pixel(x,y,Color("f4d994"))
		if i % 3 == 0:
			image.set_pixel(x+1,y,Color("c9a263"))
	_terrain = ImageTexture.create_from_image(image)

func _create_plant_layout() -> void:
	_plants = [
		{"id":4,"p":Vector2(27,228),"h":30.0},{"id":0,"p":Vector2(34,238),"h":7.0},
		{"id":4,"p":Vector2(109,225),"h":30.0},{"id":0,"p":Vector2(102,234),"h":7.0},
		{"id":2,"p":Vector2(91,239),"h":5.0},{"id":0,"p":Vector2(113,239),"h":6.0},
		{"id":4,"p":Vector2(202,227),"h":31.0},{"id":0,"p":Vector2(191,233),"h":7.0},
		{"id":2,"p":Vector2(182,241),"h":5.0},{"id":3,"p":Vector2(285,233),"h":32.0},
		{"id":0,"p":Vector2(277,241),"h":7.0},{"id":2,"p":Vector2(270,246),"h":5.0},
		{"id":4,"p":Vector2(303,285),"h":30.0},{"id":0,"p":Vector2(294,292),"h":7.0},
		{"id":3,"p":Vector2(137,298),"h":30.0},{"id":0,"p":Vector2(147,300),"h":7.0},
		{"id":0,"p":Vector2(94,271),"h":7.0},{"id":2,"p":Vector2(95,275),"h":5.0},
		{"id":4,"p":Vector2(353,237),"h":30.0},{"id":4,"p":Vector2(399,249),"h":31.0},
		{"id":3,"p":Vector2(460,285),"h":30.0},{"id":0,"p":Vector2(470,291),"h":7.0},
		{"id":4,"p":Vector2(554,255),"h":31.0},{"id":0,"p":Vector2(564,260),"h":7.0}
	]

func _draw_outdoors() -> void:
	if _terrain != null:
		draw_texture_rect(_terrain, Rect2(0,0,640,360),false)
	_draw_sea()
	_draw_dike()
	_add_object(_art.mine_prop(0,64),_place("mine",Vector2(568,292)),100,32,0.5,true)
	for x: int in range(104,128,4):
		draw_rect(Rect2(x,178,3.5,51),Color("ac713d"))
		draw_rect(Rect2(x,178,0.5,51),Color("d49752"))
		draw_rect(Rect2(x+3,178,0.5,51),Color("79482c"))
	for p: Vector2 in [Vector2(104,181),Vector2(127,181),Vector2(104,226),Vector2(127,226)]:
		draw_rect(Rect2(p-Vector2(1,0.5),Vector2(2,1.5)),Color("774a30"))
		draw_rect(Rect2(p-Vector2(0.5,0.5),Vector2(1,0.5)),Color("d6a464"))
	if bool(_state.get("has_boat",false)):
		_add_object(_art.prop(9),Vector2(112,224),21,32,0.5,true)
	for entry: Array in [["home",Vector2(72,240),48.0,44.0,0.5],["shop",Vector2(160,232),52.0,44.0,0.78],["saloon",Vector2(232,228),64.0,55.0,0.5]]:
		var feet: Vector2 = _place(str(entry[0]),entry[1])
		_add_object(_art.building(str(entry[0])),feet,float(entry[2]),float(entry[3]),float(entry[4]),true)
		for i: int in range(3):
			var p: Vector2 = _snap_point(feet+Vector2(float(i%2)-2,float(i*2)+1))
			draw_rect(Rect2(p,Vector2(4,1.5)),Color("bfa56e"))
			draw_rect(Rect2(p,Vector2(4,0.5)),Color("ecd294"))
	for entry: Array in [["museum", 0.5], ["smith", 51.5 / 95.0]]:
		var feet: Variant = _optional_place(entry[0])
		if feet is Vector2:
			_add_object(_art.building(entry[0]), feet, 64.0, 44.0, entry[1], true)
	for key: String in ["coop","barn"]:
		var building := _art.livestock_building(key)
		var texture := building.get("texture") as Texture2D
		if texture != null:
			_add_object(texture,_place(key,Vector2.ZERO),texture.get_width()*PIXEL,texture.get_height()*PIXEL,float(building.get("anchor",0.5)),true)
	_furniture(3,_place("shipping",Vector2(20,248)),18,15)
	_furniture(11,_place("quests",Vector2(188,214)),19,17)
	if bool(_state.get("cart_today",false)):
		_add_object(_art.farm_prop(0,56),_place("cart",Vector2(300,204)),100,28,0.5,true)
	for plant: Dictionary in _plants:
		_add_object(_art.plant(int(plant["id"])),plant["p"],100,32.0 if int(plant["id"])>=3 else (6.0 if int(plant["id"])==2 else 7.0),0.5,int(plant["id"])>=3)
	for i: int in range(19):
		var point: Vector2 = Vector2(18+((i*83+31)%605),118+((i*29+13)%57))
		if point.y >= _waterline(point.x)+2:
			_add_object(_art.plant(1),point,100,8)
	_draw_yards()
	_draw_farm()
	_draw_machines()
	_draw_husbandry_contents()
	for rock: Dictionary in _state.get("rocks",[]):
		var p: Vector2 = _snap_point(rock.get("pos",Vector2.ZERO))
		if p.y < _waterline(p.x): continue
		var base: Color = Color("7f877a") if bool(rock.get("flipped",false)) else Color("9b9a83")
		draw_rect(Rect2(p-Vector2(3,1.5),Vector2(6,2)),Color("62705f"))
		draw_rect(Rect2(p-Vector2(2.5,2.5),Vector2(5,2.5)),base)
		draw_rect(Rect2(p-Vector2(1.5,3),Vector2(3,0.5)),Color("d1c9a1"))
	for bubble: Dictionary in _state.get("bubbles",[]):
		var p: Vector2 = _snap_point(bubble.get("pos",Vector2.ZERO))
		if bool(bubble.get("dug",false)) or p.y < _waterline(p.x): continue
		var phase: int = int(_time*2+float(int(p.x)%3))%2
		draw_rect(Rect2(p-Vector2(0.5,0.5),Vector2(1,1)),Color("946f3b"))
		draw_rect(Rect2(p+Vector2(1,-1-phase*0.5),Vector2(0.5,0.5)),Color("fff0bd"))
	for bit: Dictionary in _state.get("drift",[]):
		if bool(bit.get("taken",false)): continue
		var p: Vector2 = bit.get("pos",Vector2.ZERO)
		if p.y >= _waterline(p.x): _add_object(_art.item(int(bit.get("icon",6))),p,6,6)
	for plot: Dictionary in _state.get("plots",[]):
		var p: Vector2 = _snap_point(plot.get("pos",Vector2.ZERO))
		if p.y < _waterline(p.x): continue
		_pixel_shadow(p,6,1,Color(0.35,0.27,0.12,0.18))
		for offset: float in [-6.0,6.0]:
			draw_rect(Rect2(p+Vector2(offset,-3),Vector2(0.5,6)),Color("9d682f"))
		if bool(plot.get("occupied",false)): _add_object(_art.item(int(plot.get("icon",0))),p,5,5)

func _draw_sea() -> void:
	# Solid palette bands and discrete reflected pixels; no smooth depth gradient.
	for band: int in range(3):
		var color: Color = [Color("367fac"),Color("429cc5"),Color("60b4d4")][band]
		for x: int in range(640):
			var water_y: float = _snap(_waterline(float(x)))
			var top: float = 0.0 if band==0 else water_y-(12.0 if band==1 else 4.0)
			var height: float = maxf(0.0,water_y-12.0) if band==0 else (8.0 if band==1 else 4.0)
			if height > 0: draw_rect(Rect2(x,top,1,height),color)
	for x: int in range(0,640,2):
		var level: float = _snap(_waterline(float(x)))
		if (x/2+int(_time*2))%5 < 3:
			draw_rect(Rect2(x,level-0.5,1.5,0.5),Color("b7e5e6"))
	for i: int in range(160):
		var x: float = float((i*79+27)%635)
		var y: float = float((i*23+17)%175)
		if y >= _waterline(x)-6: continue
		var step: float = float((int(_time*1.5)+i)%3)*PIXEL
		draw_rect(Rect2(x+step,y,2,PIXEL),Color("77c5df"))
		if i%4==0: draw_rect(Rect2(x+step+PIXEL,y-PIXEL,PIXEL,PIXEL),Color("a5dbe8"))

func _waterline(x: float) -> float:
	var levels: Array = _state.get("waterline_samples",[])
	if levels.size()>1:
		var spacing: float = 640.0/float(levels.size()-1)
		var index: int = clampi(int(x/spacing),0,levels.size()-2)
		return lerpf(float(levels[index]),float(levels[index+1]),clampf((x-float(index)*spacing)/spacing,0,1))
	return float(_state.get("waterline",130.0))

func _draw_dike() -> void:
	draw_rect(Rect2(0,184,640,9),Color("677b78"))
	for row: int in range(2):
		var y: float = 184.5+float(row*4)
		for i: int in range(44):
			var x: float = float(i*15-row*7)
			if x>98 and x<128: continue
			draw_rect(Rect2(x,y,14.5,3.5),Color("9caa96"))
			draw_rect(Rect2(x,y,14.5,PIXEL),Color("d2d3b0"))
			draw_rect(Rect2(x+14,y+PIXEL,PIXEL,3),Color("788f80"))
	# The visible stair opening is not a new collision rule.
	draw_rect(Rect2(104,184,24,9),Color("bd9558"))
	for y: int in range(184,193,2): draw_rect(Rect2(104,y,24,PIXEL),Color("8a6537"))

	if _season == 3:
		for span: Vector2 in [Vector2(0,104),Vector2(129,640)]:
			draw_rect(Rect2(span.x,184,span.y-span.x,1),Color("eaf3f7"))

func _draw_yards() -> void:
	for i: int in range(10):
		var x: float = _snap(39.0+float(i)*4.5)
		if x>65 and x<78: continue
		var y: float = _snap(242.0+sin(float(i)*2.9)*0.5)
		draw_rect(Rect2(x,y,3.5,2.5),Color("8e9471"))
		draw_rect(Rect2(x,y,3.5,PIXEL),Color("c4c39a"))
	for p: Vector2 in [Vector2(143,234),Vector2(177,235),Vector2(212,232),Vector2(253,231)]:
		_add_object(_art.plant(2),p,100,6)

func _draw_farm() -> void:
	var focused: Dictionary = _state.get("farm_focus",{})
	for tile: Dictionary in _state.get("farm",[]):
		var p: Vector2 = _snap_point(tile.get("pos",Vector2.ZERO))
		if bool(tile.get("tilled",false)) or int(tile.get("crop",0))>0:
			var wet := bool(tile.get("watered",false))
			var color := Color("86512f") if wet else Color("b67b40")
			draw_rect(Rect2(p-Vector2(4,3.5),Vector2(8,7)),Color("754e31"))
			draw_rect(Rect2(p-Vector2(3.5,3),Vector2(7,6)),color)
			for dy: float in [-2.0,0.0,2.0]:
				draw_rect(Rect2(p+Vector2(-3,dy),Vector2(6,PIXEL)),Color("70472e") if wet else Color("986335"))
			if wet:
				draw_rect(Rect2(p+Vector2(2,-2),Vector2(PIXEL,PIXEL)),Color("a2b2a4"))
			if bool(tile.get("fertilized",false)):
				for offset: Vector2 in [Vector2(-2.5,-1.5),Vector2(1.5,1.5)]:
					draw_rect(Rect2(p+offset,Vector2(PIXEL,PIXEL)),Color("e1c481"))
			var crop_id := int(tile.get("crop",0))
			if crop_id>0:
				var ratio := float(tile.get("stage",0))/maxf(1,float(tile.get("need",1)))
				if bool(tile.get("ready",false)):
					var native_height := 28 if bool(tile.get("giant",false)) else 14
					_add_object(_art.crop(crop_id,native_height),p+Vector2(0,1),100,float(native_height)*PIXEL)
				elif ratio>=0.65:
					_add_object(_art.crop(crop_id,10),p+Vector2(0,1),100,5)
				else:
					var height := 1.5+floorf(ratio*4)*PIXEL
					draw_rect(Rect2(p-Vector2(PIXEL,height),Vector2(PIXEL,height)),Color("28643d"))
					draw_rect(Rect2(p-Vector2(1.5,height),Vector2(1.5,PIXEL)),Color("7cb83e"))
					draw_rect(Rect2(p+Vector2(0,-height-PIXEL),Vector2(1.5,PIXEL)),Color("a2ce49"))
			var tier := int(tile.get("sprinkler_tier",0))
			if tier>0: _add_object(_art.farm_prop(2+tier,12),p,100,6)
		if not focused.is_empty() and int(focused.get("index",-1))==int(tile.get("index",-2)):
			# Only the current reachable cell is outlined; uncultivated land keeps
			# its natural ground rather than becoming a permanent checkerboard.
			for corner: Vector2 in [Vector2(-4,-4),Vector2(3,-4),Vector2(-4,3),Vector2(3,3)]:
				draw_rect(Rect2(p+corner,Vector2(1,1)),Color("fff0bb"))
	if bool(_state.get("scarecrow",false)):
		_add_object(_art.farm_prop(1,34),_place("scarecrow",Vector2(20,268)),100,17)

func _draw_machines() -> void:
	for site: Dictionary in _state.get("machine_sites",[]):
		if bool(site.get("occupied",false)): continue
		var position: Vector2 = _snap_point(site.get("pos",Vector2.ZERO))
		if bool(site.get("have_kit",false)):
			_add_object(_art.machine(int(site.get("kind",0)),28),position,100,14,0.5,false,false,0.45)
		else:
			# A small illustrated construction plaque is a real, readable plan
			# point. Empty plans never pretend a finished machine already exists.
			draw_rect(Rect2(position+Vector2(-0.5,-2),Vector2(1,2)),Color("81472c"))
			draw_rect(Rect2(position+Vector2(-2.5,-5),Vector2(5,3.5)),Color("b57842"))
			_add_object(_art.machine(int(site.get("kind",0)),6),position-Vector2(0,2),100,3)
	for machine: Dictionary in _state.get("machines",[]):
		var p: Vector2 = machine.get("pos",Vector2.ZERO)
		_add_object(_art.machine(int(machine.get("kind",0)),28),p,100,14,0.5,true)
		if bool(machine.get("ready",false)):
			var icon := _art._native(_art.item(int(machine.get("output_icon",-1))),10)
			_add_object(icon,p-Vector2(0,15),100,5)
		elif int(machine.get("output",0))>0:
			draw_rect(Rect2(_snap_point(p+Vector2(-2,1)),Vector2(4,PIXEL)),Color("e7a94f"))

func _draw_room(scene: String) -> void:
	draw_rect(Rect2(-160,-130,480,360),Color("29323b"))
	draw_rect(Rect2(3,4,155,95),Color("172b2c"))
	draw_rect(Rect2(4,3,152,94),TIMBER)
	draw_rect(Rect2(8,16,144,77),Color("b97c3e"))
	var boards: Array[Color] = [Color("d7a15b"),Color("dca860"),Color("ce9551"),Color("d39b55")]
	for row: int in range(13):
		var y: float = 16.0+float(row*6)
		for col: int in range(8):
			var x: float = 8.0+float(col*22-(row%2)*11)
			var left: float = maxf(x,8)
			var right: float = minf(x+21.5,152)
			if right<=left: continue
			var color: Color = boards[(row*7+col*3)%boards.size()]
			draw_rect(Rect2(left,y,right-left,minf(5.5,93-y)),color)
			draw_rect(Rect2(left,y,right-left,PIXEL),Color("edbc72"))
			if right-left>7:
				draw_rect(Rect2(left+3,y+2.5,3.5,PIXEL),Color("bf8445"))
				draw_rect(Rect2(left+7,y+3,1,PIXEL),Color("e7b36a"))
	draw_rect(Rect2(4,2,152,15),Color("f8d39b"))
	draw_rect(Rect2(4,2,152,1.5),Color("a46736"))
	draw_rect(Rect2(4,14,152,3),Color("a46633"))
	draw_rect(Rect2(5,14,150,PIXEL),Color("edb972"))
	for x: float in [5.0,77.0,153.0]:
		draw_rect(Rect2(x,2,2,15),Color("a76836"))
		draw_rect(Rect2(x,2,PIXEL,15),Color("d39452"))
	for x: float in [25.0,113.0]:
		draw_rect(Rect2(x-1,5,21,10),TIMBER)
		draw_rect(Rect2(x+1,6,17,7),Color("6abbd1"))
		draw_rect(Rect2(x+1,6,17,PIXEL),Color("c4e9e0"))
		draw_rect(Rect2(x+8.5,6,PIXEL,7),Color("ffe2a2"))
		draw_rect(Rect2(x+1,9.5,17,PIXEL),Color("ffe2a2"))
	if scene not in ["coop","barn"]:
		_rug(Rect2(61,70,38,13))
	if scene in ["coop","barn"]:
		_draw_husbandry_contents()
	elif scene=="home":
		_rug(Rect2(23,29,27,20))
		_furniture(0,Vector2(36,40),18,24)
		_furniture(1,Vector2(112,40),17,20)
		_furniture(2,Vector2(72,52),21,15)
		_furniture(3,Vector2(128,64),16,13)
		_furniture(4,Vector2(59,28),18,22)
		_furniture(6,Vector2(72,65),9,12)
		_furniture(7,Vector2(25,67),8,10)
		_furniture(10,Vector2(141,28),9,12)
		_add_object(_art.workbench(),Vector2(128,40),100,15,0.5,true)
		_add_object(_art.pet(),Vector2(48,68),100,11)
	elif scene=="saloon":
		_furniture(5,Vector2(80,48),36,23)
		_furniture(4,Vector2(59,28),18,22)
		for x: float in [35.0,121.0]:
			_rug(Rect2(x-13,52,26,25))
			_furniture(2,Vector2(x,60),20,14)
			_furniture(6,Vector2(x,76),10,12)
	elif scene=="museum":
		for entry: Array in [["museum_artifact", 0], ["museum_mineral", 1]]:
			var feet: Variant = _optional_place(entry[0])
			if feet is Vector2:
				_add_object(_art.call("museum_case", entry[1]), feet, 32.0, 23.0, 0.5, true)
	elif scene=="smith":
		var feet: Variant = _optional_place("anvil")
		if feet is Vector2:
			_add_object(_art.call("anvil"), feet, 32.0, 23.0, 0.5, true)
	else:
		_furniture(5,Vector2(80,48),36,23)
		_furniture(4,Vector2(31,42),19,24)
		_furniture(4,Vector2(127,38),19,23)
		_furniture(3,Vector2(130,62),16,13)
		_furniture(7,Vector2(28,68),9,11)
		_furniture(10,Vector2(43,67),9,12)
	draw_rect(Rect2(69,87,22,7),Color("9e6835"))
	draw_rect(Rect2(71,87,18,3.5),Color("e8b16b"))
	draw_rect(Rect2(71,90.5,18,PIXEL),Color("ffdb97"))

func _draw_husbandry_contents() -> void:
	var data: Dictionary = _state.get("husbandry",{})
	for facility: Dictionary in data.get("facilities",[]):
		var p: Vector2 = facility.get("pos",Vector2.ZERO)
		if str(facility.get("key","")) == "incubator":
			_add_object(_art.machine(6,24),p,12,12,0.5,true)
		elif str(facility.get("key","")) == "auto_feeder":
			var q := _snap_point(p)
			draw_rect(Rect2(q+Vector2(-5,-4),Vector2(10,4)),Color("81472c"))
			draw_rect(Rect2(q+Vector2(-4.5,-3.5),Vector2(9,2)),Color("d6a464"))
			draw_rect(Rect2(q+Vector2(-4,-3),Vector2(8,1)),Color("f4c66a") if bool(data.get("auto_feed",false)) else Color("a97845"))
	for animal: Dictionary in data.get("animals",[]):
		var p: Vector2 = animal.get("pos",Vector2.ZERO)
		if bool(animal.get("incubating",false)):
			var egg := _art.livestock_product(int(animal.get("incubation_icon",71)))
			_add_object(egg,p,8,8)
			continue
		var sprite := _art.livestock_animal(int(animal.get("kind",-1)))
		var texture := sprite.get("texture") as Texture2D
		if int(animal.get("kind",-1)) == 0 and _art.has_method("chicken_motion_frame"):
			var moving := _animal_moving.has(_animal_key(_state,animal))
			var motion := "walk" if moving else "idle"
			var frame := int(_time * (8.0 if moving else 2.0)) % (4 if moving else 2)
			var animated := _art.call("chicken_motion_frame",motion,frame) as Texture2D
			if animated != null: texture = animated
		if texture == null: continue
		var feet: Vector2 = sprite.get("feet",Vector2(texture.get_width()*0.5,texture.get_height()))
		_add_object(texture,p,texture.get_width()*PIXEL,texture.get_height()*PIXEL,feet.x/float(texture.get_width()),true)

func _draw_husbandry_badges() -> void:
	var data: Dictionary = _state.get("husbandry",{})
	for animal: Dictionary in data.get("animals",[]):
		var p: Vector2 = animal.get("pos",Vector2.ZERO)
		var sprite := _art.livestock_animal(int(animal.get("kind",-1)))
		var canvas: Vector2i = sprite.get("canvas",Vector2i(24,20))
		var top := _snap_point(p-Vector2(0,canvas.y*PIXEL+2))
		var group_count := int(animal.get("group_count",1))
		if group_count > 1 and _font != null:
			var count_text := str(group_count)
			var count_rect := _animal_label_rect(count_text,top.x+10,top.y)
			_draw_animal_label(count_text,count_rect)
		if bool(animal.get("can_collect",false)):
			var icon := _art.livestock_product(int(animal.get("product_icon",-1)))
			if icon != null:
				draw_rect(Rect2(top-Vector2(3.5,7),Vector2(7,7)),Color("fff0bb"))
				var scale := minf(6.0/icon.get_width(),6.0/icon.get_height())
				var size := Vector2(maxf(PIXEL,_snap(icon.get_width()*scale)),maxf(PIXEL,_snap(icon.get_height()*scale)))
				draw_texture_rect(icon,Rect2(_snap_point(top-Vector2(size.x*0.5,3.5+size.y*0.5)),size),false)
		if int(animal.get("index",-1)) != int(data.get("focused_index",-1)) or int(animal.get("area_id",-1)) != int(data.get("focused_area",-1)) or _font == null: continue
		var text := "孵化中" if bool(animal.get("incubating",false)) else ("已喂" if bool(animal.get("fed",false)) else "待喂") + " " + ("已摸" if bool(animal.get("petted",false)) else "待摸")
		_draw_animal_label(text,_animal_status_label_rect(text,top,animal,data))

func _animal_label_rect(text: String, center_x: float, bottom: float) -> Rect2:
	# Rasterize the pixel font at its native 12px; shrinking the font request to
	# 5px loses Chinese strokes before the world camera ever scales the label.
	var width := ceilf((_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*PIXEL+2)/PIXEL)*PIXEL
	var height := ceilf((_font.get_height(12)*PIXEL+1)/PIXEL)*PIXEL
	return Rect2(_snap_point(Vector2(center_x-width*0.5,bottom-height)),Vector2(width,height))

func _animal_status_label_rect(text: String, top: Vector2, selected: Dictionary, data: Dictionary) -> Rect2:
	var rect := _animal_label_rect(text,top.x,top.y-8)
	# Lift the selected label into free space without moving any animal body.
	for attempt in range(128):
		var blocked := false
		for other: Dictionary in data.get("animals",[]):
			if int(other.get("area_id",-1)) == int(selected.get("area_id",-1)) and int(other.get("index",-1)) == int(selected.get("index",-1)): continue
			var canvas: Vector2i = _art.livestock_animal(int(other.get("kind",-1))).get("canvas",Vector2i(24,20))
			var p: Vector2 = other.get("pos",Vector2.ZERO)
			var body := Rect2(p-Vector2(canvas.x*PIXEL*0.5,canvas.y*PIXEL),Vector2(canvas)*PIXEL)
			if rect.intersects(body):
				blocked = true
				break
		if not blocked: break
		rect.position.y -= PIXEL
	return rect

func _draw_animal_label(text: String, rect: Rect2) -> void:
	draw_rect(rect,Color("29323b"))
	draw_set_transform(rect.position+Vector2(1,PIXEL),0,Vector2(PIXEL,PIXEL))
	draw_string(_font,Vector2(0,_font.get_ascent(12)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff0bb"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _rug(rect: Rect2) -> void:
	draw_rect(rect,Color("4a7779"))
	draw_rect(rect.grow(-PIXEL),Color("e9cc88"))
	draw_rect(rect.grow(-1.5),Color("568f91"))
	draw_rect(rect.grow(-2.5),Color("71aaa5"),false,PIXEL)
	for x: int in range(int(rect.position.x)+1,int(rect.end.x)-1,2):
		draw_rect(Rect2(x,rect.end.y,PIXEL,1),Color("e2c982"))

func _furniture(id: int, feet: Vector2, _width: float, _height: float) -> void:
	var texture: Texture2D = _art.furniture(id)
	if texture != null:
		_add_object(texture,feet,float(texture.get_width())*PIXEL,float(texture.get_height())*PIXEL,0.5,true)

func _draw_people(scene: String) -> void:
	for npc_data: Dictionary in _state.get("npcs",[]):
		var feet: Vector2 = npc_data.get("pos",Vector2(-999,-999))
		if scene=="overworld":
			if feet.x<0 or feet.x>640 or feet.y<24 or feet.y>360: continue
		elif feet.x<8 or feet.x>152 or feet.y<18 or feet.y>92:
			continue
		var id: int = int(npc_data.get("id",0))
		_add_object(_art.npc(id),feet,24,11.0 if id==21 else 14.0)
	var player_pos: Vector2 = _snap_point(_state.get("player",Vector2(160,236)))
	var frame: int = int(_time*8.0)%8 if bool(_state.get("moving",false)) else 0
	var sprite: Dictionary = _art.player(float(_state.get("facing",PI*0.5)),frame)
	var texture: Texture2D = sprite.get("texture") as Texture2D
	if texture!=null:
		_add_object(texture,player_pos,24,14.0,0.5,false,bool(sprite.get("mirror",false)))
		_objects.back()["hurt"] = _hurt_age<0.25

func _add_object(texture: Texture2D, feet: Vector2, max_width: float, max_height: float, anchor: float = 0.5, occludes: bool = false, mirror: bool = false, opacity: float = 1.0) -> void:
	if texture==null or texture.get_height()==0: return
	var ratio: float = minf(max_width/float(texture.get_width()),max_height/float(texture.get_height()))
	var size: Vector2 = Vector2(_snap(float(texture.get_width())*ratio),_snap(float(texture.get_height())*ratio))
	var position: Vector2 = _snap_point(feet)
	_objects.append({"texture":texture,"feet":position,"size":size,"anchor":anchor,"occludes":occludes,"mirror":mirror,"opacity":opacity})
	_pixel_shadow(position,minf(size.x*0.40,25),minf(2,size.y*0.06),Color(SHADOW.r,SHADOW.g,SHADOW.b,SHADOW.a*opacity))

func _pixel_shadow(feet: Vector2, half_width: float, height: float, color: Color) -> void:
	var width: float = maxf(1,_snap(half_width*2))
	var p: Vector2 = _snap_point(feet-Vector2(width*0.5,0))
	var h: float = maxf(PIXEL,_snap(height))
	draw_rect(Rect2(p+Vector2(PIXEL,0),Vector2(width-1,h)),color)
	draw_rect(Rect2(p+Vector2(0,PIXEL),Vector2(width,h)),color)

func _paint_object(object: Dictionary) -> void:
	var texture: Texture2D = object["texture"] as Texture2D
	var feet: Vector2 = object["feet"]
	var size: Vector2 = object["size"]
	var rect: Rect2 = Rect2(_snap_point(feet-Vector2(size.x*float(object["anchor"]),size.y)),size)
	var tint: Color = Color.WHITE
	if bool(object.get("hurt",false)): tint = Color("ffdbb2")
	tint.a = float(object.get("opacity",1.0))
	var player_pos: Vector2 = _state.get("player",Vector2.ZERO)
	if bool(object["occludes"]) and player_pos.y<feet.y and rect.has_point(player_pos-Vector2(0,6)): tint.a=0.52
	if bool(object["mirror"]):
		rect.position.x+=rect.size.x
		rect.size.x=-rect.size.x
	draw_texture_rect(texture,rect,false,tint)

func _place(key: String, fallback: Vector2) -> Vector2:
	for place: Dictionary in _state.get("places",[]):
		if str(place.get("key",""))==key: return place.get("pos",fallback)
	return fallback

func _optional_place(key: String) -> Variant:
	for place: Dictionary in _state.get("places", []):
		if str(place.get("key", "")) == key and place.get("pos") is Vector2:
			return place.pos
	return null

func _draw_evening(scene: String) -> void:
	var minute: float = float(_state.get("minute",720.0))
	var night: float = maxf(smoothstep(1030,1260,minute),1.0-smoothstep(300,390,minute))
	if scene=="overworld" and night>0.01:
		draw_rect(Rect2(0,0,640,360),Color(0.08,0.14,0.27,night*0.43))
		for point: Vector2 in [Vector2(72,232),Vector2(147,226),Vector2(232,221)]:
			var p: Vector2 = _snap_point(point)
			draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),Color(1.0,0.69,0.23,0.10))
			draw_rect(Rect2(p-Vector2(1,1),Vector2(2,2)),Color("ffd975"))
	var weather: String = str(_state.get("weather","晴"))
	if scene=="overworld" and (weather.contains("雨") or weather.contains("风")):
		draw_rect(Rect2(0,0,640,360),Color(0.16,0.25,0.36,0.10))
		for i: int in range(100):
			var p: Vector2 = _snap_point(Vector2(fmod(float(i*83)+_time*7,640),fmod(float(i*29)+_time*65,360)))
			draw_rect(Rect2(p,Vector2(PIXEL,1.5)),Color(0.73,0.88,0.96,0.45))
			draw_rect(Rect2(p+Vector2(-PIXEL,1.5),Vector2(PIXEL,1)),Color(0.73,0.88,0.96,0.30))

func play_mine_effect(kind: String, at: Vector2) -> void:
	_mine_effect = kind
	_mine_effect_at = at
	_mine_effect_age = 0.0

func _draw_mine() -> void:
	var mine: Dictionary = _state.get("mine",{})
	var floor_number := int(mine.get("floor",1))
	var depth := 0 if floor_number <= 40 else 1 if floor_number <= 80 else 2
	var earth: Array[Color] = [Color("927858"),Color("6c8184"),Color("9e7c50")]
	var wall: Array[Color] = [Color("54433e"),Color("3f5261"),Color("67473d")]
	var soil: Color = earth[depth]
	draw_rect(Rect2(-40,-16,240,144),wall[depth].darkened(0.28))
	draw_rect(Rect2(16,24,128,64),soil)
	# Random seams and clustered chips avoid a checkerboard floor. The continuous
	# walk rectangle is the Core's exact room boundary, with crags outside it.
	for i: int in range(125):
		var h := _hash(i,floor_number,938)
		var p := Vector2(18+(h%247)*0.5,26+(_hash(i,42,floor_number)%119)*0.5)
		var size := Vector2(1+(h%5)*0.5,0.5)
		draw_rect(Rect2(p,size),soil.lightened(0.07) if i%3 else soil.darkened(0.12))
		if i%9==0: draw_rect(Rect2(p+Vector2(1,0.5),Vector2(2,0.5)),soil.darkened(0.09))
	for i: int in range(21):
		var x := 12.0+i*6.5
		var h := 5.0+float(_hash(i,7,floor_number)%6)
		draw_rect(Rect2(x,24-h,7,h),wall[depth])
		draw_rect(Rect2(x,24-h,6,1),wall[depth].lightened(0.26))
		draw_rect(Rect2(x+1,24-h+2,4,0.5),wall[depth].lightened(0.1))
	for side: float in [12.0,144.0]:
		for i: int in range(11):
			var h := 4.0+float(_hash(i,int(side),floor_number)%5)
			draw_rect(Rect2(side,24+i*6,4,h),wall[depth])
			draw_rect(Rect2(side,24+i*6,0.5,h),wall[depth].lightened(0.28))
	# Overlapping boulders sit outside the walkable floor. Their uneven crowns
	# soften the room boundary without hiding legal paths behind solid scenery.
	for i: int in range(10):
		var p := Vector2(19.0+i*13.0,23.0-float(_hash(i,31,floor_number)%3)*0.5)
		_add_object(_art.mine_prop(3,32),p,100,12.0+float(i%3),0.5,false,i%2==0)
	for side: float in [6.0,154.0]:
		for i: int in range(6):
			var p := Vector2(side,30.0+i*10+float(_hash(i,int(side),floor_number)%4))
			_add_object(_art.mine_prop(3,32),p,16,12.0+float(i%3),0.5,false,i%2==0)
	draw_rect(Rect2(16,88,128,5),wall[depth])
	draw_rect(Rect2(70,86,20,5),Color("543d31"))
	for p: Vector2 in [Vector2(24,24),Vector2(137,24)]:
		_add_object(_art.mine_prop(10,24),p,100,12)
	_add_object(_art.mine_prop(2,28),mine.get("ladder",Vector2(120,36)),100,14)
	if int(mine.get("elevator",0)) >= 5:
		_add_object(_art.mine_prop(1,42),mine.get("lift",Vector2(80,56)),100,21,0.5,true)
	else:
		draw_rect(Rect2(74,52,12,4),soil.darkened(0.12))
		if _font != null: draw_string(_font,Vector2(74,53),"5",HORIZONTAL_ALIGNMENT_LEFT,-1,5,soil.lightened(0.3))
	for rock: Dictionary in mine.get("rocks",[]):
		var p: Vector2 = rock.get("pos",Vector2.ZERO)
		if bool(rock.get("broken",false)):
			draw_rect(Rect2(_snap_point(p-Vector2(2,1)),Vector2(2,0.5)),soil.darkened(0.22))
			draw_rect(Rect2(_snap_point(p+Vector2(1,-0.5)),Vector2(1.5,1)),soil.lightened(0.22))
		else:
			_add_object(_art.mine_prop(int(rock.get("sprite",3)),20),p,100,10)
	for mob: Dictionary in mine.get("mobs",[]):
		if bool(mob.get("dead",false)) or bool(mob.get("fled",false)): continue
		var p: Vector2 = mob.get("pos",Vector2.ZERO)
		var kind := int(mob.get("kind",0))
		var phase := float(mob.get("phase",0.0))
		var lift := 0.5 if kind>=5 and int(phase*5)%2 else 0.0
		_add_object(_art.mine_creature(kind,24),p-Vector2(0,lift),100,12,0.5,true,p.x>float((_state.get("player",Vector2.ZERO) as Vector2).x))
		if float(mob.get("windup",0))>0:
			var aim: Vector2 = _snap_point(mob.get("attack_target",p))
			draw_rect(Rect2(aim-Vector2(6,3),Vector2(12,6)),Color(0.92,0.49,0.22,0.24))
			draw_rect(Rect2(aim-Vector2(6,3),Vector2(12,6)),Color("ffd481"),false,0.5)
			draw_rect(Rect2(_snap_point(p-Vector2(0.5,17)),Vector2(1,3)),Color("ffdb83"))
		if bool(mob.get("fleeing",false)) and _font != null:
			draw_string(_font,_snap_point(p+Vector2(-3,-15)),"逃",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("ffdd91"))
		if float(mob.get("hp",1)) < float(mob.get("max_hp",1)):
			var amount := clampf(float(mob.get("hp",0))/maxf(1,float(mob.get("max_hp",1))),0,1)
			draw_rect(Rect2(_snap_point(p+Vector2(-5,2)),Vector2(10,1)),Color("443039"))
			draw_rect(Rect2(_snap_point(p+Vector2(-5,2)),Vector2(_snap(10*amount),1)),Color("c4e35b"))

func _draw_mine_light() -> void:
	var player: Vector2 = _state.get("player",Vector2.ZERO)
	var radius := float((_state.get("mine",{}) as Dictionary).get("light_radius",18))
	for x: int in range(16,144,4):
		for y: int in range(24,88,4):
			var distance := Vector2(x+2,y+2).distance_to(player)
			var opacity := clampf((distance-radius)/(radius*2),0,1)*0.35
			if opacity>0: draw_rect(Rect2(x,y,4,4),Color(0.1,0.12,0.2,opacity))

func _draw_mine_effect() -> void:
	if _mine_effect_age>0.22 or _mine_effect not in ["attack","pick"]: return
	var p := _snap_point(_mine_effect_at)
	var step := int(_mine_effect_age*30)
	var ink := Color("fff0bb") if _mine_effect=="attack" else Color("f4c66a")
	for i: int in range(4):
		var at := p+Vector2(-5+i*3,-12+abs(2-i)*2+step)
		draw_rect(Rect2(at,Vector2(3,1)),ink)
	var icon: Texture2D = _art.item(int((_state.get("mine",{}) as Dictionary).get("weapon_icon",6011)))
	if _mine_effect=="attack" and icon!=null:
		draw_texture_rect(icon,Rect2(p+Vector2(3,-11),Vector2(icon.get_width()*0.3,7)),false)
