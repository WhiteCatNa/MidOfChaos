extends SceneTree
# Exact observed two-line status plus synthetic longer results; isolated UI only.
const UI=preload("res://SampleUI.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("MUSEUM_STATUS_FAIL: ",what)
func sample()->Dictionary:
 return {"ok":true,"cabinet":0,"cabinet_name":"文物柜","revision":1,"entries":[],"milestones":[],"selected":{}}
func run()->void:
 var font:=FontFile.new();var path:=OS.get_environment("MOC_LOST_BOOK_FONT")
 if path.is_empty():path=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if font.load_dynamic_font(path)!=OK:printerr("MUSEUM_STATUS_FAIL: font");quit(2);return
 var viewport:=SubViewport.new();viewport.size=Vector2i(1280,720);root.add_child(viewport)
 var ui=UI.new();viewport.add_child(ui);ui.build_ui(font,Callable());var commands:Array=[]
 ui.command.connect(func(a:String,p:Dictionary):commands.append([a,p.duplicate(true)]))
 var books:=[{"book_id":0,"content_key":"lost_book:0","title":"等潮的时候"}]
 var message:="小林收下了文物32。文物柜 4/53  矿物柜 1/53"
 var expected:=message+"\n新发现：等潮的时候"
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size;ui._resize();commands.clear();ui.open_museum(sample());ui.update_museum(sample(),message,books)
  await process_frame;await process_frame
  var bar:VScrollBar=ui._museum_status_scroll.get_v_scroll_bar()
  print("MUSEUM_STATUS_METRIC ",size," area=",ui._museum_status_scroll.size," label=",ui._museum_status.size," lines=",ui._museum_status.get_line_count()," bar_max=",bar.max_value," page=",bar.page)
  check(ui._museum_status.text==expected,"exact real status retained "+str(size))
  check(ui._museum_status_scroll.scroll_vertical==0 and bar.max_value<=bar.page and ui._museum_status.get_global_rect().end.y<=ui._museum_status_scroll.get_global_rect().end.y+1,"both actual lines visible without scrolling "+str(size))
  check(ui._museum_read.visible and ui._museum_read.text=="阅读新发现（1）" and commands.is_empty(),"reading entry explicit "+str(size))
  check(ui._museum_list.position.y+ui._museum_list.size.y<=ui._museum_status_scroll.position.y and ui._museum_details_scroll.position.y+ui._museum_details_scroll.size.y<=ui._museum_status_scroll.position.y and ui._museum_status_scroll.position.y+ui._museum_status_scroll.size.y<=ui._museum_read.position.y,"areas do not overlap "+str(size))
  ui.update_museum(sample(),message+"\n测试奖励：青菜种子 × 8",books);await process_frame;await process_frame
  check(ui._museum_status.get_line_count()==3 and bar.max_value<=bar.page and ui._museum_status.get_global_rect().end.y<=ui._museum_status_scroll.get_global_rect().end.y+1,"synthetic three-line result fully visible "+str(size))
  var extra:="测试奖励内容完整保留。".repeat(50)+"奖励末尾标记"
  ui.update_museum(sample(),message+"\n"+extra,books);await process_frame;await process_frame
  check(ui._museum_status.text.contains(extra) and ui._museum_status.get_theme_font_size("font_size")==24,"long result text and font preserved "+str(size))
  ui._museum_status_scroll.grab_focus()
  for i in range(160):
   var ev:=InputEventKey.new();ev.physical_keycode=KEY_PAGEDOWN;ev.pressed=true;ui.handle_key(ev)
  await process_frame
  check(bar.value>0 and is_equal_approx(bar.value,bar.max_value-bar.page) and ui._museum_status.get_global_rect().end.y<=ui._museum_status_scroll.get_global_rect().end.y+1,"long result scrolls to complete end "+str(size))
  var tab:=InputEventKey.new();tab.physical_keycode=KEY_TAB;tab.pressed=true;ui.handle_key(tab)
  check(viewport.gui_get_focus_owner()==ui._museum_read,"tab reaches reading entry "+str(size))
  var enter:=InputEventKey.new();enter.physical_keycode=KEY_ENTER;enter.pressed=true;ui.handle_key(enter)
  check(commands.size()==1 and commands[0][0]=="journal_read" and commands[0][1].content_key=="lost_book:0","explicit reading unchanged "+str(size))
  ui.close_modal()
 print("MUSEUM_STATUS checks=",checks," failures=",failures)
 viewport.queue_free();quit(1 if failures else 0)
