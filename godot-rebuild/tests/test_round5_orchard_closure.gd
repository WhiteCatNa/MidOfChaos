extends SceneTree
## Round 5 cloud-rendered playable E2E closure test for Day-1 orchard guidance,
## CoastalMapView dynamic navigation, single-harvest UI/bag sync, and reload anti-duplication.
## Zero hardcoded tree coordinates, zero teleportation, zero save/time edits.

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
		printerr("ROUND5_ORCHARD_FAIL: ", label)
	return ok


func _state() -> Dictionary:
	return game.bridge.snapshot()


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _capture(filename: String) -> void:
	await _wait_frames(3)
	if DisplayServer.get_name() == "headless":
		return
	var img: Image = root.get_texture().get_image()
	if not check(img != null and not img.is_empty(), "capture non-empty image " + filename):
		return
	var err: Error = img.save_png(shot_dir.path_join(filename))
	check(err == OK, "save PNG " + filename)
	print("R5_SHOT ", filename, " size=", img.get_size())


func _collect_visible_controls(node: Node, out: Array[Control]) -> void:
	if node is Control:
		var c: Control = node as Control
		if not c.visible:
			return
		out.append(c)
	for child: Node in node.get_children():
		_collect_visible_controls(child, out)


func _audit_ui(tag: String) -> Dictionary:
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
		if c == game.ui._root or c == game.ui._hud or c == game.ui._modal_layer or c == game.ui._progress_guard_layer:
			continue
		if c.name in ["CoastalInterface", "ProgressGuard", "TitleHarborBackdrop", "ProgressGuardShade", "NoteFeedbackShade"]:
			continue
		if c is ColorRect and c.size.x >= vp_rect.size.x - 4.0 and c.size.y >= vp_rect.size.y - 4.0:
			continue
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
				printerr("UI_CLIP [", tag, "] ", lbl.name, " rect=", r)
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


func _total_inv_items(st: Dictionary) -> int:
	var total := 0
	for slot_v: Variant in st.get("inventory", []):
		if slot_v is Dictionary:
			var cnt: int = int((slot_v as Dictionary).get("count", 0))
			if cnt > 0:
				total += cnt
	return total


func _count_orchard_ready(st: Dictionary) -> Dictionary:
	var trees := 0
	var items := 0
	var fruit := 0
	var sap := 0
	for t_v: Variant in st.get("fruit_trees", []):
		if not (t_v is Dictionary):
			continue
		var td: Dictionary = t_v as Dictionary
		var fr: bool = td.get("fruit_ready") is bool and td.get("fruit_ready") == true
		var sr: bool = td.get("sap_ready") is bool and td.get("sap_ready") == true
		if fr:
			fruit += 1
		if sr:
			sap += 1
		if fr or sr:
			trees += 1
			items += (1 if fr else 0) + (1 if sr else 0)
	return {"trees": trees, "items": items, "fruit": fruit, "sap": sap}


func _visible_chip_texts() -> Array[String]:
	var out: Array[String] = []
	if not is_instance_valid(game.ui._status_chips_row):
		return out
	for child: Node in game.ui._status_chips_row.get_children():
		if child is Control and (child as Control).visible:
			for sub: Node in child.get_children():
				if sub is Label:
					out.append((sub as Label).text)
	return out


func _visible_objective_texts() -> Array[String]:
	var out: Array[String] = []
	if not is_instance_valid(game.ui._objective_panel):
		return out
	for lbl: Label in game.ui._objective_lines:
		if is_instance_valid(lbl) and lbl.visible:
			out.append(lbl.text)
	return out


func _find_map_target(id: String) -> Dictionary:
	if not is_instance_valid(game.ui._map_view):
		return {}
	for t_v: Variant in game.ui._map_view._targets:
		if t_v is Dictionary and str((t_v as Dictionary).get("id", "")) == id:
			return t_v as Dictionary
	return {}


func _check_map_pill_overlaps(tag: String) -> int:
	var pills: Array = game.ui._map_view._c_pill_draws if is_instance_valid(game.ui._map_view) else []
	var overlaps := 0
	for i: int in range(pills.size()):
		var pi: Dictionary = pills[i] as Dictionary
		var ri: Rect2 = pi.get("rect", Rect2()) as Rect2
		for j: int in range(i + 1, pills.size()):
			var pj: Dictionary = pills[j] as Dictionary
			var rj: Rect2 = pj.get("rect", Rect2()) as Rect2
			if ri.intersects(rj):
				overlaps += 1
				printerr("R5_MAP_OVERLAP [", tag, "]: '", pi.get("text", ""), "' ", ri, " vs '", pj.get("text", ""), "' ", rj)
	print("R5_MAP_PILLS [", tag, "] count=", pills.size(), " overlaps=", overlaps)
	return overlaps


func _find_nearest_tree_idx(st: Dictionary, target_pos: Vector2) -> int:
	var best_idx := -1
	var best_d := 1e9
	var arr: Array = st.get("fruit_trees", []) as Array
	for i: int in range(arr.size()):
		if not (arr[i] is Dictionary):
			continue
		var p: Variant = (arr[i] as Dictionary).get("pos")
		if p is Vector2:
			var d: float = (p as Vector2).distance_to(target_pos)
			if d < best_d:
				best_d = d
				best_idx = i
	return best_idx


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
	tmp_dir = OS.get_environment("MOC_R5_TMP_DIR")
	if tmp_dir.is_empty():
		tmp_dir = "/tmp/moc_r5_tmp_%d" % OS.get_process_id()
	shot_dir = OS.get_environment("MOC_R5_SHOT_DIR")
	if shot_dir.is_empty():
		shot_dir = "/tmp/moc_r5_shots"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	DirAccess.make_dir_recursive_absolute(shot_dir)
	save_path = tmp_dir.path_join("moc_r5_orchard_save.txt")
	audio_cfg = tmp_dir.path_join("moc_r5_audio.cfg")
	gameplay_cfg = tmp_dir.path_join("moc_r5_gameplay.cfg")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	# Step 1: Fresh New Game -> verify explicit orchard objective & status chip (Shot 01).
	await _mount_main()
	if game._progress_kind == "startup":
		game._command("progress_choice", {"choice": "new_game"})
		await _wait_frames(4)
	var st1: Dictionary = _state()
	check(str(st1.get("scene_key", "")) == "overworld", "01 starts in overworld")
	var cnt1: Dictionary = _count_orchard_ready(st1)
	var init_items: int = int(cnt1["items"])
	var init_trees: int = int(cnt1["trees"])
	var init_inv_total: int = _total_inv_items(st1)
	print("R5_STEP1 orchard=", cnt1, " inv_total=", init_inv_total, " obj_size=", game.ui._objective_panel.size)
	check(init_items == 5 and init_trees == 4, "01 Day-1 live orchard has 4 ready trees / 5 ready items (got %s)" % str(cnt1))
	check(game.ui._objective_panel.visible and game.ui._objective_panel.size.y < 140.0,
		"01 _objective_panel visible & compact (<140px, got %.1f)" % game.ui._objective_panel.size.y)
	var obj_texts1: Array[String] = _visible_objective_texts()
	var obj_joined1 := " | ".join(obj_texts1)
	print("R5_STEP1 obj_text=", obj_joined1)
	check("4 棵" in obj_joined1 and "可采 5 次" in obj_joined1 and "4 碗树液" in obj_joined1 and "按E" in obj_joined1 and "M海图" in obj_joined1 and "· " in obj_joined1,
		"01 objective distinguishes 4 trees and 5 harvests + dynamic relative landmark + 按E + M海图")
	var chips1: Array[String] = _visible_chip_texts()
	print("R5_STEP1 chips=", chips1)
	check("去果树 · 可采 5 次" in chips1, "01 status chip shows 去果树 · 可采 5 次")
	var a01: Dictionary = _audit_ui("01_r5_new_game")
	check(int(a01["oob"]) == 0 and int(a01["clipped"]) == 0, "01 UI audit clean")
	await _capture("01_r5_new_game_objective_1280x720.png")

	# Step 2: Open Coastal Map -> verify dynamic orchard:ready target & 0 pill overlaps (Shot 02).
	game.ui.show_map()
	await _wait_frames(4)
	var target: Dictionary = _find_map_target("orchard:ready")
	check(not target.is_empty(), "02 CoastalMapView exposes orchard:ready target")
	var target_wpos: Vector2 = target.get("world_pos", Vector2.ZERO) as Vector2
	var target_label: String = str(target.get("label", ""))
	var target_hint: String = str(target.get("hint", ""))
	print("R5_STEP2 orchard_target label=", target_label, " pos=", target_wpos, " hint=", target_hint)
	check(target_label == "可收果树", "02 orchard target label == 可收果树")
	check(target_wpos.is_finite() and target_wpos != Vector2.ZERO, "02 orchard target world_pos finite")
	check(not target_hint.is_empty(), "02 orchard target hint non-empty")
	check(_check_map_pill_overlaps("02_map_initial") == 0, "02 0 map pill overlaps with 可收果树")
	var map_rect: Rect2 = game.ui._active_modal_rect()
	if game.ui._notice.visible:
		check(not game.ui._notice.get_global_rect().intersects(map_rect), "02 _notice clear of map modal")
	var a02: Dictionary = _audit_ui("02_r5_map_orchard")
	check(int(a02["oob"]) == 0 and int(a02["clipped"]) == 0, "02 map UI audit clean")
	await _capture("02_r5_map_orchard_target_1280x720.png")

	# Step 3: Trigger public map navigation -> walk naturally via Main._physics_process (NO teleport!) (Shot 03).
	var start_pos: Vector2 = _state().get("player", Vector2.ZERO) as Vector2
	game.ui._map_view.navigate_to.emit(target_wpos, target_label)
	await _wait_frames(2)
	check(not game.route.is_empty(), "03 map navigation planned real route via bridge.path_to")
	var steps := 0
	while not game.route.is_empty() and steps < 800:
		game._physics_process(0.05)
		steps += 1
		if steps % 25 == 0:
			await process_frame
	game._refresh()
	await _wait_frames(3)
	var st3: Dictionary = _state()
	var arrived_pos: Vector2 = st3.get("player", Vector2.ZERO) as Vector2
	var dist_walked: float = arrived_pos.distance_to(start_pos)
	var dist_to_tree: float = arrived_pos.distance_to(target_wpos)
	var prompt_dict: Dictionary = st3.get("prompt", {}) as Dictionary
	var prompt_title: String = str(prompt_dict.get("title", ""))
	var prompt_verb: String = str(prompt_dict.get("verb", ""))
	print("R5_STEP3 steps=", steps, " walked=", dist_walked, " dist_to_tree=", dist_to_tree, " prompt=", prompt_verb, "/", prompt_title)
	check(game.route.is_empty(), "03 route finished cleanly via normal walking")
	check(dist_walked > 5.0, "03 player genuinely walked >5px (walked=%.1f)" % dist_walked)
	check(dist_to_tree < 16.0, "03 arrived near dynamically found tree (<16px, got %.1f)" % dist_to_tree)
	check(("收" in prompt_verb) or ("果树" in prompt_title), "03 live prompt shows 收/果树 (%s / %s)" % [prompt_verb, prompt_title])
	await _capture("03_r5_arrived_at_tree_prompt_1280x720.png")

	# Step 4: Harvest ONCE via normal _interact_with_audio() -> verify +1 bag item & immediate 5->4 UI sync (Shot 04).
	var tree_idx: int = _find_nearest_tree_idx(st3, target_wpos)
	check(tree_idx >= 0, "04 resolved nearest tree_idx=%d" % tree_idx)
	var tree_before: Dictionary = (st3.get("fruit_trees", []) as Array)[tree_idx] as Dictionary
	var had_fruit_before: bool = tree_before.get("fruit_ready") is bool and tree_before.get("fruit_ready") == true
	var had_sap_before: bool = tree_before.get("sap_ready") is bool and tree_before.get("sap_ready") == true
	var res1: Dictionary = game._interact_with_audio()
	game._refresh()
	await _wait_frames(4)
	check(res1.get("ok") is bool and res1.get("ok") == true, "04 first harvest _interact_with_audio ok=true")
	var st4: Dictionary = _state()
	var inv_after1: int = _total_inv_items(st4)
	var cnt4: Dictionary = _count_orchard_ready(st4)
	var tree_after1: Dictionary = (st4.get("fruit_trees", []) as Array)[tree_idx] as Dictionary
	var fr_after1: bool = tree_after1.get("fruit_ready") is bool and tree_after1.get("fruit_ready") == true
	var sr_after1: bool = tree_after1.get("sap_ready") is bool and tree_after1.get("sap_ready") == true
	var harvested_fruit_first: bool = had_fruit_before and not fr_after1
	var harvested_sap_first: bool = had_sap_before and not sr_after1
	print("R5_STEP4 inv_delta=", inv_after1 - init_inv_total, " orchard=", cnt4, " tree[", tree_idx, "] fr=", fr_after1, " sr=", sr_after1)
	check(inv_after1 == init_inv_total + 1, "04 inventory gained exact +1 item")
	check(int(cnt4["items"]) == init_items - 1, "04 ready_items dropped 5 -> 4 immediately")
	check(harvested_fruit_first or harvested_sap_first, "04 harvested slot flipped false on tree_idx=%d" % tree_idx)
	var chips4: Array[String] = _visible_chip_texts()
	var obj4 := " | ".join(_visible_objective_texts())
	print("R5_STEP4 chips=", chips4, " obj=", obj4, " obj_size=", game.ui._objective_panel.size)
	check("去果树 · 可采 4 次" in chips4, "04 status chip updated immediately to 去果树 · 可采 4 次")
	check("4 碗树液" in obj4, "04 objective bullet updated immediately to 4 碗树液")
	check(game.ui._objective_panel.size.y < 140.0, "04 _objective_panel still compact (<140px)")
	var a04: Dictionary = _audit_ui("04_r5_after_harvest")
	check(int(a04["oob"]) == 0 and int(a04["clipped"]) == 0, "04 UI audit clean")
	await _capture("04_r5_after_harvest_sync_1280x720.png")

	# Step 5A: Save after 1st harvest -> destroy -> reopen -> continue -> verify +1 item & 4 碗树液 persisted (Shot 05).
	game._command("save", {})
	await _wait_frames(4)
	check(FileAccess.file_exists(save_path), "05A synthetic save written")
	var sha1: String = FileAccess.get_sha256(save_path)
	check(not sha1.is_empty(), "05A synthetic save hashed")
	print("R5_SAVE1 sha256=", sha1)

	await _mount_main()
	check(game._progress_kind == "startup", "05A fresh instance shows startup guard")
	game._command("progress_choice", {"choice": "continue"})
	await _wait_frames(4)
	var st5: Dictionary = _state()
	var tree_rel1: Dictionary = (st5.get("fruit_trees", []) as Array)[tree_idx] as Dictionary
	var fr_rel1: bool = tree_rel1.get("fruit_ready") is bool and tree_rel1.get("fruit_ready") == true
	var sr_rel1: bool = tree_rel1.get("sap_ready") is bool and tree_rel1.get("sap_ready") == true
	check(_total_inv_items(st5) == inv_after1, "05A reloaded bag keeps exact +1 item")
	if harvested_fruit_first:
		check(not fr_rel1, "05A reloaded tree[tree_idx].fruit_ready stays false (no duplicate fruit)")
	if harvested_sap_first:
		check(not sr_rel1, "05A reloaded tree[tree_idx].sap_ready stays false (no duplicate sap)")
	var chips5: Array[String] = _visible_chip_texts()
	var obj5 := " | ".join(_visible_objective_texts())
	check("去果树 · 可采 4 次" in chips5, "05A reloaded HUD chip stays 去果树 · 可采 4 次")
	check("4 碗树液" in obj5, "05A reloaded objective stays 4 碗树液")
	check(game.ui._objective_panel.size.y < 140.0, "05A reloaded _objective_panel compact (<140px)")
	var a05: Dictionary = _audit_ui("05_r5_reloaded")
	check(int(a05["oob"]) == 0 and int(a05["clipped"]) == 0, "05A reloaded UI audit clean")
	await _capture("05_r5_reloaded_no_duplicate_1280x720.png")

	# Step 5B: Deplete remaining slot on tree_idx (if any), save, reopen & reload, interact again -> verify +0 duplicate claim
	# and verify map orchard:ready dynamically advances to a DIFFERENT tree_idx != old tree_idx (Shot 06)!
	if fr_rel1 or sr_rel1:
		var res2: Dictionary = game._interact_with_audio()
		game._refresh()
		await _wait_frames(3)
		check(res2.get("ok") is bool and res2.get("ok") == true, "05B second harvest on same tree clears remaining slot")
	var st_depl: Dictionary = _state()
	var inv_depl: int = _total_inv_items(st_depl)
	var cnt_depl: Dictionary = _count_orchard_ready(st_depl)
	var tree_depl: Dictionary = (st_depl.get("fruit_trees", []) as Array)[tree_idx] as Dictionary
	check(not (tree_depl.get("fruit_ready") is bool and tree_depl.get("fruit_ready") == true), "05B tree_idx fruit_ready == false")
	check(not (tree_depl.get("sap_ready") is bool and tree_depl.get("sap_ready") == true), "05B tree_idx sap_ready == false")
	check(int(cnt_depl["trees"]) == 3 and int(cnt_depl["items"]) == 3, "05B 3 ready trees / 3 ready items remain")
	game._command("save", {})
	await _wait_frames(4)

	await _mount_main()
	game._command("progress_choice", {"choice": "continue"})
	await _wait_frames(4)
	# Attempt duplicate claim on depleted tree_idx after reload -> bag must NOT increase!
	var inv_before_dup: int = _total_inv_items(_state())
	check(inv_before_dup == inv_depl, "05B reloaded bag matches depleted post-harvest count")
	game._interact_with_audio()
	game._refresh()
	await _wait_frames(3)
	var st6: Dictionary = _state()
	var inv_after_dup: int = _total_inv_items(st6)
	var cnt6: Dictionary = _count_orchard_ready(st6)
	print("R5_STEP5B anti_dup inv=", inv_before_dup, "->", inv_after_dup, " orchard=", cnt6)
	check(inv_after_dup == inv_before_dup, "05B NO duplicate harvest claim after reload (+0 items)")
	check(int(cnt6["trees"]) == 3 and int(cnt6["items"]) == 3, "05B ready_trees/items remain 3/3")

	# Open map -> verify orchard:ready dynamically moved to a DIFFERENT ready tree & 0 pill overlaps (Shot 06).
	game.ui.show_map()
	await _wait_frames(4)
	var next_target: Dictionary = _find_map_target("orchard:ready")
	check(not next_target.is_empty(), "06 map still shows orchard:ready for remaining 3 trees")
	var next_pos: Vector2 = next_target.get("world_pos", Vector2.ZERO) as Vector2
	var next_tree_idx: int = _find_nearest_tree_idx(st6, next_pos)
	print("R5_STEP6 next_orchard_tree_idx=", next_tree_idx, " (prev=", tree_idx, ") pos=", next_pos, " hint=", next_target.get("hint", ""))
	check(next_tree_idx >= 0 and next_tree_idx != tree_idx, "06 map orchard:ready dynamically moved to DIFFERENT ready tree")
	check(_check_map_pill_overlaps("06_map_after_harvest") == 0, "06 0 map pill overlaps after harvest")
	var a06: Dictionary = _audit_ui("06_r5_map_after_harvest")
	check(int(a06["oob"]) == 0 and int(a06["clipped"]) == 0, "06 map UI audit clean")
	await _capture("06_r5_map_after_harvest_1280x720.png")
	game.ui.close_modal()
	await _wait_frames(2)

	await _destroy_main()
	_cleanup_tmp()
	if failures != 0:
		printerr("ROUND5_ORCHARD_SUMMARY checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("ROUND5_ORCHARD_OK checks=%d failures=0" % checks)
	quit(0)
