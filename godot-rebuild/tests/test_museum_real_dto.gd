extends SceneTree
# Read snapshots exported by this run's Bridge test. No live Main/window claim.
const UI = preload("res://SampleUI.gd")
const INTEGER_FIELDS = ["item_id","icon","owned_count","cabinet","revision","artifact_count","artifact_total","mineral_count","mineral_total","total_count","threshold","reward_item_id","reward_count","consume_slot","consume_count_before","consume_quality","consume_day","geode_count","cost_count"]
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok:bool, what:String) -> void:
 checks+=1
 if not ok: failures+=1; printerr("MUSEUM_REAL_DTO_FAIL: ",what)
func restore(value:Variant) -> void:
 if value is Dictionary:
  for k in value:
   if k in INTEGER_FIELDS and value[k] is float: value[k]=int(value[k])
   elif value[k] is Dictionary or value[k] is Array: restore(value[k])
 elif value is Array:
  for child in value:
   if child is Dictionary or child is Array: restore(child)
func read_dto(dir:String,name:String) -> Dictionary:
 var path:=dir.path_join(name+".json")
 if not FileAccess.file_exists(path): printerr("MUSEUM_REAL_DTO_FAIL: missing ",path);failures+=1;return {}
 var value:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not value is Dictionary: printerr("MUSEUM_REAL_DTO_FAIL: malformed ",path);failures+=1;return {}
 print("MUSEUM_REAL_DTO_INPUT ",name," sha256=",FileAccess.get_sha256(path))
 restore(value);return value
func select_id(ui:CanvasLayer,id:int) -> bool:
 for index in range(ui._museum_list.item_count):
  if ui._museum_list.get_item_metadata(index)==id:
   ui._museum_list.select(index);ui._museum_list.item_selected.emit(index);return true
 return false
func run() -> void:
 var dir:=OS.get_environment("MOC_MUSEUM_DTO_DIR")
 if not dir.is_absolute_path(): printerr("MUSEUM_REAL_DTO_FAIL: explicit absolute MOC_MUSEUM_DTO_DIR required");quit(2);return
 var data:Dictionary={}
 for n in ["museum-ready","museum-donated","museum-already-donated","museum-not-owned","museum-wrong-cabinet","museum-reward-full","museum-stale","museum-context-closed","mineral-ready","geode-preview","geode-opened","geode-not_owned","geode-inventory_full"]:
  data[n]=read_dto(dir,n)
 if failures:quit(1);return
 var font:=FontFile.new();var path:=OS.get_environment("MOC_MUSEUM_FONT")
 if path.is_empty():path=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if font.load_dynamic_font(path)!=OK:printerr("MUSEUM_REAL_DTO_FAIL: font");quit(2);return
 var viewport:=SubViewport.new();viewport.size=Vector2i(1280,720);root.add_child(viewport)
 var ui=UI.new();viewport.add_child(ui);ui.build_ui(font,Callable())
 var commands:Array=[]
 ui.command.connect(func(action:String,payload:Dictionary):commands.append([action,payload.duplicate(true)]))
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size;ui._resize();commands.clear()
  var ready:Dictionary=data["museum-ready"]
  ui.open_museum(ready);await process_frame;await process_frame
  check(ui._museum_list.item_count==55 and ui._museum_list.get_item_metadata(0)==ready.selected.item_id and "持有 3" in ui._museum_list.get_item_text(0),"actual late owned item first " + str(size))
  check(ui._museum_donate.disabled and commands.is_empty(),"open does not select or donate " + str(size))
  check(select_id(ui,ready.selected.item_id),"ready item can be selected " + str(size))
  check(commands.size()==1 and commands[0][0]=="museum_select", "selection only queries " + str(size))
  ui.update_museum(ready);await process_frame
  var selected:Dictionary=ready.selected
  check(not ui._museum_donate.disabled and ("背包第 %d 格" % (selected.consume_slot+1)) in ui._museum_details.text and selected.consume_quality_name in ui._museum_details.text and "1 份" in ui._museum_details.text,"actual consume preview " + str(size))
  ui._museum_donate.pressed.emit();ui._museum_donate.pressed.emit()
  check(commands.size()==2 and commands[1][0]=="museum_donate" and commands[1][1].item_id==selected.item_id and commands[1][1].revision==ready.revision,"one donation with exact revision " + str(size))
  var donated:Dictionary=data["museum-donated"]
  ui.update_museum(donated.data,donated.message);await process_frame;await process_frame
  var selected_rows:PackedInt32Array=ui._museum_list.get_selected_items()
  check(ui._museum_selected_id==selected.item_id and selected_rows.size()==1 and ui._museum_list.get_item_metadata(selected_rows[0])==selected.item_id and ui._museum_donate.disabled,"donation reorder keeps id " + str(size))
  var duplicate:Dictionary=data["museum-already-donated"]
  ui.update_museum(duplicate)
  check(ui._museum_donate.disabled and duplicate.selected.reason_message in ui._museum_details.text,"already donated reason " + str(size))
  var absent:Dictionary=data["museum-not-owned"]
  check(select_id(ui,absent.selected.item_id),"unowned item selectable " + str(size))
  ui.update_museum(absent)
  check(ui._museum_donate.disabled and absent.selected.reason_message in ui._museum_details.text,"unowned reason " + str(size))
  var full:Dictionary=data["museum-reward-full"]
  check(select_id(ui,full.selected.item_id),"full reward item selectable " + str(size))
  ui.update_museum(full)
  check(ui._museum_donate.disabled and full.selected.reason_message in ui._museum_details.text,"reward full reason " + str(size))
  var wrong:Dictionary=data["museum-wrong-cabinet"]
  ui.update_museum(wrong)
  check(ui._museum_donate.disabled and wrong.selected.reason_message in ui._museum_details.text,"wrong cabinet reason " + str(size))
  var stale:Dictionary=data["museum-stale"]
  ui.update_museum(stale.data,stale.message)
  check(ui._museum_status.text==stale.message and ui._museum_donate.disabled,"stale message and mismatched item fail closed " + str(size))
  var closed:Dictionary=data["museum-context-closed"]
  ui.update_museum(closed.data,closed.message)
  check(ui.modal_kind()!="museum" and ui._notice_text.text==closed.message,"invalid context closes with message " + str(size))
  var mineral:Dictionary=data["mineral-ready"]
  ui.open_museum(mineral);check(select_id(ui,mineral.selected.item_id),"mineral item selectable " + str(size));ui.update_museum(mineral)
  check(ui._museum_list.item_count==53 and not ui._museum_donate.disabled,"mineral cabinet ready " + str(size))
  ui._close_museum()
  var preview:Dictionary=data["geode-preview"]
  ui.open_geode(preview.data)
  check(not preview.data.has("item_id") and not preview.data.has("item_name") and not preview.data.has("icon"),"preview DTO has no selected random result " + str(size))
  check(not ui._geode_open.disabled and not str(data["geode-opened"].message) in ui._geode_result.text,"preview does not reveal actual outcome " + str(size))
  var result:Dictionary=data["geode-opened"]
  ui.update_geode(result.data,result.message)
  check(not result.item_name.is_empty() and result.item_name in result.message and result.message in ui._geode_result.text,"actual geode result from Core message " + str(size))
  for name in ["geode-not_owned","geode-inventory_full"]:
   var failure:Dictionary=data[name];ui.update_geode(failure.data,failure.message)
   check(failure.message in ui._geode_result.text and (failure.item_id==0),name+" reason no invented output " + str(size))
  ui._close_geode()
 print("MUSEUM_REAL_DTO checks=",checks," failures=",failures)
 viewport.queue_free();quit(1 if failures else 0)
