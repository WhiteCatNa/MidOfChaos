extends SceneTree
# Recorded live Bridge snapshots rendered in isolation; this is not a live Main test.
const UI = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> void:
 checks += 1
 if not ok: failures += 1; printerr("PRECAST_DTO_FAIL: ", text)
func run() -> void:
 var dir := OS.get_environment("MOC_PRECAST_DTO_DIR")
 if not dir.is_absolute_path(): printerr("PRECAST_DTO_FAIL: absolute DTO directory required"); quit(2); return
 var samples := {}
 for name in ["active", "at-spot-none", "at-spot-standard", "away-next-deluxe", "paused", "terminal-standard-next-deluxe"]:
  var path := dir.path_join(name + ".json")
  if not FileAccess.file_exists(path): printerr("PRECAST_DTO_FAIL: missing ",path); quit(2); return
  var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
  if not data is Dictionary or not data.get("fishing") is Dictionary or not data.get("prompt") is Dictionary: printerr("PRECAST_DTO_FAIL: invalid ",path); quit(2); return
  print("PRECAST_DTO_INPUT ", name, " sha256=",FileAccess.get_sha256(path))
  # Godot JSON decodes numbers as float; restore Bridge's integer Variant field.
  data.fishing.prepared_bait_count = int(data.fishing.prepared_bait_count)
  samples[name] = {"prompt":data.prompt, "fishing":data.fishing}
 var font := FontFile.new()
 if font.load_dynamic_font(OS.get_environment("MOC_PRECAST_FONT")) != OK: printerr("PRECAST_DTO_FAIL: font"); quit(2); return
 var viewport := SubViewport.new(); viewport.size = Vector2i(1280,720); root.add_child(viewport)
 var ui = UI.new(); viewport.add_child(ui); ui.build_ui(font, Callable())
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size = size; ui._resize()
  for name in samples:
   var s: Dictionary = samples[name]; ui.refresh(s); await process_frame; await process_frame
   var visible: bool = name in ["at-spot-none", "at-spot-standard", "terminal-standard-next-deluxe"]
   check(ui._precast_panel.visible == visible, name + " visibility " + str(size))
   if visible:
    check(ui._precast_title.text == "下一杆：%s（本格 %d 份）" % [s.fishing.prepared_bait_name,s.fishing.prepared_bait_count],name + " next name/count " + str(size))
    check(ui._precast_effect.text == s.fishing.prepared_bait_effect_text,name + " exact prepared effect " + str(size))
    check(ui._precast_effect.get_line_count() <= ui._precast_effect.get_visible_line_count(),name + " no clipped effect " + str(size))
    check(ui._precast_panel.position.y + ui._precast_panel.size.y <= ui._prompt.position.y,name + " no prompt overlap " + str(size))
  var terminal: Dictionary = samples["terminal-standard-next-deluxe"]
  check(terminal.fishing.bait_name != terminal.fishing.prepared_bait_name and terminal.fishing.bait_effect_text != terminal.fishing.prepared_bait_effect_text,"actual old cast differs " + str(size))
  ui.refresh(terminal)
  check(ui._precast_effect.text == terminal.fishing.prepared_bait_effect_text,"actual next effect, not old cast " + str(size))
  ui.open_bag(); check(not ui._precast_panel.visible,"bag hides actual sample " + str(size))
  ui.close_modal(); check(ui._precast_panel.visible,"bag close restores actual sample " + str(size))
 print("PRECAST_DTO_UI checks=", checks, " failures=", failures)
 viewport.queue_free(); quit(1 if failures else 0)
