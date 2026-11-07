extends SceneTree
## Real Main/Director/extension integration in a private copied project.
## No foreground, physical loudness, subjective listening or PCK claim.
var game: Node2D
var failures := 0
var checks := 0
var directory := ""
var phase := "suite"
var slot := ""
var settings := ""

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, text: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		printerr("AUDIO_MAIN_FAIL: ",text)
	return value

func fingerprint() -> String:
	return JSON.stringify(game.bridge.snapshot())

func tap(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode=code;event.physical_keycode=code;event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	event=event.duplicate();event.pressed=false
	Input.parse_input_event(event)
	await process_frame

func create_game(config_path: String) -> void:
	await destroy_game()
	var packed: PackedScene = load("res://Main.tscn")
	game=packed.instantiate()
	game.save_path_override=slot
	game.audio_settings_path_override=config_path
	root.add_child(game)
	game.set_physics_process(false)
	game._audio_director.set_process(false)
	await process_frame

func destroy_game() -> void:
	if is_instance_valid(game):
		var director: Node=game._audio_director
		root.remove_child(game)
		check(director._closed,"Main exit_tree shuts down audio")
		game.free()
		game=null
		await create_timer(0.5).timeout

func place(key: String) -> Vector2:
	for p: Dictionary in game.bridge.snapshot().get("places",[]):
		if str(p.get("key",""))==key:return p.get("pos",Vector2.ZERO)
	check(false,"missing place "+key)
	return Vector2.ZERO

func walk(goal: Vector2) -> bool:
	var route: Array=game.bridge.path_to(goal)
	if not check(not route.is_empty(),"actual route exists"):return false
	for point: Vector2 in route:
		var arrived:=false
		for _i in range(300):
			var used: float=game.bridge.move_towards(point,0.025)
			game.bridge.tick(0.025)
			if used<0.025-0.000001:
				arrived=true
				break
		if not check(arrived,"actual route reaches waypoint"):return false
	game._refresh()
	return true

func stable_background() -> void:
	var d: Node=game._audio_director
	d._process(0.6);d._process(0.6)
	var music_starts: int=d._channels.music.starts
	var sea_starts: int=d._channels.ambience.starts
	for _i in range(30):game._refresh()
	d._process(0.1)
	check(d._channels.music.starts==music_starts and d._channels.ambience.starts==sea_starts,"same snapshot refresh never restarts playback")

func run() -> void:
	create_timer(90).timeout.connect(func() -> void:
		printerr("AUDIO_MAIN_FAIL: bounded timeout");quit(3))
	directory=OS.get_environment("MOC_AUDIO_MAIN_DIR")
	if directory.is_empty():directory=OS.get_cache_dir().path_join("moc-audio-main-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(directory)
	slot=directory.path_join("game-slot.txt")
	settings=directory.path_join("audio-settings.cfg")
	phase=OS.get_environment("MOC_AUDIO_MAIN_PHASE")
	if phase.is_empty():phase="suite"
	await create_game(settings)
	var d: Node=game._audio_director
	check(d._configured and game.get_tree().get_nodes_in_group(d.OWNER_GROUP).size()==1,"one configured Director owns audio")
	check(game.find_children("*","AudioStreamPlayer",true,false).size()==6,"two continuous players plus four SFX voices; no old music player")
	for key: String in ["day","night"]:
		var expected_path := "res://assets/audio/natural-v2/" + ("coastal_guitar_light_v2.wav" if key=="day" else "coastal_piano_gentle_v2.wav")
		var stream: AudioStream=d._streams.get(key)
		check(is_instance_valid(stream) and stream.resource_path==expected_path,"Main maps actual frozen natural resource: "+key)
		check(is_instance_valid(stream) and absf(stream.get_length()-(85.333333 if key=="day" else 96.0))<0.01,"Mapped natural track contains full long arrangement: "+key)
	if phase=="write":
		for channel: String in ["master","music","ambience","sfx"]:
			game._command("audio_volume",{"channel":channel,"value":0.0 if channel=="music" else 0.35})
		check(FileAccess.file_exists(settings),"audio settings persist independently")
		check(not FileAccess.file_exists(slot),"volume changes never create game save")
		await finish()
		return
	if phase=="read":
		check(game._audio_levels.music==0.0 and game._audio_levels.master==0.35 and game._audio_levels.ambience==0.35 and game._audio_levels.sfx==0.35,"separate OS process restores all four levels")
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"restored zero music volume is muted")
		await finish()
		return
	if phase=="keyboard":
		var original:=fingerprint()
		await tap(KEY_ESCAPE)
		check(game.ui._modal=="pause","real Esc opens pause")
		for _i in range(8):
			var focus: Control=root.gui_get_focus_owner()
			if focus is Button and focus.text=="声音":break
			await tap(KEY_TAB)
		await tap(KEY_ENTER)
		if not check(game.ui._modal=="audio","real pause Tab/Enter opens audio settings"):
			await finish()
			return
		await tap(KEY_TAB)
		var focused: Control=root.gui_get_focus_owner()
		check(focused==game.ui._audio_sliders[1],"real Tab selects music slider")
		await tap(KEY_LEFT)
		check(is_equal_approx(float(game._audio_levels.music),0.95),"real direction input persists one music change")
		check(root.gui_get_focus_owner()==focused,"real volume update preserves slider focus")
		check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))),0.95),"real keyboard volume reaches Director bus")
		await tap(KEY_Q)
		check(game.ui.progress_guard_kind()=="quit" and not d._closed,"real Q keeps audio during quit confirmation")
		await tap(KEY_ESCAPE)
		check(game.ui._modal=="audio" and root.gui_get_focus_owner()==focused,"real Q/cancel restores audio focus")
		check(original==fingerprint(),"audio keyboard and quit-cancel do not advance world")
		await tap(KEY_ESCAPE)
		check(game.ui._modal=="pause" and root.gui_get_focus_owner().text=="声音","real audio Back restores pause audio entry focus")
		await finish()
		return
	if phase=="quit":
		game.request_exit()
		check(not d._closed,"requesting exit does not shut down audio")
		game._progress_choice("discard_exit")
		check(d._closed and game._quitting,"confirmed discard exit shuts down before process quit")
		print("AUDIO_MAIN_QUIT checks=",checks," failures=",failures)
		if failures:quit(1)
		return
	check(game._audio_levels=={"master":1.0,"music":1.0,"ambience":1.0,"sfx":1.0},"unity buses use only Director trims")
	check(d._channels.music.target=="day" and d._channels.ambience.target=="sea","real daytime overworld selects day and shore")
	stable_background()
	var same_director: Node=d
	game._setup_audio()
	check(game._audio_director==same_director,"setup is idempotent")
	var before:=fingerprint()
	game._command("audio_settings",{})
	check(game.ui._modal=="audio","Main opens real audio panel")
	check(before==fingerprint(),"opening audio settings does not alter world")
	var selected: HSlider=game.ui._audio_sliders[1]
	selected.grab_focus()
	game._command("audio_volume",{"channel":"music","value":0.0})
	check(root.gui_get_focus_owner()==selected,"successful volume update preserves focused channel")
	check(game._audio_levels.music==0.0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"zero volume mutes music bus")
	var stored:=FileAccess.get_file_as_bytes(settings)
	for payload: Dictionary in [{"channel":"bad","value":0.5},{"channel":false,"value":0.5},{"channel":"music","value":NAN},{"channel":"music","value":INF},{"channel":"music","value":-0.1},{"channel":"music","value":1.1},{"channel":"music","value":"0.5"},{"channel":"music","value":true}]:
		game._command("audio_volume",payload)
		check(game._audio_levels.music==0.0 and FileAccess.get_file_as_bytes(settings)==stored,"invalid volume/type/channel does not mutate settings")
	check(before==fingerprint(),"volume changes do not advance time or alter gameplay")
	game._command("audio_back",{})
	check(game.ui._modal=="pause","audio back returns to pause menu")
	await tap(KEY_ESCAPE)
	var voices_before: int=d._voice_index
	game._apply_result({"ok":true,"message":"拿到了。","kind":"farm_action"})
	check(d._voice_index==voices_before,"generic ok and Chinese text do not cause SFX")
	if walk(place("home")):
		await tap(KEY_E)
		check(str(game.bridge.snapshot().get("scene_key"))=="home","actual interact enters home")
		check(d._voice_index==(voices_before+1)%4 and game._audio_door_serial==1,"one actual scene change triggers exactly one door event")
		check(d._channels.music.target=="night" and d._channels.ambience.target=="","actual interior removes shore ambience")
	stable_background()
	check(bool(game.bridge.save_game().get("ok",false)),"save independent game slot")
	var saved_world:=FileAccess.get_file_as_bytes(slot)
	before=fingerprint()
	game._apply_result(game.bridge.load_game());game._refresh()
	check(game._audio_director==same_director,"load does not instantiate another Director")
	stable_background()
	before=fingerprint()
	game.request_exit()
	check(not d._closed,"quit confirmation retains audio")
	game._progress_choice("cancel")
	check(not d._closed and fingerprint()==before,"quit cancellation retains audio and world")
	var blocked_game := directory.path_join("game-blocking-parent")
	var blocker := FileAccess.open(blocked_game,FileAccess.WRITE)
	blocker.store_string("block");blocker.close()
	game.bridge.set_save_path(blocked_game.path_join("slot.txt"))
	game.request_exit()
	game._progress_choice("save_exit")
	check(not d._closed and not game._quitting,"failed game save-exit keeps audio and current session")
	game._progress_choice("cancel")
	game.bridge.set_save_path(slot)

	var blocked:=directory.path_join("blocking-parent")
	var f:=FileAccess.open(blocked,FileAccess.WRITE);f.store_string("block");f.close()
	game.audio_settings_path_override=blocked.path_join("settings.cfg")
	var levels: Dictionary=game._audio_levels.duplicate()
	game._command("audio_settings",{})
	var failed_focus: HSlider=game.ui._audio_sliders[1]
	failed_focus.grab_focus()
	game._command("audio_volume",{"channel":"music","value":0.8})
	check(root.gui_get_focus_owner()==failed_focus,"failed write preserves focused channel")
	check(game._audio_levels==levels and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"settings write failure rolls back runtime level")
	check(FileAccess.get_file_as_bytes(settings)==stored,"failed settings write preserves previous file")
	check(FileAccess.get_file_as_bytes(slot)==saved_world,"audio persistence never rewrites game save")
	var error_visible:=false
	for label in game.ui.find_children("*","Label",true,false):
		if label.visible and str(label.text).contains("未能保存声音设置"):error_visible=true
	check(error_visible,"settings failure is explicitly visible in original panel")
	check(game.ui._audio_sliders[1].value==levels.music,"failed write synchronizes rollback value without emitting again")
	game.audio_settings_path_override=settings
	game._start_new_life()
	check(game._audio_director==same_director and not d._closed,"new life keeps the same audio owner")
	check(game._audio_levels==levels,"new life does not reset independent audio levels")
	game._command("audio_volume",{"channel":"music","value":1.0})
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"nonzero volume unmutes")
	# Real bed commands reach night without injecting a clock or scene.
	game.ui.close_modal()
	if walk(place("home")):
		await tap(KEY_E)
		if walk(place("bed")):
			var reached_night:=false
			for _i in range(4):
				await tap(KEY_E)
				await tap(KEY_2)
				var minute:=float(game.bridge.snapshot().get("minute",0.0))
				if minute<300 or minute>=1200:
					reached_night=true
					break
			check(reached_night,"actual low-tide sleep reaches night")
			if walk(Vector2(80,88)):
				await tap(KEY_E)
				check(d._channels.music.target=="night" and d._channels.ambience.target=="sea","actual night outdoors maps to night and shore")
				stable_background()
	if walk(place("mine")):
		await tap(KEY_E)
		check(str(game.bridge.snapshot().get("scene_key"))=="mine","normal interaction reaches mine")
		check(d._channels.music.target=="" and d._channels.ambience.target=="","mine removes previous music and shore targets")
		d._process(0.6);d._process(0.6)
		check(d._channels.music.player.stream==null and d._channels.ambience.player.stream==null,"silent mine context clears prior streams")
	check(game._audio_director==same_director,"scene and day transitions never duplicate audio owner")
	# Existing invalid/incomplete configs are distinct from first-run absence.
	for mode in ["empty","partial","invalid_value","unknown_version"]:
		var config_path:=directory.path_join(mode+".cfg")
		var config:=ConfigFile.new()
		if mode=="empty":
			var empty:=FileAccess.open(config_path,FileAccess.WRITE);empty.close()
		else:
			config.set_value("audio","version",2 if mode=="unknown_version" else 1)
			config.set_value("volume","music","bad" if mode=="invalid_value" else 0.2)
			if mode!="partial":
				for channel in ["master","ambience","sfx"]:config.set_value("volume",channel,0.4)
			check(config.save(config_path)==OK,"save isolated config fixture")
		var original:=FileAccess.get_file_as_bytes(config_path)
		slot=directory.path_join(mode+"-game.txt")
		await create_game(config_path)
		check(not game._audio_settings_error.is_empty(),"existing "+mode+" config reports fallback")
		check(game._audio_levels=={"master":1.0,"music":1.0,"ambience":1.0,"sfx":1.0},"invalid config atomically uses unity defaults")
		game._command("audio_settings",{})
		var fallback_visible:=false
		for label in game.ui.find_children("*","Label",true,false):
			if label.visible and str(label.text)==game._audio_settings_error:fallback_visible=true
		check(fallback_visible,"existing invalid config error is visible")
		check(FileAccess.get_file_as_bytes(config_path)==original,"fallback never overwrites existing invalid config")
		check(not FileAccess.file_exists(slot),"config fallback never creates game save")

	await finish()

func finish() -> void:
	await destroy_game()
	await create_timer(0.15).timeout
	print("AUDIO_MAIN checks=",checks," failures=",failures," phase=",phase," directory=",directory)
	quit(1 if failures else 0)
