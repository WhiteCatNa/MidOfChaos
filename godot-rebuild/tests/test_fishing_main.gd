extends "test_audio_main.gd"
## Real Main/UI/public Bridge. No Core or world-state injection. Headless input only.
# Drain audio against monotonic wall time; a long first frame must not consume
# an engine timer and leave streams alive during process exit.
func destroy_game() -> void:
	if is_instance_valid(game):
		var director: Node = game._audio_director
		root.remove_child(game)
		check(director._closed, "Main exit_tree shuts down audio")
		game.free()
		game = null
		var deadline := Time.get_ticks_usec() + 500_000
		while Time.get_ticks_usec() < deadline:
			await process_frame

func finish() -> void:
	await destroy_game()
	print("FISHING_MAIN checks=", checks, " failures=", failures, " directory=", directory)
	quit(1 if failures else 0)

func last_fishing_sound_is(director: Node, key: String) -> bool:
	var index: int = (int(director._voice_index) - 1 + director._voices.size()) % director._voices.size()
	return director._voices[index].stream == director._streams.get(key)

func set_fishing_key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func run() -> void:
	phase = "fishing_main"
	create_timer(120).timeout.connect(func() -> void:
		printerr("FISHING_MAIN_FAIL timeout")
		quit(3))
	directory = OS.get_environment("MOC_FISHING_MAIN_DIR")
	if not directory.is_absolute_path():
		printerr("FISHING_MAIN_FAIL expected absolute isolated directory")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	if not game.bridge.has_method("fishing_step") or not game.ui.has_method("show_fishing"):
		printerr("FISHING_MAIN_FAIL requires the frozen fishing Bridge and UI")
		await destroy_game()
		quit(2)
		return
	if not await walk(preload("fishing_route.gd").standing(game.bridge)):
		await finish()
		return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "fishing" and game._fish_active, "real Main interaction opens actual fishing session"):
		await finish()
		return
	var first: Dictionary = game.bridge.call("fishing_data")
	var token := int(first.session_id)
	var director: Node = game._audio_director
	check(director._fish_session == token and director._fish_cast_played and last_fishing_sound_is(director, "fish_cast_water"), "real new cast plays the correct typed cast sound once")
	for audio_key: String in ["fish_cast_water", "fish_caught", "fish_escaped", "fish_cancel"]:
		check(director._streams.get(audio_key) is AudioStream, "candidate fishing sound is mapped: " + audio_key)
	if OS.get_environment("MOC_FISHING_MAIN_PHASE") == "quit":
		game.request_exit()
		check(game.ui.progress_guard_kind() == "quit" and game.bridge.call("fishing_data").paused, "P1 quit guard pauses an active cast")
		game._progress_choice("discard_exit")
		check(game._quitting and game._audio_director._closed, "actual discard exit closes audio while terminating")
		print("FISHING_MAIN_QUIT checks=", checks, " failures=", failures)
		if failures: quit(1)
		return
	check(token > 0 and game._fish_session == token, "Main retains exact Bridge token")
	check(not first.has("fish_id") and not first.has("fish_name"), "active UI DTO hides catch")
	var player_before: Vector2 = game.bridge.snapshot().player
	for mapping: Array in [[KEY_A,-1], [KEY_LEFT,-1], [KEY_D,1], [KEY_RIGHT,1], [KEY_W,1], [KEY_UP,1], [KEY_S,-1], [KEY_DOWN,-1]]:
		await set_fishing_key(mapping[0], true)
		check(game._fish_axis == mapping[1], "actual key press selects expected fishing direction")
		await set_fishing_key(mapping[0], false)
		check(game._fish_axis == 0, "actual key release resets fishing direction")
	var positive_keys: Array = [KEY_D, KEY_RIGHT, KEY_W, KEY_UP]
	var negative_keys: Array = [KEY_A, KEY_LEFT, KEY_S, KEY_DOWN]
	for group: Array in [[positive_keys, 1], [negative_keys, -1]]:
		var keys: Array = group[0]
		var expected_axis: int = group[1]
		for i in range(keys.size()):
			for j in range(i + 1, keys.size()):
				await set_fishing_key(keys[i], true)
				await set_fishing_key(keys[j], true)
				check(game._fish_axis == expected_axis, "same-direction keys do not double the axis")
				await set_fishing_key(keys[i], false)
				check(game._fish_axis == expected_axis, "releasing one same-direction key preserves the other")
				await set_fishing_key(keys[j], false)
				check(game._fish_axis == 0, "releasing both same-direction keys returns neutral")
	for left_key: int in negative_keys:
		for right_key: int in positive_keys:
			await set_fishing_key(left_key, true)
			await set_fishing_key(right_key, true)
			check(game._fish_axis == 0, "opposite held keys combine to neutral")
			await set_fishing_key(left_key, false)
			check(game._fish_axis == 1, "releasing one opposing key preserves the other")
			await set_fishing_key(right_key, false)
			check(game._fish_axis == 0, "releasing both opposing keys returns neutral")
	game.ui._fish_down.grab_focus()
	await process_frame
	await set_fishing_key(KEY_ENTER, true)
	check(game._fish_axis == -1, "Enter held on left control reaches Main")
	await set_fishing_key(KEY_ENTER, false)
	check(game._fish_axis == 0, "Enter release on left control reaches Main")
	game.ui._fish_up.grab_focus()
	await process_frame
	await set_fishing_key(KEY_KP_ENTER, true)
	check(game._fish_axis == 1, "keypad Enter held on right control reaches Main")
	await set_fishing_key(KEY_KP_ENTER, false)
	check(game._fish_axis == 0, "keypad Enter release on right control reaches Main")
	check(game.bridge.snapshot().player == player_before, "fishing key events do not move the character")
	# Pass a real Bridge rejection through the same Main result handler used by
	# fishing commands, without injecting a fish outcome or changing world state.
	var before_rejection := JSON.stringify(game.bridge.snapshot())
	var voice_before_rejection: int = director._voice_index
	var rejected: Dictionary = game.bridge.call("fishing_step", token, 2, 0.05)
	game._fish_publish(rejected)
	check(director._voice_index == voice_before_rejection, "rejected input produces no fishing sound")
	check(not rejected.get("ok", true) and rejected.get("code") == "invalid_argument", "real invalid axis is rejected")
	check(game._fish_active and game.ui.modal_kind() == "fishing" and JSON.stringify(game.bridge.snapshot()) == before_rejection, "rejected command preserves current session and world")
	check(game.ui._fish_error_scroll.visible and game.ui._fish_error_text.text == rejected.get("message"), "full rejection is shown in fishing panel")
	var clock_before := float(game.bridge.snapshot().minute)
	game._physics_process(0.1)
	check(absf(float(game.bridge.snapshot().minute) - clock_before - 0.2) < 0.001, "long frame clamps to one 0.05 Core step")
	var frozen := JSON.stringify(game.bridge.snapshot())
	game._physics_process(0.0)
	game._physics_process(NAN)
	check(JSON.stringify(game.bridge.snapshot()) == frozen, "zero and nonfinite frames do not mutate cast")
	await set_fishing_key(KEY_D, true)
	check(game._fish_axis == 1, "actual UI hold selects direction without stepping")
	game.ui.command.emit("fishing_hold", {"session_id":token + 1, "axis":-1})
	check(game._fish_axis == 1, "stale input cannot alter current direction")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game._fish_axis == 0 and game.ui._fish_keys.is_empty() and game.bridge.call("fishing_data").paused, "focus out clears UI keys and direction and pauses Core")
	frozen = JSON.stringify(game.bridge.snapshot())
	game._physics_process(0.05)
	check(JSON.stringify(game.bridge.snapshot()) == frozen, "unfocused frame does not advance Core")
	game.request_exit()
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.bridge.call("fishing_data").paused and game._fish_axis == 0, "focus in cannot resume through P1 guard")
	game._physics_process(0.05)
	check(JSON.stringify(game.bridge.snapshot()) == frozen, "guard holds world frozen")
	game._progress_choice("cancel")
	check(not game.bridge.call("fishing_data").paused and game._fish_axis == 0, "guard cancel resumes neutral")
	# Existing directory as the file path produces a real, isolated save error.
	var invalid_save_path := directory.path_join("save-is-directory")
	DirAccess.make_dir_recursive_absolute(invalid_save_path)
	game.bridge.set_save_path(invalid_save_path)
	game.ui.command.emit("fishing_hold", {"session_id":token, "axis":1})
	game.request_exit()
	var guarded: Dictionary = game.bridge.call("fishing_data")
	game._progress_choice("save_exit")
	check(game.ui.progress_guard_kind() == "quit" and not str(game.ui._progress_guard_data.get("error", "")).is_empty(), "failed actual save preserves P1 error guard")
	check(game.bridge.call("fishing_data") == guarded and game._fish_axis == 0, "failed actual save preserves paused session and progress")
	game._progress_choice("cancel")
	check(not game.bridge.call("fishing_data").paused and game._fish_axis == 0, "cancelling failed-save guard resumes neutral")
	game.bridge.set_save_path(slot)
	game._command("save", {})
	check(FileAccess.file_exists(slot), "Main saves active cast to isolated slot")
	check(FileAccess.get_file_as_string(slot).begins_with("CHAOjian 12\nlayout_id 2\n"), "actual active cast is saved in S12 format")
	var saved_world: Dictionary = game.bridge.snapshot()
	var saved: Dictionary = game.bridge.call("fishing_data")
	var bad := directory.path_join("invalid.txt")
	var file := FileAccess.open(bad, FileAccess.WRITE)
	file.store_string("invalid")
	file.close()
	game.bridge.set_save_path(bad)
	game._command("load", {})
	check(game.bridge.call("fishing_data") == saved and game._fish_session == token, "failed Main load retains active session")
	game.bridge.set_save_path(slot)
	var voice_before_load: int = director._voice_index
	game._command("load", {})
	check(director._voice_index == voice_before_load, "restored cast does not replay new-cast audio")
	var restored: Dictionary = game.bridge.call("fishing_data")
	check(restored.active and int(restored.session_id) != token, "successful Main load adopts fresh token")
	check(game._fish_session == int(restored.session_id) and not restored.paused and game._fish_axis == 0, "recovered cast resumes neutral after guard")
	var loaded_world: Dictionary = game.bridge.snapshot()
	for key: String in ["minute", "stamina", "money", "inventory", "scene_key"]:
		check(JSON.stringify(loaded_world.get(key)) == JSON.stringify(saved_world.get(key)), "S11 restore preserves actual " + key)
	for key: String in ["progress", "fish_center", "bar_center"]:
		check(is_equal_approx(float(restored.get(key, -1.0)), float(saved.get(key, -2.0))), "S11 restore preserves fishing " + key)
	game.ui.command.emit("fishing_confirm", {"session_id":token})
	check(game.bridge.call("fishing_data").active and game._fish_session == int(restored.session_id), "stale old token cannot settle restored cast")
	var current := int(restored.session_id)
	var frames := 0
	var fish: Dictionary = restored
	while fish.active and float(fish.progress) < 0.55 and frames < 4000:
		var gap: float = float(fish.fish_center) - float(fish.bar_center)
		var axis := 0 if absf(gap) < 0.02 else (1 if gap > 0.0 else -1)
		game.ui.command.emit("fishing_hold", {"session_id":current, "axis":axis})
		game._physics_process(0.025)
		fish = game.bridge.call("fishing_data")
		frames += 1
	if check(fish.active and fish.can_confirm, "actual tracking reaches early catch threshold"):
		await tap(KEY_E)
		check(not game.bridge.call("fishing_data").active and game.ui.modal_kind() == "fishing_result", "real E early catch opens actual result")
		check(director._fish_session == current and director._fish_terminal_played and last_fishing_sound_is(director, "fish_caught"), "real caught transition emits correct terminal sound after restore")
		check(not game.ui._fish_result_text.text.is_empty(), "UI displays real catch result and awards")
		frozen = JSON.stringify(game.bridge.snapshot())
		var voice_after_catch: int = director._voice_index
		game.ui.command.emit("fishing_confirm", {"session_id":current})
		check(JSON.stringify(game.bridge.snapshot()) == frozen, "terminal replay cannot tick or award twice")
		check(director._voice_index == voice_after_catch, "terminal replay cannot emit a second sound")
		await tap(KEY_ESCAPE)
		await tap(KEY_E)
		if check(game._fish_active and game.ui.modal_kind() == "fishing", "second real cast opens"):
			var auto_token: int = int(game._fish_session)
			var auto_frames := 0
			var auto_fish: Dictionary = game.bridge.call("fishing_data")
			while auto_fish.active and auto_frames < 4000:
				var gap: float = float(auto_fish.fish_center) - float(auto_fish.bar_center)
				var axis := 0 if absf(gap) < 0.02 else (1 if gap > 0.0 else -1)
				game.ui.command.emit("fishing_hold", {"session_id":auto_token, "axis":axis})
				game._physics_process(0.025)
				auto_fish = game.bridge.call("fishing_data")
				auto_frames += 1
			check(not auto_fish.active and auto_fish.code == "caught" and game.ui.modal_kind() == "fishing_result", "actual full progress automatically presents caught result")
			check(director._fish_session == auto_token and director._fish_terminal_played and last_fishing_sound_is(director, "fish_caught"), "automatic catch emits the correct terminal sound")
			check(not game.ui._fish_result_text.text.is_empty(), "automatic result displays real outcome")
			await tap(KEY_ESCAPE)
			await tap(KEY_E)
			if check(game._fish_active and game.ui.modal_kind() == "fishing", "third real cast opens"):
				var cancel_token: int = game._fish_session
				game.ui._fish_cancel.grab_focus()
				await process_frame
				await tap(KEY_ENTER)
				check(not game.bridge.call("fishing_data").active and game.ui.modal_kind() == "fishing_result", "Enter on focused cancel shows actual terminal result")
				check(director._fish_session == cancel_token and director._fish_terminal_played and last_fishing_sound_is(director, "fish_cancel"), "real cancel emits the correct terminal sound")
	await tap(KEY_ESCAPE)
	await tap(KEY_E)
	if check(game._fish_active and game.ui.modal_kind() == "fishing", "fourth real cast opens for early escape"):
		var escape_token: int = game._fish_session
		await tap(KEY_E)
		var escaped: Dictionary = game.bridge.call("fishing_data")
		check(not escaped.active and escaped.code == "escaped" and game.ui.modal_kind() == "fishing_result", "actual early E escapes without reaching 55 percent")
		check(director._fish_session == escape_token and director._fish_terminal_played and last_fishing_sound_is(director, "fish_escaped"), "real escape emits the correct terminal sound despite ok=false")
		await tap(KEY_ESCAPE)
	if not game.bridge.has_method("fishing_supply_offers"):
		check(false, "merged Bridge exposes real merchant offers")
		await finish()
		return
	# A night on the pier triggers the existing midnight rescue. Return
	# to town before waiting for the merchant on a later day.
	if not await walk(place("home")): await finish(); return

	var ticks := 0
	while int(game.bridge.snapshot().day) < 4 and ticks < 100000:
		game.bridge.tick(0.05)
		ticks += 1
	if check(int(game.bridge.snapshot().day) >= 4, "natural world reaches first merchant day") and await walk(place("cart")):
		await tap(KEY_E)
		if check(game.ui.modal_kind() == "seeds", "real merchant opens the existing seed cart"):
			var offers: Dictionary = game.bridge.call("fishing_supply_offers")
			check(offers.get("available") == true and game.ui._supply_data.get("revision") == offers.get("revision"), "Main presents actual supply revision")
			game.ui._supply_tab.pressed.emit()
			await process_frame
			var rows: Array = offers.get("offers", [])
			if check(not rows.is_empty() and rows[0].get("can_buy") == true, "real first merchant offer can be purchased"):
				var id := int(rows[0].offer_id)
				var revision := int(offers.revision)
				var price := int(rows[0].price)
				var money := int(game.bridge.snapshot().money)
				var button: Button = game.ui._supply_buttons[id]
				button.grab_focus()
				button.pressed.emit()
				await process_frame
				check(int(game.bridge.snapshot().money) == money - price, "actual purchase uses Bridge price")
				check(game.ui._supply_buttons[id] == button and not game.ui._supply_result_message.is_empty(), "refresh preserves offer control and result")
				money = int(game.bridge.snapshot().money)
				game.ui.command.emit("buy_fishing_supply", {"offer_id":id, "revision":revision - 1})
				check(int(game.bridge.snapshot().money) == money and not game.ui._supply_result_message.is_empty(), "stale revision is rejected with displayed result")
				await tap(KEY_ESCAPE)
				# Wait through ordinary world time for a known spring sea window.
				var sea_ticks := 0
				while (float(game.bridge.snapshot().minute) < 360.0 or float(game.bridge.snapshot().minute) >= 660.0) and sea_ticks < 12000:
					game.bridge.tick(0.05)
					sea_ticks += 1
				if check(sea_ticks < 12000, "normal time reaches an ocean fishing window") and await walk(preload("fishing_route.gd").standing(game.bridge)):
					await tap(KEY_E)
					if check(game._fish_active and game.ui.modal_kind() == "fishing", "fish again after actual merchant purchase"):
						var after_purchase: Dictionary = game.bridge.call("fishing_data")
						var has_bought_hook := false
						for hook: Dictionary in after_purchase.get("hooks", []):
							if int(hook.get("item_id", -1)) == int(rows[0].get("item_id", -2)) and int(hook.get("count", 0)) > 0:
								has_bought_hook = true
						check(has_bought_hook, "fresh fishing state includes the purchased passive hook")
						game.ui.command.emit("fishing_cancel", {"session_id":game._fish_session})
	await finish()
