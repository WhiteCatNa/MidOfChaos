extends SceneTree
## Track 5B regression suite verifying deterministic Godot/UI/WorldView/Main/Bridge audit fixes.
## Headless-safe, isolated temp storage, deterministic cleanup with audio drain.

const CoastalMapScript = preload("res://CoastalMapView.gd")

var checks := 0
var failures := 0
var directory := ""
var game: Node2D = null

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("TRACK5B_FAIL: ", label)
	return ok

func make_key(code: int, pressed: bool = true, shift: bool = false, meta: bool = false, ctrl: bool = false, alt: bool = false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	ev.shift_pressed = shift
	ev.meta_pressed = meta
	ev.ctrl_pressed = ctrl
	ev.alt_pressed = alt
	return ev

func destroy_game() -> void:
	if is_instance_valid(game):
		var director: Node = game._audio_director
		if game.get_parent() != null:
			game.get_parent().remove_child(game)
		if is_instance_valid(director):
			check(director._closed, "Main exit_tree closes audio director cleanly")
		game.free()
		game = null
		var deadline := Time.get_ticks_usec() + 400_000
		while Time.get_ticks_usec() < deadline:
			await process_frame

func run() -> void:
	create_timer(60).timeout.connect(func() -> void:
		printerr("TRACK5B_FAIL: timeout")
		quit(3))
	directory = OS.get_environment("MOC_TRACK5B_DIR")
	if directory.is_empty():
		directory = OS.get_cache_dir().path_join("moc-track5b-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(directory)

	var scene: PackedScene = load("res://Main.tscn")
	game = scene.instantiate()
	game.save_path_override = directory.path_join("slot.txt")
	game.audio_settings_path_override = directory.path_join("audio.cfg")
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame

	# 1. InteractKind hold-interact boundaries (src/World.hpp exact enum IDs)
	var kinds: Array = game.HOLD_INTERACT_KINDS
	for expected_in: int in [2, 3, 4, 5, 10, 11, 14, 16, 32, 34, 54, 55, 56, 57, 58, 59, 71, 73, 75]:
		check(expected_in in kinds, "HOLD_INTERACT_KINDS includes repeatable InteractKind %d" % expected_in)
	# test_orchard_bowl exercises the real held key. Fruit trees have a
	# single follow-up for ready sap. Repeating would rehang a fresh bowl.
	check(game.INTERACT_KIND_FRUIT_TREE == 41, "FruitTree has its native interaction ID")
	check(game.INTERACT_KIND_FRUIT_TREE not in kinds, "FruitTree cannot repeat indefinitely")
	for expected_out: int in [0, 1, 6, 7, 8, 60, 72, 74]:
		check(expected_out not in kinds, "HOLD_INTERACT_KINDS excludes modal/teleport InteractKind %d" % expected_out)

	# 2. Overnight rain / indoor farm diff suppression in Main._process_state_feedback
	var snap: Dictionary = game.bridge.snapshot()
	check(game._snapshot_farm_map(snap, "home").is_empty(), "_snapshot_farm_map returns empty in home scene")
	check(game._snapshot_farm_map(snap, "mine").is_empty(), "_snapshot_farm_map returns empty in mine scene")
	check(not game._snapshot_farm_map(snap, "overworld").is_empty(), "_snapshot_farm_map reads outdoor farm in overworld")

	var home_before: Dictionary = snap.duplicate(true)
	home_before["scene_key"] = "home"
	home_before["day"] = 1
	game._reset_fx_baseline(home_before)
	game.world_view.clear_transient_fx()
	game._action_combo = 0
	var home_after: Dictionary = home_before.duplicate(true)
	home_after["day"] = 2
	for t: Variant in home_after.get("farm", []):
		if t is Dictionary:
			(t as Dictionary)["watered"] = true
	game._process_state_feedback(home_after)
	check(game._action_combo == 0 and game.world_view._particles.is_empty() and game.world_view._popups.is_empty(),
		"Overnight rain in home emits zero fake water bursts or combos")

	var ow_day1: Dictionary = snap.duplicate(true)
	ow_day1["scene_key"] = "overworld"
	ow_day1["day"] = 1
	for t: Variant in ow_day1.get("farm", []):
		if t is Dictionary:
			(t as Dictionary)["watered"] = false
	game._reset_fx_baseline(ow_day1)
	game.world_view.clear_transient_fx()
	game._action_combo = 0
	var ow_day2: Dictionary = ow_day1.duplicate(true)
	ow_day2["day"] = 2
	for t: Variant in ow_day2.get("farm", []):
		if t is Dictionary:
			(t as Dictionary)["watered"] = true
	game._process_state_feedback(ow_day2)
	check(game._action_combo == 0 and game.world_view._particles.is_empty(),
		"Midnight day rollover in overworld suppresses fake sprinkler/rain water bursts")

	# Positive control: watering on the SAME day in overworld still triggers water FX & combo
	var ow_same_day_before: Dictionary = ow_day1.duplicate(true)
	ow_same_day_before["day"] = 2
	game._reset_fx_baseline(ow_same_day_before)
	game.world_view.clear_transient_fx()
	game._action_combo = 0
	var ow_same_day_after: Dictionary = ow_same_day_before.duplicate(true)
	var ow_farm: Array = ow_same_day_after.get("farm", [])
	if check(not ow_farm.is_empty(), "Overworld snapshot contains farm tiles"):
		(ow_farm[0] as Dictionary)["watered"] = true
		game._process_state_feedback(ow_same_day_after)
		check(game._action_combo == 1 and not game.world_view._particles.is_empty(),
			"Same-day player watering still emits water burst and increments combo")

	# 3. Same-day nap (sleep kind=1) feedback in Main._command("sleep")
	var home_pos := Vector2.ZERO
	for p: Variant in game.bridge.snapshot().get("places", []):
		if p is Dictionary and str((p as Dictionary).get("key", "")) == "home":
			home_pos = (p as Dictionary).get("pos", Vector2.ZERO)
	if check(home_pos != Vector2.ZERO, "Overworld has home entrance"):
		var to_home: Array = game.bridge.path_to(home_pos)
		for pt: Vector2 in to_home:
			var guard := 0
			while Vector2(game.bridge.snapshot().player).distance_to(pt) > 0.2 and guard < 400:
				game.bridge.move_towards(pt, 0.025)
				game.bridge.tick(0.025)
				guard += 1
		game.bridge.interact()
		if check(str(game.bridge.snapshot().scene_key) == "home", "Player entered home for sleep test"):
			var bed_pos := Vector2.ZERO
			for p: Variant in game.bridge.snapshot().get("places", []):
				if p is Dictionary and str((p as Dictionary).get("key", "")) == "bed":
					bed_pos = (p as Dictionary).get("pos", Vector2.ZERO)
			var to_bed: Array = game.bridge.path_to(bed_pos)
			for pt: Vector2 in to_bed:
				var guard := 0
				while Vector2(game.bridge.snapshot().player).distance_to(pt) > 0.2 and guard < 400:
					game.bridge.move_towards(pt, 0.025)
					game.bridge.tick(0.025)
					guard += 1
			game._refresh()
			var day_before := int(game.bridge.snapshot().day)
			game.ui._notice_text.text = ""
			game._command("sleep", {"kind": 1})
			var day_after := int(game.bridge.snapshot().day)
			if day_after == day_before:
				check(not game.ui._notice_text.text.is_empty(), "Same-day nap displays Bridge feedback message instead of silent close")
			else:
				check(game.ui._day_summary_panel.visible, "Next-day low-tide sleep shows day summary")

	# 4. SampleUI.handle_key modifier key guards (Cmd/Ctrl/Alt ignored; Shift preserved)
	game.ui.close_modal()
	var captured_cmds: Array = []
	var cmd_cb := func(action: String, payload: Dictionary) -> void:
		captured_cmds.append([action, payload.duplicate(true)])
	game.ui.command.connect(cmd_cb)

	check(not game.ui.handle_key(make_key(KEY_TAB, true, false, true)), "Cmd+Tab is ignored by SampleUI.handle_key")
	check(not game.ui.is_modal_open(), "Cmd+Tab does not open backpack")
	check(not game.ui.handle_key(make_key(KEY_TAB, true, false, false, true)), "Ctrl+Tab is ignored by SampleUI.handle_key")
	check(not game.ui.handle_key(make_key(KEY_M, true, false, true)), "Cmd+M does not open map")
	check(not game.ui.handle_key(make_key(KEY_J, true, false, true)), "Cmd+J does not open journal")
	check(not game.ui.handle_key(make_key(KEY_P, true, false, true)), "Cmd+P does not open skills")
	check(not game.ui.handle_key(make_key(KEY_1, true, false, true)), "Cmd+1 does not switch hotbar")
	check(not game.ui.handle_key(make_key(KEY_R, true, false, false, true)), "Ctrl+R does not equip item")
	check(captured_cmds.is_empty(), "Modified hotkeys emitted zero UI commands")

	check(game.ui.handle_key(make_key(KEY_TAB, true, false, false)), "Plain Tab opens backpack")
	check(game.ui.modal_kind() == "bag", "Backpack modal opened on plain Tab")
	check(not game.ui.handle_key(make_key(KEY_TAB, true, false, true)), "Cmd+Tab inside bag is ignored")
	check(game.ui.modal_kind() == "bag", "Cmd+Tab does not close backpack")
	check(game.ui.handle_key(make_key(KEY_TAB, true, false, false)), "Plain Tab closes backpack")
	check(not game.ui.is_modal_open(), "Backpack closed cleanly")

	# Fishing modifier guard: Cmd+D press ignored, while release with meta_pressed still clears held key
	game.ui.show_fishing({"session_id": 77, "active": true, "paused": false, "progress": 0.25, "fish_center": 0.5, "bar_min": 0.35, "bar_max": 0.65, "inside": true, "can_confirm": false, "hooks": []})
	captured_cmds.clear()
	check(not game.ui.handle_key(make_key(KEY_D, true, false, true)), "Cmd+D press during fishing is ignored")
	check(game.ui._fish_keys.is_empty() and captured_cmds.is_empty(), "Cmd+D press does not hold fishing direction")
	check(game.ui.handle_key(make_key(KEY_D, true, false, false)), "Plain D press during fishing is handled")
	check(game.ui._fish_keys.has(KEY_D), "Plain D registers in _fish_keys")
	check(game.ui.handle_key(make_key(KEY_D, false, false, true)), "D release with Cmd held still releases fishing key")
	check(game.ui._fish_keys.is_empty(), "No stuck fishing key when released under modifier")
	game.ui.close_modal()
	game.ui.command.disconnect(cmd_cb)

	# 5. Session UI & WorldView transient state reset across _start_new_life
	game.ui._book_tab = 2
	game.ui._book_page = 4
	game.ui._book_selected_key = "letter:intro"
	game.ui._selected = 17
	game.ui._trade_result = {"message": "stale trade"}
	game.ui._trade_context_kind = 0
	game.ui.show_celebration("旧会话横幅", "应当清空")
	game.ui.set_quests_summary([{"title": "旧委托", "completed": false}])
	game.world_view.spawn_burst(Vector2(120, 240), "coin")
	game.world_view.spawn_popup(Vector2(120, 240), "旧漂字", Color.WHITE, true)
	game.world_view.spawn_dash_ghost(Vector2(120, 240), 0.0)
	game.world_view.flash_mob(0)
	game._start_new_life(0)
	check(game.ui._book_tab == 0 and game.ui._book_page == 0 and game.ui._book_selected_key.is_empty(),
		"New session resets journal tab, page, and selected key")
	check(game.ui._selected == 0 and game.ui._trade_result.is_empty() and game.ui._trade_context_kind == -1,
		"New session resets backpack selection and trade state")
	check(not game.ui._celebration_panel.visible, "New session hides stale celebration banner")
	check(game.world_view._particles.is_empty() and game.world_view._popups.is_empty() and game.world_view._dash_ghosts.is_empty() and game.world_view._mob_flash.is_empty(),
		"New session clears WorldView transient particles, popups, dash ghosts, and mob flashes")

	# 6. WorldView clears transient VFX on scene AND mine-floor transitions + survives null dicts
	var s_ow: Dictionary = game.bridge.snapshot()
	game.world_view.update_state(s_ow, 0.016)
	game.world_view.spawn_burst(Vector2(100, 240), "hit")
	game.world_view.spawn_popup(Vector2(100, 240), "-10", Color.RED, true)
	game.world_view.flash_mob(0)
	game.world_view._npc_motion[0] = {"pos": Vector2(200, 250), "facing_left": false, "move_timer": 0.28}
	var s_mine1: Dictionary = s_ow.duplicate(true)
	s_mine1["scene_key"] = "mine"
	s_mine1["mine"] = {"floor": 1, "rocks": [], "mobs": []}
	s_mine1["npcs"] = []
	game.world_view.update_state(s_mine1, 0.016)
	check(game.world_view._particles.is_empty() and game.world_view._popups.is_empty() and game.world_view._mob_flash.is_empty() and game.world_view._npc_motion.is_empty(),
		"WorldView clears transient FX and NPC motion on scene transition")
	game.world_view.flash_mob(0)
	game.world_view.spawn_burst(Vector2(80, 50), "hit")
	var s_mine2: Dictionary = s_mine1.duplicate(true)
	s_mine2["mine"] = {"floor": 2, "rocks": [], "mobs": []}
	game.world_view.update_state(s_mine2, 0.016)
	check(game.world_view._mob_flash.is_empty() and game.world_view._particles.is_empty(),
		"WorldView clears mob flash and particles when descending mine floors")

	# Null layout_geometry / null mine resilience
	var s_null: Dictionary = s_ow.duplicate(true)
	s_null["layout_geometry"] = null
	s_null["mine"] = null
	game.world_view.update_state(s_null, 0.016)
	var _hard: Variant = game.world_view.is_hard_surface(Vector2(120, 220))
	var _opt: Variant = game.world_view._optional_place("nonexistent_landmark")
	# Force a rebuild even if the current seed was cached before the map
	# became unavailable. The wildlife cache now uses a seed and arrays.
	game.world_view._crabs.clear()
	game.world_view._butterflies.clear()
	game.world_view._ensure_wildlife()
	check(not game.world_view._crabs.is_empty() and not game.world_view._butterflies.is_empty(),
		"both coastal populations recover without layout geometry")
	for crab: Dictionary in game.world_view._crabs:
		check(Vector2(crab.x,crab.y).is_finite(),"crab has finite fallback position")
	for butterfly: Dictionary in game.world_view._butterflies:
		check(butterfly.pos.is_finite(),"butterfly has finite fallback position")
	check(_hard is bool and _opt == null, "WorldView survives null layout_geometry and null mine without script error")
	# Restore valid state
	game.world_view.update_state(s_ow, 0.016)

	# CoastalMapView resets hover index on scene transition
	var map_view := CoastalMapScript.new()
	map_view.set_state({"scene_key": "overworld"})
	map_view._hover_index = 2
	map_view.set_state({"scene_key": "overworld"})
	check(map_view._hover_index == 2, "CoastalMapView keeps hover index within same scene")
	map_view.set_state({"scene_key": "home"})
	check(map_view._hover_index == -1, "CoastalMapView resets hover index on scene transition")
	map_view.free()

	# 7. Bridge DTO fixes: sitting exported & Joja free write-off UI + Bridge contract
	var live_snap: Dictionary = game.bridge.snapshot()
	check(live_snap.has("sitting") and live_snap["sitting"] is bool and live_snap["sitting"] == false,
		"Bridge snapshot exports sitting boolean")

	# SampleUI Joja free write-off presentation
	var free_joja_dto := {
		"ok": true,
		"member": true,
		"balance": 0,
		"revision": 3,
		"hall_donations_disabled_after_join": true,
		"next_repair": {
			"id": 0,
			"name": "矿车",
			"price": 0,
			"facility_available": true,
			"available": true,
			"reason": "设施已通过公所修复，潮贸将免费核销。"
		}
	}
	game.ui.open_joja(free_joja_dto)
	check(not game.ui._joja_action.disabled, "Joja UI enables free write-off button even with 0 gold")
	check("免费" in game.ui._joja_action.text and "免费核销" in game.ui._joja_info.text,
		"Joja UI labels 0g bundle write-off accurately")
	game.ui.close_modal()

	# Real Bridge sitting export & Joja free write-off via isolated save fixtures
	var joja_slot := directory.path_join("joja_writeoff.txt")
	var jb: Object = ClassDB.instantiate("TideGameBridge")
	jb.set_save_path(joja_slot)
	jb.new_game(20261106)
	check(bool(jb.save_game().get("ok", false)), "Save baseline fixture for Joja write-off check")
	var raw_save := FileAccess.get_file_as_string(joja_slot)
	# S12 format: money <m> eco <e> ecology <ec> flags <f>; scene <id> ...; player / player9; sit <0|1>
	# From src/Types.hpp: Flag::JojaMember = 1<<44, Flag::HasMinecart = 1<<46, Scene::Joja = 19
	var out_lines := PackedStringArray()
	var patched_money := false
	var patched_scene := false
	var patched_player := false
	for line: String in raw_save.split("\n"):
		if line.begins_with("money "):
			var f := line.split(" ")
			if f.size() >= 8:
				f[1] = "0"
				var fl := int(f[7]) | (1 << 44) | (1 << 46)
				f[7] = str(fl)
				patched_money = true
				line = " ".join(f)
		elif line.begins_with("scene "):
			var f := line.split(" ")
			if f.size() >= 2:
				f[1] = "19"
				patched_scene = true
				line = " ".join(f)
		elif line.begins_with("player "):
			var f := line.split(" ")
			if f.size() >= 3:
				f[1] = "80"
				f[2] = "52"
				line = " ".join(f)
		elif line.begins_with("player9 "):
			var f := line.split(" ")
			if f.size() >= 11:
				f[1] = "80"
				f[2] = "52"
				f[10] = "1"
				patched_player = true
				line = " ".join(f)
		elif line.begins_with("sit "):
			line = "sit 1"
		out_lines.append(line)
	if check(patched_money and patched_scene and patched_player, "Patched isolated save fixture for Joja counter & sitting"):
		var wf := FileAccess.open(joja_slot, FileAccess.WRITE)
		wf.store_string("\n".join(out_lines))
		wf.close()
		var loaded: Dictionary = jb.load_game()
		var jsnap: Dictionary = jb.snapshot()
		check(bool(loaded.get("ok", false)) and str(jsnap.get("scene_key", "")) == "joja", "Loaded isolated Joja counter fixture")
		check(jsnap.get("sitting") == true, "Bridge snapshot exports sitting=true accurately")
		if str(jsnap.get("scene_key", "")) == "joja":
			var opened: Dictionary = jb.interact()
			if check(str(opened.get("kind", "")) == "joja" and bool(opened.get("ok", false)), "Opened Joja counter in isolated bridge"):
				var jdata: Dictionary = opened.get("data", {})
				var nr: Variant = jdata.get("next_repair")
				if check(nr is Dictionary, "joja_data returns next_repair"):
					var nrd: Dictionary = nr as Dictionary
					check(int(nrd.get("id", -1)) == 0 and int(nrd.get("price", -1)) == 0,
						"Bridge joja_data reports price=0 for bundle-completed minecart")
					check(nrd.get("available") == true,
						"Bridge joja_data allows free write-off when money=0")
					check("免费核销" in str(nrd.get("reason", "")) and "仍按标价收费" not in str(nrd.get("reason", "")),
						"Bridge joja_data reason matches Core free write-off")
					var res: Dictionary = jb.joja_repair(0, int(jdata.get("revision", 0)), 1)
					check(bool(res.get("ok", false)) and "核销" in str(res.get("message", "")) and int(jb.snapshot().get("money", -1)) == 0,
						"Bridge joja_repair executes 0g write-off cleanly")
	jb = null

	await destroy_game()
	print("TRACK5B_AUDIT_FIXES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
