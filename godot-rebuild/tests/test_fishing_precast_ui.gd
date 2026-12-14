extends SceneTree
# Synthetic snapshots; does not exercise the live Bridge, Main, or a window.
const UI = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("PRECAST_UI_FAIL: ", text)
func key(ui: CanvasLayer, code: Key) -> bool:
 var event := InputEventKey.new(); event.physical_keycode = code; event.pressed = true
 return ui.handle_key(event)
func state(name: String, count: int, effect: String) -> Dictionary:
 return {"prompt":{"title":"钓点", "verb":"钓鱼", "is_fishing_precast_target":true}, "fishing":{"active":false,"paused":false,"prepared_bait_name":name,"prepared_bait_count":count,"prepared_bait_effect_text":effect,"bait_name":"上一竿旧饵","bait_effect_text":"上一竿旧效果"}}
func run() -> void:
 var font_path := OS.get_environment("MOC_PRECAST_FONT")
 if font_path.is_empty():
  font_path = ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 var font := FontFile.new()
 if font.load_dynamic_font(font_path) != OK: printerr("PRECAST_UI_FAIL: font"); quit(2); return
 var viewport := SubViewport.new(); viewport.size = Vector2i(1280,720); root.add_child(viewport)
 var ui = UI.new(); viewport.add_child(ui); ui.build_ui(font, Callable())
 var commands: Array = []
 ui.command.connect(func(action: String, payload: Dictionary): commands.append([action,payload]))
 var examples := [state("无饵",0,"无饵也能钓鱼；脱离绿条时每秒回退18个百分点。"), state("鱼饵",6,"鱼饵：脱离绿条时进度流失更慢，每秒回退12个百分点；成功起网消耗1份。"), state("精饵",2,"精饵：脱离绿条时进度流失更慢，每秒回退6个百分点；成功起网消耗1份。")]
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size = size; ui._resize()
  for example in examples:
   ui.refresh(example); await process_frame; await process_frame
   check(ui._precast_panel.visible, "visible " + example.fishing.prepared_bait_name + str(size))
   check(ui._precast_title.text == "下一竿：%s（本格 %d 份）" % [example.fishing.prepared_bait_name, example.fishing.prepared_bait_count], "next selected stack " + str(size))
   check(ui._precast_effect.text == example.fishing.prepared_bait_effect_text and "上一竿" not in ui._precast_effect.text, "only prepared Core effect " + str(size))
   check(ui._precast_title.get_line_count() <= ui._precast_title.get_visible_line_count() and ui._precast_effect.get_line_count() <= ui._precast_effect.get_visible_line_count(), "text fits " + str(size))
   check(ui._precast_panel.position.y + ui._precast_panel.size.y <= ui._prompt.position.y, "precast and prompt do not overlap " + str(size))
  var long_state: Dictionary = examples[1].duplicate(true)
  long_state.fishing.prepared_bait_effect_text = "保留原始说明，不改变它的含义。".repeat(6)
  ui.refresh(long_state); await process_frame; await process_frame
  check(ui._precast_effect.text == long_state.fishing.prepared_bait_effect_text and ui._precast_effect.get_line_count() <= ui._precast_effect.get_visible_line_count(), "long effect intact " + str(size))
  check(ui._precast_panel.position.y + ui._precast_panel.size.y <= ui._prompt.position.y, "long effect layout " + str(size))
  var stable: String = ui._precast_signature; ui.refresh(long_state)
  check(ui._precast_signature == stable, "unchanged snapshot signature " + str(size))
  check(ui._precast_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and ui._precast_panel.focus_mode == Control.FOCUS_NONE, "no focus or pointer capture " + str(size))
  var help: Label = ui._precast_effect.get_parent().get_child(2)
  check(ui._precast_effect.get_theme_font_size("font_size") == 16 and help.get_theme_font_size("font_size") == 16, "effect and help use actual 16px " + str(size))
  check(ui._precast_title.get_theme_font_size("font_size") == 24, "title font unchanged " + str(size))
  var calendar: Control = ui._date.get_parent().get_parent()
  check(ui._precast_panel.position.y >= calendar.position.y + calendar.size.y, "long panel clears top calendar " + str(size))
  check(is_equal_approx(ui._precast_panel.position.y, 350.0) and ui._precast_panel.position.y + ui._precast_panel.size.y <= ui._prompt.position.y, "long panel stays above prompt " + str(size))
  check(help.get_line_count() <= help.get_visible_line_count() and "Tab" in help.text and "快捷栏" in help.text, "selection help fits " + str(size))
  check(help.get_global_rect().end.y <= ui._precast_panel.get_global_rect().end.y, "help remains inside panel " + str(size))
  check(ui._precast_panel == ui._hud.get_node("FishingPrecast"), "one reused panel " + str(size))
  check(not key(ui,KEY_E) and not key(ui,KEY_A), "world controls pass through " + str(size))
  check(commands.is_empty(), "precast sends no commands " + str(size))
  check(key(ui,KEY_1) and commands.size() == 1 and commands[0][0] == "select_hotbar" and commands[0][1].slot == 0, "hotbar selection remains available " + str(size))
  commands.clear()
  ui.open_bag(); check(not ui._precast_panel.visible, "bag hides immediately " + str(size))
  ui.close_modal(); check(ui._precast_panel.visible, "bag close restores " + str(size))
  ui.show_progress_guard("quit", {}); check(not ui._precast_panel.visible, "guard hides immediately " + str(size))
  ui.close_progress_guard(); check(ui._precast_panel.visible, "guard close restores " + str(size))
  for mode in ["active","paused"]:
   var blocked: Dictionary = examples[1].duplicate(true); blocked.fishing[mode] = true
   ui.refresh(blocked); check(not ui._precast_panel.visible, mode + " hides " + str(size))
  var away: Dictionary = examples[1].duplicate(true); away.prompt.is_fishing_precast_target = false
  ui.refresh(away); check(not ui._precast_panel.visible, "away hides " + str(size))
  var missing: Dictionary = examples[1].duplicate(true); missing.fishing.erase("prepared_bait_effect_text")
  ui.refresh(missing); check(not ui._precast_panel.visible, "missing authoritative effect hides " + str(size))
  missing = examples[1].duplicate(true); missing.fishing.prepared_bait_count = -1
  ui.refresh(missing); check(not ui._precast_panel.visible, "invalid count hides " + str(size))
  ui.refresh(examples[1]); check(ui._precast_panel.visible, "valid data recovers " + str(size))
 print("PRECAST_UI checks=", checks, " failures=", failures)
 viewport.queue_free(); quit(1 if failures else 0)
