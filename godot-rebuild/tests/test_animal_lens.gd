extends "coast_journey.gd"
## The notebook and camera use the real viewport events. No player save,
## real album, file manager, window focus request or calendar skip.
const Prints = preload("res://AnimalPrints.gd")
const Lens = preload("res://AnimalLens.gd")
var ui: CanvasLayer
var normal: Camera2D
var near: Dictionary
var store: RefCounted

func pristine(old:Dictionary) -> bool:
	var now:=snap()
	for field:String in ["player","scene_key","day","minute","inventory","money","husbandry","hotbar"]:
		if not check(now.get(field)==old.get(field),"unchanged "+field): return false
	return true

func finder() -> bool:
	return check(game._framing and game._animal_lens!=null and game.world_view._through_lens and not ui._root.visible and not ui._photo_guide.visible and root.get_camera_2d()!=normal,"dedicated live camera")

func restored() -> bool:
	return check(not game._framing and game._animal_lens==null and not game.world_view._through_lens and ui._root.visible and root.get_camera_2d()==normal,"normal camera restored")

func exposure_clock(lens:Control) -> void:
	# Advance only the visual clock through its ordinary up-to-0.1 s steps.
	for i:int in 400:
		if lens.held(): return
		game._process(.05)
	check(false,"wait for a pose terminates")

func keyboard() -> void:
	var before:=snap()
	await key(KEY_G)
	if not check(ui.modal_kind()=="animal_album" and ui._animal_album.direct,"G anywhere"): return
	var book: Control=ui._animal_album
	check(book._kind==0 and book._moment==0 and book._again.disabled,"no phantom subject")
	check(book.store.total()==0 and not ui._notice.visible and not DirAccess.dir_exists_absolute(store.folder),"empty, no status spill, read only")
	for i:int in 10:
		for j:int in 4:
			check(book._kind==Prints.ORDER[i] and book._moment==j,"flock and tabs")
			check("画样" in book._caption.text and book._image.texture.get_size()==Vector2(180,120),"labelled illustration")
			await key(KEY_DOWN)
		await key(KEY_RIGHT)
	await key(KEY_Z)
	check(book._shade.visible and book._image.texture==book._full.texture,"enlarge")
	await key(KEY_ESCAPE)
	check(not book._shade.visible and ui.modal_kind()=="animal_album","escape first shrinks")
	await key(KEY_V)
	check(not game._framing and ui.modal_kind()=="animal_album","no remote portrait")
	await key(KEY_G)
	check(not ui.is_modal_open(),"return to play")
	await key(KEY_V)
	check(game._framing and game._animal_lens==null and ui._photo_guide.visible and root.get_camera_2d()==normal,"ordinary landscape mode")
	await key(KEY_G)
	check(game._framing and not ui.is_modal_open(),"finder keeps input")
	await key(KEY_ESCAPE)
	restored()
	pristine(before)

func first() -> bool:
	walk(place("coop"))
	await key(KEY_H)
	if not check(ui.modal_kind()=="animals" and ui._animal_photo.disabled and not ui._animal_browse.disabled,"gate before release"):return false
	await key(KEY_V)
	check(not game._framing and ui.modal_kind()=="animals","no nearby subject at gate")
	await click(ui._animal_browse)
	if not check(ui.modal_kind()=="animal_album" and not ui._animal_album.direct,"album mouse entrance"):return false
	await click(ui._animal_album._back)
	if not check(ui.modal_kind()=="animals","return to book"):return false
	await click(ui._animal_release)
	await key(KEY_H)
	for a:Dictionary in snap().husbandry.animals:
		if a.kind==5: near=a
	if not check(not near.is_empty() and walk(near.pos).kind==35,"first void hen"):return false
	await key(KEY_H)
	if not check(ui._animal_selected.get("kind")==5 and not ui._animal_photo.disabled,"autopick"):return false
	var before:=snap()
	await key(KEY_V)
	if not finder():return false
	var lens:Control=game._animal_lens
	check(lens._call.disabled and not lens._wait.disabled,"call unavailable before care")
	await key(KEY_SPACE)
	check(lens._next==-1 and lens._stage._acknowledging<0.,"no invented reaction")
	await key(KEY_F)
	exposure_clock(lens)
	check(lens.held() and Prints.moment(lens.pose())==0,"detail without reaction time")
	var stopped:float=game.world_view._time
	var face:int=lens.pose()
	for i:int in 60:
		game._physics_process(.05)
		game._process(.05)
	check(lens.pose()==face and game.world_view._time==stopped,"frozen pose and visual time")
	await key(KEY_L)
	check(not lens._plate.visible and not lens._backing.visible,"plain exposure")
	await click(lens._lighting)
	check(lens._plate.visible and lens._backing.visible,"light button")
	for i:int in 5:await key(KEY_MINUS)
	check(lens._z==0 and lens._out.disabled,"minimum")
	for i:int in 5:await key(KEY_EQUAL)
	check(lens._z==3 and lens._in.disabled,"maximum")
	await key(KEY_R)
	check(lens._pan==Vector2.ZERO,"center")
	for i:int in 6:await key(KEY_RIGHT)
	check(lens._pan.x>0 and lens._arrows[Vector2.RIGHT].disabled,"pan limit")
	await key(KEY_P)
	check(not lens.held(),"resume")
	await key(KEY_ESCAPE)
	if not restored():return false
	if not check(ui.modal_kind()=="animals" and ui._animal_selected.get("kind")==5,"same individual on return"):return false
	pristine(before)
	check(not DirAccess.dir_exists_absolute(store.folder),"cancellation never writes")
	return true

func friend() -> void:
	await click(ui._animal_pet)
	var before:=snap()
	await click(ui._animal_photo)
	if not finder(): return
	var lens:Control=game._animal_lens
	check(not lens._call.disabled,"recognition after first pat")
	await key(KEY_SPACE)
	exposure_clock(lens)
	check(lens.held() and lens.pose()==Prints.Pose.HAPPY,"automatic hold on response")
	await key(KEY_F)
	exposure_clock(lens)
	check(lens.held() and Prints.moment(lens.pose())==0 and lens._stage.affection(near)<0. and lens._stage._acknowledging<0.,"a natural gesture, not the end of a pat")
	await key(KEY_TAB)
	check(root.gui_get_focus_owner()==lens._buttons[0],"tab wraps to return")
	await key(KEY_ENTER)
	if not restored():return
	check(ui.modal_kind()=="animals" and not DirAccess.dir_exists_absolute(store.folder),"activating Back with Enter is not a shutter press")
	pristine(before)
	await key(KEY_G)
	var album:Control=ui._animal_album
	if not check(ui.modal_kind()=="animal_album" and album._kind==5 and not album._again.disabled,"album follows individual"):return
	await key(KEY_RIGHT)
	check(album._again.disabled,"next species unavailable")
	await key(KEY_LEFT)
	await key(KEY_V)
	if not finder():return
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	restored()
	check(not game._window_focused and not game._shutter_pending,"focus loss cancels")
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	pristine(before)
	check(not DirAccess.dir_exists_absolute(store.folder),"no cancelled print")

func night_book() -> void:
	if not await go("barn","barn"):return
	for i:int in 3200:
		if snap().minute>=1260.:break
		for j:int in 10:game.bridge.tick(.05)
	game._refresh()
	if not check(snap().minute>=1260. and snap().husbandry.animals.size()==5,"back in barn after nine"):return
	for a:Dictionary in snap().husbandry.animals:
		if not check(walk(a.pos).kind==35,"come close"):return
		for i:int in 15:game.world_view.advance_time(.05)
		var stage:RefCounted=game.world_view._herd_stage
		check(stage.feet(a)==a.pos.snapped(Vector2(.5,.5)) and Prints.moment(stage.pose(a,0.))==2,"sleeping animals stay on straw")
		await key(KEY_H)
		await key(KEY_V)
		if not finder():return
		var lens:Control=game._animal_lens
		check(lens._night and lens._call.disabled and lens._wait.disabled,"no night call")
		await key(KEY_SPACE)
		await key(KEY_F)
		check(2==Prints.moment(lens.pose()) and lens._next==-1,"do not rouse sleepers")
		await key(KEY_V)
		if not restored():return
		await key(KEY_H)

func scenario()->void:
	ui=game.ui
	normal=game.camera
	store=Prints.new(game._photo_dir())
	for w:int in [960,1024,1280,1365,1366,1441,1680,1920,2560,3840]:
		for h:int in [540,600,720,768,900,1080,1281,2160]:
			var size:=Vector2i(w,h)
			var frame:=Lens.aperture(size)
			check(Rect2i(Vector2i.ZERO,size).encloses(frame) and 2*frame.size.x==3*frame.size.y,"exact 3:2 crop")
			check(((frame.position*2+frame.size)-size).length_squared()<=2,"center within half a pixel")
	await keyboard()
	if failures or not await first():return
	await friend()
	if failures:return
	await night_book()
