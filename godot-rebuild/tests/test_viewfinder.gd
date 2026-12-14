extends "test_tide_notes.gd"
## Actual viewport keys and PNGs. Never opens the player's real album.
func _photo_list() -> PackedStringArray:
	var dir: String = game._photo_dir()
	if not DirAccess.dir_exists_absolute(dir): return PackedStringArray()
	return DirAccess.get_files_at(dir)

func _mouse(button: MouseButton) -> void:
	for down: bool in [true, false]:
		var me := InputEventMouseButton.new()
		me.button_index = button
		me.position = Vector2(286, 318)
		me.global_position = me.position
		me.pressed = down
		root.push_input(me, true)
		await process_frame

func _finish_frame() -> void:
	for step: int in range(16):
		if not game._shutter_pending: break
		await process_frame
	check(not game._shutter_pending and not game._framing and game.ui._root.visible, "shutter restores HUD")

func run() -> void:
	create_timer(50).timeout.connect(func() -> void: printerr("PHOTO_TIMEOUT"); quit(3))
	DirAccess.make_dir_recursive_absolute(data)
	await _start()
	await create_timer(1.1).timeout
	check(game._photo_dir() == data.path_join("photos") and _photo_list().is_empty(), "empty isolated album")
	await _key(KEY_T)
	await _key(KEY_V)
	check(game.ui.modal_kind() == "tide_notes" and not game._framing, "modal owns V")
	await _key(KEY_ESCAPE)
	await _key(KEY_V, true)
	check(not game._framing, "system shortcuts preserved")
	var before := _s()
	await _key(KEY_V)
	check(game._framing and not game.ui._root.visible and game.ui._photo_guide.visible and game.world_view._framing, "viewfinder")
	if gui: await _shot("guide")
	for i: int in range(60):
		game._physics_process(0.05)
	await _key(KEY_E)
	await _key(KEY_M)
	check(game._framing and not game.ui.is_modal_open() and before.minute == _s().minute and before.player == _s().player, "time and position frozen")
	await _key(KEY_ESCAPE)
	check(not game._framing and game.ui._root.visible and not game.world_view._framing and _photo_list().is_empty(), "cancel")
	if gui:
		await _click(game.ui._camera_button)
		check(game._framing, "camera button")
		await _mouse(MOUSE_BUTTON_RIGHT)
		check(not game._framing and _photo_list().is_empty(), "mouse cancel")
		check(_s().scene_key == before.scene_key and _s().player == before.player and game.route.is_empty(), "right click cannot also enter home or walk")
		await _key(KEY_V)
		await create_timer(2.3).timeout
		check(game._framing and not game.ui._photo_guide.visible, "guide fades")
		await RenderingServer.frame_post_draw
		var blank: Image = root.get_texture().get_image()
		await _key(KEY_ENTER)
		await _finish_frame()
		var entries := _photo_list()
		if check(entries.size() == 1, "one exposure"):
			var path: String = game._photo_dir().path_join(entries[0])
			var photo := Image.load_from_file(path)
			check(is_instance_valid(photo) and photo.get_size() == blank.get_size(), "native dimensions")
			var d := 0.0
			for y: int in range(32,75,2):
				for x: int in range(35,185,2):
					var c := blank.get_pixel(x,y) - photo.get_pixel(x,y)
					d += absf(c.r)+absf(c.g)+absf(c.b)
			print("ALBUM_IMAGE ", photo.get_size(), " delta_per_channel ", d/4950.0)
			check(d/4950.0 < 0.05, "no tide HUD burned into exposure")
			if not shots.is_empty(): check(DirAccess.copy_absolute(path,shots.path_join("photo.png")) == OK, "copy evidence")
			var sha := FileAccess.get_sha256(path)
			await _click(game.ui._camera_button)
			await _mouse(MOUSE_BUTTON_LEFT)
			await _finish_frame()
			check(_photo_list().size() == 2 and sha == FileAccess.get_sha256(path), "second exposure preserves the first")
			await _shot("saved")
			game.photo_directory_override = path
			await _key(KEY_V)
			await _key(KEY_ENTER)
			await _finish_frame()
			check(FileAccess.get_sha256(path) == sha, "invalid directory cannot overwrite existing photo")
			game.photo_directory_override = data.path_join("photos")
	await _key(KEY_V)
	await _key(KEY_Q)
	check(not game._framing and game.ui.modal_kind() == "quit", "quit always accessible")
	await _key(KEY_ESCAPE)
	await _key(KEY_T)
	check(game.ui.modal_kind()=="tide_notes","resume after cancel")
	await _dispose()
	await create_timer(0.55).timeout
	print("VIEWFINDER checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
