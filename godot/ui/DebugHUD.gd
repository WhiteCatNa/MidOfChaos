extends CanvasLayer
## Debug overlay: date / season / clock / tide phase / weather / tide height 0..1.
## Restrained paper/ink — no health bar, no stamina bar per GDD.
## CanvasLayer over 640x360 (project viewport). Reads GameClock, TideSystem, WeatherSystem.

const PAPER       := Color(0.937, 0.914, 0.843, 0.97)
const PAPER_SHADOW := Color(0.12, 0.10, 0.08, 0.22)
const INK         := Color(0.18, 0.16, 0.135)
const INK_SOFT    := Color(0.46, 0.42, 0.36)
const TRACK       := Color(0.852, 0.826, 0.745)
const TRACK_BORDER := Color(0.38, 0.345, 0.30)
const FILL        := Color(0.325, 0.41, 0.46)
const FILL_LOW    := Color(0.52, 0.46, 0.36, 0.0) # unused tint, kept for palette reference

const PANEL_POS  := Vector2(6, 6)
const PANEL_SIZE := Vector2(268, 84)
const BAR_POS    := Vector2(12, 62)
const BAR_SIZE   := Vector2(176, 10)

var _label: Label
var _bar: ColorRect
var _bar_bg: ColorRect
var _scale: Label


func _ready() -> void:
	layer = 100
	# If instantiated from DebugHUD.tscn the tree already exists — just cache.
	if find_child("HudLabel", true, false) != null:
		_label = find_child("HudLabel", true, false) as Label
		_bar = find_child("TideBar", true, false) as ColorRect
		_bar_bg = find_child("TideBarBg", true, false) as ColorRect
		_scale = find_child("ScaleLabel", true, false) as Label
		return
	_ensure_ui()


func _ensure_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# soft drop shadow — one pixel offset
	var shadow := ColorRect.new()
	shadow.name = "Shadow"
	shadow.color = PAPER_SHADOW
	shadow.position = PANEL_POS + Vector2(1, 1)
	shadow.size = PANEL_SIZE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shadow)

	var panel := ColorRect.new()
	panel.name = "Panel"
	panel.color = PAPER
	panel.position = PANEL_POS
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)

	# 1px ink border around panel (four edges)
	for e in _border_rects(PANEL_POS, PANEL_SIZE, TRACK_BORDER):
		root.add_child(e)

	var lab := Label.new()
	lab.name = "HudLabel"
	lab.position = PANEL_POS + Vector2(6, 4)
	lab.size = Vector2(PANEL_SIZE.x - 12, 46)
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", INK)
	lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	# subtle paper text: no shadow, ink only
	root.add_child(lab)
	_label = lab

	# tide bar track (border + fill)
	var bar_bg := ColorRect.new()
	bar_bg.name = "TideBarBg"
	bar_bg.color = TRACK_BORDER
	bar_bg.position = BAR_POS
	bar_bg.size = BAR_SIZE
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_bg)
	_bar_bg = bar_bg

	var track := ColorRect.new()
	track.name = "TideTrack"
	track.color = TRACK
	track.position = BAR_POS + Vector2(1, 1)
	track.size = BAR_SIZE - Vector2(2, 2)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(track)

	# walkable threshold tick (0.47) — muted vertical line
	var tick_x := BAR_POS.x + 1.0 + (BAR_SIZE.x - 2.0) * 0.47
	var tick := ColorRect.new()
	tick.name = "TideThreshold"
	tick.color = Color(0.38, 0.345, 0.30, 0.55)
	tick.position = Vector2(tick_x, BAR_POS.y + 1)
	tick.size = Vector2(1, BAR_SIZE.y - 2)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tick)

	var bar := ColorRect.new()
	bar.name = "TideBar"
	bar.color = FILL
	bar.position = BAR_POS + Vector2(1, 1)
	bar.size = Vector2((BAR_SIZE.x - 2) * 0.5, BAR_SIZE.y - 2)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	_bar = bar

	# 0 .. 1 scale, restrained small type to the right of bar
	var scale := Label.new()
	scale.name = "ScaleLabel"
	scale.position = Vector2(BAR_POS.x + BAR_SIZE.x + 6, BAR_POS.y - 1)
	scale.size = Vector2(72, BAR_SIZE.y + 2)
	scale.add_theme_font_size_override("font_size", 9)
	scale.add_theme_color_override("font_color", INK_SOFT)
	scale.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scale.text = "0  ·  潮高  ·  1"
	root.add_child(scale)
	_scale = scale


func _border_rects(pos: Vector2, sz: Vector2, col: Color) -> Array[ColorRect]:
	var top := ColorRect.new()
	top.color = col
	top.position = pos
	top.size = Vector2(sz.x, 1)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bot := ColorRect.new()
	bot.color = col
	bot.position = pos + Vector2(0, sz.y - 1)
	bot.size = Vector2(sz.x, 1)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := ColorRect.new()
	left.color = col
	left.position = pos
	left.size = Vector2(1, sz.y)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var right := ColorRect.new()
	right.color = col
	right.position = pos + Vector2(sz.x - 1, 0)
	right.size = Vector2(1, sz.y)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return [top, bot, left, right]


func _process(_delta: float) -> void:
	_update_hud()


func _update_hud() -> void:
	var lab := _label
	if lab == null:
		lab = find_child("HudLabel", true, false) as Label
		_label = lab
	var bar := _bar
	if bar == null:
		bar = find_child("TideBar", true, false) as ColorRect
		_bar = bar
	var bar_bg := _bar_bg
	if bar_bg == null:
		bar_bg = find_child("TideBarBg", true, false) as ColorRect
		_bar_bg = bar_bg
	if lab == null or bar == null:
		return

	# GameClock — clock_label() already: "第Y年 · 春夏秋冬 · 第D日  HH:MM"
	var clock_text := ""
	if typeof(GameClock) != TYPE_NIL and GameClock.has_method("clock_label"):
		clock_text = str(GameClock.clock_label())
	else:
		clock_text = "--"

	var phase := ""
	if typeof(TideSystem) != TYPE_NIL:
		var info: Dictionary = TideSystem.info if TideSystem.get("info") != null else {}
		phase = str(info.get("phase", "—"))
	else:
		phase = "—"

	var weather := ""
	if typeof(WeatherSystem) != TYPE_NIL:
		weather = str(WeatherSystem.get("weather"))
	else:
		weather = "—"

	var hint := ""
	if typeof(TideSystem) != TYPE_NIL and TideSystem.has_method("tide_hint"):
		hint = str(TideSystem.tide_hint())
	else:
		hint = ""

	# Three lines: clock / phase · weather / hint
	lab.text = "%s\n%s  ·  %s\n%s" % [clock_text, phase, weather, hint]

	# Horizontal tide height 0..1
	var h := 0.5
	if typeof(TideSystem) != TYPE_NIL:
		h = float(TideSystem.get("height"))
	h = clampf(h, 0.0, 1.0)
	var inner_w := BAR_SIZE.x - 2.0
	var inner_h := BAR_SIZE.y - 2.0
	bar.size.x = inner_w * h
	bar.size.y = inner_h
	# keep bar anchored left inside track
	bar.position = BAR_POS + Vector2(1, 1)
