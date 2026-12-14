extends SceneTree
## Regenerate the seven one-shot recordings with the regular Godot binary:
## godot --headless --path project --script ../tools/build_telescope_sounds.gd -- /absolute/output
## Preserve the import settings (QOA, no loop). Only original synthesis.
const RATE:=16000
const CHIMES:=[392.,523.25,659.26]
const NAMES:=["near","far","clear","lights","trail","letter","owl"]
var _mix:PackedFloat32Array

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		printerr("Specify a writable output directory")
		quit(2)
		return
	for i:int in NAMES.size():
		var dest:=args[0].path_join("scope_"+NAMES[i]+".wav")
		var sound:=compose(i)
		if sound.save_to_wav(dest)!=OK:
			printerr("Cannot save ",dest)
			quit(2)
			return
		print(NAMES[i]," ",sound.get_length()," s")
	quit()

func compose(index:int)->AudioStreamWAV:
	_mix=PackedFloat32Array()
	_mix.resize(int(RATE*(.64 if index<3 else 1.48)))
	if index in [0,1,2]:
		# A click in the brass tube, followed by a light glass overtone.
		var f:float=CHIMES[index]
		_tone(.003,.068,245.,178.,.33,1)
		_tone(.009,.38,f,f,.29)
		_tone(.009,.26,f*2.737,f*2.72,.07)
		_tone(.011,.26,f*1.997,f*2.001,.13)
		_tone(.095,.49,f*1.5,f*1.5,.105)
	elif index==3:
		# The two lantern calls answer each other across the water.
		for n:int in 2:
			var home:=n*.58
			var f:float=440. if n==0 else 660.
			_tone(home,.35,f*.82,f,.21,3)
			_tone(home+.09,.48,f*1.5,f*1.48,.24,2)
			_tone(home+.18,.53,f*2.,f*2.02,.067)
	elif index==4:
		_tone(.01,.53,1080.,490.,.12,2)
		_tone(.15,.47,680.,245.,.055,3)
		for n:int in 6:
			var f:float=[1174.66,987.77,783.99,587.33,493.88,392.][n]
			_tone(.49+n*.052,.69,f,f*.998,.11,0)
			_tone(.493+n*.052,.28,f*2.42,f*2.42,.03)
	elif index==5:
		# A folded letter brushes the eaves. A bell on the satchel swings.
		_brush(.04,.41,.24)
		_brush(.21,.41,.19)
		for n:int in 2:
			_tone(.44+n*.31,.54,988.,987.,.15)
			_tone(.44+n*.31,.36,2450.,2445.,.054)
			_tone(.455+n*.31,.54,1484.,1482.,.085)
	elif index==6:
		# Two breathy hoots at different distances.
		_tone(.02,.57,339.,260.,.3,3)
		_tone(.02,.52,678.,520.,.046,3)
		_brush(.075,.34,.05)
		_tone(.688,.75,313.,231.,.25,3)
		_tone(.688,.70,626.,462.,.04,3)
		_brush(.75,.58,.042)
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=RATE
	sound.stereo=false
	sound.loop_mode=AudioStreamWAV.LOOP_DISABLED
	var pcm:=PackedByteArray()
	pcm.resize(_mix.size()*2)
	for i:int in _mix.size():
		pcm.encode_s16(2*i,roundi(clampf(_mix[i],-.68,.68)*32767.))
	_mix=PackedFloat32Array()
	sound.data=pcm
	return sound

func _tone(at:float,length:float,start:float,end:float,level:float,shape:=0)->void:
	var offset:=roundi(at*RATE)
	var count:=roundi(length*RATE)
	var phase:=0.
	for j:int in count:
		var t:=j/float(count-1)
		var env:=sin(PI*t)
		var u:=t
		if shape==0:env=minf(1.,j/94.)*(1.-t)*(1.-t)*(1.-t)
		elif shape==1:env=minf(1.,j/28.)*(1.-t)*(1.-t)
		elif shape==3:
			u=1.-pow(1.-t,3.)-.52*env
			env=env*env
		phase+=lerpf(start,end,u)*TAU/RATE
		_mix[offset+j]+=level*env*sin(phase)

func _brush(at:float,length:float,level:float)->void:
	var s:=roundi(at*RATE)
	var n:=roundi(length*RATE)
	var random:=3037+s
	var low:=0.
	var high:=0.
	for j:int in n:
		random=(random*48271)%2147483647
		low+=.30*(random/1073741824.-1.-low)
		high+=.12*(low-high)
		_mix[s+j]+=(low-high)*sin(PI*j/(n-1))*level
