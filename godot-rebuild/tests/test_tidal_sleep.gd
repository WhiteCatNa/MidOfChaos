extends "coast_journey.gd"
## Follow the tide notes on day one, then nap to low water on day two. A
## returning tide can be dry; it must still stop offering trips in good time.
const Notes := preload("res://TideNotes.gd")

func nap() -> bool:
	if not await go("home", "home"): return false
	walk(place("bed"))
	await key(KEY_E)
	if not check(game.ui.modal_kind() == "sleep", "sleep selection"): return false
	await key(KEY_2)
	if not check(snap().flats_walkable, "public low-tide sleep reached open flats"): return false
	return await back()

func note() -> Dictionary:
	return Notes.read(snap(), game.bridge.journal_data(), game.bridge)

func gather() -> bool:
	var next := note()
	if not check(next.target.has("pos") and "礁石" in next.target.label, "note offers stone"): return false
	var q := walk(next.target.pos)
	if not check(q.kind == 3 and q.verb == "翻开", "real dry reachable stone"): return false
	var before := snap()
	await key(KEY_E)
	if not check(snap().rocks[q.index].flipped and snap().stamina < before.stamina, "one forage"): return false
	var after := snap()
	check(note().action == "去放回礁石", "return takes priority over next trip")
	await key(KEY_E)
	check(not snap().rocks[q.index].flipped and snap().rocks[q.index].replaced and snap().rocks[q.index].looted, "returned")
	check(after.inventory == snap().inventory and after.stamina == snap().stamina, "no second cost or duplicate")
	return true

func scenario() -> void:
	if not await nap(): return
	for i: int in 8:
		if not await gather(): return
	check(Notes.returned(snap()) == 8 and note().action == "回外婆小屋", "day-one route complete")
	if not await night() or not await nap(): return
	var day_two := snap()
	if not check(day_two.day == 1 and Notes.rising(day_two) and Notes.early_rise(day_two), "just after measured trough"): return
	check(Notes.returned(day_two) == 0, "new day has stock")
	for r: Dictionary in day_two.rocks:
		check(not r.looted and not r.flipped and r.replaced, "early flood did not skip daily refresh")
	await key(KEY_T)
	if not check(game.ui.modal_kind() == "tide_notes", "tide letter"): return
	check("礁石" in game.ui._tide_actions[0].text and "近岸" in game.ui._tide_meta.text, "letter agrees with HUD")
	await key(KEY_ESCAPE)
	if not await gather(): return
	var after := snap()
	check(game.bridge.save_game().ok and game.bridge.load_game().ok, "save and reload on early flood")
	game._refresh()
	check(Notes.returned(snap()) == 1 and snap().inventory == after.inventory, "reload does not replenish")
	walk(place("home"))
	for step: int in 1500:
		game.bridge.tick(0.05)
		if step % 10 == 0 and not Notes.early_rise(snap()): break
	game._refresh()
	var edge := snap()
	check(Notes.rising(edge) and edge.flats_walkable and not Notes.ready(edge), "advice turns before closure")
	check(note().action == "回外婆小屋" and "回程" in game.ui._tide_meta.text, "stop recommending trips")
	check(Notes.returned(edge) == 1 and edge.ecology_percent == after.ecology_percent, "current day still stable")
	check(not Notes.ready({"flats_walkable":true, "tide_phase":"正在涨潮"}), "no permission from incomplete snapshot")
	check(not Notes.ready({"flats_walkable":true, "tide_phase":"正在涨潮", "tide_early_rise":true, "weather":"台风"}), "storm takes priority")
	print("TIDAL_NAP ", day_two.clock, " visited=", after.clock, " return=", edge.clock)
