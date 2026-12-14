extends "test_sightlines.gd"
## Read each prop's alpha once, and test the actual foreground ink over
## a settled face and torso, not a rectangle around a tree or a clothesline.
var items:Array[Dictionary]=[]
var offenders:Dictionary={}
var tested:int=0
var bad_frames:=0
var edge_cases:=0

func _live_props() -> void:
	items.clear()
	for o:Dictionary in world._objects:
		if o.has("villager") or o.has("rim") or o.has("animal") or o.has("facade"):continue
		if o.rect.size.y<4 or o.rect.size.x<3:continue
		var mask:=BitMap.new()
		mask.create_from_image_alpha(o.texture.get_image(),.52)
		var label:=str(o.get("yard","tree" if o.has("cutaway") else "garden"))
		var density:=Vector2(mask.get_size())/(o.rect as Rect2).size
		var range_y:float=5.5 if o.has("cutaway") or o.occludes and o.rect.size.y>=18 else 3.5
		items.append({"name":label+str(o.feet),"mask":mask,"rect":o.rect,"plane":o.feet.y,"weight":range_y,"density":density,"mirror":o.mirror})

func _overlap(n:Dictionary, feet:Vector2) -> String:
	var actor:=Rect2(feet-Vector2(3,12),Vector2(6,11))
	for row:Dictionary in items:
		var depth:float=row.plane-feet.y
		if depth<.5 or not row.rect.intersects(actor):continue
		var top_left:Vector2=row.rect.position
		var mask:BitMap=row.mask
		var face:=0
		var body:=0
		for j:int in 11:
			for i:int in 6:
				var at:=actor.position+Vector2(i+.5,j+.5)
				if not row.rect.has_point(at):continue
				var uv:=Vector2i(((at-top_left)*row.density).floor())
				if row.mirror:uv.x=mask.get_size().x-1-uv.x
				if not mask.get_bitv(uv):continue
				if j<4:face+=1
				body+=1
		var strength:=smoothstep(0.,row.weight,depth)
		if body*strength>=10.:edge_cases+=1
		if face*strength>=7.2 or body*strength>=30.:
			return "%s %s %s face=%.1f body=%.1f" % [n.name,feet,row.name,face*strength,body*strength]
	return ""

func arrive(pos:Vector2) -> void:
	for at:Vector2 in bridge.path_to(pos):
		for i:int in 300:
			var used:float=bridge.move_towards(at,.05)
			bridge.tick(.05)
			if used<.04999:break

func sample_day(seed_no:int, date:=1) -> void:
	bridge.new_game(seed_no)
	if date>1:
		for pin:Dictionary in bridge.snapshot().places:
			if pin.key=="home":
				arrive(pin.pos)
				break
		bridge.interact()
		if not check(bridge.snapshot().scene_key=="home","enter the cabin"):return
		arrive(Vector2(36,40))
		for d:int in range(1,date):
			if not check(bridge.sleep(0).get("ok",false),"enter next day"):return
		arrive(Vector2(80,88))
		bridge.interact()
		if not check(bridge.snapshot().scene_key=="overworld","leave the cabin"):return
	var tested_here:Dictionary={}
	var existing:Dictionary={}
	var bad:=0
	for t:int in 5140:
		bridge.tick(.05)
		if t%5:continue
		var s:Dictionary=bridge.snapshot()
		if t in [0,1220,2820,3090,3720,4320,4950]:
			for count:int in 3:
				world.update_state(s,.05)
				await process_frame
				RenderingServer.force_draw(false)
			_live_props()
			tested_here.clear()
		for n:Dictionary in s.npcs:
			if n.activity in [People.Activity.WALKING,People.Activity.CARRYING]:continue
			var p:Vector2=world._snap_point(n.pos)
			var key:=Vector3(p.x,p.y,n.id)
			if not tested_here.has(key):
				var result:=_overlap(n,p)
				tested_here[key]=result
				existing[key]=true
			tested+=1
			if not tested_here[key].is_empty():
				bad+=1
				var word:String=tested_here[key]
				offenders[word]=int(offenders.get(word,0))+1
	bad_frames+=bad
	print("COVER_DAY ",seed_no," d",date," ",bridge.snapshot().weather," ",existing.size()," objects=",items.size()," bad=",bad)
	check(items.size()>25 and existing.size()>=17,"coverage across town")

func run() -> void:
	root.unfocusable=true
	root.position=Vector2i(-4096,-4096)
	screen.size=Vector2i(2560,1440)
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	screen.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(screen)
	screen.add_child(world)
	screen.add_child(cam)
	cam.zoom=Vector2(4,4)
	cam.position=Vector2(320,180)
	cam.make_current()
	cam.force_update_scroll()
	world.setup(null)
	world._framing=true
	for id:int in [20261106,3,4,19,27,31,54,88]:await sample_day(id)
	for date:int in [17,29,42,57,71,85,112]:await sample_day(20261106,date)
	for key:String in offenders: print("OBSTRUCTION ",key," samples=",offenders[key])
	print("COVER ",offenders.size()," bad=",bad_frames," sampled=",tested," edge=",edge_cases)
	check(tested>120000 and bad_frames==0,"no casual stops obscured by a garden prop")
	screen.queue_free()
	await process_frame
	await create_timer(.25).timeout
	print("COVER_DONE checks=",checks," failures=",failures)
	quit(int(failures>0))
