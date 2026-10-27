extends CanvasLayer
## Restrained bag. Toggle on action "inventory" (Tab / B, via InputSetup).
## No HP / stamina. Paper/ink palette matches DebugHUD.
## Works both as script-node (Main._try_script_node) and as BagPanel.tscn.

const PAPER        := Color(0.937, 0.914, 0.843, 0.97)
const PAPER_SHADOW := Color(0.12, 0.10, 0.08, 0.22)
const INK          := Color(0.18, 0.16, 0.135)
const INK_SOFT     := Color(0.46, 0.42, 0.36)
const INK_MUTED    := Color(0.54, 0.50, 0.44)
const TRACK_BORDER := Color(0.38, 0.345, 0.30)
const FILL         := Color(0.325, 0.41, 0.46)
const DIM          := Color(0.08, 0.07, 0.06, 0.32)

# 640x360 canvas: centered panel
const PANEL_SIZE := Vector2(288, 204)
const PANEL_POS  := Vector2(176, 72) # (640-288)/2 , (360-204)/2 ~72

var _root: Control
var _dim: ColorRect
var _panel: ColorRect
var _title: Label
var _count: Label
var _empty: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _hint: Label


func _ready() -> void:
	layer = 80
	visible = false
	# If instantiated from BagPanel.tscn the tree already exists — cache then bind.
	if find_child("BagPanelRoot", true, false) != null:
		_cache_from_scene()
	else:
		_ensure_ui()
	_connect_inventory()
	_refresh()


func _cache_from_scene() -> void:
	_root = find_child("BagPanelRoot", true, false) as Control
	_dim = find_child("BagDim", true, false) as ColorRect
	_panel = find_child("BagPanelBg", true, false) as ColorRect
	_title = find_child("BagTitle", true, false) as Label
	_count = find_child("BagCount", true, false) as Label
	_empty = find_child("BagEmpty", true, false) as Label
	_scroll = find_child("BagScroll", true, false) as ScrollContainer
	_list = find_child("BagList", true, false) as VBoxContainer
	_hint = find_child("BagHint", true, false) as Label


func _ensure_ui() -> void:
	var root := Control.new()
	root.name = "BagPanelRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root

	var dim := ColorRect.new()
	dim.name = "BagDim"
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	# Click dim to close — restrained, no extra chrome.
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			visible = false
	)
	root.add_child(dim)
	_dim = dim

	var shadow := ColorRect.new()
	shadow.name = "BagShadow"
	shadow.color = PAPER_SHADOW
	shadow.position = PANEL_POS + Vector2(1, 1)
	shadow.size = PANEL_SIZE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shadow)

	var panel := ColorRect.new()
	panel.name = "BagPanelBg"
	panel.color = PAPER
	panel.position = PANEL_POS
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)
	_panel = panel

	for e in _border_rects(PANEL_POS, PANEL_SIZE, TRACK_BORDER):
		root.add_child(e)

	var title := Label.new()
	title.name = "BagTitle"
	title.position = PANEL_POS + Vector2(10, 8)
	title.size = Vector2(160, 16)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", INK)
	title.text = "行囊"
	root.add_child(title)
	_title = title

	var count := Label.new()
	count.name = "BagCount"
	count.position = PANEL_POS + Vector2(PANEL_SIZE.x - 88, 8)
	count.size = Vector2(78, 16)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_font_size_override("font_size", 10)
	count.add_theme_color_override("font_color", INK_SOFT)
	count.text = ""
	root.add_child(count)
	_count = count

	# hairline under header
	var sep := ColorRect.new()
	sep.name = "BagSep"
	sep.color = Color(0.38, 0.345, 0.30, 0.35)
	sep.position = PANEL_POS + Vector2(10, 26)
	sep.size = Vector2(PANEL_SIZE.x - 20, 1)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sep)

	var empty := Label.new()
	empty.name = "BagEmpty"
	empty.position = PANEL_POS + Vector2(10, 42)
	empty.size = Vector2(PANEL_SIZE.x - 20, 120)
	empty.add_theme_font_size_override("font_size", 11)
	empty.add_theme_color_override("font_color", INK_SOFT)
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty.text = "背包空空 · 去滩涂走走"
	root.add_child(empty)
	_empty = empty

	var scroll := ScrollContainer.new()
	scroll.name = "BagScroll"
	scroll.position = PANEL_POS + Vector2(10, 36)
	scroll.size = Vector2(PANEL_SIZE.x - 20, 138)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	# keep scrollbar thin when visible
	root.add_child(scroll)
	_scroll = scroll

	var list := VBoxContainer.new()
	list.name = "BagList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	_list = list

	var hint := Label.new()
	hint.name = "BagHint"
	hint.position = PANEL_POS + Vector2(10, PANEL_SIZE.y - 20)
	hint.size = Vector2(PANEL_SIZE.x - 20, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_color_override("font_color", INK_MUTED)
	hint.text = "Tab / B  开关  ·  轻装上阵，无体力条"
	root.add_child(hint)
	_hint = hint


func _border_rects(pos: Vector2, sz: Vector2, col: Color) -> Array[ColorRect]:
	var top := ColorRect.new()
	top.color = col; top.position = pos; top.size = Vector2(sz.x, 1); top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bot := ColorRect.new()
	bot.color = col; bot.position = pos + Vector2(0, sz.y - 1); bot.size = Vector2(sz.x, 1); bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := ColorRect.new()
	left.color = col; left.position = pos; left.size = Vector2(1, sz.y); left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var right := ColorRect.new()
	right.color = col; right.position = pos + Vector2(sz.x - 1, 0); right.size = Vector2(1, sz.y); right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return [top, bot, left, right]


func _connect_inventory() -> void:
	var inv := get_node_or_null("/root/Inventory")
	if inv != null and inv.has_signal("changed"):
		if not inv.changed.is_connected(_refresh):
			inv.changed.connect(_refresh)
	else:
		# Autoload may not be ready at _ready when running as tool/isolated — retry one frame.
		await get_tree().process_frame
		var inv2 := get_node_or_null("/root/Inventory")
		if inv2 != null and inv2.has_signal("changed") and not inv2.changed.is_connected(_refresh):
			inv2.changed.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		visible = !visible
		if visible:
			_refresh()
		get_viewport().set_input_as_handled()
		return
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	if _list == null:
		_list = find_child("BagList", true, false) as VBoxContainer
	if _empty == null:
		_empty = find_child("BagEmpty", true, false) as Label
	if _count == null:
		_count = find_child("BagCount", true, false) as Label
	if _list == null:
		return

	# Clear previous rows.
	for c in _list.get_children():
		c.queue_free()

	var inv := get_node_or_null("/root/Inventory")
	var stacks: Array = []
	if inv != null and "stacks" in inv:
		stacks = inv.get("stacks")

	var total := 0
	var kinds := 0
	for s in stacks:
		if s is Dictionary:
			total += int((s as Dictionary).get("n", 0))
			kinds += 1

	if _count:
		if kinds == 0:
			_count.text = ""
		else:
			_count.text = "%d 种 · %d 件" % [kinds, total]

	var is_empty := stacks.is_empty()
	if _empty:
		_empty.visible = is_empty
	if _scroll:
		_scroll.visible = not is_empty
	if is_empty:
		return

	for s in stacks:
		if s is not Dictionary:
			continue
		var d: Dictionary = s as Dictionary
		var id := str(d.get("id", ""))
		if id.is_empty():
			continue
		var n := int(d.get("n", 0))
		var rare := bool(d.get("rare", false))
		_list.add_child(_make_row(id, n, rare))


func _make_row(id: String, n: int, rare: bool) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)

	var bg := ColorRect.new()
	bg.color = Color(0.852, 0.826, 0.745, 0.55)
	bg.custom_minimum_size = Vector2(4, 18)
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bg)
	if rare:
		bg.color = Color(0.72, 0.62, 0.38, 0.45)

	var name_lab := Label.new()
	name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lab.add_theme_font_size_override("font_size", 11)
	name_lab.add_theme_color_override("font_color", INK)
	name_lab.clip_text = true
	name_lab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lab.text = ("★ %s" % id) if rare else id
	row.add_child(name_lab)

	var n_lab := Label.new()
	n_lab.custom_minimum_size = Vector2(48, 0)
	n_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n_lab.add_theme_font_size_override("font_size", 11)
	n_lab.add_theme_color_override("font_color", INK_SOFT if not rare else FILL)
	n_lab.text = "×%d" % n
	row.add_child(n_lab)

	return row
