extends "test_night_watch.gd"
## Every item comes from the initial bag, trees and livestock. Sleep until
## winter, find older pages out of order, collect a deferred shard at home.
func used()->int:
	var occupied:=0
	for row:Dictionary in snap().inventory:
		if row.count>0:occupied+=1
	return occupied

func claim()->void:
	if not await go("home","home"):return
	if not check(snap().get("journal_desk") is Vector2 and snap().get("pending_meteor_icon") is int,"parcel is visible at home"):return
	await observe("full-room")
	var desk:=walk(snap().journal_desk)
	if not check(desk.kind==8 and desk.title=="棱镜碎片","journal shows the item's actual name"):return
	await observe("full-desk")
	var denied:Dictionary=game.bridge.interact_player()
	if not check(not denied.ok and "棱镜碎片" in denied.message and used()==24 and shard()==0,"still full"):return
	if not check(game.bridge.save_game().ok and game.bridge.load_game().ok and game.bridge.night_watch().pending_shard,"held through reload"):return
	game._refresh()
	if not await back():return
	walk(place("shipping"))
	game.bridge.select_hotbar(3)
	await key(KEY_B)
	if not check(ui.modal_kind()=="shipping_book","make room at the bin"):return
	await key(KEY_END)
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	if not check(used()==23 and shard()==0 and snap().shipping_count==2,"one real stack moved"):return
	if not await go("home","home"):return
	if not check(walk(desk.pos).title=="棱镜碎片","still available"):return
	await key(KEY_E)
	if not check(used()==24 and shard()==1 and not game.bridge.night_watch().pending_shard,"pick up from the desk"):return
	check(snap().prompt.title=="外婆的手账" and not snap().has("pending_meteor_icon"),"back to the book")
	await observe("collected")
	await key(KEY_E)
	if not check(ui.modal_kind()=="journal" and shard()==1,"repeated E opens the book"):return
	await key(KEY_Y)
	lens=ui._lookout
	await key(KEY_2)
	check(lens.stage==lens.Mode.MEMORY and not lens._new and "竹筐满" not in lens._action.text,"old claim message gone")
	await key(KEY_Y)
	if ui.modal_kind()=="journal":await key(KEY_ESCAPE)
	check(game.bridge.save_game().ok and game.bridge.load_game().ok and shard()==1,"shard persisted once")

func scenario()->void:
	ui=game.ui
	if not await gather_harvest():return
	if not check(used()==24 and shard()==0,"all 24 slots filled through normal work"):return
	if not await go("home","home"):return
	if not check(walk(place("bed")).kind==6,"bed"):return
	for i:int in 84:
		if not check(game.bridge.interact_player().kind=="sleep" and game.bridge.sleep_preview(0).valid and game.bridge.sleep(0).ok,"night "+str(i)):return
		game.bridge.pop_toasts()
	game._refresh()
	if not await back():return
	if not check(snap().day==84 and used()==24,"missed spring, summer and autumn"):return
	if not await arrival(3):return
	await key(KEY_F)
	await key(KEY_E)
	var old:int=lens.clue.token
	check(lens.clue.step==1,"partly finished")
	# Synthetic focus notifications exercise the same cancellation path.
	game._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not ui.is_modal_open() and game.bridge.watch_bearing(old,1,1).code=="stale","focus lost")
	game._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await key(KEY_Y)
	lens=ui._lookout
	if not check(lens and lens.stage==lens.Mode.LOOK and lens.clue.step==0,"can start again"):return
	var t:float=snap().minute
	for i:int in [2,0,3,1]:
		await key(KEY_1+i)
		if lens.stage==lens.Mode.BOOK:await key(KEY_E)
		if not check(lens.stage==lens.Mode.LOOK and lens.page==i,"missed season remains open"):return
		for j:int in 3:
			await key(KEY_F)
			if not check(lens.bearing==ROUTES[i][j] and lens.clue.step==j,"find it together"):return
			await key(KEY_E)
		if not check(lens.stage==lens.Mode.MEMORY and lens._new and snap().minute==t,"caught up "+str(i)):return
		check(lens.source.pending_shard==(i==1) and used()==24 and shard()==0,"only meteor held over")
	check("棱镜碎片" in lens._action.text and "手账" in lens._action.text,"where to claim")
	await observe("full-sky")
	await key(KEY_Y)
	await key(KEY_E)
	if not check(not snap().sitting,"stand"):return
	await claim()
