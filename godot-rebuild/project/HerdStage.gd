extends RefCounted
## One projection for sprites, labels and hit testing. World coordinates,
## action range and which animal earns care always belong to Core.
const Nest = preload("res://NestShelf.gd")
const Frames = preload("res://HerdFrames.gd")
const Pose = Frames.Pose
const PITCH := Vector2(.5,.5)
const OFFSETS := [Vector2.ZERO,Vector2(-7.,0.),Vector2(7.,0.),Vector2(0.,-5.),
	Vector2(-11.,0.),Vector2(11.,0.),Vector2(-7.,-5.),Vector2(7.,-5.),
	Vector2(-14.,0.),Vector2(14.,0.),Vector2(0.,-10.),Vector2(-9.,-9.),Vector2(9.,-9.),
	Vector2(-10.,6.),Vector2(10.,6.),Vector2(-13.,6.),Vector2(13.,6.)]
var _rows: Array = []
var _feet: Dictionary = {}
var _bodies: Dictionary = {}
var _bubbles: Dictionary = {}
var _ends: Dictionary = {}
var _hearts: Dictionary = {}
var _scene := ""
var _epoch := -1
var _steps := {}
var _art: RefCounted
var frames := Frames.new()
var _night := false
var _day := -1
var _stations: Array = []
var _nuzzle := {}
var _sitter := -1
var _posing := false
var _acknowledging := -1.

static func _id(a: Dictionary) -> int:
	return int(a.get("area_id", -1))*4096 + int(a.get("index",-1))

# A call in portrait mode is visual only. It cannot create a greeting,
# move an animal, affect care or leave a heart after the lens closes.
func look_up(row: Dictionary) -> bool:
	if _night or row.get("petted")!=true or row.get("incubating")!=false: return false
	for a: Dictionary in _rows:
		if _id(row)==_id(a) and a.get("kind")==row.get("kind") and a.get("petted")==true:
			_sitter=_id(a)
			_acknowledging=0.
			return true
	return false

func set_portrait(active: bool) -> void:
	_posing=active
	if not active: end_portrait()
	if not _rows.is_empty(): _project()

func end_portrait() -> void:
	_sitter=-1
	_acknowledging=-1.

func reset() -> void:
	end_portrait()
	_rows = []
	_feet.clear()
	_bodies.clear()
	_bubbles.clear()
	_ends.clear()
	_hearts.clear()
	_scene = ""
	_epoch = -1
	_steps.clear()
	_stations.clear()
	_day = -1
	_night = false
	_nuzzle.clear()

func _greet(rows: Array) -> void:
	# Changes of selection may rebuild every Dictionary. A real first
	# pat, feed or collection changes the individual animal's petted bit.
	var previous := {}
	for a: Variant in _rows:
		if a is Dictionary and a.get("incubating")==false and a.get("petted")==false:
			previous[_id(a)] = a.get("kind")
	for a: Variant in rows:
		if not a is Dictionary or a.get("incubating")!=false or a.get("petted")!=true: continue
		var id := _id(a)
		if id>=0 and previous.has(id) and previous[id]==a.get("kind"):
			_nuzzle[id] = 0.

func observe(art: RefCounted, scene: String, state: Dictionary, data: Dictionary) -> void:
	var rows: Variant = data.get("animals")
	if not rows is Array or rows.is_empty():
		if not _rows.is_empty(): reset()
		return
	var epoch := int(data.get("epoch",-1))
	if _scene != scene or _epoch != epoch:
		reset()
		_scene = scene
		_epoch = epoch
	_art = art
	_stations = data.facilities if _scene=="coop" and data.get("facilities") is Array else []
	var dirty := not is_same(_rows,rows)
	var day := int(state.get("day",-1))
	_night = _scene in ["barn","coop"] and float(state.get("minute",720.)) >= 1260.
	if _day!=day:
		_nuzzle.clear()
		_day = day
	elif dirty and not _rows.is_empty():
		_greet(rows)
	_rows = rows
	var player: Variant = state.get("player")
	# Each neighbour can return to its own patch at the same time as
	# the next one steps out of the way. No player input is needed for
	# either step to finish after a final position snapshot.
	for step: Dictionary in _steps.values(): step.goal=0.
	if not _night and player is Vector2 and player.is_finite():
		for a: Variant in _rows:
			if not a is Dictionary or not a.get("pos") is Vector2 or not a.pos.is_finite(): continue
			if a.get("incubating")!=false or int(a.get("group_count",1)) != 1: continue
			var delta: Vector2 = a.pos - player
			if absf(delta.x)>=10. or delta.y < -14. or delta.y>8.: continue
			var id := _id(a)
			if id < 0: continue
			var small: bool = a.get("kind") in [0,1,4,5,6]
			var reach := 8.5 if small else 10.5
			var beside := 1.-smoothstep(1.,reach,absf(delta.x))
			var behind := 1.-smoothstep(4.,14.,-delta.y) if delta.y<0. else 1.-smoothstep(1.,8.,delta.y)
			var goal := snappedf(reach*beside*behind,.5)
			if _scene=="overworld" and a.pos.x<21.: goal=minf(goal,maxf(0.,a.pos.x-9.))
			if goal<.5: continue
			if not _steps.has(id):
				_steps[id] = {"x":0.,"side":_open_side(a,delta.x),"stride":0.,"settle":0.}
			_steps[id].goal=goal
	if dirty: _project()

func _open_side(a: Dictionary, dx: float) -> float:
	var left := 34.
	var right := 34.
	for f: Variant in _stations:
		if not f is Dictionary or not f.get("pos") is Vector2: continue
		var v: Vector2 = f.pos - a.pos
		v += Nest.INCUBATOR_OFFSET if f.get("key")=="incubator" else Nest.FEEDER_OFFSET
		if absf(v.y)>=12.: continue
		if v.x<0.: left = minf(left,-v.x)
		else: right = minf(right,v.x)
	for other: Variant in _rows:
		if not other is Dictionary or not other.get("pos") is Vector2: continue
		var v: Vector2 = other.pos - a.pos
		if absf(v.y) >= 13. or absf(v.x) < .1: continue
		if v.x < 0.: left = minf(left, -v.x)
		else: right = minf(right,v.x)
	# On the narrow coastal path use the strip beside the fence, never
	# the farm plot beyond it. Keep even a wide tail inside the map.
	if _scene=="overworld" and a.pos.x<21.: return -1.
	if absf(left - right) >= 2.: return -1. if left > right else 1.
	return -1. if dx < 0. else 1.

func advance(delta: float) -> void:
	if not is_finite(delta) or delta<=0.: return
	if _acknowledging>=0.:
		_acknowledging+=delta
		if _acknowledging>=1.55: end_portrait()
	for id: int in _nuzzle.keys():
		_nuzzle[id] += delta
		if _nuzzle[id] >= 1.55: _nuzzle.erase(id)
	if _steps.is_empty(): return
	var dirty := false
	for id: int in _steps.keys():
		var state: Dictionary = _steps[id]
		var prior: float = state.x
		state.x=move_toward(prior,state.goal,22.*minf(delta,.1))
		state.stride+=absf(state.x-prior)
		if snappedf(prior,.5)!=snappedf(state.x,.5):
			state.settle=.052
			dirty=true
		else:
			state.settle=maxf(0.,state.settle-delta)
		if state.settle==0. and state.x==0. and state.goal==0.: _steps.erase(id)
	if dirty: _project()

func affection(a: Dictionary) -> float:
	return _nuzzle.get(_id(a),-1.)

func pose(a: Dictionary, seconds: float) -> int:
	var id := _id(a)
	if _sitter==id and _acknowledging>=0.: return Frames.expression(_acknowledging)
	var pet := Frames.expression(affection(a))
	if pet>=0: return pet
	if not _posing and _steps.has(id) and _steps[id].settle>0.:
		return Pose.LEFT if fmod(_steps[id].stride,3.5)<1.75 else Pose.RIGHT
	return Frames.resting(int(a.get("kind",-1)),int(a.get("index",0)),seconds,_scene=="overworld",_night)

func frame(a: Dictionary, seconds: float) -> Texture2D:
	var kind := int(a.get("kind",-1))
	return frames.texture(kind,pose(a,seconds),Frames.leans_right(kind,int(a.get("index",0))))

func _project() -> void:
	_feet.clear()
	_bodies.clear()
	_bubbles.clear()
	_ends.clear()
	_hearts.clear()
	for a: Variant in _rows:
		if not a is Dictionary or not a.get("pos") is Vector2 or not a.pos.is_finite(): continue
		var id := _id(a)
		var at: Vector2 = a.pos
		if not _posing and _steps.has(id): at.x += _steps[id].x * _steps[id].side
		if a.get("incubating")==true: at+=Nest.NEST_OFFSET
		at = at.snapped(PITCH)
		_feet[id] = at
		if a.get("incubating")==true:
			_bodies[id] = Rect2(at-Vector2(6.,10.),Vector2(12.,10.))
			continue
		var sprite: Dictionary = _art.livestock_animal(int(a.get("kind",-1)))
		var size := Vector2(sprite.get("canvas",Vector2i(24,20))) * .5
		_bodies[id] = Rect2(at - Vector2(size.x*.5,size.y),size)
	for a: Variant in _rows:
		if not a is Dictionary or not a.get("can_collect") is bool or not a.can_collect: continue
		var id := _id(a)
		if not _bodies.has(id): continue
		var body: Rect2 = _bodies[id]
		var center := Vector2(body.get_center().x,body.position.y - 5.5)
		_bubbles[id] = _fit_bubble(id,center)

func _fit_bubble(id: int, center: Vector2) -> Rect2:
	var best := Rect2()
	var best_cost := INF
	for offset: Vector2 in OFFSETS:
		var box := Rect2((center + offset).snapped(PITCH) - Vector2(4,4),Vector2(8,8))
		if _scene=="overworld" and box.position.x<1.: continue
		var cost := 0.
		for key: int in _bodies:
			var other: Rect2 = _bodies[key]
			cost += box.grow(1.).intersection(other).get_area() * (2. if key==id else 1.)
		for value: Rect2 in _bubbles.values():
			cost += box.intersection(value.grow(2.)).get_area() * 3.
		if cost == 0.: return box
		if cost < best_cost:
			best = box
			best_cost = cost
	return best

# Reserve the complete up/down envelope of a product tag so the
# decorations stay still when an egg or wool badge bobs.
func _clear_tags(bounds: Rect2) -> bool:
	if _scene=="overworld" and bounds.position.x<0.:return false
	for badge:Rect2 in _bubbles.values():
		if bounds.intersects(badge.grow_individual(1.25,1.75,1.25,1.75)):return false
	return true

func focus_edge(a: Dictionary, side: float) -> Vector2:
	var id:=_id(a)
	if not _ends.has(id):
		var extent:=minf(body(a).size.x*.5+1.,11.)
		var best:=Vector2(extent,0.)
		for offset:Vector2 in [Vector2.ZERO,Vector2(0,-1),Vector2(-1,0),Vector2(-.5,-2),Vector2(-2,1),
				Vector2(-1.5,-2),Vector2(-2,-2.5),Vector2(0,2.5),Vector2(1.,-2),Vector2(-1.5,3),
				Vector2(-3,3),Vector2(-4,3),Vector2(-3,4.5),Vector2(-3,-2),Vector2(0,-4)]:
			var choice:=Vector2(maxf(2.5,extent+offset.x),offset.y)
			var right:=feet(a)+choice
			var left:=right-Vector2(2.*choice.x,0.)
			if _clear_tags(Rect2(right-Vector2(2.,2.),Vector2(3.5,3.5))) and _clear_tags(Rect2(left-Vector2(.5,2.),Vector2(3.5,3.5))):
				best=choice
				break
		_ends[id]=best
	var result:Vector2=_ends[id]
	return feet(a)+Vector2(result.x*side,result.y)

func heart_tip(a:Dictionary,elapsed:float)->Vector2:
	var id:=_id(a)
	if not _hearts.has(id):_hearts[id]=_heart_anchor(a)
	return Vector2(_hearts[id])-Vector2(0.,snappedf(3.*smoothstep(0.,1.,elapsed),.5))

func _heart_anchor(a:Dictionary)->Vector2:
	var side:=1. if Frames.leans_right(a.kind,a.index) else -1.
	var span:=body(a)
	var top:=Vector2(span.get_center().x,span.position.y)
	var distance:=maxf(span.size.x*.42,7.5 if _bubbles.has(_id(a)) else 0.)
	var fallback:=top+Vector2(side*distance,-1.)
	var cost:=INF
	for shift:Vector2 in [Vector2(0,-1),Vector2(0,2),Vector2(1.5,-1),Vector2(0,4),Vector2(2,3),Vector2(0,-5),Vector2(5,0),Vector2(0,6)]:
		for direction:float in [side,-side]:
			var anchor:=(top+Vector2(direction*(distance+shift.x),shift.y)).snapped(PITCH)
			var bounds:=Rect2(anchor-Vector2(2.5,4.),Vector2(5.,6.5))
			if not _clear_tags(bounds):continue
			var overlap:=0.
			for box:Rect2 in _bodies.values():
				overlap+=box.intersection(bounds).get_area()
			if overlap==0.:return anchor
			if overlap<cost:
				cost=overlap
				fallback=anchor
	return fallback.snapped(PITCH)

func feet(a: Dictionary) -> Vector2:
	return _feet.get(_id(a),a.get("pos",Vector2.ZERO))

func body(a: Dictionary) -> Rect2:
	return _bodies.get(_id(a),Rect2())

func badge(a: Dictionary, seconds: float) -> Rect2:
	var box: Rect2 = _bubbles.get(_id(a),Rect2())
	if box.has_area(): box.position.y += snappedf(sin(seconds*3.4 + a.pos.x*.2)*.5,.5)
	return box

func hit(at: Vector2, seconds: float, products: bool) -> Dictionary:
	if not at.is_finite(): return {}
	var chosen := {}
	var depth := -INF
	for a: Variant in _rows:
		if not a is Dictionary: continue
		var id := _id(a)
		if not _bodies.has(id): continue
		if products:
			if _bubbles.has(id) and badge(a,seconds).grow(.5).has_point(at): return a
			continue
		var body: Rect2 = _bodies[id]
		if body.end.y < depth or not body.has_point(at): continue
		if a.get("incubating")==true:
			if not body.grow(-.5).has_point(at): continue
		else:
			var kind := int(a.get("kind",-1))
			var mirror := Frames.leans_right(kind,int(a.get("index",0)))
			var pixel := Vector2i(((at-body.position)/PITCH).floor())
			if not frames.touches(kind,pose(a,seconds),mirror,pixel): continue
		chosen = a
		depth = body.end.y
	return chosen
