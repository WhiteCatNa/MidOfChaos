extends "coast_journey.gd"
## Use real clicks on the crown, not on the trunk's interaction centre.
## Fruit and sap must be collected separately from the same spring tree.
var clicks := 0

func harvest(at: Vector2) -> void:
	var screen := root.get_canvas_transform()*at
	if not check(root.get_visible_rect().has_point(screen),"click in viewport"): return
	var move := InputEventMouseMotion.new()
	move.position=screen
	move.global_position=screen
	root.push_input(move,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=screen
		event.global_position=screen
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)
		await process_frame
	for i: int in 300:
		if game.route.is_empty() or game.ui.is_modal_open(): break
		game._physics_process(.05)
	await process_frame
	clicks+=1

func amount() -> int:
	var n:=0
	for row: Dictionary in snap().inventory: n += int(row.count)
	return n

func scenario() -> void:
	var trees: Array = snap().fruit_trees
	var inventory := amount()
	var other := 0
	for tree: Dictionary in trees:
		var crown: Vector2 = tree.pos - Vector2(0,11)
		var nearby: Dictionary=game.bridge.query_at(crown)
		if nearby.kind!=41: other+=1
		var pick: Dictionary=game._query_click_target(crown)
		check(pick.get("kind")==41 and pick.get("index")==tree.index,"tree %d, outside native circle, got %s" % [tree.index,pick])
	check(other>=3,"other prompts within reach of old crowns")
	for t: Dictionary in trees:
		if t.index>0: walk(t.pos+Vector2(-18,5))
		var aim: Vector2 = t.pos-Vector2(0,11)
		var pick: Dictionary=game._query_click_target(aim)
		if not check(pick.get("kind")==41 and pick.get("index")==t.index,"click crown %d" % t.index): continue
		await harvest(aim)
		check(game.route.is_empty() and not game.ui.is_modal_open(),"no unexpected dialog")
		var fresh: Dictionary=snap().fruit_trees[t.index]
		if t.fruit_ready:
			check(not fresh.fruit_ready and fresh.sap_ready and amount()==inventory+1,"first click picks fruit, leaves sap")
			await harvest(t.pos+Vector2(3.5,-2.5))
			fresh=snap().fruit_trees[t.index]
		check(not fresh.sap_ready and not fresh.fruit_ready,"empty tree %d" % t.index)
		check(snap().scene_key=="overworld" and not game.ui.is_modal_open(),"remain in orchard")
	check(amount()==inventory+5 and clicks==5,"one fruit and four bowls")
	check(game._query_click_target(Vector2(214,239)).get("title")=="渔具铺","no effect on far door")
	print("ORCHARD_TOUCH clicks=",clicks," collected=",amount()-inventory)
