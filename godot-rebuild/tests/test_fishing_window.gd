extends "coast_journey.gd"
## Start at dawn, walk to the pier, let time pass and use the same saved
## encounter twice. No changing species, position, time, or roll.
const Pier := preload("fishing_route.gd")

func scenario() -> void:
	if not check(walk(Pier.standing(game.bridge)).get("is_fishing_precast_target",false), "ocean pier"): return
	for i: int in 5000:
		if i%4 == 0 and snap().minute >= 1180: break
		game.bridge.tick(.05)
	game._refresh()
	if not check(game.bridge.save_game().ok, "save at dusk"): return
	var start := snap()
	await key(KEY_E)
	var initial: Dictionary = game.bridge.fishing_data()
	if not check(initial.active and initial.has("window_seconds"), "late school near cutoff"): return
	check(initial.window_seconds > 4.8 and initial.window_seconds <= 5.3, "last minute included")
	check("秒后游远" in game.ui._fish_status.text, "tells the player before steering")
	var prior: float = initial.window_seconds
	var short_notice := false
	for i: int in 400:
		game._physics_process(1./60.)
		var live: Dictionary = game.bridge.fishing_data()
		if not live.active: break
		if not check(live.has("window_seconds") and live.window_seconds <= prior, "decreasing time"): return
		prior = live.window_seconds
		if prior < 1.0 and "不到 1 秒" in game.ui._fish_status.text: short_notice = true
	var outcome: Dictionary = game.bridge.fishing_data()
	check(short_notice, "subsecond warning")
	check(outcome.code == "conditions_changed" and not outcome.has("window_seconds"), "scheduled end")
	if not check(game.ui.modal_kind() == "fishing_result", "a reason rather than a disappearing fish"): return
	check("时段" in game.ui._fish_result_text.text and "没消耗" in game.ui._fish_result_text.text, "time-specific receipt")
	check(snap().inventory == start.inventory and snap().stamina == start.stamina-8, "paid once, no bait or hook charged")
	await key(KEY_E)
	if not check(game.bridge.load_game().ok, "reload pier"): return
	for i: int in 90: game.bridge.tick(.05)
	game._refresh()
	var late := snap()
	await key(KEY_E)
	check(not game._fish_active and not game.ui.is_modal_open(), "decline a cast that cannot reach the haul mark in time")
	check("没扣体力" in game.ui._notice_text.text, "explain why")
	check(snap().stamina == late.stamina and snap().inventory == late.inventory, "no stamina, bait or tackle lost")
	print("FISH_WINDOW ",start.clock," to ",late.clock," left=",initial.window_seconds)
