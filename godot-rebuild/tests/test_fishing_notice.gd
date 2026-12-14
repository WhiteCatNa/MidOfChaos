extends "test_fishing_main.gd"
## Actual Main/Bridge and synthetic input, with no fish-result injection.
func notice_equals_terminal(label: String) -> void:
	var data: Dictionary = game.bridge.call("fishing_data")
	check(not data.active and not str(data.message).is_empty(), label + " yields real terminal message")
	check(game.ui._notice_text.text == str(data.message), label + " replaces the old start notice with the Core message")
	check(game.ui.modal_kind() == "fishing_result", label + " keeps the result panel")

func begin_cast(label: String) -> bool:
	await tap(KEY_E)
	return check(game._fish_active and game.ui.modal_kind() == "fishing", label + " starts through Main input")

func finish() -> void:
	await destroy_game()
	print("FISHING_NOTICE checks=", checks, " failures=", failures, " directory=", directory)
	quit(1 if failures else 0)

func run() -> void:
	create_timer(90).timeout.connect(func() -> void: printerr("FISHING_NOTICE_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_FISH_NOTICE_DIR")
	if not directory.is_absolute_path(): printerr("FISHING_NOTICE_FAIL absolute directory required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	if not game.bridge.has_method("fishing_step") or not game.ui.has_method("show_fishing"):
		printerr("FISHING_NOTICE_FAIL matching frozen fishing inputs required")
		await destroy_game()
		quit(2)
		return
	if not await walk(preload("fishing_route.gd").standing(game.bridge)) or not await begin_cast("cancel cast"):
		await finish()
		return
	var first_token: int = game._fish_session
	var begin_message: String = game.ui._notice_text.text
	check(not begin_message.is_empty(), "actual begin notice is shown")
	# Isolated synthetic DTOs exercise the client guard only; Core stays active.
	var actual: Dictionary = game.bridge.call("fishing_data")
	for kind: String in ["missing-active", "paused", "nonterminal"]:
		var malformed: Dictionary = actual.duplicate(true)
		malformed["active"] = false
		malformed["paused"] = false
		malformed["phase"] = "terminal"
		match kind:
			"missing-active": malformed.erase("active")
			"paused": malformed["paused"] = true
			"nonterminal": malformed["phase"] = "idle"
		game._fish_publish({"ok":false, "session_id":first_token, "replayed":false, "message":"合成错误不应替换提示", "state":malformed})
		check(game.ui._notice_text.text == begin_message, "synthetic " + kind + " DTO cannot replace notice")
		game._fish_active = true
		game._fish_paused = false
		game.ui.update_fishing_state(actual)
	check(game.bridge.call("fishing_data") == actual, "synthetic guard fixture leaves actual Core state intact")
	await tap(KEY_ESCAPE)
	notice_equals_terminal("cancel")
	check(game.ui._notice_text.text != begin_message, "cancel no longer leaves the start notice")
	var old_replay: Dictionary = game.bridge.call("fishing_cancel", first_token)
	check(old_replay.get("replayed") == true, "Core returns replay for previous terminal")
	await tap(KEY_ESCAPE)
	if not await begin_cast("escape cast"):
		await finish()
		return
	var current_token: int = game._fish_session
	var current_notice: String = game.ui._notice_text.text
	game._fish_publish(old_replay)
	check(game._fish_active and game._fish_session == current_token and game.ui._notice_text.text == current_notice, "old terminal replay cannot overwrite new cast notice")
	var stale: Dictionary = game.bridge.call("fishing_cancel", first_token)
	game._fish_publish(stale)
	check(game._fish_active and game.ui._notice_text.text == current_notice, "old-token rejection cannot overwrite current start notice")
	await tap(KEY_E)
	check(game.bridge.call("fishing_data").code == "escaped", "real early E yields escape")
	notice_equals_terminal("early escape")
	await tap(KEY_ESCAPE)
	if not await begin_cast("auto cast"):
		await finish()
		return
	var auto_token: int = game._fish_session
	var frame := 0
	var fish: Dictionary = game.bridge.call("fishing_data")
	while fish.active and frame < 4000:
		var gap: float = float(fish.fish_center) - float(fish.bar_center)
		var axis := 0 if absf(gap) < 0.02 else (1 if gap > 0.0 else -1)
		game.ui.command.emit("fishing_hold", {"session_id":auto_token, "axis":axis})
		game._physics_process(0.025)
		fish = game.bridge.call("fishing_data")
		frame += 1
	check(fish.code == "caught", "actual full-progress tracking catches")
	notice_equals_terminal("automatic catch")
	var terminal_message: String = game.ui._notice_text.text
	game.ui._message_age = 1.0
	var replay: Dictionary = game.bridge.call("fishing_confirm", auto_token)
	game._fish_publish(replay)
	check(game.ui._notice_text.text == terminal_message and game.ui._message_age == 1.0, "replay does not restart the terminal notice")
	await finish()
