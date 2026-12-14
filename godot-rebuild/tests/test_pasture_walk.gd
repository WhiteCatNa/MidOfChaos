extends "coast_journey.gd"
## H, Tab and the buttons navigate to the next outstanding animal.
## Walk commands must never collect, pet, or inherit an old click.
var arrivals := 0
var seen: Dictionary = {}

func same(a: Dictionary, b: Dictionary) -> bool:
	return a.get("index",-1) == b.get("index",-2) and a.get("area_id",-1) == b.get("area_id",-2)

func choose(control: Button, keyboard: bool) -> bool:
	if not check(control.is_visible_in_tree() and not control.disabled, "there is a visible action " + control.text): return false
	if not keyboard:
		await click(control)
		return true
	for i: int in 17:
		if root.gui_get_focus_owner() == control: break
		await key(KEY_TAB)
	if not check(root.gui_get_focus_owner()==control,"Tab reaches "+control.text): return false
	await key(KEY_ENTER)
	return true

func follow(to: Dictionary, keyboard: bool, dt: float) -> bool:
	var old := snap()
	if not await choose(game.ui._animal_next_stop,keyboard): return false
	if not check(game.ui.modal_kind().is_empty() and not game.route.is_empty(),"choose walk only"): return false
	for step: int in 1400:
		if game.route.is_empty(): break
		game._physics_process(dt)
	for step: int in roundi(.4/dt): game._physics_process(dt)
	var s := snap()
	if not check(game.route.is_empty() and not game._pending_click_interact and not game.ui.is_modal_open(),"walk stops autonomously"): return false
	if not check(s.husbandry.animals==old.husbandry.animals and s.inventory==old.inventory,"approach never performs care"): return false
	if not check(s.prompt.kind==35 and s.prompt.index==to.index and s.prompt.animal_area==to.area_id,"arrive beside %s %s at %.3f" % [to.name,to.actual_pos,dt]): return false
	arrivals += 1
	await key(KEY_H)
	return check(same(to,game.ui._animal_selected),"reopen at exact "+to.name)

func to_grazing(target: Dictionary) -> bool:
	return target.get("actual_scene")=="overworld" and target.get("name")=="恐龙"

func verify_grass(ui: CanvasLayer) -> void:
	check(ui._animal_care.disabled and not ui._animal_pet.disabled, "grazing animal with no product needs only a pet")
	check(snap().prompt.verb=="摸", "E likewise promises only a pet")

func complete(total: int, dt: float) -> bool:
	var ui: CanvasLayer = game.ui
	for i: int in total:
		var farm: Dictionary = ui._animal_page.farm
		var target: Dictionary = farm.get("next",{})
		if not check(not target.is_empty(), "another target on round "+str(i)): return false
		if not await follow(target,i%2 == 1,dt): return false
		var id := "%d/%d" % [target.area_id,target.index]
		if not check(not seen.has(id), "do not revisit "+id): return false
		seen[id] = true
		if not check(same(target,ui._animal_selected),"exact target selected"): return false
		if to_grazing(target):
			verify_grass(ui)
		if not await choose(ui._animal_care if not ui._animal_care.disabled else ui._animal_pet,i%2==0): return false
		if not check(ui._animal_page.farm.left == farm.left-1 and ui._animal_selected.get("needs_care")==false,"one completed per action"): return false
	return check(ui._animal_next_stop.disabled and not ui._animal_next_stop.visible,"no ghost route after completion")

func gates() -> bool:
	walk(place("coop"))
	await key(KEY_H)
	if not check(game.ui.modal_kind()=="animals","gate opens"): return false
	if not await choose(game.ui._animal_release,true): return false
	if not check(game.ui._animal_page.farm.outside==10,"ten turned out"): return false
	game._physics_process(.05)
	await key(KEY_ESCAPE)
	game._physics_process(.05)
	return true

func scenario() -> void:
	for dt: float in [.05,1./60.,1./120.]:
		seen.clear()
		game.bridge.new_game(20261106)
		game._refresh()
		if not await gates(): return
		walk(place("quarry"))
		await key(KEY_H)
		if not check(game.ui.modal_kind()=="animals" and game.ui._animal_selected.is_empty(),"no remote care from quarry"): return
		if not await complete(10,dt): return
		check(game.ui._animal_page.farm.ready==0 and game.ui._animal_page.farm.left==0,"pasture finished")
		await key(KEY_ESCAPE)
		game._refresh()
	game.bridge.new_game(20261106)
	game._refresh()
	seen.clear()
	for home: String in ["coop","barn"]:
		if not await go(home,home): return
		walk(Vector2(29,31))
		await key(KEY_H)
		if not check(game.ui.modal_kind()=="animals" and game.ui._animal_selected.is_empty(),"no one in reach from "+home): return
		if not await complete(5,1./60.): return
		await key(KEY_ESCAPE)
		if not await back(): return
	check(arrivals == 40, "thirty outside, ten inside")
	print("PASTURE_ROUTES arrived=",arrivals)
