extends CanvasModulate
## DayTint — gentle coastal day curve driven by GameClock.minute.
## CanvasModulate tints every CanvasItem on the default canvas (world / player / sand).
## DebugHUD is a CanvasLayer (layer=100) so it lives on a separate canvas and is NOT modulated.

# -- palette (gentle, coastal, desaturated, never too dark) --
const _C_NIGHT := Color(0.42, 0.48, 0.68)  # deep night — muted blue-grey, still readable
const _C_PRE_DAWN := Color(0.58, 0.60, 0.72)  # 05:00 cold coastal pre-light
const _C_DAWN := Color(1.02, 0.86, 0.72)   # 06:30 peach sunrise over water
const _C_MORNING := Color(1.0, 0.96, 0.90) # 08:00 soft morning, sand warm
const _C_NOON := Color(1.0, 0.99, 0.96)    # 12:00 bright noon — almost white, hint of warm sand
const _C_AFTERNOON := Color(1.0, 0.96, 0.88) # 16:30 mild beige
const _C_DUSK := Color(1.04, 0.74, 0.60)   # 18:30 coral dusk
const _C_EVENING := Color(0.72, 0.58, 0.66) # 19:30 violet evening
# after 20:30 back to _C_NIGHT

# keyframes: [minute_of_day, color] — sorted, 0 <= t < 1440
# gentle transitions: night holds until ~04:30, then slow ramps.
const _KEYS: Array = [
	[0.0, _C_NIGHT],
	[270.0, _C_NIGHT],
	[300.0, _C_PRE_DAWN],
	[390.0, _C_DAWN],
	[480.0, _C_MORNING],
	[720.0, _C_NOON],
	[990.0, _C_AFTERNOON],
	[1110.0, _C_DUSK],
	[1170.0, _C_EVENING],
	[1230.0, _C_NIGHT],
	[1440.0, _C_NIGHT],
]


func _ready() -> void:
	name = "DayTint"
	# CanvasModulate covers default canvas only; CanvasLayers (DebugHUD layer 100) unaffected.
	_apply(GameClock.minute)
	if GameClock.has_signal("minute_ticked"):
		# avoid double-connect on hot-reload
		if not GameClock.minute_ticked.is_connected(_on_minute_ticked):
			GameClock.minute_ticked.connect(_on_minute_ticked)
	if GameClock.has_signal("day_advanced"):
		if not GameClock.day_advanced.is_connected(_on_day_advanced):
			GameClock.day_advanced.connect(_on_day_advanced)


func _on_minute_ticked(minute: float) -> void:
	_apply(minute)


func _on_day_advanced(_year: int, _day: int) -> void:
	# sleep_until_dawn jumps to 06:00 — ensure immediate refresh
	_apply(GameClock.minute)


func _apply(minute: float) -> void:
	color = tint_for_minute(minute)


## Public helper — pure function for testing / preview.
## Gentle smoothstep between keyframes so coastal light never snaps.
static func tint_for_minute(minute: float) -> Color:
	var m := fposmod(minute, 1440.0)
	# locate segment
	for i in range(_KEYS.size() - 1):
		var t0: float = _KEYS[i][0]
		var t1: float = _KEYS[i + 1][0]
		if m >= t0 and m < t1:
			var c0: Color = _KEYS[i][1]
			var c1: Color = _KEYS[i + 1][1]
			var span := t1 - t0
			if span <= 0.0:
				return c0
			var u := (m - t0) / span
			# smoothstep for gentle coastal blend
			u = u * u * (3.0 - 2.0 * u)
			return c0.lerp(c1, u)
	# edge: exactly 1440
	return _KEYS[_KEYS.size() - 1][1]


## Optional: expose current tint without GameClock (editor preview)
static func tint_for_hour(hour: float) -> Color:
	return tint_for_minute(hour * 60.0)
