extends SceneTree
## Production bridge/controller compatibility regressions. Uses cache fixtures
## exclusively; never reads/writes the player's sample-slot1 or old slot1.
var failures := 0
var checks := 0
var bridge: Object
var main: Node
var directory := ""
var fixture_path := ""
const SEED := 20261106
const ITEM_FIELDS := ["id", "count", "day", "quality"]

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("COMPAT_FAIL: ", message)

func write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		check(false, "Could not create isolated fixture")
		return false
	file.store_string(text)
	file.close()
	return true

func total(items: Array) -> int:
	var count := 0
	for item: Dictionary in items:
		count += int(item.get("count", 0))
	return count

func same_item(actual: Dictionary, expected: Dictionary, context: String) -> void:
	for field: String in ITEM_FIELDS:
		check(int(actual.get(field, -1)) == int(expected.get(field, -2)), context + ": " + field)

func fingerprint(state: Dictionary) -> String:
	var values := {}
	for key in ["seed", "day", "minute", "money", "stamina", "hp", "scene_key", "player", "facing", "moving", "tide_height", "hotbar", "inventory", "npcs", "rocks", "bubbles", "drift", "plots", "farm"]:
		values[key] = state.get(key)
	return JSON.stringify(values)

func legacy_fixture(base: String, hotbar: int, item: Dictionary = {}) -> String:
	var rows := PackedStringArray()
	var saw_scene := false
	var saw_slot := false
	for line: String in base.split("\n"):
		if line.begins_with("scene "):
			var fields := line.split(" ")
			fields[4] = str(hotbar)
			line = " ".join(fields)
			saw_scene = true
		elif not item.is_empty() and line.begins_with("invx9 %d " % hotbar):
			line = "invx9 %d %d %d %d %d" % [hotbar, int(item.id), int(item.count), int(item.day), int(item.quality)]
			saw_slot = true
		rows.append(line)
	check(saw_scene, "Fixture must replace a scene record")
	check(item.is_empty() or saw_slot, "Fixture must replace the exact inventory record")
	return "\n".join(rows)

func run() -> void:
	check(ClassDB.class_exists("TideGameBridge"), "Real extension is registered")
	if failures:
		finish()
		return
	directory = OS.get_cache_dir().path_join("intertidal-compat-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Create isolated cache directory")
	fixture_path = directory.path_join("legacy-copy.txt")
	bridge = ClassDB.instantiate("TideGameBridge")
	bridge.new_game(SEED)
	bridge.set_save_path(fixture_path)
	check(bool(bridge.save_game().get("ok", false)), "Save baseline fixture")
	var base := FileAccess.get_file_as_string(fixture_path)
	var original: Array = bridge.snapshot().get("inventory", [])
	check(original.size() == 24, "Baseline has 24 slots")
	if original.size() != 24:
		finish()
		return

	# Core saves legally allow hotbarSel 0..23; UI exposes only slots 0..8.
	# Preserve the selected stack in visible slot zero, swapping full metadata.
	for hotbar in range(9, 24):
		var selected := {"id": int(original[9].id), "count": 31, "day": 3, "quality": 3}
		var expected := original.duplicate(true)
		expected[hotbar] = selected.duplicate(true)
		var before_total := total(expected)
		expected[0] = selected.duplicate(true)
		expected[hotbar] = original[0].duplicate(true)
		bridge.new_game(SEED)
		check(write_text(fixture_path, legacy_fixture(base, hotbar, selected)), "Create legacy hotbar fixture")
		check(bool(bridge.load_game().get("ok", false)), "Accept legal old hotbar %d" % hotbar)
		var state: Dictionary = bridge.snapshot()
		check(int(state.get("hotbar", -1)) == 0, "Normalize legacy hotbar %d to zero" % hotbar)
		var actual: Array = state.get("inventory", [])
		check(total(actual) == before_total, "Preserve total items for hotbar %d" % hotbar)
		for slot in range(24):
			same_item(actual[slot], expected[slot], "Legacy hotbar %d slot %d" % [hotbar, slot])
		check(bool(bridge.save_game().get("ok", false)), "Save normalized state")
		check(bool(bridge.load_game().get("ok", false)), "Reload normalized state")
		var again: Array = bridge.snapshot().get("inventory", [])
		for slot in range(24):
			same_item(again[slot], expected[slot], "Normalized roundtrip slot %d" % slot)

	# Even an empty selected legacy slot is legal; preserve the empty hand and
	# move slot zero's prior stack intact to its previous position.
	bridge.new_game(SEED)
	check(write_text(fixture_path, legacy_fixture(base, 23)), "Create empty selection fixture")
	check(bool(bridge.load_game().get("ok", false)), "Accept empty old selection")
	var empty_state: Dictionary = bridge.snapshot()
	check(int(empty_state.hotbar) == 0, "Normalize empty legacy selection")
	var empty_items: Array = empty_state.inventory
	same_item(empty_items[0], original[23], "Empty hand preserved")
	same_item(empty_items[23], original[0], "Displaced stack preserved")

	# Invalid/missing/broken saves must leave the active world untouched.
	for invalid in [legacy_fixture(base, 24), legacy_fixture(base, -1), "not a game save"]:
		bridge.new_game(SEED)
		bridge.move(Vector2.RIGHT, 0.02)
		bridge.tick(0.02)
		var before := fingerprint(bridge.snapshot())
		write_text(fixture_path, invalid)
		check(not bool(bridge.load_game().get("ok", true)), "Reject invalid save")
		check(before == fingerprint(bridge.snapshot()), "Invalid load preserves active world")
	bridge.set_save_path(directory.path_join("missing.txt"))
	var before_missing := fingerprint(bridge.snapshot())
	check(not bool(bridge.load_game().get("ok", true)), "Reject missing save")
	check(before_missing == fingerprint(bridge.snapshot()), "Missing load preserves world")

	# Instantiate the real Main and UI. _ready configures a player save path but
	# receives an isolated path before ready, including startup inspection.
	main = load("res://Main.tscn").instantiate()
	main.save_path_override = directory.path_join("controller-copy.txt")
	main.audio_settings_path_override = directory.path_join("audio-settings.cfg")
	root.add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	await process_frame
	main.bridge.set_save_path(directory.path_join("controller-copy.txt"))
	main.bridge.new_game(SEED)
	main._refresh()
	check(bool(main.bridge.save_game().get("ok", false)), "Save controller fixture")
	main.route = main.bridge.path_to(Vector2(220, 270))
	check(not main.route.is_empty(), "Prepare pending click route")
	main.ui.show_pause()
	main._physics_process(0.02)
	main._refresh_time = 0.031
	main._command("load", {})
	check(main.route.is_empty(), "Successful same-scene load clears pending route")
	check(is_zero_approx(float(main._refresh_time)), "Successful load resets refresh timer")
	check(not main.ui.is_modal_open(), "Successful load closes pause")
	var after_load: Vector2 = main.bridge.snapshot().get("player")
	for i in range(4):
		main._physics_process(0.02)
	check(after_load.is_equal_approx(main.bridge.snapshot().get("player")), "No unrequested movement after load")

	main.route = main.bridge.path_to(Vector2(220, 270))
	main.ui.show_pause()
	main._physics_process(0.02)
	main._refresh_time = 0.031
	main._command("new_game", {})
	check(main.route.is_empty(), "New game clears pending route")
	check(is_zero_approx(float(main._refresh_time)), "New game resets refresh timer")
	check(not main.ui.is_modal_open(), "New game closes pause")
	var after_new: Vector2 = main.bridge.snapshot().get("player")
	for i in range(4):
		main._physics_process(0.02)
	check(after_new.is_equal_approx(main.bridge.snapshot().get("player")), "No unrequested movement after new game")

	# A rejected controller load keeps its modal, route and world intact.
	main.route = main.bridge.path_to(Vector2(220, 270))
	main.ui.show_pause()
	main._physics_process(0.02)
	var pending: Array = main.route.duplicate()
	var before_bad := fingerprint(main.bridge.snapshot())
	write_text(directory.path_join("controller-copy.txt"), "broken controller fixture")
	main._command("load", {})
	check(main.ui.is_modal_open(), "Rejected load leaves pause open")
	check(main.route == pending, "Rejected load retains controller route")
	check(before_bad == fingerprint(main.bridge.snapshot()), "Rejected controller load preserves state")

	# Pausing through inventory must update the presentation state, too.
	main.ui.close_modal()
	main.route.clear()
	main._refresh()
	Input.action_press("right")
	main._physics_process(0.02)
	Input.action_release("right")
	check(bool(main.state.get("moving", false)), "Prepare moving presentation state")
	main.ui.open_bag()
	main._physics_process(0.02)
	check(not bool(main.bridge.snapshot().get("moving", true)), "Modal stops Core movement")
	check(not bool(main.state.get("moving", true)), "Modal stops displayed walking animation")
	main._shutdown_audio()
	var audio_deadline := Time.get_ticks_usec() + 500000
	while Time.get_ticks_usec() < audio_deadline: await process_frame
	main.queue_free()
	await process_frame
	finish()

func finish() -> void:
	print("COMPAT_REGRESSION checks=%d failures=%d cache_dir=%s" % [checks, failures, directory])
	quit(1 if failures else 0)
