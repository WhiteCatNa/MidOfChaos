extends SceneTree
## Regression: a long frame must not consume the real audio shutdown interval.
## Run against source or an actual PCK with an isolated settings/save directory.
var game: Node
var directory := ""
var requested_usec := 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	directory = OS.get_environment("MOC_AUDIO_EXIT_DIR")
	if directory.is_empty():
		directory = OS.get_cache_dir().path_join("moc-audio-early-quit-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(directory)
	var packed: PackedScene = load("res://Main.tscn")
	game = packed.instantiate()
	game.save_path_override = directory.path_join("isolated-game.txt")
	game.audio_settings_path_override = directory.path_join("isolated-settings.cfg")
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	var director: Node = game._audio_director
	director.set_process(false)
	director._process(0.6)
	director._process(0.6)
	await process_frame
	# Model a slow startup/render frame. No game date, scene or save fields change.
	OS.delay_msec(900)
	root.tree_exiting.connect(record_exit)
	requested_usec = Time.get_ticks_usec()
	director.handle_event("door", true, "early-quit-regression")
	game._quit_cleanly()

func record_exit() -> void:
	var elapsed_ms := (Time.get_ticks_usec() - requested_usec) / 1000.0
	var director: Node = game._audio_director
	var cleared := true
	for channel: Dictionary in director._channels.values():
		cleared = cleared and not channel.player.playing and channel.player.stream == null
	for voice: AudioStreamPlayer in director._voices:
		cleared = cleared and not voice.playing and voice.stream == null
	var conditions := [elapsed_ms >= 500.0, director._closed, cleared,
		not FileAccess.file_exists(directory.path_join("isolated-game.txt"))]
	var failures := 0
	for condition: bool in conditions:
		if not condition:
			failures += 1
	var result := {"checks": conditions.size(), "failures": failures,
		"elapsed_real_ms": elapsed_ms, "director_closed": director._closed,
		"streams_cleared": cleared,
		"scope": "Production early quit after controlled long frame; no device or listening claim"}
	var file := FileAccess.open(directory.path_join("result.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	print("AUDIO_EARLY_QUIT checks=", conditions.size(), " failures=", failures,
		" elapsed_real_ms=", elapsed_ms)
	if failures:
		quit(1)
