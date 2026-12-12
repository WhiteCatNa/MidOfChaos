extends SceneTree
const RenderFrame = preload("render_frame.gd")
## Ordinary Core walking, interaction, gifting, sleep and reload. No gameplay
## setters or injected saves: seasons cross a full year through actual bed use.
var game: Node2D
var checks := 0
var failures := 0
var steps := 0
var directory := ""
var spring_pixels: PackedByteArray
var ground_colors: Array[Color] = []

func _initialize() -> void:
 call_deferred("run")

func check(value: bool, message: String) -> bool:
 checks += 1
 if not value:
  failures += 1
  printerr("SEASON_JOURNAL_FAIL: ",message)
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

func season_capture(season: int, name: String) -> void:
 if state().get("scene_key") == "home":
  if not walk(Vector2(80,88)): return
  game.bridge.interact()
 if not check(state().get("scene_key") == "overworld","Exit home for seasonal scene"): return
 var loops := 0
 while float(state().get("minute",0)) < 600 and loops < 3000:
  game.bridge.tick(0.05)
  loops += 1
 check(loops < 3000,"Reach daytime by ordinary tick")
 game._refresh()
 check(int(state().get("season",-1)) == season,"Core season drives renderer")
 check(game.world_view._season == season,"Season cache refreshed even with the same seed")
 var terrain: Image = game.world_view._terrain.get_image()
 var color: Color = terrain.get_pixel(1100,650)
 if name != "spring-year2":
  for previous: Color in ground_colors: check(previous != color,"Distinct seasonal ground palette")
  ground_colors.append(color)
 else:
  check(terrain.get_data() == spring_pixels,"New year regenerates exactly the original spring ground")
 if name == "spring": spring_pixels = terrain.get_data()
 await capture(name)
 print("SEASON_CAPTURE ",name," ",state().get("clock")," year=",state().get("year"))
 check(home_bed(),"Return normally to bed after season view")

func run() -> void:
 directory = OS.get_environment("MOC_CAPTURE_DIR")
 if directory.is_empty(): directory = OS.get_cache_dir().path_join("moc-seasons-journal-%d" % OS.get_process_id())
 DirAccess.make_dir_recursive_absolute(directory)
 var packed: PackedScene = load("res://Main.tscn")
 game = packed.instantiate()
 packed = null
 game.save_path_override = OS.get_cache_dir().path_join("moc-journal-save-%d-%d.txt" % [OS.get_process_id(),Time.get_ticks_usec()])
 game.audio_settings_path_override = directory.path_join("audio-settings.cfg")
 root.add_child(game)
 game.set_physics_process(false)
 game.bridge.set_save_path(game.save_path_override)
 game._refresh()
 var initial: Dictionary = game.bridge.journal_data()
 check(initial.get("total",0) >= 21,"All distinct authored and generated journal chapters exposed")
 var expected_pages: int = int(initial.get("total",0)) + 1 + int(initial.get("collection_total",0)) + int(initial.get("notes_total",0))
 check(initial.get("pages",[]).size() == expected_pages,"Intro letter, journal chapters, lost books and secret notes match page count")
 check(initial.get("pages",[])[0].get("title","") == "外婆的信","Intro title uses correct UTF-8")
 check(initial.get("pages",[])[0].get("body","").contains("外婆"),"Intro letter comes from actual story text")
 check(initial.get("people",[]).is_empty(),"Unknown villagers are not falsely marked as met")
 for quest: Dictionary in initial.get("quests",[]):
  check(str(quest.get("name","")).contains(" · ") and not str(quest.get("name","")).contains("Â"),"Quest separators preserve UTF-8")
 for page: Dictionary in initial.get("pages",[]):
  if not bool(page.get("unlocked",false)):
   var page_kind := str(page.get("kind",""))
   if page_kind == "lost_book":
    check(str(page.get("title","")).begins_with("尚未发现的书页 "),"Locked lost book titles do not leak discoveries")
   elif page_kind == "secret_note":
    check(str(page.get("title","")).begins_with("尚未发现的纸条 "),"Locked secret note titles do not leak discoveries")
   else:
    check(page.get("title") == "尚未翻到的一页","Locked chapter titles do not leak discoveries")
 var before := fingerprint()
 for _read in range(5): game.bridge.journal_data()
 check(fingerprint() == before,"Reading journal cannot grant progress or consume gifts")
 await tap(KEY_J)
 check(game.ui.modal_kind() == "journal","Real J input opens journal")
 for code: int in [KEY_1,KEY_RIGHT,KEY_2,KEY_3]:
  await tap(code)
  game._physics_process(0.025)
 check(fingerprint() == before,"Journal tabs pause movement and clock without changing Core")
 await tap(KEY_J)
 check(not game.ui.is_modal_open(),"J closes journal")
 check(not game.bridge.quest_action(3).get("ok",true),"Journal does not enable remote quest acceptance")
 if walk(place("board")):
  check(game.bridge.quest_action(3).get("ok",false),"Accept introductory story at the real board")
  var money: int = int(state().get("money"))
  talk(8)
  check(int(game.bridge.journal_data().get("story_stage")) == 1,"Visible mayor completes first story chapter")
  check(int(state().get("money")) == money+30,"Introductory reward awarded exactly once")
  talk(8)
  check(int(state().get("money")) == money+30,"Repeated mayor dialogue cannot duplicate reward")
 var chen := talk(0)
 if not chen.is_empty():
  check(game.bridge.gift(int(chen.get("npc"))).get("ok",false),"Gift actual wine from inventory")
  talk(0)
  var data: Dictionary = game.bridge.journal_data()
  var found := false
  for person: Dictionary in data.get("people",[]):
   if int(person.get("id")) == 0:
    found = true
    check(person.get("memories",[]).size() >= 1,"Unlocked heart story can be reread")
    check(int(person.get("gifts_left",-1)) == 1,"Current week gift quota is accurate")
  check(found,"Met neighbor appears in journal")
 # The next chapter must be playable through gathering and returning to the
 # board, not merely display a story-stage counter in the new interface.
 if home_bed():
  check(game.bridge.sleep(1).get("ok",false),"Sleep to actual low tide for story specimen")
  if walk(Vector2(80,88)): game.bridge.interact()
  if walk(place("board")):
   check(game.bridge.quest_action(3).get("ok",false),"Accept second story chapter at board")
   var specimen: Dictionary = {}
   for rock: Dictionary in state().get("rocks",[]):
    if int(rock.get("icon",-1)) == 16 and not bool(rock.get("looted",false)):
     specimen = rock
     break
   check(not specimen.is_empty(),"Seeded tide has a real starfish-bearing rock")
   if not specimen.is_empty() and walk(specimen.get("pos")):
    game.bridge.interact()
    game.bridge.interact()
    if walk(place("board")):
     var money: int = int(state().get("money"))
     check(game.bridge.quest_action(3).get("ok",false),"Turn in actually gathered story specimen")
     check(int(state().get("money")) == money+40,"Second chapter pays its actual reward")
     check(int(game.bridge.journal_data().get("story_stage")) == 2,"Story advances to third chapter")
     var stone_page := false
     for page: Dictionary in game.bridge.journal_data().get("pages",[]):
      if page.get("title") == "石头" and bool(page.get("unlocked",false)): stone_page = true
     check(stone_page,"Gathering unlocks the corresponding authored journal page")
 var earned: Dictionary = game.bridge.journal_data()
 check(game.bridge.save_game().get("ok",false),"Save journal progress through existing save format")
 check(game.bridge.load_game().get("ok",false),"Load journal progress")
 check(JSON.stringify(game.bridge.journal_data()) == JSON.stringify(earned),"Pages, heart memories and quest stage persist")
 game._refresh()
 if DisplayServer.get_name() != "headless": await create_timer(5.2).timeout
 await tap(KEY_J)
 await tap(KEY_1)
 await tap(KEY_LEFT)
 await capture("journal-letter")
 await tap(KEY_2)
 await capture("journal-neighbors")
 await tap(KEY_3)
 await capture("journal-quests")
 await tap(KEY_ESCAPE)
 if home_bed() and walk(Vector2(72,52)):
  var opened: Dictionary = game.bridge.interact()
  check(opened.get("kind","") == "journal","Home table opens the real book instead of placeholder text")
  game._apply_result(opened)
  check(game.ui.modal_kind() == "journal","Table interaction routes into the book UI")
  await tap(KEY_ESCAPE)
 check(home_bed(),"Stand beside actual bed")
 await season_capture(0,"spring")
 for day: int in range(1,113):
  check(game.bridge.sleep(0).get("ok",false),"Sleep normally to day "+str(day))
  check(int(state().get("day",-1)) == day,"One sleep advances one actual Core day")
  if day%28 == 0:
   var season: int = (day/28)%4
   check(int(state().get("season_day",-1)) == 1,"Season begins on calendar day one")
   await season_capture(season,["spring-year2","summer","autumn","winter"][season])
 check(int(state().get("year",0)) == 2,"Normal sleep crosses complete 112-day year")
 check(int(state().get("season",-1)) == 0,"New year returns to spring")
 var later: Dictionary = game.bridge.journal_data()
 check(int(later.get("story_stage",-1)) == 2,"A full year does not erase completed story chapters")
 for person: Dictionary in later.get("people",[]):
  check(int(person.get("gifts_left",-1)) == 2,"A new week exposes the correct unspent gift quota")
  if int(person.get("id",-1)) == 0:
   check(not person.get("memories",[]).is_empty(),"Shared heart memories remain after the year changes")
 print("SEASONS_JOURNAL checks=",checks," steps=",steps," failures=",failures," directory=",directory)
 game._shutdown_audio()
 var audio_deadline:=Time.get_ticks_usec()+500000
 while Time.get_ticks_usec()<audio_deadline: await process_frame
 game.queue_free()
 game = null
 await process_frame
 await process_frame
 quit(1 if failures else 0)
