extends "test_museum_client_main.gd"
## Bounded actual Main route, fresh seed 20261106. No item/clock/floor mutation.
## Artifact range 141..193 and Geode ID 46 come from the fixed Core ItemId.
const ARTIFACT_FIRST := 141
const ARTIFACT_LAST := 193
const GEODE := 46
var route_steps := 0
var cast_steps := 0
var started_usec := 0

func item_count(id: int) -> int:
	var total := 0
	for item: Dictionary in game.bridge.snapshot().inventory:
		if int(item.get("id", -1)) == id: total += int(item.get("count", 0))
	return total

func owned_artifact() -> int:
	for row: Dictionary in game.bridge.snapshot().inventory:
		var id := int(row.get("id", -1))
		if id >= ARTIFACT_FIRST and id <= ARTIFACT_LAST and int(row.get("count", 0)) > 0: return id
	return -1

func walk(goal: Vector2) -> bool:
	var route: Array = game.bridge.path_to(goal)
	if not check(not route.is_empty(), "natural route to " + str(goal)): return false
	for waypoint: Vector2 in route:
		var arrived := false
		for i in range(400):
			if route_steps >= 16000: return check(false, "natural route step limit")
			var snapshot: Dictionary = game.bridge.snapshot()
			if float(snapshot.hp) <= 20.0: return check(false, "natural route stopped at low health")
			var used: float = game.bridge.move_towards(waypoint, 0.025)
			game.bridge.tick(0.025)
			route_steps += 1
			if used < 0.025 - 0.000001:
				arrived = true
				break
		if not check(arrived, "natural waypoint reached " + str(waypoint)): return false
	var state: Dictionary = game.bridge.snapshot()
	print("NATURAL_WALK goal=", goal, " pos=", state.player, " steps=", route_steps, " hp=", state.hp, " stamina=", state.stamina, " day=", state.day, " minute=", state.minute)
	game._refresh()
	return check(Vector2(state.player).distance_to(goal) < 2.0, "natural destination reached")

func finish() -> void:
	var state: Dictionary = game.bridge.snapshot()
	print("MUSEUM_NATURAL_MAIN checks=", checks, " failures=", failures, " seed=20261106 route_steps=", route_steps, " cast_steps=", cast_steps, " hp=", state.hp, " stamina=", state.stamina, " day=", state.day, " minute=", state.minute, " wall_seconds=", float(Time.get_ticks_usec() - started_usec) / 1000000.0, " scope=normal_new_game_headless")
	await destroy_game()
	quit(1 if failures else 0)

func donate_owned(id: int) -> bool:
	var list: ItemList = game.ui._museum_list
	for i in range(list.item_count):
		if int(list.get_item_metadata(i)) != id: continue
		game.ui._select_museum_item(i)
		if not check(game.ui._museum_data.get("selected", {}).get("can_donate", false), "owned specimen has authoritative donation preview"): return false
		var before: Dictionary = game.bridge.snapshot()
		game.ui._museum_donate.pressed.emit()
		var after: Dictionary = game.bridge.snapshot()
		var count_before: int = int(before.museum.total_count)
		return check(int(after.museum.total_count) == count_before + 1 and item_count(id) == 0, "actual donation consumes one and increments total")
	return check(false, "owned specimen absent from correct cabinet")

func rest_until_morning() -> bool:
	if not await approach(place("home")): return false
	await tap(KEY_E)
	if not check(game.state.scene_key == "home", "enter home to sleep"): return false
	if not await approach(place("bed")): return false
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "sleep" and not game.ui._sleep_buttons[0].disabled, "actual bed offers morning sleep"): return false
	var day_before: int = game.bridge.snapshot().day
	game.ui._sleep_buttons[0].pressed.emit()
	if not check(int(game.bridge.snapshot().day) > day_before, "actual sleep advances to next day"): return false
	if not await approach(Vector2(80,88)): return false
	await tap(KEY_E)
	return check(game.state.scene_key == "overworld", "leave home after sleep")

func run() -> void:
	create_timer(180).timeout.connect(func() -> void: printerr("MUSEUM_NATURAL_MAIN_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_MUSEUM_NATURAL_MAIN_DIR")
	if not directory.is_absolute_path(): printerr("MUSEUM_NATURAL_MAIN_FAIL absolute directory required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	started_usec = Time.get_ticks_usec()
	if not check(int(game.bridge.snapshot().seed) == 20261106, "actual new game seed"): await finish(); return
	if not await walk(preload("fishing_route.gd").standing(game.bridge)): await finish(); return
	# Match the separately recorded public-Bridge route by waiting normally.
	for i in range(100):
		if float(game.bridge.snapshot().minute) >= 370.0: break
		game._physics_process(0.05)
	if not check(int(game.bridge.snapshot().minute) == 370, "normal waiting reaches observed fishing time"): await finish(); return
	for attempt in range(8):
		if owned_artifact() >= 0: break
		if float(game.bridge.snapshot().stamina) < 16.0: break
		await tap(KEY_E)
		if not check(game._fish_active, "natural cast starts " + str(attempt + 1)): await finish(); return
		var fish: Dictionary = game.bridge.fishing_data()
		var token: int = fish.session_id
		for step in range(4000):
			if not fish.active: break
			var gap: float = float(fish.fish_center) - float(fish.bar_center)
			game.ui.command.emit("fishing_hold", {"session_id":token, "axis":0 if absf(gap) < 0.02 else (1 if gap > 0 else -1)})
			game._physics_process(1.0 / 60.0)
			cast_steps += 1
			fish = game.bridge.fishing_data()
		print("NATURAL_CAST attempt=", attempt + 1, " code=", fish.code, " artifact_id=", owned_artifact(), " stamina=", game.bridge.snapshot().stamina, " cast_steps=", cast_steps)
		if not check(not fish.active and fish.code == "caught", "actual natural catch"): await finish(); return
		await tap(KEY_ESCAPE)
		if owned_artifact() < 0:
			for i in range(6): game._physics_process(0.05)
	var artifact_id := owned_artifact()
	if not check(artifact_id >= 0, "bounded natural fishing obtains an artifact"): await finish(); return
	if not await approach(place("museum")): await finish(); return
	await tap(KEY_E)
	if not check(game.state.scene_key == "museum", "natural Museum entry"): await finish(); return
	if not await approach(place("museum_artifact")): await finish(); return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "museum" and donate_owned(artifact_id), "natural artifact donation"): await finish(); return
	await tap(KEY_ESCAPE)
	game._command("save", {})
	if not check(FileAccess.file_exists(slot), "normal Main saves donated collection"): await finish(); return
	game._command("load", {})
	if not check(game.state.scene_key == "museum" and int(game.state.museum.artifact_count) == 1 and not game.bridge.museum_data(-1).get("ok", true), "normal Main reload keeps donation and closes old cabinet context"): await finish(); return
	if not await approach(Vector2(80,88)): await finish(); return
	await tap(KEY_E)
	# Fishing and the mine share the daily stamina budget. A late
	# artifact can leave only four safe mining attempts.
	if game.bridge.snapshot().stamina<76.0:
		if not await rest_until_morning(): await finish(); return
	if not await approach(place("mine")): await finish(); return
	await tap(KEY_E)
	if not check(game.state.scene_key == "mine", "natural Mine entry"): await finish(); return
	for floor in range(1, 6):
		if item_count(GEODE) > 0: break
		var mine: Dictionary = game.bridge.snapshot().mine
		for rock: Dictionary in mine.get("rocks", []):
			if item_count(GEODE) > 0: break
			if float(game.bridge.snapshot().stamina) < 10.0: break
			if not await approach(rock.pos): await finish(); return
			await tap(KEY_E)
			print("NATURAL_ROCK floor=", mine.floor, " pos=", rock.pos, " geodes=", item_count(GEODE), " stamina=", game.bridge.snapshot().stamina, " hp=", game.bridge.snapshot().hp)
		if item_count(GEODE) > 0 or float(game.bridge.snapshot().stamina) < 10.0: break
		if not await approach(game.bridge.snapshot().mine.ladder): await finish(); return
		await tap(KEY_E)
	if not check(item_count(GEODE) > 0, "bounded normal mining obtains geode"): await finish(); return
	if not await approach(game.bridge.snapshot().mine.door): await finish(); return
	await tap(KEY_E)
	if not await approach(place("smith")): await finish(); return
	await tap(KEY_E)
	if not check(game.state.scene_key == "smith", "natural Smith entry"): await finish(); return
	if not await approach(place("anvil")): await finish(); return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "geode" and not game.ui._geode_open.disabled, "actual geode page permits open"): await finish(); return
	var before: Dictionary = game.bridge.snapshot()
	game.ui._geode_open.pressed.emit()
	var after: Dictionary = game.bridge.snapshot()
	check(item_count(GEODE) == 0, "actual open consumes a geode")
	var received := -1
	for row: Dictionary in after.inventory:
		var id := int(row.get("id", -1)); var quantity := int(row.get("count", 0)); var old := 0
		for prior: Dictionary in before.inventory:
			if int(prior.get("id", -1)) == id: old += int(prior.get("count", 0))
		if id != GEODE and quantity > old: received = id; break
	print("NATURAL_GEODE item_id=", received, " hp=", after.hp, " stamina=", after.stamina)
	if not check(received >= 0, "actual opened geode returns item"): await finish(); return
	await tap(KEY_ESCAPE)
	if not await approach(Vector2(80,88)): await finish(); return
	await tap(KEY_E)
	if not await approach(place("museum")): await finish(); return
	await tap(KEY_E)
	if not await approach(place("museum_mineral")): await finish(); return
	await tap(KEY_E)
	check(game.ui.modal_kind() == "museum" and donate_owned(received), "normal opened mineral donated")
	await finish()
