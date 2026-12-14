extends "coast_journey.gd"
## Real household actions with the Dummy audio driver. Counts starts on
## the existing four SFX players, not announcements or animation frames.
const ANSWER := ["hen","duck","cow","goat","brown","void","rabbit","sheep","pig","dino"]
var director: Node

func last() -> String:
	var i: int = posmod(director._voice_index-1,director._voices.size())
	return director._voice_events[i]

func expect_one(mark: int, event: String) -> void:
	check(director._voice_play_seq==mark+1,"one cue at "+event+" (got %d)" % (director._voice_play_seq-mark))
	check(last()==event, "expected "+event+", got "+last())
	var v: AudioStreamPlayer=director._voices[posmod(director._voice_index-1,director._voices.size())]
	check(v.bus=="SFX" and v.stream==director._streams.get(event),"correct bus and stream")
	check(v.pitch_scale>.88 and v.pitch_scale<1.13 and v.volume_db<=-12.,"quiet, unforced range")

func scenario() -> void:
	director=game._audio_director
	if not check(is_instance_valid(director) and director._configured,"audio active"):return
	check(director._voices.size()==4,"same voice pool")
	var cues := ANSWER.duplicate()
	cues.append_array(["open","close","warm","shutter"])
	for part: String in cues:
		var tone: Variant = director._streams.get("herd_"+part)
		check(tone is AudioStreamWAV and tone.get_length()>.3 and tone.get_length()<1.4 and tone.loop_mode==AudioStreamWAV.LOOP_DISABLED,"nonlooping cue "+part)
	# First pet/feeding and first collection all touch the petted flag.
	if not await go("coop","coop"):return
	var mark: int
	for home:String in ["coop","barn"]:
		if home=="barn" and not await go(home,home):return
		for a:Dictionary in snap().husbandry.animals:
			if not check(walk(a.pos).kind==35,"reach "+a.name):return
			if a.kind==5 or a.kind==8:
				await key(KEY_H)
				var ui: CanvasLayer=game.ui
				if not check(ui._animal_selected.get("kind")==a.kind,"book selects "+a.name):return
				mark=director._voice_play_seq
				await click(ui._animal_pet)
				expect_one(mark,"herd_"+str(ANSWER[a.kind]))
				if a.can_collect:
					mark=director._voice_play_seq
					await click(ui._animal_care)
					expect_one(mark,"pickup")
				await key(KEY_ESCAPE)
				game._refresh()
			else:
				mark=director._voice_play_seq
				await key(KEY_E)
				expect_one(mark,"herd_"+str(ANSWER[a.kind]))
			mark=director._voice_play_seq
			for tick: int in 12:game._refresh(false)
			check(mark==director._voice_play_seq,"observation never replays a sound")
			await key(KEY_E)
			check(not last().begins_with("herd_") or mark==director._voice_play_seq,"no response for an already cared animal")
		if not await back():return
	walk(place("coop"))
	await key(KEY_H)
	mark=director._voice_play_seq
	await click(game.ui._animal_release)
	expect_one(mark,"herd_open")
	mark=director._voice_play_seq
	await click(game.ui._animal_recall)
	expect_one(mark,"herd_close")
	await key(KEY_ESCAPE)
	if not await go("coop","coop"):return
	var first: Dictionary=snap().husbandry.animals[0]
	var items: Array=snap().inventory
	for j: int in items.size():
		if items[j].id==first.product_id:
			game._command("swap",{"slot":j})
			break
	for f: Dictionary in snap().husbandry.facilities:
		if f.key=="incubator": walk(f.pos)
	mark=director._voice_play_seq
	await key(KEY_E)
	expect_one(mark,"herd_warm")
	mark=director._voice_play_seq
	await key(KEY_E)
	check(director._voice_play_seq==mark,"reading the timer is quiet")
	if not check(game.bridge.save_game().ok and game.bridge.load_game().ok,"reload"):return
	game._refresh()
	check(director._voice_play_seq==mark,"restore does not reheat the machine")
	game._command("audio_volume",{"channel":"sfx","value":0.})
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")),"household sounds respect SFX mute")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"music unaffected")
	# A muted effect must not pump music or surf. Simulate the mixer
	# clock here so a fast run does not depend on the host audio buffer.
	for i: int in 56:director._process(.08)
	check(not director.is_music_ducked(),"previous call fades fully")
	director.handle_event("herd_cow",true)
	director._process(.1)
	check(not director.is_music_ducked(),"muted response leaves music alone")
	director.set_volume("sfx",1.)
	director.handle_event("herd_cow",true)
	director._process(.1)
	check(director.get_music_duck_db()<-1. and director.get_music_duck_db()>=-2.2,"a brief dip behind a call")
	for i: int in 56:director._process(.08)
	check(not director.is_music_ducked(),"volume returns to normal")
	mark=director._voice_play_seq
	for fake:Dictionary in [
		{"kind":"husbandry_action","action":"collect","ok":false,"animal_kind":1,"first_care":true},
		{"kind":"husbandry_action","action":"care","ok":true,"animal_kind":-1,"first_care":true},
		{"kind":"husbandry_action","action":"pet","ok":true,"animal_kind":10,"first_care":true},
		{"kind":"husbandry_action","action":"pet","ok":true,"animal_kind":2,"first_care":false},
		{"kind":"husbandry_action","action":"inspect_incubation","ok":true},
		{"kind":"other","action":"incubate","ok":true}
	]:
		check(not game._herd_reply(fake),"uncommitted or non-musical action stays quiet")
	check(director._voice_play_seq==mark,"no voice allocated")
