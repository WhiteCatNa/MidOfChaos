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
func wait_minute(minute: float) -> void:
 for i in range(5000):
  if float(bridge.snapshot().get("minute",0)) >= minute: return
  bridge.tick(0.05)
 check(false,"time did not advance")
func items() -> int:
 var count := 0
 for item in bridge.snapshot().get("inventory",[]): count += int(item.get("count",0))
 return count
# Schedule samples below are for Coastal with its 50 ms village walk ticks.
# Movement may continue en route. Reacquire only the same resident.
func approach(id: int) -> bool:
 for attempt: int in 6:
  var n := person(id)
  if not check(not n.is_empty(),"resident %d remains in the village" % id): return false
  var here: Dictionary = bridge.snapshot().prompt
  if here.get("kind")==1 and here.get("index")==n.index: return true
  if not walk(n.pos): return false
 return check(false,"unable to approach resident %d" % id)
func home_pin() -> Vector2:
 for p: Dictionary in bridge.snapshot().places:
  if p.key=="home": return p.pos
 check(false,"outdoor home pin")
 return Vector2.INF
func route(id: int, label: String, minute: float, seed: int = 20261106) -> void:
 bridge.new_game(seed)
 bridge.set_save_path(savedir.path_join("slot-%d-%d-%d.txt" % [id,int(minute),seed]))
 wait_minute(minute)
 var n := person(id)
 if not check(not n.is_empty(),label+" snapshot visible"): return
 var here: Vector2=n.pos
 var live: Dictionary=bridge.query_at(here)
 if not check(n.name==label and bridge.can_walk(here),label+" on walkable ground"): return
 if not check(live.kind==1 and live.index==n.index,label+" can be targeted while walking"): return
 if not approach(id): return
 n = person(id)
 var target: Vector2 = n.get("pos")
 var q: Dictionary = bridge.query_at(target)
 check(int(q.get("index",-1))==int(n.get("index",-2)),label+" mouse query NPC")
 var talk: Dictionary = bridge.interact()
 if not check(str(talk.get("kind",""))=="dialog" and str(talk.get("name",""))==label,label+" real talk"): return
 var index := int(talk.get("npc",-1))
 var before := items()
 var gift: Dictionary = bridge.gift(index)
 check(bool(gift.get("ok",false)) and items()==before-1,label+" actual gift consumes item")
 check(int(gift.get("relation",0))>int(talk.get("relation",0)),label+" gift raises relation")
 check(not bool(bridge.gift(-1).get("ok",true)),label+" wrong index rejected")
 var far := target + Vector2(0,25)
 if not bridge.can_walk(far): far=target+Vector2(-25,0)
 if walk(far):
  check(not bool(bridge.gift(index).get("ok",true)),label+" moved-away gift rejected")
 if not approach(id): return
 talk=bridge.interact()
 if not check(str(talk.get("kind",""))=="dialog" and str(talk.get("name",""))==label,label+" retalk before save"): return
 check(bool(bridge.save_game().get("ok",false)),label+" save")
 check(bool(bridge.load_game().get("ok",false)),label+" load")
 check(not bool(bridge.gift(index).get("ok",true)),label+" stale dialogue after load rejected")
 print("ROUTE ",label," clock=",bridge.snapshot().get("clock")," weather=",bridge.snapshot().get("weather")," target=",target," steps=",steps)
# Core-generated, save/load-validated state probes, separate from new-game routes.
func fixture(id: int, scene: int, minute: float, spouse: int, married: bool, visitor: bool, festival: bool) -> void:
 bridge.new_game(20261106)
 var name := "fixture-%d-%d-%d-%d-%d-%d-%d" % [id,scene,int(minute),spouse,int(married),int(visitor),int(festival)]
 var directory := OS.get_environment("MOC_SOCIAL_FIXTURES")
 if not check(not directory.is_empty(),name+" fixture directory"): return
 var path := directory.path_join(name+".txt")
 if not check(FileAccess.file_exists(path),name+" core fixture exists"): return
 bridge.set_save_path(path)
 if not check(bool(bridge.load_game().get("ok",false)),name+" Core-generated fixture load"): return
 var n := person(id)
 var expected := scene == 0 or (scene == 2 and visitor) or (scene == 1 and not visitor and married and spouse == id and (minute >= 1080 or minute < 540))
 check((not n.is_empty()) == expected,name+" visible state")
 if expected and n.is_empty(): return
 if expected:
  var pos: Vector2 = n.get("pos")
  var expected_pos := Vector2.ZERO
  if visitor and scene==2:
   # Core-only saves use the legacy six-slot queue. The bridge assigns
   # distinct browsing places before showing the first frame.
   var saved := FileAccess.get_file_as_string(path)
   check(("\nnpcx9 %d %d 56 " % [id,36+(id%6)*14]) in saved,name+" Core queue position")
   expected_pos = {6:Vector2(31,60),10:Vector2(94,57),11:Vector2(94,57)}[id]
   for other in bridge.snapshot().get("npcs",[]):
    if int(other.id)!=id: check(pos.distance_to(other.pos)>=7.5,name+" aisle clear for other guests")
  elif visitor: expected_pos = Vector2(148+(id%4)*8,220)
  elif scene==1: expected_pos = Vector2(100,56)
  elif festival: expected_pos={6:Vector2(198,251),10:Vector2(212,190),11:Vector2(223,195)}[id]
  if visitor or scene==1 or festival:
   check(pos.distance_to(expected_pos)<0.1,name+" visible interaction position")
  var query: Dictionary = bridge.query_at(pos)
  check(int(query.get("index",-1))==int(n.get("index",-2)),name+" query same NPC")
  if walk(pos+Vector2(0,4)):
   var talk: Dictionary = bridge.interact()
   if check(str(talk.get("kind",""))=="dialog" and int(talk.get("npc",-1))==int(n.get("index",-2)),name+" talk same NPC"):
    var before := items()
    var gift: Dictionary = bridge.gift(int(talk.get("npc",-1)))
    check(bool(gift.get("ok",false)) and items()==before-1,name+" gift consumes item")
 else:
  check(not bool(bridge.gift(id).get("ok",true)),name+" hidden cannot gift")
 print("FIXTURE ",name," expected=",expected," found=",not n.is_empty())

# Check the itinerary independently from the path used by a player to
# reach the resident. A pedestrian may still be walking at shift change.
func schedule() -> void:
 bridge.new_game(20261106)
 var posts := {}
 for a: Dictionary in bridge.snapshot().layout_geometry.npc_anchors:
  if a.id in ["zhou_home","zhou_route","ji_home","hai_home"]:
   posts[a.id]=a
 check(posts.size()==4,"coastal shift anchors")
 if posts.size()!=4: return
 # The beacon is an outdoor work post shared by the two layouts.
 posts["beacon"]={"pos":Vector2(40,192),"npc":10,"radius":3.0}
 var rounds := [["zhou_home",360,385,6],["ji_home",360,385,10],
                ["hai_home",360,385,11],["zhou_route",540,595,6],
                ["zhou_home",960,1030,6],["beacon",960,1030,10]]
 var visited := {}
 for minute: int in range(360,1031,2):
  wait_minute(minute)
  for i: int in rounds.size():
   var task: Array=rounds[i]
   if visited.has(i) or minute<task[1] or minute>task[2]: continue
   var anchor: Dictionary=posts[task[0]]
   var n:=person(task[3])
   if n.is_empty() or anchor.npc!=n.id: continue
   if n.pos.distance_to(anchor.pos)<=minf(3.0,anchor.radius):
    visited[i]=minute
 for i: int in rounds.size():
  check(visited.has(i),"arrived at %s by %d" % [rounds[i][0],rounds[i][2]])
 print("SCHEDULE arrivals=",visited)

func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"):
  printerr("SOCIAL_FAIL missing bridge"); quit(1); return
 bridge=ClassDB.instantiate("TideGameBridge")
 savedir=OS.get_cache_dir().path_join("social-bridge-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
 DirAccess.make_dir_recursive_absolute(savedir)
 bridge.set_save_path(savedir.path_join("slot.txt"))
 schedule()
 route(6,"小周",9*60+5)
 route(10,"阿吉",16*60+5)
 route(11,"阿海",6*60+5)
 route(6,"小周",6*60+5)
 route(10,"阿吉",6*60+5)
 route(11,"阿海",15*60)
 var wet_seed := -1
 for seed in range(1,400):
  bridge.new_game(seed)
  var weather := str(bridge.snapshot().get("weather",""))
  if weather == "雨" or weather == "台风" or weather == "暴雨":
   wet_seed=seed
   print("WEATHER_SEED ",seed," ",weather)
   break
 if check(wet_seed>0,"find natural wet weather seed"):
  route(6,"小周",9*60+5,wet_seed)
 bridge.new_game(20261106)
 check(not bool(bridge.gift(6).get("ok",true)),"remote gift rejected")
 var zhou := person(6)
 if check(not zhou.is_empty(),"stale-cross-scene start visible") and approach(6):
  var before_scene: Dictionary = bridge.interact()
  check(str(before_scene.get("name",""))=="小周","open dialogue before crossing")
 if walk(home_pin()):
  bridge.interact()
  check(str(bridge.snapshot().get("scene_key"))=="home","enter home normally")
  for id in [6,10,11]: check(person(id).is_empty(),"outdoor NPC absent at home %d" % id)
  check(not bool(bridge.gift(6).get("ok",true)),"cross-scene gift rejected")
 var normal_checks := checks
 var normal_failures := failures
 for id in [6,10,11]:
  fixture(id,1,360,28,false,false,false) # unwed, ordinary schedule
  fixture(id,1,360,id,false,false,false) # engaged, no shared home until married
  fixture(id,1,360,id,true,false,false) # married at home
  fixture(id,1,600,id,true,false,false) # daytime outside
  fixture(id,1,480,id,true,true,false) # shop visitor takes precedence
  fixture(id,2,600,28,false,true,false) # shop visitor
  fixture(id,2,600,28,false,false,false) # ordinary outdoors
  fixture(id,8,600,28,false,true,false) # shop visitor never in saloon
  fixture(id,0,1020,28,false,false,true) # festival gathering
  fixture(id,1,1020,28,false,false,true) # festival not in home
 print("FIXTURE_RESULT checks=",checks-normal_checks," failures=",failures-normal_failures)
 print("SOCIAL_RESULT checks=",checks," failures=",failures," steps=",steps," dir=",savedir)
 quit(1 if failures else 0)
