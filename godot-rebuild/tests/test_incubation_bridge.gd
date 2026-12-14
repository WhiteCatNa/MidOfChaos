extends SceneTree
## Real Bridge stage regression. The first loop starts a new game and uses only
## public movement/actions. Explicit Core-authored legal old-save cases follow.
## No Main/UI/window/PCK claim. All writes use unique, isolated test slots.
var b: Object
var checks := {"normal":0,"fixtures":0}
var section := "normal"
var failures: Array[String] = []
var output := ""
var fixture_dir := ""
var current_slot := ""
var serial_counter := 0
var normal_complete := false
var defaults: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> bool:
	checks[section] += 1
	if not ok:
		failures.append(section+": "+label)
		printerr("INCUBATION_BRIDGE_FAIL ",section," ",label)
	return ok
func state() -> String:
	return JSON.stringify(b.snapshot())

# The selection epoch is a transient handle. Check it independently and
# compare all persistent fields without editing the Bridge's shared cache.
func saved_herd() -> Dictionary:
	var result: Dictionary = b.husbandry_data().duplicate(true)
	var generation: int = result.epoch
	for animal: Dictionary in result.animals:
		check(animal.epoch == generation, "every animal has a fresh selection handle")
		animal.erase("epoch")
	result.erase("epoch")
	return result

func persistent_state(for_save := false) -> String:
	var snapshot: Dictionary = b.snapshot()
	var values := {}
	for key in ["day","minute","money","player","inventory","hp","stamina","hotbar","shipping_count","scene_key","husbandry"]:
		values[key] = snapshot[key]
	if for_save: values.husbandry = saved_herd()
	return JSON.stringify(values)
func serialized(label: String) -> String:
	serial_counter += 1
	var path := output.path_join("%04d-%s.txt" % [serial_counter,label])
	b.set_save_path(path)
	check(b.save_game().ok,"serialize isolated "+label)
	var text := FileAccess.get_file_as_string(path)
	b.set_save_path(current_slot)
	return text
func checkpoint(label: String) -> bool:
	serial_counter += 1
	current_slot = output.path_join("checkpoint-%04d-%s.txt" % [serial_counter,label])
	b.set_save_path(current_slot)
	return check(b.save_game().ok,"actual checkpoint "+label)
func restore() -> bool:
	b.set_save_path(current_slot)
	return check(b.load_game().ok,"restore own legal saved state")
func walk(goal: Vector2) -> bool:
	var route: Array = b.path_to(goal)
	if not check(not route.is_empty(),"actual route "+str(goal)):
		return false
	for target in route:
		var reached := false
		for i in range(400):
			if b.snapshot().player.distance_to(target)<0.05:
				reached = true
				break
			b.move_towards(target,0.025)
			b.tick(0.025)
		if not check(reached,"actual waypoint reached"):
			return false
	b.move(Vector2.ZERO,0.025)
	return check(b.snapshot().player.distance_to(goal)<0.1,"actual action point reached")
func place(key: String) -> Vector2:
	for row in b.snapshot().places:
		if row.key==key:
			return row.pos
	check(false,"missing actual landmark "+key)
	return Vector2(-1,-1)
func enter(key: String) -> bool:
	if not walk(place(key)):
		return false
	return check(b.interact().ok and b.snapshot().scene_key==key,"enter actual "+key)
func leave() -> bool:
	if not walk(Vector2(80,88)):
		return false
	return check(b.interact().ok and b.snapshot().scene_key=="overworld","leave actual room")
func overnight_return(area: String) -> bool:
	if not leave() or not enter("home") or not walk(place("bed")):
		return false
	check(b.interact().kind=="sleep","actual bed offers sleep")
	var day: int = b.snapshot().day
	check(b.sleep(0).ok and b.snapshot().day==day+1,"real bed advances one day")
	return leave() and enter(area)
func row(index: int) -> Dictionary:
	# Visible rows can be sparse when the rest of the flock is grazing.
	for animal: Dictionary in b.husbandry_data().animals:
		if animal.index == index and animal.area == b.snapshot().scene_key:
			check(true, "actual animal index exists")
			return animal
	check(false, "missing animal %d in %s" % [index, b.snapshot().scene_key])
	return {}
func capability(index: int, care: bool, collect: bool) -> void:
	var a := row(index)
	check(a.has("can_care") and a.has("can_collect"),"stage capability fields exist")
	check(a.get("can_care",not care)==care and a.get("can_collect",not collect)==collect,"capabilities match actual stage")
func inspect_and_pet(index: int, label: String) -> void:
	capability(index,false,false)
	var a := row(index)
	check(b.query_at(a.pos).verb=="查看","egg Query offers only inspection")
	for command in ["inspect","pet"]:
		if not restore() or not walk(row(index).pos):
			return
		var before_bytes := serialized(label+"-"+command+"-before")
		var before := state()
		var source_sha := FileAccess.get_sha256(current_slot)
		var result: Dictionary = b.interact() if command=="inspect" else b.pet_animal(index)
		if command=="inspect":
			check(result.ok and result.get("action")=="inspect_incubation" and not str(result.message).is_empty(),"E returns actual incubation information")
		else:
			check(not result.ok,"egg pet command refuses")
		check(state()==before,"stage command preserves full projected state")
		check(serialized(label+"-"+command+"-after")==before_bytes,"stage command preserves all serialized fields")
		check(FileAccess.get_sha256(current_slot)==source_sha,"source slot is unchanged")
func newborn(index: int, kind: int, pos: Vector2) -> void:
	var a := row(index)
	check(a.kind==kind and a.pos==pos and a.index==index,"hatch preserves kind, index and home position")
	check(not a.incubating and a.incubate_days==defaults.incubate_days,"real countdown reaches hatch")
	for key in ["mood","fed","petted","outside","produce_ready"]:
		check(a[key]==defaults[key],"hatch uses production newborn default "+key)
	capability(index,true,false)
func normal_loop() -> void:
	print("INCUBATION_SECTION normal_public_commands_no_injection")
	b.new_game(20261106)
	if not enter("coop"):
		return
	var chicken: Dictionary = {}
	for a in b.husbandry_data().animals:
		if a.kind==0:
			chicken = a
	if not check(not chicken.is_empty(),"real initial chicken exists") or not walk(chicken.pos):
		return
	check(b.interact().ok,"collect initial actual egg")
	var egg_selected := false
	for i in range(b.snapshot().inventory.size()):
		var item: Dictionary = b.snapshot().inventory[i]
		if item.id==chicken.product_id and item.count>0:
			egg_selected = b.swap_slot(i).ok
			break
	check(egg_selected,"select actual collected egg")
	var incubator := Vector2.ZERO
	for facility in b.husbandry_data().facilities:
		if facility.key=="incubator":
			incubator = facility.pos
	if not walk(incubator):
		return
	var count: int = b.husbandry_data().animals.size()
	var result: Dictionary = b.interact()
	check(result.ok and result.action=="incubate" and b.husbandry_data().animals.size()==count+1,"actual incubator creates one entity")
	var index := count
	var egg := row(index)
	check(egg.incubating and egg.incubate_days==2,"actual two-day egg")
	if not walk(egg.pos) or not checkpoint("normal-incubating"):
		return
	inspect_and_pet(index,"normal-egg")
	if not restore() or not walk(Vector2(80,88)):
		return
	var before_egg := JSON.stringify(row(index))
	var inventory := JSON.stringify(b.snapshot().inventory)
	check(b.let_out_animals().ok,"adult mixed herd can pasture at actual door")
	check(JSON.stringify(row(index))==before_egg,"mixed pasture does not alter egg")
	check(JSON.stringify(b.snapshot().inventory)==inventory,"mixed pasture consumes no extra items")
	if not restore() or not overnight_return("coop"):
		return
	check(row(index).incubating and row(index).incubate_days==1,"one real overnight leaves one day")
	if not checkpoint("one-day-left"):
		return
	var before_load := persistent_state(true)
	var epoch: int = b.husbandry_data().epoch
	check(b.load_game().ok and persistent_state(true) == before_load, "mid-incubation save/load preserves timer and gameplay")
	check(b.husbandry_data().epoch != epoch, "loading invalidates past animal selections")
	if not overnight_return("coop"):
		return
	newborn(index,int(egg.kind),egg.pos)
	if not walk(row(index).pos):
		return
	result = b.interact()
	check(result.ok and result.action=="care" and row(index).fed and row(index).petted,"hatch-day normal care works")
	var after_care := persistent_state()
	check(not b.pet_animal(index).ok and persistent_state()==after_care,"adult same-day duplicate guard remains")
	if not overnight_return("coop") or not walk(row(index).pos):
		return
	check(row(index).produce_ready,"new legitimate care creates next-day product")
	capability(index,true,true)
	result = b.interact()
	check(result.ok and result.action=="collect" and not row(index).produce_ready,"actual post-hatch product collected")
	capability(index,true,false)
	normal_complete = true
func fixture_cases(cases: Array) -> void:
	section = "fixtures"
	print("INCUBATION_SECTION explicit_legal_core_save_fixtures")
	for c in cases:
		current_slot = fixture_dir.path_join(c.file)
		if not check(FileAccess.get_sha256(current_slot)==c.sha256,"legal fixture hash "+c.name) or not restore():
			continue
		var index: int = c.index
		var original := row(index)
		for key in ["kind","incubating","incubate_days","fed","petted","outside","produce_ready","mood"]:
			check(original[key]==c.expected[key],"legal Load preserves raw "+key)
		if c.mode=="adult":
			capability(index,true,true)
			continue
		if not walk(original.pos):
			continue
		inspect_and_pet(index,c.name)
		if c.mode=="only_egg":
			if not restore() or not walk(Vector2(80,88)):
				continue
			var before := serialized(c.name+"-pasture-before")
			check(not b.let_out_animals().ok,"only incubating flock cannot pasture")
			check(serialized(c.name+"-pasture-after")==before,"only-egg pasture preserves complete persisted state")
			continue
		if not restore() or not overnight_return(c.area):
			continue
		newborn(index,int(original.kind),original.pos)
		if not overnight_return(c.area):
			continue
		check(not row(index).produce_ready,"old incubation care gives no product without post-hatch care")
		check(FileAccess.get_sha256(current_slot)==c.sha256,"old fixture bytes remain unchanged")
func run() -> void:
	output = OS.get_environment("MOC_INCUBATION_TEST_DIR")
	fixture_dir = OS.get_environment("MOC_INCUBATION_FIXTURE_DIR")
	if output.is_empty() or not output.is_absolute_path() or fixture_dir.is_empty() or not fixture_dir.is_absolute_path():
		quit(2)
		return
	output = output.path_join("incubation-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		quit(2)
		return
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(fixture_dir.path_join("manifest.json")))
	if not check(manifest is Dictionary,"explicit fixture manifest readable"):
		quit(2)
		return
	defaults = manifest.newborn_default
	check(manifest.cases.size()==24,"all explicit stage and adult controls present")
	b = ClassDB.instantiate("TideGameBridge")
	if not check(b!=null,"real extension loads"):
		quit(2)
		return
	normal_loop()
	check(normal_complete,"normal complete public-command loop executed")
	fixture_cases(manifest.cases)
	var data := {"scope":"real Bridge normal commands plus explicit legal Core fixtures; no UI/window/PCK","checks":checks,"failures":failures.size(),"errors":failures,"normal_complete":normal_complete,"output_dir":output}
	var f := FileAccess.open(output.path_join("result.json"),FileAccess.WRITE)
	if f==null:
		quit(2)
		return
	f.store_string(JSON.stringify(data,"  ")+"\n")
	f.close()
	print("INCUBATION_BRIDGE_RESULT ",JSON.stringify(data))
	b = null
	quit(0 if failures.is_empty() else 1)
