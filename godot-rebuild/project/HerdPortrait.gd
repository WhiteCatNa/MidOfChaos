extends Control
## The selected animal's portrait on a small meadow at dusk.
var portrait: Texture2D
var mood := -1
var egg := false

func set_animal(texture: Texture2D, value: int, incubating: bool) -> void:
	if portrait == texture and mood == value and egg == incubating: return
	portrait = texture
	mood = value
	egg = incubating
	queue_redraw()

func _box(x: int, y: int, w: int, h: int, ink: String) -> void:
	draw_rect(Rect2(x,y,w,h),Color(ink))

func _draw() -> void:
	if portrait == null: return
	_box(5,1,68,62,"1a292d")
	_box(3,3,72,58,"1a292d")
	_box(7,3,64,58,"f2c97e")
	_box(5,5,68,54,"f2c97e")
	_box(7,7,64,50,"75b9bb")
	_box(7,19,64,16,"a8d9bd")
	_box(7,30,64,15,"ffdf93")
	_box(13,14,12,3,"fff3d3")
	_box(16,12,6,2,"fff3d3")
	_box(57,23,9,2,"fff3d3")
	for i: int in 32:
		var horizon := 35 + roundi(4.*sin(i*.27))
		_box(7 + 2*i,horizon,2,57-horizon,"87ac5b")
		_box(7 + 2*i,horizon,2,2,"bdcf76")
	_box(7,49,64,8,"578756")
	_box(22,49,34,4,"345862")
	for x: int in [12,16,57,64]:
		_box(x,46 + (x%3),2,6,"b4ce76")
		_box(x,45 + (x%3),3,3,"fff0ad")
	var raw := portrait.get_size()
	var scale_factor := maxf(1.,floorf(minf(60./raw.x,48./raw.y)))
	var drawn := raw * scale_factor
	var at := Vector2(roundf(39. - drawn.x * .5), 52. - drawn.y)
	draw_texture_rect(portrait,Rect2(at,drawn),false)
	if egg or mood < 0 or mood > 100: return
	for i: int in 5:
		var x := 174 + i * 19
		_box(x,43,17,9,"122b39")
		_box(x+1,44,15,7,"53727a")
		var bar := roundi(15.*clampf((mood - i*20)/20.,0.,1.))
		if bar > 0:
			_box(x+1,44,bar,7,"eeab54")
			_box(x+1,44,bar,2,"ffdf8d")
