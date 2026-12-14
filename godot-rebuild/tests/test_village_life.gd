extends "test_coast_gallery.gd"
## Run the bridge at 40 Hz for a day without manipulating positions. For a
## GPU pass choose MOC_GALLERY_VIEWPORT and optionally MOC_WALK_FRAMES.
const Villagers := preload("res://VillagePeople.gd")
const EPS := .0001

func _simulate() -> void:
	var bridge := TideGameBridge.new()
	bridge.new_game(20261106)
	var old := {}
	var visits := {}
	var walking := 0
	var jump := 0
	var bad := 0
	var most := 0.
	var near := 0
	var early := 0
	var max_gap := 0
	var gap := 0
	var seen_jobs := {}
	var posts := {0:[580,102,220],1:[630,279,286],2:[710,156,136],
		3:[530,144,214],4:[540,182,246],5:[497,288,276],7:[630,336,235],
		15:[481,91,274],17:[550,336,248],14:[600,534,280],16:[575,160,214]}
	for i: int in range(9000):
		if i>0: bridge.tick(.025)
		var s: Dictionary = bridge.snapshot()
		var visible_move := false
		for n: Dictionary in s.npcs:
			var p: Vector2 = n.pos
			var id: int = n.id
			var from: Vector2 = old.get(id,p)
			var dist := p.distance_to(from)
			most=maxf(most,dist)
			if dist>.426: jump+=1
			if not bridge.can_walk(p) or (dist>EPS and not bridge.can_walk(from.lerp(p,.5))):
				if bad<4: print("VILLAGE_BLOCKED ",s.clock," ",n.name," ",from," ",p)
				bad+=1
			if dist>EPS:
				walking+=1
				visits[id]=float(visits.get(id,0.))+dist
				if p.x<320. and p.y>148.:
					visible_move=true
					if i<160: early+=1
				if i%20==0:
					var hit: Dictionary = bridge.query_at(p)
					if hit.get("title")==n.name: near+=1
			if posts.has(id):
				var a: Array=posts[id]
				if absf(float(s.minute)-a[0])<32. and p.distance_to(Vector2(a[1],a[2]))<2.:
					seen_jobs[id]=true
			old[id]=p
		gap=0 if visible_move else gap+1
		max_gap=maxi(gap,max_gap)
		if s.minute>=1220.: break
	check(jump==0 and most>0.2,"walking speed bound across shifts and tide")
	check(bad==0,"no village step through buildings, water or between blocked corners")
	check(walking>10000 and early>80 and visits.size()==17,"the full cast walks and the first screen is alive")
	check(seen_jobs.size()==posts.size(),"arrivals at the dock, dike, market, mine and flats")
	check(near>300,"moving actors use live interaction coordinates")
	print("VILLAGE_DAY walkers=",visits.size()," steps=",walking," jump=",jump," largest=",most," invalid=",bad,
		" queried=",near," first=",early," idle_gap_s=",max_gap*.025," posts=",seen_jobs," travel=",visits)

func _poses() -> void:
	var art=load("res://Art.gd").new()
	var distinct := {}
	var neighbours := {}
	for id: int in Villagers.WARDROBE:
		for face: int in [0,1,2]:
			var views := {}
			for pose: int in range(17):
				var tex: Texture2D = art.villager(id,face,pose)
				var im := tex.get_image()
				var bounds := im.get_used_rect()
				check(im.get_size()==Vector2i(24,28) and bounds.end.y==28,"villager fixed soles %d %d %d" % [id,face,pose])
				check(bounds.position.x>0 and bounds.end.x<24,"arm and head clearance")
				check(art.villager(id,face,pose)==tex,"stable frame cache")
				var digest := hash(im.get_data())
				views[digest]=true
				if face==2 and pose==0:
					distinct[digest]=true
					if id not in [19,22,23]: neighbours[digest]=true
			for gesture: int in Villagers.Gesture.values():
				var pixels: Image=art.villager(id,face,0,gesture).get_image()
				var rect := pixels.get_used_rect()
				check(rect.end.y==28 and rect.position.x>0 and rect.end.x<24,"gesture stays planted with a clear silhouette %d %d %d" % [id,face,gesture])
			check(views.size()>=13,"distinct foot and arm contact poses %d %d" % [id,face])
	check(neighbours.size()==18,"seventeen year-round neighbours and a summer painter")
	check(distinct.size()==21,"all neighbours and counter staff have distinct silhouettes")

func _watch() -> void:
	await _start_preview()
	var count := clampi(int(OS.get_environment("MOC_WALK_FRAMES")),125,660)
	var record := OS.get_environment("MOC_WALK_FRAMES")!=""
	var w=game.world_view
	game.set_process(false)
	game.set_physics_process(false)
	var fixed := {}
	var market_frames := 0
	var market_swaps := 0
	var last_market: Texture2D
	var starts: Variant
	var changes := {}
	var violations := 0
	var step_set := {}
	var gestures := {}
	var stamps := PackedFloat64Array()
	var pre := Time.get_ticks_usec()
	var first := game.camera.position as Vector2
	var steps := 0
	var after_shift := OS.get_environment("MOC_SHIFT")!=""
	if after_shift: _pass(float(OS.get_environment("MOC_SHIFT")))
	var previous := {}
	var largest := 0.
	for index: int in range(count):
		var t := Time.get_ticks_usec()
		game.bridge.tick(1./30.)
		game._refresh(false,true)
		w.advance_time(1./30.)
		game.ui._root.visible=false
		# The game clock runs. We suppress only UI for the moving postcard.
		await process_frame
		RenderingServer.force_draw(false)
		stamps.append(float(Time.get_ticks_usec()-t)*.001)
		var now := {}
		# Include neighbours beyond the culling margin on every frame.
		# Comparing the last drawn frame with a re-entry after several
		# seconds would mistake their entire offscreen journey for a jump.
		for id: int in w._npc_motion:
			var m: Dictionary=w._npc_motion[id]
			var p: Vector2=w._snap_point(w._village_foot(m))
			if previous.has(id):
				var dist := (previous[id] as Vector2).distance_to(p)
				largest=maxf(largest,dist)
				if dist>1.2:
					print("WALK_DISCONTINUITY frame=",index," villager=",id," ",previous[id]," -> ",p)
					violations+=1
			previous[id]=p
		for row: Dictionary in w._objects:
			if row.has("villager"):
				var id: int=row.villager
				if not previous.has(id) or row.feet!=previous[id]: violations+=1
				gestures[row.gesture]=true
				if row.step>0:
					steps+=1
					step_set[row.step]=true
				if row.lift_y!=0.: violations+=1
				continue
			if row.has("rim"): continue
			var key: int = row.texture.get_instance_id()
			# The stall opens at 06:30. Match its picture to the clock every
			# frame, but keep measuring the very same canopy and foot rectangle.
			if row.get("yard","") == "market":
				var minute := float(w._state.minute)
				var open := minute >= 390. and minute < 1040.
				var expected: Texture2D = w._yard_art.picture("market",w._season,false,open)
				if row.texture != expected: violations += 1
				if last_market != null and last_market != row.texture:
					market_swaps += 1
					var canopy := Rect2i(0,0,40,15)
					check(last_market.get_image().get_region(canopy).get_data()==expected.get_image().get_region(canopy).get_data(),"stall canopy stays in place when the counter opens")
				last_market = row.texture
				market_frames += 1
				key = w._yard_art.picture("market",w._season,false,false).get_instance_id()
			if not now.has(key): now[key]=[]
			now[key].append(row.rect)
		if index==0:
			fixed=now
			starts=w._village_harbor_selected_anchor
		else:
			for k: int in fixed:
				var list: Array=now.get(k,[])
				for rect: Rect2 in fixed[k]:
					if not list.has(rect):
						changes[str(rect)]=int(changes.get(str(rect),0))+1
			if starts!=w._village_harbor_selected_anchor: violations+=1
		if record or index in [1,30,60,90,120]:
			var shot := preview.get_texture().get_image()
			check(shot.save_png(gallery.path_join("%04d.png"%index))==OK,"rendered walk frame")
	print("VILLAGE_WATCH still_assets=",fixed.size()," unexpected_changes=",changes," max_drawn_step=",largest," walking=",steps," poses=",step_set," gestures=",gestures)
	print("VILLAGE_MARKET frames=",market_frames," counter_changes=",market_swaps)
	check(market_frames==count and market_swaps<=1,"one stable stall with no repeated opening or closing")
	check(changes.is_empty(),"static art keeps the same destination rectangles")
	check(first==game.camera.position and violations==0,"no bounce, no camera drift and fixed cargo")
	check(steps>60 and step_set.size()==16,"all stride phases appear")
	stamps.sort()
	print("VILLAGE_TIMES ms_median=",stamps[count/2]," p95=",stamps[int(count*.95)]," total=",(Time.get_ticks_usec()-pre)*.000001)
	await _dispose()
	await create_timer(.6).timeout

func run() -> void:
	DirAccess.make_dir_recursive_absolute(data)
	if gui:
		DirAccess.make_dir_recursive_absolute(gallery)
		await _watch()
	else:
		_simulate()
		_poses()
	print("VILLAGE_LIFE checks=",checks," failures=",failures)
	quit(1 if failures else 0)
