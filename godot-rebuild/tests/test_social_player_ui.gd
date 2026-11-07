extends SceneTree
# Headless UI contract and geometry; does not claim OS-window input coverage.
const UI = preload("res://SampleUI.gd")
var failures := 0
var checks := 0
var actions: Array = []

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("SOCIAL_PLAYER_UI_FAIL: ", text)

func key(ui: Node, code: int, shift := false) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.physical_keycode = code
	ev.shift_pressed = shift
	ui.handle_key(ev)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var font_path := OS.get_environment("MOC_SOCIAL_UI_FONT")
	if font_path.is_empty(): font_path = ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	if not FileAccess.file_exists(font_path):
		printerr("SOCIAL_PLAYER_UI_FAIL: font missing: ", font_path)
		quit(1)
		return
	var font := FontFile.new()
	if font.load_dynamic_font(font_path) != OK:
		printerr("SOCIAL_PLAYER_UI_FAIL: font cannot load: ", font_path)
		quit(1)
		return
	var required := "关系未知单身交往中与他人订婚已结婚好感潮花红线约会求婚天后礼赠继续阅读提示选择"
	for i in required.length():
		check(font.has_char(required.unicode_at(i)), "font glyph " + required.substr(i, 1))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var ui = UI.new()
	viewport.add_child(ui)
	ui.build_ui(font, Callable())
	ui.command.connect(func(action: String, payload: Dictionary) -> void: actions.append([action, payload]))
	for size: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = size
		ui._resize()
		ui.show_dialog({"npc": 2, "name": "海", "role": "", "can_trade": true, "can_marry": true, "hearts": 0, "relationship_state": "single", "tide_flower_count": 0, "keepsake_count": 0, "wedding_days_left": null, "lines": ["海边的风带来了很长很长的故事。", "尚未读过的下一句。"]})
		await process_frame
		await process_frame
		check(not ui._dialog_social_date.disabled and not ui._dialog_social_propose.disabled, "actions remain available with no items/hearts " + str(size))
		var nodes: Array = [ui._dialog_text, ui._dialog_social_panel, ui._dialog_gift, ui._dialog_trade, ui._dialog_social_date, ui._dialog_social_propose, ui._dialog_next]
		for node: Control in nodes:
			var tr := node.get_global_transform_with_canvas()
			var a := tr * Vector2.ZERO
			var b := tr * node.size
			check(Rect2(Vector2.ZERO, Vector2(size)).encloses(Rect2(a, b - a)), "control fits viewport " + str(size) + " " + node.name)
		check(ui._dialog_text.position.y + ui._dialog_text.size.y <= ui._dialog_gift.position.y, "body does not overlap actions")
		check(ui._dialog_trade.position.x + ui._dialog_trade.size.x <= ui._dialog_social_date.position.x and ui._dialog_social_date.position.x + ui._dialog_social_date.size.x <= ui._dialog_social_propose.position.x and ui._dialog_social_propose.position.x + ui._dialog_social_propose.size.x <= ui._dialog_next.position.x, "action buttons do not overlap")
		var body: String = ui._dialog_text.text
		ui._dialog_social_date.grab_focus()
		actions.clear()
		key(ui, KEY_ENTER)
		check(actions == [["date", {"npc": 2}]], "Enter executes focused date")
		var error := "这是一条来自核心的长错误。".repeat(50) + "完整结尾"
		ui.update_dialog_social({"ok": false, "code": "invalid_context", "message": error})
		await process_frame
		await process_frame
		check(ui._dialog_social_message.text == error and ui._dialog_social_scroll.visible, "full failure retained")
		check(ui._dialog_text.text == body and ui._dialog_line == 0 and ui._dialog.npc == 2 and ui._dialog.hearts == 0, "failure preserves body and fields")
		check(viewport.gui_get_focus_owner() == ui._dialog_social_date, "update preserves action focus")
		ui._dialog_social_scroll.scroll_vertical = 999999
		await process_frame
		check(ui._dialog_social_scroll.get_v_scroll_bar().max_value > ui._dialog_social_scroll.size.y and ui._dialog_social_scroll.scroll_vertical > 0, "long message is scrollable")
		ui.update_dialog_social({"npc": 5, "hearts": 10, "message": "wrong"})
		check(ui._dialog.hearts == 0 and ui._dialog_social_message.text == error, "different npc ignored")
		ui.update_dialog_social({"npc": 2, "relationship_state": "engaged_this", "wedding_days_left": 3, "hearts": 10, "message": "已订婚"})
		check(ui._dialog_social_status.text.contains("已订婚") and not ui._dialog_social_status.text.contains("已结婚") and ui._dialog_social_status.text.contains("3"), "engagement shown accurately")
		check(ui._dialog_text.text == body and ui._dialog_line == 0, "success leaves unread dialog untouched")
		ui.show_progress_guard("quit")
		ui.close_progress_guard()
		check(viewport.gui_get_focus_owner() == ui._dialog_social_date, "guard cancellation restores focus")
		actions.clear()
		ui._dialog_social_propose.grab_focus()
		key(ui, KEY_ENTER)
		check(actions == [["propose", {"npc": 2}]], "Enter executes focused proposal")
		key(ui, KEY_TAB)
		check(viewport.gui_get_focus_owner() == ui._dialog_next, "Tab advances through controls")
		key(ui, KEY_TAB, true)
		check(viewport.gui_get_focus_owner() == ui._dialog_social_propose, "Shift Tab reverses")
		actions.clear()
		key(ui, KEY_G)
		check(actions == [["gift", {"npc": 2}]], "G still gifts")
		key(ui, KEY_E)
		check(ui._dialog_line == 1 and ui._dialog_text.text == "尚未读过的下一句。", "E advances original text")
		key(ui, KEY_ESCAPE)
		check(ui._modal.is_empty(), "Escape closes dialogue")
	print("SOCIAL_PLAYER_UI checks=", checks, " failures=", failures, " font=", font_path)
	viewport.queue_free()
	quit(1 if failures else 0)
