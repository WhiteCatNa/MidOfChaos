extends Area2D
## 渔具铺 — 极简出售点 (Godot 4)
## 在 Main 中以脚本节点加载： res://shop/TackleShop.gd
## 靠近店铺矩形 (约 160,232) 按 E/空格 触发，将 Inventory.stacks 全部按价出售，
## 所得计入本节点的 money（并镜像到 Inventory meta，便于其它系统读取）。
## 无料理，仅卖货。中文提示。

@export var shop_position: Vector2 = Vector2(160, 232)
@export var shop_radius: float = 20.0
@export var fallback_price: int = 5

var money: int = 0

var _prompt: Label = null
var _prompt_bg: ColorRect = null
var _prompt_layer: CanvasLayer = null
var _has_built: bool = false

# 复刻 src/Content.cpp kItems sellPrice，key 同时支持中文名与英文 id（小写归一）
const PRICE: Dictionary = {
	# 中文名
	"蛤蜊": 6, "花蛤": 8, "蛏子": 12, "海螺": 5, "海胆": 14,
	"海星": 3, "章鱼": 22, "石斑": 28, "螃蟹": 16, "牡蛎": 10,
	"海藻": 4, "沙虫": 7, "海鱼": 15, "稀有标本": 0,
	"蛤苗": 4, "牡蛎苗": 5,
	"盐水蛤蜊": 14, "清蒸螃蟹": 32,
	"浮木": 2, "塑料瓶": 0, "瓶子": 0, "外地贝壳": 4, "浮标": 3, "带字木板": 2,
	"鱼饵": 3,
	"青菜籽": 4, "甜瓜籽": 6, "芋头种": 6, "萝卜籽": 4,
	"青菜": 8, "甜瓜": 16, "芋头": 14, "萝卜": 10,
	"铜矿": 8, "铁矿": 12, "金砂": 20, "砗磲晶": 40, "潮石": 15,
	"铜锭": 40, "铁锭": 60, "金锭": 100, "砗磲锭": 180,
	"鸡蛋": 8, "羊奶": 14, "羊毛": 12, "鱼子": 18,
	"木材": 2, "石块": 2, "肥泥": 10,
	"潮灌": 80, "草人": 40, "木箱": 20,
	"竹矛": 30, "树脂": 6, "时鲜果": 12, "果": 12,
	"煎蛋": 16, "鱼汤": 28, "潮沫": 12, "陈酿": 40, "腌果": 18,
	# 英文 id 兼容（小写）
	"clam": 6, "flowerclam": 8, "flower_clam": 8, "razorclam": 12, "razor_clam": 12,
	"snail": 5, "urchin": 14, "starfish": 3, "octopus": 22, "grouper": 28,
	"crab": 16, "oyster": 10, "seaweed": 4, "sandworm": 7, "fish": 15,
	"rarespecimen": 0, "rare_specimen": 0,
	"driftwood": 2, "bottle": 0, "foreignshell": 4, "foreign_shell": 4,
	"buoy": 3, "plank": 2, "bait": 3,
	"seedgreens": 4, "seed_greens": 4, "seedmelon": 6, "seed_melon": 6,
	"seedtaro": 6, "seed_taro": 6, "seedradish": 4, "seed_radish": 4,
	"cropgreens": 8, "crop_greens": 8, "cropmelon": 16, "crop_melon": 16,
	"croptaro": 14, "crop_taro": 14, "cropradish": 10, "crop_radish": 10,
	"copperore": 8, "copper_ore": 8, "ironore": 12, "iron_ore": 12,
	"goldore": 20, "gold_ore": 20, "crystalore": 40, "crystal_ore": 40,
	"geode": 15, "copperbar": 40, "copper_bar": 40, "ironbar": 60, "iron_bar": 60,
	"goldbar": 100, "gold_bar": 100, "crystalbar": 180, "crystal_bar": 180,
	"egg": 8, "milk": 14, "wool": 12, "roe": 18,
	"wood": 2, "stone": 2, "fertilizer": 10,
	"sprinklerkit": 80, "sprinkler_kit": 80, "scarecrowkit": 40, "scarecrow_kit": 40,
	"chestkit": 20, "chest_kit": 20, "weaponpole": 30, "weapon_pole": 30,
	"sap": 6, "fruit": 12, "friedegg": 16, "fried_egg": 16,
	"fishsoup": 28, "fish_soup": 28, "tidefoam": 12, "tide_foam": 12,
	"agedwine": 40, "aged_wine": 40, "pickle": 18,
}

signal sold(total: int, pieces: int)
signal money_changed(new_money: int)


func _ready() -> void:
	name = "TackleShop"
	position = shop_position
	collision_layer = 2
	collision_mask = 0
	monitoring = true
	monitorable = true
	# 同步可能的存档镜像
	_try_restore_money()
	_ensure_collision()
	_ensure_visual()
	_ensure_prompt_layer()
	set_process(true)


func _ensure_collision() -> void:
	if get_child_count() > 0:
		for c in get_children():
			if c is CollisionShape2D:
				_has_built = true
				return
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = shop_radius
	col.shape = circle
	col.debug_color = Color(0.55, 0.38, 0.28, 0.22)
	add_child(col)
	_has_built = true
	# 额外一个矩形，贴合 World 的 48×32 铺子，方便射线命中
	var col2 := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(48, 32)
	col2.shape = rect
	col2.position = Vector2(8, 8)
	add_child(col2)


func _ensure_visual() -> void:
	# 小招牌 ColorRect，仅示意，不依赖贴图
	if has_node("ShopMark"):
		return
	var mark := ColorRect.new()
	mark.name = "ShopMark"
	mark.color = Color(0.62, 0.42, 0.32)
	mark.size = Vector2(48, 32)
	mark.position = Vector2(-16, -8)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	var label := Label.new()
	label.name = "ShopLabel"
	label.text = "渔具铺"
	label.position = Vector2(-12, -6)
	label.size = Vector2(40, 14)
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(label)


func _ensure_prompt_layer() -> void:
	if _prompt != null and is_instance_valid(_prompt):
		return
	var layer := CanvasLayer.new()
	layer.name = "TackleShopPromptLayer"
	layer.layer = 20
	add_child(layer)
	_prompt_layer = layer
	var bg := ColorRect.new()
	bg.name = "PromptBg"
	bg.color = Color(0.937, 0.914, 0.843, 0.96)
	bg.position = Vector2(0, 0)
	bg.size = Vector2(1, 1)
	bg.visible = false
	layer.add_child(bg)
	_prompt_bg = bg
	var lab := Label.new()
	lab.name = "Prompt"
	lab.position = Vector2(0, 0)
	lab.size = Vector2(220, 18)
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", Color(0.18, 0.16, 0.13))
	lab.visible = false
	bg.add_child(lab)
	_prompt = lab


func _process(_delta: float) -> void:
	_update_prompt()


func _update_prompt() -> void:
	if _prompt == null or _prompt_bg == null:
		return
	var player := _find_player()
	if player == null:
		_prompt.visible = false
		_prompt_bg.visible = false
		return
	var d := player.global_position.distance_to(global_position)
	var near := d < shop_radius + 28.0
	if not near:
		_prompt.visible = false
		_prompt_bg.visible = false
		return
	# 屏幕坐标：铺子头顶
	var cnt := _inventory_count()
	var txt: String
	if cnt == 0:
		txt = "渔具铺 [E] 竹筐是空的 · 现有 %d 元" % money
	else:
		txt = "渔具铺 [E] 出售竹筐 (%d 件) · 现有 %d 元" % [cnt, money]
	_prompt.text = txt
	# 简单居中到视口
	var vp := get_viewport_rect().size
	# 将世界坐标投到 CanvasLayer（与视口同尺寸）
	var cam := get_viewport().get_camera_2d()
	var screen_pos := Vector2.ZERO
	if cam != null:
		# CanvasLayer 不受 camera 影响，需手动换算
		# 用 global_position 转 canvas：viewport centre + (world - cam.global_position)
		var center := vp * 0.5
		screen_pos = center + (global_position - cam.global_position) + Vector2(-110, -36)
	else:
		screen_pos = global_position + Vector2(-110, -36)
		screen_pos.x = clampf(screen_pos.x, 6, vp.x - 226)
		screen_pos.y = clampf(screen_pos.y, 6, vp.y - 40)
	_prompt.position = Vector2(6, 4)
	_prompt_bg.position = screen_pos
	_prompt_bg.size = Vector2(220, 18)
	_prompt.visible = true
	_prompt_bg.visible = true


func _find_player() -> Node2D:
	var p := get_node_or_null("/root/Main/Player") as Node2D
	if p != null:
		return p
	# fallback：按组或遍历
	var tree := get_tree()
	if tree == null:
		return null
	var nodes: Array[Node] = tree.get_nodes_in_group("player")
	if nodes.size() > 0 and nodes[0] is Node2D:
		return nodes[0] as Node2D
	return null


func _inventory_count() -> int:
	var inv := get_node_or_null("/root/Inventory")
	if inv == null:
		return 0
	var stacks: Variant = inv.get("stacks")
	if not (stacks is Array):
		return 0
	var total := 0
	for s in (stacks as Array):
		if s is Dictionary:
			total += int((s as Dictionary).get("n", 0))
	return total


func _price_for(id: String) -> int:
	if id.is_empty():
		return 0
	var key := id.strip_edges().to_lower()
	# 去掉空格/下划线/连字符后再试
	var compact := key.replace(" ", "").replace("_", "").replace("-", "")
	if PRICE.has(key):
		return int(PRICE[key])
	if PRICE.has(compact):
		return int(PRICE[compact])
	# 中文原样
	if PRICE.has(id):
		return int(PRICE[id])
	if PRICE.has(id.strip_edges()):
		return int(PRICE[id.strip_edges()])
	return fallback_price


## Player 通过 Area overlap / 射线调用
func interact(_player: Node) -> void:
	# 距离二次校验：防止隔空出售
	var pl := _player as Node2D
	if pl != null:
		var d := pl.global_position.distance_to(global_position)
		if d > shop_radius + 34.0:
			_show_toast("离渔具铺再近一点")
			return
	sell_all()


## 兼容 Player 可能调用 act
func act(_player: Node) -> void:
	interact(_player)


func sell_all() -> int:
	var inv := get_node_or_null("/root/Inventory")
	if inv == null:
		_show_toast("竹筐不在身边")
		return 0
	var stacks: Variant = inv.get("stacks")
	if not (stacks is Array):
		_show_toast("竹筐是空的")
		return 0
	var arr: Array = stacks as Array
	if arr.is_empty():
		_show_toast("竹筐是空的 — 没有可出售的收获")
		return 0
	var total := 0
	var pieces := 0
	for s in arr:
		if not (s is Dictionary):
			continue
		var d: Dictionary = s as Dictionary
		var id := str(d.get("id", ""))
		var n := int(d.get("n", 0))
		if id.is_empty() or n <= 0:
			continue
		var p := _price_for(id)
		total += p * n
		pieces += n
	if pieces == 0:
		_show_toast("竹筐是空的")
		return 0
	if total <= 0:
		# 零价值物品也清空，避免卡住
		_clear_inventory(inv, arr)
		_show_toast("这些不值钱，已清理")
		sold.emit(0, pieces)
		return 0
	_clear_inventory(inv, arr)
	money += total
	_sync_money()
	sold.emit(total, pieces)
	money_changed.emit(money)
	_show_toast("出售 %d 件，得 %d 元 · 现有 %d 元" % [pieces, total, money])
	return total


func _clear_inventory(inv: Node, arr: Array) -> void:
	# 直接清空，利用 Inventory.changed 信号
	if arr is Array:
		arr.clear()
	if inv.has_signal("changed"):
		(inv as Object).emit_signal("changed")


func _sync_money() -> void:
	# 镜像到 Inventory，便于 SaveManager / 其它 UI 读取
	var inv := get_node_or_null("/root/Inventory")
	if inv == null:
		return
	# 优先直接属性，其次 meta
	if "money" in inv:
		inv.set("money", money)
	else:
		inv.set_meta("money", money)
	# 兼容 coins / gold 别名
	if "coins" in inv:
		inv.set("coins", money)
	if "gold" in inv:
		inv.set("gold", money)


func _try_restore_money() -> void:
	var inv := get_node_or_null("/root/Inventory")
	if inv == null:
		return
	if inv.has_meta("money"):
		money = int(inv.get_meta("money"))
	elif "money" in inv:
		money = int(inv.get("money"))


func _show_toast(msg: String) -> void:
	# Prompt Label 的父节点是 ColorRect，不是 CanvasLayer。
	var host: Node = _prompt_layer
	if host == null and _prompt_bg != null and is_instance_valid(_prompt_bg):
		host = _prompt_bg.get_parent()
	if host == null:
		return
	var toast := Label.new()
	toast.text = msg
	toast.add_theme_font_size_override("font_size", 11)
	toast.add_theme_color_override("font_color", Color(0.18, 0.16, 0.13))
	toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	var bg := ColorRect.new()
	bg.color = Color(0.937, 0.914, 0.843, 0.97)
	bg.size = Vector2(minf(260, toast.get_minimum_size().x + 16), 18)
	var base := Vector2.ZERO
	if _prompt_bg != null:
		base = _prompt_bg.position + Vector2(0, 20)
	else:
		base = Vector2(200, 40)
	bg.position = base
	toast.position = Vector2(6, 2)
	bg.add_child(toast)
	host.add_child(bg)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 停留后淡出
	tw.tween_interval(1.2)
	tw.tween_property(bg, "modulate:a", 0.0, 0.45)
	tw.finished.connect(func() -> void:
		if is_instance_valid(bg):
			bg.queue_free()
	)
