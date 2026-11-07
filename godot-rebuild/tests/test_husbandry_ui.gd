extends SceneTree

# UI-only dictionary fixtures. Real Bridge, input and rendered-window checks are
# separate integration work and must not be inferred from this test.
const UIScript = preload("res://SampleUI.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("HUSBANDRY_UI_FAIL: ", what)

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var ui = UIScript.new()
	viewport.add_child(ui)
	# Load the source font directly so this test does not depend on a prior
	# editor import or silently pass after ResourceLoader reports an error.
	var font_path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	check(FileAccess.file_exists(font_path), "source font exists")
	if not FileAccess.file_exists(font_path):
		viewport.queue_free()
		quit(1)
		return
	var font := FontFile.new()
	var font_error := font.load_dynamic_font(font_path)
	check(font_error == OK and font.has_char(0x5b75), "source font loads and contains the incubation glyph")
	if font_error != OK or not font.has_char(0x5b75):
		viewport.queue_free()
		quit(1)
		return
	ui.build_ui(font, Callable())
	var animals := [
		{"index": 8, "name": "小羊", "fed": true, "petted": true, "mood": 999, "produce_ready": true, "product_name": "羊奶", "outside": true, "incubating": true, "incubate_days": 2, "can_care": false, "can_collect": false},
		{"index": 2, "name": "棕鸡", "fed": false, "petted": true, "mood": 19, "produce_ready": false, "outside": false, "incubating": false, "can_care": true, "can_collect": false}
	]
	var state := {"husbandry": {"available": true, "area": "barn", "focused_index": 8, "animals": animals}}
	var before := state.duplicate(true)
	ui.refresh(state)
	await process_frame
	check(state == before, "display does not mutate snapshot")
	check(ui._husbandry_panel.visible, "focused animal card visible")
	check(ui._husbandry_lines[0].text == "小羊", "select by real index, not array position")
	check("孵化" in ui._husbandry_lines[1].text and "2" in ui._husbandry_lines[1].text, "egg shows real two-day countdown")
	check(ui._husbandry_lines[2].text.is_empty() and ui._husbandry_lines[3].text.is_empty() and ui._husbandry_lines[4].text.is_empty(), "egg hides dirty adult care, high mood and product flags")
	for days in [1, 0]:
		animals[0].incubate_days = days
		ui.refresh(state)
		check(ui._husbandry_lines[1].text == "孵化剩余 %d 天" % days, "egg shows actual remaining days %d" % days)
	animals[0].incubate_days = "2"
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and ui._husbandry_lines[2].text.is_empty(), "malformed countdown is not inferred")
	animals[0].incubate_days = 2
	animals[0].incubating = false
	animals[0].can_care = true
	animals[0].can_collect = true
	ui.refresh(state)
	check("已喂食" in ui._husbandry_lines[1].text and "已抚摸" in ui._husbandry_lines[1].text, "hatched animal uses actual fed and petted flags")
	check("999" in ui._husbandry_lines[2].text and "羊奶" in ui._husbandry_lines[3].text, "adult mood and collectible product use snapshot")
	check(ui._husbandry_lines[4].text.is_empty(), "hatching removes stale incubation text")
	animals[0].can_care = false
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and not "羊奶" in str(ui._husbandry_lines[3].text), "contradictory care and collect flags cannot claim harvest")
	animals[0].can_care = "false"
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and not "羊奶" in str(ui._husbandry_lines[3].text), "string care flag is not converted to true")
	animals[0].erase("can_care")
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and not "羊奶" in ui._husbandry_lines[3].text, "missing care flag cannot claim care or harvest")
	animals[0].can_care = true
	animals[0].produce_ready = false
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[3].text, "contradictory ready and collect flags do not claim harvest")
	animals[0].erase("produce_ready")
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[3].text, "missing ready state does not claim harvest")
	animals[0].produce_ready = true
	animals[0].can_collect = "false"
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[3].text, "malformed collect permission is unknown")
	animals[0].erase("can_collect")
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[3].text, "missing collect permission is unknown")
	animals[0].can_collect = false
	ui.refresh(state)
	check("暂无可收" in ui._husbandry_lines[3].text, "false collect permission does not assert progress")
	animals[0].incubating = "false"
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and ui._husbandry_lines[2].text.is_empty() and ui._husbandry_lines[3].text.is_empty(), "string phase is unknown and cannot display adult data")
	animals[0].incubating = 0
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and ui._husbandry_lines[2].text.is_empty(), "integer phase is not a bool")
	animals[0].erase("incubating")
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and ui._husbandry_lines[2].text.is_empty(), "missing phase cannot display adult data")
	animals[0].incubating = false
	animals[0].can_collect = true
	animals[0].fed = "false"
	animals[0].petted = null
	animals[0].mood = "999"
	ui.refresh(state)
	check("未知" in ui._husbandry_lines[1].text and "已喂食" not in ui._husbandry_lines[1].text and "已抚摸" not in ui._husbandry_lines[1].text, "malformed daily flags are unknown")
	check("未知" in ui._husbandry_lines[2].text, "malformed mood is unknown")
	state.husbandry.focused_index = 2
	ui.refresh(state)
	check(ui._husbandry_lines[0].text == "棕鸡" and "未喂食" in ui._husbandry_lines[1].text, "switch to other focused animal")
	check("暂无可收" in ui._husbandry_lines[3].text and ui._husbandry_lines[4].text.is_empty(), "old ready/incubation fields cleared")
	state.husbandry.focused_index = -1
	ui.refresh(state)
	check(ui._husbandry_lines[0].text == "畜棚" and not "棕鸡" in ui._husbandry_lines[0].text, "no query target does not imply animal")
	state.husbandry.focused_index = 999
	ui.refresh(state)
	check(ui._husbandry_lines[0].text == "畜棚", "unknown index is not treated as an animal")
	state.husbandry.animals = []
	state.husbandry.area = "coop"
	ui.refresh(state)
	check(ui._husbandry_lines[0].text == "鸡舍" and ui._husbandry_lines[1].text == "暂无动物", "empty coop state")
	state.husbandry.area = "farm"
	ui.refresh(state)
	check(not ui._husbandry_panel.visible, "outside supported shed hides card")
	state.husbandry.area = "barn"
	state.husbandry.available = false
	ui.refresh(state)
	check(not ui._husbandry_panel.visible, "unavailable data hides card")
	state.husbandry.available = true
	state.husbandry.animals = animals
	state.husbandry.focused_index = 8
	state["mine"] = {"floor": 1, "weapon_name": "木杆"}
	ui.refresh(state)
	check(not ui._husbandry_panel.visible and ui._farm_panel.visible, "existing context retains priority")
	state.erase("mine")
	ui.refresh(state)
	var e := InputEventKey.new()
	e.pressed = true
	e.physical_keycode = KEY_E
	check(not ui.handle_key(e), "E remains available for world interaction")
	ui.show_sleep()
	ui.refresh(state)
	check(not ui._husbandry_panel.visible and ui.modal_kind() == "sleep", "sleep modal hides card")
	ui.close_modal()
	ui.refresh(state)
	check(ui._husbandry_panel.visible, "card restores after sleep")
	ui.show_progress_guard("quit")
	ui.refresh(state)
	check(not ui._husbandry_panel.visible and ui.progress_guard_kind() == "quit", "progress guard hides card")
	ui.close_progress_guard()
	ui.refresh(state)
	check(ui._husbandry_panel.visible, "card restores after guard")
	check(ui._husbandry_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "card does not block map input")
	for dimensions: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = dimensions
		ui._resize()
		await process_frame
		await process_frame
		var factor: float = ui._root.scale.x
		var bounds := Rect2(ui._root.position + ui._husbandry_panel.position * factor, ui._husbandry_panel.size * factor)
		check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(bounds), "card fits viewport " + str(dimensions))
		check(not ui._husbandry_panel.get_rect().intersects(ui._battle_panel.get_rect()), "card avoids battle panel " + str(dimensions))
		check(ui._husbandry_panel.size.y <= 176.0, "fixed card height " + str(dimensions))
		for line: Label in ui._husbandry_lines:
			check(line.mouse_filter == Control.MOUSE_FILTER_IGNORE, "text does not block map input")
	print("HUSBANDRY_UI_FIXTURE checks=%d failures=%d" % [checks, failures])
	viewport.queue_free()
	quit(1 if failures else 0)
