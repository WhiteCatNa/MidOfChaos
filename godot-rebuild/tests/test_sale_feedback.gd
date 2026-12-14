extends SceneTree
## Legal Core-generated save fixtures test Bridge projection and transactions.
## This is not normal-input gameplay, a window test, or a packaged-app claim.
var checks := 0
var failures := 0
func tap(key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
func main_fixture_inputs(folder: String) -> void:
	for name: String in ["accepted", "capped"]:
		var scene: PackedScene = load("res://Main.tscn")
		var game = scene.instantiate()
		game.save_path_override = folder.path_join(name + ".txt")
		root.add_child(game)
		game.set_physics_process(false)
		check(game.bridge.has_method("sleep_preview"), "Integrated Main has real M2 sleep API")
		check(game.ui.progress_guard_kind() == "startup", name + " fixture opens protected startup")
		await tap(KEY_L)
		check(game.ui.progress_guard_kind().is_empty(), name + " real L continues isolated fixture")
		await tap(KEY_E)
		check(game.ui._modal == "trade", name + " real E opens counter UI")
		var before: Dictionary = game.bridge.snapshot()
		await tap(KEY_1)
		var result: Dictionary = game.ui._trade_result
		check(result.get("kind") == "trade_result", name + " Main dispatches typed transaction to UI")
		check(result.get("sale_status") == ("sold" if name == "accepted" else "balance_limit"), name + " UI receives actual outcome")
		check(game.ui._trade_summary.text.contains(str(result.get("message", "MISSING"))), name + " Full original result is retained in trade panel")
		if name == "capped": check(JSON.stringify(game.bridge.snapshot()) == JSON.stringify(before), "Actual Main balance rejection retains full world")
		var held_result: String = JSON.stringify(result)
		await tap(KEY_2)
		check(JSON.stringify(game.ui._trade_result) == held_result, name + " Disabled merchant hotkey leaves actual result intact")
		await tap(KEY_Q)
		check(game.ui.progress_guard_kind() == "quit", name + " Q opens progress protection over actual trade")
		await tap(KEY_ESCAPE)
		check(game.ui._modal == "trade" and game.ui.progress_guard_kind().is_empty(), name + " Cancel returns to actual trade")
		check(JSON.stringify(game.ui._trade_result) == held_result, name + " Cancel retains actual transaction result")
		# Match Main's real quit path without closing the test tree between
		# cases. A frame is not enough for a just-started menu sound.
		game.set_process(false)
		game._shutdown_audio()
		var deadline:=Time.get_ticks_usec()+500_000
		while Time.get_ticks_usec()<deadline:await process_frame
		game.free()
		await process_frame
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("SALE_BRIDGE_FAIL ", label)
func run() -> void:
	create_timer(45).timeout.connect(func() -> void: printerr("SALE_BRIDGE_FAIL bounded timeout"); quit(3))
	var folder := OS.get_environment("MOC_SALE_FIXTURE_DIR")
	if folder.is_empty() or not folder.is_absolute_path():
		quit(2)
		return
	for name: String in ["accepted", "not_fresh", "starfish", "sandworm", "specimen", "empty", "mixed", "capped"]:
		var bridge: Object = ClassDB.instantiate("TideGameBridge")
		bridge.set_save_path(folder.path_join(name + ".txt"))
		var loaded: Dictionary = bridge.load_game()
		check(loaded.get("ok", false), name + " legal Core save loads")
		if not loaded.get("ok", false):
			bridge = null
			continue
		var initial: Dictionary = bridge.snapshot()
		var row: Dictionary = initial.inventory[0]
		var expected := "not_bought" if name in ["starfish", "sandworm", "specimen"] else "empty" if name == "empty" else "not_fresh" if name == "not_fresh" else "accepted"
		check(row.get("zhen_sale_status", "") == expected, name + " typed item eligibility")
		check(not str(row.get("zhen_sale_text", "")).is_empty(), name + " Core explanatory text projected")
		if name in ["starfish", "sandworm", "specimen"]:
			check(row.fresh, name + " freshness still independent of buyer eligibility")
			check(not str(row.zhen_sale_text).contains("不新鲜"), name + " no false stale claim")
		check(not bridge.sell(0).get("ok", true), name + " remote transaction rejected")
		check(JSON.stringify(bridge.snapshot()) == JSON.stringify(initial), name + " remote rejection is read-only")
		check(bridge.interact().get("kind", "") == "trade", name + " real counter interaction opens trade")
		var before: Dictionary = bridge.snapshot()
		var sale: Dictionary = bridge.sell(0)
		var after: Dictionary = bridge.snapshot()
		var sold := name in ["accepted", "mixed"]
		check(bool(sale.get("ok", false)) == sold, name + " actual transaction success")
		check(sale.get("sold_count", -1) == (2 if sold else 0), name + " actual transferred quantity")
		var gained: int = int(row.value) * 2 if sold else 0
		check(int(sale.get("gained", -1)) == gained, name + " actual credited amount")
		check(int(after.money) - int(before.money) == gained, name + " balance delta matches report")
		if sold:
			check(int(after.inventory[0].count) == 0, name + " accepted stack removed")
			check(sale.get("sale_status") == "sold", name + " typed committed status")
		else:
			check(JSON.stringify(before) == JSON.stringify(after), name + " refusal preserves full snapshot")
			check(sale.get("sale_status") == ("balance_limit" if name == "capped" else "no_goods"), name + " typed batch refusal")
		if name == "mixed":
			check(sale.not_bought_count == 3 and sale.not_fresh_count == 4, "Mixed report keeps rejection reasons separate")
			check(after.inventory[1].count == 3 and after.inventory[2].count == 4, "Mixed rejected stacks retained")
		var again: Dictionary = bridge.sell(0)
		check(not again.get("ok", true) and int(again.get("gained", -1)) == 0, name + " repeat cannot earn again")
		check(JSON.stringify(bridge.snapshot()) == JSON.stringify(after), name + " repeated refusal preserves world")
		bridge = null
	if OS.get_environment("MOC_RUN_SALE_MAIN_UI") == "1":
		await main_fixture_inputs(folder)
	print("SALE_BRIDGE checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
