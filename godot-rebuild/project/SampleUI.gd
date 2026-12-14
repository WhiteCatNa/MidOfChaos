extends CanvasLayer
class_name SampleUI
## Godot presentation only. All game state and transactions belong to C++ Core.
## Main calls handle_key(event) before issuing world commands.

signal command(action: String, payload: Dictionary)

const CatchLabel = preload("res://CatchLabel.gd")
const IslandUI = preload("res://IslandUI.gd")
var _island := IslandUI.new()
var _camera_button: Button
var _photo_guide: PanelContainer
var _guide_age := 0.0
const TideNotes = preload("res://TideNotes.gd")
const OrchardPick = preload("res://OrchardPick.gd")
const TidePostcard = preload("res://TidePostcard.gd")
const DESIGN := Vector2(1280, 720)
const CoastalMapSource = preload("res://CoastalMapView.gd")
const INK := Color("472d29")
const MUTED := Color("835637")
const PAPER := Color("f6d79b")
const PAPER_LIGHT := Color("ffedbf")
const PAPER_DARK := Color("eabd7e")
const ACCENT := Color("a65329")
const SELECTED_FILL := Color("ffd08a")
const WOOD := Color("a96432")
const GOLD := Color("e6a438")
const RUST := Color("bd492a")
const ORCHARD_LANDMARK_NAMES: Dictionary = {
	"home": "外婆小屋",
	"coop": "鸡舍",
	"barn": "牲口棚",
	"pond": "鱼塘",
	"shop": "渔具铺",
	"saloon": "阿珍餐厅",
	"hall": "公所",
	"smith": "铁匠铺",
	"museum": "标本屋",
	"dock": "码头"
}

var _root: Control
var _hud: Control
const NORMAL_SHADE:=Color(0.048, 0.102, 0.167, 0.66)
var _shade: ColorRect
var _modal_layer: Control
var _notice: PanelContainer
var _notice_text: Label
var _note_feedback_button: Button
var _note_feedback_close: Button
var _note_feedback_shade: ColorRect
var _note_feedback_panel: Control
var _note_feedback_scroll: ScrollContainer
var _note_feedback_rows: VBoxContainer
var _note_feedback_previous_focus: Control
var _note_feedback_origin_modal := ""
var _joja_data: Dictionary = {}
var _joja_pending := false
var _joja_info: Label
var _joja_result: Label
var _joja_action: Button
var _joja_close: Button
var _joja_scroll: ScrollContainer
var _hall_data: Dictionary = {}
var _hall_pending := false
var _hall_scroll: ScrollContainer
var _hall_rows: VBoxContainer
var _hall_status_scroll: ScrollContainer
var _hall_status: Label
var _hall_reason: Label
var _hall_donate: Button
var _hall_close: Button
var _hall_select_buttons: Array[Button] = []
var _hall_restore_key := ""
var _font: Font
var _body_font: Font
var _icons: Callable
var _theme: Theme
var _state: Dictionary = {}
var _modal := ""
var _selected := 0
var _bag_cells: Array[Button] = []
var _bag_count: Label
var _detail: VBoxContainer
var _bag_detail_widgets: Dictionary = {}
var _swap_button: Button
var _date: Label
var _weather: Label
var _tide_actions: Array[Button] = []
var _tide_shortcut: Label
var _tide_bell: Button
var _tide_bell_hint: Label
var _tide_sign: PanelContainer
var _tide: Label
var _tide_bar: ProgressBar
var _tide_meta: Label
var _tide_bar_style := -1
var _tide_meta_sig := ""
var _tide_meta_col := Color(-1.0, -1.0, -1.0, -1.0)
var _money: Label
var _energy: Label
var _energy_bar: ProgressBar
var _scene_pill: PanelContainer
var _scene_name: Label
var _buff_pill: PanelContainer
var _buff_label: Label
var _status_chips_row: HBoxContainer
var _status_chip_panels: Array[PanelContainer] = []
var _status_chip_labels: Array[Label] = []
var _status_chips_sig := ""
var _first_steps: Control
var _prompt: PanelContainer
var _prompt_text: Label
var _shipping_hint: Label
var _precast_panel: PanelContainer
var _precast_title: Label
var _precast_effect: Label
var _precast_signature := ""
var _hotbar: Array[Button] = []
var _hotbar_names: Label
var _south_hud := preload("res://SouthHud.gd").new()
var _dialog: Dictionary = {}
var _dialog_line := 0
var _dialog_text: Label
var _dialog_text_scroll: ScrollContainer
var _dialog_page_label: Label
var _dialog_hearts_label: Label
var _dialog_hearts_card: PanelContainer
var _dialog_next: Button
var _dialog_gift: Button
var _dialog_trade: Button
var _dialog_social_panel: PanelContainer
var _dialog_social_content: Control
var _dialog_social_hint: Label
var _dialog_social_status: Label
var _dialog_social_materials: Label
var _dialog_social_scroll: ScrollContainer
var _dialog_social_message: Label
var _dialog_social_date: Button
var _dialog_social_propose: Button
var _message_age := 99.0
var _route_message := false
var _message_duration := 5.0
var _notice_compact := false
var _notice_modal_mode := false
var _inventory_signature := ""
var _last_inv_ref: Array = []
var _last_inv_hotbar := -1
var _last_inv_day := -1
var _save_button: Button
var _load_button: Button
var _trade_summary: Label
var _trade_gold_label: Label
var _trade_scroll: ScrollContainer
var _trade_scroll_hint: Label
var _trade_result: Dictionary = {}
var _trade_context_kind := -1
var _trade_fish_button: Button
var _trade_goods_button: Button
var _trade_back_button: Button
var _bag_sell_fish: Button
var _bag_sell_goods: Button
const CabinetAlbum = preload("res://CabinetAlbum.gd")
const CabinetStories = preload("res://CabinetStories.gd")
var _museum_album: CabinetAlbum
var _museum_toggle: Button
var _museum_jump: Button
var _museum_picture: TextureRect
var _museum_plate: Panel
var _museum_number: Label
var _museum_list: ItemList
var _museum_details_scroll: ScrollContainer
var _museum_details: Label
var _museum_status_scroll: ScrollContainer
var _museum_status: Label
var _museum_counts: Label
var _museum_progress_bar: ProgressBar
var _museum_rewards: Label
var _museum_donate: Button
var _museum_close: Button
var _museum_read: Button
var _museum_new_book_key := ""
var _museum_controls: Array[Control] = []
var _museum_data: Dictionary = {}
var _museum_selected_id := -1
var _museum_pending := false
var _geode_info: Label
var _geode_gold_pill: Label
var _geode_result_card: PanelContainer
var _geode_result_scroll: ScrollContainer
var _geode_result: Label
var _geode_smith_card: PanelContainer
var _geode_smith_rows: VBoxContainer
var _geode_smith_hint: Label
var _geode_smith_buttons: Array[Button] = []
var _geode_open: Button
var _geode_close: Button
var _geode_controls: Array[Control] = []
var _geode_data: Dictionary = {}
var _geode_pending := false
var _farm_panel: PanelContainer
var _farm_panel_dirty := true
var _farm_name: Label
var _farm_growth: Label
var _farm_progress: ProgressBar
var _farm_hint: Label
var _fish_session: int = -1
var _fish_keys: Dictionary = {}
var _fish_pointer_axis := 0
var _fish_focus_keys: Dictionary = {}
var _fish_axis := 0
var _fish_controls: Array[Control] = []
var _fish_state: Dictionary = {}
var _fish_detail_sig := ""
var _fish_track: Control
var _fish_zone: ColorRect
var _fish_marker: ColorRect
var _fish_marker_outline: ColorRect
var _fish_progress: ProgressBar
var _fish_detail: Label
var _fish_threshold_mark: ColorRect
var _fish_status_bg: PanelContainer
var _fish_status_tone := -1
var _fish_status: Label
var _fish_up: Button
var _fish_down: Button
var _fish_confirm: Button
var _fish_cancel: Button
var _fish_error_scroll: ScrollContainer
var _fish_error_text: Label
var _fish_result_scroll: ScrollContainer
var _fish_result_text: Label
var _husbandry_panel: PanelContainer
var _herd_portrait: Control
var _livestock: Callable
var _husbandry_lines: Array[Label] = []
var _pasture_entry: Button
const PastureBook = preload("res://PastureBook.gd")
var _pasture_book: PastureBook
const PastureAlbum = preload("res://PastureAlbum.gd")
var _animal_album: PastureAlbum
const NightLookout=preload("res://NightLookout.gd")
var _lookout: NightLookout
var _book_night: Button
var night_still:=false
var telescope_available:=false
var _animal_photo: Button
var _animal_browse: Button
var _animal_autopick := false
var _animal_next_stop: Button
var _animal_back: Button
var _animal_rows: VBoxContainer
var _animal_message: Label
var _animal_count_label: Label
var _animal_page_label: Label
var _animal_scroll: ScrollContainer
var _animal_controls: Array[Control] = []
var _animal_page: Dictionary = {}
var _animal_selected: Dictionary = {}
var _animal_pending: Dictionary = {}
var _animal_care: Button
var _animal_pet: Button
var _animal_prev: Button
var _animal_next: Button
var _animal_release: Button
var _animal_recall: Button
var _animal_last_action := ""
const ANIMAL_PAGE_SIZE := 6
var _seed_buy_button: Button
var _seed_gold_pill: Label
var _seed_price_label: Label
var _seed_price: int = 24
var _seed_varieties_scroll: ScrollContainer
var _seed_content: Control
var _supply_content: Control
var _seed_tab: Button
var _supply_tab: Button
var _supply_tab_active := false
var _supply_data: Dictionary = {}
var _supply_rows: VBoxContainer
var _supply_buttons: Dictionary = {}
var _supply_labels: Dictionary = {}
var _supply_icons: Dictionary = {}
var _supply_result_message := ""
var _supply_reasons: Array[String] = []
var _supply_message: Label
var _supply_message_scroll: ScrollContainer
var _book: Dictionary = {}
var _book_tab: int = 0
var _book_page: int = 0
var _book_frame: Control
var _book_tabs: Array[Button] = []
var _book_body: Control
var _book_selected_key := ""
var _book_list_scroll: ScrollContainer
var _book_read_scroll: ScrollContainer
var _book_tab_scroll: ScrollContainer
var _portraits: Callable
var _box_cache: Dictionary = {}
var _hud_pill_style_cache: StyleBoxFlat = null
var _world_scan_summary: Dictionary = {}
var _world_scan_valid := false
var _world_scan_scene := ""
var _world_scan_day := -1
var _world_scan_minute_bucket := -1
var _world_scan_ship_cnt := -1
var _world_scan_cart := false
var _world_scan_farm_ref: Variant = null
var _world_scan_machines_ref: Variant = null
var _world_scan_hus_ref: Variant = null
var _world_scan_plots_ref: Variant = null
var _world_scan_trees_ref: Variant = null
var _world_scan_rewards_ref: Variant = null
var _world_scan_msec := -1
var _world_scan_player_bx := -9999
var _world_scan_player_by := -9999
var _world_scan_trees_sig := -1
var _battle_panel: PanelContainer
var _battle_title: Label
var _battle_text: Label
var _battle_queue: Array[Dictionary] = []
var _battle_age := 99.0
var _elevator_buttons: Array[Button] = []
var _elevator_floors: Array[int] = []
var _elevator_index := 0
var _sleep_buttons: Array[Button] = []
var _sleep_cards: Array[PanelContainer] = []
var _sleep_scrolls: Array[ScrollContainer] = []
var _sleep_error_labels: Array[Label] = []
var _sleep_cancel_button: Button
var _sleep_active := -1
var _progress_guard_layer: Control
var _progress_guard_kind := ""
var _progress_guard_data: Dictionary = {}
var _progress_guard_previous_focus: Control
var _progress_guard_buttons: Array[Button] = []
var _progress_guard_error_scroll: ScrollContainer
var _progress_choice_pending := false
var _pause_buttons: Array[Button] = []
var _pause_snap_label: Label
var _pause_return_audio_focus := false
var _autosave_button: Button
var _morning_autosave_enabled := false
var _recipe_scroll: ScrollContainer
var _recipe_controls: Array[Control] = []
var _machine_plan_scroll: ScrollContainer
var _quests_scroll: ScrollContainer
var _quests_controls: Array[Control] = []
var _restart_controls: Array[Control] = []
var _audio_sliders: Array[HSlider] = []
var _audio_value_labels: Array[Label] = []
var _audio_back_button: Button
var _audio_error_scroll: ScrollContainer
var _audio_error_label: Label
var _audio_error_heading: Label
var _audio_error_card: PanelContainer
var _farm_progress_mine_style: int = -1
var _energy_bar_low_style: int = -1
var _farm_layout_choice: int = 0
var _farm_layouts_cache: Array = []
var _startup_layout_name: Label
var _startup_layout_desc: Label
var _restart_layout_name: Label
var _restart_layout_desc: Label
var _skills_badge: Button
var _skills_data: Dictionary = {}
var _skills_controls: Array[Control] = []
var _map_view: CoastalMapSource
var _map_legend: Label
var _modal_caption: Label
var _modal_caption_width := 0.0
var shipping_quantity_available := false
var shipping_book_available := false
const KitchenBook := preload("res://KitchenBook.gd")
var _kitchen: KitchenBook
const ShippingBook := preload("res://ShippingBook.gd")
var _shipping_book: ShippingBook
var _shipping_slip := {}
var _shipping_quantity := 1
var _shipping_controls: Array[Button] = []
var _cast_controls: Array[Button] = []
var _workshop_controls: Array[Button] = []
var _cinema_visit:RefCounted
var _screening:Control
var _shipping_amount: Label
var _shipping_keep: Label
var _shipping_income: Label
var _objective_panel: PanelContainer
var _objective_lines: Array[Label] = []
var _objective_enabled := true
var _objective_toggle: Button
var _objective_quests: Array = []
var _objective_sig := ""
var _celebration_panel: PanelContainer
var _celebration_title: Label
var _celebration_detail: Label
var _celebration_age := 99.0
var _money_pulse_age := 99.0
var _money_pulsing := false
var _money_pulse_gold := false
var _fish_zone_tint := -1
var _fish_progress_gold := -1
var _fish_bin_button: Button
var _fish_water: Control
var _fish_score: Label
var _fish_help: Label
var _day_summary_panel: PanelContainer
var _day_summary_title: Label
var _day_summary_meta_label: Label
var _day_summary_callout: PanelContainer
var _day_summary_callout_label: Label
var _day_summary_scroll: ScrollContainer
var _day_summary_body: Label
var _day_summary_age := 99.0
var _day_summary_duration := 8.5
var _art_polish_checked := false
var _art_polish_script: GDScript = null
var _art_polish_tex_cache: Dictionary = {}
var _flat_box_cache: Dictionary = {}
var _dock_style_cache: StyleBoxFlat = null
var _precast_style_cache: StyleBoxFlat = null
var _modal_notice_style_cache: StyleBoxFlat = null
var _quality_pill_styles: Dictionary = {}
var _title_dawn_grad_cache: GradientTexture2D = null
var _title_veil_grad_cache: GradientTexture2D = null
var _season_crest: TextureRect = null
var _weather_crest: TextureRect = null
var _last_season_crest_key := ""
var _last_weather_crest_key := ""
var _controls_pill: PanelContainer = null
var _tide_accent_stripe: ColorRect = null
var _tide_bar_sheen: ColorRect = null
var _tide_walkable_tick: ColorRect = null
var _money_delta_label: Label = null
var _last_money: int = 0
var _money_initialized: bool = false
var _money_delta_amount: int = 0
var _money_delta_age: float = 99.0
var _last_hud_scene: String = ""
const MONEY_DELTA_DURATION := 1.45
const TRADE_RESULT_FIELDS: Array = [
	["sold_count", "售出", "件"],
	["not_bought_count", "不收", "件"],
	["not_fresh_count", "超收购时限", "件"],
	["gained", "到账", "金"]
]
const DIALOG_SOCIAL_KEYS: Array[String] = [
	"can_marry", "hearts", "relationship_state",
	"tide_flower_count", "keepsake_count", "wedding_days_left"
]
var _stamina_lerp_overlay: ColorRect = null
var _hp_lerp_overlay: ColorRect = null
var _hud_anim_time := 0.0
var _display_stamina := -1.0
var _target_stamina := 100.0
var _display_hp := -1.0
var _target_hp := 100.0
var _target_hp_max := 100.0
var _mine_hp_active := false
var _modal_fade_age := 99.0
var _guard_fade_age := 99.0
const MODAL_FADE_DURATION := 0.12
const SEPIA_SHADOW := Color(0.20, 0.11, 0.05, 0.34)
const NAUTICAL_SLATE := Color("3b6a82")
const RETRY_CONTROLS_TEXT := "WASD / 左键移动   E / 右键互动   滚轮换格\nShift 冲刺    F 进食    Tab 竹筐    P 技能"
const HUD_SCENE_X := 292.0
const AUDIO_CHANNELS := ["master", "music", "ambience", "sfx"]
const DEFAULT_FARM_LAYOUTS: Array = [
	{"id":0,"name":"标准农场","allows_sprinkler":true,"desc":"地势平展，耕作均衡，适合稳妥经营菜畦与潮灌。"},
	{"id":1,"name":"河边农场","allows_sprinkler":true,"desc":"紧临溪流，水汽润泽，适合垂钓与滨水日常。"},
	{"id":2,"name":"森林农场","allows_sprinkler":true,"desc":"林木丰茂，周边草木繁盛，适合采拾与林间漫步。"},
	{"id":3,"name":"山顶农场","allows_sprinkler":true,"desc":"近山多石，矿脉清朗，适合采矿与锻造路线。"},
	{"id":4,"name":"荒野农场","allows_sprinkler":true,"desc":"风物野趣，适合喜欢探索与挑战的村居生活。"},
	{"id":5,"name":"四角农场","allows_sprinkler":true,"desc":"四隅分明，布局规整，便于分区规划农作与机具。"},
	{"id":6,"name":"海滩农场","allows_sprinkler":false,"desc":"细沙海滩，亲近潮汐；注意海滩畦不能使用潮灌器。"}
]

func _as_bool(v: Variant) -> bool:
	return v is bool and v == true

func _as_int(v: Variant, fallback: int = 0) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return fallback

func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if (v is float or v is int) and is_finite(float(v)):
		return float(v)
	return fallback

func _as_array(v: Variant) -> Array:
	return v as Array if v is Array else []

func _as_dict(v: Variant) -> Dictionary:
	return v as Dictionary if v is Dictionary else {}

func _exit_tree() -> void:
	_island.clear()
	_box_cache.clear()
	_flat_box_cache.clear()
	_quality_pill_styles.clear()
	_art_polish_tex_cache.clear()
	_hud_pill_style_cache = null
	_dock_style_cache = null
	_precast_style_cache = null
	_modal_notice_style_cache = null
	_title_dawn_grad_cache = null
	_title_veil_grad_cache = null
	_art_polish_script = null
	_art_polish_checked = false
	_last_inv_ref = []
	_world_scan_farm_ref = null
	_world_scan_machines_ref = null
	_world_scan_hus_ref = null
	_world_scan_plots_ref = null
	_world_scan_trees_ref = null
	_world_scan_rewards_ref = null
	_note_feedback_previous_focus = null
	_progress_guard_previous_focus = null
	_machine_plan_scroll = null
	_dialog_social_content = null
	_dialog_social_hint = null
	_theme = null
	_font = null

func _polish_tex(key: String, target_h: int = 0) -> Texture2D:
	if key.is_empty():
		return null
	var cache_key := "%s:%d" % [key, target_h]
	if _art_polish_tex_cache.has(cache_key):
		var cached: Variant = _art_polish_tex_cache[cache_key]
		return cached as Texture2D if cached is Texture2D else null
	if not _art_polish_checked:
		_art_polish_checked = true
		if ResourceLoader.exists("res://ArtPolish.gd"):
			var loaded: Resource = load("res://ArtPolish.gd")
			if loaded is GDScript:
				var gs := loaded as GDScript
				for m: Variant in gs.get_script_method_list():
					if m is Dictionary and str((m as Dictionary).get("name", "")) == "get_tex":
						_art_polish_script = gs
						break
	var tex: Texture2D = null
	if _art_polish_script != null:
		var raw: Variant = _art_polish_script.call("get_tex", key, target_h)
		if raw is Texture2D:
			tex = raw as Texture2D
	_art_polish_tex_cache[cache_key] = tex
	return tex

func _season_crest_key(state: Dictionary) -> String:
	if state.has("season"):
		var s: int = clampi(_as_int(state.get("season"), 0), 0, 3)
		return "ui_crest_spring" if s == 0 else "ui_crest_summer" if s == 1 else "ui_crest_autumn" if s == 2 else "ui_crest_winter"
	var clock_str := str(state.get("clock", ""))
	if clock_str.is_empty():
		return ""
	if clock_str.contains("夏"):
		return "ui_crest_summer"
	if clock_str.contains("秋"):
		return "ui_crest_autumn"
	if clock_str.contains("冬"):
		return "ui_crest_winter"
	if clock_str.contains("春"):
		return "ui_crest_spring"
	return ""

func _weather_crest_key(weather_str: String) -> String:
	if weather_str.is_empty():
		return ""
	if weather_str.contains("台风"):
		return "ui_weather_typhoon"
	if weather_str.contains("风") or weather_str.contains("雷") or weather_str.contains("暴"):
		return "ui_weather_storm"
	if weather_str.contains("雨"):
		return "ui_weather_rain"
	return "ui_weather_clear"

func build_ui(font: Font, icon_provider: Callable) -> void:
	_font = font
	_icons = icon_provider
	_modal = ""
	_progress_guard_kind = ""
	_message_age = 99.0
	_notice_modal_mode = false
	_battle_age = 99.0
	_celebration_age = 99.0
	_day_summary_age = 99.0
	_money_pulse_age = 99.0
	_money_pulsing = false
	_money_pulse_gold = false
	_last_money = 0
	_money_initialized = false
	_money_delta_amount = 0
	_money_delta_age = 99.0
	_last_hud_scene = ""
	_hud_anim_time = 0.0
	_display_stamina = -1.0
	_target_stamina = 100.0
	_display_hp = -1.0
	_target_hp = 100.0
	_target_hp_max = 100.0
	_mine_hp_active = false
	_modal_fade_age = 99.0
	_guard_fade_age = 99.0
	_last_season_crest_key = ""
	_last_weather_crest_key = ""
	_season_crest = null
	_weather_crest = null
	_controls_pill = null
	_tide_accent_stripe = null
	_tide_bar_sheen = null
	_tide_walkable_tick = null
	_money_delta_label = null
	_stamina_lerp_overlay = null
	_hp_lerp_overlay = null
	_day_summary_callout = null
	_day_summary_callout_label = null
	_inventory_signature = ""
	_last_inv_ref = []
	_last_inv_hotbar = -1
	_last_inv_day = -1
	_status_chips_sig = ""
	_precast_signature = ""
	_tide_meta_sig = ""
	_tide_meta_col = Color(-1.0, -1.0, -1.0, -1.0)
	_fish_detail_sig = ""
	_world_scan_valid = false
	_world_scan_summary = {}
	_world_scan_player_bx = -9999
	_world_scan_player_by = -9999
	_world_scan_trees_sig = -1
	_farm_panel_dirty = true
	_hotbar.clear()
	_status_chip_panels.clear()
	_status_chip_labels.clear()
	if is_instance_valid(_root):
		_root.queue_free()
	_theme = _make_theme()
	_root = Control.new()
	_root.name = "CoastalInterface"
	_root.size = DESIGN
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _theme
	if is_instance_valid(_photo_guide): _photo_guide.queue_free()
	_photo_guide = PanelContainer.new()
	_photo_guide.name = "PhotoHelp"
	_photo_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_guide.add_theme_stylebox_override("panel",_island.frame("message",16,10))
	_photo_guide.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_photo_guide.theme = _theme
	_photo_guide.visible = false
	var hints := _label("留影    回车 / 左键拍照      V / Esc 返回",12,IslandUI.CREAM)
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_photo_guide.add_child(hints)
	add_child(_photo_guide)
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	_hud = Control.new()
	_hud.size = DESIGN
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud)
	_build_hud()
	_shade = ColorRect.new()
	_shade.color = NORMAL_SHADE
	_shade.size = DESIGN
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.visible = false
	_root.add_child(_shade)
	_modal_layer = Control.new()
	_modal_layer.size = DESIGN
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_modal_layer)
	_notice = _paper(Vector2(330, 158), Vector2(620, 48), PAPER_LIGHT)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_notice)
	# A fixed-height inner control prevents wrapped text from expanding the
	# PanelContainer and obscuring the playfield after a long notification.
	var notice_content := Control.new()
	notice_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_content.custom_minimum_size.y = 32
	_notice.add_child(notice_content)
	_notice_text = _label("", 16, INK)
	_notice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice_text.clip_text = true
	_notice_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice_content.add_child(_notice_text)
	_notice_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notice.visible = false
	_build_note_feedback()
	# This independent layer never destroys an underlying bag, dialogue, or book.
	_progress_guard_layer = Control.new()
	_progress_guard_layer.name = "ProgressGuard"
	_progress_guard_layer.size = DESIGN
	_progress_guard_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_guard_layer.visible = false
	_root.add_child(_progress_guard_layer)
	_battle_panel = _paper(Vector2(24,320),Vector2(300,160),PAPER_LIGHT)
	_battle_panel.custom_minimum_size = Vector2(300, 0)
	_battle_panel.add_theme_stylebox_override("panel", _island.frame("message",12,12))
	_hud.add_child(_battle_panel)
	var battle_rows := VBoxContainer.new()
	battle_rows.custom_minimum_size = Vector2(276, 0)
	battle_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_rows.add_theme_constant_override("separation",6)
	_battle_panel.add_child(battle_rows)
	_battle_title = _label("",18,IslandUI.HONEY)
	_battle_title.custom_minimum_size = Vector2(276, 0)
	_battle_title.clip_text = true
	_battle_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	battle_rows.add_child(_battle_title)
	_battle_text = _label("",16,IslandUI.CREAM)
	_battle_text.custom_minimum_size = Vector2(276, 0)
	_battle_text.size = Vector2(276, 0)
	_battle_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_rows.add_child(_battle_text)
	var battle_hint := _label("J  在手账中重读", 12, IslandUI.SKY)
	battle_rows.add_child(battle_hint)
	_battle_panel.visible = false
	_battle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not get_viewport().size_changed.is_connected(_resize):
		get_viewport().size_changed.connect(_resize)
	_resize()
	set_process(true)

func _build_note_feedback() -> void:
	_note_feedback_button = _button("近期纸条记录  F8", _toggle_note_feedback)
	_note_feedback_button.add_theme_font_size_override("font_size", 16)
	_note_feedback_button.clip_text = true
	_note_feedback_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_note_feedback_button.focus_mode = Control.FOCUS_NONE
	_place(_note_feedback_button, _root, Vector2(1010, 650), Vector2(246, 44))
	_note_feedback_button.visible = false
	_note_feedback_shade = ColorRect.new()
	_note_feedback_shade.name = "NoteFeedbackShade"
	_note_feedback_shade.color = Color(0.048, 0.102, 0.167, 0.5)
	_note_feedback_shade.size = DESIGN
	_note_feedback_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_note_feedback_shade.visible = false
	_root.add_child(_note_feedback_shade)
	var panel := _paper(Vector2(684, 184), Vector2(572, 470), PAPER_LIGHT)
	_root.add_child(panel)
	_note_feedback_panel = panel
	panel.name = "RecentNoteFeedback"
	var content := Control.new()
	content.custom_minimum_size = Vector2(548, 454)
	panel.add_child(content)
	_place(_label("近期纸条记录", 24, INK), content, Vector2(16, 10), Vector2(400, 36))
	_note_feedback_close = _button("关闭", _close_note_feedback)
	_place(_note_feedback_close, content, Vector2(440, 4), Vector2(92, 48))
	_note_feedback_scroll = ScrollContainer.new()
	_note_feedback_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_note_feedback_scroll.focus_mode = Control.FOCUS_ALL
	_place(_note_feedback_scroll, content, Vector2(16, 58), Vector2(516, 374))
	_note_feedback_rows = VBoxContainer.new()
	_note_feedback_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_feedback_rows.add_theme_constant_override("separation", 12)
	_note_feedback_scroll.add_child(_note_feedback_rows)
	panel.visible = false

func show_note_feedback(new_notes: Array, note_observations: Array) -> void:
	if not is_instance_valid(_note_feedback_rows): return
	var entries: Array[Dictionary] = []
	for value: Variant in new_notes:
		if _valid_note_feedback(value, false): entries.append({"heading":"新发现 · " + str((value as Dictionary).get("title", "")), "text":"可以在手账中重读。", "is_new": true})
	for value: Variant in note_observations:
		if _valid_note_feedback(value, true): entries.append({"heading":"观察 · " + str((value as Dictionary).get("title", "")), "text":str((value as Dictionary).get("text", "")), "is_new": false})
	if entries.is_empty(): return
	_clear_children(_note_feedback_rows)
	for entry: Dictionary in entries:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_new: bool = _as_bool(entry.get("is_new"))
		card.add_theme_stylebox_override("panel", _box(PAPER, GOLD if is_new else WOOD, 2))
		_note_feedback_rows.add_child(card)
		var card_rows := VBoxContainer.new()
		card_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_rows.add_theme_constant_override("separation", 4)
		card.add_child(card_rows)
		_book_text(card_rows, str(entry.get("heading", "")), 18, ACCENT)
		_book_text(card_rows, str(entry.get("text", "")), 16, INK)
	_note_feedback_button.text = "近期纸条记录 (%d)  F8" % entries.size()
	_note_feedback_scroll.scroll_vertical = 0
	_note_feedback_button.visible = true
	if is_instance_valid(_controls_pill):
		_controls_pill.visible = false

func _valid_note_feedback(value: Variant, observation: bool) -> bool:
	if not value is Dictionary: return false
	var id: Variant = value.get("note_id")
	if not id is int or id < 0 or id >= 25 or value.get("content_key") != "secret_note:%d" % id: return false
	if not value.get("title") is String or value.title.is_empty(): return false
	return not observation or (value.get("text") is String and not value.text.is_empty())

func _toggle_note_feedback() -> void:
	if not _progress_guard_kind.is_empty() or _modal == "fishing" or not _note_feedback_button.visible: return
	if _note_feedback_panel.visible:
		_close_note_feedback()
	else:
		_note_feedback_previous_focus = get_viewport().gui_get_focus_owner()
		_note_feedback_origin_modal = _modal
		if is_instance_valid(_note_feedback_shade):
			_note_feedback_shade.visible = true
		_note_feedback_panel.visible = true
		_hide_objectives()
		_note_feedback_scroll.grab_focus()

func _can_restore_focus(ctrl: Control) -> bool:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree() or not ctrl.is_visible_in_tree():
		return false
	if ctrl.focus_mode == Control.FOCUS_NONE:
		return false
	if ctrl is BaseButton and (ctrl as BaseButton).disabled:
		return false
	return true

func _close_note_feedback(restore_focus: bool = true) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var focus_in_panel := is_instance_valid(focus) and _note_feedback_panel.is_ancestor_of(focus)
	if is_instance_valid(_note_feedback_shade):
		_note_feedback_shade.visible = false
	var was_open := _note_feedback_panel.visible
	_note_feedback_panel.visible = false
	if was_open: _refresh_objectives(_state)
	if restore_focus and focus_in_panel and _modal == _note_feedback_origin_modal and _progress_guard_kind.is_empty() and _can_restore_focus(_note_feedback_previous_focus):
		_note_feedback_previous_focus.grab_focus()
	_note_feedback_previous_focus = null
	_note_feedback_origin_modal = ""

func close_note_feedback() -> void:
	if is_instance_valid(_note_feedback_panel): _close_note_feedback(false)

func clear_note_feedback() -> void:
	close_note_feedback()
	if is_instance_valid(_note_feedback_rows): _clear_children(_note_feedback_rows)
	if is_instance_valid(_note_feedback_scroll): _note_feedback_scroll.scroll_vertical = 0
	if is_instance_valid(_note_feedback_button): _note_feedback_button.visible = false
	if is_instance_valid(_controls_pill): _controls_pill.visible = true
	_note_feedback_previous_focus = null

# The camera and edge controls fill the window. Menus keep the centred
# reference layout so their focus targets and artwork stay together.
func _fit_window_backdrops() -> void:
	var top_left := -_root.position / _root.scale
	var span := get_viewport().get_visible_rect().size / _root.scale
	_hud.position = top_left
	_hud.size = span
	_note_feedback_button.position = Vector2(1010,650) - top_left
	for plane: Control in [_shade, _note_feedback_shade,
			_progress_guard_layer.get_node_or_null("TitleHarborBackdrop"),
			_progress_guard_layer.get_node_or_null("ProgressGuardShade")]:
		if not is_instance_valid(plane): continue
		plane.position = top_left
		plane.size = span

func _resize() -> void:
	if not is_instance_valid(_root):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if not is_finite(viewport_size.x) or not is_finite(viewport_size.y) or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var factor := minf(viewport_size.x / DESIGN.x, viewport_size.y / DESIGN.y)
	if not is_finite(factor) or factor <= 0.0:
		return
	_root.scale = Vector2(factor, factor)
	_root.position = (viewport_size - DESIGN * factor) * 0.5
	_fit_window_backdrops()
	if is_instance_valid(_husbandry_panel): _position_herd_card(_state.get("scene_key") == "overworld")
	_south_hud.follow(self, _state)
	_layout_fine_print()
	_position_world_prompt(_state)
	if is_instance_valid(_notice) and _notice.visible:
		_apply_notice_layout(is_modal_open())

func _prompt_safe_position(points: Array[Vector2]) -> Vector2:
	# Candidates keep clear of top calendar, objectives panel, bottom-left dock/badges, and precast panel.
	var obj_clear_y := 320.0
	if is_instance_valid(_objective_panel) and _objective_panel.visible:
		obj_clear_y = maxf(obj_clear_y, _objective_panel.position.y + _objective_panel.size.y + 12.0)
	var precast_visible := is_instance_valid(_precast_panel) and _precast_panel.visible
	var edge := _hud.size - DESIGN
	var precast_clear_y := 566.0 + edge.y
	var precast_rect := Rect2()
	if precast_visible:
		precast_clear_y = maxf(precast_clear_y, _precast_panel.position.y + _precast_panel.size.y + 12.0)
		precast_rect = Rect2(_precast_panel.position, _precast_panel.size).grow(8.0)
	var candidates: Array[Vector2] = [
		Vector2(950.0 + edge.x, precast_clear_y),
		Vector2(950.0 + edge.x, obj_clear_y),
		Vector2(372.0 + .5 * edge.x, 520.0 + edge.y)]
	for candidate: Vector2 in candidates:
		var prompt_rect := Rect2(candidate, Vector2(306.0, 62.0))
		if precast_visible and prompt_rect.intersects(precast_rect):
			continue
		var area := prompt_rect.grow(28.0)
		var blocked := false
		for point: Vector2 in points:
			if area.has_point(point):
				blocked = true
				break
		if not blocked:
			return candidate
	return candidates[0]

func _shipping_prompt_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if shipping_book_available and not is_modal_open() and _as_dict(_state.get("prompt")).get("kind") == 21:
			_prompt.accept_event()
			command.emit("shipping_book", {})

func _position_world_prompt(state: Dictionary) -> void:
	if not is_instance_valid(_prompt) or not is_instance_valid(_root): return
	# Only the shipping-book prompt is a button. A plain E hint must not
	# swallow clicks on a neighbour, a building or a path behind it.
	var book: bool=shipping_book_available and _as_dict(state.get("prompt")).get("kind")==21
	_prompt.mouse_filter=Control.MOUSE_FILTER_STOP if book else Control.MOUSE_FILTER_IGNORE
	_prompt.modulate.a=1.
	var scene := str(state.get("scene_key", ""))
	if scene != "overworld":
		_prompt.position = Vector2(950,566) + _hud.size - DESIGN
		return
	var points: Array[Vector2] = []
	var prompt: Variant = state.get("prompt", {})
	var world_to_screen := get_viewport().get_canvas_transform()
	var screen_to_hud := _hud.get_global_transform_with_canvas().affine_inverse()
	if prompt is Dictionary and prompt.get("pos") is Vector2:
		points.append(screen_to_hud * (world_to_screen * prompt.pos))
	if state.get("player") is Vector2:
		points.append(screen_to_hud * (world_to_screen * state.player))
	_prompt.position = _prompt_safe_position(points)
	# Keep the hint anchored as a passer-by crosses it. Peel back the
	# background near a face, and the text only if the pointer is there.
	if book or not _prompt.visible: return
	var box := Rect2(_prompt.position,_prompt.size)
	var pointer := _hud.get_local_mouse_position()
	var opacity := 1.
	for row: Variant in _as_array(state.get("npcs")):
		if not row is Dictionary or not row.get("pos") is Vector2: continue
		var face: Vector2=screen_to_hud*(world_to_screen*(row.pos-Vector2(0,9.)))
		var nearest := face.clamp(box.position,box.end)
		var incoming := 1.-smoothstep(0.,36.,face.distance_to(nearest))
		var focus := 1.-smoothstep(18.,67.,face.distance_to(pointer))
		opacity=minf(opacity,1.-incoming*(.26+.61*focus))
	_prompt.modulate.a=opacity

func _process(delta: float) -> void:
	if is_instance_valid(_photo_guide) and _photo_guide.visible:
		_guide_age += clampf(delta,0.0,0.1)
		_align_photo_guide()
		if _guide_age > 2.0: _photo_guide.visible = false
	if not is_instance_valid(_notice) or not is_finite(delta) or delta <= 0.0:
		return
	var modal_open := is_modal_open()
	if not modal_open:
		_battle_age += delta
		if _battle_age >= 10.0 and not _battle_queue.is_empty():
			var story: Dictionary = _battle_queue.pop_front()
			_battle_title.text = str(story.get("title",""))
			_battle_text.size.x = 276.0
			_battle_text.text = str(story.get("body",""))
			_battle_panel.size = Vector2(300.0, 0.0)
			_battle_panel.reset_size()
			_battle_age = 0.0
	_battle_panel.visible = _battle_age < 10.0 and not modal_open
	if _battle_panel.visible:
		var battle_y := 320.0
		if is_instance_valid(_farm_panel) and _farm_panel.visible:
			battle_y = maxf(battle_y, _farm_panel.position.y + _farm_panel.size.y + 8.0)
		if is_instance_valid(_husbandry_panel) and _husbandry_panel.visible and _husbandry_panel.position.x < 320.:
			battle_y = maxf(battle_y, _husbandry_panel.position.y + _husbandry_panel.size.y + 8.0)
		var bottom_limit := 496.0 + _hud.size.y - DESIGN.y
		if not _south_hud.raised and is_instance_valid(_pasture_entry) and _pasture_entry.visible:
			bottom_limit = minf(bottom_limit, _pasture_entry.position.y - 8.0)
		elif is_instance_valid(_skills_badge) and _skills_badge.visible:
			bottom_limit = minf(bottom_limit, _skills_badge.position.y - 8.0)
		var max_battle_y := maxf(116.0, bottom_limit - maxf(120.0, _battle_panel.size.y))
		_battle_panel.position.y = minf(battle_y, max_battle_y)
	if is_instance_valid(_celebration_panel):
		if not modal_open:
			_celebration_age += delta
		_celebration_panel.visible = _celebration_age < 3.6 and not modal_open and _progress_guard_kind.is_empty()
		if _celebration_panel.visible:
			_celebration_panel.position.y = _celebration_safe_y()
			_celebration_panel.modulate.a = minf(1.0, (3.6 - _celebration_age) / 0.5)
	if is_instance_valid(_day_summary_panel):
		if not modal_open:
			_day_summary_age += delta
		_day_summary_panel.visible = _day_summary_age < _day_summary_duration and not modal_open and _progress_guard_kind.is_empty()
		if _day_summary_panel.visible:
			var sum_y := 118.0
			if is_instance_valid(_celebration_panel) and _celebration_panel.visible:
				sum_y = maxf(sum_y, _celebration_panel.position.y + _celebration_panel.size.y + 8.0)
			_day_summary_panel.position.y = sum_y
			_day_summary_panel.modulate.a = minf(1.0, (_day_summary_duration - _day_summary_age) / 0.6)
	# The stock book has its own result strip. Hold unrelated world
	# notices (e.g. an orchard hint) until the player closes the book.
	if _modal not in ["animals","animal_album"]: _message_age += delta
	_notice.visible = _message_age < _message_duration and _modal not in ["animals","animal_album","night_watch"]
	if _notice.visible:
		_apply_notice_layout(modal_open)
		_notice.modulate.a = minf(1.0, (_message_duration - _message_age) / 0.45)
	if _south_hud.raised: _south_hud.follow(self, _state)
	if _money_pulsing and is_instance_valid(_money):
		if _money_pulse_age < 0.45:
			_money_pulse_age += delta
			var want_gold := _money_pulse_age < 0.30
			if want_gold != _money_pulse_gold:
				_money_pulse_gold = want_gold
				_money.add_theme_color_override("font_color", IslandUI.CREAM if want_gold else IslandUI.HONEY)
		else:
			_money_pulsing = false
			_money_pulse_gold = false
			_money.add_theme_color_override("font_color", IslandUI.HONEY)
	if is_instance_valid(_money_delta_label):
		if _money_delta_age < MONEY_DELTA_DURATION and not modal_open and _progress_guard_kind.is_empty():
			_money_delta_age += delta
			var t := clampf(_money_delta_age / MONEY_DELTA_DURATION, 0.0, 1.0)
			_money_delta_label.position.y = 30.0 - t * 12.0
			_money_delta_label.modulate.a = clampf((1.0 - t) / 0.35, 0.0, 1.0)
			_money_delta_label.visible = _money_delta_age < MONEY_DELTA_DURATION
		elif _money_delta_label.visible:
			_money_delta_label.visible = false
	# Subtle non-blocking modal & progress guard open fade-in (0.85 -> 1.0 over 0.12s).
	if _modal_fade_age < MODAL_FADE_DURATION and is_instance_valid(_modal_layer):
		_modal_fade_age += delta
		var mt := clampf(_modal_fade_age / MODAL_FADE_DURATION, 0.0, 1.0)
		var ma := lerpf(0.85, 1.0, 1.0 - (1.0 - mt) * (1.0 - mt))
		_modal_layer.modulate.a = ma
		if is_instance_valid(_shade):
			_shade.modulate.a = ma
	if _guard_fade_age < MODAL_FADE_DURATION and is_instance_valid(_progress_guard_layer):
		_guard_fade_age += delta
		var gt := clampf(_guard_fade_age / MODAL_FADE_DURATION, 0.0, 1.0)
		_progress_guard_layer.modulate.a = lerpf(0.85, 1.0, 1.0 - (1.0 - gt) * (1.0 - gt))
	_hud_anim_time += delta
	if _hud_anim_time > 3600.0:
		_hud_anim_time = fmod(_hud_anim_time, 60.0)
	# Animated subtle tide-wave progress sheen along filled portion of tide bar.
	if is_instance_valid(_tide_bar_sheen) and is_instance_valid(_tide_bar):
		var tide_w := _tide_bar.size.x
		var fill_w := clampf(float(_tide_bar.value), 0.0, 1.0) * tide_w
		if not modal_open and fill_w > 18.0:
			var sheen_w := minf(26.0, fill_w * 0.45)
			var cycle := fmod(_hud_anim_time * 0.36, 1.0)
			_tide_bar_sheen.size = Vector2(sheen_w, _tide_bar.size.y)
			_tide_bar_sheen.position = Vector2(cycle * maxf(0.0, fill_w - sheen_w), 0.0)
			_tide_bar_sheen.visible = true
		else:
			_tide_bar_sheen.visible = false
	# Smooth eased Stamina trail & gentle low-stamina amber/coral warning pulse.
	if is_instance_valid(_energy_bar):
		if _display_stamina >= 0.0:
			if absf(_display_stamina - _target_stamina) > 0.15:
				_display_stamina = lerpf(_display_stamina, _target_stamina, clampf(delta * 9.0, 0.0, 1.0))
			else:
				_display_stamina = _target_stamina
		if is_instance_valid(_stamina_lerp_overlay):
			var bar_w := _energy_bar.size.x
			var bar_h := _energy_bar.size.y
			var diff_s := _display_stamina - _target_stamina
			if absf(diff_s) > 0.35 and bar_w > 0.0:
				var lo := clampf(minf(_display_stamina, _target_stamina) / 100.0, 0.0, 1.0) * bar_w
				var hi := clampf(maxf(_display_stamina, _target_stamina) / 100.0, 0.0, 1.0) * bar_w
				_stamina_lerp_overlay.position = Vector2(lo, 1.0)
				_stamina_lerp_overlay.size = Vector2(maxf(1.0, hi - lo), maxf(2.0, bar_h - 2.0))
				_stamina_lerp_overlay.color = Color(1.0, 0.90, 0.62, 0.72) if diff_s > 0.0 else Color(0.74, 0.96, 0.62, 0.55)
				_stamina_lerp_overlay.visible = true
			else:
				_stamina_lerp_overlay.visible = false
		if not modal_open and _target_stamina < 25.0:
			var p := 0.5 + 0.5 * sin(_hud_anim_time * 5.2)
			_energy_bar.modulate = Color(1.0, lerpf(0.76, 1.0, p), lerpf(0.72, 1.0, p), 1.0)
		elif not modal_open and _target_stamina < 45.0:
			var p := 0.5 + 0.5 * sin(_hud_anim_time * 3.0)
			_energy_bar.modulate = Color(1.0, lerpf(0.92, 1.0, p), lerpf(0.84, 1.0, p), 1.0)
		elif _energy_bar.modulate != Color.WHITE:
			_energy_bar.modulate = Color.WHITE
	# Smooth eased HP trail & gentle low-HP coral warning pulse in mine/skull scenes.
	if is_instance_valid(_farm_progress):
		if _mine_hp_active and _farm_progress.visible:
			if _display_hp >= 0.0:
				if absf(_display_hp - _target_hp) > 0.15:
					_display_hp = lerpf(_display_hp, _target_hp, clampf(delta * 9.0, 0.0, 1.0))
				else:
					_display_hp = _target_hp
			if is_instance_valid(_hp_lerp_overlay):
				var hp_w := _farm_progress.size.x
				var hp_h := _farm_progress.size.y
				var diff_h := _display_hp - _target_hp
				if absf(diff_h) > 0.35 and hp_w > 0.0 and _target_hp_max > 0.0:
					var lo := clampf(minf(_display_hp, _target_hp) / _target_hp_max, 0.0, 1.0) * hp_w
					var hi := clampf(maxf(_display_hp, _target_hp) / _target_hp_max, 0.0, 1.0) * hp_w
					_hp_lerp_overlay.position = Vector2(lo, 1.0)
					_hp_lerp_overlay.size = Vector2(maxf(1.0, hi - lo), maxf(2.0, hp_h - 2.0))
					_hp_lerp_overlay.color = Color(1.0, 0.72, 0.58, 0.78) if diff_h > 0.0 else Color(0.66, 0.96, 0.68, 0.60)
					_hp_lerp_overlay.visible = true
				else:
					_hp_lerp_overlay.visible = false
			var hp_ratio := clampf(_target_hp / maxf(1.0, _target_hp_max), 0.0, 1.0)
			if not modal_open and hp_ratio < 0.30:
				var p := 0.5 + 0.5 * sin(_hud_anim_time * 5.8)
				_farm_progress.modulate = Color(1.0, lerpf(0.72, 1.0, p), lerpf(0.70, 1.0, p), 1.0)
			elif _farm_progress.modulate != Color.WHITE:
				_farm_progress.modulate = Color.WHITE
		else:
			if is_instance_valid(_hp_lerp_overlay) and _hp_lerp_overlay.visible:
				_hp_lerp_overlay.visible = false
			if _farm_progress.modulate != Color.WHITE:
				_farm_progress.modulate = Color.WHITE

func _make_theme() -> Theme:
	var result := Theme.new()
	if _font != null:
		result.default_font = _font
	result.default_font_size = 24
	result.set_color("font_color", "Label", INK)
	result.set_color("font_color", "Button", INK)
	result.set_color("font_hover_color", "Button", Color("692e23"))
	result.set_color("font_pressed_color", "Button", IslandUI.CREAM)
	result.set_color("font_focus_color", "Button", Color("472825"))
	result.set_color("font_disabled_color", "Button", Color("725f4e"))
	result.set_stylebox("normal", "Button", _island.frame("key"))
	result.set_stylebox("hover", "Button", _island.frame("key_glow"))
	result.set_stylebox("pressed", "Button", _island.frame("press"))
	result.set_stylebox("focus", "Button", _island.ring())
	result.set_stylebox("disabled", "Button", _island.frame("off"))
	result.set_stylebox("panel", "TooltipPanel", _flat_box(PAPER_LIGHT, WOOD, 2, 3, 5, 5, Vector2(2, 3), SEPIA_SHADOW, 12, 8, 12, 8))
	result.set_color("font_color", "TooltipLabel", INK)
	result.set_font_size("font_size", "TooltipLabel", 24)
	for scrollbar: String in ["VScrollBar", "HScrollBar"]:
		result.set_stylebox("scroll", scrollbar, _flat_box(PAPER_DARK.darkened(0.06), Color("c49762"), 1, 1, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
		result.set_stylebox("grabber", scrollbar, _flat_box(WOOD, INK.lightened(0.15), 1, 1, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
		result.set_stylebox("grabber_highlight", scrollbar, _flat_box(GOLD, WOOD, 1, 1, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
		result.set_stylebox("grabber_pressed", scrollbar, _flat_box(ACCENT, INK, 1, 1, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
	result.set_constant("outline_size", "Button", 0)
	result.set_constant("h_separation", "Button", 8)
	result.set_constant("separation", "VBoxContainer", 12)
	result.set_constant("separation", "HBoxContainer", 10)
	result.set_stylebox("background", "ProgressBar", _flat_box(Color("7c4f2d"), Color("4a2c18"), 1, 1, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
	result.set_stylebox("fill", "ProgressBar", _box(Color("6b923a"), Color.TRANSPARENT))
	return result

func _flat_box(
	fill: Color,
	stroke: Color,
	border_top_left: int,
	border_bottom_right: int,
	radius: int = 5,
	shadow_sz: int = 0,
	shadow_off: Vector2 = Vector2.ZERO,
	shadow_col: Color = SEPIA_SHADOW,
	pad_l: int = 12,
	pad_t: int = 8,
	pad_r: int = 12,
	pad_b: int = 8
) -> StyleBoxFlat:
	var key := "%s|%s|%d|%d|%d|%d|%.1f,%.1f|%s|%d,%d,%d,%d" % [
		fill.to_html(), stroke.to_html(), border_top_left, border_bottom_right,
		radius, shadow_sz, shadow_off.x, shadow_off.y, shadow_col.to_html(),
		pad_l, pad_t, pad_r, pad_b,
	]
	if _flat_box_cache.has(key):
		return _flat_box_cache[key] as StyleBoxFlat
	var flat := StyleBoxFlat.new()
	flat.bg_color = fill
	flat.border_color = stroke
	flat.border_width_left = border_top_left
	flat.border_width_top = border_top_left
	flat.border_width_right = border_bottom_right
	flat.border_width_bottom = border_bottom_right
	flat.border_blend = false
	flat.anti_aliasing = false
	flat.set_corner_radius_all(radius)
	flat.content_margin_left = pad_l
	flat.content_margin_top = pad_t
	flat.content_margin_right = pad_r
	flat.content_margin_bottom = pad_b
	if shadow_sz > 0:
		flat.shadow_size = shadow_sz
		flat.shadow_offset = shadow_off
		flat.shadow_color = shadow_col
	_flat_box_cache[key] = flat
	return flat

func _box(fill: Color, stroke: Color = Color.TRANSPARENT, thickness: int = 0) -> StyleBox:
	var key := "%s:%s:%d" % [fill.to_html(), stroke.to_html(), thickness]
	if _box_cache.has(key):
		return _box_cache[key] as StyleBox
	var flat := StyleBoxFlat.new()
	flat.bg_color = fill
	if thickness == 0 or fill.a == 0.0:
		if thickness == 0 and fill.a > 0.0:
			flat.border_color = fill.lightened(0.24)
			flat.border_width_top = 1
			flat.set_corner_radius_all(3)
		else:
			flat.border_color = stroke
			flat.set_border_width_all(thickness)
			flat.set_corner_radius_all(4)
		flat.set_content_margin_all(0)
		_box_cache[key] = flat
		return flat
	# Handcrafted layered parchment & timber frame with double-tone bevel and warm sepia shadow.
	var tl := 3 if thickness >= 3 else 2 if thickness == 2 else 1
	var br := 4 if thickness >= 3 else 3 if thickness == 2 else 2
	var radius := 6 if thickness >= 3 else 5 if thickness == 2 else 4
	flat.border_color = stroke.darkened(0.10) if thickness >= 3 else stroke
	flat.border_width_left = tl
	flat.border_width_top = tl
	flat.border_width_right = br
	flat.border_width_bottom = br
	flat.border_blend = false
	flat.anti_aliasing = false
	flat.set_corner_radius_all(radius)
	flat.content_margin_left = 12
	flat.content_margin_right = 12
	flat.content_margin_top = 8
	flat.content_margin_bottom = 8
	if thickness >= 3:
		flat.shadow_size = 6
		flat.shadow_offset = Vector2(2, 3)
		flat.shadow_color = SEPIA_SHADOW
	elif thickness == 2:
		flat.shadow_size = 3
		flat.shadow_offset = Vector2(1, 2)
		flat.shadow_color = Color(0.20, 0.11, 0.05, 0.24)
	else:
		flat.shadow_size = 1
		flat.shadow_offset = Vector2(0, 1)
		flat.shadow_color = Color(0.20, 0.11, 0.05, 0.14)
	_box_cache[key] = flat
	return flat

func _hud_pill_style() -> StyleBoxFlat:
	if _hud_pill_style_cache != null:
		return _hud_pill_style_cache
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color("122937da")
	pill.border_color = Color("72998bc8")
	pill.anti_aliasing = false
	pill.border_width_left = 1
	pill.border_width_top = 1
	pill.border_width_right = 1
	pill.border_width_bottom = 2
	pill.set_corner_radius_all(6)
	pill.content_margin_left = 10
	pill.content_margin_right = 10
	pill.content_margin_top = 4
	pill.content_margin_bottom = 4
	pill.shadow_size = 4
	pill.shadow_offset = Vector2(1, 2)
	pill.shadow_color = Color(0.08, 0.05, 0.03, 0.40)
	_hud_pill_style_cache = pill
	return pill

func _dock_style() -> StyleBoxFlat:
	if _dock_style_cache != null:
		return _dock_style_cache
	var dock_sb := StyleBoxFlat.new()
	dock_sb.bg_color = Color("8f5228")
	dock_sb.border_color = Color("5a3118")
	dock_sb.border_width_left = 2
	dock_sb.border_width_top = 2
	dock_sb.border_width_right = 3
	dock_sb.border_width_bottom = 4
	dock_sb.border_blend = true
	dock_sb.set_corner_radius_all(6)
	dock_sb.content_margin_left = 12
	dock_sb.content_margin_right = 12
	dock_sb.content_margin_top = 8
	dock_sb.content_margin_bottom = 8
	dock_sb.shadow_size = 6
	dock_sb.shadow_offset = Vector2(0, 3)
	dock_sb.shadow_color = Color(0.14, 0.07, 0.03, 0.44)
	_dock_style_cache = dock_sb
	return dock_sb

func _precast_style() -> StyleBoxFlat:
	if _precast_style_cache != null:
		return _precast_style_cache
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER_LIGHT
	sb.border_color = NAUTICAL_SLATE
	sb.border_width_left = 2
	sb.border_width_top = 4
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_blend = true
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(2, 3)
	sb.shadow_color = SEPIA_SHADOW
	_precast_style_cache = sb
	return sb

func _modal_notice_style() -> StyleBoxFlat:
	if _modal_notice_style_cache != null:
		return _modal_notice_style_cache
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.09, 0.05, 0.92)
	sb.border_color = GOLD
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 1)
	sb.shadow_color = Color(0.08, 0.05, 0.03, 0.35)
	_modal_notice_style_cache = sb
	return sb

func _quality_pill_style(tier: int) -> StyleBoxFlat:
	if _quality_pill_styles.has(tier):
		return _quality_pill_styles[tier] as StyleBoxFlat
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color("344656") if tier == 1 else Color("3d225c") if tier == 3 else Color("5e3e12")
	pill.border_color = Color("171f28") if tier == 1 else Color("1c0e2e") if tier == 3 else Color("2b1906")
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(4)
	pill.content_margin_left = 2
	pill.content_margin_right = 2
	pill.content_margin_top = 0
	pill.content_margin_bottom = 0
	_quality_pill_styles[tier] = pill
	return pill

func _title_gradient(is_veil: bool) -> GradientTexture2D:
	if is_veil:
		if _title_veil_grad_cache != null:
			return _title_veil_grad_cache
		var g := Gradient.new()
		g.set_offset(0, 0.0)
		g.set_color(0, Color(0.05, 0.09, 0.16, 0.56))
		g.set_offset(1, 1.0)
		g.set_color(1, Color(0.05, 0.08, 0.15, 0.62))
		g.add_point(0.5, Color(0.07, 0.12, 0.20, 0.36))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 64
		tex.height = 64
		tex.fill_from = Vector2(0.5, 0.0)
		tex.fill_to = Vector2(0.5, 1.0)
		_title_veil_grad_cache = tex
		return tex
	if _title_dawn_grad_cache != null:
		return _title_dawn_grad_cache
	var dg := Gradient.new()
	dg.set_offset(0, 0.0)
	dg.set_color(0, Color("1a324f"))
	dg.set_offset(1, 1.0)
	dg.set_color(1, Color("d89c62"))
	dg.add_point(0.45, Color("3c6282"))
	dg.add_point(0.76, Color("c47b54"))
	var dtex := GradientTexture2D.new()
	dtex.gradient = dg
	dtex.width = 64
	dtex.height = 64
	dtex.fill_from = Vector2(0.5, 0.0)
	dtex.fill_to = Vector2(0.5, 1.0)
	_title_dawn_grad_cache = dtex
	return dtex

func _paper(at: Vector2, dimensions: Vector2, fill: Color = PAPER) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = dimensions
	panel.add_theme_stylebox_override("panel", _box(fill, WOOD, 3))
	return panel

func _pixel_font_size(requested: int) -> int:
	# Fusion Pixel has a native 12px grid; use whole multiples at design size.
	return 36 if requested >= 27 else 24 if requested >= 18 else 12

func _label(text: String, font_size: int = 24, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _pixel_font_size(font_size))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

# Fusion Pixel is for 12/24/36px UI. A 16px paragraph shrunk to 75%
# loses whole strokes with nearest filtering. Only small paragraphs get
# the bundled outline face and linear sampling, never the art or headings.
func _body_copy(label: Control, size: int = 16) -> void:
	const FACE := "res://assets/fonts/NotoSansSC-Regular.otf"
	if _body_font == null and ResourceLoader.exists(FACE): _body_font = load(FACE) as Font
	if _body_font: label.add_theme_font_override("font", _body_font)
	label.add_theme_font_size_override("font_size", size)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	if primary:
		button.add_theme_stylebox_override("normal", _island.frame("primary"))
		button.add_theme_stylebox_override("hover", _island.frame("primary_glow"))
		button.add_theme_stylebox_override("pressed", _island.frame("press"))
		button.add_theme_color_override("font_color", IslandUI.CREAM)
		button.add_theme_color_override("font_focus_color", IslandUI.CREAM)
		button.add_theme_color_override("font_hover_color", Color("fffad4"))
		button.add_theme_color_override("font_pressed_color", IslandUI.HONEY)
	return button

func _place(node: Control, parent: Node, at: Vector2, dimensions: Vector2) -> void:
	if node is Label:
		var lbl := node as Label
		if lbl.autowrap_mode != TextServer.AUTOWRAP_OFF and dimensions.x > 0.0:
			var saved_wrap := lbl.autowrap_mode
			lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
			if lbl.custom_minimum_size.x <= 0.0:
				lbl.custom_minimum_size.x = dimensions.x
			lbl.position = at
			lbl.size = dimensions
			parent.add_child(lbl)
			lbl.position = at
			lbl.size = dimensions
			lbl.autowrap_mode = saved_wrap
			lbl.size = dimensions
			return
	node.position = at
	node.size = dimensions
	parent.add_child(node)
	node.position = at
	node.size = dimensions

func _rule(parent: Node, at: Vector2, width: float) -> void:
	var line := Panel.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule_sb := _flat_box(Color("ba7a42"), PAPER_LIGHT, 0, 1, 1, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0)
	line.add_theme_stylebox_override("panel", rule_sb)
	_place(line, parent, at, Vector2(width, 3))

func _maritime_rule(parent: Node, at: Vector2, width: float) -> void:
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(wrap, parent, at, Vector2(width, 8))
	var bar := Panel.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", _flat_box(Color("ba7a42"), PAPER_LIGHT, 0, 1, 1, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
	_place(bar, wrap, Vector2(0, 3), Vector2(width, 3))
	var center_x := width * 0.5
	var crest := Panel.new()
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.add_theme_stylebox_override("panel", _flat_box(GOLD, WOOD, 1, 1, 3, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
	_place(crest, wrap, Vector2(center_x - 16.0, 0.0), Vector2(32.0, 8.0))

func _build_hud() -> void:
	_build_husbandry_hud()
	_pasture_entry = _button("H  动物", _open_animals)
	_island.nav_button(_pasture_entry,"paw")
	_body_copy(_pasture_entry)
	_place(_pasture_entry, _hud, Vector2(24, 504), Vector2(180, 48))
	_pasture_entry.visible = false
	_farm_panel = _paper(Vector2(24,112),Vector2(288,0),PAPER_LIGHT)
	_farm_panel.custom_minimum_size = Vector2(288, 0)
	_farm_panel.add_theme_stylebox_override("panel", _island.frame("message",14,12))
	_hud.add_child(_farm_panel)
	var farm_rows := VBoxContainer.new()
	farm_rows.custom_minimum_size = Vector2(256, 0)
	farm_rows.add_theme_constant_override("separation",6)
	_farm_panel.add_child(farm_rows)
	_farm_name = _label("",24,IslandUI.CREAM)
	_farm_name.custom_minimum_size.x = 256.0
	_farm_name.clip_text = true
	farm_rows.add_child(_farm_name)
	_farm_growth = _label("",24,IslandUI.HONEY)
	farm_rows.add_child(_farm_growth)
	_farm_progress = ProgressBar.new()
	_farm_progress.custom_minimum_size = Vector2(256, 10)
	_farm_progress.show_percentage = false
	farm_rows.add_child(_farm_progress)
	_hp_lerp_overlay = ColorRect.new()
	_hp_lerp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_lerp_overlay.color = Color(1.0, 0.72, 0.58, 0.78)
	_hp_lerp_overlay.visible = false
	_farm_progress.add_child(_hp_lerp_overlay)
	_farm_hint = _label("",12,IslandUI.CREAM)
	_body_copy(_farm_hint)
	_farm_hint.custom_minimum_size = Vector2(256, 0)
	_farm_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	farm_rows.add_child(_farm_hint)
	_farm_panel.visible = false
	_tide_sign = _paper(Vector2(24, 22), Vector2(260, 84))
	_tide_sign.add_theme_stylebox_override("panel", _island.frame("nav",12,6))
	_tide_sign.mouse_filter = Control.MOUSE_FILTER_STOP
	_tide_sign.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tide_sign.gui_input.connect(_tide_sign_input)
	_hud.add_child(_tide_sign)
	_tide_accent_stripe = ColorRect.new()
	_tide_accent_stripe.visible = false
	_tide_accent_stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_tide_accent_stripe, _hud, Vector2(28, 28), Vector2(4, 72))
	var tide_rows := VBoxContainer.new()
	tide_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tide_rows.add_theme_constant_override("separation", 2)
	_tide_sign.add_child(tide_rows)
	var tide_head := HBoxContainer.new()
	tide_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tide_head.add_theme_constant_override("separation", 6)
	tide_rows.add_child(tide_head)
	var crest := TextureRect.new()
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.texture = _island.icon("tide")
	tide_head.add_child(crest)
	_tide = _label("", 18, IslandUI.CREAM)
	_tide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tide.custom_minimum_size.x = 104
	_tide.clip_text = true
	_tide.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tide_head.add_child(_tide)
	_tide_bar = ProgressBar.new()
	_tide_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tide_bar.show_percentage = false
	_tide_bar.max_value = 1.0
	_tide_bar.custom_minimum_size = Vector2(212, 10)
	_tide_bar.add_theme_stylebox_override("background", _box(IslandUI.DEEP))
	_tide_bar.add_theme_stylebox_override("fill", _box(Color("56b9c1")))
	_tide_bar_style = 0
	tide_rows.add_child(_tide_bar)
	_tide_bar_sheen = ColorRect.new()
	_tide_bar_sheen.color = Color(1.0, 0.98, 0.88, 0.28)
	_tide_bar_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tide_bar_sheen.visible = false
	_tide_bar.add_child(_tide_bar_sheen)
	_tide_walkable_tick = ColorRect.new()
	_tide_walkable_tick.color = Color(1.0, 0.95, 0.78, 0.72)
	_tide_walkable_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_tide_walkable_tick, _tide_bar, Vector2(111, 0), Vector2(2, 10))
	_tide_shortcut = _label("T 看潮笺", 12, IslandUI.HONEY)
	_tide_shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_body_copy(_tide_shortcut)
	_tide_shortcut.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_tide_shortcut, _hud, Vector2(179, 30), Vector2(91, 26))
	_tide_meta = _label("", 12, MUTED)
	_body_copy(_tide_meta)
	_tide_meta.custom_minimum_size = Vector2(236, 21)
	_tide_meta.clip_text = true
	_tide_meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tide_rows.add_child(_tide_meta)

	var calendar := _paper(Vector2(1012, 22), Vector2(244, 98))
	calendar.add_theme_stylebox_override("panel", _island.frame("nav",12,6))
	_hud.add_child(calendar)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	calendar.add_child(rows)
	_date = _label("", 21, IslandUI.CREAM)
	_date.custom_minimum_size.x = 193.0
	_date.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_date.clip_text = true
	_date.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rows.add_child(_date)
	# Season pixel crest sits cleanly on top-right of the calendar plaque without
	# changing _date.get_parent().get_parent() (required by precast layout test).
	_season_crest = TextureRect.new()
	_season_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_season_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_season_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_season_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_season_crest.visible = false
	_place(_season_crest, _hud, Vector2(1218, 30), Vector2(24, 24))
	_money_delta_label = _label("", 18, GOLD)
	_money_delta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money_delta_label.add_theme_color_override("font_shadow_color", Color("2c170b"))
	_money_delta_label.add_theme_constant_override("shadow_offset_x", 1)
	_money_delta_label.add_theme_constant_override("shadow_offset_y", 1)
	_money_delta_label.visible = false
	_place(_money_delta_label, _hud, Vector2(818, 30), Vector2(146, 26))
	var money_row := HBoxContainer.new()
	rows.add_child(money_row)
	var coin := TextureRect.new()
	coin.texture = _island.icon("coin")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.custom_minimum_size = Vector2(20, 20)
	money_row.add_child(coin)
	_money = _label("", 12, IslandUI.HONEY)
	_body_copy(_money)
	_money.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money.clip_text = true
	_money.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	money_row.add_child(_money)
	_weather_crest = TextureRect.new()
	_weather_crest.custom_minimum_size = Vector2(20, 20)
	_weather_crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_weather_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weather_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weather_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weather_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_crest.visible = false
	money_row.add_child(_weather_crest)
	_weather = _label("", 12, IslandUI.CREAM)
	_body_copy(_weather)
	_weather.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money_row.add_child(_weather)
	var energy_row := HBoxContainer.new()
	energy_row.add_theme_constant_override("separation", 12)
	rows.add_child(energy_row)
	_energy = _label("", 12, IslandUI.CREAM)
	_body_copy(_energy)
	_energy.custom_minimum_size.x = 72
	energy_row.add_child(_energy)
	_energy_bar = ProgressBar.new()
	_energy_bar.show_percentage = false
	_energy_bar.max_value = 100.0
	_energy_bar.custom_minimum_size = Vector2(136, 10)
	_energy_bar.add_theme_stylebox_override("background", _box(IslandUI.DEEP))
	_energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_row.add_child(_energy_bar)
	_stamina_lerp_overlay = ColorRect.new()
	_stamina_lerp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_lerp_overlay.color = Color(1.0, 0.90, 0.62, 0.72)
	_stamina_lerp_overlay.visible = false
	_energy_bar.add_child(_stamina_lerp_overlay)

	_scene_pill = _paper(Vector2(HUD_SCENE_X, 22), Vector2(0, 38), PAPER_LIGHT)
	_scene_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene_pill.add_theme_stylebox_override("panel", _island.frame("quiet", 12,6))
	_hud.add_child(_scene_pill)
	_scene_name = _label("", 12, IslandUI.CREAM)
	_body_copy(_scene_name)
	_scene_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_scene_pill.add_child(_scene_name)
	_buff_pill = _paper(Vector2(HUD_SCENE_X, 64), Vector2(0, 32), PAPER_LIGHT)
	_buff_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_pill.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD, 2))
	_hud.add_child(_buff_pill)
	_buff_label = _label("", 14, ACCENT)
	_body_copy(_buff_label)
	_buff_pill.add_child(_buff_label)
	_buff_pill.visible = false
	_status_chips_row = HBoxContainer.new()
	_status_chips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_chips_row.add_theme_constant_override("separation", 6)
	_place(_status_chips_row, _hud, Vector2(HUD_SCENE_X, 64), Vector2(0, 32))
	_status_chip_panels.clear()
	_status_chip_labels.clear()
	for _ci: int in range(2):
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.visible = false
		var route_button := Button.new()
		route_button.name = "WalkToOrchard"
		route_button.focus_mode = Control.FOCUS_NONE
		route_button.custom_minimum_size = Vector2(164,38)
		route_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		route_button.tooltip_text = "走到最近的果树旁，再按 E 采集。也能按 M 在海图选树。"
		route_button.add_theme_stylebox_override("normal",_island.frame("nav",8,3))
		route_button.add_theme_stylebox_override("hover",_island.frame("hover",8,3))
		route_button.add_theme_stylebox_override("pressed",_island.frame("message",8,3))
		route_button.pressed.connect(_walk_to_orchard)
		route_button.visible = false
		chip.add_child(route_button)
		var chip_lbl := _label("", 13, IslandUI.SKY)
		_body_copy(chip_lbl)
		chip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(chip_lbl)
		_status_chips_row.add_child(chip)
		_status_chip_panels.append(chip)
		_status_chip_labels.append(chip_lbl)
	_status_chips_row.visible = false
	_first_steps = preload("res://FirstSteps.gd").new()
	_hud.add_child(_first_steps)
	var marker := _label("你",16,Color("1b3545"))
	_body_copy(marker,18)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(marker,_first_steps,Vector2(0,1),Vector2(40,26))
	var controls_pill := PanelContainer.new()
	controls_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_pill.add_theme_stylebox_override("panel", _hud_pill_style())
	controls_pill.custom_minimum_size = Vector2(336, 0)
	_place(controls_pill, _hud, Vector2(920, 646), Vector2(336, 0))
	_controls_pill = controls_pill
	var controls := _label(RETRY_CONTROLS_TEXT, 12, PAPER_LIGHT)
	_body_copy(controls)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.custom_minimum_size = Vector2(312, 0)
	controls.size = Vector2(312, 0)
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_pill.add_child(controls)
	_objective_panel = _paper(Vector2(944, 130), Vector2(312, 0), PAPER_LIGHT)
	_objective_panel.custom_minimum_size = Vector2(312, 0)
	_objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_panel.add_theme_stylebox_override("panel", _island.frame("quiet"))
	_hud.add_child(_objective_panel)
	var obj_rows := VBoxContainer.new()
	obj_rows.custom_minimum_size = Vector2(260, 0)
	obj_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obj_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_rows.add_theme_constant_override("separation", 2)
	_objective_panel.add_child(obj_rows)
	var obj_head := _label("今日目标", 16, IslandUI.HONEY)
	_body_copy(obj_head, 17)
	obj_head.custom_minimum_size.y = 32
	obj_head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	obj_rows.add_child(obj_head)
	# Only the visible control intercepts clicks. The larger information
	# panel stays transparent to interactions with people in the world.
	_objective_toggle = _button("O  隐藏", _toggle_objectives)
	_objective_toggle.name = "ToggleObjectives"
	_objective_toggle.custom_minimum_size = Vector2(92,36)
	_objective_toggle.focus_mode = Control.FOCUS_NONE
	_body_copy(_objective_toggle)
	_objective_toggle.add_theme_stylebox_override("normal", _island.frame("nav",8,4))
	_objective_toggle.add_theme_stylebox_override("hover", _island.frame("hover",8,4))
	_objective_toggle.add_theme_stylebox_override("pressed", _island.frame("message",8,4))
	_objective_toggle.add_theme_color_override("font_color", IslandUI.SKY)
	_objective_toggle.add_theme_color_override("font_hover_color", IslandUI.HONEY)
	_objective_toggle.add_theme_color_override("font_pressed_color", IslandUI.CREAM)
	_objective_toggle.visible = false
	_place(_objective_toggle, _hud, Vector2(1159,134), Vector2(92,36))
	_objective_lines.clear()
	for i: int in range(3):
		var line := _label("", 12, IslandUI.CREAM)
		_body_copy(line)
		line.custom_minimum_size = Vector2(288, 0)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size = Vector2(288, 0)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		obj_rows.add_child(line)
		_objective_lines.append(line)
	_objective_panel.visible = false
	_celebration_panel = _paper(Vector2(360, 108), Vector2(560, 70), PAPER_LIGHT)
	_celebration_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_celebration_panel.add_theme_stylebox_override("panel", _island.frame("book"))
	_hud.add_child(_celebration_panel)
	var cel_rows := VBoxContainer.new()
	cel_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cel_rows.add_theme_constant_override("separation", 3)
	_celebration_panel.add_child(cel_rows)
	_celebration_title = _label("", 20, RUST)
	_celebration_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cel_rows.add_child(_celebration_title)
	_celebration_detail = _label("", 14, INK)
	_celebration_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cel_rows.add_child(_celebration_detail)
	_celebration_panel.visible = false
	_day_summary_panel = _paper(Vector2(365, 118), Vector2(550, 175), PAPER_LIGHT)
	_day_summary_panel.custom_minimum_size = Vector2(550, 0)
	_day_summary_panel.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD, 3))
	_hud.add_child(_day_summary_panel)
	var sum_rows := VBoxContainer.new()
	sum_rows.custom_minimum_size = Vector2(520, 0)
	sum_rows.add_theme_constant_override("separation", 5)
	_day_summary_panel.add_child(sum_rows)
	_day_summary_title = _label("", 22, RUST)
	_day_summary_title.custom_minimum_size = Vector2(520, 0)
	_day_summary_title.clip_text = true
	_day_summary_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_day_summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_rows.add_child(_day_summary_title)
	var sum_hairline_top := ColorRect.new()
	sum_hairline_top.color = Color("c9924e")
	sum_hairline_top.custom_minimum_size = Vector2(520, 2)
	sum_hairline_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_rows.add_child(sum_hairline_top)
	var sum_meta_card := PanelContainer.new()
	sum_meta_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_meta_card.add_theme_stylebox_override("panel", _flat_box(PAPER, GOLD, 1, 2, 5, 1, Vector2(0, 1), SEPIA_SHADOW, 10, 5, 10, 5))
	sum_rows.add_child(sum_meta_card)
	_day_summary_meta_label = _label("", 13, ACCENT)
	_day_summary_meta_label.custom_minimum_size = Vector2(500, 0)
	_day_summary_meta_label.size = Vector2(500, 0)
	_day_summary_meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_summary_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_day_summary_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_summary_meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_meta_card.add_child(_day_summary_meta_label)
	_day_summary_callout = PanelContainer.new()
	_day_summary_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_day_summary_callout.add_theme_stylebox_override("panel", _flat_box(Color("fbe0a0"), GOLD, 2, 2, 5, 2, Vector2(0, 1), Color(0.54, 0.34, 0.08, 0.30), 10, 4, 10, 4))
	_day_summary_callout.visible = false
	sum_rows.add_child(_day_summary_callout)
	_day_summary_callout_label = _label("", 16, INK)
	_day_summary_callout_label.add_theme_font_size_override("font_size", 16)
	_day_summary_callout_label.custom_minimum_size = Vector2(496, 0)
	_day_summary_callout_label.size = Vector2(496, 0)
	_day_summary_callout_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_summary_callout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_day_summary_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_summary_callout_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_day_summary_callout.add_child(_day_summary_callout_label)
	var ledger_card := PanelContainer.new()
	ledger_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_card.add_theme_stylebox_override("panel", _flat_box(Color("fff6df"), Color("c69257"), 1, 1, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 6, 4, 6, 4))
	sum_rows.add_child(ledger_card)
	_day_summary_scroll = ScrollContainer.new()
	_day_summary_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_day_summary_scroll.custom_minimum_size = Vector2(508, 92)
	ledger_card.add_child(_day_summary_scroll)
	_day_summary_body = _label("", 15, INK)
	_day_summary_body.add_theme_font_size_override("font_size", 16)
	_day_summary_body.custom_minimum_size = Vector2(494, 0)
	_day_summary_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_summary_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_day_summary_scroll.add_child(_day_summary_body)
	var sum_hairline_btm := ColorRect.new()
	sum_hairline_btm.color = Color("d4a46a")
	sum_hairline_btm.custom_minimum_size = Vector2(520, 1)
	sum_hairline_btm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_rows.add_child(sum_hairline_btm)
	var sum_close := _button("收起（移动即可关闭）", dismiss_day_summary, true)
	sum_close.focus_mode = Control.FOCUS_NONE
	sum_close.custom_minimum_size.y = 38
	sum_rows.add_child(sum_close)
	_day_summary_panel.visible = false
	var dock := _paper(Vector2(372, 628), Vector2(536, 78), WOOD)
	dock.add_theme_stylebox_override("panel", _island.frame("dock"))
	_skills_badge = _button("P  选择专精", func() -> void:
		if not is_modal_open():
			command.emit("skills", {}), true)
	_skills_badge.focus_mode = Control.FOCUS_NONE
	_place(_skills_badge, _hud, Vector2(24, 566), Vector2(216, 48))
	_skills_badge.visible = false
	var journal_button := _button("J  手账", func() -> void:
		if not is_modal_open():
			command.emit("journal", {}))
	journal_button.focus_mode = Control.FOCUS_NONE
	_island.nav_button(journal_button, "book")
	_body_copy(journal_button)
	_place(journal_button,_hud,Vector2(24,646),Vector2(123,52))
	var map_button := _button("M  海图", func() -> void:
		if not is_modal_open():
			show_map())
	map_button.focus_mode = Control.FOCUS_NONE
	_island.nav_button(map_button, "map")
	_body_copy(map_button)
	_place(map_button, _hud, Vector2(155,646),Vector2(123,52))
	_camera_button = _button("V", func() -> void:
		if not is_modal_open(): command.emit("viewfinder",{}))
	_camera_button.name = "Viewfinder"
	_camera_button.focus_mode = Control.FOCUS_NONE
	_camera_button.tooltip_text = "V  留影     回车或左键拍照     G  牧场相册     Shift + V  照片文件夹"
	_island.nav_button(_camera_button,"camera")
	_body_copy(_camera_button)
	_camera_button.add_theme_constant_override("h_separation", 4)
	_place(_camera_button,_hud,Vector2(286,646),Vector2(78,52))
	_hud.add_child(dock)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	dock.add_child(slots)
	for index: int in range(9):
		var button := Button.new()
		button.custom_minimum_size = Vector2(50, 56)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func() -> void:
			if not is_modal_open():
				command.emit("select_hotbar", {"slot": index}))
		slots.add_child(button)
		_create_slot_widgets(button, index, true)
		_hotbar.append(button)
	var hotbar_wrap := CenterContainer.new()
	hotbar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(hotbar_wrap, _hud, Vector2(372, 590), Vector2(536, 32))
	var hotbar_pill := PanelContainer.new()
	hotbar_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotbar_pill.add_theme_stylebox_override("panel", _hud_pill_style())
	hotbar_wrap.add_child(hotbar_pill)
	_hotbar_names = _label("", 16, PAPER_LIGHT)
	_body_copy(_hotbar_names)
	_hotbar_names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hotbar_pill.add_child(_hotbar_names)
	_prompt = _paper(Vector2(950, 566), Vector2(306, 56), PAPER_LIGHT)
	_prompt.custom_minimum_size = Vector2(306, 56)
	_prompt.add_theme_stylebox_override("panel",_island.frame("message"))
	_prompt.gui_input.connect(_shipping_prompt_input)
	_hud.add_child(_prompt)
	var prompt_box := Control.new()
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_box.custom_minimum_size = Vector2(282, 40)
	_prompt.add_child(prompt_box)
	_prompt_text = _label("", 16, IslandUI.CREAM)
	_prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_text.add_theme_constant_override("line_spacing", -1)
	_prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_text.clip_text = true
	_prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_box.add_child(_prompt_text)
	_prompt_text.size = Vector2(282, 40)
	_shipping_hint = _label("", 12, IslandUI.HONEY)
	_shipping_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shipping_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shipping_hint.clip_text = true
	_shipping_hint.visible = false
	prompt_box.add_child(_shipping_hint)
	_prompt.visible = false
	_precast_panel = _paper(Vector2(830, 350), Vector2(426, 190), PAPER_LIGHT)
	_precast_panel.custom_minimum_size = Vector2(426, 0)
	_precast_panel.name = "FishingPrecast"
	_precast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_precast_panel.add_theme_stylebox_override("panel", _precast_style())
	_hud.add_child(_precast_panel)
	var precast_rows := VBoxContainer.new()
	precast_rows.custom_minimum_size = Vector2(402, 0)
	precast_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	precast_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	precast_rows.add_theme_constant_override("separation", 6)
	_precast_panel.add_child(precast_rows)
	_precast_title = _label("", 18, INK)
	_precast_title.custom_minimum_size = Vector2(402, 0)
	_precast_title.size = Vector2(402, 0)
	_precast_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_precast_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	precast_rows.add_child(_precast_title)
	_precast_effect = _label("", 16, INK)
	_body_copy(_precast_effect)
	_precast_effect.custom_minimum_size = Vector2(402, 0)
	_precast_effect.size = Vector2(402, 0)
	_precast_effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_precast_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	precast_rows.add_child(_precast_effect)
	var precast_help := _label("Tab 打开竹筐，选鱼饵按 E 放到快捷栏。\n用数字键换饵，回到钓点按 E 抛竿。", 16, MUTED)
	_body_copy(precast_help)
	precast_help.custom_minimum_size = Vector2(402, 0)
	precast_help.size = Vector2(402, 0)
	precast_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	precast_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	precast_rows.add_child(precast_help)
	_precast_signature = ""
	_precast_panel.visible = false

	# Set anchors once at design size. Changing _hud.size will move both
	# the artwork and the hit targets, with no cumulative resize drift.
	for c: Control in [calendar, _season_crest, _money_delta_label, _objective_panel, _objective_toggle]:
		c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	for c: Control in [_celebration_panel, _day_summary_panel]:
		c.set_anchors_preset(Control.PRESET_CENTER_TOP)
	for c: Control in [_pasture_entry, _skills_badge, journal_button, map_button, _camera_button]:
		c.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	for c: Control in [dock, hotbar_wrap]:
		c.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	for c: Control in [_controls_pill, _precast_panel]:
		c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_south_hud.setup(dock, hotbar_wrap, journal_button, map_button)

func _refresh_precast(state: Dictionary) -> void:
	if not is_instance_valid(_precast_panel): return
	var prompt: Variant = state.get("prompt")
	var fish: Variant = state.get("fishing")
	var valid: bool = prompt is Dictionary and prompt.get("is_fishing_precast_target") == true and fish is Dictionary
	if valid:
		valid = fish.get("active") == false and fish.get("paused") == false and fish.get("prepared_bait_name") is String and not fish.prepared_bait_name.is_empty() and fish.get("prepared_bait_count") is int and fish.prepared_bait_count >= 0 and fish.get("prepared_bait_effect_text") is String and not fish.prepared_bait_effect_text.is_empty()
	_precast_panel.visible = valid and not is_modal_open()
	if not valid: return
	var signature := "%s|%d|%s" % [fish.prepared_bait_name, fish.prepared_bait_count, fish.prepared_bait_effect_text]
	if signature == _precast_signature: return
	_precast_signature = signature
	_precast_title.text = "下一竿：%s（本格 %d 份）" % [fish.prepared_bait_name, fish.prepared_bait_count]
	_precast_effect.text = fish.prepared_bait_effect_text

# Read-only: the animal index comes from the same Core query as E interaction.
func set_livestock_provider(provider: Callable) -> void:
	_livestock = provider

func _build_husbandry_hud() -> void:
	_husbandry_panel = _paper(Vector2(24,116), Vector2(300,140), PAPER_LIGHT)
	_husbandry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_husbandry_panel.add_theme_stylebox_override("panel", _island.frame("message",12,10))
	_hud.add_child(_husbandry_panel)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.custom_minimum_size = Vector2(276, 120)
	_husbandry_panel.add_child(content)
	_herd_portrait = preload("res://HerdPortrait.gd").new()
	_herd_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_herd_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place(_herd_portrait, content, Vector2.ZERO, content.custom_minimum_size)
	_husbandry_lines.clear()
	for i: int in range(6):
		var line := _label("", 24 if i == 0 else 16, IslandUI.HONEY if i == 0 else (IslandUI.SKY if i == 3 else IslandUI.CREAM))
		if i != 0: _body_copy(line)
		line.clip_text = true
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(line, content, Vector2(4, 66 if i == 1 else 92), Vector2(268, 26))
		_husbandry_lines.append(line)
	_husbandry_panel.visible = false

func _position_herd_card(outdoors: bool) -> void:
	_husbandry_panel.position = _hud.size - Vector2(324,308) if outdoors else Vector2(24,116)

func _refresh_husbandry(data: Dictionary, other_context_visible: bool) -> void:
	var area := str(data.get("area", ""))
	var focused_index := _as_int(data.get("focused_index"), -1)
	var focused_area := _as_int(data.get("focused_area"), -1)
	var grazing: bool = _state.get("scene_key") == "overworld" and focused_area in [0,1] and focused_index >= 0
	_husbandry_panel.visible = _as_bool(data.get("available")) and (area in ["coop", "barn"] or grazing) and not other_context_visible and not is_modal_open()
	if not _husbandry_panel.visible: return
	var next_lines: Array[String] = ["", "", "", "", "", ""]
	var animals: Array = _as_array(data.get("animals"))
	var animal: Dictionary = {}
	if focused_index >= 0:
		for row: Variant in animals:
			if not row is Dictionary or _as_int(row.get("index"), -1) != focused_index: continue
			if focused_area >= 0 and _as_int(row.get("area_id"), -1) != focused_area: continue
			animal = row
			break
	if grazing and animal.is_empty():
		_husbandry_panel.visible = false
		return
	_position_herd_card(grazing)
	var at_machine := false
	if area == "coop" and animal.is_empty():
		for fixture: Variant in _as_array(data.get("facilities")):
			if fixture is Dictionary and fixture.get("key")=="incubator" and _as_bool(fixture.get("nearby")):
				at_machine = true
	var left := _as_int(data.get("incubation_days"),0)
	if at_machine and left>0:
		animal = {"name":data.get("incubation_name","蛋"),"incubating":true,"incubate_days":left,
			"incubation_icon":_as_int(data.get("incubation_icon"),71)}
	var is_egg := _as_bool(animal.get("incubating"))
	var portrait: Texture2D = _livestock.call(animal) if _livestock.is_valid() and not animal.is_empty() else null
	_herd_portrait.set_animal(portrait, animal.mood if animal.get("mood") is int and _as_bool(animal.get("can_care")) and animal.get("incubating") is bool else -1, is_egg)
	var tx := 86. if portrait != null else 4.
	_husbandry_lines[0].position = Vector2(tx,0)
	_husbandry_lines[0].size = Vector2(272. - tx,34)
	_husbandry_lines[2].position = Vector2(tx,33)
	_husbandry_lines[2].size = Vector2(86. if portrait != null else 268.,26)
	if animal.is_empty():
		next_lines[0] = "鸡舍" if area == "coop" else "畜棚"
		next_lines[1] = "暂无动物" if animals.is_empty() else "靠近动物，查看照料状态"
	else:
		next_lines[0] = str(animal.get("name", "动物"))
		var incubating: Variant = animal.get("incubating")
		if not incubating is bool:
			next_lines[1] = "生长阶段：未知"
		elif incubating:
			var days: Variant = animal.get("incubate_days")
			next_lines[1] = "孵化剩余 %d 天" % days if days is int and days >= 0 else "孵化天数：未知"
		else:
			var can_care: Variant = animal.get("can_care")
			if not can_care is bool or not can_care:
				next_lines[1] = "照料状态：未知"
				next_lines[3] = "产物状态：未知"
			else:
				var fed: Variant = animal.get("fed")
				var petted: Variant = animal.get("petted")
				var fed_text := ("今日已喂食" if fed else "今日未喂食") if fed is bool else "喂食状态未知"
				if grazing and fed is bool and not fed: fed_text = "正在吃草"
				var petted_text := ("已抚摸" if petted else "未抚摸") if petted is bool else "抚摸状态未知"
				next_lines[1] = fed_text + "  ·  " + petted_text
				var mood: Variant = animal.get("mood")
				next_lines[2] = "心情：%d" % mood if mood is int else "心情：未知"
				var can_collect: Variant = animal.get("can_collect")
				var produce_ready: Variant = animal.get("produce_ready")
				if not can_collect is bool:
					next_lines[3] = "产物状态：未知"
				elif not can_collect:
					next_lines[3] = "暂无可收产物"
				elif not produce_ready is bool or not produce_ready:
					next_lines[3] = "产物状态：未知"
				else:
					var raw_product: Variant = animal.get("product_name")
					var product: String = raw_product if raw_product is String else ""
					next_lines[3] = "产物已准备" + ("：" + product if not product.is_empty() else "")
					if animal.get("quality_name") is String and not product.is_empty():
						var grade := str(animal.quality_name)
						next_lines[3] = "产物已准备　%s%s" % [grade,product]
						if animal.get("pet_quality_name") is String and petted==false:
							next_lines[3] = "%s%s  ·  H 摸摸可升%s" % [grade,product,str(animal.pet_quality_name)]
	if at_machine:
		if left>0:
			if next_lines[0]=="蛋": next_lines[0] = "孵化器"
			next_lines[3] = "破壳后住在牲口棚" if _as_bool(data.get("hatch_in_barn")) else "破壳后住在鸡舍"
		else:
			next_lines[0] = "孵化器"
			next_lines[1] = "拿着一枚蛋，靠近放入。"
			next_lines[3] = "两天后破壳"
	for i: int in range(_husbandry_lines.size()):
		_set_label_text(_husbandry_lines[i], next_lines[i])

func _set_label_text(label: Label, value: String) -> void:
	if label.text != value:
		label.text = value

func _inventory_sig(inventory: Array, hotbar: int, day: int) -> String:
	var parts := PackedStringArray()
	parts.append("%d:%d:%d" % [hotbar, day, inventory.size()])
	for i: int in range(inventory.size()):
		var raw: Variant = inventory[i]
		if not raw is Dictionary:
			continue
		var slot: Dictionary = raw
		var count: int = _as_int(slot.get("count"), 0)
		if count <= 0:
			continue
		parts.append("%d:%d:%d:%d:%d:%d:%d:%s:%d" % [
			i,
			_as_int(slot.get("id"), 0),
			count,
			_as_int(slot.get("day"), 0),
			_as_int(slot.get("quality"), 0),
			1 if _as_bool(slot.get("equipped")) else 0,
			_as_int(slot.get("value"), 0),
			str(slot.get("name", "")),
			_as_int(slot.get("icon"), -1)
		])
	return "|".join(parts)

func _fruit_trees_ready_sig(trees_val: Variant) -> int:
	if not trees_val is Array:
		return 0
	var arr: Array = trees_val as Array
	var sig: int = 0
	var lim: int = mini(arr.size(), 24)
	for ti: int in range(lim):
		var item: Variant = arr[ti]
		if not item is Dictionary:
			continue
		var td: Dictionary = item as Dictionary
		var bits: int = (1 if _as_bool(td.get("fruit_ready")) else 0) | (2 if _as_bool(td.get("sap_ready")) else 0)
		sig = (sig << 2) | bits
	return (sig << 5) | mini(arr.size(), 31)

func _scan_orchard_summary(state: Dictionary) -> Dictionary:
	var ready_trees := 0
	var ready_fruit := 0
	var ready_sap := 0
	var has_nearest := false
	var nearest_pos := Vector2.ZERO
	var nearest_d2 := INF
	var raw_player: Variant = state.get("player")
	var has_player: bool = raw_player is Vector2 and is_finite((raw_player as Vector2).x) and is_finite((raw_player as Vector2).y)
	var player_pos: Vector2 = (raw_player as Vector2) if has_player else Vector2.ZERO
	var trees: Variant = state.get("fruit_trees", [])
	if trees is Array:
		for tree: Variant in trees as Array:
			if not tree is Dictionary:
				continue
			var td: Dictionary = tree as Dictionary
			var fruit_ready: bool = _as_bool(td.get("fruit_ready"))
			var sap_ready: bool = _as_bool(td.get("sap_ready"))
			if not fruit_ready and not sap_ready:
				continue
			ready_trees += 1
			if fruit_ready:
				ready_fruit += 1
			if sap_ready:
				ready_sap += 1
			var raw_pos: Variant = td.get("pos")
			if raw_pos is Vector2:
				var tp: Vector2 = raw_pos as Vector2
				if is_finite(tp.x) and is_finite(tp.y):
					if has_player:
						var d2: float = tp.distance_squared_to(player_pos)
						if is_finite(d2) and (not has_nearest or d2 < nearest_d2):
							has_nearest = true
							nearest_d2 = d2
							nearest_pos = tp
					elif not has_nearest:
						has_nearest = true
						nearest_pos = tp
	var ready_items: int = ready_fruit + ready_sap
	var hint := ""
	if has_nearest:
		var best_name := ""
		var best_pos := Vector2.ZERO
		var best_d2 := INF
		for p: Variant in _as_array(state.get("places")):
			if not p is Dictionary:
				continue
			var pd: Dictionary = p as Dictionary
			var pkey := str(pd.get("key", ""))
			if not ORCHARD_LANDMARK_NAMES.has(pkey):
				continue
			var ppos_raw: Variant = pd.get("pos")
			if ppos_raw is Vector2:
				var ppos: Vector2 = ppos_raw as Vector2
				if is_finite(ppos.x) and is_finite(ppos.y):
					var ld2: float = nearest_pos.distance_squared_to(ppos)
					if is_finite(ld2) and ld2 < best_d2:
						best_d2 = ld2
						best_pos = ppos
						best_name = str(ORCHARD_LANDMARK_NAMES[pkey])
		if best_name.is_empty():
			var geom: Dictionary = _as_dict(state.get("layout_geometry"))
			for lm: Variant in _as_array(geom.get("landmarks")):
				if not lm is Dictionary:
					continue
				var lmd: Dictionary = lm as Dictionary
				var lkey := str(lmd.get("id", ""))
				if not ORCHARD_LANDMARK_NAMES.has(lkey):
					continue
				var lpos_raw: Variant = lmd.get("pos")
				if lpos_raw is Vector2:
					var lpos: Vector2 = lpos_raw as Vector2
					if is_finite(lpos.x) and is_finite(lpos.y):
						var gd2: float = nearest_pos.distance_squared_to(lpos)
						if is_finite(gd2) and gd2 < best_d2:
							best_d2 = gd2
							best_pos = lpos
							best_name = str(ORCHARD_LANDMARK_NAMES[lkey])
		if not best_name.is_empty():
			var delta: Vector2 = nearest_pos - best_pos
			var dir_label := "旁"
			if delta.length_squared() >= 144.0:
				if absf(delta.x) >= absf(delta.y):
					dir_label = "东侧" if delta.x > 0.0 else "西侧"
				else:
					dir_label = "南侧" if delta.y > 0.0 else "北侧"
			hint = best_name + dir_label
	return {
		"ready_trees": ready_trees,
		"ready_fruit": ready_fruit,
		"ready_sap": ready_sap,
		"ready_items": ready_items,
		"nearest": nearest_pos if has_nearest else Vector2.INF,
		"hint": hint,
	}

func _walk_to_orchard() -> void:
	if is_modal_open() or _state.get("scene_key") != "overworld" or not _root.visible: return
	if _as_bool(_state.get("sitting")) or _as_bool(_state.get("in_boat")): return
	# A chip can keep its caption while the nearest tree changes. Resolve
	# it again on release instead of saving a stale position in the button.
	var nearest: Vector2 = _scan_orchard_summary(_state).nearest
	if not nearest.is_finite(): return
	var current := _as_dict(_state.get("prompt"))
	if current.get("kind") == 41 and current.get("pos") == nearest:
		show_message(OrchardPick.hint(_state,current),true)
		return
	command.emit("map_walk", {"pos":nearest,"label":"可收果树"})

func mark_start() -> void:
	var foot: Variant = _state.get("player")
	if foot is Vector2 and _state.get("scene_key")=="overworld":
		_first_steps.begin(foot)

func dismiss_start() -> void:
	if is_instance_valid(_first_steps): _first_steps.dismiss()

func _count_ready_orchard_trees(state: Dictionary) -> int:
	return _as_int(_scan_orchard_summary(state).get("ready_trees"), 0)

func _is_pond_ready(state: Dictionary) -> bool:
	var rewards: Variant = state.get("community_rewards")
	if not rewards is Dictionary: return false
	var ready: Variant = (rewards as Dictionary).get("pond_ready")
	return ready is bool and ready == true

func _scan_world_hud_summary(state: Dictionary) -> Dictionary:
	var scene_key := str(state.get("scene_key", ""))
	var day_val: int = _as_int(state.get("day"), -1)
	var ship_cnt: int = _as_int(state.get("shipping_count"), 0)
	var cart_today: bool = _as_bool(state.get("cart_today"))
	var minute_bucket: int = int(_as_float(state.get("minute"), 0.0) / 10.0)
	var farm_val: Variant = state.get("greenhouse_farm") if scene_key == "greenhouse" else state.get("farm")
	var machines_val: Variant = state.get("machines")
	var hus_val: Variant = state.get("husbandry")
	var plots_val: Variant = state.get("plots")
	var trees_val: Variant = state.get("fruit_trees")
	var rewards_val: Variant = state.get("community_rewards")
	var trees_sig: int = _fruit_trees_ready_sig(trees_val)
	var raw_player: Variant = state.get("player")
	var player_bx: int = -9999
	var player_by: int = -9999
	if raw_player is Vector2:
		var pv: Vector2 = raw_player as Vector2
		if is_finite(pv.x) and is_finite(pv.y):
			player_bx = floori(pv.x / 32.0)
			player_by = floori(pv.y / 32.0)
	var now_msec: int = Time.get_ticks_msec()
	if _world_scan_valid \
			and scene_key == _world_scan_scene \
			and day_val == _world_scan_day \
			and ship_cnt == _world_scan_ship_cnt \
			and cart_today == _world_scan_cart \
			and minute_bucket == _world_scan_minute_bucket \
			and trees_sig == _world_scan_trees_sig \
			and player_bx == _world_scan_player_bx \
			and player_by == _world_scan_player_by \
			and is_same(farm_val, _world_scan_farm_ref) \
			and is_same(machines_val, _world_scan_machines_ref) \
			and is_same(hus_val, _world_scan_hus_ref) \
			and (plots_val == null) == (_world_scan_plots_ref == null) \
			and (trees_val == null) == (_world_scan_trees_ref == null) \
			and (rewards_val == null) == (_world_scan_rewards_ref == null):
		var secondary_same := is_same(plots_val, _world_scan_plots_ref) \
				and is_same(trees_val, _world_scan_trees_ref) \
				and is_same(rewards_val, _world_scan_rewards_ref)
		if secondary_same or (_world_scan_msec >= 0 and now_msec - _world_scan_msec < 250):
			return _world_scan_summary
	var mature := 0
	var dry := 0
	for tile: Variant in _as_array(farm_val):
		if not tile is Dictionary: continue
		var tdict := tile as Dictionary
		var crop: int = _as_int(tdict.get("crop"), 0)
		if crop <= 0: continue
		var watered: bool = _as_bool(tdict.get("watered"))
		var ready_val: Variant = tdict.get("ready")
		var is_ready: bool = (ready_val is bool and ready_val == true) if tdict.has("ready") else (_as_int(tdict.get("stage"), 0) >= _as_int(tdict.get("need"), 1))
		if is_ready:
			mature += 1
		elif not watered:
			dry += 1
	var m_ready := 0
	for m: Variant in _as_array(machines_val):
		if m is Dictionary and _as_bool((m as Dictionary).get("ready")):
			m_ready += 1
	var hus_ready := 0
	var hus: Dictionary = _as_dict(hus_val)
	for a: Variant in _as_array(hus.get("animals")):
		if a is Dictionary and _as_bool((a as Dictionary).get("can_collect")):
			hus_ready += 1
	var plot_ready := 0
	for pl: Variant in _as_array(plots_val):
		if pl is Dictionary and _as_bool((pl as Dictionary).get("occupied")):
			var raw_growth: Variant = (pl as Dictionary).get("growth")
			if (raw_growth is float or raw_growth is int) and is_finite(float(raw_growth)) and float(raw_growth) >= 0.99:
				plot_ready += 1
	var orchard: Dictionary = _scan_orchard_summary(state)
	var orchard_ready_trees: int = _as_int(orchard.get("ready_trees"), 0)
	var orchard_ready_items: int = _as_int(orchard.get("ready_items"), 0)
	var orchard_hint: String = str(orchard.get("hint", ""))
	var pond_ready := _is_pond_ready(state)
	_world_scan_summary = {
		"mature": mature,
		"dry": dry,
		"m_ready": m_ready,
		"hus_ready": hus_ready,
		"plot_ready": plot_ready,
		"orchard_ready": orchard_ready_trees,
		"orchard_ready_trees": orchard_ready_trees,
		"orchard_ready_items": orchard_ready_items,
		"orchard_hint": orchard_hint,
		"orchard_fruit": _as_int(orchard.get("ready_fruit")),
		"orchard_sap": _as_int(orchard.get("ready_sap")),
		"pond_ready": pond_ready,
	}
	_world_scan_valid = true
	_world_scan_scene = scene_key
	_world_scan_day = day_val
	_world_scan_minute_bucket = minute_bucket
	_world_scan_ship_cnt = ship_cnt
	_world_scan_cart = cart_today
	_world_scan_farm_ref = farm_val
	_world_scan_machines_ref = machines_val
	_world_scan_hus_ref = hus_val
	_world_scan_plots_ref = plots_val
	_world_scan_trees_ref = trees_val
	_world_scan_rewards_ref = rewards_val
	_world_scan_msec = now_msec
	_world_scan_player_bx = player_bx
	_world_scan_player_by = player_by
	_world_scan_trees_sig = trees_sig
	return _world_scan_summary

func _collect_status_chips(state: Dictionary, summary: Dictionary = {}) -> Array[Dictionary]:
	var chips: Array[Dictionary] = []
	if str(state.get("scene_key", "")) != "overworld":
		return chips
	var feast := str(state.get("festival_name",""))
	if not feast.is_empty():
		var opening := "已领节礼" if _as_bool(state.get("festival_claimed")) else "可领节礼" if _as_bool(state.get("festival_open")) else "16:00 开场"
		var missing := _as_int(state.get("festival_missing_slots"))
		if missing > 0: opening = "还缺 %d 格" % missing
		chips.append({"text":feast+" · "+opening,"stroke":GOLD})
	if _as_bool(state.get("cart_today")) and chips.size() < 2:
		chips.append({"text": "货郎在村口", "stroke": RUST})
	var ship_cnt := _as_int(state.get("shipping_count"), 0)
	if ship_cnt > 0 and chips.size() < 2:
		chips.append({"text": "出货箱 %d 件" % ship_cnt, "stroke": GOLD})
	var scan: Dictionary = summary if not summary.is_empty() else _scan_world_hud_summary(state)
	var m_ready := _as_int(scan.get("m_ready"), 0)
	if m_ready > 0 and chips.size() < 2:
		chips.append({"text": "成品 %d 件" % m_ready, "stroke": Color("4a8a44")})
	var orchard_ready_items := _as_int(scan.get("orchard_ready_items"), _as_int(scan.get("orchard_ready"), 0))
	if orchard_ready_items > 0 and chips.size() < 2:
		var walkable := not _as_bool(state.get("in_boat"))
		var caption := "去果树 · 可采 %d 次" if walkable else "果树可采 %d 次"
		chips.append({"text": caption % orchard_ready_items, "orchard": walkable, "stroke": Color("d67a32")})
	if _as_bool(scan.get("pond_ready")) and chips.size() < 2:
		chips.append({"text": "鱼塘可收", "stroke": Color("3b8ea5")})
	return chips

# Use the core's full serving plus the live gauges. The inventory can be
# cached across many stamina changes, so don't cache the possible gain on it.
func _food_gain(hand: Dictionary) -> String:
	var energy := mini(_as_int(hand.get("stamina")), 100)
	var life := _as_int(hand.get("hp"))
	var extra := _as_int(hand.get("max_hp_gain"))
	var now := _as_float(_state.get("stamina"), 0.0)
	var current := _as_float(_state.get("hp"), 100.0)
	var ceiling := _as_float(_state.get("hp_max"), 100.0)
	var gain := minf(energy, maxf(0, 100.0 - now))
	var healed := minf(life, maxf(0, ceiling + extra - current))
	var lines := PackedStringArray()
	if gain > 0: lines.append("力气" + _serving_amount(gain))
	if healed > 0: lines.append("气血" + _serving_amount(healed))
	if extra > 0: lines.append("气血上限 +%d" % extra)
	var effect := _as_int(hand.get("food_buff"))
	var days := _as_int(hand.get("food_buff_days"))
	if effect > 0 and days > 0:
		var old := _as_int(_state.get("food_buff"))
		if effect != old or days > _as_int(_state.get("food_buff_days")):
			var change := "改为" if old > 0 and old != effect else ""
			lines.append("%s%s %d天" % [change, hand.get("food_buff_name", "食效"), days])
	return "  ·  ".join(lines)

func _serving_amount(value: float) -> String:
	if value < 0.1: return "恢复不足 0.1"
	return " +%d" % roundi(value) if is_equal_approx(roundf(value), value) else " +%.1f" % value

func _format_hotbar_hand(hand: Dictionary) -> String:
	var cnt := _as_int(hand.get("count"), 0)
	if cnt <= 0: return "手中空着"
	var n := str(hand.get("name", ""))
	var stam := _as_int(hand.get("stamina"), 0)
	if stam > 0:
		var gain := _food_gain(hand)
		return n + "  ·  留着路上吃" if gain.is_empty() else "%s  ·  F 食用  ·  %s" % [n, gain]
	var val := _as_int(hand.get("value"), 0)
	if val > 0: return "%s  ·  单价 %d金" % [n, val]
	if cnt > 1: return "%s  × %d" % [n, cnt]
	return n

func _mine_zone_label(scene_key: String, floor_num: int) -> String:
	if scene_key == "skull": return "荒漠深穴"
	if floor_num <= 40: return "海蚀浅层"
	if floor_num <= 80: return "霜晶寒层"
	return "熔岩深层"

func _mine_hp_bar_tier(hp: float, hp_max: float) -> int:
	var ratio := clampf(hp / maxf(1.0, hp_max), 0.0, 1.0)
	if ratio < 0.30: return 3
	if ratio < 0.60: return 2
	return 1

func refresh(state: Dictionary) -> void:
	_state = state
	if not is_instance_valid(_root):
		return
	if _first_steps.visible: _first_steps.follow(state)
	var farm: Dictionary = _as_dict(state.get("farm_focus"))
	var machine: Dictionary = _as_dict(state.get("machine_focus"))
	var mine: Dictionary = _as_dict(state.get("mine"))
	var herd: Dictionary = _as_dict(state.get("husbandry"))
	if _modal != "restart" and _progress_guard_kind != "startup" and state.has("farm_layout"):
		var layout_count := _farm_layout_entries().size()
		if layout_count > 0:
			_farm_layout_choice = clampi(_as_int(state.get("farm_layout"), _farm_layout_choice), 0, layout_count - 1)
	_pasture_entry.visible = (_as_bool(herd.get("near_gate")) or _as_bool(herd.get("available")) or _as_bool(herd.get("can_release_animals")) or _as_bool(herd.get("can_bring_in_animals"))) and not is_modal_open()
	if is_instance_valid(_skills_badge):
		var p_skill: int = _as_int(state.get("pending_profession_skill"), -1)
		var p_tier: int = _as_int(state.get("pending_profession_tier"), 0)
		_skills_badge.visible = p_skill >= 0 and not is_modal_open()
		if _skills_badge.visible:
			_skills_badge.text = "P  %d级专精待选" % p_tier
	if _modal == "animals" and is_instance_valid(_animal_release): _update_animal_buttons()
	_refresh_husbandry(herd, not farm.is_empty() or not machine.is_empty() or not mine.is_empty())
	var prev_farm_vis := _farm_panel.visible
	var prev_farm_name := _farm_name.text
	var prev_farm_growth := _farm_growth.text
	var prev_farm_hint := _farm_hint.text
	var prev_farm_prog_vis := _farm_progress.visible
	_farm_panel.visible = (not farm.is_empty() or not machine.is_empty() or not mine.is_empty()) and not is_modal_open()
	var scene_key := str(state.get("scene_key", "overworld"))
	if not _last_hud_scene.is_empty() and scene_key != _last_hud_scene:
		_money_delta_age = 99.0
		if is_instance_valid(_money_delta_label):
			_money_delta_label.visible = false
		_farm_panel_dirty = true
	_last_hud_scene = scene_key
	var hp_val: float = _as_float(state.get("hp"), 0.0)
	var hp_max_val: float = maxf(1.0, _as_float(state.get("hp_max"), 100.0))
	var mine_style := _mine_hp_bar_tier(hp_val, hp_max_val) if not mine.is_empty() else 0
	if mine_style != _farm_progress_mine_style:
		_farm_progress_mine_style = mine_style
		_farm_name.add_theme_font_size_override("font_size", 24 if mine.is_empty() else 16)
		var bar_col := IslandUI.MINT if mine_style == 0 else (Color("85dabb") if mine_style == 1 else (IslandUI.HONEY if mine_style == 2 else Color("ff8762")))
		_farm_progress.add_theme_stylebox_override("fill", _box(bar_col))
	if not farm.is_empty():
		var crop_id: int = _as_int(farm.get("crop"), 0)
		var ready: bool = _as_bool(farm.get("ready"))
		var greenhouse: bool = str(farm.get("domain", "")) == "greenhouse" or str(state.get("scene_key", "")) == "greenhouse"
		if greenhouse:
			_set_label_text(_farm_name, "暖棚菜畦" + (" · " + str(farm.get("name", "")) if crop_id > 0 else ""))
		else:
			_set_label_text(_farm_name, str(farm.get("name","")) if crop_id>0 else "外婆的菜畦")
		_farm_progress.visible = crop_id>0
		_farm_progress.max_value = maxi(1, _as_int(farm.get("need"), 1))
		_farm_progress.value = _farm_progress.max_value if ready else _as_int(farm.get("stage"), 0)
		if crop_id>0:
			_set_label_text(_farm_growth, "可以收获了" if ready else "生长 %d / %d 天" % [_as_int(farm.get("stage"), 0), _as_int(farm.get("need"), 1)])
		elif not _as_bool(farm.get("tilled")):
			_set_label_text(_farm_growth, "荒地 · E 翻土")
		else:
			var planting := str(farm.get("plant_name",""))
			_set_label_text(_farm_growth, "备种 · "+planting if not planting.is_empty() else "需要种子")
		var soil: String = "生长更快" if _as_bool(farm.get("speed_gro")) else "已施肥" if _as_bool(farm.get("fertilized")) else "普通土"
		var water: String = "今日已浇水" if _as_bool(farm.get("watered")) else "今日未浇水"
		var hint_text: String = water + "  ·  " + soil + "\nE " + str(farm.get("verb", "互动")) + "   Tab 选择手持种苗或农具"
		if crop_id==0 and _as_bool(farm.get("tilled")) and not _as_bool(farm.get("plant_allowed")):
			hint_text += "\n货郎到访时可补货。" if str(farm.get("plant_name","")).is_empty() else "\n这一季不适合当前种苗。"
		_set_label_text(_farm_hint, hint_text)
	elif not machine.is_empty():
		_set_label_text(_farm_name, str(machine.get("name","机具")))
		_farm_progress.visible = false
		if _as_bool(machine.get("plan")):
			_set_label_text(_farm_growth, "E 看建造图")
			_set_label_text(_farm_hint, "看看需要哪些材料。\n在家里的工作台做好，再带来放下。")
		elif _as_bool(machine.get("placing")):
			_set_label_text(_farm_growth, "E 放在这里")
			_set_label_text(_farm_hint, "竹筐里带着这台机具。\n放下后再带着原料来看看。")
		elif _as_bool(machine.get("ready")):
			_set_label_text(_farm_growth, "E 收取成品")
			_set_label_text(_farm_hint, str(machine.get("output_name",""))+"已经做好了。\n先给竹筐留一个位置。")
		elif _as_int(machine.get("output"), 0) > 0:
			_set_label_text(_farm_growth, "还需 %d 天" % _as_int(machine.get("days_left"), 0))
			_set_label_text(_farm_hint, str(machine.get("output_name",""))+"正在慢慢做好。\n天亮后再来，不会覆盖已有原料。")
		else:
			_set_label_text(_farm_growth, "空着 · E 动手")
			_set_label_text(_farm_hint, "酿酒桶与制罐机：先手持水果或作物。\n蜂箱、树液和蘑菇箱会随日子产出。")
	elif not mine.is_empty():
		var floor_num: int = _as_int(mine.get("floor"), 1)
		var mine_name := "深穴" if scene_key == "skull" else "潮窟"
		_set_label_text(_farm_name, "%s · 第 %d 层（%s）" % [mine_name, floor_num, _mine_zone_label(scene_key, floor_num)])
		_set_label_text(_farm_growth, "生命 %d / %d" % [maxi(0, roundi(hp_val)), roundi(hp_max_val)])
		_farm_progress.visible = true
		_farm_progress.max_value = hp_max_val
		_farm_progress.value = hp_val
		if not _mine_hp_active or _display_hp < 0.0:
			_display_hp = hp_val
		_mine_hp_active = true
		_target_hp = hp_val
		_target_hp_max = hp_max_val
		var live_mobs := 0
		var mobs: Array = _as_array(mine.get("mobs"))
		for m: Variant in mobs:
			if not m is Dictionary: continue
			if _as_bool((m as Dictionary).get("dead")): continue
			if _as_bool((m as Dictionary).get("fled")): continue
			live_mobs += 1
		var lines: Array[String] = ["装备 · %s   ·   当前敌人 %d" % [str(mine.get("weapon_name", "木杆")), live_mobs]]
		if scene_key != "skull":
			var elev: int = _as_int(mine.get("elevator"), 0)
			if floor_num % 5 == 0:
				lines.append("本层为电梯层（已达 %d 层）" % elev)
			else:
				lines.append("电梯已达 %d 层 · 下阶第 %d 层" % [elev, ((floor_num / 5) + 1) * 5])
		lines.append("E 敲矿 / 攻击   R 装备当前手持   看到蓄力标记请避让")
		_set_label_text(_farm_hint, "\n".join(lines))
	else:
		_set_label_text(_farm_name, "")
	if mine.is_empty():
		_mine_hp_active = false
		_display_hp = -1.0
	if _farm_panel.visible:
		if _farm_panel_dirty or not prev_farm_vis or _farm_name.text != prev_farm_name or _farm_growth.text != prev_farm_growth or _farm_hint.text != prev_farm_hint or _farm_progress.visible != prev_farm_prog_vis:
			_farm_panel_dirty = false
			_farm_panel.size = Vector2(288, 0)
	_set_label_text(_date, str(state.get("clock", "")))
	var weather_str := str(state.get("weather", ""))
	_set_label_text(_weather, weather_str)
	if is_instance_valid(_season_crest):
		var s_key := _season_crest_key(state)
		if s_key != _last_season_crest_key:
			_last_season_crest_key = s_key
			var stex: Texture2D = _polish_tex(s_key, 24)
			_season_crest.texture = stex
			_season_crest.visible = stex != null
	if is_instance_valid(_weather_crest):
		var w_key := _weather_crest_key(weather_str)
		if w_key != _last_weather_crest_key:
			_last_weather_crest_key = w_key
			var wtex: Texture2D = _polish_tex(w_key, 20)
			_weather_crest.texture = wtex
			_weather_crest.visible = wtex != null
	var flats_ok := _as_bool(state.get("flats_walkable")) and not TideNotes.surge(state)
	_set_label_text(_tide, TideNotes.phase(state))
	_tide_bar.value = clampf(_as_float(state.get("tide_height"), 0.0), 0.0, 1.0)
	_refresh_tide_meta(state, flats_ok)
	var money_val: int = _as_int(state.get("money"), 0)
	if state.has("money"):
		if _money_initialized and money_val != _last_money:
			var diff_m: int = money_val - _last_money
			_trigger_money_delta(diff_m)
		_last_money = money_val
		_money_initialized = true
	_set_label_text(_money, ("零钱  %d 金" if money_val < 100000 else "%d 金") % money_val)
	var stamina: float = clampf(_as_float(state.get("stamina"), 0.0), 0.0, 100.0)
	_set_label_text(_energy, "力气  %d" % roundi(stamina))
	_energy_bar.value = stamina
	if _display_stamina < 0.0:
		_display_stamina = stamina
	_target_stamina = stamina
	var tier := 2 if stamina < 25.0 else 1 if stamina < 55.0 else 0
	if tier != _energy_bar_low_style:
		_energy_bar_low_style = tier
		_energy_bar.add_theme_stylebox_override("fill", _box(IslandUI.PEACH if tier == 2 else IslandUI.HONEY if tier == 1 else IslandUI.MINT))
	var scene_label := str(state.get("scene_name", ""))
	_set_label_text(_scene_name, scene_label)
	if is_instance_valid(_scene_pill):
		_scene_pill.visible = not scene_label.is_empty()
	if is_instance_valid(_buff_pill):
		var b_id: int = _as_int(state.get("food_buff"), 0)
		var b_name := str(state.get("food_buff_name", ""))
		var b_days: int = _as_int(state.get("food_buff_days"), 0)
		_buff_pill.visible = b_id > 0 and not b_name.is_empty() and not is_modal_open()
		if _buff_pill.visible:
			_set_label_text(_buff_label, "食效 · %s (%d天)" % [b_name, maxi(1, b_days)])
			_buff_pill.reset_size()
	var world_summary: Dictionary = {}
	var modal_open := is_modal_open()
	var need_world_scan := (not modal_open and _progress_guard_kind.is_empty()) and (is_instance_valid(_status_chips_row) or (_objective_enabled and is_instance_valid(_objective_panel)))
	if need_world_scan:
		world_summary = _scan_world_hud_summary(state)
	var prompt: Dictionary = _as_dict(state.get("prompt"))
	var prompt_title := str(prompt.get("title", ""))
	_prompt.visible = not prompt_title.is_empty() and not modal_open
	var at_bin: bool = prompt.get("kind") == 21 and shipping_book_available
	if _shipping_hint.visible != at_bin:
		_shipping_hint.visible = at_bin
		_layout_prompt_text()
	_prompt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if at_bin else Control.CURSOR_ARROW
	_prompt.tooltip_text = "点击打开出货簿，装箱或取回" if at_bin else ""
	var action_hint := "E %s · %s" % [str(prompt.get("verb", "互动")), prompt_title]
	if prompt.get("kind") == 21:  # ShippingBin
		var held := _as_array(state.get("inventory"))
		var selection := _as_int(state.get("hotbar"), -1)
		var item := _as_dict(held[selection]) if selection >= 0 and selection < held.size() else {}
		var count := _as_int(item.get("count"))
		if count <= 0:
			action_hint = "出货箱 · Tab 选手持物品"
		elif count == 1:
			action_hint = "E 出货 · %s × 1" % item.get("name", "")
		else:
			var verb := "选数量" if shipping_quantity_available else "整组出货"
			action_hint = "E %s · %s × %d" % [verb, item.get("name", ""), count]
		if at_bin:
			var used := _as_int(state.get("shipping_used"))
			var capacity := _as_int(state.get("shipping_capacity"))
			if count <= 0: action_hint = "E 打开出货簿"
			if used >= capacity: action_hint = "出货箱已满 · 可取回或叠放"
			_set_label_text(_shipping_hint, "B 理货  ·  已用 %d / %d 格" % [used, capacity])
	elif prompt.get("kind") == 9 and _as_bool(state.get("sitting")):
		action_hint = "E 起身  ·  V 留影"
		if telescope_available: action_hint="E 起身  ·  V 留影  ·  Y 望远镜"
	elif prompt.get("kind") == 22:
		var missing := _as_int(state.get("festival_missing_slots"))
		if _as_bool(state.get("festival_claimed")): action_hint = prompt_title + " · 节礼已收下"
		elif missing > 0: action_hint = "%s · 先腾 %d 格" % [prompt_title, missing]
		elif _as_bool(state.get("festival_open")): action_hint = "E 领节礼 · " + prompt_title
		else: action_hint = prompt_title + " · 16:00 开场"
	elif prompt.get("kind") == 41:
		action_hint = OrchardPick.hint(state,prompt)
	elif prompt.get("kind") == 47:  # CarpenterDesk
		action_hint = "E 选木材 · 木料架" if prompt.get("index") == 1 else "E 看图纸 · 木工桌"
	elif prompt.get("kind") == 20 and prompt_title == "门":
		action_hint = "E 出门"
	elif prompt.get("kind") == 13:
		action_hint = "E 看收购价 · 渔具铺"
	elif prompt.get("kind") == 48:
		action_hint = "E 看鲜货收购价"
	elif prompt.get("kind") == TideNotes.ROCK and str(prompt.get("verb", "")) == "已找过":
		action_hint = "礁石已归位 · T 看潮笺"
	_set_label_text(_prompt_text, action_hint)
	_refresh_precast(state)
	_refresh_objectives(state, world_summary)
	_south_hud.follow(self, state)
	_position_world_prompt(state)
	var inventory: Array = _as_array(state.get("inventory"))
	var hotbar_sel: int = _as_int(state.get("hotbar"), 0)
	var inv_day: int = _as_int(state.get("day"), 0)
	# Fast-path: Bridge reuses the same Array reference when inventory is unchanged.
	if not (_inventory_signature != "" and is_same(inventory, _last_inv_ref) and hotbar_sel == _last_inv_hotbar and inv_day == _last_inv_day):
		_last_inv_ref = inventory
		_last_inv_hotbar = hotbar_sel
		_last_inv_day = inv_day
		var signature := _inventory_sig(inventory, hotbar_sel, inv_day)
		if signature != _inventory_signature:
			_inventory_signature = signature
			for index: int in range(_hotbar.size()):
				var item: Dictionary = _as_dict(inventory[index]) if index < inventory.size() else {}
				_fill_slot(_hotbar[index], item, index, index == hotbar_sel, true)
			if _modal == "bag":
				_refresh_bag()
	var hand: Dictionary = _as_dict(inventory[hotbar_sel]) if hotbar_sel >= 0 and hotbar_sel < inventory.size() else {}
	_set_label_text(_hotbar_names, _format_hotbar_hand(hand))
	if _modal == "bag" and is_instance_valid(_bag_count):
		_bag_count.text = "%d / 24 格    零钱 %d 金" % [_used_slots(), _as_int(state.get("money"), 0)]
		_sync_bag_sell_buttons()
	if _modal == "seeds":
		var money_now: int = _as_int(state.get("money"), 0)
		if is_instance_valid(_seed_gold_pill):
			_seed_gold_pill.text = "零钱 %d 金" % money_now
		if is_instance_valid(_seed_price_label):
			_seed_price_label.text = "%d 金 / 粒    随身零钱 %d 金" % [_seed_price, money_now]
		if is_instance_valid(_seed_buy_button) and money_now < _seed_price:
			_seed_buy_button.disabled = true
	if _modal == "trade" and is_instance_valid(_trade_summary):
		var trade_money := _as_int(state.get("money"), 0)
		if is_instance_valid(_trade_gold_label):
			_trade_gold_label.text = "零钱 %d 金" % trade_money
		var current_kind := _as_int(state.get("trade_kind"), -1)
		if current_kind != _trade_context_kind:
			_trade_result.clear()
			_trade_context_kind = current_kind
			if is_instance_valid(_trade_fish_button):
				_trade_fish_button.disabled = current_kind != 0
			if is_instance_valid(_trade_goods_button):
				_trade_goods_button.disabled = current_kind != 1
			var focused_trade := get_viewport().gui_get_focus_owner()
			if focused_trade is Button and (focused_trade as Button).disabled and is_instance_valid(_trade_back_button):
				_trade_back_button.grab_focus()
		var is_zhen := current_kind == 0
		var description := "渔具铺柜台可售卖物资。\n随身物品  %d / 24 格\n零钱  %d 金" % [_used_slots(), trade_money]
		if is_zhen:
			var lines: Array[String] = ["阿珍的收购 · 随身 %d / 24 格 · 零钱 %d 金" % [_used_slots(), trade_money]]
			for item: Variant in inventory:
				if not (item is Dictionary) or _as_int((item as Dictionary).get("count"), 0) <= 0: continue
				var status := str((item as Dictionary).get("zhen_sale_status", ""))
				if status == "empty": continue
				var explanation := str((item as Dictionary).get("zhen_sale_text", "")) if status in ["accepted", "not_bought", "not_fresh"] else ""
				if explanation.is_empty(): explanation = "收购情况暂不可用"
				lines.append("%s × %d：%s" % [str((item as Dictionary).get("name", "物品")), _as_int((item as Dictionary).get("count"), 0), explanation])
			if lines.size() == 1: lines.append("竹筐里没有物品。")
			description = "\n".join(lines)
		var result_lines: Array[String] = []
		var message: Variant = _trade_result.get("message")
		if message is String and not (message as String).is_empty(): result_lines.append(message as String)
		var facts: Array[String] = []
		for raw_pair: Variant in TRADE_RESULT_FIELDS:
			var pair: Array = raw_pair as Array
			var value: Variant = _trade_result.get(pair[0])
			if value is int and (value as int) >= 0:
				var fact := "%s %d %s" % [str(pair[1]), value as int, str(pair[2])]
				if current_kind == 0 and str(pair[0]) == "not_bought_count": fact += "（随身物品中）"
				facts.append(fact)
		if not facts.is_empty(): result_lines.append("\n".join(facts))
		if not result_lines.is_empty(): description = "本次交易\n" + "\n".join(result_lines) + "\n\n" + description
		if _trade_summary.text != description:
			_trade_summary.text = description
			_trade_scroll.scroll_vertical = 0
		_trade_scroll_hint.visible = is_zhen or not result_lines.is_empty()
	if _modal == "geode" and is_instance_valid(_geode_gold_pill):
		_set_label_text(_geode_gold_pill, "零钱 %d 金" % _as_int(state.get("money"), 0))
	if _modal == "map" and is_instance_valid(_map_view):
		_map_view.set_state(state)
		if is_instance_valid(_map_legend):
			var legend_text := _format_map_tide_legend(state)
			if _map_legend.text != legend_text:
				_map_legend.text = legend_text
				_map_legend.tooltip_text = _format_tide_tooltip(state)
	if _modal == "pause":
		if is_instance_valid(_load_button):
			_load_button.disabled = not _as_bool(state.get("has_save"))
		if is_instance_valid(_autosave_button):
			_autosave_button.text = _morning_autosave_label()
		if is_instance_valid(_pause_snap_label):
			var clock_str := str(state.get("clock", ""))
			var used_val := _used_slots()
			_pause_snap_label.text = "%s  ·  %d 金  ·  竹筐 %d/24" % [clock_str, money_val, used_val] if not clock_str.is_empty() else "零钱 %d 金  ·  竹筐 %d/24" % [money_val, used_val]

func _used_slots() -> int:
	var used := 0
	for raw_item: Variant in _as_array(_state.get("inventory")):
		if raw_item is Dictionary and _as_int((raw_item as Dictionary).get("count"), 0) > 0:
			used += 1
	return used

func _clear_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _create_slot_widgets(button: Button, index: int, compact: bool) -> Dictionary:
	button.add_theme_stylebox_override("hover", _island.frame("key_glow",4,4))
	button.add_theme_stylebox_override("pressed", _island.frame("focus",4,4))
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.visible = false
	_place(picture, button, Vector2(7, 10) if compact else Vector2(15, 9), Vector2(36, 36) if compact else Vector2(56, 49))
	var count := _label("", 12, INK)
	count.add_theme_color_override("font_shadow_color", PAPER_LIGHT)
	count.add_theme_constant_override("shadow_offset_x", 1)
	count.add_theme_constant_override("shadow_offset_y", 1)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count.visible = false
	if compact: _body_copy(count, 15)
	_place(count, button, Vector2(8, 33) if compact else Vector2(39, 52), Vector2(36, 21) if compact else Vector2(38, 32))
	var quality := _label("★", 12 if compact else 16, GOLD)
	quality.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quality.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quality.add_theme_color_override("font_shadow_color", Color("1a0e06"))
	quality.add_theme_constant_override("shadow_offset_x", 1)
	quality.add_theme_constant_override("shadow_offset_y", 1)
	quality.visible = false
	_place(quality, button, Vector2(4, 37) if compact else Vector2(8, 60), Vector2(18, 16) if compact else Vector2(22, 18))
	var accent: Panel = null
	if compact:
		accent = Panel.new()
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		accent.add_theme_stylebox_override("panel", _flat_box(GOLD.lightened(0.24), INK, 1, 1, 2, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
		accent.visible = false
		_place(accent, button, Vector2(16, 1), Vector2(18, 5))
	var number: Label = null
	if not compact:
		_body_copy(quality)
		quality.position = Vector2(6,57)
		quality.size = Vector2(24,23)
	if index < 9:
		number = _label(str(index + 1), 11 if compact else 13, MUTED)
		_body_copy(number, 14)
		_place(number, button, Vector2(5, 0), Vector2(16, 20))
	var widgets: Dictionary = {
		"icon": picture,
		"date": null if compact else CatchLabel.make(self,button,23,1,59),
		"count": count,
		"quality": quality,
		"accent": accent,
		"number": number,
		"selected": -1,
		"count_size": -1,
		"quality_tier": -1,
		"sig": "",
	}
	button.set_meta("slot_widgets", widgets)
	return widgets

func _format_slot_tooltip(item: Dictionary, filled: bool) -> String:
	if not filled:
		return "空格"
	var item_name := str(item.get("name", "空格"))
	var cnt := _as_int(item.get("count"), 0)
	var q := _as_int(item.get("quality"), 0)
	var qname := str(item.get("quality_name", ""))
	var headline := item_name
	if q > 0 and not qname.is_empty():
		headline += "（%s）" % qname
	if cnt > 1:
		headline += " × %d" % cnt
	var details: Array[String] = []
	var when := CatchLabel.date(item)
	if not when.is_empty(): headline += "  ·  " + when
	var unit_val := _as_int(item.get("value"), 0)
	if unit_val > 0:
		details.append("单价 %d 金" % unit_val)
		if cnt > 1:
			details.append("整叠 %d 金" % (unit_val * cnt))
	var stam := _as_int(item.get("stamina"), 0)
	if stam > 0:
		details.append("恢复 +%d 力气" % stam)
	var tip := headline if details.is_empty() else headline + "\n" + " · ".join(details)
	var forecast := CatchLabel.forecast(item)
	if not forecast.is_empty(): tip += "\n" + forecast
	return tip

func _fill_slot(button: Button, item: Dictionary, index: int, selected: bool, compact: bool) -> void:
	var widgets: Dictionary = button.get_meta("slot_widgets") as Dictionary if button.has_meta("slot_widgets") and button.get_meta("slot_widgets") is Dictionary else _create_slot_widgets(button, index, compact)
	var cnt := _as_int(item.get("count"), 0)
	var filled := cnt > 0
	var icon_id := _as_int(item.get("icon"), -1)
	var q := _as_int(item.get("quality"), 0)
	var item_name := str(item.get("name", "空格"))
	var qname := str(item.get("quality_name", ""))
	var unit_val := _as_int(item.get("value"), 0)
	var stam := _as_int(item.get("stamina"), 0)
	var sel_i := 1 if selected else 0
	var sig := "%d|%d|%d|%d|%d|%s|%s|%d|%d" % [sel_i, 1 if filled else 0, cnt, icon_id, q, item_name, qname, unit_val, stam]
	if item.has("catch_age"): sig += "|%d|%d" % [item.catch_age,item.get("kept_value",0)]
	if str(widgets.get("sig", "")) == sig:
		return
	widgets["sig"] = sig
	if sel_i != _as_int(widgets.get("selected"), -1):
		widgets["selected"] = sel_i
		button.add_theme_stylebox_override("normal", _island.frame("focus" if selected else ("slot" if compact else "tile"),4,4))
		var accent_v: Variant = widgets.get("accent")
		if accent_v is Control:
			(accent_v as Control).visible = selected and compact
		var number_v: Variant = widgets.get("number")
		if number_v is Label:
			(number_v as Label).add_theme_color_override("font_color", ACCENT if selected else MUTED)
	button.tooltip_text = _format_slot_tooltip(item, filled)
	var picture: TextureRect = widgets["icon"] as TextureRect
	if not compact:
		CatchLabel.fill(widgets.date, item)
		picture.position.y = 22 if widgets.date.visible else 9
		picture.size.y = 39 if widgets.date.visible else 49
	var count_lbl: Label = widgets["count"] as Label
	var quality_lbl: Label = widgets["quality"] as Label
	if filled:
		var texture: Texture2D = _icon(icon_id)
		picture.texture = texture
		picture.visible = texture != null
		var count_text := str(cnt)
		var count_size := 12 if compact or count_text.length() > 3 else 24
		if count_size != _as_int(widgets.get("count_size"), -1):
			widgets["count_size"] = count_size
			count_lbl.add_theme_font_size_override("font_size", 15 if compact else _pixel_font_size(count_size))
		_set_label_text(count_lbl, count_text)
		count_lbl.visible = true
		if q > 0:
			if q != _as_int(widgets.get("quality_tier"), -1):
				widgets["quality_tier"] = q
				quality_lbl.add_theme_color_override("font_color", Color("e6f0f8") if q == 1 else Color("d8b2ff") if q == 3 else Color("ffd866"))
				if not compact: CatchLabel.grade(quality_lbl,q)
				quality_lbl.add_theme_stylebox_override("normal", _quality_pill_style(q))
			quality_lbl.visible = true
		else:
			quality_lbl.visible = false
	else:
		picture.texture = null
		picture.visible = false
		_set_label_text(count_lbl, "")
		count_lbl.visible = false
		quality_lbl.visible = false

func _icon(id: int) -> Texture2D:
	if _icons.is_valid() and id >= 0:
		return _icons.call(id) as Texture2D
	return null

func _celebration_safe_y() -> float:
	var cel_y := 108.0
	if is_instance_valid(_buff_pill) and _buff_pill.visible:
		var bh := maxf(_buff_pill.size.y, _buff_pill.get_combined_minimum_size().y)
		cel_y = maxf(cel_y, _buff_pill.position.y + bh + 6.0)
	if is_instance_valid(_status_chips_row) and _status_chips_row.visible:
		var sh := maxf(_status_chips_row.size.y, _status_chips_row.get_combined_minimum_size().y)
		cel_y = maxf(cel_y, _status_chips_row.position.y + sh + 6.0)
	return cel_y

func show_celebration(title: String, detail: String = "") -> void:
	if title.is_empty() or not is_instance_valid(_celebration_panel):
		return
	_celebration_title.text = title
	_celebration_detail.text = detail
	_celebration_detail.visible = not detail.is_empty()
	_celebration_age = 0.0
	_celebration_panel.position.y = _celebration_safe_y()
	_celebration_panel.visible = _progress_guard_kind.is_empty()
	_celebration_panel.modulate.a = 1.0

func _low_tide_countdown_minutes(state: Dictionary) -> int:
	if not state.has("next_low_tide_minute") or not state.has("minute"):
		return -1
	var next_low: int = TideNotes.next_minute(state)
	if next_low < 0 or next_low >= 1440:
		return -1
	var cur_min: float = _as_float(state.get("minute"), -1.0)
	if cur_min < 0.0 or cur_min > 1440.0:
		return -1
	var diff_min: int = next_low - int(floorf(cur_min))
	if diff_min < 0:
		diff_min += 1440
	if diff_min <= 0 or diff_min >= 1440:
		return -1
	return diff_min

func _format_low_tide_countdown(diff_min: int, verbose: bool = false) -> String:
	if diff_min <= 0 or diff_min >= 1440:
		return ""
	var hrs: int = diff_min / 60
	var rem: int = diff_min % 60
	if verbose:
		if hrs <= 0:
			return "约 %d 分钟后" % rem
		if rem >= 5:
			return "约 %d 小时 %d 分钟后" % [hrs, rem]
		return "约 %d 小时后" % hrs
	if hrs <= 0:
		return "约%d分" % rem
	return "约%dh%dm" % [hrs, rem] if rem >= 15 else "约%dh" % hrs

func _format_tide_tooltip(state: Dictionary) -> String:
	var lines: Array[String] = []
	var hint := TideNotes.hint(state)
	if not hint.is_empty():
		lines.append(hint)
	if state.has("tide_height"):
		var th_pct: int = roundi(clampf(_as_float(state.get("tide_height"), 0.0), 0.0, 1.0) * 100.0)
		lines.append("当前潮位：%d%%" % th_pct)
	if not _as_bool(state.get("flats_walkable")) and not TideNotes.surge(state):
		var cd_verbose: String = _format_low_tide_countdown(_low_tide_countdown_minutes(state), true)
		if not cd_verbose.is_empty():
			lines.append("距离下次低潮：%s" % cd_verbose)
	if state.has("ecology_percent") or state.has("ecology"):
		var eco_pct := _as_int(state.get("ecology_percent"), roundi(clampf(_as_float(state.get("ecology"), 0.72), 0.0, 1.0) * 100.0))
		var eco_grade := str(state.get("ecology_grade", ""))
		lines.append("滩涂生态：%d%%%s" % [eco_pct, ("（" + eco_grade + "）") if not eco_grade.is_empty() else ""])
	var fc := _as_array(state.get("tide_forecast"))
	if not fc.is_empty():
		lines.append("未来三日低潮预报：")
		for raw_item: Variant in fc:
			if not (raw_item is Dictionary):
				continue
			var item := raw_item as Dictionary
			var lbl := str(item.get("label", ""))
			if lbl.is_empty():
				lbl = str(item.get("time_text", ""))
			if not lbl.is_empty():
				var suffix := "  ★天文大潮" if _as_bool(item.get("is_spring_tide")) else ""
				if TideNotes.elapsed(item, state): suffix += "  已过"
				lines.append("  · " + lbl + suffix)
	return "\n".join(lines)

func _format_map_tide_legend(state: Dictionary) -> String:
	# Show the next accessible time below the chart. Three daily minima
	# remain on the map itself, including a clearly marked elapsed ebb.
	var parts := PackedStringArray()
	var days := _as_array(state.get("tide_forecast"))
	if not days.is_empty() and days[0] is Dictionary:
		var passed := TideNotes.elapsed(days[0],state)
		var next := TideNotes.next_low(state)
		var forecast := "三日低潮各标一场"
		if passed: forecast += "  ·  今日已过"
		if not next.is_empty(): forecast += "  ·  下次低潮 " + next
		parts.append(forecast)
	if state.has("ecology_percent") or state.has("ecology"):
		var eco := _as_int(state.get("ecology_percent"), roundi(clampf(_as_float(state.get("ecology"), 0.72),0.0,1.0)*100.0))
		parts.append("滩涂生态 %d%%" % eco)
	if TideNotes.surge(state):
		parts.append("风浪太大，留在岸上")
	elif TideNotes.rising(state) and not TideNotes.early_rise(state):
		parts.append("潮水回来了，往岸边走")
	elif TideNotes.ready(state):
		var stones := 0
		var open := 0
		for r: Variant in _as_array(state.get("rocks")):
			if not r is Dictionary or not r.get("pos") is Vector2 or not TideNotes.rock_exposed(state,r.pos): continue
			if _as_bool(r.get("flipped")): open += 1
			elif not _as_bool(r.get("looted")): stones += 1
		if open>0: parts.append("还有 %d 块礁石要放回" % open)
		elif TideNotes.early_rise(state): parts.append("刚开始涨潮，留在近岸")
		elif stones>0: parts.append("可翻 %d 块礁石  ·  记得放回" % stones)
		else: parts.append("找找浅水里的气泡")
	else:
		parts.append("等潮水退去再去翻礁")
	return "   |   ".join(parts)

func _refresh_tide_meta(state: Dictionary, flats_ok: bool) -> void:
	if not is_instance_valid(_tide_meta):
		return
	var typhoon := TideNotes.surge(state)
	var spring := _as_bool(state.get("is_spring_tide"))
	var has_eco := state.has("ecology_percent") or state.has("ecology")
	var eco_pct := _as_int(state.get("ecology_percent"), roundi(clampf(_as_float(state.get("ecology"), 0.72), 0.0, 1.0) * 100.0))
	var eco_grade := str(state.get("ecology_grade", ""))
	var tide_hint := TideNotes.hint(state)
	var fc := _as_array(state.get("tide_forecast"))
	var fc_parts := PackedStringArray()
	var low_time := TideNotes.next_low(state)
	for i: int in range(mini(3, fc.size())):
		if not (fc[i] is Dictionary):
			continue
		var entry := fc[i] as Dictionary
		var ttxt := str(entry.get("time_text", ""))
		fc_parts.append("%s:%s:%d" % [str(entry.get("label", "")), ttxt, 1 if _as_bool(entry.get("is_spring_tide")) else 0])
	var cd_min: int = -1 if (typhoon or flats_ok) else _low_tide_countdown_minutes(state)
	var sig := "%d|%d|%d|%d|%d|%d|%s|%s|%s" % [
		1 if typhoon else 0,
		1 if spring else 0,
		1 if flats_ok else 0,
		1 if has_eco else 0,
		eco_pct,
		cd_min,
		eco_grade,
		tide_hint + low_time + str(roundi(_tide_bar.value * 100.0)),
		";".join(fc_parts),
	]
	if sig == _tide_meta_sig:
		return
	_tide_meta_sig = sig
	var eco_short := "生态 %d%%" % eco_pct
	var bar_style := 3 if typhoon else 2 if spring else 1 if flats_ok else 0
	if bar_style != _tide_bar_style and is_instance_valid(_tide_bar):
		_tide_bar_style = bar_style
		var bar_col := IslandUI.PEACH if bar_style == 3 else Color("f2ba62") if bar_style == 2 else Color("6ed2b5") if bar_style == 1 else Color("56b9c1")
		_tide_bar.add_theme_stylebox_override("fill", _box(bar_col))
		if is_instance_valid(_tide_accent_stripe):
			_tide_accent_stripe.color = bar_col
	var meta := ""
	var meta_col := MUTED
	if typhoon:
		meta = "台风禁滩" + (" · " + eco_short if has_eco else "")
		meta_col = RUST
	elif TideNotes.early_rise(state):
		meta = "初涨 · 近岸可赶海" + (" · " + eco_short if has_eco else "")
		meta_col = ACCENT
	elif flats_ok and TideNotes.rising(state):
		meta = "涨潮中 · 留意回程" + (" · " + eco_short if has_eco else "")
		meta_col = RUST
	elif not flats_ok and low_time.begins_with("明日"):
		meta = "明日低潮 " + low_time.trim_prefix("明日 ") + (" · " + eco_short if has_eco else "")
	elif spring:
		var lead := "★大潮可赶海" if flats_ok else "★大潮"
		if not flats_ok and not low_time.is_empty(): lead += " 低潮 " + low_time
		meta = lead + (" · " + eco_short if has_eco else "")
		meta_col = ACCENT
	elif flats_ok:
		meta = "可下滩赶海" + (" · " + eco_short if has_eco else "")
		meta_col = Color("3b7534")
	else:
		var lead := "低潮 " + low_time if not low_time.is_empty() else "等潮退去"
		meta = lead + (" · " + eco_short if has_eco else "")
		meta_col = MUTED
	_set_label_text(_tide_meta, meta)
	meta_col = IslandUI.PEACH if meta_col == RUST else IslandUI.HONEY if meta_col == ACCENT else IslandUI.SKY
	if meta_col != _tide_meta_col:
		_tide_meta_col = meta_col
		_tide_meta.add_theme_color_override("font_color", meta_col)
	if is_instance_valid(_tide_sign):
		_tide_sign.tooltip_text = "按 T 或点击查看潮笺\n" + _format_tide_tooltip(state)

func show_day_summary(summary: Dictionary) -> void:
	if not is_instance_valid(_day_summary_panel):
		return
	var clock: String = str(summary.get("clock", "新的一天"))
	var earned: int = _as_int(summary.get("earned"), 0)
	var money: int = _as_int(summary.get("money"), 0)
	var weather: String = str(summary.get("weather", "晴"))
	var tide: String = str(summary.get("tide", ""))
	var notes: Array = _as_array(summary.get("notes"))
	var bin_entries: Array = _as_array(summary.get("bin_entries"))
	var bin_items: int = _as_int(summary.get("bin_items"), 0)
	var is_spring := _as_bool(summary.get("is_spring_tide"))
	_day_summary_title.text = "海风晨报 · %s" % clock
	var meta_parts: Array[String] = ["今日天时：%s" % weather]
	if not tide.is_empty():
		meta_parts.append(tide)
	var next_low_time := str(summary.get("next_low_time", ""))
	if not next_low_time.is_empty():
		meta_parts.append("低潮 %s%s" % [next_low_time, "★大潮" if is_spring else ""])
	elif is_spring:
		meta_parts.append("★天文大潮")
	if summary.has("ecology_percent"):
		var eco_pct := _as_int(summary.get("ecology_percent"), 72)
		var eco_grade := str(summary.get("ecology_grade", ""))
		meta_parts.append("生态 %d%%%s" % [eco_pct, ("(" + eco_grade + ")") if not eco_grade.is_empty() else ""])
	if is_instance_valid(_day_summary_meta_label):
		_day_summary_meta_label.text = "  ·  ".join(meta_parts)
	var lines: Array[String] = []
	var item_lines: Array[String] = []
	var computed_items := 0
	for raw_entry: Variant in bin_entries:
		if not (raw_entry is Dictionary):
			continue
		var entry := raw_entry as Dictionary
		var cnt := _as_int(entry.get("count"), 0)
		if cnt <= 0:
			continue
		computed_items += cnt
		var ename := str(entry.get("name", "物资"))
		var q := _as_int(entry.get("quality"), 0)
		var qname := str(entry.get("quality_name", ""))
		var label_name := "%s（%s）" % [ename, qname] if (q > 0 and not qname.is_empty()) else ename
		var unit := _as_int(entry.get("unit_price"), 0)
		var sub := _as_int(entry.get("subtotal"), unit * cnt)
		item_lines.append("  · %s × %d  （%d金/件 = +%d金）" % [label_name, cnt, unit, sub])
	if not item_lines.is_empty():
		var total_cnt := bin_items if bin_items > 0 else computed_items
		lines.append("昨日出货账单：共 %d 件，结算 +%d 金   （零钱 %d 金）" % [total_cnt, earned, money])
		lines.append_array(item_lines)
	elif earned > 0:
		lines.append("昨日出货结算：+%d 金   （当前零钱 %d 金）" % [earned, money])
	else:
		lines.append("昨日无出货记录   ·   当前零钱 %d 金" % money)
	for note: Variant in notes:
		var s: String = str(note)
		if not s.is_empty():
			lines.append("• " + s)
	if is_instance_valid(_day_summary_callout) and is_instance_valid(_day_summary_callout_label):
		if earned > 0:
			var item_total := bin_items if bin_items > 0 else computed_items
			_day_summary_callout_label.text = ("★ 昨日出货结算  +%d 金（%d 件）  ·  零钱 %d 金" % [earned, item_total, money]) if item_total > 0 else ("★ 昨日出货结算  +%d 金  ·  零钱 %d 金" % [earned, money])
			_day_summary_callout.visible = true
		else:
			_day_summary_callout.visible = false
	_day_summary_body.text = "\n".join(lines)
	if is_instance_valid(_day_summary_scroll):
		var target_h := clampf(float(lines.size()) * 24.0 + 12.0, 68.0, 210.0)
		_day_summary_scroll.custom_minimum_size = Vector2(508, target_h)
		_day_summary_scroll.scroll_vertical = 0
	_day_summary_duration = 14.0 if not item_lines.is_empty() else 8.5
	_day_summary_age = 0.0
	if is_instance_valid(_day_summary_meta_label):
		_day_summary_meta_label.size.x = 500.0
	if is_instance_valid(_day_summary_callout_label):
		_day_summary_callout_label.size.x = 496.0
	_day_summary_panel.size = Vector2(550.0, 0.0)
	_day_summary_panel.reset_size()
	_day_summary_panel.visible = not is_modal_open() and _progress_guard_kind.is_empty()
	_day_summary_panel.modulate.a = 1.0

func dismiss_day_summary() -> void:
	_day_summary_age = 99.0
	if is_instance_valid(_day_summary_panel):
		_day_summary_panel.visible = false

func reset_session_ui() -> void:
	set_tide_bell(false)
	_book_tab = 0
	_book_page = 0
	_book_selected_key = ""
	_selected = 0
	_trade_result.clear()
	_trade_context_kind = -1
	_celebration_age = 99.0
	_message_age = 99.0
	_notice_modal_mode = false
	_money_pulse_age = 99.0
	_money_pulsing = false
	_money_pulse_gold = false
	_last_money = 0
	_money_initialized = false
	_money_delta_amount = 0
	_money_delta_age = 99.0
	_last_hud_scene = ""
	if is_instance_valid(_money_delta_label):
		_money_delta_label.visible = false
		_money_delta_label.text = ""
	if is_instance_valid(_controls_pill):
		_controls_pill.visible = not (is_instance_valid(_note_feedback_button) and _note_feedback_button.visible)
	_display_stamina = -1.0
	_display_hp = -1.0
	_mine_hp_active = false
	_last_season_crest_key = ""
	_last_weather_crest_key = ""
	if is_instance_valid(_stamina_lerp_overlay):
		_stamina_lerp_overlay.visible = false
	if is_instance_valid(_hp_lerp_overlay):
		_hp_lerp_overlay.visible = false
	if is_instance_valid(_energy_bar):
		_energy_bar.modulate = Color.WHITE
	if is_instance_valid(_farm_progress):
		_farm_progress.modulate = Color.WHITE
	if is_instance_valid(_money):
		_money.add_theme_color_override("font_color", IslandUI.HONEY)
	_inventory_signature = ""
	_last_inv_ref = []
	_last_inv_hotbar = -1
	_last_inv_day = -1
	_status_chips_sig = ""
	_precast_signature = ""
	_tide_meta_sig = ""
	_tide_meta_col = Color(-1.0, -1.0, -1.0, -1.0)
	_fish_detail_sig = ""
	_world_scan_valid = false
	_world_scan_summary = {}
	_world_scan_player_bx = -9999
	_world_scan_player_by = -9999
	_world_scan_trees_sig = -1
	_farm_panel_dirty = true
	for button: Button in _hotbar:
		if is_instance_valid(button) and button.has_meta("slot_widgets"):
			var w: Variant = button.get_meta("slot_widgets")
			if w is Dictionary:
				(w as Dictionary)["sig"] = ""
	if is_instance_valid(_celebration_panel):
		_celebration_panel.visible = false
	dismiss_day_summary()
	_objective_quests.clear()
	_objective_sig = ""
	_hide_objectives()
	if is_instance_valid(_notice_text):
		_notice_text.text = ""
	if is_instance_valid(_notice):
		_notice.visible = false

func pulse_money() -> void:
	_money_pulse_age = 0.0
	_money_pulsing = true
	_money_pulse_gold = false

func _trigger_money_delta(delta_amount: int) -> void:
	if delta_amount == 0 or not is_instance_valid(_money_delta_label):
		return
	if _money_delta_age < MONEY_DELTA_DURATION and ((_money_delta_amount > 0 and delta_amount > 0) or (_money_delta_amount < 0 and delta_amount < 0)):
		_money_delta_amount += delta_amount
	else:
		_money_delta_amount = delta_amount
	_money_delta_age = 0.0
	var is_gain: bool = _money_delta_amount > 0
	_set_label_text(_money_delta_label, "+%d 金" % _money_delta_amount if is_gain else "%d 金" % _money_delta_amount)
	_money_delta_label.add_theme_color_override("font_color", GOLD.lightened(0.18) if is_gain else Color("e06a4a"))
	_money_delta_label.position.y = 30.0
	_money_delta_label.modulate.a = 1.0
	_money_delta_label.visible = not is_modal_open() and _progress_guard_kind.is_empty()
	if is_gain:
		pulse_money()

func set_quests_summary(quests: Array) -> void:
	_objective_quests = quests.duplicate(true)
	_objective_sig = ""
	if not _state.is_empty():
		_refresh_objectives(_state)

func _room_guide(state: Dictionary) -> Array[String]:
	var guide: Array[String] = []
	match str(state.get("scene_key", "")):
		"home":
			guide.append("左上是床 · 右上是灶和工作台")
			if _as_int(state.get("shipping_count")) > 0: guide.append("床边按 E 睡到明早看出货账单")
			elif not _as_bool(state.get("flats_walkable")): guide.append("床边按 E 选 2，歇到下一次退潮")
		"carpenter":
			guide.append("正中看图纸 · 右边选木材")
			if _as_bool(state.get("has_greenhouse")): guide.append("暖棚已建好 · 出门按 M 找它")
		"shop": guide.append("正前方的柜台收购物资 · 按 E 看清单")
		"saloon": guide.append("新鲜渔获可以在前面的酒柜换钱")
		"museum": guide.append("正中是文物柜 · 右边是矿物柜")
		"smith": guide.append("到铁砧旁按 E，看看能敲开什么")
		"hall": guide.append("公所木牌上写着全村一起凑的东西")
		"movie":
			guide.append("今日放映《%s》" % str(state.get("movie_title","")))
			guide.append("沿过道向前，再按 E 重看" if state.get("movie_today")==true else "沿过道向前，按 E 邀一位街坊")
		"joja": guide.append("前方柜台可看会费和修复项目")
		"coop", "barn": guide.append("靠近动物按 E 照料或收取产物")
		"greenhouse": guide.append("四季都能种 · 选种子后靠近菜畦")
	return guide

func _show_status_chips(state: Dictionary, world_summary: Dictionary) -> void:
	if is_instance_valid(_status_chips_row):
		var chips := _collect_status_chips(state, world_summary)
		if chips.is_empty():
			_status_chips_row.visible = false
		else:
			var buff_w := maxf(_buff_pill.size.x, _buff_pill.get_combined_minimum_size().x) if is_instance_valid(_buff_pill) and _buff_pill.visible else 0.0
			var bx := HUD_SCENE_X + (buff_w + 8.0 if buff_w > 0.0 else 0.0)
			_status_chips_row.position = Vector2(bx, 64.0)
			var sig_parts := PackedStringArray()
			for c: Dictionary in chips:
				sig_parts.append(str(c["text"]))
			var sig := "%d|%s" % [int(roundf(bx)), "|".join(sig_parts)]
			if sig != _status_chips_sig:
				_status_chips_sig = sig
				var cur_x := bx
				var max_chip_x := 960.0
				for ci: int in range(_status_chip_panels.size()):
					var chip: PanelContainer = _status_chip_panels[ci]
					var chip_lbl: Label = _status_chip_labels[ci]
					if ci < chips.size():
						var c: Dictionary = chips[ci]
						var active := _as_bool(c.get("orchard"))
						chip.get_node("WalkToOrchard").visible = active
						chip.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if active else _island.frame("quiet",10,5))
						chip_lbl.add_theme_color_override("font_color", IslandUI.HONEY if active else IslandUI.SKY)
						_set_label_text(chip_lbl, str(c["text"]))
						chip.reset_size()
						var est_w := maxf(chip.get_combined_minimum_size().x, 96.0)
						if cur_x + est_w <= max_chip_x:
							chip.visible = true
							cur_x += est_w + 6.0
						else:
							chip.visible = false
					else:
						_set_label_text(chip_lbl, "")
						chip.visible = false
			_status_chips_row.visible = bx < 900.0
			if _status_chips_row.visible:
				_status_chips_row.reset_size()

func _hide_objectives() -> void:
	dismiss_start()
	if is_instance_valid(_status_chips_row): _status_chips_row.visible = false
	if is_instance_valid(_objective_panel): _objective_panel.visible = false
	if is_instance_valid(_objective_toggle): _objective_toggle.visible = false

func _toggle_objectives() -> void:
	if is_modal_open() or not _progress_guard_kind.is_empty() or _as_bool(_state.get("sitting")): return
	_objective_enabled = not _objective_enabled
	_refresh_objectives(_state)

func _refresh_objectives(state: Dictionary, summary: Dictionary = {}) -> void:
	if not is_instance_valid(_objective_panel): return
	if is_modal_open() or not _progress_guard_kind.is_empty() or _as_bool(state.get("sitting")):
		_hide_objectives()
		return
	var scan: Dictionary = summary if not summary.is_empty() else _scan_world_hud_summary(state)
	_show_status_chips(state,scan)
	_objective_toggle.visible = true
	var caption := "O  隐藏" if _objective_enabled else "O  目标"
	if _objective_toggle.text != caption: _objective_toggle.text = caption
	if not _objective_enabled:
		_objective_panel.visible = false
		return
	var tips: Array[String] = []
	var feast := str(state.get("festival_name",""))
	if not feast.is_empty() and not _as_bool(state.get("festival_claimed")):
		var hour := "已开场" if _as_bool(state.get("festival_open")) else "16:00 开场"
		var missing := _as_int(state.get("festival_missing_slots"))
		if missing > 0: tips.append("%s%s · 先腾 %d 格" % [feast,hour,missing])
		else: tips.append("%s%s · M 找会场" % [feast,hour])
	if feast in ["水母夜","灯会"] and _as_bool(state.get("festival_claimed")):
		var sight := "水母" if feast == "水母夜" else "河灯"
		var when := "天黑后" if _as_float(state.get("minute")) < 1080. else ""
		tips.append("%s到堤上看%s · M 找座位" % [when,sight])
	for q: Variant in _objective_quests:
		if not q is Dictionary: continue
		var qd := q as Dictionary
		if _as_bool(qd.get("accepted")) and not _as_bool(qd.get("completed")):
			tips.append("委托 · %s（%d金）" % [str(qd.get("name", "")), _as_int(qd.get("reward"), 0)])
			break
	var pending_skill: int = _as_int(state.get("pending_profession_skill"), -1)
	if pending_skill >= 0:
		tips.append("按 P 选择 %d 级海岸专精" % _as_int(state.get("pending_profession_tier"), 5))
	if TideNotes.surge(state):
		tips.append("台风禁滩 · 留在岸上")
	elif _as_bool(state.get("flats_walkable")):
		if TideNotes.rising(state) and not TideNotes.early_rise(state):
			tips.append("潮水涨回来了 · 留意回程")
		elif str(state.get("scene_key", "")) != "overworld" or _as_bool(state.get("in_boat")):
			tips.append("北滩已露出 · 到岸上按 T 看潮笺")
		elif not _as_array(state.get("rocks")).is_empty() and TideNotes.returned(state) == _as_array(state.get("rocks")).size():
			tips.append("礁石都已归位 · 按 T 看小脚印")
		else:
			tips.append("北滩可赶海 · 按 T 寻找礁石")
	if _as_bool(state.get("cart_today")):
		tips.append("货郎今日到访村口（可购种/渔具）")
	var raw_stamina: Variant = state.get("stamina")
	if (raw_stamina is float or raw_stamina is int) and is_finite(float(raw_stamina)) and float(raw_stamina) < 25.0:
		tips.append("力气偏低 · 按 F 食用随身料理恢复")
	var raw_minute: Variant = state.get("minute")
	if (raw_minute is float or raw_minute is int) and is_finite(float(raw_minute)) and float(raw_minute) >= 1320.0:
		tips.append("夜深了 · 记得回外婆小屋休息")
	var mature := _as_int(scan.get("mature"), 0)
	var dry := _as_int(scan.get("dry"), 0)
	if mature > 0:
		tips.append("菜畦 %d 株已成熟待收获" % mature)
	elif dry > 0 and str(state.get("scene_key", "")) in ["overworld", "greenhouse"]:
		tips.append("菜畦还有 %d 株今日待浇水" % dry)
	var m_ready := _as_int(scan.get("m_ready"), 0)
	if m_ready > 0:
		tips.append("加工机 %d 件成品可收取" % m_ready)
	var hus_ready := _as_int(scan.get("hus_ready"), 0)
	if hus_ready > 0:
		tips.append("畜棚/鸡舍 %d 份产物待收取" % hus_ready)
	var plot_ready := _as_int(scan.get("plot_ready"), 0)
	if plot_ready > 0 and not TideNotes.surge(state):
		tips.append("潮间养殖架 %d 处已成熟" % plot_ready)
	var orchard_trees := _as_int(scan.get("orchard_ready_trees"), _as_int(scan.get("orchard_ready"), 0))
	var orchard_items := _as_int(scan.get("orchard_ready_items"), orchard_trees)
	var orchard_hint := str(scan.get("orchard_hint", ""))
	if orchard_items > 0:
		if not orchard_hint.is_empty():
			var fruit := _as_int(scan.get("orchard_fruit"))
			var sap := _as_int(scan.get("orchard_sap"))
			var line := "果树 %d 棵 · 可采 %d 次" % [orchard_trees, orchard_items]
			if fruit>0 and sap>0 and tips.size()<2:
				line += "\n%d 棵有熟果，%d 碗树液已满" % [fruit,sap]
			elif fruit==0 and sap>0:
				line = "果树 %d 棵 · 可收 %d 碗树液" % [orchard_trees,sap]
			tips.append(line+"\n%s · 按E采集，M海图" % orchard_hint)
		else:
			tips.append("果树 %d 棵，可采 %d 次 · 靠近按E / M海图导航" % [orchard_trees, orchard_items])
	if _as_bool(scan.get("pond_ready")):
		tips.append("鱼塘已有鱼籽产物可收取")
	if tips.is_empty():
		tips.append("去主街告示板接委托，或西码头抛竿垂钓")
	var guide := _room_guide(state)
	if not guide.is_empty():
		if TideNotes.surge(state): guide.append("台风禁滩 · 留在岸上")
		elif _as_int(state.get("minute")) >= 1320: guide.append("夜深了，回小屋休息吧")
		elif pending_skill >= 0: guide.append("按 P 选海岸专精")
		elif TideNotes.ready(state):
			guide.append("北滩已露出 · 出门按 T 看潮笺")
		tips = guide
	var shown: Array[String] = []
	for i: int in range(mini(3, tips.size())):
		shown.append("• " + tips[i])
	var was_hidden: bool = not _objective_panel.visible
	var sig := "|".join(shown)
	if sig != _objective_sig or was_hidden:
		_objective_sig = sig
		for i: int in range(_objective_lines.size()):
			var lbl := _objective_lines[i]
			if i < shown.size():
				lbl.size.x = 288.0
				lbl.text = shown[i]
				lbl.visible = true
			else:
				lbl.text = ""
				lbl.visible = false
		_objective_panel.visible = true
		_objective_panel.size = Vector2(312.0, 0.0)
		_objective_panel.reset_size()
	else:
		_objective_panel.visible = true

func _active_modal_rect() -> Rect2:
	if not _progress_guard_kind.is_empty() and is_instance_valid(_progress_guard_layer):
		var pg_panel: Node = _progress_guard_layer.get_node_or_null("ProgressGuardPanel")
		if pg_panel is Control and (pg_panel as Control).visible:
			return Rect2((pg_panel as Control).position, (pg_panel as Control).size)
	if is_instance_valid(_note_feedback_panel) and _note_feedback_panel.visible:
		return Rect2(_note_feedback_panel.position, _note_feedback_panel.size)
	if is_instance_valid(_modal_layer):
		var combined := Rect2()
		var has_rect: bool = false
		for child: Node in _modal_layer.get_children():
			if child is Control and (child as Control).visible:
				var c := child as Control
				var r := Rect2(c.position, c.size)
				if r.size.x > 0.0 and r.size.y > 0.0:
					combined = r if not has_rect else combined.merge(r)
					has_rect = true
		if has_rect:
			return combined
	return Rect2()

func _apply_notice_style(modal_open: bool, force: bool = false) -> void:
	if not is_instance_valid(_notice) or not is_instance_valid(_notice_text):
		return
	if not force and _notice_modal_mode == modal_open:
		return
	_notice_modal_mode = modal_open
	if modal_open:
		_notice.add_theme_stylebox_override("panel", _modal_notice_style())
		_notice_text.add_theme_color_override("font_color", PAPER_LIGHT)
		_notice_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		if _notice.get_child_count() > 0:
			(_notice.get_child(0) as Control).custom_minimum_size.y = 20.0
		_notice.size = Vector2(580.0, 28.0)
	elif _notice_compact:
		_notice.add_theme_stylebox_override("panel", _hud_pill_style())
		_notice_text.add_theme_color_override("font_color", PAPER_LIGHT)
		_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if _notice.get_child_count() > 0:
			(_notice.get_child(0) as Control).custom_minimum_size.y = 24.0
		_notice.size = Vector2(300.0, 32.0)
	else:
		_notice.add_theme_stylebox_override("panel", _island.frame("message", 12, 5))
		_notice_text.add_theme_color_override("font_color", IslandUI.CREAM)
		_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if _notice.get_child_count() > 0:
			(_notice.get_child(0) as Control).custom_minimum_size.y = 32.0
		_notice.size = Vector2(456.0, 42.0)

func _apply_notice_layout(modal_open: bool, force_style: bool = false) -> void:
	if not is_instance_valid(_notice):
		return
	_apply_notice_style(modal_open, force_style)
	var nh: float = maxf(_notice.size.y, _notice.get_combined_minimum_size().y)
	_notice.position.x = floorf((DESIGN.x - _notice.size.x) * 0.5)
	if modal_open:
		var mrect: Rect2 = _active_modal_rect()
		if mrect.size.y > 0.0:
			if mrect.position.y >= nh + 4.0:
				_notice.position.y = clampf(floorf((mrect.position.y - nh) * 0.5), 2.0, minf(20.0, mrect.position.y - nh - 2.0))
			elif DESIGN.y - mrect.end.y >= nh + 4.0:
				_notice.position.y = mrect.end.y + 2.0
			else:
				_notice.position.y = 2.0
		else:
			_notice.position.y = 10.0
	elif _notice_compact:
		_notice.position.y = _hud.position.y + 20.0
	else:
		var ny := 20.0
		if is_instance_valid(_day_summary_panel) and _day_summary_panel.visible:
			ny = maxf(ny, _day_summary_panel.position.y + _day_summary_panel.size.y + 8.0)
		elif is_instance_valid(_celebration_panel) and _celebration_panel.visible:
			ny = maxf(ny, _celebration_panel.position.y + _celebration_panel.size.y + 8.0)
		_notice.position.y = _hud.position.y + minf(ny, 530.0)

func set_viewfinder(active: bool, guide: bool = true) -> void:
	if active: dismiss_start()
	_root.visible = not active
	_photo_guide.visible = active and guide
	_guide_age = 0.0
	if _photo_guide.visible: _align_photo_guide()

func _align_photo_guide() -> void:
	_photo_guide.scale = _root.scale
	_photo_guide.size = Vector2(388,46)
	var anchor := Vector2((_hud.size.x - _photo_guide.size.x) * .5, _hud.size.y - 90.0)
	_photo_guide.position = (anchor * _root.scale).round()

func show_route_message(destination: String) -> void:
	show_message("正在前往：" + destination, true)
	_route_message = true

func finish_route_message() -> void:
	if not _route_message: return
	_route_message = false
	_message_age = _message_duration
	if is_instance_valid(_notice): _notice.visible = false

func show_message(text: String, compact: bool = false) -> void:
	if text.is_empty():
		return
	_route_message = false
	_message_age = 0.0
	_message_duration = 2.4 if compact else 5.0
	_notice_compact = compact
	if is_instance_valid(_notice_text):
		_notice_text.text = text
		_apply_notice_layout(is_modal_open(), true)
		_notice.visible = true
		_notice.modulate.a = 1.0

func is_modal_open() -> bool:
	return not _progress_guard_kind.is_empty() or not _modal.is_empty() or (is_instance_valid(_note_feedback_panel) and _note_feedback_panel.visible)

func modal_kind() -> String:
	return _progress_guard_kind if not _progress_guard_kind.is_empty() else _modal

func progress_guard_kind() -> String:
	return _progress_guard_kind

func _farm_layout_entries() -> Array:
	return _farm_layouts_cache if not _farm_layouts_cache.is_empty() else DEFAULT_FARM_LAYOUTS

func _update_farm_layout_labels() -> void:
	var layouts := _farm_layout_entries()
	if layouts.is_empty(): return
	_farm_layout_choice = posmod(_farm_layout_choice, layouts.size())
	var row: Dictionary = layouts[_farm_layout_choice]
	var title := "新生活地形：%s (%d/%d)" % [str(row.get("name", "标准农场")), _farm_layout_choice + 1, layouts.size()]
	var desc := str(row.get("desc", ""))
	if is_instance_valid(_startup_layout_name): _startup_layout_name.text = title
	if is_instance_valid(_startup_layout_desc): _startup_layout_desc.text = desc
	if is_instance_valid(_restart_layout_name): _restart_layout_name.text = title
	if is_instance_valid(_restart_layout_desc): _restart_layout_desc.text = desc

func _step_farm_layout(delta: int) -> void:
	var layouts := _farm_layout_entries()
	if layouts.is_empty(): return
	_farm_layout_choice = posmod(_farm_layout_choice + delta, layouts.size())
	_update_farm_layout_labels()

func _build_farm_layout_selector(parent: Control, at: Vector2, dimensions: Vector2, focusable: bool) -> Dictionary:
	var layout_card := _paper(at, dimensions, PAPER_LIGHT)
	parent.add_child(layout_card)
	var inner := dimensions - Vector2(24, 16)
	var lbox := Control.new()
	lbox.custom_minimum_size = inner
	layout_card.add_child(lbox)
	var btn_h := 42.0 if focusable else 40.0
	var btn_y := 6.0 if focusable else 4.0
	var prev_btn := _button("<", func() -> void: _step_farm_layout(-1))
	if not focusable:
		prev_btn.focus_mode = Control.FOCUS_NONE
	prev_btn.custom_minimum_size = Vector2(44, btn_h)
	_place(prev_btn, lbox, Vector2(4, btn_y), Vector2(44, btn_h))
	var name_lbl := _label("", 18, ACCENT)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(name_lbl, lbox, Vector2(54, btn_y + 4.0), Vector2(inner.x - 108.0, 34))
	var next_btn := _button(">", func() -> void: _step_farm_layout(1))
	if not focusable:
		next_btn.focus_mode = Control.FOCUS_NONE
	next_btn.custom_minimum_size = Vector2(44, btn_h)
	_place(next_btn, lbox, Vector2(inner.x - 48.0, btn_y), Vector2(44, btn_h))
	var desc_y := 54.0 if focusable else 48.0
	var desc_dim := Vector2(inner.x - 24.0, inner.y - desc_y - 4.0)
	var desc_lbl := _label("", 12, MUTED)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.custom_minimum_size = Vector2(desc_dim.x, 0.0)
	desc_lbl.size = desc_dim
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.clip_text = true
	_place(desc_lbl, lbox, Vector2(12, desc_y), desc_dim)
	return {"prev": prev_btn, "next": next_btn, "name": name_lbl, "desc": desc_lbl}

func show_progress_guard(kind: String, data: Dictionary = {}) -> void:
	if _modal == "fishing": release_fishing_controls()
	if kind not in ["startup", "quit", "overwrite"] or not is_instance_valid(_progress_guard_layer):
		return
	var has_save: bool = _as_bool(data.get("has_save"))
	var raw_cc: Variant = data.get("can_continue", has_save)
	var can_continue: bool = raw_cc is bool and raw_cc == true
	var raw_cfm: Variant = data.get("can_confirm", true)
	var can_confirm: bool = raw_cfm is bool and raw_cfm == true
	var supplied_layouts: Variant = data.get("farm_layouts", [])
	if supplied_layouts is Array and not supplied_layouts.is_empty():
		_farm_layouts_cache = supplied_layouts
	_startup_layout_name = null
	_startup_layout_desc = null
	if is_instance_valid(_note_feedback_panel) and _note_feedback_panel.visible: _close_note_feedback(false)
	_hide_objectives()
	var selected_choice := ""
	if _progress_guard_kind.is_empty():
		_progress_guard_previous_focus = get_viewport().gui_get_focus_owner()
	else:
		var focused := get_viewport().gui_get_focus_owner()
		if is_instance_valid(focused) and _progress_guard_layer.is_ancestor_of(focused):
			selected_choice = str(focused.get_meta("progress_choice", ""))
	_progress_guard_kind = kind
	if is_instance_valid(_precast_panel): _precast_panel.visible = false
	_progress_guard_data = data.duplicate(true)
	_progress_choice_pending = false
	_progress_guard_buttons.clear()
	_progress_guard_error_scroll = null
	_clear_children(_progress_guard_layer)
	_progress_guard_layer.visible = true
	_guard_fade_age = 0.0
	_progress_guard_layer.modulate.a = 0.85
	if kind == "startup":
		var harbor_tex: Texture2D = _polish_tex("title_harbor_bg", 0)
		var backdrop := TextureRect.new()
		backdrop.name = "TitleHarborBackdrop"
		backdrop.texture = harbor_tex if harbor_tex != null else _title_gradient(false)
		backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if harbor_tex != null else CanvasItem.TEXTURE_FILTER_LINEAR
		backdrop.size = DESIGN
		backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		_progress_guard_layer.add_child(backdrop)
		var veil := TextureRect.new()
		veil.name = "ProgressGuardShade"
		veil.texture = _title_gradient(true)
		veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		veil.stretch_mode = TextureRect.STRETCH_SCALE
		veil.size = DESIGN
		veil.mouse_filter = Control.MOUSE_FILTER_STOP
		_progress_guard_layer.add_child(veil)
	else:
		var shade := ColorRect.new()
		shade.name = "ProgressGuardShade"
		shade.color = Color(0.14, 0.08, 0.04, 0.76)
		shade.size = DESIGN
		shade.mouse_filter = Control.MOUSE_FILTER_STOP
		_progress_guard_layer.add_child(shade)
	_fit_window_backdrops()
	var dimensions := Vector2(700, 580)
	var panel := _paper(Vector2(290, 70), dimensions)
	panel.name = "ProgressGuardPanel"
	if kind == "startup":
		panel.add_theme_stylebox_override("panel", _flat_box(PAPER, GOLD.darkened(0.08), 3, 4, 6, 10, Vector2(0, 5), Color(0.04, 0.06, 0.12, 0.56), 12, 8, 12, 8))
	_progress_guard_layer.add_child(panel)
	var content := Control.new()
	content.custom_minimum_size = dimensions - Vector2(24, 16)
	panel.add_child(content)
	var title := "回到潮间村" if kind == "startup" else "离开这段日子？" if kind == "quit" else "替换上次记录？"
	var title_lbl := _label(title, 30, INK)
	if kind == "startup":
		title_lbl.add_theme_color_override("font_shadow_color", PAPER_LIGHT)
		title_lbl.add_theme_constant_override("shadow_offset_x", 1)
		title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_place(title_lbl, content, Vector2(24, 16), Vector2(620, 48))
	if kind == "startup":
		_maritime_rule(content, Vector2(24, 67), 620)
	else:
		_rule(content, Vector2(24, 70), 620)
	var description := ""
	if kind == "startup":
		var status_badge := _paper(Vector2(490, 22), Vector2(154, 30), PAPER_LIGHT)
		status_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_badge.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, Color("5b9c54") if has_save else WOOD, 2))
		content.add_child(status_badge)
		var badge_lbl := _label("已有存档" if has_save else "开启新程", 14, Color("3b7534") if has_save else MUTED)
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_badge.add_child(badge_lbl)
		if has_save:
			description = "已找到存档。开始新生活后，保存时才会询问是否覆盖。"
		elif can_continue:
			description = "暂时无法确认记录，可以重试读取或开始新生活。"
		else:
			description = "从一段新生活开始。"
	elif kind == "quit":
		description = "离开之前，可以保存当前生活，也可以直接离开。"
	else:
		description = "确认后，当前生活将替换上次记录。"
	var detail_bg := _paper(Vector2(20, 80), Vector2(628, 76), PAPER_LIGHT)
	detail_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_bg.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
	content.add_child(detail_bg)
	var detail := _label(description, 18, INK)
	detail.custom_minimum_size = Vector2(620, 0)
	detail.size = Vector2(620, 72)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.clip_text = true
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(detail, content, Vector2(24, 84), Vector2(620, 72))
	var error := str(data.get("error", ""))
	if not error.is_empty():
		var error_intro := _label("操作未完成 · 可滚动查看", 16, ACCENT)
		_place(error_intro, content, Vector2(24, 163), Vector2(620, 20))
		var error_bg := _paper(Vector2(20, 184), Vector2(628, 92), PAPER_LIGHT)
		error_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		error_bg.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, RUST, 2))
		content.add_child(error_bg)
		_progress_guard_error_scroll = ScrollContainer.new()
		_progress_guard_error_scroll.name = "ProgressGuardError"
		_progress_guard_error_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_place(_progress_guard_error_scroll, content, Vector2(24, 188), Vector2(620, 84))
		var guidance := "操作未完成，请查看原因。"
		if kind == "quit": guidance = "操作未完成，游戏仍在运行。请查看原因。"
		var error_text := _label(guidance + "\n" + error, 18, RUST)
		error_text.custom_minimum_size = Vector2(600, 0)
		error_text.size = Vector2(600, 0)
		error_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		error_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_progress_guard_error_scroll.add_child(error_text)
	elif kind == "startup":
		var selector := _build_farm_layout_selector(content, Vector2(24, 168), Vector2(620, 108), false)
		_startup_layout_name = selector["name"] as Label
		_startup_layout_desc = selector["desc"] as Label
		_update_farm_layout_labels()
	var entries: Array = []
	var safe_choice := "cancel"
	if kind == "startup":
		var continue_label := "L  重试读取" if can_continue and not has_save else "L  继续上次生活"
		entries = [[continue_label, "continue"], ["N  开始新生活", "new_game"], ["Q  退出游戏", "exit"]]
		safe_choice = "continue" if can_continue else "new_game"
	elif kind == "quit":
		entries = [["S  保存并退出", "save_exit"], ["不保存退出", "discard_exit"], ["Esc  返回游戏", "cancel"]]
	else:
		entries = [["替换上次记录", "confirm_overwrite"], ["Esc  返回", "cancel"]]
	if kind == "startup":
		_maritime_rule(content, Vector2(24, 279), 620)
	for index: int in range(entries.size()):
		var entry_row: Array = entries[index] as Array
		var choice := str(entry_row[1])
		var primary := (choice == "continue" and can_continue) or (kind == "startup" and not can_continue and choice == "new_game") or choice == "save_exit"
		var button := _button(str(entry_row[0]), func() -> void: _emit_progress_choice(choice), primary)
		button.name = "ProgressChoice_" + choice
		button.set_meta("progress_choice", choice)
		if choice == "continue": button.disabled = not can_continue
		elif choice == "confirm_overwrite": button.disabled = not can_confirm
		_place(button, content, Vector2(24, 290 + index * 66), Vector2(620, 52))
		_progress_guard_buttons.append(button)
	var keyboard_help := _label("Tab 选择  ·  Enter 执行所选操作", 18, MUTED)
	_place(keyboard_help, content, Vector2(24, 500), Vector2(620, 32))
	if selected_choice.is_empty(): selected_choice = safe_choice
	var chosen: Button = null
	for button: Button in _progress_guard_buttons:
		if str(button.get_meta("progress_choice")) == selected_choice and not button.disabled:
			chosen = button
			break
	if chosen == null:
		for button: Button in _progress_guard_buttons:
			if str(button.get_meta("progress_choice")) == safe_choice and not button.disabled:
				chosen = button
				break
	if chosen != null: chosen.grab_focus()
	if is_instance_valid(_notice) and _notice.visible:
		_apply_notice_layout(true)

func _focus_next_progress_choice(backwards: bool = false) -> void:
	var enabled: Array[Button] = []
	for button: Button in _progress_guard_buttons:
		if not button.disabled: enabled.append(button)
	if enabled.is_empty(): return
	var index := enabled.find(get_viewport().gui_get_focus_owner())
	if index < 0: index = 0 if backwards else -1
	index = posmod(index + (-1 if backwards else 1), enabled.size())
	enabled[index].grab_focus()

func _activate_focused_progress_choice() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and _progress_guard_buttons.has(focused) and not focused.disabled:
		_emit_progress_choice(str(focused.get_meta("progress_choice", "")))

func _emit_progress_choice(choice: String) -> void:
	if _progress_guard_kind.is_empty() or _progress_choice_pending:
		return
	var has_save: bool = _as_bool(_progress_guard_data.get("has_save"))
	var raw_cc: Variant = _progress_guard_data.get("can_continue", has_save)
	var can_continue: bool = raw_cc is bool and raw_cc == true
	var raw_cfm: Variant = _progress_guard_data.get("can_confirm", true)
	var can_confirm: bool = raw_cfm is bool and raw_cfm == true
	if _progress_guard_kind == "startup" and choice == "continue" and not can_continue:
		return
	if _progress_guard_kind == "overwrite" and choice == "confirm_overwrite" and not can_confirm:
		return
	_progress_choice_pending = true
	for button: Button in _progress_guard_buttons: button.disabled = true
	var payload := {"choice": choice}
	if choice == "new_game": payload["farm_layout"] = _farm_layout_choice
	command.emit("progress_choice", payload)

func close_progress_guard() -> void:
	if _progress_guard_kind.is_empty():
		return
	_progress_guard_kind = ""
	_progress_guard_data = {}
	_progress_choice_pending = false
	_progress_guard_buttons.clear()
	_progress_guard_error_scroll = null
	_guard_fade_age = 99.0
	if is_instance_valid(_progress_guard_layer):
		_clear_children(_progress_guard_layer)
		_progress_guard_layer.visible = false
		_progress_guard_layer.modulate.a = 1.0
	if _can_restore_focus(_progress_guard_previous_focus):
		_progress_guard_previous_focus.grab_focus()
	_progress_guard_previous_focus = null
	_refresh_precast(_state)
	_refresh_objectives(_state)
	if is_instance_valid(_notice) and _notice.visible:
		_apply_notice_layout(is_modal_open())

func close_modal() -> void:
	close_note_feedback()
	if _modal == "fishing": release_fishing_controls()
	_modal = ""
	if is_instance_valid(_note_feedback_button): _note_feedback_button.disabled = false
	_dialog = {}
	_dialog_social_panel = null
	_dialog_social_content = null
	_dialog_social_hint = null
	_bag_cells.clear()
	_bag_detail_widgets.clear()
	_detail = null
	_bag_count = null
	_swap_button = null
	_bag_sell_fish = null
	_bag_sell_goods = null
	_elevator_buttons.clear()
	_elevator_floors.clear()
	_recipe_controls.clear()
	_quests_controls.clear()
	_restart_controls.clear()
	_geode_smith_buttons.clear()
	_geode_controls.clear()
	_geode_gold_pill = null
	_geode_smith_hint = null
	_hall_select_buttons.clear()
	_museum_controls.clear()
	_museum_album=null
	_museum_toggle=null
	_museum_jump=null
	_museum_picture=null
	_museum_plate=null
	_museum_number=null
	_fish_controls.clear()
	_fish_detail_sig = ""
	_fish_bin_button = null
	_fish_water = null
	_fish_score = null
	_fish_help = null
	_fish_detail = null
	_fish_state = {}
	_animal_controls.clear()
	_animal_album=null
	_lookout=null
	_book_night=null
	_supply_buttons.clear()
	_supply_labels.clear()
	_supply_icons.clear()
	_tide_bell = null
	_tide_bell_hint = null
	_tide_actions.clear()
	_book_tabs.clear()
	_book_frame = null
	_book_body = null
	_book_list_scroll = null
	_book_read_scroll = null
	_book_tab_scroll = null
	_sleep_buttons.clear()
	_sleep_cards.clear()
	_sleep_scrolls.clear()
	_sleep_error_labels.clear()
	_sleep_cancel_button = null
	_pause_buttons.clear()
	_pause_snap_label = null
	_autosave_button = null
	_save_button = null
	_load_button = null
	_audio_sliders.clear()
	_audio_value_labels.clear()
	_audio_back_button = null
	_audio_error_scroll = null
	_audio_error_label = null
	_audio_error_heading = null
	_audio_error_card = null
	_skills_controls.clear()
	_cast_controls.clear()
	_workshop_controls.clear()
	_cinema_visit=null
	_screening=null
	_kitchen = null
	_shipping_book = null
	_shipping_slip.clear()
	_shipping_controls.clear()
	_shipping_amount = null
	_shipping_keep = null
	_shipping_income = null
	_map_view = null
	_map_legend = null
	_modal_caption = null
	_restart_layout_name = null
	_restart_layout_desc = null
	_trade_summary = null
	_trade_gold_label = null
	_trade_scroll = null
	_trade_scroll_hint = null
	_trade_fish_button = null
	_trade_goods_button = null
	_trade_back_button = null
	_seed_buy_button = null
	_seed_gold_pill = null
	_seed_price_label = null
	_seed_varieties_scroll = null
	_seed_content = null
	_supply_content = null
	_seed_tab = null
	_supply_tab = null
	_supply_rows = null
	_supply_message = null
	_supply_message_scroll = null
	_recipe_scroll = null
	_machine_plan_scroll = null
	_quests_scroll = null
	_modal_fade_age = 99.0
	if is_instance_valid(_modal_layer):
		_clear_children(_modal_layer)
		_modal_layer.modulate.a = 1.0
	if is_instance_valid(_shade):
		_shade.color = NORMAL_SHADE
		_shade.visible = false
		_shade.modulate.a = 1.0
	if is_instance_valid(_root):
		var focus := _root.get_viewport().gui_get_focus_owner()
		if focus != null:
			focus.release_focus()
	_refresh_precast(_state)
	_refresh_objectives(_state)
	if is_instance_valid(_notice) and _notice.visible:
		_apply_notice_layout(is_modal_open())

func _start_modal(kind: String) -> void:
	dismiss_start()
	close_modal()
	_modal = kind
	if is_instance_valid(_note_feedback_button): _note_feedback_button.disabled = kind == "fishing"
	_modal_fade_age = 0.0
	_shade.visible = true
	_shade.modulate.a = 0.85
	_modal_layer.modulate.a = 0.85
	_prompt.visible = false
	_precast_panel.visible = false
	if is_instance_valid(_money_delta_label):
		_money_delta_label.visible = false
	_hide_objectives()

func _modal_frame(title: String, subtitle: String, at: Vector2 = Vector2(128, 64), dimensions: Vector2 = Vector2(1024, 588), close_action: Callable = Callable()) -> Control:
	var panel := _paper(at, dimensions)
	panel.add_theme_stylebox_override("panel", _island.frame("modal"))
	_modal_layer.add_child(panel)
	var content := Control.new()
	content.custom_minimum_size = dimensions - Vector2(24, 16)
	panel.add_child(content)
	var mark: String = {
		"tide_notes":"tide","bag":"basket","trade":"coin","map":"compass","shipping":"basket","shipping_book":"book","cast_space":"basket","workshop":"book","movie_offer":"moon",
		"sleep":"moon","pause":"moon","animals":"paw","animal_album":"paw","journal":"book",
		"museum":"compass","quests":"book","hall":"book","craft":"basket",
		"cook":"book","seeds":"basket","joja":"coin","skills":"compass",
		"fishing":"ship","fishing_result":"ship","audio":"bell"
	}.get(_modal,"")
	var indent := 0.
	if not mark.is_empty():
		var seal := Panel.new()
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.add_theme_stylebox_override("panel", _island.frame("seal",0,0))
		_place(seal,content,Vector2(18,10),Vector2(52,52))
		var glyph := TextureRect.new()
		glyph.texture = _island.icon(mark)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(glyph,seal,Vector2(10,10),Vector2(32,32))
		indent = 64.
	var heading := _label(title, 30, Color("29394a"))
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(heading, content, Vector2(18+indent, 12), Vector2(dimensions.x - 100 - indent, 48))
	if _modal == "animals": heading.size.x = 620.
	var sub := _label(subtitle, 16, MUTED)
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_modal_caption = sub
	_modal_caption_width = dimensions.x - 64
	_place(sub, content, Vector2(20, 64), Vector2(_modal_caption_width, 20))
	sub.tooltip_text = subtitle
	sub.mouse_filter = Control.MOUSE_FILTER_PASS
	_layout_fine_print()
	var close := _button("×", close_action if close_action.is_valid() else close_modal)
	close.add_theme_font_size_override("font_size", 24)
	close.tooltip_text = "Esc 关闭"
	_place(close, content, Vector2(dimensions.x - 76, 10), Vector2(48, 48))
	_maritime_rule(content, Vector2(20, 88), dimensions.x - 64)
	if is_instance_valid(_notice) and _notice.visible:
		_apply_notice_layout(true)
	return content

func open_bag() -> void:
	_start_modal("bag")
	_selected = clampi(_selected, 0, 23)
	var frame := _modal_frame("随身竹筐", "物品 · 工具 · 沿途的收获")
	_bag_count = _label("", 24, ACCENT)
	_bag_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bag_count.clip_text = true
	_bag_count.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_bag_count, frame, Vector2(570, 25), Vector2(342, 32))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_place(grid, frame, Vector2(20, 111), Vector2(568, 360))
	for index: int in range(24):
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(88, 84)
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.pressed.connect(func() -> void: _select_bag(index))
		grid.add_child(cell)
		_create_slot_widgets(cell, index, false)
		_bag_cells.append(cell)
	var detail_panel := _paper(Vector2(612, 108), Vector2(366, 372), PAPER_LIGHT)
	detail_panel.clip_contents = true
	frame.add_child(detail_panel)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 4)
	detail_panel.add_child(_detail)
	_build_bag_detail_pool()
	_bag_sell_fish = _button("1  批量售卖新鲜渔获", func() -> void:
		if _as_int(_state.get("trade_kind"), -1) == 0:
			command.emit("sell", {"kind": 0}))
	_bag_sell_fish.add_theme_font_size_override("font_size", 16)
	_bag_sell_fish.clip_text = true
	_bag_sell_fish.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_bag_sell_fish, frame, Vector2(20, 490), Vector2(272, 46))
	_bag_sell_goods = _button("2  批量售卖可交易物品", func() -> void:
		if _as_int(_state.get("trade_kind"), -1) == 1:
			command.emit("sell", {"kind": 1}))
	for action: Button in [_bag_sell_fish, _bag_sell_goods]:
		if _body_font: action.add_theme_font_override("font",_body_font)
		action.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		action.add_theme_font_size_override("font_size", 18)
	_bag_sell_goods.clip_text = true
	_bag_sell_goods.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_bag_sell_goods, frame, Vector2(304, 490), Vector2(284, 46))
	var help_bg := _paper(Vector2(612, 486), Vector2(366, 66), PAPER_LIGHT)
	help_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_bg.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
	frame.add_child(help_bg)
	var help := _label("方向键或点击选格   ·   Tab 关闭\nE 选为手持   ·   R 穿戴装备", 16, MUTED)
	_body_copy(help)
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(help, frame, Vector2(626, 490), Vector2(342, 56))
	_refresh_bag()

func _build_bag_detail_pool() -> void:
	_bag_detail_widgets.clear()
	var empty_title := _label("", 25, ACCENT)
	empty_title.visible = false
	_detail.add_child(empty_title)
	var empty_body := _label("", 19, MUTED)
	empty_body.custom_minimum_size.y = 100
	empty_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_body.visible = false
	_detail.add_child(empty_body)
	var empty_total := _label("", 16, INK)
	empty_total.clip_text = true
	empty_total.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	empty_total.visible = false
	_detail.add_child(empty_total)
	var empty_ship := _label("", 16, ACCENT)
	empty_ship.clip_text = true
	empty_ship.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	empty_ship.visible = false
	_detail.add_child(empty_ship)
	var hero_row := HBoxContainer.new()
	hero_row.custom_minimum_size.y = 66
	hero_row.add_theme_constant_override("separation", 12)
	hero_row.visible = false
	_detail.add_child(hero_row)
	var hero_frame := PanelContainer.new()
	hero_frame.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1))
	hero_row.add_child(hero_frame)
	var hero := TextureRect.new()
	hero.custom_minimum_size = Vector2(56, 56)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_frame.add_child(hero)
	var category := _label("", 17, ACCENT)
	category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	category.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	category.clip_text = true
	category.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hero_row.add_child(category)
	var name_label := _label("", 27)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.visible = false
	_detail.add_child(name_label)
	var quality_label := _label("", 12, MUTED)
	quality_label.clip_text = true
	quality_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quality_label.visible = false
	_detail.add_child(quality_label)
	var value_label := _label("", 16)
	value_label.add_theme_font_size_override("font_size", 16)
	value_label.clip_text = true
	value_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value_label.visible = false
	_detail.add_child(value_label)
	var cap_label := _label("", 12, MUTED)
	cap_label.clip_text = true
	cap_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap_label.visible = false
	_detail.add_child(cap_label)
	var fresh_label := _label("", 12, MUTED)
	fresh_label.clip_text = true
	fresh_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fresh_label.visible = false
	_detail.add_child(fresh_label)
	var growing_label := _label("", 12, MUTED)
	growing_label.custom_minimum_size = Vector2(334, 0)
	growing_label.size = Vector2(334, 0)
	growing_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	growing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	growing_label.visible = false
	_detail.add_child(growing_label)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.visible = false
	_detail.add_child(spacer)
	var eat_btn := _button("F  食用", func() -> void: command.emit("eat", {"slot": _selected}), true)
	eat_btn.custom_minimum_size.y = 40
	eat_btn.clip_text = true
	eat_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	eat_btn.visible = false
	_detail.add_child(eat_btn)
	var equip_btn := _button("R  装备", func() -> void: command.emit("equip", {"slot": _selected}))
	equip_btn.custom_minimum_size.y = 40
	equip_btn.clip_text = true
	equip_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	equip_btn.visible = false
	_detail.add_child(equip_btn)
	_swap_button = _button("E  选为手持物品", _activate_selected, true)
	_swap_button.custom_minimum_size.y = 40
	_swap_button.clip_text = true
	_swap_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_swap_button.visible = false
	_detail.add_child(_swap_button)
	for label: Label in [category, quality_label, value_label, cap_label, fresh_label]:
		_body_copy(label)
		label.add_theme_font_size_override("font_size", 18)
	_bag_detail_widgets = {
		"empty_title": empty_title,
		"empty_body": empty_body,
		"empty_total": empty_total,
		"empty_ship": empty_ship,
		"hero_row": hero_row,
		"hero_icon": hero,
		"category": category,
		"name": name_label,
		"quality": quality_label,
		"value": value_label,
		"cap": cap_label,
		"cap_col": Color(-1.0, -1.0, -1.0, -1.0),
		"fresh": fresh_label,
		"growing": growing_label,
		"spacer": spacer,
		"eat_btn": eat_btn,
		"equip_btn": equip_btn,
	}

func _select_bag(index: int) -> void:
	var prev_selected := _selected
	_selected = clampi(index, 0, 23)
	if _modal != "bag" or not is_instance_valid(_detail):
		return
	var inventory: Array = _as_array(_state.get("inventory"))
	if prev_selected >= 0 and prev_selected < _bag_cells.size():
		var prev_item: Dictionary = _as_dict(inventory[prev_selected]) if prev_selected < inventory.size() else {}
		_fill_slot(_bag_cells[prev_selected], prev_item, prev_selected, prev_selected == _selected, false)
	if _selected != prev_selected and _selected >= 0 and _selected < _bag_cells.size():
		var cur_item: Dictionary = _as_dict(inventory[_selected]) if _selected < inventory.size() else {}
		_fill_slot(_bag_cells[_selected], cur_item, _selected, true, false)
	_refresh_bag_detail(inventory)

func _bag_total_value(inventory: Array) -> int:
	var total := 0
	for slot: Variant in inventory:
		if not slot is Dictionary:
			continue
		var cnt := _as_int((slot as Dictionary).get("count"), 0)
		var val := _as_int((slot as Dictionary).get("value"), 0)
		if cnt > 0 and val > 0:
			total += cnt * val
	return total

func _sync_bag_sell_buttons() -> void:
	var tk := _as_int(_state.get("trade_kind"), -1)
	if is_instance_valid(_bag_sell_fish):
		var can_fish := tk == 0
		_bag_sell_fish.disabled = not can_fish
		_bag_sell_fish.text = "1  批量售卖新鲜渔获" if can_fish else "1  渔获（需餐厅/阿珍）"
		_bag_sell_fish.tooltip_text = "" if can_fish else "请前往阿珍的餐厅或与阿珍当面交易"
	if is_instance_valid(_bag_sell_goods):
		var can_goods := tk == 1
		_bag_sell_goods.disabled = not can_goods
		_bag_sell_goods.text = "2  批量售卖可交易物品" if can_goods else "2  物资（需渔具铺柜台）"
		_bag_sell_goods.tooltip_text = "" if can_goods else "请前往渔具铺柜台批量售卖物资"

func _refresh_bag() -> void:
	if _modal != "bag" or not is_instance_valid(_detail):
		return
	_sync_bag_sell_buttons()
	var inventory: Array = _as_array(_state.get("inventory"))
	for index: int in range(_bag_cells.size()):
		var item: Dictionary = _as_dict(inventory[index]) if index < inventory.size() else {}
		_fill_slot(_bag_cells[index], item, index, index == _selected, false)
	_bag_count.text = "%d / 24 格    零钱 %d 金" % [_used_slots(), _as_int(_state.get("money"), 0)]
	_refresh_bag_detail(inventory)

func _refresh_bag_detail(inventory: Array) -> void:
	if _modal != "bag" or not is_instance_valid(_detail) or _bag_detail_widgets.is_empty():
		return
	var empty_title: Label = _bag_detail_widgets["empty_title"] as Label
	var empty_body: Label = _bag_detail_widgets["empty_body"] as Label
	var empty_total: Label = _bag_detail_widgets["empty_total"] as Label
	var empty_ship: Label = _bag_detail_widgets["empty_ship"] as Label
	var hero_row: HBoxContainer = _bag_detail_widgets["hero_row"] as HBoxContainer
	var hero_icon: TextureRect = _bag_detail_widgets["hero_icon"] as TextureRect
	var category_lbl: Label = _bag_detail_widgets["category"] as Label
	var name_label: Label = _bag_detail_widgets["name"] as Label
	var quality_label: Label = _bag_detail_widgets["quality"] as Label
	var value_label: Label = _bag_detail_widgets["value"] as Label
	var cap_label: Label = _bag_detail_widgets["cap"] as Label
	var fresh_label: Label = _bag_detail_widgets["fresh"] as Label
	var growing_label: Label = _bag_detail_widgets["growing"] as Label
	var spacer: Control = _bag_detail_widgets["spacer"] as Control
	var eat_btn: Button = _bag_detail_widgets["eat_btn"] as Button
	var equip_btn: Button = _bag_detail_widgets["equip_btn"] as Button
	var item: Dictionary = _as_dict(inventory[_selected]) if _selected < inventory.size() else {}
	var cnt: int = _as_int(item.get("count"), 0)
	if cnt <= 0:
		_set_label_text(empty_title, "空着的一格")
		empty_title.visible = true
		_set_label_text(empty_body, "给下一次退潮的收获\n留一点位置。")
		empty_body.visible = true
		var total_val := _bag_total_value(inventory)
		if total_val > 0:
			_set_label_text(empty_total, "竹筐总估值约 %d 金" % total_val)
			empty_total.visible = true
		else:
			_set_label_text(empty_total, "")
			empty_total.visible = false
		var ship_cnt: int = _as_int(_state.get("shipping_count"), 0)
		if ship_cnt > 0:
			_set_label_text(empty_ship, "出货箱待结 · %d 件" % ship_cnt)
			empty_ship.visible = true
		else:
			_set_label_text(empty_ship, "")
			empty_ship.visible = false
		hero_icon.texture = null
		_set_label_text(category_lbl, "")
		hero_row.visible = false
		_set_label_text(name_label, "")
		name_label.visible = false
		_set_label_text(quality_label, "")
		quality_label.visible = false
		_set_label_text(value_label, "")
		value_label.visible = false
		_set_label_text(cap_label, "")
		cap_label.visible = false
		_set_label_text(fresh_label, "")
		fresh_label.visible = false
		_set_label_text(growing_label, "")
		growing_label.visible = false
		spacer.visible = false
		eat_btn.visible = false
		equip_btn.visible = false
		if is_instance_valid(_swap_button):
			_swap_button.visible = false
		return
	_set_label_text(empty_title, "")
	empty_title.visible = false
	_set_label_text(empty_body, "")
	empty_body.visible = false
	_set_label_text(empty_total, "")
	empty_total.visible = false
	_set_label_text(empty_ship, "")
	empty_ship.visible = false
	hero_icon.texture = _icon(_as_int(item.get("icon"), -1))
	_set_label_text(category_lbl, str(item.get("category", "随身物品")))
	hero_row.visible = true
	_set_label_text(name_label, str(item.get("name", "")))
	name_label.visible = true
	var when := CatchLabel.date(item)
	var quality_text := "%s  ·  %d 件" % [str(item.get("quality_name", "普通品质")), cnt]
	if not when.is_empty(): quality_text += "  ·  " + when
	_set_label_text(quality_label, quality_text)
	quality_label.visible = true
	var unit_val: int = _as_int(item.get("value"), 0)
	if unit_val > 0:
		var val_text := "估值  %d 金 / 件  ·  整叠 %d 金" % [unit_val, unit_val * cnt] if cnt > 1 else "估值  %d 金 / 件" % unit_val
		_set_label_text(value_label, val_text)
		value_label.visible = true
	else:
		_set_label_text(value_label, "")
		value_label.visible = false
	var cap_tag := ""
	var cap_col := MUTED
	var is_equipped: bool = _as_bool(item.get("equipped"))
	var is_equipable: bool = _as_bool(item.get("equipable"))
	var is_edible: bool = _as_bool(item.get("edible"))
	if is_equipped:
		cap_tag = "当前已装备"
		cap_col = GOLD.darkened(0.32)
	elif is_equipable:
		cap_tag = "可装备（按 R 穿戴）"
		cap_col = Color("4a7c7a")
	elif is_edible:
		var gain := _food_gain(item)
		eat_btn.disabled = gain.is_empty()
		eat_btn.text = "留着路上吃" if gain.is_empty() else "F  食用一份"
		if not gain.is_empty(): cap_tag = "现在吃  ·  " + gain
		elif _as_int(item.get("food_buff")) > 0: cap_tag = "已有同样的食效，暂时不用补充"
		elif _as_int(item.get("hp")) > 0: cap_tag = "力气与气血已满"
		else: cap_tag = "力气已满"
		cap_col = MUTED if gain.is_empty() else Color("28643d")
	if not cap_tag.is_empty():
		_set_label_text(cap_label, cap_tag)
		if cap_col != (_bag_detail_widgets["cap_col"] as Color):
			_bag_detail_widgets["cap_col"] = cap_col
			cap_label.add_theme_color_override("font_color", cap_col)
		cap_label.visible = true
	else:
		_set_label_text(cap_label, "")
		cap_label.visible = false
	var is_fresh: bool = _as_bool(item.get("fresh"))
	var fresh_text: String = "新鲜渔获，适合尽早出售" if str(item.get("zhen_sale_status", "")) == "accepted" and is_fresh else ""
	var kept := CatchLabel.forecast(item)
	if not when.is_empty():
		if str(item.get("zhen_sale_status","")) == "not_fresh":
			fresh_text = "已过鲜货收购期，仍可装进出货箱。"
		if not kept.is_empty(): fresh_text = kept if fresh_text.is_empty() else kept + "\n" + fresh_text
	if not fresh_text.is_empty():
		_set_label_text(fresh_label, fresh_text)
		fresh_label.visible = true
	else:
		_set_label_text(fresh_label, "")
		fresh_label.visible = false
	var growing_info := str(item.get("growing_info", ""))
	if is_edible:
		var capacity := "每份可补力气 %d" % _as_int(item.get("stamina"))
		if _as_int(item.get("hp")) > 0: capacity += "、气血 %d" % _as_int(item.get("hp"))
		var effect_name := str(item.get("food_buff_name", ""))
		if not effect_name.is_empty():
			var old_name := str(_state.get("food_buff_name", ""))
			if old_name != "" and old_name != effect_name and _as_int(_state.get("food_buff_days")) > 0:
				capacity += "。会替换现有食效「%s」。" % old_name
			else:
				capacity += "。%s持续 %d 天。" % [effect_name, _as_int(item.get("food_buff_days"))]
		growing_info = capacity
	if not growing_info.is_empty():
		_set_label_text(growing_label, growing_info)
		growing_label.visible = true
	else:
		_set_label_text(growing_label, "")
		growing_label.visible = false
	spacer.visible = true
	eat_btn.visible = is_edible
	equip_btn.visible = is_equipable
	if is_equipable:
		equip_btn.text = "已装备" if is_equipped else "R  装备"
		equip_btn.disabled = is_equipped
	if is_instance_valid(_swap_button):
		_swap_button.text = "E  选为手持物品" if _selected < 9 else "E  与快捷栏 %d 交换" % (_as_int(_state.get("hotbar"), 0) + 1)
		_swap_button.visible = true

func _activate_selected() -> void:
	var inventory: Array = _as_array(_state.get("inventory"))
	if _selected < 0 or _selected >= inventory.size() or not inventory[_selected] is Dictionary or _as_int((inventory[_selected] as Dictionary).get("count"), 0) <= 0:
		show_message("这一格是空的。")
		return
	command.emit("swap", {"slot": _selected})

func set_portrait_provider(provider: Callable) -> void:
	_portraits = provider

func _tide_sign_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tide_sign.accept_event()
		if not is_modal_open(): command.emit("tide_notes", {})

func _tide_line(frame: Control, text: String, at: Vector2, width: float, color: Color, font_size: int = 24) -> Label:
	var line := _label(text, font_size, color)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(line, frame, at, Vector2(width, 32 if font_size >= 18 else 20))
	return line

func set_tide_bell(armed: bool) -> void:
	if is_instance_valid(_tide_shortcut):
		_tide_shortcut.text = "T 潮铃已挂" if armed else "T 看潮笺"
	if not is_instance_valid(_tide_bell) or _tide_bell.disabled: return
	_tide_bell.text = "R  摘下潮铃" if armed else "R  挂上潮铃"
	_tide_bell_hint.text = "已挂好，能赶海时响一次 · 读档后取消" if armed else "本次游玩中，能赶海时提醒一次"

func show_tide_notes(s: Dictionary, note: Dictionary, armed: bool) -> void:
	if is_modal_open(): return
	_start_modal("tide_notes")
	var weather := TideNotes.weather_label(s)
	var sub := "%s   ·   %s   ·   %s   ·   滩涂生态 %d%%" % [s.get("clock", ""), weather, TideNotes.phase(s), _as_int(s.get("ecology_percent"))]
	var frame := _modal_frame("外婆的看潮笺", sub, Vector2(140, 60), Vector2(1000, 600))
	frame.name = "TideNotes"
	_tide_bell = _button("北滩已露出", func() -> void: command.emit("tide_bell", {}))
	_tide_bell.icon = _island.icon("bell")
	_tide_bell.disabled = not armed and TideNotes.ready(s)
	_place(_tide_bell, frame, Vector2(665, 10), Vector2(210, 48))
	_tide_bell_hint = _tide_line(frame, "涨潮后可再挂铃", Vector2(530, 64), 345, MUTED, 12)
	_tide_bell_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	set_tide_bell(armed)
	var edge := Panel.new()
	edge.add_theme_stylebox_override("panel", _island.frame("nav",0,0))
	_place(edge, frame, Vector2(20, 106), Vector2(500, 224))
	var coast := TidePostcard.new()
	coast.setup(s)
	_place(coast, frame, Vector2(24, 110), Vector2(492, 216))

	var sea_ink := Color("275d61")
	_tide_line(frame, "三日低潮", Vector2(546, 103), 160, sea_ink)
	_tide_line(frame, "每日选记一次", Vector2(787, 109), 164, MUTED, 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var entries := _as_array(s.get("tide_forecast"))
	for i: int in range(3):
		var day := _as_dict(entries[i]) if i < entries.size() else {}
		var y := 148 + i * 44
		var passed := TideNotes.elapsed(day, s)
		var mark := str(day.get("time_text", "—"))
		var stamp := "大潮" if _as_bool(day.get("is_spring_tide")) else "常潮"
		if day.is_empty(): stamp = ""
		if passed: stamp = "已过"
		if i == 0 and TideNotes.surge(s): stamp = "禁滩"
		var day_text: String = ["今日", "明日", "后日"][i]
		if day.has("season_name") and day.has("season_day"):
			day_text += "  %s%d日" % [day.season_name, _as_int(day.season_day)]
		var print_ink := MUTED if passed else INK
		_tide_line(frame, day_text, Vector2(546, y), 182, print_ink)
		_tide_line(frame, mark, Vector2(738, y), 93, print_ink)
		_tide_line(frame, stamp, Vector2(858, y), 94, ACCENT if stamp in ["大潮","禁滩"] else MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rule(frame, Vector2(546, y + 36), 405)
	var upcoming := TideNotes.next_low(s)
	var status := "下次低潮约 " + upcoming if not upcoming.is_empty() else "看潮线，等水退"
	if TideNotes.surge(s): status = "台风禁滩，留在岸上"
	elif TideNotes.early_rise(s): status = "潮水初涨，留在近岸"
	elif TideNotes.rising(s) and _as_bool(s.get("flats_walkable")): status = "正在涨潮，留意回程"
	_tide_line(frame, status, Vector2(546, 292), 410, sea_ink)

	var paper := Panel.new()
	paper.add_theme_stylebox_override("panel", _island.frame("book"))
	_place(paper, frame, Vector2(20, 346), Vector2(934, 132))
	_tide_line(frame, str(note.title), Vector2(40, 356), 440, ACCENT)
	var returned := TideNotes.returned(s)
	if returned > 0:
		var stamp := "礁石归位  %d / %d" % [returned, _as_array(s.get("rocks")).size()]
		_tide_line(frame, stamp, Vector2(504, 362), 240, sea_ink, 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tide_line(frame, "——  外婆", Vector2(780, 362), 150, MUTED, 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var message := _label(str(note.lines), 24, INK)
	message.add_theme_constant_override("line_spacing", 4)
	_place(message, frame, Vector2(40, 396), Vector2(890, 72))

	var target := _as_dict(note.get("target"))
	var go := _button(str(note.action) if not target.is_empty() else "收好潮笺", func() -> void:
		if _modal != "tide_notes" or not _progress_guard_kind.is_empty(): return
		if target.is_empty(): close_modal()
		else: command.emit("map_walk", target), true)
	go.icon = _island.icon("ship")
	var book := _button("翻开相关手账", func() -> void:
		if _modal == "tide_notes": command.emit("tide_journal", {"key": note.page}))
	book.icon = _island.icon("book")
	var chart := _button("查看海图", show_map)
	chart.icon = _island.icon("map")
	_place(go, frame, Vector2(20, 494), Vector2(340, 50))
	_place(book, frame, Vector2(376, 494), Vector2(308, 50))
	_place(chart, frame, Vector2(700, 494), Vector2(254, 50))
	_tide_actions = [go, book, chart, _tide_bell]
	_tide_line(frame, "Tab / 左右键  选择      Enter  确定      T / Esc  收起      到达后按 E 互动", Vector2(20, 552), 934, MUTED, 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go.grab_focus()

func _layout_prompt_text() -> void:
	if not is_instance_valid(_shipping_hint): return
	var screen := get_viewport().get_stretch_transform() * _root.get_global_transform_with_canvas()
	var ratio := clampf(screen.x.length(), 0.75, 1.0)
	# A 12 px Fusion Pixel glyph occupies a 16 px line. Even a single
	# missing pixel makes a wrapped Label silently hide the entire line.
	var line_height := maxf(16.0, floorf(20.0 * ratio))
	var width := floorf(282.0 * ratio)
	_prompt_text.scale = Vector2.ONE / ratio
	_prompt_text.position.y = 20.0 - line_height / ratio
	_prompt_text.size = Vector2(width, line_height if _shipping_hint.visible else 2.0 * line_height)
	_shipping_hint.position = Vector2(0, 20)
	_shipping_hint.scale = _prompt_text.scale
	_shipping_hint.size = Vector2(width, line_height)

# At 960×540 a 12px glyph would lose three rows of strokes. Lay the chart
# and fine print out in physical pixels, keeping the same screen footprint.
func _layout_fine_print() -> void:
	var to_screen := get_viewport().get_stretch_transform() * _root.get_global_transform_with_canvas()
	var ratio := clampf(to_screen.x.length(), 0.75, 1.0)
	_layout_prompt_text()
	if is_instance_valid(_notice_text):
		_notice_text.anchor_right = ratio
		_notice_text.anchor_bottom = ratio
		_notice_text.scale = Vector2.ONE / ratio
	if is_instance_valid(_modal_caption):
		_modal_caption.scale = Vector2.ONE / ratio
		_modal_caption.size = Vector2(floorf(_modal_caption_width*ratio),maxf(16.0,floorf(20.0*ratio)))
	if is_instance_valid(_fish_help) and is_instance_valid(_fish_detail):
		_fish_help.scale = Vector2.ONE / ratio
		_fish_help.size = (Vector2(828, 36) * ratio).floor()
		_fish_detail.scale = _fish_help.scale
		_fish_detail.size = (Vector2(792, 88) * ratio).floor()
	if not is_instance_valid(_map_view) or not is_instance_valid(_map_legend):
		return
	_map_view.scale = Vector2.ONE / ratio
	_map_view.size = (Vector2(928, 466) * ratio).floor()
	_map_legend.scale = _map_view.scale
	_map_legend.size = (Vector2(928, 24) * ratio).floor()

func show_cast_space(offer: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("cast_space")
	_cast_controls = preload("res://CastSpace.gd").layout(self, offer, _state.inventory)

func show_movie(ticket:Dictionary)->void:
	if not _progress_guard_kind.is_empty() or ticket.get("ok")!=true:return
	if not ticket.get("season") is int or ticket.season<0 or ticket.season>3:return
	if not ticket.get("guest_id") is int or ticket.guest_id<0 or ticket.guest_id>=28:return
	if not ticket.get("title") is String or not ticket.get("guest_name") is String:return
	if not ticket.get("replay") is bool or not ticket.get("gain") is int:return
	_start_modal("movie_show")
	_shade.color=Color("100f1b")
	_message_age=_message_duration
	_notice.visible=false
	_screening=preload("res://CinemaScreen.gd").new()
	_screening.open(self,ticket)

func show_movie_offer(offer:Dictionary)->void:
	if not _progress_guard_kind.is_empty() or offer.get("ok")!=true:return
	if not offer.get("guests") is Array or offer.guests.is_empty() or offer.guests.size()>18:return
	if not offer.get("season") is int or offer.season<0 or offer.season>3:return
	if not offer.get("token") is int or not offer.get("replay") is bool or not offer.get("title") is String:return
	for person:Variant in offer.guests:
		if not person is Dictionary or not person.get("name") is String or not person.get("id") is int or not person.get("role") is String:return
		if not person.get("known") is bool or not person.get("hearts") is int:return
	_start_modal("movie_offer")
	_cinema_visit=preload("res://CinemaVisit.gd").new()
	_cinema_visit.open(self,offer)

func show_workshop(offer: Dictionary, art: Texture2D = null) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("workshop")
	var picture: Texture2D = art if art else _island.icon("bell")
	_workshop_controls = preload("res://WorkshopSlip.gd").layout(self, offer, picture)

func show_shipping_book(book: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	if _modal == "shipping_book" and _shipping_book != null:
		_shipping_book.update(book)
		return
	_start_modal("shipping_book")
	_shipping_book = ShippingBook.new()
	_shipping_book.attach(self, book)

func _shipping_step(quantity: int) -> void:
	if _modal != "shipping": return
	var count: int = _shipping_slip.count
	var limit := int(_shipping_slip.get("limit", count))
	_shipping_quantity = clampi(quantity, 1, limit)
	_shipping_amount.text = str(_shipping_quantity)
	_shipping_amount.add_theme_font_size_override("font_size", 24 if _shipping_quantity > 99999999 else 36)
	_shipping_keep.text = "留在身上  %d 件" % (count - _shipping_quantity)
	_shipping_income.text = "预计收入  %d 金" % (_shipping_quantity * int(_shipping_slip.unit_price))
	for line: Label in [_shipping_keep, _shipping_income]:
		var long_total := _font != null and _font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x > line.size.x
		line.add_theme_font_size_override("font_size", 12 if long_total else 24)
	_shipping_controls[0].disabled = _shipping_quantity == 1
	_shipping_controls[1].disabled = _shipping_quantity == limit
	_shipping_controls[2].disabled = _shipping_quantity == limit
	_shipping_controls[2].text = "最多" if limit < count else "全部"

func _cancel_shipping() -> void:
	if _modal == "shipping": command.emit("shipping_close", {})

func _submit_shipping() -> void:
	if _modal != "shipping" or not _progress_guard_kind.is_empty() or _shipping_slip.is_empty(): return
	command.emit("ship_amount", {"token": _shipping_slip.token, "quantity": _shipping_quantity})

func show_shipping(offer: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("shipping")
	_shipping_slip = offer.duplicate()
	var frame := _modal_frame("出货箱", "左右键选数量   Home 一件   End 全部   Enter 确定   Esc 取消", Vector2(280, 143), Vector2(720, 434), _cancel_shipping)
	frame.name = "ShippingSlip"
	var paper := Panel.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", _island.frame("book"))
	_place(paper, frame, Vector2(20, 104), Vector2(656, 114))
	var icon := TextureRect.new()
	icon.texture = _icon(int(offer.icon))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(icon, paper, Vector2(18, 21), Vector2(72, 72))
	var name_line := _tide_line(paper, str(offer.name), Vector2(108, 20), 254, INK)
	name_line.clip_text = true
	name_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_line.tooltip_text = str(offer.name)
	name_line.mouse_filter = Control.MOUSE_FILTER_PASS
	_tide_line(paper, "%s  ·  每件 %d 金" % [str(offer.quality_name), int(offer.unit_price)], Vector2(108, 61), 290, MUTED)
	_shipping_income = _tide_line(paper, "", Vector2(314, 20), 320, Color("205052"))
	_shipping_keep = _tide_line(paper, "", Vector2(324, 61), 310, INK)
	for line: Label in [_shipping_income, _shipping_keep]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var decrease := _button("−", func() -> void: _shipping_step(_shipping_quantity - 1))
	var increase := _button("+", func() -> void: _shipping_step(_shipping_quantity + 1))
	var all := _button("全部", func() -> void: _shipping_step(int(_shipping_slip.count)))
	_tide_line(frame, "装入数量", Vector2(30, 244), 128, INK)
	_place(decrease, frame, Vector2(164, 232), Vector2(76, 56))
	_shipping_amount = _label("", 28, INK)
	_shipping_amount.clip_text = true
	_shipping_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shipping_amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_shipping_amount, frame, Vector2(244, 231), Vector2(172, 56))
	_place(increase, frame, Vector2(420, 232), Vector2(76, 56))
	_place(all, frame, Vector2(514, 232), Vector2(162, 56))
	if shipping_book_available and offer.has("shipping_capacity"):
		var note := "已用 %d / %d 格  ·  次日结账前可取回" % [offer.shipping_used, offer.shipping_capacity]
		_tide_line(frame, note, Vector2(30, 295), 483, Color("205052"))
		var book := _button("B 理货", func() -> void: command.emit("shipping_book", {}))
		book.custom_minimum_size.y = 36
		_place(book, frame, Vector2(514, 292), Vector2(162, 40))
	else:
		_tide_line(frame, "次日自动结账。", Vector2(30, 295), 640, INK)
	var cancel := _button("取消", _cancel_shipping)
	var pack := _button("确定装箱", _submit_shipping, true)
	_place(cancel, frame, Vector2(20, 338), Vector2(300, 58))
	_place(pack, frame, Vector2(338, 338), Vector2(338, 58))
	_shipping_controls.assign([decrease, increase, all, cancel, pack])
	_shipping_step(1)
	pack.grab_focus()

func show_map() -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("map")
	var frame := _modal_frame("潮间村海图", "点击地标或人名寻路  ·  Tab 或方向键切换  ·  Enter 出发  ·  M / Esc 返回", Vector2(140, 48), Vector2(1000, 628))
	_map_view = CoastalMapSource.new()
	_map_view.setup(_font)
	_map_view.navigate_to.connect(func(wpos: Vector2, label: String) -> void: command.emit("map_walk", {"pos": wpos, "label": label}))
	_map_view.visit_resident.connect(func(id: int, wpos: Vector2, label: String) -> void:
		command.emit("map_walk", {"pos":wpos, "label":label, "resident":id}))
	_map_view.map_blocked.connect(func(msg: String) -> void: show_message(msg))
	_place(_map_view, frame, Vector2(24, 108), Vector2(928, 466))
	_map_view.set_state(_state)
	_map_legend = _label(_format_map_tide_legend(_state), 16, MUTED)
	_map_legend.mouse_filter = Control.MOUSE_FILTER_PASS
	_map_legend.clip_text = true
	_map_legend.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_map_legend.tooltip_text = _format_tide_tooltip(_state)
	_place(_map_legend, frame, Vector2(24, 582), Vector2(928, 24))
	_layout_fine_print()

func show_dialog(data: Dictionary) -> void:
	_start_modal("dialog")
	_dialog_page_label = null
	_dialog_hearts_label = null
	_dialog_hearts_card = null
	_dialog_social_panel = null
	_dialog_social_content = null
	_dialog_social_hint = null
	_dialog_trade = null
	_dialog_social_date = null
	_dialog_social_propose = null
	_dialog_social_scroll = null
	_dialog_text_scroll = null
	_dialog = data.duplicate(true)
	_dialog_line = 0
	var at := Vector2(180, 374)
	var dimensions := Vector2(920, 276)
	var frame: Control = _modal_frame(str(data.get("name", "村里人")), str(data.get("role", "")), at, dimensions)
	if _portraits.is_valid() and data.get("npc") is int and int(data["npc"]) >= 0:
		var ptex: Texture2D = _portraits.call(int(data["npc"])) as Texture2D
		if ptex != null:
			var pcard := _paper(Vector2(54, 374), Vector2(118, 144), PAPER_LIGHT)
			pcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pcard.add_theme_stylebox_override("panel", _flat_box(PAPER_LIGHT, GOLD, 2, 3, 6, 6, Vector2(2, 3), SEPIA_SHADOW, 12, 8, 12, 8))
			_modal_layer.add_child(pcard)
			var pcontent := Control.new()
			pcontent.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pcontent.custom_minimum_size = Vector2(94, 128)
			pcard.add_child(pcontent)
			var frame_mat := Panel.new()
			frame_mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame_mat.add_theme_stylebox_override("panel", _flat_box(Color("e5c187"), Color("6e3e1e"), 2, 2, 4, 0, Vector2.ZERO, Color.TRANSPARENT, 0, 0, 0, 0))
			_place(frame_mat, pcontent, Vector2(3, 3), Vector2(88, 94))
			var pip_positions: Array[Vector2] = [Vector2(5, 5), Vector2(85, 5), Vector2(5, 91), Vector2(85, 91)]
			for pip_pos: Vector2 in pip_positions:
				var pip := ColorRect.new()
				pip.color = GOLD.lightened(0.22)
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_place(pip, pcontent, pip_pos, Vector2(4, 4))
			var pic := TextureRect.new()
			pic.texture = ptex
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_place(pic, pcontent, Vector2(7, 8), Vector2(80, 84))
			var plabel: Label = _label(str(data.get("name", "")), 16, INK)
			plabel.add_theme_font_size_override("font_size", 16)
			plabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			plabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			plabel.clip_text = true
			plabel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_place(plabel, pcontent, Vector2(0, 100), Vector2(94, 24))
	_dialog_hearts_card = _paper(Vector2(578, 22), Vector2(252, 30), PAPER_LIGHT)
	_dialog_hearts_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_hearts_card.add_theme_stylebox_override("panel", _flat_box(Color("fff1dc"), GOLD, 1, 2, 6, 2, Vector2(0, 1), Color(0.55, 0.34, 0.08, 0.25), 8, 2, 8, 2))
	frame.add_child(_dialog_hearts_card)
	_dialog_hearts_label = _label("", 12, RUST)
	_dialog_hearts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_hearts_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dialog_hearts_label.add_theme_color_override("font_shadow_color", Color(0.28, 0.12, 0.08, 0.38))
	_dialog_hearts_label.add_theme_constant_override("shadow_offset_x", 1)
	_dialog_hearts_label.add_theme_constant_override("shadow_offset_y", 1)
	_dialog_hearts_label.clip_text = true
	_dialog_hearts_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_dialog_hearts_label, frame, Vector2(584, 24), Vector2(240, 26))
	_refresh_dialog_hearts()
	var speech_bg := _paper(Vector2(16, 100), Vector2(848, 86), PAPER_LIGHT)
	speech_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech_bg.add_theme_stylebox_override("panel", _flat_box(PAPER_LIGHT, WOOD, 2, 3, 5, 2, Vector2(1, 2), Color(0.20, 0.11, 0.05, 0.20), 12, 8, 12, 8))
	frame.add_child(speech_bg)
	var speech_trim := ColorRect.new()
	speech_trim.color = GOLD
	speech_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(speech_trim, frame, Vector2(18, 106), Vector2(3, 74))
	_dialog_text_scroll = ScrollContainer.new()
	_dialog_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dialog_text_scroll.focus_mode = Control.FOCUS_ALL
	_place(_dialog_text_scroll, frame, Vector2(26, 104), Vector2(828, 78))
	_dialog_text = _label("", 23)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialog_text_scroll.add_child(_dialog_text)
	_dialog_page_label = _label("", 13, MUTED)
	_dialog_page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dialog_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_dialog_page_label, frame, Vector2(760, 64), Vector2(104, 20))
	_dialog_gift = _button("G  赠礼", func() -> void: command.emit("gift", {"npc": _as_int(_dialog.get("npc"), -1)}))
	_dialog_gift.add_theme_font_size_override("font_size", 24)
	_dialog_gift.clip_text = true
	_dialog_gift.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_dialog_gift, frame, Vector2(20, 196), Vector2(126, 48))
	var can_trade: bool = _as_bool(data.get("can_trade"))
	if can_trade:
		_dialog_trade = _button("看看今日收购", show_trade)
		_dialog_trade.add_theme_font_size_override("font_size", 24)
		_dialog_trade.clip_text = true
		_dialog_trade.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(_dialog_trade, frame, Vector2(160, 196), Vector2(180, 48))
	var can_marry: bool = _as_bool(data.get("can_marry"))
	if can_marry and data.get("npc") is int and int(data["npc"]) >= 0:
		_dialog_social_date = _button("约会", func() -> void: _dialog_social_action("date"))
		_dialog_social_date.clip_text = true
		_dialog_social_date.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(_dialog_social_date, frame, Vector2(350, 196), Vector2(150, 48))
		_dialog_social_propose = _button("求婚", func() -> void: _dialog_social_action("propose"))
		_dialog_social_propose.clip_text = true
		_dialog_social_propose.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(_dialog_social_propose, frame, Vector2(510, 196), Vector2(180, 48))
		_build_dialog_social()
	_dialog_next = _button("E  继续", _advance_dialog, true)
	_dialog_next.add_theme_font_size_override("font_size", 24)
	_dialog_next.clip_text = true
	_dialog_next.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_dialog_next, frame, Vector2(700, 196), Vector2(164, 48))
	_update_dialog_line()
	_dialog_next.grab_focus()

func _build_dialog_social() -> void:
	_dialog_social_panel = _paper(Vector2(180, 216), Vector2(920, 154), PAPER_LIGHT)
	_modal_layer.add_child(_dialog_social_panel)
	_dialog_social_content = Control.new()
	_dialog_social_content.custom_minimum_size = Vector2(896, 138)
	_dialog_social_panel.add_child(_dialog_social_content)
	_dialog_social_status = _label("", 24)
	_place(_dialog_social_status, _dialog_social_content, Vector2(4, 0), Vector2(500, 32))
	_dialog_social_materials = _label("", 24)
	_place(_dialog_social_materials, _dialog_social_content, Vector2(510, 0), Vector2(378, 32))
	_dialog_social_scroll = ScrollContainer.new()
	_dialog_social_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dialog_social_scroll.focus_mode = Control.FOCUS_ALL
	_place(_dialog_social_scroll, _dialog_social_content, Vector2(4, 36), Vector2(880, 76))
	_dialog_social_message = _label("", 24)
	_dialog_social_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_social_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialog_social_message.custom_minimum_size.x = 840
	_dialog_social_scroll.add_child(_dialog_social_message)
	_dialog_social_hint = _label("Tab 选择 · ↑↓ 阅读提示", 12, MUTED)
	_place(_dialog_social_hint, _dialog_social_content, Vector2(4, 118), Vector2(500, 18))
	_refresh_dialog_social()

func _dialog_social_action(action: String) -> void:
	if _modal == "dialog" and _progress_guard_kind.is_empty():
		command.emit(action, {"npc": _dialog.get("npc", -1)})

func update_dialog_social(data: Dictionary) -> void:
	if _modal != "dialog" or not is_instance_valid(_dialog_social_panel) or not _dialog_social_panel.is_inside_tree():
		return
	if data.has("npc") and (not data["npc"] is int or data["npc"] != _dialog.get("npc")):
		return
	for key: String in DIALOG_SOCIAL_KEYS:
		if data.has(key):
			_dialog[key] = data[key]
	if data.has("message"):
		_dialog_social_message.text = str(data["message"])
		_dialog_social_scroll.scroll_vertical = 0
	_refresh_dialog_social()
	_refresh_dialog_hearts()

func _refresh_dialog_hearts() -> void:
	if not is_instance_valid(_dialog_hearts_label):
		return
	var hearts_val: Variant = _dialog.get("hearts")
	if hearts_val is int and int(hearts_val) >= 0:
		var can_marry: bool = _as_bool(_dialog.get("can_marry"))
		var max_h := 12 if can_marry else 10
		var filled := clampi(int(hearts_val), 0, max_h)
		_dialog_hearts_label.text = "%s%s  %d/%d" % ["♥".repeat(filled), "♡".repeat(max_h - filled), filled, max_h]
		var heart_col := Color("c9343a") if filled >= 8 else RUST if filled > 0 else Color("9e5b4c")
		_dialog_hearts_label.add_theme_color_override("font_color", heart_col)
		_dialog_hearts_label.visible = true
	else:
		_dialog_hearts_label.visible = false
	if is_instance_valid(_dialog_hearts_card):
		_dialog_hearts_card.visible = _dialog_hearts_label.visible

func _dialog_social_number(key: String) -> String:
	var value: Variant = _dialog.get(key)
	return str(value) if value is int and value >= 0 else "未知"

func _refresh_dialog_social() -> void:
	var names := {"single": "单身", "dating_this": "交往中", "dating_other": "与他人交往", "engaged_this": "已订婚", "engaged_other": "与他人订婚", "married_this": "已结婚", "married_other": "与他人结婚"}
	var state := str(_dialog.get("relationship_state", ""))
	var relationship: String = str(names.get(state, "未知"))
	var days: Variant = _dialog.get("wedding_days_left")
	if state == "engaged_this" and days is int and (days as int) >= 0:
		relationship += " · %d 天后婚礼" % (days as int)
	_dialog_social_status.text = "关系：%s  好感：%s" % [relationship, _dialog_social_number("hearts")]
	_dialog_social_materials.text = "潮花：%s  红线：%s" % [_dialog_social_number("tide_flower_count"), _dialog_social_number("keepsake_count")]
	for label: Label in [_dialog_social_status, _dialog_social_materials]:
		label.add_theme_font_size_override("font_size", 24)
		var lbl_font: Font = label.get_theme_font("font")
		if lbl_font != null and lbl_font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x > label.size.x:
			label.add_theme_font_size_override("font_size", 12)
	var focused := get_viewport().gui_get_focus_owner()
	var show_msg: bool = not _dialog_social_message.text.is_empty() or focused == _dialog_social_scroll
	_dialog_social_scroll.visible = show_msg
	if is_instance_valid(_dialog_social_panel) and is_instance_valid(_dialog_social_content):
		var panel_h: float = 154.0 if show_msg else 74.0
		var panel_y: float = 216.0 if show_msg else 294.0
		_dialog_social_content.custom_minimum_size = Vector2(896.0, panel_h - 16.0)
		_dialog_social_panel.position = Vector2(180.0, panel_y)
		_dialog_social_panel.size = Vector2(920.0, panel_h)
		_dialog_social_panel.reset_size()
		if is_instance_valid(_dialog_social_hint):
			_dialog_social_hint.position = Vector2(4.0, 118.0 if show_msg else 36.0)
		if is_instance_valid(_notice) and _notice.visible:
			_apply_notice_layout(true)

func _dialog_social_focusables() -> Array[Control]:
	var controls: Array[Control] = []
	for control: Control in [_dialog_gift, _dialog_trade, _dialog_social_date, _dialog_social_propose, _dialog_next, _dialog_social_scroll, _dialog_text_scroll]:
		if is_instance_valid(control) and control.is_visible_in_tree() and (not control is Button or not (control as Button).disabled):
			controls.append(control)
	return controls

func _dialog_social_cycle_focus(backwards: bool) -> void:
	var controls := _dialog_social_focusables()
	if controls.is_empty(): return
	var current := controls.find(get_viewport().gui_get_focus_owner())
	var next := (controls.size() - 1 if backwards else 0) if current < 0 else posmod(current + (-1 if backwards else 1), controls.size())
	controls[next].grab_focus()

func _update_dialog_line() -> void:
	var lines: Array = _as_array(_dialog.get("lines"))
	_dialog_text.text = str(lines[_dialog_line]) if _dialog_line < lines.size() else "今天也顺顺当当地过吧。"
	if is_instance_valid(_dialog_text_scroll):
		_dialog_text_scroll.scroll_vertical = 0
	_dialog_next.text = "E  合上话头" if _dialog_line >= lines.size() - 1 else "E  继续"
	if is_instance_valid(_dialog_page_label):
		_dialog_page_label.visible = lines.size() > 1
		if lines.size() > 1:
			_dialog_page_label.text = "%d / %d" % [mini(_dialog_line + 1, lines.size()), lines.size()]

func _advance_dialog() -> void:
	_dialog_line += 1
	var lines: Array = _as_array(_dialog.get("lines"))
	if _dialog_line >= lines.size():
		close_modal()
	else:
		_update_dialog_line()

func set_trade_result(result: Dictionary) -> void:
	if _modal != "trade" or not is_instance_valid(_trade_summary): return
	_trade_result = result.duplicate(true)
	refresh(_state)

func show_trade() -> void:
	_start_modal("trade")
	_trade_result.clear()
	_trade_context_kind = _as_int(_state.get("trade_kind"), -1)
	var frame := _modal_frame("今日收购", "先看看竹筐里的收获，再决定换些什么", Vector2(215, 80), Vector2(850, 560))
	_trade_gold_label = _header_pill(frame, Vector2(584, 22), "零钱 %d 金" % _as_int(_state.get("money"), 0), 14, ACCENT, GOLD)
	var trade_card := _paper(Vector2(18, 110), Vector2(772, 264), PAPER_LIGHT)
	trade_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(trade_card)
	_trade_scroll = ScrollContainer.new()
	_trade_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_trade_scroll.focus_mode = Control.FOCUS_ALL
	_place(_trade_scroll, frame, Vector2(24, 116), Vector2(760, 252))
	_trade_summary = _label("", 21)
	_trade_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_summary.custom_minimum_size.x = 720
	_trade_scroll.add_child(_trade_summary)
	_trade_scroll_hint = _label("Tab 选择  ·  ↑↓ / PageUp、PageDown  查看收购说明", 12, MUTED)
	_place(_trade_scroll_hint, frame, Vector2(24, 375), Vector2(760, 18))
	_trade_fish_button = _button("1  售卖全部新鲜渔获", func() -> void: command.emit("sell", {"kind": 0}), true)
	_trade_fish_button.disabled = _as_int(_state.get("trade_kind"), -1) != 0
	_place(_trade_fish_button, frame, Vector2(24, 402), Vector2(370, 48))
	_trade_goods_button = _button("2  售卖可交易物资", func() -> void: command.emit("sell", {"kind": 1}))
	_trade_goods_button.disabled = _as_int(_state.get("trade_kind"), -1) != 1
	_place(_trade_goods_button, frame, Vector2(410, 402), Vector2(370, 48))
	_trade_back_button = _button("Esc  返回", close_modal)
	_place(_trade_back_button, frame, Vector2(24, 472), Vector2(756, 42))
	refresh(_state)
	if not _trade_fish_button.disabled:
		_trade_fish_button.grab_focus()
	elif not _trade_goods_button.disabled:
		_trade_goods_button.grab_focus()
	else:
		_trade_back_button.grab_focus()

func _morning_autosave_label() -> String:
	return "清晨自动存档：开启" if _morning_autosave_enabled else "清晨自动存档：关闭"

func set_morning_autosave(enabled: bool) -> void:
	_morning_autosave_enabled = enabled
	if _modal == "pause" and is_instance_valid(_autosave_button):
		_autosave_button.text = _morning_autosave_label()

func show_pause() -> void:
	_start_modal("pause")
	_pause_buttons.clear()
	_autosave_button = null
	var frame := _modal_frame("歇一会儿", "潮水和村里的日子，等你回来再继续", Vector2(380, 52), Vector2(520, 616))
	var snap_card := _paper(Vector2(28, 98), Vector2(440, 38), PAPER_LIGHT)
	snap_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	snap_card.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
	frame.add_child(snap_card)
	var clock_str := str(_state.get("clock", ""))
	var money_val := _as_int(_state.get("money"), 0)
	var used_val := _used_slots()
	var snap_txt := "%s  ·  %d 金  ·  竹筐 %d/24" % [clock_str, money_val, used_val] if not clock_str.is_empty() else "零钱 %d 金  ·  竹筐 %d/24" % [money_val, used_val]
	_pause_snap_label = _label(snap_txt, 15, INK)
	_pause_snap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_snap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_snap_label.clip_text = true
	_pause_snap_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	snap_card.add_child(_pause_snap_label)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 5)
	_place(buttons, frame, Vector2(28, 142), Vector2(440, 396))
	var resume := _button("E  继续游玩", func() -> void:
		close_modal()
		command.emit("resume", {}), true)
	_pause_buttons.append(resume)
	_save_button = _button("S  保存这一天", func() -> void: command.emit("save", {}))
	_pause_buttons.append(_save_button)
	_load_button = _button("L  读取上次记录", func() -> void: command.emit("load", {}))
	var has_save: bool = _as_bool(_state.get("has_save"))
	_load_button.disabled = not has_save
	_pause_buttons.append(_load_button)
	_pause_buttons.append(_button("声音", func() -> void: command.emit("audio_settings", {})))
	_pause_buttons.append(_button("重新开始", show_restart_confirm))
	_pause_buttons.append(_button("P  技能与专精", func() -> void: command.emit("skills", {})))
	_autosave_button = _button(_morning_autosave_label(), func() -> void: command.emit("toggle_morning_autosave", {}))
	_pause_buttons.append(_autosave_button)
	_pause_buttons.append(_button("Q  离开游戏", func() -> void: command.emit("quit", {})))
	for button: Button in _pause_buttons:
		button.custom_minimum_size.y = 42
		buttons.add_child(button)
	_pause_buttons[3 if _pause_return_audio_focus else 0].grab_focus()
	_pause_return_audio_focus = false

func show_audio_settings(settings: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	if _modal == "audio":
		update_audio_settings(settings, str(settings.get("error", "")))
		return
	_start_modal("audio")
	_audio_sliders.clear()
	_audio_value_labels.clear()
	_audio_error_scroll = null
	_audio_error_label = null
	_audio_error_heading = null
	_audio_error_card = null
	var frame := _modal_frame("声音", "调整各类声音  ·  0% 为静音", Vector2(260, 35), Vector2(760, 650), _audio_back)
	var names := ["主音量", "音乐", "环境", "音效"]
	for index: int in range(AUDIO_CHANNELS.size()):
		var channel: String = AUDIO_CHANNELS[index]
		var row_y := 110.0 + index * 65.0
		var arow_card := _paper(Vector2(22, row_y - 4), Vector2(676, 56), PAPER_LIGHT)
		arow_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(arow_card)
		_place(_label(names[index], 24, INK), frame, Vector2(30, row_y + 10), Vector2(120, 40))
		var slider := HSlider.new()
		slider.name = "AudioVolume_" + channel
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.focus_mode = Control.FOCUS_ALL
		var supplied: Variant = settings.get(channel)
		var valid: bool = (supplied is float or supplied is int) and is_finite(float(supplied))
		if valid:
			slider.set_value_no_signal(clampf(float(supplied), 0.0, 1.0))
		else:
			slider.editable = false
			slider.focus_mode = Control.FOCUS_NONE
		_place(slider, frame, Vector2(170, row_y), Vector2(360, 48))
		_audio_sliders.append(slider)
		var value_label := _label("", 24, ACCENT)
		_place(value_label, frame, Vector2(555, row_y + 10), Vector2(110, 40))
		_audio_value_labels.append(value_label)
		if valid: _set_audio_label(index, slider.value)
		else: value_label.text = "不可用"
		slider.value_changed.connect(func(value: float) -> void: _audio_changed(index, value))
	_audio_error_card = _paper(Vector2(22, 366), Vector2(676, 108), PAPER_LIGHT)
	_audio_error_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_audio_error_card.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, RUST, 2))
	frame.add_child(_audio_error_card)
	_audio_error_heading = _label("声音设置提示  ·  Tab 选择后可滚动", 16, RUST)
	_place(_audio_error_heading, frame, Vector2(30, 372), Vector2(660, 24))
	_audio_error_scroll = ScrollContainer.new()
	_audio_error_scroll.name = "AudioSettingsError"
	_audio_error_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(_audio_error_scroll, frame, Vector2(30, 400), Vector2(660, 68))
	_audio_error_label = _label("", 18, RUST)
	_audio_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_audio_error_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_error_scroll.add_child(_audio_error_label)
	_audio_back_button = _button("Esc  返回", _audio_back, true)
	_place(_audio_back_button, frame, Vector2(30, 485), Vector2(660, 48))
	_place(_label("Tab 选择  ·  方向键调整  ·  Enter 返回", 16, MUTED), frame, Vector2(30, 550), Vector2(660, 24))
	update_audio_settings(settings, str(settings.get("error", "")))
	var initial: Control = _audio_back_button
	for slider: HSlider in _audio_sliders:
		if slider.editable:
			initial = slider
			break
	initial.grab_focus()

func update_audio_settings(settings: Dictionary, error: String = "") -> void:
	if _modal != "audio" or _audio_sliders.size() != AUDIO_CHANNELS.size(): return
	var focused := get_viewport().gui_get_focus_owner()
	for index: int in range(AUDIO_CHANNELS.size()):
		var slider := _audio_sliders[index]
		var supplied: Variant = settings.get(AUDIO_CHANNELS[index])
		var valid: bool = (supplied is float or supplied is int) and is_finite(float(supplied))
		slider.editable = valid
		slider.focus_mode = Control.FOCUS_ALL if valid else Control.FOCUS_NONE
		if valid:
			slider.set_value_no_signal(clampf(float(supplied), 0.0, 1.0))
			_set_audio_label(index, slider.value)
		else:
			_audio_value_labels[index].text = "不可用"
	if _audio_error_label.text != error:
		_audio_error_scroll.scroll_vertical = 0
	_audio_error_label.text = error
	_audio_error_heading.visible = not error.is_empty()
	if is_instance_valid(_audio_error_card): _audio_error_card.visible = not error.is_empty()
	_audio_error_scroll.visible = not error.is_empty()
	_audio_error_scroll.focus_mode = Control.FOCUS_ALL if not error.is_empty() else Control.FOCUS_NONE
	if focused is HSlider and _audio_sliders.has(focused) and not (focused as HSlider).editable:
		var fallback: Control = _audio_back_button
		for s: HSlider in _audio_sliders:
			if s.editable:
				fallback = s
				break
		if is_instance_valid(fallback):
			fallback.grab_focus()

func _set_audio_label(index: int, value: float) -> void:
	var pct: int = roundi(value * 100.0)
	_audio_value_labels[index].text = "%d%%" % pct
	_audio_value_labels[index].add_theme_color_override("font_color", MUTED if pct == 0 else ACCENT)

func _audio_changed(index: int, value: float) -> void:
	if _modal != "audio" or not _progress_guard_kind.is_empty() or not _audio_sliders[index].editable: return
	_set_audio_label(index, value)
	command.emit("audio_volume", {"channel": AUDIO_CHANNELS[index], "value": value})

func _audio_back() -> void:
	if _modal != "audio" or not _progress_guard_kind.is_empty(): return
	_pause_return_audio_focus = true
	command.emit("audio_back", {})

func _cycle_focus(controls: Array, backwards: bool = false) -> void:
	var enabled: Array[Control] = []
	for control: Control in controls:
		if not is_instance_valid(control): continue
		if control.focus_mode == Control.FOCUS_NONE: continue
		if control is BaseButton and (control as BaseButton).disabled: continue
		enabled.append(control)
	if enabled.is_empty(): return
	var index := enabled.find(get_viewport().gui_get_focus_owner())
	if index < 0: index = 0 if backwards else -1
	enabled[posmod(index + (-1 if backwards else 1), enabled.size())].grab_focus()

func _scroll_by_key(scroll: ScrollContainer, key: int, line_step: int = 48, page_step: int = -1) -> bool:
	if not is_instance_valid(scroll):
		return false
	if key not in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
		return false
	var actual_page: int = line_step if page_step < 0 else page_step
	var delta: int = -actual_page if key == KEY_PAGEUP else actual_page if key == KEY_PAGEDOWN else -line_step if key == KEY_UP else line_step
	scroll.scroll_vertical += delta
	return true

func _activate_focused_button(allowed: Array = []) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	if not (focused is Button) or (focused as Button).disabled:
		return false
	if not allowed.is_empty() and not allowed.has(focused):
		return false
	(focused as Button).pressed.emit()
	return true

func open_hall(data: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("hall")
	_hall_data.clear()
	_hall_pending = false
	_hall_restore_key = ""
	var frame := _modal_frame("公所收集册", "查看各包需求，明确交出当前手持物。", Vector2(90, 40), Vector2(1100, 640), _close_hall)
	_hall_scroll = ScrollContainer.new()
	_hall_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hall_scroll.focus_mode = Control.FOCUS_ALL
	_place(_hall_scroll, frame, Vector2(24, 106), Vector2(1016, 308))
	_hall_rows = VBoxContainer.new()
	_hall_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hall_rows.add_theme_constant_override("separation", 8)
	_hall_scroll.add_child(_hall_rows)
	var hall_status_card := _paper(Vector2(18, 420), Vector2(1028, 124), PAPER_LIGHT)
	hall_status_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(hall_status_card)
	_hall_status_scroll = ScrollContainer.new()
	_hall_status_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hall_status_scroll.focus_mode = Control.FOCUS_ALL
	_place(_hall_status_scroll, frame, Vector2(24, 426), Vector2(1016, 112))
	var status_rows := VBoxContainer.new()
	status_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hall_status_scroll.add_child(status_rows)
	_hall_status = _book_text(status_rows, "", 18, RUST)
	_hall_reason = _book_text(status_rows, "", 18, MUTED)
	_hall_donate = _button("捐赠手持物 × 1", _donate_hall, true)
	_hall_donate.clip_text = true
	_hall_donate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_hall_donate, frame, Vector2(24, 558), Vector2(480, 48))
	_hall_close = _button("返回", _close_hall)
	_place(_hall_close, frame, Vector2(520, 558), Vector2(520, 48))
	update_hall(data)
	_hall_scroll.grab_focus()

func update_hall(data: Dictionary, message: String = "") -> void:
	if _modal != "hall": return
	var focused := get_viewport().gui_get_focus_owner()
	var old_focus_key := str(focused.get_meta("hall_select_key", "")) if is_instance_valid(focused) else ""
	var was_pending := _hall_pending
	_hall_data = data.duplicate(true)
	if not message.is_empty(): _hall_pending = false
	var previous_scroll := _hall_scroll.scroll_vertical
	_hall_select_buttons.clear()
	_clear_children(_hall_rows)
	var member: Variant = data.get("member")
	var completed: Variant = data.get("completed_count")
	var revision: Variant = data.get("revision")
	var bundles: Variant = data.get("bundles")
	var valid: bool = _as_bool(data.get("ok")) and member is bool and completed is int and (completed as int) >= 0 and (completed as int) <= 6 and revision is int and (revision as int) > 0 and bundles is Array
	if valid:
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 12)
		_hall_rows.add_child(hdr)
		hdr.add_child(_label("已完成 %d / 6 包" % (completed as int), 18, ACCENT))
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 4)
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hdr.add_child(pips)
		for pi: int in range(6):
			var pip := PanelContainer.new()
			pip.custom_minimum_size = Vector2(28, 14)
			pip.add_theme_stylebox_override("panel", _box(GOLD, INK, 1) if pi < (completed as int) else _box(PAPER_DARK, WOOD, 1))
			pips.add_child(pip)
		if member: _book_text(_hall_rows, "已加入潮贸，公所不再接受捐赠。", 18, RUST)
		for raw_bundle: Variant in bundles as Array:
			if not raw_bundle is Dictionary:
				_book_text(_hall_rows, "收集包资料暂不可用。", 18, RUST)
				continue
			var bundle: Dictionary = raw_bundle as Dictionary
			if not bundle.get("id") is int or not bundle.get("name") is String or not bundle.get("done") is bool or not bundle.get("items") is Array or not bundle.get("reward_text") is String:
				_book_text(_hall_rows, "收集包资料暂不可用。", 18, RUST)
				continue
			var bcard := PanelContainer.new()
			bcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bcard.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD, 2) if _as_bool(bundle.get("done")) else _box(PAPER_LIGHT, WOOD, 2))
			_hall_rows.add_child(bcard)
			var brows := VBoxContainer.new()
			brows.add_theme_constant_override("separation", 6)
			bcard.add_child(brows)
			var bhdr := HBoxContainer.new()
			bhdr.add_theme_constant_override("separation", 10)
			brows.add_child(bhdr)
			bhdr.add_child(_label(str(bundle.get("name", "")), 20, INK))
			var bbadge: Label = _label("已完成" if _as_bool(bundle.get("done")) else "进行中", 14, Color("3f7a38") if _as_bool(bundle.get("done")) else ACCENT)
			bbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bhdr.add_child(bbadge)
			for raw_item: Variant in bundle.get("items") as Array:
				if not raw_item is Dictionary:
					_book_text(brows, "需求资料暂不可用。", 18, RUST)
					continue
				var item: Dictionary = raw_item as Dictionary
				if not item.get("item_id") is int or not item.get("name") is String or not item.get("required") is int or _as_int(item.get("required"), 0) != 1 or not item.get("donated") is bool or not item.get("inventory_count") is int or _as_int(item.get("inventory_count"), -1) < 0:
					_book_text(brows, "需求资料暂不可用。", 18, RUST)
					continue
				var icard := PanelContainer.new()
				icard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				icard.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1) if _as_bool(item.get("donated")) else _box(PAPER, WOOD, 1))
				brows.add_child(icard)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				icard.add_child(row)
				_book_text(row, "%s  ·  需求 %d  ·  %s  ·  持有 %d" % [str(item.get("name", "")), _as_int(item.get("required"), 1), "已交" if _as_bool(item.get("donated")) else "未交", _as_int(item.get("inventory_count"), 0)], 18)
				var item_id: int = _as_int(item.get("item_id"), -1)
				var bundle_id: int = _as_int(bundle.get("id"), -1)
				var select := _button("选此物品", func() -> void: _select_hall_item(item_id, bundle_id))
				select.custom_minimum_size = Vector2(132, 42)
				select.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				select.set_meta("hall_select_key", "%d:%d" % [bundle_id, item_id])
				select.disabled = member != false or (completed as int) == 6 or _as_bool(bundle.get("done")) or _as_bool(item.get("donated")) or _as_int(item.get("inventory_count"), 0) <= 0 or _hall_pending or item_id < 0
				row.add_child(select)
				_hall_select_buttons.append(select)
			_book_text(brows, "回报：" + str(bundle.get("reward_text", "")), 15, MUTED)
	else:
		_book_text(_hall_rows, "公所收集资料暂不可用。", 18, RUST)
	_hall_scroll.set_deferred("scroll_vertical", previous_scroll)
	var donation: Variant = data.get("donation")
	var donation_valid: bool = valid and donation is Dictionary and (donation as Dictionary).get("item_id") is int and (donation as Dictionary).get("name") is String and not str((donation as Dictionary).get("name", "")).is_empty() and (donation as Dictionary).get("bundle_id") is int and (donation as Dictionary).get("slot_id") is int and (donation as Dictionary).get("available") is bool and (donation as Dictionary).get("reason") is String
	var target_open := false
	if donation_valid:
		var don_dict: Dictionary = donation as Dictionary
		for raw_b: Variant in bundles as Array:
			if raw_b is Dictionary and (raw_b as Dictionary).get("id") == don_dict.get("bundle_id") and (raw_b as Dictionary).get("done") == false: target_open = true
	_hall_donate.disabled = not donation_valid or member != false or _as_int(completed, -1) == 6 or not target_open or (donation as Dictionary).get("available") != true or _hall_pending
	_hall_donate.text = "捐赠手持物 × 1" if not donation_valid else "捐赠 %s × 1" % str((donation as Dictionary).get("name", ""))
	_hall_reason.text = str((donation as Dictionary).get("reason", "")) if donation_valid else str(data.get("message", "资料暂不可用。"))
	if not message.is_empty():
		_hall_status.text = message
		_hall_status_scroll.scroll_vertical = 0
	if focused == _hall_donate and _hall_donate.disabled: _hall_scroll.grab_focus()
	var focus_key := old_focus_key
	if focus_key.is_empty() and was_pending and not _hall_pending and focused == _hall_scroll: focus_key = _hall_restore_key
	if not focus_key.is_empty():
		var restored := false
		for button: Button in _hall_select_buttons:
			if str(button.get_meta("hall_select_key", "")) == focus_key and not button.disabled:
				button.grab_focus()
				restored = true
				break
		if not restored and not old_focus_key.is_empty(): _hall_scroll.grab_focus()
	if not _hall_pending: _hall_restore_key = ""

func _select_hall_item(item_id: int, bundle_id: int) -> void:
	if _modal != "hall" or not _progress_guard_kind.is_empty() or _hall_pending: return
	var revision: Variant = _hall_data.get("revision")
	if _hall_data.get("ok") != true or not revision is int or (revision as int) <= 0 or _hall_data.get("member") != false or not _hall_data.get("completed_count") is int or _as_int(_hall_data.get("completed_count"), -1) < 0 or _as_int(_hall_data.get("completed_count"), 6) >= 6: return
	var bundles: Variant = _hall_data.get("bundles")
	if not bundles is Array: return
	var allowed := false
	for raw_bundle: Variant in bundles as Array:
		if not raw_bundle is Dictionary: continue
		var bundle: Dictionary = raw_bundle as Dictionary
		if bundle.get("id") != bundle_id or bundle.get("done") != false or not bundle.get("items") is Array: continue
		for raw_item: Variant in bundle.get("items") as Array:
			if raw_item is Dictionary:
				var item: Dictionary = raw_item as Dictionary
				if item.get("item_id") == item_id and item.get("required") == 1 and item.get("donated") == false and item.get("inventory_count") is int and _as_int(item.get("inventory_count"), 0) > 0: allowed = true
	if not allowed or item_id < 0: return
	_hall_pending = true
	_hall_restore_key = "%d:%d" % [bundle_id, item_id]
	_hall_donate.disabled = true
	for button: Button in _hall_select_buttons: button.disabled = true
	_hall_scroll.grab_focus()
	command.emit("hall_select", {"item_id": item_id, "revision": revision})

func _donate_hall() -> void:
	if _modal != "hall" or not _progress_guard_kind.is_empty() or _hall_pending or _hall_donate.disabled: return
	var revision: Variant = _hall_data.get("revision")
	if not revision is int or (revision as int) <= 0: return
	_hall_pending = true
	_hall_donate.disabled = true
	for button: Button in _hall_select_buttons: button.disabled = true
	command.emit("hall_donate", {"revision": revision})

func _close_hall() -> void:
	if _modal != "hall": return
	command.emit("hall_close", {})
	if _modal == "hall": close_modal()

func open_joja(data: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("joja")
	var frame := _modal_frame("潮贸柜台", "先了解价格与后果，再决定是否购买。", Vector2(150, 74), Vector2(980, 570), _close_joja)
	var joja_card := _paper(Vector2(18, 104), Vector2(912, 304), PAPER_LIGHT)
	joja_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(joja_card)
	_joja_scroll = ScrollContainer.new()
	_joja_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_joja_scroll.focus_mode = Control.FOCUS_ALL
	_place(_joja_scroll, frame, Vector2(24, 110), Vector2(900, 292))
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 16)
	_joja_scroll.add_child(rows)
	_joja_info = _book_text(rows, "", 18)
	_joja_result = _book_text(rows, "", 18, RUST)
	_joja_action = _button("资料暂不可用", _buy_joja, true)
	_joja_action.clip_text = true
	_joja_action.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_joja_action, frame, Vector2(24, 424), Vector2(438, 48))
	_joja_close = _button("返回", _close_joja)
	_place(_joja_close, frame, Vector2(482, 424), Vector2(438, 48))
	update_joja(data)
	_joja_scroll.grab_focus()

func update_joja(data: Dictionary, message: String = "") -> void:
	if _modal != "joja": return
	_joja_data = data.duplicate(true)
	_joja_pending = false
	var member: Variant = data.get("member")
	var balance: Variant = data.get("balance")
	var revision: Variant = data.get("revision")
	var valid: bool = member is bool and balance is int and balance >= 0 and revision is int and revision >= 0 and data.get("hall_donations_disabled_after_join") is bool
	var lines: Array[String] = []
	lines.append("余额：%d 金" % balance if balance is int and balance >= 0 else "余额暂不可用")
	lines.append("会员状态：%s" % ("已入会" if member else "未入会") if member is bool else "会员状态暂不可用")
	lines.append("入会后，公所将不再接受捐赠。")
	if member == true: lines.append("公所捐赠目前已关闭。")
	var offer: Variant = data.get("next_repair") if member == true else data.get("membership")
	var offer_valid: bool = valid and offer is Dictionary and offer.get("price") is int and offer.price >= 0 and offer.get("available") is bool and offer.get("reason") is String
	if member == true: offer_valid = offer_valid and offer.get("id") is int and offer.id >= 0 and offer.get("name") is String and not offer.name.is_empty()
	if offer_valid:
		var name: String = offer.name if member == true else "潮贸会员"
		lines.append("%s：%d 金" % [name, offer.price])
		if not offer.reason.is_empty(): lines.append(offer.reason)
		if member == true:
			_joja_action.text = ("核销 %s · 免费" % name) if int(offer.price) == 0 else ("购买 %s · %d 金" % [name, offer.price])
		else:
			_joja_action.text = "确认入会 · %d 金" % offer.price
		_joja_action.disabled = not offer.available
	else:
		lines.append("没有可购买的设施。" if member == true and offer == null and valid else "购买资料暂不可用。")
		_joja_action.text = "暂无可购买项目"
		_joja_action.disabled = true
	_joja_info.text = "\n".join(lines)
	_joja_result.text = message
	_joja_scroll.scroll_vertical = 0
	if get_viewport().gui_get_focus_owner() == _joja_action and _joja_action.disabled:
		_joja_scroll.grab_focus()

func _buy_joja() -> void:
	if _modal != "joja" or not _progress_guard_kind.is_empty() or _joja_pending or _joja_action.disabled: return
	var revision: Variant = _joja_data.get("revision")
	if not revision is int: return
	var member: Variant = _joja_data.get("member")
	var offer: Variant = _joja_data.get("next_repair") if member == true else _joja_data.get("membership")
	if not offer is Dictionary or offer.get("available") != true: return
	_joja_pending = true
	_joja_action.disabled = true
	if member == false:
		command.emit("joja_join", {"revision": revision})
	elif member == true and offer.get("id") is int:
		command.emit("joja_repair", {"id": offer.id, "revision": revision})

func _close_joja() -> void:
	if _modal != "joja": return
	command.emit("joja_close", {})
	if _modal == "joja": close_modal()

func open_museum(data: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("museum")
	_museum_data.clear()
	_museum_selected_id = -1
	_museum_pending = false
	_museum_new_book_key = ""
	var origin := "收网时，留意跟鱼一起带上岸的旧物。" if data.get("cabinet")==0 else "带潮石到铁匠铺，敲开后再来认石头。"
	var frame := _modal_frame("标本屋", origin+"   ↑↓ 选取   Tab 切换   E 确定", Vector2(90, 40), Vector2(1100, 640), _close_museum)
	_museum_jump = _button("N 看随身", _next_museum_item)
	_museum_jump.tooltip_text="只选中随身带着、尚未入柜的下一件"
	_place(_museum_jump,frame,Vector2(579,10),Vector2(220,48))
	_museum_toggle = _button("G 看图录", _toggle_museum_album)
	_museum_toggle.tooltip_text="在清单和展柜图录间切换，保留当前标本"
	_place(_museum_toggle,frame,Vector2(813,10),Vector2(196,48))
	_museum_counts = _label("正在读取收藏资料…", 18, INK)
	_body_copy(_museum_counts,20)
	_museum_counts.clip_text = true
	_museum_counts.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_museum_counts, frame, Vector2(24, 103), Vector2(720, 30))
	_museum_progress_bar = ProgressBar.new()
	_museum_progress_bar.show_percentage = false
	_museum_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_museum_progress_bar.max_value = 108.0
	_museum_progress_bar.value = 0.0
	_museum_progress_bar.add_theme_stylebox_override("fill", _box(GOLD))
	_place(_museum_progress_bar, frame, Vector2(764, 108), Vector2(272, 16))
	_museum_rewards = _label("", 12, Color("653b28"))
	_museum_rewards.clip_text = true
	_museum_rewards.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_body_copy(_museum_rewards,17)
	_place(_museum_rewards,frame,Vector2(24,131),Vector2(1014,27))
	_museum_list = ItemList.new()
	_museum_list.name = "MuseumItems"
	_museum_list.focus_mode = Control.FOCUS_ALL
	_body_copy(_museum_list,18)
	_museum_list.add_theme_stylebox_override("panel",_box(Color("193846")))
	_museum_list.add_theme_stylebox_override("selected",_box(Color("99562c")))
	_museum_list.add_theme_stylebox_override("selected_focus",_box(Color("8f4f27")))
	_museum_list.add_theme_stylebox_override("hovered",_box(Color("346760")))
	_museum_list.add_theme_stylebox_override("hovered_selected",_box(Color("8f4f27")))
	_museum_list.add_theme_stylebox_override("hovered_selected_focus",_box(Color("8f4f27")))
	_museum_list.add_theme_color_override("font_color",Color("fff4d8"))
	_museum_list.add_theme_color_override("font_selected_color",Color("fff8e7"))
	_museum_list.add_theme_color_override("font_hovered_color",Color.WHITE)
	_museum_list.add_theme_color_override("guide_color",Color("395c64"))
	_museum_list.add_theme_constant_override("icon_margin",10)
	_museum_list.add_theme_constant_override("v_separation",5)
	_museum_list.item_selected.connect(_select_museum_item)
	_museum_list.item_clicked.connect(_click_museum_item)
	_place(_museum_list, frame, Vector2(24, 165), Vector2(380, 272))
	_museum_album=CabinetAlbum.new()
	_museum_album.name="CabinetAlbum"
	_museum_album.picked.connect(_choose_museum_id)
	_place(_museum_album,frame,Vector2(24,165),Vector2(380,272))
	var museum_detail_card := _paper(Vector2(414, 160), Vector2(632, 282), PAPER_LIGHT)
	museum_detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(museum_detail_card)
	_museum_plate=Panel.new()
	_museum_plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_museum_plate.add_theme_stylebox_override("panel",_box(Color("234553"),Color("aa713b"),2))
	_place(_museum_plate,frame,Vector2(429,178),Vector2(114,146))
	_museum_picture=TextureRect.new()
	_museum_picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_museum_picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_museum_picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_museum_picture.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_place(_museum_picture,_museum_plate,Vector2(9,8),Vector2(96,96))
	_museum_number=_label("",18,Color("fff1c4"))
	_museum_number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_place(_museum_number,_museum_plate,Vector2(3,105),Vector2(108,32))
	_museum_details_scroll = ScrollContainer.new()
	_museum_details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_museum_details_scroll.focus_mode = Control.FOCUS_ALL
	_place(_museum_details_scroll,frame,Vector2(556,174),Vector2(477,254))
	_museum_details = _label("", 18, INK)
	_museum_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_museum_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_museum_details_scroll.add_child(_museum_details)
	var museum_status_card := _paper(Vector2(18, 440), Vector2(1028, 114), PAPER_LIGHT)
	museum_status_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(museum_status_card)
	_museum_status_scroll = ScrollContainer.new()
	_museum_status_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_museum_status_scroll.focus_mode = Control.FOCUS_ALL
	_place(_museum_status_scroll, frame, Vector2(24, 445), Vector2(1016, 104))
	_museum_status = _label("", 18, RUST)
	_museum_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_museum_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_museum_status_scroll.add_child(_museum_status)
	_museum_donate = _button("捐赠一份", _donate_museum, true)
	_museum_donate.clip_text = true
	_museum_donate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_museum_donate.disabled = true
	_place(_museum_donate, frame, Vector2(24, 558), Vector2(480, 48))
	_museum_close = _button("返回", _close_museum)
	_museum_close.clip_text = true
	_museum_close.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_museum_close, frame, Vector2(520, 558), Vector2(520, 48))
	_museum_read = _button("阅读新书页", _read_museum_book)
	_museum_read.clip_text = true
	_museum_read.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_museum_read, frame, Vector2(366, 558), Vector2(310, 48))
	_museum_read.visible = false
	_museum_read.focus_mode = Control.FOCUS_NONE
	_museum_controls = [_museum_list,_museum_album,_museum_donate,_museum_details_scroll,_museum_status_scroll,_museum_read,_museum_close,_museum_jump,_museum_toggle]
	update_museum(data)
	if _modal != "museum": return
	_museum_list.grab_focus()

func _focus_museum_items() -> void:
	if not is_instance_valid(_museum_album): return
	if _museum_album.visible:
		_museum_album.grab_focus()
	else:
		_museum_list.grab_focus()
		_museum_list.ensure_current_is_visible.call_deferred()

func _toggle_museum_album() -> void:
	if _modal!="museum" or _museum_pending or not _progress_guard_kind.is_empty() or _museum_toggle.disabled: return
	var show_album:=not _museum_album.visible
	_museum_list.visible=not show_album
	_museum_list.focus_mode=Control.FOCUS_NONE if show_album else Control.FOCUS_ALL
	_museum_album.visible=show_album
	_museum_album.focus_mode=Control.FOCUS_ALL if show_album else Control.FOCUS_NONE
	_museum_toggle.text="G 看清单" if show_album else "G 看图录"
	_focus_museum_items()

func _choose_museum_id(item_id:int) -> void:
	if _modal!="museum" or _museum_pending or not _progress_guard_kind.is_empty(): return
	for i:int in _museum_list.item_count:
		if _museum_list.get_item_metadata(i)!=item_id: continue
		_museum_list.select(i)
		_select_museum_item(i)
		if _modal=="museum" and _museum_selected_id==item_id and not _museum_pending and _progress_guard_kind.is_empty():
			_focus_museum_items()
			command.emit("museum_inspect_explicit",{"item_id":item_id})
		return

func _next_museum_item() -> void:
	if _modal!="museum" or _museum_pending or not _progress_guard_kind.is_empty() or _museum_jump.disabled: return
	var ids:Array[int]=[]
	for entry:Dictionary in _museum_album.rows:
		if entry.get("owned_count") is int and entry.owned_count>0 and entry.get("donated")==false:
			ids.append(entry.item_id)
	if not ids.is_empty(): _choose_museum_id(ids[(ids.find(_museum_selected_id)+1)%ids.size()])

func _close_museum() -> void:
	if _modal != "museum": return
	command.emit("museum_close", {})
	if _modal == "museum": close_modal()

func _select_museum_item(index: int) -> void:
	if _modal != "museum" or not _progress_guard_kind.is_empty() or _museum_pending or index < 0 or index >= _museum_list.item_count: return
	var item_id: Variant = _museum_list.get_item_metadata(index)
	if not item_id is int: return
	if item_id != _museum_selected_id: _museum_details_scroll.scroll_vertical = 0
	_museum_selected_id = item_id
	_museum_donate.disabled = true
	_museum_details.text = "正在读取捐赠预览…"
	command.emit("museum_select", {"item_id": item_id})

func _inspect_museum_item(index: int) -> void:
	if _modal != "museum" or not _progress_guard_kind.is_empty() or _museum_pending or index < 0 or index >= _museum_list.item_count: return
	var item_id: Variant = _museum_list.get_item_metadata(index)
	if item_id is int: command.emit("museum_inspect_explicit", {"item_id": item_id})

func _click_museum_item(index: int, _at_position: Vector2, mouse_button: int) -> void:
	if mouse_button == MOUSE_BUTTON_LEFT: _inspect_museum_item(index)

func _donate_museum() -> void:
	if _modal != "museum" or not _progress_guard_kind.is_empty() or _museum_pending or _museum_donate.disabled: return
	var selected: Variant = _museum_data.get("selected")
	var revision: Variant = _museum_data.get("revision")
	if not selected is Dictionary or selected.get("item_id") != _museum_selected_id or selected.get("can_donate") != true or not revision is int: return
	_museum_pending = true
	_museum_donate.disabled = true
	command.emit("museum_donate", {"item_id": _museum_selected_id, "revision": revision})

func _read_museum_book() -> void:
	if _modal != "museum" or not _progress_guard_kind.is_empty() or _museum_new_book_key.is_empty(): return
	command.emit("journal_read", {"content_key": _museum_new_book_key})

func update_museum(data: Dictionary, message: String = "", new_books: Array = []) -> void:
	if _modal != "museum": return
	if data.get("ok") != true:
		var error: String = message if not message.is_empty() else str(data.get("message", "标本屋暂不可用。"))
		_close_museum()
		show_message(error)
		return
	_museum_pending = false
	var has_new_result := not message.is_empty() or not new_books.is_empty()
	var new_titles: Array[String] = []
	if has_new_result:
		_museum_new_book_key = ""
		var seen_keys: Array[String] = []
		for raw_book: Variant in new_books:
			if raw_book is Dictionary:
				var book: Dictionary = raw_book as Dictionary
				var book_id: Variant = book.get("book_id")
				var ckey: String = str(book.get("content_key", ""))
				var btitle: String = str(book.get("title", ""))
				if book_id is int and (book_id as int) >= 0 and (book_id as int) < 21 and ckey == "lost_book:%d" % (book_id as int) and book.get("title") is String and not btitle.is_empty() and ckey not in seen_keys:
					seen_keys.append(ckey)
					if _museum_new_book_key.is_empty(): _museum_new_book_key = ckey
					new_titles.append(btitle)
		_museum_read.visible = not _museum_new_book_key.is_empty()
		if _museum_read.visible: _museum_read.text = "阅读新发现（%d）" % new_titles.size()
		_museum_read.focus_mode = Control.FOCUS_ALL if _museum_read.visible else Control.FOCUS_NONE
		_place_museum_footer(_museum_read.visible)
	_museum_data = data.duplicate(true)
	if is_instance_valid(_museum_progress_bar):
		var ac: Variant = data.get("artifact_count")
		var atot: Variant = data.get("artifact_total")
		var mc: Variant = data.get("mineral_count")
		var mtot: Variant = data.get("mineral_total")
		var dc: Variant = data.get("donated_count")
		var tc: Variant = data.get("total_count")
		if ac is int and atot is int and mc is int and mtot is int and (atot + mtot) > 0:
			# The two beach finds live in the artifact case but only count
			# toward the combined total, including all five reward thresholds.
			var include_beach:bool=tc is int and tc>=ac+mc and tc<=ac+mc+2
			var total_v:=float(atot+mtot)+(2.0 if include_beach else 0.0)
			_museum_progress_bar.max_value=total_v
			_museum_progress_bar.value=clampf(float(tc if include_beach else ac+mc),0.0,total_v)
			_museum_progress_bar.visible = true
		elif dc is int and tc is int and tc > 0:
			_museum_progress_bar.max_value = float(tc)
			_museum_progress_bar.value = clampf(float(dc), 0.0, float(tc))
			_museum_progress_bar.visible = true
		else:
			_museum_progress_bar.visible = false
	_museum_counts.text = "%s    文物 %s / %s    矿物 %s / %s    总捐数 %s" % [str(data.get("cabinet_name", "标本柜")), str(data.get("artifact_count", "—")), str(data.get("artifact_total", "—")), str(data.get("mineral_count", "—")), str(data.get("mineral_total", "—")), str(data.get("total_count", "—"))]
	var shore_count:Variant=data.get("total_count")
	if shore_count is int and data.get("artifact_count") is int and data.get("mineral_count") is int:
		var shore:int=shore_count-data.artifact_count-data.mineral_count
		if shore>=0 and shore<=2:
			_museum_counts.text=_museum_counts.text.replace("总捐数","海边 %d / 2    总捐数" % shore)
	var milestones: Array[String] = []
	for raw_milestone: Variant in _as_array(data.get("milestones")):
		if raw_milestone is Dictionary:
			var milestone: Dictionary = raw_milestone as Dictionary
			if milestone.get("threshold") is int and milestone.get("reached") is bool:
				milestones.append("%d %s" % [_as_int(milestone.get("threshold"), 0), "已达" if _as_bool(milestone.get("reached")) else "未达"])
	_museum_rewards.text = "入柜奖励    " + "  ·  ".join(milestones) if not milestones.is_empty() else ""
	for raw:Variant in _as_array(data.get("milestones")):
		if raw is Dictionary and raw.get("reached")==false and raw.get("reward_name") is String and raw.get("reward_count") is int:
			_museum_rewards.text += "      下次赠礼    %s × %d" % [raw.reward_name,raw.reward_count]
			break
	var focused := get_viewport().gui_get_focus_owner()
	var old_scroll := _museum_list.get_v_scroll_bar().value
	_museum_list.clear()
	var current: Dictionary = {}
	var owned_uncollected: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for raw_entry: Variant in _as_array(data.get("entries")):
		if not raw_entry is Dictionary: continue
		var entry: Dictionary = raw_entry as Dictionary
		if not entry.get("item_id") is int or not entry.get("name") is String: continue
		if entry.get("owned_count") is int and _as_int(entry.get("owned_count"), 0) > 0 and entry.get("donated") is bool and not _as_bool(entry.get("donated")):
			owned_uncollected.append(entry)
		else:
			remaining.append(entry)
	_museum_album.populate(_as_array(data.get("entries")),_museum_selected_id,_icons)
	_museum_jump.disabled=owned_uncollected.is_empty()
	_museum_jump.text="N 看随身 · %d" % owned_uncollected.size() if not _museum_jump.disabled else "没有新标本"
	_museum_toggle.disabled=_museum_album.rows.is_empty() or _museum_album.rows.size()>56
	if _museum_toggle.disabled and _museum_album.visible:
		_museum_album.hide()
		_museum_album.focus_mode=Control.FOCUS_NONE
		_museum_list.show()
		_museum_list.focus_mode=Control.FOCUS_ALL
		_museum_toggle.text="G 看图录"
		_focus_museum_items()
	var ordered_entries: Array[Dictionary] = []
	ordered_entries.append_array(owned_uncollected)
	ordered_entries.append_array(remaining)
	for entry: Dictionary in ordered_entries:
		var index := _museum_list.item_count
		var icon: Texture2D = _icon(_as_int(entry.get("icon"), -1)) if entry.get("icon") is int else null
		var owned: Variant = entry.get("owned_count")
		var owned_text := "持有 %d" % (owned as int) if owned is int and (owned as int) >= 0 else "持有未知"
		var ename: String = str(entry.get("name", ""))
		var eid: int = _as_int(entry.get("item_id"), -1)
		var label:=owned_text if owned!=0 else "未收" if entry.get("donated")==false else "已藏" if entry.get("donated")==true else owned_text
		_museum_list.add_item(" "+label+"  ·  "+ename+("  ·  已藏" if entry.get("donated")==true and label!="已藏" else ""),icon)
		_museum_list.set_item_metadata(index, eid)
		_museum_list.set_item_tooltip(index, owned_text + " · " + ename)
		if eid == _museum_selected_id:
			current = entry
			_museum_list.select(index)
	_museum_list.get_v_scroll_bar().value = old_scroll
	if not current.is_empty() and _museum_list.visible: _museum_list.call_deferred("ensure_current_is_visible")
	var selected: Variant = data.get("selected")
	var selected_matches: bool = selected is Dictionary and selected.get("item_id") == _museum_selected_id and not current.is_empty()
	var can_donate := false
	if selected_matches:
		can_donate = selected.get("can_donate") == true and selected.get("consume_slot") is int and selected.consume_slot >= 0 and selected.get("consume_count_before") is int and selected.consume_count_before > 0 and selected.get("consume_quality_name") is String and not selected.consume_quality_name.is_empty() and data.get("revision") is int
	_museum_donate.disabled = not can_donate
	var art:Texture2D=_icon(_as_int(current.get("icon"),-1))
	_museum_picture.texture=art
	_museum_plate.visible=art!=null
	var number:int=_museum_selected_id-(193 if data.get("cabinet")==1 else 140)
	var category:="矿物" if data.get("cabinet")==1 else "文物"
	_museum_number.text=("%s %02d" % [category,number]) if number>0 and number<=53 else "海边"
	_museum_details_scroll.position=Vector2(556,174) if art else Vector2(434,174)
	_museum_details_scroll.size=Vector2(477,254) if art else Vector2(599,254)
	if current.is_empty():
		var nearby:=owned_uncollected.size()
		_museum_details.text=("随身带着 %d 种新标本\n按 N 看第一件，也可以从左边挑。" % nearby) if nearby>0 else "随身没有可新捐的标本。\n选一件看看，或按 G 翻图录。"
		_museum_details.text+="\n\n同一种只收一次。图录里每组都有\n一篇手记，集得越多，故事越长。"
	else:
		var observation:=str(current.get("description",""))
		_museum_details.text=str(current.get("name",""))+"\n"+(CabinetStories.plate_text(observation) if art else observation)
	if current.is_empty() and selected is Dictionary and selected.get("item_id") == _museum_selected_id and selected.get("reason_message") is String and not selected.reason_message.is_empty():
		_museum_details.text = selected.reason_message
	if not current.is_empty():
		var owned: Variant = current.get("owned_count")
		_museum_details.text += "\n" + ("随身持有：%d 份" % owned if owned is int and owned >= 0 else "持有数量暂不可用")
		var donated: Variant = current.get("donated")
		_museum_details.text += "  ·  " + ("已收藏" if donated == true else "尚未收藏" if donated == false else "收藏状态暂不可用")
		if selected_matches:
			if can_donate:
				_museum_details.text += "\n将扣：背包第 %d 格 · %s · 1 份" % [selected.consume_slot + 1, str(selected.get("consume_quality_name", "品质未知"))]
			if selected.get("reason_message") is String and not selected.reason_message.is_empty():
				_museum_details.text += "\n" + selected.reason_message
			elif selected.get("can_donate") == true and not can_donate:
				_museum_details.text += "\n捐赠信息暂不可用。"
	var previous_status := _museum_status.text
	if has_new_result:
		_museum_status.text = message
		if not new_titles.is_empty():
			_museum_status.text += ("\n" if not _museum_status.text.is_empty() else "") + "新发现：" + "、".join(new_titles)
	else:
		var log_text:=CabinetStories.caption(_museum_album.rows,current,_as_int(data.get("cabinet"),0))
		if log_text.is_empty():
			log_text="小林的图录    ·    ＋ 随身带着     ✓ 已经入柜\n按 G 切换清单与图录。选择标本只会查看详情，按捐赠按钮才会交出一份。"
		_museum_status.text=log_text
	_museum_status.add_theme_color_override("font_color",Color("853826") if has_new_result else Color("234853"))
	if _museum_status.text != previous_status: _museum_status_scroll.scroll_vertical = 0
	if focused == _museum_donate and _museum_donate.disabled:
		_focus_museum_items()
	elif focused == _museum_read and not _museum_read.visible:
		_focus_museum_items()

func _place_museum_footer(has_new_book: bool) -> void:
	_museum_donate.position.x = 24
	_museum_donate.size.x = 326 if has_new_book else 480
	_museum_close.position.x = 692 if has_new_book else 520
	_museum_close.size.x = 348 if has_new_book else 520

func _handle_museum_key(key_event: InputEventKey, key: int) -> bool:
	if key == KEY_ESCAPE:
		_close_museum()
	elif key==KEY_G:
		_toggle_museum_album()
	elif key==KEY_N:
		_next_museum_item()
	elif key == KEY_TAB:
		_cycle_focus(_museum_controls, key_event.shift_pressed)
	elif _museum_album.has_focus():
		_museum_album.navigate(key)
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		if not _activate_focused_button(_museum_controls):
			if get_viewport().gui_get_focus_owner() == _museum_list:
				var selection := _museum_list.get_selected_items()
				if not selection.is_empty(): _inspect_museum_item(int(selection[0]))
	elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == _museum_list and _museum_list.item_count > 0:
			var selection := _museum_list.get_selected_items()
			var index := 0
			if not selection.is_empty():
				var step := 8 if key in [KEY_PAGEUP, KEY_PAGEDOWN] else 1
				index = clampi(int(selection[0]) + (-step if key in [KEY_UP, KEY_PAGEUP] else step), 0, _museum_list.item_count - 1)
			if selection.is_empty() or index != int(selection[0]):
				var item_id: Variant = _museum_list.get_item_metadata(index)
				_museum_list.select(index)
				_museum_list.ensure_current_is_visible()
				_select_museum_item(index)
				if _modal == "museum" and _progress_guard_kind.is_empty() and not _museum_pending and item_id is int:
					command.emit("museum_inspect_explicit", {"item_id": item_id})
		elif focused == _museum_details_scroll:
			_scroll_by_key(_museum_details_scroll, key, 64)
		elif focused == _museum_status_scroll:
			_scroll_by_key(_museum_status_scroll, key, 64)
	return true

func show_geode(data: Dictionary) -> void:
	open_geode(data)

func open_geode(data: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("geode")
	_geode_data.clear()
	_geode_pending = false
	_geode_smith_buttons.clear()
	var frame := _modal_frame("打开潮石 · 铁匠锻造", "在铁砧处开启潮石、熔炼矿锭或升级工具与武器", Vector2(140, 56), Vector2(1000, 608), _close_geode)
	_geode_gold_pill = _header_pill(frame, Vector2(734, 22), "零钱 %d 金" % _as_int(_state.get("money"), 0), 14, ACCENT, GOLD)
	var geode_info_card := _paper(Vector2(18, 102), Vector2(936, 48), PAPER_LIGHT)
	geode_info_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(geode_info_card)
	_geode_result_card = _paper(Vector2(18, 158), Vector2(936, 354), PAPER_LIGHT)
	_geode_result_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_geode_result_card)
	_geode_info = _label("正在读取潮石资料…", 18, INK)
	_geode_info.clip_text = true
	_geode_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_geode_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_geode_info, frame, Vector2(24, 110), Vector2(924, 34))
	_geode_result_scroll = ScrollContainer.new()
	_geode_result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_geode_result_scroll.focus_mode = Control.FOCUS_ALL
	_place(_geode_result_scroll, frame, Vector2(24, 164), Vector2(924, 342))
	_geode_result = _label("", 18, INK)
	_geode_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_geode_result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_geode_result_scroll.add_child(_geode_result)
	_geode_smith_card = _paper(Vector2(18, 304), Vector2(936, 208), PAPER_LIGHT)
	_geode_smith_card.visible = false
	frame.add_child(_geode_smith_card)
	_geode_smith_rows = VBoxContainer.new()
	_geode_smith_rows.add_theme_constant_override("separation", 6)
	_geode_smith_card.add_child(_geode_smith_rows)
	_geode_smith_hint = null
	_geode_open = _button("开一块潮石", _open_one_geode, true)
	_geode_open.clip_text = true
	_geode_open.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_geode_open.disabled = true
	_place(_geode_open, frame, Vector2(24, 526), Vector2(456, 48))
	_geode_close = _button("返回", _close_geode)
	_geode_close.clip_text = true
	_geode_close.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_geode_close, frame, Vector2(496, 526), Vector2(456, 48))
	_geode_controls = [_geode_result_scroll, _geode_open, _geode_close]
	update_geode(data)
	if _modal != "geode": return
	_geode_result_scroll.grab_focus()

func _close_geode() -> void:
	if _modal != "geode": return
	command.emit("geode_close", {})
	if _modal == "geode": close_modal()

func _open_one_geode() -> void:
	if _modal != "geode" or not _progress_guard_kind.is_empty() or _geode_pending or _geode_open.disabled: return
	_geode_pending = true
	_geode_open.disabled = true
	for btn: Button in _geode_smith_buttons:
		if is_instance_valid(btn): btn.disabled = true
	command.emit("open_geode", {})

func _smith_action(action: String, payload: Dictionary) -> void:
	if _modal != "geode" or not _progress_guard_kind.is_empty() or _geode_pending: return
	_geode_pending = true
	_geode_open.disabled = true
	for btn: Button in _geode_smith_buttons:
		if is_instance_valid(btn): btn.disabled = true
	command.emit(action, payload)

func _set_geode_smith_hint(text: String) -> void:
	if is_instance_valid(_geode_smith_hint):
		_set_label_text(_geode_smith_hint, text)

func update_geode(data: Dictionary, message: String = "") -> void:
	if _modal != "geode": return
	if data.get("ok") != true:
		var error: String = message if not message.is_empty() else str(data.get("message", "铁砧暂不可用。"))
		_close_geode()
		show_message(error)
		return
	var focused := get_viewport().gui_get_focus_owner()
	var prev_smith_key := str(focused.get_meta("smith_key", "")) if is_instance_valid(focused) else ""
	_geode_pending = false
	_geode_data = data.duplicate(true)
	if is_instance_valid(_geode_gold_pill):
		var geode_money: int = _as_int(data.get("money", _state.get("money")), 0)
		_set_label_text(_geode_gold_pill, "零钱 %d 金" % geode_money)
	_geode_info.text = "潮石：%s 块    每次消耗：%s 块" % [str(data.get("geode_count", "—")), str(data.get("cost_count", "—"))]
	_geode_open.disabled = not _as_bool(data.get("can_open")) or not data.get("geode_count") is int or _as_int(data.get("geode_count"), 0) < 1 or not data.get("cost_count") is int or _as_int(data.get("cost_count"), 0) != 1
	var lines: Array[String] = []
	if not message.is_empty(): lines.append(message)
	if data.get("description") is String and not str(data["description"]).is_empty(): lines.append(str(data["description"]))
	if data.get("reason_message") is String and not str(data["reason_message"]).is_empty(): lines.append(str(data["reason_message"]))
	var next_geode_text := "\n".join(lines)
	if _geode_result.text != next_geode_text:
		_geode_result.text = next_geode_text
		_geode_result_scroll.scroll_vertical = 0

	_geode_smith_buttons.clear()
	_geode_smith_hint = null
	_clear_children(_geode_smith_rows)
	var raw_smith: Variant = data.get("smith")
	var has_smith: bool = raw_smith is Dictionary and not (raw_smith as Dictionary).is_empty()
	if has_smith:
		var smith: Dictionary = raw_smith as Dictionary
		_geode_result_card.position = Vector2(18, 158)
		_geode_result_card.size = Vector2(936, 138)
		_geode_result_scroll.position = Vector2(24, 164)
		_geode_result_scroll.size = Vector2(924, 126)
		_geode_smith_card.visible = true
		var hdr := _label("铁匠熔炼与装备升级", 16, ACCENT)
		_geode_smith_rows.add_child(hdr)
		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 10)
		_geode_smith_rows.add_child(top_row)
		var default_hint := ""
		var smelt_label := str(smith.get("smelt_label", ""))
		if smelt_label.is_empty(): smelt_label = "熔炼矿石"
		var smelt_btn := _button(smelt_label, func() -> void: _smith_action("smith_smelt", {}), true)
		smelt_btn.custom_minimum_size = Vector2(320, 40)
		smelt_btn.add_theme_font_size_override("font_size", 16)
		smelt_btn.clip_text = true
		smelt_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		smelt_btn.disabled = not _as_bool(smith.get("can_smelt"))
		var smelt_reason := str(smith.get("smelt_reason", ""))
		var smelt_hint := smelt_reason if not smelt_reason.is_empty() else (smelt_label + (" · 可立即熔炼" if not smelt_btn.disabled else " · 暂缺足够矿石"))
		smelt_btn.tooltip_text = smelt_hint
		smelt_btn.focus_entered.connect(func() -> void: _set_geode_smith_hint(smelt_hint))
		smelt_btn.mouse_entered.connect(func() -> void: _set_geode_smith_hint(smelt_hint))
		smelt_btn.set_meta("smith_key", "smelt")
		top_row.add_child(smelt_btn)
		_geode_smith_buttons.append(smelt_btn)
		var wup: Dictionary = _as_dict(smith.get("weapon_upgrade"))
		if not wup.is_empty() and _as_bool(wup.get("available")):
			var wname := str(wup.get("name", "武器升级"))
			var wcost: int = _as_int(wup.get("cost"), 0)
			var wtext := "%s · %d金" % [wname, wcost] if wcost > 0 else wname
			var wbtn := _button(wtext, func() -> void: _smith_action("smith_upgrade_weapon", {}))
			wbtn.custom_minimum_size = Vector2(380, 40)
			wbtn.add_theme_font_size_override("font_size", 16)
			wbtn.clip_text = true
			wbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			wbtn.disabled = not _as_bool(wup.get("can_upgrade"))
			var wreason := str(wup.get("reason", ""))
			wbtn.tooltip_text = wreason
			var whint := ("%s：%s" % [wname, wreason]) if not wreason.is_empty() else ("可升级：" + wtext)
			if default_hint.is_empty() and not wreason.is_empty():
				default_hint = whint
			wbtn.focus_entered.connect(func() -> void: _set_geode_smith_hint(whint))
			wbtn.mouse_entered.connect(func() -> void: _set_geode_smith_hint(whint))
			wbtn.set_meta("smith_key", "weapon")
			top_row.add_child(wbtn)
			_geode_smith_buttons.append(wbtn)
		var tools_arr: Array = _as_array(smith.get("tool_upgrades"))
		if not tools_arr.is_empty():
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 6)
			_geode_smith_rows.add_child(grid)
			for raw_t: Variant in tools_arr:
				if not raw_t is Dictionary: continue
				var t: Dictionary = raw_t as Dictionary
				var tid: int = _as_int(t.get("tool"), -1)
				var tname := str(t.get("name", "工具"))
				var tcost: int = _as_int(t.get("cost"), 0)
				var ttext := "%s · %d金" % [tname, tcost] if tcost > 0 else tname
				var tbtn := _button(ttext, func() -> void: _smith_action("smith_upgrade_tool", {"tool": tid}))
				tbtn.custom_minimum_size = Vector2(296, 38)
				tbtn.add_theme_font_size_override("font_size", 16)
				tbtn.clip_text = true
				tbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				tbtn.disabled = tid < 0 or not _as_bool(t.get("can_upgrade"))
				var treason := str(t.get("reason", ""))
				tbtn.tooltip_text = treason
				var thint := ("%s：%s" % [tname, treason]) if not treason.is_empty() else ("可升级：" + ttext)
				if default_hint.is_empty() and not treason.is_empty():
					default_hint = thint
				tbtn.focus_entered.connect(func() -> void: _set_geode_smith_hint(thint))
				tbtn.mouse_entered.connect(func() -> void: _set_geode_smith_hint(thint))
				tbtn.set_meta("smith_key", "tool:%d" % tid)
				grid.add_child(tbtn)
				_geode_smith_buttons.append(tbtn)
		_geode_smith_hint = _label(default_hint if not default_hint.is_empty() else "Tab 选择熔炼或升级项目查看说明", 16, MUTED)
		_geode_smith_hint.add_theme_font_size_override("font_size", 16)
		_geode_smith_hint.custom_minimum_size = Vector2(900, 22)
		_geode_smith_hint.clip_text = true
		_geode_smith_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_geode_smith_rows.add_child(_geode_smith_hint)
	else:
		_geode_result_card.position = Vector2(18, 158)
		_geode_result_card.size = Vector2(936, 354)
		_geode_result_scroll.position = Vector2(24, 164)
		_geode_result_scroll.size = Vector2(924, 342)
		_geode_smith_card.visible = false

	_geode_controls = [_geode_result_scroll]
	for btn: Button in _geode_smith_buttons:
		_geode_controls.append(btn)
	_geode_controls.append(_geode_open)
	_geode_controls.append(_geode_close)

	if not prev_smith_key.is_empty():
		var restored := false
		for btn: Button in _geode_smith_buttons:
			if str(btn.get_meta("smith_key", "")) == prev_smith_key and not btn.disabled:
				btn.grab_focus()
				restored = true
				break
		if not restored:
			_geode_result_scroll.grab_focus()
	elif get_viewport().gui_get_focus_owner() == _geode_open and _geode_open.disabled:
		_geode_result_scroll.grab_focus()

func _handle_geode_key(key_event: InputEventKey, key: int) -> bool:
	if key == KEY_ESCAPE:
		_close_geode()
	elif key == KEY_TAB:
		_cycle_focus(_geode_controls, key_event.shift_pressed)
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		_activate_focused_button(_geode_controls)
	elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN] and get_viewport().gui_get_focus_owner() == _geode_result_scroll:
		_scroll_by_key(_geode_result_scroll, key, 64)
	return true

# Main forwards real Bridge results; no animal references are inferred from grouped HUD rows.
func photo_subject() -> Dictionary:
	if _modal=="animal_album" and _animal_album: return _animal_album.nearby
	if _modal=="animals": return _animal_selected
	return {}

func show_night_watch(book:Dictionary,from_journal:bool)->void:
	if not telescope_available or not _progress_guard_kind.is_empty():return
	_start_modal("night_watch")
	_notice.visible=false
	_lookout=NightLookout.new()
	_place(_lookout,_modal_layer,Vector2(32,20),Vector2(1216,680))
	_lookout.setup(self,book,from_journal,night_still)

func show_animal_album(store: RefCounted, nearby: Dictionary, developed: Dictionary, direct := false) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("animal_album")
	_notice.visible=false
	var panel := _modal_frame("牧场相册", "小动作、认出我、晚安，各留一张，读外婆的小笺。随拍另存。", Vector2(68,20),Vector2(1144,680),_album_back)
	_body_copy(_modal_caption,16)
	_modal_caption.position.y=55.
	_animal_album=PastureAlbum.new()
	_animal_album.bind(self,panel,store,nearby,developed,direct)

func _album_back() -> void:
	if _modal!="animal_album": return
	if _animal_album and _animal_album.direct: close_modal()
	else: command.emit("animal_return",{})

func return_to_herd(nearby: Dictionary, message := "") -> void:
	close_modal()
	_open_animals()
	if _modal!="animals": return
	if not nearby.is_empty():
		for row: Dictionary in _animal_page.get("animals",[]):
			if row.get("epoch")==nearby.get("epoch") and row.get("area_id")==nearby.get("area_id") and row.get("index")==nearby.get("index"):
				_choose_animal(row)
				break
	if not message.is_empty(): _animal_message.text=message

func _open_animals() -> void:
	if is_modal_open(): return
	show_animal_targets({})
	_animal_autopick = true
	command.emit("animal_targets", {"offset":0, "limit":ANIMAL_PAGE_SIZE})

func show_animal_targets(data: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("animals")
	_animal_last_action = ""
	_animal_autopick = false
	_animal_page = {}
	_animal_selected = {}
	_animal_pending = {}
	_animal_controls.clear()
	var frame := _modal_frame("牧场手记", "走到身边照料，在任一棚门安排放牧。", Vector2(128,35),Vector2(1024,650))
	_notice.visible = false
	_body_copy(_modal_caption,16)
	_animal_count_label = _header_pill(frame,Vector2(744,22),"附近动物",16,INK,WOOD)
	_body_copy(_animal_count_label)
	_pasture_book = PastureBook.new()
	_pasture_book.bind(self,frame)
	_animal_rows = VBoxContainer.new()
	_animal_rows.add_theme_constant_override("separation",2)
	_place(_animal_rows,frame,Vector2(519,146),Vector2(440,300))
	_animal_prev = _button("上一页",func() -> void: _request_animal_page(maxi(0,_as_int(_animal_page.get("offset"),0) - ANIMAL_PAGE_SIZE)))
	_animal_next = _button("下一页",func() -> void: _request_animal_page(_as_int(_animal_page.get("next_offset"),-1)))
	_place(_animal_prev,frame,Vector2(519,450),Vector2(128,48))
	_place(_animal_next,frame,Vector2(831,450),Vector2(128,48))
	_animal_page_label = _label("",16,MUTED)
	_body_copy(_animal_page_label)
	_animal_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_animal_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_animal_page_label,frame,Vector2(650,450),Vector2(178,48))
	_animal_care = _button("照料",func() -> void: _animal_action("care"),true)
	_animal_pet = _button("抚摸",func() -> void: _animal_action("pet"))
	_place(_animal_care,frame,Vector2(40,444),Vector2(207,48))
	_place(_animal_pet,frame,Vector2(258,444),Vector2(200,48))
	_animal_release = _button("放到草地上",func() -> void: _animal_door_action("let_out_animals"),true)
	_animal_recall = _button("提前领回棚里",func() -> void: _animal_door_action("bring_in_animals"))
	_place(_animal_release,frame,Vector2(519,446),Vector2(440,48))
	_place(_animal_recall,frame,Vector2(519,446),Vector2(440,48))
	_animal_next_stop = _button("去找下一只", _walk_to_animal)
	_place(_animal_next_stop,frame,Vector2(519,385),Vector2(440,48))
	for btn: Button in [_animal_care,_animal_pet,_animal_next_stop,_animal_release,_animal_recall,_animal_prev,_animal_next]:
		_body_copy(btn,19)
	_animal_scroll = ScrollContainer.new()
	_animal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_animal_scroll.focus_mode = Control.FOCUS_ALL
	_place(_animal_scroll,frame,Vector2(34,531),Vector2(930,36))
	_animal_message = _label("",18,INK)
	_body_copy(_animal_message,18)
	_animal_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_animal_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_animal_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_animal_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_animal_scroll.add_child(_animal_message)
	_animal_browse = _button("G   翻相册",func() -> void: command.emit("animal_album",{}))
	_animal_photo = _button("V   给它拍照",func() -> void: command.emit("animal_lens",{}))
	_place(_animal_browse,frame,Vector2(24,582),Vector2(246,48))
	_place(_animal_photo,frame,Vector2(730,582),Vector2(246,48))
	for c: Button in [_animal_browse,_animal_photo]: _body_copy(c,19)
	_animal_back = _button("Esc  返回",close_modal)
	_place(_animal_back,frame,Vector2(375,582),Vector2(250,48))
	_animal_controls = [_animal_care,_animal_pet,_animal_prev,_animal_next,_animal_next_stop,_animal_release,_animal_recall,_animal_photo,_animal_browse,_animal_scroll,_animal_back]
	_update_animal_buttons()
	_animal_back.grab_focus()
	if not data.is_empty(): update_animal_targets(data)

func _walk_to_animal() -> void:
	if _modal != "animals" or not _progress_guard_kind.is_empty() or _animal_next_stop.disabled: return
	var hint := _as_dict(_as_dict(_animal_page.get("farm")).get("next"))
	if not hint.is_empty():
		command.emit("animal_walk",{"area":hint.area_id,"index":hint.index,"epoch":hint.epoch})

func _update_animal_buttons() -> void:
	var herd: Dictionary = _as_dict(_state.get("husbandry"))
	_animal_release.disabled = herd.get("can_release_animals") != true
	_animal_recall.disabled = herd.get("can_bring_in_animals") != true or _as_int(_state.get("minute"),360)>=1080
	_animal_prev.disabled = _as_int(_animal_page.get("offset"),0) <= 0
	_animal_next.disabled = _as_int(_animal_page.get("next_offset"),-1) < 0
	var a := _animal_selected
	var adult: bool = a.get("incubating") == false and a.get("can_care") == true
	var meal: bool = a.get("fed") == true or a.get("actual_scene") == "overworld"
	_animal_care.disabled = a.get("incubating") != true and (not adult or a.get("has_room") == false or (meal and a.get("can_collect") != true))
	_animal_pet.disabled = not adult or _as_bool(a.get("petted"))
	_animal_photo.disabled=a.get("incubating")!=false or not a.get("kind") is int
	_animal_photo.text="走近它再拍照" if _animal_photo.disabled else "V   给%s拍照"%str(a.get("name","它"))
	_pasture_book.paint()

func _animal_hint() -> String:
	if not _animal_selected.is_empty():
		if _animal_selected.get("incubating") == true: return "孵化中的蛋不用喂，也不跟着大伙儿去草地。"
		if _animal_selected.get("has_room") == false:
			if _animal_selected.get("petted")==false and _animal_selected.get("room_after_pet")==true:
				return "背包里已有%s%s。摸摸它，品质就一样了，可以一起放。" % [str(_animal_selected.get("pet_quality_name","")),str(_animal_selected.get("product_name",""))]
			return "先回到背包整理一格，再来收这份产物。"
		if _animal_selected.get("needs_care") == false: return "按 H 合上手记，或去看看下一只。"
		if _animal_selected.get("petted") == true: return "再收产物或喂食，今天的照料就完成了。"
		if _animal_selected.get("can_collect") == true: return "心情满 50 能收银星，满 80 能收金星。"
		return "每天第一次抚摸能让心情涨 12 点，最多到 100。"
	if not _animal_recall.disabled and _as_int(_state.get("minute"),360)>=360:
		return "现在领回也能吃饱。留到傍晚，心情最多再涨 8 点。"
	if not _animal_release.disabled: return "两处棚门都能放牧，傍晚六点它们会自己回来。"
	if not _animal_next_stop.disabled: return "“去找”先带你去看还没摸过的动物。到了再按 H 选择照料方式。"
	if _as_int(_as_dict(_animal_page.get("farm")).get("blocked_pickups"),0)>0:
		return "余下的产物放不进背包。腾个位置再来，它们还在。"
	return "按 Tab 切换，按 E 选中，按 Esc 回到村子。"

func _animal_focus(prefer_action := false) -> void:
	var visible: Array = []
	if prefer_action:
		var better := _as_int(_animal_selected.get("pet_quality"),-1)>_as_int(_animal_selected.get("quality"),-1)
		if better and _animal_selected.get("room_after_pet") == true:
			visible = [_animal_pet,_animal_care,_animal_next_stop,_animal_back]
		else:
			visible = [_animal_care,_animal_pet,_animal_next_stop,_animal_back]
	else:
		visible = _animal_rows.get_children() + [_animal_release,_animal_next_stop,_animal_recall,_animal_back]
	for control: Control in visible:
		if control.is_visible_in_tree() and control is Button and not (control as Button).disabled:
			control.grab_focus()
			return

func _clear_animal_rows() -> void:
	for control: Control in _animal_controls.duplicate():
		if is_instance_valid(control) and _animal_rows.is_ancestor_of(control): _animal_controls.erase(control)
	_clear_children(_animal_rows)

func _request_animal_page(offset: int) -> void:
	if _modal != "animals" or not _progress_guard_kind.is_empty() or offset < 0: return
	_animal_selected = {}
	_animal_pending = {}
	_clear_animal_rows()
	_animal_page = {}
	_update_animal_buttons()
	command.emit("animal_targets", {"offset":offset, "limit":ANIMAL_PAGE_SIZE})

func _choose_animal(a: Dictionary) -> void:
	if _modal != "animals" or not _progress_guard_kind.is_empty(): return
	_animal_message.add_theme_color_override("font_color",INK)
	_animal_scroll.scroll_vertical = 0
	_animal_pending = a.duplicate(true)
	_animal_selected = {}
	_update_animal_buttons()
	command.emit("animal_select",{"area":a.area_id,"index":a.index,"epoch":a.epoch})

func _mark_selected_animal() -> void:
	var a := _animal_selected
	var key := "" if a.is_empty() else "%d:%d" % [a.area_id,a.index]
	for btn: Button in _animal_rows.get_children():
		var selected: bool = btn.get_meta("animal_key","") == key
		btn.add_theme_stylebox_override("normal", _island.frame("focus" if selected else "key",10,5))

func update_animal_targets(data: Dictionary, preserve: Dictionary = {}) -> void:
	if _modal != "animals": return
	var auto_pick := _animal_autopick
	_animal_autopick = false
	var ok: bool = _as_bool(data.get("ok"))
	var epoch: Variant = data.get("epoch")
	var rows: Variant = data.get("animals")
	_animal_selected = {}
	_animal_pending = {}
	_clear_animal_rows()
	_animal_page = {}
	if not ok or not epoch is int or not rows is Array or rows.size()>ANIMAL_PAGE_SIZE:
		_animal_message.text = "动物列表暂不可用。" if ok else str(data.get("message","无法读取附近动物。"))
		_animal_count_label.text = "暂不可用"
		_animal_page_label.text = ""
		_update_animal_buttons()
		return
	_animal_page = data.duplicate(true)
	var pick: Dictionary = {}
	var prompt := _as_dict(_state.get("prompt"))
	for raw: Variant in rows:
		if not raw is Dictionary: continue
		var area: Variant = raw.get("area_id")
		var index: Variant = raw.get("index")
		if not area is int or area not in [0,1] or not index is int or index<0 or index>=4096 or raw.get("epoch")!=epoch: continue
		var animal: Dictionary = raw.duplicate(true)
		if preserve.get("epoch")==epoch and preserve.get("area_id")==area and preserve.get("index")==index:
			_animal_selected = animal.duplicate(true)
		if auto_pick and data.has("farm") and (rows.size()==1 or (prompt.get("kind")==35 and prompt.get("animal_area")==area and prompt.get("index")==index)):
			pick = animal
		var btn := _button(PastureBook.row_name(animal),_choose_animal.bind(animal))
		btn.set_meta("animal_key","%d:%d" % [area,index])
		_body_copy(btn,18)
		if _livestock.is_valid():
			btn.icon = _livestock.call(animal) as Texture2D
			btn.add_theme_constant_override("h_separation",12)
			btn.add_theme_constant_override("icon_max_width",42)
		btn.custom_minimum_size.y = 46
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_animal_controls.insert(_animal_rows.get_child_count(),btn)
		_animal_rows.add_child(btn)
	var count := _animal_rows.get_child_count()
	_animal_count_label.text = "本页 %d 只" % count if count>0 else "附近暂无"
	var page_number := maxi(1,_as_int(data.get("offset"),0)/ANIMAL_PAGE_SIZE+1)
	var pages := maxi(1,ceili(_as_int(data.get("total"),count)/float(ANIMAL_PAGE_SIZE)))
	_animal_page_label.text = "%d  /  %d 页" % [page_number,pages]
	_mark_selected_animal()
	_update_animal_buttons()
	if _animal_message.text.is_empty(): _animal_message.text = _animal_hint()
	if not pick.is_empty():
		_choose_animal(pick)
	else:
		_animal_focus(not _animal_selected.is_empty())

func update_animal_selection(result: Dictionary) -> void:
	if _modal != "animals": return
	var ok: bool = _as_bool(result.get("ok"))
	if ok and not _animal_pending.is_empty() and result.get("area_id")==_animal_pending.get("area_id") and result.get("index")==_animal_pending.get("index") and result.get("epoch")==_animal_pending.get("epoch"):
		_animal_selected = _animal_pending.duplicate(true)
		_animal_pending = {}
		_mark_selected_animal()
		_update_animal_buttons()
		_animal_message.text = _animal_hint()
		_animal_message.add_theme_color_override("font_color",INK)
		_animal_focus(true)
	else:
		_animal_selected = {}
		_animal_pending = {}
		_animal_message.text = str(result.get("message","选择未完成。"))
		_request_animal_page(maxi(0,_as_int(_animal_page.get("offset"),0)))

func _animal_door_action(action: String) -> void:
	if _modal != "animals" or not _progress_guard_kind.is_empty(): return
	if action == "let_out_animals" and not _animal_release.disabled: command.emit(action,{})
	elif action == "bring_in_animals" and not _animal_recall.disabled: command.emit(action,{})

func _animal_action(action: String) -> void:
	if _modal != "animals" or not _progress_guard_kind.is_empty() or _animal_selected.is_empty(): return
	if action == "pet" and _animal_pet.disabled: return
	if action == "care" and _animal_care.disabled: return
	_animal_last_action = action
	command.emit("animal_action", {"area":_animal_selected.area_id,"index":_animal_selected.index,"epoch":_animal_selected.epoch,"action":action})

func animal_offset() -> int:
	return maxi(0,_as_int(_animal_page.get("offset"),0))

func update_animal_action(result: Dictionary, fresh: Dictionary = {}) -> void:
	if _modal != "animals": return
	var ok: bool = result.get("ok") == true
	_animal_message.text = str(result.get("message",""))
	_animal_message.add_theme_color_override("font_color",Color("24515b") if ok else Color("952e23"))
	_animal_scroll.scroll_vertical = 0
	if ok and result.get("action")=="collect" and result.has("quality_name"):
		_animal_message.text = "%s%s × 1 放进了背包。" % [result.quality_name,result.product_name]
	if ok and not fresh.is_empty():
		var prior := _animal_selected if result.get("action") not in ["pasture","bring_in"] else {}
		update_animal_targets(fresh,prior)
		if prior.get("petted")==false and _animal_selected.get("petted")==true and result.get("action") in ["pet","care","collect"]:
			if prior.get("index")==_animal_selected.get("index") and prior.get("area_id")==_animal_selected.get("area_id") and prior.get("epoch")==_animal_selected.get("epoch"):
				_pasture_book._painting.nuzzle()
		if result.get("action") in ["pasture","bring_in"]:
			var totals := _as_dict(fresh.get("farm"))
			var outside := _as_int(totals.get("outside"),0)
			if result.action=="pasture":
				_animal_message.text = "两处棚门都打开了，出去吃草的不用再喂。" if outside>0 else "草地没有空位，挪一挪棚外的机器或箱子吧。"
			_animal_back.grab_focus()
	elif not ok:
		_request_animal_page(animal_offset())
	elif _animal_last_action=="pet" and not _animal_selected.is_empty():
		_animal_selected["petted"] = true
		_update_animal_buttons()
	_animal_last_action = ""

# Presentation only: the live session, geometry and outcome come from Core.
func show_fishing(state: Dictionary) -> void:
	if not _progress_guard_kind.is_empty(): return
	var token: Variant = state.get("session_id")
	if not token is int or token <= 0: return
	if _modal == "fishing" and token == _fish_session:
		update_fishing_state(state)
		return
	_start_modal("fishing")
	_fish_session = token
	_fish_detail_sig = ""
	_fish_keys.clear()
	_fish_pointer_axis = 0
	_fish_focus_keys.clear()
	_fish_axis = 0
	var water := _as_int(state.get("water"), -1)
	var headings := ["海湾垂钓", "河畔垂钓", "湖边垂钓", "洞中垂钓", "水道垂钓", "荒滩垂钓"]
	var heading: String = headings[water] if water >= 0 and water < headings.size() else "垂钓"
	var frame := _modal_frame(heading, "移动绿框套住鱼影中间的金线，稳到 55% 后按 E 起网。", Vector2(150, 50), Vector2(980, 620), _cancel_fishing)
	_fish_track = Control.new()
	_fish_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fish_track, frame, Vector2(68, 111), Vector2(820, 144))
	_fish_zone_tint = -1
	_fish_progress_gold = -1
	var rim := Panel.new()
	rim.add_theme_stylebox_override("panel", _box(Color("c07b41"), Color("613c32"), 3))
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(rim, _fish_track, Vector2(-7, -7), _fish_track.size + Vector2(14, 14))
	var plate := preload("res://FishingPlate.gd").new()
	var now := _as_int(_state.get("minute"), 720)
	var background := TextureRect.new()
	background.texture = plate.seabed(water, now < 315 or now >= 1150)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(background, _fish_track, Vector2.ZERO, _fish_track.size)
	_fish_zone = ColorRect.new()
	_fish_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fish_zone, _fish_track, Vector2.ZERO, Vector2.ZERO)
	_fish_marker_outline = ColorRect.new()
	_fish_marker_outline.color = Color("322730")
	_fish_marker_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fish_marker_outline, _fish_track, Vector2.ZERO, Vector2(12, 144))
	_fish_marker = ColorRect.new()
	_fish_marker.color = Color("ffd35c")
	_fish_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fish_marker, _fish_track, Vector2.ZERO, Vector2(8, 144))
	_fish_water = preload("res://FishingWater.gd").new()
	_place(_fish_water, _fish_track, Vector2.ZERO, _fish_track.size)
	_fish_water.setup(plate)
	_fish_progress = ProgressBar.new()
	_fish_progress.min_value = 0.0
	_fish_progress.max_value = 1.0
	_fish_progress.step = 0.0
	# Godot rounds 54.75% up to 55%. At that point Core will still
	# release the fish. The number and the button share Core's decision.
	_fish_progress.show_percentage = false
	_fish_progress.add_theme_stylebox_override("background", _box(Color("433434")))
	_place(_fish_progress, frame, Vector2(68, 274), Vector2(820, 22))
	_fish_threshold_mark = ColorRect.new()
	_fish_threshold_mark.color = Color("ffe29a")
	_fish_threshold_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fish_threshold_mark, _fish_progress, Vector2(449, -1), Vector2(4, 24))
	_fish_status_bg = _paper(Vector2(60, 310), Vector2(836, 48), PAPER_LIGHT)
	_fish_status_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_fish_status_bg)
	_fish_status_tone = -1
	_fish_status = _label("", 24, INK)
	_fish_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fish_status.clip_text = true
	_fish_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_fish_status, frame, Vector2(82, 312), Vector2(644, 42))
	_fish_score = _label("", 24, INK)
	_fish_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fish_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_fish_score, frame, Vector2(722, 312), Vector2(148, 42))
	_fish_up = _button("按住 → / D", func() -> void: pass)
	_fish_down = _button("按住 ← / A", func() -> void: pass)
	_fish_up.button_down.connect(func() -> void: _fishing_pointer(1))
	_fish_down.button_down.connect(func() -> void: _fishing_pointer(-1))
	_fish_up.button_up.connect(func() -> void: _fishing_pointer(0))
	_fish_down.button_up.connect(func() -> void: _fishing_pointer(0))
	_fish_up.mouse_exited.connect(func() -> void: _fishing_pointer(0))
	_fish_down.mouse_exited.connect(func() -> void: _fishing_pointer(0))
	_place(_fish_down, frame, Vector2(66, 374), Vector2(190, 56))
	_place(_fish_up, frame, Vector2(268, 374), Vector2(190, 56))
	_fish_confirm = _button("E  起网", _confirm_fishing)
	_fish_cancel = _button("Esc  收竿", _cancel_fishing)
	_place(_fish_confirm, frame, Vector2(470, 374), Vector2(228, 56))
	_place(_fish_cancel, frame, Vector2(710, 374), Vector2(180, 56))
	_fish_help = _label("← / A 向左     → / D 向右      E 起网      Enter 操作焦点      满条自动收网", 12, MUTED)
	_fish_help.name = "FishingHelp"
	_fish_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fish_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fish_help.clip_text = true
	_place(_fish_help, frame, Vector2(64, 438), Vector2(828, 36))
	var detail_card := _paper(Vector2(60, 481), Vector2(836, 98), PAPER_LIGHT)
	detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_card.add_theme_stylebox_override("panel", _box(Color("f7d79e"), Color("be7d48"), 2))
	frame.add_child(detail_card)
	_fish_detail = _label("", 12, INK)
	_fish_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fish_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fish_detail.clip_text = true
	_place(_fish_detail, frame, Vector2(82, 485), Vector2(792, 88))
	_layout_fine_print()
	_fish_error_scroll = ScrollContainer.new()
	_fish_error_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_fish_error_scroll.focus_mode = Control.FOCUS_NONE
	_fish_error_scroll.visible = false
	_place(_fish_error_scroll, frame, Vector2(68, 438), Vector2(820, 38))
	_fish_error_text = _label("", 18, RUST)
	_fish_error_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fish_error_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fish_error_scroll.add_child(_fish_error_text)
	_fish_controls = [_fish_down, _fish_up, _fish_confirm, _fish_cancel, _fish_error_scroll]
	update_fishing_state(state)
	if _fish_confirm.disabled: _fish_cancel.grab_focus()
	else: _fish_confirm.grab_focus()

func _fish_number(data: Dictionary, name: String) -> Variant:
	var value: Variant = data.get(name)
	if (value is float or value is int) and is_finite(float(value)): return float(value)
	return null

func update_fishing_state(state: Dictionary) -> void:
	if _modal != "fishing" or state.get("session_id") != _fish_session: return
	var left: Variant = _fish_number(state, "bar_min")
	var right: Variant = _fish_number(state, "bar_max")
	var fish: Variant = _fish_number(state, "fish_center")
	var progress: Variant = _fish_number(state, "progress")
	var valid := left != null and right != null and fish != null and progress != null
	if valid:
		valid = left >= 0.0 and right <= 1.0 and left <= right and fish >= 0.0 and fish <= 1.0 and progress >= 0.0 and progress <= 1.0
	var inside: bool = _as_bool(state.get("inside"))
	var can_confirm: bool = _as_bool(state.get("can_confirm"))
	if is_instance_valid(_fish_threshold_mark):
		_fish_threshold_mark.visible = valid
	_fish_track.visible = valid
	_fish_progress.visible = valid
	if valid:
		var width := _fish_track.size.x
		_fish_zone.position = Vector2(float(left) * width, 0)
		_fish_zone.size = Vector2((float(right) - float(left)) * width, _fish_track.size.y)
		_fish_marker.position = Vector2(clampf(float(fish) * width - 4.0, 0.0, width - 8.0), 0)
		_fish_marker_outline.position = Vector2(clampf(_fish_marker.position.x - 2.0, 0.0, width - 12.0), 0)
		_fish_progress.value = float(progress)
		var permitted: Variant = _fish_number(state, "confirm_threshold")
		var threshold := float(permitted) if permitted != null and permitted > 0.0 and permitted <= 1.0 else 0.55
		_fish_threshold_mark.position.x = width * threshold - 2.0
		var threshold_percent := roundi(threshold * 100.0)
		var percent := floori(float(progress) * 100.0)
		if state.get("can_confirm") is bool and state.get("paused") != true and state.get("active") == true:
			percent = maxi(threshold_percent, percent) if can_confirm else mini(threshold_percent - 1, percent)
		_set_label_text(_fish_score, "%d%%" % percent)
		var inside_i := 1 if inside else 0
		if inside_i != _fish_zone_tint:
			_fish_zone_tint = inside_i
			_fish_zone.color = Color("56e99b73") if inside else Color("ff91403d")
		var gold_i := 1 if can_confirm else 0
		if gold_i != _fish_progress_gold:
			_fish_progress_gold = gold_i
			_fish_progress.add_theme_stylebox_override("fill", _box(Color("cb7927") if can_confirm else Color("227465")))
			_fish_confirm.add_theme_stylebox_override("normal", _island.frame("primary" if can_confirm else "key"))
			_fish_confirm.add_theme_stylebox_override("hover", _island.frame("primary_glow" if can_confirm else "key_glow"))
			for tone_key: String in ["font_color", "font_focus_color", "font_hover_color"]:
				_fish_confirm.add_theme_color_override(tone_key, IslandUI.CREAM if can_confirm else Color("732d20"))
		_fish_water.show_swim(float(left)*width, float(right)*width, float(fish)*width, inside, can_confirm, state.get("paused")==true or state.get("active")!=true)
	else:
		_fish_score.text = ""
	_fish_state = state
	var paused: bool = _as_bool(state.get("paused"))
	var active: bool = _as_bool(state.get("active"))
	var tone := 0
	if valid and active and not paused:
		tone = 2 if can_confirm else 1 if inside else 0
	if tone != _fish_status_tone and is_instance_valid(_fish_status_bg):
		_fish_status_tone = tone
		var border := Color("ad6727") if tone == 2 else Color("307360") if tone == 1 else Color("a15332")
		var tint := Color("ffdc90") if tone == 2 else Color("ddedc7") if tone == 1 else Color("fbe4c6")
		_fish_status_bg.add_theme_stylebox_override("panel", _box(tint, border, 2))
	if paused or not valid or not active: release_fishing_controls()
	_fish_up.disabled = paused or not valid or not active
	_fish_down.disabled = paused or not valid or not active
	_fish_confirm.disabled = paused or not valid or not active
	var status_text := "钓鱼已暂停" if paused else "钓鱼状态暂不可用"
	var confirm_text := "E  起网"
	if active and valid and not paused:
		var movement := "鱼影在框内" if inside else "把框向左移" if fish < left else "把框向右移"
		if can_confirm:
			status_text = "可起网   ·   现在按 E，或等满条自动收网"
			confirm_text = "E  现在起网"
		else:
			status_text = movement + "   ·   尚未稳住，提前起网鱼会跑"
			confirm_text = "E  提前起网"
		# Fish may leave at a scheduled time. This clock stops when paused
		# and says nothing about the hidden species or any random rewards.
		var seconds: Variant = _fish_number(state, "window_seconds")
		if seconds != null and seconds > 0.0 and seconds <= 10.0:
			var duration := "不到 1 秒就游远了" if seconds < 1.0 else "约 %d 秒后游远" % roundi(seconds)
			var signal_text := "可起网，按 E" if can_confirm else movement
			status_text = "%s   ·   鱼群%s" % [signal_text, duration]
	if _fish_confirm.text != confirm_text: _fish_confirm.text = confirm_text
	_set_label_text(_fish_status, status_text)
	var rod: Variant = state.get("rod_name")
	var bait: Variant = state.get("bait_text")
	var bait_name_v: Variant = state.get("bait_name")
	var bait_count_v: Variant = state.get("bait_count")
	var bait_policy_v: Variant = state.get("bait_policy_label")
	var effect: Variant = state.get("bait_effect_text")
	var hooks: Variant = state.get("hooks")
	var hooks_sig := ""
	if hooks is Array:
		var hparts := PackedStringArray()
		for hook: Variant in hooks as Array:
			if hook is String:
				hparts.append(hook as String)
			elif hook is Dictionary:
				var hd := hook as Dictionary
				hparts.append("%s:%s" % [str(hd.get("name", "")), str(hd.get("count", ""))])
		hooks_sig = ",".join(hparts)
	var detail_sig := "%s|%s|%s|%s|%s|%s|%s" % [
		str(rod) if rod is String else "",
		str(bait) if bait is String else "",
		str(bait_name_v) if bait_name_v is String else "",
		str(bait_count_v) if bait_count_v is int else "",
		str(bait_policy_v) if bait_policy_v is String else "",
		str(effect) if effect is String else "",
		hooks_sig,
	]
	if detail_sig != _fish_detail_sig:
		_fish_detail_sig = detail_sig
		var parts: Array[String] = []
		if rod is String and not (rod as String).is_empty(): parts.append("鱼竿：" + (rod as String))
		if bait is String and not (bait as String).is_empty():
			parts.append("鱼饵：" + (bait as String))
		elif bait_name_v is String and not (bait_name_v as String).is_empty():
			var bait_line: String = "鱼饵：" + (bait_name_v as String)
			if bait_count_v is int and (bait_count_v as int) >= 0: bait_line += " × %d" % (bait_count_v as int)
			parts.append(bait_line)
		if bait_policy_v is String and not (bait_policy_v as String).is_empty(): parts.append(bait_policy_v as String)
		if hooks is Array:
			var names: Array[String] = []
			for hook: Variant in hooks as Array:
				if hook is String and not (hook as String).is_empty(): names.append(hook as String)
				elif hook is Dictionary:
					var hd := hook as Dictionary
					if hd.get("name") is String and not str(hd.get("name", "")).is_empty():
						var hook_name: String = str(hd.get("name", ""))
						var hcnt: Variant = hd.get("count")
						if hcnt is int and (hcnt as int) >= 0: hook_name += " × %d" % (hcnt as int)
						names.append(hook_name)
			if not names.is_empty():
				# The bridge lists hooks in equipment priority order.
				parts.append("本竿：" + names[0])
				if names.size() > 1: parts.append("备用：" + "、".join(names.slice(1)))
		var detail_text := "  ·  ".join(parts)
		if effect is String and not (effect as String).is_empty():
			detail_text += ("\n" if not detail_text.is_empty() else "") + (effect as String)
		_set_label_text(_fish_detail, detail_text)

func _fishing_pointer(axis: int) -> void:
	if _modal != "fishing" or not _progress_guard_kind.is_empty() or _fish_state.get("paused") == true: return
	if axis != 0 and _fish_up.disabled: return
	_fish_pointer_axis = axis
	_sync_fishing_hold()

func _sync_fishing_hold() -> void:
	if _modal != "fishing" or not _progress_guard_kind.is_empty(): return
	var up := _fish_keys.has(KEY_D) or _fish_keys.has(KEY_RIGHT) or _fish_keys.has(KEY_W) or _fish_keys.has(KEY_UP) or _fish_pointer_axis == 1 or _fish_focus_keys.values().has(1)
	var down := _fish_keys.has(KEY_A) or _fish_keys.has(KEY_LEFT) or _fish_keys.has(KEY_S) or _fish_keys.has(KEY_DOWN) or _fish_pointer_axis == -1 or _fish_focus_keys.values().has(-1)
	var next := int(up) - int(down)
	if next == _fish_axis: return
	_fish_axis = next
	if next == 0: command.emit("fishing_release", {"session_id":_fish_session})
	else: command.emit("fishing_hold", {"session_id":_fish_session, "axis":next})

func release_fishing_controls() -> void:
	_fish_keys.clear()
	_fish_pointer_axis = 0
	_fish_focus_keys.clear()
	if _fish_axis != 0:
		_fish_axis = 0
		if _modal == "fishing": command.emit("fishing_release", {"session_id":_fish_session})

func _confirm_fishing() -> void:
	if _modal != "fishing" or not _progress_guard_kind.is_empty() or _fish_confirm.disabled: return
	release_fishing_controls()
	command.emit("fishing_confirm", {"session_id":_fish_session})

func _cancel_fishing() -> void:
	if _modal != "fishing" or not _progress_guard_kind.is_empty(): return
	release_fishing_controls()
	command.emit("fishing_cancel", {"session_id":_fish_session})

func _handle_fishing_key(event: InputEventKey, key: int) -> bool:
	if key in [KEY_D, KEY_RIGHT, KEY_W, KEY_UP, KEY_A, KEY_LEFT, KEY_S, KEY_DOWN]:
		if not event.echo:
			if event.pressed and not _fish_up.disabled: _fish_keys[key] = true
			else: _fish_keys.erase(key)
			_sync_fishing_hold()
		return true
	if key in [KEY_ENTER, KEY_KP_ENTER]:
		if event.echo: return true
		if not event.pressed:
			if _fish_focus_keys.has(key):
				_fish_focus_keys.erase(key)
				_sync_fishing_hold()
			return true
		var focused := get_viewport().gui_get_focus_owner()
		if focused == _fish_cancel: _cancel_fishing()
		elif focused == _fish_confirm: _confirm_fishing()
		elif focused == _fish_up and not _fish_up.disabled:
			_fish_focus_keys[key] = 1
			_sync_fishing_hold()
		elif focused == _fish_down and not _fish_down.disabled:
			_fish_focus_keys[key] = -1
			_sync_fishing_hold()
		return true
	if not event.pressed or event.echo: return true
	if key == KEY_TAB: _cycle_focus(_fish_controls, event.shift_pressed)
	elif key in [KEY_PAGEUP, KEY_PAGEDOWN] and _fish_error_scroll.visible:
		_fish_error_scroll.scroll_vertical += -48 if key == KEY_PAGEUP else 48
	elif key == KEY_E: _confirm_fishing()
	elif key == KEY_ESCAPE: _cancel_fishing()
	return true

func update_fishing_result(result: Dictionary) -> void:
	if _modal != "fishing" or result.get("session_id") != _fish_session: return
	var next_state: Variant = result.get("state")
	if not next_state is Dictionary or next_state.get("session_id") != _fish_session:
		if result.get("ok") != true and result.get("message") is String:
			_fish_error_text.text = result.message
			_fish_error_scroll.visible = not result.message.is_empty()
			_fish_help.visible = not _fish_error_scroll.visible
			_fish_error_scroll.focus_mode = Control.FOCUS_ALL if _fish_error_scroll.visible else Control.FOCUS_NONE
		return
	if next_state.get("active") == true or next_state.get("paused") == true:
		update_fishing_state(next_state)
		if result.get("ok") != true and result.get("message") is String:
			_fish_error_text.text = result.message
			_fish_error_scroll.visible = not result.message.is_empty()
			_fish_help.visible = not _fish_error_scroll.visible
			_fish_error_scroll.focus_mode = Control.FOCUS_ALL if _fish_error_scroll.visible else Control.FOCUS_NONE
		return
	if next_state.get("active") != false or next_state.get("paused") != false or next_state.get("phase") != "terminal": return
	release_fishing_controls()
	_start_modal("fishing_result")
	var can_ship: bool = _state.get("scene_key") == "overworld" and not _as_bool(_state.get("in_boat"))
	can_ship = can_ship and (result.get("code") == "inventory_full" or (result.get("code") == "caught" and result.get("ok") == true))
	preload("res://FishingReceipt.gd").show(self, result, next_state, can_ship)

func show_sleep(previews: Array = [], sleep_error: String = "") -> void:
	# A progress guard must retain its original sleep panel and focus.
	if not _progress_guard_kind.is_empty(): return
	_start_modal("sleep")
	_sleep_buttons.clear()
	_sleep_cards.clear()
	_sleep_scrolls.clear()
	_sleep_error_labels.clear()
	_sleep_active = -1
	var frame := _modal_frame("枕着潮声睡一觉", "两种休息方式的期待，来自此刻的生活", Vector2(90, 50), Vector2(1100, 620))
	for kind: int in range(2):
		var preview: Dictionary = previews[kind] if kind < previews.size() and previews[kind] is Dictionary else {}
		var valid: bool = _as_bool(preview.get("ok")) and _as_bool(preview.get("valid"))
		var card := _paper(Vector2(24 + kind * 524, 108), Vector2(500, 352), PAPER_LIGHT)
		card.name = "SleepPreview_" + str(kind)
		frame.add_child(card)
		_sleep_cards.append(card)
		var content := Control.new()
		content.custom_minimum_size = Vector2(476, 336)
		card.add_child(content)
		_place(_label("清晨" if kind == 0 else "下一次退潮", 24, INK), content, Vector2(16, 8), Vector2(304, 32))
		var status_pill := _paper(Vector2(328, 8), Vector2(132, 28), PAPER_LIGHT)
		status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_pill.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, Color("5b9c54") if valid else RUST, 2))
		content.add_child(status_pill)
		var status_lbl := _label("可休息" if valid else "暂不可用", 14, Color("3b7534") if valid else RUST)
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_pill.add_child(status_lbl)
		var wake := "睡到清晨" if kind == 0 else "歇到下一次退潮"
		if valid and (kind == 0 or preview.get("tide_times_known") is bool and preview.get("tide_times_known") == true) and not str(preview.get("wake_display", "")).is_empty():
			wake = "醒来 · " + str(preview.get("wake_display"))
		var scroll := ScrollContainer.new()
		scroll.name = "SleepPreviewText_" + str(kind)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		# A disabled action must not make its explanation inaccessible to keyboard users.
		if not valid:
			scroll.focus_mode = Control.FOCUS_ALL
			scroll.focus_entered.connect(func() -> void: _set_sleep_active(kind))
		_place(scroll, content, Vector2(16, 52), Vector2(444, 220))
		_sleep_scrolls.append(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", 8)
		scroll.add_child(rows)
		_book_text(rows, wake, 18, MUTED)
		if valid:
			_book_text(rows, str(preview.get("opportunity_text", "")), 18, INK)
			var preparation := str(preview.get("preparation_text", ""))
			if not preparation.is_empty(): _book_text(rows, preparation, 18, MUTED)
		else:
			var reason := str(preview.get("message", ""))
			if reason.is_empty(): reason = "暂时无法查看这次休息。"
			_book_text(rows, reason, 18, RUST)
		var error_label := _book_text(rows, "", 18, RUST)
		error_label.name = "SleepActionError_" + str(kind)
		error_label.visible = false
		_sleep_error_labels.append(error_label)
		var button := _button("1  睡到清晨" if kind == 0 else "2  歇到下一次退潮", func() -> void: _submit_sleep(kind), kind == 0)
		button.name = "SleepChoice_" + str(kind)
		button.disabled = not valid
		button.focus_entered.connect(func() -> void: _set_sleep_active(kind))
		_place(button, content, Vector2(16, 282), Vector2(444, 48))
		_sleep_buttons.append(button)
	var help_bg := _paper(Vector2(24, 466), Vector2(1024, 62), PAPER_LIGHT)
	help_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_bg.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
	frame.add_child(help_bg)
	var help := _label("1 清晨  ·  2 退潮  ·  Tab 选择\n↑↓ 滚动  ·  E / Enter 执行  ·  Esc 返回", 16, MUTED)
	help.add_theme_font_size_override("font_size", 16)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	help.clip_text = true
	_place(help, frame, Vector2(36, 470), Vector2(1000, 54))
	_sleep_cancel_button = _button("暂时不睡", close_modal)
	_sleep_cancel_button.focus_entered.connect(func() -> void: _set_sleep_active(-1))
	_place(_sleep_cancel_button, frame, Vector2(24, 536), Vector2(1024, 48))
	var initial := 0 if not _sleep_buttons[0].disabled else 1 if not _sleep_buttons[1].disabled else -1
	if initial >= 0:
		_focus_sleep(initial)
	else:
		_sleep_cancel_button.grab_focus()
	if not sleep_error.is_empty(): show_sleep_error(initial if initial >= 0 else 0, sleep_error)

func _set_sleep_active(kind: int) -> void:
	if _modal != "sleep": return
	if kind < 0 or kind >= _sleep_cards.size():
		_sleep_active = -1
		for index: int in range(_sleep_cards.size()):
			_sleep_cards[index].add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 3))
		return
	_sleep_active = kind
	for index: int in range(_sleep_cards.size()):
		_sleep_cards[index].add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD if index == kind else WOOD, 3))

func _focus_sleep(kind: int) -> void:
	if _modal != "sleep" or kind < 0 or kind >= _sleep_buttons.size(): return
	if not is_instance_valid(_sleep_buttons[kind]) or not is_instance_valid(_sleep_scrolls[kind]): return
	var target: Control = _sleep_scrolls[kind] if _sleep_buttons[kind].disabled else _sleep_buttons[kind]
	target.grab_focus()
	_set_sleep_active(kind)

func _cycle_sleep_focus(backwards: bool) -> void:
	var controls: Array[Control] = []
	for kind: int in range(_sleep_buttons.size()):
		if is_instance_valid(_sleep_buttons[kind]) and is_instance_valid(_sleep_scrolls[kind]):
			controls.append(_sleep_scrolls[kind] if _sleep_buttons[kind].disabled else _sleep_buttons[kind])
	if is_instance_valid(_sleep_cancel_button):
		controls.append(_sleep_cancel_button)
	_cycle_focus(controls, backwards)

func _submit_sleep(kind: int) -> void:
	if _modal != "sleep" or not _progress_guard_kind.is_empty(): return
	if kind < 0 or kind >= _sleep_buttons.size() or not is_instance_valid(_sleep_buttons[kind]) or _sleep_buttons[kind].disabled: return
	command.emit("sleep", {"kind": kind})

func show_sleep_error(kind: int, message: String) -> void:
	# Updating the existing card keeps its focus, other card, and original modal.
	if _modal != "sleep" or kind < 0 or kind >= _sleep_error_labels.size() or message.is_empty(): return
	var error_label := _sleep_error_labels[kind]
	if not is_instance_valid(error_label) or not is_instance_valid(_sleep_scrolls[kind]): return
	error_label.text = message
	error_label.visible = true
	_sleep_scrolls[kind].ensure_control_visible.call_deferred(error_label)

func handle_key(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	var key := key_event.physical_keycode
	if key == 0:
		key = key_event.keycode
	if _modal == "fishing" and _progress_guard_kind.is_empty():
		if key_event.pressed and (key_event.ctrl_pressed or key_event.meta_pressed or key_event.alt_pressed):
			return false
		return _handle_fishing_key(key_event, key)
	if not key_event.pressed or key_event.echo:
		return is_modal_open()
	if key_event.ctrl_pressed or key_event.meta_pressed or key_event.alt_pressed:
		return false
	if not _progress_guard_kind.is_empty():
		if _progress_choice_pending: return true
		if key == KEY_TAB:
			_focus_next_progress_choice(key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			_activate_focused_progress_choice()
		elif _scroll_by_key(_progress_guard_error_scroll, key, 48):
			pass
		elif _progress_guard_kind == "startup":
			if key == KEY_L: _emit_progress_choice("continue")
			elif key == KEY_N: _emit_progress_choice("new_game")
			elif key == KEY_Q: _emit_progress_choice("exit")
			elif key == KEY_LEFT: _step_farm_layout(-1)
			elif key == KEY_RIGHT: _step_farm_layout(1)
		elif _progress_guard_kind == "quit":
			if key == KEY_S: _emit_progress_choice("save_exit")
			elif key == KEY_ESCAPE: _emit_progress_choice("cancel")
		elif _progress_guard_kind == "overwrite":
			if key == KEY_ESCAPE: _emit_progress_choice("cancel")
		return true
	if key == KEY_F8 and is_instance_valid(_note_feedback_button) and _note_feedback_button.visible:
		_toggle_note_feedback()
		return true
	if is_instance_valid(_note_feedback_panel) and _note_feedback_panel.visible:
		var focus := get_viewport().gui_get_focus_owner()
		if key == KEY_ESCAPE:
			_close_note_feedback()
		elif key == KEY_TAB:
			_cycle_focus([_note_feedback_scroll, _note_feedback_close], key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			if focus == _note_feedback_close:
				_note_feedback_close.pressed.emit()
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_note_feedback_scroll, key, 64)
		return true
	if _modal == "shipping_book":
		_shipping_book.handle_key(key)
		return true
	if _modal == "cast_space":
		if key == KEY_ESCAPE: command.emit("cast_space_close", {})
		elif key == KEY_B and _cast_controls.size() == 4: command.emit("cast_bin", {})
		elif key in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			_cycle_focus(_cast_controls, key in [KEY_LEFT, KEY_UP] or (key == KEY_TAB and key_event.shift_pressed))
		elif key in [KEY_ENTER, KEY_KP_ENTER]: _activate_focused_button(_cast_controls)
		return true
	if _modal=="movie_show":
		if is_instance_valid(_screening):_screening.handle(key,key_event.shift_pressed)
		return true
	if _modal=="movie_offer":
		if _cinema_visit!=null:_cinema_visit.handle(key,key_event.shift_pressed)
		return true
	if _modal == "workshop":
		if key == KEY_ESCAPE: command.emit("workshop_close", {})
		elif key in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			_cycle_focus(_workshop_controls, key in [KEY_LEFT, KEY_UP] or (key == KEY_TAB and key_event.shift_pressed))
		elif key in [KEY_ENTER, KEY_KP_ENTER]: _activate_focused_button(_workshop_controls)
		return true
	if _modal == "shipping":
		if key == KEY_ESCAPE: _cancel_shipping()
		elif key == KEY_B and shipping_book_available: command.emit("shipping_book", {})
		elif key == KEY_TAB: _cycle_focus(_shipping_controls, key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER]: _activate_focused_button(_shipping_controls)
		elif key in [KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END]:
			match key:
				KEY_LEFT: _shipping_step(_shipping_quantity - 1)
				KEY_RIGHT: _shipping_step(_shipping_quantity + 1)
				KEY_HOME: _shipping_step(1)
				KEY_END: _shipping_step(int(_shipping_slip.count))
			_shipping_controls.back().grab_focus()
		return true
	if _modal == "tide_notes":
		if key in [KEY_ESCAPE, KEY_T]: close_modal()
		elif key in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			_cycle_focus(_tide_actions, key in [KEY_LEFT, KEY_UP] or (key == KEY_TAB and key_event.shift_pressed))
		elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_activate_focused_button(_tide_actions)
		elif key == KEY_M: show_map()
		elif key == KEY_J: _tide_actions[1].pressed.emit()
		elif key == KEY_R and not _tide_bell.disabled: command.emit("tide_bell", {})
		return true
	if _modal == "hall":
		if key == KEY_ESCAPE:
			_close_hall()
		elif key == KEY_TAB:
			var controls: Array = [_hall_scroll]
			controls.append_array(_hall_select_buttons)
			controls.append_array([_hall_status_scroll, _hall_donate, _hall_close])
			_cycle_focus(controls, key_event.shift_pressed)
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and focused in _hall_select_buttons: _hall_scroll.ensure_control_visible.call_deferred(focused)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button()
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			var focus := get_viewport().gui_get_focus_owner()
			if focus == _hall_status_scroll:
				_scroll_by_key(_hall_status_scroll, key, 64)
			elif focus == _hall_scroll or (is_instance_valid(focus) and is_instance_valid(_hall_scroll) and _hall_scroll.is_ancestor_of(focus)):
				_scroll_by_key(_hall_scroll, key, 64)
		return true
	if _modal == "joja":
		if key == KEY_ESCAPE:
			_close_joja()
		elif key == KEY_TAB:
			_cycle_focus([_joja_scroll, _joja_action, _joja_close], key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button()
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_joja_scroll, key, 64)
		return true
	if _modal == "museum":
		return _handle_museum_key(key_event, key)
	if _modal == "geode":
		return _handle_geode_key(key_event, key)
	if _modal == "fishing_result":
		if key == KEY_Q: command.emit("quit", {})
		elif key == KEY_ESCAPE: close_modal()
		elif key == KEY_TAB: _cycle_focus(_fish_controls, key_event.shift_pressed)
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]: _scroll_by_key(_fish_result_scroll, key, 48)
		elif key == KEY_B and is_instance_valid(_fish_bin_button): _fish_bin_button.pressed.emit()
		elif key == KEY_E: close_modal()
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			if not _activate_focused_button(_fish_controls): close_modal()
		return true
	if _modal=="night_watch" and _lookout:
		_lookout.handle(key,key_event.shift_pressed)
		return true
	if key==KEY_Y and telescope_available and (_modal=="journal" or not is_modal_open()):
		command.emit("night_watch",{})
		return true
	if _modal=="animal_album" and _animal_album:
		_animal_album.handle(key,key_event.shift_pressed)
		return true
	if _modal == "animals":
		var focus := get_viewport().gui_get_focus_owner()
		if key==KEY_G: _animal_browse.pressed.emit(); return true
		if key==KEY_V and not key_event.shift_pressed and not _animal_photo.disabled: _animal_photo.pressed.emit(); return true
		if key in [KEY_ESCAPE,KEY_H]: close_modal()
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
			_activate_focused_button(_animal_controls)
		elif key in [KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN] and focus == _animal_scroll and _animal_scroll.get_v_scroll_bar().visible:
			_scroll_by_key(_animal_scroll,key,48)
		elif key == KEY_PAGEUP and not _animal_prev.disabled:
			_animal_prev.pressed.emit()
		elif key == KEY_PAGEDOWN and not _animal_next.disabled:
			_animal_next.pressed.emit()
		elif key in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var choices: Array = []
			for c: Control in _animal_controls:
				if c == _animal_scroll and not _animal_scroll.get_v_scroll_bar().visible: continue
				if c.is_visible_in_tree(): choices.append(c)
			_cycle_focus(choices,key in [KEY_LEFT,KEY_UP] or (key==KEY_TAB and key_event.shift_pressed))
		return true
	if _modal == "sleep":
		if key == KEY_ESCAPE:
			close_modal()
		elif key == KEY_TAB:
			_cycle_sleep_focus(key_event.shift_pressed)
		elif key == KEY_1:
			_submit_sleep(0)
		elif key == KEY_2:
			_submit_sleep(1)
		elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER]:
			var focused := get_viewport().gui_get_focus_owner()
			if focused == _sleep_cancel_button:
				close_modal()
			elif focused is Button and _sleep_buttons.has(focused as Button):
				_submit_sleep(_sleep_buttons.find(focused as Button))
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN] and _sleep_active >= 0 and _sleep_active < _sleep_scrolls.size():
			_scroll_by_key(_sleep_scrolls[_sleep_active], key, 48)
		return true
	if _modal == "audio":
		if key == KEY_ESCAPE:
			_audio_back()
		elif key == KEY_Q:
			command.emit("quit", {})
		elif key == KEY_TAB:
			var controls: Array[Control] = []
			for slider: HSlider in _audio_sliders: controls.append(slider)
			if is_instance_valid(_audio_error_scroll) and _audio_error_scroll.focus_mode != Control.FOCUS_NONE:
				controls.append(_audio_error_scroll)
			controls.append(_audio_back_button)
			_cycle_focus(controls, key_event.shift_pressed)
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN] and is_instance_valid(_audio_error_scroll) and get_viewport().gui_get_focus_owner() == _audio_error_scroll:
			_scroll_by_key(_audio_error_scroll, key, 48)
		elif key in [KEY_LEFT, KEY_RIGHT]:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is HSlider and _audio_sliders.has(focused):
				(focused as HSlider).value += -0.05 if key == KEY_LEFT else 0.05
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E] and get_viewport().gui_get_focus_owner() == _audio_back_button:
			_audio_back()
		return true
	if _modal == "pause":
		if key == KEY_TAB:
			_cycle_focus(_pause_buttons, key_event.shift_pressed)
		elif key in [KEY_UP, KEY_DOWN]:
			_cycle_focus(_pause_buttons, key == KEY_UP)
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			_activate_focused_button(_pause_buttons)
		elif key == KEY_E:
			close_modal()
			command.emit("resume", {})
		elif key == KEY_S:
			command.emit("save", {})
		elif key == KEY_L and _as_bool(_state.get("has_save")):
			command.emit("load", {})
		elif key == KEY_P:
			command.emit("skills", {})
		elif key == KEY_Q:
			command.emit("quit", {})
		elif key == KEY_ESCAPE:
			close_modal()
		return true
	if _modal == "dialog":
		if key == KEY_TAB:
			_dialog_social_cycle_focus(key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			if not _activate_focused_button(_dialog_social_focusables()):
				var focused := get_viewport().gui_get_focus_owner()
				if focused != _dialog_social_scroll and focused != _dialog_text_scroll:
					_advance_dialog()
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			var focused := get_viewport().gui_get_focus_owner()
			if focused == _dialog_text_scroll and is_instance_valid(_dialog_text_scroll):
				_scroll_by_key(_dialog_text_scroll, key, 48)
			elif is_instance_valid(_dialog_social_scroll) and _dialog_social_scroll.visible:
				_scroll_by_key(_dialog_social_scroll, key, 48)
			elif is_instance_valid(_dialog_text_scroll):
				_scroll_by_key(_dialog_text_scroll, key, 48)
		elif key == KEY_E or key == KEY_SPACE:
			_advance_dialog()
		elif key == KEY_G:
			command.emit("gift", {"npc": _as_int(_dialog.get("npc"), -1)})
		elif key == KEY_ESCAPE:
			close_modal()
		return true
	if _modal == "seeds":
		if key == KEY_ESCAPE: close_modal()
		elif key == KEY_1: _select_supply_tab(false)
		elif key == KEY_2: _select_supply_tab(true)
		elif key == KEY_TAB:
			var controls: Array = [_seed_tab, _supply_tab]
			if _supply_tab_active:
				for id: Variant in _supply_buttons: controls.append(_supply_buttons[id])
				controls.append(_supply_message_scroll)
			else:
				controls.append(_seed_buy_button)
				if is_instance_valid(_seed_varieties_scroll): controls.append(_seed_varieties_scroll)
			_cycle_focus(controls, key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and not (focused as Button).disabled:
				if focused == _seed_tab or focused == _supply_tab or _supply_buttons.values().has(focused) or focused == _seed_buy_button:
					(focused as Button).pressed.emit()
		elif key == KEY_E:
			if not _supply_tab_active and is_instance_valid(_seed_buy_button) and not _seed_buy_button.disabled:
				command.emit("buy_seed",{})
			elif _supply_tab_active:
				_activate_focused_button(_supply_buttons.values())
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			if _supply_tab_active:
				_scroll_by_key(_supply_message_scroll, key, 48)
			else:
				_scroll_by_key(_seed_varieties_scroll, key, 48)
		return true
	if _modal == "journal":
		if key == KEY_ESCAPE or key == KEY_J:
			close_modal()
		elif key >= KEY_1 and key <= KEY_3:
			_select_book_tab(int(key - KEY_1))
		elif _book_tab == 0:
			if key in [KEY_TAB, KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_ENTER, KEY_KP_ENTER]:
				_handle_book_reading_key(key_event, key)
			elif key == KEY_LEFT or key == KEY_RIGHT:
				_user_select_book_page(_book_page + (-1 if key == KEY_LEFT else 1), false)
		else:
			if key == KEY_TAB:
				var jcontrols: Array[Control] = []
				for tb: Button in _book_tabs: jcontrols.append(tb)
				if is_instance_valid(_book_tab_scroll): jcontrols.append(_book_tab_scroll)
				_cycle_focus(jcontrols, key_event.shift_pressed)
			elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
				_scroll_by_key(_book_tab_scroll, key, 64, 160)
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				_activate_focused_button(_book_tabs)
		return true
	if _modal == "skills":
		if key == KEY_ESCAPE or key == KEY_P:
			close_modal()
		elif key == KEY_TAB:
			_cycle_focus(_skills_controls, key_event.shift_pressed)
		elif key in [KEY_1, KEY_2]:
			var pending: Dictionary = _as_dict(_skills_data.get("pending"))
			if not pending.is_empty():
				command.emit("choose_profession", {
					"skill_id": _as_int(pending.get("skill_id"), -1),
					"ten": _as_bool(pending.get("ten")),
					"branch": 1 if key == KEY_1 else 2
				})
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button(_skills_controls)
		return true
	if _modal == "restart":
		if key == KEY_LEFT: _step_farm_layout(-1)
		elif key == KEY_RIGHT: _step_farm_layout(1)
		elif key == KEY_TAB: _cycle_focus(_restart_controls, key_event.shift_pressed)
		elif key in [KEY_UP, KEY_DOWN]: _cycle_focus(_restart_controls, key == KEY_UP)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button(_restart_controls)
		elif key == KEY_ESCAPE: close_modal()
		return true
	if _modal == "cook" and _kitchen != null:
		_kitchen.handle_key(key,key_event.shift_pressed)
		return true
	if _modal == "craft":
		if key == KEY_ESCAPE:
			close_modal()
		elif key == KEY_TAB:
			_cycle_focus(_recipe_controls, key_event.shift_pressed)
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and is_instance_valid(_recipe_scroll) and _recipe_scroll.is_ancestor_of(focused):
				_recipe_scroll.ensure_control_visible.call_deferred(focused)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button(_recipe_controls)
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_recipe_scroll, key, 64, 160)
		return true
	if _modal == "quests":
		if key == KEY_ESCAPE:
			close_modal()
		elif key == KEY_TAB:
			_cycle_focus(_quests_controls, key_event.shift_pressed)
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and is_instance_valid(_quests_scroll) and _quests_scroll.is_ancestor_of(focused):
				_quests_scroll.ensure_control_visible.call_deferred(focused)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button(_quests_controls)
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_quests_scroll, key, 64, 160)
		return true
	if _modal == "elevator":
		if key == KEY_ESCAPE:
			close_modal()
		elif key == KEY_TAB and not _elevator_buttons.is_empty():
			_cycle_focus(_elevator_buttons, key_event.shift_pressed)
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button:
				var idx := _elevator_buttons.find(focused as Button)
				if idx >= 0: _focus_elevator(idx)
		elif not _elevator_buttons.is_empty():
			var offset := 0
			if key == KEY_LEFT or key == KEY_A: offset = -1
			elif key == KEY_RIGHT or key == KEY_D: offset = 1
			elif key == KEY_UP or key == KEY_W: offset = -5
			elif key == KEY_DOWN or key == KEY_S: offset = 5
			if offset != 0:
				_focus_elevator(clampi(_elevator_index + offset, 0, _elevator_buttons.size() - 1))
			elif key == KEY_E or key == KEY_SPACE or key == KEY_ENTER or key == KEY_KP_ENTER:
				command.emit("elevator", {"floor": _elevator_floors[_elevator_index]})
		return true
	if _modal == "map":
		if key == KEY_ESCAPE or key == KEY_M:
			close_modal()
		elif key == KEY_TAB:
			if is_instance_valid(_map_view) and _map_view.has_method("step_target"):
				_map_view.call("step_target", -1 if key_event.shift_pressed else 1)
		elif key in [KEY_LEFT, KEY_A, KEY_UP, KEY_W]:
			if is_instance_valid(_map_view) and _map_view.has_method("step_target"):
				_map_view.call("step_target", -1)
		elif key in [KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S]:
			if is_instance_valid(_map_view) and _map_view.has_method("step_target"):
				_map_view.call("step_target", 1)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]:
			if is_instance_valid(_map_view) and _map_view.has_method("activate_hovered"):
				_map_view.call("activate_hovered")
		return true
	if _modal == "trade":
		if key == KEY_ESCAPE:
			close_modal()
		elif key == KEY_TAB:
			_cycle_focus([_trade_scroll, _trade_fish_button, _trade_goods_button, _trade_back_button], key_event.shift_pressed)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_activate_focused_button([_trade_fish_button, _trade_goods_button, _trade_back_button])
		elif key == KEY_1 and _as_int(_state.get("trade_kind"), -1) == 0 and is_instance_valid(_trade_fish_button) and not _trade_fish_button.disabled:
			command.emit("sell", {"kind": 0})
		elif key == KEY_2 and _as_int(_state.get("trade_kind"), -1) == 1 and is_instance_valid(_trade_goods_button) and not _trade_goods_button.disabled:
			command.emit("sell", {"kind": 1})
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_trade_scroll, key, 48)
		return true
	if key == KEY_TAB:
		if _modal == "bag":
			close_modal()
		elif not is_modal_open():
			open_bag()
		return true
	if key == KEY_ESCAPE:
		if is_modal_open():
			close_modal()
		else:
			show_pause()
		return true
	if key == KEY_T and not is_modal_open():
		command.emit("tide_notes", {})
		return true
	if key == KEY_M:
		if _modal == "map":
			close_modal()
			return true
		elif not is_modal_open():
			show_map()
			return true
	if key == KEY_P:
		if _modal == "pause":
			command.emit("skills", {})
			return true
		elif not is_modal_open():
			command.emit("skills", {})
			return true
	if key == KEY_J:
		if _modal == "journal":
			close_modal()
		elif not is_modal_open():
			command.emit("journal",{})
		return true
	if key == KEY_O and not is_modal_open():
		_toggle_objectives()
		return true
	if _modal == "bag":
		if key == KEY_LEFT or key == KEY_A:
			_select_bag(maxi(0, _selected - 1))
		elif key == KEY_RIGHT or key == KEY_D:
			_select_bag(mini(23, _selected + 1))
		elif key == KEY_UP or key == KEY_W:
			_select_bag(maxi(0, _selected - 6))
		elif key == KEY_DOWN or key == KEY_S:
			_select_bag(mini(23, _selected + 6))
		elif key == KEY_E or key == KEY_ENTER or key == KEY_KP_ENTER:
			_activate_selected()
		elif key == KEY_1:
			if _as_int(_state.get("trade_kind"), -1) == 0 and is_instance_valid(_bag_sell_fish) and not _bag_sell_fish.disabled:
				command.emit("sell", {"kind": 0})
			else:
				show_message("批量售卖新鲜渔获需在阿珍的餐厅或与阿珍当面交易。")
		elif key == KEY_2:
			if _as_int(_state.get("trade_kind"), -1) == 1 and is_instance_valid(_bag_sell_goods) and not _bag_sell_goods.disabled:
				command.emit("sell", {"kind": 1})
			else:
				show_message("批量售卖可交易物品需在渔具铺柜台。")
		elif key == KEY_R:
			command.emit("equip",{"slot":_selected})
		elif key == KEY_F:
			command.emit("eat",{"slot":_selected})
		return true
	if _modal == "machine_plan":
		if key in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			close_modal()
		elif key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_machine_plan_scroll, key, 48, 120)
		return true
	if is_modal_open():
		return true
	if key == KEY_B and shipping_book_available and _as_dict(_state.get("prompt")).get("kind") == 21:
		command.emit("shipping_book", {})
		return true
	if key==KEY_G:
		command.emit("animal_album",{})
		return true
	if key == KEY_H and is_instance_valid(_pasture_entry) and _pasture_entry.visible:
		_open_animals()
		return true
	if key == KEY_R:
		command.emit("equip",{"slot":_as_int(_state.get("hotbar"), 0)})
		return true
	if key >= KEY_1 and key <= KEY_9:
		command.emit("select_hotbar", {"slot": int(key - KEY_1)})
		return true
	return false

func show_recipes(recipes: Array, craft_mode: bool = false, made: int = -1) -> void:
	if not _progress_guard_kind.is_empty(): return
	if not craft_mode:
		if _modal == "cook" and _kitchen != null:
			_kitchen.update(recipes,made)
		else:
			_start_modal("cook")
			_kitchen = KitchenBook.new()
			_kitchen.attach(self,recipes)
		return
	_start_modal("craft")
	_recipe_controls.clear()
	var available_count := 0
	var ordered: Array[Dictionary] = []
	var unavailable: Array[Dictionary] = []
	for recipe: Variant in recipes:
		if not recipe is Dictionary:
			continue
		var available: bool = _as_bool((recipe as Dictionary).get("available"))
		if available:
			available_count += 1
			ordered.append(recipe as Dictionary)
		else:
			unavailable.append(recipe as Dictionary)
	ordered.append_array(unavailable)
	var frame := _modal_frame("家里的工作台", "可制作 %d / %d 项  ·  备齐材料即可动手，做好后收进竹筐。" % [available_count, ordered.size()], Vector2(205, 86), Vector2(870, 550))
	var ready_pill := _paper(Vector2(634, 22), Vector2(150, 30), PAPER_LIGHT)
	ready_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ready_pill.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, Color("5b9c54") if available_count > 0 else WOOD, 2))
	frame.add_child(ready_pill)
	var ready_lbl := _label("%d / %d 可做" % [available_count, ordered.size()], 14, Color("3b7534") if available_count > 0 else MUTED)
	ready_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ready_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ready_pill.add_child(ready_lbl)
	_recipe_scroll = ScrollContainer.new()
	_recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_recipe_scroll.focus_mode = Control.FOCUS_ALL
	_place(_recipe_scroll, frame, Vector2(24,110), Vector2(782,386))
	_recipe_controls.append(_recipe_scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	_recipe_scroll.add_child(rows)
	var first_enabled: Button = null
	if ordered.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_card.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
		rows.add_child(empty_card)
		_book_text(empty_card, "暂时还没有可制作的机具图谱，提升技能或与乡邻交流即可学会新图谱。", 18, MUTED)
	for recipe: Dictionary in ordered:
		var available: bool = _as_bool(recipe.get("available"))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD, 2) if available else _box(PAPER, WOOD, 1))
		rows.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var icon := _icon(_as_int(recipe.get("icon"), -1))
		if icon != null:
			var icon_frame := PanelContainer.new()
			icon_frame.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1))
			row.add_child(icon_frame)
			var picture := TextureRect.new()
			picture.texture = icon
			picture.custom_minimum_size = Vector2(52, 52)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_frame.add_child(picture)
		var item := VBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_constant_override("separation", 3)
		row.add_child(item)
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 10)
		item.add_child(title)
		var rname := _label(str(recipe.get("name", "")), 22, INK)
		rname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rname.clip_text = true
		rname.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.add_child(rname)
		var status_badge := PanelContainer.new()
		status_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status_badge.add_theme_stylebox_override("panel", _box(PAPER, Color("5b9c54") if available else WOOD, 1))
		title.add_child(status_badge)
		var status := _label("可制作" if available else "缺少材料", 12, Color("3f7a38") if available else MUTED)
		status_badge.add_child(status)
		var desc := str(recipe.get("desc", ""))
		if not desc.is_empty():
			var description := _label(desc, 12, MUTED)
			description.custom_minimum_size = Vector2(120, 0)
			description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item.add_child(description)
		var ingredients: Label = _label(str(recipe.get("need", "")), 17, INK if available else MUTED)
		ingredients.custom_minimum_size = Vector2(120, 0)
		ingredients.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ingredients.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_child(ingredients)
		var index := _as_int(recipe.get("index"), 0)
		var button: Button = _button("做 " + str(recipe.get("name", "")), func() -> void: command.emit("craft", {"index": index}), true)
		button.custom_minimum_size = Vector2(176, 48)
		button.add_theme_font_size_override("font_size", 16)
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = button.text
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = not available
		row.add_child(button)
		_recipe_controls.append(button)
		if first_enabled == null and not button.disabled:
			first_enabled = button
	if first_enabled != null:
		first_enabled.grab_focus()
	else:
		_recipe_scroll.grab_focus()

func show_machine_plan(data: Dictionary) -> void:
	_start_modal("machine_plan")
	var frame: Control = _modal_frame(str(data.get("name", "机具")) + " · 建造图", "到家中工作台备料制作，再带回这里按 E 放下。", Vector2(270, 126), Vector2(740, 460))
	var icon_card := _paper(Vector2(22, 124), Vector2(124, 124), PAPER_DARK)
	icon_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(icon_card)
	var detail_card := _paper(Vector2(156, 120), Vector2(536, 206), PAPER_LIGHT)
	detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(detail_card)
	var picture := TextureRect.new()
	picture.texture = _icon(_as_int(data.get("icon"), -1))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(picture,frame,Vector2(28,130),Vector2(112,112))
	var details := _book_scroll(frame, Vector2(164, 126), Vector2(520, 194))
	details.add_theme_constant_override("separation", 8)
	_machine_plan_scroll = details.get_parent() as ScrollContainer
	_machine_plan_scroll.focus_mode = Control.FOCUS_ALL
	_book_text(details,str(data.get("desc","")),24)
	_book_text(details,"材料 · "+str(data.get("need","")),24)
	_book_text(details,"斜杠前是竹筐里已有的数量，后面是需要的数量。",12,MUTED)
	var close := _button("E  合上图纸",close_modal,true)
	_place(close,frame,Vector2(24,350),Vector2(668,48))
	close.grab_focus()

const SEED_ADVICE := "每周来一趟，先带你还缺的当季品种。每份一粒，买前留好竹筐位置。"
const TACKLE_ADVICE := "鱼钩放进竹筐就能用，两种都有时先用精钩。每次成功起网有 20% 的机会损坏一只。"

func show_seed_cart(data: Dictionary) -> void:
	_start_modal("seeds")
	var frame := _modal_frame("货郎担", SEED_ADVICE, Vector2(90,52),Vector2(1100,612))
	var money_now: int = _as_int(_state.get("money"), 0)
	_seed_gold_pill = _header_pill(frame, Vector2(834, 22), "零钱 %d 金" % money_now, 18, INK, GOLD)
	_body_copy(_seed_gold_pill)
	_seed_gold_pill.add_theme_font_size_override("font_size",18)
	_supply_data.clear()
	_supply_result_message = ""
	_supply_reasons.clear()
	_supply_buttons.clear()
	_supply_labels.clear()
	_supply_icons.clear()
	_supply_tab_active = false
	_seed_content = Control.new()
	_seed_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_seed_content, frame, Vector2.ZERO, frame.custom_minimum_size)
	var header_card := _paper(Vector2(24, 104), Vector2(1012, 82), PAPER_LIGHT)
	_seed_content.add_child(header_card)
	var pbox := ColorRect.new()
	pbox.color = PAPER_DARK
	_place(pbox, _seed_content, Vector2(30, 110), Vector2(70, 70))
	var packet := TextureRect.new()
	packet.texture = _icon(_as_int(data.get("icon"), -1))
	packet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	packet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(packet,_seed_content,Vector2(33,113),Vector2(64,64))
	var seed_title := _label("这一份 · " + str(data.get("name", "")), 24)
	seed_title.clip_text = true
	seed_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(seed_title, _seed_content, Vector2(114, 112), Vector2(624, 32))
	_seed_price = _as_int(data.get("price"), 24)
	_seed_price_label = _label("%d 金 / 粒    随身零钱 %d 金" % [_seed_price, money_now], 12, MUTED)
	_seed_price_label.clip_text = true
	_seed_price_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_seed_price_label, _seed_content, Vector2(114, 151), Vector2(624, 24))
	_seed_buy_button = _button("E  买这一份",func() -> void: command.emit("buy_seed",{}),true)
	var can_buy: bool = _as_bool(data.get("can_buy"))
	_seed_buy_button.disabled = not can_buy
	_place(_seed_buy_button, _seed_content, Vector2(752, 118), Vector2(272, 48))
	_place(_label("这一季的菜 · 买到后在 Tab 背包里选为手持，再到菜畦播种。",12,MUTED),_seed_content,Vector2(24,194),Vector2(1012,24))
	var rows := _book_scroll(_seed_content,Vector2(24,226),Vector2(1012,290))
	_seed_varieties_scroll = rows.get_parent() as ScrollContainer
	_seed_varieties_scroll.focus_mode = Control.FOCUS_ALL
	for raw_v: Variant in _as_array(data.get("varieties")):
		if not raw_v is Dictionary: continue
		var variety: Dictionary = raw_v as Dictionary
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var vcard := PanelContainer.new()
		vcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vcard.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
		rows.add_child(vcard)
		vcard.add_child(row)
		var vframe := PanelContainer.new()
		vframe.add_theme_stylebox_override("panel", _flat_box(PAPER_DARK, WOOD, 1, 2, 4, 1, Vector2(0, 1), Color(0.20, 0.11, 0.05, 0.14), 2, 2, 2, 2))
		vframe.custom_minimum_size = Vector2(44, 44)
		vframe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(vframe)
		var picture := TextureRect.new()
		picture.texture = _icon(_as_int(variety.get("icon"), -1))
		picture.custom_minimum_size = Vector2(40,40)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vframe.add_child(picture)
		var owned: int = _as_int(variety.get("owned"), 0)
		_book_text(row,"%s  ·  生长 %d 天  ·  竹筐有 %d 粒种苗" % [str(variety.get("name","")),_as_int(variety.get("days"),0),owned],22)
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var owned_green := Color("3f7a38")
		badge.add_theme_stylebox_override("panel", _box(Color("e6f2df") if owned > 0 else PAPER_LIGHT, owned_green if owned > 0 else GOLD, 1))
		badge.add_child(_label("已有 %d" % owned if owned > 0 else "待补齐", 13, owned_green if owned > 0 else ACCENT))
		row.add_child(badge)

	_supply_content = Control.new()
	_supply_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_supply_content, frame, Vector2.ZERO, frame.custom_minimum_size)
	_supply_rows = VBoxContainer.new()
	_supply_rows.add_theme_constant_override("separation", 8)
	_place(_supply_rows, _supply_content, Vector2(24, 110), Vector2(1012, 264))
	var supply_msg_card := _paper(Vector2(18, 389), Vector2(1024, 124), PAPER_LIGHT)
	supply_msg_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_supply_content.add_child(supply_msg_card)
	_supply_message_scroll = ScrollContainer.new()
	_supply_message_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_supply_message_scroll.focus_mode = Control.FOCUS_ALL
	_place(_supply_message_scroll, _supply_content, Vector2(24, 395), Vector2(1012, 112))
	_supply_message = _label("", 18, RUST)
	_body_copy(_supply_message)
	_supply_message.add_theme_font_size_override("font_size", 18)
	_supply_message.custom_minimum_size.y = 106
	_supply_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_supply_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_supply_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_supply_message_scroll.add_child(_supply_message)
	_seed_tab = _button("1  种苗", func() -> void: _select_supply_tab(false))
	_supply_tab = _button("2  渔具", func() -> void: _select_supply_tab(true))
	_place(_seed_tab, frame, Vector2(24, 542), Vector2(300, 48))
	_place(_supply_tab, frame, Vector2(340, 542), Vector2(300, 48))
	_sync_seed_tab_styles()
	_supply_content.visible = false
	if not _seed_buy_button.disabled:
		_seed_buy_button.grab_focus()
	else:
		_seed_tab.grab_focus()

func _sync_seed_tab_styles() -> void:
	if is_instance_valid(_seed_tab):
		_seed_tab.add_theme_stylebox_override("normal", _box(PAPER, WOOD, 1) if _supply_tab_active else _box(SELECTED_FILL, GOLD, 2))
	if is_instance_valid(_supply_tab):
		_supply_tab.add_theme_stylebox_override("normal", _box(SELECTED_FILL, GOLD, 2) if _supply_tab_active else _box(PAPER, WOOD, 1))

func _select_supply_tab(active: bool) -> void:
	if _modal != "seeds" or not _progress_guard_kind.is_empty(): return
	_supply_tab_active = active
	_modal_caption.text = TACKLE_ADVICE if active else SEED_ADVICE
	_modal_caption.tooltip_text = _modal_caption.text
	_seed_content.visible = not active
	_supply_content.visible = active
	_sync_seed_tab_styles()
	(_supply_tab if active else _seed_tab).grab_focus()

func update_fishing_supplies(data: Dictionary) -> void:
	if _modal != "seeds": return
	if is_instance_valid(_seed_gold_pill):
		var money_now: int = _as_int(data.get("money", _state.get("money")), 0)
		_seed_gold_pill.text = "零钱 %d 金" % money_now
		if is_instance_valid(_seed_price_label):
			_seed_price_label.text = "%d 金 / 粒    随身零钱 %d 金" % [_seed_price, money_now]
	var offers: Variant = data.get("offers")
	if data.get("ok") != true or not data.get("available") is bool or not offers is Array or not data.get("revision") is int:
		_supply_data.clear()
		for raw_btn: Variant in _supply_buttons.values():
			if raw_btn is Button:
				(raw_btn as Button).disabled = true
		_supply_reasons.clear()
		_supply_reasons.append(str(data.get("message", "渔具暂不可用。")))
		_update_supply_message()
		return
	var ids: Array[int] = []
	for raw_offer: Variant in offers as Array:
		if raw_offer is Dictionary and (raw_offer as Dictionary).get("offer_id") is int:
			ids.append(_as_int((raw_offer as Dictionary).get("offer_id"), -1))
	var existing_keys: Array = _supply_buttons.keys()
	var ids_changed: bool = ids.size() != existing_keys.size()
	if not ids_changed:
		for ki: int in range(ids.size()):
			if existing_keys[ki] != ids[ki]:
				ids_changed = true
				break
	if ids_changed:
		_supply_buttons.clear()
		_supply_labels.clear()
		_supply_icons.clear()
		_clear_children(_supply_rows)
		for id: int in ids:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			var scard := PanelContainer.new()
			scard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scard.add_theme_stylebox_override("panel", _flat_box(PAPER_LIGHT, WOOD, 1, 2, 4, 1, Vector2(0, 1), Color(0.20, 0.11, 0.05, 0.14), 10, 6, 10, 6))
			_supply_rows.add_child(scard)
			scard.add_child(row)
			var icon_frame := PanelContainer.new()
			icon_frame.add_theme_stylebox_override("panel", _flat_box(PAPER_DARK, WOOD, 1, 2, 4, 1, Vector2(0, 1), Color(0.20, 0.11, 0.05, 0.14), 2, 2, 2, 2))
			icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(icon_frame)
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(44, 44)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_frame.add_child(icon)
			_supply_icons[id] = icon
			var label := _label("", 20, INK)
			_body_copy(label)
			label.add_theme_font_size_override("font_size", 19)
			label.custom_minimum_size.y = 68
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.clip_text = true
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(label)
			var button := _button("购买一份", func() -> void: _buy_fishing_supply(id))
			button.custom_minimum_size = Vector2(200, 48)
			button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(button)
			_supply_labels[id] = label
			_supply_buttons[id] = button
	_supply_data = data.duplicate(true)
	var previous_focus := get_viewport().gui_get_focus_owner()
	_supply_reasons.clear()
	if data.get("available") == false and data.get("message") is String and not str(data.get("message", "")).is_empty():
		_supply_reasons.append(str(data.get("message", "")))
	for raw_offer: Variant in offers as Array:
		if not raw_offer is Dictionary: continue
		var offer: Dictionary = raw_offer as Dictionary
		if not offer.get("offer_id") is int: continue
		var offer_id: int = _as_int(offer.get("offer_id"), -1)
		if not _supply_buttons.has(offer_id): continue
		var icon_rect: TextureRect = _supply_icons[offer_id] as TextureRect
		if offer.get("icon") is int: icon_rect.texture = _icon(_as_int(offer.get("icon"), -1))
		else: icon_rect.texture = null
		var valid: bool = offer.get("name") is String and offer.get("price") is int and _as_int(offer.get("price"), -1) >= 0 and offer.get("owned") is int and _as_int(offer.get("owned"), -1) >= 0
		var lbl_ctrl: Label = _supply_labels[offer_id] as Label
		var btn_ctrl: Button = _supply_buttons[offer_id] as Button
		lbl_ctrl.text = "%s  ·  %d 金  ·  已有 %d" % [str(offer.get("name", "")), _as_int(offer.get("price"), 0), _as_int(offer.get("owned"), 0)] if valid else "渔具信息暂不可用"
		if valid and offer.get("description") is String and not offer.description.is_empty():
			lbl_ctrl.text += "\n" + offer.description
		btn_ctrl.disabled = not valid or data.get("available") != true or offer.get("can_buy") != true
		var reason: Variant = offer.get("reason_message")
		btn_ctrl.tooltip_text = reason as String if reason is String else ""
		if btn_ctrl.disabled and reason is String and not (reason as String).is_empty():
			_supply_reasons.append(str(offer.get("name", "渔具")) + "：" + (reason as String))
	_update_supply_message()
	if _supply_tab_active and previous_focus is Button and previous_focus in _supply_buttons.values() and (previous_focus as Button).disabled:
		_supply_tab.grab_focus()

func _update_supply_message() -> void:
	var lines: Array[String] = []
	if not _supply_result_message.is_empty(): lines.append(_supply_result_message)
	lines.append_array(_supply_reasons)
	_supply_message.add_theme_color_override("font_color", RUST if not lines.is_empty() else INK)
	if lines.is_empty() and _supply_data.get("available") == true:
		lines.append("出发前，把鱼饵放在快捷栏，用数字键选中再抛竿。不用饵也能钓鱼。")
		lines.append("赶海捡到的沙虫也能做成鱼饵。")
	var text := "\n".join(lines)
	if _supply_message.text != text: _supply_message.text = text

func _buy_fishing_supply(id: int) -> void:
	if _modal != "seeds" or not _supply_tab_active or not _progress_guard_kind.is_empty(): return
	if not _supply_buttons.has(id) or _supply_buttons[id].disabled or not _supply_data.get("revision") is int: return
	command.emit("buy_fishing_supply", {"offer_id":id, "revision":_supply_data.revision})

func update_fishing_supply_result(result: Dictionary) -> void:
	if _modal != "seeds": return
	_supply_result_message = str(result.get("message", ""))
	_update_supply_message()

func show_journal(data: Dictionary, portraits: Callable = Callable(), initial_key: String = "") -> void:
	if not _progress_guard_kind.is_empty(): return
	_start_modal("journal")
	_book = data
	_portraits = portraits
	var pages: Array = _as_array(data.get("pages"))
	var previous := _book_find_key(pages, _book_selected_key, false)
	if previous >= 0:
		_book_page = previous
	else:
		_book_page = 0
		_book_tab = 0
	_book_page = clampi(_book_page,0,maxi(0,pages.size()-1))
	var target := _book_find_key(pages, initial_key, true)
	if target >= 0:
		_book_page = target
		_book_tab = 0
	if not pages.is_empty() and pages[_book_page] is Dictionary:
		_book_selected_key = str(pages[_book_page].get("content_key", ""))
	var subtitle := "剧情 %d / %d 页" % [_as_int(data.get("unlocked"), 0), _as_int(data.get("total"), 0)]
	if data.get("collection_unlocked") is int and data.get("collection_total") is int:
		subtitle += "  ·  收藏书页 %d / %d" % [data.collection_unlocked, data.collection_total]
	if data.get("notes_unlocked") is int and data.get("notes_total") is int:
		subtitle += "  ·  秘密纸条 %d / %d" % [data.notes_unlocked, data.notes_total]
	if data.get("chapter") is String and not data.chapter.is_empty(): subtitle += "  ·  " + data.chapter
	_book_frame = _modal_frame("外婆的手账",subtitle,Vector2(90,52),Vector2(1100,612))
	if telescope_available:
		_book_night=_button("Y  堤上望远镜",func()->void:command.emit("night_watch",{}))
		_body_copy(_book_night,18)
		_book_night.tooltip_text="每季多一条线索。19:00 后，到海堤坐下看。"
		_place(_book_night,_book_frame,Vector2(800,10),Vector2(210,48))
	_book_tabs.clear()
	for index: int in range(3):
		var button := _button(["1  手账与信","2  乡邻的故事","3  委托进展"][index],func() -> void: _select_book_tab(index))
		_book_tabs.append(button)
		_place(button,_book_frame,Vector2(20+index*344,104),Vector2(330,48))
	_book_body = Control.new()
	_place(_book_body,_book_frame,Vector2(20,166),Vector2(1036,354))
	var help_card := _paper(Vector2(18, 544), Vector2(1024, 34), PAPER_DARK)
	help_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_card.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1))
	_book_frame.add_child(help_card)
	var help := _label("1 / 2 / 3 切换栏目  ·  ↑↓ 选页  ·  Tab 切换阅读  ·  PgUp / PgDn 滚动  ·  J / Esc 返回",12,MUTED)
	_place(help,_book_frame,Vector2(20,550),Vector2(1016,24))
	_render_book()
	if _book_tab == 0 and is_instance_valid(_book_list_scroll): _book_list_scroll.grab_focus()

func _book_find_key(pages: Array, key: String, unlocked_only: bool) -> int:
	if key.is_empty(): return -1
	for index: int in range(pages.size()):
		var page: Variant = pages[index]
		if page is Dictionary and (page as Dictionary).get("content_key") == key and (not unlocked_only or _as_bool((page as Dictionary).get("unlocked"))): return index
	return -1

func _locked_lost_book_title(page: Dictionary) -> String:
	var id: Variant = page.get("book_id")
	return "未发现的书页 · %d" % (id + 1) if id is int and id >= 0 and id < 21 else "未发现的书页"

func _locked_secret_note_title(page: Dictionary) -> String:
	var id: Variant = page.get("note_id")
	return "未发现的纸条 · %d" % (id + 1) if id is int and id >= 0 and id < 25 else "未发现的纸条"

func _handle_book_reading_key(event: InputEventKey, key: int) -> void:
	if key == KEY_TAB:
		_cycle_focus([_book_list_scroll, _book_read_scroll], event.shift_pressed)
		return
	var focused := get_viewport().gui_get_focus_owner()
	if key in [KEY_ENTER, KEY_KP_ENTER]:
		if focused == _book_list_scroll: _user_select_book_page(_book_page, true)
		return
	if focused == _book_read_scroll:
		_scroll_by_key(_book_read_scroll, key, 64, 160)
	elif focused == _book_list_scroll:
		if key in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_by_key(_book_list_scroll, key, 160)
		else:
			_user_select_book_page(_book_page + (-1 if key == KEY_UP else 1), false)

func _user_select_book_page(index: int, allow_same: bool) -> void:
	if _modal != "journal" or _book_tab != 0 or not _progress_guard_kind.is_empty(): return
	var pages: Array = _as_array(_book.get("pages"))
	if index < 0 or index >= pages.size() or (index == _book_page and not allow_same): return
	_select_book_page(index)
	if pages[index] is Dictionary and pages[index].get("content_key") is String and not pages[index].content_key.is_empty():
		command.emit("journal_read_explicit", {"content_key": pages[index].content_key})

func _select_book_tab(index: int) -> void:
	_book_tab = clampi(index,0,2)
	_render_book()
	if _book_tab == 0 and is_instance_valid(_book_list_scroll): _book_list_scroll.grab_focus()
	elif _book_tab != 0 and is_instance_valid(_book_tab_scroll): _book_tab_scroll.grab_focus()

func _select_book_page(index: int) -> void:
	var pages: Array = _as_array(_book.get("pages"))
	_book_page = clampi(index,0,maxi(0,pages.size()-1))
	if not pages.is_empty() and pages[_book_page] is Dictionary: _book_selected_key = str(pages[_book_page].get("content_key", ""))
	_render_book()
	if is_instance_valid(_book_list_scroll): _book_list_scroll.grab_focus()

func _book_scroll(parent: Control, position: Vector2, dimensions: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(scroll,parent,position,dimensions)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",16)
	scroll.add_child(rows)
	return rows

func _book_text(parent: Node, text: String, size: int = 24, color: Color = INK) -> Label:
	var label := _label(text,size,color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _render_book() -> void:
	if _modal != "journal" or not is_instance_valid(_book_body):
		return
	var prev_list_scroll: int = _book_list_scroll.scroll_vertical if is_instance_valid(_book_list_scroll) else 0
	_clear_children(_book_body)
	for ti: int in range(_book_tabs.size()):
		var tb: Button = _book_tabs[ti]
		if is_instance_valid(tb):
			tb.add_theme_stylebox_override("normal", _box(SELECTED_FILL, GOLD, 2) if ti == _book_tab else _box(PAPER, WOOD, 1))
	_book_list_scroll = null
	_book_read_scroll = null
	_book_tab_scroll = null
	if _book_tab == 0:
		var pages: Array = _as_array(_book.get("pages"))
		var list := _book_scroll(_book_body,Vector2.ZERO,Vector2(238,354))
		_book_list_scroll = list.get_parent() as ScrollContainer
		_book_list_scroll.focus_mode = Control.FOCUS_ALL
		var selected_btn: Button = null
		for index: int in range(pages.size()):
			var raw_p: Variant = pages[index]
			if not raw_p is Dictionary:
				continue
			var page: Dictionary = raw_p as Dictionary
			var unlocked: bool = _as_bool(page.get("unlocked"))
			var title: String
			if page.get("kind") == "lost_book":
				title = str(page.get("title", "")) if unlocked else _locked_lost_book_title(page)
			elif page.get("kind") == "secret_note":
				title = str(page.get("title", "")) if unlocked else _locked_secret_note_title(page)
			else:
				title = str(page.get("title", "")) if unlocked else "未展开的页"
			var button := _button(title,func() -> void: _user_select_book_page(index, true),index == _book_page)
			button.add_theme_font_size_override("font_size", 16)
			button.clip_text = true
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.tooltip_text = title
			list.add_child(button)
			if index == _book_page:
				selected_btn = button
		if prev_list_scroll > 0:
			_book_list_scroll.set_deferred("scroll_vertical", prev_list_scroll)
		if selected_btn != null:
			_book_list_scroll.ensure_control_visible.call_deferred(selected_btn)
		var paper := _paper(Vector2(260,0),Vector2(776,354),PAPER_LIGHT)
		_book_body.add_child(paper)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.focus_mode = Control.FOCUS_ALL
		_book_read_scroll = scroll
		paper.add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(rows)
		if not pages.is_empty() and pages[_book_page] is Dictionary:
			var selected: Dictionary = pages[_book_page]
			if selected.get("kind") not in ["lost_book", "secret_note"] or (selected.get("unlocked") is bool and selected.get("unlocked") == true):
				_book_text(rows,str(selected.get("title","")),36)
				_book_text(rows,str(selected.get("body","")))
			elif selected.get("kind") == "secret_note":
				_book_text(rows,_locked_secret_note_title(selected),36)
				_book_text(rows,"这张纸条尚未发现。继续探索，找到后可以在这里重读。")
			else:
				_book_text(rows,_locked_lost_book_title(selected),36)
				_book_text(rows,"这页尚未发现。每累计 5 件馆藏可发现一页。")
	elif _book_tab == 1:
		var rows := _book_scroll(_book_body,Vector2.ZERO,Vector2(1036,354))
		_book_tab_scroll = rows.get_parent() as ScrollContainer
		_book_tab_scroll.focus_mode = Control.FOCUS_ALL
		var people: Array = _as_array(_book.get("people"))
		if people.is_empty():
			_book_text(rows,"还没记下乡邻的名字。先去堤坝或铺子打个招呼，认识的人和共同经历会留在这里。")
		for raw_person: Variant in people:
			if not raw_person is Dictionary: continue
			var person: Dictionary = raw_person as Dictionary
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 2))
			rows.add_child(card)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			card.add_child(row)
			if _portraits.is_valid():
				var pframe := PanelContainer.new()
				pframe.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1))
				pframe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				row.add_child(pframe)
				var portrait := TextureRect.new()
				portrait.texture = _portraits.call(_as_int(person.get("id"), 0))
				portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				portrait.custom_minimum_size = Vector2(64, 64)
				portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pframe.add_child(portrait)
			var details := VBoxContainer.new()
			details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			details.add_theme_constant_override("separation", 4)
			row.add_child(details)
			var header := HBoxContainer.new()
			header.add_theme_constant_override("separation", 10)
			details.add_child(header)
			var person_title := str(person.get("name", ""))
			if person.get("name", "") != person.get("role", ""):
				person_title += "  ·  " + str(person.get("role", ""))
			var title_lbl := _label(person_title, 22, INK)
			header.add_child(title_lbl)
			var hearts: int = _as_int(person.get("hearts"), 0)
			var max_h: int = 12 if (_as_bool(person.get("can_marry")) or hearts > 10) else 10
			var hc := clampi(hearts, 0, max_h)
			var heart_str := "♥".repeat(hc) + "♡".repeat(maxi(0, max_h - hc)) + "  %d/%d 颗心" % [hearts, max_h]
			var hlabel := _label(heart_str, 16, Color("b94747"))
			hlabel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			header.add_child(hlabel)
			_book_text(details, "生日 %s  ·  本周还能赠礼 %d 次" % [str(person.get("birthday", "")), _as_int(person.get("gifts_left"), 0)], 13, MUTED)
			var memories: Array = _as_array(person.get("memories"))
			if memories.is_empty():
				_book_text(details,"日子还长，共同的回忆会慢慢多起来。",12,MUTED)
			for raw_mem: Variant in memories:
				if not raw_mem is Dictionary: continue
				_book_text(details, str((raw_mem as Dictionary).get("text", "")))
	else:
		var rows := _book_scroll(_book_body,Vector2.ZERO,Vector2(1036,354))
		_book_tab_scroll = rows.get_parent() as ScrollContainer
		_book_tab_scroll.focus_mode = Control.FOCUS_ALL
		_book_text(rows,str(_book.get("chapter","回村的日子")),36)
		_book_text(rows,"这里记下进展。接取与交付仍需到主街告示板；问候委托在和目标乡邻交谈后自动完成。",12,MUTED)
		var quests: Array = _as_array(_book.get("quests"))
		if quests.is_empty():
			_book_text(rows,"暂时没有委托，明天再去告示板看看。")
		for raw_q: Variant in quests:
			if not raw_q is Dictionary:
				continue
			var quest: Dictionary = raw_q as Dictionary
			var done: bool = _as_bool(quest.get("completed"))
			var accepted: bool = _as_bool(quest.get("accepted"))
			var status := "已完成" if done else "进行中" if accepted else "尚未接下"
			var status_col := MUTED if done else Color("3f7a38") if accepted else ACCENT
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD, 2) if accepted and not done else _box(PAPER, WOOD, 1))
			rows.add_child(card)
			var body := VBoxContainer.new()
			body.add_theme_constant_override("separation", 4)
			card.add_child(body)
			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 10)
			body.add_child(top)
			var qtitle: Label = _label(str(quest.get("name", "")), 22, INK if not done else MUTED)
			qtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(qtitle)
			var badge_frame := PanelContainer.new()
			badge_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			badge_frame.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1) if done else _box(Color("e6f2df"), Color("3f7a38"), 1) if accepted else _box(PAPER_LIGHT, GOLD, 1))
			top.add_child(badge_frame)
			var sbadge := _label(status, 14, status_col)
			badge_frame.add_child(sbadge)
			var rlabel: Label = _label("报酬 %d 金" % _as_int(quest.get("reward"), 0), 15, GOLD.darkened(0.35))
			rlabel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			top.add_child(rlabel)
			_book_text(body, str(quest.get("detail", "")), 18, INK if not done else MUTED)

func _header_pill(frame: Control, at: Vector2, caption: String, font_size: int, ink: Color, border: Color) -> Label:
	var pill := Panel.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, border, 2))
	_place(pill, frame, at, Vector2(180, 30))
	var label := _label(caption, font_size, ink)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(label, pill, Vector2.ZERO, pill.size)
	return label

func show_quests(quests: Array) -> void:
	_start_modal("quests")
	_quests_controls.clear()
	var frame := _modal_frame("主街告示板", "替乡邻跑一趟，日子就熟悉了一点", Vector2(205,86),Vector2(870,550))
	_quests_scroll = ScrollContainer.new()
	_quests_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_quests_scroll.focus_mode = Control.FOCUS_ALL
	_place(_quests_scroll, frame, Vector2(24,110), Vector2(782,386))
	_quests_controls.append(_quests_scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	_quests_scroll.add_child(rows)
	var first_enabled_quest: Button = null
	var ordered: Array[Dictionary] = []
	var open_quests: Array[Dictionary] = []
	var completed: Array[Dictionary] = []
	for raw_q: Variant in quests:
		if not raw_q is Dictionary:
			continue
		var quest: Dictionary = raw_q as Dictionary
		var is_done: bool = _as_bool(quest.get("completed"))
		var is_acc: bool = _as_bool(quest.get("accepted"))
		if is_done:
			completed.append(quest)
		elif is_acc:
			ordered.append(quest)
		else:
			open_quests.append(quest)
	var active_count: int = ordered.size()
	var open_count: int = open_quests.size()
	var done_count: int = completed.size()
	var summary := "暂无委托"
	if active_count > 0 or open_count > 0:
		summary = "进行中 %d · 新 %d" % [active_count, open_count]
	elif done_count > 0:
		summary = "全部已完成 (%d)" % done_count
	_header_pill(frame, Vector2(604, 22), summary, 13, ACCENT if active_count > 0 else Color("3f7a38") if open_count > 0 else MUTED, GOLD if active_count > 0 else Color("5b9c54") if open_count > 0 else WOOD)
	ordered.append_array(open_quests)
	ordered.append_array(completed)
	if ordered.is_empty():
		var empty_q := PanelContainer.new()
		empty_q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_q.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, WOOD, 1))
		rows.add_child(empty_q)
		_book_text(empty_q, "今日告示板空空如也，明天再来瞧瞧乡邻的新委托吧。", 18, MUTED)
	for quest: Dictionary in ordered:
		var done: bool = _as_bool(quest.get("completed"))
		var accepted: bool = _as_bool(quest.get("accepted"))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1) if done else _box(PAPER_LIGHT, GOLD, 2) if accepted else _box(PAPER, WOOD, 1))
		rows.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var item := VBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_constant_override("separation", 4)
		row.add_child(item)
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 10)
		item.add_child(header)
		var qname := _label(str(quest.get("name", "")), 22, INK if not done else MUTED)
		qname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qname.clip_text = true
		qname.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		header.add_child(qname)
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", _box(PAPER_DARK, WOOD, 1) if done else _box(PAPER_LIGHT, GOLD, 1) if accepted else _box(Color("e6f2df"), Color("3f7a38"), 1))
		badge.add_child(_label("已完成" if done else "进行中" if accepted else "新委托", 12, MUTED if done else ACCENT if accepted else Color("3f7a38")))
		header.add_child(badge)
		var detail: Label = _label(str(quest.get("detail", "")), 14, MUTED)
		detail.custom_minimum_size = Vector2(120, 0)
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_child(detail)
		item.add_child(_label("报酬 %d 金" % _as_int(quest.get("reward"), 0), 16, ACCENT if not done else MUTED))
		var index := _as_int(quest.get("index"), 0)
		var button := _button("已经完成" if done else "交付委托" if accepted else "接下委托", func() -> void: command.emit("quest", {"index": index}), true)
		button.custom_minimum_size = Vector2(142, 48)
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = done
		row.add_child(button)
		_quests_controls.append(button)
		if first_enabled_quest == null and not button.disabled:
			first_enabled_quest = button
	if first_enabled_quest != null:
		first_enabled_quest.grab_focus()
	else:
		_quests_scroll.grab_focus()

func show_restart_confirm() -> void:
	_start_modal("restart")
	_restart_layout_name = null
	_restart_layout_desc = null
	var frame := _modal_frame("重新开始这段日子？", "当前未保存进度会丢失；可先挑选开局农场地形（← / → 切换）。", Vector2(310, 125), Vector2(660, 445))
	var selector := _build_farm_layout_selector(frame, Vector2(24, 108), Vector2(584, 120), true)
	var prev_btn: Button = selector["prev"] as Button
	var next_btn: Button = selector["next"] as Button
	_restart_layout_name = selector["name"] as Label
	_restart_layout_desc = selector["desc"] as Label
	_update_farm_layout_labels()
	var start := _button("确认重新开始", func() -> void: command.emit("new_game", {"farm_layout": _farm_layout_choice}))
	_place(start, frame, Vector2(24, 248), Vector2(584, 48))
	var cancel := _button("返回继续游玩", close_modal, true)
	_place(cancel, frame, Vector2(24, 312), Vector2(584, 44))
	_restart_controls = [prev_btn, next_btn, start, cancel]
	cancel.grab_focus()

func show_skills(data: Dictionary) -> void:
	_start_modal("skills")
	_skills_data = data.duplicate(true)
	_skills_controls.clear()
	var layout_name := str(_state.get("farm_layout_name", "标准农场"))
	var subtitle := "当前地形：%s  ·  升至 5 级与 10 级可在此选定专精" % layout_name
	var frame := _modal_frame("技能与专精", subtitle, Vector2(200, 62), Vector2(880, 596))
	var skill_entries: Array = _as_array(data.get("skills"))
	var skills: Array[Dictionary] = []
	var total_level: int = 0
	for entry: Variant in skill_entries:
		if entry is Dictionary:
			var skill: Dictionary = entry as Dictionary
			skills.append(skill)
			total_level += _as_int(skill.get("level"), 0)
	var max_total: int = maxi(1, skills.size() * 10)
	var pending: Dictionary = _as_dict(data.get("pending"))
	_header_pill(frame, Vector2(614, 22), "总等级 %d / %d" % [total_level, max_total], 14, ACCENT if not pending.is_empty() else INK, GOLD if not pending.is_empty() else WOOD)
	var backdrop := Panel.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, GOLD, 2) if not pending.is_empty() else _box(PAPER, WOOD, 1))
	_place(backdrop, frame, Vector2(20, 350), Vector2(812, 104))
	for i: int in range(skills.size()):
		if not skills[i] is Dictionary:
			continue
		var s: Dictionary = skills[i] as Dictionary
		var p5_pending: bool = _as_bool(s.get("pending_5"))
		var p10_pending: bool = _as_bool(s.get("pending_10"))
		var y := 102.0 + float(i) * 48.0
		var row_bg := _paper(Vector2(24, y), Vector2(804, 42), PAPER_LIGHT if p5_pending or p10_pending else PAPER)
		row_bg.mouse_filter = Control.MOUSE_FILTER_PASS
		var lvl := _as_int(s.get("level"), 0)
		var skill_name := str(s.get("name", ""))
		var tip_parts: Array[String] = ["%s  Lv.%d（经验 %d）" % [skill_name, lvl, _as_int(s.get("xp"), 0)]]
		var b5_arr: Array = _as_array(s.get("branch5_names"))
		if not b5_arr.is_empty():
			var b5_str: Array[String] = []
			for bn5: Variant in b5_arr:
				if not str(bn5).is_empty(): b5_str.append(str(bn5))
			if not b5_str.is_empty(): tip_parts.append("5级分支：" + " / ".join(b5_str))
		var b10_arr: Array = _as_array(s.get("branch10_names"))
		if not b10_arr.is_empty():
			var b10_str: Array[String] = []
			for bn10: Variant in b10_arr:
				if not str(bn10).is_empty(): b10_str.append(str(bn10))
			if not b10_str.is_empty(): tip_parts.append("10级分支：" + " / ".join(b10_str))
		row_bg.tooltip_text = "\n".join(tip_parts)
		frame.add_child(row_bg)
		var rbox := Control.new()
		rbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rbox.custom_minimum_size = Vector2(780, 26)
		row_bg.add_child(rbox)
		var lvl_label := _label("%s  Lv.%d" % [skill_name, lvl], 16, INK)
		lvl_label.add_theme_font_size_override("font_size", 16)
		lvl_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lvl_label.clip_text = true
		lvl_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(lvl_label, rbox, Vector2(6, 0), Vector2(140, 26))
		for pip: int in range(10):
			var milestone := pip == 4 or pip == 9
			var marker := ColorRect.new()
			marker.color = (GOLD if milestone else Color("65993b")) if pip < lvl else PAPER_DARK.darkened(0.08)
			marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_place(marker, rbox, Vector2(152 + pip * 11, 5 if milestone else 7), Vector2(9, 16 if milestone else 12))
		var p5 := str(s.get("prof5_name", ""))
		var p10 := str(s.get("prof10_name", ""))
		var p5_txt := "5级：%s" % (p5 if not p5.is_empty() else ("待选" if p5_pending else "未解锁"))
		var p10_txt := "10级：%s" % (p10 if not p10.is_empty() else ("待选" if p10_pending else "未解锁"))
		var p5_label := _label(p5_txt, 16, ACCENT if p5_pending else (INK if not p5.is_empty() else MUTED))
		p5_label.add_theme_font_size_override("font_size", 16)
		p5_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p5_label.clip_text = true
		p5_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(p5_label, rbox, Vector2(282, 0), Vector2(242, 26))
		var p10_label := _label(p10_txt, 16, ACCENT if p10_pending else (INK if not p10.is_empty() else MUTED))
		p10_label.add_theme_font_size_override("font_size", 16)
		p10_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p10_label.clip_text = true
		p10_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(p10_label, rbox, Vector2(532, 0), Vector2(242, 26))
	if not pending.is_empty():
		var sid := _as_int(pending.get("skill_id"), -1)
		var ten: bool = _as_bool(pending.get("ten"))
		var tier := _as_int(pending.get("tier"), 5)
		var sname := str(pending.get("skill_name", ""))
		var pend_hdr := _label("待选专精 · %s（%d 级）：按 1 / 2 或点击下方分支" % [sname, tier], 16, ACCENT)
		pend_hdr.add_theme_font_size_override("font_size", 16)
		pend_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pend_hdr.clip_text = true
		pend_hdr.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_place(pend_hdr, frame, Vector2(32, 356), Vector2(788, 30))
		var branches: Array = _as_array(pending.get("branches"))
		for b_idx: int in range(mini(2, branches.size())):
			if not branches[b_idx] is Dictionary: continue
			var br: Dictionary = branches[b_idx] as Dictionary
			var br_num := _as_int(br.get("branch"), b_idx + 1)
			var br_name := str(br.get("name", ""))
			var btn := _button("%d  选择「%s」" % [br_num, br_name], func() -> void:
				command.emit("choose_profession", {"skill_id": sid, "ten": ten, "branch": br_num}), true)
			btn.clip_text = true
			btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			btn.tooltip_text = btn.text
			_place(btn, frame, Vector2(32 + b_idx * 400, 394), Vector2(388, 48))
			_skills_controls.append(btn)
	else:
		var no_pend := _label("当前没有待选的专精分支。继续劳作提升技能，达到 5 级和 10 级后可在此选择。", 16, MUTED)
		no_pend.add_theme_font_size_override("font_size", 16)
		no_pend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_pend.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		no_pend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		no_pend.clip_text = true
		_place(no_pend, frame, Vector2(36, 362), Vector2(780, 80))
	var reset_cost := _as_int(data.get("reset_cost"), 10000)
	var can_reset: bool = _as_bool(data.get("can_reset"))
	var has_chosen: bool = _as_bool(data.get("has_chosen_any"))
	var reset_label := "洗点重置专精（%d 金）" % reset_cost
	if not has_chosen:
		reset_label += " · 尚未选定专精"
	elif not can_reset:
		reset_label += " · 零钱不足"
	var reset_btn := _button(reset_label, func() -> void: command.emit("reset_skills", {}))
	reset_btn.add_theme_font_size_override("font_size", 16)
	reset_btn.clip_text = true
	reset_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	reset_btn.tooltip_text = reset_label
	reset_btn.disabled = not can_reset
	_place(reset_btn, frame, Vector2(24, 466), Vector2(540, 48))
	_skills_controls.append(reset_btn)
	var close_btn := _button("Esc  返回", close_modal)
	_place(close_btn, frame, Vector2(580, 466), Vector2(248, 48))
	_skills_controls.append(close_btn)
	_place(_label("Tab 切换选项  ·  1 / 2 选分支  ·  P / Esc 关闭", 12, MUTED), frame, Vector2(24, 524), Vector2(804, 24))
	var initial_focus: Control = close_btn
	for ctrl: Control in _skills_controls:
		if ctrl is Button and not (ctrl as Button).disabled:
			initial_focus = ctrl
			break
	initial_focus.grab_focus()

func queue_battle_story(title: String, body: String) -> void:
	_battle_queue.append({"title":title,"body":body})

func clear_battle_stories() -> void:
	_battle_queue.clear()
	_battle_age = 99.0
	if is_instance_valid(_battle_panel): _battle_panel.visible = false

func _elevator_biome_colors(floor_number: int) -> Dictionary:
	if floor_number == 0:
		return {"fill": PAPER_LIGHT, "stroke": GOLD}
	if floor_number <= 40:
		return {"fill": Color("efe1be"), "stroke": Color("4a7c7a")}
	if floor_number <= 80:
		return {"fill": Color("e2ecf2"), "stroke": Color("4e7fa3")}
	return {"fill": Color("f3d8c4"), "stroke": Color("b85130")}

func show_elevator(data: Dictionary) -> void:
	_start_modal("elevator")
	var frame := _modal_frame("潮窟升降梯","方向键选择 · E 前往 · 每到第五层记录一次")
	var rows := _book_scroll(frame,Vector2(24,112),Vector2(950,416))
	_book_text(rows,"最深停靠：第 %d 层。选一枚木牌，就沿着灯火回去。" % _as_int(data.get("reached"), 0),20,MUTED)
	var legend := HBoxContainer.new()
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_theme_constant_override("separation", 12)
	rows.add_child(legend)
	var swatches: Array[Dictionary] = [
		{"floor": 1, "text": "浅海窟 1-40 层"},
		{"floor": 45, "text": "寒冰窟 41-80 层"},
		{"floor": 85, "text": "熔岩窟 81+ 层"},
	]
	for sw: Dictionary in swatches:
		var bc_sw: Dictionary = _elevator_biome_colors(int(sw["floor"]))
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", _box(bc_sw["fill"] as Color, bc_sw["stroke"] as Color, 2))
		var clbl := _label(str(sw["text"]), 13, INK)
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(clbl)
		legend.add_child(chip)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	rows.add_child(grid)
	for raw_floor: Variant in _as_array(data.get("floors")):
		if not raw_floor is Dictionary: continue
		var floor_data: Dictionary = raw_floor as Dictionary
		var floor_number := _as_int(floor_data.get("floor"), 0)
		var label := "回到地面" if floor_number==0 else "第 %d 层" % floor_number
		var button := _button(label,func() -> void: command.emit("elevator",{"floor":floor_number}))
		button.custom_minimum_size = Vector2(168,56)
		var bc := _elevator_biome_colors(floor_number)
		var fill_col: Color = bc["fill"] as Color
		var stroke_col: Color = bc["stroke"] as Color
		button.add_theme_stylebox_override("normal", _box(fill_col, stroke_col, 2))
		button.add_theme_stylebox_override("hover", _box(fill_col.lightened(0.08), GOLD, 2))
		button.add_theme_stylebox_override("focus", _box(SELECTED_FILL, GOLD, 2))
		grid.add_child(button)
		_elevator_floors.append(floor_number)
		_elevator_buttons.append(button)
	if not _elevator_buttons.is_empty():
		_focus_elevator(0)

func _focus_elevator(index: int) -> void:
	_elevator_index = index
	var button := _elevator_buttons[index]
	button.grab_focus()
	var ancestor := button.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			(ancestor as ScrollContainer).ensure_control_visible.call_deferred(button)
			break
		ancestor = ancestor.get_parent()
