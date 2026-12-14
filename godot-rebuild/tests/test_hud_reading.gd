extends SceneTree
## Reflow at physical display sizes. Start with the live interface, then
## stress the longest labels with controlled snapshots. No saved progress.
const SIZES := [Vector2i(960,540),Vector2i(1024,768),Vector2i(1280,720),
	Vector2i(1366,768),Vector2i(1440,900),Vector2i(1680,720),Vector2i(1920,1080),
	Vector2i(2048,1536),Vector2i(2560,1440),Vector2i(3440,1440)]
var vp := SubViewport.new()
var b: Object
var ui := preload("res://SampleUI.gd").new()
var failures := 0
var checks := 0
var views := 0

func _initialize() -> void:
	call_deferred("run")

func verify(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20: printerr("HUD_FAIL ", vp.size, " ", why)

func check_text(label: Label) -> void:
	if not label.is_visible_in_tree(): return
	var box := label.get_global_rect()
	var font := label.get_theme_font("font")
	var px := label.get_theme_font_size("font_size")
	var page := Rect2(Vector2.ZERO,Vector2(vp.size))
	verify(px*label.get_global_transform().get_scale().x >= 11.99, "tiny glyphs "+label.text)
	verify(page.grow(.01).encloses(box), "outside viewport "+label.text)
	verify(label.get_visible_line_count() >= label.get_line_count(),"line loss "+label.text)
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var w := font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		verify(w<=label.size.x+.5, "clipped %s %.1f/%.1f" % [label.text,w,label.size.x])

func inspect() -> void:
	views += 1
	var calendar: Control = ui._date.get_parent().get_parent()
	for label: Label in [ui._tide_shortcut,ui._tide_meta,ui._date,ui._money,ui._weather,ui._energy,ui._scene_name,ui._hotbar_names,ui._controls_pill.get_child(0)]:
		check_text(label)
	for line: Label in ui._objective_lines: check_text(line)
	for chip: Label in ui._status_chip_labels: check_text(chip)
	verify(not ui._tide_sign.get_rect().intersects(ui._scene_pill.get_rect()), "tide vs location")
	verify(ui._tide_sign.get_rect().end.y <= ui._farm_panel.position.y,"tide vs farm")
	verify(calendar.get_rect().end.y <= ui._objective_panel.position.y,"date vs goals")
	verify(ui._objective_panel.get_rect().end.y <= ui._precast_panel.position.y,"goals vs bait")
	verify(ui._controls_pill.get_child(0).get_line_count() <= 2, "key guide fits in two lines")
	verify(ui._controls_pill.get_global_rect().end.y<=vp.size.y+.01,"guide on screen")
	verify(ui._objective_panel.get_rect().encloses(ui._objective_toggle.get_rect()),"toggle in header")
	verify(ui._objective_toggle.get_global_rect().end.y<=ui._objective_lines[0].get_global_rect().position.y+.01,"toggle vs first goal")
	verify(ui._date.get_global_rect().end.x<=ui._season_crest.get_global_rect().position.x+.01, "date vs crest")

func run() -> void:
	vp.size=SIZES[0]
	root.add_child(vp)
	vp.add_child(ui)
	ui.build_ui(load("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"),Callable())
	b=ClassDB.instantiate("TideGameBridge")
	b.new_game(20261106)
	var day: Dictionary=b.snapshot()
	for size: Vector2i in SIZES:
		vp.size=size
		ui._resize()
		for mode: int in range(6):
			var s: Dictionary=day.duplicate(true)
			if mode:
				s.clock="冬28日 23:59"
				s.ecology_percent=100
				s.money=2147483647
				s.stamina=18.0
				s.weather="大风"
				s.is_spring_tide=true
				s.festival_name="水母夜"
				s.festival_open=true
				s.festival_missing_slots=3
				s.pending_profession_skill=1
				s.pending_profession_tier=10
				match mode:
					2,3:
						s.tide_phase="正在涨潮"
						s.flats_walkable=true
						s.tide_early_rise=mode==2
					4:
						s.weather="台风"
						s.tide_typhoon_surge=true
					5:
						s.minute=1410
						s.next_low_tide_minute=70
			ui.set_tide_bell(mode==1)
			ui.refresh(s)
			await process_frame
			await process_frame
			inspect()
	print("HUD_READING views=",views," checks=",checks," failures=",failures)
	vp.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)
