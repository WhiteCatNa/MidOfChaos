extends Control
## Positions are supplied by Core every tick. Only bubbles and the tail
## cycle at a lower frame rate. They stop while the session is paused.
const Plate := preload("res://FishingPlate.gd")
const REED := Color("c7ffba")
const CREAM := Color("fff0bf")
const BLUE := Color("143c53")
const SUN := Color("ffce62")
const CORAL := Color("ffae78")
var _poses: Array[Texture2D] = []
var _tick := 0.0
var _frame := 0
var _facing := 1
var _head := 0.0
var _fish := 0.0
var _left := 0.0
var _right := 0.0
var _inside := true
var _ready_to_land := false
var _frozen := true
var still := false

func setup(plate: RefCounted) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	for n: int in [0, 2, 0, -2]:
		_poses.append(plate.catch_shadow(n) if n != 0 or _poses.is_empty() else _poses[0])
	_fish = size.x * 0.5
	_head = _fish

func show_swim(left: float, right: float, fish: float, inside: bool, ready_now: bool, frozen: bool) -> void:
	# Avoid flickering between adjacent poses when a fish holds still.
	if absf(fish - _head) > 1.5:
		_facing = -1 if fish < _head else 1
		_head = fish
	if _fish == fish and _left == left and _right == right and _inside == inside and _ready_to_land == ready_now and _frozen == frozen: return
	_fish = fish
	_left = left
	_right = right
	_inside = inside
	_ready_to_land = ready_now
	_frozen = frozen
	queue_redraw()

func _process(delta: float) -> void:
	if _frozen or still: return
	_tick += delta
	if _tick < 0.125: return
	_tick = fmod(_tick, 0.125)
	_frame = (_frame + 1) % 120
	queue_redraw()

func _pixel(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), w, h), c)

func _bracket(x: float, side: int) -> void:
	var start := x if side == 1 else x-5.0
	var cap := x if side == 1 else x-20.0
	var hue := SUN if _ready_to_land else REED if _inside else CORAL
	var h := size.y
	_pixel(start - 2, 0, 9, h, BLUE)
	_pixel(start, 0, 5, h, hue)
	for y: float in [0.0,h-7.0]:
		_pixel(cap-2,y-2,24,11,BLUE)
		_pixel(cap,y,20,7,hue)
		_pixel(start,y,5,7,CREAM)
	if _inside: return
	# The arrows point towards the fish, in the direction to move the net.
	var towards := -1 if _fish < _left else 1
	if side != -towards: return
	for k: int in 5:
		var dx := x + (12 - k*3) * towards
		_pixel(dx, h*0.5-3*k-3, 5, 6, CREAM)
		_pixel(dx, h*0.5+3*k-3, 5, 6, CREAM)

func _draw() -> void:
	if _poses.is_empty(): return
	var height := size.y
	var y := height*0.5
	for i: int in 13:
		var rise := (_frame + 29*i)%60
		var x := (i*109+51)%815 + roundi(sin(rise*.22)*3)
		var by := 129 - rise*2
		if absf(x - _fish) < 44.0: continue
		if i%3 == 0:
			_pixel(x-1, by-2, 4, 2, Color("c1ffffa0"))
			_pixel(x-2, by, 2, 3, Color("b2f5ffb0"))
			_pixel(x+3, by, 2, 3, Color("b2f5ff70"))
			_pixel(x, by+3, 3, 2, Color("b2f5ff70"))
		else:
			_pixel(x, by, 3, 3, Color("dbffff99"))
	var span := _right-_left
	for ypos: float in [1.0,height-5.0]:
		_pixel(_left,ypos,span,4, SUN if _ready_to_land else REED if _inside else CORAL)
	_bracket(_left,1)
	_bracket(_right,-1)
	for i: int in 4:
		_pixel(_fish-12+i*3, 10+i*3, 24-i*6, 3, CREAM)
		_pixel(_fish-12+i*3, height-13-i*3, 24-i*6, 3, CREAM)
	if not still:
		for k: int in 4:
			var trail := (_frame+5*k)%18
			var x0 := _fish - _facing*(40+trail)
			_pixel(x0, y+(k-2)*6, 7 if k%2 else 4, 2, Color("bef4e7ab"))
	draw_set_transform(Vector2(roundf(_fish),y),0.0,Vector2(_facing,1))
	draw_texture_rect(_poses[_frame%4],Rect2(-36,-20,72,40),false)
	draw_set_transform(Vector2.ZERO)
