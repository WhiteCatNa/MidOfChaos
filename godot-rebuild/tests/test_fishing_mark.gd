extends "coast_journey.gd"
## The numeric readout must never announce a catch before Core. Use the
## live pier, real keyboard events and a whole session, no seeded result.
const Pier := preload("fishing_route.gd")
var false_edges := 0
var marked := 0
var axis_key := 0

func aim(keycode: int) -> void:
	if keycode == axis_key: return
	for k: int in [axis_key,keycode]:
		if not k: continue
		var event := InputEventKey.new()
		event.keycode = k
		event.physical_keycode = k
		event.pressed = k == keycode
		root.push_input(event,true)
	axis_key = keycode

func fish_until_ready() -> bool:
	for i: int in 600:
		var data: Dictionary = game.bridge.fishing_data()
		if not check(data.active, "active until gold marker"): return false
		var progress := float(data.progress)
		var value := int(game.ui._fish_score.text.trim_suffix("%"))
		check((value >= 55) == data.can_confirm, "readout agrees with Core")
		check(value == floori(progress*100.0), "never round a cast up")
		check(is_equal_approx(game.ui._fish_progress.value,progress), "gauge is the actual unrounded value")
		check(("现在起网" in game.ui._fish_confirm.text) == data.can_confirm, "button caption")
		check(("可起网" in game.ui._fish_status.text) == data.can_confirm, "landing prompt")
		if progress >= 0.545 and progress < 0.55:
			false_edges += 1
			check(value == 54 and "会跑" in game.ui._fish_status.text, "54.75 percent does not invite an early escape")
		if data.can_confirm:
			marked += 1
			aim(0)
			return true
		var gap: float = data.fish_center - data.bar_center
		aim(0 if absf(gap) < .02 else (KEY_RIGHT if gap > 0 else KEY_LEFT))
		game._physics_process(1./60.)
	aim(0)
	return check(false, "reached the line")

func scenario() -> void:
	var goal := Pier.standing(game.bridge)
	if not check(walk(goal).get("is_fishing_precast_target",false),"arrive at pier"): return
	await key(KEY_1)
	for action: String in ["key","click","bin"]:
		var before := snap()
		await key(KEY_E)
		if not check(game._fish_active and game.ui.modal_kind() == "fishing", "real active cast"): return
		if not await fish_until_ready(): return
		await key(KEY_E)
		var final_state: Dictionary = game.bridge.fishing_data()
		if not check(final_state.code == "caught" and game.ui.modal_kind() == "fishing_result", "land at first eligible tick"): return
		var after := snap()
		check(before.stamina-8 == after.stamina, "single charge")
		var stamp: TextureRect = game.ui._modal_layer.find_child("LandedFish",true,false)
		if not check(is_instance_valid(stamp) and stamp.texture != null,"receipt shows a real species"): return
		var caught_icon: Texture2D = stamp.texture
		var inspect: Button = game.ui._modal_layer.find_child("InspectCatch",true,false)
		if not check(is_instance_valid(inspect), "receipt locates the landed stack"): return
		if action == "bin":
			await key(KEY_B)
			check(not game.ui.is_modal_open() and not game.route.is_empty(), "bin shortcut")
			for t: int in 800:
				if game.route.is_empty(): break
				game._physics_process(.05)
			check(snap().prompt.kind == 21 and snap().shipping_count == 0, "arrived without auto-selling")
		else:
			if action == "key":
				await key(KEY_TAB)
				check(inspect.has_focus(), "Tab to inspect")
				await key(KEY_ENTER)
			else: await click(inspect)
			if not check(game.ui.modal_kind() == "bag", "inspect opens a real basket"): return
			var slot := int(game.ui._selected)
			var item: Dictionary = after.inventory[slot]
			check(item.icon >= 9000 and item.icon < 9045, "distinct species key")
			check(caught_icon == game.ui._icon(item.icon), "same species art on receipt and basket")
			check(item.count > int(before.inventory[slot].count), "actual new fish, including a merged stack")
			check(game.ui._bag_detail_widgets.name.text == item.name and item.quality_name in game.ui._bag_detail_widgets.quality.text, "matches grade and name")
			await key(KEY_ESCAPE)
		check(after.inventory == snap().inventory and after.stamina == snap().stamina, "receipt actions do not consume")
	check(false_edges > 0 and marked == 3, "covered misleading rounding window")
	print("LANDING_MARK false_edges=",false_edges," landed=",marked," at=",snap().clock)
