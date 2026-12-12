extends Node
## Independent prototype. Streams are supplied by the integrator; no project paths.
## update_context takes semantic keys, not game state. Empty key means silence.
const BUS_NAMES := {"master":"Master", "music":"Music", "ambience":"Ambience", "sfx":"SFX"}
const EVENT_KEYS := {"pickup":"pickup", "door":"door", "till":"till", "fest":"fest",
	"water":"water", "harvest":"harvest", "coin":"coin", "swing":"swing",
	"hit":"hit", "hurt":"hurt", "levelup":"levelup", "ui_tick":"ui_tick",
	"fish_cast_water":"fish_cast_water", "fish_caught":"fish_caught",
	"fish_escaped":"fish_escaped", "fish_cancel":"fish_cancel"}
enum FishingSound { CAST_WATER, CAUGHT, ESCAPED, CANCEL }
const FISHING_KEYS := {FishingSound.CAST_WATER:"fish_cast_water", FishingSound.CAUGHT:"fish_caught",
	FishingSound.ESCAPED:"fish_escaped", FishingSound.CANCEL:"fish_cancel"}
const CHANNEL_KEYS: PackedStringArray = ["music", "ambience"]
const PROTECTED_EVENTS := {
	"levelup": true, "fest": true, "door": true,
	"fish_cast_water": true, "fish_caught": true, "fish_escaped": true, "fish_cancel": true
}
const SILENCE_DB := -80.0
const FADE_SECONDS := 0.6
const SFX_VOICES := 4
const RECENT_EVENT_LIMIT := 128
const OWNER_GROUP := "_midofchaos_audio_owner"
# Conservative starting trims; final loudness requires real-device calibration.
const CHANNEL_TRIM_DB := {"music": -10.0, "ambience": -10.0}
const SFX_TRIM_DB := -16.0
const EVENT_TRIM_OFFSET_DB := {
	"ui_tick": -3.5,
	"swing": -1.5,
	"till": -1.0,
	"water": -1.0,
	"pickup": -0.5,
	"harvest": 0.5,
	"coin": 0.8,
	"hit": 0.5,
	"hurt": 1.2,
	"door": 0.5,
	"levelup": 2.0,
	"fest": 1.8,
	"fish_cast_water": 0.0,
	"fish_caught": 2.0,
	"fish_escaped": 0.5,
	"fish_cancel": -1.0,
}
const MICRO_PITCH_EVENTS := {
	"pickup": 0.032,
	"till": 0.042,
	"water": 0.038,
	"harvest": 0.030,
	"hit": 0.045,
	"swing": 0.040,
	"coin": 0.025,
}
const DUCKING_EVENTS := {
	"levelup": Vector2(-3.2, 0.70),
	"fest": Vector2(-2.6, 0.60),
	"fish_caught": Vector2(-2.8, 0.65),
}
const MIX_LERP_RATE := 3.5
const DUCK_ATTACK_RATE := 16.0
const DUCK_RELEASE_RATE := 4.0
const POLYPHONY_DUCK_PER_VOICE_DB := -1.25
const MAX_POLYPHONY_DUCK_DB := -4.5
const PITCH_JITTER_PATTERN: Array[float] = [0.0, 0.62, -0.48, 0.94, -0.82, 0.28, -0.22, 0.76, -0.66]
var _streams: Dictionary = {}
var _loop_streams: Dictionary = {}
var _channels: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice_events: Array[String] = []
var _voice_seq: Array[int] = []
var _voice_play_seq := 0
var _voice_index := 0
var _pitch_jitter_step := 0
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
	_music_duck_db = 0.0
	_music_duck_target_db = 0.0
	_music_duck_timer = 0.0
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
			p.stream_paused = paused
	for v: AudioStreamPlayer in _voices:
		if is_instance_valid(v):
			v.stream_paused = paused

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

func reset_mix_profile() -> void:
	if _closed or not _configured:
		return
	for kind: String in CHANNEL_KEYS:
		if _channels.has(kind):
			var ch: Dictionary = _channels[kind]
			ch["target_db_offset"] = 0.0
			ch["target_pitch"] = 1.0
	_music_duck_target_db = 0.0
	_music_duck_timer = 0.0

func duck_music(duck_db: float = -3.0, duration: float = 0.65) -> void:
	if _closed or not _configured:
		return
	if not is_finite(duck_db) or not is_finite(duration) or duration <= 0.0:
		return
	var clamped_db: float = clampf(duck_db, -8.0, 0.0)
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
	return _music_duck_timer > 0.0 or _music_duck_db < -0.05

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

func _select_voice_index() -> int:
	var count: int = _voices.size()
	if count <= 0:
		return -1
	for offset: int in range(count):
		var idx: int = (_voice_index + offset) % count
		var v: AudioStreamPlayer = _voices[idx]
		if is_instance_valid(v) and not v.playing:
			return idx
	# All voices are busy: prefer stealing the oldest non-protected voice.
	var chosen := -1
	var best_seq := 0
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
	if MICRO_PITCH_EVENTS.has(event):
		var span: float = float(MICRO_PITCH_EVENTS[event])
		var pat_len: int = PITCH_JITTER_PATTERN.size()
		if pat_len > 0 and is_finite(span) and span > 0.0:
			var jitter: float = PITCH_JITTER_PATTERN[_pitch_jitter_step % pat_len] * span
			_pitch_jitter_step = (_pitch_jitter_step + 1) % pat_len
			return clampf(base_pitch + jitter, 0.75, 1.55)
	return base_pitch

func _compute_event_volume_db(event: String, chosen_idx: int) -> float:
	var event_trim: float = float(EVENT_TRIM_OFFSET_DB.get(event, 0.0))
	var poly_trim: float = 0.0
	if not PROTECTED_EVENTS.has(event):
		var active_others := 0
		for i: int in range(_voices.size()):
			if i == chosen_idx:
				continue
			var v: AudioStreamPlayer = _voices[i]
			if is_instance_valid(v) and v.playing:
				active_others += 1
		if active_others > 0:
			poly_trim = maxf(MAX_POLYPHONY_DUCK_DB, float(active_others) * POLYPHONY_DUCK_PER_VOICE_DB)
	var total_db: float = SFX_TRIM_DB + event_trim + poly_trim
	return clampf(total_db, SILENCE_DB, -2.0) if is_finite(total_db) else SFX_TRIM_DB

func handle_event(event: String, succeeded: bool, event_id: String = "", pitch: float = 1.0) -> bool:
	if _closed or not _configured or not succeeded or not EVENT_KEYS.has(event): return false
	if not event_id.is_empty() and _recent_events.has(event_id): return false
	var stream: Variant = _streams.get(EVENT_KEYS[event])
	if not stream is AudioStream: return false
	var chosen: int = _select_voice_index()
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
	player.volume_db = _compute_event_volume_db(event, chosen)
	player.pitch_scale = _compute_event_pitch(event, pitch)
	player.play()
	if _paused:
		player.stream_paused = true
	if DUCKING_EVENTS.has(event):
		var duck_cfg: Vector2 = DUCKING_EVENTS[event]
		duck_music(duck_cfg.x, duck_cfg.y)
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
	var mix_dirty: bool = absf(db_offset - target_db_offset) > 0.01 or absf(pitch - target_pitch) > 0.001
	var duck_offset: float = _music_duck_db if kind == "music" else 0.0
	var duck_dirty: bool = kind == "music" and (absf(_music_duck_db) > 0.01 or absf(_music_duck_target_db) > 0.01)
	# Fast-path steady state: skip redundant linear_to_db / AudioServer writes once settled.
	if current == target and not ch.finished_during_change and not mix_dirty and not duck_dirty:
		if current.is_empty():
			if level <= 0.0:
				return
		elif level >= 1.0:
			var settled_db: float = clampf(float(CHANNEL_TRIM_DB.get(kind, -10.0)) + db_offset, SILENCE_DB, 0.0)
			if absf(settled_db - float(ch["last_applied_db"])) <= 0.02 and absf(pitch - float(ch["last_applied_pitch"])) <= 0.001:
				return
	if mix_dirty and delta > 0.0:
		var mix_alpha: float = 1.0 - exp(-MIX_LERP_RATE * delta)
		db_offset = lerpf(db_offset, target_db_offset, mix_alpha)
		if absf(db_offset - target_db_offset) <= 0.01:
			db_offset = target_db_offset
		pitch = lerpf(pitch, target_pitch, mix_alpha)
		if absf(pitch - target_pitch) <= 0.001:
			pitch = target_pitch
		ch["db_offset"] = db_offset
		ch["pitch"] = pitch
	var step := delta / FADE_SECONDS
	if current != target:
		level = maxf(0.0, level - step)
		if level <= 0.0:
			p.stop()
			p.stream = null
			ch.current = target
			ch.finished_during_change = false
			current = target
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
			p.play()
			ch.starts += 1
			ch.finished_during_change = false
		level = minf(1.0, level + step)
	ch.level = level
	var shaped: float = level * level * (3.0 - 2.0 * level)
	var base_db: float = float(CHANNEL_TRIM_DB.get(kind, -10.0)) + db_offset + duck_offset
	var out_db: float = clampf(base_db + linear_to_db(shaped), SILENCE_DB, 0.0) if shaped > 0.0001 else SILENCE_DB
	if not is_finite(out_db):
		out_db = SILENCE_DB
	if absf(out_db - float(ch["last_applied_db"])) > 0.02 or (out_db <= SILENCE_DB + 0.01 and float(ch["last_applied_db"]) > SILENCE_DB + 0.01):
		p.volume_db = out_db
		ch["last_applied_db"] = out_db
	var safe_pitch: float = clampf(pitch, 0.90, 1.12) if is_finite(pitch) else 1.0
	if absf(safe_pitch - float(ch["last_applied_pitch"])) > 0.001:
		p.pitch_scale = safe_pitch
		ch["last_applied_pitch"] = safe_pitch

func _background_stream(key: String, source: AudioStream) -> AudioStream:
	# Cache one private looping duplicate per stream key so scene transitions do
	# not repeatedly copy multi-megabyte AudioStreamWAV PCM buffers.
	if _loop_streams.has(key):
		return _loop_streams[key] as AudioStream
	if source is AudioStreamWAV:
		var wav: AudioStreamWAV = source as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_FORWARD:
			_loop_streams[key] = wav
			return wav
		var stream: AudioStreamWAV = wav.duplicate() as AudioStreamWAV
		if stream != null:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
			_loop_streams[key] = stream
			return stream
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
	_music_duck_db = 0.0
	_music_duck_target_db = 0.0
	_music_duck_timer = 0.0
	_loop_streams.clear()
	_streams.clear()
	set_process(false)
	for kind: String in _channels:
		var ch: Dictionary = _channels[kind]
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
