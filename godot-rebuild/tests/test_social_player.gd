extends SceneTree
var bridge: Object
var checks := 0
var failures := 0
var directory := ""
func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  printerr("SOCIAL_PLAYER_FAIL ",text)
 return ok
func load_fixture(name: String) -> bool:
 bridge.new_game(20261106)
 bridge.set_save_path(directory.path_join(name+".txt"))
 return check(bool(bridge.load_game().get("ok",false)),name+" valid fixture load")
func open_npc(id: int) -> Dictionary:
 var found: Dictionary = {}
 for row in bridge.snapshot().get("npcs",[]):
  if int(row.get("id",-1))==id: found=row
 if not check(not found.is_empty(),"npc %d visible" % id): return {}
 var result: Dictionary=bridge.interact()
 if not check(str(result.get("kind",""))=="dialog" and int(result.get("npc_id",-1))==id,"npc %d actual dialog" % id): return {}
 return result
func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"): printerr("SOCIAL_PLAYER_FAIL missing bridge");quit(1);return
 bridge=ClassDB.instantiate("TideGameBridge")
 directory=OS.get_environment("MOC_SOCIAL_PLAYER_FIXTURES")
 if not check(not directory.is_empty(),"fixture directory"): quit(1);return
 for id in [6,10,11]:
  if load_fixture("social-%d-3" % id):
   var d:=open_npc(id)
   if not d.is_empty():
    var i:=int(d.npc)
    check(d.get("can_marry",false) and d.get("relationship_state")=="single" and int(d.get("hearts",0))==3,"3 heart DTO")
    var x: Dictionary=bridge.date(i)
    check(not x.get("ok",true) and x.get("code")=="rule_rejected" and int(x.get("tide_flower_count",0))==1,"low hearts date reject without consume")
    check(bridge.date(9223372036854775807).get("code")=="invalid_context","wide index rejected")
  if load_fixture("social-%d-4" % id):
   var d:=open_npc(id)
   if not d.is_empty():
    var i:=int(d.npc)
    var x: Dictionary=bridge.date(i)
    check(x.get("ok",false) and x.get("code")=="dated" and x.get("relationship_state")=="dating_this" and x.get("tide_flower_count")==0,"date success")
    check(bridge.date(i).get("code")=="rule_rejected","repeat date")
    check(bridge.propose(i).get("code")=="rule_rejected","low hearts proposal")
  if load_fixture("social-%d-11" % id):
   var d:=open_npc(id)
   if not d.is_empty():
    var x: Dictionary=bridge.propose(int(d.npc))
    check(not x.get("ok",true) and x.get("code")=="rule_rejected" and x.get("keepsake_count")==1,"11 hearts proposal rejects")
  if load_fixture("social-%d-12" % id):
   var d:=open_npc(id)
   if not d.is_empty():
    var i:=int(d.npc)
    var x: Dictionary=bridge.propose(i)
    check(x.get("ok",false) and x.get("code")=="engaged" and x.get("relationship_state")=="engaged_this" and x.get("keepsake_count")==0 and x.get("wedding_days_left")==3,"direct proposal succeeds")
    check(not bridge.propose(i).get("ok",true),"repeat proposal rejected")
    check(bool(bridge.load_game().get("ok",false)),"reload invalidates active")
    check(bridge.propose(i).get("code")=="invalid_context","stale proposal rejected")
 for mode in range(4):
  if load_fixture("festival-%d" % mode):
   var expected: Array=["claimed","inventory_full","balance_full","already_claimed"]
   var outcome: Dictionary=bridge.claim_festival()
   check(outcome.get("code")==expected[mode] and bool(outcome.get("ok",false))==(mode==0),"festival typed %d" % mode)
   if mode==0: check(bridge.claim_festival().get("code")=="already_claimed","festival once")
 bridge.new_game(20261106)
 check(bridge.claim_festival().get("code")=="invalid_context","festival remote")
 print("SOCIAL_PLAYER checks=",checks," failures=",failures)
 quit(1 if failures else 0)
