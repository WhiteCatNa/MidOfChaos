extends "test_gather_ribbon.gd"
## Run with a real renderer. Check the actual composed geometry, in
## physical pixels after camera scaling, at the two supported sizes.
var directory:=OS.get_environment("MOC_GATHER_PHOTOS")
var sizes:=[Vector2i(1280,720),Vector2i(960,540)]

func run()->void:
	if DisplayServer.get_name()=="headless":
		print("test_gather_render.gd skipped, requires window and GPU readback")
		quit()
		return
	if directory.is_absolute_path():DirAccess.make_dir_recursive_absolute(directory)
	root.unfocusable=true
	root.size=sizes[0]
	await create_timer(3.1).timeout
	await super.run()

func observe(tag:String)->void:
	for size:Vector2i in sizes:
		root.size=size
		for j:int in 3:await process_frame
		await RenderingServer.frame_post_draw
		if not game._window_focused:
			printerr("GATHER_INTERRUPTED lost focus before ",tag)
			quit(3)
			return
		var pic:Image=root.get_texture().get_image()
		var stage:Dictionary=game.world_view.receipt_layout()
		if not check(stage.has("box") and not stage.lines.is_empty(),"visible "+tag):return
		var box:Rect2=stage.box
		check(pic.get_size()==size and Rect2(Vector2.ZERO,Vector2(size)).encloses(box),"inside "+str(size))
		for other:Rect2 in stage.exclusions:
			check(not box.intersects(other),"room for "+tag+" by "+str(other)+" at "+str(size))
		var taken:Array[Rect2]=[]
		for i:int in stage.lines.size():
			var line:Dictionary=stage.lines[i]
			check(line.name==ribbon.lines[i].name and line.quantity==ribbon.lines[i].count and line.quality==ribbon.lines[i].quality,"receipt data")
			for field:Rect2 in [line.icon,line.label,line.amount]:
				check(field.has_area() and box.encloses(field),"fields fit")
				for r:Rect2 in taken:check(not r.intersects(field),"separate fields")
				taken.append(field)
				var shortest:=1.
				var brightest:=0.
				for y:int in range(ceili(field.position.y),floori(field.end.y)):
					for x:int in range(ceili(field.position.x),floori(field.end.x)):
						var value:=pic.get_pixel(x,y).get_luminance()
						shortest=minf(shortest,value)
						brightest=maxf(brightest,value)
				check(brightest-shortest>.14,"rendered pixels in "+tag+" "+str(field))
		if directory.is_absolute_path():
			check(pic.save_png(directory.path_join("%s-%d.png"%[tag,size.x]))==OK,"save picture")
		print("GATHER ",tag," ",size," ",box," lines=",stage.lines.size()," protected=",stage.exclusions.size())
