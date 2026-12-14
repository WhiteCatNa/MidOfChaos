extends "coast_journey.gd"
## A trip from town to the pier must not strand the player on a rising
## tide. Check both the planned segments and the real per-tick position.
var surface: Array[PackedVector2Array] = []
var wall := 0.0
var sweeps := 0
var passages := 0
var steps := 0

func dry(point: Vector2) -> bool:
	if point.y>=wall: return true
	for plank: PackedVector2Array in surface:
		if Geometry2D.is_point_in_polygon(point,plank): return true
	return false

func verify_turns(goal: Vector2) -> void:
	var start: Vector2 = snap().player
	var path: Array = game.bridge.path_to(goal)
	if not check(not path.is_empty() and path.back().distance_to(goal)<0.5,"public route reaches %s" % goal): return
	for next: Vector2 in path:
		var samples := maxi(1,ceili(start.distance_to(next)*2))
		for i: int in range(1,samples+1):
			var foot := start.lerp(next,float(i)/samples)
			sweeps += 1
			if not check(dry(foot),"path cuts across tidal sand at %s" % foot): return
		start = next
	passages += 1

func scenario() -> void:
	var start := snap()
	wall = start.layout_geometry.dike_top
	for deck: Dictionary in start.layout_geometry.walk_surfaces:
		surface.append(PackedVector2Array(deck.polygon))
	var ocean := preload("fishing_route.gd").standing(game.bridge)
	var river := preload("fishing_route.gd").standing(game.bridge,"fish_river")
	# Walking onto exposed flats is still allowed when deliberately selected.
	for i: int in 2700:
		if i%10==0 and snap().minute>=668.: break
		game.bridge.tick(.05)
	var sand := false
	for rock: Dictionary in snap().rocks:
		if not dry(rock.pos) and game.bridge.can_walk(rock.pos):
			var q := walk(rock.pos)
			if q.kind!=preload("res://TideNotes.gd").ROCK or q.get("verb")!="翻开": continue
			sand = not dry(snap().player)
			break
	check(sand,"deliberately walk to a rock at low tide")
	walk(place("home"))
	check(dry(snap().player) and snap().rescue_count==start.rescue_count,"return from the beach")
	for i: int in 34500:
		if i%20==0 and snap().day==4 and snap().minute>=308.: break
		game.bridge.tick(.05)
	game._refresh()
	walk(place("cart"))
	for i: int in 1000:
		if snap().minute>=354.: break
		game.bridge.tick(.05)
	game._refresh()
	if not check(snap().day==4 and snap().minute<355 and snap().tide_phase=="正在涨潮","spring 5 at 05:54"): return
	check(game.bridge.save_game().ok,"save beside the cart")
	for dt: float in [1./60., .025, .05]:
		check(game.bridge.load_game().ok,"restore same attempt")
		game._refresh()
		var before := snap()
		for goal: Vector2 in [ocean,river,place("dock"),place("home"),place("museum")]:
			verify_turns(goal)
		await key(KEY_M)
		var chart: Control = game.ui._map_view
		chart._ensure_caches()
		var pin: Dictionary = {}
		for t: Dictionary in chart._targets:
			if t.key=="fish_ocean": pin = t
		if not check(not pin.is_empty() and pin.world_pos==ocean,"chart navigates to pier footing"): return
		var pt: Vector2 = chart.get_global_transform_with_canvas()*pin.map_pos
		for down: bool in [true,false]:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			mouse.position = pt
			mouse.global_position = pt
			root.push_input(mouse,true)
			await process_frame
		check(not game.route.is_empty() and not game.ui.is_modal_open(),"chart departs")
		for i: int in 800:
			if game.route.is_empty(): break
			game._physics_process(dt)
			steps += 1
			if not check(dry(snap().player),"remain on firm ground"): break
		var end := snap()
		check(end.prompt.is_fishing_precast_target and end.player.distance_to(ocean)<0.5,"can cast on arrival")
		check(end.stamina==before.stamina and end.rescue_count==before.rescue_count,"no rescue or stamina cost")
		print("DRY_ARRIVAL ",end.clock," dt=",dt," xy=",end.player," rescues=",end.rescue_count)
	print("CHART_DRY passages=",passages," segments=",sweeps," steps=",steps)
