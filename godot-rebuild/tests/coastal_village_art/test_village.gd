extends SceneTree
var failures := 0
var checks := 0
var draws := 0
class Probe extends Node2D:
	var tree: SceneTree
	var art = preload("res://Art.gd").new()
	var valid := PackedVector2Array([Vector2(-20,-20),Vector2(20,-20),Vector2(20,20),Vector2(-20,20)])
	var small := PackedVector2Array([Vector2(-8,-5),Vector2(8,-5),Vector2(8,5),Vector2(-8,5)])
	var notch := PackedVector2Array([Vector2(-20,-20),Vector2(20,-20),Vector2(20,20),Vector2(1,20),Vector2(1,0),Vector2(-1,0),Vector2(-1,20),Vector2(-20,20)])
	func _draw() -> void:
		var p := Vector2.ZERO
		tree.check(art._village_harbor_allowed(p,valid,[],true),"valid")
		tree.check(not art._village_harbor_allowed(p,valid,[],false),"missing mask")
		tree.check(not art._village_harbor_allowed(p,small,[],true),"small site")
		tree.check(not art._village_harbor_allowed(p,notch,[],true),"concave notch")
		tree.check(not art._village_harbor_allowed(p,valid,[Rect2(-1,-1,2,2)],true),"excluded")
		tree.check(not art._village_harbor_allowed(p,valid,["invalid"],true),"invalid mask entry")
		for variant: Array in [[valid,[],true],[valid,[],false],[small,[],true],[notch,[],true],[valid,[Rect2(-1,-1,2,2)],true]]:
			art.draw_village_harbor_work(self,p,variant[0],variant[1],variant[2])
		art.draw_village_stone_paving(self,[PackedVector2Array([Vector2(-15,15),Vector2(15,15)]),PackedVector2Array()])
		tree.draws += 1
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("VILLAGE_FAIL ", label)
func _initialize() -> void:
	var node := Probe.new()
	node.tree = self
	root.add_child.call_deferred(node)
	call_deferred("finish")
func finish() -> void:
	await process_frame
	await process_frame
	print("VILLAGE checks=",checks," failures=",failures," draws=",draws)
	quit(1 if failures or draws != 1 else 0)
