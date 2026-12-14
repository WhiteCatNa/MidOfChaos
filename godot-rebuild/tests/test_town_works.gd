extends "test_village_touch.gd"
## Click a painted board well outside the Core service circle. Optionally
## run real donations / repairs with native_town_works_fixtures.cpp saves.

func boards() -> void:
	var art:=preload("res://WorksBoard.gd").new()
	for hall:bool in [false,true]:
		var empty:=art.texture(hall,0)
		check(empty.get_size()==Vector2(64,54),"constant canvas")
		var base:=empty.get_image()
		for bit:int in (18 if hall else 6):
			var one:=art.texture(hall,1<<bit)
			check(one==art.texture(hall,1<<bit),"cache stable")
			var changed:=one.get_image()
			var cell:=bit/3 if hall else bit
			for slot:int in 6:
				var area:=Rect2i(6+(slot%3)*18,11+(slot/3)*16,17,15)
				var same:=base.get_region(area).get_data()==changed.get_region(area).get_data()
				check(same==(cell!=slot),"single change #%d in cell %d" % [bit,slot])
			check(base.get_used_rect()==changed.get_used_rect(),"fixed feet and top")
		var restored:=art.texture(hall,0).get_image()
		check(base.get_data()==restored.get_data(),"clear lamps on new game")

func open_board(hall:bool) -> void:
	var scene:="hall" if hall else "joja"
	var display:=Vector2(80,44) if hall else Vector2(35,61)
	var desk:=display if hall else Vector2(80,48)
	# A solid pixel along the upper rail. This also covers the counter
	# model, which is far from the desk and has no native trigger itself.
	var high:=display+Vector2(10,-23)
	var q:Dictionary=game.bridge.query_at(desk)
	check(high.distance_to(desk)>q.radius,"separate art and service")
	check(game.world_view.fixture_at(high)==desk,"ink on "+scene)
	check(game._query_click_target(high).get("pos")==desk,"route to "+scene)
	var gold:int=snap().money
	await point(high)
	check(game.ui.modal_kind()==scene,"open "+scene+" on click")
	check(snap().player.distance_to(desk)<=q.radius and snap().prompt.kind==q.kind,"reach service "+scene)
	check(snap().money==gold,"inspecting costs nothing")

func loaded(dir:String, name:String) -> bool:
	game.ui.close_modal()
	game._clear_route()
	var path:=dir.path_join(name+".txt")
	var copy:=data.path_join(name+".txt")
	if not check(DirAccess.copy_absolute(path,copy)==OK,"copy "+name): return false
	game.bridge.set_save_path(copy)
	if not check(game.bridge.load_game().ok,"load "+name):return false
	game._refresh()
	await process_frame
	await process_frame
	return true

func donate() -> void:
	await open_board(true)
	var next:=0
	var seq:=0
	for group:int in 6:
		for item:int in 3:
			var state:Dictionary=game.bridge.hall_data()
			var id:int=state.bundles[group].items[item].item_id
			seq+=1
			var selected:Dictionary=game.bridge.hall_select(id,state.revision,seq)
			if not check(selected.ok,"select actual donation #%d" % next):return
			seq+=1
			var given:Dictionary=game.bridge.hall_donate(selected.data.revision,seq)
			if not check(given.ok,"give slot #%d" % next):return
			next+=1
			game._refresh()
			check(snap().hall_pins==((1<<next)-1),"one pin per donation")
			check(given.data.completed_count==next/3,"completed group")
			check(not game.bridge.hall_donate(selected.data.revision,seq).ok,"no duplicate pins")
	check(snap().hall_pins==0x3ffff,"all groups lit")
	check(game.bridge.save_game().ok and game.bridge.load_game().ok and snap().hall_pins==0x3ffff,"pins saved")

func repairs() -> void:
	await open_board(false)
	var start:Dictionary=game.bridge.joja_data()
	var joined:Dictionary=game.bridge.joja_join(start.revision,1)
	if not check(joined.ok,"join in a private fixture"):return
	var expected:=1|2|32
	for job:int in 6:
		var state:Dictionary=game.bridge.joja_data()
		check(job==state.next_repair.id,"trade office order")
		check((state.next_repair.price==0)==(job in [0,1,5]),"only inherited services are free")
		var repaired:Dictionary=game.bridge.joja_repair(job,state.revision,job+2)
		if not check(repaired.ok,"repair #%d" % job):return
		expected|=1<<job
		game._refresh()
		check(snap().town_works==expected,"service light #%d" % job)
	check(game.bridge.save_game().ok and game.bridge.load_game().ok and snap().town_works==63,"lights saved")

func scenario() -> void:
	boards()
	for hall:bool in [false,true]:
		game.ui.close_modal()
		game._clear_route()
		game.bridge.new_game(4)
		game._refresh()
		var key_name:="hall" if hall else "joja"
		if not await go(key_name,key_name):return
		await until(620)
		check(snap().get("hall_pins" if hall else "town_works")==0,"new board")
		await open_board(hall)
		game.ui.close_modal()
		game._clear_route()
		if not await back():return
		check(not snap().has("hall_pins") and not snap().has("town_works"),"room-local display")
	var dir:=OS.get_environment("MOC_WORKS")
	if dir.is_empty():return
	if await loaded(dir,"gifts"):await donate()
	if await loaded(dir,"pins"):
		var mask:=0
		for pin:int in [0,1,2,4,6,7,8,11,12,13,14,15,16]:mask|=1<<pin
		check(snap().hall_pins==mask,"mixed pins from Core")
	if await loaded(dir,"inherited"):
		check(snap().town_works==(1|2|32),"shared repairs before joining")
		await repairs()
	if await loaded(dir,"lamps"):check(snap().town_works==63,"all facilities in use")
