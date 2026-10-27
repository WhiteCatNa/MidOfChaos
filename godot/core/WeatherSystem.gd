extends Node
## Autoload. Seeded daily weather for 《潮间带》 (Fujian coast).
## Daily roll is deterministic from (world_seed, year, day) so save/load
## and forecast never reroll loot. Rain (incl. 暴雨/台风) boosts clam
## bubbles (Phase C); 台风 blocks TideSystem flats via is_typhoon().
## Fujian weights: spring/summer rainier, typhoon only in summer (season 1),
## autumn/winter more 阴. Keep Godot 4 syntax only.

signal weather_changed(weather: String)

var world_seed: int = 1
var weather: String = "晴"
var tomorrow: String = "晴"

# Valid set — keep literal strings so SaveManager / HUD stay compatible.
const _VALID: Array[String] = ["晴", "阴", "雨", "暴雨", "台风"]


func _ready() -> void:
	roll_for_day()
	if GameClock.has_signal("day_advanced"):
		# Avoid duplicate connections on hot-reload; lambda has no identity
		# so we guard via internal flag. Autoloads are persistent, so once
		# is enough. Re-check with is_connected on a bound Callable is not
		# possible for anonymous lambdas — use a named handler instead.
		if not GameClock.day_advanced.is_connected(_on_day_advanced):
			GameClock.day_advanced.connect(_on_day_advanced)


func _on_day_advanced(_year: int, _day: int) -> void:
	roll_for_day()


func is_rain() -> bool:
	return weather == "雨" or weather == "暴雨" or weather == "台风"


func is_typhoon() -> bool:
	return weather == "台风"


func roll_for_day() -> void:
	weather = _roll(GameClock.year, GameClock.day)
	var nd := GameClock.day + 1
	var ny := GameClock.year
	if nd > Constants.DAYS_PER_YEAR:
		nd = 1
		ny += 1
	tomorrow = _roll(ny, nd)
	weather_changed.emit(weather)


func _roll(year: int, day: int) -> String:
	# Deterministic seeded roll: hash(world_seed:year:day) -> [0,1).
	# Godot 4 hash(Variant) is stable across runs for strings.
	var h := int(hash("%d:%d:%d" % [world_seed, year, day]) & 0x7fffffff)
	var r := float(h % 10000) / 10000.0
	var season := ChaoMath.season_index(day)
	# Fujian coastal climate (21d/season, 84d/year):
	# 0 春 — spring monsoon, frequent 阴/雨, occasional 暴雨
	# 1 夏 — hot, typhoon season only here, otherwise mostly 晴
	# 2 秋 — drier, 阴 rises
	# 3 冬 — overcast dominates
	if season == 0:
		if r < 0.18:
			return "雨"
		if r < 0.40:
			return "阴"
		if r < 0.46:
			return "暴雨"
		return "晴"
	if season == 1:
		if r < 0.08:
			return "台风"
		if r < 0.22:
			return "雨"
		if r < 0.30:
			return "暴雨"
		return "晴"
	if season == 2:
		if r < 0.16:
			return "雨"
		if r < 0.45:
			return "阴"
		return "晴"
	if r < 0.12:
		return "雨"
	if r < 0.55:
		return "阴"
	return "晴"


func to_dict() -> Dictionary:
	return {"world_seed": world_seed, "weather": weather, "tomorrow": tomorrow}


func from_dict(d: Dictionary) -> void:
	world_seed = int(d.get("world_seed", 1))
	var w := str(d.get("weather", "晴"))
	var t := str(d.get("tomorrow", "晴"))
	weather = w if w in _VALID else "晴"
	tomorrow = t if t in _VALID else "晴"
