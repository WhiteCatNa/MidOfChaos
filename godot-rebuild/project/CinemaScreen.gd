extends Control
## The projection is independent of the simulation clock. Story changes are
## explicit, with no reading deadline. A second track never redeems the ticket.
const Lines=preload("res://CinemaLines.gd")
const Frame=preload("res://CinemaFrame.gd")
const Art=preload("res://CinemaArt.gd")
const REELS:=[
	preload("res://SpringReel.gd"),preload("res://SummerReel.gd"),
	preload("res://AutumnReel.gd"),preload("res://WinterReel.gd")
]
const PAPER:=Color("ffefc8")
const FERN:=Color("9fe3c8")
const GOLD:=Color("ffc877")
const INK:=Color("241f31")
const TOP:=Color("373143")
var host:CanvasLayer
var ticket:Dictionary
var artist:RefCounted
var stage:=0
var track:=0
var paused:=false
var suspended:=false
var seconds:=0.
var frame_no:=-1
var picture:ImageTexture
var caption:Label
var guest:Label
var face:TextureRect
var toggle:Button
var leave:Button
var left:Button
var right:Button
var controls:Array[Button]=[]

func _image(value:Texture2D,at:Vector2,dimensions:Vector2)->TextureRect:
	var node:=TextureRect.new()
	node.texture=value
	node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host._place(node,self,at,dimensions)
	return node

func _words(value:String,x:int,y:int,w:int,h:int,size_px:int,tint:Color,center:=false)->Label:
	var node:Label=host._label(value,size_px,tint)
	if size_px!=36:host._body_copy(node,size_px)
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:node.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	node.clip_text=true
	host._place(node,self,Vector2(x,y),Vector2(w,h))
	return node

func _head_button(value:String,x:int,action:Callable)->Button:
	var b:Button=host._button(value,action)
	b.add_theme_stylebox_override("normal",host._box(TOP,Color("776359"),1))
	b.add_theme_stylebox_override("pressed",host._box(Color("5b374b"),GOLD,2))
	b.add_theme_stylebox_override("hover",host._box(Color("573649"),GOLD,1))
	b.add_theme_stylebox_override("focus",host._box(Color("3e394e"),GOLD,3))
	for state:String in ["font","font_focus","font_hover","font_pressed"]:
		b.add_theme_color_override(state+"_color",PAPER if state=="font" else GOLD)
	host._body_copy(b,20)
	host._place(b,self,Vector2(x,8),Vector2(164,48))
	return b

func open(ui:CanvasLayer,data:Dictionary)->void:
	name="CinemaScreen"
	host=ui
	ticket=data.duplicate(true)
	artist=REELS[ticket.season].new()
	host._place(self,host._modal_layer,Vector2(64,40),Vector2(1152,640))
	_image(Frame.new().surround(),Vector2.ZERO,size)
	_words("《"+ticket.title+"》",76,9,224,47,36,PAPER)
	var billing:="和%s一起看" % ticket.guest_name
	if ticket.replay:billing+="  ·  重映"
	_words(billing,300,11,376,42,22,FERN)
	toggle=_head_button("空格  暂停",712,_toggle)
	leave=_head_button("Esc  离场",892,_close)
	var initial:Image=artist.exposure(0,0,0)
	picture=ImageTexture.create_from_image(initial)
	frame_no=0
	_image(picture,Vector2(96,64),Vector2(960,384))
	var portrait:Texture2D
	if host._portraits.is_valid():portrait=host._portraits.call(ticket.guest_id)
	face=_image(portrait,Vector2(98,458),Vector2(76,76))
	var credit:=str(ticket.guest_name)
	if ticket.gain>0:credit+="\n好感 +%d" % int(ticket.gain)
	guest=_words(credit,174,458,116,77,22,GOLD,true)
	caption=_words("",96,454,960,82,24,PAPER,true)
	left=host._button("",_pick.bind(0),true)
	right=host._button("",_pick.bind(1))
	host._place(left,self,Vector2(116,552),Vector2(446,60))
	host._place(right,self,Vector2(590,552),Vector2(446,60))
	for button:Button in [left,right]:host._body_copy(button,22)
	controls.assign([left,right,toggle,leave])
	_show_scene(0,0)

func _show_scene(next_stage:int,next_track:int)->void:
	stage=next_stage
	track=next_track
	var story:String=Lines.caption(ticket.season,ticket.guest_id,stage,track)
	face.visible=stage==3
	guest.visible=stage==3
	caption.text=story
	if stage==3:
		caption.position=Vector2(300,454)
		caption.size=Vector2(762,82)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	else:
		caption.position=Vector2(96,454)
		caption.size=Vector2(960,82)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	match stage:
		0:
			left.text="1   "+Lines.CHOICES[ticket.season][0]
			right.text="2   "+Lines.CHOICES[ticket.season][1]
		1,2:
			left.text="1   看下去" if stage==1 else ("1   听听%s怎么说" % ticket.guest_name)
			right.text="2   改看 · "+Lines.CHOICES[ticket.season][1-track]
		3:
			left.text="1   一起离场"
			right.text="2   回到片头"
	left.grab_focus()
	# Keep the last movement continuous while the neighbour is talking.
	if stage!=3:
		seconds=0.
		_present(0)

func _present(index:int)->void:
	frame_no=index
	picture.update(artist.exposure(mini(stage,2),track,index))

func _process(delta:float)->void:
	if paused or suspended or not is_finite(delta) or delta<=0.:return
	if host==null or host.modal_kind()!="movie_show" or host._note_feedback_panel.visible:return
	seconds=fmod(seconds+minf(.25,delta),float(Art.FRAMES)/Art.FPS)
	var next:=floori(seconds*Art.FPS)
	if next!=frame_no:_present(next)

func _ready_to_act()->bool:
	return is_inside_tree() and not suspended and host.modal_kind()=="movie_show" and not host._note_feedback_panel.visible

func _pick(side:int)->void:
	if not _ready_to_act():return
	if stage==0:_show_scene(1,side)
	elif stage==3:
		if side==0:_close()
		else:_show_scene(0,0)
	elif side==0:_show_scene(stage+1,track)
	else:_show_scene(1,1-track)

func _toggle()->void:
	if not _ready_to_act():return
	paused=not paused
	toggle.text="空格  继续" if paused else "空格  暂停"
	host.command.emit("movie_pause",{})

func _close()->void:
	if _ready_to_act():host.command.emit("movie_show_close",{})

func handle(code:int,shift:bool)->void:
	if not _ready_to_act():return
	match code:
		KEY_ESCAPE:_close()
		KEY_SPACE:_toggle()
		KEY_1,KEY_KP_1:_pick(0)
		KEY_2,KEY_KP_2:_pick(1)
		KEY_ENTER,KEY_KP_ENTER,KEY_E:host._activate_focused_button(controls)
		KEY_TAB:host._cycle_focus(controls,shift)
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			var at:=controls.find(get_viewport().gui_get_focus_owner())
			var step:=2 if code==KEY_UP or code==KEY_DOWN else 1
			controls[maxi(0,at)^step].grab_focus()
