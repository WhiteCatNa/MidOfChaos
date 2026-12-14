extends "res://CinemaArt.gd"
## 冬网影. A little paper fish swings in the stove's draught. The kitten
## from the banyan tea stand knows where the last fish is hiding.
const LOG:=Color("573347")
const DYE:=Color("ae5b47")
const SILK:=Color("ffca80")
const RED:=Color("cc5338")
const CREAM:=Color("ffe4b8")
const LACQUER:=Color("87383b")
const PITCH:=Color("372435")
const WALL_SHADOW:=Color("80414b")
const ICE:=Color("e7fffa")
const TABBY:=Color("f39345")

func paint_set()->void:
	# Seaward window, wall of oiled paper, then the hearth on the right.
	horizon(3,28,20,48)
	headland(43,32,1,AZURE,ICE,7)
	headland(46,17,15,TEAL,FROST,41)
	hamlet(4,47,DEEP,7,true)
	for i:int in 6:
		var x:=4+i*10
		r(x,38+i%3,10,2,FROST)
	water(47,3,28)
	if stage==1:
		_screen(48,231,5,94)
		_slats(3,40,84)
		_mesh(-13,55,11)
		_post(228)
		return
	_screen(80,180,7,72)
	_slats(5,74,64)
	_floor()
	r(174,0,66,74,PITCH)
	for i:int in 6:
		var n:=i*10+177
		r(n,0,9,70,BARK)
		r(n+1,0,5,66,CLAY)
		r(n,0,1,64,DYE)
		r(n+2,23+i,1,12,WOOD)
	_mesh(2,85,10)
	_heater()
	_mat()
	for x:int in [-5,75,172,235]:_post(x)
	for y:int in [1,68]:
		r(0,y,174,5,INK)
		r(0,y,173,2,WOOD)
		r(0,y+1,171,1,HONEY)
	r(2,68,74,2,FROST)
	for i:int in 21:
		var n:=C._hash(i,0,46)
		oval(4+n%71,67,2+n%5,1+n%3,FROST)

func _screen(x:int,end:int,top:int,bottom:int)->void:
	r(x,0,end-x,HIGH,PITCH)
	r(x+2,top,end-x-4,bottom-top,DYE)
	var cx:=x+(end-x)*2/3
	for j:int in 5:
		var rx:=(end-x)*(11-j)/16
		var ry:=(bottom-top)*(15-j*2)/16
		var mid:=(top+bottom)/2
		for v:int in range(top+1,bottom):
			var width:=roundi(rx*sqrt(maxf(0.,1.-pow(float(v-mid)/ry,2))))
			var start:=maxi(cx-width,x+2)
			r(start,v,mini(cx+width,end-3)-start,1,[TAN,LIGHT,SILK,BUTTER,CREAM][j])
	for i:int in range(x+4,end-2,14):
		for j:int in range(top+2,bottom-1,15):
			var n:=C._hash(i,j,67)
			r(i+n%7,j+n%5,1+n%4,1,IVORY if i>cx-18 else LIGHT)
	for u:int in [x+2,end-10]:
		r(u,top,6,bottom-top,BARK)
		r(u+1,top,1,bottom-top,OAK)
		r(u+5,top,1,bottom-top,HONEY)
		for y:int in range(top+4,bottom,12):
			r(u-2,y,10,2,LOG)
			dot(u+3,y,BUTTER)
	r(x,top-1,end-x,3,LOG)
	r(x,top,end-x,1,HONEY)

func _post(x:int)->void:
	r(x,0,9,76,INK)
	r(x+1,0,7,73,LOG)
	r(x+2,0,3,71,WOOD)
	r(x+2,0,1,72,HONEY)
	for y:int in [5,58,71]:
		r(x-1,y,11,4,INK)
		r(x,y,9,2,OAK)
		r(x+1,y,3,1,GOLD)

func _slats(left:int,right:int,low:int)->void:
	for x:int in [left,(left+right)/2,right]:
		r(x,0,4,low+4,NAVY)
		r(x+1,0,1,low+4,STONE)
	for y:int in [16,low,low+2]:
		r(left,y,right-left,3,INK)
		r(left,y+1,right-left,1,SLATE)
	for x:int in range(left,right-4,8):
		oval(x,13,5,4,FROST)
		oval(x+1,12,4,3,ICE)
		r(x+2,16,1,3+x%7,FROST)

func _floor()->void:
	r(0,70,240,27,PITCH)
	for j:int in range(4):
		var y:=71+j*7
		r(0,y,240,6,LOG)
		r(106-j*15,y,110+j*17,6,BARK)
		r(166-j*11,y,58+j*14,5,WOOD)
		for i:int in 7:
			var n:=C._hash(j,i,23)
			var x:=n%241
			r(x,y+1+n%3,3+n%15,1,DYE if x>129 else BARK)
			r(65*i+j%2*33,y,2,6,PITCH)

func _mesh(first:int,last:int,depth:int)->void:
	for x:int in range(first,last):
		var t:=float(x-first)/(last-first)
		var y:=roundi(4+depth*4*t*(1.-t))
		r(x,y,1,3,INK)
		dot(x,y,HONEY)
		if (x-first)%9==2:
			oval(x,y+1,3,3,INK)
			oval(x,y+1,2,2,EMBER)
			r(x-1,y,2,1,BUTTER)
			var rows:=1+roundi(3*t*t)
			var yy:=y+3
			for i:int in rows:
				for side:int in [-1,1]:
					line(x,yy,x+5*side,yy+7,NAVY)
					line(x+5*side,yy+7,x,yy+14,NAVY)
					dot(x+5*side,yy+7,TAN)
				yy+=14
			r(x-1,yy,3,3,INDIGO)
			dot(x,yy,HONEY)

func _heater()->void:
	oval(204,77,29,4,LINE)
	r(209,0,12,51,INK)
	r(210,0,9,50,NAVY)
	r(212,0,2,48,STONE)
	for y:int in [12,29]:
		r(207,y,16,5,PITCH)
		r(208,y+1,14,1,FOG)
		dot(209,y+1,BUTTER)
	for x:int in [186,217]:
		r(x,64,6,14,INK)
		r(x-2,76,10,2,COAL)
	r(183,40,43,33,INK)
	r(185,42,39,27,LACQUER)
	r(186,42,35,25,RED)
	r(187,42,1,24,TANGERINE)
	for y:int in [39,67]:
		r(180,y,49,6,INK)
		r(182,y+1,45,3,COAL)
		r(183,y+1,41,1,SLATE)
	r(190,47,28,18,PITCH)
	r(192,49,24,14,INK)
	r(219,52,5,2,OAK)
	r(219,51,5,1,BUTTER)
	# Tea kettle with a bending spout.
	oval(196,30,9,9,INK)
	oval(196,30,7,7,CLAY)
	oval(196,34,11,6,INK)
	oval(195,34,9,5,TEAL)
	oval(194,33,6,3,BLUE)
	r(189,32,3,2,FOAM)
	line(186,34,181,27,INK,3)
	line(187,34,182,28,BLUE,2)
	r(180,26,6,2,INK)
	r(188,28,17,2,INK)
	r(191,28,9,1,AIR)
	r(194,25,4,3,INK)

func _mat()->void:
	oval(112,83,66,11,PITCH)
	for i:int in 6:
		oval(112,82,64-8*i,10-i,[VERMILION,GOLD,BARK,BLUE,TEAL,DEEP][i])
	for i:int in 16:
		var a:=TAU*i/16
		r(112+roundi(56*cos(a)),82+roundi(8*sin(a)),3,1,IVORY)
	for i:int in 3:
		r(8+i*12,74-i*2,14,9,INK)
		r(9+i*12,75-i*2,12,6,CLAY)
		oval(11+i*12,78-i*2,3,3,STRAW)
		oval(11+i*12,78-i*2,1,1,BARK)

func paint_moving()->void:
	_snow(39 if stage==1 else 72)
	if stage==1:
		if track==0:
			var x:=86+roundi(6*sin(beat*2))
			var y:=46+roundi(sin(beat*4))
			_fish(162+roundi(5*sin(beat*2)),48,26,false)
			_fish(x,y,22,true)
			line(92,0,x-2,y-15,LINE)
			oval(x-2,y-15,3,3,INK)
			oval(x-2,y-15,2,2,HONEY)
			dot(x-3,y-16,WHITE)
		else:
			var wave:=roundi(8*sin(beat*3))
			_fish(104+wave,33+roundi(3*cos(beat*6)),25,false)
			_pounce(wave)
		return
	_fire()
	var bob:=roundi(2*sin(beat*4))
	var tail:=roundi(3*sin(beat*2))
	_fish(54+tail,42+bob,11,true)
	line(47,16,54+tail,36+bob,LOG)
	if stage==0:
		_fish(115+tail*2,29+bob,16,false)
		_watching(142,78)
	else:
		for i:int in 5:
			var k:int=[3,43,6,54,42][i]
			_fish(100+k+roundi(3*sin(beat*2+i)),15+i*8+roundi(1.5*sin(beat*4+i)),5+i%3*2,false)
		_sleeping(110,78)
		_saucer(163,85)
		if track==1:
			# A paw-shaped print on the warm paper.
			oval(122,39,3,2,DYE)
			for i:int in 4:oval(118+i*3,36-(1 if i in [1,2] else 0),1,1,DYE)
		else:
			_fish(95+tail,49+bob,7,true)
			line(79,23,95+tail,45+bob,LINE)

func _snow(end:int)->void:
	for i:int in 58:
		var n:=C._hash(i,98,63)
		var y:=posmod(n+int(cycle*46*(1+i%2)),46)+18
		var x:=4+posmod(n/13+roundi(4*sin(beat*2+i)),end-5)
		if x>6 and absi(x-end/2-2)>3:
			r(x,y,1+i%2,1,ICE)
			if i%6==0:dot(x+1,y+1,FOAM)

func _fire()->void:
	r(192,50,24,12,RUST)
	for i:int in range(0,21,3):
		var height:=roundi(5+3*sin(beat*8+i)+2*sin(beat*12+i*.3))
		r(193+i,62-height,3,height,EMBER)
		r(194+i,61-height,1,height,TANGERINE)
		r(193+i,62-height/2,3,height/2,GOLD)
		r(193+i,60,3,2,LIME)
	for i:int in [196,203,210]:r(i,49,1,14,LINE)
	for i:int in 12:
		var y:=posmod(i*2+int(beat*24/TAU*3),24)
		var x:=182+roundi((y/8.+1)*sin(beat*3-y*.31))
		r(x,25-y,1+i%3,2,IVORY if y<14 else LIGHT)

func _fish(x:int,y:int,k:int,paper:bool)->void:
	var edge:=LACQUER if paper else WALL_SHADOW
	var base:=RED if paper else WALL_SHADOW
	var tip:=EMBER if paper else WALL_SHADOW
	var cut:=BUTTER if paper else SILK
	var wiggle:=roundi(k*.085*sin(beat*6+x*.03))
	for i:int in range(k):
		var xx:=x+k-2+i
		var dy:=roundi(k*.18+i*.45)
		var py:=y+roundi(wiggle*i/float(k))
		r(xx,py-dy,2,dy*2+1,edge)
		if i<k-1:r(xx,py-dy+1,1,dy*2-1,tip if i%3 else base)
	for i:int in range(k/2):
		var xx:=x-k/3+i
		r(xx,y-k/2-i,2,i+3,base)
		r(xx,y+k/2-3,2,i+2,tip)
	oval(x,y,k,k*2/3,edge)
	oval(x,y,k-1,maxi(1,k*2/3-1),base)
	oval(x-k/2,y-k/6,maxi(1,k/6),maxi(1,k/6),cut)
	if k<13:
		if k>7 and paper:
			r(x+2,y-2,1,5,BRASS_COLOR)
			r(x,y,5,1,LIME)
		return
	oval(x-k/2,y-k/6,k/10,k/10,PITCH if paper else edge)
	for i:int in range(-k/2,k/2):
		dot(x-k/3+roundi(2*cos(PI*i/k)),y+i,cut)
	if paper:
		for i:int in 3:
			line(x+k+3,y+wiggle,x+k*2-3,y-k/3+i*k/3+wiggle,BUTTER)
	for i:int in 6:
		var a:=i*TAU/6
		var delta:=maxi(3,k/3)
		line(x+k/3,y,x+k/3+roundi(cos(a)*delta),y+roundi(sin(a)*delta),cut,2 if k>20 else 1)
	oval(x+k/3,y,1,1,edge)
	r(x-k+1,y+k/7,k/6,1,cut)
	if k>22:
		for i:int in 4:
			oval(x-2+i*4,y+11-2*absi(i-2),1,1,cut)

func _ears(x:int,y:int,k:int)->void:
	for side:int in [-1,1]:
		for i:int in range(k-1,-1,-1):
			var cx:=x+side*(k*4/5-roundi(i*.32))
			var depth:=k-i if side<0 else k-i-1
			var width:=1+i/2
			r(cx-width,y-k/2-depth,width*2+1,2,PITCH)
			r(cx-width+1,y-k/2-depth+1,width*2-1,3,RED)
			if width>=3:r(cx-width+2,y-k/2-depth+2,width*2-3,3,PETAL)

func _watching(x:int,y:int)->void:
	oval(x,y,16,5,INK)
	for i:int in 27:
		var yy:=y-2-roundi(i*.28+3*sin(beat*2-i*.17)+maxi(i-21,0))
		oval(x+5+i,yy,3,3,INK)
		oval(x+4+i,yy,2,2,CREAM if i>21 else RED if i%7<3 else TANGERINE)
	oval(x,y-10,11,12,PITCH)
	oval(x,y-10,10,11,TABBY)
	for i:int in 3:r(x-6,y-15+i*4,11-i*2,2,RED)
	var cx:=x-5+roundi(2*sin(beat*2))
	var cy:=y-24+roundi(1.25*cos(beat*4))
	_ears(cx,cy,12)
	oval(cx,cy,13,10,INK)
	oval(cx,cy-1,12,9,TABBY)
	for j:int in range(-1,2):r(cx+j*4-1,cy-10,2,5-j%2,RED)
	oval(cx-9,cy+2,5,5,CREAM)
	oval(cx-8,cy-2,2,3,INK)
	dot(cx-9,cy-4,WHITE)
	r(cx-15,cy+1,3,2,LOG)
	line(cx-10,cy+2,cx-18,cy+3,PITCH)
	line(cx-10,cy+3,cx-17,cy+6,PITCH)
	r(x-12,y-18,22,3,RED)
	r(x-12,y-15,7,6,CREAM)
	oval(x-11,y-15,3,3,LINE)
	oval(x-11,y-15,2,2,GOLD)
	dot(x-12,y-16,WHITE)
	for i:int in [-1,1]:
		oval(x-4+i*7,y-1,5,3,PITCH)
		oval(x-4+i*7,y-2,4,3,CREAM)

func _pounce(wave:int)->void:
	var reach:=pow(maxf(cos(beat*3+.4),0.),3.)
	var x:=181+wave/4
	var y:=68-roundi(4*reach)
	oval(x+7,y+36,36,28,INK)
	oval(x+7,y+36,34,26,TABBY)
	_ears(x,y,30)
	oval(x,y,33,26,INK)
	oval(x,y-1,31,24,TABBY)
	for i:int in range(-1,2):
		var left:=x-6+i*8
		for j:int in 11:r(left+j/5,y-25+j,5-j/3,1,RED)
	for i:int in range(3):r(x+18+i*3,y-8+i*6,10-i*2,2,RED)
	oval(x-9,y+11,20,12,CREAM)
	for side:int in [-1,1]:
		var xx:=x-10+side*11
		var yy:=y-4
		oval(xx,yy,6,8,PITCH)
		oval(xx,yy-1,5,6,MINT)
		oval(xx-2,yy-3,3,5,INK)
		oval(xx-3,yy-6,1,1,WHITE)
		dot(xx-1,yy-4,FOAM)
		for i:int in 3:
			line(x-10+side*9,y+8+i*3,x-10+side*(26+i*2),y+5+i*6,INK)
		line(x-11,y+11,x-11+side*4,y+13,PITCH)
		line(x-11+side*4,y+13,x-11+side*6,y+11,PITCH)
	oval(x-11,y+7,3,2,BERRY)
	dot(x-12,y+6,PALE)
	r(x-20,y+23,44,5,RED)
	oval(x-9,y+27,5,5,STRAW)
	r(x-13,y+26,9,1,BUTTER)
	var xx:=102+roundi(5*reach)
	var yy:=70-roundi(26*reach)
	# Bring the lifted foreleg back into the shoulder at the lower right.
	for i:int in range(50):
		var a:=xx+i
		var mid:=roundi(lerpf(yy+2.,98.,i/49.))
		var spread:=11+roundi(6*reach)
		r(a,mid-spread,2,2*spread+1,PITCH)
		r(a,mid-spread+2,2,2*spread-3,CREAM if i<15 else RED if i%12<4 else TABBY)
		r(a,mid+spread-4,1,3,LIGHT if i<15 else EMBER)
	oval(x-14,y+37,27,12,TABBY)
	oval(xx,yy,15,14,PITCH)
	oval(xx,yy,14,13,CREAM)
	oval(xx,yy+1,7,5,PINK)
	for i:int in 4:
		var px:=xx-11+i*7
		var py:=yy-7-(4 if i in [1,2] else 0)
		oval(px,py,5,6,LINE)
		oval(px,py+1,4,6,WHITE)
		oval(px,py,2,3,PINK)

func _sleeping(x:int,y:int)->void:
	var chest:=roundi(sin(beat*3))
	oval(x,y,32,7,INK)
	oval(x-5,y-9,27,13+chest,INK)
	oval(x-5,y-9,26,12+chest,TABBY)
	for i:int in 4:
		var xx:=x-24+i*7
		var yy:=y-20+(4 if i==0 else 0)-chest
		line(xx,yy,xx+3,yy+6,RED,3)
	var cx:=x+16
	var cy:=y-11-chest
	_ears(cx,cy,14)
	oval(cx,cy,15,11,PITCH)
	oval(cx,cy,14,10,TABBY)
	for i:int in [-1,0,1]:r(cx+i*4-1,cy-10,2,4,RED)
	oval(cx,cy+4,10,6,CREAM)
	for side:int in [-1,1]:
		var xx:=cx+6*side
		r(xx-2,cy,5,2,INK)
		dot(xx-3,cy-1,INK)
		dot(xx+3,cy-1,INK)
		oval(xx+side*3,cy+3,2,1,PINK)
		line(xx+side*5,cy+4,xx+side*11,cy+3,LOG)
	r(cx-1,cy+3,3,2,RUST)
	for edge:bool in [true,false]:
		for i:int in 37:
			var yy:=y-5+roundi(7*sin(i*PI/47)+sin(beat*2)*maxi(0,i-29)/3)
			if edge:oval(x-30+i,yy,4,4,PITCH)
			else:oval(x-30+i,yy,3,3,CREAM if i>28 else RED if i%9<4 else TABBY)
	oval(cx-2,y,6,3,CREAM)

func _saucer(x:int,y:int)->void:
	oval(x,y,17,5,PITCH)
	oval(x,y-2,16,4,BLUE)
	oval(x,y-3,17,4,FOAM)
	oval(x,y-3,15,3,IVORY)
	oval(x,y-3,6,2,TEAL)
	r(x+5,y-5,3,5,TEAL)
	dot(x-3,y-3,WHITE)
	r(x-13+roundi(sin(beat*4)*3),y-4,4,1,WHITE)
