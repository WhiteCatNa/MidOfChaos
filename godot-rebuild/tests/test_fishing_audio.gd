extends SceneTree
const AudioDirector = preload("res://AudioDirector.gd")
var checks := 0
var failures := 0
func check(condition: bool, name: String) -> void:
 checks += 1
 if not condition:
  failures += 1
  push_error("FAIL: " + name)
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var streams := {}
 for pair in [["fish_cast_water","cast_water"],["fish_caught","caught"],["fish_escaped","escaped"],["fish_cancel","cancel"]]:
  var stream = load("res://assets/audio/fishing-v1/" + pair[1] + ".wav")
  check(stream is AudioStreamWAV, "import " + pair[0])
  streams[pair[0]] = stream
 streams["door"] = streams["fish_cancel"]
 var d = AudioDirector.new()
 check(not d.play_fishing_event(d.FishingSound.CAUGHT,1,1,false,false), "before configure")
 root.add_child(d)
 check(d.configure(streams), "configure")
 check(d._voices.size()==4 and d._voices[0].bus=="SFX" and d._voices[0].volume_db == -16.0, "existing sfx bus and trim")
 check(not d.play_fishing_event(99,1,1,true,false), "invalid kind")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,0,1,true,false), "invalid epoch")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,1,0,true,false), "invalid session")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,1,1,false,false), "no cast on restore")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,1,1,true,true), "replayed cast")
 check(d.play_fishing_event(d.FishingSound.CAST_WATER,1,1,true,false), "fresh cast")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,1,1,true,false), "no duplicate cast")
 check(not d.play_fishing_event(d.FishingSound.CAUGHT,1,1,false,true), "replayed terminal")
 check(d.play_fishing_event(d.FishingSound.CAUGHT,1,1,false,false), "caught terminal")
 check(not d.play_fishing_event(d.FishingSound.CAUGHT,1,1,false,false), "no duplicate result")
 check(not d.play_fishing_event(d.FishingSound.ESCAPED,1,1,false,false), "no competing terminal")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,1,1,true,false), "no late cast")
 check(d.play_fishing_event(d.FishingSound.ESCAPED,1,2,false,false), "escaped is valid terminal even if result ok false")
 check(not d.play_fishing_event(d.FishingSound.CANCEL,1,1,false,false), "stale session rejected")
 check(not d.play_fishing_event(d.FishingSound.CANCEL,2,2,false,false), "same token wrong epoch rejected")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,2,3,false,false), "restored session does not cast")
 check(d.play_fishing_event(d.FishingSound.CANCEL,2,3,false,false), "restored session can cancel")
 check(d.handle_event("door",true,"door:test"), "existing event")
 check(not d.handle_event("door",true,"door:test"), "existing dedup")
 d._streams.erase("fish_cast_water")
 check(not d.play_fishing_event(d.FishingSound.CAST_WATER,2,4,true,false), "missing stream rejected")
 d._streams["fish_cast_water"] = streams["fish_cast_water"]
 check(d.play_fishing_event(d.FishingSound.CAST_WATER,2,4,true,false), "missing stream does not consume event")
 d.shutdown()
 check(not d.play_fishing_event(d.FishingSound.CANCEL,2,4,false,false), "shutdown rejects")
 check(d._voices.all(func(p): return not p.playing and p.stream == null), "shutdown releases streams")
 await create_timer(.5).timeout
 d.free()
 await create_timer(.15).timeout
 print("fishing_audio checks=", checks, " failures=", failures)
 quit(0 if failures==0 else 1)
