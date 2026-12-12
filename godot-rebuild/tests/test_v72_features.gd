extends SceneTree
## v7.2.0 / W3-1 regressions:
## - Feature A: 3-day tide forecast, spring tide marker, ecology export + HUD & map presentation
## - Feature B: UX-04 structured shipping bin ledger in morning report + optional morning auto-save toggle
## - Hygiene: staged legacy migration creates zero .bak files in source directory

var game: Node2D
var checks := 0
var failures := 0
var directory := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("V72_FEATURES_FAIL: ", label)
	return ok

func state() -> Dictionary:
	return game.bridge.snapshot()

func tap(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func place(key: String) -> Vector2:
	for p: Variant in state().get("places", []):
		if p is Dictionary and str((p as Dictionary).get("key", "")) == key:
			return (p as Dictionary).get("pos", Vector2.ZERO)
	check(false, "missing place " + key)
	return Vector2.ZERO

func walk(goal: Vector2) -> bool:
	var path: Array = game.bridge.path_to(goal)
	if not check(not path.is_empty(), "route exists to " + str(goal)):
		return false
	for point: Vector2 in path:
		var arrived := false
		for _i in range(300):
			var used: float = game.bridge.move_towards(point, 0.025)
			game.bridge.tick(0.025)
			if used < 0.025 - 0.000001:
				arrived = true
				break
		if not check(arrived, "walk reached waypoint"):
			return false
	game.bridge.move(Vector2.ZERO, 0.025)
	game._refresh()
	return true

func destroy_main() -> void:
	if is_instance_valid(game):
		game._shutdown_audio()
		game.free()
		game = null

func create_main(slot: String, gameplay_cfg: String = "", autosave_override: int = -1) -> void:
	destroy_main()
	var packed: PackedScene = load("res://Main.tscn")
	game = packed.instantiate()
	game.save_path_override = slot
	game.audio_settings_path_override = directory.path_join("audio-settings.cfg")
	if not gameplay_cfg.is_empty():
		game.gameplay_settings_path_override = gameplay_cfg
	game.morning_autosave_override = autosave_override
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame

func test_feature_a_tide_and_ecology() -> void:
	var slot := directory.path_join("feature-a.txt")
	await create_main(slot)
	var s := state()
	check(s.has("ecology") and is_equal_approx(float(s.get("ecology", -1.0)), 0.72), "snapshot exports ecology=0.72")
	check(int(s.get("ecology_percent", -1)) == 72, "snapshot exports ecology_percent=72")
	check(str(s.get("ecology_grade", "")) == "清润", "snapshot exports ecology_grade=清润")
	check(s.has("tide_forecast") and s.get("tide_forecast") is Array, "snapshot exports tide_forecast array")
	var fc: Array = s.get("tide_forecast", [])
	check(fc.size() == 3, "tide_forecast has 3 days")
	for i in range(fc.size()):
		var entry: Dictionary = fc[i]
		check(int(entry.get("day_offset", -1)) == i, "forecast day_offset=%d" % i)
		check(not str(entry.get("time_text", "")).is_empty(), "forecast time_text non-empty %d" % i)
		check(not str(entry.get("label", "")).is_empty(), "forecast label non-empty %d" % i)
		var lh := float(entry.get("low_height", -1.0))
		check(lh >= 0.019 and lh <= 0.45, "forecast low_height in range %d" % i)
		check(entry.get("is_spring_tide") is bool, "forecast is_spring_tide is bool %d" % i)
	check(s.get("is_spring_tide") is bool and bool(s.get("is_spring_tide", false)), "Spring Day 1 is astronomical spring tide")
	check(bool(s.get("spring_tide_soon", false)), "spring_tide_soon true when spring tide in window")
	var nl_min := int(s.get("next_low_tide_minute", -1))
	check(nl_min >= 0 and nl_min < 1440, "next_low_tide_minute in [0, 1440)")
	check(not str(s.get("tide_hint", "")).is_empty(), "tide_hint non-empty")

	# Verify HUD tide/ecology presentation and non-overlap geometry.
	check(is_instance_valid(game.ui._tide_sign) and is_instance_valid(game.ui._tide_meta), "HUD tide sign and meta label exist")
	var meta_txt: String = game.ui._tide_meta.text
	check(meta_txt.contains("72%"), "HUD tide meta displays ecology percentage")
	check(meta_txt.contains("大潮"), "HUD tide meta highlights spring tide on Spring Day 1")
	check(game.ui._tide_sign.tooltip_text.contains("未来三日低潮预报"), "HUD tide tooltip lists 3-day forecast")
	var tide_rect: Rect2 = game.ui._tide_sign.get_rect()
	var farm_rect: Rect2 = game.ui._farm_panel.get_rect()
	var scene_rect: Rect2 = game.ui._scene_pill.get_rect()
	check(tide_rect.end.y <= farm_rect.position.y, "HUD tide sign does not overlap farm panel")
	check(tide_rect.end.x <= scene_rect.position.x, "HUD tide sign does not overlap scene pill")

	# Verify CoastalMapView + map legend render cleanly with tide & ecology info.
	game.ui.show_map()
	await process_frame
	check(game.ui.modal_kind() == "map", "map modal opens")
	check(is_instance_valid(game.ui._map_legend), "map legend exists")
	check(game.ui._map_legend.text.contains("三日低潮") and game.ui._map_legend.text.contains("滩涂生态"), "map legend shows 3-day tide forecast and ecology")
	game.ui.close_modal()
	destroy_main()

func test_feature_b_shipping_ledger_and_autosave() -> void:
	var slot := directory.path_join("feature-b-slot.txt")
	var cfg := directory.path_join("gameplay-settings.cfg")

	# 1. Default headless test mode keeps morning autosave OFF unless explicitly enabled or configured.
	await create_main(slot, "", -1)
	check(not game.is_morning_autosave_enabled(), "headless isolated test defaults morning autosave OFF")
	await tap(KEY_ESCAPE)
	check(game.ui.modal_kind() == "pause", "Esc opens pause menu")
	check(game.ui._pause_buttons.size() == 8, "pause menu has 8 entries including autosave toggle")
	check(game.ui._pause_buttons[3].text == "声音", "pause sound entry stays at index 3")
	check(is_instance_valid(game.ui._autosave_button) and game.ui._autosave_button.text == "清晨自动存档：关闭", "pause autosave toggle reflects OFF")
	await tap(KEY_ESCAPE)
	destroy_main()

	# 2. Persistence via gameplay_settings_path_override (defaults ON when settings path provided, toggles & persists).
	await create_main(slot, cfg, -1)
	check(game.is_morning_autosave_enabled(), "configured gameplay settings defaults morning autosave ON")
	game._command("toggle_morning_autosave", {})
	check(not game.is_morning_autosave_enabled(), "toggle turns morning autosave OFF")
	check(FileAccess.file_exists(cfg), "gameplay settings persisted to file")
	await create_main(slot, cfg, -1)
	check(not game.is_morning_autosave_enabled(), "OFF preference restored across restart")
	game._command("toggle_morning_autosave", {})
	check(game.is_morning_autosave_enabled(), "toggle turns morning autosave ON")
	await create_main(slot, cfg, -1)
	check(game.is_morning_autosave_enabled(), "ON preference restored across restart")

	# 3. Real gameplay shipping (2 distinct items) -> sleep to dawn -> itemized bill + morning autosave!
	if walk(place("shipping")):
		# Ship slot 3 (RiceWine x2) and slot 4 (Seaweed x2)
		game.bridge.select_hotbar(3)
		var ship1: Dictionary = game.bridge.interact()
		check(bool(ship1.get("ok", false)), "shipped RiceWine into shipping bin")
		game.bridge.select_hotbar(4)
		var ship2: Dictionary = game.bridge.interact()
		check(bool(ship2.get("ok", false)), "shipped Seaweed into shipping bin")
		game._refresh()
		check(int(state().get("shipping_count", 0)) >= 4, "shipping bin holds shipped items")

	var money_before := int(state().get("money", 0))
	if walk(place("home")):
		await tap(KEY_E)
		check(str(state().get("scene_key", "")) == "home", "entered home")
		if walk(place("bed")):
			await tap(KEY_E)
			check(game.ui.modal_kind() == "sleep", "opened bedside sleep modal")
			await tap(KEY_1)
			check(int(state().get("day", 0)) == 1, "slept to day 1")
			var report: Dictionary = state().get("last_bin_settlement", {})
			check(int(report.get("settle_day", -1)) == 1, "last_bin_settlement settle_day matches morning day")
			var earned := int(report.get("total_earned", 0))
			var entries: Array = report.get("entries", [])
			check(earned > 0 and earned == int(state().get("money", 0)) - money_before, "structured ledger total matches exact shipping credit")
			check(entries.size() == 2, "structured ledger recorded 2 distinct item rows")
			var sum_sub := 0
			for e: Dictionary in entries:
				sum_sub += int(e.get("subtotal", 0))
				check(int(e.get("subtotal", -1)) == int(e.get("unit_price", 0)) * int(e.get("count", 0)), "entry subtotal == unit_price * count")
			check(sum_sub == earned, "sum of entry subtotals equals total_earned")
			check(game.ui._day_summary_panel.visible, "morning summary panel is visible")
			var body: String = game.ui._day_summary_body.text
			check(body.contains("昨日出货账单"), "morning summary displays itemized bill heading")
			check(body.contains("米酒") and body.contains("海藻"), "morning summary lists shipped item names")
			check(body.contains("已自动保存今日清晨进度"), "morning summary confirms morning auto-save")
			check(game.ui._day_summary_meta_label.text.contains("生态 72%"), "morning summary meta displays ecology")
			check(FileAccess.file_exists(slot), "morning auto-save wrote save file safely")

			# Verify saved file loads cleanly in independent Bridge and matches day & money.
			var verify_bridge: Object = ClassDB.instantiate("TideGameBridge")
			verify_bridge.set_save_path(slot)
			check(bool(verify_bridge.load_game().get("ok", false)), "auto-saved file loads cleanly")
			var loaded_snap: Dictionary = verify_bridge.snapshot()
			check(int(loaded_snap.get("day", -1)) == 1 and int(loaded_snap.get("money", -1)) == int(state().get("money", -2)), "auto-saved file preserves day and settled money")
			verify_bridge = null

			# 4. Sleep a second night with empty bin -> ledger resets cleanly (no stale Day 1 receipt).
			await tap(KEY_E)
			await tap(KEY_1)
			check(int(state().get("day", 0)) == 2, "slept to day 2")
			var day2_report: Dictionary = state().get("last_bin_settlement", {})
			check(int(day2_report.get("settle_day", -1)) == 2 and int(day2_report.get("total_earned", -1)) == 0 and (day2_report.get("entries", []) as Array).is_empty(), "empty night clears previous day's bin ledger")
			check(game.ui._day_summary_body.text.contains("昨日无出货记录"), "morning summary shows no shipments on empty night")

	# 5. Overwrite safety: new life over an existing unowned slot NEVER silently overwrites on morning wake!
	var preserved_bytes := FileAccess.get_file_as_string(slot)
	await create_main(slot, cfg, 1)
	check(game.ui.progress_guard_kind() == "startup", "existing slot triggers startup guard")
	await tap(KEY_N)
	check(game._session_started and game.is_morning_autosave_enabled(), "new life started with autosave ON")
	if walk(place("home")):
		await tap(KEY_E)
		if walk(place("bed")):
			await tap(KEY_E)
			await tap(KEY_1)
			check(int(state().get("day", 0)) == 1, "new life slept to day 1")
			check(FileAccess.get_file_as_string(slot) == preserved_bytes, "morning autosave NEVER silently overwrites unowned save slot")
			check(game.ui._day_summary_body.text.contains("未自动覆盖既有记录"), "morning summary informs player overwrite was skipped safely")
			check(game._pending_save_token == 0, "skipped autosave leaves no stale pending token")

	# 6. Gameplay settings write-failure rollback safety.
	var blocker := directory.path_join("cfg-blocker")
	var bf := FileAccess.open(blocker, FileAccess.WRITE)
	bf.store_string("block")
	bf.close()
	game.gameplay_settings_path_override = blocker.path_join("gameplay-settings.cfg")
	var before_flag: bool = game.is_morning_autosave_enabled()
	check(not game.set_morning_autosave(not before_flag, true), "blocked settings path fails cleanly")
	check(game.is_morning_autosave_enabled() == before_flag, "failed settings write preserves previous toggle state")
	destroy_main()

func test_save11_staged_hygiene() -> void:
	var src_legacy := ProjectSettings.globalize_path("res://../../tests/fixtures/save11/legacy-v1.txt")
	if not check(FileAccess.file_exists(src_legacy), "legacy-v1 fixture exists"):
		return
	var clean_src_dir := directory.path_join("clean-legacy-src")
	var staged_dir := directory.path_join("staged-legacy-work")
	DirAccess.make_dir_recursive_absolute(clean_src_dir)
	DirAccess.make_dir_recursive_absolute(staged_dir)
	var clean_copy := clean_src_dir.path_join("legacy-v1.txt")
	check(DirAccess.copy_absolute(src_legacy, clean_copy) == OK, "prepare clean source legacy dir")
	var before_files := DirAccess.get_files_at(clean_src_dir)
	before_files.sort()
	var staged_copy := staged_dir.path_join("legacy-v1.txt")
	check(DirAccess.copy_absolute(clean_copy, staged_copy) == OK, "stage legacy copy to temp work dir")
	var b: Object = ClassDB.instantiate("TideGameBridge")
	b.set_save_path(staged_copy)
	check(bool(b.load_game().get("ok", false)), "staged legacy-v1 loads cleanly")
	var after_files := DirAccess.get_files_at(clean_src_dir)
	after_files.sort()
	check(after_files == before_files, "source legacy directory stays 100% clean (no .bak written)")
	check(FileAccess.file_exists(staged_copy + ".pre-layout-s12.bak"), "migration backup written only inside staged temp dir")
	b = null

func mutate_save_text(base_text: String, year_override: int, day_override: int, ecology_text: String, bin_items: Array) -> String:
	var out: PackedStringArray = PackedStringArray()
	for line: String in base_text.split("\n"):
		if year_override > 0 and day_override > 0 and line.begins_with("year "):
			var fields: PackedStringArray = line.split(" ")
			if fields.size() >= 6:
				fields[1] = str(year_override)
				fields[3] = str(day_override)
				fields[5] = "360"
				line = " ".join(fields)
		elif not ecology_text.is_empty() and line.begins_with("money "):
			var fields: PackedStringArray = line.split(" ")
			if fields.size() >= 8:
				fields[5] = ecology_text
				line = " ".join(fields)
		elif not bin_items.is_empty() and line.begins_with("binx9 "):
			var fields: PackedStringArray = line.split(" ")
			if fields.size() >= 6:
				var slot_idx: int = int(fields[1])
				if slot_idx >= 0 and slot_idx < bin_items.size():
					var item_id: int = int(bin_items[slot_idx])
					fields[2] = str(item_id)
					fields[3] = "1"
					fields[4] = "0"
					fields[5] = "0"
					line = " ".join(fields)
		out.append(line)
	return "\n".join(out)

func write_text_file(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not check(f != null, "open edge fixture for write " + path.get_file()):
		return false
	f.store_string(text)
	f.close()
	return true

func test_v72_edge_cases() -> void:
	var slot := directory.path_join("v72-edges.txt")
	await create_main(slot, "", 0)
	check(bool(game.bridge.save_game().get("ok", false)), "edge baseline v12 save succeeds")
	var base_text: String = FileAccess.get_file_as_string(slot)
	check(base_text.begins_with("CHAOjian 12\nlayout_id 2\n"), "edge baseline uses CHAOjian 12 coastal format")

	# 1. Non-spring-tide day (Year 1 Day 4): both is_spring_tide and spring_tide_soon must be false.
	var non_spring_path := directory.path_join("non-spring-d4.txt")
	if write_text_file(non_spring_path, mutate_save_text(base_text, 1, 4, "", [])):
		game.bridge.set_save_path(non_spring_path)
		check(bool(game.bridge.load_game().get("ok", false)), "non-spring day 4 save loads")
		game._refresh()
		var s4: Dictionary = state()
		check(not bool(s4.get("is_spring_tide", true)), "Year 1 Day 4 is not a spring tide")
		check(not bool(s4.get("spring_tide_soon", true)), "Year 1 Day 4 has spring_tide_soon=false")
		check(not game.ui._tide_meta.text.contains("大潮"), "HUD tide meta omits spring tide badge on non-spring day")

	# 2. Year-boundary 3-day tide forecast rollover (day=111 -> 111,112,Y2D1; day=112 -> 112,Y2D1,Y2D2).
	var rollover_cases: Array = [
		{"day": 111, "expected": [[1, 111, "冬", 27], [1, 112, "冬", 28], [2, 1, "春", 1]]},
		{"day": 112, "expected": [[1, 112, "冬", 28], [2, 1, "春", 1], [2, 2, "春", 2]]},
	]
	for rc_raw: Variant in rollover_cases:
		var rc: Dictionary = rc_raw as Dictionary
		var d_num: int = int(rc.get("day", 111))
		var r_path := directory.path_join("rollover-d%d.txt" % d_num)
		if write_text_file(r_path, mutate_save_text(base_text, 1, d_num, "", [])):
			game.bridge.set_save_path(r_path)
			check(bool(game.bridge.load_game().get("ok", false)), "year-boundary day %d save loads" % d_num)
			var sr: Dictionary = state()
			var fc: Array = sr.get("tide_forecast", [])
			check(fc.size() == 3, "year-boundary day %d forecast has 3 entries" % d_num)
			var expected_rows: Array = rc.get("expected", [])
			for i in range(mini(fc.size(), expected_rows.size())):
				var entry: Dictionary = fc[i] as Dictionary
				var exp_row: Array = expected_rows[i] as Array
				check(int(entry.get("day_offset", -1)) == i, "rollover d%d offset %d" % [d_num, i])
				check(int(entry.get("year", -1)) == int(exp_row[0]) and int(entry.get("day", -1)) == int(exp_row[1]), "rollover d%d[%d] year/day matches" % [d_num, i])
				check(str(entry.get("season_name", "")) == str(exp_row[2]) and int(entry.get("season_day", -1)) == int(exp_row[3]), "rollover d%d[%d] season/day matches" % [d_num, i])
				var lh: float = float(entry.get("low_height", -1.0))
				check(is_finite(lh) and lh > 0.0 and lh < 1.0, "rollover d%d[%d] low_height valid" % [d_num, i])

	# 3. Ecology grade thresholds, exact bounds [0.0, 1.0], and out-of-range rejection.
	var eco_cases: Array = [
		["0.0", 0.0, 0, "偏弱"],
		["0.45", 0.45, 45, "平稳"],
		["0.65", 0.65, 65, "清润"],
		["0.85", 0.85, 85, "丰茂"],
		["1.0", 1.0, 100, "丰茂"],
	]
	for ec_raw: Variant in eco_cases:
		var ec: Array = ec_raw as Array
		var eco_str: String = str(ec[0])
		var eco_val: float = float(ec[1])
		var eco_pct: int = int(ec[2])
		var eco_grade: String = str(ec[3])
		var e_path := directory.path_join("eco-%s.txt" % eco_str)
		if write_text_file(e_path, mutate_save_text(base_text, -1, -1, eco_str, [])):
			game.bridge.set_save_path(e_path)
			check(bool(game.bridge.load_game().get("ok", false)), "valid ecology %s save loads" % eco_str)
			game._refresh()
			var se: Dictionary = state()
			check(is_equal_approx(float(se.get("ecology", -1.0)), eco_val), "ecology value matches %s" % eco_str)
			check(int(se.get("ecology_percent", -1)) == eco_pct, "ecology_percent matches %d" % eco_pct)
			check(str(se.get("ecology_grade", "")) == eco_grade, "ecology_grade matches %s" % eco_grade)
			check(game.ui._tide_meta.text.contains("%d%%" % eco_pct), "HUD tide meta updates to %d%%" % eco_pct)

	for bad_eco: String in ["-0.25", "1.25"]:
		var bad_path := directory.path_join("eco-bad-%s.txt" % bad_eco)
		if write_text_file(bad_path, mutate_save_text(base_text, -1, -1, bad_eco, [])):
			var before_eco: float = float(state().get("ecology", -1.0))
			game.bridge.set_save_path(bad_path)
			check(not bool(game.bridge.load_game().get("ok", true)), "out-of-range ecology %s rejected" % bad_eco)
			check(is_equal_approx(float(state().get("ecology", -2.0)), before_eco), "rejected ecology %s preserves prior world" % bad_eco)

	# 4. >8 shipped items ledger overflow check (10 distinct items in shipping bin).
	var overflow_ids: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
	var overflow_path := directory.path_join("bin-overflow-10.txt")
	if write_text_file(overflow_path, mutate_save_text(base_text, 1, 1, "", overflow_ids)):
		game.bridge.set_save_path(overflow_path)
		check(bool(game.bridge.load_game().get("ok", false)), "10-item shipping bin fixture loads")
		game._refresh()
		check(int(state().get("shipping_count", 0)) == 10, "shipping bin contains 10 distinct items")
		var money_before: int = int(state().get("money", 0))
		if walk(place("home")):
			await tap(KEY_E)
			if walk(place("bed")):
				await tap(KEY_E)
				await tap(KEY_1)
				var report: Dictionary = state().get("last_bin_settlement", {})
				var entries: Array = report.get("entries", [])
				var earned: int = int(report.get("total_earned", 0))
				check(int(report.get("settle_day", -1)) == 1, "overflow settlement settle_day matches")
				check(int(report.get("total_items", -1)) == 10, "overflow settlement total_items == 10")
				check(entries.size() == 10, "overflow settlement retains all 10 distinct item rows")
				var sum_sub := 0
				for raw_entry: Variant in entries:
					var e: Dictionary = raw_entry as Dictionary
					sum_sub += int(e.get("subtotal", 0))
				check(earned > 0 and sum_sub == earned and earned == int(state().get("money", 0)) - money_before, "overflow settlement totals match exact money credit")
				check(game.ui._day_summary_panel.visible, "overflow morning summary panel visible")
				var body: String = game.ui._day_summary_body.text
				check(body.contains("昨日出货账单") and body.contains("蛤蜊") and body.contains("牡蛎"), "overflow morning summary lists first through tenth shipped item")
				check(is_instance_valid(game.ui._day_summary_scroll) and is_equal_approx(game.ui._day_summary_scroll.custom_minimum_size.y, 210.0), "overflow morning summary clamps scroll container height cleanly")
	destroy_main()

func run() -> void:
	create_timer(60).timeout.connect(func() -> void:
		printerr("V72_FEATURES_FAIL: bounded timeout")
		quit(3))
	directory = OS.get_cache_dir().path_join("moc-v72-features-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(directory)
	await test_feature_a_tide_and_ecology()
	await test_feature_b_shipping_ledger_and_autosave()
	test_save11_staged_hygiene()
	await test_v72_edge_cases()
	var deadline := Time.get_ticks_usec() + 500_000
	while Time.get_ticks_usec() < deadline:
		await process_frame
	print("V72_FEATURES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
