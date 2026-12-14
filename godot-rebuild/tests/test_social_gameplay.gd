extends SceneTree
## Explicit legal native fixtures; Main+UI production command signal.
## Normal gift/calendar route must be tested separately before claiming completion.
var checks:=0
var failures:=0
var game: Node
var out: String
func _initialize() -> void: call_deferred("run")
func check(ok: bool, msg: String) -> bool:
 checks+=1
 if not ok: failures+=1;printerr("SOCIAL_GAMEPLAY_FAIL ",msg)
 return ok
func dispose_game() -> void:
 if not is_instance_valid(game):return
 # Each fixture owns a Main/AudioDirector instance. Drain actual mixer time
 # before creating the next instance or ending the test process.
 game._shutdown_audio()
 root.remove_child(game)
 game.free();game=null
 var deadline:=Time.get_ticks_usec()+500000
 while Time.get_ticks_usec()<deadline:await process_frame
func tap(code: int) -> void:
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true
 Input.parse_input_event(e);await process_frame
 e=e.duplicate();e.pressed=false;Input.parse_input_event(e);await process_frame
func case_run(id: int, hearts: int) -> void:
 var src:=OS.get_environment("MOC_SOCIAL_PLAYER_FIXTURES").path_join("social-%d-%d.txt" % [id,hearts])
 if not check(FileAccess.file_exists(src),"legal fixture exists"):return
 var slot:=out.path_join("fixture-%d-%d.txt" % [id,hearts])
 var f:=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(src));f.close()
 game=load("res://Main.tscn").instantiate();game.save_path_override=slot
 root.add_child(game);game.set_physics_process(false)
 game._progress_choice("continue");await process_frame
 if not check(game._session_started,"Main continues isolated fixture"):await dispose_game();return
 await tap(KEY_E)
 if not check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"actual E opens intended NPC dialogue"):await dispose_game();return
 game.ui._dialog_next.grab_focus();await process_frame
 var focus_before: Control=root.gui_get_focus_owner()
 var before_lines: Array=game.ui._dialog.get("lines",[]).duplicate(true)
 var before_line: int=game.ui._dialog_line
 var before_text: String=game.ui._dialog_text.text
 var npc:=int(game.ui._dialog.get("npc",-1))
 var snapshot_before:=JSON.stringify(game.bridge.snapshot())
 game.ui.command.emit("date",{"npc":-1});await process_frame
 check(game.ui._dialog_social_message.text=="先走近这位乡邻，再当面说。","invalid context full message remains readable")
 check(JSON.stringify(game.bridge.snapshot())==snapshot_before and root.gui_get_focus_owner()==focus_before,"invalid context preserves world and focus")
 var action: String="date" if hearts in [3,4] else "propose"
 var button: Button=game.ui._dialog_social_date if action=="date" else game.ui._dialog_social_propose
 check(is_instance_valid(button) and not button.disabled,"actual social control is available")
 button.pressed.emit();await process_frame
 var should_succeed:=hearts in [4,12]
 if not should_succeed:
  check(game.ui._modal=="dialog" and game.ui._dialog_line==before_line and game.ui._dialog_text.text==before_text and game.ui._dialog.get("lines",[])==before_lines,"rejected action preserves dialogue text and position")
  check(not game.ui._dialog_social_message.text.is_empty(),"original rejection retained in readable social panel")
  check(root.gui_get_focus_owner()==focus_before,"rejected action preserves focus")
 else:
  if game.ui._modal=="dialog":
   check(not game.ui._dialog_social_message.text.is_empty(),"original success retained in readable social panel")
   check(str(game.ui._dialog.get("relationship_state", "")) == ("dating_this" if hearts==4 else "engaged_this"),"actual updated relationship projected")
   check(game.ui._dialog.get("lines",[])==before_lines and game.ui._dialog_line==before_line,"successful relationship update does not retalk or reset")
 await dispose_game()
func normal_gift(id: int) -> void:
 var slot:=out.path_join("normal-%d.txt" % id)
 game=load("res://Main.tscn").instantiate();game.save_path_override=slot
 root.add_child(game);game.set_physics_process(false)
 if not check(game._session_started,"normal new game starts for %d" % id):await dispose_game();return
 var person: Dictionary={}
 for row: Dictionary in game.bridge.snapshot().get("npcs",[]):
  if int(row.get("id",-1))==id:person=row
 if not check(not person.is_empty(),"normal initial NPC visible %d" % id):await dispose_game();return
 var path: Array=game.bridge.path_to(person.pos)
 if not check(not path.is_empty(),"normal walk path exists %d" % id):await dispose_game();return
 for point: Vector2 in path:
  var n:=0
  while Vector2(game.bridge.snapshot().player).distance_to(point)>0.05 and n<400:
   game.bridge.move_towards(point,0.025);game.bridge.tick(0.025);n+=1
  if not check(n<400,"normal waypoint reached %d" % id):await dispose_game();return
 game.bridge.move(Vector2.ZERO,0.025);game._refresh()
 if not close_distance(id):await dispose_game();return
 await tap(KEY_E)
 if not check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"normal E opens intended NPC %d" % id):await dispose_game();return
 var before:=int(game.ui._dialog.get("relation",-1))
 await tap(KEY_G)
 check(game.ui._modal=="dialog" and int(game.ui._dialog.get("relation",-1))>before,"normal G gift raises actual relation %d" % id)
 await dispose_game()
func place(key: String) -> Vector2:
 for p: Dictionary in game.bridge.snapshot().places:
  if p.key==key:return p.pos
 check(false,"place exists "+key);return Vector2.ZERO
func walk(goal: Vector2) -> bool:
 var route: Array=game.bridge.path_to(goal)
 if not check(not route.is_empty(),"normal route exists"):return false
 for point: Vector2 in route:
  var n:=0
  while Vector2(game.bridge.snapshot().player).distance_to(point)>0.05 and n<400:
   game.bridge.move_towards(point,0.025);game.bridge.tick(0.025);n+=1
  if not check(n<400,"normal waypoint reached"):return false
 game.bridge.move(Vector2.ZERO,0.025);game._refresh();return true
# The first destination is where the villager was seen. Re-acquire the
# same person if they walked away during the trip or if an older layout
# restored the player on a different street. Never teleport or change time.
func close_distance(id: int) -> bool:
 for attempt: int in range(5):
  var snap: Dictionary=game.bridge.snapshot()
  var person: Dictionary={}
  for row: Dictionary in snap.npcs:
   if int(row.id)==id:person=row
  if not check(not person.is_empty(),"visible NPC while closing distance %d"%id):return false
  if snap.prompt.get("verb")=="交谈" and snap.prompt.get("index")==person.get("index"):return true
  print("FOLLOW ",id," ",snap.clock," ",snap.player," -> ",person.pos," ",snap.prompt.get("title"))
  if not walk(person.pos):return false
 return check(false,"approach a moving villager within five tries %d"%id)

func memory12(id: int) -> bool:
 for person: Dictionary in game.bridge.journal_data().get("people",[]):
  if int(person.get("id",-1))==id:
   for memory: Dictionary in person.get("memories",[]):
    if int(memory.get("hearts",0))==12:return true
 return false
func memory_by_heart(id: int) -> Dictionary:
 var result: Dictionary={}
 for person: Dictionary in game.bridge.journal_data().get("people",[]):
  if int(person.get("id",-1))==id:
   for memory: Dictionary in person.get("memories",[]):
    result[int(memory.get("hearts",0))]=memory
 return result
func check_delivered_first_line(id: int, threshold: int) -> void:
 var memory: Dictionary=memory_by_heart(id).get(threshold,{})
 var expected_key:="heart:%d:%d:1" % [id,threshold]
 var lines: Array=game.ui._dialog.get("lines",[])
 check(memory.get("content_key")==expected_key and memory.get("revision")==1,"journal identifies expected dedicated event and revision")
 check(game.ui._dialog.get("heart_content_key")==expected_key and game.ui._dialog.get("heart_content_revision")==1,"actual dialog identifies expected event and revision")
 check(not lines.is_empty() and lines[0]==memory.get("text") and game.ui._dialog_line==0 and game.ui._dialog_text.text==lines[0],"actual first line and UI match delivered dedicated text")
func marriage(id: int, deliver_before: bool = false) -> void:
 var folder:=OS.get_environment("MOC_SOCIAL_PLAYER_FIXTURES") if deliver_before else ProjectSettings.globalize_path("res://../../tests/fixtures/social-legacy-v10")
 var src:=folder.path_join("social-%d-12.txt" % id)
 var slot:=out.path_join("wedding-%d-%s.txt" % [id,"prepared" if deliver_before else "legacy"])
 if not check(FileAccess.file_exists(src),"legal 12-heart fixture exists"):return
 var header:=FileAccess.get_file_as_string(src).get_slice("\n",0)
 if not check(header==("CHAOjian 12" if deliver_before else "CHAOjian 10"),"fixture version matches explicit S12 or legacy v10 scope"):return
 if not deliver_before:
  var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("manifest.json")))
  if not check(manifest is Dictionary and FileAccess.get_sha256(src)==manifest.get("sha256",{}).get(src.get_file(),""),"legacy v10 source bytes match provenance manifest"):return
 var f:=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(src));f.close()
 game=load("res://Main.tscn").instantiate();game.save_path_override=slot;root.add_child(game);game.set_physics_process(false)
 game._progress_choice("continue");await process_frame
 if not close_distance(id):await dispose_game();return
 await tap(KEY_E)
 if not check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"fixture E reaches intended NPC"):await dispose_game();return
 check(not memory12(id),"12-heart memory absent before marriage")
 check(memory_by_heart(id).keys()==[2],"legacy fixture first interaction delivers only 2-heart dedicated event")
 check_delivered_first_line(id,2)
 if deliver_before:
  var prepared_keys: Array=[2]
  for threshold in [4,6,8,10]:
   await tap(KEY_ESCAPE)
   await tap(KEY_E)
   if not check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"prepared fixture actual E opens target"):await dispose_game();return
   prepared_keys.append(threshold)
   var keys:=memory_by_heart(id).keys();keys.sort()
   check(keys==prepared_keys,"pre-marriage actual dialogue delivers exactly one next event")
   check_delivered_first_line(id,threshold)
  check(not memory12(id),"unmarried player has not received 12-heart event")
  await tap(KEY_ESCAPE)
  game._command("save",{})
  check(FileAccess.file_exists(slot) and FileAccess.get_file_as_string(slot).begins_with("CHAOjian 12\nlayout_id 2\n"),"actual delivered history saved as S12")
  game._command("load",{})
  var keys:=memory_by_heart(id).keys();keys.sort()
  check(keys==prepared_keys,"S11 load retains actually delivered history")
  await tap(KEY_E)
  if not check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"prepared target reopens without a new event"):await dispose_game();return
 game.ui._dialog_social_propose.pressed.emit();await process_frame
 if not check(game.ui._dialog.get("relationship_state")=="engaged_this" and game.ui._dialog.get("wedding_days_left")==3,"actual proposal schedules three-day wedding"):await dispose_game();return
 await tap(KEY_ESCAPE)
 if not walk(place("home")):await dispose_game();return
 await tap(KEY_E)
 if not check(game.bridge.snapshot().scene_key=="home","normal E enters home"):await dispose_game();return
 if not walk(place("bed")):await dispose_game();return
 for n in range(3):
  var day_before:int=game.bridge.snapshot().day
  await tap(KEY_E)
  if not check(game.ui._modal=="sleep","M2 actual bed opened"):await dispose_game();return
  await tap(KEY_ENTER)
  check(int(game.bridge.snapshot().day)==day_before+1,"normal overnight advances one day")
 var spouse: Dictionary={}
 for row: Dictionary in game.bridge.snapshot().get("npcs",[]):
  if int(row.get("id",-1))==id:spouse=row
 if not check(not spouse.is_empty(),"spouse visible after wedding"):await dispose_game();return
 if not walk(spouse.pos):await dispose_game();return
 # Legacy v10 heartSeen does not imply any new dedicated text was delivered.
 # Each actual interaction presents one event in threshold order.
 var expected_prior: Array=[2,4,6,8,10] if deliver_before else [2]
 var remaining: Array=[12] if deliver_before else [4,6,8,10,12]
 for threshold in remaining:
  var before_keys:=memory_by_heart(id).keys()
  before_keys.sort()
  check(before_keys==expected_prior,"dedicated delivered set before next event follows exact sequence")
  await tap(KEY_E)
  if not check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"actual spouse conversation after wedding"):break
  check(game.ui._dialog.get("relationship_state")=="married_this","UI receives married-this DTO")
  expected_prior.append(threshold)
  var after_keys:=memory_by_heart(id).keys()
  after_keys.sort()
  check(after_keys==expected_prior,"actual E delivers exactly the next dedicated event")
  check_delivered_first_line(id,threshold)
  if threshold<12:
   check(not memory12(id),"12-heart remains undelivered before its turn")
   await tap(KEY_ESCAPE)
 check(memory12(id),"own 12-heart memory triggered after earlier legacy events")
 await tap(KEY_ESCAPE)
 game._command("save",{})
 game._command("load",{})
 check(memory12(id),"12-heart memory persists after Main save/load")
 await dispose_game()
func run() -> void:
 if not OS.get_environment("MOC_SOCIAL_TARGET_ID").is_empty():
  if int(OS.get_environment("MOC_SOCIAL_TARGET_ID")) not in [6,10,11]:quit(2);return
  await run_normal_end_to_end()
  return
 create_timer(120).timeout.connect(func() -> void: printerr("SOCIAL_GAMEPLAY_FAIL timeout");quit(3))
 out=OS.get_environment("MOC_SOCIAL_GAMEPLAY_DIR")
 if not out.is_absolute_path():quit(2);return
 DirAccess.make_dir_recursive_absolute(out)
 for id in [6,10,11]:await normal_gift(id)
 var normal_checks:=checks
 for id in [6,10,11]:
  for hearts in [3,4,11,12]:await case_run(id,hearts)
 var boundary_checks:=checks-normal_checks
 var before_marriage:=checks
 for id in [6,10,11]:await marriage(id)
 var legacy_checks:=checks-before_marriage
 var before_prepared:=checks
 for id in [6,10,11]:await marriage(id,true)
 print("SOCIAL_GAMEPLAY checks=",checks," normal=",normal_checks," fixtures=",boundary_checks," legacy_weddings=",legacy_checks," prepared_s11_weddings=",checks-before_prepared," failures=",failures)
 quit(1 if failures else 0)

## Separate new-game normal route: public path/tick, real E/G, actual UI commands.
var steps:=0
var days:=0
var target_id:=int(OS.get_environment("MOC_SOCIAL_TARGET_ID"))
var skip_date:=OS.get_environment("MOC_SOCIAL_SKIP_DATE")=="1"
var dated:=false
var engaged:=false
func inventory_count(name: String) -> int:
 var n:=0
 for item: Dictionary in game.bridge.snapshot().get("inventory",[]):
  if str(item.get("name",""))==name:n+=int(item.get("count",0))
 return n
func enter_home() -> bool:
 if game.bridge.snapshot().scene_key=="home":return true
 if not walk(place("home")):return false
 await tap(KEY_E)
 return check(game.bridge.snapshot().scene_key=="home","normal enter home")
func leave_home() -> bool:
 if game.bridge.snapshot().scene_key=="overworld":return true
 if not walk(Vector2(80,88)):return false
 await tap(KEY_E)
 return check(game.bridge.snapshot().scene_key=="overworld","normal leave home")
func cook_tea() -> bool:
 if not await enter_home() or not walk(place("stove")):return false
 await tap(KEY_E)
 if not check(game.ui._modal=="cook","actual E opens stove"):return false
 var index:=-1
 for recipe: Dictionary in game.bridge.recipe_list():
  if recipe.get("name")=="粗茶":index=int(recipe.index)
 if not check(index>=0,"tea recipe actually available"):return false
 while inventory_count("粗茶")<3:
  var count:=inventory_count("粗茶")
  game._command("cook",{"index":index})
  if not check(inventory_count("粗茶")==count+1,"actual stove crafts tea"):return false
 await tap(KEY_ESCAPE)
 return true
func npc_dialog(id: int) -> bool:
 if not await leave_home():return false
 var person: Dictionary={}
 for row: Dictionary in game.bridge.snapshot().npcs:
  if int(row.id)==id:person=row
 if not check(not person.is_empty(),"normal NPC visible"):return false
 if not walk(Vector2(person.pos)+Vector2(0,5)):return false
 if not close_distance(id):return false
 await tap(KEY_E)
 return check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id,"normal E opens intended NPC")
func sleep_one() -> bool:
 if not await enter_home() or not walk(place("bed")):return false
 await tap(KEY_E)
 if not check(game.ui._modal=="sleep","actual bed sleep menu"):return false
 var old_day:int=game.bridge.snapshot().day
 await tap(KEY_ENTER)
 if not check(int(game.bridge.snapshot().day)==old_day+1,"actual night advances one day"):return false
 days+=1
 return true
func festival() -> bool:
 if not await leave_home():return false
 if not walk(place("festival")):return false
 while float(game.bridge.snapshot().minute)<960:
  game.bridge.tick(0.05)
 game._refresh()
 var before_flower:=inventory_count("潮花")
 var before_thread:=inventory_count("红线")
 await tap(KEY_E)
 var s: Dictionary=game.bridge.snapshot()
 print("NORMAL_FESTIVAL season=",s.season," day=",s.season_day," flower=",inventory_count("潮花")," red=",inventory_count("红线"))
 return check(inventory_count("潮花")>before_flower or inventory_count("红线")>before_thread,"actual E receives festival item")
func run_normal_end_to_end() -> void:
 create_timer(180).timeout.connect(func() -> void:printerr("SOCIAL_GAMEPLAY_FAIL normal route timeout");quit(3))
 out=OS.get_environment("MOC_SOCIAL_GAMEPLAY_DIR")
 if not out.is_absolute_path():quit(2);return
 DirAccess.make_dir_recursive_absolute(out)
 game=load("res://Main.tscn").instantiate();game.save_path_override=out.path_join("new-life.txt")
 root.add_child(game);game.set_physics_process(false)
 if not check(game._session_started,"new life created in unique slot"):finish_normal();return
 for iteration in range(190):
  var s: Dictionary=game.bridge.snapshot()
  print("NORMAL_DAY day=",s.day," season=",s.season," season_day=",s.season_day," inventory_tea=",inventory_count("粗茶"))
  if int(s.day)%7==0 and not engaged:
   if not await cook_tea() or not await npc_dialog(target_id):finish_normal();return
   for _j in range(2):
    var before:int=int(game.ui._dialog.get("relation",-1))
    if before>=120:break
    await tap(KEY_G)
    if not check(int(game.ui._dialog.get("relation",-1))>before,"real preferred gift raises relation"):finish_normal();return
   print("NORMAL_RELATION ",game.ui._dialog.get("relation"))
   if not skip_date and not dated and int(game.ui._dialog.get("hearts",0))>=4 and inventory_count("潮花")>0:
    var flower_before:=inventory_count("潮花")
    game.ui._dialog_social_date.pressed.emit();await process_frame
    check(inventory_count("潮花")==flower_before-1,"actual date consumes exactly one earned flower")
    dated=game.ui._dialog.get("relationship_state")=="dating_this"
    if not check(dated,"real date succeeds from earned flower and hearts"):finish_normal();return
   await tap(KEY_ESCAPE)
  s=game.bridge.snapshot()
  if (int(s.season)==0 and int(s.season_day)==13) or (int(s.season)==2 and int(s.season_day)==15):
   if not await festival():finish_normal();return
  if not skip_date and not dated and inventory_count("潮花")>0:
   if not await npc_dialog(target_id):finish_normal();return
   if int(game.ui._dialog.get("hearts",0))>=4:
    var flower_before:=inventory_count("潮花")
    game.ui._dialog_social_date.pressed.emit();await process_frame
    check(inventory_count("潮花")==flower_before-1,"actual date consumes exactly one earned flower")
    dated=game.ui._dialog.get("relationship_state")=="dating_this"
    if not check(dated,"date succeeds with actual festival flower"):finish_normal();return
   await tap(KEY_ESCAPE)
  if (dated or skip_date) and inventory_count("红线")>0:
   if not await npc_dialog(target_id):finish_normal();return
   if int(game.ui._dialog.get("hearts",0))>=12:
    var thread_before:=inventory_count("红线")
    game.ui._dialog_social_propose.pressed.emit();await process_frame
    check(inventory_count("红线")==thread_before-1,"actual proposal consumes exactly one earned red thread")
    engaged=game.ui._dialog.get("relationship_state")=="engaged_this"
    if not check(engaged and int(game.ui._dialog.get("wedding_days_left",-1))==3,"proposal consumes actual lantern red thread"):finish_normal();return
    await tap(KEY_ESCAPE)
    for n in range(3):
     if not await sleep_one():finish_normal();return
    var person: Dictionary={}
    for row: Dictionary in game.bridge.snapshot().npcs:
     if int(row.get("id",-1))==target_id:person=row
    if not check(not person.is_empty(),"married spouse visible at home"):finish_normal();return
    if not walk(person.pos):finish_normal();return
    await tap(KEY_E)
    check(game.ui._dialog.get("relationship_state")=="married_this","marriage after three actual sleeps")
    check(memory12(target_id),"own 12-heart memory occurs after wedding")
    var first12:=""
    for person_row: Dictionary in game.bridge.journal_data().get("people",[]):
     if int(person_row.get("id",-1))==target_id:
      for memory: Dictionary in person_row.get("memories",[]):
       if int(memory.get("hearts",0))==12:first12=str(memory.get("text",""))
    var first_lines: Array=game.ui._dialog.get("lines",[])
    check(not first12.is_empty() and not first_lines.is_empty() and first_lines[0]==first12,"first married conversation leads with actual twelve-heart text")
    check(game.ui._dialog_line==0 and game.ui._dialog_text.text==first12,"actual UI displays first twelve-heart text")
    await tap(KEY_ESCAPE)
    game._command("save",{});game._command("load",{})
    check(memory12(target_id),"actual Main save/load retains memory")
    var before_money:int=game.bridge.snapshot().money
    var before_inventory:=JSON.stringify(game.bridge.snapshot().inventory)
    await tap(KEY_E)
    check(game.ui._modal=="dialog" and int(game.ui._dialog.get("npc_id",-1))==target_id,"actual spouse dialogue reopens after loading")
    var repeats:=0
    var recorded_text:=""
    for person_row: Dictionary in game.bridge.journal_data().get("people",[]):
     if int(person_row.get("id",-1))==target_id:
      for memory: Dictionary in person_row.get("memories",[]):
       if int(memory.get("hearts",0))==12:
        repeats+=1;recorded_text=str(memory.get("text",""))
    check(repeats==1 and not recorded_text.is_empty(),"own twelve-heart memory retained exactly once")
    check(not game.ui._dialog.get("lines",[]).has(recorded_text),"subsequent talk does not retrigger twelve-heart event")
    check(game.bridge.snapshot().money==before_money and JSON.stringify(game.bridge.snapshot().inventory)==before_inventory,"reopening conversation grants no extra money or item")
    print("NORMAL_SOCIAL_END_TO_END_COMPLETED id=" ,target_id," days=",days)
    finish_normal();return
   await tap(KEY_ESCAPE)
  if not await sleep_one():finish_normal();return
 check(false,"normal route did not finish in bounded 190 days")
 finish_normal()
func finish_normal() -> void:
 var v: Dictionary={"checks":checks,"failures":failures,"days":days,"dated":dated,"engaged":engaged,"snapshot":game.bridge.snapshot(),"target_id":target_id,"skip_date":skip_date,"scope":"separate new-life normal public commands; no fixture, time/relationship/inventory injection"}
 var f:=FileAccess.open(out.path_join("result.json"),FileAccess.WRITE);f.store_string(JSON.stringify(v,"  "));f.close()
 print("SOCIAL_NORMAL checks=",checks," failures=",failures," days=",days)
 call_deferred("_finish_normal_after_run")
func _finish_normal_after_run() -> void:
 await process_frame
 var status:=1 if failures or not engaged else 0
 if is_instance_valid(game): await game._quit_cleanly()
 quit(status)
