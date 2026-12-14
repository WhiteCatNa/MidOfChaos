extends SceneTree
## Actual GDExtension, headless. The 8192-animal save is an explicitly generated
## Core fixture; this does not claim Main, a window, or exported-package coverage.
var b: Object
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("PASTURE_BRIDGE_FAIL ", label)
func walk_to(goal: Vector2) -> bool:
	var route: Array = b.path_to(goal)
	if route.is_empty():
		check(false, "public route exists to " + str(goal))
		return false
	for point: Vector2 in route:
		var reached := false
		for step in range(400):
			if b.snapshot().player.distance_to(point) < 0.05:
				reached = true
				break
			b.move_towards(point, 0.025)
			b.tick(0.025)
		if not reached:
			check(false, "public movement reaches waypoint")
			return false
	b.move(Vector2.ZERO, 0.025)
	return true
func normal_public_loop() -> void:
	b.new_game(20261106)
	var door := Vector2.ZERO
	for place: Dictionary in b.snapshot().places:
		if place.key == "coop":
			door = place.pos
	if not walk_to(door):
		return
	var gate: Dictionary = b.husbandry_data()
	check(gate.can_release_animals, "exterior door offers release")
	if not gate.can_release_animals:
		return
	check(b.let_out_animals().ok, "public release both herds")
	var data: Dictionary = b.husbandry_data()
	check(data.total_animals == 10 and data.animals.size() == 10, "both complete starter herds visible outside")
	for animal: Dictionary in data.animals:
		check(animal.outside and animal.actual_scene == "overworld", "released animal really outdoors")
		var hit: Dictionary = b.query_at(animal.actual_pos)
		check(hit.index == animal.index and hit.animal_area == animal.area_id, "unambiguous outdoor target " + animal.name)
	if data.animals.is_empty():
		return
	var target: Dictionary = data.animals[0]
	check(b.can_walk(target.actual_pos), "outdoor target is walkable")
	if not walk_to(target.actual_pos):
		return
	var page: Dictionary = b.nearby_animal_targets(0, 64)
	check(page.ok and page.total > 0, "outdoor public movement reaches animal")
	var q: Dictionary = b.query_at(b.snapshot().player)
	check(q.index == target.index and q.animal_area == target.area_id, "outdoor Query resolves exact animal")
	check(b.interact().ok, "public interact cares for outdoor animal")
	if not walk_to(door):
		return
	check(b.bring_in_animals().ok, "public recall from exterior door")
	check(b.husbandry_data().total_animals == 0, "recalled adults no longer outside")
func run() -> void:
	var dir := OS.get_environment("MOC_PASTURE_TEST_DIR")
	if dir.is_empty() or not dir.is_absolute_path():
		printerr("MOC_PASTURE_TEST_DIR must be an isolated absolute directory")
		quit(2)
		return
	b = ClassDB.instantiate("TideGameBridge")
	if b == null:
		printerr("GDExtension not loaded")
		quit(2)
		return
	normal_public_loop()
	b.set_save_path(dir.path_join("8192.txt"))
	check(b.load_game().ok, "load Core-authored maximum herds")
	var data: Dictionary = b.husbandry_data()
	check(data.total_animals == 4096, "all coop animals present")
	check(data.animals.size() <= 14 and data.group_count == data.animals.size(), "bounded grouped DTO")
	var count := 0
	for row in data.animals:
		count += int(row.group_count)
	check(count == 4096, "groups contain every animal")
	var epoch: int = data.epoch
	var cursor := 0
	var seen: Dictionary = {}
	while cursor >= 0:
		var page: Dictionary = b.nearby_animal_targets(cursor, 64)
		check(page.ok and page.animals.size() <= 64, "bounded nearby page")
		for row in page.animals:
			check(row.area_id == 0 and not seen.has(row.index), "page contains unique coop reference")
			seen[row.index] = true
		cursor = int(page.next_offset)
	check(seen.has(4095) and seen.size() > 64, "all overlapping pages include last animal")
	check(not b.nearby_animal_targets(0, 65).ok and not b.nearby_animal_targets(-1, 1).ok, "invalid page rejected")
	check(b.animal_select(0, 4095, epoch).ok, "select exact final animal")
	data = b.husbandry_data()
	check(data.focused_area == 0 and data.focused_index == 4095, "focus retains exact reference")
	var bad := FileAccess.open(dir.path_join("bad.txt"), FileAccess.WRITE)
	bad.store_string("not a save\n")
	bad.close()
	b.set_save_path(dir.path_join("bad.txt"))
	check(not b.load_game().ok and b.husbandry_data().epoch == epoch, "failed load preserves epoch")
	check(b.animal_action(0, 4095, epoch, "care").ok, "act on selected exact animal")
	data = b.husbandry_data()
	check(data.focused_index == 4095 and data.animals.filter(func(x): return x.index == 4095)[0].fed, "care reaches selected animal")
	check(not b.animal_action(1, 4095, epoch, "care").ok, "other scene rejected")
	check(not b.animal_action(0, 4096, epoch, "care").ok, "invalid index rejected")
	check(not b.animal_action(0, 4095, epoch, "invented").ok, "invalid action rejected")
	b.set_save_path(dir.path_join("roundtrip.txt"))
	check(b.save_game().ok and b.load_game().ok, "large save succeeds and reloads")
	check(b.husbandry_data().epoch != epoch, "successful load changes epoch")
	check(not b.animal_select(0, 4095, epoch).ok and not b.animal_action(0, 4095, epoch, "care").ok, "stale references rejected")
	var current_epoch: int = b.husbandry_data().epoch
	b.new_game(9234)
	check(b.husbandry_data().epoch != current_epoch, "new game changes epoch")
	check(not b.animal_action(0, 4095, current_epoch, "care").ok, "new game rejects stale selection")
	b.set_save_path(dir.path_join("products.txt"))
	check(b.load_game().ok,"legal cow/goat product fixture")
	var products: Dictionary=b.husbandry_data()
	check(products.animals.size()==2,"both milk-producing species visible")
	for row: Dictionary in products.animals:
		check(str(row.product_name)=="鲜奶","cow/goat shared product label is neutral")
	var inventory_milk:=false
	for row: Dictionary in b.snapshot().inventory:
		if int(row.count)>0 and str(row.name)=="鲜奶":inventory_milk=true
	check(inventory_milk,"inventory shares the same milk display name")
	print("PASTURE_BRIDGE_RESULT checks=", checks, " failures=", failures)
	b = null
	quit(0 if failures == 0 else 1)
