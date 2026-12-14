extends RefCounted
## At portrait magnification a skewed texel turns into a long staircase.
## Project opaque native pixels onto the same grid as the animal instead.
## Cache one sun angle only and release every stencil on leaving the finder.
var _angle := Vector2.INF
var _data := {}

func reset() -> void:
	_angle=Vector2.INF
	_data.clear()

func _stamp(tex: Texture2D) -> Texture2D:
	var id := tex.get_instance_id()
	if _data.has(id): return _data[id]
	var img := tex.get_image()
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w+h*2,h,false,Image.FORMAT_RGBA8)
	var heights := PackedInt32Array()
	heights.resize(out.get_width())
	heights.fill(-1)
	for y:int in h:
		var altitude:=h-y-1
		var run:=roundi(altitude*_angle.x)
		var at:=roundi(altitude*_angle.y)
		for x:int in w:
			if img.get_pixel(x,y).a<.3: continue
			var side := x+run+h
			var lit := 1.-.44*float(altitude)/float(h)
			var old := heights[side]
			if old>at+1 and old<=at+3:
				for z:int in range(at+1,old): out.set_pixel(side,z,Color(1.,1.,1.,lit))
			out.set_pixel(side,at,Color(1.,1.,1.,lit))
			heights[side]=at
	_data[id]=ImageTexture.create_from_image(out)
	return _data[id]

func draw(view: Node2D, objects: Array, scene: String, light: RefCounted) -> void:
	var open := scene=="overworld"
	var angle := Vector2(light._slant,light._length) if open else Vector2(.18,.16)
	if angle!=_angle:
		reset()
		_angle=angle
	var strength: float = .1+light._sun*.22 if open else .17
	for obj: Dictionary in objects:
		if not obj.has("animal") or obj.has("grounded"): continue
		obj.grounded=true
		var tex: Texture2D=obj.texture
		var stamp := _stamp(tex)
		var size:=stamp.get_size()*.5
		var at: Vector2=obj.feet
		view.draw_texture_rect(stamp,Rect2(at-Vector2(size.x*.5,0.),size),false,Color(.095,.13,.23,strength))
		for i: int in 2:
			var side:=maxf(1.,roundf(tex.get_width()*(.27-float(i)*.09))*.5)
			view.draw_rect(Rect2(at-Vector2(side,.5),Vector2(2.*side,1.5-i*.5)),Color(.085,.10,.2,.13))
