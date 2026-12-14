extends RefCounted
## A reading of the existing world, never a second clock or a second save.
## The journal keys below are stable content keys, not positions in the book.
const WEATHER_NAMES: Array[String] = ["晴", "阴", "雨", "大风", "台风"]
const CHEN := 0
const NPC := 1
const ROCK := 3
const PAGE_ROCK := "journal:4"
const PAGE_CHEN := "journal:6"
const PAGE_FORAGE := "journal:2"

static func phase(s: Dictionary) -> String:
	var current := str(s.get("tide_phase", ""))
	return current if not current.is_empty() else str(s.get("tide_name", ""))

static func weather_label(s: Dictionary) -> String:
	# The live bridge sends names. Map previews can use Weather enum values.
	var weather: Variant = s.get("weather")
	if weather is String: return weather
	if (weather is int or weather is float) and weather >= 0 and weather < WEATHER_NAMES.size():
		return WEATHER_NAMES[int(weather)]
	return "晴"

static func _flag(v: Variant) -> bool:
	return v is bool and v

static func _rows(v: Variant) -> Array:
	return v if v is Array else []

static func surge(s: Dictionary) -> bool:
	return _flag(s.get("tide_typhoon_surge")) or weather_label(s) == "台风"

static func rising(s: Dictionary) -> bool:
	return phase(s) == "正在涨潮"

static func early_rise(s: Dictionary) -> bool:
	# The phase turns before the beach closes. Only an explicit current
	# Core signal can permit a near-shore trip on a returning tide.
	return rising(s) and _flag(s.get("flats_walkable")) and not surge(s) and _flag(s.get("tide_early_rise"))

static func ready(s: Dictionary) -> bool:
	return _flag(s.get("flats_walkable")) and not surge(s) and (not rising(s) or early_rise(s))

static func hint(s: Dictionary) -> String:
	if surge(s): return "风浪太大，留在岸上吧。"
	if early_rise(s): return "水刚回头，找靠岸的礁石，记得放回去。"
	if rising(s): return "潮水正往回走，别往深处去。" if _flag(s.get("flats_walkable")) else "潮水漫上来了。"
	return str(s.get("tide_hint", ""))

static func _minute(v: Variant) -> int:
	if (v is float or v is int) and is_finite(float(v)) and v >= 0 and v < 1440:
		return int(v)
	return -1

static func elapsed(entry: Dictionary, s: Dictionary) -> bool:
	var mark := _minute(entry.get("minute"))
	return _minute(entry.get("day_offset", 0)) == 0 and mark >= 0 and mark < _minute(s.get("minute"))

static func next_minute(s: Dictionary) -> int:
	# The three daily marks are not the next local minimum. In the afternoon
	# the next ebb can be after midnight, well before tomorrow's daily mark.
	var at := _minute(s.get("next_low_tide_minute"))
	var now := _minute(s.get("minute"))
	if at < 0 or now < 0: return -1
	# Both Core scans sample every two minutes from different origins.
	# Use the daily mark for the same trough, without replacing a later one.
	var offset := 1 if at < now else 0
	for row: Variant in _rows(s.get("tide_forecast")):
		if not row is Dictionary or _minute(row.get("day_offset")) != offset: continue
		var mark := _minute(row.get("minute"))
		if mark >= 0 and absi(mark - at) <= 2 and (offset == 1 or mark >= now):
			return mark
	return at

static func next_low(s: Dictionary) -> String:
	var at := next_minute(s)
	if at < 0: return ""
	return ("明日 " if at < _minute(s.get("minute")) else "") + "%02d:%02d" % [at / 60, at % 60]

static func _visited(book: Dictionary, key: String) -> bool:
	for page: Variant in _rows(book.get("pages")):
		if page is Dictionary and str(page.get("content_key", "")) == key:
			return _flag(page.get("unlocked"))
	return false

static func _place(s: Dictionary, key: String) -> Dictionary:
	for item: Variant in _rows(s.get("places")):
		if item is Dictionary and str(item.get("key", "")) == key and item.get("pos") is Vector2:
			return {"label": str(item.get("name", "")), "pos": item.pos}
	return {}

static func _approach(bridge: Object, player: Vector2, pos: Vector2, kind: int, index: int) -> Vector2:
	# Leave room to see the character and object side by side. Confirm the
	# actual last waypoint with Core, since path_to can return a fallback.
	var dx := 9.0 if kind == ROCK else 12.0
	if player.x < pos.x: dx = -dx
	for offset: Vector2 in [Vector2(dx, 0), Vector2(-dx, 0), Vector2(0, -dx), Vector2.ZERO]:
		var goal := pos + offset
		if not bridge.can_walk(goal): continue
		var route: Array = bridge.path_to(goal)
		if route.is_empty(): continue
		var prompt: Dictionary = bridge.query_at(route.back())
		if prompt.get("kind") == kind and prompt.get("index") == index: return goal
	return Vector2.INF

static func rock_exposed(s: Dictionary, pos: Vector2) -> bool:
	# A walkable point within reach can still be next to a submerged stone.
	# Read the same local shoreline and half-unit art grid as WorldView.
	if not pos.is_finite(): return false
	var foot := pos.snappedf(0.5)
	var water := _rows(s.get("waterline_samples"))
	if water.size() < 2:
		var level: Variant = s.get("waterline")
		return (level is float or level is int) and is_finite(level) and foot.y >= level
	var x := clampf(foot.x, 0.0, water.size() - 1.0)
	var left := mini(int(x), water.size() - 2)
	var a: Variant = water[left]
	var b: Variant = water[left + 1]
	if not (a is float or a is int) or not (b is float or b is int): return false
	return foot.y >= lerpf(a, b, x - left)

static func basket_full(s: Dictionary) -> bool:
	var basket := _rows(s.get("inventory"))
	if basket.is_empty(): return false
	for slot: Variant in basket:
		if not slot is Dictionary or int(slot.get("count", 0)) <= 0: return false
	return true

static func returned(s: Dictionary) -> int:
	var count := 0
	for r: Variant in _rows(s.get("rocks")):
		if r is Dictionary and _flag(r.get("looted")) and _flag(r.get("replaced")) and not _flag(r.get("flipped")):
			count += 1
	return count

static func _rock(s: Dictionary, flipped: bool, bridge: Object) -> Dictionary:
	# Never peek at the hidden item. Prefer nearby, still reachable stones.
	var nearest := INF
	var result: Dictionary = {}
	var player: Vector2 = s.get("player", Vector2.ZERO)
	var rocks: Array = _rows(s.get("rocks"))
	for i: int in range(rocks.size()):
		var r: Variant = rocks[i]
		if not r is Dictionary or not r.get("pos") is Vector2: continue
		if _flag(r.get("flipped")) != flipped or (not flipped and _flag(r.get("looted"))): continue
		var pos: Vector2 = r.pos
		var dist := player.distance_squared_to(pos)
		if dist >= nearest or not rock_exposed(s, pos): continue
		# When time is short, only finish putting back a stone in reach.
		if rising(s) and not early_rise(s):
			var here: Dictionary = s.get("prompt", {})
			if here.get("kind") != ROCK or here.get("index") != i: continue
			return {"label": "翻开的礁石", "pos": player}
		var goal := _approach(bridge, player, pos, ROCK, i)
		if not goal.is_finite(): continue
		nearest = dist
		result = {"label": "翻开的礁石" if flipped else "北滩礁石", "pos": goal}
	return result

static func _chen(s: Dictionary, bridge: Object) -> Dictionary:
	for n: Variant in _rows(s.get("npcs")):
		if not n is Dictionary or not n.get("id") is int or n.id != CHEN: continue
		if not n.get("index") is int or not n.get("pos") is Vector2: continue
		var goal := _approach(bridge, s.player, n.pos, NPC, n.index)
		# The approach is valid only while the letter is open. Let the
		# chart follow Chen's actual footpoint once the clock resumes.
		if goal.is_finite(): return {"label": "老陈", "pos": goal, "resident": CHEN}
	return {}

static func _note(title: String, lines: String, action: String, target: Dictionary = {}, page: String = "letter:intro") -> Dictionary:
	return {"title": title, "lines": lines, "action": action, "target": target, "page": page}

static func read(s: Dictionary, book: Dictionary, bridge: Object) -> Dictionary:
	var met := _visited(book, PAGE_CHEN)
	var rock := _visited(book, PAGE_ROCK)
	var taught := _flag(s.get("tide_forecast_unlocked"))
	var scene := str(s.get("scene_key", ""))
	var outside := scene == "overworld" and not _flag(s.get("in_boat"))
	var home := _place(s, "home") if outside else {}
	var page := PAGE_ROCK if rock else (PAGE_CHEN if met else "letter:intro")
	if surge(s):
		return _note("窗闩上的红绳", "绳头打在窗上，啪嗒，啪嗒。今天可别解开。\n等这阵风过去，再看看海送来了什么。", "回外婆小屋", home, page)
	if _flag(s.get("in_boat")):
		return _note("船舷上的盐花", "你小时候爱用手指蘸一点，尝尝海有多咸。\n回到船坞靠岸，再翻开这张笺吧。", "", {}, page)
	if not outside:
		if scene == "home" and not _flag(s.get("flats_walkable")):
			return _note("枕边的一枚螺", "螺口朝着窗，听上去像有人在摇橹。\n到床边按 E，再按 2，歇到下次退潮。", "", {}, page)
		return _note("折一道角", "我把这一页折了个角，你出门就能找到它。\n回到潮间村的街上，按 T 再看看去哪里。", "", {}, page)
	var open := _flag(s.get("flats_walkable"))
	if open:
		var loose := _rock(s, true, bridge)
		if not loose.is_empty():
			return _note("石头也认家", "底下那圈湿印子，刚好是它的大小。\n回到翻开的礁石边，再按一次 E，轻轻放回去。", "去放回礁石", loose, page)
	var minute := _minute(s.get("minute"))
	if minute >= 1320 or (minute >= 0 and minute < 300) or float(s.get("stamina", 100)) < 8.0:
		return _note("给你留了灯", "门没闩，灶边还有一把干柴。\n回小屋歇一晚。下一回潮，石头底下又有新客。", "回外婆小屋", home, page)
	if rising(s) and open and not early_rise(s):
		return _note("水往脚边来了", "看，刚才还分开的两汪水，已经连成一片。\n顺着来时的脚印往岸上走，别往深处去。", "回外婆小屋", home, page)
	if open:
		var put_back := returned(s)
		if put_back > 0 and put_back == _rows(s.get("rocks")).size():
			return _note("一滩小脚印", "石头都回了家。你瞧，沙上又多了几行横着走的小脚印。\n回去吧，鞋上那点沙，留着给我看看。", "回外婆小屋", home, page)
		# A full basket might still stack a catch. Do not look under the
		# stone to find out. Offer a way to make room without spoiling it.
		if basket_full(s):
			var box := _place(s, "shipping")
			if not box.is_empty():
				return _note("竹筐装得满满的", "再来一种新鲜的，就没地方搁了。\n到出货箱边按 B 理货，空出一格再来吧。", "去出货箱理货", box, page)
		var stone := _rock(s, false, bridge)
		if not stone.is_empty():
			if early_rise(s):
				return _note("听见水回头了", "一圈细细的白沫，正往岸边挪。\n挑块近处的礁石，按 E 翻开，再按 E 放回。", "去近处的礁石", stone, page)
			if rock and put_back > 0:
				return _note("门又合上了", "瞧，石头底下冒出一串小泡。小蟹该回家了。\n翻翻手账里的《石头》，或沿着水线再找一块。", "去下一块礁石", stone, PAGE_ROCK)
			if rock:
				return _note("两行小脚印", "礁边那两行细点点，是小蟹横着走出来的。\n换块石头看看。按 E 翻开，再按 E 放回。", "去下一块礁石", stone, PAGE_ROCK)
			return _note("头一回赶海", "鞋搁到高处，裤脚再挽两圈。\n到礁石边按 E 翻开。看过了，再按 E 放回去。", "去北滩翻礁石", stone, PAGE_FORAGE if _visited(book, PAGE_FORAGE) else page)
		if early_rise(s):
			return _note("潮沟合上了", "脚边的水又深了一点，别追着远处的石头跑。\n把小桶提起来，沿着干沙回家吧。", "回外婆小屋", home, page)
		if put_back > 0:
			return _note("再等一朵浪", "眼前这几块都看过了。还有几块藏在水下。\n往岸上走两步，等水再退些，按 T 看看。", "", {}, page)
	var chen := _chen(s, bridge)
	if not met and not chen.is_empty():
		return _note("认一认老陈", "堤上那件褪成灰白的蓝布衫，你还认得吗？\n去找老陈，走近按 E，替我问问他的膝盖。", "去找老陈", chen)
	if met and not rock and not open and not taught:
		return _note("等水退的工夫", "老陈说潮水还早？从前你一等就睡着了。\n回小屋，到床边按 E，选 2。醒来再按 T 找礁石。", "回小屋等潮", home, PAGE_CHEN)
	if met and not taught and not chen.is_empty():
		return _note("酒瓶上的刻度", "他在米酒瓶上划了三道线，说那是海的脾气。\n常去聊聊，或送老陈一瓶米酒，听他讲讲大潮。", "去找老陈", chen, PAGE_CHEN)
	if taught:
		return _note("老陈的批注", "他在大潮那天画了颗星，又添了一行小字。\n“低潮是水退得最远的时辰。赶海要看脚下。”", "回外婆小屋", home, page)
	return _note("堤坝上的空位", "老陈没在这儿。风把草帽印子吹平了。\n回家看看床边的螺，或等下次退潮再来。", "回外婆小屋", home, page)
