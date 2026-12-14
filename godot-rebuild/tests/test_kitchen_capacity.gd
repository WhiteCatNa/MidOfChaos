extends "coast_journey.gd"
## All 24 cells are occupied through real day-one chores. No capacity
## shortcut: the result must actually fit after the transaction.
func used() -> int:
	var count := 0
	for row: Dictionary in snap().inventory:
		if row.count>0: count += 1
	return count

func scenario() -> void:
	if not await gather_harvest(): return
	if not check(used()==24,"full harvest basket"): return
	if not await go("home","home"): return
	if not check(walk(place("stove")).kind==7,"walk to stove"): return
	await key(KEY_E)
	if not check(game.ui.modal_kind()=="cook","stove opens with a full basket"): return
	var page = game.ui._kitchen
	var before := snap()
	await key(KEY_TAB)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	check(page.selected==3 and page.submit.disabled and "满" in page.status.text,"no room for first tea")
	await key(KEY_ENTER)
	check(not game.bridge.cook(3).ok and before.inventory==snap().inventory,"tea failure atomic")
	var plan: Dictionary = page.book[17]
	print("MILK ",plan.ingredients," available=",plan.available," reason=",plan.reason)
	check(not plan.available and "满" in plan.reason,"spending one of two milk does not free its slot")
	check(not game.bridge.cook(17).ok and before.inventory==snap().inventory,"milk and grades intact")
	await key(KEY_RIGHT)
	await key(KEY_HOME)
	await key(KEY_RIGHT)
	check(page.selected==6 and not page.submit.disabled,"wine will stack")
	await key(KEY_ENTER)
	check(snap().inventory[3].count==before.inventory[3].count+1 and used()==24,"existing stack without extra cell")
	await key(KEY_DOWN)
	check(page.selected==7 and not page.submit.disabled,"consuming the last egg will free one cell")
	await create_timer(0.33).timeout
	await key(KEY_ENTER)
	check(page.confirming and snap().inventory[12].name=="鸡蛋","first press spares the egg")
	await create_timer(0.33).timeout
	await key(KEY_ENTER)
	check(used()==24 and snap().inventory[12].name=="煎蛋","last egg frees the only destination")
	check(snap().inventory.slice(13,24)==before.inventory.slice(13,24),"other grades and harvest unchanged")
	await key(KEY_ESCAPE)
