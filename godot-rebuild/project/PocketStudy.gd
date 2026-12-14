extends RefCounted
## A painted example on an empty page. It has its own ink, stems and
## palette and is never written out as the player's photograph.
const Vista = preload("res://PastureVista.gd")
const Beds = preload("res://HayBeds.gd")
const Frames = preload("res://HerdFrames.gd")
const Pose = Frames.Pose
const SIZE := Vector2i(180,120)
var _beds := Beds.new()
var _skies := {}
var _paper: Image

func _dab(x:int,y:int,w:int,h:int,pigment:String) -> void:
	var clip := Rect2i(x,y,w,h).intersection(Rect2i(Vector2i.ZERO,SIZE))
	if clip.has_area(): _paper.fill_rect(clip,Color(pigment))

func _stamp(image: Image, x: int, y: int, zoom: int) -> void:
	image.resize(image.get_width()*zoom,image.get_height()*zoom,Image.INTERPOLATE_NEAREST)
	_paper.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(x-image.get_width()/2,y-image.get_height()))

func _meadow(kind: int, when: int) -> void:
	if not _skies.has(when):
		var view := Vista.new()
		view.ink({"day":[0,32,65,0][when],"minute":[430,1040,1290,620][when]}, {})
		_skies[when]=view._painting.get_image()
		view.free()
	_paper.blit_rect(_skies[when],Rect2i(18,0,180,84),Vector2i.ZERO)
	const PALETTES := [["406e48","538949","78ab54","acc758","d5df7a","fff1ad"],
		["47384c","704355","94544b","c47043","eb9a52","ffce7b"],
		["1e2b47","273255","343953","495563","656b7a","ffd28e"],
		["22504d","307457","71a451","a4c25a","d4db7a","ffedab"]]
	var swatch: Array = PALETTES[when]
	for x: int in SIZE.x:
		var h := 75+roundi(2.*cos(.1*x)+1.2*sin(.22*x))
		for y: int in range(h,120):
			var light := clampi(3-(y-h)/13,0,3)
			var noise := posmod(x*141+y*47+x*y*97+kind*21,41)
			_paper.set_pixel(x,y,Color(swatch[light+int(noise<4)]))
		if x%4==1:
			_dab(x,h-2-(x%3),1,4+x%3,swatch[2])
			_dab(x+1,h-1,x%2+1,4,swatch[3])
	for i: int in 114:
		var x := (i*73+3+kind*29)%180
		var y := 83+(i*13+i*i*9)%33
		_dab(x,y,2+i%4,1,swatch[(i+2)%4])
		if i%7==1:
			_dab(x+1,y-2,1,3,swatch[1])
			_dab(x,y-3,2,2,swatch[5])
	# A cut paper branch just inside the top of the mount.
	for i: int in 26:
		_dab(i,4+i/3,2,2,swatch[0])
		if i%4==2:
			var y := i/3-1 if i%8<4 else i/3+7
			_dab(i-2,y+1,7,4,swatch[1])
			_dab(i-1,y,5,3,swatch[2])
			_dab(i+1,y,2,1,swatch[4])
	for i: int in 26:
		var x := (i*37+4)%180
		if x>44 and x<135: continue
		var h := 7+(i*7%14)
		for j: int in h:
			_dab(x+j/4,120-j,2,1,swatch[0])
			_dab(x+1+j/4,119-j,1,1,swatch[2])
		_dab(x+h/4,118-h,2,3,swatch[4])
		_dab(x+h/4+1,117-h,1,1,swatch[5])

func _lamplight(kind:int) -> void:
	for y: int in range(40,120):
		var ink:String=["58313d","643638","713d35","78443a","734035","5f3635","4d2b32"][(y-40)/12]
		_dab(0,y,180,1,ink)
		if y%10==0:
			_dab(0,y,180,1,"3e2731")
			_dab(0,y+1,180,1,"9b5540")
	for i: int in 158:
		_dab((i*33+i*i)%180,54+(i*41+i*i*2)%63,1+i%8,1,"613139")
	for x: int in [0,152]:
		_dab(x,0,28,76,"2c202e")
		for i: int in 3:
			_dab(x+i*8+2,0,7,72,"593439" if i!=1 else "673635")
			_dab(x+i*8+3,0,1,72,"824538")
		_dab(x+1,46,26,4,"975439")
		_dab(x+1,47,26,2,"aa6941")
		_dab(x,0,28,7,"482736")
		_dab(x+12,4,2,15,"2e2033")
		_dab(x+8,18,11,3,"391f2b")
		_dab(x+6,21,15,16,"794032")
		_dab(x+7,22,13,12,"d06531")
		_dab(x+9,22,9,11,"ffae46")
		_dab(x+10,24,6,8,"ffe48a")
		_dab(x+12,24,2,6,"fff5c6")
		_dab(x+5,21,17,2,"352336")
		_dab(x+5,34,17,3,"39212f")
	_dab(24,38,132,6,"412437")
	_dab(24,38,132,2,"985942")
	_dab(79,0,3,39,"4b2936")
	for i: int in 22:
		_dab(13+(i*71+kind*23)%151,47+(i*19)%62,2,1,"c97b4d")

func sample(frames: RefCounted, kind: int, when: int) -> Texture2D:
	_paper=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	_meadow(kind,when)
	if when==2: _lamplight(kind)
	var pose:int = [Pose.GRAZE,Pose.HAPPY,Pose.DEEP,Pose.WATCH][when]
	var sitter: Image=frames.texture(kind,pose,Frames.leans_right(kind,kind)).get_image()
	var scale := 3 if sitter.get_height()==20 else 2
	if when==2:
		_stamp(_beds.texture(kind,0).get_image(),91,118,2)
	else:
		for i:int in 9:
			var w := 53-absi(4-i)*5
			_dab(90-w/2,86+i,w,1,"423243" if when==1 else "3b6641")
	_stamp(sitter,90,94,scale)
	if when==1:
		for i:int in 4:
			var x := 48+i*23
			var y := 32+i*17%40
			_dab(x-1,y,4,2,"ffba66")
			_dab(x,y-1,2,4,"ffed9a")
	for i: int in 54:
		var x := (i*41+kind*9)%180
		var y := 103+(i*i*3+i*17)%17
		_dab(x,y,3+i%5,1,["6f9951","b86041","9d5439","699747"][when])
	return ImageTexture.create_from_image(_paper)
