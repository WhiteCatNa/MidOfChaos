extends SceneTree
## Opt30 multi-modal cloud-rendered visual & playable E2E suite.
## Covers gameplay modals, world-space floating popup legibility, dusk/night
## AtmosphereLayer shader lighting, and independent logical viewports (960x540 & 1920x1080).
## Zero hardcoded tree/NPC/prop coordinates, zero local user paths, isolated /tmp/ save only.

var game: Node2D
var checks: int = 0
var failures: int = 0
var tmp_dir: String = ""
var shot_dir: String = ""
var save_path: String = ""
var audio_cfg: String = ""
var gameplay_cfg: String = ""

const MARRY_NPC_NAMES: Array[String] = [
	"阿珍", "小周", "阿吉", "阿海", "阿陈", "阿林", "阿强", "阿梅", "小云", "阿山", "阿禾", "画师"
]


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("OPT30_E2E_FAIL: ", label)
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
	ev = ev.duplicate() as InputEventKey
	ev.pressed = false
	Input.parse_input_event(ev)
	await process_frame


func _grab_frame() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var tex: ViewportTexture = root.get_texture()
	if tex == null:
		return null
	return tex.get_image()


func _capture(filename: String) -> Image:
	await _wait_frames(4)
	if DisplayServer.get_name() == "headless":
		return null
	var img: Image = _grab_frame()
	if not check(img != null and not img.is_empty(), "capture non-empty image " + filename):
		return null
	var out_path: String = shot_dir.path_join(filename)
	var err: Error = img.save_png(out_path)
	check(err == OK, "save PNG " + filename)
	print("OPT30_SHOT ", filename, " size=", img.get_size())
	return img


func _mean_luma(img: Image, region: Rect2i = Rect2i()) -> float:
	if img == null or img.is_empty():
		return -1.0
	var w: int = img.get_width()
	var h: int = img.get_height()
	var x0: int = clampi(region.position.x, 0, w - 1) if region.has_area() else 0
	var y0: int = clampi(region.position.y, 0, h - 1) if region.has_area() else 0
	var x1: int = clampi(region.end.x, x0 + 1, w) if region.has_area() else w
	var y1: int = clampi(region.end.y, y0 + 1, h) if region.has_area() else h
	var step_x: int = maxi(1, (x1 - x0) / 64)
	var step_y: int = maxi(1, (y1 - y0) / 36)
	var sum: float = 0.0
	var count: int = 0
	var y: int = y0
	while y < y1:
		var x: int = x0
		while x < x1:
			var col: Color = img.get_pixel(x, y)
			sum += col.r * 0.2126 + col.g * 0.7152 + col.b * 0.0722
			count += 1
			x += step_x
		y += step_y
	return sum / float(maxi(1, count))


func _region_luma_span(img: Image, region: Rect2i) -> float:
	if img == null or img.is_empty() or not region.has_area():
		return -1.0
	var w: int = img.get_width()
	var h: int = img.get_height()
	var x0: int = clampi(region.position.x, 0, w - 1)
	var y0: int = clampi(region.position.y, 0, h - 1)
	var x1: int = clampi(region.end.x, x0 + 1, w)
	var y1: int = clampi(region.end.y, y0 + 1, h)
	var lo: float = 1.0
	var hi: float = 0.0
	var y: int = y0
	while y < y1:
		var x: int = x0
		while x < x1:
			var col: Color = img.get_pixel(x, y)
			var luma: float = col.r * 0.2126 + col.g * 0.7152 + col.b * 0.0722
			if luma < lo:
				lo = luma
			if luma > hi:
				hi = luma
			x += 2
		y += 2
	return hi - lo


func _collect_visible_controls(node: Node, out: Array[Control]) -> void:
	if node is Control:
		var c: Control = node as Control
		if not c.visible:
			return
		out.append(c)
	for child: Node in node.get_children():
		_collect_visible_controls(child, out)


func _inside_scroll(c: Control) -> bool:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _modal_global_rect() -> Rect2:
	var combined := Rect2()
	var has_any: bool = false
	if is_instance_valid(game) and is_instance_valid(game.ui) and is_instance_valid(game.ui._modal_layer):
		for child: Node in game.ui._modal_layer.get_children():
			if child is Control and (child as Control).visible:
				var r: Rect2 = (child as Control).get_global_rect()
				if r.size.x > 0.5 and r.size.y > 0.5:
					combined = r if not has_any else combined.merge(r)
					has_any = true
	return combined


func _audit_ui(tag: String, check_notice_clear: bool = true) -> Dictionary:
	var vp_rect: Rect2 = root.get_visible_rect()
	var oob: int = 0
	var clipped: int = 0
	var btn_overlaps: int = 0
	var notice_overlap: int = 0
	var ctrls: Array[Control] = []
	if is_instance_valid(game) and is_instance_valid(game.ui):
		_collect_visible_controls(game.ui, ctrls)
	var modal_buttons: Array[Button] = []
	for c: Control in ctrls:
		if c.size.x <= 0.5 or c.size.y <= 0.5:
			continue
		if not c.position.is_finite() or not c.size.is_finite():
			oob += 1
			continue
		if c == game.ui._root or c == game.ui._hud or c == game.ui._modal_layer or c == game.ui._progress_guard_layer:
			continue
		if c.name in ["CoastalInterface", "ProgressGuard", "TitleHarborBackdrop", "ProgressGuardShade", "NoteFeedbackShade"]:
			continue
		if c is ColorRect and c.size.x >= vp_rect.size.x - 4.0 and c.size.y >= vp_rect.size.y - 4.0:
			continue
		var in_scroll: bool = _inside_scroll(c)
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
			elif lbl.autowrap_mode != TextServer.AUTOWRAP_OFF and not lbl.clip_text and lbl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
				var total_lines: int = lbl.get_line_count()
				var vis_lines: int = lbl.get_visible_line_count()
				if total_lines > 0 and vis_lines < total_lines:
					clipped += 1
					printerr("UI_LINE_CLIP [", tag, "] ", lbl.name, " vis=", vis_lines, "/", total_lines, " rect=", r, " text=", lbl.text.left(40))
		if c is Button and is_instance_valid(game.ui._modal_layer) and game.ui._modal_layer.is_ancestor_of(c):
			modal_buttons.append(c as Button)
	for i: int in range(modal_buttons.size()):
		var bi: Button = modal_buttons[i]
		var ri: Rect2 = bi.get_global_rect()
		for j: int in range(i + 1, modal_buttons.size()):
			var bj: Button = modal_buttons[j]
			if bi.is_ancestor_of(bj) or bj.is_ancestor_of(bi):
				continue
			var rj: Rect2 = bj.get_global_rect()
			var inter: Rect2 = ri.intersection(rj)
			if inter.size.x > 1.5 and inter.size.y > 1.5:
				btn_overlaps += 1
				printerr("UI_BTN_OVERLAP [", tag, "] '", bi.text, "' ", ri, " vs '", bj.text, "' ", rj)
	if check_notice_clear and is_instance_valid(game.ui._notice) and game.ui._notice.visible and game.ui.is_modal_open():
		var mr: Rect2 = _modal_global_rect()
		var nr: Rect2 = game.ui._notice.get_global_rect()
		var ninter: Rect2 = nr.intersection(mr)
		if mr.has_area() and ninter.size.x > 1.0 and ninter.size.y > 1.0:
			notice_overlap += 1
			printerr("UI_NOTICE_OVERLAP [", tag, "] notice=", nr, " modal=", mr)
	print("UI_AUDIT [", tag, "] vp=", vp_rect.size, " oob=", oob, " clipped=", clipped, " btn_overlaps=", btn_overlaps, " notice_overlap=", notice_overlap)
	return {"oob": oob, "clipped": clipped, "btn_overlaps": btn_overlaps, "notice_overlap": notice_overlap}


func _assert_audit_clean(tag: String, res: Dictionary) -> void:
	check(
		int(res["oob"]) == 0 and int(res["clipped"]) == 0 and int(res["btn_overlaps"]) == 0 and int(res["notice_overlap"]) == 0,
		"UI audit clean [" + tag + "] " + str(res)
	)


func _destroy_main() -> void:
	if is_instance_valid(game):
		if game.has_method("_shutdown_audio"):
			game.call("_shutdown_audio")
		var deadline: int = Time.get_ticks_usec() + 550000
		while Time.get_ticks_usec() < deadline:
			await process_frame
		game.queue_free()
		game = null
		await _wait_frames(3)


func _mount_main() -> void:
	await _destroy_main()
	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	check(packed != null, "Main.tscn loads")
	game = packed.instantiate() as Node2D
	game.save_path_override = save_path
	game.audio_settings_path_override = audio_cfg
	game.gameplay_settings_path_override = gameplay_cfg
	root.add_child(game)
	await _wait_frames(4)


func _place_pos(key: String) -> Vector2:
	for p_v: Variant in _state().get("places", []):
		if p_v is Dictionary and str((p_v as Dictionary).get("key", "")) == key:
			var pos: Variant = (p_v as Dictionary).get("pos", Vector2.ZERO)
			if pos is Vector2:
				return pos as Vector2
	check(false, "missing place " + key)
	return Vector2.ZERO


func _walk_to(goal: Vector2) -> bool:
	var path: Array = game.bridge.path_to(goal)
	if path.is_empty():
		return false
	for pt_v: Variant in path:
		if not (pt_v is Vector2):
			continue
		var pt: Vector2 = pt_v as Vector2
		var reached: bool = false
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


func _walk_near(goal: Vector2, radii: PackedFloat32Array = PackedFloat32Array([6.0, 10.0, 13.0])) -> bool:
	if await _walk_to(goal):
		return true
	var dirs: Array[Vector2] = [
		Vector2(0.0, 1.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0),
		Vector2(0.707, 0.707), Vector2(-0.707, 0.707), Vector2(0.707, -0.707), Vector2(-0.707, -0.707),
	]
	for rad: float in radii:
		for d: Vector2 in dirs:
			var cand: Vector2 = goal + d * rad
			if game.bridge.can_walk(cand) and not game.bridge.path_to(cand).is_empty():
				if await _walk_to(cand):
					return true
	return false


func _enter_place(place_key: String, expected_scene: String) -> bool:
	var door: Vector2 = _place_pos(place_key)
	if not await _walk_near(door):
		return false
	await _tap(KEY_E)
	await _wait_frames(4)
	if str(_state().get("scene_key", "")) != expected_scene:
		game._apply_result(game._interact_with_audio())
		await _wait_frames(4)
	return str(_state().get("scene_key", "")) == expected_scene


func _exit_to_overworld() -> bool:
	if str(_state().get("scene_key", "")) == "overworld":
		return true
	var door: Vector2 = _place_pos("interior_door")
	if not await _walk_near(door):
		return false
	await _tap(KEY_E)
	await _wait_frames(4)
	if str(_state().get("scene_key", "")) != "overworld":
		game._apply_result(game._interact_with_audio())
		await _wait_frames(4)
	return str(_state().get("scene_key", "")) == "overworld"


func _find_interior_prompt_pos(title_needle: String) -> Vector2:
	for y: int in range(20, 96, 6):
		for x: int in range(16, 148, 6):
			var pt := Vector2(float(x), float(y))
			var q: Variant = game.bridge.query_at(pt)
			if q is Dictionary and str((q as Dictionary).get("title", "")) == title_needle:
				var p: Variant = (q as Dictionary).get("pos", pt)
				if p is Vector2 and (p as Vector2).is_finite():
					return p as Vector2
				return pt
	return Vector2.INF


func _find_portrait_rect(node: Node) -> TextureRect:
	if node is TextureRect:
		var tr: TextureRect = node as TextureRect
		if tr.visible and tr.texture != null:
			return tr
	for child: Node in node.get_children():
		var found: TextureRect = _find_portrait_rect(child)
		if found != null:
			return found
	return null


func _approach_and_talk_npc() -> Dictionary:
	var npcs_raw: Array = _state().get("npcs", []) as Array
	var ordered: Array[Dictionary] = []
	for item_v: Variant in npcs_raw:
		if item_v is Dictionary and MARRY_NPC_NAMES.has(str((item_v as Dictionary).get("name", ""))):
			ordered.append(item_v as Dictionary)
	for item_v: Variant in npcs_raw:
		if item_v is Dictionary and not MARRY_NPC_NAMES.has(str((item_v as Dictionary).get("name", ""))):
			ordered.append(item_v as Dictionary)
	for cand: Dictionary in ordered:
		var target_name: String = str(cand.get("name", ""))
		if target_name.is_empty():
			continue
		for _attempt: int in range(3):
			var cur_pos: Vector2 = Vector2.INF
			for live_v: Variant in _state().get("npcs", []):
				if live_v is Dictionary and str((live_v as Dictionary).get("name", "")) == target_name:
					var lp: Variant = (live_v as Dictionary).get("pos")
					if lp is Vector2:
						cur_pos = lp as Vector2
					break
			if not cur_pos.is_finite():
				break
			if not await _walk_near(cur_pos, PackedFloat32Array([6.0, 10.0, 13.0])):
				break
			await _tap(KEY_E)
			await _wait_frames(3)
			if game.ui.modal_kind() == "dialog" and str(game.ui._dialog.get("name", "")) == target_name:
				return game.ui._dialog.duplicate(true)
			if game.ui.is_modal_open():
				game.ui.close_modal()
				await _wait_frames(2)
	return {}


func _advance_to_minute(target_min: float) -> float:
	var guard: int = 0
	var start_day: int = int(_state().get("day", 1))
	while guard < 12000:
		var st: Dictionary = _state()
		var cur_min: float = float(st.get("minute", 0.0))
		var cur_day: int = int(st.get("day", start_day))
		if cur_day != start_day or cur_min >= target_min:
			break
		game.bridge.tick(0.05)
		guard += 1
	game._refresh()
	game._sync_atmosphere_mood()
	game.world_view.queue_redraw()
	game._process(0.016)
	await _wait_frames(4)
	return float(_state().get("minute", 0.0))


func _cleanup_tmp() -> void:
	if tmp_dir.is_empty() or not DirAccess.dir_exists_absolute(tmp_dir):
		return
	var da: DirAccess = DirAccess.open(tmp_dir)
	if da != null:
		da.list_dir_begin()
		var fn: String = da.get_next()
		while not fn.is_empty():
			if fn != "." and fn != "..":
				da.remove(fn)
			fn = da.get_next()
		da.list_dir_end()
	DirAccess.remove_absolute(tmp_dir)


func run() -> void:
	tmp_dir = OS.get_environment("MOC_OPT30_TMP_DIR")
	if tmp_dir.is_empty():
		tmp_dir = "/tmp/moc_opt30_tmp_%d" % OS.get_process_id()
	shot_dir = OS.get_environment("MOC_OPT30_SHOT_DIR")
	if shot_dir.is_empty():
		shot_dir = "/tmp/moc_opt30_shots"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	DirAccess.make_dir_recursive_absolute(shot_dir)
	save_path = tmp_dir.path_join("moc_opt30_synth_save.txt")
	audio_cfg = tmp_dir.path_join("moc_opt30_audio.cfg")
	gameplay_cfg = tmp_dir.path_join("moc_opt30_gameplay.cfg")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	# 0. Fresh New Game -> Overworld baseline & daytime luminance sample.
	await _mount_main()
	if game._progress_kind == "startup":
		game._command("progress_choice", {"choice": "new_game"})
		await _wait_frames(4)
	check(str(_state().get("scene_key", "")) == "overworld", "00 starts in overworld")
	var a00: Dictionary = _audit_ui("00_overworld_day")
	_assert_audit_clean("00_overworld_day", a00)
	var day_img: Image = _grab_frame()
	var day_luma: float = _mean_luma(day_img)
	print("OPT30_DAY_BASELINE minute=", _state().get("minute"), " day_luma=", day_luma)

	# 1. Live NPC Dialog modal (portrait + hearts + social panel/buttons).
	var dlg: Dictionary = await _approach_and_talk_npc()
	check(game.ui.modal_kind() == "dialog" and not dlg.is_empty(), "01 opened live NPC dialog modal")
	var npc_name: String = str(dlg.get("name", ""))
	var is_marry: bool = dlg.get("can_marry") is bool and dlg.get("can_marry") == true
	var portrait_rect: TextureRect = _find_portrait_rect(game.ui._modal_layer)
	check(portrait_rect != null, "01 NPC dialog displays portrait TextureRect for " + npc_name)
	check(is_instance_valid(game.ui._dialog_gift) and game.ui._dialog_gift.visible, "01 NPC dialog shows gift button")
	check(is_instance_valid(game.ui._dialog_next) and game.ui._dialog_next.visible, "01 NPC dialog shows continue button")
	check(is_instance_valid(game.ui._dialog_hearts_card) and game.ui._dialog_hearts_card.visible, "01 NPC dialog shows hearts card")
	if is_marry:
		check(is_instance_valid(game.ui._dialog_social_panel) and game.ui._dialog_social_panel.visible, "01 marriageable NPC shows social panel")
		check(is_instance_valid(game.ui._dialog_social_date) and game.ui._dialog_social_date.visible, "01 marriageable NPC shows date button")
		check(is_instance_valid(game.ui._dialog_social_propose) and game.ui._dialog_social_propose.visible, "01 marriageable NPC shows propose button")
		if portrait_rect != null and is_instance_valid(game.ui._dialog_social_panel):
			var p_inter: Rect2 = portrait_rect.get_global_rect().intersection(game.ui._dialog_social_panel.get_global_rect())
			check(p_inter.size.x <= 1.0 or p_inter.size.y <= 1.0, "01 portrait clear of social panel")
	print("OPT30_NPC_DIALOG npc=", npc_name, " can_marry=", is_marry, " has_portrait=", portrait_rect != null)
	game.ui.show_message("测试提示：对话界面打开时顶部横幅不得遮挡对话框。")
	await _wait_frames(3)
	var a01: Dictionary = _audit_ui("01_npc_dialog")
	_assert_audit_clean("01_npc_dialog", a01)
	await _capture("01_opt30_npc_dialog_social_1280x720.png")
	game.ui.close_modal()
	await _wait_frames(2)

	# 2. Trade / Shop modal (enter shop -> locate counter dynamically -> open trade modal).
	check(await _enter_place("shop", "shop"), "02 entered shop interior")
	var counter_pos: Vector2 = _find_interior_prompt_pos("柜台")
	check(counter_pos.is_finite(), "02 located shop counter dynamically")
	if counter_pos.is_finite():
		check(await _walk_near(counter_pos), "02 walked to shop counter")
		await _tap(KEY_E)
		await _wait_frames(4)
		if game.ui.modal_kind() != "trade":
			game._apply_result(game._interact_with_audio())
			await _wait_frames(4)
	check(game.ui.modal_kind() == "trade", "02 opened trade modal at shop counter (got %s)" % game.ui.modal_kind())
	var a02: Dictionary = _audit_ui("02_trade_shop")
	_assert_audit_clean("02_trade_shop", a02)
	await _capture("02_opt30_trade_shop_1280x720.png")
	game.ui.close_modal()
	await _wait_frames(2)
	check(await _exit_to_overworld(), "02 exited shop to overworld")

	# 3. Smith / Geode modal (enter smith -> anvil -> open smith/geode modal).
	check(await _enter_place("smith", "smith"), "03 entered smith interior")
	var anvil_pos: Vector2 = _place_pos("anvil")
	check(await _walk_near(anvil_pos), "03 walked to smith anvil")
	await _tap(KEY_E)
	await _wait_frames(4)
	if game.ui.modal_kind() != "geode":
		game._apply_result(game._interact_with_audio())
		await _wait_frames(4)
	check(game.ui.modal_kind() == "geode", "03 opened smith/geode modal (got %s)" % game.ui.modal_kind())
	var a03: Dictionary = _audit_ui("03_smith_geode")
	_assert_audit_clean("03_smith_geode", a03)
	await _capture("03_opt30_smith_geode_1280x720.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)
	if game.ui.is_modal_open():
		game._command("geode_close", {})
		await _wait_frames(2)
	check(await _exit_to_overworld(), "03 exited smith to overworld")

	# 4. Journal / Lost Books modal (all 3 tabs audited + captured).
	await _tap(KEY_J)
	await _wait_frames(4)
	check(game.ui.modal_kind() == "journal", "04 KEY_J opened journal modal")
	var a04_0: Dictionary = _audit_ui("04_journal_tab0_books")
	_assert_audit_clean("04_journal_tab0_books", a04_0)
	await _capture("04_opt30_journal_books_1280x720.png")
	await _tap(KEY_2)
	await _wait_frames(3)
	var a04_1: Dictionary = _audit_ui("04_journal_tab1_npcs")
	_assert_audit_clean("04_journal_tab1_npcs", a04_1)
	await _tap(KEY_3)
	await _wait_frames(3)
	var a04_2: Dictionary = _audit_ui("04_journal_tab2_quests")
	_assert_audit_clean("04_journal_tab2_quests", a04_2)
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)

	# 5. Skills / Professions modal.
	await _tap(KEY_P)
	await _wait_frames(4)
	check(game.ui.modal_kind() == "skills", "05 KEY_P opened skills/professions modal")
	var a05: Dictionary = _audit_ui("05_skills_professions")
	_assert_audit_clean("05_skills_professions", a05)
	await _capture("05_opt30_skills_professions_1280x720.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)

	# 6. Quests Board modal (walk dynamically to board -> E).
	var board_pos: Vector2 = _place_pos("board")
	check(await _walk_near(board_pos), "06 walked to quest board")
	await _tap(KEY_E)
	await _wait_frames(4)
	if game.ui.modal_kind() != "quests":
		game._apply_result(game._interact_with_audio())
		await _wait_frames(4)
	check(game.ui.modal_kind() == "quests", "06 opened quests board modal (got %s)" % game.ui.modal_kind())
	var a06: Dictionary = _audit_ui("06_quests_board")
	_assert_audit_clean("06_quests_board", a06)
	await _capture("06_opt30_quests_board_1280x720.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)

	# 7. Sleep Preview modal (enter home -> bed -> E).
	check(await _enter_place("home", "home"), "07 entered home interior")
	var bed_pos: Vector2 = _place_pos("bed")
	check(await _walk_near(bed_pos), "07 walked to home bed")
	await _tap(KEY_E)
	await _wait_frames(4)
	if game.ui.modal_kind() != "sleep":
		game._apply_result(game._interact_with_audio())
		await _wait_frames(4)
	check(game.ui.modal_kind() == "sleep", "07 opened sleep preview modal (got %s)" % game.ui.modal_kind())
	var a07: Dictionary = _audit_ui("07_sleep_preview")
	_assert_audit_clean("07_sleep_preview", a07)
	await _capture("07_opt30_sleep_preview_1280x720.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)
	check(await _exit_to_overworld(), "07 exited home to overworld")

	# 8. Husbandry HUD + Animals modal (enter coop -> verify HUD -> KEY_H animals modal).
	check(await _enter_place("coop", "coop"), "08 entered coop interior")
	var herd_st: Dictionary = _state().get("husbandry", {}) as Dictionary
	var animals_arr: Array = herd_st.get("animals", []) as Array
	if not animals_arr.is_empty() and animals_arr[0] is Dictionary:
		var apos: Variant = (animals_arr[0] as Dictionary).get("pos")
		if apos is Vector2:
			await _walk_near(apos as Vector2)
	var a08_hud: Dictionary = _audit_ui("08_husbandry_hud")
	_assert_audit_clean("08_husbandry_hud", a08_hud)
	if is_instance_valid(game.ui._pasture_entry) and game.ui._pasture_entry.visible:
		await _tap(KEY_H)
	else:
		game.ui._open_animals()
	await _wait_frames(4)
	check(game.ui.modal_kind() == "animals", "08 opened husbandry animals modal (got %s)" % game.ui.modal_kind())
	var a08: Dictionary = _audit_ui("08_husbandry_animals")
	_assert_audit_clean("08_husbandry_animals", a08)
	await _capture("08_opt30_husbandry_animals_1280x720.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)
	check(await _exit_to_overworld(), "08 exited coop to overworld")

	# 9. Fishing Precast UI (locate dynamic fish_standing_points -> walk -> verify _precast_panel).
	var geom: Dictionary = _state().get("layout_geometry", {}) as Dictionary
	var fish_pts: Array = geom.get("fish_standing_points", []) as Array
	var precast_found: bool = false
	for fp_v: Variant in fish_pts:
		if not (fp_v is Dictionary):
			continue
		var fpos: Variant = (fp_v as Dictionary).get("pos")
		if not (fpos is Vector2) or not (fpos as Vector2).is_finite():
			continue
		if not await _walk_near(fpos as Vector2, PackedFloat32Array([4.0, 8.0])):
			continue
		var pr: Dictionary = _state().get("prompt", {}) as Dictionary
		if pr.get("is_fishing_precast_target") is bool and pr.get("is_fishing_precast_target") == true:
			precast_found = true
			break
	check(precast_found, "09 reached live overworld fishing precast spot dynamically")
	check(is_instance_valid(game.ui._precast_panel) and game.ui._precast_panel.visible, "09 _precast_panel visible at fishing spot")
	if is_instance_valid(game.ui._precast_panel) and game.ui._precast_panel.visible:
		check(not game.ui._precast_title.text.is_empty() and not game.ui._precast_effect.text.is_empty(), "09 _precast_panel title & effect non-empty")
		var pre_r: Rect2 = game.ui._precast_panel.get_global_rect()
		if is_instance_valid(game.ui._prompt) and game.ui._prompt.visible:
			var pr_inter: Rect2 = pre_r.intersection(game.ui._prompt.get_global_rect())
			check(pr_inter.size.x <= 1.0 or pr_inter.size.y <= 1.0, "09 _precast_panel clear of _prompt")
		if is_instance_valid(game.ui._objective_panel) and game.ui._objective_panel.visible:
			var obj_inter: Rect2 = pre_r.intersection(game.ui._objective_panel.get_global_rect())
			check(obj_inter.size.x <= 1.0 or obj_inter.size.y <= 1.0, "09 _precast_panel clear of _objective_panel")
	var a09: Dictionary = _audit_ui("09_fishing_precast")
	_assert_audit_clean("09_fishing_precast", a09)
	await _capture("09_opt30_fishing_precast_1280x720.png")

	# 10. World-space floating popup legibility check (walk to dike/village vantage for clear framing).
	var vantage_pos: Vector2 = _place_pos("dike_sit")
	if not await _walk_near(vantage_pos):
		await _walk_near(_place_pos("board"))
	var ppos: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	if game.world_view.has_method("clear_transient_fx"):
		game.world_view.call("clear_transient_fx")
	await _wait_frames(3)
	var pre_popup_img: Image = _grab_frame()
	game._begin_fx_frame()
	game._spawn_player_popup(ppos, "+1 海边鲜果", Color("f6f1d1"), false, -14.0)
	game._spawn_player_popup(ppos, "习得专精！", Color("ffe87c"), true, -24.0)
	game.world_view.queue_redraw()
	await _wait_frames(2)
	var popups: Array = game.world_view._popups
	check(popups.size() >= 2, "10 world_view has >=2 active floating popups (got %d)" % popups.size())
	var xform: Transform2D = game.get_viewport().get_canvas_transform()
	var vp_size: Vector2 = root.get_visible_rect().size
	var popup_screen_pt: Vector2 = xform * (ppos + Vector2(0.0, -18.0))
	check(Rect2(Vector2.ZERO, vp_size).has_point(popup_screen_pt), "10 floating popup projects inside viewport (%s)" % str(popup_screen_pt))
	var popup_img: Image = await _capture("10_opt30_floating_popup_1280x720.png")
	if popup_img != null and pre_popup_img != null:
		var pop_region := Rect2i(int(popup_screen_pt.x) - 140, int(popup_screen_pt.y) - 110, 280, 140)
		var span: float = _region_luma_span(popup_img, pop_region)
		var diff_px: int = 0
		var min_dx: int = 99999
		var min_dy: int = 99999
		var max_dx: int = -1
		var max_dy: int = -1
		var rw: int = popup_img.get_width()
		var rh: int = popup_img.get_height()
		var rx0: int = clampi(pop_region.position.x, 0, rw - 1)
		var ry0: int = clampi(pop_region.position.y, 0, rh - 1)
		var rx1: int = clampi(pop_region.end.x, rx0 + 1, rw)
		var ry1: int = clampi(pop_region.end.y, ry0 + 1, rh)
		for py: int in range(ry0, ry1):
			for px: int in range(rx0, rx1):
				var c0: Color = pre_popup_img.get_pixel(px, py)
				var c1: Color = popup_img.get_pixel(px, py)
				if absf(c1.r - c0.r) + absf(c1.g - c0.g) + absf(c1.b - c0.b) > 0.14:
					diff_px += 1
					if px < min_dx:
						min_dx = px
					if py < min_dy:
						min_dy = py
					if px > max_dx:
						max_dx = px
					if py > max_dy:
						max_dy = py
		var bbox_w: int = (max_dx - min_dx + 1) if max_dx >= min_dx else 0
		var bbox_h: int = (max_dy - min_dy + 1) if max_dy >= min_dy else 0
		print("OPT30_POPUP count=", popups.size(), " screen_pt=", popup_screen_pt, " diff_px=", diff_px, " bbox=", bbox_w, "x", bbox_h, " span=", span)
		check(diff_px >= 20, "10 floating popup visibly rendered pixels above player (diff_px=%d)" % diff_px)
		check(span > 0.20, "10 floating popup region has visible text/shadow contrast (span=%.3f)" % span)
	else:
		print("OPT30_POPUP count=", popups.size(), " screen_pt=", popup_screen_pt, " mode=headless")

	# 11 & 12. Dusk & Night lighting / AtmosphereLayer shader scene check.
	if game.world_view.has_method("clear_transient_fx"):
		game.world_view.call("clear_transient_fx")
	var atmo: Node = null
	if is_instance_valid(game.world_view):
		var w_atmo: Variant = game.world_view.get("_atmo_layer")
		if w_atmo is Node and is_instance_valid(w_atmo as Node):
			atmo = w_atmo as Node
	if atmo == null:
		atmo = game._resolve_atmosphere_node()
	check(atmo != null, "11 AtmosphereLayer resolved on WorldView/Main")
	var dusk_min: float = await _advance_to_minute(1060.0)
	check(dusk_min >= 1055.0, "11 advanced naturally to dusk minute (got %.1f)" % dusk_min)
	if atmo != null:
		var has_vig_mat: bool = atmo.get("_vignette_material") != null
		var has_wat_mat: bool = atmo.get("_water_material") != null
		var has_cau_mat: bool = atmo.get("_caustics_material") != null
		var vig_rect: Variant = atmo.get("_vignette_rect")
		var vig_vis: bool = vig_rect is Control and (vig_rect as Control).visible
		print("OPT30_ATMO_DUSK min=", dusk_min, " shaders=", has_wat_mat, "/", has_cau_mat, "/", has_vig_mat, " vig_vis=", vig_vis)
		check(has_wat_mat and has_cau_mat and has_vig_mat, "11 AtmosphereLayer water/caustics/vignette shaders loaded")
		check(vig_vis, "11 AtmosphereLayer vignette overlay visible at dusk")
	var a11: Dictionary = _audit_ui("11_dusk_overworld")
	_assert_audit_clean("11_dusk_overworld", a11)
	var dusk_img: Image = await _capture("11_opt30_dusk_atmosphere_1280x720.png")
	var dusk_luma: float = _mean_luma(dusk_img)

	var night_min: float = await _advance_to_minute(1255.0)
	check(night_min >= 1250.0, "12 advanced naturally to night minute (got %.1f)" % night_min)
	var glow_count: int = 0
	if atmo != null:
		var glow_node: Variant = atmo.get("_glow_node")
		if glow_node is Node:
			glow_count = int((glow_node as Node).get("count"))
		var vig_rect2: Variant = atmo.get("_vignette_rect")
		check(vig_rect2 is Control and (vig_rect2 as Control).visible, "12 AtmosphereLayer vignette visible at night")
	var a12: Dictionary = _audit_ui("12_night_overworld")
	_assert_audit_clean("12_night_overworld", a12)
	var night_img: Image = await _capture("12_opt30_night_atmosphere_1280x720.png")
	var night_luma: float = _mean_luma(night_img)
	print("OPT30_LUMA day=", day_luma, " dusk=", dusk_luma, " night=", night_luma, " night_glows=", glow_count)
	if day_luma > 0.0 and night_luma > 0.0:
		check(night_luma < day_luma - 0.03, "12 Night scene measurably darker than daytime (day=%.3f night=%.3f)" % [day_luma, night_luma])

	# 13 & 14. Independent logical viewports: 960x540 AND 1920x1080 with CONTENT_SCALE_MODE_DISABLED.
	var prev_scale_mode: Window.ContentScaleMode = root.content_scale_mode
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED

	# 13A. 960x540 independent viewport: HUD + Skills + Journal.
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(960, 540))
	root.size = Vector2i(960, 540)
	await _wait_frames(5)
	var vp960: Vector2 = root.get_visible_rect().size
	print("OPT30_VP960 size=", vp960)
	check(vp960 == Vector2(960, 540), "13 independent logical viewport is 960x540 (got %s)" % str(vp960))
	var a13_hud: Dictionary = _audit_ui("13_vp960_hud")
	_assert_audit_clean("13_vp960_hud", a13_hud)
	await _tap(KEY_P)
	await _wait_frames(4)
	check(game.ui.modal_kind() == "skills", "13 960x540 skills modal opens")
	var a13_sk: Dictionary = _audit_ui("13_vp960_skills")
	_assert_audit_clean("13_vp960_skills", a13_sk)
	await _capture("13_opt30_vp_960x540_skills.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)
	await _tap(KEY_J)
	await _wait_frames(4)
	check(game.ui.modal_kind() == "journal", "13 960x540 journal modal opens")
	var a13_jn: Dictionary = _audit_ui("13_vp960_journal")
	_assert_audit_clean("13_vp960_journal", a13_jn)
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)

	# 14A. 1920x1080 independent viewport: HUD + Journal + Skills.
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	await _wait_frames(5)
	var vp1920: Vector2 = root.get_visible_rect().size
	print("OPT30_VP1920 size=", vp1920)
	check(vp1920 == Vector2(1920, 1080), "14 independent logical viewport is 1920x1080 (got %s)" % str(vp1920))
	var a14_hud: Dictionary = _audit_ui("14_vp1920_hud")
	_assert_audit_clean("14_vp1920_hud", a14_hud)
	await _tap(KEY_J)
	await _wait_frames(4)
	check(game.ui.modal_kind() == "journal", "14 1920x1080 journal modal opens")
	var a14_jn: Dictionary = _audit_ui("14_vp1920_journal")
	_assert_audit_clean("14_vp1920_journal", a14_jn)
	await _capture("14_opt30_vp_1920x1080_journal.png")
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)
	await _tap(KEY_P)
	await _wait_frames(4)
	check(game.ui.modal_kind() == "skills", "14 1920x1080 skills modal opens")
	var a14_sk: Dictionary = _audit_ui("14_vp1920_skills")
	_assert_audit_clean("14_vp1920_skills", a14_sk)
	await _tap(KEY_ESCAPE)
	await _wait_frames(2)

	# Restore 1280x720 + previous scale mode.
	root.content_scale_mode = prev_scale_mode
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	await _wait_frames(3)

	await _destroy_main()
	_cleanup_tmp()
	if failures != 0:
		printerr("OPT30_E2E_SUMMARY checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("OPT30_E2E_OK checks=%d failures=0" % checks)
	quit(0)
