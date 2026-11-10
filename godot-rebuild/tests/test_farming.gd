extends SceneTree
const RenderFrame = preload("render_frame.gd")
## Real Core movement, ordinary E/UI actions and normal bed sleeps. No injected
## save, inventory, clock, currency, growth or position setters.
var game: Node2D
var checks := 0
var failures := 0
var steps := 0
var directory := ""
var harvested: Dictionary = {}
var shipping_value := 0
var rendered_frames := 0
var phase := "startup"
var monitor: Timer

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		printerr("FARMING_FAIL: ",message)
	return value

func state() -> Dictionary:
	return game.bridge.snapshot()

func place(name: String) -> Vector2:
	for point: Dictionary in state().get("places",[]):
		if point.get("key")==name: return point.get("pos",Vector2.ZERO)
	check(false,"Missing shared place "+name)
	return Vector2.ZERO

func settle_ui() -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		check(await RenderFrame.draw(self),"Real renderer completed frame during "+phase)

func frame_drawn() -> void:
	rendered_frames += 1

func tap(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await settle_ui()

func find_button(node: Node, fragment: String) -> Button:
	if node is Button and fragment in str(node.text): return node as Button
	for child: Node in node.get_children():
		var found := find_button(child,fragment)
		if found!=null: return found
	return null

func click_control(button: Button) -> void:
	if not check(button!=null,"Actual button exists"): return
	var ancestor := button.get_parent()
	while ancestor!=null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(button)
		ancestor = ancestor.get_parent()
	await settle_ui()
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion,true)
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event,true)
	# Both events traverse the real GUI pipeline in one frame. This keeps native
	# mouse-exit notifications from splitting an otherwise local synthetic click.
	event = event.duplicate()
	event.pressed = false
	root.push_input(event,true)
	await settle_ui()

func walk(goal: Vector2) -> bool:
	var path: Array = game.bridge.path_to(goal)
	if not check(not path.is_empty(),"Reachable path "+str(goal)): return false
	for target: Vector2 in path:
		var attempts := 0
		var arrived := false
		while attempts<300:
			var used: float = game.bridge.move_towards(target,0.025)
			game.bridge.tick(0.025)
			attempts += 1
			steps += 1
			if used<0.025-0.000001:
				arrived = true
				break
		if not check(arrived and (state().get("player") as Vector2).distance_to(target)<0.05,"No stall; actual position reaches "+str(target)): return false
	game.bridge.move(Vector2.ZERO,0.025)
	game._refresh()
	return check((state().get("player") as Vector2).distance_to(goal)<0.05,"Arrive precisely at farming target")

func select_icon(icon: int) -> bool:
	var inventory: Array = state().get("inventory",[])
	for index: int in range(inventory.size()):
		if int(inventory[index].get("count",0))>0 and int(inventory[index].get("icon",-1))==icon:
			check(game.bridge.swap_slot(index).get("ok",false),"Select real inventory stack")
			game._refresh()
			return true
	return check(false,"Missing actual item icon "+str(icon))

func count_icon(icon: int) -> int:
	var count := 0
	for item: Dictionary in state().get("inventory",[]):
		if int(item.get("icon",-1))==icon: count += int(item.get("count",0))
	return count

func field(index: int) -> Dictionary:
	return state().get("farm",[])[index]

func machine_site(kind: int) -> Vector2:
	for site: Dictionary in state().get("machine_sites",[]):
		if int(site.get("kind",-1))==kind: return site.get("pos",Vector2.ZERO)
	check(false,"Core machinery placement site exists")
	return Vector2.ZERO

func capture(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	phase = "capture "+name
	game._refresh()
	game.camera.force_update_scroll()
	await settle_ui()
	check(root.get_texture().get_image().save_png(directory.path_join(name+".png"))==OK,"Save actual farming viewport "+name)

func exit_home() -> bool:
	if state().get("scene_key")=="home":
		if not walk(Vector2(80,88)): return false
		game.bridge.interact()
		game._refresh()
	return check(state().get("scene_key")=="overworld","Exit normally to village")

func sleep_morning() -> bool:
	phase = "sleep at real bed"
	if state().get("scene_key")!="home":
		if not walk(place("home")): return false
		game.bridge.interact()
	if not walk(place("bed")): return false
	var before_day := int(state().get("day",0))
	await tap(KEY_E)
	if not check(game.ui.modal_kind()=="sleep","Real bed E opens sleep choices"): return false
	await tap(KEY_1)
	game._refresh()
	return check(not game.ui.is_modal_open() and int(state().get("day",0))==before_day+1,"Ordinary bed UI advances exactly one day")

func grow_fields(indices: Array[int]) -> bool:
	for day: int in range(14):
		var all_ready := true
		for index: int in indices:
			var tile := field(index)
			if not check(int(tile.get("crop",0))>0,"Crop remains in cultivated cell"): return false
			if bool(tile.get("ready",false)): continue
			all_ready = false
			if not bool(tile.get("watered",false)):
				if not walk(tile.get("pos")): return false
				await tap(KEY_E)
				if not check(field(index).get("watered",false),"E waters the actual selected cell"): return false
		if all_ready: return true
		if not await sleep_morning() or not exit_home(): return false
	return check(false,"Crop maturation bounded by real species growth rules")

func ship_harvests() -> int:
	if not walk(place("shipping")): return 0
	var shipped := 0
	shipping_value = 0
	for attempt: int in range(24):
		var icon := -1
		for item: Dictionary in state().get("inventory",[]):
			var item_icon := int(item.get("icon",0))
			if int(item.get("count",0))>0 and ((item_icon>=2001 and item_icon<=2030) or (item_icon>=4007 and item_icon<=4014)):
				icon = int(item.get("icon"))
				break
		if icon<0: break
		var before := int(state().get("shipping_count",0))
		var count := count_icon(icon)
		if not select_icon(icon): return shipped
		var selected: Dictionary = state().get("inventory",[])[int(state().get("hotbar",0))]
		shipping_value += int(selected.get("count",0))*int(selected.get("value",0))
		game.bridge.interact()
		var now := int(state().get("shipping_count",0))
		check(now>before,"Selected harvest really enters shipping bin")
		shipped += now-before
		check(count_icon(icon)<count,"Shipping consumes selected crop stack")
	game._refresh()
	return shipped

func run() -> void:
	if DisplayServer.get_name()!="headless": RenderingServer.frame_post_draw.connect(frame_drawn)
	directory = OS.get_environment("MOC_CAPTURE_DIR")
	if directory.is_empty(): directory = OS.get_cache_dir().path_join("moc-farming-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(directory)
	game = load("res://Main.tscn").instantiate()
	game.save_path_override = directory.path_join("farming-save-%d-%d.txt" % [OS.get_process_id(),Time.get_ticks_usec()])
	game.audio_settings_path_override = directory.path_join("audio-settings.cfg")
	root.add_child(game)
	game.set_physics_process(false)
	game.bridge.set_save_path(game.save_path_override)
	game._refresh()
	monitor = Timer.new()
	monitor.wait_time = 20.0
	monitor.timeout.connect(func() -> void:
		print("FARMING_PROGRESS phase=",phase," clock=",state().get("clock")," frames=",rendered_frames," focus=",DisplayServer.window_is_focused())
	)
	root.add_child(monitor)
	monitor.start()
	check(not game.bridge.craft(1).get("ok",true),"Remote crafting rejected")
	check(not game.bridge.buy_seed().get("ok",true),"Wrong-day remote seed purchase rejected")
	check(not game.bridge.craft(4294967296).get("ok",true),"Large recipe index cannot wrap into a valid craft")
	if walk(machine_site(1)):
		var inventory: Array = state().get("inventory",[]).duplicate(true)
		await tap(KEY_E)
		check(game.ui.modal_kind()=="machine_plan","Empty construction plaque opens actual materials plan")
		check(state().get("inventory",[])==inventory and state().get("machines",[]).is_empty(),"Reading a plan cannot spend materials or create a machine")
		await capture("construction-plan")
		await tap(KEY_E)
		check(not game.ui.is_modal_open(),"E closes construction plan")
	if walk(place("home")):
		game.bridge.interact()
		if walk(place("craft")):
			await tap(KEY_E)
			check(game.ui.modal_kind()=="craft","Workbench E opens full recipe UI")
			await capture("workbench")
			await click_control(find_button(game.ui._modal_layer,"做 肥泥"))
			check(count_icon(3006)==1,"Actual workbench mouse craft consumes two seaweed and gives fertilizer")
			await click_control(find_button(game.ui._modal_layer,"做 制罐机"))
			check(count_icon(4001)==1,"Craft a real preserves machine from starter wood and stone")
			await tap(KEY_ESCAPE)
	if not exit_home(): finish(); return
	if walk(machine_site(1)):
		await tap(KEY_E)
		check(count_icon(4001)==0 and state().get("machines",[]).size()==1,"Place crafted machine at actual Core site")
	if walk(field(0).get("pos")):
		await tap(KEY_E)
		check(field(0).get("tilled",false),"E hoes uncultivated ground")
		if select_icon(3006): await tap(KEY_E)
		check(field(0).get("fertilized",false) and count_icon(3006)==0,"Fertilizer applies to the actual field")
		var summer_seeds := count_icon(1002)
		var energy := float(state().get("stamina",0))
		if select_icon(1002): await tap(KEY_E)
		check(int(field(0).get("crop",-1))==0 and count_icon(1002)==summer_seeds and float(state().get("stamina",0))==energy,"Wrong-season planting preserves field, seeds and energy")
	for index: int in range(4):
		if not walk(field(index).get("pos")): finish(); return
		if not bool(field(index).get("tilled",false)): await tap(KEY_E)
		if not select_icon(1001): finish(); return
		await tap(KEY_E)
		check(int(field(index).get("crop",0))==1,"Plant selected starter crop")
	await capture("seedlings")
	if not await grow_fields([0,1,2,3]): finish(); return
	walk(field(3).get("pos"))
	await capture("ready-spring")
	var planted: Array = state().get("farm",[]).duplicate(true)
	check(game.bridge.save_game().get("ok",false) and game.bridge.load_game().get("ok",false),"Save and reload mature field")
	check(state().get("farm",[])==planted,"Growth, water, fertilizer and crop data survive reload")
	for index: int in range(4):
		walk(field(index).get("pos"))
		await tap(KEY_E)
	check(count_icon(2001)>=5,"Fertilized harvest retains the real bonus yield")
	if select_icon(2001):
		await tap(KEY_TAB)
		await click_control(game.ui._bag_cells[int(state().get("hotbar",0))])
		await capture("crop-backpack")
		await tap(KEY_ESCAPE)
	if select_icon(2001) and walk(machine_site(1)):
		var greens := count_icon(2001)
		await tap(KEY_E)
		check(count_icon(2001)==greens-1,"Put exactly one actual crop into preserves machine")
		var processing: Array = state().get("machines",[]).duplicate(true)
		await tap(KEY_E)
		check(state().get("machines",[])==processing and count_icon(2001)==greens-1,"Busy machine cannot overwrite or consume another input")
		check(game.bridge.save_game().get("ok",false) and game.bridge.load_game().get("ok",false),"Save and reload an in-flight process")
		check(state().get("machines",[])==processing,"Pending input, output and ready date persist")
		walk(machine_site(1)+Vector2(0,8))
		await capture("preserves-working")
		if not await sleep_morning() or not exit_home(): finish(); return
		if walk(machine_site(1)+Vector2(0,8)):
			check(state().get("machines",[])[0].get("ready",false),"Preserves complete after normal sleep")
			await capture("preserves-ready")
			await tap(KEY_E)
			check(count_icon(4008)==1,"Collect correctly named and illustrated pickle product")
	var money := int(state().get("money",0))
	check(ship_harvests()>=5,"Ship actual first harvest")
	check(int(state().get("money",0))==money,"Shipping waits until next morning to pay")
	if not await sleep_morning() or not exit_home(): finish(); return
	check(int(state().get("money",0))==money+shipping_value and int(state().get("shipping_count",-1))==0,"Next morning settles exact crop value and quality once")
	print("FARMING_FIRST_HARVEST ",state().get("clock")," money=",state().get("money"))
	# Sell starter raw materials through the real shop to fund new seed varieties.
	if walk(place("shop")):
		game.bridge.interact()
		if walk(Vector2(80,48)):
			game.bridge.interact()
			check(game.bridge.sell(1).get("ok",false),"Ordinary raw-material trade funds seed purchases")
		if walk(Vector2(80,88)): game.bridge.interact()
	game._refresh()
	for season: int in range(4):
		phase = "wait for cart season %d" % season
		var days := 0
		while (int(state().get("season",-1))!=season or not bool(state().get("cart_today",false))) and days<120:
			if not await sleep_morning() or not exit_home(): finish(); return
			days += 1
		if not check(days<120,"Reach ordinary weekly cart in each season"): finish(); return
		if not walk(place("cart")): finish(); return
		await tap(KEY_E)
		check(game.ui.modal_kind()=="seeds","Real peddler opens seed shop")
		var catalog: Array = game.bridge.seed_cart().get("varieties",[])
		check(catalog.size()==7,"Seven seasonal crops are actually listed")
		for purchase: int in range(7):
			var missing := false
			for variety: Dictionary in game.bridge.seed_cart().get("varieties",[]):
				if int(variety.get("owned",0))==0: missing = true
			if not missing: break
			var offer: Dictionary = game.bridge.seed_cart()
			if not check(offer.get("can_buy",false),"Real farm earnings cover next seed purchase"): finish(); return
			var before_money := int(state().get("money",0))
			if purchase==0: await click_control(find_button(game.ui._modal_layer,"买这一份"))
			else: await tap(KEY_E)
			check(int(state().get("money",0))==before_money-int(offer.get("price",24)),"UI seed purchase pays exact Core price")
		await capture("seed-cart-%d" % season)
		await tap(KEY_ESCAPE)
		for index: int in range(7):
			var id := int(catalog[index].get("crop"))
			if not select_icon(1000+id) or not walk(field(index).get("pos")): finish(); return
			if not bool(field(index).get("tilled",false)): await tap(KEY_E)
			await tap(KEY_E)
			if not check(int(field(index).get("crop",0))==id,"Plant actual seasonal variety "+str(id)): finish(); return
		if not await grow_fields([0,1,2,3,4,5,6]): finish(); return
		walk(field(3).get("pos"))
		await capture("field-season-%d" % season)
		for index: int in range(7):
			var id := int(field(index).get("crop",0))
			walk(field(index).get("pos"))
			await tap(KEY_E)
			check(int(field(index).get("crop",-1))==0 and count_icon(2000+id)>0,"Harvest reaches actual inventory with correct produce icon")
			harvested[id] = true
		check(ship_harvests()>=7,"Ship seasonal harvests")
		money = int(state().get("money",0))
		if not await sleep_morning() or not exit_home(): finish(); return
		check(int(state().get("money",0))==money+shipping_value,"Every shipped crop's quality value is paid on the next morning")
		print("FARMING_SEASON ",season," crops=",harvested.size()," money=",state().get("money")," ",state().get("clock"))
	check(harvested.size()==28 and harvested.has(27) and harvested.has(28),"All 28 seasonal crops, including rice and beet, actually grown and harvested")
	finish()

func finish() -> void:
	print("FARMING_FLOW checks=",checks," steps=",steps," crops=",harvested.size()," failures=",failures," directory=",directory)
	if is_instance_valid(monitor):
		monitor.stop()
		monitor.queue_free()
	game._shutdown_audio()
	var audio_deadline := Time.get_ticks_usec() + 500000
	while Time.get_ticks_usec() < audio_deadline: await process_frame
	game.queue_free()
	game = null
	await process_frame
	await process_frame
	quit(1 if failures else 0)
