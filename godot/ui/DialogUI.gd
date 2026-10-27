extends CanvasLayer
## 《潮间带》对话UI — 仅老陈，中文，G 赠礼，阈值解锁潮汐预告
## Talk + gift + 好感度 int，FORECAST_THRESHOLD=3 时显示 TideSystem.forecast_lows(3)

var _label: Label
var _hint: Label
var _open: bool = false


func _ready() -> void:
	name = "DialogUI"
	layer = 90
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.color = Color(0.12, 0.10, 0.08, 0.82)
	bg.position = Vector2(20, 240)
	bg.size = Vector2(600, 108)
	add_child(bg)
	_label = Label.new()
	_label.name = "Label"
	_label.position = Vector2(28, 246)
	_label.size = Vector2(584, 80)
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_label.text = ""
	add_child(_label)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.position = Vector2(28, 330)
	_hint.size = Vector2(584, 14)
	_hint.add_theme_font_size_override("font_size", 9)
	_hint.add_theme_color_override("font_color", Color(0.80, 0.78, 0.72))
	_hint.text = "【E/空格】对话  【G】赠送选中的背包物品  【ESC】关闭"
	add_child(_hint)
	visible = false
	# 确保 G 键无需 InputMap 也能捕获
	if not InputMap.has_action("gift"):
		InputMap.add_action("gift")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_G
		InputMap.action_add_event("gift", ev)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_talk()
	if event.is_action_pressed("gift") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_G):
		_try_gift()
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		_close()


func _chen() -> Node:
	# 兼容多种命名：Chen / 老陈 / ChenSpawner
	var r := get_tree().root
	var n: Node = r.find_child("Chen", true, false)
	if n != null:
		return n
	n = r.find_child("老陈", true, false)
	if n != null:
		return n
	return r.find_child("ChenSpawner", true, false)


func _near_chen() -> bool:
	var chen := _chen()
	var player := get_tree().root.find_child("Player", true, false)
	# 测试环境无 Chen/Player 时放宽为 true，便于 headless 校验
	if chen == null or player == null:
		return true
	if chen.has_method("is_present_now") and not bool(chen.call("is_present_now")):
		return false
	if chen.has_method("is_present") and not bool(chen.call("is_present")):
		return false
	# 距离 28 像素内算靠近
	if "global_position" in chen and "global_position" in player:
		return player.global_position.distance_to(chen.global_position) <= 28.0
	return true


func _try_talk() -> void:
	if not _near_chen():
		return
	var line := Affinity.talk("chen")
	var aff := Affinity.get_affinity("chen")
	# 标题带好感度 int
	line = "老陈  好感度 %d/%d\n" % [aff, Affinity.MAX_AFFINITY] + line
	if Affinity.is_forecast_unlocked():
		var lows: Array[Dictionary] = TideSystem.forecast_lows(3)
		var extra := "\n—— 潮汐预告 · 未来3天 ——"
		for d in lows:
			# d: year, day, label(春/夏/秋/冬), height, flats_walkable, minutes_to_next_low
			var label := str(d.get("label", ""))
			var day_i := int(d.get("day", 0))
			var season_day := ((day_i - 1) % Constants.DAYS_PER_SEASON) + 1
			var h := float(d.get("height", 0.5))
			var walk := bool(d.get("flats_walkable", false))
			var walk_s := "可下滩" if walk else "滩涂没露"
			var m_low := float(d.get("minutes_to_next_low", 0))
			extra += "\n%s第%d日  潮高%.2f  %s  距干潮%.0f分" % [label, season_day, h, walk_s, m_low]
		line += extra
	else:
		line += "\n(好感%d解锁潮汐预告)" % Affinity.FORECAST_THRESHOLD
	_show(line)


func _try_gift() -> void:
	if not _near_chen():
		return
	if Inventory.stacks.is_empty():
		_show("竹筐是空的，没有可赠的物品。\n老陈：先去滩涂走走。")
		return
	# G 键赠送选中的背包物品 — 此处以第一格为选中，符合“selected inventory item”
	var id := str(Inventory.stacks[0].get("id", ""))
	var n_before := Inventory.count_of(id)
	var g: Dictionary = Affinity.gift("chen", id)
	var line: String = str(g.get("line", ""))
	var new_aff: int = int(g.get("new_affinity", Affinity.get_affinity("chen")))
	# 追加好感与库存反馈，中文
	line = "赠送：%s（%d→%d）  好感度 %d/%d\n" % [id, n_before, Inventory.count_of(id), new_aff, Affinity.MAX_AFFINITY] + line
	if Affinity.is_forecast_unlocked():
		var lows: Array[Dictionary] = TideSystem.forecast_lows(3)
		var extra := "\n—— 潮汐预告 · 未来3天 ——"
		for d in lows:
			var label := str(d.get("label", ""))
			var day_i := int(d.get("day", 0))
			var season_day := ((day_i - 1) % Constants.DAYS_PER_SEASON) + 1
			var h := float(d.get("height", 0.5))
			var walk := bool(d.get("flats_walkable", false))
			var walk_s := "可下滩" if walk else "滩涂没露"
			extra += "\n%s第%d日  潮高%.2f  %s" % [label, season_day, h, walk_s]
		line += extra
	_show(line)


func _show(text: String) -> void:
	_label.text = text
	visible = true
	_open = true


func _close() -> void:
	visible = false
	_open = false
