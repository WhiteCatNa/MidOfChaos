class_name ClamSpot
extends Interactable
## Sand dig. Rain raises hit chance. Persist dug so S/L does not reroll.

var persist_key: String = ""
var dug: bool = false
var _bubble: ColorRect


func _ready() -> void:
	shoreline = true
	prompt = "挖"
	if not is_in_group("persist"):
		add_to_group("persist")
	if persist_key.is_empty():
		persist_key = "clam_%d_%d" % [int(round(position.x)), int(round(position.y))]
	super._ready()
	_bubble = ColorRect.new()
	_bubble.size = Vector2(4, 4)
	_bubble.position = Vector2(-2, -10)
	_bubble.color = Color(0.75, 0.88, 0.95, 0.9)
	_bubble.visible = false
	add_child(_bubble)
	_refresh_bubble()
	if WeatherSystem.has_signal("weather_changed"):
		if not WeatherSystem.weather_changed.is_connected(_on_weather):
			WeatherSystem.weather_changed.connect(_on_weather)


func _on_weather(_w: String) -> void:
	_refresh_bubble()


func _refresh_bubble() -> void:
	if _bubble:
		_bubble.visible = (not dug) and WeatherSystem.is_rain() and TideSystem.flats_walkable


func _do_interact(_player_node: Node) -> String:
	if dug:
		return "这里已经挖过了。"
	if not TideSystem.flats_walkable:
		return TideSystem.tide_hint()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash("%d:%d:%d:%d" % [GameClock.year, GameClock.day, int(position.x), int(position.y)]) & 0x7fffffff)
	var chance := 0.42
	if WeatherSystem.is_rain():
		chance = 0.78
	dug = true
	_refresh_bubble()
	if rng.randf() > chance:
		return "沙是空的。"
	var id := "clam"
	var rare := false
	if rng.randf() < 0.22:
		id = "flower_clam"
		rare = true
	Inventory.add_item(id, 1, rare)
	return "挖到了%s。" % ("花蛤" if id == "flower_clam" else "蛤蜊")


func to_dict() -> Dictionary:
	return {"dug": dug, "persist_key": persist_key}


func from_dict(d: Dictionary) -> void:
	dug = bool(d.get("dug", false))
	_refresh_bubble()
