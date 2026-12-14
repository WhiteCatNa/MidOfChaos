extends "coast_journey.gd"
## A new neighbour can find the player, walk to a tree and harvest
## without accidental use. The nearest destination changes every time.
func route_button() -> Button:
	for chip: PanelContainer in game.ui._status_chip_panels:
		var walk_button:=chip.get_node("WalkToOrchard") as Button
		if walk_button.is_visible_in_tree(): return walk_button
	return null

func remaining() -> int:
	var n:=0
	for t: Dictionary in snap().fruit_trees: n+=int(t.fruit_ready)+int(t.sap_ready)
	return n

func current_units() -> int:
	var n:=0
	for row: Dictionary in snap().inventory: n+=int(row.count)
	return n

func scenario() -> void:
	var ui: CanvasLayer=game.ui
	var pin: Control=ui._first_steps
	check(pin.is_visible_in_tree() and pin.mouse_filter==Control.MOUSE_FILTER_IGNORE,"marker on new game only, passes input through")
	var loc: Vector2=root.get_canvas_transform()*Vector2(snap().player)
	check(absf(pin.get_global_rect().get_center().x-loc.x)<1. and pin.get_global_rect().end.y<loc.y-55.,"pin points to the hat")
	check("去果树" in ui._notice_text.text and "T" in ui._notice_text.text,"two visible ways to begin")
	var before:=current_units()
	var order:=[]
	for round_id: int in 4:
		var button:=route_button()
		if not check(button!=null,"orchard button present"): return
		var last:=snap()
		var expected: Dictionary={}
		for t: Dictionary in last.fruit_trees:
			if not t.fruit_ready and not t.sap_ready: continue
			if expected.is_empty() or t.pos.distance_squared_to(last.player)<expected.pos.distance_squared_to(last.player): expected=t
		if not check(not expected.is_empty(),"a tree remains"): return
		var available:=remaining()
		var qty:=current_units()
		await click(button)
		if not check(not game.route.is_empty() and not game._pending_click_interact,"click only walks"): return
		for i: int in 900:
			if game.route.is_empty(): break
			game._physics_process(.05)
		await process_frame
		var stop:=snap()
		order.append(stop.prompt.index)
		if not check(stop.prompt.kind==41 and stop.prompt.index==expected.index and game.route.is_empty(),"correct tree"):return
		check(current_units()==qty and remaining()==available,"no automatic pickup")
		check(stop.player.distance_to(expected.pos)>=7. and stop.player.distance_to(expected.pos)<=10.,"clear of trunk")
		await click(route_button())
		check(snap().player==stop.player and game.route.is_empty() and current_units()==qty,"repeat route just reminds how to gather")
		if expected.fruit_ready:
			await key(KEY_E)
			check(remaining()==available-1 and "枫糖浆" in ui._prompt_text.text,"another action on this tree")
		await key(KEY_E)
		check(not snap().fruit_trees[expected.index].sap_ready,"take sap")
		check("挂铜碗" in ui._prompt_text.text,"can rehang")
		if round_id==0:
			await create_timer(.33).timeout
			check(not pin.visible,"no lingering pin when walking")
			await key(KEY_M)
			check(route_button()==null and ui.modal_kind()=="map","chart covers path button")
			await key(KEY_ESCAPE)
			game._refresh()
	check(not pin.visible and not ui.is_modal_open(),"no pin and no dialogue")
	check(current_units()==before+5 and remaining()==0,"all five actual harvests")
	check(route_button()==null,"route button gone when no harvest remains")
	await key(KEY_V)
	check(game._framing and not pin.is_visible_in_tree(),"no marker in photo")
	await key(KEY_ESCAPE)
	game._start_new_life()
	check(pin.visible and route_button()!=null,"fresh start brings back pin")
	await key(KEY_TAB)
	check(not pin.is_visible_in_tree() and route_button()==null,"basket hides prompts")
	await key(KEY_ESCAPE)
	game._refresh()
	check(not pin.visible and route_button()!=null,"return from bag has only useful reminder")
	print("FIRST_STEPS trees=",order," gathered=5")
