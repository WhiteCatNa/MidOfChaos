extends "res://VillageDress.gd"
## A common foot rig for neighbours and on-duty staff.
## Views 0, 1 and 2 look towards the sea, right and towards the player
## respectively. Left is a horizontal mirror. Each contact keeps a boot on
## row 27. Hips shift over the planted boot. The head can lead a turn.

const SKIN := Color("fcdfc6")
const FRECKLE := Color("d88e69")
const UMBER := Color("814329")
const PLUM := Color("8e4167")
const ROSE := Color("d36175")
const JEAN := Color("315984")
const LAGOON := Color("267c83")
const PALE := Color("c4e0d2")
const GREY_HAIR := Color("9da2a5")
const SILVER := Color("dddccf")
# Cap / hair, shirt, lit shoulder, tunic or jacket, accent, trousers.
const WARDROBE := {
	0: [STONE,IVORY,WHITE,TEAL,STRAW,COAL],          # 老陈
	1: [BARK,VERMILION,EMBER,IVORY,PLUM,WINE],       # 阿珍
	2: [COAL,GREEN,TIP,ROOT,TAN,COAL],               # 小林
	3: [LINE,STUCCO,WHITE,WOOD,FOAM,COAL],           # 阿强
	4: [GREY_HAIR,PLUM,ROSE,WINE,BUTTER,LINE],        # 阿婆
	5: [LINE,IVORY,WHITE,LEAF,CLAY,BARK],            # 阿福
	6: [INK,TEAL,AIR,JEAN,SEA,NAVY],                 # 小周
	7: [BARK,FOAM,PALE,BLUE,IVORY,JEAN],             # 林姨
	8: [GREY_HAIR,COAL,SLATE,NAVY,STRAW,COAL],       # 村长
	9: [LINE,WHITE,LIME,IVORY,JEAN,WOOD],            # 夏日画家
	10: [BARK,EMBER,TANGERINE,HONEY,SEA,NAVY],       # 阿吉
	11: [BARK,BLUE,FOAM,JEAN,TAN,COAL],              # 阿海
	12: [LINE,IVORY,WHITE,SEA,VERMILION,TEAL],       # 阿梅
	13: [UMBER,TAN,LIGHT,CLAY,SEA,TEAL],             # 小云
	14: [LINE,WOOD,OAK,TEAL,HONEY,COAL],             # 阿山
	15: [UMBER,GREEN,TIP,JEAN,EMBER,TEAL],           # 阿禾
	16: [BARK,LAGOON,FOAM,DEEP,TANGERINE,JEAN],      # 阿桃
	17: [COAL,TEAL,BLUE,DEEP,GOLD,NAVY],             # 阿军
	19: [COAL,BLUE,AIR,TEAL,MINT,NAVY],              # 潮贸店员
	22: [LINE,HONEY,STRAW,BARK,EMBER,COAL],           # 铁匠
	23: [UMBER,IVORY,WHITE,RUST,TANGERINE,WINE],      # 客栈老板
}
# Activity is the native VillageWalks::Activity. The gesture is a visual
# sub-pose, chosen by the client from elapsed time at that particular stop.
enum Activity { IDLE, PREPARING, WALKING, HANDLING, READING, WATCHING, GREETING, CARRYING, FISHING, CHATTING }
enum Gesture { REST, BLINK, INHALE, SHIFT, REACH, BEND, MEND, CHECK, READ, PAGE, CARRY, SALUTE, WAVE, NOD, SHADE, CAST, REEL }
var person := 0
var gesture := 0
var glance := 0
var tones: Array
var hair: Color
var skin: Color
var dark_skin: Color

func pose(id: int, direction: int, frame: int, action := Gesture.REST, look := 0, outfit := Wear.EVERYDAY) -> Image:
	canvas(24,28,id)
	person=id
	fit(id,outfit)
	gesture=action
	glance=look
	begin_stride(frame,direction==1,direction==0)
	tones=WARDROBE[id]
	hair=tones[0]
	skin=LIGHT if id in [0,3,11,14] else SKIN
	dark_skin=TAN if id in [0,3,11,14] else LIGHT
	var busy := gesture in [Gesture.REACH,Gesture.BEND,Gesture.MEND,Gesture.READ,Gesture.PAGE,Gesture.CARRY,Gesture.CHECK,Gesture.CAST,Gesture.REEL]
	if gesture in [Gesture.BEND,Gesture.MEND]:
		sink=3
		lean=1 if side else 0
	elif not walking and gesture in [Gesture.SHIFT,Gesture.REACH,Gesture.CHECK]:
		sink=1
		lean=1 if side else -1
	elif gesture==Gesture.CARRY:
		lean=0
	var seam: Color=SLATE if person in [3,11,14,16] else STONE
	var front_hands:=busy or gear==Wear.SLICKER
	leg(-1,tones[5],seam)
	if side: _arm(-1)
	leg(1,tones[5],seam)
	if not side and (back or not front_hands): _arm(-1)
	if not side and (back or not front_hands) and gesture not in [Gesture.SALUTE,Gesture.WAVE,Gesture.SHADE]: _arm(1)
	offset=Vector2i(lean,sink)
	_coat()
	coat()
	offset=Vector2i.ZERO
	if not side and front_hands and not back: _arm(-1)
	if (side or (front_hands and not back)) and gesture!=Gesture.SHADE: _arm(1)
	if not back and busy: _held_object()
	_turn_head()
	offset=Vector2i.ZERO
	if gesture==Gesture.SHADE or (not side and gesture in [Gesture.SALUTE,Gesture.WAVE]): _arm(1)
	if gear==Wear.UMBRELLA: return canopy()
	return img

func _turn_head() -> void:
	var body_side := side
	var body_back := back
	# At the beginning of a turn, the eyes lead the shoulders. A side
	# glance turns just the face, leaving both feet in their old pose.
	if side and absi(glance)==2:
		side=false
		back=glance<0
	elif not side and absi(glance)==1:
		side=true
		back=false
		reversed=glance<0
	var tilt := 0
	if gesture in [Gesture.NOD,Gesture.READ,Gesture.PAGE,Gesture.CHECK,Gesture.REEL]: tilt=1
	if gesture in [Gesture.BEND,Gesture.MEND]: tilt=1
	var forward := 1 if body_side and person not in [0,9,10,15] and gesture in [Gesture.BEND,Gesture.MEND,Gesture.REACH,Gesture.READ,Gesture.SHADE] else 0
	offset=Vector2i((lean if body_side or not walking else 0)+forward,(0 if walking else sink)+tilt)
	_head()
	hat(person)
	reversed=false
	side=body_side
	back=body_back

func _arm(which: int) -> void:
	var ix := (phase+(8 if which>0 else 0))%16
	var swing := int(SWING[ix]) if walking else 0
	var shoulder := Vector2i((11 if side else 12+which*5)+lean,13+sink)
	var elbow := Vector2i(shoulder.x+which,16+sink)
	var hand := Vector2i(shoulder.x+which,18+sink)
	if side:
		elbow.x=11+roundi(swing*.73)
		hand=Vector2i(12+swing,18+sink-int(swing>1)-int(absi(swing)>3))
		if not walking:
			elbow.x=10
			hand.x=12
	elif walking:
		hand.x+=which*int(absi(swing)>=3)
		hand.y+=roundi(swing*.43)*(1 if back else -1)
		elbow.y+=int(swing>2)-int(swing< -2)
	elif gesture==Gesture.INHALE:
		shoulder.y-=1
		hand.x+=which*int(person%2==0)
		hand.y-=1
	if gesture in [Gesture.SALUTE,Gesture.WAVE,Gesture.SHADE] and which==1:
		var high := gesture==Gesture.WAVE
		elbow=Vector2i(17 if side else 20,13 if high else 15)
		hand=Vector2i(19 if side else 20,8 if high else 11)
		if gesture==Gesture.SHADE:
			elbow=Vector2i(17 if side else 20,12)
			hand=Vector2i(18 if side else 15,6)
	elif gesture in [Gesture.BEND,Gesture.MEND,Gesture.REACH,Gesture.CHECK]:
		var pulling := gesture in [Gesture.MEND,Gesture.CHECK]
		elbow=Vector2i(14 if side else 12+which*6,16+sink)
		hand=Vector2i(16+int(which>0)*2 if side else 12+which*3,17+sink+int(which<0))
		if pulling and which>0: hand+=Vector2i(-2,-3)
	elif gesture in [Gesture.READ,Gesture.PAGE,Gesture.CARRY,Gesture.CAST,Gesture.REEL]:
		var carry := gesture==Gesture.CARRY
		elbow=Vector2i(12 if side else 12+which*6,17+sink)
		hand=Vector2i(15+int(which<0)*4 if side else 12+which*4,(17 if carry else 15)+sink)
		if gesture==Gesture.PAGE and which>0: hand+=Vector2i(-1,-2)
		if gesture==Gesture.CAST: hand+=Vector2i(1,-2)
		if gesture==Gesture.REEL: hand+=Vector2i(0,-1)
	elif gesture==Gesture.SHIFT and which<0:
		elbow=Vector2i(8 if side else 4,16)
		hand=Vector2i(11 if side else 8,17)
	var cuff: Color = tones[4] if person in [2,6,8,10,14] else IVORY
	if gear==Wear.UMBRELLA and which>0:
		elbow=Vector2i(13 if side else 19,17+sink)
		hand=Vector2i(17 if side else 18,15+sink)
	if gear==Wear.SLICKER:
		sleeve(shoulder,elbow,hand,dye[4],dye[5],LIME,skin,dark_skin)
	else:
		sleeve(shoulder,elbow,hand,tones[1],tones[2],cuff,skin,dark_skin)
	if gesture==Gesture.WAVE and which==1:
		r(hand.x-1,hand.y-2,2,3,skin)
		dot(hand.x-2,hand.y,skin)

func _held_object() -> void:
	var x := 17 if side else 12
	var y := 16+sink
	if person==9 and gesture in [Gesture.READ,Gesture.PAGE]:
		var tip:=y-6 if gesture==Gesture.PAGE else y-4
		oval(x-1,y,5,3,BARK)
		oval(x-1,y-1,4,2,LIGHT)
		dot(x-4,y-1,TEAL)
		dot(x-2,y-2,WHITE)
		dot(x,y-2,VERMILION)
		dot(x-1,y,STRAW)
		line(x+2,y,x+5,tip,WOOD)
		r(x+4,tip,2,2,SEA)
		dot(x+5,tip-1,DEEP)
	elif gesture in [Gesture.READ,Gesture.PAGE]:
		var leaf := gesture==Gesture.PAGE
		r(x-4,y-4,9,6,LINE)
		r(x-3,y-3,7,4,WHITE)
		r(x-4,y-3,1,4,RUST)
		r(x-2,y-2,4,1,SLATE)
		r(x-2,y,2,1,CLAY)
		if leaf:
			r(x,y-5,3,5,IVORY)
			r(x-1,y-4,1,5,SHELL)
			r(x+1,y-4,1,3,WOOD)
		else:
			dot(x+2,y,VERMILION)
		r(x-4,y,2,2,dark_skin)
	elif gesture==Gesture.CARRY and person in [1,23]:
		# A tray of hot food is level with the elbows, even on a long step.
		r(x-5,y+1,11,2,LINE)
		r(x-4,y+1,9,1,GOLD)
		r(x-3,y-1,7,2,BLUE)
		r(x-4,y-2,9,2,IVORY)
		r(x-2,y-2,5,1,EMBER)
		r(x-4,y+2,2,1,skin)
		dot(x+2,y-3,GREEN)
	elif gesture==Gesture.CARRY:
		# The basket rides in the forearms. The contents bob one pixel
		# later than the hips and settle while the arms take the load.
		x=16 if side else x
		y=17+int(phase%8 in [2,3,4])
		oval(x,y-1,4,4,LINE)
		oval(x,y-1,3,3,OAK)
		oval(x,y-1,2,2,INK)
		r(x-5,y-1,11,4,INK)
		r(x-4,y+2,9,3,INK)
		r(x-4,y,9,2,HONEY)
		r(x-3,y+2,7,2,CLAY)
		r(x-4,y,8,1,GOLD)
		for xx: int in [x-2,x,x+2]: r(xx,y+1,1,3,STRAW)
		r(x-3,y-2,3,2,FOAM if person==10 else IVORY)
		r(x+1,y-3,2,3,SEA)
		if person in [5,15]:
			oval(x-2,y-2,2,2,VERMILION)
			oval(x+2,y-2,2,2,LEAF)
			r(x+2,y-4,2,2,TIP)
			r(x-1,y-2,2,2,TANGERINE)
			dot(x-3,y-3,LIME)
		r(x-5,y+1,2,2,skin)
	elif gesture in [Gesture.BEND,Gesture.MEND,Gesture.CHECK] and person in [1,5,15]:
		var high := gesture==Gesture.CHECK
		var yy := y if high else y+3
		oval(x,yy,3,2,RUST if person==5 else WOOD)
		oval(x,yy-1,2,2,TANGERINE if person!=1 else IVORY)
		dot(x-1,yy-2,LIME)
		r(x+1,yy-4,2,2,GREEN)
		dot(x-1,yy-4,TIP)
		r(x-4,yy,2,2,skin)
	elif gesture in [Gesture.BEND,Gesture.MEND,Gesture.CHECK]:
		var high := gesture!=Gesture.BEND
		var rope: Color = GOLD if person in [0,3,10,11,16] else MINT
		oval(x,y+3,3,3,LINE)
		oval(x,y+3,2,2,rope)
		oval(x,y+3,1,1,WOOD)
		line(x,y+3,x-1 if high else x+2,y-2 if high else y,rope)
		r(x-2 if high else x+1,y-2 if high else y,2,2,skin)
	elif gesture in [Gesture.CAST,Gesture.REEL]:
		line(x-3,y,x+3,y-4,LINE,2)
		line(x-3,y,x+3,y-4,OAK)
		r(x-2,y-1,2,2,skin)

func _coat() -> void:
	var left := 8 if side else 7
	var span := 8 if side else 10
	r(left,11,span,10,INK)
	r(left+1,12,span-2,8,tones[1])
	r(left+1,12,1,6,tones[2])
	if gesture==Gesture.INHALE: r(left+1,11,span-2,1,tones[2])
	r(left+2,14,span-3,7,tones[3])
	r(left+2,19,span-3,2,LINE)
	r(left+1,19,span-2,1,tones[4] if person in [3,4,6,10] else WOOD)
	if person in [1,4,7,9,12,13]:
		r(left-1,19,span+2,4,INK)
		r(left,19,span,3,tones[5] if person in [12,13] else tones[3])
		r(left+1,19,1,3,tones[4] if person!=1 else SAND)
		r(left+span-2,19,1,3,LINE)
		if person==1 and not back: r(left+2,18,span-4,3,WHITE)
	if back:
		if person in [0,8,10,12]: r(left+1,12,span-2,2,tones[2])
		if person in [11,16]:
			r(8,15,8,1,FOAM)
			r(9,17,6,1,FOAM)
	elif not side:
		r(10,12,4,2,skin)
		match person:
			0,8,12:
				r(10,14,4,5,WHITE if person!=12 else SEA)
				r(11,14,1,4,RUST if person==8 else SAND)
				r(8,14,2,5,tones[3] if person!=12 else WHITE)
				r(14,14,2,5,tones[3] if person!=12 else WHITE)
				if person==12:
					r(13,15,3,3,WHITE)
					r(13,16,3,1,VERMILION)
					r(14,15,1,3,VERMILION)
				else:
					dot(14,15,GOLD)
			1,3,5,14,15,19,22,23:
				for ax: int in [9,14]: r(ax,13,1,4,tones[3])
				r(9,16,6,4,tones[3])
				r(10,17,4,2,STUCCO if person==1 else TEAL if person==14 else BARK)
				r(10,17,3,1,STRAW)
			9:
				r(8,14,8,5,IVORY)
				r(10,15,2,2,SEA)
				dot(13,16,VERMILION)
				dot(9,18,GOLD)
			17:
				line(7,13,14,19,WOOD,2)
				line(7,13,14,19,OAK)
				r(13,14,2,2,GOLD)
			11:
				for y: int in [14,16,18]: r(8,y,8,1,IVORY)
			_:
				r(11,14,1,5,tones[1])
				for y: int in [14,16,18]: dot(12,y,BUTTER)
	if person in [2,6,7,8,9,11,13,16,17]:
		# Canvas camera bag, mail pouch, ledger, net or pencil roll.
		if not side: line(8 if back else 15,12,14 if back else 8,19,WOOD,2)
		var bx := 6 if side or not back else 13
		if walking: bx+=int(phase in [2,3,4,5])-int(phase in [10,11,12,13])
		r(bx,16,5,6,INK)
		r(bx+1,17,3,4,WOOD if person not in [7,13] else TEAL)
		r(bx+1,17,3,2,HONEY if person not in [7,13] else IVORY)
		dot(bx+2,19,GOLD)
		if person==11:
			oval(bx+2,19,3,3,BARK)
			oval(bx+2,19,2,2,GOLD)
			oval(bx+2,19,1,1,OAK)
	if person in [4,6,10,16]:
		r(left,12,span,2,INK)
		r(left+1,12,span-2,1,tones[4])
		if side or back:
			var flutter := int(walking and phase%8 in [1,2,3])
			r(left-1,13,2,3,tones[4])
			if side: line(left,13,left-3-flutter,15-flutter,tones[4],2)

func _head() -> void:
	# Hair silhouette is shared across views; hats, buns and accessories
	# stay attached at the same pixel throughout a stride.
	var bright: Color = {INK:STONE,COAL:SLATE,LINE:WOOD,BARK:OAK,UMBER:HONEY,GREY_HAIR:SILVER,STONE:FOG}.get(hair,WOOD)
	if person in [1,4,7,13]:
		var bx := 6 if side else 10 if person==1 else 13
		oval(bx,4,4,4,INK)
		oval(bx,4,3,3,hair)
		r(bx-2,2,3,1,bright)
		r(bx-3,5,7,1,VERMILION if person!=4 else WINE)
		dot(bx-3,4,GOLD)
	if person in [12,13,15]:
		var braid := 6 if not back else 16
		r(braid,7,3,9,INK)
		r(braid+1,8,1,7,hair)
		r(braid,14,3,1,tones[4])
	oval(11,7,7,6,INK)
	oval(11,7,6,5,hair)
	r(7,3,6,1,bright)
	r(6,4,3,1,bright)
	if back:
		r(8,10,8,2,hair)
		r(9,11,6,1,LINE)
		for i: int in [7,10,13]: r(i,8,1,3,bright)
	elif side:
		r(9,5,9,7,INK)
		r(10,6,7,5,dark_skin)
		r(12,6,5,4,skin)
		r(17,8,2,2,INK)
		dot(17,8,skin)
		r(15,7,1,2,INK)
		if gesture in [Gesture.BLINK,Gesture.MEND,Gesture.PAGE]:
			dot(15,7,skin)
			dot(16,8,LINE)
		dot(13,9,FRECKLE)
		r(9,5,3,4,hair)
		r(9,8,2,2,dark_skin)
		r(13,5,2,2,hair)
		if person in [0,8,11,14]:
			r(11,10,6,2,bright if person in [0,8] else BARK)
			dot(14,11,hair)
		if person in [2,8,13]: r(14,7,4,1,TEAL)
	else:
		r(6,5,12,6,INK)
		r(7,5,10,6,dark_skin)
		r(8,6,8,5,skin)
		r(9,11,6,1,dark_skin)
		r(10,12,4,1,LINE)
		r(7,5,3,2,hair)
		dot(10,5,hair)
		r(15,5,2,2,hair)
		if person in [0,8]:
			r(8,10,8,2,SILVER)
			r(9,11,6,1,IVORY)
			r(11,10,2,1,WOOD)
			r(10,12,4,1,GREY_HAIR)
		elif person in [11,14,22]:
			r(8,10,8,2,UMBER)
			r(11,10,2,1,skin)
		else: r(11,10,2,1,FRECKLE)
		for xx: int in [9,14]:
			r(xx,7,1,2,INK)
			if gesture in [Gesture.BLINK,Gesture.MEND,Gesture.PAGE]:
				dot(xx,7,skin)
				dot(xx+1 if xx==9 else xx-1,8,LINE)
			dot(xx-1 if xx==9 else xx+1,9,FRECKLE)
			if person in [2,8,13]:
				r(xx-2,6,5,1,COAL)
				r(xx-2,7,1,2,TEAL)
				r(xx+2,7,1,2,TEAL)
				r(xx-1,9,3,1,TEAL)
				dot(xx-1,7,WHITE)
	if person in [0,9,10,15]:
		var hat: Color = TANGERINE if person==10 else HONEY
		for j: int in range(6):
			var wide := 3+j
			r(12-wide,j,wide*2,2,INK)
			if j>0: r(13-wide,j,wide*2-2,1,hat if j<4 else OAK if person==0 else EMBER)
		r(9,1,5,1,BUTTER)
		r(8,2,3,1,GOLD)
		var band: Color=TEAL if person==0 else JEAN if person==9 else RUST
		r(5,4,14,1,band)
		r(2,5,20,2,INK)
		r(3,5,18,1,TANGERINE if person==10 else GOLD)
		r(6,5,6,1,BUTTER)
		r(4,6,4,1,WOOD)
		r(16,6,4,1,WOOD)
	elif person in [3,16]:
		var knot: Color = IVORY if person==3 else VERMILION
		var glint: Color = WHITE if person==3 else TANGERINE
		oval(11,4,6,3,INK)
		r(6,3,11,3,knot)
		r(8,2,7,2,knot)
		r(8,2,5,1,glint)
		r(5,5,13,1,glint)
		r(6,6,11,1,SHELL if person==3 else RUST)
		if back or side:
			var x := 4 if side else 11
			r(x-1,4,4,4,INK)
			r(x,5,2,2,knot)
			line(x,6,x-2,9,knot,2)
		elif person==16:
			dot(7,5,BUTTER)
			dot(11,5,BUTTER)
			dot(15,5,BUTTER)
	elif person==22:
		r(6,2,12,3,BARK)
		r(5,3,14,2,VERMILION)
		r(7,3,8,1,TANGERINE)
		for i: int in [8,14]:
			oval(i,4,3,2,INK)
			oval(i,4,2,1,STONE)
			dot(i-1,3,FOAM)
	elif person==23:
		oval(11,3,7,3,INK)
		oval(11,3,6,2,STUCCO)
		r(6,2,11,2,WHITE)
		r(5,4,13,2,SAND)
		r(6,4,10,1,WHITE)
		r(5,5,3,2,RUST)
	elif person in [6,11,14,17,19]:
		var cap: Color = SLATE if person==14 else DEEP if person==17 else JEAN
		oval(11,3,7,3,INK)
		oval(11,3,6,2,cap)
		r(7,2,6,1,FOG if person==14 else BLUE)
		r(6,3,3,1,FOG if person==14 else AIR)
		r(5,4,13,2,INK)
		r(5,4,13,1,NAVY)
		if not back:
			var rim := 11 if side else 7
			r(rim,4,10,2,INK)
			r(rim,4,9,1,STONE if person==14 else BLUE)
			var jewel := 16 if side else 12
			if person==14:
				oval(jewel,4,3,2,INK)
				oval(jewel,4,2,1,GOLD)
				dot(jewel-1,4,WHITE)
			elif person==17:
				r(jewel-1,2,3,3,STRAW)
				dot(jewel,3,LIME)
				r(rim,4,7,1,OAK)
			else: r(jewel-1,3,3,1,IVORY if person==11 else MINT)
	elif person in [1,12,13]:
		var pin := 15 if back else 6
		r(pin,5,3,3,VERMILION if person!=13 else SEA)
		r(pin+1,5,1,3,BUTTER)
		dot(pin+1,6,WHITE)
	elif person==8:
		r(8,3,8,3,dark_skin if not back else SILVER)
		if not back: r(9,3,5,3,skin)
