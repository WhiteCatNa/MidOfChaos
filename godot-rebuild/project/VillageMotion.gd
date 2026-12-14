extends RefCounted
## Sample real positions from the simulation. Face, foot phase and hands
## have different timing. None of these affect pathfinding or interaction.
const People := preload("res://VillagePeople.gd")
const A := People.Activity
const G := People.Gesture
const QUARTER := PI*.5

# end time, pose. Some time between actions is deliberately left empty.
const TIE := [
	[.36,G.REST],[.57,G.REACH],[.91,G.BEND],[1.16,G.MEND],[1.47,G.BEND],
	[1.67,G.MEND],[1.84,G.BEND],[2.02,G.REACH],[2.43,G.CHECK],[2.6,G.REACH],[2.88,G.SHIFT]]
const LETTER := [
	[.31,G.REST],[.53,G.REACH],[1.34,G.READ],[1.6,G.PAGE],[2.45,G.READ],[2.68,G.REACH],[2.91,G.NOD]]
# Inside the shop a visitor leans closer to the tray and nods. Shading
# their eyes belongs on the bright strand, not at an indoor counter.
const BROWSE := [
	[.46,G.REST],[.71,G.SHIFT],[1.36,G.REACH],[1.66,G.SHIFT],[2.05,G.NOD],
	[2.52,G.REST],[2.64,G.BLINK],[3.07,G.INHALE],[3.31,G.REST],[3.72,G.NOD]]
const LOOKOUT := [
	[.51,G.REST],[.72,G.SALUTE],[1.91,G.SHADE],[2.09,G.SALUTE],[2.51,G.REST],[2.79,G.INHALE]]
const HELLO := [
	[.27,G.REST],[.44,G.SALUTE],[.73,G.WAVE],[.96,G.SALUTE],[1.19,G.WAVE],[1.33,G.SALUTE],
	[1.56,G.REST],[1.78,G.NOD]]
const TALK := [[.38,G.REST],[.57,G.NOD],[.87,G.REST],[1.19,G.REACH],[1.53,G.SHIFT],
	[1.93,G.REST],[2.13,G.BLINK],[2.52,G.REST],[2.78,G.NOD]]
const ANGLER := [
	[.54,G.REEL],[.86,G.CAST],[1.17,G.REEL],[2.14,G.REST],[2.41,G.NOD],[3.82,G.REST],
	[4.16,G.REEL],[4.4,G.CAST],[4.73,G.REEL]]
const CLOSE := [4,4,4,4,4,4,4,4,12,12,12,12,12,12,12,12]

static func foot(m: Dictionary, now: float) -> Vector2:
	var duration := float(m.get("duration",0.))
	if duration<=0.: return m.pos
	var blend := clampf((now-float(m.at))/duration,0.,1.)
	return (m.start as Vector2).lerp(m.pos,blend)

static func _quadrant(direction: Vector2, previous: int) -> int:
	var horizontal := absf(direction.x)>absf(direction.y)*(.79 if previous%2 else 1.18)
	if horizontal: return 3 if direction.x<0. else 1
	return 0 if direction.y<0. else 2

static func _turn(m: Dictionary, wanted: int, now: float) -> void:
	var old := int(m.face)
	if int(m.want)!=wanted:
		m.want=wanted
		m.turn=now
	if old==wanted:
		m.glance=0
		return
	# Turn through a three-quarter pose instead of mirroring a profile
	# in one frame. The head leads the body through both halves.
	var next := wanted
	if absi(old-wanted)==2: next=2 if old%2 else (3 if m.left else 1)
	m.glance=(2 if next==2 else -2) if old%2 else (1 if next==1 else -1)
	if now-float(m.turn)<.106: return
	m.face=next
	m.left=next==3
	m.glance=0
	m.turn=now

static func sample(m: Dictionary, id: int, p: Vector2, target: Vector2, act: int, here: Vector2, now: float) -> void:
	if not m.has("at") or p.distance_squared_to(m.pos)>6.25:
		m.clear()
		m.merge({"start":p,"pos":p,"at":now,"duration":0.,"face":2,"want":2,
			"left":false,"move_timer":0.,"stride":2.,"activity":A.IDLE,"since":now,
			"turn":now,"travel":Vector2.ZERO,"glance":0,"carried_until":-1.})
	if act!=int(m.activity):
		if m.activity==A.CARRYING: m.carried_until=now+.24
		m.activity=act
		m.since=now
	var d: Vector2 = p-m.pos
	var length := d.length()
	var looking := target-p if target!=Vector2.ZERO and target.is_finite() else Vector2.ZERO
	if length>.0001:
		m.start=foot(m,now)
		m.duration=clampf(now-float(m.at),0.,.05)
		m.pos=p
		m.at=now
		if m.move_timer<=0.:
			m.stride=2. if id%2==0 else 6.
			m.travel=d.normalized()
		else:
			m.travel=(m.travel as Vector2).lerp(d.normalized(),clampf(float(m.duration)*12.,.12,.84))
		m.stride=fposmod(float(m.stride)+length,8.)
		m.move_timer=.185
		# Look down the next few metres of the lane. A sideways step
		# around a passerby need not spin the entire body.
		if act in [A.WALKING,A.CARRYING] and looking.length_squared()>.04:
			looking=(m.travel as Vector2)*.63+looking.normalized()*.37
		elif act!=A.GREETING:
			looking=m.travel
	elif m.move_timer<=0. and act==A.IDLE and here.is_finite():
		var dist := p.distance_squared_to(here)
		if dist<196. and dist>6.25: looking=here-p
	if looking.length_squared()>.03:
		_turn(m,_quadrant(looking,int(m.face)),now)
	elif m.move_timer<=0.:
		_turn(m,int(m.want),now)

static func _beat(sequence: Array, t: float) -> int:
	for beat: Array in sequence:
		if t<beat[0]: return beat[1]
	return G.REST

static func gesture(m: Dictionary, id: int, now: float) -> int:
	var act := int(m.activity)
	var t := now-float(m.since)
	if act==A.CARRYING or now<float(m.carried_until): return G.CARRY
	if m.move_timer>.08 and act!=A.GREETING: return G.REST
	if act==A.GREETING: return _beat(HELLO,t)
	if act==A.CHATTING: return _beat(TALK,fposmod(t+id*.53,3.27))
	if act==A.PREPARING: return G.SHIFT if t>.09 else G.REST
	if act==A.HANDLING: return _beat(TIE,fposmod(t,5.7+(id%4)*.43))
	if act==A.READING: return _beat(LETTER,fposmod(t,7.26))
	if act==A.WATCHING and m.get("shop",false): return _beat(BROWSE,fposmod(t,5.71))
	if act==A.WATCHING: return _beat(LOOKOUT,fposmod(t,6.9))
	if act==A.FISHING: return _beat(ANGLER,fposmod(t,6.42))
	if t<.23 and m.move_timer>0.: return G.SHIFT
	# Stagger blinks and resting changes across the cast, including
	# visitors who enter a shop at the same time.
	var breath := fposmod(now+id*.761,4.31+float(id%4)*.27)
	if breath<.13: return G.BLINK
	if breath>2.26 and breath<2.86: return G.INHALE
	if fposmod(t+id*.613,8.41)<.88: return G.SHIFT
	return G.REST

# Keep papers dry. People who have a hand on an umbrella greet with
# their eyes and a nod, leaving the other arm to swing with the stride.
static func in_weather(outfit:int, pose:int) -> int:
	if outfit in [People.Wear.EVERYDAY,People.Wear.WOOL]: return pose
	if pose in [G.READ,G.CHECK,G.SHADE]: return G.NOD
	if pose==G.PAGE: return G.BLINK
	if outfit==People.Wear.UMBRELLA:
		if pose in [G.REACH,G.BEND,G.MEND]: return G.SHIFT
		if pose in [G.SALUTE,G.WAVE]: return G.NOD
		if pose in [G.CARRY,G.CAST,G.REEL]: return G.REST
	return pose

static func step(m: Dictionary, feet: Vector2) -> int:
	if m.move_timer<=0.: return 0
	var travel := float(m.stride)-(m.pos as Vector2).distance_to(feet)
	var ix := posmod(roundi(travel*2.),16)
	# After stopping let the trailing foot come in. Both feet never
	# leave the ground and the shadow remains on the final position.
	if m.move_timer<.115:
		ix=roundi(lerpf(float(ix),float(CLOSE[ix]),1.-float(m.move_timer)/.115))
	return 1+ix
