extends "coast_journey.gd"
## Walk to the visiting cart, check all three offers, then buy and use a
## barbed hook at the pier in a real new game.
const Pier := preload("fishing_route.gd")

func scenario() -> void:
	for d: int in 4:
		if not await night(): return
	if not check(walk(place("cart")).title == "货郎担", "find visiting merchant"): return
	await key(KEY_E)
	if not check(game.ui.modal_kind()=="seeds", "seed default"): return
	var seed_caption: String = game.ui._modal_caption.text
	await key(KEY_2)
	if not check(game.ui._supply_tab_active and game.ui._supply_buttons.size()==3, "three real offers"): return
	check("20%" in game.ui._modal_caption.text and "精钩" in game.ui._modal_caption.text, "wear and priority before purchase")
	check("4 个百分点" in game.ui._supply_labels[0].text, "barbed cost visible")
	check("脱框" in game.ui._supply_labels[2].text, "bait benefit visible")
	for id: int in 3:
		var label: Label = game.ui._supply_labels[id]
		check(label.get_line_count()==2 and label.get_visible_line_count()>=2, "both lines visible")
		check(label.get_global_rect().end.y < game.ui._supply_message_scroll.get_global_rect().position.y, "clear message")
		check(label.get_global_rect().end.x < game.ui._supply_buttons[id].get_global_rect().position.x, "clear purchase button")
	await key(KEY_1)
	check(game.ui._modal_caption.text == seed_caption, "seed advice restored")
	await key(KEY_2)
	var before := snap()
	await click(game.ui._supply_buttons[0])
	check(snap().money == before.money-40, "bought one barbed hook")
	await key(KEY_ESCAPE)
	if not check(walk(Pier.standing(game.bridge)).get("is_fishing_precast_target",false), "reach pier"): return
	check("16个百分点" in game.ui._precast_effect.text, "preview reports the actual combination")
	await key(KEY_E)
	if not check(game._fish_active,"hooked cast opened"): return
	var live: Dictionary = game.bridge.fishing_data()
	check(is_equal_approx(live.bait_loss_per_second,.16) and "16个百分点" in game.ui._fish_detail.text, "loss matches numbers")
	check("本竿：倒钩" in game.ui._fish_detail.text, "equipped hook")
	for i: int in 600:
		var d: Dictionary = game.bridge.fishing_data()
		if not d.active: break
		var gap: float = d.fish_center-d.bar_center
		var r: Dictionary = game.bridge.fishing_step(d.session_id,0 if absf(gap)<.02 else (1 if gap>0 else -1),1./60.)
		game._fish_publish(r)
		if r.code!="caught": continue
		if not check(r.get("hook_used")=="倒钩" and r.get("hook_remaining") is int, "charged hook on receipt"): return
		var left := 0
		for entry: Dictionary in r.state.hooks:
			if entry.name=="倒钩": left+=int(entry.count)
		check(left==r.hook_remaining and r.hook_broke==(left==0), "settlement matches inventory")
		check(is_equal_approx(r.state.bait_loss_per_second,.16), "settled cast keeps its original rate")
		var receipt: String = game.ui._fish_result_text.text
		check(("倒钩损坏 1 只" if r.hook_broke else "倒钩完好") in receipt, "clear wear feedback")
		check(("12个百分点" if r.hook_broke else "16个百分点") in r.state.prepared_bait_effect_text, "next cast updated")
		print("PASSIVE_HOOK ",snap().clock," wear=",r.hook_broke," left=",left)
		return
	check(false,"land an actual catch")
