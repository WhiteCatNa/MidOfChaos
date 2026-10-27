class_name ChaoMath
extends Object

## Pure tide / calendar math. Headless verify_tide.gd uses the same formulas.

static func wrap_day(day: int) -> int:
	var d := day
	while d > Constants.DAYS_PER_YEAR:
		d -= Constants.DAYS_PER_YEAR
	while d < 1:
		d += Constants.DAYS_PER_YEAR
	return d


static func absolute_day(year: int, day: int) -> int:
	return (year - 1) * Constants.DAYS_PER_YEAR + (day - 1)


static func absolute_minutes(year: int, day: int, minute: float) -> float:
	return float(absolute_day(year, day)) * float(Constants.MINUTES_PER_DAY) + minute


static func season_index(day: int) -> int:
	var d := wrap_day(day)
	if d <= Constants.DAYS_PER_SEASON:
		return 0
	if d <= Constants.DAYS_PER_SEASON * 2:
		return 1
	if d <= Constants.DAYS_PER_SEASON * 3:
		return 2
	return 3


static func season_name(day: int) -> String:
	match season_index(day):
		0:
			return "春"
		1:
			return "夏"
		2:
			return "秋"
		_:
			return "冬"


static func raw_tide_height(abs_minutes: float) -> float:
	var t := abs_minutes + Constants.TIDE_PHASE_OFFSET
	var m2 := sin(TAU * t / Constants.M2_MINUTES)
	var s2 := sin(TAU * t / Constants.S2_MINUTES)
	var n2 := sin(TAU * t / Constants.N2_MINUTES)
	var h := 0.50 + 0.33 * m2 + 0.11 * s2 + 0.06 * n2
	return clampf(float(h), 0.02, 0.98)


static func tide_phase_id(height: float, height_soon: float) -> int:
	# 0 Rising 1 High 2 Falling 3 Low
	if height_soon > height + 0.002:
		return 1 if height > 0.62 else 0
	if height_soon < height - 0.002:
		return 3 if height < 0.38 else 2
	return 1 if height > 0.5 else 3


static func tide_phase_name(phase_id: int) -> String:
	match phase_id:
		0:
			return "正在涨潮"
		1:
			return "满潮"
		2:
			return "正在退潮"
		_:
			return "干潮"


static func next_extremum(from_abs: float, want_high: bool, max_scan_min: int = 18 * 60) -> float:
	var prev := raw_tide_height(from_abs)
	var prev_d := raw_tide_height(from_abs + 2.0) - prev
	var dt := 4
	while dt <= max_scan_min:
		var h := raw_tide_height(from_abs + float(dt))
		var d := h - raw_tide_height(from_abs + float(dt) - 2.0)
		var peak := want_high and prev_d > 0.0 and d <= 0.0 and prev > 0.55
		var trough := (not want_high) and prev_d < 0.0 and d >= 0.0 and prev < 0.45
		if peak or trough:
			return float(dt)
		prev = h
		prev_d = d
		dt += 4
	return float(max_scan_min)


static func compute_tide(year: int, day: int, minute: float, typhoon: bool = false) -> Dictionary:
	var abs_m := absolute_minutes(year, day, minute)
	var h := raw_tide_height(abs_m)
	var h_soon := raw_tide_height(abs_m + 8.0)
	var phase := tide_phase_id(h, h_soon)
	var info := {
		"height": h,
		"phase_id": phase,
		"phase": tide_phase_name(phase),
		"minutes_to_next_low": next_extremum(abs_m, false),
		"minutes_to_next_high": next_extremum(abs_m, true),
		"typhoon_surge": typhoon,
		"flats_walkable": (not typhoon) and h < Constants.FLATS_WALKABLE_HEIGHT,
		"deep_exposed": (not typhoon) and h < Constants.DEEP_EXPOSED_HEIGHT,
	}
	return info
