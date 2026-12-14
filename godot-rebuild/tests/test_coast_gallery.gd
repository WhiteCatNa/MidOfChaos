extends "test_tide_notes.gd"
## Recorded with gameplay cameras and the default HUD. Only public bridge
## movement / ticks and viewport actions move the player, time and weather.
var gallery := OS.get_environment("MOC_CAPTURE_DIR")
var route_filter := OS.get_environment("MOC_ART_ROUTE")
var frames: Array[Dictionary] = []
var preview: Viewport
var size_arg := OS.get_environment("MOC_GALLERY_VIEWPORT")

func _start_preview() -> void:
	if size_arg.is_empty():
		preview = root
		await _start()
		return
	# Render a second viewport for art iteration. This path does not claim
	# window focus or input coverage. Native input tests run independently.
	root.unfocusable = true
	root.position = Vector2i(-4096, -4096)
	var parts := size_arg.split("x")
	var target := SubViewport.new()
	target.size = Vector2i(int(parts[0]),int(parts[1]))
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	target.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	preview = target
	root.add_child(target)
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = slot
	if "photo_directory_override" in game: game.photo_directory_override = data.path_join("photos")
	game.audio_settings_path_override = data.path_join("audio.cfg")
	game.gameplay_settings_path_override = data.path_join("play.cfg")
	game.morning_autosave_override = 0
	target.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	print("ART_VIEWPORT ",target.size," OS Focus ",DisplayServer.window_is_focused())

func _scene_action(code: int, show_result:=false) -> void:
	if preview == root:
		await _key(code)
		return
	match code:
		KEY_T: game._command("tide_notes",{})
		KEY_TAB: game.ui.open_bag()
		KEY_M: game.ui.show_map()
		KEY_ESCAPE: game.ui.close_modal()
		KEY_E:
			if show_result: game._apply_result(game._interact_with_audio())
			else:
				game.bridge.interact()
				game._refresh()
	await process_frame
	await process_frame


func _foam_y(img: Image, s: Dictionary) -> float:
	# Probe clear columns east of the pier, between the HUD and the first
	# person. Read pixels from the renderer, not the shader or input texture.
	var hits: Array[float] = []
	var xf := preview.get_canvas_transform()
	var inverse := xf.affine_inverse()
	for i: int in range(113,139):
		var center := xf * Vector2(i,s.waterline_samples[i])
		var r := roundi(xf.y.length()*3.0)
		var best := 0.0
		var y_best := 0
		for y: int in range(maxi(0,int(center.y)-r),mini(img.get_height(),int(center.y)+r)):
			var c := img.get_pixel(clampi(int(center.x),0,img.get_width()-1),y)
			var score := minf(c.r,minf(c.b,c.g)) - .016*absf(y-center.y)
			if score > best:
				best = score
				y_best = y
		if best > .79:
			hits.append((inverse*Vector2(center.x,y_best)).y)
	hits.sort()
	print("FOAM_PROBE ",s.clock," white-crests=",hits.size())
	check(hits.size() >= 16,"rendered foam follows the coast")
	return hits[hits.size()/2] if hits.size() else -999.0

func _coast_capture(name: String, settle := 0.85) -> void:
	await create_timer(settle).timeout
	if preview == root and (not DisplayServer.window_is_focused() or not game._window_focused):
		if not await _focus(): return
	if preview == root:
		await RenderingServer.frame_post_draw
	else:
		# macOS can suspend automatic presentation of fully occluded
		# windows. Only the isolated SubViewport is needed for this pass.
		RenderingServer.force_draw(false)
		await process_frame
		RenderingServer.force_draw(false)
	var s := _s()
	check(game.ui.modal_kind() != "quit","uninterrupted gameplay " + name)
	var img: Image = preview.get_texture().get_image()
	var f := gallery.path_join(name + ".png")
	check(is_instance_valid(img) and not img.is_empty() and img.save_png(f) == OK, "frame " + name)
	var record := {"id": name, "scene": s.scene_key, "seed": s.seed, "clock": s.clock, "minute": s.minute, "weather": s.weather, "player": str(s.player), "camera": str(game.camera.position), "zoom": str(game.camera.zoom), "tide": s.tide_phase, "height": s.tide_height, "source": "window" if preview == root else "viewport", "focus": DisplayServer.window_is_focused(), "sha256": FileAccess.get_sha256(f)}
	if name in ["low","flood"]:
		record["waterline"] = s.waterline_samples
		record["crest_y"] = _foam_y(img,s)
	if OS.get_environment("MOC_POSTCARDS") == "1" and not game.ui.is_modal_open():
		# Offscreen captures may receive a real focus-out notification
		# between frames. That cancels the shutter. Retry only that offscreen
		# composition, with the actual game flag and camera rechecked.
		for attempt: int in range(3):
			game._set_viewfinder(true)
			game.ui.set_viewfinder(true, false)
			await process_frame
			await process_frame
			if preview == root or game._framing: break
			print("GALLERY_CANCELLED ",name," window focus change, retaking")
		if preview == root:
			await RenderingServer.frame_post_draw
		else:
			RenderingServer.force_draw(false)
		var plate: Image = preview.get_texture().get_image()
		var path := gallery.path_join(name+"-clean.png")
		check(game._framing and not game.ui._root.visible and not game.ui._photo_guide.visible and plate.save_png(path) == OK, "clean photo " + name)
		check(s.player == _s().player and s.minute == _s().minute and record.camera == str(game.camera.position), "matching camera " + name)
		record["photo_sha256"] = FileAccess.get_sha256(path)
		game._set_viewfinder(false)
		await process_frame
	frames.append(record)
	print("SCENE ", name, " ",s.clock," ",s.weather," ", s.scene_key," ", s.player," ", game.camera.position," ", s.tide_phase)
func _visit(pos: Vector2) -> void:
	var path: Array = game.bridge.path_to(pos)
	for point: Vector2 in path:
		for i: int in range(340):
			var used: float = game.bridge.move_towards(point,0.025)
			game.bridge.tick(0.025)
			if used < 0.024999: break
	game.bridge.move(Vector2.ZERO,0.025)
	game._refresh()
	check(_s().player.distance_to(pos) < 16.0,"walk to "+str(pos)+" actual "+str(_s().player))
func _pass(minute: float) -> void:
	var s := _s()
	var start_day: int = s.day
	for i: int in range(730):
		if s.minute >= minute or s.day != start_day: break
		for step: int in range(10): game.bridge.tick(0.05)
		s = _s()
	game._refresh()
	check(s.minute >= minute and s.day == start_day, "time " + str(minute))
func _begin(seed_number := 20261106) -> void:
	game.bridge.new_game(seed_number)
	game._refresh()
	await process_frame
	await process_frame

func _enter(key: String) -> void:
	for place: Dictionary in _s().places:
		if place.key != key: continue
		_visit(place.pos)
		break
	await _scene_action(KEY_E)
	check(_s().scene_key == key,"inside " + key)

func _leave_home() -> void:
	_visit(Vector2(80,88))
	await _scene_action(KEY_E)
	check(_s().scene_key == "overworld","outside")

func _outside_seasons() -> void:
	await _begin()
	for season: int in range(4):
		if season > 0:
			for d: int in range(28):
				check(game.bridge.sleep(0).get("ok",false),"another day at home")
			game._refresh()
			await _leave_home()
		_pass(600)
		_visit(Vector2(60,248))
		check(_s().season == season and game.world_view._season == season,"season follows the clock")
		await _coast_capture(["spring","summer","autumn","winter"][season],1.45)
		await _enter("home")
		_visit(Vector2(36,40))
		if season == 3:
			var loop := 0
			while not str(_s().weather).contains("雨") and loop < 21:
				check(game.bridge.sleep(0).get("ok",false),"winter weather")
				loop += 1
			if int(_s().season) == 3 and str(_s().weather).contains("雨"):
				game._refresh()
				await _leave_home()
				_pass(945)
				await _coast_capture("snow",1.65)

func _trades() -> void:
	for key: String in ["smith","joja","saloon"]:
		await _begin()
		await _enter(key)
		check(_s().get("counter_staff",-1)==-1,"no early shift "+key)
		_pass(713)
		var expected := int({"smith":22,"joja":19,"saloon":23}[key])
		check(_s().get("counter_staff",-1)==expected,"real working shift "+key)
		# Keep physics, drawing and the real input target in sync in a
		# subviewport, even when native focus is on a different application.
		for tick: int in range(8):
			game.world_view.advance_time(.08)
			await process_frame
			RenderingServer.force_draw(false)
		await _coast_capture("work-"+key)
		var faces := 0
		for row: Dictionary in game.world_view._objects:
			if int(row.get("counter_staff",-1))!=expected: continue
			var face: Vector2=row.feet-Vector2(0,10)
			var expected_service: Dictionary=game.bridge.query_at(Vector2(80,48))
			var target: Dictionary=game._query_click_target(face)
			check(game.world_view.counter_staff_at(face),"visible face "+key)
			check(not target.is_empty() and int(target.get("kind",-1))==expected_service.kind and target.pos==Vector2(80,48),"click reaches native service "+key)
			faces+=1
		check(faces==1,"one on-duty worker "+key)
	await _begin()
	_pass(443)
	await _enter("shop")
	check(not _s().get("tackle_open",false),"closed before opening")
	_visit(Vector2(80,48))
	await _scene_action(KEY_E)
	check(_s().get("tackle_open",false),"player opens the shop")
	_visit(Vector2(79,69))
	await _coast_capture("work-shop")

func _market_day() -> void:
	await _begin()
	_pass(424)
	_visit(Vector2(196,253))
	check(not _s().tackle_open and not _s().tackle_receiving,"curtains before opening")
	await _coast_capture("curtains",1.2)
	await _enter("shop")
	_visit(Vector2(80,48))
	await _scene_action(KEY_E)
	check(_s().tackle_open and _s().tackle_receiving,"within customer hours")
	await _leave_home()
	_visit(Vector2(196,253))
	await _coast_capture("fish-trade")
	_pass(665)
	check(_s().tackle_open and not _s().tackle_receiving,"last customer, daily flag remains")
	await _coast_capture("fish-packed")
	_visit(Vector2(286,298))
	_pass(731)
	await _coast_capture("lunch")
	_visit(Vector2(418,344))
	_pass(947)
	await _coast_capture("courts")
	_visit(Vector2(543,263))
	_pass(1032)
	await _coast_capture("foundry-lane")

func _summer_painter() -> void:
	await _begin()
	await _enter("home")
	_visit(Vector2(36,40))
	for day: int in 28: check(game.bridge.sleep(0).get("ok",false),"next morning")
	game._refresh()
	await _leave_home()
	_visit(Vector2(377,267))
	_pass(581)
	var seen:=false
	for resident: Dictionary in _s().npcs:
		if resident.id==9: seen=true
	check(_s().season==1 and seen,"summer painter visits")
	await _coast_capture("easel",1.1)
	_pass(1057)
	await _coast_capture("easel-late")
	_pass(1110)
	await _coast_capture("easel-night")
	await _enter("home")
	_visit(Vector2(36,40))
	for day: int in 42: check(game.bridge.sleep(0).get("ok",false),"towards lantern day")
	game._refresh()
	await _leave_home()
	_visit(Vector2(179,212))
	_pass(1152)
	check(_s().get("festival_open",false),"lantern stalls")
	await _coast_capture("lights",1.25)

func _family() -> void:
	await _begin()
	await _enter("home")
	_visit(Vector2(56,68))
	check(not _s().pet_today and _s().prompt.title=="猫","close enough to pet")
	await _scene_action(KEY_E,true)
	check(_s().pet_today,"real cat interaction")
	await _coast_capture("pat",.47)
	_visit(Vector2(107,49))
	check(_s().prompt.title=="电视机","screen in reach")
	await _scene_action(KEY_E,true)
	await _coast_capture("forecast")
	_visit(Vector2(116,50))
	check(_s().prompt.title=="灶台","supper in reach")
	await _scene_action(KEY_E,true)
	check(game.ui.modal_kind()=="cook","kitchen")
	await _coast_capture("kitchen")
	await _scene_action(KEY_ESCAPE)

func run() -> void:
	create_timer(150).timeout.connect(func() -> void: printerr("COAST_TIMEOUT"); quit(3))
	check(gui,"requires GPU")
	DirAccess.make_dir_recursive_absolute(data)
	DirAccess.make_dir_recursive_absolute(gallery)
	await _start_preview()
	if route_filter in ["", "west", "quick"]:
		await _coast_capture("morning",4.3)
		_pass(600)
		await _coast_capture("west")
		await _scene_action(KEY_T)
		await _coast_capture("letter")
		await _scene_action(KEY_ESCAPE)
		await _scene_action(KEY_TAB)
		await _coast_capture("bag")
		await _scene_action(KEY_ESCAPE)
		await _scene_action(KEY_M)
		await _coast_capture("map")
		await _scene_action(KEY_ESCAPE)
		_visit(Vector2(104,164))
		_pass(698)
		await _coast_capture("low")
		_pass(850)
		await _coast_capture("flood")
		var a: Dictionary = frames[-2]
		var b: Dictionary = frames[-1]
		var delta := 0.0
		check(a.waterline.size() == 641 and b.waterline.size() == 641, "641 shoreline samples")
		for index: int in range(mini(a.waterline.size(),b.waterline.size())):
			delta = maxf(delta, float(b.waterline[index]) - float(a.waterline[index]))
		check(a.player == b.player and a.camera == b.camera and delta > 5 and b.tide == "正在涨潮", "measured rising tide same camera")
		var measured := float(b.crest_y)-float(a.crest_y)
		print("TIDE_DISPLACEMENT ",delta," CREST_DISPLACEMENT ",measured)
		check(absf(measured-delta) < 1.6,"visible foam and simulated tide agree")
		_visit(Vector2(60,248))
		_pass(1056)
		await _coast_capture("gold")
		_pass(1220)
		await _coast_capture("night")
	if route_filter in ["", "sea"]:
		await _begin()
		_visit(Vector2(104,92))
		_pass(394)
		await _coast_capture("pier-am",2.35)
		_pass(522)
		await _coast_capture("pier")
		_pass(1056)
		await _coast_capture("pier-pm")
		_pass(1200)
		await _coast_capture("pier-night")
	if route_filter in ["", "east"]:
		await _begin()
		_pass(585)
		_visit(Vector2(93,276))
		await _coast_capture("farm")
		_visit(Vector2(304,252))
		await _coast_capture("center")
		_visit(Vector2(434,228))
		await _coast_capture("smith")
		_visit(Vector2(550,276))
		await _coast_capture("east")
		_visit(Vector2(492,144))
		await _coast_capture("shell")
	if route_filter in ["", "rooms", "quick"]:
		await _begin()
		_visit(Vector2(60,235))
		await _scene_action(KEY_E)
		check(_s().scene_key == "home", "home")
		await _coast_capture("home",1.25)
		if route_filter != "quick":
			for key: String in ["shop","saloon","museum","mine"]:
				await _begin()
				await _enter(key)
				await _coast_capture(key,1.15)
				if game.ui.is_modal_open(): await _scene_action(KEY_ESCAPE)
	if route_filter in ["", "market","life"]:
		await _market_day()
	if route_filter in ["", "painter","life"]:
		await _summer_painter()
	if route_filter in ["", "family","life"]:
		await _family()
	if route_filter in ["", "guests"]:
		await _begin(4)
		await _enter("shop")
		_visit(Vector2(80,48))
		await _scene_action(KEY_E)
		_visit(Vector2(79,34))
		_pass(591)
		check(_s().tackle_receiving and _s().npcs.size()>=3,"visitors at the displays")
		await _coast_capture("browsing",.65)
		_pass(619)
		await _coast_capture("guests",.65)
		_pass(645)
		await _coast_capture("leaving",.65)
		_pass(664)
		check(not _s().tackle_receiving and _s().npcs.is_empty(),"last customer gone")
		await _coast_capture("closed",.65)
	if route_filter in ["", "trades"]:
		await _trades()
	if route_filter in ["", "year"]:
		await _outside_seasons()
	if route_filter in ["", "more"]:
		for key: String in ["smith","hall","coop","barn","joja"]:
			await _begin()
			_pass(665)
			await _enter(key)
			await _coast_capture("inside-"+key)
	if route_filter in ["", "house"]:
		await _begin()
		await _enter("home")
		_pass(610)
		await _coast_capture("home-day",1.45)
		_pass(1057)
		await _coast_capture("home-sunset")
		_pass(1230)
		await _coast_capture("home-night")
	if route_filter in ["", "weather"]:
		await _begin(3)
		_pass(610)
		await _coast_capture("rain",4.3)
		_pass(1220)
		await _coast_capture("rain-night")
	var log := FileAccess.open(gallery.path_join("scene-checks.json"), FileAccess.WRITE)
	if log != null:
		log.store_string(JSON.stringify(frames,"\t"))
		log.close()
	await _dispose()
	await create_timer(0.6).timeout
	print("COAST_DONE frames=",frames.size()," checks=",checks, " failures=",failures)
	quit(1 if failures > 0 else 0)
