extends "test_hud_edges.gd"
## UI-only layout fixtures. Supply explicit positions and projected camera for
## multiple display shapes. The coast journeys separately walk these routes.

func check_at(state: Dictionary, at: Vector2, expect_raised: bool) -> void:
	state.player = at
	var size := Vector2(vp.size)
	var zoom := 4. * minf(size.x/1280.,size.y/720.)
	var half := size / (2.*zoom)
	var center := (at - Vector2(0,10)).clamp(half, Vector2(640,360) - half)
	vp.canvas_transform = Transform2D(0.,Vector2(zoom,zoom),0.,size*.5 - center*zoom)
	ui.refresh(state)
	await process_frame
	var dock: Control = ui._hotbar[0].get_parent().get_parent()
	verify(ui._south_hud.raised == expect_raised, "mode at " + str(at))
	var feet := vp.canvas_transform * at
	var controls: Array[Control] = [dock,ui._hotbar_names,ui._south_hud._journal,ui._south_hud._map,ui._camera_button,
		ui._pasture_entry,ui._skills_badge,ui._prompt,ui._controls_pill,ui._objective_panel,ui._husbandry_panel,
		ui._farm_panel,ui._tide_sign]
	for i: int in controls.size():
		var first := controls[i]
		if not first.is_visible_in_tree(): continue
		var a := first.get_global_rect()
		verify(Rect2(Vector2.ZERO,size).grow(.5).encloses(a), "inside edges " + first.name)
		verify(not a.has_point(feet), "feet free at " + str(at) + " " + first.name)
		for j: int in range(i+1,controls.size()):
			var second := controls[j]
			if not second.is_visible_in_tree(): continue
			verify(not a.intersects(second.get_global_rect()), "%s / %s at %s" % [first.name,second.name,at])
	slot = -1
	await click(ui._hotbar[6])
	verify(slot==6, "actual slot at " + str(at))

func run() -> void:
	vp.size = SIZES[0]
	root.add_child(vp)
	vp.add_child(ui)
	ui.build_ui(load("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"),Callable())
	ui.command.connect(func(kind:String,payload:Dictionary) -> void:
		if kind == "select_hotbar": slot=payload.slot)
	var bridge: Object = ClassDB.instantiate("TideGameBridge")
	bridge.new_game(20261106)
	var original: Dictionary = bridge.snapshot().duplicate(true)
	var pasture: Dictionary = original.duplicate(true)
	pasture.husbandry = {"available":true,"can_release_animals":false,"can_bring_in_animals":false,
		"area":"","focused_area":1,"focused_index":0,"animals":[
			{"area_id":0,"index":0,"name":"白鸡","incubating":false,"can_care":true,"mood":45},
			{"area_id":1,"index":0,"name":"山羊","incubating":false,"can_care":true,"mood":75}]}
	pasture.prompt = {"title":"山羊","verb":"喂","kind":35,"pos":Vector2(99,309)}
	var quarry: Dictionary = original.duplicate(true)
	quarry.prompt = {"title":"采石","verb":"未修好","kind":73,"pos":Vector2(586,322)}
	var shore: Dictionary = original.duplicate(true)
	shore.prompt = {"title":"回家","verb":"进屋","kind":2,"pos":Vector2(60,235)}
	for size: Vector2i in SIZES:
		vp.size = size
		await process_frame
		await check_at(pasture,Vector2(99,309),true)
		verify(ui._husbandry_panel.visible and ui._husbandry_lines[0].text=="山羊","identify by both house and index")
		await check_at(quarry,Vector2(586,322),true)
		await check_at(quarry,Vector2(600,346),true)
		await check_at(quarry,Vector2(580,311),true)
		await check_at(shore,Vector2(221,276),false)
		await check_at(shore,Vector2(221,319),true)
		await check_at(shore,Vector2(221,300),true)
		await check_at(shore,Vector2(221,289),false)
		await check_at(shore,Vector2(290,316),true)
		await check_at(shore,Vector2(326,316),true)
		await check_at(shore,Vector2(338,302),false)
		await check_at(shore,Vector2(60,235),false)
		near(size.y - ui._camera_button.get_global_rect().end.y,22.*minf(size.x/1280.,size.y/720.),"original bottom")
	print("SOUTH_HUD views=",SIZES.size()," checks=", checks, " failures=", failures)
	bridge = null
	vp.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)
