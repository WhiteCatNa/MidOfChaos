extends "test_village_touch.gd"
## Follow the public bridge, the rendered faces and the actual save format.
## The native walk test covers the finer per-step spacing and clearance.
func _open_store(seed_no: int) -> void:
	game.ui.close_modal()
	game._clear_route()
	game.bridge.new_game(seed_no)
	game._refresh()
	await go("shop","shop")
	walk(Vector2(80,48))
	await key(KEY_E)
	game.ui.close_modal()
	game._clear_route()
	walk(Vector2(79,34))
	check(snap().tackle_open,"open via the counter")
	await until(450)
	check(snap().tackle_receiving,"morning arrivals enabled")

func _positions() -> Dictionary:
	var feet := {}
	for n: Dictionary in snap().npcs: feet[n.id]=n.pos
	return feet

func _read_back(slot: String) -> void:
	var before := _positions()
	var here: String = snap().scene_key
	game.bridge.set_save_path(data.path_join(slot+".txt"))
	if not check(game.bridge.save_game().ok,"save "+slot): return
	game.bridge.new_game(85)
	if not check(game.bridge.load_game().ok,"load "+slot): return
	check(snap().scene_key==here and snap().tackle_open,"restore "+slot)
	var loaded := _positions()
	check(before.keys()==loaded.keys(),"same residents "+slot)
	for id: int in before:
		var d: float = before[id].distance_to(loaded.get(id,Vector2.INF))
		check(d<.01,"%s #%d restore offset %.3f" % [slot,id,d])
	game.bridge.tick(.05)
	var stepped := _positions()
	for id: int in before:
		var d: float = before[id].distance_to(stepped.get(id,Vector2.INF))
		check(d<1.5,"%s #%d first tick %.3f" % [slot,id,d])
	game._refresh()
	await process_frame
	await process_frame

func _shop_faces() -> void:
	await _open_store(4)
	await until(591)
	check(snap().npcs.size()>=3,"several browsers")
	await _read_back("racks")
	var talks := 0
	for row: Dictionary in snap().npcs:
		var n := find_person(row.id)
		if n.is_empty(): continue
		var q: Dictionary = game.bridge.query_at(n.pos)
		check(q.kind==1 and q.index==n.index,"customer stays in sync "+n.name)
		var at: Vector2 = n.pos-Vector2(0,9)
		var picked: Dictionary = game._query_click_target(at)
		check(picked.get("kind")==1 and picked.get("index")==n.index,"face selects "+n.name)
		await point(at)
		var dialog: Dictionary = game.ui._dialog
		check(game.ui.modal_kind()=="dialog" and dialog.get("npc")==n.index,"talk to "+n.name)
		check(snap().scene_key=="shop","remain in the shop")
		game.ui.close_modal()
		game._clear_route()
		game._refresh()
		await process_frame
		await process_frame
		talks+=1
	check(talks>=3,"click different visitors")

func _street() -> void:
	await _open_store(4)
	await until(546)
	var visitors := _positions()
	check(visitors.size()>=2,"several customers inside")
	if not await back(): return
	var street := _positions()
	var shop := place("shop")
	for id: int in visitors:
		check(street.has(id) and street[id].distance_to(shop)<60,"exit near shop #%d" % id)
	await _read_back("street")
	for i:int in 63: game.bridge.tick(.05)
	await _read_back("walking")
	if not await go("shop","shop"): return
	var again := _positions()
	for id: int in visitors:
		check(again.has(id),"visit survives crossing the threshold")
	for id: int in again:
		for other: int in again:
			if id<other: check(again[id].distance_to(again[other])>=7.4,"separate on entry")
	await until(645)
	await _read_back("return")
	await until(664)
	check(not snap().tackle_receiving and snap().npcs.is_empty(),"everyone has gone")
	check(await back(),"door still usable")

func scenario() -> void:
	await _shop_faces()
	await _street()
