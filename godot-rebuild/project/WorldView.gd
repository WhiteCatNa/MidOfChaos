extends Node2D
class_name SampleWorldView
## The presentation uses Core coordinates, foot anchors and sampled sea levels.
## It never changes inventory, collision, NPC schedules or interaction rules.

const ArtSource = preload("res://Art.gd")
const PAPER: Color = Color("eee4c9")
const INK: Color = Color("344d43")
const SEA: Color = Color("5d9997")
const SHADOW: Color = Color(0.10, 0.19, 0.16, 0.20)
var _art: SampleArt = ArtSource.new()
var _font: Font
var _state: Dictionary = {}
var _time: float = 0.0
var _terrain: Texture2D
var _terrain_seed: int = -1
var _objects: Array[Dictionary] = []
var _plants: Array[Dictionary] = []

func setup(font: Font) -> void:
	_font = font
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = false
	_create_plant_layout()
	queue_redraw()

func update_state(state: Dictionary, delta: float) -> void:
	_state = state
	_time += maxf(delta, 0.0)
	var world_seed: int = int(state.get("seed", 20261106))
	if _terrain == null or world_seed != _terrain_seed:
		_terrain_seed = world_seed
		_make_ground(world_seed)
	queue_redraw()

func icon(id: int) -> Texture2D:
	return _art.item(id)

func _draw() -> void:
	if _state.is_empty():
		return
	_objects.clear()
	var scene: String = str(_state.get("scene_key", "overworld"))
	if scene == "overworld":
		_draw_outdoors()
	else:
		_draw_room(scene)
	_draw_people(scene)
	_objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["feet"].y) < float(b["feet"].y))
	for object: Dictionary in _objects:
		_paint_object(object)
	_draw_evening(scene)

func _road_y(x: float) -> float:
	return 248.0 + sin(x * 0.014 + 0.4) * 3.0 + sin(x * 0.031) * 1.5

func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

func _make_ground(world_seed: int) -> void:
	var broad: FastNoiseLite = FastNoiseLite.new()
	broad.seed = world_seed % 2147483647
	broad.frequency = 0.027
	broad.fractal_octaves = 2
	var detail: FastNoiseLite = FastNoiseLite.new()
	detail.seed = broad.seed + 137
	detail.frequency = 0.39
	detail.fractal_octaves = 1
	var image: Image = Image.create(640, 360, false, Image.FORMAT_RGB8)
	for y: int in range(360):
		for x: int in range(640):
			var n: float = broad.get_noise_2d(float(x), float(y))
			var grain: float = detail.get_noise_2d(float(x), float(y))
			var grass: Color = Color("8d9c70").lerp(Color("7e9165"), clampf(n + 0.4, 0.0, 1.0))
			var sand: Color = Color("d5c49b").lerp(Color("bfb895"), clampf(n + 0.3, 0.0, 1.0))
			var coast_mix: float = smoothstep(181.0 + n * 5.0, 208.0 + n * 7.0, float(y))
			var color: Color = sand.lerp(grass, coast_mix)
			var road: float = absf(float(y) - _road_y(float(x)))
			var p: Vector2 = Vector2(x, y)
			if x < 290 and y > 204:
				for branch: Array in [[Vector2(72, 239), Vector2(82, 249)], [Vector2(160, 232), Vector2(163, 250)], [Vector2(232, 228), Vector2(220, 246)], [Vector2(114, 224), Vector2(121, 248)]]:
					road = minf(road, _segment_distance(p, branch[0], branch[1]) + 3.2)
			var road_mix: float = 1.0 - smoothstep(4.0 + n, 8.0 + n * 2.0, road)
			if y > 208:
				color = color.lerp(Color("cbb98e").lerp(Color("b7aa82"), clampf(n + 0.3, 0.0, 1.0)), road_mix)
			if x > 18 and x < 88 and y > 258 and y < 302:
				color = color.lerp(Color("ab9d75"), 0.20)
			if grain > 0.39:
				color = color.lightened(0.035)
			elif grain < -0.42:
				color = color.darkened(0.025)
			image.set_pixel(x, y, color)
	_terrain = ImageTexture.create_from_image(image)

func _create_plant_layout() -> void:
	# Groups frame the paths and yards; deliberate gaps preserve doors and sightlines.
	_plants = [
		{"id":4,"p":Vector2(27,228),"h":28.0}, {"id":0,"p":Vector2(34,238),"h":8.0},
		{"id":4,"p":Vector2(109,225),"h":30.0}, {"id":0,"p":Vector2(102,234),"h":9.0},
		{"id":2,"p":Vector2(91,239),"h":6.0}, {"id":0,"p":Vector2(113,239),"h":7.0},
		{"id":4,"p":Vector2(202,227),"h":28.0}, {"id":0,"p":Vector2(191,233),"h":8.0},
		{"id":2,"p":Vector2(182,241),"h":5.0}, {"id":4,"p":Vector2(285,233),"h":33.0},
		{"id":0,"p":Vector2(277,241),"h":9.0}, {"id":2,"p":Vector2(270,246),"h":6.0},
		{"id":4,"p":Vector2(303,285),"h":31.0}, {"id":0,"p":Vector2(294,292),"h":7.0},
		{"id":4,"p":Vector2(137,298),"h":28.0}, {"id":0,"p":Vector2(147,300),"h":8.0},
		{"id":0,"p":Vector2(94,271),"h":7.0}, {"id":2,"p":Vector2(95,275),"h":4.0},
		{"id":4,"p":Vector2(353,237),"h":29.0}, {"id":4,"p":Vector2(399,249),"h":32.0},
		{"id":4,"p":Vector2(460,285),"h":29.0}, {"id":0,"p":Vector2(470,291),"h":7.0},
		{"id":4,"p":Vector2(554,255),"h":31.0}, {"id":0,"p":Vector2(564,260),"h":8.0}
	]

func _draw_outdoors() -> void:
	if _terrain != null:
		draw_texture_rect(_terrain, Rect2(0, 0, 640, 360), false)
	_draw_sea()
	_draw_dike()
	# The shared dock points to the actual boat interaction; planks are static scenery.
	for x: int in range(104, 127, 4):
		draw_rect(Rect2(x, 178, 3.5, 51), Color("967650"))
		draw_line(Vector2(x, 178), Vector2(x, 228), Color("b19768"), 0.4)
	for p: Vector2 in [Vector2(104,181),Vector2(127,181),Vector2(104,226),Vector2(127,226)]:
		draw_circle(p, 1.2, Color("66583f"))
	if bool(_state.get("has_boat", false)):
		_add_object(_art.prop(9), Vector2(112, 224), 22.0, 34.0, 0.5, true)
	var buildings: Array = [
		["home", Vector2(72,240), 44.0, 0.5],
		["shop", Vector2(160,232), 45.0, 0.78],
		["saloon", Vector2(232,228), 55.0, 0.5]
	]
	for entry: Array in buildings:
		var key: String = str(entry[0])
		var feet: Vector2 = _place(key, entry[1])
		var texture: Texture2D = _art.building(key)
		_add_object(texture, feet, 200.0, float(entry[2]), float(entry[3]), true)
		for i: int in range(3):
			var stone: Vector2 = feet + Vector2((i % 2) - 2, float(i * 3 + 2))
			draw_style_box(_flat(Color("b5ad88"), 0.6), Rect2(stone, Vector2(5,2)))
	# A hand-built shipping crate shares the exact Core interaction point.
	_add_object(_art.furniture(3), _place("shipping", Vector2(20,248)), 16, 14)
	_add_object(_art.furniture(11), _place("quests", Vector2(188,214)), 13, 17)
	for plant: Dictionary in _plants:
		_add_object(_art.plant(int(plant["id"])), plant["p"], 100, float(plant["h"]), 0.5, int(plant["id"]) == 4)
	for i: int in range(19):
		var x: float = 18.0 + float((i * 83 + 31) % 605)
		var y: float = 118.0 + float((i * 29 + 13) % 57)
		if y < _waterline(x) + 2.0:
			continue
		_add_object(_art.plant(1), Vector2(x,y), 5.0, 8.0)
	_draw_yards()
	_draw_farm()
	for rock: Dictionary in _state.get("rocks", []):
		var point: Vector2 = rock.get("pos", Vector2.ZERO)
		if point.y < _waterline(point.x):
			continue
		var flipped: bool = bool(rock.get("flipped", false))
		draw_style_box(_flat(Color("898d7c") if flipped else Color("a0a48d"), 2), Rect2(point - Vector2(3.5,3), Vector2(7,4)))
		draw_line(point + Vector2(-2,-2), point + Vector2(1,-2), Color("c4c5aa"), 0.5)
	for bubble: Dictionary in _state.get("bubbles", []):
		var point: Vector2 = bubble.get("pos", Vector2.ZERO)
		if bool(bubble.get("dug", false)) or point.y < _waterline(point.x):
			continue
		var pulse: float = sin(_time * 2.0 + point.x) * 0.3
		draw_arc(point, 1.2 + pulse, 0, TAU, 10, Color(0.40,0.43,0.32,0.55), 0.45)
		draw_circle(point + Vector2(2,-1), 0.5, Color("e2d4ab"))
	for bit: Dictionary in _state.get("drift", []):
		if bool(bit.get("taken", false)):
			continue
		var point: Vector2 = bit.get("pos", Vector2.ZERO)
		if point.y >= _waterline(point.x):
			_add_object(_art.item(int(bit.get("icon", 6))), point, 6, 6)
	for plot: Dictionary in _state.get("plots", []):
		var point: Vector2 = plot.get("pos", Vector2.ZERO)
		if point.y < _waterline(point.x):
			continue
		_ellipse(point, Vector2(7,3), Color(0.36,0.39,0.28,0.15))
		for offset: float in [-6.0, 6.0]:
			draw_line(point+Vector2(offset,-3), point+Vector2(offset,3), Color("897752"), 0.8)
		if bool(plot.get("occupied", false)):
			_add_object(_art.item(int(plot.get("icon", 0))), point, 5, 5)

func _draw_sea() -> void:
	var deep: Color = Color("4b858d")
	var near: Color = Color("79ada4")
	var deep_polygon: PackedVector2Array = PackedVector2Array([Vector2.ZERO,Vector2(640,0)])
	for x: int in range(640,-1,-8):
		deep_polygon.append(Vector2(x,maxf(_waterline(float(x))-26.0,0.0)))
	draw_colored_polygon(deep_polygon,deep)
	# Color-coherent passes keep the soft depth transition inexpensive to batch.
	for band: int in range(13):
		var color: Color = deep.lerp(near,float(band)/12.0)
		for x: int in range(0,640,2):
			var y: float = _waterline(float(x))-26.0+float(band*2)
			draw_rect(Rect2(x,y,2.1,2.2),color)
	for x: int in range(0,640,2):
		var water_y: float = _waterline(float(x))
		if sin(float(x)*0.31+_time*0.9)+sin(float(x)*0.11-_time*0.7)>-0.1:
			draw_line(Vector2(x,water_y),Vector2(x+1.6,water_y+0.15),Color(0.88,0.91,0.78,0.65),0.75)
	for i: int in range(55):
		var x: float = float((i*79+27)%635)
		var y: float = float((i*23+17)%175)
		if y>_waterline(x)-5.0:
			continue
		var sway: float = sin(_time*0.7+float(i))*1.0
		draw_line(Vector2(x+sway,y),Vector2(x+sway+3.0,y),Color(0.73,0.84,0.75,0.16),0.6)

func _waterline(x: float) -> float:
	var levels: Array = _state.get("waterline_samples", [])
	if levels.size() > 1:
		var spacing: float = 640.0 / float(levels.size() - 1)
		var index: int = clampi(int(x / spacing), 0, levels.size() - 2)
		var mix: float = clampf((x - float(index) * spacing) / spacing, 0.0, 1.0)
		return lerpf(float(levels[index]), float(levels[index + 1]), mix)
	return float(_state.get("waterline", 130.0))

func _draw_dike() -> void:
	for row: int in range(2):
		var y: float = 185.0 + float(row * 4)
		for i: int in range(44):
			var x: float = float(i * 15 - row * 7)
			if x > 98.0 and x < 128.0:
				continue
			var shift: float = sin(float(i * 19 + row * 11)) * 0.8
			draw_rect(Rect2(x,y,14.4,3.6+shift*0.15), Color("929887").lightened(shift * 0.03))
			draw_line(Vector2(x+0.5,y+0.4), Vector2(x+13.5,y+0.4), Color("b9bca5"), 0.45)
	draw_line(Vector2(0,184),Vector2(104,184),Color("c9c9ab"),0.65)
	draw_line(Vector2(129,184),Vector2(640,184),Color("c9c9ab"),0.65)

func _draw_yards() -> void:
	for i: int in range(10):
		var x: float = 39.0 + float(i) * 4.4
		if x > 65 and x < 78:
			continue
		var y: float = 242.0 + sin(float(i) * 2.9) * 0.65
		draw_style_box(_flat(Color("9f9c7c"), 0.8), Rect2(x,y,3.7,2.6))
	for p: Vector2 in [Vector2(143,234),Vector2(177,235),Vector2(212,232),Vector2(253,231)]:
		_add_object(_art.plant(2), p, 8, 7)

func _draw_farm() -> void:
	for tile: Dictionary in _state.get("farm", []):
		if not bool(tile.get("tilled", false)) and int(tile.get("crop", 0)) == 0:
			continue
		var point: Vector2 = tile.get("pos", Vector2.ZERO)
		var color: Color = Color("8c7755") if bool(tile.get("watered", false)) else Color("aa9066")
		draw_style_box(_flat(color, 1.5),Rect2(point-Vector2(4,3),Vector2(8,6)))
		for dy: float in [-1.0,1.0]:
			draw_line(point+Vector2(-2.5,dy),point+Vector2(2.5,dy),color.darkened(0.1),0.5)
		if int(tile.get("crop", 0)) > 0:
			_add_object(_art.plant(0),point,4.0,minf(6.0,2.5+float(tile.get("stage", 0))))

func _draw_room(scene: String) -> void:
	# Room dimensions match CanWalk. Warm timber silhouettes frame a legible aisle.
	draw_rect(Rect2(-160,-130,480,360),Color("303b34"))
	draw_style_box(_flat(Color(0.10,0.16,0.13,0.35),3),Rect2(1,5,160,102))
	draw_rect(Rect2(4,3,152,94),Color("6d6147"))
	draw_rect(Rect2(8,16,144,77),Color("b69c6f"))
	for row: int in range(10):
		var y: float = 16.0 + float(row) * 7.4
		for col: int in range(5):
			var x: float = 8.0 + float(col * 35 - (row % 2) * 17)
			var start_x: float = maxf(x,8.0)
			var end_x: float = minf(x+34.5,152.0)
			if end_x <= start_x:
				continue
			var tone: float = sin(float(row*11+col*7)) * 0.025
			draw_rect(Rect2(start_x,y,end_x-start_x,7.0),Color("b89e74").lightened(tone))
			draw_line(Vector2(start_x+2,y+3),Vector2(minf(start_x+7,end_x),y+3),Color(0.48,0.39,0.26,0.09),0.4)
	draw_rect(Rect2(4,2,152,15),PAPER.darkened(0.03))
	draw_rect(Rect2(4,15,152,2),Color("846d4b"))
	for x: float in [5.0,77.0,153.0]:
		draw_rect(Rect2(x,2,2,15),Color("9c8359"))
	for x: float in [25.0,113.0]:
		draw_rect(Rect2(x-1,5,21,10),Color("977e56"))
		draw_rect(Rect2(x+1,6,17,7),Color("8fb8ad"))
		draw_line(Vector2(x+9,6),Vector2(x+9,13),PAPER,0.7)
		draw_line(Vector2(x+1,9.5),Vector2(x+18,9.5),PAPER,0.6)
		draw_polygon(PackedVector2Array([Vector2(x+1,17),Vector2(x+18,17),Vector2(x+34,45),Vector2(x+10,45)]),PackedColorArray([Color(1.0,0.91,0.65,0.055)]))
	_rug(Rect2(61,70,38,13))
	if scene == "home":
		_rug(Rect2(23,29,27,20))
		_furniture(0, Vector2(36,40), 19, 27)
		_furniture(1, Vector2(112,40), 17, 21)
		_furniture(2, Vector2(72,52), 22, 16)
		_furniture(3, Vector2(128,64), 17, 15)
		_furniture(4, Vector2(59,28), 18, 23)
		_furniture(6, Vector2(72,65), 10, 13)
		_furniture(7, Vector2(25,67), 9, 11)
		_furniture(10, Vector2(141,28), 10, 13)
		_add_object(_art.piece("wo_small.png",4,2,1,1), Vector2(128,40), 19, 15, 0.5, true)
		_add_object(_art.piece("wo_small.png",4,2,2,0), Vector2(48,68), 11, 11)
	elif scene == "saloon":
		_furniture(5,Vector2(80,48),38,25)
		_furniture(4,Vector2(59,28),18,23)
		for x: float in [35.0,121.0]:
			_rug(Rect2(x-13,52,26,25))
			_furniture(2,Vector2(x,60),21,15)
			_furniture(6,Vector2(x,76),11,14)
	else:
		_furniture(5,Vector2(80,48),38,25)
		_furniture(4,Vector2(31,42),20,27)
		_furniture(4,Vector2(127,38),20,26)
		_furniture(3,Vector2(130,62),17,15)
		_furniture(7,Vector2(28,68),10,12)
		_furniture(10,Vector2(43,67),10,13)
	# Threshold and stair opening remain exactly at InteriorDoor().
	draw_rect(Rect2(69,87,22,7),Color("81704e"))
	draw_rect(Rect2(71,87,18,4),Color("d2bb8a"))
	draw_line(Vector2(71,91),Vector2(89,91),Color("e4d3a8"),0.8)

func _rug(rect: Rect2) -> void:
	draw_style_box(_flat(Color("4d7777"),0.6),rect)
	draw_rect(rect.grow(-1.0),Color("a7b49a"),false,0.6)
	draw_rect(rect.grow(-2.3),Color("729594"),false,0.4)
	for x: int in range(int(rect.position.x)+2,int(rect.end.x)-1,3):
		draw_line(Vector2(x,rect.end.y),Vector2(x,rect.end.y+1),Color("c5c6a1"),0.4)

func _furniture(id: int, feet: Vector2, width: float, height: float) -> void:
	_add_object(_art.furniture(id), feet, width, height, 0.5, true)

func _draw_people(scene: String) -> void:
	for npc_data: Dictionary in _state.get("npcs", []):
		var feet: Vector2 = npc_data.get("pos", Vector2(-999,-999))
		if scene == "overworld":
			if feet.x < 0 or feet.x > 640 or feet.y < 24 or feet.y > 360:
				continue
		elif feet.x < 8 or feet.x > 152 or feet.y < 18 or feet.y > 92:
			continue
		var texture: Texture2D = _art.npc(int(npc_data.get("id", 0)))
		if texture == null:
			continue
		var height: float = texture.get_height() * 0.04
		_add_object(texture,feet,50,height)
	var player_pos: Vector2 = _state.get("player",Vector2(160,236))
	draw_arc(player_pos+Vector2(0,0.5),4.0,0,TAU,24,Color(0.91,0.79,0.47,0.45),0.5)
	var frame: int = int(_time * 9.0) % 8 if bool(_state.get("moving",false)) else 0
	var sprite: Dictionary = _art.player(float(_state.get("facing",PI*0.5)),frame)
	var texture: Texture2D = sprite.get("texture") as Texture2D
	if texture != null:
		_add_object(texture,player_pos,50,texture.get_height()*0.04,0.5,false,bool(sprite.get("mirror",false)))

func _add_object(texture: Texture2D, feet: Vector2, max_width: float, max_height: float, anchor: float = 0.5, occludes: bool = false, mirror: bool = false) -> void:
	if texture == null or texture.get_height() == 0:
		return
	var ratio: float = minf(max_width / float(texture.get_width()),max_height / float(texture.get_height()))
	var size: Vector2 = Vector2(texture.get_size()) * ratio
	_objects.append({"texture":texture,"feet":feet,"size":size,"anchor":anchor,"occludes":occludes,"mirror":mirror})
	var shadow_width: float = minf(size.x * 0.42, 28.0)
	_ellipse(feet+Vector2(0,0.3),Vector2(shadow_width, minf(2.7,size.y*0.07)),SHADOW)

func _paint_object(object: Dictionary) -> void:
	var texture: Texture2D = object["texture"] as Texture2D
	var feet: Vector2 = object["feet"]
	var size: Vector2 = object["size"]
	var rect: Rect2 = Rect2(feet-Vector2(size.x*float(object["anchor"]),size.y),size)
	var tint: Color = Color.WHITE
	var player_pos: Vector2 = _state.get("player",Vector2.ZERO)
	if bool(object["occludes"]) and player_pos.y < feet.y and rect.has_point(player_pos-Vector2(0,6)):
		tint.a = 0.52
	if bool(object["mirror"]):
		rect.position.x += rect.size.x
		rect.size.x = -rect.size.x
	draw_texture_rect(texture,rect,false,tint)

func _place(key: String, fallback: Vector2) -> Vector2:
	for place: Dictionary in _state.get("places", []):
		if str(place.get("key", "")) == key:
			return place.get("pos",fallback)
	return fallback

func _draw_evening(scene: String) -> void:
	var minute: float = float(_state.get("minute",720.0))
	var evening: float = smoothstep(1030.0,1260.0,minute)
	var morning: float = 1.0-smoothstep(300.0,390.0,minute)
	var night: float = maxf(evening,morning)
	if scene == "overworld" and night > 0.01:
		draw_rect(Rect2(0,0,640,360),Color(0.08,0.17,0.22,night*0.38))
		for point: Vector2 in [Vector2(72,232),Vector2(147,226),Vector2(232,221)]:
			for ring: int in range(5,0,-1):
				draw_circle(point,float(ring)*2.2,Color(1.0,0.70,0.32,0.015))
			draw_circle(point,1.2,Color(1.0,0.85,0.47,0.75))
	var weather: String = str(_state.get("weather", "晴"))
	if scene == "overworld" and (weather.contains("雨") or weather.contains("风")):
		draw_rect(Rect2(0,0,640,360),Color(0.20,0.29,0.30,0.08))
		for i: int in range(115):
			var x: float = fmod(float(i*83)+_time*7.0,640.0)
			var y: float = fmod(float(i*29)+_time*65.0,360.0)
			draw_line(Vector2(x,y),Vector2(x-0.7,y+2.8),Color(0.82,0.89,0.85,0.28),0.45)

func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(25):
		var angle: float = TAU * float(i) / 24.0
		points.append(center+Vector2(cos(angle)*radius.x,sin(angle)*radius.y))
	draw_colored_polygon(points,color)

func _flat(color: Color, radius: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = int(radius)
	box.corner_radius_top_right = int(radius)
	box.corner_radius_bottom_left = int(radius)
	box.corner_radius_bottom_right = int(radius)
	return box
