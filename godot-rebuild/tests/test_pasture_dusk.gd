extends "coast_journey.gd"
## Follow a living target across the 18:00 changeover with actual Main ticks.
## A stale path must not drop us on a dark, empty patch of grass.
func scenario() -> void:
	walk(place("coop"))
	await key(KEY_H)
	await click(game.ui._animal_release)
	await key(KEY_ESCAPE)
	walk(place("quarry"))
	if not check(snap().husbandry.total_animals == 10,"herd visible before dusk"): return
	for cycle: int in 1000:
		if snap().minute>=1078: break
		for i: int in 6: game.bridge.tick(.05)
	for frame: int in 99:
		if snap().minute>=1079: break
		game.bridge.tick(.05)
	game._refresh()
	if not check(int(snap().minute) == 1079,"wait until 17:59"): return
	await key(KEY_H)
	var old: Dictionary = game.ui._animal_page.farm.next
	if not check(old.actual_pos.distance_to(snap().player)>300,"target is across the map"): return
	await click(game.ui._animal_next_stop)
	if not check(not game.route.is_empty() and not game._pending_click_interact,"start walking"): return
	var before := snap()
	for tick: int in 500:
		game._physics_process(.05)
		if snap().minute>=1080: break
	for i: int in 4: game._physics_process(.05)
	var after := snap()
	print("DUSK ",before.clock," -> ", after.clock," distance=",before.player.distance_to(after.player)," route_left=",game.route.size()," note=",game.ui._notice_text.text)
	check(after.husbandry.total_animals == 0, "herd back home")
	check(game.route.is_empty(), "avoid walking hundreds of units to empty grass")
	check("回棚" in game.ui._notice_text.text and old.name in game.ui._notice_text.text,"explain where the specific animal went")
	check(after.inventory==before.inventory and not game._pending_click_interact,"no remote action")
	walk(place("barn"))
	await key(KEY_H)
	check(game.ui.modal_kind()=="animals" and game.ui._animal_release.disabled and game.ui._animal_recall.disabled, "no opening or recall after sundown")
	check(game.ui._animal_page.farm.outside==0 and game.ui._animal_page.farm.pasture_kinds.is_empty(),"the picture matches the field at night")
	check(game.ui._pasture_book._where.text.contains("回棚"),"gate explains automatic return")
