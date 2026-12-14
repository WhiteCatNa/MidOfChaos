extends "coast_journey.gd"
## Real H, mouse, save/reload and inventory. No direct writes to herd state.
func member(home: int, index: int) -> Dictionary:
	for row: Dictionary in snap().husbandry.animals:
		if row.area_id == home and row.index == index: return row
	return {}

func select_member(home: int, index: int) -> bool:
	if not check(game.ui.modal_kind() == "animals","H opens after returning to the world"): return false
	for child: Button in game.ui._animal_rows.get_children():
		if child.get_meta("animal_key","") == "%d:%d" % [home,index]:
			await click(child)
			return check(game.ui._animal_selected.get("index") == index and game.ui._animal_selected.get("area_id") == home, "choose the individual in reach")
	return check(false,"find a matching nearby row")

func count_item(id: int, star: int) -> int:
	var n := 0
	for item: Dictionary in snap().inventory:
		if item.get("id") == id and item.get("quality") == star: n += int(item.count)
	return n

func scenario() -> void:
	if not await go("coop","coop"): return
	var before := member(0,4)
	if not check(before.mood == 40 and before.can_collect and not before.petted, "void chicken starts below silver"): return
	if not check(walk(before.pos).kind == 35, "approach void chicken"): return
	await key(KEY_H)
	var ui: CanvasLayer = game.ui
	if not await select_member(0,4): return
	check(root.gui_get_focus_owner() == ui._animal_pet, "keyboard focuses the action that can improve the star")
	check(ui._animal_selected.get("mood") == 40 and ui._animal_selected.get("quality") == 0, "normal product preview")
	check(ui._animal_selected.get("pet_quality") == 1 and ui._animal_selected.get("pet_mood") == 52, "silver after petting preview")
	check(before.product_name in ui._animal_care.text, "show which product will be collected")
	await click(ui._animal_pet)
	check(member(0,4).mood == 52 and ui._animal_pet.disabled, "pet once")
	await key(KEY_ESCAPE)
	game._refresh()
	await key(KEY_H)
	if not await select_member(0,4): return
	check(ui._animal_pet.disabled, "reopening cannot offer a duplicate pet")
	check(ui._animal_selected.get("mood") == 52 and ui._animal_selected.get("quality") == 1, "silver after reopening")
	var silver := count_item(before.product_id,1)
	await click(ui._animal_care)
	var after := member(0,4)
	check(after.fed and after.petted and not after.can_collect, "pet then collect is complete")
	check(count_item(before.product_id,1) == silver + 1, "exactly one silver egg reaches the bag")
	check(after.mood == 52, "no double affection")
	check(ui._animal_pet.disabled and ui._animal_care.disabled, "finished actions locked")
	check(snap().prompt.verb == "查看", "world prompt agrees")
	check(game.bridge.save_game().ok, "save cared herd")
	await key(KEY_ESCAPE)
	game._refresh()
	if not check(game.bridge.load_game().ok, "reload cared herd"): return
	game._refresh()
	await key(KEY_H)
	if not await select_member(0,4): return
	check(ui._animal_pet.disabled and ui._animal_care.disabled, "no repeat after save and reload")
	check(ui._animal_selected.get("can_collect") == false, "spent egg stays spent")
	await key(KEY_ESCAPE)
	game._refresh()
	if not await back(): return
	walk(place("coop"))
	await key(KEY_H)
	if not check(not ui._animal_release.disabled, "door in range"): return
	await click(ui._animal_release)
	check(ui._animal_release.disabled and not ui._animal_recall.disabled, "one clear door action")
	check(ui._animal_selected.is_empty(), "no stale choice after opening door")
	var farm: Dictionary = ui._animal_page.get("farm",{})
	check(farm.get("pasture_kinds",[]).size() == 10 and ui._pasture_book._painting._flock.size() == 10, "count every companion in the book")
	check(farm.get("outside") == 10 and farm.get("ready") == 8, "live counts after release")
	await click(ui._animal_recall)
	farm = ui._animal_page.get("farm",{})
	check(ui._pasture_book._painting._flock.size()==0, "the pasture picture clears after recall")
	check(farm.get("outside") == 0 and farm.get("fed") == 10 and farm.get("petted") == 1, "grazing persists after recall")
	await key(KEY_ESCAPE)
	game._refresh()
	if not await go("barn","barn"): return
	var dino := member(1,4)
	check(dino.fed and not dino.petted, "a fed dinosaur still wants attention")
	walk(dino.pos)
	check(snap().prompt.verb == "摸", "no second meal suggested")
	await key(KEY_E)
	check(member(1,4).mood == dino.mood + 12, "petting a fed animal through E has the same effect")
