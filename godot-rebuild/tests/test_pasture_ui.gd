extends SceneTree
# UI-only typed DTO fixture: no Core, Main, native window or PCK claims.
const UI = preload("res://SampleUI.gd")
var ui: CanvasLayer
var viewport: SubViewport
var actions: Array = []
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("PASTURE_UI_FAIL: ", message)
func key(code: Key) -> void:
 var e := InputEventKey.new()
 e.pressed = true
 e.physical_keycode = code
 ui.handle_key(e)
func run() -> void:
 var font := FontFile.new()
 var path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if not FileAccess.file_exists(path) or font.load_dynamic_font(path) != OK or not font.has_char(0x52a8):
  printerr("PASTURE_UI_FAIL: missing font")
  quit(1)
  return
 viewport = SubViewport.new()
 viewport.size = Vector2i(1280, 720)
 root.add_child(viewport)
 ui = UI.new()
 viewport.add_child(ui)
 ui.build_ui(font, Callable())
 ui.command.connect(func(a: String, p: Dictionary): actions.append([a,p.duplicate(true)]))
 ui.refresh({"husbandry":{"available":false,"can_release_animals":true,"can_bring_in_animals":false}})
 check(ui._pasture_entry.visible, "release entrance exists without visible animals")
 key(KEY_H)
 check(ui.modal_kind() == "animals" and actions.back() == ["animal_targets", {"offset":0,"limit":6}], "keyboard opens and requests bounded page")
 check(not ui._animal_release.disabled and ui._animal_recall.disabled, "door permissions")
 ui._animal_release.pressed.emit()
 check(actions.back() == ["let_out_animals", {}], "release command")
 var rows := []
 for i in range(6): rows.append({"area_id":0,"index":i,"epoch":9,"name":"鸡","incubating":false,"can_care":true})
 ui.update_animal_targets({"ok":true,"epoch":9,"total":8192,"offset":0,"next_offset":6,"animals":rows})
 await process_frame
 check(ui._animal_rows.get_child_count() == 6 and not ui._animal_next.disabled and ui._animal_prev.disabled, "bounded first page")
 var last: Control = ui._animal_rows.get_child(5)
 check(last.position.y + last.size.y <= 320, "six row buttons fit list")
 ui._animal_rows.get_child(5).pressed.emit()
 check(actions.back() == ["animal_select", {"area":0,"index":5,"epoch":9}], "exact selected individual")
 check(ui._animal_care.disabled, "wait for Core confirmation")
 ui.update_animal_selection({"ok":true,"area_id":0,"index":5,"epoch":9})
 check(not ui._animal_care.disabled and not ui._animal_pet.disabled, "confirmed selection enables actions")
 ui._animal_pet.pressed.emit()
 check(actions.back() == ["animal_action", {"area":0,"index":5,"epoch":9,"action":"pet"}], "exact pet reference")
 var msg := "过期原因".repeat(100) + "完整结尾"
 ui.update_animal_action({"ok":false,"message":msg})
 check(ui._animal_message.text == msg and ui._animal_care.disabled and actions.back() == ["animal_targets", {"offset":0,"limit":6}], "failure clears selection, retains full error and refreshes")
 ui.update_animal_targets({"ok":true,"epoch":10,"total":8192,"offset":6,"next_offset":12,"animals":[{"area_id":1,"index":4095,"epoch":10,"name":"蛋","incubating":true,"incubate_days":2,"can_care":false}]})
 ui._animal_rows.get_child(0).pressed.emit()
 check(actions.back() == ["animal_select", {"area":1,"index":4095,"epoch":10}], "last index preserved")
 ui.update_animal_selection({"ok":true,"area_id":1,"index":4095,"epoch":10})
 check(not ui._animal_care.disabled and ui._animal_pet.disabled, "incubation inspect allowed and pet disabled")
 ui._animal_care.pressed.emit()
 check(actions.back() == ["animal_action", {"area":1,"index":4095,"epoch":10,"action":"care"}], "incubation uses existing care action")
 ui._animal_next.pressed.emit()
 check(actions.back() == ["animal_targets", {"offset":12,"limit":6}] and ui._animal_care.disabled and ui._animal_rows.get_child_count() == 0, "next page clears selection and stale rows")
 ui.update_animal_targets({"ok":true,"epoch":10,"total":8192,"offset":8190,"next_offset":-1,"animals":[{"area_id":1,"index":4095,"epoch":10,"name":"鸡","incubating":false,"can_care":true}]})
 check(ui._animal_next.disabled and not ui._animal_prev.disabled, "last page terminates")
 ui._animal_prev.pressed.emit()
 check(actions.back() == ["animal_targets", {"offset":8184,"limit":6}], "previous page reaches preceding records")
 ui.update_animal_targets({"ok":true,"epoch":10,"total":8192,"offset":0,"next_offset":6,"animals":rows + rows})
 check(ui._animal_rows.get_child_count() == 0 and ui._animal_care.disabled, "oversized malformed page is rejected")
 ui.update_animal_targets({"ok":true,"epoch":9,"total":8,"offset":0,"next_offset":-1,"animals":rows})
 ui._animal_rows.get_child(0).pressed.emit()
 ui.update_animal_selection({"ok":false,"message":"动物选择已经失效。"})
 check(ui._animal_selected.is_empty() and "失效" in ui._animal_message.text and actions.back() == ["animal_targets", {"offset":0,"limit":6}], "stale selection requests fresh page")
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size = size
  ui._resize()
  await process_frame
  var panel: Control = ui._modal_layer.get_child(0)
  var rect := Rect2(ui._root.position + panel.position * ui._root.scale, panel.size * ui._root.scale)
  check(Rect2(Vector2.ZERO,Vector2(size)).encloses(rect), "modal fits " + str(size))
 ui._animal_scroll.grab_focus()
 ui.show_progress_guard("quit")
 var n := actions.size()
 ui._animal_release.pressed.emit()
 check(actions.size() == n, "guard blocks direct release callback")
 key(KEY_ENTER)
 check(actions.size() == n or actions.back()[0] == "progress_choice", "guard blocks underlying actions")
 ui.close_progress_guard()
 check(viewport.gui_get_focus_owner() == ui._animal_scroll, "guard restores focus")
 key(KEY_ESCAPE)
 check(not ui.is_modal_open(), "escape closes")
 print("PASTURE_UI checks=", checks, " failures=", failures)
 viewport.queue_free()
 quit(1 if failures else 0)
