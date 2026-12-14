extends Control
## The left page is for a single animal. Only the nearby, ungrouped
## bridge page can enable actions. The right page counts both homes.
const Vista = preload("res://PastureVista.gd")
const CREAM := Color("fff1cf")
const LAKE := Color("234957")
const BRASS := Color("ffce76")
const LEAF := Color("bde8a0")
const TEA := Color("7d492d")
const LODGE := ["鸡舍","畜棚"]
var _ui: CanvasLayer
var _painting := Vista.new()
var _painted := false
var _name: Label
var _number: Label
var _mood: Label
var _food: Label
var _yield: Label
var _tip: Label
var _item: TextureRect
var _marks: Array[ColorRect] = []
var _meter: Control
var _right: Label
var _prompt: Label
var _summary: Control
var _coop: Label
var _barn: Label
var _egg: Label
var _where: Label
var _how: Label
var _foot: Label
var _finished: Label

func _text(parent: Control, x: int, y: int, w: int, h: int, pts: int, ink: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var t: Label = _ui._label("", pts, ink)
	if pts != 24: _ui._body_copy(t,pts)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.horizontal_alignment = align
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ui._place(t,parent,Vector2(x,y),Vector2(w,h))
	return t

func _card(x: int, y: int, w: int, h: int, style: StyleBox) -> void:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style)
	_ui._place(p,self,Vector2(x,y),Vector2(w,h))

func _stripe(parent: Control, at: Vector2, dimensions: Vector2, tint: Color) -> ColorRect:
	var block := ColorRect.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.color=tint
	_ui._place(block,parent,at,dimensions)
	return block

func bind(ui: CanvasLayer, frame: Control) -> void:
	_ui = ui
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui._place(self,frame,Vector2.ZERO,Vector2(1000,630))
	_card(18,101,468,410,ui._island.frame("message",0,0))
	_card(499,101,481,410,ui._box(ui.PAPER_LIGHT,ui.WOOD,3))
	_painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._place(_painting,self,Vector2(28,111),Vector2(448,168))
	_name = _text(self,40,289,158,32,24,BRASS)
	_number = _text(self,198,289,141,32,17,CREAM)
	_mood = _text(self,350,289,111,32,19,BRASS,HORIZONTAL_ALIGNMENT_RIGHT)
	_food = _text(self,40,325,279,29,18,CREAM)
	_meter = Control.new()
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._place(_meter,self,Vector2(320,333),Vector2(140,14))
	for k: int in 5:
		_stripe(_meter,Vector2(k*29,0),Vector2(25,13),Color("53717a"))
		_marks.append(_stripe(_meter,Vector2(k*29,0),Vector2(25,13),BRASS))
	_item = TextureRect.new()
	_item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._place(_item,self,Vector2(39,357),Vector2(35,35))
	_yield = _text(self,83,357,375,35,20,LEAF)
	_tip = _text(self,40,397,424,35,17,CREAM)
	_finished = _text(self,40,440,420,50,19,LEAF,HORIZONTAL_ALIGNMENT_CENTER)
	_right = _text(self,519,111,204,31,24,ui.INK)
	_prompt = _text(self,725,111,235,31,16,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	_where = _text(self,520,150,438,37,20,LAKE)
	_how = _text(self,520,190,438,31,17,TEA)
	_summary = Control.new()
	_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._place(_summary,self,Vector2(520,234),Vector2(438,170))
	ui._rule(_summary,Vector2(0,0),438)
	_coop = _text(_summary,0,12,438,32,18,ui.INK)
	_barn = _text(_summary,0,54,438,32,18,ui.INK)
	for i: int in 2:
		_stripe(_summary,Vector2(0,48+42*i),Vector2(438,1),Color("d6ac6c"))
	_egg = _text(_summary,0,98,438,34,17,LAKE)
	_foot = _text(self,518,448,442,48,17,TEA,HORIZONTAL_ALIGNMENT_CENTER)
	_card(18,522,962,52,ui._box(ui.PAPER_LIGHT,ui.WOOD,2))

static func _int(d: Dictionary, field: String, fallback := 0) -> int:
	return d[field] if d.get(field) is int else fallback

static func tag(row: Dictionary) -> String:
	return "%s  %02d" % [LODGE[_int(row,"area_id")],_int(row,"index")+1]

static func row_name(row: Dictionary) -> String:
	var note := ""
	if row.get("incubating") == true: note = "孵化还有 %d 天" % _int(row,"incubate_days")
	elif row.get("can_collect") == true: note = str(row.get("quality_name","")) + " · " + str(row.get("product_name","可收"))
	elif row.get("needs_care") == false: note = "已照料"
	elif row.get("fed") == true or row.get("actual_scene") == "overworld": note = "还没摸过"
	else: note = "还没喂过"
	return "%s    %s    %s" % [tag(row),str(row.get("name","动物")),note]

static func house_line(house: String, d: Dictionary) -> String:
	var n := _int(d,"adults")
	if n == 0: return house + ("    蛋还在暖着" if _int(d,"eggs") > 0 else "    这里还空着")
	var unpet := n - _int(d,"petted")
	var todo := "都摸过了" if unpet == 0 else "%d 只还没摸" % unpet
	return "%s   %d 只      %d 份可收      %s" % [house,n,_int(d,"ready"),todo]

func _first_egg(farm: Dictionary) -> String:
	var egg: Dictionary = _ui._as_dict(farm.get("hatch"))
	if egg.is_empty(): return ""
	return "%s要在%s破壳了，还差 %d 天。" % [str(egg.get("name","小家伙")),LODGE[_int(egg,"area_id")],_int(egg,"incubate_days")]

func _overview(farm: Dictionary, count: int) -> void:
	var player_in: String = str(_ui._state.get("scene_key",""))
	var herd: Dictionary = _ui._as_dict(_ui._state.get("husbandry"))
	var home := "鸡舍" if player_in == "coop" else "畜棚"
	var left := _int(farm,"left")
	var ready := _int(farm,"ready")
	var out := _int(farm,"outside")
	var adult := _int(farm,"adults")
	var gate: bool = farm.get("near_gate") == true or not _ui._animal_release.disabled or not _ui._animal_recall.disabled
	var paging: bool = not _ui._animal_next.disabled or not _ui._animal_prev.disabled
	var done := not farm.is_empty() and left == 0
	_right.text = "身边有 %d 只" % count if count > 0 else ("两处棚门" if gate else "今天的牧场")
	_prompt.text = "点名字或按 Tab 选择" if count>1 else ("鸡舍与畜棚一起开关" if gate else "")
	_where.visible = count == 0
	_how.visible = count == 0
	if gate:
		if farm.get("winter") == true:
			_where.text = "冬天没有青草，留在棚里吃饭。"
			_how.text = "进鸡舍或畜棚，走近了就能喂它们。"
		elif farm.get("rain") == true:
			_where.text = "雨水打湿草地，今天在棚里吃。"
			_how.text = "雨天也能收产物，记得去两处看看。"
		elif _ui._as_int(_ui._state.get("minute"),360) >= 1080:
			_where.text = "天暗了，它们已经回棚。"
			_how.text = "明早六点再来看看。"
		elif _ui._as_int(_ui._state.get("minute"),360) < 360:
			_where.text = "还没到出门的时间。"
			_how.text = "天气好，早上六点就可以吃草了。"
		elif out > 0:
			_where.text = "%d 只在吃草，%d 只留在棚里。" % [out,adult-out] if out<adult else "大伙儿都在草地上。"
			_how.text = "傍晚六点它们会自己回棚。"
		elif _ui._animal_release.disabled and not _ui._animal_recall.disabled and adult>0:
			_where.text = "外面的草地没有空位。"
			_how.text = "挪一挪棚外的机器或箱子。"
		elif adult == 0 and not farm.is_empty():
			_where.text = "还没有能去吃草的动物。"
			_how.text = "孵化中的蛋留在棚里。"
		else:
			_where.text = "草地干了，可以打开棚门。"
			_how.text = "放出去吃草的动物今天不用再喂。"
	elif done:
		_where.text = "今天的照料已经完成。"
		_how.text = "还有空的话，去海边走走吧。"
	elif player_in in ["coop","barn"]:
		_where.text = home + "里，走近一只再照料。"
		_how.text = "也可以走到门边，照看两处棚舍。"
	else:
		_where.text = "身边暂时没有动物。"
		_how.text = "去鸡舍和畜棚南面的草地找找。"
	_summary.visible = count <= 3 and not farm.is_empty()
	_summary.position.y = 232. if count == 0 else (209.+maxi(0,count-1)*46.)
	_coop.text = house_line("鸡舍", _ui._as_dict(farm.get("coop")))
	_barn.text = house_line("畜棚", _ui._as_dict(farm.get("barn")))
	_egg.text = _first_egg(farm)
	if _egg.text.is_empty():
		if herd.get("auto_collect") == true: _egg.text = "自动收集已开，产物会放进背包。"
		elif herd.get("auto_feed") == true: _egg.text = "自动喂食已开，别忘了来摸摸它们。"
		elif _int(farm,"blocked_pickups")>0: _egg.text = "有 %d 份产物装不下，先给背包腾个位置吧。" % _int(farm,"blocked_pickups")
		elif ready>0 and _int(farm,"petted")==adult and _int(farm,"hungry")==0: _egg.text = "现在收取不会再改变它们的心情。"
		elif out>0: _egg.text = "吃草到傍晚，心情最多涨 8 点。"
		else: _egg.text = "鸡舍的孵化器一次能暖一枚蛋。"
	_egg.visible = count <= 3
	_foot.text = "在任一处棚门边，都能安排放牧。" if not gate else "放牧时间　06:00 至 18:00"
	if not gate and out>0: _foot.text = "走到任一处棚门边，就能提前接它们回来。"
	_foot.visible = not paging and _ui._animal_release.disabled and _ui._animal_recall.disabled
	if count > 3: _foot.visible = false
	_ui._animal_prev.visible = paging
	_ui._animal_next.visible = paging
	_ui._animal_page_label.visible = paging
	var hint: Dictionary = _ui._as_dict(farm.get("next"))
	var route: Button = _ui._animal_next_stop
	route.visible = not hint.is_empty() and not paging and count <= 3
	route.disabled = not route.visible
	if route.visible:
		route.text = "去找" + str(hint.get("name","下一只"))
		if hint.has("petted"):
			var todo := "还没摸过"
			if hint.petted:
				todo = "可收" + str(hint.product_name) if hint.has("product_name") else "还没喂过"
			route.text += "    ·    " + todo
		route.tooltip_text = "走到" + tag(hint) + "旁边，到了再决定怎么照料。"
		route.position = Vector2(519,391 if count <= 2 else 443)
		if count == 3 and gate:
			route.visible = false
			route.disabled = true
		if count == 3: _foot.visible = false
	_ui._animal_release.visible = not paging and not _ui._animal_release.disabled
	_ui._animal_recall.visible = not paging and not _ui._animal_recall.disabled
	if _ui._animal_recall.visible:
		_ui._animal_recall.text = "今天留在棚里" if _ui._as_int(_ui._state.get("minute"),360)<360 else "提前领回棚里"
		var both: bool = _ui._animal_release.visible
		_ui._animal_recall.position.x = 748 if both else 519
		_ui._animal_recall.size.x = 210 if both else 440
		_ui._animal_release.size.x = 210 if both else 440
	else:
		_ui._animal_release.size.x = 440
	if not farm.is_empty():
		_ui._animal_count_label.text = "摸过  %d / %d" % [_int(farm,"petted"),adult] if adult>0 else "孵化中" if _int(farm,"eggs")>0 else "空棚"
		_ui._animal_count_label.tooltip_text = "每天第一次抚摸才计数。直接收取或喂食时也会摸摸它。"
		var meals := "    ·    要喂 %d 只" % _int(farm,"hungry") if farm.has("hungry") else ""
		var hatch := "    ·    孵化 %d 枚" % _int(farm,"eggs") if _int(farm,"eggs")>0 else ""
		_ui._modal_caption.text = "%s    ·    草地 %d 只    ·    棚里 %d 只%s    ·    可收 %d 份%s" % [str(_ui._state.get("clock","")),out,adult-out,meals,ready,hatch]
		_ui._modal_caption.tooltip_text = _ui._modal_caption.text

func _detail(row: Dictionary, farm: Dictionary, count: int) -> void:
	var egg: bool = row.get("incubating") == true
	var pet: bool = row.get("petted") == true
	var fed: bool = row.get("fed") == true
	var ready: bool = row.get("can_collect") == true
	var full: bool = ready and row.get("has_room") == false
	var mood := _int(row,"mood",-1)
	var sprite: Texture2D = _ui._livestock.call(row) if _ui._livestock.is_valid() and not row.is_empty() else null
	_painting.sit(sprite,egg,pet and not egg)
	_painting.listen(row,_ui._livestock,int(_ui._state.get("minute",720)))
	if row.is_empty():
		_painting.companions(_ui._as_array(farm.get("pasture_kinds")),_ui._livestock)
	_number.text = tag(row) if not row.is_empty() else ""
	_mood.text = "心情  %d" % mood if not egg and mood>=0 else ""
	_meter.visible = not _mood.text.is_empty()
	_food.size.x = 274 if _meter.visible else 418
	for k: int in 5:
		_marks[k].size.x = 25.*clampf((mood - k*20)/20.,0.,1.)
	_item.texture = _ui._icon(_int(row,"product_icon",-1)) if ready or egg else null
	_yield.position.x = 84 if _item.texture else 40
	_yield.size.x = 462. - _yield.position.x
	_name.text = str(row.get("name","牧场"))
	_ui._animal_care.visible = not _ui._animal_care.disabled
	_ui._animal_pet.visible = not _ui._animal_pet.disabled
	_ui._animal_pet.text = "轻轻摸摸"
	var both: bool = _ui._animal_care.visible and _ui._animal_pet.visible
	_ui._animal_care.size.x = 207 if both else 418
	_ui._animal_pet.position.x = 258 if both else 40
	_ui._animal_pet.size.x = 200 if both else 418
	_finished.visible = not _ui._animal_care.visible and not _ui._animal_pet.visible
	_finished.text = "今天已经照料过了。"
	if row.is_empty():
		var total := _int(farm,"adults")
		_name.text = "海边的牧场"
		_food.text = "今天摸过 %d 只，喂过 %d 只。" % [_int(farm,"petted"),_int(farm,"fed")]
		if _int(farm,"outside")>0: _food.text = "今天摸过 %d 只，%d 只在吃草。" % [_int(farm,"petted"),_int(farm,"outside")]
		_yield.text = "还有 %d 只可以照料" % _int(farm,"left")
		if _int(farm,"petted")==total and _int(farm,"hungry")==0 and _int(farm,"ready")>0:
			_yield.text = "只差收走 %d 份产物了" % _int(farm,"ready")
		_tip.text = "在它身边按 H，能看心情和产物品质。"
		var prompt: Dictionary = _ui._as_dict(_ui._state.get("prompt"))
		_finished.text = "走到动物身边，再按 E 照料。"
		if prompt.get("verb")=="进去" and prompt.get("title") in ["鸡舍","牲口棚"]:
			_finished.text = "合上手记，按 E 进" + str(prompt.title) + "。"
		if count > 0:
			_tip.text = "好几只站在一起时，先选想照看的那只。"
			_finished.text = "在右页选一只动物。"
		elif total == 0:
			_yield.text = _first_egg(farm)
			_tip.text = ""
			_finished.text = ""
		elif _int(farm,"left")==0:
			_yield.text = "今天都照料好了"
			_tip.text = "今天吃饱了，明天再来看看它们。"
			_finished.text = ""
		if _int(farm,"blocked_pickups")>0 and _int(farm,"blocked_pickups")==_int(farm,"left"):
			_tip.text = "给背包腾个位置，再回来收吧。"
			_finished.text = "产物还在它们身边。"
		if farm.is_empty():
			_food.text = ""
			_yield.text = ""
			_finished.text = ""
		return
	if egg:
		_name.text += "的蛋"
		_food.text = "正在孵化，暂时不用喂食。"
		_yield.text = "%d 天后破壳" % _int(row,"incubate_days")
		_tip.text = "小家伙会从%s醒来。" % LODGE[row.area_id]
		_ui._animal_care.text = "看看这枚蛋"
		return
	_food.text = ("吃饱了" if fed else ("正在吃草" if row.get("actual_scene")=="overworld" else "还没喂过")) + "   ·   " + ("摸过了" if pet else "还没摸过")
	var product := str(row.get("product_name","产物"))
	var quality := str(row.get("quality_name",""))
	_yield.text = "可收  %s  ·  %s" % [product,quality] if ready else "眼下没有可收的产物"
	_ui._animal_care.text = "收" + product if ready else ("喂食" if pet else "喂食和抚摸")
	if full:
		_tip.text = "背包放不下，%s会留在这里。" % product
		if not pet and row.get("room_after_pet")==true:
			_tip.text = "先摸摸它，%s产物能在背包里叠放。" % str(row.get("pet_quality_name",""))
		_finished.text = "先去背包里腾一格。"
	elif ready and not pet and row.get("pet_quality") != row.get("quality"):
		_tip.text = "先摸一摸，心情升到 %d，能收%s。" % [_int(row,"pet_mood"),str(row.get("pet_quality_name","更好的产物"))]
		if row.get("room_after_pet")==false: _tip.text = "抚摸后能收%s，但背包还得空一格。" % str(row.get("pet_quality_name","更好的产物"))
	elif ready:
		if fed or row.get("actual_scene")=="overworld":
			_tip.text = "今天只差收走%s了。" % product if pet else "直接收走时，也会摸摸它。"
		else:
			_tip.text = "收走时也会喂它。" if pet else "直接收走时，会一起喂食和抚摸。"
	elif (fed or row.get("actual_scene") == "overworld") and pet:
		_tip.text = "它靠在你身边，安静下来。"
	elif pet:
		_tip.text = "摸过了，别忘了让它吃饱。"
	elif row.get("actual_scene") == "overworld":
		_tip.text = "草地上有吃的，摸摸它就好。"
	elif fed:
		_tip.text = "已经吃饱啦，今天还想让你摸一摸。"
	else:
		_tip.text = "也可以先摸摸它，再喂食。"

func paint() -> void:
	var farm: Dictionary = _ui._as_dict(_ui._animal_page.get("farm"))
	if not _painted and not farm.is_empty():
		_painting.ink(_ui._state,farm)
		_painted = true
	var count: int = _ui._animal_rows.get_child_count()
	_overview(farm,count)
	_detail(_ui._animal_selected,farm,count)
