extends Node2D
## Godot owns presentation and input; the extension owns the one playable World.
const WorldSource = preload("res://WorldView.gd")
const UISource = preload("res://SampleUI.gd")
var bridge: TideGameBridge
var world_view: SampleWorldView
var ui: SampleUI
var camera: Camera2D
var state: Dictionary = {}
var route: Array = []
var _previous_scene := ""
var _was_modal := false
var _refresh_time := 0.0
var _route_blocked_time := 0.0
var _route_replanned := false
var _window_focused := true
var _music: AudioStreamPlayer
var _quitting := false
var _mine_story_seen := 0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_install_inputs()
	bridge = TideGameBridge.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	bridge.set_save_path(ProjectSettings.globalize_path("user://saves/sample-slot1.txt"))
	bridge.new_game(20261106)
	world_view = WorldSource.new()
	add_child(world_view)
	var font_path := "res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"
	if not ResourceLoader.exists(font_path):
		font_path = "res://assets/fonts/NotoSansSC-Regular.otf"
	var font: FontFile = load(font_path) as FontFile
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	world_view.setup(font)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	ui = UISource.new()
	add_child(ui)
	ui.build_ui(font, world_view.icon)
	ui.command.connect(_command)
	_refresh()
	ui.show_message("欢迎回到潮间村。潮未退时，可以回左侧小屋歇到退潮。")
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://assets/audio/village.ogg"):
		_music = AudioStreamPlayer.new()
		_music.stream = load("res://assets/audio/village.ogg")
		_music.volume_db = -24
		add_child(_music)
		_music.finished.connect(_music.play)
		_music.play()
	if OS.get_cmdline_user_args().has("--capture"):
		_capture_samples()

func _install_inputs() -> void:
	var bindings: Dictionary = {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN]}
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action,event):
				InputMap.action_add_event(action,event)

func _clear_route() -> void:
	route.clear()
	_route_blocked_time = 0.0
	_route_replanned = false

func _follow_route(delta: float) -> void:
	if route.is_empty():
		return
	if not bridge.can_walk(route[0]):
		route = bridge.path_to(route.back())
		_route_replanned = true
		_route_blocked_time = 0.0
	var budget := minf(delta,0.05)
	while not route.is_empty() and budget > 0.000001:
		var used: float = bridge.move_towards(route[0],budget)
		if used < budget - 0.000001 or used <= 0.000001:
			route.pop_front()
			budget -= used
		else:
			break
	if route.is_empty():
		bridge.move(Vector2.ZERO,delta)

func _physics_process(delta: float) -> void:
	if bridge == null or ui == null:
		return
	var modal: bool = ui.is_modal_open()
	var entered_modal: bool = modal and not _was_modal
	if _was_modal and not modal:
		bridge.close_interaction()
	_was_modal = modal
	if modal or not _window_focused:
		bridge.move(Vector2.ZERO,delta)
		if entered_modal:
			_refresh()
		return
	var direction: Vector2 = Input.get_vector("left","right","up","down")
	var following_route := not route.is_empty() and direction.length_squared() <= 0.01
	var previous_player: Vector2 = state.get("player",Vector2.ZERO)
	if direction.length_squared() > 0.01:
		_clear_route()
		bridge.move(direction,delta)
	elif following_route:
		_follow_route(delta)
	else:
		bridge.move(Vector2.ZERO,delta)
	bridge.tick(delta)
	_refresh_time += delta
	if _refresh_time >= 0.035 or not direction.is_zero_approx() or following_route or bool(state.get("moving",false)):
		_refresh_time = 0.0
		_refresh()
	if following_route and not route.is_empty():
		var player: Vector2 = state.get("player",Vector2.ZERO)
		if player.distance_to(previous_player) < 0.001:
			_route_blocked_time += minf(delta,0.05)
			if _route_blocked_time >= 0.3:
				if not _route_replanned:
					route = bridge.path_to(route.back())
					_route_replanned = true
					_route_blocked_time = 0.0
				else:
					_clear_route()
					bridge.move(Vector2.ZERO,delta)
					_refresh()
					ui.show_message("前面的路暂时走不通，换一处落脚点吧。")
		else:
			_route_blocked_time = 0.0

func _process(delta: float) -> void:
	if world_view != null and not state.is_empty():
		world_view.update_state(state,delta)

func _refresh() -> void:
	state = bridge.snapshot()
	var scene: String = str(state.get("scene_key","overworld"))
	var location := scene + (":" + str(state.get("mine",{}).get("floor",0)) if scene == "mine" else "")
	if location != _previous_scene:
		_clear_route()
		_previous_scene = location
	if _music != null:
		_music.stream_paused = scene == "mine"
	var seen := int(state.get("mine_story_seen",0))
	var fresh := seen & ~_mine_story_seen
	if fresh != 0:
		_queue_mine_story_pages(bridge.journal_data().get("pages",[]),fresh)
	_mine_story_seen = seen
	var player: Vector2 = state.get("player",Vector2.ZERO)
	if scene == "overworld":
		camera.zoom = Vector2(4,4)
		# Follow the renderer's exact rounded foot position before clamping. Two
		# independent snap rules can alternate the player by a screen pixel pair.
		var rendered_player: Vector2 = world_view._snap_point(player)
		camera.position = Vector2(clampf(rendered_player.x,160,480),clampf(rendered_player.y-10,90,270))
	else:
		camera.zoom = Vector2(6,6)
		camera.position = Vector2(80,52)
	ui.refresh(state)
	world_view.update_state(state,0)

func _queue_mine_story_pages(pages: Array, fresh: int) -> void:
	var chapters: Dictionary = {}
	for page: Dictionary in pages:
		if str(page.get("kind","")) != "mine_story" or not bool(page.get("unlocked",false)): continue
		var id := int(page.get("story_id",-1))
		if id>=0 and id<32 and (fresh & (1 << id)) != 0: chapters[id] = page
	var ids: Array = chapters.keys()
	ids.sort()
	for id: int in ids:
		var page: Dictionary = chapters[id]
		ui.queue_battle_story(str(page.get("title","")),str(page.get("body","")))

func _input(event: InputEvent) -> void:
	if ui == null or not event is InputEventKey:
		return
	if ui.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
	if key == KEY_E or key == KEY_SPACE:
		_apply_result(bridge.interact())
		_refresh()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if ui == null or ui.is_modal_open():
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_clear_route()
			route = bridge.path_to(get_viewport().get_canvas_transform().affine_inverse() * mouse_event.position)
			if route.is_empty():
				ui.show_message("暂时走不过去，沿路再靠近一点。")
			get_viewport().set_input_as_handled()

func _apply_result(result: Dictionary) -> void:
	state = bridge.snapshot()
	ui.refresh(state)
	var message: String = str(result.get("message",""))
	if not message.is_empty():
		ui.show_message(message,str(result.get("kind",""))=="farm_action")
	match str(result.get("kind","")):
		"dialog": ui.show_dialog(result)
		"sleep": ui.show_sleep()
		"trade": ui.show_trade()
		"cook": ui.show_recipes(bridge.recipe_list())
		"craft": ui.show_recipes(bridge.craft_list(),true)
		"seeds": ui.show_seed_cart(bridge.seed_cart())
		"machine_plan": ui.show_machine_plan(result)
		"quests": ui.show_quests(bridge.quest_list())
		"journal": ui.show_journal(bridge.journal_data(),world_view.portrait)
		"elevator": ui.show_elevator(bridge.elevator_data())
		"mine_action": world_view.play_mine_effect(str(result.get("effect","")),result.get("at",Vector2.ZERO))

func _command(action: String,payload: Dictionary) -> void:
	var result: Dictionary = {}
	match action:
		"journal":
			ui.show_journal(bridge.journal_data(),world_view.portrait)
		"select_hotbar": result = bridge.select_hotbar(int(payload.get("slot",0)))
		"equip": result = bridge.equip_slot(int(payload.get("slot",0)))
		"elevator":
			result = bridge.take_elevator(int(payload.get("floor",0)))
			if bool(result.get("ok",false)): ui.close_modal()
		"swap": result = bridge.swap_slot(int(payload.get("slot",0)))
		"sell": result = bridge.sell(int(payload.get("kind",0)))
		"gift": result = bridge.gift(int(payload.get("npc",-1)))
		"sleep":
			result = bridge.sleep(int(payload.get("kind",0)))
			if bool(result.get("ok",false)): ui.close_modal()
		"cook":
			result = bridge.cook(int(payload.get("index",0)))
			ui.show_recipes(bridge.recipe_list())
		"craft":
			result = bridge.craft(int(payload.get("index",0)))
			ui.show_recipes(bridge.craft_list(),true)
		"buy_seed":
			result = bridge.buy_seed()
			_refresh()
			ui.show_seed_cart(bridge.seed_cart())
		"quest":
			result = bridge.quest_action(int(payload.get("index",0)))
			ui.show_quests(bridge.quest_list())
		"save": result = bridge.save_game()
		"load":
			result = bridge.load_game()
			if bool(result.get("ok",false)):
				_mine_story_seen = int(bridge.snapshot().get("mine_story_seen",0))
				ui.clear_battle_stories()
				_clear_route()
				_refresh_time = 0.0
				ui.close_modal()
		"new_game":
			bridge.new_game(20261106)
			_mine_story_seen = 0
			ui.clear_battle_stories()
			_clear_route()
			_refresh_time = 0.0
			ui.close_modal()
			result = {"ok":true,"message":"新的一天，从这片海开始。"}
		"quit":
			_quit_cleanly()
			return
		"resume": pass
	_apply_result(result)
	_refresh()

func _capture_samples() -> void:
	await get_tree().create_timer(1.0).timeout
	var directory := OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty(): directory = ProjectSettings.globalize_path("user://verification")
	DirAccess.make_dir_recursive_absolute(directory)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join("main-street.png"))
	ui.open_bag()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join("backpack.png"))
	print("MOC_CAPTURE_OK ",directory)
	_quit_cleanly()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_cleanly()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_window_focused = false
		_clear_route()
		# A key-up can be delivered to another window after Cmd-Tab. Clear the
		# mapped actions now so returning to the game cannot keep walking.
		for action: String in ["left","right","up","down"]:
			if InputMap.has_action(action):
				Input.action_release(action)
		if bridge != null:
			bridge.move(Vector2.ZERO,0.01)
			if ui != null and camera != null:
				_refresh()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_window_focused = true

func _quit_cleanly() -> void:
	if _quitting:
		return
	_quitting = true
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	# Stop the Ogg playback before shutting the audio server down. The mixing
	# thread may still own the playback/packet sequence for one buffer cycle.
	if is_instance_valid(_music):
		if _music.finished.is_connected(_music.play):
			_music.finished.disconnect(_music.play)
		_music.stop()
		_music.stream = null
		_music.queue_free()
		_music = null
	await get_tree().create_timer(0.1, true, false, true).timeout
	get_tree().quit()
