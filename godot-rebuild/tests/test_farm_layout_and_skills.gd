extends SceneTree
## Verifies opening farm layout selection, skill profession/reset Bridge & UI
## hooks, C++ ground rasterizer output, and snapshot reference caching.
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FARM_SKILL_FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var bridge := TideGameBridge.new()
	var save_path := OS.get_cache_dir().path_join("moc-farm-skill-test-%d-%d.txt" % [OS.get_process_id(), Time.get_ticks_usec()])
	bridge.set_save_path(save_path)

	# 1. Farm layouts catalogue & validation
	var layouts: Array = bridge.farm_layouts()
	check(layouts.size() == 7, "7 farm layouts exposed from Core")
	check(str(layouts[0].get("name", "")) == "标准农场" and bool(layouts[0].get("allows_sprinkler", false)), "Standard layout allows sprinkler")
	check(str(layouts[6].get("name", "")) == "海滩农场" and not bool(layouts[6].get("allows_sprinkler", true)), "Beach layout disables sprinkler")
	check(not bool(bridge.new_game_with_layout(20261106, -1).get("ok", true)), "Reject negative layout")
	check(not bool(bridge.new_game_with_layout(20261106, 7).get("ok", true)), "Reject out-of-range layout")

	# 2. Starting with Beach layout & save/load round-trip
	var started: Dictionary = bridge.new_game_with_layout(20261106, 6)
	check(bool(started.get("ok", false)), "Start new game with Beach layout")
	var snap1: Dictionary = bridge.frame_snapshot()
	check(int(snap1.get("farm_layout", -1)) == 6, "Snapshot reports Beach layout id")
	check(str(snap1.get("farm_layout_name", "")) == "海滩农场", "Snapshot reports Beach layout name")
	check(not bool(snap1.get("farm_allows_sprinkler", true)), "Snapshot reports Beach sprinkler restriction")
	check(bool(bridge.save_game().get("ok", false)), "Save Beach layout game")
	bridge.new_game_with_layout(20261106, 0)
	check(int(bridge.frame_snapshot().get("farm_layout", -1)) == 0, "Reset to Standard layout")
	var loaded: Dictionary = bridge.load_game()
	check(bool(loaded.get("ok", false)), "Reload saved Beach layout game")
	check(int(bridge.frame_snapshot().get("farm_layout", -1)) == 6, "Reloaded save preserves Beach layout")

	# 3. Snapshot cache reference reuse (zero-copy across identical frames)
	var a: Dictionary = bridge.frame_snapshot()
	var b: Dictionary = bridge.frame_snapshot()
	check(is_same(a["inventory"], b["inventory"]), "Inventory array cached across identical frames")
	check(is_same(a["farm"], b["farm"]), "Farm array cached across identical frames")
	check(is_same(a["npcs"], b["npcs"]), "NPCs array cached across identical frames")
	check(is_same(a["machines"], b["machines"]), "Machines array cached across identical frames")
	check(is_same(a["places"], b["places"]), "Places array cached across identical frames")
	check(is_same(a["layout_geometry"], b["layout_geometry"]), "Layout geometry cached across identical frames")
	check(is_same(a["fishing"], b["fishing"]), "Idle fishing dict cached across identical frames")
	check(is_same(a["husbandry"], b["husbandry"]), "Husbandry dict cached across identical frames")

	# 4. C++ coastal ground generator speed & output dimensions
	var noise := FastNoiseLite.new()
	noise.seed = 20261106
	noise.frequency = 0.018
	var noise_bytes: PackedByteArray = noise.get_image(1280, 720, false, false).get_data()
	var edge_ys := PackedFloat32Array(); edge_ys.resize(1280); edge_ys.fill(200.0)
	var pal := PackedByteArray(); pal.resize(42); pal.fill(120)
	var t0 := Time.get_ticks_usec()
	var rgb: PackedByteArray = TideGameBridge.generate_coastal_ground_rgb8(20261106, 0, 200.0, noise_bytes, edge_ys, pal)
	var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	check(rgb.size() == 1280 * 720 * 3, "Coastal ground RGB8 has exact 1280x720x3 size")
	check(dt_ms < 250.0, "Coastal ground C++ rasterizer runs fast (%.1f ms)" % dt_ms)

	# 5. Skills & Profession Bridge API
	var skills: Dictionary = bridge.skills_data()
	check((skills.get("skills", []) as Array).size() == 5, "5 Core skills exposed")
	check(int(skills.get("reset_cost", 0)) == 10000, "Initial skill reset cost is 10000")
	check(not bool(skills.get("has_pending", true)), "Fresh game has no pending profession")
	var bad_prof: Dictionary = bridge.choose_profession(0, false, 1)
	check(not bool(bad_prof.get("ok", true)), "Cannot choose Lv5 profession at Lv0")
	var bad_reset: Dictionary = bridge.reset_skills()
	check(not bool(bad_reset.get("ok", true)), "Cannot reset skills without 10000 gold")

	# 6. UI integration: P opens skills modal; restart confirm switches farm layout
	var packed := load("res://Main.tscn") as PackedScene
	var game: Node2D = packed.instantiate()
	var ui_save := OS.get_cache_dir().path_join("moc-farm-skill-ui-%d-%d.txt" % [OS.get_process_id(), Time.get_ticks_usec()])
	game.save_path_override = ui_save
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.ui._farm_layout_choice = 0
	game.ui.show_restart_confirm()
	check(game.ui.modal_kind() == "restart", "Restart modal opens")
	game.ui._step_farm_layout(6)
	check(game.ui._farm_layout_choice == 6, "Layout switcher steps to Beach (6)")
	game._command("new_game", {"farm_layout": game.ui._farm_layout_choice})
	check(int(game.state.get("farm_layout", -1)) == 6, "Main new_game command applies chosen farm layout")
	game._command("skills", {})
	check(game.ui.modal_kind() == "skills", "Skills modal opens cleanly")
	game.ui.close_modal()
	check(game.ui.modal_kind() == "", "Skills modal closes cleanly")

	# Cleanup temp files & audio resources cleanly before exit
	if FileAccess.file_exists(save_path): DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(ui_save): DirAccess.remove_absolute(ui_save)
	if is_instance_valid(game.get("_audio_director")):
		game._audio_director.shutdown()
	root.remove_child(game)
	game.free()
	noise = null
	bridge = null
	await process_frame
	print("FARM_SKILL_PERF checks=", checks, " failures=", failures, " ground_ms=", snappedf(dt_ms, 0.1))
	quit(1 if failures else 0)
