extends "test_audio_main.gd"
## Actual Main + real Bridge; route commands, E input, Dummy audio.
func run() -> void:
 phase="unified_audio_husbandry"
 create_timer(90).timeout.connect(func() -> void:printerr("UNIFIED_AUDIO_HUSBANDRY_FAIL timeout");quit(3))
 directory=OS.get_environment("MOC_UNIFIED_AUDIO_DIR")
 if not directory.is_absolute_path():quit(2);return
 DirAccess.make_dir_recursive_absolute(directory)
 slot=directory.path_join("game-slot.txt");settings=directory.path_join("audio-settings.cfg")
 await create_game(settings)
 var d: Node=game._audio_director
 check(d._channels.music.target=="day" and d._channels.ambience.target=="sea","initial real outdoors has day/sea")
 for area in ["coop","barn"]:
  if not walk(place(area)):await finish();return
  var old_serial:int=game._audio_door_serial
  await tap(KEY_E)
  check(game.bridge.snapshot().scene_key==area,"actual E enters "+area)
  check(game._audio_door_serial==old_serial+1,"actual entrance triggers one door sound")
  check(d._channels.music.target=="night" and d._channels.ambience.target=="","indoor "+area+" targets piano and no sea")
  stable_background()
  var animals: Array=game.bridge.snapshot().husbandry.animals
  if check(not animals.is_empty(),"actual animal present"):
   if walk(animals[0].pos):
    old_serial=game._audio_door_serial
    await tap(KEY_E)
    check(game._audio_door_serial==old_serial,"animal interaction does not trigger door")
  if not walk(Vector2(80,88)):await finish();return
  old_serial=game._audio_door_serial
  await tap(KEY_E)
  check(game.bridge.snapshot().scene_key=="overworld" and game._audio_door_serial==old_serial+1,"actual E exit triggers one door")
  check(d._channels.music.target=="day" and d._channels.ambience.target=="sea","return outdoors restores actual day/sea")
 await finish()
