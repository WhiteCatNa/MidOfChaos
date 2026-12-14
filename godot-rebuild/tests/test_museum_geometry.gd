extends SceneTree
var game: Node
var b: Object
var checks:=0
var failures:=0
var directory: String
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:failures+=1;printerr("MUSEUM_GEOMETRY_FAIL ",label)
 return ok
func key(code: int,pressed: bool) -> void:
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=pressed
 Input.parse_input_event(e);Input.flush_buffered_events()
func pos() -> Vector2:return b.snapshot().player
const DOORS := [Vector2(402,234),Vector2(481,233)]
const LEFT := [-19.,-24.5]
const RIGHT := [19.,18.5]
func inside_base(p: Vector2,index: int) -> bool:
 var local: Vector2=p-DOORS[index]
 return local.x>LEFT[index] and local.x<RIGHT[index] and local.y> -12. and local.y< -3.
func load_fixture(index: int) -> bool:
 var path:=directory.path_join("geometry-%d.txt" % index)
 var before:=FileAccess.get_file_as_string(path);b.set_save_path(path)
 var response: Dictionary=b.load_game()
 check(FileAccess.get_file_as_string(path)==before,"load does not rewrite fixture")
 game._refresh()
 return check(response.get("ok",false),"valid fixture loads")
func walk(goal: Vector2) -> bool:
 var path: Array=b.path_to(goal)
 if not check(not path.is_empty(),"find valid path"):return false
 for p: Vector2 in path:
  var start:=pos();var samples:=maxi(1,ceili(start.distance_to(p)/.25))
  for i in range(1,samples+1):check(b.can_walk(start.lerp(p,float(i)/samples)),"path segment avoids solid interior")
  for i in range(400):
   if pos().distance_to(p)<.1:break
   b.move_towards(p,.025)
 return check(pos().distance_to(goal)<2,"arrive")
func run() -> void:
 directory=OS.get_environment("MOC_MUSEUM_GEOMETRY_FIXTURES")
 var output:=OS.get_environment("MOC_MUSEUM_GEOMETRY_DIR")
 if not directory.is_absolute_path() or not output.is_absolute_path():printerr("MUSEUM_GEOMETRY_FAIL isolated paths required");quit(2);return
 DirAccess.make_dir_recursive_absolute(output)
 game=load("res://Main.tscn").instantiate();game.save_path_override=output.path_join("fresh.txt");game.audio_settings_path_override=output.path_join("audio.cfg")
 root.add_child(game);game.set_physics_process(false);game.set_process(false);await process_frame
 b=game.bridge
 var door: Array=DOORS
 var interior: Array[Vector2]=[]
 var safe: Array[Vector2]=[]
 var edges: Array[Vector2]=[]
 var corner_start: Array[Vector2]=[]
 var corner_goal: Array[Vector2]=[]
 for i in range(2):
  interior.append(door[i]+Vector2(0,-6))
  safe.append(door[i]+Vector2(0,-2.5))
  edges.append(door[i]+Vector2(0,-3))
  corner_start.append(door[i]+Vector2(LEFT[i]-.5,-4))
  corner_goal.append(door[i]+Vector2(LEFT[i]+1,-2.5))
 for i in range(2):
  if not load_fixture(i):continue
  var recovered:=pos();var snap: Dictionary=b.snapshot()
  check(recovered==safe[i] and b.can_walk(recovered),"nearest safe half-grid recovery %d" % i)
  check(snap.inventory[9].get("count")==3 and snap.inventory[9].get("quality")==3 and snap.inventory[9].get("day")==0 and snap.museum.total_count==1 and int(snap.money)==86 and abs(float(snap.minute)-600)<.001,"recovery preserves inventory museum money clock")
  check(load_fixture(i) and pos()==recovered,"recovery deterministic")
  check(not b.can_walk(interior[i]) and b.path_to(interior[i]).is_empty(),"solid interior rejects walking and route")
  check(load_fixture(i+2) and pos()==edges[i],"valid exact edge unchanged")
  check(load_fixture(i+4) and pos()==corner_start[i] and b.can_walk(corner_goal[i]),"diagonal endpoints legal")
  b.move(Vector2(1,1),.05)
  check(pos().x<=float(corner_start[i].x)+.01 and pos().y>float(corner_start[i].y),"public diagonal slides without cutting corner")
  check(load_fixture(i+4),"reload corner start")
  key(KEY_D,true);key(KEY_S,true);game._physics_process(.05);key(KEY_D,false);key(KEY_S,false)
  check(pos().x<=float(corner_start[i].x)+.01 and pos().y>float(corner_start[i].y),"actual Main direction input cannot cut corner")
  check(load_fixture(i+4),"reload for path")
  if walk(corner_goal[i]):check(pos().distance_to(corner_goal[i])<2,"path rounds corner")
  if walk(door[i]):
   var crossed:=false
   for j in range(8):
    b.move(Vector2.UP,.05)
    crossed=crossed or inside_base(pos(),i) or not b.can_walk(pos())
    print("GEOMETRY_DIRECTION building=",i," step=",j," position=",pos()," inside=",inside_base(pos(),i))
   check(not crossed,"public direction never enters exact building rectangle")
   if not walk(door[i]):continue
   game._refresh();key(KEY_W,true);crossed=false
   for j in range(8):
    game._physics_process(.05)
    crossed=crossed or inside_base(pos(),i) or not b.can_walk(pos())
    print("GEOMETRY_MAIN_DIRECTION building=",i," step=",j," position=",pos()," inside=",inside_base(pos(),i))
   key(KEY_W,false)
   check(not crossed,"actual Main direction never enters exact building rectangle")
   if not walk(door[i]):continue
   var entered: Dictionary=b.interact()
   check(entered.get("ok",false) and b.snapshot().scene_key==("museum" if i==0 else "smith"),"door enters correct room")
   if walk(Vector2(80,88)):
    var exited: Dictionary=b.interact()
    check(exited.get("ok",false) and b.snapshot().scene_key=="overworld" and b.can_walk(pos()),"door exits to safe ground")
 print("MUSEUM_GEOMETRY checks=",checks," failures=",failures)
 game._shutdown_audio();var deadline:=Time.get_ticks_usec()+500000
 while Time.get_ticks_usec()<deadline:await process_frame
 game.queue_free();await process_frame
 quit(1 if failures else 0)
