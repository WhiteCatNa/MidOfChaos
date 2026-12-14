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
		var director: Node = game._audio_director
		var mark: int = director._voice_play_seq
		if name == "full-bag":
			await key(KEY_E)
			var voice := posmod(director._voice_index-1,director._voices.size())
			check(director._voice_play_seq == mark+1 and director._voice_events[voice] == "ui_tick" and director._voices[voice].pitch_scale<.9,"only the low refusal tick, no success sound")
			mark = director._voice_play_seq
			check(snap().inventory == before.inventory and not snap().husbandry.animals[0].petted,"keep the first greeting available")
		await key(KEY_H)
		if not check(ui.modal_kind()=="animals" and ui._animal_selected.get("index")==0,"H opens at white chicken"): return
		var space := name == "one-space"
		check(ui._animal_selected.has_room == space and ui._animal_care.disabled != space,"check exact incoming stack")
		check(("背包" in ui._pasture_book._tip.text)==(not space),"bag warning only when needed")
		if not space:
			ui._animal_care.pressed.emit()
			await process_frame
			check(snap().inventory == before.inventory and snap().husbandry.animals == before.husbandry.animals,"no false claim by a hidden callback")
			check(director._voice_play_seq == mark,"disabled callback remains quiet")
			await click(ui._animal_pet)
			check(director._voice_play_seq == mark+1 and "herd_hen" in director._voice_events,"successful pet after refusal gets one real reply")
			check(snap().inventory == before.inventory and snap().husbandry.animals[0].petted and ui._animal_selected.can_collect,"petting remains possible with a full bag")
			check(ui._animal_care.disabled and not ui._animal_care.visible,"leave the egg for later")
		else:
			await click(ui._animal_care)
			var after := snap()
			check(after.inventory != before.inventory and not after.husbandry.animals[0].can_collect,"a free slot permits the real action")
			check("鸡蛋" in ui._animal_message.text and "银星" in ui._animal_message.text,"show name and quality actually received")
		await key(KEY_ESCAPE)
	# A pat is always possible even after running out of space. Visit
	# them all, but never send us back to a crop of uncollectable eggs.
	if not await fixture("full-bag"):return
	var untouched := snap()
	for animal:Dictionary in untouched.husbandry.animals:
		walk(animal.pos)
		await key(KEY_H)
		if not check(ui._animal_selected.get("index")==animal.index,"pet round with full bag"):return
		await click(ui._animal_pet)
		if animal.index<4:
			check(not ui._animal_next_stop.disabled and ui._animal_page.farm.next.get("petted")==false,"avoid a full-bag loop")
		await key(KEY_ESCAPE)
	walk(Vector2(29,31))
	await key(KEY_H)
	check(ui._animal_next_stop.disabled and ui._animal_page.farm.blocked_pickups==5,"no route to products that will not fit")
	check("背包" in ui._animal_message.text,"explain why there is no next route")
	check(snap().inventory==untouched.inventory,"full bag never loses anything")
	await key(KEY_ESCAPE)
	# With a full inventory its only stack is sometimes the grade
	# reachable after the greeting. Show the player both outcomes.
	for name:String in ["plain-stack","silver-stack"]:
		if not await fixture(name):return
		var silver := name=="silver-stack"
		var old:=snap()
		await key(KEY_H)
		if not check(ui._animal_selected.get("kind")==5,"select a void hen"):return
		var hen:Dictionary=ui._animal_selected
		check(hen.has_room!=silver and hen.room_after_pet==silver,"stack matches real quality")
		check(ui._animal_care.disabled==silver and not ui._animal_pet.disabled,"right first action")
		check(root.gui_get_focus_owner()==(ui._animal_pet if silver else ui._animal_care),"focus the safe action")
		if silver:
			check("银星" in ui._pasture_book._tip.text and "已有银星虚空蛋" in ui._animal_message.text,"explain the stack instead of making the player leave")
			await click(ui._animal_pet)
			check(ui._animal_selected.quality==1 and not ui._animal_care.disabled,"now stacks")
		else:
			check("空一格" in ui._pasture_book._tip.text,"warn about grade change before committing")
		await click(ui._animal_care)
		var after:=snap()
		check(not ui._animal_selected.can_collect and after.inventory!=old.inventory,"collect without freeing a slot")
		var count:=0
		for item:Dictionary in after.inventory:
			if item.id==hen.product_id and item.quality==int(silver):count+=int(item.count)
		check(count==2,"stacked into the one matching pile")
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
