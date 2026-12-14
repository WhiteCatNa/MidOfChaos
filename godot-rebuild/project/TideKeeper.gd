extends RefCounted
## Original four-direction pixel model. The 24x28 foot anchor, facing and
## sixteen travel poses are shared by the world, dash trail and art tests.
## Each glyph is a single native pixel. "." is transparent.
const Gait := preload("res://ShoreGait.gd")
const INK := {
	"#":"271e2d","k":"443039","b":"643d3a","o":"80503d","t":"b57842",
	"g":"d18e46","y":"e7a94f","Y":"f4c66a","a":"f8dc93","A":"fff0bb",
	"w":"fff5d8","l":"fcdfc6","s":"e8b780","u":"cf925f","p":"da9c9d",
	"H":"784126","M":"a95d2d","O":"cc7a38","x":"94332d","r":"c84539",
	"R":"e7743c","h":"1a3147","n":"234868","d":"316288","c":"4782a8",
	"L":"78bac7","Z":"6ad6c7","z":"2fa69a","i":"214354","q":"313749"
}
const HAT := [
	"........kkkk........",
	".......kYaaYk.......",
	"......kAaaYYyk......",
	".....kAaYYyYYgk.....",
	"....kYyYggyyYtgk....",
	"...kAryrrrxxxxygk...",
	"..kAYYyYYyyYYygttk..",
	".kYYaAaYYYYyYyyygtk.",
	"kggggyyYyyggggtttttk",
	".kkbbbooobbbbbbbbkk."
]
const FACE := [
	"####kkkkk###",
	"#kbbbkbokkk#",
	"#kbbkkbkbkk#",
	"#bh#usbu#hb#",
	"kup#llll#puk",
	".busllllsub.",
	"..kbussuuk.."
]
const PROFILE := [
	"####kkkkk##",
	"#kbbbookbk#",
	"#kkbkkkbbk#",
	".kkbuskhs#s",
	".#kkspplw#u",
	".#kbbssllsk",
	"..##uusubk."
]
const BACK := [
	"############",
	"#kkbbbbbkkk#",
	"#kbbobbbkbk#",
	".#kkbkbkbk#.",
	".#kkk#kk#k#.",
	"..##kb#kk#..",
	"...#kkkk#..."
]
const COAT := [
	"..#xxxxxx#..",
	".#rRRRrrrr#.",
	"#cLrAxxxcdn#",
	"hdcMtnndcdn#",
	"hncdOtdcddh#",
	"#hddnOydddh#",
	".hcdnnbOdn#.",
	".hdndddnMn#.",
	".#cccdddnnh.",
	".#hhhnhhhh#."
]
const PACK := [
	"..#xxxxxx#..",
	".#RRrrrxrR#.",
	"#Ldcdxxnddn#",
	"hcOydnndcdn#",
	"hdnMtdcdddh#",
	"hncdnOydndh#",
	".hddnnbOdn#.",
	".hcdnndnMn#.",
	".#cccddddnh.",
	".#hhhnhhhh#."
]
const SIDE := [
	"..#xxx##.",
	".#Rrrrxr#",
	"#cdrxxMgo",
	"#dcddnOdh",
	"#cndnMddh",
	"#ndnObdn#",
	"#dnMnddh#",
	"#dOdnndh#",
	"#cccddnh#",
	"##hhhhhh#"
]
const BAG := [".kkkk.","kyYYgk","kOOOMk","kbAtyk","kMggHk","koMMok",".kkkk."]
const TIE := ["..xxrRrrx","xrRRrrxx.","rrxx.....","r........"]

static func _stamp(img: Image, brush: Array, x: int, y: int) -> void:
	for j: int in range(brush.size()):
		var row: String = brush[j]
		for i: int in range(row.length()):
			if row[i] != ".": img.set_pixel(x+i,y+j,Color(INK[row[i]]))

static func _arm(rig: Gait, which: int) -> void:
	var ix := (rig.phase+(8 if which>0 else 0))%16
	var swing := int(Gait.SWING[ix]) if rig.walking else 0
	var x := (11 if rig.side else 12+which*5)+rig.lean
	var y := 15+rig.sink
	var shoulder := Vector2i(x,y)
	var elbow := Vector2i(x+which,y+3)
	var hand := Vector2i(x+which,y+5)
	if rig.side:
		elbow.x=11+roundi(swing*.7)
		hand.x=12+swing
		hand.y-=int(swing>=1)+int(absi(swing)>=3)
	else:
		hand.y+=roundi(swing*.48)*(1 if rig.back else -1)
		elbow.x+=which*int(absi(swing)>2)
	rig.sleeve(shoulder,elbow,hand,Color(INK["d"]),Color(INK["L"]),Color(INK["A"]),Color(INK["l"]),Color(INK["s"]))

static func make(row: int, frame: int, palette: Callable) -> Dictionary:
	var rig := Gait.new()
	rig.canvas(24,28,1)
	rig.begin_stride(frame,row==1 or row==2,row==3)
	var img := rig.img
	var side := rig.side
	var back := rig.back
	var lean := rig.lean
	var compression := rig.sink
	var flap := int(rig.walking and rig.phase%8 in [2,3,4])
	var bag := int(rig.walking and rig.phase in [3,4,5,6])-int(rig.walking and rig.phase in [11,12,13,14])
	rig.leg(-1,Gait.COAL,Gait.TEAL,true)
	if side: _arm(rig,-1)
	rig.leg(1,Gait.COAL,Gait.TEAL,true)
	if side:
		_stamp(img,TIE,3,15+compression-flap)
		_stamp(img,SIDE,8+lean,14+compression)
		_stamp(img,BAG,6+bag,18+compression)
		_arm(rig,1)
		_stamp(img,PROFILE,7+lean,8)
	else:
		_arm(rig,-1)
		_arm(rig,1)
		_stamp(img,PACK if back else COAT,6+lean,14+compression)
		_stamp(img,BAG,(5 if back else 13)+bag,18+compression)
		_stamp(img,BACK if back else FACE,6,8)
		if back: _stamp(img,TIE,3,15+compression-flap)
	# The hat is heavy. Keep its crown level through both transfers,
	# with the sea-glass pin on the same side through a change of view.
	if row==1: img.flip_x()
	_stamp(img,HAT,2,1)
	img.set_pixel(7,6,Color(INK["Z"]))
	img.set_pixel(8,6,Color(INK["i"]))
	palette.call(img)
	# A separate 1 px rim keeps the silhouette legible over golden sand
	# without changing the foot anchor, sprite size or occlusion bounds.
	var light := Image.create(26,30,false,Image.FORMAT_RGBA8)
	for y: int in range(27):
		for x: int in range(24):
			if img.get_pixel(x,y).a < .5: continue
			if x > 0 and img.get_pixel(x-1,y).a < .5: light.set_pixel(x,y+1,Color("ffe892aa"))
			if x < 23 and img.get_pixel(x+1,y).a < .5: light.set_pixel(x+2,y+1,Color("fff1cc77"))
			if y == 0 or img.get_pixel(x,y-1).a < .5: light.set_pixel(x+1,y,Color("fff7ceeb"))
	return {"texture":ImageTexture.create_from_image(img),"rim":ImageTexture.create_from_image(light),"mirror":false}
