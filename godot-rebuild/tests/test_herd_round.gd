extends "test_pasture_walk.gd"
## Complete a round of ten greetings without taking any of the products.
## A return trip for pickup is allowed only after the last greeting.
func scenario() -> void:
	var ui:CanvasLayer=game.ui
	walk(place("coop"))
	await key(KEY_H)
	if not check(ui.modal_kind()=="animals","at gate"): return
	check("按 E 进鸡舍" in ui._pasture_book._finished.text,"E at a door enters the building")
	check(ui._animal_page.farm.hungry==10 and "要喂 10 只" in ui._modal_caption.text,"indoor feed count")
	await click(ui._animal_release)
	check(ui._animal_page.farm.hungry==0 and "要喂 0 只" in ui._modal_caption.text,"grazing covers meals")
	var messages:Dictionary={}
	var before:=snap()
	for i:int in 10:
		var hint:Dictionary=ui._animal_page.farm.get("next",{})
		if not check(hint.get("petted")==false,"another animal wants attention before a return trip"):return
		check("还没摸过" in ui._animal_next_stop.text,"state the reason to walk")
		if not await follow(hint,i%2==0,1./60.):return
		await click(ui._animal_pet)
		check(ui._animal_selected.get("petted")==true,"pet exact animal")
		check(ui._animal_count_label.text=="摸过  %d / 10"%(i+1),"count this pat")
		check(ui._animal_page.farm.ready==9 and ui._animal_page.farm.hungry==0,"separate greetings, food, and uncollected products")
		var reply:String=ui._animal_message.text
		check(not reply.is_empty() and not messages.has(reply),"different reactions even in one morning")
		check(ui._animal_message.get_line_count()==1,"whole response on a single line")
		messages[reply]=true
	check(snap().inventory==before.inventory,"touching never collects")
	check(ui._animal_page.farm.left==9,"nine pickups left despite ten greetings")
	check(ui._animal_page.farm.next.petted and "可收" in ui._animal_next_stop.text,"returns to outstanding products")
	await key(KEY_ESCAPE)
	walk(place("barn"))
	await key(KEY_H)
	check("按 E 进牲口棚" in ui._pasture_book._finished.text,"barn prompt")
	check("收走 9 份" in ui._pasture_book._yield.text,"nothing remains except pickup")
	await click(ui._animal_recall)
	check(ui._animal_page.farm.hungry==0 and ui._animal_page.farm.outside==0,"food stays credited")
	await key(KEY_ESCAPE)
	if not await night():return
	if not await go("barn","barn"):return
	var a:Dictionary=snap().husbandry.animals[1]
	walk(a.pos)
	for i:int in 2700:
		if snap().minute>=1260:break
		for j:int in 8:game.bridge.tick(.05)
	game._refresh()
	if not check(snap().minute>=1260 and snap().scene_key=="barn","after lights out"):return
	await key(KEY_H)
	if not check(ui._animal_selected.get("kind")==2,"at the cow"):return
	await click(ui._animal_pet)
	var director:Node=game._audio_director
	var index:=posmod(director._voice_index-1,director._voices.size())
	check(director._voice_events[index]=="herd_cow","correct voice after dark")
	var voice:AudioStreamPlayer=director._voices[index]
	check(voice.volume_db<=-22. and voice.pitch_scale<.98,"lower, quieter at night")
	check(ui._animal_message.text in ["铃铛轻轻一颤，又静了。奶牛还在打盹。","掌下的牛鼻子，一呼一吸都是热气。"],"night reply")
