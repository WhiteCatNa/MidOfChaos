extends Control
## A brass telescope at the existing seat on the dike. The player can
## read a page, travel to the seat or replay a sighting without a timer.
const Scene = preload("res://NightSignals.gd")
const Echo = preload("res://NightEcho.gd")
const OPENING := [
	"看双星之间。方才数过，明明只有两颗。", "白帆轻轻摆了两下。天边拉开了一道细线。",
	"今天的风从东边来。鱼尾一摆，屋脊上有个人影。", "风停了。老松树下的石头披着一层新雪。"]
const TURN := [
	"一束光放下小圆圈，没有一滴水溅进船里。", "它拖着长长的金线，沿月亮的边滑下来。",
	"月亮忽然缺了一角。女巫和一只黑猫正好从那里经过。", "它转过脑袋，露出黄澄澄的两只眼睛。"]
const SHOTS := [[14,63,91],[23,55,78],[32,60,99],[9,62,96]]
const TURN_AT := [30,34,42,20]
const END_AT := [78,69,77,81]
const SOUND_AT := [44,51,81,25]
const SEASONS := ["春","夏","秋","冬"]
const STORIES := ["多出来的灯","星子落进菜畦","屋顶的来信","换班的守夜人"]
const ENDINGS := [
	"船上的人把灯举了两下。天上的客人也举起一只小小的手。",
	"屋顶亮起了第二扇窗。明早菜畦里，会不会长出一颗星星？",
	"女巫替谁捎来了信？信封上有一小片鱼鳞，和半枚猫爪印。",
	"外婆说，石猫头鹰每晚都来替灯塔看一会儿海。今晚轮到我了。"]
const LOG := ["天外的灯","陨石","女巫","石猫头鹰"]
const BRASS := Color("f6c971")
const PAPER := Color("fff3d9")
const TINT := Color("95d8cb")
const MIST := Color("c5d9db")
const INK := Color("112137")
const DECK := Color("19354b")
const DARK := Color("100f20")
const SAND := Color("ad7947")
const PLATE := Rect2(32,76,1152,432)
const BEARINGS := Scene.POINTS
enum Mode { BOOK, LOOK, MEMORY }

var source: Dictionary
var from_journal := false
var page := 0
var stage := Mode.BOOK
var bearing := -1
var clue: Dictionary
var _ui: CanvasLayer
var _sky := Scene.new()
var _photo: ImageTexture
var _plate: TextureRect
var _marker: Control
var _tabs: Array[Button]=[]
var _buttons: Array[Button]=[]
var _primary: Button
var _turn: Button
var _guide: Button
var _motion: Button
var _exit: Button
var _counter: Label
var _heading: Label
var _line: Label
var _action: Label
var _help: Label
var _echo: AudioStreamPlayer
var _beat:=-1
var _still_at:=1
var _allow_sound:=false
var _clock:=0.
var _last:=-1
var _static:=false
var _keys:=false
var _directed:=false
var _miss:=false
var _new:=false
var _closed:=false
var _choosing:=false

func _draw()->void:
	draw_rect(Rect2(3,5,1210,675),DARK)
	draw_rect(Rect2(4,1,1208,674),SAND)
	draw_rect(Rect2(7,4,1202,668),INK)
	draw_rect(Rect2(14,10,1188,656),DECK)
	draw_rect(Rect2(21,68,1174,448),DARK)
	draw_rect(Rect2(27,71,1162,442),SAND,false,2.)
	draw_rect(Rect2(27,71,1162,442),Color("654337"),false,1.)
	draw_rect(Rect2(32,568,1152,1),Color("5b7180"))
	draw_rect(Rect2(32,528,214,31),INK)
	draw_rect(Rect2(32,528,3,31),TINT if stage==Mode.MEMORY else BRASS)
	for x:int in [15,1200]:
		for y:int in [13,663]:
			draw_rect(Rect2(x-4,y-4,8,8),INK)
			draw_rect(Rect2(x-3,y-3,6,6),BRASS)
			draw_rect(Rect2(x-2,y-1,4,2),SAND)

func _text(s:String,x:int,y:int,width:int,height:int,ink:Color,fs:int,center:=false) -> Label:
	var l:Label=_ui._label(s,fs,ink)
	_ui._body_copy(l,fs)
	l.clip_text=true
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ui._place(l,self,Vector2(x,y),Vector2(width,height))
	return l

func _button(text:String,x:int,y:int,width:int,cb:Callable,hot:=false) -> Button:
	var btn:Button=_ui._button(text,cb)
	_ui._body_copy(btn,18)
	btn.add_theme_stylebox_override("normal",_ui._box(Color("915635") if hot else INK,BRASS if hot else Color("628795"),2))
	btn.add_theme_stylebox_override("hover",_ui._box(Color("276058"),TINT,2))
	btn.add_theme_stylebox_override("pressed",_ui._box(INK,BRASS,2))
	btn.add_theme_stylebox_override("focus",_ui._box(Color.TRANSPARENT,PAPER,2))
	for st:String in ["font_color","font_focus_color","font_pressed_color","font_hover_color"]:
		btn.add_theme_color_override(st,PAPER)
	btn.add_theme_color_override("font_disabled_color",MIST)
	_ui._place(btn,self,Vector2(x,y),Vector2(width,48))
	_buttons.append(btn)
	return btn

func setup(ui:CanvasLayer,data:Dictionary,journal:bool,quiet:bool)->void:
	_ui=ui
	source=data
	from_journal=journal
	_static=quiet
	name="NightLookout"
	theme=ui._theme
	_echo=Echo.new()
	add_child(_echo)
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	_text("堤上的望远镜",33,16,188,45,PAPER,27)
	_counter=_text("",222,18,96,42,TINT,18)
	for i:int in 4:
		_tabs.append(_button("",323+i*142,15,132,_choose.bind(i)))
	_motion=_button("",920,15,147,_stop)
	_exit=_button("返回  ×",1079,15,104,_close)
	_plate=TextureRect.new()
	_plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_plate.stretch_mode=TextureRect.STRETCH_SCALE
	_plate.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.mouse_filter=Control.MOUSE_FILTER_STOP
	ui._place(_plate,self,PLATE.position,PLATE.size)
	_plate.gui_input.connect(_pointer)
	_marker=Control.new()
	_marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui._place(_marker,self,PLATE.position,PLATE.size)
	_marker.clip_contents=true
	_marker.draw.connect(_finder)
	_heading=_text("",37,521,206,44,BRASS,20,true)
	_line=_text("",263,518,920,48,PAPER,24)
	_action=_text("",34,572,1148,32,TINT,20)
	_help=_text("",34,605,676,52,MIST,18)
	_turn=_button("翻页",715,607,195,_alternate)
	_guide=_button("F  指给我看",715,607,195,_assist)
	_primary=_button("",925,607,258,_activate,true)
	var initial:int=int(data.season)
	if source.pages[initial].recorded:
		for i:int in 4:
			if source.pages[i].season_open and not source.pages[i].recorded:
				initial=i
				break
	_choose(initial)
	if not journal and _available() and not _recorded():_activate()

func _recorded()->bool:
	return source.pages[page].recorded

func _available()->bool:
	return source.pages[page].season_open and source.evening and source.at_seat

func _choose(index:int)->void:
	if _closed or index<0 or index>=4:return
	if stage==Mode.LOOK:
		if index==page:return
		_ui.command.emit("night_end",{})
	page=index
	_echo.stop()
	_allow_sound=false
	_beat=-1
	_still_at=1
	_clock=0.
	_new=false
	stage=Mode.MEMORY if _recorded() else Mode.BOOK
	clue={}
	bearing=-1
	_miss=false
	_directed=false
	_keys=false
	_update()

func _reset()->void:
	if stage!=Mode.LOOK:return
	_ui.command.emit("night_end",{})
	stage=Mode.BOOK
	clue={}
	_keys=false
	bearing=-1
	_update()

func _close()->void:
	if _closed:return
	_closed=true
	_echo.stop()
	set_process(false)
	_ui.command.emit("night_close",{"journal":from_journal})

func _stop()->void:
	if stage==Mode.MEMORY:
		if _static:
			_clock=float(SHOTS[page][_still_at])/Scene.FPS
		else:
			_echo.stop()
			_still_at=1
			_allow_sound=false
	_static=not _static
	_ui.night_still=_static
	_update()

func _alternate()->void:
	if stage==Mode.LOOK:return
	if stage==Mode.MEMORY:
		if _static:_step_still(1)
		else:_choose((page+1)%4)
		return
	_ui.command.emit("night_close",{"journal":true})

func _activate()->void:
	if _closed or _choosing:return
	if stage==Mode.LOOK:
		if bearing<0:_move(0)
		else:_aim(bearing)
		return
	if stage==Mode.MEMORY:
		_static=false
		_echo.stop()
		_allow_sound=true
		_ui.night_still=false
		_clock=0.
		_update()
		return
	if not source.pages[page].season_open:_choose(int(source.season))
	elif _available():
		_ui.command.emit("night_begin",{"page":page})
	elif not source.outdoors or source.at_seat:
		_close()
	else:
		_ui.command.emit("night_walk",{})

func _stopwatch()->int:
	if _static:return int(SHOTS[page][_still_at]) if stage==Mode.MEMORY else 21
	return posmod(int(_clock*Scene.FPS),Scene.LOOP)

func _step_still(direction:int)->void:
	_still_at=posmod(_still_at+direction,3)
	_display()

func _line_at(f:int)->void:
	var beat:=int(f>=TURN_AT[page])+int(f>=END_AT[page])
	if _static:beat=_still_at
	if _beat!=beat:
		_beat=beat
		_line.text=[OPENING,TURN,ENDINGS][beat][page]
		if _static:_help.text="← → 逐幕看    ·    第 %d 幕 / 3    ·    P 继续    ·    Esc 返回"%(beat+1)
	if _allow_sound and not _static and f>=SOUND_AT[page]:
		# Announce the discovery once. Passive animation loops and
		# turning pages in the album never replay sound or rewards.
		_allow_sound=false
		_echo.cue(3+page)

func _display()->void:
	var f:=_stopwatch()
	if _last==f:return
	_last=f
	if stage==Mode.MEMORY:_line_at(f)
	var frame:=_sky.paint(page,f,stage==Mode.MEMORY)
	if not _photo:
		_photo=ImageTexture.create_from_image(frame)
		_plate.texture=_photo
	else:_photo.update(frame)

func _process(dt:float)->void:
	if _closed or _static:return
	_clock=fmod(_clock+minf(dt,.1),12.)
	_display()

func _update()->void:
	var filled:=0
	for i:int in 4:
		var row:Dictionary=source.pages[i]
		var open:bool=row.season_open
		var selected:=page==i
		var status: String="已见" if row.recorded else ("可寻" if open else "未到")
		if row.recorded:filled+=1
		_tabs[i].text="%d  %s · %s"%[i+1,SEASONS[i],status]
		_tabs[i].add_theme_stylebox_override("normal",_ui._box(Color("24605f") if selected else INK,BRASS if selected else Color("64818c"),3 if selected else 1))
		_tabs[i].add_theme_color_override("font_color",PAPER if selected or open else MIST)
		_tabs[i].tooltip_text=STORIES[i]+("，按数字键可翻到这一页" if open else "，到这一季就可以找")
	_counter.text="已见 %d / 4"%filled
	_motion.text="P  继续" if _static else ("P  定格奇遇" if stage==Mode.MEMORY else "P  停一停")
	_motion.tooltip_text="让画面安静下来。找地标没有时间限制。"
	_exit.text="收镜  ×" if from_journal else "返回  ×"
	_turn.visible=stage!=Mode.LOOK
	_guide.visible=stage==Mode.LOOK
	_plate.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if stage==Mode.LOOK else Control.CURSOR_ARROW
	_action.add_theme_color_override("font_color",TINT)
	_heading.add_theme_color_override("font_color",TINT if stage==Mode.MEMORY else BRASS)
	_heading.text=SEASONS[page]+"  ·  "+STORIES[page]
	match stage:
		Mode.BOOK:
			_turn.text="J  回到手账" if from_journal else "J  翻开手账"
			_line.text=["外婆说，灯塔有时候能收到回信。","屋瓦上藏着一块会发光的石头。","有人替秋风送信，信封上没有邮票。","堤头那块石头，每晚都会换个方向。"][page]
			var opens:=str(SEASONS[page])
			var hour:=int(source.start_minute)/60
			_action.text="每晚 %02d:00 到午夜，去海堤按 E 坐下，再按 Y 架好镜子。照外婆的三句话找风景。"%hour
			if not source.pages[page].season_open:
				_action.text=opens+"天到了才能接着找。前面几季的线索都会留下，哪天想来都行。"
				_primary.text="E  翻回当季"
			elif not source.outdoors:
				_action.text="先走到村子里，再按 Y 给你指路。晚上 %02d:00 到午夜，坐在海堤上看。"%hour
				_primary.text="E  收起望远镜"
			elif source.at_seat and not source.evening:
				_action.text="座位找对了。现在是 %02d:%02d，晚上 %02d:00 到午夜才看得清，先去逛逛吧。"%[int(source.minute)/60,int(source.minute)%60,hour]
				_primary.text="E  继续看海"
			elif source.at_seat:
				_action.text="镜子架好了。想从哪一季开始，就翻到那一页。"
				_primary.text="E  开始找"
			else:
				_primary.text="E  带我去海堤"
				if source.evening:_action.text="现在可以出发。到海堤后按 E 坐下，再按 Y 架好镜子。"
			_help.text="1 至 4 翻页   ·   Y 收镜   ·   每季多一页，过季还能找"
		Mode.LOOK:
			_heading.text="%s  ·  第 %d 句 / 3"%[SEASONS[page],clue.step+1]
			_line.text=clue.clue
			_help.text="← → 移动镜头   ·   E 看一看   ·   也可以直接点景物"
			_status()
		Mode.MEMORY:
			_turn.text="下一幕  →" if _static else "下一页  →"
			_primary.text="E  再看一次"
			_beat=-1
			var detail: String=["星星正向帆船挥手。","再看红瓦上原本暗着的那扇窗。","谁的两只眼睛，正从后座的小篮子里往外瞧？","它转过头来，雪粒就从肩上滚下去了。"][page]
			if page==1 and source.pending_shard:detail="竹筐满了，棱镜碎片留在家里手账旁。腾一格，回家再领。"
			elif page==1 and _new:detail="拾到一枚棱镜碎片。再看红瓦上原本暗着的那扇窗。"
			_action.text=("今夜初见" if _new else "旧日回望")+"  ·  "+LOG[page]+"     "+detail
			_help.text="1 至 4 翻页   ·   已见的夜景随时能看   ·   Esc 返回"
	_last=-1
	_display()
	_marker.queue_redraw()
	queue_redraw()

func _status()->void:
	var label:String=Scene.LABELS[bearing] if bearing>=0 else ""
	_guide.text="F  收起指引" if _directed else "F  指给我看"
	_primary.text="E  看"+label
	if _miss:
		_action.text="这里是"+label+"，再想想外婆说的那句话。想要一点帮助就按 F。"
		_action.add_theme_color_override("font_color",BRASS)
	elif _directed:
		_action.text="外婆指的是"+str(Scene.LABELS[clue.hint])+"。按 E 仔细看。" if bearing==clue.hint else "外婆指的是"+str(Scene.LABELS[clue.hint])+"。试着把镜头移过去。"
		_action.add_theme_color_override("font_color",BRASS)
	else:
		_action.text="镜头正对着"+label+"。"+("前一句找到了，接着看下一处。" if clue.step else "不必赶时间，看错了也没关系。")
		_action.add_theme_color_override("font_color",TINT)
	_marker.queue_redraw()

func _move(to:int)->void:
	if stage!=Mode.LOOK:return
	bearing=posmod(to,BEARINGS.size())
	_miss=false
	_keys=false
	_status()

func _assist()->void:
	if stage!=Mode.LOOK:return
	_directed=not _directed
	_move(clue.hint if _directed else bearing)

func _aim(index:int)->void:
	if stage!=Mode.LOOK or _choosing or _closed:return
	_move(index)
	_choosing=true
	_ui.command.emit("night_look",{"token":clue.token,"step":clue.step,"bearing":bearing})
	_choosing=false

func receive(reply:Dictionary)->void:
	if _closed:return
	if reply.get("code")=="miss":
		_miss=true
		_status()
		return
	if reply.get("ok")!=true:
		stage=Mode.BOOK
		_update()
		_action.text=reply.get("message","请收起镜子，再试一次。")
		return
	_directed=false
	_keys=false
	_miss=false
	if reply.get("code")=="seen":
		source=reply.book
		stage=Mode.MEMORY
		_still_at=1
		_allow_sound=not _static
		_echo.cue(2)
		_new=true
		_clock=0.
		clue={}
	else:
		stage=Mode.LOOK
		clue=reply
		if reply.step==0:bearing=0
		elif reply.step in [1,2]:_echo.cue(reply.step-1)
	_update()

func _finder()->void:
	if stage!=Mode.LOOK or bearing<0:return
	var center:=Vector2(BEARINGS[bearing])*4.+Vector2(2.,2.)
	var shades: Array=[DARK, TINT if _directed and bearing==clue.hint else BRASS]
	var radius:=69 if bearing in [0,1,2,4,6] else 56
	for i:int in 2:
		var width:=7-4*i
		var dye:Color=shades[i]
		for quadrant:int in 4:
			var theta:=TAU*.25*quadrant
			_marker.draw_arc(center,radius,theta+.14,theta+PI*.5-.14,14,dye,width,false)
			var normal:=Vector2.RIGHT.rotated(theta)
			_marker.draw_line(center+normal*(radius-12),center+normal*(radius+6),dye,width,false)
	for i:int in 3:
		var rect:=Rect2(center+Vector2(-13.+i*10.,radius-3.),Vector2(7,7))
		_marker.draw_rect(rect.grow(2),DARK)
		_marker.draw_rect(rect,TINT if i<clue.step else BRASS if i==clue.step else DECK)

func _pick(pt:Vector2)->int:
	var where:=pt/4.-Vector2(.5,.5)
	var index:=-1
	var min_d:=1.1
	const AREAS := [Vector2(23,26),Vector2(12,29),Vector2(19,19),Vector2(14,13),
		Vector2(20,20),Vector2(13,17),Vector2(25,20),Vector2(19,15)]
	for i:int in 8:
		var d:float=((where-Vector2(BEARINGS[i]))/AREAS[i]).length_squared()
		if d<min_d:
			index=i
			min_d=d
	return index

func _pointer(e:InputEvent)->void:
	if _closed:return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
		if stage==Mode.LOOK:_reset()
		else:_close()
		return
	if stage!=Mode.LOOK:return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var target:=_pick(e.position)
		if target<0:
			if e is InputEventMouseButton and e.pressed:
				_action.text="这里看不太清楚。把镜头移到天上或岸边，找找外婆说的地方。"
			return
		if e is InputEventMouseMotion and target!=bearing:_move(target)
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:_aim(target)

func handle(key:int,reverse:bool)->void:
	if _closed:return
	if key==KEY_TAB:
		_keys=true
		_ui._cycle_focus(_buttons,reverse)
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and _keys:
		var current:=get_viewport().gui_get_focus_owner() as Button
		if is_instance_valid(current) and _buttons.has(current) and current.visible and not current.disabled:
			current.pressed.emit()
			return
	_keys=false
	if key>=KEY_1 and key<=KEY_4:
		_choose(key-KEY_1)
		return
	match key:
		KEY_P:_stop()
		KEY_ESCAPE:
			if stage==Mode.LOOK:_reset()
			else:_close()
		KEY_Y:_close()
		KEY_J:_ui.command.emit("night_close",{"journal":true})
		KEY_F:_assist()
		KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_activate()
		KEY_LEFT,KEY_A,KEY_UP,KEY_W:
			if stage==Mode.MEMORY and _static:_step_still(-1)
			elif stage==Mode.LOOK:_move(bearing-1)
			else:_choose(posmod(page-1,4))
		KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S:
			if stage==Mode.MEMORY and _static:_step_still(1)
			elif stage==Mode.LOOK:_move(bearing+1)
			else:_choose((page+1)%4)
