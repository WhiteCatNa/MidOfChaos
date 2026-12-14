extends "coast_journey.gd"
## Resize a real Window with the project's default canvas stretch.
## Use a headless display to leave desktop windows untouched.
const SIZES := [Vector2i(960,540),Vector2i(1024,768),Vector2i(1680,720),
	Vector2i(1440,900),Vector2i(2560,1080),Vector2i(1080,1080),
	Vector2i(1280,720),Vector2i(1366,768),Vector2i(3440,1440),Vector2i(5120,1440)]
var views := 0

func check_window(tag: String) -> void:
	views+=1
	var rect := root.get_visible_rect()
	var surface := Rect2(Vector2.ZERO,Vector2(root.size))
	var layer := root.get_final_transform()
	var canvas := root.get_canvas_transform()
	var drawn := layer * rect
	var pos: Vector2 = snap().player
	var feet: Vector2 = layer * (canvas * pos)
	var k := minf(root.size.x / 1280.,root.size.y / 720.)
	var ui: CanvasLayer = game.ui
	var title := layer * (ui._date.get_parent().get_parent() as Control).get_global_rect()
	var keys := layer * (ui._controls_pill as Control).get_global_rect()
	var trace := "%s @ %s " % [tag,root.size]
	check(drawn.position.length()<=1. and drawn.end.distance_to(surface.end)<=1.5,trace+"no black bars "+str(drawn))
	check(absf(layer.x.length()-k)<.002 and absf(layer.y.length()-k)<.002,trace+"preserve scale")
	check(absf(title.position.y-22.*k)<1. and absf(keys.end.x-surface.end.x+24.*k)<1.,trace+"calendar & keys")
	check(surface.has_point(feet),trace+"feet visible")
	check(ui._hud.get_global_rect().size.distance_to(rect.size)<.01,trace+"full HUD")
	if game.state.scene_key=="overworld":
		var world := Rect2(Vector2.ZERO,snap().layout_geometry.world_size)
		var visible := canvas.affine_inverse()*rect
		check(world.grow(.6/k).encloses(visible),trace+"in map "+str(visible))
		check(feet.distance_to((layer*canvas)*game.world_view._snap_point(pos))<k*3.,trace+"feet alignment")
		var recovered := canvas.affine_inverse()*(layer.affine_inverse()*feet)
		check(recovered.distance_to(pos)<.01,trace+"inverse click")
	else:
		check(game.camera.position==Vector2(80,52) and game.camera.zoom==Vector2(6,6), trace+"stable room camera")
	if ui._shade.visible:
		var cover := layer * (ui._shade as Control).get_global_rect()
		check(cover.position.distance_to(drawn.position)<.1 and cover.size.distance_to(drawn.size)<.2,trace+"modal to last pixel")
	if game._framing:
		check(not ui._root.is_visible_in_tree(), trace+"HUD off during V")

func sizes(tag:String) -> void:
	var origin := snap()
	for size:Vector2i in SIZES:
		root.size=size
		await process_frame
		await process_frame
		check_window(tag)
	check(origin.minute==snap().minute and origin.player==snap().player,tag+"resize does not advance clock or move player")

func scenario() -> void:
	if not check(DisplayServer.get_name()=="headless","use --headless"): return
	if not check(root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,"authentic canvas stretch"): return
	await sizes("cottage")
	await key(KEY_TAB)
	check(game.ui.modal_kind()=="bag","basket open")
	await sizes("basket")
	await key(KEY_ESCAPE)
	walk(snap().fruit_trees[0].pos)
	await sizes("west")
	walk(snap().fruit_trees[-1].pos)
	await sizes("south")
	if not await go("home","home"): return
	await sizes("room")
	if not await back(): return
	for pt: Dictionary in snap().layout_geometry.fish_sites:
		if pt.id=="fish_ocean":
			walk(pt.standing)
			break
	await sizes("pier")
	await key(KEY_V)
	check(game._framing,"V entered")
	await sizes("viewfinder")
	await key(KEY_ESCAPE)
	check(not game._framing,"V exited")
	print("WINDOW_ASPECT views=",views)
