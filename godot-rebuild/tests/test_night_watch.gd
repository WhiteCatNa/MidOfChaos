extends "coast_journey.gd"
## Four seasons through public actions. No synthetic calendar, weather,
## event, location, season flags, inventory or seed selection.
const ROUTES := [[1,5,3],[2,4,6],[7,0,4],[5,1,0]]
var ui:CanvasLayer
var solved:=0
var lens:Control
var _old_token:=0

func shard()->int:
	var n:=0
	for row:Dictionary in snap().inventory:
		if row.name=="棱镜碎片":n+=row.count
	return n

func observe(_name:String)->void:
	await process_frame

func inspect_layout()->void:
	if not is_instance_valid(lens):return
	var shown:Array=[]
	for child:Node in lens.get_children():
		if child is Label and child.visible:
			var font:Font=child.get_theme_font("font")
			var width:=font.get_string_size(child.text,HORIZONTAL_ALIGNMENT_LEFT,-1,child.get_theme_font_size("font_size")).x
			check(width<=child.size.x,"text fits "+child.text+" "+str(width)+" / "+str(child.size.x))
	for b:Button in lens._buttons:
		if not b.visible:continue
		var area:=b.get_global_rect()
		var font:Font=b.get_theme_font("font")
		var width:=font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
		check(width<=b.size.x-6,"action fits "+b.text)
		check(root.get_visible_rect().encloses(area) and not area.intersects(lens._plate.get_global_rect()),"on screen "+b.text)
		for prev:Button in shown:
			check(not prev.get_global_rect().intersects(area),"separate controls "+prev.text+" and "+b.text)
		shown.append(b)
	check(not ui._notice.visible,"notice stays outside the telescope")
	for i:int in 8:
		check(lens._pick(Vector2(lens.BEARINGS[i])*4.+Vector2(2,2))==i,"point "+str(i))

func pick(idx:int)->void:
	var point:Vector2=lens._plate.get_global_transform()*(Vector2(lens.BEARINGS[idx])*4.+Vector2(2,2))
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	root.push_input(motion,true)
	for down:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=point
		e.global_position=point
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
		await process_frame

func arrival(index:int)->bool:
	if index==0:
		var book:Dictionary=game.bridge.night_watch()
		check(not book.at_seat and not book.evening and book.day==0 and book.pages[0].season_open,"first spring")
		for entry:Dictionary in book.pages:check(not entry.recorded,"blank")
		for k:int in [0,1,-1,0x100000000]:
			check(not game.bridge.begin_night_watch(k).ok,"cannot claim remotely")
		await key(KEY_J)
		if not check(ui.modal_kind()=="journal" and ui._book_night.visible,"journal entrance"):return false
		await observe("book")
		await click(ui._book_night)
	else:
		await key(KEY_Y)
	if not check(ui.modal_kind()=="night_watch","open field guide"):return false
	lens=ui._lookout
	if not check(lens.stage==lens.Mode.BOOK and lens.page==index,"starts on this season"):return false
	await observe("guide%d"%index)
	inspect_layout()
	if index==0:
		await key(KEY_4)
		check(not lens.source.pages[3].season_open and not game.bridge.begin_night_watch(3).ok,"not winter")
		await observe("locked")
		await key(KEY_ENTER)
		check(lens.page==0,"back to spring")
		await key(KEY_ESCAPE)
		if not check(ui.modal_kind()=="journal","return to the same journal"):return false
		await key(KEY_Y)
		lens=ui._lookout
		await key(KEY_TAB)
		check(root.gui_get_focus_owner()==lens._tabs[0],"tab to first season")
		await key(KEY_1)
	await key(KEY_E)
	if not check(not ui.is_modal_open() and not game.route.is_empty(),"normal navigation"):return false
	for step:int in 350:
		if game.route.is_empty():break
		game._physics_process(.05)
	game._refresh()
	if not check(snap().prompt.kind==9 and not snap().sitting and game.route.is_empty(),"stand at the dike"):return false
	if index==0:
		await key(KEY_E)
		if not check(snap().sitting and "Y" in ui._prompt_text.text and "V" in ui._prompt_text.text,"both hints"):return false
		await key(KEY_Y)
		lens=ui._lookout
		check(lens.stage==lens.Mode.BOOK and not game.bridge.begin_night_watch(0).ok,"daytime")
		await key(KEY_E)
		if not check(not ui.is_modal_open() and snap().sitting,"still on the dike"):return false
		await key(KEY_E)
	for i:int in 600:
		if snap().minute>=1137.:break
		for j:int in 10:game.bridge.tick(.05)
	game._refresh()
	if not check(snap().minute<1140. and not game.bridge.night_watch().evening,"evening boundary"):return false
	await key(KEY_E)
	if not check(snap().sitting and not game.bridge.begin_night_watch(index).ok,"sit before seven"):return false
	for i:int in 110:
		if snap().minute>=1140.:break
		game.bridge.tick(.05)
	game._refresh()
	if not check(snap().sitting and snap().minute>=1140 and game.bridge.night_watch().evening,"after seven"):return false
	if index==0:await observe("dusk")
	await key(KEY_Y)
	lens=ui._lookout
	return check(lens and lens.stage==lens.Mode.LOOK and lens.page==index,"ready for "+str(index))

func question(index:int)->bool:
	var start:=snap()
	var before:=shard()
	var sounds:AudioStreamPlayer=lens._echo
	check(sounds.bus==&"SFX" and sounds._voices.size()==7,"normal effects bus")
	for tone:AudioStream in sounds._voices:
		check(tone is AudioStreamWAV and tone.get_length()>.5 and tone.get_length()<1.6 and tone.loop_mode==AudioStreamWAV.LOOP_DISABLED,"one shot audio")
	var begin:Dictionary=lens.clue
	if not check(begin.step==0 and begin.token>_old_token,"new session"):return false
	if index==0:
		check(not game.bridge.begin_night_watch(1).ok,"future page refused")
		check(game.bridge.watch_bearing(begin.token,0,0).code=="miss","unauthorized page preserves current visit")
		await key(KEY_ESCAPE)
		await key(KEY_ENTER)
		if not check(lens.stage==lens.Mode.LOOK and lens.clue.token!=begin.token,"session restored"):return false
		_old_token=begin.token
		check(game.bridge.watch_bearing(_old_token,0,1).code=="stale","stale click")
		await key(KEY_E)
		if not check(lens._miss and lens.clue.step==0,"wrong tree no reset"):return false
		await observe("miss")
		await click(lens._guide)
		check(lens.bearing==1 and lens._directed,"optional help")
		await key(KEY_P)
		var paused:int=lens._last
		for j:int in 20:
			lens._process(.1)
			game._physics_process(.05)
		check(lens._last==paused and lens._static,"quiet view")
		await key(KEY_P)
	for j:int in 3:
		var aim:int=ROUTES[index][j]
		if not check(lens.clue.step==j and lens.clue.hint==aim and lens.clue.page==index,"line "+str(j)):return false
		var token:int=lens.clue.token
		check(game.bridge.watch_bearing(token,j,0x100000000+aim).code=="stale","invalid bearing")
		check(game.bridge.watch_bearing(token,j-1,aim).code=="stale","old step")
		check(game.bridge.watch_bearing(token,j+1,aim).code=="stale","no skip")
		await observe("page%d-%d"%[index,j])
		inspect_layout()
		if index==1 or (index+j)%3==2:
			await pick(aim)
		elif index==3:
			await key(KEY_F)
			check(lens.bearing==aim,"directed")
			await click(lens._primary)
		else:
			for n:int in 8:
				if lens.bearing==aim:break
				await key(KEY_RIGHT)
			await key(KEY_ENTER)
		if not check(game.bridge.watch_bearing(token,j,aim).code=="stale","no double tap"):return false
		if j<2:
			if not check(lens.stage==lens.Mode.LOOK and lens.clue.step==j+1,"advance only once"):return false
			check(not game.bridge.night_watch().pages[index].recorded and shard()==before,"nothing until all three")
		check(sounds.stream==sounds._voices[j],"three glass notes in order")
		_old_token=token
	if not check(lens.stage==lens.Mode.MEMORY and lens._new,"first sighting"):return false
	var after:=snap()
	check(after.day==start.day and after.minute==start.minute and after.money==start.money and after.player==start.player and after.sitting,"still, free")
	check(shard()==before+int(index==1),"only the meteor yields a shard")
	if index==1:check("棱镜碎片" in lens._action.text,"same name as in basket")
	check(game.bridge.night_watch().pages[index].recorded,"recorded")
	check(not game.bridge.begin_night_watch(index).ok,"cannot repeat")
	await key(KEY_P)
	if not lens._static:await key(KEY_P)
	await observe("night%d"%index)
	inspect_layout()
	check(lens._last==lens.Scene.PORTRAIT[index],"reduced motion shows the event")
	await key(KEY_RIGHT)
	check(lens._beat==2 and lens._line.text==lens.ENDINGS[index],"still epilogue")
	await observe("post%d"%index)
	inspect_layout()
	await click(lens._turn)
	check(lens._beat==0 and lens._line.text==lens.OPENING[index],"still opening")
	inspect_layout()
	await key(KEY_LEFT)
	check(lens._beat==2 and lens._last==lens.SHOTS[index][2],"step back")
	await key(KEY_E)
	check(not lens._static and lens.stage==lens.Mode.MEMORY and snap().inventory==after.inventory,"replay grants nothing")
	for i:int in 12:
		if not lens._allow_sound:break
		for j:int in 10:lens._process(.1)
	check(not lens._allow_sound and sounds.stream==sounds._voices[3+index],"sighting responds once")
	for i:int in 125:lens._process(.1)
	check(not lens._allow_sound,"loop does not rearm")
	await key(KEY_Y)
	if not check(not ui.is_modal_open() and snap().sitting,"close on dike"):return false
	await key(KEY_E)
	if not check(not snap().sitting,"get up"):return false
	if not check(game.bridge.save_game().ok and game.bridge.load_game().ok,"save and resume"):return false
	game._refresh()
	if not check(game.bridge.watch_bearing(_old_token,2,0).code=="stale","resume drops visits"):return false
	await key(KEY_Y)
	lens=ui._lookout
	if not check(lens and lens.stage==lens.Mode.MEMORY and lens.page==index and not lens._new,"keep sighting"):return false
	check(snap().inventory==after.inventory and not game.bridge.begin_night_watch(index).ok,"no duplicate on resume")
	await key(KEY_ESCAPE)
	print("SIGHTING ",index," ",after.clock," day=",after.day," shards=",shard())
	return true

func scenario()->void:
	ui=game.ui
	for i:int in 4:
		while snap().day<28*i:
			if not await night():return
		if not check(snap().day==28*i,"season opens"):return
		if not await arrival(i):return
		if not await question(i):return
		solved+=1
	check(solved==4 and snap().day==84,"four seasons by winter one")
	await key(KEY_Y)
	lens=ui._lookout
	for i:int in 4:
		await key(KEY_1+i)
		check(lens.stage==lens.Mode.MEMORY and lens.page==i and lens.source.pages[i].recorded,"recall "+str(i))
	await key(KEY_Y)
	check(not ui.is_modal_open(),"home from memories")
