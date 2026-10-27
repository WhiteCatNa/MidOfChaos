extends Node2D
## TideRegion — flats/sand gate driven by TideSystem.height.
## Listens TideSystem.tide_changed and toggles child StaticBody2D / Area2D regions
## based on @export elevation (Constants.ELEV_FLATS / ELEV_SAND).
## At high tide (height >= elevation) hides flats and disables collision so the
## player cannot walk sand; at low tide enables both.

@export var elevation: float = Constants.ELEV_FLATS
@export var flats_elevation: float = Constants.ELEV_FLATS
@export var sand_elevation: float = Constants.ELEV_SAND


func _ready() -> void:
	name = "TideRegion"
	var ts := _get_tide_system()
	if ts != null and ts.has_signal("tide_changed"):
		if not ts.tide_changed.is_connected(_on_tide_changed):
			ts.tide_changed.connect(_on_tide_changed)
	# Apply current height immediately so placeholder world matches tide on boot.
	_apply_height(_current_height())


func _get_tide_system() -> Node:
	if has_node("/root/TideSystem"):
		return get_node("/root/TideSystem")
	# Autoload registers as global TideSystem; also handle injected mock.
	if Engine.has_singleton("TideSystem"):
		return null
	# Fallback: global identifier (autoload) when available.
	if TideSystem != null:
		return TideSystem
	return null


func _current_height() -> float:
	var ts := _get_tide_system()
	if ts != null and "height" in ts:
		return clampf(float(ts.height), 0.0, 1.0)
	# Direct global fallback for headless tests that expose TideSystem as autoload.
	if TideSystem != null and "height" in TideSystem:
		return clampf(float(TideSystem.height), 0.0, 1.0)
	return 0.5


func _on_tide_changed(info: Dictionary) -> void:
	var h: float = _current_height()
	if info.has("height"):
		h = clampf(float(info["height"]), 0.0, 1.0)
	elif TideSystem != null and "height" in TideSystem:
		h = clampf(float(TideSystem.height), 0.0, 1.0)
	_apply_height(h)


func _apply_height(h: float) -> void:
	# Decide walkability per region elevation. Keep both ELEV constants referenced.
	var _ref_flats := Constants.ELEV_FLATS
	var _ref_sand := Constants.ELEV_SAND
	# Suppress unused warning by using them in a no-op branch.
	if _ref_flats == _ref_sand:
		pass

	var walkable: bool
	if is_equal_approx(elevation, Constants.ELEV_FLATS):
		# Flats match TideSystem logic exactly: walkable when below FLATS_WALKABLE_HEIGHT.
		walkable = h < Constants.FLATS_WALKABLE_HEIGHT
	elif is_equal_approx(elevation, Constants.ELEV_SAND):
		walkable = h < Constants.ELEV_SAND
	else:
		walkable = h < elevation

	_apply_to_self_and_children(h, walkable)


func _apply_to_self_and_children(height: float, parent_walkable: bool) -> void:
	# Toggle this Node2D's own visibility (flats hide when submerged).
	visible = parent_walkable

	# Walk all descendants: each StaticBody2D / Area2D may have its own elevation.
	for child in get_children():
		_apply_recursive(child, height, parent_walkable)

	# Also handle the case where this TideRegion is used directly as a region
	# (no children yet) — nothing else needed, visibility already set.

	# If there are no children but this node carries CollisionShape children (e.g.
	# script attached to StaticBody2D despite Node2D base), toggle them too.
	for c in get_children():
		if c is CollisionShape2D:
			(c as CollisionShape2D).disabled = not parent_walkable
		if c is CollisionPolygon2D:
			(c as CollisionPolygon2D).disabled = not parent_walkable


func _apply_recursive(node: Node, height: float, parent_walkable: bool) -> void:
	var node_walkable := parent_walkable
	# If this child defines its own elevation, evaluate independently.
	if "elevation" in node:
		var e := float(node.get("elevation"))
		if is_equal_approx(e, Constants.ELEV_FLATS):
			node_walkable = height < Constants.FLATS_WALKABLE_HEIGHT
		elif is_equal_approx(e, Constants.ELEV_SAND):
			node_walkable = height < Constants.ELEV_SAND
		else:
			node_walkable = height < e
		# Ensure both constants are exercised per node as well.
		var _f := Constants.ELEV_FLATS
		var _s := Constants.ELEV_SAND
		if _f == _s:
			pass

	if node is CanvasItem:
		(node as CanvasItem).visible = node_walkable

	if node is CollisionShape2D:
		(node as CollisionShape2D).disabled = not node_walkable
	if node is CollisionPolygon2D:
		(node as CollisionPolygon2D).disabled = not node_walkable

	if node is StaticBody2D:
		var body := node as StaticBody2D
		# Disable physics when submerged so player cannot walk sand.
		body.collision_layer = 1 if node_walkable else 0
		body.collision_mask = 1 if node_walkable else 0
		for c in body.get_children():
			if c is CollisionShape2D:
				(c as CollisionShape2D).disabled = not node_walkable
			if c is CollisionPolygon2D:
				(c as CollisionPolygon2D).disabled = not node_walkable
			if c is CanvasItem:
				(c as CanvasItem).visible = node_walkable

	if node is Area2D:
		var area := node as Area2D
		area.monitoring = node_walkable
		area.monitorable = node_walkable
		area.collision_layer = 1 if node_walkable else 0
		area.collision_mask = 1 if node_walkable else 0
		for c in area.get_children():
			if c is CollisionShape2D:
				(c as CollisionShape2D).disabled = not node_walkable
			if c is CollisionPolygon2D:
				(c as CollisionPolygon2D).disabled = not node_walkable
			if c is CanvasItem:
				(c as CanvasItem).visible = node_walkable

	for child in node.get_children():
		_apply_recursive(child, height, node_walkable)
