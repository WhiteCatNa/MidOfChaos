extends "coast_journey.gd"
## Reproduce reading the letter at different times while Chen makes his
## rounds. Drive the original keyboard and pointer paths without setting XY.
func chen() -> Dictionary:
	for n: Dictionary in snap().npcs:
		if n.id==0: return n
	return {}

func scenario() -> void:
	var visits:=0
	var changed:=0
	var click_count:=0
	# The first walk from the dike to the slipway starts around 08:32.
	var starts := [360,368,374,445,485,490,495,500,505,510,512,515,518,521,524,527,530,533,536,539,542,545,548]
	for minute: int in starts:
		for hz: int in [20,30,60]:
			game.ui.close_modal()
			game._clear_route()
			game.bridge.new_game(20261106)
			for tick: int in (minute-360)*5: game.bridge.tick(.05)
			check(absf(snap().minute-minute)<.1,"start clock")
			game._refresh()
			var original:=chen()
			var label:="%d @ %d Hz" % [minute,hz]
			await key(KEY_T)
			if not check(game.ui.modal_kind()=="tide_notes" and game.ui._tide_actions[0].text=="去找老陈","letter action "+label): continue
			if hz==30: await key(KEY_R)
			for k: int in range(hz*3): game._physics_process(1./hz)
			if hz==20:
				await click(game.ui._tide_actions[0])
				click_count+=1
			else: await key(KEY_ENTER)
			check(not game.route.is_empty() and game._chart_resident.get("resident")==original.id,"route tracks Chen "+label)
			for step: int in range(hz*25):
				if game.route.is_empty() or game.ui.is_modal_open(): break
				game._physics_process(1./hz)
			var state:=snap()
			if not check(game.route.is_empty() and game._chart_resident.is_empty() and state.prompt.get("title")=="老陈","arrive near Chen "+label): continue
			if original.pos.distance_to(chen().pos)>5.: changed+=1
			check(state.player.distance_to(chen().pos)>=4.,"stopped beside Chen "+label)
			for frame: int in range(hz/2): game._physics_process(1./hz)
			await key(KEY_E)
			var dialog:Dictionary=game.ui._dialog
			if check(game.ui.modal_kind()=="dialog" and dialog.get("npc")==original.index and dialog.get("name")=="老陈","E still talks to Chen "+label):
				visits+=1
	check(visits==starts.size()*3 and click_count==starts.size() and changed>30,"all departure times including a moving target")
	print("TIDE_VISITS count=",visits," pointer=",click_count," moved=",changed)
