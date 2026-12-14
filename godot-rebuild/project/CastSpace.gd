extends RefCounted
## Read-only preview of the actual basket. No catch or loot information is
## queried. Explicit consent is only valid for this one snapshot.
const CatchLabel := preload("res://CatchLabel.gd")
const INK := Color("422b27")
const TEAL := Color("164c51")
const RUST := Color("8b3625")

static func _line(ui: CanvasLayer, frame: Control, text: String, y: int, tint: Color) -> void:
	var words: Label = ui._label(text, 24, tint)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui._place(words, frame, Vector2(24, y), Vector2(816, 38))

static func _cell(ui: CanvasLayer, frame: Control, row: Dictionary, index: int) -> void:
	var cell := Panel.new()
	var empty: bool = int(row.get("count", 0)) <= 0
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_theme_stylebox_override("panel", ui._box(Color("cde5cc"), TEAL, 2) if empty else ui._island.frame("tile", 0, 0))
	ui._place(cell, frame, Vector2(26 + 68 * (index % 12), 111 + 90 * floori(index / 12.0)), Vector2(60, 84))
	if empty:
		for length: Vector2 in [Vector2(4, 22), Vector2(22, 4)]:
			var mark := ColorRect.new()
			mark.color = TEAL
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ui._place(mark, cell, (Vector2(60, 84) - length) * 0.5, length)
		return
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture = ui._icon(int(row.icon))
	image.mouse_filter = Control.MOUSE_FILTER_PASS
	image.tooltip_text = ui._format_slot_tooltip(row, true)
	var stamp := CatchLabel.make(ui,cell,1,1,58)
	CatchLabel.fill(stamp,row)
	ui._place(image, cell, Vector2(6,22 if stamp.visible else 9), Vector2(48,39 if stamp.visible else 48))
	var tier := int(row.get("quality", 0))
	if tier > 0:
		var badge: Label = ui._label("",12)
		ui._body_copy(badge)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_stylebox_override("normal", ui._quality_pill_style(tier))
		CatchLabel.grade(badge,tier)
		ui._place(badge,cell,Vector2(4,57),Vector2(23,23))
	if row.count > 1:
		var count: Label = ui._label(str(row.count) if row.count < 1000 else "999+",12)
		ui._body_copy(count)
		if row.count > 99: count.add_theme_font_size_override("font_size", 13)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ui._place(count,cell,Vector2(26,57),Vector2(29,23))

static func layout(ui: CanvasLayer, offer: Dictionary, inventory: Array) -> Array[Button]:
	var token := int(offer.token)
	var title := "竹筐装满了" if offer.space == 0 else "竹筐只剩 %d 格" % offer.space
	var cancel := func() -> void: ui.command.emit("cast_space_close", {})
	var frame: Control = ui._modal_frame(title, "方向键或 Tab 选择     Enter 确定     Esc 返回", Vector2(196, 94), Vector2(888, 532), cancel)
	frame.name = "CastSpace"
	for i: int in mini(inventory.size(), 24):
		_cell(ui, frame, inventory[i], i)
	_line(ui, frame, "同一种渔获，捕获日和品质都相同才叠放。", 296, TEAL)
	_line(ui, frame, "一竿最多要 3 格。装不下时，整网收获都会放回水里。", 337, RUST)
	var cost := String.num(float(offer.cost), 2).trim_suffix(".0")
	var extra := "这份鱼饵用完能多腾 1 格。" if offer.frees_bait_slot else "现在返回不耗体力。"
	_line(ui, frame, "抛竿消耗 %s 点体力。%s" % [cost, extra], 378, INK)
	var controls: Array[Button] = []
	var back: Button = ui._button("返回", cancel)
	controls.append(back)
	var bag: Button = ui._button("查看竹筐", func() -> void: ui.command.emit("cast_bag", {}))
	controls.append(bag)
	if offer.can_visit_bin:
		var visit: Button = ui._button("B 去出货箱", func() -> void: ui.command.emit("cast_bin", {}), true)
		controls.append(visit)
	var cast: Button = ui._button("仍要抛竿", func() -> void: ui.command.emit("cast_confirm", {"token": token}))
	controls.append(cast)
	var width := floori(836.0 / controls.size())
	for i: int in controls.size():
		ui._place(controls[i], frame, Vector2(20 + width * i, 431), Vector2(width - 12, 64))
	back.grab_focus()
	return controls
