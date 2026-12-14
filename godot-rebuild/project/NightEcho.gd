extends AudioStreamPlayer
## Bells and small diegetic sounds at the dike use the normal effects
## volume. The current music and sea remain in place.
const NAMES:=["near","far","clear","lights","trail","letter","owl"]
var _voices: Array[AudioStream] = []

func _ready()->void:
	name="Telescope"
	volume_db=-15.5
	if AudioServer.get_bus_index("SFX")>=0:bus=&"SFX"
	for key:String in NAMES:
		var file:="res://assets/audio/watch-v1/scope_"+key+".wav"
		_voices.append((load(file) as AudioStream) if ResourceLoader.exists(file) else null)

func cue(index:int)->void:
	var route:=AudioServer.get_bus_index("SFX")
	if route<0 or AudioServer.is_bus_mute(route) or index<0 or index>=_voices.size():return
	if not _voices[index]:return
	if bus!=&"SFX":bus=&"SFX"
	stream=_voices[index]
	play()

func _exit_tree()->void:
	stop()
