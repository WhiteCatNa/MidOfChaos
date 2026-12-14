extends SceneTree
## Label hit testing across a whole day, plus real UI pointer and keyboard routes.
## Uses private settings and a new save slot. No native window focus changes.
var game: Node2D
var view := SubViewport.new()
var checks := 0
var failures := 0
var samples := 0
var symbols := 0
var data := OS.get_cache_dir().path_join("chart-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 8: printerr("CHART_FAIL ", why)
	return ok

func key(code: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		view.push_input(event, true)
		await process_frame

func click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	view.push_input(motion, true)
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.position = at
		mouse.global_position = at
		view.push_input(mouse, true)
		await process_frame

func verify_layout(chart: Control) -> int:
	chart._ensure_caches()
	var targets: Array = chart._targets
	var homes := {}
	for icon: Dictionary in chart._c_icon_draws:
		if icon.type=="house": homes[icon.kind]=true
	check(homes.size()==4,"all four private roofs are visible")
	for r: Rect2 in chart._c_hud_rects:
		if not r.has_area(): continue
		check(chart._closest_target(r.get_center())<0,"chart key is not a destination")
	var shipping := -1
	var visible_names := 0
	var board := false
	var chart_scale: float = chart.get_global_transform_with_canvas().x.length()
	check(chart_scale >= 0.999, "map labels maintain 12px at minimum window")
	for i: int in targets.size():
		var target: Dictionary = targets[i]
		var rect: Rect2 = target.pill_rect
		if target.key == "shipping" and target.label == "出货箱" and rect.has_area(): shipping = i
		if target.label == "告示板": board = true
		check(not homes.has(target.key),"private roofs have no public door")
		# Preserve the dot's entire four-pixel radius, including exact
		# left/top label boundaries at fractional window scales.
		for x: int in range(-4,5):
			for y: int in range(-4,5):
				if x*x+y*y>16: continue
				var dot: Vector2 = target.map_pos+Vector2(x,y)
				check(chart._closest_target(dot)==i,"%s obscured at %s, %s" % [target.key,dot,game.state.clock])
				symbols += 1
		if not rect.has_area(): continue
		visible_names += 1
		check(chart._map_rect.encloses(rect), "%s outside chart" % target.label)
		for j: int in i:
			var prior: Rect2 = targets[j].pill_rect
			if not prior.has_area(): continue
			check(not prior.intersects(rect), "%s overlaps %s at %s" % [target.label, targets[j].label, game.state.clock])
		for x: int in range(1, 8):
			for y: int in range(1, 4):
				var point := rect.position + rect.size * Vector2(x / 8.0, y / 4.0)
				check(chart._closest_target(point) == i, "label %s misdirects %s at %s" % [target.label, point, game.state.clock])
				samples += 1
	check(shipping >= 0 and board and visible_names >= 25, "shipping + board + village names")
	return shipping

func arrive(title: String) -> void:
	check(not game.ui.is_modal_open() and not game.route.is_empty(), "route started for " + title)
	for step: int in 600:
		if game.route.is_empty(): break
		game._physics_process(0.05)
	game._refresh()
	check(game.route.is_empty() and game.state.prompt.title == title, "arrive at " + title + " got " + str(game.state.prompt.title))

func journey() -> void:
	await key(KEY_M)
	if not check(game.ui.modal_kind() == "map", "M opens chart"): return
	var chart: Control = game.ui._map_view
	for size: Vector2i in [Vector2i(1280,720), Vector2i(1024,768), Vector2i(960,540)]:
		view.size = size
		await process_frame
		await process_frame
		verify_layout(chart)
	var index := verify_layout(chart)
	if index < 0: return
	for key_box: Rect2 in [chart._c_forecast_box, chart._c_leg_box, chart._s_compass_rect, chart._s_scale_bar_rect]:
		await click(chart.get_global_transform_with_canvas()*key_box.get_center())
		if not check(game.ui.modal_kind()=="map" and game.route.is_empty(),"clicking a forecast or legend cannot start walking"): return
	var box: Rect2 = chart._targets[index].pill_rect
	await click(chart.get_global_transform_with_canvas() * box.get_center())
	arrive("出货箱")
	check(game.state.player.distance_to(game.state.prompt.pos) > 10.0, "box and player separated")
	await key(KEY_M)
	if not check(game.ui.modal_kind() == "map", "M reopens chart"): return
	chart = game.ui._map_view
	chart._ensure_caches()
	for step: int in chart._targets.size():
		await key(KEY_TAB)
		var i: int = chart._hover_index
		if i >= 0 and chart._targets[i].key == "home": break
	await key(KEY_ENTER)
	arrive("外婆的小屋")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(data)
	view.size = Vector2i(1280, 720)
	view.disable_3d = true
	root.add_child(view)
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = data.path_join("life.txt")
	game.audio_settings_path_override = data.path_join("audio.cfg")
	game.gameplay_settings_path_override = data.path_join("game.cfg")
	game.photo_directory_override = data.path_join("photos")
	game.morning_autosave_override = 0
	view.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	await journey()
	for minute: int in [360, 490, 610, 675, 745, 750, 760, 865, 945, 975, 1070, 1140, 1250, 1330]:
		for step: int in 1000:
			if step % 10 == 0 and game.bridge.snapshot().minute >= minute: break
			game.bridge.tick(0.05)
		game._refresh()
		game.ui.show_map()
		await process_frame
		for size: Vector2i in [Vector2i(960, 540), Vector2i(974, 549), Vector2i(1280, 720)]:
			view.size = size
			await process_frame
			verify_layout(game.ui._map_view)
		game.ui.close_modal()
	game._shutdown_audio()
	view.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.35).timeout  # Let the two ambience buses release their playbacks.
	print("CHART_NAV samples=", samples, " symbols=", symbols, " checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
