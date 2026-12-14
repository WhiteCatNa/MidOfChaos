extends RefCounted
## Place the conversation invitation relative to the sprite in this frame.
## A single layer of ink avoids dark seams as a hint fades at a crossing.
const SIZE := Vector2(7.,5.5)
const EARTH := Color("493239")
const PAPER := Color("fff4d6")
const BLUSH := Color("e3567a")
const DOT := Color("6d472b")
var _cache := {}

func stamp(heart: bool) -> Texture2D:
	if _cache.has(heart): return _cache[heart]
	var img := Image.create(14,11,false,Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0,1,14,8),EARTH)
	img.fill_rect(Rect2i(1,0,12,10),EARTH)
	img.fill_rect(Rect2i(1,2,12,6),PAPER)
	img.fill_rect(Rect2i(2,1,10,8),PAPER)
	img.fill_rect(Rect2i(6,9,2,2),EARTH)
	if heart:
		for x: int in [4,8]: img.fill_rect(Rect2i(x,3,2,2),BLUSH)
		img.fill_rect(Rect2i(5,5,4,2),BLUSH)
	else:
		for x: int in [2,6,10]: img.fill_rect(Rect2i(x,4,2,2),DOT)
	_cache[heart]=ImageTexture.create_from_image(img)
	return _cache[heart]

static func _clearance(center: Vector2, obstacle: Rect2) -> float:
	var gap := (center-obstacle.get_center()).abs()-(obstacle.size+SIZE)*.5
	return smoothstep(-1.5,2.75,maxf(gap.x,gap.y))

static func layout(objects: Array, here: Vector2, visited: Dictionary, beacon: Vector2) -> Array:
	var people: Array[Dictionary]=[]
	var actors: Array[Rect2]=[]
	for part: Dictionary in objects:
		if not (part.has("villager") or part.has("counter_staff") or part.has("rim")): continue
		var feet: Vector2=part.feet
		if feet.distance_squared_to(here)>3600.: continue
		var rect: Rect2=part.rect
		# The outer margins of normal sleeves and the brim are transparent.
		var padding := 1. if rect.size.x<15. else 1.5
		var body := rect.grow_individual(-padding,0.,-padding,-1.)
		if part.has("villager") and not visited.has(part.villager):
			var distance := feet.distance_to(here)
			if distance<25.:
				var center := feet-Vector2(0,rect.size.y+3.5)
				people.append({"id":part.villager,"feet":feet,"at":center,"body":actors.size(),
					"heart":part.get("friend",false),"distance":distance})
		actors.append(body)
	if people.is_empty(): return []
	var total := 0.
	var beacon_area := Rect2(beacon-Vector2(3.,4.),Vector2(6.,7.))
	for mark: Dictionary in people:
		var center: Vector2=mark.at
		# The actual talk radius is 14. A short approach fades in before it.
		var alpha := 1.-smoothstep(13.,25.,mark.distance)
		if beacon.is_finite(): alpha*=_clearance(center,beacon_area)
		for i: int in actors.size():
			if i!=mark.body: alpha*=_clearance(center,actors[i])
		var feet: Vector2=mark.feet
		var face := feet-Vector2(0,8)
		for part: Dictionary in objects:
			if not part.has("facade"): continue
			var depth: float=part.feet.y-3.-feet.y
			if depth<=0.: continue
			var area: Rect2=part.rect
			var gap := (face-area.get_center()).abs()-area.size*.5
			alpha*=1.-smoothstep(0.,4.,depth)*(1.-smoothstep(-3.,4.,maxf(gap.x,gap.y)))
		mark.alpha=alpha
		# Blend between neighbours without sorting or a nearest-id switch.
		var score := alpha*exp(-.30*float(mark.distance))
		mark.score=score
		total+=score
	for mark: Dictionary in people:
		mark.alpha=float(mark.alpha)*float(mark.score)/maxf(.000001,total)
	return people

func paint(canvas: CanvasItem, objects: Array, here: Vector2, visited: Dictionary, beacon: Vector2) -> void:
	for mark: Dictionary in layout(objects,here,visited,beacon):
		if mark.alpha<=.01: continue
		var top: Vector2=mark.at-Vector2(3.5,2.5)
		canvas.draw_texture_rect(stamp(mark.heart),Rect2(top,SIZE),false,Color(Color.WHITE,mark.alpha))
