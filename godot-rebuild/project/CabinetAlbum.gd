extends Control
## The same cabinet in accession order. The list is reordered after a gift,
## so only item IDs may cross between these two views.
signal picked(item_id:int)
const WIDTH := 8
const SURFACE := Color("193846")
const NICHE := Color("264955")
const GIFT := Color("f5cb73")
const PLACED := Color("85dbc5")
const HOVER := Color("78bac7")
const PAPER := Color("fff0c9")
var rows:Array[Dictionary]=[]
var pictures:Array[Texture2D]=[]
var _selected := -1
var _over := -1

func _ready()->void:
	focus_mode=Control.FOCUS_NONE
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_hover.bind(-1))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	hide()

func populate(entries:Array, selected_id:int, icons:Callable)->void:
	rows.clear()
	pictures.clear()
	_selected=-1
	for value:Variant in entries:
		if not value is Dictionary: continue
		var row:Dictionary=value
		if not row.get("item_id") is int or not row.get("name") is String: continue
		if selected_id==row.item_id: _selected=rows.size()
		rows.append(row)
		var tex:Texture2D=null
		if row.get("icon") is int and icons.is_valid(): tex=icons.call(row.icon)
		pictures.append(tex)
	queue_redraw()

func current_id()->int:
	return int(rows[_selected].item_id) if _selected>=0 and _selected<rows.size() else -1

func cell_rect(at:int)->Rect2:
	if at<0 or at>=rows.size(): return Rect2()
	var step:=((size-Vector2(4,4))/Vector2(WIDTH,7)).floor()
	var base:=((size-step*Vector2(WIDTH,7))*.5).floor()
	return Rect2(base+Vector2(at%WIDTH,at/WIDTH)*step,step)

func _cell_at(point:Vector2)->int:
	for i:int in rows.size():
		if cell_rect(i).has_point(point):return i
	return -1

func _hover(at:int)->void:
	if at==_over: return
	_over=at
	queue_redraw()

func _get_tooltip(at:Vector2)->String:
	var i:=_cell_at(at)
	if i<0: return ""
	var row:=rows[i]
	return str(row.name)+" · "+("已收藏" if row.get("donated")==true else "随身带着" if _held(row) else "尚未收藏")

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseMotion: _hover(_cell_at(event.position))
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	accept_event()
	var i:=_cell_at(event.position)
	if i<0: return
	grab_focus()
	picked.emit(int(rows[i].item_id))

func navigate(key:int)->void:
	if rows.is_empty():return
	var i:=_selected
	var last:=rows.size()-1
	if key==KEY_HOME: i=0
	elif key==KEY_END: i=last
	elif i<0: i=0
	elif key==KEY_LEFT: i=maxi(i-1,0)
	elif key==KEY_RIGHT: i=mini(i+1,last)
	elif key in [KEY_UP,KEY_PAGEUP]: i=maxi(i-WIDTH,0)
	elif key in [KEY_DOWN,KEY_PAGEDOWN]: i=mini(i+WIDTH,last)
	elif key not in [KEY_ENTER,KEY_KP_ENTER,KEY_E]: return
	if i!=_selected or key in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:
		picked.emit(int(rows[i].item_id))

func _held(row:Dictionary)->bool:
	return row.get("owned_count") is int and row.owned_count>0

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),SURFACE)
	for i:int in rows.size():
		var rect:=cell_rect(i).grow(-1)
		var acquired:bool=rows[i].get("donated")==true
		var available:=not acquired and _held(rows[i])
		var active:=i==_selected
		var base:=Color("356964") if acquired else Color("936236") if available else NICHE
		draw_rect(rect,base)
		draw_rect(Rect2(rect.position+Vector2(0,rect.size.y-2),Vector2(rect.size.x,2)),SURFACE)
		var tex:=pictures[i]
		if tex:
			var dim:=Color.WHITE if acquired or available or active or i==_over else Color(.85,.89,.96,.64)
			var extent:=tex.get_size()
			var span:=(extent*minf(31./extent.x,28./extent.y)).round()
			draw_texture_rect(tex,Rect2((rect.get_center()-span*.5).round(),span),false,dim)
		var pt:=rect.position+Vector2(3,3)
		if acquired or available:
			draw_rect(Rect2(pt,Vector2(10,10)),SURFACE)
			if acquired:
				draw_rect(Rect2(pt+Vector2(2,4),Vector2(2,2)),PLACED)
				draw_rect(Rect2(pt+Vector2(4,6),Vector2(2,2)),PLACED)
				draw_rect(Rect2(pt+Vector2(6,4),Vector2(2,2)),PLACED)
				draw_rect(Rect2(pt+Vector2(8,2),Vector2(2,2)),PLACED)
			else:
				draw_rect(Rect2(pt+Vector2(4,1),Vector2(2,8)),GIFT)
				draw_rect(Rect2(pt+Vector2(1,4),Vector2(8,2)),GIFT)
		if active or i==_over:draw_rect(rect,PAPER if active else HOVER,false,2.)
	if has_focus():draw_rect(Rect2(Vector2.ZERO,size),GIFT,false,2.)
