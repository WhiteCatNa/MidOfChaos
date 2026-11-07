extends SceneTree
var bridge: Object
var failures := 0
var checks := 0
var steps := 0
var save_path := ""
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		printerr("SLEEP_PREVIEW_FAIL: ", message)
	return value

func fingerprint() -> String:
	return JSON.stringify(bridge.snapshot())

func place(key: String) -> Vector2:
	for p: Dictionary in bridge.snapshot().get("places", []):
		if str(p.get("key", "")) == key:
			return p.get("pos", Vector2.ZERO)
	check(false, "missing place " + key)
	return Vector2.ZERO

func walk_to(goal: Vector2) -> bool:
	var route: Array = bridge.path_to(goal)
	if not check(not route.is_empty(), "walk route exists to " + str(goal)):
		return false
	for target: Vector2 in route:
		for _i in range(200):
			var position: Vector2 = bridge.snapshot().get("player", Vector2.ZERO)
			var delta: Vector2 = target - position
			if delta.length() < 0.8:
				break
			var duration := minf(0.02, delta.length() / 48.0)
			bridge.move(delta, duration)
			bridge.tick(duration)
			steps += 1
	return check(Vector2(bridge.snapshot().get("player", Vector2.ZERO)).distance_to(goal) < 12, "walk reached target")

func at_bed() -> bool:
	if str(bridge.snapshot().get("scene_key", "")) != "home":
		if not walk_to(place("home")):
			return false
		var entered: Dictionary = bridge.interact()
		if not check(bool(entered.get("ok", false)) and str(bridge.snapshot().get("scene_key", "")) == "home", "entered home"):
			return false
	if not walk_to(place("bed")):
		return false
	var opened: Dictionary = bridge.interact()
	return check(str(opened.get("kind", "")) == "sleep", "bed uses production sleep interaction")

func preview(kind: int, precise: bool) -> Dictionary:
	var before := fingerprint()
	var data: Dictionary = bridge.sleep_preview(kind)
	check(bool(data.get("ok", false)) and bool(data.get("valid", false)), "valid bedside preview")
	check(int(data.get("sleep_kind", -1)) == kind, "sleep kind is preserved")
	check(not str(data.get("opportunity_text", "")).is_empty(), "one main opportunity is present")
	check(data.get("opportunity_text") is String and data.get("preparation_text") is String, "text fields have stable types")
	for key in ["wake_year", "wake_day", "wake_minute", "days_ahead"]:
		check(data.has(key) == precise, "wake field visibility: " + key)
	for _i in range(3):
		var repeated: Dictionary = bridge.sleep_preview(kind)
		if data != repeated:
			printerr("PREVIEW_DIFFERENCE first=", data, " repeated=", repeated)
		check(data == repeated, "repeat preview remains stable")
	check(before == fingerprint(), "preview does not mutate world snapshot")
	return data

func run() -> void:
	bridge=ClassDB.instantiate("TideGameBridge")
	if not check(bridge != null,"real extension loaded"):
		quit(1);return
	var dir:=OS.get_environment("MOC_FARM_TEST_DIR")
	if not dir.is_absolute_path():quit(2);return
	DirAccess.make_dir_recursive_absolute(dir)
	save_path=dir.path_join("farm-slot.txt")
	bridge.set_save_path(save_path)
	bridge.new_game(1107)
	var farm: Array=bridge.snapshot().get("farm",[])
	if not walk_to(farm[0].pos):finish();return
	check(bridge.interact().get("kind","")=="farm_action","normal hoe")
	var seed_slot:=-1
	var inventory: Array=bridge.snapshot().inventory
	for i in range(inventory.size()):
		if str(inventory[i].name)=="青菜籽" and int(inventory[i].count)>0:seed_slot=i;break
	check(seed_slot>=0,"new-game greens seeds")
	if seed_slot<0:finish();return
	check(bool(bridge.swap_slot(seed_slot).get("ok",false)),"select real seed")
	bridge.interact();bridge.interact()
	var tile: Dictionary=bridge.snapshot().farm[0]
	check(int(tile.crop)==1 and bool(tile.watered),"actual planting and watering")
	if not at_bed():finish();return
	var before:=fingerprint()
	var a: Dictionary=bridge.sleep_preview(0)
	var b: Dictionary=bridge.sleep_preview(1)
	check(str(a.get("opportunity_id",""))=="farm:0:1","dawn responds to planted greens")
	check(str(b.get("opportunity_id",""))=="farm:0:1","low tide responds to planted greens")
	check(str(a.get("opportunity_text","")).contains("青菜"),"actual crop name")
	check(not b.has("wake_day") and not b.has("wake_minute"),"unknown tide hidden")
	check(before==fingerprint(),"preview keeps actual state")
	finish()
func finish() -> void:
	print("SLEEP_FARM_BRIDGE checks=%d steps=%d failures=%d" % [checks,steps,failures])
	bridge=null
	quit(1 if failures>0 else 0)
