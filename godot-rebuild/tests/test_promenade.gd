extends "test_coast_gallery.gd"
## Follow a walking player with the normal camera. Inspect the world anchors
## of all the grass groups, then compare matching native pixels after scroll.
## MOC_PROMENADE=1 writes the uninterrupted viewport recording at 30 fps.
const DT := 1./30.
var index := 0
var record := OS.get_environment("MOC_PROMENADE")=="1"
var plants := {}
var identities := {}
var prior: Image
var prior_origin := Vector2.ZERO
var first_beds := 0
var first_meadow := 0
var cover_changes := 0
var missing := 0
var moved := 0
var registered := 0
var sampled := 0
var volatile_pixels := 0
var phases := {}
var gestures := {}
var steps := 0
var fractional := 0
var closest := INF
var activity := {}
var carry := {}
var look_count := 0
var start_clock := 0.
var last_cargo: Variant
var cargo_changes := 0
var camera_moves := 0
var endpoints := 0
var leader := 0
var prior_dir := -1
var direction_changes := 0

func _anchors(w: Node2D) -> void:
	# The garden may deliberately change when a real crop or tree changes.
	# Nothing is planted, cut, harvested or built on this walk.
	if index==0:
		first_beds=hash(w._cached_visible_flowerbeds)
		first_meadow=hash(w._cached_visible_meadow)
		for a: Dictionary in w._cached_visible_plants:
			var tex: Texture2D=w._art.flower_bush() if a.get("prop",false) else w._art.plant(int(a.id))
			plants[w._snap_point(a.pos)]=tex
		for p: Vector2 in w._cached_visible_yards:
			plants[w._snap_point(p)]=w._art.plant(0)
		print("GARDEN groups=",plants.size()," meadow=",w._cached_visible_meadow.size()," beds=",w._cached_visible_flowerbeds.size()," start=",game.state.player)
	if first_beds!=hash(w._cached_visible_flowerbeds) or first_meadow!=hash(w._cached_visible_meadow):
		cover_changes+=1
	var in_view := {}
	for o: Dictionary in w._objects:
		if o.has("villager"):
			gestures[o.gesture]=true
			continue
		if o.has("rim"):
			if o.feet!=w._snap_point(game.state.player): moved+=1
			continue
		var foot: Vector2=o.feet
		if plants.get(foot)==o.texture:
			if identities.has(foot) and o.rect!=identities[foot]: moved+=1
			identities[foot]=o.rect
			in_view[foot]=true
	if w._frame_vis_rect_tight.has_point(Vector2(124,237)):
		if last_cargo!=null and last_cargo!=w._village_harbor_selected_anchor: cargo_changes+=1
		last_cargo=w._village_harbor_selected_anchor
	for point: Vector2 in plants:
		if not w._frame_vis_rect_tight.grow(-6.).has_point(point): continue
		closest=minf(closest,point.distance_to(game.state.player))
		registered+=1
		if not in_view.has(point):
			if missing<3: print("MISSING_PLANT ",index," ",point)
			missing+=1
	for n: Dictionary in game.state.npcs:
		if n.has("activity"):
			activity[n.activity]=true
			if n.activity==7: carry[n.id]=true
	for key: int in w._npc_motion:
		if w._npc_motion[key].glance: look_count+=1
	var gait: int=w._keeper_step()
	phases[gait]=true
	if gait>0: steps+=1
	var bearing := int(roundf(float(game.state.facing)/(PI*.5)))%4
	if prior_dir!=-1 and prior_dir!=bearing: direction_changes+=1
	prior_dir=bearing

func _measure(image: Image) -> void:
	var tf := preview.get_canvas_transform()
	var origin := tf.origin.round()
	if tf.origin.distance_to(origin)>.002: fractional+=1
	var delta := origin-prior_origin
	if prior and delta.length_squared()>.01:
		camera_moves+=1
		# Compare a small patch within the actual tuft. Skip occlusion by
		# moving people and the shadows they cast. Threshold ignores light.
		for pt: Vector2 in plants:
			var mid := (tf*pt-Vector2(0,10)).round()
			if mid.x<28. or mid.x>image.get_width()-28 or mid.y<28. or mid.y>image.get_height()-28: continue
			if not Rect2(Vector2(12,12),Vector2(prior.get_size())-Vector2(24,24)).has_point(mid-delta): continue
			if pt.distance_to(game.state.player)<25.: continue
			var hidden := false
			for n: Dictionary in game.state.npcs:
				if (n.pos as Vector2).distance_to(pt)<25.:
					hidden=true
					break
			if hidden: continue
			var prev := Vector2i(mid-delta)
			for dy: int in range(-7,8,2):
				for dx: int in range(-8,9,2):
					var a := image.get_pixel(int(mid.x)+dx,int(mid.y)+dy)
					var b := prior.get_pixel(prev.x+dx,prev.y+dy)
					sampled+=1
					if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.34: volatile_pixels+=1
	prior=image
	prior_origin=origin

func _take(dir: Vector2, seconds:=DT) -> void:
	var w: Node2D=game.world_view
	game.bridge.move(dir,seconds)
	game.bridge.tick(seconds)
	game._refresh(false,true)
	w.advance_time(seconds)
	# SubViewport has no OS focus. Exercise the same lead algorithm that
	# the native game invokes while moving, without sending global keys.
	game._window_focused=true
	game._advance_camera_choreography(seconds)
	game.ui._root.visible=false
	if game._cam_lookahead.length()>.01: leader+=1
	await process_frame
	RenderingServer.force_draw(false)
	_anchors(w)
	if record or index%2==0:
		var img := preview.get_texture().get_image()
		if record or index%75==0:
			check(img.save_png(gallery.path_join("%04d.png"%index))==OK,"promenade capture")
		_measure(img)
	index+=1

func _visit(goal: Vector2) -> void:
	var way: Array=game.bridge.path_to(goal)
	if not check(not way.is_empty(),"walkable route to %s"%goal): return
	for dest: Vector2 in way:
		var stuck := 0
		for _s: int in range(200):
			var p: Vector2=game.state.player
			var diff := dest-p
			if diff.length()<.52: break
			await _take(diff,minf(DT,diff.length()/48.))
			if p.distance_squared_to(game.state.player)<.00001:
				stuck+=1
				if stuck>2:
					check(false,"route stopped short of "+str(dest))
					return
	if check(goal.distance_to(game.state.player)<1.2,"arrive at "+str(goal)): endpoints+=1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(data)
	DirAccess.make_dir_recursive_absolute(gallery)
	await _start_preview()
	game.set_process(false)
	game.set_physics_process(false)
	start_clock=game.state.minute
	await _take(Vector2.ZERO)
	for goal: Vector2 in [Vector2(101,248),Vector2(137,241),Vector2(163,248),Vector2(209,247),Vector2(218,273),Vector2(247,304),Vector2(289,295),Vector2(327,260),Vector2(266,230),Vector2(218,247),Vector2(132,252),Vector2(61,246)]:
		await _visit(goal)
		if goal in [Vector2(137,241),Vector2(209,247),Vector2(327,260)]:
			for _h: int in range(30): await _take(Vector2.ZERO)
	for _i: int in range(18): await _take(Vector2.ZERO)
	print("PROMENADE frames=",index," plants=",identities.size()," anchors=",registered," closest=",closest," altered=",moved," missing=",missing," cover=",cover_changes," cargo=",cargo_changes)
	print("PROMENADE pixels=",sampled," changed=",volatile_pixels," ratio=",float(volatile_pixels)/maxi(1,sampled)," camera_moves=",camera_moves," fractional=",fractional," lead=",leader)
	print("PROMENADE steps=",steps," poses=",phases.size()," turns=",direction_changes," glances=",look_count," gesture=",gestures," jobs=",activity," carry=",carry)
	check(endpoints==12 and steps>280 and phases.size()==17,"walk and stop by travelled distance")
	check(leader>100 and camera_moves>=70 and direction_changes>5,"turning with a scrolling camera")
	check(game.world_view._keeper_step()==0,"keeper returns to both feet")
	check(registered>80 and missing==0 and moved==0 and cover_changes==0 and cargo_changes==0,"static vegetation and cargo stay anchored")
	check(look_count>20 and gestures.size()>=10 and activity.has(6),"villagers turn, work and acknowledge the player")
	check(sampled>1000 and float(volatile_pixels)/sampled<.02,"matched grass detail after scroll")
	await _dispose()
	await create_timer(.5).timeout
	print("PROMENADE_DONE checks=",checks," failures=",failures)
	quit(1 if failures else 0)
