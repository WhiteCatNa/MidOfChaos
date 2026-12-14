extends RefCounted
## Fine ink and gouache on the survey sheet. The map owns every position,
## shore sample, click target and label. This layer has no geography of its own.
const C := preload("res://CoastPaint.gd")
const COLOURS := [
	[Color("2b514b"),Color("387a5a"),Color("79aa62"),Color("ccd77e")],
	[Color("244849"),Color("27715d"),Color("63a762"),Color("bbd879")],
	[Color("693b36"),Color("ab5038"),Color("ed8b45"),Color("ffce6c")],
	[Color("365567"),Color("558084"),Color("a0c3b9"),Color("fff6dc")]
]
const BLUE := Color("29384b")
const GILT := Color("f4cc78")
const VELLUM := Color("fff4c8")
var _pigment: Texture2D

func paper(view: Control, rect: Rect2) -> void:
	if _pigment == null:
		var img := Image.create(320,180,false,Image.FORMAT_RGBA8)
		var cloud := FastNoiseLite.new()
		cloud.seed = 8608
		cloud.frequency = .032
		cloud.fractal_octaves = 3
		for y: int in range(180):
			for x: int in range(320):
				var n := cloud.get_noise_2d(x,y*1.4)
				var k := C._hash(x,y,18)
				var tone := floorf(n*5.)*.024+float(k%12)*.002
				var edge := minf(minf(x,319-x),minf(y,179-y))
				tone -= .085*(1.-smoothstep(0.,8.,edge))
				var dye := Color("1e3648") if tone<0.0 else Color("fff2b5")
				dye.a = absf(tone)
				img.set_pixel(x,y,dye)
		_pigment = ImageTexture.create_from_image(img)
	view.draw_texture_rect(_pigment,rect,false)

static func pine(view: Control, pos: Vector2, season: int, n: int) -> void:
	var palette: Array = COLOURS[clampi(season,0,3)]
	var foot := pos.round()+Vector2(0,5)
	var step := 1 if n%3==2 else 0
	view.draw_rect(Rect2(foot-Vector2(3,2),Vector2(10,3)),Color("34493555"))
	view.draw_rect(Rect2(foot-Vector2(1,4),Vector2(2,5)),Color("684234"))
	for i: int in range(3+step):
		var span := 5-i
		var top := foot-Vector2(span,6+i*3)
		view.draw_rect(Rect2(top+Vector2(0,1), Vector2(span*2,3)),palette[0])
		view.draw_rect(Rect2(top+Vector2(1,0), Vector2(span*2-2,3)),palette[1])
		view.draw_rect(Rect2(top+Vector2(1,1), Vector2(span-1,2)),palette[2])
		view.draw_rect(Rect2(top+Vector2(1,0), Vector2(span,1)),palette[3])

static func wash(view: Control, rect: Rect2, coast: PackedVector2Array, dike: float, surge: bool) -> void:
	if coast.size() < 3 or rect.size.x < 240. or rect.size.y < 160.: return
	# The signed offset under each wavelet is from the current tide contour.
	for n: int in range(2,coast.size()-1,4):
		var edge := coast[n].round()
		var key := C._hash(19,n,73)
		if edge.x < rect.position.x+13 or edge.x > rect.end.x-14: continue
		var y := rect.position.y+8.+(edge.y-rect.position.y-18.)*(float(key%91)/91.)
		if y > rect.position.y+8 and y < edge.y-9:
			var p := Vector2(edge.x,roundf(y))
			var dye := Color("b7e6da70") if key%3 else Color("b7e6da45")
			view.draw_rect(Rect2(p,Vector2(3+key%8,1)),dye)
			if key%3==1:
				view.draw_rect(Rect2(p+Vector2(-2,2),Vector2(3,1)),dye)
				view.draw_rect(Rect2(p+Vector2(5,2),Vector2(4,1)),dye)
		if surge: continue
		var dy := dike-edge.y-14.
		if dy < 5.: continue
		var pos := edge+Vector2(0,8.+roundf(dy*(float((key/191)%97)/97.)))
		view.draw_rect(Rect2(pos,Vector2(2+key%4,1)),Color("9854334d"))
		view.draw_rect(Rect2(pos+Vector2(1,-1),Vector2(3+key%3,1)),Color("fff6cb83"))
		if key%4==1:
			view.draw_rect(Rect2(pos+Vector2(-3,2),Vector2(2,1)),Color("9959314b"))
			view.draw_rect(Rect2(pos+Vector2(2,4),Vector2(5,1)),Color("fff2caa2"))

static func house(view: Control, mp: Vector2, broad: bool, roof: Color, sun: Color) -> void:
	var w := 7 if broad else 6
	var p := mp.round()
	var line := Color("4e3131")
	view.draw_rect(Rect2(p+Vector2(2-w,3),Vector2(w*2,3)),Color("5b452f62"))
	view.draw_rect(Rect2(p+Vector2(-w,-3),Vector2(w*2,8)),line)
	view.draw_rect(Rect2(p+Vector2(1-w,-1),Vector2(w*2-2,5)),VELLUM)
	view.draw_rect(Rect2(p+Vector2(-1,1),Vector2(2,4)),Color("713e2e"))
	view.draw_rect(Rect2(p+Vector2(2-w,1),Vector2(2,2)),Color("bb7745"))
	view.draw_rect(Rect2(p+Vector2(w-4,1),Vector2(2,2)),Color("bb7745"))
	for i: int in range(3):
		view.draw_rect(Rect2(p+Vector2(i-w-1,-2-i*2),Vector2(2*(w+1-i),2)),line)
		view.draw_rect(Rect2(p+Vector2(i-w,-2-i*2),Vector2(2*(w-i),1)),roof)
		view.draw_rect(Rect2(p+Vector2(i-w,-2-i*2),Vector2(w-i-1,1)),sun)
	view.draw_rect(Rect2(p+Vector2(2-w,-6),Vector2(w*2-4,1)),GILT)
