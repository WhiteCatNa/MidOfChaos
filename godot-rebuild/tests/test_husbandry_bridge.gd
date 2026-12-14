extends SceneTree
## Independent real-GDExtension regression. Normal loop uses public movement and
## actions only. Explicit Core-authored save fixtures run AFTER that loop.
## Headless Bridge coverage only; this does not exercise Main/UI/window/PCK.
const NAMES := ["白鸡", "鸭", "牛", "山羊", "棕鸡", "虚空鸡", "兔", "绵羊", "猪", "恐龙"]
var bridge: Object
var counts := {"normal": 0, "fixtures": 0}
var errors: Array[String] = []
var section := "normal"
var steps := 0
var output_dir := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	counts[section] += 1
	if not ok:
		errors.append(section + ": " + label)
		printerr("HUSBANDRY_BRIDGE_FAIL ", section, " ", label)
		if bridge != null:
			var s: Dictionary = bridge.snapshot()
			printerr("  scene=", s.scene_key, " pos=", s.player, " prompt=", s.prompt)
	return ok

# The selection epoch is a transient handle. Check it independently and
# compare all persistent fields without editing the Bridge's shared cache.
func saved_herd() -> Dictionary:
	var result: Dictionary = bridge.husbandry_data().duplicate(true)
	var generation: int = result.epoch
	for animal: Dictionary in result.animals:
		check(animal.epoch == generation, "every animal has a fresh selection handle")
		animal.erase("epoch")
	result.erase("epoch")
	return result

func state(for_save := false) -> String:
	# Toasts are allowed feedback on rejected Core actions; gameplay must remain.
	var s: Dictionary = bridge.snapshot()
	var result := {}
	for key in ["day", "minute", "money", "stamina", "hp", "scene_key", "player", "hotbar", "inventory", "shipping_count", "husbandry"]:
		result[key] = s[key]
	if for_save: result.husbandry = saved_herd()
	return JSON.stringify(result)

func reject(method: String, arguments: Array, label: String) -> void:
	var before := state()
	var result: Dictionary = bridge.callv(method, arguments)
	check(result.get("ok") == false, label + " rejects")
	check(before == state(), label + " preserves gameplay")

func readonly_queries() -> void:
	var before := JSON.stringify(bridge.snapshot())
	for i in range(5):
		var data: Dictionary = bridge.husbandry_data()
		check(data == bridge.snapshot().husbandry, "direct and snapshot husbandry agree")
		for row in data.animals:
			bridge.query_at(row.pos)
		for row in data.facilities:
			bridge.query_at(row.pos)
	check(before == JSON.stringify(bridge.snapshot()), "repeated queries do not mutate world")

func place(key: String) -> Vector2:
	for row in bridge.snapshot().places:
		if row.key == key:
			return row.pos
	check(false, "missing place " + key)
	return Vector2(-1, -1)

func walk(goal: Vector2, label: String) -> bool:
	var scene: String = bridge.snapshot().scene_key
	var route: Array = bridge.path_to(goal)
	if not check(not route.is_empty(), label + " has route"):
		return false
	for target in route:
		var reached := false
		for i in range(400):
			var before: Vector2 = bridge.snapshot().player
			if before.distance_to(target) <= 0.05:
				reached = true
				break
			bridge.move_towards(target, 0.025)
			bridge.tick(0.025)
			steps += 1
			var after: Dictionary = bridge.snapshot()
			if not check(after.scene_key == scene and bridge.can_walk(after.player), label + " legal step"):
				return false
			if before.distance_to(after.player) < 0.00001:
				check(false, label + " movement stuck at " + str(before))
				return false
		if not check(reached, label + " reaches route waypoint"):
			return false
	bridge.move(Vector2.ZERO, 0.025)
	return check(bridge.snapshot().player.distance_to(goal) <= 0.1, label + " reaches actual target")

func enter(key: String) -> bool:
	if not walk(place(key), "enter " + key):
		return false
	var result: Dictionary = bridge.interact()
	return check(result.ok and bridge.snapshot().scene_key == key, "enters " + key)

func leave() -> bool:
	if not walk(Vector2(80, 88), "interior door"):
		return false
	var result: Dictionary = bridge.interact()
	return check(result.ok and bridge.snapshot().scene_key == "overworld", "leaves room")

func animal(kind: int) -> Dictionary:
	for row in bridge.husbandry_data().animals:
		if row.kind == kind:
			return row
	check(false, "missing species " + str(kind))
	return {}

func item_count(id: int) -> int:
	var total := 0
	for slot in bridge.snapshot().inventory:
		if slot.id == id:
			total += slot.count
	return total

func collect(kind: int, pet_first: bool) -> Dictionary:
	var a := animal(kind)
	if a.is_empty() or not walk(a.pos, "animal " + str(kind)):
		return {}
	var original_count := item_count(a.product_id)
	var mood: int = a.mood
	if pet_first:
		check(bridge.pet_animal(a.index).ok, "pet succeeds")
		check(animal(kind).mood == mini(100, mood + 12), "pet grants one mood bonus")
		reject("pet_animal", [a.index], "duplicate pet")
	var result: Dictionary = bridge.interact()
	check(result.ok and result.kind == "husbandry_action" and result.action == "collect", "collect result is actual action")
	var after := animal(kind)
	check(not after.produce_ready and after.fed and after.petted, "collection updates actual animal flags")
	check(after.mood == mini(100, mood + (12 if pet_first else 8)), "mixed pet and harvest grants one mood bonus")
	check(item_count(a.product_id) == original_count + 1, "one actual product added")
	reject("interact", [], "duplicate collect/care")
	reject("pet_animal", [a.index], "pet after collection")
	return after

func verify_area(area: String) -> void:
	var d: Dictionary = bridge.husbandry_data()
	check(d.available and d.area == area and d.animals.size() == 5, area + " actual herd exposed")
	check(bridge.snapshot().npcs.is_empty(), area + " has no phantom overworld NPCs")
	for a in d.animals:
		check(a.area == area and a.index >= 0 and a.index < d.animals.size(), "animal identity")
		check(a.kind >= 0 and a.kind < NAMES.size() and a.name == NAMES[a.kind], "independent species name")
		check(bridge.query_at(a.pos).title == a.name, "query and snapshot name agree")
		check(not a.product_name.is_empty() and a.product_id > 0, "actual product projection")
	readonly_queries()
	for index in [-1, 4294967296, 9223372036854775807]:
		reject("pet_animal", [index], "invalid index " + str(index))

func roundtrip(label: String) -> void:
	var before := state(true)
	var epoch: int = bridge.husbandry_data().epoch
	check(bridge.save_game().ok, label + " saves")
	check(walk(Vector2(24, 32), label + " move away"), label + " can move after save")
	check(bridge.load_game().ok, label + " loads supported room")
	check(bridge.husbandry_data().epoch != epoch, label + " invalidates old selections")
	check(state(true) == before, label + " exact gameplay roundtrip")

func normal_loop() -> void:
	bridge.new_game(20261106)
	bridge.set_save_path(output_dir.path_join("normal-slot.txt"))
	print("HUSBANDRY_SECTION normal_public_movement_no_injection")
	check(not bridge.husbandry_data().available and bridge.husbandry_data().animals.is_empty(), "outside data empty")
	readonly_queries()
	reject("pet_animal", [0], "outside pet")
	reject("let_out_animals", [], "outside pasture")
	if not enter("coop"):
		return
	verify_area("coop")
	reject("pet_animal", [animal(0).index], "remote pet from spawn")
	var first := collect(0, true)
	if first.is_empty():
		return
	roundtrip("coop")
	var egg_id: int = first.product_id
	# Care for the cow BEFORE the night; uncared animals should not produce.
	if not leave() or not enter("barn"):
		return
	verify_area("barn")
	var cow := collect(2, false)
	if cow.is_empty():
		return
	roundtrip("barn before sleep")
	if not leave() or not walk(place("shipping"), "shipping bin"):
		return
	var value := 0
	var money: int = bridge.snapshot().money
	var shipped: int = bridge.snapshot().shipping_count
	for id in [egg_id, cow.product_id]:
		var found := false
		for i in range(bridge.snapshot().inventory.size()):
			var slot: Dictionary = bridge.snapshot().inventory[i]
			if slot.id == id and slot.count > 0:
				value += slot.value * slot.count
				check(bridge.swap_slot(i).ok, "select actual product stack")
				found = true
				break
		check(found, "collected product exists")
		check(bridge.interact().ok, "ship at actual bin")
		check(item_count(id) == 0, "product enters bin once")
	check(bridge.snapshot().shipping_count == shipped + 2, "egg and milk enter bin")
	check(bridge.snapshot().money == money, "shipping does not pay early")
	if not enter("home") or not walk(place("bed"), "real home bed"):
		return
	check(bridge.interact().kind == "sleep", "actual bed interaction")
	var day: int = bridge.snapshot().day
	check(bridge.sleep(0).ok, "sleep through public bridge")
	check(bridge.snapshot().day == day + 1, "real next day")
	check(bridge.snapshot().money == money + value and bridge.snapshot().shipping_count == 0, "quality-aware shipping settles once")
	if not leave() or not enter("coop"):
		return
	check(animal(0).produce_ready and not animal(0).petted, "cared chicken produces next day and resets care")
	collect(0, false)
	if not leave() or not enter("barn"):
		return
	verify_area("barn")
	collect(2, false)
	roundtrip("barn")
	check(bridge.snapshot().money == money + value, "walking/collect/load never settle shipping twice")
	print("HUSBANDRY_NORMAL_COMPLETE day=", bridge.snapshot().day)

func load_fixture(name: String) -> bool:
	var path := output_dir.path_join("fixtures").path_join(name + ".txt")
	if not check(FileAccess.file_exists(path), "explicit fixture exists " + name):
		return false
	bridge.set_save_path(path)
	return check(bridge.load_game().ok, "load explicit fixture " + name)

func fixture_cases() -> void:
	section = "fixtures"
	print("HUSBANDRY_SECTION explicit_legal_core_save_fixtures_not_normal_play")
	if load_fixture("full-bag"):
		check(animal(0).produce_ready, "full bag fixture has product")
		reject("interact", [], "full bag collection")
		check(animal(0).produce_ready and not animal(0).fed and not animal(0).petted, "full bag retains product and care")
	if load_fixture("one-space"):
		collect(0, false)
	if load_fixture("incubate"):
		var d: Dictionary = bridge.husbandry_data()
		check(d.facilities.size() == 2, "two actual facilities exposed")
		for facility in d.facilities:
			check(facility.center_is_target and bridge.query_at(facility.pos).kind == facility.kind, "facility center actual Query")
		check(d.facilities[0].nearby, "incubator is current Query")
		check(bridge.query_at(bridge.snapshot().player).kind == d.facilities[0].kind, "actual incubator target")
		var count: int = d.animals.size()
		var result: Dictionary = bridge.interact()
		check(result.ok and result.action == "incubate", "one egg starts incubation")
		check(bridge.husbandry_data().animals.size() == count + 1, "one incubating animal appended")
		var a: Dictionary = bridge.husbandry_data().animals[-1]
		check(a.incubating and a.incubate_days == 2, "actual incubation fields")
		reject("interact", [], "empty incubator input")
		readonly_queries()
	if load_fixture("capacity"):
		check(bridge.husbandry_data().animals.size() == 8, "capacity fixture has eight animals")
		reject("interact", [], "incubator capacity")
	if load_fixture("wrong-input"):
		reject("interact", [], "milk cannot incubate")
	if load_fixture("feeder"):
		check(not bridge.husbandry_data().auto_feed, "feeder initially disabled")
		var result: Dictionary = bridge.interact()
		check(result.ok and result.action == "auto_feed" and bridge.husbandry_data().auto_feed, "auto feeder toggles actual Core flag")
		reject("interact", [], "duplicate feeder install")
		readonly_queries()
	if load_fixture("pasture"):
		check(walk(Vector2(24, 32), "pasture remote"), "walk away from door")
		reject("let_out_animals", [], "remote pasture")
		check(walk(Vector2(80, 88), "pasture door"), "walk to pasture door")
		var result: Dictionary = bridge.let_out_animals()
		check(result.ok and result.action == "pasture", "pasture at actual door")
		check(bridge.husbandry_data().animals.is_empty(), "no released adults left behind indoors")
		if leave():
			var outside: Array = bridge.husbandry_data().animals
			check(not outside.is_empty(), "release fixture has outdoor adults")
			for a: Dictionary in outside:
				check(a.outside and a.actual_scene == "overworld", "clear weather animals go outside")
	if load_fixture("rain"):
		bridge.let_out_animals()
		for a in bridge.husbandry_data().animals:
			check(not a.outside, "rain keeps animals inside")

func run() -> void:
	output_dir = OS.get_environment("MOC_HUSBANDRY_TEST_DIR")
	if output_dir.is_empty() or not output_dir.is_absolute_path():
		printerr("Set MOC_HUSBANDRY_TEST_DIR to an isolated absolute test directory")
		quit(2)
		return
	bridge = ClassDB.instantiate("TideGameBridge")
	if not check(bridge != null, "actual GDExtension loads"):
		quit(2)
		return
	normal_loop()
	fixture_cases()
	var result := {"scope": "real GDExtension headless; no UI/window/PCK", "checks": counts, "failures": errors.size(), "errors": errors, "movement_steps": steps}
	var report := FileAccess.open(output_dir.path_join("bridge-result.json"), FileAccess.WRITE)
	if report == null:
		printerr("Cannot write isolated report")
		quit(2)
		return
	report.store_string(JSON.stringify(result, "  ") + "\n")
	report.close()
	print("HUSBANDRY_BRIDGE_RESULT ", JSON.stringify(result))
	bridge = null # RefCounted: release reference; Object.free would abort script.
	quit(0 if errors.is_empty() else 1)
