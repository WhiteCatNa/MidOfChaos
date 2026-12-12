extends SceneTree
const RenderFrame = preload("render_frame.gd")
## Real-render weather checks. All conditions come from normal seeded Core
## initialization and tick(0.05); no state injection, teleport or time setters.
var game: Node2D
var directory: String = ""
var failures: int = 0
var records: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		printerr("VISUAL_FAIL: ", message)
	return condition

func advance_to(target_minute: float) -> void:
	var current: Dictionary = game.bridge.snapshot()
	var ticks: int = 0
	while float(current.get("minute", 0.0)) < target_minute and ticks < 8000:
		for _step: int in range(50):
			game.bridge.tick(0.05)
			ticks += 1
		current = game.bridge.snapshot()
		game._refresh()
		await process_frame
	check(float(current.get("minute", 0.0)) >= target_minute, "Time did not reach requested normal Core minute")
	check(int(current.get("day", -1)) == 0, "Weather comparison unexpectedly crossed a day")
	print("VISUAL_TICK target=", target_minute, " actual=", current.get("minute"), " ticks=", ticks)

func capture(name: String, expected_rain: bool, expected_night: bool) -> void:
	game._refresh()
	await process_frame
	await process_frame
	check(await RenderFrame.draw(self),"Real weather frame completed "+name)
	var state: Dictionary = game.bridge.snapshot()
	var weather: String = str(state.get("weather", ""))
	check(weather.contains("雨") == expected_rain, "Unexpected seeded weather for " + name)
	check((float(state.get("minute", 0.0)) >= 1200.0) == expected_night, "Unexpected time for " + name)
	var image: Image = root.get_texture().get_image()
	check(not image.is_empty(), "Empty real viewport image for " + name)
	var path: String = directory.path_join(name + ".png")
	check(image.save_png(path) == OK, "Could not save " + name)
	records.append({"name":name,"seed":int(state.get("seed", 0)),"clock":str(state.get("clock", "")),"weather":weather,"minute":float(state.get("minute", 0.0)),"tide_phase":str(state.get("tide_phase", "")),"tide_height":float(state.get("tide_height", 0.0)),"path":path})
	print("VISUAL_CAPTURE ", name, " seed=", state.get("seed"), " ", state.get("clock"), " weather=", weather)

func run() -> void:
	directory = OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty():
		directory = OS.get_cache_dir().path_join("moc-godot-conditions")
	if not check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Could not create capture directory"):
		quit(1)
		return
	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if not check(packed != null, "Main scene did not load"):
		quit(1)
		return
	game = packed.instantiate()
	packed = null
	game.save_path_override = OS.get_cache_dir().path_join("moc-visual-test-%d-%d.txt" % [OS.get_process_id(),Time.get_ticks_usec()])
	root.add_child(game)
	game.set_physics_process(false)
	game.bridge.set_save_path(game.save_path_override)
	game.ui.close_modal()
	var clear_seed: int = -1
	var rain_seed: int = -1
	for seed: int in range(1, 513):
		game.bridge.new_game(seed)
		var weather: String = str(game.bridge.snapshot().get("weather", ""))
		if clear_seed < 0 and weather.contains("晴"):
			clear_seed = seed
		if rain_seed < 0 and weather.contains("雨"):
			rain_seed = seed
		if clear_seed >= 0 and rain_seed >= 0:
			break
	if not check(clear_seed >= 0 and rain_seed >= 0, "Could not find actual clear/rain seeds"):
		quit(1)
		return
	# Let the ordinary welcome notice expire; test-only text is not painted over UI.
	await create_timer(5.2).timeout
	print("VISUAL_SEEDS clear=", clear_seed, " rain=", rain_seed)
	game.bridge.new_game(clear_seed)
	await advance_to(600.0)
	await capture("clear-day", false, false)
	await advance_to(1200.0)
	await capture("clear-night", false, true)
	game.bridge.new_game(rain_seed)
	await advance_to(600.0)
	await capture("rain-day", true, false)
	await advance_to(1200.0)
	await capture("rain-night", true, true)
	var file: FileAccess = FileAccess.open(directory.path_join("conditions.json"), FileAccess.WRITE)
	if check(file != null, "Could not write condition evidence"):
		file.store_string(JSON.stringify({"status":"passed" if failures == 0 else "failed","renderer":RenderingServer.get_video_adapter_name(),"scenarios":records}, "\t"))
		file.close()
	print("GODOT_VISUAL failures=", failures, " captures=", records.size(), " directory=", directory)
	game.queue_free()
	game = null
	file = null
	await process_frame
	await process_frame
	quit(1 if failures else 0)
