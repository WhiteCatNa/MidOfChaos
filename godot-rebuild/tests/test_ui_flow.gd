extends SceneTree
const RenderFrame = preload("render_frame.gd")
## Real-window integration: viewport mouse and Input keyboard -> Main -> UI/Core.
## Physics runs at 3x time scale to keep the complete walking flow bounded;
## the normal production _physics_process and movement/collision rules run.
var game: Node2D
var failures := 0
var directory := ""
var save_path := ""
var started := 0
var mouse_position := Vector2.ZERO
var pressed_keys: Array[int] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		printerr("UI_FAIL: ", message)
		if is_instance_valid(game):
			printerr("  scene=", game.state.get("scene_key"), " player=", game.state.get("player"), " modal=", game.ui.modal_kind(), " prompt=", game.state.get("prompt"))
			printerr("  native_focus=",DisplayServer.window_is_focused()," game_focus=",game._window_focused," route=",game.route.size())
	return condition

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	if pressed and not pressed_keys.has(code): pressed_keys.append(code)
	if not pressed: pressed_keys.erase(code)

func tap(code: int) -> void:
	key(code, true)
	await process_frame
	key(code, false)
	await process_frame
	# Read/click controls only after their opening frame has actually drawn.
	# process_frame resumes before container sorting and native window events.
	check(await RenderFrame.draw(self),"Real UI frame completed after key input")

func click(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	motion.relative = position - mouse_position
	root.push_input(motion,true)
	# Feed the actual viewport GUI -> unhandled-input pipeline in local
	# coordinates. Synthetic Input.parse mouse events can race OS mouse-exit
	# notifications when the real desktop cursor is outside this test window.
	Input.flush_buffered_events()
	mouse_position = position
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.global_position = position
	event.pressed = true
	root.push_input(event,true)
	# Deliver the complete local click through GUI before native mouse-exit
	# notifications can split it when the desktop cursor is outside the window.
	event = event.duplicate()
	event.pressed = false
	root.push_input(event,true)
	Input.flush_buffered_events()
	await process_frame
	check(await RenderFrame.draw(self),"Real UI frame completed after mouse input")

func frames(count: int) -> void:
	for _frame in range(count): await physics_frame

func focus_game_window() -> bool:
	# Request actual OS focus, then wait for the same notifications used by
	# production. Never assign Main's focus flag or bypass its stopped input.
	DisplayServer.window_move_to_foreground()
	for _frame in range(5): await process_frame
	var deadline := Time.get_ticks_msec()+5000
	while Time.get_ticks_msec()<deadline:
		if DisplayServer.window_is_focused() and (not is_instance_valid(game) or game._window_focused):
			return true
		await process_frame
	return check(false,"Actual OS window focus and production focus notifications must agree")

func capture(name: String) -> void:
	await process_frame
	check(await RenderFrame.draw(self),"Real screenshot frame completed "+name)
	var image: Image = root.get_texture().get_image()
	check(image.save_png(directory.path_join(name + ".png")) == OK, "Could not save screenshot " + name)

func place(key_name: String) -> Vector2:
	for item in game.bridge.snapshot().get("places", []):
		if str(item.get("key")) == key_name: return item.get("pos", Vector2.ZERO)
	check(false, "Missing place " + key_name)
	return Vector2.ZERO

func world_clickable(screen_point: Vector2) -> bool:
	var viewport_size: Vector2 = root.get_visible_rect().size
	if not Rect2(Vector2(20, 20), viewport_size - Vector2(40, 40)).has_point(screen_point): return false
	# Use the UI's design space so clicks cannot land on HUD panels, hotbar,
	# controls or the interaction prompt at any tested window size.
	var design_point := screen_point / viewport_size * Vector2(1280, 720)
	if design_point.y < 128.0 or design_point.y > 610.0: return false
	if Rect2(940, 575, 330, 80).has_point(design_point): return false
	return true

func click_walk(goal: Vector2, label: String) -> bool:
	if not check(not game.ui.is_modal_open(), "Modal should be closed before walk " + label): return false
	if not await focus_game_window(): return false
	for segment in range(16):
		var position: Vector2 = game.bridge.snapshot().get("player", Vector2.ZERO)
		if position.distance_to(goal) <= 2.0: return true
		await process_frame
		if not check(await RenderFrame.draw(self),"Actual camera frame completed before click walk"): return false
		var transform: Transform2D = game.get_viewport().get_canvas_transform()
		var destination := goal
		var screen_point: Vector2 = transform * destination
		if not world_clickable(screen_point):
			# A real player cannot click a distant/off-screen goal. Choose the
			# furthest public path waypoint visible in the current camera view,
			# click it, and let Main move before asking for the next segment.
			var points: Array = game.bridge.path_to(goal)
			var found := false
			for index in range(points.size() - 1, -1, -1):
				var point: Vector2 = points[index]
				if position.distance_to(point) < 6.0 or not game.bridge.can_walk(point): continue
				var candidate: Vector2 = transform * point
				if world_clickable(candidate):
					destination = point
					screen_point = candidate
					found = true
					break
			if not check(found, "No visible safe route waypoint " + label + " goal=" + str(goal)): return false
		if not check(Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(screen_point), "Actual click outside viewport " + label): return false
		if not check(world_clickable(screen_point), "Actual world click blocked by HUD " + label): return false
		await click(screen_point)
		if not check(not game.route.is_empty(), "Real click did not start route " + label + " segment=" + str(segment)): return false
		var stagnant := 0
		var arrived := false
		for _frame in range(720):
			await physics_frame
			var next: Vector2 = game.bridge.snapshot().get("player", Vector2.ZERO)
			if game.route.is_empty():
				if not check(next.distance_to(destination) <= 12.0, "Click route ended too far " + label): return false
				arrived = true
				break
			stagnant = stagnant + 1 if next.distance_to(position) < 0.001 else 0
			position = next
			if stagnant > 60:
				check(false, "Click route got stuck " + label)
				return false
		if not check(arrived, "Click route segment timeout " + label): return false
		position = game.bridge.snapshot().get("player", Vector2.ZERO)
		if position.distance_to(goal) <= 12.0:
			print("UI_WALK ", label, " segments=", segment + 1)
			return true
	check(false, "Too many visible route segments " + label)
	return false

func approach_npc(name: String) -> bool:
	for _attempt in range(4):
		var npc: Dictionary = {}
		for item in game.bridge.snapshot().get("npcs", []):
			if str(item.get("name")) == name: npc = item; break
		if not check(not npc.is_empty(), "NPC missing " + name): return false
		if not await click_walk(npc.get("pos", Vector2.ZERO), "NPC " + name): return false
		await tap(KEY_E)
		if game.ui.modal_kind() == "dialog" and str(game.ui._dialog.get("name", "")) == name: return true
		if game.ui.is_modal_open(): await tap(KEY_ESCAPE)
	check(false, "Expected dialogue not opened " + name)
	return false

func total_inventory(state: Dictionary) -> int:
	var count := 0
	for item in state.get("inventory", []): count += int(item.get("count", 0))
	return count

func find_button(node: Node, fragment: String) -> Button:
	if node is Button and fragment in str(node.text): return node as Button
	for child in node.get_children():
		var found := find_button(child, fragment)
		if found != null: return found
	return null

func run() -> void:
	started = Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless":
		printerr("Run test_ui_flow.gd with a real graphical renderer; headless is parse-only.")
		quit(2)
		return
	if not await focus_game_window():
		quit(1)
		return
	Engine.time_scale = 3.0
	directory = OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty(): directory = OS.get_cache_dir().path_join("intertidal-ui-flow-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(directory)
	save_path = directory.path_join("ui-test-save-%d-%d.txt" % [OS.get_process_id(), Time.get_ticks_usec()])
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = save_path
	root.add_child(game)
	await process_frame
	game.bridge.set_save_path(save_path)
	await frames(4)
	check(game.bridge.snapshot().get("inventory", []).size() == 24, "Expected 24 inventory slots")
	for item in game.bridge.snapshot().get("inventory", []):
		if int(item.get("count", 0)) > 0:
			check(game.world_view.icon(int(item.get("icon", -1))) != null, "Missing texture for inventory item " + str(item.get("name", "")))
	await capture("main-street")
	var journal_button := find_button(game.ui._root, "外婆手账")
	if check(journal_button != null, "Journal HUD button missing"):
		await click(journal_button.get_global_rect().get_center())
		check(game.ui.modal_kind() == "journal", "Mouse did not open journal")
		for tab_name: String in ["乡邻的故事", "委托进展", "手账与信"]:
			var tab_button := find_button(game.ui._book_frame, tab_name)
			if check(tab_button != null, "Journal tab button missing " + tab_name):
				await click(tab_button.get_global_rect().get_center())
				check(game.ui._book_tab == ["手账与信", "乡邻的故事", "委托进展"].find(tab_name), "Mouse did not select journal tab " + tab_name)
		await tap(KEY_ESCAPE)
		check(not game.ui.is_modal_open(), "Esc did not close mouse-opened journal")

	await tap(KEY_TAB)
	check(game.ui.modal_kind() == "bag", "Tab did not open backpack")
	var old_state: Dictionary = game.bridge.snapshot()
	var old_inventory: Array = old_state.get("inventory", []).duplicate(true)
	var cell: Button = game.ui._bag_cells[9]
	await click(cell.get_global_rect().get_center())
	check(game.ui._selected == 9, "Backpack mouse selection failed")
	await tap(KEY_E)
	var swapped: Array = game.bridge.snapshot().get("inventory", [])
	for field in ["id", "count", "day", "quality"]:
		check(swapped[0].get(field) == old_inventory[9].get(field) and swapped[9].get(field) == old_inventory[0].get(field), "UI swap lost " + field)
	await capture("backpack")
	var paused: Dictionary = game.bridge.snapshot()
	for code in [KEY_W, KEY_A, KEY_S, KEY_D]: key(code, true)
	await frames(8)
	for code in [KEY_W, KEY_A, KEY_S, KEY_D]: key(code, false)
	var stopped: Dictionary = game.bridge.snapshot()
	check(paused.get("player") == stopped.get("player"), "WASD moved while backpack was open")
	check(paused.get("minute") == stopped.get("minute"), "Time advanced while backpack was open")
	DisplayServer.window_set_size(Vector2i(960, 540))
	await create_timer(0.15, true, false, true).timeout
	await frames(4)
	await capture("backpack-960")
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await create_timer(0.15, true, false, true).timeout
	await frames(4)
	await capture("backpack-1920")
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await create_timer(0.15, true, false, true).timeout
	await frames(4)
	await tap(KEY_ESCAPE)
	check(not game.ui.is_modal_open(), "Esc did not close backpack")
	if not await focus_game_window(): finish(); return
	var previous: Vector2 = game.bridge.snapshot().get("player", Vector2.ZERO)
	key(KEY_D, true)
	await frames(8)
	key(KEY_D, false)
	await frames(2)
	check(Vector2(game.bridge.snapshot().get("player", Vector2.ZERO)).x > previous.x, "Keyboard movement did not reach production physics")

	if not await click_walk(place("home"), "home door"): finish(); return
	await tap(KEY_E)
	check(game.bridge.snapshot().get("scene_key") == "home", "E did not enter home")
	await capture("home")
	if not await click_walk(place("bed"), "bed"): finish(); return
	await tap(KEY_E)
	check(game.ui.modal_kind() == "sleep", "Bed E did not open sleep UI")
	await tap(KEY_2)
	check(not game.ui.is_modal_open() and bool(game.bridge.snapshot().get("flats_walkable", false)), "Sleep key 2 did not reach low tide")
	if not await click_walk(Vector2(80, 88), "interior exit"): finish(); return
	await tap(KEY_E)
	check(game.bridge.snapshot().get("scene_key") == "overworld", "E did not leave home")
	var gathered := false
	for rock in game.bridge.snapshot().get("rocks", []):
		if bool(rock.get("looted", false)) or int(rock.get("icon", -1)) < 0: continue
		var at: Vector2 = rock.get("pos", Vector2.ZERO)
		if not game.bridge.can_walk(at) or str(game.bridge.query_at(at).get("title", "")) != "礁石": continue
		if not await click_walk(at, "coastal rock"): finish(); return
		var count := total_inventory(game.bridge.snapshot())
		await tap(KEY_E)
		gathered = total_inventory(game.bridge.snapshot()) > count
		await tap(KEY_E)
		if gathered: break
	check(gathered, "Actual E did not collect coastal loot")
	for item in game.bridge.snapshot().get("inventory", []):
		if int(item.get("count",0))>0:
			check(game.world_view.icon(int(item.get("icon",-1)))!=null,"Missing harvested icon "+str(item.get("name","")))
	await tap(KEY_TAB)
	await capture("harvest-backpack")
	await tap(KEY_ESCAPE)

	if await approach_npc("老陈"):
		await capture("dialog")
		var count := total_inventory(game.bridge.snapshot())
		await tap(KEY_G)
		check(total_inventory(game.bridge.snapshot()) == count - 1, "Dialogue G did not give one gift")
		for _line in range(15):
			if not game.ui.is_modal_open(): break
			await tap(KEY_E)
		check(not game.ui.is_modal_open(), "Dialogue E could not finish dialogue")
	if await approach_npc("阿珍"):
		var trade := find_button(game.ui, "今日收购")
		if check(trade != null, "Trade button missing from 阿珍 dialogue"):
			await click(trade.get_global_rect().get_center())
			check(game.ui.modal_kind() == "trade", "Trade mouse button did not open trade UI")
			var first_sale := find_button(game.ui, "售卖全部")
			if check(first_sale != null, "First sale button missing"):
				check(game.ui._trade_summary.get_global_rect().end.y <= first_sale.get_global_rect().position.y - 4.0, "Trade explanation overlaps sale buttons")
			await capture("trade")
			var money := int(game.bridge.snapshot().get("money", 0))
			await tap(KEY_1)
			check(int(game.bridge.snapshot().get("money", 0)) > money, "Trade key 1 did not sell catch")
		await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	check(game.ui.modal_kind() == "pause", "Esc did not open pause UI")
	await capture("pause")
	await tap(KEY_S)
	check(FileAccess.file_exists(save_path), "Pause S did not save to isolated test path")
	var saved: Dictionary = game.bridge.snapshot()
	await tap(KEY_L)
	check(not game.ui.is_modal_open(), "Pause L did not load and resume")
	var restored: Dictionary = game.bridge.snapshot()
	check(saved.get("inventory") == restored.get("inventory") and saved.get("money") == restored.get("money"), "Pause L did not restore inventory and money")
	finish()

func finish() -> void:
	for code in pressed_keys.duplicate(): key(code, false)
	Engine.time_scale = 1.0
	if is_instance_valid(game):
		game.queue_free()
		game = null
	await process_frame
	await process_frame
	print("UI_FLOW failures=%d elapsed_ms=%d captures=%s" % [failures, Time.get_ticks_msec() - started, directory])
	quit(1 if failures else 0)
