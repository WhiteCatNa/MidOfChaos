extends "test_night_watch.gd"
## Leave the entire first year to the original overnight events. Verify
## old discoveries from disk independently of any telescope visit.

func recorded()->Array:
	var flags:=[]
	for row:Dictionary in game.bridge.night_watch().pages:
		flags.append(row.recorded)
	return flags

func scenario()->void:
	ui=game.ui
	if not await go("home","home"):return
	if not check(walk(place("bed")).kind==6,"sleep in the same bed"):return
	var first:=[-1,-1,-1,-1]
	var previous:=[false,false,false,false]
	var messages:=["天上有个没见过的灯。","一块亮的东西砸进畦里。","有人从屋顶飞过去。","石猫头鹰立在堤上。"]
	for day:int in range(1,1110):
		if not check(game.bridge.interact_player().kind=="sleep","at bed"):return
		if not check(game.bridge.sleep_preview(0).valid and game.bridge.sleep(0).ok,"rest"):return
		var s:=snap()
		if not check(s.day==day and s.minute==330.0 and s.scene_key=="home","next morning"):return
		var logs:Array=game.bridge.pop_toasts()
		var now:=recorded()
		for i:int in 4:
			if not previous[i] and now[i]:
				if not check(messages[i] in logs and first[i]==-1,"overnight event "+str(i)):return
				first[i]=day
				print("OVERNIGHT ",day," ",s.clock," page=",i," ",messages[i])
			if not check(now[i]==(first[i]>=0),"discovery sticks"):return
		previous=now
		if day in [97,1086]:
			game.bridge.set_save_path(data.path_join("first-%d.txt"%day))
			if not check(game.bridge.save_game().ok,"keep overnight save"):return
	# Default layout and population. An RNG change deserves a fresh timeline.
	check(first==[97,1086,434,553],"known overnight schedule")
	for day:int in [97,1086]:
		game.bridge.set_save_path(data.path_join("first-%d.txt"%day))
		if not check(game.bridge.load_game().ok and snap().day==day,"real saved morning"):return
		game._refresh()
		var basket:Array=snap().inventory
		await key(KEY_Y)
		lens=ui._lookout
		if not check(lens!=null and ui.modal_kind()=="night_watch","open after loading"):return
		for i:int in 4:
			await key(KEY_1+i)
			if first[i]<=day:
				if not check(lens.stage==lens.Mode.MEMORY and not lens._new,"remember prior event"):return
				check(not game.bridge.begin_night_watch(i).ok,"no second reward")
				await key(KEY_E)
				await key(KEY_P)
				await key(KEY_RIGHT)
				check(lens._line.text==lens.ENDINGS[i],"read to the end")
			else:
				check(lens.stage==lens.Mode.BOOK,"unseen at this date")
		await key(KEY_Y)
		check(snap().day==day and snap().inventory==basket and shard()==int(day>=1086),"viewing is free")
