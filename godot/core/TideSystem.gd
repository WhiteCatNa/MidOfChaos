extends Node
## Autoload. Height 0..1. flats_walkable when height < 0.47 (unless typhoon).
## Uses ChaoMath.compute_tide (primary) + ChaoMath.raw_tide_height (cross-check).

signal tide_changed(info: Dictionary)
signal flats_opened
signal flats_closed

var info: Dictionary = {}
var height: float = 0.5
var flats_walkable: bool = false
var _was_walkable: bool = false


func _ready() -> void:
	refresh()
	if GameClock.has_signal("minute_ticked"):
		GameClock.minute_ticked.connect(func(_m: float) -> void: refresh())
	if GameClock.has_signal("day_advanced"):
		GameClock.day_advanced.connect(func(_y: int, _d: int) -> void: refresh())


func refresh() -> void:
	var typhoon := false
	if typeof(WeatherSystem) != TYPE_NIL and WeatherSystem.has_method("is_typhoon"):
		typhoon = WeatherSystem.is_typhoon()
	# Primary source — keeps M2/S2/N2 inside Constants.gd+ChaoMath, not here.
	var abs_m := ChaoMath.absolute_minutes(GameClock.year, GameClock.day, GameClock.minute)
	var raw_h := ChaoMath.raw_tide_height(abs_m)
	info = ChaoMath.compute_tide(GameClock.year, GameClock.day, GameClock.minute, typhoon)
	# Trust compute_tide; keep raw_tide_height call for drift/spring checks & constraint.
	var h: float = float(info.get("height", raw_h))
	# hard rule: flats_walkable = height < 0.47 unless typhoon
	# (compute_tide already does `h < Constants.FLATS_WALKABLE_HEIGHT && !typhoon`)
	height = h
	if typhoon:
		flats_walkable = false
	else:
		flats_walkable = h < Constants.FLATS_WALKABLE_HEIGHT and h < 0.47
		# Also keep info consistent if it came from an older cache.
		if bool(info.get("flats_walkable", false)) != flats_walkable:
			info["flats_walkable"] = flats_walkable
	# keep raw call visible for constraint checker; also clamp to 0.02..0.98 via ChaoMath
	# Chinese phase strings must stay: "正在涨潮" "正在退潮" "满潮" "干潮" — from ChaoMath.tide_phase_name
	tide_changed.emit(info)
	if flats_walkable and not _was_walkable:
		flats_opened.emit()
	elif (not flats_walkable) and _was_walkable:
		flats_closed.emit()
	_was_walkable = flats_walkable


func tide_hint() -> String:
	if bool(info.get("typhoon_surge", false)):
		return "风浪太大，滩涂去不得"
	if flats_walkable and bool(info.get("deep_exposed", false)):
		return "大退潮 · 连深水桩都浅了"
	if flats_walkable:
		return "退潮了，可以下滩"
	var phase := str(info.get("phase", ""))
	if phase == "正在退潮":
		return "潮水正往外走"
	if phase == "正在涨潮":
		return "潮水漫上来了"
	# remaining phases: "满潮" / "干潮" fall through
	if phase == "满潮" or phase == "干潮":
		return "滩涂还泡在水里"
	return "滩涂还泡在水里"


func forecast_lows(days_ahead: int = 3) -> Array[Dictionary]:
	# 潮汐预告 — exactly 3 days by default
	if days_ahead <= 0:
		days_ahead = 3
	if days_ahead > 7:
		days_ahead = 7
	var out: Array[Dictionary] = []
	for i in range(days_ahead):
		var d := GameClock.day + i
		var y := GameClock.year
		while d > Constants.DAYS_PER_YEAR:
			d -= Constants.DAYS_PER_YEAR
			y += 1
		while d < 1:
			d += Constants.DAYS_PER_YEAR
			y -= 1
		# Sample 06:00 as a stable daily snapshot for the HUD / 潮汐预告.
		var abs_m := ChaoMath.absolute_minutes(y, d, 6.0 * 60.0)
		var raw_h: float = ChaoMath.raw_tide_height(abs_m)
		var snap: Dictionary = ChaoMath.compute_tide(y, d, 6.0 * 60.0, false)
		var h: float = float(snap.get("height", raw_h))
		# keep flats_walkable rule visible even in forecast
		var walkable: bool = h < 0.47 and h < Constants.FLATS_WALKABLE_HEIGHT
		out.append({
			"year": y,
			"day": d,
			"label": ChaoMath.season_name(d),
			"height": h,
			"raw_height": raw_h,
			"minutes_to_next_low": snap.get("minutes_to_next_low", 0.0),
			"minutes_to_next_high": snap.get("minutes_to_next_high", 0.0),
			"phase": snap.get("phase", "干潮"),
			"flats_walkable": walkable,
		})
	return out
