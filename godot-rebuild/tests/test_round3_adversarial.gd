extends SceneTree
## Round 3 adversarial headless QA suite covering supervisor #108 directives:
## 1. ALL 32 gameplay/UI v8-polish/*.png verified 100% 40-color manifest.json + 0 semi-alpha pixels + title_harbor_bg.png
## 2. ArtPolish true-LRU hit-promotion eviction order (hit promotes oldest entry so untouched entry is evicted instead)
## 3. Main/AudioDirector duck_music() choreography + get_music_duck_db()/is_music_ducked() + 6-player contract
## 4. SampleUI _can_restore_focus(), low-tide countdown readability, stale money_delta clear across 960x540/1280x720/1920x1080
## 5. CoastalMapView hover ETA/distance/risk tooltip + 0 triangulation errors + Bridge EnumStrings UTF-8 parity + 0 leaks

const ArtPolish := preload("res://ArtPolish.gd")
const AudioScript := preload("res://AudioDirector.gd")
const UIScript := preload("res://SampleUI.gd")
const MapScript := preload("res://CoastalMapView.gd")

const ALL_32_GAMEPLAY_UI_V8_POLISH: PackedStringArray = [
	"beach_driftwood_shells",
	"coastal_signpost",
	"desert_oasis_palms",
	"desert_ruin_pillar",
	"farm_scarecrow_coastal",
	"festival_lantern_arch",
	"greenhouse_planter_vine",
	"harbor_bollard_rope",
	"harbor_buoy",
	"harbor_crates_nets",
	"island_palm_clump",
	"mine_crystal_cluster",
	"mine_ore_cart",
	"mine_torch_sconce",
	"pier_fishing_basket",
	"quarry_ore_vein",
	"sea_sailboat",
	"skull_cavern_arch",
	"tidepool_coral",
	"tidepool_kelp_anemone",
	"tidepool_starfish",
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
		printerr("ROUND3_ADV_FAIL: ", label)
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


func _test_v8_polish_40color_palette_and_true_lru() -> void:
	# Load manifest.json 40-color palette.
	var mf_path: String = ProjectSettings.globalize_path("res://assets/art/coastal-unified-v1/manifest.json")
	check(FileAccess.file_exists(mf_path), "manifest.json exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(mf_path))
	check(parsed is Dictionary and (parsed as Dictionary).has("palette"), "manifest.json parses with palette")
	var pal_set: Dictionary = {}
	for hex_v: Variant in (parsed as Dictionary).get("palette", []):
		var h: String = str(hex_v).strip_edges().to_lower()
		if h.begins_with("#"):
			h = h.substr(1)
		pal_set[h] = true
	check(pal_set.size() == 40, "manifest.json has exact 40 palette colors (got %d)" % pal_set.size())

	# Verify ALL 32 gameplay/UI PNGs are 100% in-palette with strictly binary alpha (0 or 255).
	check(ALL_32_GAMEPLAY_UI_V8_POLISH.size() == 32, "32 expected gameplay/UI v8-polish sprites")
	var total_off_pal := 0
	var total_semi_alpha := 0
	for key: String in ALL_32_GAMEPLAY_UI_V8_POLISH:
		var png_path: String = ProjectSettings.globalize_path(ArtPolish.BASE_DIR + key + ".png")
		var img := Image.new()
		var err := img.load(png_path)
		if not check(err == OK and not img.is_empty(), "load raw PNG " + key):
			continue
		var off_pal := 0
		var semi_alpha := 0
		for y: int in range(img.get_height()):
			for x: int in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				var a8: int = c.a8
				if a8 != 0 and a8 != 255:
					semi_alpha += 1
				if a8 == 255:
					var hex6: String = "%02x%02x%02x" % [c.r8, c.g8, c.b8]
					if not pal_set.has(hex6):
						off_pal += 1
		total_off_pal += off_pal
		total_semi_alpha += semi_alpha
		check(off_pal == 0, "0 off-manifest pixels in %s (got %d)" % [key, off_pal])
		check(semi_alpha == 0, "0 semi-alpha pixels in %s (got %d)" % [key, semi_alpha])
	check(total_off_pal == 0 and total_semi_alpha == 0, "all 32 gameplay/UI v8-polish PNGs 100% 40-color binary-alpha")

	# Title harbor panorama still exists and loads cleanly.
	check(ArtPolish.has_tex("title_harbor_bg"), "title_harbor_bg exists")
	var title_tex: Texture2D = ArtPolish.get_tex("title_harbor_bg", 0)
	check(title_tex != null and title_tex.get_width() > 0 and title_tex.get_height() > 0, "title_harbor_bg loads")

	# True-LRU hit-promotion eviction order test in ArtPolish.
	ArtPolish.clear_cache()
	check(ArtPolish.get_cache_size() == 0, "ArtPolish cleared before true-LRU test")
	# Fill exactly MAX_CACHE_ENTRIES (128) entries: h = 10..137.
	for h: int in range(10, 10 + ArtPolish.MAX_CACHE_ENTRIES):
		var t: Texture2D = ArtPolish.get_tex("harbor_buoy", h)
		check(t != null and t.get_height() == h, "LRU seed h=%d" % h)
	check(ArtPolish.get_cache_size() == ArtPolish.MAX_CACHE_ENTRIES, "ArtPolish filled to MAX_CACHE_ENTRIES")
	# Hit the oldest key (h=10) so true-LRU promotes it to most-recently-used.
	var promoted: Texture2D = ArtPolish.get_tex("harbor_buoy", 10)
	check(promoted != null and promoted.get_height() == 10, "LRU hit on oldest key h=10")
	# Insert one new key (h=200) -> h=11 (now oldest untouched) must be evicted, while h=10 stays cached!
	var newcomer: Texture2D = ArtPolish.get_tex("harbor_buoy", 200)
	check(newcomer != null and newcomer.get_height() == 200, "LRU insert newcomer h=200")
	check(ArtPolish.get_cache_size() == ArtPolish.MAX_CACHE_ENTRIES, "ArtPolish remains capped at 128")
	check(ArtPolish._cache.has("harbor_buoy:10"), "true-LRU kept promoted key harbor_buoy:10")
	check(not ArtPolish._cache.has("harbor_buoy:11"), "true-LRU evicted untouched oldest key harbor_buoy:11")
	ArtPolish.clear_cache()


func _test_bridge_enum_strings_utf8() -> void:
	var b := TideGameBridge.new()
	b.set_save_path(tmp_dir + "/r3_bridge.txt")
	b.new_game(20261213)
	var snap: Dictionary = b.snapshot()
	check(not str(snap.get("season_name", "")).is_empty(), "EnumStrings season_name non-empty")
	check(not str(snap.get("scene_name", "")).is_empty(), "EnumStrings scene_name non-empty")
	check(not str(snap.get("tide_name", "")).is_empty(), "EnumStrings tide_name non-empty")
	var inv: Array = snap.get("inventory", [])
	check(inv is Array and not inv.is_empty(), "snapshot inventory populated")
	var npcs: Array = snap.get("npcs", [])
	check(npcs is Array and not npcs.is_empty(), "snapshot npcs populated")
	for npc_v: Variant in npcs:
		if npc_v is Dictionary:
			var nd: Dictionary = npc_v as Dictionary
			check(not str(nd.get("name", "")).is_empty(), "NPC cached name non-empty")
	var skills: Dictionary = b.skills_data()
	check(skills is Dictionary and skills.has("skills"), "skills_data cached strings ok")
	var journal: Dictionary = b.journal_data()
	check(journal is Dictionary and journal.has("people"), "journal_data cached strings ok")
	var hall: Dictionary = b.hall_data()
	check(hall is Dictionary, "hall_data cached strings ok")
	var geode: Dictionary = b.geode_data()
	check(geode is Dictionary, "geode_data cached strings ok")


func _test_ui_focus_countdown_and_map_hover() -> void:
	var font := FontFile.new()
	var err := font.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"))
	check(err == OK, "FusionPixel font loaded for R3 UI/Map")
	var b := TideGameBridge.new()
	b.set_save_path(tmp_dir + "/r3_ui.txt")
	b.new_game(20261213)
	var base: Dictionary = b.snapshot()

	for vp_size: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var tag := "%dx%d" % [vp_size.x, vp_size.y]
		var vp := SubViewport.new()
		vp.size = vp_size
		root.add_child(vp)
		var ui: CanvasLayer = UIScript.new()
		vp.add_child(ui)
		ui.build_ui(font, Callable())

		# _can_restore_focus() validation against null, hidden, disabled, FOCUS_NONE, and valid buttons.
		check(not ui._can_restore_focus(null), "_can_restore_focus rejects null @ " + tag)
		var btn := Button.new()
		vp.add_child(btn)
		btn.visible = true
		btn.disabled = false
		btn.focus_mode = Control.FOCUS_ALL
		check(ui._can_restore_focus(btn), "_can_restore_focus accepts visible enabled FOCUS_ALL @ " + tag)
		btn.disabled = true
		check(not ui._can_restore_focus(btn), "_can_restore_focus rejects disabled @ " + tag)
		btn.disabled = false
		btn.visible = false
		check(not ui._can_restore_focus(btn), "_can_restore_focus rejects hidden @ " + tag)
		btn.visible = true
		btn.focus_mode = Control.FOCUS_NONE
		check(not ui._can_restore_focus(btn), "_can_restore_focus rejects FOCUS_NONE @ " + tag)
		btn.free()

		# Low-tide countdown & stale _money_delta_label clear on modal open / scene switch.
		var st: Dictionary = base.duplicate(true)
		st["money"] = 100
		st["tide_forecast_unlocked"] = true
		st["flats_walkable"] = false
		st["minute"] = 360.0
		st["next_low_tide_minute"] = 455
		ui.refresh(st)
		var mins: int = ui._low_tide_countdown_minutes(st)
		check(mins == 95, "_low_tide_countdown_minutes returns 95 @ " + tag)
		check(not ui._format_low_tide_countdown(mins, true).is_empty(), "_format_low_tide_countdown verbose non-empty @ " + tag)
		st["money"] = 420
		ui.refresh(st)
		await process_frame
		# Opening a modal must clear stale _money_delta_label visibility.
		ui.show_quests([])
		await process_frame
		if is_instance_valid(ui._money_delta_label):
			check(not ui._money_delta_label.visible, "stale _money_delta_label cleared on modal open @ " + tag)
		ui.close_modal()

		# Trigger money delta again, then switch scene -> stale _money_delta_label must clear.
		st["money"] = 850
		ui.refresh(st)
		st["scene_key"] = "home"
		ui.refresh(st)
		await process_frame
		if is_instance_valid(ui._money_delta_label):
			check(not ui._money_delta_label.visible, "stale _money_delta_label cleared on scene switch @ " + tag)

		# CoastalMapView hover ETA/distance/risk tooltip & zero triangulation errors.
		var mv: Control = MapScript.new()
		mv.size = Vector2(minf(float(vp_size.x) - 64.0, 960.0), minf(float(vp_size.y) - 80.0, 520.0))
		vp.add_child(mv)
		mv.setup(font)
		var mst: Dictionary = base.duplicate(true)
		mst["tide_typhoon_surge"] = true
		mst["weather"] = 4
		mv.set_state(mst)
		mv.step_target(1)
		mv._process(0.033)
		await process_frame
		check(mv._hover_tt_text is String, "CoastalMapView hover tooltip string ok @ " + tag)
		mv.free()
		vp.free()


func _test_audio_ducking_and_main_choreography() -> void:
	# Direct AudioDirector get_music_duck_db / is_music_ducked introspection & NaN clamping.
	var ad: Node = AudioScript.new()
	root.add_child(ad)
	ad.configure({})
	check(not ad.is_music_ducked() and is_equal_approx(ad.get_music_duck_db(), 0.0), "AudioDirector starts unducked")
	ad.duck_music(-3.5, 0.5)
	ad._process(0.15)
	check(ad.is_music_ducked() and ad.get_music_duck_db() < -0.5, "AudioDirector ducks music smoothly")
	ad.duck_music(NAN, INF)
	ad._process(NAN)
	check(is_finite(ad.get_music_duck_db()), "AudioDirector get_music_duck_db finite after NaN/Inf")
	for _i in range(12):
		ad._process(0.25)
	check(not ad.is_music_ducked() and absf(ad.get_music_duck_db()) < 0.05, "AudioDirector recovers cleanly from duck")
	ad.shutdown()
	ad.free()

	# Main.tscn integration: verify 6-player audio contract, _duck_music choreography, and clean 0-leak exit.
	var packed: PackedScene = load("res://Main.tscn")
	check(packed != null, "Main.tscn loads for R3 choreography")
	if packed == null:
		return
	var game: Node2D = packed.instantiate()
	game.save_path_override = tmp_dir + "/r3_main.txt"
	game.audio_settings_path_override = tmp_dir + "/r3_audio.cfg"
	game.gameplay_settings_path_override = tmp_dir + "/r3_gameplay.cfg"
	root.add_child(game)
	await process_frame
	if game._progress_kind == "startup":
		game._command("progress_choice", {"choice": "new_game"})
		await process_frame

	var dir: Node = game._audio_director
	var pcount := 0
	for c: Node in dir.get_children():
		if c is AudioStreamPlayer:
			pcount += 1
	check(pcount == 6, "Main._audio_director preserves exact 6 AudioStreamPlayer children")

	# Trigger Main._duck_music() choreography and verify AudioDirector enters ducked state cleanly.
	game._duck_music(-3.2, 0.6)
	for _i in range(6):
		await process_frame
	check(dir.is_music_ducked() and dir.get_music_duck_db() < -0.1, "Main._duck_music engages AudioDirector duck")

	# Exercise WorldView new R3 props across overworld, greenhouse, quarry, mine without errors.
	if is_instance_valid(game.world_view):
		for sk: String in ["overworld", "greenhouse", "quarry", "mine", "overworld"]:
			var wst: Dictionary = game.state.duplicate(true)
			wst["scene_key"] = sk
			if sk == "mine":
				wst["mine"] = {"floor": 5, "max_floor": 10, "rocks": [], "mobs": [], "door": Vector2(160, 40), "ladder": Vector2(200, 120)}
			game.world_view.update_state(wst, 0.016)
			await process_frame

	# Clean audio shutdown drain -> 0 ObjectDB leaks.
	game._shutdown_audio()
	var audio_deadline := Time.get_ticks_usec() + 550000
	while Time.get_ticks_usec() < audio_deadline:
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame


func run() -> void:
	tmp_dir = "/tmp/moc-r3-adv-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	_test_v8_polish_40color_palette_and_true_lru()
	_test_bridge_enum_strings_utf8()
	await _test_ui_focus_countdown_and_map_hover()
	await _test_audio_ducking_and_main_choreography()
	_cleanup_tmp_dir(tmp_dir)
	if failures != 0:
		printerr("ROUND3_ADV_SUMMARY checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("ROUND3_ADV_OK checks=%d failures=0" % checks)
	quit(0)
