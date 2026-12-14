extends Control
## A local family album. An illustration is always labelled as an example.
## Only an actual crop saved through the finder can fill one of the spaces.
const Prints = preload("res://AnimalPrints.gd")
const Study = preload("res://PocketStudy.gd")
const Moment = Prints.Moment
const INK := Color("293d47")
const TEA := Color("723f28")
const JADE := Color("16514f")
const MARGINS := Color("fff4d7")
const NOTES := [
	"你小时候在门口撒米，白鸡总要留一粒。你蹲着看了好久，后来捡起那一粒，郑重地放进我的手里。",
	"那年水塘结薄冰，鸭子试了两步，滑出老远。你怕它摔疼，它倒转过身去，排好脚，又滑了一回。",
	"挤完奶，我常把小凳子倒扣在墙脚。你把它翻过来，挨着牛坐好。你说，谁都走了，它找谁聊天呢。",
	"门边的矮篱笆是我补的。山羊吃够了那边的草，又从缝里把胡子递过来，给我量了量缝有多宽。",
	"我缝棕色的扣子，棕鸡就在脚边走来走去。我一抬手，它跟着歪一次头。那件衬衫呀，故意多缝了一颗。",
	"停电那晚，你指着鸡舍说还有两点红灯。灯一眨，走近了，轻轻啄掉你鞋尖上粘着的麦子。",
	"你把贝壳贴在兔子的长耳朵旁，问它听没听见海。我也凑近去听。沙沙的，是它在吃你的草帽。",
	"剪下的第一团毛，我给你织了条围巾。你嫌短。第二天我在羊脖子上找到了，正好绕一圈。",
	"下过雨，你和小猪一人守着一个泥坑。它拱出一颗松露，你挖出一枚蓝扣子。我的旧褂子终于配齐了。",
	"从前我总说山上住着恐龙，晚上踩得地板咚咚响。你看，如今真有一只了。睡起觉来，倒比谁都轻。"
]
const CLUES := [
	"白天看它自己歪头、探身，或到草地找食。取景时按 F，等到小动作就会定格。",
	"白天先摸摸它或照料一次。取景时按空格唤它，等它认出你再拍。",
	"晚上 21:00 后回到棚里。等它慢慢合上眼睛，连耳朵也安静下来。",
	"平常的神情也值得留下。直接按回车就能拍，不必等一个特别的姿势。"
]
var nearby: Dictionary
var direct := false
var store: RefCounted
var _ui: CanvasLayer
var _frames := Prints.Frames.new()
var _study := Study.new()
var _kind := 0
var _moment := 0
var _index := 0
var _newest := ""
var _actions: Array[Button] = []
var _flock: Array[Button] = []
var _slots: Array[Button] = []
var _marks: Array[Label] = []
var _image: TextureRect
var _caption: Label
var _name: Label
var _advice: Label
var _memory: Label
var _title: Label
var _back: Button
var _again: Button
var _large: Button
var _older: Button
var _newer: Button
var _which: Label
var _shade: ColorRect
var _full: TextureRect
var _reduce: Button
var _prior: Control

func _sheet(x:int,y:int,w:int,h:int,style: StyleBox) -> void:
	var edge := Panel.new()
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel",style)
	_ui._place(edge,self,Vector2(x,y),Vector2(w,h))

func _label(text:String,x:int,y:int,w:int,h:int,ink:Color,fs:int=18,centre:=false,flow:=false) -> Label:
	var l: Label = _ui._label(text,fs,ink)
	_ui._body_copy(l,fs)
	if centre: l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if flow: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_ui._place(l,self,Vector2(x,y),Vector2(w,h))
	return l

func _button(text:String,x:int,y:int,w:int,h:int,fn:Callable,fs:=18) -> Button:
	var b: Button=_ui._button(text,fn)
	_ui._body_copy(b,fs)
	_ui._place(b,self,Vector2(x,y),Vector2(w,h))
	_actions.append(b)
	return b

func _picture(parent: Control, x:int, y:int, w:int, h:int) -> TextureRect:
	var pic := TextureRect.new()
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_ui._place(pic,parent,Vector2(x,y),Vector2(w,h))
	return pic

func bind(ui: CanvasLayer, panel: Control, rolls: RefCounted, who: Dictionary, developed: Dictionary, from_world := false) -> void:
	_ui=ui
	nearby=who
	direct=from_world
	store=rolls
	_newest=str(developed.get("name",""))
	name="PastureAlbum"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ui._place(self,panel,Vector2.ZERO,Vector2(1120,664))
	var counter: Label=_ui._header_pill(panel,Vector2(860,20),"已拍  %d / 30"%store.total(),17,ui.INK,ui.WOOD)
	_ui._body_copy(counter,17)
	for n: int in 10:
		var k: int=Prints.ORDER[n]
		var x:=20+n*109
		var tab := _button("",x,100,100,79,_choose.bind(k),16)
		_flock.append(tab)
		var portrait:=_picture(tab,13,5,74,40)
		portrait.texture=_frames.texture(k,Prints.Pose.WATCH)
		var tag := _label(Prints.NAMES[k],x+3,142,94,27,INK,17,true)
		_marks.append(tag)
		for i: int in 3:
			var dash := ColorRect.new()
			dash.color=Color("b5e997") if not store.exposures(k,i).is_empty() else Color("895844")
			dash.mouse_filter=Control.MOUSE_FILTER_IGNORE
			_ui._place(dash,tab,Vector2(23+i*19,69),Vector2(16,4))
		tab.tooltip_text=Prints.NAMES[k]+"  ·  "+str(store.stamps(k))+" / 3"
		tab.accessibility_name=tab.tooltip_text
	_sheet(19,189,561,410,_ui._box(MARGINS,ui.WOOD,3))
	_image=_picture(self,29,199,540,360)
	_image.mouse_filter=Control.MOUSE_FILTER_STOP
	_image.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_image.gui_input.connect(_print_tapped)
	_caption=_label("",32,560,535,35,TEA,17,true)
	for i: int in 4:
		var b:=_button(Prints.TITLES[i],600+126*i,189,120,52,_choose_moment.bind(i),18)
		_slots.append(b)
	_name=_label("",601,251,496,34,JADE,22)
	_advice=_label("",601,286,496,63,INK,18,false,true)
	_sheet(598,365,502,166,_ui._box(MARGINS,ui.WOOD,2))
	_title=_label("",617,375,460,32,TEA,20)
	_memory=_label("",617,412,462,103,INK,19,false,true)
	_older=_button("上一张",600,545,117,48,_turn.bind(1),17)
	_which=_label("",721,544,124,48,TEA,17,true)
	_newer=_button("下一张",849,545,117,48,_turn.bind(-1),17)
	_large=_button("Z   放大",980,545,118,48,_enlarge,18)
	_older.tooltip_text="往前翻一张  ·  Page Up"
	_newer.tooltip_text="往后翻一张  ·  Page Down"
	_back=_button("Esc   合上相册" if direct else "Esc   返回手记",19,606,225,48,ui._album_back,18)
	var help := "本机各存档共用   ·   回村后按 G 重看，Shift + V 打开文件夹"
	if direct: help="本机各存档共用    ·    拍照时先走近动物，再按 H 打开手记"
	_label(help,245,606,621,48,TEA,17,true)
	_again=_button("V   再拍一张",870,606,230,48,_repeat,18)
	_detail_layer()
	_kind=clampi(int(nearby.get("kind",0)),0,9)
	if nearby.is_empty():
		var latest := ""
		for kind: int in Prints.ORDER:
			for slot: int in 4:
				var stack: Array=store.exposures(kind,slot)
				if not stack.is_empty() and stack[0].name>latest:
					latest=stack[0].name
					_kind=kind
					_moment=slot
	if not nearby.is_empty(): _moment=int(developed.get("moment",_first(_kind)))
	if not _newest.is_empty():
		_index=maxi(0,store.exposures(_kind,_moment).find(developed))
	_update()
	if _again.disabled: _back.grab_focus()
	else: _again.grab_focus()

func _detail_layer() -> void:
	_shade=ColorRect.new()
	_shade.color=Color("081b23f7")
	_shade.visible=false
	_shade.mouse_filter=Control.MOUSE_FILTER_STOP
	_ui._place(_shade,self,Vector2(-80,-28),Vector2(1280,720))
	_full=_picture(_shade,130,20,1020,680)
	_full.mouse_filter=Control.MOUSE_FILTER_STOP
	_full.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_full.gui_input.connect(_print_tapped)
	_reduce=_ui._button("缩回",_shrink)
	_ui._body_copy(_reduce,18)
	_ui._place(_reduce,_shade,Vector2(1160,22),Vector2(100,48))

func _print_tapped(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		if _shade.visible: _shrink()
		else: _enlarge()

func _enlarge() -> void:
	if _large.disabled or _shade.visible: return
	_prior=get_viewport().gui_get_focus_owner()
	_shade.visible=true
	_full.texture=_image.texture
	_reduce.grab_focus()

func _shrink() -> void:
	_shade.visible=false
	_full.texture=null
	if is_instance_valid(_prior) and _prior.is_visible_in_tree(): _prior.grab_focus()
	else: _large.grab_focus()

func _first(k: int) -> int:
	for i: int in 4:
		if not store.exposures(k,i).is_empty(): return i
	return 0

func _choose(k:int) -> void:
	_kind=k
	_moment=_first(k)
	_index=0
	_update()

func _choose_moment(i:int) -> void:
	_moment=i
	_index=0
	_update()

func _turn(n:int) -> void:
	var count: int=store.exposures(_kind,_moment).size()
	if count<2: return
	_index=posmod(_index+n,count)
	_update()

func _repeat() -> void:
	if not _again.disabled: _ui.command.emit("animal_lens",{})

func _style(b:Button, selected:bool) -> void:
	for part: String in ["normal","hover","pressed"]:
		var skin := "primary" if selected else "key"
		if part=="hover": skin+="_glow"
		b.add_theme_stylebox_override(part,_ui._island.frame(skin,6,3))
	for part: String in ["font_color","font_focus_color","font_pressed_color","font_hover_color"]:
		b.add_theme_color_override(part,MARGINS if selected else INK)

func _update() -> void:
	for i:int in 10:
		var selected: bool=_kind==Prints.ORDER[i]
		_style(_flock[i],selected)
		_marks[i].add_theme_color_override("font_color",MARGINS if selected else INK)
	for i:int in 4:
		var occupied: bool=not store.exposures(_kind,i).is_empty()
		_slots[i].text=Prints.TITLES[i]+("  ●" if occupied else "")
		_style(_slots[i],i==_moment)
	var pile: Array=store.exposures(_kind,_moment)
	_index=clampi(_index,0,maxi(0,pile.size()-1))
	var photo: Dictionary = {} if pile.is_empty() else pile[_index]
	var raw: Image = store.image(photo) if not photo.is_empty() else null
	var animal: String=Prints.NAMES[_kind]
	var title: String=Prints.TITLES[_moment]
	if raw:
		_image.texture=ImageTexture.create_from_image(raw)
		_caption.text=Prints.date(photo)+"  ·  "+Prints.caption(_kind,photo.pose)
		_name.text=animal+"  ·  "+title+("    已存入相册" if photo.name==_newest else "")
	else:
		_image.texture=_study.sample(_frames,_kind,_moment)
		_caption.text="画样  ·  "+("照片无法读取" if not photo.is_empty() else "等你来拍")
		_name.text=animal+"  ·  "+title
	_advice.text=CLUES[_moment]
	var count: int=store.stamps(_kind)
	_title.text="外婆的小笺  ·  "+animal if count==3 else "外婆的小笺      %d / 3"%count
	if count==3: _memory.text=NOTES[_kind]
	else:
		var missing := PackedStringArray()
		for i: int in 3:
			if store.exposures(_kind,i).is_empty(): missing.append(Prints.TITLES[i])
		_memory.text="还想看看%s的「%s」。\n不急，哪天遇上了再拍给我。" % [animal,"」「".join(missing)]
	_which.text="%d / %d"%[pile.size()-_index,pile.size()] if not pile.is_empty() else "还没拍"
	_older.disabled=pile.size()<2
	_newer.disabled=pile.size()<2
	_again.disabled=nearby.get("kind")!=_kind or nearby.get("incubating")!=false
	_again.text=("走近"+animal+"再拍") if _again.disabled else ("V   再拍一张" if raw else "V   给它拍照")
	if direct: _again.text="H 手记里按 V 拍照"

func handle(code:int, backwards:bool) -> void:
	if _shade.visible:
		if code in [KEY_ESCAPE,KEY_H,KEY_G,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_Z]: _shrink()
		elif code in [KEY_LEFT,KEY_RIGHT,KEY_PAGEUP,KEY_PAGEDOWN]:
			_turn(1 if code in [KEY_LEFT,KEY_PAGEUP] else -1)
			_full.texture=_image.texture
		return
	match code:
		KEY_ESCAPE,KEY_G: _ui._album_back()
		KEY_H: _ui.close_modal()
		KEY_TAB: _ui._cycle_focus(_actions,backwards)
		KEY_LEFT,KEY_RIGHT:
			var i:=posmod(Prints.ORDER.find(_kind)+(-1 if code==KEY_LEFT else 1),10)
			_choose(Prints.ORDER[i])
			_flock[i].grab_focus()
		KEY_UP,KEY_DOWN:
			_choose_moment(posmod(_moment+(-1 if code==KEY_UP else 1),4))
			_slots[_moment].grab_focus()
		KEY_PAGEUP: _turn(1)
		KEY_PAGEDOWN: _turn(-1)
		KEY_Z: _enlarge()
		KEY_V:
			if not backwards: _repeat()
		KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _ui._activate_focused_button(_actions)
