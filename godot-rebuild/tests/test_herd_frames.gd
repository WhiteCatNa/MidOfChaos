extends SceneTree
## Check the original atlas contract, both facings of every new pose, and
## exact click silhouettes. The animation clock is purely visual.
const Frames = preload("res://HerdFrames.gd")
const Pose = Frames.Pose
const Nest = preload("res://NestShelf.gd")
var checks := 0
var failures := 0
var frames := Frames.new()
var art := preload("res://Art.gd").new()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("HERD_DRAW_FAIL ",label)

func _initialize() -> void:
	call_deferred("run")

func connected(points: Dictionary) -> bool:
	if points.is_empty(): return false
	var stack: Array = [points.keys()[0]]
	points.erase(stack[0])
	while not stack.is_empty():
		var p: Vector2i=stack.pop_back()
		for x: int in range(-1,2):
			for y: int in range(-1,2):
				var other:=p+Vector2i(x,y)
				if points.erase(other): stack.append(other)
	return points.is_empty()

func sprites(kind: int) -> void:
	var base := art.livestock_animal(kind)
	var hashes: Dictionary = {}
	var size: Vector2i = base.canvas
	check(base.feet==Vector2(size.x*.5,size.y),"unchanged foot pivot")
	var model := frames.painter(kind)
	for pose: int in Pose.size():
		var label := "kind %d / pose %d" % [kind,pose]
		var tex := frames.texture(kind,pose)
		check(model.clipped==0,"unclipped "+label)
		var im := tex.get_image()
		var right := frames.texture(kind,pose,true)
		var back := right.get_image()
		check(im.get_size()==size and back.get_size()==size,"native canvas "+label)
		check(im.get_used_rect().end.y==size.y,"ground contact "+label)
		check(frames.texture(kind,pose)==tex and frames.texture(kind,pose,true)==right,"cache identity "+label)
		var fingerprint:=hash(im.get_data())
		check(not hashes.has(fingerprint),"different silhouettes or inks "+label)
		hashes[fingerprint]=true
		var opaque: Dictionary = {}
		var wrong_colors:=0
		var wrong_masks:=0
		for y: int in size.y:
			for x: int in size.x:
				var px:=im.get_pixel(x,y)
				var point:=Vector2i(x,y)
				var flip:=Vector2i(size.x-x-1,y)
				if px.a==1.: opaque[point]=true
				if px.a!=0. and px.a!=1. or back.get_pixelv(flip)!=px: wrong_colors+=1
				if frames.touches(kind,pose,false,point)!=(px.a==1.): wrong_masks+=1
				if frames.touches(kind,pose,true,flip)!=(px.a==1.): wrong_masks+=1
		check(wrong_colors==0,"mirrored intact pixels "+label)
		check(wrong_masks==0,"opaque hit, transparent miss "+label)
		check(connected(opaque),"no detached fragments "+label)
		check(not frames.touches(kind,pose,true,size) and not frames.touches(kind,pose,false,Vector2i(-1,2)),"outside canvas "+label)

func tempo(kind:int) -> void:
	var outside := {}
	var inside := {}
	var night := {}
	var next := 0
	for n: int in 1200:
		var sec := float(n)/60.
		var pose := Frames.resting(kind,0,sec,true,false)
		outside[pose]=true
		inside[Frames.resting(kind,0,sec,false,false)]=true
		night[Frames.resting(kind,0,sec,false,true)]=true
		if Frames.resting(kind,1,sec,true,false)!=pose: next+=1
	for action:int in [Pose.WATCH,Pose.BLINK,Pose.LEAN,Pose.LOWER,Pose.NIBBLE,Pose.GRAZE,Pose.CHEW,Pose.TILT,Pose.BREATHE]:
		check(outside.has(action),"day repertoire %d/%d" % [kind,action])
	check(not inside.has(Pose.GRAZE) and inside.has(Pose.BLINK),"no pasture meal indoors")
	check(night.size()==2 and night.has(Pose.NAP) and night.has(Pose.DEEP),"night rests")
	check(next>320,"neighbours keep their own rhythms")

func fixtures() -> void:
	var shelf:=Nest.new()
	var seen: Dictionary = {}
	for state: int in 5:
		var tex:=shelf.incubator(state==1) if state<2 else shelf.feeder(state>2,state==4)
		var key:=hash(tex.get_image().get_data())
		check(shelf.clipped==0 and not seen.has(key),"legible fixture "+str(state))
		seen[key]=true
	for k:int in [0,1,4,5,9]:
		var egg:=shelf.nest(k,false,.2)
		check(egg==shelf.nest(k,true,1.),"steady until last night")
		for t:float in [1.,.1,.2]:
			var im:=shelf.nest(k,true,t).get_image()
			var key:=hash(im.get_data())
			check(shelf.clipped==0 and not seen.has(key),"distinct shell and tilt "+str(k))
			check(im.get_size()==Vector2i(24,20) and im.get_used_rect().end.y==20,"nest grounded")
			seen[key]=true

func run() -> void:
	for k:int in 10:
		sprites(k)
		tempo(k)
	check(frames.texture(-1,0)==null and frames.texture(10,0)==null and frames.texture(0,-1)==null and frames.texture(5,Pose.size())==null,"unknown species or pose falls back")
	check(Frames.resting(1,0,NAN,true,false)==Pose.WATCH,"invalid time calm")
	check(frames._frames.size()==300 and frames._masks.size()==300,"bounded cache")
	fixtures()
	print("HERD_FRAMES checks=",checks," failures=",failures)
	quit(1 if failures else 0)
