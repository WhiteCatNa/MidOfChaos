extends RefCounted
## Selecting a portrait only marks the ticket. Confirmation belongs to a
## separate button. The bridge always checks today's guest and seat again.
const CinemaRoom=preload("res://CinemaRoom.gd")
const SEA:=Color("204652")
const WARM:=Color("fff2cf")
const BRASS:=Color("ffc974")
const MINT:=Color("8fe2c9")
const DARK:=Color("332c39")
const INK:=Color("47313a")
const TAGLINE:=[
	"末班渡船已经解缆，水上又来了一只小船。",
	"晒裂的田里，有人提着一盏灯，走走停停。",
	"台上只剩一轮纸月亮，锣鼓声却越来越近。",
	"初雪过后，没下海的网，倒兜住了一墙鱼。"
]
var ui:CanvasLayer
var ticket:Dictionary
var choices:Array[Button]=[]
var controls:Array[Button]=[]
var card:Label
var detail:Label
var confirm:Button
var leave:Button
var selected:=-1
var sent:=false
var highlight:StyleBox
var active:StyleBox
var neutral:StyleBox
var chosen:StyleBox

func _line(parent:Control,x:int,y:int,width:int,height:int,text:String,tint:Color,size:int,center:=false)->Label:
	var line:Label=ui._label(text,size,tint)
	if size not in [12,24,36]:ui._body_copy(line,size)
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.clip_text=true
	line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	ui._place(line,parent,Vector2(x,y),Vector2(width,height))
	return line

func _image(parent:Control,texture:Texture2D,box:Rect2)->TextureRect:
	var image:=TextureRect.new()
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	image.texture=texture
	ui._place(image,parent,box.position,box.size)
	return image

func _panel(parent:Control,rect:Rect2,color:Color)->Panel:
	var panel:=Panel.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",ui._box(color))
	ui._place(panel,parent,rect.position,rect.size)
	return panel

func open(host:CanvasLayer,data:Dictionary)->void:
	ui=host
	ticket=data.duplicate(true)
	var replay:bool=ticket.replay
	var height:=502 if replay else 644
	var note:="今天已经放映过，重看可换一条线索。" if replay else "方向键选人，按 E 落座，再按回车放映。挑选时退出不占今天的场次。"
	var frame:Control=ui._modal_frame("街口影院",note,Vector2(80,(720-height)/2),Vector2(1120,height),_close)
	ui._body_copy(ui._modal_caption,16)
	ui._modal_caption.position=Vector2(83,58)
	ui._modal_caption_width=922
	ui._layout_fine_print()
	ui._modal_caption.add_theme_color_override("font_color",INK)
	var logo:=_panel(frame,Rect2(16,100,1056,134),SEA)
	var month:int=ticket.season
	_image(logo,CinemaRoom.new().slide(month),Rect2(12,13,336,108))
	_line(logo,362,14,500,48,"《"+str(ticket.title)+"》",WARM,36)
	_line(logo,379,66,485,52,TAGLINE[month],Color("c5ebde"),20)
	for i:int in 12:_panel(logo,Rect2(880,10+i*10,2,5),Color("9db0a5"))
	_line(logo,888,11,159,31,["春季","夏季","秋季","冬季"][month]+"放映",BRASS,18,true)
	_line(logo,888,41,159,48,"双人票",WARM,36,true)
	_line(logo,888,92,159,29,"今天免费" if not replay else "重看",MINT,18,true)
	neutral=ui._box(Color("f9e4b8"),Color("b68a52"),2)
	chosen=ui._box(Color("ffe7a9"),Color("99422d"),3)
	highlight=ui._box(Color("fff1c9"),Color("a95936"),3)
	active=ui._box(Color.TRANSPARENT,SEA,3)
	if replay:
		var g:Dictionary=ticket.guests[0]
		var back:=_panel(frame,Rect2(16,248,1056,145),Color("ffedc4"))
		if ui._portraits.is_valid():_image(back,ui._portraits.call(g.id),Rect2(29,11,118,118))
		_line(back,172,20,845,43,"今天和"+str(g.name)+"一起看的。",INK,24)
		_line(back,172,70,845,49,"同一天可以重看，好感只记一次。明天可以约别人。",SEA,22)
		selected=0
	else:
		for i:int in ticket.guests.size():_make_guest(frame,i)
		if ticket.guests.size()==17 and month!=1:
			var slip:=_panel(frame,Rect2(901,414,170,76),Color("dcc7a0"))
			_line(slip,5,7,160,30,"给画家留的位子",DARK,17,true)
			_line(slip,5,38,160,28,"夏天来避暑",SEA,16,true)
		card=_line(frame,18,499,445,43,"想和谁一起看？",SEA,24)
		detail=_line(frame,470,500,601,42,"一天约一位街坊，明天还能再来。",INK,19)
	var bottom:=height-89
	confirm=ui._button("再看一遍" if replay else "先选一位同行人",_confirm,true)
	confirm.disabled=not replay
	ui._place(confirm,frame,Vector2(16,bottom),Vector2(686,58))
	leave=ui._button("返回影厅",_close)
	ui._place(leave,frame,Vector2(716,bottom),Vector2(356,58))
	controls.append(confirm)
	controls.append(leave)
	if replay:confirm.grab_focus()
	elif not choices.is_empty():choices[0].grab_focus()

func _make_guest(frame:Control,i:int)->void:
	var g:Dictionary=ticket.guests[i]
	var b:Button=ui._button("",_choose.bind(i))
	b.name="Guest_%d" % int(g.id)
	b.tooltip_text="%s · %s" % [g.name,g.role]
	b.add_theme_stylebox_override("normal",neutral)
	b.add_theme_stylebox_override("hover",highlight)
	b.add_theme_stylebox_override("pressed",chosen)
	b.add_theme_stylebox_override("focus",active)
	ui._place(b,frame,Vector2(16+(i%6)*177,248+(i/6)*83),Vector2(170,76))
	if ui._portraits.is_valid():_image(b,ui._portraits.call(g.id),Rect2(4,6,62,62))
	_line(b,69,8,94,31,str(g.name),DARK,24)
	_line(b,69,39,98,27,str(g.role),SEA,15)
	choices.append(b)

func _choose(index:int)->void:
	if sent or ui.modal_kind()!="movie_offer" or index<0 or index>=choices.size():return
	selected=index
	for i:int in choices.size():
		choices[i].add_theme_stylebox_override("normal",chosen if i==index else neutral)
	var g:Dictionary=ticket.guests[index]
	card.text="同行人  ·  %s" % g.name
	detail.text=("相识  ·  %d 颗心" % int(g.hearts) if g.known else "初次见面") + "     按回车放映，或继续选人。"
	confirm.text="和%s一起看《%s》" % [g.name,ticket.title]
	confirm.disabled=false
	confirm.grab_focus()

func _confirm()->void:
	if sent or ui.modal_kind()!="movie_offer" or confirm.disabled or selected<0 or selected>=ticket.guests.size():return
	sent=true
	confirm.disabled=true
	ui.command.emit("movie_confirm",{"token":ticket.token,"guest_id":ticket.guests[selected].id})

func _close()->void:
	if not sent and ui.modal_kind()=="movie_offer":
		ui.command.emit("movie_offer_close",{})

func handle(code:int,shift:bool)->void:
	if sent:return
	var owner:=ui.get_viewport().gui_get_focus_owner()
	var at:=choices.find(owner)
	if code==KEY_ESCAPE:_close()
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
		if at>=0:_choose(at)
		else:ui._activate_focused_button(controls)
	elif code==KEY_TAB:
		if at>=0:
			if selected>=0 and not shift:confirm.grab_focus()
			else:leave.grab_focus()
		elif choices.is_empty():ui._cycle_focus(controls,shift)
		elif owner==confirm and not shift:leave.grab_focus()
		elif owner==leave and shift and selected>=0:confirm.grab_focus()
		else:choices[maxi(0,selected)].grab_focus()
	elif choices.is_empty():
		if code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:ui._cycle_focus(controls)
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_HOME,KEY_END]:
		if at<0:
			if code in [KEY_LEFT,KEY_RIGHT]:ui._cycle_focus(controls,code==KEY_LEFT)
			else:choices[maxi(0,selected)].grab_focus()
			return
		var last:=choices.size()-1
		if code==KEY_DOWN and at/6==last/6:
			if confirm.disabled:leave.grab_focus()
			else:confirm.grab_focus()
			return
		if code==KEY_UP:at=at-6 if at>=6 else at
		elif code==KEY_DOWN:at=mini(at+6,last)
		elif code==KEY_LEFT:at=posmod(at-1,last+1)
		elif code==KEY_RIGHT:at=(at+1)%(last+1)
		elif code==KEY_HOME:at=0
		else:at=last
		choices[at].grab_focus()
