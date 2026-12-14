extends "test_tide_notes.gd"
## Exercise the real painter without Main's input/focus refresh resetting
## the camera during a comparison. Player placement here is visual only.
## The separate day census uses untouched native positions.
const View := preload("res://WorldView.gd")
const People := preload("res://VillagePeople.gd")
var screen := SubViewport.new()
var cam := Camera2D.new()
var world := View.new()
var bridge := TideGameBridge.new()
var scene: Dictionary
var facades := {}
var output := OS.get_environment("MOC_CAPTURE_DIR")

func _take(center: Vector2, p: Vector2) -> Image:
	var s := scene.duplicate(false)
	s.player=p
	cam.position=center
	cam.force_update_scroll()
	world.update_state(s,0.)
	await process_frame
	RenderingServer.force_draw(false)
	var xf := screen.get_canvas_transform()
	check((xf*center).distance_to(Vector2(640,360))<.01,"fixed camera in occlusion sample")
	var match_feet := false
	for o: Dictionary in world._objects:
		if o.has("facade"): facades[o.facade]=[o.rect,o.feet.y-3.]
		if o.has("rim") and o.feet==world._snap_point(p): match_feet=true
	check(match_feet,"captured actor at the requested feet")
	return screen.get_texture().get_image()

func _crossing(label: String, foot: Vector2) -> void:
	var center := foot-Vector2(0,8)
	var front := await _take(center,foot+Vector2(0,.6))
	var behind := await _take(center,foot-Vector2(0,.6))
	if not output.is_empty():
		for img: Image in [front,behind]:
			var suffix := "-front" if img==front else "-behind"
			check(img.save_png(output.path_join(label+suffix+".png"))==OK,"occlusion PNG "+label)
	var strong := 0
	var severe := 0
	var worst := 0
	# The actor moves (including a small cast shadow at the feet).
	# Compare only the rest of this piece of scenery at a fixed time.
	for y: int in range(240,470):
		for x: int in range(506,772):
			if x>=610 and x<=670 and y>=329 and y<=398: continue
			if x>=620 and x<=710 and y>=382 and y<=423: continue
			var c := front.get_pixel(x,y)
			var d := behind.get_pixel(x,y)
			var diff := absi(c.r8-d.r8)+absi(c.g8-d.g8)+absi(c.b8-d.b8)
			worst=maxi(worst,diff)
			if diff>40: strong+=1
			if diff>100: severe+=1
	print("OCCLUSION ",label," strong=",strong," severe=",severe," max=",worst)
	check(strong<90 and severe<20,"no single-frame change to the surrounding "+label)

func _census() -> void:
	var samples := 0
	var total := 0
	var stops := {}
	var covered := {}
	var in_motion := 0
	var idle := {}
	for t: int in range(4650):
		bridge.tick(.05)
		if t%4!=0: continue
		var snap: Dictionary=bridge.snapshot()
		for n: Dictionary in snap.npcs:
			var p: Vector2=world._snap_point(n.pos)
			var activity: int=n.activity
			var walking := activity in [People.Activity.WALKING,People.Activity.CARRYING]
			total+=1
			if not walking:
				var key := str(n.id)+" "+str(p)
				stops[key]=true
				idle[n.id]=true
				samples+=1
			var box := Rect2(p-Vector2(6,14),Vector2(12,14))
			for name: String in facades:
				var building: Array=facades[name]
				if p.y>=building[1] or not box.intersects(building[0]): continue
				var over := box.intersection(building[0]).get_area()/box.get_area()
				if over<.35: continue
				if walking:
					in_motion+=1
				else:
					covered[str(n.name)+" "+name+" "+str(p)]=snappedf(over,.01)
	print("SIGHTLINES facades=",facades.size()," people=",idle.size()," places=",stops.size()," total=",total," at_rest=",samples," behind_in_transit=",in_motion," hidden_stops=",covered)
	check(facades.size()>=17 and stops.size()>=80 and idle.size()==17,"sample the village across shifts")
	check(covered.is_empty(),"no villagers lingering behind an opaque roof")

func run() -> void:
	if not output.is_empty(): DirAccess.make_dir_recursive_absolute(output)
	root.unfocusable=true
	root.position=Vector2i(-4096,-4096)
	screen.size=Vector2i(1280,720)
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	screen.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(screen)
	screen.add_child(world)
	screen.add_child(cam)
	cam.zoom=Vector2(4,4)
	cam.make_current()
	world.setup(null)
	world._framing=true
	bridge.new_game(20261106)
	scene=bridge.snapshot()
	await _take(Vector2(160,245),Vector2(60,248))
	await _take(Vector2(445,250),Vector2(466,259))
	var sites := {"jar":Vector2(190,241),"hedge":Vector2(169,235),"lamp":Vector2(91,239),
		"shop":Vector2(200,237),"coop":Vector2(112,283),"joja":Vector2(479,279),
		"tree":Vector2(451,214),"chest":Vector2(94,250),"barn":Vector2(140,307),
		"porch":Vector2(450,333),"book":Vector2(397,336),"rack":Vector2(158,237),
		"mail":Vector2(305,287),"stove":Vector2(228,297),"well":Vector2(361,266),
		"maple":Vector2(240,263),"pine":Vector2(515,337),"garden":Vector2(531,223)}
	for name: String in sites: await _crossing(name,sites[name])
	_census()
	screen.queue_free()
	await process_frame
	await create_timer(.35).timeout
	print("SIGHTLINES_DONE checks=",checks," failures=",failures)
	quit(1 if failures else 0)
