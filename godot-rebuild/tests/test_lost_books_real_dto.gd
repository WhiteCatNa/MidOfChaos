extends SceneTree
# Display recorded DTOs produced by the same run's Bridge fixture; no live Main.
const UI=preload("res://SampleUI.gd")
const INTEGERS=["unlocked","total","collection_unlocked","collection_total","book_id","item_id","revision","icon","artifact_count","artifact_total","mineral_count","mineral_total","total_count","owned_count","threshold","reward_item_id","reward_count","consume_slot","consume_count_before","consume_quality","consume_day"]
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("LOST_BOOKS_REAL_DTO_FAIL: ",what)
func restore(value:Variant)->void:
 if value is Dictionary:
  for k in value:
   if k in INTEGERS and value[k] is float:
    var n:float=value[k]
    if not is_finite(n) or n!=floor(n) or absf(n)>9007199254740991.0:
     check(false,"invalid integer field "+str(k));continue
    value[k]=int(n)
   elif value[k] is Dictionary or value[k] is Array:restore(value[k])
 elif value is Array:
  for child in value:
   if child is Dictionary or child is Array:restore(child)
func read_sample(dir:String,name:String)->Dictionary:
 var p:=dir.path_join(name+".json")
 if not FileAccess.file_exists(p):check(false,"missing "+p);return {}
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(p))
 if not d is Dictionary:check(false,"malformed "+p);return {}
 print("LOST_BOOKS_REAL_DTO_INPUT ",name," sha256=",FileAccess.get_sha256(p))
 restore(d);return d
func texts(node:Node)->String:
 var s:=""
 if node is Label or node is Button:s+=str(node.text)+"\n"
 for child in node.get_children():s+=texts(child)
 return s
func run()->void:
 var dir:=OS.get_environment("MOC_LOST_BOOKS_DIR")
 if not dir.is_absolute_path():printerr("LOST_BOOKS_REAL_DTO_FAIL: absolute MOC_LOST_BOOKS_DIR required");quit(2);return
 var locked:=read_sample(dir,"locked");var opened:=read_sample(dir,"all-books");var donation:=read_sample(dir,"fifth-donation")
 if failures>0:quit(1);return
 var font:=FontFile.new();var path:=OS.get_environment("MOC_LOST_BOOK_FONT")
 if path.is_empty():path=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if font.load_dynamic_font(path)!=OK:printerr("LOST_BOOKS_REAL_DTO_FAIL: font");quit(2);return
 var v:=SubViewport.new();v.size=Vector2i(1280,720);root.add_child(v)
 var ui=UI.new();v.add_child(ui);ui.build_ui(font,Callable());var commands:Array=[]
 ui.command.connect(func(a:String,p:Dictionary):commands.append([a,p.duplicate(true)]))
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  v.size=size;ui._resize();commands.clear()
  check(locked.get("collection_unlocked")==0 and locked.get("collection_total")==21,"actual locked counts " + str(size))
  ui.show_journal(locked,Callable(),"lost_book:0");await process_frame
  check(ui._book_selected_key!="lost_book:0","locked initial key ignored " + str(size))
  var locked_index:=-1
  for i in range(locked.pages.size()):
   if locked.pages[i].get("content_key")=="lost_book:0":locked_index=i;break
  check(locked_index>=0,"locked page present " + str(size))
  if locked_index>=0:
   ui._select_book_page(locked_index);await process_frame
   check("未发现的书页 · 1" in texts(ui._book_body) and "等潮的时候" not in texts(ui._book_body),"locked text safe numbered " + str(size))
  ui.close_modal();ui.show_journal(opened,Callable(),"lost_book:20");await process_frame;await process_frame
  check(ui._book_selected_key=="lost_book:20" and "写给下一位" in texts(ui._book_body),"actual last page " + str(size))
  var listbar:VScrollBar=ui._book_list_scroll.get_v_scroll_bar()
  check(listbar.value>0 and is_equal_approx(listbar.value,listbar.max_value-listbar.page),"actual final list visible " + str(size))
  var last:Dictionary=opened.pages[ui._book_page]
  var rows:VBoxContainer=ui._book_read_scroll.get_child(0);var body:Label=rows.get_child(1)
  check(body.text==last.body and body.get_theme_font_size("font_size")==24,"exact actual body " + str(size))
  ui._book_read_scroll.scroll_vertical=100000;await process_frame
  check(body.get_global_rect().end.y<=ui._book_read_scroll.get_global_rect().end.y+1,"actual text end visible " + str(size))
  ui.close_modal();commands.clear()
  ui.open_museum(donation.data);ui.update_museum(donation.data,donation.message,donation.new_books);await process_frame
  check(ui.modal_kind()=="museum" and ui._museum_read.visible and donation.message in ui._museum_status.text and donation.new_books[0].title in ui._museum_status.text and commands.is_empty(),"actual result remains and discovery shown " + str(size))
  ui._museum_read.pressed.emit()
  check(commands.size()==1 and commands[0][0]=="journal_read" and commands[0][1].content_key==donation.new_books[0].content_key,"explicit actual discovery key " + str(size))
  ui.close_modal()
 print("LOST_BOOKS_REAL_DTO checks=",checks," failures=",failures)
 v.queue_free();quit(1 if failures else 0)
