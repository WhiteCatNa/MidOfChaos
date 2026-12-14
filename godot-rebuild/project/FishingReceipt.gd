extends RefCounted
## Build the picture and its printed receipt from the same successful
## transaction. In particular never show rejected or speculative awards.
const Plate := preload("res://FishingPlate.gd")
const INK := Color("422b27")
const TEAL := Color("164c51")
const RUST := Color("853427")

static func _picture(ui: CanvasLayer, parent: Control, image: Texture2D, x: int, y: int, width: int, name: String) -> void:
	if image == null: return
	var stamp := TextureRect.new()
	stamp.texture = image
	stamp.name = name
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ui._place(stamp, parent, Vector2(x,y), Vector2(width,width))

static func _awards(result: Dictionary) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	if result.get("ok") != true or result.get("code") != "caught" or not result.get("awards") is Array: return items
	for entry: Variant in result.awards:
		if not entry is Dictionary or not entry.get("name") is String or not entry.get("count") is int: continue
		if entry.count <= 0 or entry.name.is_empty(): continue
		items.append(entry)
	return items

static func _copy(result: Dictionary, fish: Dictionary, items: Array[Dictionary]) -> String:
	var lines := PackedStringArray()
	if items.is_empty() and result.get("message") is String: lines.append(result.message)
	for item: Dictionary in items:
		var desc := str(item.name)
		if item.get("quality_name") is String and not item.quality_name.is_empty():
			desc += "（" + str(item.quality_name) + "）"
		lines.append("%s × %d" % [desc, item.count])
	var empty_line: bool = fish.get("bait_name") == "无饵" and fish.get("prepared_bait_name") == "无饵" and result.get("bait_cost") == 0
	if empty_line:
		lines.append("本竿没有用饵。")
	else:
		if result.get("bait_cost") is int and result.bait_cost >= 0: lines.append("鱼饵消耗：%d" % result.bait_cost)
		if fish.get("bait_effect_text") is String and fish.get("bait_name") is String and fish.get("bait_count") is int and fish.bait_count >= 0:
			lines.append("本竿鱼饵：%s（该格剩余 %d）" % [fish.bait_name, fish.bait_count])
		if fish.get("prepared_bait_name") is String and fish.get("prepared_bait_count") is int and fish.prepared_bait_count >= 0:
			lines.append("下一竿预选：%s（该格 %d）" % [fish.prepared_bait_name, fish.prepared_bait_count])
	if not items.is_empty() and result.get("hook_used") is String and not result.hook_used.is_empty():
		var text := str(result.hook_used)
		if result.get("hook_broke") == true:
			text += "损坏 1 只"
			if result.get("hook_remaining") is int: text += "，还剩 %d 只" % result.hook_remaining
		else:
			text += "完好，可以再用。"
		lines.append(text)
	if result.get("xp_delta") is int and result.xp_delta > 0:
		lines.append("钓鱼经验：+%d" % result.xp_delta)
	return "\n".join(lines)

static func _slot(inventory: Array, item: Dictionary) -> int:
	for i: int in inventory.size():
		var row: Dictionary = inventory[i]
		if row.get("id") != item.get("item_id") or int(row.get("count",0)) <= 0: continue
		if row.get("day") == item.get("day") and row.get("quality") == item.get("quality"): return i
	return -1

static func _inspect(ui: CanvasLayer, item: Dictionary) -> void:
	if ui.modal_kind() != "fishing_result": return
	var index := _slot(ui._state.get("inventory",[]), item)
	ui.open_bag()
	if index >= 0: ui._select_bag(index)

static func show(ui: CanvasLayer, result: Dictionary, fish: Dictionary, can_ship: bool) -> void:
	var items := _awards(result)
	var landed := not items.is_empty()
	var grade := int(items[0].quality) if landed and items[0].get("quality") is int else 0
	var heading := "收竿"
	var hint := "Tab 切换     Enter 确定     ↑↓ 翻看详情     E 或 Esc 返回"
	var basket: Array = result.get("catch_inventory", [])
	var index := _slot(basket,items[0]) if landed else -1
	var advice := "再按 E 可以重新抛竿。"
	if landed:
		heading = "传说入筐" if result.get("legend_changed") == true else "起网了"
		advice = "额外收获也装进竹筐了。" if items.size() > 1 else "渔获已装进竹筐。"
		if index >= 0 and basket[index].get("value") is int:
			advice = "%s   ·   每条估值 %d 金" % [items[0].name, basket[index].value]
			if basket[index].get("fresh") == true: advice += "   ·   新鲜"
	elif result.get("code") == "inventory_full":
		heading = "竹筐装不下"
		advice = "腾出 3 格，下一网就能全带回来。"
	elif result.get("code") == "escaped":
		heading = "鱼跑了"
		advice = "下次等到出现「可起网」再按 E。"
	elif result.get("code") == "conditions_changed":
		if result.get("window_closed") == true:
			heading = "鱼群游远了"
			advice = "下次看好剩余时间，到 55% 就能按 E 起网。"
		else:
			advice = "先看看潮水和脚下的路，再挑个钓点。"
	var frame: Control = ui._modal_frame(heading, hint, Vector2(207, 101), Vector2(866, 518))
	var sheet := Panel.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel",ui._island.frame("book",0,0))
	ui._place(sheet, frame, Vector2(20, 106), Vector2(802, 253))
	_picture(ui,sheet,Plate.new().medallion(grade,landed),14,17,220,"CatchMedallion")
	if landed:
		_picture(ui,sheet,ui._icon(ui._as_int(items[0].get("icon"),-1)),52,48,144,"LandedFish")
		for i: int in range(1,mini(3,items.size())):
			var slot := Panel.new()
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_theme_stylebox_override("panel", ui._island.frame("tile", 0, 0))
			ui._place(slot,sheet,Vector2(175 if i==1 else 16,178),Vector2(58,58))
			_picture(ui,slot,ui._icon(ui._as_int(items[i].get("icon"),-1)),5,5,48,"Extra")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	ui._place(scroll, frame, Vector2(272,119), Vector2(529,226))
	var copy: Label = ui._label(_copy(result,fish,items), 24, INK)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.custom_minimum_size.y = 224
	copy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scroll.add_child(copy)
	ui._fish_result_scroll = scroll
	ui._fish_result_text = copy
	var note: Label = ui._label(advice, 24, TEAL if landed else RUST)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui._place(note,frame,Vector2(20,368),Vector2(802,40))
	var back: Button = ui._button("返回", ui.close_modal, true)
	var buttons: Array[Button] = [back]
	if index >= 0:
		var inspect: Button = ui._button("查看收获", _inspect.bind(ui,items[0]))
		inspect.name = "InspectCatch"
		buttons.append(inspect)
	if can_ship:
		var depart: Button = ui._button("B 去出货箱", func() -> void: ui.command.emit("cast_bin", {}))
		ui._fish_bin_button = depart
		buttons.append(depart)
	var spacing := floori(816.0 / buttons.size())
	ui._fish_controls.append(scroll)
	for i: int in buttons.size():
		ui._place(buttons[i],frame,Vector2(20+spacing*i,421),Vector2(spacing-14,58))
		ui._fish_controls.append(buttons[i])
	back.grab_focus()
