extends SceneTree
## Public movement, keyboard and pointer input. Use a unique slot and never edit saves.
var game: Node2D
var checks := 0
var failures := 0
var data := OS.get_cache_dir().path_join("shipping-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("SHIPPING_FAIL ", why)
	return ok

func snap() -> Dictionary:
	return game.bridge.snapshot()

func key(code: int) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.pressed = down
		ev.keycode = code
		ev.physical_keycode = code
		root.push_input(ev, true)
		await process_frame

func click(control: Button) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = point
		ev.global_position = point
		root.push_input(ev, true)
		await process_frame

func visit(key_name: String) -> bool:
	for pin: Dictionary in snap().places:
		if pin.key != key_name: continue
		for point: Vector2 in game.bridge.path_to(pin.pos):
			for step: int in 500:
				var used: float = game.bridge.move_towards(point, 0.05)
				game.bridge.tick(0.05)
				if used < 0.049999: break
		game._refresh()
		return check(snap().player.distance_to(pin.pos) <= 16, "walk to " + key_name)
	return check(false, "missing place " + key_name)

func guard_checks() -> void:
	# Neither replay nor a stale slip may debit the current stack.
	game.bridge.select_hotbar(3)
	var before := snap()
	var current: Dictionary = game.bridge.interact_player()
	if not check(current.get("kind") == "shipping", "native stack offer"): return
	var stale: int = current.token
	game.bridge.close_interaction()
	check(not game.bridge.confirm_shipping(stale, 1).ok, "cancelled token refused")
	current = game.bridge.interact_player()
	check(not game.bridge.confirm_shipping(stale, 1).ok, "old slip cannot consume newer one")
	check(not game.bridge.confirm_shipping(current.token, -1).ok, "negative cannot select stack")
	for bad: int in [0, 3, 4294967297]:
		current = game.bridge.interact_player()
		check(not game.bridge.confirm_shipping(current.token, bad).ok, "invalid quantity %d" % bad)
	current = game.bridge.interact_player()
	game.bridge.select_hotbar(4)
	game.bridge.select_hotbar(3)
	check(not game.bridge.confirm_shipping(current.token, 1).ok, "reselecting invalidates prior slip")
	current = game.bridge.interact_player()
	game.bridge.move(Vector2.LEFT, 0.05)
	check(not game.bridge.confirm_shipping(current.token, 1).ok, "movement invalidates prior slip")
	var after := snap()
	check(before.inventory == after.inventory and before.money == after.money and before.shipping_count == after.shipping_count, "invalid submissions leave all goods untouched")
	game._refresh()

func scenario() -> void:
	if not visit("shipping"): return
	guard_checks()
	var before := snap()
	check("米酒" in game.ui._prompt_text.text and "选数量" in game.ui._prompt_text.text, "explicit action hint")
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "shipping", "E opens the slip"): return
	var slip: Dictionary = game.ui._shipping_slip.duplicate()
	check(slip.count == 2 and slip.unit_price == before.inventory[3].value and slip.name == "米酒", "priced using held stack")
	check(game.ui._shipping_quantity == 1, "safe one-item default")
	await key(KEY_E)
	await key(KEY_SPACE)
	check(game.ui.modal_kind() == "shipping" and snap().shipping_count == 0, "repeated interact never confirms")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	check(game.ui._shipping_quantity == 2 and "120" in game.ui._shipping_income.text and "0 件" in game.ui._shipping_keep.text, "clamped full quantity and value")
	await key(KEY_ESCAPE)
	check(not game.ui.is_modal_open() and snap().inventory == before.inventory and snap().shipping_count == 0, "Esc returns all items")
	check(not game.bridge.confirm_shipping(slip.token, 1).ok, "Esc invalidates underlying slip immediately")
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "shipping", "reopen"): return
	var token: int = game.ui._shipping_slip.token
	await key(KEY_END)
	await key(KEY_HOME)
	await key(KEY_LEFT)
	check(game.ui._shipping_quantity == 1 and "60" in game.ui._shipping_income.text and "1 件" in game.ui._shipping_keep.text, "clamped one-item value")
	await key(KEY_ENTER)
	check(not game.ui.is_modal_open() and snap().inventory[3].count == 1 and snap().shipping_count == 1, "one bottle shipped")
	check(not game.bridge.confirm_shipping(token, 1).ok and snap().inventory[3].count == 1, "double-submit refused")
	await key(KEY_5)
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "shipping", "open seaweed slip"): return
	await click(game.ui._shipping_controls[2])
	check(game.ui._shipping_quantity == 2, "mouse all")
	await click(game.ui._shipping_controls[3])
	check(snap().inventory[4].count == 2 and snap().shipping_count == 1, "mouse cancel")
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "shipping", "pack seaweed"): return
	await click(game.ui._shipping_controls[1])
	await click(game.ui._shipping_controls[4])
	check(snap().inventory[4].count == 0 and snap().shipping_count == 3, "mouse add and confirm")
	check(snap().inventory[3].count == 1 and snap().money == before.money, "one drink retained, no early money")
	if not visit("home"): return
	await key(KEY_E)
	if not check(snap().scene_key == "home", "entered home") or not visit("bed"): return
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "sleep", "at bedside"): return
	await key(KEY_1)
	var next := snap()
	var expected: int = before.inventory[3].value + before.inventory[4].value * 2
	var ledger: Dictionary = next.last_bin_settlement
	check(next.day == before.day + 1 and next.money == before.money + expected and next.shipping_count == 0, "next-day exact deposit")
	check(ledger.total_earned == expected and ledger.entries.size() == 2 and ledger.total_items == 3, "receipt matches both lines")
	check(next.inventory[3].count == 1, "retained bottle survives sleep")
	print("SHIPPING_MORNING ", before.money, " -> ", next.money, " receipt ", ledger)
	await key(KEY_E)
	if game.ui.modal_kind() == "sleep":
		await key(KEY_1)
	else:
		if not visit("bed"): return
		await key(KEY_E)
		await key(KEY_1)
	check(snap().day == next.day + 1 and snap().money == next.money and snap().last_bin_settlement.total_earned == 0, "no second credit")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(data)
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = data.path_join("life.txt")
	game.audio_settings_path_override = data.path_join("audio.cfg")
	game.gameplay_settings_path_override = data.path_join("game.cfg")
	game.photo_directory_override = data.path_join("photos")
	game.morning_autosave_override = 0
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	await scenario()
	game._shutdown_audio()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	print("SHIPPING_SLIP checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
