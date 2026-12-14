extends "res://VillageKit.gd"
## The stance leg travels back one native pixel per pose. At the village
## scale, a full cycle covers 8 world units. In the swing half the heel
## leaves first, the knee leads, and the toes reach out for the next step.
const PLANT := [4,3,2,1,0,-1,-2,-3,-4,-4,-3,-2,0,2,3,4]
# The keeper jogs at the original keyboard speed. The loaded part of a
# contact is shorter, then the heel rolls up before the free knee swings.
const JOG := [5,3,1,-1,-3,-4,-4,-4,-4,-4,-3,-2,0,2,4,5]
const HEEL := [0,0,0,0,0,0,0,0,0,1,2,3,3,2,1,1]
const KNEE := [2,2,2,1,1,0,0,0,-1,0,1,2,3,4,3,2]
const SWING := [4,4,3,2,1,-1,-2,-3,-4,-4,-3,-2,-1,1,2,3]
const TRANSFER := [0,0,1,1,1,1,1,0,0,0,-1,-1,-1,-1,-1,0]
const DIP := [1,1,1,0,0,0,0,0,1,1,1,0,0,0,0,0]

var side := false
var back := false
var walking := false
var phase := 0
var lean := 0
var sink := 0
var offset := Vector2i.ZERO
var reversed := false

# Translate parts on the integer canvas, never the feet or the shadow.
func r(x: int, y: int, width: int, height: int, c: Color) -> void:
	super.r((w-x-width if reversed else x)+offset.x,y+offset.y,width,height,c)

func dot(x: int, y: int, c: Color) -> void:
	super.dot((w-x-1 if reversed else x)+offset.x,y+offset.y,c)

func begin_stride(frame: int, profile: bool, away: bool) -> void:
	side=profile
	back=away
	walking=frame>0
	phase=posmod(frame-1,16)
	lean=(1 if side else int(TRANSFER[phase])) if walking else 0
	sink=int(DIP[phase]) if walking else 0
	offset=Vector2i.ZERO
	reversed=false

func leg(which: int, cloth: Color, seam: Color, keeper := false) -> void:
	var ix := (phase+(8 if which<0 else 0))%16
	var stride := (int(JOG[ix]) if keeper else int(PLANT[ix])) if walking else 0
	var lift := int(HEEL[ix]) if walking else 0
	var y := 27-lift
	var x := 12+which*3
	var knee := x
	var knee_y := 22-mini(2,lift)
	var hip := 11 if side else 12+which*2+lean
	var far := side and which<0
	if side:
		x=11+(stride if walking else which)
		knee=11+(int(KNEE[ix]) if walking else which)
	elif walking:
		knee+=lean+which*int(lift>0)
		x+=which*int(ix in [10,11,12])
		if back:
			# Foreshorten the outgoing shin while the rear sole is planted.
			knee_y+=int(ix in [6,7,8,9])
			knee-=which*int(ix in [12,13,14])
	var dark := NAVY if keeper else INK
	var face := DEEP if keeper else cloth
	if far: face=COAL if keeper else LINE
	line(hip-2,18+sink,knee-2,knee_y-1,dark,4)
	line(knee-2,knee_y-1,x-2,y-4,dark,4)
	line(hip-1,19+sink,knee-1,knee_y,face,2)
	line(knee-1,knee_y,x-1,y-3,face,2)
	if not far:
		line(knee-1,knee_y,x-1,y-3,seam)
		dot(knee,knee_y,seam)
	# The heel peels off the ground. Leave the toe down for one more
	# pose before breaking contact, then let the boot point down.
	var heel_up := side and walking and ix in [8,9,10,11]
	var toe_up := side and walking and ix in [15,0]
	var toe := 1 if side else mini(0,which)
	r(x-2,y-2-int(heel_up),4,3,INK)
	r(x-2+toe,y-1-int(toe_up),5,2,INK)
	r(x-1,y-2-int(heel_up),2,1,BARK if far else CLAY)
	r(x-1+toe,y-1-int(toe_up),3,1,LINE if far or back else WOOD)
	if side and not far: dot(x+1,y-1-int(toe_up),HONEY)
	elif not back and not far: dot(x+toe,y-1,HONEY)
	if side and toe_up: r(x-2,y,2,1,INK)
	if side and heel_up: dot(x+3,y,INK)
	if back and walking and lift>=2: r(x-1,y-1,2,1,OAK)

# Both walkers use an articulated elbow. Sleeves and cuffs inherit the
# character's palette even when a hand is bent up to the brow.
func sleeve(shoulder: Vector2i, elbow: Vector2i, hand: Vector2i, fabric: Color, light: Color, cuff: Color, skin: Color, shade: Color) -> void:
	line(shoulder.x-2,shoulder.y-1,elbow.x-2,elbow.y-1,INK,4)
	line(elbow.x-2,elbow.y-1,hand.x-2,hand.y-1,INK,4)
	line(shoulder.x-1,shoulder.y,elbow.x-1,elbow.y,fabric,2)
	line(elbow.x-1,elbow.y,hand.x-1,hand.y,fabric,2)
	r(shoulder.x-1,shoulder.y,2,1,light)
	dot(elbow.x-1,elbow.y,light)
	r(hand.x-1,hand.y-1,2,1,cuff)
	r(hand.x-1,hand.y,2,2,shade)
	dot(hand.x-1,hand.y,skin)
