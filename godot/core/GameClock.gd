extends Node
## Autoload. Game minutes tick independently of wall-clock tide extrema.
## Godot slice of C++ World::Tick — keep Constants.GAME_MINUTES_PER_REAL_SECOND as the base.

signal minute_ticked(minute: float)
signal day_advanced(year: int, day: int)
signal dawn_started

var year: int = 1
var day: int = 1
var minute: float = 6.0 * 60.0
var running: bool = true
@export var time_scale: float = 1.0
## Optional sit flag — when true time passes at quarter speed (kSitTimeScale in C++).
## External nodes (e.g. WorldState/Player) may also expose `sitting`; we probe them
## so this file works whether the flag lives here or elsewhere.
var sitting: bool = false

const SIT_SCALE: float = 0.25
const DAWN_MINUTE: float = 6.0 * 60.0


func _effective_scale() -> float:
	var s := time_scale
	if sitting:
		return s * SIT_SCALE
	if not is_inside_tree():
		return s
	# optional external sitting flag — do not fail if node/property missing
	if get_tree() == null:
		return s
	var ws := get_node_or_null("/root/WorldState")
	if ws != null and ws.get("sitting") == true:
		return s * SIT_SCALE
	# also probe a common Player path without hard dependency
	var pl := get_node_or_null("/root/Main/Player")
	if pl != null and pl.get("sitting") == true:
		return s * SIT_SCALE
	return s


func _process(delta: float) -> void:
	if not running:
		return
	var before := int(minute)
	var eff := _effective_scale()
	minute += delta * Constants.GAME_MINUTES_PER_REAL_SECOND * eff
	# Wrap minute cleanly into [0, MINUTES_PER_DAY) and advance day(s).
	# Use floor division so large deltas and negative values are handled.
	if minute >= float(Constants.MINUTES_PER_DAY) or minute < 0.0:
		var days := int(floor(minute / float(Constants.MINUTES_PER_DAY)))
		minute = fposmod(minute, float(Constants.MINUTES_PER_DAY))
		if days > 0:
			for i in range(days):
				_advance_day()
		elif days < 0:
			for i in range(-days):
				_retreat_day()
	if int(minute) != before:
		minute_ticked.emit(minute)


func _advance_day() -> void:
	day += 1
	if day > Constants.DAYS_PER_YEAR:
		day = 1
		year += 1
	day_advanced.emit(year, day)
	dawn_started.emit()


func _retreat_day() -> void:
	day -= 1
	if day < 1:
		day = Constants.DAYS_PER_YEAR
		year = maxi(1, year - 1)
	day_advanced.emit(year, day)
	dawn_started.emit()


func sleep_until_dawn() -> void:
	minute = DAWN_MINUTE
	_advance_day()


func absolute_minutes() -> float:
	return ChaoMath.absolute_minutes(year, day, minute)


func season_name() -> String:
	return ChaoMath.season_name(day)


func clock_label() -> String:
	var m := int(fposmod(minute, float(Constants.MINUTES_PER_DAY)))
	var hh := m / 60
	var mm := m % 60
	var season_day := ((day - 1) % Constants.DAYS_PER_SEASON) + 1
	return "第%d年 · %s · 第%d日  %02d:%02d" % [year, season_name(), season_day, hh, mm]


func to_dict() -> Dictionary:
	return {"year": year, "day": day, "minute": minute}


func from_dict(d: Dictionary) -> void:
	year = maxi(1, int(d.get("year", 1)))
	day = int(d.get("day", 1))
	# Clamp day into valid range and wrap minute cleanly
	day = clampi(day, 1, Constants.DAYS_PER_YEAR)
	minute = fposmod(float(d.get("minute", DAWN_MINUTE)), float(Constants.MINUTES_PER_DAY))
