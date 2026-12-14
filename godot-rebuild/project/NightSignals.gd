extends "res://NightHarbour.gd"
## Four discoveries. Every sequence loops in twelve seconds, with an
## identifiable still for players who would like to turn motion off.
const PORTRAIT := [63,55,60,62]
func _passing() -> void:
	match season:
		0:_visitor()
		1:_trailing_star()
		2:_letter_carrier()

func _asleep() -> void:
	# The same snow-covered carving is here before and after the clue.
	# Its eyes stay closed during the search, even at the reveal frame.
	if season==3:_stone_friend(false)

func _arrival() -> void:
	match season:
		0:_boat_reply()
		1:
			if _t>=69 and _t<127:
				for j:int in 9:
					r(240-j/3,61+j,6,1,BUTTER if j%4 else WHITE)
					dot(242-j/3,61+j,VELVET)
				r(238,65,9,1,KELP)
				for k:int in 6:
					var age:=_t-69-k*3
					if age>=0 and age<24:
						var x:=225+k*4+roundi(2.*sin(.35*age+k))
						var y:=52-age/2
						_star(x,y,WHITE,[GOLD,FOAM,BLUSH][k%3],1 if age<15 else 0)
				if _t<80:_star(240,64,WHITE,BUTTER,3)
		2:
			if _t>71 and _t<130:_letter()
		3:_stone_friend()

func _boat_reply() -> void:
	# A sailor steps from behind the cabin and raises a lantern twice.
	if _t<59 or _t>114:return
	var boat:=90+roundi(1.5*cos(_phase))
	var deck:=80+roundi(sin(_phase*4.))-5
	var step:=minf(smoothstep(59.,70.,_t),1.-smoothstep(103.,114.,_t))
	var x:=boat+8+roundi(4.*step)
	var y:=deck-1-roundi(8.*step)
	var lift:=maxf(0.,1.-absf(float(_t-78))/7.)
	lift=maxf(lift,1.-absf(float(_t-91))/7.)
	if step<.01:return
	r(x-3,y,5,deck-y,ABYSS)
	r(x-2,y+4,3,maxi(0,deck-y-5),SEA)
	r(x-2,y+1,3,3,STRAW)
	dot(x,y+2,ABYSS)
	r(x-3,y-1,5,2,ROSE)
	r(x-2,y,6,1,EMBER)
	if step<.9:return
	var hand:=y+4-roundi(6.*lift)
	line(x,y+5,x+3,hand,VELVET,2)
	line(x,y+4,x+3,hand-1,SEA)
	dot(x+3,hand,BUTTER)
	var lamp:=x+5
	r(lamp-2,hand-1,4,6,VELVET)
	r(lamp-1,hand,2,3,GOLD)
	if lift>.3:
		_star(lamp,hand+1,WHITE,BUTTER,2 if lift>.7 else 1)
		for j:int in 4:
			r(lamp+j%2-2,deck+5+2*j,4-j,1,BUTTER if j==0 else HONEY)

func _glow(cx:int,cy:int,rad:int,pigment:Color,strength:float) -> void:
	for y:int in range(maxi(0,cy-rad),mini(H,cy+rad+1)):
		for x:int in range(maxi(0,cx-rad),mini(W,cx+rad+1)):
			var d:=(x-cx)*(x-cx)+(y-cy)*(y-cy)
			if d>=rad*rad:continue
			var band:=roundf(4.*(1.-float(d)/float(rad*rad)))*.25
			_wash(x,y,roundi(band*strength*7.),pigment!=MINT)

func _visitor() -> void:
	# An apparent third star crosses the moon path, pauses over the
	# channel and leaves a set of rings on the surface.
	if _t<14 or _t>126:
		var strength:=1+roundi(1.2+cos(_phase*11.))
		_star(124,19,WHITE,MINT,strength)
		return
	var arrive:=smoothstep(14.,44.,_t)
	var leave:=smoothstep(94.,126.,_t)
	var x:=124+roundi(7.*arrive+2.*sin(_phase*2.)+63.*leave)
	var y:=19+roundi(17.*arrive+2.*cos(_phase*3.)-59.*leave)
	var size:=clampf(minf(arrive,1.-leave),.1,1.)
	var span:=roundi(size*16.)
	_glow(x,y,span+6,MINT,.23)
	if span<6:
		_star(x,y,WHITE,MINT,2)
		return
	var level:=clampf(minf(smoothstep(43.,58.,_t),1.-smoothstep(79.,96.,_t)),0.,1.)
	if level>.01:
		for j:int in range(y+4,80):
			var width:=roundi(3.+.29*(j-y))
			for k:int in range(-width,width+1):
				var edge:=1.-absf(k)/width
				var amt:=.13+.059*floorf(3.*edge)
				if absi(k)>=width-1:amt=.36
				_wash(x+k,j,roundi(level*amt*9.),false)
		for n:int in range(1,12):
			var ang:=n*.5+_phase*3.
			var px:=x+roundi(12.*sin(ang))
			var py:=46+posmod(n*17-_t,32)
			dot(px,py,WHITE)
			if n%3==0:dot(px,py-1,MINT)
	for k:int in range(3):
		var time:=_t-45-k*11
		if time<0 or time>40:continue
		var width:=4+time/2
		for t:int in range(96):
			var angle:=TAU*t/96.
			if posmod(t,23)<3:continue
			var cx:=131+roundi(cos(angle)*width)
			var cy:=79+roundi(sin(angle)*(width/3.))
			dot(cx,cy,WHITE if time<12 else MINT if time<28 else LIQUID)
	oval(x,y+2,span-4,4,NAVY)
	r(x-5,y+5,11,1,MINT)
	oval(x,y-2,span/2,span/2,ABYSS)
	oval(x,y-2,span/2-1,span/2-1,TEAL)
	oval(x-1,y-3,span/2-2,span/2-3,SEA)
	r(x-span/3+1,y-span/2+1,span/4,1,ICE)
	r(x-span/3,y-span/2+2,1,2,FROST)
	if span>12:
		r(x-3,y-7,6,5,ABYSS)
		r(x-4,y-6,8,3,ABYSS)
		dot(x-2,y-6,GOLD)
		dot(x+1,y-6,GOLD)
		if _t%24>10 or (_t>=76 and _t<=97):
			var wave:=roundi(cos((_t-78)*TAU/13.))
			line(x+3,y-4,x+4+wave,y-7,FROST)
			dot(x+5+wave,y-7,WHITE)
			dot(x+3+wave,y-7,ICE)
	oval(x,y,span,3,ABYSS)
	oval(x,y,span-1,2,TEAL)
	r(x-span+3,y-1,span*2-5,1,FROST)
	for k:int in range(-span+3,span-1,4):
		r(x+k,y,2,2,GOLD if posmod(k+_t/3,11)<5 else MINT)
	r(x-span+5,y+3,span*2-10,1,SEA)
	_star(x-span+3,y-1,WHITE,BUTTER,1)

func _trailing_star() -> void:
	# Perspective widens the trail as it approaches the viewer.
	for k:int in 5:
		var age:=_t-6-k*17
		if age<0 or age>17:continue
		var x:=18+k*40+age*2
		var y:=4+(k*7)%26+age
		line(x-6,y-3,x,y,FOAM)
		dot(x,y,WHITE)
	if _t<18 or _t>98:return
	var now:=float(_t-18)
	for stream:int in range(35,-1,-1):
		var travel:=(now-stream*.52)/50.
		if travel<0. or travel>1.:continue
		var x:=roundi(70.+166.*travel)
		var y:=roundi(-7.+37.*travel+26.*travel*travel)
		var shade:int=mini(4,stream/7)
		var glow:Color=[WHITE,BUTTER,FLAME,EMBER,SLATE][shade]
		var width:=1+roundi((1.-stream/36.)*travel*4.)
		r(x-1,y-width/2,3,width,glow)
		dot(x,y-width/2-1,[MINT,MINT,FOAM,FOAM,LAPIS][shade])
		if stream%3==1 and travel>.1:
			dot(x+stream%5,y-stream%7-2,FOAM if stream%2 else GOLD)
		if stream==0:
			_glow(x,y,11,GOLD,.29)
			_star(x,y,WHITE,WHITE,4)
			oval(x,y,2,2,WHITE)
			dot(x-2,y-2,ICE)
			dot(x+2,y-2,BUTTER)
			dot(x-2,y+2,GOLD)
			for j:int in 14:
				if x<68 or x>209:continue
				r(x-5+j%6,66+j*2,5-j%4,1,BUTTER if j%4==1 else FLAME)
	if _t>=62 and _t<=86:
		_glow(236,55,22,STRAW,.52*sin((_t-62)*PI/24.))

func _letter_carrier() -> void:
	# A woman with the post satchel heads west. Her scarf lags behind,
	# then pulls taut when she swoops down to drop the envelope.
	var x:=roundi(330.-2.74*_t)
	if x>322 or x< -41:return
	var y:=roundi(27.+6.*sin(_phase*2.)+9.*sin(_phase))
	for i:int in 12:
		var bx:=x+26+i*3
		var by:=y+3+roundi(cos(_phase*4.-i*.4)*(2.+i*.5))
		if i%5==0:_star(bx,by,BUTTER,STRAW,1)
		else:dot(bx,by,BLUSH if i%3 else ROSE)
	# Straw, handle, boots, the little basket and its passenger.
	for i:int in range(-4,5):
		line(x+14,y+6,x+27,y+6+i,VELVET if i%2==0 else HONEY)
	r(x+15,y+3,2,7,EMBER)
	line(x-11,y+8,x+18,y+5,ABYSS,2)
	line(x-13,y+7,x+13,y+5,TAN)
	r(x-6,y+7,3,7,VELVET)
	r(x-9,y+12,5,2,ABYSS)
	r(x+1,y+7,2,8,ABYSS)
	r(x-1,y+14,4,2,ABYSS)
	r(x+8,y-2,8,6,ABYSS)
	r(x+8,y-5,2,4,ABYSS)
	r(x+14,y-5,2,4,ABYSS)
	dot(x+10,y,GOLD)
	dot(x+13,y,GOLD)
	r(x+8,y+2,9,5,WOOD)
	r(x+7,y+2,11,1,GOLD)
	for j:int in 4:dot(x+8+j*2,y+4,STRAW)
	# Indigo travel cloak with a red scarf.
	for i:int in 8:
		r(x-5,y-1+i,8+i,1,ABYSS)
		r(x-3,y-1+i,i+4,1,VELVET)
		r(x-4,y-1+i,1,1,PLUM)
	for i:int in range(19,-1,-1):
		var v:=y-2+roundi((1.+.09*i)*cos(i*.4-_phase*8.))
		r(x+1+i,v-3,1,3,ROSE)
		dot(x+1+i,v-2,EMBER)
	# Glove on the handle, red bag, face under a patched hat.
	line(x-5,y,x-10,y+6,ABYSS,3)
	r(x-12,y+6,4,3,HONEY)
	line(x-5,y-2,x+2,y+4,TAN)
	r(x-1,y+2,7,5,ROSE)
	r(x,y+2,5,1,FLAME)
	dot(x+3,y+4,BUTTER)
	r(x-8,y-11,9,9,KELP)
	r(x-8,y-8,6,6,STRAW)
	dot(x-9,y-5,STRAW)
	r(x-7,y-6,1,2,ABYSS)
	dot(x-5,y-4,EMBER)
	r(x-1,y-8,5,5,VELVET)
	r(x-8,y-3,11,2,ROSE)
	r(x-9,y-3,5,1,EMBER)
	for i:int in 10:
		r(x+3-i,y-19+i,5+i/2,1,ABYSS)
		if i>3:r(x+4-i,y-18+i,2,1,LAPIS)
	r(x-7,y-11,9,2,ROSE)
	r(x-13,y-9,20,2,ABYSS)
	r(x-9,y-10,13,2,ABYSS)
	_star(x,y-12,GOLD,STRAW,1)

func _letter() -> void:
	var part:=smoothstep(72.,109.,_t)
	var x:=roundi(135.+93.*part+3.*sin(_t*.32))
	var y:=roundi(42.+31.*part-8.*sin(PI*part))
	if _t<110:
		r(x-5,y-3,11,7,VELVET)
		r(x-4,y-2,9,5,WHITE)
		line(x-4,y-2,x,y,STRAW)
		line(x,y,x+4,y-2,STRAW)
		r(x-1,y,3,2,ROSE)
	else:
		for i:int in 5:
			var h:=_t-114-i
			if h>=0 and h<=12:_star(x-5+i*4,y-2-h,WHITE,GOLD,1)

func _stone_friend(awake:=true) -> void:
	var x:=27
	var y:=64
	# The owl never leaves its plinth. First the powder slips off, then
	# the head turns separately from the wings to meet the observer.
	oval(x,68,13,2,ABYSS)
	r(x-10,67,22,2,SLATE)
	r(x-8,67,17,1,HAZE)
	oval(x,y-3,9,8,ABYSS)
	oval(x,y-4,8,7,STONE)
	oval(x+1,y-3,6,5,FOG)
	for u:int in 5:
		r(x-5+u*2,y-3+u%2,1,2,SLATE)
		dot(x-4+u*2,y-3+u%2,FROST)
	oval(x-6,y-3,3,6,LAPIS)
	r(x-8,y-5,1,5,SLATE)
	r(x-6,y-3,1,5,INDIGO)
	r(x+7,y-5,2,6,SLATE)
	r(x-4,y+2,3,2,WOOD)
	r(x+2,y+2,3,2,WOOD)
	var turn:=(smoothstep(16.,31.,_t)-smoothstep(104.,119.,_t)) if awake else 0.
	var facing:=x+roundi((1.-turn)*3.)
	var top:=y-12+roundi((1.-turn)*2.)
	for j:int in [-1,1]:
		for k:int in 7:
			r(x+j*8-k/2,top-8+k,k+2,1,ABYSS)
			if k>1:r(x+j*8-k/2+1,top-8+k,k-1,1,SLATE)
	oval(x,top,11,7,ABYSS)
	oval(x,top,10,6,SLATE)
	r(x-6,top-5,11,1,FOG)
	for j:int in [-1,1]:
		var ex:=facing+4*j
		oval(ex,top,5,5,STONE)
		oval(ex,top,4,4,HAZE)
		oval(ex,top,3,3,INDIGO)
		var blink:=not awake or _t<22 or _t>114 or _t in [43,44,45,80,81]
		if blink:
			r(ex-3,top-2,7,3,SLATE)
			r(ex-3,top+1,6,2,ABYSS)
		else:
			oval(ex,top,2,2,GOLD)
			r(ex-1,top-1,3,3,ABYSS)
			dot(ex-1,top-1,WHITE)
			dot(ex,top+2,BUTTER)
		if j<0:line(ex-5,top-5,ex+1,top-4,FROST)
		else:line(ex-1,top-4,ex+4,top-5,FROST)
	r(facing-1,top+2,3,2,OAK)
	dot(facing,top+4,BUTTER)
	var mantle:=roundi(6.*(1.-turn))
	oval(x-2,top-6,7,mantle/2,FROST)
	r(x-7,top-6-mantle/2,7,1,ICE)
	if not awake:return
	# A last flake slips off a shoulder after the blink.
	for i:int in 4:
		var age:=_t-80-i*2
		if age>=0 and age<=12:
			var side:=1 if i%2 else -1
			r(x+side*(8+age/3),y-6+age*age/11+i/2,2,1,ICE)
	for i:int in 11:
		var age:=_t-17-i%5
		if age<0 or age>16:continue
		r(x+(9+age/3)*(-1 if i%2 else 1),top-6+age*age/12+i%3,1+i%2,1,WHITE)
	if _t>53 and _t<82:
		var height:=(_t-53)/5
		_star(43,48-height,WHITE,FOAM,1)
		dot(45,49-height,FROST)
