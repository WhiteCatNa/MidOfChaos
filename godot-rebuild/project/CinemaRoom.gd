extends "res://VillageKit.gd"
## Half-world pixel grid. The two banks curve round the existing central
## aisle. Walk targets come from the bridge, not the painted furniture.
const FOYER := Color("192639")
const LACQUER := Color("4d2944")
const PLUM := Color("81374b")
const DAMASK := Color("ab4142")
const SHADE_BLUE := Color("243647")
const RAIL := Color("505261")
const CARPET := Color("743447")
const BRASS := Color("ecad59")
const SCREEN := Rect2(52,4,56,18)
var _stage:Texture2D
var _stools:Dictionary={}
var _slides:Dictionary={}
var _machines:Array[Texture2D]=[]

static func bench(row:int,index:int,side:int)->Vector2:
	var y:=39+row*17-int(index*index*.45)
	return Vector2(80+side*(11+index*11+(row%2)),y)

static func points_at_show(point:Vector2)->bool:
	if SCREEN.has_point(point):return true
	for row:int in 3:
		for index:int in 4:
			for side:int in [-1,1]:
				var at:=bench(row,index,side)
				if Rect2(at-Vector2(4.5,8),Vector2(9,8)).has_point(point):return true
	return false

func draw_in(view:Node2D,room:RefCounted,state:Dictionary,time:float)->void:
	room.backdrop(view)
	if not _stage:
		_auditorium()
		_stage=ImageTexture.create_from_image(img)
		for i:int in 10:
			_projector(i*TAU/50.)
			_machines.append(ImageTexture.create_from_image(img))
	view.draw_texture_rect(_stage,Rect2(0,0,160,100),false)
	var season_index:=clampi(int(state.get("season",0)),0,3)
	view.draw_texture_rect(slide(season_index),SCREEN,false)
	# The light stays steady. Dust, reel spokes and glints move inside it.
	for i:int in 5:
		var pos:=Vector2(57.+i*9.5+roundf(sin(time*.55+i)*2.)*.5,17.+float(i%3))
		view.draw_rect(Rect2(pos,Vector2(1.5,.5)),Color(WHITE,.5+.4*sin(i+time*1.6)))
	for row:int in 3:
		for index:int in 4:
			for side:int in [-1,1]:
				var at:=bench(row,index,side)
				var house:=row==1 and index==0
				var kind:=1 if house else 2 if row==2 and index==3 and side<0 else 3 if row==0 and index==1 and side>0 else 0
				var tex:=_seat(kind)
				view._add_object(tex,at,10.,10.,.5,true)
	if state.get("movie_today")==true:
		# A pair of clipped tickets rests on the aisle runner after today's show.
		for i:int in 2:
			var stub:=Rect2(79+i*2.,52+i,1.5,2.5)
			view.draw_rect(stub,INK)
			view.draw_rect(Rect2(stub.position,Vector2(1.,2.)),[BUTTER,FOAM][i])
			view.draw_rect(Rect2(stub.position+Vector2(0,1.),Vector2(1.,.5)),RUST)
	var frame:=posmod(floori(time*8.),10)
	view._add_object(_machines[frame],Vector2(126,89),17.,18.,.5,true)
	var lens:=Vector2(118,80)
	for i:int in 3:
		var ray:=PackedVector2Array([lens,Vector2(52+i*8,22),Vector2(108-i*5,22)])
		view.draw_polygon(ray,PackedColorArray([Color(BUTTER,.066),Color(IVORY,.016),Color(FOAM,.017)]))
	for i:int in 3:
		view.draw_rect(Rect2(113+i*1.5,78+i*.5,6-i*1.5,4-i),Color(BUTTER,.1))
	# Shaft from the projection booth, fading into the aisle above the seats.
	for i:int in 18:
		var t:=fposmod(time*(.04+(i%3)*.009)+i*.618,1.)
		var x:=roundf(160.+sin(i*93.5+time*.5)*(43.-32.*t)+t*82.)
		var y:=roundf(41.+118.*t)
		var glow:float=sin(PI*t)*(.36+.23*sin(time*1.2+float(i)))
		view.draw_rect(Rect2(x*.5,y*.5,.5,.5),Color(LIME,glow))
	room.threshold(view,Vector2(80,94),"movie")

func _auditorium()->void:
	canvas(320,200,127)
	r(6,1,308,192,INK)
	r(9,5,302,185,FOYER)
	# Floorboards, vents and edge lamps use the same cool stain as the quay.
	for y:int in range(48,186,8):
		var offset:=y*3%47
		for x:int in range(15-offset,309,47):
			var n:int=C._hash(x,y,66)
			var l:=maxi(x,15)
			var e:=mini(x+46,305)
			r(l,y,e-l,7,[SHADE_BLUE,COAL,DEEP,COAL][n%4])
			r(l,y,e-l,1,RAIL if n%3 else TEAL)
			if e-l>12:
				r(l+2,y+2,4,1,NAVY)
				r(l+5+n%3,y+4,4,1,RAIL)
				dot(e-3,y+1,SILL)
				dot(e-3,y+6,NAVY)
	for y:int in [80,114,148]:
		for x:int in [22,185]:
			r(x,y,113,3,INK)
			r(x,y,113,1,SLATE)
			r(x+6,y,5,1,BRASS)
			r(x+102,y,5,1,BRASS)
	# A woven aisle from the door to the brass star between the reserved pair.
	r(143,44,34,143,INK)
	r(144,44,32,143,LACQUER)
	r(146,44,28,143,PLUM)
	r(150,44,20,143,CARPET)
	for x:int in [146,172]:
		r(x,44,2,143,CLAY)
		r(x+1,44,1,143,BRASS)
		for y:int in range(56,187,12):
			r(x-1,y-1,4,5,LINE)
			r(x,y,2,3,GOLD)
			dot(x,y,WHITE)
	for y:int in range(64,181,17):
		for i:int in range(5):
			dot(160-i,y+i,RUST)
			dot(160+i,y+i,RUST)
			dot(160-i,y+i+2,TAN if i<2 else PLUM)
			dot(160+i,y+i+2,TAN if i<2 else PLUM)
	_rosette(160,111,11)
	for row:int in 3:
		for index:int in 4:
			for side:int in [-1,1]:
				var pt:=Vector2i(bench(row,index,side)*2)
				oval(pt.x+1,pt.y-1,10,3,FOYER)
				r(pt.x-7,pt.y-3,14,4,INK)
	for side:int in [-1,1]:
		var x:=12 if side<0 else 297
		_column(x,4,11,181)
		for y:int in [57,92,126,161]:_lamp(x+5,y,side)
		for i:int in 4:
			r(15 if side<0 else 187,184+i,118,1,[BARK,OAK,BRASS,WOOD][i])
	# Wooden proscenium, paired painted panels and a scalloped velvet pelmet.
	r(19,2,282,48,INK)
	r(23,4,274,41,DEEP)
	r(23,31,274,15,NAVY)
	for x:int in [31,64,227,260]:
		r(x,7,27,32,INK)
		r(x+1,8,25,30,BARK)
		r(x+2,9,23,28,CLAY)
		r(x+3,10,21,26,NAVY)
		for i:int in range(4):
			var left:=x+4+i*5
			r(left,12,4,22,DEEP)
			r(left,13,1,20,TEAL)
		for j:int in [0,1]:
			r(x+2,9+j*27,23,1,BRASS)
	for x:int in [22,58,254,291]: _column(x,5,7,43)
	for x:int in [44,275]:_rosette(x,23,10)
	for x:int in [77,240]:_lamp(x,26,1)
	r(90,3,140,46,INK)
	r(93,4,134,43,BARK)
	r(98,4,124,42,GOLD)
	r(99,5,122,41,LINE)
	r(102,6,116,40,INK)
	for side:int in [-1,1]:
		for y:int in range(4,47):
			var xx:=roundi(9+absf(y-34.)*.28+maxf(0,y-36)*.52)
			for i:int in xx:
				var col:Color=[WINE,RUST,DAMASK,VERMILION,DAMASK,PLUM,LACQUER][i%7]
				var px:=90+i if side<0 else 229-i
				dot(px,y,INK if i==xx-1 else col)
		var cx:=94 if side<0 else 225
		r(cx-5,31,11,4,BARK)
		r(cx-5,31,11,2,GOLD)
		dot(cx+1,31,WHITE)
		r(cx-side*3,33,1,5,BRASS)
		r(cx-side*3-1,38,3,4,HONEY)
	for x:int in range(23,297):
		var u:float=fposmod(float(x-23),23.)/23.
		var depth:=roundi(3+sin(u*PI)*4.)
		if x>=103 and x<=216: depth=4
		r(x,1,1,depth,[RUST,DAMASK,VERMILION,DAMASK,PLUM][x%5])
		dot(x,depth+1,GOLD)
	for y:int in range(3):
		r(20,47+y,280,1,[GOLD,CLAY,BARK][y])
		r(25,51+y,270,1,[NAVY,TEAL,INK][y])
	for x:int in range(27,297,12):
		r(x,48,3,2,RUST)
		r(x,48,2,1,WHITE if x%5 else BUTTER)
	# Returned programmes, a potted fern, and reels in their metal cans.
	planter(35,175,26,TANGERINE)
	_reel(58,174,7)
	_reel(69,176,6)
	for i:int in 4:
		r(87+i*3,168+i,12,8,LINE)
		r(88+i*3,168+i,11,7,LIGHT if i%2 else FOAM)
		r(89+i*3,169+i,5,4,OAK if i%2 else BLUE)
		r(95+i*3,170+i,2,1,WHITE)
		r(95+i*3,172+i,2,1,WHITE)
	for x:int in [282,292]:
		r(x-6,171,13,8,TEAL)
		for j:int in [0,3,6]:
			oval(x,176-j,7,2,COAL)
			oval(x,175-j,6,2,SLATE)
			r(x-5,174-j,7,1,HAZE)

func _column(x:int,y:int,width:int,depth:int)->void:
	r(x,y,width,depth,INK)
	r(x+1,y+1,width-2,depth-2,BARK)
	r(x+2,y+1,2,depth-2,CLAY)
	r(x+width-3,y+2,2,depth-4,LINE)
	for yy:int in range(y+3,y+depth-2,34):
		r(x-1,yy,width+2,4,INK)
		r(x-1,yy+1,width+2,2,HONEY)
		r(x,yy+1,width/2,1,BUTTER)

func _lamp(x:int,y:int,side:int)->void:
	line(x,y-9,x-side*8,y-9,INK,2)
	x-=side*8
	r(x,y-9,1,5,GOLD)
	oval(x,y,5,7,INK)
	oval(x,y,4,6,BRASS)
	oval(x,y,3,5,BUTTER)
	r(x-2,y-4,3,7,WHITE)
	for i:int in [-5,4]:
		r(x-4,y+i,9,2,LINE)
		r(x-3,y+i,5,1,HONEY)
	r(x-1,y+6,3,3,RUST)

func _rosette(x:int,y:int,radius:int)->void:
	oval(x,y,radius,radius,INK)
	oval(x,y,radius-1,radius-1,HONEY)
	oval(x,y,radius-2,radius-2,LACQUER)
	for i:int in 8:
		var f:=i*PI/4.
		line(x,y,x+roundi(cos(f)*(radius-3)),y+roundi(sin(f)*(radius-3)),GOLD)
	oval(x,y,3,3,TANGERINE)
	oval(x-1,y-1,1,1,WHITE)

func _seat(kind:int)->Texture2D:
	if _stools.has(kind):return _stools[kind]
	canvas(20,20,90)
	var front:Color=TEAL if kind==1 else PLUM
	var pad:Color=BLUE if kind==1 else DAMASK
	var highlight:Color=MINT if kind==1 else EMBER
	for x:int in [3,15]:
		r(x,13,3,7,INK)
		r(x,16,1,3,HONEY)
		r(x-2,5,5,11,INK)
		r(x-1,5,3,9,CLAY)
		r(x-1,5,2,3,BRASS)
		dot(x-1,5,WHITE)
	r(4,3,12,11,INK)
	r(5,3,10,1,TAN)
	r(5,4,10,4,front)
	r(6,4,8,1,pad)
	r(2,9,16,7,INK)
	r(3,8,14,9,INK)
	r(4,7,12,10,INK)
	r(5,8,10,8,pad)
	r(3,10,14,5,front)
	r(4,9,12,5,pad)
	r(5,8,10,1,highlight)
	r(6,8,3,1,LIME if kind==1 else TAN)
	r(4,10,1,4,highlight)
	r(14,10,2,5,front)
	r(4,15,12,1,LACQUER if kind!=1 else DEEP)
	r(5,16,10,1,BARK)
	r(8,10,4,3,LINE)
	r(8,10,4,2,BUTTER if kind==1 else BRASS)
	if kind==1:
		r(9,9,2,4,GOLD)
		r(9,10,2,2,WHITE)
	elif kind==2:
		for i:int in 6:
			r(10+i,7+i/2,3,8+i%2,LACQUER)
			r(10+i,6+i/2,2,7,FOAM if i%3 else SEA)
			dot(10+i,10+i/2,WHITE)
	elif kind==3:
		oval(2,6,2,2,IVORY)
		r(1,7,3,4,TANGERINE)
		dot(2,7,BUTTER)
	var texture:=ImageTexture.create_from_image(img)
	_stools[kind]=texture
	return texture

func _reel(x:int,y:int,radius:int,angle:=0.)->void:
	oval(x,y,radius,radius,INK)
	oval(x,y,radius-1,radius-1,FOG)
	oval(x,y,radius-2,radius-2,SLATE)
	for i:int in 5:
		var f:=i*TAU/5.+angle
		oval(x+roundi(cos(f)*(radius-3)),y+roundi(sin(f)*(radius-3)),1,1,INK)
	r(x-1,y-1,2,2,BRASS)
	r(x-2,y-radius+1,4,1,IVORY)

func _projector(angle:float)->void:
	canvas(34,36,132)
	timber(5,23,27,12)
	r(7,25,23,7,LINE)
	r(8,25,22,1,CLAY)
	r(16,27,6,2,BRASS)
	_reel(14,9,8,angle)
	_reel(27,10,7,angle)
	r(8,14,22,10,INK)
	r(9,15,19,7,TEAL)
	r(9,15,19,1,FOAM)
	for x:int in range(17,26,2):r(x,17,1,4,NAVY)
	r(2,17,12,6,LINE)
	r(2,17,11,2,FOG)
	r(1,16,5,8,INK)
	r(1,16,3,7,OAK)
	r(1,17,2,5,WHITE)
	r(26,20,2,1,TANGERINE)

func slide(which:int)->Texture2D:
	if _slides.has(which):return _slides[which]
	canvas(112,36,91)
	var dye:Array=[
		[FOAM,IVORY,WHITE,SEA,TEAL,BLUSH],
		[EMBER,LIGHT,BUTTER,TEAL,DEEP,GOLD],
		[SLATE,PLUM,BRASS,DEEP,NAVY,TANGERINE],
		[DEEP,BLUE,IVORY,NAVY,COAL,MINT]
	][which]
	r(0,0,112,36,dye[0])
	r(0,10,112,16,dye[1])
	r(0,16,112,4,dye[2])
	for x:int in [3,42,87]:
		r(x,6+x%4,15,1,dye[2])
		r(x+4,5+x%4,6,1,dye[2])
	oval(72,13,8,8,dye[2])
	oval(72,13,6,6,WHITE)
	if which in [2,3]:oval(75,11,5,5,dye[0])
	for x:int in 112:
		var ledge:=roundi(18.-4.*absf(sin(x*.08))+maxf(0.,7.-absf(x-70)*.56))
		r(x,ledge,1,22-ledge,dye[3])
	r(0,21,112,15,dye[3])
	for i:int in 58:
		var a:=C._hash(i,11,31)
		r(a%112,20+i%16,1+a%10,1,dye[4] if i%3 else dye[1])
	for i:int in 7:r(66+i%3,21+i*2,12-i,1,dye[2])
	# Pier, return beacon and a lugger under sail.
	r(0,22,41,3,LINE)
	r(0,21,41,1,OAK)
	for x:int in range(2,41,7): r(x,24,2,6,LINE)
	r(21,6,4,18,dye[4])
	r(20,13,6,8,IVORY)
	r(20,16,6,3,VERMILION)
	r(20,7,6,4,LINE)
	r(21,8,4,2,BUTTER)
	r(19,6,8,1,LINE)
	r(21,5,4,1,DAMASK)
	r(22,4,2,2,RUST)
	for i:int in 4:r(49+i,23+i,16-2*i,1,LINE)
	r(56,12,1,11,LINE)
	for i:int in 8:r(55-i/2,14+i,1+i/2,1,WHITE)
	r(57,13,4,2,dye[5])
	for i:int in 5:
		var x:=100+i*3
		r(x,14-i,2,22+i,dye[4])
		oval(x,15-i*2,7,6,dye[4])
		oval(x-1,12-i*2,6,4,dye[5])
	for i:int in 13:
		dot(76+C._hash(i,2,42)%36,3+i*13%32,WHITE)
		dot(94+C._hash(i,3,13)%18,7+i%10,BLUSH if which==0 else dye[2])
	for x:int in [34,43]:
		line(x,9,x+2,11,dye[4])
		line(x+2,11,x+4,9,dye[4])
	var result:=ImageTexture.create_from_image(img)
	_slides[which]=result
	return result
