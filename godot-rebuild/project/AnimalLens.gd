extends Control
## A real 3:2 crop of the game world. Its camera belongs only to this
## exposure. The normal camera keeps its tracking, constraints and scale.
const Prints = preload("res://AnimalPrints.gd")
const Pose = Prints.Pose
const Moment = Prints.Moment
const BASE := Vector2(1280.,720.)
const PRINT := Rect2(235,90,810,540)
const BRASS := Color("ffd389")
const PAPER := Color("fff1d3")
const SOFT := Color("bcd9d0")
const LIME := Color("caf096")
const PLATE := Color("102932")
const GLASS := Color("08171de5")
const POWERS := [16,24,32,40]
const PRINT_LIGHT := preload("res://shaders/animal_print.gdshader")
var _plate: ColorRect
var _glass: ShaderMaterial
var _backing: BackBufferCopy
var _lighting: Button
var _max_z := 2
var _by_tab := false
var game: Node2D
var subject: Dictionary
var _stage: RefCounted
var _ui: CanvasLayer
var _camera: Camera2D
var _z := 1
var _pan := Vector2.ZERO
var _ready_at := Vector2.INF
var _zoom_at := 0.
var _support := Vector2.ZERO
var _film := PRINT
var _surface := Vector2i.ZERO
var _crop := Rect2i()
var _shutter_area := Rect2i()
var _step := -1
var _cue := -1
var _night := false
var _recorded := [false,false,false]
var _stamp: Array[Label] = []
var _line: Label
var _tip: Label
var _now: Label
var _power: Label
var _freeze: Button
var _wait: Button
var _call: Button
var _out: Button
var _in: Button
var _shoot: Button
var _buttons: Array[Button] = []
var _arrows := {}
var _frozen := false
var _next := -1
var _ended := false
var _panning := false
var _last_mouse := Vector2.ZERO

func _label(text: String, x: int, y: int, w: int, h: int, size_px: int, tint: Color, centred := true) -> Label:
	var l: Label = _ui._label(text,size_px,tint)
	_ui._body_copy(l,size_px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ui._place(l,self,Vector2(x,y),Vector2(w,h))
	return l

func _button(text: String, x: int, y: int, w: int, fn: Callable, hot := false, fs := 18) -> Button:
	var b: Button = _ui._button(text,fn,hot)
	_ui._body_copy(b,fs)
	_ui._place(b,self,Vector2(x,y),Vector2(w,50))
	_buttons.append(b)
	return b

func open(owner_game: Node2D, row: Dictionary, prints: RefCounted) -> void:
	game=owner_game
	_ui=game.ui
	_stage=game.world_view._herd_stage
	subject=row
	_night=_stage._night
	name="AnimalLens"
	theme=_ui._theme
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	# Keep light on the photograph when the guides are removed.
	_backing=BackBufferCopy.new()
	_backing.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	_ui.add_child(_backing)
	_glass=ShaderMaterial.new()
	_glass.shader=PRINT_LIGHT
	_glass.set_shader_parameter("darkness",1. if _night else (.34 if _stage._scene!="overworld" else .04))
	_glass.set_shader_parameter("side",1. if subject.index%2==0 else -1.)
	_plate=ColorRect.new()
	_plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_plate.material=_glass
	_ui.add_child(_plate)
	_ui.add_child(self)
	size=BASE
	_camera=Camera2D.new()
	_camera.name="PasturePortrait"
	_camera.position_smoothing_enabled=false
	game.add_child(_camera)
	_camera.make_current()
	game.world_view.portrait_mode(true)
	var kind: int=subject.kind
	_label(Prints.NAMES[kind],22,26,192,44,30,PAPER)
	_label("牧 场 留 影",240,22,260,48,24,BRASS,false)
	_now=_label("",458,20,364,52,24,LIME)
	_label(str(game.state.get("clock","")),823,22,219,48,19,SOFT)
	_button("Esc   返回手记",1074,22,183,_back)
	_label("这一页",19,119,194,33,19,SOFT)
	for i: int in 3:
		_recorded[i]=not prints.exposures(kind,i).is_empty()
		_stamp.append(_label("",20,171+i*58,193,44,21,PAPER))
	_label("轻一点" if _night else "F  等一个小动作",21,382,192,34,19,BRASS)
	_label("让它安心睡吧" if _night else "等到就会定格",21,418,192,32,17,SOFT)
	_label("时间暂停",21,527,192,33,18,SOFT)
	_label("不消耗体力",21,561,192,30,17,SOFT)
	_power=_label("",1065,118,194,38,21,PAPER)
	_out=_button("−",1080,170,76,_zoom.bind(-1),false,23)
	_in=_button("＋",1167,170,76,_zoom.bind(1),false,23)
	_label("滚轮  或  ＋ −",1064,222,196,32,17,SOFT)
	_lighting=_button("L   关补光",1077,260,170,_light,false,17)
	_label("移动镜头",1066,322,193,34,20,PAPER)
	for entry: Array in [
			["↑",1134,369,Vector2.UP],["←",1070,425,Vector2.LEFT],
			["→",1198,425,Vector2.RIGHT],["↓",1134,481,Vector2.DOWN]]:
		var b := _button(entry[0],entry[1],entry[2],56,_nudge.bind(entry[3]),false,21)
		_arrows[entry[3]]=b
	var reset := _button("中",1134,425,56,_center)
	reset.tooltip_text="重回中间  ·  R"
	_label("方向键  ·  R 居中",1055,551,214,40,17,SOFT)
	_freeze=_button("P   定格",22,650,190,_toggle)
	_wait=_button("F   等小动作",235,650,210,_wait_for)
	_call=_button("空格   唤一声",456,650,210,_whistle)
	_line=_label("",678,651,354,48,17,PAPER)
	_shoot=_button("回车   拍下",1054,650,203,_take,true,20)
	_shoot.tooltip_text="按回车拍照，鼠标拖动构图，右键返回"
	_tip=_label("",20,461,196,44,16,BRASS)
	_ui.set_viewfinder(true,false)
	_compose()
	_refit()
	advance()
	_shoot.grab_focus()

func _light() -> void:
	_plate.visible=not _plate.visible
	_backing.visible=_plate.visible
	_lighting.text="L   关补光" if _plate.visible else "L   开补光"

# One composition decision on entry. Do not chase a blinking eye or a
# neighbour on every frame. Protect the whole subject box and try to
# keep adjacent faces either wholly in or wholly out of the print.
func _compose() -> void:
	var body: Rect2=_stage.body(subject)
	if not body.has_area(): return
	var small:=body.size.y<12.
	_max_z=3 if small else 2
	var level:=2 if small or _night else 1
	var facing:=1. if Prints.Frames.leans_right(subject.kind,subject.index) else -1.
	var lead := 0. if _night else facing*1.5
	var up := 1. if _night else -.5
	var others:Array[Rect2]=[]
	for a:Dictionary in _stage._rows:
		if a.get("area_id")==subject.area_id and a.get("index")==subject.index: continue
		var b:Rect2=_stage.body(a)
		if b.has_area(): others.append(b.grow(-.5))
	var cost := INF
	# A wider pair makes a better print than a cropped neighbour.
	for z: int in range(0,_max_z+1):
		var radius:=PRINT.size*.5/float(POWERS[z])
		var available:=(radius-body.size*.5-Vector2.ONE).max(Vector2.ZERO)
		var limit:=mini(10,floori(available.x*2.))
		for dx:int in range(-limit,limit+1):
			var wiggle:=Vector2(dx*.5,clampf(up,-available.y,available.y))
			var r:=Rect2(body.get_center()+wiggle-radius,2.*radius)
			var value := absf(wiggle.x-lead)+absf(wiggle.x)*.5+absf(float(z-level))*(6. if z<level else 4.2)
			for other:Rect2 in others:
				var area:=other.intersection(r).get_area()
				if area<=0.: continue
				var share:=area/other.get_area()
				value+=3.+share*3.+(21. if share<.97 else 0.)
			if value<cost:
				cost=value
				_pan=wiggle
				_z=z

static func aperture(pixels: Vector2i) -> Rect2i:
	# One exact 3:2 rectangle for matte, optical pass, and written PNG.
	# Rounding width, height and origin separately loses a row at 75%.
	var cell := floori(minf(pixels.x/BASE.x,pixels.y/BASE.y)*270.+.00001)
	var size_px := Vector2i(3*cell,2*cell)
	return Rect2i((pixels-size_px)/2,size_px)

func _refit() -> void:
	var view := get_viewport()
	var span := view.get_visible_rect().size
	var f := minf(span.x/BASE.x,span.y/BASE.y)
	if not is_finite(f) or f<=0.: return
	var stretch := view.get_stretch_transform().get_scale().abs()
	if stretch.x<=.01 or stretch.y<=.01: return
	var pixels := Vector2i((span*stretch).round())
	var changed := span!=_support or pixels!=_surface
	if changed:
		_support=span
		scale=Vector2.ONE*f
		position=((span-BASE*f)*.5).round()
		_surface=pixels
		_crop=aperture(pixels)
		_plate.position=Vector2(_crop.position)/stretch
		_plate.size=Vector2(_crop.size)/stretch
		_film=Rect2((_plate.position-position)/f,_plate.size/f)
		queue_redraw()
	var z: float=POWERS[_z]
	var feet: Vector2=_stage.feet(subject)
	var sprite: Texture2D=_stage.frames.texture(subject.kind,Pose.WATCH)
	var extents:=Vector2(sprite.get_size())*.25
	# Use an integral number of physical pixels per native half-world unit.
	# Preserve a consistent visual field at odd and fractional window scales.
	var target_zoom := Vector2.ONE*f*z
	if stretch.x>.01 and stretch.y>.01:
		var unit := maxf(1.,roundf(z*f*minf(stretch.x,stretch.y)*.5))
		target_zoom=Vector2.ONE*unit*2./stretch
	var room := (_plate.size*.5/target_zoom-extents-Vector2(.7,.7)).max(Vector2.ZERO)
	_pan=_pan.clamp(-room,room)
	var focus := feet-Vector2(0,extents.y)+_pan
	if stretch.x>.01 and stretch.y>.01:
		focus=(focus*target_zoom*stretch).round()/(target_zoom*stretch)
	if changed or _ready_at!=focus or _camera.zoom!=target_zoom or _zoom_at!=z:
		_camera.zoom=target_zoom
		_camera.position=focus
		_ready_at=focus
		_zoom_at=z
		_camera.force_update_scroll()
		game.world_view.queue_redraw()
		var b:Rect2=view.get_canvas_transform()*_stage.body(subject)
		b.position=(b.position-_plate.position)/_plate.size
		b.size/=_plate.size
		_glass.set_shader_parameter("footprint",Vector4(b.position.x,b.position.y,b.size.x,b.size.y))
	_power.text=["远景","近景","特写","大特写"][_z]
	_out.disabled=_z==0
	_in.disabled=_z==_max_z
	for dir: Vector2 in _arrows:
		_arrows[dir].disabled=(_pan+dir).clamp(-room,room).is_equal_approx(_pan)

func _draw() -> void:
	if _support==Vector2.ZERO: return
	var margin: Vector2=position/scale
	var nw:=_film.position
	var se:=_film.end
	var width:=BASE.x+2.*margin.x
	draw_rect(Rect2(-margin,Vector2(width,nw.y+margin.y)),GLASS)
	draw_rect(Rect2(-margin.x,se.y,width,BASE.y+margin.y-se.y),GLASS)
	draw_rect(Rect2(-margin.x,nw.y,nw.x+margin.x,_film.size.y),GLASS)
	draw_rect(Rect2(se.x,nw.y,BASE.x+margin.x-se.x,_film.size.y),GLASS)
	for x: int in [8,1059]:
		draw_rect(Rect2(x,94,213,532),PLATE)
		draw_rect(Rect2(x+18,109,177,2),Color("54877c"))
		draw_rect(Rect2(x+18,607,177,2),Color("54877c"))
	for i: int in 3:
		var y := 167+58*i
		if i==_cue:
			draw_rect(Rect2(15,y,199,52),Color("28564f"))
			draw_rect(Rect2(15,y,4,52),BRASS)
	for i: int in 2:
		for j: int in 2:
			var x := nw.x if i==0 else se.x
			var y := nw.y if j==0 else se.y
			var ink := BRASS if _frozen else PAPER
			draw_rect(Rect2(x-5 if i==0 else x,y-5 if j==0 else y-27,5,32),ink)
			draw_rect(Rect2(x if i==0 else x-28,y-5 if j==0 else y,28,5),ink)

func pose() -> int:
	return _stage.pose(subject,game.world_view._time)

func held() -> bool:
	return _frozen or game._shutter_pending

func advance() -> void:
	if _ended: return
	_refit()
	var frame := pose()
	var cue := Prints.moment(frame)
	# The last tilt of a pat is identical for every friend. Let that
	# gesture finish before looking for their own grazing or listening.
	var natural: bool = _stage.affection(subject)<0. and _stage._acknowledging<0.
	var detail: bool=natural and (frame in [Pose.GRAZE,Pose.CHEW,Pose.TILT] or (frame==Pose.LEAN and _stage._scene!="overworld"))
	if (_next==Moment.FRIEND and frame==Pose.HAPPY) or (_next==Moment.DETAIL and detail):
		_frozen=true
		queue_redraw()
		_next=-1
	if cue!=_cue:
		_cue=cue
		queue_redraw()
		for i: int in 3:
			var ready: bool=_recorded[i]
			_stamp[i].text=("已拍  " if ready else "留白  ")+Prints.TITLES[i]
			_stamp[i].add_theme_color_override("font_color",BRASS if i==cue else (LIME if ready else SOFT))
	if frame!=_step:
		_step=frame
		var sprite:Texture2D=_stage.frame(subject,game.world_view._time)
		_glass.set_shader_parameter("sitter",sprite)
		_glass.set_shader_parameter("pixel_count",sprite.get_size())
		_now.text=Prints.TITLES[cue]+"   ·   "+Prints.caption(subject.kind,frame)
	_freeze.text="P   继续" if _frozen else "P   定格"
	_wait.disabled=_night
	_wait.text="F   取消等候" if _next==Moment.DETAIL else "F   等小动作"
	if _night:
		_wait.text="等白天再拍动作"
		_call.text="不吵醒它"
	_call.disabled=_night or subject.get("petted")!=true or _next==Moment.FRIEND
	_tip.text="晚安，明天见" if _night else ("先在手记摸摸它" if not subject.petted else "唤它也会定格")
	if _next==Moment.DETAIL:
		_line.text="正等它歪头或低头…"
	elif _next==Moment.FRIEND:
		_line.text="它听见了…"
	elif _frozen:
		_line.text="已定格，可以拖动画面构图"
	elif cue==Moment.SNAP:
		_line.text="随拍也会保留，不占左边三格"
	else:
		_line.text="再拍一张，旧照也会留下" if _recorded[cue] else "这一刻能填上左边的留白"

func _back() -> void:
	if not _ended: game._leave_animal_lens()

func _take() -> void:
	if not _ended and not game._shutter_pending: game._save_photo()

func _toggle() -> void:
	_frozen=not _frozen
	_next=-1
	queue_redraw()
	advance()

func _wait_for() -> void:
	if _night: return
	_next=-1 if _next==Moment.DETAIL else Moment.DETAIL
	_frozen=false
	queue_redraw()
	advance()

func _whistle() -> void:
	if _call.disabled or _night or not _stage.look_up(subject): return
	game._play_sfx(game.AudioSource.HERD_CALLS[subject.kind])
	_next=Moment.FRIEND
	_frozen=false
	queue_redraw()
	advance()

func _zoom(direction: int) -> void:
	_z=clampi(_z+direction,0,_max_z)
	_refit()

func _nudge(direction: Vector2) -> void:
	_pan+=direction*1.5
	_refit()

func _center() -> void:
	_pan=Vector2.ZERO
	_refit()

func hand(event: InputEvent) -> bool:
	if _ended: return true
	if event is InputEventKey and event.pressed:
		if game._has_modifier(event): return true
		var code: int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if code in [KEY_ESCAPE,KEY_V,KEY_H] and not event.echo: _back(); return true
		if code==KEY_Q and not event.echo:
			game._set_viewfinder(false)
			game.request_exit()
			return true
		if game._shutter_pending: return true
		if code not in [KEY_TAB,KEY_ENTER,KEY_KP_ENTER,KEY_E]:
			_by_tab=false
			_shoot.grab_focus()
		match code:
			KEY_LEFT: _nudge(Vector2.LEFT)
			KEY_RIGHT: _nudge(Vector2.RIGHT)
			KEY_UP: _nudge(Vector2.UP)
			KEY_DOWN: _nudge(Vector2.DOWN)
		if event.echo: return true
		match code:
			KEY_ENTER,KEY_KP_ENTER:
				if _by_tab: _ui._activate_focused_button(_buttons)
				else: _take()
			KEY_L: _light()
			KEY_P: _toggle()
			KEY_SPACE: _whistle()
			KEY_F: _wait_for()
			KEY_R: _center()
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: _zoom(1)
			KEY_MINUS,KEY_KP_SUBTRACT: _zoom(-1)
			KEY_TAB:
				_by_tab=true
				_ui._cycle_focus(_buttons,event.shift_pressed)
			KEY_E: _ui._activate_focused_button(_buttons)
		return true
	if event is InputEventMouseButton:
		_by_tab=false
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			_back()
			return true
		if game._shutter_pending: return true
		if event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: _zoom(1); return true
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _zoom(-1); return true
			if event.button_index==MOUSE_BUTTON_LEFT and _film.has_point((event.position-position)/scale):
				_panning=true
				_last_mouse=event.position
				return true
		elif _panning and event.button_index==MOUSE_BUTTON_LEFT:
			_panning=false
			return true
		return false
	if event is InputEventMouseMotion:
		if _panning and not game._shutter_pending:
			_pan-= (event.position-_last_mouse)/_camera.zoom
			_last_mouse=event.position
			_refit()
			return true
		return false
	return true

func begin_exposure() -> void:
	_shutter_area=_crop
	_panning=false
	visible=false

func negative(full: Image) -> Image:
	if not full or full.is_empty(): return null
	var span := get_viewport().get_visible_rect().size
	if span!=_support or span.x<1. or span.y<1.: return null
	if _surface!=full.get_size(): return null
	var final:=_crop
	if _shutter_area.has_area() and final!=_shutter_area: return null
	if final.size.x<48 or final.size.y<32 or not Rect2i(Vector2i.ZERO,full.get_size()).encloses(final): return null
	return full.get_region(final)

func finish() -> void:
	_ended=true
	visible=false
	_ui=null
	if is_instance_valid(game.world_view): game.world_view.portrait_mode(false)
	if is_instance_valid(game.camera):
		game.camera.make_current()
		game.camera.force_update_scroll()
	_plate.visible=false
	_backing.visible=false
	_plate.queue_free()
	_backing.queue_free()
	_camera.queue_free()
	queue_free()
