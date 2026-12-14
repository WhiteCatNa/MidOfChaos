extends SceneTree
var b: Object
var checks:=0
var failures:=0
var steps:=0
var savedir: String
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> bool:
 checks+=1
 if not ok: failures+=1;printerr("JOINT_FAIL ",message)
 return ok
func place(key: String) -> Vector2:
 for p: Dictionary in b.snapshot().get("places",[]):
  if str(p.get("key"))==key: return p.pos
 check(false,"missing place "+key)
 return Vector2.ZERO
func walk(goal: Vector2) -> bool:
 var path: Array=b.path_to(goal)
 if not check(not path.is_empty(),"path "+str(goal)):return false
 for point: Vector2 in path:
  for i in range(400):
   var before: Vector2=b.snapshot().player
   if before.distance_to(point)<0.6:break
   b.move_towards(point,0.025);b.tick(0.025);steps+=1
   if Vector2(b.snapshot().player).distance_to(before)<0.0001:
    print("BLOCK_DEBUG goal=",goal," waypoint=",point," pos=",before," query=",b.query_at(before))
    return check(false,"blocked "+str(point))
 return check(Vector2(b.snapshot().player).distance_to(goal)<2,"arrive "+str(goal))
func tick_to_day(day: int) -> bool:
 for i in range(100000):
  if i%20==0 and int(b.snapshot().get("day",0))>=day:return true
  b.tick(0.05)
 return check(false,"day timeout %d" % day)
func fingerprint() -> String:
 return JSON.stringify(b.snapshot())
func rejects(id: int, rev: int, code: String) -> void:
 var before:=fingerprint();var result: Dictionary=b.buy_fishing_supply(id,rev)
 check(not result.get("ok",true) and result.get("code")==code and result.get("spent")==0 and result.get("added")==0,"reject "+code)
 check(fingerprint()==before,"reject preserves state "+code)
func finish_cast(token: int) -> Dictionary:
 var outcome: Dictionary={}
 for i in range(4000):
  var state: Dictionary=b.fishing_data()
  if not state.get("active",false): break
  var gap: float=state.fish_center-state.bar_center
  outcome=b.fishing_step(token,0 if abs(gap)<0.02 else (1 if gap>0 else -1),1.0/60.0)
 return outcome
func assert_busy(label: String) -> void:
 var snapshot:=JSON.stringify(b.snapshot());var fishing:=JSON.stringify(b.fishing_data())
 var h: Dictionary=b.buy_fishing_supply(0,2);var seed: Dictionary=b.buy_seed()
 check(not h.get("ok",true) and h.get("code")=="busy" and h.get("spent")==0 and h.get("added")==0,label+" hook busy")
 check(not seed.get("ok",true) and seed.get("code")=="busy",label+" seed busy")
 check(not b.fishing_supply_offers().get("available",true),label+" offers unavailable")
 for entry in [["select",b.select_hotbar(1)],["swap",b.swap_slot(1)],["gift",b.gift(0)],
   ["interact",b.interact()],["sell",b.sell(0)],["cook",b.cook(0)],["craft",b.craft(0)]]:
  check(not entry[1].get("ok",true) and entry[1].get("code")=="busy",label+" "+entry[0]+" blocked")
 b.move(Vector2.RIGHT,.05);b.move_towards(Vector2(300,204),.05);b.tick(.05)
 check(JSON.stringify(b.snapshot())==snapshot and JSON.stringify(b.fishing_data())==fishing,label+" all state and time frozen")
func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"):printerr("JOINT_FAIL missing bridge");quit(1);return
 b=ClassDB.instantiate("TideGameBridge");b.new_game(20261106)
 savedir=OS.get_cache_dir().path_join("joint-fish-supply-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]);DirAccess.make_dir_recursive_absolute(savedir)
 b.set_save_path(savedir.path_join("joint.txt"))
 if not walk(preload("fishing_route.gd").standing(b)):quit(1);return
 var first: Dictionary=b.interact()
 if not check(first.get("ok",false) and first.get("code")=="active","normal first cast begins"):quit(1);return
 var token:=int(first.session_id)
 assert_busy("active")
 check(b.fishing_pause(token).get("ok",false),"pause succeeds");assert_busy("paused")
 var paused: Dictionary=b.fishing_data();var money:int=b.snapshot().money;var inv:=JSON.stringify(b.snapshot().inventory);var minute:float=b.snapshot().minute
 check(b.save_game().get("ok",false),"paused save")
 var loaded: Dictionary=b.load_game();check(loaded.get("ok",false) and loaded.get("fishing_result",{}).get("code")=="restored","paused load restores")
 var restored: Dictionary=b.fishing_data()
 check(restored.get("paused",false) and restored.get("session_id")!=token and restored.get("progress")==paused.get("progress") and b.snapshot().money==money and JSON.stringify(b.snapshot().inventory)==inv and b.snapshot().minute==minute,"P1 restored state/token")
 check(b.fishing_resume(int(restored.session_id)).get("ok",false),"resume restored cast")
 var result:=finish_cast(int(restored.session_id))
 check(result.get("ok",false) and result.get("code")=="caught" and not result.get("awards",[]).is_empty(),"first cast actually caught")
 # Leave the pier before midnight so the rescue does not take us indoors.
 if not walk(place("home")):quit(1);return
 check(tick_to_day(4),"natural cart visit")
 if not walk(place("cart")):quit(1);return
 check(b.interact().get("kind")=="seeds","cart interaction")
 var bought: Dictionary=b.buy_fishing_supply(0,2)
 check(bought.get("ok",false) and bought.get("spent")==40 and bought.get("added")==1,"normal acquired barbed hook")
 var seed: Dictionary=b.seed_cart();var oldmoney:int=b.snapshot().money
 check(seed.get("price")==24 and b.buy_seed().get("ok",false) and b.snapshot().money==oldmoney-24,"seed purchase restored after cast")
 if not walk(preload("fishing_route.gd").standing(b)):quit(1);return
 for i in range(4000):
  if float(b.snapshot().minute)>=360:break
  b.tick(.05)
 var next: Dictionary=b.interact()
 if not check(next.get("ok",false) and next.get("code")=="active","new cast starts with purchased hook"):quit(1);return
 var has_hook:=false
 for hook: Dictionary in next.state.get("hooks",[]):
  if int(hook.get("item_id",-1))==132 and hook.get("count")==1 and hook.get("passive",false):has_hook=true
 check(has_hook,"purchased hook present as passive in real cast DTO")
 result=finish_cast(int(next.session_id))
 check(result.get("ok",false) and result.get("code")=="caught" and not result.get("awards",[]).is_empty(),"hooked cast actually caught")
 print("JOINT_FISH_SUPPLY checks=",checks," failures=",failures," steps=",steps," day=",b.snapshot().day)
 quit(1 if failures else 0)
