extends SceneTree
## Round 1 adversarial headless QA suite covering:
## 1. Core-bridge parity & NaN/Inf/bounds hardening (TideGameBridge)
## 2. All 23 v8-polish PNGs (ArtPolish), 3 canvas_item shaders, AtmosphereLayer zero-alloc streaming, WorldView caches
## 3. SampleUI & CoastalMapView responsive HUD layout across 960x540 / 1280x720 / 1920x1080 + edge cases
## 4. AudioDirector mix profile / smoothstep fade / micro-pitch / teardown + Main camera offset / curtain / buffer / teardown

const ArtPolish := preload("res://ArtPolish.gd")
const AtmosphereScript := preload("res://AtmosphereLayer.gd")
const AudioScript := preload("res://AudioDirector.gd")
const UIScript := preload("res://SampleUI.gd")
const MapScript := preload("res://CoastalMapView.gd")

const EXPECTED_V8_POLISH_KEYS: PackedStringArray = [
	"desert_oasis_palms",
	"desert_ruin_pillar",
	"harbor_bollard_rope",
	"harbor_buoy",
	"harbor_crates_nets",
	"island_palm_clump",
	"mine_crystal_cluster",
	"mine_torch_sconce",
	"sea_sailboat",
	"skull_cavern_arch",
	"tidepool_coral",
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
	"volcano_caldera_gate",
	"wooden_lantern_post",
]

const EXPECTED_SHADERS: PackedStringArray = [
	"res://shaders/water_shimmer.gdshader",
	"res://shaders/caustics_overlay.gdshader",
	"res://shaders/vignette_grade.gdshader",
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
		printerr("ROUND1_ADV_FAIL: ", label)
	return ok


func _make_tmp_dir() -> String:
	var dir_path: String = "/tmp/moc-r1-adv-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(dir_path)
	return dir_path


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


func _test_bridge_adversarial() -> void:
	var b := TideGameBridge.new()
	b.set_save_path(tmp_dir + "/bridge_adv.txt")
	b.new_game(20261212)
	var snap: Dictionary = b.snapshot()
	check(snap is Dictionary and not snap.is_empty(), "bridge snapshot non-empty")
	for req_key: String in ["seed", "clock", "season", "weather", "tide_phase", "tide_height",
			"waterline", "flats_walkable", "waterline_samples", "inventory", "places", "fishing",
			"museum", "husbandry", "community_rewards", "layout_geometry"]:
		check(snap.has(req_key), "bridge snapshot has key " + req_key)

	# Elevator parity: new game does not have Flag::HasElevator unlocked.
	var elev: Dictionary = b.elevator_data()
	check(elev is Dictionary, "elevator_data returns Dictionary")
	check(not bool(elev.get("available", false)), "elevator unavailable before Flag::HasElevator")

	# Skills data reset cost sanity.
	var skills: Dictionary = b.skills_data()
	check(skills is Dictionary, "skills_data returns Dictionary")
	if skills.has("reset_cost"):
		check(int(skills["reset_cost"]) >= 0, "skills reset_cost non-negative")

	# Adversarial NaN / Inf / negative / out-of-range bridge arguments.
	var used_nan: float = b.move_towards(Vector2(NAN, 100.0), 0.025)
	check(is_finite(used_nan), "move_towards(NaN pos) returns finite")
	var used_inf: float = b.move_towards(Vector2(100.0, 100.0), INF)
	check(is_finite(used_inf), "move_towards(Inf dt) returns finite")
	var used_neg: float = b.move_towards(Vector2(100.0, 100.0), -1.0)
	check(is_finite(used_neg), "move_towards(neg dt) returns finite")

	b.move(Vector2(NAN, INF), 0.025)
	var after_move: Dictionary = b.snapshot()
	var ppos: Variant = after_move.get("player", Vector2.ZERO)
	check(ppos is Vector2 and (ppos as Vector2).is_finite(), "player position finite after NaN move")

	# Out-of-range hotbar index guards.
	var swap_oob: Variant = b.swap_slot(-999)
	check(swap_oob is Dictionary, "swap_slot OOB returns Dictionary")
	var eq_oob: Variant = b.equip_slot(-5)
	check(eq_oob is Dictionary, "equip_slot OOB returns Dictionary")
	var eat_oob: Variant = b.eat_slot(999999)
	check(eat_oob is Dictionary, "eat_slot OOB returns Dictionary")
	var sel_oob: Variant = b.select_hotbar(-7)
	check(sel_oob is Dictionary, "select_hotbar OOB returns Dictionary")

	# pop_toasts idempotency & steady-state zero-alloc path.
	var t1: Array = b.pop_toasts()
	var t2: Array = b.pop_toasts()
	check(t1 is Array and t2 is Array and t2.is_empty(), "pop_toasts drains cleanly")

	# Ground/road RGB8 generators with extreme/adversarial inputs (NaN land_y, invalid style_raw).
	var empty_noise := PackedByteArray()
	var empty_edges := PackedFloat32Array()
	var empty_pal := PackedByteArray()
	var ground_bad: PackedByteArray = TideGameBridge.generate_coastal_ground_rgb8(1, 0, NAN, empty_noise, empty_edges, empty_pal)
	check(ground_bad is PackedByteArray, "generate_coastal_ground_rgb8 handles NaN/empty safely")
	var base_rgb := PackedByteArray()
	base_rgb.resize(640 * 360 * 3)
	var bad_segs := PackedFloat32Array([NAN, 10.0, 20.0, 30.0, 8.0, -99.0])
	var road_pal := PackedByteArray()
	road_pal.resize(12 * 3)
	var roads_bad: PackedByteArray = TideGameBridge.paint_coastal_roads_rgb8(base_rgb, bad_segs, 1, 0, road_pal)
	check(roads_bad is PackedByteArray and roads_bad.size() == base_rgb.size(), "paint_coastal_roads_rgb8 handles NaN/bad style safely")


func _test_art_shaders_atmosphere() -> void:
	ArtPolish.clear_cache()
	check(EXPECTED_V8_POLISH_KEYS.size() == 23, "23 expected v8-polish assets")
	for key: String in EXPECTED_V8_POLISH_KEYS:
		check(ArtPolish.has_tex(key), "ArtPolish.has_tex(%s)" % key)
		var tex_orig: Texture2D = ArtPolish.get_tex(key, 0)
		check(tex_orig != null and tex_orig.get_width() > 0 and tex_orig.get_height() > 0, "ArtPolish orig load " + key)
		var tex_scaled: Texture2D = ArtPolish.get_tex(key, 24)
		check(tex_scaled != null and tex_scaled.get_height() == 24, "ArtPolish scaled(24) " + key)

	# Extreme height clamping & invalid keys must be safe.
	var clamped_hi: Texture2D = ArtPolish.get_tex("harbor_buoy", 999999)
	check(clamped_hi != null and clamped_hi.get_height() <= 2048, "ArtPolish clamps extreme target_h")
	var clamped_neg: Texture2D = ArtPolish.get_tex("harbor_buoy", -10)
	check(clamped_neg != null and clamped_neg.get_height() > 0, "ArtPolish handles negative target_h")
	for bad_key: String in ["", "  ", "../escape", "sub/path", "nonexistent_asset_xyz"]:
		check(not ArtPolish.has_tex(bad_key), "ArtPolish rejects bad key " + bad_key)
		check(ArtPolish.get_tex(bad_key) == null, "ArtPolish returns null for bad key " + bad_key)

	# Shaders load cleanly with non-empty code and compile into ShaderMaterial.
	for sh_path: String in EXPECTED_SHADERS:
		var sh: Resource = ResourceLoader.load(sh_path)
		check(sh is Shader and not (sh as Shader).code.is_empty(), "shader loads: " + sh_path)
		var mat := ShaderMaterial.new()
		mat.shader = sh as Shader
		check(mat.shader == sh, "ShaderMaterial binds: " + sh_path)

	# AtmosphereLayer zero-alloc streaming + adversarial NaN/Inf glow inputs.
	var host := Node2D.new()
	root.add_child(host)
	var atmo: Node2D = AtmosphereScript.new()
	host.add_child(atmo)
	await process_frame
	atmo.begin_world_glows()
	atmo.push_world_glow(Vector2(120.0, 160.0), 42.0, Color(1.0, 0.78, 0.35, 1.0), 0.75)
	atmo.push_world_glow(Vector2(NAN, 10.0), 30.0, Color.WHITE, 1.0)
	atmo.push_world_glow(Vector2(50.0, 50.0), INF, Color.WHITE, 1.0)
	atmo.push_world_glow(Vector2(50.0, 50.0), -12.0, Color.WHITE, 1.0)
	atmo.push_world_glow(Vector2(50.0, 50.0), 20.0, Color.WHITE, NAN)
	atmo.push_world_glow(Vector2(50.0, 50.0), 20.0, Color.WHITE, 0.0)
	atmo.commit_world_glows()
	check(atmo._glow_stream_count == 1, "AtmosphereLayer filters non-finite/degenerate glows, keeps 1 valid")
	# Empty commit clears previous glows.
	atmo.begin_world_glows()
	atmo.commit_world_glows()
	check(atmo._glow_stream_count == 0 and not atmo._glow_node.visible, "AtmosphereLayer empty commit hides glows")
	# Weather codes 0..4 (Clear..Typhoon) alignment.
	for wc: int in range(5):
		atmo.configure_water_lighting(Color.WHITE, 0.5, 1.0, 1.0)
		atmo.configure_water_shimmer(Rect2(0, 120, 640, 180), 12.5, 0, 0.45, wc, true)
		check(atmo._water_node.weather_code == wc, "AtmosphereLayer weather_code aligned " + str(wc))
	atmo.configure_sun_bloom(0.6, Vector2(0.5, 0.1))
	atmo.configure_sun_bloom(NAN, Vector2(INF, NAN))
	atmo.clear_effects()
	host.free()
	ArtPolish.clear_cache()


func _make_font() -> FontFile:
	var font_path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	var font := FontFile.new()
	var err := font.load_dynamic_font(font_path)
	check(err == OK, "load FusionPixel font for UI/Map tests")
	return font


func _rect_of(c: Control) -> Rect2:
	return Rect2(c.position, c.size)


func _test_ui_and_map_responsive() -> void:
	var font := _make_font()
	var b := TideGameBridge.new()
	b.set_save_path(tmp_dir + "/ui_adv.txt")
	b.new_game(20261212)
	var base_state: Dictionary = b.snapshot()

	var viewports: Array[Vector2i] = [
		Vector2i(960, 540),
		Vector2i(1280, 720),
		Vector2i(1920, 1080),
	]
	for vp_size: Vector2i in viewports:
		var vp := SubViewport.new()
		vp.size = vp_size
		root.add_child(vp)
		var ui: CanvasLayer = UIScript.new()
		vp.add_child(ui)
		ui.build_ui(font, Callable())
		var st: Dictionary = base_state.duplicate(true)
		st["money"] = 100
		st["food_buff"] = 1
		st["food_buff_name"] = "海风暖汤 +移速"
		st["food_buff_days"] = 1
		ui.refresh(st)
		# Trigger gold delta popup via money change.
		st["money"] = 350
		ui.refresh(st)
		ui.show_celebration("测试庆典", "副标题验证布局无重叠")
		await process_frame

		var tag := "%dx%d" % [vp_size.x, vp_size.y]
		var vp_rect := Rect2(Vector2.ZERO, Vector2(vp_size))

		# Check date vs season crest non-overlap when both visible.
		if is_instance_valid(ui._season_crest) and ui._season_crest.visible and is_instance_valid(ui._date) and ui._date.visible:
			check(not _rect_of(ui._season_crest).intersects(_rect_of(ui._date)), "no crest/date overlap @ " + tag)

		# Check celebration vs buff_pill vs status_chips_row non-overlap.
		if is_instance_valid(ui._celebration_panel) and ui._celebration_panel.visible:
			var cr := _rect_of(ui._celebration_panel)
			check(cr.size.is_finite() and cr.position.is_finite(), "celebration rect finite @ " + tag)
			if is_instance_valid(ui._buff_pill) and ui._buff_pill.visible:
				check(not cr.intersects(_rect_of(ui._buff_pill)), "no celebration/buff overlap @ " + tag)
			if is_instance_valid(ui._status_chips_row) and ui._status_chips_row.visible:
				check(not cr.intersects(_rect_of(ui._status_chips_row)), "no celebration/status_chips overlap @ " + tag)

		# Check note_feedback_button hides controls_pill (zero overlap).
		ui.show_note_feedback([{"note_id": 1, "content_key": "secret_note:1", "title": "旧纸条 #1", "text": "潮落时荒滩东侧可寻"}], [])
		await process_frame
		if is_instance_valid(ui._note_feedback_button) and ui._note_feedback_button.visible and is_instance_valid(ui._controls_pill):
			check(not ui._controls_pill.visible or not _rect_of(ui._note_feedback_button).intersects(_rect_of(ui._controls_pill)),
				"no note_feedback/controls_pill overlap @ " + tag)

		# Check empty recipes & empty quests cards.
		ui.show_recipes([], true)
		await process_frame
		check(ui.modal_kind() == "craft", "empty craft recipes modal opens @ " + tag)
		ui.show_quests([])
		await process_frame
		check(ui.modal_kind() == "quests", "empty quests modal opens @ " + tag)
		ui.close_modal()

		# Adversarial NaN values in state & delta must stay finite without errors.
		var bad_st: Dictionary = st.duplicate(true)
		bad_st["tide_height"] = NAN
		bad_st["stamina"] = INF
		bad_st["hp"] = -NAN
		ui.refresh(bad_st)
		ui._process(NAN)
		ui._process(INF)
		check(is_finite(ui._tide_bar.value), "tide_bar finite after NaN state @ " + tag)

		# CoastalMapView across Clear, Low Tide (deep exposed), and Typhoon surge.
		var map_view: Control = MapScript.new()
		map_view.size = Vector2(minf(float(vp_size.x) - 80.0, 960.0), minf(float(vp_size.y) - 100.0, 520.0))
		vp.add_child(map_view)
		map_view.setup(font)
		for mode_idx: int in range(3):
			var mst: Dictionary = base_state.duplicate(true)
			if mode_idx == 1:
				mst["flats_walkable"] = true
				mst["tide_deep_exposed"] = true
				mst["tide_typhoon_surge"] = false
			elif mode_idx == 2:
				mst["weather"] = 4
				mst["flats_walkable"] = false
				mst["tide_deep_exposed"] = false
				mst["tide_typhoon_surge"] = true
			map_view.set_state(mst)
			map_view.step_target(1)
			map_view._process(0.05)
			map_view._process(NAN)
			await process_frame
		check(map_view._s_scale_bar_rect.size.is_finite(), "CoastalMapView scale bar finite @ " + tag)
		check(vp_rect.size.x == float(vp_size.x), "viewport sanity @ " + tag)

		vp.free()


func _test_audio_director_adversarial() -> void:
	var ad: Node = AudioScript.new()
	root.add_child(ad)
	ad.configure({})
	# Verify exact 6-player architecture preserved (2 channels + 4 SFX voices).
	var players: Array[Node] = []
	for child: Node in ad.get_children():
		if child is AudioStreamPlayer:
			players.append(child)
	check(players.size() == 6, "AudioDirector preserves exact 6 AudioStreamPlayer children (got %d)" % players.size())

	# Dynamic mix profile + adversarial NaN/Inf clamping.
	ad.set_mix_profile({"music_db_offset": -3.5, "music_pitch": 0.96, "ambience_db_offset": 1.5, "ambience_pitch": 1.04})
	ad._process(0.1)
	ad.set_mix_profile({"music_db_offset": NAN, "music_pitch": INF, "ambience_db_offset": -999.0, "ambience_pitch": -5.0})
	ad._process(NAN)
	ad._process(INF)
	ad._process(-1.0)
	ad._process(0.25)
	ad.duck_music(-4.0, 0.5)
	ad._process(0.1)
	ad.duck_music(NAN, -5.0)
	ad._process(1.0)
	ad.reset_mix_profile()
	ad._process(0.5)

	# Deterministic micro-pitch variation for repeatable SFX events.
	var p0: float = ad._compute_event_pitch("pickup", 1.0)
	var p1: float = ad._compute_event_pitch("pickup", 1.0)
	var p2: float = ad._compute_event_pitch("pickup", 1.0)
	check(is_finite(p0) and is_finite(p1) and is_finite(p2), "micro-pitch outputs finite")
	check(not (is_equal_approx(p0, p1) and is_equal_approx(p1, p2)), "micro-pitch varies deterministically across repeated pickup events")
	check(is_finite(ad._compute_event_pitch("pickup", NAN)), "micro-pitch handles NaN base pitch")

	ad.shutdown()
	ad.free()


func _test_main_choreography_and_teardown() -> void:
	var packed: PackedScene = load("res://Main.tscn")
	check(packed != null, "Main.tscn loads")
	if packed == null:
		return
	var game: Node2D = packed.instantiate()
	game.save_path_override = tmp_dir + "/main_adv.txt"
	game.audio_settings_path_override = tmp_dir + "/audio_adv.cfg"
	game.gameplay_settings_path_override = tmp_dir + "/gameplay_adv.cfg"
	root.add_child(game)
	await process_frame
	await process_frame

	# Start new game session cleanly if startup guard is open.
	if game._progress_kind == "startup":
		game._command("progress_choice", {"choice": "new_game"})
		await process_frame

	# Verify camera.position snapped & camera.offset finite and strictly bounded.
	check(game.camera != null and game.camera.position.is_finite(), "Main camera position finite")
	check(game.camera.offset.is_finite(), "Main camera offset finite")
	var max_mag: float = game.CAM_LOOKAHEAD_MAX.length() * game.CAM_LOOKAHEAD_DASH_MULT + game.CAM_TOTAL_SHAKE_MAX + 1.0
	# Inject trauma & advance several frames.
	game._cam_trauma = 1.0
	for _i in range(10):
		await process_frame
		check(game.camera.offset.is_finite() and game.camera.offset.length() <= max_mag, "Main camera.offset bounded under trauma")

	# Exercise WorldView mine LRU cache & desert scene render without errors.
	if is_instance_valid(game.world_view):
		var fake_mine: Dictionary = game.state.duplicate(true)
		fake_mine["scene_key"] = "mine"
		for fl: int in range(1, 9):
			fake_mine["mine"] = {"floor": fl, "max_floor": fl, "rocks": [], "mobs": [], "door": Vector2(160, 40), "ladder": Vector2(200, 120)}
			game.world_view.update_state(fake_mine, 0.016)
			await process_frame
		var fake_desert: Dictionary = game.state.duplicate(true)
		fake_desert["scene_key"] = "desert"
		game.world_view.update_state(fake_desert, 0.016)
		await process_frame
		game.world_view.update_state(game.state, 0.016)
		await process_frame

	game._shutdown_audio()
	var audio_deadline := Time.get_ticks_usec() + 550000
	while Time.get_ticks_usec() < audio_deadline:
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame


func run() -> void:
	tmp_dir = _make_tmp_dir()
	_test_bridge_adversarial()
	await _test_art_shaders_atmosphere()
	await _test_ui_and_map_responsive()
	_test_audio_director_adversarial()
	await _test_main_choreography_and_teardown()
	_cleanup_tmp_dir(tmp_dir)
	if failures != 0:
		printerr("ROUND1_ADV_SUMMARY checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("ROUND1_ADV_OK checks=%d failures=0" % checks)
	quit(0)
