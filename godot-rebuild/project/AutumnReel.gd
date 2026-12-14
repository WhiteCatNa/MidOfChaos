extends "res://CinemaArt.gd"
## 秋潮声. Moon and clappers belong to the little stage by the dike.
const RIBBON:=[INK,WINE,BERRY,RUST,VERMILION,EMBER,STRAW]
const COQUILLE:=[LINE,BERRY,PINK,PETAL,PALE,WHITE]

var foreground:Image

func paint_set()->void:
	var evening:=stage==2
	horizon(2 if evening else 1,190 if stage==0 else 46 if evening else -1,21,49)
	headland(49,46,13,NAVY if evening else DUSK,TEAL if evening else LILAC,59 if evening else 189)
	headland(49,27,19,INDIGO if evening else NAVY,TEAL,58 if evening else 181)
	hamlet(128 if stage==0 else 38,49,INDIGO,11,true)
	water(49,2,190 if stage==0 else 46)
	var background:=img
	img=Image.create(WIDE,HIGH,false,Image.FORMAT_RGBA8)
	if stage==0:
		_player_boat()
		_maple(233,47)
	elif stage==1:
		_frame_rail()
		_maple(222,39)
	else:
		_maple(15,64)
		_maple(235,74)
	foreground=img
	img=background

func paint_moving()->void:
	ripples(49,2,190 if stage==0 else 46)
	img.blit_rect_mask(foreground,foreground,Rect2i(0,0,WIDE,HIGH),Vector2i.ZERO)
	if stage==0:
		_paper_moon(77+roundi(sin(beat*2)),40,17)
		_cords(125,248,0,15)
		_floating(163,73,2)
		_floating(206,86,7)
		_floating(178,62,1)
		_fall(13)
	elif stage==1:
		if track==0:
			_cords(-12,144,3,12)
			_paper_moon(60+roundi(2*sin(beat)),50+roundi(sin(beat*3)),31)
			_fish_mask(160+roundi(2*sin(beat*2)),50+roundi(2*cos(beat*3)))
		else:
			_cords(1,243,-4,9)
			_clappers()
		_fall(10)
	else:
		_cords(96,249,-5,11)
		_bridge()
		var walk_to:=128+roundi(6*sin(beat))
		_family(walk_to)
		for i:int in 7:
			_floating(29+i*31,78+int(C._hash(i,115,79)%15),i)
		_fall(18)

func _floating(x:int,y:int,k:int)->void:
	x+=roundi(5*sin(beat+k*1.2))
	y+=roundi(sin(beat*3+k))
	for i:int in 4:
		var at:=roundi(2*sin(beat*4+i+k))
		r(x-4+at,y+3*i,8-i,1,[EMBER,STRAW,BRASS_COLOR,BUTTER][i])
	oval(x,y,9,1,TEAL)
	r(x-7,y-3,14,4,INK)
	r(x-6,y-2,12,2,VERMILION)
	r(x-4,y-9,8,6,OAK)
	r(x-3,y-9,6,6,STRAW)
	r(x-2,y-8,4,5,BUTTER)
	r(x-1,y-7,2,3,WHITE)
	r(x-4,y-10,8,1,BRASS_COLOR)
	if k%2==0:
		r(x-4,y-10,1,7,RUST)
		r(x+3,y-10,1,7,RUST)

func _cords(start:int,end:int,top:int,bend:int)->void:
	for x:int in range(start,end):
		var u:=float(x-start)/(end-start)
		var y:=roundi(top+bend*4*u*(1-u))
		r(x,y,1,2,LINE)
		if x%19==5:
			var at:=x+roundi(1.2*sin(beat*2+x*.03))
			line(x,y,at,y+6,WOOD)
			paper_light(at,y+10,true)
		if x%7==4:dot(x,y+2,LIME)

func _player_boat()->void:
	# A travelling puppet stage on the deck, with both curtains drawn back.
	for i:int in range(15):
		r(i*2-12,68+i,166-i*4,1,INK if i in [0,14] else [VERMILION,CLAY,BARK,LINE][mini(3,i/3)])
	r(0,66,154,4,LINE)
	r(0,66,154,2,BRASS_COLOR)
	for x:int in range(8,137,13):
		r(x,61,3,10,INK)
		r(x,62,2,7,OAK)
		r(x,61,3,1,LIME)
		oval(x+3,75,3,3,INK)
		oval(x+3,75,2,2,STRAW)
		oval(x+3,75,1,1,LINE)
	r(0,63,150,2,RUST)
	r(16,14,114,49,INK)
	r(19,14,107,47,LACQUER_RED)
	r(22,18,102,42,INDIGO)
	r(22,37,102,23,NAVY)
	for x:int in range(21,125):
		var y:=roundi(52+2*sin(x*.24))
		r(x,y,1,59-y,TEAL)
		dot(x,y,FOAM)
		dot(x,y+4,AIR)
	for x:int in [17,122]:
		r(x,14,8,50,LINE)
		r(x+1,15,6,43,VERMILION)
		r(x+2,15,1,45,BRASS_COLOR)
		for y:int in [16,54,59]:
			r(x-2,y,12,4,INK)
			r(x-2,y+1,12,2,GOLD)
	for side:int in [-1,1]:
		for y:int in range(16,58):
			var width:=roundi(10.+absf(y-44)*.74)
			for i:int in width:
				var xx:=25+i if side<0 else 121-i
				dot(xx,y,RIBBON[[2,3,4,3,1,2][i%6]])
			dot(25+width if side<0 else 121-width,y,GOLD)
		var tie:=30 if side<0 else 116
		r(tie-7,41,15,3,BRASS_COLOR)
		r(tie-6,41,12,1,LIME)
		r(tie,44,1,8,GOLD)
		r(tie-1,49,3,6,TANGERINE)
	r(8,9,131,10,INK)
	r(9,10,129,7,VERMILION)
	r(9,11,129,1,BRASS_COLOR)
	for i:int in range(10,138,7):
		r(i,12,3,5,RUST)
		r(i,16,2,2,WHITE)
	r(15,2,117,9,INK)
	for x:int in range(17,130,5):
		r(x,3,4,6,TEAL)
		r(x,3,1,5,FOAM)
		r(x+2,8,3,1,BLUE)
	for i:int in 3:
		r(12-i,5-i,8,2,INK)
		r(127+i,5-i,8,2,INK)
	for x:int in [6,139]:
		r(x,14,1,14,INK)
		paper_light(x,29,true)

const LACQUER_RED:=Color("542b46")
func _frame_rail()->void:
	for x:int in [13,216]:
		timber(x,0,12,96,true)
		r(x+1,0,2,94,VERMILION)
		r(x+3,0,1,95,STRAW)
		for y:int in [6,71,88]:
			r(x-2,y,16,6,INK)
			r(x-1,y+1,14,3,BRASS_COLOR)
	for x:int in range(0,240,12):r(x,65,4,31,LINE)
	r(0,69,240,4,BARK)
	r(0,70,240,1,GOLD)

func _paper_moon(x:int,y:int,k:int)->void:
	var large:=k>20
	r(x-1,y,3,k+8,LINE)
	r(x,y,k/10,k+7,HONEY)
	oval(x,y,k,k,LINE)
	oval(x,y,k-1,k-1,STRAW)
	oval(x-1,y-1,k-3,k-3,BUTTER)
	oval(x-2,y-3,k-6,k-6,LIME)
	for i:int in range(-k+3,k-1,6):
		var extent:=roundi(.88*sqrt(k*k-i*i))
		r(x+i,y-extent,1,extent*2,BUTTER)
	for i:int in 3:
		var xx:=x-k+i*3
		r(xx,y+k/3+i*2,k-i*5,1,WHITE)
	for i:int in 7:
		var a:=i*TAU/7+.2
		var px:=x+roundi((k-2)*cos(a))
		var py:=y+roundi((k-2)*sin(a))
		r(px-1,py,3,1,TAN)
	if large:
		var ty:=y+k+1
		r(x-6,ty,12,4,INK)
		r(x-5,ty,9,2,VERMILION)
		r(x-3,ty+4,6,9,RUST)
		r(x-2,ty+4,3,8,EMBER)
		speck(x-6,y-13,WHITE,WHITE,2)
		speck(x+10,y+6,WHITE,WHITE,1)

func _fish_mask(x:int,y:int)->void:
	# A red carp of folded paper, with a cheek made from overlapping scales.
	line(x-7,y+17,x-13,94,INK,4)
	line(x-6,y+17,x-12,94,STRAW,2)
	for side:int in [-1,1]:
		for i:int in 21:
			var yy:=y+roundi(side*(i*.62+1))
			var left:=x+21+i
			r(left,yy,16-i/2,2,INK)
			r(left,yy,13-i/2,1,RUST if i%3 else GOLD)
			r(left,yy+side,10-i/3,1,VERMILION)
		for i:int in 11:
			var line_y:=y+side*(16+i)
			r(x-12+i,line_y,28-i*2,1,INK)
			r(x-11+i,line_y,26-i*2,1,EMBER if i%3 else BRASS_COLOR)
	oval(x,y,34,21,INK)
	oval(x,y,32,19,RUST)
	oval(x-3,y-2,29,16,VERMILION)
	for i:int in 5:
		var at:=x+23-i*6
		for j:int in range(-1,2):
			var yy:=y+8*j+(i%2)*2
			oval(at,yy,6,5,RUST)
			oval(at-1,yy-1,5,4,BRASS_COLOR if i%2 else EMBER)
			oval(at-3,yy-1,4,4,VERMILION)
	oval(x-14,y,16,17,VERMILION)
	oval(x-17,y-4,11,11,INK)
	oval(x-17,y-5,10,10,LIME)
	oval(x-18,y-5,7,7,INK)
	oval(x-20,y-8,2,2,WHITE)
	dot(x-16,y-2,FOAM)
	oval(x-30,y+5,6,4,INK)
	oval(x-30,y+4,5,3,BRASS_COLOR)
	r(x-35,y+4,8,2,LINE)
	line(x-24,y+9,x-11,y+13,PALE,2)
	line(x-11,y+13,x-6,y+8,PALE,2)
	for i:int in 4:
		dot(x-9+i*2,y+4,BUTTER)
		dot(x-8+i*2,y+6,TANGERINE)
	line(x-5,y-11,x-4,y+3,INK,2)
	line(x-5,y+2,x+1,y-1,INK,2)

func _clappers()->void:
	# With the sun behind them the two valves make a scalloped, translucent fan.
	var close:=pow(maxf(0.,cos(6*beat)),4.)
	for side:int in [-1,1]:
		var base:=120+side*(19-roundi(close*10))
		var lean:=side*(.48-.44*close)
		var palm:=base+side*10
		var y:=66-roundi(close*2)
		for i:int in 33:
			var width:=11+i/3
			var cx:=palm+side*roundi(i*.93)
			r(cx-width,y+i,width*2,1,INK)
			r(cx-width+2,y+i,width*2-4,1,BLUE)
			r(cx-width+4,y+i,7,1,FOAM)
			if (i-6)%8==0:r(cx-width+3,y+i,width*2-6,1,SEA)
		oval(palm,y-2,11,12,BARK)
		oval(palm,y-4,10,12,TAN)
		oval(palm-2,y-7,8,9,PALE)
		# Outline first so neighbouring ribs share the same edge.
		for pass_no:int in 2:
			for j:int in range(-48,49):
				var a:=lean+j*.016
				var radius:=42.+2*cos(j*PI/4.)-4*absf(float(j)/48.)
				var xx:=base+roundi(sin(a)*radius)
				var yy:=y-roundi(cos(a)*radius)
				if pass_no==0:
					line(base-1,y-1,xx-1,yy-1,INK,3)
				else:
					var n:=posmod(j+4,8)
					line(base,y,xx,yy,COQUILLE[[1,2,2,3,3,4,4,3][n]])
					for k:int in [5,15]:
						var rim:=radius-k
						dot(base+roundi(sin(a)*rim),y-roundi(cos(a)*rim),WHITE if k==5 else PALE)
		oval(base,y-1,6,4,WINE)
		r(base-5,y-2,11,3,VERMILION)
		oval(base,y,2,2,STRAW)
		oval(base+side*6,y-6,4,6,BARK)
		oval(base+side*6-1,y-7,3,5,LIGHT)
		r(base+side*6-2,y-10,3,3,PALE)
		var tassel:=base+side*5+roundi(3*sin(beat*5))
		line(base,y+1,tassel,82,INK,3)
		line(base,y+1,tassel,82,VERMILION,2)
		r(tassel-2,81,6,4,GOLD)
		r(tassel-3,85,8,10,RUST)
		for i:int in 3:r(tassel-3+i*2,85,1,8+i,EMBER)
	if close>.86:
		speck(119,16,LIME,LIME,2)
		speck(113,10,WHITE,BUTTER)

func _bridge()->void:
	var slide:=int(cycle*96)%24
	for x:int in range(4-slide,264,24):
		r(x,64,8,16,INK)
		r(x+1,65,3,13,RUST)
		r(x+2,78,6,1,TEAL)
		line(x-8,64,x+2,75,LINE,3)
		line(x+13,64,x+4,76,LINE,3)
	for x:int in range(-slide,264,8):
		r(x,57,3,8,LINE)
		r(x,57,1,8,VERMILION)
	r(0,56,240,3,INK)
	r(0,56,240,1,EMBER)
	r(0,63,240,8,INK)
	r(0,64,240,2,HONEY)
	r(0,66,240,3,BARK)
	for x:int in range(5-slide,264,24):
		r(x,51,5,16,INK)
		r(x+1,52,3,13,RUST)
		r(x+1,53,1,11,VERMILION)
		r(x-1,51,7,2,GOLD)
		r(x,52,3,1,LIME)
	for x:int in [29,211]:
		r(x-2,12,5,54,INK)
		r(x-1,14,1,51,OAK)
		r(x-9,11,19,4,LINE)
		r(x-8,11,16,1,STRAW)
		r(x+5,14,1,6,LINE)
		paper_light(x+5,24,true)

func _family(x:int)->void:
	# A small player, a patient adult and two lanterns in place of stage lights.
	var skip:=roundi(sin(beat*12))
	for child:bool in [true,false]:
		var xx:=x-10 if child else x+9
		var y:=46+skip if child else 39
		oval(xx,64,9,2,LINE)
		var swing:=roundi(2*sin(beat*10+int(child)*PI))
		for side:int in [-1,1]:
			line(xx+side,y+8,xx+side*(3+swing),60,INK,3)
			r(xx-1+side*(3+swing),61,5,2,LINE)
			r(xx+side*(3+swing),62,4,1,PALE)
		oval(xx,y+4,5,6 if child else 9,INK)
		r(xx-4,y,9,9 if child else 13,VERMILION if child else BLUE)
		r(xx-4,y+1,2,7 if child else 10,EMBER if child else AIR)
		r(xx-5,y+7,11,2,STRAW if child else TEAL)
		oval(xx,y-5,6,6,INK)
		oval(xx+2,y-4,4,4,LIGHT)
		r(xx-4,y-7,5,4,LINE)
		dot(xx+4,y-5,INK)
		dot(xx+2,y-3,PINK)
		if child:
			line(xx+3,y+3,x,48,EMBER,2)
			line(xx-3,y+3,xx-8,y+1,TANGERINE,2)
			if track==0:
				_paper_moon(xx-15,y-18,10)
				line(xx-15,y-9,xx-9,y+1,GOLD)
			else:
				for j:int in 2:
					oval(xx-7-j*4,y-2+skip*j,3,4,WINE)
					oval(xx-7-j*4,y-3+skip*j,2,3,PALE)
					r(xx-7-j*4,y-2,1,7,BERRY)
			oval(xx-3,y-10,6,3,VERMILION)
			r(xx-10,y-13,4,5,EMBER)
			oval(xx,y-11,2,2,WHITE)
			dot(xx,y-11,INK)
		else:
			oval(xx-4,y-11,3,3,INK)
			r(xx-5,y-9,4,1,PALE)
			line(xx-3,y+3,x,48,FOAM,2)
			line(xx+3,y+2,xx+9,y+4,SEA,2)
			var at:=xx+17+skip
			line(xx+7,y+5,at,y-9,STRAW,2)
			line(at,y-9,at,y+2,LINE)
			paper_light(at,y+4,true)
	r(x,47,3,3,LIGHT)

func _fall(count:int)->void:
	for i:int in count:
		var n:=C._hash(i,707,41)
		var x:=roundi(n%240+14*cos(beat*2+i))
		var y:=posmod(roundi(n%108+cycle*108),108)-6
		if stage==2 and x>86 and x<166:continue
		var d:=roundi(cos(beat*6+i))
		r(x,y,3,1,EMBER if i%2==0 else GOLD)
		dot(x+d+1,y-1,VERMILION)
		dot(x+1,y+1,RUST)

func _maple(x:int,y:int)->void:
	line(x,y,x+1,y-26,INK,4)
	for i:int in 7:
		var k:=C._hash(i,x,51)
		var xx:=x-21+k%41
		var yy:=y-14-k%24
		line(x,y-5,xx,yy,LINE,2)
		oval(xx,yy,11,9,WINE)
		oval(xx,yy-3,10,7,RUST)
		for j:int in 19:
			var n:=C._hash(j,k,46)
			var px:=xx-9+n%19
			var py:=yy-10+n%11
			r(px,py,3+n%3,2,VERMILION if j%2 else BERRY)
			r(px+1,py-1,2,1,TANGERINE if n%4 else EMBER)
