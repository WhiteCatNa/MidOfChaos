extends SceneTree
# Recorded Bridge v2 dictionaries, rendered by the UI without a live Bridge.
const UI = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("BAIT_DTO_UI_FAIL: ", message)
func read_dto(dir: String, name: String) -> Dictionary:
 var path := dir.path_join(name)
 if not FileAccess.file_exists(path):
  check(false, "missing " + path)
  return {}
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary:
  check(false, "invalid " + path)
  return {}
 print("BAIT_DTO_INPUT ", name, " sha256=", FileAccess.get_sha256(path))
 # JSON numbers are floats; restore the integer types in the Bridge schema.
 for key in ["session_id", "bait_count", "prepared_bait_count", "revision"]:
  if data.has(key): data[key] = int(data[key])
 for hook in data.get("hooks", []):
  if hook.has("count"): hook.count = int(hook.count)
 for offer in data.get("offers", []):
  for key in ["offer_id", "price", "owned", "icon"]:
   if offer.has(key): offer[key] = int(offer[key])
 return data
func run() -> void:
 var dir := OS.get_environment("MOC_BAIT_DTO_DIR")
 if not dir.is_absolute_path(): printerr("absolute MOC_BAIT_DTO_DIR required"); quit(2); return
 var data := {}
 for name in ["active-normal", "active-deluxe", "active-none", "active-dual-hooks", "prepared-deluxe", "prepared-none", "terminal-exhausted", "terminal-normal", "supply-revision-2"]:
  data[name] = read_dto(dir, name + ".json")
 if failures: quit(1); return
 var font := FontFile.new()
 if font.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")) != OK: quit(2); return
 var viewport := SubViewport.new(); viewport.size = Vector2i(1280, 720); root.add_child(viewport)
 var ui = UI.new(); viewport.add_child(ui); ui.build_ui(font, Callable())
 for size in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
  viewport.size = size; ui._resize()
  for name in ["active-normal", "active-deluxe", "active-none", "active-dual-hooks"]:
   var state: Dictionary = data[name]
   ui.show_fishing(state)
   await process_frame; await process_frame
   check(state.bait_effect_text in ui._fish_detail.text, name + " Core effect " + str(size))
   check(state.bait_name in ui._fish_detail.text and str(state.bait_count) in ui._fish_detail.text, name + " selected count " + str(size))
   check(ui._fish_detail.get_line_count() <= ui._fish_detail.get_visible_line_count(), name + " text fits " + str(size))
   check(ui._fish_track.get_global_rect().end.y <= ui._fish_detail.get_global_rect().position.y and ui._fish_detail.get_global_rect().end.y <= viewport.size.y, name + " no track overlap " + str(size))
   if name == "active-dual-hooks": check("倒钩 × 1" in ui._fish_detail.text and "精钩 × 1" in ui._fish_detail.text, "both hooks " + str(size))
   ui.close_modal()
  for name in ["prepared-deluxe", "prepared-none", "terminal-exhausted", "terminal-normal"]:
   var state: Dictionary = data[name]
   ui.show_fishing(state)
   ui.update_fishing_result({"session_id":state.session_id, "state":state, "message":state.message, "ok":true, "code":state.code})
   await process_frame
   check(("本竿鱼饵：%s（该格剩余 %d）" % [state.bait_name, state.bait_count]) in ui._fish_result_text.text, name + " locked bait " + str(size))
   check(("下一竿预选：%s（该格 %d）" % [state.prepared_bait_name, state.prepared_bait_count]) in ui._fish_result_text.text, name + " prepared bait " + str(size))
   ui.close_modal()
  ui.show_seed_cart({})
  ui.update_fishing_supplies(data["supply-revision-2"])
  ui._select_supply_tab(true)
  await process_frame; await process_frame
  for offer in data["supply-revision-2"].offers:
   var id: int = offer.offer_id
   check(ui._supply_labels.has(id) and offer.name in ui._supply_labels[id].text and not ui._supply_buttons[id].disabled, "actual supply " + offer.name + " " + str(size))
   var row: Control = ui._supply_buttons[id].get_parent()
   check(row.position.y + row.size.y <= ui._supply_rows.size.y, "supply fits " + offer.name + " " + str(size))
  ui.close_modal()
 print("BAIT_DTO_UI checks=", checks, " failures=", failures)
 viewport.queue_free(); quit(1 if failures else 0)
