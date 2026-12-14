extends RefCounted
## Two real containers, no drag-and-drop copies. Every transfer uses the fresh
## quote returned by Core. The same cells stay on screen after a move.
const CatchLabel := preload("res://CatchLabel.gd")
const INK := Color("422b27")
const TEAL := Color("14505a")
const RUST := Color("8a3623")
const COLUMNS := [6, 4]
var ui: CanvasLayer
var frame: Control
var data: Dictionary
var sides: Array
var cells := [[], []]
var headings: Array[Label] = []
var cursor := [0, 0]
var side := 0
var quantity := 1
var receipt: Label
var estimate: Label
var detail: Label
var change: Label
var amount: Label
var less: Button
var more: Button
var all: Button
var submit: Button
var back: Button
var armed := true

func _line(words: String, x: int, y: int, width: int, color: Color) -> Label:
	var label: Label = ui._tide_line(frame, words, Vector2(x, y), width, color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func _button(text: String, action: Callable, x: int, width: int, primary := false) -> Button:
	var button: Button = ui._button(text, action, primary)
	ui._place(button, frame, Vector2(x, 561), Vector2(width, 60))
	return button

func attach(owner: CanvasLayer, book: Dictionary) -> void:
	ui = owner
	frame = ui._modal_frame("出货簿", "方向键选格   Tab 换边   − / + 改数量   Home 一件   End 全部   Enter 确定   B / Esc 收起", Vector2(116, 29), Vector2(1048, 662), close)
	frame.name = "ShippingBook"
	for group: int in 2:
		var x := 22 if group == 0 else 636
		var columns: int = COLUMNS[group]
		var rows: Array = book.basket if group == 0 else book.bin
		headings.append(_line("", x, 103, 530 if group == 0 else 370, TEAL))
		for i: int in rows.size():
			var tile := Button.new()
			tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			tile.pressed.connect(select_cell.bind(group, i))
			ui._place(tile, frame, Vector2(x + (i % columns) * 92, 142 + int(i / columns) * 90), Vector2(86, 84))
			cells[group].append(tile)
	ui._rule(frame, Vector2(637, 419), 358)
	estimate = _line("", 639, 424, 363, TEAL)
	receipt = _line("", 639, 462, 363, INK)
	detail = _line("", 24, 510, 636, INK)
	change = _line("", 667, 510, 331, TEAL)
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	back = _button("收起", close, 22, 166)
	less = _button("−", adjust.bind(-1), 227, 68)
	amount = _line("", 299, 574, 148, INK)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	more = _button("+", adjust.bind(1), 451, 68)
	all = _button("全部", take_all, 529, 146)
	submit = _button("装进箱里", move_goods, 701, 297, true)
	cursor[0] = clampi(int(book.hotbar), 0, book.basket.size()-1)
	update(book)

func close() -> void:
	ui.command.emit("shipping_book_close", {})

func _item() -> Dictionary:
	return sides[side][cursor[side]]

func _paint(group: int, index: int) -> void:
	var tile: Button = cells[group][index]
	var item: Dictionary = sides[group][index]
	var selected: bool = group == side and cursor[side] == index
	ui._fill_slot(tile, item, index if group == 0 else 24 + index, selected, false)
	if item.count <= 0: tile.tooltip_text = "空格"

func update(book: Dictionary) -> void:
	data = book
	sides = [book.basket, book.bin]
	for group: int in 2:
		var used := 0
		for i: int in sides[group].size():
			if sides[group][i].count > 0: used += 1
			_paint(group, i)
		var total: int = sides[group].size()
		var title := "竹筐" if group == 0 else "出货箱"
		headings[group].text = "%s    %d / %d 格%s" % [title, used, total, "  ·  已满" if used == total else ""]
		headings[group].add_theme_color_override("font_color", RUST if used == total else TEAL)
	estimate.text = "次日预计到账  %d 金" % int(book.estimate)
	receipt.text = "结账前可取回"
	quantity = 1
	# Disarm until a deliberate new selection or quantity change after a move.
	armed = not book.has("from_bin")
	if not armed:
		receipt.text = "%s %s × %d" % ["取回" if book.from_bin else "装入", book.name, book.count]
		receipt.tooltip_text = receipt.text
		receipt.mouse_filter = Control.MOUSE_FILTER_PASS
	_refresh()

func select_cell(group: int, index: int) -> void:
	var old_side := side
	var old_index: int = cursor[side]
	side = group
	cursor[side] = index
	quantity = 1
	armed = true
	_paint(old_side, old_index)
	_paint(side, index)
	_refresh()

func _refresh() -> void:
	var item := _item()
	var count := int(item.count)
	var limit := int(item.get("limit", 0))
	var can_move := count > 0 and limit > 0
	quantity = clampi(quantity, 1, maxi(limit, 1))
	detail.add_theme_color_override("font_color", INK if can_move else RUST)
	if count <= 0:
		detail.text = "选一件竹筐里的东西装箱。" if side == 0 else "箱里这一格还空着。"
	elif not can_move:
		detail.text = "%s  ·  %s" % [item.name, item.get("reason", "暂时不能移动。")]
	else:
		var when := CatchLabel.date(item)
		var grade := str(item.quality_name) if when.is_empty() else str(item.quality_name) + " · " + when
		detail.text = "%s × %d  ·  %s  ·  每件 %d 金" % [item.name, count, grade, item.value]
	detail.tooltip_text = detail.text
	detail.mouse_filter = Control.MOUSE_FILTER_PASS
	change.text = ""
	if can_move:
		var delta := quantity * int(item.value)
		change.text = "预计%s %d 金" % ["增加" if side == 0 else "减少", delta]
		change.add_theme_color_override("font_color", TEAL if side == 0 else RUST)
	amount.text = str(quantity) if can_move else "—"
	less.disabled = not can_move or quantity <= 1
	more.disabled = not can_move or quantity >= limit
	all.text = "最多" if limit > 0 and limit < count else "全部"
	all.disabled = not can_move or (quantity == limit and armed)
	submit.disabled = not can_move or not armed
	submit.text = "装进箱里" if side == 0 else "取回竹筐"
	if not armed: submit.text = "重新选一格"
	var tile: Button = cells[side][cursor[side]]
	tile.grab_focus()

func adjust(delta: int) -> void:
	if int(_item().get("limit", 0)) == 0: return
	quantity += delta
	armed = true
	_refresh()

func take_all() -> void:
	quantity = int(_item().get("limit", 0))
	armed = true
	_refresh()

func move_goods() -> void:
	if submit.disabled or not armed: return
	armed = false
	submit.disabled = true
	ui.command.emit("transfer_shipping", {"token": data.token, "from_bin": side == 1, "slot": cursor[side], "quantity": quantity})

func handle_key(code: int) -> void:
	var n: int = sides[side].size()
	var columns: int = COLUMNS[side]
	var index: int = cursor[side]
	match code:
		KEY_B, KEY_ESCAPE: close()
		KEY_TAB: select_cell(1 - side, cursor[1 - side])
		KEY_LEFT, KEY_A: select_cell(side, posmod(index - 1, n))
		KEY_RIGHT, KEY_D: select_cell(side, (index + 1) % n)
		KEY_UP, KEY_W: select_cell(side, posmod(index - columns, n))
		KEY_DOWN, KEY_S: select_cell(side, (index + columns) % n)
		KEY_HOME: adjust(1 - quantity)
		KEY_END: take_all()
		KEY_MINUS, KEY_KP_SUBTRACT: adjust(-1)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: adjust(1)
		KEY_ENTER, KEY_KP_ENTER: move_goods()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9: select_cell(0, code - KEY_1)
