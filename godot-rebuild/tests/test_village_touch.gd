extends "coast_journey.gd"
## Nearby doors and villagers overlap. Exercise real viewport clicks followed
## by normal collision, route replanning, dialogue and the same NPC identity.
const Touch = preload("res://VillageTouch.gd")
const CASES := [
	[Vector2(172,223),384], [Vector2(323,247),455], [Vector2(260,243),612],
	[Vector2(348,308),555], [Vector2(402,237),648], [Vector2(178,201),752]
]

func masks() -> void:
	var touch := Touch.new()
	var pixels := Image.create(6,4,false,Image.FORMAT_RGBA8)
	pixels.fill(Color.TRANSPARENT)
	pixels.fill_rect(Rect2i(0,0,3,4),Color.WHITE)
	var tex := ImageTexture.create_from_image(pixels)
	var actor := {"texture":tex,"rect":Rect2(3,4,3,2),"feet":Vector2(4.5,6),"villager":6,"mirror":false}
	var objs: Array[Dictionary] = [actor]
	var left := Vector2(3.5,5)
	var right := Vector2(5.5,5)
	check(touch.front(objs,left,Vector2.ZERO)==6,"opaque half of a hat")
	check(touch.front(objs,right,Vector2.ZERO)==Touch.MISS,"transparent half of a hat")
	actor.mirror = true
	check(touch.front(objs,left,Vector2.ZERO)==Touch.MISS,"turned hat transparent")
	check(touch.front(objs,right,Vector2.ZERO)==6,"turned hat opaque")
	var near := actor.duplicate()
	near.villager = 2
	objs.append(near)
	check(touch.front(objs,right,Vector2.ZERO)==2,"nearest drawn person wins")
	near.erase("villager")
	near.facade = "shop"
	near.feet = Vector2(4,24)
	check(touch.front(objs,right,Vector2(100,90))==Touch.MISS,"distant roof blocks a hidden face")
	check(touch.front(objs,right,Vector2(4,8))==6,"nearby cutaway reveals conversation")
	check(touch.front(objs,Vector2(6,6),Vector2.ZERO)==Touch.MISS,"outside the texture")

func until(minute: int) -> void:
	for i: int in 2000:
		if snap().minute >= minute: break
		game.bridge.tick(0.05)
	game._refresh()
	# Project through the camera and pick from the same rendered frame.
	await process_frame
	await process_frame

func point(world: Vector2) -> void:
	var screen := root.get_canvas_transform()*world
	check(root.get_visible_rect().has_point(screen),"target in view")
	var motion := InputEventMouseMotion.new()
	motion.position = screen
	motion.global_position = screen
	root.push_input(motion,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = screen
		event.global_position = screen
		event.pressed = down
		root.push_input(event,true)
		await process_frame
	for i: int in 220:
		if game.ui.is_modal_open() or game.route.is_empty(): break
		game._physics_process(0.05)

func reset_at(location: Vector2, minute: int) -> void:
	game.ui.close_modal()
	game._clear_route()
	game.bridge.new_game(20261106)
	game._refresh()
	walk(location)
	await until(minute)

func find_person(id: int) -> Dictionary:
	for n: Dictionary in snap().npcs:
		if n.id == id: return n
	return {}

# Use the camera and independent face geometry, never the hit result, to
# choose samples. A change to an NPC's route may put them behind the HUD.
func on_screen() -> Array[int]:
	var people: Array[int] = []
	var dims := root.get_visible_rect().size
	for n: Dictionary in snap().npcs:
		var face: Vector2 = n.pos-Vector2(0,9)
		var p: Vector2 = (root.get_canvas_transform()*face)/dims
		if p.y<0.18 or p.y>0.84 or p.x<0.03 or p.x>0.97: continue
		if p.x>0.73 and p.y<0.3: continue
		if p.x<0.30 and p.y<0.41: continue
		var behind := false
		for other: Dictionary in snap().npcs:
			if other.id==n.id or other.pos.y<=n.pos.y: continue
			if absf(other.pos.x-face.x)<4.5 and other.pos.y-face.y<14: behind = true
		if not behind: people.append(n.id)
	return people

func scenario() -> void:
	masks()
	var moving := 0
	var far := 0
	var clicked := 0
	var tested_cap := false
	var seen := {}
	for samples: Array in CASES:
		await reset_at(samples[0],samples[1])
		for id: int in on_screen():
			await reset_at(samples[0],samples[1])
			var n := find_person(id)
			if not check(not n.is_empty(),"live resident %d" % id): continue
			var at: Vector2 = n.pos-Vector2(0,9)
			if id == 6 and samples[1] == 384:
				tested_cap = true
				at = n.pos-Vector2(0,10)
				check(game.bridge.query_at(at).title == "渔具铺","shop doorway overlaps cap")
			if snap().player.distance_to(n.pos)>90.0: far += 1
			var picked: Dictionary = game._query_click_target(at)
			check(picked.get("kind")==1 and picked.get("index")==n.index,"face selects "+n.name)
			await point(at)
			var talked: Dictionary = game.ui._dialog
			check(game.ui.modal_kind()=="dialog" and talked.get("npc")==n.index and talked.get("name")==n.name,"same villager after approach "+n.name)
			check(snap().scene_key=="overworld" and game.route.is_empty(),"no accidental entry or stale chase")
			var after := find_person(id)
			if not after.is_empty() and after.pos.distance_to(n.pos)>4.0: moving += 1
			clicked += 1
			seen[id] = true
	check(tested_cap and seen.size()>=9,"doorway case and a range of residents")
	check(clicked>=21 and moving>=6 and far>=5,"moving and distant coverage")
	# The bare part of the door beside the cap must still take the player in.
	await reset_at(Vector2(172,223),384)
	var door := Vector2(214,239)
	check(game._query_click_target(door).get("title")=="渔具铺","open space at the shop door")
	await point(door)
	check(snap().scene_key=="shop","enter shop by the unoccupied door")
	print("VILLAGE_TOUCH talks=",clicked," moved=",moving," distant=",far," residents=",seen.keys())
