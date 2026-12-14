extends SceneTree
## The game fills the viewport. Check pixel distances from the actual
## display edges, including input landing in the old 16:9 margins.
const SIZES := [Vector2i(960,540), Vector2i(1024,768), Vector2i(1680,720),
	Vector2i(1440,900), Vector2i(3440,1440), Vector2i(2048,1536),
	Vector2i(1366,768), Vector2i(1280,720), Vector2i(1001,687)]
var checks := 0
var failures := 0
var ui := preload("res://SampleUI.gd").new()
var vp := SubViewport.new()
var slot := -1
var shipping := 0

func _initialize() -> void: call_deferred("run")

func verify(ok: bool, clue: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures < 16: printerr("EDGE_UI_FAIL ",vp.size," ",clue)

func near(x: float, expected: float, area: String) -> void:
	verify(absf(x-expected)<.1,"%s %.2f/%.2f" % [area,x,expected])

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	vp.push_input(move,true)
	for down: bool in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = point
		ev.global_position = point
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		vp.push_input(ev,true)
		await process_frame

func run() -> void:
	vp.size=SIZES[0]
	root.add_child(vp)
	vp.add_child(ui)
	ui.build_ui(load("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"),Callable())
	var b: Object = ClassDB.instantiate("TideGameBridge")
	b.new_game(20261106)
	var s: Dictionary = b.snapshot()
	var sc: Dictionary = s.duplicate(true)
	sc.prompt={"title":"钓点","verb":"钓","is_fishing_precast_target":true}
	sc.fishing={"active":false,"paused":false,"prepared_bait_name":"鱼饵","prepared_bait_count":6,"prepared_bait_effect_text":"每秒回退12个百分点。"}
	var book: Dictionary = s.duplicate(true)
	book.prompt={"title":"出货箱","verb":"放入","kind":21}
	ui.shipping_book_available = true
	ui.command.connect(func(kind:String, payload:Dictionary) -> void:
		if kind=="shipping_book": shipping += 1
		if kind=="select_hotbar": slot = payload.slot)
	var calendar: Control = ui._date.get_parent().get_parent()
	var dock: Control = ui._hotbar[0].get_parent().get_parent()
	for size: Vector2i in SIZES:
		vp.size=size
		ui.refresh(sc)
		ui.show_message("潮水正退，留心脚边。")
		await process_frame
		await process_frame
		var k := minf(size.x/1280.,size.y/720.)
		near(ui._tide_sign.get_global_rect().position.y,22*k,"tide top")
		near(ui._tide_sign.get_global_rect().position.x,24*k,"tide left")
		near(size.x-calendar.get_global_rect().end.x,24*k,"date right")
		near(size.x-ui._objective_panel.get_global_rect().end.x,24*k,"goal right")
		near(ui._notice.get_global_rect().position.y,20*k,"toast top")
		near(ui._notice.get_global_rect().get_center().x,size.x*.5,"toast centre")
		near(dock.get_global_rect().get_center().x,size.x*.5,"dock centre")
		near(size.y-dock.get_global_rect().end.y,14*k,"dock bottom")
		near(size.y-ui._camera_button.get_global_rect().end.y,22*k,"V bottom")
		near(size.x-ui._controls_pill.get_global_rect().end.x,24*k,"keys right")
		near(size.y-ui._controls_pill.get_global_rect().end.y,15*k,"keys bottom")
		near(size.x-ui._precast_panel.get_global_rect().end.x,24*k,"bait right")
		near(size.y-ui._precast_panel.get_global_rect().end.y,180*k,"bait bottom")
		near(size.x-ui._prompt.get_global_rect().end.x,24*k,"prompt right")
		near(size.y-ui._prompt.get_global_rect().end.y,98*k,"prompt bottom")
		verify(ui._precast_panel.visible and ui._prompt.visible,"spot prompt and bait visible")
		verify(not ui._precast_panel.get_global_rect().intersects(ui._prompt.get_global_rect()),"no overlap")
		verify(not ui._prompt.get_global_rect().intersects(ui._controls_pill.get_global_rect()),"above keys")
		var old: bool = ui._objective_panel.visible
		await click(ui._objective_toggle)
		verify(old and not ui._objective_panel.visible,"collapse at edge")
		await click(ui._objective_toggle)
		verify(ui._objective_panel.visible,"restore at edge")
		slot=-1
		await click(ui._hotbar[5])
		verify(slot==5,"hotbar input")
		ui.refresh(book)
		await process_frame
		var prior := shipping
		await click(ui._prompt)
		verify(shipping==prior+1,"open shipping book")
		ui.set_viewfinder(true)
		near(ui._photo_guide.get_global_rect().position.y,roundf(size.y-90*k),"viewfinder bottom")
		verify(not ui._hud.is_visible_in_tree(),"hidden in viewfinder")
		ui.set_viewfinder(false)
		verify(ui._hud.is_visible_in_tree(),"restored HUD")
	print("HUD_EDGE views=", SIZES.size()," checks=",checks," failures=",failures)
	vp.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)
