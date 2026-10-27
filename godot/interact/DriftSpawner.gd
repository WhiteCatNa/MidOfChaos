extends Node2D
## DriftSpawner — Godot 4.7. Spawns 3-8 drift ColorRects on sand (y 168..184)
## when TideSystem.flats_opened. Seed from GameClock.day. Common/rare grades.
## Pick up via interact -> Inventory.add_item. Does not respawn on SaveManager.load_game.

class DriftPickup extends Interactable:
	var item_id: String = "driftwood"
	var is_rare: bool = false

	func _do_interact(_player_node: Node) -> String:
		# Prefer /root/Inventory mock (headless test) then autoload global.
		var added := false
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			var root: Window = tree.root
			if root != null and root.has_node("/root/Inventory"):
				var n: Node = root.get_node("/root/Inventory")
				if n.has_method("add_item"):
					n.call("add_item", item_id, 1, is_rare)
					added = true
		if not added and typeof(Inventory) != TYPE_NIL and Inventory != null and Inventory.has_method("add_item"):
			Inventory.add_item(item_id, 1, is_rare)
		queue_free()
		return "拾起 %s" % item_id


var _just_restored: bool = false


func _ready() -> void:
	name = "DriftSpawner"
	_connect_signals()


func _connect_signals() -> void:
	var ts := _get_tide_system()
	if ts != null and ts.has_signal("flats_opened"):
		if not ts.flats_opened.is_connected(_on_flats_opened):
			ts.flats_opened.connect(_on_flats_opened)
	elif typeof(TideSystem) != TYPE_NIL and TideSystem != null and TideSystem.has_signal("flats_opened"):
		if not TideSystem.flats_opened.is_connected(_on_flats_opened):
			TideSystem.flats_opened.connect(_on_flats_opened)

	var sm := _get_save_manager()
	if sm != null and sm.has_signal("loaded"):
		if not sm.loaded.is_connected(_on_loaded):
			sm.loaded.connect(_on_loaded)
	elif typeof(SaveManager) != TYPE_NIL and SaveManager != null and SaveManager.has_signal("loaded"):
		if not SaveManager.loaded.is_connected(_on_loaded):
			SaveManager.loaded.connect(_on_loaded)


func _get_tide_system() -> Node:
	if has_node("/root/TideSystem"):
		return get_node("/root/TideSystem")
	if typeof(TideSystem) != TYPE_NIL and TideSystem != null:
		return TideSystem as Node
	return null


func _get_save_manager() -> Node:
	if has_node("/root/SaveManager"):
		return get_node("/root/SaveManager")
	if typeof(SaveManager) != TYPE_NIL and SaveManager != null:
		return SaveManager as Node
	return null


func _get_game_clock() -> Node:
	if has_node("/root/GameClock"):
		return get_node("/root/GameClock")
	if typeof(GameClock) != TYPE_NIL and GameClock != null:
		return GameClock as Node
	return null


func _on_loaded() -> void:
	_just_restored = true


func _on_flats_opened() -> void:
	if _just_restored:
		_just_restored = false
		return
	spawn_drift()


func spawn_drift() -> void:
	# Clear previous drifts (remove from tree immediately so get_children count is correct).
	for child in get_children():
		if is_instance_valid(child):
			remove_child(child)
			child.queue_free()

	var rng := RandomNumberGenerator.new()
	var day: int = 1
	var gc := _get_game_clock()
	if gc != null and "day" in gc:
		day = int(gc.get("day"))
	elif typeof(GameClock) != TYPE_NIL and GameClock != null and "day" in GameClock:
		day = int(GameClock.day)
	# Seed from GameClock.day per spec (mix with constant like C++ Mix)
	rng.seed = int(day * 131) ^ 0xD71F
	if rng.seed == 0:
		rng.seed = 0xD71F

	var n := rng.randi_range(3, 8)
	for i in range(n):
		var x := rng.randf_range(16.0, float(Constants.PIXEL_W) - 16.0)
		var y := rng.randf_range(168.0, 184.0)
		var is_rare := rng.randf() < 0.22
		var item_id := _pick_item_id(rng, is_rare)

		var pickup := DriftPickup.new()
		pickup.item_id = item_id
		pickup.is_rare = is_rare
		pickup.position = Vector2(x, y)
		pickup.name = "Drift%d" % i
		pickup.shoreline = true
		pickup.prompt = "拾起 %s" % item_id
		pickup.enabled = true

		var rect := ColorRect.new()
		rect.name = "Visual"
		rect.size = Vector2(10, 7) if is_rare else Vector2(8, 6)
		rect.position = Vector2(-rect.size.x * 0.5, -rect.size.y * 0.5)
		rect.color = _color_for_grade(is_rare, rng)
		rect.z_index = 1
		pickup.add_child(rect)

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size + Vector2(6, 6)
		col.shape = shape
		pickup.add_child(col)

		add_child(pickup)


func _pick_item_id(rng: RandomNumberGenerator, is_rare: bool) -> String:
	if not is_rare:
		var commons: Array[String] = ["driftwood", "bottle", "buoy", "plank"]
		return commons[rng.randi_range(0, commons.size() - 1)]
	else:
		var rares: Array[String] = ["foreign_shell", "diary_page", "seed_vial", "rare_specimen"]
		return rares[rng.randi_range(0, rares.size() - 1)]


func _color_for_grade(is_rare: bool, rng: RandomNumberGenerator) -> Color:
	if not is_rare:
		# Common driftwood/bottle — muted wood
		return Color(0.62, 0.55, 0.42, 1.0)
	else:
		# Rare — gold or pale shell blue, distinguish grades visually
		if rng.randf() < 0.5:
			return Color(0.88, 0.78, 0.42, 1.0)
		else:
			return Color(0.58, 0.72, 0.85, 1.0)
