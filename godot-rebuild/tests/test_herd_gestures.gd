extends "coast_journey.gd"
## The route uses normal input and save/load. Only the visual clock is
## stepped separately so a slow test machine cannot miss a 160 ms pose.
const Frames = preload("res://HerdFrames.gd")
const Pose = Frames.Pose
var view: Node
var stage: RefCounted

func advance(t: float) -> void:
	var n:=ceili(t*60.)
	for i: int in n: view.advance_time(t/n)

func focused() -> Dictionary:
	var data: Dictionary = snap().husbandry
	for a: Dictionary in data.animals:
		if a.index==data.focused_index and a.area_id==data.focused_area: return a
	return {}

func tickling(row: Dictionary, portrait: Control=null) -> void:
	check(stage.affection(row)==0.,"one genuine first response for "+row.name)
	check(stage.pose(row,view._time)==Pose.REACH,"leans towards the hand")
	advance(.42)
	check(stage.pose(row,view._time)==Pose.HAPPY,"eyes close gently")
	if portrait:
		portrait._process(.42)
		check(portrait._motion==Pose.HAPPY and portrait._sitter==stage.frames.texture(row.kind,Pose.HAPPY),"closeup smiles with the animal")
	for other: Dictionary in snap().husbandry.animals:
		if row.index==other.index and row.area_id==other.area_id: continue
		check(stage.affection(other)<0.,"neighbours ignore another animal's care")
	game._refresh()
	check(absf(stage.affection(row)-.42)<.001,"snapshot does not repeat the trigger")
	advance(1.26)
	if portrait:
		portrait._process(1.26)
		check(portrait._motion!=Pose.HAPPY,"no frozen smile")
	check(stage.affection(row)<0.,"returns to the day's routine")

func sidestep(row: Dictionary) -> void:
	var last: Vector2 = row.pos
	var seen := {}
	var duration := 0.
	var offset := 0.
	for i: int in 34:
		advance(.02)
		var here: Vector2 = stage.feet(row)
		var pose: int = stage.pose(row,view._time)
		seen[pose]=true
		if pose in [Pose.LEFT,Pose.RIGHT]: duration+=.02
		check(here.distance_to(last)<=.5001 and here.y==row.pos.y,"subtile step without teleport")
		check(here==here.snapped(Vector2(.5,.5)),"feet on pixel grid")
		offset = maxf(offset,here.distance_to(row.pos))
		last=here
	check(seen.has(Pose.LEFT) and seen.has(Pose.RIGHT) and duration>.24,"alternating feet while making room")
	check(offset>=6. and offset<=10.5,"a small step, never leaves reach")
	check(stage.pose(row,view._time) not in [Pose.LEFT,Pose.RIGHT],"stop walking when stationary")
	check(focused()==row and row.actual_pos==row.pos,"no changes to Core")

func scenario() -> void:
	if not await go("coop","coop"): return
	view = game.world_view
	stage = view._herd_stage
	game.set_process(false)
	advance(.8)
	var keeper: Dictionary = snap().husbandry.animals[4]
	walk(keeper.pos)
	if not check(focused()==keeper,"walk to void chicken"): return
	sidestep(keeper)
	await key(KEY_H)
	var ui: CanvasLayer=game.ui
	if not check(ui.modal_kind()=="animals" and ui._animal_selected.get("kind")==keeper.kind,"open H on the same chicken"): return
	var picture: Control = ui._pasture_book._painting
	picture.set_process(false)
	await click(ui._animal_pet)
	if not check(focused().petted and focused().can_collect,"separate pet and pickup"): return
	tickling(focused(),picture)
	check("只差" in ui._pasture_book._tip.text or "喂它" in ui._pasture_book._tip.text,"the book states what remains")
	await click(ui._animal_care)
	check(stage.affection(keeper)<0. and not focused().can_collect,"collection after petting gives no second response")
	check(picture._motion!=Pose.HAPPY,"no second smile after collecting")
	await key(KEY_ESCAPE)
	game._refresh()
	if not check(game.bridge.save_game().ok and game.bridge.load_game().ok,"save and return to the flock"): return
	game._refresh()
	check(stage.affection(focused())<0.,"no replay on load")
	advance(.8)
	await key(KEY_E)
	check(stage.affection(keeper)<0.,"inspecting a cared animal never replays the pat")
	var hen: Dictionary=snap().husbandry.animals[0]
	walk(hen.pos)
	advance(.8)
	if not check(focused()==hen and hen.can_collect,"a fresh hen"): return
	await key(KEY_E)
	tickling(focused())
	if not await back() or not await go("barn","barn"): return
	var dino: Dictionary=snap().husbandry.animals[4]
	walk(dino.pos)
	advance(.8)
	if not check(focused()==dino and not dino.petted,"the other house has its own slot 4"): return
	await key(KEY_E)
	tickling(focused())
	walk(Vector2(114,84))
	for block: int in 1100:
		if snap().minute>=1260.: break
		for tick: int in 8: game.bridge.tick(.05)
	game._refresh()
	advance(1.)
	if not check(snap().minute>=1260.,"past nine in the evening"): return
	for a: Dictionary in snap().husbandry.animals:
		var seen := {}
		for step: int in 48:
			advance(.1)
			seen[stage.pose(a,view._time)]=true
		check(seen.size()==2 and seen.has(Pose.NAP) and seen.has(Pose.DEEP),"quiet sleeping "+a.name)
	print("REST ",snap().clock," ",snap().scene_key)
