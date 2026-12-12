extends SceneTree
## Round 4 cloud-rendered playable E2E, UI layout audit, and save-overwrite protection suite.
## Runs under Xvfb + Mesa OpenGL3 (capturing 01..11 PNGs) or --headless (layout + logic assertions).

var game: Node2D
var checks := 0
var failures := 0
var tmp_dir := ""
var shot_dir := ""
var save_path := ""
var audio_cfg := ""
var gameplay_cfg := ""


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("ROUND4_E2E_FAIL: ", label)
	return ok


func _state() -> Dictionary:
	return game.bridge.snapshot()


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _tap(code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await process_frame


func _capture(filename: String) -> void:
	await _wait_frames(3)
	if DisplayServer.get_name() == "headless":
		return
	var img: Image = root.get_texture().get_image()
	if not check(img != null and not img.is_empty(), "capture non-empty image " + filename):
		return
	var out_path: String = shot_dir.path_join(filename)
	var err: Error = img.save_png(out_path)
	check(err == OK, "save PNG " + filename)
	print("R4_SHOT ", filename, " size=", img.get_size())


func _collect_visible_controls(node: Node, out: Array[Control]) -> void:
	if node is Control:
		var c: Control = node as Control
		if not c.visible:
			return
		out.append(c)
	for child: Node in node.get_children():
		_collect_visible_controls(child, out)


func _audit_ui(tag: String, allow_scroll_clip: bool = true) -> Dictionary:
	var vp_rect: Rect2 = root.get_visible_rect()
	var oob := 0
	var clipped := 0
	var ctrls: Array[Control] = []
	if is_instance_valid(game) and is_instance_valid(game.ui):
		_collect_visible_controls(game.ui, ctrls)
	for c: Control in ctrls:
		if c.size.x <= 0.5 or c.size.y <= 0.5:
			continue
		if not c.position.is_finite() or not c.size.is_finite():
			oob += 1
			continue
		# Skip full-screen backdrops/layers and ScrollContainer inner children.
		if c == game.ui._root or c == game.ui._hud or c == game.ui._modal_layer or c == game.ui._progress_guard_layer:
			continue
		if c.name in ["CoastalInterface", "ProgressGuard", "TitleHarborBackdrop", "ProgressGuardShade", "NoteFeedbackShade"]:
			continue
		if c is ColorRect and c.size.x >= vp_rect.size.x - 4.0 and c.size.y >= vp_rect.size.y - 4.0:
			continue
		if allow_scroll_clip:
			var p: Node = c.get_parent()
			var in_scroll := false
			while p != null:
				if p is ScrollContainer:
					in_scroll = true
					break
				p = p.get_parent()
			if in_scroll:
				continue
		var r: Rect2 = c.get_global_rect()
		if r.position.x < -2.0 or r.position.y < -2.0 or r.end.x > vp_rect.size.x + 2.0 or r.end.y > vp_rect.size.y + 2.0:
			oob += 1
			printerr("UI_OOB [", tag, "] ", c.name, " (", c.get_class(), ") rect=", r, " vp=", vp_rect.size)
		if c is Label:
			var lbl: Label = c as Label
			if lbl.autowrap_mode != TextServer.AUTOWRAP_OFF and r.size.y > vp_rect.size.y + 2.0:
				clipped += 1
				printerr("UI_CLIP [", tag, "] ", lbl.name, " rect=", r, " text=", lbl.text.left(40))
	print("UI_AUDIT [", tag, "] vp=", vp_rect.size, " oob=", oob, " clipped=", clipped)
	return {"oob": oob, "clipped": clipped}


func _destroy_main() -> void:
	if is_instance_valid(game):
		if game.has_method("_shutdown_audio"):
			game.call("_shutdown_audio")
		var deadline := Time.get_ticks_usec() + 550000
		while Time.get_ticks_usec() < deadline:
			await process_frame
		game.queue_free()
		game = null
		await _wait_frames(3)


func _mount_main() -> void:
	await _destroy_main()
	var packed: PackedScene = load("res://Main.tscn")
	check(packed != null, "Main.tscn loads")
	game = packed.instantiate()
	game.save_path_override = save_path
	game.audio_settings_path_override = audio_cfg
	game.gameplay_settings_path_override = gameplay_cfg
	root.add_child(game)
	await _wait_frames(4)


func _place_pos(key: String) -> Vector2:
	for p: Variant in _state().get("places", []):
		if p is Dictionary and str((p as Dictionary).get("key", "")) == key:
			var pos: Variant = (p as Dictionary).get("pos", Vector2.ZERO)
			if pos is Vector2:
				return pos as Vector2
	check(false, "missing place " + key)
	return Vector2.ZERO


func _walk_to(goal: Vector2) -> bool:
	var path: Array = game.bridge.path_to(goal)
	if not check(not path.is_empty(), "path_to non-empty for " + str(goal)):
		return false
	for pt_v: Variant in path:
		if not (pt_v is Vector2):
			continue
		var pt: Vector2 = pt_v as Vector2
		var reached := false
		for _i: int in range(360):
			var used: float = game.bridge.move_towards(pt, 0.025)
			game.bridge.tick(0.025)
			if used < 0.025 - 0.000001:
				reached = true
				break
		if not reached:
			return false
	game.bridge.move(Vector2.ZERO, 0.025)
	game._refresh()
	await _wait_frames(2)
	return true


func _find_distinct_walkable(avoid: Vector2, min_dist: float) -> Vector2:
	var candidates: Array[Vector2] = [
		Vector2(103.2, 324.2),
		Vector2(128.0, 300.0),
		Vector2(210.0, 260.0),
		Vector2(300.0, 250.0),
		Vector2(160.0, 220.0),
		Vector2(250.0, 290.0),
	]
	for cand: Vector2 in candidates:
		if cand.distance_to(avoid) < min_dist:
			continue
		if game.bridge.can_walk(cand):
			var path: Array = game.bridge.path_to(cand)
			if not path.is_empty():
				return cand
	# Fallback scan near player.
	var p: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	for dx: int in range(-120, 121, 16):
		for dy: int in range(-80, 81, 16):
			var cand: Vector2 = p + Vector2(float(dx), float(dy))
			if cand.distance_to(avoid) >= min_dist and game.bridge.can_walk(cand):
				if not game.bridge.path_to(cand).is_empty():
					return cand
	return avoid


func _file_size(path: String) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var sz: int = f.get_length()
	f.close()
	return sz


func _find_label_with_text(node: Node, needle: String) -> Label:
	if node is Label and (node as Label).text == needle:
		return node as Label
	for child: Node in node.get_children():
		var found: Label = _find_label_with_text(child, needle)
		if found != null:
			return found
	return null


func _cleanup_tmp() -> void:
	if tmp_dir.is_empty() or not DirAccess.dir_exists_absolute(tmp_dir):
		return
	var da := DirAccess.open(tmp_dir)
	if da != null:
		da.list_dir_begin()
		var fn := da.get_next()
		while not fn.is_empty():
			if fn != "." and fn != "..":
				da.remove(fn)
			fn = da.get_next()
		da.list_dir_end()
	DirAccess.remove_absolute(tmp_dir)


func run() -> void:
	tmp_dir = OS.get_environment("MOC_R4_TMP_DIR")
	if tmp_dir.is_empty():
		tmp_dir = "/tmp/moc_r4_tmp_%d" % OS.get_process_id()
	shot_dir = OS.get_environment("MOC_R4_SHOT_DIR")
	if shot_dir.is_empty():
		shot_dir = "/tmp/moc_r4_shots"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	DirAccess.make_dir_recursive_absolute(shot_dir)
	save_path = tmp_dir.path_join("moc_r4_synth_save.txt")
	audio_cfg = tmp_dir.path_join("moc_r4_audio.cfg")
	gameplay_cfg = tmp_dir.path_join("moc_r4_gameplay.cfg")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	# 1. Fresh New Game -> Overworld (Shot 01).
	await _mount_main()
	if game._progress_kind == "startup":
		game._command("progress_choice", {"choice": "new_game"})
		await _wait_frames(4)
	check(str(_state().get("scene_key", "")) == "overworld", "01 starts in overworld")
	check(is_instance_valid(game.ui._objective_panel), "01 _objective_panel valid")
	var obj_h1: float = game.ui._objective_panel.size.y if is_instance_valid(game.ui._objective_panel) else 999.0
	print("R4_CHECK 01 _objective_panel.size=", game.ui._objective_panel.size)
	check(obj_h1 < 140.0, "01 P2-E2E-1 _objective_panel compact (<140px, got %.1f)" % obj_h1)
	var a01: Dictionary = _audit_ui("01_overworld")
	check(int(a01["oob"]) == 0 and int(a01["clipped"]) == 0, "01 UI audit 0 oob / 0 clipped")
	await _capture("01_r4_new_game_overworld_1280x720.png")

	# 2. Walk to Home door + E interact into home, capture Shot 02, then exit back to overworld.
	var home_door: Vector2 = _place_pos("home")
	check(await _walk_to(home_door), "02 walked to home door")
	await _tap(KEY_E)
	await _wait_frames(4)
	check(str(_state().get("scene_key", "")) == "home", "02 entered home interior")
	var a02: Dictionary = _audit_ui("02_home")
	check(int(a02["oob"]) == 0 and int(a02["clipped"]) == 0, "02 home UI audit clean")
	await _capture("02_r4_interact_home_1280x720.png")
	# Player stands at indoor exit door on entry -> press E to exit back to overworld.
	await _tap(KEY_E)
	await _wait_frames(4)
	if str(_state().get("scene_key", "")) != "overworld":
		game.bridge.interact()
		game._refresh()
		await _wait_frames(4)
	check(str(_state().get("scene_key", "")) == "overworld", "02 exited back to overworld")

	# 3. Coastal Map + active toast (Shot 03): verify _notice clear of modal AND 0 map pill overlaps.
	game.ui.show_message("测试提示：海岸地图打开时横幅不得遮挡边框。")
	game.ui.show_map()
	await _wait_frames(4)
	var map_modal_rect: Rect2 = game.ui._active_modal_rect()
	var notice_rect_map: Rect2 = game.ui._notice.get_global_rect()
	check(map_modal_rect.has_area(), "03 map modal rect valid")
	if game.ui._notice.visible:
		check(not notice_rect_map.intersects(map_modal_rect), "03 P2-E2E-2 _notice clear of Coastal Map modal (notice=%s modal=%s)" % [str(notice_rect_map), str(map_modal_rect)])
	# Check ALL pairwise pill rects in CoastalMapView._c_pill_draws for 0 overlaps!
	var pills: Array = game.ui._map_view._c_pill_draws if is_instance_valid(game.ui._map_view) else []
	check(pills.size() >= 6, "03 CoastalMapView has rendered pills (count=%d)" % pills.size())
	var pill_overlaps := 0
	for i: int in range(pills.size()):
		var pi: Dictionary = pills[i] as Dictionary
		var ri: Rect2 = pi.get("rect", Rect2()) as Rect2
		for j: int in range(i + 1, pills.size()):
			var pj: Dictionary = pills[j] as Dictionary
			var rj: Rect2 = pj.get("rect", Rect2()) as Rect2
			if ri.intersects(rj):
				pill_overlaps += 1
				printerr("MAP_PILL_OVERLAP: '", pi.get("text", ""), "' ", ri, " vs '", pj.get("text", ""), "' ", rj)
	print("R4_CHECK 03 map_pills=", pills.size(), " pill_overlaps=", pill_overlaps)
	check(pill_overlaps == 0, "03 P2-E2E-3 0 CoastalMapView NPC/landmark pill overlaps")
	var a03: Dictionary = _audit_ui("03_coastal_map")
	check(int(a03["oob"]) == 0 and int(a03["clipped"]) == 0, "03 coastal map UI audit clean")
	await _capture("03_r4_coastal_map_1280x720.png")
	game.ui.close_modal()
	await _wait_frames(2)

	# 4. Bag modal + active toast (Shot 04): verify _notice clear of modal.
	game.ui.show_message("测试提示：背包打开时横幅也不得遮挡边框。")
	game.ui.open_bag()
	await _wait_frames(4)
	var bag_modal_rect: Rect2 = game.ui._active_modal_rect()
	var notice_rect_bag: Rect2 = game.ui._notice.get_global_rect()
	check(bag_modal_rect.has_area(), "04 bag modal rect valid")
	if game.ui._notice.visible:
		check(not notice_rect_bag.intersects(bag_modal_rect), "04 P2-E2E-2 _notice clear of Bag modal (notice=%s modal=%s)" % [str(notice_rect_bag), str(bag_modal_rect)])
	var a04: Dictionary = _audit_ui("04_bag_modal")
	check(int(a04["oob"]) == 0 and int(a04["clipped"]) == 0, "04 bag modal UI audit clean")
	await _capture("04_r4_bag_modal_1280x720.png")
	game.ui.close_modal()
	await _wait_frames(2)

	# 5. True independent logical viewport 960x540 (Shot 05).
	var prev_scale_mode: Window.ContentScaleMode = root.content_scale_mode
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(960, 540))
	root.size = Vector2i(960, 540)
	await _wait_frames(5)
	var vp960: Vector2 = root.get_visible_rect().size
	print("R4_CHECK 05 independent_vp=", vp960)
	check(vp960 == Vector2(960, 540), "05 true independent logical viewport is 960x540 (got %s)" % str(vp960))
	if is_instance_valid(game.ui._season_crest) and game.ui._season_crest.visible and is_instance_valid(game.ui._date) and game.ui._date.visible:
		check(not game.ui._season_crest.get_global_rect().intersects(game.ui._date.get_global_rect()), "05 960x540 crest/date non-overlap")
	var a05: Dictionary = _audit_ui("05_vp_960x540")
	check(int(a05["oob"]) == 0 and int(a05["clipped"]) == 0, "05 960x540 UI audit 0 oob / 0 clipped")
	await _capture("05_r4_independent_viewport_960x540.png")
	# Restore 1280x720 + CANVAS_ITEMS.
	root.content_scale_mode = prev_scale_mode
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	await _wait_frames(4)

	# 6. Move to distinct position, select hotbar slot 1, write OLD_SAVE (Shot 06).
	var spawn_pos: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	var old_target: Vector2 = _find_distinct_walkable(spawn_pos, 35.0)
	check(await _walk_to(old_target), "06 walked to distinct OLD_SAVE pos " + str(old_target))
	game.bridge.select_hotbar(1)
	game._refresh()
	await _wait_frames(2)
	game._command("save", {})
	await _wait_frames(4)
	check(FileAccess.file_exists(save_path), "06 OLD_SAVE file written")
	var old_st: Dictionary = _state()
	var old_pos: Vector2 = old_st.get("player", Vector2.ZERO) as Vector2
	var old_day: int = int(old_st.get("day", -1))
	var old_min: float = float(old_st.get("minute", -1.0))
	var old_money: int = int(old_st.get("money", -1))
	var old_hotbar: int = int(old_st.get("hotbar", -1))
	var old_bytes: int = _file_size(save_path)
	var old_sha256: String = FileAccess.get_sha256(save_path)
	check(old_bytes > 100 and not old_sha256.is_empty(), "06 OLD_SAVE non-empty & hashed")
	check(old_hotbar == 1, "06 OLD_SAVE hotbar == 1")
	print("R4_OLD_SAVE bytes=", old_bytes, " sha256=", old_sha256, " pos=", old_pos, " day=", old_day, " min=", old_min, " money=", old_money, " hotbar=", old_hotbar)
	await _capture("06_r4_old_save_written_1280x720.png")

	# 7. Startup screen with OLD_SAVE (Shot 07): copy, detail height <= 72, mouse_filter checks.
	await _mount_main()
	check(game._progress_kind == "startup", "07 fresh instance opens startup guard")
	var expected_copy := "已找到存档。开始新生活后，保存时才会询问是否覆盖。"
	var detail_lbl: Label = _find_label_with_text(game.ui._progress_guard_layer, expected_copy)
	check(detail_lbl != null, "07 P2-E2E-4 exact 25-char startup description copy found")
	if detail_lbl != null:
		print("R4_CHECK 07 detail.size=", detail_lbl.size, " mouse_filter=", detail_lbl.mouse_filter)
		check(detail_lbl.size.y <= 72.5, "07 P2-E2E-4 detail Label height <= 72px (got %.1f)" % detail_lbl.size.y)
		check(detail_lbl.mouse_filter == Control.MOUSE_FILTER_IGNORE, "07 detail Label mouse_filter == MOUSE_FILTER_IGNORE")
	var backdrop_node: Node = game.ui._progress_guard_layer.get_node_or_null("TitleHarborBackdrop")
	var shade_node: Node = game.ui._progress_guard_layer.get_node_or_null("ProgressGuardShade")
	check(backdrop_node is Control and (backdrop_node as Control).mouse_filter == Control.MOUSE_FILTER_STOP, "07 backdrop mouse_filter == MOUSE_FILTER_STOP")
	check(shade_node is Control and (shade_node as Control).mouse_filter == Control.MOUSE_FILTER_STOP, "07 veil mouse_filter == MOUSE_FILTER_STOP")
	var a07: Dictionary = _audit_ui("07_startup_title")
	check(int(a07["oob"]) == 0 and int(a07["clipped"]) == 0, "07 startup title UI audit 0 oob / 0 clipped")
	await _capture("07_r4_startup_title_1280x720.png")

	# 8. Click new_game -> OLD_SAVE byte-for-byte unchanged!
	game._command("progress_choice", {"choice": "new_game"})
	await _wait_frames(4)
	check(game._progress_kind.is_empty() and str(_state().get("scene_key", "")) == "overworld", "08 entered active new overworld")
	var sha_after_new: String = FileAccess.get_sha256(save_path)
	check(sha_after_new == old_sha256, "08 OLD_SAVE SHA-256 unchanged after new_game")

	# 9. Move to distinct position (>25px from old_pos) -> request save -> overwrite guard opens, OLD_SAVE unchanged! (Shot 08)
	var new_target: Vector2 = _find_distinct_walkable(old_pos, 30.0)
	check(await _walk_to(new_target), "08 walked new-game player to distinct pos " + str(new_target))
	var moved_new_pos: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	check(moved_new_pos.distance_to(old_pos) > 25.0, "08 new-game player dist > 25px from old_pos (dist=%.1f)" % moved_new_pos.distance_to(old_pos))
	game._command("save", {})
	await _wait_frames(4)
	check(game.ui.progress_guard_kind() == "overwrite", "08 first save in new_game triggers overwrite confirmation")
	var sha_on_overwrite_prompt: String = FileAccess.get_sha256(save_path)
	check(sha_on_overwrite_prompt == old_sha256, "08 OLD_SAVE SHA-256 STILL identical when overwrite prompt opens")
	var a08: Dictionary = _audit_ui("08_overwrite_guard")
	check(int(a08["oob"]) == 0 and int(a08["clipped"]) == 0, "08 overwrite guard UI audit clean")
	await _capture("08_r4_overwrite_guard_1280x720.png")

	# 10. Cancel overwrite -> dialog closes, OLD_SAVE STILL unchanged!
	game._command("progress_choice", {"choice": "cancel"})
	await _wait_frames(3)
	check(game.ui.progress_guard_kind().is_empty(), "08 cancel closes overwrite guard")
	var sha_after_cancel: String = FileAccess.get_sha256(save_path)
	check(sha_after_cancel == old_sha256, "08 OLD_SAVE SHA-256 STILL identical after cancel")

	# 11. Destroy & reopen fresh Main -> continue -> OLD_SAVE reloads intact! (Shot 09)
	await _mount_main()
	check(game._progress_kind == "startup", "09 reopened startup guard")
	game._command("progress_choice", {"choice": "continue"})
	await _wait_frames(4)
	var rel_st: Dictionary = _state()
	var rel_pos: Vector2 = rel_st.get("player", Vector2.ZERO) as Vector2
	check(rel_pos.distance_to(old_pos) < 0.5, "09 OLD_SAVE reloaded exact pos (err=%.3f)" % rel_pos.distance_to(old_pos))
	check(int(rel_st.get("day", -1)) == old_day, "09 OLD_SAVE exact day")
	check(int(rel_st.get("money", -1)) == old_money, "09 OLD_SAVE exact money")
	check(int(rel_st.get("hotbar", -1)) == old_hotbar, "09 OLD_SAVE exact hotbar")
	var obj_h9: float = game.ui._objective_panel.size.y if is_instance_valid(game.ui._objective_panel) else 999.0
	print("R4_CHECK 09 reloaded _objective_panel.size=", game.ui._objective_panel.size)
	check(obj_h9 < 140.0, "09 P2-E2E-1 reloaded _objective_panel compact (<140px, got %.1f)" % obj_h9)
	var a09: Dictionary = _audit_ui("09_old_save_reloaded")
	check(int(a09["oob"]) == 0 and int(a09["clipped"]) == 0, "09 reloaded UI audit clean")
	await _capture("09_r4_old_save_reloaded_after_cancel_1280x720.png")

	# 12. Start new_game -> move to distinct NEW pos -> save -> confirm_overwrite -> SHA changes -> reopen & continue loads NEW pos! (Shot 10)
	await _mount_main()
	game._command("progress_choice", {"choice": "new_game"})
	await _wait_frames(4)
	var confirmed_target: Vector2 = _find_distinct_walkable(old_pos, 30.0)
	check(await _walk_to(confirmed_target), "10 walked to NEW confirmed pos " + str(confirmed_target))
	var expected_new_pos: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	check(expected_new_pos.distance_to(old_pos) > 25.0, "10 NEW confirmed pos distinct from old_pos")
	game._command("save", {})
	await _wait_frames(3)
	check(game.ui.progress_guard_kind() == "overwrite", "10 overwrite guard opens before confirm_overwrite")
	game._command("progress_choice", {"choice": "confirm_overwrite"})
	await _wait_frames(4)
	var new_sha256: String = FileAccess.get_sha256(save_path)
	var new_bytes: int = _file_size(save_path)
	check(new_sha256 != old_sha256 and new_bytes > 100, "10 confirmed overwrite updates save SHA-256")
	print("R4_NEW_SAVE bytes=", new_bytes, " sha256=", new_sha256, " pos=", expected_new_pos)

	await _mount_main()
	game._command("progress_choice", {"choice": "continue"})
	await _wait_frames(4)
	var rel_new_pos: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	check(rel_new_pos.distance_to(expected_new_pos) < 0.5, "10 confirmed NEW save reloads exact pos (err=%.3f)" % rel_new_pos.distance_to(expected_new_pos))
	var a10: Dictionary = _audit_ui("10_confirmed_overwrite_reloaded")
	check(int(a10["oob"]) == 0 and int(a10["clipped"]) == 0, "10 confirmed overwrite UI audit clean")
	await _capture("10_r4_confirmed_overwrite_reloaded_1280x720.png")

	# 13. Pause menu interactive UI panel (Shot 11).
	game.ui.show_pause()
	await _wait_frames(4)
	var a11: Dictionary = _audit_ui("11_pause_menu")
	check(int(a11["oob"]) == 0 and int(a11["clipped"]) == 0, "11 pause menu UI audit clean")
	await _capture("11_r4_pause_or_dialog_1280x720.png")
	game.ui.close_modal()
	await _wait_frames(2)

	await _destroy_main()
	_cleanup_tmp()
	if failures != 0:
		printerr("ROUND4_E2E_SUMMARY checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("ROUND4_E2E_OK checks=%d failures=0" % checks)
	quit(0)
