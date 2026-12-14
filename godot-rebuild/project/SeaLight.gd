extends Node2D
## Local colour and lighting between the painted sprites and the additive
## glows. The HUD and interaction symbols are drawn after this pass.
const Rooms := preload("res://RoomPaint.gd")
const HEARTH := preload("res://shaders/room_light.gdshader")
var _hearth := ShaderMaterial.new()
var interior := false
const GRADE := preload("res://shaders/sea_light.gdshader")
var _grade := ShaderMaterial.new()
var _mask: ImageTexture
var _layout_key := 0

func _init() -> void:
	name = "SeaLight"
	z_as_relative = false
	z_index = 5
	visible = false
	_grade.shader = GRADE
	_hearth.shader = HEARTH
	material = _grade

func _draw() -> void:
	draw_rect(Rect2(-192,-100,1024,592),Color.WHITE)

# A single cached map holds the apricot pools on the road, the luminous
# panes and the long, narrow streaks that reappear on rainy nights.
static func _pool(img: Image, center: Vector2, r: Vector2, channel: int, power: float) -> void:
	var left := maxi(0,floori(center.x-r.x))
	var right := mini(img.get_width(),ceili(center.x+r.x))
	var top := maxi(0,floori(center.y-r.y))
	var bottom := mini(img.get_height(),ceili(center.y+r.y))
	for y: int in range(top,bottom):
		var dy := (float(y)+.5-center.y)/r.y
		for x: int in range(left,right):
			var dx := (float(x)+.5-center.x)/r.x
			var d := 1.-dx*dx-dy*dy
			if d <= 0.: continue
			var c := img.get_pixel(x,y)
			c[channel] = maxf(c[channel],power*d*d)
			img.set_pixel(x,y,c)

func _lights(view: Node2D) -> void:
	var points: Array[Vector2] = []
	for key: String in view.BUILDING_WINDOWS:
		if key == "greenhouse" and not view._as_bool(view._state.get("has_greenhouse",false)): continue
		var pos: Variant = view._optional_place(key)
		if not pos is Vector2 or not pos.is_finite(): continue
		for offset: Vector2 in view.BUILDING_WINDOWS[key]:
			points.append(pos+offset)
	for key: String in view._courtyards.WINDOWS:
		var wall: Variant=view._coastal_building_base_position(key)
		if wall is Vector2: points.append(wall+view._courtyards.WINDOWS[key])
	var new_key := hash([view._cached_visible_lamps,points])
	if _mask != null and new_key == _layout_key: return
	_layout_key = new_key
	var img := Image.create(640,360,false,Image.FORMAT_RGB8)
	for point: Vector2 in points:
		_pool(img,point,Vector2(10.5,9.),0,.75)
		_pool(img,point,Vector2(5.5,4.6),1,1.)
		_pool(img,point+Vector2(0,11),Vector2(12,7),0,.37)
		_pool(img,point+Vector2(0,17),Vector2(4,13),2,.78)
	for p: Vector2 in view._cached_visible_lamps:
		var lamp := p+Vector2(2.,-8.5)
		_pool(img,lamp,Vector2(5.0,6),1,1.)
		_pool(img,lamp+Vector2(0,5.5),Vector2(15.5,14),0,.76)
		_pool(img,lamp+Vector2(1.,10),Vector2(13,6),0,.98)
		_pool(img,lamp+Vector2(0,17),Vector2(3.6,15),2,1.)
	for p: Vector2 in view.PIER_LAMP_POSITIONS:
		_pool(img,p-Vector2(0,6),Vector2(4,4),1,1.)
		_pool(img,p,Vector2(9,10),0,.97)
		_pool(img,p+Vector2(0,12),Vector2(2.9,11),2,1.)
	if _mask == null:
		_mask = ImageTexture.create_from_image(img)
		_grade.set_shader_parameter("lamplight",_mask)
	else:
		_mask.update(img)

func sync(view: Node2D, scene: String) -> void:
	interior = scene in ["home","hall","museum","smith","shop","saloon","joja","coop","barn","greenhouse"]
	visible = interior or (scene == "overworld" and view._is_coastal_layout())
	if not visible: return
	var target := _hearth if interior else _grade
	if material != target: material = target
	if interior:
		var heater := Vector2(-90.,-90.)
		if scene == "home": heater = Vector2(107.,35.)
		if scene == "smith": heater = Vector2(62.,15.)
		target.set_shader_parameter("heater",heater)
		target.set_shader_parameter("light_centres",Rooms.light_centres(scene))
		target.set_shader_parameter("bay_lights",Rooms.Bays.spill(scene))
		target.set_shader_parameter("lantern",float(scene == "saloon"))
	else:
		_lights(view)
		target.set_shader_parameter("season",float(view._season))
	var minute: float = view._safe_float(view._state.get("minute"),720.0)
	var weather: int = view._weather_code(str(view._state.get("weather","晴")))
	var dawn := smoothstep(292,367,minute)*(1.-smoothstep(375,497,minute))
	var gold := smoothstep(915,1052,minute)*(1.-smoothstep(1080,1162,minute))
	var moon := maxf(smoothstep(1048,1202,minute),1.-smoothstep(276,384,minute))
	var rain := [0.,.23,.72,.90,1.][clampi(weather,0,4)] as float
	var lighting := Vector4(dawn,gold,moon,rain)
	target.set_shader_parameter("sunlight",lighting)
	target.set_shader_parameter("time_sec",view._time)
	var hero: Vector2 = view._finite_vec2(view._state.get("player"),Vector2(-99,-99))
	target.set_shader_parameter("player",hero-Vector2(0,6))
