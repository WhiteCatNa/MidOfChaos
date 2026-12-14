extends SceneTree
# Real bridge movement and interaction, isolated saves; no world setters.
var bridge: Object
var checks := 0
var failures := 0
var steps := 0
var savedir := ""
func _initialize() -> void:
 call_deferred("run")
func check(value: bool, label: String) -> bool:
 checks += 1
 if not value:
  failures += 1
  printerr("SOCIAL_FAIL ", label)
 return value
func person(id: int) -> Dictionary:
 for n in bridge.snapshot().get("npcs", []):
  if int(n.get("id",-1)) == id: return n
 return {}
func walk(goal: Vector2) -> bool:
 var route: Array = bridge.path_to(goal)
 if not check(not route.is_empty(), "path to %s" % goal): return false
 for p in route:
  var dest: Vector2 = p
  for i in range(300):
   var before: Vector2 = bridge.snapshot().get("player")
   if before.distance_to(dest)<0.6: break
   bridge.move_towards(dest,0.025)
   bridge.tick(0.025)
   steps += 1
   var after: Vector2 = bridge.snapshot().get("player")
   if after.distance_to(before)<0.0001:
    return check(false,"blocked route %s" % dest)
 var at: Vector2 = bridge.snapshot().get("player")
 return check(at.distance_to(goal)<2.0,"arrive %s at %s" % [goal,at])
func wood_count() -> int:
 var count:=0
 for item in bridge.snapshot().get("inventory",[]):
  if str(item.get("name"))=="浮木": count+=int(item.get("count",0))
 return count
func run() -> void:
 bridge=ClassDB.instantiate("TideGameBridge")
 bridge.new_game(20261106)
 var scanned:={}
 for tick in range(50000):
  if wood_count()>=2: break
  var snap: Dictionary=bridge.snapshot()
  for d: Dictionary in snap.get("drift",[]):
   # Older packs used the wood icon. The current bridge distinguishes
   # driftwood in the inventory, while the beach has its own sprite.
   if bool(d.get("taken",false)) or int(d.get("icon",-1)) not in [4,7023]: continue
   var pos: Vector2=d.pos
   var tag:=str(snap.get("day"))+str(pos)
   if scanned.has(tag): continue
   scanned[tag]=true
   if not bridge.can_walk(pos+Vector2(0,5)): continue
   if walk(pos+Vector2(0,5)):
    var previous:=wood_count()
    var result: Dictionary=bridge.interact()
    if not check(result.get("ok",false) and wood_count()==previous+1,"picked up one piece of driftwood"):quit(1);return
    print("DRIFT_PICK pos=",pos," result=",result," wood=",wood_count())
   if wood_count()>=2: break
  if wood_count()<2: bridge.tick(0.05)
 if not check(wood_count()>=2,"two naturally collected driftwood"): quit(1);return
 var n:=person(3)
 if not check(not n.is_empty(),"boatwright visible"):quit(1);return
 var goal: Vector2=n.pos
 # The lane five units below his workplace is shared with passing NPCs.
 # Walk up to the boatwright and keep the identity assertion below.
 if not walk(goal+Vector2(0,2)): quit(1);return
 var talk: Dictionary=bridge.interact()
 if not check(int(talk.get("npc_id",-1))==3,"Qiang selected"):quit(1);return
 var i:=int(talk.npc)
 for gift_no in range(2):
  var held:=wood_count()
  var gift: Dictionary=bridge.gift(i)
  check(bool(gift.get("ok",false)),"driftwood gift accepted %d" % gift_no)
  check(wood_count()==held-1,"one piece of driftwood delivered")
  print("QIANG_GIFT ",gift," wood=",wood_count())
 var day:=int(bridge.snapshot().get("day"))
 for t in range(10000):
  if int(bridge.snapshot().get("day"))!=day: break
  bridge.tick(0.05)
 check(bool(bridge.snapshot().get("has_boat",false)),"boat delivered following day")
 print("BOAT_NORMAL checks=",checks," failures=",failures," day=",bridge.snapshot().get("day"))
 quit(1 if failures else 0)
