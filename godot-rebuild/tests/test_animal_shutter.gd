extends "coast_journey.gd"
## Rendered integration test. Use the regular renderer with --audio-driver
## Dummy. All photos are written ONLY inside the fixture's private cache.
## Route, choices, sound pool and shutter use the same inputs as a player.
const Prints = preload("res://AnimalPrints.gd")
var ui: CanvasLayer
var normal: Camera2D
var sound: Node

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("test_animal_shutter.gd skipped, requires a window and GPU readback")
		quit()
		return
	root.unfocusable=true
	root.size=Vector2i(1280,720)
	# Let the operating system finish activating the startup application.
	# The test never requests focus.
	await create_timer(3.1).timeout
	await super.run()

func verify_window() -> void:
	if is_instance_valid(game) and game.is_inside_tree() and not game._window_focused:
		# A real focus loss cancels the shot by design (covered separately
		# by test_animal_lens). Do not continue with a different subject.
		printerr("SHUTTER_INTERRUPTED window lost focus during capture")
		quit(3)

func key_now(code:int) -> void:
	for down:bool in [true,false]:
		var ev:=InputEventKey.new()
		ev.keycode=code
		ev.physical_keycode=code
		ev.pressed=down
		root.push_input(ev,true)

func end_shutter() -> void:
	for n:int in 30:
		await process_frame
		if not game._shutter_pending:return

func interruptions() -> bool:
	await key(KEY_V)
	if not check(game._framing,"V before cancel"): return false
	var mark:int=sound._voice_play_seq
	key_now(KEY_ENTER)
	if not check(game._shutter_pending,"deferred exposure"): return false
	key_now(KEY_ESCAPE)
	await end_shutter()
	var orig:String=game.photo_directory_override
	if not check(not game._framing and not game._shutter_pending and ui.modal_kind()=="animals" and not DirAccess.dir_exists_absolute(orig),"escape before draw"): return false
	check(sound._voice_play_seq==mark,"no success sound after cancel")
	var blocked:=data.path_join("a-file")
	var blocker:=FileAccess.open(blocked,FileAccess.WRITE)
	if not check(blocker!=null,"create fixture"): return false
	blocker.store_string("untouched")
	blocker.close()
	game.photo_directory_override=blocked
	await key(KEY_V)
	mark=sound._voice_play_seq
	await key(KEY_ENTER)
	await end_shutter()
	game.photo_directory_override=orig
	check(sound._voice_play_seq==mark and FileAccess.get_file_as_string(blocked)=="untouched","no success sound or overwrite")
	return check(ui.modal_kind()=="animals" and not game._framing and "没有保存" in ui._animal_message.text,"return to book after failure")

func shot_tick() -> void:
	# Step the animation while waiting, keeping world time stationary.
	for i:int in 15:
		if game._animal_lens and not game._animal_lens.held():
			game.world_view.advance_time(1./30.)
			game._animal_lens.advance()
	await process_frame

func one(a:Dictionary,part:int) -> bool:
	var kind:int=a.kind
	var stem:="animal%d-%d"%[kind,part]
	if ui.modal_kind()=="animals" and not check(ui._animal_selected.kind==kind,"who"):return false
	var before:=snap()
	if kind%3==0 and ui.modal_kind()=="animals":
		await click(ui._animal_photo)
	else:await key(KEY_V)
	if not check(game._framing and game._animal_lens!=null and root.get_camera_2d()!=normal and game.world_view._through_lens,"active dedicated camera for "+stem):return false
	var lens:Control=game._animal_lens
	var initial:int=lens._z
	if part==0:
		if kind%2==1:await click(lens._wait)
		else:await key(KEY_F)
	elif part==1:
		if kind%2==0:await click(lens._call)
		else:await key(KEY_SPACE)
	elif part==2:
		if not check(lens._call.disabled and lens._wait.disabled,"sleep"):return false
		for i:int in 50:
			if Prints.moment(lens.pose())==part:break
			await shot_tick()
		await key(KEY_P)
	for n:int in 250:
		if not game._animal_lens or lens.held():break
		await shot_tick()
	if not check(game._animal_lens and lens.held() and Prints.moment(lens.pose())==part,"right timing "+stem+" window="+str(game._window_focused)+" active="+str(game._framing)):return false
	if part==1:
		await key(KEY_EQUAL)
		if kind!=5:await key(KEY_LEFT)
		await key(KEY_R)
	if not check(lens._z==(mini(initial+1,lens._max_z) if part==1 else initial),"zoom"):return false
	await process_frame
	await RenderingServer.frame_post_draw
	var hud:Image=root.get_texture().get_image()
	var preview:Image=lens.negative(hud)
	if not check(preview!=null,"save guide"):return false
	var pose:int=lens.pose()
	var frame_size:Vector2=lens._stage.frames.texture(kind,pose).get_size()
	var feet:Vector2=lens._stage.feet(lens.subject)
	var rect:=Rect2(feet-Vector2(.25,.5)*frame_size,frame_size*.5)
	var spot:Rect2=root.get_canvas_transform()*rect
	if not check(Rect2(lens.position+lens.PRINT.position*lens.scale,lens.PRINT.size*lens.scale).encloses(spot),"all native pixels framed "+stem):return false
	var mark:int=sound._voice_play_seq
	if kind%2==0:
		key_now(KEY_ENTER)
		key_now(KEY_ENTER)
	else:
		await click(lens._shoot)
	await end_shutter()
	if not check(ui.modal_kind()=="animal_album" and not game._framing and root.get_camera_2d()==normal and not game.world_view._through_lens,"save "+stem):return false
	var album: Control=ui._animal_album
	var bucket:Array=album.store.exposures(kind,part)
	if not check(bucket.size()==1 and album._kind==kind and album._moment==part and bucket[0].pose==pose,"one stamp"):return false
	var print_img:Image=album.store.image(bucket[0])
	if not check(print_img!=null and print_img.get_size()==preview.get_size(),"write print"):return false
	check(preview.get_data()==print_img.get_data(),"pixel match "+stem)
	var last:int=posmod(sound._voice_index-1,sound._voices.size())
	check(sound._voice_play_seq==mark+1 and sound._voice_events[last]=="herd_shutter","precisely one shutter sound "+stem)
	check(sound._voices[last].bus=="SFX" and sound._voices[last].stream==sound._streams.get("herd_shutter"),"normal effects bus")
	var after:=snap()
	if not check(before.day==after.day and before.minute==after.minute and before.player==after.player and before.money==after.money and before.husbandry==after.husbandry and before.inventory==after.inventory,"no cost, no passage of time"):return false
	if part==2:
		if not check(album._memory.text==album.NOTES[kind] and album.store.stamps(kind)==3,"grandmother's letter "+stem):return false
	if part==1 or part==2:
		await key(KEY_H)
		if not check(not ui.is_modal_open(),"close"):return false
	return true

func visit(a:Dictionary,at_night:bool) -> bool:
	var p:=walk(a.pos)
	if not check(p.kind==35 and p.index==a.index and p.animal_area==a.area_id,"reachable individual"):return false
	await key(KEY_H)
	if not check(ui.modal_kind()=="animals" and ui._animal_selected.get("kind")==a.kind,"H "+a.name):return false
	if not at_night:
		await click(ui._animal_pet)
		if not check(ui._animal_selected.get("petted")==true,"care "+a.name):return false
		if a.kind==0 and not await interruptions():return false
		if not await one(a,0):return false
		if not await one(a,1):return false
	elif not await one(a,2):return false
	return true

func scenario() -> void:
	ui=game.ui
	normal=game.camera
	sound=game._audio_director
	process_frame.connect(verify_window)
	if not check(game._session_started and sound!=null and game._window_focused,"start with active input"): return
	walk(place("coop"))
	await key(KEY_H)
	if not check(ui.modal_kind()=="animals" and not ui._animal_release.disabled,"ready"):return
	await click(ui._animal_release)
	await key(KEY_H)
	if not check(snap().husbandry.animals.size()==10,"ten"):return
	print("DAY ",snap().clock)
	for a:Dictionary in snap().husbandry.animals:
		if not await visit(a,false):return
	print("AFTER ",snap().clock)
	if not await go("barn","barn"):return
	await create_timer(.35).timeout
	for i:int in 3200:
		if snap().minute>=1260:break
		for j:int in 10:game.bridge.tick(.05)
	game._refresh()
	print("NIGHT ",snap().clock," barn ",snap().husbandry.animals.size())
	if not check(snap().minute>=1260 and snap().husbandry.animals.size()==5,"rejoined at night"):return
	for a:Dictionary in snap().husbandry.animals:
		if not await visit(a,true):return
	if not await go("interior_door","overworld"):return
	if not await go("coop","coop"):return
	await create_timer(.35).timeout
	for a:Dictionary in snap().husbandry.animals:
		if not await visit(a,true):return
	var store:=Prints.new(game._photo_dir())
	store.scan()
	check(store.total()==30,"all ten stories")
	await key(KEY_H)
	await key(KEY_G)
	if not check(ui.modal_kind()=="animal_album" and ui._animal_album.store.total()==30,"reopen all prints"):return
	await key(KEY_Z)
	check(ui._animal_album._shade.visible,"large view")
	await key(KEY_ESCAPE)
	await key(KEY_G)
	await key(KEY_H)
	check(not ui.is_modal_open() and not game._framing,"back in the coop")
	process_frame.disconnect(verify_window)
