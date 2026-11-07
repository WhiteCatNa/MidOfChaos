extends SceneTree
## Headless state/reader check only: no window, capture, or directional-motion claim.
const View = preload("res://WorldView.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("PASTURE_MOTION_FAIL ",label)
func state(pos: Vector2, epoch: int = 1, scene: String = "coop") -> Dictionary:
	return {"scene_key":scene,"seed":20261106,"season":0,"husbandry":{"animals":[{"kind":0,"area_id":0,"index":0,"epoch":epoch,"pos":pos,"actual_pos":pos}]}}
func run() -> void:
	var view := View.new()
	root.add_child(view)
	var s := state(Vector2(48,48))
	var key: String = view._animal_key(s,s.husbandry.animals[0])
	view.update_state(s,0.1)
	check(not view._animal_moving.has(key),"first observation starts idle")
	view.update_state(s,0.1)
	check(not view._animal_moving.has(key),"unchanged position stays idle")
	var moved := state(Vector2(49,48))
	view.update_state(moved,0.1)
	check(view._animal_moving.has(key),"changed derived position reports movement")
	view.update_state(moved,0.1)
	check(not view._animal_moving.has(key),"stopped position returns idle")
	var replacement := state(Vector2(60,48),2)
	view.update_state(replacement,0.1)
	check(view._animal_moving.is_empty(),"new save epoch starts idle")
	var new_scene := state(Vector2(150,320),2,"overworld")
	view.update_state(new_scene,0.1)
	check(view._animal_moving.is_empty(),"scene transition does not claim walking")
	check(view._art.chicken_motion_frame("idle",0) != null,"idle texture available")
	check(view._art.chicken_motion_frame("walk",3) != null,"walk texture available")
	view.queue_free()
	await process_frame
	print("PASTURE_MOTION_RESULT checks=",checks," failures=",failures)
	quit(0 if failures == 0 else 1)
