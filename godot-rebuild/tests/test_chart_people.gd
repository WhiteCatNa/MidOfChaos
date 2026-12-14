extends "coast_journey.gd"
## Select a resident through real M/Tab/Enter or mouse input, give the
## player time to reach for E, then talk. No location or schedule overrides.
var reached := 0
var moved := 0
var clicked := 0
var keyed := 0

func start_at(minute: int) -> void:
	game.ui.close_modal()
	game._clear_route()
	game.bridge.new_game(20261106)
	for step: int in 5000:
		if snap().minute>=minute: break
		game.bridge.tick(.05)
	game._refresh()

func follow(id: int, use_key: bool) -> Dictionary:
	await key(KEY_M)
	if not check(game.ui.modal_kind()=="map","M opens chart"): return {}
	var chart: Control = game.ui._map_view
	chart._ensure_caches()
	var target: Dictionary = {}
	for row: Dictionary in chart._targets:
		if row.kind=="npc" and row.key==str(id): target = row
	if not check(not target.is_empty(), "resident %d has a chart pin" % id): return {}
	var rect: Rect2 = target.pill_rect
	if use_key or not rect.has_area():
		for i: int in chart._targets.size():
			await key(KEY_TAB)
			if chart._hover_index>=0 and chart._targets[chart._hover_index].id==target.id: break
		await key(KEY_ENTER)
		keyed += 1
	else:
		var pt: Vector2 = chart.get_global_transform_with_canvas()*rect.get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = pt
		motion.global_position = pt
		root.push_input(motion,true)
		for down: bool in [true,false]:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			mouse.position = pt
			mouse.global_position = pt
			root.push_input(mouse,true)
			await process_frame
		clicked += 1
	check(not game.ui.is_modal_open() and game._chart_resident.get("resident")==id,"walk to "+target.label)
	return target

func correct(n: Dictionary) -> bool:
	var s := snap()
	return not game.ui.is_modal_open() and s.prompt.kind==1 and s.prompt.index==n.index and s.prompt.title==n.name

func scenario() -> void:
	# Navigating to another destination releases a previous moving pin.
	start_at(361)
	await follow(2,true)
	for step: int in 6: game._physics_process(.05)
	await key(KEY_M)
	await key(KEY_TAB)
	await key(KEY_ENTER)
	check(game._chart_resident.is_empty(),"landmark replaces active visit")
	for minute: int in [361,391,479,541,601,721,838,961,1021,1102]:
		start_at(minute)
		for n: Dictionary in snap().npcs:
			start_at(minute)
			var target := await follow(n.id, n.id==6 and minute in [361,541])
			if target.is_empty(): continue
			for step: int in 600:
				if game.route.is_empty() or game.ui.is_modal_open(): break
				game._physics_process(.05)
			var label: String = "%d %s" % [minute,n.name]
			if not check(correct(n) and game.route.is_empty() and game._chart_resident.is_empty(),"arrive beside "+label): continue
			var state := snap()
			check(state.player.distance_to(state.prompt.pos)>=4.0,"separate feet "+label)
			if state.prompt.pos.distance_to(n.pos)>7.0: moved += 1
			for step: int in 10: game._physics_process(.05)
			if not check(correct(n),"same person after half a second "+label): continue
			await key(KEY_E)
			var dialog: Dictionary = game.ui._dialog
			check(game.ui.modal_kind()=="dialog" and dialog.get("npc")==n.index and dialog.get("name")==n.name,"E talks to "+label)
			reached += 1
	check(reached>=120 and moved>=60 and keyed>=3 and clicked>=95,"mobile, mouse and keyboard coverage")
	print("CHART_PEOPLE visits=",reached," moved=",moved," pointer=",clicked," keys=",keyed)
