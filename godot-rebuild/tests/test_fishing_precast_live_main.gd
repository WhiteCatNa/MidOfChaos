extends "test_fishing_main.gd"
## Actual Main, UI, and matched v3 Bridge; fixture starts at a fish spot with
## two selected-slot bait stacks. No foreground or human-play claim.

func preview_matches(label: String) -> bool:
	var fish: Dictionary = game.bridge.fishing_data()
	var shown: String = "下一竿：%s（本格 %d 份）" % [fish.prepared_bait_name, fish.prepared_bait_count]
	return check(game.ui._precast_panel.visible and game.ui._precast_title.text == shown and game.ui._precast_effect.text == fish.prepared_bait_effect_text, label)

func run() -> void:
	create_timer(120).timeout.connect(func() -> void:
		printerr("PRECAST_LIVE_MAIN_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_PRECAST_MAIN_DIR")
	var fixture := OS.get_environment("MOC_PRECAST_FIXTURE")
	if not directory.is_absolute_path() or not fixture.is_absolute_path():
		printerr("PRECAST_LIVE_MAIN_FAIL absolute directory and fixture required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	if not check(DirAccess.copy_absolute(fixture, slot) == OK, "copy private fixture"):
		await finish(); return
	game._command("load", {})
	if not check(game.state.get("prompt", {}).get("is_fishing_precast_target", false), "load puts Main at actual eligible fishing target"):
		await finish(); return
	check(game.state.fishing.prepared_bait_count == 1, "load selects single-unit bait stack")
	preview_matches("live preview displays selected one-unit stack")
	var frozen := fingerprint()
	for i in range(25): game._refresh()
	check(fingerprint() == frozen, "repeated Main previews preserve complete world snapshot")
	await tap(KEY_1)
	check(game.state.fishing.prepared_bait_count == 4, "actual 1 key selects other stack")
	preview_matches("live preview immediately reflects actual 1 key")
	await tap(KEY_2)
	check(game.state.fishing.prepared_bait_count == 1, "actual 2 key restores single-unit stack")
	preview_matches("live preview immediately reflects actual 2 key")
	await tap(KEY_TAB)
	check(game.ui.modal_kind() == "bag" and not game.ui._precast_panel.visible, "actual Tab opens bag and hides preview")
	game._physics_process(0.0)
	await tap(KEY_TAB)
	game._physics_process(0.0)
	preview_matches("first physics step after actual Tab close restores preview")
	var selected: Dictionary = game.bridge.fishing_data()
	var before := fingerprint()
	await tap(KEY_E)
	if not check(game.ui.modal_kind()=="cast_space" and not game._fish_active and before==fingerprint(), "a full basket asks before charging the selected bait"):
		await finish(); return
	await tap(KEY_LEFT)
	await tap(KEY_ENTER)
	if not check(game._fish_active and game.ui.modal_kind() == "fishing", "explicit choice starts selected cast"):
		await finish(); return
	var cast: Dictionary = game.bridge.fishing_data()
	check(cast.bait_name == selected.prepared_bait_name and cast.bait_count == selected.prepared_bait_count, "cast locks exact previewed stack")
	check(not game.ui._precast_panel.visible, "preview hidden while fishing")
	var token: int = cast.session_id
	var current := cast
	for i in range(4000):
		if not current.active: break
		var gap: float = float(current.fish_center) - float(current.bar_center)
		var axis := 0 if absf(gap) < 0.02 else (1 if gap > 0.0 else -1)
		game.ui.command.emit("fishing_hold", {"session_id":token, "axis":axis})
		game._physics_process(0.025)
		current = game.bridge.fishing_data()
	if not check(not current.active and current.code == "caught" and game.ui.modal_kind() == "fishing_result", "actual Main catch reaches result"):
		await finish(); return
	check(current.bait_name == "鱼饵" and current.bait_count == 0 and current.prepared_bait_name == "无饵" and current.prepared_bait_count == 0, "last consumed unit leaves previous cast distinct from next")
	check(int(game.bridge.snapshot().inventory[0].count) == 4, "other same-kind stack remains intact")
	game._physics_process(0.0)
	await tap(KEY_ESCAPE)
	game._physics_process(0.0)
	preview_matches("closing actual result shows next no-bait effect, not previous cast")
	check(game.ui._precast_effect.text != current.bait_effect_text, "next effect differs from terminal previous cast")
	if not await walk(Vector2(200, 200)):
		await finish(); return
	check(not game.state.prompt.get("is_fishing_precast_target", false) and not game.ui._precast_panel.visible, "walking away hides preview even while previous spot is retained")
	check(int(game.state.fishing.spot_index) >= 0, "terminal session still retains previous spot")
	game._command("load", {})
	preview_matches("reloading fixture immediately restores one-unit preview")
	check(game.state.fishing.prepared_bait_count == 1, "reload restores selected slot count")
	await tap(KEY_TAB)
	game._physics_process(0.0)
	game.ui._select_bag(9)
	game.ui._swap_button.pressed.emit()
	await tap(KEY_TAB)
	game._physics_process(0.0)
	check(game.state.fishing.prepared_bait_name == "无饵" and game.state.fishing.prepared_bait_count == 0, "bag action swaps rear non-bait item into selected slot")
	preview_matches("bag swap is reflected when modal closes")
	print("PRECAST_LIVE_MAIN checks=", checks, " failures=", failures, " scope=fixture_actual_main_headless")
	await destroy_game()
	quit(1 if failures else 0)
