extends Node
## Independent prototype. Streams are supplied by the integrator; no project paths.
## update_context takes semantic keys, not game state. Empty key means silence.
const BUS_NAMES := {"master":"Master", "music":"Music", "ambience":"Ambience", "sfx":"SFX"}
const EVENT_KEYS := {"tide_bell":"tide_bell", "pickup":"pickup", "door":"door", "till":"till", "fest":"fest",
	"water":"water", "harvest":"harvest", "coin":"coin", "swing":"swing",
	"hit":"hit", "hurt":"hurt", "levelup":"levelup", "ui_tick":"ui_tick",
	"fish_cast_water":"fish_cast_water", "fish_caught":"fish_caught",
	"fish_escaped":"fish_escaped", "fish_cancel":"fish_cancel"}
# The first ten entries follow the saved AnimalKind order.
const HERD_CALLS := ["herd_hen","herd_duck","herd_cow","herd_goat","herd_brown",
	"herd_void","herd_rabbit","herd_sheep","herd_pig","herd_dino"]
const HERD_STATIONS := ["herd_open","herd_close","herd_warm","herd_shutter"]
enum FishingSound { CAST_WATER, CAUGHT, ESCAPED, CANCEL }
const FISHING_KEYS := {FishingSound.CAST_WATER:"fish_cast_water", FishingSound.CAUGHT:"fish_caught",
	FishingSound.ESCAPED:"fish_escaped", FishingSound.CANCEL:"fish_cancel"}
const CHANNEL_KEYS: PackedStringArray = ["music", "ambience"]
const PROTECTED_EVENTS := {
	"levelup": true, "fest": true, "door": true, "hurt": true,
	"fish_cast_water": true, "fish_caught": true, "fish_escaped": true, "fish_cancel": true
}
const LOW_PRIORITY_EVENTS := {"ui_tick": true, "swing": true}
const SILENCE_DB := -80.0
const FADE_SECONDS := 0.6
const FADE_OUT_SECONDS := 0.48
const FADE_IN_SECONDS := 0.58
const SFX_VOICES := 4
const RECENT_EVENT_LIMIT := 128
const OWNER_GROUP := "_midofchaos_audio_owner"
# Conservative starting trims; final loudness requires real-device calibration.
const CHANNEL_TRIM_DB := {"music": -10.0, "ambience": -10.0}
const SFX_TRIM_DB := -16.0
const EVENT_TRIM_OFFSET_DB := {
	"ui_tick": -3.5,
	"swing": -0.8,
	"till": -1.0,
	"water": 0.6,
	"pickup": 0.5,
	"harvest": 0.8,
	"coin": 0.8,
	"hit": 0.6,
	"hurt": 1.2,
	"door": 0.5,
	"levelup": 2.0,
	"fest": 4.2,
	"fish_cast_water": 3.5,
	"fish_caught": 5.5,
	"fish_escaped": 4.0,
	"fish_cancel": 2.5,
	"herd_hen": 0.6,
	"herd_pig": -1.1,
	"herd_sheep": -0.6,
	"herd_void": 1.2,
	"herd_dino": 1.2,
}
const MICRO_PITCH_EVENTS := {
	"pickup": 0.034,
	"till": 0.044,
	"water": 0.044,
	"harvest": 0.034,
	"hit": 0.048,
	"swing": 0.042,
	"coin": 0.026,
	"hurt": 0.035,
	"door": 0.018,
	"ui_tick": 0.014,
	"fish_cast_water": 0.028,
}
const MICRO_GAIN_EVENTS := {
	"pickup": 0.45,
	"till": 0.55,
	"water": 0.55,
	"harvest": 0.50,
	"hit": 0.60,
	"swing": 0.50,
	"coin": 0.35,
}
const DUCKING_EVENTS := {
	"levelup": Vector2(-3.2, 0.70),
	"fest": Vector2(-2.6, 0.60),
	"fish_caught": Vector2(-2.8, 0.65),
}
const MIX_LERP_RATE := 3.5
const DUCK_ATTACK_RATE := 18.0
const DUCK_RELEASE_RATE := 3.6
const AMBIENCE_DUCK_RATIO := 0.45
const AMBIENCE_SWELL_RATE_CALM := 0.465
const AMBIENCE_SWELL_RATE_STORM := 0.660
const AMBIENCE_BREEZE_RATE := 0.233
const AMBIENCE_SWELL_DEPTH_DB := 0.62
const AMBIENCE_BREEZE_DEPTH_DB := 0.24
const AMBIENCE_SWELL_PITCH_DEPTH := 0.0045
const COMBO_PITCH_GAIN_START := 1.05
const COMBO_PITCH_GAIN_MAX_DB := 0.75
const EXPLICIT_PITCH_JITTER_SCALE := 0.20
const POLYPHONY_DUCK_PER_VOICE_DB := -1.25
const MAX_POLYPHONY_DUCK_DB := -4.5
const PITCH_JITTER_PATTERN: Array[float] = [0.0, 0.62, -0.48, 0.94, -0.82, 0.28, -0.22, 0.76, -0.66]
var _streams: Dictionary = {}
var _loop_streams: Dictionary = {}
var _loop_sources: Dictionary = {}
var _channels: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice_events: Array[String] = []
var _voice_seq: Array[int] = []
var _voice_play_seq := 0
var _voice_index := 0
var _pitch_jitter_step := 0
var _event_pitch_steps: Dictionary = {}
var _recent_events: Dictionary = {}
var _recent_ring: PackedStringArray = PackedStringArray()
var _recent_head := 0
var _closed := false
var _configured := false
var _paused := false
var _bus_restore: Dictionary = {}
var _music_duck_db := 0.0
var _music_duck_target_db := 0.0
var _music_duck_timer := 0.0
var _ambience_swell_phase_a := 0.0
var _ambience_swell_phase_b := 0.0
var _ambience_swell_override := -1.0
# Bridge session IDs increase throughout this Bridge's lifetime; one live cast at a time.
var _fish_session := 0
var _fish_epoch := 0
var _fish_cast_played := false
var _fish_terminal_played := false

func configure(streams: Dictionary) -> bool:
	if _configured or _closed or not is_inside_tree(): return false
	if not get_tree().get_nodes_in_group(OWNER_GROUP).is_empty(): return false
	add_to_group(OWNER_GROUP)
	_configured = true
	_streams = streams.duplicate()
	_bus_restore.clear()
	for bus: String in BUS_NAMES.values():
		var existing_idx := AudioServer.get_bus_index(bus)
		if existing_idx < 0:
			AudioServer.add_bus()
			existing_idx = AudioServer.bus_count - 1
			if existing_idx >= 0:
				AudioServer.set_bus_name(existing_idx, bus)
				if bus != "Master":
					AudioServer.set_bus_send(existing_idx, "Master")
				_bus_restore[bus] = {"db": 0.0, "mute": false}
		else:
			_bus_restore[bus] = {
				"db": AudioServer.get_bus_volume_db(existing_idx),
				"mute": AudioServer.is_bus_mute(existing_idx)
			}
	for kind: String in CHANNEL_KEYS:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_NAMES[kind]
		player.volume_db = SILENCE_DB
		player.pitch_scale = 1.0
		add_child(player)
		player.finished.connect(_on_finished.bind(kind))
		_channels[kind] = {
			"player": player,
			"current": "",
			"target": "",
			"level": 0.0,
			"starts": 0,
			"finished_during_change": false,
			"db_offset": 0.0,
			"target_db_offset": 0.0,
			"pitch": 1.0,
			"target_pitch": 1.0,
			"last_applied_db": SILENCE_DB,
			"last_applied_pitch": 1.0,
		}
	_voice_events.clear()
	_voice_seq.clear()
	_voice_play_seq = 0
	_pitch_jitter_step = 0
	_event_pitch_steps.clear()
	_loop_streams.clear()
	_loop_sources.clear()
	_music_duck_db = 0.0
	_music_duck_target_db = 0.0
	_music_duck_timer = 0.0
	_ambience_swell_phase_a = 0.0
	_ambience_swell_phase_b = 0.0
	_ambience_swell_override = -1.0
	for i: int in range(SFX_VOICES):
		var player := AudioStreamPlayer.new()
		player.bus = BUS_NAMES["sfx"]
		player.volume_db = SFX_TRIM_DB
		player.pitch_scale = 1.0
		add_child(player)
		_voices.append(player)
		_voice_events.append("")
		_voice_seq.append(0)
	return true

func set_volume(kind: String, linear: float) -> bool:
	if _closed or not _configured or not BUS_NAMES.has(kind) or not is_finite(linear): return false
	var index := AudioServer.get_bus_index(BUS_NAMES[kind])
	if index < 0: return false
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(value) if value > 0.0001 else SILENCE_DB)
	AudioServer.set_bus_mute(index, value <= 0.0001)
	return true

func set_paused(paused: bool) -> void:
	if _closed or not _configured:
		return
	_paused = paused
	for ch: Dictionary in _channels.values():
		var p: AudioStreamPlayer = ch.player
		if is_instance_valid(p):
			if paused:
				if p.playing:
					p.stream_paused = true
			else:
				p.stream_paused = false
	for v: AudioStreamPlayer in _voices:
		if is_instance_valid(v):
			if paused:
				if v.playing:
					v.stream_paused = true
			else:
				v.stream_paused = false

func set_mix_profile(profile: Dictionary) -> void:
	if _closed or not _configured or profile.is_empty():
		return
	if _channels.has("music"):
		var mch: Dictionary = _channels["music"]
		if profile.has("music_db_offset"):
			var raw_mdb: Variant = profile["music_db_offset"]
			if (raw_mdb is float or raw_mdb is int) and is_finite(float(raw_mdb)):
				mch["target_db_offset"] = clampf(float(raw_mdb), -8.0, 2.5)
		if profile.has("music_pitch"):
			var raw_mp: Variant = profile["music_pitch"]
			if (raw_mp is float or raw_mp is int) and is_finite(float(raw_mp)):
				mch["target_pitch"] = clampf(float(raw_mp), 0.97, 1.03)
	if _channels.has("ambience"):
		var ach: Dictionary = _channels["ambience"]
		if profile.has("ambience_db_offset"):
			var raw_adb: Variant = profile["ambience_db_offset"]
			if (raw_adb is float or raw_adb is int) and is_finite(float(raw_adb)):
				ach["target_db_offset"] = clampf(float(raw_adb), -10.0, 4.0)
		if profile.has("ambience_pitch"):
			var raw_ap: Variant = profile["ambience_pitch"]
			if (raw_ap is float or raw_ap is int) and is_finite(float(raw_ap)):
				ach["target_pitch"] = clampf(float(raw_ap), 0.90, 1.12)
		if profile.has("ambience_swell"):
			var raw_swell: Variant = profile["ambience_swell"]
			if (raw_swell is float or raw_swell is int) and is_finite(float(raw_swell)):
				_ambience_swell_override = clampf(float(raw_swell), 0.0, 1.5)

func reset_mix_profile() -> void:
	if _closed or not _configured:
		return
	for kind: String in CHANNEL_KEYS:
		if _channels.has(kind):
			var ch: Dictionary = _channels[kind]
			ch["target_db_offset"] = 0.0
			ch["target_pitch"] = 1.0
	_ambience_swell_override = -1.0
	_music_duck_db = 0.0
	_music_duck_target_db = 0.0
	_music_duck_timer = 0.0

func duck_music(duck_db: float = -3.0, duration: float = 0.65) -> void:
	if _closed or not _configured:
		return
	if not is_finite(duck_db) or not is_finite(duration) or duration <= 0.0:
		return
	var clamped_db: float = clampf(duck_db, -8.0, 0.0)
	if clamped_db >= -0.01:
		return
	var clamped_dur: float = clampf(duration, 0.05, 2.5)
	if _music_duck_timer > 0.0:
		_music_duck_target_db = minf(_music_duck_target_db, clamped_db)
		_music_duck_timer = maxf(_music_duck_timer, clamped_dur)
	else:
		_music_duck_target_db = clamped_db
		_music_duck_timer = clamped_dur

func get_music_duck_db() -> float:
	return _music_duck_db if is_finite(_music_duck_db) else 0.0

func is_music_ducked() -> bool:
	return (is_finite(_music_duck_timer) and _music_duck_timer > 0.0) or (is_finite(_music_duck_db) and _music_duck_db < -0.05)

func update_context(context: Dictionary) -> bool:
	if _closed or not _configured: return false
	for kind: String in CHANNEL_KEYS:
		if not context.has(kind): continue
		var value: Variant = context[kind]
		if not value is String: return false
	# Validate the entire update before mutating either channel.
	for kind: String in CHANNEL_KEYS:
		if not context.has(kind): continue
		var key: String = context[kind]
		var stream: Variant = _streams.get(key)
		if not key.is_empty() and not stream is AudioStream:
			key = "" # Missing resources resolve to silence, never stale audio.
		_channels[kind]["target"] = key
	return true

func _is_voice_active(v: AudioStreamPlayer) -> bool:
	return is_instance_valid(v) and (v.playing or (v.stream_paused and v.stream != null))

func _select_voice_index(event: String = "") -> int:
	var count: int = _voices.size()
	if count <= 0:
		return -1
	for offset: int in range(count):
		var idx: int = (_voice_index + offset) % count
		var v: AudioStreamPlayer = _voices[idx]
		if is_instance_valid(v) and not _is_voice_active(v):
			return idx
	# All voices are busy: for repeatable non-protected events, prefer retriggering
	# the oldest voice already playing the same event to avoid comb-filtering and
	# preserve distinct tactile cues (coin/hurt/harvest).
	var chosen := -1
	var best_seq := 0
	if not event.is_empty() and not PROTECTED_EVENTS.has(event):
		for offset: int in range(count):
			var idx: int = (_voice_index + offset) % count
			if _voice_events[idx] != event:
				continue
			if chosen < 0 or _voice_seq[idx] < best_seq:
				chosen = idx
				best_seq = _voice_seq[idx]
		if chosen >= 0:
			return chosen
	# Next prefer stealing the oldest low-priority filler voice (ui_tick, swing).
	for offset: int in range(count):
		var idx: int = (_voice_index + offset) % count
		if not LOW_PRIORITY_EVENTS.has(_voice_events[idx]):
			continue
		if chosen < 0 or _voice_seq[idx] < best_seq:
			chosen = idx
			best_seq = _voice_seq[idx]
	if chosen >= 0:
		return chosen
	# Next steal the oldest non-protected voice.
	for offset: int in range(count):
		var idx: int = (_voice_index + offset) % count
		if PROTECTED_EVENTS.has(_voice_events[idx]):
			continue
		if chosen < 0 or _voice_seq[idx] < best_seq:
			chosen = idx
			best_seq = _voice_seq[idx]
	if chosen >= 0:
		return chosen
	chosen = _voice_index % count
	best_seq = _voice_seq[chosen]
	for offset: int in range(1, count):
		var idx: int = (_voice_index + offset) % count
		if _voice_seq[idx] < best_seq:
			chosen = idx
			best_seq = _voice_seq[idx]
	return chosen

func _compute_event_pitch(event: String, pitch: float) -> float:
	var base_pitch: float = clampf(pitch, 0.75, 1.55) if is_finite(pitch) else 1.0
	if MICRO_PITCH_EVENTS.has(event) or HERD_CALLS.has(event):
		var span: float = float(MICRO_PITCH_EVENTS.get(event,.042))
		var pat_len: int = PITCH_JITTER_PATTERN.size()
		if pat_len > 0 and is_finite(span) and span > 0.0:
			var step: int = int(_event_pitch_steps.get(event, 0))
			var scale: float = EXPLICIT_PITCH_JITTER_SCALE if absf(base_pitch - 1.0) > 0.01 else 1.0
			var jitter: float = PITCH_JITTER_PATTERN[step % pat_len] * span * scale
			_event_pitch_steps[event] = (step + 1) % pat_len
			_pitch_jitter_step = (_pitch_jitter_step + 1) % pat_len
			return clampf(base_pitch * (1.0 + jitter), 0.75, 1.55)
	return base_pitch

func _compute_event_volume_db(event: String, chosen_idx: int, pitch: float = 1.0) -> float:
	var event_trim: float = float(EVENT_TRIM_OFFSET_DB.get(event, 0.0))
	var micro_gain: float = 0.0
	if MICRO_GAIN_EVENTS.has(event):
		var gain_span: float = float(MICRO_GAIN_EVENTS[event])
		var pat_len: int = PITCH_JITTER_PATTERN.size()
		if pat_len > 0 and is_finite(gain_span) and gain_span > 0.0:
			var step: int = int(_event_pitch_steps.get(event, 0))
			micro_gain = PITCH_JITTER_PATTERN[(step * 5 + 3) % pat_len] * gain_span
	var combo_lift: float = 0.0
	if is_finite(pitch) and pitch > COMBO_PITCH_GAIN_START and not PROTECTED_EVENTS.has(event):
		combo_lift = clampf((pitch - COMBO_PITCH_GAIN_START) / 0.35, 0.0, 1.0) * COMBO_PITCH_GAIN_MAX_DB
	var poly_trim: float = 0.0
	if not PROTECTED_EVENTS.has(event):
		var active_others := 0
		for i: int in range(_voices.size()):
			if i == chosen_idx:
				continue
			var v: AudioStreamPlayer = _voices[i]
			if _is_voice_active(v):
				active_others += 1
		if active_others > 0:
			poly_trim = maxf(MAX_POLYPHONY_DUCK_DB, float(active_others) * POLYPHONY_DUCK_PER_VOICE_DB)
	var total_db: float = SFX_TRIM_DB + event_trim + micro_gain + combo_lift + poly_trim
	return clampf(total_db, SILENCE_DB, -2.0) if is_finite(total_db) else SFX_TRIM_DB

func handle_event(event: String, succeeded: bool, event_id: String = "", pitch: float = 1.0, attenuation_db: float = 0.0) -> bool:
	if _closed or not _configured or not succeeded: return false
	if not event_id.is_empty() and _recent_events.has(event_id): return false
	if not EVENT_KEYS.has(event) and not HERD_CALLS.has(event) and not HERD_STATIONS.has(event): return false
	var stream: Variant = _streams.get(EVENT_KEYS.get(event,event))
	if not stream is AudioStream: return false
	var chosen: int = _select_voice_index(event)
	if chosen < 0: return false
	var player: AudioStreamPlayer = _voices[chosen]
	if not is_instance_valid(player): return false
	if not event_id.is_empty():
		_recent_events[event_id] = true
		if _recent_ring.size() < RECENT_EVENT_LIMIT:
			_recent_ring.append(event_id)
		else:
			var evicted: String = _recent_ring[_recent_head]
			_recent_events.erase(evicted)
			_recent_ring[_recent_head] = event_id
			_recent_head = (_recent_head + 1) % RECENT_EVENT_LIMIT
	_voice_index = (chosen + 1) % _voices.size()
	_voice_play_seq += 1
	_voice_seq[chosen] = _voice_play_seq
	_voice_events[chosen] = event
	player.stop()
	player.stream_paused = false
	player.stream = stream as AudioStream
	var trim := clampf(attenuation_db,-24.0,0.0) if is_finite(attenuation_db) else 0.0
	player.volume_db = maxf(SILENCE_DB,_compute_event_volume_db(event, chosen, pitch)+trim)
	player.pitch_scale = _compute_event_pitch(event, pitch)
	player.play()
	if _paused:
		player.stream_paused = true
	if DUCKING_EVENTS.has(event):
		var duck_cfg: Vector2 = DUCKING_EVENTS[event]
		duck_music(duck_cfg.x, duck_cfg.y)
	elif HERD_CALLS.has(event):
		# The sea and guitar briefly make room for quieter calls. Scale
		# the dip with player volume. Muting effects leaves music alone.
		var bus := AudioServer.get_bus_index(BUS_NAMES.sfx)
		if bus >= 0 and not AudioServer.is_bus_mute(bus):
			var gain := clampf(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.0, 1.0)
			duck_music(-2.2 * gain * db_to_linear(trim), clampf(player.stream.get_length() - 0.12, 0.38, 0.9))
	return true

# Call only for a validated Bridge transition, not UI text or frame updates.
# fresh_cast is true only for a newly started cast, never for restored sessions.
func play_fishing_event(kind: int, epoch: int, session_id: int, fresh_cast: bool, replayed: bool) -> bool:
	if _closed or not _configured or replayed or epoch <= 0 or session_id <= 0 or not FISHING_KEYS.has(kind): return false
	if session_id < _fish_session: return false
	var same := session_id == _fish_session
	if same and epoch != _fish_epoch: return false
	var is_cast := kind == FishingSound.CAST_WATER
	if is_cast and (not fresh_cast or (same and (_fish_cast_played or _fish_terminal_played))): return false
	if not is_cast and same and _fish_terminal_played: return false
	if not handle_event(FISHING_KEYS[kind], true): return false
	if not same:
		_fish_session = session_id
		_fish_epoch = epoch
		_fish_cast_played = false
		_fish_terminal_played = false
	if is_cast: _fish_cast_played = true
	else: _fish_terminal_played = true
	return true

func _process(delta: float) -> void:
	if _closed or not _configured or _paused: return
	var dt: float = clampf(delta, 0.0, 2.0) if is_finite(delta) else 0.0
	if not is_finite(_music_duck_db): _music_duck_db = 0.0
	if not is_finite(_music_duck_target_db): _music_duck_target_db = 0.0
	if not is_finite(_music_duck_timer): _music_duck_timer = 0.0
	if _music_duck_timer > 0.0:
		_music_duck_timer = maxf(0.0, _music_duck_timer - dt)
		if _music_duck_timer <= 0.0:
			_music_duck_target_db = 0.0
	if absf(_music_duck_db - _music_duck_target_db) > 0.01:
		var duck_rate: float = DUCK_ATTACK_RATE if _music_duck_target_db < _music_duck_db else DUCK_RELEASE_RATE
		var duck_alpha: float = 1.0 - exp(-duck_rate * dt)
		_music_duck_db = lerpf(_music_duck_db, _music_duck_target_db, duck_alpha)
		if absf(_music_duck_db - _music_duck_target_db) <= 0.01:
			_music_duck_db = _music_duck_target_db
	for kind: String in CHANNEL_KEYS:
		_advance_channel(kind, dt)

func _advance_channel(kind: String, delta: float) -> void:
	var ch: Dictionary = _channels[kind]
	var p: AudioStreamPlayer = ch.player
	if not is_instance_valid(p):
		return
	var current: String = ch.current
	var target: String = ch.target
	var level: float = float(ch.level)
	var db_offset: float = float(ch["db_offset"])
	var target_db_offset: float = float(ch["target_db_offset"])
	var pitch: float = float(ch["pitch"])
	var target_pitch: float = float(ch["target_pitch"])
	if not is_finite(db_offset): db_offset = 0.0
	if not is_finite(target_db_offset): target_db_offset = 0.0
	if not is_finite(pitch): pitch = 1.0
	if not is_finite(target_pitch): target_pitch = 1.0
	var mix_dirty: bool = absf(db_offset - target_db_offset) > 0.01 or absf(pitch - target_pitch) > 0.001
	var duck_offset: float = _music_duck_db if kind == "music" else (_music_duck_db * AMBIENCE_DUCK_RATIO)
	var duck_dirty: bool = absf(_music_duck_db) > 0.01 or absf(_music_duck_target_db) > 0.01
	var swell_enabled: bool = kind == "ambience" and (_ambience_swell_override < 0.0 or _ambience_swell_override > 0.001)
	var swell_active: bool = swell_enabled and not current.is_empty() and level > 0.0
	# Fast-path steady state: skip redundant linear_to_db / AudioServer writes once settled.
	if current == target and not ch.finished_during_change:
		if current.is_empty() and level <= 0.0:
			if mix_dirty:
				ch["db_offset"] = target_db_offset
				ch["pitch"] = target_pitch
			if float(ch["last_applied_db"]) > SILENCE_DB + 0.01:
				p.volume_db = SILENCE_DB
				ch["last_applied_db"] = SILENCE_DB
			return
		elif not current.is_empty() and level >= 1.0 and not mix_dirty and not duck_dirty and not swell_active:
			var settled_db: float = clampf(float(CHANNEL_TRIM_DB.get(kind, -10.0)) + db_offset, SILENCE_DB, 0.0)
			var settled_pitch: float = clampf(pitch, 0.90, 1.12)
			if absf(settled_db - float(ch["last_applied_db"])) <= 0.02 and absf(settled_pitch - float(ch["last_applied_pitch"])) <= 0.001:
				return
	# Smoothly morph mix/pitch only while staying on the same continuous track;
	# hold outgoing track steady during fade-out and snap cleanly at silent handoff
	# so scene switches never introduce audible tape-warble pitch bends.
	if current == target and not current.is_empty() and mix_dirty and delta > 0.0:
		var mix_alpha: float = 1.0 - exp(-MIX_LERP_RATE * delta)
		db_offset = lerpf(db_offset, target_db_offset, mix_alpha)
		if absf(db_offset - target_db_offset) <= 0.01:
			db_offset = target_db_offset
		pitch = lerpf(pitch, target_pitch, mix_alpha)
		if absf(pitch - target_pitch) <= 0.001:
			pitch = target_pitch
		ch["db_offset"] = db_offset
		ch["pitch"] = pitch
	if current != target:
		var out_step: float = delta / FADE_OUT_SECONDS
		level = maxf(0.0, level - out_step)
		if level <= 0.0:
			p.stop()
			p.stream = null
			ch.current = target
			ch.finished_during_change = false
			current = target
			db_offset = target_db_offset
			pitch = target_pitch
			ch["db_offset"] = db_offset
			ch["pitch"] = pitch
			if not target.is_empty():
				var target_stream: Variant = _streams.get(target)
				if target_stream is AudioStream:
					p.stream = _background_stream(target, target_stream as AudioStream)
					p.volume_db = SILENCE_DB
					p.pitch_scale = clampf(pitch, 0.90, 1.12) if is_finite(pitch) else 1.0
					ch["last_applied_db"] = SILENCE_DB
					ch["last_applied_pitch"] = p.pitch_scale
					p.play()
					ch.starts += 1
				else:
					ch.current = ""
					ch.target = ""
					current = ""
					target = ""
	elif not current.is_empty():
		if ch.finished_during_change:
			ch.finished_during_change = false
			if p.stream != null:
				p.play()
				ch.starts += 1
		var in_step: float = delta / FADE_IN_SECONDS
		level = minf(1.0, level + in_step)
	ch.level = level
	var swell_db: float = 0.0
	var swell_pitch: float = 0.0
	if swell_enabled and not current.is_empty() and level > 0.0:
		if not is_finite(_ambience_swell_phase_a): _ambience_swell_phase_a = 0.0
		if not is_finite(_ambience_swell_phase_b): _ambience_swell_phase_b = 0.0
		var swell_intensity: float = clampf((db_offset + 4.0) / 8.0, 0.0, 1.0)
		var swell_scale: float = _ambience_swell_override if _ambience_swell_override >= 0.0 else lerpf(0.45, 1.0, swell_intensity)
		if delta > 0.0:
			var rate_a: float = lerpf(AMBIENCE_SWELL_RATE_CALM, AMBIENCE_SWELL_RATE_STORM, swell_intensity)
			_ambience_swell_phase_a = fposmod(_ambience_swell_phase_a + delta * rate_a, TAU)
			_ambience_swell_phase_b = fposmod(_ambience_swell_phase_b + delta * AMBIENCE_BREEZE_RATE, TAU)
		var wave_a: float = sin(_ambience_swell_phase_a)
		var wave_b: float = sin(_ambience_swell_phase_b)
		var peak_swell: float = (AMBIENCE_SWELL_DEPTH_DB + AMBIENCE_BREEZE_DEPTH_DB) * swell_scale
		var crest_bias: float = maxf(0.0, db_offset + peak_swell - 4.0)
		swell_db = (wave_a * AMBIENCE_SWELL_DEPTH_DB + wave_b * AMBIENCE_BREEZE_DEPTH_DB) * swell_scale - crest_bias
		swell_pitch = wave_a * AMBIENCE_SWELL_PITCH_DEPTH * swell_scale
	var shaped: float = level * level * (3.0 - 2.0 * level)
	var effective_db_offset: float = clampf(db_offset + swell_db, -10.5, 4.0) if kind == "ambience" else db_offset
	var base_db: float = float(CHANNEL_TRIM_DB.get(kind, -10.0)) + effective_db_offset + duck_offset
	var out_db: float = clampf(base_db + linear_to_db(shaped), SILENCE_DB, 0.0) if shaped > 0.0001 else SILENCE_DB
	if not is_finite(out_db):
		out_db = SILENCE_DB
	if absf(out_db - float(ch["last_applied_db"])) > 0.02 or (out_db <= SILENCE_DB + 0.01 and float(ch["last_applied_db"]) > SILENCE_DB + 0.01):
		p.volume_db = out_db
		ch["last_applied_db"] = out_db
	var safe_pitch: float = clampf(pitch + swell_pitch, 0.90, 1.12) if is_finite(pitch + swell_pitch) else 1.0
	if absf(safe_pitch - float(ch["last_applied_pitch"])) > 0.001:
		p.pitch_scale = safe_pitch
		ch["last_applied_pitch"] = safe_pitch

func _background_stream(key: String, source: AudioStream) -> AudioStream:
	# Cache one private looping duplicate per stream key so scene transitions do
	# not repeatedly copy multi-megabyte AudioStreamWAV PCM buffers.
	if _loop_streams.has(key) and _loop_sources.get(key) == source:
		var cached: Variant = _loop_streams[key]
		if cached is AudioStream:
			return cached as AudioStream
	if source is AudioStreamWAV:
		var wav: AudioStreamWAV = source as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_FORWARD:
			_loop_streams[key] = wav
			_loop_sources[key] = source
			return wav
		var stream: AudioStreamWAV = wav.duplicate() as AudioStreamWAV
		if stream != null:
			var raw_len: float = stream.get_length()
			var loop_frames: int = roundi(raw_len * float(stream.mix_rate)) if is_finite(raw_len) and raw_len > 0.0 and stream.mix_rate > 0 else 0
			if loop_frames > 0:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = loop_frames
			_loop_streams[key] = stream
			_loop_sources[key] = source
			return stream
	elif source is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = source as AudioStreamOggVorbis
		if ogg.loop:
			_loop_streams[key] = ogg
			_loop_sources[key] = source
			return ogg
		var ogg_copy: AudioStreamOggVorbis = ogg.duplicate() as AudioStreamOggVorbis
		if ogg_copy != null:
			ogg_copy.loop = true
			_loop_streams[key] = ogg_copy
			_loop_sources[key] = source
			return ogg_copy
	return source

func _on_finished(kind: String) -> void:
	if _closed or not _channels.has(kind): return
	var ch: Dictionary = _channels[kind]
	var p: AudioStreamPlayer = ch.player
	if not is_instance_valid(p):
		return
	if _paused:
		ch.finished_during_change = true
		return
	if ch.current != "" and ch.current == ch.target and p.stream != null:
		p.play()
		ch.starts += 1
	elif ch.current != "" and ch.current != ch.target:
		ch.finished_during_change = true

func shutdown() -> void:
	if _closed: return
	_closed = true
	_paused = false
	if is_in_group(OWNER_GROUP): remove_from_group(OWNER_GROUP)
	_recent_events.clear()
	_recent_ring.clear()
	_recent_head = 0
	_voice_play_seq = 0
	_pitch_jitter_step = 0
	_event_pitch_steps.clear()
	_music_duck_db = 0.0
	_music_duck_target_db = 0.0
	_music_duck_timer = 0.0
	_ambience_swell_phase_a = 0.0
	_ambience_swell_phase_b = 0.0
	_ambience_swell_override = -1.0
	_loop_streams.clear()
	_loop_sources.clear()
	_streams.clear()
	set_process(false)
	for kind: String in _channels:
		var ch: Dictionary = _channels[kind]
		ch["current"] = ""
		ch["target"] = ""
		ch["level"] = 0.0
		ch["finished_during_change"] = false
		ch["db_offset"] = 0.0
		ch["target_db_offset"] = 0.0
		ch["pitch"] = 1.0
		ch["target_pitch"] = 1.0
		ch["last_applied_db"] = SILENCE_DB
		ch["last_applied_pitch"] = 1.0
		var p: AudioStreamPlayer = ch.player
		if is_instance_valid(p):
			p.stream_paused = false
			p.stop()
			p.stream = null
			p.volume_db = SILENCE_DB
			p.pitch_scale = 1.0
	for i: int in range(_voices.size()):
		var p: AudioStreamPlayer = _voices[i]
		if is_instance_valid(p):
			p.stream_paused = false
			p.stop()
			p.stream = null
			p.volume_db = SFX_TRIM_DB
			p.pitch_scale = 1.0
		if i < _voice_events.size():
			_voice_events[i] = ""
		if i < _voice_seq.size():
			_voice_seq[i] = 0
	for bus: String in _bus_restore:
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0:
			var saved: Dictionary = _bus_restore[bus]
			var db_val: Variant = saved.get("db", 0.0)
			var mute_val: Variant = saved.get("mute", false)
			AudioServer.set_bus_volume_db(idx, float(db_val) if (db_val is float or db_val is int) and is_finite(float(db_val)) else 0.0)
			AudioServer.set_bus_mute(idx, mute_val is bool and mute_val == true)
	_bus_restore.clear()

func _exit_tree() -> void:
	shutdown()
