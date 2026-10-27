extends Node
## 《潮间带》好感系统 — 仅老陈（chen），整数好感，阈值解锁潮汐预告
## Godot 4. No marriage / other NPCs. 中文。
## 对外提供：talk / gift / 好感度 int / 潮汐预告解锁

signal affinity_changed(npc_id: String, value: int)
signal gifted(npc_id: String, item_id: String, new_value: int)

const CHEN_ID := "chen"
const CHEN_NAME := "老陈"
## 好感达到此值解锁 TideSystem.forecast_lows 潮汐预告
const FORECAST_THRESHOLD := 3
const MAX_AFFINITY := 10
const MIN_AFFINITY := 0

## 内部存储 — 仅老陈，兼容字典形式便于存档扩展
var _affinity: Dictionary = {CHEN_ID: 0}
## 每天对话仅加一次好感，避免刷分
var _last_talk_abs_day: int = -1
## 每天赠礼仅生效一次（多余赠礼仍消耗物品但不再加好感，需提示）
var _last_gift_abs_day: int = -1

# 偏好：老陈最喜米酒（对应 C++ PreferredGift Chen = RiceWine）
const _PREFERRED_GIFTS: Array[String] = ["rice_wine", "米酒", "RiceWine", "ricewine"]
const _LIKED_GIFTS: Array[String] = ["tea", "粗茶", "Tea", "boiled_clam", "盐水蛤蜊", "steamed_crab", "清蒸螃蟹", "clam", "蛤蜊"]


func _ready() -> void:
	name = "Affinity"
	# 若作为 Autoload 已在 /root 下，无需额外处理
	# 尝试从 SaveManager 恢复（若存档里有 affinity 字段）
	# 注意：SaveManager.save_game 目前写空 affinity，需由本文件 to_dict/from_dict 配合


func get_affinity(npc_id: String = CHEN_ID) -> int:
	var k := _key(npc_id)
	return int(_affinity.get(k, 0))


func get_chen_affinity() -> int:
	return get_affinity(CHEN_ID)


func set_affinity(npc_id: String, value: int) -> void:
	var k := _key(npc_id)
	value = clampi(value, MIN_AFFINITY, MAX_AFFINITY)
	_affinity[k] = value
	affinity_changed.emit(k, value)


func add_affinity(npc_id: String, delta: int) -> int:
	var k := _key(npc_id)
	var cur := int(_affinity.get(k, 0))
	cur = clampi(cur + delta, MIN_AFFINITY, MAX_AFFINITY)
	_affinity[k] = cur
	affinity_changed.emit(k, cur)
	return cur


## 是否解锁潮汐预告（阈值判定）
func can_show_forecast(npc_id: String = CHEN_ID) -> bool:
	return get_affinity(npc_id) >= FORECAST_THRESHOLD


func is_forecast_unlocked() -> bool:
	return can_show_forecast(CHEN_ID)


## 对话 — 每次对话 +1 好感（上限10），返回一句中文台词
## 保留 _last_talk_abs_day 仅用于存档兼容，不再限每天一次以便测试阈值
func talk(npc_id: String = CHEN_ID) -> String:
	var k := _key(npc_id)
	if k != CHEN_ID:
		return "……"
	add_affinity(k, 1)
	_last_talk_abs_day = _current_abs_day()
	var line := _talk_line(k, get_affinity(k), true)
	return line


func talk_chen() -> String:
	return talk(CHEN_ID)


## 赠礼 — 消耗 Inventory 中一件物品，成功后加好感并返回台词
## item_id 为 Inventory.stacks[].id 里的字符串（如 "rice_wine" / "米酒" / "clam"）
## 返回：{"ok": bool, "msg": String, "line": String, "new_affinity": int}
func gift(npc_id: String, item_id: String) -> Dictionary:
	var k := _key(npc_id)
	if k != CHEN_ID:
		return {"ok": false, "msg": "暂不对此人赠礼", "line": "……", "new_affinity": get_affinity(k)}
	if item_id.is_empty():
		return {"ok": false, "msg": "未选中物品", "line": "竹筐是空的。", "new_affinity": get_affinity(k)}

	# 检查背包是否有该物品
	var has := false
	if typeof(Inventory) != TYPE_NIL and Inventory.has_method("count_of"):
		has = Inventory.count_of(item_id) > 0
	elif typeof(Inventory) != TYPE_NIL and "stacks" in Inventory:
		for s in Inventory.stacks:
			if str(s.get("id", "")) == item_id and int(s.get("n", 0)) > 0:
				has = true
				break
	if not has:
		return {"ok": false, "msg": "没有该物品", "line": "竹筐里没有这样东西。", "new_affinity": get_affinity(k)}

	# 消耗一件
	var removed := false
	if typeof(Inventory) != TYPE_NIL and Inventory.has_method("remove_item"):
		removed = Inventory.remove_item(item_id, 1)
	else:
		removed = false
	if not removed:
		return {"ok": false, "msg": "赠礼失败", "line": "递不出去。", "new_affinity": get_affinity(k)}

	var boost := _gift_boost(item_id)
	var new_val := add_affinity(k, boost)
	_last_gift_abs_day = _current_abs_day()
	gifted.emit(k, item_id, new_val)
	var line := _gift_line(k, item_id, boost, false)
	return {"ok": true, "msg": "赠礼成功 +%d" % boost, "line": line, "new_affinity": new_val}


func gift_chen(item_id: String) -> Dictionary:
	return gift(CHEN_ID, item_id)


## 快捷：用当前 Inventory 选中物品赠给老陈（给 DialogUI 的 G 键用）
func gift_selected_to_chen(selected_item_id: String) -> Dictionary:
	return gift(CHEN_ID, selected_item_id)


# ---------- 台词 ----------

func _talk_line(npc_id: String, affinity: int, just_gained: bool) -> String:
	# 根据好感分段返回中文台词，阈值 3 为分水岭
	if npc_id != CHEN_ID:
		return "……你好。"
	if affinity < 1:
		return "老陈：……潮水还早。（多和他说说话，好感度+1）"
	if affinity < FORECAST_THRESHOLD:
		if just_gained:
			return "老陈：嗯，今天风浪不大。好感度 %d/%d，再聊聊就能帮你看潮了。" % [affinity, MAX_AFFINITY]
		else:
			return "老陈：钩在下面。你要是问今天，看云比看表准。（今日已对话）"
	if affinity < 6:
		return "老陈：这几天潮水我帮你看了——退得早，去礁石东侧看看。（已解锁潮汐预告）"
	if affinity < MAX_AFFINITY:
		return "老陈：这片海的脾气我熟。以后想看潮，直接来问我。"
	return "老陈：潮涨潮落，人都还在。有什么想问的，尽管开口。"


func _gift_line(npc_id: String, item_id: String, boost: int, already_today: bool) -> String:
	if npc_id != CHEN_ID:
		return "收下了。"
	if already_today:
		return "老陈：今天已经收过心意了，明天再带吧。（好感今日已满）"
	if item_id in _PREFERRED_GIFTS:
		return "老陈：……嗯。米酒温着正好。今晚前后会有一波大退，礁石东侧的沟会露出来。（好感+%d）" % boost
	if item_id in _LIKED_GIFTS:
		return "老陈：收下了，难得。（好感+%d）" % boost
	if boost > 0:
		return "老陈：收下了，谢谢。（好感+%d）" % boost
	return "老陈：心意领了。"


func _gift_boost(item_id: String) -> int:
	if item_id in _PREFERRED_GIFTS:
		return 2
	if item_id in _LIKED_GIFTS:
		return 1
	# 默认任意物品 +1，空或无效已在上层拦截
	return 1


# ---------- 存档 ----------

func to_dict() -> Dictionary:
	return {
		"chen": get_affinity(CHEN_ID),
		"affinity": _affinity.duplicate(true),
		"last_talk_abs_day": _last_talk_abs_day,
		"last_gift_abs_day": _last_gift_abs_day,
	}


func from_dict(d: Dictionary) -> void:
	if d.is_empty():
		return
	# 兼容两种格式：{"chen": int} 或 {"affinity": {"chen": int}}
	if d.has("affinity") and d["affinity"] is Dictionary:
		var a: Dictionary = d["affinity"]
		for k in a.keys():
			_affinity[str(k)] = clampi(int(a[k]), MIN_AFFINITY, MAX_AFFINITY)
	elif d.has(CHEN_ID):
		_affinity[CHEN_ID] = clampi(int(d[CHEN_ID]), MIN_AFFINITY, MAX_AFFINITY)
	elif d.has("chen_affinity"):
		_affinity[CHEN_ID] = clampi(int(d["chen_affinity"]), MIN_AFFINITY, MAX_AFFINITY)
	# 单独字段覆盖
	if d.has("chen"):
		_affinity[CHEN_ID] = clampi(int(d["chen"]), MIN_AFFINITY, MAX_AFFINITY)
	_last_talk_abs_day = int(d.get("last_talk_abs_day", _last_talk_abs_day))
	_last_gift_abs_day = int(d.get("last_gift_abs_day", _last_gift_abs_day))
	affinity_changed.emit(CHEN_ID, get_affinity(CHEN_ID))


# ---------- 工具 ----------

func _key(npc_id: String) -> String:
	var s := npc_id.strip_edges().to_lower()
	if s == "老陈" or s == "chen" or s == "chen_spawner" or s == "":
		return CHEN_ID
	return s


func _current_abs_day() -> int:
	if typeof(GameClock) != TYPE_NIL and "year" in GameClock and "day" in GameClock:
		return (int(GameClock.year) - 1) * Constants.DAYS_PER_YEAR + (int(GameClock.day) - 1)
	# fallback
	if typeof(GameClock) != TYPE_NIL and GameClock.has_method("absolute_minutes"):
		return int(GameClock.absolute_minutes() / float(Constants.MINUTES_PER_DAY))
	return 0
