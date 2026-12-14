extends SceneTree
## Godot + the live bridge. Inputs are dispatched through the viewport.
## Set MOC_TIDE_SHOTS to record rendered frames, including in the signed PCK.
const Postcard = preload("res://TidePostcard.gd")
const Notes = preload("res://TideNotes.gd")
var game: Node2D
var checks := 0
var failures := 0
var shots := OS.get_environment("MOC_TIDE_SHOTS")
var gui := DisplayServer.get_name() != "headless"
var data := OS.get_cache_dir().path_join("tide-notes-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
var slot := data.path_join("tide-slot.txt")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("TIDE_NOTES_FAIL ", why)
		if is_instance_valid(game):
			print("  ", game.ui.modal_kind(), " ", game.state.get("clock"), " ", game.state.get("player"), " ", game.state.get("prompt"))
	return ok

func _dispose() -> void:
	if not is_instance_valid(game): return
	game._shutdown_audio()
	game.queue_free()
	await process_frame
	await process_frame
	game = null

func _start() -> void:
	await _dispose()
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = slot
	if "photo_directory_override" in game: game.photo_directory_override = data.path_join("photos")
	game.audio_settings_path_override = data.path_join("audio.cfg")
	game.gameplay_settings_path_override = data.path_join("play.cfg")
	game.morning_autosave_override = 0
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	if gui: await _focus()

func _focus() -> bool:
	# macOS can finish switching application focus after the first game frame.
	for attempt: int in range(2):
		if not DisplayServer.window_is_focused() or not game._window_focused:
			DisplayServer.window_move_to_foreground()
		var deadline := Time.get_ticks_msec() + 2500
		await create_timer(0.25).timeout
		while (not DisplayServer.window_is_focused() or not game._window_focused) and Time.get_ticks_msec() < deadline:
			await process_frame
		if DisplayServer.window_is_focused() and game._window_focused: return check(true, "native window focused")
	return check(false, "OS window could not acquire focus")

func _shot(name: String) -> void:
	if not gui or shots.is_empty(): return
	await create_timer(3.9 if name == "05-beach" else 0.36).timeout
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	check(img != null and not img.is_empty() and img.save_png(shots.path_join(name + ".png")) == OK, "render " + name)
	print("TIDE_FRAME ", name, " ", img.get_size(), " ",game.state.clock)

func _key(code: int, meta := false) -> void:
	if gui and (not DisplayServer.window_is_focused() or not game._window_focused):
		if not await _focus(): return
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.meta_pressed = meta
		root.push_input(event, true)
		await process_frame

func _click(c: Control) -> void:
	if gui and (not DisplayServer.window_is_focused() or not game._window_focused):
		if not await _focus(): return
	var center := c.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)
	for down: bool in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.position = center
		mouse.global_position = center
		root.push_input(mouse, true)
	await process_frame
	await process_frame

func _s() -> Dictionary:
	return game.bridge.snapshot()

func _arrive(expect: String) -> bool:
	if gui and not check(game._window_focused, "window focused for input"): return false
	for _step: int in range(520):
		if game.route.is_empty(): break
		game._physics_process(0.05)
	game._refresh()
	check(not game.ui._route_message, "arrival dismisses route notice")
	return check(game.route.is_empty() and _s().prompt.title == expect, "arrive via route at " + expect)

func _walk_place(key: String, title: String) -> bool:
	for p: Dictionary in _s().places:
		if p.key != key: continue
		var path: Array = game.bridge.path_to(p.pos)
		for point: Vector2 in path:
			for _step: int in range(300):
				var used: float = game.bridge.move_towards(point, 0.025)
				game.bridge.tick(0.025)
				if used < 0.025 - 0.000001: break
		game._refresh()
		return check(_s().prompt.title == title, "walk to " + key)
	return check(false, "missing " + key)

func _audit_card() -> bool:
	if not check(game.ui.modal_kind() == "tide_notes" and game.ui._tide_actions.size() == 4, "card opened"): return false
	var frame: Control = game.ui._modal_layer.find_child("TideNotes", true, false)
	if not check(is_instance_valid(frame), "notes frame present"): return false
	var bounds := frame.get_global_rect().grow(1)
	var bad: Array[String] = []
	var controls: Array[Rect2] = []
	for child: Node in frame.get_children():
		if not (child is Control): continue
		var c := child as Control
		var rect := c.get_global_rect()
		if not bounds.encloses(rect): bad.append(str(c.name) + " outside")
		if c is Button:
			for other: Rect2 in controls:
				if rect.intersects(other): bad.append("button overlap")
			controls.append(rect)
		if c is Label:
			var label := c as Label
			var natural := label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size"))
			if natural.x > c.size.x + 1 or natural.y > c.size.y + 1: bad.append(label.text)
	check(bad.is_empty(), "card layout " + str(bad))
	check(game.ui._tide_actions[0] == root.gui_get_focus_owner(), "primary focus")
	return true

func _audit_visible_rocks() -> void:
	if not gui: return
	await RenderingServer.frame_post_draw
	var w: Node2D = game.world_view
	var expected := 0
	var visible := 0
	for row: Dictionary in _s().rocks:
		var foot: Vector2 = row.pos
		var snapped_foot: Vector2 = w._snap_point(foot)
		if not w._frame_vis_rect.has_point(foot) or snapped_foot.y < w._waterline(snapped_foot.x): continue
		expected += 1
		for obj: Dictionary in w._objects:
			if obj.texture != w._art.tidal_rock(row.flipped,w._rock_variant(foot)) or obj.feet.distance_to(foot) > 5.5: continue
			visible += 1
			for deck: Dictionary in w._cached_walk_surfaces:
				check(not obj.rect.intersects(deck.bounds), "rock clear of deck")
			break
	check(expected > 0 and visible == expected, "rendered %d/%d visible stones" % [visible, expected])
	print("TIDE_ROCKS ", visible, "/", expected)

func _cases() -> void:
	# Presentation-only boundary cases. Never write these into the live World.
	var noon := {"minute":365.0,"next_low_tide_minute":699,"tide_forecast":[{"minute":698,"day_offset":0}]}
	check(Notes.next_low(noon) == "11:38", "two-minute scans agree on the same trough")
	noon.minute = 910
	noon.next_low_tide_minute = 8
	check(Notes.next_low(noon) == "明日 00:08", "midnight crossing")
	check(Notes.elapsed(noon.tide_forecast[0], noon), "passed day mark")
	check(not Notes.elapsed({"day_offset":1,"minute":8}, noon), "future day not elapsed")
	check(Notes.next_low({"minute":NAN}) == "", "incomplete clock")
	check(Notes.next_low({"minute": 200, "next_low_tide_minute": 313, "tide_forecast": null}) == "05:13", "missing forecast keeps local time")
	check(not Notes.ready({"flats_walkable": 1, "weather": 0}), "invalid flags do not open the beach")
	check(Notes.ready({"flats_walkable": true, "weather": 0}), "numeric sunny weather")
	for storm_value: Variant in ["台风", 4, 4.0]:
		var blocked := {"weather": storm_value, "flats_walkable": true}
		check(Notes.surge(blocked) and not Notes.ready(blocked), "numeric and named typhoons close the beach")
	check(Notes.weather_label({"weather": NAN}) == "晴" and not Notes.surge({"weather": -1}), "invalid weather fallback")
	var weather := {"tide_typhoon_surge":true,"flats_walkable":true,"scene_key":"overworld","places":[]}
	var storm := Notes.read(weather, {}, null)
	check(storm.target.is_empty() and not storm.lines.contains("翻开"), "typhoon never routes to a rock")
	check(Notes.read({"scene_key":"home","flats_walkable":false}, {}, null).target.is_empty(), "indoors no outdoor path")
	check(Notes.read({"scene_key":"overworld","in_boat":true}, {}, null).target.is_empty(), "no route from boat")

func _journey() -> void:
	await _start()
	if not check(game._session_started and not _s().flats_walkable, "new game at high tide"): return
	await _key(KEY_T, true)
	check(not game.ui.is_modal_open(), "modified T ignored")
	await _key(KEY_TAB)
	await _key(KEY_T)
	check(game.ui.modal_kind() == "bag", "T does not steal bag focus")
	await _key(KEY_ESCAPE)
	await _key(KEY_T)
	if not _audit_card(): return
	var then: float = _s().minute
	for _step: int in range(12): game._physics_process(0.05)
	check(_s().minute == then, "reading pauses time")
	check(game.ui._tide_actions[0].text == "去找老陈", "Chen on day one")
	await _shot("01-letter")
	await _key(KEY_J)
	check(game.ui.modal_kind() == "journal" and game.ui._book_selected_key == "letter:intro", "first letter link")
	await _key(KEY_ESCAPE)
	await _key(KEY_T)
	if not _audit_card(): return
	check(not game._tide_bell_armed, "opt in only")
	await _key(KEY_R)
	check(game._tide_bell_armed and game.ui._tide_shortcut.text.contains("已挂"), "R arms the bell")
	await _click(game.ui._tide_bell)
	check(not game._tide_bell_armed, "mouse cancels bell")
	await _key(KEY_R)
	check(game._tide_bell_armed, "re-armed before sleep")
	# After a mouse click move keyboard focus back to the primary action.
	if root.gui_get_focus_owner() == game.ui._tide_bell: await _key(KEY_RIGHT)
	await _key(KEY_TAB)
	check(game.ui._tide_actions[1] == root.gui_get_focus_owner(), "Tab reaches journal")
	await _key(KEY_LEFT)
	check(game.ui._tide_actions[0] == root.gui_get_focus_owner(), "left returns to CTA")
	await _key(KEY_T)
	check(not game.ui.is_modal_open(), "T closes notes")
	await _click(game.ui._tide_sign)
	if not _audit_card(): return
	await _click(game.ui._tide_actions[0])
	if not check(not game.route.is_empty(), "mouse navigation planned") or not await _arrive("老陈"): return
	await _key(KEY_E)
	if not check(game.ui.modal_kind() == "dialog", "real Chen dialog"): return
	await _shot("02-chen")
	await _key(KEY_ESCAPE)
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "回小屋等潮", "after meeting Chen the note points home")
	await _shot("03-homebound")
	await _key(KEY_J)
	check(game.ui.modal_kind() == "journal" and game.ui._book_selected_key == "journal:6", "reads the unlocked Chen page")
	await _key(KEY_ESCAPE)
	await _key(KEY_T)
	await _key(KEY_ENTER)
	if not await _arrive("外婆的小屋"): return
	await _key(KEY_E)
	if not check(_s().scene_key == "home", "enter home"): return
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "收好潮笺", "bed hint has no outdoor walk")
	await _key(KEY_ESCAPE)
	if not _walk_place("bed", "床"): return
	await _key(KEY_E)
	if not check(game.ui.modal_kind() == "sleep", "bed opens sleep choices"): return
	await _key(KEY_2)
	if not check(_s().flats_walkable, "sleep to low tide"): return
	await process_frame
	await process_frame
	check(not game._tide_bell_armed and game.ui._celebration_title.text == "潮铃响了", "tide bell after bed")
	check(game._audio_director._voice_events.has("tide_bell"), "bell uses the controlled SFX bus")
	var play_count: int = game._audio_director._voice_play_seq
	for i: int in range(8): game._process(0.025)
	check(game._audio_director._voice_play_seq == play_count, "no repeat bell for same tide")
	await _shot("03b-bell")
	if not _walk_place("interior_door", "门"): return
	await _key(KEY_E)
	if not check(_s().scene_key == "overworld", "exit at low tide"): return
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "去北滩翻礁石", "first rock")
	await _key(KEY_R)
	check(not game._tide_bell_armed and game.ui._tide_bell.disabled, "no ringing on an already open beach")
	await _shot("04-low-tide")
	await _key(KEY_ENTER)
	if not await _arrive("礁石"): return
	check(_s().player.distance_to(_s().prompt.pos) > 6.0, "stone remains visible beside player")
	await _shot("05-beach")
	await _audit_visible_rocks()
	var idx: int = _s().prompt.index
	var eco: float = _s().ecology
	await _key(KEY_E)
	if not check(_s().rocks[idx].flipped, "first E flips the actual stone"): return
	await _shot("05b-turned")
	await _audit_visible_rocks()
	var items: Array = _s().inventory.duplicate(true)
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "去放回礁石", "loose stone takes priority")
	await _shot("06-replace")
	await _key(KEY_ESCAPE)
	game._command("save", {})
	if not check(FileAccess.file_exists(slot), "isolated slot saved"): return
	var sha := FileAccess.get_sha256(slot)
	await _start()
	await _key(KEY_T)
	check(game.ui.modal_kind() == "startup", "startup guard not bypassed")
	await _key(KEY_L)
	if not check(_s().rocks[idx].flipped and _s().inventory == items, "same stone and inventory after continue"): return
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "去放回礁石", "restored note follows world")
	await _key(KEY_ENTER)
	if not await _arrive("礁石"): return
	check(_s().prompt.index == idx and _s().rocks[idx].flipped, "navigation never auto-harvests")
	await _key(KEY_E)
	var restored: Dictionary = _s()
	check(not restored.rocks[idx].flipped and restored.rocks[idx].replaced and restored.rocks[idx].looted, "returned rock")
	check(is_equal_approx(restored.ecology, eco + 0.01), "Core applied ecology gain once")
	check(restored.inventory == items, "no duplicate loot")
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "去下一块礁石", "another stone available")
	await _shot("07-returned")
	await _key(KEY_J)
	check(game.ui.modal_kind() == "journal" and game.ui._book_selected_key == "journal:4", "rock page link")
	await _key(KEY_ESCAPE)
	await _key(KEY_E)
	check(is_equal_approx(_s().ecology, restored.ecology) and _s().inventory == items, "repeated E gives nothing")
	check(sha == FileAccess.get_sha256(slot), "no silent change to saved file")
	# Stand on dry ground, advancing only through the public clock tick.
	if not _walk_place("home", "外婆的小屋"): return
	for i: int in range(4200):
		game.bridge.tick(0.05)
		if i % 20 == 0 and Notes.rising(_s()) and _s().flats_walkable: break
	game._refresh()
	check(Notes.rising(_s()) and _s().flats_walkable, "actual rising yet walkable tide")
	check(game.ui._tide_meta.text.contains("回程") and not game.ui._tide_sign.tooltip_text.contains("退潮了"), "no false invitation on flood")
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "回外婆小屋", "no new rock route at rising tide")
	await _shot("08-rising")
	await _key(KEY_M)
	await process_frame
	check(game.ui.modal_kind() == "map" and game.ui._map_legend.text.contains("已过"), "passed tide in chart")
	await _shot("09-chart")
	await _key(KEY_ESCAPE)
	for i: int in range(2000):
		game.bridge.tick(0.05)
		if i % 20 == 0 and not _s().flats_walkable: break
	game._refresh()
	check(not _s().flats_walkable and game.ui._tide_meta.text.contains("明日低潮"), "HUD shows next event beyond midnight")
	check(not game.ui._tide_meta.text.contains(_s().tide_forecast[0].time_text), "no expired time on HUD")
	var next_label: String = game.ui._tide_meta.text
	await _shot("10-next-day")
	await _key(KEY_T)
	await _key(KEY_R)
	check(game._tide_bell_armed, "next tide armed")
	await _key(KEY_T)
	await _key(KEY_ESCAPE)
	await _key(KEY_L)
	check(not game._tide_bell_armed and _s().rocks[idx].flipped, "manual load clears pending bell")
	print("TIDE_JOURNEY_COMPLETE index=", idx, " eco=", eco, " -> ", restored.ecology, " next=", next_label)

func _shoreline() -> void:
	# A second new game, this time without using the bed. No time setters,
	# teleportation, edited saves, injected rewards or preselected rock ids.
	slot = data.path_join("tide-shore.txt")
	await _start()
	await _key(KEY_T)
	await _key(KEY_R)
	await _key(KEY_T)
	if not check(game._tide_bell_armed, "outdoor reminder"): return
	var high: Dictionary = _s()
	var early := false
	for i: int in range(1800):
		game.bridge.tick(0.05)
		if i % 5 != 0: continue
		game._refresh()
		game._process(0.05)
		if game.state.flats_walkable: break
		if not game._tide_bell_armed: early = true
	await process_frame
	var ebb: Dictionary = _s()
	check(not early and Notes.ready(ebb) and not game._tide_bell_armed, "first shore opening consumes outdoor bell, never earlier")
	check(game.ui._celebration_title.text == "潮铃响了", "natural tide notification")
	var above := 0
	for r: Dictionary in ebb.rocks:
		if Notes.rock_exposed(ebb, r.pos): above += 1
	check(above > 0 and above < ebb.rocks.size(), "partially exposed flats")
	print("TIDE_EDGE ", ebb.clock, " exposed=", above, "/", ebb.rocks.size())
	await _shot("11-bell-shore")
	var path: Array[int] = []
	for attempt: int in range(24):
		await _key(KEY_T)
		if not _audit_card(): return
		var snap := _s()
		var cta: String = game.ui._tide_actions[0].text
		if cta == "收好潮笺":
			# The outer stones are not yet exposed at the first bell.
			var left_dry := 0
			for r: Dictionary in snap.rocks:
				if not r.looted and Notes.rock_exposed(snap, r.pos): left_dry += 1
			check(left_dry == 0, "wait only when every remaining stone is submerged")
			await _key(KEY_T)
			for i: int in range(30): game.bridge.tick(0.05)
			game._refresh()
			continue
		if not check(cta == ("去北滩翻礁石" if path.is_empty() else "去下一块礁石"), "stone route " + cta): return
		var plan := Notes.read(snap, game.bridge.journal_data(), game.bridge)
		var target: Dictionary = game.bridge.query_at(plan.target.pos)
		await _key(KEY_ENTER)
		if not await _arrive("礁石"): return
		var idx: int = _s().prompt.index
		if not check(idx >= 0 and idx < snap.rocks.size() and idx not in path, "new stone each time"): return
		check(target.get("kind") == 3 and target.get("index") == idx, "reached the intended stone")
		var pos: Vector2 = snap.rocks[idx].pos
		if not check(Notes.rock_exposed(snap, pos), "never led to a submerged stone"): return
		if path.is_empty():
			await _shot("12-first-shore")
			await _audit_visible_rocks()
		await _key(KEY_E)
		if not check(_s().rocks[idx].flipped and not _s().rocks[idx].replaced, "turn stone " + str(idx)): return
		await _key(KEY_E)
		path.append(idx)
		if not check(Notes.returned(_s()) == path.size(), "tally after putting back " + str(idx)): return
		if path.size() == ebb.rocks.size(): break
	var finish := _s()
	check(path.size() == ebb.rocks.size(), "visited every rock")
	check(game.ui._objective_sig.contains("礁石都已归位") and not game.ui._objective_sig.contains("寻找礁石"), "no stale objectives after final rock")
	check(is_equal_approx(finish.ecology, high.ecology + 0.01 * path.size()), "only the actual returns counted")
	await _key(KEY_T)
	if not _audit_card(): return
	check(game.ui._tide_actions[0].text == "回外婆小屋", "home after caring for the whole shore")
	var frame: Control = game.ui._modal_layer.find_child("TideNotes", true, false)
	var count_ok := false
	var crab_ok := false
	for child: Node in frame.get_children():
		if child is Label and child.text == "礁石归位  %d / %d" % [path.size(), ebb.rocks.size()]:
			count_ok = true
		if child is Postcard and child._crabs == 3:
			crab_ok = true
	check(count_ok and crab_ok, "letter and illustration reflect all returns")
	var note := Notes.read(finish, game.bridge.journal_data(), game.bridge)
	check(note.title == "一滩小脚印", "closing letter")
	await _shot("13-footprints")
	await _key(KEY_ENTER)
	if not await _arrive("外婆的小屋"): return
	print("TIDE_SHORE_COMPLETE order=", path," eco=", high.ecology, " -> ", finish.ecology, " clock=",finish.clock)

func run() -> void:
	create_timer(80).timeout.connect(func() -> void: printerr("TIDE_NOTES_TIMEOUT"); quit(3))
	DirAccess.make_dir_recursive_absolute(data)
	if not shots.is_empty(): DirAccess.make_dir_recursive_absolute(shots)
	_cases()
	await _journey()
	if failures == 0: await _shoreline()
	await _dispose()
	await create_timer(0.55).timeout
	print("TIDE_NOTES checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
