extends "res://CinemaArt.gd"
## 伏旱灯. Two ways of finding the old watercourse. The wheel only turns
## once the sluice is carrying water again.
const LUSH:=Color("218775")
const UMBER:=Color("99594a")
const MELON:=Color("466e52")
const DIRT:=Color("b86c41")
const BUTTERCUP:=Color("ffea65")
const NIGHT_CROP:=Color("1e5553")
func paint_set()->void:
	if stage==0 or stage==2:
		var wet:=stage==2
		horizon(2 if wet else 1,116 if wet else 136,18 if wet else 24,43)
		headland(45,37,4,BLUE if wet else DUSK,FOAM if wet else PINK,133)
		headland(46,19,3,DEEP if wet else WINE,TEAL if wet else LILAC,111)
		hamlet(91,46,BARK if wet else RUST,8,wet)
		_fields(wet)
		_cottage(164,62,wet)
		for i:int in 3:
			sapling(222+i*9,60,19+3*i,[NAVY,DEEP_LEAF,NIGHT_CROP,FOAM] if wet else [ROOT,LEAF,GREEN,TIP])
		for i:int in 5:
			sapling(4+i*7,56,17+i%2*8,[NAVY,DEEP,TEAL,FOAM] if wet else [ROOT,LEAF,GREEN,TIP])
		_bamboo(false)
		if wet:water(79,2,30)
		else:_cracks()
	elif track==0:
		horizon(2,185,22,53)
		headland(54,55,5,TEAL,BLUE,185)
		headland(55,33,1,NAVY,DEEP,185)
		water(54,2,185)
		_bamboo(true)
	else:
		r(0,0,WIDE,HIGH,NAVY)
		for i:int in 52:
			var n:=C._hash(i,15,24)
			oval(n%240,n%78,10+n%15,5+n%13,[TEAL,NIGHT_CROP,DEEP_LEAF,DEEP][i%4])
		for i:int in 19:
			var x:=i*16-7
			r(x,0,5,HIGH,DEEP_LEAF)
			r(x+1,0,1,HIGH,NIGHT_CROP)
			for j:int in 4:
				r(x-1,j*25+i%16,7,2,NAVY)
		r(0,70,WIDE,26,INK)
		for i:int in 34:
			var n:=C._hash(i,71,31)
			oval(n%240,75+n%20,11,4,LINE)
			r(n%240,72+n%20,9,2,WOOD)
		_crock()
		_bamboo(true)

func paint_moving()->void:
	if stage==0:
		birds(147,13,INDIGO)
		_wheel(51,59,0.)
		_gardener(99,73)
		_twinkles(21,59)
		_vines(false)
	elif stage==1:
		if track==0:
			ripples(54,2,185)
			_gate()
			_hand_light()
			_twinkles(51,24)
		else:
			_twinkles(24,32)
			_spout()
			_drop()
			_shoot(184,85,21,false)
			_shoot(196,89,16,true)
	else:
		ripples(79,2,30)
		_wheel(51,59,beat*.5)
		for i:int in 18:
			var t:=fposmod(i*.618+cycle*6,1.)
			var x:=roundi(72.+t*(12+i%6))
			var y:=roundi(71.+t*t*10-4*t)
			r(x,y,1,1+i%2,FOAM if i%3 else FROST)
		if track==0:
			_gardener(146,72)
		else:
			_cachepots(133,70)
		_twinkles(53,42)
		_vines(true)

func _fields(wet:bool)->void:
	r(0,46,WIDE,50,DEEP_LEAF if wet else DIRT)
	for i:int in 6:
		var base:=45+i*7
		for x:int in 240:
			var y:=base+roundi(sin(x*.04+i*.3)*2)
			r(x,y,1,6,TEAL if wet else UMBER)
			r(x,y,1,3,MELON if wet else OAK)
			dot(x,y,LUSH if wet else STRAW)
			if x%4==0:
				r(x,y+1,1,2,FOAM if wet else GOLD)
				dot(x+1,y,TIP if wet else CLAY)
	for x:int in range(100,160,6):
		r(x,52,2,12,DEEP_LEAF if wet else BARK)
		r(x,52,1,12,GREEN if wet else HONEY)
	line(96,55,162,53,INK)
	line(96,57,162,55,OAK)
	r(85,69,85,7,LINE)
	r(85,69,85,4,CLAY if wet else OAK)
	r(85,69,85,1,TAN if wet else GOLD)
	for i:int in range(86,170,9):
		r(i,70,1,3,BARK)
		dot(i+1,71,BRASS_COLOR)

func _cracks()->void:
	r(0,76,WIDE,20,DIRT)
	for x:int in range(0,240,19):
		var n:=C._hash(x,10,321)
		var dx:=x+3+n%9
		var py:=79+n%4
		line(x+2,76,dx,py,UMBER)
		line(dx,py,x+n%6,86,WOOD)
		line(x+n%6,86,x+14-n%11,95,WOOD)
		line(dx,py,x+15,py+(n/44)%5,UMBER)
		r(x+5,78,7+n%5,1,HONEY)
		r(x+7,85+n%7,4,1,STRAW)

func _cottage(x:int,y:int,night:bool)->void:
	r(x,y-22,47,23,INK)
	r(x+2,y-21,43,19,LINE if night else TAN)
	for px:int in [x+4,x+32]:
		r(px,y-17,10,12,BARK)
		r(px+1,y-16,8,9,BUTTER if night else DEEP)
		r(px+2,y-16,5,5,WHITE if night else TEAL)
		r(px,y-12,10,1,WOOD)
		r(px+5,y-16,1,9,BARK)
	r(x+16,y-18,13,18,INK)
	r(x+17,y-17,10,16,CLAY if night else BARK)
	r(x+17,y-17,5,16,TANGERINE if night else WOOD)
	for xx:int in [x,x+13,x+29,x+45]:
		r(xx,y-24,3,25,LINE)
		r(xx,y-22,1,22,WOOD if night else OAK)
	for i:int in range(11):
		r(x-6+i,y-22-i,59-2*i,1,[INK,BARK,NAVY,DEEP,TEAL,DEEP,TEAL,DEEP,TEAL,BLUE,INK][i])
	for k:int in range(11):
		line(x-5+k*5,y-24,x+3+k*3,y-31,TEAL if night else BLUE)
		dot(x-5+k*5,y-24,FOAM if night else TAN)
	r(x+1,y-33,44,2,NAVY)
	r(x+1,y-33,44,1,FOAM if night else STRAW)
	paper_light(x+1,y-11,night)

func _wheel(x:int,y:int,angle:float)->void:
	var colors:=[INK,WOOD,OAK,LINE,INK]
	r(0,y-10,47,6,LINE)
	r(0,y-9,47,2,FOAM if stage==2 else OAK)
	for k:int in 5:
		var radius:=25-k
		for i:int in 160:
			var a:=i*TAU/160.
			dot(x+roundi(cos(a)*radius),y+roundi(sin(a)*radius),colors[k])
	for i:int in 12:
		var phi:=angle+i*TAU/12.
		var dx:=cos(phi)
		var dy:=sin(phi)
		line(x,y,x+roundi(dx*22),y+roundi(dy*22),INK,2)
		line(x,y,x+roundi(dx*22),y+roundi(dy*22),OAK)
		var px:=x+roundi(dx*24)
		var py:=y+roundi(dy*24)
		line(px-roundi(dy*3),py+roundi(dx*3),px+roundi(dy*3),py-roundi(dx*3),LINE,4)
		line(px-roundi(dy*3),py+roundi(dx*3),px+roundi(dy*3),py-roundi(dx*3),HONEY,2)
		if stage==2 and py>y+7:
			line(px,py,px,py+4,MINT)
		dot(px,py,BUTTER)
	for side:int in [-1,1]:
		line(x,y,x+side*17,y+26,INK,4)
		line(x,y,x+side*17,y+26,CLAY,2)
		glow(x+side*17,y+27,4,[LINE,OAK])
	glow(x,y,6,[INK,CLAY,HONEY,INK,GOLD])
	if stage==2:
		r(22,y+27,68,1,TEAL)
		r(25,y+28,58,1,BLUE)
		r(34,y+30,39,1,FOAM)

func _gardener(x:int,y:int)->void:
	# Straw hat, faded indigo apron and a lamp carried above the ditch.
	oval(x,y,7,1,LINE)
	r(x-4,y-6,3,6,INDIGO)
	r(x+1,y-5,3,5,NAVY)
	r(x-5,y-15,10,12,INK)
	r(x-4,y-14,7,9,BLUE)
	r(x-3,y-14,2,7,FOAM)
	r(x-4,y-8,8,2,TEAL)
	oval(x,y-17,5,6,LINE)
	r(x,y-19,5,5,LIGHT)
	dot(x+3,y-18,INK)
	r(x+2,y-18,1,2,INK)
	dot(x+4,y-16,PINK)
	r(x-4,y-14,7,2,FOAM)
	oval(x,y-21,9,2,BARK)
	oval(x-1,y-22,8,2,HONEY)
	oval(x,y-23,5,4,OAK)
	r(x-4,y-25,6,2,GOLD)
	r(x-7,y-22,13,1,BUTTER)
	line(x+3,y-13,x+9,y-12,BLUE,3)
	r(x+9,y-12,2,2,LIGHT)
	var swing:=roundi(1.4*sin(beat*2))
	line(x+10,y-11,x+11+swing,y-8,LINE)
	paper_light(x+12+swing,y-5,true)

func _gate()->void:
	for i:int in 10:
		var x:=i*11 if i<8 else 143+(i-8)*12
		var y:=64-i%3 if i<8 else 67
		oval(x,y,10,10,NAVY)
		oval(x,y-2,9,9,STONE)
		oval(x-2,y-5,7,5,SLATE)
		r(x-5,y-9,5,1,FOG)
		r(x-6,y+9,15,1,TEAL)
		if i%3==0:
			for k:int in 6:line(x-4+k,y-8,x-8+k*2,y-13-k%4,NIGHT_CROP)
	for x:int in [84,136]:
		timber(x,18,11,55,true)
		r(x,22,11,2,OAK)
		r(x,64,11,3,INK)
		r(x,58,11,2,TEAL)
	timber(77,20,79,9)
	oval(115,24,10,10,LINE)
	oval(115,24,8,8,CLAY)
	for i:int in 4:
		var phi:=i*PI/2+.37
		line(114,23,114+roundi(cos(phi)*11),23+roundi(sin(phi)*11),INK,3)
		line(114,23,114+roundi(cos(phi)*10),23+roundi(sin(phi)*10),HONEY)
	r(113,3,4,45,LINE)
	r(114,3,2,44,OAK)
	for y:int in range(38,67,6):timber(94,y,43,6)
	for i:int in 6:r(103+i*4,56-i%3,1,8,TEAL)
	for i:int in 9:
		var xx:=97+i*4
		var yy:=67+int(i%4)+roundi(.6*sin(i+beat*2))
		oval(xx,yy,5,4,DEEP_LEAF)
		var top:=9+C._hash(i,23,384)%11
		var dx:=roundi(sin(i*1.42)*6)
		line(xx,yy,xx+dx,yy-top,LEAF,2)
		line(xx,yy-1,xx+dx,yy-top,SPRIG)
		oval(xx+dx,yy-top,1,3,GOLD if i%3 else HONEY)
		r(xx-1,yy+4,7,1,FOAM)

func _hand_light()->void:
	var dx:=roundi(2*cos(beat*2))
	r(24,0,6,31,LINE)
	r(24,0,2,31,OAK)
	for x:int in [12,44]:line(26,26,x+dx,44,BARK,2)
	line(26,27,13+dx,44,BRASS_COLOR)
	oval(30+dx,61,22,23,LINE)
	oval(30+dx,60,20,21,RUST)
	oval(29+dx,59,17,19,TANGERINE)
	oval(28+dx,58,12,17,GOLD)
	oval(26+dx,57,8,13,LIME)
	for i:int in range(45,79,6):
		var width:=17 if i in [45,75] else 20
		r(30+dx-width,i,width*2,1,DIRT)
	r(15+dx,36,31,7,INK)
	r(15+dx,37,30,2,OAK)
	r(18+dx,78,24,5,INK)
	r(19+dx,80,18,1,HONEY)
	r(28+dx,83,4,12,VERMILION)

func _twinkles(n:int,top:int)->void:
	for i:int in n:
		var hashval:=C._hash(i,202,99)
		var phi:=beat*(2+i%3)+i*7.
		var k:=sin(phi)
		var x:=hashval%232+roundi(7*cos(i+beat))
		var y:=top+hashval/23%(HIGH-top)+roundi(3*sin(beat*2.+i))
		if k>.91 and i%2==0:speck(x,y,WHITE,BUTTERCUP,2)
		elif k>.64:speck(x,y,BUTTERCUP,SPRIG)
		elif k>-.1:dot(x,y,BUTTER)
		else:dot(x,y,GREEN)

func _bamboo(close:bool)->void:
	for i:int in 4:
		var x:=(227 if close else 231)+i*5
		var y:=33+i*6
		line(x,-1,x-4,y,INK,4)
		line(x,-1,x-4,y,NIGHT_CROP,3)
		for j:int in 4:
			var px:=x+4-j*11
			line(x,y-6,px,y-j*8,DEEP_LEAF,2)
			for k:int in 6:
				var xx:=px+k*2-6
				var yy:=y-j*8
				line(px,yy,xx-5,yy+10-k,LEAF if stage==0 else DEEP_LEAF,2)
				dot(xx-4,yy+6,GREEN if stage==0 else TEAL)

func _vines(night:bool)->void:
	for i:int in 8:
		var x:=170+i*11
		var y:=79+i%5*2
		r(x,y-13,2,26,INK)
		line(x,y-11,x+13,y-10,WOOD,2)
		var leaf:Color=TEAL if night else GREEN
		for j:int in 4:
			var n:=C._hash(i,j,66)
			var yy:=y+n%11-5
			oval(x+j*3,yy,7,6,DEEP_LEAF)
			oval(x+j*3-1,yy-2,5,4,leaf)
			line(x+j*3-1,yy-2,x+j*3+2,yy+1,TEAL if night else TIP)
		if not i%2:
			glow(x+2,y+3,7,[INK,LEAF,MELON,LUSH] if night else [ROOT,LEAF,GREEN,SPRIG])
			for k:int in [-3,0,3]:
				r(x+2+k,y,1,7,DEEP_LEAF if night else LEAF)
			dot(x-1,y,MINT if night else TIP)
	if night:
		oval(148,98,61,11,NAVY)
		oval(161,97,68,9,DEEP_LEAF)
		oval(165,99,70,8,NIGHT_CROP)
	for i:int in 6:
		var x:int=[103,110,123,145,150,162][i]
		_shoot(x,91+i%4,[11,6,9,7,11,8][i],night)

func _shoot(x:int,y:int,length:int,green:bool)->void:
	var bend:=roundi(1.1*sin(beat*2.+x))+posmod(x,4)-2
	oval(x+1,y,4,1,NAVY if green else UMBER)
	var mid:=x+bend
	line(x,y,mid,y-length,LEAF if green else WOOD,2)
	line(x,y,mid,y-length,GREEN if green else HONEY)
	var a:Color=TIP if green else STRAW
	var scale:=2 if length>14 else 1
	for side:int in [-1,1]:
		var ty:=y-length+(side+1)*scale
		var px:=mid+side*(3+length/5)
		var lift:=(2+posmod(x*side,3))*scale if green else -2*scale
		line(mid,ty,px,ty-lift,GREEN if green else DIRT,2*scale)
		oval(px-side,ty-lift,2*scale,scale,SPRIG if green else OAK)
		line(mid,ty,px,ty-lift,a)
		dot(px+side,ty-lift,LIME if green else HONEY)
	if green and length>8:
		oval(mid,y-length-2,scale,3*scale,GREEN)
		r(mid,y-length-4*scale,1,3*scale,TIP)

func _spout()->void:
	# Split bamboo tube with a hollow mouth.
	for i:int in range(105):
		var y:=6+roundi(i*.21)
		r(i,y,1,16,INK)
		r(i,y+1,1,13,MELON)
		r(i,y+2,1,6,SPRIG)
		r(i,y+2,1,2,TIP)
		if i%33<4:
			r(i,y-1,1,18,DEEP_LEAF)
			r(i,y,1,11,STRAW)
	oval(104,35,5,9,LINE)
	oval(104,34,5,8,BUTTER)
	oval(105,34,3,6,INK)
	r(102,38,5,2,TEAL)
	r(104,39,3,2,MINT)
	for j:int in 4:
		line(28+j,12,24+j,28,INK,2)
		line(28+j,12,24+j,28,HONEY)

func _crock()->void:
	var _pot_sky:=img.get_region(Rect2i(60,30,92,27))
	oval(107,83,55,7,INK)
	oval(107,61,38,26,INK)
	oval(107,60,36,25,BLUE)
	oval(103,57,32,24,FOAM)
	oval(99,55,25,22,IVORY)
	# Only the lower hemisphere is outside the rim. Restore bamboo above it.
	img.blit_rect(_pot_sky,Rect2i(0,0,92,27),Vector2i(60,30))
	for x:int in range(78,139,7):
		oval(x,74,3,4,TEAL)
		dot(x-1,73,FOAM)
	oval(107,61,40,10,INK)
	oval(107,60,39,9,HAZE)
	oval(107,59,38,8,WHITE)
	oval(107,59,35,7,LINE)
	oval(107,60,34,5,TEAL)
	oval(106,60,31,4,BLUE)
	r(79,57,17,2,MINT)
	r(110,63,18,1,FOAM)

func _drop()->void:
	var t:=fposmod(3*cycle,1.)
	if t<.48:
		var y:=41+roundi(18.*pow(t/.48,2.))
		oval(105,y,2,2 if t<.26 else 3,MINT)
		dot(104,y-1,WHITE)
		if t>.38:r(105,y-5,1,2,FOAM)
	else:
		var travel:=(t-.48)/.52
		var span:=roundi(25*travel)
		oval(105,60,span,roundi(span*.18),MINT)
		oval(105,60,maxi(span-2,0),maxi(roundi(span*.18)-1,0),BLUE)
		if travel<.4:
			r(105,56,1,4,FROST)
			dot(102,55,WHITE)
			dot(108,56,MINT)

func _cachepots(x:int,y:int)->void:
	for i:int in 3:
		oval(x+i*9,y,6,5,TEAL)
		oval(x+i*9-1,y-1,5,4,FOAM)
		oval(x+i*9,y-4,5,2,WHITE)
		oval(x+i*9,y-4,4,1,BLUE)
