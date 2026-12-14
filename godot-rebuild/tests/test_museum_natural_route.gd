extends SceneTree
var b: Object
var checks:=0
var failures:=0
var steps:=0
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:failures+=1;printerr("MUSEUM_NATURAL_FAIL ",label)
 return ok
func place(key: String) -> Vector2:
 for row: Dictionary in b.snapshot().places:
  if row.key==key: return row.pos
 check(false,"missing "+key)
 return Vector2.INF
func walk(goal: Vector2) -> bool:
 var route: Array=b.path_to(goal)
 if not check(not route.is_empty(),"path to "+str(goal)):return false
 for p: Vector2 in route:
  for i in range(400):
   var before: Vector2=b.snapshot().player
   if before.distance_to(p)<.6:break
   b.move_towards(p,.025);b.tick(.025);steps+=1
   if Vector2(b.snapshot().player).distance_to(before)<.0001:return check(false,"blocked "+str(p))
 return check(Vector2(b.snapshot().player).distance_to(goal)<2,"reached "+str(goal))
func cast_finish(token: int) -> Dictionary:
 var result: Dictionary={}
 for i in range(4000):
  var state: Dictionary=b.fishing_data()
  if not state.get("active",false):break
  var gap: float=state.fish_center-state.bar_center
  result=b.fishing_step(token,0 if abs(gap)<.02 else (1 if gap>0 else -1),1.0/60.0)
 return result
func item_count(id: int) -> int:
 var count:=0
 for row: Dictionary in b.snapshot().inventory:
  if int(row.get("id"))==id:count+=int(row.get("count"))
 return count
func artifact_id() -> int:
 for row: Dictionary in b.snapshot().inventory:
  var id:=int(row.get("id",-1))
  if id>=141 and id<194 and int(row.get("count",0))>0:return id
 return -1
func run() -> void:
 var directory:=OS.get_environment("MOC_MUSEUM_NATURAL_DIR")
 if not directory.is_absolute_path():printerr("MUSEUM_NATURAL_FAIL missing isolated directory");quit(2);return
 DirAccess.make_dir_recursive_absolute(directory)
 b=ClassDB.instantiate("TideGameBridge");b.new_game(20261106);b.set_save_path(directory.path_join("slot.txt"))
 if not walk(preload("fishing_route.gd").standing(b)):quit(1);return
 # This minute was selected by an offline Core counterfactual; the route below
 # advances only through public tick and performs the actual catch itself.
 for i in range(5000):
  if float(b.snapshot().minute)>=370.0:break
  b.tick(.05)
 check(int(b.snapshot().minute)==370,"normal clock reaches identified minute")
 for attempt in range(8):
  if artifact_id()>=0:break
  var cast: Dictionary=b.interact()
  if not check(cast.get("ok",false) and cast.get("code")=="active","natural cast starts %d" % attempt):quit(1);return
  var caught:=cast_finish(int(cast.session_id))
  print("NATURAL_CAST attempt=",attempt," minute=",b.snapshot().minute," awards=",caught.get("awards",[]))
  if not check(caught.get("code")=="caught","actual fishing catch %d" % attempt):quit(1);return
  if artifact_id()<0:
   for i in range(6):b.tick(.05)
 var found:=artifact_id()
 if not check(found>=141 and found<194,"natural fishing yields actual artifact"):quit(1);return
 print("NATURAL_ARTIFACT id=",found," seed=20261106 minute=",b.snapshot().minute," steps=",steps)
 if not walk(place("museum")):quit(1);return
 var entry: Dictionary=b.interact()
 if not check(entry.get("ok",false) and b.snapshot().scene_key=="museum","normal museum door"):quit(1);return
 if not walk(place("museum_artifact")):quit(1);return
 var menu: Dictionary=b.interact()
 if not check(menu.get("kind")=="museum" and menu.get("cabinet")==0,"normal artifact cabinet"):quit(1);return
 var data: Dictionary=b.museum_data(found)
 if not check(data.get("selected",{}).get("can_donate",false),"natural artifact eligible"):quit(1);return
 var before:=item_count(found);var donated: Dictionary=b.museum_donate(found,int(data.revision))
 check(donated.get("code")=="donated" and item_count(found)==before-1 and b.snapshot().museum.artifact_count==1,"natural artifact donated")
 var shown: Array=[found-141+1]
 check(b.snapshot().museum.artifact_shelf==shown and b.snapshot().museum.mineral_shelf.is_empty(),"only the donated artefact is displayed")
 check(b.save_game().get("ok",false),"save donation in museum")
 var reopened: Object=ClassDB.instantiate("TideGameBridge")
 reopened.new_game(1);reopened.set_save_path(directory.path_join("slot.txt"))
 check(reopened.load_game().get("ok",false),"fresh Bridge reloads saved museum")
 var remaining:=0
 for row: Dictionary in reopened.snapshot().inventory:
  if int(row.get("id"))==found:remaining+=int(row.get("count"))
 check(reopened.snapshot().museum.artifact_shelf==shown,"the same mount after reloading")
 check(reopened.snapshot().scene_key=="museum" and reopened.snapshot().museum.artifact_count==1 and remaining==before-1,"donation persists in fresh Bridge")
 var exit_path: Array=reopened.path_to(Vector2(80,88))
 if not check(not exit_path.is_empty(),"fresh Bridge can plan exit"):quit(1);return
 for p: Vector2 in exit_path:
  for i in range(400):
   if Vector2(reopened.snapshot().player).distance_to(p)<.6:break
   reopened.move_towards(p,.025)
 var left: Dictionary=reopened.interact()
 check(left.get("ok",false) and reopened.snapshot().scene_key=="overworld","fresh Bridge exits museum safely")
 print("MUSEUM_NATURAL checks=",checks," failures=",failures," steps=",steps)
 quit(1 if failures else 0)
