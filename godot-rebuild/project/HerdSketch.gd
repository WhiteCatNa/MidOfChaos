extends RefCounted
## Native-pixel drawing tools for the herd. Each pose is painted from the
## feet up, including a fresh silhouette. No source sheet is resampled.
enum Pose { WATCH, BLINK, BREATHE, TILT, LOWER, GRAZE, CHEW, LEFT, RIGHT, REACH, HAPPY, NAP, DEEP, LEAN, NIBBLE }

var image: Image
var pose := Pose.WATCH
var kind := 0
var clipped := 0
var shut := false
var content := false
var sleep := false
var tucked := false
var moving := false
var dip := 0
var feathers := 0
var frame_size := Vector2i(24,20)

# Reusable local inks. Each animal also chooses a six-tone coat.
const PEN := "422639"
const INK := "251e31"
const CREAM := "fff4d9"
const WHITE := "fffff3"
const GOLD := "ffc95d"
const ROSE := "ef8e78"
const CHALK := ["805041","b87c59","dcae7d","f5d699","fff0c1","fff9df"]
const TOAST := ["683341","974331","bb5a31","d47b3d","efad55","ffda80"]
const INDIGO := ["3c294a","50305a","6e3e68","8e537c","c47695","eaa5a1"]
const TEAL := ["1d4549","1e655b","2c896a","4fab71","89c773","c4e489"]
const SAGE := ["496043","65903e","8cb748","abd351","cbe668","f9f3a0"]
const PEACH := ["8e4145","bf5f53","dc7b67","f09b79","ffbc91","ffd6a9"]
var _letters := {}

func begin(species: int, state: int, size: Vector2i) -> void:
	kind = species
	pose = state
	frame_size = size
	image = Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	clipped = 0
	sleep = pose in [Pose.NAP,Pose.DEEP]
	content = pose in [Pose.REACH,Pose.HAPPY]
	shut = sleep or pose in [Pose.HAPPY,Pose.BLINK]
	tucked = pose in [Pose.DEEP,Pose.GRAZE,Pose.LOWER,Pose.NIBBLE]
	moving = pose in [Pose.LEFT,Pose.RIGHT]
	dip = 2 if pose==Pose.GRAZE else (1 if pose==Pose.LOWER else 0)
	feathers = 1 if pose in [Pose.TILT,Pose.LEFT,Pose.REACH,Pose.CHEW] else (-1 if pose in [Pose.RIGHT,Pose.DEEP,Pose.LOWER,Pose.NIBBLE] else 0)
	_letters = {"#":PEN,"@":INK,"w":WHITE,"y":"fff09a","g":GOLD,"o":"ec8535","b":"a44f32",
		"r":"c33b3c","R":"ed5841","s":"ff9961","p":ROSE,"P":"ffc799","f":CREAM,
		"k":"403447","v":"6f5860","a":"83959b","t":"92d5c5","u":"4084a1","B":"38557e"}

func coat(ramp: Array) -> void:
	for k: int in 6: _letters[str(1+k)]=ramp[k]

func spot(x: int, y: int, ink: String) -> void:
	if x<0 or y<0 or x>=frame_size.x or y>=frame_size.y:
		clipped += 1
		return
	image.set_pixel(x,y,Color(ink))

func rect(x: int, y: int, width: int, height: int, ink: String) -> void:
	if width<=0 or height<=0: return
	if x<0 or y<0 or x+width>frame_size.x or y+height>frame_size.y: clipped += 1
	image.fill_rect(Rect2i(x,y,width,height),Color(ink))

func stamp(x: int, y: int, rows: Array) -> void:
	for j: int in rows.size():
		var strip: String = rows[j]
		for i: int in strip.length():
			var glyph := strip[i]
			if glyph!="." and glyph!=" ": spot(x+i,y+j,_letters[glyph])

# For expressive glances the highlight and pupil share a three pixel
# iris. On tiny birds the eye uses just a two by three pixel column.
func eye(x: int, y: int, tiny := false) -> void:
	if shut:
		var yy := y+1
		if pose==Pose.HAPPY:
			spot(x-1,yy+1,INK)
			rect(x,yy,2,1,INK)
			spot(x+2,yy+1,INK)
		elif sleep:
			spot(x-1,yy,INK)
			rect(x,yy+1,2,1,INK)
			spot(x+2,yy,INK)
		else:
			rect(x if tiny else x-1,yy+1,2 if tiny else 4,1,INK)
		return
	if tiny:
		stamp(x,y,["w@","@@","@k"])
	else:
		stamp(x,y,[".@@","w@@","@@k",".k1"])

# Hooves are anchored in world space. Opposite legs lift in pairs.
func hoof(x: int, top: int, near: bool, fore: bool, hoof_ink := PEN) -> void:
	var bottom := frame_size.y - (0 if near else 1)
	var swing := 0
	if moving:
		var up := (pose==Pose.LEFT) == (near == fore)
		bottom-= 1 if up else 0
		swing = (-2 if up else 1) if near else (-1 if up else 1)
	if pose==Pose.REACH and fore and near:
		bottom -= 1
		swing = -2
	if sleep: swing = -1 if fore else 1
	var width := 5 if near else 4
	for y: int in range(top,bottom):
		var dx := roundi(float(swing)*(y-top)/maxi(1,bottom-top-1))
		rect(x+dx,y,width,1,hoof_ink)
		if y<bottom-2:
			rect(x+dx+1,y,width-2,1,_letters["4" if near else "2"])
			if near: spot(x+dx+1,y,_letters["5"])
			if y==bottom-3: spot(x+dx+width-1,y,_letters["1"])
		if y==bottom-2: spot(x+dx+1,y,_letters["1"])
