extends SceneTree
## Guard the original table and inventory art. Visit every sky animation
## both before and after discovery, including a full loop in each mode.
const Signals=preload("res://NightSignals.gd")
const Echo=preload("res://NightEcho.gd")
var failures:=0
var checks:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("NIGHT_ART_FAIL ",why)
	return ok

func desk()->void:
	var art=load("res://Art.gd").new()
	var parcel=load("res://NightParcel.gd").new()
	var desk_image:Texture2D=art.furniture(2)
	var before:PackedByteArray=desk_image.get_image().get_data()
	var item:PackedByteArray=art.item(5011).get_image().get_data()
	check(parcel.desk(art,-1)==desk_image,"empty")
	var full:Texture2D=parcel.desk(art,5011)
	check(full!=desk_image and full.get_size()==desk_image.get_size(),"same bounds")
	check(full.get_image().get_data()!=before,"visible")
	check(parcel.desk(art,5011)==full,"no per-frame repaint")
	check(parcel.desk(art,-1).get_image().get_data()==before,"gone after claim")
	check(art.furniture(2).get_image().get_data()==before,"original desk unchanged")
	check(art.item(5011).get_image().get_data()==item,"original inventory unchanged")

func artwork()->void:
	var sky:=Signals.new()
	var controls:Dictionary={}
	for page:int in 4:
		for t:int in Signals.LOOP:
			var calm:Image=sky.paint(page,t,false)
			var event:Image=sky.paint(page,t,true)
			for im:Image in [calm,event]:
				check(im.get_size()==Vector2i(288,108) and im.detect_alpha()==Image.ALPHA_NONE,"opaque original")
			if t==0:controls[page]=event.get_data()
			if t==Signals.PORTRAIT[page]:
				check(calm.get_data()!=event.get_data(),"choice matters")
			if page==3 and t<=15:
				check(calm.get_data()==event.get_data(),"same snow covered carving")
	for page:int in [3,1,2,0]:
		check(sky.paint(page,Signals.LOOP,true).get_data()==controls[page],"seam is phase zero")

func run()->void:
	desk()
	artwork()
	var bus:=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"SFX")
	var echo:=Echo.new()
	root.add_child(echo)
	AudioServer.set_bus_mute(bus,true)
	for i:int in 7:
		echo.cue(i)
		check(echo.stream==null,"mute")
	AudioServer.set_bus_mute(bus,false)
	for i:int in 7:
		echo.cue(i)
		check(echo.stream!=null and echo.stream==echo._voices[i],"unmute")
	echo.stop()
	echo.stream=null
	echo.queue_free()
	await process_frame
	await create_timer(.4).timeout
	AudioServer.remove_bus(bus)
	print("NIGHT_ART checks=",checks," failures=",failures)
	quit(1 if failures else 0)
