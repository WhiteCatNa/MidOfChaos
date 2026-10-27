class_name Interactable
extends Area2D
## Base class for 《潮间带》 interact spots. Godot 4 only.
## - @export prompt:String shown to player
## - enabled flag disables interaction/monitoring
## - shoreline spots are gated by TideSystem.flats_walkable
## - use body_entered.connect in _ready

@export var prompt: String = "互动"
@export var enabled: bool = true:
	set(v):
		enabled = v
		if is_inside_tree():
			_update_tide_gating()
@export var shoreline: bool = false:
	set(v):
		shoreline = v
		if is_inside_tree():
			_update_tide_gating()

# Compatibility alias for checkers that look for is_shoreline
var is_shoreline: bool:
	get:
		return shoreline
	set(v):
		shoreline = v

var _player_in_range: bool = false
var _player: Node = null


func _ready() -> void:
	# Godot 4 signal connect
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_update_tide_gating()
	var ts := _get_tide_system()
	if ts != null:
		if ts.has_signal("tide_changed"):
			if not ts.tide_changed.is_connected(_on_tide_changed):
				ts.tide_changed.connect(_on_tide_changed)
		if ts.has_signal("flats_opened"):
			if not ts.flats_opened.is_connected(_on_flats_changed):
				ts.flats_opened.connect(_on_flats_changed)
		if ts.has_signal("flats_closed"):
			if not ts.flats_closed.is_connected(_on_flats_changed):
				ts.flats_closed.connect(_on_flats_changed)


func _get_tide_system() -> Node:
	if has_node("/root/TideSystem"):
		return get_node("/root/TideSystem")
	# Autoload is also available as global identifier TideSystem
	if typeof(TideSystem) != TYPE_NIL and TideSystem != null:
		return TideSystem as Node
	return null


func _is_walkable() -> bool:
	if not shoreline:
		return true
	# Shoreline spots require flats_walkable
	var ts := _get_tide_system()
	if ts != null and "flats_walkable" in ts:
		return bool(ts.get("flats_walkable"))
	if typeof(TideSystem) != TYPE_NIL and TideSystem != null and "flats_walkable" in TideSystem:
		return bool(TideSystem.flats_walkable)
	# No tide system available -> permissive for headless tests without mock
	return true


func _tide_block_message() -> String:
	var ts := _get_tide_system()
	if ts != null and ts.has_method("tide_hint"):
		return str(ts.call("tide_hint"))
	if typeof(TideSystem) != TYPE_NIL and TideSystem != null and TideSystem.has_method("tide_hint"):
		return str(TideSystem.tide_hint())
	return "滩涂还泡在水里"


func _update_tide_gating() -> void:
	var walkable := _is_walkable()
	var active := enabled and walkable
	# Disable Area2D monitoring when either flag blocks interaction
	monitoring = active
	monitorable = active
	# For editor visibility we keep the node visible but collision is gated;
	# callers that want to hide should check enabled/walkable themselves.
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = not active
		elif child is CollisionPolygon2D:
			(child as CollisionPolygon2D).disabled = not active


func _on_body_entered(body: Node) -> void:
	if body == self:
		return
	_player = body
	_player_in_range = true


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player_in_range = false
		_player = null
	elif body == self:
		return


func _on_tide_changed(_info: Dictionary) -> void:
	_update_tide_gating()


func _on_flats_changed() -> void:
	_update_tide_gating()


## Virtual hook for subclasses to implement actual effect.
## Return a feedback String for HUD/toast.
func _do_interact(_player_node: Node) -> String:
	return prompt


## Main API: try_interact(player) -> String. Respects enabled and TideSystem.flats_walkable.
func try_interact(player: Node) -> String:
	if not enabled:
		return ""
	if shoreline and not _is_walkable():
		return _tide_block_message()
	var result := _do_interact(player)
	# Ensure String return even if subclass returned something else
	return str(result)


## Compatibility wrapper so Player.gd's `has_method("interact")` path works.
func interact(player: Node) -> String:
	return try_interact(player)


## Convenience for UI: current prompt or tide block reason.
func get_interact_text() -> String:
	if not enabled:
		return ""
	if shoreline and not _is_walkable():
		return _tide_block_message()
	return prompt
