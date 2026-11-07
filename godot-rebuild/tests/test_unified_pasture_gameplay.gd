extends "test_audio_main.gd"
## Actual Main / UI / Bridge. Route via public Bridge; H/E via input queue.
func run() -> void:
 phase="unified_pasture"
 create_timer(90).timeout.connect(func() -> void:printerr("UNIFIED_PASTURE_FAIL timeout");quit(3))
 directory=OS.get_environment("MOC_UNIFIED_PASTURE_DIR")
 if not directory.is_absolute_path():quit(2);return
 DirAccess.make_dir_recursive_absolute(directory)
 slot=directory.path_join("game-slot.txt");settings=directory.path_join("audio-settings.cfg")
 await create_game(settings)
 if not walk(place("coop")):await finish();return
 await tap(KEY_E)
 if not check(game.bridge.snapshot().scene_key=="coop","real E enters coop"):await finish();return
 var animals: Array=game.bridge.snapshot().husbandry.animals
 if not check(not animals.is_empty(),"real initial animals visible"):await finish();return
 if not walk(animals[0].pos):await finish();return
 await tap(KEY_H)
 if not check(game.ui.modal_kind()=="animals","real H opens animal panel"):await finish();return
 var page: Dictionary=game.ui._animal_page
 check(page.get("ok")==true and int(page.get("offset",-1))==0,"Main supplies first actual target page")
 check(page.get("animals",[]).size()>0 and page.animals.size()<=6,"actual page has up to UI-requested six")
 if not check(game.ui._animal_rows.get_child_count()>0,"real UI created actual target row"):await finish();return
 var row: Dictionary=page.animals[0]
 var button: Button=game.ui._animal_rows.get_child(0)
 button.pressed.emit();await process_frame
 var selected: Dictionary=game.ui._animal_selected.duplicate(true)
 check(selected.get("area_id")==row.get("area_id") and selected.get("index")==row.get("index") and selected.get("epoch")==row.get("epoch"),"selected exact Bridge reference and epoch")
 var before_count:int=0
 for item: Dictionary in game.bridge.snapshot().inventory:before_count+=int(item.get("count",0))
 game.ui._animal_care.pressed.emit();await process_frame
 var after_count:int=0
 for item: Dictionary in game.bridge.snapshot().inventory:after_count+=int(item.get("count",0))
 check(after_count==before_count+1,"actual selected care collects one product")
 check(not game.ui._animal_message.text.is_empty(),"Core result displayed")
 game._command("save",{})
 check(FileAccess.file_exists(slot),"Main saves isolated actual world")
 game._command("load",{})
 check(game.ui.modal_kind()!="animals","Main load closes old animal modal")
 await tap(KEY_H)
 check(game.ui.modal_kind()=="animals","animal panel reopens after load")
 game.ui.command.emit("animal_action",{"area":row.area_id,"index":row.index,"epoch":row.epoch,"action":"care"});await process_frame
 check(game.ui._animal_selected.is_empty() and game.ui._animal_message.text.contains("失效"),"stale epoch rejected with original message and cleared selection")
 check(game.ui._animal_page.get("epoch")!=row.epoch,"stale error refreshes first page with current epoch")
 await tap(KEY_ESCAPE)
 if not walk(Vector2(80,88)):await finish();return
 await tap(KEY_H)
 if not check(game.ui.modal_kind()=="animals","H opens at actual shed door"):await finish();return
 if check(not game.ui._animal_release.disabled,"actual daytime release available"):
  game.ui._animal_release.pressed.emit();await process_frame
  check(game.bridge.snapshot().husbandry.get("can_bring_in_animals",false),"actual release updates door capability")
  check(not game.ui._animal_recall.disabled,"refreshed UI permits recall")
  game.ui._animal_recall.pressed.emit();await process_frame
  check(not game.ui._animal_message.text.is_empty(),"actual recall displays Core result")
 await finish()
