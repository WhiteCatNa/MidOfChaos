extends "test_fishing_main.gd"
## Normal new-game route using actual Main, UI and matched Bridge. No fixtures
## or engine-state injection; item donation with owned specimens is separate.
var supported_icons := 0
var absent_icons := 0

func verify_icons() -> void:
	var rows: Array = game.ui._museum_data.get("entries", [])
	var list: ItemList = game.ui._museum_list
	for row: Dictionary in rows:
		var expected: Texture2D = game.world_view.icon(int(row.get("icon", -1)))
		var shown: Texture2D = null
		for i in range(list.item_count):
			if int(list.get_item_metadata(i)) == int(row.get("item_id", -1)):
				shown = list.get_item_icon(i)
				break
		if expected == null:
			absent_icons += 1
			check(shown == null, "entry without mapped art remains iconless")
		else:
			supported_icons += 1
			check(shown != null, "real Art icon provider reaches matching list entry")

func approach(target: Vector2) -> bool:
	var player: Vector2 = game.bridge.snapshot().player
	for radius: float in [0.0, 5.0, 10.0, 13.0, 16.0]:
		for offset: Vector2 in [Vector2.ZERO, Vector2(0,1), Vector2(1,0), Vector2(-1,0), Vector2(0,-1), Vector2(0.7,0.7), Vector2(-0.7,0.7)]:
			var point := target + offset * radius
			if not game.bridge.can_walk(point): continue
			var query: Dictionary = game.bridge.query_at(point)
			var focus: Variant = query.get("pos")
			if not focus is Vector2 or focus.distance_to(target) > 0.1: continue
			if player.distance_to(point) < 2.0:
				game._refresh()
				return true
			if game.bridge.path_to(point).is_empty(): continue
			if not await walk(point): return false
			return check(Vector2(game.bridge.query_at(game.bridge.snapshot().player).get("pos", Vector2(-999,-999))).distance_to(target) < 0.1, "arrival retains actual target")
	return check(false, "no walkable route to actual target " + str(target))

func verify_indoor_audio(scene: String) -> void:
	check(game.state.scene_key == scene and game._audio_last_context == {"music":"night", "ambience":""}, scene + " uses indoor audio")
	var starts: int = game._audio_director._channels.music.starts
	for i in range(5): game._refresh()
	check(int(game._audio_director._channels.music.starts) == starts, scene + " repeated refresh does not restart music")

func finish() -> void:
	await destroy_game()
	print("MUSEUM_CLIENT_MAIN checks=", checks, " failures=", failures, " scope=normal_route_headless")
	quit(1 if failures else 0)

func run() -> void:
	create_timer(120).timeout.connect(func() -> void: printerr("MUSEUM_CLIENT_MAIN_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_MUSEUM_MAIN_DIR")
	if not directory.is_absolute_path(): printerr("MUSEUM_CLIENT_MAIN_FAIL absolute directory required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	if not await approach(place("museum")): await finish(); return
	var serial: int = game._audio_door_serial
	await tap(KEY_E)
	if not check(game.state.scene_key == "museum" and game._audio_door_serial == serial + 1, "actual entrance opens Museum and plays door event"):
		await finish(); return
	verify_indoor_audio("museum")
	for entry: Array in [["museum_artifact", 0], ["museum_mineral", 1]]:
		if not await approach(place(entry[0])): await finish(); return
		var before := fingerprint()
		await tap(KEY_E)
		if not check(game.ui.modal_kind() == "museum" and game.ui._museum_data.get("cabinet", -1) == entry[1], "actual case opens matching cabinet"):
			await finish(); return
		verify_icons()
		check(fingerprint() == before, "opening case does not mutate world")
		if check(game.ui._museum_list.item_count > 0, "cabinet lists entries"):
			game.ui._select_museum_item(0)
			check(fingerprint() == before, "selecting a specimen does not donate")
			check(not game.ui._museum_data.get("selected", {}).is_empty(), "actual selection obtains authoritative preview")
		await tap(KEY_ESCAPE)
		check(not game.ui.is_modal_open() and not game.bridge.museum_data(-1).get("ok", true), "closing cabinet invalidates context")
	print("MUSEUM_CLIENT_ICONS mapped=", supported_icons, " unmapped=", absent_icons)
	if not await approach(Vector2(80,88)): await finish(); return
	serial = game._audio_door_serial
	await tap(KEY_E)
	if not check(game.state.scene_key == "overworld" and game._audio_door_serial == serial + 1, "actual door returns outdoors"): await finish(); return
	if not await approach(place("smith")): await finish(); return
	serial = game._audio_door_serial
	await tap(KEY_E)
	if not check(game.state.scene_key == "smith" and game._audio_door_serial == serial + 1, "actual entrance opens Smith"): await finish(); return
	verify_indoor_audio("smith")
	if not await approach(place("anvil")): await finish(); return
	var before := fingerprint()
	await tap(KEY_E)
	check(game.ui.modal_kind() == "geode" and fingerprint() == before, "opening anvil page has no world mutation")
	await tap(KEY_ESCAPE)
	check(not game.ui.is_modal_open() and fingerprint() == before, "canceling anvil page has no world mutation")
	if not await approach(Vector2(80,88)): await finish(); return
	serial = game._audio_door_serial
	await tap(KEY_E)
	check(game.state.scene_key == "overworld" and game._audio_door_serial == serial + 1, "actual Smith door returns outdoors")
	await finish()
