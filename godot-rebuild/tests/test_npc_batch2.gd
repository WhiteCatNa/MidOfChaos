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
func route(id: int, label: String, minute: float, expected: Vector2, seed: int = 20261106) -> void:
 bridge.new_game(seed)
 bridge.set_save_path(savedir.path_join("slot-%d-%d-%d.txt" % [id,int(minute),seed]))
 wait_minute(minute)
 var n := person(id)
 if not check(not n.is_empty(),label+" snapshot visible"): return
 if not check(Vector2(n.get("pos")).distance_to(expected)<0.1,label+" scheduled position"): return
 var target: Vector2 = n.get("pos")
 check(bool(bridge.can_walk(target)),label+" scheduled position is walkable")
 if not walk(target + Vector2(0,5)): return
 var q: Dictionary = bridge.query_at(target)
 if int(q.get("index",-1))!=int(n.get("index",-2)): print("QUERY_COLLISION expected=",n," actual=",q)
 check(int(q.get("index",-1))==int(n.get("index",-2)),label+" mouse query NPC")
 var talk: Dictionary = bridge.interact()
 if not check(str(talk.get("kind",""))=="dialog" and str(talk.get("name",""))==label,label+" real talk"): return
 check(not talk.get("lines",[]).is_empty(),label+" full dialogue returned")
 var index := int(talk.get("npc",-1))
 var before := items()
 var gift: Dictionary = bridge.gift(index)
 check(bool(gift.get("ok",false)) and items()==before-1,label+" actual gift consumes item")
 check(int(gift.get("relation",0))>int(talk.get("relation",0)),label+" gift raises relation")
 check(not bool(bridge.gift(-1).get("ok",true)),label+" wrong index rejected")
 if walk(target+Vector2(0,25)):
  check(not bool(bridge.gift(index).get("ok",true)),label+" moved-away gift rejected")
 if not walk(target+Vector2(0,5)): return
 talk=bridge.interact()
 if not check(str(talk.get("kind",""))=="dialog" and str(talk.get("name",""))==label,label+" retalk before save"): return
 check(bool(bridge.save_game().get("ok",false)),label+" save")
 check(bool(bridge.load_game().get("ok",false)),label+" load")
 check(not bool(bridge.gift(index).get("ok",true)),label+" stale dialogue after load rejected")
 print("ROUTE ",label," clock=",bridge.snapshot().get("clock")," weather=",bridge.snapshot().get("weather")," target=",target," steps=",steps)
# Core-generated states are separate from normal routes.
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
 var expected := scene == 0 or (scene == 2 and visitor) or (scene == 1 and not visitor and spouse == id and (minute >= 1080 or minute < 540))
 check((not n.is_empty()) == expected,name+" visible state")
 if expected:
  var pos: Vector2 = n.get("pos")
  var expected_pos := Vector2.ZERO
  if visitor: expected_pos = Vector2(36+(id%6)*14,56) if scene==2 else Vector2(148+(id%4)*8,220)
  elif scene==1: expected_pos = Vector2(100,56)
  elif festival: expected_pos=Vector2(150+(id%8)*12,188+(id/8)*10)
  if visitor or scene==1 or festival:
   check(pos.distance_to(expected_pos)<0.1,name+" Core position")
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


func boundary_fixture(day: int, minute: int) -> void:
 var path := OS.get_environment("MOC_SOCIAL_FIXTURES").path_join("boundary-%d-%d.txt" % [day,minute])
 bridge.new_game(20261106)
 bridge.set_save_path(path)
 if not check(bool(bridge.load_game().get("ok",false)),"boundary load %d/%d" % [day,minute]): return
 var snapshot: Dictionary=bridge.snapshot()
 for id in [12,13,14,16]:
  var n:=person(id)
  if not check(not n.is_empty(),"boundary visible %d/%d/%d" % [id,day,minute]): continue
  var expected := Vector2.ZERO
  match id:
   12: expected=Vector2(360,268) if minute>=540 and minute<1020 else (Vector2(200,216) if minute>=1020 and minute<1140 else Vector2(180,292))
   13: expected=Vector2(440,268) if minute>=600 and minute<1080 else Vector2(220,292)
   14: expected=Vector2(420,300) if minute>=420 and minute<960 else (Vector2(300,140) if minute>=960 and minute<1080 and snapshot.get("flats_walkable",false) else Vector2(260,292))
   16: expected=Vector2(348,228) if minute>=480 and minute<1020 else Vector2(340,292)
  check(Vector2(n.get("pos")).distance_to(expected)<0.1,"boundary position %d/%d/%d" % [id,day,minute])
 print("BOUNDARY day=",day," minute=",minute," weather=",snapshot.get("weather"))

func heart_fixture(id: int) -> void:
 var dir := OS.get_environment("MOC_SOCIAL_FIXTURES")
 var source := dir.path_join("heart-%d.txt" % id)
 var path := savedir.path_join("heart-%d.txt" % id)
 if not check(DirAccess.copy_absolute(source,path)==OK,"copy heart fixture %d" % id): return
 bridge.new_game(20261106)
 bridge.set_save_path(path)
 if not check(bool(bridge.load_game().get("ok",false)),"heart fixture loads %d" % id): return
 var expected := FileAccess.open(dir.path_join("heart-%d.expected" % id),FileAccess.READ)
 if not check(expected != null,"expected text exists %d" % id): return
 var lines: Array[String] = []
 while not expected.eof_reached():
  var line := expected.get_line()
  if not line.is_empty(): lines.append(line)
 check(lines.size() == (5 if id == 16 else 6),"expected heart count %d" % id)
 for i in range(lines.size()):
  var talk: Dictionary=bridge.interact()
  if not check(int(talk.get("npc_id",-1))==id,"heart NPC %d/%d" % [id,i]): return
  var body: Array=talk.get("lines",[])
  check(not body.is_empty() and str(body[0])==lines[i],"heart actual first line %d/%d" % [id,i])
  if i==0:
   check(bool(bridge.save_game().get("ok",false)),"heart save %d" % id)
   check(bool(bridge.load_game().get("ok",false)),"heart reload %d" % id)
 if id==16:
  var talk: Dictionary=bridge.interact()
  check(not bool(talk.get("can_marry",true)),"Tao is not marriage eligible")
  check(not bool(bridge.propose(int(talk.get("npc",-1))).get("ok",true)),"Tao proposal refused")
 print("HEART_FIXTURE id=",id," delivered=",lines.size())

func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"):
  printerr("SOCIAL_FAIL missing bridge"); quit(1); return
 bridge=ClassDB.instantiate("TideGameBridge")
 savedir=OS.get_cache_dir().path_join("npc-batch2-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
 DirAccess.make_dir_recursive_absolute(savedir)
 bridge.set_save_path(savedir.path_join("slot.txt"))
 route(12,"阿梅",365,Vector2(180,292))
 route(13,"小云",365,Vector2(220,292))
 route(14,"阿山",365,Vector2(260,292))
 route(16,"阿桃",365,Vector2(340,292))
 route(12,"阿梅",545,Vector2(360,268))
 route(13,"小云",605,Vector2(440,268))
 route(14,"阿山",425,Vector2(420,300))
 route(16,"阿桃",485,Vector2(348,228))
 route(3,"阿强",485,Vector2(340,228))
 route(16,"阿桃",1025,Vector2(340,292))
 print("BATCH2_NORMAL checks=",checks," failures=",failures," steps=",steps)
 var legacy_before := checks
 for id in [0,1,2,3,4,8]:
  bridge.new_game(20261106)
  wait_minute(365)
  var old := person(id)
  if check(not old.is_empty(),"legacy visible %d" % id): route(id,str(old.get("name")),365,Vector2(old.get("pos")))
 print("BATCH2_LEGACY checks=",checks-legacy_before," failures=",failures)
 var normal_checks := checks
 for id in [12,13,14,16]:
  fixture(id,1,360,28,false,false,false)
  if id != 16:
   fixture(id,1,360,id,false,false,false)
   fixture(id,1,360,id,true,false,false)
   fixture(id,1,600,id,true,false,false)
   fixture(id,1,480,id,true,true,false)
  fixture(id,2,600,28,false,true,false)
  fixture(id,2,600,28,false,false,false)
  fixture(id,8,600,28,false,true,false)
  fixture(id,0,1020,28,false,false,true)
  fixture(id,1,1020,28,false,false,true)
 print("BATCH2_FIXTURES checks=",checks-normal_checks," failures=",failures)
 var before_boundary := checks
 for day in [0,28,56,84]:
  for minute in [479,480,1019,1020]: boundary_fixture(day,minute)
 print("BATCH2_BOUNDARY checks=",checks-before_boundary," failures=",failures)
 var before_heart := checks
 var heart_failures := failures
 for id in [12,13,14,16]: heart_fixture(id)
 print("BATCH2_HEART checks=",checks-before_heart," failures=",failures-heart_failures)
 quit(1 if failures else 0)
