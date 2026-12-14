extends "test_tidal_sleep.gd"
## Start with a real fruit, preserve the selected bait, then spend stamina
## on a single rock. No rigged inventory, damage or time of day.
func open_fruit(slot: int) -> bool:
	await key(KEY_TAB)
	if not check(game.ui.modal_kind() == "bag", "enter bag"): return false
	await click(game.ui._bag_cells[slot])
	return check(game.ui._selected == slot, "select fruit by mouse")

func scenario() -> void:
	var fruit_slot := -1
	for tree: Dictionary in snap().fruit_trees:
		if not tree.fruit_ready: continue
		if not check(walk(tree.pos).kind == 41, "orchard on the normal route"): return
		await key(KEY_E)
		for i: int in snap().inventory.size():
			var row: Dictionary = snap().inventory[i]
			if row.name == "时鲜果" and row.count > 0: fruit_slot = i
		if fruit_slot >= 0: break
	if not check(fruit_slot >= 9, "fresh fruit in the back of the bag"): return
	var full := snap()
	if not await open_fruit(fruit_slot): return
	var detail: Dictionary = game.ui._bag_detail_widgets
	check(detail.hero_icon.texture != null and detail.category.text == "时令蔬果", "picture and category")
	check("力气 18" in detail.growing.text and "气血 9" in detail.growing.text, "potential points")
	check(detail.eat_btn.disabled and "力气与气血已满" in detail.cap.text, "no effect at full health")
	await key(KEY_F)
	check(snap().inventory == full.inventory and snap().hotbar == full.hotbar and snap().stamina == full.stamina, "no wasted serving, no displaced bait")
	var denied: Dictionary = game.bridge.eat_slot(fruit_slot)
	check(not denied.ok and denied.hp_gain == 0 and denied.stamina_gain == 0, "public API also refuses")
	await key(KEY_TAB)
	if not await nap() or not await gather(): return
	var spent := snap()
	var gain := roundi(minf(18,100.0 - float(spent.stamina)))
	if not check(gain > 0 and gain < 18, "one turn requires a partial top-up"): return
	if not await open_fruit(fruit_slot): return
	detail = game.ui._bag_detail_widgets
	check(not detail.eat_btn.disabled and ("力气 +%d" % gain) in detail.cap.text and "气血" not in detail.cap.text, "actual gain rather than full value")
	await click(detail.eat_btn)
	var after := snap()
	check(after.stamina == full.stamina and after.hp == spent.hp and after.inventory[fruit_slot].count == 0, "one serving by mouse")
	check(after.hotbar == spent.hotbar and after.inventory.slice(0,9) == spent.inventory.slice(0,9), "hotbar unchanged")
	check(not game.bridge.eat_slot(fruit_slot).ok and after.inventory == snap().inventory, "no duplicate")
	await key(KEY_TAB)
	await key(KEY_4)
	var wine := snap()
	check(wine.inventory[3].name == "米酒" and wine.inventory[3].count == 2, "two starter bottles")
	check("步履轻快" in game.ui._hotbar_names.text, "new buff is useful even at full health")
	await key(KEY_F)
	check(snap().food_buff_days == 1 and snap().inventory[3].count == 1, "apply the buff")
	await key(KEY_F)
	check(snap().inventory[3].count == 1 and "留着" in game.ui._hotbar_names.text, "identical buff cannot eat the remaining serving")
