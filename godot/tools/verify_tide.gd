extends SceneTree
## Headless tide checks. No rendering. Exit 0 on pass.
## Uses ChaoMath + Constants only. No rendering, no autoload dependencies.
const ChaoMath = preload("res://core/ChaoMath.gd")
const Constants = preload("res://core/Constants.gd")


func _init() -> void:
	var failed := 0
	failed += _check_daily_drift()
	failed += _check_spring_neap()
	if failed > 0:
		print("verify_tide: FAIL (%d)" % failed)
		quit(1)
	else:
		print("verify_tide: OK")
		quit(0)


func _check_daily_drift() -> int:
	# Clock time of first low after 06:00, consecutive days.
	var lows: Array[float] = []
	for day in range(1, 8):
		var abs0 := ChaoMath.absolute_minutes(1, day, 6.0 * 60.0)
		var dt := ChaoMath.next_extremum(abs0, false)
		var clock := fmod(6.0 * 60.0 + dt, float(Constants.MINUTES_PER_DAY))
		lows.append(clock)
		print("  day %d low-clock=%.1f min (dt from 06:00=%.1f)" % [day, clock, dt])
	var drifts: Array[float] = []
	for i in range(1, lows.size()):
		var d: float = lows[i] - lows[i - 1]
		if d < -720.0:
			d += float(Constants.MINUTES_PER_DAY)
		if d > 720.0:
			d -= float(Constants.MINUTES_PER_DAY)
		drifts.append(d)
		print("  drift day%d→%d = %.1f min" % [i, i + 1, d])
	var mean := 0.0
	for d in drifts:
		mean += absf(d)
	mean /= float(drifts.size())
	print("  mean |low-tide clock drift| = %.1f min (expect ~50)" % mean)
	if mean < 35.0 or mean > 70.0:
		print("  FAIL drift not ~50 min")
		return 1
	return 0


func _check_spring_neap() -> int:
	# Beat of M2 vs S2 ~14.8 d. Sample daily max amplitude over 30 days.
	var amps: Array[float] = []
	for day in range(1, 31):
		var mx := 0.0
		var mn := 1.0
		var m := 0.0
		while m < float(Constants.MINUTES_PER_DAY):
			var h := ChaoMath.raw_tide_height(ChaoMath.absolute_minutes(1, day, m))
			mx = maxf(mx, h)
			mn = minf(mn, h)
			m += 20.0
		amps.append(mx - mn)
	var mx_amp := 0.0
	var mn_amp := 1.0
	for a in amps:
		mx_amp = maxf(mx_amp, a)
		mn_amp = minf(mn_amp, a)
	print("  spring/neap amplitude max=%.3f min=%.3f delta=%.3f" % [mx_amp, mn_amp, mx_amp - mn_amp])
	if mx_amp - mn_amp < 0.08:
		print("  FAIL spring/neap contrast too small")
		return 1
	if mx_amp <= mn_amp:
		return 1
	return 0
