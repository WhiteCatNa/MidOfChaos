class_name Constants
extends Object

## Shared numbers for 《潮间带》 Godot slice. Do not change without updating
## tools/verify_tide.gd expectations (≈50 min/day low-tide drift).

const MINUTES_PER_DAY := 1440
const DAYS_PER_SEASON := 21
const DAYS_PER_YEAR := 84
const GAME_MINUTES_PER_REAL_SECOND := 4.0

const PIXEL_W := 640
const PIXEL_H := 360
const WINDOW_W := 1280
const WINDOW_H := 720

# Lunar M2 ~12h25m plus solar S2 so clock-time of lows drifts ~50 min/day.
const M2_MINUTES := 745.236
const S2_MINUTES := 720.0
const N2_MINUTES := 763.0
const TIDE_PHASE_OFFSET := -174.0

const FLATS_WALKABLE_HEIGHT := 0.47
const DEEP_EXPOSED_HEIGHT := 0.30

const ELEV_DEEP := 0.15
const ELEV_FLATS := 0.35
const ELEV_SAND := 0.55
const ELEV_DIKE := 0.85
const ELEV_TOWN := 1.0

const SAVE_PATH := "user://chaojian_save.json"
const SAVE_VERSION := 1
