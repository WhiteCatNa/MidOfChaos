extends SceneTree
# UI-only cross-modal fixture. No claim about Main, Core, packaged builds or OS input.
const UI = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
var actions: Array = []
var ui: CanvasLayer
var viewport: SubViewport

func check(ok: bool, what: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("UNIFIED_UI_FAIL: ", what)

func key(code: Key) -> void:
 var event := InputEventKey.new()
 event.pressed = true
 event.physical_keycode = code
 ui.handle_key(event)

func command(action: String, data: Dictionary) -> void:
 actions.append([action, data.duplicate(true)])
 if action == "audio_settings": ui.show_audio_settings({"master": 0.7, "music": 0.4, "ambience": 0.3, "sfx": 0.8})
 if action == "audio_back": ui.show_pause()

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 var path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 var font := FontFile.new()
 if not FileAccess.file_exists(path) or font.load_dynamic_font(path) != OK or not font.has_char(0x6d77):
  printerr("UNIFIED_UI_FAIL: font missing or invalid")
  quit(1)
  return
 viewport = SubViewport.new()
 viewport.size = Vector2i(1280, 720)
 root.add_child(viewport)
 ui = UI.new()
 viewport.add_child(ui)
 ui.build_ui(font, Callable())
 ui.command.connect(command)
 ui.refresh({"trade_kind": 0, "money": 15, "inventory": [{"name":"蛤蜊", "count":2, "zhen_sale_status":"accepted", "zhen_sale_text":"可收购"}], "husbandry":{"available":true,"area":"coop","focused_index":-1,"animals":[]}})
 ui.show_trade()
 await process_frame
 var long_sale := "交易说明".repeat(100) + "销售结尾"
 ui.set_trade_result({"message":long_sale, "sold_count":2, "gained":10})
 check(long_sale in ui._trade_summary.text, "complete sale message")
 actions.clear()
 key(KEY_2)
 check(actions.is_empty(), "disabled goods key does not sell")
 key(KEY_1)
 check(actions == [["sell", {"kind":0}]], "correct sale key emits once")
 key(KEY_ESCAPE)
 ui.show_dialog({"npc":2,"name":"海","can_marry":true,"hearts":3,"relationship_state":"single","lines":["第一句","未读句"]})
 await process_frame
 ui._dialog_social_date.grab_focus()
 var body: String = ui._dialog_text.text
 var long_social := "关系说明".repeat(100) + "关系结尾"
 ui.update_dialog_social({"npc":2,"message":long_social})
 check(ui._dialog_social_message.text == long_social and ui._dialog_text.text == body, "social message and unread page survive sale")
 check(viewport.gui_get_focus_owner() == ui._dialog_social_date, "social update keeps focus")
 ui.show_progress_guard("quit")
 actions.clear()
 key(KEY_ENTER)
 check(actions.is_empty() or actions.back()[0] == "progress_choice", "guard blocks social actions")
 ui.close_progress_guard()
 check(viewport.gui_get_focus_owner() == ui._dialog_social_date and ui._dialog_text.text == body, "guard restores social focus and text")
 actions.clear()
 key(KEY_ENTER)
 check(actions == [["date", {"npc":2}]], "focused social action after guard")
 key(KEY_E)
 check(ui._dialog_line == 1 and ui._dialog_text.text == "未读句", "dialogue advances after guard")
 key(KEY_ESCAPE)
 ui.show_pause()
 await process_frame
 ui._pause_buttons[3].grab_focus()
 actions.clear()
 key(KEY_ENTER)
 check(ui.modal_kind() == "audio" and actions.back()[0] == "audio_settings", "pause opens audio")
 var slider: HSlider = ui._audio_sliders[0]
 slider.grab_focus()
 ui.show_progress_guard("quit")
 var volume := slider.value
 actions.clear()
 key(KEY_RIGHT)
 check(slider.value == volume and actions.is_empty(), "guard blocks audio changes")
 ui.close_progress_guard()
 check(viewport.gui_get_focus_owner() == slider, "guard restores audio focus")
 key(KEY_ESCAPE)
 check(ui.modal_kind() == "pause" and viewport.gui_get_focus_owner() == ui._pause_buttons[3], "audio returns to sound button")
 key(KEY_ESCAPE)
 ui.show_sleep([{"ok":true,"valid":true,"wake_display":"清晨","opportunity_text":"明日"},{"ok":false,"valid":false,"message":"无法预览"}])
 await process_frame
 check(ui.modal_kind() == "sleep" and not ui._sleep_buttons[0].disabled and ui._sleep_buttons[1].disabled, "sleep availability retained")
 actions.clear()
 key(KEY_2)
 check(actions.is_empty(), "disabled sleep action blocked")
 ui.show_sleep_error(0, "未完成" + "原因".repeat(100) + "睡眠结尾")
 var sleep_focus := viewport.gui_get_focus_owner()
 ui.show_progress_guard("quit")
 key(KEY_1)
 check(actions.is_empty(), "guard blocks sleep action")
 ui.close_progress_guard()
 check(viewport.gui_get_focus_owner() == sleep_focus and "睡眠结尾" in ui._sleep_error_labels[0].text, "guard restores sleep focus and complete error")
 key(KEY_1)
 check(actions == [["sleep", {"kind":0}]], "valid sleep action after guard")
 key(KEY_ESCAPE)
 ui.refresh(ui._state)
 check(ui._husbandry_panel.visible, "husbandry HUD returns after modal sequence")
 print("UNIFIED_UI_FIXTURE checks=", checks, " failures=", failures)
 viewport.queue_free()
 quit(1 if failures else 0)
