extends "res://CinemaArt.gd"
## 春汛纪. A green lamp seen from shore, a folded ferry ticket and a late class.
const INLET:=Color("247480")
func paint_set()->void:
	if stage==0:
		horizon(0,143,27,47)
		headland(46,38,7,FOAM,FROST,146)
		headland(46,22,2,VIRIDIAN,MINT,151)
		hamlet(178,46,RUST,7)
		water(47,0,143)
	elif stage==1 and track==0:
		horizon(1,75,6,17)
		headland(17,28,3,DUSK,LILAC,75)
		water(17,1,75)
	elif stage==1:
		horizon(1,164,22,54)
		headland(54,32,3,DUSK,PETAL,160)
		headland(54,25,5,INDIGO,WINE,172)
		hamlet(180,54,INK,6,true)
		water(55,1,164)
	else:
		horizon(2,57,21,49)
		headland(49,42,6,TEAL,BLUE,57)
		headland(49,24,3,NAVY,TEAL,57)
		hamlet(63,49,INDIGO,17,true)
		water(50,2,57)

func paint_moving()->void:
	if stage==0:
		ripples(47,0,143)
		birds(98,11,DEEP)
		_ferry(193+roundi(4*sin(beat)),62+roundi(.8*sin(beat*3.)),false)
		quay(85,71)
		_lamp(63,64,1)
		_tree(4,75)
		_paper(115+roundi(12*sin(beat)),74+roundi(2*cos(beat*3)),1)
		_petals(47,5,0)
	elif stage==1 and track==0:
		ripples(17,1,75)
		_shadow_fish(posmod(roundi(cycle*280)+73,280)-20,80+roundi(sin(beat*2)*2))
		_shadow_fish(posmod(roundi(cycle*280)+183,280)-20,35+roundi(cos(beat*2)*2))
		_paper(119+roundi(8*sin(beat)),59+roundi(2*cos(beat*3)),4)
		_petals(27,9,1)
	elif stage==1:
		ripples(55,1,164)
		birds(65,22,INDIGO)
		quay(68,88,false)
		_lamp(52,80,2)
		timber(0,0,144,6)
		r(138,1,3,8,LINE)
		r(127,1,4,8,BRASS_COLOR)
		r(128,1,2,8,LIME)
		_string_bell()
		_petals(11,7,2)
	else:
		ripples(50,2,57)
		_ferry(141+roundi(11*sin(beat)),71+roundi(sin(beat*3)),true)
		quay(40,82,false)
		_lamp(27,75,2)
		if track==0:_paper(85+roundi(12*sin(beat)),83+roundi(2*cos(beat*3)),1)
		else:_petals(6,13,3)
		_bank(true)

func _shadow_fish(x:int,y:int)->void:
	oval(x,y,9,2,TEAL)
	var s:=roundi(2*sin(beat*5))
	line(x-12,y-3+s,x-7,y,TEAL,2)
	line(x-12,y+2+s,x-7,y,TEAL,2)
	r(x-1,y-2,7,1,BLUE)
	dot(x+6,y-1,MINT)

func _paper(x:int,y:int,scale:int)->void:
	var k:=scale
	for i:int in range(5):
		r(x-(10-i)*k,y+(4+i)*k/2,(20-i*2)*k,k,TEAL if i%2 else INLET)
	for i:int in range(6*k):
		var extent:=roundi(10*k-i*.9)
		var yy:=y-3*k+i
		r(x-extent,yy,extent*2,1,INK)
		if i<6*k-1:
			r(x-extent+1,yy,extent*2-2,1,IVORY if i<5*k else TAN)
			r(x,yy,extent-1,1,PETAL)
			r(x-extent+1,yy,maxi(1,extent/4),1,WHITE)
	for i:int in range(6*k):
		var span:=roundi(i*.9)
		r(x-span,y-7*k+i,span*2+1,1,LINE)
		r(x-span+1,y-7*k+i,span,1,LIME)
		r(x+1,y-7*k+i,span-1,1,BLUSH)
	line(x-10*k,y-3*k,x,y+2*k,STRAW,k/2+1)
	line(x+10*k-1,y-3*k,x,y+2*k,BERRY,k/2+1)
	if k>1:
		oval(x-14,y-1,7,6,BERRY)
		oval(x-14,y-1,5,4,IVORY)
		for j:int in 3:r(x-17,y-3+j*2,7-j,1,BERRY)
		for j:int in 3:r(x+9,y+3+j*2,11-j*2,1,WINE)
		r(x+21,y,3,5,VERMILION)
	for i:int in 4:
		var xx:=x+(i-2)*6*k
		r(xx,y+4*k+i%2,2+int(4+3*cos(i+beat*2)),1,FROST)

func _lamp(x:int,y:int,k:int)->void:
	r(x-k*2,y-28*k,k*4,k*35,INK)
	r(x-k,y-26*k,k*2,k*33,BARK)
	r(x-k,y-10*k,k,k*16,CLAY)
	r(x-k*3,y-4*k,k*6,k*3,WOOD)
	for i:int in 3:r(x-k*3,y-(4-i)*k,k*6,1,STRAW)
	r(x-k*6,y-k*29,k*12,k*16,INK)
	r(x-k*5,y-k*28,k*10,k*14,OAK)
	r(x-k*5,y-k*27,k*10,k*12,TEAL)
	r(x-k*4,y-k*26,k*8,k*10,SEA)
	r(x-k*3,y-k*25,k*6,k*8,MINT)
	r(x-k*2,y-k*25,k*4,k*8,LIME)
	r(x-k*2,y-k*25,k*2,k*6,WHITE)
	r(x-k*3,y-k*26,k*6,k,AIR)
	for s:int in [-1,1]:
		r(x+s*5*k,y-27*k,k,13*k,CLAY)
		r(x+s*5*k,y-27*k,k,2*k,GOLD)
	for i:int in 5:
		r(x+(i-8)*k,y-(29+i)*k,(16-2*i)*k,k,INK if i==0 else CLAY if i>2 else RUST)
		r(x+(i-8)*k,y-(29+i)*k,(8-i)*k,k,[BRASS_COLOR,EMBER,TANGERINE,OAK,LIGHT][i])
	r(x-k,y-35*k,2*k,k*3,LINE)
	r(x-k,y-35*k,k,k,GOLD)
	for i:int in 5:
		var dx:=roundi((5+i%3)*k*cos(i+beat))
		var py:=y-(28-i*3)*k+roundi(sin(beat+i)*3)
		dot(x+dx,py,WHITE)

func _ferry(x:int,y:int,night:bool)->void:
	var n:=int(night)
	for i:int in 7:
		var width:=33-i*2
		r(x-width+i*2,y+1+i*2,width*2,1,TEAL if i%3 else BLUE)
		r(x+width/2,y+2+i*2,3+i,1,STRAW if i%2 else WHITE)
	for i:int in range(8):
		r(x-37+i*2,y-6+i,75-i*3,1,INK if i in [0,7] else [VERMILION,BARK,DEEP][mini(2,i/2)])
	r(x-29,y-7,57,1,TAN)
	r(x-21,y-20,43,14,LINE)
	r(x-20,y-18,41,11,OAK)
	for i:int in 6:
		var a:=x-19+7*i
		r(a,y-17,6,9,DEEP)
		r(a+1,y-16,4,7,GOLD if night else FOAM)
		r(a+1,y-16,3,4,WHITE if night else FROST)
		r(a+1,y-10,4,1,EMBER if night else BLUE)
	r(x-24,y-21,49,3,INK)
	r(x-22,y-23,44,3,TEAL)
	r(x-19,y-23,36,1,FOAM)
	r(x-12,y-27,4,5,LINE)
	r(x-13,y-28,6,2,INK)
	r(x+12,y-34,1,12,LINE)
	r(x+11,y-34,2,1,GOLD)
	for i:int in 8:r(x+13+i,y-33+roundi(sin(beat*4+i*.6)),1,4-i/3,DAMASK_RED)
	for i:int in range(5):
		var a:=x-28+i*14
		r(a,y-5,3,5,INK)
		r(a+1,y-4,1,2,WOOD)
	for i:int in 3:
		var a:=x-14-4*i-roundi(3*sin(beat*2.+i))
		oval(a,y-32-i*4,2+i,1+i,AZURE if night else FROST)
	if night:
		# The last passenger is still waving, red satchel on her shoulder.
		oval(x-27,y-15,4,4,INK)
		r(x-30,y-15,6,4,BLUSH)
		r(x-29,y-15,1,2,INK)
		r(x-30,y-18,6,3,LINE)
		r(x-30,y-11,7,5,IVORY)
		r(x-25,y-12,4,6,VERMILION)
		var wave:=roundi(sin(beat*4)*2)
		line(x-30,y-10,x-34,y-14+wave,IVORY,2)
		dot(x-34,y-15+wave,BLUSH)
		r(x-37,y-6,72,1,GOLD)
		dot(x-29,y-14,INK)
		r(x-25,y-11,3,1,LIGHT)
		r(x-25,y-10,2,4,RUST)
		dot(x-23,y-9,BUTTER)
		for i:int in 11:
			var xx:=x-28+C._hash(i,5,4)%50+roundi(sin(beat*3+i)*3)
			r(xx,y+5+i*2,3+i%5,1,GOLD if i%2 else EMBER)
	# Brass-framed wheelhouse, cork floats, swept trim and a bow lantern.
	line(x-18,y-22,x+19,y-22,TAN if night else MINT)
	line(x-22,y-19,x-26,y-19,LINE)
	r(x-29,y-20,9,1,LINE)
	r(x-22,y-19,2,13,LINE)
	r(x-29,y-19,1,4,LINE)
	r(x-30,y-18,3,3,GOLD)
	dot(x-29,y-18,WHITE)
	r(x+23,y-12,2,7,LINE)
	line(x+23,y-11,x+33,y-8,LINE)
	r(x-23,y-24,5,2,INK)
	r(x-22,y-24,3,1,TAN)
	oval(x+18,y-5,4,4,LINE)
	oval(x+18,y-5,3,3,VERMILION)
	oval(x+18,y-5,1,1,INK)
	r(x+18,y-8,1,2,WHITE)
	r(x+18,y-3,1,2,WHITE)
	r(x-38,y+1,7,1,WHITE)
	r(x+32,y+1,9,1,FOAM)

const DAMASK_RED:=Color("ab4142")
func _tree(x:int,y:int)->void:
	line(x-2,y,x+6,y-47,INK,13)
	line(x+1,y,x+7,y-47,LINE,9)
	line(x+5,y-5,x+12,y-47,BARK,4)
	line(x+5,y-26,x+29,y-54,LINE,9)
	line(x+23,y-44,x+59,y-58,LINE,5)
	line(x+26,y-48,x+38,y-65,LINE,4)
	for i:int in 87:
		var n:=C._hash(i,5,83)
		var xx:=i%4*18+(n%37)-12
		var yy:=int(n/33)%23-7+maxi(0,18-xx/2)
		var u:=mini(2,n%4)
		oval(xx,yy,8+i%4,5+i%6,[BERRY,DUSK,WINE][u])
		oval(xx-1,yy-4,8+i%4,5+i%6,[PINK,PETAL,BLUSH][u])
		for j:int in 5:r(xx+j*3-7,yy+n%(j+3)-6,2,1,PALE if j%2 else PINK)
	line(10,60,31,25,BARK,2)
	line(10,31,37,33,LINE,2)
	line(34,33,43,39,LINE)
	line(35,33,52,29,BARK)
	for i:int in 38:
		var n:=C._hash(i,53,12)
		var tx:=n%82
		var yy:=n%18+maxi(0,17-tx/2)
		if i<11:
			tx=32+n%19
			yy=28+n%11
		var span:=n%3+1
		oval(tx,yy,span+1,span,PINK)
		oval(tx,yy-1,span,span,PETAL if i%3 else PALE)
		dot(tx-1,yy-2,WHITE)
		dot(tx+1,yy,BERRY)
	for i:int in range(4):
		line(5+i*2,70,10+i*2,50,WOOD if i%2 else BARK)
	_bank(false)

func _bank(night:bool)->void:
	for i:int in 15:
		var x:=(239-i*4) if night else i*3
		var top:=78+i+C._hash(i,67,42)%6
		oval(x,top+9,10,9,INK if night else DEEP_LEAF)
		for j:int in 4:
			var xx:=x+(j%2)*3
			var yy:=top+2*j
			var dx:=roundi(2*cos(beat*2.+float(i+j)))+i%9-4
			var tint:Color=DEEP_LEAF if night else [GREEN,SPRIG,TIP,LEAF][j]
			line(xx,yy+3,xx+dx,yy-4,tint,2)
			dot(xx+dx,yy-4,AIR if night else TIP)
		if i%3==0:
			var a:=top-5-i%5
			line(x,a,x-1,top+4,TEAL if night else GREEN)
			oval(x,a,3,2,BLUE if night else BERRY)
			r(x-1,a-2,3,3,FOAM if night else PETAL)
			dot(x,a,GOLD)

func _string_bell()->void:
	# The ferryman has muffled the bell with a scarf.
	var dx:=roundi(2*sin(beat*3))
	r(127,0,3,19,BARK)
	oval(128+dx,22,6,7,LINE)
	oval(128+dx,22,4,5,STRAW)
	oval(128+dx,22,2,3,INDIGO)
	var x:=128+dx
	oval(x,41,15,17,LINE)
	oval(x,41,14,15,OAK)
	oval(x-2,42,11,15,STRAW)
	oval(x-5,40,5,11,GOLD)
	r(x-8,33,2,10,LIME)
	for i:int in 9:
		r(x-14-i,47+i,29+i*2,1,LINE if i==8 else GOLD if i==6 else CLAY if i>3 else OAK)
	oval(x,56,22,5,INK)
	oval(x,55,20,4,BARK)
	oval(x,56,5,5,BRASS_COLOR)
	for i:int in 38:
		var yy:=37+roundi(4*sin(.04*i))
		r(x-19+i,yy,1,9,PLUM_SCARF)
		r(x-19+i,yy+1,1,5,VERMILION)
		dot(x-19+i,yy+2,EMBER if i<26 else DAMASK_RED)
	for i:int in 37:
		var xx:=x+16+roundi(.3*i+3*sin(beat*3+i*.2))
		r(xx,43+i,8,1,PLUM_SCARF)
		r(xx+1,43+i,5,1,PETAL if i in [29,32] else VERMILION)

const PLUM_SCARF:=Color("7b3348")
func _petals(count:int,seed_value:int,kind:int)->void:
	for i:int in count:
		var n:=C._hash(i,seed_value,193)
		var dx:=fposmod(cycle*240.+n%240+5*cos(beat*3.+i),240.)
		var dy:=fposmod(cycle*110.+n%93+6*sin(i+beat*2.),110.)
		r(roundi(dx),roundi(dy)-4,1+n%3,1 if kind!=1 else 2,[PETAL,PINK,PALE][i%3])
