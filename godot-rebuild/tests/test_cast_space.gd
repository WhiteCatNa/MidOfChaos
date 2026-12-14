extends "coast_journey.gd"
## Get a full basket on a normal morning, then exercise both deliberate
## risk and a no-loss route back to the box. No edits to the player/save.
const Route := preload("fishing_route.gd")

func room() -> int:
	var n := 0
	for row: Dictionary in snap().inventory:
		if row.count == 0: n += 1
	return n

func invalidated() -> void:
	var before := snap()
	var a: Dictionary = game.bridge.interact_player()
	if not check(a.get("kind") == "cast_space" and a.get("space") == 0 and a.get("cost") == 8.0, "full basket and current stamina cost"): return
	check(not a.has("fish_id") and not a.has("awards") and not a.has("fish_name"), "no preview of fish or loot")
	var b: Dictionary = game.bridge.interact_player()
	check(not game.bridge.confirm_cast(a.token).ok, "superseded cast")
	game.bridge.close_interaction()
	check(not game.bridge.confirm_cast(b.token).ok, "closed slip")
	b = game.bridge.interact_player()
	game.bridge.select_hotbar(2)
	game.bridge.select_hotbar(int(before.hotbar))
	check(not game.bridge.confirm_cast(b.token).ok, "changing and restoring a slot")
	b = game.bridge.interact_player()
	check(game.bridge.save_game().ok and game.bridge.load_game().ok, "reload where the warning was shown")
	check(not game.bridge.confirm_cast(b.token).ok, "pre-load warning")
	check(before.stamina == snap().stamina and before.inventory == snap().inventory, "rejected attempts do not spend")
	game._refresh()

func consent() -> void:
	for mouse: bool in [true, false]:
		var before := snap()
		await key(KEY_E)
		if not check(game.ui.modal_kind() == "cast_space", "risk needs consent"): return
		if mouse:
			await click(game.ui._cast_controls.back())
		else:
			await key(KEY_LEFT)
			await key(KEY_ENTER)
		if not check(game.ui.modal_kind() == "fishing" and game._fish_active, "deliberate opt in"): return
		check(snap().stamina == before.stamina - 8 and snap().inventory == before.inventory, "charged once on consent")
		await key(KEY_ESCAPE)
		check(game.ui.modal_kind() == "fishing_result" and not game._fish_active, "cancel an active cast")
		await key(KEY_ESCAPE)
	var a: Dictionary = game.bridge.interact_player()
	var result: Dictionary = game.bridge.confirm_cast(a.token)
	if not check(result.get("code") == "active", "explicit choice reaches the real session"): return
	var charged := snap()
	check(not game.bridge.confirm_cast(a.token).ok and charged.stamina == snap().stamina, "no second charge")
	game.bridge.fishing_cancel(result.session_id)

func depart() -> bool:
	var before := snap()
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "cast_space", "space reminder before casting"): return false
	check(game.ui._cast_controls.size() == 4 and game.ui._cast_controls[0].has_focus(), "safe default")
	await key(KEY_E)
	await key(KEY_SPACE)
	check(game.ui.modal_kind() == "cast_space" and not game._fish_active, "repeating interaction does not cast")
	await key(KEY_ESCAPE)
	check(not game.ui.is_modal_open() and not game._fish_active, "Esc leaves water alone")
	await key(KEY_E)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(game.ui.modal_kind() == "bag", "inspect the basket")
	await key(KEY_ESCAPE)
	check(not game.ui.is_modal_open(), "basket closed")
	await key(KEY_E)
	await key(KEY_ENTER)
	check(not game.ui.is_modal_open(), "Enter on return does not spend")
	check(before.inventory == snap().inventory and before.stamina == snap().stamina and before.clock == snap().clock, "time, stamina and items preserved")
	await key(KEY_E)
	await key(KEY_B)
	if not check(not game.ui.is_modal_open() and not game.route.is_empty(), "B routes to bin"): return false
	for k: int in 800:
		if game.route.is_empty(): break
		game._physics_process(1.0/30.0)
	if not check(snap().prompt.kind == 21 and game.route.is_empty(), "arrive at box on foot"): return false
	check(before.inventory == snap().inventory and before.stamina == snap().stamina and snap().shipping_count == 0, "travel never ships for you")
	await key(KEY_B)
	if not check(game.ui.modal_kind() == "shipping_book", "open real ledger"): return false
	var book = game.ui._shipping_book
	for i: int in range(12, 24):
		if book.sides[0][i].limit < book.sides[0][i].count: continue
		await click(book.cells[0][i])
		await key(KEY_END)
		await key(KEY_ENTER)
		if room() == 3: break
	check(room() == 3 and snap().shipping_count >= 3, "choose three stacks by hand")
	await key(KEY_ESCAPE)
	return true

func bait_boundary(point: Vector2) -> void:
	# With only two slots free, the last bait qualifies as a third only
	# if it really is the one in hand. Check a stack of two as well.
	var slot := -1
	for i: int in 24:
		if snap().inventory[i].name == "鱼饵": slot = i
	if not check(slot >= 0 and snap().inventory[slot].count == 6, "starting bait stack"): return
	walk(place("shipping"))
	await key(KEY_B)
	if not check(game.ui.modal_kind() == "shipping_book", "reopen the ledger"): return
	var book = game.ui._shipping_book
	await click(book.cells[1][0])
	await key(KEY_END)
	await key(KEY_ENTER)
	await click(book.cells[0][slot])
	await key(KEY_END)
	await key(KEY_MINUS)
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	if not check(room() == 2 and snap().inventory[slot].count == 1, "put aside five of six bait and take one stack back"): return
	game.bridge.select_hotbar(1)
	walk(point)
	var a: Dictionary = game.bridge.interact_player()
	if not check(a.get("kind") == "cast_space" and not a.frees_bait_slot and a.space == 2, "unselected bait cannot free a slot"): return
	if not check(slot >= 0 and game.bridge.swap_slot(slot).ok, "hold the only bait"): return
	check(not game.bridge.confirm_cast(a.token).ok, "swap invalidates old choice")
	game._refresh()
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "fishing" and game._fish_active, "consuming the last bait makes room"): return
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(room() == 2 and snap().inventory[snap().hotbar].count == 1, "cancelled cast leaves bait")
	walk(place("shipping"))
	await key(KEY_B)
	book = game.ui._shipping_book
	for i: int in 12:
		if book.sides[1][i].get("name") != "鱼饵": continue
		await click(book.cells[1][i])
		await key(KEY_ENTER)
		break
	await key(KEY_ESCAPE)
	if not check(snap().inventory[slot].count == 2, "take back one bait"): return
	walk(point)
	a = game.bridge.interact_player()
	check(room() == 2 and a.get("kind") == "cast_space" and not a.frees_bait_slot, "two bait do not free a cell")
	game.bridge.close_interaction()

func scenario() -> void:
	if not await gather_harvest(): return
	if not check(room() == 0, "day-one harvest is full"): return
	var point := Route.standing(game.bridge)
	if not check(walk(point).is_fishing_precast_target, "reach pier"): return
	invalidated()
	await consent()
	if not await depart(): return
	if not check(walk(point).is_fishing_precast_target, "walk back to pier"): return
	var before := snap()
	await key(KEY_E)
	if not check(game._fish_active and game.ui.modal_kind() == "fishing", "three free cells cast directly"): return
	check(snap().stamina == before.stamina - 8 and snap().inventory == before.inventory, "exactly one cast cost")
	print("CAST_SPACE ",snap().clock," free=",room()," shipped=",snap().shipping_count," stamina=",snap().stamina)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await bait_boundary(point)
