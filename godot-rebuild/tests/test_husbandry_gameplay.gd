extends SceneTree
## Actual Main + production key events. Normal new-game route, no state setters.
## Separate Core/Bridge suites own legal full-bag and dirty old-save fixtures.
var game: Node2D
var checks := 0
var failures := 0
var steps := 0
var directory := ""
var actions: Array = []
var complete := false
var normal_checks := 0
var fixture_status := "not_run"
func _initialize() -> void:
 call_deferred("run")
func check(ok: bool, label: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  printerr("HUSBANDRY_GAMEPLAY_FAIL: ",label)
 return ok
func state() -> Dictionary:
 return game.bridge.snapshot()
func persistent_snapshot(snapshot: Dictionary) -> String:
 var d: Dictionary={}
 for key in ["day","minute","money","stamina","hp","inventory","shipping_count","husbandry","player","scene_key"]: d[key]=snapshot.get(key)
 # Epoch identifies a session's animal references and changes on successful load.
 var herd: Dictionary = d["husbandry"].duplicate(true)
 herd.erase("epoch")
 for animal in herd.get("animals", []): animal.erase("epoch")
 d["husbandry"] = herd
 return JSON.stringify(d)
func persistent() -> String:
 return persistent_snapshot(state())
func tap(key: int) -> void:
 var event:=InputEventKey.new()
 event.keycode=key;event.physical_keycode=key;event.pressed=true
 Input.parse_input_event(event);await process_frame
 event=event.duplicate();event.pressed=false
 Input.parse_input_event(event);await process_frame
func place(key: String) -> Vector2:
 for point: Dictionary in state().places:
  if point.key==key:return point.pos
 check(false,"missing normal place "+key);return Vector2.ZERO
func walk(goal: Vector2) -> bool:
 var route: Array=game.bridge.path_to(goal)
 if not check(not route.is_empty(),"normal route exists"):return false
 for point: Vector2 in route:
  var tries:=0
  while Vector2(state().player).distance_to(point)>0.05 and tries<400:
   game.bridge.move_towards(point,0.025);game.bridge.tick(0.025);tries+=1;steps+=1
  if not check(tries<400,"normal waypoint reached"):return false
 game.bridge.move(Vector2.ZERO,0.025);game._refresh()
 return true
func enter(area: String) -> bool:
 if not walk(place(area)):return false
 await tap(KEY_E)
 return check(state().scene_key==area,"real E enters "+area)
func leave() -> bool:
 if not walk(Vector2(80,88)):return false
 await tap(KEY_E)
 return check(state().scene_key=="overworld","real E leaves interior")
func animal(kind: int, index: int=-1) -> Dictionary:
 for a: Dictionary in state().husbandry.animals:
  if (index>=0 and a.index==index) or (index<0 and a.kind==kind):return a
 check(false,"actual animal exists");return {}
func count_item(id: int) -> int:
 var n:=0
 for item: Dictionary in state().inventory:
  if item.id==id:n+=int(item.count)
 return n
func hud(a: Dictionary) -> void:
 check(state().husbandry.focused_index==a.index,"Core query selects same animal")
 check(game.ui._husbandry_panel.visible,"actual Main refresh displays husbandry HUD")
 check(game.ui._husbandry_lines[0].text==a.name,"HUD shows focused Core identity")
 if a.incubating:
  check(game.ui._husbandry_lines[1].text=="孵化剩余 %d 天" % a.incubate_days,"HUD shows actual incubation countdown")
  check(game.ui._husbandry_lines[2].text.is_empty() and game.ui._husbandry_lines[3].text.is_empty(),"egg HUD has no adult mood/product claim")
 else:
  check(("今日已喂食" if a.fed else "今日未喂食") in game.ui._husbandry_lines[1].text,"HUD feeding follows Core")
func collect(kind: int) -> Dictionary:
 var a:=animal(kind)
 if a.is_empty() or not walk(a.pos):return {}
 hud(a)
 var before:=count_item(a.product_id)
 await tap(KEY_E)
 a=animal(kind)
 check(count_item(a.product_id)==before+1 and not a.produce_ready and a.fed and a.petted,"real E collects one product and updates care")
 hud(a)
 var stable:=persistent()
 await tap(KEY_E)
 check(stable==persistent(),"repeated E cannot grant duplicate product/care")
 return a
func select_product(id: int) -> bool:
 for i in range(state().inventory.size()):
  var item: Dictionary=state().inventory[i]
  if item.id==id and item.count>0:
   game._command("swap",{"slot":i})
   return check(state().inventory[0].id==id,"production inventory command selects actual stack")
 return check(false,"actual product stack available")
func roundtrip(label: String) -> void:
 var before:=persistent()
 game._command("save",{})
 check(FileAccess.file_exists(game.save_path_override),label+" production save creates isolated record")
 var reader: Object=ClassDB.instantiate("TideGameBridge")
 reader.set_save_path(game.save_path_override)
 check(reader.load_game().get("ok",false),label+" new independent Bridge accepts this saved record")
 check(before==persistent_snapshot(reader.snapshot()),label+" independent read equals all current key state")
 reader=null
 if game.ui.is_modal_open():await tap(KEY_ESCAPE)
 if not await walk(Vector2(24,32)):return
 check(before!=persistent(),label+" normal movement creates an observable difference before load")
 game._command("load",{})
 check(before==persistent(),label+" Main save/load preserves gameplay")
func overnight(return_area: String) -> bool:
 if not await leave() or not await enter("home") or not walk(place("bed")):return false
 await tap(KEY_E)
 if not check(game.ui._modal=="sleep" and game._sleep_previews.size()==2,"M2 real bed opens two cached previews"):return false
 var before:=persistent()
 await tap(KEY_Q)
 check(game.ui.progress_guard_kind()=="quit","P1 Q opens quit guard over sleep")
 game._progress_choice("cancel")
 check(game.ui._modal=="sleep" and before==persistent(),"P1 cancel restores M2 sleep without mutation")
 var oracle: Object=ClassDB.instantiate("TideGameBridge")
 await roundtrip("before overnight")
 # Loading closes the modal, then real E opens it again.
 oracle.set_save_path(game.save_path_override)
 check(oracle.load_game().ok and oracle.sleep(0).ok,"independent Core oracle resolves saved normal bedtime")
 var expected: Dictionary=oracle.snapshot();oracle=null
 await tap(KEY_E);await tap(KEY_ENTER)
 check(state().day==expected.day and state().money==expected.money and state().shipping_count==expected.shipping_count,"real Enter matches Core day and settlement")
 if not await leave() or not await enter(return_area):return false
 return true
func run() -> void:
 create_timer(120).timeout.connect(func() -> void:printerr("HUSBANDRY_GAMEPLAY_FAIL: bounded timeout");quit(3))
 directory=OS.get_environment("MOC_HUSBANDRY_GAMEPLAY_DIR")
 if not directory.is_absolute_path():printerr("Set absolute MOC_HUSBANDRY_GAMEPLAY_DIR");quit(2);return
 directory=directory.path_join("run-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
 DirAccess.make_dir_recursive_absolute(directory)
 var scene: PackedScene=load("res://Main.tscn")
 game=scene.instantiate();game.save_path_override=directory.path_join("slot.txt")
 game.audio_settings_path_override=directory.path_join("audio-settings.cfg")
 root.add_child(game);game.set_physics_process(false)
 check(game._session_started,"new isolated Main starts normal session")
 if not await enter("coop"):finish();return
 var white:=await collect(0)
 if white.is_empty() or not select_product(white.product_id):finish();return
 var at:=Vector2.ZERO
 for facility: Dictionary in state().husbandry.facilities:
  if facility.key=="incubator":at=facility.pos
 if not walk(at):finish();return
 var herd_size: int=state().husbandry.animals.size()
 await tap(KEY_E)
 check(state().husbandry.animals.size()==herd_size+1,"actual held egg and E incubator creates entity")
 var egg: Dictionary=state().husbandry.animals.back()
 var egg_index: int=egg.index
 check(egg.incubating and egg.incubate_days==2,"actual two-day incubation begins")
 if not walk(egg.pos):finish();return
 hud(egg)
 var before:=persistent()
 await tap(KEY_E)
 check(before==persistent(),"E inspection does not feed/pet/collect or advance world")
 check("孵化" in game.ui._notice_text.text,"actual incubation information reaches Main notice")
 await roundtrip("incubation start")
 var brown:=await collect(4)
 if brown.is_empty() or not await leave() or not await enter("barn"):finish();return
 var cow:=await collect(2)
 if cow.is_empty() or not await leave() or not walk(place("shipping")):finish();return
 var money: int=state().money
 for id: int in [brown.product_id,cow.product_id]:
  if not select_product(id):finish();return
  await tap(KEY_E)
 check(state().shipping_count==2 and state().money==money,"real egg/milk shipping remains pending")
 if not await enter("coop") or not await overnight("coop"):finish();return
 egg=animal(-1,egg_index)
 check(egg.incubating and egg.incubate_days==1,"one actual overnight leaves one day")
 if not walk(egg.pos):finish();return
 hud(egg);await roundtrip("mid incubation")
 if not await leave() or not await enter("barn"):finish();return
 check(animal(2).produce_ready,"cared cow produces on actual next day")
 await collect(2)
 await roundtrip("next-day barn")
 if not await leave() or not await enter("coop"):finish();return
 if not await overnight("coop"):finish();return
 egg=animal(-1,egg_index)
 check(not egg.incubating and not egg.produce_ready and not egg.fed and not egg.petted,"actual hatch is a clean newborn without free product")
 if not walk(egg.pos):finish();return
 hud(animal(-1,egg_index))
 await tap(KEY_E)
 hud(animal(-1,egg_index))
 check(animal(-1,egg_index).fed and animal(-1,egg_index).petted,"hatch-day actual E care works")
 if not await overnight("coop"):finish();return
 egg=animal(-1,egg_index)
 check(egg.produce_ready,"legitimate post-hatch care produces next day")
 if not walk(egg.pos):finish();return
 hud(animal(-1,egg_index))
 check(animal(-1,egg_index).can_collect and "产物已准备" in game.ui._husbandry_lines[3].text and egg.product_name in game.ui._husbandry_lines[3].text,"real ready product and name reach HUD")
 var n:=count_item(egg.product_id)
 await tap(KEY_E)
 hud(animal(-1,egg_index))
 check(not animal(-1,egg_index).can_collect and "暂无可收产物" in game.ui._husbandry_lines[3].text,"actual collection clears product HUD")
 check(count_item(egg.product_id)==n+1 and not animal(-1,egg_index).produce_ready,"actual newborn product collected once")
 await roundtrip("final coop")
 if not await leave() or not await enter("barn"):finish();return
 var cow_day3: Dictionary = animal(2)
 check(cow_day3.produce_ready and int(cow_day3.mood) >= 50 and not cow_day3.fed and not cow_day3.petted,"v7.1.0 retains ready milk on high-mood animal without falsely marking today fed/petted")
 await roundtrip("final barn")
 complete=true
 normal_checks=checks
 await fixture_cases()
 finish()
func fixture_cases() -> void:
 var source:=OS.get_environment("MOC_HUSBANDRY_GAMEPLAY_FIXTURES")
 if source.is_empty():return
 if not check(source.is_absolute_path(),"explicit fixture source is absolute"):return
 fixture_status="executed"
 for name: String in ["full-bag","one-space","wrong-input","capacity","feeder"]:
  var original:=source.path_join(name+".txt")
  var target:=directory.path_join("explicit-"+name+".txt")
  if not check(FileAccess.file_exists(original),"explicit legal Core fixture exists "+name):continue
  var f:=FileAccess.open(target,FileAccess.WRITE)
  f.store_buffer(FileAccess.get_file_as_bytes(original));f.close()
  game.bridge.set_save_path(target)
  game._command("load",{})
  check(game.ui._modal.is_empty() and state().scene_key=="coop","Main loads explicit legal coop fixture "+name)
  var before:=persistent()
  if name in ["full-bag","one-space"]:
   var a:=animal(0)
   var count_before:=count_item(a.product_id)
   hud(a)
   await tap(KEY_E)
   if name=="full-bag":
    check(before==persistent() and animal(0).produce_ready,"Main E full bag retains all gameplay and ready product")
    check(not game.ui._notice_text.text.is_empty(),"Main shows Core full-bag refusal")
   else:
    check(count_item(a.product_id)==count_before+1 and not animal(0).produce_ready,"one-space fixture positive control collects through Main E")
   hud(animal(0))
  else:
   await tap(KEY_E)
   if name=="feeder":
    check(state().husbandry.auto_feed,"actual Main E installs auto feeder from legal fixture")
   else:
    check(before==persistent(),"actual Main E rejects "+name+" without consuming inventory or capacity")
   check(not game.ui._notice_text.text.is_empty(),"Main shows actual facility result "+name)
func finish() -> void:
 var result: Dictionary={"checks":checks,"failures":failures,"steps":steps,"normal_complete":complete,"normal_checks":normal_checks,"fixture_checks":checks-normal_checks,"fixture_status":fixture_status,"scope":"Main E/Enter inputs; normal public Bridge routes separate from explicitly loaded legal Core fixture section; no full pasture/window/PCK claim"}
 var f:=FileAccess.open(directory.path_join("result.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("HUSBANDRY_GAMEPLAY checks=",checks," failures=",failures," steps=",steps," normal_complete=",complete)
 game._shutdown_audio()
 var audio_deadline:=Time.get_ticks_usec()+500000
 while Time.get_ticks_usec()<audio_deadline: await process_frame
 game.free();quit(1 if failures or not complete else 0)
