extends RefCounted
## Recipe IDs never depend on filtering or page number. Core supplies a fresh
## cooking plan after each serving, including exactly which grades it would use.
const TEAL := Color("194f56")
const INK := Color("452b2c")
const BROWN := Color("78462f")
const RUST := Color("913820")
const CREAM := Color("fff4d3")
const PAPER := Color("fff0c6")
const FAINT := Color("f6d8a0")
const BRASS := Color("b47840")
const PER_PAGE := 6
enum Group { READY, FAMILY, ALL }
const GROUPS := ["能做","家常","全部"]
# The collection flag is saved only for the twelve family pages.
const FAMILY := 12
# Keyed by ingredient IDs, independent of presentation icons.
const SOURCE := {
	1:"退潮挖沙或收蛤田", 2:"退潮去贝壳床挖沙", 9:"退潮收蟹笼",
	11:"滩上拾取或收藻绳", 13:"退潮收延绳", 37:"春天种在菜畦",
	39:"秋天种在菜畦", 51:"鸡舍捡蛋", 52:"牛棚挤奶",
	54:"鱼塘养鱼后隔夜收", 63:"到果树下采摘"
}
# Describe what changes in play, not just the name of the effect.
const BENEFIT := {
	"垂钓手感":"钓鱼时，跟住鱼的范围更宽。",
	"海运亨通":"收获时更容易得到高品质物产。",
	"铁壁":"受伤时少掉两成气血。",
	"采矿利手":"开采普通矿石时多收一份。",
	"步履轻快":"走路快两成。",
	"攻势":"在矿洞里多打出两成伤害。"
}
var ui: CanvasLayer
var frame: Control
var sheet: Panel
var groups: Array[Button] = []
var cells: Array[Button] = []
var pics: Array[TextureRect] = []
var names: Array[Label] = []
var tags: Array[Label] = []
var detail: Label
var title: Label
var amount: Label
var illustration: TextureRect
var materials: Array[TextureRect] = []
var requirements: Array[Label] = []
var measures: Array[Label] = []
var effects_line: Label
var boost: Label
var benefit: Label
var legend: Label
var hint: Label
var status: Label
var empty_list: Label
var pages: Label
var progress: Label
var filter_button: Button
var prev: Button
var next: Button
var submit: Button
var book: Dictionary = {}
var shown: Array[int] = []
var effects: Array[String] = [""]
var group := Group.READY
var effect := 0
var selected := -1
var page := 0
var confirming := false
var last_press := -1000
var submitted := -1

func _line(parent: Control, text: String, x: int, y: int, wide: int, tint: Color = INK, font := 24) -> Label:
	var label: Label = ui._label(text,font,tint)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui._place(label,parent,Vector2(x,y),Vector2(wide,46 if font>24 else 34))
	return label

func _picture(parent: Control, x: int, y: int, width: int) -> TextureRect:
	var pic := TextureRect.new()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ui._place(pic,parent,Vector2(x,y),Vector2(width,width))
	return pic

func _button(parent: Control, text: String, fn: Callable, x: int, y: int, width: int, height := 50, primary := false) -> Button:
	var button: Button = ui._button(text,fn,primary)
	button.clip_text = true
	ui._place(button,parent,Vector2(x,y),Vector2(width,height))
	return button

func attach(owner: CanvasLayer, recipes: Array) -> void:
	ui = owner
	frame = ui._modal_frame("灶边食谱","上下选菜   左右翻页   Tab 换分类   F 换食效   Enter 下锅   Esc 返回",Vector2(84,48),Vector2(1112,648))
	frame.name = "KitchenBook"
	progress = _line(frame,"",336,19,293,TEAL)
	_button(frame,"‹",cycle_effect.bind(-1),639,11,54)
	filter_button = _button(frame,"所有食效",cycle_effect.bind(1),698,11,244)
	filter_button.tooltip_text = "点这里或按 F，按吃下后的效果找菜"
	_button(frame,"›",cycle_effect.bind(1),947,11,54)
	for i: int in GROUPS.size():
		groups.append(_button(frame,"",set_group.bind(i),18+154*i,109,146))
	for i: int in PER_PAGE:
		var row := _button(frame,"",select_local.bind(i),18,171+i*62,454,56)
		row.gui_input.connect(_wheel)
		cells.append(row)
		pics.append(_picture(row,9,4,48))
		names.append(_line(row,"",68,11,214))
		var tag := _line(row,"",283,11,152)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tags.append(tag)
	empty_list = _line(frame,"这里还没有合适的菜",35,314,416,BROWN)
	empty_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev = _button(frame,"上页",turn.bind(-1),18,553,120,54)
	next = _button(frame,"下页",turn.bind(1),352,553,120,54)
	pages = _line(frame,"",140,563,210,TEAL)
	pages.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet = Panel.new()
	sheet.add_theme_stylebox_override("panel",ui._island.frame("book"))
	ui._place(sheet,frame,Vector2(492,108),Vector2(574,501))
	illustration = _picture(sheet,25,13,96)
	title = _line(sheet,"",146,22,400,INK,36)
	amount = _line(sheet,"",146,72,400,TEAL)
	detail = ui._label("",24,BROWN)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.add_theme_constant_override("line_spacing",0)
	ui._place(detail,sheet,Vector2(28,98),Vector2(519,65))
	ui._rule(sheet,Vector2(26,164),522)
	effects_line = _line(sheet,"",27,170,270,TEAL)
	boost = _line(sheet,"",289,170,254,TEAL)
	boost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	benefit = _line(sheet,"",27,203,520,TEAL)
	ui._rule(sheet,Vector2(26,242),522)
	hint = _line(sheet,"每份用料",26,249,327,BROWN)
	legend = _line(sheet,"竹筐 / 需要",359,249,185,BROWN)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i: int in 2:
		materials.append(_picture(sheet,26,287+43*i,40))
		requirements.append(_line(sheet,"",76,291+43*i,326))
		var measure := _line(sheet,"",406,291+43*i,138)
		measure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		measures.append(measure)
	status = _line(sheet,"",26,379,522,TEAL)
	_button(sheet,"收起",close,25,424,146,56)
	submit = _button(sheet,"做一份",cook,184,424,362,56,true)
	for r: Variant in recipes:
		if r is Dictionary:
			var buff := str(r.get("food_buff_name",""))
			if not effects.has(buff): effects.append(buff)
	_load(recipes)
	if _ready_count()==0: group = Group.ALL
	_filter()

func _load(recipes: Array) -> void:
	book.clear()
	var made := 0
	for raw: Variant in recipes:
		if not raw is Dictionary or not raw.get("index") is int: continue
		var r: Dictionary = raw
		book[r.index] = r
		if r.index<FAMILY and r.get("made",false): made += 1
	progress.text = "家常菜  %d / %d 道" % [made,FAMILY]

func _ready_count() -> int:
	var n := 0
	for id: int in book:
		if book[id].available: n += 1
	return n

func close() -> void:
	ui.close_modal()

func _wheel(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: turn(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP: turn(-1)

func _filter(keep := -1) -> void:
	confirming = false
	shown.clear()
	var counts := [0,0,0]
	for id: int in book:
		var r: Dictionary = book[id]
		if effect>0 and r.get("food_buff_name","")!=effects[effect]: continue
		counts[Group.ALL] += 1
		if id < FAMILY: counts[Group.FAMILY] += 1
		if r.available: counts[Group.READY] += 1
		if group==Group.FAMILY and id>=FAMILY: continue
		# Keep a just-served dish in view even if the last egg is gone.
		# Never silently move the cook button to a different recipe.
		if group==Group.READY and not r.available and id!=keep: continue
		shown.append(id)
	for i: int in groups.size():
		var b := groups[i]
		b.text = "%s %d" % [GROUPS[i],counts[i]]
		_paint_button(b,i==group)
	filter_button.text = "所有食效" if effect==0 else "食效 · "+effects[effect]
	selected = keep if shown.has(keep) else (-1 if shown.is_empty() else shown[0])
	_draw_list()

func set_group(i: int) -> void:
	group = posmod(i,GROUPS.size()) as Group
	submitted = -1
	_filter()

func cycle_effect(delta: int) -> void:
	effect = posmod(effect+delta,effects.size())
	submitted = -1
	_filter()

func _paint_button(button: Button, on: bool) -> void:
	button.add_theme_stylebox_override("normal",ui._island.frame("primary" if on else "key"))
	button.add_theme_stylebox_override("hover",ui._island.frame("primary_glow" if on else "key_glow"))
	for state: String in ["font_color","font_hover_color","font_focus_color"]:
		button.add_theme_color_override(state,CREAM if on else INK)

func _draw_list() -> void:
	var pos := shown.find(selected)
	page = maxi(pos,0)/PER_PAGE
	var total := ceili(shown.size()/float(PER_PAGE))
	prev.disabled = page==0
	next.disabled = page+1>=total
	pages.text = "%d / %d 页" % [page+1,total] if total else ""
	empty_list.visible = pos<0
	for i: int in PER_PAGE:
		var b := cells[i]
		var row := page*PER_PAGE+i
		b.visible = row<shown.size()
		if not b.visible: continue
		var r: Dictionary = book[shown[row]]
		var active := row==pos
		var fill := TEAL if active else (PAPER if i%2==0 else FAINT)
		b.add_theme_stylebox_override("normal",ui._box(fill,TEAL if active else BRASS,2 if active else 1))
		b.add_theme_stylebox_override("hover",ui._box(fill if active else CREAM,TEAL,2))
		b.add_theme_stylebox_override("pressed",ui._box(fill,BRASS,2))
		pics[i].texture = ui._icon(r.icon)
		names[i].text = r.name
		names[i].add_theme_color_override("font_color",CREAM if active else INK)
		tags[i].text = _tag(r)
		tags[i].add_theme_color_override("font_color",CREAM if active else (TEAL if r.available else RUST))
		b.tooltip_text = r.name + "   " + (str(r.get("desc","")) if r.available else str(r.get("reason","")))
		if active: b.grab_focus()
	if pos<0: groups[group].grab_focus()
	_show_dish()

func _tag(r: Dictionary) -> String:
	if not r.available:
		if r.index==submitted: return "刚做好"
		if r.index==5 and str(r.get("reason","")).contains("秋天"): return "秋天"
		for item: Dictionary in r.get("ingredients",[]):
			if item.owned_count<item.count: return "缺"+str(item.name)
		if r.has("limit") and r.owned_count>=r.limit: return "壶已满"
		if r.has("charges") and r.charges<=0: return "坛已空"
		return "暂不能做"
	if effect>0: return "力气 +%d" % r.get("stamina",0)
	if not str(r.get("food_buff_name","")).is_empty(): return r.food_buff_name
	return "力气 +%d" % r.get("stamina",0)

func _show_dish() -> void:
	var r: Dictionary = book.get(selected,{})
	var empty := r.is_empty()
	var available: bool = not empty and r.get("available",false)
	var parts: Array = r.get("ingredients",[])
	var stars := 0
	illustration.texture = ui._icon(int(r.get("icon",8003)))
	title.text = "先翻翻别页" if empty else r.name
	amount.text = "换个食效，或看看全部食谱" if empty else "竹筐里有 %d 份" % int(r.get("owned_count",0))
	if r.get("grandma",false): amount.text += "  ·  外婆手记"
	elif selected>=0 and selected<FAMILY: amount.text += "  ·  做过" if r.get("made",false) else "  ·  还没做过"
	detail.text = "按 F 切换食效，按 Tab 换分类。" if empty else str(r.get("desc",""))
	effects_line.text = "" if empty else "力气 +%d" % int(r.get("stamina",0))
	if int(r.get("hp",0))>0: effects_line.text += "   气血 +%d" % r.hp
	boost.text = "%s  %d 天" % [r.food_buff_name,r.food_buff_days] if int(r.get("food_buff_days",0))>0 else ""
	benefit.text = "" if empty else BENEFIT.get(r.get("food_buff_name",""),"只补力气，保留原来的食效。")
	hint.text = "每份用料" if not empty else ""
	legend.text = "竹筐 / 需要" if not empty else ""
	for i: int in 2:
		materials[i].visible = i<parts.size()
		requirements[i].text = ""
		measures[i].text = ""
		if i>=parts.size(): continue
		var item: Dictionary = parts[i]
		var missing: bool = item.owned_count<item.count
		materials[i].texture = ui._icon(item.icon)
		requirements[i].text = item.name
		if missing:
			var source := str(SOURCE.get(item.item_id,""))
			if source!="": requirements[i].text += " · "+source
		elif available and item.starred>0:
			stars += int(item.starred)
			requirements[i].text += " · %s ×%d" % [item.quality_name,item.starred] if item.starred==1 else " · 带星 ×%d" % item.starred
		measures[i].text = "%d / %d" % [item.owned_count,item.count]
		requirements[i].add_theme_color_override("font_color",RUST if missing else INK)
		measures[i].add_theme_color_override("font_color",RUST if missing else TEAL)
	if r.has("charges"):
		hint.text = "灶边的米酒坛"
		legend.text = "本季余量"
		requirements[0].text = "换季添满，温一壶取一份"
		measures[0].text = "余 %d 壶" % r.charges
	elif r.has("limit"):
		hint.text = "只要开水，随时可泡"
		legend.text = "竹筐 / 上限"
		requirements[0].text = "随身最多带 %d 杯" % r.limit
		measures[0].text = "%d / %d" % [r.owned_count,r.limit]
	if parts.is_empty():
		requirements[0].add_theme_color_override("font_color",INK)
		measures[0].add_theme_color_override("font_color",TEAL)
	status.text = "做好后收进竹筐。"
	status.add_theme_color_override("font_color",TEAL)
	if not available:
		status.text = str(r.get("reason",""))
		status.add_theme_color_override("font_color",RUST)
	elif stars>0:
		status.text = "要用带星食材 %d 件。" % stars if not confirming else "会用掉上面的带星食材。Esc 取消"
		status.add_theme_color_override("font_color",RUST)
	elif selected==submitted:
		status.text = "新做的一份已经收好了。"
	submit.disabled = not available
	submit.text = "暂不能做" if not empty else "没有选中料理"
	if available:
		submit.text = "泡一杯" if r.has("limit") else ("温一壶" if r.has("charges") else "做一份")
		if stars>0: submit.text = "确认下锅" if confirming else "使用带星食材"

func select_local(row: int) -> void:
	_select(page*PER_PAGE+row)

func _select(pos: int) -> void:
	if pos<0 or pos>=shown.size(): return
	var target := shown[pos]
	if submitted>=0 and target!=submitted:
		submitted = -1
		_filter(target)
	else:
		selected = target
		confirming = false
		_draw_list()

func turn(delta: int) -> void:
	var dest := page+delta
	if dest<0 or dest*PER_PAGE>=shown.size(): return
	_select(mini(dest*PER_PAGE+shown.find(selected)%PER_PAGE,shown.size()-1))

func cook() -> void:
	if submit.disabled or not book.has(selected): return
	var now := Time.get_ticks_msec()
	if now-last_press<300: return
	last_press = now
	var r: Dictionary = book[selected]
	if not confirming:
		for item: Dictionary in r.get("ingredients",[]):
			if item.starred>0:
				confirming = true
				_show_dish()
				return
	submit.disabled = true
	confirming = false
	ui.command.emit("cook",{"index":selected})

func update(recipes: Array, made: int) -> void:
	submitted = made
	_load(recipes)
	_filter(selected)

func handle_key(code: int, shift: bool) -> void:
	match code:
		KEY_ESCAPE:
			if confirming:
				confirming = false
				_show_dish()
			else: close()
		KEY_TAB: set_group(group+(-1 if shift else 1))
		KEY_F: cycle_effect(-1 if shift else 1)
		KEY_LEFT,KEY_A,KEY_PAGEUP: turn(-1)
		KEY_RIGHT,KEY_D,KEY_PAGEDOWN: turn(1)
		KEY_UP,KEY_W: _select(shown.find(selected)-1)
		KEY_DOWN,KEY_S: _select(shown.find(selected)+1)
		KEY_HOME: _select(0)
		KEY_END: _select(shown.size()-1)
		KEY_E,KEY_ENTER,KEY_KP_ENTER: cook()
