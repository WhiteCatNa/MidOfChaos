extends "res://HerdSketch.gd"
## Ground layer. Stalks stay where they fell when the resident walks away.
## Three arrangements per species, independent of camera, day and draw order.
const STRAW := ["6e3933","935035","af693a","ca8d49","e5ad5c","ffd782"]
const RUSH := ["654036","825236","a37342","be9655","dbb76c","f4d88a"]
const HAY := ["61352f","8e4c30","a66236","bc7e45","dba65c","ffcd73"]
const FLAX := ["75503f","915d40","b77c47","d49954","eabc76","ffdd9e"]
const SPANS := [13,14,20,18,13,13,13,18,17,17]
const RISE := [5,6,8,7,5,5,5,7,7,6]
const SHEAVES := [STRAW,RUSH,HAY,RUSH,STRAW,HAY,FLAX,STRAW,HAY,RUSH]
var _beds: Dictionary = {}
var _n := 0

func _pick(bound: int) -> int:
	_n = (_n*1664525+1013904223)&0xffffffff
	return (_n>>11)%bound

func _strand(x:int,y:int,count:int,rise:int,tone:int,swatch:Array)->void:
	for u:int in count:
		var j:=roundi(rise*float(u)/count)
		spot(x+u,y+j,swatch[tone if u<count-1 else maxi(0,tone-1)])

func _remnant(cx:int,cy:int,span:int,depth:int)->void:
	var x:=cx-span
	var y:=cy+1
	match kind:
		0,1,4,5:
			# A loose quill or a down feather. The colour follows the bird.
			var feather:=CHALK
			if kind==1: feather=TEAL
			elif kind==4: feather=TOAST
			elif kind==5: feather=INDIGO
			coat(feather)
			if kind in [0,5]: x=cx+span-5
			stamp(x,y-3,["...123.","..2465.","13454..",".431...","3......"])
		2:
			stamp(cx+span-5,y-2,[".uu..u.",".utuuii","..juij.","...i...","..i...."])
		3:
			stamp(x-1,y-3,[".....t","...utj","..tuj.",".uju..","ji...."])
		6:
			stamp(x,y-3,["....u.u","...tuuj","..ggoj.",".ooob..","ob....."])
		7:
			stamp(cx+span-6,cy+depth-3,["..fP..",".ffpfP","PpPppP",".PPb.."])
		8:
			stamp(cx+span-5,cy+depth-3,[".jutu","...ij","..bb.","bao..","1b..."])
		9:
			stamp(x,y-2,["..aa...","..vva..","..kk.aa","....kvv"])

func texture(species:int,slot:int)->Texture2D:
	if species<0 or species>=SPANS.size() or slot<0:return null
	var key:=species*3+slot%3
	if _beds.has(key):return _beds[key]
	begin(species,Pose.WATCH,Vector2i(56,28))
	_letters["i"]="67804a"
	_letters["j"]="8caa57"
	_n=(key+3)*891
	var radius:int=SPANS[kind]
	var depth:int=RISE[kind]
	var straw:Array=SHEAVES[kind]
	var cx:=28
	var cy:=14
	coat(straw)
	# A depressed middle, loose irregular edge, and a compressed lower lip.
	for y:int in range(-depth,depth+1):
		var half:=int(sqrt(1.-pow(y/(depth+.75),2.))*radius)
		var x0:=cx-half-_pick(3)
		var x1:=cx+half+_pick(3)
		rect(x0,cy+y+2,x1-x0,1,"3a1e2e66")
		rect(x0,cy+y+1,x1-x0,1,straw[0])
		rect(x0,cy+y,x1-x0,1,straw[2 if y<0 else 1])
		for x:int in range(x0+1,x1-1):
			var compressed:=absi(x-cx)<half-4 and absf(y+.5)<depth*.58
			var tone:=1+_pick(2) if compressed else 2+_pick(2)
			spot(x,cy+y,straw[tone])
	for j:int in radius*2:
		var x:=cx-radius+_pick(2*radius-3)
		var y:=cy-depth+1+_pick(depth*2-2)
		_strand(x,y,2+_pick(5),_pick(3)-1,1+_pick(3),straw)
	for j:int in radius*3:
		var angle:float=TAU*(float(j)+.15+_pick(8)*.08)/(radius*3.)
		var x:=cx+roundi((radius-1-_pick(3))*cos(angle))
		var y:=cy+roundi((depth-_pick(3))*sin(angle))
		var tilt:=clampi(roundi(2.*cos(angle)*(-1 if sin(angle)>0 else 1)),-2,2)
		var length:=3+_pick(6)
		_strand(x-length/2,y+1,length,tilt,1+_pick(2),straw)
		_strand(x-length/2,y,length,tilt,3+_pick(3),straw)
	for i:int in 6:
		var x:=cx+(-1 if _pick(2) else 1)*(_pick(4)+radius-2)
		var y:=cy-depth+_pick(depth*2+3)
		_strand(x,y,2+_pick(3),_pick(4)-2,2+_pick(3),straw)
	_remnant(cx,cy,radius,depth)
	if _pick(2):image.flip_x()
	var mat:=ImageTexture.create_from_image(image)
	_beds[key]=mat
	return mat
