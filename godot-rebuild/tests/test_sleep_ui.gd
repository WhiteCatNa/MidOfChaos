extends SceneTree
## Main + real extension + viewport key input. Normal bed route comes first;
## optional native save fixtures are labelled separately from player flow.
const RenderFrame = preload("render_frame.gd")
var game: Node2D
var checks := 0
var failures := 0
var steps := 0
var directory := ""
var sleep_commands: Array = []

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		printerr("SLEEP_UI_FAIL: ", message)
	return value

func state() -> Dictionary:
	return game.bridge.snapshot()

func fingerprint() -> String:
	return JSON.stringify(state())

func tap(code: int, shift: bool = false, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.shift_pressed = shift
	event.echo = echo
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	event.echo = false
	Input.parse_input_event(event)
	await process_frame

func place(key: String) -> Vector2:
	for p: Dictionary in state().get("places", []):
		if str(p.get("key", "")) == key:
			return p.get("pos", Vector2.ZERO)
	check(false, "missing place " + key)
	return Vector2.ZERO

func walk(goal: Vector2) -> bool:
	var path: Array = game.bridge.path_to(goal)
	if not check(not path.is_empty(), "normal route to " + str(goal)):
		return false
	for point: Vector2 in path:
		var arrived := false
		for _i in range(300):
			var used: float = game.bridge.move_towards(point, 0.025)
			game.bridge.tick(0.025)
			steps += 1
			if used < 0.025 - 0.000001:
				arrived = true
				break
		if not check(arrived, "normal route reaches waypoint"):
			return false
	game.bridge.move(Vector2.ZERO, 0.025)
	game._refresh()
	return check(Vector2(state().get("player", Vector2.ZERO)).distance_to(goal) < 0.05, "normal route reaches destination")

func create_game(slot: String) -> void:
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
	var packed: PackedScene = load("res://Main.tscn")
	game = packed.instantiate()
	game.save_path_override = slot # Must precede _ready and all startup checks.
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.command.connect(func(action: String, payload: Dictionary) -> void:
		if action == "sleep": sleep_commands.append(int(payload.get("kind", -1))))
	await process_frame

func sleep_button(kind: int) -> Button:
	for node in game.ui.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and ((kind == 0 and button.text.contains("清晨")) or (kind == 1 and button.text.contains("退潮"))):
			return button
	return null

func open_sleep() -> bool:
	await tap(KEY_E)
	if not check(game.ui._modal == "sleep", "E opens real bedside sleep modal"):
		return false
	check(game._sleep_previews.size() == 2, "Main supplies two on-demand previews")
	for kind in [0, 1]:
		var button := sleep_button(kind)
		check(is_instance_valid(button), "sleep action button exists " + str(kind))
		var data: Dictionary = game._sleep_previews[kind]
		check(data == game.bridge.sleep_preview(kind), "cached preview equals Core projection")
		check(data.has("wake_display") == (kind == 0 or bool(data.get("tide_times_known", false))), "wake_display visibility obeys knowledge")
		var shown: Array[String] = []
		for label in game.ui._sleep_scrolls[kind].find_children("*", "Label", true, false):
			if label.visible: shown.append(label.text)
		check(shown.has(str(data.get("opportunity_text", ""))), "full Core opportunity is in the card")
		if not str(data.get("preparation_text", "")).is_empty():
			check(shown.has(str(data.get("preparation_text"))), "full preparation is in the card")
		if data.has("wake_display"):
			check(shown.has("醒来 · " + str(data.get("wake_display"))), "full Core date is in the card")
		else:
			check(shown.has("歇到下一次退潮"), "unknown tide has only neutral wake wording")
	return true

func restore_bed(slot: String) -> bool:
	if game.ui.is_modal_open(): game.ui.close_modal()
	var restored: Dictionary = game.bridge.load_game()
	game._apply_result(restored)
	game._refresh()
	check(bool(restored.get("ok", false)), "restore test bed save " + slot)
	return await open_sleep()

func expected_sleep(slot: String, kind: int) -> Dictionary:
	var reference: Object = ClassDB.instantiate("TideGameBridge")
	reference.set_save_path(slot)
	check(bool(reference.load_game().get("ok", false)), "reference loads isolated bed state")
	check(bool(reference.sleep(kind).get("ok", false)), "reference executes Core sleep")
	return reference.snapshot()

func expect_one_sleep(code: int, kind: int, slot: String) -> void:
	var expected := expected_sleep(slot, kind)
	var actual_epoch_before: int = int(state()["husbandry"]["epoch"])
	var fishing_epoch_before: int = int(state()["fishing"]["epoch"])
	sleep_commands.clear()
	await tap(code)
	check(sleep_commands == [kind], "key emits exactly one correct sleep command " + str(code))
	check(game.ui._modal != "sleep", "successful execution closes modal")
	var actual := state()
	check(int(actual["husbandry"]["epoch"]) == actual_epoch_before, "sleep preserves actual Bridge animal epoch")
	actual["husbandry"].erase("epoch")
	expected["husbandry"].erase("epoch")
	check(int(actual["fishing"]["epoch"]) == fishing_epoch_before, "sleep preserves actual Bridge fishing epoch")
	actual["fishing"].erase("epoch")
	expected["fishing"].erase("epoch")
	check(JSON.stringify(actual) == JSON.stringify(expected), "actual wake state matches independent Core execution except instance-local epoch")

func layout_and_capture(label: String = "normal") -> void:
	if DisplayServer.get_name() == "headless": return
	for size: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
		DisplayServer.window_set_size(size)
		for _i in range(30):
			await process_frame
			if DisplayServer.window_get_size() == size: break
		check(DisplayServer.window_get_size() == size, "actual OS window dimensions")
		for kind in [0,1]:
			var button := sleep_button(kind)
			if check(is_instance_valid(button), "visible sleep button"):
				check(root.get_visible_rect().encloses(button.get_global_rect()), "sleep button fits viewport")
		if check(await RenderFrame.draw(self), "real sleep frame drawn"):
			check(root.get_texture().get_image().save_png(directory.path_join("sleep-%s-%dx%d.png" % [label,size.x,size.y])) == OK, "sleep capture saved")

func fixture_flow() -> void:
	var manifest := OS.get_environment("MOC_SLEEP_UI_FIXTURES")
	if manifest.is_empty(): return
	var fixtures: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	if not check(fixtures is Array, "native UI fixture manifest accepted"): return
	for fixture: Dictionary in fixtures:
		var slot := directory.path_join("fixture-" + str(fixture.get("name", "")) + ".txt")
		check(DirAccess.copy_absolute(str(fixture.get("save_path", "")), slot) == OK, "copy independent fixture")
		await create_game(slot)
		check(game.ui.progress_guard_kind() == "startup", "fixture respects P1 startup protection")
		await tap(KEY_L)
		check(game.ui.progress_guard_kind().is_empty(), "explicit continue restores fixture")
		if not await open_sleep(): continue
		await layout_and_capture("native-fixture-" + str(fixture.get("name", "")))
		var before := fingerprint()
		await tap(KEY_ESCAPE)
		check(before == fingerprint(), "fixture cancel preserves state")
		if not await open_sleep(): continue
		await expect_one_sleep(KEY_1 if int(fixture.get("kind", 0)) == 0 else KEY_2, int(fixture.get("kind", 0)), slot)

func invalid_keyboard_layout() -> void:
	# Explicit long-error layout fixtures, not a claim of a naturally occurring
	# 200-line error. Commands still traverse the real viewport input handlers.
	var valid: Dictionary = game.bridge.sleep_preview(1)
	var invalid: Dictionary = game.bridge.sleep_preview(-1)
	invalid["message"] = (str(invalid.get("message", "")) + "错误阅读夹具。\n").repeat(80) + "错误正文末尾标记"
	for both_invalid in [false, true]:
		game.ui.show_sleep([invalid, invalid if both_invalid else valid])
		await process_frame
		await process_frame
		var before := fingerprint()
		sleep_commands.clear()
		await tap(KEY_TAB, not both_invalid)
		check(root.gui_get_focus_owner() == game.ui._sleep_scrolls[0], "invalid card participates in keyboard focus")
		for _page in range(100):
			var scroll: ScrollContainer = game.ui._sleep_scrolls[0]
			var bar: VScrollBar = scroll.get_v_scroll_bar()
			if float(scroll.scroll_vertical) + bar.page >= bar.max_value - 1: break
			await tap(KEY_PAGEDOWN)
		var final_bar: VScrollBar = game.ui._sleep_scrolls[0].get_v_scroll_bar()
		check(game.ui._sleep_scrolls[0].scroll_vertical > 0, "invalid card scrolls with keyboard")
		check(float(game.ui._sleep_scrolls[0].scroll_vertical) + final_bar.page >= final_bar.max_value - 1, "invalid error keyboard reaches full content end")
		for code in [KEY_1, KEY_E, KEY_ENTER]: await tap(code)
		if both_invalid:
			await tap(KEY_TAB)
			check(root.gui_get_focus_owner() == game.ui._sleep_scrolls[1], "second invalid card receives keyboard focus")
			for _page in range(100):
				var scroll: ScrollContainer = game.ui._sleep_scrolls[1]
				var bar: VScrollBar = scroll.get_v_scroll_bar()
				if float(scroll.scroll_vertical) + bar.page >= bar.max_value - 1: break
				await tap(KEY_DOWN)
				await tap(KEY_PAGEDOWN)
			var second_bar: VScrollBar = game.ui._sleep_scrolls[1].get_v_scroll_bar()
			check(game.ui._sleep_scrolls[1].scroll_vertical > 0 and float(game.ui._sleep_scrolls[1].scroll_vertical) + second_bar.page >= second_bar.max_value - 1, "second invalid card reaches full text end")
			for code in [KEY_2,KEY_E,KEY_ENTER]: await tap(code)
		var scroll_positions := [game.ui._sleep_scrolls[0].scroll_vertical, game.ui._sleep_scrolls[1].scroll_vertical]
		var error_focus := root.gui_get_focus_owner()
		await tap(KEY_Q)
		check(game.ui.progress_guard_kind() == "quit", "P1 quit guard covers scrolled error card")
		await tap(KEY_ESCAPE)
		check(root.gui_get_focus_owner() == error_focus, "P1 cancel restores error-scroll focus")
		check(scroll_positions == [game.ui._sleep_scrolls[0].scroll_vertical, game.ui._sleep_scrolls[1].scroll_vertical], "P1 cancel restores nonzero scroll positions")
		await layout_and_capture("layout-fixture-invalid-both-end" if both_invalid else "layout-fixture-invalid-single-end")
		check(sleep_commands.is_empty(), "invalid focus and shortcuts cannot execute")
		check(before == fingerprint(), "invalid keyboard browsing is read-only")
		await tap(KEY_ESCAPE)
		check(game.ui._modal.is_empty(), "invalid preview always permits cancellation")
	print("SLEEP_UI_LAYOUT_FIXTURE invalid_keyboard=single_and_both")

func rock_care_flow() -> void:
	await create_game(directory.path_join("normal-rock-care.txt"))
	if not walk(place("home")): return
	await tap(KEY_E)
	if not walk(place("bed")) or not await open_sleep(): return
	await tap(KEY_2)
	check(float(state().get("stamina", -1)) == 100, "normal low-tide sleep restores stamina")
	if not walk(Vector2(80,88)): return
	await tap(KEY_E)
	var tilled := 0
	for tile: Dictionary in state().get("farm", []):
		if float(state().get("stamina", 0)) <= 8: break
		var at: Vector2 = tile.get("pos", Vector2.ZERO)
		if bool(tile.get("tilled", false)) or not game.bridge.can_walk(at) or game.bridge.path_to(at).is_empty(): continue
		var target: Dictionary = game.bridge.query_at(at)
		if str(target.get("verb", "")) != "锄": continue
		if not walk(at): return
		await tap(KEY_E)
		var farm: Array = state().get("farm", [])
		check(bool(farm[int(tile.get("index", -1))].get("tilled", false)), "real E tills a new field")
		tilled += 1
	var remaining := float(state().get("stamina", -1))
	if not check(remaining > 0 and remaining <= 8, "normal farm work leaves low positive stamina"): return
	var chosen := -1
	var rocks: Array = state().get("rocks", [])
	for index in range(rocks.size()):
		var rock: Dictionary = rocks[index]
		var at: Vector2 = rock.get("pos", Vector2.ZERO)
		if bool(rock.get("flipped", false)) or bool(rock.get("looted", true)) or not game.bridge.can_walk(at) or game.bridge.path_to(at).is_empty(): continue
		var target: Dictionary = game.bridge.query_at(at)
		if str(target.get("verb", "")) != "翻开": continue
		chosen = index
		if not walk(at): return
		break
	if not check(chosen >= 0, "normal tide exposes an unlooted reachable rock"): return
	await tap(KEY_E)
	rocks = state().get("rocks", [])
	check(bool(rocks[chosen].get("flipped", false)) and not bool(rocks[chosen].get("replaced", true)), "real E flips selected rock")
	check(float(state().get("stamina", -1)) == 0, "real rock action consumes remaining stamina")
	await tap(KEY_E)
	rocks = state().get("rocks", [])
	check(not bool(rocks[chosen].get("flipped", true)) and bool(rocks[chosen].get("replaced", false)), "zero-stamina real E restores rock")
	check(float(state().get("stamina", -1)) == 0, "restoring rock costs no stamina")
	var restored := fingerprint()
	await tap(KEY_E)
	check(restored == fingerprint(), "same-period repeat does not flip or reward again")
	print("SLEEP_UI_NORMAL_ROCK tilled=",tilled," before_flip=",remaining," restored_at_zero=true")

func run() -> void:
	create_timer(90).timeout.connect(func() -> void:
		printerr("SLEEP_UI_FAIL: bounded timeout")
		quit(3))
	directory = OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty(): directory = OS.get_cache_dir().path_join("moc-sleep-ui-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(directory)
	var slot := directory.path_join("normal-bed.txt")
	await create_game(slot)
	check(game._session_started and game.ui.progress_guard_kind().is_empty(), "new isolated profile uses P1 missing-slot startup")
	if not walk(place("home")):
		finish()
		return
	await tap(KEY_E)
	if not check(str(state().get("scene_key", "")) == "home", "normal E enters home") or not walk(place("bed")):
		finish()
		return
	check(bool(game.bridge.save_game().get("ok", false)), "save independent bed state")
	if not await open_sleep():
		finish()
		return
	var before := fingerprint()
	var cached := JSON.stringify(game._sleep_previews)
	for _i in range(20): game._physics_process(0.1)
	check(before == fingerprint(), "sleep modal pauses production physics")
	check(cached == JSON.stringify(game._sleep_previews), "preview cache stays stable")
	await tap(KEY_Q)
	check(game.ui.progress_guard_kind() == "quit", "Q overlays P1 quit guard on sleep")
	await tap(KEY_ESCAPE)
	check(game.ui._modal == "sleep" and game.ui.progress_guard_kind().is_empty(), "P1 cancel restores sleep")
	check(before == fingerprint() and cached == JSON.stringify(game._sleep_previews), "quit-cancel preserves world and preview")
	await layout_and_capture()
	await tap(KEY_ESCAPE)
	check(before == fingerprint(), "cancel sleep does not consume time or resources")
	for entry in [[KEY_1,0],[KEY_2,1],[KEY_E,0],[KEY_ENTER,0]]:
		if await restore_bed(slot): await expect_one_sleep(int(entry[0]), int(entry[1]), slot)
	for code in [KEY_E,KEY_ENTER]:
		if not await restore_bed(slot): continue
		await tap(KEY_TAB)
		var low := sleep_button(1)
		check(is_instance_valid(low) and root.gui_get_focus_owner() == low, "Tab focuses low-tide action")
		before = fingerprint()
		cached = JSON.stringify(game._sleep_previews)
		var scroll_before := [game.ui._sleep_scrolls[0].scroll_vertical, game.ui._sleep_scrolls[1].scroll_vertical]
		await tap(KEY_Q)
		await tap(KEY_ESCAPE)
		check(scroll_before == [game.ui._sleep_scrolls[0].scroll_vertical, game.ui._sleep_scrolls[1].scroll_vertical], "P1 cancel restores both scroll positions")
		check(root.gui_get_focus_owner() == low, "P1 quit-cancel restores low-tide focus")
		check(before == fingerprint() and cached == JSON.stringify(game._sleep_previews), "focused quit-cancel stays read-only")
		await expect_one_sleep(code,1,slot)
	if await restore_bed(slot):
		await tap(KEY_TAB)
		await tap(KEY_TAB,true)
		check(root.gui_get_focus_owner() == sleep_button(0), "Shift+Tab returns dawn focus")
		before = fingerprint()
		sleep_commands.clear()
		await tap(KEY_2,false,true)
		check(sleep_commands.is_empty() and before == fingerprint(), "echo key cannot repeat sleep")
		# Deliberately invalidate location through real bridge movement; the UI must
		# display the Core refusal without discarding its original preview/focus.
		if walk(Vector2(80,88)):
			cached = JSON.stringify(game._sleep_previews)
			sleep_commands.clear()
			await tap(KEY_1)
			check(sleep_commands == [0] and game.ui._modal == "sleep", "rejected sleep retains modal")
			check(cached == JSON.stringify(game._sleep_previews), "rejection retains original preview")
			await tap(KEY_TAB)
			var low_action := sleep_button(1)
			check(root.gui_get_focus_owner() == low_action, "low rejection starts with low-tide focus")
			var other_text: Array = game.ui._sleep_scrolls[0].get_child(0).get_children().map(func(node: Node) -> String: return node.text if node is Label else "")
			var rejected: Dictionary = game.bridge.sleep(1)
			check(not bool(rejected.get("ok", true)), "Core supplies actual low-tide location refusal")
			sleep_commands.clear()
			await tap(KEY_E)
			check(sleep_commands == [1], "E requests the focused low action exactly once")
			check(game.ui._modal == "sleep" and root.gui_get_focus_owner() == low_action, "low refusal preserves modal and focus")
			check(game.ui._sleep_error_labels[1].visible and game.ui._sleep_error_labels[1].text == str(rejected.get("message", "")), "low refusal displays complete Core error")
			check(cached == JSON.stringify(game._sleep_previews), "low refusal preserves both cached previews")
			var other_after: Array = game.ui._sleep_scrolls[0].get_child(0).get_children().map(func(node: Node) -> String: return node.text if node is Label else "")
			check(other_text == other_after, "low refusal does not rewrite the other card")
			await layout_and_capture("real-low-refusal")
	# Learn the tide schedule through ordinary NPC approach, E and G.
	await tap(KEY_ESCAPE)
	if str(state().get("scene_key", "")) == "home":
		if walk(Vector2(80,88)): await tap(KEY_E)
	var learned := false
	for _attempt in range(4):
		var chen: Dictionary = {}
		for npc: Dictionary in state().get("npcs", []):
			if str(npc.get("name", "")) == "老陈": chen = npc
		if chen.is_empty() or not walk(chen.get("pos", Vector2.ZERO)): break
		await tap(KEY_E)
		if game.ui._modal == "dialog" and str(game.ui._dialog.get("name", "")) == "老陈":
			await tap(KEY_G)
			learned = true
			await tap(KEY_ESCAPE)
			break
	check(learned, "normal E/G conversation gives Chen starting wine")
	if learned and walk(place("home")):
		await tap(KEY_E)
		if walk(place("bed")) and await open_sleep():
			check(bool(game._sleep_previews[1].get("tide_times_known", false)), "normal gift unlocks tide knowledge")
			check(game._sleep_previews[1].has("wake_display"), "learned tide shows actual Core wake date")
			await layout_and_capture("real-learned-wake-date")
			await tap(KEY_ESCAPE)
			var start_year := int(state().get("year", 0))
			var storms := 0
			for day in range(112):
				if not await open_sleep(): break
				var dawn: Dictionary = game._sleep_previews[0]
				sleep_commands.clear()
				await tap(KEY_1)
				check(sleep_commands == [0], "daily dawn executes once " + str(day))
				check(is_equal_approx(float(state().get("minute", -1)), float(dawn.get("wake_minute", -2))), "daily dawn matches Core target")
				if str(state().get("weather", "")) == "台风":
					storms += 1
					check(not bool(state().get("flats_walkable", true)), "real typhoon wake forbids flats")
			check(int(state().get("year", 0)) > start_year, "normal 112-day bed loop crosses year")
			print("SLEEP_UI_NORMAL_YEAR days=112 storms=",storms)
			var early_dawn := false
			for _low in range(14):
				if not await open_sleep(): break
				await tap(KEY_2)
				if float(state().get("minute", 9999)) < 330:
					var day_before := int(state().get("day", -1))
					if not await open_sleep(): break
					await tap(KEY_1)
					check(int(state().get("day", -2)) == day_before and float(state().get("minute", -1)) == 330, "pre-dawn sleep wakes on same calendar day")
					early_dawn = true
					break
			check(early_dawn, "normal low-tide sleeps reach a pre-dawn case")
	await invalid_keyboard_layout()
	await rock_care_flow()
	await fixture_flow()
	await finish()

func finish() -> void:
	if is_instance_valid(game):
		game._shutdown_audio()
		game.queue_free()
		await process_frame
	var deadline := Time.get_ticks_usec() + 500_000
	while Time.get_ticks_usec() < deadline:
		await process_frame
	print("SLEEP_UI checks=%d steps=%d failures=%d directory=%s" % [checks,steps,failures,directory])
	quit(1 if failures else 0)
