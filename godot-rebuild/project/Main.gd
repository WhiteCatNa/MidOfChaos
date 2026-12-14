extends Node2D
## Godot owns presentation and input; the extension owns the one playable World.
const WorldSource = preload("res://WorldView.gd")
const TideNotes = preload("res://TideNotes.gd")
const OrchardPick = preload("res://OrchardPick.gd")
const UISource = preload("res://SampleUI.gd")
const AudioSource = preload("res://AudioDirector.gd")
# Repeatable gather/farm/machine/mine InteractKind enum values (matches src/World.hpp):
# Plot(2), Rock(3), Bubble(4), Drift(5), ShellBed(10), Sand(11), StrangePlant(14),
# Farm(16), MineRock(32), MineMob(34), Cask(54), Hive(55), Tapper(56),
# Keg(57), Jar(58), MushroomBox(59), RecycleBin(71), QuarryRock(73), WalnutBush(75).
# Excludes modals/teleports such as Elevator(60), DesertBus(72), GrandpaShrine(74).
const HOLD_INTERACT_KINDS: Array[int] = [2, 3, 4, 5, 10, 11, 14, 16, 32, 34, 54, 55, 56, 57, 58, 59, 71, 73, 75]
const INDOOR_MUSIC_SCENES := {
	"home": true, "shop": true, "saloon": true, "coop": true, "barn": true,
	"museum": true, "smith": true, "joja": true, "hall": true, "greenhouse": true, "carpenter": true, "movie": true
}
const CINEMA_SCORES:=["spring","summer","autumn","winter"]
const SILENT_SCENES := {"mine": true, "desert": true, "skull": true}
const MINE_SCENES := {"mine": true, "skull": true}
const FARM_SCENES := {"overworld": true, "greenhouse": true}
const COUNTER_MODALS := {"joja": true, "hall": true, "shipping": true, "shipping_book": true, "cast_space": true, "workshop": true, "movie_offer": true, "night_watch": true}
const MOVE_ACTIONS: PackedStringArray = ["left", "right", "up", "down"]
const CLICK_ENTITY_GROUPS: PackedStringArray = ["rocks", "bubbles", "drift", "plots", "npcs", "machines", "machine_sites", "fruit_trees"]
const MINE_ENTITY_KEYS: PackedStringArray = ["rocks", "mobs"]
const INTERACT_KIND_NPC: int = 1
const INTERACT_KIND_SAND: int = 11
const INTERACT_KIND_SHIPPING: int = 21
const INTERACT_KIND_FRUIT_TREE: int = 41
const INTERACT_KIND_MINE_MOB: int = 34
const INTERACT_KIND_ANIMAL: int = 35
const ROUTE_MAX_UNWALKABLE_REPLANS: int = 2
const ROUTE_MAX_CHASE_REPLANS: int = 6
const ROUTE_CHASE_REPLAN_INTERVAL: float = 0.25
const SFX_STORM_EXEMPT := {"door": true, "levelup": true, "fest": true}
const TOAST_QUEUE_MAX := 8
const CELEBRATION_QUEUE_MAX := 6
const MAX_FRAME_BURSTS := 4
const TRANSITION_NAVY: Color = Color(0.05, 0.08, 0.16, 1.0)
const TRANSITION_MINE: Color = Color(0.04, 0.05, 0.09, 1.0)
const TRANSITION_WARM: Color = Color(0.14, 0.10, 0.06, 1.0)
const TRANSITION_SAND: Color = Color(0.22, 0.16, 0.08, 1.0)
const TRANSITION_DAWN: Color = Color(0.98, 0.84, 0.58, 1.0)
enum TransitionState { IDLE, HOLD, FADE_OUT }
const TRANSITION_HOLD_SEC: float = 0.028
const TRANSITION_PRIORITY_SCENE: int = 0
const TRANSITION_PRIORITY_WARP: int = 1
const TRANSITION_PRIORITY_DAWN: int = 2
const CAM_LOOKAHEAD_MAX: Vector2 = Vector2(5.5, 3.5)
const CAM_LOOKAHEAD_DASH_MULT: float = 1.35
const CAM_LOOKAHEAD_IN_RATE: float = 5.2
const CAM_LOOKAHEAD_OUT_RATE: float = 6.8
const CAM_TRAUMA_DECAY: float = 2.6
const CAM_TRAUMA_MAX_OFFSET: float = 3.2
const CAM_TOTAL_SHAKE_MAX: float = 4.5
const CAM_TELEPORT_DIST_SQ: float = 784.0
const HITSTOP_MAX_SEC: float = 0.055
const INPUT_BUFFER_WINDOW: float = 0.14
const DASH_BUFFER_MAX_REMAIN: float = 0.15
const TOAST_GAP_SEC: float = 0.18
const CELEBRATION_GAP_SEC: float = 0.35
## Tests and alternate profiles set this absolute path before add_child/ready.
## The normal application uses its own user directory when it is empty.
@export var save_path_override: String = ""
@export var audio_settings_path_override: String = ""
@export var gameplay_settings_path_override: String = ""
@export var morning_autosave_override: int = -1
@export var photo_directory_override: String = ""
var _framing := false
var _shutter_pending := false
var _photo_epoch := 0
const AnimalLens = preload("res://AnimalLens.gd")
const AnimalPrints = preload("res://AnimalPrints.gd")
const GatherRibbon = preload("res://GatherRibbon.gd")
var _animal_lens: AnimalLens
var bridge: TideGameBridge
var world_view: SampleWorldView
var ui: SampleUI
var camera: Camera2D
var state: Dictionary = {}
var route: Array = []
var _previous_scene := ""
var _was_modal := false
var _refresh_time := 0.0
var _route_blocked_time := 0.0
var _route_replanned := false
var _route_replan_count: int = 0
var _route_chase_replans: int = 0
var _route_chase_timer: float = 0.0
var _window_focused := true
var _audio_director: Node
var _audio_levels: Dictionary = {}
var _audio_last_context: Dictionary = {}
var _audio_last_music := ""
var _audio_last_ambience := ""
var _audio_context_initialized := false
var _audio_settings_error := ""
var _audio_door_serial := 0
var _quitting := false
var _sleep_previews: Array = []
var _mine_story_seen := 0
var _session_started := false
var _morning_autosave_enabled := false
var _progress_kind := ""
var _save_intent := ""
var _pending_save_token := 0
# Fishing's session token belongs to Bridge and is distinct from save tokens.
var _fish_session := 0
var _fish_axis := 0
var _fish_active := false
var _fish_paused := false
var _fish_pause_owned := false
var _journal_epoch := 0
var _note_event_seq := 0
var _fx_initialized := false
var _fx_scene := ""
var _fx_day := -1
var _fx_money := 0
var _fx_hp := 100.0
var _fx_inv: Dictionary = {}
var _fx_inv_ref: Variant = null
var _fx_farm: Dictionary = {}
var _fx_farm_ref: Variant = null
var _fx_fruit_trees_mask: int = 0
var _fx_fruit_trees_ref: Variant = null
var _fx_mobs: Dictionary = {}
var _fx_rocks_broken := 0
var _fx_broken_rocks: Dictionary = {}
var _fx_mine_rocks_ref: Variant = null
var _fx_mine_mobs_ref: Variant = null
var _fx_pending_prof := -1
var _fx_knockout_count := 0
var _fx_rescue_count := 0
var _fx_frame_id := -1
var _fx_frame_popup_slot := 0
var _fx_frame_bursts := 0
var _fx_frame_sfx: Dictionary = {}
var _tide_bell_armed := false
var _toast_queue: Array[String] = []
var _toast_cooldown: float = 0.0
var _toast_was_busy: bool = false
var _celebration_queue: Array[Dictionary] = []
var _celebration_cooldown: float = 0.0
var _celebration_was_busy: bool = false
var _cam_synced := false
var _cam_last_pos := Vector2.INF
var _cam_last_zoom := Vector2.ZERO
var _cam_world_bounds: Vector2 = Vector2(640.0, 360.0)
var _cam_half_view := Vector2(160,90)
var _cam_lookahead: Vector2 = Vector2.ZERO
var _sea_view := 0.0
var _cam_trauma: float = 0.0
var _cam_shake_phase: float = 0.0
var _cam_last_player_pos: Vector2 = Vector2.INF
var _hitstop_timer: float = 0.0
var _suppress_next_pickup_fx := false
var _first_care_sound := false
# A chart pin guides the player beside a resident. It never opens a
# conversation, even when the final step overlaps another interaction.
var _chart_resident: Dictionary = {}
var _animal_destination: Dictionary = {}
var _pending_click_interact := false
var _pending_click_target: Dictionary = {}
var _hold_interact_timer := 0.0
var _hold_interact_armed: bool = false
var _dash_buffer_timer: float = 0.0
var _interact_buffer_timer: float = 0.0
var _eat_buffer_timer: float = 0.0
var _quest_sync_day := -1
var _quest_sync_scene := ""
var _dash_timer := 0.0
var _dash_cooldown := 0.0
var _dash_dir := Vector2.ZERO
var _dash_ghost_accum := 0.0
var _talked_npcs_today: Dictionary = {}
var _talked_day := -1
var _has_quest_beacon := false
var _action_combo := 0
var _action_combo_timer := 0.0
var _transition_layer: CanvasLayer = null
var _transition_rect: ColorRect = null
var _transition_state: int = TransitionState.IDLE
var _transition_hold_time: float = 0.0
var _transition_time: float = 0.0
var _transition_duration: float = 0.16
var _transition_peak_alpha: float = 0.65
var _transition_color: Color = TRANSITION_NAVY
var _transition_priority: int = TRANSITION_PRIORITY_SCENE
var _transition_frame_id: int = -1
var _suppress_next_transition: bool = false
var _cam_impulse_dir: Vector2 = Vector2.ZERO
var _cam_impulse_strength: float = 0.0
var _cam_impulse_time: float = 0.0
var _cam_impulse_duration: float = 0.12
var _atmo_time: float = 0.0
var _atmo_sync_accum: float = 0.0
var _atmo_last_scene: String = ""
var _atmo_last_weather: String = ""
var _atmo_last_season: int = -1
var _atmo_last_typhoon: bool = false
var _fallback_atmo_layer: Node = null
var _atmo_fallback_checked: bool = false
var _audio_mix_profile: Dictionary = {
	"music_db_offset": 0.0,
	"ambience_db_offset": 0.0,
	"music_pitch": 1.0,
	"ambience_pitch": 1.0,
}
var _audio_mix_sync_accum: float = 0.0
var _audio_mix_synced: bool = false
var _audio_mix_last_mdb: float = 0.0
var _audio_mix_last_adb: float = 0.0
var _audio_mix_last_mp: float = 1.0
var _audio_mix_last_ap: float = 1.0

static func _as_bool(value: Variant, fallback: bool = false) -> bool:
	return value if value is bool else fallback

static func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}

static func _as_array(value: Variant) -> Array:
	return value as Array if value is Array else []

static func _int_or(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float and is_finite(value):
		return int(value)
	if value is String and (value as String).is_valid_int():
		return int(value)
	return fallback

static func _float_or(value: Variant, fallback: float = 0.0) -> float:
	if value is float and is_finite(value):
		return value
	if value is int:
		return float(value)
	return fallback

static func _finite_vec2(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if value is Vector2:
		var v: Vector2 = value
		if is_finite(v.x) and is_finite(v.y):
			return v
	return fallback

static func _has_modifier(key_event: InputEventKey) -> bool:
	return key_event.ctrl_pressed or key_event.meta_pressed or key_event.alt_pressed

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_install_inputs()
	bridge = TideGameBridge.new()
	var save_path := _configured_save_path()
	if save_path.is_absolute_path():
		DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	bridge.set_save_path(save_path)
	bridge.new_game(20261106)
	world_view = WorldSource.new()
	add_child(world_view)
	var font_path := "res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"
	if not ResourceLoader.exists(font_path):
		font_path = "res://assets/fonts/NotoSansSC-Regular.otf"
	var font: FontFile = load(font_path) as FontFile
	if font != null:
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font.hinting = TextServer.HINTING_NONE
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	world_view.setup(font)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	_fit_game_window()
	get_viewport().size_changed.connect(_refit_camera)
	ui = UISource.new()
	add_child(ui)
	ui.build_ui(font, world_view.icon)
	ui.shipping_quantity_available = bridge.has_method("interact_player")
	ui.shipping_book_available = bridge.has_method("shipping_book") and bridge.has_method("transfer_shipping")
	ui.telescope_available=bridge.has_method("night_watch") and bridge.has_method("begin_night_watch") and bridge.has_method("watch_bearing")
	ui.set_portrait_provider(world_view.portrait)
	ui.set_livestock_provider(world_view.herd_portrait)
	ui.command.connect(_command)
	_setup_transition_curtain()
	_setup_audio()
	_load_gameplay_settings()
	if ui.has_method("set_morning_autosave"):
		ui.call("set_morning_autosave", _morning_autosave_enabled)
	_refresh()
	_session_started = str(state.get("save_status","unavailable")) == "missing"
	if _session_started:
		_reset_fx_baseline(state)
		_quest_sync_day = _int_or(state.get("day"), -1)
		_quest_sync_scene = str(state.get("scene_key", "overworld"))
		_update_quest_state(bridge.quest_list())
		ui.mark_start()
		ui.show_message("点「去果树」带路，按 T 看外婆的潮笺。")
	else:
		_show_progress("startup",str(state.get("save_access_error","")))
	if OS.get_cmdline_user_args().has("--capture"):
		_capture_samples()

func _configured_audio_settings_path() -> String:
	if not audio_settings_path_override.is_empty():
		return audio_settings_path_override if audio_settings_path_override.is_absolute_path() else ""
	return ProjectSettings.globalize_path("user://audio-settings.cfg")

func _configured_gameplay_settings_path() -> String:
	if not gameplay_settings_path_override.is_empty():
		return gameplay_settings_path_override if gameplay_settings_path_override.is_absolute_path() else ""
	if not save_path_override.is_empty() or DisplayServer.get_name() == "headless":
		return ""
	return ProjectSettings.globalize_path("user://gameplay-settings.cfg")

func _load_gameplay_settings() -> void:
	if morning_autosave_override == 0:
		_morning_autosave_enabled = false
		return
	if morning_autosave_override == 1:
		_morning_autosave_enabled = true
		return
	var path := _configured_gameplay_settings_path()
	if path.is_empty():
		_morning_autosave_enabled = false
		return
	_morning_autosave_enabled = true
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var version: Variant = config.get_value("gameplay", "version", 0)
	if typeof(version) != TYPE_INT or int(version) != 1:
		return
	var saved: Variant = config.get_value("gameplay", "morning_autosave", true)
	if saved is bool:
		_morning_autosave_enabled = saved

func _persist_config_atomic(path: String, config: ConfigFile, verify_cb: Callable) -> bool:
	if path.is_empty() or DirAccess.dir_exists_absolute(path):
		return false
	var parent := path.get_base_dir()
	while not parent.is_empty():
		if FileAccess.file_exists(parent) and not DirAccess.dir_exists_absolute(parent):
			return false
		var next := parent.get_base_dir()
		if next == parent:
			break
		parent = next
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var temporary := path + ".tmp-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var error := config.save(temporary)
	if error == OK:
		var validation := ConfigFile.new()
		error = validation.load(temporary)
		if error == OK and verify_cb.is_valid():
			var verified_ok: Variant = verify_cb.call(validation)
			if not (verified_ok is bool and verified_ok == true):
				error = ERR_INVALID_DATA
	if error == OK:
		error = DirAccess.rename_absolute(temporary, path)
	if FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return error == OK

func _save_gameplay_settings(enabled: bool) -> bool:
	var path := _configured_gameplay_settings_path()
	if path.is_empty():
		return true
	var config := ConfigFile.new()
	config.set_value("gameplay", "version", 1)
	config.set_value("gameplay", "morning_autosave", enabled)
	var verify_cb := func(validation: ConfigFile) -> bool:
		var verified: Variant = validation.get_value("gameplay", "morning_autosave", null)
		return verified is bool and verified == enabled
	return _persist_config_atomic(path, config, verify_cb)

func is_morning_autosave_enabled() -> bool:
	return _morning_autosave_enabled

func set_morning_autosave(enabled: bool, persist: bool = true) -> bool:
	if persist and not _save_gameplay_settings(enabled):
		return false
	_morning_autosave_enabled = enabled
	if ui != null and ui.has_method("set_morning_autosave"):
		ui.call("set_morning_autosave", _morning_autosave_enabled)
	return true

func _audio_value_valid(value: Variant) -> bool:
	var t := typeof(value)
	return (t == TYPE_INT or t == TYPE_FLOAT) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 1.0

func _load_audio_settings() -> void:
	# Unity buses preserve the Director's own music/ambience/SFX trims once.
	_audio_levels.clear()
	for channel: String in AudioSource.BUS_NAMES:
		_audio_levels[channel] = 1.0
	_audio_settings_error = ""
	var path := _configured_audio_settings_path()
	if path.is_empty():
		_audio_settings_error = "声音设置路径不可用，已使用默认音量。"
		return
	var config := ConfigFile.new()
	var error := config.load(path)
	if error == ERR_FILE_NOT_FOUND: return
	if error != OK:
		_audio_settings_error = "声音设置无法读取，已使用默认音量。"
		return
	if not config.has_section_key("audio", "version"):
		_audio_settings_error = "声音设置不完整，已使用默认音量。"
		return
	var version: Variant = config.get_value("audio", "version")
	if typeof(version) != TYPE_INT or version != 1:
		_audio_settings_error = "声音设置版本不可用，已使用默认音量。"
		return
	var loaded: Dictionary = {}
	for channel: String in AudioSource.BUS_NAMES:
		if not config.has_section_key("volume", channel):
			_audio_settings_error = "声音设置不完整，已使用默认音量。"
			return
		var value: Variant = config.get_value("volume", channel)
		if not _audio_value_valid(value):
			_audio_settings_error = "声音设置包含无效音量，已使用默认音量。"
			return
		loaded[channel] = float(value)
	_audio_levels = loaded

func _setup_audio() -> void:
	if is_instance_valid(_audio_director): return
	_load_audio_settings()
	var streams: Dictionary = {}
	var resources := {
		"day":"natural-v2/coastal_guitar_light_v2.wav",
		"night":"natural-v2/coastal_piano_gentle_v2.wav",
		"sea":"natural-sea-v1/shore_real_loop.wav",
		"door":"door.ogg",
		"pickup":"pickup.ogg",
		"till":"till.ogg",
		"fest":"fest.ogg",
		"water":"sfx-v1/water.wav",
		"harvest":"sfx-v1/harvest.wav",
		"coin":"sfx-v1/coin.wav",
		"tide_bell":"sfx-v1/tide_bell.wav",
		"swing":"sfx-v1/swing.wav",
		"hit":"sfx-v1/hit.wav",
		"hurt":"sfx-v1/hurt.wav",
		"levelup":"sfx-v1/levelup.wav",
		"ui_tick":"sfx-v1/ui_tick.wav",
		"fish_cast_water":"fishing-v1/cast_water.wav",
		"fish_caught":"fishing-v1/caught.wav",
		"fish_escaped":"fishing-v1/escaped.wav",
		"fish_cancel":"fishing-v1/cancel.wav"
	}
	for reply:String in AudioSource.HERD_CALLS+AudioSource.HERD_STATIONS:
		resources[reply]="herd-v1/"+reply+".wav"
	for score:String in CINEMA_SCORES:
		resources["film_"+score]="cinema-v1/"+score+".wav"
	for key: String in resources:
		var path: String = "res://assets/audio/" + str(resources[key])
		if ResourceLoader.exists(path):
			var stream: Resource = load(path)
			if stream is AudioStream: streams[key] = stream
	_audio_director = AudioSource.new()
	add_child(_audio_director)
	if not _audio_director.configure(streams):
		remove_child(_audio_director)
		_audio_director.queue_free()
		_audio_director = null
		_audio_settings_error = "声音暂时无法启用。"
		return
	for channel: String in _audio_levels:
		_audio_director.set_volume(channel, float(_audio_levels[channel]))

func _duck_music(duck_db: float = -3.0, duration: float = 0.75) -> void:
	if not is_instance_valid(_audio_director) or not _audio_director.has_method("duck_music"):
		return
	if not is_finite(duck_db) or not is_finite(duration) or duration <= 0.0:
		return
	_audio_director.call("duck_music", duck_db, duration)

func _sync_audio_mix_profile(force: bool = false) -> void:
	if not is_instance_valid(_audio_director) or not _audio_director.has_method("set_mix_profile") or state.is_empty():
		return
	var scene: String = str(state.get("scene_key", ""))
	var minute: float = _float_or(state.get("minute"), 720.0)
	var season: int = clampi(_int_or(state.get("season"), 0), 0, 3)
	var weather: String = str(state.get("weather", "晴"))
	var typhoon: bool = _as_bool(state.get("tide_typhoon_surge", false))
	var storm: bool = typhoon or weather.contains("风") or weather.contains("雷")
	var rainy: bool = storm or weather.contains("雨")
	var tide_h: float = clampf(_float_or(state.get("tide_height"), 0.5), 0.0, 1.0)
	var spring_tide: bool = _as_bool(state.get("is_spring_tide", false))
	var in_boat: bool = _as_bool(state.get("in_boat", false))
	var modal_open: bool = ui != null and ui.is_modal_open()
	var is_night: bool = minute < 300.0 or minute >= 1200.0
	var music_db: float = 0.0
	var amb_db: float = 0.0
	var music_pitch: float = 1.0
	var amb_pitch: float = 1.0
	if scene == "overworld":
		# Tide height swells surf loudness and cadence; shoreline proximity vs inland quarry
		# modulates surf presence organically without altering channel targets.
		amb_db = lerpf(-3.0, 1.8, tide_h)
		var player_pos: Vector2 = _finite_vec2(state.get("player"), Vector2(320.0, 220.0))
		var geom_raw: Variant = state.get("layout_geometry")
		var geom_dict: Dictionary = geom_raw as Dictionary if geom_raw is Dictionary else {}
		var world_geom: Dictionary = _as_dict(geom_dict.get("world"))
		var dike_top: float = _float_or(geom_dict.get("dike_top", world_geom.get("dike_top", 180.0)), 180.0)
		var shore_t: float = clampf((dike_top + 78.0 - player_pos.y) / 92.0, 0.0, 1.0)
		var quarry_t: float = clampf((player_pos.x - 460.0) / 80.0, 0.0, 1.0)
		amb_db += lerpf(-1.2, 1.15, shore_t) - quarry_t * 0.85
		if spring_tide:
			amb_db += 0.8
		if storm:
			amb_db += 2.2
		elif rainy:
			amb_db += 1.2
		if in_boat:
			amb_db += 1.5
		if is_night:
			amb_db -= 1.0
			music_db -= 0.7
			music_pitch = 0.992
		elif season == 1 and not rainy:
			music_pitch = 1.006
		elif season == 3:
			music_pitch = 0.994
		if storm:
			music_db -= 1.6
		elif rainy:
			music_db -= 0.8
		amb_pitch = 0.94 + tide_h * 0.09 + (0.045 if storm else (0.02 if rainy else 0.0)) + (0.015 if spring_tide else 0.0) + shore_t * 0.012
		if _fish_active or modal_open:
			music_db -= 1.5
			amb_db -= 1.6
	elif scene=="movie" and ui!=null and is_instance_valid(ui._screening):
		music_db=-1.0
		music_pitch=1.0
	elif INDOOR_MUSIC_SCENES.has(scene):
		if scene == "saloon":
			music_db = -1.0
			music_pitch = 1.012
		elif scene == "greenhouse":
			music_db = -1.6
			music_pitch = 1.004
		elif scene == "museum":
			music_db = -3.0
			music_pitch = 0.985
		elif scene == "smith":
			music_db = -2.4
			music_pitch = 0.988
		elif scene == "coop" or scene == "barn":
			music_db = -2.5
			music_pitch = 0.994
		elif scene == "hall" or scene == "joja":
			music_db = -2.0
			music_pitch = 1.0
		else:
			music_db = -2.2
			music_pitch = 0.992
		if modal_open:
			music_db -= 1.0
	var next_mdb: float = clampf(music_db, -8.0, 2.5)
	var next_adb: float = clampf(amb_db, -10.0, 4.0)
	var next_mp: float = clampf(music_pitch, 0.97, 1.03)
	var next_ap: float = clampf(amb_pitch, 0.90, 1.12)
	if not force and _audio_mix_synced and is_equal_approx(next_mdb, _audio_mix_last_mdb) and is_equal_approx(next_adb, _audio_mix_last_adb) and is_equal_approx(next_mp, _audio_mix_last_mp) and is_equal_approx(next_ap, _audio_mix_last_ap):
		return
	_audio_mix_last_mdb = next_mdb
	_audio_mix_last_adb = next_adb
	_audio_mix_last_mp = next_mp
	_audio_mix_last_ap = next_ap
	_audio_mix_synced = true
	_audio_mix_profile["music_db_offset"] = next_mdb
	_audio_mix_profile["ambience_db_offset"] = next_adb
	_audio_mix_profile["music_pitch"] = next_mp
	_audio_mix_profile["ambience_pitch"] = next_ap
	_audio_director.call("set_mix_profile", _audio_mix_profile)

func _sync_projection() -> void:
	# Pausing the film and leaving the window are independent. Resuming one
	# must not clear the other, including behind the quit confirmation.
	var halted:=not _window_focused
	if ui!=null and is_instance_valid(ui._screening):
		ui._screening.suspended=halted or not _progress_kind.is_empty()
		halted=ui._screening.suspended or ui._screening.paused
	if is_instance_valid(_audio_director) and _audio_director.has_method("set_paused"):
		_audio_director.call("set_paused",halted)

func _refresh_audio_context() -> void:
	if not is_instance_valid(_audio_director): return
	var scene := str(state.get("scene_key", ""))
	var music := ""
	var ambience := ""
	if scene == "overworld":
		var minute := _float_or(state.get("minute"), 0.0)
		music = "night" if minute < 300.0 or minute >= 1200.0 else "day"
		ambience = "sea"
	elif scene=="movie" and ui!=null and is_instance_valid(ui._screening):
		music="film_"+CINEMA_SCORES[clampi(_int_or(state.get("season"),0),0,3)]
	elif INDOOR_MUSIC_SCENES.has(scene):
		music = "night"
	elif SILENT_SCENES.has(scene):
		# These scenes have no accepted music or ambience yet.
		music = ""
		ambience = ""
	var context_changed: bool = not _audio_context_initialized or music != _audio_last_music or ambience != _audio_last_ambience
	if context_changed:
		var context := {"music": music, "ambience": ambience}
		if _audio_director.update_context(context):
			_audio_last_music = music
			_audio_last_ambience = ambience
			_audio_last_context = context
			_audio_context_initialized = true
	if context_changed or not _audio_mix_synced:
		_sync_audio_mix_profile(true)

func _interact_with_audio() -> Dictionary:
	var before := str(bridge.call("current_scene_key")) if bridge.has_method("current_scene_key") else str(bridge.snapshot().get("scene_key", ""))
	var response: Dictionary = bridge.call("interact_player") if bridge.has_method("interact_player") else bridge.interact()
	var after := str(bridge.call("current_scene_key")) if bridge.has_method("current_scene_key") else str(bridge.snapshot().get("scene_key", ""))
	if before != after and is_instance_valid(_audio_director):
		_audio_door_serial += 1
		_audio_director.handle_event("door", true, "door:" + str(_audio_door_serial))
	return response

# Only a committed action can start a voice. Inspecting an egg,
# selecting a different herd member or restoring a save is silent.
func _herd_reply(result: Dictionary) -> bool:
	if result.get("kind")!="husbandry_action" or result.get("ok")!=true or not is_instance_valid(_audio_director): return false
	var sound := ""
	match result.get("action"):
		"incubate": sound="herd_warm"
		"pasture": sound="herd_open"
		"bring_in": sound="herd_close"
		"care","pet","collect":
			var kind := _int_or(result.get("animal_kind"),-1)
			if result.get("first_care")==true and kind>=0 and kind<AudioSource.HERD_CALLS.size():
				sound=AudioSource.HERD_CALLS[kind]
	if sound.is_empty(): return false
	var resting: bool = state.get("scene_key") in ["barn","coop"] and _float_or(state.get("minute"),0.0)>=1260.0
	if resting and AudioSource.HERD_CALLS.has(sound):
		return _audio_director.handle_event(sound,true,"",0.94,-6.0)
	return _audio_director.handle_event(sound,true)

func _persist_audio_settings(levels: Dictionary) -> bool:
	var path := _configured_audio_settings_path()
	if path.is_empty():
		return false
	var config := ConfigFile.new()
	config.set_value("audio", "version", 1)
	for channel: String in AudioSource.BUS_NAMES:
		config.set_value("volume", channel, levels[channel])
	var verify_cb := func(validation: ConfigFile) -> bool:
		for channel: String in AudioSource.BUS_NAMES:
			var verified: Variant = validation.get_value("volume", channel, null)
			if not _audio_value_valid(verified) or not is_equal_approx(float(verified), float(levels[channel])):
				return false
		return true
	return _persist_config_atomic(path, config, verify_cb)

func _show_audio_settings(error: String = "") -> void:
	var settings := _audio_levels.duplicate()
	settings["error"] = error if not error.is_empty() else _audio_settings_error
	if ui.has_method("show_audio_settings"):
		ui.call("show_audio_settings", settings)
	else:
		ui.show_message("声音设置暂时无法打开。")

func _update_audio_settings(error: String = "") -> void:
	if ui.has_method("update_audio_settings"):
		ui.call("update_audio_settings", _audio_levels.duplicate(), error)
	elif not error.is_empty():
		ui.show_message(error)

func _set_audio_volume(payload: Dictionary) -> bool:
	var channel: Variant = payload.get("channel")
	var value: Variant = payload.get("value")
	if not channel is String or not AudioSource.BUS_NAMES.has(channel) or not _audio_value_valid(value) or not is_instance_valid(_audio_director):
		_update_audio_settings("音量设置无效，请重新选择。")
		return false
	var previous := float(_audio_levels[channel])
	if not _audio_director.set_volume(channel, float(value)):
		_update_audio_settings("声音设置暂时无法应用。")
		return false
	var proposed := _audio_levels.duplicate()
	proposed[channel] = float(value)
	if not _persist_audio_settings(proposed):
		_audio_director.set_volume(channel, previous)
		_update_audio_settings("未能保存声音设置，已保留原来的音量。")
		return false
	_audio_levels = proposed
	_audio_settings_error = ""
	_update_audio_settings()
	return true

func _shutdown_audio() -> void:
	if is_instance_valid(_audio_director): _audio_director.shutdown()

func _setup_transition_curtain() -> void:
	if is_instance_valid(_transition_layer):
		return
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "SceneTransitionLayer"
	_transition_layer.layer = 50
	add_child(_transition_layer)
	_transition_rect = ColorRect.new()
	_transition_rect.name = "SceneTransitionCurtain"
	_transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_rect.anchor_left = 0.0
	_transition_rect.anchor_top = 0.0
	_transition_rect.anchor_right = 1.0
	_transition_rect.anchor_bottom = 1.0
	_transition_rect.offset_left = 0.0
	_transition_rect.offset_top = 0.0
	_transition_rect.offset_right = 0.0
	_transition_rect.offset_bottom = 0.0
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_rect.focus_mode = Control.FOCUS_NONE
	_transition_rect.color = Color(TRANSITION_NAVY.r, TRANSITION_NAVY.g, TRANSITION_NAVY.b, 0.0)
	_transition_rect.visible = false
	_transition_layer.add_child(_transition_rect)

func _trigger_transition_curtain(color: Color, duration: float = 0.16, peak_alpha: float = 0.65, priority: int = TRANSITION_PRIORITY_SCENE) -> void:
	if not is_instance_valid(_transition_rect):
		return
	if not is_finite(duration) or duration <= 0.0 or not is_finite(peak_alpha) or peak_alpha <= 0.0:
		_clear_transition_curtain()
		return
	var fid: int = Engine.get_process_frames()
	if _transition_state != TransitionState.IDLE and priority < _transition_priority:
		if _transition_frame_id == fid or _transition_state == TransitionState.HOLD:
			return
	_transition_frame_id = fid
	_transition_priority = priority
	var safe_col: Color = color if (is_finite(color.r) and is_finite(color.g) and is_finite(color.b)) else TRANSITION_NAVY
	_transition_color = Color(clampf(safe_col.r, 0.0, 1.0), clampf(safe_col.g, 0.0, 1.0), clampf(safe_col.b, 0.0, 1.0), 1.0)
	_transition_duration = clampf(duration, 0.05, 0.45)
	_transition_hold_time = TRANSITION_HOLD_SEC
	_transition_time = _transition_duration
	_transition_peak_alpha = clampf(peak_alpha, 0.05, 0.85)
	_transition_state = TransitionState.HOLD
	_transition_rect.color = Color(_transition_color.r, _transition_color.g, _transition_color.b, _transition_peak_alpha)
	_transition_rect.visible = true

func _clear_transition_curtain() -> void:
	_transition_state = TransitionState.IDLE
	_transition_hold_time = 0.0
	_transition_time = 0.0
	_transition_priority = TRANSITION_PRIORITY_SCENE
	_transition_frame_id = -1
	if is_instance_valid(_transition_rect):
		_transition_rect.visible = false
		_transition_rect.color = Color(_transition_color.r, _transition_color.g, _transition_color.b, 0.0)

func _advance_transition_curtain(delta: float) -> void:
	if _transition_state == TransitionState.IDLE:
		return
	if not is_instance_valid(_transition_rect):
		_clear_transition_curtain()
		return
	var dt: float = minf(maxf(delta, 0.0), 0.05) if is_finite(delta) else 0.0
	if _transition_state == TransitionState.HOLD:
		_transition_hold_time = maxf(0.0, _transition_hold_time - dt)
		_transition_rect.color = Color(_transition_color.r, _transition_color.g, _transition_color.b, _transition_peak_alpha)
		_transition_rect.visible = true
		if _transition_hold_time <= 0.0:
			_transition_state = TransitionState.FADE_OUT
		return
	_transition_time = maxf(0.0, _transition_time - dt)
	if _transition_time <= 0.0 or _transition_duration <= 0.0:
		_clear_transition_curtain()
		return
	var u: float = clampf(_transition_time / _transition_duration, 0.0, 1.0)
	var ease_u: float = u * u * (3.0 - 2.0 * u)
	var a: float = _transition_peak_alpha * ease_u
	if not is_finite(a) or a <= 0.002:
		_clear_transition_curtain()
		return
	_transition_rect.color = Color(_transition_color.r, _transition_color.g, _transition_color.b, a)
	_transition_rect.visible = true

func _add_camera_trauma(amount: float) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	_cam_trauma = clampf(_cam_trauma + amount, 0.0, 1.0)

func _trigger_hitstop(duration: float) -> void:
	if not is_finite(duration) or duration <= 0.0:
		return
	if not _progress_kind.is_empty() or (ui != null and ui.is_modal_open()):
		return
	_hitstop_timer = maxf(_hitstop_timer, clampf(duration, 0.0, HITSTOP_MAX_SEC))

func _clear_input_buffers() -> void:
	_dash_buffer_timer = 0.0
	_interact_buffer_timer = 0.0
	_eat_buffer_timer = 0.0

func _reset_camera_choreography(keep_seat := false) -> void:
	if not keep_seat: _sea_view = 0.0
	_cam_lookahead = Vector2.ZERO
	_cam_trauma = 0.0
	_hitstop_timer = 0.0
	_clear_camera_impulse()
	if keep_seat and _sea_view>0.0: _advance_camera_choreography(0.)

func _trigger_camera_impulse(dir: Vector2, strength: float, duration: float = 0.12) -> void:
	if not is_finite(strength) or strength <= 0.0 or not is_finite(duration) or duration <= 0.0:
		return
	var safe_dir: Vector2 = Vector2(0.0, 1.0)
	if is_finite(dir.x) and is_finite(dir.y) and dir.length_squared() > 0.0001:
		safe_dir = dir.normalized()
	if _cam_impulse_time > 0.0 and strength < _cam_impulse_strength * 0.75:
		return
	_cam_impulse_dir = safe_dir
	_cam_impulse_strength = clampf(strength, 0.0, 4.0)
	_cam_impulse_duration = clampf(duration, 0.04, 0.35)
	_cam_impulse_time = _cam_impulse_duration

func _clear_camera_impulse() -> void:
	_cam_impulse_time = 0.0
	_cam_impulse_strength = 0.0
	_cam_impulse_dir = Vector2.ZERO
	if is_instance_valid(camera) and camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO

func _advance_camera_impulse(delta: float) -> Vector2:
	if _cam_impulse_time <= 0.0 or _cam_impulse_duration <= 0.0:
		return Vector2.ZERO
	var dt: float = maxf(delta, 0.0) if is_finite(delta) else 0.0
	_cam_impulse_time = maxf(0.0, _cam_impulse_time - dt)
	if _cam_impulse_time <= 0.0:
		_cam_impulse_strength = 0.0
		return Vector2.ZERO
	var progress: float = clampf(1.0 - (_cam_impulse_time / _cam_impulse_duration), 0.0, 1.0)
	var decay: float = (1.0 - progress) * (1.0 - progress)
	var wave: float = sin(progress * PI * 2.5) * 0.65 + (1.0 - progress) * 0.55
	return _cam_impulse_dir * (_cam_impulse_strength * decay * wave)

# Keep the same physical pixel scale as a 16:9 window. Expand only
# while the resulting view fits the whole 640 x 360 coast at 4x.
func _fit_game_window() -> void:
	var window := get_viewport() as Window
	if not window or window.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS: return
	if window.content_scale_size != Vector2i(1280,720): return
	var span := Vector2(window.size)
	var ratio := span.x / maxf(1.0,span.y)
	var expand := span.x >= 960 and span.y >= 540 and ratio >= 8./9. and ratio <= 32./9.
	var aspect := Window.CONTENT_SCALE_ASPECT_EXPAND if expand else Window.CONTENT_SCALE_ASPECT_KEEP
	if window.content_scale_aspect != aspect:
		window.content_scale_aspect = aspect

func _refit_camera() -> void:
	_fit_game_window()
	if state.is_empty() or not is_instance_valid(camera): return
	# A photo or menu freezes simulation. Reframe from the last state
	# without polling the bridge or advancing any timers.
	_follow_player(str(state.get("scene_key","")), _finite_vec2(state.get("player")))
	_advance_camera_choreography(0.)
	camera.force_update_scroll()
	world_view.queue_redraw()

func _follow_player(scene: String, player: Vector2) -> void:
	var target_zoom := Vector2(6, 6)
	var target_pos := Vector2(80, 52)
	if scene == "overworld":
		target_zoom = Vector2(4, 4)
		# Follow the renderer's exact rounded foot position before clamping. Two
		# independent snap rules can alternate the player by a screen pixel pair.
		var rendered_player: Vector2 = world_view._snap_point(player)
		# Geometry belongs to the current World instance. Older Bridges omit
		# the projection and retain the original 640 x 360 world bounds.
		var geometry: Variant = state.get("layout_geometry", {})
		var bounds: Variant = (geometry as Dictionary).get("world_size", Vector2(640,360)) if geometry is Dictionary else Vector2(640,360)
		if not bounds is Vector2 or not is_finite((bounds as Vector2).x) or not is_finite((bounds as Vector2).y) or (bounds as Vector2).x < 320 or (bounds as Vector2).y < 180:
			bounds = Vector2(640,360)
		var bvec: Vector2 = bounds as Vector2
		_cam_world_bounds = bvec
		_cam_half_view = (get_viewport().get_visible_rect().size / (2.0*target_zoom)).min(.5*bvec)
		target_pos = (rendered_player - Vector2(0,10)).clamp(_cam_half_view, bvec - _cam_half_view)
	if not _cam_synced or camera.zoom != target_zoom or camera.position != target_pos or _cam_last_zoom != target_zoom or _cam_last_pos != target_pos:
		camera.zoom = target_zoom
		camera.position = target_pos
		# The prompt projects world positions through the canvas transform.
		camera.force_update_scroll()
		_cam_last_zoom = target_zoom
		_cam_last_pos = target_pos
		_cam_synced = true

func _advance_camera_choreography(dt: float) -> void:
	if not is_instance_valid(camera):
		return
	var scene: String = str(state.get("scene_key", ""))
	var modal_open: bool = ui != null and ui.is_modal_open()
	var can_lead: bool = scene == "overworld" and _window_focused and _session_started and _progress_kind.is_empty() and not _fish_active and not modal_open
	var desired_lead: Vector2 = Vector2.ZERO
	if can_lead and (_dash_timer > 0.0 or _as_bool(state.get("moving", false))):
		var lead_dir: Vector2 = Vector2.ZERO
		if _dash_timer > 0.0 and is_finite(_dash_dir.x) and is_finite(_dash_dir.y) and _dash_dir.length_squared() > 0.0001:
			lead_dir = _dash_dir.normalized()
		else:
			var move_in: Vector2 = Input.get_vector("left", "right", "up", "down")
			if move_in.length_squared() > 0.01:
				lead_dir = move_in.normalized()
			else:
				var facing_rad: float = _float_or(state.get("facing"), PI * 0.5)
				lead_dir = Vector2(cos(facing_rad), sin(facing_rad))
		var mult: float = CAM_LOOKAHEAD_DASH_MULT if _dash_timer > 0.0 else 1.0
		desired_lead = Vector2(lead_dir.x * CAM_LOOKAHEAD_MAX.x, lead_dir.y * CAM_LOOKAHEAD_MAX.y) * mult
	var lead_rate: float = CAM_LOOKAHEAD_IN_RATE if desired_lead.length_squared() > 0.001 else CAM_LOOKAHEAD_OUT_RATE
	var lead_alpha: float = 1.0 - exp(-lead_rate * dt) if dt > 0.0 else 0.0
	if not (is_finite(_cam_lookahead.x) and is_finite(_cam_lookahead.y)):
		_cam_lookahead = Vector2.ZERO
	var lead_limit_x: float = CAM_LOOKAHEAD_MAX.x * CAM_LOOKAHEAD_DASH_MULT
	var lead_limit_y: float = CAM_LOOKAHEAD_MAX.y * CAM_LOOKAHEAD_DASH_MULT
	_cam_lookahead = Vector2(
		clampf(_cam_lookahead.x, -lead_limit_x, lead_limit_x),
		clampf(_cam_lookahead.y, -lead_limit_y, lead_limit_y)
	)
	_cam_lookahead = _cam_lookahead.lerp(desired_lead, lead_alpha)
	if _cam_lookahead.length_squared() < 0.0004 and desired_lead == Vector2.ZERO:
		_cam_lookahead = Vector2.ZERO
	# Keep look-ahead strictly inside valid outdoor world bounds so map edges never expose void.
	if scene == "overworld" and is_finite(camera.position.x) and is_finite(camera.position.y):
		_cam_lookahead = _cam_lookahead.clamp(_cam_half_view-camera.position,
			_cam_world_bounds - _cam_half_view - camera.position)
	else:
		_cam_lookahead = Vector2.ZERO
	var trauma_off: Vector2 = Vector2.ZERO
	if not is_finite(_cam_trauma) or _cam_trauma <= 0.0:
		_cam_trauma = 0.0
	else:
		_cam_trauma = clampf(_cam_trauma, 0.0, 1.0)
		_cam_trauma = maxf(0.0, _cam_trauma - CAM_TRAUMA_DECAY * dt)
		_cam_shake_phase = fposmod(_cam_shake_phase + dt * 58.0, TAU * 64.0)
		var mag: float = _cam_trauma * _cam_trauma * CAM_TRAUMA_MAX_OFFSET
		trauma_off = Vector2(
			sin(_cam_shake_phase * 1.13 + 0.4) * mag,
			cos(_cam_shake_phase * 1.47 + 1.1) * mag * 0.8
		)
	var impulse_off: Vector2 = _advance_camera_impulse(dt)
	var wv_shake: Vector2 = world_view.get_shake_offset() if world_view != null else Vector2.ZERO
	var shake_sum: Vector2 = wv_shake + impulse_off + trauma_off
	if not (is_finite(shake_sum.x) and is_finite(shake_sum.y)):
		shake_sum = Vector2.ZERO
	elif shake_sum.length_squared() > CAM_TOTAL_SHAKE_MAX * CAM_TOTAL_SHAKE_MAX:
		shake_sum = shake_sum.normalized() * CAM_TOTAL_SHAKE_MAX
	# Sitting brings the waterline into the frame without moving the player.
	# Keep the horizon still in a photo. A step releases the seat smoothly.
	if scene != "overworld":
		_sea_view = 0.0
	elif not _framing and not modal_open and is_finite(dt) and dt > 0.0:
		var destination := 34.0 if _as_bool(state.get("sitting",false)) else 0.0
		var rate := 3.1 if destination > 0.0 else 5.5
		_sea_view = lerpf(_sea_view,destination,1.0-exp(-rate*dt))
		if absf(_sea_view-destination)<.02: _sea_view=destination
	var total_off: Vector2 = _cam_lookahead + shake_sum
	if scene == "overworld" and camera.position.is_finite():
		total_off.y -= _sea_view
		# Include camera shake and the sea-view pan in the same bounds.
		total_off = total_off.clamp(_cam_half_view-camera.position,
			_cam_world_bounds - _cam_half_view - camera.position)
	if not total_off.is_finite(): total_off=Vector2.ZERO
	# The player anchor is already on the half-unit art grid. Look-ahead
	# and impulse are continuous. Round the final translation once, in
	# output pixels, so the background and separate tufts sample in sync.
	var vp := get_viewport()
	if vp!=null and scene=="overworld" and camera.position.is_finite():
		var screen := vp.get_final_transform()
		var scale := camera.zoom*screen.get_scale()
		if scale.is_finite() and scale.x>.001 and scale.y>.001:
			var center := screen*vp.get_visible_rect().get_center()
			var origin := center-(camera.position+total_off)*scale
			if origin.is_finite(): total_off+=(origin-origin.round())/scale
	if total_off.length_squared()<.000001: total_off=Vector2.ZERO
	if camera.offset!=total_off: camera.offset=total_off

func _world_view_owns_atmosphere() -> bool:
	if is_instance_valid(world_view):
		var w_atmo: Variant = world_view.get("_atmo_layer")
		if w_atmo is Node and is_instance_valid(w_atmo as Node):
			if is_instance_valid(_fallback_atmo_layer):
				if _fallback_atmo_layer.has_method("clear_effects"):
					_fallback_atmo_layer.call("clear_effects")
				if _fallback_atmo_layer.get_parent() == self:
					remove_child(_fallback_atmo_layer)
				_fallback_atmo_layer.queue_free()
				_fallback_atmo_layer = null
			return true
	return false

func _resolve_atmosphere_node() -> Node:
	if _world_view_owns_atmosphere():
		return null
	if is_instance_valid(_fallback_atmo_layer):
		return _fallback_atmo_layer
	if not _atmo_fallback_checked:
		_atmo_fallback_checked = true
		if ResourceLoader.exists("res://AtmosphereLayer.gd"):
			var atmo_res: Resource = load("res://AtmosphereLayer.gd")
			if atmo_res is Script:
				var inst: Variant = (atmo_res as Script).call("new")
				if inst is Node:
					_fallback_atmo_layer = inst as Node
					_fallback_atmo_layer.name = "MainAtmosphereLayer"
					add_child(_fallback_atmo_layer)
					return _fallback_atmo_layer
	return null

func _clear_atmosphere_effects() -> void:
	if is_instance_valid(_fallback_atmo_layer) and _fallback_atmo_layer.has_method("clear_effects"):
		_fallback_atmo_layer.call("clear_effects")

func _sync_atmosphere_mood() -> void:
	if state.is_empty():
		return
	var has_wv_hook: bool = is_instance_valid(world_view) and world_view.has_method("set_atmosphere_mood")
	if not has_wv_hook and _world_view_owns_atmosphere():
		# WorldView owns and updates its own AtmosphereLayer on draw; never clobber it.
		return
	var atmo_node: Node = null if has_wv_hook else _resolve_atmosphere_node()
	if not has_wv_hook and (atmo_node == null or not atmo_node.has_method("configure_atmosphere")):
		return
	var scene: String = str(state.get("scene_key", "overworld"))
	var minute: float = _float_or(state.get("minute"), 720.0)
	var season: int = clampi(_int_or(state.get("season"), 0), 0, 3)
	var weather: String = str(state.get("weather", "晴"))
	var typhoon: bool = _as_bool(state.get("tide_typhoon_surge", false))
	var storm: bool = typhoon or weather.contains("风") or weather.contains("雷")
	var rainy: bool = storm or weather.contains("雨")
	var tint: Color = Color(0.0, 0.0, 0.0, 0.0)
	var vignette: float = 0.05
	var warmth: float = 0.0
	if scene == "overworld" or scene == "desert":
		var dawn: float = smoothstep(300.0, 380.0, minute) * (1.0 - smoothstep(400.0, 480.0, minute))
		var sunset: float = smoothstep(950.0, 1055.0, minute) * (1.0 - smoothstep(1090.0, 1185.0, minute))
		var night: float = maxf(smoothstep(1035.0, 1245.0, minute), 1.0 - smoothstep(295.0, 395.0, minute))
		if scene == "desert":
			tint = Color(1.0, 0.86, 0.56, 0.04)
			vignette = 0.08
			warmth = 0.14
		elif season == 2:
			tint = Color(1.0, 0.82, 0.50, 0.03)
			vignette = 0.06
			warmth = 0.08
		elif season == 3:
			tint = Color(0.78, 0.90, 1.0, 0.03)
			vignette = 0.07
			warmth = -0.06
		if not rainy and (dawn > 0.04 or sunset > 0.04):
			if sunset >= dawn:
				tint = Color(1.0, 0.62, 0.34, sunset * 0.11)
				vignette = 0.08 + sunset * 0.10
				warmth = sunset * 0.28
			else:
				tint = Color(1.0, 0.78, 0.56, dawn * 0.09)
				vignette = 0.07 + dawn * 0.08
				warmth = dawn * 0.24
		elif night > 0.04:
			tint = Color(0.06, 0.12, 0.26, night * 0.12)
			vignette = 0.11 + night * 0.15
			warmth = -night * 0.22
		elif scene == "overworld" and rainy:
			tint = Color(0.16, 0.25, 0.36, 0.13 if storm else 0.09)
			vignette = 0.22 if storm else 0.15
			warmth = -0.22 if storm else -0.16
	elif MINE_SCENES.has(scene):
		tint = Color(0.18, 0.09, 0.26, 0.13) if scene == "skull" else Color(0.06, 0.08, 0.13, 0.11)
		vignette = 0.24 if scene == "skull" else 0.21
		warmth = -0.14 if scene == "skull" else 0.02
	else:
		tint = Color(1.0, 0.84, 0.58, 0.05)
		vignette = 0.11
		warmth = 0.14
	if has_wv_hook:
		world_view.call("set_atmosphere_mood", tint, vignette, warmth, _atmo_time)
	elif atmo_node != null:
		atmo_node.call("configure_atmosphere", tint, vignette, warmth, _atmo_time)

func _exit_tree() -> void:
	if is_instance_valid(ui) and ui.command.is_connected(_command):
		ui.command.disconnect(_command)
	_clear_transition_curtain()
	_suppress_next_transition = true
	_reset_camera_choreography()
	_clear_input_buffers()
	_clear_atmosphere_effects()
	_fallback_atmo_layer = null
	_audio_mix_synced = false
	_route_replan_count = 0
	_route_chase_replans = 0
	_route_chase_timer = 0.0
	_hold_interact_armed = false
	_toast_queue.clear()
	_celebration_queue.clear()
	_sleep_previews.clear()
	_pending_click_target.clear()
	_talked_npcs_today.clear()
	_fx_inv.clear()
	_fx_inv_ref = null
	_fx_farm.clear()
	_fx_farm_ref = null
	_fx_fruit_trees_mask = 0
	_fx_fruit_trees_ref = null
	_fx_mobs.clear()
	_fx_broken_rocks.clear()
	_fx_mine_rocks_ref = null
	_fx_mine_mobs_ref = null
	_fx_frame_sfx.clear()
	_shutdown_audio()

func _configured_save_path() -> String:
	if not save_path_override.is_empty(): return save_path_override
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--save-path="): return argument.trim_prefix("--save-path=")
	return ProjectSettings.globalize_path("user://saves/sample-slot1.txt")

func _install_inputs() -> void:
	var bindings: Dictionary = {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN]}
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action,event):
				InputMap.action_add_event(action,event)

func _sync_route_visual() -> void:
	if route.is_empty():
		_animal_destination = {}
		if ui != null: ui.finish_route_message()
	if world_view != null and world_view.has_method("set_route_points"):
		world_view.call("set_route_points", route)

func _clear_route() -> void:
	_chart_resident.clear()
	route.clear()
	_route_blocked_time = 0.0
	_route_replanned = false
	_route_replan_count = 0
	_route_chase_replans = 0
	_route_chase_timer = 0.0
	_pending_click_interact = false
	_pending_click_target.clear()
	_sync_route_visual()

func _format_query_target(qd: Dictionary, fallback_pos: Vector2) -> Dictionary:
	var qkind: int = _int_or(qd.get("kind"), 0)
	var qtitle: String = str(qd.get("title", ""))
	if qkind == 0 or qtitle.is_empty():
		return {}
	return {
		"kind": qkind,
		"index": _int_or(qd.get("index"), -1),
		"animal_area": _int_or(qd.get("animal_area"), -1),
		"pos": _finite_vec2(qd.get("pos"), fallback_pos),
		"radius": maxf(8.0, _float_or(qd.get("radius"), 14.0)),
		"title": qtitle,
		"exact": true
	}

static func _sprite_hit_score(world_pt: Vector2, foot_pos: Vector2, half_w: float, height: float) -> float:
	if not is_finite(foot_pos.x):
		return -1.0
	var dx: float = world_pt.x - foot_pos.x
	var dy: float = world_pt.y - foot_pos.y
	if absf(dx) > half_w or dy < -height or dy > 3.0:
		return -1.0
	var cy: float = foot_pos.y - height * 0.5
	return dx * dx + (world_pt.y - cy) * (world_pt.y - cy)

func _query_visual_sprite_target(world_pt: Vector2) -> Dictionary:
	if bridge == null or not bridge.has_method("query_at") or state.is_empty():
		return {}
	var scene: String = str(state.get("scene_key", "overworld"))
	var best_pos: Vector2 = Vector2.INF
	var best_score: float = 1e12
	var best_foot_y: float = -1e12
	if scene == "overworld":
		for m_v: Variant in _as_array(state.get("machines")):
			if not m_v is Dictionary:
				continue
			var md: Dictionary = m_v as Dictionary
			var m_pos: Vector2 = _finite_vec2(md.get("pos"), Vector2.INF)
			var m_h: float = 20.0 if _as_bool(md.get("ready", false)) else 14.5
			var m_score: float = _sprite_hit_score(world_pt, m_pos, 7.0, m_h)
			if m_score >= 0.0 and (m_score < best_score - 1.0 or (absf(m_score - best_score) <= 1.0 and m_pos.y > best_foot_y)):
				best_score = m_score
				best_foot_y = m_pos.y
				best_pos = m_pos
		for ms_v: Variant in _as_array(state.get("machine_sites")):
			if not ms_v is Dictionary:
				continue
			var msd: Dictionary = ms_v as Dictionary
			if _as_bool(msd.get("occupied", false)):
				continue
			var ms_pos: Vector2 = _finite_vec2(msd.get("pos"), Vector2.INF)
			var ms_h: float = 16.5 if _as_bool(msd.get("have_kit", false)) else 8.0
			var ms_score: float = _sprite_hit_score(world_pt, ms_pos, 7.0, ms_h)
			if ms_score >= 0.0 and (ms_score < best_score - 1.0 or (absf(ms_score - best_score) <= 1.0 and ms_pos.y > best_foot_y)):
				best_score = ms_score
				best_foot_y = ms_pos.y
				best_pos = ms_pos
	if scene == "overworld" or scene == "shop" or scene == "home":
		for npc_v: Variant in _as_array(state.get("npcs")):
			if not npc_v is Dictionary:
				continue
			var nd: Dictionary = npc_v as Dictionary
			var n_pos: Vector2 = _finite_vec2(nd.get("pos"), Vector2.INF)
			var n_score: float = _sprite_hit_score(world_pt, n_pos, 7.0, 16.5)
			if n_score >= 0.0 and (n_score < best_score - 1.0 or (absf(n_score - best_score) <= 1.0 and n_pos.y > best_foot_y)):
				best_score = n_score
				best_foot_y = n_pos.y
				best_pos = n_pos
	var hus: Variant = state.get("husbandry", {})
	if hus is Dictionary:
		for anim_v: Variant in _as_array((hus as Dictionary).get("animals")):
			if not anim_v is Dictionary:
				continue
			var ad: Dictionary = anim_v as Dictionary
			var a_pos: Vector2 = _finite_vec2(ad.get("actual_pos", ad.get("pos")), Vector2.INF)
			var a_score: float = _sprite_hit_score(world_pt, a_pos, 7.0, 12.0)
			if a_score >= 0.0 and (a_score < best_score - 1.0 or (absf(a_score - best_score) <= 1.0 and a_pos.y > best_foot_y)):
				best_score = a_score
				best_foot_y = a_pos.y
				best_pos = a_pos
	if not is_finite(best_pos.x):
		return {}
	var qv: Variant = bridge.call("query_at", best_pos)
	if qv is Dictionary:
		var formatted: Dictionary = _format_query_target(qv as Dictionary, best_pos)
		if not formatted.is_empty() and _int_or(formatted.get("kind"), 0) != INTERACT_KIND_SAND:
			return formatted
	return {}

# Doors and notice boards have generous interaction radii. A direct hit
# on a villager's face must not send the player into the building behind it.
# Resolve the live foot point through Core so a departed resident cannot be
# interacted with and the route keeps the correct moving target.
func _villager_click(world_pt: Vector2) -> Dictionary:
	if world_view == null or str(state.get("scene_key","")) not in ["overworld","shop","home"]:
		return {}
	var shown := world_view.villager_at(world_pt)
	if shown == -1: return {}
	var best: Dictionary = {}
	var y := -INF
	for raw: Variant in _as_array(state.get("npcs")):
		if not raw is Dictionary: continue
		var n: Dictionary = raw
		var foot := _finite_vec2(n.get("pos"), Vector2.INF)
		if not foot.is_finite(): continue
		if shown >= 0:
			if _int_or(n.get("id"),-1) != shown: continue
			best = n
			break
		# Before the first frame after a scene change there is no draw
		# list yet. Restrict this fallback to the centre of the body.
		var h := 10.0 if _int_or(n.get("id"),-1)==21 else 12.5
		if absf(world_pt.x-foot.x)>2.75 or world_pt.y<foot.y-h or world_pt.y>=foot.y: continue
		if foot.y>y:
			y = foot.y
			best = n
	if best.is_empty(): return {}
	var q := _as_dict(bridge.call("query_at",best.pos))
	if _int_or(q.get("kind"),0) != INTERACT_KIND_NPC or _int_or(q.get("index"),-1) != _int_or(best.get("index"),-2):
		return {}
	return _format_query_target(q,best.pos)

# Stand beside the piece instead of walking on top of the cat, pot or
# bedding. Keep the true target for facing and interaction. Ask Core which
# prompt wins before accepting any approach, particularly at the cooker.
func _approach_fixture(target: Dictionary, pixel: Vector2) -> Dictionary:
	var spot: Vector2=target.pos
	var side:=1. if _finite_vec2(state.get("player")).x>=spot.x else -1.
	if absf(pixel.x-spot.x)>4.: side=signf(spot.x-pixel.x)
	var span:=minf(float(target.radius)-.75,11.)
	for direction: Vector2 in [Vector2(.86*side,.51),Vector2(.59*side,.81),Vector2.DOWN,
			Vector2(-.86*side,.51),Vector2(-.59*side,.81)]:
		var landing:=(spot+direction*span).snapped(Vector2(.5,.5))
		if bridge.can_walk(landing) and _target_matches_prompt(target,bridge.query_at(landing)):
			target.approach=landing
			break
	return target

func _animal_tap(world_pt: Vector2, product: bool) -> Dictionary:
	if world_view == null or not world_view.has_method("animal_at"): return {}
	var a: Dictionary = world_view.animal_at(world_pt,product)
	if a.is_empty(): return {}
	var origin := _finite_vec2(a.get("actual_pos",a.get("pos")),Vector2.INF)
	if not origin.is_finite(): return {}
	var q := _as_dict(bridge.query_at(origin))
	if q.get("kind") != INTERACT_KIND_ANIMAL or q.get("animal_area") != a.get("area_id") or q.get("index") != a.get("index"): return {}
	var target := _format_query_target(q,origin)
	if a.get("incubating")==true and not target.is_empty():
		return _approach_fixture(target,world_pt)
	return target

func _query_click_target(world_pt: Vector2, allow_bare_sand: bool = false) -> Dictionary:
	if not (is_finite(world_pt.x) and is_finite(world_pt.y)):
		return {}
	var sand_fallback: Dictionary = {}
	if bridge != null and bridge.has_method("query_at"):
		if state.get("scene_key")=="movie" and preload("res://CinemaRoom.gd").points_at_show(world_pt):
			for pin:Dictionary in state.get("places",[]):
				if pin.get("key")!="movie_seat" or not pin.get("pos") is Vector2:continue
				var spot:Vector2=pin.pos
				var ticket:=_format_query_target(_as_dict(bridge.call("query_at",spot)),spot)
				if not ticket.is_empty():
					var aisle:=spot+Vector2(0,7)
					if bridge.can_walk(aisle) and _target_matches_prompt(ticket,bridge.query_at(aisle)):
						ticket.approach=aisle
					return ticket
		if state.get("scene_key") in ["home","hall","joja"] and world_view!=null:
			var fixture: Vector2=world_view.fixture_at(world_pt)
			if fixture.is_finite():
				var contact:=_format_query_target(_as_dict(bridge.call("query_at",fixture)),fixture)
				if not contact.is_empty(): return _approach_fixture(contact,world_pt)
		# All three on-duty staff share the room's native (80,48) service.
		# Resolve through Core so inventory, cost and modal checks remain intact.
		if _int_or(state.get("counter_staff"),-1)>=0 and world_view!=null and world_view.counter_staff_at(world_pt):
			var counter := Vector2(80,48)
			var service := _format_query_target(_as_dict(bridge.call("query_at",counter)),counter)
			if not service.is_empty(): return service
		# Badges are painted over people and rooms. A hit on the badge
		# resolves to the actual animal, never the terrain behind its icon.
		var product := _animal_tap(world_pt,true)
		if not product.is_empty(): return product
		var villager := _villager_click(world_pt)
		if not villager.is_empty(): return villager
		# A crown can be closer to the shrine or restaurant than to its own
		# roots. Resolve visible pixels first, but never act on a stale tree.
		if state.get("scene_key") == "overworld" and world_view != null:
			var foot := world_view.orchard_at(world_pt)
			if foot.is_finite():
				var tree := _format_query_target(_as_dict(bridge.query_at(foot)),foot)
				if tree.get("kind")==INTERACT_KIND_FRUIT_TREE and foot.distance_to(tree.pos)<.5:
					return _approach_fixture(tree,world_pt)
		if state.get("scene_key")=="coop" and world_view!=null:
			var station: Vector2 = world_view.coop_fixture_at(world_pt)
			if station.is_finite():
				var focus := _format_query_target(_as_dict(bridge.query_at(station)),station)
				if not focus.is_empty(): return _approach_fixture(focus,world_pt)
		var animal := _animal_tap(world_pt,false)
		if not animal.is_empty(): return animal
		var q: Variant = bridge.call("query_at", world_pt)
		if q is Dictionary:
			var formatted: Dictionary = _format_query_target(q as Dictionary, world_pt)
			if not formatted.is_empty():
				if _int_or(formatted.get("kind"), 0) != INTERACT_KIND_SAND:
					return formatted
				if allow_bare_sand:
					sand_fallback = formatted
		var sprite_hit: Dictionary = _query_visual_sprite_target(world_pt)
		if not sprite_hit.is_empty():
			return sprite_hit
		return sand_fallback
	if _click_hits_interactable(world_pt):
		return {
			"kind": -1,
			"index": -1,
			"animal_area": -1,
			"pos": world_pt,
			"radius": 14.0,
			"title": "",
			"exact": false
		}
	return {}

func _target_matches_prompt(target: Dictionary, prompt_dict: Dictionary) -> bool:
	if target.is_empty() or str(prompt_dict.get("title", "")).is_empty():
		return false
	var tk := _int_or(target.get("kind"), -1)
	var ti := _int_or(target.get("index"), -1)
	var pk := _int_or(prompt_dict.get("kind"), -1)
	var pi := _int_or(prompt_dict.get("index"), -1)
	if tk > 0:
		if pk != tk:
			return false
		if ti >= 0 and pi != ti:
			return false
		var ta: int = _int_or(target.get("animal_area"), -1)
		var pa: int = _int_or(prompt_dict.get("animal_area"), -1)
		if ta >= 0 and pa >= 0 and pa != ta:
			return false
		return true
	var tpos: Vector2 = _finite_vec2(target.get("pos"), Vector2.INF)
	var ppos: Vector2 = _finite_vec2(prompt_dict.get("pos"), Vector2.INF)
	return is_finite(tpos.x) and is_finite(ppos.x) and ppos.distance_to(tpos) <= 14.0

func _resolve_live_target_pos(target: Dictionary) -> Vector2:
	if target.is_empty() or state.is_empty():
		return Vector2.INF
	var tk: int = _int_or(target.get("kind"), -1)
	var ti: int = _int_or(target.get("index"), -1)
	if ti < 0:
		return Vector2.INF
	if tk == INTERACT_KIND_NPC:
		var npcs: Array = _as_array(state.get("npcs"))
		for i: int in range(npcs.size()):
			var row_v: Variant = npcs[i]
			if not row_v is Dictionary:
				continue
			var row: Dictionary = row_v as Dictionary
			var ridx: int = _int_or(row.get("index"), i)
			if ridx == ti:
				if target.has("resident") and row.get("id") != target.resident: return Vector2.INF
				return _finite_vec2(row.get("pos"), Vector2.INF)
	elif tk == INTERACT_KIND_ANIMAL:
		var ta: int = _int_or(target.get("animal_area"), -1)
		var hus: Variant = state.get("husbandry", {})
		if hus is Dictionary:
			for anim_v: Variant in _as_array((hus as Dictionary).get("animals")):
				if not anim_v is Dictionary:
					continue
				var ad: Dictionary = anim_v as Dictionary
				if _int_or(ad.get("index"), -1) == ti:
					var aa: int = _int_or(ad.get("area_id"), -1)
					if ta < 0 or aa < 0 or aa == ta:
						return _finite_vec2(ad.get("actual_pos", ad.get("pos")), Vector2.INF)
	elif tk == INTERACT_KIND_MINE_MOB:
		var mine_v: Variant = state.get("mine", {})
		if mine_v is Dictionary:
			for mob_v: Variant in _as_array((mine_v as Dictionary).get("mobs")):
				if not mob_v is Dictionary:
					continue
				var md: Dictionary = mob_v as Dictionary
				if _int_or(md.get("index"), -1) == ti and not _as_bool(md.get("dead", false)) and not _as_bool(md.get("fled", false)):
					return _finite_vec2(md.get("pos"), Vector2.INF)
	return Vector2.INF

func _face_toward(target_pos: Vector2) -> void:
	if bridge == null or _as_bool(state.get("sitting", false)):
		return
	if not (is_finite(target_pos.x) and is_finite(target_pos.y)):
		return
	var ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
	var delta := target_pos - ppos
	if is_finite(delta.x) and is_finite(delta.y) and delta.length_squared() > 1.0:
		bridge.move(delta, 0.00001)

func _click_hits_interactable(world_pt: Vector2) -> bool:
	if not is_finite(world_pt.x) or not is_finite(world_pt.y):
		return false
	if bridge != null and bridge.has_method("query_at"):
		var q: Variant = bridge.call("query_at", world_pt)
		if q is Dictionary:
			var qd: Dictionary = q as Dictionary
			if _int_or(qd.get("kind"), 0) != 0 and not str(qd.get("title", "")).is_empty():
				return true
	var prompt: Variant = state.get("prompt", {})
	if prompt is Dictionary:
		var prompt_dict: Dictionary = prompt as Dictionary
		var p_pos: Vector2 = _finite_vec2(prompt_dict.get("pos"), Vector2.INF)
		if not str(prompt_dict.get("title", "")).is_empty() and is_finite(p_pos.x) and p_pos.distance_to(world_pt) <= 10.0:
			return true
	var scene := str(state.get("scene_key", "overworld"))
	if FARM_SCENES.has(scene):
		var farm_key := "greenhouse_farm" if scene == "greenhouse" else "farm"
		for tile: Variant in _as_array(state.get(farm_key)):
			if tile is Dictionary:
				var t_pos: Vector2 = _finite_vec2((tile as Dictionary).get("pos"), Vector2.INF)
				if is_finite(t_pos.x) and t_pos.distance_to(world_pt) <= 9.0:
					return true
	for group: String in CLICK_ENTITY_GROUPS:
		for row: Variant in _as_array(state.get(group)):
			if row is Dictionary:
				var r_pos: Vector2 = _finite_vec2((row as Dictionary).get("pos"), Vector2.INF)
				if is_finite(r_pos.x) and r_pos.distance_to(world_pt) <= 11.0:
					return true
	var hus: Variant = state.get("husbandry", {})
	if hus is Dictionary:
		for animal: Variant in _as_array((hus as Dictionary).get("animals")):
			if animal is Dictionary:
				var a_pos: Vector2 = _finite_vec2((animal as Dictionary).get("pos"), Vector2.INF)
				if is_finite(a_pos.x) and a_pos.distance_to(world_pt) <= 11.0:
					return true
	var mine: Variant = state.get("mine", {})
	if mine is Dictionary and MINE_SCENES.has(scene):
		for key: String in MINE_ENTITY_KEYS:
			for row: Variant in _as_array((mine as Dictionary).get(key)):
				if row is Dictionary:
					var m_pos: Vector2 = _finite_vec2((row as Dictionary).get("pos"), Vector2.INF)
					if is_finite(m_pos.x) and m_pos.distance_to(world_pt) <= 11.0:
						return true
	return false

# The yard opens at 06:00 and empties at 18:00 even during a walk.
# The display snapshot is already updated each step. No navigation query
# should select an animal or change the person's normal E interaction.
func _keep_animal_destination() -> void:
	var target := _animal_destination
	var herd := _as_dict(state.get("husbandry"))
	if herd.get("epoch") == target.epoch and state.get("scene_key") == target.actual_scene:
		for row: Variant in _as_array(herd.get("animals")):
			if not row is Dictionary or row.get("actual_pos") != target.actual_pos: continue
			if _int_or(row.get("group_count"),1) > 1 or (row.get("area_id") == target.area_id and row.get("index") == target.index):
				return
	_clear_route()
	if target.actual_scene == "overworld" and _int_or(state.get("minute"),0) >= 1080:
		ui.show_message("%s已经回棚了，去%s找它吧。" % [target.name,"鸡舍" if target.area_id==0 else "畜棚"])
	elif target.actual_scene in ["coop","barn"] and _int_or(state.get("minute"),0) >= 360:
		ui.show_message("%s去吃草了，到棚外看看吧。" % target.name)
	else:
		ui.show_message("%s换地方了，在手记里再找找吧。" % target.name)

func _follow_route(delta: float) -> void:
	if route.is_empty():
		return
	var route_changed := false
	var step_pt: Vector2 = _finite_vec2(route[0], Vector2.INF)
	if not is_finite(step_pt.x) or not bridge.can_walk(step_pt):
		if _route_replan_count >= ROUTE_MAX_UNWALKABLE_REPLANS:
			_clear_route()
			bridge.move(Vector2.ZERO, delta)
			_refresh(false, true)
			ui.show_message("前面的路暂时走不通，换一处落脚点吧。")
			return
		var goal_pt: Vector2 = _finite_vec2(route.back(), Vector2.INF)
		if _pending_click_interact or not _chart_resident.is_empty():
			var live_goal: Vector2 = _resolve_live_target_pos(_pending_click_target if _pending_click_interact else _chart_resident)
			if is_finite(live_goal.x):
				goal_pt = live_goal
		route = bridge.path_to(goal_pt) if is_finite(goal_pt.x) and is_finite(goal_pt.y) else []
		if route.is_empty():
			_clear_route()
			bridge.move(Vector2.ZERO, delta)
			_refresh(false, true)
			ui.show_message("前面的路暂时走不通，换一处落脚点吧。")
			return
		route_changed = true
		_route_replanned = true
		_route_replan_count += 1
		_route_blocked_time = 0.0
	var budget := minf(delta,0.05)
	if _pending_click_interact and _session_started and _progress_kind.is_empty() and ui != null and not ui.is_modal_open():
		var dyn_pos: Vector2 = _resolve_live_target_pos(_pending_click_target)
		if is_finite(dyn_pos.x):
			var cur_ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.INF)
			var dyn_rad: float = maxf(10.0, _float_or(_pending_click_target.get("radius"), 14.0))
			if is_finite(cur_ppos.x) and cur_ppos.distance_to(dyn_pos) <= dyn_rad + 1.0 and bridge.has_method("query_at"):
				var live_q: Variant = bridge.call("query_at", cur_ppos)
				if live_q is Dictionary and _target_matches_prompt(_pending_click_target, live_q as Dictionary):
					var early_pos: Vector2 = _finite_vec2((live_q as Dictionary).get("pos"), dyn_pos)
					_clear_route()
					bridge.move(Vector2.ZERO, delta)
					_face_toward(early_pos)
					_apply_result(_interact_with_audio())
					return
			_route_chase_timer += budget
			if _route_chase_timer >= ROUTE_CHASE_REPLAN_INTERVAL:
				_route_chase_timer = 0.0
				var cur_goal: Vector2 = _finite_vec2(route.back(), Vector2.INF)
				if _route_chase_replans < ROUTE_MAX_CHASE_REPLANS and is_finite(cur_goal.x) and dyn_pos.distance_to(cur_goal) > 8.0 and (not is_finite(cur_ppos.x) or cur_ppos.distance_to(dyn_pos) <= 96.0):
					var updated_route: Array = bridge.path_to(dyn_pos)
					if not updated_route.is_empty():
						route = updated_route
						route_changed = true
						_route_chase_replans += 1
						_route_blocked_time = 0.0
	while not route.is_empty() and budget > 0.000001:
		var wp: Vector2 = _finite_vec2(route[0], Vector2.INF)
		if not is_finite(wp.x):
			route.pop_front()
			route_changed = true
			continue
		var used: float = bridge.move_towards(wp, budget)
		if used < budget - 0.000001 or used <= 0.000001:
			route.pop_front()
			route_changed = true
			budget -= used
		else:
			break
	if route_changed:
		_sync_route_visual()
	if route.is_empty():
		var do_interact := _pending_click_interact
		var target_meta: Dictionary = _pending_click_target.duplicate()
		_pending_click_interact = false
		_pending_click_target.clear()
		bridge.move(Vector2.ZERO,delta)
		if do_interact and _session_started and _progress_kind.is_empty() and ui != null and not ui.is_modal_open():
			_refresh(false, true)
			var prompt_dict: Dictionary = _as_dict(state.get("prompt"))
			if _target_matches_prompt(target_meta, prompt_dict):
				var tpos: Vector2 = _finite_vec2(prompt_dict.get("pos"), Vector2.INF)
				if is_finite(tpos.x):
					_face_toward(tpos)
				_apply_result(_interact_with_audio())
			elif _route_chase_replans < ROUTE_MAX_CHASE_REPLANS:
				var live_pos: Vector2 = _resolve_live_target_pos(target_meta)
				var ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.INF)
				if is_finite(live_pos.x) and is_finite(ppos.x):
					var dist: float = ppos.distance_to(live_pos)
					if dist > 2.0 and dist <= 48.0:
						var chase_route: Array = bridge.path_to(live_pos)
						if not chase_route.is_empty():
							route = chase_route
							_pending_click_interact = true
							_pending_click_target = target_meta
							_route_chase_replans += 1
							_route_blocked_time = 0.0
							_sync_route_visual()

# A live fishing cast owns world time; never run the ordinary tick/movement path.
func _fish_has_api() -> bool:
	return bridge != null and bridge.has_method("fishing_data")

func _fish_clear_controls() -> void:
	_fish_axis = 0
	if ui != null and ui.has_method("release_fishing_controls"):
		ui.call("release_fishing_controls")

# Audio is driven only by the typed, validated Bridge transition; a restored
# session does not synthesize a cast and a replay never produces another sound.
func _fish_audio_transition(result: Dictionary, sound: int, fresh_cast: bool) -> void:
	if not is_instance_valid(_audio_director) or not _audio_director.has_method("play_fishing_event"): return
	var fish: Variant = result.get("state")
	if not fish is Dictionary: return
	var token := _int_or(result.get("session_id"), 0)
	var epoch := _int_or(result.get("epoch"), 0)
	if token <= 0 or epoch <= 0 or token != _int_or(fish.get("session_id"), 0) or epoch != _int_or(fish.get("epoch"), 0): return
	_audio_director.call("play_fishing_event", sound, epoch, token, fresh_cast, _as_bool(result.get("replayed", false)))

func _fish_publish(result: Dictionary, allow_open: bool = false) -> void:
	var fish: Variant = result.get("state")
	if not fish is Dictionary: return
	var fish_dict: Dictionary = fish as Dictionary
	var token := _int_or(fish_dict.get("session_id"), 0)
	if not allow_open and token != _fish_session: return
	var was_active := _fish_active
	var active: bool = _as_bool(fish_dict.get("active"))
	var paused: bool = _as_bool(fish_dict.get("paused"))
	var ok: Variant = result.get("ok")
	var replayed: Variant = result.get("replayed", false)
	var fresh: bool = replayed is bool and replayed == false
	if allow_open:
		_fish_clear_controls()
		_fish_session = token
		_fish_pause_owned = false
		if not was_active and ok is bool and ok == true and str(result.get("code", "")) == "active" and active:
			_fish_audio_transition(result, AudioSource.FishingSound.CAST_WATER, true)
	_fish_active = active
	_fish_paused = paused
	if _fish_active != was_active:
		_sync_audio_mix_profile(true)
	if _fish_active:
		if allow_open and ui.has_method("show_fishing"):
			_clear_route()
			ui.call("show_fishing", fish_dict)
		elif ok is bool and ok == false and ui.has_method("update_fishing_result"):
			# The UI keeps active/paused sessions open and presents the full error.
			ui.call("update_fishing_result", result)
		elif ui.has_method("update_fishing_state"):
			ui.call("update_fishing_state", fish_dict)
	elif was_active and not allow_open:
		match str(result.get("code", "")):
			"caught":
				_fish_audio_transition(result, AudioSource.FishingSound.CAUGHT, false)
				if fresh:
					_suppress_next_pickup_fx = true
				if fresh and world_view != null:
					var ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
					var is_legend: bool = _as_bool(result.get("legend_changed", false))
					var is_big_fish: bool = is_legend or _int_or(result.get("xp_delta"), 0) >= 25
					if not is_big_fish:
						for award_v: Variant in _as_array(result.get("awards")):
							if award_v is Dictionary and _int_or((award_v as Dictionary).get("quality"), 0) >= 2:
								is_big_fish = true
								break
					world_view.trigger_action_lunge(_float_or(state.get("facing"), PI * 0.5))
					world_view.spawn_burst(ppos + Vector2(0, -8), "harvest")
					if is_big_fish:
						world_view.spawn_burst(ppos + Vector2(0, -12), "coin")
						world_view.trigger_shake(1.9 if is_legend else 1.45, 0.16 if is_legend else 0.13)
						_add_camera_trauma(0.65 if is_legend else 0.45)
						_trigger_hitstop(0.048 if is_legend else 0.032)
						_duck_music(-4.2 if is_legend else -3.2, 1.05 if is_legend else 0.80)
						_trigger_camera_impulse(Vector2(0.0, -1.0), 2.1 if is_legend else 1.65, 0.16)
						_spawn_player_popup(ppos, "传说大鱼！" if is_legend else "大鱼起网！", Color("ffe87c"), true, -18.0)
					else:
						_add_camera_trauma(0.18)
						_trigger_camera_impulse(Vector2(0.0, -1.0), 0.8, 0.10)
						_spawn_player_popup(ppos, "起网成功！", Color("ffe87c"), true, -18.0)
			"escaped": _fish_audio_transition(result, AudioSource.FishingSound.ESCAPED, false)
			"cancelled": _fish_audio_transition(result, AudioSource.FishingSound.CANCEL, false)
		# Replace the begin notice only for the actual, non-replayed terminal
		# transition of this session; never infer a result from its text.
		if fish_dict.get("active") is bool and not active and fish_dict.get("paused") is bool and not paused and fish_dict.get("phase") == "terminal" and _int_or(result.get("session_id"), 0) == token and fresh:
			ui.show_message(str(result.get("message", "")))
		_fish_clear_controls()
		_fish_pause_owned = false
		if ui.has_method("update_fishing_result"):
			# A newly added stack is not in the last periodic HUD refresh.
			# Read the actual landed grade and value once, after settlement.
			var receipt := result
			if fresh and ok == true and result.get("code") == "caught":
				receipt = result.duplicate()
				var settled: Dictionary = bridge.frame_snapshot() if bridge.has_method("frame_snapshot") else bridge.snapshot()
				receipt["catch_inventory"] = settled.get("inventory", [])
			ui.call("update_fishing_result", receipt)
		_note_feedback(result)

# Observation text arrives only with an authoritative action response.
func _note_feedback(result: Dictionary) -> void:
	var notes: Variant = result.get("new_notes", [])
	var observations: Variant = result.get("note_observations", [])
	if not notes is Array or not observations is Array: return
	if notes.is_empty() and observations.is_empty(): return
	_duck_music(-2.8 if not (notes as Array).is_empty() else -2.2, 0.95)
	if ui != null and ui.has_method("show_note_feedback"):
		ui.call("show_note_feedback", notes, observations)

func _end_journal() -> void:
	if _journal_epoch > 0 and bridge != null and bridge.has_method("journal_end"):
		bridge.call("journal_end", _journal_epoch)
	_journal_epoch = 0

func _begin_journal() -> void:
	_end_journal()
	if bridge == null or not bridge.has_method("journal_begin"): return
	var response: Variant = bridge.call("journal_begin")
	if response is Dictionary and _as_bool((response as Dictionary).get("ok", false)):
		_journal_epoch = maxi(0, _int_or((response as Dictionary).get("epoch"), 0))

func _show_journal(initial_key: String = "") -> void:
	if COUNTER_MODALS.has(ui.modal_kind()): bridge.close_interaction()
	_begin_journal()
	ui.call("show_journal", bridge.journal_data(), world_view.portrait, initial_key)

func _next_note_seq() -> int:
	_note_event_seq += 1
	return _note_event_seq

func _fish_suspend() -> void:
	_fish_clear_controls()
	if not _fish_active or _fish_paused or not _fish_has_api(): return
	var raw_result: Variant = bridge.call("fishing_pause", _fish_session)
	var result: Dictionary = _as_dict(raw_result)
	_fish_publish(result)
	_fish_pause_owned = _fish_active and _fish_paused and _as_bool(result.get("ok", false))

func _fish_resume_if_unblocked() -> void:
	if not _fish_pause_owned or not _fish_active or not _fish_paused: return
	if not _window_focused or not _progress_kind.is_empty() or not _session_started: return
	_fish_axis = 0
	var raw_result: Variant = bridge.call("fishing_resume", _fish_session)
	var result: Dictionary = _as_dict(raw_result)
	_fish_publish(result)
	_fish_pause_owned = _fish_active and _fish_paused

func _fish_after_load(result: Dictionary) -> void:
	if not _as_bool(result.get("ok", false)) or not _fish_has_api(): return
	_fish_clear_controls()
	_fish_session = 0
	_fish_active = false
	_fish_paused = false
	_fish_pause_owned = false
	var raw_fish: Variant = bridge.call("fishing_data")
	var fish: Dictionary = _as_dict(raw_fish)
	if _as_bool(fish.get("active", false)):
		_fish_publish({"ok":true, "state":fish}, true)
		# Recovery deliberately yields a paused cast; Main owns resuming it once
		# all focus / progress-guard blockers are gone.
		_fish_pause_owned = _fish_paused
		if not _window_focused or not _progress_kind.is_empty(): _fish_suspend()
		else: _fish_resume_if_unblocked()
	var recovery: Variant = result.get("fishing_result")
	if recovery is Dictionary and str(recovery.get("code", "")) in ["restored", "recovery_cancelled"]:
		var message := str(recovery.get("message", ""))
		if not message.is_empty(): ui.show_message(message)

func _show_seed_cart() -> void:
	ui.show_seed_cart(bridge.seed_cart())
	if bridge.has_method("fishing_supply_offers") and ui.has_method("update_fishing_supplies"):
		ui.call("update_fishing_supplies", bridge.call("fishing_supply_offers"))

func _try_start_dash() -> bool:
	if _fish_active or ui == null or ui.is_modal_open() or not _session_started or not _progress_kind.is_empty():
		return false
	if _dash_cooldown > 0.0 or _dash_timer > 0.0:
		return false
	var dir: Vector2 = Input.get_vector("left", "right", "up", "down")
	if dir.length_squared() <= 0.01:
		var ang: float = _float_or(state.get("facing"), PI * 0.5)
		dir = Vector2(cos(ang), sin(ang))
	if not (is_finite(dir.x) and is_finite(dir.y)) or dir.length_squared() <= 0.0001:
		dir = Vector2.DOWN
	_dash_dir = dir.normalized()
	_dash_timer = 0.16
	_dash_cooldown = 1.15
	_dash_buffer_timer = 0.0
	if world_view != null and world_view.has_method("set_dash_ratio"):
		world_view.call("set_dash_ratio", 0.0)
	_dash_ghost_accum = 0.0
	_clear_route()
	_play_sfx("swing")
	_trigger_camera_impulse(_dash_dir, 0.72, 0.09)
	if world_view != null:
		var dpos: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
		var dash_scene: String = str(state.get("scene_key", "overworld"))
		var dash_style: String = "till"
		if _as_bool(state.get("in_boat", false)):
			dash_style = "ripple"
		elif MINE_SCENES.has(dash_scene):
			dash_style = "dust"
		elif dash_scene != "overworld":
			dash_style = "step"
		elif world_view.has_method("is_hard_surface") and _as_bool(world_view.call("is_hard_surface", dpos)):
			dash_style = "dust"
		elif _int_or(state.get("season"), 0) == 3:
			dash_style = "snow"
		world_view.spawn_burst(dpos, dash_style)
		world_view.spawn_dash_ghost(dpos, _float_or(state.get("facing"), PI * 0.5))
	if ui.has_method("dismiss_day_summary"):
		ui.call("dismiss_day_summary")
	return true

func _physics_process(delta: float) -> void:
	# Keep the sea, fabric and lamps moving while composing. Never advance
	# the sim, spend stamina, cast, or make an autosave behind a hidden HUD.
	if _framing: return
	if bridge == null or ui == null or not is_finite(delta):
		return
	if _fish_active:
		_hold_interact_timer = 0.0
		_hold_interact_armed = false
		_dash_timer = 0.0
		_dash_ghost_accum = 0.0
		_hitstop_timer = 0.0
		_clear_input_buffers()
		if not _window_focused or not _progress_kind.is_empty() or not _session_started:
			_fish_suspend()
			return
		_fish_resume_if_unblocked()
		if _fish_active and not _fish_paused and delta > 0.0:
			var fish_result: Dictionary = bridge.call("fishing_step", _fish_session, _fish_axis, minf(delta, 0.05))
			_fish_publish(fish_result)
			if not _fish_active:
				_refresh_time = 0.0
				_refresh(false)
			else:
				_refresh_time += delta
				if _refresh_time >= 0.25:
					_refresh_time = 0.0
					_refresh(false)
		return
	if _journal_epoch > 0 and ui.modal_kind() != "journal": _end_journal()
	var modal: bool = ui.is_modal_open()
	var entered_modal: bool = modal and not _was_modal
	var exited_modal: bool = _was_modal and not modal
	if exited_modal:
		bridge.close_interaction()
		_hold_interact_armed = false
	if entered_modal:
		_hold_interact_timer = 0.0
		_hold_interact_armed = false
		_dash_timer = 0.0
		_dash_ghost_accum = 0.0
		_hitstop_timer = 0.0
		_clear_input_buffers()
	_was_modal = modal
	if entered_modal or exited_modal:
		_sync_audio_mix_profile()
	if modal or not _window_focused or not _session_started or not _progress_kind.is_empty():
		_hold_interact_timer = 0.0
		_hold_interact_armed = false
		_clear_input_buffers()
		bridge.move(Vector2.ZERO,delta)
		if entered_modal or exited_modal:
			_refresh_time = 0.0
			_refresh()
		return
	var step_dt: float = clampf(delta, 0.0, 0.1)
	if _dash_buffer_timer > 0.0:
		_dash_buffer_timer = maxf(0.0, _dash_buffer_timer - step_dt)
	if _interact_buffer_timer > 0.0:
		_interact_buffer_timer = maxf(0.0, _interact_buffer_timer - step_dt)
	if _eat_buffer_timer > 0.0:
		_eat_buffer_timer = maxf(0.0, _eat_buffer_timer - step_dt)
	if _dash_cooldown > 0.0:
		_dash_cooldown = maxf(0.0, _dash_cooldown - step_dt)
		if world_view != null and world_view.has_method("set_dash_ratio"):
			world_view.call("set_dash_ratio", 1.0 - clampf(_dash_cooldown / 1.15, 0.0, 1.0))
	if _dash_cooldown <= 0.0 and _dash_buffer_timer > 0.0:
		_try_start_dash()
	var direction: Vector2 = Input.get_vector("left","right","up","down")
	if direction.length_squared() > 0.01 and ui.has_method("dismiss_day_summary"):
		ui.call("dismiss_day_summary")
	var was_dashing: bool = _dash_timer > 0.0
	var following_route := not route.is_empty() and direction.length_squared() <= 0.01 and not was_dashing
	var previous_player: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
	var route_opened_overlay := false
	if was_dashing:
		var dash_dt: float = minf(step_dt, 0.05)
		_dash_timer = maxf(0.0, _dash_timer - dash_dt)
		_dash_ghost_accum += dash_dt
		if _dash_ghost_accum >= 0.042:
			_dash_ghost_accum = 0.0
			if world_view != null:
				world_view.spawn_dash_ghost(_finite_vec2(state.get("player"), Vector2.ZERO), _float_or(state.get("facing"), PI * 0.5))
		_clear_route()
		var dash_budget := minf(delta, 0.05) * 1.95
		while dash_budget > 0.0001:
			var dash_step := minf(dash_budget, 0.05)
			bridge.move(_dash_dir, dash_step)
			dash_budget -= dash_step
	elif direction.length_squared() > 0.01:
		_clear_route()
		bridge.move(direction,delta)
	elif following_route:
		if _as_bool(_chart_resident.get("pause")):
			bridge.move(Vector2.ZERO, delta)
		else:
			_follow_route(delta)
		route_opened_overlay = _fish_active or ui.is_modal_open()
	else:
		bridge.move(Vector2.ZERO,delta)
	if route_opened_overlay:
		return
	bridge.tick(delta)
	_refresh_time += delta
	if exited_modal or was_dashing or not _chart_resident.is_empty() or _refresh_time >= 0.035 or not direction.is_zero_approx() or (following_route and not route.is_empty()) or _as_bool(state.get("moving", false)):
		_refresh_time = 0.0
		_refresh(false)
	if following_route and not _animal_destination.is_empty():
		_keep_animal_destination()
	if following_route and not _chart_resident.is_empty():
		_follow_chart_resident(step_dt)
	if _dash_timer <= 0.0 and not _fish_active and not ui.is_modal_open() and _progress_kind.is_empty():
		if _interact_buffer_timer > 0.0:
			_interact_buffer_timer = 0.0
			_apply_result(_interact_with_audio())
			if _fish_active or ui.is_modal_open():
				return
		elif _eat_buffer_timer > 0.0:
			_eat_buffer_timer = 0.0
			_command("eat", {"slot": _int_or(state.get("hotbar"), 0)})
			if _fish_active or ui.is_modal_open():
				return
	if following_route and not route.is_empty() and not _as_bool(_chart_resident.get("pause")):
		var player: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
		if player.distance_to(previous_player) < 0.001:
			_route_blocked_time += minf(delta,0.05)
			if _route_blocked_time >= 0.3:
				if not _route_replanned:
					var goal_pt: Vector2 = _finite_vec2(route.back(), Vector2.INF)
					route = bridge.path_to(goal_pt) if is_finite(goal_pt.x) and is_finite(goal_pt.y) else []
					if route.is_empty():
						_clear_route()
						bridge.move(Vector2.ZERO, delta)
						_refresh(false, true)
						ui.show_message("前面的路暂时走不通，换一处落脚点吧。")
					else:
						_sync_route_visual()
						_route_replanned = true
						_route_blocked_time = 0.0
				else:
					_clear_route()
					bridge.move(Vector2.ZERO,delta)
					_refresh(false, true)
					ui.show_message("前面的路暂时走不通，换一处落脚点吧。")
		else:
			_route_blocked_time = 0.0
	var hold_mod := Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META) or Input.is_key_pressed(KEY_ALT)
	if _hold_interact_armed and not hold_mod and _dash_timer <= 0.0 and not _fish_active and not ui.is_modal_open() and _progress_kind.is_empty() and (Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE)):
		_hold_interact_timer += step_dt
		if _hold_interact_timer >= 0.24:
			_hold_interact_timer = 0.0
			var prompt_dict: Dictionary = _as_dict(state.get("prompt"))
			var pkind := _int_or(prompt_dict.get("kind"), -1)
			if pkind == INTERACT_KIND_FRUIT_TREE:
				# Holding E can take the second harvest. Hanging an empty
				# bowl is a different action and needs a new press.
				_hold_interact_armed = false
				var tree := OrchardPick.current(state,prompt_dict)
				if tree.get("sap_ready")==true and tree.get("fruit_ready")==false:
					_apply_result(_interact_with_audio())
			elif pkind in HOLD_INTERACT_KINDS:
				_apply_result(_interact_with_audio())
	else:
		_hold_interact_timer = 0.0
		if not (Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE)) or hold_mod or ui.is_modal_open() or not _progress_kind.is_empty() or _fish_active:
			_hold_interact_armed = false

func _sync_world_hints() -> void:
	if world_view != null and world_view.has_method("set_world_hints"):
		world_view.call("set_world_hints", {
			"talked_npcs": _talked_npcs_today,
			"has_quest_beacon": _has_quest_beacon
		})

func _update_quest_state(qlist: Array) -> void:
	_has_quest_beacon = false
	for q: Variant in qlist:
		if q is Dictionary and not _as_bool((q as Dictionary).get("completed", false)):
			_has_quest_beacon = true
			break
	if ui != null and ui.has_method("set_quests_summary"):
		ui.call("set_quests_summary", qlist)
	_sync_world_hints()

func _begin_fx_frame() -> void:
	var fid := Engine.get_process_frames()
	if fid != _fx_frame_id:
		_fx_frame_id = fid
		_fx_frame_popup_slot = 0
		_fx_frame_bursts = 0
		_fx_frame_sfx.clear()

func _spawn_player_popup(world_pos: Vector2, text: String, color: Color, important: bool = false, base_y: float = -16.0) -> void:
	if world_view == null or text.is_empty():
		return
	if not (is_finite(world_pos.x) and is_finite(world_pos.y)):
		return
	_begin_fx_frame()
	var slot := _fx_frame_popup_slot
	_fx_frame_popup_slot += 1
	var x_off := 0.0 if slot == 0 else (10.0 if (slot % 2) == 1 else -10.0)
	var y_off := base_y - float(slot) * 8.0
	world_view.spawn_popup(world_pos + Vector2(x_off, y_off), text, color, important)

func _spawn_fx_burst(world_pos: Vector2, style: String, force: bool = false) -> void:
	if world_view == null or style.is_empty():
		return
	if not (is_finite(world_pos.x) and is_finite(world_pos.y)):
		return
	_begin_fx_frame()
	if not force and _fx_frame_bursts >= MAX_FRAME_BURSTS:
		return
	_fx_frame_bursts += 1
	world_view.spawn_burst(world_pos, style)

func _play_sfx(event_key: String, pitch: float = 1.0) -> void:
	if not is_instance_valid(_audio_director) or event_key.is_empty():
		return
	_begin_fx_frame()
	if not SFX_STORM_EXEMPT.has(event_key):
		if _fx_frame_sfx.has(event_key):
			return
		_fx_frame_sfx[event_key] = true
	_audio_director.handle_event(event_key, true, "", pitch)

func _bump_combo(world_pos: Vector2, label: String = "", on_receipt:=false) -> float:
	_action_combo = mini(12, _action_combo + 1)
	_action_combo_timer = 0.0
	var valid_pos: bool = is_finite(world_pos.x) and is_finite(world_pos.y)
	if _action_combo >= 3 and not label.is_empty() and world_view != null and valid_pos:
		var tier_col := Color("fff3b0") if _action_combo >= 9 else (Color("ff9e44") if _action_combo >= 6 else Color("ffe27a"))
		if not on_receipt: _spawn_player_popup(world_pos, "%dx %s!" % [_action_combo, label], tier_col, true, -21.0)
		if _action_combo == 6:
			_spawn_fx_burst(world_pos + Vector2(0, -6), "coin")
		elif _action_combo >= 9:
			_spawn_fx_burst(world_pos + Vector2(0, -6), "harvest")
	return 1.0 + float(mini(_action_combo - 1, 7)) * 0.055

func _snapshot_inv_map(inv: Array) -> Dictionary:
	return GatherRibbon.basket(inv)

func _snapshot_farm_map(s: Dictionary, scene: String) -> Dictionary:
	if scene != "overworld" and scene != "greenhouse":
		return {}
	var arr: Variant = s.get("greenhouse_farm", []) if scene == "greenhouse" else s.get("farm", [])
	var map: Dictionary = {}
	if not arr is Array: return map
	for row: Variant in arr:
		if not row is Dictionary: continue
		var row_dict: Dictionary = row as Dictionary
		var idx := _int_or(row_dict.get("index"), -1)
		if idx < 0: continue
		map[idx] = {
			"tilled": _as_bool(row_dict.get("tilled", false)),
			"watered": _as_bool(row_dict.get("watered", false)),
			"crop": _int_or(row_dict.get("crop"), 0),
			"stage": _int_or(row_dict.get("stage"), 0),
			"giant": _as_bool(row_dict.get("giant", false)),
			"pos": _finite_vec2(row_dict.get("pos"), Vector2.ZERO)
		}
	return map

func _snapshot_mine_state(s: Dictionary) -> Dictionary:
	var mine: Variant = s.get("mine", {})
	var mob_map: Dictionary = {}
	var broken_rocks: Dictionary = {}
	var broken := 0
	if mine is Dictionary:
		var mine_dict: Dictionary = mine as Dictionary
		var rocks: Array = _as_array(mine_dict.get("rocks"))
		for i: int in range(rocks.size()):
			var rock: Variant = rocks[i]
			if rock is Dictionary:
				var rdict: Dictionary = rock as Dictionary
				if _as_bool(rdict.get("broken", false)):
					broken += 1
					var ridx := _int_or(rdict.get("index"), i)
					broken_rocks[ridx] = _finite_vec2(rdict.get("pos"), Vector2.ZERO)
		for mob: Variant in _as_array(mine_dict.get("mobs")):
			if not mob is Dictionary: continue
			var mdict: Dictionary = mob as Dictionary
			var idx := _int_or(mdict.get("index"), -1)
			if idx < 0: continue
			mob_map[idx] = {
				"hp": _float_or(mdict.get("hp"), 0.0),
				"dead": _as_bool(mdict.get("dead", false)),
				"pos": _finite_vec2(mdict.get("pos"), Vector2.ZERO)
			}
	return {"mobs": mob_map, "broken": broken, "broken_rocks": broken_rocks}

func _snapshot_fruit_tree_mask(raw_trees: Variant) -> int:
	if not raw_trees is Array:
		return 0
	var arr: Array = raw_trees as Array
	var mask: int = 0
	var count: int = mini(arr.size(), 30)
	for i: int in range(count):
		var row_v: Variant = arr[i]
		if not row_v is Dictionary:
			continue
		var td: Dictionary = row_v as Dictionary
		if _as_bool(td.get("fruit_ready", false)):
			mask |= (1 << (i * 2))
		if _as_bool(td.get("sap_ready", false)):
			mask |= (1 << (i * 2 + 1))
	return mask

func _fx_location_key(s: Dictionary, scene: String) -> String:
	if MINE_SCENES.has(scene):
		var mine_d: Dictionary = _as_dict(s.get("mine"))
		return scene + ":" + str(_int_or(mine_d.get("floor"), 0))
	return scene

func _reset_fx_baseline(s: Dictionary) -> void:
	var scene := str(s.get("scene_key", "overworld"))
	_fx_scene = _fx_location_key(s, scene)
	_fx_day = _int_or(s.get("day"), -1)
	_fx_money = _int_or(s.get("money"), 0)
	_fx_hp = _float_or(s.get("hp"), 100.0)
	var raw_inv: Variant = s.get("inventory")
	_fx_inv = _snapshot_inv_map(_as_array(raw_inv))
	_fx_inv_ref = raw_inv if raw_inv is Array else null
	_fx_farm = _snapshot_farm_map(s, scene)
	var farm_key := "greenhouse_farm" if scene == "greenhouse" else ("farm" if scene == "overworld" else "")
	var raw_farm: Variant = s.get(farm_key) if not farm_key.is_empty() else null
	_fx_farm_ref = raw_farm if raw_farm is Array else null
	var raw_trees: Variant = s.get("fruit_trees") if scene == "overworld" else null
	_fx_fruit_trees_mask = _snapshot_fruit_tree_mask(raw_trees)
	_fx_fruit_trees_ref = raw_trees if raw_trees is Array else null
	var mine_info := _snapshot_mine_state(s)
	_fx_mobs = _as_dict(mine_info.get("mobs"))
	_fx_rocks_broken = _int_or(mine_info.get("broken"), 0)
	_fx_broken_rocks = _as_dict(mine_info.get("broken_rocks"))
	var mine_raw: Variant = s.get("mine")
	_fx_mine_rocks_ref = (mine_raw as Dictionary).get("rocks") if mine_raw is Dictionary else null
	_fx_mine_mobs_ref = (mine_raw as Dictionary).get("mobs") if mine_raw is Dictionary else null
	_fx_pending_prof = _int_or(s.get("pending_profession_skill"), -1)
	_fx_knockout_count = _int_or(s.get("knockout_count"), 0)
	_fx_rescue_count = _int_or(s.get("rescue_count"), 0)
	_fx_frame_popup_slot = 0
	_fx_frame_bursts = 0
	_fx_frame_sfx.clear()
	_toast_queue.clear()
	_toast_cooldown = 0.0
	_toast_was_busy = false
	_celebration_cooldown = 0.0
	_celebration_was_busy = false
	if bridge != null and bridge.has_method("pop_toasts"):
		bridge.call("pop_toasts")
	_suppress_next_pickup_fx = false
	_fx_initialized = true

func _current_notice_text() -> String:
	if ui == null:
		return ""
	var notice_lbl: Variant = ui.get("_notice_text")
	if notice_lbl is Label and is_instance_valid(notice_lbl as Label):
		return (notice_lbl as Label).text
	return ""

func _is_notice_idle() -> bool:
	if ui == null:
		return false
	var notice_panel: Variant = ui.get("_notice")
	if notice_panel is Control and is_instance_valid(notice_panel as Control):
		if (notice_panel as Control).visible:
			return false
	return true

func _enqueue_toast(msg: String) -> void:
	var clean := msg.strip_edges()
	if clean.is_empty():
		return
	if not _is_notice_idle() and _current_notice_text() == clean:
		return
	if _toast_queue.has(clean):
		return
	if _toast_queue.size() >= TOAST_QUEUE_MAX:
		_toast_queue.remove_at(0)
	_toast_queue.append(clean)

func _pump_toast_queue() -> void:
	if ui == null or _toast_queue.is_empty() or not _progress_kind.is_empty() or ui.modal_kind() in ["movie_show","night_watch"]:
		return
	if _toast_cooldown > 0.0 or not _is_notice_idle():
		return
	var next_msg: String = _toast_queue[0]
	_toast_queue.remove_at(0)
	if not next_msg.is_empty():
		ui.show_message(next_msg)
		_toast_was_busy = true

func _drain_toasts(defer_display: bool = false) -> void:
	if bridge == null or ui == null or not _session_started or not _fx_initialized:
		return
	if not bridge.has_method("pop_toasts"):
		return
	var raw_toasts: Variant = bridge.call("pop_toasts")
	if not raw_toasts is Array:
		return
	for entry: Variant in (raw_toasts as Array):
		_enqueue_toast(str(entry))
	if not defer_display:
		_pump_toast_queue()

func _is_celebration_idle() -> bool:
	if ui == null:
		return false
	var panel_var: Variant = ui.get("_celebration_panel")
	if panel_var is Control and is_instance_valid(panel_var as Control):
		var age_var: Variant = ui.get("_celebration_age")
		if age_var is float or age_var is int:
			return float(age_var) >= 3.6
		return not (panel_var as Control).visible
	return true

func _queue_celebration(title: String, detail: String = "") -> void:
	if title.is_empty() or ui == null or not ui.has_method("show_celebration"):
		return
	for existing: Dictionary in _celebration_queue:
		if str(existing.get("title", "")) == title and str(existing.get("detail", "")) == detail:
			return
	if _celebration_queue.is_empty() and _celebration_cooldown <= 0.0 and _is_celebration_idle() and not ui.is_modal_open() and _progress_kind.is_empty() and _window_focused:
		ui.call("show_celebration", title, detail)
		_duck_music(-3.4, 1.15)
		_celebration_was_busy = true
		return
	if _celebration_queue.size() >= CELEBRATION_QUEUE_MAX:
		_celebration_queue.remove_at(0)
	_celebration_queue.append({"title": title, "detail": detail})

func _pump_celebration_queue() -> void:
	if ui == null or _celebration_queue.is_empty() or not ui.has_method("show_celebration"):
		return
	if _celebration_cooldown > 0.0 or not _is_celebration_idle():
		return
	var entry: Dictionary = _celebration_queue[0]
	_celebration_queue.remove_at(0)
	var title: String = str(entry.get("title", ""))
	var detail: String = str(entry.get("detail", ""))
	if not title.is_empty():
		ui.call("show_celebration", title, detail)
		_duck_music(-3.4, 1.15)
		_celebration_was_busy = true

func _process_state_feedback(s: Dictionary) -> void:
	if not _session_started or world_view == null:
		return
	if not _fx_initialized:
		_reset_fx_baseline(s)
		return
	var scene := str(s.get("scene_key", "overworld"))
	var fx_loc := _fx_location_key(s, scene)
	var player: Vector2 = _finite_vec2(s.get("player"), Vector2.ZERO)
	var money := _int_or(s.get("money"), 0)
	var gained_money := money > _fx_money
	if gained_money:
		var gained := money - _fx_money
		_play_sfx("coin")
		_spawn_player_popup(player, "+%d 金" % gained, Color("ffe27a"), gained >= 50, -16.0)
		_spawn_fx_burst(player + Vector2(0, -8), "coin")
		if ui != null and ui.has_method("pulse_money"):
			ui.call("pulse_money")
	_fx_money = money
	var knockout_count := _int_or(s.get("knockout_count"), 0)
	var knocked_out := knockout_count > _fx_knockout_count
	if knocked_out:
		_play_sfx("hurt")
		_spawn_player_popup(player, "体力不支晕倒！", Color("ff6b6b"), true, -16.0)
		_spawn_fx_burst(player + Vector2(0, -6), "hit", true)
		world_view.trigger_shake(3.0, 0.28)
		_add_camera_trauma(0.85)
		_trigger_hitstop(0.055)
		_trigger_camera_impulse(Vector2(0.0, 1.0), 2.4, 0.24)
	_fx_knockout_count = knockout_count
	var rescue_count := _int_or(s.get("rescue_count"), 0)
	if rescue_count > _fx_rescue_count:
		_play_sfx("water")
		_spawn_player_popup(player, "潮汐救援上岸！", Color("7fe6dc"), true, -16.0)
		_spawn_fx_burst(player + Vector2(0, -4), "ripple", true)
		world_view.trigger_shake(1.8, 0.16)
		_add_camera_trauma(0.35)
		_trigger_camera_impulse(Vector2(0.0, -1.0), 1.3, 0.14)
	_fx_rescue_count = rescue_count
	var hp := _float_or(s.get("hp"), 100.0)
	if hp < _fx_hp - 0.1 and fx_loc == _fx_scene and not knocked_out:
		var dmg := maxi(1, roundi(_fx_hp - hp))
		_play_sfx("hurt")
		_spawn_player_popup(player, "-%d" % dmg, Color("ff6b6b"), true, -14.0)
		world_view.trigger_shake(2.4, 0.16)
		_add_camera_trauma(0.55)
		_trigger_hitstop(0.030)
		var hurt_facing: float = _float_or(s.get("facing"), PI * 0.5)
		_trigger_camera_impulse(Vector2(-cos(hurt_facing), -sin(hurt_facing)), 1.55, 0.14)
	_fx_hp = hp
	var prof_skill := _int_or(s.get("pending_profession_skill"), -1)
	if prof_skill >= 0 and _fx_pending_prof < 0:
		_play_sfx("levelup")
		_spawn_player_popup(player, "技能升级！", Color("ffe87c"), true, -20.0)
		_queue_celebration("技能达到专精门槛", "按 P 选择你的海岸专精路线！")
	_fx_pending_prof = prof_skill
	var farm_harvested := false
	var orchard_harvested := false
	var mine_acted := false
	var cur_day := _int_or(s.get("day"), _fx_day)
	var day_changed := cur_day != _fx_day
	_fx_day = cur_day
	if fx_loc != _fx_scene or day_changed:
		_action_combo = 0
		_action_combo_timer = 0.
		_fx_scene = fx_loc
		_fx_farm = _snapshot_farm_map(s, scene)
		var farm_key_reset := "greenhouse_farm" if scene == "greenhouse" else ("farm" if scene == "overworld" else "")
		var raw_farm_reset: Variant = s.get(farm_key_reset) if not farm_key_reset.is_empty() else null
		_fx_farm_ref = raw_farm_reset if raw_farm_reset is Array else null
		var raw_trees_reset: Variant = s.get("fruit_trees") if scene == "overworld" else null
		_fx_fruit_trees_mask = _snapshot_fruit_tree_mask(raw_trees_reset)
		_fx_fruit_trees_ref = raw_trees_reset if raw_trees_reset is Array else null
		var ms := _snapshot_mine_state(s)
		_fx_mobs = _as_dict(ms.get("mobs"))
		_fx_rocks_broken = _int_or(ms.get("broken"), 0)
		_fx_broken_rocks = _as_dict(ms.get("broken_rocks"))
		var mine_raw_reset: Variant = s.get("mine")
		_fx_mine_rocks_ref = (mine_raw_reset as Dictionary).get("rocks") if mine_raw_reset is Dictionary else null
		_fx_mine_mobs_ref = (mine_raw_reset as Dictionary).get("mobs") if mine_raw_reset is Dictionary else null
	else:
		var facing := _float_or(s.get("facing"), PI * 0.5)
		if FARM_SCENES.has(scene):
			var farm_key := "greenhouse_farm" if scene == "greenhouse" else "farm"
			var raw_farm: Variant = s.get(farm_key)
			var farm_same: bool = raw_farm is Array and _fx_farm_ref is Array and is_same(raw_farm, _fx_farm_ref)
			if not farm_same:
				var cur_farm := _snapshot_farm_map(s, scene)
				var farm_acted := false
				for idx: Variant in cur_farm:
					if not _fx_farm.has(idx): continue
					var prev: Dictionary = _fx_farm[idx]
					var cur: Dictionary = cur_farm[idx]
					var pos: Vector2 = _finite_vec2(cur.get("pos"), player)
					var prev_crop := _int_or(prev.get("crop"), 0)
					var cur_crop := _int_or(cur.get("crop"), 0)
					if (prev_crop > 0 and cur_crop == 0) or (prev_crop > 0 and prev_crop == cur_crop and _int_or(cur.get("stage"), 0) < _int_or(prev.get("stage"), 0)):
						farm_harvested = true
						farm_acted = true
						_play_sfx("harvest", _bump_combo(pos, "丰收", true))
						_spawn_fx_burst(pos, "harvest")
						if _as_bool(prev.get("giant", false)) and cur_crop == 0:
							_spawn_fx_burst(pos + Vector2(0.0, -6.0), "harvest", true)
							_spawn_player_popup(pos, "巨型丰收！", Color("ffe87c"), true, -20.0)
							world_view.trigger_shake(1.6, 0.15)
							_add_camera_trauma(0.50)
							_trigger_hitstop(0.038)
							_duck_music(-2.8, 0.75)
							_trigger_camera_impulse(Vector2(0.0, -1.0), 1.75, 0.16)
						else:
							if _action_combo >= 3:
								_add_camera_trauma(0.14)
							_trigger_camera_impulse(Vector2(0.0, -1.0), 0.42, 0.07)
					elif not _as_bool(prev.get("tilled", false)) and _as_bool(cur.get("tilled", false)):
						farm_acted = true
						_play_sfx("till", _bump_combo(pos, "连翻"))
						_spawn_fx_burst(pos, "till")
					elif prev_crop == 0 and cur_crop > 0:
						farm_acted = true
						_play_sfx("till", _bump_combo(pos, "连种"))
						_spawn_fx_burst(pos, "till")
					elif not _as_bool(prev.get("watered", false)) and _as_bool(cur.get("watered", false)):
						farm_acted = true
						_play_sfx("water", _bump_combo(pos, "连浇"))
						_spawn_fx_burst(pos, "water")
				if farm_acted:
					world_view.trigger_action_lunge(facing)
				_fx_farm = cur_farm
				_fx_farm_ref = raw_farm if raw_farm is Array else null
		if scene == "overworld":
			var raw_trees: Variant = s.get("fruit_trees")
			var trees_same: bool = raw_trees is Array and _fx_fruit_trees_ref is Array and is_same(raw_trees, _fx_fruit_trees_ref)
			if not trees_same:
				var cur_tree_mask: int = _snapshot_fruit_tree_mask(raw_trees)
				var cleared_bits: int = _fx_fruit_trees_mask & ~cur_tree_mask
				if cleared_bits != 0 and raw_trees is Array:
					var trees_arr: Array = raw_trees as Array
					var burst_pos: Vector2 = player
					var tree_count: int = mini(trees_arr.size(), 30)
					for ti: int in range(tree_count):
						var pair_bits: int = (3 << (ti * 2))
						if (cleared_bits & pair_bits) != 0 and trees_arr[ti] is Dictionary:
							burst_pos = _finite_vec2((trees_arr[ti] as Dictionary).get("pos"), player)
							break
					orchard_harvested = true
					_play_sfx("harvest", _bump_combo(burst_pos, "采果", true))
					_spawn_fx_burst(burst_pos + Vector2(0.0, -10.0), "harvest")
					world_view.trigger_action_lunge(facing)
					_trigger_camera_impulse(Vector2(0.0, -1.0), 0.45, 0.08)
				_fx_fruit_trees_mask = cur_tree_mask
				_fx_fruit_trees_ref = raw_trees if raw_trees is Array else null
		if MINE_SCENES.has(scene):
			var mine_raw_cur: Variant = s.get("mine")
			var raw_mrocks: Variant = (mine_raw_cur as Dictionary).get("rocks") if mine_raw_cur is Dictionary else null
			var raw_mmobs: Variant = (mine_raw_cur as Dictionary).get("mobs") if mine_raw_cur is Dictionary else null
			var mine_same: bool = raw_mrocks is Array and _fx_mine_rocks_ref is Array and is_same(raw_mrocks, _fx_mine_rocks_ref) and raw_mmobs is Array and _fx_mine_mobs_ref is Array and is_same(raw_mmobs, _fx_mine_mobs_ref)
			if not mine_same:
				var ms := _snapshot_mine_state(s)
				var cur_broken := _int_or(ms.get("broken"), 0)
				var cur_broken_rocks: Dictionary = _as_dict(ms.get("broken_rocks"))
				if cur_broken > _fx_rocks_broken:
					var broken_positions: Array[Vector2] = []
					for ridx: Variant in cur_broken_rocks:
						if not _fx_broken_rocks.has(ridx):
							broken_positions.append(_finite_vec2(cur_broken_rocks[ridx], player))
					if broken_positions.is_empty():
						var fallback_pos := player
						var mine_dict: Dictionary = _as_dict(s.get("mine"))
						for rock: Variant in _as_array(mine_dict.get("rocks")):
							if rock is Dictionary and _as_bool((rock as Dictionary).get("broken", false)):
								fallback_pos = _finite_vec2((rock as Dictionary).get("pos"), fallback_pos)
								if fallback_pos.distance_to(player) < 28.0:
									break
						broken_positions.append(fallback_pos)
					var first_broken: Vector2 = broken_positions[0]
					mine_acted = true
					_play_sfx("hit", _bump_combo(first_broken, "连凿"))
					world_view.trigger_action_lunge(facing)
					for bpos: Vector2 in broken_positions:
						_spawn_fx_burst(bpos, "rock")
					world_view.trigger_shake(1.4, 0.11)
					_add_camera_trauma(0.42 if broken_positions.size() >= 2 else 0.24)
					if broken_positions.size() >= 2:
						_trigger_hitstop(0.028)
					elif _action_combo >= 3:
						_trigger_hitstop(0.018)
					_trigger_camera_impulse(first_broken - player, 1.5 if broken_positions.size() >= 2 else 1.15, 0.11)
				_fx_rocks_broken = cur_broken
				_fx_broken_rocks = cur_broken_rocks
				var cur_mobs: Dictionary = _as_dict(ms.get("mobs"))
				for idx: Variant in cur_mobs:
					if not _fx_mobs.has(idx): continue
					var pm: Dictionary = _fx_mobs[idx]
					var cm: Dictionary = cur_mobs[idx]
					var mpos: Vector2 = _finite_vec2(cm.get("pos"), player)
					var prev_hp := _float_or(pm.get("hp"), 0.0)
					var cur_hp := _float_or(cm.get("hp"), 0.0)
					var died := _as_bool(cm.get("dead", false)) and not _as_bool(pm.get("dead", false))
					if died or cur_hp < prev_hp - 0.1:
						var mdmg := maxi(1, roundi(prev_hp - maxf(0.0, cur_hp)))
						mine_acted = true
						_play_sfx("hit", _bump_combo(mpos, "连击"))
						world_view.trigger_action_lunge(facing)
						if world_view.has_method("flash_mob"):
							world_view.call("flash_mob", int(idx))
						world_view.spawn_popup(mpos + Vector2(0, -12), "-%d" % mdmg, Color("ffbe6b"), died or mdmg >= 15)
						_spawn_fx_burst(mpos + Vector2(0, -4), "ko" if died else "hit")
						world_view.trigger_shake(1.9 if died else 1.3, 0.13)
						_add_camera_trauma(0.62 if died else 0.34)
						_trigger_hitstop(0.042 if died else 0.022)
						_trigger_camera_impulse(mpos - player, 1.85 if died else 1.2, 0.14 if died else 0.10)
				_fx_mobs = cur_mobs
				_fx_mine_rocks_ref = raw_mrocks if raw_mrocks is Array else null
				_fx_mine_mobs_ref = raw_mmobs if raw_mmobs is Array else null
	var suppress_pickup := _suppress_next_pickup_fx
	_suppress_next_pickup_fx = false
	var raw_inv: Variant = s.get("inventory")
	var inv_same: bool = raw_inv is Array and _fx_inv_ref is Array and is_same(raw_inv, _fx_inv_ref)
	if not inv_same:
		var cur_inv := _snapshot_inv_map(_as_array(raw_inv))
		var gains:=GatherRibbon.incoming(_fx_inv,cur_inv)
		_fx_inv = cur_inv
		_fx_inv_ref = raw_inv if raw_inv is Array else null
		if not gains.is_empty():
			var chain:=_action_combo if farm_harvested or orchard_harvested else 0
			var modal_open_fx: bool = ui != null and ui.is_modal_open()
			if not farm_harvested and not orchard_harvested and not mine_acted and not gained_money and not suppress_pickup and not modal_open_fx:
				var lift := _bump_combo(player, "连拾", true)
				chain=_action_combo
				if not _first_care_sound: _play_sfx("pickup",lift)
				_spawn_fx_burst(player + Vector2(0, -6), "pickup")
			world_view.show_pickups(gains,chain,GatherRibbon.protected_hud(ui._hud))

func _process(delta: float) -> void:
	var dt: float = clampf(delta, 0.0, 0.1) if is_finite(delta) else 0.0
	_advance_transition_curtain(dt)
	if _framing and (_fish_active or not _progress_kind.is_empty() or ui.is_modal_open()):
		_set_viewfinder(false)
	if not _framing and _window_focused and _session_started and _progress_kind.is_empty() and ui != null:
		var modal_open: bool = ui.is_modal_open()
		if _action_combo > 0 and not modal_open:
			_action_combo_timer += dt
			if _action_combo_timer >= 1.8:
				_action_combo = 0
				_action_combo_timer = 0.0
		var notice_idle: bool = _is_notice_idle()
		if notice_idle:
			if _toast_was_busy:
				_toast_was_busy = false
				_toast_cooldown = TOAST_GAP_SEC
			elif _toast_cooldown > 0.0:
				_toast_cooldown = maxf(0.0, _toast_cooldown - dt)
		else:
			_toast_was_busy = true
		if not _toast_queue.is_empty() and _toast_cooldown <= 0.0:
			_pump_toast_queue()
		var cel_idle: bool = _is_celebration_idle()
		if cel_idle:
			if _celebration_was_busy:
				_celebration_was_busy = false
				_celebration_cooldown = CELEBRATION_GAP_SEC
			elif _celebration_cooldown > 0.0:
				_celebration_cooldown = maxf(0.0, _celebration_cooldown - dt)
		else:
			_celebration_was_busy = true
		if not modal_open and not _celebration_queue.is_empty() and _celebration_cooldown <= 0.0:
			_pump_celebration_queue()
		elif _tide_bell_armed and not modal_open and cel_idle and _celebration_cooldown <= 0.0 and TideNotes.ready(state):
			# Consume only at presentation time, so no stale announcement can
			# survive a cancelled session, blocked tide or modal.
			_tide_bell_armed = false
			ui.set_tide_bell(false)
			_play_sfx("tide_bell")
			_queue_celebration("潮铃响了", "北滩露出来了  ·  按 T 翻开看潮笺")
	if world_view != null and not state.is_empty():
		if _window_focused:
			_atmo_time = fposmod(_atmo_time + dt, 3600.0)
			var wv_has_hook: bool = world_view.has_method("set_atmosphere_mood")
			if wv_has_hook or not _world_view_owns_atmosphere():
				_atmo_sync_accum += dt
				if _atmo_sync_accum >= 0.25:
					_atmo_sync_accum = 0.0
					_sync_atmosphere_mood()
			_audio_mix_sync_accum += dt
			if _audio_mix_sync_accum >= 0.25:
				_audio_mix_sync_accum = 0.0
				_sync_audio_mix_profile()
			var visual_dt: float = dt
			if _hitstop_timer > 0.0:
				_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
				visual_dt = 0.0
			if _animal_lens:
				if not _animal_lens.held(): world_view.advance_time(visual_dt)
				_animal_lens.advance()
			else:
				world_view.advance_time(visual_dt)
				_advance_camera_choreography(dt)

func _refresh(check_disk: bool = true, defer_toasts: bool = false) -> void:
	# Some commands close a modal and refresh immediately (for example load).
	# Consume that transition here so the next physics step does not re-snapshot.
	if _was_modal and not ui.is_modal_open():
		bridge.close_interaction()
		_was_modal = false
		_refresh_time = 0.0
	var raw_state: Variant = bridge.call("frame_snapshot") if (not check_disk and bridge.has_method("frame_snapshot")) else bridge.snapshot()
	state = _as_dict(raw_state)
	var scene: String = str(state.get("scene_key","overworld"))
	var location: String = scene
	if MINE_SCENES.has(scene):
		var mine_state: Dictionary = _as_dict(state.get("mine"))
		location = scene + ":" + str(_int_or(mine_state.get("floor"), 0))
	var scene_changed: bool = location != _previous_scene
	if scene_changed:
		var had_prev_scene: bool = not _previous_scene.is_empty()
		var prev_was_mine: bool = _previous_scene.begins_with("mine:") or _previous_scene.begins_with("skull:")
		var prev_was_desert: bool = _previous_scene == "desert"
		if ui.modal_kind() == "hall":
			bridge.close_interaction()
			ui.close_modal()
		_end_journal()
		_clear_route()
		_reset_camera_choreography()
		_clear_input_buffers()
		_hold_interact_timer = 0.0
		_hold_interact_armed = false
		_dash_timer = 0.0
		_dash_ghost_accum = 0.0
		_previous_scene = location
		var skip_curtain: bool = _suppress_next_transition
		_suppress_next_transition = false
		if not skip_curtain and had_prev_scene and _session_started and _progress_kind.is_empty():
			var curtain_col: Color = TRANSITION_NAVY
			if MINE_SCENES.has(scene) or prev_was_mine:
				curtain_col = TRANSITION_MINE
			elif scene == "desert" or prev_was_desert:
				curtain_col = TRANSITION_SAND
			elif INDOOR_MUSIC_SCENES.has(scene):
				curtain_col = TRANSITION_WARM
			_trigger_transition_curtain(curtain_col, 0.16, 0.65, TRANSITION_PRIORITY_SCENE)
	elif _suppress_next_transition:
		_suppress_next_transition = false
	_refresh_audio_context()
	var seen := _int_or(state.get("mine_story_seen"), 0)
	var fresh := seen & ~_mine_story_seen
	if fresh != 0:
		var jdata: Dictionary = _as_dict(bridge.journal_data())
		_queue_mine_story_pages(_as_array(jdata.get("pages")), fresh)
	_mine_story_seen = seen
	var player: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
	if not scene_changed and is_finite(_cam_last_player_pos.x) and player.distance_squared_to(_cam_last_player_pos) > CAM_TELEPORT_DIST_SQ:
		_reset_camera_choreography()
	_cam_last_player_pos = player
	_follow_player(scene, player)
	ui.refresh(state)
	world_view.update_state(state,0)
	var atmo_weather: String = str(state.get("weather", ""))
	var atmo_season: int = _int_or(state.get("season"), 0)
	var atmo_typhoon: bool = _as_bool(state.get("tide_typhoon_surge", false))
	if scene_changed or scene != _atmo_last_scene or atmo_weather != _atmo_last_weather or atmo_season != _atmo_last_season or atmo_typhoon != _atmo_last_typhoon:
		_atmo_last_scene = scene
		_atmo_last_weather = atmo_weather
		_atmo_last_season = atmo_season
		_atmo_last_typhoon = atmo_typhoon
		_atmo_sync_accum = 0.0
		_sync_atmosphere_mood()
	_process_state_feedback(state)
	_drain_toasts(defer_toasts)
	var qday := _int_or(state.get("day"), -1)
	if qday != _talked_day:
		_talked_day = qday
		_talked_npcs_today.clear()
		_sync_world_hints()
	if _session_started and (qday != _quest_sync_day or scene != _quest_sync_scene):
		_quest_sync_day = qday
		_quest_sync_scene = scene
		_update_quest_state(bridge.quest_list())

func _queue_mine_story_pages(pages: Array, fresh: int) -> void:
	var chapters: Dictionary = {}
	for page_var: Variant in pages:
		if not page_var is Dictionary: continue
		var page: Dictionary = page_var as Dictionary
		if str(page.get("kind","")) != "mine_story" or not _as_bool(page.get("unlocked",false)): continue
		var id := _int_or(page.get("story_id"), -1)
		if id>=0 and id<32 and (fresh & (1 << id)) != 0: chapters[id] = page
	var ids: Array = chapters.keys()
	ids.sort()
	if not ids.is_empty():
		_duck_music(-2.8, 1.0)
	for id: int in ids:
		var page: Dictionary = chapters[id]
		ui.queue_battle_story(str(page.get("title","")),str(page.get("body","")))

func _photo_dir() -> String:
	return photo_directory_override if photo_directory_override.is_absolute_path() else ProjectSettings.globalize_path("user://photos")

func _show_album(nearby: Dictionary, developed: Dictionary = {}, direct := false) -> void:
	var store := AnimalPrints.new(_photo_dir())
	store.scan()
	ui.show_animal_album(store,nearby,developed,direct)

func _portrait_subject(nearby: Dictionary) -> Dictionary:
	if nearby.is_empty() or nearby.get("incubating")!=false: return {}
	var group := _as_dict(state.get("husbandry"))
	if group.get("epoch")!=nearby.get("epoch"): return {}
	for a: Dictionary in group.get("animals",[]):
		if a.get("area_id")!=nearby.get("area_id") or a.get("index")!=nearby.get("index"): continue
		if a.get("kind")!=nearby.get("kind") or a.get("incubating")!=false or a.get("group_count",1)!=1: return {}
		if bridge.animal_select(a.area_id,a.index,a.epoch).get("ok")==true:
			return a
	return {}

func _open_animal_lens(nearby: Dictionary) -> void:
	if _framing or _fish_active or not _window_focused or ui.modal_kind() not in ["animals","animal_album"]: return
	var resident := _portrait_subject(nearby)
	if resident.is_empty():
		ui.return_to_herd({},"再走近一些，选好要拍的那只。")
		return
	var store := AnimalPrints.new(_photo_dir())
	store.scan(resident.kind)
	ui.close_modal()
	_set_viewfinder(true)
	if not _framing: return
	_animal_lens=AnimalLens.new()
	_animal_lens.open(self,resident,store)

func _leave_animal_lens(message := "") -> void:
	if not _animal_lens: return
	var who := _animal_lens.subject
	_set_viewfinder(false)
	if _window_focused and _session_started and not _quitting and _progress_kind.is_empty():
		ui.return_to_herd(who,message)

func _set_viewfinder(opened: bool) -> void:
	if _framing == opened: return
	if opened and (not _session_started or _quitting or _fish_active or not _progress_kind.is_empty() or ui.is_modal_open()):
		return
	if not opened and _animal_lens:
		_animal_lens.finish()
		_animal_lens=null
	_framing = opened
	_photo_epoch += 1
	_shutter_pending = false
	_clear_input_buffers()
	_hold_interact_armed = false
	_hold_interact_timer = 0.
	ui.set_viewfinder(opened)
	world_view.set_viewfinder(opened)

func _save_photo() -> void:
	if not _framing or _shutter_pending: return
	if DisplayServer.get_name() == "headless":
		_set_viewfinder(false)
		return
	_shutter_pending = true
	var epoch := _photo_epoch
	if _animal_lens: _animal_lens.begin_exposure()
	ui.set_viewfinder(true,false)
	# The request may arrive during a UI frame. Wait for a complete clean
	# draw and discard it if focus, mode or the active scene has changed.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or epoch != _photo_epoch or not _framing: return
	if ui.is_modal_open() or not _progress_kind.is_empty() or _quitting:
		_set_viewfinder(false)
		return
	var image := get_viewport().get_texture().get_image()
	if _animal_lens:
		var animal := _animal_lens.subject
		var found := _portrait_subject(animal)
		var saved := {}
		if not found.is_empty():
			var store := AnimalPrints.new(_photo_dir())
			saved=store.keep(_animal_lens.negative(image),animal.kind,_animal_lens.pose(),state)
		if saved.is_empty():
			_leave_animal_lens("没有保存。请检查相册目录与磁盘空间，再拍一次。")
		else:
			_set_viewfinder(false)
			_play_sfx("herd_shutter")
			_show_album(animal,saved)
		return
	var folder := _photo_dir()
	var ok := image != null and not image.is_empty() and not FileAccess.file_exists(folder) and DirAccess.make_dir_recursive_absolute(folder) == OK and DirAccess.dir_exists_absolute(folder)
	if ok:
		var base := "潮间带-" + Time.get_datetime_string_from_system().replace(":","-").replace("T","-")
		var target := folder.path_join(base+".png")
		var n := 1
		while FileAccess.file_exists(target):
			n += 1
			target = folder.path_join(base+"-%d.png" % n)
		ok = image.save_png(target) == OK and FileAccess.file_exists(target)
	_set_viewfinder(false)
	ui.show_message("留影已保存  ·  Shift + V 打开相册" if ok else "照片没有保存，请检查相册目录和磁盘空间。",true)

func _viewfinder_input(event: InputEvent) -> bool:
	if _animal_lens: return _animal_lens.hand(event)
	if event is InputEventKey and event.pressed and not event.echo and not _has_modifier(event):
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if _framing:
			if code in [KEY_ENTER, KEY_KP_ENTER]: _save_photo()
			elif code in [KEY_V,KEY_ESCAPE]: _set_viewfinder(false)
			elif code == KEY_Q:
				_set_viewfinder(false)
				request_exit()
			return true
		if code != KEY_V or not _session_started or not _window_focused or _fish_active or ui.is_modal_open() or not _progress_kind.is_empty(): return false
		if event.shift_pressed:
			var directory := _photo_dir()
			if not DirAccess.dir_exists_absolute(directory):
				ui.show_message("按 V 留影，回车拍下第一张照片。",true)
			elif OS.shell_open(directory) != OK:
				ui.show_message("无法打开相册  ·  "+directory)
		else:
			_set_viewfinder(true)
		return true
	if _framing and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT: _save_photo()
		if event.button_index == MOUSE_BUTTON_RIGHT: _set_viewfinder(false)
		# Cancel must not reach the world as a second right-click interaction.
		return true
	return _framing

func _input(event: InputEvent) -> void:
	if ui != null and _viewfinder_input(event):
		get_viewport().set_input_as_handled()
		return
	if ui == null or not event is InputEventKey:
		return
	var requested_key := event as InputEventKey
	var requested_code := requested_key.physical_keycode if requested_key.physical_keycode != 0 else requested_key.keycode
	if requested_key.pressed and not requested_key.echo and not _has_modifier(requested_key) and requested_code == KEY_Q and _session_started and _progress_kind.is_empty():
		request_exit()
		get_viewport().set_input_as_handled()
		return
	if ui.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if not _session_started or not _progress_kind.is_empty():
		get_viewport().set_input_as_handled()
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or _has_modifier(key_event):
		return
	var key: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
	if key == KEY_SHIFT and not _fish_active and not ui.is_modal_open():
		if _dash_cooldown <= 0.0:
			_try_start_dash()
			get_viewport().set_input_as_handled()
			return
		elif _dash_cooldown <= DASH_BUFFER_MAX_REMAIN:
			_dash_buffer_timer = INPUT_BUFFER_WINDOW
			get_viewport().set_input_as_handled()
			return
	if key == KEY_F and not _fish_active and not ui.is_modal_open():
		if _dash_timer > 0.0:
			_eat_buffer_timer = INPUT_BUFFER_WINDOW
			_interact_buffer_timer = 0.0
		else:
			_command("eat", {"slot": _int_or(state.get("hotbar"), 0)})
		get_viewport().set_input_as_handled()
		return
	if (key == KEY_E or key == KEY_SPACE) and not _fish_active and not ui.is_modal_open():
		_hold_interact_armed = true
		if _dash_timer > 0.0:
			_interact_buffer_timer = INPUT_BUFFER_WINDOW
			_eat_buffer_timer = 0.0
		else:
			_apply_result(_interact_with_audio())
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if _framing: return
	if _quitting or not _window_focused or ui == null or _fish_active or ui.is_modal_open() or not _session_started or not _progress_kind.is_empty():
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed:
			return
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP or mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var step_dir := -1 if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			var cur_slot := _int_or(state.get("hotbar"), 0)
			_command("select_hotbar", {"slot": posmod(cur_slot + step_dir, 9)})
			get_viewport().set_input_as_handled()
			return
		if _dash_timer > 0.0:
			return
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			if ui.has_method("dismiss_day_summary"):
				ui.call("dismiss_day_summary")
			var r_world_pt := get_viewport().get_canvas_transform().affine_inverse() * mouse_event.position
			if not (is_finite(r_world_pt.x) and is_finite(r_world_pt.y)):
				get_viewport().set_input_as_handled()
				return
			var r_target: Dictionary = _query_click_target(r_world_pt, true)
			var r_ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
			var r_prompt: Dictionary = _as_dict(state.get("prompt"))
			if not r_target.is_empty() and _as_bool(r_target.get("exact", false)):
				var t_pos: Vector2 = _finite_vec2(r_target.get("pos"), r_world_pt)
				var t_rad: float = maxf(8.0, _float_or(r_target.get("radius"), 14.0))
				if r_ppos.distance_to(t_pos) <= maxf(t_rad + 8.0, 24.0):
					if _target_matches_prompt(r_target, r_prompt):
						_clear_route()
						_face_toward(t_pos)
						_apply_result(_interact_with_audio())
					else:
						var r_route: Array = bridge.path_to(_finite_vec2(r_target.get("approach"),t_pos))
						if r_route.is_empty() and t_pos.distance_to(r_world_pt) > 0.5:
							r_route = bridge.path_to(r_world_pt)
						if not r_route.is_empty():
							_clear_route()
							route = r_route
							_pending_click_interact = true
							_pending_click_target = r_target
							_sync_route_visual()
						else:
							_clear_route()
							_face_toward(t_pos)
							_apply_result(_interact_with_audio())
					get_viewport().set_input_as_handled()
					return
			_clear_route()
			_face_toward(r_world_pt)
			_apply_result(_interact_with_audio())
			get_viewport().set_input_as_handled()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if ui.has_method("dismiss_day_summary"):
				ui.call("dismiss_day_summary")
			var world_pt := get_viewport().get_canvas_transform().affine_inverse() * mouse_event.position
			if not (is_finite(world_pt.x) and is_finite(world_pt.y)):
				get_viewport().set_input_as_handled()
				return
			if world_view != null:
				world_view.spawn_burst(world_pt, "click")
			var target_info: Dictionary = _query_click_target(world_pt, false)
			var hits: bool = not target_info.is_empty()
			var ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
			var prompt_dict: Dictionary = _as_dict(state.get("prompt"))
			var prompt_matches_click: bool = _target_matches_prompt(target_info, prompt_dict)
			var target_pos: Vector2 = _finite_vec2(target_info.get("pos"), world_pt) if hits else world_pt
			var target_rad: float = maxf(14.0, _float_or(target_info.get("radius"), 16.0)) if hits else 16.0
			if hits and prompt_matches_click and ppos.distance_to(target_pos) <= target_rad + 2.0:
				_clear_route()
				_face_toward(target_pos)
				_apply_result(_interact_with_audio())
			else:
				_clear_route()
				var prefer_target_pos: bool = hits and _as_bool(target_info.get("exact", false))
				if prefer_target_pos:
					route = bridge.path_to(_finite_vec2(target_info.get("approach"),target_pos))
					if route.is_empty() and target_pos.distance_to(world_pt) > 0.5:
						route = bridge.path_to(world_pt)
				else:
					route = bridge.path_to(world_pt)
					if route.is_empty() and hits and target_pos.distance_to(world_pt) > 0.5:
						route = bridge.path_to(target_pos)
				_sync_route_visual()
				if route.is_empty():
					ui.show_message("暂时走不过去，沿路再靠近一点。")
				else:
					_pending_click_interact = hits
					_pending_click_target = target_info if hits else {}
			get_viewport().set_input_as_handled()

func _is_successful_minecart(result: Dictionary) -> bool:
	return result.get("kind") == "minecart" and result.get("ok") == true

func _apply_result(result: Dictionary, refresh_state: bool = true) -> void:
	var message: String = str(result.get("message",""))
	if result.get("kind") == "shipped":
		message = "%s × %d 已放入出货箱，次日结账。" % [result.name, result.count]
	var replied := _herd_reply(result)
	if refresh_state:
		# Keep the item, popup and combo while the first greeting replaces
		# just this collection's generic pickup sound.
		_first_care_sound = replied and result.get("action")=="collect"
		_refresh(true, not message.is_empty() or result.get("kind")=="movie_show")
		_first_care_sound = false
	if not message.is_empty():
		ui.show_message(message,str(result.get("kind",""))=="farm_action")
		if not _as_bool(result.get("ok", false)) and not message.begins_with("附近没有可交互的对象"):
			_play_sfx("ui_tick", 0.78)
	match str(result.get("kind","")):
		"hall": _hall_page(result.get("data", {}), str(result.get("message", "")), true)
		"museum": _museum_page(result.get("data", {}), str(result.get("message", "")), true)
		"joja": _joja_page(result.get("data", {}), str(result.get("message", "")), true)
		"geode": _geode_page(result.get("data", {}), str(result.get("message", "")), true)
		"dialog":
			var did := _int_or(result.get("npc_id", result.get("npc", -1)), -1)
			if did >= 0:
				_talked_npcs_today[did] = true
				_sync_world_hints()
			ui.show_dialog(result)
		"cast_space":
			_hold_interact_armed = false
			_clear_input_buffers()
			ui.show_cast_space(result)
		"movie_show":
			_hold_interact_armed=false
			_clear_input_buffers()
			ui.show_movie(result)
			_refresh_audio_context()
			_sync_projection()
		"movie_offer":
			_hold_interact_armed=false
			_clear_input_buffers()
			ui.show_movie_offer(result)
		"workshop":
			_hold_interact_armed = false
			_clear_input_buffers()
			ui.show_workshop(result, world_view.workshop_picture(str(result.action)))
		"workshop_result":
			if result.action == "greenhouse":
				_play_sfx("levelup")
				_queue_celebration("暖棚落成", "菜畦西边 · 出门按 M 找暖棚")
			elif result.action == "clock":
				_play_sfx("levelup")
				_queue_celebration("金钟立起来了", "乌鸦不再来偷吃庄稼了")
			else:
				_play_sfx("pickup")
		"shipping_book":
			_hold_interact_armed = false
			_clear_input_buffers()
			ui.show_shipping_book(result)
			if result.has("from_bin"): _play_sfx("pickup")
		"shipping":
			_hold_interact_armed = false
			_clear_input_buffers()
			ui.show_shipping(result)
		"shipped":
			_hold_interact_armed = false
			_play_sfx("pickup")
			if world_view != null: world_view.spawn_burst(_finite_vec2(state.get("player"), Vector2.ZERO), "ripple")
		"sleep": _show_sleep_previews()
		"trade": ui.show_trade()
		"trade_result": ui.set_trade_result(result)
		"cook":
			_hold_interact_armed = false
			_clear_input_buffers()
			ui.show_recipes(bridge.recipe_list())
		"craft": ui.show_recipes(bridge.craft_list(),true)
		"seeds": _show_seed_cart()
		"fishing":
			var fish: Variant = result.get("state")
			if fish is Dictionary and _as_bool((fish as Dictionary).get("active", false)) and _int_or((fish as Dictionary).get("session_id"), 0) > 0:
				_fish_publish(result, true)
		"machine_plan": ui.show_machine_plan(result)
		"quests": ui.show_quests(bridge.quest_list())
		"skills":
			if ui.has_method("show_skills"):
				var sdata: Variant = result.get("data")
				if not sdata is Dictionary and bridge.has_method("skills_data"):
					sdata = bridge.call("skills_data")
				ui.call("show_skills", _as_dict(sdata))
		"journal": _show_journal()
		"elevator": ui.show_elevator(bridge.elevator_data())
		"mine_action":
			var eff := str(result.get("effect",""))
			var at_pos: Vector2 = _finite_vec2(result.get("at"), Vector2.ZERO)
			world_view.play_mine_effect(eff, at_pos)
			if eff == "descend":
				_play_sfx("door")
			else:
				world_view.trigger_action_lunge(_float_or(state.get("facing"), PI * 0.5))
				if eff == "attack" or eff == "pick":
					_play_sfx("swing")
	if _as_bool(result.get("ok", false)):
		var rkind := str(result.get("kind", ""))
		var rmsg := str(result.get("message", ""))
		# Livestock already has its own response, even if dialogue shares
		# a word with a household pet.
		if rkind != "husbandry_action" and (rkind == "festival" or rmsg.contains("纪念") or rmsg.contains("蹭") or rmsg.contains("呼噜") or rmsg.contains("喉咙里响")):
			var p_pos: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
			if rmsg.contains("蹭") or rmsg.contains("呼噜") or rmsg.contains("喉咙里响"):
				_spawn_fx_burst(p_pos + Vector2(0, -6), "heart")
				_spawn_player_popup(p_pos, "♥", Color("ff8aa8"), false, -16.0)
				_play_sfx("pickup")
			else:
				_play_sfx("fest")
				_duck_music(-3.0, 0.85)
	if refresh_state and ui.is_modal_open():
		ui.refresh(state)
	# Minecart travel stays in the overworld, so scene-change handling alone
	# cannot invalidate a route to the player's pre-travel destination.
	if _is_successful_minecart(result):
		_clear_route()
		_reset_camera_choreography()
		_clear_input_buffers()
		_refresh_time = 0.0
		if not refresh_state:
			_refresh(false)
		if _session_started and _progress_kind.is_empty():
			_trigger_transition_curtain(TRANSITION_NAVY, 0.14, 0.48, TRANSITION_PRIORITY_WARP)
	if str(result.get("kind", "")) != "fishing": _note_feedback(result)

func _hall_page(value: Variant, message: String, opening: bool = false) -> void:
	if not value is Dictionary or not _as_bool((value as Dictionary).get("ok", false)):
		bridge.close_interaction()
		if ui.modal_kind() == "hall": ui.close_modal()
		var reason := str((value as Dictionary).get("message", message)) if value is Dictionary else message
		if not reason.is_empty(): ui.show_message(reason)
		return
	if opening:
		if ui.has_method("open_hall"):
			ui.call("open_hall", value)
		else:
			bridge.close_interaction()
			ui.show_message("公所木牌暂时无法打开。")
	elif ui.modal_kind() == "hall" and ui.has_method("update_hall"):
		ui.call("update_hall", value, message)

# The Bridge establishes the counter context before presenting this data.
func _joja_page(value: Variant, message: String, opening: bool = false) -> void:
	if not value is Dictionary or (value as Dictionary).is_empty() or not _as_bool((value as Dictionary).get("ok", true)):
		bridge.close_interaction()
		if ui.modal_kind() == "joja": ui.close_modal()
		if not message.is_empty(): ui.show_message(message)
		return
	if opening:
		if ui.has_method("open_joja"):
			ui.call("open_joja", value)
		else:
			bridge.close_interaction()
			ui.show_message("潮贸柜台暂时无法打开。")
	elif ui.modal_kind() == "joja" and ui.has_method("update_joja"):
		ui.call("update_joja", value, message)

func _museum_page(value: Variant, message: String, opening: bool = false, new_books: Array = []) -> void:
	if not value is Dictionary or not _as_bool((value as Dictionary).get("ok", false)):
		ui.close_modal()
		bridge.close_interaction()
		_refresh()
		var reason := str((value as Dictionary).get("message", message)) if value is Dictionary else message
		if not reason.is_empty(): ui.show_message(reason)
		return
	if opening: ui.call("open_museum", value)
	else: ui.call("update_museum", value, message, new_books)

func _geode_page(value: Variant, message: String, opening: bool = false) -> void:
	if not value is Dictionary or not _as_bool((value as Dictionary).get("ok", false)):
		ui.close_modal()
		bridge.close_interaction()
		_refresh()
		var reason := str((value as Dictionary).get("message", message)) if value is Dictionary else message
		if not reason.is_empty(): ui.show_message(reason)
		return
	if opening: ui.call("open_geode", value)
	else: ui.call("update_geode", value, message)

func _apply_smith_result(raw_res: Variant, sfx_key: String) -> void:
	var result: Dictionary = _as_dict(raw_res)
	_refresh()
	var msg := str(result.get("message", ""))
	if _as_bool(result.get("ok", false)):
		_play_sfx(sfx_key)
	elif not msg.is_empty():
		_play_sfx("ui_tick", 0.78)
	var gdata: Variant = result.get("data", {})
	if (not gdata is Dictionary or (gdata as Dictionary).is_empty()) and bridge.has_method("geode_data"):
		gdata = bridge.call("geode_data")
	if ui.modal_kind() != "geode" and gdata is Dictionary and _as_bool((gdata as Dictionary).get("ok", false)) and ui.has_method("show_geode"):
		ui.call("show_geode", gdata)
		if not msg.is_empty() and ui.has_method("update_geode"):
			ui.call("update_geode", gdata, msg)
	else:
		_geode_page(gdata, msg, ui.modal_kind() != "geode")
	_note_feedback(result)

func _show_sleep_previews() -> void:
	# Read only on opening, never from the per-frame snapshot refresh.
	_sleep_previews = [bridge.sleep_preview(0), bridge.sleep_preview(1)]
	ui.show_sleep(_sleep_previews)

func _reset_transient_session_state() -> void:
	ui.dismiss_start()
	_tide_bell_armed = false
	_fx_initialized = false
	_fx_day = -1
	_fx_inv.clear()
	_fx_inv_ref = null
	_fx_farm.clear()
	_fx_farm_ref = null
	_fx_fruit_trees_mask = 0
	_fx_fruit_trees_ref = null
	_fx_mobs.clear()
	_fx_rocks_broken = 0
	_fx_broken_rocks.clear()
	_fx_mine_rocks_ref = null
	_fx_mine_mobs_ref = null
	_fx_frame_popup_slot = 0
	_fx_frame_bursts = 0
	_fx_frame_sfx.clear()
	_sleep_previews.clear()
	_toast_queue.clear()
	_toast_cooldown = 0.0
	_toast_was_busy = false
	_celebration_queue.clear()
	_celebration_cooldown = 0.0
	_celebration_was_busy = false
	_suppress_next_pickup_fx = false
	_hold_interact_timer = 0.0
	_hold_interact_armed = false
	_route_replan_count = 0
	_route_chase_replans = 0
	_route_chase_timer = 0.0
	_clear_input_buffers()
	_dash_timer = 0.0
	_dash_cooldown = 0.0
	_dash_dir = Vector2.ZERO
	_dash_ghost_accum = 0.0
	_action_combo = 0
	_action_combo_timer = 0.0
	_clear_transition_curtain()
	_suppress_next_transition = true
	_reset_camera_choreography()
	_cam_last_player_pos = Vector2.INF
	_clear_atmosphere_effects()
	_atmo_sync_accum = 0.0
	_atmo_last_scene = ""
	_atmo_last_weather = ""
	_atmo_last_season = -1
	_atmo_last_typhoon = false
	_audio_mix_sync_accum = 0.0
	_audio_mix_synced = false
	if is_instance_valid(_audio_director) and _audio_director.has_method("reset_mix_profile"):
		_audio_director.call("reset_mix_profile")
	if world_view != null:
		if world_view.has_method("set_dash_ratio"):
			world_view.call("set_dash_ratio", 1.0)
		if world_view.has_method("clear_transient_fx"):
			world_view.call("clear_transient_fx")
	_talked_npcs_today.clear()
	_talked_day = -1
	_quest_sync_day = -1
	_sync_world_hints()
	if ui != null:
		if ui.has_method("reset_session_ui"):
			ui.call("reset_session_ui")
		elif ui.has_method("dismiss_day_summary"):
			ui.call("dismiss_day_summary")

func _chart_contact(id: int) -> Dictionary:
	for row: Variant in _as_array(state.get("npcs")):
		if row is Dictionary and row.get("id") == id and _int_or(row.get("index"),-1) >= 0:
			return {"kind":INTERACT_KIND_NPC, "index":row.index, "resident":id, "title":str(row.get("name","乡邻"))}
	return {}

# Favor a clear line of sight beside a resident. A second neighbour
# walking past should not immediately win the interaction prompt.
func _chart_clearance(point: Vector2, target: Vector2) -> float:
	var nearest := INF
	for n: Variant in _as_array(state.get("npcs")):
		if not n is Dictionary or n.get("id")==_chart_resident.resident: continue
		var feet := _finite_vec2(n.get("pos"),Vector2.INF)
		if not feet.is_finite() or feet.distance_squared_to(point)>38.0*38.0: continue
		# Walking and carrying villagers look a few paces ahead. Keep
		# clear of that short stretch when choosing a place to talk.
		var closest := feet
		if n.get("activity") in [2,7]:
			var forward := _finite_vec2(n.get("look_at"),feet)-feet
			if forward.length_squared()>0.1:
				closest = Geometry2D.get_closest_point_to_segment(point,feet,feet+forward.normalized()*10.0)
		nearest = minf(nearest,point.distance_to(closest))
	return nearest-point.distance_to(target)

func _beside_resident(target: Vector2, player: Vector2) -> Array:
	var best := INF
	var where := Vector2.INF
	for offset: Vector2 in [Vector2(-8,0),Vector2(8,0),Vector2(-6,5),Vector2(6,5),
			Vector2(-6,-5),Vector2(6,-5),Vector2(-5,0),Vector2(5,0)]:
		var point := target+offset
		if not bridge.can_walk(point) or not _target_matches_prompt(_chart_resident,bridge.query_at(point)): continue
		var score := point.distance_to(player) + absf(offset.y)*0.5 + (3.0 if absf(offset.x)<6.0 else 0.0)
		score -= clampf(_chart_clearance(point,target),0.0,5.0)*2.0
		if score<best:
			best = score
			where = point
	return bridge.path_to(where) if where.is_finite() else []

# Check the fresh prompt after Core has advanced BOTH walkers. Never stop
# just because we reached the point that was under the pin a minute ago.
func _follow_chart_resident(delta: float) -> void:
	var target := _resolve_live_target_pos(_chart_resident)
	var player := _finite_vec2(state.get("player"), Vector2.INF)
	if not target.is_finite() or not player.is_finite() or state.get("scene_key") != "overworld":
		_clear_route()
		ui.show_message("对方已经离开了，打开海图再看看吧。")
		return
	var distance := player.distance_to(target)
	# A few footsteps past a shop can briefly put a passing villager in
	# range. Hold back until their feet settle and E still refers to them.
	var previous := _finite_vec2(_chart_resident.get("last"),target)
	_chart_resident.last = target
	var quiet := 0.0 if target.distance_to(previous)>delta*1.0 else float(_chart_resident.get("quiet",0.0))+delta
	_chart_resident.quiet = quiet
	var ready := _target_matches_prompt(_chart_resident, _as_dict(state.get("prompt")))
	_chart_resident.pause = false
	if ready and distance<=9.0 and quiet<0.12:
		if route.is_empty(): route = bridge.path_to(target)
		if not route.is_empty():
			_chart_resident.pause = true
			_route_blocked_time = 0.0
			return
	if distance<=14.0 and quiet>=0.12:
		var tight := distance<4.5 or _chart_clearance(player,target)<3.5
		# A passer-by may take the prompt between picking a side and
		# arriving there. Re-evaluate beside the resident before ever
		# chasing back to their feet. Bound retries in a shifting crowd.
		var attempts:=int(_chart_resident.get("side",0))
		var retry:=route.is_empty() and (not ready or distance<4.5)
		if (attempts==0 and (not ready or tight)) or (attempts<4 and retry):
			_chart_resident.side = attempts+1
			var stand := _beside_resident(target,player)
			if not stand.is_empty():
				route = stand
				_sync_route_visual()
				return
		if ready and distance<=9.0 and (route.is_empty() or (not tight and not _chart_resident.has("side"))):
			_clear_route()
			_face_toward(target)
			return
	_route_chase_timer += delta
	if not route.is_empty():
		if _route_chase_timer < ROUTE_CHASE_REPLAN_INTERVAL: return
		_route_chase_timer = 0.0
		# Avoid searching for every small step across the entire village.
		if target.distance_to(route.back()) <= clampf(distance*0.14, 9.0, 28.0): return
	_route_chase_timer = 0.0
	if _route_chase_replans < 18:
		var path: Array = bridge.path_to(target)
		if not path.is_empty():
			route = path
			_route_chase_replans += 1
			_sync_route_visual()
			return
	_clear_route()
	ui.show_message("没能跟上，打开海图再看看吧。")

# Stop beside the bin. The icon and the player would share the same feet
# if a chart route ended at its centre. Verify the actual final waypoint.
func _chart_route(target: Vector2) -> Array:
	var at: Dictionary = bridge.query_at(target)
	if at.get("kind") == INTERACT_KIND_FRUIT_TREE and target.distance_to(at.pos) < .5:
		var tree := _approach_fixture(_format_query_target(at,target),target)
		if tree.has("approach"):
			var steps: Array = bridge.path_to(tree.approach)
			if not steps.is_empty() and _target_matches_prompt(tree,bridge.query_at(steps.back())):
				return steps
	if at.get("kind") == INTERACT_KIND_SHIPPING and target.distance_to(at.pos) < 0.5:
		var near_side := -11.5 if _finite_vec2(state.get("player"), target).x < target.x else 11.5
		for dx: float in [near_side, -near_side]:
			var side := target + Vector2(dx, 1.0)
			if not bridge.can_walk(side): continue
			var approach: Array = bridge.path_to(side)
			if not approach.is_empty() and bridge.query_at(approach.back()).get("kind") == at.kind:
				return approach
	return bridge.path_to(target)

func _night_command(action:String,payload:Dictionary)->void:
	if not ui.telescope_available or _fish_active or _framing or not _window_focused:return
	if action=="night_watch":
		if ui.is_modal_open() and ui.modal_kind()!="journal":return
		var from_book:bool=ui.modal_kind()=="journal"
		var book:Dictionary=bridge.night_watch()
		if not book.get("ok",false):return
		_end_journal()
		_clear_route()
		_clear_input_buffers()
		_hold_interact_armed=false
		ui.show_night_watch(book,from_book)
		return
	if ui.modal_kind()!="night_watch" or not is_instance_valid(ui._lookout):return
	match action:
		"night_begin":
			if not payload.get("page") is int:return
			ui._lookout.receive(bridge.begin_night_watch(payload.page))
		"night_look":
			for k:String in ["token","step","bearing"]:
				if not payload.get(k) is int:return
			var reply:Dictionary=bridge.watch_bearing(payload.token,payload.step,payload.bearing)
			if reply.get("code")=="seen":
				_refresh(false,true)
			ui._lookout.receive(reply)
		"night_end":
			bridge.close_interaction()
		"night_close":
			bridge.close_interaction()
			if payload.get("journal")==true:_show_journal()
			else:ui.close_modal()
		"night_walk":
			var fresh:Dictionary=bridge.night_watch()
			if fresh.get("outdoors")!=true or fresh.get("at_seat")==true:return
			bridge.close_interaction()
			_command("map_walk",{"pos":fresh.seat,"label":"堤上座位"})

func _command(action: String,payload: Dictionary) -> void:
	if _quitting: return
	if action == "viewfinder":
		_set_viewfinder(true)
		return
	if action == "progress_choice":
		_progress_choice(str(payload.get("choice","")), payload)
		return
	if action == "quit":
		request_exit()
		return
	if not _session_started or not _progress_kind.is_empty(): return
	var result: Dictionary = {}
	match action:
		"night_watch","night_begin","night_look","night_end","night_close","night_walk":
			_night_command(action,payload)
			return
		"cast_confirm":
			if not _window_focused or ui.modal_kind() != "cast_space" or not bridge.has_method("confirm_cast"): return
			if not payload.get("token") is int: return
			result = bridge.call("confirm_cast", payload.token)
			ui.close_modal()
		"cast_bin", "cast_bag":
			if not _window_focused or _fish_active: return
			if ui.modal_kind() != "cast_space" and not (action == "cast_bin" and ui.modal_kind() == "fishing_result"): return
			bridge.close_interaction()
			ui.close_modal()
			if action == "cast_bag":
				ui.open_bag()
				return
			for pin: Dictionary in state.get("places", []):
				if pin.get("key") == "shipping":
					_command("map_walk", {"pos": pin.pos, "label": "出货箱"})
					return
			ui.show_message("先走到室外，再打开海图找出货箱。")
			return
		"movie_pause":
			if ui.modal_kind()=="movie_show":_sync_projection()
			return
		"movie_show_close":
			if ui.modal_kind()!="movie_show":return
			ui.close_modal()
			_sync_projection()
			_refresh()
			return
		"movie_confirm":
			if not _window_focused or ui.modal_kind()!="movie_offer" or not bridge.has_method("confirm_movie"):return
			if not (payload.get("token") is int and payload.get("guest_id") is int):return
			result=bridge.call("confirm_movie",payload.token,payload.guest_id)
			bridge.close_interaction()
			ui.close_modal()
		"workshop_order":
			if not _window_focused or ui.modal_kind() != "workshop" or not bridge.has_method("confirm_workshop"): return
			if not (payload.get("token") is int and payload.get("quantity") is int): return
			result = bridge.call("confirm_workshop", payload.token, payload.quantity)
			ui.close_modal()
		"shipping_book":
			if not _window_focused or _fish_active or not ui.shipping_book_available: return
			if ui.is_modal_open() and ui.modal_kind() != "shipping": return
			result = bridge.call("shipping_book")
		"transfer_shipping":
			if not _window_focused or ui.modal_kind() != "shipping_book" or not ui.shipping_book_available: return
			if not (payload.get("token") is int and payload.get("slot") is int and payload.get("quantity") is int and payload.get("from_bin") is bool): return
			result = bridge.call("transfer_shipping", payload.token, payload.from_bin, payload.slot, payload.quantity)
			if not result.get("ok", false):
				bridge.close_interaction()
				ui.close_modal()
		"cast_space_close", "shipping_close", "shipping_book_close", "workshop_close", "movie_offer_close":
			if action != ui.modal_kind() + "_close": return
			bridge.close_interaction()
			ui.close_modal()
			_refresh()
			return
		"ship_amount":
			if not _window_focused or ui.modal_kind() != "shipping" or not bridge.has_method("confirm_shipping"): return
			if not (payload.get("token") is int and payload.get("quantity") is int): return
			result = bridge.call("confirm_shipping", payload.token, payload.quantity)
			ui.close_modal()
		"map_walk":
			ui.close_modal()
			if str(state.get("scene_key", "")) != "overworld":
				ui.show_message("请先走出室外再使用海图寻路。")
				return
			var raw_target: Variant = payload.get("pos")
			if not (raw_target is Vector2 and is_finite((raw_target as Vector2).x) and is_finite((raw_target as Vector2).y)):
				return
			var target: Vector2 = raw_target as Vector2
			var label_str: String = str(payload.get("label", "目的地"))
			var resident: Dictionary = {}
			if payload.has("resident"):
				resident = _chart_contact(_int_or(payload.resident,-1))
				target = _resolve_live_target_pos(resident)
				if resident.is_empty() or not target.is_finite():
					_clear_route()
					ui.show_message("对方已经离开了，打开海图再看看吧。")
					return
				label_str = resident.title
				var from := _finite_vec2(state.get("player"), Vector2.INF)
				if from.distance_to(target)<=9.0 and _target_matches_prompt(resident,_as_dict(state.get("prompt"))):
					_clear_route()
					_face_toward(target)
					return
			var next_route: Array = _chart_route(target) if resident.is_empty() else bridge.path_to(target)
			if next_route.is_empty():
				var cur_ppos: Vector2 = _finite_vec2(state.get("player"), Vector2.INF)
				if is_finite(cur_ppos.x) and cur_ppos.distance_to(target) <= 20.0:
					_clear_route()
					_face_toward(target)
					_play_sfx("ui_tick")
					ui.show_message("已在「" + label_str + "」附近。")
				else:
					ui.show_message("地图该位置暂时无法直接到达。")
				return
			if ui.has_method("dismiss_day_summary"):
				ui.call("dismiss_day_summary")
			_clear_route()
			route = next_route
			_chart_resident = resident
			_sync_route_visual()
			if world_view != null:
				world_view.spawn_burst(target, "ripple")
			_play_sfx("ui_tick")
			ui.show_route_message(label_str)
			return
		"skills":
			if bridge.has_method("skills_data") and ui.has_method("show_skills"):
				ui.call("show_skills", bridge.call("skills_data"))
			return
		"choose_profession":
			if not bridge.has_method("choose_profession"): return
			var is_ten: bool = payload.get("ten") is bool and payload.get("ten") == true
			var raw_prof: Variant = bridge.call("choose_profession", _int_or(payload.get("skill_id"), -1), is_ten, _int_or(payload.get("branch"), 0))
			result = _as_dict(raw_prof)
			var pmsg: String = str(result.get("message", ""))
			_refresh(true, not pmsg.is_empty())
			if _as_bool(result.get("ok", false)) and world_view != null:
				_play_sfx("levelup")
				_duck_music(-3.6, 0.95)
				_add_camera_trauma(0.28)
				var raw_ppos: Variant = state.get("player")
				if raw_ppos is Vector2 and is_finite((raw_ppos as Vector2).x) and is_finite((raw_ppos as Vector2).y):
					var ppos: Vector2 = raw_ppos as Vector2
					_spawn_fx_burst(ppos + Vector2(0, -8), "coin", true)
					_spawn_player_popup(ppos, "习得专精！", Color("ffe87c"), true, -20.0)
			if ui.has_method("show_skills"):
				var prof_data: Variant = result.get("data")
				if not prof_data is Dictionary and bridge.has_method("skills_data"):
					prof_data = bridge.call("skills_data")
				ui.call("show_skills", _as_dict(prof_data))
			if not pmsg.is_empty(): ui.show_message(pmsg)
			return
		"reset_skills":
			if not bridge.has_method("reset_skills"): return
			var raw_reset: Variant = bridge.call("reset_skills")
			result = _as_dict(raw_reset)
			var rmsg := str(result.get("message", ""))
			_refresh(true, not rmsg.is_empty())
			if ui.has_method("show_skills"):
				var reset_data: Variant = result.get("data")
				if not reset_data is Dictionary and bridge.has_method("skills_data"):
					reset_data = bridge.call("skills_data")
				ui.call("show_skills", _as_dict(reset_data))
			if not rmsg.is_empty(): ui.show_message(rmsg)
			return
		"hall_select", "hall_donate":
			if not _window_focused or ui.modal_kind() != "hall" or not bridge.has_method(action): return
			var revision: Variant = payload.get("revision")
			if not revision is int or revision <= 0: return
			if action == "hall_select":
				var item_id: Variant = payload.get("item_id")
				if not item_id is int or item_id < 0: return
				result = bridge.call("hall_select", item_id, revision, _next_note_seq())
			else:
				result = bridge.call("hall_donate", revision, _next_note_seq())
			_refresh()
			if _window_focused and ui.modal_kind() == "hall":
				var data: Variant = result.get("data", {})
				if (not data is Dictionary or data.is_empty()) and bridge.has_method("hall_data"):
					data = bridge.call("hall_data")
				_hall_page(data, str(result.get("message", "")))
			return
		"hall_close":
			if ui.modal_kind() != "hall": return
			bridge.close_interaction()
			ui.close_modal()
			_refresh()
			return
		"joja_join", "joja_repair":
			if not _window_focused or ui.modal_kind() != "joja" or not bridge.has_method(action): return
			var revision: Variant = payload.get("revision")
			if not revision is int or revision < 0: return
			var sequence := _next_note_seq()
			if action == "joja_join":
				result = bridge.call("joja_join", revision, sequence)
			else:
				var repair_id: Variant = payload.get("id")
				if not repair_id is int or repair_id < 0: return
				result = bridge.call("joja_repair", repair_id, revision, sequence)
			_refresh()
			if _window_focused and ui.modal_kind() == "joja":
				var offer: Variant = result.get("data", {})
				if (not offer is Dictionary or offer.is_empty()) and bridge.has_method("joja_data"):
					offer = bridge.call("joja_data")
				_joja_page(offer, str(result.get("message", "")))
				_note_feedback(result)
			return
		"joja_close":
			if ui.modal_kind() != "joja": return
			bridge.close_interaction()
			ui.close_modal()
			_refresh()
			return
		"museum_select":
			_museum_page(bridge.call("museum_data", _int_or(payload.get("item_id"), -1)), "")
			return
		"museum_inspect_explicit":
			if ui.modal_kind() != "museum" or not _window_focused: return
			var item := _int_or(payload.get("item_id"), -1)
			var preview: Dictionary = _as_dict(bridge.call("museum_data", item))
			_museum_page(preview, "")
			if ui.modal_kind() != "museum" or not _as_bool(preview.get("ok", false)) or not bridge.has_method("museum_inspect_explicit"): return
			var inspection: Dictionary = _as_dict(bridge.call("museum_inspect_explicit", item, _int_or(preview.get("revision"), -1), _next_note_seq()))
			if ui.modal_kind() == "museum" and _window_focused: _note_feedback(inspection)
			return
		"journal_read_explicit":
			if ui.modal_kind() != "journal" or not _window_focused or not bridge.has_method("journal_read_explicit"): return
			var content_key: Variant = payload.get("content_key")
			if not content_key is String or (content_key as String).is_empty(): return
			if _journal_epoch <= 0: _begin_journal()
			if _journal_epoch <= 0: return
			var epoch := _journal_epoch
			var reading: Dictionary = _as_dict(bridge.call("journal_read_explicit", content_key, epoch, _next_note_seq()))
			if _journal_epoch == epoch and ui.modal_kind() == "journal" and _window_focused: _note_feedback(reading)
			return
		"museum_donate":
			result = _as_dict(bridge.call("museum_donate", _int_or(payload.get("item_id"), -1), _int_or(payload.get("revision"), -1)))
			_refresh()
			var donate_ok: bool = _as_bool(result.get("ok", false))
			var new_books: Variant = result.get("new_books", [])
			if not donate_ok or not new_books is Array: new_books = []
			if donate_ok:
				var has_new_books: bool = not (new_books as Array).is_empty()
				_play_sfx("levelup" if has_new_books else "pickup")
				_duck_music(-3.4 if has_new_books else -2.0, 1.05 if has_new_books else 0.55)
				if has_new_books:
					_add_camera_trauma(0.24)
			_museum_page(result.get("data", {}), str(result.get("message", "")), false, new_books)
			_note_feedback(result)
			return
		"journal_read":
			var key: Variant = payload.get("content_key")
			if ui.modal_kind() != "museum" or not key is String or (key as String).is_empty(): return
			bridge.call("museum_close")
			ui.close_modal()
			_refresh()
			_show_journal(key as String)
			return
		"open_geode":
			result = _as_dict(bridge.call("open_geode"))
			_refresh()
			var geode_msg := str(result.get("message", ""))
			if _as_bool(result.get("ok", false)):
				_play_sfx("hit")
			elif not geode_msg.is_empty():
				_play_sfx("ui_tick", 0.78)
			_geode_page(result.get("data", {}), geode_msg)
			_note_feedback(result)
			return
		"smith_smelt":
			if not bridge.has_method("smelt_ore"): return
			_apply_smith_result(bridge.call("smelt_ore"), "hit")
			return
		"smith_upgrade_tool":
			if not bridge.has_method("upgrade_tool"): return
			_apply_smith_result(bridge.call("upgrade_tool", _int_or(payload.get("tool"), -1)), "levelup")
			return
		"smith_upgrade_weapon":
			if not bridge.has_method("upgrade_weapon"): return
			_apply_smith_result(bridge.call("upgrade_weapon"), "levelup")
			return
		"museum_close", "geode_close":
			if action == "museum_close": bridge.call("museum_close")
			else: bridge.close_interaction()
			ui.close_modal()
			_refresh()
			return
		"audio_settings":
			_show_audio_settings()
			return
		"audio_volume":
			_set_audio_volume(payload)
			return
		"audio_back":
			ui.show_pause()
			return
		"tide_bell":
			if ui.modal_kind() != "tide_notes" or _fish_active: return
			if not _tide_bell_armed and TideNotes.ready(state): return
			_tide_bell_armed = not _tide_bell_armed
			ui.set_tide_bell(_tide_bell_armed)
			_play_sfx("ui_tick")
			return
		"tide_notes":
			if ui.is_modal_open() or _fish_active: return
			var snap: Dictionary = bridge.snapshot()
			ui.show_tide_notes(snap, TideNotes.read(snap, bridge.journal_data(), bridge), _tide_bell_armed)
			return
		"tide_journal":
			if ui.modal_kind() == "tide_notes": _show_journal(str(payload.get("key", "")))
			return
		"journal":
			_show_journal()
			return
		"select_hotbar":
			result = bridge.select_hotbar(_int_or(payload.get("slot"), 0))
			if _as_bool(result.get("ok", false)):
				_play_sfx("ui_tick")
				_refresh(false)
				return
			_refresh(false, true)
			_apply_result(result, false)
			return
		"equip": result = bridge.equip_slot(_int_or(payload.get("slot"), 0))
		"eat":
			if not bridge.has_method("eat_slot"): return
			result = _as_dict(bridge.call("eat_slot", _int_or(payload.get("slot"), 0)))
			var emsg := str(result.get("message", ""))
			_refresh(true, not emsg.is_empty())
			if _as_bool(result.get("ok", false)) and world_view != null:
				var ep: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
				var gain := _int_or(result.get("stamina_gain"), 0)
				var bname := str(result.get("buff_name", ""))
				var bapplied := _as_bool(result.get("buff_applied", false))
				_play_sfx("levelup" if bapplied else "harvest")
				world_view.trigger_action_lunge(_float_or(state.get("facing"), PI * 0.5))
				_spawn_fx_burst(ep + Vector2(0, -8), "heart" if bapplied else "harvest")
				var healed := _int_or(result.get("hp_gain"), 0)
				var restored := PackedStringArray()
				if gain > 0: restored.append("力气 +%d" % gain)
				if healed > 0: restored.append("气血 +%d" % healed)
				if not restored.is_empty():
					_spawn_player_popup(ep, "  ".join(restored), Color("9ef08a"), false, -16.0)
				if bapplied and not bname.is_empty():
					_spawn_player_popup(ep, bname + "增益!", Color("ffe27a"), true, -24.0)
					_queue_celebration("触发饮食增益：" + bname, emsg)
			if not emsg.is_empty():
				ui.show_message(emsg, true)
				if not _as_bool(result.get("ok", false)):
					_play_sfx("ui_tick", 0.78)
			return
		"elevator":
			result = bridge.take_elevator(_int_or(payload.get("floor"), 0))
			if _as_bool(result.get("ok", false)):
				_play_sfx("door")
				ui.close_modal()
		"swap": result = bridge.swap_slot(_int_or(payload.get("slot"), 0))
		"sell": result = bridge.sell(_int_or(payload.get("kind"), 0))
		"gift":
			result = bridge.gift(_int_or(payload.get("npc"), -1))
			if _as_bool(result.get("ok", false)) and world_view != null:
				var gp: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
				world_view.spawn_burst(gp + Vector2(0, -10), "heart")
				world_view.spawn_popup(gp + Vector2(0, -18), "♥", Color("ff8aa8"), false)
				_play_sfx("pickup")
		"date", "propose":
			var npc := _int_or(payload.get("npc"), -1)
			result = bridge.date(npc) if action == "date" else bridge.propose(npc)
			# Refresh world first, then update the existing dialog without retalking.
			_refresh()
			if _as_bool(result.get("ok", false)) and world_view != null:
				var sp: Vector2 = _finite_vec2(state.get("player"), Vector2.ZERO)
				world_view.spawn_burst(sp + Vector2(0, -10), "heart")
				world_view.spawn_popup(sp + Vector2(0, -18), "♥", Color("ff8aa8"), true)
				_play_sfx("levelup" if action == "propose" else "fest")
				_duck_music(-3.8 if action == "propose" else -2.8, 1.15 if action == "propose" else 0.85)
			ui.update_dialog_social(result)
			# A moved NPC may invalidate further actions; keep unread dialogue visible.
			return
		"animal_lens":
			_open_animal_lens(ui.photo_subject())
			return
		"animal_album":
			if not _window_focused or _fish_active or _framing: return
			if ui.modal_kind()=="animals":
				_show_album(ui.photo_subject())
			elif not ui.is_modal_open():
				_show_album({}, {}, true)
			return
		"animal_return":
			if ui.modal_kind()=="animal_album": ui.return_to_herd(ui.photo_subject())
			return
		"animal_targets":
			result = bridge.nearby_animal_targets(_int_or(payload.get("offset"), -1), _int_or(payload.get("limit"), 0))
			ui.update_animal_targets(result)
			return
		"animal_select":
			result = bridge.animal_select(_int_or(payload.get("area"), -1), _int_or(payload.get("index"), -1), _int_or(payload.get("epoch"), -1))
			ui.update_animal_selection(result)
			return
		"animal_walk":
			if ui.modal_kind() != "animals": return
			var page: Dictionary = bridge.nearby_animal_targets(0,1)
			var target := _as_dict(_as_dict(page.get("farm")).get("next"))
			var at := _finite_vec2(target.get("actual_pos"),Vector2.INF)
			if not at.is_finite() or target.get("epoch") != payload.get("epoch") or target.get("index") != payload.get("index") or target.get("area_id") != payload.get("area") or target.get("actual_scene") != state.get("scene_key"):
				ui.update_animal_action({"ok":false,"message":"它换地方了，再看看身边的动物吧。"})
				return
			var path: Array = bridge.path_to(at)
			if path.is_empty():
				ui.update_animal_action({"ok":false,"message":"路被挡住了，换条路走走看。"})
				return
			# Navigation never queues an interaction. Even if the player arrives
			# after sunset, a different animal cannot inherit this choice.
			ui.close_modal()
			_clear_route()
			route = path
			_animal_destination = target.duplicate()
			_sync_route_visual()
			_play_sfx("ui_tick")
			ui.show_route_message(str(target.name))
			return
		"animal_action":
			result = bridge.animal_action(_int_or(payload.get("area"), -1), _int_or(payload.get("index"), -1), _int_or(payload.get("epoch"), -1), str(payload.get("action", "")))
			_refresh()
			if not _herd_reply(result) and result.get("ok")==true and result.get("action")!="inspect_incubation":
				_play_sfx("pickup")
			var fresh: Dictionary = bridge.nearby_animal_targets(ui.animal_offset(),ui.ANIMAL_PAGE_SIZE) if result.get("ok") == true else {}
			ui.update_animal_action(result,fresh)
			_note_feedback(result)
			return
		"let_out_animals", "bring_in_animals":
			result = bridge.let_out_animals() if action == "let_out_animals" else bridge.bring_in_animals()
			_herd_reply(result)
			_refresh()
			var fresh: Dictionary = bridge.nearby_animal_targets(0,ui.ANIMAL_PAGE_SIZE) if result.get("ok") == true else {}
			ui.update_animal_action(result,fresh)
			_note_feedback(result)
			return
		"sleep":
			var before_day := _int_or(state.get("day"), 0)
			result = bridge.sleep(_int_or(payload.get("kind"), 0))
			if _as_bool(result.get("ok", false)):
				_sleep_previews.clear()
				ui.close_modal()
				_refresh(true, true)
				if _int_or(state.get("day"), 0) > before_day:
					var cur_day := _int_or(state.get("day"), 0)
					var bin_report := _as_dict(state.get("last_bin_settlement"))
					var earned := 0
					var bin_items := 0
					var bin_entries: Array = []
					if _int_or(bin_report.get("settle_day"), -1) == cur_day:
						earned = maxi(0, _int_or(bin_report.get("total_earned"), 0))
						bin_items = maxi(0, _int_or(bin_report.get("total_items"), 0))
						bin_entries = _as_array(bin_report.get("entries"))
					var mature := 0
					var dry := 0
					for t: Variant in _as_array(state.get("farm")):
						if t is Dictionary:
							var tile: Dictionary = t as Dictionary
							if _int_or(tile.get("crop"), 0) > 0:
								var ready: Variant = tile.get("ready")
								if ready is bool and ready == true: mature += 1
								elif not _as_bool(tile.get("watered", false)): dry += 1
					var mready := 0
					for m: Variant in _as_array(state.get("machines")):
						if m is Dictionary and _as_bool((m as Dictionary).get("ready", false)): mready += 1
					var notes: Array[String] = []
					if mature > 0: notes.append("菜畦有 %d 株作物成熟，可以收获了" % mature)
					if dry > 0: notes.append("户外菜畦共有 %d 株等待浇水" % dry)
					if mready > 0: notes.append("加工机有 %d 件成品已酿造完成" % mready)
					if _as_bool(state.get("cart_today", false)): notes.append("货郎今日摆摊到访村口")
					var next_low_time := TideNotes.next_low(state)
					var is_spring := _as_bool(state.get("is_spring_tide", false)) and not next_low_time.begins_with("明日")
					var fc_arr := _as_array(state.get("tide_forecast"))
					if TideNotes.surge(state):
						notes.append("台风禁滩，今天留在岸上。")
						next_low_time = ""
						is_spring = false
					elif is_spring:
						notes.append("今日天文大潮，按 T 看潮笺，留意滩涂是否露出。")
					elif _as_bool(state.get("spring_tide_soon", false)):
						for fi: int in range(1, fc_arr.size()):
							if fc_arr[fi] is Dictionary and _as_bool((fc_arr[fi] as Dictionary).get("is_spring_tide", false)):
								var flabel := str((fc_arr[fi] as Dictionary).get("label", ""))
								if not flabel.is_empty():
									notes.append("潮汐预告：%s 将迎天文大潮" % flabel)
								break
					var autosaved := false
					if _morning_autosave_enabled and _session_started:
						var auto_res: Dictionary = bridge.save_game()
						if _as_bool(auto_res.get("ok", false)):
							autosaved = true
							_refresh(true)
							notes.append("已自动保存今日清晨进度")
						elif str(auto_res.get("kind", "")) == "overwrite":
							bridge.cancel_pending_save()
							notes.append("未自动覆盖既有记录（手动按 Esc → S 可确认保存）")
						else:
							notes.append("清晨自动存档未成功（请手动按 Esc → S 保存）")
					if ui.has_method("show_day_summary"):
						ui.call("show_day_summary", {
							"clock": str(state.get("clock", "")),
							"earned": earned,
							"bin_items": bin_items,
							"bin_entries": bin_entries,
							"money": _int_or(state.get("money"), 0),
							"weather": str(state.get("weather", "晴")),
							"tide": str(state.get("tide_phase", "")),
							"next_low_time": next_low_time,
							"is_spring_tide": is_spring,
							"ecology_percent": _int_or(state.get("ecology_percent"), 72),
							"ecology_grade": str(state.get("ecology_grade", "")),
							"autosaved": autosaved,
							"notes": notes
						})
					_play_sfx("levelup" if earned > 0 else "fest")
					_duck_music(-3.2 if earned > 0 else -2.4, 0.90)
					_reset_camera_choreography()
					_trigger_transition_curtain(TRANSITION_DAWN, 0.22, 0.48, TRANSITION_PRIORITY_DAWN)
					_pump_toast_queue()
				else:
					var smsg := str(result.get("message", ""))
					if not smsg.is_empty():
						ui.show_message(smsg)
					else:
						_pump_toast_queue()
					_play_sfx("ui_tick")
				_note_feedback(result)
				return
			else:
				# Keep the same preview data and let the sleep UI retain its focus.
				ui.show_sleep_error(_int_or(payload.get("kind"), 0), str(result.get("message", "")))
		"cook":
			if not _window_focused or ui.modal_kind()!="cook" or not payload.get("index") is int: return
			var recipe: int = payload.index
			result = bridge.cook(recipe)
			var cooked := _as_bool(result.get("ok",false))
			ui.show_recipes(bridge.recipe_list(),false,recipe if cooked else -1)
			if cooked: _play_sfx("pickup")
		"craft":
			result = bridge.craft(_int_or(payload.get("index"), 0))
			ui.show_recipes(bridge.craft_list(),true)
		"buy_seed":
			result = bridge.buy_seed()
			_refresh(true)
			_show_seed_cart()
			_apply_result(result, false)
			return
		"buy_fishing_supply":
			if not bridge.has_method("buy_fishing_supply"): return
			result = _as_dict(bridge.call("buy_fishing_supply", _int_or(payload.get("offer_id"), -1), _int_or(payload.get("revision"), -1)))
			_refresh()
			if ui.has_method("update_fishing_supply_result"): ui.call("update_fishing_supply_result", result)
			if bridge.has_method("fishing_supply_offers") and ui.has_method("update_fishing_supplies"):
				ui.call("update_fishing_supplies", bridge.call("fishing_supply_offers"))
			return
		"fishing_hold", "fishing_release":
			if not _fish_active or _fish_paused or not _window_focused: return
			if _int_or(payload.get("session_id"), 0) != _fish_session: return
			var axis := _int_or(payload.get("axis"), 0) if action == "fishing_hold" else 0
			if axis >= -1 and axis <= 1: _fish_axis = axis
			return
		"fishing_confirm", "fishing_cancel":
			if not _fish_active or _fish_paused or not _window_focused: return
			if _int_or(payload.get("session_id"), 0) != _fish_session: return
			_fish_clear_controls()
			result = _as_dict(bridge.call(action, _fish_session))
			_fish_publish(result)
			_refresh(false)
			return
		"quest":
			result = bridge.quest_action(_int_or(payload.get("index"), 0))
			var qlist: Array = bridge.quest_list()
			_update_quest_state(qlist)
			if _as_bool(result.get("ok", false)):
				var qmsg := str(result.get("message", ""))
				if qmsg.contains("完成") or qmsg.contains("报酬"):
					_play_sfx("levelup")
					_queue_celebration("委托完成！", qmsg)
				else:
					_play_sfx("ui_tick")
			ui.show_quests(qlist)
		"save":
			_request_save("stay")
			return
		"toggle_morning_autosave":
			var next_enabled := not _morning_autosave_enabled
			if set_morning_autosave(next_enabled, true):
				_play_sfx("ui_tick")
				ui.show_message("清晨自动存档已开启（醒来时安全保存）。" if _morning_autosave_enabled else "清晨自动存档已关闭。")
			else:
				_play_sfx("ui_tick", 0.72)
				ui.show_message("未能保存清晨自动存档设置，已保留原状态。")
			return
		"load":
			_end_journal()
			if ui.modal_kind() == "hall":
				bridge.close_interaction()
				ui.close_modal()
			result = bridge.load_game()
			if _as_bool(result.get("ok", false)):
				_reset_transient_session_state()
				if ui.has_method("clear_note_feedback"): ui.call("clear_note_feedback")
				_mine_story_seen = _int_or(_as_dict(bridge.snapshot()).get("mine_story_seen"), 0)
				ui.clear_battle_stories()
				_clear_route()
				_refresh_time = 0.0
				ui.close_modal()
				_apply_result(result, false)
				_fish_after_load(result)
				_refresh()
				return
		"new_game":
			_start_new_life(_int_or(payload.get("farm_layout"), 0))
			return
		"resume": pass
	_apply_result(result)

func _show_progress(kind: String, error: String = "") -> void:
	_clear_transition_curtain()
	_hold_interact_timer = 0.0
	_hold_interact_armed = false
	_dash_timer = 0.0
	_dash_ghost_accum = 0.0
	_hitstop_timer = 0.0
	_clear_input_buffers()
	_end_journal()
	if COUNTER_MODALS.has(ui.modal_kind()):
		bridge.close_interaction()
		ui.close_modal()
	_fish_suspend()
	_progress_kind = kind
	if is_instance_valid(ui._screening):_sync_projection()
	var save_state: Dictionary = bridge.snapshot()
	var layouts_raw: Variant = bridge.call("farm_layouts") if bridge.has_method("farm_layouts") else []
	var layouts: Array = _as_array(layouts_raw)
	ui.show_progress_guard(kind,{"has_save":_as_bool(save_state.get("has_save",false)),"can_continue":str(save_state.get("save_status","unavailable"))!="missing","can_confirm":_pending_save_token>0,"purpose":_save_intent,"error":error,"farm_layouts":layouts})

func request_exit() -> void:
	if _quitting: return
	if _framing: _set_viewfinder(false)
	if not _session_started:
		_quit_cleanly()
		return
	if not _progress_kind.is_empty(): return
	_save_intent = ""
	_show_progress("quit")

func _start_new_life(farm_layout: int = 0) -> void:
	_end_journal()
	bridge.close_interaction()
	if ui.has_method("clear_note_feedback"): ui.call("clear_note_feedback")
	_fish_clear_controls()
	_fish_session = 0
	_fish_active = false
	_fish_paused = false
	_fish_pause_owned = false
	var chosen_name := ""
	if bridge.has_method("new_game_with_layout"):
		var started: Dictionary = _as_dict(bridge.call("new_game_with_layout", 20261106, clampi(farm_layout, 0, 6)))
		chosen_name = str(started.get("farm_layout_name", ""))
	else:
		bridge.new_game(20261106)
	_session_started = true
	_reset_transient_session_state()
	_progress_kind = ""
	_save_intent = ""
	_pending_save_token = 0
	_mine_story_seen = 0
	ui.clear_battle_stories()
	ui.close_progress_guard()
	ui.close_modal()
	_clear_route()
	_refresh_time = 0.0
	_refresh(true, true)
	ui.mark_start()
	var prefix := "%s · " % chosen_name if not chosen_name.is_empty() else ""
	ui.show_message(prefix + "已开启新生活。保存时再决定是否替换旧档。")

func _request_save(intent: String) -> void:
	if not _session_started: return
	_save_intent = intent
	_complete_save(bridge.save_game())

func _complete_save(result: Dictionary) -> void:
	if str(result.get("kind","")) == "overwrite":
		_pending_save_token = _int_or(result.get("token"), 0)
		_show_progress("overwrite")
		return
	if not _as_bool(result.get("ok", false)):
		if str(result.get("code","")) == "save_confirmation_expired": _pending_save_token = 0
		if not _progress_kind.is_empty(): _show_progress(_progress_kind,str(result.get("message","没能保存，请重试。")))
		else: _apply_result(result)
		return
	var exit_after_save := _save_intent == "quit"
	_pending_save_token = 0
	_save_intent = ""
	_progress_kind = ""
	ui.close_progress_guard()
	if not exit_after_save: _fish_resume_if_unblocked()
	_apply_result(result)
	if exit_after_save: _quit_cleanly()

func _progress_choice(choice: String, payload: Dictionary = {}) -> void:
	if _quitting: return
	match _progress_kind:
		"startup":
			match choice:
				"continue":
					var result: Dictionary = bridge.load_game()
					if not _as_bool(result.get("ok", false)):
						_show_progress("startup",str(result.get("message","无法读取上次记录。")))
						return
					if ui.has_method("clear_note_feedback"): ui.call("clear_note_feedback")
					_session_started = true
					_reset_transient_session_state()
					_progress_kind = ""
					_mine_story_seen = _int_or(_as_dict(bridge.snapshot()).get("mine_story_seen"), 0)
					ui.close_progress_guard()
					ui.clear_battle_stories()
					_clear_route()
					_refresh_time = 0.0
					_apply_result(result, false)
					_fish_after_load(result)
					_refresh()
				"new_game": _start_new_life(_int_or(payload.get("farm_layout"), 0))
				"exit": _quit_cleanly()
		"quit":
			match choice:
				"save_exit": _request_save("quit")
				"discard_exit": _quit_cleanly()
				"cancel":
					bridge.cancel_pending_save()
					_save_intent = ""
					_progress_kind = ""
					ui.close_progress_guard()
					if is_instance_valid(ui._screening):_sync_projection()
					_fish_resume_if_unblocked()
		"overwrite":
			match choice:
				"confirm_overwrite": _complete_save(bridge.confirm_save(_pending_save_token))
				"cancel":
					bridge.cancel_pending_save()
					_pending_save_token = 0
					if _save_intent == "quit":
						_save_intent = ""
						_show_progress("quit")
					else:
						_save_intent = ""
						_progress_kind = ""
						ui.close_progress_guard()
						_fish_resume_if_unblocked()

func _capture_samples() -> void:
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree() or _quitting:
		return
	var directory := OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty(): directory = ProjectSettings.globalize_path("user://verification")
	DirAccess.make_dir_recursive_absolute(directory)
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or _quitting:
		return
	get_viewport().get_texture().get_image().save_png(directory.path_join("main-street.png"))
	ui.open_bag()
	await get_tree().process_frame
	if not is_inside_tree() or _quitting:
		return
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or _quitting:
		return
	get_viewport().get_texture().get_image().save_png(directory.path_join("backpack.png"))
	print("MOC_CAPTURE_OK ",directory)
	_quit_cleanly()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		request_exit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if not _window_focused:
			return
		_window_focused = false
		if _framing: _set_viewfinder(false)
		_hold_interact_timer = 0.0
		_hold_interact_armed = false
		_clear_input_buffers()
		_clear_transition_curtain()
		_reset_camera_choreography(_as_bool(state.get("sitting",false)))
		_dash_timer = 0.0
		_dash_ghost_accum = 0.0
		_end_journal()
		if ui != null and ui.has_method("close_note_feedback"): ui.call("close_note_feedback")
		if ui != null and COUNTER_MODALS.has(ui.modal_kind()):
			bridge.close_interaction()
			ui.close_modal()
		_fish_suspend()
		_clear_route()
		# A key-up can be delivered to another window after Cmd-Tab. Clear the
		# mapped actions now so returning to the game cannot keep walking.
		for action: String in MOVE_ACTIONS:
			if InputMap.has_action(action):
				Input.action_release(action)
		if bridge != null and not _fish_active:
			bridge.move(Vector2.ZERO,0.01)
			if ui != null and camera != null:
				_refresh(false)
		_sync_projection()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if _window_focused:
			return
		_window_focused = true
		_sync_projection()
		_fish_resume_if_unblocked()

func _quit_cleanly() -> void:
	if _quitting:
		return
	_quitting = true
	_clear_transition_curtain()
	_suppress_next_transition = true
	_reset_camera_choreography()
	_clear_input_buffers()
	_clear_atmosphere_effects()
	_end_journal()
	if ui != null and ui.has_method("clear_note_feedback"): ui.call("clear_note_feedback")
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	_shutdown_audio()
	# A long first-frame delta can exhaust a new SceneTreeTimer immediately.
	# Drain against monotonic wall time so the audio mixer gets a real interval.
	var audio_drain_deadline := Time.get_ticks_usec() + 500_000
	while is_inside_tree() and Time.get_ticks_usec() < audio_drain_deadline:
		await get_tree().process_frame
	if is_inside_tree():
		get_tree().quit()
