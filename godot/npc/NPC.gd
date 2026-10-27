class_name NPC
extends Node2D
## 《潮间带》 NPC — schedule by hour (GameClock.minute).
## This round only Chen (老陈). 05:00–08:30 sits on dike at ~128,204.
## If player misses morning he is gone. Look up GameClock.minute each tick.
## Only Chen this round.

const DIKE_POS: Vector2 = Vector2(128, 204)
const HOME_POS: Vector2 = Vector2(88, 200)
const START_MINUTE: int = 5 * 60 # 05:00
const END_MINUTE: int = 8 * 60 + 30 # 08:30 exclusive

# Keep id as String to avoid extra enum dependency. Single NPC this round.
var npc_id: String = "Chen"
var npc_name: String = "老陈"

var _visual: ColorRect
var _area: Area2D


func _ready() -> void:
	_create_visual()
	_create_interact_area()
	_apply_schedule()
	_connect_clock()


func _create_visual() -> void:
	if has_node("Visual"):
		_visual = get_node("Visual") as ColorRect
		return
	_visual = ColorRect.new()
	_visual.name = "Visual"
	_visual.color = Color(0.68, 0.62, 0.52)
	_visual.size = Vector2(10, 14)
	_visual.position = Vector2(-5, -12)
	add_child(_visual)
	# small hat hint
	var hat := ColorRect.new()
	hat.color = Color(0.45, 0.42, 0.38)
	hat.size = Vector2(10, 3)
	hat.position = Vector2(0, 0)
	_visual.add_child(hat)


func _create_interact_area() -> void:
	if has_node("InteractArea"):
		_area = get_node("InteractArea") as Area2D
		return
	_area = Area2D.new()
	_area.name = "InteractArea"
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	col.shape = shape
	_area.add_child(col)
	add_child(_area)


func _connect_clock() -> void:
	# Autoload GameClock — connect to minute_ticked / day_advanced for schedule.
	var gc := _get_game_clock()
	if gc == null:
		return
	if gc.has_signal("minute_ticked"):
		if not (gc as Object).has_method("_dummy"):
			pass
		var cb := _on_minute_ticked
		if not gc.minute_ticked.is_connected(cb):
			gc.minute_ticked.connect(cb)
	if gc.has_signal("day_advanced"):
		var cb2 := _on_day_advanced
		if not gc.day_advanced.is_connected(cb2):
			gc.day_advanced.connect(cb2)


func _get_game_clock() -> Node:
	if has_node("/root/GameClock"):
		return get_node("/root/GameClock")
	# fallback via autoload name (headless tests may not have tree yet)
	if Engine.has_singleton("GameClock"):
		return Engine.get_singleton("GameClock") as Node
	# direct autoload global
	if typeof(GameClock) != TYPE_NIL and GameClock is Node:
		return GameClock as Node
	return null


func _current_minute() -> float:
	var gc := _get_game_clock()
	if gc != null and "minute" in gc:
		return float(gc.get("minute"))
	if typeof(GameClock) != TYPE_NIL and "minute" in GameClock:
		return float(GameClock.minute)
	return 0.0


func _chen_fishes() -> bool:
	# C++: !forecast.chenFishes => home/gone. In Godot: typhoon => gone.
	# Keep minimal — only check WeatherSystem when available.
	var ws := get_node_or_null("/root/WeatherSystem")
	if ws != null and ws.has_method("is_typhoon"):
		if bool(ws.call("is_typhoon")):
			return false
	# also treat 暴雨 as non-fishing if stricter weather is exposed
	# but spec only requires hour schedule; typhoon guard is optional.
	if typeof(WeatherSystem) != TYPE_NIL and WeatherSystem.has_method("is_typhoon"):
		if bool(WeatherSystem.is_typhoon()):
			return false
	return true


static func is_present_at(minute: float) -> bool:
	var m := int(fposmod(minute, 1440.0))
	return m >= START_MINUTE and m < END_MINUTE


static func scheduled_position_at(minute: float) -> Variant:
	if is_present_at(minute):
		return DIKE_POS
	return null


func is_present_now() -> bool:
	var m := _current_minute()
	if not _chen_fishes():
		return false
	return is_present_at(m)


func _apply_schedule() -> void:
	var present := is_present_now()
	visible = present
	# disable interaction when gone
	if _area != null:
		_area.monitoring = present
		_area.monitorable = present
	if present:
		position = DIKE_POS
	else:
		# move off-screen so headless distance checks also fail; keep visible=false primary.
		position = Vector2(-999, -999)


func _on_minute_ticked(_minute: float) -> void:
	_apply_schedule()


func _on_day_advanced(_year: int, _day: int) -> void:
	_apply_schedule()


func interact(_player: Node) -> void:
	# Minimal talk stub — real lines from Content.cpp TalkLines(Chen)
	if not is_present_now():
		return
	# emit thought via toasts if WorldState exists
	var msg := "……潮水还早。"
	var m := int(fposmod(_current_minute(), 1440.0))
	if m >= 5 * 60 and m < 8 * 60 + 30:
		msg = "钩在下面。你要是问今天，看云比看表准。"
	else:
		msg = "不钓了。风转了。"
	# try to push to a toast holder without hard dependency
	var ws := get_node_or_null("/root/WorldState")
	if ws != null and ws.has_method("add_toast"):
		ws.call("add_toast", msg)
	else:
		print("[老陈] %s" % msg)


# Compatibility helper for tests that probe schedule directly by hour.
func get_schedule_hour() -> int:
	return int(fposmod(_current_minute(), 1440.0)) / 60


func schedule_position_for_minute(minute: float) -> Vector2:
	var p: Variant = scheduled_position_at(minute)
	if p is Vector2:
		return p as Vector2
	return Vector2(-999, -999)
