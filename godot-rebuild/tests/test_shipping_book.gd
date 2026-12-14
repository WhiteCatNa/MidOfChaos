extends "coast_journey.gd"
## Both screens are driven through player controls. Only the rejection cases
## use bridge calls directly, never save editing or a position/time override.

func page() -> Variant:
	return game.ui._shipping_book

func guards() -> void:
	var before := snap()
	var b: Dictionary = game.bridge.shipping_book()
	var stale: int = b.token
	b = game.bridge.shipping_book()
	check(not game.bridge.transfer_shipping(stale, false, 3, 1).ok, "old revision rejected")
	check(not game.bridge.transfer_shipping(b.token, true, 0, 1).ok, "empty bin refused")
	for bad: Array in [[true,-1,1],[true,12,1],[false,24,1],[false,3,0],[false,3,-1],[false,3,3],[false,3,4294967297],[false,4294967299,1]]:
		b = game.bridge.shipping_book()
		check(not game.bridge.transfer_shipping(b.token, bad[0], bad[1], bad[2]).ok, "bad request " + str(bad))
		check(not game.bridge.transfer_shipping(b.token, false, 3, 1).ok, "invalidated request")
	b = game.bridge.shipping_book()
	game.bridge.close_interaction()
	check(not game.bridge.transfer_shipping(b.token, false, 3, 1).ok, "closed book cannot debit")
	b = game.bridge.shipping_book()
	game.bridge.select_hotbar(1)
	game.bridge.select_hotbar(3)
	check(not game.bridge.transfer_shipping(b.token, false, 3, 1).ok, "slot change cancels")
	b = game.bridge.shipping_book()
	check(game.bridge.save_game().ok and game.bridge.load_game().ok, "reload at box")
	check(not game.bridge.transfer_shipping(b.token, false, 3, 1).ok, "reload cancels old book")
	b = game.bridge.shipping_book()
	game.bridge.move(Vector2.RIGHT, 0.05)
	check(not game.bridge.transfer_shipping(b.token, false, 3, 1).ok, "walk away cancels")
	check(before.inventory == snap().inventory and before.money == snap().money and snap().shipping_count == 0, "all rejected transfers are atomic")
	walk(place("shipping"))

func keyboard_and_mouse() -> void:
	check(not game.bridge.shipping_book().ok, "cannot open at a distance")
	game.bridge.select_hotbar(3)
	walk(place("shipping"))
	guards()
	check(game.ui._shipping_hint.is_visible_in_tree() and "B 理货" in game.ui._shipping_hint.text and "0 / 12" in game.ui._shipping_hint.text, "discoverable action and capacity")
	await process_frame
	check(game.ui._prompt_text.get_visible_line_count() > 0 and game.ui._shipping_hint.get_visible_line_count() > 0, "both lines fully drawn")
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "shipping", "E opens stack slip"): return
	var slip: int = game.ui._shipping_slip.token
	await key(KEY_B)
	if not check(game.ui.modal_kind() == "shipping_book", "B switches to book"): return
	check(not game.bridge.confirm_shipping(slip, 1).ok, "old slip cannot move a book item")
	var b: Variant = page()
	check(b.sides[0].size() == 24 and b.sides[1].size() == 12 and b.cursor[0] == 3, "real container sizes and current selection")
	var token: int = b.data.token
	await key(KEY_E)
	await key(KEY_SPACE)
	check(snap().shipping_count == 0, "E and Space do not submit")
	await key(KEY_EQUAL)
	await key(KEY_EQUAL)
	check(b.quantity == 2 and "120" in b.change.text, "preview matches maximum")
	await key(KEY_MINUS)
	check(b.quantity == 1, "one fewer")
	await key(KEY_END)
	await key(KEY_ENTER)
	check(snap().shipping_used == 1 and snap().shipping_count == 2 and b.data.estimate == 120, "two bottles in one slot")
	check(not game.bridge.transfer_shipping(token, true, 0, 1).ok, "receipt cannot be replayed")
	await key(KEY_ENTER)
	check(snap().shipping_count == 2, "repeating Enter harmless")
	await key(KEY_TAB)
	check(b.side == 1 and b.cursor[1] == 0 and "减少" in b.change.text, "switch to bin")
	await key(KEY_HOME)
	await key(KEY_ENTER)
	check(snap().inventory[3].count == 1 and snap().shipping_count == 1 and b.data.estimate == 60, "single recovery")
	await key(KEY_ENTER)
	check(snap().shipping_count == 1 and snap().money == 86, "no double recovery or advance credit")
	await key(KEY_ESCAPE)
	if not check(not game.ui.is_modal_open(), "Esc closes book"): return
	await click(game.ui._prompt)
	if not check(game.ui.modal_kind() == "shipping_book", "pointer opens at prompt"): return
	b = page()
	await click(b.cells[1][0])
	await click(b.submit)
	check(snap().shipping_count == 0 and snap().inventory[3].count == 2 and b.data.estimate == 0, "pointer recovery")
	await click(b.cells[0][4])
	await click(b.all)
	await click(b.submit)
	check(snap().shipping_used == 1 and b.data.estimate == 8, "pointer packs both seaweeds")
	await click(b.cells[1][0])
	await click(b.more)
	await click(b.submit)
	check(snap().inventory[4].count == 2 and b.data.estimate == 0, "pointer returns both")
	await click(b.back)
	check(not game.ui.is_modal_open(), "pointer closes book")

func harvest_route() -> void:
	var starter: Array = snap().inventory.slice(0, 12)
	# After a full day-one harvest all 24 basket slots are occupied.
	if not await gather_harvest(): return
	walk(place("shipping"))
	await key(KEY_B)
	if not check(game.ui.modal_kind() == "shipping_book", "inspect at harvest"): return
	var b: Variant = page()
	var packed := 0
	for i: int in range(12, 24):
		var row: Dictionary = b.sides[0][i]
		if not check(row.count > 0, "full basket slot %d" % i): return
		packed += row.count * row.value
		await click(b.cells[0][i])
		await key(KEY_END)
		await key(KEY_ENTER)
		check(snap().hotbar == 3 and b.data.estimate == packed, "ship directly without swapping " + row.name)
	check(snap().shipping_used == 12 and snap().shipping_count == 14 and packed == 317, "twelve slots with fourteen pieces")
	check(starter == snap().inventory.slice(0, 12), "all starter supplies untouched")
	await key(KEY_4)
	check(b.submit.disabled and "满" in b.detail.text, "full box explains recovery")
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "shipping_book", "full box routes into book"): return
	b = page()
	var egg: Dictionary = b.sides[1][0]
	await key(KEY_TAB)
	await key(KEY_ENTER)
	check(snap().shipping_used == 11 and b.data.estimate == 317 - egg.value, "slot freed and bill changed")
	await key(KEY_4)
	await key(KEY_ENTER)
	var expected: int = 317 - egg.value + 60
	check(b.data.estimate == expected and snap().shipping_used == 12, "wine replaces egg")
	await key(KEY_4)
	await key(KEY_ENTER)
	check(snap().shipping_used == 12 and b.data.estimate == expected + 60, "compatible stack still fits")
	await key(KEY_TAB)
	await key(KEY_ENTER)
	check(snap().inventory[3].count == 1 and b.data.estimate == expected, "keep one bottle")
	await key(KEY_B)
	check(game.bridge.save_game().ok and game.bridge.load_game().ok, "save full bin and returned egg")
	game._refresh()
	if not await night(): return
	var after := snap()
	check(after.last_bin_settlement.total_earned == expected and after.money == 86 + expected, "next-day match")
	check(after.shipping_used == 0 and after.shipping_count == 0 and after.inventory[3].count == 1, "box cleared, held bottle remains")
	check(after.inventory[12].id == egg.id and after.inventory[12].count == 1, "recovered egg remains")
	print("BOOK_SETTLEMENT expected=", expected, " received=", after.last_bin_settlement.total_earned, " balance=", after.money)
	if not await night(): return
	check(snap().money == after.money and snap().last_bin_settlement.total_earned == 0, "no second settlement")

func scenario() -> void:
	await keyboard_and_mouse()
	if not failures: await harvest_route()
