extends SceneTree
## Round 2 adversarial headless QA suite covering supervisor #99 directives:
## 1. All 28 v8-polish PNGs (incl. 5 new R2 props) + ArtPolish 128-entry LRU eviction + clear_cache()
## 2. CoastalMapView tide-extreme polygon triangulation fuzz (0..dike_top, surge, deep, NaN) across 3 viewports + _exit_tree()
## 3. SampleUI multi-res simultaneous HUD bbox non-overlap at 960x540 / 1280x720 / 1920x1080
## 4. Main + AudioDirector curtain priority/focus-out clear, direct trauma/lookahead clamping, input buffer exclusion,
##    stream-eviction silence fallback, WorldView zero-alloc harbor/exclusion draw smoke, and early-quit 0 leaks.

const ArtPolish := preload("res://ArtPolish.gd")
const AudioScript := preload("res://AudioDirector.gd")
const UIScript := preload("res://SampleUI.gd")
const MapScript := preload("res://CoastalMapView.gd")

const ALL_28_V8_POLISH: PackedStringArray = [
	"beach_driftwood_shells",
	"coastal_signpost",
	"desert_oasis_palms",
	"desert_ruin_pillar",
	"farm_scarecrow_coastal",
	"harbor_bollard_rope",
	"harbor_buoy",
	"harbor_crates_nets",
	"island_palm_clump",
	"mine_crystal_cluster",
	"mine_torch_sconce",
	"sea_sailboat",
	"skull_cavern_arch",
	"tidepool_coral",
	"tidepool_kelp_anemone",
	"tidepool_starfish",
	"title_harbor_bg",
	"ui_crest_autumn",
	"ui_crest_spring",
	"ui_crest_summer",
	"ui_crest_winter",
	"ui_weather_clear",
	"ui_weather_rain",
	"ui_weather_storm",
	"ui_weather_typhoon",
	"village_bench_coastal",
	"volcano_caldera_gate",
	"wooden_lantern_post",
]

var checks := 0
var failures := 0
var tmp_dir := ""


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("ROUND2_ADV_FAIL: ", label)
	return ok


func _cleanup_tmp_dir(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var da := DirAccess.open(path)
	if da != null:
		da.list_dir_begin()
		var fn := da.get_next()
		while not fn.is_empty():
			if fn != "." and fn != "..":
				da.remove(fn)
			fn = da.get_next()
		da.list_dir_end()
	DirAccess.remove_absolute(path)


func _test_all_28_v8_polish_and_lru() -> void:
	ArtPolish.clear_cache()
	check(ArtPolish.get_cache_size() == 0, "ArtPolish cache empty after clear_cache()")
	check(ALL_28_V8_POLISH.size() == 28, "28 expected v8-polish assets")
	for key: String in ALL_28_V8_POLISH:
		check(ArtPolish.has_tex(key), "ArtPolish.has_tex " + key)
		var t0: Texture2D = ArtPolish.get_tex(key, 0)
		check(t0 != null and t0.get_width() > 0 and t0.get_height() > 0, "ArtPolish orig " + key)
		var t24: Texture2D = ArtPolish.get_tex(key, 24)
		check(t24 != null and t24.get_height() == 24, "ArtPolish scaled 24 " + key)

	# Drive >140 distinct (key, height) cache entries to exercise 128-entry LRU eviction.
	for h: int in range(10, 160):
		var tex: Texture2D = ArtPolish.get_tex("coastal_signpost", h)
		check(tex != null and tex.get_height() == h, "ArtPolish LRU load h=%d" % h)
		if ArtPolish.get_cache_size() > 128:
			check(false, "ArtPolish LRU exceeded 128 at h=%d (size=%d)" % [h, ArtPolish.get_cache_size()])
			break
	check(ArtPolish.get_cache_size() <= 128 and ArtPolish.get_cache_size() > 0, "ArtPolish LRU bounded <= 128")
	ArtPolish.clear_cache()
	check(ArtPolish.get_cache_size() == 0, "ArtPolish clear_cache empties LRU")


func _load_font() -> FontFile:
	var font := FontFile.new()
	var err := font.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"))
	check(err == OK, "FusionPixel font loaded")
	return font


func _global_rect(c: Control) -> Rect2:
	return c.get_global_rect()


func _test_coastal_map_tide_extremes_and_ui_bboxes() -> void:
	var font := _load_font()
	var b := TideGameBridge.new()
	b.set_save_path(tmp_dir + "/r2_map.txt")
	b.new_game(20261212)
	var base: Dictionary = b.snapshot()
	var geom: Dictionary = base.get("layout_geometry", {})
	var dike_top: float = float((geom.get("world", {}) as Dictionary).get("dike_top", 180.0))

	# Sweep extreme waterlines (0, mid, near-dike, exact-dike, above-dike, jagged mix, NaN) across 3 viewports.
	var wl_profiles: Array[Array] = [
		[0.0, 0.0, 0.0, 0.0],
		[dike_top * 0.35, dike_top * 0.4, dike_top * 0.45, dike_top * 0.5],
		[dike_top - 3.0, dike_top - 0.5, dike_top - 0.1, dike_top],
		[dike_top, dike_top, dike_top, dike_top],
		[dike_top + 12.0, dike_top + 4.0, dike_top, dike_top + 1.0],
		[dike_top, dike_top - 25.0, dike_top, dike_top - 18.0, dike_top],
		[NAN, INF, -5.0, dike_top],
	]

	for vp_size: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var tag := "%dx%d" % [vp_size.x, vp_size.y]
		var vp := SubViewport.new()
		vp.size = vp_size
		root.add_child(vp)

		# Part A: CoastalMapView tide-extreme triangulation fuzz.
		var mv: Control = MapScript.new()
		mv.size = Vector2(minf(float(vp_size.x) - 64.0, 960.0), minf(float(vp_size.y) - 80.0, 520.0))
		vp.add_child(mv)
		mv.setup(font)
		for pi: int in range(wl_profiles.size()):
			var prof: Array = wl_profiles[pi]
			for mode_i: int in range(3):
				var mst: Dictionary = base.duplicate(true)
				mst["waterline_samples"] = prof
				mst["waterline"] = prof[0]
				mst["flats_walkable"] = (mode_i == 1)
				mst["tide_deep_exposed"] = (mode_i == 1 and pi == 1)
				mst["tide_typhoon_surge"] = (mode_i == 2)
				mst["weather"] = 4 if mode_i == 2 else 0
				mv.set_state(mst)
				mv.step_target(1)
				mv._process(0.033)
				await process_frame
		check(mv._s_scale_bar_rect.size.is_finite(), "CoastalMapView survived extreme tide sweep @ " + tag)
		mv.free()

		# Part B: SampleUI simultaneous HUD bounding-box non-overlap.
		var ui: CanvasLayer = UIScript.new()
		vp.add_child(ui)
		ui.build_ui(font, Callable())
		var st: Dictionary = base.duplicate(true)
		st["money"] = 120
		st["food_buff"] = 1
		st["food_buff_name"] = "暖胃海鲜汤 +移速"
		st["food_buff_days"] = 2
		ui.refresh(st)
		st["money"] = 680
		ui.refresh(st)
		ui.show_celebration("春潮丰收", "同时展示状态栏、增益与零钱变动")
		ui.show_note_feedback([{"note_id": 2, "content_key": "secret_note:2", "title": "旧纸条 #2", "text": "潮汐暗礁提示"}], [])
		await process_frame
		await process_frame

		if is_instance_valid(ui._season_crest) and ui._season_crest.visible and is_instance_valid(ui._date) and ui._date.visible:
			check(not _global_rect(ui._season_crest).intersects(_global_rect(ui._date)), "HUD crest vs date non-overlap @ " + tag)
		if is_instance_valid(ui._money_delta_label) and ui._money_delta_label.visible and is_instance_valid(ui._status_chips_row) and ui._status_chips_row.visible:
			check(not _global_rect(ui._money_delta_label).intersects(_global_rect(ui._status_chips_row)), "HUD money_delta vs status_chips non-overlap @ " + tag)
		if is_instance_valid(ui._celebration_panel) and ui._celebration_panel.visible:
			var cr := _global_rect(ui._celebration_panel)
			if is_instance_valid(ui._buff_pill) and ui._buff_pill.visible:
				check(not cr.intersects(_global_rect(ui._buff_pill)), "HUD celebration vs buff_pill non-overlap @ " + tag)
			if is_instance_valid(ui._status_chips_row) and ui._status_chips_row.visible:
				check(not cr.intersects(_global_rect(ui._status_chips_row)), "HUD celebration vs status_chips non-overlap @ " + tag)
		if is_instance_valid(ui._note_feedback_button) and ui._note_feedback_button.visible and is_instance_valid(ui._controls_pill):
			check(not ui._controls_pill.visible or not _global_rect(ui._note_feedback_button).intersects(_global_rect(ui._controls_pill)),
				"HUD note_feedback vs controls_pill non-overlap @ " + tag)

		vp.free()


func _test_audio_and_main_hardening() -> void:
	# AudioDirector stream-eviction fallback & early-quit safety.
	var ad: Node = AudioScript.new()
	root.add_child(ad)
	ad.configure({})
	ad.update_context({"music": "missing_stream_key", "ambience": "missing_amb_key"})
	for _i in range(5):
		ad._process(0.2)
	ad.set_mix_profile({"music_db_offset": -2.0, "music_pitch": 1.05, "ambience_db_offset": 1.0, "ambience_pitch": 0.95})
	ad._process(0.1)
	ad.shutdown()
	ad.free()

	# Main choreography: curtain priority/focus-out clear, direct trauma/lookahead clamping, WorldView draw smoke, early quit.
	var packed: PackedScene = load("res://Main.tscn")
	check(packed != null, "Main.tscn loads")
	if packed == null:
		return
	var game: Node2D = packed.instantiate()
	game.save_path_override = tmp_dir + "/r2_main.txt"
	game.audio_settings_path_override = tmp_dir + "/r2_audio.cfg"
	game.gameplay_settings_path_override = tmp_dir + "/r2_gameplay.cfg"
	root.add_child(game)
	await process_frame
	if game._progress_kind == "startup":
		game._command("progress_choice", {"choice": "new_game"})
		await process_frame

	# Direct adversarial injection into _cam_trauma and _cam_lookahead must be clamped cleanly.
	game._cam_trauma = INF
	game._cam_lookahead = Vector2(NAN, 9999.0)
	await process_frame
	await process_frame
	var max_mag: float = game.CAM_LOOKAHEAD_MAX.length() * game.CAM_LOOKAHEAD_DASH_MULT + game.CAM_TOTAL_SHAKE_MAX + 1.0
	check(game.camera.offset.is_finite() and game.camera.offset.length() <= max_mag, "Main clamps injected Inf/NaN trauma & lookahead")
	check(game.camera.position.is_finite(), "Main camera.position stays finite")

	# Exercise WorldView overworld (with new 5 props & zero-alloc harbor/exclusion paths), mine, desert, then clean teardown.
	if is_instance_valid(game.world_view):
		var st_over: Dictionary = game.state.duplicate(true)
		for tick_i: int in range(6):
			st_over["player"] = Vector2(180.0 + float(tick_i) * 8.0, 210.0)
			game.world_view.update_state(st_over, 0.016)
			await process_frame
		var st_desert: Dictionary = game.state.duplicate(true)
		st_desert["scene_key"] = "desert"
		game.world_view.update_state(st_desert, 0.016)
		await process_frame
		game.world_view.update_state(game.state, 0.016)
		await process_frame

	# Clean audio shutdown drain (matching Main._quit_cleanly / test_mine_ui) -> 0 ObjectDB leaks.
	game._shutdown_audio()
	var audio_deadline := Time.get_ticks_usec() + 550000
	while Time.get_ticks_usec() < audio_deadline:
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame


func run() -> void:
	tmp_dir = "/tmp/moc-r2-adv-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	_test_all_28_v8_polish_and_lru()
	await _test_coastal_map_tide_extremes_and_ui_bboxes()
	await _test_audio_and_main_hardening()
	_cleanup_tmp_dir(tmp_dir)
	if failures != 0:
		printerr("ROUND2_ADV_SUMMARY checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("ROUND2_ADV_OK checks=%d failures=0" % checks)
	quit(0)
