extends RefCounted
## Facing the sea. The traveller folds both legs, lowers their hat and
## sets down the shoulder bag. Keep the same 24 × 28 ground anchor.
const Keeper := preload("res://TideKeeper.gd")
const REST := [
	"....#xxxrrxx#....",
	"...#rRRRrrrrx#...",
	"..#cLdxrrrxcnd#..",
	".#cdcnnnhhndcdn#.",
	".#dcnnnnhhnncdn#.",
	".#cdnhhhnnhhndn#.",
	"#cdhccdndndnnhdh#",
	"#shhddddddnnnhhs#",
	"#u#hnhcddddhnh#u#",
	".##hhhhhhhhhhh##.",
	"...##qqqhqqq##...",
	".....#######....."
]
var _pose := {}

func pose(art: RefCounted) -> Dictionary:
	if not _pose.is_empty(): return _pose
	var img := Image.create(24,28,false,Image.FORMAT_RGBA8)
	Keeper._stamp(img,REST,2,16)
	Keeper._stamp(img,Keeper.BACK,5,10)
	Keeper._stamp(img,Keeper.TIE,1,17)
	Keeper._stamp(img,Keeper.BAG,18,21)
	Keeper._stamp(img,Keeper.HAT,1,4)
	img.set_pixel(6,9,Color(Keeper.INK["Z"]))
	img.set_pixel(7,9,Color(Keeper.INK["i"]))
	art._palette_image(img)
	var rim := Image.create(26,30,false,Image.FORMAT_RGBA8)
	for y: int in 28:
		for x: int in 24:
			if img.get_pixel(x,y).a < .5: continue
			if x == 0 or img.get_pixel(x-1,y).a < .5: rim.set_pixel(x,y+1,Color("ffe892aa"))
			if x == 23 or img.get_pixel(x+1,y).a < .5: rim.set_pixel(x+2,y+1,Color("fff1cc77"))
			if y == 0 or img.get_pixel(x,y-1).a < .5: rim.set_pixel(x+1,y,Color("fff7ceeb"))
	_pose = {"texture":ImageTexture.create_from_image(img),"rim":ImageTexture.create_from_image(rim),"mirror":false}
	return _pose
