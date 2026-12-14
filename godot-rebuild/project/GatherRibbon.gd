extends RefCounted
## One legible name and picture for each net gain. Quantities are compared
## by item, then by quality, independently of the order of the basket.
const FONT=preload("res://assets/fonts/NotoSansSC-Regular.otf")
const TEXT:=Color("fff4da")
const GOLD:=Color("ffd580")
const JADE:=Color("97edc7")
const INK:=Color("112035")
const BLUE:=Color("16384a")
const WOOD:=Color("9d6d46")
const GRADE:=[TEXT,Color("caeaff"),GOLD,Color("ecc6fc")]
const LIFE:=1.46
const PAIR:=.63
var age:=LIFE
var lines:Array[Dictionary]=[]
var _chain:=0
var _extra:=0
var _layout:Dictionary={}
var _hud:Array[Rect2]=[]
var _marked:Array[Rect2]=[]
var _anchor:=Vector2.INF
var _place_at:=Vector2.INF
var _size:=Vector2.ZERO
var _zoom:=0.
var _lift:=0.

static func basket(raw:Array)->Dictionary:
	var result:Dictionary={}
	for value:Variant in raw:
		if not value is Dictionary:continue
		var row:Dictionary=value
		if not row.get("count") is int or row.count<=0 or not row.get("id") is int or row.id<=0:continue
		var grade:int=clampi(row.quality,0,3) if row.get("quality") is int else 0
		if not result.has(row.id):
			result[row.id]={"count":0,"name":str(row.get("name","")),
				"icon":row.icon if row.get("icon") is int else -1,"tiers":[0,0,0,0],"titles":["","","",""]}
		var item:Dictionary=result[row.id]
		item.count+=row.count
		item.tiers[grade]+=row.count
		if row.get("quality_name") is String:item.titles[grade]=row.quality_name
	return result

static func incoming(before:Dictionary,after:Dictionary)->Array[Dictionary]:
	var collected:Array[Dictionary]=[]
	for key:Variant in after:
		var entry:Dictionary=after[key]
		var old:Dictionary=before.get(key,{})
		var count:int=entry.count-int(old.get("count",0))
		if count<=0 or str(entry.name).is_empty():continue
		# A swap between grades is not a second pickup. If several grades
		# changed in both directions we can only vouch for the net change.
		var prior:Array=old.get("tiers",[0,0,0,0])
		var tiers: Array[int]=[]
		var reduced:=false
		for grade:int in 4:
			if entry.tiers[grade]>prior[grade]:tiers.append(grade)
			elif entry.tiers[grade]<prior[grade]:reduced=true
		if reduced or tiers.is_empty():
			collected.append({"key":key,"name":entry.name,"icon":entry.icon,"quality":0,"grade":"","count":count})
			continue
		for q:int in tiers:
			collected.append({"key":key,"name":entry.name,"icon":entry.icon,"quality":q,
				"grade":entry.titles[q] if q else "","count":entry.tiers[q]-prior[q]})
	return collected

func clear()->void:
	lines.clear()
	_layout.clear()
	age=LIFE
	_hud.clear()
	_marked.clear()
	_anchor=Vector2.INF
	_chain=0
	_extra=0

func advance(dt:float)->void:
	if lines.is_empty():return
	age+=dt
	if age>=LIFE:clear()

func receive(gains:Array[Dictionary],chain:int,hud:Array[Rect2]=[])->void:
	if gains.is_empty():return
	var old:Dictionary={}
	if age<PAIR and lines.size()>0 and gains.size()==1:old=lines[0]
	lines.clear()
	_layout.clear()
	age=0.
	_hud=hud
	_anchor=Vector2.INF
	_chain=chain if chain>=3 else 0
	_extra=maxi(0,gains.size()-2)
	for i:int in mini(gains.size(),2):
		lines.append(gains[i].duplicate())
	if not old.is_empty():
		if old.key==lines[0].key and old.quality==lines[0].quality:
			lines[0].count+=old.count
		else:lines.append(old)

func layout()->Dictionary:
	return _layout.duplicate(true)

func _w(text:String,fs:int)->int:
	return ceili(FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)

func _draw_text(c:CanvasItem,x:int,cy:int,text:String,fs:int,ink:Color,opacity:float)->void:
	var y:=cy+roundi((FONT.get_ascent(fs)-FONT.get_descent(fs))*.5)
	c.draw_string(FONT,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color(ink,opacity))

func _edge(c:CanvasItem,box:Rect2,col:Color,a:float)->void:
	var p:=box.position
	var size:=box.size
	c.draw_rect(Rect2(p.x+3,p.y,size.x-6,2),Color(col,a))
	c.draw_rect(Rect2(p.x,p.y+2,size.x,size.y-4),Color(col,a))
	c.draw_rect(Rect2(p.x+3,box.end.y-2,size.x-6,2),Color(col,a))

static func protected_hud(layer:Control)->Array[Rect2]:
	var regions:Array[Rect2]=[]
	if not is_instance_valid(layer) or not layer.is_inside_tree():return regions
	var stretch:=layer.get_viewport().get_stretch_transform()
	for child:Node in layer.get_children():
		if not child is Control or not child.is_visible_in_tree():continue
		var ui:=child as Control
		if ui.size.x<1. or ui.size.y<1.:continue
		var box:Rect2=stretch*ui.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,ui.size)
		if box.has_area():regions.append(box.grow(4.))
	return regions

func _keep_clear(screen:Transform2D,rect:Rect2,state:Dictionary,herd:RefCounted)->Array[Rect2]:
	var hard:Array[Rect2]=[]
	# Allow for a few display pixels of breathing, blinking and bobbing.
	for b:Rect2 in _hud:
		if rect.intersects(b):hard.append(b)
	hard.append(Rect2(rect.position,Vector2(rect.size.x,maxf(48.,rect.size.y*.09))))
	var residents:Variant=state.get("npcs")
	if residents is Array:
		for row:Variant in residents:
			if not row is Dictionary or not row.get("pos") is Vector2:continue
			var pos:Vector2=row.pos
			if not pos.is_finite():continue
			var occupied:=screen*Rect2(pos-Vector2(6,17),Vector2(12,17))
			if rect.intersects(occupied):hard.append(occupied.grow(4.))
	var husbandry:Variant=state.get("husbandry")
	if husbandry is Dictionary and husbandry.get("animals") is Array:
		for a:Variant in husbandry.animals:
			if not a is Dictionary or not a.get("pos") is Vector2:continue
			var body:Rect2=herd.body(a)
			var egg:Rect2=herd.badge(a,0.)
			if body.has_area() and rect.intersects(screen*body):hard.append(screen*body.grow(.75))
			if egg.has_area() and rect.intersects(screen*egg):hard.append(screen*egg.grow(1.25))
	return hard

static func place(target:Rect2,room:Rect2,keep:Array[Rect2])->Vector2:
	# An optimum can touch a blocker on either axis. Test those edges,
	# nearest first. No random drift, animation-dependent retries or grid.
	var choices_x:=[target.position.x]
	var choices_y:=[target.position.y]
	for obstacle:Rect2 in keep:
		choices_x.append(floorf(obstacle.position.x-target.size.x))
		choices_x.append(ceilf(obstacle.end.x))
		choices_y.append(floorf(obstacle.position.y-target.size.y))
		choices_y.append(ceilf(obstacle.end.y))
	var guess:=target
	var chosen:=target.position
	var best:=INF
	for x:float in choices_x:
		var xx:=clampf(x,ceilf(room.position.x),floorf(room.end.x-target.size.x))
		var dx:=absf(xx-target.position.x)
		if dx*dx>=best:continue
		guess.position.x=xx
		for y:float in choices_y:
			guess.position.y=clampf(y,ceilf(room.position.y),floorf(room.end.y-target.size.y))
			var cost:=guess.position.distance_squared_to(target.position)
			if cost>=best:continue
			for obstacle:Rect2 in keep:
				if not obstacle.intersects(guess):continue
				cost+=1000000.+400.*obstacle.intersection(guess).get_area()
				if cost>=best:break
			if cost<best:
				best=cost
				chosen=guess.position
				if best==0.:return chosen
	return chosen

func _plan(rect:Rect2,point:Vector2,screen:Transform2D,state:Dictionary,herd:RefCounted,other:bool)->Dictionary:
	# The original pixel HUD uses a 1280 x 720 canvas. Work in actual
	# display pixels, including low-resolution windows with letterboxes.
	var small:=rect.size.x<1100.
	var fs:=16 if small else 18
	var fs_small:=14 if small else 16
	var step:=31 if small else 35
	var square:=26 if small else 30
	var col_a:=0
	var col_b:=0
	for line:Dictionary in lines:
		var grade:=str(line.grade)
		var name:=str(line.name)
		var w:=_w(name,fs)
		if not grade.is_empty():w+=_w(grade,fs_small)+5
		col_a=maxi(col_a,w)
		col_b=maxi(col_b,_w("+"+str(line.count),fs))
	var extra:="连收 "+str(_chain) if _chain>0 else ""
	if _extra>0:extra="另 "+str(_extra)+" 种"
	var extra_w:=_w(extra,fs_small)+19 if not extra.is_empty() else 0
	var width:=square+col_a+col_b+37+extra_w
	var height:=step*lines.size()+7
	var zoom:=screen.x.length()
	# Reserve the entire six-pixel rise. The rectangle stays put while
	# wildlife moves and the camera settles, so its letters never swim.
	if not _anchor.is_finite() or _size!=rect.size or absf(zoom-_zoom)>.01:
		_size=rect.size
		_zoom=zoom
		_anchor=point
		var ceiling:=point.y-zoom*17.5
		var desired:=Rect2(roundf(point.x-width*.5),roundf(ceiling-height-6.),width,height+6)
		_marked=_keep_clear(screen,rect,state,herd)
		var human:=Rect2(point.x-zoom*6.5,point.y-zoom*16.,zoom*13.,zoom*18.)
		_marked.append(human)
		if other:_marked.append(Rect2(point.x-68.,point.y-zoom*28.-30.,136.,zoom*16.+30.))
		_place_at=place(desired,rect.grow(-7.),_marked)
	_lift=roundf(6.*pow(1.-minf(1.,age/.30),2.))
	var panel:=Rect2(_place_at+Vector2(0,_lift),Vector2(width,height))
	var coin:=int(panel.position.x)+square+15+col_a+10
	return {"box":panel,"step":step,"fs":fs,"small":fs_small,"square":square,
		"count":coin,"badge":extra,"badge_x":coin+col_b+10,"count_w":col_b}

func draw(c:CanvasItem,art:RefCounted,feet:Vector2,state:Dictionary,herd:RefCounted,other:bool)->void:
	if lines.is_empty() or not feet.is_finite():return
	var vp:=c.get_viewport()
	var stretch:=vp.get_stretch_transform()
	var screen:=stretch*c.get_global_transform_with_canvas()
	if absf(screen.determinant())<.001:return
	var rect:=stretch*vp.get_visible_rect()
	if rect.size.x<300. or rect.size.y<160.:return
	var pos:=screen*feet
	if not rect.grow(36.).has_point(pos):return
	var design:=_plan(rect,pos,screen,state,herd,other)
	var box:Rect2=design.box
	var alpha:=1.-smoothstep(1.08,LIFE,age)
	var x:=int(box.position.x)
	var glyphs:Array=[]
	c.draw_set_transform_matrix(screen.affine_inverse())
	_edge(c,Rect2(box.position+Vector2(1,2),box.size),Color("101425"),.53*alpha)
	_edge(c,box,INK,alpha)
	_edge(c,box.grow(-1),Color("d5a464"),alpha)
	_edge(c,box.grow(-2),BLUE,.99*alpha)
	for i:int in lines.size():
		var part:Dictionary=lines[i]
		var y:=int(box.position.y)+4+int(design.step)*i+int(design.step)/2
		var size:int=design.square
		var patch:=Rect2(x+5,y-size/2,size,size)
		var a:=alpha if i==0 else .86*alpha
		var grade:Color=GRADE[part.quality]
		_edge(c,patch,Color("f0dcac"),a)
		if part.icon>=0:
			var icon:Texture2D=art.item(part.icon)
			if icon:
				var dims:=icon.get_size()
				var w:float=mini(size-1,32)
				var fitted:Vector2=(dims*(w/maxf(dims.x,dims.y))).round()
				c.draw_texture_rect(icon,Rect2((patch.get_center()-fitted*.5).round(),fitted),false,Color(Color.WHITE,a))
		var at:=x+size+15
		var txt:=at
		if part.quality>0 and not str(part.grade).is_empty():
			_draw_text(c,at,y,part.grade,design.small,grade,a)
			at+=_w(part.grade,design.small)+5
		_draw_text(c,at,y,part.name,design.fs,TEXT,a)
		var amt:="+"+str(part.count)
		var start:=int(design.count)+int(design.count_w)-_w(amt,design.fs)
		_draw_text(c,start,y,amt,design.fs,JADE,a)
		glyphs.append({"name":part.name,"quantity":part.count,"quality":part.quality,"icon":patch,
			"label":Rect2(txt,y-design.fs/2,at-txt+_w(part.name,design.fs),design.fs),
			"amount":Rect2(start,y-design.fs/2,_w(amt,design.fs),design.fs)})
	if not str(design.badge).is_empty():
		var bx:int=design.badge_x
		var line:=int(box.get_center().y)
		c.draw_rect(Rect2(bx-2,line-8,1,16),Color(WOOD,alpha))
		_draw_text(c,bx+6,line,str(design.badge),design.small,GOLD,alpha)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_layout={"box":box,"lines":glyphs,"combination":design.badge,"viewport":rect,"feet":pos,"exclusions":_marked}
