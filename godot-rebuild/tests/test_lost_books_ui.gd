extends SceneTree
# Synthetic data and isolated UI; not a live Bridge, Main, or OS-window test.
const UI = preload("res://SampleUI.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok: failures+=1;printerr("LOST_BOOKS_UI_FAIL: ",what)
func key(ui:CanvasLayer,k:Key,shift:=false)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.pressed=true;e.shift_pressed=shift;ui.handle_key(e)
func texts(node:Node)->String:
 var output:=""
 if node is Label or node is Button:output+=str(node.text)+"\n"
 for child in node.get_children():output+=texts(child)
 return output
func fixture()->Dictionary:
 var pages:Array=[{"content_key":"letter:intro","unlocked":true,"title":"旧来信","body":"旧来信正文"},{"content_key":"journal:0","unlocked":true,"title":"原剧情","body":"原剧情正文"}]
 for i in range(21):
  pages.append({"kind":"lost_book","book_id":i,"content_key":"lost_book:%d"%i,"unlocked":true,"title":"收藏页 %d"%(i+1),"body":"收藏正文完整阅读。".repeat(80)+"正文末尾标记"})
 return {"pages":pages,"unlocked":2,"total":6,"collection_unlocked":21,"collection_total":21,"chapter":"村庄"}
func museum()->Dictionary:
 return {"ok":true,"cabinet":0,"cabinet_name":"文物柜","revision":11,"entries":[],"milestones":[],"selected":{}}
func run()->void:
 var font:=FontFile.new();var path:=OS.get_environment("MOC_LOST_BOOK_FONT")
 if path.is_empty():path=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if font.load_dynamic_font(path)!=OK:printerr("LOST_BOOKS_UI_FAIL: font");quit(2);return
 var viewport:=SubViewport.new();viewport.size=Vector2i(1280,720);root.add_child(viewport)
 var ui=UI.new();viewport.add_child(ui);ui.build_ui(font,Callable())
 var commands:Array=[]
 ui.command.connect(func(a:String,p:Dictionary):commands.append([a,p.duplicate(true)]))
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size;ui._resize();commands.clear();var d:=fixture()
  ui.open_museum(museum());ui.update_museum(museum(),"捐赠成功",[])
  check(not ui._museum_read.visible and ui._museum_status.text=="捐赠成功" and commands.is_empty(),"ordinary donation no reading action " + str(size))
  ui.update_museum(museum(),"保留结果",[{"book_id":99,"content_key":"lost_book:99","title":"不合法"},{"book_id":1,"content_key":"lost_book:2","title":"不匹配"}])
  check(not ui._museum_read.visible and ui._museum_status.text=="保留结果" and commands.is_empty(),"malformed discoveries ignored " + str(size))
  ui.update_museum(museum(),"较长失败原因".repeat(80),[]);await process_frame;await process_frame
  ui._museum_status_scroll.scroll_vertical=100000;await process_frame
  var discovered:Array=[]
  for i in range(21): discovered.append({"book_id":i,"content_key":"lost_book:%d"%i,"title":"收藏页 %d"%(i+1)})
  ui.update_museum(museum(),"捐赠成功",discovered);await process_frame;await process_frame
  check(ui.modal_kind()=="museum" and ui._museum_read.visible and "21" in ui._museum_read.text and "捐赠成功" in ui._museum_status.text and "收藏页 21" in ui._museum_status.text and commands.is_empty(),"bounded multi-page discovery preserves result " + str(size))
  check(ui._museum_status_scroll.scroll_vertical==0,"new result starts at visible first line " + str(size))
  check(ui._museum_read.position.x+ui._museum_read.size.x<=ui._museum_close.position.x and ui._museum_donate.position.x+ui._museum_donate.size.x<=ui._museum_read.position.x,"discovery footer does not overlap " + str(size))
  ui._museum_read.pressed.emit()
  check(commands.size()==1 and commands[0][0]=="journal_read" and commands[0][1].content_key=="lost_book:0" and ui.modal_kind()=="museum","explicit reading command " + str(size))
  ui.show_journal(d,Callable(),"lost_book:20");await process_frame;await process_frame
  check(ui._book_page==22 and ui._book_selected_key=="lost_book:20","valid key opens final page " + str(size))
  check("剧情 2 / 6" in texts(ui._book_frame) and "收藏书页 21 / 21" in texts(ui._book_frame),"separate counts " + str(size))
  var listbar:VScrollBar=ui._book_list_scroll.get_v_scroll_bar()
  check(listbar.value>0 and is_equal_approx(listbar.value,listbar.max_value-listbar.page),"last page reachable and visible " + str(size))
  check("正文末尾标记" in texts(ui._book_body),"full body retained " + str(size))
  key(ui,KEY_TAB);check(viewport.gui_get_focus_owner()==ui._book_read_scroll,"tab reaches reading scroll " + str(size))
  for i in range(200):key(ui,KEY_PAGEDOWN)
  await process_frame
  var readbar:VScrollBar=ui._book_read_scroll.get_v_scroll_bar()
  var rows:VBoxContainer=ui._book_read_scroll.get_child(0)
  var last:Label=rows.get_child(rows.get_child_count()-1)
  check(readbar.value>0 and is_equal_approx(readbar.value,readbar.max_value-readbar.page) and last.text.ends_with("正文末尾标记") and last.get_global_rect().end.y <= ui._book_read_scroll.get_global_rect().end.y+1,"long body to actual end " + str(size))
  check(last.get_theme_font_size("font_size")==24,"body actual font 24 " + str(size))
  ui.show_journal(d,Callable(),"letter:intro");await process_frame
  for i in range(22):key(ui,KEY_DOWN)
  await process_frame;await process_frame
  check(ui._book_selected_key=="lost_book:20" and viewport.gui_get_focus_owner()==ui._book_list_scroll,"keyboard reaches final page " + str(size))
  ui._select_book_tab(1);ui._select_book_tab(0)
  check(viewport.gui_get_focus_owner()==ui._book_list_scroll and ui._book_selected_key=="lost_book:20","return to page tab restores list focus " + str(size))
  ui.close_modal()
  var reordered:=d.duplicate(true);reordered.pages.reverse()
  ui.show_journal(reordered,Callable(),"invalid:key");await process_frame;await process_frame
  check(ui._book_selected_key=="lost_book:20" and reordered.pages[ui._book_page].content_key=="lost_book:20","stable key survives reorder and invalid key " + str(size))
  ui.close_modal()
  var locked:=reordered.duplicate(true)
  for page in locked.pages:
   if page.content_key=="lost_book:3":page.unlocked=false;page.title="SECRET LOCKED TITLE";page.body="SECRET LOCKED BODY"
  ui.show_journal(locked,Callable(),"lost_book:3");await process_frame
  check(ui._book_selected_key=="lost_book:20" and "SECRET LOCKED" not in texts(ui._book_body),"locked initial key ignored and no hidden content " + str(size))
  for i in range(locked.pages.size()):
   if locked.pages[i].content_key=="lost_book:3":ui._select_book_page(i);break
  await process_frame
  check("SECRET LOCKED" not in texts(ui._book_body) and "未发现的书页 · 4" in texts(ui._book_body) and "每累计 5 件馆藏" in texts(ui._book_body),"locked collection numbered without leaking " + str(size))
  var old_locked:=d.duplicate(true)
  old_locked.pages.insert(1,{"kind":"journal","content_key":"journal:locked","unlocked":false,"title":"旧页标题","body":"原有获得引导正文"})
  ui.show_journal(old_locked,Callable(),"letter:intro")
  ui._select_book_page(1);await process_frame
  check("原有获得引导正文" in texts(ui._book_body),"old locked page keeps original guidance " + str(size))
  ui.close_modal()
  ui.show_progress_guard("quit",{});ui.show_journal(d,Callable(),"lost_book:20")
  check(ui.progress_guard_kind()=="quit","progress guard not displaced " + str(size));ui.close_progress_guard()
 print("LOST_BOOKS_UI checks=",checks," failures=",failures)
 viewport.queue_free();quit(1 if failures else 0)
