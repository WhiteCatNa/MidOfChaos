extends SceneTree
## Shared fixture for natural-route tests. Captures player input, walks only
## real paths and uses the same save/load entry points as the running game.
var game: Node2D
var checks := 0
var failures := 0
var data := OS.get_cache_dir().path_join("coast-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("JOURNEY_FAIL ", why, " | ", snap().clock, " ", snap().scene_key, " ", snap().player, " ", snap().prompt, " ", game.ui.modal_kind())
	return ok

func snap() -> Dictionary:
	return game.bridge.snapshot()

func key(code: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.pressed = down
		event.keycode = code
		event.physical_keycode = code
		root.push_input(event, true)
		await process_frame

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		root.push_input(event, true)
		await process_frame

func place(pin: String) -> Vector2:
	for row: Dictionary in snap().places:
		if row.key == pin: return row.pos
	check(false, "missing pin " + pin)
	return Vector2.INF

func walk(point: Vector2) -> Dictionary:
	if not point.is_finite(): return snap().prompt
	for waypoint: Vector2 in game.bridge.path_to(point):
		for step: int in 500:
			var used: float = game.bridge.move_towards(waypoint, 0.05)
			game.bridge.tick(0.05)
			if used < 0.049999: break
	game._refresh()
	return snap().prompt

func go(pin: String, destination: String) -> bool:
	var q := walk(place(pin))
	if not check(not q.title.is_empty(), "prompt at " + pin): return false
	await key(KEY_E)
	return check(snap().scene_key == destination, "enter " + destination + " via " + pin)

func back() -> bool:
	return await go("interior_door", "overworld")

func night() -> bool:
	if not await go("home", "home"): return false
	if not check(walk(place("bed")).kind == 6, "walk to bed"): return false
	var prior := snap()
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "sleep", "sleep menu"): return false
	await key(KEY_1)
	if not check(snap().day == prior.day + 1, "advance one day"): return false
	return await back()

func gather_harvest() -> bool:
	for house: String in ["coop", "barn"]:
		if not await go(house, house): return false
		for animal: Dictionary in snap().husbandry.animals:
			if not animal.produce_ready: continue
			if not check(walk(animal.pos).kind == 35, "reach animal"): return false
			if not check(game.bridge.interact_player().ok, "gather produce"): return false
		if not await back(): return false
	for tree: Dictionary in snap().fruit_trees:
		if not tree.fruit_ready and not tree.sap_ready: continue
		for i: int in 2:
			var q := walk(tree.pos)
			if q.kind != 41 or q.verb != "收": break
			check(game.bridge.interact_player().ok, "gather at tree")
	return true

func scenario() -> void:
	check(false, "test needs a scenario")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(data)
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = data.path_join("life.txt")
	game.audio_settings_path_override = data.path_join("audio.cfg")
	game.gameplay_settings_path_override = data.path_join("game.cfg")
	game.photo_directory_override = data.path_join("photos")
	game.morning_autosave_override = 0
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	await scenario()
	game._shutdown_audio()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	print(get_script().resource_path.get_file(), " checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
