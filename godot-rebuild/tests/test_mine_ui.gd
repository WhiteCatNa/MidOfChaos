extends SceneTree
const RenderFrame = preload("render_frame.gd")
## Ordinary walking, interactions, combat updates and actual Main physics.
## A 25-floor dictionary is used only as an explicitly labelled layout fixture.
var game: Node2D
var checks := 0
var failures := 0
var directory := ""

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		printerr("MINE_UI_FAIL: ", description)
	return condition

func state() -> Dictionary:
	return game.bridge.snapshot()

func walk(goal: Vector2) -> bool:
	var path: Array = game.bridge.path_to(goal)
	if not check(not path.is_empty(), "Route exists to " + str(goal)): return false
	for target: Vector2 in path:
		var attempts := 0
		while attempts < 300:
			var used: float = game.bridge.move_towards(target, 0.025)
			game.bridge.tick(0.025)
			attempts += 1
			if used < 0.025 - 0.000001: break
		if not check(attempts < 300, "Walking reaches " + str(target)): return false
	game.bridge.move(Vector2.ZERO, 0.025)
	game._refresh()
	return check((state().get("player") as Vector2).distance_to(goal) < 0.05, "Reached destination")

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await process_frame
	await process_frame
	if check(await RenderFrame.draw(self), "Actual frame drawn: " + label):
		check(root.get_texture().get_image().save_png(directory.path_join(label + ".png")) == OK, "Capture " + label)

func capture_sizes(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	for dimensions: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
		DisplayServer.window_set_size(dimensions)
		await capture("%s-%dx%d" % [label, dimensions.x, dimensions.y])

func finish(code: int) -> void:
	if is_instance_valid(game):
		if game.has_method("_shutdown_audio"):
			game.call("_shutdown_audio")
		var audio_deadline := Time.get_ticks_usec() + 500000
		while Time.get_ticks_usec() < audio_deadline:
			await process_frame
		game.queue_free()
		game = null
		await process_frame
		await process_frame
	quit(code)

func run() -> void:
	directory = OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty(): directory = OS.get_cache_dir().path_join("moc-mine-ui-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(directory)
	var packed: PackedScene = load("res://Main.tscn")
	game = packed.instantiate()
	game.save_path_override = OS.get_cache_dir().path_join("moc-mine-ui-save-%d-%d.txt" % [OS.get_process_id(),Time.get_ticks_usec()])
	root.add_child(game)
	game.set_physics_process(false)
	game.bridge.set_save_path(game.save_path_override)
	game.bridge.new_game(20261106)
	game._refresh()
	var entrance := Vector2.ZERO
	for place: Dictionary in state().get("places", []):
		if place.get("key") == "mine": entrance = place.get("pos")
	if not check(entrance != Vector2.ZERO and walk(entrance), "Reach actual mine entrance"):
		await finish(1)
		return
	game._apply_result(game.bridge.interact())
	game._refresh()
	if not check(state().get("scene_key") == "mine", "Enter mine through actual interaction"):
		await finish(1)
		return
	game.ui.show_message("这是较长的矿洞提示。".repeat(18))
	await process_frame
	await process_frame
	check(game.ui._notice.size.y <= 50.0, "Wrapped notice stays within its compact strip")
	game.ui.show_message("潮窟里潮气很重。")
	await process_frame
	check(game.ui._notice.size.y <= 50.0, "A later short notice does not retain a huge height")
	check(not game.ui._notice.get_rect().intersects(game.ui._farm_panel.get_rect()), "Notice does not overlap mine health panel")
	if DisplayServer.get_name() != "headless":
		# Exercise actual viewport input inside the previously blocking text
		# control, not the surrounding PanelContainer border. The three window
		# sizes use normal camera transforms and actual pathfinding.
		for dimensions: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
			DisplayServer.window_set_size(dimensions)
			game.ui.show_message("潮窟里潮气很重。")
			for frame in range(30):
				await process_frame
				if DisplayServer.window_get_size() == dimensions: break
			if not check(DisplayServer.window_get_size() == dimensions, "Actual window reached requested size " + str(dimensions)): continue
			await process_frame
			var notice_text: Label = game.ui._notice_text
			if not check(game.ui._notice.is_visible_in_tree() and notice_text.is_visible_in_tree(), "Notice and text visible at " + str(dimensions)): continue
			var inner: Rect2 = notice_text.get_global_rect().grow(-3.0)
			if not check(inner.size.x > 0 and inner.size.y > 0, "Notice text has a real interior at " + str(dimensions)): continue
			var click := Vector2.ZERO
			var expected := Vector2.ZERO
			var player: Vector2 = state().get("player", Vector2.ZERO)
			for y in range(ceili(inner.position.y), floori(inner.end.y), 4):
				for x in range(ceili(inner.position.x), floori(inner.end.x), 8):
					var point := Vector2(x, y)
					var destination := root.get_canvas_transform().affine_inverse() * point
					if destination.distance_to(player) < 12.0 or not game.bridge.can_walk(destination): continue
					var path: Array = game.bridge.path_to(destination)
					if not path.is_empty() and (path.back() as Vector2).distance_to(destination) < 0.5:
						click = point
						expected = destination
						break
				if click != Vector2.ZERO: break
			if not check(click != Vector2.ZERO and inner.has_point(click), "Found reachable ground inside visible notice text at " + str(dimensions)): continue
			game.route.clear()
			var motion := InputEventMouseMotion.new()
			motion.position = click
			motion.global_position = click
			root.push_input(motion, true)
			var mouse := InputEventMouseButton.new()
			mouse.position = click
			mouse.global_position = click
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = true
			root.push_input(mouse, true)
			mouse = mouse.duplicate()
			mouse.pressed = false
			root.push_input(mouse, true)
			await process_frame
			if not check(not game.route.is_empty(), "Actual click inside notice text starts route at " + str(dimensions)): continue
			if not check(game._window_focused, "Window is focused for actual movement at " + str(dimensions)): continue
			var steps := 0
			while not game.route.is_empty() and steps < 1200:
				game._physics_process(0.025)
				steps += 1
			var reached: Vector2 = state().get("player", Vector2.ZERO)
			check(game.route.is_empty() and reached.distance_to(expected) < 1.0, "Actual movement reaches clicked world position at " + str(dimensions))
			print("MINE_UI_NOTICE_CLICK size=", dimensions, " text_rect=", inner, " click=", click, " start=", player, " expected=", expected, " reached=", reached, " steps=", steps)
		game.route.clear()
	var snapshot := state()
	check(game.ui._farm_panel.visible, "Mine status visible")
	check(game.ui._farm_growth.text == "生命 %d / %d" % [roundi(float(snapshot.get("hp"))), roundi(float(snapshot.get("hp_max")))], "Health text comes from current Core state")
	check(is_equal_approx(game.ui._farm_progress.value, float(snapshot.get("hp"))), "Health bar comes from current Core state")
	var mobs: Array = snapshot.get("mine", {}).get("mobs", [])
	if check(not mobs.is_empty(), "Real mine contains a creature"):
		var target: Vector2 = mobs[0].get("pos", Vector2.ZERO)
		walk(target)
		for i in range(100): game.bridge.tick(0.05)
		game._refresh()
		game.ui._process(0.01)
		var updated := state()
		check(is_equal_approx(game.ui._farm_progress.value, float(updated.get("hp"))), "Health bar refreshes after real combat updates")
		check(int(updated.get("mine_story_seen", 0)) != 0, "Real encounter unlocks a battle story")
		check(game.ui._battle_panel.visible, "Unlocked story shows as non-modal card")
		check(not game.ui.is_modal_open(), "Battle card does not pause gameplay")
		check(not game.ui._battle_panel.get_rect().has_point(Vector2(640, 360)), "Story card avoids screen center")
		await capture_sizes("mine-story")
		await key(KEY_J)
		check(game.ui.modal_kind() == "journal", "J opens real journal for rereading")
		var age: float = game.ui._battle_age
		game.ui._process(2.0)
		check(is_equal_approx(game.ui._battle_age, age), "Card timer pauses while journal is open")
		await key(KEY_J)
		var prior_title: String = game.ui._battle_title.text
		game.ui._process(10.1)
		check(not game.ui._battle_panel.visible or game.ui._battle_title.text != prior_title, "Displayed story expires after ten unpaused seconds")
	game.ui.open_bag()
	await process_frame
	check(game.ui._bag_cells.size() == 24, "Backpack displays all 24 slots")
	await capture("bag")
	var equipment_slot := -1
	for index in range(state().get("inventory", []).size()):
		if bool(state().get("inventory", [])[index].get("equipable", false)):
			equipment_slot = index
			break
	if check(equipment_slot >= 0, "Real inventory contains equipment"):
		game.ui._select_bag(equipment_slot)
		await process_frame
		var action_buttons: Array = []
		for child: Node in game.ui._detail.get_children():
			if child is Button: action_buttons.append(child)
		check(action_buttons.size() >= 2, "Equipment and hand selection buttons both fit")
		if action_buttons.size() >= 2:
			var first: Button = action_buttons[action_buttons.size() - 2]
			var last: Button = action_buttons.back()
			check(first.get_global_rect().end.y <= last.get_global_rect().position.y, "Equipment buttons do not overlap")
			check(last.get_global_rect().end.y <= game.ui._detail.get_global_rect().end.y + 1.0, "Equipment buttons remain inside detail panel")
		await capture_sizes("bag-equipment")
	game.ui.close_modal()
	var real_data: Dictionary = game.bridge.elevator_data()
	var real_floors: Array = real_data.get("floors", [])
	check(not real_floors.is_empty() and int(real_floors[0].get("floor", -1)) == 0, "Actual elevator includes surface")
	game.ui.show_elevator(real_data)
	await process_frame
	check(game.ui._elevator_buttons.size() == real_floors.size(), "Actual elevator shows exactly unlocked floors")
	var before: Dictionary = state()
	for i in range(30): game._physics_process(0.05)
	var after: Dictionary = state()
	check(is_equal_approx(float(before.get("minute")), float(after.get("minute"))), "Actual Main physics pauses clock in modal")
	check(JSON.stringify(before.get("mine", {}).get("mobs", [])) == JSON.stringify(after.get("mine", {}).get("mobs", [])), "Actual Main physics pauses creature combat in modal")
	game.ui.close_modal()
	# Layout fixture only: no Core save or gameplay state is edited.
	var rows: Array = [{"floor": 0, "name": "地面出口"}, {"floor": 1, "name": "第 1 层"}]
	for floor_number in range(5, 121, 5): rows.append({"floor": floor_number, "name": "第 %d 层" % floor_number})
	game.ui.show_elevator({"reached": 120, "floors": rows})
	await process_frame
	check(game.ui._elevator_buttons.size() == rows.size(), "Layout fixture contains surface and every floor")
	for i in range(5): await key(KEY_DOWN)
	check(game.ui._elevator_index == rows.size() - 1, "Keyboard can select the last floor")
	var scroll := game.ui._elevator_buttons.back().get_parent().get_parent().get_parent() as ScrollContainer
	check(scroll != null and scroll.scroll_vertical > 0, "Keyboard scrolls to the last floor")
	for size: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_size(size)
			await capture("elevator-layout-fixture-%dx%d" % [size.x, size.y])
		check(game.ui._elevator_buttons.size() == rows.size(), "All fixture stops remain available at " + str(size))
	game.ui.close_modal()
	print("MINE_UI checks=", checks, " failures=", failures, " captures=", directory)
	await finish(1 if failures else 0)
