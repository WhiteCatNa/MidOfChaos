extends "test_museum_natural_main.gd"
## Public actions only; one bounded new-game attempt, writer and fresh OS reader.
var cast_count := 0
var day_casts := 0
var rock_count := 0
var events: Array = []

func finish() -> void:
	var snapshot: Dictionary = game.bridge.snapshot()
	if game._session_started and not game._quitting and not slot.is_empty(): game._command("save", {})
	print("LOST_BOOKS_FAILURE_CHECKPOINT saved=", FileAccess.file_exists(slot), " path=", slot)
	print("LOST_BOOKS_NATURAL_FAIL checks=", checks, " failures=", failures, " route_steps=", route_steps, " cast_count=", cast_count, " hp=", snapshot.hp, " stamina=", snapshot.stamina, " day=", snapshot.day, " minute=", snapshot.minute)
	await destroy_game()
	quit(1)

func snap_count() -> int:
	var slots:=0
	for bag: Dictionary in game.bridge.snapshot().inventory:
		if bag.count>0: slots+=1
	return slots

func safe_to_spend(cost: float) -> bool:
	var snapshot: Dictionary = game.bridge.snapshot()
	return float(snapshot.hp) > 30.0 and float(snapshot.stamina) - cost >= 20.0

func cast_until_artifact() -> bool:
	var start: Dictionary = game.bridge.snapshot()
	var start_day := int(start.day)
	var wait_steps := 0
	var query: Dictionary = game.bridge.query_at(start.player)
	if not check(query.get("pos", Vector2(-999,-999)) == preload("fishing_route.gd").standing(game.bridge), "actual fish target before waiting"): return false
	while float(game.bridge.snapshot().minute) < 370.0 and wait_steps < 200:
		game._physics_process(0.05)
		wait_steps += 1
	var after_wait: Dictionary = game.bridge.snapshot()
	query = game.bridge.query_at(after_wait.player)
	print("BOOK_ROUTE_WAIT day=", start_day, " start=", start.minute, " end=", after_wait.minute, " steps=", wait_steps, " query=", JSON.stringify(query))
	if not check(int(after_wait.day) == start_day and float(after_wait.minute) >= 370.0 and query.get("pos", Vector2(-999,-999)) == preload("fishing_route.gd").standing(game.bridge), "same-day actual fish target after normal waiting"): return false
	for attempt in range(8 - day_casts):
		if owned_artifact() >= 0: return true
		if cast_count >= 56 or not safe_to_spend(8.0): return false
		await tap(KEY_E)
		if not game._fish_active:
			print("BOOK_ROUTE_CAST_REJECT query=", JSON.stringify(game.bridge.query_at(game.bridge.snapshot().player)), " fish_state=", JSON.stringify(game.bridge.fishing_data()), " notice=", game.ui._notice_text.text)
			check(false, "normal cast starts")
			return false
		cast_count += 1; day_casts += 1
		var fish: Dictionary = game.bridge.fishing_data()
		var token: int = fish.session_id
		for step in range(4000):
			if not fish.active: break
			var gap: float = float(fish.fish_center) - float(fish.bar_center)
			game.ui.command.emit("fishing_hold", {"session_id":token, "axis":0 if absf(gap) < 0.02 else (1 if gap > 0 else -1)})
			game._physics_process(1.0 / 60.0)
			cast_steps += 1
			fish = game.bridge.fishing_data()
		if fish.code != "caught":
			print("BOOK_CAST_MISSED ",cast_count," reason=",fish.code," ",fish.message," occupied=",snap_count())
		if not check(not fish.active and fish.code == "caught", "actual cast caught"): return false
		print("BOOK_ROUTE_CAST total=", cast_count, " day=", game.bridge.snapshot().day, " artifact=", owned_artifact(), " stamina=", game.bridge.snapshot().stamina)
		await tap(KEY_ESCAPE)
		if owned_artifact() < 0:
			for i in range(6): game._physics_process(0.05)
	return owned_artifact() >= 0

func donate_selected(id: int, source: String) -> bool:
	var list: ItemList = game.ui._museum_list
	for index in range(list.item_count):
		if int(list.get_item_metadata(index)) != id: continue
		game.ui._select_museum_item(index)
		var selected: Dictionary = game.ui._museum_data.get("selected", {})
		if not check(selected.get("can_donate", false), "actual item is eligible"): return false
		var before_count: int = game.bridge.snapshot().museum.total_count
		var previous := item_count(id)
		game.ui._museum_donate.pressed.emit()
		var snapshot: Dictionary = game.bridge.snapshot()
		if not check(int(snapshot.museum.total_count) == before_count + 1 and item_count(id) == previous - 1, "actual donation consumes one item"): return false
		events.append({"source":source, "id":id, "slot":selected.get("consume_slot", -1), "quality":selected.get("consume_quality", -1), "count":snapshot.museum.total_count, "day":snapshot.day, "minute":snapshot.minute})
		print("BOOK_ROUTE_DONATION ",JSON.stringify(events.back()))
		return true
	return check(false, "actual item absent from current cabinet")

func donate_artifact(id: int) -> bool:
	if not await approach(place("museum")): return false
	await tap(KEY_E)
	if not check(game.state.scene_key == "museum", "enter museum"): return false
	if not await approach(place("museum_artifact")): return false
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "museum", "open artifact case"): return false
	return donate_selected(id, "fish")

func leave_museum() -> bool:
	await tap(KEY_ESCAPE)
	if not await approach(Vector2(80,88)): return false
	await tap(KEY_E)
	return check(game.state.scene_key == "overworld", "exit museum")

# Clear the day's fish through the real shipping book. Museum items,
# crops, tools and consumables stay in the basket. Never drop any stack.
func stow_fish() -> bool:
	var landed := 0
	for row: Dictionary in game.bridge.snapshot().inventory:
		if int(row.id)>=473 and int(row.id)<=517: landed += int(row.count)
	if landed==0: return true
	if not await approach(place("shipping")): return false
	await tap(KEY_B)
	if not check(game.ui.modal_kind()=="shipping_book","open shipping book before sleep"): return false
	var page: Variant=game.ui._shipping_book
	var before: int=game.bridge.snapshot().shipping_count
	for slot: int in range(page.sides[0].size()-1,-1,-1):
		var row: Dictionary=game.bridge.snapshot().inventory[slot]
		if int(row.id)<473 or int(row.id)>517: continue
		page.select_cell(0,slot)
		page.take_all()
		if not check(not page.submit.disabled,"can ship landed fish"): return false
		page.submit.pressed.emit()
		await process_frame
	await tap(KEY_ESCAPE)
	return check(game.bridge.snapshot().shipping_count==before+landed,"only landed fish were sent")

func sleep_at_home() -> bool:
	if not await stow_fish(): return false
	if not await rest_until_morning(): return false
	day_casts = 0
	return true

func book(data: Dictionary) -> Dictionary:
	for page: Dictionary in data.get("pages", []):
		if page.get("content_key", "") == "lost_book:0": return page
	return {}

func run() -> void:
	create_timer(180).timeout.connect(func() -> void: printerr("LOST_BOOKS_NATURAL_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_LOST_BOOKS_NATURAL_DIR")
	var phase := OS.get_environment("MOC_LOST_BOOKS_NATURAL_PHASE")
	if not directory.is_absolute_path() or phase not in ["writer", "reader"]:
		printerr("LOST_BOOKS_NATURAL_FAIL missing isolated directory or phase"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt"); settings = directory.path_join("audio.cfg")
	await create_game(settings)
	started_usec = Time.get_ticks_usec()
	if phase == "reader":
		var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("expected.json")))
		if not check(expected is Dictionary, "writer evidence exists"): await finish(); return
		game._progress_choice("continue")
		var actual: Dictionary = game.bridge.snapshot()
		var page := book(game.bridge.journal_data())
		check(game._session_started and int(actual.museum.total_count) == 5, "fresh OS process restores five donations")
		check(JSON.stringify(actual.inventory) == str(expected.inventory_json), "fresh OS process restores exact inventory")
		check(page.get("unlocked", false) and str(page.get("body", "")) == str(expected.body), "fresh OS process restores book body")
		game._command("journal", {})
		var pages: Array = game.ui._book.get("pages", [])
		var index := -1
		for i in range(pages.size()):
			if pages[i].get("content_key", "") == "lost_book:0": index = i; break
		if check(index >= 0, "first book visible in ordinary journal"):
			game.ui._select_book_page(index)
			check(game.ui._book_selected_key == "lost_book:0", "restored page can be read")
		await destroy_game()
		print("LOST_BOOKS_NATURAL_READER checks=", checks, " failures=", failures, " scope=normal_new_game_fresh_os")
		quit(1 if failures else 0)
		return
	if not check(int(game.bridge.snapshot().seed) == 20261106, "normal new game seed"): await finish(); return
	if not await walk(preload("fishing_route.gd").standing(game.bridge)): await finish(); return
	if not await cast_until_artifact(): check(false, "first normal artifact not obtained within daily budget"); await finish(); return
	if not await donate_artifact(owned_artifact()): await finish(); return
	if not await leave_museum(): await finish(); return
	# Fishing and the mine share the daily stamina budget. A late
	# artifact can leave only four safe mining attempts.
	if game.bridge.snapshot().stamina<76.0:
		if not await sleep_at_home(): await finish(); return
	if not await approach(place("mine")): await finish(); return
	await tap(KEY_E)
	if not check(game.state.scene_key == "mine", "enter mine naturally"): await finish(); return
	for floor in range(1, 6):
		if item_count(GEODE) > 0: break
		var mine: Dictionary = game.bridge.snapshot().mine
		for rock: Dictionary in mine.get("rocks", []):
			if item_count(GEODE) > 0: break
			if rock_count >= 30 or not safe_to_spend(6.0): break
			if not await approach(rock.pos): await finish(); return
			await tap(KEY_E); rock_count += 1
			print("BOOK_ROUTE_ROCK floor=",mine.floor," pos=",rock.pos," count=",rock_count," geodes=",item_count(GEODE)," stamina=",game.bridge.snapshot().stamina)
		if item_count(GEODE) > 0 or rock_count >= 30 or not safe_to_spend(6.0): break
		if not await approach(game.bridge.snapshot().mine.ladder): await finish(); return
		await tap(KEY_E)
	if not check(item_count(GEODE) > 0, "natural mining obtains geode"): await finish(); return
	if not await approach(game.bridge.snapshot().mine.door): await finish(); return
	await tap(KEY_E)
	if not await approach(place("smith")): await finish(); return
	await tap(KEY_E)
	if not await approach(place("anvil")): await finish(); return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "geode" and not game.ui._geode_open.disabled, "open actual anvil"): await finish(); return
	var before: Dictionary = game.bridge.snapshot()
	game.ui._geode_open.pressed.emit()
	var after: Dictionary = game.bridge.snapshot()
	var mineral := -1
	for row: Dictionary in after.inventory:
		var id := int(row.get("id", -1)); var old := 0
		for prior: Dictionary in before.inventory:
			if int(prior.get("id", -1)) == id: old += int(prior.get("count", 0))
		if id >= 194 and id < 247 and int(row.get("count", 0)) > old: mineral = id; break
	if not check(mineral >= 0 and item_count(GEODE) == 0, "actual geode yields mineral"): await finish(); return
	await tap(KEY_ESCAPE)
	if not await approach(Vector2(80,88)): await finish(); return
	await tap(KEY_E)
	if not await approach(place("museum")): await finish(); return
	await tap(KEY_E)
	if not await approach(place("museum_mineral")): await finish(); return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "museum" and donate_selected(mineral, "geode"), "donate natural mineral"): await finish(); return
	if not await leave_museum(): await finish(); return
	while int(game.bridge.snapshot().museum.total_count) < 5:
		if int(game.bridge.snapshot().day) >= 7 or cast_count >= 56: check(false, "natural route budget exhausted"); await finish(); return
		if day_casts >= 8 or not safe_to_spend(8.0):
			if not await sleep_at_home(): await finish(); return
			if int(game.bridge.snapshot().day) >= 7: check(false, "seven-day limit reached"); await finish(); return
		if not await walk(preload("fishing_route.gd").standing(game.bridge)): await finish(); return
		var found := await cast_until_artifact()
		if not found:
			if failures > 0: await finish(); return
			continue
		if not await donate_artifact(owned_artifact()): await finish(); return
		if int(game.bridge.snapshot().museum.total_count) == 5: break
		if not await leave_museum(): await finish(); return
	if not check(game.ui._museum_read.visible and game.ui._museum_new_book_key == "lost_book:0", "fifth actual donation exposes first book"): await finish(); return
	var frozen := fingerprint()
	game.ui._museum_read.pressed.emit()
	var first := book(game.bridge.journal_data())
	if not check(game.ui.modal_kind() == "journal" and game.ui._book_selected_key == "lost_book:0" and first.get("unlocked", false) and not str(first.get("body", "")).is_empty(), "actual first book opens from donation"): await finish(); return
	check(fingerprint() == frozen and not game.bridge.museum_data(-1).get("ok", true), "reading is pure and closes cabinet")
	game.ui.close_modal()
	var state: Dictionary = game.bridge.snapshot()
	var f := FileAccess.open(directory.path_join("expected.json"), FileAccess.WRITE)
	if not check(f != null, "write isolated reader evidence"): await finish(); return
	f.store_string(JSON.stringify({"inventory_json":JSON.stringify(state.inventory), "body":first.body, "events":events})); f.close()
	game.request_exit()
	if not check(game.ui.progress_guard_kind() == "quit", "actual Main exit guard opens"): await finish(); return
	game._progress_choice("save_exit")
	if not check(game._quitting and FileAccess.file_exists(slot), "actual Main save-exit succeeds"): await finish(); return
	print("LOST_BOOKS_NATURAL_WRITER checks=", checks, " failures=", failures, " seed=20261106 route_steps=", route_steps, " cast_count=", cast_count, " cast_steps=", cast_steps, " rock_count=", rock_count, " hp=", state.hp, " stamina=", state.stamina, " day=", state.day, " minute=", state.minute, " wall_seconds=", float(Time.get_ticks_usec()-started_usec)/1000000.0, " scope=normal_new_game_headless")
