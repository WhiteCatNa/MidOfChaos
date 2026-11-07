extends SceneTree
const RenderFrame = preload("render_frame.gd")
## Full normal-input mining and third-story loop: no inventory, position,
## health, floor, time or save injection. Unit tests cover seeded AI edges.
var game: Node2D
var checks := 0
var failures := 0
var steps := 0
var directory := ""

func _initialize() -> void:
 call_deferred("run")

func check(value: bool, message: String) -> bool:
 checks += 1
 if not value:
  failures += 1
  printerr("MINING_FAIL: ",message)
 return value

func state() -> Dictionary:
 return game.bridge.snapshot()

func place(key: String) -> Vector2:
 for point: Dictionary in state().get("places",[]):
  if point.get("key") == key: return point.get("pos",Vector2.ZERO)
 check(false,"Missing shared place "+key)
 return Vector2.ZERO

func fingerprint() -> String:
 var snapshot := state()
 var values: Array = []
 for key: String in ["clock","day","money","inventory","hotbar","player","npcs","scene_key"]:
  values.append(snapshot.get(key))
 return JSON.stringify(values)

func walk(goal: Vector2) -> bool:
 var path: Array = game.bridge.path_to(goal)
 if not check(not path.is_empty(),"Reachable route to "+str(goal)): return false
 for target: Vector2 in path:
  var attempts := 0
  while (state().get("player") as Vector2).distance_to(target) > 0.01 and attempts < 300:
   game.bridge.move_towards(target,0.025)
   game.bridge.tick(0.025)
   attempts += 1
   steps += 1
  if not check(attempts < 300,"Walking does not stall at "+str(target)): return false
 game.bridge.move(Vector2.ZERO,0.025)
 game._refresh()
 return check((state().get("player") as Vector2).distance_to(goal)<0.05,"Actually arrive at goal")

func npc(id: int) -> Dictionary:
 for person: Dictionary in state().get("npcs",[]):
  if int(person.get("id",-1)) == id: return person
 check(false,"NPC visible and interactable "+str(id))
 return {}

func talk(id: int) -> Dictionary:
 var person := npc(id)
 if person.is_empty() or not walk(person.get("pos")): return {}
 var result: Dictionary = game.bridge.interact()
 check(result.get("kind","") == "dialog" and int(result.get("npc",-1)) == int(person.get("index",-2)),"Correct nearby dialogue target")
 return result

func tap(code: int) -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.physical_keycode = code
 event.pressed = true
 Input.parse_input_event(event)
 await process_frame
 event = event.duplicate()
 event.pressed = false
 Input.parse_input_event(event)
 await process_frame

func capture(name: String) -> void:
 if DisplayServer.get_name() == "headless": return
 game._refresh()
 game.camera.force_update_scroll()
 await process_frame
 await process_frame
 check(await RenderFrame.draw(self),"Actual seasonal frame rendered "+name)
 check(root.get_texture().get_image().save_png(directory.path_join(name+".png")) == OK,"Save real viewport "+name)

func home_bed() -> bool:
 if state().get("scene_key") != "home":
  if not walk(place("home")): return false
  game.bridge.interact()
  if not check(state().get("scene_key") == "home","Enter home through actual door"): return false
 return walk(place("bed"))

func enter_mine() -> bool:
 if not walk(place("mine")): return false
 game.bridge.interact()
 game._refresh()
 return check(state().get("scene_key") == "mine","Enter real mine door")

func leave_mine() -> bool:
 if not walk(Vector2(80,88)): return false
 game.bridge.interact()
 game._refresh()
 return check(state().get("scene_key") == "overworld","Exit mine to surface")

func settle_cooldown() -> void:
 for _frame in range(30): game.bridge.tick(0.025)
 game._refresh()

func fight_first_mob() -> void:
 var mobs: Array = state().get("mine",{}).get("mobs",[])
 if not check(not mobs.is_empty(),"Real generated enemy exists"): return
 var first: Dictionary = mobs[0]
 var initial: Vector2 = first.get("pos")
 for _frame in range(10): game.bridge.tick(0.025)
 check((state().get("mine",{}).get("mobs",[])[0].get("pos") as Vector2).distance_to(initial)>0.01,"Enemy actually patrols or approaches in Core")
 # Approach through ordinary movement, observe a committed windup, then dodge.
 var waiting := 0
 while waiting<400 and float(state().get("mine",{}).get("mobs",[])[0].get("windup",0))<=0:
  var mob: Dictionary = state().get("mine",{}).get("mobs",[])[0]
  if (state().get("player") as Vector2).distance_to(mob.get("pos"))>8:
   game.bridge.move_towards(mob.get("pos"),0.025)
  game.bridge.tick(0.025)
  waiting += 1
 check(waiting<400,"Enemy proactively winds up before any player attack")
 game._refresh()
 await capture("mine-enemy-windup")
 var hp_before := float(state().get("hp",0))
 walk(Vector2(80,88))
 check(float(state().get("hp",0))==hp_before,"Walking away from a marked attack actually dodges it")
 waiting = 0
 while waiting<400 and float(state().get("hp",0))==hp_before:
  var mob: Dictionary = state().get("mine",{}).get("mobs",[])[0]
  if (state().get("player") as Vector2).distance_to(mob.get("pos"))>8:
   game.bridge.move_towards(mob.get("pos"),0.025)
  game.bridge.tick(0.025)
  waiting += 1
 check(waiting<400 and float(state().get("hp",0))<hp_before,"Ignoring a later windup causes real proactive damage")
 game._refresh()
 await capture("mine-enemy-attack")
 var attempts := 0
 while attempts<300:
  var current: Dictionary = state().get("mine",{}).get("mobs",[])[0]
  if bool(current.get("dead",false)): break
  game.bridge.move_towards(current.get("pos"),0.025)
  game.bridge.tick(0.025)
  steps += 1
  attempts += 1
  if str(state().get("prompt",{}).get("verb","")) == "打":
   game._apply_result(game.bridge.interact())
 game._refresh()
 check(attempts<300,"Normal movement and attacks defeat a moving enemy")
 check(int(state().get("mine_story_seen",0)) & 2 != 0,"Victory unlocks authored battle story")
 await capture("mine-first-victory")

func verify_attack_cooldown() -> void:
 var attempts := 0
 while attempts<300 and str(state().get("prompt",{}).get("verb",""))!="打":
  var mob: Dictionary = state().get("mine",{}).get("mobs",[])[0]
  game.bridge.move_towards(mob.get("pos"),0.025)
  game.bridge.tick(0.025)
  attempts += 1
 if not check(attempts<300,"Reach a durable enemy for cooldown regression"): return
 var index := int(state().get("prompt",{}).get("index",0))
 var before := float(state().get("mine",{}).get("mobs",[])[index].get("hp",0))
 check(game.bridge.interact().get("ok",false),"First attack accepted")
 var after := float(state().get("mine",{}).get("mobs",[])[index].get("hp",0))
 check(after>0 and after<before,"First hit damages a surviving enemy")
 check(not game.bridge.interact().get("ok",true),"Immediate repeated attack rejected")
 check(float(state().get("mine",{}).get("mobs",[])[index].get("hp",0))==after,"Rejected attack cannot deal duplicate damage")
 check(game.bridge.save_game().get("ok",false) and game.bridge.load_game().get("ok",false),"Reload during active attack cooldown")
 check(not game.bridge.interact().get("ok",true),"Loading cannot bypass attack cooldown")
 settle_cooldown()
 check(game.bridge.interact().get("ok",false),"Attack accepted once actual cooldown elapsed")
 check(float(state().get("mine",{}).get("mobs",[])[index].get("hp",0))<after,"Next permitted attack deals real damage")

func run() -> void:
 directory = OS.get_environment("MOC_CAPTURE_DIR")
 if directory.is_empty(): directory = OS.get_cache_dir().path_join("moc-mining-%d" % OS.get_process_id())
 DirAccess.make_dir_recursive_absolute(directory)
 var packed: PackedScene = load("res://Main.tscn")
 game = packed.instantiate()
 packed = null
 game.save_path_override = OS.get_cache_dir().path_join("moc-mining-save-%d-%d.txt" % [OS.get_process_id(),Time.get_ticks_usec()])
 root.add_child(game)
 game.set_physics_process(false)
 game.bridge.set_save_path(game.save_path_override)
 game._refresh()
 # A presentation-only shuffled page fixture guards story identity. It does
 # not grant progress or modify the authoritative World.
 game._queue_mine_story_pages([
  {"kind":"mine_story","story_id":1,"unlocked":true,"title":"second","body":"b"},
  {"kind":"ordinary","story_id":0,"unlocked":true,"title":"ordinary","body":"wrong"},
  {"kind":"mine_story","story_id":0,"unlocked":true,"title":"first","body":"a"}
 ],3)
 check(game.ui._battle_queue.size()==2,"Ordinary pages cannot become battle story cards")
 check(game.ui._battle_queue[0].get("title")=="first" and game.ui._battle_queue[1].get("title")=="second","Story ids survive shuffled journal order and appended pages")
 game.ui.clear_battle_stories()
 check(not game.bridge.take_elevator(5).get("ok",true),"Reject remote elevator")
 check(not game.bridge.equip_slot(-1).get("ok",true) and not game.bridge.equip_slot(9223372036854775807).get("ok",true),"Equip slot validates full int64 range")
 # Two existing story chapters via board, mayor and actually gathered starfish.
 if walk(place("board")):
  check(game.bridge.quest_action(3).get("ok",false),"Accept first story")
  talk(8)
  check(int(game.bridge.journal_data().get("story_stage"))==1,"Mayor advances story")
 if home_bed():
  check(game.bridge.sleep(1).get("ok",false),"Rest to low tide")
  if walk(Vector2(80,88)): game.bridge.interact()
 if walk(place("board")):
  check(game.bridge.quest_action(3).get("ok",false),"Accept starfish chapter")
  var specimen: Dictionary = {}
  for rock: Dictionary in state().get("rocks",[]):
   if int(rock.get("icon",-1))==16 and not bool(rock.get("looted",false)):
    specimen=rock
    break
  check(not specimen.is_empty(),"Actual starfish rock")
  if not specimen.is_empty() and walk(specimen.get("pos")):
   game.bridge.interact()
   game.bridge.interact()
   if walk(place("board")):
    check(game.bridge.quest_action(3).get("ok",false),"Submit gathered starfish")
    check(int(game.bridge.journal_data().get("story_stage"))==2,"Third story becomes available")
    check(game.bridge.quest_action(3).get("ok",false),"Accept copper story")
 # Initial pole comes from the existing new-game inventory; equip through UI API.
 var inventory: Array = state().get("inventory",[])
 for slot: int in range(inventory.size()):
  var item: Dictionary = inventory[slot]
  if bool(item.get("equipable",false)):
   check(game.bridge.equip_slot(slot).get("ok",false),"Equip actual starting weapon")
   break
 if enter_mine():
  check(int(state().get("mine",{}).get("floor",0))==1,"First visit starts on floor one")
  check(not game.bridge.take_elevator(5).get("ok",true),"Unreached elevator landing rejected")
  check(game.ui._farm_panel.visible,"Actual mine life panel shown")
  await capture("mine-first-arrival")
  await fight_first_mob()
  var copper := false
  for rock: Dictionary in state().get("mine",{}).get("rocks",[]):
   if str(rock.get("name",""))=="铜矿":
    if walk(rock.get("pos")):
     var result: Dictionary = game.bridge.interact()
     game._apply_result(result)
     copper = str(result.get("message","")).contains("敲下来")
     if copper: break
  check(copper,"Actually mine copper for third chapter")
  check(int(state().get("mine_story_seen",0)) & 128 != 0,"Copper story links battle exploration to Chen")
  var saved_mine: Dictionary = state().get("mine",{}).duplicate(true)
  var saved_story := int(state().get("mine_story_seen",0))
  check(game.bridge.save_game().get("ok",false),"Save actual mine progress")
  settle_cooldown()
  check(game.bridge.load_game().get("ok",false),"Reload mine scene supported")
  check(state().get("mine",{})==saved_mine,"Mob position/death/ore/cooldown survive reload")
  check(int(state().get("mine_story_seen",0))==saved_story,"Battle memories persist")
  if leave_mine() and walk(place("board")):
   var before := int(state().get("money",0))
   check(game.bridge.quest_action(3).get("ok",false),"Turn in actually mined copper")
   check(int(state().get("money",0))==before+50,"Copper quest pays once")
   check(int(game.bridge.journal_data().get("story_stage"))==3,"All three rebuilt chapters form complete playable story")
   check(not game.bridge.quest_action(3).get("ok",true),"Completed story cannot duplicate reward")
 # Walk all 120 real floors; avoid enemies by continuing toward the stairs.
 if enter_mine():
  var recoveries := 0
  var expected := int(state().get("mine",{}).get("floor",1))
  while expected<120 and failures==0:
   if not walk(Vector2(120,36)): break
   var result: Dictionary = game.bridge.interact()
   check(str(result.get("effect",""))=="descend","Real ladder interaction on floor %d" % expected)
   expected += 1
   check(int(state().get("mine",{}).get("floor",0))==expected,"Continuous floor progression")
   game._refresh()
   if expected==40: verify_attack_cooldown()
   if expected in [5,20,40,80,100,120]:
    await capture("mine-depth-%03d" % expected)
   if float(state().get("hp",100))<40 and expected<120:
    recoveries += 1
    check(leave_mine(),"Retreat before knockout")
    if home_bed():
     check(game.bridge.sleep(0).get("ok",false),"Ordinary bed restores life")
     if walk(Vector2(80,88)): game.bridge.interact()
    check(enter_mine(),"Return to recorded mine depth")
    check(int(state().get("mine",{}).get("floor",0))==expected,"Retreat preserves depth")
  check(expected==120,"All 120 town-mine floors reachable without game-state injection")
  check(int(state().get("mine",{}).get("elevator",0))==120,"All elevator landings recorded")
  if walk(Vector2(80,56)):
   var result: Dictionary = game.bridge.interact()
   check(result.get("kind")=="elevator","Real elevator opens its panel")
   game._apply_result(result)
   await capture("mine-elevator")
   game.ui.close_modal()
   var floors: Array = game.bridge.elevator_data().get("floors",[])
   check(floors.size()==26,"Surface, floor one and all 24 five-floor stops exposed")
   var before := fingerprint()
   for bad: int in [-1,2,4,121,9223372036854775807]:
    check(not game.bridge.take_elevator(bad).get("ok",true),"Reject invalid landing %d" % bad)
   check(fingerprint()==before,"Invalid elevator actions do not mutate game")
   check(game.bridge.take_elevator(5).get("ok",false),"Return to visited floor five")
   check(int(state().get("mine",{}).get("floor",0))==5,"Elevator changes actual Core floor")
   game._refresh()
   if walk(Vector2(80,56)):
    check(game.bridge.take_elevator(0).get("ok",false),"Surface button actually exits mine")
    check(state().get("scene_key")=="overworld","Elevator surface is not floor one")
  print("MINING_RETREATS ",recoveries)
 var journal: Dictionary = game.bridge.journal_data()
 game.ui.show_journal(journal,game.world_view.portrait)
 for index: int in range(journal.get("pages",[]).size()):
  if journal.get("pages",[])[index].get("kind")=="mine_story":
   game.ui._select_book_page(index)
   break
 await capture("mine-story-journal")
 game.ui.close_modal()
 check(game.bridge.save_game().get("ok",false),"Save earned exploration state")
 check(game.bridge.load_game().get("ok",false),"Load final mine/story/elevator state")
 game.queue_free()
 await process_frame
 print("MINING_RESULT checks=",checks," steps=",steps," failures=",failures)
 quit(1 if failures else 0)
