extends "coast_journey.gd"
## Tap the rendered badge, not the point under its owner's feet. The same
## morning starts both routes, retrieved via a real save and load.
var taps := 0
var displaced := 0

func target_is(q: Dictionary, a: Dictionary) -> bool:
	return q.get("kind") == 35 and q.get("index") == a.index and q.get("animal_area") == a.area_id

func current(a: Dictionary) -> Dictionary:
	for row: Dictionary in snap().husbandry.animals:
		if row.index == a.index and row.area_id == a.area_id: return row
	return {}

func count_item(id: int) -> int:
	var result := 0
	for item: Dictionary in snap().inventory:
		if item.id == id or id < 0: result += item.count
	return result

func tap(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	game.camera.force_update_scroll()
	var screen := root.get_canvas_transform() * at
	if not check(root.get_visible_rect().has_point(screen), "visible product"): return
	var motion := InputEventMouseMotion.new()
	motion.position = screen
	motion.global_position = screen
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = button
		press.pressed = down
		press.position = screen
		press.global_position = screen
		root.push_input(press, true)
		await process_frame
	for i: int in 300:
		if game.route.is_empty() or game.ui.is_modal_open(): break
		game._physics_process(.05)
	await process_frame
	taps += 1

func aim(a: Dictionary) -> Vector2:
	var view: Node = game.world_view
	var r: Rect2 = view._herd_stage.badge(a,view._time)
	var feet: Vector2 = view._herd_stage.feet(a)
	var sprite: Dictionary = view._art.livestock_animal(a.kind)
	var expected := feet - Vector2(0, sprite.canvas.y * .5 + 5.5)
	check(r.size == Vector2(8,8), "visible size " + a.name)
	check(r.get_center().distance_to(expected) <= 15.5, "near owner " + a.name)
	if r.get_center().distance_to(expected) <= .51:
		check(target_is(game._query_click_target(expected), a), "natural center " + a.name)
	else: displaced += 1
	for delta: Vector2 in [Vector2.ZERO,Vector2(-3, -3),Vector2(3, -3),Vector2(3, 3),Vector2(-3, 3)]:
		var q: Dictionary = game._query_click_target(r.get_center() + delta)
		check(target_is(q, a), "tap product " + a.name + " got " + str(q.get("title", "empty")))
	return r.get_center()

func collect(a: Dictionary, button := MOUSE_BUTTON_LEFT) -> bool:
	var initial := count_item(a.product_id)
	var total := count_item(-1)
	var source: String = snap().scene_key
	var before: Array = snap().husbandry.animals
	await tap(aim(a), button)
	if not check(snap().scene_key == source and not game.ui.is_modal_open() and game.route.is_empty(), "land at " + a.name): return false
	var row := current(a)
	if not check(not row.is_empty() and not row.produce_ready and row.petted and row.fed, "care for " + a.name): return false
	check(count_item(row.product_id) == initial + 1 and count_item(-1) == total + 1, "one matching product for " + row.name)
	check(not game.world_view._herd_stage.badge(row,0.).has_area(), "no stale badge for " + row.name)
	for other: Dictionary in before:
		if row.index == other.index and row.area_id == other.area_id: continue
		check(other == current(other), "no collateral changes to " + other.name)
	return true

func scenario() -> void:
	walk(place("coop"))
	if not check(game.bridge.save_game().ok, "save before pasture"): return
	if not check(game.bridge.let_out_animals().ok, "release"): return
	game._refresh()
	var herd: Array = snap().husbandry.animals
	if not check(herd.size() == 10, "ten outdoors"): return
	for row: Dictionary in herd:
		if row.can_collect: aim(row)
	# Alternate area 0 and area 1. The two houses reuse individual indices.
	for i: int in [0,5,1,6,2,7,3,8,4]:
		var a: Dictionary = herd[i]
		if not check(current(a).can_collect, "unused " + a.name): return
		if not await collect(a): return
	check(taps == 9, "all outdoor products")
	if not check(game.bridge.load_game().ok, "return to unharvested morning"): return
	game._refresh()
	for house: String in ["coop","barn"]:
		if not await go(house,house): return
		var room: Array = snap().husbandry.animals
		for row: Dictionary in room:
			if row.can_collect: aim(row)
		for row: Dictionary in room:
			if not row.can_collect: continue
			walk(row.pos)
			game.world_view.advance_time(.3)
			check(target_is(snap().prompt, row), "prompt has both keys " + row.name)
			if not await collect(row, MOUSE_BUTTON_RIGHT): return
		if not await back(): return
	check(taps == 18, "all indoor and outdoor products")
	print("PASTURE_TOUCH actions=", taps, " displaced projections=", displaced)
