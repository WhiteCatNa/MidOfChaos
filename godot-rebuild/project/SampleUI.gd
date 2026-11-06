extends CanvasLayer
class_name SampleUI
## Godot presentation only. All game state and transactions belong to C++ Core.
## Main calls handle_key(event) before issuing world commands.

signal command(action: String, payload: Dictionary)

const DESIGN := Vector2(1280, 720)
const INK := Color("293f38")
const MUTED := Color("778174")
const PAPER := Color("f3ead5")
const PAPER_LIGHT := Color("fff8e7")
const PAPER_DARK := Color("e2d7bc")
const SEA := Color("315e57")
const SEA_LIGHT := Color("d8e2cd")
const WOOD := Color("766044")
const GOLD := Color("b28c43")
const RUST := Color("a2583d")

var _root: Control
var _hud: Control
var _shade: ColorRect
var _modal_layer: Control
var _notice: PanelContainer
var _notice_text: Label
var _font: Font
var _icons: Callable
var _theme: Theme
var _state: Dictionary = {}
var _modal := ""
var _selected := 0
var _bag_cells: Array[Button] = []
var _bag_count: Label
var _detail: VBoxContainer
var _swap_button: Button
var _date: Label
var _weather: Label
var _tide: Label
var _tide_bar: ProgressBar
var _money: Label
var _energy: Label
var _energy_bar: ProgressBar
var _scene_name: Label
var _prompt: PanelContainer
var _prompt_text: Label
var _hotbar: Array[Button] = []
var _hotbar_names: Label
var _dialog: Dictionary = {}
var _dialog_line := 0
var _dialog_text: Label
var _dialog_next: Button
var _message_age := 99.0
var _inventory_signature := ""
var _save_button: Button
var _load_button: Button
var _trade_summary: Label

func build_ui(font: Font, icon_provider: Callable) -> void:
	_font = font
	_icons = icon_provider
	if is_instance_valid(_root):
		_root.queue_free()
	_theme = _make_theme()
	_root = Control.new()
	_root.name = "CoastalInterface"
	_root.size = DESIGN
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _theme
	add_child(_root)
	_hud = Control.new()
	_hud.size = DESIGN
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud)
	_build_hud()
	_shade = ColorRect.new()
	_shade.color = Color(0.08, 0.15, 0.13, 0.66)
	_shade.size = DESIGN
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.visible = false
	_root.add_child(_shade)
	_modal_layer = Control.new()
	_modal_layer.size = DESIGN
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_modal_layer)
	_notice = _paper(Vector2(350, 610), Vector2(580, 42), PAPER_LIGHT)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_notice)
	_notice_text = _label("", 18, INK)
	_notice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_child(_notice_text)
	_notice.visible = false
	if not get_viewport().size_changed.is_connected(_resize):
		get_viewport().size_changed.connect(_resize)
	_resize()
	set_process(true)

func _resize() -> void:
	if not is_instance_valid(_root):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := minf(viewport_size.x / DESIGN.x, viewport_size.y / DESIGN.y)
	_root.scale = Vector2(factor, factor)
	_root.position = (viewport_size - DESIGN * factor) * 0.5

func _process(delta: float) -> void:
	if not is_instance_valid(_notice):
		return
	_message_age += delta
	_notice.visible = _message_age < 5.0
	if _notice.visible:
		_notice.position.y = 664.0 if is_modal_open() else 126.0
		_notice.modulate.a = minf(1.0, (5.0 - _message_age) / 0.45)

func _make_theme() -> Theme:
	var result := Theme.new()
	if _font != null:
		result.default_font = _font
	result.default_font_size = 20
	result.set_color("font_color", "Label", INK)
	result.set_color("font_color", "Button", INK)
	result.set_color("font_hover_color", "Button", SEA)
	result.set_color("font_pressed_color", "Button", PAPER_LIGHT)
	result.set_color("font_focus_color", "Button", SEA)
	result.set_color("font_disabled_color", "Button", MUTED)
	result.set_stylebox("normal", "Button", _box(PAPER_DARK, Color("c9bea4"), 1, 6))
	result.set_stylebox("hover", "Button", _box(SEA_LIGHT, SEA, 2, 6))
	result.set_stylebox("pressed", "Button", _box(SEA, SEA, 2, 6))
	result.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, GOLD, 2, 6))
	result.set_stylebox("disabled", "Button", _box(Color("e8dfca"), Color("d5cbb6"), 1, 6))
	result.set_constant("outline_size", "Button", 0)
	result.set_constant("h_separation", "Button", 8)
	result.set_constant("separation", "VBoxContainer", 12)
	result.set_constant("separation", "HBoxContainer", 10)
	result.set_stylebox("background", "ProgressBar", _box(Color("d3d0b5"), Color.TRANSPARENT, 0, 3))
	result.set_stylebox("fill", "ProgressBar", _box(SEA, Color.TRANSPARENT, 0, 3))
	return result

func _box(fill: Color, stroke: Color = Color.TRANSPARENT, thickness: int = 0, radius: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = stroke
	box.set_border_width_all(thickness)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func _paper(at: Vector2, dimensions: Vector2, fill: Color = PAPER) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = dimensions
	panel.add_theme_stylebox_override("panel", _box(fill, Color("b4ad91"), 1, 7))
	return panel

func _label(text: String, font_size: int = 20, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	if primary:
		button.add_theme_stylebox_override("normal", _box(SEA, SEA, 1, 6))
		button.add_theme_color_override("font_color", PAPER_LIGHT)
		button.add_theme_color_override("font_hover_color", INK)
	return button

func _place(node: Control, parent: Node, at: Vector2, dimensions: Vector2) -> void:
	parent.add_child(node)
	node.position = at
	node.size = dimensions

func _rule(parent: Node, at: Vector2, width: float) -> void:
	var line := ColorRect.new()
	line.color = Color("c9c1a8")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(line, parent, at, Vector2(width, 1))

func _build_hud() -> void:
	var calendar := _paper(Vector2(24, 22), Vector2(288, 92))
	_hud.add_child(calendar)
	var time_rows := VBoxContainer.new()
	time_rows.add_theme_constant_override("separation", 5)
	calendar.add_child(time_rows)
	var top := HBoxContainer.new()
	time_rows.add_child(top)
	_date = _label("", 21)
	_date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_date)
	_weather = _label("", 17, MUTED)
	top.add_child(_weather)
	var tide_row := HBoxContainer.new()
	time_rows.add_child(tide_row)
	_tide = _label("", 17, SEA)
	_tide.custom_minimum_size.x = 116
	tide_row.add_child(_tide)
	_tide_bar = ProgressBar.new()
	_tide_bar.show_percentage = false
	_tide_bar.max_value = 1.0
	_tide_bar.custom_minimum_size = Vector2(110, 7)
	_tide_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tide_row.add_child(_tide_bar)
	var purse := _paper(Vector2(1020, 22), Vector2(236, 92))
	_hud.add_child(purse)
	var purse_rows := VBoxContainer.new()
	purse_rows.add_theme_constant_override("separation", 5)
	purse.add_child(purse_rows)
	_money = _label("", 21)
	purse_rows.add_child(_money)
	var energy_row := HBoxContainer.new()
	purse_rows.add_child(energy_row)
	_energy = _label("", 17, MUTED)
	_energy.custom_minimum_size.x = 92
	energy_row.add_child(_energy)
	_energy_bar = ProgressBar.new()
	_energy_bar.show_percentage = false
	_energy_bar.max_value = 100.0
	_energy_bar.custom_minimum_size = Vector2(104, 7)
	_energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_row.add_child(_energy_bar)
	_scene_name = _label("", 17, Color("fff3d6"))
	_scene_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scene_name.add_theme_color_override("font_shadow_color", Color(0.1, 0.15, 0.12, 0.8))
	_scene_name.add_theme_constant_override("shadow_offset_y", 2)
	_place(_scene_name, _hud, Vector2(490, 30), Vector2(300, 24))
	var controls := _label("WASD 移动   E 互动   Tab 背包   Esc 暂停", 16, PAPER_LIGHT)
	controls.add_theme_color_override("font_shadow_color", Color(0.08, 0.12, 0.1, 0.9))
	controls.add_theme_constant_override("shadow_offset_y", 1)
	_place(controls, _hud, Vector2(24, 674), Vector2(390, 24))
	var dock := _paper(Vector2(372, 632), Vector2(536, 74), Color("e9dfc4"))
	_hud.add_child(dock)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	dock.add_child(slots)
	for index in range(9):
		var button := Button.new()
		button.custom_minimum_size = Vector2(50, 56)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func() -> void: command.emit("select_hotbar", {"slot": index}))
		slots.add_child(button)
		_hotbar.append(button)
	_hotbar_names = _label("", 16, PAPER_LIGHT)
	_hotbar_names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hotbar_names.add_theme_color_override("font_shadow_color", Color(0.1, 0.15, 0.12, 0.9))
	_hotbar_names.add_theme_constant_override("shadow_offset_y", 1)
	_place(_hotbar_names, _hud, Vector2(430, 606), Vector2(420, 24))
	_prompt = _paper(Vector2(950, 585), Vector2(306, 51), Color("f7eed7"))
	_hud.add_child(_prompt)
	_prompt_text = _label("", 17, SEA)
	_prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.add_child(_prompt_text)
	_prompt.visible = false

func refresh(state: Dictionary) -> void:
	_state = state
	if not is_instance_valid(_root):
		return
	_date.text = str(state.get("clock", ""))
	_weather.text = str(state.get("weather", ""))
	var tide_name := str(state.get("tide_phase", ""))
	_tide.text = tide_name + (" · 可赶海" if bool(state.get("flats_walkable", false)) else "")
	_tide_bar.value = float(state.get("tide_height", 0.0))
	_money.text = "零钱  %d 金" % int(state.get("money", 0))
	var stamina := float(state.get("stamina", 0.0))
	_energy.text = "力气  %d" % roundi(stamina)
	_energy_bar.value = stamina
	_energy_bar.add_theme_stylebox_override("fill", _box(RUST if stamina < 25.0 else SEA, Color.TRANSPARENT, 0, 3))
	_scene_name.text = str(state.get("scene_name", ""))
	var prompt: Dictionary = state.get("prompt", {})
	var prompt_title := str(prompt.get("title", ""))
	_prompt.visible = not prompt_title.is_empty() and not is_modal_open()
	_prompt_text.text = "E  %s  ·  %s" % [str(prompt.get("verb", "互动")), prompt_title]
	var inventory: Array = state.get("inventory", [])
	var signature := str(inventory) + ":" + str(state.get("hotbar", 0))
	if signature != _inventory_signature:
		_inventory_signature = signature
		for index in range(_hotbar.size()):
			var item: Dictionary = inventory[index] if index < inventory.size() else {}
			_fill_slot(_hotbar[index], item, index, index == int(state.get("hotbar", 0)), true)
		if _modal == "bag":
			_refresh_bag()
	var hand: Dictionary = inventory[int(state.get("hotbar", 0))] if int(state.get("hotbar", 0)) >= 0 and int(state.get("hotbar", 0)) < inventory.size() else {}
	_hotbar_names.text = str(hand.get("name", "")) if int(hand.get("count", 0)) > 0 else "手中空着"
	if _modal == "bag" and is_instance_valid(_bag_count):
		_bag_count.text = "%d / 24 格    零钱 %d 金" % [_used_slots(), int(state.get("money", 0))]
	if _modal == "trade" and is_instance_valid(_trade_summary):
		_trade_summary.text = ("阿珍只收新鲜渔获。\n" if int(state.get("trade_kind", -1)) == 0 else "渔具铺柜台可售卖物资。\n") + "随身物品  %d / 24 格\n零钱  %d 金" % [_used_slots(), int(state.get("money", 0))]
	if _modal == "pause" and is_instance_valid(_load_button):
		_load_button.disabled = not bool(state.get("has_save", false))

func _used_slots() -> int:
	var used := 0
	for item in _state.get("inventory", []):
		if int(item.get("count", 0)) > 0:
			used += 1
	return used

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _fill_slot(button: Button, item: Dictionary, index: int, selected: bool, compact: bool) -> void:
	_clear_children(button)
	button.add_theme_stylebox_override("normal", _box(SEA_LIGHT if selected else Color("eee5ce"), SEA if selected else Color("cfc4a8"), 2 if selected else 1, 5))
	button.tooltip_text = str(item.get("name", "空格"))
	var filled := int(item.get("count", 0)) > 0
	if filled:
		var texture: Texture2D = _icon(int(item.get("icon", -1)))
		if texture != null:
			var picture := TextureRect.new()
			picture.texture = texture
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_place(picture, button, Vector2(7, 10) if compact else Vector2(15, 9), Vector2(36, 36) if compact else Vector2(56, 49))
		var count := _label(str(item.get("count", 0)), 14 if compact else 16, INK)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(count, button, Vector2(20, 36) if compact else Vector2(40, 62), Vector2(24, 17) if compact else Vector2(36, 20))
		if int(item.get("quality", 0)) > 0:
			var quality := _label("★", 12 if compact else 16, GOLD)
			_place(quality, button, Vector2(5, 37) if compact else Vector2(9, 62), Vector2(18, 20))
	if index < 9:
		var number := _label(str(index + 1), 11 if compact else 13, SEA if selected else MUTED)
		_place(number, button, Vector2(5, 2), Vector2(16, 16))

func _icon(id: int) -> Texture2D:
	if _icons.is_valid() and id >= 0:
		return _icons.call(id) as Texture2D
	return null

func show_message(text: String) -> void:
	if text.is_empty():
		return
	_message_age = 0.0
	if is_instance_valid(_notice_text):
		_notice_text.text = text
		_notice.visible = true
		_notice.modulate.a = 1.0

func is_modal_open() -> bool:
	return not _modal.is_empty()

func modal_kind() -> String:
	return _modal

func close_modal() -> void:
	_modal = ""
	_dialog = {}
	_bag_cells.clear()
	if is_instance_valid(_modal_layer):
		_clear_children(_modal_layer)
	if is_instance_valid(_shade):
		_shade.visible = false
	if is_instance_valid(_root):
		var focus := _root.get_viewport().gui_get_focus_owner()
		if focus != null:
			focus.release_focus()

func _start_modal(kind: String) -> void:
	close_modal()
	_modal = kind
	_shade.visible = true
	_prompt.visible = false

func _modal_frame(title: String, subtitle: String, at: Vector2 = Vector2(128, 64), dimensions: Vector2 = Vector2(1024, 588)) -> Control:
	var panel := _paper(at, dimensions)
	_modal_layer.add_child(panel)
	var content := Control.new()
	content.custom_minimum_size = dimensions - Vector2(24, 16)
	panel.add_child(content)
	var heading := _label(title, 30, INK)
	_place(heading, content, Vector2(18, 13), Vector2(dimensions.x - 100, 42))
	var sub := _label(subtitle, 16, MUTED)
	_place(sub, content, Vector2(20, 57), Vector2(dimensions.x - 110, 24))
	var close := _button("×", close_modal)
	close.add_theme_font_size_override("font_size", 25)
	_place(close, content, Vector2(dimensions.x - 76, 10), Vector2(38, 38))
	_rule(content, Vector2(20, 91), dimensions.x - 64)
	return content

func open_bag() -> void:
	_start_modal("bag")
	_selected = clampi(_selected, 0, 23)
	var frame := _modal_frame("随身竹筐", "收好每一次退潮带回的东西")
	_bag_count = _label("", 17, SEA)
	_bag_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_bag_count, frame, Vector2(570, 25), Vector2(342, 26))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_place(grid, frame, Vector2(20, 111), Vector2(568, 360))
	for index in range(24):
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(88, 84)
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.pressed.connect(func() -> void: _select_bag(index))
		grid.add_child(cell)
		_bag_cells.append(cell)
	var detail_panel := _paper(Vector2(612, 111), Vector2(366, 360), Color("e5dfc9"))
	frame.add_child(detail_panel)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 9)
	detail_panel.add_child(_detail)
	var sell_fish := _button("1  批量售卖新鲜渔获", func() -> void: command.emit("sell", {"kind": 0}))
	_place(sell_fish, frame, Vector2(20, 490), Vector2(272, 46))
	var sell_goods := _button("2  批量售卖可交易物品", func() -> void: command.emit("sell", {"kind": 1}))
	_place(sell_goods, frame, Vector2(304, 490), Vector2(284, 46))
	var help := _label("方向键 / 点击选择    E 选为手持\nTab / Esc 合上竹筐", 16, MUTED)
	_place(help, frame, Vector2(618, 490), Vector2(350, 48))
	_refresh_bag()

func _select_bag(index: int) -> void:
	_selected = clampi(index, 0, 23)
	_refresh_bag()

func _refresh_bag() -> void:
	if _modal != "bag" or not is_instance_valid(_detail):
		return
	var inventory: Array = _state.get("inventory", [])
	for index in range(_bag_cells.size()):
		var item: Dictionary = inventory[index] if index < inventory.size() else {}
		_fill_slot(_bag_cells[index], item, index, index == _selected, false)
	_bag_count.text = "%d / 24 格    零钱 %d 金" % [_used_slots(), int(_state.get("money", 0))]
	_clear_children(_detail)
	var item: Dictionary = inventory[_selected] if _selected < inventory.size() else {}
	if int(item.get("count", 0)) <= 0:
		_detail.add_child(_label("空着的一格", 25, SEA))
		var empty := _label("给下一次退潮的收获\n留一点位置。", 19, MUTED)
		empty.custom_minimum_size.y = 100
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_detail.add_child(empty)
		return
	var hero_row := HBoxContainer.new()
	hero_row.custom_minimum_size.y = 88
	_detail.add_child(hero_row)
	var hero := TextureRect.new()
	hero.texture = _icon(int(item.get("icon", -1)))
	hero.custom_minimum_size = Vector2(88, 88)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_row.add_child(hero)
	var category := _label(str(item.get("category", "随身物品")), 17, SEA)
	category.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(category)
	var name_label := _label(str(item.get("name", "")), 27)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail.add_child(name_label)
	_detail.add_child(_label("%s  ·  %d 件" % [str(item.get("quality_name", "普通品质")), int(item.get("count", 0))], 18, MUTED))
	_detail.add_child(_label("估值  %d 金 / 件" % int(item.get("value", 0)), 20))
	var fresh_text := "新鲜渔获，适合尽早出售" if bool(item.get("fresh", false)) else ""
	if not fresh_text.is_empty():
		_detail.add_child(_label(fresh_text, 16, MUTED))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(spacer)
	var action_text := "E  选为手持物品" if _selected < 9 else "E  与快捷栏 %d 交换" % (int(_state.get("hotbar", 0)) + 1)
	_swap_button = _button(action_text, _activate_selected, true)
	_detail.add_child(_swap_button)

func _activate_selected() -> void:
	var inventory: Array = _state.get("inventory", [])
	if _selected >= inventory.size() or int(inventory[_selected].get("count", 0)) <= 0:
		show_message("这一格是空的。")
		return
	command.emit("swap", {"slot": _selected})

func show_dialog(data: Dictionary) -> void:
	_start_modal("dialog")
	_dialog = data.duplicate(true)
	_dialog_line = 0
	var at := Vector2(180, 404)
	var dimensions := Vector2(920, 236)
	var frame := _modal_frame(str(data.get("name", "村里人")), str(data.get("role", "")), at, dimensions)
	_dialog_text = _label("", 23)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_dialog_text, frame, Vector2(22, 106), Vector2(836, 62))
	var gift := _button("G  赠礼", func() -> void: command.emit("gift", {"npc": int(_dialog.get("npc", -1))}))
	gift.add_theme_font_size_override("font_size", 17)
	_place(gift, frame, Vector2(20, 176), Vector2(126, 36))
	if bool(data.get("can_trade", false)):
		var trade := _button("看看今日收购", show_trade)
		trade.add_theme_font_size_override("font_size", 17)
		_place(trade, frame, Vector2(160, 176), Vector2(180, 36))
	_dialog_next = _button("E  继续", _advance_dialog, true)
	_dialog_next.add_theme_font_size_override("font_size", 17)
	_place(_dialog_next, frame, Vector2(712, 176), Vector2(148, 36))
	_update_dialog_line()

func _update_dialog_line() -> void:
	var lines: Array = _dialog.get("lines", [])
	_dialog_text.text = str(lines[_dialog_line]) if _dialog_line < lines.size() else "今天也顺顺当当地过吧。"
	_dialog_next.text = "E  合上话头" if _dialog_line >= lines.size() - 1 else "E  继续"

func _advance_dialog() -> void:
	_dialog_line += 1
	var lines: Array = _dialog.get("lines", [])
	if _dialog_line >= lines.size():
		close_modal()
	else:
		_update_dialog_line()

func show_trade() -> void:
	_start_modal("trade")
	var frame := _modal_frame("今日收购", "先看看竹筐里的收获，再决定换些什么", Vector2(270, 140), Vector2(740, 440))
	_trade_summary = _label("", 21)
	_trade_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_trade_summary, frame, Vector2(24, 116), Vector2(650, 124))
	var fish := _button("1  售卖全部新鲜渔获", func() -> void: command.emit("sell", {"kind": 0}), true)
	fish.disabled = int(_state.get("trade_kind", -1)) != 0
	_place(fish, frame, Vector2(24, 266), Vector2(320, 48))
	var goods := _button("2  售卖可交易物资", func() -> void: command.emit("sell", {"kind": 1}))
	goods.disabled = int(_state.get("trade_kind", -1)) != 1
	_place(goods, frame, Vector2(358, 266), Vector2(320, 48))
	var back := _button("Esc  返回", close_modal)
	_place(back, frame, Vector2(24, 332), Vector2(654, 42))
	refresh(_state)

func show_pause() -> void:
	_start_modal("pause")
	var frame := _modal_frame("歇一会儿", "潮水和村里的日子，等你回来再继续", Vector2(380, 124), Vector2(520, 480))
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	_place(buttons, frame, Vector2(28, 114), Vector2(416, 284))
	buttons.add_child(_button("E  继续游玩", func() -> void:
		close_modal()
		command.emit("resume", {}), true))
	_save_button = _button("S  保存这一天", func() -> void: command.emit("save", {}))
	buttons.add_child(_save_button)
	_load_button = _button("L  读取上次记录", func() -> void: command.emit("load", {}))
	_load_button.disabled = not bool(_state.get("has_save", false))
	buttons.add_child(_load_button)
	buttons.add_child(_button("重新开始", show_restart_confirm))
	buttons.add_child(_button("Q  离开游戏", func() -> void: command.emit("quit", {})))

func show_sleep() -> void:
	_start_modal("sleep")
	var frame := _modal_frame("枕着潮声睡一觉", "醒来以后，去看看海的样子", Vector2(350, 180), Vector2(580, 340))
	var dawn := _button("1  睡到明天清晨", func() -> void: command.emit("sleep", {"kind": 0}), true)
	_place(dawn, frame, Vector2(24, 120), Vector2(504, 48))
	var low := _button("2  歇到下一次退潮", func() -> void: command.emit("sleep", {"kind": 1}))
	_place(low, frame, Vector2(24, 183), Vector2(504, 48))
	var cancel := _button("暂时不睡", close_modal)
	_place(cancel, frame, Vector2(24, 246), Vector2(504, 42))

func handle_key(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return is_modal_open()
	var key := key_event.physical_keycode
	if key == 0:
		key = key_event.keycode
	if key == KEY_TAB:
		if _modal == "bag":
			close_modal()
		elif _modal.is_empty():
			open_bag()
		return true
	if key == KEY_ESCAPE:
		if is_modal_open():
			close_modal()
		else:
			show_pause()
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
			command.emit("sell", {"kind": 0})
		elif key == KEY_2:
			command.emit("sell", {"kind": 1})
		return true
	if _modal == "dialog":
		if key == KEY_E or key == KEY_SPACE or key == KEY_ENTER:
			_advance_dialog()
		elif key == KEY_G:
			command.emit("gift", {"npc": int(_dialog.get("npc", -1))})
		return true
	if _modal == "trade":
		if key == KEY_1 or key == KEY_2:
			command.emit("sell", {"kind": 0 if key == KEY_1 else 1})
		return true
	if _modal == "sleep":
		if key == KEY_1 or key == KEY_E or key == KEY_ENTER:
			command.emit("sleep", {"kind": 0})
		elif key == KEY_2:
			command.emit("sleep", {"kind": 1})
		return true
	if _modal == "pause":
		if key == KEY_E or key == KEY_ENTER:
			close_modal()
			command.emit("resume", {})
		elif key == KEY_S:
			command.emit("save", {})
		elif key == KEY_L and bool(_state.get("has_save", false)):
			command.emit("load", {})
		elif key == KEY_Q:
			command.emit("quit", {})
		return true
	if is_modal_open():
		return true
	if key >= KEY_1 and key <= KEY_9:
		command.emit("select_hotbar", {"slot": int(key - KEY_1)})
		return true
	return false

func show_recipes(recipes: Array) -> void:
	_start_modal("cook")
	var frame := _modal_frame("灶台里的烟火", "做饭需要材料，结果会收进竹筐", Vector2(205, 86), Vector2(870, 550))
	var scroll := ScrollContainer.new()
	_place(scroll, frame, Vector2(24,110), Vector2(782,386))
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for recipe: Dictionary in recipes:
		var item := VBoxContainer.new()
		rows.add_child(item)
		item.add_child(_label(str(recipe.get("name","")),22))
		item.add_child(_label(str(recipe.get("need","")),17,MUTED))
		var index: int = int(recipe.get("index",0))
		var button := _button("做这一份",func() -> void: command.emit("cook",{"index":index}),true)
		button.disabled = not bool(recipe.get("available",false))
		item.add_child(button)

func show_quests(quests: Array) -> void:
	_start_modal("quests")
	var frame := _modal_frame("主街告示板", "替乡邻跑一趟，日子就熟悉了一点", Vector2(205,86),Vector2(870,550))
	var scroll := ScrollContainer.new()
	_place(scroll,frame,Vector2(24,110),Vector2(782,386))
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for quest: Dictionary in quests:
		var item := VBoxContainer.new()
		rows.add_child(item)
		item.add_child(_label(str(quest.get("name","")),22))
		item.add_child(_label("%s   报酬 %d 金" % [str(quest.get("detail","")),int(quest.get("reward",0))],17,MUTED))
		var index: int = int(quest.get("index",0))
		var done: bool = bool(quest.get("completed",false))
		var button := _button("已经完成" if done else "交付委托" if bool(quest.get("accepted",false)) else "接下委托",func()->void: command.emit("quest",{"index":index}),true)
		button.disabled=done
		item.add_child(button)

func show_restart_confirm() -> void:
	_start_modal("restart")
	var frame := _modal_frame("重新开始这段日子？", "当前未保存的进度会丢失，已有存档会保留", Vector2(350,210),Vector2(580,280))
	var start := _button("确认重新开始",func()->void: command.emit("new_game",{}),true)
	_place(start,frame,Vector2(24,120),Vector2(504,48))
	var cancel := _button("返回继续游玩",close_modal)
	_place(cancel,frame,Vector2(24,183),Vector2(504,42))
