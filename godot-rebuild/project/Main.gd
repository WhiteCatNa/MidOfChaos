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
var _music: AudioStreamPlayer
var _quitting := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_install_inputs()
	bridge = TideGameBridge.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	bridge.set_save_path(ProjectSettings.globalize_path("user://saves/sample-slot1.txt"))
	bridge.new_game(20261106)
	world_view = WorldSource.new()
	add_child(world_view)
	var font: Font = load("res://assets/fonts/NotoSansSC-Regular.otf") as Font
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
			InputMap.action_add_event(action,event)

func _physics_process(delta: float) -> void:
	if bridge == null or ui == null:
		return
	var modal: bool = ui.is_modal_open()
	var entered_modal: bool = modal and not _was_modal
	if _was_modal and not modal:
		bridge.close_interaction()
	_was_modal = modal
	if modal:
		bridge.move(Vector2.ZERO,delta)
		if entered_modal:
			_refresh()
		return
	var direction: Vector2 = Input.get_vector("left","right","up","down")
	if direction.length_squared() > 0.01:
		route.clear()
	elif not route.is_empty():
		var target: Vector2 = route[0]
		var player: Vector2 = state.get("player",Vector2.ZERO)
		if player.distance_to(target) < 2.0:
			route.pop_front()
		else:
			direction = (target-player).normalized()
	bridge.move(direction,delta)
	bridge.tick(delta)
	_refresh_time += delta
	if _refresh_time >= 0.035 or not direction.is_zero_approx():
		_refresh_time = 0.0
		_refresh()

func _process(delta: float) -> void:
	if world_view != null and not state.is_empty():
		world_view.update_state(state,delta)

func _refresh() -> void:
	state = bridge.snapshot()
	var scene: String = str(state.get("scene_key","overworld"))
	if scene != _previous_scene:
		route.clear()
		_previous_scene = scene
	var player: Vector2 = state.get("player",Vector2.ZERO)
	if scene == "overworld":
		camera.zoom = Vector2(4,4)
		camera.position = Vector2(floorf(clampf(player.x,160,480)*4)/4,floorf(clampf(player.y-10,90,270)*4)/4)
	else:
		camera.zoom = Vector2(6,6)
		camera.position = Vector2(80,52)
	ui.refresh(state)
	world_view.update_state(state,0)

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
			route = bridge.path_to(get_viewport().get_canvas_transform().affine_inverse() * mouse_event.position)
			if route.is_empty():
				ui.show_message("暂时走不过去，沿路再靠近一点。")
			get_viewport().set_input_as_handled()

func _apply_result(result: Dictionary) -> void:
	state = bridge.snapshot()
	ui.refresh(state)
	var message: String = str(result.get("message",""))
	if not message.is_empty():
		ui.show_message(message)
	match str(result.get("kind","")):
		"dialog": ui.show_dialog(result)
		"sleep": ui.show_sleep()
		"trade": ui.show_trade()
		"cook": ui.show_recipes(bridge.recipe_list())
		"quests": ui.show_quests(bridge.quest_list())

func _command(action: String,payload: Dictionary) -> void:
	var result: Dictionary = {}
	match action:
		"select_hotbar": result = bridge.select_hotbar(int(payload.get("slot",0)))
		"swap": result = bridge.swap_slot(int(payload.get("slot",0)))
		"sell": result = bridge.sell(int(payload.get("kind",0)))
		"gift": result = bridge.gift(int(payload.get("npc",-1)))
		"sleep":
			result = bridge.sleep(int(payload.get("kind",0)))
			if bool(result.get("ok",false)): ui.close_modal()
		"cook":
			result = bridge.cook(int(payload.get("index",0)))
			ui.show_recipes(bridge.recipe_list())
		"quest":
			result = bridge.quest_action(int(payload.get("index",0)))
			ui.show_quests(bridge.quest_list())
		"save": result = bridge.save_game()
		"load":
			result = bridge.load_game()
			if bool(result.get("ok",false)):
				route.clear()
				_refresh_time = 0.0
				ui.close_modal()
		"new_game":
			bridge.new_game(20261106)
			route.clear()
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
