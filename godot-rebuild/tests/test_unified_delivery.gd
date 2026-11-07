extends SceneTree
var checks:=0
var failures:=0
var b: Object
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  printerr("UNIFIED_DELIVERY_FAIL ",label)
func contents(path: String) -> String:return FileAccess.get_file_as_string(path)
func write(path: String,text: String) -> void:
 var f:=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(text);f.close()
func memory_count(id: int) -> int:
 for person: Dictionary in b.journal_data().people:
  if int(person.id)==id:return person.memories.size()
 return 0
func run() -> void:
 var fixtures:=OS.get_environment("MOC_SAVE11_FIXTURE_DIR")
 var output:=OS.get_environment("MOC_UNIFIED_DIR")
 if not fixtures.is_absolute_path() or not output.is_absolute_path():quit(2);return
 DirAccess.make_dir_recursive_absolute(output)
 b=ClassDB.instantiate("TideGameBridge")
 for id in [6,10,11]:
  for legacy in [false,true]:
   var stem:="legacy-interact-%d" % id if legacy else "interact-%d" % id
   var path:=output.path_join(stem+".txt")
   write(path,contents(fixtures.path_join(stem+".txt")))
   b.set_save_path(path)
   check(bool(b.load_game().get("ok",false)),stem+" valid joint fixture")
   check(memory_count(id)==0,"queued/legacy content is not delivered history")
   var visible:=false
   for person: Dictionary in b.snapshot().npcs:
    if int(person.id)==id:visible=true
   check(visible,"base53 real NPC cast retained")
   var d: Dictionary=b.interact()
   check(str(d.get("kind",""))=="dialog" and int(d.get("npc_id",-1))==id,"actual visible near NPC interaction")
   if legacy:
    check(str(d.lines[0])=="original unread legacy","legacy exact first line precedes new dedicated")
    check(not d.has("heart_content_key") and memory_count(id)==0,"legacy never claims dedicated delivery")
    d=b.interact()
   var key:="heart:%d:2:1" % id
   check(str(d.get("heart_content_key",""))==key and int(d.get("heart_content_revision",0))==1,"actual Talk commits stable dedicated identity")
   check(memory_count(id)==1,"dedicated mask only after actual returned line")
   check(bool(b.save_game().get("ok",false)),"save delivered history")
   var saved:=contents(path)
   var epoch_before: int=b.husbandry_data().epoch
   check(bool(b.load_game().get("ok",false)),"reload exact delivery")
   check(int(b.husbandry_data().epoch)!=epoch_before,"S11 successful load invalidates animal epoch")
   check(memory_count(id)==1,"history survives reload")
   var repeated: Dictionary=b.interact()
   check(not repeated.has("heart_content_key"),"no repeat after reload")
   var bad:=output.path_join(stem+"-bad.txt")
   write(bad,saved.replace("heart_content11 %d 1" % id,"heart_content11 %d 2" % id))
   var hash_before:=FileAccess.get_sha256(bad)
   b.set_save_path(bad)
   var before:=JSON.stringify(b.snapshot())
   var journal:=JSON.stringify(b.journal_data())
   var bad_epoch: int=b.husbandry_data().epoch
   check(not bool(b.load_game().get("ok",true)),"unknown dedicated revision rejected")
   check(int(b.husbandry_data().epoch)==bad_epoch,"S11 failed load retains animal epoch")
   check(before==JSON.stringify(b.snapshot()) and journal==JSON.stringify(b.journal_data()),"bad load retains full projected world/history")
   check(hash_before==FileAccess.get_sha256(bad),"bad candidate unchanged")
 b=null
 print("UNIFIED_DELIVERY checks=%d failures=%d" % [checks,failures])
 quit(1 if failures else 0)
