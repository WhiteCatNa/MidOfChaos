extends SceneTree
## Real extension integration; normal walking, unique saves, no debug setters.
var bridge: Object
var failures := 0
var checks := 0
var steps := 0
var save_path := ""

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		printerr("SLEEP_PREVIEW_FAIL: ", message)
	return value

func fingerprint() -> String:
	return JSON.stringify(bridge.snapshot())

func place(key: String) -> Vector2:
	for p: Dictionary in bridge.snapshot().get("places", []):
		if str(p.get("key", "")) == key:
			return p.get("pos", Vector2.ZERO)
	check(false, "missing place " + key)
	return Vector2.ZERO

func walk_to(goal: Vector2) -> bool:
	var route: Array = bridge.path_to(goal)
	if not check(not route.is_empty(), "walk route exists to " + str(goal)):
		return false
	for target: Vector2 in route:
		for _i in range(200):
			var position: Vector2 = bridge.snapshot().get("player", Vector2.ZERO)
			var delta: Vector2 = target - position
			if delta.length() < 0.8:
				break
			var duration := minf(0.02, delta.length() / 48.0)
			bridge.move(delta, duration)
			bridge.tick(duration)
			steps += 1
	return check(Vector2(bridge.snapshot().get("player", Vector2.ZERO)).distance_to(goal) < 12, "walk reached target")

func at_bed() -> bool:
	if str(bridge.snapshot().get("scene_key", "")) != "home":
		if not walk_to(place("home")):
			return false
		var entered: Dictionary = bridge.interact()
		if not check(bool(entered.get("ok", false)) and str(bridge.snapshot().get("scene_key", "")) == "home", "entered home"):
			return false
	if not walk_to(place("bed")):
		return false
	var opened: Dictionary = bridge.interact()
	return check(str(opened.get("kind", "")) == "sleep", "bed uses production sleep interaction")

func preview(kind: int, precise: bool) -> Dictionary:
	var before := fingerprint()
	var data: Dictionary = bridge.sleep_preview(kind)
	check(bool(data.get("ok", false)) and bool(data.get("valid", false)), "valid bedside preview")
	check(int(data.get("sleep_kind", -1)) == kind, "sleep kind is preserved")
	check(not str(data.get("opportunity_text", "")).is_empty(), "one main opportunity is present")
	check(data.get("opportunity_text") is String and data.get("preparation_text") is String, "text fields have stable types")
	for key in ["wake_year", "wake_day", "wake_minute", "days_ahead"]:
		check(data.has(key) == precise, "wake field visibility: " + key)
	for _i in range(3):
		var repeated: Dictionary = bridge.sleep_preview(kind)
		if data != repeated:
			printerr("PREVIEW_DIFFERENCE first=", data, " repeated=", repeated)
		check(data == repeated, "repeat preview remains stable")
	check(before == fingerprint(), "preview does not mutate world snapshot")
	return data

func run() -> void:
	if not check(ClassDB.class_exists("TideGameBridge"), "real extension registered"):
		quit(1)
		return
	bridge = ClassDB.instantiate("TideGameBridge")
	if not check(bridge.has_method("sleep_preview"), "new method bound to Godot"):
		quit(1)
		return
	var folder := OS.get_cache_dir().path_join("intertidal-sleep-preview-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(folder)
	save_path = folder.path_join("slot.txt")
	bridge.set_save_path(save_path)
	bridge.new_game(20261106)
	var before := fingerprint()
	for kind in [-1, 0, 1, 2, 4294967296, 9223372036854775807]:
		check(not bool(bridge.sleep_preview(kind).get("ok", true)), "remote or invalid preview rejected: " + str(kind))
		check(not bool(bridge.sleep(kind).get("ok", true)), "remote or invalid sleep rejected: " + str(kind))
	check(before == fingerprint(), "remote rejection preserves state")
	if not at_bed():
		finish()
		return
	before = fingerprint()
	for kind in [-1, 2, 4294967296, 9223372036854775807]:
		check(not bool(bridge.sleep_preview(kind).get("ok", true)), "invalid bedside preview rejected before narrowing")
		check(not bool(bridge.sleep(kind).get("ok", true)), "invalid bedside command rejected before narrowing")
	check(before == fingerprint(), "invalid bedside calls preserve state")
	var dawn := preview(0, true)
	var low := preview(1, false)
	check(not bool(low.get("tide_times_known", true)), "new player does not know precise low tides")
	check(bool(bridge.save_game().get("ok", false)), "isolated save succeeded")
	var saved := FileAccess.get_file_as_bytes(save_path)
	bridge.sleep_preview(0)
	bridge.sleep_preview(1)
	check(bool(bridge.save_game().get("ok", false)), "save after query succeeded")
	check(saved == FileAccess.get_file_as_bytes(save_path), "preview preserves serialized Core state")
	var slept: Dictionary = bridge.sleep(0)
	check(bool(slept.get("ok", false)), "dawn command succeeds")
	var state: Dictionary = bridge.snapshot()
	check(int(state.get("year", 0)) == int(dawn.get("wake_year", -1)), "dawn year matches preview")
	check(int(state.get("day", -1)) == (int(dawn.get("wake_year", 0)) - 1) * 112 + int(dawn.get("wake_day", 0)) - 1, "dawn absolute day matches preview")
	check(is_equal_approx(float(state.get("minute", -1)), float(dawn.get("wake_minute", -2))), "dawn minute matches preview")
	check(bool(bridge.load_game().get("ok", false)), "restore isolated save")
	check(low == bridge.sleep_preview(1), "low preview stable across save/load")
	before = fingerprint()
	bridge.close_interaction()
	check(before == fingerprint(), "closing preview does not advance time or consume items")
	slept = bridge.sleep(1)
	check(bool(slept.get("ok", false)), "low command succeeds")
	check(not str(slept.get("message", "")).is_empty(), "wake message supplied by Core")
	check(fingerprint() != before, "actual sleep advances state")
	check(bool(bridge.load_game().get("ok", false)), "restore before read-only repeat")
	check(low == bridge.sleep_preview(1), "no reroll after sleeping and restoring")
	# Learn tides through the real gift interaction, not a debug flag setter.
	bridge.new_game(20261106)
	var learned := false
	for _attempt in range(4):
		var chen: Dictionary = {}
		for npc: Dictionary in bridge.snapshot().get("npcs", []):
			if str(npc.get("name", "")) == "老陈":
				chen = npc
		if chen.is_empty() or not walk_to(chen.get("pos", Vector2.ZERO)):
			break
		var talk: Dictionary = bridge.interact()
		if str(talk.get("kind", "")) == "dialog" and str(talk.get("name", "")) == "老陈":
			var gift: Dictionary = bridge.gift(int(chen.get("index", -1)))
			learned = bool(gift.get("ok", false))
			bridge.close_interaction()
			break
	check(learned, "met Chen and gave starting rice wine")
	if learned and at_bed():
		var known := preview(1, true)
		check(bool(known.get("tide_times_known", false)), "learned tide times are exposed")
		check(bool(bridge.sleep(1).get("ok", false)), "known low-tide sleep succeeds")
		state = bridge.snapshot()
		check(int(state.get("year", 0)) == int(known.get("wake_year", -1)), "low year matches Core preview")
		check(int(state.get("day", -1)) == (int(known.get("wake_year", 0)) - 1) * 112 + int(known.get("wake_day", 0)) - 1, "low absolute day matches Core preview")
		if not is_equal_approx(float(state.get("minute", -1)), float(known.get("wake_minute", -2))):
			printerr("WAKE_DIFFERENCE preview=", known, " actual=", state.get("minute"))
		check(is_equal_approx(float(state.get("minute", -1)), float(known.get("wake_minute", -2))), "low minute matches Core preview")
	projection_fixtures()
	finish()

func projection_fixtures() -> void:
	# Optional native-oracle fixtures exercise projection only. The Core owner
	# tests what the rules should say; this test checks exact text transmission.
	var manifest := OS.get_environment("MOC_SLEEP_PROJECTION_FIXTURES")
	if manifest.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	if not check(parsed is Array and not parsed.is_empty(), "native projection fixture manifest"):
		return
	for fixture: Dictionary in parsed:
		bridge.set_save_path(str(fixture.get("save_path", "")))
		if not check(bool(bridge.load_game().get("ok", false)), "load native fixture " + str(fixture.get("name", ""))):
			continue
		var before := fingerprint()
		var projected: Dictionary = bridge.sleep_preview(int(fixture.get("kind", 1)))
		check(bool(projected.get("ok", false)), "native fixture preview valid")
		for field in ["opportunity_id", "opportunity_text", "preparation_text", "tide_times_known"]:
			check(projected.get(field) == fixture.get(field), "exact Core projection " + str(fixture.get("name", "")) + ": " + field)
		check(before == fingerprint(), "projection fixture does not mutate world")

func finish() -> void:
	print("SLEEP_PREVIEW checks=%d steps=%d failures=%d save=%s" % [checks, steps, failures, save_path])
	quit(1 if failures else 0)
