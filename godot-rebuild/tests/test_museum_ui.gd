extends SceneTree
# Synthetic DTO presentation and commands only; no live Core, Main or window.
const UI = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok: failures += 1; printerr("MUSEUM_UI_FAIL: ", message)
func key(ui: CanvasLayer, code: Key, shift := false) -> bool:
 var e := InputEventKey.new(); e.physical_keycode=code; e.pressed=true; e.shift_pressed=shift
 return ui.handle_key(e)
func fixture() -> Dictionary:
 var entries := []
 for index in range(53): entries.append({"item_id":100+index,"name":"合成标本 %02d" % (index+1),"description":"描述原文完整阅读。".repeat(80)+"末尾标记", "owned_count":0,"donated":false})
 entries[30].owned_count=3
 entries[30].name="海岸稀有古物编号三十一"
 entries[49].owned_count=2
 entries[10].erase("owned_count")
 entries.append({"item_id":900,"name":"旧海边标本甲","description":"旧海边标本。","owned_count":0,"donated":false})
 entries.append({"item_id":901,"name":"旧海边标本乙","description":"旧海边标本。","owned_count":0,"donated":true})
 return {"ok":true,"cabinet":0,"cabinet_name":"文物柜","revision":11,"artifact_count":4,"artifact_total":53,"mineral_count":2,"mineral_total":53,"total_count":8,"milestones":[{"threshold":5,"reached":true},{"threshold":10,"reached":false},{"threshold":20,"reached":false},{"threshold":40,"reached":false},{"threshold":80,"reached":false}],"entries":entries,"selected":{}}
func run() -> void:
 var font := FontFile.new()
 var font_path:=OS.get_environment("MOC_MUSEUM_FONT")
 if font_path.is_empty(): font_path=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if font.load_dynamic_font(font_path)!=OK: printerr("MUSEUM_UI_FAIL: font");quit(2);return
 var viewport:=SubViewport.new(); viewport.size=Vector2i(1280,720);root.add_child(viewport)
 var ui=UI.new();viewport.add_child(ui);ui.build_ui(font,Callable())
 var commands:Array=[]
 ui.command.connect(func(action:String,payload:Dictionary): commands.append([action,payload.duplicate(true)]))
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size;ui._resize();commands.clear()
  var data:=fixture();ui.open_museum(data)
  await process_frame;await process_frame
  check(ui.modal_kind()=="museum" and ui._museum_donate.disabled and commands.is_empty(),"open only reads " + str(size))
  check("文物 4 / 53" in ui._museum_counts.text and "矿物 2 / 53" in ui._museum_counts.text and "总捐数 8" in ui._museum_counts.text,"separate authoritative counts " + str(size))
  check("5 已达" in ui._museum_rewards.text and "80 未达" in ui._museum_rewards.text and "可领取" not in ui._museum_rewards.text,"milestone threshold not claim reward " + str(size))
  check(ui._museum_list.item_count==55 and ui._museum_list.get_item_metadata(0)==130 and ui._museum_list.get_item_metadata(1)==149 and ui._museum_list.get_item_metadata(2)==100 and ui._museum_list.get_item_metadata(54)==901,"all rows and stable priority " + str(size))
  var unknown_index:=-1
  for row in range(ui._museum_list.item_count):
   if ui._museum_list.get_item_metadata(row)==110: unknown_index=row
  check(unknown_index>=0 and "持有未知" in ui._museum_list.get_item_text(unknown_index),"unknown count is not zero " + str(size))
  var first_text:String=ui._museum_list.get_item_text(0)
  var row_font:Font=ui._museum_list.get_theme_font("font")
  check("持有 3" in first_text and "海岸稀有古物编号三十一" in first_text and ui._museum_list.get_theme_font_size("font_size")==18 and row_font.get_string_size(first_text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x <= 340.0,"late owned long name and count fit with icon space " + str(size))
  check(ui._museum_details.get_theme_font_size("font_size")==24,"actual description font 24 " + str(size))
  check(ui._museum_list.get_global_rect().end.x <= ui._museum_details_scroll.get_global_rect().position.x and ui._museum_status_scroll.get_global_rect().end.y <= ui._museum_close.get_global_rect().position.y,"controls do not overlap " + str(size))
  key(ui,KEY_DOWN)
  check(commands.size()==2 and commands[0][0]=="museum_select" and commands[0][1].item_id==130 and commands[1][0]=="museum_inspect_explicit" and commands[1][1].item_id==130 and ui._museum_donate.disabled,"selection requests read-only preview " + str(size))
  var selected:Dictionary={"item_id":130,"can_donate":true,"reason_message":"", "consume_slot":3,"consume_count_before":2,"consume_quality":2,"consume_quality_name":"金星"}
  data.selected=selected;ui.update_museum(data)
  await process_frame;await process_frame
  check("背包第 4 格 · 金星 · 1 份" in ui._museum_details.text and "随身持有：3 份" in ui._museum_details.text and not ui._museum_donate.disabled,"authoritative count and first stack preview " + str(size))
  for i in range(160): ui._museum_details_scroll.scroll_vertical+=64
  await process_frame
  var bar:VScrollBar=ui._museum_details_scroll.get_v_scroll_bar()
  check(bar.value>0 and is_equal_approx(bar.value,bar.max_value-bar.page) and "末尾标记" in ui._museum_details.text and ui._museum_details.get_global_rect().end.y <= ui._museum_details_scroll.get_global_rect().end.y+1,"full description scrolls to end " + str(size))
  ui._museum_donate.pressed.emit();ui._museum_donate.pressed.emit()
  check(commands.size()==3 and commands[2][0]=="museum_donate" and commands[2][1].item_id==130 and commands[2][1].revision==11 and ui._museum_donate.disabled,"one explicit donate and unchanged revision " + str(size))
  var reason:="模拟失败的完整原因。".repeat(30)+"原因末尾标记"
  ui.update_museum(data,reason);await process_frame;await process_frame
  check(ui._museum_selected_id==130 and not ui._museum_donate.disabled and ui._museum_status.text==reason,"failure preserves selection and reason " + str(size))
  ui._museum_status_scroll.grab_focus()
  for i in range(160): key(ui,KEY_PAGEDOWN)
  await process_frame
  var sbar:VScrollBar=ui._museum_status_scroll.get_v_scroll_bar()
  check(sbar.value>0 and is_equal_approx(sbar.value,sbar.max_value-sbar.page) and ui._museum_status.get_global_rect().end.y <= ui._museum_status_scroll.get_global_rect().end.y+1,"failure reason readable to end " + str(size))
  var incomplete:Dictionary=data.duplicate(true);incomplete.selected.erase("consume_quality_name")
  ui.update_museum(incomplete);check(ui._museum_donate.disabled and "捐赠信息暂不可用" in ui._museum_details.text,"missing quality fails closed " + str(size))
  data.revision=12;ui.update_museum(data,"页面已更新")
  ui._museum_donate.pressed.emit()
  check(commands.back()[0]=="museum_donate" and commands.back()[1].revision==12,"updated revision passed unchanged " + str(size))
  ui.update_museum(data)
  data.selected.can_donate=false;data.selected.reason_message="这一种已经收藏。";data.entries[30].donated=true
  var before_update:=commands.size()
  ui.update_museum(data);await process_frame;await process_frame
  var retained:PackedInt32Array=ui._museum_list.get_selected_items()
  check(ui._museum_donate.disabled and "已收藏" in ui._museum_details.text and "这一种已经收藏。" in ui._museum_details.text,"already donated reason " + str(size))
  check(retained.size()==1 and ui._museum_list.get_item_metadata(retained[0])==130 and ui._museum_selected_id==130 and commands.size()==before_update,"reorder retains same item without commands " + str(size))
  var retained_rect:Rect2=ui._museum_list.get_item_rect(retained[0])
  var retained_scroll:float=ui._museum_list.get_v_scroll_bar().value
  check(retained_rect.position.y>=retained_scroll and retained_rect.end.y<=retained_scroll+ui._museum_list.size.y,"reordered selection remains visible " + str(size))
  ui._museum_list.grab_focus()
  for i in range(55): key(ui,KEY_DOWN)
  await process_frame;await process_frame
  var listbar:VScrollBar=ui._museum_list.get_v_scroll_bar()
  check(ui._museum_list.get_selected_items()[0]==54 and listbar.value>0 and is_equal_approx(listbar.value,listbar.max_value-listbar.page),"keyboard reaches visible final row " + str(size))
  key(ui,KEY_ESCAPE);ui._close_museum()
  check(not ui.is_modal_open() and commands.back()[0]=="museum_close","museum closes once " + str(size))
  commands.clear()
  var geode:Dictionary={"ok":true,"geode_count":2,"cost_count":1,"can_open":true,"reason_message":"","description":"消耗1块潮石，可能获得矿物。"}
  ui.open_geode(geode);await process_frame
  check(ui.modal_kind()=="geode" and "2 块" in ui._geode_info.text and "1 块" in ui._geode_info.text and commands.is_empty(),"geode preview has no result or cost " + str(size))
  check("合成矿物" not in ui._geode_result.text and ui._geode_result.get_theme_font_size("font_size")==24,"no predicted result " + str(size))
  ui._geode_open.pressed.emit();ui._geode_open.pressed.emit()
  check(commands.size()==1 and commands[0][0]=="open_geode" and ui._geode_open.disabled,"explicit one geode command " + str(size))
  geode.geode_count=1;ui.update_geode(geode,"实际获得：合成矿物");check("实际获得：合成矿物" in ui._geode_result.text and not ui._geode_open.disabled,"result displays returned message " + str(size))
  var geode_reason:="模拟开石失败原因。".repeat(45)+"潮石原因末尾"
  ui.update_geode(geode,geode_reason);await process_frame;await process_frame
  ui._geode_result_scroll.grab_focus()
  for i in range(160): key(ui,KEY_PAGEDOWN)
  await process_frame
  var gbar:VScrollBar=ui._geode_result_scroll.get_v_scroll_bar()
  check(gbar.value>0 and is_equal_approx(gbar.value,gbar.max_value-gbar.page) and "潮石原因末尾" in ui._geode_result.text and ui._geode_result.get_global_rect().end.y<=ui._geode_result_scroll.get_global_rect().end.y+1,"geode message readable to end " + str(size))
  key(ui,KEY_ESCAPE);check(not ui.is_modal_open() and commands.back()[0]=="geode_close","geode closes " + str(size))
 print("MUSEUM_UI checks=",checks," failures=",failures)
 viewport.queue_free();quit(1 if failures else 0)
