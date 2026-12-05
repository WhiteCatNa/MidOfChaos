extends SceneTree
## Actual public Bridge path; no Main/UI/window/PCK claim. All writes are isolated.
var b: Object
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FISHING_BRIDGE_FAIL ",label)
func walk(goal: Vector2) -> bool:
	var route: Array = b.path_to(goal)
	if route.is_empty():
		check(false,"public route exists")
		return false
	for point: Vector2 in route:
		var reached := false
		for i in range(500):
			if b.snapshot().player.distance_to(point)<.05:
				reached = true
				break
			b.move_towards(point,.025)
			b.tick(.025)
		if not reached:
			check(false,"public movement reaches point")
			return false
	b.move(Vector2.ZERO,.025)
	return true
func spot_standing(spot_id: String, fallback: Vector2) -> Vector2:
	var geom: Variant = b.snapshot().get("layout_geometry", {})
	if geom is Dictionary:
		for site: Variant in geom.get("fish_sites", []):
			if site is Dictionary and str(site.get("id", "")) == spot_id and site.get("standing") is Vector2:
				return site.get("standing") as Vector2
	return fallback

func other_supported_spots() -> void:
	b.new_game(20261106)
	for entry in [[spot_standing("fish_river", Vector2(230,180)),1],[spot_standing("fish_lake", Vector2(292,328)),2]]:
		if not walk(entry[0]): return
		check(b.query_at(b.snapshot().player).index==entry[1],"canonical visible spot index")
		var begun: Dictionary = b.fishing_begin(entry[1])
		check(bool(begun.get("ok",false)) and begun.get("state") is Dictionary and begun.state.spot_index==entry[1],"public River/Lake cast begins")
		if bool(begun.get("ok",false)): check(b.fishing_cancel(begun.session_id).ok,"cancel supported water cast")
	var entrance := Vector2.ZERO
	for place: Dictionary in b.snapshot().places:
		if place.key=="mine": entrance=place.pos
	if not walk(entrance): return
	check(b.interact().ok and b.snapshot().scene_key=="mine","public entry to Town Mine")
	if not walk(Vector2(40,80)): return
	var mine: Dictionary = b.interact()
	check(mine.ok and mine.kind=="fishing" and mine.state.spot_index==3,"public Town Mine cast begins")
	if mine.ok: check(b.fishing_cancel(mine.session_id).ok,"mine cast cancels without reward")
func run() -> void:
	var output := OS.get_environment("MOC_FISHING_TEST_DIR")
	if not output.is_absolute_path():
		printerr("Set isolated absolute MOC_FISHING_TEST_DIR")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	b = ClassDB.instantiate("TideGameBridge")
	b.new_game(123)
	check(b.fishing_data().active==false,"idle data is available")
	if not walk(spot_standing("fish_ocean", Vector2(104,150))):
		b = null
		quit(1)
		return
	var before: Dictionary = b.snapshot()
	var begun: Dictionary = b.interact()
	var begun_ok: bool = begun.get("ok") is bool and begun.get("ok") == true and str(begun.get("kind",""))=="fishing" and str(begun.get("code",""))=="active" and begun.get("state") is Dictionary
	check(begun_ok,"real interact begins fishing")
	if not begun_ok:
		printerr(begun)
		b = null
		quit(1)
		return
	check(begun.state.get("bait_policy_label","")=="从快捷栏选饵；无饵也可","UTF-8 bait policy label")
	var token: int = begun.session_id
	check(before.stamina-b.snapshot().stamina==8,"one entry cost")
	check(not begun.state.has("fish_id") and not begun.state.has("fish_name"),"active species remains hidden")
	var file := FileAccess.open(output.path_join("actual-active-dto.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(begun,"  "));file.close()
	var frozen := JSON.stringify(b.snapshot())
	check(b.fishing_step(token+1,0,.05).code=="stale_session","wrong token rejected")
	check(b.fishing_step(token,2,.05).code=="invalid_argument","invalid axis rejected")
	check(b.fishing_step(token,0,NAN).code=="invalid_argument","NaN rejected")
	check(JSON.stringify(b.snapshot())==frozen,"invalid inputs preserve complete snapshot")
	check(b.swap_slot(1).code=="busy","consumptive command is blocked")
	b.move(Vector2(1,0),.05);b.tick(.05)
	check(JSON.stringify(b.snapshot())==frozen,"ordinary movement/tick cannot bypass fishing")
	var minute: float = b.snapshot().minute
	check(b.fishing_step(token,0,.05).ok,"valid fish frame")
	check(abs((b.snapshot().minute-minute)-.2)<.001,"one Core world tick per fish frame")
	check(b.fishing_pause(token).ok,"pause cast")
	frozen=JSON.stringify(b.snapshot())
	check(b.fishing_step(token,1,.05).code=="paused","paused step reports pause")
	check(JSON.stringify(b.snapshot())==frozen,"pause freezes fish and clock")
	var slot := output.path_join("active.txt")
	b.set_save_path(slot);check(b.save_game().ok,"save frozen cast")
	var saved: Dictionary = b.fishing_data()
	file=FileAccess.open(output.path_join("invalid.txt"),FileAccess.WRITE);file.store_string("invalid");file.close()
	b.set_save_path(output.path_join("invalid.txt"));check(not b.load_game().ok,"bad load rejected")
	check(b.fishing_data()==saved,"failed load preserves cast token epoch and progress")
	b.set_save_path(slot);var loaded: Dictionary = b.load_game()
	check(loaded.ok and loaded.fishing_result.code=="restored","successful load explicitly restores cast")
	var restored: Dictionary = b.fishing_data()
	check(restored.session_id!=token and restored.epoch!=saved.epoch,"load replaces token/epoch")
	check(restored.paused and abs(restored.progress-saved.progress)<.00001,"restored progress is frozen")
	check(b.fishing_confirm(token).code=="stale_session","old token cannot act on restored cast")
	var serialized := FileAccess.get_file_as_string(slot)
	var future := serialized.replace("CHAOjian 12","CHAOjian 13").replace("CHAOjian 11","CHAOjian 12")
	file=FileAccess.open(output.path_join("future.txt"),FileAccess.WRITE);file.store_string(future);file.close()
	b.set_save_path(output.path_join("future.txt"));frozen=JSON.stringify(b.snapshot())
	check(not b.load_game().ok,"future writer rejected while cast paused")
	check(JSON.stringify(b.snapshot())==frozen,"future-writer rejection preserves full live cast")
	b.set_save_path(slot)
	token=int(restored.session_id);check(b.fishing_resume(token).ok,"resume restored cast")
	var result: Dictionary = {}
	var steps := 0
	while b.fishing_data().active and steps<4000:
		var state: Dictionary = b.fishing_data()
		var gap: float = state.fish_center-state.bar_center
		var axis := 0 if abs(gap)<.02 else (1 if gap>0 else -1)
		result=b.fishing_step(token,axis,1.0/60.0)
		steps+=1
	check(result.get("code")=="caught" and result.ok,"real tracking earns caught result")
	check(result.awards.size()>0 and result.xp_delta==10,"typed concrete awards and existing ordinary XP")
	for award: Dictionary in result.awards:
		check(award.quality_name==["普通","银星","金星","砗磲星"][int(award.quality)],"award quality label matches existing inventory vocabulary")
	file=FileAccess.open(output.path_join("actual-terminal-dto.json"),FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
	frozen=JSON.stringify(b.snapshot())
	check(b.fishing_confirm(token).replayed,"terminal replay is marked")
	check(JSON.stringify(b.snapshot())==frozen,"terminal replay does not reward or tick twice")
	# Exhaust initial bait through actual catches; no injection or new supply rule.
	for attempt in range(5):
		var next: Dictionary = b.fishing_begin(0)
		check(next.ok,"next normal cast begins")
		if not next.ok: break
		token=int(next.session_id)
		var limit := 0
		while b.fishing_data().active and limit<4000:
			var current: Dictionary = b.fishing_data()
			var gap: float = current.fish_center-current.bar_center
			result=b.fishing_step(token,0 if abs(gap)<.02 else (1 if gap>0 else -1),1.0/60.0)
			limit+=1
		check(result.code=="caught","initial bait consumed only by real caught transactions")
	check(b.fishing_data().bait_count==0 and b.fishing_data().bait_name=="鱼饵" and b.fishing_data().prepared_bait_name=="无饵","terminal keeps last choice and next cast previews no bait")
	var no_bait: Dictionary = b.fishing_begin(0)
	check(no_bait.ok and no_bait.state.bait_id==0,"no bait is a legal cast")
	file=FileAccess.open(output.path_join("actual-no-bait-dto.json"),FileAccess.WRITE);file.store_string(JSON.stringify(no_bait,"  "));file.close()
	token=int(no_bait.session_id)
	check(b.fishing_cancel(token).code=="cancelled","optional-bait cast cancels explicitly")
	b.new_game(456);check(b.fishing_confirm(token).code=="stale_session","new game invalidates cast token")
	other_supported_spots()
	var lines := serialized.split("\n")
	var changed := 0
	for i in range(lines.size()):
		if lines[i].begins_with("state9b "):
			var fields := lines[i].split(" ")
			fields[5]="1.25";lines[i]=" ".join(fields);changed+=1
	check(changed==1,"exact own saved progress record located")
	file=FileAccess.open(output.path_join("legacy-terminal.txt"),FileAccess.WRITE);file.store_string("\n".join(lines));file.close()
	b.set_save_path(output.path_join("legacy-terminal.txt"));var recovered: Dictionary = b.load_game()
	check(recovered.ok and recovered.code=="recovery_cancelled","invalid saved activity cancels explicitly")
	check(not recovered.fishing.active and recovered.fishing_result.awards.is_empty() and recovered.fishing_result.bait_cost==0 and recovered.fishing_result.xp_delta==0,"recovery cancellation grants and charges nothing")
	print("FISHING_BRIDGE_RESULT checks=",checks," failures=",failures," real_tracking_steps=",steps)
	b = null
	quit(0 if failures==0 else 1)
