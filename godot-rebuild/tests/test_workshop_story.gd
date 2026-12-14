extends "coast_journey.gd"
## Start with 86 gold. Keep every starter supply, pay for timber and a
## greenhouse with livestock and orchard proceeds, grow a summer melon in spring.

func order(station: String, submit: bool, enabled: bool) -> bool:
	var before := snap()
	if not check(walk(place(station)).kind == 47, "workshop action"): return false
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "workshop", "workshop form"): return false
	var buttons: Array = game.ui._workshop_controls
	check(buttons.size() > 1 and (not buttons[1].disabled) == enabled, "affordability")
	if submit: await key(KEY_RIGHT)
	await key(KEY_ENTER)
	if not check(game.ui.modal_kind().is_empty(), "returned to shop"): return false
	if not submit or not enabled:
		check(before.inventory == snap().inventory and before.money == snap().money and before.has_greenhouse == snap().has_greenhouse, "no unintended charge")
	return true

func guard_checks() -> void:
	walk(place("wood_pile"))
	var before := snap()
	var slip: Dictionary = game.bridge.interact_player()
	check(slip.action == "wood" and slip.unit_price == 12 and slip.wood == 40, "timber quote")
	game.bridge.close_interaction()
	check(not game.bridge.confirm_workshop(slip.token, 1).ok, "cancelled order")
	for amount: int in [-1, 0, 2, 10, 4294967297]:
		slip = game.bridge.interact_player()
		check(not game.bridge.confirm_workshop(slip.token, amount).ok, "invalid or unaffordable timber")
		check(not game.bridge.confirm_workshop(slip.token, 1).ok, "no replay")
	slip = game.bridge.interact_player()
	walk(place("carpenter_desk"))
	check(not game.bridge.confirm_workshop(slip.token, 1).ok, "moved away")
	slip = game.bridge.interact_player()
	check(not game.bridge.confirm_workshop(slip.token, 1).ok, "insufficient cash for building")
	check(before.money == snap().money and before.inventory == snap().inventory, "all guards preserve resources")

func gather_and_ship() -> int:
	if not await gather_harvest(): return 0
	walk(place("shipping"))
	var total := 0
	for index: int in range(12, snap().inventory.size()):
		var item: Dictionary = snap().inventory[index]
		if item.count <= 0 or item.value <= 0: continue
		game.bridge.select_hotbar(0)
		check(game.bridge.swap_slot(index).ok, "hold " + item.name)
		var sale: Dictionary = game.bridge.interact_player()
		if sale.get("kind") == "shipping":
			sale = game.bridge.confirm_shipping(sale.token, item.count)
		check(sale.ok, "ship " + item.name)
		total += item.value * item.count
		check(game.bridge.swap_slot(index).ok, "restore starter")
	return total

func scenario() -> void:
	if not await go("carpenter", "carpenter"): return
	guard_checks()
	if not await order("carpenter_desk", true, false): return
	if not await order("wood_pile", false, true): return
	if not await order("wood_pile", true, true): return
	check(snap().money == 74, "bought exactly one log")
	if not await back(): return
	var starter: Array = snap().inventory.slice(0, 12)
	var earned := await gather_and_ship()
	if not check(earned == 317 and snap().inventory.slice(0, 12) == starter, "earned without selling starter supplies"): return
	if not await night(): return
	var balance := int(snap().money)
	check(balance == 74 + earned, "exact overnight earnings")
	if not await go("carpenter", "carpenter"): return
	if not await order("carpenter_desk", false, true): return
	var quote: Dictionary = game.bridge.interact_player()
	if not check(game.bridge.save_game().ok, "save in workshop"): return
	if not check(game.bridge.load_game().ok and snap().scene_key == "carpenter", "load workshop"): return
	check(not game.bridge.confirm_workshop(quote.token, 1).ok, "reload invalidates slip")
	game._refresh()
	if not await order("carpenter_desk", true, true): return
	if not check(snap().has_greenhouse and snap().money == balance - 350, "built once"): return
	var finished: Dictionary = game.bridge.interact_player()
	check(finished.action == "built" and finished.wood == 1, "spent exactly 40 logs")
	check(not game.bridge.confirm_workshop(finished.token, 1).ok, "no unexpected purchase")
	if not await back() or not await go("greenhouse", "greenhouse"): return
	var tile: Vector2 = snap().greenhouse_farm[0].pos
	walk(tile)
	await key(KEY_7)
	for i: int in 3:
		if snap().greenhouse_farm[0].watered and snap().greenhouse_farm[0].crop != 0: break
		await key(KEY_E)
	if not check(snap().greenhouse_farm[0].crop == 2, "summer melon planted in spring"): return
	check(game.bridge.save_game().ok, "save inside greenhouse")
	check(game.bridge.load_game().ok and snap().scene_key == "greenhouse" and snap().has_greenhouse and snap().greenhouse_farm[0].crop == 2, "building and crop survive load")
	game._refresh()
	for day: int in 10:
		var row: Dictionary = snap().greenhouse_farm[0]
		if row.ready:
			var before: Array = snap().inventory
			await key(KEY_E)
			check(snap().greenhouse_farm[0].crop == 0 and before != snap().inventory, "harvest into inventory")
			print("WORKSHOP_HARVEST ", snap().clock, " money=", snap().money, " earned=", earned)
			return
		if not row.watered: await key(KEY_E)
		if not await back() or not await night() or not await go("greenhouse", "greenhouse"): return
		walk(tile)
	check(false, "crop did not mature")
