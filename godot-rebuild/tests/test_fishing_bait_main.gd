extends "test_fishing_main.gd"
## Natural public-Bridge movement and real Main/UI commands, no item or clock injection.
func item_count(name: String) -> int:
	var n := 0
	for item: Dictionary in game.bridge.snapshot().inventory:
		if item.get("name") == name: n += int(item.get("count", 0))
	return n

func wait_day(target: int) -> bool:
	for i in range(100000):
		if i % 20 == 0 and int(game.bridge.snapshot().day) >= target: return true
		game.bridge.tick(0.05)
	return check(false, "normal world time reaches merchant day")

func finish() -> void:
	await destroy_game()
	print("FISHING_BAIT_MAIN checks=", checks, " failures=", failures, " directory=", directory)
	quit(1 if failures else 0)

func run() -> void:
	create_timer(180).timeout.connect(func() -> void: printerr("FISHING_BAIT_MAIN_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_BAIT_MAIN_DIR")
	if not directory.is_absolute_path(): printerr("FISHING_BAIT_MAIN_FAIL absolute directory required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	if not game.bridge.has_method("fishing_supply_offers") or not game.ui.has_method("show_fishing"):
		printerr("FISHING_BAIT_MAIN_FAIL matching v2 Bridge/UI required")
		await destroy_game()
		quit(2)
		return
	# Wait for the actual low tide and collect a sandworm through E.
	for i in range(10000):
		if i % 10 == 0 and bool(game.bridge.snapshot().flats_walkable): break
		game.bridge.tick(0.05)
	if not check(bool(game.bridge.snapshot().flats_walkable), "natural low tide arrives"):
		await finish(); return
	for pos: Vector2 in [Vector2(200,155), Vector2(230,150), Vector2(260,155)]:
		if not await walk(pos): await finish(); return
		if not check(game.bridge.query_at(game.bridge.snapshot().player).get("title") == "沙地", "actual sand interaction is available"):
			await finish(); return
		await tap(KEY_E)
		if item_count("沙虫") > 0: break
	if not check(item_count("沙虫") > 0, "normal sand action obtains sandworm"):
		await finish(); return
	if not await walk(place("home")): await finish(); return
	await tap(KEY_E)
	if not check(game.bridge.snapshot().scene_key == "home", "Main enters home"): await finish(); return
	if not await walk(place("craft")): await finish(); return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "craft", "real workbench opens craft UI"): await finish(); return
	var bait_button: Button = null
	for node in game.ui.find_children("*", "Button", true, false):
		if node is Button and node.text == "做 鱼饵": bait_button = node; break
	if not check(is_instance_valid(bait_button) and not bait_button.disabled, "actual craft UI offers enabled fish bait"):
		await finish(); return
	var worms_before := item_count("沙虫")
	var bait_before := item_count("鱼饵")
	bait_button.pressed.emit()
	await process_frame
	check(item_count("沙虫") == worms_before - 1 and item_count("鱼饵") == bait_before + 1, "S1 actual button exchanges one sandworm for one bait")
	await tap(KEY_ESCAPE)
	if not await walk(Vector2(80,88)): await finish(); return
	await tap(KEY_E)
	if not check(game.bridge.snapshot().scene_key == "overworld", "Main leaves home"): await finish(); return
	if not wait_day(4) or not await walk(place("cart")): await finish(); return
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "seeds", "actual merchant opens seed/supply panel"): await finish(); return
	var offers: Dictionary = game.bridge.call("fishing_supply_offers")
	check(offers.get("revision") == 2 and offers.get("available") == true and offers.get("offers", []).size() == 3, "actual revision 2 presents three offers")
	await tap(KEY_2)
	var bait_offer: Dictionary = {}
	for offer: Dictionary in offers.get("offers", []):
		if offer.get("name") == "鱼饵": bait_offer = offer
	if not check(not bait_offer.is_empty() and bait_offer.get("offer_id") == 2 and bait_offer.get("price") == 6 and bait_offer.get("can_buy"), "actual ordinary bait offer is available at Core price"):
		await finish(); return
	var bait_control: Button = game.ui._supply_buttons[int(bait_offer.offer_id)]
	var money_before: int = int(game.bridge.snapshot().money)
	bait_before = item_count("鱼饵")
	bait_control.pressed.emit()
	await process_frame
	check(item_count("鱼饵") == bait_before + 1 and int(game.bridge.snapshot().money) == money_before - int(bait_offer.price), "S4 actual UI purchase updates bait and money once")
	check(game.ui._supply_buttons[int(bait_offer.offer_id)] == bait_control and not game.ui._supply_result_message.is_empty(), "supply result refresh retains button")
	money_before = int(game.bridge.snapshot().money)
	bait_before = item_count("鱼饵")
	game.ui.command.emit("buy_fishing_supply", {"offer_id":2, "revision":1})
	check(int(game.bridge.snapshot().money) == money_before and item_count("鱼饵") == bait_before and not game.ui._supply_result_message.is_empty(), "stale v1 revision rejected without transaction")
	await tap(KEY_ESCAPE)
	game._command("save", {})
	check(FileAccess.file_exists(slot) and FileAccess.get_file_as_string(slot).begins_with("CHAOjian 12\nlayout_id 2\n"), "normal S12 save contains supplies")
	game._command("load", {})
	check(item_count("鱼饵") == bait_before, "crafted and purchased bait survives S11 reload")
	var bait_slot := -1
	for i in range(game.bridge.snapshot().inventory.size()):
		var item: Dictionary = game.bridge.snapshot().inventory[i]
		if item.get("name") == "鱼饵" and int(item.get("count", 0)) > 0: bait_slot = i; break
	if not check(bait_slot >= 0, "acquired ordinary bait is in inventory"): await finish(); return
	await tap(KEY_TAB)
	if not check(game.ui.modal_kind() == "bag", "real bag opens for bait selection"): await finish(); return
	game.ui._select_bag(bait_slot)
	game.ui._swap_button.pressed.emit()
	await process_frame
	await tap(KEY_TAB)
	var selected_slot: int = int(game.bridge.snapshot().hotbar)
	check(game.bridge.snapshot().inventory[selected_slot].get("name") == "鱼饵", "real bag action selects bait in hotbar")
	for i in range(12000):
		var minute: float = float(game.bridge.snapshot().minute)
		if minute >= 360 and minute < 660: break
		game.bridge.tick(0.05)
	if not await walk(preload("fishing_route.gd").standing(game.bridge)): await finish(); return
	await tap(KEY_E)
	if not check(game._fish_active and game.ui.modal_kind() == "fishing", "Main opens real cast using selected bait"): await finish(); return
	var cast: Dictionary = game.bridge.call("fishing_data")
	var token: int = int(cast.session_id)
	var selected_count: int = int(cast.bait_count)
	check(cast.bait_policy == "selected_hotbar_optional" and cast.bait_name == "鱼饵" and int(cast.bait_slot) == selected_slot, "Core reports the selected stack, not automatic bait preference")
	check(game.ui._fish_detail.text.contains(str(cast.bait_effect_text)), "UI presents Core's actual bait effect text")
	var before_restore: Dictionary = game.bridge.snapshot()
	var voice_before_restore: int = game._audio_director._voice_index
	game._command("save", {})
	game._command("load", {})
	var recovered: Dictionary = game.bridge.call("fishing_data")
	check(recovered.active and int(recovered.session_id) != token, "S11 active cast receives a fresh session token")
	check(recovered.bait_name == "鱼饵" and int(recovered.bait_slot) == selected_slot and int(recovered.bait_count) == selected_count, "S11 restores the exact selected bait stack")
	check(is_equal_approx(float(recovered.progress), float(cast.progress)) and game._audio_director._voice_index == voice_before_restore, "restoring cast preserves progress and does not replay cast audio")
	for key: String in ["minute", "stamina", "money", "inventory"]:
		check(JSON.stringify(game.bridge.snapshot().get(key)) == JSON.stringify(before_restore.get(key)), "active S11 recovery preserves " + key)
	token = int(recovered.session_id)
	var frozen := JSON.stringify(game.bridge.snapshot())
	game.ui.command.emit("swap", {"slot":selected_slot})
	check(JSON.stringify(game.bridge.snapshot()) == frozen and game._fish_active, "active cast rejects equipment change without advancing or mutation")
	var n := 0
	var current: Dictionary = cast
	while current.active and n < 4000:
		var gap: float = float(current.fish_center) - float(current.bar_center)
		var axis := 0 if absf(gap) < 0.02 else (1 if gap > 0.0 else -1)
		game.ui.command.emit("fishing_hold", {"session_id":token, "axis":axis})
		game._physics_process(0.025)
		current = game.bridge.call("fishing_data")
		n += 1
	check(not current.active and current.code == "caught" and game.ui.modal_kind() == "fishing_result", "real tracking auto-catches using selected bait")
	check(item_count("鱼饵") == bait_before - 1 and int(current.bait_count) == selected_count - 1, "catch consumes one from the selected stack and total inventory")
	check(game.ui._fish_result_text.text.contains("本竿鱼饵：鱼饵") and game.ui._fish_result_text.text.contains("下一竿预选"), "result presents current and next bait separately")
	await finish()
