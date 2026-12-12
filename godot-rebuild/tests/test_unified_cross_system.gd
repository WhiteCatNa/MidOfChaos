extends "test_audio_main.gd"
## One real Main session. Paths through Bridge; E/G/1 are actual Main input.
func all_items() -> int:
 var n:=0
 for item: Dictionary in game.bridge.snapshot().inventory:n+=int(item.count)
 return n
func relation_of(id: int) -> int:
 for person: Dictionary in game.bridge.journal_data().get("people", []):
  if int(person.get("id", -1)) == id:return int(person.get("relation", -1))
 return -1
func enter(key: String) -> bool:
 if not walk(place(key)):return false
 await tap(KEY_E)
 return check(game.bridge.snapshot().scene_key==key,"actual E enters "+key)
func leave() -> bool:
 if not walk(Vector2(80,88)):return false
 await tap(KEY_E)
 return check(game.bridge.snapshot().scene_key=="overworld","actual E leaves interior")
func open_person(id: int) -> bool:
 for attempt in range(4):
  var p: Dictionary={}
  for row: Dictionary in game.bridge.snapshot().npcs:
   if int(row.id)==id:p=row
  if p.is_empty():break
  if not walk(Vector2(p.pos)+Vector2(0,5)):break
  await tap(KEY_E)
  if game.ui.modal_kind()=="dialog" and int(game.ui._dialog.get("npc_id",-1))==id:return true
  if game.ui.is_modal_open():await tap(KEY_ESCAPE)
 return check(false,"actual dialogue opened for id "+str(id))
func run() -> void:
 phase="unified_cross_system"
 create_timer(120).timeout.connect(func() -> void:printerr("UNIFIED_CROSS_FAIL timeout");quit(3))
 directory=OS.get_environment("MOC_UNIFIED_CROSS_DIR")
 if not directory.is_absolute_path():quit(2);return
 DirAccess.make_dir_recursive_absolute(directory);slot=directory.path_join("game.txt");settings=directory.path_join("audio.cfg")
 await create_game(settings)
 var director: Node=game._audio_director
 if not await enter("coop"):await finish();return
 check(director._channels.music.target=="night" and director._channels.ambience.target=="","shed actual interior sound context")
 var a: Dictionary=game.bridge.snapshot().husbandry.animals[0]
 if not walk(a.actual_pos):await finish();return
 var count_before:=all_items()
 await tap(KEY_E)
 check(all_items()>count_before,"actual E collects real shed product")
 if not await leave() or not await open_person(6):await finish();return
 var relation:int=game.ui._dialog.get("relation",-1)
 await tap(KEY_G)
 var gifted_relation:int=int(game.ui._dialog.get("relation",-1))
 check(gifted_relation>relation,"actual G gift improves real NPC relationship")
 await tap(KEY_ESCAPE)
 if not await enter("home") or not walk(place("bed")):await finish();return
 await tap(KEY_E)
 if not check(game.ui.modal_kind()=="sleep" and game._sleep_previews.size()==2,"actual M2 sleep opens both cards"):await finish();return
 await tap(KEY_2)
 check(game.bridge.snapshot().flats_walkable,"actual low-tide sleep opens flats")
 if not await leave():await finish();return
 var harvested:=false
 for rock: Dictionary in game.bridge.snapshot().rocks:
  var at: Vector2=rock.pos
  if rock.looted or int(rock.icon)<0 or not game.bridge.can_walk(at) or game.bridge.path_to(at).is_empty():continue
  if game.bridge.query_at(at).get("title")!="礁石":continue
  if not walk(at):await finish();return
  var before:=all_items()
  await tap(KEY_E);harvested=all_items()>before
  await tap(KEY_E)
  if harvested:break
 if not check(harvested,"actual low-tide rock harvest and return"):await finish();return
 if not await open_person(1):await finish();return
 if not check(is_instance_valid(game.ui._dialog_trade),"actual ArZhen offers trade control"):await finish();return
 game.ui._dialog_trade.pressed.emit();await process_frame
 if not check(game.ui.modal_kind()=="trade","UI control opens trade"):await finish();return
 var money_before:int=game.bridge.snapshot().money
 await tap(KEY_1)
 check(int(game.bridge.snapshot().money)>money_before,"actual accepted sale increases money")
 check(not str(game.ui._trade_result.get("message", "")).is_empty(),"actual sale displays result")
 await tap(KEY_ESCAPE)
 if not await enter("home") or not walk(place("bed")):await finish();return
 await tap(KEY_E)
 if not check(game.ui.modal_kind()=="sleep","actual sleep after trade"):await finish();return
 await tap(KEY_ENTER)
 var saved: Dictionary=game.bridge.snapshot()
 check(relation_of(6)==gifted_relation,"journal preserves gifted relation through subsequent gameplay")
 game._command("save",{})
 check(FileAccess.file_exists(slot),"production save writes isolated slot")
 check(FileAccess.get_file_as_string(slot).begins_with("CHAOjian 12\nlayout_id 2\n"),"production save writes S12 header")
 game._command("load",{})
 var loaded: Dictionary=game.bridge.snapshot()
 check(relation_of(6)==gifted_relation,"actual gifted NPC relation survives S11 save and load")
 for key in ["day","minute","money","inventory","scene_key"]:check(JSON.stringify(saved.get(key))==JSON.stringify(loaded.get(key)),"actual saved state roundtrips "+key)
 check(game._audio_director==director and not director._closed,"same audio owner survives social/trade/sleep/load")
 await finish()
