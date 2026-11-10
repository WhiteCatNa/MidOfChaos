extends SceneTree
## Independent P1 acceptance. Only an absolute, dedicated test directory is used.
## Main.save_path_override MUST exist before add_child; never redirect after _ready.
## Set MOC_PROGRESS_PHASE=suite|save_process|reopen_process and MOC_PROGRESS_DIR.
## Synthetic WM notification below is a controller test, NOT an OS-close claim.
const RenderFrame = preload("render_frame.gd")
var game: Node2D
var checks := 0
var failures := 0
var directory := ""
var phase := "suite"
var steps := 0

func _initialize() -> void:
 call_deferred("run")

func check(value: bool, message: String) -> bool:
 checks += 1
 if not value:
  failures += 1
  printerr("PROGRESS_SAFETY_FAIL: ",message)
 return value

func write_text(path: String, value: String) -> void:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if not check(file!=null,"Create isolated test fixture "+path): return
 file.store_string(value)
 file.close()

func fingerprint(bridge: Object) -> String:
 var snapshot: Dictionary=bridge.snapshot()
 var fields: Array=[]
 for key: String in ["day","minute","money","player","inventory","hotbar","scene_key","hp","stamina","npcs","mine_story_seen"]:
  fields.append(snapshot.get(key))
 return JSON.stringify(fields)

func tap(code: int) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=code
 event.keycode=code
 event.pressed=true
 Input.parse_input_event(event)
 await process_frame
 event=event.duplicate()
 event.pressed=false
 Input.parse_input_event(event)
 await process_frame

func choose_guard(choice: String) -> void:
 for _step in range(5):
  var focused: Control=root.gui_get_focus_owner()
  if is_instance_valid(focused) and str(focused.get_meta("progress_choice",""))==choice:
   await tap(KEY_ENTER)
   return
  await tap(KEY_TAB)
 check(false,"Keyboard can explicitly focus guard choice "+choice)

func capture_sizes(label: String) -> void:
 if DisplayServer.get_name()=="headless": return
 for dimensions: Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  DisplayServer.window_set_size(dimensions)
  await process_frame
  await process_frame
  check(await RenderFrame.draw(self),"Draw actual progress guard "+label)
  var image:=root.get_texture().get_image()
  var actual:=image.get_size()
  check(actual==dimensions,"Screenshot dimensions match requested window")
  var name: String="%s-%dx%d.png" % [label,actual.x,actual.y]
  check(image.save_png(directory.path_join(name))==OK,"Save progress guard screenshot "+name)
  print("PROGRESS_SCREENSHOT ",name," requested=",dimensions," actual=",actual)

func scroll_error_to_end(label: String, expected_tail: String) -> void:
 var scroll: ScrollContainer=game.ui._progress_guard_error_scroll
 if not check(is_instance_valid(scroll),"Error has a real scroll container"): return
 var error_label: Label=scroll.get_child(0) as Label
 if not check(is_instance_valid(error_label),"Original complete error label exists"): return
 check(error_label.text.ends_with(expected_tail),"Complete original message contains expected unique ending")
 var bar: VScrollBar=scroll.get_v_scroll_bar()
 for _attempt in range(80):
  await process_frame
  if bar.value>=maxf(0.0,bar.max_value-bar.page)-0.5: break
  await tap(KEY_PAGEDOWN)
 check(bar.value>=maxf(0.0,bar.max_value-bar.page)-0.5,"Actual PageDown reaches final error line")
 await process_frame
 var text_bottom: float=error_label.get_global_rect().end.y
 var clip: Rect2=scroll.get_global_rect()
 check(text_bottom<=clip.end.y+1.0 and text_bottom>clip.position.y,"Final original text bottom is inside visible scroll region")
 await capture_sizes(label)

func destroy_main() -> void:
 if is_instance_valid(game):
  game._shutdown_audio()
  game.free()
  game=null

func create_main(path: String) -> bool:
 destroy_main()
 var packed: PackedScene=load("res://Main.tscn")
 game=packed.instantiate()
 var injectable:=false
 for property: Dictionary in game.get_property_list():
  if str(property.get("name"))=="save_path_override": injectable=true
 if not check(injectable,"Main exposes initialization-before-ready save_path_override"):
  destroy_main()
  return false
 game.set("save_path_override",path)
 game.set("audio_settings_path_override",directory.path_join("audio-settings.cfg"))
 root.add_child(game)
 game.set_physics_process(false)
 return check(game.ui.has_method("progress_guard_kind"),"Progress guard UI is integrated")

func place(key: String) -> Vector2:
 for point: Dictionary in game.bridge.snapshot().get("places",[]):
  if point.get("key")==key: return point.get("pos")
 check(false,"Shared place exists "+key)
 return Vector2.ZERO

func walk(goal: Vector2) -> bool:
 var path: Array=game.bridge.path_to(goal)
 if not check(not path.is_empty(),"Actual route exists"): return false
 for target: Vector2 in path:
  var attempts:=0
  while (game.bridge.snapshot().get("player") as Vector2).distance_to(target)>0.01 and attempts<300:
   game.bridge.move_towards(target,0.025)
   game.bridge.tick(0.025)
   attempts+=1
   steps+=1
  if not check(attempts<300,"Walking reaches next waypoint"): return false
 game.bridge.move(Vector2.ZERO,0.025)
 game._refresh()
 return true

func token_tests() -> void:
 var bridge: Object=ClassDB.instantiate("TideGameBridge")
 if not check(bridge.has_method("confirm_save") and bridge.has_method("cancel_pending_save"),"New Bridge token methods are built"):
  return
 if not check(bridge.snapshot().has("save_status"),"Candidate Bridge must be rebuilt with save_status schema before acceptance"):
  return
 var slot:=directory.path_join("token-slot.txt")
 bridge.set_save_path(slot)
 check(bool(bridge.save_game().get("ok",false)),"Positive control: first save")
 var original:=FileAccess.get_file_as_string(slot)
 bridge.new_game(20261106)
 var response: Dictionary=bridge.save_game()
 var token:=int(response.get("token",0))
 check(not response.get("ok",true) and response.get("kind")=="overwrite" and token>0,"Unowned slot requires explicit token confirmation")
 check(FileAccess.get_file_as_string(slot)==original,"Request does not write")
 bridge.cancel_pending_save()
 check(not bridge.confirm_save(token).get("ok",true),"Cancel invalidates token")
 response=bridge.save_game()
 token=int(response.get("token",0))
 var newer: Dictionary=bridge.save_game()
 check(int(newer.get("token",0))!=token,"Repeated request supersedes prior token")
 check(not bridge.confirm_save(token).get("ok",true),"Superseded token cannot write")
 token=int(newer.get("token",0))
 check(bool(bridge.confirm_save(token).get("ok",false)),"Current confirmation commits")
 var confirmed:=FileAccess.get_file_as_string(slot)
 check(not bridge.confirm_save(token).get("ok",true),"Consumed token cannot replay")
 check(FileAccess.get_file_as_string(slot)==confirmed,"Replay leaves slot unchanged")
 bridge.new_game(20261106)
 response=bridge.save_game()
 token=int(response.get("token",0))
 bridge.new_game(20261106)
 check(not bridge.confirm_save(token).get("ok",true),"New session invalidates pending token")
 response=bridge.save_game()
 token=int(response.get("token",0))
 bridge.set_save_path(directory.path_join("other-slot.txt"))
 check(not bridge.confirm_save(token).get("ok",true),"Path change invalidates token")
 bridge.set_save_path(slot)
 response=bridge.save_game()
 token=int(response.get("token",0))
 check(bool(bridge.load_game().get("ok",false)),"Original saved slot loads")
 check(not bridge.confirm_save(token).get("ok",true),"Successful load invalidates pending token")
 bridge.new_game(20261106)
 response=bridge.save_game()
 token=int(response.get("token",0))
 write_text(slot,confirmed+"\n")
 var external:=FileAccess.get_file_as_string(slot)
 check(not bridge.confirm_save(token).get("ok",true),"External replacement during confirmation is rejected")
 check(FileAccess.get_file_as_string(slot)==external,"External bytes preserved")
 write_text(slot,confirmed)
 var blocker:=directory.path_join("blocking-parent")
 write_text(blocker,"regular-file sentinel")
 bridge.set_save_path(blocker.path_join("slot.txt"))
 var before:=fingerprint(bridge)
 check(not bridge.save_game().get("ok",true),"Actual filesystem write failure is returned")
 check(fingerprint(bridge)==before,"Failed write preserves covered world state")
 check(FileAccess.get_file_as_string(slot)==confirmed,"Failed write preserves valid old file")
 bridge=null

func controller_tests() -> void:
 var slot:=directory.path_join("new-slot.txt")
 if not create_main(slot): return
 if not check(game.ui.progress_guard_kind()=="" and game._session_started,"Missing slot starts playable new life"): return
 check(not FileAccess.file_exists(slot),"Starting new life does not create empty save")
 var before:=fingerprint(game.bridge)
 await tap(KEY_TAB)
 await process_frame
 var focus: Control=game.ui._swap_button
 check(focus.focus_mode!=Control.FOCUS_NONE,"Use a genuinely focusable existing bag action")
 focus.grab_focus()
 var modal_before: String=game.ui._modal
 before=fingerprint(game.bridge)
 await tap(KEY_Q)
 check(game.ui.progress_guard_kind()=="quit" and game.ui._modal==modal_before,"Direct Q from bag opens guard and preserves modal")
 await tap(KEY_Q)
 check(not game._quitting,"Repeated Q from modal cannot discard")
 await tap(KEY_ESCAPE)
 check(game.ui.progress_guard_kind()=="" and game.ui._modal==modal_before,"Cancel direct Q restores original modal")
 game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
 check(game.ui.progress_guard_kind()=="quit","Synthetic WM request opens guard")
 check(not game._quitting,"Request does not immediately quit")
 await capture_sizes("quit-over-bag")
 await tap(KEY_ESCAPE)
 check(game.ui.progress_guard_kind()=="" and game.ui._modal==modal_before,"Cancel restores bag modal")
 check(root.gui_get_focus_owner()==focus,"Cancel restores existing focus")
 check(fingerprint(game.bridge)==before,"Cancel preserves world")
 check(not game._quitting,"Cancel leaves controller usable")
 await tap(KEY_TAB)
 await tap(KEY_ESCAPE)
 await tap(KEY_S)
 check(FileAccess.file_exists(slot),"Formal pause save creates test slot")
 var original:=FileAccess.get_file_as_string(slot)
 if not create_main(slot): return
 check(game.ui.progress_guard_kind()=="startup","Existing slot is offered on startup")
 await capture_sizes("startup")
 before=fingerprint(game.bridge)
 game._physics_process(0.05)
 check(fingerprint(game.bridge)==before,"Startup guard pauses world")
 check(FileAccess.get_file_as_string(slot)==original,"Startup does not overwrite slot")
 await tap(KEY_N)
 await tap(KEY_ESCAPE)
 await tap(KEY_S)
 check(game.ui.progress_guard_kind()=="overwrite","New life cannot silently overwrite old slot")
 await capture_sizes("overwrite")
 check(FileAccess.get_file_as_string(slot)==original,"Overwrite request preserves old bytes")
 before=fingerprint(game.bridge)
 await tap(KEY_ESCAPE)
 check(game.ui.progress_guard_kind()=="" and game.ui._modal=="pause","Cancel returns to pause")
 check(FileAccess.get_file_as_string(slot)==original and fingerprint(game.bridge)==before,"Cancel preserves slot and world")
 await tap(KEY_S)
 var stale_token: int=game._pending_save_token
 write_text(slot,original+"\n")
 var external:=FileAccess.get_file_as_string(slot)
 await choose_guard("confirm_overwrite")
 check(game.ui.progress_guard_kind()=="overwrite" and not game._quitting,"External change keeps confirmation error visible")
 check(FileAccess.get_file_as_string(slot)==external,"Invalid confirmation preserves external file")
 var confirm_disabled:=false
 for button: Button in game.ui._progress_guard_buttons:
  if str(button.get_meta("progress_choice",""))=="confirm_overwrite": confirm_disabled=button.disabled
 check(confirm_disabled,"Expired confirmation disables destructive action")
 await capture_sizes("overwrite-expired-error")
 await scroll_error_to_end("overwrite-expired-error-end","保存。")
 game._command("progress_choice",{"choice":"confirm_overwrite"})
 check(FileAccess.get_file_as_string(slot)==external,"Direct replay of stale confirmation cannot write")
 await tap(KEY_ESCAPE)
 check(game.ui._modal=="pause" and game.ui.progress_guard_kind()=="","Cancel stale confirmation restores pause")
 await tap(KEY_S)
 check(game._pending_save_token>0 and game._pending_save_token!=stale_token,"Fresh save request receives new confirmation token")
 check(FileAccess.get_file_as_string(slot)==external,"New token request still needs explicit confirmation")
 await choose_guard("confirm_overwrite")
 check(game.ui.progress_guard_kind()=="" and not game._quitting,"Explicit fresh confirmation saves and returns")
 check(FileAccess.get_file_as_string(slot)!=external,"Fresh confirmation actually commits current state")
 var blocker:=directory.path_join("main-blocking-parent")
 write_text(blocker,"regular-file sentinel")
 if not create_main(blocker.path_join("slot.txt")): return
 if game.ui.progress_guard_kind()=="startup": await tap(KEY_N)
 await tap(KEY_ESCAPE)
 await tap(KEY_Q)
 check(game.ui.progress_guard_kind()=="quit","Q uses same quit guard")
 before=fingerprint(game.bridge)
 await tap(KEY_S)
 await process_frame
 check(not game._quitting and game.is_inside_tree(),"Write failure keeps process/controller alive")
 check(game.ui.progress_guard_kind()=="quit","Write failure retains retry/cancel choices")
 await capture_sizes("save-exit-error")
 if DisplayServer.get_name()!="headless":
  game.ui.show_progress_guard("quit",{"error":"长错误布局夹具：用于验证全文滚动，不代表真实系统报错。".repeat(20)+"\n完整错误末尾 · QA-END"})
  await capture_sizes("long-error-layout-fixture")
  await tap(KEY_PAGEDOWN)
  await tap(KEY_PAGEDOWN)
  check(game.ui._progress_guard_error_scroll.scroll_vertical>0,"Long error fixture can actually scroll")
  await capture_sizes("long-error-layout-fixture-scrolled")
  await scroll_error_to_end("long-error-layout-fixture-end","完整错误末尾 · QA-END")
 check(fingerprint(game.bridge)==before,"Failed save-exit preserves world")
 await tap(KEY_ESCAPE)
 check(game.ui.progress_guard_kind()=="" and not game._quitting,"Failed save-exit can be canceled")
 destroy_main()

func invalid_startup_tests() -> void:
 for kind: String in ["corrupt","future"]:
  var slot:=directory.path_join(kind+"-slot.txt")
  var contents: String="broken test save" if kind=="corrupt" else "CHAOjian 999\n"
  write_text(slot,contents)
  if not create_main(slot): return
  check(game.ui.progress_guard_kind()=="startup" and not game._session_started,"Existing "+kind+" slot stays at startup")
  var before:=fingerprint(game.bridge)
  await tap(KEY_L)
  check(game.ui.progress_guard_kind()=="startup" and not game._session_started,"Rejected "+kind+" continue does not enter new life")
  check(not str(game.ui._progress_guard_data.get("error","")).is_empty(),"Rejected continue supplies readable error text")
  check(fingerprint(game.bridge)==before and FileAccess.get_file_as_string(slot)==contents,"Rejected "+kind+" load preserves world and original bytes")
  await tap(KEY_N)
  check(game._session_started and FileAccess.get_file_as_string(slot)==contents,"Explicit new life still preserves rejected original file")
  await tap(KEY_ESCAPE)
  await tap(KEY_S)
  check(game.ui.progress_guard_kind()=="overwrite","Replacing rejected original file still needs confirmation")
  await tap(KEY_ESCAPE)
  check(FileAccess.get_file_as_string(slot)==contents,"Cancel preserves rejected original file")
 destroy_main()

func process_phase() -> void:
 var slot:=directory.path_join("process-slot.txt")
 if not create_main(slot):
  await finish()
  return
 if phase=="save_process":
  check(game.ui.progress_guard_kind()=="" and game._session_started,"No-slot process starts without writing")
  if not walk(place("home")):
   await finish()
   return
  game._apply_result(game.bridge.interact())
  if not walk(place("bed")):
   await finish()
   return
  game._apply_result(game.bridge.interact())
  await tap(KEY_1)
  check(int(game.bridge.snapshot().get("day"))==1,"Real bed advances to day one")
  write_text(directory.path_join("expected-world.json"),fingerprint(game.bridge))
  await tap(KEY_ESCAPE)
  await tap(KEY_Q)
  check(game.ui.progress_guard_kind()=="quit","Save process asks before exiting")
  await tap(KEY_S)
  check(game._quitting,"Successful save-exit reaches actual quit")
 elif phase=="reopen_process":
  check(game.ui.progress_guard_kind()=="startup","Separate process offers explicit continue")
  var original:=FileAccess.get_file_as_string(slot)
  await tap(KEY_L)
  check(game.ui.progress_guard_kind()=="","Continue closes startup guard")
  check(fingerprint(game.bridge)==FileAccess.get_file_as_string(directory.path_join("expected-world.json")),"Separate process restores complete covered fingerprint")
  check(FileAccess.get_file_as_string(slot)==original,"Continue does not rewrite slot")
  await tap(KEY_ESCAPE)
  await tap(KEY_Q)
  check(game.ui.progress_guard_kind()=="quit","Reopen process requests explicit quit")
  await tap(KEY_Q)
  check(not game._quitting,"Repeated Q cannot discard saved progress")
  await choose_guard("discard_exit")
  check(game._quitting,"Explicit discard-exit reaches actual quit")
 elif phase=="startup_close_process":
  check(game.ui.progress_guard_kind()=="startup" and not game._session_started,"Close phase starts before entering saved life")
  var original:=FileAccess.get_file_as_string(slot)
  game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
  check(game._quitting,"Synthetic WM close at startup can actually quit")
  check(FileAccess.get_file_as_string(slot)==original,"Startup close does not overwrite old record")
 else:
  check(false,"Unknown process phase")
 if phase in ["save_process","reopen_process"] and game._quitting:
  var terminal_world:=fingerprint(game.bridge)
  var terminal_file:=FileAccess.get_file_as_string(slot)
  for action: String in ["save","load","new_game","quit"]:
   game._command(action,{})
  check(fingerprint(game.bridge)==terminal_world,"Terminal-state repeated commands cannot change world")
  check(FileAccess.get_file_as_string(slot)==terminal_file,"Terminal-state repeated commands cannot rewrite slot")
 var result_file:=FileAccess.open(directory.path_join(phase+"-result.json"),FileAccess.WRITE)
 if not check(result_file!=null,"Open process result file"):
  await finish()
  return
 result_file.store_string(JSON.stringify({"checks":checks,"failures":failures,"pid":OS.get_process_id(),"phase":phase,"steps":steps}))
 result_file.close()
 print("PROGRESS_SAFETY_PROCESS checks=",checks," failures=",failures," phase=",phase," pid=",OS.get_process_id())
 if failures: quit(1)

func native_watch() -> void:
 var slot:=OS.get_environment("MOC_PROGRESS_SLOT")
 if slot.is_empty(): slot=directory.path_join("process-slot.txt")
 if not check(slot.is_absolute_path() and slot.begins_with(directory+"/"),"Native phase slot remains inside dedicated directory"):
  await finish()
  return
 if not create_main(slot):
  await finish()
  return
 game.set_physics_process(true)
 if root.has_signal("close_requested"):
  root.connect("close_requested",func() -> void: print("PROGRESS_NATIVE_EVENT close_requested pid=",OS.get_process_id()))
 if root.has_signal("window_input"):
  root.connect("window_input",func(event: InputEvent) -> void:
   if event is InputEventKey and event.pressed:
    print("PROGRESS_NATIVE_EVENT key=",event.physical_keycode," pid=",OS.get_process_id()))
 if OS.get_environment("MOC_PROGRESS_NATIVE_START")=="new" and game.ui.progress_guard_kind()=="startup":
  print("PROGRESS_NATIVE_SETUP explicit new-life key through production input")
  await tap(KEY_N)
  if not check(game._session_started,"Native failure setup explicitly enters new life"):
   await finish()
   return
 print("PROGRESS_NATIVE_READY pid=",OS.get_process_id()," slot=",slot)
 var last_signature: String=""
 var screenshot_index:=0
 while is_instance_valid(game):
  var observed: Dictionary={"pid":OS.get_process_id(),"guard":game.ui.progress_guard_kind(),"modal":game.ui._modal,"quitting":game._quitting,"session_started":game._session_started,"state":game.bridge.snapshot(),"guard_data":game.ui._progress_guard_data}
  var focused: Control=root.gui_get_focus_owner()
  observed["focused_choice"]=str(focused.get_meta("progress_choice","")) if is_instance_valid(focused) else ""
  var file:=FileAccess.open(directory.path_join("native-state.json"),FileAccess.WRITE)
  if file!=null:
   file.store_string(JSON.stringify(observed,"  "))
   file.close()
  if game._quitting:
   print("PROGRESS_NATIVE_FINAL ",JSON.stringify({"quitting":true,"guard":game.ui.progress_guard_kind(),"pid":OS.get_process_id()}))
   return
  var signature: String=str(observed.get("guard"))+":"+str(observed.get("modal"))+":"+str(observed.get("guard_data"))
  if DisplayServer.get_name()!="headless" and signature!=last_signature:
   last_signature=signature
   screenshot_index+=1
   if await RenderFrame.draw(self):
    root.get_texture().get_image().save_png(directory.path_join("native-%02d-%s-%s.png" % [screenshot_index,observed.get("guard"),observed.get("modal")]))
  await create_timer(0.1).timeout

func run() -> void:
 phase=OS.get_environment("MOC_PROGRESS_PHASE")
 create_timer(600 if phase=="native_wait" else 45).timeout.connect(func() -> void:
  printerr("PROGRESS_SAFETY_FAIL: bounded timeout")
  quit(3))
 directory=OS.get_environment("MOC_PROGRESS_DIR")
 phase=OS.get_environment("MOC_PROGRESS_PHASE")
 if phase.is_empty(): phase="suite"
 if directory.is_empty(): directory=OS.get_cache_dir().path_join("moc-progress-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
 if not check(directory.is_absolute_path(),"Test directory must be absolute"):
  await finish()
  return
 check(DirAccess.make_dir_recursive_absolute(directory)==OK,"Create independent test directory")
 if phase=="native_wait":
  await native_watch()
  return
 if phase!="suite":
  await process_phase()
  return
 token_tests()
 if failures:
  await finish()
  return
 await controller_tests()
 if failures==0: await invalid_startup_tests()
 await finish()

func finish() -> void:
 destroy_main()
 # The audio mixer needs wall time even after a long initial engine frame.
 var deadline:=Time.get_ticks_usec()+500_000
 while Time.get_ticks_usec()<deadline:
  await process_frame
 print("PROGRESS_SAFETY checks=",checks," failures=",failures," phase=",phase," steps=",steps," directory=",directory)
 quit(1 if failures else 0)
