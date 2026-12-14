extends "coast_journey.gd"
## Hold a real key long enough to reach the repeated-interaction timer.
## The two things to gather are independent of the decision to hang a bowl.
func press(code: Key, down: bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func hint() -> String:
	return game.ui._prompt_text.text

func here() -> Dictionary:
	return snap().fruit_trees[0]

func units() -> int:
	var n:=0
	for row: Dictionary in snap().inventory: n+=int(row.count)
	return n

func held(code: Key, steps: int) -> void:
	press(code,true)
	await process_frame
	for i: int in steps: game._physics_process(1./60.)
	press(code,false)
	await process_frame
	game._physics_process(1./60.)

func scenario() -> void:
	var start := units()
	for t: Dictionary in snap().fruit_trees:
		check(t.sap_name==["枫糖浆","橡树树脂","松焦油","枫糖浆"][t.index],"actual product from core")
	var foot: Vector2 = here().pos
	var trip: Array=game._chart_route(foot)
	if not check(not trip.is_empty(),"chart find nearest tree"): return
	var land: Vector2=trip.back()
	var q:=walk(land)
	check(q.kind==41 and q.index==0 and foot.distance_to(land)>=7.,"stand beside tree")
	check("摘果" in hint() and "树液" in hint(),"both rewards visible "+hint())
	press(KEY_E,true)
	await process_frame
	check(units()==start+1 and here().sap_ready and not here().fruit_ready,"first tap fruit")
	check("时鲜果 × 1" in game.ui._notice_text.text,"fruit receipt")
	check("枫糖浆" in hint(),"show what remains "+hint())
	for i: int in 75: game._physics_process(1./60.)
	press(KEY_E,false)
	await process_frame
	game._physics_process(1./60.)
	print("HELD prompt=",hint()," bowl=",here().tapped," last=",game.ui._notice_text.text," count=",units()-start)
	check(units()==start+2 and not here().sap_ready,"one bowl per harvest")
	check("枫糖浆 × 1" in game.ui._notice_text.text,"sap receipt")
	check(not here().tapped and "挂" in hint(),"hold stops before rehanging "+hint())
	check(not game._hold_interact_armed,"key released")
	await held(KEY_SPACE,65)
	check(here().tapped and not here().sap_ready,"new press hangs the bowl")
	check("明" in hint() and not "取" in hint(),"state after reattaching "+hint())
	check("挂" in game.ui._notice_text.text,"no repeat chatter after hanging")
	check(units()==start+2,"no extra goods")
	var tomorrow: int= here().sap_ready_abs_day
	if not await night(): return
	walk(land)
	check(here().sap_ready and here().sap_ready_abs_day==tomorrow,"the vessel fills overnight")
	check(("摘果" in hint() and "树液" in hint()) if here().fruit_ready else "枫糖浆" in hint(),"action updates with harvest "+hint())
	await held(KEY_E,90)
	check(not here().tapped and not here().sap_ready and units()>=start+3,"second harvest")
