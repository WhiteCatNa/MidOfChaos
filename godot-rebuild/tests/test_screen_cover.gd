extends SceneTree
## The world extends past the 16:9 design canvas. Sheets keep that canvas,
## while a blocking fade and the return screen must cover *all* the world.
var checks := 0
var failures := 0
var vp := SubViewport.new()
var ui := preload("res://SampleUI.gd").new()
const SIZES := [Vector2i(960,540),Vector2i(1024,768),Vector2i(1440,900),
	Vector2i(1680,720),Vector2i(1920,1080),Vector2i(3440,1440),Vector2i(1279,801),
	Vector2i(1661,923),Vector2i(1366,768),Vector2i(3840,1080),Vector2i(1280,720)]

func _initialize() -> void:
	call_deferred("run")

func verify(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("COVER_FAIL ",why," at ",vp.size)

func covers(node: Control) -> void:
	var world := Rect2(Vector2.ZERO,Vector2(vp.size))
	var actual := node.get_global_rect()
	verify(node.is_visible_in_tree() and node.mouse_filter==Control.MOUSE_FILTER_STOP, node.name+" blocks input")
	verify(actual.grow(0.001).encloses(world),node.name+" covers "+str(actual))
	verify(world.grow(0.001).encloses(actual),node.name+" aligned edges")

func validate(stage: String) -> void:
	var world := Rect2(Vector2.ZERO,Vector2(vp.size))
	var base := ui._root.get_global_rect()
	verify(base.get_center().distance_to(world.get_center()) < .001 and world.grow(.001).encloses(base),"centered 16:9 UI")
	match stage:
		"bag": covers(ui._shade)
		"notes": covers(ui._note_feedback_shade)
		_:
			var guard := ui._progress_guard_layer
			if stage == "startup":
				var art: TextureRect = guard.get_node("TitleHarborBackdrop")
				covers(art)
				verify(art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "preserve backdrop aspect")
			covers(guard.get_node("ProgressGuardShade"))
			var sheet: Control = guard.get_node("ProgressGuardPanel")
			verify(world.encloses(sheet.get_global_rect()), "card inside world")
			verify(sheet.get_global_rect().get_center().distance_to(world.get_center()) < .001, "card centered")

func run() -> void:
	vp.size = Vector2i(1600,720)
	root.add_child(vp)
	vp.add_child(ui)
	ui.build_ui(load("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"),Callable())
	ui.refresh({"inventory":[],"hotbar":0,"money":0})
	await process_frame
	for stage: String in ["bag","notes","quit","overwrite","startup"]:
		if stage=="bag": ui.open_bag()
		elif stage=="notes":
			ui.show_note_feedback([{"note_id":0,"content_key":"secret_note:0","title":"潮声"}],[])
			ui._toggle_note_feedback()
		else: ui.show_progress_guard(stage,{"has_save":true})
		await process_frame
		validate(stage)
		for size: Vector2i in SIZES:
			vp.size = size
			await process_frame
			validate(stage)
		if stage=="bag": ui.close_modal()
		elif stage=="notes": ui.clear_note_feedback()
		else: ui.close_progress_guard()
		vp.size = Vector2i(1600,720)
		await process_frame
	vp.queue_free()
	await process_frame
	print("COVER stages=5 views=",5*(SIZES.size()+1)," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
