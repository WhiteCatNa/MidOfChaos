extends RefCounted
## A work order uses prices and inventory from the bridge. Only a deliberate
## choice can start construction. The drawing itself never debits inventory.
const INK := Color("422b27")
const TEAL := Color("194f56")
const RUST := Color("893925")

static func _line(ui: CanvasLayer, frame: Control, words: String, x: int, y: int, width: int, tint: Color) -> Label:
	var label: Label = ui._label(words, 24, tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui._place(label, frame, Vector2(x, y), Vector2(width, 36))
	return label

static func _balance(have: int, need: int, unit: String) -> String:
	if have == need: return "正好够用"
	return "还差 %d %s" % [need - have, unit] if have < need else "余下 %d %s" % [have - need, unit]

static func layout(ui: CanvasLayer, slip: Dictionary, art: Texture2D) -> Array[Button]:
	var action := str(slip.action)
	var money := int(slip.money)
	var wood := int(slip.wood)
	var price := int(slip.build_price)
	var timber := int(slip.build_wood)
	var unit := int(slip.unit_price)
	var token := int(slip.token)
	var title := "暖棚图纸"
	if action == "wood": title = "选木材"
	elif action == "clock": title = "金钟图纸"
	elif action == "built": title = "暖棚已落成"
	var cancel := func() -> void: ui.command.emit("workshop_close", {})
	var frame: Control = ui._modal_frame(title, "左右键或 Tab 选择     Enter 确定     Esc 离开", Vector2(236, 124), Vector2(808, 472), cancel)
	frame.name = "WorkshopSlip"
	var sheet := Panel.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel", ui._island.frame("book"))
	ui._place(sheet, frame, Vector2(20, 105), Vector2(744, 183))
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture = art
	ui._place(picture, sheet, Vector2(18, 17), Vector2(192, 148))
	var controls: Array[Button] = []
	var back: Button = ui._button("返回", cancel)
	controls.append(back)
	var submit := func(amount: int) -> void: ui.command.emit("workshop_order", {"quantity": amount, "token": token})
	var note := ""
	if action == "wood":
		_line(ui, sheet, "木材    每根 %d 金" % unit, 230, 18, 498, TEAL)
		_line(ui, sheet, "随身有 %d 根木材" % wood, 230, 75, 498, INK)
		_line(ui, sheet, "零钱    %d 金" % money, 230, 121, 498, INK)
		note = "木材会放进竹筐。"
		if not slip.has_greenhouse:
			note = "盖暖棚的木材已经够了。" if wood >= timber else "再攒 %d 根木材，就够盖暖棚了。" % (timber - wood)
		if money < unit: note = "买一根还差 %d 金，改天再来吧。" % (unit - money)
		ui._place(back, frame, Vector2(20, 369), Vector2(168, 62))
		for i: int in 2:
			var amount := 1 if i == 0 else 10
			var buy: Button = ui._button("%d 根  ·  %d 金" % [amount, unit*amount], submit.bind(amount), true)
			buy.disabled = money < unit*amount
			ui._place(buy, frame, Vector2(202 + 287*i, 369), Vector2(275, 62))
			controls.append(buy)
	else:
		var ready := true
		if action == "greenhouse":
			ready = money >= price and wood >= timber
			_line(ui, sheet, "菜畦西边  ·  四季都能种", 230, 15, 504, TEAL)
			_line(ui, sheet, "零钱   %d / %d 金" % [money, price], 230, 72, 292, INK)
			_line(ui, sheet, "木材   %d / %d 根" % [wood, timber], 230, 119, 292, INK)
			_line(ui, sheet, _balance(money, price, "金"), 517, 72, 214, TEAL if money >= price else RUST)
			_line(ui, sheet, _balance(wood, timber, "根"), 517, 119, 214, TEAL if wood >= timber else RUST)
			note = "动工会用掉 %d 金和 %d 根木材。" % [price, timber]
			if wood < timber: note = "右边的木料架有木材，每根 %d 金。" % unit
			elif money < price: note = "木材备齐了。把收获放进出货箱，次日自动结账。"
		elif action == "clock":
			_line(ui, sheet, "标本屋的礼物", 230, 18, 496, TEAL)
			_line(ui, sheet, "金钟立起来，乌鸦就不来了。", 230, 75, 496, INK)
			_line(ui, sheet, "材料    金钟套件 × 1", 230, 121, 496, INK)
			note = "安装会用掉一个套件，无需另付工钱。"
		else:
			_line(ui, sheet, "图纸收起来了，玻璃擦亮了。", 230, 18, 496, TEAL)
			_line(ui, sheet, "就在村子西南，菜畦的西边。", 230, 75, 496, INK)
			_line(ui, sheet, "带上种子试试吧。", 230, 121, 496, INK)
			note = "出门后按 M，点暖棚就能走到门前。"
		if action == "built":
			ui._place(back, frame, Vector2(20, 369), Vector2(744, 62))
		else:
			var commission: Button = ui._button("安装金钟" if action == "clock" else "动工盖暖棚" if ready else "还差一些木材" if wood < timber else "零钱还不够", submit.bind(1), true)
			commission.disabled = not ready
			ui._place(back, frame, Vector2(20, 369), Vector2(326, 62))
			ui._place(commission, frame, Vector2(360, 369), Vector2(404, 62))
			controls.append(commission)
	_line(ui, frame, note, 24, 307, 742, INK)
	back.grab_focus()
	return controls
