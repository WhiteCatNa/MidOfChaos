extends "coast_journey.gd"
## Hold one piece of seaweed overnight, ship another. The two sales
## dates must diverge. Transferring it to the box and back is not a wash.
func check_label(item: Dictionary, expected: String) -> void:
	var widgets: Dictionary = game.ui._bag_detail_widgets
	check(expected in widgets.quality.text, "selected date " + expected)
	check(("明天约 %d 金" % item.kept_value) in widgets.fresh.text, "kept price")
	var tile: Button = game.ui._bag_cells[4]
	var stamp: Label = tile.get_node("CatchDate")
	check(stamp.visible and stamp.text == expected and expected in tile.tooltip_text, "slot and tooltip agree")
	check(not game.ui._bag_cells[3].get_node("CatchDate").visible, "no date on bottled wine")
	check("明天" not in game.ui._bag_cells[3].tooltip_text, "no aging message for wine")

func scenario() -> void:
	var day0 := snap()
	var held: Dictionary = day0.inventory[4]
	if not check(held.name == "海藻" and held.count == 2 and held.catch_age == 0, "two fresh seaweeds"): return
	check(held.value > held.kept_value and held.kept_value > 0, "discount for holding")
	check(not day0.inventory[3].has("catch_age") and not day0.inventory[3].has("kept_value"), "wine cannot age in the bag")
	await key(KEY_TAB)
	if not check(game.ui.modal_kind() == "bag", "inspect basket"): return
	await click(game.ui._bag_cells[4])
	check_label(held,"今天")
	await key(KEY_ESCAPE)
	walk(place("shipping"))
	await key(KEY_B)
	if not check(game.ui.modal_kind() == "shipping_book", "open shipping book"): return
	var book: Variant = game.ui._shipping_book
	await click(book.cells[0][4])
	check("今天" in book.detail.text and "每件 %d 金" % held.value in book.detail.text, "book shows today's quote")
	await key(KEY_ENTER)
	check(book.sides[1][0].catch_age == 0 and book.sides[1][0].kept_value == held.kept_value, "same date after stowing")
	await click(book.cells[1][0])
	check(book.cells[1][0].get_node("CatchDate").visible and "今天" in book.detail.text, "bin shows date")
	await key(KEY_ENTER)
	check(snap().inventory == day0.inventory and book.data.estimate == 0, "take back is neutral")
	await click(book.cells[0][4])
	await key(KEY_ENTER)
	check(book.data.estimate == held.value and snap().inventory[4].count == 1, "leave half for tomorrow")
	await key(KEY_ESCAPE)
	check(game.bridge.save_game().ok and game.bridge.load_game().ok, "normal save round trip")
	game._refresh()
	if not await night(): return
	var day1 := snap()
	var second: Dictionary = day1.inventory[4]
	check(day1.last_bin_settlement.total_earned == held.value and day1.money == day0.money + held.value, "box settles at yesterday's quote")
	check(second.value == held.kept_value and second.catch_age == 1 and second.day == held.day, "held piece ages one day")
	await key(KEY_TAB)
	await click(game.ui._bag_cells[4])
	check_label(second,"昨天")
	await key(KEY_ESCAPE)
	if not await night(): return
	var day2 := snap()
	var third: Dictionary = day2.inventory[4]
	check(third.value == second.kept_value and third.catch_age == 2 and third.zhen_sale_status == "not_fresh", "no longer fresh")
	await key(KEY_TAB)
	await click(game.ui._bag_cells[4])
	check_label(third,"2天前")
	check("已过鲜货收购期" in game.ui._bag_detail_widgets.fresh.text, "aged handling")
	await key(KEY_ESCAPE)
	walk(place("shipping"))
	await key(KEY_B)
	book = game.ui._shipping_book
	await click(book.cells[0][4])
	await key(KEY_ENTER)
	check(book.data.estimate == third.value and book.sides[1][0].catch_age == 2, "box still accepts it")
	await key(KEY_ESCAPE)
	if not await night(): return
	check(snap().money == day0.money + held.value + third.value, "two real settlements")
	print("CATCH_DATES same_stack=",held.value," kept=",second.value," later=",third.value," balance=",snap().money)
