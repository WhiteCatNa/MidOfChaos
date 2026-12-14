extends SceneTree
## Real Main + native bridge regressions. Input enters through Godot's input
## queue; deterministic physics calls preserve the production movement rules.
## Boundary fixtures are valid save copies in a unique cache directory only.
const SEED := 20261106
const STEP := 1.0 / 60.0
var game: Node
var failures := 0
var checks := 0
var steps := 0
var directory := ""
var base := ""
var fixture_path := ""
var last_load_result: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		printerr("MOVEMENT_FAIL: ", message)
	return condition

func position() -> Vector2:
	return game.bridge.snapshot().get("player",Vector2.ZERO)

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func step(delta: float = STEP) -> void:
	game._physics_process(delta)
	steps += 1

func reset() -> void:
	for code in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		key(code,false)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game.ui.close_modal()
	game.bridge.new_game(SEED)
	game._clear_route()
	game._refresh()

func fixture(at: Vector2, fatigue: float = 0, boat: bool = false, speed_buff: bool = false, minute: float = -1) -> bool:
	var rows := PackedStringArray()
	for line: String in base.split("\n"):
		var fields := line.split(" ")
		if line.begins_with("player "):
			fields[1] = str(at.x)
			fields[2] = str(at.y)
			fields[4] = str(fatigue)
			fields[6] = str(int(boat))
			fields[8] = str(int(boat))
		elif line.begins_with("player9 "):
			fields[1] = str(at.x)
			fields[2] = str(at.y)
			fields[4] = str(fatigue)
			fields[9] = str(int(boat))
			fields[10] = str(int(boat))
		elif line.begins_with("state9 "):
			fields[fields.size()-2] = "3" if speed_buff else "0"
			fields[fields.size()-1] = "1" if speed_buff else "0"
		elif line.begins_with("year ") and minute >= 0:
			fields[5] = str(minute)
		rows.append(" ".join(fields))
	var file := FileAccess.open(fixture_path,FileAccess.WRITE)
	if not check(file != null,"Create isolated movement fixture"):
		return false
	file.store_string("\n".join(rows))
	file.close()
	last_load_result = game.bridge.load_game()
	if not check(bool(last_load_result.get("ok",false)),"Load legal movement fixture"):
		return false
	game._clear_route()
	game._refresh()
	return true

func click_world(goal: Vector2) -> void:
	game.camera.force_update_scroll()
	await process_frame
	var point: Vector2 = game.get_viewport().get_canvas_transform() * goal
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = true
	# Headless has no OS mouse window, so explicitly deliver the same event to
	# its viewport; GUI handling and Main's unhandled input still run normally.
	if DisplayServer.get_name() == "headless":
		root.push_input(event,true)
	else:
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	event = event.duplicate()
	event.pressed = false
	if DisplayServer.get_name() == "headless":
		root.push_input(event,true)
	else:
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func follow(max_steps: int = 500, delta: float = STEP) -> int:
	var pauses := 0
	for _i in range(max_steps):
		if game.route.is_empty(): break
		var before := position()
		step(delta)
		if not game.route.is_empty() and before.distance_to(position()) < 0.0001:
			pauses += 1
	check(game.route.is_empty(),"Route finishes within bounded physics steps")
	return pauses

func check_camera_phase(label: String, following: bool) -> void:
	var rendered_player: Vector2 = game.world_view._snap_point(position())
	var relative: Vector2 = rendered_player-game.camera.position
	if following:
		check(relative.is_equal_approx(Vector2(0,10)),"Rendered feet stay at the same camera offset " + label + " actual=" + str(relative))
	else:
		var expected := Vector2(clampf(rendered_player.x,160,480),clampf(rendered_player.y-10,90,270))
		check(game.camera.position.is_equal_approx(expected),"Camera boundary stays clamped to the rounded render grid " + label)
	game.camera.force_update_scroll()
	var screen_feet: Vector2 = game.get_viewport().get_canvas_transform()*rendered_player
	var expected_screen: Vector2 = root.get_visible_rect().get_center()+relative*game.camera.zoom
	check(screen_feet.distance_to(expected_screen)<0.001,"Actual canvas camera transform preserves rendered foot phase " + label)

func run() -> void:
	directory = OS.get_cache_dir().path_join("intertidal-movement-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	check(DirAccess.make_dir_recursive_absolute(directory) == OK,"Create cache directory")
	fixture_path = directory.path_join("fixture.txt")
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = fixture_path
	game.audio_settings_path_override = directory.path_join("audio-settings.cfg")
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.bridge.set_save_path(fixture_path)
	check(bool(game.bridge.save_game().get("ok",false)),"Save independent baseline")
	base = FileAccess.get_file_as_string(fixture_path)

	# Physical keys use the same action map as an actual player. Diagonals must
	# travel at the same speed as a cardinal direction and release must stop.
	reset()
	var start := position()
	key(KEY_D,true)
	for _i in range(30): step()
	key(KEY_D,false)
	var cardinal := position().distance_to(start)
	check(absf(cardinal-24.0)<0.002,"Cardinal walking uses 48 world units/sec")
	var stopped := position()
	step()
	check(not bool(game.state.get("moving",true)),"Key release updates the displayed idle state in the same physics frame")
	for _i in range(3): step()
	check(stopped.distance_to(position())<0.0001,"Key release stops walking")
	reset()
	start = position()
	key(KEY_D,true)
	key(KEY_S,true)
	for _i in range(30): step()
	key(KEY_D,false)
	key(KEY_S,false)
	check(absf(position().distance_to(start)-cardinal)<0.002,"Diagonal speed is normalized")

	# Actual viewport click -> Main path request -> real per-frame bridge steps.
	# Include explicit collinear waypoints to test the controller independently
	# of path smoothing: no pause is allowed while crossing a retained waypoint.
	reset()
	await click_world(Vector2(240,252))
	check(not game.route.is_empty(),"Real viewport click starts walking")
	check(follow() == 0,"A clear click route has no intermediate stopped frames")
	check(position().distance_to(Vector2(240,252))<0.001,"Click arrives at the requested point")
	reset()
	game.route = [Vector2(68,248),Vector2(76,248),Vector2(84,248),Vector2(92,248)]
	check(follow() == 0,"Retained waypoint transitions spend the same frame's remaining time")
	check(position().distance_to(Vector2(92,248))<0.001,"Retained waypoint chain reaches endpoint")

	# Near clicks must move, with no overshoot or oscillation at 20/60/120 Hz.
	# Fatigue, boat and speed-food modes share native speed and arrival logic.
	for mode in [{"fatigue":0.0,"boat":false,"buff":false},{"fatigue":90.0,"boat":false,"buff":false},{"fatigue":0.0,"boat":true,"buff":true}]:
		for delta in [0.05,STEP,1.0/120.0]:
			var origin := Vector2(160,72) if mode.boat else Vector2(160,236)
			fixture(origin,mode.fatigue,mode.boat,mode.buff)
			var goal := origin + Vector2(0.35,0.15)
			game.route = game.bridge.path_to(goal)
			var previous_distance := position().distance_to(goal)
			for _i in range(20):
				if game.route.is_empty(): break
				step(delta)
				var distance := position().distance_to(goal)
				check(distance <= previous_distance+0.0001,"Near-goal distance never oscillates or overshoots")
				previous_distance = distance
			check(game.route.is_empty() and position().distance_to(goal)<0.001,"Near-goal click completes exactly for every speed mode")

	# A single diagonal must not cross an open building corner even when both
	# endpoints are walkable. Continuous collision should preserve wall sliding.
	# Coastal shop base: x in (195,225), y in (228,237).
	fixture(Vector2(194.5,229))
	var corner_goal := Vector2(196,227.5)
	check(game.bridge.can_walk(position()) and game.bridge.can_walk(corner_goal),"Corner fixture endpoints are legal")
	game.bridge.move(corner_goal-position(),0.05)
	check(position().x <= 195.0 and position().y < 229,"Corner crossing is blocked while vertical sliding works")
	fixture(Vector2(194.5,229))
	game.route = game.bridge.path_to(corner_goal)
	check(not game.route.is_empty(),"Planner finds a route around a close blocked corner")
	for point: Vector2 in game.route:
		var from := position()
		var samples := maxi(1,ceili(from.distance_to(point)/0.25))
		for i in range(1,samples+1):
			check(game.bridge.can_walk(from.lerp(point,float(i)/samples)),"Planned segment does not cut building interior")
		for _i in range(80):
			if position().distance_to(point)<=0.001: break
			game.bridge.move_towards(point,STEP)
			steps += 1
		check(position().distance_to(point)<0.001,"Corner waypoint is reached within bounded steps")
	check(position().distance_to(corner_goal)<0.001,"Close corner route reaches the intended side")
	fixture(Vector2(194.5,233))
	key(KEY_D,true)
	key(KEY_W,true)
	for _i in range(8): step()
	key(KEY_D,false)
	key(KEY_W,false)
	check(position().x <= 195 and position().y < 233,"Real diagonal keys slide along the building wall")
	# Old saves can legally stand deep inside a newly solid building footprint.
	# Restore on the visible front pavement, preserving all item metadata.
	# ordinary valid positions, including an exact boundary, must stay untouched.
	var ordinary_base := base
	var rich_rows := PackedStringArray()
	var initial_inventory: Array = game.bridge.snapshot().get("inventory",[])
	for line: String in base.split("\n"):
		if line.begins_with("invx9 9 "):
			line = "invx9 9 %d 31 3 3" % int(initial_inventory[9].get("id",0))
		rich_rows.append(line)
	base = "\n".join(rich_rows)
	fixture(Vector2(160.8,236.3))
	var expected_inventory: Array = game.bridge.snapshot().get("inventory",[]).duplicate(true)
	check(position().distance_to(Vector2(160.8,236.3))<0.0001,"Normal legal old position is not snapped or relocated")
	check(int(expected_inventory[9].get("count")) == 31 and int(expected_inventory[9].get("day")) == 3 and int(expected_inventory[9].get("quality")) == 3,"Recovery fixture contains distinctive quantity/date/quality")
	# Keep lateral position along the shop (front edge y=237). Cover both
	# sides of the old nearest-cell bisector and a non-grid foot position.
	var shop_front := {Vector2(210,232.5):Vector2(210,237.5),
		Vector2(210,236.5):Vector2(210,237.5),Vector2(216.72,229):Vector2(216.5,237.5)}
	for blocked_position: Vector2 in shop_front:
		fixture(blocked_position)
		var restored := position()
		check(game.bridge.can_walk(restored) and restored.distance_to(blocked_position)<=24,"Old building position recovers to nearby legal ground")
		var expected_safe: Vector2 = shop_front[blocked_position]
		check(restored.is_equal_approx(expected_safe),"Recovery keeps the player on the same visible shop frontage")
		check(is_equal_approx(fmod(restored.x*2,1.0),0.0) and is_equal_approx(fmod(restored.y*2,1.0),0.0),"Recovered position is on the conservative half-unit grid")
		check("安全空地" in str(last_load_result.get("message","")),"Successful recovery explains the position adjustment")
		check(game.bridge.snapshot().get("inventory",[]) == expected_inventory,"Building recovery preserves full inventory metadata")
		fixture(blocked_position)
		check(position().is_equal_approx(restored),"Front pavement recovery is deterministic")
		game.bridge.move((restored-Vector2(blocked_position)).normalized(),0.05)
		check(position().distance_to(restored)>0.001,"Restored player can walk normally")
	fixture(Vector2(210,237))
	check(position().is_equal_approx(Vector2(210,237)),"An already legal building boundary remains unchanged")
	check(game.bridge.snapshot().get("inventory",[]) == expected_inventory,"Normal-position load also preserves full metadata")
	base = ordinary_base
	fixture(Vector2(280,236))
	var wet_start := Vector2(280,float(game.state.waterline_samples[280])-0.25)
	fixture(wet_start)
	check(not game.bridge.can_walk(position()),"Rising-shore fixture starts just below the legal waterline")
	check(position().distance_to(wet_start)<0.0001,"Loading does not relocate tidal or unknown blocked positions")
	game.bridge.move(Vector2.DOWN,0.05)
	check(game.bridge.can_walk(position()),"A flooded starting foot can retreat back onto dry ground")
	fixture(wet_start,0,true)
	check(position().distance_to(wet_start)<0.0001 and game.bridge.can_walk(position()),"A valid boat position on water is preserved without relocation")
	check("安全空地" not in str(last_load_result.get("message","")),"Normal boat load does not report building recovery")

	# Keyboard input takes control immediately and no stale click route resumes.
	reset()
	game.route = game.bridge.path_to(Vector2(240,252))
	step()
	start = position()
	key(KEY_A,true)
	step()
	key(KEY_A,false)
	check(game.route.is_empty() and position().x < start.x,"Keyboard interrupts click movement immediately")
	stopped = position()
	for _i in range(6): step()
	check(position().distance_to(stopped)<0.0001,"Interrupted click path never resumes after key-up")

	# Cmd-Tab can send the key-up to another app. Both focus notifications must
	# cancel the mapped key and pending click route before focus returns.
	for notice in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		reset()
		key(KEY_D,true)
		step()
		game.route = game.bridge.path_to(Vector2(240,252))
		game.notification(notice)
		stopped = position()
		game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		for _i in range(6): step()
		check(not Input.is_action_pressed("right"),"Focus loss releases the movement action")
		check(game.route.is_empty() and position().distance_to(stopped)<0.0001,"Returning focus cannot resume stale key or click movement")
		check(not bool(game.state.get("moving",true)),"Displayed walking state stops on focus loss")
		key(KEY_D,false)

	# Scene changes clear a pending outdoors path through the normal interaction
	# route. Subsequent actual keys should move in room bounds, with no jump back.
	reset()
	fixture(Vector2(210,240))
	game.route = game.bridge.path_to(Vector2(240,252))
	key(KEY_E,true)
	key(KEY_E,false)
	check(str(game.state.get("scene_key")) == "shop","Real interaction key enters the shop")
	check(game.route.is_empty(),"Scene transition clears outdoors route")
	start = position()
	key(KEY_D,true)
	step()
	key(KEY_D,false)
	check(position().x > start.x and position().x <= 144,"Keyboard works correctly after scene transition")
	check(game.camera.position.is_equal_approx(Vector2(80,52)),"Room camera stays fixed across movement")

	# Matching grid spacing alone does not prevent jitter: floor(camera) versus
	# round(feet) alternates their relative phase by .5 world / 2 screen pixels.
	# Exercise real input one physics step at a time across every snap phase.
	fixture(Vector2(200.8,251.3))
	check(game.camera.position.is_equal_approx(Vector2(201,241.5)),"Outdoors camera uses the same half-unit grid as the artwork")
	var follow_cases := [
		{"at":Vector2(200.25,245.25),"keys":[KEY_D],"frames":90,"label":"right"},
		{"at":Vector2(330.25,245.25),"keys":[KEY_A],"frames":90,"label":"left"},
		{"at":Vector2(290.25,210.25),"keys":[KEY_S],"frames":60,"label":"down"},
		{"at":Vector2(300.25,270.25),"keys":[KEY_W],"frames":60,"label":"up"},
		{"at":Vector2(290.25,220.25),"keys":[KEY_D,KEY_S],"frames":80,"label":"diagonal down"},
		{"at":Vector2(335.25,265.25),"keys":[KEY_A,KEY_W],"frames":80,"label":"diagonal up"}
	]
	for movement: Dictionary in follow_cases:
		fixture(movement.at)
		check(game.bridge.can_walk(position()),"Camera follow fixture is open walkable ground")
		check_camera_phase(str(movement.label)+" initial",true)
		for code: int in movement.keys: key(code,true)
		for frame in range(int(movement.frames)):
			var before := position()
			step()
			check(absf(position().distance_to(before)-48.0*STEP)<0.001,"Camera phase is measured during actual walking " + str(movement.label))
			check_camera_phase(str(movement.label)+" frame "+str(frame),true)
		for code: int in movement.keys: key(code,false)
	var boundary_cases := [
		{"at":Vector2(156.25,252.25),"key":KEY_D,"boat":false,"label":"left boundary"},
		{"at":Vector2(483.25,252.25),"key":KEY_A,"boat":false,"label":"right boundary"},
		{"at":Vector2(400.25,281.25),"key":KEY_W,"boat":false,"label":"bottom boundary"},
		{"at":Vector2(400.25,96.25),"key":KEY_S,"boat":true,"label":"top boundary boat"}
	]
	for movement: Dictionary in boundary_cases:
		fixture(movement.at,0,movement.boat)
		check(game.bridge.can_walk(position()),"Camera boundary fixture is legally reachable")
		check_camera_phase(str(movement.label)+" initial",false)
		key(movement.key,true)
		for frame in range(16):
			var before := position()
			step()
			check(position().distance_to(before)>0.7,"Camera clamp is measured while crossing the boundary " + str(movement.label))
			var rendered_player: Vector2 = game.world_view._snap_point(position())
			var following := rendered_player.x>=160 and rendered_player.x<=480 and rendered_player.y>=100 and rendered_player.y<=280
			check_camera_phase(str(movement.label)+" frame "+str(frame),following)
		key(movement.key,false)

	# Reproduce a genuine tide invalidation, without changing collision rules:
	# request a dry shoreline point, advance native world time until it floods,
	# then let the pending production route react. It must finish/cancel safely.
	fixture(Vector2(160,236),0,false,false,600)
	var shore := Vector2(280,maxf(149,float(game.state.waterline_samples[280])+0.25))
	game.route = game.bridge.path_to(shore)
	check(game.bridge.can_walk(shore) and not game.route.is_empty(),"Tide fixture begins with a dry reachable shoreline")
	var flooded := false
	for _i in range(7500):
		game.bridge.tick(0.05)
		if not game.bridge.can_walk(shore):
			flooded = true
			break
	check(flooded,"Native tide rises across the pending endpoint")
	game._refresh()
	for _i in range(1200):
		if game.route.is_empty(): break
		step(0.05)
	check(game.route.is_empty(),"Flooded click path cannot keep pushing into the shore forever")
	check(game.bridge.can_walk(position()),"Tide-invalidated route leaves the player on walkable ground")

	# A blocked stale segment (e.g. a changed shoreline between grid cells) also
	# has a bounded recovery and must never retain a permanently blocked route.
	fixture(Vector2(194.5,233))
	game.route = [Vector2(220,233)]
	for _i in range(80):
		if game.route.is_empty(): break
		step(0.05)
	check(game.route.is_empty(),"Invalid stale route is discarded or rerouted within a bounded time")

	print("MOVEMENT_TEST_DONE checks=",checks," steps=",steps," failures=",failures," cache=",directory)
	game._shutdown_audio()
	var audio_deadline := Time.get_ticks_usec() + 500000
	while Time.get_ticks_usec() < audio_deadline: await process_frame
	game.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
