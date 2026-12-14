extends "coast_journey.gd"
## The first two cases are a matched pair. Only the last slot in the
## Core-authored bag differs. No UI test constructs or patches save bytes.
func fixture(name: String) -> bool:
	var source := OS.get_environment("MOC_HUSBANDRY_GAMEPLAY_FIXTURES")
	if not check(source.is_absolute_path(),"use prepared fixture directory"): return false
	var destination := data.path_join(name+".txt")
	if not check(DirAccess.copy_absolute(source.path_join(name+".txt"),destination)==OK,"copy "+name): return false
	game.bridge.set_save_path(destination)
	game._command("load",{})
	return check(snap().scene_key=="coop" and game.ui.modal_kind()=="","load "+name)

func scenario() -> void:
	var ui: CanvasLayer = game.ui
	for name: String in ["full-bag","one-space"]:
		if not await fixture(name): return
		var before := snap()
		await key(KEY_H)
		if not check(ui.modal_kind()=="animals" and ui._animal_selected.get("index")==0,"H opens at white chicken"): return
		var space := name == "one-space"
		check(ui._animal_selected.has_room == space and ui._animal_care.disabled != space,"check exact incoming stack")
		check(("背包" in ui._pasture_book._tip.text)==(not space),"bag warning only when needed")
		if not space:
			ui._animal_care.pressed.emit()
			await process_frame
			check(snap().inventory == before.inventory and snap().husbandry.animals == before.husbandry.animals,"no false claim by a hidden callback")
			await click(ui._animal_pet)
			check(snap().inventory == before.inventory and snap().husbandry.animals[0].petted and ui._animal_selected.can_collect,"petting remains possible with a full bag")
			check(ui._animal_care.disabled and not ui._animal_care.visible,"leave the egg for later")
		else:
			await click(ui._animal_care)
			var after := snap()
			check(after.inventory != before.inventory and not after.husbandry.animals[0].can_collect,"a free slot permits the real action")
			check("鸡蛋" in ui._animal_message.text and "银星" in ui._animal_message.text,"show name and quality actually received")
		await key(KEY_ESCAPE)
	if not await fixture("rain"): return
	await key(KEY_H)
	if not check(ui.modal_kind()=="animals","open indoors on a rainy day"): return
	check(ui._animal_release.disabled and not ui._animal_release.visible,"rain does not offer release")
	check("雨" in ui._pasture_book._where.text and ui._pasture_book._painting._rain,"rain in words and art")
	await key(KEY_ESCAPE)
	if not await back(): return
	walk(place("coop"))
	await key(KEY_H)
	if not check(ui.modal_kind()=="animals","outdoor gate still accessible in rain"): return
	check(ui._animal_page.farm.outside==0 and "雨" in ui._pasture_book._where.text,"reason visible from outside")
	await key(KEY_ESCAPE)
