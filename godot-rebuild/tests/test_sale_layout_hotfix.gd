extends SceneTree
# Result messages and typed counts from .7 sale/04-mixed-success.json and
# sale/05-fresh-refusal.json. UI fixture, not actual PCK/window input evidence.
const UI = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, description: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("SALE_LAYOUT_FAIL: ",description)
func key(code: Key) -> InputEventKey:
 var e:=InputEventKey.new();e.pressed=true;e.physical_keycode=code;return e
func run() -> void:
 var font:=FontFile.new()
 var path:=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if not FileAccess.file_exists(path) or font.load_dynamic_font(path)!=OK or not font.has_char(0x91d1):
  printerr("SALE_LAYOUT_FAIL: source font unavailable");quit(2);return
 var viewport:=SubViewport.new();viewport.size=Vector2i(1280,720);root.add_child(viewport)
 var ui=UI.new();viewport.add_child(ui);ui.build_ui(font,Callable())
 var items:Array=[]
 for i in range(24): items.append({"name":"随身物品%02d" % i,"count":1,"zhen_sale_status":"not_bought","zhen_sale_text":"阿珍不收这一类物品。"})
 ui.refresh({"inventory":items,"trade_kind":0,"money":99})
 var results: Array[Dictionary] = [
  {"message":"阿珍收下了 3 件渔获。零钱多了 13。95 件物品阿珍不收，仍留在竹筐。","sold_count":3,"not_bought_count":95,"not_fresh_count":0,"gained":13},
  {"message":"95 件物品阿珍不收，仍留在竹筐。","sold_count":0,"not_bought_count":95,"not_fresh_count":0,"gained":0}
 ]
 for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=dimensions;ui._resize()
  for result in results:
   ui.show_trade();ui.set_trade_result(result)
   await process_frame;await process_frame
   var text: String=ui._trade_summary.text
   var prefix: String=text.split("\n\n")[0]
   var lines:=prefix.split("\n")
   check(lines.has("售出 %d 件" % result.sold_count) and lines.has("不收 %d 件（随身物品中）" % result.not_bought_count) and lines.has("超收购时限 %d 件" % result.not_fresh_count) and lines.has("到账 %d 金" % result.gained),"DTO facts on independent complete lines "+str(dimensions))
   var width:float=ui._trade_summary.size.x
   var fontsize:int=ui._trade_summary.get_theme_font_size("font_size")
   for line in lines.slice(2):
    check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x <= width,"value/unit remain on one line "+str(dimensions))
   var height:float=font.get_multiline_string_size(prefix,HORIZONTAL_ALIGNMENT_LEFT,width,fontsize).y
   var visual_lines: int = ceili(height / font.get_height(fontsize))
   height += maxi(0, visual_lines - 1) * maxi(0, ui._trade_summary.get_theme_constant("line_spacing"))
   check(height <= ui._trade_scroll.size.y,"result block fits initial reading area "+str(dimensions))
   var focus: Button=ui._trade_fish_button
   focus.grab_focus()
   var before:String=ui._trade_summary.text
   ui.show_progress_guard("quit");ui.close_progress_guard()
   check(viewport.gui_get_focus_owner()==focus and ui._trade_summary.text==before,"guard preserves focus and result "+str(dimensions))
   var at: Vector2 = ui._trade_scroll.get_global_transform_with_canvas() * (ui._trade_scroll.size / 2)
   var motion := InputEventMouseMotion.new();motion.position=at;motion.global_position=at;viewport.push_input(motion)
   var wheel := InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN;wheel.pressed=true;wheel.position=at;wheel.global_position=at;viewport.push_input(wheel)
   await process_frame
   check(ui._trade_scroll.scroll_vertical>0,"mouse wheel scrolls "+str(dimensions))
   ui._trade_scroll.scroll_vertical=0
   ui.handle_key(key(KEY_DOWN));await process_frame
   check(ui._trade_scroll.scroll_vertical>0,"down scrolls "+str(dimensions))
   for i in range(100): ui.handle_key(key(KEY_PAGEDOWN))
   await process_frame
   var bar: VScrollBar=ui._trade_scroll.get_v_scroll_bar()
   check(ui._trade_scroll.scroll_vertical>=int(bar.max_value-bar.page)-1 and "随身物品23" in ui._trade_summary.text,"last inventory line reachable "+str(dimensions))
   ui.close_modal()
  ui.show_trade()
  ui.set_trade_result({"message":"大数值结果","sold_count":2147483647,"not_bought_count":2147483647,"not_fresh_count":2147483647,"gained":2147483647})
  await process_frame
  var big_prefix: String=ui._trade_summary.text.split("\n\n")[0]
  var big_lines:=big_prefix.split("\n")
  var big_width: float=ui._trade_summary.size.x
  var big_fontsize: int=ui._trade_summary.get_theme_font_size("font_size")
  for line in big_lines.slice(2):
   check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,big_fontsize).x<=big_width,"large value and unit remain together "+str(dimensions))
  check("到账 2147483647 金" in big_prefix and "不收 2147483647 件（随身物品中）" in big_prefix,"large exact DTO values retained")
  ui.close_modal()
 print("SALE_LAYOUT checks=",checks," failures=",failures)
 viewport.queue_free();quit(1 if failures else 0)
