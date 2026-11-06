extends SceneTree
## Integration test: calls the real C++ extension, walks all routes through move,
## and writes only to its unique test directory. No teleport or debug setters.
const SEED := 20261106
var bridge: Object
var failures := 0
var steps := 0
var action_log: Array[String] = []
var save_dir := ""
var save_path := ""

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)
		if bridge != null:
			var s: Dictionary = bridge.snapshot()
			printerr("  state: ", s.get("scene_key"), " ", s.get("clock"), " player=", s.get("player"), " prompt=", s.get("prompt"))
	return condition

func record(label: String, result: Dictionary) -> void:
	var s: Dictionary = bridge.snapshot()
	var text := "%s scene=%s clock=%s pos=%s ok=%s kind=%s message=%s" % [label, str(s.get("scene_key")), str(s.get("clock")), str(s.get("player")), str(result.get("ok")), str(result.get("kind", "")), str(result.get("message", ""))]
	action_log.append(text)
	print(text)

func item_total(state: Dictionary) -> int:
	var n := 0
	for item in state.get("inventory", []):
		n += int(item.get("count", 0))
	return n

func fingerprint(state: Dictionary) -> String:
	var data: Dictionary = {}
	for key in ["day", "minute", "money", "stamina", "hp", "scene_key", "player", "tide_height", "hotbar", "inventory", "npcs", "rocks", "bubbles", "drift", "plots", "farm"]:
		data[key] = state.get(key)
	return JSON.stringify(data)

func place(key: String) -> Vector2:
	var s: Dictionary = bridge.snapshot()
	for p in s.get("places", []):
		if str(p.get("key")) == key:
			return p.get("pos", Vector2.ZERO)
	check(false, "Missing place " + key)
	return Vector2.ZERO

func walk_to(goal: Vector2, label: String) -> bool:
	var initial: Dictionary = bridge.snapshot()
	var original_scene := str(initial.get("scene_key"))
	var points: Array = bridge.path_to(goal)
	if not check(not points.is_empty(), "No route for " + label + " goal=" + str(goal)):
		return false
	for target in points:
		var stagnant := 0
		for _iteration in range(160):
			var before: Dictionary = bridge.snapshot()
			var position: Vector2 = before.get("player", Vector2.ZERO)
			var difference: Vector2 = Vector2(target) - position
			if difference.length() <= 0.8:
				break
			var delta := minf(0.02, difference.length() / 48.0)
			bridge.move(difference, delta)
			bridge.tick(delta)
			steps += 1
			var after: Dictionary = bridge.snapshot()
			var next: Vector2 = after.get("player", Vector2.ZERO)
			if not check(str(after.get("scene_key")) == original_scene, "Scene changed while walking " + label):
				return false
			if not check(bridge.can_walk(next), "Player moved into blocked tile " + label):
				return false
			stagnant = stagnant + 1 if next.distance_to(position) < 0.001 else 0
			if stagnant > 10:
				check(false, "Movement stuck on route " + label + " target=" + str(target))
				return false
	var final: Dictionary = bridge.snapshot()
	var final_position: Vector2 = final.get("player", Vector2.ZERO)
	return check(final_position.distance_to(goal) <= 12.0, "Route ended too far from " + label + ": " + str(final_position.distance_to(goal)))

func enter(key: String, expected: String) -> bool:
	if not walk_to(place(key), key + " door"):
		return false
	var result: Dictionary = bridge.interact()
	record("enter " + key, result)
	return check(bool(result.get("ok", false)) and str(bridge.snapshot().get("scene_key")) == expected, "Could not enter " + key)

func leave() -> bool:
	if not walk_to(Vector2(80, 88), "interior exit"):
		return false
	var result: Dictionary = bridge.interact()
	record("leave interior", result)
	return check(bool(result.get("ok", false)) and str(bridge.snapshot().get("scene_key")) == "overworld", "Could not leave interior")

func approach_npc(name: String) -> Dictionary:
	for _attempt in range(4):
		var s: Dictionary = bridge.snapshot()
		var target: Dictionary = {}
		for npc in s.get("npcs", []):
			if str(npc.get("name")) == name:
				target = npc
				break
		if not check(not target.is_empty(), "NPC not visible: " + name):
			return {}
		if not walk_to(target.get("pos", Vector2.ZERO), "NPC " + name):
			return {}
		var result: Dictionary = bridge.interact()
		record("talk " + name, result)
		if str(result.get("kind", "")) == "dialog" and str(result.get("name", "")) == name:
			return result
	check(false, "Could not interact with expected NPC " + name)
	return {}

func baseline() -> void:
	var path := OS.get_environment("MOC_NATIVE_BASELINE")
	if not check(not path.is_empty() and FileAccess.file_exists(path), "Provide MOC_NATIVE_BASELINE from tests/native_bridge_baseline.cpp"):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not check(raw is Dictionary, "Native baseline is not JSON"):
		return
	var native: Dictionary = raw
	var state: Dictionary = bridge.snapshot()
	for key in ["seed", "day", "money"]:
		check(int(state.get(key, -1)) == int(native.get(key, -2)), "Native baseline mismatch: " + key)
	for key in ["minute", "stamina", "hp", "tide_height"]:
		check(is_equal_approx(float(state.get(key, -1)), float(native.get(key, -2))), "Native baseline mismatch: " + key)
	var point: Vector2 = state.get("player", Vector2.ZERO)
	var native_point: Array = native.get("player", [])
	check(native_point.size() == 2 and point.is_equal_approx(Vector2(float(native_point[0]), float(native_point[1]))), "Native player position mismatch")
	var inv: Array = state.get("inventory", [])
	var native_inv: Array = native.get("inventory", [])
	check(inv.size() == 24 and native_inv.size() == 24, "Inventory must have exactly 24 slots")
	for index in range(mini(inv.size(), native_inv.size())):
		for key in ["id", "count", "day", "quality"]:
			check(int(inv[index].get(key, -1)) == int(native_inv[index].get(key, -2)), "Native slot %d mismatch: %s" % [index, key])

func run() -> void:
	if not check(ClassDB.class_exists("TideGameBridge"), "Real TideGameBridge extension did not register"):
		finish()
		return
	bridge = ClassDB.instantiate("TideGameBridge")
	bridge.new_game(SEED)
	save_dir = OS.get_cache_dir().path_join("intertidal-bridge-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(save_dir)
	save_path = save_dir.path_join("slot-test.txt")
	bridge.set_save_path(save_path)
	baseline()
	var state: Dictionary = bridge.snapshot()
	var before := fingerprint(state)
	for slot in [-1, 9, 24, 1000000]:
		check(not bool(bridge.select_hotbar(slot).get("ok", true)), "Invalid hotbar selection accepted")
	for slot in [-1, 23, 24, 1000000]:
		check(not bool(bridge.swap_slot(slot).get("ok", true)), "Invalid/empty bag selection accepted")
	check(before == fingerprint(bridge.snapshot()), "Invalid slot command changed state")
	check(not bool(bridge.sleep(0).get("ok", true)), "Sleeping away from home was accepted")
	check(not bool(bridge.sell(0).get("ok", true)), "Remote fresh-fish sale was accepted")
	check(not bool(bridge.sell(1).get("ok", true)), "Remote shop sale was accepted")
	check(not bool(bridge.gift(0).get("ok", true)), "Remote gift was accepted")
	check(before == fingerprint(bridge.snapshot()), "Rejected remote action changed state")
	check(not bridge.recipe_list().is_empty(), "Recipe data was not exposed")
	for invalid_recipe in [-1, 4294967296, 9223372036854775807]:
		var rejected: Dictionary = bridge.cook(invalid_recipe)
		check(not bool(rejected.get("ok",true)) and str(rejected.get("message","")).contains("配方"), "Invalid 64-bit recipe index accepted")
	check(not bool(bridge.cook(0).get("ok", true)), "Cooking away from the stove was accepted")
	check(not bool(bridge.quest_action(-1).get("ok", true)), "Invalid remote quest action was accepted")
	check(before == fingerprint(bridge.snapshot()), "Rejected service command changed state")
	var inv: Array = state.get("inventory", [])
	check(bool(bridge.swap_slot(9).get("ok", false)), "Valid bag swap failed")
	var swapped: Array = bridge.snapshot().get("inventory", [])
	for key in ["id", "count", "day", "quality"]:
		check(swapped[0].get(key) == inv[9].get(key) and swapped[9].get(key) == inv[0].get(key), "Bag swap lost " + key)
	bridge.swap_slot(9)
	if not enter("home", "home") or not walk_to(place("bed"), "bed"):
		finish()
		return
	var result: Dictionary = bridge.interact()
	record("bed interact", result)
	check(str(result.get("kind")) == "sleep", "Bed did not open sleep flow")
	result = bridge.sleep(1)
	record("sleep until low tide", result)
	check(bool(result.get("ok", false)), "Low tide sleep failed")
	check(bool(bridge.snapshot().get("flats_walkable", false)), "Low tide sleep did not make flats walkable")
	if not leave():
		finish()
		return
	var harvested := false
	state = bridge.snapshot()
	for bubble in state.get("bubbles", []):
		var at: Vector2 = bubble.get("pos", Vector2.ZERO)
		if bool(bubble.get("dug", false)) or not bridge.can_walk(at):
			continue
		if str(bridge.query_at(at).get("title", "")) != "气泡":
			continue
		if not walk_to(at, "low tide bubble"):
			finish()
			return
		var total := item_total(bridge.snapshot())
		result = bridge.interact()
		record("collect bubble", result)
		if item_total(bridge.snapshot()) > total:
			harvested = true
			break
	# Bubbles only spawn after rain/storm. A clear-day sample gathers a real
	# exposed rock instead of inventing a weather or inventory debug override.
	if not harvested:
		state = bridge.snapshot()
		for rock in state.get("rocks", []):
			var at: Vector2 = rock.get("pos", Vector2.ZERO)
			if bool(rock.get("looted", false)) or int(rock.get("icon", -1)) < 0 or not bridge.can_walk(at):
				continue
			if str(bridge.query_at(at).get("title", "")) != "礁石":
				continue
			if not walk_to(at, "exposed coastal rock"):
				finish()
				return
			var total := item_total(bridge.snapshot())
			result = bridge.interact()
			record("collect exposed rock", result)
			harvested = item_total(bridge.snapshot()) > total
			result = bridge.interact()
			record("replace coastal rock", result)
			if harvested:
				break
	check(harvested, "Could not collect any real low tide reward")
	var chen := approach_npc("老陈")
	if not chen.is_empty():
		var count := item_total(bridge.snapshot())
		result = bridge.gift(int(chen.get("npc", -1)))
		record("gift 老陈", result)
		check(bool(result.get("ok", false)) and item_total(bridge.snapshot()) == count - 1, "Gift did not consume exactly one item")
		check(int(result.get("relation", 0)) > int(chen.get("relation", 0)), "Gift did not improve relation")
		bridge.close_interaction()
	var zhen := approach_npc("阿珍")
	if not zhen.is_empty():
		var money := int(bridge.snapshot().get("money", 0))
		result = bridge.sell(0)
		record("sell fresh catch to 阿珍", result)
		check(bool(result.get("ok", false)) and int(bridge.snapshot().get("money", 0)) > money, "Fresh-catch sale did not complete")
		bridge.close_interaction()
	bridge.select_hotbar(0)
	if not walk_to(place("shipping"), "shipping bin"):
		finish()
		return
	var total := item_total(bridge.snapshot())
	result = bridge.interact()
	record("ship selected stack", result)
	check(item_total(bridge.snapshot()) < total, "Shipping did not remove selected stack")
	if not enter("home", "home") or not walk_to(place("bed"), "bed for next day"):
		finish()
		return
	var day := int(bridge.snapshot().get("day", 0))
	result = bridge.sleep(0)
	record("sleep until dawn", result)
	check(bool(result.get("ok", false)) and int(bridge.snapshot().get("day", 0)) > day, "Sleep did not advance day")
	result = bridge.save_game()
	record("save", result)
	check(bool(result.get("ok", false)) and FileAccess.file_exists(save_path), "Save failed")
	before = fingerprint(bridge.snapshot())
	bridge.move(Vector2.RIGHT, 0.04)
	bridge.tick(0.04)
	check(before != fingerprint(bridge.snapshot()), "Test mutation did not change runtime state")
	result = bridge.load_game()
	record("restore", result)
	check(bool(result.get("ok", false)) and before == fingerprint(bridge.snapshot()), "Load did not restore exact saved state")
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string("broken test save")
	file.close()
	before = fingerprint(bridge.snapshot())
	result = bridge.load_game()
	record("reject corrupt save", result)
	check(not bool(result.get("ok", true)) and before == fingerprint(bridge.snapshot()), "Corrupt save changed runtime state")
	finish()

func finish() -> void:
	if not save_dir.is_empty():
		var log_file := FileAccess.open(save_dir.path_join("flow.log"), FileAccess.WRITE)
		if log_file != null:
			log_file.store_string("\n".join(action_log))
			log_file.close()
	print("BRIDGE_INTEGRATION steps=%d failures=%d save_dir=%s" % [steps, failures, save_dir])
	quit(1 if failures else 0)
