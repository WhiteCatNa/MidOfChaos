extends RefCounted
## A shop floor is a view of an existing shift. The simulation decides who
## is present. Walking between work surfaces is local to this room, and a
## click on an apron uses the same service as the counter immediately below.
const Motion := preload("res://VillageMotion.gd")
const A := Motion.A
const POST := Vector2(80,48)
# Feet, seconds at work, action, look direction, carrying en route.
const STATIONS := {
	19: [[Vector2(86.,35.),3.6,A.READING,Vector2.DOWN,false],
		 [Vector2(72.,34.),4.5,A.HANDLING,Vector2.DOWN,true],
		 [Vector2(75.,28.),1.35,A.WATCHING,Vector2.LEFT,false]],
	22: [[Vector2(75.,39.),3.1,A.HANDLING,Vector2(.54,1.),false],
		 [Vector2(64.,29.),2.6,A.HANDLING,Vector2.UP,true],
		 [Vector2(90.,29.),2.1,A.HANDLING,Vector2.UP,true]],
	23: [[Vector2(90.,35.),3.,A.HANDLING,Vector2.DOWN,false],
		 [Vector2(72.,35.),2.5,A.HANDLING,Vector2.DOWN,true],
		 [Vector2(64.,29.),1.5,A.READING,Vector2.RIGHT,false],
		 [Vector2(80.,34.),2.2,A.WATCHING,Vector2.DOWN,false]],
}
var member := -1
var last := -1.
var feet := Vector2.ZERO
var index := 0
var pause := 0.
var speed := 0.
var motion := {}
var serving := false
var opacity := 1.

func clear() -> void:
	member=-1
	last=-1.
	motion.clear()

func _arrive() -> void:
	var station: Array=STATIONS[member][index]
	feet=station[0]
	pause=float(station[1])
	speed=0.

func _advance(dt: float, hero: Vector2, now: float) -> void:
	# Finish a step, then turn to the visitor. Hysteresis prevents a
	# repeated greeting at the very edge of the approach.
	var at_bar := hero.distance_to(POST)<(24. if serving else 19.)
	if at_bar!=serving:
		serving=at_bar
		pause=0.
	var station: Array=STATIONS[member][index]
	var destination: Vector2=station[0]
	if serving:
		destination=Vector2(77.,38.) if member==22 else Vector2(80.,35.)
	elif pause>0.:
		pause=maxf(0.,pause-dt)
		if pause<=0.:
			index=(index+1)%STATIONS[member].size()
			station=STATIONS[member][index]
			destination=station[0]
	var distance := feet.distance_to(destination)
	if distance>.001:
		var want := minf(11.5 if member==22 else 13.5,sqrt(86.*distance))
		speed=move_toward(speed,want,dt*46.)
		feet=feet.move_toward(destination,speed*dt)
		if feet==destination:
			if serving: speed=0.
			else: _arrive()
	elif pause<=0. and not serving: _arrive()
	var moving := feet!=destination
	var activity := int(station[2])
	var look := feet+(station[3] as Vector2)*7.
	if moving:
		activity=A.CARRYING if station[4] and not serving else A.WALKING
		look=destination
	elif serving:
		activity=A.GREETING
		look=hero
	if motion.has("move_timer"): motion.move_timer=maxf(0.,float(motion.move_timer)-dt)
	Motion.sample(motion,member,feet,look,activity,hero,now)

func queue(view: Node2D, state: Dictionary, now: float) -> void:
	var id := int(state.get("counter_staff",-1))
	var dt := clampf(now-last,0.,.10) if last>=0. else 0.
	last=now
	if not STATIONS.has(id):
		if member<0: return
		opacity=maxf(0.,opacity-dt*2.8)
		if opacity<=0.:
			member=-1
			motion.clear()
			return
	elif id!=member:
		member=id
		index=0
		serving=false
		opacity=0. if dt>0. else 1.
		motion.clear()
		_arrive()
	else:
		opacity=minf(1.,opacity+dt*2.8)
	_advance(dt,view._finite_vec2(state.get("player"),POST+Vector2(0,32)),now)
	var point := Motion.foot(motion,now)
	var frame := Motion.step(motion,point)
	var gesture := Motion.gesture(motion,member,now)
	var face: int=motion.face
	var texture: Texture2D=view._art.villager(member,1 if face==3 else face,frame,gesture,motion.glance)
	var count: int=view._objects.size()
	view._add_object(texture,point,12,14,.5,false,motion.left,opacity)
	if count<view._objects.size() and id==member and opacity>=.5:
		view._objects[count]["counter_staff"]=member
