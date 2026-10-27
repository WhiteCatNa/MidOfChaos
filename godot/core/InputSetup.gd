extends Node
## Fills InputMap events so project.godot can list actions with empty events.


func _ready() -> void:
	_bind("move_up", [KEY_W, KEY_UP])
	_bind("move_down", [KEY_S, KEY_DOWN])
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("interact", [KEY_E, KEY_SPACE])
	_bind("inventory", [KEY_TAB, KEY_B])
	_bind("journal", [KEY_J])
	_bind("sleep", [KEY_T])
	_bind("save_game", [KEY_F5])
	_bind("load_game", [KEY_F9])


func _bind(action: String, keys: Array[int]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k as Key
		var dup := false
		for existing in InputMap.action_get_events(action):
			if existing is InputEventKey and (existing as InputEventKey).physical_keycode == ev.physical_keycode:
				dup = true
				break
		if not dup:
			InputMap.action_add_event(action, ev)
