extends "test_fishing_main.gd"
## Main refresh regression using real Main/UI/Bridge at the supplied source/ABI.
## Does not simulate a catch or claim to validate future precast fields or artwork.

func verify_modal_close_refresh(blocked: bool) -> void:
	game._session_started = not blocked
	game._window_focused = true
	game.ui.open_bag()
	game._physics_process(0.0)
	check(game._was_modal, "Main observes the open bag")
	game.ui.close_modal()
	game._refresh_time = 0.0
	# A stale presentation snapshot reproduces the old delayed-refresh bug.
	game.state = game.state.duplicate(true)
	game.state["precast_refresh_test_sentinel"] = true
	var before := fingerprint()
	game._physics_process(0.0)
	check(not game.state.has("precast_refresh_test_sentinel"), "closing bag refreshes on the first physics step, blocked=" + str(blocked))
	check(game.state == game.bridge.snapshot(), "Main publishes the current complete snapshot, blocked=" + str(blocked))
	check(not game._was_modal and is_zero_approx(game._refresh_time), "close is observed and periodic timer resets, blocked=" + str(blocked))
	check(fingerprint() == before, "zero-delta close and refresh preserve world snapshot, blocked=" + str(blocked))

func run() -> void:
	create_timer(90).timeout.connect(func() -> void:
		printerr("FISHING_PRECAST_MAIN_FAIL timeout")
		quit(3))
	directory = OS.get_environment("MOC_PRECAST_MAIN_DIR")
	if not directory.is_absolute_path():
		printerr("FISHING_PRECAST_MAIN_FAIL expected absolute isolated directory")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	verify_modal_close_refresh(false)
	verify_modal_close_refresh(true)
	game.ui.open_bag()
	game._physics_process(0.0)
	game.ui.close_modal()
	game._refresh_time = 0.02
	game._refresh()
	check(not game._was_modal and is_zero_approx(game._refresh_time), "command refresh consumes close transition before next physics step")
	print("FISHING_PRECAST_MAIN checks=", checks, " failures=", failures, " scope=modal_refresh_only")
	await destroy_game()
	quit(1 if failures else 0)
