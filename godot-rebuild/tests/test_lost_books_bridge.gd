extends SceneTree
var checks := 0
var failures := 0
var b: Object
var dir: String
const TITLES = ["等潮的时候","石头底下的客人","两行记号","留着那截弯木","一筐新鲜","堤上的两行脚印","雨后的沙","风里写字","桌上的热汤","最后一壶水","岔路口的记号","灯罩上的盐","两件之间","漏光的网眼","风过门前","没写完的账","空着的座位","筐里的气味","潮窟里的回声","借来的船","写给下一位"]
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok: failures += 1; printerr("LOST_BOOKS_FAIL ",label)
func copy_fixture(name: String, destination: String, all_books := false, free_slot := false) -> void:
 var source := FileAccess.get_file_as_string(dir.path_join(name))
 check(not source.is_empty(),"source fixture exists")
 var lines := source.split("\n")
 var books_seen := 0
 var slot_seen := 0
 for i in range(lines.size()):
  if all_books and lines[i].begins_with("books9 "):
   lines[i] = "books9" + " 1".repeat(21); books_seen += 1
  if free_slot and lines[i].begins_with("invx9 1 "):
   lines[i] = "invx9 1 0 0 0 0"; slot_seen += 1
 check(not all_books or books_seen == 1,"all-book fixture changed exactly one books record")
 check(not free_slot or slot_seen == 1,"fifth-donation fixture frees exactly one slot")
 var f := FileAccess.open(destination,FileAccess.WRITE)
 if f == null: check(false,"fixture copy opened"); return
 f.store_string("\n".join(lines)); f.close()
func load_path(path: String) -> void:
 b.new_game(1); b.set_save_path(path); check(b.load_game().get("ok",false),"fixture loads: "+path)
func capture(name: String, data: Dictionary) -> void:
 var f := FileAccess.open(dir.path_join(name+".json"),FileAccess.WRITE)
 if f == null: check(false,"DTO output opened"); return
 f.store_string(JSON.stringify(data,"  ")); f.close()
func run() -> void:
 dir = OS.get_environment("MOC_LOST_BOOKS_DIR")
 if not dir.is_absolute_path(): printerr("LOST_BOOKS_FAIL missing directory"); quit(2); return
 b = ClassDB.instantiate("TideGameBridge")
 var base := dir.path_join("museum-0.txt")
 var all := dir.path_join("all-books.txt")
 var fifth := dir.path_join("fifth.txt")
 copy_fixture("museum-0.txt",all,true)
 copy_fixture("museum-1.txt",fifth,false,true)
 load_path(base)
 var before_state := JSON.stringify(b.snapshot())
 var locked: Dictionary = b.journal_data()
 var old_count: int = locked.pages.size()-21
 check(old_count > 0 and locked.get("collection_total")==21 and locked.get("collection_unlocked")==0,"locked collection count")
 var keys := {}
 for p in locked.pages:
  var key := str(p.get("content_key",""))
  check(not key.is_empty() and not keys.has(key),"unique stable page key: "+key); keys[key]=true
 check(locked.pages[0].get("content_key")=="letter:intro","letter first")
 var journal_index := 0
 for p in locked.pages.slice(1,old_count):
  if p.get("kind","")=="mine_story":
   check(p.get("content_key")=="mine_story:%d" % int(p.get("story_id",-1)),"mine story stable key")
  elif p.get("kind","")=="legacy_heart_archive":
   check(p.get("content_key")=="legacy_heart_archive","archive stable key")
  else:
   check(p.get("content_key")=="journal:%d" % journal_index,"journal stable key"); journal_index+=1
 for i in range(21):
  var p: Dictionary = locked.pages[old_count+i]
  check(p.get("kind")=="lost_book" and p.get("book_id")==i and p.get("content_key")=="lost_book:%d" % i and not p.get("unlocked",true),"locked identity %d" % i)
  check(p.get("title")=="尚未发现的书页 %d" % (i+1) and p.get("body")=="每捐赠五件标本可发现一页。","locked no content leak %d" % i)
 check(JSON.stringify(b.journal_data())==JSON.stringify(locked) and JSON.stringify(b.snapshot())==before_state,"repeated reading is pure")
 capture("locked",locked)
 load_path(all)
 var opened: Dictionary = b.journal_data()
 check(opened.get("collection_unlocked")==21 and opened.pages.size()==locked.pages.size(),"all fixture has 21 pages")
 check(opened.get("unlocked")==locked.get("unlocked") and opened.get("total")==locked.get("total"),"old counters unchanged")
 for i in range(old_count): check(opened.pages[i]==locked.pages[i],"old page unchanged %d" % i)
 for i in range(21):
  var p: Dictionary = opened.pages[old_count+i]
  check(p.get("unlocked",false) and p.get("book_id")==i and p.get("content_key")=="lost_book:%d" % i and p.get("title")==TITLES[i] and not str(p.get("body","")).is_empty(),"unlocked content %d" % i)
 check(str(opened.pages[old_count].body).begins_with("老陈把竹竿横放在堤边"),"first page uses approved prose")
 capture("all-books",opened)
 load_path(dir.path_join("museum-1.txt"))
 b.interact(); var full: Dictionary=b.museum_data(170)
 var rejected: Dictionary=b.museum_donate(170,int(full.revision))
 check(not rejected.get("ok",true) and rejected.get("code")=="reward_inventory_full" and rejected.get("new_books",[1]).is_empty(),"failed fifth donation has no discovery")
 load_path(fifth)
 check(b.snapshot().museum.total_count==4 and b.journal_data().get("collection_unlocked")==0,"four specimens before transaction")
 b.interact()
 var data: Dictionary=b.museum_data(170)
 var stale: Dictionary=b.museum_donate(170,int(data.revision)+1)
 check(not stale.get("ok",true) and stale.get("new_books",[1]).is_empty(),"stale has no discoveries")
 data=b.museum_data(170)
 var result: Dictionary=b.museum_donate(170,int(data.revision))
 var new_books: Array=result.get("new_books",[])
 check(result.get("ok",false) and result.get("total_after")==5 and new_books.size()==1,"fifth donation discovers one page")
 if new_books.size()==1: check(new_books[0].get("book_id")==0 and new_books[0].get("content_key")=="lost_book:0" and new_books[0].get("title")==TITLES[0],"new discovery identity and title")
 check(b.journal_data().get("collection_unlocked")==1,"first book unlocked")
 capture("fifth-donation",result)
 var replay: Dictionary=b.museum_donate(170,int(data.revision))
 check(not replay.get("ok",true) and replay.get("new_books",[1]).is_empty(),"replay has no discovery")
 data=b.museum_data(170); var duplicate: Dictionary=b.museum_donate(170,int(data.revision))
 check(not duplicate.get("ok",true) and duplicate.get("new_books",[1]).is_empty(),"duplicate has no discovery")
 b.museum_close(); var closed: Dictionary=b.museum_donate(170,int(data.revision))
 check(not closed.get("ok",true) and closed.get("new_books",[1]).is_empty(),"closed context has no discovery")
 var saved_path := dir.path_join("fifth-saved.txt")
 b.set_save_path(saved_path)
 var saved: Dictionary=b.save_game()
 check(saved.get("ok",false),"save after fifth donation")
 var fresh: Object=ClassDB.instantiate("TideGameBridge")
 fresh.new_game(1); fresh.set_save_path(saved_path)
 check(fresh.load_game().get("ok",false) and fresh.journal_data().get("collection_unlocked")==1 and fresh.journal_data().pages[old_count].get("title")==TITLES[0],"fresh bridge reload persists discovery")
 print("LOST_BOOKS checks=",checks," failures=",failures)
 quit(1 if failures else 0)
